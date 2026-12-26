                    nam       dEd                 OS-9 Disk Editor Version 2.06
                    ttl       Copyright 1987 Doug DeMartinis
*******************************************************
* Copyright 1987 Doug DeMartinis; All Rights Reserved *
*                CIS:    72245,1400                   *
*                Delphi: DOUGLASD                     *
* Personal use and uploading of code, source and docs *
* to BBS's, as well as customization of the terminal  *
* display codes, is permitted only if the copyright   *
* notice and docs remain intact.                      *
*                                                     *
* 10/87 Various mods & fixes by Bruce Isted (BRI)     *
* 11/87 Added Diddle, Find, Push, Remove routines.    *
*       Fixed bug throwing stack off by going in and  *
*        out of various error routines.               *
*                                                     *
*******************************************************
* Further provenance is unknown but there has been at *
* least some modifications by Marie-Louis Marcoux.    *
* The program now reports position in the allocation  *
* map and which sectors the bytes represent when      *
* editing the map. It appears to also contain the     *
* patches indicated below.                            *
* The Rev Ed is 2.05 which would be consistant with   *
* the Marcoux dEd on RTSI as dEd_Plus_1and2_Patch.lzh *
* but the CRC does not match. RG                      *
*******************************************************
*                                                     *
* Mods by Roger A. Krupski (HARDWAREHACK)             *
*                                                     *
* 02/88 -Added "enter" command which cleans up the    *
*        screen by running the REDO subroutine. (RAK) *
*                                                     *
* 01/90 -Added a check for the break key which allows *
*        aborting the <F>ind function. (RAK)          *
*       -Added a check for null filename in OUTFILE:  *
*        and bypass I$Create if so.                   *
*       -Other minor bugs fixed / errors trapped.     *
*******************************************************
* 06/01/11  Robert Gault                              *
*        Corrected BAM to sector calculation.         *
*        No attempt has been made to comment code.    *
*******************************************************
* 08/05/27  Robert Gault                              *
*        Corrected BAM presentation with drives having*
*        more than $##0000 sectors and/or DD.BIT >1.  *
*        Converted all u and L addressing to normal   *
*        lables.                                      *
*        Added cluster/sector toggle.                 *
*******************************************************
* 11/09/20  Robert Gault                              *
*        Corrected BAM presentation in sector mode    *
*        when DD.BIT>1.                               *
*******************************************************
* Disassembled 2006/01/10 00:57:52 by Disasm v1.5 (C) 1988 by RML and RG

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $02
top                 mod       eom,name,tylg,atrv,start,size ; module header

* paths, the sector number and the state of the display and the
* editor. All of these are reached through the direct page
inpath              rmb       1               ; path number of the file being edited
outpath             rmb       1               ; path number of the output file or zero if none
lsn                 rmb       3               ; logical number of the sector on display
oldlsn              rmb       3               ; sector number to go back to after an error
offset              rmb       2               ; position of the linked module in the file
cursor              rmb       4               ; cursor move code followed by the column and row
hexcol              rmb       1               ; screen column of the byte in the hexadecimal dump
rownum              rmb       1               ; screen row or the offset of the row being shown
asciicol            rmb       1               ; screen column of the byte in the text dump
lastflag            rmb       1               ; nonzero while showing a short last row
buffptr             rmb       2               ; next byte of the sector to show
edbufptr            rmb       2               ; byte of the sector being edited
edpos               rmb       1               ; position of the edited byte counted from one
hexascii            rmb       1               ; edit mode with zero for hexadecimal and $FF for text
zeroflag            rmb       1               ; nonzero while leading zeros are suppressed
oldecho             rmb       1               ; echo setting to restore for a shell or on exit
echobyte            rmb       1               ; echo setting to apply next
Usave               rmb       2               ; start of the data area for restoring U
Ssave               rmb       2               ; stack pointer to go back to after an error
seclen              rmb       2               ; bytes in the sector or $100 when it is full

* module verifying and linking, automatic writing, expert mode and
* searching
vmodlen             rmb       2               ; module bytes still to verify
lmodlen             rmb       2               ; length of the linked module
fileln              rmb       2               ; running position in the file while scanning modules
bytsread            rmb       2               ; bytes got by the last verify read
crc                 rmb       3               ; running check value while verifying
modnmlen            rmb       1               ; length of the module name to link to
wrtflag             rmb       1               ; nonzero when the sector has changed and needs writing
xprtflag            rmb       1               ; nonzero when expert mode is on
FHexAsc             rmb       1               ; find mode with zero for hexadecimal and $FF for text
TargLen             rmb       1               ; length of the string to find
findstr             rmb       17              ; the string to find
findptr             rmb       2               ; where the next search starts or zero for the sector start
FBytes              rmb       1               ; bytes left in the sector after a first match
HexBuff             rmb       4               ; binary value of the hexadecimal number typed
FileLen             rmb       4               ; size of the file in bytes
infile              rmb       30              ; name of the linked module or zero if none
outfile             rmb       30              ; name of the output file

* cursor flashing and signals
CrsrCnt             rmb       1               ; countdown that times the cursor flash
CrsrFlg             rmb       1               ; nonzero while the flashing cursor is on
SgnlCode            rmb       1               ; last signal caught by the intercept routine

* raw disk and allocation map values. Sector and cluster numbers are
* three bytes long
rawflg              rmb       1               ; nonzero when the path name opens a raw disk
clustflg            rmb       1               ; nonzero to show clusters and zero to show sectors
ddmap               rmb       2               ; bytes in the allocation map from DD.MAP
mappags             rmb       2               ; sectors in the allocation map
ddbit               rmb       2               ; sectors for each map bit from DD.BIT
ddbitcalc           rmb       2               ; disk sectors covered by one map sector
newBAM              rmb       3               ; first cluster or sector covered by this map sector
nBAMstp             rmb       3               ; last cluster or sector covered by this map sector
BAMstart            rmb       3               ; start of the range being shown
BAMstop             rmb       3               ; end of the range being shown
bitdigits           rmb       8               ; text of the eight bits of a map byte

* stack of saved sector numbers for the push and remove commands
StackCnt            rmb       1               ; number of sector numbers on the sector stack
Stack               rmb       48              ; room for 16 pushed sector numbers of three bytes

* buffers. The first two bytes of inbuff hold the path name pointer
* until the file is open. The program stack shares the end of i.o.buff
inbuff              rmb       256             ; sector buffer with the path name pointer kept here at startup
i.o.buff            rmb       320             ; text buffer with the program stack at its far end
size                equ       .               ; size of the data area

* key codes of the arrow keys. The Pico-Thing keyboard sends its own
* codes for them
                    ifne      picothing       ; choose the arrow key codes for this keyboard
K$Up                equ       $8C             ; up arrow key
K$Down              equ       $8D             ; down arrow key
K$Left              equ       $8E             ; left arrow key
K$Right             equ       $8F             ; right arrow key
                    else
K$Up                equ       $0C             ; up arrow key
K$Down              equ       $0A             ; down arrow key
K$Left              equ       $08             ; left arrow key
K$Right             equ       $09             ; right arrow key
                    endc

* terminal control codes. The reverse and normal video strings end
* with a zero for the transfer routine
cls                 fcb       C$FORM          ; clear the screen
revvid              fcb       $1F,$20,0       ; turn reverse video on
normvid             fcb       $1F,$21,0       ; turn reverse video off
eraselin            fcb       $04             ; erase to the end of the line
erasescr            fcb       $0B             ; erase to the end of the screen
curon               fcb       $05,$21,0       ; turn the cursor on
curoff              fcb       $05,$20,0       ; turn the cursor off

* module name, edition number and copyright notice
name                equ       *               ; start of the module name
                    fcs       /dEd/           ; the module name
                    fcb       $06             ; edition number
                    fcc       /Copyright 1987 Doug DeMartinis/ ; copyright notice

* screen titles, prompts and messages. Strings made with fcs end where
* bit 7 is set and are printed by pstring. The others end with a
* carriage return or have their length passed
lsntitle            fcs       /LSN=$/         ; title before the sector number
sect                fcs       /SECTOR = $/    ; prompt for a new sector number
header              fcc       /      0  1  2  3  4  5  6  7  8  9  A  B  C  D  E  F/ ; column numbers over the hexadecimal dump
                    fcc       /    0 2 4 6 8 A C E / ; column numbers over the text dump
                    fcb       C$CR            ; end of the header line
command             fcs       /CMD: /         ; main command prompt
edprompt            fcc       "<BREAK> toggles HEX/ASCII edit modes     " ; first half of the edit mode reminder
                    fcs       /<ENTER> exits edit mode/ ; second half of the edit mode reminder
zaprompt            fcs       /Zap /          ; first part of the zap prompt
byte                fcs       /byte: /        ; rest of the zap prompt in hexadecimal mode
char                fcs       /char: /        ; rest of the zap prompt in text mode
sure                fcs       "Are you sure? (Y/N) " ; question before a risky command
writing             fcs       /Writing sector.../ ; message while the sector is written
out$                fcs       /OUTFILE: /     ; output file prompt and title
vrfymess            fcs       /Verifying.../  ; message while the modules are verified
verrmess            fcs       /Verify aborted.../ ; message when verifying fails
shell$              fcs       /shell/         ; name of the shell to start
linkmess            fcs       /Link to which module? / ; prompt for the module name
linkhdr             fcc       /Off  Len  Name/ ; titles of the module list
                    fcb       C$LF            ; start a second line
                    fcc       /---- ---- ----/ ; underlines for the titles
                    fcb       C$CR            ; end of the module list header
modnmhdr            fcs       /MODULE:  /     ; title before the linked module name
offmess             fcs       /OFFSET: $/     ; title before the linked module offset
xprtmess            fcb       $1F,$24         ; turn blinking on
                    fcc       /- Expert Mode -/ ; text of the expert mode marker
                    fcb       $1F,$25+$80     ; turn blinking off and end the string
findbyte            fcs       /Find byte string $/ ; find prompt in hexadecimal mode
findchar            fcs       /Find char string: / ; find prompt in text mode
srchmess            fcs       /Searching.../  ; message while searching
lenmess             fcs       /Current File Length $/ ; title before the current file length
newmess             fcs       /New Length? $/ ; prompt for the new file length
bootmess            fcs       /** RESTART, Enter pathname: / ; prompt for another file or disk
BAMmess1            fcs       /BAM: From Sector:$       to $       / ; allocation map range counted in sectors
BAMmess2            fcs       /BAM: From Cluster:$       to $       / ; allocation map range counted in clusters
BITmess             fcs       /Bits:/         ; title before the bits of the map byte

* bell and fullmess are one string when printed by pstring. The beep
* routine sends only the first byte
bell                fcb       C$BELL          ; sound the bell and run on into the message below
fullmess            fcs       /Sector Stack Full / ; message when no more sectors can be pushed

* text of the help screen, written in one go with the length helpchrs
helper              fcc       "   Up/Down Arrows  Read & display Next/Previous sector" ; help for the up and down arrows
                    fcb       C$LF            ; next line
                    fcc       / <CR> Clean up the screen display/ ; help for the enter key
                    fcb       C$LF            ; next line
                    fcc       /   *  Restart/ ; help for the restart command
                    fcb       C$LF            ; next line
                    fcc       "   !  Toggle BAM Cluster/Sector" ; help for the cluster and sector toggle
                    fcb       C$LF            ; next line
                    fcc       /   $  Fork a SHELL (Ctrl-BREAK to return)/ ; help for the shell command
                    fcb       C$LF            ; next line
                    fcc       /   A  Append displayed sector to output file/ ; help for the append command
                    fcb       C$LF            ; next line
                    fcc       /   C  Close output file/ ; help for the close command
                    fcb       C$LF            ; next line
                    fcc       /   D  Diddle (adjust) file length/ ; help for the diddle command
                    fcb       C$LF            ; next line
                    fcc       /   E  Edit the displayed sector/ ; help for the edit command
                    fcb       C$LF            ; next line
                    fcc       /   F  Find a byte or text string (BREAK aborts)/ ; help for the find command
                    fcb       C$LF            ; next line
                    fcc       /   H  Help screen (also use '?')/ ; help for the help command
                    fcb       C$LF            ; next line
                    fcc       /   L  Link to a module - List all modules/ ; help for the link command
                    fcb       C$LF            ; next line
                    fcc       /   N  Next occurrence of byte(s) or string (Find)/ ; help for the next command
                    fcb       C$LF            ; next line
                    fcc       /   O  Open a file for output (use with Append)/ ; help for the open command
                    fcb       C$LF            ; next line
                    fcc       /   P  Push current sector onto stack/ ; help for the push command
                    fcb       C$LF            ; next line
                    fcc       /   Q  Quit dEd - Exit to OS9/ ; help for the quit command
                    fcb       C$LF            ; next line
                    fcc       /   R  Remove and display a sector from stack/ ; help for the remove command
                    fcb       C$LF            ; next line
                    fcc       /   S  Skip to given sector (sector # in hex)/ ; help for the skip command
                    fcb       C$LF            ; next line
                    fcc       /   U  Unlink from module/ ; help for the unlink command
                    fcb       C$LF            ; next line
                    fcc       /   V  Verify all modules in file/ ; help for the verify command
                    fcb       C$LF            ; next line
                    fcc       /   W  Write the sector back to the disk/ ; help for the write command
                    fcb       C$LF            ; next line
                    fcc       "   X  eXpert mode toggle on/off" ; help for the expert command
                    fcb       C$LF            ; next line
                    fcc       /   Z  Zap (fill in) the sector displayed/ ; help for the zap command
                    fcb       C$LF            ; next line
                    fcb       C$LF            ; leave a blank line
                    fcc       /      (Press any key to return to command prompt):/ ; how to leave the help screen
helpchrs            equ       *-helper        ; length of the help text

* message shown when the path name is missing or bad
usemess             fcc       /Use:  dEd <pathlist>/ ; usage message
                    fcb       C$CR            ; end of the usage message

* powers of ten as three byte numbers, used by convert3 to make the
* sector number in decimal
decimals            fcb       $98,$96,$80     ; ten million
                    fcb       $0F,$42,$40     ; one million
                    fcb       $01,$86,$A0     ; one hundred thousand
                    fcb       $00,$27,$10     ; ten thousand
                    fcb       $00,$03,$E8     ; one thousand
                    fcb       $00,$00,$64     ; one hundred
                    fcb       $00,$00,$0A     ; ten
                    fcb       $00,$00,$01     ; one

* command table. Each entry is a key in lower case and the offset of
* its routine from the start of the module. A zero byte ends the table
commands            fcb       K$Up            ; up arrow
                    fdb       nxtsec          ; show the next sector
                    fcb       K$Down          ; down arrow
                    fdb       prevsec         ; show the previous sector
                    fcb       '*              ; asterisk
                    fdb       restart         ; restart with a new file or disk
                    fcb       '!              ; exclamation mark
                    fdb       togCS           ; switch the map between clusters and sectors
                    fcb       '$              ; dollar sign
                    fdb       goshell         ; start a shell
                    fcb       C$CR            ; enter key
                    fdb       cReturn         ; clean up the screen
                    fcb       's              ; skip
                    fdb       changLSN        ; go to a given sector
                    fcb       'z              ; zap
                    fdb       zap             ; fill the sector with one value
                    fcb       'w              ; write
                    fdb       writesec        ; write the sector back to the disk
                    fcb       'o              ; open
                    fdb       openout         ; open an output file
                    fcb       'a              ; append
                    fdb       append          ; add the sector to the output file
                    fcb       'c              ; close
                    fdb       closeout        ; close the output file
                    fcb       'e              ; edit
                    fdb       edit            ; edit the sector
                    fcb       'q              ; quit
                    fdb       quit            ; leave the program
                    fcb       'v              ; verify
                    fdb       verify          ; verify the modules in the file
                    fcb       'l              ; link
                    fdb       linker          ; link to a module or list them all
                    fcb       'u              ; unlink
                    fdb       unlinker        ; go back to the whole file
                    fcb       'x              ; expert
                    fdb       expert          ; switch expert mode on or off
                    fcb       'h              ; help
                    fdb       help            ; show the help screen
                    fcb       '?              ; question mark
                    fdb       help            ; show the help screen
                    fcb       'f              ; find
                    fdb       find            ; find a byte string or text
                    fcb       'n              ; next
                    fdb       next            ; find the next match
                    fcb       'd              ; diddle
                    fdb       diddle          ; change the file length
                    fcb       'p              ; push
                    fdb       push            ; save the sector number on the sector stack
                    fcb       'r              ; remove
                    fdb       restore         ; go back to the last pushed sector
                    fcb       $00             ; end of the table

* signal intercept routine. The signal code comes in B and U points at
* the data area. The code is only saved in SgnlCode for the main
* program to look at
icept               stb       SgnlCode,u      ; save the signal code for the main program
                    rti                       ; carry on where the program was interrupted

* restart command. Asks for a new path name, closes the old file and
* starts again. Goes back to the command prompt if only enter is typed
restart             lds       <Ssave          ; drop anything left on the stack
                    ldu       <Usave          ; point at the data area again
                    com       <echobyte       ; ask for echo as it is normally off here
                    lbsr      echo            ; turn echo on for typing
                    lbsr      movecmd         ; move to the command line
                    leax      bootmess,pcr    ; point at the restart prompt
                    lbsr      pstring         ; print it
                    lbsr      clrline         ; erase what is left of the line
                    leax      i.o.buff,u      ; read the path name into the text buffer
                    stx       <inbuff         ; keep its address where startup looks for it
                    ldy       #80             ; allow 80 characters
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; get the new path name
                    lbcs      error           ; branch if that failed
                    cmpy      #1              ; was only enter typed
                    bne       newdata         ; branch if not to open the new file
                    clr       <echobyte       ; ask for no echo
                    lbsr      echo            ; turn echo off again
                    lbra      getcmd          ; go back for another command

newdata             lda       <inpath         ; get the path of the old file
                    os9       I$Close         ; close it
                    bra       softstrt        ; start again with the new name

* program entry. X points at the path name parameter
start               equ       *               ; the program starts here
                    stx       <inbuff         ; save the pointer to the path name parameter
                    leax      >icept,pcr      ; point at the signal handler
                    os9       F$Icpt          ; catch signals from now on
                    lbcs      error           ; branch if that failed

* clear the variables and set the defaults, both at the start and
* after a restart. The buffers are not cleared, so the path name
* pointer in inbuff survives
softstrt            clra                      ; value to clear with
                    ldb       #inbuff         ; clear everything ahead of the sector buffer
                    leax      ,u              ; start at the first variable
init                sta       ,x+             ; clear a byte
                    decb                      ; count it
                    bne       init            ; loop until all are clear
                    com       clustflg        ; show clusters by default
                    stu       <Usave          ; save the data area pointer
                    sts       <Ssave          ; save the stack pointer for error recovery
                    ldd       #$0002          ; cursor move code as the second byte of two
                    std       <cursor         ; store it ahead of the column and row

* save the echo setting of the terminal so that it can be put back
* later
                    leas      <-$20,s         ; make room for the terminal options
                    leax      ,s              ; point at that room
                    clra                      ; use standard input
                    clrb                      ; ask for the path options
                    os9       I$GetStt        ; get the terminal options
                    lbcs      error           ; branch if that failed
                    lda       PD.EKO-PD.OPT,x ; get the echo setting
                    sta       <oldecho        ; save it for the shell and for the exit
                    leas      <$20,s          ; give the room back

* open the file for update. An at sign anywhere in the path name marks
* a raw disk. If access is refused the path is tried again as a
* directory
                    ldx       <inbuff         ; point at the path name
                    pshs      x               ; save the pointer
                    clr       <rawflg         ; assume it is not a raw disk
opfLoop             lda       ,x+             ; get the next character of the name
                    cmpa      #C$CR           ; is it the end of the line
                    beq       noraw           ; branch if so as there is no at sign
                    cmpa      #'@             ; is it the raw disk mark
                    bne       opfLoop         ; loop if not
                    com       <rawflg         ; note that this is a raw disk
noraw               puls      x               ; get back the pointer to the path name
                    lda       #UPDAT.         ; open for reading and writing
                    os9       I$Open          ; open the file
                    bcc       openOK          ; branch if it opened
                    cmpb      #E$BPNam        ; was the path name bad or missing
                    lbeq      hints           ; branch if so to show the usage
                    cmpb      #E$FNA          ; was access refused as it is for a directory
                    lbne      bye             ; branch if not to exit with the error
                    ldx       <inbuff         ; point at the path name again
                    lda       #DIR.+UPDAT.    ; try it as a directory
                    os9       I$Open          ; open the directory
                    lbcs      bye             ; branch if that failed to exit with the error

* save the path number and the file size, then turn echo off and clear
* the screen
openOK              sta       <inpath         ; save the path number
                    ldb       #SS.Size        ; ask for the file size
                    os9       I$GetStt        ; get the size in X and U
                    stx       <FileLen        ; save the high half
                    stu       <FileLen+2      ; save the low half
                    ldu       <Usave          ; point at the data area again
                    clr       <echobyte       ; ask for no echo
                    lbsr      echo            ; turn echo off
                    lbsr      clrscr          ; clear the screen
                    tst       <rawflg         ; is this a raw disk
                    beq       readloop        ; branch if not as there is no allocation map

* for a raw disk get DD.BIT and DD.MAP from sector zero. The size of
* the map in sectors is the number of map bytes less one, divided by
* 256, plus one
                    lbsr      seeksec         ; read the identification sector
                    ldx       <buffptr        ; point at the sector just read
                    ldd       DD.BIT,x        ; get the sectors for each map bit from DD.BIT
                    std       <ddbit          ; save them
                    ldd       DD.MAP,x        ; get the bytes in the map from DD.MAP
                    std       <ddmap          ; save them
                    subd      #1              ; count from zero so that a full last sector fits
                    tfr       d,x             ; move it to X to be divided
                    ldd       #256            ; divide by the bytes in a sector
                    lbsr      divXbyD         ; get the quotient in X
                    leax      1,x             ; round up to whole sectors
                    stx       <mappags        ; save the size of the map in sectors

* read the sector in lsn, remember it as the one to go back to after
* an error, show it and fall into the command loop
readloop            lbsr      seeksec         ; read the sector
                    sty       <seclen         ; save how many bytes were read
                    ldd       <lsn            ; get the number of the sector just read
                    std       <oldlsn         ; save it as the sector to go back to
                    lda       <lsn+2          ; get its low byte
                    sta       <oldlsn+2       ; save that too
                    ldd       #0              ; no search position yet
                    std       <findptr        ; make the next search start at the top of the sector
disploop            lbsr      display         ; show the sector

* command loop. Prints the prompt, reads a key and looks it up in the
* command table. Letters are taken in either case and unknown keys are
* ignored
getcmd              lbsr      movecmd         ; move to the command line
                    leax      >command,pcr    ; point at the command prompt
                    bsr       pstring         ; print it
                    leax      >erasescr,pcr   ; point at the erase to end of screen code
                    ldy       #1              ; it is one byte long
                    os9       I$Write         ; erase the rest of the screen
                    lbcs      error           ; branch if that failed
                    leax      >i.o.buff,u     ; point at the text buffer
                    lbsr      read1           ; read one key ignoring errors
                    lda       ,x              ; get the key
                    ifne      picothing       ; only where the arrow keys have bit 7 set
                    bmi       srchtabl        ; branch as an arrow key is not a letter
                    endc
                    cmpa      #'A             ; can it be a letter
                    bcs       srchtabl        ; branch if not
                    ora       #$20            ; make it lower case
srchtabl            leax      >commands,pcr   ; point at the command table
findcmd             cmpa      ,x+             ; is it this command
                    beq       gotcmd          ; branch if so
                    leax      $02,x           ; skip the routine offset
                    tst       ,x              ; is this the end of the table
                    bne       findcmd         ; loop if not
                    bra       getcmd          ; ignore an unknown key

* run the command at X. In expert mode a changed sector is written to
* the disk first
gotcmd              tst       <xprtflag       ; is expert mode on
                    beq       jmpcmd          ; branch if not
                    tst       <wrtflag        ; has the sector been changed
                    beq       jmpcmd          ; branch if not
                    pshs      x,a             ; save the table pointer and the key
                    lbsr      xprtwrt         ; write the changed sector first
                    puls      x,a             ; get them back
jmpcmd              ldd       ,x              ; get the offset of the routine
                    leax      top,pcr         ; offsets count from the start of the module
                    jmp       d,x             ; run the command

* print the string at X, which ends at the character with bit 7 set.
* It is copied to i.o.buff with the end mark removed
pstring             leay      >i.o.buff,u     ; copy to the text buffer
                    clrb                      ; no characters yet
xfer                incb                      ; count this character
                    lda       ,x+             ; get the next character
                    bmi       lstchar         ; branch if it is marked as the last one
                    sta       ,y+             ; copy it
                    bra       xfer            ; go back for the next

lstchar             anda      #$7F            ; remove the end mark
                    sta       ,y              ; copy the last character
                    leax      >i.o.buff,u     ; point at the copied string
                    clra                      ; make the count 16 bits
                    tfr       d,y             ; pass the length in Y
                    bra       writeout        ; print it

* write a line from X. wrtlin1 allows 120 characters up to a carriage
* return, writeout takes the length in Y and wrtlin2 also takes the
* path number in A. Errors go to the main error routine
wrtlin1             ldy       #120            ; allow 120 characters up to the end of the line
writeout            lda       #$01            ; use standard output
wrtlin2             os9       I$WritLn        ; write the line
                    lbcs      error           ; branch if that failed
                    rts                       ; return to the caller

* read a line from standard input into the buffer at X. Y is the most
* characters to read and comes back as the number read. readlin3
* allows three
readlin3            ldy       #3              ; allow two characters and the end of line
readlin             clra                      ; use standard input
                    os9       I$ReadLn        ; read the line
                    lbcs      error           ; branch if that failed
                    rts                       ; return to the caller

* move the cursor. movecmd goes to the command line. movecurs takes
* the column in A and the row in B, each with $20 added
movecmd             ldd       #$2036          ; first column of row 22
movecurs            leax      cursor,u        ; point at the cursor move code
                    std       2,x             ; store the column and row after it
                    ldy       #4              ; the sequence is four bytes long
                    bra       writeout        ; send it to the screen

* send the reverse video code to the screen
revdisp             leax      >revvid,pcr     ; point at the reverse video code
                    ldy       #2              ; it is two bytes long
                    bra       writeout        ; send it to the screen

* send the normal video code to the screen
normdisp            leax      >normvid,pcr    ; point at the normal video code
                    ldy       #2              ; it is two bytes long
                    bra       writeout        ; send it to the screen

* erase from the cursor to the end of the line
clrline             leax      >eraselin,pcr   ; point at the erase to end of line code
                    ldy       #1              ; it is one byte long
                    bra       writeout        ; send it to the screen

* clear the screen
clrscr              leax      >cls,pcr        ; point at the clear screen code
                    ldy       #1              ; it is one byte long
                    bra       writeout        ; send it to the screen

* read the sector in lsn into inbuff and return the number of bytes
* read in Y. For a linked module the last read stops at the end of the
* module
seeksec             bsr       lsnseek         ; move to the sector in the file
                    leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; show the sector from its start
                    tst       <infile         ; is a module linked
                    beq       read256         ; branch if not to read a full sector
                    ldd       <lmodlen        ; get the length of the module
                    suba      <lsn+2          ; take off the pages before this sector
                    bne       read256         ; branch if a full page or more is left
                    tfr       d,y             ; read only what is left of the module
                    bra       readsome        ; go and read it

read256             ldy       #256            ; read a full sector
readsome            lda       <inpath         ; use the path of the file
                    os9       I$Read          ; read the sector
                    lbcs      error           ; branch if that failed
                    rts                       ; return with the byte count in Y

* read one character from standard input into the buffer at X. Errors
* are left to the caller, and the character is not stored if there is
* one
read1               clra                      ; use standard input
                    ldy       #1              ; read one character
                    os9       I$Read          ; get it without echo or editing
                    rts                       ; return with any error ignored by the callers

* move the file position to the sector in lsn. For a linked module the
* sector number counts from the start of the module
lsnseek             tst       <infile         ; is a module linked
                    bne       offchk          ; branch if so to work within the module
                    ldx       <lsn            ; get the high bytes of the sector number
                    lda       <lsn+2          ; get its low byte
                    clrb                      ; sector number times 256 is the file position
lsnseek1            tfr       d,u             ; put the low half of the position in U
                    lda       <inpath         ; use the path of the file
                    os9       I$Seek          ; move to the sector
                    lbcs      error           ; branch if that failed
                    ldu       <Usave          ; point at the data area again
lsnrts              rts                       ; return to the caller

* a module is linked. Report the end of the file if the sector is past
* its last page, otherwise add the position of the module in the file
offchk              ldd       <lmodlen        ; get the length of the module
                    subd      #1              ; find the position of its last byte
                    cmpa      <lsn+2          ; is the sector past the last page
                    bcc       offseek         ; branch if not
                    ldb       #E$EOF          ; report the end of the file
                    lbra      error           ; go and recover from it

offseek             ldd       <offset         ; get where the module starts in the file
                    adda      <lsn+2          ; add the pages before this sector
                    ldx       #0              ; the high half of the position is always zero
                    bra       lsnseek1        ; go and seek there

* show the whole sector: the sector number, the linked module, the
* output file, the column header and 16 rows of bytes
display             ldd       #$2020          ; first column of the top row
                    lbsr      movecurs        ; move there
                    leax      >lsntitle,pcr   ; point at the sector number title
                    lbsr      pstring         ; print it
                    bsr       clrline         ; erase the old number
                    lbsr      convert3        ; make the number in hexadecimal and decimal
                    leax      >i.o.buff,u     ; point at that text
                    lbsr      wrtlin1         ; print it
                    tst       <infile         ; is a module linked
                    beq       nolink          ; branch if not
                    lbsr      prntmod         ; show its name and offset
nolink              tst       <outpath        ; is an output file open
                    beq       noout           ; branch if not
                    lbsr      prntout         ; show its name
noout               ldd       #$2022          ; first column of row two
                    lbsr      movecurs        ; move there
                    leax      >revvid,pcr     ; point at the reverse video code
                    ldy       #2              ; it is two bytes long
                    lbsr      wrtlin2         ; turn reverse video on
                    leax      >header,pcr     ; point at the column numbers
                    lbsr      wrtlin1         ; print them
                    leax      >normvid,pcr    ; point at the normal video code
                    ldy       #2              ; it is two bytes long
                    lbsr      wrtlin2         ; turn reverse video off
disp                lbsr      dsplylin        ; show one row of 16 bytes
                    lda       <rownum         ; get the offset of that row
                    adda      #$10            ; step to the next row
                    sta       <rownum         ; save it
                    bne       disp            ; loop until all 16 rows are shown
                    leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; go back to its start

* on a raw disk check whether this is a sector of the allocation map.
* The map starts at sector one, and sector numbers above $FFFF are
* never in it
                    tst       <rawflg         ; is this a raw disk
                    beq       contin          ; branch if not as there is no map
                    tst       <lsn            ; look at the high byte of the sector number
                    bne       contin          ; branch if this is too far on to be the map
                    ldd       <lsn+1          ; get the rest of the sector number
                    cmpd      #1              ; the map starts at sector one
                    bcs       contin          ; branch if this is sector zero
                    cmpd      <mappags        ; is it past the end of the map
                    bhi       contin          ; branch if so

* find the first cluster or sector covered by this sector of the map.
* In cluster mode a map sector covers 2048 clusters. In sector mode it
* covers 2048 times DD.BIT sectors, which must fit in 16 bits
                    subd      #1              ; count the map sectors from zero
                    ldx       #8*256          ; bits in one sector of the map

                    tst       clustflg        ; are clusters being shown
                    bne       csf1            ; branch if so as each bit is one cluster
                    pshs      d               ; save the map sector number
                    ldd       <ddbit          ; get the sectors for each bit
                    lbsr      mulDbyX         ; multiply by the bits in a map sector
                    stu       <ddbitcalc      ; save the disk sectors covered by a map sector
                    tfr       u,x             ; use that as the multiplier below
                    puls      d               ; get back the map sector number

csf1                lbsr      mulDbyX         ; find the first cluster or sector covered
                    tfr       y,d             ; get the high half of the answer
                    stb       <newBAM         ; save the high byte of the start
                    stu       <newBAM+1       ; save the rest of the start

* find the first sector of the last bit, or the last cluster in
* cluster mode, and limit it to the size of the disk. FileLen holds
* bytes, so its top three bytes are the size in sectors
                    tst       clustflg        ; are clusters being shown
                    bne       csf2            ; branch if so
                    pshs      d               ; keep the high byte of the start
                    bsr       ddbitfix        ; get minus the sectors for each bit
                    addd      <ddbitcalc      ; find the distance to the last bit
                    leau      d,u             ; add it to the start
                    puls      d               ; get back the high byte
                    bra       csf3            ; go and check it against the disk size

csf2                leau      8*256-1,u       ; the last of the 2048 clusters
csf3                cmpu      <FileLen+1      ; is the end past the low part of the disk size
                    bls       notshort        ; branch if not
                    cmpb      <FileLen        ; is it below the high part of the disk size
                    bcs       notshort        ; branch if so
                    ldu       <FileLen+1      ; use the size of the disk in sectors instead
                    tst       clustflg        ; are clusters being shown
                    bne       csf4            ; branch if so
                    bsr       ddbitfix        ; get minus the sectors for each bit
                    leau      d,u             ; step back to the last bit
                    bra       csf5            ; go and get the high byte

csf4                leau      -1,u            ; step back to the last number

csf5                ldb       <FileLen        ; get the high byte of the disk size

* save the end of the range, copy both ends for printing and show them
notshort            stb       <nBAMstp        ; save the high byte of the end
                    stu       <nBAMstp+1      ; save the rest of the end
                    ldu       <Usave          ; point at the data area again
                    ldx       <newBAM         ; get the high part of the start
                    ldb       <newBAM+2       ; get the low byte of the start
                    stx       <BAMstart       ; show the range from there
                    stb       <BAMstart+2     ; save the low byte too
                    ldx       <nBAMstp        ; get the high part of the end
                    ldb       <nBAMstp+2      ; get the low byte of the end
                    stx       <BAMstop        ; show the range up to there
                    stb       <BAMstop+2      ; save the low byte too
                    lbsr      prntBAM         ; print the range
                    bra       moredisp        ; go and finish the display

* return minus the sectors for each map bit in D
ddbitfix            clra                      ; start from zero
                    clrb                      ; clear the low byte too
                    subd      <ddbit          ; take off the sectors for each bit
                    rts                       ; return it in D

* this is not a map sector, so erase the map line. Then show the
* expert mode marker if that mode is on
contin              ldd       #$2034          ; first column of row 20
                    lbsr      movecurs        ; move there
                    lbsr      clrline         ; erase any allocation map range
moredisp            tst       <xprtflag       ; is expert mode on
                    lbeq      lsnrts          ; return if not
                    ldd       #$5933          ; column 57 of row 19
                    lbsr      movecurs        ; move there
                    leax      >xprtmess,pcr   ; point at the expert mode marker
                    lbra      pstring         ; print it and return

* make the text of the sector number in i.o.buff, in hexadecimal and
* then as up to eight decimal digits, ending with a carriage return.
* Leading zeros are dropped but at least two digits are shown. lsn is
* used up by the conversion and put back from oldlsn
convert3            ldd       <lsn            ; get the high bytes of the sector number
                    com       <zeroflag       ; suppress leading zeros
                    leay      >i.o.buff,u     ; build the text in the text buffer
                    bsr       convert1        ; convert the high byte
                    tfr       b,a             ; get the middle byte
                    bsr       convert1        ; convert it
                    clr       <zeroflag       ; always show both digits of the low byte
                    lda       <lsn+2          ; get the low byte
                    bsr       convert1        ; convert it
                    ldd       #C$SPAC*256+C$SPAC ; two spaces
                    std       ,y++            ; put them between the two numbers
                    ldd       #8              ; eight digits to make and a digit of zero
                    pshs      b,a             ; save the digit and the digit counter
                    com       <zeroflag       ; suppress leading zeros again
                    leax      >decimals,pcr   ; point at the powers of ten

* make one decimal digit by taking the power of ten at X off the
* number until it goes below zero, then adding it back once. The digit
* is at the top of the stack with the count of digits left under it
initsub1            clr       ,s              ; start this digit at zero
subdec1             ldd       <lsn+1          ; get the low bytes of the number
                    subd      $01,x           ; take off the low bytes of the power
                    pshs      cc              ; save the borrow
                    std       <lsn+1          ; save what is left
                    lda       <lsn            ; get the high byte
                    clrb                      ; assume the power still goes
                    suba      ,x              ; take off the high byte of the power
                    bcc       LSBorrow        ; branch if it did not go below zero
                    incb                      ; note that the power was too big
LSBorrow            puls      cc              ; get back the borrow from the low bytes
                    bcc       savemsb         ; branch if there was none
                    suba      #$01            ; take the borrow off the high byte
savemsb             sta       <lsn            ; save the high byte
                    bcc       chekenuf        ; branch if it did not go below zero
                    incb                      ; note that the power was too big
chekenuf            tstb                      ; was the power too big
                    bne       enufsub1        ; branch if so as the digit is known
                    inc       ,s              ; count one more in this digit
                    bra       subdec1         ; take the power off again

enufsub1            ldd       <lsn+1          ; get the low bytes of the number
                    addd      1,x             ; add back the power taken once too often
                    std       <lsn+1          ; save the low bytes
                    lda       <lsn            ; get the high byte
                    bcc       addmsb          ; branch if there was no carry
                    inca                      ; add the carry
addmsb              adda      ,x              ; add back the high byte of the power
                    sta       <lsn            ; save the high byte
                    leax      3,x             ; move to the next power of ten
                    bsr       decascii        ; add the digit to the text
                    dec       $01,s           ; count the digit
                    beq       getCR           ; branch if that was the last
                    lda       1,s             ; get the number of digits left
                    cmpa      #2              ; are only two left
                    bne       initsub1        ; branch if not
                    clr       <zeroflag       ; always show the last two digits
                    bra       initsub1        ; make the next digit

getCR               lda       #C$CR           ; end the line
                    sta       ,y              ; store it after the digits
                    ldd       <oldlsn+1       ; get the sector number saved by the last read
                    std       <lsn+1          ; put it back as the conversion used it up
                    lda       <oldlsn         ; get its first byte
                    sta       <lsn            ; put that back too
                    puls      d,pc            ; drop the digit and counter and return

* add the byte in A to the text at Y as two hexadecimal digits. Y
* moves past them. A leading zero is dropped while zeroflag is set
convert1            pshs      a               ; save the byte
                    lsra                      ; bring the high digit down
                    lsra                      ; second bit
                    lsra                      ; third bit
                    lsra                      ; fourth bit
                    bsr       objasc          ; add the high digit to the text
                    puls      a               ; get back the byte
                    anda      #$0F            ; keep the low digit
                    bsr       objasc          ; add it to the text
                    rts                       ; return to the caller

* add the digit in A to the text at Y. asciify does the same for a
* decimal digit
objasc              cmpa      #9              ; is it a decimal digit
                    ble       asciify         ; branch if so
                    adda      #$07            ; skip the characters between nine and A
asciify             adda      #'0             ; make it a character
                    sta       ,y+             ; add it to the text
                    tst       <zeroflag       ; are leading zeros suppressed
                    beq       convdone        ; branch if not
                    cmpa      #'0             ; is it a zero
                    beq       suppres0        ; branch if so to drop it
                    clr       <zeroflag       ; show every digit from now on
convdone            rts                       ; return to the caller

suppres0            leay      -$01,y          ; step back over the zero
                    rts                       ; return to the caller

* add the decimal digit on the stack to the text at Y. The digit is
* just above the return address
decascii            pshs      a               ; save A
                    lda       $03,s           ; get the digit from above the return address
                    bsr       asciify         ; add it to the text
                    puls      pc,a            ; get back A and return

* build and display one row of the sector dump: the row offset in
* reverse video, up to 16 bytes in hexadecimal, then the same bytes as
* characters. rownum holds the offset and buffptr the data, which is
* left at the next row. The last row of a short sector is padded with
* spaces, rownum is set to $F0 so that the caller stops, and the
* screen below is erased
dsplylin            leay      >i.o.buff,u     ; build the row at the start of the buffer
                    leax      >revvid,pcr     ; point at the reverse video code
                    lbsr      transfer        ; show the row number in reverse video
                    lda       <seclen+1       ; get the bytes held in a short sector
                    beq       notlast         ; branch if the sector is a full 256 bytes
                    anda      #$F0            ; keep only the row the data ends in
                    cmpa      <rownum         ; is this that row
                    bne       notlast         ; branch if not
                    lda       #$FF            ; flag the last row of a short sector
                    sta       <lastflag       ; remember it while the row is built
notlast             lda       <rownum         ; get the offset of the row within the sector
                    bsr       convert1        ; add it as two hexadecimal digits
                    lda       #':             ; separate it from the data with a colon
                    sta       ,y+             ; add the colon to the row
                    leax      >normvid,pcr    ; point at the normal video code
                    bsr       transfer        ; go back to normal video for the data
                    ldd       #$2020          ; two spaces before the first byte
                    std       ,y++            ; add them to the row
                    ldx       <buffptr        ; point at the data for this row
                    ldb       #$10            ; a full row holds 16 bytes
                    tst       <lastflag       ; is this the last row of a short sector
                    beq       cnvtbyt         ; branch if not
                    ldb       <seclen+1       ; get the bytes held in the sector
                    andb      #$0F            ; keep the number that fall in this row
                    beq       noline          ; branch if the data ended with the row above
                    pshs      b               ; save the number of bytes in the row
cnvtbyt             lda       ,x+             ; get the next data byte
                    bsr       convert1        ; add it as two hexadecimal digits
                    lda       #C$SPAC         ; follow it with a space
                    sta       ,y+             ; add the space to the row
                    decb                      ; count the byte
                    bne       cnvtbyt         ; loop until the row is done
                    tst       <lastflag       ; is this the last row of a short sector
                    beq       addspc2         ; branch if not as no padding is needed
                    ldd       #$310           ; three columns for each of the 16 bytes
                    subb      ,s              ; work out how many bytes are missing
                    mul                       ; work out the columns they would have used
                    lda       #C$SPAC         ; pad with spaces
addspc1             sta       ,y+             ; add a space to the row
                    decb                      ; count the column
                    bne       addspc1         ; loop until the character column is reached
addspc2             ldb       #C$SPAC         ; pair the space already in A with another
                    std       ,y++            ; add two spaces before the characters
                    sta       ,y+             ; and a third
                    ldx       <buffptr        ; go back to the first byte of the row
                    asrb                      ; halve the space code to get a count of 16
                    tst       <lastflag       ; is this the last row of a short sector
                    beq       ascichar        ; branch if not
                    ldb       ,s              ; get the number of bytes in the row instead
ascichar            lda       ,x+             ; get the next data byte
                    anda      #$7F            ; ignore the high bit
                    cmpa      #C$SPAC         ; is it a control character
                    bcc       printabl        ; branch if it can be printed
notascii            lda       #C$PERD         ; show a full stop in its place
printabl            sta       ,y+             ; add the character to the row
                    decb                      ; count the character
                    bne       ascichar        ; loop until the row is done
                    stx       <buffptr        ; leave the pointer at the data for the next row
                    tst       <lastflag       ; is this the last row of a short sector
                    beq       addCR           ; branch if not
                    ldb       #$10            ; a full row holds 16 characters
                    subb      ,s+             ; work out how many are missing and drop the count
                    lda       #C$SPAC         ; pad with spaces
addspc3             sta       ,y+             ; add a space to the row
                    decb                      ; count the column
                    bne       addspc3         ; loop until the row is full width
                    lda       #$F0            ; make this the last row the caller asks for
                    sta       <rownum         ; set the row number to match
                    bsr       addCR           ; finish the row and display it
resetlst            clr       <lastflag       ; forget the short row for the next display
                    leax      >erasescr,pcr   ; point at the code to erase to the end of the screen
                    ldy       #1              ; it is one byte long
                    lbra      writeout        ; clear any old rows below and return

* end the row at Y with a carriage return and display the buffer
addCR               lda       #C$CR           ; end the row with a carriage return
                    sta       ,y              ; add it without moving on
                    leax      >i.o.buff,u     ; point at the finished row
                    lbra      wrtlin1         ; display it and return

* copy the zero terminated string at X to Y. Y ends past the copied
* text and the zero is not copied
transfer            lda       ,x+             ; get the next byte of the string
                    beq       trandone        ; branch if at the terminating zero
                    sta       ,y+             ; add it to the buffer
                    bra       transfer        ; go back for another

trandone            rts                       ; return with Y past the copied text

* the data ended exactly at the row above, so there is nothing to show
* on this row. End the display and erase the rest of the screen
noline              lda       #$F0            ; make this the last row the caller asks for
                    sta       <rownum         ; set the row number to match
                    bra       resetlst        ; erase the unused rows and return

* up arrow command: move to the next sector of the file. Running off
* the end gives an end of file error, which puts the old sector number
* back
nxtsec              ldd       <lsn+1          ; get the low 16 bits of the sector number
                    addd      #1              ; move on one sector
                    std       <lsn+1          ; save the new low bits
                    bne       readsec         ; branch if they did not wrap
                    inc       <lsn            ; carry into the high byte
readsec             lbra      readloop        ; read and display the sector

* down arrow command: move to the previous sector, unless already at
* sector zero
prevsec             ldd       <lsn+1          ; get the low 16 bits of the sector number
                    bne       notfirst        ; branch if there is a sector before this one
                    tst       <lsn            ; is the high byte zero as well
                    lbeq      getcmd          ; ignore the key at sector zero
notfirst            subd      #1              ; move back one sector
                    std       <lsn+1          ; save the new low bits
                    cmpd      #$FFFF          ; did they wrap below zero
                    bne       readsec         ; branch if not
                    dec       <lsn            ; borrow from the high byte
                    bra       readsec         ; read and display the sector

* S command: ask for a sector number in hexadecimal and go to it
changLSN            lbsr      movecmd         ; move to the command line
                    leax      sect,pcr        ; point at the sector prompt
                    lbsr      pstring         ; display it
                    ldy       #7              ; allow six digits and a carriage return
                    bsr       MakeHex         ; read the sector number
                    bcs       BadLSN          ; branch if it was refused
                    ldd       <HexBuff+2      ; get the low 16 bits of the number
                    std       <lsn+1          ; make them the current sector
                    lda       <HexBuff+1      ; get the high byte of the number
                    sta       <lsn            ; set that as well
                    lbra      readloop        ; read and display the sector

* meant to ask again after a bad number, but never reached because
* MakeHex does not return with carry set
BadLSN              lbsr      beep            ; sound the bell
                    bra       changLSN        ; ask for the number again

* read a hexadecimal number from the keyboard. Y holds the most
* characters to read, including the carriage return. The value is left
* in HexBuff as four bytes, high byte first, and carry is clear. An
* empty line or a bad digit does not return to the caller: the return
* address is dropped and the current sector is read and displayed
* again
MakeHex             pshs      y               ; save the number of characters to read
                    clr       <echobyte       ; start from a known value
                    com       <echobyte       ; make the echo flag nonzero
                    lbsr      echo            ; turn echo on for typing
                    puls      y               ; recover the number of characters to read
                    leax      >i.o.buff,u     ; point at the input buffer
                    lbsr      readlin         ; read the digits
                    clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off again
                    leay      -$01,y          ; leave the carriage return out of the count
                    beq       ExitHex         ; branch if nothing was typed
                    tfr       y,d             ; put the digit count in B
CheckHex            lda       ,x+             ; get the next character
                    bsr       hexdigit        ; check that it is a hexadecimal digit
                    bcs       invalid         ; branch if not
                    decb                      ; count the digit
                    bne       CheckHex        ; loop until every digit is checked
                    sty       <HexBuff        ; save the digit count

* convert the digits in pairs from the last to the first, stacking
* each byte
getascii            lda       #'0             ; assume a leading zero for an odd digit
                    ldb       ,-x             ; get the low digit of the pair working backward
                    leay      -1,y            ; count it
                    beq       convrt2         ; branch if there is no high digit
                    lda       ,-x             ; get the high digit of the pair
                    leay      -1,y            ; count it
convrt2             bsr       asciihex        ; convert the pair to a byte
                    pshs      b               ; stack the byte so the highest ends up on top
                    cmpy      #0              ; are there any digits left
                    bne       getascii        ; branch if so

* clear the high bytes of HexBuff that were not typed, then pull the
* stacked bytes in after them
                    ldb       <HexBuff+1      ; get the digit count again
                    incb                      ; round an odd count up
                    lsrb                      ; halve it to get the number of bytes
                    clra                      ; a zero for the unused high bytes
                    leax      <HexBuff,u      ; point at the four byte result
                    cmpb      #4              ; are all four bytes on the stack
                    beq       hexstack        ; branch if so
                    sta       ,x+             ; clear the highest byte
                    cmpb      #3              ; are there three bytes
                    beq       hexstack        ; branch if so
                    sta       ,x+             ; clear the second byte
                    cmpb      #2              ; are there two bytes
                    beq       hexstack        ; branch if so
                    sta       ,x+             ; clear the third byte
hexstack            puls      a               ; get the next byte from the highest down
                    sta       ,x+             ; add it to the result
                    decb                      ; count the byte
                    bne       hexstack        ; loop until all are stored
                    clrb                      ; clear carry to report success
                    rts                       ; return with the number in the result buffer

* abandon the command after a bad digit or an empty line
invalid             lbsr      beep            ; sound the bell for a bad digit
ExitHex             leas      2,s             ; drop the return address to abandon the command
                    lbra      readloop        ; read and display the current sector again

* check that the character in A is a hexadecimal digit in either case.
* Carry is clear if it is and set if not. A is not preserved
hexdigit            cmpa      #'0             ; is it below the digits
                    bcs       nothex          ; branch if so
                    cmpa      #'9             ; is it a decimal digit
                    bls       ishex           ; branch if so
                    anda      #$5F            ; change lowercase to uppercase
                    cmpa      #'F             ; is it past the letter F
                    bhi       nothex          ; branch if so
                    cmpa      #'A             ; is it below the letter A
                    bcs       nothex          ; branch if so
ishex               clra                      ; clear carry for a valid digit
                    rts                       ; return with A cleared

nothex              coma                      ; set carry for a bad digit
                    rts                       ; return with carry set

* convert two hexadecimal digits to a byte. A holds the high digit and
* B the low digit as characters, already known to be valid. The byte
* is returned in B
asciihex            bsr       hexnib          ; convert the low digit
                    pshs      b               ; save its value
                    tfr       a,b             ; move the high digit into place
                    bsr       hexnib          ; convert it as well
                    lslb                      ; shift the high digit
                    lslb                      ; into the top
                    lslb                      ; four bits
                    lslb                      ; of the byte
                    orb       ,s+             ; merge the low digit and drop it from the stack
                    rts                       ; return with the byte in B

* convert the valid hexadecimal digit in B from a character to its
* value
hexnib              subb      #'0             ; take off the code for zero
                    cmpb      #9              ; was it a decimal digit
                    bls       nowhex          ; branch if so
                    andb      #$5F            ; change lowercase to uppercase
                    subb      #$07            ; bring the letters down to 10 through 15
nowhex              rts                       ; return with the value in B

* Z command: fill the whole sector buffer with one byte, typed as two
* hexadecimal digits or as a character. The break key switches between
* the two. The disk is not changed until the sector is written, which
* expert mode does at the next command
zap                 clr       <echobyte       ; start from a known value
                    com       <echobyte       ; make the echo flag nonzero
                    lbsr      echo            ; turn echo on for typing
                    lbsr      movecmd         ; move to the command line
                    lbsr      clrline         ; clear what was there
                    leax      >zaprompt,pcr   ; point at the zap prompt
                    lbsr      pstring         ; display it
                    tst       <hexascii       ; which input mode is in use
                    bne       zapascii        ; branch if it is characters
                    leax      >byte,pcr       ; point at the byte prompt
                    lbsr      pstring         ; display it
                    ldy       #3              ; allow two digits and a carriage return
                    bsr       zapread         ; read the digits
                    bsr       hexobjct        ; convert them to a byte
                    bcs       exitzap         ; leave without zapping if they are not valid
zapstart            leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; display it from the start
                    clrb                      ; count 256 bytes
zapbuff             sta       ,x+             ; store the fill byte
                    decb                      ; count it
                    bne       zapbuff         ; loop until the buffer is full
                    clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off again
                    inc       <wrtflag        ; flag the sector as changed for expert mode
                    lbra      disploop        ; display the changed sector

* read a line of up to Y characters for the zap command. X returns
* pointing at the text. The break key drops the return address,
* switches the input mode and starts the command again
zapread             clra                      ; read from standard input
                    leax      >i.o.buff,u     ; point at the input buffer
                    os9       I$ReadLn        ; read the line
                    bcs       cheksig1        ; branch if that failed
                    rts                       ; return with X at the text

cheksig1            cmpb      #S$Abort        ; was it the break key
                    lbne      error           ; branch if it was any other error
                    com       <hexascii       ; switch between byte and character input
                    leas      2,s             ; drop the return address to the zap command
                    bra       zap             ; prompt again in the new mode

* turn echo off and go back to the command prompt. Also the way out
* for other commands and for quiet errors
exitzap             clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off again
                    lbra      getcmd          ; go back to the command prompt

* take the fill byte as a single character. A control character,
* including a lone carriage return, leaves without zapping
zapascii            leax      >char,pcr       ; point at the character prompt
                    lbsr      pstring         ; display it
                    ldy       #2              ; allow one character and a carriage return
                    bsr       zapread         ; read the character
                    lda       ,x              ; get the character to fill with
                    cmpa      #C$SPAC         ; is it a control character
                    bcs       exitzap         ; leave without zapping if so
                    bra       zapstart        ; fill the sector with it

* convert two hexadecimal characters at X to a byte in A. X moves past
* the characters read. Carry is set if either is not a valid digit
hexobjct            bsr       cnvrtnib        ; convert the high digit
                    bcs       badrts          ; branch if it is not valid
                    tfr       a,b             ; keep it in B
                    bsr       cnvrtnib        ; convert the low digit
                    bcs       badrts          ; branch if it is not valid
                    lslb                      ; shift the high digit
                    lslb                      ; into the top
                    lslb                      ; four bits
                    lslb                      ; of the byte
                    pshs      b               ; put it where it can be merged
                    ora       ,s+             ; combine the digits into one byte
                    bra       goodhex         ; return the byte with carry clear

* convert the hexadecimal character at X to its value in A, moving X
* on by one. Carry is set if it is not a valid digit
cnvrtnib            bsr       isithex         ; get a digit and check it
                    bcs       badrts          ; branch if it is not valid
                    bra       cnvrthex        ; change it to its value

* get the character at X in A, moving X on by one, and check that it
* is a hexadecimal digit. Letters return in uppercase. Carry is set if
* it is not valid
isithex             lda       ,x+             ; get the next character
                    cmpa      #'0             ; is it below the digits
                    bcs       badhex          ; branch if so
                    cmpa      #'9             ; is it a decimal digit
                    bls       goodhex         ; branch if so
                    anda      #$5F            ; change lowercase to uppercase
                    cmpa      #'A             ; is it below the letter A
                    bcs       badhex          ; branch if so
                    cmpa      #'F             ; is it past the letter F
                    bhi       badhex          ; branch if so
goodhex             andcc     #$FE            ; clear carry for a valid result
                    rts                       ; return with it in A

badhex              orcc      #1              ; set carry for a bad digit
badrts              rts                       ; return with carry set

* convert the valid uppercase hexadecimal digit in A to its value,
* returning with carry clear
cnvrthex            suba      #'0             ; take off the code for zero
                    cmpa      #9              ; was it a decimal digit
                    bls       nowobjct        ; branch if so
                    suba      #7              ; bring the letters down to 10 through 15
nowobjct            bra       goodhex         ; return the value with carry clear

* W command: write the current sector back to the disk after asking
* for confirmation. Not used in expert mode, where changed sectors are
* written automatically
writesec            tst       <xprtflag       ; is expert mode on
                    lbne      getcmd          ; ignore the key if so as writes are automatic
                    bsr       rusure          ; ask for confirmation
                    lbne      getcmd          ; go back to the prompt unless the answer is yes
                    lbsr      movecmd         ; move to the command line
                    lbsr      clrline         ; clear the question
                    lbsr      movecmd         ; move back to the start of the line
                    leax      >writing,pcr    ; point at the writing message
                    lbsr      pstring         ; display it

* write the current sector. In expert mode this is called as a
* subroutine before the next command runs, and it clears the pending
* write. Otherwise it ends the W command and goes back to the prompt
xprtwrt             lbsr      lsnseek         ; seek to the start of the sector
                    lda       <inpath         ; write to the file being edited
                    lbsr      write100        ; write as many bytes as were read
                    tst       <xprtflag       ; was this an expert mode write
                    beq       opendone        ; branch if not
                    clr       <wrtflag        ; the change is now on the disk
                    rts                       ; return to run the command that was typed

* ask whether the user is sure and read one key. The zero flag is set
* if the answer is Y in either case. Entering at rusure10 asks at the
* current cursor position
rusure              lbsr      movecmd         ; move to the command line
rusure10            clr       <echobyte       ; start from a known value
                    com       <echobyte       ; make the echo flag nonzero
                    lbsr      echo            ; turn echo on for the answer
                    leax      >sure,pcr       ; point at the question
                    lbsr      pstring         ; display it
                    lbsr      clrline         ; clear the rest of the line
                    leax      >i.o.buff,u     ; point at the input buffer
                    lbsr      read1           ; read a one character answer
                    clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off again
                    lda       ,x              ; get the answer
                    anda      #$5F            ; change lowercase to uppercase
                    cmpa      #'Y             ; is it yes
                    rts                       ; return with the zero flag set for yes

* O command: ask for a pathname and create the output file used by the
* append command. Ignored if a file is already open. An empty line
* goes back to the prompt
openout             tst       <outpath        ; is an output file already open
                    bne       opendone        ; ignore the key if so
                    clr       <echobyte       ; start from a known value
                    com       <echobyte       ; make the echo flag nonzero
                    lbsr      echo            ; turn echo on for typing
                    lbsr      movecmd         ; move to the command line
                    leax      >out$,pcr       ; point at the output file prompt
                    lbsr      pstring         ; display it
                    lbsr      clrline         ; clear the rest of the line
                    leax      >i.o.buff,u     ; point at the input buffer
                    ldy       #30             ; allow 29 characters and a carriage return
                    lbsr      readlin         ; read the pathname
                    clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off again
                    cmpy      #1              ; was only a carriage return typed
                    beq       opendone        ; go back to the prompt if so
                    pshs      x               ; save the start of the pathname
                    leay      <outfile,u      ; point at the saved copy of the name
savname             lda       ,x+             ; get the next character of the name
                    sta       ,y+             ; copy it for the display
                    cmpa      #C$SPAC         ; is it a space or a control character
                    bhi       savname         ; loop until one ends the name
                    lda       #C$CR           ; end the copy with a carriage return
                    sta       -1,y            ; put it over the character that ended the name
                    puls      x               ; recover the start of the pathname
                    lda       #WRITE.         ; open the new file for writing
                    ldb       #PREAD.+UPDAT.  ; owner can read and write and the public can read
                    os9       I$Create        ; create the output file
                    bcs       error           ; branch if that failed
                    sta       <outpath        ; save the path number
                    bsr       prntout         ; show the name at the top of the screen
opendone            lbra      getcmd          ; go back to the command prompt

* show the output file label and name on the second line of the screen
prntout             ldd       #$3021          ; column 16 of the second screen line
                    lbsr      movecurs        ; move the cursor there
                    leax      >out$,pcr       ; point at the output file label
                    lbsr      pstring         ; display it
                    leax      <outfile,u      ; point at the saved name
                    lbra      wrtlin1         ; display it and return

* write the current sector to the path in A, using only the number of
* bytes that were read
write100            leax      >inbuff,u       ; point at the sector buffer
                    ldy       <seclen         ; write only the bytes that were read
                    os9       I$Write         ; write to the path in A
                    bcs       error           ; branch if that failed
                    rts                       ; return to the caller

* C command: close the output file and erase its name from the screen
closeout            lda       <outpath        ; get the output path
                    beq       opendone        ; ignore the key if no file is open
                    os9       I$Close         ; close the output file
                    bcs       error           ; branch if that failed
                    ldd       #$3021          ; column 16 of the second screen line
                    lbsr      movecurs        ; move the cursor there
                    lbsr      clrline         ; erase the output file name
                    clr       <outpath        ; mark the output file as closed
closed              bra       opendone        ; go back to the command prompt

* A command: append the current sector to the output file and move on
* to the next one. At the end of the file the same sector stays on
* display
append              lda       <outpath        ; get the output path
                    beq       closed          ; ignore the key if no file is open
                    bsr       write100        ; add the current sector to the file
                    lbra      nxtsec          ; move on to the next sector

* common error handler, entered with the error code in B. It goes back
* to the last sector read and resets the stack, so it can be reached
* from any depth. The break key and end of file return quietly to the
* prompt. Shift and break also cancels a pending expert mode write
error               pshs      b               ; save the error code
                    clr       <SgnlCode       ; forget any signal that was caught
                    ldd       <oldlsn         ; get the high bits of the last sector read
                    std       <lsn            ; go back to that sector
                    lda       <oldlsn+2       ; get its low byte
                    sta       <lsn+2          ; restore that as well
                    puls      b               ; recover the error code
                    lds       <Ssave          ; drop everything stacked since startup
                    cmpb      #S$Abort        ; was it the break key
                    beq       error2          ; return quietly to the prompt if so
                    cmpb      #S$Intrpt       ; was it shift and break
                    bne       eofchk          ; branch if not
                    clr       <wrtflag        ; cancel the pending expert mode write
                    bra       error2          ; return quietly to the prompt

eofchk              cmpb      #E$EOF          ; was it the end of the file
                    bne       truerr          ; branch if it is an error to report
error2              lbra      exitzap         ; turn echo off and go back to the prompt

truerr              cmpb      #E$BMID         ; was it a bad module identifier
                    bne       othererr        ; branch if not

* if a module is linked, a bad module identifier error must come from
* verifying modules and is reported in the usual way. Otherwise it
* comes from linking to a module or listing the names, and the screen
* needs clearing afterward
                    tst       <infile         ; is a module linked
                    bne       othererr        ; branch if so as this came from verifying
                    bsr       prterr          ; report the error
                    leax      >cls,pcr        ; point at the clear screen code
                    ldy       #1              ; it is one byte long
                    lbsr      writeout        ; clear the output of the link or list
                    lbra      disploop        ; display the sector again

* report any other error on the command line
othererr            pshs      b               ; save the error code
                    lbsr      movecmd         ; move to the command line
                    lbsr      clrline         ; clear what was there
                    puls      b               ; recover the error code
                    bsr       prterr          ; report the error
                    lbra      getcmd          ; go back to the command prompt

* print the message for the error code in B, then wait for a key
prterr              lda       #$02            ; standard error path
                    os9       F$PErr          ; print the message for the error in B
                    clr       <echobyte       ; set the echo flag to off
                    lbsr      echo            ; turn echo off for the key press
                    leax      >i.o.buff,u     ; point at the input buffer
                    lbra      read1           ; wait for a key and return

* show how to use the program when it is started without a pathname
hints               lda       #2              ; write to standard error
                    leax      >usemess,pcr    ; point at the usage message
                    ldy       #$78            ; the most characters to write
                    lbsr      wrtlin2         ; write it up to the carriage return
                    clrb                      ; exit with no error
                    bra       bye             ; leave the program

* leave the editor after asking for confirmation, with the terminal
* echo as it was found. bye is also the exit for a failed open, with
* the error code in B
quit                lbsr      rusure          ; ask before leaving
                    lbne      getcmd          ; back to the command prompt unless the answer was yes
                    lbsr      clrscr          ; leave a clean screen behind
                    lda       <oldecho        ; get the echo setting found at startup
                    sta       <echobyte       ; make it the one to set
                    lbsr      echo            ; put the terminal echo back
                    clrb                      ; report success
bye                 os9       F$Exit          ; exit with the status in B

* edit the displayed sector in memory. The cursor starts on the first
* byte. BREAK switches between the hexadecimal and text dumps, the
* arrow keys move about and wrap round, and ENTER goes back to the
* command prompt. Screen rows and columns are held as cursor codes,
* which are the position plus $20
edit                lbsr      movecmd         ; move to the command line
                    leax      >edprompt,pcr   ; point at the edit mode prompt
                    lbsr      pstring         ; print it

* go to the first byte of the sector. The other moves come here too
* when they run off the end
topleft             leax      >inbuff,u       ; point at the start of the sector buffer
                    stx       <edbufptr       ; make its first byte the one being edited
                    lda       #1              ; positions in the sector count from one
                    sta       <edpos          ; start at the first position
                    lda       #$23            ; screen row of the first line of the dump
                    sta       <rownum         ; make it the current row
                    lda       #$25            ; screen column of the first hexadecimal byte
                    sta       <hexcol         ; make it the current hexadecimal column
                    lda       #$58            ; screen column of the first text character
                    sta       <asciicol       ; make it the current text column

* highlight the current byte then wait for a key. The byte is
* described by edbufptr, edpos which counts from 1 and wraps to 0 for
* the 256th byte, rownum, hexcol and asciicol
revbyte             lbsr      revdisp         ; turn on reverse video
                    lbsr      eddisply        ; show the current byte highlighted in both dumps
edinput             lda       <hexcol         ; assume the cursor goes on the hexadecimal dump
                    ldb       <rownum         ; get the current row
                    tst       <hexascii       ; editing in hexadecimal or in text
                    beq       hexin           ; branch if hexadecimal
                    lda       <asciicol       ; put the cursor on the text dump instead
hexin               tst       <rawflg         ; is this a whole disk
                    lbeq      edcont          ; branch if not as only a disk has an allocation map

* the rest of this part is for the disk allocation map only, which is
* sectors 1 to mappags of a whole disk. Work out which clusters or
* sectors the current map byte stands for and show them, with its
* eight bits, on the status line. The cursor position stays on the
* stack
                    ldx       <lsn+1          ; get the low word of the sector number
                    cmpx      #$0001          ; the map starts at sector one
                    lbcs      edcont          ; branch if this is sector zero
                    cmpx      <mappags        ; compare with the last sector of the map
                    lbhi      edcont          ; branch if past the map
                    pshs      b,a             ; save the cursor position
                    ldx       <newBAM         ; get the first cluster or sector this map page covers
                    ldb       <newBAM+2       ; and its low byte
                    stx       <BAMstart       ; start the range from there
                    stb       <BAMstart+2     ; and its low byte
                    ldx       <nBAMstp        ; get the last cluster or sector this map page covers
                    ldb       <nBAMstp+2      ; and its low byte
                    stx       <BAMstop        ; end the range there for now
                    stb       <BAMstop+2      ; and its low byte
                    clra                      ; clear the high byte
                    ldb       <rownum         ; get the current row
                    subb      #$23            ; make it count from zero
                    lda       #$10            ; sixteen bytes are shown on a row
                    mul                       ; get the offset of the start of the row
                    pshs      b,a             ; save it
                    clra                      ; clear the high byte for the column
                    ldb       <hexcol         ; get the current hexadecimal column
                    subb      #$25            ; make it count from the first byte
                    beq       hexin2          ; branch if on the first byte of the row
                    tfr       d,x             ; pass the column as the number to divide
                    ldd       #$0003          ; each byte takes three columns
                    lbsr      divXbyD         ; divide to get the byte number in the row
                    tfr       x,d             ; move the quotient to D
hexin2              addd      ,s++            ; add the row to get the byte offset in the sector

* D is the offset of the byte in the sector. In the last map sector
* only the bytes counted by the low byte of DD.MAP are in use, and a
* count of zero means that all 256 are
                    ldx       <lsn+1          ; get the sector number again
                    cmpx      <mappags        ; is this the last sector of the map
                    bcs       hexin3          ; branch if not as every byte is then in use
                    pshs      b,a             ; save the byte offset
                    ldd       <ddmap          ; get the size of the map in bytes
                    clra                      ; keep the bytes used in its last sector
                    tfr       d,x             ; move that count to X
                    puls      b,a             ; recover the byte offset
                    leax      -$01,x          ; make it the offset of the last byte used
                    pshs      x               ; put it on the stack to compare
                    cmpd      ,s++            ; is the current byte past the end of the map
                    bhi       hexin4          ; branch if so

* find the first and last cluster or sector for the byte. In sector
* mode each bit stands for DD.BIT sectors, and the end shown is the
* first sector of the last cluster. U is lost to the multiply routine
hexin3              ldx       #$0008          ; each map byte holds eight bits
                    tst       clustflg        ; counting in clusters or in sectors
                    bne       csf6            ; branch if in clusters as each bit is one cluster
                    pshs      d               ; save the byte offset
                    ldd       ddbit           ; get the number of sectors for each bit
                    lbsr      mulDbyX         ; multiply to get the sectors for each map byte
                    tfr       u,x             ; use that as the multiplier
                    puls      d               ; recover the byte offset
csf6                lbsr      mulDbyX         ; get the distance from the start of the page
                    tfr       u,d             ; move the low word to D
                    addd      <BAMstart+1     ; add the start of the page
                    std       <BAMstart+1     ; save the first cluster or sector of this byte
                    tst       clustflg        ; counting in clusters or in sectors
                    bne       csf7            ; branch if in clusters
                    pshs      d               ; save the first sector
                    ldx       #7              ; the last bit is seven clusters further on
                    ldd       ddbit           ; get the number of sectors for each bit
                    lbsr      mulDbyX         ; multiply to get the distance to the last cluster
                    tfr       u,d             ; move the low word to D
                    addd      ,s++            ; add the first sector
                    bra       csf8            ; go and check it against the end of the page

csf7                addd      #$0007          ; the last bit is seven clusters further on
csf8                cmpd      <nBAMstp+1      ; is that past the end of the page
                    bls       hexin5          ; branch if not
                    ldd       <nBAMstp+1      ; stop at the end of the page instead
hexin5              std       <BAMstop+1      ; save the last cluster or sector of this byte
                    bra       hexin6          ; go and show the range

* the byte is past the end of the map so it has no range
hexin4              clr       <BAMstop        ; a range ending at zero means there is none
                    clr       <BAMstop+1      ; clear the middle byte
                    clr       <BAMstop+2      ; clear the low byte
hexin6              ldu       <Usave          ; recover the data area pointer the multiply changed
                    lbsr      normdisp        ; print the status line in normal video
                    tst       <BAMstop+2      ; is the low byte of the end zero
                    bne       prtbmess        ; branch if not as there is a range to show
                    tst       <BAMstop+1      ; is the middle byte zero
                    bne       prtbmess        ; branch if not
                    tst       <BAMstop        ; is the high byte zero
                    bne       prtbmess        ; branch if not
                    ldd       #$2034          ; position of the allocation map line
                    lbsr      movecurs        ; move the cursor there
                    lbsr      clrline         ; erase the line as this byte maps nothing
                    bra       hexin7          ; go back to the byte being edited

* show the range, then the byte as eight binary digits
prtbmess            lbsr      prntBAM         ; show the range this byte covers
                    ldd       #$4934          ; position of the bits display
                    lbsr      movecurs        ; move the cursor there
                    leax      >BITmess,pcr    ; point at the bits label
                    lbsr      pstring         ; print it
                    leax      >bitdigits,u    ; point at the buffer for the eight digits
                    lda       [<edbufptr,u]   ; get the byte being edited
                    ldb       #8              ; count eight bits
                    pshs      x,a             ; save the buffer pointer and the byte on the stack
bmess2              lsl       ,s              ; shift the next bit into carry
                    bcs       bmess3          ; branch if it is set
                    lda       #'0             ; show a clear bit as zero
                    bra       bmess4          ; go and store it

bmess3              lda       #'1             ; show a set bit as one
bmess4              sta       ,x+             ; add the digit to the buffer
                    decb                      ; count the bit
                    bne       bmess2          ; loop until all eight are done
                    puls      x,a             ; recover the buffer pointer and drop the byte
                    ldy       #8              ; eight digits to print
                    lbsr      writeout        ; print them
hexin7              lbsr      revdisp         ; go back to reverse video for the typed digits
                    puls      b,a             ; recover the cursor position

* put the cursor at the column in A and row in B, then take input for
* the current editing mode
edcont              lbsr      movecurs        ; put the cursor on the byte being edited
                    leax      >i.o.buff,u     ; point at the input buffer
                    tst       <hexascii       ; editing in hexadecimal or in text
                    lbne      inputchr        ; branch if in text
                    lbra      inputbyt        ; go and read two hexadecimal digits

* show the current byte at its place in both dumps, in whichever video
* mode is set. A control character appears as a period in the text
* dump, and the high bit is ignored there
eddisply            lda       <hexcol         ; get the hexadecimal column
                    ldb       <rownum         ; get the current row
                    lbsr      movecurs        ; move the cursor to the byte in the hexadecimal dump
                    leay      >i.o.buff,u     ; point at the output buffer
                    lda       [<edbufptr,u]   ; get the byte being edited
                    pshs      a               ; save it for the text dump
                    lbsr      convert1        ; convert it to two hexadecimal digits
                    leax      -2,y            ; point back at the first digit
                    ldy       #2              ; two characters to print
                    lda       #1              ; use standard output
                    lbsr      wrtlin2         ; print the digits
                    lda       <asciicol       ; get the text column
                    ldb       <rownum         ; get the current row
                    lbsr      movecurs        ; move the cursor to the byte in the text dump
                    puls      a               ; recover the byte
                    anda      #$7F            ; ignore the high bit
                    cmpa      #C$SPAC         ; is it a control character
                    bcc       prntabl1        ; branch if not
                    lda       #C$PERD         ; show a period in place of a control character
prntabl1            leax      >i.o.buff,u     ; point at the output buffer
                    sta       ,x              ; store the character there
                    ldy       #1              ; one character to print
                    lbra      writeout        ; print it and return to the caller

* read one character from standard input to the buffer at X, flashing
* the cursor while waiting. Returns with Y as the number of characters
* read. A signal or an error does not return to the caller but goes to
* cheksig2 with the code in B
readit              pshs      x,b             ; save the buffer pointer and make room for an error code
CFlash1             clra                      ; use standard input
                    ldb       #SS.Ready       ; ask whether a character is waiting
                    os9       I$GetStt        ; check the keyboard
                    bcc       CFExit          ; branch if there is one to read
                    cmpb      #E$NotRdy       ; is it only that nothing was typed yet
                    bne       CrsrErr         ; branch if it is a real error
                    ldx       #1              ; give up the rest of this time slice
                    os9       F$Sleep         ; let other processes run
                    bcs       CrsrErr         ; branch if that failed
                    dec       <CrsrCnt        ; count down to the next cursor change
                    lda       <CrsrCnt        ; get the count
                    eora      <CrsrFlg        ; compare it with the cursor state
                    anda      #$40            ; only the bit that changes every 64 passes matters
                    beq       SigChk          ; branch if it is not time to change the cursor
                    com       <CrsrFlg        ; flip the cursor state
                    beq       CrsrOff         ; branch if the cursor is now to be off
                    bsr       CrsrOn          ; turn the cursor on
                    bra       SigChk          ; go and check for signals

CrsrOff             leax      >curoff,pcr     ; point at the cursor off code
                    ldy       #2              ; two bytes to write
                    bsr       WritCrsr        ; turn the cursor off
SigChk              ldb       <SgnlCode       ; get the last signal received
                    cmpb      #S$Abort        ; is it the break key
                    beq       CrsrErr         ; branch if so
                    cmpb      #S$Intrpt       ; is it shift and break
                    bne       CFlash1         ; keep waiting if not
CrsrErr             stb       ,s              ; save the code where B will be restored from
                    bsr       CrsrOn          ; leave the cursor on
                    puls      x,b             ; recover the buffer pointer and the code
                    bra       cheksig2        ; go and handle the signal or error

* turn the cursor on. WritCrsr writes the Y bytes at X to standard
* output and ignores any error
CrsrOn              leax      >curon,pcr      ; point at the cursor on code
                    ldy       #2              ; two bytes to write
WritCrsr            lda       #1              ; use standard output
                    os9       I$Write         ; send the cursor code
                    clrb                      ; clear any error as the cursor is only cosmetic
                    rts                       ; return to the caller

CFExit              bsr       CrsrOn          ; leave the cursor on
                    puls      x,b             ; recover the buffer pointer
                    ldy       #1              ; one character to read
                    clra                      ; use standard input
                    os9       I$Read          ; read the character
                    bcs       cheksig2        ; branch if that failed
                    rts                       ; return to the caller

* handle a signal or error code in B from readit. The return address
* is dropped first, so edit mode carries on with a clean stack. BREAK
* switches between hexadecimal and text editing, and anything else
* leaves edit mode through the main error routine
cheksig2            leas      $02,s           ; drop the return address of the read routine
                    clr       <SgnlCode       ; forget the signal now that it is being handled
                    cmpb      #S$Abort        ; was it the break key
                    beq       TrapSgnl        ; branch if so
                    pshs      b               ; save the error code
                    lbsr      reset           ; show the current byte in normal video again
                    clr       <rownum         ; the display routine needs the row to start at zero
                    puls      b               ; recover the error code
                    lbra      error           ; leave edit mode through the error routine

TrapSgnl            com       <hexascii       ; switch between hexadecimal and text editing
                    lbra      edinput         ; move the cursor to the other dump

* read two hexadecimal digits and store them as the current byte. A
* key that is not a digit is tried as a cursor key, and a lone first
* digit is then forgotten
inputbyt            bsr       readit          ; read the first digit
                    bsr       digit           ; check that it is a hexadecimal digit
                    bcs       edcurs          ; branch if not as it may be a cursor key
                    lbsr      writeout        ; show the digit
                    ldb       ,x              ; keep the first digit in B
                    lbsr      readit          ; read the second digit
                    bsr       digit           ; check that it is a hexadecimal digit
                    bcs       edcurs          ; branch if not as it may be a cursor key
                    exg       a,b             ; put the first digit in A and the second in B
                    lbsr      asciihex        ; convert the two digits to a byte
                    stb       [<edbufptr,u]   ; put it in the sector buffer
                    lda       #1              ; get a true value
                    sta       <wrtflag        ; flag that the sector was changed
                    bra       movert          ; move on to the next byte

* check that the character at X is a hexadecimal digit. Returns it in
* A in uppercase with carry clear, or with carry set if it is not one
digit               lda       ,x              ; get the character
                    cmpa      #'0             ; is it below the digits
                    bcs       notdig          ; branch if so
                    cmpa      #'9             ; is it a decimal digit
                    bls       gotdig          ; branch if so
                    anda      #$5F            ; convert lowercase to uppercase
                    cmpa      #'F             ; is it above the letter F
                    bhi       notdig          ; branch if so
                    cmpa      #'A             ; is it below the letter A
                    bcs       notdig          ; branch if so
gotdig              andcc     #$FE            ; clear carry to accept the digit
                    rts                       ; return to the caller

notdig                                        ; not a hexadecimal digit
                    ifne      picothing       ; arrow key codes have the high bit set on this keyboard
                    lda       ,x              ; restore the key that the uppercase conversion changed
                    endc
                    orcc      #1              ; set carry to reject the character
                    rts                       ; return to the caller

* read one text character and store it as the current byte. Control
* characters and arrow keys go to edcurs
inputchr            lbsr      readit          ; read a character
                    lda       ,x              ; get it
                    cmpa      #C$SPAC         ; is it a control character
                    bcs       edcurs          ; branch if so as it may be a cursor key
                    ifne      picothing       ; arrow keys are not control characters on this keyboard
                    cmpa      #K$Up           ; is it below the arrow keys
                    blo       storechr        ; branch if so and store it
                    cmpa      #K$Right        ; is it one of the arrow keys
                    bls       edcurs          ; branch if so and move the cursor
storechr                                      ; the character is ordinary text
                    endc
                    sta       [<edbufptr,u]   ; put it in the sector buffer
                    lda       #1              ; get a true value
                    sta       <wrtflag        ; flag that the sector was changed
                    bra       movert          ; move on to the next byte

* act on the cursor key in A. ENTER leaves edit mode and any other key
* is ignored
edcurs              cmpa      #K$Right        ; is it the right arrow
                    beq       movert          ; branch if so
                    cmpa      #K$Left         ; is it the left arrow
                    beq       movelt          ; branch if so
                    cmpa      #K$Up           ; is it the up arrow
                    lbeq      moveup          ; branch if so
                    cmpa      #K$Down         ; is it the down arrow
                    lbeq      movedn          ; branch if so
                    cmpa      #C$CR           ; is it the enter key
                    lbne      edinput         ; ignore any other key
                    lbsr      reset           ; show the current byte in normal video again
                    ldd       #$4934          ; position of the bits display
                    lbsr      movecurs        ; move the cursor there
                    lbsr      clrline         ; erase it
                    clr       <rownum         ; the display routine needs the row to start at zero
                    lbra      getcmd          ; go back to the command prompt

* move to the next byte, wrapping round from the last byte to the
* first. A low byte of zero in seclen means a full sector of 256
* bytes, while anything else is the length of a short last sector
movert              lbsr      reset           ; show the current byte in normal video again
                    tst       <seclen+1       ; is this a full sector of 256 bytes
                    beq       rtptr           ; branch if so
                    lda       <edpos          ; get the current position
                    cmpa      <seclen+1       ; is it the last byte of a short sector
                    lbeq      topleft         ; wrap round to the first byte if so
rtptr               ldd       <edbufptr       ; get the edit pointer
                    addd      #1              ; move to the next byte
                    std       <edbufptr       ; save the edit pointer
                    inc       <edpos          ; count the position too
displyrt            inc       <asciicol       ; move right in the text dump
                    lda       <asciicol       ; get the new text column
                    cmpa      #$68            ; is it past the last column
                    bcc       rowdn           ; branch if so
                    lda       <hexcol         ; get the hexadecimal column
                    adda      #3              ; each byte takes three columns
                    sta       <hexcol         ; save the new hexadecimal column
                    lbra      revbyte         ; highlight the new byte

rowdn               inc       <rownum         ; move down a row
                    lda       <rownum         ; get the new row
                    cmpa      #$32            ; was that the last row
                    lbhi      topleft         ; wrap round to the first byte if so
                    lda       #$25            ; screen column of the first hexadecimal byte
                    sta       <hexcol         ; go back to the start of the row
                    lda       #$58            ; screen column of the first text character
                    sta       <asciicol       ; go back to the start of the row
                    lbra      revbyte         ; highlight the new byte

* move to the previous byte, wrapping round from the first byte to the
* last
movelt              bsr       reset           ; show the current byte in normal video again
                    ldd       <edbufptr       ; get the edit pointer
                    subd      #1              ; move to the previous byte
                    std       <edbufptr       ; save the edit pointer
                    dec       <edpos          ; count the position too
                    dec       <asciicol       ; move left in the text dump
                    lda       <asciicol       ; get the new text column
                    cmpa      #$58            ; is it before the first column
                    bcs       rowup           ; branch if so
                    lda       <hexcol         ; get the hexadecimal column
                    suba      #3              ; each byte takes three columns
                    sta       <hexcol         ; save the new hexadecimal column
                    lbra      revbyte         ; highlight the new byte

rowup               dec       <rownum         ; move up a row
                    lda       #$52            ; screen column of the last hexadecimal byte
                    sta       <hexcol         ; go to the end of the row
                    lda       #$67            ; screen column of the last text character
                    sta       <asciicol       ; go to the end of the row
                    lda       <rownum         ; get the new row
                    cmpa      #$23            ; is it above the first row
                    bcs       gobot           ; branch if so to wrap round to the last byte
                    lbra      revbyte         ; highlight the new byte

* wrap round to the last byte. In a short sector its row and columns
* are worked out from the length
gobot               ldx       <edbufptr       ; get the pointer which is now one before the buffer
                    ldb       <seclen+1       ; get the length of a short sector
                    beq       botptr          ; branch if the sector is full
                    stb       <edpos          ; the last position is the same as the length
                    clra                      ; clear the high byte of the length
                    leax      d,x             ; point at the last byte
                    decb                      ; make the length an offset from zero
                    pshs      b               ; save the offset
                    lsrb                      ; divide by sixteen to get the row
                    lsrb                      ; a quarter so far
                    lsrb                      ; an eighth so far
                    lsrb                      ; the row number is now in B
                    addb      #$23            ; add the screen row of the first line
                    stb       <rownum         ; save the new row
                    lda       ,s+             ; get the offset again and drop it from the stack
                    anda      #$0F            ; keep the byte number in the row
                    pshs      a               ; save it
                    adda      #$58            ; add the screen column of the first character
                    sta       <asciicol       ; save the new text column
                    puls      a               ; recover the byte number in the row
                    ldb       #3              ; each byte takes three columns
                    mul                       ; get the distance along the row
                    addb      #$25            ; add the screen column of the first byte
                    stb       <hexcol         ; save the new hexadecimal column
                    bra       savebot         ; go and save the pointer

botptr              lda       #$32            ; screen row of the last line of the dump
                    sta       <rownum         ; make it the current row
                    leax      $100,x          ; point at the last byte of the full sector
savebot             stx       <edbufptr       ; save the edit pointer
                    lbra      revbyte         ; highlight the new byte

* show the current byte in normal video before moving away from it
reset               lbsr      normdisp        ; turn off reverse video
                    lbra      eddisply        ; show the current byte again and return to the caller

* move up a row, wrapping round from the first row to the last
moveup              bsr       reset           ; show the current byte in normal video again
                    ldb       <seclen+1       ; get the length of a short sector
                    beq       moveup1         ; branch if the sector is full
                    lda       <rownum         ; get the current row
                    cmpa      #$23            ; is it the first row
                    beq       moveup2         ; branch if so as the last row depends on the length
moveup1             ldd       <edbufptr       ; get the edit pointer
                    subd      #$10            ; move back one row of bytes
                    std       <edbufptr       ; save the edit pointer
                    ldb       <edpos          ; get the current position
                    subb      #$10            ; move it back one row too
                    stb       <edpos          ; save the new position
                    dec       <rownum         ; move up a row
                    lda       <rownum         ; get the new row
                    cmpa      #$23            ; is it above the first row
                    bcc       updone          ; branch if not
                    lda       #$32            ; screen row of the last line of the dump
                    sta       <rownum         ; wrap round to it
                    ldd       <edbufptr       ; get the edit pointer
                    addd      #$100           ; move it to the last row of the full sector
                    std       <edbufptr       ; save the edit pointer
updone              lbra      revbyte         ; highlight the new byte

* wrap round in a short sector. Move to the last row that has a byte
* in the current column. B holds the sector length on entry
moveup2             andb      #$F0            ; get the offset of the row where the sector ends
                    lda       <seclen+1       ; get the length again
                    anda      #$0F            ; keep the number of bytes in that row
                    cmpa      <edpos          ; does that row reach the current column
                    bcc       moveup3         ; branch if so
                    subb      #$10            ; use the row above it instead
moveup3             clra                      ; clear the high byte of the offset
                    pshs      b,a             ; save the offset to move by
                    ldd       <edbufptr       ; get the edit pointer
                    addd      ,s+             ; add the offset and leave its low byte on the stack
                    std       <edbufptr       ; save the edit pointer
                    ldb       <edpos          ; get the current position
                    addb      ,s              ; add the offset to it too
                    stb       <edpos          ; save the new position
                    puls      b               ; recover the offset
                    lsrb                      ; divide by sixteen to get the row
                    lsrb                      ; a quarter so far
                    lsrb                      ; an eighth so far
                    lsrb                      ; the row number is now in B
                    addb      #$23            ; add the screen row of the first line
                    stb       <rownum         ; save the new row
                    bra       updone          ; go and highlight the new byte

* move down a row, wrapping round to the first row when there is no
* byte directly below
movedn              bsr       reset           ; show the current byte in normal video again
                    ldb       <seclen+1       ; get the length of a short sector
                    beq       movedn1         ; branch if the sector is full
                    subb      <edpos          ; get the number of bytes after this one
                    cmpb      #$10            ; is there a byte directly below
                    bcs       movedn2         ; branch if not to wrap round to the first row
movedn1             ldd       <edbufptr       ; get the edit pointer
                    addd      #$0010          ; move on one row of bytes
                    std       <edbufptr       ; save the edit pointer
                    lda       <edpos          ; get the current position
                    adda      #$10            ; move it on one row too
                    sta       <edpos          ; save the new position
                    inc       <rownum         ; move down a row
                    lda       <rownum         ; get the new row
                    cmpa      #$32            ; is it still within the dump
                    lbls      revbyte         ; highlight the new byte if so
                    ldd       <edbufptr       ; get the edit pointer
                    subd      #$100           ; move it back to the first row
                    std       <edbufptr       ; save the edit pointer
topptr              lda       #$23            ; screen row of the first line of the dump
                    sta       <rownum         ; make it the current row
                    lbra      revbyte         ; highlight the new byte

* wrap round in a short sector by going back to the first row in the
* same column
movedn2             clra                      ; clear the high byte of the offset
                    ldb       <edpos          ; get the current position
                    decb                      ; make it count from zero
                    andb      #$F0            ; keep the offset of the start of the row
                    pshs      b,a             ; save the offset to move by
                    ldd       <edbufptr       ; get the edit pointer
                    subd      ,s+             ; take off the offset and leave its low byte on the stack
                    std       <edbufptr       ; save the edit pointer
                    ldb       <edpos          ; get the current position
                    subb      ,s+             ; take the offset off it too
                    stb       <edpos          ; save the new position
                    bra       topptr          ; go and highlight the byte in the first row

* run a shell and wait for it to end, then display the sector again.
* The terminal echo is put back while the shell runs. cReturn is also
* the ENTER command, which cleans up the screen
goshell             lbsr      clrscr          ; give the shell a clean screen
                    lda       <oldecho        ; get the echo setting found at startup
                    sta       <echobyte       ; make it the one to set
                    bsr       echo            ; put the terminal echo back for the shell
                    leax      >shell$,pcr     ; point at the name of the shell
                    ldy       #$10            ; size of the parameter area to pass
                    leau      >i.o.buff,u     ; build the parameters in the output buffer
                    lda       #C$CR           ; an empty line starts an interactive shell
                    sta       ,u              ; store it as the only parameter
                    ldd       #0              ; any module type and no extra data memory
                    os9       F$Fork          ; start the shell
                    lbcs      error           ; branch if that failed
                    os9       F$Wait          ; wait for it to finish
                    ldu       <Usave          ; recover the data area pointer
                    leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; reset the buffer pointer to its start
                    clr       <echobyte       ; ask for no echo
                    bsr       echo            ; turn the terminal echo off again
cReturn             lbsr      clrscr          ; clear the screen
                    lbra      disploop        ; display the sector afresh

* set the terminal echo from echobyte, by reading the path options of
* standard input and writing them back. X is preserved
echo                pshs      x               ; save the pointer of the caller
                    leas      <-$20,s         ; make room for the path options
                    leax      ,s              ; point at them
                    clra                      ; use standard input
                    clrb                      ; ask for the path options
                    os9       I$GetStt        ; read them
                    lbcs      error           ; branch if that failed
                    lda       <echobyte       ; get the wanted echo setting
                    sta       PD.EKO-PD.OPT,x ; put it in the options
                    clra                      ; use standard input
                    os9       I$SetStt        ; write the options back
                    lbcs      error           ; branch if that failed
                    leas      <$20,s          ; drop the options
                    puls      pc,x            ; recover the pointer and return to the caller

* verify every module in the file from its start, even when one module
* is linked. The header parity and the check value of each module are
* written back to the file. It stops at the first bad header, but
* modules before that are already corrected
verify              lbsr      movecmd         ; move to the command line
                    leax      >vrfymess,pcr   ; point at the verifying message
                    lbsr      pstring         ; print it
                    ldu       #0              ; low word of the start of the file
                    ldx       #0              ; high word of the start of the file
                    stx       <fileln         ; no module bytes are accounted for yet
                    lda       <inpath         ; get the input path
                    os9       I$Seek          ; go back to the start of the file
                    lbcs      error           ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer

* do one module. fileln is the position in the file where the module
* starts, and the size must be more than 15 bytes
initCRC             ldd       #$FFFF          ; starting value for a cyclic redundancy check
                    std       <crc            ; set the first two bytes
                    stb       <crc+2          ; set the third byte
                    leax      >i.o.buff,u     ; point at the input buffer
                    ldy       #M$Parity       ; read the header up to the parity byte
                    lda       <inpath         ; get the input path
                    os9       I$Read          ; read the start of the header
                    lbcs      error           ; branch if that failed
                    cmpy      #M$Parity       ; was all of it read
                    lbne      verr            ; give up if not
                    ldd       ,x              ; get the module identification bytes
                    cmpa      #M$ID1          ; is the first one right
                    lbne      verr            ; give up if not
                    cmpb      #M$ID2          ; is the second one right
                    lbne      verr            ; give up if not
                    ldd       M$Size,x        ; get the module size
                    cmpd      #$0F            ; is it more than fifteen bytes
                    lbls      verr            ; give up if not as no module is that short
                    subd      #3              ; leave out the old check value
                    std       <vmodlen        ; save the number of bytes to check
                    addd      <fileln         ; add the start of this module in the file
                    std       <fileln         ; save where the check value belongs

* correct the header parity, which is the complement of the first
* eight bytes combined with exclusive or
                    clra                      ; start with no bits set
                    ldb       #M$Parity       ; the parity covers the bytes read so far
hedpar              eora      ,x+             ; combine the next byte
                    decb                      ; count it
                    bne       hedpar          ; loop until all are done
                    coma                      ; the parity byte is the complement
                    sta       ,x              ; store it after the other header bytes
                    ldy       #1              ; one byte to write
                    lda       <inpath         ; get the input path
                    os9       I$Write         ; write the correct parity byte into the file
                    lbcs      error           ; branch if that failed
                    ldd       <vmodlen        ; get the number of bytes to check
                    subd      #M$IDSize       ; take off the header bytes in the buffer
                    std       <vmodlen        ; save the number still to read
                    leax      >i.o.buff,u     ; point at the header
                    ldy       #M$IDSize       ; it is complete with its parity byte
                    bsr       CRCcal          ; start the check with the header

* read the rest of the module in pieces of up to 120 bytes and add
* them to the check value
bytsleft            lda       <inpath         ; get the input path
                    ldy       #$78            ; read up to 120 bytes at a time
                    cmpy      <vmodlen        ; are there fewer than that left
                    bls       readmod         ; branch if not
                    ldy       <vmodlen        ; read only what is left
readmod             os9       I$Read          ; read the next part of the module
                    bcs       verr            ; give up if that failed
                    sty       <bytsread       ; save the number of bytes read
                    bsr       CRCcal          ; add them to the check
                    ldd       <vmodlen        ; get the number still to read
                    subd      <bytsread       ; take off the bytes just read
                    std       <vmodlen        ; save what is left
                    bne       bytsleft        ; loop until the whole module is read

* compare the current position with the one worked out from the
* header, to prevent overwriting the next module
                    lda       <inpath         ; get the input path
                    ldb       #SS.Pos         ; ask for the position in the file
                    os9       I$GetStt        ; get it in X and U
                    tfr       u,d             ; move the low word to D
                    ldu       <Usave          ; recover the data area pointer
                    cmpd      <fileln         ; is this where the check value belongs
                    bne       verr            ; give up if not rather than overwrite the next module
                    com       <crc            ; the stored value is the complement
                    com       <crc+1          ; complement the second byte
                    com       <crc+2          ; complement the third byte
                    leax      <crc,u          ; point at the check value
                    ldy       #3              ; three bytes to write
                    lda       <inpath         ; get the input path
                    os9       I$Write         ; write the new check value into the file
                    lbcs      error           ; branch if that failed
                    ldd       #3              ; size of the check value
                    addd      <fileln         ; add it to the position
                    std       <fileln         ; save where the next module starts
                    ldb       #SS.EOF         ; ask whether this is the end of the file
                    lda       <inpath         ; get the input path
                    os9       I$GetStt        ; check for the end of the file
                    lbcc      initCRC         ; do the next module if there is more
                    cmpb      #E$EOF          ; was it the end of the file
                    lbne      error           ; branch if it was some other error

* all modules are done, so display the sector again as it is now in
* the file
                    lbsr      seeksec         ; read the displayed sector again
                    lbra      disploop        ; display it

* add Y bytes at X to the running check value. U is restored to the
* data area
CRCcal              leau      <crc,u          ; point at the running check value
                    os9       F$CRC           ; add the bytes at X to it
                    lbcs      error           ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer
                    rts                       ; return to the caller

* stop verifying. Show the message and a bad module identification
* error, wait for a key and go back to the command prompt
verr                ldd       #$2036          ; position of the command line
                    lbsr      movecurs        ; move the cursor there
                    leax      >verrmess,pcr   ; point at the verify aborted message
                    lbsr      pstring         ; print it
                    ldb       #E$BMID         ; report it as a bad module identification
                    lbsr      prterr          ; print the error and wait for a key
                    lbra      getcmd          ; go back to the command prompt

* the L command: link to a module inside a merged file. Ask for a
* module name and search the file for it, or list the offset, length
* and name of every module if only ENTER is typed. A linked module is
* then edited as if it were a whole file. infile holds the name and is
* empty when no module is linked
linker              tst       <infile         ; see whether a module is already linked
                    lbne      getcmd          ; branch if so as only one can be linked
                    ldd       #0              ; start at the beginning of the file
                    std       <fileln         ; make it the offset of the current module
                    std       <lmodlen        ; no module length is known yet
                    clr       <echobyte       ; clear the flag so the complement sets it
                    com       <echobyte       ; ask for echo on
                    lbsr      echo            ; let the typed name be seen
                    lbsr      movecmd         ; move to the command line
                    lbsr      clrline         ; erase the old prompt
                    leax      >linkmess,pcr   ; point at the module name prompt
                    lbsr      pstring         ; show it
                    leax      <infile,u       ; read the reply into the module name
                    ldy       #outfile-infile ; allow the whole of the name buffer
                    lbsr      readlin         ; read the name from standard input
                    clr       <echobyte       ; ask for echo off
                    lbsr      echo            ; stop echoing typed keys
                    cmpy      #1              ; see whether only a carriage return was typed
                    lbne      parsmod         ; branch if a name was given
                    lbsr      clrscr          ; clear the screen for the list
                    clr       <infile         ; no module is to be linked
                    leax      >linkhdr,pcr    ; point at the list heading
                    lbsr      wrtlin1         ; show it

* list the modules one after another until the end of the file. fileln
* is the offset of the current module and lmodlen its length. Offsets
* are only 16 bits, so just the first 64K of the file can be reached
nxtmod              ldd       <lmodlen        ; get the length of the module just listed
                    addd      <fileln         ; add its offset in the file
                    std       <fileln         ; save the offset of the next module
                    tfr       d,u             ; make it the low half of the file position
                    ldx       #0              ; the high half is always zero
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$Seek          ; move to the next module
                    bcs       moderr          ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer
                    leax      >i.o.buff,u     ; point at the work buffer
                    ldy       #M$Name+2       ; read up to the end of the name offset
                    os9       I$Read          ; read the start of the module header
                    bcs       moderr          ; branch if that failed or the file has ended
                    ldd       ,x++            ; get the module sync bytes
                    cmpa      #M$ID1          ; check the first one
                    bne       moderr1         ; branch if this is not a module
                    cmpb      #M$ID2          ; check the second one
                    bne       moderr1         ; branch if this is not a module
                    leay      >i.o.buff,u     ; build the output line in the same buffer
                    ldd       ,x++            ; get the module size
                    std       <lmodlen        ; save it to find the next module
                    ldd       ,x++            ; get the offset of the module name
                    pshs      d               ; save it while the numbers are converted
                    ldd       <fileln         ; get the offset of the module in the file
                    bsr       convert2        ; put it in the line as four digits
                    lda       #C$SPAC         ; get a space
                    sta       ,y+             ; put it after the offset
                    ldd       <lmodlen        ; get the module length
                    bsr       convert2        ; put it in the line as four digits
                    lda       #C$SPAC         ; get a space
                    sta       ,y+             ; put it after the length
                    ldd       <fileln         ; get the module offset again
                    addd      ,s++            ; add the offset of the name and drop it
                    tfr       d,u             ; make it the low half of the file position
                    ldx       #0              ; the high half is always zero
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$Seek          ; move to the module name
                    lbcs      error           ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer
                    tfr       y,x             ; read the name in after the numbers
                    ldy       #$1D            ; allow a name of up to 29 characters
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$Read          ; read the name
                    lbcs      error           ; branch if that failed
namend              lda       ,x+             ; get the next character of the name
                    bpl       namend          ; loop until the last one with its top bit set
                    anda      #$7F            ; clear the end of name marker
                    sta       -1,x            ; put the plain character back
                    lda       #C$CR           ; get a carriage return
                    sta       ,x              ; end the line after the name
                    leax      >i.o.buff,u     ; point at the start of the line
                    lbsr      wrtlin1         ; show the offset and length and name
                    bra       nxtmod          ; go and list the next module

* convert the word in D to four hexadecimal digits at Y. Y ends past
* the digits
convert2            lbsr      convert1        ; convert the high byte
                    tfr       b,a             ; get the low byte
                    lbra      convert1        ; convert it and return

* error exits for the module search and the module list, with the
* error code in B. In the search the end of the file means the module
* was not found. In the list it is the normal finish: wait for a key,
* then show the sector again
moderr2             cmpb      #E$EOF          ; see whether the file ended in the search
                    bne       moderr          ; branch if it was some other error
                    ldb       #E$MNF          ; report that the module was not found
                    bra       moderr          ; go and report it

moderr1             ldb       #E$BMID         ; report a bad module header
moderr              clr       <infile         ; no module is linked now
                    cmpb      #E$EOF          ; see whether the list reached the end of the file
                    lbne      error           ; branch if it was a real error
                    lbsr      read1           ; wait for a key before clearing the list
                    leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; make it the display position
                    lbra      cReturn         ; clear the screen and show the sector again

* search the file for the module named in infile. The end of the typed
* name is marked with its top bit, as in a module, while the names are
* compared. crc is borrowed to hold the address of the name
parsmod             os9       F$PrsNam        ; find the start and length of the typed name
                    lbcs      error           ; branch if it is not a legal name
                    stb       <modnmlen       ; save the length for the comparison
                    decb                      ; make the length an index to the last character
                    lda       b,x             ; get the last character of the name
                    ora       #$80            ; mark the end of the name with the top bit
                    sta       b,x             ; put it back
                    stx       <crc            ; save the address of the name
                    ldu       #0              ; the first module is at the start of the file
modloop             ldx       #0              ; the high half of the position is always zero
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$Seek          ; move to the module header
                    lbcs      error           ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer
                    leax      >i.o.buff,u     ; point at the work buffer
                    ldy       #M$Name+2       ; read up to the end of the name offset
                    os9       I$Read          ; read the start of the module header
                    bcs       moderr2         ; branch if that failed or the file has ended
                    ldd       ,x++            ; get the module sync bytes
                    cmpa      #M$ID1          ; check the first one
                    bne       moderr1         ; branch if this is not a module
                    cmpb      #M$ID2          ; check the second one
                    bne       moderr1         ; branch if this is not a module
                    ldd       ,x++            ; get the module size
                    std       <lmodlen        ; save it to find the next module
                    ldd       ,x              ; get the offset of the module name
                    addd      <fileln         ; add the offset of the module in the file
                    tfr       d,u             ; make it the low half of the file position
                    ldx       #0              ; the high half is always zero
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$Seek          ; move to the module name
                    bcs       moderr2         ; branch if that failed
                    ldu       <Usave          ; recover the data area pointer
                    leax      >i.o.buff,u     ; point at the work buffer
                    ldy       #$1D            ; allow a name of up to 29 characters
                    os9       I$Read          ; read the name
                    bcs       moderr2         ; branch if that failed
                    tfr       x,y             ; make it the second name to compare
                    ldx       <crc            ; point at the name that was typed
                    ldb       <modnmlen       ; get its length
                    os9       F$CmpNam        ; see whether the names match
                    bcc       newbase         ; branch if this is the module wanted
                    ldd       <lmodlen        ; get the length of this module
                    addd      <fileln         ; add its offset in the file
                    std       <fileln         ; save the offset of the next module
                    tfr       d,u             ; make it the low half of the file position
                    bra       modloop         ; go and look at the next module

* the module was found. Turn the typed name back into text ending in a
* carriage return, and save the offset of the module in the file so
* that sector 0 is now the start of the module
newbase             lda       #C$CR           ; get a carriage return
                    sta       b,x             ; end the typed name for display
                    decb                      ; step back to the last character
                    lda       b,x             ; get it
                    anda      #$7F            ; clear the end of name marker
                    sta       b,x             ; put the plain character back
                    ldd       <fileln         ; get the offset of the module in the file
                    std       <offset         ; make sector numbers relative to the module
                    ldd       #offset-lsn     ; get zero to store and a count of six bytes
                    leax      lsn,u           ; start at the current sector number
nbloop              sta       ,x+             ; clear the current and previous sector numbers
                    decb                      ; count the bytes
                    bne       nbloop          ; loop until both are zero
                    lbra      readloop        ; read and show the first sector of the module

* show the name of the linked module and its offset in the file on the
* top row of the display
prntmod             ldd       #$3020          ; column 16 of the top row
                    lbsr      movecurs        ; move the cursor there
                    leax      >modnmhdr,pcr   ; point at the module heading
                    lbsr      pstring         ; show it
                    leax      <infile,u       ; point at the module name
                    lbsr      wrtlin1         ; show it
                    ldd       #$5820          ; column 56 of the top row
                    lbsr      movecurs        ; move the cursor there
                    leax      >offmess,pcr    ; point at the offset heading
                    lbsr      pstring         ; show it
                    leay      >i.o.buff,u     ; point at the work buffer
                    ldd       <offset         ; get the offset of the module in the file
                    lbsr      convert2        ; convert it to four digits
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the text there
                    lbra      writeout        ; show the offset and return

* the U command: unlink the module. The sector numbers and the module
* offset are cleared, so the display returns to sector 0 of the file
unlinker            tst       <infile         ; see whether a module is linked
                    lbeq      getcmd          ; branch if not as there is nothing to do
                    ldd       #cursor-lsn     ; get zero to store and a count of eight bytes
                    leax      lsn,u           ; start at the current sector number
unloop              sta       ,x+             ; clear both sector numbers and the module offset
                    decb                      ; count the bytes
                    bne       unloop          ; loop until all are zero
                    ldd       #$3020          ; column 16 of the top row
                    lbsr      movecurs        ; move the cursor there
                    lbsr      clrline         ; erase the module name and offset
                    lbsr      clrline         ; erase the line once more
                    clr       <infile         ; no module is linked now
                    lbra      readloop        ; read and show the first sector of the file

* the X command: turn expert mode on or off. In expert mode edited and
* zapped sectors are written without asking. Turning it on needs
* confirmation
expert              tst       <xprtflag       ; see whether expert mode is on
                    beq       xprton          ; branch if not to turn it on
                    clr       <xprtflag       ; turn expert mode off
                    ldd       #$5933          ; column 57 of the expert message row
                    lbsr      movecurs        ; move the cursor there
                    lbsr      clrline         ; erase the expert mode message
xprtout             lbra      getcmd          ; get the next command

xprton              lbsr      rusure          ; ask for confirmation first
                    bne       xprtout         ; branch if the reply was not yes
                    com       <xprtflag       ; turn expert mode on
                    ldd       #$5933          ; column 57 of the expert message row
                    lbsr      movecurs        ; move the cursor there
                    leax      >xprtmess,pcr   ; point at the blinking expert mode message
                    lbsr      pstring         ; show it
                    bra       xprtout         ; get the next command

* the H and ? commands: show the help text and wait for a key
help                lbsr      clrscr          ; clear the screen for the help text
                    leax      >helper,pcr     ; point at the help text
                    ldy       #helpchrs       ; get its length
                    lbsr      wrtlin2         ; write it with standard output still in A
                    leax      >i.o.buff,u     ; point at the work buffer
                    lbsr      read1           ; wait for a key
                    lbra      cReturn         ; clear the screen and show the sector again

* the F command: find a string of bytes or characters, starting from
* the beginning of the current sector. FHexAsc is zero for a target
* typed as hexadecimal digits and nonzero for one typed as text. BREAK
* at the prompt swaps between the two, and an empty reply gives up.
* The target goes in findstr and its length in TargLen
find                clr       <echobyte       ; clear the flag so the complement sets it
                    com       <echobyte       ; ask for echo on
                    lbsr      echo            ; let the typed target be seen
                    lbsr      movecmd         ; move to the command line
                    lbsr      clrline         ; erase the old prompt
                    tst       <FhexAsc        ; see which kind of target is wanted
                    bne       charfind        ; branch if it is text
                    leax      >findbyte,pcr   ; point at the byte string prompt
                    lbsr      pstring         ; show it
                    ldy       #$21            ; allow 32 digits and a carriage return
                    lbsr      FRead           ; read the digits
                    cmpy      #1              ; see whether only a carriage return was typed
                    lbeq      exitfind        ; branch if so to give up the search
                    leay      -1,y            ; do not count the carriage return
                    tfr       y,d             ; get the number of digits
                    lsrb                      ; two digits make one byte
                    lbcs      badfind         ; branch if there was an odd digit
                    stb       <TargLen        ; save the length of the target
                    leau      <findstr,u      ; store the bytes in the target string

* convert each pair of digits at X to a byte of the target at U. Y
* counts the digits left
FConvert            lbsr      hexobjct        ; convert two digits to a byte in A
                    lbcs      badfind         ; branch if either was not a digit
                    sta       ,u+             ; add the byte to the target
                    leay      -2,y            ; count off the two digits
                    bne       FConvert        ; loop until all are converted
                    ldu       <Usave          ; recover the data area pointer
                    bra       gofind          ; go and search for the bytes

* read the target as a string of up to 16 characters
charfind            leax      >findchar,pcr   ; point at the character string prompt
                    lbsr      pstring         ; show it
                    ldy       #$11            ; allow 16 characters and a carriage return
                    lbsr      FRead           ; read the text
                    cmpy      #1              ; see whether only a carriage return was typed
                    lbeq      exitfind        ; branch if so to give up the search
                    tfr       y,d             ; get the number of characters read
                    decb                      ; do not count the carriage return
                    stb       <TargLen        ; save the length of the target
                    leay      <findstr,u      ; point at the target string
find20              lda       ,x+             ; get the next typed character
                    sta       ,y+             ; add it to the target
                    decb                      ; count the characters
                    bne       find20          ; loop until all are copied

* search for the first byte of the target by exclusive OR with each
* byte of the buffer. An exact match gives 0. For text, bits 5 and 7
* are ignored, so letters match in either case and with the top bit
* set or clear
gofind              clr       <echobyte       ; ask for echo off
                    lbsr      echo            ; stop echoing typed keys
                    leax      >inbuff,u       ; start at the beginning of the sector
find30              ldb       <seclen+1       ; get the bytes to search with zero meaning 256
                    leay      <findstr,u      ; point at the start of the target
find50              lda       ,y              ; get the first byte of the target
                    eora      ,x+             ; compare it with the next byte of the sector
                    lbeq      found1          ; branch if they are the same
                    tst       <FHexAsc        ; see whether text is being sought
                    beq       find60          ; branch if not as bytes must match exactly
                    bita      #$5F            ; ignore letter case and the top bit
                    lbeq      found1          ; branch if the characters match
find60              decb                      ; count the bytes left in the sector
find70              bne       find50          ; loop until the sector has been searched

* nothing matched in this sector. See whether a key has been typed, so
* that the break key can abandon a long search. finderr2 resets the
* stack
                    pshs      y,x,b,a         ; save the registers during the key check
                    clra                      ; use standard input
                    ldb       #SS.Ready       ; ask whether a key is waiting
                    os9       I$GetStt        ; check the keyboard
                    bcs       NoKey           ; branch if no key is waiting
                    leax      >i.o.buff,u     ; point at the work buffer
                    lbsr      read1           ; read the key
                    lda       ,x              ; get it
                    cmpa      #5              ; see whether it is the break key
                    beq       finderr2        ; branch if so to abandon the search
NoKey               puls      y,x,b,a         ; recover the registers
                    bsr       FNxtSec         ; read the next sector
                    bra       find30          ; go and search it

* read the next sector for the search. In a linked module stop after
* its last sector and read only the bytes that belong to it. X returns
* the start of the buffer and seclen the number of bytes read. Errors
* and the end of the file do not return to the caller
FNxtSec             tst       <infile         ; see whether a module is linked
                    beq       find75          ; branch if not as the file end will stop the search
                    ldd       <lmodlen        ; get the length of the module
                    subd      #1              ; make it the offset of its last byte
                    cmpa      <lsn+2          ; see whether this is its last sector
                    beq       finderr2        ; branch if so as the target was not found
find75              ldd       <lsn+1          ; get the low half of the sector number
                    addd      #1              ; step to the next sector
                    std       <lsn+1          ; save it
                    bne       find80          ; branch if there was no carry
                    inc       <lsn            ; carry into the high byte
find80              lbsr      lsnseek         ; move to the sector in the file
                    leax      >inbuff,u       ; point at the sector buffer
                    stx       <buffptr        ; make it the display position
                    tst       <infile         ; see whether a module is linked
                    beq       find256         ; branch if not to read a whole sector
                    ldd       <lmodlen        ; get the length of the module
                    suba      <lsn+2          ; see how many whole sectors are left
                    bne       find256         ; branch if there is at least one
                    tfr       d,y             ; read only the bytes left in the module
                    bra       FRdSome         ; go and read them

find256             ldy       #256            ; ask for a whole sector
FRdSome             lda       <inpath         ; get the path of the file being edited
                    os9       I$Read          ; read the sector
                    bcs       finderr         ; branch if that failed or the file has ended
                    sty       <seclen         ; save the number of bytes read
                    rts                       ; return to the search

* read the find target from the keyboard. Y holds the longest length
* allowed. Returns X at the text and Y as its length including the
* carriage return. BREAK does not return but restarts the command in
* the other mode
FRead               leax      >i.o.buff,u     ; point at the work buffer
                    clra                      ; use standard input
                    os9       I$ReadLn        ; read the target
                    bcs       cheksig3        ; branch if that failed or was interrupted
                    rts                       ; return with X at the text and its length in Y

cheksig3            leas      2,s             ; drop the return address
                    clr       <SgnlCode       ; forget the signal
                    cmpb      #S$Abort        ; see whether the break key was pressed
                    lbne      error           ; branch if it was a real error
                    com       <FHexAsc        ; swap between bytes and text
                    lbra      find            ; start the command again in the new mode

* the hexadecimal digits were not valid or were odd in number. Sound
* the bell and ask again
badfind             ldu       <Usave          ; recover the data area pointer
                    bsr       beep            ; warn that the digits were wrong
                    lbra      find            ; ask for the target again

* sound the terminal bell
beep                leax      >bell,pcr       ; point at the bell character
                    ldy       #1              ; it is a single byte
                    lbra      writeout        ; sound it and return

* the next sector could not be read. The end of the file means the
* target was not found, so read the starting sector again and return
* to the command prompt. finderr2 is also used to abandon a search
finderr             cmpb      #E$EOF          ; see whether the search reached the end of the file
                    lbne      error           ; branch if it was a real error
finderr2            lds       <Ssave          ; drop everything on the stack
                    ldd       <oldlsn         ; get the sector the search started from
                    std       <lsn            ; make it the current sector again
                    lda       <oldlsn+2       ; get its low byte
                    sta       <lsn+2          ; restore that as well
                    lbsr      seeksec         ; read the sector again
                    sty       <seclen         ; save the number of bytes read
                    bsr       beep            ; warn that nothing was found
exitfind            lbra      exitzap         ; turn echo off and get the next command

* the first byte of the target matched, so compare the rest. findptr
* and FBytes keep the place after the first matching byte, for
* resuming if the rest differs and for the N command. The byte on the
* stack counts what is left in the sector, and TargLen is counted down
* in B
found1              pshs      b               ; save the bytes left including this one
                    decb                      ; do not count the byte that matched
                    stb       <Fbytes         ; save the count for resuming the search
                    stx       <findptr        ; save the place to resume from
                    ldb       <TargLen        ; get the length of the target
find90              decb                      ; count the bytes still to match
                    beq       matched         ; branch if the whole target matched
                    dec       ,s              ; count the bytes left in the sector
                    beq       find130         ; branch if the target runs on into the next sector
find100             leay      1,y             ; step to the next byte of the target
                    lda       ,y              ; get it
                    eora      ,x+             ; compare it with the next byte of the sector
                    beq       find90          ; branch if they are the same
                    tst       <FHexAsc        ; see whether text is being sought
                    beq       find110         ; branch if not as bytes must match exactly
                    bita      #$5F            ; ignore letter case and the top bit
                    beq       find90          ; branch if the characters match
find110             leas      1,s             ; drop the count of bytes left

* the rest did not match. Go back to the byte after the first one that
* matched, with B as the number of bytes left in the sector from
* there, and search on from the start of the target
                    ldx       <findptr        ; return to the byte after the first match
find120             leay      <findstr,u      ; point at the start of the target
                    ldb       <FBytes         ; get the bytes left after that place
                    lbra      find70          ; carry on with the search

* the sector ran out part way through the target. Read the next one
* and carry on comparing
find130             leas      1,s             ; drop the used up count of bytes left
                    pshs      y,b             ; save the place in the target and its count
                    lbsr      FNxtSec         ; read the next sector
                    puls      y,b             ; recover the place in the target
                    lda       <seclen+1       ; get the size of the new sector
                    pshs      a               ; make it the count of bytes left
                    bra       find100         ; carry on with the comparison

* the whole target matched. It may have started in the last sector
* read or in the one before, so make sure the sector where it starts
* is in the buffer, then show it
matched             leas      1,s             ; drop the count of bytes left
                    lda       <lsn+2          ; get the low byte of the current sector number
                    cmpa      <oldlsn+2       ; see whether it is still the starting sector
                    beq       match40         ; branch if so as it is already in the buffer
                    cmpx      <findptr        ; see whether the match began in this sector
                    bcc       match30         ; branch if so
                    ldd       <lsn+1          ; get the low half of the sector number
                    subd      #1              ; step back to the sector where the match began
                    std       <lsn+1          ; save it
                    cmpd      #$FFFF          ; see whether the subtraction borrowed
                    bne       match20         ; branch if not
                    dec       <lsn            ; borrow from the high byte
match20             lbsr      seeksec         ; read that sector again
                    sty       <seclen         ; save the number of bytes read
match30             ldd       <lsn            ; get the high part of the sector number
                    std       <oldlsn         ; make it the sector to return to
                    lda       <lsn+2          ; get its low byte
                    sta       <oldlsn+2       ; save that as well
match40             lbsr      display         ; show the sector

* highlight the first matching byte. The low digit of its offset in
* the sector gives the column and the high digit gives the row
                    ldd       <findptr        ; get the address after the first matching byte
                    subd      #1              ; step back to the matching byte
                    std       <edbufptr       ; make it the position to highlight
                    subd      <buffptr        ; get its offset in the sector
                    pshs      b               ; save the offset for finding the row
                    andb      #$0F            ; keep the column number
                    pshs      b               ; save it for the hexadecimal column
                    addb      #$58            ; add the first column of the character dump
                    stb       <asciicol       ; save the character column
                    puls      b               ; recover the column number
                    lda       #$03            ; each byte takes three columns
                    mul                       ; find the distance across the hexadecimal dump
                    addb      #$25            ; add its first column
                    stb       <hexcol         ; save the hexadecimal column
                    puls      b               ; recover the offset in the sector
                    andb      #$F0            ; keep the row number in the high digit
                    lsrb                      ; shift it down four places
                    lsrb                      ; second place
                    lsrb                      ; third place
                    lsrb                      ; last place
                    addb      #$23            ; add the top row of the dump
                    stb       <rownum         ; save the row to highlight
                    lbsr      revdisp         ; turn reverse video on
                    lbsr      eddisply        ; show the first matching byte in both dumps
                    lbsr      normdisp        ; turn reverse video off
                    clr       <rownum         ; reset the row number for the next display
                    lbra      exitfind        ; turn echo off and get the next command

* the N command: find the next occurrence of the target. The search
* carries on after the last match, or from the start of the sector if
* a different sector has been read since
next                tst       <TargLen        ; see whether there is a target to search for
                    lbeq      getcmd          ; branch if not
                    lbsr      movecmd         ; move to the command line
                    leax      >srchmess,pcr   ; point at the searching message
                    lbsr      pstring         ; show it
                    ldx       <findptr        ; get the place to resume from
                    lbeq      gofind          ; branch if there is none to search the whole sector
                    lbra      find120         ; carry on from the byte after the last match

* the D command: show the file length and change it. The new length is
* typed as up to eight hexadecimal digits, and an empty reply leaves
* it alone. Confirmation is asked for before the change
diddle              lbsr      movecmd         ; move to the command line
                    leax      >lenmess,pcr    ; point at the current length heading
                    lbsr      pstring         ; show it
                    com       <zeroflag       ; suppress leading zeros
                    leay      >i.o.buff,u     ; build the number in the work buffer
                    ldd       <FileLen        ; get the high half of the file length
                    lbsr      convert1        ; convert the first byte to two digits
                    tfr       b,a             ; get the second byte
                    lbsr      convert1        ; convert it to two digits
                    ldd       <FileLen+2      ; get the low half of the file length
                    lbsr      convert1        ; convert the third byte to two digits
                    clr       <zeroflag       ; always show both digits of the last byte
                    tfr       b,a             ; get the last byte
                    lbsr      convert1        ; convert it to two digits
                    ldd       #C$SPAC*256+C$SPAC ; get two spaces
                    std       ,y++            ; put them after the number
                    std       ,y++            ; add two more
                    leax      >i.o.buff,u     ; point at the start of the text
                    stx       <bytsread       ; save it for the subtraction
                    tfr       y,d             ; get the end of the text
                    subd      <bytsread       ; find the number of characters to show
                    tfr       d,y             ; make it the length to write
                    lbsr      writeout        ; show the current length
                    leax      >newmess,pcr    ; point at the new length prompt
                    lbsr      pstring         ; show it
                    ldy       #9              ; allow eight digits and a carriage return
                    lbsr      MakeHex         ; read the new length into HexBuff
                    bcs       diddle          ; ask again if the reply was wrong
                    ldd       #$2037          ; start of the row below the command line
                    lbsr      movecurs        ; move the cursor there
                    lbsr      rusure10        ; ask for confirmation
                    lbne      getcmd          ; branch if the reply was not yes
                    ldx       <HexBuff        ; get the high half of the new length
                    ldu       <HexBuff+2      ; get the low half
                    ldb       #SS.Size        ; select the file size call
                    lda       <inpath         ; get the path of the file being edited
                    os9       I$SetStt        ; set the new file length
                    lbcs      error           ; branch if that failed
                    stx       <FileLen        ; save the high half of the new length
                    stu       <FileLen+2      ; save the low half
                    ldu       <Usave          ; recover the data area pointer

* make sure the sector shown is still inside the file, which may now
* be shorter. The upper three bytes of the length are the number of
* whole sectors. If the sector is beyond the end, show the last sector
* instead
                    lda       <FileLen        ; get the high byte of the new length
                    cmpa      <lsn            ; compare it with that of the current sector number
                    bcs       RstLSN          ; branch if the sector is now beyond the end
                    bne       diddled         ; branch if the sector is still inside
                    ldd       <FileLen+1      ; get the number of whole sectors in the file
                    cmpd      <lsn+1          ; compare it with the low half of the sector number
                    bls       RstLSN10        ; branch if the sector is at or beyond the end
diddled             lbra      readloop        ; read and show the current sector

* set the current sector to the last one in the file
RstLSN              sta       <lsn            ; use the high byte of the new length
                    ldd       <FileLen+1      ; get the number of whole sectors in the file
RstLSN10            tst       <FileLen+3      ; see whether there is a part sector at the end
                    bne       RstLSN20        ; branch if so as it is the last sector
                    subd      #1              ; step back to the last whole sector
RstLSN20            std       <lsn+1          ; make it the current sector
                    cmpd      #$FFFF          ; see whether the subtraction borrowed
                    bne       diddled         ; branch if not
                    dec       <lsn            ; borrow from the high byte
                    bra       diddled         ; go and show the sector

* the P command: save the current sector number on the sector stack,
* which holds up to 16 entries of three bytes. The number is stored
* first and only counted if it is not the same as the entry before
push                lda       <StackCnt       ; get the number of sectors on the stack
                    cmpa      #$10            ; see whether all 16 places are used
                    bcc       full            ; branch if so
                    ldb       #$03            ; each entry takes three bytes
                    mul                       ; find the offset of the next free entry
                    leax      >Stack,u        ; point at the sector stack
                    leax      b,x             ; point at the free entry
                    ldd       <lsn            ; get the high part of the sector number
                    std       ,x++            ; store it in the entry
                    lda       <lsn+2          ; get the low byte of the sector number
                    sta       ,x              ; store that as well
                    tst       <StackCnt       ; see whether this is the first entry
                    beq       pushOK          ; branch if so as there is nothing to compare
                    cmpa      -$03,x          ; compare the low byte with the entry before
                    bne       pushOK          ; branch if they differ
                    ldd       <lsn            ; get the high part of the sector number
                    cmpa      -5,x            ; compare the high byte with the entry before
                    beq       pushed          ; branch if it matches to drop the new entry
pushOK              inc       <StackCnt       ; keep the new entry
pushed              lbra      getcmd          ; get the next command

* the sector stack is full. Say so and wait for a key
full                lbsr      movecmd         ; move to the command line
                    leax      >bell,pcr       ; point at the bell and the stack full message
                    lbsr      pstring         ; show it
                    lbsr      read1           ; wait for a key
                    bra       pushed          ; get the next command

* the R command: take the last sector number off the sector stack and
* show that sector
restore             lda       <StackCnt       ; get the number of sectors on the stack
                    beq       pushed          ; branch if there are none
                    ldb       #3              ; each entry takes three bytes
                    mul                       ; find the offset of the next free entry
                    subb      #3              ; step back to the last entry
                    leax      >Stack,u        ; point at the sector stack
                    leax      b,x             ; point at the last entry
                    ldd       ,x++            ; get the high part of its sector number
                    std       <lsn            ; make it the current sector
                    lda       ,x              ; get its low byte
                    sta       <lsn+2          ; store that as well
                    dec       <StackCnt       ; remove the entry from the stack
                    lbra      readloop        ; read and show the sector

* multiply the 16 bit numbers in D and X. The 32 bit answer is
* returned with its high half in Y and its low half in U. D and X are
* kept
mulDbyX             pshs      u,y,x,b,a       ; save the numbers and make room for the answer
                    clr       4,s             ; clear the top byte of the answer
                    lda       3,s             ; get the low byte of the second number
                    mul                       ; multiply the two low bytes
                    std       6,s             ; save the lowest part of the answer
                    ldd       1,s             ; get the low byte of D and the high byte of X
                    mul                       ; multiply them
                    addb      6,s             ; add the high byte of the first product
                    adca      #$00            ; carry into the high byte
                    std       5,s             ; save the middle of the answer
                    ldb       ,s              ; get the high byte of the first number
                    lda       3,s             ; get the low byte of the second number
                    mul                       ; multiply them
                    addd      5,s             ; add the middle of the answer
                    std       5,s             ; save it
                    bcc       mulDX2          ; branch if there was no carry
                    inc       4,s             ; carry into the top byte
mulDX2              lda       ,s              ; get the high byte of the first number
                    ldb       2,s             ; get the high byte of the second number
                    mul                       ; multiply them
                    addd      4,s             ; add the top half of the answer
                    std       4,s             ; save it
                    puls      pc,u,y,x,b,a    ; recover D and X and return the answer in Y and U

* divide the 16 bit number in X by the one in D. The quotient is
* returned in X and the remainder in D
divXbyD             pshs      x,b,a           ; save the dividend and the divisor
                    lda       #$10            ; there are 16 bits to divide
                    pshs      a               ; save the bit count
                    clra                      ; clear the high byte of the remainder
                    clrb                      ; clear the low byte of the remainder
divBitLoop          lsl       4,s             ; shift the top bit out of the dividend
                    rol       3,s             ; shift the high byte as well
                    rolb                      ; bring the bit into the remainder
                    rola                      ; shift the high byte of the remainder
                    cmpd      1,s             ; see whether the divisor will go in
                    bcs       divNextBit      ; branch if not
                    subd      1,s             ; take the divisor from the remainder
                    inc       4,s             ; set this bit of the quotient
divNextBit          dec       ,s              ; count the bits
                    bne       divBitLoop      ; loop until all 16 are done
                    ldx       3,s             ; get the quotient
                    leas      5,s             ; drop the work area
                    rts                       ; return with the remainder in D

* show the range of clusters or sectors held in BAMstart and BAMstop
* on the allocation map line. clustflg is nonzero for clusters and
* chooses the heading. Both numbers are three bytes long
prntBAM             ldd       #$2034          ; start of the allocation map line
                    lbsr      movecurs        ; move the cursor there
                    tst       clustflg        ; see whether clusters or sectors are shown
                    bne       csf9            ; branch if clusters
                    leax      BAMmess1,pcr    ; point at the sector heading
                    bra       csf10           ; go and show it

csf9                leax      BAMmess2,pcr    ; point at the cluster heading
csf10               lbsr      pstring         ; show the heading
                    leay      >i.o.buff,u     ; build the number in the work buffer
                    pshs      y               ; save the address of the text
                    ldd       <BAMstart       ; get the high part of the first number
                    lbsr      convert1        ; convert the first byte to two digits
                    tfr       b,a             ; get the second byte
                    lbsr      convert1        ; convert it to two digits
                    lda       <BAMstart+2     ; get the low byte of the first number
                    lbsr      convert1        ; convert it to two digits
                    lda       ,-y             ; get the last digit
                    ora       #$80            ; mark the end of the text with the top bit
                    sta       ,y              ; put it back
                    ldd       #$3234          ; column 18 of the allocation map line
                    lbsr      movecurs        ; move the cursor there
                    ldx       ,s              ; point at the digits
                    lbsr      pstring         ; show the first number
                    ldy       ,s              ; build the next number in the same place
                    ldd       <BAMstop        ; get the high part of the last number
                    lbsr      convert1        ; convert the first byte to two digits
                    tfr       b,a             ; get the second byte
                    lbsr      convert1        ; convert it to two digits
                    lda       <BAMstop+2      ; get the low byte of the last number
                    lbsr      convert1        ; convert it to two digits
                    lda       ,-y             ; get the last digit
                    ora       #$80            ; mark the end of the text with the top bit
                    sta       ,y              ; put it back
                    ldd       #$3D34          ; column 29 of the allocation map line
                    lbsr      movecurs        ; move the cursor there
                    puls      x               ; point at the digits
                    lbsr      pstring         ; show the last number
                    rts                       ; return to the display

* the ! command: choose whether the allocation map line counts in
* clusters or sectors
togCS               com       <clustflg       ; swap between clusters and sectors
                    lbra      cReturn         ; clear the screen and show the sector again

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module

                    end                       ; end of the source
