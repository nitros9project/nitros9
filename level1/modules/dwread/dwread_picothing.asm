********************************************************************
* dwread_picothing.asm - DriveWire Read for Pico-Thing
*
* Receive bytes from the auxiliary virtual MC6850 ACIA at $FFC6-$FFC7.
* Polls RDRF (bit 0 of status register) with a $7FFF countdown timeout.
*
* The Pico queues DriveWire bytes in both directions, so a reply that
* is late is not lost: it arrives after the timeout, and the server
* may still be waiting for the rest of the transaction. On a timeout
* DWRead therefore resynchronises the link (DWResync) before it
* returns, so the caller can simply send its request again.
*
* Entry:
*    X  = starting address where data is to be stored
*    Y  = number of bytes expected
*
* Exit:
*    CC = carry set on framing error, Z set if all bytes received
*    X  = starting address of data received
*    Y  = checksum
*    U is preserved.  All accumulators are clobbered

DWRead              pshs      d,x,u
                    pshs      cc
                    tfr       x,u       U now points to receive buffer
                    ldx       #$0000    initialize checksum
                  IFEQ    NOINTMASK
                    orcc      #IntMasks
                  ENDC
*
rx@                 ldd       #$7FFF    initialize timeout
                    pshs      d
poll@               ldb       >Aux.Ctrl read status register
                    andb      #%00000001 RDRF set?
                    bne       got@      yes, byte waiting
                    ldd       ,s        decrement timeout
                    subd      #1
                    std       ,s
                    bne       poll@     keep polling if not timed out
                    leas      2,s       discard timeout counter
                    bra       err@
*
got@                leas      2,s       discard timeout counter
                    ldb       >Aux.Data read received byte
                    stb       ,u+       store in buffer
                    abx                 accumulate checksum
                    leay      ,-y       decrement byte count
                    bne       rx@       next byte
                    bra       ok@
*
err@                bsr       DWResync  put the link back in step with the server
                    puls      cc
                    andcc     #~(Zero+Carry) ~Z = not all bytes received, ~C = no framing error
                    bra       exit@
*
ok@                 puls      cc
                    orcc      #Zero     Z = all bytes received
                    andcc     #~Carry   ~C = no framing error
exit@               tfr       x,y       return checksum in Y
                    puls      d,x,u,pc

********************************************************************
* DWResync - resynchronise the link after a timed-out read
*
* The rest of the late reply may still be on its way, and the server
* may be waiting for the two checksum bytes of a sector it has sent.
* Discard everything until the link has been quiet for a while, send
* two OP_NOP bytes (they complete a checksum the server is waiting
* for, and are ignored if it is idle), then discard whatever the
* server answers to them.
*
* Exit:
*    A, X and Y are clobbered
DWResync            ldy       #$0000    the longest quiet period: 65536 polls
                    bsr       DWQuiet   discard the rest of the late reply
                    bsr       DWNop     send one no-operation byte
                    bsr       DWNop     and a second, for a two-byte checksum
                    ldy       #$1000    a short quiet period: 4096 polls
* fall through to discard the server's answer to them

********************************************************************
* DWQuiet - discard received bytes until none has arrived for Y polls
*
* Entry:
*    Y  = polls of quiet needed (0 = 65536)
*
* Exit:
*    A and X are clobbered
DWQuiet             tfr       y,x       restart the quiet period
poll@               lda       >Aux.Ctrl read status register
                    bita      #%00000001 RDRF set?
                    beq       none@     no, nothing has arrived
                    lda       >Aux.Data discard the byte
                    bra       DWQuiet   and start the quiet period again
none@               leax      -1,x      count one quiet poll
                    bne       poll@     keep polling until quiet for long enough
                    rts

********************************************************************
* DWNop - send one OP_NOP byte, giving up if the transmitter stays busy
*
* Exit:
*    A and X are clobbered
DWNop               ldx       #$0000    wait at most 65536 polls for the transmitter
poll@               lda       >Aux.Ctrl read status register
                    bita      #%00000010 TDRE set?
                    bne       send@     yes, the transmitter is free
                    leax      -1,x      count one busy poll
                    bne       poll@     keep polling until it frees or we give up
                    rts
send@               clra                OP_NOP
                    sta       >Aux.Data send it
                    rts
