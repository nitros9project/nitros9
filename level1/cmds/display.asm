********************************************************************
* Display - Character display utility
*
* $Id: display.asm,v 1.5 2003/09/04 23:06:16 boisy Exp $
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      ????/??/??
* Original Tandy/Microware version.
*
*   3      ????/??/??  Alan DeKok
* Added decimal, text features.
*   4      2020/07/04  L.Curtis Boyle
* Fixed bug with '0' characters in decimal conversion

                    nam       Display
                    ttl       Character display utility

* Disassembled 94/12/10 12:27:37 by Alan DeKok

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       4

                    mod       eom,name,tylg,atrv,Start,size ; module header

                    org       0               ; the data area
T.Delim             rmb       1               ; the character that ends the text being copied
D.Len               rmb       1               ; zero for one byte if the number fits or nonzero to force two
D.Word              rmb       2               ; the decimal number being built
                    rmb       200             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Display/       ; the module name
                    fcb       edition         ; the edition number

* change the parameters into bytes and write them. X points at the
* parameters. U points at the routine that gets the next byte, which
* each kind of item can change. the output is built over the
* parameters, since no item makes more bytes than it has characters
Start               pshs      x               ; save where the output starts for the length sum
                    leay      ,x              ; read from the same buffer as the output is never longer
                    leau      <Hex,pcr        ; start by reading hexadecimal numbers

Loop                jsr       ,u              ; get the next byte in the current mode
                    bcs       S.01            ; branch if the list has ended
                    stb       ,x+             ; add the byte to the output
                    bra       Loop            ; go and get another

* the list has ended, or a character was not understood. write what
* there is so far
S.01                tfr       x,d             ; get the end of the output
                    subd      ,s              ; take off the start to find its length
                    tfr       d,y             ; I$Write wants the length in Y
                    puls      x               ; point at the start of the output

                    lda       #$01            ; to standard output
                    os9       I$Write         ; write all of it at once
                    bcs       Exit            ; exit with the error if that failed

ClnExit             clrb                      ; no error
Exit                os9       F$Exit          ; end the program

* get a byte from a hexadecimal number of one or two digits, after
* skipping commas and spaces. a slash, a backslash or a double quote
* starts text and a period starts a decimal number. returns the byte
* in B, or carry set at the end of the line or at any other character
Do.Hex              leau      <Hex,pcr        ; go back to reading hexadecimal numbers
Hex                 ldb       ,y+             ; get the next character
                    cmpb      #C$COMA         ; is it a comma between items
                    bne       Hex.2           ; branch if not

Hex.1               ldb       ,y+             ; get the character after the comma or space
Hex.2               cmpb      #C$SPAC         ; is it a space
                    beq       Hex.1           ; branch if so to skip it

                    cmpb      #'/             ; does a slash start some text
                    beq       Do.Text         ; branch if so
                    cmpb      #'\             ; does a backslash start some text
                    beq       Do.Text         ; branch if so
                    cmpb      #'"             ; does a double quote start some text
                    beq       Do.Text         ; branch if so

                    cmpb      #C$PERD         ; does a period start a decimal number
                    beq       Decimal         ; branch if so

                    leay      -1,y            ; step back to the first digit
                    bsr       Nibble          ; get the value of the first digit
                    bcs       OK.2            ; return with carry set if it is not a digit
                    pshs      b               ; save it as the whole number so far
                    bsr       Nibble          ; get the value of a second digit
                    bcs       Hex.3           ; branch if there is none as one digit is enough
                    lsl       ,s              ; move the first digit up to the high four bits
                    lsl       ,s              ; second of the four shifts
                    lsl       ,s              ; this waits until a second digit is seen
                    lsl       ,s              ; because a number may have only one

                    addb      ,s              ; put the two digits together
                    stb       ,s              ; replace the saved number
Hex.3               clrb                      ; clear carry as there is a byte to write
                    puls      b,pc            ; return with the byte in B

* get the value of the hexadecimal digit at Y in B and step past it.
* carry is set, and Y stays, if there is no digit there
Nibble              ldb       ,y              ; look at the character without taking it
                    cmpb      #C$CR           ; is it the end of the line
                    beq       Error           ; branch if so

                    cmpb      #'0             ; is it below the decimal digits
                    blo       Error           ; branch if so as it is not a digit

                    cmpb      #'9             ; is it a decimal digit
                    bls       OK              ; branch if so

                    cmpb      #'A             ; is it below the letters
                    blo       Error           ; branch if so as it is not a digit

                    andb      #$DF            ; make the letter upper case
                    cmpb      #'F             ; is it past the last hexadecimal digit
                    bhi       Error           ; branch if so

                    subb      #'A-'9-1        ; close the gap between the digits and the letters
OK                  subb      #'0             ; turn the character into its value

OK.0                leay      1,y             ; take the character
OK.1                clra                      ; clear carry as there is a byte in B
OK.2                rts                       ; return to the caller

* return with carry set, which ends the output
Error               comb                      ; set carry to say there is no byte
                    rts                       ; return to the caller

* get a byte from text. the character that started the text ends it
* too, and writing it twice puts one of them in the output
Do.Text             leau      <Text,pcr       ; read text until the delimiter comes again
                    stb       <T.Delim        ; remember which character ends the text
Text                ldb       ,y+             ; get the next character of the text
                    cmpb      <T.Delim        ; is it the delimiter
                    beq       T.Check         ; branch if so to see whether it is doubled
                    cmpb      #C$CR           ; is it the end of the line
                    beq       Error           ; branch if so to end the output
                    bra       OK.1            ; return the character as it is

T.Check             lda       ,y              ; look at the character after the delimiter
                    cmpa      <T.Delim        ; is it the delimiter again
                    beq       OK.0            ; branch if so to write one and skip the other
                    bra       Do.Hex          ; the text has ended so go on with numbers

* get a decimal number of one or two bytes. a letter w after the
* period forces two bytes, and a number above 255 takes two anyway.
* the high byte goes straight to the output and the low byte is
* returned in B. a number above 65535 wraps round without an error
Decimal             lda       ,y              ; look at the character after the period
                    anda      #$DF            ; make it upper case
                    cmpa      #'W             ; is a two byte number wanted
                    bne       D.One           ; branch if not
                    leay      1,y             ; skip the letter
                    lda       #1              ; force two bytes
                    fcb       $21             ; brn opcode that hides the next instruction

D.One               clra                      ; one byte unless the number needs two
                    sta       <D.Len          ; save the choice

                    clra                      ; start the number at zero
                    clrb                      ; the low byte too
                    std       <D.Word         ; save it as the number so far

D.Read              lda       ,y+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       D.CR            ; branch if so to write the number and finish

                    cmpa      #'0             ; is it below the decimal digits
                    blo       D.Done0         ; branch if so as the number is complete
                    cmpa      #'9             ; is it above the decimal digits
                    bhi       Error           ; branch if so and drop the number
                    suba      #'0             ; turn the digit into its value

                    pshs      a               ; save it to add in below
                    ldd       <D.Word         ; get the number so far
                    aslb                      ; start with twice the number
                    rola                      ; and the high byte
                    aslb                      ; now four times
                    rola                      ; and the high byte
                    aslb                      ; now eight times
                    rola                      ; and the high byte
                    addd      <D.Word         ; nine times
                    addd      <D.Word         ; ten times
                    addb      ,s+             ; add the new digit and drop it from the stack
                    adca      #0              ; take any carry into the high byte
                    std       <D.Word         ; save the number
                    bra       D.Read          ; go and get another digit

D.Done0             leay      -1,y            ; step back to the character that ended the number
D.Done              ldd       <D.Word         ; get the finished number
                    tst       <D.Len          ; were two bytes asked for
                    bne       D.Two           ; branch if so
                    tst       <D.Word         ; does the number fit in one byte
                    beq       D.Exit          ; branch if so to write only the low byte

D.Two               sta       ,x+             ; add the high byte to the output
D.Exit              clra                      ; clear carry as the low byte is in B
                    rts                       ; return to the caller

* the line ended straight after the number. the next call for a byte
* goes to Error
D.CR                leau      <Error,pcr      ; make the next call end the output
                    bra       D.Done          ; go and write this number first

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
