********************************************************************
* TunePort - Tune Printer Port
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   3      2005/10/22    Robert Gault
* Patched the calculation for the beginning of the baud table to
* accommodate both Level1 and Level2

                    nam       TunePort
                    ttl       Tune Printer Port

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; 1 to include the help text

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       3

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. It ends too early, as numbuf needs more and the name
* of the driver is at 25, but the system gives a program whole pages
baud                rmb       1               ; the baud rate code
portpath            rmb       1               ; the path of the port
setopt              rmb       1               ; not zero if there is an option
datastart           rmb       2               ; the start of the data area
value               rmb       2               ; the loop delay
temp                rmb       2               ; a word for the arithmetic
parmptr             rmb       1               ; the parameters
parmlow             rmb       1               ; the low byte of that
modptr              rmb       2               ; the module that is linked
entryptr            rmb       2               ; the entry point of the driver
delayptr            rmb       2               ; the delay for this baud rate in the driver
digitptr            rmb       1               ; where the next digit goes
digitlow            rmb       1               ; the low byte of that
numbuf              rmb       3               ; a number as text
size                equ       .               ; the size of the data area

name                fcs       /TunePort/      ; the module name
                    fcb       edition         ; the edition number

* the messages
AdjPmpt             fcb       C$CR            ; start
                    fcb       C$LF            ; on a new line
                    fcc       " TO ADJUST YOUR PORT ENTER A" ; what to do
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "NEW VALUE FOR THE LOOP DELAY" ; what to do
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "AFTER THE PROMPT AND CURRENT" ; what to do
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "VALUE ARE GIVEN. HIT [ENTER]" ; what to do
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "TO END."       ; what to do
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
PmptLen             equ       *-AdjPmpt       ; its length

DoneMsg             fcb       C$LF            ; start
                    fcb       C$CR            ; on a new line
                    fcb       $20             ; with a space
                    fcc       "YOUR PORT IS NOW ADJUSTED FOR" ; what was done
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "THE CURRENT BAUD RATE AND THE" ; what was done
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "CRC OF THE MODULE HAS BEEN UP-" ; what was done
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "DATED.  TO MAKE THE CHANGE" ; how to keep it
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "PERMANENT IN THE BOOT USE THE" ; how to keep it
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "COBBLER OR OS9GEN UTILITIES" ; how to keep it
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "OR THE -S OPTION OF TUNEPORT" ; how to keep it
                    fcb       C$CR            ; end of the line
                    fcc       "AT SYSTEM STARTUP" ; how to keep it
                    fcb       C$CR            ; end of the line
DoneLen             equ       *-DoneMsg       ; its length

                    ifne      DOHELP          ; only with the help text
HelpMsg             fcc       "USE:TUNEPORT </P OR /T1> [-OPT]" ; how to use the program
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "    ADJUST BAUD RATE DELAY ON" ; what it does
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "    SERIAL PORTS." ; what it does
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "Opt: -S=VALUE TO SET LOOP DELAY" ; the option
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "        FOR CURRENT BAUD VALUE" ; what it is for
                    fcb       C$CR            ; end of the line
HelpLen             equ       *-HelpMsg       ; its length
                    endc

ErrMsg              fcc       "TUNEPORT: CURRENT BAUD RATE" ; shown if the baud rate code is above 6
                    fcb       C$CR            ; end of
                    fcb       C$LF            ; the line
                    fcc       "IS OUT OF RANGE" ; the rest of it
                    fcb       C$CR            ; end of the line
ErrLen              equ       *-ErrMsg        ; its length
Bell                fcb       C$BELL          ; sounds the bell

TestNow             fcb       C$CR            ; start a new line
                    fcc       "NOW TESTING ....." ; shown before the test line
TestLen             equ       *-TestNow       ; its length

NewVMsg             fcb       C$CR            ; start a new line
                    fcc       "NEW VALUE = "  ; asks for a value
NewVLen             equ       *-NewVMsg       ; its length

CurVMsg             fcb       C$LF            ; start
                    fcb       C$CR            ; on a
                    fcb       C$LF            ; new line
                    fcc       "CURRENT VALUE = " ; shown before the value
CurVLen             equ       *-CurVMsg       ; its length

TestMsg             fcc       " This is a test line for the TunePort utility" ; the line to print as a test
                    fcb       C$CR            ; end of the line
TMsgLen             equ       *-TestMsg       ; its length

* the start of the program. X points at the parameters, which are the
* name of the port and maybe the option -s=. The driver of the port
* has a table of the delays for the baud rates just before its entry
* point, and this program changes one of them
start               stu       <datastart      ; save the start of the data area
                    clr       <setopt         ; no option yet
                    lbsr      SkipSpaces      ; skip the spaces in front
                    stx       <parmptr        ; save where the name starts
                    cmpb      #C$CR           ; is there none
                    lbeq      ShowHelp        ; branch if so
                    cmpb      #'/             ; does it start with a slash
                    lbne      ShowHelp        ; branch if not
                    lda       #Devic+Objct    ; a device descriptor
                    leax      $01,x           ; step past the slash
                    os9       F$Link          ; find it
                    lbcs      Exit            ; branch if it is not there
                    stu       <modptr         ; save its address
                    lda       <M$DTyp,u       ; get the type of the device
                    ldu       <datastart      ; point at the data area again
                    cmpa      #DT.SCF         ; is it a character device
                    lbne      ShowHelp        ; branch if not
                    ldy       <modptr         ; point at the descriptor
                    leax      <IT.BAU,y       ; point at the baud rate
                    lda       ,x              ; get it
                    anda      #$0F            ; take only the code
                    cmpa      #6              ; is it in the table
                    lbgt      BaudErr         ; branch if not
                    sta       <baud           ; save it

* copy the name of the driver to the data area with a carriage return
* after it
                    leax      M$PDev,y        ; point at the offset of the name
                    ldd       ,x              ; get it
                    leax      d,y             ; point at the name
                    leay      <$19,u          ; point at the space for it
CopyDriver          lda       ,x+             ; get a character
                    bmi       DriverEnd       ; branch if it is the last one
                    sta       ,y+             ; copy it
                    bra       CopyDriver      ; do the next one

DriverEnd           anda      #$7F            ; drop the bit that marks the end
                    sta       ,y+             ; copy the last one
                    lda       #C$CR           ; end
                    sta       ,y+             ; the name
                    ldu       <modptr         ; point at the descriptor
                    os9       F$UnLink        ; let it go
                    lbcs      Exit            ; branch if that failed
                    ldu       <datastart      ; point at the data area again
                    ldx       <parmptr        ; point at the name of the port
                    lda       #WRITE.         ; open it to write
                    os9       I$Open          ; open the port
                    lbcs      Exit            ; branch if that failed
                    sta       <portpath       ; save its path
                    lbsr      SkipSpaces      ; skip the spaces after the name
                    cmpb      #C$CR           ; is that the end of the line
                    beq       LinkDriver      ; branch if so
                    inc       <setopt         ; there is an option
                    stx       <parmptr        ; save where it starts
LinkDriver          lda       #Drivr+Objct    ; a device driver
                    leax      <$19,u          ; point at its name
                    os9       F$Link          ; find it
                    lbcs      ClosePort       ; branch if it is not there
                    stu       <modptr         ; save its address
                    sty       <entryptr       ; save its entry point
                    ldu       <datastart      ; point at the data area again
                    tst       <setopt         ; is there an option
                    bne       FindDelay       ; branch if so
                    lda       #1              ; write to standard output
                    leax      >AdjPmpt,pcr    ; point at the text that tells what to do
                    ldy       #PmptLen        ; get its length
                    os9       I$Write         ; write it
                    lbcs      UnlinkDriver    ; branch if that failed

* find the delay for this baud rate in the driver
FindDelay           ldd       <entryptr       ; get the entry point
                    ifgt      Level-1         ; the number of delays depends on the level
                    subd      #16             ; on Level 2 there are eight
                    else
                    subd      #14             ; on Level 1 there are seven
                    endc
                    tfr       d,x             ; point at the first one
                    lda       <baud           ; get the baud rate code
                    lsla                      ; each delay has two bytes
                    leax      a,x             ; point at the one for this rate
                    stx       <delayptr       ; save that
                    tst       <setopt         ; is there an option
                    bne       CheckOpt        ; branch if so
                    lbsr      ShowValue       ; show the value
                    lbsr      WriteTest       ; write the test line
CheckOpt            tst       <setopt         ; is there an option
                    beq       AskValue        ; branch if not

* the option -s= sets the value without a question
                    ldx       <parmptr        ; point at the option
                    ldb       ,x              ; get the first character
                    cmpb      #'-             ; is it a dash
                    lbne      ShowHelp        ; branch if not
                    leax      $01,x           ; step past it
                    ldb       ,x+             ; get the letter
                    cmpb      #'S             ; is it an s
                    beq       GetEqual        ; branch if so
                    cmpb      #'s             ; in either case
                    beq       GetEqual        ; branch if so
                    lbra      ShowHelp        ; no other option is known

GetEqual            ldb       ,x+             ; get the next character
                    cmpb      #'=             ; is it an equal sign
                    bne       ShowHelp        ; branch if not
                    stx       <parmptr        ; the number starts here
                    lbsr      GetOptValue     ; get it
                    ldd       <value          ; take the value
                    ldx       <delayptr       ; point at the delay
                    std       ,x              ; change it
                    clrb                      ; there was no error
                    bra       UnlinkDriver    ; let the driver go

* ask for values until the answer is an empty line, and print a test
* line with each one
AskValue            lbsr      AskNew          ; show the value and ask for a new one
                    lbsr      ReadValue       ; read it
                    bcc       HaveValue       ; branch if it is a number
                    lbsr      Beep            ; sound the bell
                    andcc     #^Carry         ; this does nothing useful
                    bra       AskValue        ; ask again

HaveValue           ldd       <value          ; is there a value
                    beq       UpdateCRC       ; branch if not as that ends it
                    ldx       <delayptr       ; point at the delay
                    std       ,x              ; change it
                    bsr       WriteTest       ; write the test line
                    bra       AskValue        ; ask again

* the driver has changed in memory, so make its CRC again
UpdateCRC           ldx       <modptr         ; point at the driver
                    ldd       M$Size,x        ; get its size
                    subd      #3              ; leave out the CRC
                    tfr       d,y             ; do that many bytes
                    leau      d,x             ; point at the CRC
                    ldd       #$FFFF          ; start with
                    std       1,u             ; all bits
                    sta       ,u              ; of it set
                    os9       F$CRC           ; work it out
                    com       ,u              ; a module has
                    com       1,u             ; the complement
                    com       2,u             ; of it
                    ldu       <datastart      ; point at the data area again
                    clra                      ; write to standard input, which is the terminal too
                    leax      >DoneMsg,pcr    ; point at the text that tells what was done
                    ldy       #DoneLen        ; get its length
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    lbsr      ShowValue       ; show the last value
UnlinkDriver        ldu       <modptr         ; point at the driver
                    os9       F$UnLink        ; let it go
                    bcs       Exit            ; branch if that failed
ClosePort           lda       <portpath       ; get the path of the port
                    os9       I$Close         ; close it
                    bcs       Exit            ; branch if that failed
                    clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* the baud rate code has no delay in the table
BaudErr             lda       #2              ; write to standard error
                    leax      >ErrMsg,pcr     ; point at the message
                    ldy       #ErrLen         ; get its length
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    clrb                      ; leave with no error
                    bra       Exit            ; and end

* the parameters are wrong. There is a text for this only if DOHELP is
* 1
ShowHelp            equ       *               ; the text is optional
                    ifne      DOHELP          ; only with the help text
                    lda       #2              ; write to standard error
                    leax      >HelpMsg,pcr    ; point at the text
                    ldy       #HelpLen        ; get its length
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    endc
                    clrb                      ; leave with no error
                    bra       Exit            ; and end

* print the test line on the port
WriteTest           lda       #1              ; write to standard output
                    leax      >TestNow,pcr    ; point at the message for that
                    ldy       #TestLen        ; get its length
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    lda       <portpath       ; get the path of the port
                    leax      >TestMsg,pcr    ; point at the test line
                    ldy       #TMsgLen        ; get its length
                    os9       I$WritLn        ; write it to the port
                    bcs       Exit            ; branch if that failed
                    ldx       #10             ; give it a little time
                    os9       F$Sleep         ; sleep for ten ticks
                    rts                       ; return to the caller

* show the value and ask for a new one
AskNew              bsr       ShowValue       ; show the value
                    lda       #1              ; write to standard output
                    leax      >NewVMsg,pcr    ; point at the question
                    ldy       #NewVLen        ; get its length
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    rts                       ; return to the caller

* sound the bell. The registers are kept
Beep                pshs      y,x,b,a         ; save the registers
                    lda       #2              ; write to standard error
                    leax      >Bell,pcr       ; point at the bell character
                    ldy       #1              ; write one character
                    os9       I$Write         ; write it
                    puls      pc,y,x,b,a      ; restore the registers and return

* skip the spaces at X. On return B has the character after them and X
* points at it
SkipSpaces          ldb       ,x+             ; get a character
                    cmpb      #C$SPAC         ; is it a space
                    beq       SkipSpaces      ; branch if so to skip it
                    leax      -$01,x          ; point back at the character
                    rts                       ; return to the caller

* show the delay for this baud rate as a number. The registers are
* kept
ShowValue           pshs      y,x,b,a         ; save the registers
                    lda       #1              ; write to standard output
                    leax      >CurVMsg,pcr    ; point at the message
                    ldy       #CurVLen        ; get its length
                    os9       I$Write         ; write it
                    lbcs      Exit            ; branch if that failed
                    ldx       <delayptr       ; point at the delay
                    ldd       ,x              ; get it
                    std       <value          ; save what is left of it
                    leay      >PowTable,pcr   ; point at the powers of ten
                    leax      <numbuf,u       ; point at the space for the digits
                    stx       <digitptr       ; the first one goes there
DigitLoop           ldd       ,y              ; is this the end of the table
                    beq       EndNumber       ; branch if so
                    ldd       <value          ; get what is left
                    pshs      b,a             ; that is to be divided
                    ldd       ,y++            ; get the power of ten
                    lbsr      Divide          ; divide by it
                    cmpb      #0              ; is the digit zero
                    bne       PutDigit        ; branch if not
                    leax      <numbuf,u       ; point at the first digit
                    cmpx      <digitptr       ; was there one yet
                    beq       DigitLoop       ; branch if not to leave out this zero
PutDigit            std       <temp           ; save the digit
                    addb      #'0             ; make a character of it
                    ldx       <digitptr       ; get where it goes
                    stb       ,x+             ; put it there
                    stx       <digitptr       ; save where the next one goes

* take the digit times the power away. The loop adds the power as
* often as the digit says. For the digits zero and one X goes all the
* way round, which takes long but gives the right result
                    ldx       <temp           ; get the digit
                    leax      -$01,x          ; one is there already
                    leay      -$02,y          ; point back at the power
                    ldd       ,y++            ; get it again
                    std       <temp           ; save it
MulLoop             addd      <temp           ; add it
                    leax      -$01,x          ; count down
                    bne       MulLoop         ; branch if there are more
                    std       <temp           ; save the product
                    ldd       <value          ; get what is left
                    subd      <temp           ; take the product away
                    std       <value          ; save the rest
                    bra       DigitLoop       ; do the next power

EndNumber           ldx       <digitptr       ; get the end of the number
                    lda       #C$CR           ; end the line
                    sta       ,x              ; after the digits
                    leax      <numbuf,u       ; point at the digits
                    lda       #1              ; write to standard output
                    ldy       #6              ; there are up to five and the carriage return
                    os9       I$WritLn        ; write them
                    puls      pc,y,x,b,a      ; restore the registers and return

PowTable            fcb       $27,$10,$03,$e8,$00,$64,$00,$0a,$00,$01,$00,$00 ; 10000, 1000, 100, 10, 1 and the end

* read a number from standard input to value. On return carry is set
* if it is not a number. The registers are kept
ReadValue           pshs      y,x,b,a         ; save the registers
                    clra                      ; read from standard input
                    leax      <numbuf,u       ; point at the space for the number
                    ldy       #6              ; it has up to five digits and the carriage return
                    os9       I$ReadLn        ; read it
                    lbcs      Exit            ; branch if that failed
                    bsr       GetNumber       ; get its value
                    puls      pc,y,x,b,a      ; restore the registers and return

* get the number of the option to value. The registers are kept, and
* carry is as above
GetOptValue         pshs      y,x,b,a         ; save the registers
                    ldx       <parmptr        ; point at the number
                    leay      <numbuf,u       ; point at the space for it
CopyNumber          lda       ,x+             ; get a character
                    sta       ,y+             ; copy it
                    cmpa      #C$CR           ; was that the end of the line
                    bne       CopyNumber      ; branch if not
                    bsr       GetNumber       ; get its value
                    puls      pc,y,x,b,a      ; restore the registers and return

* make a value of the digits in numbuf. On return carry is set if
* something other than a digit comes before the end of the line. The
* registers are kept
GetNumber           pshs      y,x,b,a         ; save the registers
                    clra                      ; start
                    clrb                      ; with zero
                    std       <value          ; save that
                    leay      <numbuf,u       ; point at the digits
NumberLoop          ldb       ,y+             ; get a character
                    cmpb      #'0             ; is it below a zero
                    blt       NumberEnd       ; branch if so
                    cmpb      #'9             ; is it above a nine
                    bgt       NumberEnd       ; branch if so
                    pshs      b               ; save it
                    ldx       #9              ; add the value nine times
                    ldd       <value          ; to itself
                    std       <temp           ; to multiply it by ten
TenLoop             addd      <temp           ; add it
                    leax      -$01,x          ; count down
                    bne       TenLoop         ; branch if there are more
                    std       <value          ; save the product
                    puls      b               ; get the character back
                    subb      #'0             ; make a number of it
                    clra                      ; make a word of that
                    std       <temp           ; save it
                    ldd       <value          ; get the product
                    addd      <temp           ; add the digit
                    std       <value          ; save the new value
                    bra       NumberLoop      ; do the next character

NumberEnd           cmpb      #C$CR           ; is that the end of the line
                    beq       NumberRet       ; branch if so with carry clear
                    orcc      #Carry          ; set carry to show an error
NumberRet           puls      pc,y,x,b,a      ; restore the registers and return

* divide the word that the caller has put on the stack by D. On return
* D is the quotient, X is the remainder and the word is gone from the
* stack. The bytes on the stack are a count, a sign, which is always
* zero here, two of the divisor, two of the return address and two of
* the word
Divide              pshs      b,a             ; save the divisor
                    leas      -$02,s          ; make room for the count and the sign
                    clr       ,s              ; clear the count
                    clr       1,s             ; and the sign
                    lda       #1              ; count the shifts
ShiftLoop           inca                      ; count one more
                    lsl       3,s             ; shift the divisor
                    rol       2,s             ; to the left
                    bpl       ShiftLoop       ; branch if its top bit is not set yet
                    sta       ,s              ; save the count
                    ldd       6,s             ; get the word
                    clr       6,s             ; the quotient goes
                    clr       7,s             ; in its place
SubLoop             subd      2,s             ; take the divisor away
                    bcc       QuotOne         ; branch if that was possible
                    addd      2,s             ; give it back
                    andcc     #^Carry         ; this bit of the quotient is zero
                    bra       PutBit          ; put it in

QuotOne             orcc      #Carry          ; this bit of the quotient is one
PutBit              rol       7,s             ; shift the bit
                    rol       6,s             ; into the quotient
                    lsr       2,s             ; shift the divisor
                    ror       3,s             ; to the right
                    dec       ,s              ; count down
                    bne       SubLoop         ; branch if there are more bits
                    std       2,s             ; save the remainder
                    tst       1,s             ; is the result below zero
                    beq       DivideRet       ; branch if not
                    ldd       6,s             ; make the quotient
                    nega                      ; the opposite
                    negb                      ; of what it is
                    sbca      #0              ; with the borrow
                    std       6,s             ; save it
DivideRet           ldx       4,s             ; get the return address
                    ldd       6,s             ; get the quotient
                    std       4,s             ; change
                    stx       6,s             ; their places
                    ldx       2,s             ; return the remainder
                    ldd       4,s             ; return the quotient
                    leas      6,s             ; drop all but the return address
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
