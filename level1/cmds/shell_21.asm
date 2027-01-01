********************************************************************
* Shell - NitrOS-9 command line interpreter
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  17      1983/01/20  Kim Kempf
* Fix RESET to properly DUP paths on errors
*
*  18      1983/02/10  Robert F. Doggett
* Clear Mem size (#K) parameter between pipes
*
*  19      1983/03/28  Robert F. Doggett
* Clean up signal processing; fix #201 error.
*
*  20      1983/03/29  Robert F. Doggett
* Fix bug generated in edition 19. (wait)
*
*  21      1985/??/??
* Original Tandy/Microware version.
*
*  21/2    2003/01/22  Boisy Pitre
* CHD no longer requires WRITE. permission.
*
*  22      2010/01/19  Boisy Pitre
* Added code to honor S$HUP signal and exit when received to support
* networking.
*
*  22      2025/05/04  Boisy G. Pitre
* Added Microware comments from original sources at https://www.roug.org/retrocomputing/os/os9.

                    nam       Shell
                    ttl       NitrOS-9 command line interpreter

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       22

                    mod       eom,name,tylg,atrv,start,size ; module header

Yes                 set       1               ; true
NO                  set       0               ; false
PIPES               set       YES             ; pipelines are supported

BUFSIZ              set       200             ; size of the input line buffer
C$MEM               set       '#              ; gives the memory size
C$COMT              set       '*              ; starts a comment
C$LF                set       $0A             ; line feed
C$SPAC              set       $20             ; space
C$COMA              set       ',              ; comma
C$DEAD              set       '-              ; comes before the number of a process that has ended
C$LPAR              set       '(              ; starts a group of commands for another shell
C$RPAR              set       ')              ; ends that group
C$CR                set       $0D             ; carriage return
C$PIPE              set       '!              ; joins two programs with a pipe
C$CURR              set       '&              ; runs a program without waiting for it
C$SEQ               set       ';              ; runs a program and waits for it
C$RINP              set       '<              ; redirects the input
C$ROUT              equ       '>              ; redirects the output

                    org       0               ; the data area

* the data area. While a standard path is redirected, its byte in the
* first three has a copy of the old path
                    rmb       1               ; the old standard input path
                    rmb       2               ; the old standard output and error paths
memsiz              rmb       1               ; the memory size given for the program in pages
modnam              rmb       2               ; the name of the program
prmsiz              rmb       2               ; the size of its parameters
prmptr              rmb       2               ; its parameters
modstk              rmb       2               ; the memory that a packed module needs itself
useful              rmb       1               ; not zero after the line had something to run
prncnt              rmb       1               ; how many parentheses are open
kbdsignl            rmb       1               ; the last signal
OPTS                equ       .               ; the bytes above are cleared for each line
immort              rmb       1               ; not zero for an immortal shell
pathmode            rmb       1               ; what rstpth does, 0 restore the path, 1 keep the new one, $FF close it
maxpth              rmb       1               ; the last path to reset
print               rmb       1               ; not zero to show no prompt
INPTEE              rmb       1               ; not zero to show each input line
errxit              rmb       1               ; not zero to exit after an error
temp                rmb       1               ; the process number for setpr
devnam              rmb       72              ; the name of the terminal of an immortal shell
modbuf              rmb       18              ; the header of the module in a file
shlbuf              rmb       400             ; the input line
stack               rmb       256             ; room for the stack
size                equ       .               ; the size of the data area

name                equ       *               ; the module name
shlnam              fcs       /Shell/         ; also used to start another shell
                    fcb       edition         ; the edition number

* the programs that run modules that are not machine code. Each entry
* has the type and language and the name of the program. A zero ends
* the table
lantbl              fcb       Prgrm+PCode     ; Pascal P-code
                    fcs       "PascalS"       ; is run by this
                    fcb       Sbrtn+CblCode   ; Cobol I-code
                    fcs       "RunC"          ; is run by this
                    fcb       Sbrtn+ICode     ; Basic09 I-code
                    fcs       "RunB"          ; is run by this
                    fcb       $00             ; the end of the table
                    fcb       $00             ; room
                    fcb       $00             ; for
                    fcb       $00             ; more
                    fcb       $00             ; entries
                    fcb       $00             ; to
                    fcb       $00             ; be
                    fcb       $00             ; added
                    fcb       $00             ; here

Intro               fcb       C$LF            ; start on a new line
                    fcc       "Shell"         ; the name of the program
                    fcb       C$CR            ; end of the line

DefPrmpt            fcb       C$LF            ; start on a new line
OS9Prmpt            fcc       "OS9:"          ; the prompt
OS9PrmL             equ       *-OS9Prmpt      ; its length without the line feed
DefPrmL             equ       *-DefPrmpt      ; its length with the line feed

                    ttl       Main Routines

* the signal routine. It only saves the signal, except that a hang up
* ends the shell
IcptRtn             stb       <kbdsignl       ; save the signal
                    cmpb      #S$HUP          ; is it a hang up
                    lbeq      exit            ; branch if so
                    rti                       ; go on with the program

* the start of the program. X points at the parameters, D is their
* size and Y points at the end of the memory. Parameters are run as
* one command line and the shell ends after it. Without them, or if
* they only set options, it reads lines from standard input
start               leas      -$05,s          ; make room for the options that a procedure file gets
                    pshs      y,x,b,a         ; save the registers
                    ldb       #SHLBUF-1       ; clear everything up to the line buffer
                    lbsr      clrmem          ; clear it
                    leax      <IcptRtn,pcr    ; point at the signal routine
                    os9       F$Icpt          ; catch signals
                    puls      x,b,a           ; get the parameters
                    std       <prmsiz         ; save their size
                    beq       shel10          ; branch if there are none
                    lbsr      shline          ; run them as a command line
                    bcs       Exit2           ; branch if that failed
                    tst       <useful         ; was there something to run
                    bne       shel90          ; branch if so to leave

shel10              lds       ,s++            ; use all of the memory for the stack

* an immortal shell comes back here when its input ends
ShowIntro           leax      <Intro,pcr      ; point at the name of the program
                    tst       <print          ; is the prompt off
                    bne       shel30          ; branch if so
                    bsr       shout           ; write the name
                    bcs       Exit            ; branch if that failed
shel20              leax      <DefPrmpt,pcr   ; point at the prompt
                    ldy       #DefPrmL        ; get its length
shel25              tst       <print          ; is the prompt off
                    bne       shel30          ; branch if so
                    bsr       WritLin2        ; write the prompt
shel30              clra                      ; read from standard input
                    leax      <shlbuf,u       ; point at the line buffer
                    ldy       #BUFSIZ         ; get its size
                    os9       I$ReadLn        ; read a line
                    bcc       shel40          ; branch if that worked
                    cmpb      #E$EOF          ; is it the end of the file
                    beq       shel80          ; branch if so
shel35              tst       <immort         ; is the shell immortal
                    bne       shel36          ; branch if so to go on
                    tst       <errxit         ; leave after an error
                    bne       Exit2           ; branch if so
shel36              os9       F$PErr          ; write the error number
                    bra       shel20          ; read the next line

shel40              cmpy      #$0001          ; is there more than a carriage return
                    bhi       shel45          ; branch if so
                    leax      >OS9Prmpt,pcr   ; point at the prompt without its line feed
                    ldy       #OS9PrmL        ; get its length
                    bra       shel25          ; ask again

shel45              tst       <INPTEE         ; show the line
                    beq       shel50          ; branch if not
                    bsr       shout           ; write it to standard error
shel50              lbsr      shline          ; run it
                    bcc       shel20          ; branch if that worked to read the next one
                    tstb                      ; is it a syntax error
                    bne       shel35          ; branch if not to report it
                    bra       shel20          ; read the next line as that was reported already

eofmsg              fcc       "eof"           ; shown at the end of the input
                    fcb       C$CR            ; end of the line

shel80              tst       <print          ; is the prompt off
                    bne       shel90          ; branch if so
                    leax      <eofmsg,pcr     ; point at the message
                    bsr       shout           ; write it
shel90              clrb                      ; there was no error
Exit2               lda       <immort         ; is the shell immortal
                    lbne      shlimm          ; branch if so to open its terminal again
Exit                os9       F$Exit          ; leave the program

* write the line at X to standard error. WritLin2 has the length in Y
shout               ldy       #80             ; write no more than this
WritLin2            lda       #2              ; write to standard error
                    os9       I$WritLn        ; write the line
                    rts                       ; return with any error

* i=device makes the shell immortal. The three standard paths go to
* the device for good, and the shell opens it again when its input
* ends
Immortal            lbsr      RedirAll        ; redirect the three paths to the device
                    lbcs      reset           ; branch if that failed
                    pshs      x               ; save the pointer to the command line
                    ldb       #SS.DevNm       ; get the name of the device
                    leax      <devnam,u       ; put it here
                    lda       #PDELIM         ; start with a slash
                    sta       ,x+             ; put it in front of the name
                    clra                      ; ask the device of standard input
                    os9       I$GetStt        ; get its name
                    puls      x               ; get the pointer to the command line back
                    lbcs      reset           ; branch if that failed
                    inc       <immort         ; the shell is immortal now
                    inc       <pathmode       ; keep the new paths
                    lbsr      reset           ; close the old ones
                    clr       <pathmode       ; go back to normal
                    rts                       ; return to shfunc

                    ttl       Tables and lists

* the commands of the shell itself. In this table and the next one an
* entry has the offset of its routine and its name. The routine gets X
* after the name and a separator, and returns with X moved on or with
* carry set and the error code in B. A zero ends the table
ParamTable          fdb       Comment-*       ; a comment
                    fcs       "*"             ; starts with this
                    fdb       Wait-*          ; wait for a program to end
                    fcs       "W"             ; is this
                    fdb       Chd-*           ; change the data directory
                    fcs       "CHD"           ; is this
                    fdb       Chx-*           ; change the execution directory
                    fcs       "CHX"           ; is this
                    fdb       Ex-*            ; run a program in place of the shell
                    fcs       "EX"            ; is this
                    fdb       Kill-*          ; end a process
                    fcs       "KILL"          ; is this
                    fdb       X-*             ; leave after an error
                    fcs       "X"             ; is this
                    fdb       NOX-*           ; do not leave after an error
                    fcs       "-X"            ; is this
                    fdb       Prompt-*        ; turn the prompt on
                    fcs       "P"             ; is this
                    fdb       NoPrompt-*      ; turn the prompt off
                    fcs       "-P"            ; is this
                    fdb       Echo-*          ; show each line
                    fcs       "T"             ; is this
                    fdb       NoEcho-*        ; do not show each line
                    fcs       "-T"            ; is this
                    fdb       SetPr-*         ; change the priority of a process
                    fcs       "SETPR"         ; is this
                    fdb       Immortal-*      ; make the shell immortal
                    fcs       "I="            ; is this
                    fdb       clrrts-*        ; skip an empty command
                    fcs       ";"             ; with only this
                    fdb       $0000           ; the end of the table

* what can come after the parameters of a program
TermTable           fdb       Pipe-*          ; send its output to the next program
                    fcs       "!"             ; is this
                    fdb       shseq-*         ; run it and wait
                    fcs       ";"             ; is this
                    fdb       Backgrnd-*      ; run it and do not wait
                    fcs       "&"             ; is this
                    fdb       Return-*        ; run it at the end of the line
                    fcb       $8D             ; a carriage return with the end bit

* what can also come before its parameters. A longer name has to be
* before a shorter one that starts the same way
PreTable            fdb       AllRedir-*      ; redirect all three paths
                    fcs       "<>>>"          ; is this
                    fdb       IERedir-*       ; redirect input and error
                    fcs       "<>>"           ; is this
                    fdb       IORedir-*       ; redirect input and output
                    fcs       "<>"            ; is this
                    fdb       OERedir-*       ; redirect output and error
                    fcs       ">>>"           ; is this
                    fdb       ErrRedir-*      ; redirect error
                    fcs       ">>"            ; is this
                    fdb       InRedir-*       ; redirect input
                    fcs       "<"             ; is this
                    fdb       OutRedir-*      ; redirect output
                    fcs       ">"             ; is this
                    fdb       StkSize-*       ; set the memory size
                    fcs       "#"             ; is this
                    fdb       $0000           ; the end of the table

* the characters that scan looks for. A byte with its top bit set ends
* each list. The second list must be in ascending order for skpsep
prnlst              fcb       C$CR            ; the end of the line
                    fcc       "()"            ; or a parenthesis
                    fcb       $ff             ; the end of the list
trmlst              fcb       $0d             ; the end of the line
                    fcc       "!#&;<>"        ; or the end of the parameters
                    fcb       $ff             ; the end of the list

* clear the bytes from offset B down to the start of the data area
clrmem              clr       b,u             ; clear a byte
                    decb                      ; count down
                    bpl       clrmem          ; branch if there are more
                    rts                       ; return to the caller

                    ttl       Line Processing routines

* run the command line at X, which ends with a carriage return. On
* return carry is set and B has the error code if something failed,
* where zero is a syntax error that was reported here. D, X and Y are
* changed
shline              ldb       #OPTS-1         ; clear the variables for the line
                    bsr       clrmem          ; clear them
shli10              clr       <memsiz         ; no memory size was given for this program
                    clr       <kbdsignl       ; no signal came yet
                    leay      >ParamTable,pcr ; point at the commands of the shell
                    lbsr      shfunc          ; do those that come first
                    bcs       shli90          ; branch if one failed
                    cmpa      #C$CR           ; is that the end of the line
                    beq       shli90          ; branch if so
                    sta       <useful         ; there is something to run
                    cmpa      #'(             ; is it a group in parentheses
                    bne       shli50          ; branch if not

* give the group to another shell as its parameters
                    leay      >shlnam,pcr     ; point at the name of the shell
                    sty       <modnam         ; run that
                    leax      $01,x           ; step past the parenthesis
                    stx       <prmptr         ; the group is its parameters
shli20              inc       <prncnt         ; one more is open
shli30              leay      <prnlst,pcr     ; look for parentheses
                    bsr       scan            ; find the next one
                    cmpa      #'(             ; is it another open one
                    beq       shli20          ; branch if so
                    cmpa      #')             ; is it a closing one
                    bne       shli70          ; branch if not as the line has ended too early
                    dec       <prncnt         ; one less is open
                    bne       shli30          ; branch if there are more
                    lda       #C$CR           ; end the group
                    sta       -$01,x          ; over the closing parenthesis
                    bra       shli60          ; go on after it

shli50              bsr       shopts          ; get the name of the program and what comes before its parameters
                    bcs       shli90          ; branch if that failed
shli60              leay      <trmlst,pcr     ; look for the end of the parameters
                    bsr       scan            ; find it
                    tfr       x,d             ; get the pointer after it
                    subd      <prmptr         ; take the start away
                    std       <prmsiz         ; save the size with the character that ends them
                    leax      -$01,x          ; point back at that character
                    leay      >TermTable,pcr  ; point at what can come after the parameters
                    bsr       shfunc          ; do that, which starts the program
                    bcs       shli90          ; branch if that failed
                    ldy       <modnam         ; was a program started
shli70              lbne      shlstx          ; branch if not as that is a syntax error
                    cmpa      #C$CR           ; is that the end of the line
                    bne       shli10          ; branch if not to do the next command
shli90              lbra      reset           ; restore the paths and return

* get the name of the program at X and do the redirections and the
* memory size before its parameters. This sets modnam and prmptr. On
* return A has the next character and X points at it, or carry is set
* and B has the error code. Y is changed
shopts              stx       <modnam         ; save where the name starts
                    bsr       prsnam          ; find the end of the first part of the path
                    bcs       shop90          ; branch if it is not a name
shop10              bsr       prsnam          ; find the end of the next part
                    bcc       shop10          ; branch if there was one
                    leay      >PreTable,pcr   ; point at what can come before the parameters
                    bsr       shfunc          ; do that
                    stx       <prmptr         ; the parameters start here
shop90              rts                       ; return to the caller

* find the end of the part of a path at X, like F$PrsNam, but take one
* or two dots as well. On return X points after it, or carry is set
* and B has the error code
prsnam              os9       F$PrsNam        ; is it a normal name
                    bcc       prsn10          ; branch if so
                    lda       ,x+             ; get the character
                    cmpa      #C$PERD         ; is it a dot
                    bne       prsn20          ; branch if not
                    cmpa      ,x+             ; is it followed by another one
                    beq       prsn15          ; branch if so
                    leay      -$01,x          ; point back after the first dot
prsn10              leax      ,y              ; move past the name
prsn15              clra                      ; clear carry
                    rts                       ; return to the caller

prsn20              comb                      ; set carry to show an error
                    leax      -$01,x          ; point back at the character
                    ldb       #E$BPNam        ; this is not a name
                    rts                       ; return to the caller

* do the functions of the table at Y for as long as the command line
* at X has them. On return A has the next character and X points at
* it, or carry is set and B has the error code
shfunc              bsr       skpsep          ; skip a separator
                    pshs      y               ; save the table
                    bsr       shsrch          ; is one of them next
                    bcs       shfu20          ; branch if not
                    ldd       ,y              ; get the offset of its routine
                    jsr       d,y             ; call it
                    puls      y               ; get the table back
                    bcc       shfunc          ; branch if that worked to look for more
                    rts                       ; return with the error

shfu20              clra                      ; clear carry
                    lda       ,x              ; get the next character
                    puls      pc,y            ; restore the register and return

* find the next character of the command line at X that is in the list
* at Y. Text in double quotes is skipped. The list must have the
* carriage return, as nothing else ends the search. On return A has
* the character and X points after it
scan10              puls      y               ; get the list back

scan                pshs      y               ; save it
                    lda       ,x+             ; get a character
scan20              tst       ,y              ; is this the end of the list
                    bmi       scan10          ; branch if so to try the next character
                    cmpa      #'"             ; does it start a text in quotes
                    bne       TestChar        ; branch if not
SkipQuote           lda       ,x+             ; get a character
                    cmpa      #'"             ; is it the other quote
                    bne       SkipQuote       ; branch if not
                    lda       ,x+             ; get the character after it
TestChar            cmpa      ,y+             ; is it this one from the list
                    bne       scan20          ; branch if not
                    puls      pc,y            ; restore the register and return

* skip a separator at X. That is a comma or space with all spaces
* after it, or one of the characters that end the parameters, which is
* not skipped. On return A has it, with a space for a comma, or carry
* is set if there is none
skpsep              pshs      x               ; save the pointer
                    lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       skps20          ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       skps20          ; branch if so
                    leax      >trmlst,pcr     ; point at the characters that end the parameters
skps10              cmpa      ,x+             ; is it this one
                    bhi       skps10          ; branch if it is still higher
                    puls      pc,x            ; restore the pointer and return with carry set if it was not found

skps20              leas      2,s             ; drop the old pointer
                    lda       #C$SPAC         ; get a space
skps30              cmpa      ,x+             ; is this one
                    beq       skps30          ; branch if so to skip it
                    leax      -$01,x          ; point back at the character after them
clrrts              andcc     #^Carry         ; clear carry
                    rts                       ; return to the caller

* look for the start of the command line at X in the table at Y, in
* either case. A name that ends with a letter must have a separator
* after it. On return X points after it and Y at the entry, or carry
* is set and both are as before. D is changed
shsrch              pshs      y,x             ; save both pointers
                    leay      $02,y           ; step past the offset
shsr10              ldx       ,s              ; start at the command line again
shsr20              lda       ,x+             ; get a character
                    cmpa      #'a             ; is it a lower case letter
                    bcs       shsr30          ; branch if not
                    suba      #'a-'A          ; make it upper case
shsr30              eora      ,y+             ; compare it with the name
                    lsla                      ; leave out the bit that ends the name
                    bne       shsr40          ; branch if they differ
                    bcc       shsr20          ; branch if there is more of the name
                    lda       -$01,y          ; get the last character of the name
                    cmpa      #'A+$80         ; is it a letter
                    bcs       shsr35          ; branch if not as it needs no separator
                    bsr       skpsep          ; skip the separator
                    bcs       shsr40          ; branch if there is none
shsr35              clra                      ; clear carry
                    puls      pc,y,b,a        ; drop the old pointer and return with the entry

shsr40              leay      -$01,y          ; point back at the character that differs
shsr45              lda       ,y+             ; get a character of the name
                    bpl       shsr45          ; branch if it is not the last one
                    sty       $02,s           ; save where the next entry starts
                    ldd       ,y++            ; is there one
                    bne       shsr10          ; branch if so
                    comb                      ; set carry to show that there is none
                    puls      pc,y,x          ; restore the registers and return

                    ttl       Parameters

* ex runs a program in place of the shell. The shell stops if that
* fails
Ex                  lbsr      shopts          ; get the name of the program and what comes before its parameters
                    clra                      ; start with standard input
                    bsr       clspth          ; close its old path if it was redirected
                    bsr       clsp00          ; the same for standard output
                    bsr       clsp00          ; and for standard error
                    bsr       Comment         ; find the end of the line
                    leax      $01,x           ; step past it
                    tfr       x,d             ; get the pointer
                    subd      <prmptr         ; take the start of the parameters away
                    std       <prmsiz         ; save their size

* the kernel does F$Chain on this stack, and to load the module from a
* disk it needs more room than there is between the line buffer and
* the end of the first page. Move the name and the parameters up to
* the end of the line buffer, out of the way
                    leay      stack,u         ; point at the end of the line buffer
shex10              lda       ,-x             ; get the last character
                    sta       ,-y             ; move it up
                    cmpx      <modnam         ; was that the start of the name
                    bhi       shex10          ; branch if not
                    tfr       y,d             ; get the new start of the name
                    subd      <modnam         ; get how far it has moved
                    addd      <prmptr         ; move the pointer to the parameters
                    std       <prmptr         ; by the same
                    sty       <modnam         ; save the new start of the name
                    leas      $FF,u           ; put the stack at the end of the first page
                    lbsr      setprm          ; set up the registers
                    os9       F$Chain         ; run the program in place of this one
                    lbra      Exit2           ; leave as that failed

* close the old path of the next standard path or of the one in A, if
* it was redirected
clsp00              inca                      ; go to the next path
clspth              pshs      a               ; save it as rstpth does
                    bra       rstp10          ; close the old path

* chx changes the execution directory
Chx                 lda       #DIR.+EXEC.     ; open it as a directory of programs
                    bra       schd10          ; change it

* chd changes the data directory. It does not ask for write
* permission, as some devices can only be read
Chd                 lda       #DIR.+READ.     ; open it as a directory to read
schd10              os9       I$ChgDir        ; change the directory
                    rts                       ; return with any error

* p and -p turn the prompt on and off
Prompt              clra                      ; show the prompt
                    bra       shnp10          ; save that

NoPrompt            lda       #1              ; show no prompt
shnp10              sta       <print          ; save that
                    rts                       ; return with carry clear

* t and -t turn the echo of each line on and off
Echo                lda       #1              ; show each line
                    bra       shnt10          ; save that

NoEcho              clra                      ; do not show them
shnt10              sta       <INPTEE         ; save that
                    rts                       ; return with carry clear

* x and -x turn the exit after an error on and off
X                   lda       #1              ; leave after an error
                    bra       shxr10          ; save that

NOX                 clra                      ; go on after an error
shxr10              sta       <errxit         ; save that
                    rts                       ; return with carry clear

* skip a comment, which goes to the end of the line
Comment             lda       #C$CR           ; look for the end of the line
shcom1              cmpa      ,x+             ; is this it
                    bne       shcom1          ; branch if not
                    cmpa      ,-x             ; point back at it and clear carry
                    rts                       ; return to the caller

* reset only standard input and output
ResetInOut          pshs      b,a,cc          ; save the registers
                    lda       #1              ; stop after standard output
                    bra       rese10          ; reset them

* take back the redirection of the standard paths. All registers and
* carry are kept
reset               pshs      b,a,cc          ; save the registers
                    lda       #2              ; stop after standard error
rese10              sta       <maxpth         ; save the last path
                    clra                      ; start with standard input
rese20              bsr       rstpth          ; reset it
                    inca                      ; go to the next one
                    cmpa      <maxpth         ; was that the last one
                    bls       rese20          ; branch if not
                    ror       ,s+             ; get carry back from the saved register
                    puls      pc,b,a          ; restore the registers and return

* reset the standard path in A. What that means depends on pathmode.
* Only B and the condition codes are changed
rstpth              pshs      a               ; save the path
                    tst       <pathmode       ; what is to be done
                    bmi       ClosePath       ; branch if the path itself is to be closed
                    bne       rstp10          ; branch if only the old one is to be closed
                    tst       a,u             ; was it redirected
                    beq       rstp90          ; branch if not
                    os9       I$Close         ; close the new path
                    lda       a,u             ; get the old path
                    os9       I$Dup           ; make a copy, which gets the number that is free now
rstp10              ldb       ,s              ; get the number of the path
                    lda       b,u             ; get the old path
                    beq       rstp90          ; branch if it was not redirected
                    clr       b,u             ; it is not redirected any more
ClosePath           os9       I$Close         ; close it
rstp90              puls      pc,a            ; restore the register and return

stxmsg              fcc       "WHAT?"         ; shown for a syntax error
                    fcb       C$CR            ; end of the line

* report a syntax error. On return carry is set and B is zero
shlstx              bsr       reset           ; restore the paths
                    leax      <stxmsg,pcr     ; point at the message
                    lbsr      shout           ; write it
                    clrb                      ; there is no error to report
                    coma                      ; set carry to show an error
                    rts                       ; return to the caller

* an immortal shell opens its terminal again and starts anew
shlimm              inc       <pathmode       ; keep the new paths
                    bsr       reset           ; close the old ones
                    lda       #$FF            ; now close
                    sta       <pathmode       ; the paths themselves
                    bsr       ResetInOut      ; close standard input and output
                    leax      <devnam,u       ; point at the name of the terminal
                    bsr       RedirInOut      ; open it for both
                    lbcs      Exit            ; branch if that failed
                    lda       #2              ; do standard error
                    bsr       rstpth          ; close it
                    lbsr      ErrToOut        ; make it a copy of standard output
                    clr       <pathmode       ; go back to normal
                    lbra      ShowIntro       ; start with the name of the program

                    ttl       Options

* the redirections. Each one puts a carriage return over its first
* character, as that ends the parameters of the program. X points at
* the name of the file. On return X points after it, or carry is set
* and B has the error code
InRedir             ldd       #READ.          ; standard input and read
                    bra       shrdr           ; redirect it

* redirect standard error
ErrRedir            ldd       #2*256+C$CR     ; standard error and the end of the parameters
                    stb       -$02,x          ; put that over the first character
                    bra       shrd01          ; go on with the mode

* redirect standard output
OutRedir            lda       #1              ; standard output
shrd01              ldb       #WRITE.         ; write to it
                    bra       shrdr           ; redirect it

* redirect the standard path in A to the file at X with the mode in B.
* If the top bit of B is set, it has the number of a path to copy, and
* there is no name. The old path is kept until rstpth. A path can be
* redirected only once. shrdr0 does not put a carriage return before
* the name
shrdr0              tst       a,u             ; was it redirected already
                    bne       shlstx          ; branch if so as that is a syntax error
                    pshs      b,a             ; save the path and the mode
                    tst       <pathmode       ; was the path closed already
                    bmi       OpenNew         ; branch if so
                    bra       shrdr1          ; keep the old path

shrdr               tst       a,u             ; was it redirected already
                    bne       shlstx          ; branch if so as that is a syntax error
                    pshs      b,a             ; save the path and the mode
                    ldb       #C$CR           ; end the parameters
                    stb       -$01,x          ; over the character before the name
shrdr1              os9       I$Dup           ; copy the old path
                    bcs       shrd90          ; branch if that failed
                    ldb       ,s              ; get the path
                    sta       b,u             ; save the copy
                    lda       ,s              ; get the path again
                    os9       I$Close         ; close it so that the next one gets its number
OpenNew             lda       1,s             ; get the mode
                    bmi       DupPath         ; branch if a path is to be copied
                    ldb       ,s              ; get the path
                    bsr       spcnam          ; is it one of the names for a standard path
                    tsta                      ; is there a path to copy now
                    bpl       OpenName        ; branch if not
DupPath             anda      #$0F            ; take the number of the path
                    os9       I$Dup           ; copy it
                    bra       shrd20          ; return

OpenName            bita      #WRITE.         ; is the file to be written
                    bne       shrd10          ; branch if so
                    os9       I$Open          ; open the file
                    bra       shrd20          ; return

shrd10              ldb       #PREAD.+READ.+WRITE. ; the owner can read and write it and all can read it
                    os9       I$Create        ; make the file
shrd20              stb       1,s             ; return the error code in B
shrd90              puls      pc,b,a          ; restore the registers and return

* open the file at X for both reading and writing as standard input,
* or as the path in A
UpdateIn            clra                      ; standard input
UpdatePath          ldb       #UPDAT.         ; read and write
                    bra       shrdr0          ; redirect it

* redirect all three paths
AllRedir            lda       #C$CR           ; end the parameters
                    sta       -$04,x          ; over the first character
RedirAll            bsr       RedirInOut      ; redirect input and output
                    bcc       ErrToOut        ; branch if that worked to do standard error
RedirRet            rts                       ; return to the caller

* redirect input and output
IORedir             lda       #C$CR           ; end the parameters
                    sta       -$02,x          ; over the first character
RedirInOut          bsr       UpdateIn        ; open it as standard input
                    bcs       RedirRet        ; branch if that failed
                    ldd       #1*256+$80      ; make standard output a copy of standard input
                    bra       shrdr0          ; redirect it

* redirect input and error
IERedir             lda       #C$CR           ; end the parameters
                    sta       -$03,x          ; over the first character
                    bsr       UpdateIn        ; open it as standard input
                    bcs       RedirRet        ; branch if that failed
                    ldd       #2*256+$80      ; make standard error a copy of standard input
                    bra       shrdr0          ; redirect it

* redirect output and error
OERedir             lda       #C$CR           ; end the parameters
                    sta       -$03,x          ; over the first character
                    lda       #1              ; standard output
                    bsr       UpdatePath      ; open it
                    bcs       RedirRet        ; branch if that failed

ErrToOut            ldd       #2*256+$81      ; make standard error a copy of standard output
                    bra       shrdr0          ; redirect it

* see if the name at X is /0, /1 or /2, which stand for the standard
* paths. A is the mode and B is the path that is being redirected. If
* it is one of them, A becomes the path to copy with its top bit set
* and X points after the name. Otherwise the registers are kept
spcnam              pshs      x,b,a           ; save the registers
                    ldd       ,x++            ; get the first two characters
                    cmpd      #'/*256+'0      ; are they below the first name
                    bcs       spcex           ; branch if so
                    cmpd      #'/*256+'2      ; are they above the last name
                    bhi       spcex           ; branch if so
                    pshs      x,b,a           ; save the registers
                    lbsr      skpsep          ; is there a separator after them
                    puls      x,b,a           ; restore the registers
                    bcs       spcex           ; branch if not
                    andb      #$03            ; make a number of the digit
                    cmpb      $01,s           ; is it the path that is being redirected
                    bne       UsePath         ; branch if not
                    ldb       $01,s           ; that one is closed now
                    ldb       b,u             ; so take its old path
UsePath             orb       #$80            ; show that it is a path
                    stb       ,s              ; return it in A
                    puls      b,a             ; get it and the path
                    leas      2,s             ; drop the old pointer
                    rts                       ; return to the caller

spcex               puls      pc,x,b,a        ; restore the registers and return

* a number sign gives the memory for the program in pages, or in units
* of 1024 bytes with a K after the number
StkSize             ldb       #C$CR           ; end the parameters
                    stb       -$01,x          ; over the number sign
                    ldb       <memsiz         ; was a size given already
                    lbne      shlstx          ; branch if so as that is a syntax error
                    lbsr      ASC2Int         ; get the number
                    eora      #'K             ; is the next character
                    anda      #$FF-$20        ; a K in either case
                    bne       shcm20          ; branch if not
                    leax      1,x             ; step past it
                    lda       #4              ; each has four pages
                    mul                       ; make pages of it
                    tsta                      ; is it more than 255 pages
                    lbne      shlstx          ; branch if so as that is a syntax error
shcm20              stb       <memsiz         ; save the size
                    lbra      skpsep          ; a separator must come after it

* run the program at the end of the line and wait for it
Return              leax      -$01,x          ; point back at the end of the line
                    lbsr      shfork          ; start the program
                    bra       shsq05          ; wait for it

* run the program before a semicolon and wait for it
shseq               lbsr      shfk00          ; start the program
shsq05              bcs       shsq90          ; branch if that failed
                    lbsr      reset           ; restore the paths
                    bsr       shwt10          ; wait for the program
shsq10              bcs       shsq90          ; branch if that failed
                    lbsr      skpsep          ; skip a separator
                    cmpa      #C$CR           ; is that the end of the line
                    bne       shsq80          ; branch if not
                    leas      $04,s           ; drop two addresses to return to the caller of shfunc

shsq80              clrb                      ; there was no error
shsq90              lbra      reset           ; restore the paths and return

* run the program before an ampersand and do not wait for it
Backgrnd            bsr       shfk00          ; start the program
                    bcs       shsq90          ; branch if that failed
                    bsr       shsq90          ; restore the paths
                    ldb       #'&             ; show an ampersand
                    lbsr      shpnum          ; and the number of the process
                    bra       shsq10          ; go on with the line

* w waits for any program to end. shwt10 waits for the process in A,
* or for any if that is zero. If another one ends with an error in
* that time, its number is shown and its error is returned
Wait                clra                      ; wait for any of them
shwt10              pshs      a               ; save the process number
shwt20              os9       F$Wait          ; wait for one to end
                    tst       <kbdsignl       ; did the shell get a signal
                    beq       shwt25          ; branch if not
                    ldb       <kbdsignl       ; get the signal
                    cmpb      #S$Abort        ; is it the break key
                    bne       shwt40          ; branch if not to return it as an error
                    lda       ,s              ; get the process that this waits for
                    beq       shwt40          ; branch if there is none
                    os9       F$Send          ; send it the same signal
                    clr       ,s              ; wait for any of them now
                    bra       shwt20          ; wait again

shwt25              bcs       shwt90          ; branch if there are no programs to wait for
                    cmpa      ,s              ; is it the one that this waits for
                    beq       shwt40          ; branch if so
                    tst       ,s              ; is this waiting for any
                    beq       shwt30          ; branch if so
                    tstb                      ; did the other one end with an error
                    beq       shwt20          ; branch if not to wait again
shwt30              pshs      b               ; save the error code
                    bsr       shsq90          ; restore the paths
                    ldb       #'-             ; show a minus sign
                    lbsr      shpnum          ; and the number of the process
                    puls      b               ; get the error code back
shwt40              tstb                      ; is there an error
                    beq       shwt90          ; branch if not
                    coma                      ; set carry to show an error
shwt90              puls      pc,a            ; restore the register and return

* load the registers for F$Fork and F$Chain
setprm              lda       #Prgrm+Objct    ; run machine code
                    ldb       <memsiz         ; get the memory size
                    ldx       <modnam         ; get the name of the program
                    ldy       <prmsiz         ; get the size of its parameters
                    ldu       <prmptr         ; get its parameters
                    rts                       ; return to the caller

* the program is not in memory. Read the header of its file in the
* execution directory to see what type it is
fork.b              lda       #EXEC.          ; look for a program
                    os9       I$Open          ; open the file
                    bcs       shfork20        ; branch if that failed to try a procedure file
                    leax      <modbuf,u       ; point at the space for the header
                    ldy       #M$Mem+2        ; read up to the memory size
                    os9       I$Read          ; read it
                    pshs      b,cc            ; save the result
                    os9       I$Close         ; close the file
                    puls      b,cc            ; get the result back
                    lbcs      shfker          ; branch if the read failed
                    lda       M$Type,X        ; get the type and language
                    ldy       M$Mem,X         ; get the memory that it needs
                    bra       shfork.c        ; go on with these

* start the program in modnam. shfk00 first ends the parameters over
* the character before X. On return A has the process number and
* modnam is zero, or carry is set and B has the error code
shfk00              lda       #C$CR           ; end the parameters
                    sta       -$01,x          ; over the character that came after them

shfork              pshs      u,y,x           ; save the registers
                    clra                      ; any type of module will do
                    ldx       <modnam         ; get the name of the program
                    ifgt      Level-1         ; use the calls that do not map the module
                    os9       F$NMLink        ; is it in memory
                    else
                    pshs      u               ; save the data pointer
                    os9       F$Link          ; is it in memory
                    puls      u               ; get the data pointer back
                    endc
                    bcs       fork.b          ; branch if not to look for a file
                    ldx       <modnam         ; get the name again
                    ifgt      Level-1         ; let the module go again
                    os9       F$UnLoad        ; by its name
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link once more to get its address
                    os9       F$UnLink        ; undo that
                    os9       F$UnLink        ; and undo the first link
                    puls      a,b,x,y,u       ; restore the registers
                    endc
shfork.c            cmpa      #Prgrm+Objct    ; is it machine code
                    beq       shfork30        ; branch if so
                    sty       <modstk         ; save the memory that it needs

* find the program that runs a module of this type
                    leax      >lantbl,pcr     ; point at the table
shfork07            tst       ,x              ; is that the end of it
                    ifgt      Level-1         ; the branch is short enough here
                    beq       shfork90        ; branch if so
                    else
                    lbeq      shfork90        ; branch if so
                    endc
                    cmpa      ,x+             ; is it for this type
                    beq       shfork10        ; branch if so
shfork08            tst       ,x+             ; skip its name
                    bpl       shfork08        ; branch if there is more of it
                    bra       shfork07        ; try the next entry

* run that program, and give it the name of the module in front of the
* parameters
shfork10            ldd       <prmptr         ; get the start of the parameters
                    subd      <modnam         ; take the start of the name away
                    addd      <prmsiz         ; add the size of the parameters
                    std       <prmsiz         ; save the new size
                    ldd       <modnam         ; get the start of the name
                    std       <prmptr         ; the parameters start there now
                    bra       shfork25        ; run the program

* there is no such program. Try it as a procedure file, which a new
* shell reads as its standard input, with the options -p and x in
* front of the parameters
shfork20            ldx       <prmsiz         ; get the size of the parameters
                    leax      $05,x           ; add the size of the options
                    stx       <prmsiz         ; save it
                    ldx       <modnam         ; get the name of the file
                    ldu       $04,s           ; get the data pointer
                    lbsr      InRedir         ; make it standard input
                    bcs       shfker          ; branch if that failed
                    ldu       <prmptr         ; get the start of the parameters
                    ldd       #'X*256+C$SPAC  ; leave after an error
                    std       ,--u            ; put that in front of them
                    ldd       #'P*256+C$SPAC  ; turn the prompt off
                    std       ,--u            ; put that in front of it
                    ldb       #'-             ; with its
                    stb       ,-u             ; minus sign
                    stu       <prmptr         ; save the new start of the parameters
                    leax      >shlnam,pcr     ; run another shell

* load the program and start it
shfork25            stx       <modnam         ; save the name of the program to run
shfork30            ldx       <modnam         ; get it
                    lda       #Prgrm+Objct    ; it must be machine code
                    ifgt      Level-1         ; use the call that does not map the module
                    os9       F$NMLink        ; is it in memory
                    else
                    pshs      u               ; save the data pointer
                    os9       F$Link          ; is it in memory
                    tfr       u,y             ; point at the module
                    puls      u               ; get the data pointer back
                    endc
                    bcc       shfork35        ; branch if so
                    ifgt      Level-1         ; use the call that does not map the module
                    os9       F$NMLoad        ; load it
                    else
                    pshs      u               ; save the data pointer
                    os9       F$Load          ; load it
                    tfr       u,y             ; point at the module
                    puls      u               ; get the data pointer back
                    endc
                    bcs       shfker          ; branch if that failed
shfork35
                    ifeq      Level-1         ; the call returned the module here
                    ldy       M$Mem,y         ; get the memory that it needs
                    endc
                    tst       <memsiz         ; was a memory size given
                    bne       shfork37        ; branch if so
                    tfr       y,d             ; take what the program needs
                    addd      <modstk         ; add what the packed module needs
                    addd      #$00FF          ; round it up to whole pages
                    sta       <memsiz         ; save the pages
shfork37            lbsr      setprm          ; set up the registers
                    os9       F$Fork          ; start the program
                    pshs      b,a,cc          ; save the result
                    bcs       shfork40        ; branch if that failed
                    ldx       #$0001          ; give up the rest of this time slice
                    os9       F$Sleep         ; so that the program can start
shfork40            lda       #Prgrm+Objct    ; let the module go
                    ldx       <modnam         ; get its name
                    clr       <modnam         ; show that a program
                    clr       <modnam+1       ; was started
                    ifgt      Level-1         ; the program has its own link to it
                    os9       F$UnLoad        ; let it go
                    else
                    os9       F$Link          ; link once more to get its address
                    os9       F$UnLink        ; undo that
                    os9       F$UnLink        ; and undo the first link
                    endc
                    puls      pc,u,y,x,b,a,cc ; restore the registers and return with the result

shfork90            ldb       #E$NEMod        ; no program can run this module
shfker              coma                      ; set carry to show an error
                    puls      pc,u,y,x        ; restore the registers and return

* an exclamation mark sends the output of the program to the next one
* through a pipe
PipeName            fcc       "/pipe"         ; the name of the device
                    fcb       C$CR            ; end of the name

Pipe                pshs      x               ; save the pointer to the command line
                    leax      <PipeName,pcr   ; point at the name of the device
                    ldd       #1*256+UPDAT.   ; standard output and both reading and writing
                    lbsr      shrdr0          ; redirect it
                    puls      x               ; get the pointer to the command line back
                    bcs       shki90          ; branch if that failed
                    lbsr      shfk00          ; start the program
                    bcs       shki90          ; branch if that failed
                    lda       ,u              ; is standard input redirected
                    bne       shpipe10        ; branch if so
                    os9       I$Dup           ; copy standard input
                    bcs       shki90          ; branch if that failed
                    sta       ,u              ; save the copy as the old path
shpipe10            clra                      ; standard input
                    os9       I$Close         ; close it
                    lda       #1              ; make it a copy
                    os9       I$Dup           ; of the pipe
                    lda       #1              ; standard output
                    lbra      rstpth          ; restore that and return

* write the character in B and the number in A with three digits to
* standard error. The hundreds are counted up until the number is
* below zero, and the tens down from there until it is not. The
* registers are kept
shpnum              pshs      y,x,b,a         ; save the registers
                    pshs      y,x,b           ; put the character on the stack with room for four more
                    leax      $01,s           ; point after the character
                    ldb       #'0-1           ; start one below zero
shpn10              incb                      ; count a hundred
                    suba      #100            ; take it away
                    bcc       shpn10          ; branch if there may be another
                    stb       ,x+             ; save the hundreds
                    ldb       #'9+1           ; start with ten
shpn20              decb                      ; count a ten down
                    adda      #10             ; give it back
                    bcc       shpn20          ; branch if the number is still below zero
                    stb       ,x+             ; save the tens
                    adda      #'0             ; make a digit of the ones
                    ldb       #C$CR           ; end the line
                    std       ,x              ; save both
                    leax      ,s              ; point at the text
                    lbsr      shout           ; write it
                    leas      $05,s           ; drop it
                    puls      pc,y,x,b,a      ; restore the registers and return

* kill ends the process with the number at X. The first two are safe
* from this
Kill                bsr       ASC2Int         ; get the number
                    cmpb      #2              ; is it one of the first two processes
                    bls       NumberErr       ; branch if so as that is a syntax error
                    tfr       b,a             ; take the process number
                    ldb       #S$Kill         ; send the signal that cannot be caught
                    os9       F$Send          ; send it
shki90              rts                       ; return with any error

* get the number from 1 to 255 at X in B. On return A has the
* character after it and X points at it. If there is no such number,
* this drops its return address and reports a syntax error to the
* caller
ASC2Int             clrb                      ; start with zero
shgn10              lda       ,x+             ; get a character
                    suba      #'0             ; make a number of it
                    cmpa      #9              ; is it a digit
                    bhi       shgn20          ; branch if not
                    pshs      a               ; save the digit
                    lda       #10             ; multiply the number
                    mul                       ; by ten
                    addb      ,s+             ; add the digit
                    bcc       shgn10          ; branch if that is below 256
shgn20              lda       ,-x             ; get the character again and keep carry
                    bcs       shgn90          ; branch if the number was too high
                    tstb                      ; is it zero
                    bne       shki90          ; branch if not to return
shgn90              leas      2,s             ; drop the return address
NumberErr           lbra      shlstx          ; report a syntax error

* setpr changes the priority of a process. The numbers at X are the
* process and the priority
SetPr               bsr       ASC2Int         ; get the process number
                    stb       <temp           ; save it
                    lbsr      skpsep          ; skip the separator
                    bsr       ASC2Int         ; get the priority
                    lda       <temp           ; get the process number
                    os9       F$SPrior        ; set its priority
                    rts                       ; return with any error

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
