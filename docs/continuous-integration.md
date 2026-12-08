# Continuous integration

The **Build** workflow runs **Quick checks** on the latest commit of every
branch push, including branch names containing `/`. Fork pull requests run
these checks too. Internal pull requests use their branch's push check, so
opening a PR does not repeat the work. A newer push cancels an older run on
the same branch.

Automatic checks use one Ubuntu runner, with a ten-minute timeout:

- Reject unresolved merge markers and parse every tracked recipe makefile.
- Run the small Python regression tests.
- Assemble the actual recipe system modules for CoCo Level 1/6809 and
  CoCo 3 Level 2/6809 and 6309; verify their OS-9 CRCs.
- Assemble the Wildbits Level 2 kernel for the Jr2 and K2 and require every
  instruction after a task switch to be in the `$FD00` constant page.
- Build and validate the Corsham ROM when that recipe is present, including
  its fixed size and hardware-vector placement.

LWTOOLS 4.25 and ToolShed 2.6.1 are cached together. A cold cache downloads
checksum-verified archives and builds LWTOOLS. Source modules are rebuilt on
every run. The automatic job does not check out games or languages, build
filesystem images, or install an emulator. It checks assembly and covered
regressions; successful booting and gameplay require the MAME suite.

## Run heavier tests

In GitHub, open **Actions → Build → Run workflow**, select the branch, and
choose a `suite`:

| Suite | Work |
| --- | --- |
| `quick` | Automatic checks only |
| `full` (default) | Quick checks, then all product builds and representative games |
| `mame` | Quick checks, then boot both CPUs and the selected game in MAME |
| `filesystems` | CPU regressions, all filesystem integrations on both CPUs, and CoCo 1/2 Level One runtime |
| `all` | Quick checks, full builds, OS/game smoke and all filesystem/runtime tests |

The `game` input applies to the MAME suite. The full suite runs nightly on
`main`; heavy suites can also be requested manually. Ordinary pushes run quick checks. Job logs are available from
the workflow run, and MAME diagnostics remain available as artifacts.

Run the same quick checks locally from a checkout with LWTOOLS, ToolShed,
and Python 3 on `PATH`:

```sh
bash scripts/ci-quick.sh
```

For the complete build, also provide the games and languages checkouts and
run `bash .github/workflows/nitros9.sh`. Local quick checks use temporary
module directories so CPU variants do not share compiled outputs.

## Test evidence report

Full/nightly runs and manually selected build, MAME, or filesystem suites
finish with a **Test evidence report** job. Download the **test-evidence-report**
artifact from the run summary, extract the ZIP, and open `index.html`.
For a standalone document, use the **Download the PDF report** link in the
**Test evidence report** job summary. GitHub downloads this as a ZIP containing
`test-report.pdf`; extract it and open the PDF. It includes clickable run/job
links and section bookmarks. It is
readable offline and embeds guest screenshots. Keep the `evidence` directory
beside it to follow links to the bundled result files and logs.

The report shows each job's actual status and elapsed time, descriptions of
its checks, recorded module reference-count/mapping transitions, seeded stress
results, independent filesystem-checker logs, console output, and coverage
limits. Screenshots supplement assertions; they do not establish file-content
or memory-accounting correctness by themselves. Skipped checks remain skipped.
Failed runs still produce a report when checkout and report generation are
available. Missing artifacts and contradictory result JSON are called out,
rather than treated as passing evidence.

The artifact includes machine-readable run/job metadata, a summary, and an
evidence inventory with SHA-256 hashes for bundled files. Full guest disk
images and files larger than 2 MB remain in the original test artifacts on
the run page. Both PDF and HTML reports are retained for 14 days.

To generate a report locally from an existing run:

```sh
gh run download RUN_ID --repo nitros9project/nitros9 --dir artifacts
gh api repos/nitros9project/nitros9/actions/runs/RUN_ID > run.json
gh api --paginate --slurp \
  'repos/nitros9project/nitros9/actions/runs/RUN_ID/jobs?filter=latest&per_page=100' > jobs.json
python3 scripts/ci-test-report.py --artifacts artifacts \
  --run-json run.json --jobs-json jobs.json --output report
```

## Runtime coverage

The Level Two integrations are built and booted on both
6809 (`coco3`) and native 6309 (`coco3h`): PCF write, read-only root,
floppy access, FAT boot, RBF commands, RFM, RFM interrupt stress, and module
groups. CPU-qualified job and artifact names keep their evidence separate.

Two additional jobs boot a 64K CoCo 1 (`coco`) and CoCo 2 (`coco2b`) with
Level One. A guest program creates a directory, writes and rereads 513 known
bytes, seeks across a sector boundary, reopens through a relative name, checks
EOF, and creates/deletes a temporary file. The host independently checks the
entire resulting file, the completion file, and disk allocations. This also
regresses the stale Level One RBF open-file list left behind on close, which
could hang a later disk open after a descriptor was reused.

The module-group suite adds synchronized parent/child processes sharing a
multi-block module file. It runs both release orders, executes the survivor,
and tries a stale parent unlink after the child links the parent's former
module. Captured process descriptors establish separate process IDs, mapping
counts and physical blocks at each step; the host verifies final reclamation
and removal of the exited child.

A second guest runs 10 warmup cycles followed by **1,000 measured cycles**.
Each cycle loads and links a group, creates/writes/closes a file, forks a child
which links/executes/reads/unlinks it, waits for the child, executes the parent's
modules again, unlinks them and deletes the file. Alternating groups occupy one
or two physical blocks. The baseline, every 100 cycles and final checkpoint
must have identical free 8K block, process, task and active-path counts, plus
unchanged parent mappings and path slots. Snapshots use temporary F$CpyMem
mappings; task counts include the same temporary observer at each checkpoint.
An independent disk check rejects new orphan, duplicate or missing allocations.
The HTML and PDF reports show the measured checkpoints and two-process cases.

These are finite controlled schedules, not proof against every race or resource
failure. Level One coverage currently uses 6809 and the standard floppy driver;
other devices and physical hardware still need their own runtime coverage.

Local examples (provide the language checkout and verified MAME ROMs):

```sh
CPU=6309 MAME_ROMPATH=/path/to/roms bash scripts/ci-filesystems-mame.sh module-groups
make -C recipes/coco/l1_mame_test MAME_MACHINE=coco MAME_ROMPATH=/path/to/roms check
make -C recipes/coco/l1_mame_test MAME_MACHINE=coco2b MAME_ROMPATH=/path/to/roms check
```

Use separate clean recipe outputs when switching CPU variants locally. Nightly
matrix jobs each start in their own checkout. `LEAK_CYCLES` can shorten a local
debug run; nightly CI keeps the 1,000-cycle default and records the actual count.

## Shared emulator ROMs

The preparation job restores the checksum-pinned ROM cache across runs. On a
cache miss, that job downloads and verifies the archives once, saves the cache,
and publishes a `verified-mame-roms` artifact for the current run. Every emulator
job downloads that small artifact and verifies its checksums; test jobs never
contact the ROM download site. The artifact lasts one day; the reusable cache
is independent of artifact retention. If GitHub evicts the cache, only the
preparation job needs to fetch the ROMs again. Incomplete or incorrect downloads
are never installed as verified archives.

## One filesystem suite across levels

Seven filesystem integrations use the same recipes, guest command files,
fixtures and host assertions on all four runtime profiles: `l1-coco`,
`l1-coco2b`, `l2-6809` and `l2-6309`. These cover RBF commands, PCF read-only
root, PCF through a floppy boot, FAT boot, PCF writes/reopen/seeded operations,
RFM and RFM interrupt stress. Nightly `main` and manual filesystem/all runs
execute this full matrix. The small Level One probe remains an additional
regression, not a replacement for these suites.

Only boot/device details vary: Level One uses a 64K CoCo 1/2 with a VDG
console; Level Two uses a 512K CoCo 3. The test console disables page pauses.
The test SysGo starts the case shell directly, and the shell switches its input
to the case file instead of retaining extra interpreters and PCF paths. Level
One stores shell helpers separately and preloads Echo so changing execution
directory does not make progress commands unavailable. The same operations,
content comparisons, expected rejection codes and read-only checks remain in
force. FAT boot uses Level One's established scratch page and memory allocator;
the loader's complete positive/negative CPU cases run for both levels.

The Level Two DAT mapping/resource suite remains Level Two-specific: Level One
has no DAT mappings. It is separate from the shared filesystem matrix. Native
6309 Level One is not currently a runtime profile.

To select a profile, set `FILESYSTEM_PLATFORM` when running
`scripts/ci-filesystems-mame.sh`; the old `CPU=6809/6309` selection defaults to
the corresponding Level Two profile. Use a fresh checkout or clean recipe
outputs when switching profiles locally. Job names, artifacts and reports
identify the level and machine, rather than presenting a basic boot probe as
full filesystem coverage.

The module-group runtime also runs `kerncheck`, a native assembly probe that
calls the kernel directly. In 16 memory cycles it queries the starting data
size, requests an unaligned expansion across an 8K block boundary, checks
page rounding and the reported upper bound, writes/reads every newly exposed
byte, and shrinks back without altering retained-data guards. Overflowing
size requests must return `E$MemFul`; a shrink through the live stack must
return `E$DelSP`. Failed requests must leave the queried allocation unchanged.

In 16 path cycles, it fills the sixteen-entry local path table using I$Dup,
requires `E$PthFul` on two further attempts, closes the extra images, and
requires the first free slot to be reusable. Before/after F$GPrDsc snapshots
must retain the PID, page count, first eight DAT mappings, and local path
images. The host independently validates the complete binary evidence and
cycle counts; a console PASS marker alone is insufficient. Each module is
also assembled and CRC-checked for 6809/6309 during ordinary quick checks.

This is Level Two kernel coverage, with no C compiler or C library involved.
It tests local path slots, not global path-descriptor exhaustion, and does
not exhaust physical RAM, require reclaimed bytes to be zeroed, or apply the
Level Two descriptor layout to Level One. The existing 1,000-cycle resource
suite separately measures global resource stability around balanced work.

Run just these native contracts (without the 1,000-cycle module stress) with:

```sh
make -B -C recipes/coco3/module_group_mame_test check-kernel CPU=6809 \
  MAME_ROMPATH=/path/to/roms
make -B -C recipes/coco3/module_group_mame_test check-kernel CPU=6309 \
  MODDIR=.mods-6309 DSKIMAGE=l2_kernel_6309.dsk MAME_ROMPATH=/path/to/roms
```

The forced rebuild also refreshes shared boot artifacts when switching CPU;
separate module directories and disk names retain both CPU builds. The host
requires the matching kernel CPU banner, not just a CPU label in the JSON. Focused runs have a 120-second emulator/wall limit and keep
console, command, binary report, and result JSON in `.kernel-test-<cpu>`.

The same runtime includes [native signal contracts](kernel-signals.md):
handled and unhandled user signals, wake versus intercept, non-interceptable
kill, interrupted classic PipeMan reads, exact child wait statuses, and
process/path cleanup. The focused target is `check-signals`; the host checks
88 delivery/collision child records, 24 ownership/broadcast children, and independent resource evidence on both CPU variants.
