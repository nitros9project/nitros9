********************************************************************
* Unlink - Unlink memory module
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      ????/??/??
* Original Tandy/Microware version

                    nam       Unlink
                    ttl       Unlink memory module

* Disassembled 02/04/03 22:32:26 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
stack               rmb       512             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Unlink/        ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* names of the modules. Each system call moves X on to the next name
start               clra                      ; any type of module will do
                    ifgt      Level-1         ; Level 2 has a call that takes the name
                    os9       F$UnLoad        ; undo one link of the module
                    else
                    clrb                      ; and any language
                    os9       F$Link          ; find the module, which adds a link
                    bcs       exit            ; branch if it is not there
                    os9       F$UnLink        ; undo that link
                    bcs       exit            ; branch if that failed
                    os9       F$UnLink        ; and undo one more
                    endc
                    bcs       exit            ; branch if that failed
                    lda       ,x              ; get the character after the name
                    cmpa      #C$CR           ; is it the end of the line
                    bne       start           ; branch if not to do the next module
                    clrb                      ; there was no error
exit                os9       F$Exit          ; leave the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
