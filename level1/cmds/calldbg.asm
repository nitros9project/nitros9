********************************************************************
* CallDBG - Calls the debugger
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2005/04/04  Boisy G. Pitre
* Created.

                    nam       CallDBG
                    ttl       Calls the debugger

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
                    rmb       450             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /CallDBG/       ; module name
                    fcb       edition         ; edition number

start               ldb       #$01            ; put known values in the registers to look for in the debugger
                    lda       #$02            ; a different one in A
                    os9       F$Debug         ; call the debugger
* a swi here would enter the debugger as a breakpoint instead
                    lda       #$03            ; change the registers to see that stepping works
                    ldb       #$04            ; a different one in B
                    leax      start,pcr       ; the address of the program in X

exit                clrb                      ; no error
                    os9       F$Exit          ; exit

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
