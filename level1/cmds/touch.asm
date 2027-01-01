********************************************************************
* Touch - Changes last modification date/time
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      2003/01/11  Boisy G. Pitre
* Rewrote touch from scratch, made almost 90% smaller than C version
* found in the OS-9 Development System.

                    nam       Touch
                    ttl       Changes last modification date/time

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Here are some tweakable options
DOHELP              set       0               ; 1 to include the help text
STACKSZ             set       128             ; the size of the stack
PARMSZ              set       256             ; room for the parameters
ZOPTSIZ             set       64              ; the longest name for the option -z

* Module header definitions
tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
parmptr             rmb       2               ; the parameters
bufptr              rmb       2               ; the start of the big buffer
bufsiz              rmb       2               ; its size
nocreate            rmb       1               ; not zero to make no new files
quiterr             rmb       1               ; not zero to go on after an error
filemode            rmb       1               ; the mode to open a file, which is zero or for the execution directory
filecnt             rmb       1               ; not zero if there is a name on the command line
zoptflg             rmb       1               ; not zero if the option -z was given
zpath               rmb       1               ; the path of the list of names, where zero is standard input
cleartop            equ       .               ; everything above is cleared at the start
zopt                rmb       ZOPTSIZ         ; the name of the list

* the buffer must come just before the stack, as its size is what is
* left. Its size is never used
                    ifgt      Level-1         ; Level 2 has more memory
bigbuff             rmb       8*1024          ; the big buffer
                    else
bigbuff             rmb       512             ; the big buffer
                    endc
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Touch/         ; the module name
                    fcb       edition         ; the edition number

* the messages
                    ifne      DOHELP          ; only with the help text
HlpMsg              fcb       C$LF            ; start on a new line
                    fcc       /Use: Touch [<opts>] <path> [<path>] [<opts>]/ ; how to use the program
                    fcb       C$LF            ; end of the line
                    fcc       /  -c = don't create files/ ; the option for no new files
                    fcb       C$LF            ; end of the line
                    fcc       /  -q = don't quit on error/ ; the option to go on after an error
                    fcb       C$LF            ; end of the line
                    fcc       /  -x = search execution directory/ ; the option for the execution directory
                    fcb       C$LF            ; end of the line
                    fcc       /  -z = get files from standard input/ ; the option for a list from standard input
                    fcb       C$LF            ; end of the line
                    fcc       /  -z=<file> get files from <file>/ ; the option for a list from a file
                    fcb       C$LF            ; end of the line
CR                  fcb       C$CR            ; end of the text
HlpMsgL             equ       *-HlpMsg        ; its length
                    endc
UnkOpt              fcc       /unknown option: / ; shown before an option that is wrong
UnkOptL             equ       *-UnkOpt        ; its length
CantTch             fcc       /can't touch "/ ; shown before the name of a file that failed
CantTchL            equ       *-CantTch       ; its length
EndCant             fcc       /" - /          ; shown between that name and the error
EndCantL            equ       *-EndCant       ; its length

* the start of the program. X points at the parameters and the stack
* is just below them. D is their size and Y points at their end. First
* clear the variables
start               pshs      u,x             ; save the start of the data area and the parameters
                    leax      <cleartop,u     ; point after the variables
                    ifne      H6309           ; this CPU can clear them in one go
                    subr      u,x             ; get their size
                    tfr       x,w             ; it is the count
                    clr       ,-s             ; put a zero on the stack
                    tfm       s,u+            ; copy it over the variables
                    leas      1,s             ; drop it
                    else
                    pshs      x               ; save the end
clrnxt              clr       ,u+             ; clear a byte
                    cmpu      ,s              ; was that the last one
                    bne       clrnxt          ; branch if not
                    leas      2,s             ; drop the end
                    endc
                    puls      x,u             ; restore the parameters and the start of the data area
                    leay      bigbuff,u       ; point at the big buffer
                    stx       <parmptr        ; save the parameters
                    sty       <bufptr         ; save the start of the buffer
                    tfr       s,d             ; get the end of the memory below the parameters
                    ifne      H6309           ; this CPU can do that in one go
                    subr      y,d             ; take the start of the buffer away
                    else
                    pshs      y               ; put the start of the buffer on the stack
                    subd      ,s++            ; take it away
                    endc
                    subd      #STACKSZ+PARMSZ ; leave room for the stack
                    std       <bufsiz         ; save the size of the buffer

* look for options, which can be anywhere on the line. Each one is
* replaced by spaces, so that only the names are left
                    lda       ,x              ; get the first character
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      ShowHelp        ; branch if so as there is nothing to do
GetChar             lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      DoTouch         ; branch if so
                    cmpa      #'-             ; is it an option
                    beq       GetDash         ; branch if so
                    inc       <filecnt        ; there is a name
                    lbsr      SkipNSpc        ; skip it
ChkDash             lbsr      SkipSpcs        ; skip the spaces after it
                    bra       GetChar         ; look at what comes next

GetDash             lda       #C$SPAC         ; get a space
                    sta       -1,x            ; put it over the dash
GetDash2            ldd       ,x+             ; get the letter and the character after it
                    ora       #$20            ; make the letter lower case
IsItC               cmpa      #'c             ; is it -c
                    bne       IsItQ           ; branch if not
                    sta       <nocreate       ; make no new files
                    lbra      FixCmdLn        ; look for another letter

IsItQ               cmpa      #'q             ; is it -q
                    bne       IsItX           ; branch if not
                    inc       <quiterr        ; go on after an error
                    lbra      FixCmdLn        ; look for another letter

IsItX               cmpa      #'x             ; is it -x
                    bne       IsItZ           ; branch if not
                    lda       #EXEC.          ; use the execution directory
                    sta       <filemode       ; to open the files
                    bra       FixCmdLn        ; look for another letter

IsItZ               cmpa      #'z             ; is it -z
                    bne       BadOpt          ; branch if not as no other is known
                    tst       <zoptflg        ; was it given already
                    bne       BadOpt          ; branch if so as that is wrong
                    sta       <zoptflg        ; there is a list of names
                    cmpb      #'=             ; does the name of a file come after it
                    bne       FixCmdLn        ; branch if not to use standard input

* copy the name after -z= to zopt with the character that ends it, and
* open that file
GetZFile            ldb       #C$SPAC         ; get a space
                    stb       -$01,x          ; put it over the letter
                    stb       ,x+             ; and over the equal sign
                    lda       ,x              ; get the character after that
                    cmpa      #C$SPAC         ; is it a space
                    lbeq      ShowHelp        ; branch if so as there is no name
                    cmpa      #C$COMA         ; is it a comma
                    lbeq      ShowHelp        ; branch if so as there is no name
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      ShowHelp        ; branch if so as there is no name
                    leay      <zopt,u         ; point at the space for the name
                    tfr       y,d             ; get that address
                    addd      #ZOPTSIZ        ; add its size
                    pshs      b,a             ; save the end
                    ldb       #C$SPAC         ; get a space
CopyName            lda       ,x              ; get a character of the name
                    stb       ,x+             ; put the space over it
                    sta       ,y+             ; copy it
                    cmpy      ,s              ; is the space full
                    beq       NameTooLong     ; branch if so
                    cmpa      #C$SPAC         ; was that a space
                    beq       NameEnd         ; branch if so
                    cmpa      #C$COMA         ; was it a comma
                    beq       NameEnd         ; branch if so
                    cmpa      #C$CR           ; was it the end of the line
                    bne       CopyName        ; branch if not to copy the next one
NameEnd             leax      -1,x            ; point back at the last character
                    sta       ,x              ; put it back
                    leas      $02,s           ; drop the end
                    pshs      x               ; save the pointer to the command line
                    leax      <zopt,u         ; point at the name
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the list
                    lbcs      Exit            ; branch if that failed
                    sta       <zpath          ; save its path
                    puls      x               ; get the pointer to the command line back
                    lbra      ChkDash         ; go on with the line

NameTooLong         leas      $02,s           ; drop the end
                    ldb       #E$BufSiz       ; the name is too long
                    orcc      #Carry          ; set carry to show an error
                    lbra      Exit            ; leave with that

* put a space over the letter of the option. If the next character is
* not below a zero, it is the next letter of the same option
FixCmdLn            lda       #C$SPAC         ; get a space
                    sta       -$01,x          ; put it over the letter
                    cmpb      #'0             ; is the next character a letter
                    lblt      ChkDash         ; branch if not
                    lbra      GetDash         ; do that letter

* show the letter in A as an option that is wrong
BadOpt              leax      UnkOpt,pcr      ; point at the message
                    ldy       #UnkOptL        ; get its length
                    ldb       #C$CR           ; get the end of the line
                    pshs      d               ; put it on the stack after the letter
                    lda       #2              ; write to standard error
                    os9       I$Write         ; write the message
                    leax      ,s              ; point at the letter
                    os9       I$WritLn        ; write it and end the line
                    puls      d               ; drop both
                    lbra      ShowHelp        ; leave after the help text

* do the files. With the option -z their names come from the list, one
* to a line, and an empty line ends it. The names on the command line
* are not used then
DoTouch             tst       <zoptflg        ; was there a -z
                    beq       DoFiles         ; branch if not
ReadZ               lda       <zpath          ; get the path of the list
                    ldy       #80             ; read no more than this
                    os9       I$ReadLn        ; read a line to where X points
                    lbsr      SkipSpcs        ; skip the spaces in front, which loses carry
                    cmpa      #C$CR           ; is the line empty
                    beq       ClosEx          ; branch if so
                    bcs       TestErr         ; branch if the character is below a carriage return
                    bsr       ProcFile        ; do this file
                    bra       ReadZ           ; do the next one

TestErr             cmpb      #E$EOF          ; is it the end of the file
                    lbne      Exit            ; branch if not
                    tsta                      ; is there no character
                    lbeq      ExitOk          ; branch if so
ClosEx              os9       I$Close         ; close the path in A
                    lbra      ExitOk          ; leave with no error

DoFiles             tst       <filecnt        ; are there names on the line
                    lbeq      ShowHelp        ; branch if not
                    ldx       <parmptr        ; point at the parameters
DoLoop              lbsr      SkipSpcs        ; skip the spaces and commas
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ExitOk          ; branch if so
                    pshs      x               ; save the start of the name
                    bsr       ProcFile        ; do this file
                    puls      x               ; get the start of the name back
                    lbsr      SkipNSpc        ; skip the name
                    bra       DoLoop          ; do the next one

* do the file whose name is at X. To open it for writing and close it
* again changes its date. If that fails try it as a directory, and
* then make a new file
ProcFile            lda       #WRITE.         ; open it to write
                    ora       <filemode       ; in the execution directory if that was asked for
                    pshs      x               ; save the name
                    os9       I$Open          ; open the file
                    puls      x               ; get the name back
                    bcc       CloseIt         ; branch if that worked
                    ora       #DIR.           ; try it as a directory
                    pshs      x               ; save the name
                    os9       I$Open          ; open the directory
                    puls      x               ; get the name back
                    bcc       CloseIt         ; branch if that worked
                    tst       <nocreate       ; may a new file be made
                    beq       DoCreate        ; branch if so
ChkQuit             bsr       CantTouch       ; show the error
                    tst       <quiterr        ; go on after an error
                    beq       ExitOK          ; branch if not to leave the program
                    bra       ProcRTS         ; return

DoCreate            anda      #^DIR.          ; a new file is not a directory
                    ldb       #PREAD.+UPDAT.  ; the owner can read and write it and all can read it
                    pshs      x               ; save the name
                    os9       I$Create        ; make the file
                    puls      x               ; get the name back
                    bcs       ChkQuit         ; branch if that failed
CloseIt             os9       I$Close         ; close it, which sets its date
ProcRTS             rts                       ; return to the caller

* show the name at X and the error code in B on standard error
CantTouch           pshs      x,b             ; save the name and the error code
                    leax      CantTch,pcr     ; point at the start of the message
                    lda       #2              ; write to standard error
                    ldy       #CantTchL       ; get its length
                    os9       I$Write         ; write it
                    ldx       1,s             ; get the name
                    pshs      x               ; save it
                    bsr       StrLen          ; get its length
                    puls      x               ; point at it again
                    os9       I$Write         ; write it
                    leax      EndCant,pcr     ; point at the end of the message
                    ldy       #EndCantL       ; get its length
                    os9       I$Write         ; write it
                    puls      b               ; get the error code
                    os9       F$PErr          ; write its number
                    puls      x,pc            ; restore the name and return

ShowHelp            equ       *               ; this has a text only if DOHELP is 1
                    ifne      DOHELP          ; only with the help text
                    leax      >HlpMsg,pcr     ; point at the text
                    ldy       #HlpMsgL        ; get its length
                    lda       #2              ; write to standard error
                    os9       I$WritLn        ; write it
                    endc
ExitOk              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* get the length of the name at X in Y. A space, a comma or the end of
* the line ends it. On return X points after that character. A is kept
StrLen              pshs      a               ; save the register
                    ldy       #0              ; start with zero
StrLenLp            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       StrLenEx        ; branch if so
                    leay      1,y             ; count it
                    bra       StrLenLp        ; get the next one

StrLenEx            puls      a,pc            ; restore the register and return

* copy the name at X to Y. It ends as above, and that character is not
* copied. On return D is the length and X and Y point after both
* names. Nothing calls this
StrCpy              pshs      u               ; save the register
                    ldu       #0              ; start with zero
CopyFnLp            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       CopyFnEx        ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       CopyFnEx        ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       CopyFnEx        ; branch if so
                    sta       ,y+             ; copy it
                    leau      1,u             ; count it
                    bra       CopyFnLp        ; get the next one

CopyFnEx            tfr       u,d             ; return the length
                    puls      u,pc            ; restore the register and return

* skip the spaces and commas at X. On return A has the character after
* them and X points at it
SkipSpcs            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    beq       SkipSpcs        ; branch if so to skip it
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip the name at X. On return A has the space, comma or carriage
* return after it and X points at it
SkipNSpc            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       EatOut          ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       EatOut          ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       SkipNSpc        ; branch if not
EatOut              leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
