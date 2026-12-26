********************************************************************
* Link - Link to a module
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4      ????/??/??
* Prehistoric.
*
*   5      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Link
                    ttl       Link to a module

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
                    rmb       250             ; room for the stack
                    rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Link/          ; the module name
                    fcb       edition         ; the edition number

* the program entry. X points at the parameters. Link to each module
* named there and never unlink it, so that it stays in memory. F$Link
* leaves X just past the name
start               clra                      ; any module type will do
                    clrb                      ; not used by the call
                    os9       F$Link          ; link to the module
                    bcs       LINK10          ; exit with the error if that failed
                    lda       ,x+             ; get the character after the name
                    cmpa      #C$COMA         ; is it a comma between names
                    beq       start           ; branch if so to do the next name
                    lda       ,-x             ; step back to that character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       start           ; branch if not to do the next name
                    clrb                      ; no error
LINK10              os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
