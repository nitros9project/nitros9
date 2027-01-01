********************************************************************
* Error - Show text error messages
*
* By Bob Devries (c) 2003; bdevries@gil.com.au
*
* Released under the GNU public licence
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/01/20  Bob Devries
* Rewrote in assembler for size.
*
*          2003/01/21  Bob Devries
* Fixed problem with trailing space.

                    nam       Error
                    ttl       Show text error messags

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

name                fcs       /Error/         ; the module name
                    fcb       edition         ; the edition number

                    org       0               ; the data area
path                rmb       1               ; the path to the error message file
same                rmb       1               ; the number of characters that match or zero for no match
prmptr              rmb       2               ; the parameter being looked up
prmend              rmb       2               ; the end of the parameters
length              rmb       2               ; the length of that parameter
parbuff             rmb       256             ; a copy of the parameters with a zero byte after each
filbuff             rmb       256             ; the line read from the error message file
stack               rmb       350             ; room for the stack
size                equ       .               ; the size of the data area

* the program entry. X points at the parameters and D holds their
* length. Open the message file, then copy the parameters with a zero
* byte in place of each space and of the carriage return
start               cmpd      #1              ; is there only a carriage return
                    lbeq      help            ; show the help if so
                    tfr       d,y             ; count the characters in Y
                    bsr       open            ; open the error message file
                    bcs       exit            ; exit with the error if that failed
                    pshs      u               ; save the data area pointer
                    leau      parbuff,u       ; point at the buffer for the parameters
entry0              lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; does a space end this parameter
                    beq       entry1          ; branch if so
                    cmpa      #C$CR           ; does the line end here
                    bne       nocr            ; branch if not to keep the character
entry1              clra                      ; put a zero byte in its place
nocr                sta       ,u+             ; store the character
                    leay      -1,y            ; count it
                    bne       entry0          ; loop until all are copied
                    clr       ,u              ; end the copy with one more zero byte
                    tfr       u,y             ; keep the end of the copy
                    puls      u               ; get the data area pointer back
                    sty       <prmend         ; save it as the end of the parameters

* look up each parameter. Every line of the file starts with an error
* number and a space
                    leax      parbuff,u       ; point at the first parameter
                    stx       <prmptr         ; make it the one to look up
entry2              lda       ,x              ; is there another zero byte here
                    bne       entry3          ; branch if not as a parameter starts here
                    leax      1,x             ; step over the empty parameter
                    bra       rered2          ; go on to the next one

entry3              bsr       strlen          ; measure the parameter
                    std       <length         ; save its length
reread              bsr       readlin         ; read a line of the message file
                    bcc       rered0          ; branch if that worked
                    cmpb      #E$EOF          ; is it the end of the file
                    lbeq      unknown         ; the number is not in the file if so
rered0              bsr       compare         ; does the line start with this number
                    beq       reread          ; read the next line if not
                    bsr       print           ; write the whole line
                    bcs       exit            ; exit with the error if that failed

* step to the next parameter and start again at the top of the file
rered1              ldd       <length         ; get the length of the parameter
                    ldx       prmptr          ; point at the parameter
                    leax      d,x             ; step past its characters
                    leax      1,x             ; step past the zero byte after it
rered2              clrb                      ; no error in case this is the end
                    cmpx      <prmend         ; was that the last parameter
                    bge       exit            ; exit if so
                    stx       <prmptr         ; make this the parameter to look up
                    lbsr      seek0           ; go back to the start of the file
                    bra       entry2          ; go and look it up

* end the program. B holds the status
exit                os9       F$Exit          ; end the program with the status in B

* open the file of error messages. Returns with carry set and the
* error in B if that fails. X is preserved
open                pshs      x               ; save the parameter pointer
                    leax      errmsg,pcr      ; point at the name of the message file
                    lda       #READ.          ; for reading only
                    os9       I$Open          ; open the file
                    bcs       open0           ; branch if that failed
                    sta       <path           ; save the path
open0               puls      x,pc            ; restore the parameter pointer and return the status

* read the next line of the message file into filbuff. Returns with
* carry set and the error in B if that fails. X and Y are preserved
readlin             pshs      x,y             ; save the registers
                    lda       <path           ; from the message file
                    ldy       #256            ; up to 256 characters
                    leax      filbuff,u       ; into the line buffer
                    os9       I$ReadLn        ; read a line
                    puls      x,y,pc          ; restore the registers and return the status

* write the line in filbuff to standard output. Returns with carry set
* and the error in B if that fails
print               pshs      x,y,a           ; save the registers
                    lda       #1              ; to standard output
                    leax      filbuff,u       ; point at the line
                    ldy       #256            ; up to 256 characters
                    os9       I$WritLn        ; write it up to the carriage return
                    puls      x,y,a,pc        ; restore the registers and return the status

* measure the text at X, which ends with a zero byte. Returns the
* length in D. X and Y are preserved
strlen              pshs      x,y             ; save the registers
                    ldy       #0              ; start with a length of zero
strl0               tst       ,x+             ; is this the zero byte at the end
                    beq       strl1           ; branch if so
                    leay      1,y             ; count the character
                    bra       strl0           ; go on to the next one

strl1               tfr       y,d             ; return the length in D
                    puls      x,y,pc          ; restore the registers and return

* compare the parameter with the number at the start of the line in
* filbuff. Returns with Z clear if they are the same and Z set if not.
* X and Y are preserved
compare             pshs      x,y             ; save the registers
                    clr       <same           ; no characters match yet
                    ldx       prmptr          ; point at the parameter
                    leay      filbuff,u       ; point at the line
comp0               lda       ,x+             ; get the next character of the parameter
                    beq       comp1           ; branch at its end
                    cmpa      ,y+             ; is it the same as the one in the line
                    bne       comp2           ; branch if not
                    inc       <same           ; count the match
                    bra       comp0           ; go on to the next character

comp1               lda       ,y              ; get the character of the line after the number
                    cmpa      #C$SPAC         ; does the number end there too
                    bne       comp2           ; branch if not as the line has a longer number
                    tst       <same           ; set the flags from the number of matching characters
                    puls      x,y,pc          ; restore the registers and return with Z clear

comp2               clr       <same           ; set Z to report no match
                    puls      x,y,pc          ; restore the registers and return

* the whole file was read without finding the number. Say so, then
* step to the next parameter
unknown             leax      unkmsg,pcr      ; point at the message
                    ldy       #unkmsgl        ; its length
                    lda       #1              ; to standard output
                    os9       I$Write         ; write it without ending the line
                    lbcs      exit            ; exit with the error if that failed
                    ldx       prmptr          ; point at the parameter
                    lda       #1              ; to standard output
                    ldy       <length         ; the length of the parameter
                    os9       I$Write         ; write the parameter after the message
                    lbcs      exit            ; exit with the error if that failed
                    lda       #1              ; to standard output
                    leax      return,pcr      ; point at a carriage return
                    ldy       #1              ; one character
                    os9       I$WritLn        ; end the line
                    lbcs      exit            ; exit with the error if that failed
                    ldx       prmptr          ; point at the parameter again
                    ldd       <length         ; get its length
                    leax      d,x             ; step past its characters
                    leax      1,x             ; step past the zero byte after it
                    clrb                      ; no error in case this is the end
                    cmpx      prmend          ; was that the last parameter
                    lbge      exit            ; exit if so
                    stx       <prmptr         ; make this the parameter to look up
                    bsr       seek0           ; go back to the start of the file
                    lbra      entry2          ; go and look it up

* go back to the start of the message file. X and U are preserved
seek0               pshs      x,u             ; save the registers that hold the position
                    lda       <path           ; the message file
                    ldx       #0              ; the high half of the position
                    ldu       #0              ; the low half of the position
                    os9       I$Seek          ; go back to the start of the file
                    puls      x,u,pc          ; restore the registers and return the status

* show how to use the command, then end the program
help                leax      hlpmsg,pcr      ; point at the syntax line
                    lda       #2              ; to standard error
                    ldy       #256            ; more than enough as the line ends itself
                    os9       I$WritLn        ; write the syntax line
                    lbcs      exit            ; exit with the error if that failed
                    leax      hlpmsg2,pcr     ; point at the line that says what the command does
                    lda       #2              ; to standard error
                    ldy       #256            ; more than enough again
                    os9       I$WritLn        ; write that line
                    lbcs      exit            ; exit with the error if that failed
                    clrb                      ; no error
                    lbra      exit            ; end the program

* the messages and the name of the message file
hlpmsg              fcc       /Error  errno [errno...]/ ; how to call the command
                    fcb       C$CR            ; end of the line
hlpmsg2             fcc       /Usage: returns error message for given error numbers/ ; what the command does
                    fcb       C$CR            ; end of the line
errmsg              fcc       "/DD/SYS/errmsg" ; the file that holds the messages
                    fcb       0               ; end of the file name
unkmsg              fcc       /Unknown error number - / ; goes before a number that is not in the file
unkmsgl             equ       *-unkmsg        ; the length of that message
return              fcb       C$CR            ; ends the line after the number

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
