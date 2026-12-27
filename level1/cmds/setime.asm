********************************************************************
* Setime - Set Date/Time
*
* This is a Setime for use when a Y2K compliant system is required.
*
* This is somewhat of a cheat in that any attempts to do a full
* 4 digit conversion on the entered date string would have
* seriously broken the nice, generally compact codeing of the
* original setime module.  I didn't want to do that, so I cheated
* and simply added one more byte to the date packet image it builds
* on the stack.  Its conversion algorithm does 2 digits per pass/byte
* so if you enter 1998 (You MUST now enter the year as a 4 digit
* value!), this image will have a $13 as itas first and unused
* digit, if you enter a 20xx date, it will be a $14.
*
* I check this value after the rest of the conversion is all
* done, and if its $14 (or more), an extra 100 ($64) is added to the
* os9 year byte before the system F$STime call is made, pointing
* the F$STime call at only the normal 6 byte packet of time data.
*
* I've played with this maybe 20 minutes.  Hopefully you can use
* this into the next century without any further concerns about
* the "Y2K" problem.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  10      ????/??/??  Gene Heskett
* Made Y2K compliant.
*
*  11      1999/05/07  Boisy G. Pitre
* Made totally compliant for 1900-2155.
*
*  12      2002/07/20  Boisy G. Pitre
* Typing a CR at the prompt no longer sets the time to a bogus value.

                    nam       Setime
                    ttl       Set Date/Time

* Disassembled 96/09/26 00:34:54 by Dsm v1.7 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       12

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
stack               rmb       450             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Setime/        ; the module name
                    fcb       10              ; the edition number from before the last two changes

* the messages
NoClkMsg            fcb       C$LF            ; start with
                    fcb       C$LF            ; two empty lines
                    fcb       C$BELL          ; and a beep
                    fcc       "  >> No Clock module found <<" ; the clock module is not in memory
                    fcb       C$LF            ; end of the line
                    fcb       C$LF            ; and an empty one
ClkErrMsg           fcb       C$LF            ; start with
                    fcb       C$LF            ; two empty lines
                    fcb       C$BELL          ; and a beep
                    fcc       "  >> Clock Initialization Errors <<" ; any other error from the clock
                    fcb       C$LF            ; end of the line
                    fcb       C$LF            ; and an empty one
Prompt              fcb       C$LF            ; start on a new line
                    fcc       "       yyyy/mm/dd hh:mm:ss" ; the form of the date and time
                    fcb       C$LF            ; end of the line
                    fcc       "Time ? "       ; and the question
PromptLen           equ       *-Prompt        ; its length

* the start of the program. X points at the parameters and D is their
* size. If there is no date in them, ask for it and read it into 20
* bytes on the stack
start               cmpd      #2              ; is there more than a carriage return
                    bcc       HaveDate        ; branch if so
                    leas      <-20,s          ; make room for the answer
                    leax      >Prompt,pcr     ; point at the question
                    ldy       #PromptLen      ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; ask it
                    leax      ,s              ; point at the room for the answer
                    lda       #C$CR           ; make it an empty line
                    sta       ,x              ; in case the read fails
                    ldy       #21             ; one more than the room as the byte after it is free
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; get the answer

* find the start of the date. An empty line leaves the clock as it is
HaveDate
GetNext             lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ExitOk          ; branch if so as there is nothing to do
                    cmpa      #C$SPAC         ; is it a space
                    beq       GetNext         ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    beq       GetNext         ; branch if so to skip it
                    leax      -1,x            ; point back at the start of the date

* build the time packet on the stack. The first byte is the century,
* which is not part of the packet that F$STime gets. A number that is
* missing becomes zero
                    leas      -7,s            ; make room for the century and the packet
                    bsr       GetNumber       ; get the first two digits of the year
                    stb       ,s              ; save them
                    bsr       GetNumber       ; get the other two
                    stb       1,s             ; save them
                    bsr       GetNumber       ; get the month
                    stb       2,s             ; save it
                    bsr       GetNumber       ; get the day
                    stb       3,s             ; save it
                    bsr       GetNumber       ; get the hour
                    stb       4,s             ; save it
                    bsr       GetNumber       ; get the minute
                    stb       5,s             ; save it
                    bsr       GetNumber       ; get the second
                    stb       6,s             ; save it
                    ldb       ,s              ; get the century
                    subb      #19             ; count from 1900
                    lda       #100            ; each one is
                    mul                       ; a hundred years
                    addb      1,s             ; add the year in the century
                    stb       1,s             ; save the years since 1900
                    leax      1,s             ; point at the packet
                    os9       F$STime         ; set the date and time
                    bcc       ExitOk          ; branch if that worked
                    cmpb      #E$NEMod        ; is there no such module
                    bne       ClkErr          ; branch if not
                    leax      >NoClkMsg,pcr   ; point at the message for that
                    ldy       #34             ; get its length
                    bra       WriteErr        ; write it

ClkErr              leax      >ClkErrMsg,pcr  ; point at the message for the other errors
                    ldy       #40             ; get its length
WriteErr            lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the message
ExitOk              clrb                      ; leave with no error even after a message
                    os9       F$Exit          ; leave the program

* get a number of up to two digits from X in B. One space, slash,
* colon, comma or period after it is skipped
GetNumber           clrb                      ; start with zero
                    bsr       GetDigit        ; add the first digit
                    bsr       GetDigit        ; add the second digit
                    lda       ,x+             ; get the character after the number
                    cmpa      #C$SPAC         ; is it a space
                    beq       NumberRet       ; branch if so
                    cmpa      #'/             ; is it a slash
                    beq       NumberRet       ; branch if so
                    cmpa      #':             ; is it a colon
                    beq       NumberRet       ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       NumberRet       ; branch if so
                    cmpa      #C$PERD         ; is it a period
                    beq       NumberRet       ; branch if so
                    leax      -1,x            ; point back at the character
NumberRet           rts                       ; return to the caller

* multiply the number in B by ten and add the digit at X. X moves past
* it. If there is no digit at X both stay as they are
GetDigit            lda       ,x              ; get a character
                    suba      #'0             ; make a number of it
                    bcs       DigitRet        ; branch if it is not a digit
                    cmpa      #9              ; is it more than nine
                    bhi       DigitRet        ; branch if so as it is not a digit
                    leax      1,x             ; step past it
                    pshs      a               ; save the digit
                    lda       #10             ; multiply the number
                    mul                       ; by ten
                    addb      ,s+             ; add the digit
DigitRet            rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
