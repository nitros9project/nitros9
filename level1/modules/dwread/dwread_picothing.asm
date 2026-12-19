********************************************************************
* dwread_picothing.asm - DriveWire Read for Pico-Thing
*
* Receive bytes from the auxiliary virtual MC6850 ACIA at $FFC6-$FFC7.
* Polls RDRF (bit 0 of status register) and gives up when no byte has
* arrived for DWByteMs milliseconds.
*
* Every wait is timed with the millisecond counter at $FFCE (MsCount),
* not by counting polls, so it lasts as long at any CPU clock.  The
* counter is read once every eight polls, which is far more often than
* the 255 ms its 8-bit wrap allows.
*
* Firmware without the counter reads a constant at $FFCE.  So that a
* wait cannot then last for ever, until the counter is seen to change
* a wait also ends after DWFallbk samples for each of its milliseconds:
* on such a board the waits fall back to counting polls, in proportion
* to their length.  A counting $FFCE changes long before that at any
* CPU clock, and once it has, only the milliseconds end the wait.
*
* The Pico queues DriveWire bytes in both directions, so a reply that
* is late is not lost: it arrives after the timeout, and the server
* may still be waiting for the rest of the transaction. On a timeout
* DWRead therefore resynchronises the link (DWResync) before it
* returns, so the caller can simply send its request again.
*
* If the server does not answer the resynchronisation either, the link
* is out of step, and stays so until a later resynchronisation is
* answered: a request sent meanwhile would have its reply taken from
* the ones still owed.  The includer gives the transport one byte to
* remember this in, through the DWSyncU macro, which points U at it;
* the byte must start at zero.  Bit 0 is set while the link is out of
* step: DWWrite then sends nothing until a resynchronisation is
* answered, and DWRead, which then sets carry, waits for nothing.
* Bit 7 is set once a read has worked.  Until then there may be no
* server at all, and a resynchronisation waits only DWFirstMs for an
* answer; after it, a silent server is more likely stalled than gone,
* and the wait is DWProbeMs.
*
* Entry:
*    X  = starting address where data is to be stored
*    Y  = number of bytes expected
*
* Exit:
*    CC = Z set if all bytes received; carry set if the link is out of
*         step, when the caller must not retry
*    X  = starting address of data received
*    Y  = checksum
*    U is preserved.  All accumulators are clobbered

DWByteMs            equ       500       give up on a byte after this many milliseconds
DWProbeMs           equ       3000      give up on a server that has answered before after this
DWFirstMs           equ       250       give up on a server that never has after this
DWSettleMs          equ       50        quiet that ends the server's answer to the resync
DWProbe             equ       '#        OP_TIME, which the server always answers
DWTimeLen           equ       6         bytes in the server's answer to OP_TIME
DWProbes            equ       3         probes a resync sends before it gives up
DWFallbk            equ       8         samples a millisecond is taken to last without a counter

DWRead              pshs      d,x,u
                    pshs      cc
                    DWSyncU             point U at the link state
                    lda       ,u        the link state
                    lsra                is the link out of step?
                    bcs       dead@     yes, nothing is coming
                    tfr       x,u       U now points to receive buffer
                    ldx       #$0000    initialize checksum
                  IFEQ    NOINTMASK
                    orcc      #IntMasks
                  ENDC
*
rx@                 ldd       #DWByteMs*DWFallbk samples allowed until the counter moves
                    pshs      d
                    ldd       #DWByteMs milliseconds to wait for this byte
                    pshs      d
                    lda       >MsCount  first sample of the millisecond counter
                    pshs      a
next@               lda       #8        polls before the next sample
poll@               ldb       >Aux.Ctrl read status register
                    bitb      #%00000001 RDRF set?
                    bne       got@      yes, byte waiting
                    deca                count one poll
                    bne       poll@     poll again until it is time to sample
                    lbsr      DWElapse  take the time since the last sample off the wait
                    bgt       next@     keep polling if not timed out
                    leas      5,s       discard the timer
                    bra       err@
*
got@                leas      5,s       discard the timer
                    ldb       >Aux.Data read received byte
                    stb       ,u+       store in buffer
                    abx                 accumulate checksum
                    leay      ,-y       decrement byte count
                    bne       rx@       next byte
                    bra       ok@
*
err@                lbsr      DWResync  put the link back in step with the server
                    bcs       dead@     it did not answer: the link is out of step
                    puls      cc
                    andcc     #~(Zero+Carry) ~Z = not all bytes received, ~C = the caller may retry
                    bra       exit@
dead@               puls      cc
                    andcc     #~Zero    ~Z = not all bytes received
                    orcc      #Carry    C = the link is out of step, do not retry
                    bra       exit@
*
ok@                 DWSyncU             point U at the link state
                    lda       #%10000000 in step, and a read has worked
                    sta       ,u        remember it
                    puls      cc
                    orcc      #Zero     Z = all bytes received
                    andcc     #~Carry   ~C = no error
exit@               tfr       x,y       return checksum in Y
                    puls      d,x,u,pc

********************************************************************
* DWResync - resynchronise the link after a timed-out read
*
* The late reply may still be on its way, and the server may be waiting
* for the two checksum bytes of a sector it has sent.  First discard
* whatever is still arriving, so that an answer owed from before cannot
* be taken for the answer to the probe.  Then send two OP_NOP bytes
* (they complete a checksum the server is waiting for, and are ignored
* if it is idle) and OP_TIME, which it always answers, and count what
* comes back until the link goes quiet.  The server answers in order,
* so anything it still owed arrives ahead of the answer to OP_TIME:
* only when exactly the DWTimeLen bytes of that answer come back was
* nothing else owed, and the link is in step.  If anything else came
* too, probe again, up to DWProbes times.
*
* Answered or not, the link state is left to say which.
*
* Exit:
*    CC = carry set if the link could not be shown to be in step
*    D, X, Y and U are clobbered
DWResync            ldy       #DWSettleMs quiet that shows nothing more is arriving
                    bsr       DWQuiet   discard what is left of earlier answers
                    lda       #DWProbes probes to send before giving up
                    pshs      a
probe@              clra                OP_NOP
                    lbsr      DWSend    the first byte of a checksum the server may want
                    clra                OP_NOP
                    lbsr      DWSend    and the second
                    lda       #DWProbe  OP_TIME
                    lbsr      DWSend    ask for an answer that always comes
                    ldy       #DWFirstMs the wait for a server that has never answered
                    DWSyncU             point U at the link state
                    tst       ,u        has a read ever worked?
                    bpl       wait@     no, there may be no server
                    ldy       #DWProbeMs the wait for a server that has answered before
wait@               bsr       DWWait    discard the first byte to arrive
                    bcs       none@     nothing came
                    ldy       #DWSettleMs the short wait, for the answer to finish
                    bsr       DWQuiet   discard the rest of it, counting the bytes
                    cmpx      #DWTimeLen-1 was that the answer to OP_TIME and nothing else?
                    beq       sync@     yes, the link is in step
                    dec       ,s        count this probe
                    bne       probe@    something else came first, so ask again
none@               leas      1,s       discard the probe count
                    DWSyncU             point U at the link state
                    lda       ,u        the link state
                    ora       #%00000001 out of step
                    sta       ,u        remember it
                    orcc      #Carry    the link is not known to be in step
                    rts
sync@               leas      1,s       discard the probe count
                    DWSyncU             point U at the link state
                    lda       ,u        the link state
                    anda      #%11111110 in step again
                    sta       ,u        remember it
                    andcc     #~Carry   the server answered
                    rts

********************************************************************
* DWQuiet - discard received bytes until none has arrived for Y ms
*
* Entry:
*    Y  = milliseconds of quiet needed (1 to 4095)
*
* Exit:
*    CC = carry clear
*    X  = number of bytes discarded
*    D is clobbered
DWQuiet             ldx       #$0000    nothing discarded yet
loop@               bsr       DWWait    discard a byte, or time out
                    bcs       done@     quiet for long enough
                    leax      1,x       count the byte
                    bra       loop@     and start the quiet period again
done@               andcc     #~Carry   carry clear
                    rts

********************************************************************
* DWWait - wait up to Y ms for a byte and discard it
*
* Entry:
*    Y  = milliseconds to wait (1 to 4095)
*
* Exit:
*    CC = carry clear if a byte arrived, set if none did
*    D is clobbered, Y is preserved
DWWait              tfr       y,d       the milliseconds to wait
                    lslb                times eight, DWFallbk
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    pshs      d         samples allowed until the counter moves
                    lda       >MsCount  first sample of the millisecond counter
                    pshs      y,a       the timer: last sample, milliseconds left, samples left
next@               lda       #8        polls before the next sample
poll@               ldb       >Aux.Ctrl read status register
                    bitb      #%00000001 RDRF set?
                    bne       byte@     yes, something has arrived
                    deca                count one poll
                    bne       poll@     poll again until it is time to sample
                    bsr       DWElapse  take the time since the last sample off the wait
                    bgt       next@     keep polling until the wait is over
                    leas      5,s       discard the timer
                    orcc      #Carry    nothing arrived
                    rts
byte@               ldb       >Aux.Data discard the byte
                    leas      5,s       discard the timer
                    andcc     #~Carry   a byte arrived
                    rts

********************************************************************
* DWElapse - take the milliseconds since the last sample off a wait
*
* The caller's timer is five bytes on its stack: the last sample of
* the millisecond counter, the milliseconds left (1 to 32767), then the
* samples left before a counter that has not yet moved is taken to be
* absent.
* The difference of two samples is right across a wrap, so long as
* they are less than 256 ms apart.
*
* Exit:
*    D is clobbered, the timer updated
*    CC = GT while some of the wait remains
DWElapse            lda       >MsCount  sample the millisecond counter
                    cmpa      2,s       has it changed since the last sample?
                    bne       moved@    yes, some time has passed
                    ldd       5,s       the samples left until the counter moves
                    subd      #1        count this one
                    std       5,s       store it, setting GT while some remain
                    rts
moved@              tfr       a,b       keep the new sample
                    suba      2,s       milliseconds since the last sample
                    stb       2,s       the new sample is the last one now
                    tfr       a,b       widen the difference
                    clra                to sixteen bits
                    pshs      d         to take it off the time left
                    ldd       #$7FFF    the counter is running, so the samples
                    std       7,s       no longer end the wait
                    ldd       5,s       the milliseconds left
                    subd      ,s++      less the time just passed
                    std       3,s       store it, setting GT while some remains
                    rts

********************************************************************
* DWSend - send the byte in A, giving up if the transmitter stays busy
*
* Exit:
*    B and X are clobbered
DWSend              ldx       #$0000    wait at most 65536 polls for the transmitter
poll@               ldb       >Aux.Ctrl read status register
                    bitb      #%00000010 TDRE set?
                    bne       send@     yes, the transmitter is free
                    leax      -1,x      count one busy poll
                    bne       poll@     keep polling until it frees or we give up
                    rts
send@               sta       >Aux.Data send it
                    rts
