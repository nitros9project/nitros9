********************************************************************
* DeIniz - Denitialize a device
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*   4      2003/01/13  Boisy G. Pitre
* Tightened code, changed behavior slightly.

                    nam       DeIniz
                    ttl       Deinitialize a device

* Disassembled 98/09/10 22:56:37 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

linebsiz            equ       80              ; the longest line to read

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       4

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
rbuffer             rmb       linebsiz+1      ; the names read from standard input
stack               rmb       64              ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /DeIniz/        ; the module name
                    fcb       edition         ; the edition number

* take the device names from the parameter line, or from one line of
* standard input if there are none
start               lda       ,x              ; get the first parameter character
                    cmpa      #C$CR           ; is the parameter line empty
                    beq       ReadnDnz        ; branch if so to read the names instead

* detach every device named in the line at X. each is attached first,
* as I$Detach needs the device table entry that I$Attach returns, and
* that is why it is detached twice
DenizDev            lda       ,x+             ; get the next character of the list
                    cmpa      #C$CR           ; is this the end of the line
                    beq       ExitOk          ; branch if so as all the devices are done
                    cmpa      #C$SPAC         ; is it a space between names
                    beq       DenizDev        ; branch if so to skip it
                    cmpa      #PDELIM         ; does the name start with a slash
                    beq       DetachIt        ; branch if so as X is already past it
                    leax      -1,x            ; step back to the first character of the name
DetachIt            clra                      ; any access mode will do
                    os9       I$Attach        ; attach the device to get its table entry in U
                    bcs       Exit            ; exit with the error if that failed
                    os9       I$Detach        ; undo the attach made here
                    bcs       Exit            ; exit with the error if that failed
                    os9       I$Detach        ; then undo the one that initialized the device
                    bcs       Exit            ; exit with the error if that failed
                    bra       DenizDev        ; go on to the next name

ReadnDnz            clra                      ; read from standard input
                    leax      rbuffer,u       ; point at the read buffer
                    ldy       #linebsiz       ; the longest line to read
                    os9       I$ReadLn        ; read one line of names
                    bcc       DenizDev        ; branch if a line was read to work through it
                    cmpb      #E$EOF          ; was it the end of the file
                    bne       Exit            ; exit with the error if not
ExitOk              clrb                      ; no error
Exit                os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
