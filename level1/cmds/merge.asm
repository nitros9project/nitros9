********************************************************************
* Merge - Merge files into one file
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* Prehistoric.
*
*   4      ????/??/??
* Copyright notice removed from object.
* Stack and param space reserved.
* From Tandy OS-9 Level One VR 02.00.00.
*
*   5      2003/09/06
* Added -z option to read files from stdin

                    nam       Merge
                    ttl       Merge files into one file

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5

* Here are some tweakable options
STACKSZ             set       128             ; the stack size to allow for in bytes
PARMSZ              set       256             ; the parameter size to allow for in bytes

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. Only the stack comes after the copy buffer, so the
* buffer takes up all the memory that the process is given beyond the
* least it asks for
path                rmb       1               ; the path of the file being copied
param               rmb       2               ; where the next name in the parameters starts
d.ptr               rmb       2               ; the start of the copy buffer
d.size              rmb       2               ; the size of the copy buffer
d.buff              rmb       128             ; a line of file names from standard input
d.buffer            rmb       2496            ; the copy buffer at its smallest
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Merge/         ; the module name
                    fcb       edition         ; the edition number

* work out how large the copy buffer can be. On entry U is the start
* of the data area, X and S are its end and the start of the
* parameters, Y is the end of the parameters and D is their size
start               subd      #$0001          ; one byte is just the carriage return
                    beq       Exit            ; branch if there are no parameters

                    leay      d.buffer,u      ; point at the copy buffer
                    stx       <param          ; save where the parameters start
                    tfr       s,d             ; take the end of the data area
                    pshs      y               ; save the start of the buffer
                    subd      ,s++            ; get the room between the two
                    subd      #STACKSZ+PARMSZ ; leave space for the stack
                    std       <d.size         ; save the size of the buffer
                    leay      d.buffer,u      ; point at the copy buffer again
                    sty       <d.ptr          ; save where it starts

* look for an option anywhere among the parameters
do.opts             ldx       <param          ; point at the parameters
do.opts2            lbsr      space           ; skip the spaces

                    cmpa      #C$CR           ; is this the end of the line
                    beq       do.file         ; branch if so to copy the files named

                    cmpa      #'-             ; is this an option
                    beq       do.dash         ; branch if so
                    lbsr      nonspace        ; skip the file name

                    cmpa      #C$CR           ; is this the end of the line
                    beq       do.file         ; branch if so to copy the files named
                    bra       do.opts2        ; look at the next word

* copy each file named in the parameters
do.file             ldx       <param          ; point at the next name
                    bsr       space           ; skip the spaces before it

                    cmpa      #C$CR           ; is this the end of the line
                    beq       Exit            ; branch if so as all are done

                    cmpa      #'-             ; is this an option
                    bne       itsfile         ; branch if not

                    bsr       nonspace        ; skip the option

                    cmpa      #C$CR           ; is this the end of the line
                    beq       Exit            ; branch if so as all are done

itsfile             bsr       readfile        ; copy the file
                    bcs       Error           ; branch if that failed
                    bra       do.file         ; go on to the next name

* copy a file to standard output. X points at its name. On return
* param points past the name, and carry is set with an error code in B
* if the copy failed
readfile            lda       #READ.          ; the file is only read
                    os9       I$Open          ; open the file
                    bcs       read.ex         ; branch if that failed
                    sta       <path           ; save its path
                    stx       <param          ; save where the next name starts

read.lp             lda       <path           ; get the path of the file
                    ldy       <d.size         ; read as much as the buffer holds
                    ldx       <d.ptr          ; point at the buffer
                    os9       I$Read          ; read a part of the file
                    bcs       chk.err         ; branch if there was no more or it failed

                    lda       #$01            ; write to standard output
                    os9       I$Write         ; write as much as was read
                    bcc       read.lp         ; go on to the next part if it was written
read.ex             rts                       ; return with the error

chk.err             cmpb      #E$EOF          ; was it just the end of the file
                    bne       read.ex         ; branch if not to return the error

                    lda       <path           ; get the path of the file
                    os9       I$Close         ; close the file
                    rts                       ; return to the caller

* leave the program. The byte $21 is the opcode of brn, which takes
* the clrb after it as its offset, so the error code in B is kept
Error               coma                      ; set carry to show an error
                    fcb       $21             ; skip the next instruction
Exit                clrb                      ; there was no error
                    os9       F$Exit          ; leave the program

* take the option. Only z is known, and any other one ends the program
* without a message
do.dash             leax      1,x             ; step past the dash
                    lda       ,x+             ; get the letter after it
                    cmpa      #C$CR           ; is there no letter
                    beq       Exit            ; branch if so to leave

                    anda      #$DF            ; make it upper case
                    cmpa      #'Z             ; is it the option to read the names from standard input
                    bne       Exit            ; leave if it is any other option

* copy the files named on standard input, one name to a line. A line
* that starts with an asterisk is a comment. An empty line or the end
* of the file stops it
do.z                leax      d.buff,u        ; point at the line buffer
                    ldy       #127            ; leave a byte of it unused
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; read a line
                    bcc       do.z2           ; branch if there was one
                    cmpb      #E$EOF          ; was it the end of the file
                    beq       Exit            ; branch if so as all are done
                    bra       Error           ; leave with the error

do.z2               lda       ,x              ; get the first character of the line
                    cmpa      #'*             ; is the line a comment
                    beq       do.z            ; branch if so to read the next one
                    bsr       space           ; skip the spaces before the name
                    cmpa      #C$CR           ; is the line empty
                    beq       Exit            ; branch if so as all are done

                    pshs      x               ; save the pointer to the name
                    bsr       readfile        ; copy the file to standard output
                    puls      x               ; drop the pointer
                    bcc       do.z            ; read the next line if it was copied
                    bra       Error           ; leave with the error

* skip spaces. X points at the text. On return A is the first
* character that is not a space and X points at it
space               lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       space           ; branch if so to skip it
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip a word. X points at the text. On return A is the space or the
* carriage return after the word and X points at it
nonspace            lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       nospacex        ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    bne       nonspace        ; branch if not to skip it
nospacex            leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
