********************************************************************
* MakDir - Create directory file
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
*   5      ????/??/??  Alan DeKok
* Makes multiple directories from a single pathlist.

                    nam       Makdir
                    ttl       Create directory file

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
param               rmb       2               ; the start of the pathname being worked on
mflag               rmb       1               ; zero once a directory has been made for this pathname
                    rmb       200             ; room for the stack
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /MakDir/        ; the module name
                    fcb       edition         ; the edition number

* skip the spaces at X. Returns with X at the next other character and
* that character in A
Sk.1                leax      1,x             ; step past the space
Skip                lda       ,x              ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Sk.1            ; branch if so to skip it
                    rts                       ; return with the character in A

* the program entry. X points at the parameters. The test for an empty
* line compares with a space, which Skip never returns, so it never
* succeeds. An empty line is caught later, when no directory can be
* made with an empty name
Start               bsr       Skip            ; move to the first name
                    cmpa      #C$SPAC         ; never true as the spaces have been skipped
                    bne       start2          ; always taken
                    comb                      ; report an error
                    ldb       #E$BPNam        ; a bad pathname
                    bra       Exit            ; exit with the error

* start on the next pathname. Each directory along the path is made if
* it does not exist yet, so that a/b/c can make all three
start1              bsr       Skip            ; move to the next name
start2              ldb       #$FF            ; a value that is not zero
                    stb       <mflag          ; no directory made for this pathname yet
                    stx       <param          ; save the start of the pathname
                    cmpa      #PDELIM         ; does the name start with a slash
                    bne       S.020           ; branch if not

* find the end of the next part of the pathname. A slash at the very
* start is stepped over
S.010               leax      1,x             ; step to the next character
S.020               lda       ,x              ; get the character
                    cmpa      #C$SPAC         ; is it a space
                    beq       S.030           ; branch if so as the pathname ends here
                    cmpa      #C$CR           ; is it the end of the line
                    beq       S.030           ; branch if so as the pathname ends here
                    cmpa      #PDELIM         ; is it a slash
                    bne       S.010           ; loop until the end of this part

* put a carriage return in place of the character found, so that the
* pathname ends here for now
S.030               pshs      a,x             ; save the character and its place
                    lda       #C$CR           ; a carriage return
                    sta       ,x              ; end the pathname here

* see if the directory is there already
                    ldx       <param          ; point at the start of the pathname
                    lda       #DIR.+READ.     ; open it as a directory
                    os9       I$Open          ; try to open the directory
                    bcs       S.040           ; branch if that failed to try to make it
                    os9       I$Close         ; close it again
                    bra       S.050           ; go on as it need not be made

* make the directory
S.040               ldx       <param          ; point at the start of the pathname
                    ldb       #^SHARE.        ; every attribute but the one for a file that cannot be shared
                    os9       I$MakDir        ; make the directory
                    bcs       Error           ; branch if that failed
                    clr       <mflag          ; a directory has been made for this pathname

* put the character back and go on with the next part of the pathname
S.050               puls      a,x             ; get the character and its place
                    sta       ,x              ; put it back
                    cmpa      #PDELIM         ; was it a slash
                    beq       S.010           ; branch if so to do the next part

* the pathname is complete. It is an error if all of it was there
* already
                    tst       <mflag          ; was a directory made for it
                    bne       CEF             ; branch if not

                    cmpa      #C$SPAC         ; is there more on the line
                    beq       start1          ; branch if so to do the next pathname

ClnExit             clrb                      ; no error
Exit                os9       F$Exit          ; end the program

* report the error with the pathname. The pathname is written up to
* the carriage return, which is at the end of the part that failed.
* When all of it was there already that is the end of the line, so any
* names after it are shown as well
CEF                 comb                      ; report an error
                    ldb       #E$CEF          ; the file already exists
Error               pshs      b,cc            ; save the error code and the carry

                    lda       #2              ; write to standard error
                    leax      EMsg,pcr        ; point at the message
                    ldy       #Elen           ; the length of the message
                    os9       I$Write         ; write the message

                    ldx       <param          ; point at the pathname
                    ldy       #200            ; more than any pathname needs
                    os9       I$WritLn        ; write the pathname
                    puls      b,cc            ; get the error code and the carry
                    bra       Exit            ; exit with the error

* the error message
EMsg                fcc       /makdir: error creating / ; comes before the pathname
ELen                equ       *-EMsg          ; the length of the message

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
