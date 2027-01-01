********************************************************************
* List - List a text file
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4      ????/??/??
* Prehistoric.
*
*   5      ????/??/??
* Copyright notice removed from object.
* Stack and param space reserved.
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       List
                    ttl       List a text file

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5

                    mod       eom,name,tylg,atrv,start,size ; module header

BUFSIZ              set       200             ; the most to read at a time

                    org       0               ; the data area

* the data area
filepath            rmb       1               ; the path to the file
parmptr             rmb       2               ; the next file name in the parameters
readbuff            rmb       BUFSIZ          ; the line of text
                    rmb       250             ; room for the stack
                    rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /List/          ; the module name
                    fcb       edition         ; the edition number

* the program entry. X points at the parameters. Copy each file named
* there to standard output. I$Open leaves X at the next name or at the
* end of the line
start               stx       <parmptr        ; save the place in the parameters
                    lda       #READ.          ; open the file for reading
                    os9       I$Open          ; open the file
                    bcs       LIST50          ; exit with the error if that failed
                    sta       <filepath       ; save the path number
                    stx       <parmptr        ; save the place of the next name

* copy the file one line at a time. A line longer than the buffer
* comes in pieces, which are written one after the other
LIST20              lda       <filepath       ; the path to the file
                    leax      readbuff,u      ; point at the buffer
                    ldy       #BUFSIZ         ; the most to read
                    os9       I$ReadLn        ; read a line
                    bcs       LIST30          ; branch at the end of the file or on an error
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    bcc       LIST20          ; loop while there is no error
                    bra       LIST50          ; exit with the error

* go on with the next file at the end of this one
LIST30              cmpb      #E$EOF          ; was it the end of the file
                    bne       LIST50          ; exit with the error if not
                    lda       <filepath       ; the path to the file
                    os9       I$Close         ; close the file
                    bcs       LIST50          ; exit with the error if that failed
                    ldx       <parmptr        ; point at the next name
                    lda       ,x              ; get its first character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       start           ; branch if not to list the next file
                    clrb                      ; no error
LIST50              os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
