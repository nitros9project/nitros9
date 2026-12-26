********************************************************************
* Dir - Show directory
*
* This dir initially started from the dir command that came with
* the OS-9 Level Two package, then incorporated Glenside's Y2K
* fix.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  10      1999/05/11  Boisy G. Pitre
* Incorporated Glenside Y2K fixes.
*
*  11      2003/01/14  Boisy G. Pitre
* Made option handling more flexible, now they must be preceeded
* by a dash.
*
*  11      2003/01/14  Boisy G. Pitre
* Made option handling more flexible, now they must be preceeded
* by a dash.
*
*  11r1    2005/04/19  Boisy G. Pitre
* Made column width code more robust.
*
*  12      2005/11/22  Boisy G. Pitre
* -e option now uses SS.FDInf for portability to other file managers
*
*  13      2025/12/06  Boisy G. Pitre
* Fix issue where dir -e output would go into 32 column mode when piped.

*  14      2026/11/08
* Use SS.ReadDir for file-manager-independent directory enumeration.

;;; dir
;;;
;;; Syntax: dir [<opts>] [<path>]
;;; Function: Displays formatted list of the file names in a directory
;;; Parameters:
;;;     -e  extended directory listing
;;;     -x  execution directory

                    nam       Dir
                    ttl       Show directory

* Disassembled 99/04/11 16:36:40 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile
                    use       readdir.d ; include shared definitions or implementation
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       14        ; set assembly value

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
nextdir             rmb       2               ; the directory name being listed
dircount            rmb       1               ; the number of names on the command line
dirpath             rmb       1               ; the path to the directory
extended            rmb       1               ; nonzero for an extended listing
addmode             rmb       1               ; the execution permission when listing the execution directory
digitseen           rmb       2               ; nonzero once a hexadecimal number has shown a digit
colwidth            rmb       1               ; the width of a column of names
lastcol             rmb       1               ; the last place a column of names may start
narrow              rmb       1               ; nonzero on a screen of 51 columns or fewer
bufptr              rmb       2               ; the next free place in the line buffer
date                rmb       3               ; the year month and day now
time                rmb       3               ; the hour minute and second now
dent                rmb       RD.Size         ; the directory entry being shown
linebuff            rmb       530             ; the line buffer
size                equ       .               ; the size of the data area

colsize             equ       16              ; the usual column width

name                fcs       /Dir/           ; module name
                    fcb       edition         ; module edition

DirOf               fcb       C$LF            ; start the heading on a new line
                    fcs       " Directory of " ; introduce the directory name
Dot                 fcc       "."             ; the current directory when no name is given
                    fcb       C$CR            ; end of the name
WHeader             fcb       C$CR,C$LF       ; start the wide extended heading on a new line
                    fcc       "Owner  Last modified   Attributes   ID   Bytecount Name" ; name each column
                    fcb       C$CR,C$LF       ; end the line
                    fcc       "----- ---------------- ---------- ------ --------- ----" ; underline each column
                    fcb       C$CR,C$LF       ; end the line
WHeaderL            equ       *-WHeader       ; the length of the wide extended heading
NHeader             fcb       C$CR,C$LF       ; start the narrow extended heading on a new line
                    fcc       "Modified on  Owner   Name" ; name the columns of the first line
                    fcb       C$CR,C$LF       ; end the line
                    fcc       "  Attr       ID      Size" ; name the columns of the second line
                    fcb       C$CR,C$LF       ; end the line
                    fcc       "===============================" ; underline the heading
                    fcb       C$CR            ; end the line
                    fcb       C$LF            ; and move down
NHeaderL            equ       *-NHeader       ; the length of the narrow extended heading

start               leay      <linebuff,u     ; point at the line buffer
                    sty       <bufptr         ; and start filling it from the beginning
                    clr       <addmode        ; list the data directory unless told otherwise
                    clr       <extended       ; give the short listing unless told otherwise
                    clr       <narrow         ; assume a wide screen
                    clr       <dircount       ; no directory names seen yet
                    pshs      y,x,b,a         ; save the parameter pointers
                    ldd       #$01*256+SS.ScSiz ; ask the standard output for its screen size
* Ed13 fix: load X BEFORE calling I$GetStt in case some drivers (like piper) simply return carry clear
* and do nothing in their I$GetStt routine.
                    ldx       #80             ; assume 80 columns if the driver does not say
                    os9       I$GetStt        ; get the screen size
* If the getstat fails, X remains 80. If it works, X contains the width of the device. Either way
* there's no point in checking.
                    tfr       x,d             ; move the width into B
                    cmpb      #51             ; is the screen wider than 51 columns
                    bhi       higher          ; branch if so
                    inc       <narrow         ; otherwise use the narrow layouts
                    lda       #10             ; with columns 10 wide
                    fcb       $8C             ; cmpx immediate to skip the next instruction
higher              lda       #16             ; or columns 16 wide on a wide screen
                    pshs      a               ; put the column width on the stack
                    subb      ,s+             ; the last column may start one width from the edge
                    std       <colwidth       ; save the column width and the last column
                    puls      y,x,b,a         ; restore the parameter pointers
                    pshs      x               ; save the start of the command line
                    lbsr      GetOpts         ; take the options out of the command line
                    puls      x               ; back to the start of the command line
                    lbsr      SkipSpcs        ; skip the spaces before the name
                    cmpa      #C$CR           ; is there a directory name
                    bne       opendir         ; branch if so
                    leax      >Dot,pcr        ; otherwise list the current directory
opendir             stx       <nextdir        ; remember the name for the heading
                    lda       #DIR.+READ.     ; open the directory for reading
                    ora       <addmode        ; in the execution directory if asked for
                    pshs      x,a             ; save the mode and the name
                    os9       I$Open          ; open the directory
                    sta       <dirpath        ; save the path
                    puls      x,a             ; restore the mode and the name
                    lbcs      Finish          ; branch if it could not be opened
                    os9       I$ChgDir        ; make it the data directory
                    lbcs      Finish          ; branch if that failed
                    pshs      x               ; save the end of the name
                    leay      >DirOf,pcr      ; point at the start of the heading
                    lbsr      PutStr          ; and put it in the line buffer
                    ldx       <nextdir        ; point at the directory name
CopyName            lda       ,x+             ; get a character of the name
                    lbsr      PutNBuf         ; and put it in the line buffer
                    cmpx      ,s              ; is that the end of the name
                    bcs       CopyName        ; branch if not
                    leas      $02,s           ; drop the end of the name
                    lbsr      PutSpace        ; separate the name from the time
                    lbsr      PutSpace        ; with two spaces
                    leax      date,u          ; point at the date buffer
                    os9       F$Time          ; get the time now
                    leax      <time,u         ; point at the hour
                    lbsr      ShowDate        ; show the date or just the time
                    lbsr      CRnWrite        ; write out the heading
                    tst       <extended       ; is this an extended listing
                    beq       StartRead       ; branch if not
                    tst       <narrow         ; is the screen narrow
                    bne       NarrowHdr       ; branch if so
                    leax      >WHeader,pcr    ; point at the wide heading
                    ldy       #WHeaderL       ; and get its length
                    bra       WriteHdr        ; write it out
NarrowHdr           leax      >NHeader,pcr    ; point at the narrow heading
                    ldy       #NHeaderL       ; and get its length
WriteHdr            lda       #$01            ; to the standard output
                    os9       I$Write         ; write the column heading
StartRead           bra       NextEntry       ; read the first entry
ShowEntry           tst       <extended       ; is this an extended listing
                    bne       LongEntry       ; branch if so
                    leay      <dent,u         ; point at the name
                    lbsr      PutStr          ; and put it in the line buffer
PadColumn           lbsr      PutSpace        ; pad the name with a space
                    ldb       <bufptr+1       ; get the place in the line buffer
                    subb      #linebuff       ; as the column on the screen
                    cmpb      <lastcol        ; is it past the last column a name may start in
                    bhi       EndLine         ; branch if so to start a new line
ColumnLoop          subb      <colwidth       ; step back a column at a time
                    bhi       ColumnLoop      ; until at or before the start of the line
                    bne       PadColumn       ; keep padding unless at the start of a column
                    bra       NextEntry       ; go on to the next entry
LongEntry           tst       <narrow         ; are we on a narrow screen
                    bne       NarrowExt       ; branch if so

* Wide extended output
                    ldd       <dent+RD.Owner  ; get the owner
                    clr       <digitseen      ; blank its leading zeros
                    bsr       HexWord         ; and show it
                    lbsr      PutSpace        ; separate the columns
                    lbsr      ShowModified    ; show the date and time last modified
                    lbsr      PutSpace        ; separate the columns
                    lbsr      ShowAttr        ; show the attributes
                    lbsr      PutSpace        ; separate the columns
                    lbsr      PutSpace        ; with two spaces
                    bsr       ShowID          ; show the file identifier
                    bsr       ShowBytes       ; show the size in bytes
                    leay      <dent,u         ; point at the name
                    lbsr      PutStr          ; and put it last on the line
EndLine             lbsr      CRnWrite        ; write out the line
                    bra       NextEntry       ; go on to the next entry

* Narrow extended output
NarrowExt           lbsr      ShowModified    ; show the date and time last modified
                    ldd       <dent+RD.Owner  ; get the owner
                    clr       <digitseen      ; blank its leading zeros
                    bsr       HexWord         ; and show it
                    lbsr      PutSpace        ; separate the columns
                    leay      <dent,u         ; point at the name
                    lbsr      PutStr          ; and put it in the line buffer
                    lbsr      CRnWrite        ; write out the first line
                    lbsr      ShowAttr        ; show the attributes
                    bsr       PutSpace        ; separate the columns
                    bsr       PutSpace        ; with two spaces
                    bsr       ShowID          ; show the file identifier
                    bsr       ShowBytes       ; show the size in bytes
                    lbsr      CRnWrite        ; write out the second line
NextEntry           leax      <dent,u         ; point at the entry buffer
                    ldy       #RD.NameSize    ; ask for only the name
                    tst       <extended       ; is this an extended listing
                    beq       RDCall          ; branch if not
                    ldy       #RD.Size        ; otherwise ask for the whole entry
RDCall              lda       <dirpath        ; from the directory
                    ldb       #SS.ReadDir     ; ask the file manager for the next entry
                    os9       I$GetStt        ; read it into the entry buffer
                    lbcc      ShowEntry       ; branch if there is one to show
                    cmpb      #E$EOF          ; is that the end of the directory
                    bne       Finish          ; branch if not to report the error
                    clrb                      ; the end is not an error
Finish              lbsr      CRnWrite        ; write out what is left in the line buffer
Exit                os9       F$Exit          ; and exit with the status in B

* Show the three byte file identifier in hexadecimal then a space
ShowID              lda       <dent+RD.ID     ; get the high byte
                    bsr       HexByteNew      ; show it with its leading zeros blank
                    ldd       <dent+RD.ID+1   ; get the low two bytes and fall into HexWord

* Show D in hexadecimal then a space and always show the last digit
HexWord             bsr       HexByte         ; show the high byte
                    tfr       b,a             ; move the low byte into A
                    bsr       HexHigh         ; show its high digit
                    inc       <digitseen      ; always show the last digit
                    bsr       HexLow          ; show the low digit
                    bra       PutSpace        ; and finish with a space

* Show the four byte size in hexadecimal as two halves with a space between
ShowBytes           ldd       <dent+RD.Bytes  ; get the high half
                    bsr       HexByteNew      ; show its high byte with its leading zeros blank
                    tfr       b,a             ; move the low byte into A
                    bsr       HexByte         ; and show it
                    bsr       PutSpace        ; separate the halves
                    ldd       <dent+RD.Bytes+2 ; get the low half
                    bra       HexWord         ; and show it

* Show the high digit of A in hexadecimal and keep A
HexHigh             pshs      a               ; save the byte
                    lsra                      ; move the high digit down
                    lsra                      ; a bit
                    lsra                      ; at a
                    lsra                      ; time
                    bsr       HexDigit        ; show it
                    puls      pc,a            ; restore the byte and return

* Show A as two hexadecimal digits and blank leading zeros from here on
HexByteNew          clr       <digitseen      ; no digit shown yet
* Show A as two hexadecimal digits
HexByte             bsr       HexHigh         ; show the high digit
* Show the low digit of A in hexadecimal
HexLow              anda      #$0F            ; keep the low digit
* Show the digit in A or a space for a leading zero
HexDigit            tsta                      ; is the digit zero
                    beq       HexSeen         ; branch if so
                    sta       <digitseen      ; a nonzero digit has been shown
HexSeen             tst       <digitseen      ; has any digit been shown yet
                    bne       HexChar         ; branch if so to show this one
                    lda       #C$SPAC         ; otherwise show a space for the leading zero
                    bra       PutNBuf         ; in the line buffer
HexChar             adda      #'0             ; turn the digit into a character
                    cmpa      #'9             ; is it a decimal digit
                    bls       PutNBuf         ; branch if so to put it in the line buffer
                    adda      #'A-'9-1        ; otherwise make it a letter
                    bra       PutNBuf         ; and put it in the line buffer
PutSpace            lda       #C$SPAC         ; put a space in the line buffer

* Entry: A = char to put in buffer
PutNBuf             pshs      x               ; save the caller's X
                    ldx       <bufptr         ; get the next free place in the line buffer
                    cmpx      #linebuff+80    ; is the line full
                    bne       PutOk           ; branch if not
                    bsr       WriteBuf        ; otherwise write it out
                    ldx       <bufptr         ; and start again at the beginning
PutOk               sta       ,x+             ; put the character in the line buffer
                    stx       <bufptr         ; and save the next free place
                    puls      pc,x            ; restore X and return

PermMask            fcc       "dsewrewr"      ; the letter for each attribute bit from the top
                    fcb       $FF             ; end of the letters

* Show the attribute byte as letters with a dash for each bit that is clear
ShowAttr            ldb       <dent+RD.Attr   ; get the attributes
                    leax      <PermMask,pcr   ; point at the letters
                    lda       ,x+             ; get the first letter
AttrLoop            lslb                      ; move the next attribute bit into the carry
                    bcs       AttrPut         ; branch if it is set to show its letter
                    lda       #'-             ; otherwise show a dash
AttrPut             bsr       PutNBuf         ; put it in the line buffer
                    lda       ,x+             ; get the next letter
                    bpl       AttrLoop        ; branch until the end of the letters
                    rts                       ; return

* Put hi-bit terminated string at Y into line buffer
PutStr              lda       ,y              ; get a character
                    anda      #$7F            ; without the end of string bit
                    bsr       PutNBuf         ; put it in the line buffer
                    lda       ,y+             ; get the character again
                    bpl       PutStr          ; branch until the end of the string
                    rts                       ; return

WriteBuf            pshs      y,x,b,a         ; save the registers
                    bra       DoWrite         ; write out the line as it is
CRnWrite            pshs      y,x,b,a         ; save the registers
                    lda       #C$CR           ; end the line
                    bsr       PutNBuf         ; in the line buffer
DoWrite             leax      <linebuff,u     ; point at the line buffer
                    stx       <bufptr         ; and empty it
                    ldy       #80             ; write a line of up to 80 characters
                    lda       #$01            ; to the standard output
                    os9       I$WritLn        ; write it
                    puls      pc,y,x,b,a      ; restore the registers and return

* Show the date and time the entry was last modified
ShowModified        leax      <dent+RD.Modified,u ; point at the date last modified
* Show the date and time at X
ShowStamp           bsr       ShowYear        ; show the year
                    bsr       SlashByte       ; show the month
                    bsr       SlashByte       ; show the day
                    bsr       PutSpace        ; separate the date from the time
                    bsr       Byte2ASC        ; show the hour
                    tst       <narrow         ; is the screen narrow
                    beq       WideTime        ; branch if not
                    bsr       Byte2ASC        ; show the minute without a colon
                    bra       PutSpace        ; and finish with a space
WideTime            bsr       DoColon         ; show a colon and the minute
                    bra       PutSpace        ; and finish with a space
SlashByte           lda       #'/             ; separate the parts of the date with a slash
                    bra       PutThenByte     ; and show the next one

ShowDate            tst       <narrow         ; are we on a narrow screen
                    bne       ShowTime        ; branch if so to show only the time
                    leax      date,u          ; otherwise point at the date
                    bra       ShowStamp       ; and show the date and the time
ShowTime            bsr       Byte2ASC        ; show the hour
DoColon             lda       #':             ; separate the hour from the minute
PutThenByte         bsr       PutNBuf         ; put the separator in the line buffer
                    bra       Byte2ASC        ; and show the next byte

* Show the year at X with its century which is 19 below 100 and 20 from 100
ShowYear            lda       #'.+128         ; count the hundreds from one below the century
                    ldb       ,x              ; get the year since 1900
CenturyLoop         inca                      ; count a hundred
                    subb      #100            ; take it off
                    bcc       CenturyLoop     ; branch until the year goes below zero
                    stb       ,x              ; save the year in the century less 100
                    tfr       a,b             ; the century, which TwoDigits shows as 19 or 20
                    tst       <narrow         ; is the screen narrow
                    bne       YearDigits      ; branch if so to leave out the century
                    bsr       TwoDigits       ; show the century
YearDigits          ldb       ,x+             ; get the year in the century
                    bra       TwoDigits       ; and show it as two digits

* Get byte at X and put ASCII value in buffer
Byte2ASC            ldb       ,x+             ; get the byte
                    lda       #'0-1           ; count the hundreds from one below zero
HundredsLoop        inca                      ; count a hundred
                    subb      #100            ; take it off
                    bcc       HundredsLoop    ; branch until the value goes below zero
                    cmpa      #'0             ; are there any hundreds
                    beq       TwoDigits       ; branch if not to leave the digit out
                    lbsr      PutNBuf         ; otherwise show the hundreds
* Show B as two decimal digits where B holds the value less 100
TwoDigits           lda       #'9+1           ; count the tens down from one above nine
TensLoop            deca                      ; count a ten
                    addb      #10             ; add it back
                    bcc       TensLoop        ; branch until the value is back above zero
                    lbsr      PutNBuf         ; show the tens
                    tfr       b,a             ; move the units into A
                    adda      #'0             ; turn them into a character
                    lbra      PutNBuf         ; and show them

* Entry: X = ptr to line to start parsing
GetOpts             lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       OptsDone        ; branch if so
                    cmpa      #'-             ; is it an option
                    beq       GetDash         ; branch if so
* Must be dir name, skip
                    inc       <dircount       ; count the directory name
                    bsr       SkipNSpc        ; skip over it
ChkDash             bsr       SkipSpcs        ; skip the spaces after it
                    bra       GetOpts         ; and look at what follows
OptsDone            rts                       ; return

GetDash             lda       #C$SPAC         ; blank out the dash
                    sta       -1,x            ; so the option is not taken for a name
GetDash2            ldd       ,x+             ; get the option letter and the character after it
                    ora       #$20            ; make the letter lowercase
IsItE               cmpa      #'e             ; is it an extended listing
                    bne       IsItX           ; branch if not
                    sta       <extended       ; ask for an extended listing
                    bra       FixCmdLn        ; and blank out the letter
IsItX               cmpa      #'x             ; is it the execution directory
                    beq       ItIsX           ; branch if so
                    ldb       #E$IllArg       ; otherwise the option is not known
                    lbra      Exit            ; so exit with an error
ItIsX               lda       #EXEC.          ; ask for the execution directory
                    sta       <addmode        ; when the directory is opened
FixCmdLn            lda       #C$SPAC         ; blank out the letter
                    sta       -1,x            ; so it is not taken for a name
                    cmpb      #'0             ; is the next character a letter or digit
                    blt       ChkDash         ; branch if not to end the option
                    bra       GetDash         ; otherwise take it as another option letter

* Skip the spaces at X and leave X at the next character with A holding it
SkipSpcs            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; branch if so
                    leax      -1,x            ; back up to the character
                    rts                       ; return

* Skip the name at X and leave X at the space or carriage return after it
SkipNSpc            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipNRTS        ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       SkipNSpc        ; branch if not
SkipNRTS            leax      -1,x            ; back up to the character
                    rts                       ; return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
