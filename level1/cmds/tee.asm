********************************************************************
* Tee - Split output to multiple devices
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Tee
                    ttl       Split output to multiple devices

* Disassembled 98/09/14 23:50:52 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
unused              rmb       1               ; not used
parray              rmb       13              ; the paths of the files, as many as a process can have
pcount              rmb       1               ; the number of files
buff                rmb       256             ; the line to copy
                    rmb       450             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Tee/           ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* names of the files or devices
start               clrb                      ; count the files from zero
                    clr       pcount,u        ; there are none yet
                    cmpy      #0              ; this end of the parameters is never zero
                    lbeq      exitok          ; so this does not branch
                    leay      parray,u        ; point at the paths

* make each file of the command line. B is the number of files
parse               lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       parse           ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    beq       parse           ; branch if so to skip it
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      parsex          ; branch if so
                    leax      -1,x            ; point back at the start of the name
                    lda       #WRITE.         ; open it to write
                    ldb       #PREAD.+UPDAT.  ; the owner can read and write it and all can read it
                    os9       I$Create        ; make the file or open the device
                    bcs       exit            ; branch if that failed
                    ldb       pcount,u        ; get the number of files
                    sta       b,y             ; save the path
                    incb                      ; count the file
                    stb       pcount,u        ; save the number
                    bra       parse           ; look for the next name

parsex              stb       pcount,u        ; save the number of files

* copy standard input to standard output and to each file, one line at
* a time
CopyLoop            clra                      ; read from standard input
                    leax      buff,u          ; point at the buffer
                    ldy       #256            ; get its size
                    os9       I$ReadLn        ; read a line
                    bcc       WriteStdout     ; branch if that worked
                    cmpb      #E$EOF          ; is it the end of the file
                    beq       exitok          ; branch if so
                    coma                      ; set carry to show an error
                    bra       exit            ; leave with it

WriteStdout         inca                      ; write to standard output
                    os9       I$WritLn        ; write the line
                    tst       pcount,u        ; are there any files
                    beq       CopyLoop        ; branch if not to read the next line
                    clrb                      ; start with the first file
WriteLoop           leay      parray,u        ; point at the paths
                    lda       b,y             ; get the path of this one
                    leax      buff,u          ; point at the line
                    ldy       #256            ; write up to the carriage return
                    os9       I$WritLn        ; write the line
                    bcs       exit            ; branch if that failed
                    incb                      ; go to the next file
                    cmpb      pcount,u        ; was that the last one
                    bne       WriteLoop       ; branch if not
                    bra       CopyLoop        ; read the next line

exitok              clrb                      ; there was no error
exit                os9       F$Exit          ; leave the program and close the files

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
