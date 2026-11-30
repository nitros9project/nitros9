# Native Level Two signal contracts

`sigcheck` and its controlled `sigchild` helper issue native OS-9 system
calls, without a C compiler or library. They run on the actual Level Two
kernel on 6809 and native 6309 through the module-group MAME recipe.

Eight rounds run eleven child cases each (88 children):

1. A child installs an intercept, acknowledges readiness, and blocks in an
   empty classic PipeMan read. S$Wake must leave that read blocked and must
   not call the intercept. User signal 128 then delivers exactly one intercept
   and returns from the read with native E$EOF, zero bytes, and an untouched
   buffer. Classic PipeMan uses E$EOF for an interrupted read that transferred
   no data; the I/O status is not the signal number. A subsequent read obtains
   the parent's byte from the same still-open pipe, then the child exits 37.
   The intercept deliberately clobbers registers before RTI; continued access
   to the data area and the read result check its return to the interrupted
   context. This is not an exhaustive register ABI test.
2. A child without an intercept blocks in a read. User signal 129 terminates
   it, and F$Wait must return that child's PID and status byte 129.
3. A child with an intercept that would exit 99 enters a long timed sleep.
   S$Kill must bypass that handler; Level Two translates kill into E$PrcAbt
   (228), which must be its wait status. This does not apply Level One's
   implementation or a POSIX signal number convention to Level Two.
4. A child installs the same exit-99 intercept and enters a long timed sleep.
   S$Wake must resume it without invoking the intercept. The remaining sleep
   count must be nonzero, and the child acknowledges the wake and exits 23.

The five pending-signal cases extend these delivery checks:

| Case | Initially pending | Further sends and expected result | Child result |
| --- | --- | --- | --- |
| 5 | User signal 128 | User 129 returns E$USigP; 128 remains pending | Intercept 128 once; exit 41 |
| 6 | User signal 128 | Wake returns E$USigP; 128 remains pending | Intercept 128 once; exit 41 |
| 7 | Queued wake | Another wake coalesces; user 128 replaces it successfully | Intercept 128 once; exit 41 |
| 8 | Queued wake | Kill replaces it; later user/wake requests return E$USigP; repeated kill succeeds | E$PrcAbt (228) |
| 9 | User signal 128 | Kill replaces 128 successfully and bypasses the intercept | E$PrcAbt (228) |

A wake that activates a sleeper is consumed immediately. The fixture first
activates the child, then queues another wake while it remains ready but
unscheduled. Descriptor reads verify that this second wake is actually pending.
The parent uses priority 255 while the child has priority 1 for the collision
sequence. Every pending value is checked before and after further sends;
no test assumes that two fast sends happened before delivery. The parent's
original priority is restored before allowing the child to run and is also
checked in the final evidence. The child checks its intercept count again
after an acknowledgment handshake, detecting duplicate delivery.

## Kill overrides pending signals

Level Two F$Send accepts S$Kill even when a user signal or another kill is
pending. It sets Condem, clears Suspend, and replaces the pending slot with
E$PrcAbt. Ordinary user and wake collisions still return E$USigP. Target and
ownership checks still apply. This supersedes PR #526's rejected-kill policy;
the revised fixture fails against that kernel at case 8's repeated kill.
Level One's separate implementation is unchanged.

Cases 10 and 11 wait until a child has exited, then send kill before reaping
it. Kill succeeds as a no-op: the dead child's state and saved exit status
must remain unchanged. Both zero and nonzero (37) exit statuses are tested,
because the pending-signal field also holds the status returned by F$Wait.

Every child is reaped once, followed by E$NoChld on an additional wait.
F$GPrDsc must reject the reaped child's ID before the next fork. Independent
pipe pairs must repeatedly reuse parent paths 4 and 5. The parent's before
and after descriptor snapshots must retain its PID, empty child chain, and
local paths and priority. Active global path-descriptor counts must also match, checking
that private pipe paths from terminated children did not remain allocated.
This measures active descriptors, not every descriptor's reference count.

Readiness tokens establish child phases. The parent requires two consecutive
live system-state observations across scheduling yields before interrupting
an empty read. NitrOS-9 does not time-slice system-state execution, so the
running parent can observe that state only after the child yields inside
the kernel. TimSleep observations similarly identify the long sleep cases.
Polling is bounded; it does not measure exact delivery latency or fairness.

## Ownership and broadcast

`sigscope` adds eight rounds with three controlled children per round (24
children). The first and last children use UID 1; the middle child uses UID 2.
Each installs an exit-99 intercept, lowers its own priority, and enters a
bounded long sleep. The parent observes each sleeping descriptor before
raising its own priority for the sends.

As UID 1, the parent verifies that direct kill of the UID 2 child returns
E$BPrcID (an alias of E$IPrcID, 224), both with an empty signal slot and with
user signal 128 pending. Neither rejection may change the child's state;
the latter must preserve 128. Ordinary user signals cross user IDs under
Level Two's existing policy.

Broadcast wake (destination zero) encounters pending signals in the first
two children but still activates the last child. A bounded system-memory
observer confirms that the last child left the actual sleep queue; its
TimSleep bit remains set until it resumes execution. Broadcast kill accepts the
two UID 1 children, rejects the middle UID 2 child without changing its state
or pending signal, and continues to the last child. Broadcast returns success
despite individual recipient errors. The sender must retain an empty signal
slot and must not become condemned. Root then directly kills the UID 2 child,
replacing its pending signal. All three unique children must be reaped with
E$PrcAbt; sends to each reaped PID must return E$IPrcID, followed by E$NoChld.

Only wake is broadcast across user IDs. Kill is broadcast as UID 1, so the
UID 0 shell and startup processes are ineligible. This fixture tests the
existing UID mechanism; F$SUser itself does not enforce an identity-change
permission boundary on this kernel.

These checks exposed a Level Two broadcast bug: successful delivery could
clobber X, which the loop reused as the sender descriptor for self-exclusion
and kill ownership checks. The loop now reloads D.Proc before every recipient.
The new native probe fails against the pre-fix kernel in its broadcast-kill
phase. Level One's separate implementation is unchanged.

A separate 132-byte SSC1 report records all eight rounds, three child PIDs,
actual rejection errors, observed signal/state values, successful broadcast
results, wait statuses, invalid-PID errors, and the sender's signal slot.
The host requires both this report and SIGNALSCOPEPASS in focused and combined
runs. Mutation tests reject incomplete reports, duplicate/zero PIDs, wrong
errors, changed observations, and missing rounds.

## Evidence and running

A 1,562-byte version-3 report contains a version header, round count, active path counts,
88 case/PID/status/last-result/signal-slot records, and two Level Two process descriptors. The host
requires the complete report, all expected statuses, collision results, and signal-slot values, matching kernel CPU
banner, and final completion markers. Mutation tests reject malformed reports,
missing/reordered cases, invalid PIDs/statuses, resource changes, and truncation.

The regular module-group nightly/manual suite runs the probe on both CPUs
before its module ownership/resource tests. Ordinary quick checks assemble
and CRC-check all three signal modules for both CPUs. For focused runs:

```sh
make -B -C recipes/coco3/module_group_mame_test check-signals CPU=6809 \
  MAME_ROMPATH=/path/to/roms
make -B -C recipes/coco3/module_group_mame_test check-signals CPU=6309 \
  MODDIR=.mods-6309 DSKIMAGE=l2_signals_6309.dsk MAME_ROMPATH=/path/to/roms
```

Forced rebuilds refresh shared boot artifacts when changing CPU. Focused
runs keep console, disk, report, and result JSON in `.signal-test-<cpu>` and
have 180-second emulator and wall limits. The fixture enables classic
PipeMan and runs against private disk copies.

This exercises the kernel's single pending-signal slot for child processes
on Level Two/classic PipeMan. It does not cover nested intercepts, write-side
interruption, named PipeMan, Level One, or physical hardware.
