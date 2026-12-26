*
* MinTED Minimalist Text Editor for OS-9 6809
*
*
* This is freeware and open source. Use it as you wish.
* 2013 Luis Antoniosi
*

                    nam       MinTED
                    ttl       MinTED for OS-9 6809

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $03
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* One entry in the undo list. The list is doubly linked with the
* oldest entry first, and undoing takes the newest. The entry holds
* the cursor position, the top screen row, the string concerned and
* the key that reverses the edit. K$CtrlD marks a deleted line, whose
* string is kept so that it can be put back
undo_item           struct                    ; one entry in the undo list
previous            rmb       2               ; the older entry or zero
next                rmb       2               ; the newer entry or zero
scrline             rmb       2               ; the screen row at the top when it was recorded
cx                  rmb       1               ; the cursor column at that time
cy                  rmb       1               ; the cursor row at that time
key                 rmb       1               ; the key that reverses the edit
topstr              rmb       2               ; the string being edited or the deleted string
                    endstruct                 ; the end of the undo entry

                    org       0               ; the data area

* The editor state: the last signal, the cursor and the key being
* handled. cx and cy must stay together because they are loaded and
* saved as one word
sgn_code            rmb       1               ; the last signal received or zero
cx                  rmb       1               ; the cursor column from 0
cy                  rmb       1               ; the cursor row on the screen from 0
tcx                 rmb       1               ; the column to keep to when moving up and down
key                 rmb       1               ; the key just read
edited              rmb       1               ; nonzero when the text has unsaved changes

* The screen size, the string and row being worked on, and the working
* values of the memory manager and the drawing code. The width and
* height are words but only their low bytes are used in products
width               rmb       2               ; the number of columns on the screen
height              rmb       2               ; the number of the last screen row
cntlin              rmb       2               ; a row count or row number being worked with
curstr              rmb       2               ; the string being built or joined
curptr              rmb       2               ; not used
topstr              rmb       2               ; the string holding the row found by _gotoline
topptr              rmb       2               ; the text of that row within the string
topscr              rmb       2               ; not used
curlen              rmb       2               ; the size asked for the current string but never read
curmsiz             rmb       2               ; not used
gotocmd             rmb       3               ; the cursor move code with its column and row
malsize             rmb       2               ; the block size wanted including the size word
remsize             rmb       2               ; the bytes left over when a block is split
delstr              rmb       2               ; the text being joined to the line before
renderall           rmb       1               ; nonzero to redraw the whole screen
currows             rmb       1               ; the rows the line took before a character went in

* The text and undo pointers and the memory layout. The screen image
* comes first in the buffer, then the blocks that hold the strings, up
* to himem
strlen              rmb       2               ; the length of the string being worked on
prevchar            rmb       1               ; the last character added while reading the file
curchar             rmb       1               ; the character being read or inserted
strptr              rmb       2               ; the first string of the text or zero
scrline             rmb       2               ; the text row at the top of the screen from 1
curline             rmb       2               ; the row number typed at the go to line prompt
scrlines            rmb       2               ; the number of screen rows the whole text takes
undoptr             rmb       2               ; the oldest undo entry or zero
undoflag            rmb       1               ; nonzero to leave the next edit out of the undo list
termcap             rmb       1               ; the kind of terminal as VDG_CAP or WIN_CAP
himem               rmb       2               ; the upper limit for the text blocks
bufsize             rmb       2               ; the space for text which is stored but never read
scrbuf              rmb       2               ; the screen image used for drawing
scrsize             rmb       2               ; the size of the screen image
membuf              rmb       2               ; the start of the text blocks
memsize             rmb       2               ; not used
memstart            rmb       2               ; the block where the search for free space starts

* The saved terminal settings, the file, the parameters and the input
* buffers
oldecho             rmb       1               ; the original echo setting of the terminal
oldalf              rmb       1               ; the original automatic line feed setting
filepath            rmb       1               ; the path number of the open file or zero
argc                rmb       2               ; the number of parameters
optbuf              rmb       32              ; the terminal option buffer
filename            rmb       256             ; the name of the file being edited
readbuf             rmb       256             ; the buffer for file and prompt input
args                rmb       256             ; pointers to up to 128 parameters
VAR_SIZE            equ       .               ; the size of the variables so far
STACK_SIZE          equ       256             ; the bytes kept free for the stack

* The screen image and the text share this buffer. Its size is only
* the default: the editor works out its text space from the memory it
* is given
                    ifeq      Level-1         ; is this Level 1
buffer              rmb       (20*1024-VAR_SIZE) ; the screen image and text with 20K of data in all
                    else
                    ifne      picothing       ; is this Level 2 on the Pico-Thing

* The Pico-Thing maps the kernel's fixed $E000 window into every
* process, leaving $0000-$DFFF (56K) for code and data. A 54K data
* area plus the code does not fit there and the fork fails with
* E$MemFul
buffer              rmb       (48*1024-VAR_SIZE) ; the screen image and text with 48K of data in all
                    else
buffer              rmb       (54*1024-VAR_SIZE) ; the screen image and text with 54K of data in all
                    endc
                    endc

size                equ       .               ; the default data area size

* The standard path numbers
stdin               equ       0               ; the standard input path
stdout              equ       1               ; the standard output path
stderr              equ       2               ; the standard error path which is not used

                    ifne      picothing       ; is this the Pico-Thing

* The Pico-Thing keyboard sends its own codes for the cursor and
* editing keys
K$Up                equ       $8c             ; cursor up
K$Down              equ       $8d             ; cursor down
K$Left              equ       $8e             ; cursor left
K$Right             equ       $8f             ; cursor right

K$ShiftUp           equ       $90             ; page up
K$ShiftDown         equ       $91             ; page down
K$ShiftLeft         equ       $92             ; delete to the left
K$ShiftRight        equ       $93             ; delete to the right

K$CtrlUp            equ       $94             ; not used
K$CtrlDown          equ       $95             ; not used
K$CtrlLeft          equ       $96             ; go to the start of the line
K$CtrlRight         equ       $97             ; go to the end of the line

K$Home              equ       $98             ; go to the start of the line
K$End               equ       $99             ; go to the end of the line
K$PgUp              equ       $9a             ; page up
K$PgDn              equ       $9b             ; page down
K$Pound             equ       $9c             ; the pound sign which is typed as text
K$Del               equ       $9e             ; delete to the right
K$BSp               equ       $08             ; delete to the left
                    else

* The key codes of the other machines. Control with up or down gives
* the same code as control S or control R, so it saves or renames the
* file
K$Up                equ       $0c             ; cursor up
K$Down              equ       $0a             ; cursor down
K$Left              equ       $08             ; cursor left
K$Right             equ       $09             ; cursor right

K$ShiftUp           equ       $1c             ; page up
K$ShiftDown         equ       $1a             ; page down
K$ShiftLeft         equ       $18             ; delete to the left
K$ShiftRight        equ       $19             ; delete to the right

K$CtrlUp            equ       $13             ; not used and the same code as K$CtrlS
K$CtrlDown          equ       $12             ; not used and the same code as K$CtrlR
K$CtrlLeft          equ       $10             ; go to the start of the line
K$CtrlRight         equ       $11             ; go to the end of the line
                    endc

* The control keys that are the same on every machine
K$CtrlK             equ       $0b             ; delete the line
K$CtrlD             equ       $04             ; duplicate the line
K$CtrlW             equ       $17             ; not used
K$CtrlR             equ       $12             ; rename the file
K$CtrlS             equ       $13             ; save the file
K$CtrlO             equ       $0f             ; show the help screen
K$CtrlG             equ       $07             ; go to a line
K$CtrlU             equ       $15             ; undo the last edit

* The kinds of terminal, as kept in termcap
VDG_CAP             equ       $00             ; a plain terminal without window codes
WIN_CAP             equ       $01             ; a window that can insert and delete lines

name                fcs       /MinTED/        ; the module name
                    fcb       edition         ; the edition number

* The error messages and prompts. Each ends in a null and _strlen
* finds its length
errPNNF             fcn       "Path               Name not found" ; the path name not found message
errMF               fcn       "Memory             full" ; the memory full message
errRF               fcn       "Error              reading file" ; the file read error message
errWF               fcn       "Error              writing file" ; the file write error message
errBreak            fcn       "                   - press break" ; the press break text that follows an error
msgConfirm          fcn       "Exit               without saving (y/n)?" ; the exit without saving question
msgSave             fcn       "Save               file (y/n)?" ; the save file question
msgRename           fcn       "Rename/Save        as: " ; the prompt for a new file name
msgSaving           fcn       "Saving             " ; the message shown while saving
msgLineNo           fcn       "Go                 to line: " ; the prompt for a line number

* The help screen, written in one piece up to the null at its end
msgHelp             fcc       "Minted: Minimalist Text Editor" ; the title of the help screen
                    fcb       C$LF,C$CR       ; end the title line
                    fcb       C$LF,C$CR       ; leave a blank line
                    fcc       "Hot keys:"     ; the heading of the key list
                    fcb       C$LF,C$CR       ; end the heading line
                    fcb       C$LF,C$CR       ; leave a blank line
                    fcc       "Ctrl+S      = Save file" ; the save key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+R      = Rename file" ; the rename key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+K      = Delete line" ; the delete line key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+D      = Duplicate line" ; the duplicate line key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+O      = Online help" ; the help key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+E      = Exit" ; the exit key which sends the quit signal
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+G      = Go to line" ; the go to line key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+U      = Undo" ; the undo key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Cursor Keys = Move cursor" ; the cursor keys
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Shift+Left  = Delete left" ; the delete left key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Shift+Right = Delete right" ; the delete right key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Shift+Up    = Page up" ; the page up key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Shift+Down  = Page down" ; the page down key
                    fcb       C$LF,C$CR       ; end the line
                    fcc       "Ctrl+Left   = Go to line begin" ; the line start key
                    fcb       C$LF,C$CR       ; end the line
                    fcn       "Ctrl+Right         = Go to line end" ; the line end key and the end of the help text

* An empty subroutine that gives a debugger a place to stop. _doend
* calls it
brkpnt              rts                       ; return at once

* The program starts here with X at the parameter area, its size in D
* and U at the data area. Collect the parameters, set up, read the
* file if one opened, edit it, then clear the screen and exit
start               lbsr      _getargs        ; collect the parameters
                    lbsr      _init           ; set up the terminal and the memory

                    lbsr      _open           ; open the file named by the first parameter
                    tst       <filepath       ; is a file open
                    beq       @skip           ; branch if not
                    lbsr      _read           ; read the text into memory
                    lbsr      _close          ; close the file
@skip               lbsr      _cntlines       ; count the screen rows of the text
                    lbsr      _renderall      ; draw the first screen
                    lbsr      _navigate       ; edit until the user leaves
                    lbsr      _cls            ; clear the screen
                    lbsr      _curon          ; show the cursor again
@end                lbra      _exit           ; restore the terminal and exit

* Split the parameter area into null terminated strings, in place.
* Takes X at the parameter area and its size in B, so only the low
* byte of the size counts. Leaves the number of parameters in argc and
* their addresses in args
_getargs            clr       argc,u          ; no parameters found yet
                    clr       argc+1,u        ; clear the low byte of the count too
                    leay      args,u          ; point at the table of parameter pointers
@pre                tstb                      ; is anything left of the parameter area
                    beq       @noargs         ; return if not
                    decb                      ; count this character
                    lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       @endargs        ; branch if so
                    cmpa      #C$SPAC         ; is it a space between parameters
                    beq       @pre            ; skip it if so
                    leax      -1,x            ; step back to the first character
                    stx       ,y++            ; save its address in the table
                    leax      1,x             ; move past it again
                    inc       argc+1,u        ; count the parameter
@arg                tstb                      ; is anything left of the parameter area
                    beq       @endargs        ; branch if not
                    decb                      ; count this character
                    lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       @endargs        ; branch if so
                    cmpa      #C$SPAC         ; is it the space after the parameter
                    bne       @arg            ; branch if not
@endline            leax      -1,x            ; step back to the space
                    clr       ,x+             ; end the parameter with a null
                    bra       @pre            ; look for the next parameter
@endargs            clr       -1,x            ; put a null over the carriage return
@noargs             rts                       ; return with the count and the table filled in

* The signal handler. It saves the signal code from B in sgn_code,
* where the input loops look for S$Abort
_icept              stb       sgn_code,u      ; keep the signal code for the main code to see
                    rti                       ; go back to what was interrupted

* Set up the editor: catch signals, turn off echo and automatic line
* feed, get the screen size, divide up the memory and find out whether
* the terminal is a window. Any failure that matters leaves through
* _abort
_init               clr       sgn_code,u      ; no signal received yet
                    leax      _icept,pcr      ; point at the signal handler
                    os9       F$Icpt          ; catch signals from now on
                    lbcs      _abort          ; give up if that failed

                    lda       #stdin          ; the terminal is on standard input
                    ldb       #SS.Opt         ; ask for the path options
                    leax      optbuf,u        ; point at the option buffer
                    os9       I$GetStt        ; read the options

                    lda       (PD.EKO-PD.OPT),x ; get the echo setting
                    sta       oldecho,u       ; save it for the exit
                    clr       (PD.EKO-PD.OPT),x ; turn echo off

                    lda       (PD.ALF-PD.OPT),x ; get the automatic line feed setting
                    sta       oldalf,u        ; save it for the exit
                    clr       (PD.ALF-PD.OPT),x ; turn automatic line feed off

                    lda       #stdin          ; the terminal is on standard input
                    ldb       #SS.Opt         ; set the path options
                    leax      optbuf,u        ; point at the changed options
                    os9       I$SetStt        ; write them back

* The screen image takes one byte for every character, so its size is
* the columns times the rows. The text blocks start right after it
                    lda       #stdout         ; the screen is on standard output
                    ldb       #SS.ScSiz       ; ask for the screen size
                    os9       I$GetStt        ; get the columns in X and the rows in Y
                    lbcs      _abort          ; give up if the size is not known
                    stx       width,u         ; save the number of columns
                    sty       height,u        ; save the number of rows
                    lda       width+1,u       ; get the columns as a byte
                    ldb       height+1,u      ; get the rows as a byte
                    mul                       ; work out the characters on a screen
                    std       scrsize,u       ; save the size of the screen image
                    leax      buffer,u        ; point at the free data area
                    stx       scrbuf,u        ; the screen image comes first
                    leax      d,x             ; move past the screen image
                    stx       membuf,u        ; the text blocks start there
                    dec       height+1,u      ; make the height the number of the last row

* Asking F$Mem for zero bytes reports the present size and upper
* limit. The text may use everything up to STACK_SIZE bytes below that
* limit
                    ldd       #0              ; ask for the size without changing it
                    os9       F$Mem           ; get the size in D and the upper limit in Y
                    lbcs      _abort          ; give up if that failed
                    leay      -STACK_SIZE,y   ; keep room for the stack
                    sty       himem,u         ; save the upper limit for text
                    subd      #VAR_SIZE       ; take off the variables
                    subd      #STACK_SIZE     ; take off the stack
                    subd      scrsize,u       ; take off the screen image
                    std       bufsize,u       ; save the space left for text

                    lbsr      _meminit        ; start with one empty chain of blocks
                    lbsr      _strinit        ; start with no strings

* Only a window driver answers SS.ScTyp. On any other terminal the
* editor redraws the screen instead of inserting and deleting lines
                    lda       #VDG_CAP        ; assume a plain terminal
                    sta       termcap,u       ; save that
                    lda       #stdout         ; the screen is on standard output
                    ldb       #SS.ScTyp       ; ask for the screen type
                    os9       I$GetStt        ; only a window driver answers this
                    lbcs      @nonwin         ; branch if it did not
                    lda       #WIN_CAP        ; it can insert and delete lines
                    sta       termcap,u       ; save that
@nonwin             rts                       ; return with the terminal and memory ready

* Put the terminal back as it was: restore the echo and automatic line
* feed settings and show the cursor. All registers and the condition
* codes are kept, so an error code in B survives
_deinit             pshs      a,b,x,y,cc      ; save the registers and the condition codes
                    leax      optbuf,u        ; point at the terminal options
                    lda       oldecho,u       ; get the original echo setting
                    sta       (PD.EKO-PD.OPT),x ; put it back in the options
                    lda       oldalf,u        ; get the original automatic line feed setting
                    sta       (PD.ALF-PD.OPT),x ; put it back in the options
                    lda       #stdin          ; the terminal is on standard input
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; write them back
                    lbsr      _curon          ; show the cursor again
                    puls      a,b,x,y,cc,pc   ; restore the registers and return

* The control codes sent to the terminal. The insert and delete line
* codes work only in a window
curoff              fcb       $05,$20         ; hide the cursor
curon               fcb       $05,$21         ; show the cursor
clrlin              fcb       $0b             ; erase from the cursor to the end of the screen
cls                 fcb       C$FORM          ; clear the screen
home                fcb       $01             ; move the cursor to the top left corner
insline             fcb       $1f,$30         ; insert a line at the cursor
delline             fcb       $1f,$31         ; delete the line at the cursor

* Erase from the cursor to the end of the screen. All registers are
* kept
_clrlin             pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      clrlin,pcr      ; point at the erase code
                    ldy       #1              ; it is one byte long
                    os9       I$Write         ; erase from the cursor on
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Turn the cursor on. All registers are kept
_curon              pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      curon,pcr       ; point at the cursor on code
                    ldy       #2              ; it is two bytes long
                    os9       I$Write         ; turn the cursor on
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Turn the cursor off. All registers are kept
_curoff             pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      curoff,pcr      ; point at the cursor off code
                    ldy       #2              ; it is two bytes long
                    os9       I$Write         ; turn the cursor off
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Clear the whole screen. All registers are kept
_cls                pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      cls,pcr         ; point at the clear screen code
                    ldy       #1              ; it is one byte long
                    os9       I$Write         ; clear the screen
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Move the cursor to the top left corner. All registers are kept
_home               pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      home,pcr        ; point at the home code
                    ldy       #1              ; it is one byte long
                    os9       I$Write         ; move the cursor to the top left corner
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Insert a line at the cursor. A terminal that is not a window cannot
* do that, so renderall is set to have the whole screen redrawn. All
* registers are kept
_insline            tst       termcap         ; can the terminal insert a line
                    bne       @l2             ; branch if so
                    clr       <renderall      ; clear the flag so that the next step sets it
                    com       <renderall      ; ask for the whole screen to be redrawn
                    rts                       ; return without writing anything
@l2                 pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      insline,pcr     ; point at the insert line code
                    ldy       #2              ; it is two bytes long
                    os9       I$Write         ; insert a line at the cursor
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* Delete the line at the cursor. A terminal that is not a window
* cannot do that, so renderall is set to have the whole screen
* redrawn. All registers are kept
_delline            tst       termcap         ; can the terminal delete a line
                    bne       @l2             ; branch if so
                    clr       <renderall      ; clear the flag so that the next step sets it
                    com       <renderall      ; ask for the whole screen to be redrawn
                    rts                       ; return without writing anything
@l2                 pshs      a,b,x,y         ; save the registers
                    lda       #stdout         ; write to the screen
                    leax      delline,pcr     ; point at the delete line code
                    ldy       #2              ; it is two bytes long
                    os9       I$Write         ; delete the line at the cursor
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* normal end of the program: put the terminal options and the cursor
* back and exit with status 0
_exit               lbsr      _deinit         ; put the terminal back as it was
                    ldd       #0              ; status zero means no error
                    os9       F$Exit          ; end the program

* end the program because of an error. B is the error code, which
* becomes the exit status
_abort              lbsr      _deinit         ; put the terminal back and keep the error code
                    clra                      ; leave only the error code in D
                    os9       F$Exit          ; end the program with that status

* report the error in B on the bottom row, wait for the break key and
* draw the text again. Only path not found, memory full, read and
* write errors have a message; any other code ends the program through
* _abort. A is lost
_error              leax      errPNNF,pcr     ; assume the path name was not found
                    cmpb      #E$PNNF         ; is that the error
                    beq       @print          ; branch if so
                    leax      errMF,pcr       ; otherwise assume memory is full
                    cmpb      #E$MemFul       ; is that the error
                    beq       @print          ; branch if so
                    leax      errRF,pcr       ; otherwise assume a read failed
                    cmpb      #E$Read         ; is that the error
                    beq       @print          ; branch if so
                    leax      errWF,pcr       ; otherwise assume a write failed
                    cmpb      #E$Write        ; is that the error
                    beq       @print          ; branch if so
                    lbra      _abort          ; give up on any other error
@print              lbsr      _cls            ; clear the screen for the message
                    clra                      ; start at the left edge
                    ldb       <height+1       ; use the bottom row of the screen
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _strlen         ; measure the chosen message
                    tfr       d,y             ; its length is the write count
                    lda       #stdout         ; send it to the screen
                    os9       I$Write         ; show what went wrong
                    leax      errBreak,pcr    ; point at the press break prompt
                    lbsr      _strlen         ; measure the prompt
                    tfr       d,y             ; its length is the write count
                    lda       #stdout         ; send it to the screen
                    os9       I$Write         ; show the prompt after the message
                    clr       <sgn_code       ; forget any earlier signal
@loop               ldb       <sgn_code       ; look for a signal from the keyboard
                    cmpb      #S$Abort        ; was the break key pressed
                    bne       @loop           ; keep waiting if not
                    clr       <sgn_code       ; the signal has been dealt with
                    lbsr      _renderall      ; bring the text back
                    rts                       ; carry on editing

* show the help text until the break key is pressed, then draw the
* text again
_help               lbsr      _curoff         ; hide the cursor behind the help
                    lbsr      _cls            ; clear the screen for the help text
                    leax      msgHelp,pcr     ; point at the help text
                    lbsr      _strlen         ; measure it
                    tfr       d,y             ; its length is the write count
                    lda       #stdout         ; send it to the screen
                    os9       I$Write         ; show the help text
                    clr       <sgn_code       ; forget any earlier signal
@loop               lda       #stdin          ; read from the keyboard
                    ldy       #1              ; one key at a time
                    leax      key,u           ; into the key variable
                    os9       I$Read          ; wait for a key
                    ldb       <sgn_code       ; see if a signal arrived
                    cmpb      #S$Abort        ; was it the break key
                    bne       @loop           ; ignore every other key
                    clr       <sgn_code       ; the signal has been dealt with
                    lbsr      _renderall      ; bring the text back
                    rts                       ; carry on editing

* start the memory manager with all of the text memory free. The
* memory is a chain of chunks, each a 2 byte size word and its data.
* The size includes the word itself, bit 15 set means in use, and a
* size of 0 marks the end of the chain. X is lost
_meminit            ldx       <membuf         ; point at the start of the text memory
                    stx       <memstart       ; searches for space begin here
                    clr       ,x+             ; clear the high byte of the first size word
                    clr       ,x              ; a zero size marks the end of the chain
                    rts                       ; all of the memory is now free

* change the size of a chunk. X is the address of its data and D the
* new data size. The chunk shrinks in place, grows in place if it is
* the last one, and otherwise moves to a new chunk. Returns X the new
* data address with carry clear, or carry set and X as it was if
* memory is full. The other registers are kept
_mrealloc           pshs      a,b,y           ; save the size and the registers
                    leax      -2,x            ; step back to the size word of the chunk
                    addd      #2              ; allow for the size word itself
                    std       <malsize        ; keep the new chunk size
                    ldd       ,x              ; get the current size word
                    anda      #~$80           ; drop the in use bit
                    cmpd      <malsize        ; compare with the size wanted
                    lbeq      @end            ; nothing to do if they are the same
                    bcc       @split          ; branch if the chunk is to shrink
                    leay      d,x             ; point at the next chunk
                    ldy       ,y              ; get its size word
                    cmpy      #0              ; zero marks the end of the chain
                    beq       @endchain       ; branch if this chunk is last and can grow in place
                    tfr       x,y             ; keep the old chunk while another is found
                    ldx       <malsize        ; get the new chunk size
                    leax      -2,x            ; the allocator adds the size word itself
                    lbsr      _malloc         ; allocate a bigger chunk
                    bcs       @fail           ; branch if there is no room
                    subd      #2              ; count only the data in the old chunk
                    pshs      u,x,y           ; save the registers around the copy
                    leau      2,y             ; point at the old data
                    tfr       d,y             ; use its length as the counter
@loop               lda       ,u+             ; get a byte of the old data
                    sta       ,x+             ; put it in the new chunk
                    leay      -1,y            ; count it
                    bne       @loop           ; loop until all of it is moved
                    puls      u,x,y           ; recover both chunk addresses
                    exg       x,y             ; swap to the old chunk and keep the new
                    leax      2,x             ; step past its size word
                    lbsr      _mfree          ; free the old chunk
                    exg       x,y             ; return the new address
                    clra                      ; clear carry for success
                    lbra      @ret            ; leave with the new address
@split              ldd       ,x              ; get the current size word again
                    anda      #~$80           ; drop the in use bit
                    leay      d,x             ; point at the next chunk
                    ldd       ,y              ; is it the end of the chain
                    beq       @endchain       ; branch if so and move the end up
                    ldd       ,x              ; get the current size word again
                    anda      #~$80           ; drop the in use bit
                    subd      <malsize        ; work out how much is left over
                    cmpd      #8              ; is it enough for a chunk of its own
                    bmi       @end            ; leave the chunk as it is if not
                    std       <remsize        ; keep the size left over
                    ldd       <malsize        ; get the new chunk size
                    leay      d,x             ; point at where the spare part begins
                    ora       #$80            ; mark the chunk as in use
                    std       ,x              ; store its new size word
                    ldd       <remsize        ; get the size left over
                    std       ,y              ; make the spare part a free chunk
                    clra                      ; clear carry for success
                    bra       @end            ; return the same address
* the chunk is the last one, so set its size and put the end marker
* after it
@endchain           ldd       <malsize        ; get the new chunk size
                    leay      d,x             ; point at where the chunk will end
                    leay      2,y             ; allow for the end marker
                    cmpy      <himem          ; is that past the top of the memory
                    bcc       @outmem         ; branch if it does not fit
                    leay      -2,y            ; step back to the end marker
                    ora       #$80            ; mark the chunk as in use
                    std       ,x              ; store its new size word
                    clr       ,y+             ; write the high byte of the end marker
                    clr       ,y              ; and the low byte
                    bra       @end            ; return the same address
@fail               tfr       y,x             ; recover the old chunk
@outmem             comb                      ; set carry for failure
                    leax      2,x             ; step past the size word to the unchanged data
                    puls      a,b,y,pc        ; return the error
@end                clrb                      ; clear carry for success
                    leax      2,x             ; step past the size word to the data
@ret                puls      a,b,y,pc        ; return the address in X

* allocate memory, discarding the oldest undo records one at a time
* until there is room. X is the data size. Returns X the data address
* with carry clear, or X 0 and carry set if memory is full. The other
* registers are kept
_malloc             pshs      a,b,y           ; save the registers
                    tfr       x,y             ; keep the size for another try
@try                lbsr      __malloc        ; look for a free chunk
                    bcs       @memful         ; branch if there is none
                    puls      a,b,y,pc        ; return its address in X
@memful             ldd       <undoptr        ; is there an undo record to give up
                    beq       @error          ; branch if none is left
                    lbsr      _undo_del       ; discard the oldest undo record
                    tfr       y,x             ; get the size back
                    bra       @try            ; try again with the memory that freed
@error              comb                      ; set carry for failure
                    puls      a,b,y,pc        ; return with X zero

* allocate the first free chunk that is big enough, or add one at the
* end of the chain. The search starts at memstart. X is the data size.
* Returns X the data address with carry clear, or X 0 and carry set if
* there is no room. The other registers are kept
__malloc            pshs      a,b,y           ; save the registers
                    leax      2,x             ; allow for the size word
                    stx       <malsize        ; keep the chunk size wanted
                    ldx       <memstart       ; start at the first chunk to search
                    ldd       ,x              ; get its size word
@checkused          bita      #$80            ; is the chunk in use
                    beq       @computesiz     ; branch if it is free or the end marker
@nextchunk          ldd       ,x              ; get the size word again
                    anda      #~$80           ; drop the in use bit
                    leax      d,x             ; step to the next chunk
                    ldd       ,x              ; get its size word
                    bra       @checkused      ; see if that one is free
@computesiz         cmpd      #0              ; zero marks the end of the chain
                    beq       @endchain       ; branch if no free chunk was big enough
                    subd      <malsize        ; work out what would be left over
                    bmi       @nextchunk      ; branch if the chunk is too small
                    cmpd      #8              ; is the rest enough for a chunk of its own
                    bpl       @split          ; branch if so
                    ldd       ,x              ; otherwise take the whole chunk
                    ora       #$80            ; mark it as in use
                    sta       ,x              ; only the high byte changes
                    bra       @found          ; return this chunk
* the free chunk is bigger than needed by at least 8 bytes, so divide
* it
@split              std       <remsize        ; keep the size left over
                    ldd       <malsize        ; get the chunk size wanted
                    leay      d,x             ; point at where the spare part begins
                    ora       #$80            ; mark the chunk as in use
                    std       ,x              ; store its size word
                    ldd       <remsize        ; get the size left over
                    std       ,y              ; make the spare part a free chunk
                    bra       @found          ; return this chunk
* nothing free was big enough, so add a chunk at the end of the chain
@endchain           ldd       <malsize        ; get the chunk size wanted
                    leay      d,x             ; point at where the new chunk will end
                    leay      2,y             ; allow for the end marker
                    cmpy      <himem          ; is that past the top of the memory
                    bcc       @outmem         ; branch if it does not fit
                    leay      -2,y            ; step back to the end marker
                    clr       ,y+             ; write the high byte of the end marker
                    clr       ,y              ; and the low byte
                    ora       #$80            ; mark the chunk as in use
                    std       ,x              ; store its size word
                    bra       @found          ; return this chunk
@outmem             ldx       #0              ; no address to return
                    comb                      ; set carry for failure
                    bra       @end            ; leave with the error
@found              leax      2,x             ; step past the size word to the data
                    clra                      ; clear carry for success
@end                puls      a,b,y,pc        ; return the address in X

* free a chunk. X is the address of its data. It is joined with the
* next chunk if that is free too, but never with the one before. All
* registers are kept
_mfree              pshs      a,b,x,y         ; save the registers
                    leax      -2,x            ; step back to the size word
                    ldd       ,x              ; get the size word
                    anda      #~$80           ; drop the in use bit
                    std       ,x              ; the chunk is now free
                    leay      d,x             ; point at the next chunk
                    ldd       ,y              ; get its size word
                    bita      #$80            ; is the next chunk in use
                    bne       @end            ; branch if so as they cannot be joined
                    addd      ,x              ; add its size to this one
                    std       ,x              ; join the two into one free chunk
@end                puls      a,b,x,y,pc      ; restore the registers and return

* copy a block of memory. X is the target, Y the source and D the
* size, which must not be 0. All registers are kept
_memcpy             pshs      a,b,x,y         ; save the registers
@loop               pshs      a               ; save the high byte of the count
                    lda       ,y+             ; get a source byte
                    sta       ,x+             ; put it in the target
                    puls      a               ; recover the high byte of the count
                    subd      #1              ; count the byte
                    bne       @loop           ; loop until all are copied
                    puls      a,b,x,y,pc      ; restore the registers and return

* start the string manager with an empty list. Each string, one line
* of text, is a chunk holding +0 the previous string, +2 the next
* string, +4 the number of screen rows and +5 the text, which ends
* with a null. The room for text is worked out from the size of the
* chunk. Returns D 0, which _reset relies on
_strinit            ldd       #0              ; there is no first string yet
                    std       <strptr         ; empty the list
                    rts                       ; return with D still zero

* add an empty string to the end of the list. X is the text size with
* its null, and Y any string in the list, or 0 to start the list.
* Returns X the new string with carry clear, or X 0 and carry set if
* memory is full
_strapp             pshs      a,b,y           ; save the registers
                    leax      5,x             ; allow for the links and the row count
                    cmpy      #0              ; is there a previous string
                    beq       @first          ; branch if this is the first of all
@next               ldd       2,y             ; get the link to the next string
                    cmpd      #0              ; is there one
                    beq       @last           ; branch if this is the last string
                    tfr       d,y             ; move on to the next string
                    bra       @next           ; look for the end from there
@last               lbsr      _malloc         ; allocate the new string
                    bcs       @fail           ; branch if memory is full
                    stx       2,y             ; link the last string to it
                    sty       ,x              ; link it back to the last string
                    clr       2,x             ; nothing follows the new string
                    clr       3,x             ; clear the low byte of that link too
                    clr       4,x             ; no screen rows are counted yet
                    clr       5,x             ; the text is empty
                    puls      a,b,y,pc        ; return the new string in X
@first              lbsr      _malloc         ; allocate the first string
                    bcs       @fail           ; branch if memory is full
                    ldd       #0              ; zero for the empty fields
                    std       ,x              ; nothing comes before it
                    std       2,x             ; nothing comes after it
                    std       4,x             ; clear the row count and empty the text
                    stx       <strptr         ; the list starts here
                    puls      a,b,y,pc        ; return the new string in X
@fail               comb                      ; set carry for failure
                    ldx       #0              ; no string to return
                    puls      a,b,y,pc        ; return the error

* take a string out of the list but keep its memory and its own links,
* so that undo can put it back. X is the string. All registers are
* kept
_strdet             pshs      a,b,y           ; save the registers
                    ldy       ,x              ; get the previous string
                    ldd       2,x             ; get the next string
                    cmpy      #0              ; is there a previous string
                    beq       @first          ; branch if this is the first one
                    std       2,y             ; link the previous string to the next
                    exg       d,y             ; swap so that Y is the next string
                    cmpy      #0              ; is there a next string
                    beq       @free           ; branch if this was the last one
                    std       ,y              ; link the next string back to the previous
@free               puls      a,b,y,pc        ; return with the string still allocated
@first              std       <strptr         ; the list now starts at the next string
                    exg       d,y             ; swap so that Y is the next string
                    cmpy      #0              ; is there a next string
                    beq       @free           ; branch if the list is now empty
                    std       ,y              ; nothing comes before it now
                    bra       @free           ; all links are done

* take a string out of the list and free its memory. X is the string.
* All registers are kept
_strdel             pshs      a,b,y           ; save the registers
                    ldy       ,x              ; get the previous string
                    ldd       2,x             ; get the next string
                    cmpy      #0              ; is there a previous string
                    beq       @first          ; branch if this is the first one
                    std       2,y             ; link the previous string to the next
                    exg       d,y             ; swap so that Y is the next string
                    cmpy      #0              ; is there a next string
                    beq       @free           ; branch if this was the last one
                    std       ,y              ; link the next string back to the previous
@free               lbsr      _mfree          ; give the memory back
                    puls      a,b,y,pc        ; restore the registers and return
@first              std       <strptr         ; the list now starts at the next string
                    exg       d,y             ; swap so that Y is the next string
                    cmpy      #0              ; is there a next string
                    beq       @free           ; branch if the list is now empty
                    std       ,y              ; nothing comes before it now
                    bra       @free           ; go and free the string

* change the room for text in a string. X is the string and D the new
* text size with its null. The string may move, and the links of its
* neighbours are corrected. Returns X the string with carry clear, or
* carry set and X as it was if memory is full. Other pointers into the
* string are not corrected
_strres             pshs      a,b,y           ; save the registers
                    addd      #5              ; allow for the links and the row count
                    lbsr      _mrealloc       ; resize the chunk and perhaps move it
                    bcs       @error          ; branch if memory is full
                    ldy       ,x              ; get the previous string
                    beq       @first          ; branch if this is the first one
                    stx       2,y             ; link the previous string to the new address
@next               ldy       2,x             ; get the next string
                    beq       @last           ; branch if this is the last one
                    stx       ,y              ; link the next string back to the new address
@last               puls      a,b,y,pc        ; return the string in X
@first              stx       <strptr         ; the list now starts at the new address
                    bra       @next           ; go and fix the next string
@error              puls      a,b,y,pc        ; return with carry set and X unchanged

* measure a text. X is its first character. Returns D the length
* without the null. X is kept
_strlen             pshs      x               ; save the start of the text
                    ldd       #0              ; start counting from zero
@isnull             tst       ,x+             ; is this the closing null
                    beq       @null           ; branch if so
                    addd      #1              ; count the character
                    bra       @isnull         ; look at the next one
@null               puls      x,pc            ; return the length in D

* copy a text with its null. X is the target and Y the source. The
* room at the target is not checked. All registers are kept
_strcpy             pshs      a,x,y           ; save the registers
@loop               lda       ,y+             ; get a source character
                    sta       ,x+             ; put it in the target
                    bne       @loop           ; loop until the null has been copied
                    puls      a,x,y,pc        ; restore the registers and return

* count the screen rows that a text takes. X is its first character.
* The text ends at a carriage return or a null, and one that fills its
* last row exactly counts one row more. Returns D the number of rows.
* X and Y are kept
_strrows            pshs      x,y             ; save the registers
                    ldy       #1              ; every string takes at least one row
@wrap               ldb       <width+1        ; a full row of columns is left
@isnull             lda       ,x+             ; get the next character
                    beq       @null           ; branch at the end of the text
                    cmpa      #C$CR           ; is it the end of the line
                    beq       @null           ; branch if so
                    decb                      ; use up one column
                    bne       @isnull         ; loop until the row is full
                    leay      1,y             ; count another row
                    bra       @wrap           ; start again at its left edge
@null               tfr       y,d             ; return the number of rows in D
                    puls      x,y,pc          ; restore the registers and return

* insert an empty string into the list. X is the text size with its
* null and Y the string it goes after. Returns X the new string with
* carry clear, or X 0 and carry set if memory is full
_strins             pshs      a,b,y           ; save the registers
                    leax      5,x             ; allow for the links and the row count
                    lbsr      _malloc         ; allocate the new string
                    lbcs      @error          ; branch if memory is full
                    ldd       #0              ; zero for the empty fields
                    std       ,x              ; clear the previous link
                    std       2,x             ; clear the next link
                    std       4,x             ; clear the row count and empty the text
                    sty       ,x              ; link it back to the previous string
                    ldd       2,y             ; get the string that followed the previous one
                    stx       2,y             ; link the previous string to the new one
                    std       2,x             ; the old follower comes after the new string
                    beq       @last           ; branch if there was none
                    tfr       d,y             ; point at the old follower
                    stx       ,y              ; link it back to the new string
@last               lda       #1              ; it takes one row until it is counted
                    sta       4,x             ; store the row count
@error              puls      y,a,b,pc        ; return with carry set if there was no memory

* reset the editor to an empty text with no file name. All registers
* are kept
_reset              pshs      a,b,x,y         ; save the registers
                    ldd       #0              ; zero for the variables cleared below
                    lbsr      _meminit        ; empty the text memory
                    lbsr      _strinit        ; empty the string list and leave D zero
                    std       <curline        ; no current line
                    std       <scrlines       ; no screen lines yet
                    std       <undoptr        ; no undo records
                    std       <cx             ; put the cursor at the top left
                    clr       <tcx            ; forget the column the cursor aims for
                    clr       <renderall      ; no full redraw is wanted
                    clr       <undoflag       ; let edits be recorded for undo
                    ldd       #1              ; screen lines count from one
                    std       <scrline        ; show the text from its first line
                    clr       filename,u      ; no file name yet
                    clr       <filepath       ; no file is open
                    clr       <edited         ; nothing has been changed
                    puls      a,b,x,y,pc      ; restore the registers and return

* open the file named by the first parameter for reading, after
* resetting the editor. The name stays in filename and the path number
* in filepath. Returns with carry set if no name was given or the file
* did not open; the name is kept, so a file that is not there yet can
* be created by saving
_open               pshs      a,b,x,y         ; save the registers
                    lbsr      _reset          ; start with an empty text and no file name
                    ldd       argc,u          ; get the number of parameters
                    cmpd      #0              ; was a file name given
                    beq       @empty          ; branch if not
                    leax      filename,u      ; point at the file name buffer
                    ldy       args,u          ; point at the first parameter
                    lbsr      _strcpy         ; keep it as the file name
                    lda       #READ.          ; the file is only read for now
                    os9       I$Open          ; open the file
                    bcs       @error          ; branch if that failed
                    sta       <filepath       ; keep the path number
                    clra                      ; clear carry to report success
                    puls      a,b,x,y,pc      ; restore the registers and return
@error              lbsr      _error          ; show what went wrong
@empty              comb                      ; set carry as no file is open
                    puls      a,b,x,y,pc      ; restore the registers and return

* close the file if one is open and set filepath to zero, which stands
* for no file. An error from the close is ignored
_close              pshs      a,b,x,y         ; save the registers
                    lda       <filepath       ; get the path number of the file
                    beq       @end            ; branch if no file is open
                    os9       I$Close         ; close the file
                    clr       <filepath       ; no file is open now
@end                puls      a,b,x,y,pc      ; restore the registers and return

* handle a backspace found in the file: shorten the current string by
* one. The length in strlen includes the null, so the next character
* appended takes the place of the last one
@backspace          pshs      a,b             ; save the character and the count
                    ldd       <strlen         ; get the string length with its null
                    beq       @end            ; branch if it is already zero
                    subd      #1              ; one character less
                    std       <strlen         ; keep the new length
                    ldx       <curstr         ; point at the current string
                    leax      5,x             ; skip its header to the text
                    leax      d,x             ; point at the old null
                    clr       ,x              ; write a null there again
@end                puls      a,b,pc          ; restore the registers and return
* append the character in A to the current string while a file is
* read. Tabs become spaces, a backspace shortens the string, a
* carriage return is kept and other control characters are dropped
_appchar            cmpa      #$09            ; is it a tab
                    beq       @tab            ; branch if so
                    cmpa      #C$BSP          ; is it a backspace
                    beq       @backspace      ; branch if so
                    cmpa      #C$CR           ; is it a carriage return
                    beq       __appchar       ; branch if so as it is kept in the text
                    cmpa      #C$SPAC         ; is it another control character
                    bcc       __appchar       ; branch if not
                    rts                       ; drop the control character
* replace a tab with spaces up to the next tab stop. The stops are
* four columns apart
@tab                                          ; replace the tab with spaces
_tab                set       0               ; stack offset of the column within the tab stop
_stack              set       1               ; size of the local variables
                    pshs      a,b             ; save the character and the count
                    leas      -_stack,s       ; make room for the local variable
                    ldb       <strlen+1       ; get the low byte of the string length
                    decb                      ; leave out the null to get the column
                    andb      #$03            ; keep the column within the tab stop
                    stb       _tab,s          ; save it
                    ldb       #4              ; tab stops are four columns apart
                    subb      _tab,s          ; work out the spaces to the next one
                    lda       #C$SPAC         ; fill with spaces
@loop               bsr       __appchar       ; append one space
                    decb                      ; count it
                    bne       @loop           ; loop until the tab stop is reached
@skip               leas      _stack,s        ; drop the local variable
                    puls      a,b,pc          ; restore the registers and return

* append the character in A to the current string at curstr, making
* the string 32 bytes larger when its chunk is full. strlen includes
* the null and prevchar remembers the character. If there is no memory
* the character is dropped and carry is set
__appchar           pshs      a,b,x           ; save the registers
                    ldx       <curstr         ; point at the current string
                    ldd       -2,x            ; get the chunk size from in front of it
                    anda      #~$80           ; remove the in use bit
                    subd      #7              ; leave out the size word and the string header
                    cmpd      <strlen         ; is there room for one more character
                    bgt       @append         ; branch if so
                    addd      #32             ; ask for 32 bytes more
                    lbsr      _strres         ; make the string larger
                    bcs       @error          ; branch if there is no memory
                    stx       <curstr         ; keep the address as the string may have moved
                    std       <curlen         ; keep the new text size
@append             leax      5,x             ; point at the text
                    ldd       <strlen         ; get the length with its null
                    leax      d,x             ; point past the null
                    addd      #1              ; count the new character
                    std       <strlen         ; keep the new length
                    lda       ,s              ; get the character back
                    sta       <prevchar       ; remember it as the previous character
                    clrb                      ; a null follows it
                    std       -1,x            ; write both over the old null
@error              puls      a,b,x,pc        ; restore the registers and return

* read the open file into the chain of strings, one string for each
* line. A line ends at a carriage return or a line feed and is stored
* with a carriage return; a line feed after a carriage return is
* ignored. Errors are shown on the screen and the lines read so far
* stay in memory
_read               pshs      a,b,x,y         ; save the registers
                    ldy       #0              ; there is no string yet
                    sty       <curstr         ; so the first one starts the chain
                    clr       <prevchar       ; there is no previous character either
@read               lda       <filepath,u     ; get the path number of the file
                    ldb       #SS.EOF         ; ask about the end of file
                    os9       I$GetStt        ; is there more to read
                    lbcs      @eof            ; branch if not
                    ldy       #256            ; read up to 256 bytes
                    leax      readbuf,u       ; point at the read buffer
                    os9       I$Read          ; read the next part of the file
                    lbcs      @error          ; branch if that failed
                    cmpy      #0              ; was anything read
                    lbeq      @eof            ; branch if not
                    tfr       y,d             ; the low byte in B counts the bytes and zero means 256
                    leay      readbuf,u       ; point at the first byte read
* start a new line. New strings always go at the end of the used
* memory here, so memstart is moved up to the current chunk to keep
* the search for free memory short
@nextlin            ldx       #256            ; start each line with room for 256 characters
                    stx       <curlen         ; keep that as the text size
                    pshs      y               ; save the read position
                    ldy       <curstr         ; the new string goes after the current one
                    lbsr      _strapp         ; append an empty string for the line
                    puls      y               ; restore the read position
                    lbcs      @outmem         ; branch if there is no memory
                    stx       <curstr         ; make it the current string
                    leax      -2,x            ; point at its chunk header
                    stx       <memstart       ; search for free memory from here to save time
                    ldx       #1              ; an empty string is only a null
                    stx       <strlen         ; set the length to match
@loop               lda       ,y+             ; get the next byte of the file
                    cmpa      #C$LF           ; is it a line feed
                    beq       @checkcr        ; branch if so
                    cmpa      #C$CR           ; is it a carriage return
                    beq       @newline        ; branch if so
@continue           lbsr      _appchar        ; append the character to the line
@skip               decb                      ; count the byte
                    bne       @loop           ; loop until the buffer is used up
                    lda       <filepath       ; get the path number of the file
                    ldb       #SS.EOF         ; ask about the end of file
                    os9       I$GetStt        ; is there more to read
                    bcs       @eof            ; branch if not
                    ldy       #256            ; read up to 256 bytes
                    leax      readbuf,u       ; point at the read buffer
                    os9       I$Read          ; read the next part of the line
                    bcs       @error          ; branch if that failed
                    cmpy      #0              ; was anything read
                    lbeq      @eof            ; branch if not
                    tfr       y,d             ; the low byte in B counts the bytes
                    leay      readbuf,u       ; point at the first byte read
                    bra       @loop           ; carry on with the same line
@backspace                                    ; this label is not used
@newline            lbsr      _appchar        ; end the line with the carriage return
                    sta       <prevchar       ; remember it to spot a line feed after it
                    pshs      b               ; save the byte count
                    ldx       <curstr         ; point at the finished string
                    ldd       <strlen         ; get its length with the null
                    lbsr      _strres         ; give back the memory it does not need
                    puls      b               ; restore the byte count
                    decb                      ; count the byte
                    bne       @nextlin        ; start the next line if bytes are left
                    lbra      @read           ; otherwise read more of the file
* a line feed ends the line unless the previous character was a
* carriage return
@checkcr            sta       <curchar        ; keep the line feed as the current character
                    lda       <prevchar       ; get the character before it
                    cmpa      #C$CR           ; was it a carriage return
                    beq       @skip           ; branch if so as the line has already ended
                    lda       #C$CR           ; use a carriage return in place of the line feed
                    bra       @newline        ; end the line with it
@eof                ldx       <curstr         ; point at the last string
                    ldd       <strlen         ; get its length with the null
                    addd      #1              ; leave one byte to spare
                    lbsr      _strres         ; give back the memory it does not need
                    ldx       <membuf         ; get the start of the memory buffer
                    stx       <memstart       ; search for free memory from there again
                    puls      a,b,x,y,pc      ; restore the registers and return
@outmem             ldb       #E$MemFul       ; report that memory is full
@error              lbsr      _error          ; show what went wrong
                    puls      a,b,x,y,pc      ; restore the registers and return

* count the screen rows of every string. The count of each string goes
* to offset 4 of its header and the total to scrlines. If there is no
* text at all an empty string is added so that there is a line to edit
_cntlines           pshs      a,b,x,y         ; save the registers
                    ldx       #0              ; start from zero
                    stx       <scrlines       ; no screen lines are counted yet
                    ldy       <strptr         ; point at the first string
                    cmpy      #0              ; is there any text
                    beq       @last           ; branch if not
@next               pshs      y               ; save the string pointer
                    leay      5,y             ; point at its text
                    clr       <cntlin         ; this string has no rows yet
@wrap               ldx       <scrlines       ; get the total of screen lines
                    leax      1,x             ; one more line
                    stx       <scrlines       ; keep the new total
                    inc       <cntlin         ; the string takes one more row too
                    ldx       width,u         ; get the number of columns in a row
@count              ldb       ,y+             ; get the next character
                    beq       @endline        ; branch at the end of the string
                    cmpb      #C$CR           ; is it a carriage return
                    beq       @endline        ; branch if so as the line ends there
                    leax      -1,x            ; one column less in this row
                    beq       @wrap           ; branch if the row is full
                    bra       @count          ; go on along the row
@endline            puls      y               ; restore the string pointer
                    lda       <cntlin         ; get the number of rows
                    sta       4,y             ; keep it in the string header
                    ldd       2,y             ; get the next string
                    cmpd      #0              ; is there one
                    beq       @last           ; branch if not
                    tfr       d,y             ; make it the current string
                    bra       @next           ; count its rows
@last               ldd       <scrlines       ; get the total of screen lines
                    bne       @end            ; branch if there is some text
                    ldy       #0              ; there is no string to follow
                    ldx       #16             ; ask for a small string
                    lbsr      _strapp         ; insert an empty line to edit
                    lda       #1              ; it takes one row
                    sta       4,x             ; keep that in its header
@end                puls      a,b,x,y,pc      ; restore the registers and return

* ask for a file name on the bottom row and keep it in filename,
* ending in a carriage return. The question is repeated until
* something is typed. Returns with carry clear if there is a new name
* and carry set if the break key was pressed
_rename             pshs      a,b,x,y         ; save the registers
@repeat             clra                      ; start at the first column
                    ldb       <height+1       ; get the number of the bottom row
                    decb                      ; go to the row above it
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    ldb       <height+1       ; get the number of the bottom row
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    leax      msgRename,pcr   ; point at the file name prompt
                    lbsr      _strlen         ; get its length
                    tfr       d,y             ; the length is wanted in Y
                    lda       #stdout         ; write to the screen
                    os9       I$Write         ; show the prompt
                    leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; clear the echo flag
                    com       (PD.EKO-PD.OPT),x ; then invert it to turn echo on
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; let the user see the typing
                    clr       <sgn_code       ; forget any earlier signal
                    leax      readbuf,u       ; read into the read buffer
                    ldy       #128            ; allow up to 128 characters
                    lda       #stdin          ; read from the keyboard
                    os9       I$ReadLn        ; get the new name
                    ldb       <sgn_code       ; get the signal received if any
                    cmpb      #S$Abort        ; was it the break key
                    beq       @abort          ; branch if so
                    cmpy      #0              ; was nothing read
                    beq       @repeat         ; branch if so to ask again
                    cmpy      #1              ; was only a carriage return typed
                    beq       @repeat         ; branch if so to ask again
                    tfr       y,d             ; get the length with the carriage return
                    leax      filename,u      ; copy to the file name
                    leay      readbuf,u       ; copy from the read buffer
                    clr       d,y             ; put a null after the carriage return
                    lbsr      _memcpy         ; keep the name with its carriage return
@end                leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; turn echo off again
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; stop echoing the keys
                    lbsr      _renderall      ; draw the text again over the prompt
                    clr       <sgn_code       ; forget the signal and clear carry for success
                    puls      a,b,x,y,pc      ; restore the registers and return
@abort              leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; turn echo off again
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; stop echoing the keys
                    lbsr      _renderall      ; draw the text again over the prompt
                    clr       <sgn_code       ; forget the break signal
                    comb                      ; set carry as no name was given
                    puls      a,b,x,y,pc      ; restore the registers and return

* show the question at X on the bottom row and wait for one key.
* Returns with carry set if the answer is Y or y and carry clear for
* any other key or the break key
_confirm            pshs      a,b,x,y         ; save the registers
                    clra                      ; start at the first column
                    ldb       <height+1       ; get the number of the bottom row
                    decb                      ; go to the row above it
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    ldb       <height+1       ; get the number of the bottom row
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    lbsr      _strlen         ; get the length of the question
                    tfr       d,y             ; the length is wanted in Y
                    lda       #stdout         ; write to the screen
                    os9       I$Write         ; show the question
                    lda       #stdin          ; read from the keyboard
                    ldy       #1              ; one key is enough
                    leax      key,u           ; point at the key
                    os9       I$Read          ; wait for the answer
                    ldb       <sgn_code       ; get the signal received if any
                    cmpb      #S$Abort        ; was it the break key
                    beq       @cancel         ; branch if so as that means no
                    lda       <key            ; get the answer
                    cmpa      #'Y             ; is it a capital Y
                    beq       @exit           ; branch if so
                    cmpa      #'y             ; is it a small y
                    beq       @exit           ; branch if so
@cancel             lbsr      _renderall      ; draw the text again over the question
                    clr       <sgn_code       ; forget the signal and clear carry for no
                    puls      a,b,x,y,pc      ; restore the registers and return
@exit               clr       <sgn_code       ; forget any signal
                    comb                      ; set carry for yes
                    puls      a,b,x,y,pc      ; restore the registers and return

* save the text. Asks first, asks for a file name if there is none,
* deletes the old file, creates the new one and writes the strings in
* order. The edited flag is cleared once all are written
_save               pshs      a,b,x,y         ; save the registers
                    leax      msgSave,pcr     ; point at the save question
                    lbsr      _confirm        ; ask whether to save
                    lbcc      @end            ; branch if the answer is no
                    tst       filename,u      ; is there a file name
                    bne       @renamed        ; branch if so
                    lbsr      _rename         ; ask for one
                    lbcs      @end            ; branch if none was given
@renamed            clra                      ; start at the first column
                    ldb       <height+1       ; get the number of the bottom row
                    decb                      ; go to the row above it
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    ldb       <height+1       ; get the number of the bottom row
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    leax      msgSaving,pcr   ; point at the saving message
                    lbsr      _strlen         ; get its length
                    tfr       d,y             ; the length is wanted in Y
                    lda       #stdout         ; write to the screen
                    os9       I$Write         ; show the message
                    leax      filename,u      ; point at the file name
                    os9       I$Delete        ; delete the previous file and ignore any error
                    lda       #WRITE.         ; the new file is only written
                    ldb       #UPDAT.+PREAD.+PWRIT. ; let the owner read and write it and others too
                    leax      filename,u      ; point at the file name again
                    os9       I$Create        ; create the new file
                    bcs       @error          ; branch if that failed
                    sta       <filepath       ; keep the path number
                    ldy       <strptr         ; point at the first string
                    beq       @close          ; branch if there is no text
* write each string without its null
@next               pshs      y               ; save the string pointer
                    leax      5,y             ; point at its text
                    lbsr      _strlen         ; get the length without the null
                    tfr       d,y             ; the length is wanted in Y
                    lda       <filepath       ; get the path number of the file
                    os9       I$Write         ; write the line with its carriage return
                    lbcs      @error          ; branch if that failed
                    puls      y               ; restore the string pointer
                    ldy       2,y             ; point at the next string
                    bne       @next           ; loop until all are written
@close              lbsr      _close          ; close the file
                    clr       <edited         ; the text has no unsaved changes now
@end                lbsr      _renderall      ; draw the text again over the message
                    puls      a,b,x,y,pc      ; restore the registers and return
* a file error: close the file if it is open and report the error code
* in B
@error              pshs      b               ; save the error code
                    lbsr      _close          ; close the file if it is open
                    puls      b               ; restore the error code
                    lbsr      _error          ; show what went wrong
                    puls      a,b,x,y,pc      ; restore the registers and return

* ask for a line number on the bottom row and move that line to the
* top of the screen. The number counts screen rows, so a wrapped line
* counts more than once. Returns with carry set if the break key was
* pressed or there is no such line
_gotolin            pshs      a,b,x,y         ; save the registers
@repeat             clra                      ; start at the first column
                    ldb       <height+1       ; get the number of the bottom row
                    decb                      ; go to the row above it
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    ldb       <height+1       ; get the number of the bottom row
                    lbsr      _gotoxy         ; move the cursor there
                    lbsr      _clrlin         ; clear the row
                    leax      msgLineNo,pcr   ; point at the line number prompt
                    lbsr      _strlen         ; get its length
                    tfr       d,y             ; the length is wanted in Y
                    lda       #stdout         ; write to the screen
                    os9       I$Write         ; show the prompt
                    leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; clear the echo flag
                    com       (PD.EKO-PD.OPT),x ; then invert it to turn echo on
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; let the user see the typing
                    clr       <sgn_code       ; forget any earlier signal
                    leax      readbuf,u       ; read into the read buffer
                    ldy       #128            ; allow up to 128 characters
                    lda       #stdin          ; read from the keyboard
                    os9       I$ReadLn        ; get the line number
                    ldb       <sgn_code       ; get the signal received if any
                    cmpb      #S$Abort        ; was it the break key
                    beq       @abort          ; branch if so
                    cmpy      #0              ; was nothing read
                    beq       @repeat         ; branch if so to ask again
                    cmpy      #1              ; was only a carriage return typed
                    beq       @repeat         ; branch if so to ask again
                    ldd       #0              ; start from zero
                    std       <curline        ; clear the line number
                    leax      readbuf,u       ; point at the first digit
                    leay      -1,y            ; leave the carriage return out of the count
* convert the decimal digits at X to a number in curline, with the
* digit count in Y. The number is multiplied by ten a byte at a time
* and anything above 16 bits is lost. A character that is not a digit
* asks for the number again
@loop               lda       <curline        ; get the high byte of the number so far
                    ldb       #10             ; make room for a decimal digit
                    mul                       ; multiply the high byte
                    stb       <curline        ; keep only the low byte of the result
                    lda       <curline+1      ; get the low byte of the number so far
                    ldb       #10             ; make room for a decimal digit
                    mul                       ; multiply the low byte
                    clr       <curline+1      ; leave only the new high byte in the number
                    addd      <curline        ; add the two parts
                    std       <curline        ; keep the number times ten
                    clra                      ; clear the high byte for the digit
                    ldb       ,x+             ; get the next digit
                    subb      #'0             ; turn it into its value
                    cmpb      #10             ; is it a decimal digit
                    lbcc      @repeat         ; branch if not to ask again
                    addd      <curline        ; add the digit to the number
                    std       <curline        ; keep the new number
                    leay      -1,y            ; count the digit
                    bne       @loop           ; loop until all are used
                    ldd       <curline        ; get the finished number
                    beq       @abort          ; branch if it is zero as lines start at one
                    cmpd      <scrlines       ; compare it with the last screen line
                    beq       @go             ; branch if it is the last one
                    bcc       @abort          ; branch if it is past the end
@go                 std       <scrline        ; make it the top line of the screen
                    clr       <cx             ; put the cursor in the first column
                    clr       <cy             ; and on the top row
@end                leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; turn echo off again
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; stop echoing the keys
                    lbsr      _renderall      ; draw the text from the new line
                    clr       <sgn_code       ; forget the signal and clear carry for success
                    puls      a,b,x,y,pc      ; restore the registers and return
@abort              leax      optbuf,u        ; point at the path options
                    clr       (PD.EKO-PD.OPT),x ; turn echo off again
                    lda       #stdin          ; change the keyboard path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; stop echoing the keys
                    lbsr      _renderall      ; draw the text again over the prompt
                    clr       <sgn_code       ; forget the break signal
                    comb                      ; set carry as the line did not change
                    puls      a,b,x,y,pc      ; restore the registers and return

* draw rows of the text into the screen buffer; nothing is written to
* the terminal. A is the first row and B is one past the last. The
* rows are blanked first, then filled from the strings, each of which
* starts on a new row and wraps at the screen width. The row counting
* only works when B is one past the bottom row of the screen, or when
* a single row is drawn. All registers are kept
_scrdraw            pshs      a,b,x,y         ; save the caller registers

* offsets of the local variables in the stack frame. The columns and
* rows are counted down to zero
_col                set       0               ; frame offset of the columns left in this row
_row                set       2               ; frame offset of the rows left to draw
_curstr             set       4               ; frame offset of the string being drawn
_scrstart           set       6               ; frame offset of the start of the first row
_stack              set       8               ; size of the frame of local variables
                    leas      -_stack,s       ; make room for the local variables
                    pshs      a,b             ; keep a copy of both row numbers
                    ldx       <scrbuf         ; point at the screen buffer
                    ldb       <width+1        ; the number of columns
                    mul                       ; start row times the columns
                    leax      d,x             ; point at the start row in the buffer
                    ldb       1,s             ; the end row
                    subb      ,s              ; less the start row gives the rows to draw
                    lda       <width+1        ; the number of columns
                    mul                       ; the number of characters to clear
                    tfr       d,y             ; count them in Y
                    lda       #C$SPAC         ; blank the rows with spaces
@cls                sta       ,x+             ; store a space and move on
                    leay      -1,y            ; count the characters down
                    bne       @cls            ; loop until the rows are blank
                    puls      d               ; take back both row numbers
                    tfr       d,y             ; keep them in Y for later
                    ldb       <width+1        ; the number of columns
                    mul                       ; start row times the columns
                    ldx       <scrbuf         ; point at the screen buffer
                    leax      d,x             ; point at the start row in the buffer
                    stx       _scrstart,s     ; remember where the first row starts
                    tfr       y,d             ; recover both row numbers
                    ldx       <scrline        ; the file line shown on the top row
                    leax      a,x             ; add the start row to get its file line
                    lbsr      _gotoline       ; find the text that belongs on that row
                    sta       _row,s          ; hold the start row for the subtraction
                    subb      _row,s          ; end row less start row
                    stb       _row,s          ; that is how many rows to draw
                    ldb       <width+1        ; the number of columns
                    stb       _col,s          ; all of them are free in the first row
                    ldx       <topstr         ; the string that holds the first row
                    stx       _curstr,s       ; it is the string being drawn
                    ldx       <topptr         ; point at the text for the first row
                    ldy       _scrstart,s     ; point at its place in the screen buffer
@cont               lda       ,x+             ; get the next character of the text
                    beq       @nextstr        ; branch if the string has ended
                    cmpa      #C$CR           ; is it the carriage return
                    beq       @nextstr        ; branch if so as the line has ended
                    sta       ,y+             ; put the character in the screen buffer
                    dec       _col,s          ; one column fewer in this row
                    beq       @nextlin        ; branch if the row is full
                    bra       @cont           ; go and copy the next character
@nextlin            dec       _row,s          ; one row fewer to draw
                    beq       @end            ; branch if that was the last one
                    ldb       <width+1        ; the number of columns
                    stb       _col,s          ; the new row is empty
                    lda       <height+1       ; the last screen row
                    inca                      ; add one for the number of screen rows
                    suba      _row,s          ; less the rows still to draw gives this row
                    mul                       ; times the columns gives its offset
                    ldy       <scrbuf         ; point at the screen buffer
                    leay      d,y             ; point at the start of the new row
                    bra       @cont           ; carry on with the text
@nextstr            ldx       _curstr,s       ; the string just finished
                    ldx       2,x             ; follow its link to the next string
                    beq       @end            ; branch if there are no more strings
                    stx       _curstr,s       ; it is now the string being drawn
                    leax      5,x             ; point past the string header at the text
                    bra       @nextlin        ; start it on a new row
@end                leas      _stack,s        ; drop the local variables
                    puls      a,b,x,y,pc      ; restore the registers and return

* write rows of the screen buffer to the terminal at the current
* cursor position. A is the first row and B is one past the last. When
* the rows reach the bottom of the screen the last character is left
* out, because writing it would scroll the screen. Leaves the editor
* if the write fails
_render             pshs      a,b,x,y         ; save the row numbers and registers
                    ldx       <scrbuf         ; point at the screen buffer
                    ldb       <width+1        ; the number of columns
                    mul                       ; start row times the columns
                    leax      d,x             ; point at the first character to write
                    lda       1,s             ; the end row
                    suba      ,s              ; less the start row gives the rows to write
                    ldb       <width+1        ; the number of columns
                    mul                       ; the number of characters to write
                    tfr       d,y             ; that is the length for the write
                    lda       1,s             ; the end row again
                    cmpa      <height+1       ; does it reach the last screen row
                    bcs       @cont           ; branch if not
                    leay      -1,y            ; leave out the last character so the screen does not scroll
@cont               lda       #stdout         ; write to standard output
                    os9       I$Write         ; send the rows to the screen
                    lbcs      _abort          ; give up if that failed
                    puls      a,b,x,y,pc      ; restore the registers and return

* scroll the text up one row after the top line has moved on by one. A
* terminal with window support deletes its top row and only the last
* two rows are drawn: the one above the bottom is included because its
* last character was never written while it was the bottom row. Other
* terminals, or a pending request in renderall, get a full redraw
_renderdown         pshs      a,b             ; save the caller registers
                    tst       termcap         ; can the terminal scroll by itself
                    beq       @renderall      ; branch if not and redraw everything
                    tst       <renderall      ; has a full redraw been asked for
                    bne       @renderall      ; branch if so
                    lbsr      _curoff         ; hide the cursor while drawing
                    lbsr      _home           ; go to the top left corner
                    lbsr      _delline        ; delete the top row so the rest moves up
                    ldd       <height         ; column zero and the last screen row
                    decb                      ; start one row above it
                    lbsr      _gotoxy         ; put the cursor there
                    tfr       b,a             ; make that the start row
                    incb                      ; step to the last row
                    incb                      ; the end row is one past it
                    lbsr      _scrdraw        ; draw both rows in the buffer
                    lbsr      _render         ; write them to the screen
                    puls      a,b,pc          ; restore the registers and return
@renderall          lbsr      _renderall      ; redraw the whole screen
                    puls      a,b,pc          ; restore the registers and return

* redraw the whole screen from the line in scrline. If the file is
* shorter than the screen only its rows are written, and what is left
* below is erased. Clears the renderall request
_renderall          pshs      a,b             ; save the caller registers
                    clr       <renderall      ; this meets any request for a full redraw
                    lbsr      _curoff         ; hide the cursor while drawing
                    lbsr      _home           ; start at the top left corner
                    ldd       <height         ; start at row zero and get the last row
                    incb                      ; the end row is one past it
                    lbsr      _scrdraw        ; draw every row in the buffer
                    ldd       <scrlines       ; the number of screen lines in the file
                    cmpd      <height         ; do they fill the screen
                    bcs       @draw           ; branch if not and write only those rows
                    ldd       <height         ; otherwise write up to the last row
@draw               incb                      ; the end row is one past it
                    lbsr      _render         ; write the rows to the screen
                    lbsr      _clrlin         ; erase from there to the end of the screen
                    puls      a,b,pc          ; restore the registers and return

* scroll the text down one row after the top line has moved back by
* one. A terminal with window support inserts a row at the top and
* only that row is drawn. Other terminals, or a pending request in
* renderall, get a full redraw
_renderup           pshs      a,b             ; save the caller registers
                    tst       termcap         ; can the terminal scroll by itself
                    beq       @renderall      ; branch if not and redraw everything
                    tst       <renderall      ; has a full redraw been asked for
                    bne       @renderall      ; branch if so
                    lbsr      _curoff         ; hide the cursor while drawing
                    lbsr      _home           ; go to the top left corner
                    lbsr      _insline        ; insert a row there so the rest moves down
                    ldd       #$0001          ; only the top row needs drawing
                    lbsr      _scrdraw        ; draw it in the buffer
                    lbsr      _render         ; write it to the screen
                    puls      a,b,pc          ; restore the registers and return
@renderall          lbsr      _renderall      ; redraw the whole screen
                    puls      a,b,pc          ; restore the registers and return

* find the text shown on a screen line of the file. X is the line
* number, counted from 1 and with each wrapped row counted as a line.
* Sets topstr to the string that holds the line and topptr to the
* first character of the row in its text. Past the end of the file
* topstr is 0 and topptr is 5. Uses cntlin as scratch. All registers
* are kept
_gotoline           pshs      a,b,x,y         ; save the caller registers
                    stx       <cntlin         ; keep the screen line wanted
                    ldx       #0              ; no text found yet
                    ldy       <strptr         ; start at the first string
                    cmpy      #0              ; is there one at all
                    beq       @end            ; branch if not and return null pointers
                    ldd       #0              ; no screen lines counted yet
@next               addb      4,y             ; add the rows this string takes
                    adca      #0              ; carry into the high byte
                    cmpd      <cntlin         ; has the count reached the line wanted
                    bcc       @found          ; branch if so as it is in this string
                    leay      2,y             ; point at the link to the next string
                    ldy       ,y              ; follow it
                    beq       @last           ; branch if there are no more strings
                    bra       @next           ; go and count its rows
@found              subb      4,y             ; take the rows of this string off again
                    sbca      #0              ; borrow from the high byte
                    addd      #1              ; the screen line its first row is on
                    tfr       d,x             ; keep that while D is reloaded
                    ldd       <cntlin         ; get the line wanted
                    stx       <cntlin         ; store the first line of the string for the subtraction
                    subd      <cntlin         ; the number of rows into the string
                    leax      5,y             ; point past the string header at the text
@wrap               lda       <width+1        ; the number of columns
                    mul                       ; times the rows gives the offset of the row
                    leax      d,x             ; point at the text for that row
                    bra       @end            ; go and store the result
@last               leax      5,y             ; past the end so point past a null string
@end                stx       <topptr         ; store the text pointer for the row
                    sty       <topstr         ; store the string that holds it
                    puls      a,b,x,y,pc      ; restore the registers and return

* move the terminal cursor. A is the column and B is the row, both
* counted from 0. All registers are kept
_gotoxy             pshs      a,b,x,y         ; save the caller registers
                    leax      gotocmd,u       ; point at the cursor command buffer
                    addd      #$2020          ; the terminal wants both numbers offset by a space
                    std       1,x             ; store the column and row in the command
                    lda       #$02            ; the code that positions the cursor
                    sta       ,x              ; put it at the start of the command
                    lda       #stdout         ; write to standard output
                    ldy       #3              ; the command is three bytes long
                    os9       I$Write         ; move the cursor
                    puls      a,b,x,y,pc      ; restore the registers and return

* make the cursor position valid and find the text under it. Entered
* with the cursor row and column in cy and cx, where a column of -1
* means the cursor moved left past the start of the row. A column past
* the end of the text is pulled back to the end; moving off either
* side of a row goes to the row above or below, and the check starts
* again. Leaves topstr and topptr set for the cursor row
_setpos             pshs      a,b,x,y         ; save the caller registers
                    clra                      ; clear the high byte
                    ldb       <cy             ; the screen row of the cursor
                    addd      <scrline        ; add the file line on the top row
                    tfr       d,x             ; this is the file line of the cursor
                    lbsr      _gotoline       ; find its text
                    clra                      ; clear the high byte
                    ldb       <cx             ; the cursor column
                    cmpb      #-1             ; has it moved left past column zero
@rcheck             beq       @lcheck         ; branch if so
                    tfr       d,y             ; keep the column in Y
                    ldx       <topptr         ; point at the text of this row
                    lbsr      _strlen         ; count from there to the end of the string
                    std       <strlen         ; keep that length
                    leax      d,x             ; point at the end of the string
                    lda       -1,x            ; get its last character
                    cmpa      #C$CR           ; is it the carriage return
                    bne       @notenter       ; branch if not
                    ldd       <strlen         ; get the length again
                    subd      #1              ; the cursor may not pass the carriage return
                    std       <strlen         ; keep the shorter length
@notenter           ldd       <strlen         ; get the length the cursor is held to
                    ldx       <topptr         ; point at the text of this row
                    cmpy      <strlen         ; is the column inside the text
                    lbcs      @wrapdown       ; branch if so and check it against the screen width
                    cmpy      <width          ; is the column inside the row
                    bcc       @wrapdown       ; branch if not as it belongs on the next row
                    stb       <cx             ; put the cursor at the end of the text
                    puls      a,b,x,y,pc      ; restore the registers and return
@lcheck             clr       <cx             ; start from column zero
                    ldx       <topstr         ; the string the cursor is in
                    leax      5,x             ; point past the string header at the text
                    cmpx      <topptr         ; is this the first row of the string
                    bne       @wrapup         ; branch if not as the row above is the same string
                    clra                      ; clear the high byte
                    ldb       <cy             ; the screen row of the cursor
                    addd      <scrline        ; add the file line on the top row
                    cmpd      #1              ; is this the first line of the file
                    lbeq      @lreset         ; branch if so as there is nowhere to go
                    clra                      ; clears the high byte of the line number as well
                    subd      #1              ; the line above
                    tfr       d,x             ; pass it in X
                    lbsr      _gotoline       ; find its text
                    ldx       <topptr         ; point at its last row
                    lbsr      _strlen         ; get the length of that row
                    decb                      ; step back onto the carriage return
                    stb       <cx             ; put the cursor there
                    stb       <tcx            ; remember it as the wanted column
                    lbsr      _up             ; move the cursor up a row
                    puls      a,b,x,y         ; restore the registers
                    lbra      _setpos         ; check the new position
@lreset             clr       <cx             ; stay in column zero
                    clr       <tcx            ; and remember it as the wanted column
                    puls      a,b,x,y,pc      ; restore the registers and return
@wrapup             ldb       <width+1        ; the number of columns
                    decb                      ; the last column of the row
                    stb       <cx             ; put the cursor there
                    stb       <tcx            ; remember it as the wanted column
                    lbsr      _up             ; move the cursor up a row
                    puls      a,b,x,y         ; restore the registers
                    lbra      _setpos         ; check the new position
@wrapdown           cmpy      <width          ; is the column inside the row
                    lbcs      @end            ; branch if so as the position is good
                    clr       <cx             ; go to the start of the next row
                    clr       <tcx            ; remember it as the wanted column
                    lbsr      _down           ; move the cursor down a row
                    puls      a,b,x,y         ; restore the registers
                    lbra      _setpos         ; check the new position
@end                puls      a,b,x,y,pc      ; restore the registers and return

* the main loop of the editor: place the cursor, wait for a key and
* act on it. The loop ends when the break key sends its signal and the
* user agrees to lose any changes. Undo enters at _redo to replay a
* stored key and returns to the loop at _input
_navigate           pshs      a,b,x,y         ; save the caller registers
_input                                        ; undo comes back to the key loop here
@input              lbsr      _setpos         ; make the cursor position valid
@locate             ldd       <cx             ; get the cursor column and row
                    lbsr      _gotoxy         ; move the terminal cursor there
                    lbsr      _curon          ; show the cursor
                    lda       #stdin          ; read from standard input
                    ldy       #1              ; one key at a time
                    leax      key,u           ; point at the key variable
                    os9       I$Read          ; wait for a key
                    ldb       <sgn_code       ; get the last signal received
                    cmpb      #S$Abort        ; was it the break key
                    lbeq      @end            ; branch if so and leave the editor
_redo               lda       <key            ; get the key as undo enters here with its own
                    ifne      picothing       ; does the keyboard have its own editing keys
* these four keys exist only on the Pico-Thing keyboard
                    cmpa      #K$Home         ; is it the home key
                    bne       @endkey         ; branch if not
                    lbsr      _dohome         ; go to the start of the line
                    lbra      @input          ; wait for the next key
@endkey             cmpa      #K$End          ; is it the end key
                    bne       @pgup           ; branch if not
                    lbsr      _doend          ; go to the end of the line
                    lbra      @input          ; wait for the next key
@pgup               cmpa      #K$PgUp         ; is it the page up key
                    bne       @pgdn           ; branch if not
                    lbsr      _pageup         ; show the page above
                    lbra      @input          ; wait for the next key
@pgdn               cmpa      #K$PgDn         ; is it the page down key
                    bne       @up             ; branch if not
                    lbsr      _pagedown       ; show the page below
                    lbra      @input          ; wait for the next key
                    endc
@up                 cmpa      #K$Up           ; is it cursor up
                    bne       @down           ; branch if not
                    lbsr      _up             ; move up a row
                    lbra      @input          ; wait for the next key
@down               cmpa      #K$Down         ; is it cursor down
                    bne       @pageup         ; branch if not
                    lbsr      _down           ; move down a row
                    lbra      @input          ; wait for the next key
@pageup             cmpa      #K$ShiftUp      ; is it shift and up
                    bne       @pagedown       ; branch if not
                    lbsr      _pageup         ; show the page above
                    lbra      @input          ; wait for the next key
@pagedown           cmpa      #K$ShiftDown    ; is it shift and down
                    bne       @right          ; branch if not
                    lbsr      _pagedown       ; show the page below
                    lbra      @input          ; wait for the next key
@right              cmpa      #K$Right        ; is it cursor right
                    bne       @left           ; branch if not
                    lbsr      _right          ; move right a character
                    lbra      @input          ; wait for the next key
@left               cmpa      #K$Left         ; is it cursor left
                    bne       @backspace      ; branch if not
                    lbsr      _left           ; move left a character
                    lbra      @input          ; wait for the next key
@backspace                                    ; test for the keys that delete to the left
                    ifne      picothing       ; does the keyboard have a backspace key of its own
                    cmpa      #K$BSp          ; is it the backspace key
                    beq       @dobsp          ; branch if so
                    endc
                    cmpa      #K$ShiftLeft    ; is it shift and left
                    bne       @delete         ; branch if not
@dobsp              lbsr      _backspace      ; delete the character to the left
                    lbra      @input          ; wait for the next key
@delete                                       ; test for the keys that delete to the right
                    ifne      picothing       ; does the keyboard have a delete key of its own
                    cmpa      #K$Del          ; is it the delete key
                    beq       @dodel          ; branch if so
                    endc
                    cmpa      #K$ShiftRight   ; is it shift and right
                    bne       @enter          ; branch if not
* delete to the right is done by moving right and deleting to the
* left. If the cursor does not move it is at the end of the file and
* there is nothing to delete
@dodel              ldd       <cx             ; get the cursor column and row
                    pshs      a,b             ; keep them to compare
                    lbsr      _right          ; step over the character to delete
                    lbsr      _setpos         ; make the new position valid
                    puls      a,b             ; get the old column and row back
                    cmpd      <cx             ; did the cursor move
                    lbeq      @input          ; branch if not as there is nothing to delete
                    lbsr      _backspace      ; delete the character stepped over
                    lbra      @input          ; wait for the next key
@enter              cmpa      #C$CR           ; is it the enter key
                    bne       @char           ; branch if not
                    lbsr      _splitline      ; split the line at the cursor
                    lbra      @input          ; wait for the next key
@char               cmpa      #C$SPAC         ; is it a control key
                    blo       @ctrl_r         ; branch if so
                    ifne      picothing       ; does the keyboard have its own editing keys
* on the Pico-Thing the codes $80 to $9f are special keys, so only the
* pound sign among them is text
                    cmpa      #$80            ; is it below the special keys
                    blo       @insert         ; branch if so as it is text
                    cmpa      #$9f            ; is it above the special keys
                    bhi       @insert         ; branch if so as it is text
                    cmpa      #K$Pound        ; the pound sign is text too
                    lbne      @input          ; any other special key does nothing
@insert                                       ; the key is text
                    endc
                    lbsr      _inschar        ; insert the character at the cursor
                    lbra      @input          ; wait for the next key
@ctrl_r             cmpa      #K$CtrlR        ; is it the rename key
                    bne       @ctrl_s         ; branch if not
                    lbsr      _rename         ; ask for a new file name
                    lbra      @input          ; wait for the next key
@ctrl_s             cmpa      #K$CtrlS        ; is it the save key
                    bne       @ctrl_o         ; branch if not
                    lbsr      _save           ; save the file
                    lbra      @input          ; wait for the next key
@ctrl_o             cmpa      #K$CtrlO        ; is it the help key
                    bne       @ctrl_k         ; branch if not
                    lbsr      _help           ; show the help screen
                    lbra      @input          ; wait for the next key
@ctrl_k             cmpa      #K$CtrlK        ; is it the delete line key
                    bne       @ctrl_d         ; branch if not
                    lbsr      _killine        ; delete the line
                    lbra      @input          ; wait for the next key
@ctrl_d             cmpa      #K$CtrlD        ; is it the duplicate line key
                    bne       @ctrl_g         ; branch if not
                    lbsr      _dupline        ; duplicate the line
                    lbra      @input          ; wait for the next key
@ctrl_g             cmpa      #K$CtrlG        ; is it the go to line key
                    bne       @ctrl_u         ; branch if not
                    lbsr      _gotolin        ; ask for a line number and go there
                    lbra      @input          ; wait for the next key
@ctrl_u             cmpa      #K$CtrlU        ; is it the undo key
                    bne       @ctrl_left      ; branch if not
                    lbra      _undo_undo      ; undo the last change and return to the key loop
@ctrl_left          cmpa      #K$CtrlLeft     ; is it control and left
                    bne       @ctrl_right     ; branch if not
                    lbsr      _dohome         ; go to the start of the line
                    lbra      @input          ; wait for the next key
@ctrl_right         cmpa      #K$CtrlRight    ; is it control and right
                    bne       @continue       ; branch if not
                    lbsr      _doend          ; go to the end of the line
                    lbra      @input          ; wait for the next key
@continue           lbra      @input          ; ignore any other key
* the break key was pressed. Read and drop its character, then ask
* before leaving if there are unsaved changes
@end                lda       #stdin          ; read from standard input
                    ldy       #1              ; one character
                    leax      key,u           ; point at the key variable
                    os9       I$Read          ; swallow the break character
                    tst       <edited         ; has the text been changed
                    beq       @return         ; branch if not and leave at once
                    clr       <sgn_code       ; forget the break signal
                    leax      msgConfirm,pcr  ; point at the exit without saving question
                    lbsr      _confirm        ; ask it
                    lbcc      @input          ; carry on editing unless the answer is yes
@return             puls      a,b,x,y,pc      ; restore the registers and leave the editor

* cursor movement. These routines take nothing, change cx, cy and
* scrline, and redraw the screen if it has to scroll. tcx holds the
* column to go back to when moving up and down through shorter lines.
* _left can leave cx at -1, and _right can leave it at the screen
* width, for _setpos to correct
_execute                                      ; nothing refers to this label
_left               clra                      ; clear the high byte
                    ldb       <cx             ; get the cursor column
                    decb                      ; move left which may pass column zero
                    stb       <cx             ; store it for the position check to correct
                    stb       <tcx            ; remember it as the wanted column
                    lbra      @end            ; finished
* move right a character, or to the start of the next line from the
* end of the text
_right              clra                      ; clear the high byte
                    ldb       <cx             ; get the cursor column
                    tfr       d,y             ; keep it in Y
                    ldx       <topptr         ; point at the text of this row
                    lbsr      _strlen         ; count from there to the end of the string
                    std       <strlen         ; keep that length
                    beq       @notenter       ; branch if there is no text
                    leax      d,x             ; point at the end of the string
                    lda       -1,x            ; get its last character
                    cmpa      #C$CR           ; is it the carriage return
                    bne       @notenter       ; branch if not
                    ldd       <strlen         ; get the length again
                    subd      #1              ; the cursor may not pass the carriage return
                    std       <strlen         ; keep the shorter length
@notenter           ldd       <strlen         ; get the length the cursor is held to
                    ldx       <topptr         ; point at the text of this row
                    cmpy      <strlen         ; is the cursor at the end of the text
                    lbcc      _linedown       ; branch if so and go to the next line
                    tfr       y,d             ; get the column back
                    incb                      ; move right a character
                    stb       <cx             ; store the new column
                    stb       <tcx            ; remember it as the wanted column
                    lbra      @end            ; finished
* go to the start of the next line unless this is the last one
_linedown           clra                      ; clear the high byte
                    ldb       <cy             ; get the cursor row
                    incb                      ; the row below
                    addd      <scrline        ; add the file line on the top row
                    tfr       d,y             ; keep that line number
                    cmpy      <scrlines       ; is it past the end of the file
                    lbhi      @end            ; branch if so and stay here
                    clr       <cx             ; go to the start of the line
                    clr       <tcx            ; remember it as the wanted column
                    lbra      _down           ; move down a row
* show the page below, which overlaps this one by a row. Does nothing
* if the last line is already on the screen. The cursor stays on the
* same screen row
_pagedown           ldd       <scrline        ; the file line on the top row
                    addd      <height         ; move on by a screen less one row
                    cmpd      <scrlines       ; has that reached the last screen line
                    lbpl      @end            ; branch if so as the end is already on show
                    std       <scrline        ; it is the new top line
                    ldd       <scrlines       ; the number of screen lines in the file
                    subd      <height         ; less a screen gives the last full page
                    bcs       _top            ; branch if the file is shorter than the screen
                    addd      #1              ; allow one empty row below the text
                    cmpd      <scrline        ; would the new page leave more than that
                    bcs       _bottom         ; branch if so and show the last full page
                    lbsr      _renderall      ; redraw the whole screen
                    lbra      @end            ; finished
* show the page above, which overlaps this one by a row, stopping at
* the first line of the file
_pageup             ldd       <scrline        ; the file line on the top row
                    subd      <height         ; move back by a screen less one row
                    bcs       _top            ; branch if that passes the start of the file
                    std       <scrline        ; it is the new top line
                    lbsr      _renderall      ; redraw the whole screen
                    lbra      @end            ; finished
* show the first page of the file
_top                ldd       #1              ; the first line of the file
                    std       <scrline        ; put it on the top row
                    lbsr      _renderall      ; redraw the whole screen
                    lbra      @end            ; finished
* move down a row, keeping the wanted column, and scroll if the cursor
* is on the bottom row
_down               ldb       <tcx            ; the column the cursor should keep to
                    stb       <cx             ; go back to it
                    clra                      ; clear the high byte
                    ldb       <cy             ; get the cursor row
                    addd      <scrline        ; add the file line on the top row
                    cmpd      <scrlines       ; is this the last screen line
                    lbpl      @end            ; branch if so and stay here
                    clra                      ; clear the high byte
                    ldb       <cy             ; get the cursor row
                    incb                      ; the row below
                    cmpb      <height+1       ; is it below the last screen row
                    bgt       _godown         ; branch if so and scroll the screen
                    stb       <cy             ; move the cursor there
                    lbra      @end            ; finished
* show the last full page of the file
_bottom             ldd       <scrlines       ; the number of screen lines in the file
                    subd      <height         ; less the last screen row fills the screen
                    std       <scrline        ; put that line on the top row
                    lbsr      _renderall      ; redraw the whole screen
                    lbra      @end            ; finished
* scroll the text up a row with the cursor left on the bottom row
_godown             clra                      ; clear the high byte
                    ldb       <cy             ; get the cursor row
                    addd      <scrline        ; add the file line on the top row
                    cmpd      <scrlines       ; is this the last screen line
                    lbpl      @end            ; branch if so and stay here
                    ldd       scrline,u       ; the file line on the top row
                    addd      #1              ; the next line
                    std       scrline,u       ; put it on the top row
                    lbsr      _renderdown     ; scroll up and draw the bottom row
                    lbra      @end            ; finished
* move up a row, keeping the wanted column, and scroll if the cursor
* is on the top row
_up                 ldb       <tcx            ; the column the cursor should keep to
                    stb       <cx             ; go back to it
                    lda       <cy             ; get the cursor row
                    deca                      ; the row above
                    bmi       _goup           ; branch if it is above the screen
                    sta       <cy             ; move the cursor there
                    ldd       <scrline        ; get the top line but the result is not used
                    addd      <cy             ; add the row and wanted column as one word to no effect
                    lbra      @end            ; finished
* scroll the text down a row with the cursor left on the top row
_goup               ldd       <scrline        ; the file line on the top row
                    subd      #1              ; the line above
                    lbeq      @end            ; branch if there is none
                    std       <scrline        ; put it on the top row
                    lbsr      _renderup       ; scroll down and draw the top row
                    lbra      @end            ; finished
* the backspace key: delete the character before the cursor. The rts
* here is the common exit of the cursor movement routines above
_backspace          lbsr      __backspace     ; delete the character before the cursor
                    lbra      @end            ; and leave through the common exit
@end                rts                       ; return to the key loop

* delete the character before the cursor, or join the line to the one
* above when the cursor is at the start of a line. Nothing goes in or
* out and all registers are kept. Column zero of a wrapped row deletes
* the last character of the row above, and leaves the column at minus
* one for the cursor routine to put right
__backspace         pshs      a,b,x,y         ; save the registers
                    clr       <edited         ; start from a known value
                    com       <edited         ; and mark the text as changed
                    ldx       <topptr         ; point at the row under the cursor
                    lbeq      @end            ; branch if there is no text at all
                    lbsr      _strrows        ; count the rows from here to the end of the line
                    std       <cntlin         ; remember them to see if the count changes
                    ldx       <topptr         ; point at the row again
                    ldb       <cx             ; get the cursor column
                    beq       @isjoin         ; branch if at the left edge
                    decb                      ; step back one column
                    stb       <cx             ; make that the cursor column
                    stb       <tcx            ; and the column to keep when moving up or down
                    leax      b,x             ; point at the character to delete
@domove             lda       ,x              ; get the character that is going away
                    lbsr      _undo_push      ; an undo will type it again
@move               lda       1,x             ; get the character after it
                    sta       ,x+             ; and move it down by one
                    bne       @move           ; until the null has moved too
                    lbra      @count          ; then redraw what changed
@isjoin             ldy       <topstr         ; point at the string of this line
                    leay      5,y             ; skip its header
                    cmpy      <topptr         ; is this the first row of the line
                    beq       @joinline       ; branch if so to join it to the line above
                    lda       <cx             ; the column is zero here
                    deca                      ; wrap it to minus one
                    sta       <cx             ; which sends the cursor to the end of the row above
                    sta       <tcx            ; and the same for the column to keep
                    leax      -1,x            ; point at the last character of the row above
                    bra       @domove         ; and delete it in the same way
* join this line to the one above: make the string above big enough
* for both, take off its carriage return, append the text of this line
* and delete the string of this line
@joinline           ldx       <topstr         ; point at the string of this line
                    leax      5,x             ; skip its header
                    lbsr      _strlen         ; measure the whole line
                    std       <malsize        ; keep its length for the new size
                    ldd       <scrline        ; get the top row of the screen
                    addb      <cy             ; add the cursor row
                    adca      #0              ; carry into the high byte
                    cmpd      #1              ; is the cursor on the first row of the text
                    lbeq      @end            ; nothing to join to if so
                    clr       <renderall      ; start from a known value
                    com       <renderall      ; and ask for the whole screen to be redrawn
                    tst       <cy             ; is the cursor on the top row of the screen
                    bne       @ntop           ; branch if not
                    ldd       <scrline        ; get the top row number
                    subd      #1              ; scroll back by one row
                    std       <scrline        ; make that the new top row
                    inc       <cy             ; keep the cursor on the same line
                    lbsr      _setpos         ; find the row pointers again
@ntop               ldx       <topptr         ; point at the text of the joining line
                    ldy       <topstr         ; and at its string
                    stx       <delstr         ; remember where the text to append starts
                    ldd       <scrline        ; get the top row of the screen
                    dec       <cy             ; move the cursor up one row
                    addb      <cy             ; add the cursor row
                    adca      #0              ; carry into the high byte
                    tfr       d,x             ; pass it as the row number
                    lbsr      _gotoline       ; find the line above
                    ldx       <topptr         ; point at its last row
                    lbsr      _strlen         ; measure up to the end of the line
                    decb                      ; leave out the carriage return
                    stb       <cx             ; put the cursor where the lines meet
                    stb       <tcx            ; and keep that column
                    ldx       <topstr         ; point at the string of the line above
                    leax      5,x             ; skip its header
                    lbsr      _strlen         ; measure the whole line
                    addd      <malsize        ; add the length of the joining line
                    addd      #2              ; and some room for the null
                    ldx       <topstr         ; point at the string again
                    lbsr      _strres         ; make it big enough for both
                    lbcs      @error          ; branch if out of memory
                    stx       <curstr         ; it may have moved so appending uses the new address
                    leax      5,x             ; skip its header
                    lbsr      _strlen         ; measure the line above again
                    std       <strlen         ; this counts the null once the return is gone
                    leax      d,x             ; point past the last character
                    clr       -1,x            ; remove the carriage return
                    ldx       <delstr         ; point at the text to append
                    lda       #C$CR           ; an undo will press the enter key
                    lbsr      _undo_push      ; at the meeting point
@jmove              lda       ,x+             ; get the next character to append
                    beq       @endjoin        ; branch at the end of the line
                    lbsr      __appchar       ; add it to the line above
                    lbcs      @error          ; branch if out of memory
                    bra       @jmove          ; go back for the next one
@endjoin            ldd       <scrline        ; get the top row of the screen
                    addb      <cy             ; add the cursor row
                    adca      #0              ; carry into the high byte
                    tfr       d,x             ; pass it as the row number
                    lbsr      _gotoline       ; find the joined line where it now is
                    ldx       <topstr         ; load its string which is not used
                    tfr       y,x             ; point at the string that was joined
                    lbsr      _strdel         ; unlink it and free its memory
                    ldd       #0              ; no line has zero rows
                    std       <cntlin         ; so the count below always differs
* redraw after the change: from the cursor down when the line takes a
* different number of rows, otherwise only the rows of this line
@count              ldx       <topptr         ; point at the row under the cursor
                    lbsr      _strrows        ; count the rows from here to the end of the line
                    cmpd      <cntlin         ; is it the same as before
                    beq       @render         ; branch if only this line needs drawing
                    ldx       <topstr         ; point at the string of this line
                    leax      5,x             ; skip its header
                    lbsr      _strrows        ; count the rows of the whole line
                    stb       -1,x            ; store the count in the string header
                    clra                      ; the column is zero
                    ldb       <cy             ; get the cursor row
                    cmpb      <height+1       ; is it above the last row
                    bcc       @btm            ; branch if not
                    incb                      ; otherwise use the row below
@btm                lbsr      _gotoxy         ; move the terminal cursor there
                    lda       <cy             ; get the cursor row
                    beq       @top            ; branch if it is the top row
                    deca                      ; start drawing one row higher
                    ldb       <height+1       ; get the last row
                    incb                      ; draw up to and including it
                    lbsr      __cntlines      ; count the rows of all lines again
                    lbsr      _renderdel      ; draw the rows from here down
                    bra       @end            ; and leave
@render             lda       <cy             ; get the cursor row
                    beq       @top            ; branch if it is the top row
                    deca                      ; start drawing one row higher
                    inc       <cntlin+1       ; which makes one more row to draw
@top                tfr       a,b             ; copy the first row to draw
                    addb      <cntlin+1       ; add the number of rows to find the end
                    lbsr      __cntlines      ; count the rows of all lines again
                    lbsr      _renderdel      ; draw the rows that changed
@end                puls      a,b,x,y,pc      ; restore the registers and return
@error              ldb       #E$MemFul       ; prepare the memory full error
                    lbsr      _error          ; show it and wait for the break key
                    lbsr      __cntlines      ; count the rows of all lines again
                    puls      a,b,x,y,pc      ; restore the registers and return

* draw the rows from A up to but not including B. Rows past the bottom
* of the screen are cut off, and the whole screen is drawn if
* renderall is set. All registers are kept
_renderdel          pshs      a,b             ; save the first and last rows
                    tst       <renderall      ; was the whole screen asked for
                    bne       @renderall      ; branch if so
                    cmpa      <height+1       ; is the first row on the screen
                    blo       @aLower         ; branch if so
                    lda       <height+1       ; otherwise get the last row
                    deca                      ; and start one row above it
@aLower             cmpb      <height+1       ; is the end row on the screen
                    bls       @bLower         ; branch if so
                    ldb       <height+1       ; otherwise get the last row
                    incb                      ; and stop after it
@bLower             lbsr      _curoff         ; hide the cursor while drawing
                    pshs      a,b             ; save the range of rows
                    tfr       a,b             ; move the first row to the row register
                    clra                      ; start at the left edge
                    lbsr      _gotoxy         ; move the terminal cursor there
                    ldd       <height         ; get the last row with zero as the first
                    incb                      ; stop after the last row
                    lbsr      _scrdraw        ; lay out the whole screen in the buffer
                    puls      a,b             ; get the range of rows back
                    lbsr      _render         ; write only those rows to the terminal
                    puls      a,b,pc          ; restore the registers and return
@renderall          lbsr      _renderall      ; draw every row
                    puls      a,b,pc          ; restore the registers and return

* count the screen rows of every line and leave the total in scrlines.
* Only the lines which start near or on the screen are measured again,
* the others keep the count in their string header. cntlin is used as
* work space and all registers are kept
__cntlines          pshs      a,b,x,y         ; save the registers
                    ldd       <height         ; get the number of the last row
                    addd      #2              ; allow a margin of two rows
                    std       <cntlin         ; lines starting beyond this are not measured
                    ldx       #0              ; start at zero
                    stx       <scrlines       ; rows counted so far
                    ldy       <strptr         ; point at the first string
                    cmpy      #0              ; is there any text
                    beq       @last           ; branch if not
@next               leax      5,y             ; point at the text of this line
                    ldd       <scrlines       ; get the rows above this line
                    addd      #2              ; allow a margin of two rows
                    subd      <scrline        ; work out its distance from the top row
                    bcs       @nonvis         ; branch if it starts above the screen
                    cmpd      <cntlin         ; is it below the screen
                    bhi       @nonvis         ; branch if so and keep the old count
                    lbsr      _strrows        ; count the rows this line takes
                    clra                      ; the count fits in one byte
                    stb       4,y             ; store it in the string header
@nonvis             clra                      ; clear the high byte
                    ldb       4,y             ; get the row count of this line
                    addd      <scrlines       ; add the rows above it
                    std       <scrlines       ; that is the total so far
                    ldy       2,y             ; point at the next string
                    bne       @next           ; branch if there is one
@last               puls      a,b,x,y,pc      ; restore the registers and return

* the control K key: delete the line under the cursor. Its string is
* unlinked but not freed, so that an undo can put it back. The only
* line of the text is emptied instead
_killine            lda       #K$CtrlD        ; an undo of this puts the string back
                    lbsr      _undo_push      ; remember it with its position
                    clr       <edited         ; start from a known value
                    com       <edited         ; and mark the text as changed
                    ldx       <topstr         ; point at the string of this line
                    ldd       2,x             ; is there a line after it
                    beq       @last           ; branch if not
                    lbsr      _strdet         ; unlink the string but keep its memory
                    bra       @end            ; and redraw
@last               ldd       ,x              ; is there a line before it
                    beq       @first          ; branch if this is the only line
                    lbsr      _strdet         ; unlink the string but keep its memory
                    ldy       ,x              ; load the line before which is not used
                    lbsr      _up             ; move the cursor to the line above
                    bra       @end            ; and redraw
@first              leax      5,x             ; the only line stays so point at its text
                    ldd       #C$CR*256       ; make it a carriage return and a null
                    std       ,x              ; with nothing else in it
                    lda       #1              ; an empty line takes one row
                    sta       -1,x            ; store the count in the string header
* bring the cursor back to the last row of the text if it is now past
* the end, then redraw
@end                lbsr      __cntlines      ; count the rows of all lines again
                    ldd       <scrline        ; get the top row of the screen
                    addb      <cy             ; add the cursor row
                    adca      #0              ; carry into the high byte
                    cmpd      <scrlines       ; is the cursor still on the text
                    bcs       @update         ; branch if so
                    beq       @update         ; or on the last row
                    ldd       <scrlines       ; get the last row of the text
                    subd      <scrline        ; find its distance from the top row
                    cmpd      <height         ; is it on the screen
                    bcc       @reset          ; branch if not
                    stb       <cy             ; move the cursor to the last row of the text
                    bra       @update         ; and redraw
@reset              ldd       <scrlines       ; get the last row of the text
                    std       <scrline        ; make it the top row of the screen
                    clr       <cy             ; with the cursor on it
@update             lda       #0              ; draw from the top row
                    ldb       <height+1       ; get the last row of the screen
                    incb                      ; stop after it
                    lbsr      _renderdel      ; draw the rows
                    rts                       ; return to the key loop

* the control D key: insert a copy of the line under the cursor below
* it and move down to it
_dupline            lda       #K$CtrlK        ; an undo of this deletes the line
                    lbsr      _undo_push      ; remember it with its position
                    clr       <edited         ; start from a known value
                    com       <edited         ; and mark the text as changed
                    ldx       <topstr         ; point at the string of this line
                    leax      5,x             ; skip its header
                    lbsr      _strlen         ; measure the line
                    tfr       d,x             ; pass the length as the size
                    leax      1,x             ; make room for the null
                    ldy       <topstr         ; the new string goes after this one
                    lbsr      _strins         ; make and link the new string
                    lbcs      @error          ; branch if out of memory
                    lda       4,y             ; get the row count of this line
                    sta       4,x             ; the copy takes as many rows
                    leay      5,y             ; point at the text to copy
                    leax      5,x             ; and at the text of the new string
@loop               lda       ,y+             ; get the next character
                    sta       ,x+             ; store it in the copy
                    bne       @loop           ; until the null has been copied
                    lbsr      __cntlines      ; count the rows of all lines again
                    lbsr      _down           ; move the cursor down
                    lda       #0              ; draw from the top row
                    ldb       <height+1       ; get the last row of the screen
                    incb                      ; stop after it
                    lbsr      _renderdel      ; draw the rows
                    rts                       ; return to the key loop
@error              ldb       #E$MemFul       ; prepare the memory full error
                    lbsr      _error          ; show it and wait for the break key
                    lbsr      __cntlines      ; count the rows of all lines again
                    rts                       ; return to the key loop

* the enter key: split the line at the cursor. The text from the
* cursor on moves to a new string, with 16 bytes to spare
_splitline          lda       #K$ShiftRight   ; an undo of this deletes to the right
                    lbsr      _undo_push      ; remember it with its position
                    clr       <edited         ; start from a known value
                    com       <edited         ; and mark the text as changed
                    ldx       <topptr         ; point at the row under the cursor
                    ldb       <cx             ; get the cursor column
                    leax      b,x             ; point at the character under the cursor
                    lbsr      _strlen         ; measure the text that moves to the new line
                    addb      #16             ; leave room to type more
                    std       <malsize        ; save the size
                    tfr       d,x             ; pass it to make the string
                    ldy       <topstr         ; the new string goes after this one
                    lbsr      _strins         ; make and link the new string
                    lbcs      @error          ; branch if out of memory
                    ldb       <cx             ; get the cursor column
                    ldy       <topptr         ; point at the row under the cursor
                    leay      b,y             ; point at the text that moves
                    leax      5,x             ; and at the text of the new string
                    pshs      y               ; remember where the old line ends
@move               lda       ,y+             ; get the next character
                    beq       @endloop        ; branch at the end of the line
                    sta       ,x+             ; store it in the new line
                    bra       @move           ; go back for the next one
@endloop            puls      y               ; get back to where the old line ends
                    ldd       #C$CR*256       ; prepare a carriage return and a null
                    std       ,y              ; end the old line there
                    clr       ,x              ; end the new line too
                    lbsr      __cntlines      ; count the rows of all lines again
                    lda       <cy             ; get the row that was split
                    pshs      a               ; save it as the first row to draw
                    lbsr      _down           ; move the cursor down
                    clr       <cx             ; to the left edge of the new line
                    clr       <tcx            ; and keep that column
                    lbsr      _setpos         ; work out the new cursor position
                    ldd       <scrlines       ; get the number of rows in the text
                    cmpd      <height         ; do they fill the screen
                    bcc       @tobtm          ; branch if so
                    puls      a               ; get the first row to draw
                    bra       @draw           ; draw to the last row of the text
@tobtm              puls      a               ; get the first row to draw
                    ldb       <height+1       ; draw to the last row of the screen
@draw               incb                      ; stop after that row
                    lbsr      _renderdel      ; draw the rows
                    rts                       ; return to the key loop
@error              ldb       #E$MemFul       ; prepare the memory full error
                    lbsr      _error          ; show it and wait for the break key
@count              lbsr      __cntlines      ; count the rows of all lines again
                    rts                       ; return to the key loop

* insert the character in key at the cursor. The room left is the size
* of the memory chunk without the size word, string header and null.
* When there is none left the string is made bigger, and may move
_inschar            lda       #K$ShiftRight   ; an undo of this deletes to the right
                    lbsr      _undo_push      ; remember it with its position
                    lda       <key            ; get the key that was typed
                    clr       <edited         ; start from a known value
                    com       <edited         ; and mark the text as changed
                    sta       <curchar        ; keep the character to insert
                    ldx       <topstr         ; point at the string of this line
                    leax      5,x             ; skip its header
                    lbsr      _strrows        ; count the rows the line takes
                    stb       <currows        ; remember them to see if the count changes
                    lbsr      _strlen         ; measure the line
                    std       <strlen         ; save its length
                    ldd       -7,x            ; get the size word of the memory chunk
                    anda      #~$80           ; remove the in use bit
                    subd      #2              ; leave out the size word itself
                    std       <malsize        ; this is the size of the string
                    subd      #6              ; leave out the string header and the null
                    lbcs      @error          ; branch if the chunk is too small to be right
                    subd      <strlen         ; work out how much room is left
                    lbcs      @error          ; branch if the text is already too long
                    beq       @expand         ; branch if there is no room left
                    bra       @insert         ; insert the character
@expand             ldx       <topstr         ; point at the string of this line
                    ldd       <malsize        ; get its size
                    addd      #10             ; ask for some more
                    lbsr      _strres         ; make the string bigger
                    lbcs      @error          ; branch if out of memory
                    clra                      ; clear the high byte
                    ldb       <cy             ; get the cursor row
                    addd      <scrline        ; add the top row of the screen
                    tfr       d,x             ; pass it as the row number
                    lbsr      _gotoline       ; find the row again as the string may have moved
@insert             ldx       <topptr         ; point at the row under the cursor
                    ldb       <cx             ; get the cursor column
                    leax      b,x             ; point at the character under the cursor
                    tfr       x,y             ; search for the end from there
                    clrb                      ; no characters to move yet
@goend              incb                      ; count this one
                    lda       ,y+             ; get the next character
                    bne       @goend          ; until the null has been counted
@move               lda       ,-y             ; get a character starting from the null
                    sta       1,y             ; and move it up by one
                    decb                      ; one less to move
                    bne       @move           ; until there is a gap at the cursor
                    lda       <curchar        ; get the character to insert
                    sta       ,x              ; put it in the gap
                    lbsr      __cntlines      ; count the rows of all lines again
                    lbsr      _right          ; move the cursor past the new character
                    ldx       <topstr         ; point at the string of this line
                    leax      5,x             ; skip its header
                    lbsr      _strrows        ; count the rows it takes now
                    cmpb      <currows        ; is that as many as before
                    beq       @renderdel      ; branch if so
                    clr       <renderall      ; start from a known value
                    com       <renderall      ; and ask for the whole screen to be redrawn
@renderdel          ldx       <topptr         ; point at the row under the cursor
                    lbsr      _strrows        ; count the rows from here to the end of the line
                    lda       <cy             ; draw from the cursor row
                    addb      <cy             ; to the end of the line
                    lbsr      _renderdel      ; draw the rows
                    rts                       ; return to the key loop
@error              ldb       #E$MemFul       ; prepare the memory full error
                    lbsr      _error          ; show it and wait for the break key
                    rts                       ; return to the key loop

* the home key: go to the start of the line, which may be several rows
* up
_dohome             ldd       <topptr         ; point at the row under the cursor
                    subd      <topstr         ; get its distance from the start of the line
                    addd      #5              ; the ten extra bytes here do no harm
@loop               subd      <width          ; take off one row
                    beq       @same           ; branch if this is the first row
                    bcs       @same           ; and here too
                    pshs      a,b             ; save what is left
                    lbsr      _up             ; move the cursor up one row
                    puls      a,b             ; get back what is left
                    bra       @loop           ; go on to the row above
@same               clr       <cx             ; go to the left edge
                    clr       <tcx            ; and keep that column
                    lbsr      _setpos         ; work out the new cursor position
                    lbsr      _renderall      ; draw every row
                    rts                       ; return to the key loop

* the end key: go to the carriage return at the end of the line, which
* may be several rows down
_doend              lbsr      brkpnt          ; call the empty routine kept for a breakpoint
                    ldx       <topptr         ; point at the row under the cursor
                    lbsr      _strlen         ; measure up to the end of the line
@loop               subd      <width          ; take off one row
                    beq       @same           ; branch if this is the last row
                    bcs       @same           ; and here too
                    pshs      a,b             ; save what is left
                    lbsr      _down           ; move the cursor down one row
                    puls      a,b             ; get back what is left
                    bra       @loop           ; go on to the row below
@same               addd      <width          ; get back the length of the last row
                    decb                      ; stop on the carriage return
                    stb       <cx             ; put the cursor there
                    stb       <tcx            ; and keep that column
                    lbsr      _setpos         ; work out the new cursor position
                    lbsr      _renderall      ; draw every row
                    rts                       ; return to the key loop

* remember a change so that it can be undone. A is the key which
* undoes it when typed at the same place, or the code of control D for
* a deleted line whose string must be linked in again. The item goes
* on the end of the undo list with the cursor position, top row and
* string. When undoflag is set the change is itself an undo, so
* nothing is stored and the flag is cleared. All registers are kept
_undo_push          tst       <undoflag       ; is this change itself an undo
                    lbne      @skip           ; branch if so as it is not remembered
                    pshs      a,b,x,y,u       ; save the registers
                    ldx       <undoptr        ; get the oldest undo item
                    beq       @first          ; branch if there are none
@loop               ldy       2,x             ; get the item after this one
                    beq       @last           ; branch if this is the newest
                    tfr       y,x             ; move on to it
                    bra       @loop           ; and look again
@last               tfr       x,y             ; keep the newest item
                    ldx       #sizeof{undo_item} ; ask for the size of an undo item
                    lbsr      _malloc         ; allocate it and drop old items if memory is short
                    lbcs      @error          ; branch if out of memory
                    stx       2,y             ; link it after the newest item
                    sty       ,x              ; and link back to that item
                    clr       2,x             ; nothing comes after the new one
                    clr       3,x             ; in either byte
                    bra       @set            ; now fill it in
@first              ldx       #sizeof{undo_item} ; ask for the size of an undo item
                    lbsr      _malloc         ; allocate the first one
                    lbcs      @error          ; branch if out of memory
                    stx       <undoptr        ; it is the oldest item
                    ldy       #0              ; and there are no others
                    sty       ,x              ; so nothing comes before it
                    sty       2,x             ; or after it
@set                sta       undo_item.key,x ; store the key that undoes the change
                    ldd       <cx             ; get the cursor column and row
                    std       undo_item.cx,x  ; store them both
                    ldd       <topstr         ; get the string of the current line
                    std       undo_item.topstr,x ; store it to put a deleted line back
                    ldd       <scrline        ; get the top row of the screen
                    std       undo_item.scrline,x ; store it to show the same place
                    puls      a,b,x,y,u,pc    ; restore the registers and return
@error              ldb       #E$MemFul       ; prepare the memory full error
                    lbsr      _error          ; show it and wait for the break key
                    puls      a,b,x,y,u,pc    ; restore the registers and return
@skip               clr       <undoflag       ; the next change is remembered again
                    rts                       ; return without an item

* take the newest item off the undo list. X returns the item, or zero
* if there is none. Its memory is already free but the contents are
* intact until the next allocation. D and Y are changed
_undo_pop           ldx       <undoptr        ; get the oldest undo item
                    beq       @end            ; branch if there are none
@next               ldd       2,x             ; get the item after this one
                    beq       @last           ; branch if this is the newest
                    tfr       d,x             ; move on to it
                    bra       @next           ; and look again
@last               ldd       #0              ; prepare an empty link
                    ldy       ,x              ; get the item before the newest
                    beq       @first          ; branch if there is none
                    std       2,y             ; that item is now the newest
                    bra       @pop            ; and free the old one
@first              std       <undoptr        ; the undo list is now empty
@pop                lbsr      _mfree          ; free the item but leave its contents alone
@end                rts                       ; return with the item or zero

* drop the oldest undo item to gain memory, and free the string if it
* holds a deleted line. All registers are kept
_undo_del           pshs      a,b,x,y         ; save the registers
                    ldx       <undoptr        ; get the oldest undo item
                    cmpx      #0              ; is there one
                    beq       @end            ; branch if not
                    ldd       #0              ; prepare an empty link
                    std       <undoptr        ; the list is empty if this was the only item
                    lbsr      _mfree          ; free the item but leave its contents alone
                    ldy       2,x             ; get the item after it
                    beq       @last           ; branch if there is none
                    ldd       #0              ; prepare an empty link
                    std       ,y              ; nothing comes before that item now
                    sty       <undoptr        ; so it is the oldest
@last               lda       undo_item.key,x ; get the key of the item that was dropped
                    cmpa      #K$CtrlD        ; does it hold a deleted line
                    bne       @end            ; branch if not
                    ldx       undo_item.topstr,x ; point at the string of the deleted line
                    lbsr      _mfree          ; free it as it cannot come back now
@end                puls      a,b,x,y,pc      ; restore the registers and return

* the control U key: undo the newest change, then go back to the key
* loop. A deleted line is linked in again at its old place. Any other
* change is undone by typing the key stored with it at the old cursor
* position
_undo_undo          lbsr      _undo_pop       ; take the newest item off the list
                    cmpx      #0              ; was there one
                    beq       @end            ; branch if there is nothing to undo
                    lda       undo_item.key,x ; get the key that undoes the change
                    cmpa      #K$CtrlD        ; is it the mark of a deleted line
                    bne       @dokey          ; branch if not as the key is typed instead
                    clr       undo_item.key,x ; clear the key in the item
                    ldd       undo_item.cx,x  ; get the cursor column and row of that time
                    std       <cx             ; put the cursor back there
                    ldd       undo_item.scrline,x ; get the top row of that time
                    std       <scrline        ; make it the top row again
                    addb      <cy             ; add the cursor row
                    adca      #0              ; carry into the high byte
                    exg       d,x             ; pass the row number and keep the item pointer
                    lbsr      _gotoline       ; find the line that is there now
                    exg       d,x             ; get the item pointer back
                    ldx       undo_item.topstr,x ; point at the string of the deleted line
                    ldd       ,x              ; did it have a line before it
                    beq       @first          ; branch if it was the first line
                    ldd       2,x             ; did it have a line after it
                    beq       @last           ; branch if it was the last line
                    ldy       <topstr         ; point at the line that took its place
                    ldy       ,y              ; and then at the line before that
                    ldd       2,y             ; get the line that follows
                    std       2,x             ; it comes after the deleted line again
                    sty       ,x              ; and the line before comes before it
                    stx       2,y             ; which now leads to the deleted line
                    ldy       2,x             ; point at the line that follows
                    stx       ,y              ; and link it back to the deleted line
* show the text with the deleted line back in it
@refr               clr       <renderall      ; start from a known value
                    com       <renderall      ; and ask for the whole screen to be redrawn
                    lbsr      __cntlines      ; count the rows of all lines again
                    exg       x,d             ; swap the registers to no effect
                    lbsr      _setpos         ; work out the cursor position
                    lbsr      _renderall      ; draw every row
@end                lbra      _input          ; go back to wait for a key
* the deleted line was the last one, so link it after the last string
@last               ldy       <strptr         ; start from the first string
@next               ldd       2,y             ; get the string after this one
                    beq       @found          ; branch if this is the last
                    tfr       d,y             ; move on to it
                    bra       @next           ; and look again
@found              stx       2,y             ; link the deleted line after it
                    sty       ,x              ; and link back to it
                    bra       @refr           ; redraw the screen
* the deleted line was the first one, so link it before the first
* string
@first              ldy       <strptr         ; point at the first string
                    sty       2,x             ; it comes after the deleted line again
                    stx       ,y              ; and links back to it
                    stx       <strptr         ; the deleted line is the first string again
                    bra       @refr           ; redraw the screen
* undo the change by typing its key
@dokey              clr       <renderall      ; start from a known value
                    com       <renderall      ; and ask for the whole screen to be redrawn
                    ldd       undo_item.cx,x  ; get the cursor column and row of that time
                    std       <cx             ; put the cursor back there
                    ldd       undo_item.scrline,x ; get the top row of that time
                    std       <scrline        ; make it the top row again
                    exg       x,d             ; keep the item pointer
                    lbsr      _setpos         ; work out the cursor position
                    exg       x,d             ; get the item pointer back
                    lda       undo_item.key,x ; get the key that undoes the change
                    sta       <key            ; act as if it had been typed
                    clr       <undoflag       ; start from a known value
                    com       <undoflag       ; so that this change is not remembered
                    lbra      _redo           ; go and carry out the key

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
