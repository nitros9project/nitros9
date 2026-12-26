********************************************************************
* mc09rtc - read/write DS1302 RTC attached to multicomp09 GPIO
* Details of the hook-up can be inferred from the code or see the
* description here:
* https://github.com/nealcrook/multicomp6809/wiki/Adding-a-RTC
*
* Rather than bloat the timer module (which is memory-resident)
* this is a stand-alone utility that can either read the RTC and
* update the system time, or read the system time and update the
* RTC. It can be run from the startup file to set the time at boot.
*
* usage:
*
* mc09rtc -r
* read RTC and update system time
* mc09rtc -w
* write RTC with current system time
* mc09rtc -d
* dump RTC clock and RAM contents
*
* This is for the 6809: it contains no 6309-specific code.
*
*   +-----------------+  <--  Y          (highest address)
*   !                 !
*   !   Parameter     !
*   !     Area        !
*   !                 !
*   +-----------------+  <-- X, SP
*   !                 !
*   !   Data Area     !
*   !                 !
*   +- - - - - - - - -+
*   !   Direct Page   !
*   +-----------------+  <-- U, DP       (lowest address)
*
*   D = parameter area size
*  PC = module entry point abs. address
*  CC = F=0, I=0, others undefined
*
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2015/11/07  Neal Crook
* Created.
*
                    nam       mc09rtc
                    ttl       Read/write DS1302 RTC, copy to/from system time

                    use       defsfile        ; the system definitions

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

* the bits of the general purpose port that go to the clock chip
RTCCE               equ       4               ; chip enable
RTCCLK              equ       2               ; clock line
RTCDAT              equ       1               ; data line

                    org       0               ; the data area

* the data area. The first six bytes are a NitrOS-9 time packet
sysbuf              rmb       0               ; the time packet
sysyear             rmb       1               ; year counted from 1900
sysmonth            rmb       1               ; month
sysdate             rmb       1               ; day of the month
syshour             rmb       1               ; hour
sysmin              rmb       1               ; minute
syssec              rmb       1               ; second

* the registers of the clock chip in the order that it sends them. The
* dump also reads the memory of the chip into this buffer
rtcbuf              rmb       0               ; the registers of the clock chip
rtcsec              rmb       1               ; second and the clock halt flag in bit 7
rtcmin              rmb       1               ; minute
rtchour             rmb       1               ; hour and the 12 hour flag in bit 7
rtcdate             rmb       1               ; day of the month
rtcmonth            rmb       1               ; month
rtcday              rmb       1               ; day of the week
rtcyear             rmb       1               ; year from 0 to 99
rtcprot             rmb       1               ; write protect flag which is part of the burst
rtcxxx              rmb       23              ; the rest of the 31 bytes of memory

txtbuf              rmb       80              ; the text buffer that is never used
                    rmb       200             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /mc09rtc/       ; the module name
                    fcb       edition         ; the edition number

* the messages. The first two have no carriage return, so their length
* is taken from the labels after them
WrMsg               fcc       'RTC updated from system time' ; shown after writing to the clock chip
WrMsgE
RdMsg               fcc       'System time updated from RTC' ; shown after setting the system time
RdMsgE

* the heads and tails of the lines that the dump shows
DMsg1               fcc       'Yr Mo Dt Hr Mi Se' ; the parts of the time packet
                    fcb       C$CR            ; end of the line
DMsg2               fcc       '        NitrOS9 binary "time packet"' ; shown after the time packet
                    fcb       C$CR            ; end of the line
DMsg3               fcc       'Se Mi Hr Dt Mo Dy Yr Pr' ; the registers of the clock chip
                    fcb       C$CR            ; end of the line
DMsg4               fcc       '  DS1302 RTC BCD Date/protection' ; shown after the registers
                    fcb       C$CR            ; end of the line
DMsg5               fcc       '                       trickle' ; shown after the trickle charge register
                    fcb       C$CR            ; end of the line
DMsg6               fcc       '  RAM'         ; shown after the first eight bytes of memory
DMsg7               fcb       C$CR            ; end of the line and also an empty line

* the start of the program. X points at the parameters. Both the clock
* chip and the system time are read first, whatever the option is
start               pshs      x               ; save the pointer to the parameters

                    lbsr      initio          ; set up the port
                    lda       #$BF            ; the command to read all the clock registers
                    ldx       #8              ; there are eight of them
                    leay      rtcbuf,u        ; point at the buffer for the registers
                    lbsr      rd_n            ; read them

                    leax      sysbuf,u        ; point at the time packet
                    os9       F$Time          ; get the system time
                    bcs       badexit         ; branch if that failed

                    puls      x               ; point at the parameters
                    lda       ,x+             ; get the first character
                    cmpa      #'-             ; does an option start here
                    bne       badexit         ; branch if not
                    lda       ,x+             ; get the letter of the option
                    anda      #$df            ; make it upper case
                    cmpa      #'R             ; is it the option to read the clock chip
                    beq       read            ; branch if so
                    cmpa      #'W             ; is it the option to write to the clock chip
                    lbeq      write           ; branch if so
                    cmpa      #'D             ; is it the option to show everything
                    lbeq      dump            ; branch if so

* the option is missing or unknown, or the system time cannot be read.
* The carry is set, but the exit status is in B and that is zero
badexit             clrb                      ; the exit status is zero
                    orcc      #Carry          ; set carry as if to show an error
                    os9       F$Exit          ; leave the program

* set the system time from the clock chip. The registers hold binary
* coded decimal and have been read already
read                lda       <rtcsec         ; get the second
                    anda      #$7f            ; drop the clock halt flag
                    bsr       bcd2bin         ; make it binary
                    sta       <syssec         ; put it in the time packet

                    lda       <rtcmin         ; get the minute
                    bsr       bcd2bin         ; make it binary
                    sta       <sysmin         ; put it in the time packet

                    lda       <rtchour        ; get the hour
                    anda      #$3f            ; drop the 12 hour flag
                    bsr       bcd2bin         ; make it binary
                    sta       <syshour        ; put it in the time packet

                    lda       <rtcdate        ; get the day of the month
                    bsr       bcd2bin         ; make it binary
                    sta       <sysdate        ; put it in the time packet

                    lda       <rtcmonth       ; get the month
                    bsr       bcd2bin         ; make it binary
                    sta       <sysmonth       ; put it in the time packet

                    lda       <rtcyear        ; get the year
                    bsr       bcd2bin         ; make it binary
                    adda      #100            ; count it from 1900
                    sta       <sysyear        ; put it in the time packet

                    leax      sysbuf,u        ; point at the time packet
                    os9       F$STime         ; set the system time

                    leax      >RdMsg,pcr      ; point at the message
                    ldy       #RdMsgE-RdMsg   ; get its length
                    lbra      prexit          ; write it and leave

* convert the binary coded decimal number in A to binary. For example
* $10 becomes $0A. Only the condition codes and A change. The tens
* digit is already in the place for 16, so half of it is 8 times the
* digit and an eighth is twice the digit. The two together make 10
* times the digit. The shift keeps the top bit, so the result is wrong
* for numbers from 80
bcd2bin             pshs      b               ; save the register
                    tfr       a,b             ; take a copy
                    anda      #$0f            ; keep the units
                    andb      #$f0            ; keep the tens
                    asrb                      ; make them 8 times the digit
                    pshs      b               ; put that on the stack
                    adda      ,s+             ; add it to the units
                    asrb                      ; make them 4 times the digit
                    asrb                      ; make them twice the digit
                    pshs      b               ; put that on the stack
                    adda      ,s+             ; add it as well
                    puls      b,pc            ; restore the register and return

* convert the binary number in A to binary coded decimal. For example
* $16 becomes $22. Only the condition codes and A change. It takes 10
* away until less than 10 is left and counts the tens in the high
* digit of B
bin2bcd             pshs      b               ; save the register
                    clrb                      ; there are no tens so far
bcdnxt              cmpa      #$0a            ; is there a ten left
                    blo       bcddone         ; branch if not
                    addb      #$10            ; count a ten
                    suba      #$0a            ; take it away
                    bra       bcdnxt          ; look for another one

bcddone             pshs      b               ; put the tens on the stack
                    adda      ,s+             ; add them to the units
                    puls      b,pc            ; restore the register and return

* set the clock chip from the system time. The time packet has been
* filled already
write               lda       <syssec         ; get the second
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtcsec         ; save it with the clock halt flag clear

                    lda       <sysmin         ; get the minute
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtcmin         ; save it for the chip

                    lda       <syshour        ; get the hour
                    anda      #$3f            ; choose the 24 hour clock
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtchour        ; save it for the chip

                    lda       <sysdate        ; get the day of the month
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtcdate        ; save it for the chip

                    lda       <sysmonth       ; get the month
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtcmonth       ; save it for the chip

                    lda       #1              ; the day of the week is not used
                    sta       <rtcday         ; but give the chip one that is valid

                    lda       <sysyear        ; get the year counted from 1900
                    suba      #100            ; count it from 2000 which is wrong for earlier years
                    bsr       bin2bcd         ; make it binary coded decimal
                    sta       <rtcyear        ; save it for the chip

                    lbsr      initio          ; set up the port
                    lda       #$BE            ; the command to write all the clock registers
                    ldx       #8              ; there are eight of them
                    leay      rtcbuf,u        ; point at the values for them
                    lbsr      wr_n            ; write them

                    leax      >WrMsg,pcr      ; point at the message
                    ldy       #WrMsgE-WrMsg   ; get its length
                    lbra      prexit          ; write it and leave

* show the system time, the clock registers, the trickle charge
* register and the 31 bytes of memory in the clock chip.
*
* Yr Mo Dt Hr Mi Se
* xx xx xx xx xx xx         NitrOS9 binary "time packet"
*
* Se Mi Hr Dt Mo Dy Yr Pr
* xx xx xx xx xx xx xx xx   DS1302 RTC BCD Date/protection
* xx                        trickle
* xx xx xx xx xx xx xx xx   RAM
* xx xx xx xx xx xx xx xx
* xx xx xx xx xx xx xx xx
* xx xx xx xx xx xx xx
*
* The text buffer is reached relative to the program counter, but its
* symbol is an offset in the data area. The text therefore goes into
* this module itself, over the two messages at its start
dump                leax      >DMsg1,pcr      ; point at the names of the parts of the time packet
                    ldy       #80             ; write no more than this
                    lbsr      prbufb          ; write the line

                    leay      sysbuf,u        ; point at the time packet
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #6              ; it has six bytes
                    lbsr      hex2buf         ; make them hexadecimal text
                    ldy       #18             ; two digits and a space for each
                    lbsr      prbufa          ; write the text

                    leax      >DMsg2,pcr      ; point at the text after them
                    ldy       #80             ; write no more than this
                    lbsr      prbufb          ; write it and end the line

                    leax      >DMsg7,pcr      ; point at an empty line
                    ldy       #80             ; write no more than this
                    lbsr      prbufb          ; write it

                    leax      >DMsg3,pcr      ; point at the names of the registers
                    ldy       #80             ; write no more than this
                    lbsr      prbufb          ; write the line

                    leay      rtcbuf,u        ; point at the registers
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #8              ; there are eight of them
                    lbsr      hex2buf         ; make them hexadecimal text
                    ldy       #24             ; two digits and a space for each
                    lbsr      prbufa          ; write the text

                    leax      >DMsg4,pcr      ; point at the text after them
                    ldy       #80             ; write no more than this
                    lbsr      prbufb          ; write it and end the line

* read the trickle charge register, which is not part of the burst,
* and show it
                    leay      rtcbuf,u        ; point at the buffer
                    lda       #$91            ; the command to read the trickle charge register
                    lbsr      putcmd          ; send it
                    lbsr      getbyte         ; get the register
                    sta       ,y+             ; put it in the buffer
                    lbsr      endtrans        ; end the transfer

                    leay      rtcbuf,u        ; point at the buffer
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #1              ; there is one byte
                    lbsr      hex2buf         ; make it hexadecimal text
                    ldy       #3              ; two digits and a space
                    lbsr      prbufa          ; write the text

                    leax      >DMsg5,pcr      ; point at the text after it
                    ldy       #80             ; write no more than this
                    bsr       prbufb          ; write it and end the line

* read the memory of the chip and show it in lines of eight bytes,
* with seven in the last line
                    leay      rtcbuf,u        ; point at the buffer
                    lda       #$FF            ; the command to read all the memory
                    ldx       #31             ; there are 31 bytes
                    leay      rtcbuf,u        ; point at the buffer again
                    lbsr      rd_n            ; read them

                    leay      rtcbuf,u        ; point at the first eight bytes
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #8              ; there are eight
                    bsr       hex2buf         ; make them hexadecimal text
                    ldy       #24             ; two digits and a space for each
                    bsr       prbufa          ; write the text

                    leax      >DMsg6,pcr      ; point at the text after them
                    ldy       #80             ; write no more than this
                    bsr       prbufb          ; write it and end the line

                    leay      rtcbuf+8,u      ; point at the next eight bytes
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #8              ; there are eight
                    bsr       hex2buf         ; make them hexadecimal text
                    lda       #C$CR           ; end the line
                    sta       ,x+             ; after the last space
                    ldy       #25             ; two digits and a space for each and the end of the line
                    bsr       prbufa          ; write the line

                    leay      rtcbuf+16,u     ; point at the next eight bytes
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #8              ; there are eight
                    bsr       hex2buf         ; make them hexadecimal text
                    lda       #C$CR           ; end the line
                    sta       ,x+             ; after the last space
                    ldy       #25             ; two digits and a space for each and the end of the line
                    bsr       prbufa          ; write the line

                    leay      rtcbuf+24,u     ; point at the last seven bytes
                    leax      >txtbuf,pcr     ; point at the text buffer
                    lda       #7              ; there are seven
                    bsr       hex2buf         ; make them hexadecimal text
                    lda       #C$CR           ; end the line
                    sta       ,x+             ; after the last space
                    ldy       #22             ; two digits and a space for each and the end of the line
                    leax      >txtbuf,pcr     ; point at the text buffer

* write the Y bytes at X and leave the program
prexit              bsr       prbufb          ; write the text
                    clrb                      ; there was no error
                    os9       F$Exit          ; leave the program

* write Y bytes of the text buffer
prbufa              leax      >txtbuf,pcr     ; point at the text buffer

* write the Y bytes at X, or up to a carriage return. The program ends
* if that fails
prbufb              lda       #1              ; write to standard output
                    os9       I$Writln        ; write the text
                    bcs       prbad           ; branch if that failed
                    rts                       ; return to the caller

prbad               os9       F$Exit          ; leave with the error in B

* convert the A bytes at Y to hexadecimal text at X, with a space
* after each. On return X and Y point past the text and the bytes, and
* A, B and the condition codes have changed
hex2buf             ldb       ,y+             ; get a byte
                    bsr       Byte2Hex        ; add its two digits
                    ldb       #C$SPAC         ; put a space
                    stb       ,x+             ; after them
                    deca                      ; count down the bytes
                    bne       hex2buf         ; branch if there are more
                    rts                       ; return to the caller

* put the byte in B at X as two hexadecimal digits. B, X and the
* condition codes change
Byte2Hex            pshs      b               ; save the byte
                    andb      #$F0            ; keep the high digit
                    lsrb                      ; move it down
                    lsrb                      ; to the low half
                    lsrb                      ; of the byte
                    lsrb                      ; one bit at a time
                    bsr       Nibl2Hex        ; add the high digit
                    puls      b               ; get the byte again
                    andb      #$0F            ; keep the low digit

* put the digit in B at X
Nibl2Hex            cmpb      #$09            ; is it above nine
                    bls       n@              ; branch if not
                    addb      #$07            ; move up to the letters
n@                  addb      #'0             ; make it a character
                    stb       ,x+             ; put it in the text
                    rts                       ; return to the caller

* read a burst from the clock chip. A is the command, X the number of
* bytes and Y where they go. The port must be set up. The count is
* kept on the stack as getbyte changes X
rd_n                pshs      x               ; save the count

                    lbsr      putcmd          ; send the command

rd_nxt              lbsr      getbyte         ; read a byte
                    sta       ,y+             ; put it in the buffer
                    puls      x               ; get the count
                    leax      -1,x            ; count down the bytes
                    pshs      x               ; save the count again
                    bne       rd_nxt          ; branch if there are more
                    bsr       endtrans        ; end the transfer

                    puls      x,pc            ; drop the count and return

* write a burst to the clock chip. A is the command, X the number of
* bytes and Y where they come from. The port must be set up. The chip
* is write protected except while this runs
wr_n                pshs      x               ; save the count
                    pshs      a               ; save the command

                    lda       #$8e            ; the command to write the protect register
                    lbsr      putcmd          ; send it
                    clra                      ; allow writing
                    lbsr      putbyte         ; send that
                    bsr       endtrans        ; end the transfer

                    puls      a               ; get the command
                    lbsr      putcmd          ; send it

wr_nxt              lda       ,y+             ; get a byte
                    lbsr      putbyte         ; send it
                    puls      x               ; get the count
                    leax      -1,x            ; count down the bytes
                    pshs      x               ; save the count again
                    bne       wr_nxt          ; branch if there are more
                    bsr       endtrans        ; end the transfer

                    lda       #$8e            ; the command to write the protect register
                    bsr       putcmd          ; send it
                    lda       #$80            ; forbid writing
                    bsr       putbyte         ; send that
                    bsr       endtrans        ; end the transfer

                    puls      x,pc            ; drop the count and return

* the routines that drive the DS1302 clock chip. Call initio once.
* After that a transfer is putcmd, then putbyte or getbyte for each
* byte, then endtrans. The enable and clock lines are always outputs.
* The data line is an input except while putbyte sends, and it can
* float as the chip has a pull down on it. The clock registers must be
* read and written in one burst, as the chip then holds them still.
* Without that a carry between two of them could be missed. Set up the
* port. A, B and the condition codes change
initio              clrb                      ; all lines are low
                    lda       #GPDAT0         ; choose the data register
                    sta       GPIOADR         ; of the port
                    stb       GPIODAT         ; make the lines low
                    lda       #GPDDR1         ; choose the direction register
                    sta       GPIOADR         ; of the port
                    incb                      ; only the data line is an input
                    stb       GPIODAT         ; set the directions
                    rts                       ; return to the caller

* end a transfer. This takes the enable line low and waits for the 4
* microseconds that the chip needs to recover. No register changes.
*
*        v-------------- send pattern ---------------------V
* CE   H LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL L
* CLK  L LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL L
* DAT  z zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz z
*      ^-assumed on entry            xsition(if any) on exit-^
*
*        -------------------------------------------------->
*        wait 4us in this state to meet recovery time
endtrans            pshs      a,cc            ; save the registers
                    lda       #GPDAT0         ; choose the data register
                    sta       GPIOADR         ; of the port
                    clr       GPIODAT         ; make the enable line low

                    bsr       wait1us         ; wait for the chip
                    bsr       wait1us         ; to recover
                    bsr       wait1us         ; which takes it
                    bsr       wait1us         ; 4 microseconds
                    puls      a,cc,pc         ; restore the registers and return

* start a transfer and send the command byte in A. All the lines must
* be low on entry, and the enable line is high on return. A, B, X and
* the condition codes change. The first picture is for this routine
* and the second is for putbyte, which it goes on to.
*
*        v-------------- send pattern ---------------------V
* CE   L HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH H
* CLK  L LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL L
* DAT  z zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz z
*      ^-assumed on entry            xsition(if any) on exit-^
*
*        -------------------------------------------------->
*        3us
*
*        v-------------- send pattern ---------------------V
* CE   H HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH H
* CLK  L LLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHHHH L
* DAT  z 000000111111222222333333444444555555666666777777zzz z
*      ^-assumed on entry            xsition(if any) on exit-^
*
*        <-> 1us high and low time on CLK
putcmd              pshs      a               ; save the command
                    lda       #GPDAT0         ; choose the data register
                    sta       GPIOADR         ; of the port
                    lda       #RTCCE          ; make the enable line high
                    sta       GPIODAT         ; to start the transfer

                    bsr       wait1us         ; the chip needs
                    bsr       wait1us         ; 3 microseconds
                    bsr       wait1us         ; before the first clock

                    puls      a               ; get the command
                    bra       putbyte         ; send it

* send the byte in A, lowest bit first. The enable line must be high.
* A, B, X and the condition codes change.
*
*        v-------------- send pattern ---------------------V
* CE   H HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH H
* CLK  L LLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHHHH L
* DAT  z 000000111111222222333333444444555555666666777777zzz z
*      ^-assumed on entry            xsition(if any) on exit-^
*
*        <-> 1us high and low time on CLK
putbyte             ldb       #GPDDR1         ; choose the direction register
                    stb       GPIOADR         ; of the port
                    clr       GPIODAT         ; make the data line an output

                    ldb       #GPDAT0         ; choose the data register
                    stb       GPIOADR         ; of the port

                    ldx       #8              ; there are eight bits to send
pblop               tfr       a,b             ; take what is left of the byte
                    andb      #$1             ; keep the next bit
                    orb       #RTCCE          ; keep the chip enabled and the clock low
                    stb       GPIODAT         ; put the bit on the data line
                    bsr       wait1us         ; let it settle
                    eorb      #RTCCLK         ; take the clock high
                    stb       GPIODAT         ; so the chip takes the bit
                    bsr       wait1us         ; hold it there
                    rora                      ; move the next bit down
                    leax      -1,x            ; count down the bits
                    bne       pblop           ; branch if there are more

                    ldb       #GPDDR1         ; choose the direction register
                    stb       GPIOADR         ; of the port
                    ldb       #1              ; only the data line is an input
                    stb       GPIODAT         ; let go of the data line
                    bsr       wait1us         ; wait a little

                    lda       #GPDAT0         ; choose the data register
                    sta       GPIOADR         ; of the port
                    lda       #RTCCE          ; take the clock low
                    sta       GPIODAT         ; with the chip still enabled

                    rts                       ; return to the caller

* read a byte into A, lowest bit first. B, X and the condition codes
* change. The falling clock edge that brings the first bit came before
* this is called. The last edge here brings the first bit of another
* byte, which does no harm if none is read, as taking the enable line
* low stops everything.
*
*        v-------------- send pattern ------------------V
* CE   H HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH H
* CLK  L LLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHHLLLHHH L
* DAT  z 000000111111222222333333444444555555666666777777 0
*      ^-assumed on entry         xsition(if any) on exit-^
getbyte             ldb       #GPDAT0         ; choose the data register
                    stb       GPIOADR         ; of the port

                    ldx       #8              ; there are eight bits to read
gblop               bsr       wait1us         ; wait with the clock low
                    ldb       #RTCCE|RTCCLK   ; take the clock high
                    stb       GPIODAT         ; with the chip enabled
                    ldb       GPIODAT         ; get the data line in bit 0
                    rorb                      ; move it to carry
                    rora                      ; and in at the top of the byte
                    bsr       wait1us         ; wait with the clock high
                    ldb       #RTCCE          ; take the clock low
                    stb       GPIODAT         ; to bring the next bit

                    leax      -1,x            ; count down the bits
                    bne       gblop           ; branch if there are more
                    rts                       ; return to the caller

* wait for about a microsecond with the call and the return. The
* number of nops was never tuned. No register changes
wait1us             nop                       ; each of these takes
                    nop                       ; two cycles
                    nop                       ; to pass
                    nop                       ; the time
                    nop                       ; for the chip
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
