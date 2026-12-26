********************************************************************
* Del - File deletion utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??  Kim Kempf
* From Tandy OS-9 Level One VR 02.00.00.
*
*   6      2003/01/13  Boisy G. Pitre
* Now option can be anywhere on command line, and all files will be
* deleted.  Also made smaller.
*
*   6      2025/05/05  Boisy G. Pitre
* Added Microware comments from Soren Roug's Microware sources.

                    nam       Del
                    ttl       File deletion utility

                    ifp1
                    use       defsfile
                    endc

DOHELP              set       0

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       6

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
amode               rmb       1               ; the access mode for the deletes
                    rmb       250             ; room for the stack
stack               rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

name                fcs       /Del/           ; module name
                    fcb       edition         ; edition number

                    ifne      DOHELP          ; help text only when it is wanted
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: Del [-x] <path> {<path>} [-x]" ; the usage line
                    fcb       C$CR            ; end of the help text
                    endc

start               lda       ,x              ; get the first character of the command line
                    cmpa      #C$CR           ; is the command line empty
                    beq       ShowHelp        ; show the help if so
                    lda       #READ.          ; delete from the data directory
                    sta       <amode          ; unless -x is given
                    pshs      x               ; save the start of the command line
                    bsr       GetOpts         ; find any -x and blank it out
                    puls      x               ; go back to the start of the command line
DeleteLoop          lda       <amode          ; get the access mode
                    os9       I$DeletX        ; delete the file and move past its name
                    bcs       Exit            ; stop at the first error
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; the end of the line
                    bne       DeleteLoop      ; delete the next file if not
ExitOk              clrb                      ; no error
Exit                os9       F$Exit          ; exit with the error code

GetOpts             ldd       ,x+             ; get a character and the one after it
                    cmpa      #C$SPAC         ; a space
                    beq       GetOpts         ; skip it
                    cmpa      #C$COMA         ; a comma
                    beq       GetOpts         ; skip it
                    cmpa      #C$CR           ; the end of the line
                    beq       Return          ; return if so
                    cmpa      #'-             ; an option
                    bne       SkipName        ; not an option so move past the file name
                    eorb      #'X             ; is the option letter x
                    andb      #$DF            ; in either case
                    bne       ShowHelp        ; show the help if not
                    lda       #EXEC.          ; delete from the execution directory
                    sta       <amode          ; use it for every file
                    ldd       #C$SPAC*256+C$SPAC ; get two spaces
                    std       -1,x            ; blank out the option so the deletes skip it

SkipName            lda       ,x+             ; get the next character of the name
                    cmpa      #C$SPAC         ; a space
                    beq       GetOpts         ; ends the name
                    cmpa      #C$COMA         ; a comma
                    beq       GetOpts         ; ends it too
CheckCR             cmpa      #C$CR           ; the end of the line
                    bne       SkipName        ; keep going if not
Return              rts                       ; return

ShowHelp            equ       *               ; where a bad command line goes
                    ifne      DOHELP          ; help text only when it is wanted
                    leax      >HelpMsg,pcr    ; point at the help text
                    ldy       #80             ; most a line can be
                    lda       #2              ; to standard error
                    os9       I$WritLn        ; print the help
                    endc
                    bra       ExitOk          ; and exit without an error

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
