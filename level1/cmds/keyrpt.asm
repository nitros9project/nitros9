********************************************************************
* KeyRpt - Set CoCo keyboard repeat timing
*
* Usage:
*   keyrpt <start> <speed>
*
* <start> and <speed> are decimal byte values in 1/60ths of a second.
* A start value of 0 disables held-key repeat.  A value of 255 leaves
* the corresponding current setting unchanged.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*          2026/05/29  Codex
* Annotated source and normalized comments.

                    nam       KeyRpt
                    ttl       Set CoCo keyboard repeat timing

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; set this to 1 to include the help text

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
got                 rmb       1               ; not zero once the number has a digit
                    rmb       128             ; room for the stack
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /KeyRpt/        ; the module name
                    fcb       edition         ; the edition number

* the program entry. X points at the parameters. Read the two numbers
* and hand them to the driver on standard input. The start delay goes
* in the high byte of Y and the repeat speed in the low byte. The
* driver leaves a setting alone when its value is 255
start               bsr       ParseByte       ; get the start delay in B
                    bcs       Usage           ; branch if it is missing or bad
                    pshs      b               ; save the start delay
                    bsr       ParseByte       ; get the repeat speed in B
                    bcs       UsagePull       ; branch if it is missing or bad
                    tfr       b,a             ; hold the speed in A for a moment
                    ldb       ,s+             ; take the start delay off the stack
                    exg       a,b             ; put the delay in A and the speed in B
                    tfr       d,y             ; the driver takes both from Y
                    bsr       SkipSep         ; skip anything between the last number and the end
                    cmpa      #C$CR           ; is that all there is on the line
                    bne       Usage           ; branch if not as only two numbers are allowed
                    clra                      ; use the path of standard input
                    ldb       #SS.GIP         ; the global input parameters call
                    os9       I$SetStt        ; set the delay and the speed

* every way out ends here. The clrb means that no error is ever
* reported, not even one from the driver
Exit                clrb                      ; no error
                    os9       F$Exit          ; end the program

UsagePull           leas      1,s             ; drop the start delay

* the parameters are wrong. Show the help text if it is included
Usage               equ       *               ; the parameters are wrong
                    ifne      DOHELP          ; show the help text if it is included
                    leax      <UsageMsg,pcr   ; point at the help text
                    ldy       #UsageLen       ; the length of the help text
                    lda       #2              ; write to standard error
                    os9       I$WritLn        ; write the help text
                    endc
                    bra       Exit            ; finish without an error

* convert the decimal number at X to a byte. It must end at a space, a
* comma or the end of the line. Returns the value in B with carry
* clear and X at the character that ended it, or carry set if there is
* no number, it is over 255 or it has other characters in it
ParseByte           bsr       SkipSep         ; move to the start of the number
                    cmpa      #C$CR           ; is there nothing left on the line
                    beq       BadNum          ; branch if so as a number is needed
                    clr       <got            ; no digits yet
                    clrb                      ; start the value at zero
ParseLoop           lda       ,x              ; get the next character
                    suba      #'0             ; turn a digit into its value
                    bcs       EndNum          ; branch if it is below the digits
                    cmpa      #9              ; is it above the digits
                    bhi       EndNum          ; branch if so as the number has ended
                    leax      1,x             ; step past the digit
                    pshs      a               ; save the digit
                    lda       #10             ; the decimal base
                    mul                       ; move the value up one decimal place
                    tsta                      ; did that go over one byte
                    bne       BadPull         ; branch if so as the number is too big
                    addb      ,s+             ; add the new digit
                    bcs       BadNum          ; branch if that went over 255
                    inc       <got            ; there is at least one digit
                    bra       ParseLoop       ; go on to the next character

BadPull             leas      1,s             ; drop the digit
BadNum              orcc      #Carry          ; report a bad number
                    rts                       ; return to the caller

EndNum              tst       <got            ; were there any digits
                    beq       BadNum          ; branch if not as there is no number
                    lda       ,x              ; get the character that ended the number
                    cmpa      #C$SPAC         ; is it a space
                    beq       GoodNum         ; branch if so as the number is good
                    cmpa      #C$COMA         ; is it a comma
                    beq       GoodNum         ; branch if so as the number is good
                    cmpa      #C$CR           ; is it the end of the line
                    beq       GoodNum         ; branch if so as the number is good
                    bra       BadNum          ; anything else makes the number bad

GoodNum             andcc     #^Carry         ; report a good number
                    rts                       ; return to the caller

* skip the spaces and commas at X. Returns with X at the next other
* character and that character in A
SkipSep             lda       ,x              ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipNext        ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    bne       SkipDone        ; branch if not as this is where the next item starts
SkipNext            leax      1,x             ; step past the separator
                    bra       SkipSep         ; look at the next character

SkipDone            rts                       ; return with the character in A

                    ifne      DOHELP          ; include the help text if it is wanted

* the help text, only present when DOHELP is set
UsageMsg            fcc       "Usage: keyrpt <start> <speed>" ; the syntax line
                    fcb       C$CR            ; end the help text
UsageLen            equ       *-UsageMsg      ; the length of the help text
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
