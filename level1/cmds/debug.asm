********************************************************************
* debug - 6809/6309 debugger
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*   9      2003/01/03  Boisy G. Pitre
* From Tandy OS-9 Level Two Development System, back-ported to
* OS-9 Level One.
*
*  10      2003/01/05  Boisy G. Pitre
* Start of optimizations, works under NitrOS-9.
*
*  11      2004/06/23  Boisy G. Pitre
* Verbose error messages, added System Debug code for potential
* system-state debugger talking to an A6551 at $FF68.

                    nam       debug
                    ttl       6809/6309 debugger

* Disassembled 02/07/06 13:05:58 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* settings that can be changed
NumBrkPt            equ       12              ; number of breakpoints the table holds
BuffSiz             equ       $145            ; room for the line buffer and the debugger stack
UnknSiz             equ       80              ; size of an area nothing uses

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       11

ModHeader           mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. Only the variables up to isnarrow have fixed places.
* The start code lays out the rest from the end of the data area
* upwards: the saved registers, the line buffer and debugger stack, an
* unused area, then the breakpoint table
curraddr            rmb       2               ; the current address which a dot stands for
regstack            rmb       2               ; pointer to the saved registers of the program under test
debugstack          rmb       2               ; the stack pointer the debugger itself runs on
buffptr             rmb       2               ; pointer to the line buffer
spareptr            rmb       2               ; pointer to an area nothing uses
prevaddr            rmb       2               ; the current address before the last move
bptable             rmb       2               ; pointer to the breakpoint table
isnarrow            rmb       1               ; nonzero if the screen has fewer than 51 columns

* memory shared out by the start code. Each breakpoint entry is a 2
* byte address, zero when free, and the byte that the breakpoint
* replaced
                    rmb       (NumBrkPt*3)    ; the breakpoint table with an address and a saved byte each
                    rmb       UnknSiz         ; an area that is set aside but not used
                    rmb       BuffSiz         ; the line buffer with the stack above it
                    rmb       R$Size          ; the first set of saved registers
                    rmb       44              ; spare room below the breakpoint table
size                equ       .               ; the size of the data area

* the debugger's own error numbers, which index the message table.
* Anything above the last one is an OS-9 error
E$BadCnt            equ       0               ; a constant is not valid
E$ZerDiv            equ       1               ; division by zero
E$MulOvf            equ       2               ; the product is larger than 65535
E$OpMsng            equ       3               ; an operator has no legal operand after it
E$RParen            equ       4               ; the right parenthesis is missing
E$RBrckt            equ       5               ; the right bracket is missing
E$RABrkt            equ       6               ; the right angle bracket is missing
E$IllReg            equ       7               ; there is no such register
E$BytOvf            equ       8               ; the value is larger than 255 and must fit a byte
E$CmdErr            equ       9               ; there is no such command
E$NotRAM            equ       10              ; the memory did not take the value written
E$BPTFull           equ       11              ; the breakpoint table is full
E$NoBkPt            equ       12              ; there is no such breakpoint
E$BadSWI            equ       13              ; a software interrupt that is not a breakpoint

name                equ       *               ; the module name
                    ifeq      SYSDEBUG-1      ; if this is the system state debugger
                    fcc       /sys/           ; start its name with sys
                    endc
                    fcs       /debug/         ; the name as the user types it
                    fcb       edition         ; the edition follows the name

* convert the word in D to four hexadecimal digits at X and add a
* space. X ends past the space
Word2HexSpc         bsr       Word2Hex        ; write the four digits
                    bra       AddSpace        ; then add the space

* convert the byte in B to two hexadecimal digits at X and add a
* space. X ends past the space
Byte2HexSpc         bsr       Byte2Hex        ; write the two digits
AddSpace            pshs      a               ; keep A for the caller
                    lda       #C$SPAC         ; get a space
                    sta       ,x+             ; add it to the text
                    puls      pc,a            ; get A back and return

* convert the word in D to four hexadecimal digits at X. X ends past
* the text
Word2Hex            exg       a,b             ; bring the high byte into B
                    bsr       Byte2Hex        ; write the high byte first
                    tfr       a,b             ; then bring back the low byte

* convert the byte in B to two hexadecimal digits at X. A is kept and
* X ends past the text
Byte2Hex            pshs      b               ; keep the byte for its low digit
                    andb      #$F0            ; keep only the high digit
                    lsrb                      ; bring it down to the low digit
                    lsrb                      ; second of four shifts
                    lsrb                      ; third shift
                    lsrb                      ; the digit is now in place
                    bsr       Nibl2Hex        ; write the high digit
                    puls      b               ; get the byte back
                    andb      #$0F            ; keep only the low digit

* convert the number from 0 to 15 in B to one hexadecimal digit at X
Nibl2Hex            cmpb      #$09            ; see if it is a decimal digit
                    bls       n@              ; branch if so
                    addb      #$07            ; skip from the digits to the letters
n@                  addb      #'0             ; make it a character
                    stb       ,x+             ; add it to the text
                    rts                       ; return with X past the text

* convert the byte in B to three decimal digits at X, with leading
* zeros. X ends past the text
Word2Dec3           pshs      u,y,b           ; save the registers and make room for a digit
                    clra                      ; make the byte a word
                    leau      <DeciTbl+4,pcr  ; start at the hundreds
                    ldy       #3              ; three digits to write
                    bra       w1              ; join the common code

* convert the word in D to five decimal digits at X, with leading
* zeros. X ends past the text
Word2Dec5           pshs      u,y,b           ; save the registers and make room for a digit
                    leau      <DeciTbl,pcr    ; start at the ten thousands
                    ldy       #5              ; five digits to write
w1                  clr       ,s              ; start this digit at zero
w2                  subd      ,u              ; take away one of this power of ten
                    bcs       w3              ; branch if that was one too many
                    inc       ,s              ; count it in the digit
                    bra       w2              ; try to take away another

w3                  addd      ,u++            ; put the last one back and move to the next power
                    pshs      b               ; save the low byte of the remainder
                    ldb       $01,s           ; get the digit
                    addb      #'0             ; make it a character
                    stb       ,x+             ; add it to the text
                    puls      b               ; get the low byte back
                    leay      -$01,y          ; count the digit
                    bne       w1              ; branch if there are more to write
                    puls      pc,u,y,b        ; drop the digit and return

* powers of ten for the decimal conversions. The three digit one
* starts at the third entry
DeciTbl             fdb       10000,1000,100,10,1 ; the powers of ten for each digit

* read the number at X. A leading # means decimal, % means binary and
* $ or nothing means hexadecimal. On success carry is clear, D holds
* the value and X points at the character after the number. On failure
* carry is set, with zero set if there were no digits and clear if the
* number does not fit in a word
EvalSpec            lbsr      EatSpace        ; find the first character
                    leax      $01,x           ; step past it
                    cmpa      #'#             ; see if it marks a decimal number
                    beq       DoDec           ; branch if so
                    cmpa      #'%             ; see if it marks a binary number
                    beq       DoBin           ; branch if so
                    cmpa      #'$             ; see if it marks a hexadecimal number
                    beq       DoHex           ; branch if so
                    leax      -$01,x          ; no mark so go back to the first digit

* read a hexadecimal number. The four working bytes on the stack, here
* and in the decimal and binary readers, are the new digit, the count
* of digits and the value so far as a word
DoHex               leas      -$04,s          ; make room for the digit and count and value
                    bsr       Clr4            ; start them all at zero
HexDigitLoop        bsr       AtoInt          ; get the next digit
                    bcc       AddHexDigit     ; branch if it is 0 to 9
                    cmpb      #'A             ; see if it could be a letter digit
                    lbcs      EndNumber       ; branch if not as the number ends here
                    cmpb      #'F             ; see if it is a capital letter digit
                    bls       LetterToValue   ; branch if so
                    cmpb      #'a             ; see if it could be a small letter digit
                    bcs       EndNumber       ; branch if not as the number ends here
                    cmpb      #'f             ; see if it is past the last letter digit
                    bhi       EndNumber       ; branch if so as the number ends here
                    subb      #$20            ; make it a capital letter
LetterToValue       subb      #'A-10          ; turn the letter into its value
AddHexDigit         stb       ,s              ; save the digit
                    ldd       $02,s           ; get the value so far
                    bita      #$F0            ; see if there is room for another digit
                    bne       NumberTooBigErr ; branch if not
                    ifne      H6309           ; if this is a 6309 build
                    lsld                      ; make room for the new digit
                    lsld                      ; second of four shifts
                    lsld                      ; third shift
                    lsld                      ; the value is now 16 times larger
                    else
                    lslb                      ; make room for the new digit
                    rola                      ; carry into the high byte
                    lslb                      ; second of four shifts
                    rola                      ; carry into the high byte
                    lslb                      ; third shift
                    rola                      ; carry into the high byte
                    lslb                      ; fourth shift
                    rola                      ; the value is now 16 times larger
                    endc
                    addb      ,s              ; add the new digit
                    adca      #$00            ; carry into the high byte
                    std       $02,s           ; save the new value
                    inc       $01,s           ; count the digit
                    bra       HexDigitLoop    ; look for another

* read a decimal number. Ten times the value so far is made from eight
* times plus twice
DoDec               leas      -$04,s          ; make room for the digit and count and value
                    bsr       Clr4            ; start them all at zero
DecDigitLoop        bsr       AtoInt          ; get the next digit
                    bcs       EndNumber       ; branch if the number ends here
                    stb       ,s              ; save the digit
                    ldd       $02,s           ; get the value so far
                    ifne      H6309           ; if this is a 6309 build
                    lsld                      ; make it twice the value
                    else
                    lslb                      ; make it twice the value
                    rola                      ; carry into the high byte
                    endc
                    std       $02,s           ; keep twice the value
                    ifne      H6309           ; if this is a 6309 build
                    lsld                      ; make it four times the value
                    lsld                      ; make it eight times the value
                    else
                    lslb                      ; make it four times the value
                    rola                      ; carry into the high byte
                    lslb                      ; make it eight times the value
                    rola                      ; carry into the high byte
                    endc
                    bcs       NumberTooBigErr ; branch if it no longer fits in a word
                    addd      $02,s           ; add twice the value to make ten times
                    bcs       NumberTooBigErr ; branch if it no longer fits in a word
                    addb      ,s              ; add the new digit
                    adca      #$00            ; carry into the high byte
                    bcs       NumberTooBigErr ; branch if it no longer fits in a word
                    std       $02,s           ; save the new value
                    inc       $01,s           ; count the digit
                    bra       DecDigitLoop    ; look for another

* read a binary number
DoBin               leas      -$04,s          ; make room for the digit and count and value
                    bsr       Clr4            ; start them all at zero
BinDigitLoop        ldb       ,x+             ; get the next character
                    subb      #'0             ; turn it into a value
                    bcs       EndNumber       ; branch if the number ends here
                    lsrb                      ; move the new bit into the carry
                    bne       EndNumber       ; branch if it was more than 1 as the number ends here
                    rol       $03,s           ; shift the new bit into the value
                    rol       $02,s           ; carry into the high byte
                    bcs       NumberTooBigErr ; branch if it no longer fits in a word
                    inc       $01,s           ; count the digit
                    bra       BinDigitLoop    ; look for another

* clear the caller's four working bytes, which lie just above the
* return address. D ends as zero
Clr4                equ       *               ; clear the working bytes of a number
                    ifne      H6309           ; if this is a 6309 build
                    clrd                      ; get a zero word
                    else
                    clra                      ; get a zero byte
                    clrb                      ; and another to make a word
                    endc
                    std       $02,s           ; clear the digit and the count
                    std       $04,s           ; clear the value
                    rts                       ; return with D zero

* read a decimal digit at X and step past it. If it is a digit carry
* is clear and B holds its value, otherwise carry is set and B holds
* the character
AtoInt              ldb       ,x+             ; get the character
                    cmpb      #'0             ; see if it is below the digits
                    bcs       NotDigit        ; branch if so
                    cmpb      #'9             ; see if it is a digit
                    bls       DigitToValue    ; branch if so
NotDigit            orcc      #Carry          ; say it is not a digit
                    rts                       ; return with the character in B

DigitToValue        subb      #'0             ; turn it into its value
                    andcc     #^Carry         ; say it is a digit
                    rts                       ; return with the value in B

* the common end of the number readers. X goes back to the character
* that ended the number, and a number with no digits is an error
EndNumber           leax      -$01,x          ; go back to the character that ended the number
                    tst       $01,s           ; see if there were any digits
                    beq       NoDigitsErr     ; branch if there were none
                    ldd       $02,s           ; return the value
                    andcc     #^Carry         ; say all is well
                    bra       DropNumber      ; drop the working bytes and return

NoDigitsErr         orcc      #Zero           ; say there were no digits
BadNumberErr        orcc      #Carry          ; say the number is bad
DropNumber          leas      $04,s           ; drop the working bytes
                    rts                       ; return with the result in the flags

* the number does not fit in a word. Zero is cleared to tell this from
* a number with no digits
NumberTooBigErr     andcc     #^Zero          ; say the number is too large
                    bra       BadNumberErr    ; flag the error and return

* skip spaces at X. X ends at the first character that is not a space,
* and A holds it
EatSpace            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; see if it is a space
                    beq       EatSpace        ; branch if so to skip it
                    leax      -$01,x          ; go back to the character that was not
                    rts                       ; return with it in A

* multiply X by D. D returns the low word of the product, and carry is
* set if the product does not fit in a word
MulXbyD             pshs      x,b,a           ; put both numbers on the stack
                    lda       $03,s           ; get the low byte of X
                    mul                       ; multiply it by B
                    pshs      b,a             ; save the low part of the product
                    lda       $02,s           ; get A
                    ldb       $04,s           ; get the high byte of X
                    mul                       ; multiply them
                    pshs      b,a             ; save the high part of the product
                    lda       $04,s           ; get A
                    ldb       $07,s           ; get the low byte of X
                    bsr       AddMiddleProduct ; add their product to the middle
                    lda       $05,s           ; get B
                    ldb       $06,s           ; get the high byte of X
                    bsr       AddMiddleProduct ; add their product to the middle
                    andcc     #^Carry         ; say the product fits
                    ldd       $02,s           ; return the low word of the product
                    ldx       ,s              ; get the high word
                    beq       MultiplyDone    ; branch if it is zero and the product fits
                    orcc      #Carry          ; say the product is too large
MultiplyDone        leas      $08,s           ; drop the products and both numbers
                    rts                       ; return with the result in the carry

* multiply A by B and add the result to the middle two bytes of the
* product on the caller's stack
AddMiddleProduct    mul                       ; multiply the two bytes
                    addd      $03,s           ; add the product to the middle of the total
                    std       $03,s           ; save the middle
                    bcc       AddMiddleDone   ; branch if it did not carry
                    inc       $02,s           ; carry into the top byte
AddMiddleDone       rts                       ; return with the total on the stack

* divide X by D, unsigned, one bit at a time. D returns the quotient
* and X the remainder. Carry is set if D was zero
DivXbyD             pshs      y,x,b,a         ; put the numbers on the stack with room for a count
                    ldd       ,s              ; get the divisor
                    bne       StartDivide     ; branch if it is not zero
                    orcc      #Carry          ; say it is a division by zero
                    bra       DivideDone      ; drop the numbers and return

StartDivide         ldd       #16             ; sixteen bits to work through
                    stb       $04,s           ; save the count
                    clrb                      ; start with a remainder of zero
DivideBitLoop       lsl       $03,s           ; shift the next bit out of the dividend
                    rol       $02,s           ; carry into the high byte
                    rolb                      ; bring the bit into the remainder
                    rola                      ; carry into the high byte
                    subd      ,s              ; try to take away the divisor
                    bmi       RestoreRemainder ; branch if the result is negative
                    inc       $03,s           ; put a 1 in the quotient
                    bra       NextDivideBit   ; go on to the next bit

RestoreRemainder    addd      ,s              ; put the divisor back
NextDivideBit       dec       $04,s           ; count the bit
                    bne       DivideBitLoop   ; branch if there are more
                    tfr       d,x             ; return the remainder in X
                    ldd       $02,s           ; return the quotient in D
                    andcc     #^Carry         ; say all is well
DivideDone          leas      $06,s           ; drop the numbers and the count
                    rts                       ; return with the result in the carry

* copy the string at Y to X up to a zero byte, which is not copied. X
* ends past the text. The entry point is CopyY2X
l@                  sta       ,x+             ; add the character to the text
CopyY2X             lda       ,y+             ; get the next character
                    bne       l@              ; branch if it is not the end of the string
                    rts                       ; return with X past the text

* evaluate the expression at X. D returns the value and X points at
* the first character after it that is not a space. On an error carry
* is set and B holds the debugger error number. The operators from the
* loosest to the tightest are + and -, then * and /, then & and !,
* then a leading ^ or -
EvalExpr            pshs      u,y             ; save the registers
                    tfr       s,u             ; remember the stack for the error exit
                    bsr       ParseSum        ; evaluate the whole expression
                    andcc     #^Carry         ; say all is well
                    puls      pc,u,y          ; return with the value in D

* the error exit of the evaluator. U still holds the stack pointer
* from the start, so this can be reached from any depth. B holds the
* error number
EvalErr             tfr       u,s             ; drop everything stacked since the start
                    orcc      #Carry          ; say there was an error
                    puls      pc,u,y          ; return with the error number in B

* evaluate an expression inside brackets, with X at the opening
* bracket. The level below it handles addition and subtraction
ParseBracketed      leax      $01,x           ; step past the opening bracket
ParseSum            bsr       ParseProduct    ; get the first term
                    pshs      b,a             ; save it as the total
SumLoop             bsr       SkipBlanks      ; find the next operator
                    cmpa      #'-             ; see if it is a subtraction
                    bne       TryAdd          ; branch if not
                    bsr       ParseNextProduct ; get the term to subtract
                    nega                      ; negate the high byte
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
                    bra       AddTerm         ; go and add it

TryAdd              cmpa      #'+             ; see if it is an addition
                    bne       ReturnResult    ; branch if not as the sum ends here
                    bsr       ParseNextProduct ; get the term to add
AddTerm             addd      ,s              ; add it to the total
                    std       ,s              ; save the new total
                    bra       SumLoop         ; look for another operator

* the common return of the sum, product and logic levels. The result
* is on top of the stack
ReturnResult        puls      pc,b,a          ; return with the result in D

* the level that handles multiplication and division, entered here to
* skip an operator first
ParseNextProduct    leax      $01,x           ; step past the operator
ParseProduct        bsr       ParseLogic      ; get the first factor
                    pshs      b,a             ; save it as the result
ProductLoop         bsr       SkipBlanks      ; find the next operator
                    cmpa      #'*             ; see if it is a multiplication
                    bne       TryDivide       ; branch if not
                    bsr       ParseNextLogic  ; get the factor to multiply by
                    pshs      x               ; save the text pointer
                    ldx       $02,s           ; get the result so far
                    lbsr      MulXbyD         ; multiply them
                    bcc       SaveProduct     ; branch if the product fits
                    ldb       #E$MulOvf       ; say the product is too large
                    bra       EvalErr         ; take the error exit

TryDivide           cmpa      #'/             ; see if it is a division
                    bne       ReturnResult    ; branch if not as the product ends here
                    bsr       ParseNextLogic  ; get the divisor
                    pshs      x               ; save the text pointer
                    ldx       $02,s           ; get the result so far
                    lbsr      DivXbyD         ; divide it
                    bcc       SaveProduct     ; branch if that worked
                    ldb       #E$ZerDiv       ; say it was a division by zero
                    bra       EvalErr         ; take the error exit

SaveProduct         puls      x               ; get the text pointer back
                    std       ,s              ; save the new result
                    bra       ProductLoop     ; look for another operator

* the level that handles logical and and or, entered here to skip an
* operator first
ParseNextLogic      leax      $01,x           ; step past the operator
ParseLogic          bsr       ParseUnary      ; get the first operand
                    pshs      b,a             ; save it as the result
LogicLoop           bsr       SkipBlanks      ; find the next operator
                    cmpa      #'&             ; see if it is a logical and
                    bne       TryOr           ; branch if not
                    bsr       ParseNextUnary  ; get the other operand
                    andb      $01,s           ; combine the low bytes
                    anda      ,s              ; combine the high bytes
                    bra       SaveLogic       ; go and save the result

TryOr               cmpa      #'!             ; see if it is a logical or
                    bne       ReturnResult    ; branch if not as the group ends here
                    bsr       ParseNextUnary  ; get the other operand
                    orb       $01,s           ; combine the low bytes
                    ora       ,s              ; combine the high bytes
SaveLogic           std       ,s              ; save the new result
                    bra       LogicLoop       ; look for another operator

* skip spaces, placed here within reach of a short branch
SkipBlanks          lbra      EatSpace        ; find the next character that is not a space

* the level that handles a leading ^ for logical not or - for negate,
* entered here to skip an operator first. Only one such sign is
* allowed before an operand
ParseNextUnary      leax      $01,x           ; step past the operator
ParseUnary          bsr       SkipBlanks      ; find the start of the operand
                    cmpa      #'^             ; see if it is a logical not
                    bne       TryNegate       ; branch if not
                    bsr       ParsExp         ; get the operand to invert
                    comb                      ; invert the low byte
                    coma                      ; invert the high byte
                    bra       UnaryDone       ; return the result

TryNegate           cmpa      #'-             ; see if it is a minus sign
                    bne       ParseOperand    ; branch if not
                    bsr       ParsExp         ; get the operand to negate
                    nega                      ; negate the high byte
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
UnaryDone           rts                       ; return with the value in D

* read one operand, entered here to skip a character first. An operand
* is an expression in parentheses, [address] for the word at that
* address, <address> for the byte at that address, a dot for the
* current address, a single quote and one character, a double quote
* and two characters, a colon and a register name, or a number
ParsExp             leax      $01,x           ; step past the character before the operand
ParseOperand        bsr       SkipBlanks      ; find the start of the operand
                    cmpa      #'(             ; see if it is an expression in parentheses
                    bne       TryWordAt       ; branch if not
                    lbsr      ParseBracketed  ; evaluate what is inside
                    pshs      b,a             ; save the value
                    bsr       SkipBlanks      ; find the character after it
                    cmpa      #')             ; see if the parenthesis is closed
                    beq       CloseBracket    ; branch if so
                    ldb       #E$RParen       ; say it is missing
                    bra       DropValueErr    ; drop the value and report it

TryWordAt           cmpa      #'[             ; see if it asks for the word at an address
                    bne       TryByteAt       ; branch if not
                    lbsr      ParseBracketed  ; evaluate the address
                    tfr       d,y             ; move it to an index register
                    ldd       ,y              ; get the word stored there
                    pshs      b,a             ; save it
                    bsr       SkipBlanks      ; find the character after the address
                    cmpa      #']             ; see if the bracket is closed
                    beq       CloseBracket    ; branch if so
                    ldb       #E$RBrckt       ; say it is missing

* error exits for a missing closing bracket and for errors in an
* operand. B holds the error number
DropValueErr        leas      $02,s           ; drop the value
ParseErr            lbra      EvalErr         ; take the error exit

TryByteAt           cmpa      #'<             ; see if it asks for the byte at an address
                    bne       TryDot          ; branch if not
                    lbsr      ParseBracketed  ; evaluate the address
                    tfr       d,y             ; move it to an index register
                    clra                      ; make the byte a word
                    ldb       ,y              ; get the byte stored there
                    pshs      b,a             ; save it
                    bsr       SkipBlanks      ; find the character after the address
                    cmpa      #'>             ; see if the bracket is closed
                    beq       CloseBracket    ; branch if so
                    ldb       #E$RABrkt       ; say it is missing
                    bra       DropValueErr    ; drop the value and report it

* the closing bracket was found. Step past it and return the value on
* the stack
CloseBracket        leax      $01,x           ; step past the closing bracket
                    puls      pc,b,a          ; return with the value in D

TryDot              cmpa      #C$PERD         ; see if it is a dot for the current address
                    bne       TryOneChar      ; branch if not
                    ldd       <curraddr       ; get the current address
                    leax      $01,x           ; step past the dot
                    rts                       ; return with the address in D

TryOneChar          cmpa      #''             ; see if it is a quote before one character
                    bne       TryTwoChars     ; branch if not
                    ldd       ,x++            ; get the quote and the character
                    clra                      ; drop the quote and leave the character
                    rts                       ; return with the character in D

TryTwoChars         cmpa      #'"             ; see if it is a quote before two characters
                    bne       TryRegister     ; branch if not
                    leax      $01,x           ; step past the quote
                    ldd       ,x++            ; get both characters
                    rts                       ; return with them in D

* a colon and a register name give the value of that register in the
* program under test
TryRegister         cmpa      #':             ; see if it is a colon before a register name
                    bne       TryNumber       ; branch if not
                    leax      $01,x           ; step past the colon
                    bsr       GetReg          ; find the register
                    bcs       ParseErr        ; branch if there is no such register
                    tsta                      ; see if it is a byte or a word
                    bmi       GetWordRegister ; branch if it is a word
                    clra                      ; make the byte a word
                    ldb       ,y              ; get the byte the register holds
                    rts                       ; return with it in D

GetWordRegister     ldd       ,y              ; get the word the register holds
OperandDone         rts                       ; return with the value in D

* not any of the special forms so it must be a number
TryNumber           lbsr      EvalSpec        ; anything else must be a number
                    bcc       OperandDone     ; branch if it was valid
                    beq       BadConstantErr  ; branch if it had no digits
                    ldb       #E$OpMsng       ; say the operand is not legal
                    bra       ParseErr        ; take the error exit

BadConstantErr      ldb       #E$BadCnt       ; say the constant is not valid
                    bra       ParseErr        ; take the error exit

* find the register named at X, in all capitals or all small letters.
* If found carry is clear, Y points at the saved register, bit 7 of A
* is set if it is a word, and X ends past the name. If not carry is
* set and X is unchanged
GetReg              ldb       #RegEnts        ; get the number of registers in the list
                    pshs      b               ; save it as a counter
                    ldd       ,x              ; get the two characters of the name
                    cmpd      #"sp            ; see if it is the stack pointer in small letters
                    beq       GotStackPointer ; branch if so
                    cmpd      #"SP            ; see if it is the stack pointer in capitals
                    bne       SearchRegList   ; branch if not
GotStackPointer     leax      $02,x           ; step past the name
                    ldd       #regstack       ; get the offset of the saved stack pointer
                    tfr       dp,a            ; make it an address in the direct page
                    tfr       d,y             ; point at the saved stack pointer
                    lda       #$80            ; say it is a word
                    bra       RegisterFound   ; return it

SearchRegList       leay      >RegList,pcr    ; point at the register list
RegListLoop         lda       ,y              ; get the first character of this name
                    ldb       $01,y           ; get the second character
                    bne       CompareTwoChars ; branch if there is one
                    cmpa      ,x              ; see if it matches the text
                    beq       GotRegister     ; branch if so
                    adda      #$20            ; make it a small letter
                    cmpa      ,x              ; see if it matches now
                    beq       GotRegister     ; branch if so
                    bra       NextRegister    ; try the next register

CompareTwoChars     cmpd      ,x              ; see if both characters match the text
                    beq       SkipTwoChars    ; branch if so
                    addd      #$2020          ; make them both small letters
                    cmpd      ,x              ; see if they match now
                    bne       NextRegister    ; branch if not to try the next register
SkipTwoChars        leax      $01,x           ; step past the first character
GotRegister         leax      $01,x           ; step past the last character
                    lda       $02,y           ; get the offset and the size flag
                    tfr       a,b             ; copy them to work out the address
                    andb      #$0F            ; keep only the offset
                    ldy       <regstack       ; point at the saved registers
                    leay      b,y             ; point at the register wanted
RegisterFound       andcc     #^Carry         ; say it was found
                    puls      pc,b            ; drop the counter and return

* no match on this entry, so try the next. When the table runs out,
* return with carry set
NextRegister        leay      $03,y           ; step to the next table entry
                    dec       ,s              ; count this entry as tried
                    bne       RegListLoop     ; branch if more registers to try
                    orcc      #Carry          ; flag that no register matched
                    puls      pc,b            ; return with the exhausted count in B

* register table for the 6809 and 6309. Each entry is three bytes: a
* two character name (the second is zero for a one letter name), then
* the offset of the register in the stacked image. The top bit of the
* offset marks a two byte register
RegList             fcc       "CC"            ; condition codes
                    fcb       R$CC            ; one byte at this offset
                    fcc       "DP"            ; direct page
                    fcb       R$DP            ; one byte at this offset
                    fcc       "PC"            ; program counter
                    fcb       $80+R$PC        ; top bit marks a two byte register
                    fcc       "A"             ; accumulator A
                    fcb       $00,R$A         ; one letter name and one byte at this offset
                    fcc       "B"             ; accumulator B
                    fcb       $00,R$B         ; one letter name and one byte at this offset
                    fcc       "D"             ; accumulator D
                    fcb       $00,$80+R$D     ; one letter name and two bytes from A onward
                    ifne      H6309           ; registers only the 6309 has
                    fcc       "E"             ; accumulator E
                    fcb       $00,R$E         ; one letter name and one byte at this offset
                    fcc       "F"             ; accumulator F
                    fcb       $00,R$F         ; one letter name and one byte at this offset
                    fcc       "W"             ; accumulator W
                    fcb       $00,$80+R$W     ; one letter name and two bytes from E onward
                    endc
                    fcc       "X"             ; index register X
                    fcb       $00,$80+R$X     ; one letter name and two bytes at this offset
                    fcc       "Y"             ; index register Y
                    fcb       $00,$80+R$Y     ; one letter name and two bytes at this offset
                    fcc       "U"             ; user stack pointer
                    fcb       $00,$80+R$U     ; one letter name and two bytes at this offset
RegEnts             equ       (*-RegList)/3   ; number of three byte entries in the table

* set up the stack, the initial register image, the line buffer and
* the breakpoint table at the top of the data area, find the screen
* width, then install the breakpoint and signal handler and show the
* title. The initial program counter points at an SWI, so going before
* a program is prepared comes straight back
start                                         ; program entry point
                    ifeq      SYSDEBUG-1      ; system state version only
                    lbsr      Init            ; set up the serial port
                    endc
                    leas      >size,u         ; put the stack at the end of the data area
                    leas      -R$Size,s       ; make room for the initial register image
                    sts       <regstack       ; remember it as the registers being debugged
                    sts       <debugstack     ; and as the stack the debugger itself runs on
                    leay      >DefBrk,pcr     ; point at a software interrupt instruction
                    sty       R$PC,s          ; make it the initial program counter
                    lda       #Entire         ; say the whole register set is stacked
                    sta       R$CC,s          ; in the initial condition codes
                    tfr       s,x             ; start from the bottom of the register image
                    leax      >-BuffSiz,x     ; back off the size of the line buffer
                    stx       <buffptr        ; remember where the line buffer starts
                    leax      <-UnknSiz,x     ; back off the size of the spare area
                    stx       <spareptr       ; remember where the spare area starts
                    leax      <-NumBrkPt*3,x  ; back off the size of the breakpoint table
                    stx       <bptable        ; remember where the breakpoint table starts
                    clr       <curraddr       ; start with the current address at zero
                    clr       <curraddr+1     ; and clear its low byte
                    clr       <isnarrow       ; assume a wide screen
                    ifeq      SYSDEBUG        ; the user state version asks for the screen width
                    pshs      y,x,b,a         ; save the registers the call changes
                    lda       #$01            ; standard output
                    ldb       #SS.ScSiz       ; ask for the screen size
                    os9       I$GetStt        ; get the columns in X
                    bcc       GotWidth        ; branch if the width is known
                    cmpb      #E$UnkSvc       ; does the device not support the call
                    beq       WidthDone       ; branch if so and treat the screen as wide
                    puls      x,y,b,a         ; restore the registers and lose the error code
                    lbra      ExitStatus      ; leave the debugger

GotWidth            cmpx      #51             ; is the screen wide enough for the full display
                    bge       WidthDone       ; branch if so
                    inc       <isnarrow       ; use the narrow displays
WidthDone           puls      x,y,b,a         ; restore the pointer to the breakpoint table
                    endc

* clear the breakpoint table and the spare area, up to the line buffer
ClearBkptLoop       clr       ,x+             ; clear one byte
                    cmpx      <buffptr        ; reached the line buffer
                    bcs       ClearBkptLoop   ; branch if not
                    leax      >IcptRtn,pcr    ; point at the breakpoint and signal handler
                    lda       #$01            ; software interrupt vector one
                    os9       F$SSWi          ; catch SWI instructions
                    os9       F$Icpt          ; catch signals with the same routine
                    lbsr      WritCR          ; start on a new line
                    ldx       <buffptr        ; build the title in the line buffer
                    leay      >Title,pcr      ; point at the title text
                    lbsr      CopyY2X         ; copy it to the buffer
                    lbsr      WritLnOut       ; and write it out

* main loop: show the prompt, read a line from standard input, look up
* its first character in the command table and call the routine there.
* A command routine gets X just past the command character and U at
* the start of the module
GetInput            leay      >Prompt,pcr     ; point at the prompt
                    lbsr      PrintY          ; write it without a carriage return
                    lbsr      ReadLine        ; read a command line from standard input
                    leay      >CmdTbl,pcr     ; point just before the first command entry
                    lda       ,x              ; get the command character
                    cmpa      #'a             ; is it below lowercase a
                    bcs       FindCmdLoop     ; branch if so and use it unchanged
                    suba      #$20            ; make it uppercase
                    sta       ,x              ; put it back in the buffer
FindCmdLoop         leay      $03,y           ; step to the next command entry
                    lda       ,y              ; get its command character
                    beq       SyntxErr        ; branch at the end of the table
                    cmpa      ,x              ; is it the command typed
                    bne       FindCmdLoop     ; branch if not
                    leax      $01,x           ; move past the command character
                    ldd       $01,y           ; get the offset of the command routine
                    leau      >ModHeader,pcr  ; point at the start of the module
                    jsr       d,u             ; run the command
                    bra       GetInput        ; go back for another command

* the command was not recognized
SyntxErr            ldb       #E$CmdErr       ; report an illegal command
                    bsr       ShowErr         ; show the message
                    bra       GetInput        ; go back for another command

* show the error in B on standard error. Codes up to E$BadSWI are the
* debugger's own and have a message here, anything higher is a system
* error
ShowErr                                       ; report the error in B
                    cmpb      #E$BadSWI       ; is it one of the debugger errors
                    bhi       ShowErrNum      ; branch if not

                    leay      ETable,pcr      ; point at the table of message offsets
                    lslb                      ; two bytes for each entry
                    ldd       b,y             ; get the offset of the message
                    leay      d,y             ; point at the message text
                    ldx       <buffptr        ; point at the line buffer
                    lbsr      CopyY2X         ; copy the message to it
                    lbra      WritLnErr       ; write it to standard error and return

* show a system error. The system state version cannot use F$PErr, so
* it prints the number itself
ShowErrNum                                    ; report a system error number
                    ifeq      SYSDEBUG        ; user state version
                    os9       F$PErr          ; let the system print the error
                    rts                       ; return to the caller
                    else
                    pshs      b               ; save the error number
                    leay      ErrMsg,pcr      ; point at the error text
                    ldx       <buffptr        ; point at the line buffer
                    lbsr      CopyY2X         ; copy the text to it
                    puls      b               ; recover the error number
                    lbsr      Word2Dec3       ; add it as three decimal digits
                    lbra      WritLnErr       ; write it to standard error and return

ErrMsg              fcc       /ERROR #/       ; text ahead of the error number
                    fcb       0               ; end of text
                    endc

* offsets of the debugger error messages from this table, in error
* code order
ETable              fdb       E0-ETable       ; illegal constant
                    fdb       E1-ETable       ; divide by zero
                    fdb       E2-ETable       ; multiply overflow
                    fdb       E3-ETable       ; illegal operand
                    fdb       E4-ETable       ; right parenthesis missing
                    fdb       E5-ETable       ; right square bracket missing
                    fdb       E6-ETable       ; right angle bracket missing
                    fdb       E7-ETable       ; illegal register
                    fdb       E8-ETable       ; value too big for a byte
                    fdb       E9-ETable       ; illegal command
                    fdb       E10-ETable      ; memory is read only
                    fdb       E11-ETable      ; breakpoint table full
                    fdb       E12-ETable      ; breakpoint not found
                    fdb       E13-ETable      ; software interrupt that is not a breakpoint

* the debugger error messages, each ended by a zero byte
E0                  fcc       "Illegal constant" ; bad number
                    fcb       0               ; end of text
E1                  fcc       "Divide by zero" ; division by zero
                    fcb       0               ; end of text
E2                  fcc       "Multiply overflow" ; product too big for a word
                    fcb       0               ; end of text
E3                  fcc       "Illegal operand" ; operator without a legal operand
                    fcb       0               ; end of text
E4                  fcc       ") missing"     ; unclosed parenthesis
                    fcb       0               ; end of text
E5                  fcc       "} missing"     ; unclosed square bracket
                    fcb       0               ; end of text
E6                  fcc       "] missing"     ; unclosed angle bracket
                    fcb       0               ; end of text
E7                  fcc       "Illegal register" ; unknown register name
                    fcb       0               ; end of text
E8                  fcc       "Byte overflow" ; value over 255 for a byte
                    fcb       0               ; end of text
E9                  fcc       "Illegal command" ; unknown command letter
                    fcb       0               ; end of text
E10                 fcc       "ROM Memory"    ; stored byte did not read back
                    fcb       0               ; end of text
E11                 fcc       "Breakpoint table full" ; no free breakpoint entry
                    fcb       0               ; end of text
E12                 fcc       "Breakpoint not found" ; no breakpoint at that address
                    fcb       0               ; end of text
E13                 fcc       "Illegal SWI"   ; SWI that is not one of the breakpoints
                    fcb       0               ; end of text

* period command: show the byte at the current address. A second
* period goes back to the previous address, and an expression moves to
* a new one
DotCmd              lda       ,x              ; get the character after the command
                    cmpa      #C$PERD         ; is it a second period
                    bne       NotPrevious     ; branch if not
                    ldd       <prevaddr       ; go back to the previous address
                    bra       ShowByteAt      ; show the byte there

NotPrevious         cmpa      #C$CR           ; is it the end of the line
                    bne       EvalAddress     ; branch if not
ShowCurrent         ldd       <curraddr       ; stay at the current address
                    bra       ShowByteAt      ; show the byte there

EvalAddress         lbsr      EvalExpr        ; evaluate the address typed
                    lbcs      ShowErr         ; branch if it is not valid

* make D the current address, remember the old one as the previous
* address, and show the new address and the byte there
ShowByteAt          ldx       <curraddr       ; get the old current address
                    stx       <prevaddr       ; make it the previous address
                    std       <curraddr       ; make the new address current
                    pshs      b,a             ; save the new address
                    bsr       StartLine       ; start an indented line
                    ldd       ,s              ; get the address back
                    lbsr      Word2HexSpc     ; add it to the line in hexadecimal
                    puls      y               ; point at the byte
                    ldb       ,y              ; get the byte
                    lbsr      Byte2Hex        ; add it to the line in hexadecimal
                    lbra      WritLnOut       ; write the line and return

* minus command: move back one byte and show it
PrevByte            ldd       <curraddr       ; get the current address
                    ifne      H6309           ; 6309 version
                    decd                      ; move back one byte
                    else
                    subd      #$0001          ; move back one byte
                    endc
                    bra       ShowByteAt      ; show the byte there

* equals command: store a byte at the current address, then move on to
* the next byte. If the byte does not read back, report read only
* memory and stay put
SetLoc              bsr       EvalByte        ; evaluate the byte typed
                    lbcs      ShowErr         ; branch if it is not valid
                    ldx       <curraddr       ; point at the current address
                    stb       ,x              ; store the new byte
                    cmpb      ,x              ; see if it was really stored
                    beq       NextByte        ; branch if so and move to the next byte
                    ldb       #E$NotRAM       ; report read only memory
                    lbsr      ShowErr         ; show the message
                    bra       ShowCurrent     ; show the byte still there

* carriage return command: move on one byte and show it
NextByte            ldd       <curraddr       ; get the current address
                    ifne      H6309           ; 6309 version
                    incd                      ; move on one byte
                    else
                    addd      #$0001          ; move on one byte
                    endc
                    bra       ShowByteAt      ; show the byte there

* start an output line with the indent. Exits with X after the indent
* in the line buffer. D is preserved
StartLine           ldx       <buffptr        ; point at the line buffer
                    pshs      b,a             ; save the value for the caller
                    leay      >Spaces,pcr     ; point at the indent
                    lbsr      CopyY2X         ; copy it to the buffer
                    puls      pc,b,a          ; return with X after the indent

* space command: evaluate an expression and show it in hexadecimal and
* decimal
Calc                lbsr      EvalExpr        ; evaluate the expression typed
                    lbcs      ShowErr         ; branch if it is not valid
                    bsr       StartLine       ; start an indented line
                    pshs      b,a             ; save the result
                    lda       #'$             ; hexadecimal prefix
                    sta       ,x+             ; add it to the line
                    lda       ,s              ; recover the high byte of the result
                    lbsr      Word2HexSpc     ; add the result in hexadecimal
                    lda       #'#             ; decimal prefix
                    sta       ,x+             ; add it to the line
                    puls      b,a             ; recover the result
                    lbsr      Word2Dec5       ; add it in decimal
                    lbra      WritLnOut       ; write the line and return

* evaluate the expression at X, which must fit in a byte. Exits with
* the value in B, or carry set and the error code in B
EvalByte            lbsr      EvalExpr        ; evaluate the expression at X
                    bcs       EvalByteDone    ; branch if it is not valid
                    tsta                      ; does the value fit in a byte
                    beq       EvalByteDone    ; branch if so
                    ldb       #E$BytOvf       ; report a byte overflow
                    orcc      #Carry          ; flag the error
EvalByteDone        rts                       ; return the byte or the error code in B

* colon command: show all registers, show the one named, or change it
* if a value follows the name. GetReg returns Y at the register and A
* negative for a two byte register
ShowRegs            lbsr      CheckForCR      ; is a register named
                    beq       ShowAllRegs     ; branch if not and show them all
                    lbsr      GetReg          ; find the register
                    lbcs      ShowErr         ; branch if there is no such register
                    pshs      y,a             ; save the register size flag and pointer
                    lbsr      CheckForCR      ; does a new value follow the name
                    bne       SetRegister     ; branch if so
                    bsr       StartLine       ; start an indented line
                    puls      y,a             ; recover the size flag and pointer
                    tsta                      ; is it a two byte register
                    bpl       ShowByteReg     ; branch if not
                    ldd       ,y              ; get the register value
                    lbsr      Word2Hex        ; add it to the line in hexadecimal
                    bra       RegLineOut      ; go and write the line

ShowByteReg         ldb       ,y              ; get the register value
                    lbsr      Byte2Hex        ; add it to the line in hexadecimal
RegLineOut          lbra      WritLnOut       ; write the line and return

* change the register whose size flag and pointer are on the stack to
* the value of the expression at X
SetRegister         lda       ,s+             ; drop the size flag and test it
                    bpl       SetByteReg      ; branch if it is a one byte register
                    lbsr      EvalExpr        ; evaluate the new value
                    puls      y               ; recover the register pointer
                    lbcs      ReportErr       ; branch if the value is not valid
                    std       ,y              ; change the register
                    rts                       ; return to the command loop

SetByteReg          bsr       EvalByte        ; evaluate the new byte value
                    puls      y               ; recover the register pointer
                    lbcs      ReportErr       ; branch if the value is not valid
                    stb       ,y              ; change the register
                    rts                       ; return to the command loop

* labels for the narrow register display, in the order they are shown
ShrtHdr             fcc       "PC="           ; program counter
                    fcb       $00             ; end of label
                    fcc       "A="            ; accumulator A
                    fcb       $00             ; end of label
                    fcc       "B="            ; accumulator B
                    fcb       $00             ; end of label
                    ifne      H6309           ; registers only the 6309 has
                    fcc       "E="            ; accumulator E
                    fcb       $00             ; end of label
                    fcc       "F="            ; accumulator F
                    fcb       $00             ; end of label
                    endc
                    fcc       "CC="           ; condition codes
                    fcb       $00             ; end of label
                    fcc       "DP="           ; direct page
                    fcb       $00             ; end of label
                    fcc       "SP="           ; stack pointer
                    fcb       $00             ; end of label
                    fcc       "X="            ; index register X
                    fcb       $00             ; end of label
                    fcc       "Y="            ; index register Y
                    fcb       $00             ; end of label
                    fcc       "U="            ; user stack pointer
                    fcb       $00             ; end of label

* show all the registers in the image at regstack. A narrow screen
* gets labelled values over two lines, or three on a 6309
ShowAllRegs         tst       <isnarrow       ; is the screen narrow
                    beq       WidRegs         ; branch if not
                    pshs      u               ; save U for the caller
                    ldx       <buffptr        ; point at the line buffer
                    leay      <ShrtHdr,pcr    ; point at the first register label
                    ldu       <regstack       ; point at the register image
                    lbsr      CopyY2X         ; add the program counter label
                    ldd       R$PC,u          ; get the program counter
                    ifne      H6309           ; out of short branch range on the 6309
                    lbsr      AddWordHex      ; add it in hexadecimal
                    else
                    bsr       AddWordHex      ; add it in hexadecimal
                    endc
                    lbsr      CopyY2X         ; add the A label
                    ldb       R$A,u           ; get accumulator A
                    ifne      H6309           ; out of short branch range on the 6309
                    lbsr      AddByteHex      ; add it in hexadecimal
                    else
                    bsr       AddByteHex      ; add it in hexadecimal
                    endc
                    lbsr      CopyY2X         ; add the B label
                    ldb       R$B,u           ; get accumulator B
                    ifne      H6309           ; out of short branch range on the 6309
                    lbsr      AddByteHex      ; add it in hexadecimal
                    else
                    bsr       AddByteHex      ; add it in hexadecimal
                    endc
                    lbsr      CopyY2X         ; add the E label or the condition codes label
                    ifne      H6309           ; the 6309 has two more accumulators
                    ldb       R$E,u           ; get accumulator E
                    bsr       AddByteHex      ; add it in hexadecimal
                    lbsr      CopyY2X         ; add the F label
                    ldb       R$F,u           ; get accumulator F
                    bsr       AddByteHex      ; add it in hexadecimal
                    pshs      y               ; save the label pointer
                    lbsr      WritLnOut       ; end the first line on a 6309
                    puls      y               ; recover the label pointer
                    lbsr      CopyY2X         ; add the condition codes label
                    endc
                    ldb       R$CC,u          ; get the condition codes
                    bsr       AddByteHex      ; add them in hexadecimal
                    lbsr      CopyY2X         ; add the direct page label
                    ldb       R$DP,u          ; get the direct page register
                    bsr       AddByteHex      ; add it in hexadecimal
                    ifeq      H6309           ; the 6809 display breaks here
                    pshs      y               ; save the label pointer
                    lbsr      WritLnOut       ; end the first line on a 6809
                    puls      y               ; recover the label pointer
                    endc
                    lbsr      CopyY2X         ; add the stack pointer label
                    tfr       u,d             ; the register image is where the stack points
                    bsr       AddWordHex      ; add its address in hexadecimal
                    lbsr      CopyY2X         ; add the X label
                    ldd       R$X,u           ; get index register X
                    bsr       AddWordHex      ; add it in hexadecimal
                    ifne      H6309           ; the 6309 display breaks here
                    pshs      y               ; save the label pointer
                    lbsr      WritLnOut       ; end the second line on a 6309
                    puls      y               ; recover the label pointer
                    endc
                    lbsr      CopyY2X         ; add the Y label
                    ldd       R$Y,u           ; get index register Y
                    bsr       AddWordHex      ; add it in hexadecimal
                    lbsr      CopyY2X         ; add the U label
                    ldd       R$U,u           ; get the user stack pointer
                    bsr       AddWordHex      ; add it in hexadecimal
                    lbsr      WritLnOut       ; write the last line
                    puls      pc,u            ; restore U and return

* show the registers on a wide screen, as one line of headings and one
* line of values. Y walks up the register image, which is in the order
* the processor stacks it
WidRegs             lbsr      StartLine       ; start an indented line
                    leay      >RegHdr,pcr     ; point at the column headings
                    lbsr      CopyY2X         ; add them to the line
                    lbsr      WritLnOut       ; write the headings
                    lbsr      StartLine       ; start another indented line
                    ldd       <regstack       ; the register image is where the stack points
                    bsr       AddWordHex      ; show the stack pointer
                    ldy       <regstack       ; point at the first register in the image
                    bsr       AddNextByte     ; show the condition codes
                    bsr       AddNextByte     ; show accumulator A
                    bsr       AddNextByte     ; show accumulator B
                    ifne      H6309           ; registers only the 6309 has
                    bsr       AddNextByte     ; show accumulator E
                    bsr       AddNextByte     ; show accumulator F
                    endc
                    bsr       AddNextByte     ; show the direct page register
                    bsr       AddNextWord     ; show index register X
                    bsr       AddNextWord     ; show index register Y
                    bsr       AddNextWord     ; show the user stack pointer
                    bsr       AddNextWord     ; show the program counter
                    lbra      WritLnOut       ; write the line and return

* add a value to the line at X in hexadecimal. The first and third
* routines take a word and the fourth a byte from Y and move Y past
* it. The second entry takes the word in D and the last the byte in B.
* All but AddWordNoSpace add a space after it
AddNextWord         ldd       ,y++            ; get the next word at Y
AddWordHex          lbra      Word2HexSpc     ; add it in hexadecimal with a space

AddWordNoSpace      ldd       ,y++            ; get the next word at Y
                    lbra      Word2Hex        ; add it in hexadecimal without a space

AddNextByte         ldb       ,y+             ; get the next byte at Y
AddByteHex          lbra      Byte2HexSpc     ; add it in hexadecimal with a space

* skip spaces at X and test for the end of the line. Exits with the
* character in A and zero set if it is a carriage return
CheckForCR          lbsr      EatSpace        ; skip to the next character that is not a space
                    cmpa      #C$CR           ; is it the end of the line
                    rts                       ; return with the answer in the zero flag

* B command: show all breakpoints, or set one if an address is given.
* An entry is the address, zero if the entry is empty, and the program
* byte saved when the breakpoint is put in memory
SetBkpt             bsr       CheckForCR      ; is an address given
                    bne       AddBkpt         ; branch if so
                    lbsr      StartLine       ; start an indented line
                    ldy       <bptable        ; point at the first breakpoint
                    ldb       #NumBrkPt       ; number of entries in the table
                    pshs      b               ; keep the count on the stack
ListBkptLoop        ldd       ,y              ; get the breakpoint address
                    beq       ListNextBkpt    ; branch if the entry is empty
                    lbsr      Word2HexSpc     ; add the address to the line
ListNextBkpt        leay      $03,y           ; step to the next entry
                    dec       ,s              ; count this entry as done
                    bne       ListBkptLoop    ; branch if there are more
                    leas      $01,s           ; drop the count
                    lbra      WritLnOut       ; write the line and return

* set a breakpoint, using its existing entry or the first empty one
AddBkpt             lbsr      EvalExpr        ; evaluate the breakpoint address
                    bcs       ReportErr       ; branch if it is not valid
                    pshs      b,a             ; save the address
                    bsr       SrchBkpt        ; see if it is already in the table
                    beq       StoreBkpt       ; branch if so and store it over itself
                    ifne      H6309           ; 6309 version
                    clrd                      ; an empty entry holds address zero
                    else
                    ldd       #$0000          ; an empty entry holds address zero
                    endc
                    bsr       SrchBkpt        ; look for an empty entry
                    beq       StoreBkpt       ; branch if one is found
                    ldb       #E$BPTFull      ; report that the table is full
                    leas      $02,s           ; drop the saved address
ReportErr           lbra      ShowErr         ; show the message and return

StoreBkpt           puls      b,a             ; recover the breakpoint address
                    std       ,y              ; store it in the entry found
                    rts                       ; return to the command loop

* search the breakpoint table for the address in D, or for an empty
* entry if D is zero. Exits with zero set and Y at the entry, or zero
* clear and E$NoBkPt in B
SrchBkpt            pshs      u               ; save U for the caller
                    tfr       d,u             ; keep the wanted address in U
                    ldb       #NumBrkPt       ; number of entries in the table
                    ldy       <bptable        ; point at the first breakpoint
SrchBkptLoop        cmpu      ,y              ; is this the wanted address
                    beq       SrchBkptDone    ; branch if so
                    leay      $03,y           ; step to the next entry
                    decb                      ; count this entry as done
                    bne       SrchBkptLoop    ; branch if there are more
                    ldb       #E$NoBkPt       ; error code for a breakpoint not found
                    andcc     #^Zero          ; flag that nothing matched
SrchBkptDone        puls      pc,u            ; restore U and return

* K command: remove the breakpoint at the address given, or all of
* them if there is none
KillBkpt            bsr       CheckForCR      ; is an address given
                    beq       KillAll         ; branch if not
                    lbsr      EvalExpr        ; evaluate the breakpoint address
                    bcs       ReportErr       ; branch if it is not valid
                    bsr       SrchBkpt        ; look for it in the table
                    bne       ReportErr       ; branch if it is not there
                    ifne      H6309           ; 6309 version
                    clrd                      ; address zero marks an empty entry
                    else
                    clra                      ; address zero marks an empty entry
                    clrb                      ; and its low byte
                    endc
                    std       ,y              ; empty the entry
                    rts                       ; return to the command loop

* remove all breakpoints
KillAll             ldy       <bptable        ; point at the first breakpoint
                    ldb       #NumBrkPt*3     ; number of bytes in the table
KillAllLoop         clr       ,y+             ; clear one byte
                    decb                      ; count it
                    bne       KillAllLoop     ; branch if there are more
                    rts                       ; return to the command loop

* G: run the program, from the address given at X or else from where
* it stopped. The saved program counter is changed first if there is
* an address
GoPC                bsr       CheckForCR      ; see whether an address was given
                    beq       PlantBkpts      ; branch if none to resume at the saved address
                    lbsr      EvalExpr        ; evaluate the address to go to
                    bcs       ReportErr       ; branch if that failed
                    ldy       <regstack       ; point at the saved registers
                    std       R$PC,y          ; make the address the new program counter

* plant an SWI at every breakpoint, keeping the byte it replaces in
* the third byte of the table entry, then load the saved registers. A
* breakpoint at the address where the program resumes is left out, so
* that it can move on. The entry count is the size of the register
* stack, which is 12 on the 6809 like the table but 14 on the 6309,
* where the two extra entries fall in the cleared area after the table
PlantBkpts          ldy       <bptable        ; point at the breakpoint table
                    ldb       #R$Size         ; count the entries by the size of the register stack
                    ldx       <regstack       ; point at the saved registers
                    ldx       R$PC,x          ; get the address the program will resume at
PlantBkptLoop       ldu       ,y              ; get the breakpoint address in this entry
                    beq       NextPlant       ; branch if the entry is empty
                    lda       ,u              ; get the instruction byte at the breakpoint
                    sta       $02,y           ; keep it in the entry
                    cmpx      ,y              ; is the program resuming at this breakpoint
                    beq       NextPlant       ; branch if so to let it get past
                    lda       #$3F            ; get the SWI opcode
                    sta       ,u              ; plant it at the breakpoint
NextPlant           leay      $03,y           ; move to the next breakpoint entry
                    decb                      ; count this entry
                    bne       PlantBkptLoop   ; loop until every entry is done
                    lds       <regstack       ; switch to the stack of the program
                    rti                       ; load its registers and run it

* M: dump memory from the first address to the second in hexadecimal
* and characters. Lines hold 16 bytes, or 8 on a narrow screen, and
* both ends are rounded out to whole lines
MemDump             bsr       GetTwoValues    ; get the start and end addresses
                    bcs       ReportErr       ; branch if that failed
                    tst       <isnarrow       ; is this a narrow screen
                    bne       RoundEndNarrow  ; branch if so
                    orb       #$0F            ; round the end up to a full line of 16 bytes
                    bra       SwapDumpEnds    ; go swap the addresses

RoundEndNarrow      orb       #$07            ; round the end up to a full line of 8 bytes
SwapDumpEnds        exg       d,u             ; put the start in D and the end in U
                    tst       <isnarrow       ; is this a narrow screen
                    bne       RoundStartNarrow ; branch if so
                    andb      #$F0            ; round the start down to a multiple of 16
                    bra       SaveDumpEnds    ; go save the addresses

RoundStartNarrow    andb      #$F8            ; round the start down to a multiple of 8
SaveDumpEnds        pshs      u,b,a           ; stack the line address with the end address below it
                    cmpd      $02,s           ; is the start before the end
                    bcc       DumpDone        ; branch if not as there is nothing to dump

* the end test uses the line address less one, so that a dump up to
* $FFFF stops when the address wraps to zero
DumpLineLoop        ldy       ,s              ; get the address of this line
                    leay      -$01,y          ; step back to the last byte already dumped
                    cmpy      $02,s           ; has the end been reached
                    leay      $01,y           ; restore the line address and keep the carry
                    bcs       BuildDumpLine   ; branch if there is more to dump
DumpDone            puls      pc,u,b,a        ; drop the addresses and return

BuildDumpLine       ldx       <buffptr        ; point at the line buffer
                    tfr       y,d             ; copy the line address
                    lbsr      Word2HexSpc     ; start the line with the address
                    tst       <isnarrow       ; is this a narrow screen
                    bne       NarrowWords     ; branch if so
                    ldb       #8              ; a wide line shows 8 words
                    bra       SaveWordCount   ; go save the count

NarrowWords         ldb       #4              ; a narrow line shows 4 words
SaveWordCount       pshs      b               ; keep the count on the stack
DumpWordLoop        tst       <isnarrow       ; is this a narrow screen
                    bne       DumpWordNarrow  ; branch if so
                    lbsr      AddNextWord     ; add the next word and a space
                    bra       CountDumpWord   ; go count the word

DumpWordNarrow      lbsr      AddWordNoSpace  ; add the next word with no space
CountDumpWord       dec       ,s              ; count this word
                    bne       DumpWordLoop    ; loop until the line has all its words
                    tst       <isnarrow       ; is this a narrow screen
                    bne       NarrowChars     ; branch if so
                    ldb       #16             ; a wide line shows 16 characters
                    bra       SaveCharCount   ; go save the count

NarrowChars         lbsr      AddSpace        ; add the one space before the characters
                    ldb       #8              ; a narrow line shows 8 characters
SaveCharCount       stb       ,s              ; make it the new count
                    ldy       $01,s           ; go back to the first byte of the line
DumpCharLoop        lda       ,y+             ; get the next byte
                    cmpa      #'~             ; is it above the printable characters
                    bhi       DotForChar      ; branch if so
                    cmpa      #C$SPAC         ; is it below the printable characters
                    bcc       AddDumpChar     ; branch if not
DotForChar          lda       #'.             ; show a full stop for an unprintable byte
AddDumpChar         sta       ,x+             ; add the character to the line
                    dec       ,s              ; count this character
                    bne       DumpCharLoop    ; loop until the line has all its characters
                    leas      $01,s           ; drop the count
                    sty       ,s              ; save the address of the next line
                    lbsr      WritLnOut       ; write the finished line
                    bra       DumpLineLoop    ; go see whether there is more

* evaluate two parameters at X. The first value comes back in U and
* the second in D. On an error the carry is set with the code in B
GetTwoValues        lbsr      EvalExpr        ; evaluate the first parameter
                    bcs       GetTwoDone      ; branch if that failed
                    tfr       d,u             ; keep the first value in U
                    lbsr      EvalExpr        ; evaluate the second parameter
GetTwoDone          rts                       ; return with the carry showing any error

* C: clear and test memory from the first address to the second. One
* bit is walked down through each byte, which leaves it zero, and the
* address of every byte that fails is shown after a dash
ClearMem            bsr       GetTwoValues    ; get the start and end addresses
                    lbcs      ShowErr         ; branch if that failed
                    pshs      b,a             ; save the end address
ClearMemLoop        cmpu      ,s              ; is this address past the end
                    bls       TestByte        ; branch if not
                    puls      pc,b,a          ; drop the end address and return

TestByte            ldd       #$8008          ; start at the top bit with 8 bits to test
                    sta       ,u              ; store the test pattern
TestBitLoop         cmpa      ,u              ; does the memory hold the pattern
                    bne       BadByte         ; branch if not to report a bad byte
                    lsra                      ; move the expected bit down
                    lsr       ,u              ; move the bit in memory down
                    decb                      ; count this bit
                    bne       TestBitLoop     ; loop until all 8 bits are tested
                    bra       NextTestByte    ; go on as the byte is good and now zero

BadByte             lbsr      StartLine       ; start a line with spaces
                    ldd       #$2D20          ; get a dash and a space
                    std       ,x++            ; add them to the line
                    tfr       u,d             ; copy the address of the bad byte
                    lbsr      Word2Hex        ; add it to the line in hexadecimal
                    lbsr      WritLnOut       ; write the line
NextTestByte        leau      1,u             ; move to the next byte
                    bra       ClearMemLoop    ; go test it

* entered with the registers of the program on the stack, for an SWI
* or for a signal, as F$SSWi and F$Icpt both point here. It finds the
* data area of the debugger, saves the stack pointer, moves the saved
* program counter back over the SWI and changes to the stack of the
* debugger
IcptRtn             equ       *               ; entered for an SWI or a signal
                    ifne      H6309           ; for the 6309
                    tfr       0,dp            ; point the direct page at page zero
                    else
                    clra                      ; get page zero
                    tfr       a,dp            ; make it the direct page
                    endc
                    ifeq      Level-1         ; for Level 1 where the data area is not at page zero
                    ldx       <D.Proc         ; get the process descriptor
                    lda       P$ADDR,x        ; get the page number of the data area
                    tfr       a,dp            ; make it the direct page again
                    endc
                    sts       <regstack       ; save the stack pointer of the interrupted program
                    ldd       R$PC,s          ; get the program counter it stopped at
                    ifne      H6309           ; for the 6309
                    decd                      ; step back over the SWI
                    else
                    subd      #$0001          ; step back over the SWI
                    endc
                    std       R$PC,s          ; resume at the address of the breakpoint
                    lds       <debugstack     ; switch to the stack of the debugger
                    lbsr      SrchBkpt        ; look for a breakpoint at that address
                    beq       RemoveBkpts     ; branch if there is one
                    ldb       #E$BadSWI       ; report an SWI that is not a breakpoint
                    lbsr      ShowErr         ; write the error message

* put back the program bytes that the breakpoints replaced, then show
* the registers and go to the prompt
RemoveBkpts         ldy       <bptable        ; point at the breakpoint table
                    ldb       #NumBrkPt       ; get the number of entries
RemoveBkptLoop      ldx       ,y              ; get the breakpoint address in this entry
                    beq       NextRemove      ; branch if the entry is empty
                    lda       $02,y           ; get the instruction byte kept for it
                    sta       ,x              ; put it back in the program
NextRemove          leay      $03,y           ; move to the next entry
                    decb                      ; count this entry
                    bne       RemoveBkptLoop  ; loop until every entry is done
                    lbsr      WritCR          ; write an empty line
                    lbsr      StartLine       ; start a line with spaces
                    leay      >BkPtHdr,pcr    ; point at the breakpoint heading
                    lbsr      CopyY2X         ; add it to the line
                    lbsr      WritLnOut       ; write the line
                    lbsr      ShowAllRegs     ; show all the registers
                    lbra      GetInput        ; go get a command

* L: link to the module named at X and make its header the current
* address
LinkMod             bsr       LinkIt          ; link to the named module
                    lbcs      ShowErr         ; branch if that failed
                    ldx       <buffptr        ; point at the line buffer
                    tfr       u,d             ; copy the address of the module
                    pshs      u               ; save it for the unlink
                    lbsr      ShowByteAt      ; make it the current address and show its byte
                    lbsr      WritLnOut       ; write an empty line
                    puls      u               ; get the module address back
                    bra       ReleaseModule   ; go release the module where that is safe

* link to the module named at X, of any type. Returns the results of
* F$Link: U is the module header and X is past the name, or the carry
* is set with the error in B
LinkIt              lbsr      EatSpace        ; skip the spaces before the name
                    clra                      ; accept any type and language
                    os9       F$Link          ; link to the module name
                    rts                       ; return with the carry showing any error

* E: prepare the module named at X to run under the debugger. The data
* area is resized to hold the module memory after the two pages the
* debugger uses
PrepMod             bsr       LinkIt          ; link to the named module
                    lbcs      ShowErr         ; branch if that failed
                    ldd       M$Mem,u         ; get the memory size the module needs
                    addd      #512            ; add two pages for the debugger itself
                    os9       F$Mem           ; resize the data area and get its end in Y
                    bcc       UnlinkIt        ; branch if that worked
                    lbsr      ShowErr         ; write the error message

* shared exit of the link commands. At Level 1 the link is given up,
* and at Level 2 it is kept so that the module stays in the address
* space
ReleaseModule       equ       *               ; shared exit for the link command
                    ifeq      Level-1         ; for Level 1 where the module stays addressable
                    os9       F$UnLink        ; give up the link to the module
                    endc
                    rts                       ; return to the command loop

* build the starting state of the module: its parameters are copied to
* the end of memory with a register stack just before them. U and DP
* get the start of its data area, Y the end of memory, D the parameter
* length and PC the entry point
UnlinkIt            os9       F$UnLink        ; give up the link as only the address is needed
                    pshs      u,y,x           ; save the module and memory end and parameter start
FindParamEndLoop    lda       ,x+             ; get the next parameter character
                    cmpa      #C$CR           ; is it the carriage return
                    bne       FindParamEndLoop ; loop until the end of the parameters
                    clrb                      ; start the parameter length at zero
CopyParamLoop       lda       ,-x             ; get the previous parameter character
                    sta       ,-y             ; copy it down from the end of memory
                    incb                      ; count it
                    cmpx      ,s              ; is this the start of the parameters
                    bhi       CopyParamLoop   ; loop until they are all copied
                    sty       -R$U,y          ; meant to set X to the parameters but right only on the 6809
                    leay      -R$Size,y       ; leave room for the registers just before the parameters
                    sty       <regstack       ; make this the saved register stack
                    clra                      ; clear the high byte of the parameter length
                    std       R$A,y           ; pass the length in D
                    puls      u,x,b,a         ; drop the parameter start and get the memory end and module
                    stx       R$Y,y           ; pass the end of memory in Y
                    ldd       M$Exec,u        ; get the offset of the entry point
                    leax      d,u             ; work out the address of the entry point
                    stx       R$PC,y          ; make it the program counter
                    tfr       cc,a            ; get the current condition codes
                    ora       #Entire         ; mark the full register set as stacked
                    sta       R$CC,y          ; make them the condition codes of the program
                    tfr       dp,a            ; get the direct page of the debugger
                    adda      #$02            ; step over the two pages the debugger uses
                    clrb                      ; start at the beginning of the page
                    std       R$U,y           ; pass the start of the data area in U
                    sta       R$DP,y          ; make it the direct page of the program
                    lbra      ShowAllRegs     ; show the registers and return

* $: run a shell with the rest of the line at X as its parameters, and
* wait for it
ForkPrg             lbsr      EatSpace        ; skip the spaces before the parameters
                    ifne      H6309           ; for the 6309
                    clrd                      ; start the length at zero and ask for no extra memory
                    else
                    clra                      ; start the length at zero
                    clrb                      ; ask for no extra memory
                    endc
                    tfr       x,u             ; point at the parameters
                    tfr       d,y             ; clear the parameter length
ParamLengthLoop     leay      $01,y           ; count this character
                    lda       ,x+             ; get it
                    cmpa      #C$CR           ; is it the carriage return
                    bne       ParamLengthLoop ; loop until the end of the line
                    clra                      ; accept any type and language
                    leax      <ShellNam,pcr   ; point at the name of the shell
                    os9       F$Fork          ; start the shell with the rest of the line
                    bcs       ForkDone        ; branch if that failed
                    os9       F$Wait          ; wait for the shell to finish
ForkDone            lbcs      ShowErr         ; branch if there was an error
                    rts                       ; return to the command loop

* the shell name for F$Fork
ShellNam            fcc       "shell"         ; the program the dollar command runs
                    fcb       $00             ; end of the name

* Q: leave the debugger with no error. The second entry exits with the
* status in B
ExitOk              clrb                      ; leave with no error
ExitStatus          os9       F$Exit          ; exit with the status in B

* S: search for a byte or word from the current address up to an end
* address, as S endaddr byte or S endaddr word. A value with a zero
* high byte is taken as a byte. A match becomes the current address,
* and nothing is shown if there is none
SrchMem             lbsr      GetTwoValues    ; get the end address and the value to find
                    lbcs      ShowErr         ; branch if that failed
                    pshs      u               ; save the end address
                    ldx       <curraddr       ; start at the current address
                    tsta                      ; does the value fit in a byte
                    bne       SrchWordLoop    ; branch if not to look for a word
SrchByteLoop        cmpb      ,x+             ; is this the byte wanted
                    beq       SrchFound       ; branch if so
                    cmpx      ,s              ; has the end been reached
                    bne       SrchByteLoop    ; loop until it has
                    puls      pc,u            ; drop the end address and return with nothing found

SrchWordLoop        cmpd      ,x+             ; is this the word wanted
                    beq       SrchFound       ; branch if so
                    cmpx      ,s              ; has the end been reached
                    bne       SrchWordLoop    ; loop until it has
                    puls      pc,u            ; drop the end address and return with nothing found

SrchFound           leax      -$01,x          ; step back to the match
                    tfr       x,d             ; copy its address
                    leas      $02,s           ; drop the end address
                    lbra      ShowByteAt      ; make it the current address and show its byte

* the program counter points here until a module is prepared, so G
* returns to the debugger
DefBrk              swi                       ; enter the debugger if G is used with no program

* the title, the prompt and the indent, each ending in a zero byte
Title               fcc       "Interactive "  ; the first part of the title
                    ifeq      SYSDEBUG-1      ; for the system state debugger
                    fcc       "System "       ; the extra word in its title
                    endc
                    fcc       "Debugger"      ; the last part of the title
                    fcb       $00             ; end of the title

Prompt                                        ; the command prompt
                    ifeq      SYSDEBUG-1      ; for the system state debugger
                    fcc       "S"             ; the extra letter in its prompt
                    endc
                    fcc       "DB: "          ; the rest of the prompt
                    fcb       $00             ; end of the prompt
Spaces              fcc       "    "          ; the indent for the output lines
                    fcb       $00             ; end of the indent

* the heading for the wide register display
                    ifne      H6309           ; for the 6309
RegHdr              fcc       " SP  CC  A  B  E  F DP  X    Y    U    PC" ; the register names with E and F
                    else
RegHdr              fcc       " SP  CC  A  B DP  X    Y    U    PC" ; the register names
                    endc
                    fcb       $00             ; end of the heading

* the breakpoint heading runs on into the first bytes of the command
* table, so it reads as BKPT and a colon
BkPtHdr             fcc       "BKPT"          ; the breakpoint heading and it runs on into the next string
CmdTbl              fcc       ": "            ; ends the heading and fills the entry skipped by the search
                    fcb       $00             ; end of the heading

* the command table: a command character and the offset of its routine
* from the start of the module. The search steps on 3 bytes before its
* first compare, which skips the string above. A zero ends the table
                    fcc       /./             ; full stop
                    fdb       DotCmd          ; show the byte at an address
                    fcc       /=/             ; equals sign
                    fdb       SetLoc          ; store a byte at the current address
                    fcb       C$CR            ; carriage return alone
                    fdb       NextByte        ; show the next byte
                    fcb       C$SPAC          ; space
                    fdb       Calc            ; show the value of an expression
                    fcc       /-/             ; minus sign
                    fdb       PrevByte        ; show the previous byte
                    fcc       /:/             ; colon
                    fdb       ShowRegs        ; show or change registers
                    fcc       /K/             ; letter K
                    fdb       KillBkpt        ; kill one breakpoint or all of them
                    fcc       /M/             ; letter M
                    fdb       MemDump         ; dump memory
                    fcc       /C/             ; letter C
                    fdb       ClearMem        ; clear and test memory
                    fcc       /B/             ; letter B
                    fdb       SetBkpt         ; set a breakpoint or show them all
                    fcc       /G/             ; letter G
                    fdb       GoPC            ; run the program
                    fcc       /L/             ; letter L
                    fdb       LinkMod         ; link to a module
                    fcc       /E/             ; letter E
                    fdb       PrepMod         ; prepare a module to run
                    fcc       /$/             ; dollar sign
                    fdb       ForkPrg         ; run a shell command
                    fcc       /Q/             ; letter Q
                    fdb       ExitOk          ; leave the debugger
                    fcc       /S/             ; letter S
                    fdb       SrchMem         ; search memory
                    fcb       $00             ; end of the table

* write an empty line to standard output
WritCR              ldx       <buffptr        ; start with an empty line

* end the line at X with a carriage return and write the line buffer
* to standard output or standard error. X returns pointing at the line
* buffer
WritLnOut                                     ; finish the line and write it to standard output
                    bsr       cr@             ; add the carriage return
                    bra       llwout          ; go write the line
WritLnErr                                     ; finish the line and write it to standard error
                    bsr       cr@             ; add the carriage return
                    bra       llwerr          ; go write the line
cr@                 lda       #C$CR           ; get a carriage return
                    sta       ,x+             ; add it to the line
                    ldx       <buffptr        ; go back to the start of the line
                    ldy       #81             ; write at most 81 characters
                    rts                       ; return to write the line

* write the string at Y, which ends in a zero byte, to standard output
* with no carriage return. X returns pointing at the line buffer and U
* is changed
PrintY              tfr       y,x             ; point at the string to write
                    tfr       y,u             ; point at the string to measure
                    ldy       #$0000          ; start the length at zero
PrintYL             ldb       ,u+             ; get the next character
                    beq       llwout          ; branch if at the end to write the string
                    leay      $01,y           ; count the character
                    bra       PrintYL         ; go get another

                    ifeq      SYSDEBUG        ; for the ordinary debugger

* write the line at X, of at most Y bytes, to standard error or
* standard output. X returns pointing at the line buffer
llwerr              lda       #$02            ; use the standard error path
                    fcb       $8C             ; skip the next two bytes as the operand of a compare
llwout              lda       #$01            ; use the standard output path
                    os9       I$WritLn        ; write up to a carriage return or the length in Y
                    ldx       <buffptr        ; point at the line buffer again
                    rts                       ; return with the carry showing any error

* read a line of up to 80 characters from standard input into the line
* buffer. X returns pointing at it
ReadLine            ldx       <buffptr        ; point at the line buffer
                    ldy       #80             ; read at most 80 characters
                    clra                      ; use the standard input path
                    os9       I$ReadLn        ; read a line
                    ldx       <buffptr        ; point at the line that was read
                    rts                       ; return with the carry showing any error

                    else

* the 6551 registers, for the system state debugger
ADDR                equ       $FF68           ; the base address of the 6551

A_RXD               equ       ADDR+$00        ; receive data register
A_TXD               equ       ADDR+$00        ; transmit data register
A_STATUS            equ       ADDR+$01        ; status register when read
A_RESET             equ       ADDR+$01        ; software reset when written
A_CMD               equ       ADDR+$02        ; command register
A_CTRL              equ       ADDR+$03        ; control register

* values for the control register that select the baud rate
_B2400              equ       $1A             ; 2400 baud with 8 data bits and 1 stop bit
_B4800              equ       $1C             ; 4800 baud with 8 data bits and 1 stop bit
_B9600              equ       $1E             ; 9600 baud with 8 data bits and 1 stop bit
_B19200             equ       $1F             ; 19200 baud with 8 data bits and 1 stop bit

BAUD                equ       _B9600          ; the baud rate to use

* set up the 6551 with no parity, no echo and no interrupts, and with
* the transmitter and receiver on. A is changed
Init                                          ; set up the 6551
                    sta       A_RESET         ; reset it as any value will do
                    lda       #$0B            ; no parity or echo or interrupts with both directions on
                    sta       A_CMD           ; set the command register
                    lda       #BAUD           ; get the baud rate and character format
                    sta       A_CTRL          ; set the control register
                    lda       A_RXD           ; discard any stale received byte
                    rts                       ; return with the 6551 ready

* wait for one character from the 6551 and return it in A
Read                                          ; wait for a character
r@                  lda       A_STATUS        ; get the status
                    anda      #$08            ; keep the receiver full flag
                    beq       r@              ; loop until a character arrives
                    lda       A_RXD           ; get the character
                    rts                       ; return with it in A

* send the character in A to the 6551, waiting until there is room for
* it
Write                                         ; send a character
                    pshs      a               ; save the character
w@                  lda       A_STATUS        ; get the status
                    anda      #$10            ; keep the transmitter empty flag
                    beq       w@              ; loop until there is room
                    puls      a               ; get the character back
                    sta       A_TXD           ; send it
                    rts                       ; return to the caller

* shut down the 6551, which needs nothing done
Term                                          ; shut down the 6551
                    rts                       ; nothing needs doing

* write the string at X to the 6551, up to a carriage return or the
* length in Y. A line feed follows a carriage return. X returns
* pointing at the line buffer
llwerr                                        ; errors go to the same place as output
llwout                                        ; write a string to the 6551
                    pshs      a               ; save A for the caller
l@                  lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the carriage return
                    beq       e@              ; branch if so to end the line
                    leay      -1,y            ; count the character
                    beq       f@              ; branch if the length is used up
                    bsr       Write           ; send the character
                    bra       l@              ; go get another
e@                  bsr       Write           ; send the carriage return
                    lda       #C$LF           ; get a line feed
                    bsr       Write           ; send it as well
f@                  ldx       <buffptr        ; point at the line buffer again
                    clrb                      ; return no error
                    puls      a,pc            ; restore A and return

* read a line into the line buffer from the 6551, echoing it and
* handling backspace. It takes up to 80 characters and then the
* carriage return. X returns pointing at the line buffer, and the
* values passed in X and Y are not used
ReadLine                                      ; read an edited line from the 6551
                    ldx       <buffptr        ; point at the line buffer
                    pshs      y,x,a           ; save the registers with the start of the buffer
                    ldy       #80             ; leave room for 80 characters
l@                  bsr       Read            ; wait for a character
                    cmpa      #C$CR           ; is it a carriage return
                    beq       e@              ; branch if so
                    cmpa      #C$BSP          ; is it a backspace
                    beq       bs@             ; branch if so
                    cmpy      #$0000          ; is there any more room
                    beq       l@              ; ignore the character if not
                    leay      -1,y            ; count it against the room left
                    sta       ,x+             ; add it to the line
m@                  bsr       Write           ; echo it
                    bra       l@              ; go get another
e@                  sta       ,x              ; end the line with the carriage return
                    bsr       Write           ; echo it
                    lda       #C$LF           ; get a line feed
                    bsr       Write           ; send it as well
                    clrb                      ; return no error
                    puls      a,x,y,pc        ; restore the registers with X at the line
bs@                 cmpx      1,s             ; is the line empty
                    beq       l@              ; ignore the backspace if so
                    clr       ,-x             ; erase the last character
                    lbsr      Write           ; move the cursor back over it
                    lda       #C$SPAC         ; get a space
                    lbsr      Write           ; blank the character on the screen
                    leay      1,y             ; give back the room it used
                    lda       #C$BSP          ; get another backspace
                    bra       m@              ; go send it and carry on

                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
