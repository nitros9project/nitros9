********************************************************************
* mdir - Show module directory
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??
*
*   6      2003/01/14  Boisy G. Pitre
* Changed option to -e, optimized slightly.
*
*   7      2003/08/25  Rodney V. Hamilton
* Fixed leading zero suppression, more optimizations.

                    nam       mdir
                    ttl       Show module directory

                    use       defsfile        ; the system definitions

* Set to 1 to include screen size checks for varying monitor widths
INCLUDE_SCREENSIZE_CODE equ       1           ; look at the width of the screen

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       7
stdout              set       1               ; the path of standard output

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
mdstart             rmb       2               ; the start of the module directory
mdend               rmb       2               ; the end of the module directory
parmptr             rmb       2               ; where the parameters start
zflag               rmb       1               ; how many zeros in front to show as spaces
bufptr              rmb       2               ; where the next character of the line goes
datebuf             rmb       3               ; the year month and day
timebuf             rmb       3               ; the hour minute and second
nmwdth              rmb       1               ; the width of a name column
strtcol             rmb       1               ; the last column where a name can start
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
narrow              rmb       1               ; not zero for a screen of 32 columns
                    endc
buffer              rmb       80              ; the line being built
                    rmb       200             ; room for the stack
                    rmb       250             ; room for the parameters
size                equ       .               ; the size of the data area

name                fcs       /mdir/          ; the module name
                    fcb       edition         ; the edition number

* the headings. The long one is for wide screens and the short one is
* for a screen of 32 columns
tophead             fcb       C$LF            ; start with an empty line
                    fcs       "  Module directory at " ; the text before the time
ltitle              fcb       C$LF            ; start with an empty line
                    fcc       "Addr Size Typ Rev Attr Use Module name" ; the names of the columns
                    fcb       C$LF            ; go to the next line
                    fcc       "---- ---- --- --- ---- --- ------------" ; a line under the names
                    fcb       C$CR            ; end of the long heading
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
stitle              fcb       C$LF            ; start with an empty line
                    fcc       "Addr Size Ty Rv At Uc   Name" ; the names of the columns
                    fcb       C$LF            ; go to the next line
                    fcc       "---- ---- -- -- -- -- ---------" ; a line under the names
                    fcb       C$CR            ; end of the short heading
                    endc

* choose the width of the name columns. The two are set as a pair,
* with the width in A and the last starting column in B. A device that
* does not know the width of its screen gets 80 columns
start               stx       <parmptr        ; save where the parameters start
                    clr       <zflag          ; show all zeros
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    clr       <narrow         ; assume a wide screen
                    lda       #stdout         ; ask the device of standard output
                    ldb       #SS.ScSiz       ; ask for the size of its screen
                    os9       I$GetStt        ; get it
                    bcc       ScSzOk          ; branch if it is known
                    cmpb      #E$UnkSvc       ; is it just not known
                    lbne      Exit            ; branch if not to leave with the error
                    bra       Do80            ; take 80 columns

ScSzOk              cmpx      #80             ; are there 80 columns
                    blt       Chk51           ; branch if there are fewer
                    endc
Do80                ldd       #$0C30          ; columns of 12 with the last at 48
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    bra       SetSize         ; go and save them

Chk51               cmpx      #51             ; are there 51 columns
                    blt       Do32            ; branch if there are fewer
Do51                ldd       #$0C28          ; columns of 12 with the last at 40
                    bra       SetSize         ; go and save them

Do32                inc       <narrow         ; the screen is narrow
                    ldd       #$0A15          ; columns of 10 with the last at 21
                    endc
SetSize             std       <nmwdth         ; save the width and the last column

* show the heading with the time
                    leay      >tophead,pcr    ; point at the heading
                    leax      <buffer,u       ; point at the line buffer
                    stx       <bufptr         ; start the line there
                    lbsr      CopyStr         ; add the heading to the line
                    leax      datebuf,u       ; point at the date and time
                    os9       F$Time          ; get them from the system
                    leax      timebuf,u       ; point at the time
                    lbsr      PrtTim          ; add the time to the line
                    lbsr      PrtBuf          ; write the line
                    ldx       >D.ModDir       ; get the start of the module directory
                    stx       <mdstart        ; save it
                    ldd       >D.ModDir+2     ; get the end of the module directory
                    std       <mdend          ; save it
                    leax      -MD$ESize,x     ; step back as the loop steps on first
                    ldy       <parmptr        ; point at the parameters
                    ldd       ,y+             ; get the first two characters
                    andb      #$DF            ; make the letter upper case
                    cmpd      #'-*256+'E      ; is it the option for all the details
                    bne       PrtTtl40        ; branch if not to show only the names

* show all the details of each module
                    leax      >ltitle,pcr     ; point at the long heading
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    tst       <narrow         ; is the screen narrow
                    beq       PrtTtl          ; branch if not
                    leax      >stitle,pcr     ; point at the short heading
                    endc

PrtTtl              ldy       #80             ; write no more than this
                    lda       #stdout         ; write to standard output
                    os9       I$WritLn        ; write the first line of the heading
                    ldx       <mdstart        ; point at the module directory
                    bra       ChkEnt40        ; start with the first entry

* show only the names, in columns. X points at the directory entry
loop                ldy       MD$MPtr,x       ; get the address of the module
                    beq       PrtTtl40        ; branch if the entry is not in use
                    ldd       M$Name,y        ; get the offset of its name
                    leay      d,y             ; point at the name
                    lbsr      CopyStr         ; add it to the line
PrtTtl10            lbsr      OutSP           ; add a space
                    ldb       <bufptr+1       ; get where the next character goes
                    subb      #buffer         ; make that a column
                    cmpb      <strtcol        ; is it past the last starting column
                    bhi       PrtTtl30        ; branch if so to write the line
PrtTtl20            subb      <nmwdth         ; take away a column width
                    bhi       PrtTtl20        ; branch if there is more to take
                    bne       PrtTtl10        ; branch if not yet at the start of a column
                    bra       PrtTtl40        ; go on to the next module

PrtTtl30            lbsr      PrtBuf          ; write the line
PrtTtl40            leax      MD$ESize,x      ; point at the next entry
                    cmpx      <mdend          ; is this the end of the directory
                    bcs       loop            ; branch if not
                    lbsr      PrtBuf          ; write the last line
                    bra       ExitOk          ; leave the program

* show a line of details for the entry at X. An entry starts with the
* address of the module, which is zero if the entry is not in use
ChkEnt              ldy       MD$MPtr,x       ; get the address of the module
                    beq       ChkEnt35        ; branch if the entry is not in use
                    ldd       MD$MPtr,x       ; get the address again to show it
                    bsr       Out4HS          ; add it in hexadecimal
                    ldd       M$Size,y        ; get the size of the module
                    bsr       Out4HS          ; add it in hexadecimal
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    tst       <narrow         ; is the screen narrow
                    bne       ChkEnt10        ; branch if so to save a column
                    endc
                    bsr       OutSP           ; add a space
ChkEnt10            lda       M$Type,y        ; get the type and language
                    bsr       out2HS          ; add them in hexadecimal
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    tst       <narrow         ; is the screen narrow
                    bne       ChkEnt20        ; branch if so to save a column
                    endc
                    bsr       OutSP           ; add a space
ChkEnt20            lda       M$Revs,y        ; get the attributes and revision
                    anda      #RevsMask       ; keep only the revision
                    bsr       out2HS          ; add it in hexadecimal
                    ldb       M$Revs,y        ; get the attributes again
                    lda       #'r             ; the letter for a module that can be shared
                    bsr       PrAtt           ; add it if bit 7 is set
                    ifne      INCLUDE_SCREENSIZE_CODE ; only if the width of the screen is used
                    tst       <narrow         ; is the screen narrow
                    bne       ChkEnt30        ; branch if so to leave out the others
                    endc
                    lda       #'w             ; the letter for a module that can be written to
                    bsr       PrAtt           ; add it if bit 6 is set
                    lda       #'3             ; the digit for a module in 6309 native mode
                    bsr       PrAtt           ; add it if bit 5 is set
                    lda       #'?             ; bit 4 has no meaning
                    bsr       PrAtt           ; add this if it is set
ChkEnt30            bsr       OutSP           ; add a space
                    bsr       OutSP           ; add another space
                    lda       MD$Link,x       ; get the low byte of the link count
                    bsr       out2HS          ; add it in hexadecimal
                    ldd       M$Name,y        ; get the offset of the name
                    leay      d,y             ; point at the name
                    bsr       CopyStr         ; add it to the line
                    bsr       PrtBuf          ; write the line
ChkEnt35            leax      MD$ESize,x      ; point at the next entry
ChkEnt40            cmpx      <mdend          ; is this the end of the directory
                    bcs       ChkEnt          ; branch if not

ExitOk              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* add the number in D to the line in hexadecimal, in four places with
* spaces for the zeros in front, then a space. The count in zflag says
* how many more digits can be shown as a space, which keeps the last
* digit
Out4HS              inc       <zflag          ; allow for two more spaces
                    inc       <zflag          ; as there are two more digits
                    bsr       Byt2Hex         ; add the high byte
                    dec       <zflag          ; leave one for the low byte
                    tfr       b,a             ; take the low byte

* add the number in A to the line in hexadecimal, in two places, then
* a space
out2HS              bsr       Byt2Hex         ; add the byte
                    bra       OutSP           ; add a space

* add the byte in A as two digits, with a space for a zero in front
Byt2Hex             inc       <zflag          ; one more digit can be a space
                    pshs      a               ; save the byte
                    lsra                      ; move the high digit
                    lsra                      ; down to the low half
                    lsra                      ; of the byte
                    lsra                      ; one bit at a time
                    bsr       Byt2Hex10       ; add the high digit
                    puls      a               ; get the byte again
                    anda      #$0F            ; keep only the low digit
Byt2Hex10           bne       Byt2Hex20       ; branch if the digit is not a zero
                    tst       <zflag          ; can it be a space
                    bgt       OutZSP          ; branch if so
Byt2Hex20           clr       <zflag          ; show all the zeros after this one
                    adda      #'0             ; make it a character
                    cmpa      #'9             ; is it above the digit nine
                    bls       ApndA           ; branch if not
                    adda      #$07            ; move up to the letters
                    bra       ApndA           ; add it to the line

OutZSP              dec       <zflag          ; count down the zeros that can be spaces

* add a space to the line
OutSP               lda       #C$SPAC         ; get a space

* add the character in A to the line
ApndA               pshs      x               ; save the register
                    ldx       <bufptr         ; get where the next character goes
                    sta       ,x+             ; put it there
                    stx       <bufptr         ; save where the one after it goes
                    puls      pc,x            ; restore the register and return

* show an attribute. The next bit of B is the attribute and A is its
* character. A full stop stands for one that is not set
PrAtt               rolb                      ; get the next bit
                    bcs       ApndA           ; branch if it is set to add the character
                    lda       #'.             ; use a full stop for it
                    bra       ApndA           ; add that to the line

* add the text at Y to the line. The text ends at the character with
* its top bit set
CopyStr             lda       ,y              ; get a character
                    anda      #$7F            ; clear its top bit
                    bsr       ApndA           ; add it to the line
                    lda       ,y+             ; get it again to test the top bit
                    bpl       CopyStr         ; branch if it was not the last one
                    rts                       ; return to the caller

* write the line and start an empty one
PrtBuf              pshs      y,x,a           ; save the registers
                    lda       #C$CR           ; end the line
                    bsr       ApndA           ; with a carriage return
                    leax      <buffer,u       ; point at the line
                    stx       <bufptr         ; start the next line there
                    ldy       #80             ; write no more than this
                    lda       #stdout         ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,a        ; restore the registers and return

* add the time at X to the line as hours, minutes and seconds with
* colons between them
PrtTim              bsr       Byt2ASC         ; add the hours
                    bsr       Colon           ; add the minutes and return here for the seconds
Colon               lda       #':             ; put a colon in front
                    bsr       ApndA           ; add it to the line

* add the byte at X to the line as two decimal digits and step X past
* it. The hundreds are taken away but not shown, as no part of the
* time has any
Byt2ASC             ldb       ,x+             ; get the byte
Hundreds            subb      #100            ; take away a hundred
                    bcc       Hundreds        ; branch if there was one to take
Tens                lda       #'9+1           ; start one above the digit nine
TensLoop            deca                      ; count down a ten
                    addb      #10             ; give it back
                    bcc       TensLoop        ; branch if the rest is still below zero
                    bsr       ApndA           ; add the tens digit
                    tfr       b,a             ; take the units
                    adda      #'0             ; make them a character
                    bra       ApndA           ; add it to the line

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
