********************************************************************
* Help - Show help
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      2003/01/21  Boisy G. Pitre
*
*   7      2003/05/30  Rodney V. Hamilton
* Fixed showlist partial line bug, do auto list.

                    nam       Help
                    ttl       Show help

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

COLWIDTH            set       10              ; the width of one column in the list of subjects

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       7

                    mod       eom,name,tylg,atrv,start,size ; module header

* the module name and edition
name                fcs       /Help/          ; the module name
                    fcb       edition         ; the edition number

                    org       0               ; the data area

* the data area
exitvec             rmb       2               ; where to go when the last subject has been shown
ncols               rmb       1               ; the number of columns that fit on the screen
colcopy             rmb       1               ; the number of columns still free in this row
bufptr              rmb       2               ; the next free position in the row
path                rmb       1               ; the path to the help file
same                rmb       1               ; the number of characters that matched
prmptr              rmb       2               ; the subject being looked up
prmend              rmb       2               ; the end of the list of subjects
length              rmb       2               ; the length of the subject
colbuff             rmb       128             ; one row of the list of subjects
userbuf             rmb       128             ; the line typed by the user
parbuff             rmb       256             ; the subjects, each ended by a zero byte
filbuff             rmb       256             ; the current line of the help file
stack               rmb       350             ; room for the stack
size                equ       .               ; the size of the data area

* no subject was given, so ask for some until the user presses ESC.
* From here on exitvec leads back to the question instead of ending
* the program
askuser             leax      askusr2,pcr     ; come back to the question after each answer
                    stx       <exitvec        ; save that
                    leax      prompt1,pcr     ; point at the text that says how to leave
                    lda       #1              ; write to standard output
                    ldy       #128            ; the most that can be written
                    os9       I$WritLn        ; write the text

* show the names of all the subjects in columns. This is done at the
* start and whenever the user presses ENTER alone
showlist            lda       #1              ; write to standard output
                    leax      >avail,pcr      ; point at the heading
                    ldy       #128            ; the most that can be written
                    os9       I$WritLn        ; write the heading
                    lbsr      seek0           ; go back to the start of the help file
                    bra       resetcl         ; start the first row

* the row is full, or the file has ended with part of a row. End the
* row at Y and write it
doeol               sty       <bufptr         ; save the end of the row
                    lda       #C$CR           ; a carriage return
                    sta       ,y              ; end the row
                    leax      colbuff,u       ; point at the start of the row
                    lda       #1              ; write to standard output
                    ldy       #128            ; the most that can be written
                    os9       I$WritLn        ; write the row
resetcl             lda       <ncols          ; all the columns are free again
                    sta       <colcopy        ; save the count
                    leax      colbuff,u       ; point at the start of the row
                    stx       <bufptr         ; start with an empty row
readlp              lbsr      readlin         ; get the next line of the help file
                    bcc       readlp2         ; branch if there is one
                    lda       <colcopy        ; at the end so see how many columns are free
                    cmpa      <ncols          ; is there part of a row to write
                    blt       doeol           ; branch if so

* ask for subjects. The answer is handled in the same way as the
* parameters of the command
askusr2             leax      prompt2,pcr     ; point at the question
                    lda       #1              ; write to standard output
                    ldy       #prompt2l       ; the length of the question
                    os9       I$Write         ; write the question
                    clra                      ; read from standard input
                    ldy       #127            ; the most to read
                    leax      userbuf,u       ; point at the answer buffer
                    os9       I$ReadLn        ; read the answer
                    lbcs      exiteof         ; leave at the end of the file or on an error
                    lda       ,x              ; get the first character
                    cmpa      #C$CR           ; is the answer empty
                    beq       showlist        ; branch if so to show the list again
                    lbsr      seek0           ; go back to the start of the help file
                    lbra      entrya          ; look up the subjects, with their length in Y

* a line of the help file that starts with @ holds the name of a
* subject. Copy the name to the row and count its characters on the
* stack
readlp2             leax      filbuff,u       ; point at the line
                    lda       ,x+             ; get the first character
                    cmpa      #'@             ; is this the name of a subject
                    bne       readlp          ; branch if not to try the next line
                    ldy       <bufptr         ; the place for the name
strcpy              clra                      ; clear the high byte of the count
                    clrb                      ; clear the low byte
                    pshs      d               ; keep the count on the stack
strc0               lda       ,x+             ; get the next character of the name
                    cmpa      #C$SPAC         ; is this the end of the name
                    ble       strc1           ; branch if so
                    sta       ,y+             ; add it to the row
                    ldd       ,s              ; get the count
                    addd      #1              ; count the character
                    std       ,s              ; save the count
                    bra       strc0           ; do the next character

* fill the column with spaces, unless it is the last in the row. A
* name as wide as the column gets one space
strc1               puls      d               ; get the length of the name
                    dec       <colcopy        ; one column fewer is free
                    beq       doeol           ; branch if the row is full
                    cmpb      #COLWIDTH       ; does the name fill the column
                    bge       onesp           ; branch if so
                    pshs      b               ; save the length
                    ldb       #COLWIDTH       ; the width of the column
                    subb      ,s+             ; the number of spaces to add
                    fcb       $8C             ; the opcode of cmpx to skip the next instruction
onesp               ldb       #1              ; add one space
                    lda       #C$SPAC         ; a space
spacelp             sta       ,y+             ; add it to the row
                    decb                      ; one space fewer to go
                    bne       spacelp         ; loop until the column is full
                    sty       <bufptr         ; save the place for the next name
                    bra       readlp          ; get the next line

* the program entry. X points at the parameters and D holds their
* length. Work out how many columns fit on the screen
start               pshs      d,x,y           ; save the parameters
                    lda       #8              ; the number of columns if the screen size is not known
                    sta       <ncols          ; save it
                    lda       #1              ; ask about standard output
                    ldb       #SS.ScSiz       ; the screen size call
                    os9       I$GetStt        ; get the number of characters in a line in X
                    bcs       start2          ; branch if the device does not know
                    cmpx      #9              ; is there room for one column only
                    ble       start1          ; branch if so with 1 in A
                    tfr       x,d             ; get the width in B
                    clra                      ; no columns so far
Div10               subb      #COLWIDTH       ; take off one column
                    bcs       start1          ; branch if that was too much
                    inca                      ; count the column
                    bra       Div10           ; take off another

start1              sta       <ncols          ; save the number of columns
start2              leax      exit,pcr        ; end the program after the last subject
                    stx       <exitvec        ; save that
                    puls      d,x,y           ; get the parameters
                    tfr       d,y             ; the length of the parameters

* open the help file. With no parameters go and ask for a subject
open                pshs      x               ; save the parameters
                    leax      helpfile,pcr    ; point at the name of the help file
                    lda       #READ.          ; open it for reading
                    os9       I$Open          ; open the help file
                    puls      x               ; point at the parameters again
                    bcs       exit            ; exit with the error if there is no help file
                    sta       <path           ; save the path number
                    cmpy      #1              ; is there only a carriage return
                    lbeq      askuser         ; branch if so to ask for subjects

* copy the subjects from X to parbuff, with a zero byte in place of
* each space and of the carriage return. Y holds the length of the
* line
entrya              pshs      u               ; save the start of the data area
                    leau      parbuff,u       ; point at the place for the copy
entry0              lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space between subjects
                    beq       entry1          ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       nocr            ; branch if not to copy it
entry1              clra                      ; end the subject with a zero byte
nocr                sta       ,u+             ; add it to the copy
                    leay      -1,y            ; one character fewer to go
                    bne       entry0          ; loop until the whole line is copied
                    clr       ,u              ; put one more zero byte at the end
                    tfr       u,y             ; hold the end in Y
                    puls      u               ; point at the data area again
                    sty       <prmend         ; save the end of the subjects
                    leax      parbuff,u       ; point at the first subject
                    stx       <prmptr         ; look that one up first

* find the length of the subject at X. A zero byte here means there
* was more than one space, so step over it
entry2              lda       ,x              ; get the first character
                    bne       strlen          ; branch if there is a subject
                    leax      1,x             ; step over the zero byte
                    bra       rered2          ; see if there is another subject

strlen              pshs      x               ; save the start of the subject
                    ldy       #0              ; no characters so far
strl0               lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is this the end of the subject
                    ble       strl1           ; branch if so
                    leay      1,y             ; count the character
                    bra       strl0           ; do the next character

strl1               puls      x               ; point at the start of the subject again
                    sty       <length         ; save the length

* look through the help file for the subject and show its text. Any
* read error other than the end of the file is not noticed here, and
* the old line is compared again
reread              bsr       readlin         ; get the next line of the help file
                    bcc       rered0          ; branch if there is one
                    cmpb      #E$EOF          ; was it the end of the file
                    lbeq      unknown         ; branch if so as there is no such subject
rered0              bsr       compare         ; is this the name of the subject
                    beq       reread          ; branch if not to try the next line
                    bsr       print           ; show the text of the subject
                    bcc       rered1          ; branch if there was no error
                    cmpb      #E$EOF          ; is the error number below the one for the end of the file
                    bcs       exit            ; exit with the error if so
rered1              ldd       <length         ; the length of the subject
                    ldx       prmptr          ; point at the subject
                    leax      d,x             ; step over it
                    leax      1,x             ; step over the zero byte

* go on with the next subject at X. After the last one leave through
* exitvec, which ends the program or asks another question
rered2              clrb                      ; no error
                    cmpx      <prmend         ; is there another subject
                    blt       rered25         ; branch if so
                    jmp       [exitvec,u]     ; all done

rered25             stx       <prmptr         ; look that one up next
rered3              lbsr      seek0           ; go back to the start of the help file
                    bra       entry2          ; look up the subject

* leave the program. Reaching the end of the input is how the user
* normally leaves
exiteof             cmpb      #E$EOF          ; was it the end of the file
                    bne       exit            ; exit with the error if not
exitok              clrb                      ; no error
exit                os9       F$Exit          ; end the program

* read the next line of the help file into filbuff. Returns with carry
* set and the error in B if that fails. Keeps X and Y
readlin             pshs      x,y             ; save the registers
                    lda       <path           ; the path to the help file
                    ldy       #256            ; the most to read
                    leax      filbuff,u       ; point at the line buffer
                    os9       I$ReadLn        ; read a line
                    puls      x,y,pc          ; return with the state of the read in carry

* show the lines of the help file up to the next subject or the end of
* the file, then an empty line. X points at filbuff from the second
* line on, but for the first line it still points at the subject, so
* that line is always shown
print               pshs      x,y,a           ; save the registers
print2              bsr       readlin         ; get the next line
                    bcs       printout        ; branch at the end of the file
print3              lda       ,x              ; get the first character
                    cmpa      #'@             ; is this the name of the next subject
                    beq       printout        ; branch if so as the text has ended
                    lda       #1              ; write to standard output
                    leax      filbuff,u       ; point at the line
                    ldy       #256            ; the most that can be written
                    os9       I$WritLn        ; write the line
                    bra       print2          ; do the next line

printout            lda       #1              ; write to standard output
                    leax      return,pcr      ; point at a carriage return
                    ldy       #256            ; the most that can be written
                    os9       I$WritLn        ; write an empty line
                    puls      x,y,a,pc        ; return with the state of that write in carry

* compare the subject at prmptr with the line in filbuff, taking small
* and capital letters as the same. Returns with the zero flag clear if
* the line is the name of the subject and set if not. Keeps X and Y
compare             pshs      x,y             ; save the registers
                    clr       <same           ; no characters match so far
                    leay      filbuff,u       ; point at the line
                    lda       ,y+             ; get the first character
                    cmpa      #'@             ; does it start the name of a subject
                    bne       comp2           ; branch if not
                    ldx       prmptr          ; point at the subject
comp0               lda       ,x+             ; get the next character of the subject
                    beq       comp1           ; branch if that was all of it
                    ldb       ,y+             ; get the next character of the line
                    anda      #$DF            ; make the first one a capital
                    andb      #$DF            ; make the second one a capital
                    pshs      a               ; put the first on the stack to compare it
                    cmpb      ,s+             ; are they the same
                    bne       comp2           ; branch if not
                    inc       <same           ; count the match
                    bra       comp0           ; do the next character

comp1               lda       ,y              ; get the next character of the line
                    cmpa      #C$CR           ; does the name end here as well
                    bne       comp2           ; branch if not as it is a longer name
                    tst       <same           ; set the flags from the number of matches
                    puls      x,y,pc          ; return with the zero flag clear

comp2               clr       <same           ; set the zero flag to say that they differ
                    puls      x,y,pc          ; return with the zero flag set

* the subject is not in the help file. Say so and go on with the next
* one
unknown             ldx       prmptr          ; point at the subject
                    lda       #1              ; write to standard output
                    ldy       <length         ; the length of the subject
                    os9       I$Write         ; write the subject
                    bcs       exit            ; exit with the error if that failed
                    leax      unkmsg,pcr      ; point at the rest of the message
                    ldy       #unkmsgl        ; the length of the message
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the message
                    lbcs      exit            ; exit with the error if that failed
                    ldx       prmptr          ; point at the subject
                    ldd       <length         ; the length of the subject
                    leax      d,x             ; step over it
                    leax      1,x             ; step over the zero byte
                    clrb                      ; no error
                    cmpx      prmend          ; is there another subject
                    blt       unk2            ; branch if so
                    jmp       [exitvec,u]     ; all done

unk2                stx       <prmptr         ; look that one up next
                    bsr       seek0           ; go back to the start of the help file
                    lbra      entry2          ; look up the subject

* go back to the start of the help file. Keeps X and U
seek0               pshs      x,u             ; save the registers
                    lda       <path           ; the path to the help file
                    ldx       #0              ; the high half of the position
                    ldu       #0              ; the low half of the position
                    os9       I$Seek          ; go to the start of the file
                    puls      x,u,pc          ; return to the caller

* the name of the help file and the messages
helpfile            fcc       "/DD/SYS/helpmsg" ; the name of the help file
                    fcb       0               ; end the name
unkmsg              fcc       /: no help available/ ; follows a subject that was not found
return              fcb       C$CR            ; end the message and used alone as an empty line
unkmsgl             equ       *-unkmsg        ; the length of the message
prompt1             fcc       /Hit [ESC] to exit/ ; shown before the first question
                    fcb       C$CR            ; end the line
prompt2             fcc       /What Subject(s)? / ; the question
prompt2l            equ       *-prompt2       ; the length of the question
avail               fcc       /Help available on:/ ; the heading of the list of subjects
                    fcb       C$CR            ; end the line

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
