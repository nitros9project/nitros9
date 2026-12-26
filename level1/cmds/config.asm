********************************************************************
* Config - Boot configurator
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4      ????/??/??  ???
* From Tandy OS-9 Level One VR 02.00.00.
*
*   5      ????/??/?/  ???
* Changed /D0 references to /DD

                    nam       Config
                    ttl       Boot configurator

* Disassembled 02/07/22 07:36:55 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       5

ModHeader           mod       eom,name,tylg,atrv,start,size ; module header

zerobyte            rmb       1               ; a zero byte so that nothing has address zero
arrowtext           rmb       3               ; the arrow that marks the current item
blanktext           rmb       3               ; the spaces that erase the arrow
bootlistname        rmb       9               ; the name of the os9gen input file
rbfname             rmb       7               ; the name of the disk file manager
scfname             rmb       7               ; the name of the character file manager
pipename            rmb       11              ; the name of the pipe file manager
descriptorlist      rmb       2               ; the head of the list of device descriptor nodes
subrlist            rmb       2               ; the head of the list of subroutine module nodes
pagefirst           rmb       2               ; the node on the first row of the page
nextpage            rmb       2               ; the first node of the next page
managerlist         rmb       2               ; the head of the list of file manager nodes
driverlist          rmb       2               ; the head of the list of driver nodes
freelist            rmb       2               ; the head of the list of nodes to use again
commandlist         rmb       2               ; the head of the list of command nodes
itemcount           rmb       2               ; the number of descriptors and later of commands
subrcount           rmb       2               ; the number of subroutine modules
cursorrow           rmb       2               ; the screen row of the arrow or of the item being drawn
bootpath            rmb       2               ; the path number of the open boot list file
commandmode         rmb       2               ; set once commands are being chosen
fullhelp            rmb       2               ; set while the help file fills the screen
subrmode            rmb       2               ; set while subroutine modules are being chosen
singledrive         rmb       2               ; set if the user has only one drive
topitem             rmb       2               ; the number of the first item on the page
leftcolumn          rmb       2               ; the column offset that centres the display
pagelines           rmb       2               ; the number of items on a page
charbuffer          rmb       3               ; a screen control sequence or the key just read
modulename          rmb       29              ; the driver or file manager name from a descriptor
itemname            rmb       29              ; the file name being worked on
endrow              rmb       2               ; the row after the last item shown
moduledir           rmb       12              ; the directory that holds the modules
lowerdd             rmb       4               ; the lowercase descriptor extension
upperdd             rmb       4               ; the uppercase descriptor extension
lowerio             rmb       4               ; the lowercase subroutine module extension
upperio             rmb       4               ; the uppercase subroutine module extension
driverext           rmb       4               ; the extension added to driver names
managerext          rmb       4               ; the extension added to file manager names
helpext             rmb       4               ; the extension added to help file names
parentdir           rmb       3               ; the name of the parent directory
stillmoretext       rmb       21              ; the message that more items follow
suretext            rmb       21              ; the prompt to confirm the choices
configtext          rmb       7               ; the program title
arrowkeystext       rmb       27              ; the help line for the arrow keys
letterkeystext      rmb       32              ; the help line for the letter keys
deviceheading       rmb       20              ; the heading of the device list
commandheading      rmb       20              ; the heading of the command list
subrheading         rmb       20              ; the heading of the subroutine module list
ruletext            rmb       32              ; the line of dashes under a heading
moretext            rmb       25              ; the prompt for more help or to continue
anykeytext          rmb       25              ; the prompt to press any key
buildlisttext       rmb       25              ; the message while the descriptors are read
waittext            rmb       17              ; the request to wait
buildboottext       rmb       19              ; the message while the boot list is written
generatingtext      rmb       22              ; the message while os9gen runs
formatteddisktext   rmb       23              ; the request for a formatted disk
driveonetext        rmb       18              ; the second line that names drive one
wishaddtext         rmb       19              ; the heading of the command set menu
nocommandstext      rmb       24              ; the choice of no commands
basicsettext        rmb       20              ; the choice of the basic commands
fullsettext         rmb       19              ; the choice of all the commands
individualtext      rmb       23              ; the choice of single commands
receivehelptext     rmb       17              ; the choice of help
selectsettext       rmb       22              ; the prompt for the command set choice
systemdisktext      rmb       23              ; the request for the system disk
drivezerotext       rmb       18              ; the second line that names drive zero
howmanytext         rmb       29              ; the question about the number of drives
onedrivetext        rmb       19              ; the choice of one drive
twodrivestext       rmb       23              ; the choice of two or more drives
selectdrivetext     rmb       17              ; the prompt for the number of drives
newdisktext         rmb       26              ; the request to insert the new disk
configdisktext      rmb       29              ; the request to insert the config disk
creatingtext        rmb       25              ; the message while the system disk is made
destinationtext     rmb       23              ; the reminder of which disk is the destination
sourceconfigtext    rmb       21              ; the reminder that the config disk is the source
sourcesystemtext    rmb       25              ; the reminder that the system disk is the source
whatclocktext       rmb       29              ; the question about the clock module
sixtyhztext         rmb       27              ; the choice of the sixty hertz clock
fiftyhztext         rmb       27              ; the choice of the fifty hertz clock
versiontext         rmb       20              ; the version line of the title screen
copyrighttext       rmb       18              ; the copyright line of the title screen
microwaretext       rmb       24              ; the author line of the title screen
licencetext         rmb       25              ; the licence line of the title screen
tandytext           rmb       15              ; the licensee line of the title screen
rightstext          rmb       20              ; the rights line of the title screen
genlinetwo          rmb       32              ; the os9gen parameters for two drives
genlineone          rmb       34              ; the os9gen parameters for one drive
recordptr           rmb       2               ; the pointer to the command record buffer
cmdsdir             rmb       5               ; the name of the commands directory
sysdir              rmb       4               ; the name of the system files directory
defsdir             rmb       5               ; the name of the definitions directory
commandhelpfile     rmb       8               ; the name of the file of command records
confighelpfile      rmb       11              ; the name of the help screen file and a padding byte
chartypes           rmb       128             ; the character type flags for characters 0 to 127
stackorigin         rmb       2               ; the stack pointer when the main routine starts
memorytop           rmb       2               ; the end of the memory the process owns
longresult          rmb       4               ; the four byte result of the long routines
                    rmb       4               ; unused
heaptop             rmb       2               ; the end of the static data and the memory added to it
stacklow            rmb       2               ; the lowest address the stack has reached
errno               rmb       2               ; the last system error code
savedopts           rmb       34              ; the standard input options as found
rawopts             rmb       34              ; the same options with echo and auto line feed off
commandrecord       rmb       100             ; one record from the file of command records
sparebytes          rmb       2               ; the free bytes below the top of memory
signalhandler       rmb       2               ; the address of the signal handler
stackspace          rmb       896             ; room for the heap the stack and the parameters
size                equ       .               ; the size of the data area

* the fields of a node
nodeused            equ       $00             ; the selected flag or the number of selected users
nodename            equ       $02             ; the zero terminated name
nodenumber          equ       $1F             ; the position in the list counted from one
nodelink            equ       $21             ; the driver of a descriptor or the file manager of a driver
nodenext            equ       $23             ; the next node or zero at the end

name                fcs       /config/        ; the module name
                    fcb       edition         ; the edition number

* copies a block of initial values into the data area. enter with the
* byte count in X, the source in Y and the destination in U. Y and U
* end just past the block and X is zero
CopyInitData        lda       ,y+             ; fetch the next initial value
                    sta       ,u+             ; store it in the data area
                    leax      -$01,x          ; count the byte
                    bne       CopyInitData    ; branch if there are more to copy
                    rts                       ; return with both pointers past the block

* the startup code of the compiled program. it sets up the static
* data, splits the parameter line into an argument list on the stack,
* calls ConfigMain and exits. enter with the parameters at X, the top
* of memory in Y and the data area in U
start               pshs      y               ; save the top of memory
                    pshs      u               ; save the base of the data area
                    clra                      ; clear with zeros
                    clrb                      ; count all 256 bytes of the direct page
ClearDirectLoop     sta       ,u+             ; clear a byte of the direct page
                    decb                      ; count it
                    bne       ClearDirectLoop ; branch until the whole page is clear
                    ldx       ,s              ; get the base of the data area
                    leau      ,x              ; copy to the start of it
                    leax      >stackspace,x   ; point past the end of the static data
                    pshs      x               ; save that as the place to stop clearing
                    leay      >InitData,pcr   ; point at the initial data
                    ldx       ,y++            ; get the size of the direct page block
                    beq       CopySecondBlock ; branch if it is empty
                    bsr       CopyInitData    ; copy it into the direct page
                    ldu       $02,s           ; get the base of the data area again
CopySecondBlock     leau      >moduledir,u    ; point at the start of the second block
                    ldx       ,y++            ; get the size of the second block
                    beq       ClearStaticsLoop ; branch if it is empty
                    bsr       CopyInitData    ; copy it into the data area
                    clra                      ; clear the rest with zeros
ClearStaticsLoop    cmpu      ,s              ; is this the end of the static data
                    beq       FixTextPointers ; branch if so
                    sta       ,u+             ; clear a byte
                    bra       ClearStaticsLoop ; go round for the next one

FixTextPointers     ldu       $02,s           ; get the base of the data area
                    ldd       ,y++            ; get the number of pointers into the module
                    beq       FixDataPointers ; branch if there are none
                    leax      >ModHeader,pcr  ; they are relative to the start of the module
                    lbsr      RelocateWords   ; turn them into addresses
FixDataPointers     ldd       ,y++            ; get the number of pointers into the data area
                    beq       SaveMemoryTop   ; branch if there are none
                    leax      ,u              ; they are relative to the base of the data
                    lbsr      RelocateWords   ; turn them into addresses
SaveMemoryTop       leas      $04,s           ; drop the end and the base of the data area
                    puls      x               ; get the top of memory back
                    stx       >memorytop,u    ; remember it for memory requests
                    pshs      y               ; the program name is the first argument
                    ldy       #$0001          ; count it
                    leax      $02,s           ; point at the parameters
NextArgLoop         lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ArgsDone        ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       NextArgLoop     ; skip it if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       NextArgLoop     ; skip it if so
                    cmpa      #'"             ; is it a double quote
                    beq       QuotedArg       ; branch if so
                    cmpa      #''             ; is it a single quote
                    beq       QuotedArg       ; branch if so
                    leax      -$01,x          ; step back to the first character of the word
                    pshs      x               ; save the address of the argument
                    leay      $01,y           ; count the argument
ArgWordLoop         lda       ,x+             ; get the next character of the word
                    beq       EndArg          ; branch if the word ends in a zero
                    cmpa      #C$CR           ; is it the end of the line
                    beq       EndArg          ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       EndArg          ; branch if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       EndArg          ; branch if so
                    bra       ArgWordLoop     ; go round for the next character

QuotedArg           pshs      x,a             ; save the argument address and its quote character
                    leay      $01,y           ; count the argument
QuotedArgLoop       lda       ,x+             ; get the next character of the quoted text
                    cmpa      #C$CR           ; is it the end of the line
                    beq       QuotedArgEnd    ; branch if so
                    cmpa      ,s              ; is it the closing quote
                    bne       QuotedArgLoop   ; branch if not
QuotedArgEnd        puls      b               ; drop the quote character
EndArg              clr       -$01,x          ; end the argument with a zero
                    cmpa      #C$CR           ; did the line end here
                    bne       NextArgLoop     ; branch if not to look for another argument
ArgsDone            tfr       y,d             ; get the number of arguments
                    leax      ,s              ; point at the last argument address
                    pshs      x,b,a           ; save the count and the address of the list
                    lslb                      ; two bytes for each address
                    rola                      ; carry into the high byte
                    leay      d,x             ; point past the first argument address
                    pshs      u               ; save the base of the data area
                    bra       SwapArgsTest    ; start reversing the list

SwapArgsLoop        ldd       ,x              ; get the address at the front
                    ldu       ,y              ; get the address at the back
                    std       ,y              ; put the front one at the back
                    stu       ,x++            ; put the back one at the front and move on
SwapArgsTest        leay      -$02,y          ; step back to the next address from the end
                    pshs      y               ; save it for the compare
                    cmpx      ,s++            ; have the two ends met
                    bcs       SwapArgsLoop    ; branch if not to swap these two
                    puls      y               ; the base of the data area is kept here from now on
                    bsr       InitStackLimits ; set the limits for the stack checks
                    puls      b,a             ; get the number of arguments
                    lbsr      ConfigMain      ; run the program
                    clra                      ; no error
                    clrb                      ; clear the low byte too
                    lbsr      ExitProgram     ; leave the program

* records where the stack started and how far down it may go, then
* falls into CheckStack to ask for the first 126 bytes. enter with the
* data base in Y
InitStackLimits     leax      >stackspace,y   ; point at the end of the static data
                    stx       >heaptop,y      ; the stack must stay clear of this
                    sts       >stackorigin,y  ; remember where the stack started
                    sts       >stacklow,y     ; nothing deeper has been used yet
                    ldd       #$FF82          ; ask for the first 126 bytes of stack

* makes sure the stack has room for the calling routine. enter with
* minus the number of bytes needed in D, which is kept. X is lost. if
* the stack would run into the data it shows a message and exits with
* E$MemFul
CheckStack          leax      d,s             ; work out how deep the stack would go
                    cmpx      >stacklow,y     ; has it been that deep before
                    bcc       StackOK         ; branch if so
                    cmpx      >heaptop,y      ; would it run into the data
                    bcs       StackOverflowErr ; branch if so
                    stx       >stacklow,y     ; remember the new depth
StackOK             rts                       ; return with the request still in place

StackOverflowMsg    fcc       "**** STACK OVERFLOW ****" ; message for a stack overflow
                    fcb       C$CR            ; end of the line
StackOverflowErr    leax      <StackOverflowMsg,pcr ; point at the overflow message
                    ldb       #E$MemFul       ; report that memory is full
                    pshs      b               ; save the error code
                    lda       #$02            ; write to standard error
                    ldy       #$0064          ; allow up to 100 characters
                    os9       I$WritLn        ; show the message
                    clra                      ; the high byte of the status is zero
                    puls      b               ; get the error code back
                    lbsr      ExitNow         ; leave at once

* returns in D the most stack used so far. nothing calls it
StackUsed           ldd       >stackorigin,y  ; get where the stack started
                    subd      >stacklow,y     ; take away the lowest point it reached
                    rts                       ; return the number of bytes used

* returns in D the space left between the data and the lowest point
* the stack has reached. nothing calls it
FreeMemory          ldd       >stacklow,y     ; get the lowest point the stack reached
                    subd      >heaptop,y      ; take away the end of the data
                    rts                       ; return the number of bytes free

* adds a base address to each pointer named in a table of offsets.
* enter with the number of pointers in D, the base in X, the table in
* Y and the data area in U. Y ends past the table
RelocateWords       pshs      x               ; save the base to add
                    leax      d,y             ; go one byte for each word along the table
                    leax      d,x             ; and again to reach the end of the table
                    pshs      x               ; save the end of the table
RelocateLoop        ldd       ,y++            ; get the offset of the next pointer
                    leax      d,u             ; point at it in the data area
                    ldd       ,x              ; get its value
                    addd      $02,s           ; add the base
                    std       ,x              ; store the finished address
                    cmpy      ,s              ; is this the end of the table
                    bne       RelocateLoop    ; branch if not
                    leas      $04,s           ; drop the end and the base
                    rts                       ; return to the startup code

* the signal handler. enter with the signal number in D. a keyboard
* abort restores the terminal, deletes the boot list and exits with
* the signal number as status. any other signal is ignored
HandleSignal        pshs      u,b,a           ; save the register and the signal number
                    ldd       #$FFBA          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       ,s              ; get the signal number
                    cmpd      #S$Abort        ; is it the keyboard abort
                    bne       SignalIgnored   ; ignore the signal if not
                    lbsr      ClearScreen     ; clear the screen
                    lbsr      RestoreTerminal ; put the terminal back as it was
                    lbsr      DeleteBootList  ; remove the unfinished boot list
                    ldd       ,s              ; use the signal number as the exit status
                    lbsr      ExitProgram     ; leave the program
SignalIgnored       leas      $02,s           ; drop the signal number
                    puls      pc,u            ; carry on where the signal arrived

* the main program. it runs each stage in order and exits. the
* argument count in D and the argument list on the stack are not used
ConfigMain          pshs      u               ; save the register variable
                    ldd       #$FFBC          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    bsr       SetUpTerminal   ; prepare the screen and ask how many drives there are
                    lbsr      ReadModuleDir   ; read the names of the available modules
                    lbsr      PreselectDefaults ; select the usual devices
                    lbsr      ChooseItems     ; let the user choose the devices
                    lbsr      ChooseSubroutines ; let the user choose the subroutine modules
                    lbsr      WriteBootList   ; write the list of boot modules
                    lbsr      RunOs9gen       ; make the new boot file from the list
                    lbsr      AddCommands     ; offer to copy the commands
                    lbsr      ClearScreen     ; clear the screen
                    lbsr      RestoreTerminal ; put the terminal back as it was
                    clra                      ; no error
                    clrb                      ; clear the low byte too
                    lbsr      ExitProgram     ; leave the program
                    puls      pc,u            ; never reached

* saves the terminal options, turns echo and automatic line feed off,
* installs the signal handler, sets the page layout from the screen
* width, shows the title and asks how many drives there are. nothing
* goes in or comes out
SetUpTerminal       pshs      u               ; save the register variable
                    ldd       #$FFB4          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$04,s          ; make room for the screen width and the options address
                    leax      >rawopts,y      ; point at the options to be changed
                    stx       $02,s           ; remember their address
                    leax      >savedopts,y    ; point at the copy to put back at the end
                    pshs      x               ; pass it as the buffer
                    clra                      ; standard input
                    clrb                      ; which is also the code for the options
                    pshs      b,a             ; pass the path number
                    lbsr      Getstat         ; save the terminal options as they are now
                    leas      $04,s           ; drop the arguments
                    ldd       $02,s           ; get the address of the options to be changed
                    pshs      b,a             ; pass it as the buffer
                    clra                      ; standard input
                    clrb                      ; which is also the code for the options
                    pshs      b,a             ; pass the path number
                    lbsr      Getstat         ; read a second copy of the options
                    leas      $04,s           ; drop the arguments
                    clra                      ; zero switches an option off
                    clrb                      ; it is also the path number and the options code
                    ldx       $02,s           ; point at the options to be changed
                    stb       PD.ALF-PD.OPT,x ; no automatic line feed
                    stb       PD.EKO-PD.OPT,x ; no echo of the keys
                    pshs      x,b,a           ; pass the buffer and the path number
                    lbsr      Setstat         ; make the new options active
                    leas      $04,s           ; drop the arguments
                    leax      >HandleSignal,pcr ; point at the signal handler
                    tfr       x,d             ; pass its address
                    lbsr      Intercept       ; have signals sent to it
                    bsr       GetScreenColumns ; find the width of the screen
                    std       ,s              ; save the number of columns
                    ldx       ,s              ; get it for the compares
                    bra       TestColumns     ; choose the page layout

WideLayout          ldd       #$0018          ; 24 columns in from the left
                    std       <leftcolumn     ; centre the display on the wide screen
                    ldd       #$0012          ; 18 items fit on a page
                    bra       SetPageLines    ; go and store that

NarrowLayout        clra                      ; start at the left edge
                    clrb                      ; clear the low byte too
                    std       <leftcolumn     ; there is no room for a margin
                    ldd       #$000A          ; ten items fit on a page
SetPageLines        std       <pagelines      ; set the number of items on a page
                    bra       LayoutDone      ; the layout is done

TestColumns         cmpx      #$0050          ; is the screen 80 columns wide
                    beq       WideLayout      ; branch if so
                    cmpx      #$0020          ; is it 32 columns wide
                    beq       NarrowLayout    ; branch if so
                    lbra      NarrowLayout    ; treat any other width as 32 columns

LayoutDone          lbsr      ClearScreen     ; clear the screen
                    clra                      ; zero hides the cursor
                    clrb                      ; clear the low byte too
                    lbsr      SetCursorVisible ; turn the cursor off
                    lbsr      ShowTitleScreen ; show the title and the copyright
                    bsr       AskDriveCount   ; ask how many drives there are
                    std       <singledrive    ; remember whether there is only one
                    lbsr      ClearScreen     ; clear the screen
                    ldd       #$0005          ; the first item row
                    std       <cursorrow      ; start the arrow there
                    lbsr      ShowBuildingList ; say that the descriptor list is being built
                    lbra      DropTwoArgs     ; drop the width and the options address and return

* returns the width of the screen in D, or 32 if the driver cannot say
GetScreenColumns    pshs      y               ; save the base of the data area
                    lda       #$01            ; standard output
                    ldb       #SS.ScSiz       ; ask for the size of the screen
                    os9       I$GetStt        ; get the number of columns and rows
                    bcc       GotColumns      ; branch if the driver knows
                    ldd       #$0020          ; otherwise assume 32 columns
                    bra       ReturnColumns   ; return that

GotColumns          tfr       x,d             ; return the number of columns
ReturnColumns       puls      pc,y            ; restore the base of the data area and return

* puts back the terminal options found at the start and turns the
* cursor on
RestoreTerminal     pshs      u               ; save the register variable
                    ldd       #$FFBC          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    bsr       SetSavedOptions ; put the terminal options back
                    ldd       #$0001          ; one shows the cursor
                    lbsr      SetCursorVisible ; turn the cursor on again
                    puls      pc,u            ; restore the register variable and return

* shows the drive question and waits for a 1 or a 2. returns 1 in D
* for one drive and 0 for two or more
AskDriveCount       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ShowDriveMenu   ; show the question and the two answers
DriveKeyLoop        ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the key buffer
                    pshs      x               ; pass the buffer
                    clra                      ; standard input
                    clrb                      ; clear the low byte too
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    ldb       <charbuffer     ; get the key
                    sex                       ; widen it to a word
                    tfr       d,x             ; move it for the compares
                    bra       TestDriveKey    ; see which key it is

OneDrive            ldd       #$0001          ; say there is only one drive
                    puls      pc,u            ; restore the register variable and return

TwoDrives           clra                      ; say there are two or more drives
                    clrb                      ; clear the low byte too
                    puls      pc,u            ; restore the register variable and return

BadDriveKey         lbsr      SoundBell       ; complain about the wrong key
                    bra       DriveKeyLoop    ; wait for another one

TestDriveKey        cmpx      #'1             ; is it a one
                    beq       OneDrive        ; branch if so
                    cmpx      #'2             ; is it a two
                    beq       TwoDrives       ; branch if so
                    bra       BadDriveKey     ; reject any other key

                    puls      pc,u            ; never reached

* sets the terminal options found at the start. it ends in
* SetRawOptions and returns the result of the call in D
SetSavedOptions     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >savedopts,y    ; point at the options saved at the start
                    bra       SetOptions      ; go and set them

* sets the terminal options without echo and automatic line feed.
* returns the result of the call in D
SetRawOptions       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >rawopts,y      ; point at the options without echo
SetOptions          pshs      x               ; pass the options buffer
                    clra                      ; standard input
                    clrb                      ; which is also the code for the options
                    pshs      b,a             ; pass the path number
                    lbsr      Setstat         ; set the terminal options
DropTwoArgs         leas      $04,s           ; drop the two words
                    puls      pc,u            ; restore the register variable and return

* the selection menu. it shows the commands, the subroutine modules or
* the descriptors, chosen by commandmode and subrmode, and acts on the
* keys until the user is done. it works in the modules directory and
* changes to the parent directory at the end
ChooseItems         pshs      u               ; save the register variable
                    ldd       #$FFB6          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the number of descriptors
                    leax      >moduledir,y    ; point at the modules directory name
                    tfr       x,d             ; pass it as the path
                    lbsr      Chdir           ; make it the data directory
                    ldd       <commandmode    ; are commands being chosen
                    beq       TrySubrList     ; branch if not
                    ldd       <commandlist    ; start with the first command
                    bra       SetFirstPage    ; go and set the first page

TrySubrList         ldd       <subrmode       ; are subroutine modules being chosen
                    beq       UseDescriptors  ; branch if not
                    ldd       <subrlist       ; start with the first subroutine module
                    std       <pagefirst      ; it goes at the top of the page
                    ldd       <itemcount      ; get the number of descriptors
                    std       ,s              ; keep it until the menu is done
                    ldd       <subrcount      ; get the number of subroutine modules
                    std       <itemcount      ; the menu counts those instead
                    bra       StartMenu       ; the first page is set

UseDescriptors      ldd       <descriptorlist ; start with the first descriptor
SetFirstPage        std       <pagefirst      ; it goes at the top of the page
StartMenu           ldd       #$0001          ; the first item
                    std       <topitem        ; is at the top of the page
                    lbsr      ClearScreen     ; clear the screen
                    lbsr      ShowMenuHeader  ; show the key help and the heading
MenuPageLoop        ldu       #$0000          ; stay on this page until told otherwise
                    lbsr      ShowItemPage    ; show the items and the arrow
MenuKeyLoop         ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the key buffer
                    pshs      x               ; pass the buffer
                    clra                      ; standard input
                    clrb                      ; clear the low byte too
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    ldb       <charbuffer     ; get the key
                    sex                       ; widen it to a word
                    tfr       d,x             ; move it for the compares
                    bra       TestMenuKey     ; see which key it is

SelectKey           lbsr      ToggleItem      ; select or unselect the item at the arrow
                    lbra      MenuKeyDone     ; go on to the next key

HelpKey             lbsr      ShowItemHelp    ; show the help for the item at the arrow
                    lbra      MenuKeyDone     ; go on to the next key

UpKey               lbsr      CursorUp        ; move the arrow up
                    lbra      MenuKeyDone     ; go on to the next key

DownKey             lbsr      CursorDown      ; move the arrow down
                    lbra      MenuKeyDone     ; go on to the next key

LeftKey             lbsr      PageBack        ; show the page before this one
                    lbra      MenuKeyDone     ; go on to the next key

RightKey            ldu       #$0001          ; ask for the next page
                    lbra      MenuKeyDone     ; go and see if there is one

BadMenuKey          lbsr      SoundBell       ; complain about the wrong key
                    lbra      MenuKeyDone     ; go on to the next key

TestMenuKey         cmpx      #'s             ; is it a small s for select
                    beq       SelectKey       ; branch if so
                    cmpx      #'S             ; is it a capital s
                    lbeq      SelectKey       ; branch if so
                    cmpx      #'h             ; is it a small h for help
                    beq       HelpKey         ; branch if so
                    cmpx      #'H             ; is it a capital h
                    lbeq      HelpKey         ; branch if so
                    cmpx      #C$FORM         ; is it the up arrow
                    beq       UpKey           ; branch if so
                    cmpx      #C$LF           ; is it the down arrow
                    beq       DownKey         ; branch if so
                    cmpx      #'d             ; is it a small d for done
                    beq       DoneKey         ; branch if so
                    cmpx      #'D             ; is it a capital d
                    beq       DoneKey         ; branch if so
                    cmpx      #C$BSP          ; is it the left arrow
                    beq       LeftKey         ; branch if so
                    cmpx      #C$RARR         ; is it the right arrow
                    beq       RightKey        ; branch if so
                    bra       BadMenuKey      ; reject any other key

DoneKey             lbsr      ClearTopLines   ; clear the heading to make room for the question
                    ldd       <topitem        ; get the number of the first item on the page
                    addd      <pagelines      ; add the items on a page
                    addd      #$FFFF          ; less one gives the last item on the page
                    cmpd      <itemcount      ; is that the end of the list
                    bge       LastPageDone    ; branch if so
                    lbsr      ConfirmEarlyDone ; warn that there are more items and ask
                    std       -$02,s          ; set the flags from the answer
                    bne       LeaveMenu       ; branch if the user is done
                    bra       ResumeMenu      ; otherwise put the menu back

LastPageDone        lbsr      ConfirmDone     ; ask if the user is sure
                    std       -$02,s          ; set the flags from the answer
                    beq       ResumeMenu      ; branch if the user is not done
LeaveMenu           leax      $02,s           ; keep the stack position for the way out
                    bra       MenuExit        ; leave the menu

ResumeMenu          lbsr      ClearTopLines   ; remove the question
                    lbsr      ShowMenuHeader  ; show the key help and the heading again
MenuKeyDone         stu       -$02,s          ; was the next page asked for
                    lbeq      MenuKeyLoop     ; branch if not to wait for another key
                    ldd       <topitem        ; get the number of the first item on the page
                    addd      <pagelines      ; add the items on a page
                    cmpd      <itemcount      ; is there another page
                    ble       NextMenuPage    ; branch if so
                    lbsr      SoundBell       ; complain that this is the last page
                    bra       TestMenuPage    ; show the same page again

NextMenuPage        ldd       <topitem        ; get the number of the first item on the page
                    addd      <pagelines      ; add the items on a page
                    std       <topitem        ; that is the first item of the next page
                    ldd       <nextpage       ; get the item after the last one shown
                    std       <pagefirst      ; it goes at the top of the next page
TestMenuPage        ldd       <topitem        ; get the number of the first item on the page
                    cmpd      <itemcount      ; is it still within the list
                    lble      MenuPageLoop    ; show the page if so
                    bra       MenuFinished    ; otherwise leave the menu

MenuExit            leas      -$02,x          ; restore the stack position
MenuFinished        ldd       <subrmode       ; were subroutine modules being chosen
                    beq       LeaveModuleDir  ; branch if not
                    ldd       ,s              ; get the number of descriptors back
                    std       <itemcount      ; make it the item count again
                    lbsr      StartBootList   ; say that the boot list is being built
LeaveModuleDir      leax      >parentdir,y    ; point at the parent directory name
                    tfr       x,d             ; pass it as the path
                    lbsr      Chdir           ; leave the modules directory
                    lbra      DropWordReturn  ; drop the saved count and return

* runs the selection menu on the list of subroutine modules
ChooseSubroutines   pshs      u               ; save the register variable
                    ldd       #$FFBC          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       #$0001          ; the menu is for subroutine modules
                    std       <subrmode       ; tell the menu so
                    lbsr      ChooseItems     ; let the user choose from them
                    clra                      ; the menu is for descriptors again
                    clrb                      ; clear the low byte too
                    std       <subrmode       ; tell the menu so
                    puls      pc,u            ; restore the register variable and return

* warns that there are more items to see and then asks if the user is
* sure. returns 1 in D for yes and 0 for no
ConfirmEarlyDone    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    clra                      ; the top row
                    clrb                      ; clear the low byte too
                    pshs      b,a             ; pass the row
                    ldd       #$0006          ; column 6
                    lbsr      MoveCursor      ; put the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0014          ; the length of the warning
                    pshs      b,a             ; pass the length
                    leax      >stillmoretext,y ; point at the warning about more items
                    pshs      x               ; pass the text
                    ldd       #$0001          ; standard output
                    lbsr      Write           ; show the warning
                    leas      $04,s           ; drop the arguments
                    bsr       ConfirmDone     ; ask if the user is sure
                    puls      pc,u            ; return the answer

* asks if the user is sure and waits for y or n. returns 1 in D for
* yes and 0 for no
ConfirmDone         pshs      u               ; save the register variable
                    ldd       #$FFB8          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       #$0001          ; the second row
                    pshs      b,a             ; pass the row
                    ldd       #$0006          ; column 6
                    lbsr      MoveCursor      ; put the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0014          ; the length of the question
                    pshs      b,a             ; pass the length
                    leax      >suretext,y     ; point at the question
                    pshs      x               ; pass the text
                    ldd       #$0001          ; standard output
                    lbsr      Write           ; ask if the user is sure
                    leas      $04,s           ; drop the arguments
ConfirmKeyLoop      ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the key buffer
                    pshs      x               ; pass the buffer
                    clra                      ; standard input
                    clrb                      ; clear the low byte too
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    ldb       <charbuffer     ; get the key
                    sex                       ; widen it to a word
                    tfr       d,x             ; move it for the compares
                    bra       TestConfirmKey  ; see which key it is

ConfirmYes          ldd       #$0001          ; one means yes
                    puls      pc,u            ; restore the register variable and return

ConfirmNo           clra                      ; zero means no
                    clrb                      ; clear the low byte too
                    puls      pc,u            ; restore the register variable and return

BadConfirmKey       lbsr      SoundBell       ; complain about the wrong key
                    bra       ConfirmKeyLoop  ; wait for another one

TestConfirmKey      cmpx      #'Y             ; is it a capital y
                    beq       ConfirmYes      ; branch if so
                    cmpx      #'y             ; is it a small y
                    lbeq      ConfirmYes      ; branch if so
                    cmpx      #'N             ; is it a capital n
                    beq       ConfirmNo       ; branch if so
                    cmpx      #'n             ; is it a small n
                    lbeq      ConfirmNo       ; branch if so
                    bra       BadConfirmKey   ; reject any other key

                    puls      pc,u            ; never reached

* shows a page of items starting at pagefirst, marks the selected ones
* and puts the arrow on the first. it sets endrow, cursorrow and
* nextpage
ShowItemPage        pshs      u               ; save the register variable
                    ldd       #$FFB4          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$04,s          ; make room for the name length and the line count
                    lbsr      ClearItemArea   ; remove the page shown before
                    ldd       #$0005          ; the first item row
                    std       <endrow         ; nothing is shown yet
                    ldu       <pagefirst      ; start with the first item of the page
                    std       <cursorrow      ; draw it on the first row
                    ldd       #$0001          ; count the first line
                    lbra      TestItemLine    ; see if there is a line to draw

ShowItemLoop        stu       -$02,s          ; is there another item
                    lbeq      ItemPageDone    ; branch if not
                    ldd       <cursorrow      ; get the row to draw on
                    pshs      b,a             ; pass the row
                    ldd       #$0008          ; the name goes in column 8
                    lbsr      MoveCursor      ; put the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       <commandmode    ; are commands being shown
                    beq       ShowPlainName   ; branch if not
                    pshs      u               ; take the item
                    ldd       #$0002          ; step past its selected flag
                    addd      ,s++            ; to get the address of its name
                    lbsr      Strlen          ; measure the name
                    pshs      b,a             ; pass the length
                    pshs      u               ; take the item
                    ldd       #$0002          ; step past its selected flag
                    addd      ,s++            ; to get the address of its name
                    pshs      b,a             ; pass the name
                    bra       WriteItemName   ; go and write it

ShowPlainName       tfr       u,d             ; pass the item
                    lbsr      StripExtension  ; copy its name without the extension
                    std       ,s              ; save the length of the name
                    pshs      b,a             ; pass the length
                    leax      >itemname,y     ; point at the shortened name
                    pshs      x               ; pass the name
WriteItemName       ldd       #$0001          ; standard output
                    lbsr      Write           ; show the name
                    leas      $04,s           ; drop the arguments
                    ldd       ,u              ; is the item selected
                    beq       NextItemRow     ; branch if not
                    ldd       #$0001          ; one draws the mark
                    lbsr      ShowSelectMark  ; mark the item as selected
NextItemRow         ldd       <endrow         ; get the row after the last item
                    addd      #$0001          ; count this item
                    std       <endrow         ; store the new end of the items
                    ldd       <cursorrow      ; get the row just drawn
                    addd      #$0001          ; move down one
                    std       <cursorrow      ; draw the next item there
                    ldu       <nodenext,u     ; move to the next item
                    tfr       u,d             ; take its address
                    std       <nextpage       ; the next page starts here if this one is full
                    bra       CountItemLine   ; go on to the next line

CountItemLine       ldd       $02,s           ; get the line count
                    addd      #$0001          ; count the next line
TestItemLine        std       $02,s           ; store the line count
                    ldd       $02,s           ; get it back for the compare
                    cmpd      <pagelines      ; is the page full
                    lble      ShowItemLoop    ; branch if not
ItemPageDone        ldd       #$0005          ; the first item row
                    std       <cursorrow      ; put the arrow back at the top
                    lbsr      DrawArrow       ; draw it there
                    leas      $04,s           ; drop the name length and the line count
                    puls      pc,u            ; restore the register variable and return

* shows the page before this one, or rings the bell on the first page.
* it finds the first item by walking the list from its head
PageBack            pshs      u               ; save the register variable
                    ldd       #$FFBA          ; ask for the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the item number
                    ldd       <topitem        ; get the number of the first item on the page
                    cmpd      #$0001          ; is this the first page
                    lbeq      RingAndDrop     ; complain and return if so
                    ldd       <topitem        ; get the number of the first item on the page
                    subd      <pagelines      ; take away the items on a page
                    std       <topitem        ; that is the first item of the page before
                    ldd       <commandmode    ; are commands being chosen
                    beq       BackTrySubrs    ; branch if not
                    ldu       <commandlist    ; start with the first command
                    bra       FindPageStart   ; go and find the item

BackTrySubrs        ldd       <subrmode       ; are subroutine modules being chosen
                    beq       BackDescriptors ; branch if not
                    ldu       <subrlist       ; start with the first subroutine module
                    bra       FindPageStart   ; go and find the item

BackDescriptors     ldu       <descriptorlist ; start with the first descriptor
FindPageStart       ldd       #$0001          ; it has the number one
                    bra       TestPageStart   ; start the count there

FindPageLoop        ldu       <nodenext,u     ; move to the next item
                    ldd       ,s              ; get the item number
                    addd      #$0001          ; count the item
TestPageStart       std       ,s              ; store the item number
                    ldd       ,s              ; get it back for the compare
                    cmpd      <topitem        ; is this the first item of the page wanted
                    blt       FindPageLoop    ; branch if not there yet
                    stu       <pagefirst      ; put the item at the top of the page
                    lbsr      ShowItemPage    ; show the page
                    lbra      DropWordReturn  ; drop the item number and return

* copy the name in a node to itemname up to the first dot. takes the
* node in D and returns the length of the bare name in D
StripExtension      pshs      u,b,a           ; save the register variable and the name node
                    ldd       #$FFBA          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      -$04,s          ; make room for the length and the source pointer
                    leau      >itemname,y     ; build the bare name here
                    ldd       $04,s           ; get the node
                    addd      #nodename       ; step over the selected flag to its name
                    std       $02,s           ; make that the source pointer
                    clra                      ; start with a length
                    clrb                      ; of zero
                    bra       StripNextChar   ; go and copy the first character

StripNameLoop       ldd       ,s              ; get the length so far
                    addd      #$0001          ; count the character just copied
StripNextChar       std       ,s              ; keep the length
                    ldx       $02,s           ; get the source pointer
                    leax      $01,x           ; move it past this character
                    stx       $02,s           ; and save it for the next one
                    ldb       -$01,x          ; get the character
                    stb       ,u+             ; copy it to the bare name
                    cmpb      #C$PERD         ; is it the dot before the extension
                    bne       StripNameLoop   ; branch if not
                    clra                      ; make a terminating
                    clrb                      ; zero
                    stb       ,-u             ; write it over the dot
                    ldd       ,s              ; return the length without the extension
                    leas      $06,s           ; drop the length and the source pointer and the node
                    puls      pc,u            ; restore the register variable and return

* work out which item the arrow points at. returns its item number in
* D
GetCursorItem       pshs      u               ; save the register variable
                    ldd       #$FFC0          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldd       <cursorrow      ; get the screen row of the arrow
                    addd      #-5             ; count from the first item row
                    addd      <topitem        ; add the number of the first item on the page
                    puls      pc,u            ; return the item number

* select or deselect the item under the arrow and redraw its mark. for
* a descriptor the use counts of its driver and file manager follow.
* rings the bell if there is no such item
ToggleItem          pshs      u               ; save the register variable
                    ldd       #$FFB8          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      -$02,s          ; make room for the item number
                    bsr       GetCursorItem   ; find the item under the arrow
                    std       ,s              ; keep its number
                    ldd       <commandmode    ; are commands being chosen
                    beq       ToggleFromPage  ; branch if not
                    ldu       <commandlist    ; search the command list from its head
                    bra       ToggleTestNode  ; go and test the first node

ToggleFromPage      ldu       <pagefirst      ; search from the first item on the page
                    bra       ToggleTestNode  ; go and test the first node

ToggleFindLoop      ldd       ,s              ; get the wanted item number
                    cmpd      <nodenumber,u   ; is it this node
                    bne       ToggleNextNode  ; branch if not
                    ldd       ,u              ; is the item selected now
                    bne       ToggleClearFlag ; branch if so
                    ldd       #$0001          ; it was not so select it
                    bra       ToggleStoreFlag ; go and store the flag

ToggleClearFlag     clra                      ; it was selected
                    clrb                      ; so clear the flag
ToggleStoreFlag     std       ,u              ; store the new selected flag
                    ldd       <commandmode    ; are commands being chosen
                    bne       ToggleShowMark  ; branch if so as they have no driver
                    ldd       <subrmode       ; are subroutine modules being chosen
                    bne       ToggleShowMark  ; branch if so as they have no driver
                    ldd       ,u              ; get the new selected flag
                    pshs      b,a             ; pass it as the direction to count
                    tfr       u,d             ; pass the descriptor node
                    bsr       CountUsage      ; count the use of its driver and file manager
                    leas      $02,s           ; drop the argument
ToggleShowMark      ldd       ,u              ; get the new selected flag
                    lbsr      ShowSelectMark  ; redraw the mark beside the item
                    lbra      DropWordReturn  ; drop the item number and return

ToggleNextNode      ldu       <nodenext,u     ; move to the next node
ToggleTestNode      stu       -$02,s          ; is there a node
                    bne       ToggleFindLoop  ; branch if so
                    lbra      RingAndDrop     ; no such item so ring the bell and return

* add one to or take one from the use counts of the driver and file
* manager of a descriptor. takes the descriptor node in D and on the
* stack a flag that is nonzero to add
CountUsage          pshs      u               ; save the register variable
                    tfr       d,u             ; point at the descriptor node
                    ldd       #$FFC0          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldd       $04,s           ; was the descriptor selected
                    beq       CountOneLess    ; branch if not
                    ldd       [<nodelink,u]   ; get the use count of the driver
                    addd      #$0001          ; one more descriptor uses it
                    std       [<nodelink,u]   ; store it in the driver node
                    ldx       <nodelink,u     ; point at the driver node
                    ldd       [<nodelink,x]   ; get the use count of its file manager
                    addd      #$0001          ; one more descriptor uses it
                    bra       StoreManagerCount ; go and store it

CountOneLess        ldd       [<nodelink,u]   ; get the use count of the driver
                    addd      #-1             ; one descriptor fewer uses it
                    std       [<nodelink,u]   ; store it in the driver node
                    ldx       <nodelink,u     ; point at the driver node
                    ldd       [<nodelink,x]   ; get the use count of its file manager
                    addd      #-1             ; one descriptor fewer uses it
StoreManagerCount   std       [<nodelink,x]   ; store it in the file manager node
                    puls      pc,u            ; restore the register variable and return

* move the arrow up one row or ring the bell if it is on the first
* item
CursorUp            pshs      u               ; save the register variable
                    ldd       #$FFBC          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldd       <cursorrow      ; get the row of the arrow
                    cmpd      #$0005          ; is it on the first item row
                    ble       RingAndReturn   ; branch if so as it can go no higher
                    lbsr      EraseArrow      ; rub the arrow out
                    ldd       <cursorrow      ; get the row of the arrow
                    addd      #-1             ; move up one row
                    std       <cursorrow      ; make that the arrow row
                    lbsr      DrawArrow       ; draw the arrow there
                    bra       ReturnOne       ; go and return

* move the arrow down one row or ring the bell if it is on the last
* item
CursorDown          pshs      u               ; save the register variable
                    ldd       #$FFBC          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldd       <endrow         ; get the row after the last item
                    addd      #-1             ; step back to the row of the last item
                    cmpd      <cursorrow      ; is the arrow already there
                    ble       RingAndReturn   ; branch if so as it can go no lower
                    ldd       <cursorrow      ; get the row of the arrow
                    lbsr      EraseArrow      ; rub the arrow out
                    ldd       <cursorrow      ; get the row of the arrow
                    addd      #$0001          ; move down one row
                    std       <cursorrow      ; make that the arrow row
                    lbsr      DrawArrow       ; draw the arrow there
                    bra       ReturnOne       ; go and return

RingAndReturn       lbsr      SoundBell       ; tell the user the arrow cannot move
ReturnOne           puls      pc,u            ; restore the register variable and return

* show the help for the item under the arrow. a command uses its
* record in cmds.hp and anything else has a help file of its own name.
* rings the bell if there is no such item
ShowItemHelp        pshs      u               ; save the register variable
                    ldd       #$FFB8          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      -$02,s          ; make room for the item number
                    lbsr      GetCursorItem   ; find the item under the arrow
                    std       ,s              ; keep its number
                    ldd       <commandmode    ; are commands being chosen
                    beq       HelpFromPage    ; branch if not
                    ldu       <commandlist    ; search the command list from its head
                    bra       HelpTestNode    ; go and test the first node

HelpFromPage        ldu       <pagefirst      ; search from the first item on the page
                    bra       HelpTestNode    ; go and test the first node

HelpFindLoop        ldd       ,s              ; get the wanted item number
                    cmpd      <nodenumber,u   ; is it this node
                    bne       HelpNextNode    ; branch if not
                    ldd       <commandmode    ; are commands being chosen
                    bne       HelpForCommand  ; branch if so
                    tfr       u,d             ; pass the node
                    lbsr      StripExtension  ; copy its name without the extension
                    leax      >helpext,y      ; point at the help file extension
                    pshs      x               ; pass it as the text to add
                    leax      >itemname,y     ; point at the bare name
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; make the help file name
                    leas      $02,s           ; drop the argument
                    clra                      ; no item number is needed
                    clrb                      ; for a help file of its own
                    pshs      b,a             ; pass it
                    leax      >itemname,y     ; point at the help file name
                    bra       HelpShowFile    ; go and show the help

HelpForCommand      ldd       <nodenumber,u   ; get the number of the command
                    pshs      b,a             ; pass it to pick the help record
                    leax      >CmdHelpName,pcr ; point at the command help file name
HelpShowFile        tfr       x,d             ; pass the file name
                    lbsr      ShowHelpText    ; show the help text
                    lbra      DropAndReturn   ; drop both words and return

HelpNextNode        ldu       <nodenext,u     ; move to the next node
HelpTestNode        stu       -$02,s          ; is there a node
                    bne       HelpFindLoop    ; branch if so
RingAndDrop         lbsr      SoundBell       ; tell the user that cannot be done
                    lbra      DropWordReturn  ; drop the spare word and return

* clear the screen and say that the boot list is being built
StartBootList       pshs      u               ; save the register variable
                    ldd       #$FFBC          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    lbsr      ClearScreen     ; clear the screen
                    lbsr      ShowBuildingBoot ; say that the boot list is being built
                    puls      pc,u            ; restore the register variable and return

* select the items that nearly every boot needs which are the
* descriptors DD and TERM and the subroutine module CO32
PreselectDefaults   pshs      u               ; save the register variable
                    ldd       #$FFBC          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leax      >DefaultDevName,pcr ; point at the default device name
                    tfr       x,d             ; pass it
                    bsr       PreselectDevice ; select its descriptor
                    leax      >TermDevName,pcr ; point at the terminal name
                    tfr       x,d             ; pass it
                    bsr       PreselectDevice ; select its descriptor
                    leax      >ScreenSubrName,pcr ; point at the 32 column screen module name
                    tfr       x,d             ; pass it
                    bsr       PreselectSubr   ; select that subroutine module
                    puls      pc,u            ; restore the register variable and return

* select the first descriptor whose name contains a text and count the
* use of its driver and file manager. takes the text in D
PreselectDevice     pshs      u,b,a           ; save the register variable and the text to find
                    ldd       #$FFB6          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldu       <descriptorlist ; start at the head of the descriptor list
                    bra       PreselDevTest   ; go and test the first node

PreselDevLoop       ldd       ,s              ; get the text to find
                    pshs      b,a             ; pass it
                    pshs      u               ; take the node address
                    ldd       #nodename       ; and the offset of its name
                    addd      ,s++            ; to pass the name to search
                    lbsr      FindSubstring   ; look for the text in the name
                    std       ,s++            ; drop the argument and test the result
                    beq       PreselDevNext   ; branch if the text is not there
                    ldd       #$0001          ; mark the descriptor
                    std       ,u              ; as selected
                    pshs      b,a             ; pass the flag so that the use is added
                    tfr       u,d             ; pass the descriptor node
                    lbsr      CountUsage      ; count the use of its driver and file manager
DropAndReturn       leas      $02,s           ; drop the argument
                    bra       DropWordReturn  ; go and drop the last word and return

PreselDevNext       ldu       <nodenext,u     ; move to the next node
PreselDevTest       stu       -$02,s          ; is there a node
                    bne       PreselDevLoop   ; branch if so
                    bra       DropWordReturn  ; none matched so return

* select the first subroutine module whose name contains a text. takes
* the text in D
PreselectSubr       pshs      u,b,a           ; save the register variable and the text to find
                    ldd       #$FFB6          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldu       <subrlist       ; start at the head of the subroutine list
                    bra       PreselSubrTest  ; go and test the first node

PreselSubrLoop      ldd       ,s              ; get the text to find
                    pshs      b,a             ; pass it
                    pshs      u               ; take the node address
                    ldd       #nodename       ; and the offset of its name
                    addd      ,s++            ; to pass the name to search
                    lbsr      FindSubstring   ; look for the text in the name
                    std       ,s++            ; drop the argument and test the result
                    beq       PreselSubrNext  ; branch if the text is not there
                    ldd       #$0001          ; mark the module
                    std       ,u              ; as selected
                    bra       DropWordReturn  ; go and return

PreselSubrNext      ldu       <nodenext,u     ; move to the next node
PreselSubrTest      stu       -$02,s          ; is there a node
                    bne       PreselSubrLoop  ; branch if so
DropWordReturn      leas      $02,s           ; drop the last word on the stack
                    puls      pc,u            ; restore the register variable and return

CmdHelpName         fcc       "cmds.hp"       ; the file of command help records
                    fcb       $00             ; end of the name
DefaultDevName      fcc       "DD"            ; the default device
                    fcb       $00             ; end of the name
TermDevName         fcc       "TERM"          ; the terminal
                    fcb       $00             ; end of the name
ScreenSubrName      fcc       "CO32"          ; the 32 column screen subroutines
                    fcb       $00             ; end of the name

* read the modules directory and build the lists of device descriptors
* and subroutine modules in directory order. other files are ignored.
* exits the program if the directory cannot be opened or positioned
ReadModuleDir       pshs      u               ; save the register variable
                    ldd       #$FF92          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      <-$24,s         ; make room for an entry and the path and the last node
                    ldd       #DIR.+READ.     ; open a directory for reading
                    pshs      b,a             ; pass the access mode
                    leax      >moduledir,y    ; point at the modules directory name
                    tfr       x,d             ; pass it
                    lbsr      Open            ; open the modules directory
                    leas      $02,s           ; drop the argument
                    std       <$20,s          ; keep the path number
                    cmpd      #-1             ; did the open fail
                    bne       SkipDotEntries  ; branch if not
                    ldd       #$001B          ; the length of the message
                    pshs      b,a             ; pass it
                    leax      >OpenModDirMsg,pcr ; point at the message
                    tfr       x,d             ; pass it
                    lbsr      FatalError      ; report the error and exit
                    leas      $02,s           ; drop the argument
SkipDotEntries      clra                      ; seek from the start
                    clrb                      ; of the directory
                    pshs      b,a             ; pass the seek mode
                    ldd       #DIR.SZ*2       ; step over the first two entries
                    pshs      b,a             ; pass the low word of the position
                    clra                      ; the high word of the position
                    clrb                      ; is zero
                    pshs      b,a             ; pass it
                    ldd       <$26,s          ; get the directory path number
                    lbsr      Lseek           ; skip the entries for the directory and its parent
                    leas      $06,s           ; drop the arguments
                    ldd       $02,x           ; get the low word of the new position
                    pshs      b,a             ; pass it
                    ldd       ,x              ; get the high word of the new position
                    pshs      b,a             ; pass it
                    bsr       GetMinusOne     ; point at the constant and step over it
                    fdb       $FFFF,$FFFF     ; minus one as a long number
GetMinusOne         puls      x               ; get the address of the constant
                    lbsr      LongCompare     ; did the seek fail
                    lbne      ReadNextEntry   ; branch if not to read the first entry
                    ldd       #$001B          ; the length of the message
                    pshs      b,a             ; pass it
                    leax      >SeekModDirMsg,pcr ; point at the message
                    tfr       x,d             ; pass it
                    lbsr      FatalError      ; report the error and exit
                    leas      $02,s           ; drop the argument
                    lbra      ReadNextEntry   ; go and read the first entry

ModuleDirLoop       ldb       ,s              ; get the first character of the entry name
                    lbeq      ReadNextEntry   ; branch if the entry is deleted
                    leax      ,s              ; point at the entry name
                    pshs      x               ; pass it as the source
                    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strhcpy         ; copy the name and clear its final high bit
                    leas      $02,s           ; drop the argument
                    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      IsDescriptor    ; see if it is a device descriptor
                    std       -$02,s          ; test the answer
                    beq       TrySubroutine   ; branch if not
                    ldd       <descriptorlist ; is there a descriptor in the list yet
                    bne       AppendDescriptor ; branch if so
                    clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      AddDescriptor   ; make a node for the descriptor
                    leas      $02,s           ; drop the argument
                    std       <descriptorlist ; make it the head of the list
                    tfr       d,u             ; remember it as the last descriptor
                    bra       ReadNextEntry   ; go and read the next entry

AppendDescriptor    clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      AddDescriptor   ; make a node for the descriptor
                    leas      $02,s           ; drop the argument
                    std       <nodenext,u     ; link it after the last descriptor
                    ldu       <nodenext,u     ; remember it as the last descriptor
                    bra       ReadNextEntry   ; go and read the next entry

TrySubroutine       leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      IsSubroutine    ; see if it is a subroutine module
                    std       -$02,s          ; test the answer
                    beq       ReadNextEntry   ; branch if not to ignore the file
                    ldd       <subrlist       ; is there a subroutine module in the list yet
                    bne       AppendSubroutine ; branch if so
                    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      AddSubroutine   ; make a node for the module
                    std       <subrlist       ; make it the head of the list
                    bra       KeepLastSubr    ; go and remember it

AppendSubroutine    leax      >itemname,y     ; point at the item name
                    tfr       x,d             ; pass it
                    lbsr      AddSubroutine   ; make a node for the module
                    ldx       <$22,s          ; get the last module node
                    std       <nodenext,x     ; link the new node after it
KeepLastSubr        std       <$22,s          ; remember the new node as the last module
ReadNextEntry       ldd       #DIR.SZ         ; the size of a directory entry
                    pshs      b,a             ; pass it as the byte count
                    leax      $02,s           ; point at the entry
                    pshs      x               ; pass it as the buffer
                    ldd       <$24,s          ; get the directory path number
                    lbsr      Read            ; read the next entry
                    leas      $04,s           ; drop the arguments
                    std       -$02,s          ; test the number of bytes read
                    lbgt      ModuleDirLoop   ; branch if there was an entry
                    ldd       <$20,s          ; get the directory path number
                    lbsr      Close           ; close the directory
                    leas      <$24,s          ; drop the entry and the path and the last node
                    puls      pc,u            ; restore the register variable and return

* make a numbered node for a descriptor file and link it to the nodes
* of its driver and file manager. takes the file name in D and the
* next node on the stack and returns the node in D
AddDescriptor       pshs      u,b,a           ; save the register variable and the file name
                    ldd       #$FFB6          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      -$02,s          ; make room for the path number
                    ldd       $08,s           ; get the node that is to follow
                    pshs      b,a             ; pass it
                    ldd       $04,s           ; get the file name
                    lbsr      NewNode         ; make a node for it
                    leas      $02,s           ; drop the argument
                    tfr       d,u             ; point at the new node
                    ldd       <itemcount      ; get the number of descriptors
                    addd      #$0001          ; count this one
                    std       <itemcount      ; store the new count
                    std       <nodenumber,u   ; make it the item number of the node
                    leax      >moduledir,y    ; point at the modules directory name
                    tfr       x,d             ; pass it
                    lbsr      Chdir           ; make it the data directory
                    ldd       #READ.          ; open the file for reading
                    pshs      b,a             ; pass the access mode
                    ldd       $04,s           ; get the file name
                    lbsr      Open            ; open the descriptor file
                    leas      $02,s           ; drop the argument
                    std       ,s              ; keep the path number
                    cmpd      #-1             ; did the open fail
                    beq       DescOpenErr     ; branch if so
                    ldd       ,s              ; get the descriptor path number
                    lbsr      FindDriver      ; find or make the node of its driver
                    std       <nodelink,u     ; link the descriptor to the driver
                    ldd       ,s              ; get the descriptor path number
                    lbsr      FindManager     ; find or make the node of its file manager
                    ldx       <nodelink,u     ; point at the driver node
                    std       <nodelink,x     ; link the driver to the file manager
                    ldd       ,s              ; get the descriptor path number
                    lbsr      Close           ; close the descriptor file
                    bra       CloseModuleDir  ; go back to the parent directory

DescOpenErr         ldd       #$001E          ; the length of the message
                    pshs      b,a             ; pass it
                    leax      >OpenDescripMsg,pcr ; point at the message
                    tfr       x,d             ; pass it
                    lbsr      ReportError     ; report the error and wait for a key
                    leas      $02,s           ; drop the argument
                    lbsr      ClearTopLines   ; clear the message away
                    lbsr      ShowBuildingList ; say again that the list is being built
CloseModuleDir      leax      >parentdir,y    ; point at the parent directory name
                    tfr       x,d             ; pass it
                    lbsr      Chdir           ; go up out of the modules directory
                    tfr       u,d             ; return the new node
                    lbra      DropFourReturn  ; drop the path number and the file name and return

* make a numbered node for a subroutine module. takes the file name in
* D and returns the node in D. the caller links it into the list
AddSubroutine       pshs      u,b,a           ; save the register variable and the file name
                    ldd       #$FFB8          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    ldd       $02,s           ; get the file name
                    lbsr      NewNode         ; make a node for it
                    leas      $02,s           ; drop the argument
                    tfr       d,u             ; point at the new node
                    ldd       <subrcount      ; get the number of subroutine modules
                    addd      #$0001          ; count this one
                    std       <subrcount      ; store the new count
                    std       <nodenumber,u   ; make it the item number of the node
                    lbra      ReturnNode      ; return the new node

* find the node of the driver that a descriptor names or put a new one
* at the head of the driver list. takes the path of the open
* descriptor in D and returns the node in D
FindDriver          pshs      u,b,a           ; save the register variable and the descriptor path
                    ldd       #$FFB4          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    clra                      ; seek from the start
                    clrb                      ; of the file
                    pshs      b,a             ; pass the seek mode
                    ldd       #M$PDev         ; where the header holds the driver name offset
                    pshs      b,a             ; pass the low word of the position
                    clra                      ; the high word of the position
                    clrb                      ; is zero
                    pshs      b,a             ; pass it
                    ldd       $06,s           ; get the descriptor path number
                    lbsr      Lseek           ; move to the driver name offset
                    leas      $06,s           ; drop the arguments
                    ldd       ,s              ; get the descriptor path number
                    lbsr      ReadModuleName  ; read the driver name
                    leax      >driverext,y    ; point at the driver extension
                    pshs      x               ; pass it as the text to add
                    leax      >modulename,y   ; point at the driver name
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; make the driver file name
                    leas      $02,s           ; drop the argument
                    ldu       <driverlist     ; start at the head of the driver list
                    bra       FindDriverTest  ; go and test the first node

FindDriverLoop      leax      >modulename,y   ; point at the driver file name
                    pshs      x               ; pass it
                    pshs      u               ; take the node address
                    ldd       #nodename       ; and the offset of its name
                    addd      ,s++            ; to pass the name to compare
                    lbsr      Strcmp          ; is this the driver
                    std       ,s++            ; drop the argument and test the result
                    lbeq      ReturnNode      ; return this node if so
                    ldu       <nodenext,u     ; move to the next node
FindDriverTest      stu       -$02,s          ; is there a node
                    bne       FindDriverLoop  ; branch if so
                    ldd       <driverlist     ; get the head of the driver list
                    pshs      b,a             ; pass it as the next node
                    leax      >modulename,y   ; point at the driver file name
                    tfr       x,d             ; pass it
                    lbsr      NewNode         ; make a node for the new driver
                    leas      $02,s           ; drop the argument
                    std       <driverlist     ; make it the head of the list
                    lbra      DropWordExit    ; drop the path number and return the node

* find the node of the file manager that a descriptor names or put a
* new one at the head of the file manager list. takes the path of the
* open descriptor in D and returns the node in D
FindManager         pshs      u,b,a           ; save the register variable and the descriptor path
                    ldd       #$FFB4          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    clra                      ; seek from the start
                    clrb                      ; of the file
                    pshs      b,a             ; pass the seek mode
                    ldd       #M$FMgr         ; where the header holds the file manager name offset
                    pshs      b,a             ; pass the low word of the position
                    clra                      ; the high word of the position
                    clrb                      ; is zero
                    pshs      b,a             ; pass it
                    ldd       $06,s           ; get the descriptor path number
                    lbsr      Lseek           ; move to the file manager name offset
                    leas      $06,s           ; drop the arguments
                    ldd       ,s              ; get the descriptor path number
                    bsr       ReadModuleName  ; read the file manager name
                    leax      >managerext,y   ; point at the file manager extension
                    pshs      x               ; pass it as the text to add
                    leax      >modulename,y   ; point at the file manager name
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; make the file manager file name
                    leas      $02,s           ; drop the argument
                    ldu       <managerlist    ; start at the head of the file manager list
                    bra       FindManagerTest ; go and test the first node

FindManagerLoop     leax      >modulename,y   ; point at the file manager file name
                    pshs      x               ; pass it
                    pshs      u               ; take the node address
                    ldd       #nodename       ; and the offset of its name
                    addd      ,s++            ; to pass the name to compare
                    lbsr      Strcmp          ; is this the file manager
                    std       ,s++            ; drop the argument and test the result
                    lbeq      ReturnNode      ; return this node if so
                    ldu       <nodenext,u     ; move to the next node
FindManagerTest     stu       -$02,s          ; is there a node
                    bne       FindManagerLoop ; branch if so
                    ldd       <managerlist    ; get the head of the file manager list
                    pshs      b,a             ; pass it as the next node
                    leax      >modulename,y   ; point at the file manager file name
                    tfr       x,d             ; pass it
                    lbsr      NewNode         ; make a node for the new file manager
                    leas      $02,s           ; drop the argument
                    std       <managerlist    ; make it the head of the list
                    lbra      DropWordExit    ; drop the path number and return the node

* read a name from a module file into modulename as a zero terminated
* string. takes in D a path positioned at the header word that holds
* the offset of the name
ReadModuleName      pshs      u,b,a           ; save the register variable and the descriptor path
                    ldd       #$FFB1          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leas      -$03,s          ; make room for the name offset and a character
                    ldd       #$0002          ; read the two bytes of the offset
                    pshs      b,a             ; pass the byte count
                    leax      $02,s           ; point at the name offset
                    pshs      x               ; pass it as the buffer
                    ldd       $07,s           ; get the descriptor path number
                    lbsr      Read            ; read the offset of the name
                    leas      $04,s           ; drop the arguments
                    clra                      ; seek from the start
                    clrb                      ; of the file
                    pshs      b,a             ; pass the seek mode
                    ldd       $02,s           ; get the offset of the name
                    lbsr      IntToLong       ; make it a long number
                    ldd       $02,x           ; get the low word of the position
                    pshs      b,a             ; pass it
                    ldd       ,x              ; get the high word of the position
                    pshs      b,a             ; pass it
                    ldd       $09,s           ; get the descriptor path number
                    lbsr      Lseek           ; move to the name
                    leas      $06,s           ; drop the arguments
                    leau      >modulename,y   ; build the name here
                    bra       ReadNameChar    ; go and read the first character

ModuleNameLoop      ldb       $02,s           ; get the character just read
                    stb       ,u+             ; add it to the name
ReadNameChar        ldd       #$0001          ; read one byte
                    pshs      b,a             ; pass the byte count
                    leax      $04,s           ; point at the character
                    pshs      x               ; pass it as the buffer
                    ldd       $07,s           ; get the descriptor path number
                    lbsr      Read            ; read the next character of the name
                    leas      $04,s           ; drop the arguments
                    ldb       $02,s           ; get the character
                    cmpb      #$7F            ; does it have the high bit that ends the name
                    bls       ModuleNameLoop  ; branch if not
                    clra                      ; clear the high byte
                    andb      #$7F            ; strip the high bit
                    stb       ,u+             ; add the last character to the name
                    clra                      ; make a terminating
                    clrb                      ; zero
                    stb       ,u              ; end the name with it
                    leas      $05,s           ; drop the character and the offset and the path number
                    puls      pc,u            ; restore the register variable and return

* get a node from the free list or from new memory and fill in its
* name and next node with the item not selected. takes the name in D
* and the next node on the stack and returns the node in D
NewNode             pshs      u,b,a           ; save the register variable and the name
                    ldd       #$FFB6          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    ldu       <freelist       ; get the first released node
                    beq       AllocateNode    ; branch if there is none
                    ldd       <nodenext,u     ; get the released node after it
                    std       <freelist       ; make that the first released node
                    bra       FillNode        ; go and fill in the node

AllocateNode        ldd       #nodenext+2     ; the size of a node
                    lbsr      AllocateMemory  ; get memory for a new one
                    tfr       d,u             ; point at the new node
FillNode            ldd       ,s              ; get the name
                    pshs      b,a             ; pass it as the source
                    pshs      u               ; take the node address
                    ldd       #nodename       ; and the offset of its name
                    addd      ,s++            ; to pass the destination
                    lbsr      Strcpy          ; copy the name into the node
                    leas      $02,s           ; drop the argument
                    clra                      ; the item starts
                    clrb                      ; as not selected
                    std       ,u              ; clear its selected flag
                    ldd       $06,s           ; get the node that is to follow
                    std       <nodenext,u     ; link it after this one
ReturnNode          tfr       u,d             ; return the node
                    lbra      DropWordExit    ; drop the last word on the stack and return

* test whether a file name contains the descriptor extension in either
* all lower or all upper case. takes the name in D and returns one or
* zero in D
IsDescriptor        pshs      u               ; save the register variable
                    tfr       d,u             ; point at the file name
                    ldd       #$FFBA          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leax      >lowerdd,y      ; point at the lower case descriptor extension
                    pshs      x               ; pass it as the text to find
                    tfr       u,d             ; pass the file name
                    lbsr      FindSubstring   ; look for the extension in the name
                    std       ,s++            ; drop the argument and test the result
                    bne       DescriptorYes   ; branch if it is there
                    leax      >upperdd,y      ; point at the upper case descriptor extension
                    pshs      x               ; pass it as the text to find
                    tfr       u,d             ; pass the file name
                    lbsr      FindSubstring   ; look for the extension in the name
                    std       ,s++            ; drop the argument and test the result
                    beq       ReturnFalse     ; branch if it is not there
DescriptorYes       ldd       #$0001          ; the answer is yes
                    bra       ReturnResult    ; go and return it

* test whether a file name contains the subroutine extension in either
* all lower or all upper case. takes the name in D and returns one or
* zero in D
IsSubroutine        pshs      u               ; save the register variable
                    tfr       d,u             ; point at the file name
                    ldd       #$FFBA          ; the stack this routine needs
                    lbsr      CheckStack      ; make sure there is room
                    leax      >lowerio,y      ; point at the lower case subroutine extension
                    pshs      x               ; pass it as the text to find
                    tfr       u,d             ; pass the file name
                    bsr       FindSubstring   ; look for the extension in the name
                    std       ,s++            ; drop the argument and test the result
                    bne       SubroutineYes   ; branch if it is there
                    leax      >upperio,y      ; point at the upper case subroutine extension
                    pshs      x               ; pass it as the text to find
                    tfr       u,d             ; pass the file name
                    bsr       FindSubstring   ; look for the extension in the name
                    std       ,s++            ; drop the argument and test the result
                    beq       ReturnFalse     ; branch if it is not there
SubroutineYes       ldd       #$0001          ; the answer is yes
                    bra       ReturnResult    ; go and return it

ReturnFalse         clra                      ; the answer
                    clrb                      ; is no
ReturnResult        puls      pc,u            ; restore the register variable and return

* get more memory for the program with Sbrk. D holds the number of
* bytes wanted and the address of the cleared memory comes back in D.
* if there is no more memory it reports that and ends the program
AllocateMemory      pshs      u,b,a           ; save the byte count and the register variable
                    ldd       #$FFB6          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the address
                    ldd       $02,s           ; get the number of bytes wanted
                    lbsr      Sbrk            ; ask for that much more memory
                    std       ,s              ; keep the address it returned
                    cmpd      #-1             ; did the request fail
                    bne       GotMemory       ; branch if not
                    ldd       #$000D          ; length of the out of memory message
                    pshs      b,a             ; pass the length
                    leax      >OutOfMemoryMsg,pcr ; point at the out of memory message
                    tfr       x,d             ; pass its address as the first argument
                    lbsr      FatalError      ; report it and leave the program
                    leas      $02,s           ; drop the length
GotMemory           ldd       ,s              ; return the address of the new memory
DropFourReturn      leas      $04,s           ; drop the address and the byte count
                    puls      pc,u            ; restore the register variable and return

* look for one string inside another. D points at the string to search
* and the second argument at the text to find. D returns the position
* counted from one or zero if the text is not there
FindSubstring       pshs      u               ; save the register variable
                    tfr       d,u             ; keep the address of the string to search
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the position
                    ldd       #$0001          ; positions count from one
                    std       ,s              ; start at the first character
                    addd      #-1             ; turn the position into an offset
                    leau      d,u             ; point at the character at that position
                    bra       CheckStringEnd  ; check for an empty string first

FindSubstrLoop      ldd       $06,s           ; get the text to find
                    pshs      b,a             ; pass it as the prefix
                    tfr       u,d             ; compare from the current character
                    leau      1,u             ; move on to the next character for later
                    bsr       MatchPrefix     ; see if the text starts here
                    std       ,s++            ; drop the prefix and test the answer
                    beq       TryNextPosition ; branch if the text is not here
                    ldd       ,s              ; return the position where it was found
                    bra       DropWordExit    ; clean up and return

TryNextPosition     ldd       ,s              ; get the current position
                    addd      #$0001          ; count one more character
                    std       ,s              ; save the new position
CheckStringEnd      ldb       ,u              ; get the next character of the string
                    bne       FindSubstrLoop  ; keep looking until the string ends
                    bra       ReturnZero      ; return zero as the text is not there

* see if a string starts with a given prefix. D points at the string
* and the second argument at the prefix. D returns one if it does and
* zero if not. an empty prefix always matches
MatchPrefix         pshs      u,b,a           ; save the string pointer and the register variable
                    ldd       #$FFBC          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       $06,s           ; point at the prefix
                    bra       CheckPrefixEnd  ; check for an empty prefix first

MatchCharLoop       ldx       ,s              ; get the string pointer
                    leax      $01,x           ; move it past this character
                    stx       ,s              ; save it for the next pass
                    ldb       -$01,x          ; get the character just passed
                    sex                       ; widen it to a word
                    pshs      b,a             ; keep it for the comparison
                    ldb       ,u+             ; get the next character of the prefix
                    sex                       ; widen it to a word
                    cmpd      ,s++            ; compare the two characters
                    beq       CheckPrefixEnd  ; carry on while they match
ReturnZero          clra                      ; return zero
                    clrb                      ; for no match
                    bra       DropWordExit    ; clean up and return

CheckPrefixEnd      ldb       ,u              ; is there more of the prefix
                    bne       MatchCharLoop   ; branch if so
                    ldd       #$0001          ; return one as the whole prefix matched
DropWordExit        leas      $02,s           ; drop the word kept on the stack
                    puls      pc,u            ; restore the register variable and return

OpenModDirMsg       fcc       "Can't open module directory" ; module directory open error
                    fcb       $00             ; end of the message
SeekModDirMsg       fcc       "Error seeking past . and .." ; module directory seek error
                    fcb       $00             ; end of the message
OpenDescripMsg      fcc       "Can't open the descriptor file" ; descriptor open error
                    fcb       $00             ; end of the message
OutOfMemoryMsg      fcc       "Out of memory" ; memory request error
                    fcb       $00             ; end of the message

* show the program title with the version and copyright and licence
* lines on rows 1 to 6. takes nothing and returns nothing. the caller
* clears the screen first
ShowTitleScreen     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0001          ; row 1
                    pshs      b,a             ; pass the row
                    ldd       #$0006          ; column 6
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0013          ; length of the version line
                    pshs      b,a             ; pass the length
                    leax      >versiontext,y  ; point at the version line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the version line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0007          ; column 7
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0011          ; length of the copyright line
                    pshs      b,a             ; pass the length
                    leax      >copyrighttext,y ; point at the copyright line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the copyright line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0017          ; length of the Microware line
                    pshs      b,a             ; pass the length
                    leax      >microwaretext,y ; point at the Microware line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the Microware line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4 and also column 4
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0018          ; length of the licence line
                    pshs      b,a             ; pass the length
                    leax      >licencetext,y  ; point at the licence line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the licence line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0005          ; row 5
                    pshs      b,a             ; pass the row
                    ldd       #$0009          ; column 9
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$000E          ; length of the Tandy line
                    pshs      b,a             ; pass the length
                    leax      >tandytext,y    ; point at the Tandy line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the Tandy line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0006          ; row 6 and also column 6
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0013          ; length of the rights line
                    pshs      b,a             ; pass the length
                    leax      >rightstext,y   ; point at the rights line
                    lbra      WriteToScreen   ; show it and return

* show the program title at the top of the screen. takes nothing and
* returns nothing
ShowConfigTitle     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    clra                      ; row 0 at the top of the screen
                    clrb                      ; clear the low byte too
                    pshs      b,a             ; pass the row
                    ldd       #$000D          ; column 13
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0006          ; length of the program title
                    pshs      b,a             ; pass the length
                    leax      >configtext,y   ; point at the program title
                    lbra      WriteToScreen   ; show it and return

* show the please wait text on row 3. takes nothing and returns
* nothing
ShowPleaseWait      pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0008          ; column 8
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0010          ; length of the please wait text
                    pshs      b,a             ; pass the length
                    leax      >waittext,y     ; point at the please wait text
                    lbra      WriteToScreen   ; show it and return

* show the title and the key legends and the column heading over a
* rule. commandmode and subrmode pick the heading for commands or
* subroutine modules or devices. returns nothing
ShowMenuHeader      pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    bsr       ShowConfigTitle ; show the program title
                    ldd       #$0001          ; row 1
                    pshs      b,a             ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001A          ; length of the arrow key legend
                    pshs      b,a             ; pass the length
                    leax      >arrowkeystext,y ; point at the arrow key legend
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the arrow key legend
                    leas      $04,s           ; drop the arguments
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    clra                      ; column 0 at the start of the line
                    clrb                      ; clear the low byte too
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001F          ; length of the letter key legend
                    pshs      b,a             ; pass the length
                    leax      >letterkeystext,y ; point at the letter key legend
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the letter key legend
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0007          ; column 7
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       <commandmode    ; are commands being chosen
                    beq       CheckSubrMode   ; branch if not
                    ldd       #$0013          ; length of the command heading
                    pshs      b,a             ; pass the length
                    leax      >commandheading,y ; point at the command heading
                    bra       WriteHeading    ; go and show it

CheckSubrMode       ldd       <subrmode       ; are subroutine modules being chosen
                    beq       UseDeviceHeading ; branch if not
                    ldd       #$0013          ; length of the subroutine heading
                    pshs      b,a             ; pass the length
                    leax      >subrheading,y  ; point at the subroutine heading
                    bra       WriteHeading    ; go and show it

UseDeviceHeading    ldd       #$0013          ; length of the device heading
                    pshs      b,a             ; pass the length
                    leax      >deviceheading,y ; point at the device heading
WriteHeading        pshs      x               ; pass the address of the heading
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the heading
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4
                    pshs      b,a             ; pass the row
                    clra                      ; column 0 at the start of the line
                    clrb                      ; clear the low byte too
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001F          ; length of the rule under the heading
                    pshs      b,a             ; pass the length
                    leax      >ruletext,y     ; point at the rule under the heading
                    lbra      WriteToScreen   ; show it and return

* say that the descriptor list is being built and ask the user to
* wait. takes nothing and returns nothing
ShowBuildingList    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0018          ; length of the building descriptor list text
                    pshs      b,a             ; pass the length
                    leax      >buildlisttext,y ; point at the building descriptor list text
                    lbra      WriteThenWait   ; show it with the please wait text

* say that the boot list is being built and ask the user to wait.
* takes nothing and returns nothing
ShowBuildingBoot    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0006          ; column 6
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0012          ; length of the building boot list text
                    pshs      b,a             ; pass the length
                    leax      >buildboottext,y ; point at the building boot list text
                    lbra      WriteThenWait   ; show it with the please wait text

* ask for a formatted disk in drive 1 and any key. takes nothing and
* returns nothing. the caller clears the screen first and reads the
* key afterwards
AskFormattedDisk    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0016          ; length of the formatted disk prompt
                    pshs      b,a             ; pass the length
                    leax      >formatteddisktext,y ; point at the formatted disk prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the formatted disk prompt
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0007          ; column 7
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0011          ; length of the drive number 1 text
                    pshs      b,a             ; pass the length
                    leax      >driveonetext,y ; point at the drive number 1 text
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the drive number 1 text
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4 and also column 4
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0018          ; length of the hit any key prompt
                    pshs      b,a             ; pass the length
                    leax      >anykeytext,y   ; point at the hit any key prompt
                    lbra      WriteToScreen   ; show it and return

* say that the new boot is being made. with one drive it shows which
* disk is the destination and which the source. with two it asks the
* user to wait and leaves the cursor on row 7 for later output
ShowGenerating      pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       <singledrive    ; does the user have only one drive
                    beq       ShowNewBootText ; branch if not
                    lbsr      ShowDestNewDisk ; say the destination is the new disk
                    lbsr      ShowSourceConfig ; say the source is the config disk
                    puls      pc,u            ; restore the register variable and return

ShowNewBootText     lbsr      ClearScreen     ; start with a clear screen
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0015          ; length of the generating a new boot text
                    pshs      b,a             ; pass the length
                    leax      >generatingtext,y ; point at the generating a new boot text
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the generating a new boot text
                    leas      $04,s           ; drop the arguments
                    lbsr      ShowPleaseWait  ; ask the user to wait
                    ldd       #$0007          ; row 7
                    pshs      b,a             ; pass the row
                    clra                      ; column 0 at the start of the line
                    clrb                      ; clear the low byte too
                    lbsr      MoveCursor      ; leave the cursor there for later output
                    leas      $02,s           ; drop the row
                    puls      pc,u            ; restore the register variable and return

* clear the screen and show the menu of command sets to add. takes
* nothing and returns nothing. the caller reads the choice
ShowCommandMenu     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ClearScreen     ; start with a clear screen
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0009          ; column 9
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0012          ; length of the question about commands
                    pshs      b,a             ; pass the length
                    leax      >wishaddtext,y  ; point at the question about commands
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the question about commands
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0017          ; length of the no commands choice
                    pshs      b,a             ; pass the length
                    leax      >nocommandstext,y ; point at the no commands choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the no commands choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0013          ; length of the basic command set choice
                    pshs      b,a             ; pass the length
                    leax      >basicsettext,y ; point at the basic command set choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the basic command set choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0005          ; row 5 and also column 5
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0012          ; length of the full command set choice
                    pshs      b,a             ; pass the length
                    leax      >fullsettext,y  ; point at the full command set choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the full command set choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0006          ; row 6
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0016          ; length of the individual selection choice
                    pshs      b,a             ; pass the length
                    leax      >individualtext,y ; point at the individual selection choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the individual selection choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0007          ; row 7
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0010          ; length of the help choice
                    pshs      b,a             ; pass the length
                    leax      >receivehelptext,y ; point at the help choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the help choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0008          ; row 8
                    pshs      b,a             ; pass the row
                    ldd       #$0007          ; column 7
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0015          ; length of the selection prompt
                    pshs      b,a             ; pass the length
                    leax      >selectsettext,y ; point at the selection prompt
                    lbra      WriteToScreen   ; show it and return

* clear the screen and say that the new system disk is being made and
* ask the user to wait. the tail at WriteThenWait takes the text
* address in X with its length already pushed
ShowCreatingDisk    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ClearScreen     ; start with a clear screen
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0018          ; length of the creating new disk text
                    pshs      b,a             ; pass the length
                    leax      >creatingtext,y ; point at the creating new disk text
WriteThenWait       pshs      x               ; pass the address of the text
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the text
                    leas      $04,s           ; drop the arguments
                    lbsr      ShowPleaseWait  ; ask the user to wait
                    puls      pc,u            ; restore the register variable and return

* ask for the system disk in drive 0 and wait for a key. with one
* drive it then shows which disk is the destination and which the
* source. returns nothing
AskSystemDisk       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ClearScreen     ; start with a clear screen
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0016          ; length of the system disk prompt
                    pshs      b,a             ; pass the length
                    leax      >systemdisktext,y ; point at the system disk prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the system disk prompt
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0008          ; column 8
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0011          ; length of the drive number 0 text
                    pshs      b,a             ; pass the length
                    leax      >drivezerotext,y ; point at the drive number 0 text
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the drive number 0 text
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4 and also column 4
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0018          ; length of the hit any key prompt
                    pshs      b,a             ; pass the length
                    leax      >anykeytext,y   ; point at the hit any key prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the hit any key prompt
                    leas      $04,s           ; drop the arguments
                    ldd       #$0001          ; read one key
                    pshs      b,a             ; pass the count
                    leax      >charbuffer,y   ; point at the character buffer
                    pshs      x               ; pass its address
                    clra                      ; standard input path
                    clrb                      ; clear the low byte too
                    lbsr      Read            ; wait for the user to press a key
                    leas      $04,s           ; drop the arguments
                    ldd       <singledrive    ; does the user have only one drive
                    beq       AskSystemDiskDone ; branch if not
                    lbsr      ShowDestNewDisk ; say the destination is the new disk
                    lbsr      ShowSourceSystem ; say the source is the system disk
AskSystemDiskDone   puls      pc,u            ; restore the register variable and return

* clear the screen and show the choice of 60 or 50 hertz clock module.
* takes nothing and returns nothing. the caller reads the choice
ShowClockMenu       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      ClearScreen     ; start with a clear screen
                    lbsr      ShowConfigTitle ; show the program title
                    ldd       #$0002          ; row 2 and also column 2
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001C          ; length of the clock module question
                    pshs      b,a             ; pass the length
                    leax      >whatclocktext,y ; point at the clock module question
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the clock module question
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; row 3 and also column 3
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001A          ; length of the 60 hertz choice
                    pshs      b,a             ; pass the length
                    leax      >sixtyhztext,y  ; point at the 60 hertz choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the 60 hertz choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0004          ; row 4
                    pshs      b,a             ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001A          ; length of the 50 hertz choice
                    pshs      b,a             ; pass the length
                    leax      >fiftyhztext,y  ; point at the 50 hertz choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the 50 hertz choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$0005          ; row 5 for the selection prompt
                    lbra      ShowOneOrTwo    ; finish with the selection prompt

* ask how many drives the user has below the title screen on rows 8 to
* 11. takes nothing and returns nothing. the tail at ShowOneOrTwo
* takes the row of the selection prompt in D
ShowDriveMenu       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack space needed here
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       #$0008          ; row 8
                    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$001C          ; length of the question about drives
                    pshs      b,a             ; pass the length
                    leax      >howmanytext,y  ; point at the question about drives
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the question about drives
                    leas      $04,s           ; drop the arguments
                    ldd       #$0009          ; row 9
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0012          ; length of the one drive choice
                    pshs      b,a             ; pass the length
                    leax      >onedrivetext,y ; point at the one drive choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the one drive choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$000A          ; row 10
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0016          ; length of the two or more drives choice
                    pshs      b,a             ; pass the length
                    leax      >twodrivestext,y ; point at the two or more drives choice
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; show the two or more drives choice
                    leas      $04,s           ; drop the arguments
                    ldd       #$000B          ; row 11
ShowOneOrTwo        pshs      b,a             ; pass the row given by the caller
                    ldd       #$0008          ; column 8
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the row
                    ldd       #$0010          ; length of the selection prompt
                    pshs      b,a             ; pass the length
                    leax      >selectdrivetext,y ; point at the selection prompt
                    lbra      WriteToScreen   ; show it and return

* clear the screen, show the title and ask for the new disk in /DD,
* then wait for a key. takes nothing and returns nothing useful
AskNewDisk          pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    lbsr      ClearScreen     ; start with an empty screen
                    lbsr      ShowConfigTitle ; print the program title
                    ldd       #$0002          ; screen row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0019          ; length of the prompt
                    pshs      b,a             ; pass the length
                    leax      >newdisktext,y  ; ask for the new disk in /DD
                    bra       WriteThenKey    ; print it and wait for a key

* clear the screen, show the title and ask for the config disk in /DD,
* then wait for a key. WriteThenKey is its tail, shared with
* AskNewDisk, entered with the prompt address in X and its length on
* the stack
AskConfigDisk       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    lbsr      ClearScreen     ; start with an empty screen
                    lbsr      ShowConfigTitle ; print the program title
                    ldd       #$0002          ; screen row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0019          ; length sent which leaves off the final word
                    pshs      b,a             ; pass the length
                    leax      >configdisktext,y ; ask for the config disk in /DD
WriteThenKey        pshs      x               ; pass the prompt address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; print the prompt
                    leas      $04,s           ; drop the arguments
                    ldd       #$0003          ; screen row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0018          ; length of the key prompt
                    pshs      b,a             ; pass the length
                    leax      >anykeytext,y   ; the hit any key prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; print it
                    leas      $04,s           ; drop the arguments
                    ldd       #$0001          ; read one key
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; place for the key
                    pshs      x               ; pass its address
                    clra                      ; standard input
                    clrb                      ; is path 0
                    lbsr      Read            ; wait for the key
                    lbra      DropArgsReturn  ; drop the arguments and return

* clear the screen, show the title and the line that says the
* destination is the new disk. takes nothing
ShowDestNewDisk     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    lbsr      ClearScreen     ; start with an empty screen
                    lbsr      ShowConfigTitle ; print the program title
                    ldd       #$0002          ; screen row 2
                    pshs      b,a             ; pass the row
                    ldd       #$0005          ; column 5
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0016          ; length of the text
                    pshs      b,a             ; pass the length
                    leax      >destinationtext,y ; the destination is the new disk
                    lbra      WriteToScreen   ; print it and return

* show the line that says the source is the config disk on row 3 and
* park the cursor on row 5. takes nothing
ShowSourceConfig    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #$0003          ; screen row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0006          ; column 6
                    bsr       MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0014          ; length of the text
                    pshs      b,a             ; pass the length
                    leax      >sourceconfigtext,y ; the source is the config disk
                    bra       WriteSourceLine ; print it and park the cursor

* show the line that says the source is the system disk on row 3 and
* park the cursor on row 5. takes nothing. WriteSourceLine is the tail
* shared with ShowSourceConfig
ShowSourceSystem    pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #$0003          ; screen row 3
                    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    bsr       MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0018          ; length of the text
                    pshs      b,a             ; pass the length
                    leax      >sourcesystemtext,y ; the source is the system disk
WriteSourceLine     pshs      x               ; pass the text address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; print the source line
                    leas      $04,s           ; drop the arguments
                    ldd       #$0005          ; park the cursor on row 5
                    pshs      b,a             ; pass the row
                    clra                      ; at the left edge
                    clrb                      ; which is column 0
                    bsr       MoveCursor      ; move the cursor there
                    bra       DropWordDone    ; drop the row and return

* move the cursor by sending code 2, the column and the row, each with
* $20 added. column in D and row on the stack. leftcolumn is added to
* the column to centre the display
MoveCursor          pshs      u,b,a           ; save the register variable and the column
                    ldd       #$FFB6          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #$0002          ; code that moves the cursor
                    stb       <charbuffer     ; goes first in the sequence
                    ldd       ,s              ; get the column back
                    addd      #$0020          ; add the offset the terminal expects
                    addd      <leftcolumn     ; add the margin that centres the display
                    stb       <charbuffer+1   ; column byte of the sequence
                    ldd       $06,s           ; get the row argument
                    addd      #$0020          ; add the offset the terminal expects
                    stb       <charbuffer+2   ; row byte of the sequence
                    ldd       #$0003          ; the sequence is three bytes long
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the sequence
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; send it to the screen
                    leas      $04,s           ; drop the arguments
DropWordDone        leas      $02,s           ; drop the word on the stack
                    puls      pc,u            ; restore the register variable and return

* print an X or a space in column 24 of the row in cursorrow. selected
* flag in D
ShowSelectMark      pshs      u               ; save the register variable
                    tfr       d,u             ; keep the selected flag
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       <cursorrow      ; row of the item being marked
                    pshs      b,a             ; pass the row
                    ldd       #$0018          ; column 24 under the SEL heading
                    bsr       MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    stu       -$02,s          ; set the flags from the selected flag
                    beq       DrawUnselected  ; branch if the item is not selected
                    ldd       #'X             ; mark a selected item with an X
                    lbra      WriteOneChar    ; print it and return

DrawUnselected      ldd       #C$SPAC         ; blank out the mark
                    bra       WriteOneChar    ; print it and return

* turn the cursor on or off by sending code 5 and then $21 or $20.
* zero in D turns it off and anything else turns it on
SetCursorVisible    pshs      u               ; save the register variable
                    tfr       d,u             ; keep the on or off flag
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #$0005          ; code that controls the cursor
                    stb       <charbuffer     ; goes first in the sequence
                    stu       -$02,s          ; set the flags from the on or off flag
                    bne       CursorOnCode    ; branch if the cursor is to be shown
                    ldd       #$0020          ; code for cursor off
                    bra       SendCursorCode  ; go and send it

CursorOnCode        ldd       #$0021          ; code for cursor on
SendCursorCode      stb       <charbuffer+1   ; second byte of the sequence
                    ldd       #$0002          ; the sequence is two bytes long
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the sequence
                    lbra      WriteToScreen   ; send it and return

* clear the whole screen with a form feed. takes nothing
ClearScreen         pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #C$FORM         ; form feed clears the screen
                    bra       WriteOneChar    ; send it and return

* erase the screen from row 5 to the bottom. takes nothing.
* WriteOneChar is its tail and prints the character in B for other
* routines too
ClearItemArea       pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #$0005          ; the items start on row 5
                    pshs      b,a             ; pass the row
                    clra                      ; at the left edge
                    clrb                      ; which is column 0
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$000B          ; code that erases to the end of the screen
WriteOneChar        stb       <charbuffer     ; hold the character to send
                    ldd       #$0001          ; one byte which is also the output path number
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the character
                    pshs      x               ; pass its address
                    lbra      WriteToPath     ; send it and return

* erase rows 0 to 3, where the header, messages and help text go.
* takes nothing
ClearTopLines       pshs      u               ; save the register variable
                    ldd       #$FFB7          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    leas      -$01,s          ; make room for the control code
                    ldd       #$0004          ; code that erases to the end of the line
                    stb       ,s              ; hold it for the writes
                    ldu       #$0000          ; start at row 0
                    bra       ClearTopCheck   ; go and test the row

ClearTopLoop        pshs      u               ; pass the row
                    clra                      ; at the left edge
                    clrb                      ; which is column 0
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0001          ; one byte which is also the output path number
                    pshs      b,a             ; pass the length
                    leax      $02,s           ; point at the erase code
                    pshs      x               ; pass its address
                    lbsr      Write           ; erase the row
                    leas      $04,s           ; drop the arguments
                    leau      1,u             ; on to the next row
ClearTopCheck       cmpu      #$0003          ; was that the last of the four rows
                    ble       ClearTopLoop    ; branch if not
                    leas      $01,s           ; drop the control code
                    puls      pc,u            ; restore the register variable and return

* send the bell character to standard error. takes nothing
SoundBell           pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       #C$BELL         ; bell character
                    stb       <charbuffer     ; hold it for the write
                    ldd       #$0001          ; one byte
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; point at the bell character
                    pshs      x               ; pass its address
                    ldd       #$0002          ; standard error path
                    bra       WriteToPath     ; send it and return

* draw the arrow at column 3 of a row. row in D
DrawArrow           pshs      u               ; save the register variable
                    tfr       d,u             ; keep the row
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    pshs      u               ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0002          ; length of the arrow
                    pshs      b,a             ; pass the length
                    leax      >arrowtext,y    ; the arrow that marks the current item
                    bra       WriteToScreen   ; print it and return

* cover the arrow at column 3 of a row with spaces. row in D.
* WriteToScreen and WriteToPath are its tails and end many other
* routines. they take the text address in X or on the stack and the
* length on the stack
EraseArrow          pshs      u               ; save the register variable
                    tfr       d,u             ; keep the row
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    pshs      u               ; pass the row
                    ldd       #$0003          ; column 3
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0002          ; length of the arrow
                    pshs      b,a             ; pass the length
                    leax      >blanktext,y    ; two spaces to cover the arrow
WriteToScreen       pshs      x               ; pass the text address
                    ldd       #$0001          ; standard output path
WriteToPath         lbsr      Write           ; write the text to that path
                    lbra      DropArgsReturn  ; drop the arguments and return

* show help in the top rows of the screen. file name in D and item
* number on the stack. when commands are being chosen it prints the 65
* byte text of the numbered 100 byte record. otherwise it pages
* through the file three rows at a time. it puts the menu header back
* before it returns
ShowHelpText        pshs      u,b,a           ; save the register variable and the file name
                    ldd       #$FF67          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    leas      <-$4D,s         ; make room for the help text line and counters
                    ldd       #READ.          ; open the file for reading
                    pshs      b,a             ; pass the mode
                    ldd       <$4F,s          ; get the help file name
                    lbsr      Open            ; open the help file
                    leas      $02,s           ; drop the argument
                    std       <$49,s          ; keep the path number
                    cmpd      #$FFFF          ; did the open fail
                    bne       HelpFileOpen    ; branch if not
                    ldd       #$0014          ; length of the message
                    pshs      b,a             ; pass the length
                    leax      >HelpOpenMsg,pcr ; message that the help file did not open
                    tfr       x,d             ; pass it in D
                    lbsr      ReportError     ; show the error and wait for a key
                    leas      $02,s           ; drop the argument
                    lbra      HelpRestoreMenu ; put the menu header back and return

HelpFileOpen        lbsr      ClearTopLines   ; make room for the help text
                    clra                      ; start with zero
                    clrb                      ; for both counters
                    std       <$47,s          ; no lines shown yet
                    std       <$45,s          ; column 0
                    pshs      b,a             ; pass row 0
                    lbsr      MoveCursor      ; move the cursor to the top left corner
                    leas      $02,s           ; drop the argument
                    ldd       <commandmode    ; are commands being chosen
                    lbeq      HelpReadChar    ; branch if not to page through a text file
                    ldd       <$53,s          ; get the item number
                    addd      #$FFFF          ; count from zero instead of one
                    pshs      b,a             ; pass it to the multiply
                    ldd       #$0064          ; each command record is 100 bytes long
                    lbsr      IntMultiply     ; work out where the record starts
                    std       <$41,s          ; keep the record offset
                    clra                      ; seek from the start
                    clrb                      ; of the file
                    pshs      b,a             ; pass the seek mode
                    ldd       <$43,s          ; get the record offset
                    lbsr      IntToLong       ; make it a long number
                    ldd       $02,x           ; get its low word
                    pshs      b,a             ; pass the low word
                    ldd       ,x              ; get its high word
                    pshs      b,a             ; pass the high word
                    ldd       <$4F,s          ; get the path number
                    lbsr      Lseek           ; move to the command record
                    leas      $06,s           ; drop the arguments
                    ldd       #$0001          ; seek from the current position
                    pshs      b,a             ; pass the seek mode
                    ldd       #$0023          ; the help text is 35 bytes into the record
                    pshs      b,a             ; pass the low word
                    clra                      ; high word of the distance
                    clrb                      ; is zero
                    pshs      b,a             ; pass the high word
                    ldd       <$4F,s          ; get the path number
                    lbsr      Lseek           ; skip to the help text
                    leas      $06,s           ; drop the arguments
                    ldd       #$0041          ; the help text is at most 65 bytes
                    pshs      b,a             ; pass the length
                    leax      $02,s           ; point at the text line
                    pshs      x               ; pass its address
                    ldd       <$4D,s          ; get the path number
                    lbsr      Readln          ; read the help text
                    leas      $04,s           ; drop the arguments
                    leax      ,s              ; point at the text line
                    tfr       x,d             ; pass it in D
                    lbsr      Strlen          ; measure the help text
                    pshs      b,a             ; pass its length
                    leax      $02,s           ; point at the text line
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Writeln         ; print the help text
                    leas      $04,s           ; drop the arguments
                    bra       HelpWaitQuit    ; wait for a key and finish

HelpResumeLoop      leas      <-$4F,x         ; restore the stack level
HelpCharLoop        ldb       <$4C,s          ; get the character just read
                    bne       HelpCharPresent ; branch unless it is a zero end mark
HelpWaitQuit        lbsr      WaitAnyKey      ; let the user read the text
                    lbra      HelpQuit        ; close the file and return

HelpCharPresent     ldb       <$4C,s          ; get the character again
                    cmpb      #C$CR           ; is it the end of a line
                    bne       HelpCountColumn ; branch if not
                    ldd       <$47,s          ; get the line count
                    addd      #$0001          ; one more line shown
                    std       <$47,s          ; keep the line count
                    cmpd      #$0002          ; are the three rows full
                    ble       HelpNextRow     ; branch if not
                    ldd       #$0001          ; read one byte
                    pshs      b,a             ; pass the length
                    leax      <$4E,s          ; place for the character
                    pshs      x               ; pass its address
                    ldd       <$4D,s          ; get the path number
                    lbsr      Read            ; see whether more text follows
                    leas      $04,s           ; drop the arguments
                    std       <$41,s          ; keep the result
                    lble      HelpNoMoreText  ; branch if there is no more
                    lbsr      AskMoreContinue ; ask whether to show more
                    std       <$41,s          ; keep the answer
                    cmpd      #$0002          ; did the user choose to continue
                    lbeq      HelpQuit        ; branch if so to leave the help
                    clra                      ; start a new page
                    clrb                      ; with zero counts
                    std       <$47,s          ; no lines shown yet
                    pshs      b,a             ; pass row 0
                    std       <$47,s          ; back to column 0
                    lbsr      MoveCursor      ; move the cursor to the top left corner
                    leas      $02,s           ; drop the argument
                    lbra      HelpHeldChar    ; go on with the character already read

HelpNextRow         pshs      b,a             ; pass the line count as the row
                    clra                      ; at the left edge
                    clrb                      ; which is column 0
                    std       <$47,s          ; back to column 0
                    lbsr      MoveCursor      ; move the cursor to the next row
                    leas      $02,s           ; drop the argument
                    lbra      HelpReadChar    ; read the next character

HelpCountColumn     ldd       <$45,s          ; get the column count
                    addd      #$0001          ; one more character on this row
                    std       <$45,s          ; keep the column count
                    subd      #$0001          ; get the column before this character
                    cmpd      #$0020          ; is it past the edge of the screen
                    lble      HelpWriteChar   ; branch if there is room on this row
                    ldd       <$47,s          ; get the line count
                    addd      #$0001          ; wrap onto another line
                    std       <$47,s          ; keep the line count
                    cmpd      #$0002          ; are the three rows full
                    ble       HelpWrapRow     ; branch if not
                    ldb       <$4C,s          ; get the character that did not fit
                    stb       <$4B,s          ; hold it over the page break
                    ldd       #$0001          ; read one byte
                    pshs      b,a             ; pass the length
                    leax      <$4E,s          ; place for the next character
                    pshs      x               ; pass its address
                    ldd       <$4D,s          ; get the path number
                    lbsr      Read            ; see whether more text follows
                    leas      $04,s           ; drop the arguments
                    std       <$41,s          ; keep the result
                    ble       HelpNoMoreText  ; branch if there is no more
                    lbsr      AskMoreContinue ; ask whether to show more
                    std       <$41,s          ; keep the answer
                    cmpd      #$0002          ; did the user choose to continue
                    bne       HelpNewPage     ; branch if not
HelpQuit            leax      <$4F,s          ; note the stack level
                    lbra      HelpQuitStack   ; close the file and return

HelpNewPage         clra                      ; start a new page
                    clrb                      ; with zero counts
                    std       <$47,s          ; no lines shown yet
                    pshs      b,a             ; pass row 0
                    std       <$47,s          ; back to column 0
                    lbsr      MoveCursor      ; move the cursor to the top left corner
                    leas      $02,s           ; drop the argument
                    ldd       #$0001          ; one byte which is also the output path number
                    pshs      b,a             ; pass the length
                    leax      <$4D,s          ; point at the character held over
                    pshs      x               ; pass its address
                    lbsr      Write           ; print it first on the new page
                    leas      $04,s           ; drop the arguments
HelpHeldChar        leax      <$4F,s          ; note the stack level
                    lbra      HelpResumeLoop  ; go on with the character already read

HelpNoMoreText      leax      <$4F,s          ; note the stack level
                    bra       HelpEndStack    ; wait for a key and finish

HelpWrapRow         pshs      b,a             ; pass the line count as the row
                    clra                      ; at the left edge
                    clrb                      ; which is column 0
                    std       <$47,s          ; back to column 0
                    lbsr      MoveCursor      ; move the cursor to the next row
                    leas      $02,s           ; drop the argument
HelpWriteChar       ldd       #$0001          ; one byte which is also the output path number
                    pshs      b,a             ; pass the length
                    leax      <$4E,s          ; point at the character
                    pshs      x               ; pass its address
                    lbsr      Write           ; print it
                    leas      $04,s           ; drop the arguments
HelpReadChar        ldd       #$0001          ; read one byte
                    pshs      b,a             ; pass the length
                    leax      <$4E,s          ; place for the character
                    pshs      x               ; pass its address
                    ldd       <$4D,s          ; get the path number
                    lbsr      Read            ; read the next character
                    leas      $04,s           ; drop the arguments
                    std       <$41,s          ; keep the result
                    lbgt      HelpCharLoop    ; branch if a character was read
                    ldd       <$41,s          ; get the result again
                    beq       HelpEndWait     ; branch if it was the end of the file
                    ldd       #$0017          ; length of the message
                    pshs      b,a             ; pass the length
                    leax      >HelpReadMsg,pcr ; message that the help file could not be read
                    tfr       x,d             ; pass it in D
                    lbsr      ReportError     ; show the error and wait for a key
                    leas      $02,s           ; drop the argument
                    lbsr      ClearTopLines   ; clear the message away
                    lbsr      ShowMenuHeader  ; put the menu header back
                    bra       HelpEndWait     ; wait for a key and finish

HelpEndStack        leas      <-$4F,x         ; restore the stack level
HelpEndWait         lbsr      WaitAnyKey      ; let the user read the last of the text
                    bra       HelpClose       ; go and close the file

HelpQuitStack       leas      <-$4F,x         ; restore the stack level
HelpClose           ldd       <$49,s          ; get the path number
                    lbsr      Close           ; close the help file
HelpRestoreMenu     lbsr      ClearTopLines   ; clear the help text away
                    lbsr      ShowMenuHeader  ; put the menu header back
                    leas      <$4F,s          ; drop the work area and the file name
                    puls      pc,u            ; restore the register variable and return

* show the more or continue prompt and wait for M or C in either case.
* returns 1 in D for more and 2 for continue
AskMoreContinue     pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       <fullhelp       ; does the full screen help text show
                    beq       MorePromptRow3  ; branch if not
                    ldd       #$000F          ; prompt below it on row 15
                    bra       ShowMorePrompt  ; go and print the prompt

MorePromptRow3      ldd       #$0003          ; prompt on row 3 above the menu
ShowMorePrompt      pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0018          ; length of the prompt
                    pshs      b,a             ; pass the length
                    leax      >moretext,y     ; the more or continue prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; print it
                    leas      $04,s           ; drop the arguments
MoreKeyLoop         ldd       #$0001          ; read one key
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; place for the key
                    pshs      x               ; pass its address
                    clra                      ; standard input
                    clrb                      ; is path 0
                    lbsr      Read            ; wait for the key
                    leas      $04,s           ; drop the arguments
                    ldb       <charbuffer     ; get the key
                    sex                       ; extend it to a word
                    tfr       d,x             ; hold it for the comparisons
                    bra       TestMoreKey     ; go and see which key it was

MoreChosen          lbsr      ClearTopLines   ; clear the text for the next page
                    ldd       #$0001          ; answer that more is wanted
                    puls      pc,u            ; restore the register variable and return

ContinueChosen      lbsr      ClearTopLines   ; clear the text away
                    ldd       #$0002          ; answer that the user is done with the help
                    puls      pc,u            ; restore the register variable and return

MoreBadKey          lbsr      SoundBell       ; complain about any other key
                    bra       MoreKeyLoop     ; wait for another key

TestMoreKey         cmpx      #'M             ; is it M for more
                    beq       MoreChosen      ; branch if so
                    cmpx      #'m             ; is it a lowercase m
                    lbeq      MoreChosen      ; branch if so
                    cmpx      #'C             ; is it C for continue
                    beq       ContinueChosen  ; branch if so
                    cmpx      #'c             ; is it a lowercase c
                    lbeq      ContinueChosen  ; branch if so
                    bra       MoreBadKey      ; refuse any other key

                    puls      pc,u            ; never reached

* show the hit any key prompt on row 3, or on row 15 under the full
* screen help, and wait for a key. takes nothing
WaitAnyKey          pshs      u               ; save the register variable
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    ldd       <fullhelp       ; does the full screen help text show
                    beq       AnyKeyRow3      ; branch if not
                    ldd       #$000F          ; prompt below it on row 15
                    bra       ShowAnyKeyPrompt ; go and print the prompt

AnyKeyRow3          ldd       #$0003          ; prompt on row 3 above the menu
ShowAnyKeyPrompt    pshs      b,a             ; pass the row
                    ldd       #$0004          ; column 4
                    lbsr      MoveCursor      ; move the cursor there
                    leas      $02,s           ; drop the argument
                    ldd       #$0018          ; length of the prompt
                    pshs      b,a             ; pass the length
                    leax      >anykeytext,y   ; the hit any key prompt
                    pshs      x               ; pass its address
                    ldd       #$0001          ; standard output path
                    lbsr      Write           ; print it
                    leas      $04,s           ; drop the arguments
                    ldd       #$0001          ; read one key
                    pshs      b,a             ; pass the length
                    leax      >charbuffer,y   ; place for the key
                    pshs      x               ; pass its address
                    clra                      ; standard input
                    clrb                      ; is path 0
                    lbsr      Read            ; wait for the key
DropArgsReturn      leas      $04,s           ; drop the arguments
                    puls      pc,u            ; restore the register variable and return

* ring the bell, show a message on standard error in the cleared top
* rows and wait for a key. message address in D and length on the
* stack
ReportError         pshs      u               ; save the register variable
                    tfr       d,u             ; keep the message address
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    lbsr      SoundBell       ; get the attention of the user
                    lbsr      ClearTopLines   ; make room for the message
                    clra                      ; row 0
                    clrb                      ; and column 0
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor to the top left corner
                    leas      $02,s           ; drop the argument
                    ldd       $04,s           ; get the message length
                    pshs      b,a             ; pass the length
                    pshs      u               ; pass the message address
                    ldd       #$0002          ; standard error path
                    lbsr      Write           ; print the message
                    leas      $04,s           ; drop the arguments
                    lbsr      WaitAnyKey      ; let the user read it
                    puls      pc,u            ; restore the register variable and return

* ring the bell, clear the screen, print the program name and a
* message on standard error, restore the terminal and exit with errno.
* message address in D and length on the stack. does not return
FatalError          pshs      u               ; save the register variable
                    tfr       d,u             ; keep the message address
                    ldd       #$FFB8          ; stack this routine needs
                    lbsr      CheckStack      ; check that there is room
                    lbsr      SoundBell       ; get the attention of the user
                    lbsr      ClearScreen     ; start with an empty screen
                    clra                      ; row 0
                    clrb                      ; and column 0
                    pshs      b,a             ; pass the row
                    lbsr      MoveCursor      ; move the cursor to the top left corner
                    leas      $02,s           ; drop the argument
                    ldd       #$0008          ; length of the program name prefix
                    pshs      b,a             ; pass the length
                    leax      >ConfigPrefixMsg,pcr ; the program name prefix
                    pshs      x               ; pass its address
                    ldd       #$0002          ; standard error path
                    lbsr      Write           ; print the prefix
                    leas      $04,s           ; drop the arguments
                    ldd       $04,s           ; get the message length
                    pshs      b,a             ; pass the length
                    pshs      u               ; pass the message address
                    ldd       #$0002          ; standard error path
                    lbsr      Write           ; print the message
                    leas      $04,s           ; drop the arguments
                    lbsr      RestoreTerminal ; put the terminal options back
                    ldd       >errno,y        ; exit with the last system error
                    lbsr      ExitProgram     ; leave the program
                    puls      pc,u            ; never reached

HelpOpenMsg         fcc       "Can't open help file" ; message when the help file does not open
                    fcb       $00             ; end of the string
HelpReadMsg         fcc       "Error reading help file" ; message when the help file cannot be read
                    fcb       $00             ; end of the string
ConfigPrefixMsg     fcc       "CONFIG: "      ; program name that starts a fatal message
                    fcb       $00             ; end of the string

* creates the file bootlist in the data directory, which ChooseItems
* left as the root of /DD, and writes the name of every wanted module
* in boot order. takes nothing and returns nothing. IOMan comes first
* then the RBF and SCF and PIPEMAN groups then any other file manager
* then the clock and SysGo and Shell, and the module lists are
* released at the end. a failed create ends the program
WriteBootList       pshs      u               ; keep the register variable
                    ldd       #$FFBA          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    lbsr      DeleteBootList  ; remove any boot list left from an earlier run
                    ldd       #UPDAT.         ; create it for reading and writing
                    pshs      b,a             ; pass the mode as the second argument
                    leax      >bootlistname,y ; point at the boot list file name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Creat           ; create the boot list
                    leas      $02,s           ; drop the arguments
                    std       <bootpath       ; keep the path for every line written
                    cmpd      #$FFFF          ; did the create fail
                    bne       BootListOpened  ; branch if not
                    ldd       #$0018          ; length of the message
                    pshs      b,a             ; pass it as the second argument
                    leax      >BootListOpenMsg,pcr ; point at the message
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FatalError      ; report it and leave the program
                    leas      $02,s           ; drop the arguments
BootListOpened      lbsr      WriteIoman      ; IOMan must come first in the boot file
                    bsr       WriteRbfGroup   ; then the disk manager with its drivers and descriptors
                    bsr       WriteScfGroup   ; then the character manager and its group
                    bsr       WritePipeGroup  ; then the pipe manager and its group
                    lbsr      WriteOtherManagers ; then any other file manager in use
                    lbsr      WriteBootTail   ; then the clock and SysGo and Shell
                    ldd       <bootpath       ; get the boot list path
                    lbsr      Close           ; close it
                    bsr       FreeBootLists   ; release the lists of modules
                    puls      pc,u            ; restore the register variable and return

* writes the RBF.mn file manager with its drivers and descriptors if
* any device uses it. takes nothing and returns nothing
WriteRbfGroup       pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >rbfname,y      ; point at the disk manager name
                    bra       WriteGroup      ; write its group

* writes the SCF.mn file manager with its drivers and descriptors if
* any device uses it. takes nothing and returns nothing
WriteScfGroup       pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >scfname,y      ; point at the character manager name
                    bra       WriteGroup      ; write its group

* writes the PIPEMAN.mn file manager with its drivers and descriptors
* if any device uses it. takes nothing and returns nothing. WriteGroup
* is the shared end of all three group routines and takes the name in
* X
WritePipeGroup      pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >pipename,y     ; point at the pipe manager name
WriteGroup          tfr       x,d             ; pass the name as the first argument
                    bsr       WriteNamedManager ; write that manager if any device uses it
                    puls      pc,u            ; restore the register variable and return

* moves the descriptor and driver and file manager nodes to the free
* list. takes nothing and returns nothing. the subroutine module list
* is left alone
FreeBootLists       pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >descriptorlist,y ; point at the head of the descriptor list
                    tfr       x,d             ; pass its address as the first argument
                    lbsr      FreeNodeList    ; release every descriptor node
                    leax      >driverlist,y   ; point at the head of the driver list
                    tfr       x,d             ; pass its address as the first argument
                    lbsr      FreeNodeList    ; release every driver node
                    leax      >managerlist,y  ; point at the head of the file manager list
                    tfr       x,d             ; pass its address as the first argument
                    lbsr      FreeNodeList    ; release every file manager node
                    puls      pc,u            ; restore the register variable and return

* finds the file manager whose name contains the text at D and writes
* its group if it has users. returns nothing
WriteNamedManager   pshs      u,b,a           ; keep the register variable and the wanted name
                    ldd       #$FFB6          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       <managerlist    ; start with the first file manager
                    bra       TestNamedManager ; enter the loop at its test

NamedManagerLoop    ldd       ,s              ; get the wanted manager name
                    pshs      b,a             ; pass it as the text to look for
                    pshs      u               ; stack the node address
                    ldd       #nodename       ; offset of the name in a node
                    addd      ,s++            ; make the address of the node name
                    lbsr      FindSubstring   ; look for the wanted name in it
                    std       ,s++            ; set the flags from the result and drop the argument
                    beq       NextNamedManager ; branch if this is another manager
                    ldd       ,u              ; get the number of selected users
                    beq       NextNamedManager ; branch if nothing needs this manager
                    tfr       u,d             ; pass the node as the argument
                    bsr       WriteManagerGroup ; write the manager and all that belongs to it
                    lbra      DropLocalReturn ; drop the wanted name and return

NextNamedManager    ldu       <nodenext,u     ; step to the next file manager
TestNamedManager    stu       -$02,s          ; is there one
                    bne       NamedManagerLoop ; loop back if so
                    lbra      DropLocalReturn ; drop the wanted name and return

* writes the group of every file manager that still has users, which
* means those not already written by name. takes nothing and returns
* nothing
WriteOtherManagers  pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       <managerlist    ; start with the first file manager
                    bra       TestOtherManager ; enter the loop at its test

OtherManagerLoop    ldd       ,u              ; get the number of users not yet written
                    beq       NextOtherManager ; branch if it is unused or already written
                    tfr       u,d             ; pass the node as the argument
                    bsr       WriteManagerGroup ; write the manager and all that belongs to it
NextOtherManager    ldu       <nodenext,u     ; step to the next file manager
TestOtherManager    stu       -$02,s          ; is there one
                    bne       OtherManagerLoop ; loop back if so
                    puls      pc,u            ; restore the register variable and return

* takes a file manager node in D and writes its name, then each used
* driver of that manager followed by the selected descriptors of the
* driver. a VTIO driver is followed first by the selected subroutine
* modules. the use counts and flags are cleared as the names are
* written. returns nothing
WriteManagerGroup   pshs      u,b,a           ; keep the register variable and the manager node
                    ldd       #$FFB6          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the driver node pointer
                    ldd       $02,s           ; get the manager node
                    addd      #nodename       ; make the address of its name
                    lbsr      WriteBootLine   ; write the manager name
                    clra                      ; a count of zero
                    clrb                      ; in both bytes
                    std       [<$02,s]        ; mark the manager as written
                    ldd       <driverlist     ; start with the first driver
                    lbra      TestGroupDriver ; enter the loop at its test

GroupDriverLoop     ldx       ,s              ; get the driver node
                    ldd       <nodelink,x     ; get the manager this driver belongs to
                    cmpd      $02,s           ; is it the manager being written
                    bne       NextGroupDriver ; branch if not
                    ldd       ,x              ; get the number of selected users of the driver
                    beq       NextGroupDriver ; branch if nothing needs it
                    tfr       x,d             ; copy the driver node address
                    addd      #nodename       ; make the address of its name
                    lbsr      WriteBootLine   ; write the driver name
                    ldd       ,s              ; get the driver node again
                    addd      #nodename       ; make the address of its name
                    lbsr      IsVtioDriver    ; is it the video terminal driver
                    std       -$02,s          ; set the flags from the result
                    beq       ClearDriverCount ; branch if not
                    lbsr      WriteSubroutines ; write the subroutine modules that driver needs
ClearDriverCount    clra                      ; a count of zero
                    clrb                      ; in both bytes
                    std       [,s]            ; mark the driver as written
                    ldu       <descriptorlist ; start with the first descriptor
                    bra       TestGroupDevice ; enter the loop at its test

GroupDeviceLoop     ldd       <nodelink,u     ; get the driver this descriptor belongs to
                    cmpd      ,s              ; is it the driver just written
                    bne       NextGroupDevice ; branch if not
                    ldd       ,u              ; get the selected flag
                    beq       NextGroupDevice ; branch if the user did not choose it
                    pshs      u               ; stack the node address
                    ldd       #nodename       ; offset of the name in a node
                    addd      ,s++            ; make the address of the node name
                    lbsr      WriteBootLine   ; write the descriptor name
                    clra                      ; a flag of zero
                    clrb                      ; in both bytes
                    std       ,u              ; mark the descriptor as written
NextGroupDevice     ldu       <nodenext,u     ; step to the next descriptor
TestGroupDevice     stu       -$02,s          ; is there one
                    bne       GroupDeviceLoop ; loop back if so
NextGroupDriver     ldx       ,s              ; get the driver node
                    ldd       <nodenext,x     ; step to the next driver
TestGroupDriver     std       ,s              ; keep it as the current driver
                    ldd       ,s              ; is there one
                    lbne      GroupDriverLoop ; loop back if so
                    lbra      DropTwoWords    ; drop both node pointers and return

* writes the name IOMan to the boot list. takes nothing and returns
* nothing
WriteIoman          pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >IomanName,pcr  ; point at the name of IOMan
                    bra       WriteLastLine   ; write it and return

* asks for the clock module and writes its name and then SysGo and
* Shell. takes nothing and returns nothing. WriteLastLine is the
* shared end and takes the name in X
WriteBootTail       pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    bsr       ChooseClock     ; ask for the clock and write its name
                    leax      >SysGoName,pcr  ; point at the name of SysGo
                    tfr       x,d             ; pass it as the first argument
                    lbsr      WriteBootLine   ; write it
                    leax      >BootShellName,pcr ; point at the name of the shell
WriteLastLine       tfr       x,d             ; pass the name as the first argument
                    lbsr      WriteBootLine   ; write it to the boot list
                    puls      pc,u            ; restore the register variable and return

* takes a driver name in D and returns D = 1 if it contains VTIO or
* vtio, else 0
IsVtioDriver        pshs      u,b,a           ; keep the register variable and the driver name
                    ldd       #$FFB8          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >UpperVtioText,pcr ; point at the name in capitals
                    pshs      x               ; pass it as the text to look for
                    ldd       $02,s           ; get the driver name
                    lbsr      FindSubstring   ; look for the text in it
                    std       ,s++            ; set the flags from the result and drop the argument
                    bne       IsVtio          ; branch if it is there
                    leax      >LowerVtioText,pcr ; point at the name in lower case
                    pshs      x               ; pass it as the text to look for
                    ldd       $02,s           ; get the driver name
                    lbsr      FindSubstring   ; look for the text in it
                    std       ,s++            ; set the flags from the result and drop the argument
                    beq       NotVtio         ; branch if it is not there either
IsVtio              ldd       #$0001          ; answer yes
                    lbra      DropLocalReturn ; drop the driver name and return

NotVtio             clra                      ; answer no
                    clrb                      ; in both bytes
                    lbra      DropLocalReturn ; drop the driver name and return

* shows the clock menu and waits for a key, 1 or enter for 60 hertz
* and 2 for 50 hertz, then writes the clock module name to the boot
* list. takes nothing and returns nothing
ChooseClock         pshs      u               ; keep the register variable
                    ldd       #$FFB7          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$01,s          ; make room for the key
                    lbsr      ShowClockMenu   ; show the choice of clock modules
ReadClockKeyLoop    ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the count as the third argument
                    leax      $02,s           ; point at the room for the key
                    pshs      x               ; pass it as the second argument
                    clra                      ; standard input
                    clrb                      ; in both bytes
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    ldb       ,s              ; get the key
                    sex                       ; extend it to a word
                    tfr       d,x             ; put it where it can be compared
                    bra       CheckClockKey   ; go and see which key it was

ChoseSixtyHertz     leax      >SixtyHertzClock,pcr ; point at the 60 hertz clock name
                    bra       WriteClockName  ; go and write it

ChoseFiftyHertz     leax      >FiftyHertzClock,pcr ; point at the 50 hertz clock name
WriteClockName      tfr       x,d             ; pass the name as the first argument
                    bsr       WriteBootLine   ; write it to the boot list
                    bra       ClockChosen     ; the choice is made

BadClockKey         lbsr      SoundBell       ; warn that the key means nothing here
                    bra       ReadClockKeyLoop ; loop back for another key

CheckClockKey       cmpx      #C$CR           ; was it the enter key
                    beq       ChoseSixtyHertz ; take the 60 hertz clock if so
                    cmpx      #'1             ; was it a one
                    lbeq      ChoseSixtyHertz ; take the 60 hertz clock if so
                    cmpx      #'2             ; was it a two
                    beq       ChoseFiftyHertz ; take the 50 hertz clock if so
                    bra       BadClockKey     ; refuse any other key

ClockChosen         leas      $01,s           ; drop the key
                    puls      pc,u            ; restore the register variable and return

* takes a zero terminated name in D and writes it as one line of the
* boot list, 29 characters at most. the zero is replaced in place by a
* carriage return, so the caller's string is changed. returns nothing.
* DropLocalReturn is an exit shared with other routines that drops one
* word
WriteBootLine       pshs      u               ; keep the register variable
                    tfr       d,u             ; keep the start of the name
                    ldd       #$FFB6          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the scan pointer
                    stu       ,s              ; start the scan at the first character
                    bra       TestLineEnd     ; enter the loop at its test

FindLineEndLoop     ldd       ,s              ; get the scan pointer
                    addd      #$0001          ; step to the next character
                    std       ,s              ; keep the new position
TestLineEnd         ldb       [,s]            ; is this the zero that ends the name
                    bne       FindLineEndLoop ; loop back if not
                    ldd       #C$CR           ; end the line with a carriage return
                    stb       [,s]            ; store it over the zero in the name itself
                    ldd       #$001D          ; write no more than 29 characters
                    pshs      b,a             ; pass the count as the third argument
                    pshs      u               ; pass the name as the second argument
                    ldd       <bootpath       ; get the boot list path
                    lbsr      Writeln         ; write the line up to its carriage return
                    leas      $04,s           ; drop the arguments
DropLocalReturn     leas      $02,s           ; drop the one word kept on the stack
                    puls      pc,u            ; restore the register variable and return

* takes the address of a list head in D, moves every node of the list
* to the free list and clears the head. returns nothing. DropTwoWords
* is an exit shared with WriteManagerGroup
FreeNodeList        pshs      u,b,a           ; keep the register variable and the address of the list head
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$02,s          ; make room for the next node pointer
                    ldu       [<$02,s]        ; start with the first node of the list
                    bra       TestFreeNode    ; enter the loop at its test

FreeNodeLoop        ldd       <nodenext,u     ; get the node after this one
                    std       ,s              ; keep it while this one is moved
                    ldd       <freelist       ; get the first free node
                    std       <nodenext,u     ; link it behind this node
                    stu       <freelist       ; make this node the first free one
                    ldu       ,s              ; go on with the node that was kept
TestFreeNode        stu       -$02,s          ; is there one
                    bne       FreeNodeLoop    ; loop back if so
                    clra                      ; no node
                    clrb                      ; in both bytes
                    std       [<$02,s]        ; leave the list empty
DropTwoWords        leas      $04,s           ; drop the two words kept on the stack
                    puls      pc,u            ; restore the register variable and return

* deletes the file bootlist. takes nothing, and callers ignore the
* result
DeleteBootList      pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >bootlistname,y ; point at the boot list file name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Unlink          ; delete the file and ignore any error
                    puls      pc,u            ; restore the register variable and return

* writes the name of each selected .io subroutine module to the boot
* list. takes nothing and returns nothing
WriteSubroutines    pshs      u               ; keep the register variable
                    ldd       #$FFBA          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       <subrlist       ; start with the first subroutine module
                    bra       TestSubrModule  ; enter the loop at its test

WriteSubrLoop       ldd       ,u              ; get the selected flag
                    beq       NextSubrModule  ; branch if the user did not choose it
                    pshs      u               ; stack the node address
                    ldd       #nodename       ; offset of the name in a node
                    addd      ,s++            ; make the address of the node name
                    lbsr      WriteBootLine   ; write the subroutine module name
NextSubrModule      ldu       <nodenext,u     ; step to the next subroutine module
TestSubrModule      stu       -$02,s          ; is there one
                    bne       WriteSubrLoop   ; loop back if so
                    puls      pc,u            ; restore the register variable and return

BootListOpenMsg     fcc       "Can't open bootlist file" ; shown when the boot list cannot be created
                    fcb       $00             ; end of the text
IomanName           fcc       "IOMan"         ; the input and output manager
                    fcb       $00             ; end of the text
SysGoName           fcc       "SysGo"         ; the module that starts the system
                    fcb       $00             ; end of the text
BootShellName       fcc       "Shell"         ; the command interpreter
                    fcb       $00             ; end of the text
UpperVtioText       fcc       "VTIO"          ; the video terminal driver in capitals
                    fcb       $00             ; end of the text
LowerVtioText       fcc       "vtio"          ; the video terminal driver in lower case
                    fcb       $00             ; end of the text
SixtyHertzClock     fcc       "Clock.60hz"    ; the clock for American power
                    fcb       $00             ; end of the text
FiftyHertzClock     fcc       "Clock.50hz"    ; the clock for European power
                    fcb       $00             ; end of the text

* runs os9gen through a shell to make the new boot disk and waits for
* it. takes nothing and returns nothing. it works from the module
* directory and ends in /dd. a failed fork or a nonzero exit status
* ends the program
RunOs9gen           pshs      u               ; keep the register variable
                    ldd       #$FFAE          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$04,s          ; make room for the exit status and the process number
                    lbsr      ClearScreen     ; start with an empty screen
                    ldd       <singledrive    ; is there only one drive
                    bne       UseSavedOptions ; branch if so
                    lbsr      AskFormattedDisk ; ask for a formatted disk in the second drive
                    ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the count as the third argument
                    leax      >charbuffer,y   ; point at the character buffer
                    pshs      x               ; pass it as the second argument
                    clra                      ; standard input
                    clrb                      ; in both bytes
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    bra       StartGenerating ; the disk is ready

UseSavedOptions     lbsr      SetSavedOptions ; give os9gen the normal terminal for its disk prompts
StartGenerating     lbsr      ShowGenerating  ; tell the user what is going on
                    leax      >moduledir,y    ; point at the module directory name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Chdir           ; make it the data directory
                    ldd       <singledrive    ; is there only one drive
                    beq       GenerateTwoDrives ; branch if there are two
                    clra                      ; no extra data memory
                    clrb                      ; in both bytes
                    pshs      b,a             ; pass it as the sixth argument
                    ldd       #$0001          ; 6809 object code and program module type
                    pshs      b,a             ; pass the language as the fifth argument
                    pshs      b,a             ; pass the type as the fourth argument
                    leax      >genlineone,y   ; point at the os9gen line for one drive
                    pshs      x               ; pass it as the third argument
                    tfr       x,d             ; and measure it
                    lbsr      Strlen          ; get its length
                    pshs      b,a             ; pass that as the second argument
                    leax      >OneDriveShell,pcr ; point at the name of the shell
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Os9fork         ; start a shell to run os9gen
                    leas      $0A,s           ; drop the arguments
                    std       $02,s           ; keep the process number
                    cmpd      #$FFFF          ; did the fork fail
                    bne       WaitForOs9gen   ; branch if not
                    ldd       #$0019          ; length of the message and its ending zero
                    pshs      b,a             ; pass it as the second argument
                    leax      >OneDriveForkMsg,pcr ; point at the message
                    bra       GenerateForkErr ; go and report it

GenerateTwoDrives   clra                      ; no extra data memory
                    clrb                      ; in both bytes
                    pshs      b,a             ; pass it as the sixth argument
                    ldd       #$0001          ; 6809 object code and program module type
                    pshs      b,a             ; pass the language as the fifth argument
                    pshs      b,a             ; pass the type as the fourth argument
                    leax      >genlinetwo,y   ; point at the os9gen line for two drives
                    pshs      x               ; pass it as the third argument
                    tfr       x,d             ; and measure it
                    lbsr      Strlen          ; get its length
                    pshs      b,a             ; pass that as the second argument
                    leax      >TwoDriveShell,pcr ; point at the name of the shell
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Os9fork         ; start a shell to run os9gen
                    leas      $0A,s           ; drop the arguments
                    std       $02,s           ; keep the process number
                    cmpd      #$FFFF          ; did the fork fail
                    bne       WaitForOs9gen   ; branch if not
                    ldd       #$0019          ; length of the message and its ending zero
                    pshs      b,a             ; pass it as the second argument
                    leax      >TwoDriveForkMsg,pcr ; point at the message
GenerateForkErr     tfr       x,d             ; pass the message as the first argument
                    lbsr      FatalError      ; report it and leave the program
                    leas      $02,s           ; drop the arguments
WaitForOs9gen       leax      ,s              ; point at the room for the exit status
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Wait            ; wait for the shell to finish
                    ldd       ,s              ; did os9gen report an error
                    beq       Os9genWorked    ; branch if not
                    lbsr      RestoreTerminal ; give the terminal back as it was
                    ldd       ,s              ; get the exit status again
                    lbsr      ExitProgram     ; leave the program with it
Os9genWorked        ldd       <singledrive    ; is there only one drive
                    beq       ReturnToDefault ; branch if there are two
                    lbsr      SetRawOptions   ; go back to reading keys without echo
                    lbsr      AskConfigDisk   ; ask for the config disk again
ReturnToDefault     leax      >AfterGenPath,pcr ; point at the default drive name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Chdir           ; make it the data directory
                    leas      $04,s           ; drop the exit status and the process number
                    puls      pc,u            ; restore the register variable and return

OneDriveShell       fcc       "Shell"         ; the program that runs os9gen on one drive
                    fcb       $00             ; end of the text
OneDriveForkMsg     fcc       "Can't execute the OS9Gen" ; shown when the fork fails with one drive
                    fcb       $00             ; end of the text
TwoDriveShell       fcc       "Shell"         ; the program that runs os9gen on two drives
                    fcb       $00             ; end of the text
TwoDriveForkMsg     fcc       "Can't execute the OS9gen" ; shown when the fork fails with two drives
                    fcb       $00             ; end of the text

AfterGenPath        fcc       "/dd"           ; where to go after os9gen has run
                    fcb       $00             ; end of the text

* loads the copy command, shows the command set menu and acts on the
* key, N for none, B for the basic set, F for the full set, I to
* choose one by one and ? for help. takes nothing and returns nothing
AddCommands         pshs      u               ; keep the register variable
                    ldd       #$FFB5          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$03,s          ; make room for the module address and the key
                    ldd       #$0001          ; 6809 object code and program module type
                    pshs      b,a             ; pass the language as the third argument
                    pshs      b,a             ; pass the type as the second argument
                    leax      >CopyModuleName,pcr ; point at the name of the copy command
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Modload         ; load it now so that it survives the disk changes
                    leas      $04,s           ; drop the arguments
                    std       ,s              ; keep its address although nothing tests it
                    leax      >moduledir,y    ; point at the module directory name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Chdir           ; make it the data directory
                    lbsr      ShowCommandMenu ; show the choice of command sets
ReadCommandKeyLoop  ldd       #$0001          ; read one character
                    pshs      b,a             ; pass the count as the third argument
                    leax      $04,s           ; point at the room for the key
                    pshs      x               ; pass it as the second argument
                    clra                      ; standard input
                    clrb                      ; in both bytes
                    lbsr      Read            ; wait for a key
                    leas      $04,s           ; drop the arguments
                    ldb       $02,s           ; get the key
                    sex                       ; extend it to a word
                    tfr       d,x             ; put it where it can be compared
                    bra       CheckCommandKey ; go and see which key it was

ChoseBasicSet       ldd       #$0001          ; ask for the basic commands only
                    bra       CopyTheSet      ; go and copy them

ChoseFullSet        clra                      ; ask for the full command set
                    clrb                      ; in both bytes
CopyTheSet          lbsr      CopyCommandSet  ; copy that set to the new disk
                    bra       AddCommandsDone ; the work is done

ChoseIndividual     lbsr      CopyChosenCommands ; let the user pick the commands and copy them
                    bra       AddCommandsDone ; the work is done

ChoseCommandHelp    lbsr      ShowConfigHelp  ; show the help file a page at a time
                    lbsr      ShowCommandMenu ; show the choice of command sets again
                    bra       ReadCommandKeyLoop ; loop back for another key

BadCommandKey       lbsr      SoundBell       ; warn that the key means nothing here
                    lbra      ReadCommandKeyLoop ; loop back for another key

CheckCommandKey     cmpx      #'N             ; no commands at all
                    beq       AddCommandsDone ; stop here if so
                    cmpx      #'n             ; the same in lower case
                    beq       AddCommandsDone ; stop here if so
                    cmpx      #'B             ; the basic set
                    beq       ChoseBasicSet   ; branch if so
                    cmpx      #'b             ; the same in lower case
                    lbeq      ChoseBasicSet   ; branch if so
                    cmpx      #'F             ; the full set
                    beq       ChoseFullSet    ; branch if so
                    cmpx      #'f             ; the same in lower case
                    lbeq      ChoseFullSet    ; branch if so
                    cmpx      #'I             ; commands picked one by one
                    beq       ChoseIndividual ; branch if so
                    cmpx      #'i             ; the same in lower case
                    lbeq      ChoseIndividual ; branch if so
                    cmpx      #'?             ; a request for help
                    beq       ChoseCommandHelp ; branch if so
                    bra       BadCommandKey   ; refuse any other key

                    ldd       <singledrive    ; never reached as every key branches away above
                    beq       UnusedChangeDir ; would skip the disk change with two drives
                    lbsr      SetRawOptions   ; would go back to reading keys without echo
                    lbsr      AskConfigDisk   ; would ask for the config disk again
UnusedChangeDir     leax      >UnusedDdPath,pcr ; would point at the default drive name
                    tfr       x,d             ; would pass it as the first argument
                    lbsr      Chdir           ; would make it the data directory
AddCommandsDone     leas      $03,s           ; drop the module address and the key
                    puls      pc,u            ; restore the register variable and return

* takes D = 1 for the basic set or 0 for the full set, selects every
* command of that set and copies them to the new disk. the full set
* also copies the definition files and the password and motd files.
* returns nothing
CopyCommandSet      pshs      u,b,a           ; keep the register variable and the basic set flag
                    ldd       #$FFBA          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       ,s              ; get the basic set flag
                    lbsr      ReadCommandList ; read the names of the commands in that set
                    ldu       <commandlist    ; start with the first command
                    bra       TestSelectAll   ; enter the loop at its test

SelectAllLoop       ldd       #$0001          ; a flag that means selected
                    std       ,u              ; select this command
                    ldu       <nodenext,u     ; step to the next command
TestSelectAll       stu       -$02,s          ; is there one
                    bne       SelectAllLoop   ; loop back if so
                    ldd       <singledrive    ; is there only one drive
                    bne       CopySetToDisk   ; branch if so
                    lbsr      AskSystemDisk   ; ask for the system disk that holds the commands
                    lbsr      ShowCreatingDisk ; tell the user what is going on
CopySetToDisk       lbsr      GoToNewDisk     ; make the new disk the data directory
                    lbsr      MakeCmdsAndSys  ; make the command and system directories there
                    lbsr      CopySelectedFiles ; copy the selected commands
                    ldd       ,s              ; is this only the basic set
                    lbne      DropLength      ; leave now if so
                    lbsr      CopyDefsFiles   ; copy the assembler definition files
                    lbsr      CopySysFiles    ; copy the password and message files
                    lbra      DropLength      ; drop the basic set flag and return

* lets the user choose from all commands with the basic ones selected
* beforehand and copies the choice to the new disk. the definition
* files go too if the assembler was chosen. takes nothing and returns
* nothing
CopyChosenCommands  pshs      u               ; keep the register variable
                    ldd       #$FFBC          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       #$0001          ; a flag that means yes
                    std       <commandmode    ; the menu now lists commands and not devices
                    clra                      ; ask for every command and not only the basic set
                    clrb                      ; in both bytes
                    lbsr      ReadCommandList ; read the command names with the basic ones selected
                    lbsr      ChooseItems     ; let the user change the selection
                    ldd       <singledrive    ; is there only one drive
                    bne       CopyChosenToDisk ; branch if so
                    lbsr      AskSystemDisk   ; ask for the system disk that holds the commands
                    lbsr      ShowCreatingDisk ; tell the user what is going on
CopyChosenToDisk    lbsr      GoToNewDisk     ; make the new disk the data directory
                    lbsr      MakeCmdsAndSys  ; make the command and system directories there
                    bsr       IsAsmSelected   ; did the user choose the assembler
                    std       -$02,s          ; set the flags from the result
                    beq       CopyChosenFiles ; branch if not
                    lbsr      CopyDefsFiles   ; copy the definition files the assembler needs
CopyChosenFiles     lbsr      CopySelectedFiles ; copy the selected commands
                    lbsr      CopySysFiles    ; copy the password and message files
                    puls      pc,u            ; restore the register variable and return

* looks for the command asm in the command list, turning names into
* lower case as it goes. returns D = 1 if it is selected and 0 if not.
* D is not set when asm is not in the list
IsAsmSelected       pshs      u               ; keep the register variable
                    ldd       #$FFB8          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       <commandlist    ; start with the first command
                    bra       TestAsmNode     ; enter the loop at its test

FindAsmLoop         pshs      u               ; stack the node address
                    ldd       #nodename       ; offset of the name in a node
                    addd      ,s++            ; make the address of the node name
                    lbsr      LowercaseName   ; turn the name into lower case in place
                    leax      >AsmCommandName,pcr ; point at the name of the assembler
                    pshs      x               ; pass it as the second argument
                    pshs      u               ; stack the node address
                    ldd       #nodename       ; offset of the name in a node
                    addd      ,s++            ; make the address of the node name
                    lbsr      Strcmp          ; compare the two names
                    std       ,s++            ; set the flags from the result and drop the argument
                    bne       NextAsmNode     ; branch if this is another command
                    ldd       ,u              ; get the selected flag
                    beq       AsmNotSelected  ; branch if the user did not choose it
                    ldd       #$0001          ; answer yes
                    puls      pc,u            ; restore the register variable and return

AsmNotSelected      clra                      ; answer no
                    clrb                      ; in both bytes
                    puls      pc,u            ; restore the register variable and return

NextAsmNode         ldu       <nodenext,u     ; step to the next command
TestAsmNode         stu       -$02,s          ; is there one
                    bne       FindAsmLoop     ; loop back if so
                    puls      pc,u            ; return with no answer set as the assembler is not listed

* shows config.hp in pages of 15 lines and asks after each full page
* whether to go on. takes nothing and returns nothing. a missing file
* is reported and the menu heading drawn again
ShowConfigHelp      pshs      u               ; keep the register variable
                    ldd       #$FF96          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      <-$22,s         ; make room for a line of text and the path
                    ldd       #$0001          ; a flag that means yes and also the read mode
                    std       <fullhelp       ; put the key prompts below a full page of help
                    pshs      b,a             ; pass the mode as the second argument
                    leax      >confighelpfile,y ; point at the help file name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Open            ; open the help file
                    leas      $02,s           ; drop the arguments
                    std       <$20,s          ; keep the path
                    cmpd      #$FFFF          ; did the open fail
                    bne       HelpPageLoop    ; branch if not
                    ldd       #$0014          ; length of the message
                    pshs      b,a             ; pass it as the second argument
                    leax      >HelpFileOpenMsg,pcr ; point at the message
                    tfr       x,d             ; pass it as the first argument
                    lbsr      ReportError     ; report it and wait for a key
                    leas      $02,s           ; drop the arguments
                    lbsr      ClearTopLines   ; wipe the message away
                    lbsr      ShowMenuHeader  ; show the menu heading again
                    lbra      ConfigHelpDone  ; leave without closing anything

HelpPageLoop        lbsr      ClearScreen     ; start each page on an empty screen
                    ldu       #$0000          ; begin at the top row
                    bra       TestHelpRow     ; enter the loop at its test

HelpLineLoop        ldd       #$0020          ; read no more than one screen line
                    pshs      b,a             ; pass the count as the third argument
                    leax      $02,s           ; point at the line of text
                    pshs      x               ; pass it as the second argument
                    ldd       <$24,s          ; get the help file path
                    lbsr      Readln          ; read the next line
                    leas      $04,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the number of characters read
                    bne       ShowHelpLine    ; branch unless this is the end of the file
                    leax      <$22,s          ; find the top of the space in use
                    bra       HelpFileEnded   ; go and finish

ShowHelpLine        pshs      u               ; pass the row as the second argument
                    clra                      ; the first column
                    clrb                      ; in both bytes
                    lbsr      MoveCursor      ; move to the start of that row
                    leas      $02,s           ; drop the arguments
                    ldd       #$0020          ; write no more than one screen line
                    pshs      b,a             ; pass the count as the third argument
                    leax      $02,s           ; point at the line of text
                    pshs      x               ; pass it as the second argument
                    ldd       #$0001          ; standard output
                    lbsr      Writeln         ; write the line up to its carriage return
                    leas      $04,s           ; drop the arguments
                    leau      1,u             ; step to the next row
TestHelpRow         cmpu      #$000E          ; is the page of 15 rows full
                    ble       HelpLineLoop    ; loop back if not
                    lbsr      AskMoreContinue ; ask whether to show more or to stop
                    cmpd      #$0002          ; did the user ask to stop
                    bne       HelpPageLoop    ; loop back for another page if not
                    leax      <$22,s          ; find the top of the space in use
                    bra       HelpStopped     ; go and finish

HelpFileEnded       leas      <-$22,x         ; set the stack back to the line of text
                    lbsr      WaitAnyKey      ; let the user read the last page
                    bra       CloseConfigHelp ; go and close the file

HelpStopped         leas      <-$22,x         ; set the stack back to the line of text
CloseConfigHelp     ldd       <$20,s          ; get the help file path
                    lbsr      Close           ; close it
                    clra                      ; a flag that means no
                    clrb                      ; in both bytes
                    std       <fullhelp       ; put the key prompts back near the top
ConfigHelpDone      leas      <$22,s          ; drop the line of text and the path
                    puls      pc,u            ; restore the register variable and return

* makes the directories CMDS and SYS on the new disk, asking for that
* disk first if there is one drive. takes nothing and returns nothing.
* a failure of either ends the program. DropLength is an exit shared
* with CopyCommandSet that drops one word
MakeCmdsAndSys      pshs      u               ; keep the register variable
                    ldd       #$FFBA          ; the stack this routine needs as a negative count
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       <singledrive    ; is there only one drive
                    beq       MakeCmdsDirectory ; branch if there are two
                    lbsr      AskNewDisk      ; ask for the new disk
MakeCmdsDirectory   ldd       #$007F          ; every permission and the single user bit
                    pshs      b,a             ; pass the attributes as the second argument
                    leax      >cmdsdir,y      ; point at the command directory name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Mknod           ; make the directory
                    leas      $02,s           ; drop the arguments
                    tfr       d,u             ; keep the result
                    stu       -$02,s          ; did it fail
                    beq       MakeSysDirectory ; branch if not
                    ldd       #$001B          ; length of the message
                    pshs      b,a             ; pass it as the second argument
                    leax      >CmdsDirMsg,pcr ; point at the message
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FatalError      ; report it and leave the program
                    leas      $02,s           ; drop the arguments
MakeSysDirectory    ldd       #$007F          ; every permission and the single user bit
                    pshs      b,a             ; pass the attributes as the second argument
                    leax      >sysdir,y       ; point at the system directory name
                    tfr       x,d             ; pass it as the first argument
                    lbsr      Mknod           ; make the directory
                    leas      $02,s           ; drop the arguments
                    tfr       d,u             ; keep the result
                    stu       -$02,s          ; did it fail
                    beq       MakeDirsDone    ; branch if not
                    ldd       #$001A          ; length of the message
                    pshs      b,a             ; pass it as the second argument
                    leax      >SysDirMsg,pcr  ; point at the message
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FatalError      ; report it and leave the program
DropLength          leas      $02,s           ; drop the length or the flag kept by the caller
MakeDirsDone        puls      pc,u            ; restore the register variable and return

* make the DEFS directory on the new disk and copy the five definition
* files into it, then go back up a directory. nothing goes in and
* nothing comes out. with one drive it first asks for the new disk. it
* exits through CopyThenGoUp
CopyDefsFiles       pshs      u               ; save the register variable
                    ldd       #$FFBA          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       <singledrive    ; does the user have only one drive
                    beq       MakeDefsDir     ; branch if not
                    lbsr      AskNewDisk      ; ask for the new disk in the drive
MakeDefsDir         ldd       #$007F          ; all permissions for owner and public
                    pshs      b,a             ; pass them as the attributes
                    leax      >defsdir,y      ; point at the name DEFS
                    tfr       x,d             ; pass it as the directory name
                    lbsr      Mknod           ; make the definitions directory
                    leas      $02,s           ; drop the arguments
                    tfr       d,u             ; keep the result
                    stu       -$02,s          ; set the flags from the result
                    beq       DefsDirMade     ; branch if the directory was made
                    ldd       #$001B          ; length of the message
                    pshs      b,a             ; pass it to the error routine
                    leax      >DefsDirMsg,pcr ; point at the cannot create DEFS message
                    tfr       x,d             ; pass it as the message
                    lbsr      FatalError      ; report it and exit
                    leas      $02,s           ; drop the arguments
DefsDirMade         leax      >defsdir,y      ; point at the name DEFS
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; make it the data directory
                    leax      >Os9DefsName,pcr ; point at the destination name OS9Defs
                    pshs      x               ; pass it to the copy
                    leax      >Os9DefsPath,pcr ; point at the source path of OS9Defs
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the system definitions
                    leas      $02,s           ; drop the arguments
                    leax      >RbfDefsName,pcr ; point at the destination name RBFDefs
                    pshs      x               ; pass it to the copy
                    leax      >RbfDefsPath,pcr ; point at the source path of RBFDefs
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the disk file manager definitions
                    leas      $02,s           ; drop the arguments
                    leax      >ScfDefsName,pcr ; point at the destination name SCFDefs
                    pshs      x               ; pass it to the copy
                    leax      >ScfDefsPath,pcr ; point at the source path of SCFDefs
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the character file manager definitions
                    leas      $02,s           ; drop the arguments
                    leax      >SysTypeName,pcr ; point at the destination name SysType
                    pshs      x               ; pass it to the copy
                    leax      >SysTypePath,pcr ; point at the source path of SysType
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the system type definitions
                    leas      $02,s           ; drop the arguments
                    leax      >DefsFileName,pcr ; point at the destination name defsfile
                    pshs      x               ; pass it to the copy
                    leax      >DefsFilePath,pcr ; point at the source path of defsfile
                    lbra      CopyThenGoUp    ; copy it and go back up a directory

* make the root of the new disk the data directory. with one drive
* that is /dd and the terminal options are restored first, otherwise
* it is /d1. nothing goes in and the result of the directory change is
* ignored
GoToNewDisk         pshs      u               ; save the register variable
                    ldd       #$FFBC          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldd       <singledrive    ; does the user have only one drive
                    beq       UseSecondDrive  ; branch if not
                    lbsr      SetSavedOptions ; restore the terminal options for the copy prompts
                    leax      >OneDriveNewDisk,pcr ; the new disk is in /DD
                    lbra      ChangeAndReturn ; make it the data directory and return

UseSecondDrive      leax      >TwoDriveNewDisk,pcr ; the new disk is in the second drive
                    lbra      ChangeAndReturn ; make it the data directory and return

* read the 100 byte records of cmds.hp and build the list of command
* nodes in commandlist, counting them in itemcount. D is nonzero to
* list only the commands of the basic set and zero to list them all.
* commands with the basic flag start out selected. nothing comes out
* and a read error does not return
ReadCommandList     pshs      u,b,a           ; save the register variable and the basic only flag
                    ldd       #$FFB0          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      -$06,s          ; room for the last node and byte count and path
                    ldd       #READ.          ; open for reading
                    pshs      b,a             ; pass it as the access mode
                    leax      >commandhelpfile,y ; point at the name of the command records file
                    tfr       x,d             ; pass it as the path name
                    lbsr      Open            ; open the command records
                    leas      $02,s           ; drop the arguments
                    std       $04,s           ; keep the path number
                    cmpd      #$FFFF          ; did the open fail
                    bne       CommandsOpened  ; branch if not
                    ldd       #$0018          ; length of the message
                    pshs      b,a             ; pass it to the error routine
                    leax      >CommandsOpenMsg,pcr ; point at the cannot open message
                    tfr       x,d             ; pass it as the message
                    lbsr      FatalError      ; report it and exit
                    leas      $02,s           ; drop the arguments
CommandsOpened      clra                      ; no commands
                    clrb                      ; listed yet
                    std       <itemcount      ; clear the number of commands
FirstRecordLoop     ldd       #$0064          ; size of one command record
                    pshs      b,a             ; pass it as the byte count
                    ldd       >recordptr,y    ; address of the record buffer
                    pshs      b,a             ; pass it as the buffer
                    ldd       $08,s           ; path of the command records file
                    lbsr      Read            ; read a record while the list is empty
                    leas      $04,s           ; drop the arguments
                    std       $02,s           ; keep the number of bytes read
                    bgt       GotFirstRecord  ; branch if a record was read
                    ldd       #$001B          ; length of the message
                    pshs      b,a             ; pass it to the error routine
                    leax      >FirstRecordMsg,pcr ; point at the error reading message
                    tfr       x,d             ; pass it as the message
                    lbsr      FatalError      ; report it and exit
                    leas      $02,s           ; drop the arguments
GotFirstRecord      ldd       $06,s           ; are only basic commands wanted
                    beq       AddFirstCommand ; branch if every command is wanted
                    ldx       >recordptr,y    ; point at the command record
                    ldd       $0A,x           ; is it in the basic set
                    beq       SkipFirstRecord ; branch if not
                    clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    tfr       x,d             ; the record starts with the command name
                    lbsr      NewNode         ; make a node for the command
                    leas      $02,s           ; drop the arguments
                    std       <commandlist    ; make it the head of the command list
                    ldd       #$0001          ; basic commands start out selected
                    std       [>commandlist,y] ; mark the new node as selected
                    ldd       <itemcount      ; number of commands so far
                    addd      #$0001          ; count this one
                    std       <itemcount      ; update the number of commands
                    ldx       <commandlist    ; point at the new node
                    std       <nodenumber,x   ; store its position in the list
                    bra       FirstNodeMade   ; go on to the other records

SkipFirstRecord     bra       FirstRecordLoop ; try the next record

AddFirstCommand     clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    ldd       >recordptr,y    ; the record starts with the command name
                    lbsr      NewNode         ; make a node for the command
                    leas      $02,s           ; drop the arguments
                    std       <commandlist    ; make it the head of the command list
                    ldd       <itemcount      ; number of commands so far
                    addd      #$0001          ; count this one
                    std       <itemcount      ; update the number of commands
                    ldx       <commandlist    ; point at the new node
                    std       <nodenumber,x   ; store its position in the list
                    ldx       >recordptr,y    ; point at the command record
                    ldd       $0A,x           ; is it in the basic set
                    beq       FirstNodeMade   ; branch if not
                    ldd       #$0001          ; basic commands start out selected
                    std       [>commandlist,y] ; mark the new node as selected
FirstNodeMade       ldd       <commandlist    ; the first node
                    std       ,s              ; is also the last one so far
                    lbra      ReadNextRecord  ; go and read the next record

AddRecordLoop       ldd       $06,s           ; are only basic commands wanted
                    beq       AddAnyCommand   ; branch if every command is wanted
                    ldx       >recordptr,y    ; point at the command record
                    ldd       $0A,x           ; is it in the basic set
                    lbeq      ReadNextRecord  ; skip the record if not
                    clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    tfr       x,d             ; the record starts with the command name
                    lbsr      NewNode         ; make a node for the command
                    leas      $02,s           ; drop the arguments
                    ldx       ,s              ; point at the last node of the list
                    std       <nodenext,x     ; link the new node after it
                    std       ,s              ; the new node is now the last one
                    ldd       <itemcount      ; number of commands so far
                    addd      #$0001          ; count this one
                    std       <itemcount      ; update the number of commands
                    ldx       ,s              ; point at the new node
                    std       <nodenumber,x   ; store its position in the list
                    ldd       #$0001          ; basic commands start out selected
                    std       ,x              ; mark the new node as selected
                    bra       ReadNextRecord  ; go and read the next record

AddAnyCommand       clra                      ; no node
                    clrb                      ; follows this one
                    pshs      b,a             ; pass that as the next node
                    ldd       >recordptr,y    ; the record starts with the command name
                    lbsr      NewNode         ; make a node for the command
                    leas      $02,s           ; drop the arguments
                    ldx       ,s              ; point at the last node of the list
                    std       <nodenext,x     ; link the new node after it
                    std       ,s              ; the new node is now the last one
                    ldd       <itemcount      ; number of commands so far
                    addd      #$0001          ; count this one
                    std       <itemcount      ; update the number of commands
                    ldx       ,s              ; point at the new node
                    std       <nodenumber,x   ; store its position in the list
                    ldx       >recordptr,y    ; point at the command record
                    ldd       $0A,x           ; is it in the basic set
                    beq       ReadNextRecord  ; branch if not
                    ldd       #$0001          ; basic commands start out selected
                    std       [,s]            ; mark the new node as selected
ReadNextRecord      ldd       #$0064          ; size of one command record
                    pshs      b,a             ; pass it as the byte count
                    ldd       >recordptr,y    ; address of the record buffer
                    pshs      b,a             ; pass it as the buffer
                    ldd       $08,s           ; path of the command records file
                    lbsr      Read            ; read the next record
                    leas      $04,s           ; drop the arguments
                    std       $02,s           ; keep the number of bytes read
                    lbgt      AddRecordLoop   ; loop while there are records
                    ldd       $02,s           ; result of the last read
                    cmpd      #$FFFF          ; was it an error
                    bne       CommandListRead ; branch if it was only the end of the file
                    ldd       #$001B          ; length of the message
                    pshs      b,a             ; pass it to the error routine
                    leax      >NextRecordMsg,pcr ; point at the error reading message
                    tfr       x,d             ; pass it as the message
                    lbsr      FatalError      ; report it and exit
                    leas      $02,s           ; drop the arguments
CommandListRead     leas      $08,s           ; drop the working storage and the flag
                    puls      pc,u            ; restore the register variable and return

* copy the startup file, every selected command into CMDS, and the
* errmsg file into SYS. the data directory must be the root of the new
* disk and it is left there. nothing goes in and nothing comes out
CopySelectedFiles   pshs      u               ; save the register variable
                    ldd       #$FF84          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      <-$36,s         ; room for the source and destination names
                    leax      >StartupName,pcr ; point at the destination name startup
                    pshs      x               ; pass it to the copy
                    leax      >StartupPath,pcr ; point at the source path of startup
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the startup file
                    leas      $02,s           ; drop the arguments
                    leax      >cmdsdir,y      ; point at the name CMDS
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; make it the data directory
                    ldu       <commandlist    ; start at the first command
                    bra       TestCommandNode ; go and check that there is one

CopyCommandLoop     ldd       ,u              ; is this command selected
                    beq       NextCommandNode ; skip it if not
                    pshs      u               ; address of the command node
                    ldd       #nodename       ; the name is inside the node
                    addd      ,s++            ; make the address of the name
                    lbsr      LowercaseName   ; put the name in lower case
                    leax      >CmdsPathPrefix,pcr ; point at the commands directory prefix
                    pshs      x               ; pass it as the text to copy
                    leax      <$1A,s          ; point at the source path buffer
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strcpy          ; start the source path with the directory
                    leas      $02,s           ; drop the arguments
                    pshs      u               ; address of the command node
                    ldd       #nodename       ; the name is inside the node
                    addd      ,s++            ; make the address of the name
                    pshs      b,a             ; pass it as the text to add
                    leax      <$1A,s          ; point at the source path buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; finish the source path with the name
                    leas      $02,s           ; drop the arguments
                    pshs      u               ; address of the command node
                    ldd       #nodename       ; the name is inside the node
                    addd      ,s++            ; make the address of the name
                    pshs      b,a             ; pass it as the text to copy
                    leax      $06,s           ; point at the destination name buffer
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strcpy          ; the copy keeps the name of the command
                    leas      $02,s           ; drop the arguments
                    leax      $04,s           ; point at the destination name
                    pshs      x               ; pass it to the copy
                    leax      <$1A,s          ; point at the source path
                    tfr       x,d             ; pass it as the source
                    lbsr      CopyFile        ; copy the command to the new disk
                    leas      $02,s           ; drop the arguments
NextCommandNode     ldu       <nodenext,u     ; step to the next command
TestCommandNode     stu       -$02,s          ; set the flags from the node address
                    bne       CopyCommandLoop ; loop until the end of the list
                    leax      >parentdir,y    ; point at the parent directory name
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; go back up to the root directory
                    leax      >sysdir,y       ; point at the name SYS
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; make it the data directory
                    leax      >ErrmsgName,pcr ; point at the destination name errmsg
                    pshs      x               ; pass it to the copy
                    leax      >ErrmsgPath,pcr ; point at the source path of errmsg
                    tfr       x,d             ; pass it as the source
                    bsr       CopyFile        ; copy the error message file
                    leas      $02,s           ; drop the arguments
                    leax      >parentdir,y    ; point at the parent directory name
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; go back up to the root directory
                    leas      <$36,s          ; drop the name buffers
                    puls      pc,u            ; restore the register variable and return

* copy the password and motd files into the SYS directory of the new
* disk and go back up a directory. nothing goes in and nothing comes
* out. its two tails are shared with CopyDefsFiles and GoToNewDisk
CopySysFiles        pshs      u               ; save the register variable
                    ldd       #$FFBA          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leax      >sysdir,y       ; point at the name SYS
                    tfr       x,d             ; pass it as the path name
                    lbsr      Chdir           ; make it the data directory
                    leax      >PasswordName,pcr ; point at the destination name password
                    pshs      x               ; pass it to the copy
                    leax      >PasswordPath,pcr ; point at the source path of password
                    tfr       x,d             ; pass it as the source
                    bsr       CopyFile        ; copy the password file
                    leas      $02,s           ; drop the arguments
                    leax      >MotdName,pcr   ; point at the destination name motd
                    pshs      x               ; pass it to the copy
                    leax      >MotdPath,pcr   ; point at the source path of motd
CopyThenGoUp        tfr       x,d             ; pass the path in X as the source
                    bsr       CopyFile        ; copy the last file of the group
                    leas      $02,s           ; drop the arguments
                    leax      >parentdir,y    ; point at the parent directory name
ChangeAndReturn     tfr       x,d             ; pass the path in X as the directory name
                    lbsr      Chdir           ; make it the data directory
                    puls      pc,u            ; restore the register variable and return

* run the copy program on one file and wait for it to finish. D is the
* source path and the second argument is the destination name. with
* one drive the destination name is ignored and the source path is
* given twice with the -s option. nothing comes out. a failed fork is
* fatal but a failed copy is only reported on standard error
CopyFile            pshs      u               ; save the register variable
                    tfr       d,u             ; keep the source path
                    ldd       #$FF72          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    leas      <-$40,s         ; room for the command line and status and process number
                    ldd       <singledrive    ; does the user have only one drive
                    lbeq      CopyTwoDrives   ; branch if not
                    lbsr      AskSystemDisk   ; ask for the system disk in the drive
                    pshs      u               ; pass the source path as the text to copy
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strcpy          ; start the command line with the source path
                    leas      $02,s           ; drop the arguments
                    leax      >OneDriveGap,pcr ; point at the two spaces
                    pshs      x               ; pass them as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; separate the two names
                    leas      $02,s           ; drop the arguments
                    pshs      u               ; pass the source path as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; the destination has the same path on the new disk
                    leas      $02,s           ; drop the arguments
                    leax      >OneDriveOption,pcr ; point at the single drive option
                    pshs      x               ; pass it as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; end the line with the option and carriage return
                    leas      $02,s           ; drop the arguments
                    ldd       #$003C          ; extra data memory for the copy in pages
                    pshs      b,a             ; pass it to the fork
                    ldd       #$0001          ; a program in object code
                    pshs      b,a             ; pass it as the language
                    pshs      b,a             ; and again as the module type
                    leax      $06,s           ; point at the command line
                    pshs      x               ; pass it as the parameter area
                    tfr       x,d             ; measure the same line
                    lbsr      Strlen          ; find its length
                    pshs      b,a             ; pass it as the parameter size
                    leax      >OneDriveCopyName,pcr ; point at the program name copy
                    tfr       x,d             ; pass it as the program to run
                    lbsr      Os9fork         ; start the copy
                    leas      $0A,s           ; drop the arguments
                    std       <$3E,s          ; keep the process number
                    cmpd      #$FFFF          ; did the fork fail
                    lbne      WaitForCopy     ; branch if not
                    ldd       #$000A          ; length that shows only the first two words
                    pshs      b,a             ; pass it to the error routine
                    leax      >OneDriveCopyErrMsg,pcr ; point at the cannot fork message
                    lbra      CopyForkErr     ; report it and exit

CopyTwoDrives       pshs      u               ; pass the source path as the text to copy
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strcpy          ; start the command line with the source path
                    leas      $02,s           ; drop the arguments
                    leax      >TwoDriveGap,pcr ; point at the two spaces
                    pshs      x               ; pass them as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; separate the two names
                    leas      $02,s           ; drop the arguments
                    ldd       <$44,s          ; the destination name
                    pshs      b,a             ; pass it as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; add it to the command line
                    leas      $02,s           ; drop the arguments
                    leax      >TwoDriveLineEnd,pcr ; point at the carriage return
                    pshs      x               ; pass it as the text to add
                    leax      $02,s           ; point at the command line buffer
                    tfr       x,d             ; pass it as the string to extend
                    lbsr      Strcat          ; end the command line
                    leas      $02,s           ; drop the arguments
                    ldd       #$003C          ; extra data memory for the copy in pages
                    pshs      b,a             ; pass it to the fork
                    ldd       #$0001          ; a program in object code
                    pshs      b,a             ; pass it as the language
                    pshs      b,a             ; and again as the module type
                    leax      $06,s           ; point at the command line
                    pshs      x               ; pass it as the parameter area
                    tfr       x,d             ; measure the same line
                    lbsr      Strlen          ; find its length
                    pshs      b,a             ; pass it as the parameter size
                    leax      >TwoDriveCopyName,pcr ; point at the program name copy
                    tfr       x,d             ; pass it as the program to run
                    lbsr      Os9fork         ; start the copy
                    leas      $0A,s           ; drop the arguments
                    std       <$3E,s          ; keep the process number
                    cmpd      #$FFFF          ; did the fork fail
                    bne       WaitForCopy     ; branch if not
                    ldd       #$0013          ; length of the message
                    pshs      b,a             ; pass it to the error routine
                    leax      >TwoDriveCopyErrMsg,pcr ; point at the cannot fork message
CopyForkErr         tfr       x,d             ; pass the text in X as the message
                    lbsr      FatalError      ; report it and exit
                    leas      $02,s           ; drop the arguments
WaitForCopy         leax      <$3C,s          ; point at the exit status word
                    tfr       x,d             ; pass it as the place for the status
                    lbsr      Wait            ; wait for the copy to finish
                    ldd       <$3C,s          ; exit status of the copy
                    beq       CopyFileDone    ; branch if the copy worked
                    lbsr      SoundBell       ; ring the bell
                    ldd       #$0002          ; two bytes and also the standard error path
                    pshs      b,a             ; pass it as the byte count
                    leax      >CopyErrorStart,pcr ; point at the new line text
                    pshs      x               ; pass it as the buffer
                    lbsr      Write           ; start a new line on standard error
                    leas      $04,s           ; drop the arguments
                    ldd       #$0010          ; length of the message
                    pshs      b,a             ; pass it as the byte count
                    leax      >CopyErrorMsg,pcr ; point at the error copying message
                    pshs      x               ; pass it as the buffer
                    ldd       #$0002          ; standard error path
                    lbsr      Write           ; say that the copy failed
                    leas      $04,s           ; drop the arguments
                    tfr       u,d             ; the source path
                    lbsr      Strlen          ; find its length
                    pshs      b,a             ; pass it as the byte count
                    pshs      u               ; pass the source path as the buffer
                    ldd       #$0002          ; standard error path
                    lbsr      Write           ; show which file it was
                    leas      $04,s           ; drop the arguments
                    ldd       #$0002          ; two bytes and also the standard error path
                    pshs      b,a             ; pass it as the byte count
                    leax      >CopyErrorEnd,pcr ; point at the new line text
                    pshs      x               ; pass it as the buffer
                    lbsr      Write           ; end the line and carry on
                    leas      $04,s           ; drop the arguments
CopyFileDone        leas      <$40,s          ; drop the command line and status
                    puls      pc,u            ; restore the register variable and return

* put a zero terminated string in lower case in place. D is the
* address of the string and nothing useful comes out
LowercaseName       pshs      u,b,a           ; save the register variable and the string address
                    ldd       #$FFBA          ; stack this routine needs
                    lbsr      CheckStack      ; make sure there is room for it
                    ldu       ,s              ; start at the first character
                    bra       TestLowercaseEnd ; go and check for an empty string

LowercaseLoop       ldb       ,u              ; get the character
                    sex                       ; extend it to a word
                    lbsr      Tolower         ; make it lower case
                    stb       ,u              ; put it back in place
                    leau      1,u             ; step to the next character
TestLowercaseEnd    ldb       ,u              ; is this the end of the string
                    bne       LowercaseLoop   ; loop until it is
                    leas      $02,s           ; drop the string address
                    puls      pc,u            ; restore the register variable and return

CopyModuleName      fcc       "copy"          ; name of the copy program to load
                    fcb       $00             ; end of the string
UnusedDdPath        fcc       "/dd"           ; directory for the unreachable end of the command menu
                    fcb       $00             ; end of the string
AsmCommandName      fcc       "asm"           ; command that needs the definition files
                    fcb       $00             ; end of the string
HelpFileOpenMsg     fcc       "Can't open help file" ; shown when the help file is missing
                    fcb       $00             ; end of the string
CmdsDirMsg          fcc       "Can't create CMDS directory" ; shown when CMDS cannot be made
                    fcb       $00             ; end of the string
SysDirMsg           fcc       "Can't create SYS directory" ; shown when SYS cannot be made
                    fcb       $00             ; end of the string
DefsDirMsg          fcc       "Can't create DEFS directory" ; shown when DEFS cannot be made
                    fcb       $00             ; end of the string
Os9DefsPath         fcc       "/dd/DEFS/OS9Defs" ; source path of the system definitions
                    fcb       $00             ; end of the string
Os9DefsName         fcc       "OS9Defs"       ; name of the system definitions
                    fcb       $00             ; end of the string
RbfDefsPath         fcc       "/dd/DEFS/RBFDefs" ; source path of the disk file manager definitions
                    fcb       $00             ; end of the string
RbfDefsName         fcc       "RBFDefs"       ; name of the disk file manager definitions
                    fcb       $00             ; end of the string
ScfDefsPath         fcc       "/dd/DEFS/SCFDefs" ; source path of the character file manager definitions
                    fcb       $00             ; end of the string
ScfDefsName         fcc       "SCFDefs"       ; name of the character file manager definitions
                    fcb       $00             ; end of the string
SysTypePath         fcc       "/dd/DEFS/SysType" ; source path of the system type definitions
                    fcb       $00             ; end of the string
SysTypeName         fcc       "SysType"       ; name of the system type definitions
                    fcb       $00             ; end of the string
DefsFilePath        fcc       "/dd/DEFS/defsfile" ; source path of the main definitions file
                    fcb       $00             ; end of the string
DefsFileName        fcc       "defsfile"      ; name of the main definitions file
                    fcb       $00             ; end of the string
OneDriveNewDisk     fcc       "/dd"           ; the new disk when there is one drive
                    fcb       $00             ; end of the string
TwoDriveNewDisk     fcc       "/d1"           ; the new disk when there are two drives
                    fcb       $00             ; end of the string
CommandsOpenMsg     fcc       "Can't open commands file" ; shown when the command records cannot be opened
                    fcb       $00             ; end of the string
FirstRecordMsg      fcc       "Error reading commands file" ; shown when no first command can be read
                    fcb       $00             ; end of the string
NextRecordMsg       fcc       "Error reading commands file" ; shown when a later read fails
                    fcb       $00             ; end of the string
StartupPath         fcc       "/dd/startup"   ; source path of the startup file
                    fcb       $00             ; end of the string
StartupName         fcc       "startup"       ; name of the startup file
                    fcb       $00             ; end of the string
CmdsPathPrefix      fcc       "/dd/CMDS/"     ; directory added before each command name
                    fcb       $00             ; end of the string
ErrmsgPath          fcc       "/dd/SYS/errmsg" ; source path of the error message file
                    fcb       $00             ; end of the string
ErrmsgName          fcc       "errmsg"        ; name of the error message file
                    fcb       $00             ; end of the string
PasswordPath        fcc       "/dd/SYS/password" ; source path of the password file
                    fcb       $00             ; end of the string
PasswordName        fcc       "password"      ; name of the password file
                    fcb       $00             ; end of the string
MotdPath            fcc       "/dd/SYS/motd"  ; source path of the message of the day
                    fcb       $00             ; end of the string
MotdName            fcc       "motd"          ; name of the message of the day
                    fcb       $00             ; end of the string
OneDriveGap         fcc       "  "            ; space between the names with one drive
                    fcb       $00             ; end of the string
OneDriveOption      fcc       " -s"           ; single drive option of the copy program
                    fcb       C$CR,$00        ; carriage return ends the command line
OneDriveCopyName    fcc       "copy"          ; program to run with one drive
                    fcb       $00             ; end of the string
OneDriveCopyErrMsg  fcc       "Can't fork the copy" ; shown when the copy cannot start with one drive
                    fcb       $00             ; end of the string
TwoDriveGap         fcc       "  "            ; space between the names with two drives
                    fcb       $00             ; end of the string
TwoDriveLineEnd     fcb       C$CR            ; carriage return ends the command line
                    fcb       $00             ; end of the string
TwoDriveCopyName    fcc       "copy"          ; program to run with two drives
                    fcb       $00             ; end of the string
TwoDriveCopyErrMsg  fcc       "Can't fork the copy" ; shown when the copy cannot start with two drives
                    fcb       $00             ; end of the string
CopyErrorStart      fcb       C$CR,C$LF,$00   ; new line before the copy error
CopyErrorMsg        fcc       "Error copying : " ; shown before the name of the failed file
                    fcb       $00             ; end of the string
CopyErrorEnd        fcb       C$CR,C$LF,$00   ; new line after the copy error

* return the character in D in upper case. nothing in this program
* calls it
Toupper             pshs      u,b,a           ; save the register variable and the character
                    ldd       ,s              ; get the character
                    leax      >chartypes,y    ; point at the character type table
                    leax      d,x             ; find the entry for the character
                    ldb       ,x              ; get its type flags
                    clra                      ; clear the high byte for the result
                    andb      #$04            ; is it a lower case letter
                    beq       CharUnchanged   ; return it unchanged if not
                    ldd       ,s              ; get the character
                    clra                      ; clear the high byte
                    andb      #$DF            ; make it upper case
                    bra       ReturnChar      ; return the new character

* return the character in D in lower case. any other character comes
* back unchanged
Tolower             pshs      u,b,a           ; save the register variable and the character
                    ldd       ,s              ; get the character
                    leax      >chartypes,y    ; point at the character type table
                    leax      d,x             ; find the entry for the character
                    ldb       ,x              ; get its type flags
                    clra                      ; clear the high byte for the result
                    andb      #$02            ; is it an upper case letter
                    beq       CharUnchanged   ; return it unchanged if not
                    ldd       ,s              ; get the character
                    orb       #$20            ; make it lower case
                    bra       ReturnChar      ; return the new character

CharUnchanged       ldd       ,s              ; return the character as it was
ReturnChar          leas      $02,s           ; drop the saved character
                    puls      pc,u            ; restore the register variable and return

* return in D the length of the zero terminated string at D
Strlen              pshs      u,b,a           ; save the register variable and the string address
                    ldu       ,s              ; start at the first character
StrlenLoop          ldb       ,u+             ; get the next character
                    bne       StrlenLoop      ; loop until the ending zero
                    tfr       u,d             ; address just past the zero
                    subd      ,s              ; subtract the start of the string
                    addd      #$FFFF          ; do not count the zero
                    leas      $02,s           ; drop the string address
                    puls      pc,u            ; restore the register variable and return

* copy the zero terminated second argument to the buffer at D and
* return the buffer address in D
Strcpy              pshs      u,b,a           ; save the register variable and the destination
                    ldu       $06,s           ; point at the source string
                    leas      -$02,s          ; room for the output pointer
                    ldd       $02,s           ; the destination address
                    std       ,s              ; start writing there
StrcpyLoop          ldb       ,u+             ; get the next source character
                    ldx       ,s              ; get the output pointer
                    leax      $01,x           ; step past this character
                    stx       ,s              ; save the output pointer
                    stb       -$01,x          ; store the character
                    bne       StrcpyLoop      ; loop until the ending zero is copied
                    bra       ReturnDest      ; return the destination address

* add the zero terminated second argument to the end of the string at
* D and return the address of that string in D
Strcat              pshs      u,b,a           ; save the register variable and the destination
                    ldu       $06,s           ; point at the source string
                    leas      -$02,s          ; room for the output pointer
                    ldd       $02,s           ; the destination address
                    std       ,s              ; start looking there
StrcatEndLoop       ldx       ,s              ; get the output pointer
                    leax      $01,x           ; step past this character
                    stx       ,s              ; save the output pointer
                    ldb       -$01,x          ; is it the end of the destination string
                    bne       StrcatEndLoop   ; loop until it is
                    ldd       ,s              ; address just past the zero
                    addd      #$FFFF          ; step back onto the zero
                    std       ,s              ; the added text starts there
StrcatCopyLoop      ldb       ,u+             ; get the next source character
                    ldx       ,s              ; get the output pointer
                    leax      $01,x           ; step past this character
                    stx       ,s              ; save the output pointer
                    stb       -$01,x          ; store the character
                    bne       StrcatCopyLoop  ; loop until the ending zero is copied
ReturnDest          ldd       $02,s           ; return the destination address
                    leas      $04,s           ; drop the output pointer and the destination
                    puls      pc,u            ; restore the register variable and return

* compare the string at D with the second argument. D comes back zero
* if they are equal, otherwise the first differing character of the
* first string minus that of the second
Strcmp              pshs      u               ; save the register variable
                    tfr       d,u             ; point at the first string
                    bra       StrcmpTest      ; go and compare the first characters

StrcmpLoop          ldx       $04,s           ; point at the matching character of the second string
                    leax      $01,x           ; step past it
                    stx       $04,s           ; save the second string pointer
                    ldb       -$01,x          ; was it the ending zero
                    bne       StrcmpNext      ; branch if there is more to compare
                    clra                      ; return zero
                    clrb                      ; because the strings are equal
                    puls      pc,u            ; restore the register variable and return

StrcmpNext          leau      1,u             ; step along the first string
StrcmpTest          ldb       ,u              ; get a character of the first string
                    sex                       ; extend it to a word
                    pshs      b,a             ; save it for the comparison
                    ldb       [<$06,s]        ; get the character of the second string
                    sex                       ; extend it to a word
                    cmpd      ,s++            ; are the characters the same
                    beq       StrcmpLoop      ; loop while they are
                    sex                       ; extend the second character to a word
                    pshs      b,a             ; save it for the subtraction
                    ldb       ,u              ; get the character of the first string
                    sex                       ; extend it to a word
                    subd      ,s++            ; return the first minus the second
                    puls      pc,u            ; restore the register variable and return

* copy at most a given number of characters and pad the rest of the
* field with zeros. in: D = destination, then source and count on the
* stack. out: D = destination. the result has no ending zero if the
* source fills the count. not called by this program
Strncpy             pshs      u,b,a           ; save the destination and the register variable
                    ldu       $06,s           ; point at the source string
                    leas      -$02,s          ; make room for a moving pointer
                    ldd       $02,s           ; get the destination
                    std       ,s              ; start copying there
StrncpyLoop         ldd       $0A,s           ; get the number of characters left
                    addd      #$FFFF          ; take one off
                    std       $0A,s           ; store the new count
                    subd      #$FFFF          ; look at the count before that
                    ble       StrncpyPadTest  ; branch if the count has run out
                    ldb       ,u+             ; get the next source character
                    ldx       ,s              ; get the destination pointer
                    leax      $01,x           ; step it past this character
                    stx       ,s              ; store the new pointer
                    stb       -$01,x          ; copy the character
                    bne       StrncpyLoop     ; loop until the ending zero is copied
                    bra       StrncpyPadTest  ; go and pad the rest of the field

StrncpyPadLoop      clra                      ; clear the high byte
                    clrb                      ; use a zero for padding
                    ldx       ,s              ; get the destination pointer
                    leax      $01,x           ; step it past this byte
                    stx       ,s              ; store the new pointer
                    stb       -$01,x          ; write the padding zero
StrncpyPadTest      ldd       $0A,s           ; get the number of characters left
                    addd      #$FFFF          ; take one off
                    std       $0A,s           ; store the new count
                    subd      #$FFFF          ; look at the count before that
                    bgt       StrncpyPadLoop  ; loop until the field is full
                    lbra      ReturnDestCounted ; return the destination address

* compare at most a given number of characters of two strings. in: D =
* first string, then second string and count on the stack. out: D =
* zero if they match, else the first differing character less the
* second. not called by this program
Strncmp             pshs      u               ; save the register variable
                    tfr       d,u             ; point at the first string
                    bra       StrncmpTest     ; go and compare the first characters

StrncmpLoop         ldx       $04,s           ; get the second string pointer
                    leax      $01,x           ; step it past the matched character
                    stx       $04,s           ; store the new pointer
                    ldb       -$01,x          ; get the character that matched
                    bne       StrncmpNext     ; branch if the strings go on
                    clra                      ; both strings ended together
                    clrb                      ; so return zero for equal
                    puls      pc,u            ; restore the register variable and return

StrncmpNext         leau      1,u             ; step to the next character of the first string
StrncmpTest         ldd       $06,s           ; get the number of characters left
                    addd      #$FFFF          ; take one off
                    std       $06,s           ; store the new count
                    subd      #$FFFF          ; look at the count before that
                    ble       StrncmpEnd      ; branch if the count has run out
                    ldb       ,u              ; get the character of the first string
                    sex                       ; make it a word
                    pshs      b,a             ; keep it for the comparison
                    ldb       [<$06,s]        ; get the character of the second string
                    sex                       ; make it a word
                    cmpd      ,s++            ; compare the two characters
                    beq       StrncmpLoop     ; loop while they match
StrncmpEnd          ldd       $06,s           ; see how the loop ended
                    bge       StrncmpDiffer   ; branch if two characters differ
                    clra                      ; the whole count matched
                    clrb                      ; so return zero for equal
                    bra       StrncmpReturn   ; go and return it

StrncmpDiffer       ldb       [<$04,s]        ; get the character of the second string
                    sex                       ; make it a word
                    pshs      b,a             ; keep it for the subtraction
                    ldb       ,u              ; get the character of the first string
                    sex                       ; make it a word
                    subd      ,s++            ; return the first less the second
StrncmpReturn       puls      pc,u            ; restore the register variable and return

* add at most a given number of characters to the end of a string and
* end it with a zero. in: D = destination, then source and count on
* the stack. out: D = destination. its last lines also return for
* Strncpy. not called by this program
Strncat             pshs      u,b,a           ; save the destination and the register variable
                    ldu       $06,s           ; point at the source string
                    leas      -$02,s          ; make room for a moving pointer
                    ldd       $02,s           ; get the destination
                    std       ,s              ; start looking for its end there
StrncatEndLoop      ldx       ,s              ; get the destination pointer
                    leax      $01,x           ; step it past this character
                    stx       ,s              ; store the new pointer
                    ldb       -$01,x          ; get the character just passed
                    bne       StrncatEndLoop  ; loop until the ending zero
                    ldd       ,s              ; get the pointer past the zero
                    addd      #$FFFF          ; step back onto the zero
                    std       ,s              ; the source is added from there
StrncatLoop         ldd       $0A,s           ; get the number of characters left
                    addd      #$FFFF          ; take one off
                    std       $0A,s           ; store the new count
                    subd      #$FFFF          ; look at the count before that
                    ble       StrncatFinish   ; branch if the count has run out
                    ldb       ,u+             ; get the next source character
                    ldx       ,s              ; get the destination pointer
                    leax      $01,x           ; step it past this character
                    stx       ,s              ; store the new pointer
                    stb       -$01,x          ; add the character
                    bne       StrncatLoop     ; loop until the ending zero is copied
StrncatFinish       ldd       $0A,s           ; see how the loop ended
                    bge       ReturnDestCounted ; branch if the ending zero was copied
                    clra                      ; clear the high byte
                    clrb                      ; use a zero to end the string
                    stb       [,s]            ; end the string after the last character
ReturnDestCounted   ldd       $02,s           ; return the destination address
                    leas      $04,s           ; drop the pointer and the saved destination
                    puls      pc,u            ; restore the register variable and return

* copy a string whose last character has its high bit set and make it
* a C string. in: D = destination, then source on the stack. out: D =
* destination
Strhcpy             pshs      u,b,a           ; save the destination and the register variable
                    ldu       ,s              ; point at the destination
StrhcpyLoop         ldx       $06,s           ; get the source pointer
                    leax      $01,x           ; step it past this character
                    stx       $06,s           ; store the new pointer
                    ldb       -$01,x          ; get the character just passed
                    stb       ,u+             ; copy it
                    bgt       StrhcpyLoop     ; loop until a zero or a set high bit
                    ldb       -1,u            ; get the last character copied
                    clra                      ; clear the high byte
                    andb      #$7F            ; remove its high bit
                    stb       -1,u            ; store the plain character
                    clra                      ; clear the high byte
                    clrb                      ; use a zero to end the string
                    stb       ,u              ; end the string
                    ldd       ,s              ; return the destination address
                    leas      $02,s           ; drop the saved destination
                    puls      pc,u            ; restore the register variable and return

* get the status of a path. in: D = code, then path and buffer address
* on the stack. codes 0, 1 and 6 go straight to the system, codes 2
* and 5 store a 32 bit answer at the address, any other code is
* refused with E$UnkSvc. out: D = 0 or -1 with the code in errno
Getstat             lda       $03,s           ; get the path number
                    tstb                      ; is it code 0 for the path options
                    beq       GetstatOptions  ; branch if so
                    cmpb      #SS.Ready       ; is it the data ready test
                    beq       GetstatCall     ; branch if so as no buffer is needed
                    cmpb      #SS.EOF         ; is it the end of file test
                    beq       GetstatCall     ; branch if so as no buffer is needed
                    cmpb      #SS.Size        ; is it the file size
                    beq       GetstatLong     ; branch if so as the answer is 32 bits
                    cmpb      #SS.Pos         ; is it the file position
                    beq       GetstatLong     ; branch if so as the answer is 32 bits
                    ldb       #E$UnkSvc       ; no other code is supported
                    lbra      SetErrno        ; store the error and return

GetstatLong         pshs      u               ; save the register variable
                    os9       I$GetStt        ; get the size or position of the file
                    bcc       StoreLongStatus ; branch if that worked
                    puls      u               ; restore the register variable
                    lbra      SetErrno        ; store the error and return

StoreLongStatus     stx       [<$06,s]        ; store the high word for the caller
                    ldx       $06,s           ; point at the 32 bit result of the caller
                    stu       $02,x           ; store the low word after it
                    puls      u               ; restore the register variable
                    clra                      ; clear the high byte
                    clrb                      ; return zero for success
                    rts                       ; return to the caller

GetstatOptions      ldx       $04,s           ; point at the options buffer
GetstatCall         os9       I$GetStt        ; ask for the path status
                    lbra      SysReturn       ; return zero or the error

* set the options of a path (code 0) or the size of a file (code 2).
* in: D = code, then path and buffer address or 32 bit size on the
* stack. out: D = 0 or -1
Setstat             lda       $03,s           ; get the path number
                    tstb                      ; is it code 0 for the path options
                    beq       SetstatOptions  ; branch if so
                    cmpb      #SS.Size        ; is it the file size
                    beq       SetstatSize     ; branch if so
                    ldb       #E$UnkSvc       ; no other code is supported
                    lbra      SetErrno        ; store the error and return

SetstatOptions      ldx       $04,s           ; point at the options buffer
                    os9       I$SetStt        ; set the path options
                    lbra      SysReturn       ; return zero or the error

SetstatSize         pshs      u               ; save the register variable
                    ldx       $06,s           ; get the high word of the new size
                    ldu       $08,s           ; get the low word of the new size
                    os9       I$SetStt        ; set the size of the file
                    puls      u               ; restore the register variable
                    lbra      SysReturn       ; return zero or the error

* see if a file can be opened with a given mode. in: D = file name,
* then mode on the stack. out: D = 0 or -1. not called by this program
Access              tfr       d,x             ; point at the file name
                    lda       $03,s           ; get the access mode to try
                    os9       I$Open          ; try to open the file
                    bcs       AccessReturn    ; branch if that failed
                    os9       I$Close         ; close it again as only the test matters
AccessReturn        lbra      SysReturn       ; return zero or the error

* open a file. in: D = file name, then access mode on the stack. out:
* D = path number or -1
Open                tfr       d,x             ; point at the file name
                    lda       $03,s           ; get the access mode
                    os9       I$Open          ; open the file
                    bcs       OpenFailed      ; branch if that failed
                    tfr       a,b             ; return the path number
                    clra                      ; make it a word
                    rts                       ; return to the caller

* close a path. in: D = path number. out: D = 0 or -1
Close               tfr       b,a             ; get the path number
                    os9       I$Close         ; close the path
                    lbra      SysReturn       ; return zero or the error

* make a directory. in: D = name, then attributes on the stack. out: D
* = 0 or -1
Mknod               tfr       d,x             ; point at the directory name
                    ldb       $03,s           ; get the attributes
                    os9       I$MakDir        ; make the directory
                    lbra      SysReturn       ; return zero or the error

* create a file, or open it and set its size to zero if it exists. in:
* D = file name, then mode on the stack. out: D = path number or -1.
* only the execute bits of the mode become permissions; owner read,
* owner write and public read are always given
Creat               pshs      b,a             ; save the file name
                    ldx       ,s              ; point at the file name
                    lda       $05,s           ; get the access mode
                    tfr       a,b             ; build the attributes from the mode
                    andb      #PEXEC.+EXEC.   ; keep only the execute permissions
                    orb       #PREAD.+UPDAT.  ; add owner read and write and public read
                    os9       I$Create        ; create the file
                    bcs       CreatFailed     ; branch if that failed
CreatReturnPath     leas      $02,s           ; drop the saved file name
                    tfr       a,b             ; return the path number
                    clra                      ; make it a word
                    rts                       ; return to the caller

CreatFailed         cmpb      #E$CEF          ; does the file already exist
                    bne       CreatDropMode   ; branch if it is some other error
                    lda       $05,s           ; get the access mode
                    bita      #DIR.           ; was a directory asked for
                    bne       CreatDropMode   ; branch if so as it cannot be emptied
                    anda      #EXEC.+UPDAT.   ; keep only the read write and execute modes
                    ldx       ,s              ; point at the file name
                    os9       I$Open          ; open the existing file
                    bcs       CreatDropMode   ; branch if that failed
                    pshs      u,a             ; save the path number and the register variable
                    ldx       #$0000          ; the high word of the new size is zero
                    leau      ,x              ; and so is the low word
                    ldb       #SS.Size        ; select the file size
                    os9       I$SetStt        ; empty the file
                    puls      u,a             ; restore the path number and the register variable
                    bcc       CreatReturnPath ; branch if the file is now empty
                    pshs      b               ; save the error code
                    os9       I$Close         ; close the path
                    puls      b               ; restore the error code
CreatDropMode       leas      $02,s           ; drop the saved file name
OpenFailed          lbra      SetErrno        ; store the error and return

* delete a file. in: D = file name. out: D = 0 or -1
Unlink              tfr       d,x             ; point at the file name
                    os9       I$Delete        ; delete the file
                    lbra      SysReturn       ; return zero or the error

* duplicate a path. in: D = path number. out: D = new path number or
* -1. not called by this program
Dup                 tfr       b,a             ; get the path number
                    os9       I$Dup           ; duplicate the path
                    bcs       OpenFailed      ; branch if that failed
                    tfr       a,b             ; return the new path number
                    clra                      ; make it a word
                    rts                       ; return to the caller

* read bytes from a path. in: D = path number, then buffer and count
* on the stack. out: D = bytes read, 0 at the end of the file, -1 on
* an error
Read                pshs      y               ; save the data base
                    tfr       b,a             ; get the path number
                    ldx       $04,s           ; point at the buffer
                    ldy       $06,s           ; get the number of bytes wanted
                    os9       I$Read          ; read from the path
                    bcc       ReturnCount     ; branch if that worked
CheckEndOfFile      cmpb      #E$EOF          ; is it the end of the file
                    bne       PathFailed      ; branch if it is some other error
                    clra                      ; clear the high byte
                    clrb                      ; return zero for the end of the file
                    puls      pc,y            ; restore the data base and return

* read a line from a path. in: D = path number, then buffer and
* longest length on the stack. out: D = bytes read, 0 at the end of
* the file, -1 on an error
Readln              pshs      y               ; save the data base
                    tfr       b,a             ; get the path number
                    ldx       $04,s           ; point at the buffer
                    ldy       $06,s           ; get the longest line allowed
                    os9       I$ReadLn        ; read a line from the path
                    bcs       CheckEndOfFile  ; branch if that failed
ReturnCount         tfr       y,d             ; return the number of bytes read
                    puls      pc,y            ; restore the data base and return

* write bytes to a path. in: D = path number, then buffer and count on
* the stack. out: D = bytes written or -1. a count of zero makes no
* system call
Write               pshs      y               ; save the data base
                    ldy       $06,s           ; get the number of bytes to write
                    beq       ReturnWritten   ; branch if there are none
                    tfr       b,a             ; get the path number
                    ldx       $04,s           ; point at the buffer
                    os9       I$Write         ; write to the path
                    bcc       ReturnWritten   ; branch if that worked
PathFailed          puls      y               ; restore the data base
                    lbra      SetErrno        ; store the error and return

* write a line to a path. in: D = path number, then buffer and longest
* length on the stack. out: D = bytes written or -1. a length of zero
* makes no system call
Writeln             pshs      y               ; save the data base
                    ldy       $06,s           ; get the longest line to write
                    beq       ReturnWritten   ; branch if it is zero
                    tfr       b,a             ; get the path number
                    ldx       $04,s           ; point at the line
                    os9       I$WritLn        ; write the line to the path
                    bcs       PathFailed      ; branch if that failed
ReturnWritten       tfr       y,d             ; return the number of bytes written
                    puls      pc,y            ; restore the data base and return

* move the position in a file. in: D = path number, then a 32 bit
* offset and a mode on the stack (0 from the start, 1 from the current
* position, 2 from the end). out: X = address of longresult, holding
* the new position or -1
Lseek               pshs      u,b,a           ; save the path number and the register variable
                    ldd       $0A,s           ; get the seek mode
                    bne       LseekNotStart   ; branch if not from the start of the file
                    ldu       #$0000          ; the low word of the base is zero
                    ldx       #$0000          ; and so is the high word
                    bra       LseekAddOffset  ; go and add the offset

LseekNotStart       cmpd      #$0001          ; is it from the current position
                    beq       LseekFromCurrent ; branch if so
                    cmpd      #$0002          ; is it from the end of the file
                    beq       LseekFromEnd    ; branch if so
                    ldb       #E$Seek         ; any other mode is a seek error
LseekErr            clra                      ; make the error code a word
                    std       >errno,y        ; store it for the caller
                    ldd       #$FFFF          ; use a position of minus one
                    leax      >longresult,y   ; point at the 32 bit result
                    std       ,x              ; set its high word
                    std       $02,x           ; set its low word
                    leas      $02,s           ; drop the saved path number
                    puls      pc,u            ; restore the register variable and return

LseekFromEnd        lda       $01,s           ; get the path number
                    ldb       #SS.Size        ; select the file size
                    os9       I$GetStt        ; use the size as the base
                    bcs       LseekErr        ; branch if that failed
                    bra       LseekAddOffset  ; go and add the offset

LseekFromCurrent    lda       $01,s           ; get the path number
                    ldb       #SS.Pos         ; select the file position
                    os9       I$GetStt        ; use the current position as the base
                    bcs       LseekErr        ; branch if that failed
LseekAddOffset      tfr       u,d             ; get the low word of the base
                    addd      $08,s           ; add the low word of the offset
                    tfr       d,u             ; keep the low word of the new position
                    tfr       x,d             ; get the high word of the base
                    adcb      $07,s           ; add the offset and the carry
                    adca      $06,s           ; and finish the high word
                    bmi       LseekErr        ; branch if the position is before the start
                    tfr       d,x             ; keep the high word of the new position
                    stx       >longresult,y   ; store the high word of the result
                    stu       >longresult+2,y ; store the low word of the result
                    lda       $01,s           ; get the path number
                    os9       I$Seek          ; move to the new position
                    bcs       LseekErr        ; branch if that failed
                    leax      >longresult,y   ; return the address of the 32 bit position
                    leas      $02,s           ; drop the saved path number
                    puls      pc,u            ; restore the register variable and return

* change the data directory. in: D = path name. out: D = 0 or -1
Chdir               tfr       d,x             ; point at the path name
                    lda       #READ.          ; select the data directory
ChangeDirectory     os9       I$ChgDir        ; make it the current directory
                    lbra      SysReturn       ; return zero or the error

* change the execution directory. in: D = path name. out: D = 0 or -1.
* not called by this program
Chxdir              tfr       d,x             ; point at the path name
                    lda       #EXEC.          ; select the execution directory
                    bra       ChangeDirectory ; go and change it

* hand out cleared memory above the data area and ask the system for
* more when the spare bytes run out. in: D = byte count. out: D =
* address of the memory or -1
Sbrk                pshs      y,b,a           ; save the byte count and the data base
                    cmpd      >sparebytes,y   ; are there enough spare bytes
                    bls       SbrkTake        ; branch if so
                    subd      >sparebytes,y   ; work out how many more are needed
                    addd      >memorytop,y    ; add them to the end of memory
                    subd      $02,s           ; make that a size from the data base
                    os9       F$Mem           ; ask for a data area of that size
                    tfr       y,d             ; get the new end of memory
                    ldy       $02,s           ; restore the data base
                    bcc       SbrkGrown       ; branch if the memory was granted
                    ldd       #$FFFF          ; return minus one for no memory
                    leas      $04,s           ; drop the byte count and the data base
                    rts                       ; return to the caller

SbrkGrown           ldx       >memorytop,y    ; get the old end of memory
                    std       >memorytop,y    ; store the new end of memory
                    pshs      x               ; keep the old end for the subtraction
                    subd      ,s++            ; work out how much was gained
                    addd      >sparebytes,y   ; add the bytes that were already spare
                    std       >sparebytes,y   ; store the new number of spare bytes
SbrkTake            ldd       >memorytop,y    ; get the end of memory
                    subd      >sparebytes,y   ; step back over the spare bytes
                    tfr       d,x             ; point at the block to hand out
                    ldd       >sparebytes,y   ; get the number of spare bytes
                    subd      ,s              ; take off the bytes handed out
                    std       >sparebytes,y   ; store the number still spare
                    ldd       ,s              ; get the byte count
                    stx       ,s              ; save the block address as the result
                    bitb      #$01            ; is the count odd
                    beq       SbrkClearPairs  ; branch if not
                    clr       ,x+             ; clear one byte
                    decb                      ; leave an even count
SbrkClearPairs      tfr       d,y             ; count the bytes left to clear
                    leay      ,y              ; set the flags from the count
                    beq       SbrkReturn      ; branch if there are none
                    clra                      ; clear the high byte
                    clrb                      ; clear memory two bytes at a time
SbrkClearLoop       std       ,x++            ; clear the next two bytes
                    leay      -$02,y          ; take them off the count
                    bne       SbrkClearLoop   ; loop until the block is clear
SbrkReturn          puls      pc,y,b,a        ; return the block address

* hand out cleared memory between the static data and the stack. in: D
* = byte count. out: D = address of the memory or -1. not called by
* this program
Ibrk                addd      >heaptop,y      ; work out the new top of the heap
                    bcs       IbrkErr         ; branch if it passes the end of memory
                    cmpd      >stacklow,y     ; does it reach the stack
                    bcc       IbrkErr         ; branch if so
                    pshs      b,a             ; save the new top of the heap
                    ldx       >heaptop,y      ; point at the block to hand out
                    clra                      ; clear the block with zeros
                    bra       IbrkClearTest   ; go and test for the end

IbrkClearLoop       sta       ,x+             ; clear the next byte
IbrkClearTest       cmpx      ,s              ; is this the new top of the heap
                    bcs       IbrkClearLoop   ; loop if not there yet
                    ldd       >heaptop,y      ; return the old top as the block address
                    puls      x               ; get the new top of the heap
                    stx       >heaptop,y      ; store it
                    rts                       ; return to the caller

IbrkErr             ldd       #$FFFF          ; return minus one for no memory
                    rts                       ; return to the caller

* send a signal to a process. in: D = process number, then signal on
* the stack. out: D = 0 or -1. not called by this program
Kill                tfr       b,a             ; get the process number
                    ldb       $03,s           ; get the signal number
                    os9       F$Send          ; send the signal
                    lbra      SysReturn       ; return zero or the error

* wait for a child process to end. in: D = address of a word for the
* exit status, or 0 if it is not wanted. out: D = process number of
* the child or -1
Wait                tfr       d,x             ; point at the status word of the caller
                    clra                      ; clear the process number
                    clrb                      ; clear the exit status
                    os9       F$Wait          ; wait for a child process to end
                    lbcs      SetErrno        ; branch if there is none
                    stx       -$02,s          ; set the flags from the status address
                    beq       WaitReturnChild ; branch if the caller wants no status
                    stb       $01,x           ; store the exit status in the low byte
                    clr       ,x              ; clear the high byte
WaitReturnChild     tfr       a,b             ; return the process number of the child
                    clra                      ; make it a word
                    rts                       ; return to the caller

* set the priority of a process. in: D = process number, then priority
* on the stack. out: D = 0 or -1. not called by this program
Setpr               tfr       b,a             ; get the process number
                    ldb       $03,s           ; get the new priority
                    os9       F$SPrior        ; set the priority of the process
                    lbra      SysReturn       ; return zero or the error

* replace this process with another program. in: D = program name,
* then parameter size, parameters, type, language and data pages on
* the stack. it does not return: if the chain fails the process ends
* with the error. not called by this program
ChainProgram        leau      $02,s           ; point at the arguments on the stack
                    leas      >$00FF,y        ; move the stack to the first data page
                    tfr       d,x             ; point at the program name
                    ldy       ,u              ; get the parameter size
                    lda       5,u             ; get the module type
                    lsla                      ; move the type to the high half
                    lsla                      ; second of four shifts
                    lsla                      ; third of four shifts
                    lsla                      ; last of four shifts
                    ora       7,u             ; add the language
                    ldb       9,u             ; get the number of data pages
                    ldu       2,u             ; point at the parameters
                    os9       F$Chain         ; replace this process with the program
                    os9       F$Exit          ; end with the error if that failed

* start a program as a child process. in: D = program name, then
* parameter size, parameters, type, language and data pages on the
* stack. out: D = process number of the child or -1
Os9fork             pshs      u,y             ; save the data base and the register variable
                    tfr       d,x             ; point at the program name
                    ldy       $06,s           ; get the parameter size
                    ldu       $08,s           ; point at the parameters
                    lda       $0B,s           ; get the module type without shifting it
                    ora       $0D,s           ; add the language
                    ldb       $0F,s           ; get the number of data pages
                    os9       F$Fork          ; start the program as a child process
                    puls      u,y             ; restore the data base and the register variable
                    lbcs      SetErrno        ; branch if that failed
                    tfr       a,b             ; return the process number of the child
                    clra                      ; make it a word
                    rts                       ; return to the caller

* install a signal handler. in: D = address of the handler. out: D = 0
* or -1. the system enters it by way of SignalEntry
Intercept           pshs      u               ; save the register variable
                    tfr       y,u             ; give the system the data base
                    std       >signalhandler,y ; store the handler address
                    leax      >SignalEntry,pcr ; point at the entry for signals
                    os9       F$Icpt          ; install the signal trap
                    puls      u               ; restore the register variable
                    lbra      SysReturn       ; return zero or the error

* entered by the system when a signal arrives, with the signal in B
* and the data base in U. calls the handler with the signal number in
* D and then resumes the program
SignalEntry         tfr       u,y             ; get the data base
                    clra                      ; make the signal number a word
                    jsr       [>signalhandler,y] ; call the signal handler
                    rti                       ; go back to the interrupted code

* store an error code in errno. in: B = error code. out: D = -1
SetErrno            clra                      ; make the error code a word
                    std       >errno,y        ; store it for the caller
                    ldd       #$FFFF          ; return minus one for failure
                    rts                       ; return to the caller

* common return of the system call routines. in: carry and B from the
* call. out: D = 0, or -1 with the code in errno
SysReturn           bcs       SetErrno        ; branch if the system call failed
                    clra                      ; clear the high byte
                    clrb                      ; return zero for success
                    rts                       ; return to the caller

* run the clean up hooks, which are empty here, and end the process.
* in: D = exit status. it does not return. ExitNow skips the hooks
ExitProgram         pshs      b,a             ; save the exit status
                    lbsr      CleanUpHookOne  ; run the first clean up hook
                    lbsr      CleanUpHookTwo  ; run the second clean up hook
                    puls      b,a             ; restore the exit status
ExitNow             os9       F$Exit          ; end the process with that status
CleanUpHookOne      rts                       ; nothing to clean up here

CleanUpHookTwo      rts                       ; nothing to clean up here either

* link to a module in memory. in: D = module name, then type and
* language on the stack. out: D = address of the module or -1. its
* last lines also return for Modload. not called by this program
Modlink             pshs      u,y             ; save the data base and the register variable
                    tfr       d,x             ; point at the module name
                    lda       $07,s           ; get the module type
                    lsla                      ; move the type to the high half
                    lsla                      ; second of four shifts
                    lsla                      ; third of four shifts
                    lsla                      ; last of four shifts
                    ora       $09,s           ; add the language
                    os9       F$Link          ; link to the module in memory
ReturnModule        tfr       u,d             ; return the address of the module
                    puls      u,y             ; restore the data base and the register variable
                    lbcs      SetErrno        ; branch if the module was not found
                    rts                       ; return to the caller

* load a module from a file. in: D = file name, then type and language
* on the stack. out: D = address of the module or -1
Modload             pshs      u,y             ; save the data base and the register variable
                    tfr       d,x             ; point at the module file name
                    lda       $07,s           ; get the module type
                    lsla                      ; move the type to the high half
                    lsla                      ; second of four shifts
                    lsla                      ; third of four shifts
                    lsla                      ; last of four shifts
                    ora       $09,s           ; add the language
                    os9       F$Load          ; load the module from its file
                    bra       ReturnModule    ; return its address or the error

* unlink a module. in: D = address of the module. out: D = 0 or -1.
* not called by this program
Munlink             pshs      u               ; save the register variable
                    tfr       d,u             ; point at the module
                    os9       F$UnLink        ; unlink the module
                    puls      u               ; restore the register variable
                    lbra      SysReturn       ; return zero or the error

* compare two signed 32 bit numbers. in: one number pushed by the
* caller, X = address of the other. out: the flags, as for the pushed
* number less the other. it drops the pushed number
LongCompare         ldd       $02,s           ; get the high word of the pushed long
                    cmpd      ,x              ; compare it with the other high word
                    bne       LongCompareDone ; branch if they differ as the flags are right
                    ldd       $04,s           ; get the low word of the pushed long
                    cmpd      $02,x           ; compare it with the other low word
                    beq       LongCompareDone ; branch if the two are equal
                    bcs       LongIsLower     ; branch if the pushed long is lower
                    lda       #$01            ; set the flags for greater
                    andcc     #^Carry         ; and clear the carry to match
                    bra       LongCompareDone ; go and return the flags

LongIsLower         clra                      ; use zero less one
                    cmpa      #$01            ; to set the flags for lower
LongCompareDone     pshs      cc              ; save the flags
                    ldd       $01,s           ; get the return address
                    std       $05,s           ; move it over the pushed long
                    puls      cc              ; restore the flags
                    leas      $04,s           ; drop the pushed long
                    rts                       ; return with the result in the flags

* extend a signed word to 32 bits. in: D = word. out: X = address of
* longresult
IntToLong           leax      >longresult,y   ; point at the 32 bit result
                    std       $02,x           ; store the low word
                    tfr       a,b             ; get the high byte
                    sex                       ; spread its sign
                    tfr       a,b             ; make both bytes the sign
                    std       ,x              ; store the high word
                    rts                       ; return the address of the result

* extend an unsigned word to 32 bits. in: D = word. out: X = address
* of longresult. not called by this program
UnsignedToLong      leax      >longresult,y   ; point at the 32 bit result
                    std       $02,x           ; store the low word
                    clr       ,x              ; clear the high word
                    clr       $01,x           ; as there is no sign to extend
                    rts                       ; return the address of the result

* multiply two unsigned words. in: D and one pushed word. out: X =
* high word and D = low word of the product. it drops the pushed word.
* one multiply is enough when both high bytes are zero
IntMultiply         tsta                      ; is the first number over one byte
                    bne       MultiplyFull    ; branch if so
                    tst       $02,s           ; is the second number over one byte
                    bne       MultiplyFull    ; branch if so
                    lda       $03,s           ; get the low byte of the second number
                    mul                       ; one multiply gives the whole product
                    ldx       ,s              ; get the return address
                    stx       $02,s           ; move it over the second number
                    ldx       #$0000          ; the high word of the product is zero
                    std       ,s              ; put the product where it can be pulled
                    puls      pc,b,a          ; return the product

MultiplyFull        pshs      b,a             ; save the first number
                    ldd       #$0000          ; start with a product of zero
                    pshs      b,a             ; make room for its low word
                    pshs      b,a             ; make room for its high word
                    lda       $05,s           ; get the low byte of the first number
                    ldb       $09,s           ; get the low byte of the second number
                    mul                       ; multiply the two low bytes
                    std       $02,s           ; store the low word of the product
                    lda       $05,s           ; get the low byte of the first number
                    ldb       $08,s           ; get the high byte of the second number
                    mul                       ; multiply them
                    addd      $01,s           ; add to the middle of the product
                    std       $01,s           ; store the new middle
                    bcc       MultiplyHighLow ; branch if there is no carry
                    inc       ,s              ; carry into the top byte
MultiplyHighLow     lda       $04,s           ; get the high byte of the first number
                    ldb       $09,s           ; get the low byte of the second number
                    mul                       ; multiply them
                    addd      $01,s           ; add to the middle of the product
                    std       $01,s           ; store the new middle
                    bcc       MultiplyHighHigh ; branch if there is no carry
                    inc       ,s              ; carry into the top byte
MultiplyHighHigh    lda       $04,s           ; get the high byte of the first number
                    ldb       $08,s           ; get the high byte of the second number
                    mul                       ; multiply the two high bytes
                    addd      ,s              ; add to the high word of the product
                    std       ,s              ; store the high word
                    ldx       $06,s           ; get the return address
                    stx       $08,s           ; move it over the second number
                    ldx       ,s              ; return the high word of the product
                    ldd       $02,s           ; return the low word of the product
                    leas      $08,s           ; drop the product and both numbers
                    rts                       ; return to the caller

* the initialised data image that start copies to the data area. two
* counted blocks, then the words to relocate by the module address,
* the words to relocate by the data address, and the program name
InitData            fdb       descriptorlist-zerobyte ; the number of bytes in the first block of data
                    fcb       $00             ; the zero byte at the start of the data area
                    fcc       "->"            ; arrowtext is the item arrow
                    fcb       $00             ; the end of the string
                    fcc       "  "            ; blanktext is the two spaces that erase the arrow
                    fcb       $00             ; the end of the string
                    fcc       "bootlist"      ; bootlistname is the name of the os9gen input file
                    fcb       $00             ; the end of the string
                    fcc       "RBF.mn"        ; rbfname is the disk file manager written first
                    fcb       $00             ; the end of the string
                    fcc       "SCF.mn"        ; scfname is the character file manager written second
                    fcb       $00             ; the end of the string
                    fcc       "PIPEMAN.mn"    ; pipename is the pipe file manager written third
                    fcb       $00             ; the end of the string
                    fdb       stackorigin-moduledir ; the number of bytes in the second block of data
                    fcc       "/DD/MODULES"   ; moduledir is the directory that holds the modules
                    fcb       $00             ; the end of the string
                    fcc       ".dd"           ; lowerdd is the lowercase descriptor extension
                    fcb       $00             ; the end of the string
                    fcc       ".DD"           ; upperdd is the uppercase descriptor extension
                    fcb       $00             ; the end of the string
                    fcc       ".io"           ; lowerio is the lowercase subroutine module extension
                    fcb       $00             ; the end of the string
                    fcc       ".IO"           ; upperio is the uppercase subroutine module extension
                    fcb       $00             ; the end of the string
                    fcc       ".dr"           ; driverext is the extension added to driver names
                    fcb       $00             ; the end of the string
                    fcc       ".mn"           ; managerext is the extension added to file manager names
                    fcb       $00             ; the end of the string
                    fcc       ".hp"           ; helpext is the extension added to help file names
                    fcb       $00             ; the end of the string
                    fcc       ".."            ; parentdir is the name of the parent directory
                    fcb       $00             ; the end of the string
                    fcc       "THERE ARE STILL MORE" ; stillmoretext is the message that more items follow
                    fcb       $00             ; the end of the string
                    fcc       "ARE YOU SURE (Y/N) ?" ; suretext is the prompt to confirm the choices
                    fcb       $00             ; the end of the string
                    fcc       "CONFIG"        ; configtext is the program title
                    fcb       $00             ; the end of the string
                    fcc       "ARROWS - UP/DOWN/MORE/BACK" ; arrowkeystext is the help line for the arrow keys
                    fcb       $00             ; the end of the string
                    fcc       "S - SEL/UNSEL H - HELP D - DONE" ; letterkeystext is the help line for the letter keys
                    fcb       $00             ; the end of the string
                    fcc       "DEVICE NAME     SEL" ; deviceheading is the heading of the device list
                    fcb       $00             ; the end of the string
                    fcc       "COMMAND NAME    SEL" ; commandheading is the heading of the command list
                    fcb       $00             ; the end of the string
                    fcc       "I/O SUBROUTINE  SEL" ; subrheading is the heading of the subroutine module list
                    fcb       $00             ; the end of the string
                    fcc       " ------------------------------" ; ruletext is the line of dashes under a heading
                    fcb       $00             ; the end of the string
                    fcc       "M - MORE    C - CONTINUE" ; moretext is the prompt for more help or to continue
                    fcb       $00             ; the end of the string
                    fcc       " HIT ANY KEY TO CONTINUE" ; anykeytext is the prompt to press any key
                    fcb       $00             ; the end of the string
                    fcc       "BUILDING DESCRIPTOR LIST" ; buildlisttext is the message while the descriptors are read
                    fcb       $00             ; the end of the string
                    fcc       ".... PLEASE WAIT" ; waittext is the request to wait
                    fcb       $00             ; the end of the string
                    fcc       "BUILDING BOOT LIST" ; buildboottext is the message while the boot list is written
                    fcb       $00             ; the end of the string
                    fcc       "GENERATING A NEW BOOT" ; generatingtext is the message while os9gen runs
                    fcb       $00             ; the end of the string
                    fcc       "PLACE A FORMATTED DISK" ; formatteddisktext is the request for a formatted disk
                    fcb       $00             ; the end of the string
                    fcc       "IN DRIVE NUMBER 1" ; driveonetext is the second line that names drive one
                    fcb       $00             ; the end of the string
                    fcc       "DO YOU WISH TO ADD" ; wishaddtext is the heading of the command set menu
                    fcb       $00             ; the end of the string
                    fcc       "[N]O COMMANDS, STOP NOW" ; nocommandstext is the choice of no commands
                    fcb       $00             ; the end of the string
                    fcc       "[B]ASIC COMMAND SET" ; basicsettext is the choice of the basic commands
                    fcb       $00             ; the end of the string
                    fcc       "[F]ULL COMMAND SET" ; fullsettext is the choice of all the commands
                    fcb       $00             ; the end of the string
                    fcc       "[I]NIDIVIDUALLY SELECT" ; individualtext is the choice of single commands as misspelt originally
                    fcb       $00             ; the end of the string
                    fcc       "[?] RECIEVE HELP" ; receivehelptext is the choice of help as misspelt originally
                    fcb       $00             ; the end of the string
                    fcc       "SELECTION [N,B,F,I,?]" ; selectsettext is the prompt for the command set choice
                    fcb       $00             ; the end of the string
                    fcc       "PLACE YOUR SYSTEM DISK" ; systemdisktext is the request for the system disk
                    fcb       $00             ; the end of the string
                    fcc       "IN DRIVE NUMBER 0" ; drivezerotext is the second line that names drive zero
                    fcb       $00             ; the end of the string
                    fcc       "HOW MANY DRIVES DO YOU HAVE:" ; howmanytext is the question about the number of drives
                    fcb       $00             ; the end of the string
                    fcc       "1 - ONE DRIVE ONLY" ; onedrivetext is the choice of one drive
                    fcb       $00             ; the end of the string
                    fcc       "2 - TWO OR MORE DRIVES" ; twodrivestext is the choice of two or more drives
                    fcb       $00             ; the end of the string
                    fcc       "SELECTION [1,2] " ; selectdrivetext is the prompt for the number of drives
                    fcb       $00             ; the end of the string
                    fcc       "PLACE NEW DISK IN /DD NOW" ; newdisktext is the request to insert the new disk
                    fcb       $00             ; the end of the string
                    fcc       "PLACE CONFIG DISK IN /DD NOW" ; configdisktext is the request to insert the config disk
                    fcb       $00             ; the end of the string
                    fcc       "CREATING NEW SYSTEM DISK" ; creatingtext is the message while the system disk is made
                    fcb       $00             ; the end of the string
                    fcc       "DESTINATION = NEW DISK" ; destinationtext is the reminder of which disk is the destination
                    fcb       $00             ; the end of the string
                    fcc       "SOURCE = CONFIG DISK" ; sourceconfigtext is the reminder that the config disk is the source
                    fcb       $00             ; the end of the string
                    fcc       "SOURCE = OS9 SYSTEM DISK" ; sourcesystemtext is the reminder that the system disk is the source
                    fcb       $00             ; the end of the string
                    fcc       "WHAT CLOCK MODULE IS NEEDED:" ; whatclocktext is the question about the clock module
                    fcb       $00             ; the end of the string
                    fcc       "1 - 60 HZ (AMERICAN POWER)" ; sixtyhztext is the choice of the sixty hertz clock
                    fcb       $00             ; the end of the string
                    fcc       "2 - 50 HZ (EUROPEAN POWER)" ; fiftyhztext is the choice of the fifty hertz clock
                    fcb       $00             ; the end of the string
                    fcc       "RS VERSION 01.00.00" ; versiontext is the version line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "COPYRIGHT 1985 BY" ; copyrighttext is the copyright line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "MICROWARE SYSTEMS CORP." ; microwaretext is the author line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "REPRODUCED UNDER LICENSE" ; licencetext is the licence line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "TO TANDY CORP." ; tandytext is the licensee line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "ALL RIGHTS RESERVED" ; rightstext is the rights line of the title screen
                    fcb       $00             ; the end of the string
                    fcc       "os9gen /d1  #15k </dd/bootlist" ; genlinetwo is the shell command that makes the boot on drive one
                    fcb       C$CR,$00        ; the carriage return that ends the line and the string end
                    fcc       "os9gen /dd -s #15k </dd/bootlist" ; genlineone is the shell command that makes the boot on a single drive
                    fcb       C$CR,$00        ; the carriage return that ends the line and the string end
                    fdb       commandrecord   ; recordptr is the offset of the command record buffer
                    fcc       "CMDS"          ; cmdsdir is the name of the commands directory
                    fcb       $00             ; the end of the string
                    fcc       "SYS"           ; sysdir is the name of the system files directory
                    fcb       $00             ; the end of the string
                    fcc       "DEFS"          ; defsdir is the name of the definitions directory
                    fcb       $00             ; the end of the string
                    fcc       "cmds.hp"       ; commandhelpfile is the name of the file of command records
                    fcb       $00             ; the end of the string
                    fcc       "config.hp"     ; confighelpfile is the name of the help screen file
                    fcb       $00,$00         ; the end of the string and a padding byte
                    fcb       $01,$01,$01,$01,$01,$01,$01,$01 ; chartypes starts with control characters $00 to $07
                    fcb       $01,$11,$11,$01,$11,$11,$01,$01 ; characters $08 to $0F with tab line feed form feed and return
                    fcb       $01,$01,$01,$01,$01,$01,$01,$01 ; control characters $10 to $17
                    fcb       $01,$01,$01,$01,$01,$01,$01,$01 ; control characters $18 to $1F
                    fcb       $30,$20,$20,$20,$20,$20,$20,$20 ; the space and punctuation from $21 to $27
                    fcb       $20,$20,$20,$20,$20,$20,$20,$20 ; punctuation from $28 to $2F
                    fcb       $48,$48,$48,$48,$48,$48,$48,$48 ; the digits 0 to 7
                    fcb       $48,$48,$20,$20,$20,$20,$20,$20 ; the digits 8 and 9 and punctuation from $3A to $3F
                    fcb       $20,$42,$42,$42,$42,$42,$42,$02 ; the at sign and capitals A to G with A to F as hexadecimal
                    fcb       $02,$02,$02,$02,$02,$02,$02,$02 ; the capitals H to O
                    fcb       $02,$02,$02,$02,$02,$02,$02,$02 ; the capitals P to W
                    fcb       $02,$02,$02,$20,$20,$20,$20,$20 ; the capitals X to Z and punctuation from $5B to $5F
                    fcb       $20,$44,$44,$44,$44,$44,$44,$04 ; the grave accent and letters a to g with a to f as hexadecimal
                    fcb       $04,$04,$04,$04,$04,$04,$04,$04 ; the small letters h to o
                    fcb       $04,$04,$04,$04,$04,$04,$04,$04 ; the small letters p to w
                    fcb       $04,$04,$04,$20,$20,$20,$20,$01 ; the small letters x to z then punctuation and delete at $7F
                    fdb       $0000           ; no words to relocate by the module address
                    fdb       $0001           ; one word to relocate by the data address
                    fdb       recordptr       ; the offset of that word
                    fcc       "config"        ; the program name passed as the first argument
                    fcb       $00             ; the end of the string

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
