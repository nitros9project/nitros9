********************************************************************
* Copy - File copy utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   9      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*  10      ????/??/??  Ron Lammardo
* Reworked.
*
*  11      2003/01/11  Boisy G. Pitre
* Added useful options, made more robust.

;;; copy
;;;
;;; Syntax: copy <path1> <path2> [-s]
;;; Function: Copy a file from one location to another.
;;; Parameters:
;;;      pathlist1    The pathlist of the file to copy.
;;;      pathlist2    The destination pathlist of the copied file.
;;;
;;; Notes:
;;;
;;; This command copies data from the first file or device specified to the
;;; second. The first file or device must already exist, the second file is
;;; automatically created if the second path is a file on a mass storage
;;; device. Data may be of any type and is NOT modified in any way as it is
;;; copied.
;;;
;;; Data is transferred using large block reads and writes until end-of-file
;;; occurs on the input path. Because block transfers are used, normal output
;;; processing of data doesn't occur on character-oriented devices such as
;;; terminals, printers,
;;; etc.
;;; Therefore, the `list` command is preferred over `copy` when a file
;;; consisting of text is to be sent to a terminal or printer.
;;;
;;; The -s option causes `copy` to perform a single drive copy operation. The
;;; second
;;; pathlist must be a full pathlist if using -s. `copy` reads a portion of the
;;; source
;;; disk into memory; you remove the source disk and place the destination disk
;;; into the drive, enter a "C" whereupon `copy` writes on the destination
;;; disk. This
;;; process
;;; continues until the entire file is copied. Use the shell’s alternate memory
;;; size modifier to give a large memory space
;;; to
;;; increase speed and reduce the number of media exchanges required for single
;;; drive copies.
;;;
;;; Examples:
;;;
;;; To copy a file using 15K of buffer space:
;;;
;;;      `copy file1 file2 #15k`
;;;
;;; To copy a file named `news` to a file named `messages`:
;;;
;;;      `copy /d1/joe/news /D0/peter/messages`
;;;
;; To copy the console to the printer:
;;;
;;;      `copy /term /p`
;;;
;;; To copy a file from a disk on the same drive to another disk:
;;;
;;;      ```copy /d0/cat /d0/animals/cat -s #32k
;;;      Ready DESTINATION, hit C to continue: c
;;;      Ready SOURCE, hit C to continue: c
;;;      Ready DESTINATION, hit C to continue:c```

                    nam       Copy
                    ttl       File copy utility

                    ifp1
                    use       defsfile
                    endc

DOHELP              set       0               ; assemble without the help text

tylg                set       Prgrm+Objct     ; an executable program in object code
atrv                set       ReEnt+rev       ; reentrant with this revision
rev                 set       $00             ; revision number
edition             set       11              ; edition number

                    mod       eom,name,tylg,atrv,start,size ; module header

STACKSZ             equ       128             ; room kept for our own stack
PARMSZ              equ       256             ; room kept for the parameter area
DDIRBSIZ            equ       64              ; size of the destination directory buffer

                    org       0               ; the data area
rdbufptr            rmb       2               ; pointer to the copy buffer
parmptr             rmb       2               ; pointer to the start of the command line
srcpath             rmb       1               ; source path number
dstpath             rmb       1               ; destination path number
devtyp              rmb       1               ; device type of the source
bufsiz              rmb       2               ; size of the copy buffer
srcflsiz            rmb       4               ; size of the source file
abortflg            rmb       1               ; set by -a to stop at the first error
quiet               rmb       1               ; set by -p to not print the files copied
single              rmb       1               ; set by -s for a single drive copy
rewrite             rmb       1               ; set by -r to rewrite an existing destination
filecnt             rmb       1               ; number of file names on the command line
srccnt              rmb       1               ; set while the source name has no directory part
srcmode             rmb       1               ; extra mode for opening the source set by -x
wopt                rmb       1               ; set by -w to copy into a directory
vopt                rmb       1               ; set by -v to verify the copy
srcfname            rmb       2               ; pointer to the next source file name
dstfptr             rmb       2               ; pointer to the destination file name
wfileptr            rmb       2               ; where the file name goes in the -w pathlist
wfilelen            rmb       2               ; length of the file name in the -w pathlist
lstfopen            rmb       2               ; pointer to the name of the last file opened
lstfopln            rmb       2               ; length of the name of the last file opened
srcattr             rmb       1               ; attributes for the destination file
writemsb            rmb       2               ; high word of the file position for the verify
writelsb            rmb       2               ; low word of the file position for the verify
fdbufcpy            rmb       16              ; copy of the start of the source file descriptor
optbuf              rmb       32              ; path options of the source or destination
wdest               rmb       DDIRBSIZ        ; directory given with -w
                    rmb       DDIRBSIZ        ; room for the file name after the directory
* note: the copy buffer must be last, just before the stack:
* start sizes it from the room that is left
vfybuff             rmb       256             ; what the verify reads back from the destination
                    ifgt      Level-1         ; level two gets the larger default buffer
copybuff            rmb       8*1024          ; default copy buffer for level two
                    else
copybuff            rmb       512             ; default copy buffer for level one
                    endc
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; size of the data area

name                fcs       /Copy/          ; module name
                    fcb       edition         ; edition byte

SrcPmpt             fcc       /Ready SOURCE, hit C to continue: / ; prompt for the source disk
SrcPmptL            equ       *-SrcPmpt       ; length of the source disk prompt
DstPmpt             fcc       /Ready DESTINATION, hit C to continue: / ; prompt for the destination disk
DstPmptL            equ       *-DstPmpt       ; length of the destination disk prompt
CrRtn               fcb       C$CR            ; carriage return to end a prompt line
                    ifne      DOHELP          ; help text only when it is wanted
HlpMsg              fcb       C$LF            ; start the help on a new line
                    fcc       /Use: Copy [<opts>] <srcpath> [<dstpath>] [<opts>]/ ; usage line
                    fcb       C$LF            ; new line
                    fcc       /  -a = abort on error/ ; describe -a
                    fcb       C$LF            ; new line
                    fcc       /  -p = don't print files copied (use with -w)/ ; describe -p
                    fcb       C$LF            ; new line
                    fcc       /  -r = rewrite destination/ ; describe -r
                    fcb       C$LF            ; new line
                    fcc       /  -s = single drive copy/ ; describe -s
                    fcb       C$LF            ; new line
                    fcc       /  -v = verify the copy/ ; describe -v
                    fcb       C$LF            ; new line
                    fcc       /  -w=<dir> = copy to <dir>/ ; describe -w
                    fcb       C$LF            ; new line
                    fcc       /  -x = copy from exec dir/ ; describe -x
                    fcb       C$CR            ; end of the help text
HlpMsgL             equ       *-HlpMsg        ; length of the help text
                    endc
PLIncmp             fcc       /copy: destination must be complete pathlist/ ; error when -s has no full destination pathlist
                    fcb       C$CR            ; end of that line
TooMany             fcc       /copy: must specify output directory if more than 2 files/ ; error when there are more than two files and no -w
                    fcb       C$CR            ; end of that line
Copying             fcc       /copying /      ; start of the progress message for -w
CopyingL            equ       *-Copying       ; length of the progress start
CopyTo              fcc       / to /          ; between the source and destination names
CopyToL             equ       *-CopyTo        ; length of the separator
Cont                fcc       !Continue (y/n) ?! ; question asked after an error with -w
ContL               equ       *-Cont          ; length of the question
CantCpy             fcc       /copy: can't open / ; start of the error message
CantCpyL            equ       *-CantCpy       ; length of the error start
SpcDsh              fcc       / - /           ; between the file name and the error text
SpcDshL             equ       *-SpcDsh        ; length of the separator

*   +-----------------+  <--  Y          (highest address)
*   !                 !
*   !   Parameter     !
*   !     Area        !
*   !                 !
*   +-----------------+  <-- X, SP
*   !                 !
*   !                 !
*   !   Data Area     !
*   !                 !
*   !                 !
*   +-----------------+
*   !   Direct Page   !
*   +-----------------+  <-- U, DP       (lowest address)
*
*   D = parameter area size
*  PC = module entry point absolute address
*  CC = F=0, I=0, others undefined

start               pshs      u,x             ; save the parameter and data area pointers
                    leax      <wdest,u        ; point at the end of the area to clear
                    pshs      x               ; keep it to compare against
clrnxt              clr       ,u+             ; clear the variables
                    cmpu      ,s              ; reached the end
                    bne       clrnxt          ; loop until so
                    leas      2,s             ; drop the end pointer
                    puls      x,u             ; recover the parameter and data area pointers
                    leay      copybuff,u      ; point at the copy buffer
                    stx       <parmptr        ; save the start of the command line
                    sty       <rdbufptr       ; save where the copy buffer starts
                    tfr       s,d             ; get the top of the free space
                    pshs      y               ; push the start of the copy buffer
                    subd      ,s++            ; the free space from the buffer up to the parameters
                    subd      #STACKSZ+PARMSZ ; less what our stack and parameters need
                    std       <bufsiz         ; is the size of the copy buffer
                    lbsr      SkipSpcs        ; move past any spaces on the command line
                    cmpa      #C$CR           ; empty command line
                    lbeq      ShowHelp        ; show the help if so
GetNChr             lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; end of the command line
                    lbeq      CpyFiles        ; go and copy the files if so
                    cmpa      #'-             ; is it an option
                    beq       GetDash         ; branch if so
                    inc       <filecnt        ; otherwise it is a file name so count it
                    lbsr      SkipNSpc        ; move past the file name
ChkDash             lbsr      SkipSpcs        ; and any spaces after it
                    bra       GetNChr         ; look at the next item

GetDash             lda       #C$SPAC         ; get a space
                    sta       -1,x            ; blank out the dash
GetDash2            ldd       ,x+             ; get the option letter and the character after it
                    anda      #$5F            ; make the letter upper case
                    cmpa      #'S             ; single drive copy
                    bne       IsItA           ; branch if not
                    inc       <single         ; note a single drive copy
                    lbra      FixCmdLn        ; blank the option and look for more

IsItA               cmpa      #'A             ; abort on error
                    bne       IsItP           ; branch if not
                    inc       <abortflg       ; note to stop at the first error
                    lbra      FixCmdLn        ; blank the option and look for more

IsItP               cmpa      #'P             ; do not print the files copied
                    bne       IsItV           ; branch if not
                    inc       <quiet          ; note to copy quietly
                    bra       FixCmdLn        ; blank the option and look for more

IsItV               cmpa      #'V             ; verify the copy
                    bne       IsItX           ; branch if not
                    inc       <vopt           ; note to verify
                    bra       FixCmdLn        ; blank the option and look for more

IsItX               cmpa      #'X             ; copy from the execution directory
                    bne       IsItW           ; branch if not
                    lda       #EXEC.          ; get the execution mode
                    sta       <srcmode        ; to open the source with
                    bra       FixCmdLn        ; blank the option and look for more

IsItW               cmpa      #'W             ; copy into a directory
                    bne       IsItR           ; branch if not
                    tst       <wopt           ; given twice
                    bne       BadOpt          ; a bad option if so
                    cmpb      #'=             ; is the next character an equals sign
                    bne       BadOpt          ; a bad option if not
                    inc       <wopt           ; note to copy into a directory
                    ldb       #C$SPAC         ; get a space
                    stb       -$01,x          ; blank out the w
                    stb       ,x+             ; and the equals sign moving to the directory name
* the directory name must follow -w= at once
                    lda       ,x              ; get the first character of the directory name
                    cmpa      #C$SPAC         ; is the name missing
                    lbeq      ShowHelp        ; show the help if so
                    cmpa      #C$COMA         ; a comma means it is missing too
                    lbeq      ShowHelp        ; show the help if so
                    cmpa      #C$CR           ; and so does the end of the line
                    lbeq      ShowHelp        ; show the help if so
                    leay      <wdest,u        ; point at the directory buffer
                    sty       <dstfptr        ; it is the start of the destination name
                    tfr       y,d             ; get the start of the buffer
                    addd      #DDIRBSIZ       ; find the end of the buffer
                    pshs      b,a             ; keep it to compare against
                    ldb       #C$SPAC         ; get a space
CopyWDirLoop        lda       ,x              ; get the next character of the directory name
                    stb       ,x+             ; blank it on the command line
                    sta       ,y+             ; and put it in the buffer
                    cmpy      ,s              ; reached the end of the buffer
                    beq       WDirTooLongErr  ; branch if so as the name is too long
                    cmpa      #C$SPAC         ; end of the name at a space
                    beq       GotWDirEnd      ; branch if so
                    cmpa      #C$COMA         ; or at a comma
                    beq       GotWDirEnd      ; branch if so
                    cmpa      #C$CR           ; or at the end of the line
                    bne       CopyWDirLoop    ; copy the next character if not
GotWDirEnd          leax      -1,x            ; back up to the character that ended the name
                    sta       ,x              ; put it back on the command line
                    lda       #PDELIM         ; get a pathlist delimiter
                    sta       -$01,y          ; put it after the directory name in the buffer
                    sty       <wfileptr       ; the file name goes after it
                    leas      $02,s           ; drop the end of buffer pointer
                    lbra      ChkDash         ; look for the next item

WDirTooLongErr      leas      $02,s           ; drop the end of buffer pointer
                    ldb       #E$BufSiz       ; the directory name is too long
                    orcc      #Carry          ; flag an error
                    lbra      Exit            ; and exit with it

IsItR               cmpa      #'R             ; rewrite the destination
                    bne       BadOpt          ; a bad option if not
                    inc       <rewrite        ; note to rewrite
FixCmdLn            lda       #C$SPAC         ; get a space
                    sta       -$01,x          ; blank out the option letter
                    cmpb      #'0             ; does another option letter follow
                    lblt      ChkDash         ; look for the next item if not
                    lbra      GetDash         ; handle the next option letter if so

BadOpt              puls      x               ; drop two bytes from the stack
                    lbra      ShowHelp        ; and show the help

CopyToW             ldx       <srcfname       ; point at the next source file name
* the source name may have directories in it (as in /dd/x/y/fname), so
* go past the name and then back up to the last / or the space before it
* (taking care not to go back past parmptr)
                    lda       ,x              ; get its first character
                    cmpa      #C$CR           ; end of the command line
                    lbeq      ExitOk          ; no more files so finish
                    lbsr      SkipNSpc        ; move past the file name
* X points to the first character after the file name (space, comma or CR)
BackUpLoop          cmpx      <parmptr        ; back at the start of the command line
                    beq       PlugIt2         ; cannot go back further if so
                    lda       ,-x             ; step back one character
                    cmpa      #PDELIM         ; a pathlist delimiter
                    beq       PlugIt          ; the file name starts after it if so
                    cmpa      #C$SPAC         ; a space
                    beq       PlugIt          ; the file name starts after it if so
                    cmpa      #C$COMA         ; a comma
                    beq       PlugIt          ; the file name starts after it if so
                    bra       BackUpLoop      ; step back again

PlugIt              leax      1,x             ; move to the start of the file name
PlugIt2             ldy       <wfileptr       ; point after the directory in the -w pathlist
                    lbsr      StrCpy          ; put the file name there
                    std       <wfilelen       ; save its length
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; to end the pathlist
*         ldx   <wopt
*         stx   <wfileptr
                    rts                       ; return

* the options are processed, so start copying files
CpyFiles            tst       <filecnt        ; was any file named
                    lbeq      ShowHelp        ; show the help if not
                    ldx       <parmptr        ; point at the command line
                    lbsr      SkipSpcs        ; move past any leading spaces
                    tst       <wopt           ; copying into a directory
                    beq       NoWOpt          ; branch if not
                    stx       <srcfname       ; the first source file name starts here
                    clr       <single         ; no single drive copy with -w
NextWFile           bsr       CopyToW         ; build the destination pathlist for this file
                    bra       OpenSrc         ; and copy the file

* this handles a single file copy (as in copy file1 file2)
* or a single drive copy (as in copy -s abc)
NoWOpt              lbsr      GetSDFl         ; find the source and destination names
                    bcc       CheckFileCnt    ; branch if both are found
                    tst       <single         ; single drive copy
                    lbne      PListErr        ; the destination must be a full pathlist if so
                    lbcs      Exit            ; otherwise exit with the error
* check the number of files
CheckFileCnt        lda       <filecnt        ; get the number of files named
                    cmpa      #2              ; more than two
                    ble       OpenSrc         ; branch if not
                    leax      TooMany,pcr     ; point at the error message
                    lbsr      WrLine          ; print it
                    lbra      ExitOk          ; and finish

OpenSrc                                       ; copy the file the names point at
                    ldd       #$0000          ; start the verify at the start of the file
                    std       <writemsb       ; clear the high word of the position
                    std       <writelsb       ; and the low word
                    ldx       <srcfname       ; point at the source file name
                    pshs      x               ; save the pointer
                    lbsr      StrLen          ; find the length of the name
                    std       <lstfopln       ; save it for an error message
                    puls      x               ; recover the pointer
                    lda       #READ.          ; open the source for reading
                    ora       <srcmode        ; from the execution directory if -x was given
                    stx       <lstfopen       ; save the name for an error message
                    os9       I$Open          ; open the source file
                    bcc       SrcOpened       ; branch if that worked
                    cmpx      <srcfname       ; did the open move past the name
                    bne       OpenFail        ; branch if so
                    lbsr      SkipNSpc        ; otherwise move past the name
                    lbsr      SkipSpcs        ; and any spaces after it
OpenFail            stx       <srcfname       ; the next source file name starts here
                    lbra      ShutDown        ; report the error

SrcOpened           sta       <srcpath        ; save the source path number
                    pshs      a               ; and keep it
                    lbsr      SkipSpcs        ; move past any spaces after the name
                    stx       <srcfname       ; the next source file name starts here
                    lbsr      StrLen          ; find the length of that name
                    std       <lstfopln       ; save it as the name length
                    puls      a               ; recover the source path number
                    leax      <fdbufcpy,u     ; point at the file descriptor buffer
                    ldy       #FD.SEG         ; read the descriptor up to the segment list
                    ldb       #SS.FD          ; to get its file descriptor
                    os9       I$GetStt        ; read the source file descriptor
                    bcs       GetSrcOpts      ; branch if it has none
                    tst       <single         ; single drive copy
                    beq       GetSrcOpts      ; branch if not
                    lda       [<dstfptr,u]    ; get the first character of the destination name
                    ldb       #E$BPNam        ; error code for a bad pathlist
                    cmpa      #PDELIM         ; is the destination a full pathlist
                    lbne      PListErr        ; show the error if not
GetSrcOpts          lda       <srcpath        ; get the source path number
                    leax      <optbuf,u       ; point at the options buffer
                    clrb                      ; to read the path options
                    os9       I$GetStt        ; read the source path options
                    lbcs      ShutDown        ; report the error if that failed
                    lda       ,x              ; get the device type
                    sta       <devtyp         ; save it
                    ldb       #READ.+WRITE.+EXEC.+PREAD. ; attributes for a destination copied from a device
                    cmpa      #DT.RBF         ; is the source a disk file
                    bne       SaveAttr        ; branch if not
                    pshs      u,x             ; save the options and data area pointers
                    lda       <srcpath        ; get the source path number
                    ldb       #SS.Size        ; to get the file size
                    os9       I$GetStt        ; get the source file size
                    lbcs      ShutDown        ; report the error if that failed
                    stx       <srcflsiz       ; save the high word of the size
                    stu       <srcflsiz+2     ; and the low word
                    puls      u,x             ; recover the options and data area pointers
                    ldb       <PD.ATT-PD.OPT,x ; get the source file attributes
SaveAttr            stb       <srcattr        ; use them for the destination
                    lda       #$01            ; for the destination disk
                    lbsr      SwapDsk         ; prompt for it on a single drive copy
CreateDest          ldx       <dstfptr        ; point at the destination file name
                    pshs      x               ; save the pointer
                    lbsr      StrLen          ; find the length of the name
                    std       <lstfopln       ; save it for an error message
                    puls      x               ; recover the pointer
                    lda       #UPDAT.         ; open for update so the verify can read back
                    ldb       <srcattr        ; with the attributes of the source
                    stx       <lstfopen       ; save the name for an error message
                    os9       I$Create        ; create the destination file
                    bcc       DestCreated     ; branch if that worked
                    tst       <rewrite        ; rewriting the destination
                    lbeq      ShutDown        ; report the error if not
                    cmpb      #E$CEF          ; did the file exist already
                    lbne      ShutDown        ; report any other error
                    os9       I$Delete        ; delete the old file
                    lbcs      ShutDown        ; report the error if that failed
                    bra       CreateDest      ; and create it again

DestCreated         sta       <dstpath        ; save the destination path number
                    tst       <wopt           ; copying into a directory
                    beq       GetOpts         ; branch if not
                    tst       <quiet          ; copying quietly
                    bne       GetOpts         ; branch if so
                    pshs      a               ; save the destination path number
                    leax      >Copying,pcr    ; point at the progress message
                    ldy       #CopyingL       ; get its length
                    lbsr      WritSOut        ; print it
                    ldx       <wfileptr       ; point at the name of the file being copied
                    ldy       <wfilelen       ; get the length of the name
                    lbsr      WritSOut        ; print it
                    leax      >CopyTo,pcr     ; point at the separator
                    ldy       #CopyToL        ; get its length
                    lbsr      WritSOut        ; print it
                    ldx       <dstfptr        ; point at the destination pathlist
                    lbsr      WrLine          ; print it and end the line
                    puls      a               ; recover the destination path number
GetOpts             leax      <optbuf,u       ; point at the options buffer
                    clrb                      ; to read the path options
                    os9       I$GetStt        ; read the destination path options
                    lbcs      ShutDown        ; report the error if that failed
                    ldb       ,x              ; get the device type
                    cmpb      #DT.RBF         ; is the destination a disk file
                    bne       CopyLoop        ; no size or file descriptor to set if not
                    lda       <devtyp         ; get the source device type
                    cmpa      #DT.RBF         ; is the source a disk file
                    bne       CopyLoop        ; no size or file descriptor to copy if not
                    pshs      u               ; save the data area pointer
                    lda       <dstpath        ; get the destination path number
                    ldb       #SS.Size        ; to set the file size
                    ldx       <srcflsiz       ; get the high word of the source size
                    ldu       <srcflsiz+2     ; and the low word
                    os9       I$SetStt        ; make the destination that size
                    lbcs      ShutDown        ; report the error if that failed
                    puls      u               ; recover the data area pointer
                    lda       <dstpath        ; get the destination path number
                    leax      <fdbufcpy,u     ; point at the source file descriptor
                    ldy       #FD.SEG         ; the part up to the segment list
                    ldb       #SS.FD          ; to set the file descriptor
                    os9       I$SetStt        ; copy the source file descriptor to the destination
* the copy loop
CopyLoop            ldx       <rdbufptr       ; point at the copy buffer
                    clra                      ; for the source disk
                    lbsr      SwapDsk         ; prompt for it on a single drive copy
                    lda       <srcpath        ; get the source path number
                    ldy       <bufsiz         ; read as much as the buffer holds
                    os9       I$Read          ; read from the source
                    bcs       ReadFailed      ; branch if that failed
                    lda       #$01            ; for the destination disk
                    lbsr      SwapDsk         ; prompt for it on a single drive copy
                    lda       <dstpath        ; get the destination path number
                    os9       I$Write         ; write what was read
                    lbcs      ShutDown        ; report the error if that failed
                    tst       <vopt           ; verifying
                    beq       chkeof          ; branch if not
                    lbsr      DoVerify        ; read back what was written and compare
chkeof              lda       <srcpath        ; get the source path number
                    ldb       #SS.EOF         ; to test for the end of the file
                    os9       I$GetStt        ; at the end of the source
                    bcc       CopyLoop        ; copy more if not
                    cmpb      #E$EOF          ; is it the end of the file
                    beq       CloseFiles      ; close the files if so
ReadFailed          cmpb      #E$EOF          ; is it the end of the file
                    bne       ShutDown        ; report any other error
                    lda       #$01            ; for the destination disk
                    lbsr      SwapDsk         ; prompt for it on a single drive copy
CloseFiles          lda       <dstpath        ; get the destination path number
                    os9       I$Close         ; close it
                    bcs       ShutDown        ; report the error if that failed
                    clr       <dstpath        ; no destination path now
                    lda       <srcpath        ; get the source path number
                    os9       I$Close         ; close it
                    bcs       ShutDown        ; report the error if that failed
                    clr       <srcpath        ; no source path now
                    tst       <wopt           ; copying into a directory
                    lbeq      ExitOk          ; finish if not
                    lbra      NextWFile       ; copy the next file

* Entry: X = pointer to the data to write, Y = length
WritSOut            lda       #$01            ; to standard output
                    os9       I$Write         ; write the text
                    rts                       ; return

PListErr            leax      >PLIncmp,pcr    ; point at the error message
                    bsr       WrLine          ; print it
                    bra       ExitOk          ; and finish

ShutDown            pshs      b               ; save the error code
                    lda       <srcpath        ; get the source path number
                    beq       CloseDest       ; branch if there is none
                    os9       I$Close         ; close it
CloseDest           lda       <dstpath        ; get the destination path number
                    beq       ReportErr       ; branch if there is none
                    os9       I$Close         ; close it
ReportErr           clr       <srcpath        ; no source path now
                    clr       <dstpath        ; and no destination path
                    leax      >CantCpy,pcr    ; point at the start of the error message
                    ldy       #CantCpyL       ; get its length
                    bsr       WritSOut        ; print it
                    ldx       <lstfopen       ; point at the name of the file that failed
                    ldy       <lstfopln       ; get its length
                    bsr       WritSOut        ; print it
                    leax      >SpcDsh,pcr     ; point at the separator
                    ldy       #SpcDshL        ; get its length
                    bsr       WritSOut        ; print it
                    puls      b               ; recover the error code
PrintErr            os9       F$PErr          ; print the error
                    tst       <wopt           ; copying into a directory
                    beq       ExitOk          ; finish if not
                    tst       <abortflg       ; stopping at the first error
                    bne       ExitOk          ; finish if so
AskAgain            leax      >Cont,pcr       ; point at the question
                    ldy       #ContL          ; get its length
                    bsr       WritSOut        ; ask it
                    clra                      ; from standard input
                    ldx       <rdbufptr       ; point at the copy buffer
                    ldy       #$0002          ; the answer and its carriage return
                    os9       I$ReadLn        ; read the answer
                    lda       ,x              ; get the answer
                    anda      #$5F            ; make it upper case
                    cmpa      #'Y             ; carry on
                    lbeq      NextWFile       ; copy the next file if so
                    cmpa      #'N             ; stop
                    beq       ExitOk          ; finish if so
                    bra       AskAgain        ; otherwise ask again

ShowHelp            equ       *               ; where a bad command line goes
                    ifne      DOHELP          ; help text only when it is wanted
                    leax      >HlpMsg,pcr     ; point at the help text
                    ldy       #HlpMsgL        ; get its length
                    lda       #$02            ; to standard error
                    os9       I$WritLn        ; print the help
                    endc
ExitOk              clrb                      ; no error
Exit                os9       F$Exit          ; exit with the error code

* write the line X points to
WrLine              ldy       #$00A0          ; most a line can be
WrNBytes            lda       #$01            ; to standard output
                    os9       I$WritLn        ; write the line
                    rts                       ; return

* prompt the user for the source or destination disk
SwapDsk             tst       <single         ; single drive copy
                    beq       NoSwap          ; no prompt if not
                    pshs      y,x             ; save the buffer pointer and count
PromptLoop          pshs      a               ; save which disk to ask for
                    tsta                      ; is it the source disk
                    bne       DstPrompt       ; branch if not
                    leax      >SrcPmpt,pcr    ; point at the source prompt
                    ldy       #SrcPmptL       ; get its length
                    bra       WritePrompt     ; go and print it

DstPrompt           leax      >DstPmpt,pcr    ; point at the destination prompt
                    ldy       #DstPmptL       ; get its length
WritePrompt         bsr       WrNBytes        ; print the prompt
                    leax      ,-s             ; make room on the stack for the answer
                    ldy       #$0001          ; one character
                    clra                      ; from standard input
                    os9       I$Read          ; read the answer
                    lda       ,s+             ; get it off the stack
                    eora      #'C             ; compare it with C
                    anda      #$DF            ; in either case
                    beq       GotC            ; branch if the answer is C
                    bsr       WriteCR         ; end the prompt line
                    puls      a               ; recover which disk to ask for
                    bne       PromptLoop      ; ask again
GotC                bsr       WriteCR         ; end the prompt line
                    puls      a               ; recover which disk was asked for
                    puls      y,x             ; recover the buffer pointer and count
NoSwap              rts                       ; return

WriteCR             pshs      y,x,a           ; save the registers
                    lda       #$01            ; to standard output
                    leax      >CrRtn,pcr      ; point at a carriage return
                    ldy       #80             ; most a line can be
                    os9       I$WritLn        ; write it
                    puls      pc,y,x,a        ; recover the registers and return

* StrLen
*
* Entry:
*   X = pointer to the string (ended by a space, comma or CR)
* Exit:
*   D = length of the string
*   X = pointer past the character that ended it
StrLen              pshs      u               ; save the data area pointer
                    ldu       #$0000          ; start the count at zero
StrLenLp            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; a space ends the name
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$COMA         ; so does a comma
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$CR           ; and the end of the line
                    beq       StrLenEx        ; branch if so
                    leau      1,u             ; count the character
                    bra       StrLenLp        ; look at the next

StrLenEx            tfr       u,d             ; return the count
                    puls      u,pc            ; recover the data area pointer and return

* StrCpy
*
* Entry:
*   X = pointer to the source string
*   Y = pointer to the destination string
* Exit:
*   D = number of bytes copied
*   X = pointer past the character that ended the source string
*   Y = pointer to the byte after the copied string
StrCpy              pshs      u               ; save the data area pointer
                    ldu       #$0000          ; start the count at zero
CopyFnLp            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; a space ends the name
                    beq       CopyFnEx        ; branch if so
                    cmpa      #C$COMA         ; so does a comma
                    beq       CopyFnEx        ; branch if so
                    cmpa      #C$CR           ; and the end of the line
                    beq       CopyFnEx        ; branch if so
                    sta       ,y+             ; copy the character
                    leau      1,u             ; count it
                    bra       CopyFnLp        ; copy the next

CopyFnEx            tfr       u,d             ; return the count
                    puls      u,pc            ; recover the data area pointer and return

* skip over spaces and commas
*
* Entry:
*   X = pointer to the string
* Exit:
*   X = pointer to the first character that is not a space or comma
*   A = that character
SkipSpcs            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; a space
                    beq       SkipSpcs        ; skip it if so
                    cmpa      #C$COMA         ; a comma
                    beq       SkipSpcs        ; skip it if so
                    leax      -1,x            ; back up to the character
                    rts                       ; return

* skip over characters that are not spaces or commas
*
* Entry:
*   X = pointer to the string
* Exit:
*   X = pointer to the first space, comma or CR
*   A = that character
SkipNSpc            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; a space
                    beq       EatOut          ; stop if so
                    cmpa      #C$COMA         ; a comma
                    beq       EatOut          ; stop if so
                    cmpa      #C$CR           ; the end of the line
                    bne       SkipNSpc        ; skip the character if not
EatOut              leax      -1,x            ; back up to the character
                    rts                       ; return

* put the source name pointer in srcfname and the destination in dstfptr
GetSDFl             leay      <srcfname,u     ; the source name goes here
                    bsr       SrchFile        ; find the source name
                    bcs       GetSDFlDone     ; branch if there is none
                    inc       <srccnt         ; a source was found and has no directory part yet
                    leay      <dstfptr,u      ; the destination name goes here
                    bsr       SkipSpcs        ; move past any spaces
                    bsr       SrchFile        ; find the destination name
GetSDFlDone         rts                       ; return

* starting at X, find a file name, skipping leading spaces
SrchFile            lda       ,x              ; get the next character
                    cmpa      #C$CR           ; end of the command line
                    beq       AtLineEnd       ; branch if so
                    stx       ,y              ; the name starts here
SkipFile            bsr       SkipNSpc        ; move past it
ParseOk             clrb                      ; no error
                    rts                       ; return

AtLineEnd           tst       <srccnt         ; was a source name found
                    bne       DeriveDest      ; use its last part as the destination if so
BadPName            ldb       #E$BPNam        ; error code for a bad pathlist
                    coma                      ; flag the error
                    rts                       ; return

DeriveDest          ldx       <srcfname       ; point at the source name
FindBaseLoop        lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; a space
                    beq       GotNameEnd      ; branch if so
                    cmpa      #C$COMA         ; a comma
                    beq       GotNameEnd      ; branch if so
                    cmpa      #C$CR           ; the end of the line
                    beq       GotNameEnd      ; branch if so
                    cmpa      #PDELIM         ; a pathlist delimiter
                    bne       FindBaseLoop    ; branch if not
                    clr       <srccnt         ; note the name has a directory part
                    stx       ,y              ; the destination is the part after it
                    bra       FindBaseLoop    ; look at the next character

GotNameEnd          tst       <srccnt         ; did the name have a directory part
                    beq       HadDirectory    ; branch if so
                    tst       <srcmode        ; copying from the execution directory
                    beq       BadPName        ; cannot copy a file onto itself if not
                    ldx       <srcfname       ; point at the source name
                    stx       ,y              ; use the same name in the data directory
                    bra       ParseOk         ; no error

HadDirectory        lda       -$02,x          ; get the last character of the name
                    cmpa      #PDELIM         ; does the name end in a pathlist delimiter
                    beq       BadPName        ; then there is no file name to use
                    bra       ParseOk         ; no error

DoVerify                                      ; read back the last write and compare it
                    pshs      u,y             ; save the data area pointer and byte count
                    ldx       <writemsb       ; get the high word of the position written at
                    ldu       <writelsb       ; get the low word
                    lda       <dstpath        ; get the destination path number
                    os9       I$Seek          ; go back to where the write started
                    lbcs      Exit            ; exit if that failed
                    ldu       2,s             ; recover the data area pointer
                    leau      copybuff,u      ; point at the copy buffer
                    ldd       ,s              ; get the number of bytes written
                    addd      <writelsb       ; add it to the low word of the position
                    std       <writelsb       ; for the next verify
                    ldd       ,s              ; get the number of bytes written
                    bcc       vfy000          ; branch if the low word did not overflow
                    leax      1,x             ; carry into the high word
                    stx       <writemsb       ; and save it

vfy000              ldy       #$0100          ; read back a verify buffer at a time
                    std       ,s              ; save the bytes left to verify
                    tsta                      ; are there a full buffer of them
                    bne       vfy010          ; branch if so
                    tfr       d,y             ; otherwise read just what is left

vfy010              ldx       2,s             ; get the data area pointer
                    leax      vfybuff,x       ; point at the verify buffer
                    lda       <dstpath        ; get the destination path number
                    os9       I$Read          ; read back from the destination
                    lbcs      Exit            ; exit if that failed

vfy020              lda       ,u+             ; get a byte that was written
                    cmpa      ,x+             ; compare it with the byte read back
                    bne       snderr1         ; report a failed verify if they differ
                    leay      -1,y            ; count the byte
                    bne       vfy020          ; compare the next
                    ldd       ,s              ; get the bytes left to verify
                    subd      #$0100          ; less the buffer just compared
                    bhi       vfy000          ; verify more if any are left
                    puls      u,y,pc          ; recover the registers and return

snderr1             leax      errmsg1,pcr     ; point at the failed verify message
                    lbsr      WrLine          ; print it
                    comb                      ; flag an error
                    ldb       #$01            ; error code one
                    lbra      Exit            ; and exit with it

errmsg1             fcb       C$BELL          ; ring the bell
                    fcc       /Error - write verification failed./ ; failed verify message
                    fcb       C$CR            ; end of the line

                    emod                      ; module CRC
eom                 equ       *               ; end of the module
                    end                       ; end of the source
