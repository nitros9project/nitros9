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
* While the link is out of step (see dwread_picothing.asm), DWWrite
* first resynchronises it, and sends nothing if that is not answered:
* the DWRead that follows then returns at once with carry set.
*
* Entry:
*    X  = starting address of data to send
*    Y  = number of bytes to send
*
* Exit:
*    X  = address of last byte sent + 1
*    Y  = 0
*    All others preserved

DWWrite             pshs      cc,d,u    preserve registers
                  IFEQ    NOINTMASK
                    orcc      #IntMasks mask interrupts
                  ENDC
                    DWSyncU             point U at the link state
                    lda       ,u        the link state
                    lsra                is the link out of step?
                    bcc       flush@    no
                    pshs      x,y       keep what is to be sent
                    lbsr      DWResync  try to put the link back in step
                    puls      x,y       what is to be sent
                    bcc       flush@    it is in step again
                    tfr       y,d       send nothing, but return
                    leax      d,x       as though all of it had gone
                    ldy       #0
                    puls      cc,d,u,pc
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
                    puls      cc,d,u,pc
