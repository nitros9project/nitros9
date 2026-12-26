********************************************************************
* Save - Save module from memory to disk
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Save
                    ttl       Save module from memory to disk

* Disassembled 98/09/14 23:45:22 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       3

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
fpath               rmb       451             ; the path of the file and then the stack
size                equ       .               ; the size of the data area

name                fcs       /Save/          ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters and Y at their
* end. The first name is the file, and the names after it are the
* modules to put in it. If there is only one name it is both. The
* stack has the pointer to the parameters on top and their end below
* it
start               leay      -1,y            ; point at the carriage return that ends them
                    pshs      y,x             ; save both
                    cmpx      $02,s           ; are there no parameters
                    bcc       ExitOk          ; branch if so
                    ldd       #WRITE.*256+PEXEC.+PREAD.+EXEC.+UPDAT. ; write to the file and let all run and read it
                    os9       I$Create        ; make the file
                    bcs       Exit            ; branch if that failed
                    sta       <fpath          ; save its path
                    lda       ,x              ; get the character after its name
                    cmpa      #C$CR           ; was that the only name
                    bne       NextMod         ; branch if not
                    ldx       ,s              ; use it as the name of the module too

* write one module to the file. This also skips the spaces and commas
* before the name
NextMod             lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       NextMod         ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    beq       NextMod         ; branch if so to skip it
                    leax      -$01,x          ; point back at the start of the name
                    clra                      ; any kind of module will do
                    os9       F$Link          ; find the module in memory
                    bcs       Exit            ; branch if it is not there
                    stx       ,s              ; save where the parameters go on
                    leax      ,u              ; point at the module
                    ldy       M$Size,x        ; get its size
                    lda       <fpath          ; get the path of the file
                    os9       I$Write         ; write the module
                    pshs      b,cc            ; save the error code
                    os9       F$UnLink        ; let the module go
                    ror       ,s+             ; did the write fail
                    puls      b               ; get the error code
                    bcs       Exit            ; branch if it did
                    ldx       ,s              ; point after the name
                    cmpx      $02,s           ; was that the last one
                    bcs       NextMod         ; branch if not
                    os9       I$Close         ; close the file
                    bcs       Exit            ; branch if that failed
ExitOk              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
