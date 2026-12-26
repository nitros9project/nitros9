********************************************************************
* Backup - Make a backup copy of a disk
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   8      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*   9      2005/05/03  Robert Gault
* Folded in a new option F to permit a .dsk image file to be used
* instead of dev1. Full path or local file can be used. There is
* still a comparison of LSN0 to make sure that a disk actually has
* been formatted for the correct number of sides and tracks.
*
*  10      2008/11/12 Robert Gault
* Removed what seemed unnecessary Close and reOpen lines.
* Relocated verification turn off routine.
* Preservation of new disk ID is now possible per Gene's idea.
* SAVEID is a switch to select save/no_save of ID on destination disk.
* Copy and Verification start at LSN1 since LSN0 gets checked several times anyway.
*
*          2026/05/29  Codex
* Annotated source and normalized comments.

;;; backup
;;;
;;; Syntax: backup [opts] <devname1> <devname2>
;;; Function: Copies all data from one disk to another.
;;; Parameters:
;;;     devname1  The drive containing the disk files you want to back up.
;;;     devname2  The drive containing the disk to which you want to transfer the files.
;;;     opts      One or more of the following options.
;;; Options:
;;;      e        Cancels the backup if a read error occurs.
;;;      S        Backup a diskette using only one drive.
;;;      -v       Don't verify the data written to the destination diskette.
;;;      #nK      Increase to n the amount of memory that backup uses.
;;;
;;; Notes:
;;;
;;; backup performs a sector by sector copy, ignoring file structures. In all
;;; cases, the devices specified must have the same format (size, density, and
;;; so forth) and the destination disk must not have defective sectors. If you
;;; omit both device names, the system assumes you are copying from /DO to /D1.
;;; If you omit only the second device name, OS-9 performs a single-drive
;;; backup on the specified drive. The following demonstrates a complete backup
;;; of /DO to /D1. In the example, the diskette in Drive /D1 is a formatted
;;; diskette with the name MYDISK. Scratched, which appears in one of the
;;; following messages, means erased.
;;; You type:
;;;
;;;      backup [ENTER]
;;;
;;; The screen display and your input are:
;;;
;;;      Ready to backup from /dd to /d1 ?: [Y]
;;;      MYDISK
;;;       is being scratched
;;;      OK?: [Y]
;;;      Sectors copied: $0276
;;;      Verify pass
;;;      Sectors verified: $0276
;;;
;;; Following is an example of a single-drive back up. backup reads a portion
;;; of the source diskette (the diskette you are copying) into memory. It then
;;; prompts you to remove the source diskette and put the destination diskette
;;; (the
;;; diskette receiving the copy) into the drive. After backup writes to the
;;; destination diskette, remove the destination diskette and put the source
;;; diskette back into the drive. Continue swapping as prompted until backup
;;; copies the entire diskette. Giving backup as much memory as possible means
;;; you have to make fewer diskette exchanges. If enough free memory is
;;; available, you can assign up to 56 kilobytes for the backup operation. An
;;; Error 207 means that your computer does not have the specified
;;;
;;;      backup /dO #32k [ENTER]
;;;

                    nam       Backup
                    ttl       Make a backup copy of a disk

* Disassembled 02/04/03 23:08:04 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       1               ; include the help text
* 0 gives the destination the disk ID of the source, 1 keeps its own (RG)
SAVEID              set       0               ; give the destination the disk ID of the source

tylg                set       Prgrm+Objct     ; mark module as a program object
atrv                set       ReEnt+rev       ; mark module reentrant with revision bits
rev                 set       $00             ; module revision byte
edition             set       10              ; module edition byte

                    mod       eom,name,tylg,atrv,start,size ; module header

srcpath             rmb       1               ; the path to the source disk or image file
dstpath             rmb       1               ; the path to the destination disk
srcname             rmb       2               ; where the source name is in strbuf
dstname             rmb       5               ; where the destination name is in strbuf and three spare bytes
digitseen           rmb       1               ; nonzero once a digit has been printed so later zeros are kept
errabrt             rmb       1               ; nonzero to stop at a read error
pmptsng             rmb       1               ; nonzero to prompt for each disk when there is only one drive
dontvfy             rmb       1               ; nonzero to skip the verify pass
fileflg             rmb       1               ; nonzero when the source is an image file
noprompt            rmb       1               ; nonzero for the p option which nothing looks at
srcerr              rmb       1               ; the error from the last read or zero
curlsn              rmb       3               ; the current sector number
sctbuf              rmb       2               ; where the next sector goes in the transfer buffer
numpages            rmb       1               ; the number of 256 byte pages in the transfer buffer
pagcntr             rmb       1               ; the number of pages still free in this pass
dstdev              rmb       32              ; the destination device name with an @ added
optbuf              rmb       32              ; the path options of the destination
bufptr              rmb       2               ; the next free place in strbuf
strbuf              rmb       424             ; where names and messages are put together
stack               rmb       80              ; the stack starts here and grows up into the end of strbuf
* the next two lines must stay together, as the code finds srclsn0 from the
* address of dstlsn0 and the transfer buffer runs on through both of them
dstlsn0             rmb       256             ; sector 0 of the destination and later the start of the transfer buffer
srclsn0             rmb       256             ; sector 0 of the source
backbuff            rmb       14*256          ; the rest of the transfer buffer which grows with the memory given
size                equ       .               ; the size of the data area

name                fcs       /Backup/        ; module name
                    fcb       edition         ; edition number

defparms            fcc       "/d0 /d1"       ; the drives to use when none are named
                    fcb       C$CR            ; the end of the parameters
                    ifne      DOHELP          ; with the help text
* the F option was added by RG
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: Backup [e] [f] [s] [-v]" ; the command
                    fcb       C$LF            ; next line
                    fcc       "            [/dev1 [/dev2]]" ; the drives
                    fcb       C$LF            ; next line
                    fcc       "  e - abort if read error" ; the e option
                    fcb       C$LF            ; next line
                    fcc       "  f - replace dev1 with .dsk image file" ; the f option
                    fcb       C$LF            ; next line
                    fcc       "  p - do not prompt user" ; the p option
                    fcb       C$LF            ; next line
                    fcc       "  s - single drive prompts" ; the s option
                    fcb       C$LF            ; next line
                    fcc       " -v - inhibit verify pass" ; the v option
                    endc
NewLine             fcb       $80+C$CR        ; ends the help text and is also printed after a key press
ReadyMsg            fcc       "Ready to backup from" ; the start of the first question
SpaceText           fcb       $80+C$SPAC      ; ends the question and also follows a sector number
to                  fcs       " to "          ; goes between the two drives
ok                  fcc       "Ok"            ; the start of the second question
ask                 fcs       " ?: "          ; ends both questions
rdysrc              fcs       "Ready Source, hit a key: " ; the prompt for the source disk
rdydst              fcs       "Ready Destination, hit a key: " ; the prompt for the destination disk
SectorMsg           fcs       "Sector $"      ; goes before the number of a bad sector
sctscpd             fcs       "Sectors   copied: $" ; goes before the number of sectors copied
vfypass             fcb       C$LF            ; start on a new line
                    fcc       "Verify pass"   ; the start of the verify pass
                    fcb       $80+C$CR        ; end of the message
sctvfd              fcs       "Sectors verified: $" ; goes before the number of sectors verified
scratch             fcb       C$LF            ; follows the name of the destination disk
                    fcc       " is being scratched" ; warn that its contents will be lost
                    fcb       $80+C$CR        ; end of the message
notsame             fcc       "Disks not formatted identically" ; the disks are not the same size
                    fcb       C$LF            ; carry on with the abort message
bkabort             fcc       "Backup Aborted" ; the backup did not finish
                    fcb       $80+C$CR        ; end of the message

* the registers when this process is forked:
*
*   +-----------------+  <--  Y          (highest address)
*   !   Parameter     !
*   !     Area        !
*   +-----------------+  <-- X, SP
*   !   Data Area     !
*   +-----------------+
*   !   Direct Page   !
*   +-----------------+  <-- U, DP       (lowest address)
*
*   D = parameter area size
*  PC = module entry point abs. address
*  CC = F=0, I=0, others undefined

* the start of the program
start               leas      >stack,u        ; move the stack out of the way of the transfer buffer
                    pshs      b,a             ; save the length of the parameters
                    pshs      u               ; save the start of the data area
                    tfr       y,d             ; get the end of our memory
                    subd      ,s++            ; work out how much memory we have
                    subd      #backbuff-stack ; leave out what comes before the transfer buffer
* A = the number of 256 byte pages for the transfer buffer
                    sta       <numpages       ; the high byte is the number of whole pages
                    clr       <pmptsng        ; assume there are two drives
                    clr       <fileflg        ; assume the source is a disk
                    clr       <errabrt        ; assume read errors do not matter
                    clr       <dontvfy        ; assume the copy is to be verified
                    clr       <srcerr         ; no read error yet
                    leay      <strbuf,u       ; point at the message buffer
                    sty       <bufptr         ; the buffer is empty
                    ldd       ,s++            ; get back the length of the parameters
                    beq       UseDefaults     ; branch if there are none to use the default drives
ParseOptLoop        ldd       ,x+             ; get the next character and the one after it
                    cmpa      #C$SPAC         ; is it a space
                    beq       ParseOptLoop    ; skip it if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       ParseOptLoop    ; skip it if so
                    eora      #'E             ; is it an E
                    anda      #$DF            ; in either case
                    bne       Chk4P           ; branch if not
                    cmpb      #'0             ; does a letter or digit follow
                    bcc       Chk4P           ; branch if so as this is not an option
                    inc       <errabrt        ; stop at a read error
                    bra       ParseOptLoop    ; look for another option

Chk4P               lda       -$01,x          ; get the character again
                    eora      #'P             ; is it a P
                    anda      #$DF            ; in either case
                    bne       Chk4S           ; branch if not
                    inc       <noprompt       ; note it though nothing uses it
                    bra       ParseOptLoop    ; look for another option

Chk4S               lda       -$01,x          ; get the character again
                    eora      #'S             ; is it an S
                    anda      #$DF            ; in either case
                    bne       Chkimg          ; branch if not
                    cmpb      #'0             ; does a letter or digit follow
                    bcc       CheckVerifyOpt  ; branch if so as this is not an option
                    inc       <pmptsng        ; prompt for each disk
                    bra       ParseOptLoop    ; look for another option

* look for the F option, added by RG
Chkimg              lda       -1,x            ; get the character again
                    eora      #'F             ; is it an F
                    anda      #$DF            ; in either case
                    bne       CheckVerifyOpt  ; branch if not
                    cmpb      #'0             ; does a letter or digit follow
                    bcc       CheckVerifyOpt  ; branch if so as this is not an option
                    inc       <fileflg        ; the source is an image file
                    bra       ParseOptLoop    ; look for another option

* end of the F option
CheckVerifyOpt      ldd       -$01,x          ; get the character and the one after it again
                    cmpa      #'-             ; is it a dash
                    bne       CheckSource     ; branch if not as the options are over
                    eorb      #'V             ; is it followed by a V
                    andb      #$DF            ; in either case
                    bne       CheckSource     ; branch if not as the options are over
                    ldd       ,x+             ; step past the V and get what follows it
                    cmpb      #'0             ; does a letter or digit follow
                    bcc       CheckSource     ; branch if so as this is not an option
                    inc       <dontvfy        ; skip the verify pass
                    bra       ParseOptLoop    ; look for another option

CheckSource         lda       ,-x             ; step back to the first character that is not an option
                    tst       <fileflg        ; is the source an image file
                    bne       StartPrompt     ; branch if so as its name need not start with a slash
                    cmpa      #PDELIM         ; does a device name start here
                    beq       StartPrompt     ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    lbne      ShowHelp        ; show the help if it is anything else
UseDefaults         leax      >defparms,pcr   ; use the default drives
StartPrompt         leay      >ReadyMsg,pcr   ; point at the first question
                    lbsr      AppendString    ; start the message with it
                    ldy       <bufptr         ; the source name goes next
                    sty       <srcname        ; remember where it is
                    tst       <fileflg        ; is the source an image file
                    bne       CopyImageName   ; branch if so as its name can hold more than one slash
                    lbsr      CopyPathName    ; copy the source device name
                    bra       FindDestLoop    ; go on to the destination

CopyImageName       lbsr      getnm           ; copy the name of the image file
FindDestLoop        lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       FindDestLoop    ; skip it if so
                    cmpa      #C$COMA         ; is it a comma
                    beq       FindDestLoop    ; skip it if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       CheckDest       ; branch if not as there is a destination
                    inc       <pmptsng        ; one drive is used for both disks
                    ldx       <srcname        ; the source name is the destination name too
                    lda       ,x+             ; get its first character
CheckDest           cmpa      #PDELIM         ; does it start with a slash
                    lbne      ShowHelp        ; show the help if not
                    leax      -$01,x          ; step back to the start of the name
                    leay      >to,pcr         ; point at the word between the names
                    lbsr      AppendString    ; add it to the message
                    ldy       <bufptr         ; the destination name goes next
                    sty       <dstname        ; remember where it is
                    lbsr      CopyPathName    ; copy the destination device name
                    leay      >ask,pcr        ; point at the end of the question
                    lbsr      getkey          ; ask it and get the answer
                    comb                      ; set carry though exit does not use it
                    eora      #'Y             ; is it a Y
                    anda      #$DF            ; in either case
                    lbne      exit            ; exit if not
                    tst       <fileflg        ; is the source an image file
                    bne       OpenSource      ; branch if so to open it as it is
                    ldx       <srcname        ; point at the source device name
                    ldd       #'@*256+C$SPAC  ; an @ opens the whole disk as one file
FindEndLoop         cmpb      ,x+             ; is this the space after the name
                    bne       FindEndLoop     ; loop back until it is found
                    std       -$01,x          ; add the @ and keep a space after it
OpenSource          ldx       <srcname        ; point at the source name
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the source
                    bcs       CheckIOErr      ; branch if that failed
* moved here when the close and reopen went (RG)
                    sta       <srcpath        ; save the path to the source
                    leax      >srclsn0,u      ; point at the buffer for sector 0
                    ldy       #256            ; one sector
                    os9       I$Read          ; read sector 0 of the source
                    bcs       CheckIOErr      ; branch if that failed
                    ldx       <dstname        ; point at the destination device name
                    leay      <dstdev,u       ; it is changed in its own buffer
CopyDevLoop         ldb       ,x+             ; get the next character
                    stb       ,y+             ; copy it
                    cmpb      #C$SPAC         ; is it the space after the name
                    bne       CopyDevLoop     ; loop back until it is copied
                    ldd       #'@*256+C$SPAC  ; an @ opens the whole disk as one file
                    std       -$01,y          ; add the @ and keep a space after it
                    leax      <dstdev,u       ; point at the finished name
                    lda       #READ.+WRITE.   ; open it to read and write
                    os9       I$Open          ; open the destination
CheckIOErr          lbcs      ReportErr       ; report the error if there was one
                    sta       <dstpath        ; save the path to the destination
* moved here so that the close and reopen could go (RG)
                    leax      <optbuf,u       ; point at the option buffer
                    ldb       #SS.OPT         ; the path options
                    os9       I$GetStt        ; read the options of the destination path
                    ldb       #$01            ; any nonzero value turns the check off
                    stb       PD.VFY,x        ; meant to stop RBF checking each write but this is past the end of optbuf
                    ldb       #SS.OPT         ; the path options
                    os9       I$SetStt        ; write them back
                    lbcs      ReportErr       ; branch if that failed
* the copy starts at sector 1 as sector 0 is dealt with here (RG)
                    clr       <curlsn         ; clear the high byte of the sector number
                    clr       <curlsn+1       ; clear the middle byte
                    clr       <curlsn+2       ; clear the low byte
                    inc       <curlsn+2       ; start from sector 1
                    lbsr      PromptDest      ; ask for the destination disk if there is one drive
                    lda       <dstpath        ; get the path to the destination
                    leax      >dstlsn0,u      ; point at the buffer for sector 0
                    ldy       #256            ; one sector
                    os9       I$Read          ; read sector 0 of the destination
                    pshs      u,x             ; save the registers the seek uses
                    ldx       #$0000          ; the high half of position zero
                    leau      ,x              ; and the low half
                    os9       I$Seek          ; go back to sector 0
                    puls      u,x             ; restore the registers
                    bcs       CheckIOErr      ; branch if the seek failed as an error from the read is lost
                    ldd       >srclsn0-dstlsn0,x ; get the size of the source in sectors
                    cmpd      ,x              ; is the destination the same size
                    bne       DsksNOk         ; branch if not
                    ldb       >srclsn0-dstlsn0+2,x ; get the low byte of the source size
                    cmpb      DD.TOT+2,x      ; is that the same too
                    beq       DsksOk          ; branch if so
DsksNOk             leay      >notsame,pcr    ; the disks do not match
                    lbra      ShowFailure     ; say so and exit

DsksOk              leax      >dstlsn0,u      ; point at sector 0 of the destination
                    lda       #$80+'?         ; a question mark with the high bit set
                    sta       <DD.OPT,x       ; put it after the disk name in case the name has no end
                    leay      <DD.NAM,x       ; point at the disk name
                    lbsr      AppendString    ; start the message with it
                    leay      >scratch,pcr    ; point at the warning
                    lbsr      WriteMessage    ; warn that the disk will be overwritten
                    leay      >ok,pcr         ; point at the second question
                    lbsr      getkey          ; ask it and get the answer
                    comb                      ; set carry though exit does not use it
                    eora      #'Y             ; is it a Y
                    anda      #$DF            ; in either case
                    lbne      exit            ; exit if not
                    lda       <dstpath        ; get the path to the destination
                    leax      >srclsn0,u      ; point at sector 0 of the source
                    ifne      SAVEID          ; is the disk ID to be kept
* keep the disk ID of the destination, which was Gene's idea (RG)
                    pshs      d               ; save the path
                    leay      >dstlsn0,u      ; point at sector 0 of the destination
                    ldd       <DD.DSK,y       ; get its disk ID
                    std       <DD.DSK,x       ; write that instead of the ID of the source
                    puls      d               ; restore the path
                    endif
                    ldy       #256            ; one sector
                    os9       I$Write         ; write it to the destination
                    lbcs      ReportErr       ; branch if that failed
                    pshs      u               ; save the start of the data area
                    ldx       #$0000          ; the high half of position zero
                    leau      ,x              ; and the low half
                    os9       I$Seek          ; go back to sector 0
                    puls      u               ; restore the start of the data area
                    lbcs      ReportErr       ; branch if that failed
                    leax      >srclsn0,u      ; point at the buffer again
                    os9       I$Read          ; read the sector back which moves on to sector 1
                    lbcs      ReportErr       ; branch if that failed
copyloop            leay      >rdysrc,pcr     ; point at the source prompt
                    lbsr      doprompt        ; ask for the source disk if there is one drive
                    lda       <numpages       ; get the size of the transfer buffer
                    sta       <pagcntr        ; all of it is free
                    leax      >dstlsn0,u      ; point at its start
                    lbsr      FillBuffer      ; fill it from the source
                    lbsr      PromptDest      ; ask for the destination disk if there is one drive
                    ldd       <sctbuf         ; get the end of what was read
                    leax      >dstlsn0,u      ; point at the start of the buffer
                    stx       <sctbuf         ; save it for the subtraction
                    subd      <sctbuf         ; work out how many bytes were read
                    beq       CheckCopyDone   ; branch if there were none
                    tfr       d,y             ; that many are to be written
                    lda       <dstpath        ; get the path to the destination
* DriveWire note: backup /x1 /d1 returns error 247 at this I$Write
                    os9       I$Write         ; write them
                    bcs       ReportErr       ; branch if that failed
CheckCopyDone       lda       <srcerr         ; get the last read error
                    cmpa      #E$EOF          ; was it the end of the source
                    bne       copyloop        ; go back for more if not
                    leay      >sctscpd,pcr    ; point at the message for sectors copied
                    lbsr      ShowSectorCount ; print it with the number of sectors
                    tst       <dontvfy        ; is the verify pass wanted
                    bne       exit            ; branch if not as the backup is done
* the verify pass, which only checks that every sector can be read
                    leay      >vfypass,pcr    ; point at the message for the verify pass
                    lbsr      WriteMessage    ; print it
                    lda       <dstpath        ; get the path to the destination
                    sta       <srcpath        ; read from it this time
                    pshs      u               ; save the start of the data area
                    ldx       #$0000          ; the high half of the position
                    leau      1,x             ; the low half is 1 which is only byte 1 of sector 0
                    os9       I$Seek          ; go to that position
                    puls      u               ; restore the start of the data area
                    clr       <curlsn         ; clear the high byte of the sector number
                    clr       <curlsn+1       ; clear the middle byte
                    clr       <curlsn+2       ; clear the low byte
                    clr       <srcerr         ; no read error yet
VerifyLoop          lda       <numpages       ; get the size of the transfer buffer
                    sta       <pagcntr        ; all of it is free
                    leax      >dstlsn0,u      ; point at its start
                    lbsr      FillBuffer      ; read until it is full to see that the sectors can be read
                    lda       <srcerr         ; get the last read error
                    cmpa      #E$EOF          ; was it the end of the disk
                    bne       VerifyLoop      ; go back for more if not
                    leay      >sctvfd,pcr     ; point at the message for sectors verified
                    lbsr      ShowSectorCount ; print it with the number of sectors
                    bra       exit            ; the backup is done

ReportErr           os9       F$PErr          ; print the error
                    leay      >bkabort,pcr    ; point at the abort message
ShowFailure         lbsr      WriteMessage    ; print the message that Y points at
                    comb                      ; set carry though F$Exit does not use it
exit                ldb       #$00            ; no error even when something went wrong
                    os9       F$Exit          ; exit

* fill the transfer buffer. enter at FillBuffer with X = its start and pagcntr
* set. sctbuf ends up just past the last sector and srcerr holds any error
ReadSector          ldy       #256            ; one sector
                    lda       <srcpath        ; get the path being read
                    os9       I$Read          ; read a sector into the buffer
                    bcc       CountSector     ; branch if it was read
                    stb       <srcerr         ; save the error
                    cmpb      #E$EOF          ; is it the end of the disk
                    beq       FillDone        ; branch if so
                    lbsr      ShowBadSector   ; print the number of the bad sector
                    ldb       <srcerr         ; get the error again
                    tst       <errabrt        ; should a read error stop the backup
                    bne       ReportErr       ; branch if so
                    os9       F$PErr          ; print the error and carry on
CountSector         ldd       <curlsn+1       ; get the low bytes of the sector number
                    addd      #$0001          ; count this sector
                    std       <curlsn+1       ; save them
                    bcc       CheckReadErr    ; branch if there is no carry
                    inc       <curlsn         ; carry into the high byte
CheckReadErr        tst       <srcerr         ; was there an error
                    beq       NextSector      ; branch if not
                    pshs      u               ; save the start of the data area
                    ldx       <curlsn         ; the high bytes of the sector number are the high half of the position
                    tfr       b,a             ; the low byte goes one byte higher as a sector is 256 bytes
                    clrb                      ; and the lowest byte is zero
                    tfr       d,u             ; that is the low half of the position
                    lda       <srcpath        ; get the path being read
                    os9       I$Seek          ; step over the bad sector
                    puls      u               ; restore the start of the data area
                    clr       <srcerr         ; the error has been dealt with
NextSector          ldx       <sctbuf         ; get the place of this sector in the buffer
                    leax      >256,x          ; the next one goes after it
FillBuffer          stx       <sctbuf         ; save where the next sector goes
                    lda       <pagcntr        ; get the number of free pages
                    suba      #$01            ; use one
                    sta       <pagcntr        ; save the number that are left
                    bcc       ReadSector      ; branch if there was one to use
FillDone            rts                       ; return with the buffer full or at the end of the disk

ShowHelp            equ       *               ; the parameters were wrong
                    ifne      DOHELP          ; with the help text
                    leax      <strbuf,u       ; point at the message buffer
                    stx       <bufptr         ; drop what is in it
                    leay      >HelpMsg,pcr    ; point at the help text
                    lbra      ShowFailure     ; print it and exit
                    else
                    bra       exit            ; exit without a word
                    endc

* ask for the destination disk
PromptDest          leay      >rdydst,pcr     ; point at the destination prompt
* print the string at Y and wait for a key, but only with a single drive
doprompt            tst       <pmptsng        ; is there only one drive
                    beq       PromptDone      ; return if not
* print the string at Y and wait for a key, exit: A = the key
getkey              bsr       WriteMessage    ; print the prompt
                    pshs      y,x,b,a         ; save the registers with A on top of the stack
                    leax      ,s              ; read the key over the saved A
                    ldy       #$0001          ; one character
                    clra                      ; from standard input
                    os9       I$Read          ; wait for a key
                    leay      >NewLine,pcr    ; point at a carriage return
                    bsr       WriteMessage    ; move to a new line
                    puls      y,x,b,a         ; restore the registers with the key in A
                    anda      #$7F            ; drop the high bit
PromptDone          rts                       ; return with the key

* copy the name of an image file, as F$PrsNam stops at the second slash (RG)
getnm               pshs      x               ; save the start of the name
                    ldb       #-1             ; the count will be one less than the characters to copy
gtnm2               lda       ,x+             ; get the next character
                    incb                      ; count it
                    cmpa      #C$SPAC         ; is it a space
                    beq       gtnm3           ; branch if so as the name is over
                    cmpa      #C$COMA         ; is it a comma
                    bne       gtnm2           ; loop back if not even at the end of the line
gtnm3               puls      x               ; go back to the start of the name
                    bra       CopyNameLoop    ; copy the name and the character after it

* copy a device name to the message
* entry: X = the name, exit: X = just past it
CopyPathName        pshs      x               ; save the start of the name
                    os9       F$PrsNam        ; find its length without the slash
                    puls      x               ; go back to the start of the name
                    bcs       ShowHelp        ; branch if it is not a name
CopyNameLoop        lda       ,x+             ; get the next character
                    bsr       AppendChar      ; add it to the message
                    decb                      ; one less to copy
                    bpl       CopyNameLoop    ; loop back until the slash and the name are copied
                    rts                       ; return with X just past the name

* add the string at Y to the message, up to a character with its high bit set
AppendString        lda       ,y              ; get the next character of the string
                    anda      #$7F            ; drop the high bit
                    bsr       AppendChar      ; add it to the message
                    lda       ,y+             ; was that the last one
                    bpl       AppendString    ; loop back if not
AppendDone          rts                       ; return with Y just past the string

* add the string at Y to the message and write the message to standard error
WriteMessage        bsr       AppendString    ; add the string at Y to the message
                    pshs      y,x,a           ; save the registers
                    ldd       <bufptr         ; get the end of the message
                    leax      <strbuf,u       ; point at its start
                    stx       <bufptr         ; the next message starts there again
                    subd      <bufptr         ; work out its length
                    tfr       d,y             ; that many bytes
                    lda       #$02            ; to standard error
                    os9       I$WritLn        ; write it as far as a carriage return
                    puls      pc,y,x,a        ; restore the registers and return

ShowBadSector       leay      >SectorMsg,pcr  ; point at the message for a bad sector
* print the string at Y and the current sector number in hexadecimal
ShowSectorCount     bsr       AppendString    ; start with the message at Y
                    lda       <curlsn         ; get the high byte of the sector number
                    bsr       AppendHexFirst  ; print it without leading zeros
                    inc       <digitseen      ; print every digit from here on
                    lda       <curlsn+1       ; get the middle byte
                    bsr       AppendHexByte   ; print it
                    lda       <curlsn+2       ; get the low byte
                    bsr       AppendHexByte   ; print it
                    leay      >SpaceText,pcr  ; end with a space
                    bra       WriteMessage    ; write the message and return

* add A to the message as two hexadecimal digits without leading zeros
AppendHexFirst      clr       <digitseen      ; no digit has been printed yet
AppendHexByte       pshs      a               ; save the byte
                    lsra                      ; move the high digit down
                    lsra                      ; second of the four shifts
                    lsra                      ; third of the four shifts
                    lsra                      ; fourth of the four shifts
                    bsr       AppendHexDigit  ; print the high digit
                    puls      a               ; get the byte back
                    anda      #$0F            ; keep the low digit
AppendHexDigit      tsta                      ; is the digit zero
                    beq       CheckDigitSeen  ; branch if so
                    sta       <digitseen      ; note that a digit is being printed
CheckDigitSeen      tst       <digitseen      ; has a digit been printed
                    beq       AppendDone      ; return if not to leave out a leading zero
                    adda      #'0             ; make it an ASCII digit
                    cmpa      #'9             ; is it above 9
                    bls       AppendChar      ; branch if not
                    adda      #'A-'9-1        ; move it up to the letters A to F
* add the character in A to the message
AppendChar          pshs      x               ; save the X of the caller
                    ldx       <bufptr         ; get the next free place in the buffer
                    sta       ,x+             ; store the character there
                    stx       <bufptr         ; save the next free place
                    puls      pc,x            ; restore X and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
