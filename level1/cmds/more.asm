************************************************************
* More - Prompts lists a file or files one screen at a time.
*        If no files are specified, STDIN is used.
*
*        At the --More-- prompt, press:
*                <ENTER> to go advance one line
*                <BREAK> or 'Q' to quit
*                <SPACE> or any other key to advance one screenful
*
* Usage:  More [-l -w] [file] [...]
*         -l = show the name of the file before viewing
*                 (handy for multiple files)
*         -w = don't allow lines to wrap around.  This option truncates
*                 the line to a length of window's X size - 1.
*
*        If you are using a terminal other than the OS-9 Level II
*        windowing system, you will need to change the reverse
*        on/off sequence as well as the clear line sequence
*
*        NOTE: More works great with Shell+'s wildcards!  It also works
*              well with external terminals.  Just change the Reverse
*              on/off and DelLine bytes to match your terminal's codes.
*              If you are running 'more' on a terminal, it assumes an 80x24
*              terminal screen size.
*
* By: Boisy G. Pitre
*     1204 Love Street
*     Brookhaven, MS  39601
*     Internet:  bgpitre@seabass.st.usm.edu
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      1991/??/??  Boisy Pitre
* Created.
*
*   3      2026/05/21  Codex
* Annotated source, normalized comments, and optimized command size.

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Terminal specific equates:
XSIZE               equ       80              ; the width to use if SS.ScSiz is not known
YSIZE               equ       24              ; the height to use if SS.ScSiz is not known
DELNE               equ       $3              ; clear the line that the cursor is on
REVON               equ       $1f20           ; turn reverse video on
REVOFF              equ       $1f21           ; turn reverse video off

                    mod       Size,Name,Prgrm+Objct,ReEnt+1,Start,Fin ; module header

Name                fcs       /more/          ; the module name
                    fcb       2               ; the edition number

* the data area
Path                rmb       1               ; the path being read or zero for standard input
Response            rmb       1               ; the key pressed at the prompt
XH                  rmb       1               ; the column to cut lines at or zero to keep them whole
XL                  rmb       1               ; the width of the screen less one
YH                  rmb       1               ; the lines still to show before the prompt
YL                  rmb       1               ; the height of the screen less two
LFlag               rmb       1               ; not zero if the name of each file is shown
FilePtr             rmb       2               ; where the parameters go on after the file name
Buffer              rmb       250             ; the line being shown
FileBuf             rmb       60              ; the file name for the heading
Stack               rmb       200             ; room for the stack

* this is large as the shell can expand a wildcard to a long list of
* names. Use the memory modifier of the shell, such as #4k, if it
* needs more
Parms               rmb       4096            ; room for the parameters

Fin                 equ       .               ; the size of the data area

* the prompt and the heading of a file
Message             fdb       REVON           ; turn reverse video on
                    fcc       /--More--/      ; the prompt
                    fdb       REVOFF          ; turn reverse video off
MessLen             equ       *-Message       ; the length of the prompt

* the high byte of the first word is a null, which does not show
Header              fdb       C$LF            ; start on a new line
CR                  fcb       C$CR            ; end of the line
                    fcc       /****** File: / ; the text before the file name
HeadLen             equ       *-Header        ; the length of the heading

DelLine             fcb       DELNE           ; clear the prompt

* get the size of the screen and set the number of lines for the first
* screen. X is kept. XH and XL take the width as a pair, and so do YH
* and YL the height
GetSize             pshs      x               ; save the pointer to the parameters
                    lda       #1              ; ask the device of standard output
                    ldb       #SS.ScSiz       ; for the size of its screen
                    os9       I$GetStt        ; get it
                    bcs       ChekErr         ; branch if that failed
                    stx       XH              ; save the width
                    sty       YH              ; save the height
                    clr       XH              ; do not cut lines unless an option says so
                    dec       XL              ; keep the last column free
                    dec       YL              ; keep a line for the prompt
                    dec       YL              ; and one more
GetSiz2             puls      x               ; point at the parameters again
                    lda       YL              ; get the number of lines
                    sta       YH              ; show that many before the prompt
                    rts                       ; return to the caller

* a device that does not know the size of its screen gets the usual
* size of a terminal
ChekErr             cmpb      #E$UnkSvc       ; is the size just not known
                    lbne      Error           ; branch if not to leave with the error
                    lda       #XSIZE          ; take the usual width
                    sta       XL              ; save it
                    lda       #YSIZE          ; take the usual height
                    sta       YL              ; save it
                    clr       XH              ; do not cut lines unless an option says so
                    bra       GetSiz2         ; go on with that size

* the start of the program. X points at the parameters
Start               pshs      x               ; save the pointer to the parameters
                    leax      IntSvc,pcr      ; point at the signal handler
                    os9       F$Icpt          ; use it for all signals
                    puls      x               ; point at the parameters again
                    clr       Path            ; read standard input if there are no names
                    clr       LFlag           ; do not show the names
                    bsr       GetSize         ; get the size of the screen

* take the next word of the parameters, which is an option or a file
* name. X points at it
Parse               lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Parse           ; branch if so to skip it
                    cmpa      #'-             ; does an option start here
                    beq       GetOpt          ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       TestFlag        ; branch if not as this is a file name
                    tst       Path            ; was a file shown
                    bne       Done            ; branch if so as all are done
                    bra       Cycle           ; show standard input

* take an option. An unknown one ends the program without a message
GetOpt              lda       ,x+             ; get the letter of the option
                    cmpa      #C$SPAC         ; is there no letter
                    beq       Parse           ; branch if so to skip it
                    anda      #$DF            ; make it upper case
                    cmpa      #'L             ; is it the option to show the names
                    bne       IsItW           ; branch if not
                    com       LFlag           ; switch that on or off
                    bra       Parse           ; take the next word

IsItW               cmpa      #'W             ; is it the option to cut long lines
                    bne       Done            ; branch if not to leave
                    lda       XL              ; get the width less one
                    deca                      ; keep another column free
                    sta       XH              ; cut the lines there
                    bra       Parse           ; take the next word

* show the file whose name starts at the character before X
TestFlag            leax      -1,x            ; point at the start of the name
                    tst       LFlag           ; is the name to be shown
                    bne       TestF2          ; branch if so
                    bsr       OpenFile        ; open the file
                    bra       ReadLine        ; show it

TestF2              bsr       PutHead         ; show the heading
                    bsr       OpenFile        ; open the file
                    dec       YH              ; the heading took
                    dec       YH              ; two lines
                    lda       YH              ; get the lines left for the file
                    cmpa      #1              ; is there room for one
                    blt       ShowMess        ; branch if not to wait for a key
                    bra       ReadLine        ; show the file

* open the file at X. The program ends if that fails
OpenFile            lda       #READ.          ; the file is only read
                    os9       I$Open          ; open it
                    bcs       Error           ; branch if that failed
                    stx       FilePtr         ; save where the parameters go on
                    sta       Path            ; save its path
                    rts                       ; return to the caller

* show the heading for the file name at X, which is kept
PutHead             pshs      x               ; save the pointer to the name
                    leax      Header,pcr      ; point at the text before the name
                    ldy       #HeadLen        ; get its length
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it
                    bcs       Error           ; branch if that failed
                    ldx       ,s              ; point at the name
                    bsr       SaveFile        ; copy it to the buffer
                    lda       #1              ; write to standard output
                    leax      FileBuf,u       ; point at the copy
                    ldy       #60             ; write no more than the buffer holds
                    os9       I$WritLn        ; write the name and end the line
                    bcs       Error           ; branch if that failed
                    puls      x               ; point at the name again
                    rts                       ; return to the caller

* copy the file name at X to FileBuf and put a carriage return after
* it. The length is not checked, so a name of 60 characters or more
* runs into the stack area
SaveFile            leay      FileBuf,u       ; point at the buffer
SaveF2              lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it the space after the name
                    bne       SaveF3          ; branch if not
                    lda       #C$CR           ; end the line there
SaveF3              sta       ,y+             ; put it in the buffer
                    cmpa      #C$CR           ; was that the end
                    bne       SaveF2          ; branch if not
                    rts                       ; return to the caller

* leave the program, at Error with the error code in B
Done                clrb                      ; there was no error
Error               os9       F$Exit          ; leave the program

* show another screen of lines
Cycle               lda       YL              ; get the number of lines
                    sta       YH              ; show that many before the prompt
                    bsr       PutCR           ; start on a new line

* show lines until the file ends or the screen is full. A line that is
* wider than the screen still counts as one
ReadLine            lda       Path            ; get the path of the file
                    ldy       #250            ; read no more than the buffer holds
                    leax      Buffer,u        ; point at the buffer
                    os9       I$ReadLn        ; read a line
                    bcs       EOF             ; branch if there was none
                    tst       XH              ; are long lines cut
                    beq       WriteOut        ; branch if not
                    pshs      x               ; save the pointer to the line
                    ldb       XH              ; get the column to cut at
                    abx                       ; point at it
                    lda       #C$CR           ; end the line
                    sta       ,x              ; there
                    puls      x               ; point at the line again

WriteOut            lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    bcs       Error           ; branch if that failed
                    dec       YH              ; count down the lines
                    bne       ReadLine        ; branch if there is room for more

* show the prompt and wait for a key. Both use standard error, as
* standard input and output may be files
ShowMess            leax      Message,pcr     ; point at the prompt
                    ldy       #MessLen        ; get its length
                    lda       #2              ; write to standard error
                    os9       I$Write         ; write it
                    bcs       Error           ; branch if that failed
                    lda       #2              ; read from standard error
                    ldy       #1              ; one character
                    leax      Response,u      ; to this place
                    os9       I$Read          ; read the key
                    bcs       Error           ; branch if that failed
                    bsr       KillLine        ; clear the prompt
                    bra       TestInp         ; see which key it is

* start a new line on standard output
PutCR               leax      CR,pcr          ; point at a carriage return
                    lda       #1              ; write to standard output
                    bra       PutChar         ; go and write it

* clear the prompt
KillLine            lda       #2              ; write to standard error
                    leax      DelLine,pcr     ; point at the code to clear a line

* write the character at X to the path in A
PutChar             ldy       #1              ; write one character
                    os9       I$Write         ; write it
                    bcs       Error           ; branch if that failed
                    rts                       ; return to the caller

* the line could not be read. At the end of the file go on to the next
* one
EOF                 cmpb      #E$EOF          ; was it the end of the file
                    bne       Error           ; branch if not to leave with the error
EOF2                lda       Path            ; get the path of the file
                    os9       I$Close         ; close it
                    tst       Path            ; was it standard input
                    beq       Done            ; branch if so as there is no other file
                    ldx       FilePtr         ; point past the name in the parameters
                    lbra      Parse           ; take the next word

* act on the key. The return key shows one more line, Q leaves, N goes
* on to the next file and any other key shows another screen
TestInp             lda       Response        ; get the key
                    cmpa      #C$CR           ; is it the return key
                    beq       OneLine         ; branch if so
                    anda      #$DF            ; make it upper case
                    cmpa      #'Q             ; is it the key to leave
                    beq       IntSvc          ; branch if so
                    cmpa      #'N             ; is it the key for the next file
                    lbne      Cycle           ; branch if not to show another screen
                    bsr       KillLine        ; clear the prompt
                    bra       EOF2            ; close this file and go on

* leave the program. This is the signal handler as well, so the break
* key ends the program in the same way
IntSvc              bsr       KillLine        ; clear the prompt
                    lbra      Done            ; leave the program

* show one more line
OneLine             lda       #1              ; one line
                    sta       YH,u            ; then the prompt again
                    lbra      ReadLine        ; show it

                    emod                      ; module CRC
Size                equ       *               ; the end of the module
                    end                       ; end of the source
