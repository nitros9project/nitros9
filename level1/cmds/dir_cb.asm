* DIR Edition #8 - Released Mar. 12/2000
* Added the '-c' option, which stands for case insensitive. This means that
*  wildcard filename matches do not care as to whether the filenames are
* upper or lowercase, when compared to the wildcard filename search you
* specified. There still are some quirks to using the '*' wildcard in some
* cases... I am still tracking down why that is happening.
*
* DIR Edition #7 - Released Jan. 16/2000
*
* This is a new version of the DIR command, based on the version Alan Dekok
*  did with wildcarding. It fixes the year to work with modern clock drivers,
*  allowing from 1900-2155. It also fixes the help message, and changes the
* edition # to 7. It should work with all version of OS9/NitrOS9/PowerBoost.
*
* -Curtis-
*
* Edition #7: (L. Curtis Boyle)
* 2000/01/15: Fixed help message bug.
* 2000/01/16: Fixed year output to handle 1900-2155
*
* Edition #8 (Curtis)
* 2000/03/11  Fixed Bad Filename error
* 2000/03/12  Added -c option (case insensitive filematching)

* Need to do 1 things:
*   Fix '*' wildcards (ex. DIR *.lzh returns completely different than
*      DIR *lzh - 1st only does files with ONE '.' char, 2nd does mix of ONE
*      and >1, but not all the same as first example???)

                    nam       dir
                    ttl       program module

* Disassembled 94/11/18 12:51:39 by Alan DeKok

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
                    mod       eom,name,tylg,atrv,start,size ; module header

* paths, pointers and flags. The flags are zero for no unless noted
dirpath             rmb       1               ; the path to the directory
rawpath             rmb       1               ; the path to the raw drive for reading file descriptors
dirname             rmb       2               ; pointer to the name of the directory being listed
parmend             rmb       2               ; pointer to where the next parameter starts
pattern             rmb       2               ; pointer to the pattern that names must match
nocase              rmb       1               ; nonzero to ignore case when matching names
matched             rmb       1               ; nonzero when the name matched the pattern
shown               rmb       1               ; nonzero once the current name has been written
needfd              rmb       1               ; nonzero when the file descriptors are needed
wildcard            rmb       1               ; nonzero when a pattern was given
extended            rmb       1               ; nonzero for an extended listing
dirsonly            rmb       1               ; nonzero to list only directories
filesonly           rmb       1               ; nonzero to leave out directories
multicol            rmb       1               ; nonzero for several names on a line
scrwidth            rmb       1               ; the line width used for columns of names
colsleft            rmb       1               ; the columns left on the current line
namelen             rmb       2               ; the length of the current name in the first byte only
namechar            rmb       1               ; the character of the name being compared
patchar             rmb       1               ; the character of the pattern being compared
openmode            rmb       1               ; the access mode for opening the directory

* the first 13 bytes of the file descriptor. They are read only when
* an option needs them, and must stay in the order of FD.ATT to FD.SIZ
fileattr            rmb       1               ; the file attributes
fileowner           rmb       2               ; the user number of the owner
filedate            rmb       5               ; the date and time last modified
linkcount           rmb       1               ; the link count which is read but never used
filesize            rmb       4               ; the size of the file in bytes

* the output line for one entry. An extended listing fills in every
* column. The fields must stay in this order because the line is
* written in one piece, and the name is read straight into its place
* at the end
linebuff            rmb       1               ; the space that starts the output line
ownertext           rmb       6               ; the owner in four hexadecimal digits and two spaces
datetext            rmb       17              ; the date and time last modified
attrtext            rmb       10              ; the eight attribute letters and two spaces
sectortext          rmb       8               ; the descriptor sector in six hexadecimal digits and two spaces
sizetext            rmb       8               ; the file size in eight hexadecimal digits
sizegap             rmb       1               ; a space before the name
entryname           rmb       25              ; the file name read from the directory
namerest            rmb       1               ; more of the longest name
nametail            rmb       4               ; the rest of the longest name and its carriage return

* the byte offset of the file descriptor on the raw drive. The three
* byte sector number read from the directory followed by a zero byte
* is the sector number times 256
filesect            rmb       2               ; the high two bytes of the descriptor sector number
sectlow             rmb       1               ; the low byte of the descriptor sector number
seekzero            rmb       1               ; always zero to make the sector number a byte offset
AllFlag             rmb       1               ; the first character of names to hide or zero to show all
                    rmb       256             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /dir/           ; module name
                    fcb       $08             ; module edition

* program entry. X points at the command line. Set the defaults, then
* take each parameter as options or as a name. B gathers the access
* mode throughout
start               ldd       #1*256+80       ; list several names on a line of 80 columns
                    std       <multicol       ; unless told otherwise
                    lda       #'.             ; hide names that start with a period
                    sta       <AllFlag        ; unless told otherwise
                    clra                      ; clear both bytes
                    clrb                      ; of the flags
                    std       <dirsonly       ; list directories and plain files alike
                    std       <wildcard       ; no pattern and no extended listing yet
                    sta       <nocase         ; match names with case significant
                    leay      >CurrentDir,pc  ; point at the name of the current directory
                    sty       <dirname        ; and list it unless a name is given
                    ldb       #READ.          ; open the directory for reading
                    clr       <seekzero       ; make sector numbers into byte offsets

* take the next parameter. X points into the command line and B holds
* the access mode. Options and names may come in any order, and the
* last directory name is the one listed
ParamLoop           lda       ,x              ; get the next character of the command line
                    cmpa      #C$CR           ; is it the end of the command line
                    beq       OpenDir         ; branch if so to start the listing
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipParamSpace  ; branch if so to skip it
                    pshs      x               ; save the start of this parameter
ParamEndLoop        lda       ,x+             ; get a character of the parameter
                    cmpa      #C$SPAC         ; does a space end it
                    beq       GotParamEnd     ; branch if so
                    cmpa      #C$CR           ; does the command line end here
                    bne       ParamEndLoop    ; branch if not to keep looking
                    leax      -1,x            ; step back to the carriage return
GotParamEnd         stx       <parmend        ; remember where to look for the next parameter
                    puls      x               ; back to the start of this parameter
                    lda       ,x              ; get its first character
                    cmpa      #'-             ; does it start an option
                    bne       NameParam       ; branch if not to take it as a name
                    lbsr      OptionLoop      ; set the flags for the option letters
                    bra       NextParam       ; go on to the next parameter

NameParam           lbsr      ParseName       ; split the name into directory and pattern
NextParam           ldx       <parmend        ; go on from the end of this parameter
                    bra       ParamLoop       ; look for another parameter

SkipParamSpace      leax      1,x             ; step over the space
                    bra       ParamLoop       ; look at the next character

* the command line is done. B holds the access mode. Work out the line
* width from the screen size, rounded down to 80, 60, 48 or 32
* columns. A narrower screen gets one name on a line, and a device
* with no screen size gets 80 columns
OpenDir             stb       <openmode       ; save the access mode built from the options
                    ldb       <extended       ; an extended listing needs the file descriptors
                    orb       <dirsonly       ; so does listing only directories
                    orb       <filesonly      ; and so does leaving them out
                    stb       <needfd         ; remember whether any of them was asked for
                    tst       <multicol       ; are several names wanted on a line
                    beq       OpenDirPath     ; branch if not as the width does not matter
                    pshs      x,a             ; save the registers over the call
                    lda       #1              ; ask the standard output
                    ldb       #SS.ScSiz       ; for its screen size
                    os9       I$GetStt        ; get the width in X
                    bcs       SizeErr         ; branch if that failed
                    tfr       x,d             ; move the width into B
                    cmpb      #80             ; is the screen at least 80 columns wide
                    bhs       WidthDone       ; branch if so to keep the default of 80
                    lda       #60             ; try a width of 60
                    cmpb      #60             ; is the screen that wide
                    bhs       SetWidth        ; branch if so to use it
                    lda       #48             ; try a width of 48
                    cmpb      #48             ; is the screen that wide
                    bhs       SetWidth        ; branch if so to use it
                    lda       #32             ; try a width of 32
                    cmpb      #32             ; is the screen that wide
                    bhs       SetWidth        ; branch if so to use it
                    clr       <multicol       ; otherwise list one name on a line
                    bra       SetWidth        ; and save a width that will not be used

SizeErr             cmpb      #E$UnkSvc       ; does the device have no screen size
                    beq       WidthDone       ; branch if so to keep the default width
                    lbra      Finish          ; otherwise exit with the error

SetWidth            sta       <scrwidth       ; save the width to use
WidthDone           andcc     #^Carry         ; no error from here on
                    puls      x,a             ; restore the registers

* open the directory, make it the current directory, and open the raw
* drive too when the file descriptors are needed. The device name @
* then means the drive that holds the directory
OpenDirPath         lda       <openmode       ; get the access mode
                    ora       #DIR.           ; to open a directory
                    ldx       <dirname        ; point at the directory name
                    os9       I$Open          ; open the directory
                    lbcs      Finish          ; branch if that failed
                    sta       <dirpath        ; save the path to the directory
                    ldx       <dirname        ; point at the directory name again
                    lda       <openmode       ; in the same data or execution mode
                    os9       I$ChgDir        ; make it the current directory
                    tst       <needfd         ; are the file descriptors needed
                    beq       ShowHeading     ; branch if not
                    lda       <openmode       ; get the access mode
                    leax      >RawName,pc     ; point at the name of the raw device
                    os9       I$Open          ; open the drive that holds the directory
                    lbcs      Finish          ; branch if that failed
                    sta       <rawpath        ; save the path to the raw drive

* write the heading for an extended listing or one in columns. When
* ignoring case this is also where the pattern is made capitals, so a
* listing with one entry on a line misses that step
ShowHeading         lda       <scrwidth       ; get the line width
                    sta       <colsleft       ; start with a whole line free
                    lda       <extended       ; an extended listing has a heading
                    ora       <multicol       ; and so does a listing in columns
                    beq       NextEntry       ; branch if this is neither
                    leax      >DirOf,pc       ; point at the start of the heading
                    ldy       #LongHeading-DirOf ; and get its length
                    lda       #$01            ; to the standard output
                    os9       I$Write         ; write the start of the heading
                    lbcs      Finish          ; branch if that failed
                    leay      <linebuff,u     ; build the name in the line buffer
                    ldx       <dirname        ; point at the directory name
CopyDirLoop         lda       ,x+             ; get a character of the directory name
                    sta       ,y+             ; copy it to the line buffer
                    cmpa      #C$CR           ; is that the end of the name
                    bne       CopyDirLoop     ; branch if not
                    tst       <wildcard       ; was a pattern given
                    beq       WriteDirName    ; branch if not
                    lda       #'/             ; put a slash before the pattern
                    sta       -1,y            ; in place of the carriage return
                    ldx       <pattern        ; point at the pattern
CopyPatternLoop     lda       ,x+             ; get a character of the pattern
                    lbsr      ForcUppr        ; make it a capital when ignoring case
                    sta       -1,x            ; put it back so names compare with capitals
                    sta       ,y+             ; copy it to the line buffer
                    cmpa      #C$CR           ; is that the end of the pattern
                    bne       CopyPatternLoop ; branch if not
WriteDirName        leax      <linebuff,u     ; point at the finished name
                    ldy       #255            ; allow for a long name
                    lda       #$01            ; to the standard output
                    os9       I$WritLn        ; write the name to end the heading
                    tst       <extended       ; is this an extended listing
                    beq       NextEntry       ; branch if not
                    ldd       #1*256+2        ; two lines to the standard output
                    leax      >LongHeading,pc ; point at the column headings
                    lbsr      WriteLines      ; write them
                    lbcs      Finish          ; branch if that failed

* main loop. Read the next directory entry, skip deleted and hidden
* names, and turn the name into plain characters ended by a carriage
* return
NextEntry           lda       <dirpath        ; read from the directory
                    ldy       #DIR.FD         ; the name field of an entry
                    leax      <entryname,u    ; into the end of the line buffer
                    os9       I$Read          ; read the name
                    lbcs      Finish          ; branch at the end of the directory or on an error
                    ldy       #DIR.SZ-DIR.FD  ; then the sector number of the file descriptor
                    leax      <filesect,u     ; into its own field
                    os9       I$Read          ; read the sector number
                    lbcs      Finish          ; branch if that failed
                    lda       <entryname      ; get the first character of the name
                    beq       NextEntry       ; branch if the entry is deleted
                    cmpa      #$80            ; is it only an end of name bit
                    beq       AllCont         ; branch if so to miss the test for hidden names
                    anda      #$7F            ; drop the end of name bit
                    cmpa      <AllFlag        ; does the name start with the character to hide
                    beq       NextEntry       ; branch if so to leave it out
AllCont             clrb                      ; start counting the name at zero
                    leax      <entryname,u    ; point at the name
NameLengthLoop      lda       ,x+             ; get a character of the name
                    incb                      ; count it
                    cmpa      #$80            ; does it have the end of name bit
                    blo       NameLengthLoop  ; branch if not to keep counting
                    anda      #$7F            ; drop the end of name bit
                    sta       -1,x            ; put the plain character back
                    lda       #C$CR           ; end the name with a carriage return
                    sta       ,x              ; after its last character
                    stb       <namelen        ; save the length of the name
                    tst       <wildcard       ; was a pattern given
                    beq       CheckType       ; branch if not
                    leax      <entryname,u    ; point at the name
                    ldy       <pattern        ; and at the pattern
                    lbsr      MatchName       ; compare them
                    tst       <matched        ; did the name match
                    beq       NextEntry       ; branch if not to leave it out

* read the start of the file descriptor when an option needs it, and
* drop the entries the options leave out
CheckType           tst       <needfd         ; is the file descriptor needed
                    beq       ShowEntry       ; branch if not
                    ldx       <filesect       ; get the high half of the byte offset
                    pshs      u               ; save the data area pointer
                    ldu       <sectlow        ; get the low half of the byte offset
                    lda       <rawpath        ; on the raw drive
                    os9       I$Seek          ; go to the file descriptor
                    lbcs      Finish          ; branch if that failed
                    puls      u               ; restore the data area pointer
                    leax      <fileattr,u     ; point at the descriptor buffer
                    ldy       #FD.SIZ+4       ; get everything up to the file size
                    os9       I$Read          ; read the start of the file descriptor
                    lbcs      Finish          ; branch if that failed
                    lda       <fileattr       ; get the file attributes
                    anda      #DIR.           ; keep only the directory bit
                    tst       <dirsonly       ; are only directories wanted
                    beq       CheckFilesOnly  ; branch if not
                    tsta                      ; is this a directory
                    lbeq      NextEntry       ; branch if not to leave it out
                    bra       ShowEntry       ; go and show it

CheckFilesOnly      tst       <filesonly      ; are directories unwanted
                    beq       ShowEntry       ; branch if not
                    tsta                      ; is this a directory
                    lbne      NextEntry       ; branch if so to leave it out

* show the entry. Names in columns start every 16 columns, and a name
* of 16 characters or more takes two columns
ShowEntry           tst       <multicol       ; are several names wanted on a line
                    beq       SingleEntry     ; branch if not
                    clr       <shown          ; this name has not been written yet
                    ldb       <namelen        ; get the length of the name
                    cmpb      <colsleft       ; will it fit on the current line
                    bge       NewLine         ; branch if not to start a new line
                    inc       <shown          ; the name is about to be written
WriteName           clra                      ; make the length a word
                    tfr       d,y             ; the number of characters to write
                    inca                      ; to the standard output
                    leax      <entryname,u    ; point at the name
                    os9       I$Write         ; write it
                    lbcs      Finish          ; branch if that failed
                    lda       <colsleft       ; get the columns left before this name

* work out the padding after a name. A holds the columns left on the
* line and B the length of the name. Both lose 16 until the name is
* used up
TabStopLoop         suba      #16             ; use up a column of 16
                    ble       NewLine         ; branch if that fills the line
                    subb      #16             ; take the same from the length of the name
                    bge       TabStopLoop     ; branch until the column goes past the name
                    negb                      ; the spaces needed to fill the last column
                    sta       <colsleft       ; save the columns left on the line
                    clra                      ; make the number of spaces a word
                    tfr       d,y             ; the number of characters to write
                    inca                      ; to the standard output
                    leax      >Spaces,pc      ; point at a run of spaces
                    os9       I$Write         ; pad to the next column
                    lbcs      Finish          ; branch if that failed
                    lbra      NextEntry       ; go on to the next entry

* end the line and start another. Write the current name now if it did
* not fit on the old line
NewLine             lda       #$01            ; to the standard output
                    ldy       #$0001          ; one character
                    leax      >Return,pc      ; point at a carriage return
                    os9       I$WritLn        ; end the line
                    lbcs      Finish          ; branch if that failed
                    lda       <scrwidth       ; get the line width
                    sta       <colsleft       ; the whole line is free again
                    tst       <shown          ; has the current name been written
                    beq       WriteName       ; branch if not to write it now
                    lbra      NextEntry       ; go on to the next entry

* show one entry on a line, as the name alone or in the extended form
SingleEntry         tst       <extended       ; is this an extended listing
                    lbne      LongEntry       ; branch if so
                    lda       #$01            ; to the standard output
                    leax      <entryname,u    ; point at the name
                    ldy       #DIR.FD+1       ; the longest name and its carriage return
                    os9       I$WritLn        ; write the name on its own line
                    lbcs      Finish          ; branch if that failed
                    lbra      NextEntry       ; go on to the next entry

* take the option letters after a dash. X points at the character
* before the next letter and B holds the access mode. Returns at a
* space or the end of the command line with B updated. An unknown
* letter shows the help and exits
OptionLoop          leax      1,x             ; step over the dash or the last letter
                    lda       ,x              ; get the next option letter
                    cmpa      #C$SPAC         ; does a space end the options
                    beq       OptionsDone     ; branch if so
                    cmpa      #C$CR           ; is it the end of the command line
                    beq       OptionsDone     ; branch if so
                    anda      #$DF            ; make a letter a capital
                    cmpa      #'E             ; is it an extended listing
                    beq       ExtendedOption  ; branch if so
                    cmpa      #'S             ; is it one entry on a line
                    beq       SingleOption    ; branch if so
                    cmpa      #'D             ; is it directories only
                    beq       DirsOption      ; branch if so
                    cmpa      #'F             ; is it everything but directories
                    beq       FilesOption     ; branch if so
                    cmpa      #'X             ; is it the execution directory
                    beq       ExecOption      ; branch if so
                    cmpa      #'C             ; is it to ignore case
                    beq       CaseIns         ; branch if so
                    cmpa      #'L             ; is it the other letter for an extended listing
                    beq       ExtendedOption  ; branch if so
                    cmpa      #'A             ; is it to show hidden names as well
                    beq       DoAll           ; branch if so
                    bra       ShowHelp        ; show the help for any other letter

OptionsDone         rts                       ; return with B still holding the access mode

CaseIns             inc       <nocase         ; ignore case when matching names
                    bra       OptionLoop      ; look for another letter

ShowHelp            ldd       #1*256+12       ; twelve lines to the standard output
                    leax      >HelpText,pc    ; point at the help text
                    lbsr      WriteLines      ; write it
                    lbra      Finish          ; and exit

ExecOption          addb      #EXEC.          ; add execution to the access mode
                    bra       OptionLoop      ; look for another letter

SingleOption        clr       <multicol       ; list one entry on a line
                    bra       OptionLoop      ; look for another letter

ExtendedOption      inc       <extended       ; give the extended listing
                    clr       <multicol       ; which has one entry on a line
                    bra       OptionLoop      ; look for another letter

DirsOption          inc       <dirsonly       ; list only directories
                    clr       <filesonly      ; in place of only plain files
                    bra       OptionLoop      ; look for another letter

FilesOption         inc       <filesonly      ; list everything but directories
                    clr       <dirsonly       ; in place of only directories
                    bra       OptionLoop      ; look for another letter

DoAll               clr       <AllFlag        ; hide no names
                    bra       OptionLoop      ; look for another letter

* split a name parameter into a directory and a pattern. X points at
* the name. Sets dirname to the directory, and pattern to the text
* after the last slash when there is a wildcard. Each is ended by a
* carriage return written over the command line. Any character that is
* not a letter, digit, period, slash, underscore or wildcard exits
* with a bad name error
ParseName           stx       <dirname        ; take the whole name as the directory for now
NameCharLoop        lda       ,x+             ; get a character of the name
                    cmpa      #'_             ; is it an underscore
                    beq       NameCharLoop    ; branch if so as it is part of a name
                    cmpa      #'.             ; is it below a period
                    blo       CheckNameEnd    ; branch if so to look closer
                    cmpa      #'9             ; is it a period or slash or digit
                    bls       NameCharLoop    ; branch if so as it is part of a path
                    cmpa      #'A             ; is it between the digits and the capitals
                    blo       CheckNameEnd    ; branch if so to look closer
                    cmpa      #'Z             ; is it a capital letter
                    bls       NameCharLoop    ; branch if so as it is part of a name
                    cmpa      #'a             ; is it between the capitals and the small letters
                    blo       CheckNameEnd    ; branch if so to look closer
                    cmpa      #'z             ; is it a small letter
                    bls       NameCharLoop    ; branch if so as it is part of a name
CheckNameEnd        cmpa      #C$CR           ; is it the end of the command line
                    beq       NameDone        ; branch if so as the name is already ended
                    cmpa      #C$SPAC         ; is it the space after the name
                    bne       CheckWildcard   ; branch if not to look for a wildcard
                    lda       #C$CR           ; end the name with a carriage return
                    sta       ,-x             ; in place of the space
NameDone            rts                       ; return with no pattern

CheckWildcard       cmpa      #'*             ; does it match any run of characters
                    beq       GotWildcard     ; branch if so
                    cmpa      #'?             ; does it match any one character
                    beq       GotWildcard     ; branch if so
                    ldb       #E$BNam         ; nothing else is allowed in a name
                    orcc      #Carry          ; flag the error
                    lbra      Finish          ; and exit with it

* there is a wildcard. End the pattern, then search back for the slash
* before it. With no slash the current directory is listed
GotWildcard         stx       <pattern        ; save a place inside the pattern
PatternEndLoop      lda       ,x+             ; get the next character of the pattern
                    cmpa      #C$CR           ; is it the end of the command line
                    beq       PatternEnded    ; branch if so
                    cmpa      #C$SPAC         ; is it the space after the pattern
                    bne       PatternEndLoop  ; branch if not to keep looking
                    lda       #C$CR           ; end the pattern with a carriage return
                    sta       ,-x             ; in place of the space
PatternEnded        ldx       <pattern        ; back to the first wildcard
FindSlashLoop       lda       ,-x             ; step back a character
                    cmpx      <dirname        ; is that the start of the parameter
                    bne       CheckSlash      ; branch if not
                    stx       <pattern        ; all of it is the pattern
                    leax      >CurrentDir,pc  ; point at the name of the current directory
                    stx       <dirname        ; and list that
                    bra       TidyPattern     ; go and tidy the pattern

CheckSlash          cmpa      #'/             ; does a slash end the directory name
                    bne       FindSlashLoop   ; branch if not to keep looking back
                    lda       #C$CR           ; end the directory name with a carriage return
                    sta       ,x+             ; in place of the slash
                    stx       <pattern        ; the pattern starts after it

* tidy the pattern so that an asterisk is never followed by another
* wildcard. Two asterisks together become one, and an asterisk before
* a question mark changes places with it
TidyPattern         inc       <wildcard       ; remember that there is a pattern
                    ldx       <pattern        ; point at the start of the pattern
TidyLoop            lda       #C$CR           ; look for the end of the pattern
                    cmpa      ,x              ; is this it
                    beq       TidyDone        ; branch if so
                    lda       #'*             ; look for an asterisk
                    cmpa      ,x              ; is this one
                    beq       GotStar         ; branch if so
                    leax      1,x             ; step over any other character
                    bra       TidyLoop        ; look at the next one

GotStar             leay      1,x             ; point at the character after the asterisk
                    cmpa      ,y              ; is it another asterisk
                    beq       DropStarLoop    ; branch if so to drop one of them
                    lda       #'?             ; look for a question mark
                    cmpa      ,y              ; is it one
                    beq       SwapStar        ; branch if so to put it first
                    leax      $01,x           ; step over the asterisk
                    bra       TidyLoop        ; look at the next character

DropStarLoop        lda       ,y+             ; get the next character of the pattern
                    sta       -$02,y          ; move it down over the extra asterisk
                    cmpa      #C$CR           ; was that the end of the pattern
                    bne       DropStarLoop    ; branch if not
                    bra       TidyLoop        ; look at the same place again

SwapStar            sta       ,x+             ; put the question mark first
                    lda       #'*             ; and the asterisk after it
                    sta       ,x              ; where the question mark was
                    bra       TidyLoop        ; look at the asterisk again

TidyDone            rts                       ; return with the pattern tidied

* compare a name with the pattern. X points at the name and Y at the
* pattern, both ended by a carriage return. Sets matched to 1 for a
* match and 0 if not. An asterisk stops at the first place the
* character after it is found and never tries a later one, so some
* names that should match do not
MatchName           lda       ,x              ; get a character of the name

                    bsr       ForcUppr        ; make it a capital when ignoring case

                    ldb       ,y              ; get a character of the pattern
                    std       <namechar       ; save both characters
                    cmpb      #C$CR           ; is it the end of the pattern
                    bne       MatchPatChar    ; branch if not
                    cmpa      #C$CR           ; is it also the end of the name
                    beq       NameMatched     ; branch if so as everything matched
                    bra       NameDiffers     ; the name is longer than the pattern

MatchPatChar        cmpb      #'*             ; does it match any run of characters
                    beq       MatchStar       ; branch if so
                    cmpa      #C$CR           ; is it the end of the name
                    beq       NameDiffers     ; branch if so as the pattern is longer
                    cmpb      #'?             ; does it match any one character
                    beq       MatchNext       ; branch if so
                    cmpb      <namechar       ; are the two characters the same
                    bne       NameDiffers     ; branch if not
MatchNext           leax      1,x             ; step to the next character of the name
                    leay      1,y             ; and of the pattern
                    bra       MatchName       ; compare them

* an asterisk matches the rest of the name when it ends the pattern.
* Otherwise look along the name for the character after it
MatchStar           leay      1,y             ; step over the asterisk
                    ldb       ,y              ; get the character after it
                    cmpb      #C$CR           ; does the asterisk end the pattern
                    beq       NameMatched     ; branch if so as it matches the rest of the name
FindCharLoop        cmpb      <namechar       ; is this the character after the asterisk
                    beq       MatchNext       ; branch if so to go on from the first one found
                    leax      1,x             ; step along the name
                    lda       ,x              ; get the next character of the name
                    cmpa      #C$CR           ; is it the end of the name
                    beq       NameDiffers     ; branch if so as the character is not there
                    sta       <namechar       ; save it for the compare
                    bra       FindCharLoop    ; and try it

* record that the name matched
NameMatched         lda       #$01            ; flag that the name matched
                    sta       <matched        ; for the main loop
                    rts                       ; return

* record that the name did not match
NameDiffers         clr       <matched        ; flag that the name did not match
                    rts                       ; return

* make the character in A a capital if case is to be ignored. Returns
* A and keeps the other registers
ForcUppr            tst       <nocase         ; is case to be ignored
                    beq       NoChange        ; branch if not
                    cmpa      #'a             ; is it below the small letters
                    blo       NoChange        ; branch if so
                    cmpa      #'z             ; is it above the small letters
                    bhi       NoChange        ; branch if so
                    anda      #$DF            ; make it a capital
NoChange            rts                       ; return

* show an entry in the extended form. Copy the model line over the
* line buffer up to the name, fill in the columns, and write the line.
* The name is already in place
LongEntry           leax      >BlankLine,pc   ; point at the model line
                    leay      <linebuff,u     ; and at the line buffer
CopyBlankLoop       lda       ,x+             ; get a character of the model line
                    cmpa      #C$LF           ; does the line feed of the help text end it
                    beq       FillOwner       ; branch if so
                    sta       ,y+             ; copy it to the line buffer
                    bra       CopyBlankLoop   ; go on to the next character

FillOwner           leay      <ownertext,u    ; point at the owner column
                    leax      <fileowner,u    ; point at the user number of the owner
                    ldb       #$02            ; two bytes
OwnerLoop           lda       ,x+             ; get a byte of the user number
                    lbsr      PutHexByte      ; show it in hexadecimal
                    decb                      ; count it
                    bne       OwnerLoop       ; branch until both are done
                    leax      <ownertext,u    ; back to the start of the column
                    lbsr      BlankZeros      ; blank its leading zeros
                    leay      <datetext,u     ; point at the date column
                    leax      <filedate,u     ; point at the date last modified

* show the date last modified. The year is a byte counted from 1900,
* so it covers 1900 to 2155. Show the century first, then the rest of
* the year
                    ldb       ,x              ; get the year counted from 1900
                    clra                      ; start at the first century
LoopCent            cmpb      #100            ; is the rest less than a century
                    blo       DoCent          ; branch if so
                    inca                      ; count a century
                    subb      #100            ; and take it off
                    bra       LoopCent        ; try again

DoCent              tfr       a,b             ; save the number of centuries
                    adda      #19             ; make it the first two digits of the year
                    bsr       PutDecimal      ; show them
                    lda       #100            ; a hundred years for each century
                    mul                       ; the years they account for
                    pshs      b               ; save that for the subtraction
                    lda       ,x+             ; get the whole year again
                    suba      ,s+             ; leave the last two digits
                    bsr       PutDecimal      ; show them
                    leay      1,y             ; step over the slash
                    ldb       #2              ; the month and the day
DateLoop            lda       ,x+             ; get the next part of the date
                    bsr       PutDecimal      ; show it
                    leay      1,y             ; step over the slash or the space
                    decb                      ; count it
                    bne       DateLoop        ; branch until both are done
                    lda       ,x+             ; get the hour
                    bsr       PutDecimal      ; show it
                    lda       ,x              ; get the minute
                    bsr       PutDecimal      ; show it

* put a dash over the letter of each attribute bit that is clear
                    leay      <attrtext,u     ; point at the letters in the attribute column
                    leax      <fileattr,u     ; point at the file attributes
                    ldd       #'-*256+8       ; a dash for each of the eight bits that is clear
AttrLoop            lsl       ,x              ; move the next attribute bit into the carry
                    bcs       NextAttr        ; branch if it is set to keep its letter
                    sta       ,y              ; otherwise put a dash over the letter
NextAttr            leay      $01,y           ; step to the next letter
                    decb                      ; count the bit
                    bne       AttrLoop        ; branch until all eight are done
                    leay      <sectortext,u   ; point at the sector column
                    leax      <filesect,u     ; point at the descriptor sector number
                    ldb       #$03            ; three bytes
SectorLoop          lda       ,x+             ; get a byte of the sector number
                    bsr       PutHexByte      ; show it in hexadecimal
                    decb                      ; count it
                    bne       SectorLoop      ; branch until all three are done
                    leax      <sectortext,u   ; back to the start of the column
                    bsr       BlankZeros      ; blank its leading zeros
                    leay      <sizetext,u     ; point at the size column
                    leax      <filesize,u     ; point at the file size
                    ldb       #$04            ; four bytes
SizeLoop            lda       ,x+             ; get a byte of the size
                    bsr       PutHexByte      ; show it in hexadecimal
                    decb                      ; count it
                    bne       SizeLoop        ; branch until all four are done
                    leax      <sizetext,u     ; back to the start of the column
                    bsr       BlankZeros      ; blank its leading zeros
                    leax      <linebuff,u     ; point at the start of the line
                    ldy       #80             ; the most that will be written
                    lda       #$01            ; to the standard output
                    os9       I$WritLn        ; write the line with the name already at its end
                    bcs       Finish          ; branch if that failed
                    lbra      NextEntry       ; go on to the next entry

* show A as two decimal digits at Y. The tens digit must already hold
* a zero character. Y ends past the digits
PutDecimal          cmpa      #10             ; is there a ten left
                    blo       PutUnits        ; branch if not
                    inc       ,y              ; count it in the tens digit already there
                    suba      #10             ; take it off
                    bra       PutDecimal      ; try again

PutUnits            leay      1,y             ; step to the units digit
                    adda      #'0             ; make the units a character
                    sta       ,y+             ; store it and step past it
                    rts                       ; return

* show A as two hexadecimal digits at Y. Y ends past the digits. The
* second entry shows the single digit in A
PutHexByte          pshs      a               ; save the byte
                    lsra                      ; move the high digit down
                    lsra                      ; a bit
                    lsra                      ; at a
                    lsra                      ; time
                    bsr       PutHexDigit     ; show it
                    puls      a               ; restore the byte
                    anda      #$0F            ; keep the low digit and fall into the digit routine
PutHexDigit         adda      #'0             ; turn the digit into a character
                    cmpa      #'9             ; is it a decimal digit
                    bls       StoreHexDigit   ; branch if so
                    adda      #'A-'9-1        ; otherwise make it a letter
StoreHexDigit       sta       ,y+             ; store it and step past it
                    rts                       ; return

* change the leading zeros of the number at X to spaces, but leave the
* last digit. The number must be followed by a space. Changes D and X
BlankZeros          ldd       #'0*256+C$SPAC  ; look for a zero and replace it with a space
BlankZeroLoop       cmpa      ,x              ; is this a zero
                    bne       BlankZerosDone  ; branch if not as the number starts here
                    cmpb      1,x             ; is it the last digit
                    beq       BlankZerosDone  ; branch if so to leave one zero
                    stb       ,x+             ; blank it and step past it
                    bra       BlankZeroLoop   ; look at the next digit

BlankZerosDone      rts                       ; return

* common exit. B holds the error code. The end of the directory is
* taken as success. End the last line of a listing in columns, then
* exit
Finish              cmpb      #E$EOF          ; is it only the end of the directory
                    bne       EndLastLine     ; branch if not
                    clrb                      ; the end is not an error
EndLastLine         tst       <multicol       ; were several names going on a line
                    beq       Exit            ; branch if not as the last line is already ended
                    leax      >Return,pcr     ; point at a carriage return
                    lda       #$01            ; to the standard output
                    ldy       #$0001          ; one character
                    os9       I$WritLn        ; end the last line
Exit                os9       F$Exit          ; exit with the status in B

* names and headings. The name of the current directory uses the
* carriage return after it
CurrentDir          fcc       /./             ; the current directory
Return              fcb       C$CR            ; end of the name and a line end on its own
RawName             fcc       /@/             ; the raw device of the current directory
                    fcb       C$CR            ; end of the name
DirOf               fcb       C$LF            ; start the heading on a new line
                    fcc       / Directory of / ; introduce the directory name
LongHeading         fcb       C$LF            ; leave a blank line
                    fcc       /User # Last Modified   Attributes Sector File Size File Name/ ; name each column
                    fcb       C$CR            ; end the line
                    fcc       /------ --------------- ---------- ------ --------- ----------/ ; underline the names
                    fcb       C$CR            ; end the line

* the model for an extended line, without the name. It runs on through
* the spaces to the line feed that starts the help text, so these
* three must stay together
BlankLine           fcc       '       0000/00/00 0000  dsewrewr' ; zeros for the date and a letter for each attribute
Spaces              fcc       /                   / ; spaces for padding and for the end of the model line

* the help text of 12 lines
HelpText            fcb       C$LF            ; start on a new line and end the model line
                    fcc       'dir [-opts] [path/patt] [-opts]' ; show the usage
                    fcb       C$CR            ; end the line
                    fcc       /opts: x - use current exec dir/ ; describe the execution directory option
                    fcb       C$CR            ; end the line
                    fcc       '      s - one entry/line' ; describe the single entry option
                    fcb       C$CR            ; end the line
                    fcc       '    e/l - extended directory' ; describe the extended listing options
                    fcb       C$CR            ; end the line
                    fcc       /      a - show '.files', too/ ; describe the hidden names option
                    fcb       C$CR            ; end the line
                    fcc       /      d - only directory files/ ; describe the directories only option
                    fcb       C$CR            ; end the line
                    fcc       /      f - only non-dir files/ ; describe the plain files only option
                    fcb       C$CR            ; end the line
                    fcc       /      c - case insensitive filename match (BUT NOT DIR NAME)/ ; describe the ignore case option
                    fcb       C$CR            ; end the line
                    fcc       /      ? - help message/ ; describe the help option
                    fcb       C$CR            ; end the line
                    fcc       /pattern: may include wild cards/ ; introduce the wildcards
                    fcb       C$CR            ; end the line
                    fcc       /      * - multiple character/ ; describe the asterisk
                    fcb       C$CR            ; end the line
                    fcc       /      ? - single character/ ; describe the question mark
                    fcb       C$CR            ; end the line

* write several lines to a path. X points at the text, A is the path
* and B is the number of lines, each of up to 80 characters ended by a
* carriage return. Returns with B zero, or with the carry set and the
* error in B
WriteLines          decb                      ; count this line
                    ldy       #80             ; allow for a full line
                    os9       I$WritLn        ; write up to the next carriage return
                    bcs       WriteLinesDone  ; branch if that failed
                    pshs      d               ; save the path and the count
                    tfr       y,d             ; move the length written into D
                    leax      d,x             ; point at the next line
                    puls      d               ; restore the path and the count
                    tstb                      ; are there any more lines
                    beq       WriteLinesDone  ; branch if not
                    bra       WriteLines      ; write the next one

WriteLinesDone      rts                       ; return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
