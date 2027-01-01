********************************************************************
* Load - Load a module
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4      ????/??/??
* Prehistoric.
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Load
                    ttl       Load a module

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       4

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
                    rmb       250             ; room for the stack
                    rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Load/          ; the module name
                    fcb       edition         ; the edition number

* the program entry. X points at the parameters. Load the modules in
* each file named there. F$Load looks in the execution directory, and
* leaves X at the next name or at the end of the line
start               os9       F$Load          ; load the modules in the file
                    bcs       Exit            ; exit with the error if that failed
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       start           ; branch if not to load the next file
                    clrb                      ; no error
Exit                os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
