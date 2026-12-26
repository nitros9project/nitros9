********************************************************************
* dsave - Multi-file copy utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/01/11  Boisy G. Pitre
* Rewrote in assembly language.
*
*   1r1    2003/12/11  Boisy G. Pitre
* Fixed -b option so that it prepends device name in front of os9boot
* filename.  Also fixed -b= option to work as well.
*
*   2r0    2005/11/26  Boisy G. Pitre
* Added -t and -n options, ala OS-9/68K.

                    nam       dsave
                    ttl       Multi-file copy utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Here are some tweakable options
DOHELP              set       0               ; 1 to include the help message
INDENTSZ            set       2               ; the number of spaces to indent for each directory level
STACKSZ             set       1024            ; the estimated stack size in bytes
PARMSZ              set       256             ; the estimated parameter size in bytes

* Module header definitions
tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* command line and copy buffer pointers
parmptr             rmb       2               ; the start of the command line
bufptr              rmb       2               ; the start of the spare copy buffer
bufsiz              rmb       2               ; the size of the spare copy buffer

* counters and option flags. Each flag holds the option character when
* the option was given and 0 when it was not
dirlevel            rmb       1               ; the current directory level with 0 as the top
errcode             rmb       1               ; the error code storage which is never used
plistcnt            rmb       1               ; the number of names on the command line
                    ifeq      picothing       ; only ports that need a boot file generated
doboot              rmb       1               ; nonzero if the -b option was given
                    endc
indent              rmb       1               ; nonzero to indent the output by directory level
onelevel            rmb       1               ; nonzero to leave subdirectories alone
nomakdir            rmb       1               ; nonzero to leave out the makdir commands
noload              rmb       1               ; nonzero to leave out loading and unlinking copy and cmp
notmode             rmb       1               ; nonzero to leave out the tmode commands
rewrite             rmb       1               ; nonzero to have copy overwrite existing files
cpymemsz            rmb       1               ; the copy memory size which is never used
doverify            rmb       1               ; nonzero to add a cmp after each copy
dstpath             rmb       2               ; the destination pathlist from the command line
lineptr             rmb       2               ; the line buffer pointer which is set but never read
sopt                rmb       1               ; the copy memory size in kilobytes from the -s option
ddbt                rmb       3               ; room for the boot file sector number which is never used

* variables used to find the full pathlist of the working directory,
* and the pathlist itself. srcpath is filled from its end backward,
* and pathext takes the names added while going down the tree
fildes              rmb       1               ; the path to the directory being read
srcptr              rmb       2               ; the start of the source pathlist
herelsn             rmb       3               ; the sector number of the directory being read
parentlsn           rmb       3               ; the sector number of its parent directory
ddcopy              rmb       3               ; the sector number to look for in the parent directory
                    ifeq      picothing       ; only ports that need a boot file generated
bbuff               rmb       64              ; the boot file name for os9gen
                    endc
dentry              rmb       DIR.SZ*2        ; the directory entry read while finding the source path
srcpath             rmb       128             ; the source pathlist built backward from its end
buffend             rmb       1               ; the end of the source pathlist and start of the names added
pathext             rmb       256             ; the names added to the source pathlist on the way down
devname             rmb       32              ; the name of the source device
cleartop            equ       .               ; everything above here is cleared at the start
direntbf            rmb       DIR.SZ          ; the directory entry being copied

* output line buffer. A copy buffer follows it and comes just before
* the stack. It is larger for Level 2 than for Level 1. It takes
* whatever memory the user adds with the # modifier, but its pointer
* and size are never used
linebuff            rmb       256             ; the output line being built
                    ifgt      Level-1         ; a larger buffer for Level 2
bigbuff             rmb       8*1024          ; the spare copy buffer of 8 kilobytes
                    else
bigbuff             rmb       512             ; the spare copy buffer of 512 bytes
                    endc

* stack space for the calls and pushes, with room for the parameter
* area
                    rmb       STACKSZ+PARMSZ  ; the stack and the parameter area
size                equ       .               ; the size of the data area

* module name and edition
name                fcs       /dsave/         ; module name
                    fcb       edition         ; module edition

* constant strings. The commands and names end with a carriage return
                    ifne      DOHELP          ; only when help is wanted
HlpMsg              fcb       C$LF            ; start the help message on a new line
                    fcb       C$CR            ; end the help message
HlpMsgL             equ       *-HlpMsg        ; the length of the help message
                    endc

UnkOpt              fcc       /unknown option: / ; introduce the unknown option character
UnkOptL             equ       *-UnkOpt        ; the length of the unknown option message

ShlEko              fcc       "t"             ; have the shell echo the commands it runs
CR                  fcb       C$CR            ; end of the command and a carriage return on its own

Chd                 fcc       "chd"           ; the change directory command
                    fcb       C$CR            ; end of the command

MakDir              fcc       "makdir"        ; the make directory command
                    fcb       C$CR            ; end of the command

Cmp                 fcc       "cmp"           ; the compare command
                    fcb       C$CR            ; end of the command

TMode               fcc       "tmode"         ; the terminal mode command
                    fcb       C$CR            ; end of the command
TPause              fcc       ".1 pau=1"      ; turn page pause on for the standard output
                    fcb       C$CR            ; end of the parameters
TNoPause            fcc       ".1 pau=0"      ; turn page pause off for the standard output
                    fcb       C$CR            ; end of the parameters

Load                fcc       "load"          ; the load command
                    fcb       C$CR            ; end of the command

Unlink              fcc       "unlink"        ; the unlink command
                    fcb       C$CR            ; end of the command

Copy                fcc       "copy"          ; the copy command
                    fcb       C$CR            ; end of the command

* the Pico-Thing has no os9gen and no boot track. Its REL finds
* OS9Boot by name, so there is no -b option and OS9Boot is copied like
* any other file
                    ifeq      picothing       ; only ports that need a boot file generated
OS9Gen              fcc       "os9gen"        ; the boot file generator command
                    fcb       C$CR            ; end of the command

OS9Boot             fcs       "OS9Boot"       ; the usual boot file name
                    endc

* names of the parent directory and the current directory, sharing one
* dot
DotDot              fcc       "."             ; first dot of the parent directory name
Dot                 fcc       "."             ; the current directory name and second dot of the parent
                    fcb       C$CR            ; end of both names

* program entry. U and DP point at the data area, X and S at the
* parameter area, Y at the end of the parameter area, and D holds the
* parameter area size. Clear the data area from U to cleartop, then
* work out the size of the copy buffer less the stack
start               pshs      u,x             ; save the data area and parameter pointers
                    leax      cleartop,u      ; point just past the area to clear
                    ifne      H6309           ; use the block move on the 6309
                    subr      u,x             ; work out how many bytes to clear
                    tfr       x,w             ; make that the block move count
                    clr       ,-s             ; put a zero on the stack to copy from
                    tfm       s,u+            ; fill the area with the zero
                    leas      1,s             ; drop the zero from the stack
                    else
                    pshs      x               ; keep the end of the area on the stack
clrnxt              clr       ,u+             ; clear the next byte of the data area
                    cmpu      ,s              ; is that the end of the area
                    bne       clrnxt          ; branch back if not
                    leas      2,s             ; drop the end address from the stack
                    endc
                    puls      x,u             ; restore the parameter and data area pointers
                    leay      bigbuff,u       ; point at the spare copy buffer
                    stx       <parmptr        ; save the start of the command line
                    sty       <bufptr         ; save the start of the copy buffer
                    tfr       s,d             ; get the top of the stack
                    ifne      H6309           ; use the register subtract on the 6309
                    subr      y,d             ; leave the space above the start of the buffer
                    else
                    pshs      y               ; put the start of the buffer on the stack
                    subd      ,s++            ; leave the space above the start of the buffer
                    endc
                    subd      #STACKSZ+PARMSZ ; keep back room for the stack and parameters
                    std       <bufsiz         ; save the size of the copy buffer

* parse the command line for options that begin with a dash. X points
* at a carriage return if there are no parameters, otherwise at the
* first character that is not a space. At least one parameter is
* needed
                    lda       ,x              ; get the first character of the command line
                    cmpa      #C$CR           ; is the command line empty
                    lbeq      ShowHelp        ; branch if so to show the help and exit

* step along the command line, counting the names and handing the
* options to GetDash. Exits to DoDSave at the end of the line
GetChar             lda       ,x+             ; get the next character of the command line
                    cmpa      #C$CR           ; is it the end of the command line
                    lbeq      DoDSave         ; branch if so to do the work
                    cmpa      #'-             ; does it start an option
                    beq       GetDash         ; branch if so
                    inc       <plistcnt       ; otherwise count another name
                    lbsr      SkipNSpc        ; move past the name
ChkDash             lbsr      SkipSpcs        ; move past the spaces that follow
                    bra       GetChar         ; go and look at what comes next

* handle a group of options. X is just past the dash. Options are
* replaced by spaces so that only the destination path is left on the
* command line. A holds the option character in lowercase and B the
* character after it
GetDash             lda       #C$SPAC         ; get a space
                    sta       -1,x            ; wipe the dash from the command line
GetDash2            ldd       ,x+             ; get the option character and the one after it
                    ora       #$20            ; make the option character lowercase
                    ifeq      picothing       ; only ports that need a boot file generated

* -b generates a boot file with os9gen. A name may follow as -b=name
IsItB               cmpa      #'b             ; is it the boot file option
                    bne       IsItE           ; branch if not
                    sta       <doboot         ; remember to generate a boot file
                    pshs      x               ; save the command line position
                    cmpb      #'=             ; is a boot file name given
                    beq       DoEqual         ; branch if so

* -b alone uses OS9Boot on the device that holds the working
* directory. Build its full pathlist in bbuff
                    lda       #DIR.+READ.     ; open for reading as a directory
                    leax      dot,pcr         ; point at the current directory name
                    os9       I$Open          ; open the current directory
                    lbcs      Exit            ; exit if that failed
                    leax      >bbuff,u        ; point at the boot file name buffer
                    ldb       #PDELIM         ; get the pathlist delimiter
                    stb       ,x+             ; start the name with it
                    ldb       #SS.DevNm       ; ask for the device name
                    os9       I$GetStt        ; have it put after the delimiter
                    lbcs      Exit            ; exit if that failed
                    os9       I$Close         ; close the current directory
                    os9       F$PrsNam        ; find the end of the device name
                    lbcs      Exit            ; exit if that failed
                    lda       -1,y            ; get the last character of the device name
                    anda      #$7F            ; clear its high bit
                    sta       -1,y            ; put it back as plain text
                    lda       #PDELIM         ; get the pathlist delimiter
                    sta       ,y+             ; put it after the device name
                    leax      OS9Boot,pcr     ; point at the usual boot file name
                    lbsr      StrCpy          ; add it to the pathlist
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the boot file name with it
                    bra       IsItBEx         ; go and finish the option

* -b=name copies the name given to bbuff, then wipes it from the
* command line
DoEqual             leax      1,x             ; move past the equals sign
                    leay      bbuff,u         ; point at the boot file name buffer
                    lbsr      ParmCpy         ; copy the name given there
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the boot file name with it
                    lda       #C$SPAC         ; get a space to wipe the name with
IsItBLp             sta       ,-x             ; wipe back over the name and the character that ended it
                    cmpx      ,s              ; is this back where the option started
                    bne       IsItBLp         ; branch back if not
                    clrb                      ; say that no more options follow
IsItBEx             puls      x               ; restore the command line position
                    bra       FixCmdLn        ; go and wipe the option character
                    endc
IsItE               equ       *               ; try the remaining options

* -i indents the output for each directory level
IsItI               cmpa      #'i             ; is it the indent option
                    bne       IsItL           ; branch if not
                    sta       <indent         ; remember to indent the output
                    bra       FixCmdLn        ; go and wipe the option character

* -l copies one level only and leaves subdirectories alone
IsItL               cmpa      #'l             ; is it the one level option
                    bne       IsItM           ; branch if not
                    sta       <onelevel       ; remember to stay out of subdirectories
                    bra       FixCmdLn        ; go and wipe the option character

* -m leaves out the makdir commands
IsItM               cmpa      #'m             ; is it the no makdir option
                    bne       IsItR           ; branch if not
                    sta       <nomakdir       ; remember to leave out the makdir commands
                    bra       FixCmdLn        ; go and wipe the option character

* -r has copy overwrite existing files
IsItR               cmpa      #'r             ; is it the rewrite option
                    bne       IsItT           ; branch if not
                    sta       <rewrite        ; remember to have copy overwrite existing files
                    bra       FixCmdLn        ; go and wipe the option character

* -t leaves out the tmode commands that turn page pause off and on
IsItT               cmpa      #'t             ; is it the no tmode option
                    bne       IsItN           ; branch if not
                    sta       <notmode        ; remember to leave out the tmode commands
                    bra       FixCmdLn        ; go and wipe the option character

* -n leaves out the commands that load and unlink copy and cmp
IsItN               cmpa      #'n             ; is it the no load option
                    bne       IsItS           ; branch if not
                    sta       <noload         ; remember to leave out the load and unlink commands
                    bra       FixCmdLn        ; go and wipe the option character

* -s gives the memory size for copy in kilobytes as a number of up to
* 255. The number is wiped from the command line
IsItS               cmpa      #'s             ; is it the copy memory size option
                    bne       IsItV           ; branch if not
                    pshs      x               ; save the command line position
                    lbsr      ASC2Byte        ; convert the number after the option
                    stb       <sopt           ; save it as the copy memory size
                    lda       #C$SPAC         ; get a space to wipe the number with
SpcNext             sta       ,-x             ; wipe back over the number and the character that ended it
                    cmpx      ,s              ; is this back where the option started
                    bne       SpcNext         ; branch back if not
                    puls      x               ; restore the command line position
                    clrb                      ; say that no more options follow
                    bra       FixCmdLn        ; go and wipe the option character

* -v compares each file with its copy by adding a cmp command
IsItV               cmpa      #'v             ; is it the verify option
                    bne       BadOpt          ; branch if not as nothing else is known
                    sta       <doverify       ; remember to compare each copy

* finish an option. X is just past the option character and B holds
* the character there. Characters from 0 upward are taken as more
* options
FixCmdLn            lda       #C$SPAC         ; get a space
                    sta       -1,x            ; wipe the option character from the command line
                    cmpb      #'0             ; could another option character follow
                    lblt      ChkDash         ; branch if not to carry on with the command line
                    lbra      GetDash         ; otherwise treat it as another option

* report an unknown option on the standard error. A holds the option
* character
BadOpt              leax      UnkOpt,pcr      ; point at the unknown option message
                    ldy       #UnkOptL        ; give the length of the message
                    ldb       #C$CR           ; get a carriage return to follow the option character
                    pshs      d               ; put both on the stack as a short line
                    lda       #$02            ; use the standard error
                    os9       I$Write         ; write the message
                    leax      ,s              ; point at the option character on the stack
                    os9       I$WritLn        ; write it and end the line
                    puls      d               ; drop the short line from the stack
                    lbra      ShowHelp        ; go and show the help and exit

* the options are done and have been wiped with spaces. Exactly one
* name must be left, the destination path. Find it and end it with a
* carriage return
DoDSave             dec       <plistcnt       ; was there exactly one name on the command line
                    lbne      ShowHelp        ; branch if not to show the help and exit
                    ldx       <parmptr        ; back to the start of the command line
                    lbsr      SkipSpcs        ; skip the spaces before the name
                    stx       <dstpath        ; save it as the destination path
                    lbsr      SkipNSpc        ; find the end of the destination path
                    lda       #C$CR           ; get a carriage return
                    sta       ,x+             ; end the destination path with it

* set up the line buffer and find the full pathlist of the working
* directory, which is the source
                    leax      linebuff,u      ; point at the line buffer
                    stx       <lineptr        ; save the start of the line buffer

                    lbsr      pwd             ; find the full pathlist of the working directory

* write the commands that come before the copying
                    lbsr      DoEcho          ; write the shell echo command
                    ldx       <dstpath        ; point at the destination path
                    lbsr      DoChd           ; write a chd command to go there
                    lbsr      DoPauseOff      ; write the command that turns page pause off
                    lbsr      DoLoadCopy      ; write the command that loads copy
                    tst       <doverify       ; are the copies to be compared
                    beq       PreRecurse      ; branch if not
                    lbsr      DoLoadCmp       ; write the command that loads cmp

* work through the source tree
PreRecurse          leay      buffend,u       ; names are added at the end of the source pathlist
                    bsr       CopyDir         ; write the commands for the whole tree

* write the commands that come after the copying, then exit
                    tst       <doverify       ; were the copies to be compared
                    beq       PostRecurse     ; branch if not
                    lbsr      DoUnlinkCmp     ; write the command that unlinks cmp
PostRecurse         lbsr      DoUnlinkCopy    ; write the command that unlinks copy
                    lbsr      DoPauseOn       ; write the command that turns page pause on

                    lbra      ExitOk          ; exit without an error

* write the commands to copy one directory, calling itself for each
* subdirectory. srcptr points at the source pathlist and Y at its end,
* where a delimiter and names are added. While it runs the stack holds
* the path to the directory, then the place for its names. An entry is
* taken as a directory if it opens as one, otherwise as a file
CopyDir             ldx       <srcptr         ; point at the source pathlist
                    lda       #DIR.+READ.     ; open for reading as a directory
                    os9       I$Open          ; open the directory
                    lbcs      CopyRts         ; return if that failed
                    ldb       #PDELIM         ; get the pathlist delimiter
                    stb       ,y+             ; put it after the directory name
                    pshs      y               ; save where names in this directory go
                    pshs      a               ; save the path to the directory
                    pshs      x,u             ; save the pathlist and data area pointers
                    ldx       #$0000          ; the high half of the file position is zero
                    ldu       #DIR.SZ*2       ; the low half is just past two directory entries
                    os9       I$Seek          ; skip the entries for this directory and its parent
                    puls      x,u             ; restore the pathlist and data area pointers
                    bcs       Copy2Ex         ; branch if that failed to close the directory
FileLoop            lda       ,s              ; get the path to the directory
                    ldy       #DIR.SZ         ; read one directory entry
                    leax      direntbf,u      ; point at the directory entry buffer
                    os9       I$Read          ; read the next entry
                    bcs       Copy2Ex         ; branch if there are no more
                    tst       ,x              ; is the entry in use
                    beq       FileLoop        ; branch back if not
                    ldy       1,s             ; point at where names in this directory go
                    lbsr      StrCpy          ; add the name to the source pathlist
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the source pathlist with it
                    ldx       <srcptr         ; point at the source pathlist
                    lda       #DIR.+READ.     ; open for reading as a directory
                    os9       I$Open          ; see if it opens as a directory
                    bcs       ItsAFile        ; branch if not as it must be a file
                    os9       I$Close         ; close it again

* make the subdirectory at the destination, change to it, copy its
* contents and change back to the parent
ItsADir             tst       <onelevel       ; are subdirectories to be left alone
                    bne       FileLoop        ; branch if so to the next entry
                    pshs      y               ; save the end of the source pathlist
                    ldx       3,s             ; point at the directory name
                    lbsr      DoMakDir        ; write a makdir command for it
                    bcc       ItsADir2        ; branch if that worked
                    os9       F$PErr          ; otherwise report the error and carry on
ItsADir2            ldx       3,s             ; point at the directory name
                    lbsr      DoChd           ; write a chd command to go into it
                    bcs       FileLoop        ; branch if that failed to the next entry
                    inc       <dirlevel       ; one level further down
                    puls      y               ; restore the end of the source pathlist
                    bsr       CopyDir         ; write the commands for the subdirectory
                    leax      DotDot,pcr      ; point at the parent directory name
                    lbsr      DoChd           ; write a chd command to go back up
                    dec       <dirlevel       ; one level back up
                    bra       FileLoop        ; go on to the next entry

* a file named OS9Boot in the top directory is not copied. It is
* handed to os9gen with the -b option and left out otherwise
ItsAFile
                    ifeq      picothing       ; only ports that need a boot file generated
                    tst       <dirlevel       ; is this the top directory
                    bne       ItsAFile2       ; branch if not as the boot file is only looked for there
                    ldx       1,s             ; point at the file name
                    lbsr      BootCmp         ; is it the boot file name
                    bcs       ItsAFile2       ; branch if not to copy it
                    tst       <doboot         ; is a boot file to be generated
                    beq       FileLoop        ; branch if not and leave the boot file out

                    lbsr      BuildOS9Gen     ; write the os9gen command
                    bra       FileLoop        ; go on to the next entry
                    endc

* write the commands for a file that is not a directory. The name of
* the file starts at the address saved below the path number on the
* stack
ItsAFile2           ldx       1,s             ; point at the name of the file
                    lbsr      BuildCopy       ; write the copy command for it
                    tst       <doverify       ; is verifying wanted
                    beq       FileLoop        ; go on to the next entry if not
                    ldx       1,s             ; point at the name of the file again
                    lbsr      BuildCmp        ; write the compare command for it
                    bra       FileLoop        ; go on to the next entry

* leave a directory. The path number and the saved end of the path
* name come off the stack
Copy2Ex             puls      a               ; take the directory path off the stack
                    os9       I$Close         ; close the directory
CopyEx              leas      2,s             ; drop the saved end of the path name
CopyRts             rts                       ; return to the caller

* write the help when it is included, then exit. ExitOk exits with
* status zero and Exit with the status in B
ShowHelp            equ       *               ; every bad command line ends up here
                    ifne      DOHELP          ; include the help only when it is wanted
                    leax      >HlpMsg,pcr     ; point at the help message
                    ldy       #HlpMsgL        ; set the length of the message
                    lda       #INDENTSZ       ; use the standard error path
                    os9       I$WritLn        ; write the help
                    endc
ExitOk              clrb                      ; report success to the parent
Exit                os9       F$Exit          ; leave with the status in B

* measure the string at X, which ends with a space or a carriage
* return. Returns the length in Y and X past the character that ended
* it
                    ifeq      picothing       ; only a port with a boot file to rebuild needs this
StrLen              pshs      a               ; save A for the caller
                    ldy       #$0000          ; start with a length of zero
StrLenLp            lda       ,x+             ; take the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       StrLenEx        ; finish if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       StrLenEx        ; finish if so
                    leay      1,y             ; count the character
                    bra       StrLenLp        ; go on to the next one

StrLenEx            puls      a,pc            ; restore A and return
                    endc

* copy the string at X to Y. it ends after a character with the high
* bit set or before a carriage return or lower, which is not copied.
* Returns the number of bytes copied in D, X past the last character
* read and Y past the copy
StrCpy              pshs      u               ; save the data area pointer
                    ldu       #$0000          ; start with a count of zero
CopyFnLp            lda       ,x+             ; take the next character
                    tfr       a,b             ; keep a copy that still has the high bit
                    anda      #$7F            ; strip the high bit
                    cmpa      #C$CR           ; is it a carriage return or lower
                    ble       CopyFnEx        ; finish without copying it if so
                    sta       ,y+             ; store the plain character
                    leau      1,u             ; count it
                    tstb                      ; did the original have its high bit set
                    bpl       CopyFnLp        ; keep going if not
CopyFnEx            tfr       u,d             ; return the number of bytes copied
                    puls      u,pc            ; restore the data area pointer and return

* copy the parameter at X to Y. this works like StrCpy but also stops
* at a space
                    ifeq      picothing       ; only a port with a boot file to rebuild needs this
ParmCpy             pshs      u               ; save the data area pointer
                    ldu       #$0000          ; start with a count of zero
ParmFnLp            lda       ,x+             ; take the next character
                    tfr       a,b             ; keep a copy that still has the high bit
                    anda      #$7F            ; strip the high bit
                    cmpa      #C$SPAC         ; is it a space or lower
                    ble       ParmFnEx        ; finish without copying it if so
                    sta       ,y+             ; store the plain character
                    leau      1,u             ; count it
                    tstb                      ; did the original have its high bit set
                    bpl       ParmFnLp        ; keep going if not
ParmFnEx            tfr       u,d             ; return the number of bytes copied
                    puls      u,pc            ; restore the data area pointer and return
                    endc

* compare the file name at X with OS9Boot. Returns carry clear if they
* match
                    ifeq      picothing       ; only a port with a boot file to rebuild needs this
BootCmp             pshs      y,x             ; save Y and the file name pointer
                    lbsr      StrLen          ; measure the file name
                    puls      x               ; get the file name pointer back
                    tfr       y,d             ; put its length in B for the system call
                    leay      OS9Boot,pcr     ; point at the name of the boot file
                    os9       F$CmpNam        ; compare the two without regard to case
                    puls      y,pc            ; restore Y and return with carry clear on a match
                    endc

* convert the character in A to uppercase. Nothing calls this
MakeUp              cmpa      #'a             ; is it below the lowercase letters
                    blt       MakeUpEx        ; leave it alone if so
                    cmpa      #'z             ; is it above the lowercase letters
                    bgt       MakeUpEx        ; leave it alone if so
                    anda      #$DF            ; make the letter uppercase
MakeUpEx            rts                       ; return with the character in A

* copy the string at X to Y. it ends after a character with the high
* bit set or before a zero byte. Returns the number of bytes copied in
* D. nothing calls this
StrHCpy             pshs      u               ; save the data area pointer
                    ldu       #$0000          ; start with a count of zero
HCpyFnLp            lda       ,x+             ; take the next character
                    beq       HCpyFnEx        ; finish at a zero byte
                    tfr       a,b             ; keep a copy that still has the high bit
                    anda      #$7F            ; strip the high bit
                    sta       ,y+             ; store the plain character
                    leau      1,u             ; count it
                    tstb                      ; did the original have its high bit set
                    bpl       HCpyFnLp        ; keep going if not
HCpyFnEx            tfr       u,d             ; return the number of bytes copied
                    puls      u,pc            ; restore the data area pointer and return

* skip over spaces at X. returns X at the first character that is not
* a space and that character in A
SkipSpcs            lda       ,x+             ; take the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; skip it if so
                    leax      -1,x            ; step back to the character that stopped the scan
                    rts                       ; return with that character in A

* skip over everything but spaces and carriage returns at X. returns X
* at the space or carriage return and that character in A
SkipNSpc            lda       ,x+             ; take the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       EatOut          ; stop there if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       SkipNSpc        ; keep going if not
EatOut              leax      -1,x            ; step back to the character that stopped the scan
                    rts                       ; return with that character in A

* write a makdir command for the directory name at X unless makdir
* commands are turned off. X is preserved
DoMakDir            tst       <nomakdir       ; are makdir commands turned off
                    bne       Ret             ; return without writing one if so
                    pshs      x               ; save the directory name
                    leax      MakDir,pcr      ; point at the makdir command
                    bsr       CopyCmd         ; start the line with it
                    ldx       ,s              ; get the directory name back
                    bsr       CopyParm        ; add it to the line
                    bsr       WriteIt         ; write the line
                    puls      x               ; restore the directory name
                    rts                       ; return with the status of the write

* write a chd command for the path at X. X is preserved
DoChd               pshs      x               ; save the path
                    leax      Chd,pcr         ; point at the chd command
                    bsr       CopyCmd         ; start the line with it
                    ldx       ,s              ; get the path back
                    bsr       CopyParm        ; add it to the line
                    bsr       WriteIt         ; write the line
                    puls      x               ; restore the path
Ret                 rts                       ; return with the status of the write

* write the line at X to standard output. Returns with the status of
* the write
WriteIt             ldy       #1024           ; allow a line of up to a kilobyte
                    lda       #1              ; use the standard output path
                    os9       I$WritLn        ; write up to the carriage return
Rts                 rts                       ; return with the status of the write

* write the shell command that echoes each command of the script as it
* runs
DoEcho              equ       *               ; begin the script with the echo setting
                    leax      ShlEko,pcr      ; point at the shell command that turns echo on
                    bra       WriteIt         ; write it and return

* start a line in the line buffer with the command at X and a space,
* after an indent for the directory level if one is wanted. Returns Y
* past the space
CopyCmd             leay      linebuff,u      ; build the line from the start of the buffer
                    tst       <indent         ; is indenting wanted
                    beq       CopyCmd3        ; skip the indent if not
                    lda       <dirlevel       ; get the directory level
                    beq       CopyCmd3        ; skip the indent at the top level
                    ldb       #INDENTSZ       ; allow this many spaces for each level
                    mul                       ; work out the width of the indent in B
                    lda       #C$SPAC         ; indent with spaces
CopyCmd2            sta       ,y+             ; store one space
                    decb                      ; count it
                    bne       CopyCmd2        ; keep going until the indent is done
CopyCmd3            lbsr      StrCpy          ; copy the command after the indent
                    lda       #C$SPAC         ; separate it from what follows with a space
                    sta       ,y+             ; store the space
                    rts                       ; return with Y at the end of the line so far

* write the tmode command that turns page pause back on at the end of
* the script, unless tmode commands are turned off
DoPauseOn           tst       <notmode        ; are tmode commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      TMode,pcr       ; point at the tmode command
                    bsr       CopyCmd         ; start the line with it
                    leax      TPause,pcr      ; point at the setting that turns pause on
                    bsr       CopyParm        ; add it to the line
                    bra       WriteIt         ; write the line and return

* add the parameter at X to the line at Y and end it with a carriage
* return. Returns X at the start of the finished line
CopyParm            lbsr      StrCpy          ; copy the parameter to the line
                    lda       #C$CR           ; end the line with a carriage return
                    sta       ,y+             ; store it after the parameter
                    leax      linebuff,u      ; point at the finished line
CPRts               rts                       ; return to the caller

* write the tmode command that turns page pause off at the start of
* the script, unless tmode commands are turned off
DoPauseOff          tst       <notmode        ; are tmode commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      TMode,pcr       ; point at the tmode command
                    bsr       CopyCmd         ; start the line with it
                    leax      TNoPause,pcr    ; point at the setting that turns pause off
                    bsr       CopyParm        ; add it to the line
                    lbra      WriteIt         ; write the line and return

* write the command that loads cmp, unless loading is turned off
DoLoadCmp           tst       <noload         ; are load and unlink commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      Load,pcr        ; point at the load command
                    bsr       CopyCmd         ; start the line with it
                    leax      Cmp,pcr         ; point at the name of the cmp command
                    bsr       CopyParm        ; add it to the line
                    lbra      WriteIt         ; write the line and return

* write the command that unlinks cmp, unless loading is turned off
DoUnlinkCmp         tst       <noload         ; are load and unlink commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      Unlink,pcr      ; point at the unlink command
                    lbsr      CopyCmd         ; start the line with it
                    leax      Cmp,pcr         ; point at the name of the cmp command
                    bsr       CopyParm        ; add it to the line
                    lbra      WriteIt         ; write the line and return

* write the command that loads copy, unless loading is turned off
DoLoadCopy          tst       <noload         ; are load and unlink commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      Load,pcr        ; point at the load command
                    lbsr      CopyCmd         ; start the line with it
                    leax      Copy,pcr        ; point at the name of the copy command
                    bsr       CopyParm        ; add it to the line
                    lbra      WriteIt         ; write the line and return

* write the command that unlinks copy, unless loading is turned off
DoUnlinkCopy        tst       <noload         ; are load and unlink commands turned off
                    bne       CPRts           ; return without writing one if so
                    leax      Unlink,pcr      ; point at the unlink command
                    lbsr      CopyCmd         ; start the line with it
                    leax      Copy,pcr        ; point at the name of the copy command
                    lbsr      CopyParm        ; add it to the line
                    lbra      WriteIt         ; write the line and return

* write an os9gen command for the destination, followed by the name of
* the boot file and an empty line for os9gen to read. X is preserved
                    ifeq      picothing       ; only a port with a boot file to rebuild needs this
BuildOS9Gen         pshs      x               ; save X for the caller
                    leax      OS9Gen,pcr      ; point at the os9gen command
                    lbsr      CopyCmd         ; start the line with it
                    ldx       <dstpath        ; get the destination path
                    lbsr      StrCpy          ; add it to the line
                    lda       #C$CR           ; end the line with a carriage return
                    sta       ,y+             ; store it after the path
                    leax      linebuff,u      ; point at the finished line
                    lbsr      WriteIt         ; write the os9gen command
                    leax      bbuff,u         ; point at the name of the boot file
                    lbsr      WriteIt         ; write it as the next line for os9gen
                    leax      CR,pc           ; point at an empty line
                    lbsr      WriteIt         ; write it to end the list for os9gen
                    puls      x,pc            ; restore X and return
                    endc

* write a cmp command for the file name at X. it compares the source
* file with the copy
BuildCmp            pshs      x               ; save the file name
                    leax      Cmp,pcr         ; point at the cmp command
                    lbsr      CopyCmd         ; start the line with it
                    bra       BuildCopy3      ; add the two file names

* write a copy command for the file name at X, with the memory size
* and the rewrite option if they were given. BuildCopy3 finishes the
* line for cmp as well and expects the file name on the stack
BuildCopy           pshs      x               ; save the file name
                    leax      Copy,pcr        ; point at the copy command
                    lbsr      CopyCmd         ; start the line with it
                    ldb       <sopt           ; get the memory size in kilobytes
                    beq       BuildCopy2      ; skip the size if none was given
                    lda       #'#             ; begin the shell memory size modifier
                    sta       ,y+             ; store the number sign
                    lbsr      Byte2ASC        ; add the size in decimal
                    ldd       #'K*256+C$SPAC  ; follow the size with K and a space
                    std       ,y++            ; store them both
BuildCopy2          tst       <rewrite        ; was the rewrite option given
                    beq       BuildCopy3      ; skip it if not
                    ldd       #'-*256+'r      ; pass the rewrite option on to copy
                    std       ,y++            ; store the option
                    lda       #C$SPAC         ; follow it with a space
                    sta       ,y+             ; store the space
BuildCopy3          ldx       <srcptr         ; get the path of the source file
                    lbsr      StrCpy          ; add it to the line
                    lda       #C$SPAC         ; separate the two names with a space
                    sta       ,y+             ; store the space
                    puls      x               ; get the file name back
                    lbsr      StrCpy          ; add it as the destination
                    lda       #C$CR           ; end the line with a carriage return
                    sta       ,y+             ; store it after the name
                    leax      linebuff,u      ; point at the finished line
                    lbra      WriteIt         ; write the line and return

* build the full path of the current directory backward from the end
* of its buffer. It climbs to the root and at each level looks up the
* name of the directory below by its sector number, then adds the
* device name. Returns srcptr at the start of the path and leaves the
* data directory at the root
pwd                 leax      >buffend,u      ; point at the end of the path buffer
                    stx       <srcptr         ; the path is built backward from here
                    leax      >dot,pcr        ; point at the name of the current directory
                    bsr       open            ; open it
                    sta       <fildes         ; save the path number
                    lbsr      rdtwo           ; read its first two entries
                    ldd       <herelsn        ; get the high bytes of the sector number of this directory
                    std       <ddcopy         ; start the copy with them
                    lda       <herelsn+2      ; get the low byte
                    sta       <ddcopy+2       ; finish the copy
ClimbLoop           bsr       AtRoot          ; is this the root directory
                    beq       ReachedRoot     ; finish with the device name if so
                    leax      >dotdot,pcr     ; point at the name of the parent directory
                    bsr       chdir           ; make it the current directory
                    lda       <fildes         ; get the path to the directory below
                    os9       I$Close         ; close it
                    lbcs      Exit            ; leave if that failed
                    leax      >dot,pcr        ; point at the name of the new current directory
                    bsr       open            ; open it and expect the same path number
                    bsr       rdtwo           ; read its first two entries
                    bsr       FindMtch        ; find the entry for the directory below
                    bsr       PrependDirName  ; put its name in front of the path
                    ldd       <herelsn        ; get the high bytes of the sector number of this directory
                    std       <ddcopy         ; start the copy with them
                    lda       <herelsn+2      ; get the low byte
                    sta       <ddcopy+2       ; finish the copy
                    bra       ClimbLoop       ; climb another level

ReachedRoot         lbsr      GetDevNm        ; put the device name in front of the path
                    lda       <fildes         ; get the path to the root directory
                    os9       I$Close         ; close it
                    rts                       ; return to the caller

* change the data directory to the path at X
chdir               lda       #DIR.+READ.     ; ask for a directory that can be read
                    os9       I$ChgDir        ; change the data directory
                    rts                       ; return with the status of the change

* open the directory at X for reading. Returns the path number in A
open                lda       #DIR.+READ.     ; ask for a directory that can be read
                    os9       I$Open          ; open the path at X
                    rts                       ; return with the path number in A

* read the next 32 byte directory entry into the entry buffer
read32              lda       <fildes         ; get the path to the directory
                    leax      dentry,u        ; point at the entry buffer
                    ldy       #DIR.SZ         ; ask for one directory entry
                    os9       I$Read          ; read it
                    rts                       ; return with the status of the read

* read entries until one has the sector number in ddcopy. Returns with
* carry set if the directory ends first
FindMtch            lda       <fildes         ; get the path to the directory
                    bsr       read32          ; read the next entry
                    lbcs      pwdrts          ; give up on an error or the end
                    leax      dentry,u        ; point at the entry
                    leax      <DIR.FD,x       ; move on to its sector number
                    leay      ddcopy,u        ; point at the sector number being sought
                    bsr       attop           ; compare the two
                    bne       FindMtch        ; keep reading until they match
                    rts                       ; return with the entry in the buffer

* compare the three byte sector numbers at X and Y. returns with Z set
* if they are equal
attop               ldd       ,x++            ; compare the high two bytes
                    cmpd      ,y++            ; are they the same
                    bne       LsnCompared     ; finish if not
                    lda       ,x              ; get the low byte
                    cmpa      ,y              ; does it match too
LsnCompared         rts                       ; return with Z set if they are equal

* see if the open directory is the root, where both of the first two
* entries have the same sector number. Returns with Z set if so
AtRoot              leax      herelsn,u       ; point at the sector number of this directory
                    leay      parentlsn,u     ; point at the sector number of its parent
                    bsr       attop           ; only the root is its own parent
pwdrts              rts                       ; return with Z set at the root

* read the first two entries of the directory, which are always the
* parent and then the directory itself, and save their sector numbers
rdtwo               bsr       read32          ; read the entry for the parent directory
                    ldd       <dentry+DIR.FD  ; get the high bytes of its sector number
                    std       <parentlsn      ; save them
                    lda       <dentry+DIR.FD+2 ; get the low byte
                    sta       <parentlsn+2    ; save it as well
                    bsr       read32          ; read the entry for this directory
                    ldd       <dentry+DIR.FD  ; get the high bytes of its sector number
                    std       <herelsn        ; save them
                    lda       <dentry+DIR.FD+2 ; get the low byte
                    sta       <herelsn+2      ; save it as well
                    rts                       ; return to the caller

* put the name in the directory entry in front of the path, with a
* slash before it. prsnam does the same for the name at X
PrependDirName      leax      dentry,u        ; point at the name in the entry
prsnam              os9       F$PrsNam        ; find the length and the end of the name
                    lbcs      pwdrts          ; give up if the name is not valid
                    ldx       <srcptr         ; point at the front of the path so far
PrependNameLoop     lda       ,-y             ; take the name from its last character backward
                    anda      #$7F            ; strip the high bit
                    sta       ,-x             ; store it in front of the path
                    decb                      ; count the character
                    bne       PrependNameLoop ; keep going until the name is done
                    lda       #PDELIM         ; put a slash in front of the name
                    sta       ,-x             ; store the slash
                    stx       <srcptr         ; save the new front of the path
                    rts                       ; return to the caller

* put the name of the device in front of the path
GetDevNm            lda       <fildes         ; get the path to the root directory
                    ldb       #SS.DevNm       ; ask for the name of its device
                    leax      >devname,u      ; point at the buffer for the name
                    os9       I$GetStt        ; get the name
                    bsr       prsnam          ; put it in front of the path
                    rts                       ; return to the caller

* convert the decimal digits at X to a byte in B. X ends past the
* character that stopped the conversion
ASC2Byte            clrb                      ; start with a value of zero
ASC2BLp             lda       ,x+             ; take the next character
                    cmpa      #'0             ; is it below the digits
                    blt       ASC2BEx         ; finish if so
                    suba      #'0             ; turn the digit into a number
                    cmpa      #$09            ; is it above nine
                    bhi       ASC2BEx         ; finish if so
                    pshs      a               ; save the digit
                    lda       #10             ; make room for another decimal place
                    mul                       ; multiply the value so far
                    addb      ,s+             ; add the digit
                    bcc       ASC2BLp         ; go on unless the sum overflowed
ASC2BEx             rts                       ; return with the value in B

* convert the byte in B to decimal text at Y. it gives two digits, or
* three from 100 up. Returns Y past the text
Byte2ASC            lda       #'0-1           ; start one below the digit zero
Hundreds            inca                      ; count another hundred
                    subb      #100            ; take a hundred away
                    bcc       Hundreds        ; keep going until it goes below zero
                    cmpa      #'0             ; is the hundreds digit zero
                    beq       Tens            ; leave it out if so
                    sta       ,y+             ; store the hundreds digit
Tens                lda       #'9+1           ; start one above the digit nine
TensLoop            deca                      ; count down one ten
                    addb      #10             ; add ten back
                    bcc       TensLoop        ; keep going until it is no longer negative
                    sta       ,y+             ; store the tens digit
                    addb      #'0             ; turn what is left into a digit
                    stb       ,y+             ; store the ones digit
                    rts                       ; return with Y past the number

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
