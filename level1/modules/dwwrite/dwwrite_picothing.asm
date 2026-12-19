********************************************************************
* dwwrite_picothing.asm - DriveWire Write for Pico-Thing
*
* Send bytes via the auxiliary virtual MC6850 ACIA at $FFC6-$FFC7.
* Polls TDRE (bit 1 of status register) before each byte.
*
* DriveWire is strictly request and reply, so when the guest starts to
* send, nothing it is still owed can be waiting in the receiver. Any
* byte found there is left over from a reply that came too late, so
* it is discarded first: read as the start of the next reply, it would
* put the guest out of step with the server.
*
* Entry:
*    X  = starting address of data to send
*    Y  = number of bytes to send
*
* Exit:
*    X  = address of last byte sent + 1
*    Y  = 0
*    All others preserved

DWWrite             pshs      cc,a      preserve registers
                  IFEQ    NOINTMASK
                    orcc      #IntMasks mask interrupts
                  ENDC
flush@              lda       >Aux.Ctrl read status register
                    bita      #%00000001 RDRF set?
                    beq       tx@       no, the receiver is empty
                    lda       >Aux.Data discard the stale byte
                    bra       flush@    and look for another
tx@                 lda       >Aux.Ctrl read status register
                    anda      #%00000010 TDRE set?
                    beq       tx@       no, keep polling
                    lda       ,x+       load byte from buffer
                    sta       >Aux.Data write to transmit register
                    leay      -1,y      decrement byte counter
                    bne       tx@       loop if more to send
                    puls      cc,a,pc
