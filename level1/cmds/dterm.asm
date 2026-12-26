********************************************************************
* DTerm - Simple serial terminal for SCF devices
*
* Usage: dterm [/dev] [text]
*
* Opens /dev (default /T1) and connects it to the console.
* If text is given, DTerm sends it to the device, followed by CR.
* Example: dterm /t1 ATDT bbs.example.com:23
* The shell reads "&" as "run in background". Do not put "&" in
* the text; type commands such as AT&K4 in DTerm.
*
* The console is slower than 9600 baud. The driver sends XOFF when
* its receive queue fills, so set the modem to obey XON/XOFF from
* the computer (AT&K4 on the XRoar modem), or data is lost.
*
* Press BREAK to get the menu:
*   Q      quit (the call stays up)
*   H      hang up the modem (+++ then ATH)
*   BREAK  send the BREAK code ($05)
*   other  go back to the terminal
* CTRL-BREAK sends ESC.
*
* Incoming ANSI sequences are converted to CoHR codes: cursor
* position, cursor moves, clear screen, clear line, reverse and
* underline. Other sequences are discarded. CP437 line drawing
* characters are shown as | - + #.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2026/12/05  Claude
* First version, for the Dragon 64 6551 port.

                    nam       DTerm
                    ttl       Simple serial terminal

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

NPARMS              equ       8               ; ANSI parameters kept for one sequence
INSZ                equ       64              ; most bytes read from the device in one call
OUTSZ               equ       256             ; console output buffer size which must be 256
STACKSZ             equ       256             ; room for the stack

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* data area. The bytes from t1path to the end of params are cleared at
* the start
t1path              rmb       1               ; path number of the device
cmdmode             rmb       1               ; nonzero while the menu waits for a key
astate              rmb       1               ; ANSI parser state from 0 to 3
npar                rmb       1               ; index of the current ANSI parameter
digit               rmb       1               ; value of the digit being added
rep                 rmb       1               ; repeat count or parameter index
incnt               rmb       1               ; bytes left to filter in the input buffer
outcnt              rmb       1               ; bytes in the output buffer which wraps at 256
busy                rmb       1               ; nonzero if this pass of the main loop did work

* paths whose options must be restored on exit. Bit 0 is path 0, bit 1
* is path 1 and bit 2 is the device
saved               rmb       1               ; paths to restore with one bit for each
kbchar              rmb       1               ; the key just read from the console
dialptr             rmb       2               ; start of the text to send from the command line
params              rmb       NPARMS          ; the ANSI parameters of this sequence

* path option blocks of 32 bytes each
opt0                rmb       32              ; saved options of path 0
opt1                rmb       32              ; saved options of path 1
optt                rmb       32              ; saved options of the device
work                rmb       32              ; copy of the options to change
inbuf               rmb       INSZ            ; bytes read from the device
outbuf              rmb       OUTSZ           ; bytes waiting to go to the console
                    rmb       STACKSZ         ; the stack
size                equ       .               ; size of the data area

name                fcs       /DTerm/         ; module name
                    fcb       edition         ; edition number

* device opened when the command line names none
defdev              fcc       "/T1"           ; device used when none is named
                    fcb       C$CR            ; end of the device name

* messages, each followed by its length
banner              fcc       "DTerm 1 - BREAK for menu" ; greeting shown at the start
                    fcb       C$CR,C$LF       ; end of the greeting line
bannerl             equ       *-banner        ; length of the greeting

menumsg             fcb       C$CR,C$LF       ; start the menu on a new line
                    fcc       "Q quit, H hang up, BREAK send BREAK, other: back" ; the menu choices
                    fcb       C$CR,C$LF       ; end of the menu line
menul               equ       *-menumsg       ; length of the menu

hupmsg              fcb       C$CR,C$LF       ; start the message on a new line
                    fcc       "Hanging up..." ; shown while the modem hangs up
                    fcb       C$CR,C$LF       ; end of the message line
hupl                equ       *-hupmsg        ; length of the hang up message

byemsg              fcb       C$CR,C$LF       ; start the message on a new line
                    fcc       "DTerm ends"    ; shown when the program ends
                    fcb       C$CR,C$LF       ; end of the message line
byel                equ       *-byemsg        ; length of the closing message

* modem escape code and hang up command
plus3               fcc       "+++"           ; escape code that puts the modem in command mode
athcmd              fcc       "ATH"           ; modem command to hang up
                    fcb       C$CR            ; end of the modem command

* signal handler. It does nothing, so signals only wake the program
icpt                rti                       ; ignore the signal and carry on

* program entry. X points at the parameters and U at the data area.
* Clear the variables, open the named device or the default one, and
* find the text to send
start               clra                      ; zero to clear the variables with
                    leay      ,u              ; point at the start of the data area
                    ldb       #params+NPARMS  ; count the small variables and the parameters
clrv                sta       ,y+             ; clear the next byte
                    decb                      ; one byte fewer to clear
                    bne       clrv            ; loop until all are clear
                    pshs      x               ; save the parameter pointer
                    leax      icpt,pcr        ; point at the signal handler
                    os9       F$Icpt          ; install it so that signals do not end the program
                    puls      x               ; recover the parameter pointer
                    lbsr      skipsp          ; find the first word of the parameters
                    cmpa      #'/             ; is it a device name
                    beq       opendev         ; branch if so
                    pshs      x               ; save the start of the text to send
                    leax      defdev,pcr      ; point at the default device name
                    lda       #UPDAT.         ; open it for reading and writing
                    os9       I$Open          ; open the default device
                    puls      x               ; recover the start of the text
                    bra       opened          ; go and check the result

opendev             lda       #UPDAT.         ; open it for reading and writing
                    os9       I$Open          ; open the device and move X past its name
opened              bcc       opened2         ; branch if the device opened
                    os9       F$Exit          ; exit with the error from the open
opened2             sta       <t1path         ; keep the path number of the device
                    lbsr      skipsp          ; find the text after the device name
                    stx       <dialptr        ; remember where that text starts

* set raw options on both console paths and the device. A console path
* that fails is left alone, but a failure on the device ends the
* program. Paths 0 and 1 may share one path descriptor, in which case
* the options saved for path 1 are already raw
                    clra                      ; standard input path
                    leax      opt0,u          ; where its options are saved
                    lbsr      rawopt          ; save them and set raw options
                    bcs       raw1            ; branch if that failed
                    lda       #%001           ; bit for path 0
                    ora       <saved          ; add it to the paths to restore
                    sta       <saved          ; remember to restore path 0
raw1                lda       #1              ; standard output path
                    leax      opt1,u          ; where its options are saved
                    lbsr      rawopt          ; save them and set raw options
                    bcs       raw2            ; branch if that failed
                    lda       #%010           ; bit for path 1
                    ora       <saved          ; add it to the paths to restore
                    sta       <saved          ; remember to restore path 1
raw2                lda       <t1path         ; path of the device
                    leax      optt,u          ; where its options are saved
                    lbsr      rawopt          ; save them and set raw options
                    lbcs      exit            ; give up if that failed
                    lda       #%100           ; bit for the device
                    ora       <saved          ; add it to the paths to restore
                    sta       <saved          ; remember to restore the device

* show the greeting
                    leax      banner,pcr      ; point at the greeting
                    ldy       #bannerl        ; its length
                    lbsr      print           ; show it

* send the text from the command line, if there is some, with its
* carriage return
                    ldx       <dialptr        ; point at the text from the command line
                    lda       ,x              ; get its first character
                    cmpa      #C$CR           ; is there no text
                    beq       mainlp          ; go straight to the terminal if so
                    pshs      x               ; save the start of the text
dlen                lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the text
                    bne       dlen            ; loop until it is
                    tfr       x,d             ; address just past the carriage return
                    subd      ,s              ; length including the carriage return
                    tfr       d,y             ; number of bytes to write
                    puls      x               ; recover the start of the text
                    lda       <t1path         ; path of the device
                    os9       I$Write         ; send the text to the device

* main loop. Copy waiting bytes from the device to the console, act on
* one key, and sleep for a tick only when neither had anything
mainlp              clr       <busy           ; nothing done yet in this pass
                    lda       <t1path         ; path of the device
                    ldb       #SS.Ready       ; ask how many bytes are waiting
                    os9       I$GetStt        ; get the count in B
                    bcs       chkkbd          ; branch if nothing is waiting
                    tstb                      ; did the driver give a count
                    bne       rdcnt           ; branch if so
                    incb                      ; assume one byte is waiting
rdcnt               cmpb      #INSZ           ; is it more than the buffer holds
                    bls       rddev           ; branch if not
                    ldb       #INSZ           ; read only a full buffer
rddev               clra                      ; high byte of the count
                    tfr       d,y             ; number of bytes to read
                    lda       <t1path         ; path of the device
                    leax      inbuf,u         ; point at the input buffer
                    os9       I$Read          ; read the waiting bytes
                    bcs       chkkbd          ; branch if that failed
                    tfr       y,d             ; number of bytes read
                    stb       <incnt          ; give the count to the filter
                    lbsr      filter          ; convert the bytes and show them
                    inc       <busy           ; note that this pass did work

* look for a key from the console
chkkbd              clra                      ; standard input path
                    ldb       #SS.Ready       ; ask whether a key is waiting
                    os9       I$GetStt        ; check the keyboard
                    bcs       idle            ; branch if there is no key
                    clra                      ; standard input path
                    leax      kbchar,u        ; where the key goes
                    ldy       #1              ; read one byte
                    os9       I$Read          ; read the key
                    bcs       idle            ; branch if that failed
                    bsr       dokey           ; act on the key
                    inc       <busy           ; note that this pass did work
idle                tst       <busy           ; did this pass do any work
                    bne       mainlp          ; look again at once if so
                    ldx       #1              ; give up the rest of this time slice
                    os9       F$Sleep         ; let other processes run
                    bra       mainlp          ; start the next pass

* skip spaces at X. Returns A holding the first other character and X
* pointing at it
skipsp              lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       skipsp          ; loop until it is not
                    leax      -1,x            ; step back to the character found
                    rts                       ; return with it in A

* handle the key in kbchar. It goes to the device unless it is BREAK,
* which shows the menu, or the menu is waiting for a choice
dokey               lda       <kbchar         ; get the key
                    tst       <cmdmode        ; is the menu waiting for a key
                    bne       menukey         ; branch if so
                    cmpa      #C$QUIT         ; is it the BREAK key
                    beq       showmenu        ; branch if so to show the menu
sendkey             lda       <t1path         ; path of the device
                    leax      kbchar,u        ; point at the key
                    ldy       #1              ; send one byte
                    os9       I$Write         ; send the key to the device
                    rts                       ; return to the main loop

showmenu            inc       <cmdmode        ; the next key is a menu choice
                    leax      menumsg,pcr     ; point at the menu
                    ldy       #menul          ; its length
                    bra       print           ; show it and return

* act on a menu choice. BREAK sends the BREAK code $05 to the device,
* Q quits, H hangs up, and any other key goes back to the terminal
menukey             clr       <cmdmode        ; the menu needs only one key
                    cmpa      #C$QUIT         ; is it BREAK again
                    beq       sendkey         ; branch if so to send the BREAK code
                    anda      #$DF            ; convert a letter to upper case
                    cmpa      #'Q             ; is it the quit choice
                    beq       quit            ; branch if so
                    cmpa      #'H             ; is it the hang up choice
                    beq       hangup          ; branch if so
                    rts                       ; any other key goes back to the terminal

* hang up the modem. The escape code needs a quiet line before and
* after it, so wait 60 ticks each time, which is 1.2 seconds at 50 Hz
* and 1 second at 60 Hz
hangup              leax      hupmsg,pcr      ; point at the hang up message
                    ldy       #hupl           ; its length
                    bsr       print           ; show it
                    ldx       #60             ; guard time of 60 ticks before the escape code
                    os9       F$Sleep         ; keep the line quiet
                    leax      plus3,pcr       ; point at the modem escape code
                    ldy       #3              ; its length
                    lda       <t1path         ; path of the device
                    os9       I$Write         ; send the escape code
                    ldx       #60             ; guard time of 60 ticks after the escape code
                    os9       F$Sleep         ; keep the line quiet
                    leax      athcmd,pcr      ; point at the hang up command
                    ldy       #4              ; its length with the carriage return
                    lda       <t1path         ; path of the device
                    os9       I$Write         ; send the command
                    rts                       ; return to the main loop

* show the closing message and exit with no error. The call stays up
quit                leax      byemsg,pcr      ; point at the closing message
                    ldy       #byel           ; its length
                    bsr       print           ; show it
                    clrb                      ; exit with no error

* restore the options, close the device and exit with the status in B.
* Path 0 is restored last, so the original options win when paths 0
* and 1 share one path descriptor
exit                pshs      b               ; save the exit status
                    lda       <saved          ; get the paths to restore
                    bita      #%100           ; were the device options changed
                    beq       ex1             ; branch if not
                    lda       <t1path         ; path of the device
                    leax      optt,u          ; point at its saved options
                    bsr       setopt          ; restore them
ex1                 lda       <saved          ; get the paths to restore
                    bita      #%010           ; were the path 1 options changed
                    beq       ex2             ; branch if not
                    lda       #1              ; standard output path
                    leax      opt1,u          ; point at its saved options
                    bsr       setopt          ; restore them
ex2                 lda       <saved          ; get the paths to restore
                    bita      #%001           ; were the path 0 options changed
                    beq       ex3             ; branch if not
                    clra                      ; standard input path
                    leax      opt0,u          ; point at its saved options
                    bsr       setopt          ; restore them last
ex3                 lda       <t1path         ; path of the device
                    os9       I$Close         ; close it
                    puls      b               ; recover the exit status
                    os9       F$Exit          ; end the program

* write Y bytes at X to path 1
print               lda       #1              ; standard output path
                    os9       I$Write         ; write the text
                    rts                       ; return with any error in B

* set the options of path A from the 32 bytes at X
setopt              ldb       #SS.Opt         ; select the path options
                    os9       I$SetStt        ; set them from the block at X
                    rts                       ; return with any error in B

* save the options of path A in the 32 bytes at X, then turn off its
* echo, automatic line feed, page pause, upper case conversion, signal
* keys and end of file character. Only SCF paths are changed. Returns
* carry set and an error in B on failure, and keeps A and X
rawopt              pshs      a,x             ; save the path and the option pointer
                    ldb       #SS.Opt         ; select the path options
                    os9       I$GetStt        ; save them in the block at X
                    bcs       rawx            ; branch if that failed
                    lda       ,x              ; get the device type
                    cmpa      #DT.SCF         ; is it a character device
                    bne       rawok           ; branch if not and leave the options alone
                    leay      work,u          ; point at the working copy
                    ldb       #32             ; length of the option block
rawcp               lda       ,x+             ; get the next option byte
                    sta       ,y+             ; copy it
                    decb                      ; one byte fewer to copy
                    bne       rawcp           ; loop until all are copied
                    leay      work,u          ; point at the working copy again
                    clr       PD.UPC-PD.OPT,y ; no conversion to upper case
                    clr       PD.EKO-PD.OPT,y ; no echo
                    clr       PD.ALF-PD.OPT,y ; no automatic line feed
                    clr       PD.PAU-PD.OPT,y ; no pause at the end of a page
                    clr       PD.EOF-PD.OPT,y ; no end of file character
                    clr       PD.PSC-PD.OPT,y ; no pause character
                    clr       PD.INT-PD.OPT,y ; no keyboard interrupt character
                    clr       PD.QUT-PD.OPT,y ; no keyboard quit character
                    lda       ,s              ; recover the path number
                    leax      work,u          ; point at the changed options
                    ldb       #SS.Opt         ; select the path options
                    os9       I$SetStt        ; put the changed options in force
                    bra       rawx            ; return with the result

rawok               clrb                      ; report no error
rawx                puls      a,x,pc          ; restore the registers and return

* put A in the output buffer, writing the buffer out when it is full.
* Y is the next free byte in outbuf. Keeps B and X
putc                sta       ,y+             ; store the character
                    inc       <outcnt         ; count it
                    bne       putcx           ; branch if the buffer is not full
                    bsr       flush           ; write the full buffer
putcx               rts                       ; return to the caller

* write the output buffer to path 1 and empty it. Y is the next free
* byte on entry and the start of outbuf on return. Keeps D and X
flush               pshs      d,x             ; save the registers the caller needs
                    leax      outbuf,u        ; point at the output buffer
                    pshs      x               ; save its start to subtract
                    tfr       y,d             ; end of the stored bytes
                    subd      ,s++            ; number of bytes stored
                    beq       flushx          ; branch if there are none
                    tfr       d,y             ; number of bytes to write
                    lda       #1              ; standard output path
                    os9       I$Write         ; write the buffer to the console
flushx              leay      outbuf,u        ; start filling the buffer again
                    clr       <outcnt         ; no bytes are stored now
                    puls      d,x,pc          ; restore the registers and return

* send incnt bytes from inbuf through the ANSI filter to the console.
* The parser state lasts from one call to the next, so a sequence may
* be split between reads
filter              leax      inbuf,u         ; point at the bytes read
                    leay      outbuf,u        ; start with an empty output buffer
                    clr       <outcnt         ; no bytes are stored yet
filtlp              tst       <incnt          ; are any bytes left
                    beq       flush           ; write the output and return if not
                    lda       ,x+             ; get the next byte
                    dec       <incnt          ; one byte fewer left
                    bsr       fchar           ; pass it through the parser
                    bra       filtlp          ; go back for the next byte

* pass the character in A to the code for the parser state. State 0 is
* normal text, state 1 follows an escape, state 2 is inside a control
* sequence, and state 3 drops one character. Y is the output pointer
* and X is kept
fchar               ldb       <astate         ; get the parser state
                    beq       st0             ; branch if this is normal text
                    decb                      ; is it state 1
                    lbeq      st1             ; branch if an escape came before
                    decb                      ; is it state 2
                    lbeq      st2             ; branch if inside a control sequence
                    clr       <astate         ; state 3 drops one character
                    rts                       ; return for the next byte

* state 0, normal text. Printable characters and the bell, backspace,
* line feed, form feed and carriage return pass through. A tab becomes
* a space because CoHR takes $09 as cursor up. Other control codes are
* discarded
st0                 cmpa      #$1B            ; is it an escape
                    bne       st0a            ; branch if not
                    ldb       #1              ; state for the byte after an escape
                    stb       <astate         ; wait for that byte
                    rts                       ; return for the next byte

st0a                cmpa      #$7F            ; is it above the ASCII range
                    bhi       hibyte          ; branch if so to convert it
                    beq       drop            ; branch if it is a delete to discard it
                    cmpa      #C$SPAC         ; is it a printable character
                    bhs       putc            ; store it if so
                    cmpa      #$09            ; is it a tab which would move the CoHR cursor up
                    bne       st0b            ; branch if not
                    lda       #C$SPAC         ; show a space instead
                    bra       putc            ; store it

st0b                cmpa      #C$BELL         ; is it the bell
                    beq       putc            ; store it if so
                    cmpa      #C$BSP          ; is it a backspace
                    beq       putc            ; store it if so
                    cmpa      #C$LF           ; is it a line feed
                    beq       putc            ; store it if so
                    cmpa      #C$FORM         ; is it a form feed
                    beq       putc            ; store it if so
                    cmpa      #C$CR           ; is it a carriage return
                    beq       putc            ; store it if so
drop                rts                       ; discard anything else

* convert bytes $80 to $FF from CP437 line drawing to ASCII. Lines
* become | and -, corners and junctions become +, blocks become #, and
* the rest become a full stop
hibyte              ldb       #'|             ; ASCII for a vertical line
                    cmpa      #$B3            ; is it a single vertical line
                    beq       hput            ; branch if so
                    cmpa      #$BA            ; is it a double vertical line
                    beq       hput            ; branch if so
                    ldb       #'-             ; ASCII for a horizontal line
                    cmpa      #$C4            ; is it a single horizontal line
                    beq       hput            ; branch if so
                    cmpa      #$CD            ; is it a double horizontal line
                    beq       hput            ; branch if so
                    ldb       #'#             ; ASCII for a shaded or solid block
                    cmpa      #$B0            ; is it below the drawing characters
                    blo       hdot            ; branch if so
                    cmpa      #$B2            ; is it a shaded block
                    bls       hput            ; branch if so
                    cmpa      #$DB            ; is it a corner or a junction
                    blo       hplus           ; branch if so
                    cmpa      #$DF            ; is it a solid block
                    bls       hput            ; branch if so
hdot                ldb       #'.             ; ASCII for a character with no match
                    bra       hput            ; go and store it

hplus               ldb       #'+             ; ASCII for a corner or a junction
hput                tfr       b,a             ; move the replacement to A
                    lbra      putc            ; store it and return

* state 1, the character after an escape. A left bracket starts a
* control sequence, a parenthesis selects a character set whose name
* is dropped, and c resets the terminal, which clears the screen
st1                 clr       <astate         ; assume the sequence ends here
                    cmpa      #'[             ; does it start a control sequence
                    bne       st1a            ; branch if not
                    ldb       #2              ; state for the inside of a control sequence
                    stb       <astate         ; collect parameters from the next byte
                    clr       <npar           ; start with the first parameter
                    pshs      x               ; save the input pointer
                    leax      params,u        ; point at the parameters
                    ldb       #NPARMS         ; number of parameters to clear
st1clr              clr       ,x+             ; clear the next one
                    decb                      ; one parameter fewer
                    bne       st1clr          ; loop until all are clear
                    puls      x,pc            ; recover the input pointer and return

st1a                cmpa      #'(             ; does it select the first character set
                    beq       st1s            ; branch if so
                    cmpa      #')             ; does it select the second character set
                    bne       st1b            ; branch if not
st1s                ldb       #3              ; state that drops one character
                    stb       <astate         ; drop the character set name which comes next
                    rts                       ; return for the next byte

st1b                cmpa      #'c             ; is it a terminal reset
                    bne       drop            ; discard any other sequence
                    lda       #C$FORM         ; code to clear the screen
                    lbra      putc            ; store it and return

* state 2, inside a control sequence. Digits build the current
* parameter, which stops at 255. A semicolon moves to the next
* parameter, and any beyond the last share it
st2                 cmpa      #'0             ; is it below the digits
                    blo       st2a            ; branch if so
                    cmpa      #'9             ; is it above the digits
                    bhi       st2a            ; branch if so
                    suba      #'0             ; convert the digit to its value
                    sta       <digit          ; keep it for the sum
                    pshs      x               ; save the input pointer
                    leax      params,u        ; point at the parameters
                    ldb       <npar           ; index of the current parameter
                    abx                       ; point at that parameter
                    lda       ,x              ; get its value so far
                    ldb       #10             ; decimal base
                    mul                       ; make room for the new digit
                    tsta                      ; is the product too big for a byte
                    bne       st2sat          ; branch if so
                    addb      <digit          ; add the new digit
                    bcs       st2sat          ; branch if the sum is too big
                    stb       ,x              ; keep the new value
                    puls      x,pc            ; recover the input pointer and return

st2sat              ldb       #255            ; largest value a parameter can hold
                    stb       ,x              ; hold the parameter there
                    puls      x,pc            ; recover the input pointer and return

st2a                cmpa      #';             ; does it end a parameter
                    bne       st2b            ; branch if not
                    ldb       <npar           ; index of the current parameter
                    cmpb      #NPARMS-1       ; is it the last one kept
                    bhs       st2r            ; branch if so and stay on it
                    incb                      ; move to the next parameter
                    stb       <npar           ; keep the new index
st2r                rts                       ; return for the next byte

* bytes below $40 are private or middle bytes and are ignored. Any
* other byte ends the sequence and selects the action
st2b                cmpa      #$40            ; is it a private or middle byte
                    blo       st2r            ; stay in the sequence if so
                    clr       <astate         ; the sequence ends with this byte
                    cmpa      #$7E            ; is it outside the final bytes
                    bhi       st2r            ; ignore the sequence if so
                    cmpa      #'H             ; is it cursor position
                    beq       cup             ; branch if so
                    cmpa      #'f             ; is it the other cursor position code
                    beq       cup             ; branch if so
                    cmpa      #'J             ; is it erase in display
                    beq       ed              ; branch if so
                    cmpa      #'K             ; is it erase in line
                    beq       el              ; branch if so
                    cmpa      #'m             ; is it a change of text style
                    beq       sgr             ; branch if so
                    ldb       #$09            ; CoHR code for cursor up
                    cmpa      #'A             ; is it cursor up
                    beq       move            ; branch if so
                    ldb       #$0A            ; CoHR code for cursor down
                    cmpa      #'B             ; is it cursor down
                    beq       move            ; branch if so
                    ldb       #$06            ; CoHR code for cursor right
                    cmpa      #'C             ; is it cursor right
                    beq       move            ; branch if so
                    ldb       #$08            ; CoHR code for cursor left
                    cmpa      #'D             ; is it cursor left
                    beq       move            ; branch if so
                    rts                       ; discard any other sequence

* cursor move. Store the code in B as many times as the first
* parameter says, at least once and at most 80 times
move                lda       <params         ; get the number of moves
                    bne       move1           ; branch if one was given
                    inca                      ; move once by default
move1               cmpa      #80             ; is it more than 80
                    bls       move2           ; branch if not
                    lda       #80             ; move no more than 80 times
move2               sta       <rep            ; keep the count
movelp              tfr       b,a             ; get the cursor code
                    lbsr      putc            ; store it
                    dec       <rep            ; one move fewer
                    bne       movelp          ; loop until all are stored
                    rts                       ; return for the next byte

* cursor position. The parameters are the row and the column counted
* from 1. CoHR wants code $02, then the column and the row counted
* from 0, each with $20 added. The screen has 51 columns and 24 rows
cup                 lda       #$02            ; CoHR code to position the cursor
                    lbsr      putc            ; store it
                    lda       <params+1       ; get the column which counts from 1
                    beq       cup1            ; branch if none was given
                    deca                      ; count from 0 instead
cup1                cmpa      #50             ; is it past the last column
                    bls       cup2            ; branch if not
                    lda       #50             ; use the last column
cup2                adda      #C$SPAC         ; add the offset CoHR expects
                    lbsr      putc            ; store the column
                    lda       <params         ; get the row which counts from 1
                    beq       cup3            ; branch if none was given
                    deca                      ; count from 0 instead
cup3                cmpa      #23             ; is it past the last row
                    bls       cup4            ; branch if not
                    lda       #23             ; use the last row
cup4                adda      #C$SPAC         ; add the offset CoHR expects
                    lbra      putc            ; store the row and return

* erase in display. Parameter 0 erases from the cursor to the end and
* 2 clears the screen. Others are ignored
ed                  lda       <params         ; get the kind of erase
                    cmpa      #2              ; is it the whole screen
                    bne       ed0             ; branch if not
                    lda       #C$FORM         ; code to clear the screen
                    lbra      putc            ; store it and return

ed0                 tsta                      ; is it from the cursor to the end
                    bne       edx             ; branch if not
                    lda       #$0B            ; CoHR code to erase to the end of the screen
                    lbra      putc            ; store it and return

edx                 rts                       ; ignore any other kind

* erase in line. Parameter 0 erases from the cursor to the end and 2
* erases the line. Others are ignored
el                  lda       <params         ; get the kind of erase
                    bne       el2             ; branch if not from the cursor to the end
                    lda       #$04            ; CoHR code to erase to the end of the line
                    lbra      putc            ; store it and return

el2                 cmpa      #2              ; is it the whole line
                    bne       edx             ; ignore any other kind
                    lda       #$03            ; CoHR code to erase the line
                    lbra      putc            ; store it and return

* select graphic rendition. Apply each parameter in turn, with reverse
* and underline the only styles supported
sgr                 clr       <rep            ; start with the first parameter
sgrlp               ldb       <rep            ; index of this parameter
                    pshs      x               ; save the input pointer
                    leax      params,u        ; point at the parameters
                    lda       b,x             ; get this parameter
                    puls      x               ; recover the input pointer
                    bsr       sgr1            ; apply this style
                    inc       <rep            ; move to the next parameter
                    lda       <rep            ; index of the next parameter
                    cmpa      <npar           ; is it past the last one given
                    bls       sgrlp           ; loop if not
                    rts                       ; return for the next byte

* apply the style number in A. Style 0 turns both off, 4 and 24 switch
* underline, and 7 and 27 switch reverse
sgr1                tsta                      ; is it a reset of all styles
                    bne       sgr4            ; branch if not
                    ldb       #'G             ; CoHR letter for reverse off
                    bsr       escb            ; store the escape sequence
                    ldb       #'I             ; CoHR letter for underline off
                    bra       escb            ; store it and return

sgr4                ldb       #'H             ; CoHR letter for underline on
                    cmpa      #4              ; is it underline on
                    beq       escb            ; branch if so
                    ldb       #'F             ; CoHR letter for reverse on
                    cmpa      #7              ; is it reverse on
                    beq       escb            ; branch if so
                    ldb       #'I             ; CoHR letter for underline off
                    cmpa      #24             ; is it underline off
                    beq       escb            ; branch if so
                    ldb       #'G             ; CoHR letter for reverse off
                    cmpa      #27             ; is it reverse off
                    beq       escb            ; branch if so
                    rts                       ; ignore any other style

* store an escape and the letter in B
escb                lda       #$1B            ; escape code
                    lbsr      putc            ; store it
                    tfr       b,a             ; the letter that follows it
                    lbra      putc            ; store it and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
