********************************************************************
* Edit - Line editor
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Edit
                    ttl       Line editor

* Disassembled 02/07/05 22:33:05 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       3

ModuleBase          mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* paths. Each is a pair: the path number and then a byte that is
* nonzero while the path is open, and code loads or compares both at
* once as a word. The second pair of pairs belongs to the buffer in
* use and is kept in its header while another buffer is in use
inpath              rmb       1               ; path to the file being edited
inopen              rmb       1               ; nonzero when there is a file being edited
outpath             rmb       1               ; path to the file the text goes out to
outopen             rmb       1               ; nonzero when there is an output file
readpath            rmb       1               ; path this buffer reads lines from
readopen            rmb       1               ; nonzero while that path has more to read
writepath           rmb       1               ; path this buffer writes lines to
writeopen           rmb       1               ; nonzero while that path is open

* single paths. Commands come from standard input and output goes to
* standard output
macropath           rmb       1               ; path LOAD and SAVE use for the macro file
                    rmb       1               ; never used here
cmdpath             rmb       1               ; path the command lines are read from
msgpath             rmb       1               ; path all the output is written to

* three addresses. The start routine sets them and an extra module can
* replace them
entryvec            rmb       2               ; address of the entry table for extra modules
readlinevec         rmb       2               ; address of the routine that reads a command line
searchvec           rmb       2               ; address of the routine that searches for a string

* the data area, then the workspace. Buffers and macros lie one after
* another from workstart with no gaps, and the buffer in use is always
* the last, so textend is also the end of all the text. A header is 11
* bytes: length in bytes including the header, offset of the edit
* pointer from the header, B for a buffer or M for a macro, number,
* then the read pair and the write pair of paths. Text follows it
dataarea            rmb       2               ; address of this data area for when U is lost
workstart           rmb       2               ; address of the first buffer in the workspace
bufhead             rmb       2               ; address of the header of the buffer in use
textstart           rmb       2               ; address of the first character in that buffer
editptr             rmb       2               ; address of the character at the edit pointer
textend             rmb       2               ; address just past the last text in the workspace
memend              rmb       2               ; address just past the memory the editor owns

* a count of three bytes of the lines written to the output file.
* Nothing here clears it or shows it
linesouthigh        rmb       1               ; high byte of the count of lines written
linesout            rmb       2               ; low two bytes of that count

* state of the command being run
running             rmb       1               ; nonzero until a signal asks for a break
otherbuf            rmb       2               ; number of the secondary buffer
promptletter        rmb       1               ; letter E or M shown before the colon in the prompt

* where the running commands come from. The parameter stack grows down
* on U. A command sees its saved S at 0, its return address at 2, its
* parameter count at 4 and its last parameter at 5, with the one
* before that at 7. The first parameter, usually the repeat count, is
* always just below the address in paramframe, and the frame of the
* macro that holds the command starts at that address
paramframe          rmb       2               ; parameter stack level before this command
varnames            rmb       2               ; address of the variable names of the macro running
cmdend              rmb       2               ; address just past the commands being run
savedother          rmb       2               ; secondary buffer number kept while a macro is open

* the column set by the A command. It lasts to the end of the line of
* commands
anchored            rmb       1               ; nonzero when a search must match at one column
anchorcol           rmb       2               ; column number a match must start at

* renaming at the end of the edit. The first word is the address of
* the original name on the command line and later of its copy in the
* rename command
oldname             rmb       4               ; address of the original file name with two spare bytes
usescratch          rmb       1               ; nonzero when a scratch file replaces the original

* flags for the command loop. Zero is off. The verify flags are 0 or 1
* while macrodepth is 255 at the prompt, 0 for a typed line and one
* more for each macro called
indenting           rmb       1               ; nonzero to indent each line listed by three spaces
cmdletter           rmb       1               ; first character of the command being run
failtold            rmb       1               ; nonzero when the failure has been reported
skipdepth           rmb       1               ; count of brackets opened while skipping commands
leaving             rmb       1               ; nonzero while S or F skips to the closing bracket
skipelse            rmb       1               ; nonzero while a colon skips to the closing bracket
failed              rmb       1               ; nonzero when the last test or command failed
verifying           rmb       1               ; nonzero when output is to be shown
savedverify         rmb       1               ; copy of that setting while output is forced on
verifyset           rmb       1               ; setting made by V that each command line starts with
macrodepth          rmb       1               ; zero for a typed line and one or more inside macros
paramcount          rmb       1               ; number of parameters read for the command

* the loop stack grows down by four bytes for each open bracket: the
* times round so far, then the address of the first command in the
* loop
loopfloor           rmb       2               ; loop stack level when this macro started
loopptr             rmb       2               ; address of the innermost loop entry
loopbase            rmb       2               ; address of the empty loop stack which is never read
looplimit           rmb       2               ; lowest address the loop stack may reach

* lists of command tables. An entry is four bytes: the address of a
* table and the address its routine offsets count from. A zero address
* ends the list. Each list has 30 bytes, room for seven entries and
* the end mark, for extra modules to add to
tableptr            rmb       2               ; table list entry being searched
shorttable          rmb       2               ; address of the short command table
shortbase           rmb       2               ; module address its routine offsets count from
shortnext           rmb       4               ; next table and module or zero to end the list
                    rmb       22              ; room for the tables of other modules
longtable           rmb       2               ; address of the long command table
longbase            rmb       2               ; module address its routine offsets count from
longnext            rmb       4               ; next table and module or zero to end the list
                    rmb       22              ; room for the tables of other modules

* routines of extra modules to call before the editor ends, two bytes
* each up to a zero. 68 bytes lie between here and the next variable
* used, but nothing here shows how many of them belong to the list
cleanuplist         rmb       68              ; addresses of routines to call at the end or zero

* scratch for the routine that rotates the text between the edit
* pointer and the end in place
heldchar            rmb       2               ; character lifted out to start a cycle and a spare byte
rotcount            rmb       2               ; number of characters to move to the end
rotstep             rmb       2               ; distance from each place to the one that fills it
rotwrap             rmb       2               ; address from which the step wraps round
cyclestart          rmb       2               ; address where the present cycle began
                    rmb       32              ; never used here

* the rename command, 128 bytes: the word RENAME and a space, the
* scratch file with its directory, a space, the original name and a
* carriage return
renamecmd           rmb       7               ; the word RENAME and a space
renameparams        rmb       121             ; names given to RENAME starting with the scratch file

* the command line and three stacks. 128 bytes at most are read for
* the line, and the parameter stack grows down towards it from the
* loop stack. The loop stack grows down from the machine stack, and
* the machine stack from the workspace. Only the loop stack is checked
* for overflow
cmdline             rmb       255             ; command line then the parameter stack growing down
loopstack           rmb       40              ; loop stack of ten entries of four bytes
stackarea           rmb       384             ; machine stack growing down from the workspace
workarea            rmb       2049            ; one spare byte then the least workspace of 2048
size                equ       .               ; size of the data area

* module name and edition
name                fcs       /Edit/          ; module name
                    fcb       edition         ; edition number

                    fcc       "(C)1981Microware" ; copyright notice

* entry points for extra modules. The address of this table is kept in
* entryvec. The first byte is 1, and the long branches follow it at
* three byte steps from offset 1
EntryTable          fcb       $01             ; version of this table
                    lbra      CommandLoop     ; read and run the next command line

                    lbra      MoveTailToCursor ; bring characters from the end to the edit pointer

                    lbra      RotateText      ; move characters at the edit pointer to the end

                    lbra      InsertText      ; insert a string at the edit pointer

                    lbra      DeleteText      ; delete characters at the edit pointer

                    lbra      FindBuffer      ; find a buffer by number

                    lbra      NewRecord       ; make a new buffer

                    lbra      OpenRecord      ; switch to another buffer

                    lbra      CloseRecord     ; close the buffer in use

                    lbra      FindMacro       ; find a macro by name

                    lbra      MatchName       ; compare two names

                    lbra      ParseNumber     ; read a number from the command

                    lbra      PrintDecimal    ; write a number in decimal

                    lbra      PrintText       ; write characters as a listing

                    lbra      CopyBytes       ; copy characters

                    lbra      GoToColumn      ; find a column in the line

* signal intercept routine. U is the data area. Clears running, which
* the command loop and the listing routine test
BreakHandler        lda       #$00            ; any signal counts as a break
                    sta       <running,u      ; tell the command loop to stop
                    rti                       ; return to what was interrupted

* read a line of commands through the pointer in <readlinevec, which
* an extension module may replace
ReadCommand         ldx       <readlinevec    ; point at the routine that reads commands
                    jmp       ,x              ; let it return to the caller

* print the prompt, the letter in <promptletter and a colon, and read
* up to 128 characters into the command line buffer at cmdline. End of
* file is treated as the Q command and any other error is reported
PromptReadLine      lda       <promptletter   ; get the letter of the prompt
                    lbsr      PrintChar       ; print it
                    lda       #':             ; the prompt ends with a colon
                    lbsr      PrintChar       ; print that too
                    ldx       <dataarea       ; point at the data area
                    leax      >cmdline,x      ; point at the command line buffer
                    lda       <cmdpath        ; read from standard input
                    ldy       #$0080          ; read no more than 128 characters
                    os9       I$ReadLn        ; read a line of commands
                    bcc       PromptReadDone  ; branch if it was read
                    cmpb      #E$EOF          ; at end of file
                    lbeq      CmdQuit         ; branch if so to quit
                    lbra      SystemErr       ; report any other error

PromptReadDone      rts                       ; return with the line in the buffer

* print the whole of the line that holds the position in X. All
* registers are kept
PrintWholeLine      pshs      x,b,a           ; save the length and the position
                    lbsr      FindLineStart   ; move back to the start of the line
                    bsr       PrintLine       ; print the line
                    puls      pc,x,b,a        ; restore the registers and return

* print the line at X up to and including its carriage return. D and X
* are kept
PrintLine           pshs      b,a             ; save the registers
                    lbsr      LineLength      ; measure the line at X
                    bsr       PrintText       ; print that many characters
                    puls      pc,b,a          ; restore the registers and return

* print D bytes of text at X. When <indenting is set three spaces go
* in front of every line. A carriage return is added if the text does
* not end with one. Printing stops if break is pressed. All registers
* are kept
PrintText           pshs      y,x,b,a         ; save the registers
                    cmpd      #$0000          ; is there anything to print
                    beq       PrintTextDone   ; branch if not
                    leay      d,x             ; find the end of the text
                    pshs      y               ; keep it on the stack
PrintIndent         tst       <indenting      ; are lines to be indented
                    beq       PrintTextLoop   ; branch if not
                    lda       #C$SPAC         ; indent with spaces
                    bsr       PrintChar       ; print the first
                    bsr       PrintChar       ; print the second
                    bsr       PrintChar       ; print the third
PrintTextLoop       tst       <running        ; has the user pressed break
                    beq       PrintTextDrop   ; branch if so to stop printing
                    lda       ,x+             ; get the next character
                    bsr       PrintChar       ; print it
                    cmpx      ,s              ; was that the last one
                    beq       PrintTextEnd    ; branch if so
                    cmpa      #C$CR           ; was it the end of a line
                    bne       PrintTextLoop   ; branch if not
                    bra       PrintIndent     ; start the next line

PrintTextEnd        cmpa      #C$CR           ; did the text end with a carriage return
                    beq       PrintTextDrop   ; branch if so
                    bsr       PrintReturn     ; print one to finish the line
PrintTextDrop       puls      y               ; drop the end address
PrintTextDone       puls      pc,y,x,b,a      ; restore the registers and return

* write the line at X to the path in A. A 24 bit count at
* <linesouthigh is stepped when the path is the current output file,
* though nothing in this module reads the count. D and Y are kept
WriteTextLine       pshs      y,b,a           ; save the path number
                    ldd       <outpath        ; get the output file path and its flag
                    tstb                      ; is there an output file
                    beq       WriteLineOut    ; branch if not
                    cmpa      ,s              ; is that the path being written
                    bne       WriteLineOut    ; branch if not
                    ldd       <linesout       ; get the low word of the line count
                    addd      #$0001          ; count this line
                    std       <linesout       ; save it
                    ldb       <linesouthigh   ; get the high byte
                    adcb      #$00            ; add the carry
                    stb       <linesouthigh   ; save it
WriteLineOut        bsr       LineLength      ; measure the line at X
                    tfr       d,y             ; use that as the number of bytes
                    lda       ,s              ; get the path number back
                    os9       I$Write         ; write the line
                    lbcs      SystemErr       ; branch if that failed
                    puls      pc,y,b,a        ; restore the registers and return

* print the message at X on a line of its own without the indent
PrintMessage        pshs      a               ; save the register
                    bsr       PrintReturn     ; start on a new line
                    lda       <indenting      ; get the indent flag
                    clr       <indenting      ; print the message without an indent
                    bsr       PrintLine       ; print it up to its carriage return
                    sta       <indenting      ; restore the indent flag
                    puls      pc,a            ; restore the register and return

* print two carriage returns. The first call returns here and the code
* then falls into the routine that prints one
PrintTwoReturns     bsr       PrintReturn     ; print the first of two carriage returns

* print a carriage return. A is kept
PrintReturn         pshs      a               ; save the register
                    lda       #C$CR           ; get a carriage return
                    bsr       PrintChar       ; print it
                    puls      pc,a            ; restore the register and return

* print the character in A on the output path. Nothing is printed when
* output is switched off in <verifying, except at the command prompt.
* A, X and Y are kept
PrintChar           pshs      y,x,a           ; save the character where it can be written from
                    lda       <msgpath        ; use the output path
                    ldy       #$0001          ; write one character
                    tfr       s,x             ; point at the saved character
                    tst       <macrodepth     ; is this the command prompt
                    bmi       PrintCharOut    ; branch if so to print regardless
                    tst       <verifying      ; is output switched on
                    beq       PrintCharDone   ; branch if not
PrintCharOut        os9       I$WritLn        ; write the character
                    lbcs      SystemErr       ; branch if that failed
PrintCharDone       puls      pc,y,x,a        ; restore the registers and return

* measure the string parameter at X, where the first character is the
* delimiter. Returns the length between the delimiters in D and leaves
* X at the opening delimiter. A missing delimiter is an error
StringLength        pshs      x               ; save the start of the string
                    lda       ,x+             ; get the delimiter and step past it
                    cmpa      #C$CR           ; is the string missing
                    lbeq      NoDelimiterErr  ; branch if so to report it
                    bsr       LengthToChar    ; measure up to the closing delimiter
                    puls      pc,x            ; restore the pointer and return

* measure the line at X. Returns its length with the carriage return
* in D, and zero set if it is empty. Falls into the routine below
LineLength          lda       #C$CR           ; look for the end of the line

* count the characters from X up to the character in A. A carriage
* return or the end of the text stops the count. If that was not
* wanted the missing delimiter error is reported. The count in D
* leaves out the character found, unless it is a carriage return. X
* and Y are kept
LengthToChar        pshs      y,x             ; save the registers
                    ldb       #C$CR           ; a carriage return always ends the search
                    ldy       #$0000          ; start the count at zero
LengthLoop          cmpx      <textend        ; is this the end of the text
                    beq       LengthAtEnd     ; branch if so
                    leay      $01,y           ; count this character
                    cmpb      ,x              ; is it a carriage return
                    beq       LengthAtEnd     ; branch if so
                    cmpa      ,x+             ; is it the character wanted
                    bne       LengthLoop      ; branch if not to try the next
                    leay      -$01,y          ; leave the delimiter out of the count
                    bra       LengthDone      ; return the count

LengthAtEnd         cmpa      #C$CR           ; was the end of the line wanted
                    lbne      NoDelimiterErr  ; branch if not as the delimiter is missing
LengthDone          tfr       y,d             ; return the count in D
                    cmpd      #$0000          ; set the flags for an empty result
                    puls      pc,y,x          ; restore the registers and return

* check that X points at a valid path name. Returns carry set if not.
* All registers are kept
CheckPathName       pshs      u,x,b,a         ; save the registers as the call changes them
                    os9       F$PrsNam        ; check the form of the path name
                    puls      pc,u,x,b,a      ; restore the registers and return with carry

* start of the editor. Entered with the parameters at X and the data
* area at U. Low memory holds the variables, the line buffer, the
* parameter stack, the loop stack and the system stack, and the rest
* up to the parameter area is the text workspace
start               equ       *               ; the module starts here
                    tfr       u,d             ; get the address of the data area
                    std       <dataarea       ; keep it for when U is in use
                    sts       <memend         ; the workspace ends at the parameter area
                    leas      >workarea,u     ; put the stack below the workspace
                    addd      #workarea+1     ; the workspace starts just above the stack
                    std       <workstart      ; save the start of the workspace
                    std       <bufhead        ; the current buffer starts there
                    std       <textend        ; the text ends there
                    std       <editptr        ; the current position is there as well

* set the pointers that extension modules use and the lists of command
* tables. Each list entry is a table address and the module address
* that its routine offsets are taken from, and a zero ends the list.
* The optional modules EDTP2 and EDTLIB1 are then linked and called if
* they are in memory
                    pshs      u,y,x,b,a       ; save the parameters while linking
                    leax      >EntryTable,pcr ; point at the table of entry points
                    stx       <entryvec       ; make it available to extension modules
                    leax      >PromptReadLine,pcr ; point at the routine that reads commands
                    stx       <readlinevec    ; an extension module can replace it
                    leax      >FindString,pcr ; point at the routine that searches text
                    stx       <searchvec      ; that can be replaced as well
                    ldd       #$0000          ; get a zero to end the lists
                    std       <shortnext      ; one list of short command tables
                    std       <longnext       ; one list of long command tables
                    std       <cleanuplist    ; no exit routines for extension modules
                    leax      >ShortCommands,pcr ; point at the table of short commands
                    stx       <shorttable     ; put it first in the list
                    leax      >LongCommands,pcr ; point at the table of long commands
                    stx       <longtable      ; put it first in the list
                    leax      >ModuleBase,pcr ; routine addresses are offsets from the module
                    stx       <shortbase      ; save the base for the short commands
                    stx       <longbase       ; save the base for the long commands
                    leax      >Patch2Name,pcr ; point at the name of the first extension
                    lda       #Objct          ; look for 6809 object code of any type
                    os9       F$Link          ; link to it
                    bcs       LinkSecondExt   ; branch if it is not in memory
                    jsr       ,y              ; let it set itself up
LinkSecondExt       leax      >LibraryName,pcr ; point at the name of the second extension
                    lda       #Objct          ; look for 6809 object code of any type
                    os9       F$Link          ; link to it
                    bcs       InitSettings    ; branch if it is not in memory
                    jsr       ,y              ; let it set itself up
InitSettings        puls      u,y,x,b,a       ; get the parameters back

* set the starting values of the flags. The parameters are back in X
                    lda       #$FF            ; no commands are running yet
                    sta       <macrodepth     ; mark the editor as at the prompt
                    inca                      ; get a zero
                    sta       <inopen         ; there is no input file
                    sta       <outopen        ; there is no output file
                    sta       <readopen       ; no input path for the current buffer
                    sta       <writeopen      ; no output path for the current buffer
                    sta       <cmdpath        ; standard input is path zero
                    sta       <failed         ; nothing has failed
                    inca                      ; get a one
                    sta       <msgpath        ; standard output is path one
                    sta       <verifying      ; switch output on
                    sta       <verifyset      ; switch the verify setting on
                    lda       #'E             ; get the letter E
                    sta       <promptletter   ; use it as the prompt
                    clr       <usescratch     ; no files to rename at the end

* open the files. With no name the editor works in memory only. With
* one name that does not exist a new file is created. With one name
* that does exist the output goes to a file called SCRATCH in the same
* directory, and it is renamed when the editor ends. With two names
* the first is read and the second is created
                    lbsr      SkipSpacesX     ; move to the first parameter
                    cmpa      #C$CR           ; are there no file names
                    beq       SetUpBuffers    ; branch if so
                    lbsr      CheckPathName   ; check the form of the first name
                    bcs       BadNameErr      ; branch if it is not valid
                    lda       #READ.          ; open the file for reading
                    stx       <oldname        ; save the start of its name
                    os9       I$Open          ; open the input file
                    bcs       CreateOutput    ; branch if it is not there to create it
                    ldb       #$01            ; flag that there is an input file
                    std       <inpath         ; save the path number and the flag

* build a command line for the rename utility at renamecmd. It is the
* word RENAME, the directory part of the input name with SCRATCH
* added, and then the whole input name. The scratch file is also
* created from this copy
                    pshs      x               ; save the end of the name
                    leay      >renamecmd,u    ; point at the rename command buffer
                    leax      >RenameWord,pcr ; point at the word RENAME and its space
                    ldd       #ScratchWord-RenameWord-1 ; get its length
                    lbsr      CopyBytes       ; copy it into the buffer
                    pshs      y               ; save where the directory part ends
                    ldx       <oldname        ; point at the input file name
CopyDirLoop         cmpx      $02,s           ; is this the end of the name
                    beq       BuildScratchName ; branch if so
                    lda       ,x+             ; get the next character
                    sta       ,y+             ; copy it to the buffer
                    cmpa      #'/             ; is it the end of a directory name
                    bne       CopyDirLoop     ; branch if not
                    sty       ,s              ; save the position after it
                    bra       CopyDirLoop     ; copy the next character

BuildScratchName    puls      y               ; get the end of the directory part back
                    leax      >ScratchWord,pcr ; point at the word SCRATCH and its space
                    ldd       #Patch2Name-ScratchWord-1 ; get its length
                    lbsr      CopyBytes       ; use it as the name of the new file
                    ldx       <oldname        ; point at the input file name
                    ldd       ,s              ; get the end of the name
                    subd      <oldname        ; work out the length of the name
                    sty       <oldname        ; keep the address of the copy
                    lbsr      CopyBytes       ; copy the name after the scratch name
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the command line with it
                    puls      x               ; move past the first name
                    lbsr      SkipSpacesX     ; look for a second name
                    cmpa      #C$CR           ; is there none
                    bne       CreateOutput    ; branch if there is one to create it
                    leax      >renameparams,u ; write to the scratch file instead
                    inc       <usescratch     ; rename it when the editor ends

* create the output file named at X
CreateOutput        ldd       #WRITE.*256+PREAD.+UPDAT. ; write to a new file with owner and public read
                    os9       I$Create        ; create the output file
                    bcs       StartupErr      ; branch if that failed
                    ldb       #$02            ; flag that there is an output file
                    std       <outpath        ; save the path number and the flag
                    bra       SetUpBuffers    ; go to set up the buffers

* leave the editor with an error in B
BadNameErr          ldb       #E$PNNF         ; report that the path name was not found
StartupErr          orcc      #Carry          ; flag the error
                    os9       F$Exit          ; exit with the error code

* create buffer zero and buffer one, make buffer one current and fill
* it from the input file
SetUpBuffers        ldy       #$0000          ; start with buffer zero
                    sty       <otherbuf       ; no other buffer has been in use
                    lda       #'B             ; make a text buffer
                    lbsr      NewRecord       ; create buffer zero
                    lbsr      CloseRecord     ; put it away
                    lda       #'B             ; make another text buffer
                    ldy       #$0001          ; number it one
                    lbsr      NewRecord       ; create buffer one and use it
                    leax      >BreakHandler,pcr ; point at the signal handler
                    ldu       <dataarea       ; give it the data area
                    os9       F$Icpt          ; catch signals
                    tst       <inopen         ; is there an input file
                    beq       StartPrompt     ; branch if not
                    ldd       <memend         ; get the end of the workspace
                    subd      <textend        ; work out the room left
                    subd      #$0400          ; keep 1024 bytes free
                    lbsr      FillBuffer      ; fill the buffer from the input file
StartPrompt         lbsr      PrintTwoReturns ; leave a blank line before the first prompt

* the main command loop. Errors and the end of a command line come
* back here, so the stack and all the flags are set again. A command
* line that starts with a space is inserted as text, an empty one
* moves to the next line and prints it, and anything else is run as
* commands
CommandLoop         ldu       <dataarea       ; point at the data area
                    leas      >workarea,u     ; empty the stack
                    leax      >stackarea,u    ; point at the top of the loop stack
                    stx       <loopptr        ; the loop stack is empty
                    stx       <loopbase       ; save its top as well
                    leax      <loopstack-stackarea,x ; it has room for 40 bytes
                    stx       <looplimit      ; save its lower limit
                    lda       #$FF            ; get a value with every bit set
                    sta       <macrodepth     ; mark the editor as at the prompt
                    sta       <running        ; flag that break has not been pressed
                    lda       <verifyset      ; get the verify setting
                    sta       <verifying      ; switch output on or off to match
                    clr       <leaving        ; do not leave a loop
                    clr       <skipdepth      ; no brackets are being skipped
                    clr       <skipelse       ; do not skip an alternative
                    lda       #$01            ; get a one
                    sta       <indenting      ; indent the lines of text
                    tst       <failed         ; did the last command fail
                    beq       ReadNextCommand ; branch if not
                    tst       <failtold       ; has that been reported already
                    bne       ReadNextCommand ; branch if so
                    leax      >MsgFail,pcr    ; point at the failure message
                    lbsr      PrintMessage    ; print it
                    lbsr      PrintReturn     ; leave a blank line
ReadNextCommand     clr       <failed         ; clear the failure flag
                    clr       <failtold       ; clear the reported flag
                    lbsr      ReadCommand     ; prompt for a line of commands
                    leax      >cmdline,u      ; point at the line
                    lbsr      LineLength      ; measure it
                    leay      d,x             ; find its end
                    sty       <cmdend         ; the commands stop there
                    ldy       #$0000          ; get a zero
                    sty       <varnames       ; there are no macro parameter names
                    leau      >loopstack,u    ; point at the top of the parameter stack
                    stu       <paramframe     ; there are no parameters either
                    lda       ,x              ; get the first character
                    cmpa      #C$SPAC         ; is it a space
                    bne       CheckEmptyLine  ; branch if not
                    leax      $01,x           ; skip the space
                    lbsr      InsertLine      ; insert the rest of the line into the text
                    bra       CommandLoop     ; go back for another command

CheckEmptyLine      cmpa      #C$CR           ; is the line empty
                    bne       RunTypedLine    ; branch if not
                    ldx       <editptr        ; get the current position
                    lbsr      NextLine        ; move to the next line
                    stx       <editptr        ; make it the current position
                    lbsr      PrintLine       ; print the line
                    bra       CommandLoop     ; go back for another command

RunTypedLine        bsr       RunCommands     ; run the commands on the line
                    lbsr      PrintReturn     ; leave a blank line
                    lbra      CommandLoop     ; go back for another command

* run the commands from X up to the address in <cmdend. Used for a
* typed line and for the text of a macro, so it calls itself when a
* macro is run
RunCommands         ldd       <loopfloor      ; get the base of the outer loop stack
                    pshs      b,a             ; save it
                    ldd       <loopptr        ; get the loop stack pointer
                    std       <loopfloor      ; make it the base at this level
                    pshs      b,a             ; save it
                    lda       <verifying      ; get the output switch
                    pshs      a               ; save it
                    clr       <anchored       ; cancel any column setting
                    inc       <macrodepth     ; go one level deeper
RunCommandsLoop     cmpx      <cmdend         ; have all the commands been run
                    lbcc      RunCommandsEnd  ; branch if so
                    lbsr      SkipSpacesX     ; move to the next command
                    cmpa      #C$CR           ; is it the end of a line
                    bne       RunOneCommand   ; branch if not
                    leax      $01,x           ; skip the carriage return
                    clr       <anchored       ; cancel any column setting
                    bra       RunCommandsLoop ; look for the next command

* run one command. Its parameters are pushed on the parameter stack at
* U, followed by a return address and the system stack pointer. A
* command therefore finds its first parameter at 5,U and ends with
* pulu pc,s
RunOneCommand       ldd       <paramframe     ; get the outer parameters
                    pshs      b,a             ; save them
                    stu       <paramframe     ; new parameters go below these
                    ldd       <varnames       ; get the outer parameter names
                    pshs      b,a             ; save them
                    ldd       <cmdend         ; get the end of the commands
                    pshs      b,a             ; save it
                    pshs      u               ; save the parameter stack pointer
                    lbsr      SkipSpacesX     ; move to the command
                    sta       <cmdletter      ; save its first character
                    lbsr      ParseCommand    ; find the command and read its parameters
                    pshs      x               ; save the position after them
                    pshs      u               ; save the bottom of the parameters
                    leax      <CommandReturn,pcr ; point at where the command is to return
                    pshu      x               ; push it for the command
                    pshu      s               ; push the stack pointer to go with it
                    tfr       d,x             ; point at the text of a macro

* decide whether to run the command or skip it. After a failure
* commands are skipped up to a colon, which starts an alternative, or
* up to the closing bracket of the loop. <failed is set after a
* failure, <skipelse while an alternative is skipped, <leaving while a
* loop is left by the S or F command, and <skipdepth counts the nested
* brackets skipped
                    lda       <cmdletter      ; get the first character of the command
                    tst       <leaving        ; is a loop being left
                    bne       SkipCheckOpen   ; branch if so
                    tst       <skipelse       ; is an alternative being skipped
                    bne       SkipCheckOpen   ; branch if so
                    tst       <failed         ; did an earlier command fail
                    beq       DispatchCommand ; branch if not to run this one
                    tst       <skipdepth      ; is a nested bracket being skipped
                    bne       SkipCheckOpen   ; branch if so
                    cmpa      #':             ; is this the start of an alternative
                    bne       SkipCheckOpen   ; branch if not
                    stb       <failed         ; clear the failure and carry on from here
SkipCheckOpen       cmpa      #'[             ; is it an opening bracket
                    bne       SkipCheckClose  ; branch if not
                    inc       <skipdepth      ; go one bracket deeper
SkipCheckClose      cmpa      #']             ; is it a closing bracket
                    bne       CommandReturn   ; branch if not to skip the command
                    dec       <skipdepth      ; come out of one bracket
                    bpl       CommandReturn   ; branch if it was a nested one
                    tst       <skipelse       ; is this the end of a skipped alternative
                    bne       AlternativeSkipped ; branch if so
                    lbsr      PopLoop         ; drop the loop from the loop stack
                    tst       <leaving        ; was the loop left on purpose
                    bne       LeaveLoopDone   ; branch if so
                    clr       <failed         ; a failure only ends the loop
                    bra       CommandReturn   ; move to the next command

LeaveLoopDone       clr       <leaving        ; the loop has been left
                    bra       CommandReturn   ; keep the result and move to the next command

                    bra       CommandReturn   ; this is never reached

AlternativeSkipped  clr       <skipelse       ; the alternative has been skipped
DispatchCommand     lda       <macrodepth     ; tell the command how deep it is
                    clr       <failtold       ; no failure has been reported
                    jsr       ,y              ; run the command

* every command returns here
CommandReturn       puls      u               ; drop the parameters
                    puls      x               ; get the position after the command
                    puls      u               ; get the old parameter stack pointer
                    puls      b,a             ; get the end of the commands
                    std       <cmdend         ; restore it
                    puls      b,a             ; get the outer parameter names
                    std       <varnames       ; restore them
                    puls      b,a             ; get the outer parameters
                    std       <paramframe     ; restore them
                    tst       <running        ; has the user pressed break
                    lbeq      BreakErr        ; branch if so to report it
                    lbra      RunCommandsLoop ; run the next command

* the end of the commands. Restore the outer level and pass on any
* failure
RunCommandsEnd      dec       <macrodepth     ; come back up one level
                    puls      a               ; get the output switch
                    sta       <verifying      ; restore it
                    puls      b,a             ; get the loop stack pointer
                    std       <loopptr        ; drop any unfinished loops
                    puls      b,a             ; get the base of the outer loop stack
                    std       <loopfloor      ; restore it
                    tst       <failed         ; did a command fail
                    beq       RunCommandsDone ; branch if not
                    lda       #$01            ; get a one
                    sta       <failed         ; pass the failure on to the caller
                    clr       <skipelse       ; do not skip an alternative there
                    clr       <leaving        ; do not leave a loop there
RunCommandsDone     rts                       ; return to the caller

* find the command at X and push its parameters. Returns the routine
* in Y and X after the parameters. For a macro the routine is the one
* that runs commands and D points at the macro text. For a built in
* command D is zero
ParseCommand        lbsr      SkipSpacesX     ; move to the command
                    bsr       FindBuiltIn     ; look for it in the tables
                    beq       GotBuiltIn      ; branch if it is there
                    leax      $01,x           ; skip the first character
                    lbsr      FindMacro       ; look for a macro of that name
                    lbeq      UnknownCmdErr   ; branch if there is none
                    pshs      y               ; save the pointer to its parameter names
                    tfr       d,y             ; point at the macro
                    ldd       ,y              ; get its length
                    leay      d,y             ; find its end
                    sty       <cmdend         ; the commands will stop there
                    ldy       ,s              ; get the parameter names back
                    lbsr      CollectParams   ; read the parameters
                    tfr       y,d             ; the macro text follows the names
                    puls      y               ; get the parameter names back
                    sty       <varnames       ; save them for the macro
                    leay      >RunCommands,pcr ; a macro is run like a line of commands
                    rts                       ; return the routine in Y and the text in D

GotBuiltIn          pshs      b,a             ; save the address of the routine
                    lbsr      CollectParams   ; read its parameters
                    ldd       #$0000          ; get a zero
                    std       <varnames       ; there are no parameter names
                    std       <cmdend         ; nor any macro text
                    puls      pc,y            ; return the routine address in Y

* look for the command at X in the built in tables, with its first
* character already in A. Returns zero set if it is there, the routine
* address in D, the parameter signs at Y and X after the name.
* Otherwise zero is clear and X is unchanged
FindBuiltIn         ldb       ,x+             ; step past the first character of the command
                    lbsr      UpperNameChar   ; make the copy in A upper case
                    tfr       a,b             ; use that for the search

* look for the command whose first character is in B. A dot selects
* the tables of long names, and the name is then at X. Results are the
* same as above, except that X ends one lower if the command is not
* found
FindInTables        ldy       <dataarea       ; point at the data area
                    leay      <shorttable,y   ; use the list of short command tables
                    cmpb      #C$PERD         ; does the command start with a dot
                    bne       SearchTables    ; branch if not
                    ldy       <dataarea       ; point at the data area
                    leay      <longtable,y    ; use the list of long command tables
SearchTables        sty       <tableptr       ; save the place in the list
                    ldy       ,y              ; point at the first command name
TableEntryLoop      lda       ,y              ; is this the end of the table
                    bne       CompareEntry    ; branch if not
                    ldy       <tableptr       ; get the place in the list
                    leay      $04,y           ; move to the next table
                    sty       <tableptr       ; save the place in the list
                    ldy       ,y              ; point at the first command name
                    beq       NotInTables     ; branch if there are no more tables
CompareEntry        cmpb      #C$PERD         ; is this a long name
                    beq       CompareLongName ; branch if so
                    cmpb      ,y+             ; does the character match
                    bne       NextTableEntry  ; branch if not
                    bra       GotTableEntry   ; the command has been found

CompareLongName     bsr       MatchName       ; compare the whole name
                    beq       GotTableEntry   ; branch if it matches
NextTableEntry      bsr       SkipTableEntry  ; skip this entry
                    bra       TableEntryLoop  ; try the next one

GotTableEntry       pshs      y               ; save the pointer to the parameter signs
                    bsr       SkipTableEntry  ; skip to the end of the entry
                    ldd       -$02,y          ; get the offset of the routine
                    ldy       <tableptr       ; get the place in the list
                    addd      $02,y           ; add the base address of its module
                    orcc      #Zero           ; flag that it was found
                    puls      pc,y            ; return the parameter signs in Y

NotInTables         leax      -$01,x          ; step back to the first character
                    andcc     #^Zero          ; flag that it was not found
                    rts                       ; return to the caller

* skip the table entry at Y. The rest of the name, its carriage return
* and the address of the routine are passed over, so Y ends at the
* next entry
SkipTableEntry      lda       ,y+             ; get the next character of the entry
                    cmpa      #C$CR           ; is it the end of the name
                    bne       SkipTableEntry  ; branch if not
                    leay      $02,y           ; skip the address of the routine
                    rts                       ; return with Y at the next entry

* compare the name typed at X with the table name at Y without regard
* to case. Names hold only letters and underscores. Zero is set on a
* match, and X and Y are then past the two names. On a mismatch X is
* unchanged and Y is at the end of the table name, or unchanged if
* there was no name there
MatchName           pshs      y,x,b,a         ; keep the pointers to give back
                    lda       ,y              ; get the first character of the table name
                    bsr       IsNameChar      ; is it part of a name
                    bne       NamesDiffer     ; branch if there is no name to match
MatchNameLoop       sty       $04,s           ; remember how far the table name was read
                    lda       ,y+             ; get the next character of the table name
                    bsr       UpperNameChar   ; make it upper case and test it
                    bne       TableNameEnded  ; branch if the table name is finished
                    pshs      a               ; hold it for the comparison
                    lda       ,x+             ; get the next character typed
                    bsr       UpperNameChar   ; make it upper case too
                    cmpa      ,s+             ; are the two the same
                    beq       MatchNameLoop   ; loop while they agree
SkipNameLoop        sty       $04,s           ; give back the end of the table name
                    lda       ,y+             ; get the next character of the table name
                    bsr       IsNameChar      ; is it still part of the name
                    beq       SkipNameLoop    ; loop until the name is passed
                    bra       NamesDiffer     ; go report the mismatch

TableNameEnded      lda       ,x              ; get the character after the typed name
                    bsr       IsNameChar      ; does the typed name go on
                    beq       NamesDiffer     ; branch if it is longer than the table name
                    stx       $02,s           ; give back the end of the typed name
                    orcc      #Zero           ; report a match
                    bra       MatchDone       ; go return with it

NamesDiffer         andcc     #^Zero          ; report no match
MatchDone           puls      pc,y,x,b,a      ; restore the registers and return the answer

* find the macro whose name is at X, by walking the macro records at
* the start of the workspace. Zero is clear if it was found, D is then
* the address of its record, X is at the arguments after the name and
* Y is at the parameter list of the macro. Zero is set if there is no
* such macro
FindMacro           pshs      u               ; save the parameter stack pointer
                    ldu       <workstart      ; start at the first record of the workspace
                    lbsr      SkipSpacesX     ; find the name being looked for
FindMacroLoop       lda       $04,u           ; get the type of this record
                    cmpa      #'M             ; is it a macro
                    bne       MacroNotFound   ; branch if not as macros all come first
                    leay      $0B,u           ; point at the text of the macro
                    lbsr      SkipSpacesY     ; find its name
                    bsr       MatchName       ; compare it with the name wanted
                    beq       MacroFound      ; branch if this is the macro
                    ldd       ,u              ; get the length of this record
                    leau      d,u             ; step to the next record
                    cmpu      <textend        ; is it past the end of the workspace
                    bcs       FindMacroLoop   ; loop if not
MacroNotFound       orcc      #Zero           ; report that there is no such macro
                    puls      pc,u            ; restore the pointer and return

MacroFound          lbsr      SkipSpacesY     ; find the parameter list of the macro
                    lbsr      SkipSpacesX     ; find the arguments after the typed name
                    tfr       u,d             ; return the address of the record
                    andcc     #^Zero          ; report that the macro was found
                    puls      pc,u            ; restore the pointer and return

* make the letter in A upper case, then fall into the test for a name
* character
UpperNameChar       cmpa      #'a             ; is it below lower case a
                    bcs       IsNameChar      ; branch if so as it needs no change
                    cmpa      #'z             ; is it above lower case z
                    bhi       IsNameChar      ; branch if so as it needs no change
                    suba      #'a-'A          ; make it upper case

* test the character in A. Zero is set if it can be part of a name,
* which means a letter of either case or an underscore. Digits can not
IsNameChar          cmpa      #'_             ; is it an underscore
                    beq       NameCharYes     ; branch if so as names may hold one
                    cmpa      #'A             ; is it below upper case A
                    bcs       NameCharNo      ; branch if so as it ends a name
                    cmpa      #'Z             ; is it an upper case letter
                    bls       NameCharYes     ; branch if so
                    cmpa      #'a             ; is it between the two sets of letters
                    bcs       NameCharNo      ; branch if so as it ends a name
                    cmpa      #'z             ; is it above lower case z
                    bhi       NameCharNo      ; branch if so as it ends a name
NameCharYes         orcc      #Zero           ; report a name character
                    rts                       ; return

NameCharNo          andcc     #^Zero          ; report some other character
                    rts                       ; return

* collect the parameters of a command on the U stack. X is at the
* arguments typed and Y is at the parameter list of the command, where
* a number sign takes a number, a dollar sign takes a string and L
* takes the rest of the line. Each parameter is a word, a string being
* passed as the address of its opening delimiter. The last one is
* lowest in memory and a byte with their number goes below it. X and Y
* end past what was used
CollectParams       clr       <paramcount     ; no parameters counted yet
                    pshs      b,a             ; save the registers
NextParamLoop       lbsr      SkipSpacesY     ; find the next sign in the parameter list
                    lbsr      SkipSpacesX     ; find the next argument
                    bsr       NextParamSign   ; get the sign and count the parameter
CheckParamSign      cmpa      #C$CR           ; is the parameter list finished
                    beq       ParamsDone      ; branch if so
                    cmpa      #'L             ; does it want the rest of the line
                    bne       NotRestOfLine   ; branch if not
                    pshu      x               ; pass the address of the rest of the line
                    lbsr      FindLineEnd     ; move past all of it
                    bra       ParamsDone      ; nothing can follow so finish

NotRestOfLine       cmpa      #'#             ; is it a number parameter
                    bne       NotNumberParam  ; branch if not
                    bsr       PushNumberParam ; pass the number
                    bra       NextParamLoop   ; go on to the next parameter

NotNumberParam      cmpa      #'$             ; is it a string parameter
                    lbne      VariableListErr ; complain about the list if not
StringParamLoop     bsr       PushStringParam ; pass the string and get the next sign
                    cmpa      #'$             ; is that a string as well
                    beq       StringParamLoop ; loop if so as they share a delimiter
                    bra       CheckParamSign  ; go see what else it is

ParamsDone          ldb       <paramcount     ; get the number of parameters
                    pshu      b               ; put it on top of them
                    puls      pc,b,a          ; restore the registers and return

* read the next entry of the parameter list at Y. A returns its sign,
* or a carriage return at the end of the list. Otherwise the parameter
* is counted and Y is moved past the sign and any name after it
NextParamSign       lbsr      SkipSpacesY     ; find the next sign
                    pshs      a               ; keep it to return
                    cmpa      #C$CR           ; is it the end of the list
                    beq       ParamSignDone   ; branch if so
                    inc       <paramcount     ; count one more parameter
SkipSignNameLoop    leay      $01,y           ; step over the sign or a letter of its name
                    lda       ,y              ; get the next character
                    bsr       IsNameChar      ; is it part of the name
                    beq       SkipSignNameLoop ; loop until the name is passed
ParamSignDone       puls      pc,a            ; return the sign

* put a number parameter on the U stack from the argument at X, which
* is either digits or a number variable of the macro that is running
PushNumberParam     pshs      b,a             ; save the registers
                    lda       ,x              ; get the first character of the argument
                    cmpa      #'#             ; is it a number variable of the macro
                    bne       PlainNumber     ; branch if not
                    bsr       PushVarValue    ; pass the value of the variable
                    bra       NumberParamDone ; go return

PlainNumber         lbsr      ParseNumber     ; convert the digits typed
                    pshu      b,a             ; pass the number
NumberParamDone     puls      pc,b,a          ; restore the registers and return

* put a string parameter on the U stack from the argument at X, which
* is either delimited text or a string variable of the macro that is
* running. A returns the next sign of the parameter list. If that is
* another string, X is left on the closing delimiter because it also
* opens the next string, unless a variable follows
PushStringParam     pshs      b               ; save the register
                    lbsr      SkipSpacesX     ; find the argument
                    cmpa      #'$             ; is it a string variable of the macro
                    bne       PlainString     ; branch if not
                    bsr       PushVarValue    ; pass the value of the variable
                    bsr       NextParamSign   ; get the next sign of the list
                    bra       StringParamDone ; go return it

PlainString         pshu      x               ; pass the address of the opening delimiter
                    lbsr      StringLength    ; measure the string between the delimiters
                    leax      d,x             ; move over the length of the string
                    leax      $02,x           ; and over both of its delimiters
                    bsr       NextParamSign   ; get the next sign of the list
                    cmpa      #'$             ; is another string wanted
                    bne       StringParamDone ; branch if not
                    pshs      x,a             ; keep the sign and the position
                    lbsr      SkipSpacesX     ; look at the next argument
                    cmpa      #'$             ; is it a string variable
                    puls      x,a             ; get back the sign and the position
                    beq       StringParamDone ; branch if it is a variable
                    leax      -$01,x          ; let the closing delimiter open the next string
StringParamDone     puls      pc,b            ; restore the register and return the sign

* look up the variable at X, a sign and a name, in the parameter list
* of the macro that is running. B returns its place counted from one
* and X is past the name. B is zero with the zero flag set if it is
* not there
FindMacroVar        pshs      y,x,a           ; keep the position to give back
                    ldy       <varnames       ; point at the parameter list of the macro
                    ldb       #$00            ; no parameters passed yet
FindVarLoop         lbsr      SkipSpacesY     ; find the next sign in the list
                    cmpa      #C$CR           ; is the list finished
                    beq       VarNotFound     ; branch if so as there is no such variable
                    lbsr      SkipSpacesX     ; find the sign of the variable
                    addb      #$01            ; number this parameter
                    lda       ,x+             ; get the sign of the variable
                    cmpa      ,y+             ; is it the same kind of parameter
                    bne       VarDiffers      ; branch if not
                    lbsr      MatchName       ; compare the two names
                    beq       FindVarDone     ; branch if this is the one
VarDiffers          ldx       $01,s           ; go back to the variable wanted
SkipVarNameLoop     lda       ,y+             ; get the next character of the listed name
                    lbsr      IsNameChar      ; is it part of the name
                    beq       SkipVarNameLoop ; loop until the name is passed
                    leay      -$01,y          ; step back to what follows the name
                    bra       FindVarLoop     ; go try the next parameter

VarNotFound         ldb       #$00            ; return zero for not found
FindVarDone         stx       $01,s           ; give back the position reached
                    cmpb      #$00            ; set the flags for the caller
                    puls      pc,y,x,a        ; restore the registers and return

* put the value of the macro variable at X on the U stack and move X
* past its name. The value is read from the parameters that were
* passed to the macro. The first of them is highest in memory, so the
* place is counted back from the end
PushVarValue        pshs      y               ; save the register
                    lda       ,x              ; get the sign of the variable
                    cmpa      #'$             ; is it a string variable
                    beq       VarSignGood     ; branch if so
                    cmpa      #'#             ; is it a number variable
                    lbne      VariableListErr ; complain about the list if not
VarSignGood         bsr       FindMacroVar    ; find its place in the parameter list
                    lbeq      UndefinedVarErr ; complain if the macro has no such parameter
                    ldy       <paramframe     ; point at the parameters passed to the macro
                    negb                      ; count back from the last one
                    addb      $04,y           ; which lies nearest the top of the stack
                    lslb                      ; two bytes for each parameter
                    leay      $05,y           ; step over the return data and the count
                    ldd       b,y             ; get the value of the parameter
                    pshu      b,a             ; pass it on to the command
                    puls      pc,y            ; restore the register and return

* convert the decimal number at X to a word in D and move X past it. A
* star gives 65535 and a missing number gives one
ParseNumber         lda       ,x              ; get the first character
                    cmpa      #'*             ; does it mean as many as possible
                    bne       ParseDigits     ; branch if not
                    leax      $01,x           ; step over the star
                    ldd       #$FFFF          ; use the largest number
                    bra       ParseNumberDone ; go return it

ParseDigits         ldd       #$0000          ; start from nothing
                    bsr       AddDigit        ; take the first digit
                    bne       ParseDigitsLoop ; branch if there was one
                    ldd       #$0001          ; a missing number means one
                    bra       ParseNumberDone ; go return it

ParseDigitsLoop     bsr       AddDigit        ; take another digit
                    bne       ParseDigitsLoop ; loop until there are no more
ParseNumberDone     rts                       ; return the number

* the powers of ten used to print a number, ended by a zero word
PowersOfTen         fdb       10000           ; ten thousands
                    fdb       1000            ; thousands
                    fdb       100             ; hundreds
                    fdb       10              ; tens
                    fdb       1               ; units
                    fdb       0               ; marks the end of the table

* add the digit at X to ten times the number in D. Zero is clear if
* there was a digit and X is then past it. Zero is set and nothing is
* changed if there was none. A result above 65535 is reported as a bad
* number
AddDigit            pshs      y,b,a           ; put the number so far on the stack
                    ldb       ,x              ; get the next character
                    subb      #'0             ; turn a digit into its value
                    cmpb      #10             ; is it a digit
                    bcc       NotDigit        ; branch if not
                    leax      $01,x           ; step over the digit
                    lda       #$00            ; widen the digit to a word
                    ldy       #10             ; add the old number ten times
TimesTenLoop        addd      ,s              ; add it once more
                    lbcs      BadNumberErr    ; complain if it goes above 65535
                    leay      -$01,y          ; count the additions
                    bne       TimesTenLoop    ; loop until ten are done
                    std       ,s              ; return the new number
                    andcc     #^Zero          ; report that a digit was taken
                    puls      pc,y,b,a        ; restore the registers and return

NotDigit            orcc      #Zero           ; report that there was no digit
                    puls      pc,y,b,a        ; restore the registers and return

* print the number in D as five decimal characters with spaces for
* leading zeros. Y holds the digit being built in its high byte and
* the character for a leading zero in its low byte. All registers are
* preserved
PrintDecimal        pshs      y,x,b,a         ; save the registers
                    leax      >PowersOfTen,pcr ; point at the powers of ten
                    ldy       #$2F20          ; one below digit zero with a space as filler
DecimalDigitLoop    leay      >$0100,y        ; raise the digit
                    subd      ,x              ; take away the power of ten
                    bcc       DecimalDigitLoop ; loop until too much was taken
                    addd      ,x++            ; put back the last one and step on
                    pshs      b,a             ; keep the remainder
                    ldd       ,x              ; is there another power of ten
                    tfr       y,d             ; get the digit and the filler
                    beq       PrintLastDigit  ; branch if this is the units digit
                    ldy       #$2F30          ; assume later zeros are to be printed
                    cmpd      #$3020          ; is this a zero in front of the number
                    bne       PrintDigit      ; branch if not
                    ldy       #$2F20          ; keep on hiding the zeros
                    tfr       b,a             ; print a space in place of the zero
PrintDigit          lbsr      PrintChar       ; print the digit or the space
                    puls      b,a             ; get back the remainder
                    bra       DecimalDigitLoop ; go work out the next digit

PrintLastDigit      lbsr      PrintChar       ; print the last digit even if zero
                    leas      $02,s           ; drop the remainder
                    puls      pc,y,x,b,a      ; restore the registers and return

* set the zero flag if the repeat count of the command is zero. The
* count is the first parameter of the command, the word just below the
* frame of its caller. All registers are preserved
GetRepeatCount      pshs      x,b,a           ; save the registers
                    ldx       <paramframe     ; point at the frame of the caller
                    ldd       -$02,x          ; test the first parameter of the command
                    puls      pc,x,b,a        ; restore the registers and return the flags

* count one repeat of the command. Zero is set when the command has to
* stop, either because the count has run out or because the user has
* pressed break. A count of 65535, typed as a star, never runs down.
* All registers are preserved
CountRepeat         pshs      x,b,a           ; save the registers
                    tst       <running        ; has the user pressed break
                    beq       CountRepeatDone ; branch if so to end the command
                    ldx       <paramframe     ; point at the frame of the caller
                    ldd       -$02,x          ; get the repeat count
                    beq       CountRepeatDone ; branch if it has already run out
                    cmpd      #$FFFF          ; is it a star
                    bne       LowerCount      ; branch if not
                    andcc     #^Zero          ; always go round again
                    bra       CountRepeatDone ; go return with that

LowerCount          subd      #$0001          ; one less to do
                    std       -$02,x          ; store the new count
CountRepeatDone     puls      pc,x,b,a        ; restore the registers and return the flags

* set the zero flag if the repeat count of the command is a star, held
* as 65535. All registers are preserved
IsCountStar         pshs      x,b,a           ; save the registers
                    ldx       <paramframe     ; point at the frame of the caller
                    ldd       -$02,x          ; get the repeat count
                    cmpd      #$FFFF          ; is it a star
                    puls      pc,x,b,a        ; restore the registers and return the answer

* move X past any spaces. A returns the character found there
SkipSpacesX         lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpacesX     ; loop until something else
                    leax      -$01,x          ; step back to that character
                    rts                       ; return

* move Y past any spaces. A returns the character found there
SkipSpacesY         lda       ,y+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpacesY     ; loop until something else
                    leay      -$01,y          ; step back to that character
                    rts                       ; return

* step X to the next line, taking Y as the end of the text for this
* once. Returns as the next routine does
NextLineToY         pshs      b,a             ; save the registers
                    ldd       <textend        ; remember the real end of the text
                    sty       <textend        ; let the limit given stand in for it
                    bsr       NextLine        ; step to the next line
                    pshs      cc              ; keep the answer
                    std       <textend        ; put back the real end of the text
                    puls      pc,b,a,cc       ; return the answer

* step X past the next carriage return. Zero is set if the end of the
* text came first, with X left there
NextLine            pshs      a               ; save the register
NextLineLoop        cmpx      <textend        ; is this the end of the text
                    beq       NextLineDone    ; branch if so
                    lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       NextLineLoop    ; loop until it is
                    andcc     #^Zero          ; report that a line end was passed
NextLineDone        puls      pc,a            ; restore the register and return

* step X to the carriage return that ends its line. It stays put at
* the end of the text. Zero is always clear on return
FindLineEnd         cmpx      <textend        ; is this the end of the text
                    beq       LineEndDone     ; branch if so and stay there
                    bsr       NextLine        ; move past the end of the line
                    cmpx      <textstart      ; is this the start of the text
                    beq       LineEndDone     ; branch if so as nothing can be before it
                    leax      -$01,x          ; step back to the carriage return
LineEndDone         andcc     #^Zero          ; always report success
                    rts                       ; return

* step X to the start of the line before, by finding the start of this
* line, stepping back over the carriage return and falling into the
* next routine. Zero is set if X reached the start of the text
PreviousLine        bsr       FindLineStart   ; find the start of this line
                    beq       PreviousLineDone ; branch if it is the first one
                    leax      -$01,x          ; step back to the end of the line before

* step X back to the start of its line. Zero is set if that is the
* start of the text
FindLineStart       pshs      a               ; save the register
LineStartLoop       cmpx      <textstart      ; is this the start of the text
                    beq       LineStartDone   ; branch if so
                    lda       ,-x             ; get the character before
                    cmpa      #C$CR           ; is it the end of the line before
                    bne       LineStartLoop   ; loop until it is
                    leax      $01,x           ; step forward to the start of the line
                    andcc     #^Zero          ; report that this is not the start of the text
LineStartDone       puls      a               ; restore the register
PreviousLineDone    rts                       ; return

* create an empty record at the end of the workspace and make it
* current. A is its type, B for a text buffer or M for a macro, and Y
* is the buffer number. The header has 11 bytes: the length of the
* record at 0, the offset of the edit pointer at 2, the type at 4, the
* buffer number at 5, the input file at 7 and the output file at 9,
* with the text after it. The current record is always the last one so
* that its text can grow. All registers are preserved
NewRecord           pshs      y,x,b,a         ; save the type and the number
                    ldd       #$000B          ; size of a record header
                    ldy       <textend        ; new records go at the end of the workspace
                    lbsr      CheckRoom       ; make sure that there is room
                    leax      d,y             ; find the end of the header
                    sty       <bufhead        ; make this the current record
                    stx       <textend        ; which ends straight after its header
                    stx       <textstart      ; the text starts there
                    stx       <editptr        ; and so does the edit pointer
                    std       ,y              ; store the length of the record
                    std       $02,y           ; store where the edit pointer is in it
                    lda       ,s              ; get the type
                    sta       $04,y           ; store it in the header
                    ldd       $04,s           ; get the buffer number
                    std       $05,y           ; store it in the header
                    ldd       <inpath         ; get the first input file
                    std       <readpath       ; read from that
                    ldd       <outpath        ; get the first output file
                    std       <writepath      ; write to that
                    puls      pc,y,x,b,a      ; restore the registers and return

* make the record at X current. It is moved to the end of the
* workspace and the pointers to its text and its files are set from
* the header. All registers are preserved
OpenRecord          pshs      y,x,b,a         ; save the registers
                    stx       <editptr        ; the record is what has to move
                    ldd       ,x              ; get its length
                    lbsr      RotateText      ; move it to the end of the workspace
                    nega                      ; negate the length
                    negb                      ; the low byte too
                    sbca      #$00            ; borrow from the high byte
                    ldx       <textend        ; point at the end of the workspace
                    leax      d,x             ; step back to the start of the record
                    stx       <bufhead        ; make it the current record
                    leay      $0B,x           ; step over the header
                    sty       <textstart      ; that is where the text starts
                    ldd       $02,x           ; get the offset of the edit pointer
                    leay      d,x             ; turn it into an address
                    sty       <editptr        ; put the edit pointer back there
                    ldd       $07,x           ; get the input file of the record
                    std       <readpath       ; read from that
                    ldd       $09,x           ; get the output file of the record
                    std       <writepath      ; write to that
                    puls      pc,y,x,b,a      ; restore the registers and return

* put away the current record by storing its length, edit pointer and
* files in the header. A text buffer stays where it is and becomes the
* other buffer for the get and put commands. A macro is moved to the
* start of the workspace, where all closed macros are kept. All
* registers are preserved
CloseRecord         pshs      y,x,b,a         ; save the registers
                    ldx       <bufhead        ; point at the current record
                    ldd       <textend        ; get the end of the text
                    subd      <bufhead        ; work out the length of the record
                    std       ,x              ; store it in the header
                    ldd       <editptr        ; get the edit pointer
                    subd      <bufhead        ; make it an offset into the record
                    std       $02,x           ; store it in the header
                    ldd       <readpath       ; get the input file
                    std       $07,x           ; store it in the header
                    ldd       <writepath      ; get the output file
                    std       $09,x           ; store it in the header
                    lda       $04,x           ; get the type of the record
                    cmpa      #'B             ; is it a text buffer
                    bne       CloseMacroRecord ; branch if not
                    ldd       $05,x           ; get its number
                    std       <otherbuf       ; make it the other buffer
                    bra       CloseRecordDone ; go return

CloseMacroRecord    ldy       <workstart      ; point at the start of the workspace
                    sty       <editptr        ; a macro has to go there
                    ldd       ,x              ; get the length of the macro
                    lbsr      MoveTailToCursor ; move it in front of everything else
CloseRecordDone     puls      pc,y,x,b,a      ; restore the registers and return

* find the text buffer with the number in D. Zero is set if it exists,
* with X at its record. Zero is clear if not. D is preserved
FindBuffer          pshs      b,a             ; save the number wanted
                    ldx       <workstart      ; start at the first record
FindBufferLoop      lda       $04,x           ; get the type of the record
                    cmpa      #'B             ; is it a text buffer
                    bne       NotThisBuffer   ; branch if not
                    ldd       ,s              ; get the number wanted
                    cmpd      $05,x           ; is it this buffer
                    beq       FindBufferDone  ; branch if so
NotThisBuffer       lbsr      NextRecord      ; step to the next record
                    bcs       FindBufferLoop  ; loop until the end of the workspace
                    andcc     #^Zero          ; report that there is no such buffer
FindBufferDone      puls      pc,b,a          ; restore the number and return

* the M# command: set the size of the workspace in bytes. A size that
* would cut into the text is ignored
CmdMemory           ldx       <dataarea       ; point at the data area
                    ldd       $05,u           ; get the workspace size asked for
                    addd      #workarea+1     ; add the variables in front of the workspace
                    leax      d,x             ; work out where the memory would end
                    cmpx      <textend        ; would that cut into the text
                    bls       CmdMemoryDone   ; leave the memory alone if so
                    os9       F$Mem           ; ask for that much memory
                    lbcs      SystemErr       ; branch if that failed
                    sty       <memend         ; store the new end of the workspace
CmdMemoryDone       pulu      pc,s            ; return to the command loop

* the SIZE command: print how many bytes of the workspace are in use
* and how many there are. The branch at the end returns through the
* return address that the command loop left on the stack
CmdSize             lbsr      ForceOutput     ; make sure that the output is shown
                    lbsr      PrintReturn     ; start a new line
                    ldd       <textend        ; get the end of the text
                    subd      <workstart      ; work out how much is in use
                    lbsr      PrintDecimal    ; print it
                    lda       #C$SPAC         ; space between the numbers
                    lbsr      PrintChar       ; print one
                    lbsr      PrintChar       ; and another
                    ldd       <memend         ; get the end of the workspace
                    subd      <workstart      ; work out how big it is
                    lbsr      PrintDecimal    ; print it
                    lbsr      PrintReturn     ; end the line
                    lbra      RestoreOutput   ; restore the verify mode and return

* the B# command: change to the text buffer with that number, creating
* it if there is none. It is refused while a macro is open
CmdBuffer           ldx       <bufhead        ; point at the current record
                    lda       $04,x           ; get its type
                    cmpa      #'B             ; is it a text buffer
                    lbne      MacroOpenErr    ; complain that a macro is open if not
                    ldd       <textend        ; get the end of the text
                    subd      <bufhead        ; work out the length of the record
                    std       ,x              ; store it so that the search can end
                    ldd       $05,u           ; get the buffer number asked for
                    cmpd      $05,x           ; is it already the current one
                    beq       CmdBufferDone   ; branch if so as nothing changes
                    bsr       FindBuffer      ; look for that buffer
                    beq       SwitchBuffer    ; branch if it exists
                    ldd       #$000B          ; size of a record header
                    lbsr      CheckRoom       ; make sure that there is room for a new one
                    lbsr      CloseRecord     ; put away the current buffer
                    lda       #'B             ; make a text buffer
                    ldy       $05,u           ; with the number asked for
                    lbsr      NewRecord       ; create it and make it current
                    pulu      pc,s            ; return to the command loop
SwitchBuffer        lbsr      CloseRecord     ; put away the current buffer
                    lbsr      OpenRecord      ; make the one found current
CmdBufferDone       pulu      pc,s            ; return to the command loop

* the MAC$ command: open the macro named in the string for editing, or
* a new one if the string is empty. It is refused inside a macro and
* while another macro is open. The buffer being left becomes the other
* buffer, and the number of the one before it is kept until the macro
* is closed
CmdEditMacro        tst       <macrodepth     ; was this typed at the prompt
                    lbne      MacroOpenErr    ; refuse it inside a macro
                    ldx       <bufhead        ; point at the current record
                    lda       $04,x           ; get its type
                    cmpa      #'B             ; is it a text buffer
                    lbne      MacroOpenErr    ; complain that a macro is open if not
                    ldx       $05,x           ; get the number of this buffer
                    ldy       <otherbuf       ; get the number of the other buffer
                    pshs      y,x             ; keep both for when the macro is closed
                    ldx       $05,u           ; point at the string given
                    lbsr      SkipSpacesX     ; find its opening delimiter
                    cmpa      $01,x           ; does the closing one follow at once
                    bne       OpenNamedMacro  ; branch if a name was given
                    lbsr      CloseRecord     ; put away the current buffer
                    lda       #'M             ; make a macro
                    lbsr      NewRecord       ; create it empty and make it current
                    bra       MacroOpened     ; go change the prompt

OpenNamedMacro      leax      $01,x           ; step over the delimiter to the name
                    lbsr      FindMacro       ; look for that macro
                    lbeq      NoMacroErr      ; complain if it does not exist
                    lbsr      CloseRecord     ; put away the current buffer
                    tfr       d,x             ; get the address of the macro
                    lbsr      OpenRecord      ; make it the current record
MacroOpened         puls      y,x             ; get back the two buffer numbers
                    stx       <otherbuf       ; the buffer to return to is now the other one
                    sty       <savedother     ; remember which was the other one before
                    lda       #'M             ; prompt with M for macro
                    sta       <promptletter   ; store the new prompt
                    pulu      pc,s            ; return to the command loop

* the DIR command: list the numbers of the text buffers, then the
* first line of each macro. The current buffer is marked with a star
* and the other buffer with a dollar sign
CmdDirectory        lbsr      ForceOutput     ; make sure that the output is shown
                    leax      >MsgBuffers,pcr ; point at the buffers heading
                    lbsr      PrintMessage    ; print it on a new line
                    ldx       <workstart      ; start at the first record
ListBuffersLoop     ldb       $04,x           ; get the type of the record
                    cmpb      #'B             ; is it a text buffer
                    bne       ListNextBuffer  ; branch if not
                    ldd       $05,x           ; get its number
                    cmpx      <bufhead        ; is it the current buffer
                    beq       MarkCurrentBuffer ; branch if so
                    cmpd      <otherbuf       ; is it the other buffer
                    beq       MarkOtherBuffer ; branch if so

* load one of three marks. A lone cmpx opcode byte takes each load
* after it as its operand, so only the first load reached has any
* effect
                    lda       #C$SPAC         ; no mark for the rest
                    fcb       $8C             ; skip the next instruction as a compare operand
MarkCurrentBuffer   lda       #'*             ; mark the current buffer with a star
                    fcb       $8C             ; skip the next instruction as a compare operand
MarkOtherBuffer     lda       #'$             ; mark the other buffer with a dollar sign
                    lbsr      PrintChar       ; print the mark
                    ldd       $05,x           ; get the buffer number
                    lbsr      PrintDecimal    ; print it
                    lbsr      PrintReturn     ; end the line
ListNextBuffer      bsr       NextRecord      ; step to the next record
                    bcs       ListBuffersLoop ; loop until the end of the workspace
                    leax      >MsgMacros,pcr  ; point at the macros heading
                    lbsr      PrintMessage    ; print it on a new line
                    ldx       <workstart      ; macros are at the start of the workspace
ListMacrosLoop      pshs      x               ; keep the address of the record
                    lda       $04,x           ; get its type
                    cmpa      #'M             ; is it a macro
                    bne       ListMacrosDone  ; branch if there are no more
                    leax      $0B,x           ; step over the header to the name line
                    lbsr      PrintLine       ; print the first line of the macro
                    puls      x               ; get back the address of the record
                    bsr       NextRecord      ; step to the next record
                    bcs       ListMacrosLoop  ; loop until the end of the workspace
ListMacrosDone      lbsr      PrintReturn     ; end with an empty line
                    lbsr      RestoreOutput   ; restore the verify mode
                    pulu      pc,s            ; return to the command loop

* step X over the record it points at. Carry is set if there is
* another record before the end of the workspace. D is preserved
NextRecord          pshs      b,a             ; save the registers
                    ldd       ,x              ; get the length of the record
                    leax      d,x             ; step over the record
                    cmpx      <textend        ; is that still inside the workspace
                    puls      pc,b,a          ; restore the registers and return the flags

* the DEL$ command: delete the macro named in the string. Refused
* while a macro is running. The macro is rotated to the end of the
* text and cut off there, and the pointers to the current buffer,
* which is always last in memory, drop by its size
CmdDelMacro         tst       <macrodepth     ; see whether a macro is running
                    lbne      MacroOpenErr    ; branch if so as macros must stay put
                    ldx       $05,u           ; point at the string parameter
                    lda       ,x+             ; step over its delimiter
                    pshs      a               ; keep the delimiter
                    lbsr      SkipSpacesX     ; step over leading spaces
                    lbsr      FindMacro       ; look the macro up by name
                    lbeq      NoMacroErr      ; report not found if there is none
                    tfr       d,y             ; Y is the header of the macro
                    ldd       ,y              ; get the size of the macro
                    ldx       <editptr        ; get the edit pointer
                    pshs      x,b,a           ; save it above the size
                    sty       <editptr        ; pretend the edit pointer is at the macro
                    lbsr      RotateText      ; move the macro to the end of the text
                    ldd       <bufhead        ; get the header of the current buffer
                    subd      ,s              ; it has moved up by the size of the macro
                    std       <bufhead        ; save its new address
                    ldd       <textstart      ; get the start of the current text
                    subd      ,s              ; it has moved by the same amount
                    std       <textstart      ; save its new address
                    ldd       <textend        ; get the end of the text
                    subd      ,s              ; drop the macro from it
                    std       <textend        ; save the new end
                    puls      x               ; recover the size of the macro
                    puls      b,a             ; recover the old edit pointer
                    pshs      x               ; stack the size for the subtraction
                    subd      ,s++            ; adjust the edit pointer by the size
                    std       <editptr        ; put the edit pointer back
                    pulu      pc,s            ; return to the command loop

* the SHELL command: run a shell with the rest of the command line as
* its parameters and wait for it. An error status from the shell is
* reported like an OS-9 error
CmdShell            pshs      u               ; save the parameter stack
                    ldx       $05,u           ; point at the rest of the command line
                    lbsr      LineLength      ; measure it with its carriage return
                    tfr       d,y             ; pass that as the parameter size
                    tfr       x,u             ; pass the text as the parameter area
                    leax      <ShellName,pcr  ; point at the name of the shell
                    lda       #Objct          ; ask for 6809 object code
                    ldb       #$00            ; ask for no extra data memory
                    os9       F$Fork          ; start the shell
                    lbcs      SystemErr       ; branch if that failed
                    os9       F$Wait          ; wait for the shell to finish
                    tstb                      ; see how it ended
                    lbne      SystemErr       ; branch if it returned an error
                    puls      u               ; recover the parameter stack
                    pulu      pc,s            ; return to the command loop

* the module name the SHELL command forks
ShellName           fcc       "SHELL"         ; name of the module to run
                    fcb       C$CR            ; end of the name

* the V# command: turn verify off for zero and on for any other
* number. Inside a macro the change lasts only until the macro ends.
CmdVerify           ldd       $05,u           ; get the number parameter
                    beq       SetVerify       ; branch if zero to turn verify off with A zero
                    lda       #$01            ; any other number turns verify on
SetVerify           sta       <verifying      ; set the output flag for this level
                    tst       <macrodepth     ; see whether a macro is running
                    bne       VerifyDone      ; branch if so to leave the default alone
                    sta       <verifyset      ; make it the default for command lines too
VerifyDone          pulu      pc,s            ; return to the command loop

* turn output on whatever the verify setting, saving the old flag for
* the routine below. There is only one place to save it, so the calls
* do not nest. A is lost
ForceOutput         lda       <verifying      ; get the output flag
                    sta       <savedverify    ; save it for later
                    inc       <verifying      ; make sure output is on
                    rts                       ; return

* put back the output flag saved by the routine above. A is lost
RestoreOutput       lda       <savedverify    ; get the saved output flag
                    sta       <verifying      ; put it back
                    rts                       ; return

* the [ command: start a loop. A four byte entry goes on the loop
* stack, the pass count and then the address of the command after the
* bracket, which was saved on the system stack when the command was
* called
CmdLoopStart        ldx       ,u              ; get the saved system stack pointer
                    ldx       $02,x           ; get the address of the command after the bracket
                    ldy       <loopptr        ; get the loop stack pointer
                    cmpy      <looplimit      ; see whether there is room for another loop
                    lbls      LoopDepthErr    ; branch if not
                    stx       ,--y            ; push the address to repeat from
                    ldx       #$0000          ; no passes have been made yet
                    stx       ,--y            ; push the pass count
                    sty       <loopptr        ; save the loop stack pointer
                    pulu      pc,s            ; return to the command loop

* the ]# command: end a loop. The entry on top of the loop stack is
* counted up, and until the count reaches the number the next command
* address on the system stack is set back to the start of the loop
CmdLoopEnd          ldx       <loopptr        ; point at the innermost loop
                    ldd       ,x              ; get its pass count
                    addd      #$0001          ; count this pass
                    std       ,x              ; save the new count
                    cmpd      $05,u           ; compare with the number of passes wanted
                    bcs       LoopAgain       ; branch if there are more to do
                    bsr       PopLoop         ; forget the finished loop
                    pulu      pc,s            ; carry on after the bracket
LoopAgain           ldy       $02,x           ; get the address to repeat from
                    ldx       ,u              ; get the saved system stack pointer
                    sty       $02,x           ; make it the address of the next command
                    pulu      pc,s            ; return to the command loop

* drop the innermost loop from the loop stack, or report a bracket
* mismatch if this command level has none open. X is preserved
PopLoop             pshs      x               ; save the text pointer
                    ldx       <loopptr        ; get the loop stack pointer
                    leax      $04,x           ; step over the innermost loop
                    cmpx      <loopfloor      ; see whether this level had a loop open
                    lbhi      CloseBracketErr ; branch if not as the brackets do not match
                    stx       <loopptr        ; save the loop stack pointer
                    puls      pc,x            ; recover the text pointer and return

* the L# command: list lines from the edit pointer, which does not
* move. Output is shown even with verify off
CmdListLines        bsr       ForceOutput     ; show output even with verify off
                    ldx       <editptr        ; start at the edit pointer
                    lbsr      GetRepeatCount  ; get the number of lines wanted
                    beq       ListLinesDone   ; branch if there are none
ListLineLoop        lbsr      PrintLine       ; write the line
                    lbsr      NextLine        ; move to the next line
                    beq       ListLinesDone   ; branch if that was the end of the text
                    lbsr      CountRepeat     ; count the line
                    bne       ListLineLoop    ; branch if there are more to list
ListLinesDone       bsr       RestoreOutput   ; put the output flag back
                    pulu      pc,s            ; return to the command loop

* the X# command: show the text before the edit pointer, which does
* not move. The first line counted is the part of the current line
* before the edit pointer, so X1 shows only that
CmdShowBefore       bsr       ForceOutput     ; show output even with verify off
                    lbsr      GetRepeatCount  ; get the number of lines wanted
                    beq       ShowBeforeDone  ; branch if there are none
                    ldx       <editptr        ; start at the edit pointer
                    lbsr      FindLineStart   ; move to the start of its line
                    bra       CountBackLine   ; count that line first

BackLineLoop        lbsr      PreviousLine    ; move back to the start of the previous line
                    beq       ShowToCursor    ; branch if that is the start of the text
CountBackLine       lbsr      CountRepeat     ; count the line
                    bne       BackLineLoop    ; branch if there are more to go back over
ShowToCursor        pshs      x               ; stack the start of the text to show
                    ldd       <editptr        ; get the edit pointer
                    subd      ,s++            ; work out the number of bytes between them
                    lbsr      PrintText       ; write them
ShowBeforeDone      lbsr      RestoreOutput   ; put the output flag back
                    pulu      pc,s            ; return to the command loop

* the A# command: anchor searches to a column, so that a string only
* matches if it starts there. Zero turns the anchor off, as does the
* start of each command line or macro
CmdAnchor           inc       <anchored       ; turn the search anchor on
                    ldd       $05,u           ; get the column number
                    std       <anchorcol      ; save it as the anchor column
                    bne       AnchorDone      ; branch if it is a real column
                    clr       <anchored       ; turn the anchor off for column zero
AnchorDone          pulu      pc,s            ; return to the command loop

* move X to the anchor column of the next line that has one at or
* after the edit pointer. The second entry tries the line X is on
* first. X is the end of the text if there is no such line. D is
* preserved
NextAnchorLine      lbsr      NextLine        ; move to the next line
                    beq       AnchorReturn    ; branch if there are no more
FindAnchorColumn    pshs      b,a             ; save D
                    ldd       <anchorcol      ; get the anchor column
                    lbsr      GoToColumn      ; move to that column of the line
                    puls      b,a             ; recover D and keep the flags
                    bne       NextAnchorLine  ; try the next line if this one is too short
                    cmpx      <editptr        ; compare with the edit pointer
                    bcs       NextAnchorLine  ; try the next line if the column is before it
AnchorReturn        rts                       ; return

* jump to the search routine whose address is in <searchvec, so that
* an external module can replace the one below. All registers are
* passed on: the address is put on the stack and pulled into PC
CallSearcher        pshs      y,x             ; save X and make room for an address
                    ldx       <searchvec      ; get the address of the search routine
                    stx       $02,s           ; put it where the return will find it
                    puls      pc,x            ; recover X and jump to the routine

* the standard search routine: look for a delimited string from the
* edit pointer, or only in the anchor column if that is set. Y points
* at the opening delimiter. Returns carry clear and X at the match, or
* carry set if there is none. D and Y are preserved
FindString          pshs      y,b,a           ; save the registers
                    ldx       <editptr        ; start at the edit pointer
                    lda       ,y+             ; get the delimiter and step over it
                    tst       <anchored       ; see whether the search is anchored
                    beq       MatchHereLoop   ; branch if not
                    bsr       FindAnchorColumn ; move to the first anchor column
MatchHereLoop       pshs      y,x             ; save the start of the text and of the string
MatchCharLoop       cmpa      ,y              ; see whether the whole string has matched
                    beq       FindStringReturn ; branch if so with carry clear
                    ldb       ,y+             ; get the next character of the string
                    cmpx      <textend        ; see whether the text has run out
                    bcc       StringNotFound  ; branch if so
                    cmpb      ,x+             ; compare with the next character of the text
                    beq       MatchCharLoop   ; branch if it matches
                    puls      y,x             ; go back to the start of both
                    leax      $01,x           ; try one character further on
                    tst       <anchored       ; see whether the search is anchored
                    beq       MatchHereLoop   ; branch if not
                    bsr       NextAnchorLine  ; move to the anchor column of a later line
                    bra       MatchHereLoop   ; try to match there

StringNotFound      orcc      #Carry          ; carry set means not found
                    bra       FindStringReturn ; go and return it

                    andcc     #^Carry         ; never reached
FindStringReturn    puls      y,x             ; recover the start of the match
                    puls      pc,y,b,a        ; recover the registers and return

* a search or change ran out of matches: set the fail flag unless the
* count was a star, and write the not found message if the command was
* typed rather than run from a macro. Ends the command
SearchFailed        lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    tst       <macrodepth     ; see whether a macro is running
                    bne       SearchFailedDone ; branch if so to stay silent
                    tst       <failed         ; see whether the command failed
                    beq       SearchFailedDone ; branch if not
                    inc       <failtold       ; note that the failure has been reported
                    lbsr      ForceOutput     ; show output even with verify off
                    leax      >MsgNotFound,pcr ; point at the not found message
                    lbsr      PrintMessage    ; write it on a new line
                    lbsr      RestoreOutput   ; put the output flag back
SearchFailedDone    pulu      pc,s            ; return to the command loop

* find the string parameter as many times as the first number says,
* writing each line with a match and leaving the edit pointer after
* the last match. Carry is set if the matches ran out. The registers
* are preserved
SearchText          pshs      y,x,b,a         ; save the registers
                    lbsr      GetRepeatCount  ; get the number of matches wanted
                    andcc     #^Carry         ; carry clear means no failure
                    beq       SearchTextReturn ; branch if none are wanted
                    ldx       $05,u           ; point at the search string
                    lbsr      StringLength    ; measure it into D
SearchNextLoop      ldy       $05,u           ; point at the search string
                    bsr       CallSearcher    ; look for it from the edit pointer
                    bcs       SearchTextReturn ; branch if it is not found
                    lbsr      PrintWholeLine  ; write the line holding the match
                    leax      d,x             ; step over the match
                    stx       <editptr        ; leave the edit pointer after it
                    lbsr      CountRepeat     ; count the match
                    bne       SearchNextLoop  ; branch if there are more to find
                    andcc     #^Carry         ; carry clear means no failure
SearchTextReturn    puls      pc,y,x,b,a      ; recover the registers and return

* replace the first string parameter by the second as many times as
* the number says, writing each changed line and leaving the edit
* pointer after the last replacement. The strings are 7 and 5 bytes up
* the parameter stack, last one lowest. Carry is set if the matches
* ran out. The registers are preserved
ChangeText          pshs      y,x,b,a         ; save the registers
                    lbsr      GetRepeatCount  ; get the number of changes wanted
                    andcc     #^Carry         ; carry clear means no failure
                    beq       ChangeTextReturn ; branch if none are wanted
                    ldx       $05,u           ; point at the replacement string
                    lbsr      StringLength    ; measure it
                    pshs      b,a             ; save its length
                    ldx       $07,u           ; point at the search string
                    lbsr      StringLength    ; measure it
                    pshs      b,a             ; save its length on top
ChangeNextLoop      ldd       $02,s           ; get the length of the replacement
                    subd      ,s              ; work out how much the text will grow
                    lbsr      CheckRoom       ; make sure there is room for that
                    ldy       $07,u           ; point at the search string
                    lbsr      CallSearcher    ; look for it from the edit pointer
                    bcs       DropLengths     ; branch if it is not found
                    stx       <editptr        ; move the edit pointer to the match
                    ldd       ,s              ; get the length of the search string
                    lbsr      DeleteText      ; delete the match
                    ldx       $05,u           ; point at the replacement string
                    leax      $01,x           ; step over its delimiter
                    ldd       $02,s           ; get the length of the replacement
                    lbsr      InsertText      ; insert it and move the edit pointer past it
                    ldx       <editptr        ; point at the changed text
                    lbsr      PrintWholeLine  ; write the line it is on
                    lbsr      CountRepeat     ; count the change
                    bne       ChangeNextLoop  ; branch if there are more to make
                    andcc     #^Carry         ; carry clear means no failure
DropLengths         leas      $04,s           ; drop the two lengths and keep carry
ChangeTextReturn    puls      pc,y,x,b,a      ; recover the registers and return

* the SEARCH#$ command: find a string and leave the edit pointer after
* the match
CmdSearch           lbsr      SearchText      ; find the string the number of times wanted
                    lbcs      SearchFailed    ; branch if it ran out of matches
                    rts                       ; return to the command loop

* the CHANGE#$$ command: replace a string and leave the edit pointer
* after the replacement
CmdChange           lbsr      ChangeText      ; change the string the number of times wanted
                    lbcs      SearchFailed    ; branch if it ran out of matches
                    rts                       ; return to the command loop

* the C#$$ command: replace a string, then move the edit pointer to
* the start of the line. It shares the end of the S command
CmdChangeShort      ldx       <editptr        ; remember the edit pointer
                    lbsr      ChangeText      ; change the string the number of times wanted
                    bra       CursorToLine    ; go and tidy the edit pointer

* the S#$ command: find a string, then move the edit pointer to the
* start of the line holding the match
CmdSearchShort      ldx       <editptr        ; remember the edit pointer
                    lbsr      SearchText      ; find the string the number of times wanted
CursorToLine        pshs      cc              ; save the result in carry
                    cmpx      <editptr        ; see whether the edit pointer moved
                    beq       CheckSearchResult ; branch if not
                    ldx       <editptr        ; get the new edit pointer
                    lbsr      FindLineStart   ; move back to the start of its line
                    stx       <editptr        ; leave the edit pointer there
CheckSearchResult   puls      cc              ; recover the result
                    lbcs      SearchFailed    ; branch if it ran out of matches
                    rts                       ; return to the command loop

* the E#$ command: add a string to the end of the current line and of
* the lines after it, as many as the number says. Each line is written
* and the edit pointer ends at the line after the last
CmdExtend           lbsr      GetRepeatCount  ; get the number of lines wanted
                    beq       ExtendDone      ; branch if there are none
                    ldx       $05,u           ; point at the string to add
                    lbsr      StringLength    ; measure it
                    leax      $01,x           ; step over its delimiter
ExtendLineLoop      pshs      x,b,a           ; save the text and length of the string
                    ldx       <editptr        ; get the edit pointer
                    cmpx      <textend        ; compare with the end of the text
                    bcs       ExtendThisLine  ; branch if there is a line to extend
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       ExtendDone      ; go and return

ExtendThisLine      lbsr      FindLineEnd     ; move to the end of the line
                    ldd       ,s              ; get the length of the string
                    lbsr      CheckRoom       ; make sure there is room for it
                    stx       <editptr        ; move the edit pointer to the end of the line
                    ldx       $02,s           ; point at the string
                    lbsr      InsertText      ; insert it there
                    ldx       <editptr        ; point after the new text
                    lbsr      PrintWholeLine  ; write the extended line
                    lbsr      NextLine        ; move to the next line
                    stx       <editptr        ; leave the edit pointer there
                    puls      x,b,a           ; recover the text and length of the string
                    lbsr      CountRepeat     ; count the line
                    bne       ExtendLineLoop  ; branch if there are more to extend
ExtendDone          pulu      pc,s            ; return to the command loop

* move X to a column of the line it is on, counting from one, with the
* column number in D. Returns zero set and D zero if the column was
* reached. Otherwise X is at the end of the line or text and D is the
* number of columns missing plus one. Column zero does nothing
GoToColumn          pshs      y               ; save Y
                    cmpd      #$0000          ; see whether the column is zero
                    beq       GoToColumnReturn ; branch if so as there is nowhere to go
                    tfr       d,y             ; use Y to count the columns
                    lbsr      FindLineStart   ; move to the start of the line
ColumnLoop          lda       ,x              ; get the character in this column
                    cmpa      #C$CR           ; see whether it ends the line
                    beq       ColumnShortfall ; branch if so
                    cmpx      <textend        ; see whether the text has run out
                    bcc       ColumnShortfall ; branch if so
                    leax      $01,x           ; move to the next column
                    leay      -$01,y          ; count the column
                    bne       ColumnLoop      ; branch if there are more
                    leax      -$01,x          ; go back to the column wanted
ColumnShortfall     tfr       y,d             ; return the number of columns not reached
                    cmpd      #$0000          ; set the zero flag if the column was reached
GoToColumnReturn    puls      pc,y            ; recover Y and return

* the T# command: move the edit pointer to a column of the current
* line, inserting spaces if the line is too short. The number
* parameter is also the repeat count, so storing the shortfall there
* makes the counting routine count the spaces
CmdTab              lbsr      GetRepeatCount  ; get the column number
                    beq       TabDone         ; branch if it is zero
                    ldx       <editptr        ; start at the edit pointer
                    ldd       $05,u           ; get the column number
                    bsr       GoToColumn      ; move to that column of the line
                    stx       <editptr        ; leave the edit pointer as near as it got
                    std       $05,u           ; use the shortfall as the repeat count
                    beq       TabDone         ; branch if the column was reached
                    tfr       d,y             ; copy the shortfall
                    lbsr      CountRepeat     ; take one off as columns count from one
                    beq       TabDone         ; branch if no padding is needed
                    leay      -$01,y          ; Y is the number of spaces to insert
                    lda       #C$SPAC         ; pad with spaces
                    ldx       <textend        ; build them in the free memory after the text
                    pshs      x               ; save where they start
PadSpacesLoop       cmpx      <memend         ; see whether memory has run out
                    lbcc      NoRoomErr       ; branch if so
                    sta       ,x+             ; store a space
                    lbsr      CountRepeat     ; count it
                    bne       PadSpacesLoop   ; branch if there are more to store
                    tfr       y,d             ; get the number of spaces
                    puls      x               ; point at the first of them
                    lbsr      InsertText      ; insert them at the edit pointer
TabDone             pulu      pc,s            ; return to the command loop

* the I#$ command: insert a line made of a number of copies of a
* string at the edit pointer, then write it. The copies are built in
* the free memory after the text and rotated into place
CmdInsert           lbsr      GetRepeatCount  ; get the number of copies wanted
                    beq       InsertDone      ; branch if there are none
                    ldx       <editptr        ; get the edit pointer
                    lbsr      FindLineStart   ; find the start of its line
                    pshs      x               ; save it for showing the line
                    ldx       $05,u           ; point at the string parameter
                    lbsr      StringLength    ; measure it
                    leax      $01,x           ; step over its delimiter
                    ldy       <textend        ; build the line in the free memory after the text
InsertCopyLoop      bsr       CopyBytes       ; add one copy of the string
                    lbeq      NoRoomErr       ; branch if memory has run out
                    lbsr      CountRepeat     ; count the copy
                    bne       InsertCopyLoop  ; branch if there are more to add
                    ldx       <textend        ; point at the finished copies
                    tfr       y,d             ; get where they end
                    subd      <textend        ; work out their length
                    bsr       InsertText      ; insert them at the edit pointer
                    lda       #C$CR           ; end the line with a carriage return
                    bsr       InsertChar      ; insert that too
                    ldx       ,s              ; point at the start of the line
                    ldd       <editptr        ; get the edit pointer after the new text
                    subd      ,s++            ; work out the length of the new line
                    lbsr      PrintText       ; write it
InsertDone          pulu      pc,s            ; return to the command loop

* copy D bytes from X to Y, stopping if Y reaches the end of memory.
* Returns Y after the last byte stored, with zero clear if all were
* copied and zero set if memory ran out. D, X and U are preserved
CopyBytes           pshs      u,x,b,a         ; save the registers
                    tfr       d,u             ; use U to count the bytes
CopyByteLoop        cmpy      <memend         ; see whether memory has run out
                    bcc       CopyNoRoom      ; branch if so
                    cmpu      #$0000          ; see whether all bytes are copied
                    beq       CopyComplete    ; branch if so
                    lda       ,x+             ; get a byte
                    sta       ,y+             ; store the copy
                    leau      -$01,u          ; count it
                    bra       CopyByteLoop    ; go back for the next byte

CopyComplete        andcc     #^Zero          ; zero clear means it all fitted
                    puls      pc,u,x,b,a      ; recover the registers and return

CopyNoRoom          orcc      #Zero           ; zero set means memory ran out
                    puls      pc,u,x,b,a      ; recover the registers and return

* insert the character in A at the edit pointer. D and X are preserved
InsertChar          pshs      x,b,a           ; put the character on the stack
                    tfr       s,x             ; point at it there
                    ldd       #$0001          ; insert one byte
                    bsr       InsertText      ; put it in at the edit pointer
                    puls      pc,x,b,a        ; recover the registers and return

* make sure the text can grow by D bytes, or report a full workspace
* and end the command. D and X are preserved
CheckRoom           pshs      x               ; save X
                    ldx       <textend        ; get the end of the text
                    leax      d,x             ; work out where it would move to
                    cmpx      <memend         ; compare with the end of memory
                    lbcc      NoRoomErr       ; report a full workspace if it would not fit
                    puls      pc,x            ; recover X and return

* copy D bytes from X to the end of the text and move the end past
* them. Ends the command if the workspace is full. D, X and Y are
* preserved
AppendText          pshs      y               ; save Y
                    ldy       <textend        ; copy to the end of the text
                    bsr       CopyBytes       ; add the bytes there
                    lbeq      NoRoomErr       ; branch if memory has run out
                    sty       <textend        ; save the new end of the text
                    puls      pc,y            ; recover Y and return

* insert the line at X, with its carriage return, at the edit pointer.
* Falls into the next routine with the length in D
InsertLine          lda       #C$CR           ; measure up to a carriage return
                    lbsr      LengthToChar    ; get the length of the line into D

* insert D bytes from X at the edit pointer and move the edit pointer
* past them. They are first added at the end of the text and then
* rotated into place
InsertText          bsr       AppendText      ; add the bytes to the end of the text
                    bsr       MoveTailToCursor ; bring them round to the edit pointer
                    addd      <editptr        ; work out the address after them
                    std       <editptr        ; move the edit pointer there
                    rts                       ; return

* rotate the text between the edit pointer and the end so that the
* first D bytes come last and the rest move down. No spare memory is
* needed: each byte goes straight to its final place, following a
* cycle of moves until it returns to its start and then beginning the
* next one a byte lower. The edit pointer and the end do not change
* and the registers are preserved
RotateText          pshs      u,y,x,b,a       ; save the registers
                    cmpd      #$0000          ; see whether there is anything to move
                    beq       RotateReturn    ; branch if not
                    std       <rotcount       ; save the distance each byte moves down
                    ldd       <editptr        ; get the edit pointer
                    subd      <textend        ; less the end of the text
                    tfr       d,y             ; Y counts the bytes up from minus the length
                    addd      ,s              ; add the distance
                    std       <rotstep        ; save the offset for sources that wrap round
                    ldd       <textend        ; get the end of the text
                    subd      <rotcount       ; less the distance
                    std       <rotwrap        ; save where the wrapped part begins
                    ldx       <textend        ; point after the last byte
                    lda       ,-x             ; take out the last byte
                    stx       <cyclestart     ; the first cycle starts there
                    sta       <heldchar       ; keep its byte until the cycle ends
                    bra       RotateWrapOffset ; the last byte is filled from a wrapped source

RotateWrapped       cmpx      <cyclestart     ; see whether the cycle has come back to its start
                    bne       RotateCount     ; branch if not
                    lda       <heldchar       ; get the byte taken out at the start
                    sta       ,u              ; put it in the last gap
                    lda       ,-x             ; take out the byte below the old start
                    stx       <cyclestart     ; the next cycle starts there
                    sta       <heldchar       ; keep its byte until the cycle ends
RotateCount         leay      $01,y           ; count the byte just moved
                    beq       RotateReturn    ; branch if all have moved
RotateWrapOffset    ldd       <rotstep        ; get the offset for a wrapped source
RotateByteLoop      tfr       x,u             ; the last source is the next gap to fill
                    leax      d,x             ; work out where its byte comes from
                    lda       ,x              ; get that byte
                    sta       ,u              ; move it into the gap
                    cmpx      <rotwrap        ; see whether the source is in the wrapped part
                    bcc       RotateWrapped   ; branch if so
                    ldd       <rotcount       ; get the offset for a plain source
                    leay      $01,y           ; count the byte just moved
                    bne       RotateByteLoop  ; branch if there are more to move
RotateReturn        puls      pc,u,y,x,b,a    ; recover the registers and return

* rotate the text so that its last D bytes come to the edit pointer
* and the rest follow them. D is preserved
MoveTailToCursor    pshs      b,a             ; save the number of bytes to bring round
                    ldd       <textend        ; get the end of the text
                    subd      <editptr        ; work out the length from the edit pointer
                    subd      ,s              ; leave out the bytes to bring round
                    bsr       RotateText      ; move all the others after them
                    puls      pc,b,a          ; recover D and return

* command G#: get lines from the secondary buffer, the one used before
* the current one. The first # lines of that buffer are taken out of
* it and put just above the edit pointer of the current buffer. The
* header of a buffer holds its size at 0, the offset of its edit
* pointer at 2, its type at 4 and its number at 5, and 11 bytes later
* the text starts. Asking for more lines than there are sets the fail
* flag
CmdGetLines         lbsr      GetRepeatCount  ; see how many lines were asked for
                    beq       GetLinesDone    ; branch if none
                    ldd       <otherbuf       ; take the number of the secondary buffer
                    lbsr      FindBuffer      ; find that buffer
                    pshs      x               ; save the address of its header
                    ldd       ,x              ; get the size of that buffer
                    leay      d,x             ; point past its last byte
                    leax      $0B,x           ; point at its first byte of text
                    pshs      x               ; save where the moved text starts
GetLineLoop         pshs      y               ; put the buffer end where it can be compared
                    cmpx      ,s++            ; see if all of that buffer is taken
                    bne       GetNextLine     ; branch if not
                    lbsr      FailUnlessStar  ; record that the command failed
                    bra       MoveGotLines    ; move the lines there were

GetNextLine         lbsr      NextLineToY     ; step past the next line of that buffer
                    beq       MoveGotLines    ; branch if the text ran out
                    lbsr      CountRepeat     ; count the line
                    bne       GetLineLoop     ; go back for more if any are left

* X is the end of the lines to take. Correct the header of the
* secondary buffer and the addresses of the current one, then rotate
* the memory between the lines and the edit pointer by the byte count.
* The end of the text is borrowed as the end of the rotation
MoveGotLines        tfr       x,d             ; copy the end of the lines to take
                    subd      ,s              ; get the number of bytes to move
                    puls      y,x             ; recover the start of the text and the header
                    pshs      b,a             ; keep the byte count
                    lbsr      PrintText       ; show the lines if verify is on
                    ldd       $02,y           ; get the edit pointer offset of that buffer
                    subd      #$000B          ; make it relative to the text
                    subd      ,s              ; take off the bytes that are leaving
                    bcc       StoreGetPointer ; branch if the pointer was past them
                    ldd       #$0000          ; leave the pointer at the start of the text
StoreGetPointer     addd      #$000B          ; count the buffer header again
                    std       $02,y           ; store the new edit pointer offset
                    ldd       ,y              ; get the size of that buffer
                    subd      ,s              ; take off the bytes that are leaving
                    std       ,y              ; store the smaller size
                    ldd       <bufhead        ; get the header address of the current buffer
                    subd      ,s              ; it moves up by the same count
                    std       <bufhead        ; store the new header address
                    ldd       <textstart      ; get the text start of the current buffer
                    subd      ,s              ; it moves up as well
                    std       <textstart      ; store the new text start
                    puls      b,a             ; recover the byte count
                    ldy       <editptr        ; keep the current edit pointer
                    stx       <editptr        ; start the rotation at the lines to move
                    ldx       <textend        ; keep the end of the text
                    sty       <textend        ; end the rotation at the edit pointer
                    lbsr      RotateText      ; rotate the lines to just above the edit pointer
                    stx       <textend        ; put the end of the text back
                    sty       <editptr        ; put the edit pointer back
GetLinesDone        pulu      pc,s            ; return to the command loop

* command P#: put lines into the secondary buffer. The next # lines
* from the edit pointer on leave the current buffer and go in at the
* edit pointer of the secondary buffer, which ends up after them.
* Asking for more lines than there are sets the fail flag
CmdPutLines         lbsr      GetRepeatCount  ; see how many lines were asked for
                    beq       PutLinesDone    ; branch if none
                    ldx       <textend        ; get the end of the text
                    pshs      x               ; save it for after the move
                    ldd       <otherbuf       ; take the number of the secondary buffer
                    lbsr      FindBuffer      ; find that buffer
                    pshs      x               ; save the address of its header
                    ldx       <editptr        ; start at the edit pointer
                    pshs      x               ; save where the moved text starts
PutLineLoop         cmpx      <textend        ; see if the end of the text is reached
                    bcs       PutNextLine     ; branch if not
                    lbsr      FailUnlessStar  ; record that the command failed
                    bra       MovePutLines    ; move the lines there were

PutNextLine         lbsr      NextLine        ; step past the next line
                    beq       MovePutLines    ; branch if the text ran out
                    lbsr      CountRepeat     ; count the line
                    bne       PutLineLoop     ; go back for more if any are left

* X is the end of the lines to move. Correct the header of the
* secondary buffer and the addresses of the current one, then rotate
* the memory between the edit pointer of the secondary buffer and the
* end of the lines
MovePutLines        tfr       x,d             ; copy the end of the lines to move
                    subd      ,s              ; get the number of bytes to move
                    puls      y,x             ; recover the edit pointer and the header
                    lbsr      PrintText       ; show the lines if verify is on
                    leax      d,x             ; point past the lines again
                    pshs      x,b,a           ; save the byte count and that address
                    stx       <textend        ; end the rotation after the lines
                    ldd       ,y              ; get the size of the secondary buffer
                    addd      ,s              ; add the bytes that are arriving
                    std       ,y              ; store the larger size
                    ldd       $02,y           ; get its edit pointer offset
                    leax      d,y             ; turn it into an address
                    stx       <editptr        ; start the rotation there
                    addd      ,s              ; move the offset past the new lines
                    std       $02,y           ; store the new edit pointer offset
                    ldd       <bufhead        ; get the header address of the current buffer
                    addd      ,s              ; it moves down by the byte count
                    std       <bufhead        ; store the new header address
                    ldd       <textstart      ; get the text start of the current buffer
                    addd      ,s              ; it moves down as well
                    std       <textstart      ; store the new text start
                    puls      y,x,b,a         ; recover the count and the new edit pointer and the text end
                    lbsr      MoveTailToCursor ; rotate the lines into the secondary buffer
                    stx       <editptr        ; leave the edit pointer after the moved lines
                    sty       <textend        ; put the end of the text back
PutLinesDone        pulu      pc,s            ; return to the command loop

* command R#: read # lines from the input file of this buffer and
* insert them above the edit pointer. The lines are collected past the
* end of the text first. A line longer than 128 bytes arrives in
* pieces and each piece counts as a line
CmdReadLines        tst       <readopen       ; see if the input file is open
                    beq       InputEnded      ; branch if not
                    lbsr      GetRepeatCount  ; see how many lines were asked for
                    beq       ReadLinesDone   ; branch if none
                    ldx       <textend        ; collect the lines past the end of the text
ReadLineLoop        leay      >$0080,x        ; allow for a line of full length
                    cmpy      <memend         ; see if it fits in the workspace
                    bls       ReadNextLine    ; branch if it does
                    bsr       InsertLinesRead ; insert the lines read so far
                    lbra      NoRoomErr       ; report that the workspace is full

ReadNextLine        lda       <readpath       ; take the input path
                    ldy       #$0080          ; allow 128 bytes for a line
                    os9       I$ReadLn        ; read the next line of the file
                    bcc       CountLineRead   ; branch if there was one
                    pshs      b               ; save the error code
                    bsr       InsertLinesRead ; insert the lines read so far
                    puls      b               ; recover the error code
                    cmpb      #E$EOF          ; see if the file has ended
                    lbne      SystemErr       ; report any other error

* the input file has ended or was closed before. Close it unless it is
* the file the editor was started with, set the fail flag and say so
* unless a macro is running
                    ldd       <readpath       ; get the input path and its open flag
                    cmpd      <inpath         ; see if it is the initial input file
                    beq       InputEnded      ; branch if so and leave the path open
                    os9       I$Close         ; close the file named by the read command
                    lbcs      SystemErr       ; report the error if that failed
InputEnded          clr       <readopen       ; mark the input file as closed
                    lbsr      FailUnlessStar  ; record that the command failed
                    tst       <macrodepth     ; see if the command came from a macro
                    bne       ReadEndQuiet    ; branch if so and stay silent
                    leax      >MsgEndOfFile,pcr ; point at the end of file message
                    lbsr      PrintMessage    ; show it
ReadEndQuiet        bra       ReadLinesDone   ; return to the command loop

CountLineRead       tfr       y,d             ; copy the length of the line
                    leax      d,x             ; step past the line
                    lbsr      CountRepeat     ; count the line
                    bne       ReadLineLoop    ; go back for more if any are left

* insert the lines collected past the end of the text at the edit
* pointer and show them if verify is on. X points past the last one
InsertLinesRead     tfr       x,d             ; copy the end of the new lines
                    subd      <textend        ; get the number of bytes read
                    ldx       <editptr        ; get the edit pointer
                    pshs      x,b,a           ; save the count and the start of the insertion
                    ldx       <textend        ; point at the lines read
                    lbsr      InsertText      ; insert them at the edit pointer
                    puls      x,b,a           ; recover the count and the start
                    lbsr      PrintText       ; show the new lines if verify is on
ReadLinesDone       rts                       ; return to the caller

* command W#: write # lines from the edit pointer on to the output
* file of this buffer and delete them from the buffer. Running out of
* text sets the fail flag and shows a message
CmdWriteLines       tst       <writeopen      ; see if the output file is open
                    lbeq      FileClosedErr   ; report that the file is closed if not
                    lbsr      GetRepeatCount  ; see how many lines were asked for
                    beq       WriteLinesDone  ; branch if none
                    ldy       <editptr        ; start at the edit pointer
WriteLineLoop       tfr       y,x             ; point at the next line to write
                    lbsr      LineLength      ; measure the line
                    bne       WriteNextLine   ; branch if there is one
                    bsr       DropWrittenLines ; delete the lines already written
                    lbsr      FailUnlessStar  ; record that the command failed
                    leax      >MsgEndOfText,pcr ; point at the end of text message
                    lbsr      PrintMessage    ; show it
                    rts                       ; return to the command loop

WriteNextLine       leay      d,x             ; point past the line
                    lda       <writepath      ; take the output path
                    lbsr      WriteTextLine   ; write the line to the file
                    lbsr      CountRepeat     ; count the line
                    bne       WriteLineLoop   ; go back for more if any are left

* delete the text from the edit pointer up to Y, which is already
* written, and show it if verify is on
DropWrittenLines    ldx       <editptr        ; point at the first line written
                    tfr       y,d             ; copy the end of the written lines
                    subd      <editptr        ; get the number of bytes written
                    lbsr      PrintText       ; show the lines if verify is on
                    lbsr      DeleteText      ; delete them from the buffer
WriteLinesDone      rts                       ; return to the caller

* command READ$: close the input file of this buffer and open the
* named file for reading. An empty name goes back to the file the
* editor was started with, which is never closed here
CmdOpenInput        ldd       <readpath       ; get the input path and its open flag
                    cmpd      <inpath         ; see if it is the initial input file
                    beq       GetInputName    ; branch if so and leave the path open
                    tstb                      ; see if the file is still open
                    beq       GetInputName    ; branch if not
                    os9       I$Close         ; close the previous input file
                    lbcs      SystemErr       ; report the error if that failed
                    clr       <readopen       ; mark the input file as closed
GetInputName        ldx       $05,u           ; point at the file name parameter
                    ldb       ,x+             ; get the delimiter and step past it
                    cmpb      ,x              ; see if the name is empty
                    bne       OpenInput       ; branch if not
                    ldd       <inpath         ; get the initial input path and its flag
                    std       <readpath       ; make it the input file again
                    pulu      pc,s            ; return to the command loop
OpenInput           lbsr      CheckFileName   ; check the file name
                    lbne      BadPathErr      ; report a bad path name
                    lda       #READ.          ; ask for read access
                    os9       I$Open          ; open the new input file
                    lbcs      SystemErr       ; report the error if that failed
                    ldb       #$01            ; mark the path as open
                    std       <readpath       ; make it the input file of this buffer
                    pulu      pc,s            ; return to the command loop

* command WRITE$: close the output file of this buffer and create the
* named file for writing. An empty name goes back to the initial
* output file, which is never closed here
CmdOpenOutput       ldd       <writepath      ; get the output path and its open flag
                    cmpd      <outpath        ; see if it is the initial output file
                    beq       GetOutputName   ; branch if so and leave the path open
                    tstb                      ; see if the file is still open
                    beq       GetOutputName   ; branch if not
                    os9       I$Close         ; close the previous output file
                    lbcs      SystemErr       ; report the error if that failed
                    clr       <writeopen      ; mark the output file as closed
GetOutputName       ldx       $05,u           ; point at the file name parameter
                    ldb       ,x+             ; get the delimiter and step past it
                    cmpb      ,x              ; see if the name is empty
                    bne       CreateWriteFile ; branch if not
                    ldd       <outpath        ; get the initial output path and its flag
                    std       <writepath      ; make it the output file again
                    pulu      pc,s            ; return to the command loop
CreateWriteFile     lbsr      CheckFileName   ; check the file name
                    lbne      BadPathErr      ; report a bad path name
                    ldd       #WRITE.*256+UPDAT.+PREAD.+PWRIT. ; write access with read and write for owner and public
                    os9       I$Create        ; create the new output file
                    lbcs      SystemErr       ; report the error if that failed
                    ldb       #$01            ; mark the path as open
                    std       <writepath      ; make it the output file of this buffer
                    pulu      pc,s            ; return to the command loop

* command LOAD$: load the macros in the named file. The file holds
* whole macro buffers, each with its header, as SAVE writes them. Each
* one is read in past the end of the text and rotated to the start of
* the workspace, above all the other buffers. A macro whose name is
* already in use is left out
CmdLoadMacros       ldx       $05,u           ; point at the file name parameter
                    ldb       ,x+             ; get the delimiter and step past it
                    lbsr      CheckFileName   ; check the file name
                    lbne      BadPathErr      ; report a bad path name
                    lda       #READ.          ; ask for read access
                    os9       I$Open          ; open the macro file
                    lbcs      SystemErr       ; report the error if that failed
                    sta       <macropath      ; keep its path
LoadMacroLoop       ldx       <textend        ; read past the end of the text
                    ldy       #$000B          ; ask for a buffer header
                    bsr       CheckReadRoom   ; make sure that it fits
                    lda       <macropath      ; take the macro file path
                    os9       I$Read          ; read the header of the next macro
                    bcs       CloseMacroFile  ; branch if there is none
                    lda       $04,x           ; get the buffer type
                    cmpa      #'M             ; see if it is a macro
                    beq       LoadMacroText   ; branch if so
                    ldd       $05,x           ; get the buffer number
                    beq       LoadMacroText   ; accept a header with number zero
                    ldb       #E$EOF          ; treat anything else as the end of the file
                    bra       CloseMacroFile  ; finish the load

LoadMacroText       clr       $08,x           ; mark its input file as closed
                    clr       $0A,x           ; mark its output file as closed
                    ldd       ,x              ; get the size of the macro
                    subd      #$000B          ; leave out the header already read
                    tfr       d,y             ; ask for the rest of it
                    leax      $0B,x           ; read it in after the header
                    bsr       CheckReadRoom   ; make sure that it fits
                    lda       <macropath      ; take the macro file path
                    os9       I$Read          ; read the text of the macro
                    bcc       AddLoadedMacro  ; branch if that worked

* B is the error code. Close the macro file, then return quietly at
* the end of the file or report any other error
CloseMacroFile      pshs      b               ; save the error code
                    lda       <macropath      ; take the macro file path
                    os9       I$Close         ; close the macro file
                    puls      b               ; recover the error code
                    cmpb      #E$EOF          ; see if the file just ended
                    lbne      SystemErr       ; report any other error
                    pulu      pc,s            ; return to the command loop

* the macro is in memory past the end of the text
AddLoadedMacro      lbsr      SkipSpacesX     ; skip to the name of the macro
                    pshs      x               ; save where the name is
                    lbsr      FindMacro       ; look for a macro of the same name
                    puls      x               ; recover the address of the name
                    bne       LoadMacroLoop   ; leave out a macro that exists already
                    lbsr      PrintLine       ; show the name line if verify is on
                    ldx       <textend        ; point at the new macro
                    ldd       ,x              ; get its size
                    ldy       <editptr        ; keep the edit pointer
                    leax      d,x             ; point past the macro
                    stx       <textend        ; make it part of the workspace
                    pshs      y,b,a           ; save the size and the edit pointer
                    ldx       <workstart      ; point at the first buffer
                    stx       <editptr        ; rotate from there
                    lbsr      MoveTailToCursor ; move the macro above all the buffers
                    ldd       <bufhead        ; get the header address of the current buffer
                    addd      ,s              ; it moves down by the size of the macro
                    std       <bufhead        ; store the new header address
                    ldd       <textstart      ; get the text start of the current buffer
                    addd      ,s              ; it moves down as well
                    std       <textstart      ; store the new text start
                    puls      y,b,a           ; recover the size and the edit pointer
                    leay      d,y             ; move the edit pointer down too
                    sty       <editptr        ; put it back
                    bra       LoadMacroLoop   ; go and load the next macro

* check that Y bytes fit at X below the end of the text. Returns with
* all registers unchanged, or goes to the workspace full error
CheckReadRoom       pshs      y,b,a           ; save the byte count for the caller
                    tfr       y,d             ; copy the byte count
                    leay      d,x             ; point past the last byte wanted
                    cmpy      <memend         ; see if that is inside the workspace
                    lbcc      NoRoomErr       ; report that the workspace is full if not
                    puls      pc,y,b,a        ; return with the registers unchanged

* check the file name at X, which ends with the delimiter in B.
* Returns X at the name without leading spaces and Z set if its first
* part is a legal name that stops before the delimiter, or Z clear if
* not
CheckFileName       lbsr      SkipSpacesX     ; skip to the start of the name
                    pshs      y,x             ; save its address for the caller
                    leay      ,x              ; start looking at the name
FindNameEndLoop     cmpb      ,y+             ; see if this is the closing delimiter
                    bne       FindNameEndLoop ; go on until it is
                    pshs      y               ; save the address after the delimiter
                    lbsr      CheckPathName   ; parse the first part of the path name
                    bcs       FileNameErr     ; branch if it is not a legal name
                    cmpy      ,s++            ; see if the name stops before the delimiter
                    bcc       FileNameErr     ; branch if it runs past it
                    orcc      #Zero           ; tell the caller that the name is good
                    puls      pc,y,x          ; return with the address of the name

FileNameErr         andcc     #^Zero          ; tell the caller that the name is bad
                    puls      pc,y,x          ; return to the caller

* command SAVE$$: save macros to a file. The first string is a list of
* macro names and the second the file name. The addresses of the
* macros are stacked above an end marker, so they are written in
* reverse order
CmdSaveMacros       ldx       #$FFFF          ; take a value that no macro can have as address
                    pshs      x               ; mark the end of the list of macros
                    ldx       $07,u           ; point at the list of macro names
                    leax      $01,x           ; step past its delimiter
                    lbsr      SkipSpacesX     ; skip to the first name
SaveNameLoop        lbsr      FindMacro       ; find the macro with this name
                    lbeq      NoMacroErr      ; report that it was not found
                    pshs      b,a             ; add its address to the list on the stack
                    lbsr      SkipSpacesX     ; skip to whatever follows the name
                    ldy       $07,u           ; point at the opening delimiter
                    cmpa      ,y              ; see if the list of names ends here
                    bne       SaveNameLoop    ; go back for the next name if not
                    ldx       $05,u           ; point at the file name parameter
                    ldb       ,x+             ; get the delimiter and step past it
                    bsr       CheckFileName   ; check the file name
                    lbne      BadPathErr      ; report a bad path name
                    ldd       #WRITE.*256+UPDAT.+PREAD.+PWRIT. ; write access with read and write for owner and public
                    os9       I$Create        ; create the macro file
                    lbcs      SystemErr       ; report the error if that failed
                    sta       <macropath      ; keep its path

* write each macro on the stack with its header, up to the end marker
SaveMacroLoop       puls      x               ; take the next macro off the list
                    cmpx      #$FFFF          ; see if it is the end marker
                    beq       SaveMacrosDone  ; branch if all are written
                    ldd       #$0000          ; a saved macro has buffer number zero
                    std       $05,x           ; store it in the header
                    ldy       ,x              ; write as many bytes as the macro has
                    lda       <macropath      ; take the macro file path
                    os9       I$Write         ; write the header and the text
                    bcc       SaveMacroLoop   ; go back for the next macro if that worked
                    pshs      b               ; save the error code
                    lda       <macropath      ; take the macro file path
                    os9       I$Close         ; close the macro file
                    puls      b               ; recover the error code
                    lbra      SystemErr       ; report the error

SaveMacrosDone      lda       <macropath      ; take the macro file path
                    os9       I$Close         ; close the macro file
                    pulu      pc,s            ; return to the command loop

* read text from the file the editor was started with to the end of
* the current buffer. D is the number of bytes to read, and the read
* goes on to the end of the line it stops in. Reads less, or nothing,
* if the workspace has no room. At the end of the file a message is
* shown and the input file is marked as closed
FillBuffer          tst       <inopen         ; see if there is an initial input file
                    beq       FillBufferDone  ; branch if not
                    ldx       <textend        ; read past the end of the text
                    leay      d,x             ; point past the bytes wanted
                    leay      >$0080,y        ; allow for the rest of the last line
                    cmpy      <memend         ; see if that fits in the workspace
                    bcs       ReadBlock       ; branch if it does
                    cmpd      #$0080          ; see if there is more than one line to give up
                    bcs       FillBufferDone  ; branch if not and read nothing
                    subd      #$0080          ; leave room for the rest of the last line
ReadBlock           tfr       d,y             ; ask for that many bytes
                    lda       <inpath         ; take the initial input path
                    os9       I$Read          ; read a block of the file
                    bcs       FillBufferErr   ; branch if that failed
                    tfr       y,d             ; copy the number of bytes read
                    leax      d,x             ; step past them
                    stx       <textend        ; make them part of the text
                    ldy       #$0080          ; allow 128 bytes for the rest of the line
                    lda       <inpath         ; take the initial input path
                    os9       I$ReadLn        ; read to the end of the last line
                    bcc       AddLastLine     ; branch if that worked
FillBufferErr       cmpb      #E$EOF          ; see if the file has ended
                    lbne      SystemErr       ; report any other error
                    leax      >MsgEndOfFile,pcr ; point at the end of file message
                    lbsr      PrintMessage    ; show it
                    clr       <readopen       ; mark the input file as closed
                    bra       FillBufferDone  ; return with the text there was

AddLastLine         tfr       y,d             ; copy the length of the last part
                    leax      d,x             ; step past it
                    stx       <textend        ; make it part of the text
FillBufferDone      rts                       ; return to the caller

* the NEW command. Write the text before the edit pointer to the
* first output file, delete it from the buffer, and read about as much
* from the first input file onto the end. Does nothing when there is
* no output file
CmdNew              tst       <outopen        ; test whether there is an output file
                    beq       NewDone         ; branch if there is nowhere to write
                    ldx       <textstart      ; write from the start of the buffer
                    ldd       <editptr        ; take the edit pointer
                    subd      <textstart      ; work out how much text comes before it
                    tfr       d,y             ; pass that as the write length
                    lda       <outpath        ; use the first output path
                    os9       I$Write         ; write the finished text out
                    stx       <editptr        ; make the start of the buffer the edit pointer
                    tfr       y,d             ; take the number of characters written
                    bsr       DeleteText      ; remove them from the buffer
                    bsr       FillBuffer      ; read about as many from the input file
NewDone             pulu      pc,s            ; return to the command loop

* the D# command. Delete the given number of lines, starting with the
* whole of the current line and showing each one. The fail flag is set
* if the text runs out first, unless the count is a star
CmdDeleteLines      lbsr      GetRepeatCount  ; test the line count
                    beq       DeleteDone      ; branch if no lines were asked for
                    ldx       <editptr        ; start from the edit pointer
                    lbsr      FindLineStart   ; back up to the start of the line
                    stx       <editptr        ; delete from there
                    pshs      x               ; remember where the deletion starts
DeleteLineLoop      cmpx      <textend        ; check for the end of the text
                    bne       ShowDeadLine    ; branch if there is another line
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       CutLines        ; delete what was passed so far

ShowDeadLine        lbsr      PrintLine       ; show the line about to go
                    lbsr      NextLine        ; step to the next line
                    beq       CutLines        ; branch if the text ended without a carriage return
                    lbsr      CountRepeat     ; count the line
                    bne       DeleteLineLoop  ; loop until the count runs out
CutLines            tfr       x,d             ; take the end of the deletion
                    subd      ,s++            ; work out its length and drop the start
                    bsr       DeleteText      ; delete that much text
DeleteDone          pulu      pc,s            ; return to the command loop

* the K# command. Delete the given number of characters from the edit
* position on, and show them. The fail flag is set if the text runs
* out first, unless the count is a star
CmdKillChars        lbsr      GetRepeatCount  ; test the character count
                    beq       KillDone        ; branch if no characters were asked for
                    ldx       <editptr        ; start from the edit pointer
                    pshs      x               ; remember where the deletion starts
KillCharLoop        cmpx      <textend        ; check for the end of the text
                    bne       KillNextChar    ; branch if there is another character
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       CutChars        ; delete what was passed so far

KillNextChar        leax      $01,x           ; step over the character
                    lbsr      CountRepeat     ; count it
                    bne       KillCharLoop    ; loop until the count runs out
CutChars            tfr       x,d             ; take the end of the deletion
                    subd      ,s              ; work out its length
                    puls      x               ; get the start back
                    lbsr      PrintText       ; show the characters about to go
                    bsr       DeleteText      ; delete them
KillDone            pulu      pc,s            ; return to the command loop

* the U command. Cut the current line off at the edit pointer, keep
* its carriage return, and show what is left
CmdTruncate         ldx       <editptr        ; start from the edit pointer
                    lbsr      LineLength      ; measure the rest of the line
                    beq       TruncateDone    ; branch if there is no text left
                    subd      #$0001          ; leave the carriage return out
                    beq       TruncateDone    ; branch if already at the end of the line
                    bsr       DeleteText      ; delete the rest of the line
                    lbsr      PrintWholeLine  ; show the shortened line
TruncateDone        pulu      pc,s            ; return to the command loop

* delete the D characters that follow the edit pointer from the
* current buffer. The text is rotated to the end of the buffer, which
* is then shortened. Keeps all registers but the condition codes.
* External command modules can reach it through the branch table
DeleteText          pshs      b,a             ; save the length
                    lbsr      RotateText      ; move the unwanted text to the end of the buffer
                    ldd       <textend        ; take the end of the text
                    subd      ,s              ; take the deleted length off
                    std       <textend        ; set the new end of the text
                    puls      pc,b,a          ; restore the length and return

* the <# command. Move the edit pointer back by the given number of
* characters. The fail flag is set if the start of the buffer comes
* first, unless the count is a star. The last two instructions are
* shared with the > command
CmdMoveLeft         lbsr      GetRepeatCount  ; test the character count
                    beq       MoveDone        ; branch if no move was asked for
                    ldx       <editptr        ; start from the edit pointer
MoveLeftLoop        cmpx      <textstart      ; check for the start of the buffer
                    bne       StepLeft        ; branch if there is room to back up
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       SetEditPos      ; stay at the start of the buffer

StepLeft            leax      -$01,x          ; back up one character
                    lbsr      CountRepeat     ; count it
                    bne       MoveLeftLoop    ; loop until the count runs out
SetEditPos          stx       <editptr        ; set the new edit pointer
MoveDone            pulu      pc,s            ; return to the command loop

* the ># command. Move the edit pointer forward by the given number
* of characters. The fail flag is set if the end of the text comes
* first, unless the count is a star
CmdMoveRight        lbsr      GetRepeatCount  ; test the character count
                    beq       MoveDone        ; branch if no move was asked for
                    ldx       <editptr        ; start from the edit pointer
MoveRightLoop       cmpx      <textend        ; check for the end of the text
                    bne       StepRight       ; branch if there is another character
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       SetEditPos      ; stay at the end of the text

StepRight           leax      $01,x           ; step forward one character
                    lbsr      CountRepeat     ; count it
                    bne       MoveRightLoop   ; loop until the count runs out
                    bra       SetEditPos      ; set the new edit pointer

* the +# command. Move the edit pointer forward to the start of a
* later line and show it. A count of zero moves to the end of the
* current line. The last three instructions are shared with the -
* command
CmdMoveDown         ldx       <editptr        ; start from the edit pointer
                    lbsr      GetRepeatCount  ; test the line count
                    bne       MoveDownLoop    ; branch if there are lines to move
                    lbsr      FindLineEnd     ; a count of zero means the end of this line
                    bra       SetPosAndShow   ; set the position and show the line

MoveDownLoop        cmpx      <textend        ; check for the end of the text
                    bne       StepDown        ; branch if there is another line
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       SetPosAndShow   ; stay at the end of the text

StepDown            lbsr      NextLine        ; step to the next line
                    beq       SetPosAndShow   ; branch if the text ended without a carriage return
                    lbsr      CountRepeat     ; count the line
                    bne       MoveDownLoop    ; loop until the count runs out
SetPosAndShow       stx       <editptr        ; set the new edit pointer
                    lbsr      PrintLine       ; show the line from there
                    pulu      pc,s            ; return to the command loop

* the -# command. Move the edit pointer back to the start of an
* earlier line and show it. A count of zero moves to the start of the
* current line
CmdMoveUp           ldx       <editptr        ; start from the edit pointer
                    lbsr      GetRepeatCount  ; test the line count
                    bne       MoveUpLoop      ; branch if there are lines to move
                    lbsr      FindLineStart   ; a count of zero means the start of this line
                    bra       SetPosAndShow   ; set the position and show the line

MoveUpLoop          cmpx      <textstart      ; check for the start of the buffer
                    bne       StepUp          ; branch if there is a line above
                    lbsr      FailUnlessStar  ; set the fail flag unless the count was a star
                    bra       SetPosAndShow   ; stay at the start of the buffer

StepUp              lbsr      PreviousLine    ; back up to the start of the line above
                    beq       SetPosAndShow   ; branch if that reached the start of the buffer
                    lbsr      CountRepeat     ; count the line
                    bne       MoveUpLoop      ; loop until the count runs out
                    bra       SetPosAndShow   ; set the position and show the line

* the ^ command. Move the edit pointer to the start of the buffer
CmdGoToStart        ldx       <textstart      ; take the start of the buffer
                    stx       <editptr        ; make it the edit pointer
                    pulu      pc,s            ; return to the command loop

* the / command. Move the edit pointer to the end of the text
CmdGoToEnd          ldx       <textend        ; take the end of the text
                    stx       <editptr        ; make it the edit pointer
                    pulu      pc,s            ; return to the command loop

* the : command. Reached with the fail flag clear, it skips the
* commands up to the closing bracket, which still runs and may repeat
* the loop. With the fail flag set the command loop handles : itself,
* by clearing the flag and carrying on after it
CmdElse             lda       #$01            ; prepare to set a flag
                    sta       <skipelse       ; skip commands up to the closing bracket
                    clr       <skipdepth      ; start with no nested brackets
                    pulu      pc,s            ; return to the command loop

* common end of the test commands when the test fails. Sets the fail
* flag, so that the command loop skips commands up to a : or the
* closing bracket
TestFailed          lda       #$01            ; prepare to set a flag
                    sta       <failed         ; set the fail flag
                    clr       <skipdepth      ; start with no nested brackets
                    pulu      pc,s            ; return to the command loop

* common end of the test commands when the test holds. Clears the fail
* flag
TestPassed          clra                      ; get a zero for the flags
                    sta       <failed         ; clear the fail flag
                    sta       <skipdepth      ; clear the count of nested brackets
                    pulu      pc,s            ; return to the command loop

* the NEOL command. Pass if the edit pointer is not at the end of a
* line
CmdNotEndLine       ldx       <editptr        ; look at the edit pointer
                    cmpx      <textend        ; check for the end of the text
                    beq       TestFailed      ; the end of the text counts as an end of line
                    lda       ,x              ; get the character there
                    cmpa      #C$CR           ; check for the end of the line
                    beq       TestFailed      ; fail if at the end of the line
                    bra       TestPassed      ; pass otherwise

* the EOL command. Pass if the edit pointer is at the end of a line
* or of the text
CmdEndLine          ldx       <editptr        ; look at the edit pointer
                    cmpx      <textend        ; check for the end of the text
                    beq       TestPassed      ; the end of the text counts as an end of line
                    lda       ,x              ; get the character there
                    cmpa      #C$CR           ; check for the end of the line
                    beq       TestPassed      ; pass if at the end of the line
                    bra       TestFailed      ; fail otherwise

* the NEOB command. Pass if the edit pointer is not at the end of the
* buffer
CmdNotEndBuffer     ldx       <editptr        ; look at the edit pointer
                    cmpx      <textend        ; check for the end of the text
                    bne       TestPassed      ; pass if there is more text
                    bra       TestFailed      ; fail otherwise

* the EOB command. Pass if the edit pointer is at the end of the
* buffer
CmdEndBuffer        ldx       <editptr        ; look at the edit pointer
                    cmpx      <textend        ; check for the end of the text
                    beq       TestPassed      ; pass if at the end
                    bra       TestFailed      ; fail otherwise

* the STR$ command. Pass if the string matches the text at the edit
* position
CmdStringMatch      bsr       MatchString     ; compare the string with the text
                    bne       TestFailed      ; fail if they differ
                    bra       TestPassed      ; pass if they match

* the NSTR$ command. Pass if the string does not match the text at the
* edit pointer
CmdStringDiffers    bsr       MatchString     ; compare the string with the text
                    beq       TestFailed      ; fail if they match
                    bra       TestPassed      ; pass if they differ

* compare the first string parameter with the text at the edit
* position. The parameter points at the opening delimiter, and the
* same character ends the string. Returns with the zero flag set if
* they match. Changes A, B, X and Y
MatchString         ldx       $05,u           ; point at the string parameter
                    ldy       <editptr        ; compare from the edit pointer
                    ldb       ,x+             ; get the delimiter that ends the string
MatchStringLoop     cmpb      ,x              ; check for the end of the string
                    beq       MatchStringDone ; branch if all of it matched
                    cmpy      <textend        ; check for the end of the text
                    beq       StringDiffers   ; branch if the text ran out first
                    lda       ,x+             ; get the next string character
                    cmpa      ,y+             ; compare it with the text
                    beq       MatchStringLoop ; loop while they match
StringDiffers       andcc     #^Zero          ; say that they differ
MatchStringDone     rts                       ; return with the answer in the zero flag

* the NEOF command. Pass if the input file has not reached its end
CmdNotEndFile       tst       <readopen       ; test whether the input file is still open
                    bne       TestPassed      ; pass if there may be more to read
                    bra       TestFailed      ; fail at the end of the file

* the EOF command. Pass if the input file has reached its end, which
* clears its open flag
CmdEndFile          lda       <readopen       ; test whether the input file is still open
                    beq       TestPassed      ; pass at the end of the file
                    bra       TestFailed      ; fail if there may be more to read

* the ZERO# command. Pass if the number is zero
CmdZero             ldd       $05,u           ; get the number parameter
                    beq       TestPassed      ; pass if it is zero
                    bra       TestFailed      ; fail otherwise

* the STAR# command. Pass if the number is a star, which is held as
* 65535
CmdStar             lda       #$00            ; clear A for no visible reason
                    lbsr      IsCountStar     ; check whether the number is a star
                    beq       TestPassed      ; pass if so
                    bra       TestFailed      ; fail otherwise

* set the fail flag because a command ran out of text before its count
* was done. A count of star means as many as there are, so then the
* flag is left alone. Keeps all registers but the condition codes
FailUnlessStar      pshs      a               ; save the caller register
                    lbsr      IsCountStar     ; check whether the count is a star
                    beq       FailCheckDone   ; running out is no failure for a star
                    lda       #$01            ; prepare to set a flag
                    sta       <failed         ; set the fail flag
                    clr       <skipdepth      ; start with no nested brackets
FailCheckDone       puls      pc,a            ; restore the register and return

* the S command by its full name. Leave the innermost loop or macro
* with the fail flag clear
CmdExitSuccess      lda       #$00            ; get a zero for the flags
                    sta       <failed         ; clear the fail flag
                    sta       <skipdepth      ; start with no nested brackets
                    inca                      ; prepare to set a flag
                    sta       <leaving        ; leave the enclosing loop or macro
                    pulu      pc,s            ; return to the command loop

* the F command. Leave the innermost loop or macro with the fail flag
* set
CmdExitFail         lda       #$00            ; get a zero for the bracket count
                    sta       <skipdepth      ; start with no nested brackets
                    inca                      ; prepare to set two flags
                    sta       <failed         ; set the fail flag
                    sta       <leaving        ; leave the enclosing loop or macro
                    pulu      pc,s            ; return to the command loop

* the ! command. The rest of the line is a comment
CmdComment          pulu      pc,s            ; ignore the comment and return to the command loop

* the Q command, also reached on end of file at the prompt. With a
* macro open it checks and stores the macro and goes back to the
* buffer that was in use before it. Otherwise it leaves the editor,
* which is only allowed from buffer one. Refused inside a running
* macro
CmdQuit             tst       <macrodepth     ; test the macro nesting level
                    lbne      MacroOpenErr    ; refuse unless at the top level
                    ldx       <bufhead        ; point at the header of the current buffer
                    lda       $04,x           ; get its type
                    cmpa      #'B             ; check for a text buffer
                    beq       QuitEditor      ; branch if so to leave the editor
                    ldx       <textend        ; take the end of the macro text
                    cmpx      <textstart      ; check for an empty macro
                    lbeq      MacroNameErr    ; an empty macro has no name
                    lda       #C$CR           ; prepare to end the last line
                    cmpa      -$01,x          ; check for a carriage return at the end
                    beq       CheckMacroName  ; branch if there is one
                    leax      $01,x           ; make room for one
                    cmpx      <memend         ; check it against the end of the workspace
                    lbcc      NoRoomErr       ; branch if the workspace is full
                    sta       -$01,x          ; end the last line
                    stx       <textend        ; set the new end of the text

* check the name on the first line of the macro. It is made of letters
* and underscores, ends at a space, a carriage return or a parameter
* sign, and must not be the name of another macro or of a command
CheckMacroName      ldx       <textstart      ; the first line holds the macro name
                    lbsr      SkipSpacesX     ; skip leading spaces
                    lbsr      IsNameChar      ; check for a letter or underscore
                    lbne      MacroNameErr    ; branch if the name starts with anything else
                    pshs      x               ; save the start of the name
MacroNameLoop       lda       ,x+             ; get the next character
                    lbsr      IsNameChar      ; check for a letter or underscore
                    beq       MacroNameLoop   ; loop until the name ends
                    cmpa      #C$SPAC         ; check for a space
                    beq       MacroNameEnds   ; a space may follow the name
                    cmpa      #C$CR           ; check for the end of the line
                    beq       MacroNameEnds   ; a carriage return may follow the name
                    cmpa      #'$             ; check for a string parameter
                    beq       MacroNameEnds   ; a dollar sign may follow the name
                    cmpa      #'#             ; check for a number parameter
                    lbne      MacroNameErr    ; anything else makes a bad name
MacroNameEnds       ldx       ,s              ; point at the name again
                    lbsr      FindMacro       ; look for a macro with that name
                    lbne      DuplicateErr    ; branch if there is one
                    ldb       #'.             ; search the full command names
                    puls      x               ; get the start of the name back
                    lbsr      FindInTables    ; look for a command with that name
                    lbeq      DuplicateErr    ; branch if there is one

* store the finished macro, go back to the text buffer that was in
* use, and restore the previous buffer number and the edit prompt
                    lbsr      CloseRecord     ; store the macro with the others
                    ldd       <otherbuf       ; take the number of the buffer left for the macro
                    lbsr      FindBuffer      ; find that buffer
                    lbsr      OpenRecord      ; make it the current buffer again
                    ldd       <savedother     ; take the previous buffer saved at the start
                    std       <otherbuf       ; restore it
                    lda       #'E             ; prepare the edit prompt
                    sta       <promptletter   ; stop prompting for macro text
                    pulu      pc,s            ; return to the command loop

* leave the editor from buffer one
QuitEditor          ldd       #$0001          ; ask for buffer one
                    lbsr      FindBuffer      ; find its header
                    cmpx      <bufhead        ; check whether it is the current buffer
                    beq       RunExitRoutines ; branch if so
                    lbra      NotBuffer1Err   ; refuse to quit from any other buffer

* call the exit routine of every external command module that was
* linked. The list of routine addresses ends with a zero
RunExitRoutines     ldy       <dataarea       ; point at the data area
                    leay      >cleanuplist,y  ; point at the list of exit routines
ExitRoutineLoop     ldx       ,y++            ; get the next exit routine
                    beq       WriteBufferOut  ; branch at the end of the list
                    jsr       ,x              ; let the command module clean up
                    os9       F$UnLink        ; unlink the module that U points at
                    bra       ExitRoutineLoop ; loop for the next module

* write the buffer to the first output file, then copy the rest of the
* first input file after it, with the whole workspace as the copy
* buffer
WriteBufferOut      ldx       <textstart      ; write from the start of the buffer
                    ldd       <textend        ; take the end of the text
                    subd      <textstart      ; work out how much text there is
                    tfr       d,y             ; pass that as the write length
CopyRestLoop        ldd       <outpath        ; get the output path and its open flag
                    cmpb      #$00            ; check for an output file
                    beq       ExitNoError     ; branch if there is none
                    os9       I$Write         ; write the text out
                    bcs       ExitWithStatus  ; branch if that failed
                    ldx       <workstart      ; reuse the whole workspace as a copy buffer
                    ldd       <memend         ; take the end of the workspace
                    subd      <workstart      ; work out its size
                    tfr       d,y             ; pass that as the read length
                    ldd       <inpath         ; get the input path and its open flag
                    cmpb      #$00            ; check for an input file
                    beq       ExitNoError     ; branch if there is none
                    os9       I$Read          ; read more of the input file
                    bcc       CopyRestLoop    ; loop to write it unless that failed
                    cmpb      #E$EOF          ; check for the end of the file
                    bne       ExitWithStatus  ; branch on any other error

* if the file was edited in place, close both files, delete the old
* one and run RENAME to give the scratch file its name. The parameter
* text holds the scratch path, a space and the original path, and the
* original is first cut down to its last name in place
                    tst       <usescratch     ; test whether the output replaces the input
                    beq       ExitNoError     ; branch if the output has its own name
                    ldd       <memend         ; take the end of the workspace
                    subd      <workstart      ; work out its size
                    os9       F$Mem           ; give back a little memory before the fork
                    bcs       ExitWithStatus  ; branch if that failed
                    lda       <inpath         ; get the input path
                    os9       I$Close         ; close the old file
                    bcs       ExitWithStatus  ; branch if that failed
                    lda       <outpath        ; get the output path
                    os9       I$Close         ; close the scratch file
                    bcs       ExitWithStatus  ; branch if that failed
                    ldx       <oldname        ; point at the original path name
                    os9       I$Delete        ; delete the old file
                    bcs       ExitNoError     ; leave without an error if that failed
                    ldy       <oldname        ; read from the start of the path name
StripDirName        ldx       <oldname        ; write from the start of the path name
CopyNameLoop        lda       ,y+             ; get the next character
                    sta       ,x+             ; copy it down
                    cmpa      #'/             ; check for the end of a directory name
                    beq       StripDirName    ; drop what was copied and start again
                    cmpa      #C$CR           ; check for the end of the path name
                    bne       CopyNameLoop    ; loop until it ends
                    ldy       <dataarea       ; point at the data area
                    leax      >renameparams,y ; point at the scratch path and new name
                    tfr       x,u             ; pass them as the parameters
                    lbsr      LineLength      ; measure them up to the carriage return
                    leax      >renamecmd,y    ; point at the name of the rename command
                    tfr       d,y             ; pass the length of the parameters
                    ldd       #Objct*256      ; ask for object code and no extra memory
                    os9       F$Fork          ; start the rename command
                    bcs       ExitWithStatus  ; branch if that failed
                    os9       F$Wait          ; wait for it to finish
                    tstb                      ; test its exit status
                    bne       ExitWithStatus  ; branch if it failed

* leave the editor. The second entry takes an error code in B
ExitNoError         ldb       #$00            ; report success
ExitWithStatus      os9       F$Exit          ; leave the editor

* report an editor error and go back for another command line. Each
* entry loads B with the offset of its message from the first one. The
* byte $8C between entries is the opcode of cmpx immediate, which
* takes the two bytes of the next ldb as its operand, so control falls
* through the rest of the list with B and X kept and only the
* condition codes changed. The last ldb needs no skip after it. The
* stack is not tidied because the command loop resets it
BadNumberErr        ldb       #MsgBadNumber-MsgBadNumber ; number is over 65535
                    fcb       $8C             ; skip the next instruction
UnknownCmdErr       ldb       #MsgWhat-MsgBadNumber ; no command or macro has that name
                    fcb       $8C             ; skip the next instruction
NotBuffer1Err       ldb       #MsgNotBuffer1-MsgBadNumber ; only buffer 1 can be in use at the end
                    fcb       $8C             ; skip the next instruction
NoRoomErr           ldb       #MsgNoRoom-MsgBadNumber ; workspace is full
                    fcb       $8C             ; skip the next instruction
NoDelimiterErr      ldb       #MsgNoDelimiter-MsgBadNumber ; string has no closing delimiter
                    fcb       $8C             ; skip the next instruction
FileClosedErr       ldb       #MsgFileClosed-MsgBadNumber ; no file is open for writing
                    fcb       $8C             ; skip the next instruction
NoMacroErr          ldb       #MsgNotFound-MsgBadNumber ; macro was not found
                    fcb       $8C             ; skip the next instruction
BreakErr            ldb       #MsgBreak-MsgBadNumber ; signal stopped the command
                    fcb       $8C             ; skip the next instruction
MacroOpenErr        ldb       #MsgMacroOpen-MsgBadNumber ; command is not allowed in or on a macro
                    fcb       $8C             ; skip the next instruction
MacroNameErr        ldb       #MsgMacroName-MsgBadNumber ; first line is not a proper macro name
                    fcb       $8C             ; skip the next instruction
DuplicateErr        ldb       #MsgDuplicate-MsgBadNumber ; name is already in use
                    fcb       $8C             ; skip the next instruction
VariableListErr     ldb       #MsgVariableList-MsgBadNumber ; parameter list is not proper
                    fcb       $8C             ; skip the next instruction
CloseBracketErr     ldb       #MsgBracket-MsgBadNumber ; closing bracket has no partner
                    fcb       $8C             ; skip the next instruction
LoopDepthErr        ldb       #MsgBracket-MsgBadNumber ; brackets are nested too deep
                    fcb       $8C             ; skip the next instruction
UndefinedVarErr     ldb       #MsgUndefinedVar-MsgBadNumber ; macro has no such variable
                    lda       #$FF            ; any nonzero value will do
                    sta       <running        ; forget a break that has been dealt with
                    inc       <verifying      ; show the message whatever the verify setting
                    leax      >MsgBadNumber,pcr ; point at the first message
                    clra                      ; message offset fits in one byte
                    leax      d,x             ; point at the message chosen
                    lbsr      PrintMessage    ; write it on a line of its own
                    lbsr      PrintReturn     ; leave a blank line
                    lbra      CommandLoop     ; go back for another command line

* report a system error and go back for another command line. Enter at
* the second instruction with the error number in B. The first entry
* reports a bad path name
BadPathErr          ldb       #E$BPNam        ; report a bad path name
SystemErr           inc       <verifying      ; show the error whatever the verify setting
                    pshs      b               ; save the error number
                    leax      <MsgOS9,pcr     ; point at the prefix
                    ldy       #MsgBadNumber-MsgOS9 ; length of the prefix
                    lda       <msgpath        ; path all the output is written to
                    os9       I$Write         ; write the prefix
                    puls      b               ; recover the error number
                    os9       F$PErr          ; let the system print the error
                    lbsr      PrintReturn     ; end the line
                    lbra      CommandLoop     ; go back for another command line

* the prefix for a system error. It has no carriage return
MsgOS9              fcc       "OS9 "          ; prefix for a system error

* messages for the error entries, each ended by a carriage return.
* Offsets from the first must fit in one byte
MsgBadNumber        fcc       "BAD NUMBER"    ; number too large
                    fcb       C$CR            ; end of the text
MsgWhat             fcc       "WHAT ??"       ; command not known
                    fcb       C$CR            ; end of the text
MsgNotBuffer1       fcc       "* NOT BUF #1 *" ; quitting from another buffer
                    fcb       C$CR            ; end of the text
MsgNoRoom           fcc       "*WORKSPACE FULL*" ; no memory left for text
                    fcb       C$CR            ; end of the text
MsgNoDelimiter      fcc       "MISSING DELIM" ; string not closed
                    fcb       C$CR            ; end of the text
MsgFileClosed       fcc       "*FILE CLOSED*" ; nothing to write to
                    fcb       C$CR            ; end of the text
MsgNotFound         fcc       "NOT FOUND"     ; string or macro not found
                    fcb       C$CR            ; end of the text
MsgBreak            fcc       "BREAK"         ; stopped by a signal
                    fcb       C$CR            ; end of the text
MsgMacroOpen        fcc       "MACRO IS OPEN" ; not allowed with a macro
                    fcb       C$CR            ; end of the text
MsgMacroName        fcc       "BAD MACRO NAME" ; macro name not proper
                    fcb       C$CR            ; end of the text
MsgDuplicate        fcc       "DUPL MACRO"    ; macro name already used
                    fcb       C$CR            ; end of the text
MsgVariableList     fcc       "BAD VAR LIST"  ; parameter list not proper
                    fcb       C$CR            ; end of the text
MsgBracket          fcc       "BRACKET MISMATCH" ; brackets do not match
                    fcb       C$CR            ; end of the text
MsgUndefinedVar     fcc       "UNDEFINED VAR" ; variable not in the macro
                    fcb       C$CR            ; end of the text

* other messages
MsgEndOfText        fcc       "*END OF TEXT*" ; edit pointer is at the end of the text
                    fcb       C$CR            ; end of the text
MsgEndOfFile        fcc       "*END OF FILE*" ; input file has no more lines
                    fcb       C$CR            ; end of the text
MsgFail             fcc       "*FAIL*"        ; command line failed
                    fcb       C$CR            ; end of the text

* words copied by length into the rename command, so their carriage
* returns are not used
RenameWord          fcc       "RENAME "       ; program name that starts the rename command
                    fcb       C$CR            ; end of the text
ScratchWord         fcc       "SCRATCH "      ; name of the scratch file
                    fcb       C$CR            ; end of the text

* names of two optional modules that the start routine links to and
* calls if they are in memory
Patch2Name          fcc       "EDTP2"         ; first module of extra commands
                    fcb       C$CR            ; end of the name
LibraryName         fcc       "EDTLIB1"       ; second module of extra commands
                    fcb       C$CR            ; end of the name

* headings for the DIR command
MsgMacros           fcc       "MACROS:"       ; heading for the list of macros
                    fcb       C$CR            ; end of the text
MsgBuffers          fcc       "BUFFERS:"      ; heading for the list of buffers
                    fcb       C$CR            ; end of the text

* long command names, typed after a full stop. An entry is the name
* with its parameters, a carriage return and the offset of the routine
* from the start of the module. # is a number, $ a string and L the
* rest of the line. A zero ends the table
LongCommands        fcc       "MAC$"          ; open a macro for editing or start a new one
                    fcb       C$CR            ; end of the name
                    fdb       CmdEditMacro    ; offset of its routine
                    fcc       "EOF"           ; succeed at the end of the input file
                    fcb       C$CR            ; end of the name
                    fdb       CmdEndFile      ; offset of its routine
                    fcc       "NEOF"          ; succeed before the end of the input file
                    fcb       C$CR            ; end of the name
                    fdb       CmdNotEndFile   ; offset of its routine
                    fcc       "EOB"           ; succeed at the end of the buffer
                    fcb       C$CR            ; end of the name
                    fdb       CmdEndBuffer    ; offset of its routine
                    fcc       "NEOB"          ; succeed before the end of the buffer
                    fcb       C$CR            ; end of the name
                    fdb       CmdNotEndBuffer ; offset of its routine
                    fcc       "EOL"           ; succeed at the end of a line
                    fcb       C$CR            ; end of the name
                    fdb       CmdEndLine      ; offset of its routine
                    fcc       "NEOL"          ; succeed before the end of a line
                    fcb       C$CR            ; end of the name
                    fdb       CmdNotEndLine   ; offset of its routine
                    fcc       "ZERO#"         ; succeed if the number is zero
                    fcb       C$CR            ; end of the name
                    fdb       CmdZero         ; offset of its routine
                    fcc       "STAR#"         ; succeed if the number is 65535
                    fcb       C$CR            ; end of the name
                    fdb       CmdStar         ; offset of its routine
                    fcc       "STR$"          ; succeed if the string is at the edit pointer
                    fcb       C$CR            ; end of the name
                    fdb       CmdStringMatch  ; offset of its routine
                    fcc       "NSTR$"         ; succeed if the string is not there
                    fcb       C$CR            ; end of the name
                    fdb       CmdStringDiffers ; offset of its routine
                    fcc       "DIR"           ; list the buffers and macros
                    fcb       C$CR            ; end of the name
                    fdb       CmdDirectory    ; offset of its routine
                    fcc       "S"             ; leave the loop or macro with success
                    fcb       C$CR            ; end of the name
                    fdb       CmdExitSuccess  ; offset of its routine
                    fcc       "F"             ; leave the loop or macro with failure
                    fcb       C$CR            ; end of the name
                    fdb       CmdExitFail     ; offset of its routine
                    fcc       "SEARCH#$"      ; find a string
                    fcb       C$CR            ; end of the name
                    fdb       CmdSearch       ; offset of its routine
                    fcc       "CHANGE#$$"     ; replace a string
                    fcb       C$CR            ; end of the name
                    fdb       CmdChange       ; offset of its routine
                    fcc       "LOAD$"         ; load macros from a file
                    fcb       C$CR            ; end of the name
                    fdb       CmdLoadMacros   ; offset of its routine
                    fcc       "SAVE$$"        ; save macros in a file
                    fcb       C$CR            ; end of the name
                    fdb       CmdSaveMacros   ; offset of its routine
                    fcc       "SIZE"          ; show the memory used and owned
                    fcb       C$CR            ; end of the name
                    fdb       CmdSize         ; offset of its routine
                    fcc       "DEL$"          ; delete a macro
                    fcb       C$CR            ; end of the name
                    fdb       CmdDelMacro     ; offset of its routine
                    fcc       "READ$"         ; choose the file to read from
                    fcb       C$CR            ; end of the name
                    fdb       CmdOpenInput    ; offset of its routine
                    fcc       "WRITE$"        ; choose the file to write to
                    fcb       C$CR            ; end of the name
                    fdb       CmdOpenOutput   ; offset of its routine
                    fcc       "SHELL L"       ; run a shell command
                    fcb       C$CR            ; end of the name
                    fdb       CmdShell        ; offset of its routine
                    fcc       "NEW"           ; write out the text and read in more
                    fcb       C$CR            ; end of the name
                    fdb       CmdNew          ; offset of its routine
                    fcb       $00             ; end of the table

* short command names, in the same form as the long ones but typed
* without a full stop
ShortCommands       fcc       "A#"            ; anchor searches to a column
                    fcb       C$CR            ; end of the name
                    fdb       CmdAnchor       ; offset of its routine
                    fcc       "L#"            ; list lines from the edit pointer
                    fcb       C$CR            ; end of the name
                    fdb       CmdListLines    ; offset of its routine
                    fcc       "X#"            ; list lines before the edit pointer
                    fcb       C$CR            ; end of the name
                    fdb       CmdShowBefore   ; offset of its routine
                    fcc       "+#"            ; move forward by lines
                    fcb       C$CR            ; end of the name
                    fdb       CmdMoveDown     ; offset of its routine
                    fcc       "-#"            ; move back by lines
                    fcb       C$CR            ; end of the name
                    fdb       CmdMoveUp       ; offset of its routine
                    fcc       "D#"            ; delete lines
                    fcb       C$CR            ; end of the name
                    fdb       CmdDeleteLines  ; offset of its routine
                    fcc       "E#$"           ; extend lines with a string
                    fcb       C$CR            ; end of the name
                    fdb       CmdExtend       ; offset of its routine
                    fcc       "<#"            ; move back by characters
                    fcb       C$CR            ; end of the name
                    fdb       CmdMoveLeft     ; offset of its routine
                    fcc       ">#"            ; move forward by characters
                    fcb       C$CR            ; end of the name
                    fdb       CmdMoveRight    ; offset of its routine
                    fcc       "I#$"           ; insert a line
                    fcb       C$CR            ; end of the name
                    fdb       CmdInsert       ; offset of its routine
                    fcc       "K#"            ; delete characters
                    fcb       C$CR            ; end of the name
                    fdb       CmdKillChars    ; offset of its routine
                    fcc       "S#$"           ; find a string
                    fcb       C$CR            ; end of the name
                    fdb       CmdSearchShort  ; offset of its routine
                    fcc       "C#$$"          ; replace a string
                    fcb       C$CR            ; end of the name
                    fdb       CmdChangeShort  ; offset of its routine
                    fcc       "U"             ; cut the line off at the edit pointer
                    fcb       C$CR            ; end of the name
                    fdb       CmdTruncate     ; offset of its routine
                    fcc       "T#"            ; move to a column
                    fcb       C$CR            ; end of the name
                    fdb       CmdTab          ; offset of its routine
                    fcc       "B#"            ; switch to another buffer
                    fcb       C$CR            ; end of the name
                    fdb       CmdBuffer       ; offset of its routine
                    fcc       "^"             ; move to the start of the text
                    fcb       C$CR            ; end of the name
                    fdb       CmdGoToStart    ; offset of its routine
                    fcc       "/"             ; move to the end of the text
                    fcb       C$CR            ; end of the name
                    fdb       CmdGoToEnd      ; offset of its routine
                    fcc       "M#"            ; change the size of the workspace
                    fcb       C$CR            ; end of the name
                    fdb       CmdMemory       ; offset of its routine
                    fcc       "V#"            ; turn the showing of output on or off
                    fcb       C$CR            ; end of the name
                    fdb       CmdVerify       ; offset of its routine
                    fcc       "G#"            ; get lines from the secondary buffer
                    fcb       C$CR            ; end of the name
                    fdb       CmdGetLines     ; offset of its routine
                    fcc       "P#"            ; put lines in the secondary buffer
                    fcb       C$CR            ; end of the name
                    fdb       CmdPutLines     ; offset of its routine
                    fcc       "["             ; start a loop
                    fcb       C$CR            ; end of the name
                    fdb       CmdLoopStart    ; offset of its routine
                    fcc       "]#"            ; end a loop
                    fcb       C$CR            ; end of the name
                    fdb       CmdLoopEnd      ; offset of its routine
                    fcc       ":"             ; start the commands to run after a failure
                    fcb       C$CR            ; end of the name
                    fdb       CmdElse         ; offset of its routine
                    fcc       "R#"            ; read lines from the input file
                    fcb       C$CR            ; end of the name
                    fdb       CmdReadLines    ; offset of its routine
                    fcc       "W#"            ; write lines to the output file
                    fcb       C$CR            ; end of the name
                    fdb       CmdWriteLines   ; offset of its routine
                    fcc       "!L"            ; ignore the rest of the line
                    fcb       C$CR            ; end of the name
                    fdb       CmdComment      ; offset of its routine
                    fcc       "Q"             ; end the edit
                    fcb       C$CR            ; end of the name
                    fdb       CmdQuit         ; offset of its routine
                    fcb       $00             ; end of the table

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
