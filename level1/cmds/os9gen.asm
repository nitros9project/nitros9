********************************************************************
* OS9Gen - OS-9 bootfile generator
*
*  -e = extended boot (fragmented)
*  -q=<path> = quick gen .. set sector zero pointing to <path>
*  -r = remove pointer to boot file (does not delete file)
*  -s = single drive option
*  -t=<boottrack> = boot track file to use
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   9      ????/??/??
* From OS-9 Level Two Vr. 2.00.01.
*
*  10      2003/06/28  Boisy G. Pitre
* Added -t= option, fixed bug in single disk swap routine if key
* besides 'C' was pressed, minor optimizations.
*
*  l0r2    2003/07/24  Boisy G. Pitre
* Fixed bug introduced in V03.01.03 where os9gen wouldn't write boot
* track on DS disks.
*
*  11      2005/10/10  Boisy G. Pitre
* Added -e option to create fragmented bootfiles.
*
*  12      2006/05/09  Christopher R. Hawks
* Weren't clearing -e option, so all os9boot files were extended.
*
*  13      2011/09/13  Robert Gault
* A flexible buffer is now used to hold the FAT map.
* The boot file name is now copied into the data space for which
* 160 bytes are reserved. F$Mem trashes parameter space.
* DD.BIT can now be used to obtain a reasonably sized FAT with large drives.
* Added error message if not enough room for bit map.
* Replace sectbuff with bitmbuff for all FAT (DD.MAP) work.
* Moved common code in ABMClear & ABMSet to subroutine.
*
* 14       2011/09/16 Robert Gault
* Corrected a typo which occured when committing code. Exit of Initcalc had
* ABM3 in wrong place. Also included C$CR in file name copy.
*
*         2011/09/18 Robert Gault
* Cleaned up code and removed multiple calculations of shift divisor by
* calculating it once and storing it in data.
* Corrected sector count calculation to include partial clusters.

                    nam       OS9Gen
                    ttl       OS-9 bootfile generator

* Disassembled 02/07/06 13:11:11 by Disasm v1.6 (C) 1988 by RML

*Needed for stand alone compile
*LEVEL    equ   2

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; 1 includes the help text and 0 leaves it out
DOHD                set       1               ; 1 allows a boot file on a hard disk

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       12

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. The parameters come first
btfname             rmb       2               ; the name of the boot track file
btflag              rmb       1               ; not zero if that name was given
qfname              rmb       2               ; the name after -q= which is not used
qflag               rmb       1               ; not zero if that was given and not used
rflag               rmb       1               ; not zero if the r option was given and not used
statptr             rmb       2               ; the start of the data area
bfpath              rmb       1               ; the path of the new boot file
devpath             rmb       1               ; the path of the whole device
parmpath            rmb       1               ; the path of the file being merged or zero
unused1             rmb       1               ; cleared but not used
bootsize            rmb       2               ; the size of the boot file
ddbt                rmb       3               ; a copy of DD.BT which is where the boot file starts
ddbtsz              rmb       2               ; a copy of DD.BTSZ which is its size
renamelen           rmb       2               ; the length of the parameters for rename
renamemod           rmb       2               ; the address of the rename module
copysize            rmb       2               ; the size of the copy buffer
copycount           rmb       2               ; the number of bytes in the copy buffer
copyptr             rmb       2               ; where the next bytes go in the copy buffer
tracktest           rmb       7               ; the first bytes of the boot track
devopts             rmb       20              ; the start of an options packet
bfdlsn              rmb       3               ; the part of it with the first sector of the file descriptor
optrest             rmb       9               ; the rest of the options packet
devend              rmb       2               ; the end of the device name in bootdev
eflag               rmb       1               ; not zero for an extended boot file
sngldrv             rmb       1               ; not zero if there is only one drive
bootdev             rmb       32              ; the names that rename gets as its parameters
btshift             rmb       2               ; the number of shifts that divide by the cluster size
bitflag             rmb       1               ; not zero if a division had a remainder
lsn0                rmb       26              ; the first part of sector 0 of the disk
btfstr              rmb       160             ; a copy of the name of the boot track file
bootstart           rmb       2               ; the start of the kernel in memory
mapbyte             rmb       1               ; a byte of the allocation map being tested
sectbuff            rmb       1024            ; a buffer for one sector or line with the stack at its end

* the copy buffer. Its first sector is also used for the file
* descriptor of the boot file, where firstlsn is the first sector of
* the first segment
copybuf             rmb       16              ; the start of the copy buffer
firstlsn            rmb       1               ; the high byte of the first sector of the file
firstlsnlow         rmb       7               ; the rest of that number and what follows it
trackbuf            rmb       7018            ; the buffer for a boot track file

bitmbuf             equ       .               ; the allocation map in memory that is added later
size                equ       .               ; the size of the data area

name                fcs       /OS9Gen/        ; the module name
                    fcb       edition         ; the edition number

                    ifne      DOHELP          ; only with the help text
HelpMsg             fcb       C$LF            ; start with an empty line
                    fcc       "Use (CAUTION): OS9Gen </devname> <opts>" ; how to use it
                    fcb       C$LF            ; go to the next line
                    fcc       " ..reads (std input) pathnames until EOF," ; where the names of the modules come from
                    fcb       C$LF            ; go to the next line
                    fcc       "   merging paths into New OS9Boot file." ; what is done with them
                    fcb       C$LF            ; go to the next line
                    fcc       " -e = extended boot (fragmented)" ; the e option
                    fcb       C$LF            ; go to the next line
                    fcc       " -s = single drive operation" ; the s option
                    fcb       C$LF            ; go to the next line
                    fcc       " -t=boottrack = set boot track file" ; the t option
                    fcb       C$LF,C$CR       ; leave a line empty and end the text
                    endc

* the messages. Nothing uses the first
                    fcc       "Can't find: "  ; meant for the name of a missing file
ErrWrit             fcb       C$LF            ; start on a new line
                    fcc       "Error writing kernel track" ; shown if the boot track cannot be written
                    fcb       C$CR            ; end of the line
MemErr              fcb       C$LF            ; start on a new line
                    fcc       "Not enough memory for bit map" ; shown if the allocation map does not fit in memory
                    fcb       C$CR            ; end of the line
TrkErr              fcb       C$LF            ; start on a new line
                    fcc       "Can't read data" ; shown if the allocation map cannot be read
                    fcb       C$CR            ; end of the line
                    ifeq      DOHD            ; only if hard disks are not allowed
HDGen               fcb       C$LF            ; start on a new line
                    fcc       "Error - cannot gen to hard disk" ; shown for a hard disk
                    fcb       C$CR            ; end of the line
                    endc
                    ifgt      Level-1         ; only on Level 2 and above
CantRel             fcb       C$LF            ; start on a new line
                    fcc       "Error - can't link to Rel module" ; shown if there is no Rel module in memory
                    fcb       C$CR            ; end of the line
                    endc
CarRet              fcb       C$CR            ; ends a line
TheBell             fcb       C$BELL          ; sounds for a wrong key
TWarn               fcb       C$LF            ; start on a new line
                    fcc       "Warning - file(s) present" ; shown if other files use the boot track
                    fcb       C$LF            ; go to the next line
                    fcc       "on track "     ; the text before the track number
                    ifeq      Bt.Track-34     ; is it the boot track of the CoCo
                    fcc       "34"            ; then say so
                    else
                    fcc       "??"            ; it is some other track
                    endc
                    fcc       " - this track" ; the text after the track number
                    fcb       C$LF            ; go to the next line
                    fcc       "not rewritten." ; the second line of the warning
                    fcb       C$CR            ; end of the line
BootFrag            fcb       C$LF            ; start on a new line
                    fcc       "Error - OS9Boot file fragmented" ; shown if the boot file is in more than one piece
                    fcb       C$CR            ; end of the line
                    ifne      0               ; this test is left out
BadTkMsg            fcc       "Error - Boot track file must be 4608 bytes" ; shown for a boot track file of the wrong size
                    fcb       C$CR            ; end of the line
BadTkMsgL           equ       *-BadTkMsg      ; its length
                    endc
Source              fcc       "Ready SOURCE,      hit C to continue: " ; the prompt for the disk with the files
SourceL             equ       *-Source        ; its length
Destin              fcc       "Ready DESTINATION, hit C to continue: " ; the prompt for the disk that gets the boot file
DestinL             equ       *-Destin        ; its length

* names, which end at the byte $FF
Rename              fcc       "RENAME "       ; the name of the command that renames the file
TempBoot            fcc       "TempBoot "     ; the name of the new file until it is complete
                    fcb       $FF             ; end of the name
OS9Boot             fcc       "OS9Boot"       ; the name of the boot file
                    fcb       C$CR            ; end of the parameters of rename
                    fcb       $FF             ; end of the name
                    ifgt      Level-1         ; only on Level 2 and above
TheRel              fcc       "Rel"           ; the first module of the kernel
                    fcb       $FF             ; end of the name
                    endc

* the start of the program. On entry U is the start of the data area,
* X points at the parameters, Y is their end and D is their size. The
* stack moves to the end of sectbuff, and all the memory from copybuf
* on is the copy buffer. That takes in the parameters as well, so
* names from them are copied first. rflag and qflag are not cleared
start               clrb                      ; start with zero
                    stb       <btflag         ; no boot track file was given
                    stb       <unused1        ; not used
                    stb       <sngldrv        ; there is more than one drive
                    stb       <eflag          ; the boot file is not extended
                    stu       <statptr        ; save the start of the data area
                    leas      >copybuf,u      ; put the stack before the copy buffer
                    pshs      u               ; save the start of the data area
                    tfr       y,d             ; take the end of the memory
                    subd      ,s++            ; get the size of the memory
                    subd      #copybuf        ; leave out what comes before the copy buffer
                    clrb                      ; use only whole pages
                    std       <copysize       ; save the size of the copy buffer
                    lda       #PDELIM         ; a device name starts with a slash
                    cmpa      ,x              ; does this one
                    lbne      BadName         ; branch if not
                    os9       F$PrsNam        ; find the end of the name
                    lbcs      ShowHelp        ; branch if that failed
                    lda       #PDELIM         ; a second slash would be a file name
                    cmpa      ,y              ; is there one
                    lbeq      BadName         ; branch if so
                    pshs      b,a             ; save the length of the device name

* take the options. X stays at the device name and Y goes over the
* parameters
parseopt            lda       ,y+             ; get a character
                    cmpa      #'-             ; does an option start here
                    beq       parsein         ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       getdev          ; branch if so
                    bra       parseopt        ; look at the next character

* take the letters after a dash
parsein             ldd       ,y+             ; get the letter and the character after it
                    cmpa      #C$CR           ; is it the end of the line
                    beq       getdev          ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       parseopt        ; branch if so as this option has ended
                    anda      #$DF            ; make the letter upper case
                    cmpa      #'R             ; is it the option to remove the boot file pointer
                    beq       remboot         ; branch if so
                    cmpa      #'S             ; is it the option for a single drive
                    beq       onedrive        ; branch if so
                    cmpa      #'E             ; is it the option for an extended boot file
                    beq       extend          ; branch if so
                    cmpd      #'Q*256+'=      ; is it the option for a quick change
                    beq       quick           ; branch if so
                    cmpd      #'T*256+'=      ; is it the option for a boot track file
                    lbne      SoftExit        ; branch if not to leave
                    leay      1,y             ; step past the equals sign
                    sta       <btflag         ; remember that there is a name
                    pshs      x               ; save the pointer to the device name
                    leax      btfstr,u        ; point at the space for the name
                    stx       btfname,u       ; that is where the name will be

* copy the name of the boot track file. Only the end of the line puts
* an end on the copy. If a space comes after the name the copy has no
* end, and what was in memory follows it
SkipNon             lda       ,y+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       getdev2         ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       parseopt2       ; branch if so
                    sta       ,x+             ; put it in the copy
                    bra       SkipNon         ; go on to the next one

getdev2             sta       ,x              ; end the copy
                    puls      x               ; point at the device name again
                    bra       getdev          ; open the device

parseopt2           puls      x               ; point at the device name again
                    bra       parseopt        ; look for more options

* the options that only set a flag. Nothing looks at rflag, so the r
* option does not remove anything
remboot             inc       <rflag          ; remember the r option
                    bra       parsein         ; look for more letters

onedrive            inc       <sngldrv        ; there is only one drive
                    bra       parsein         ; look for more letters

extend              inc       <eflag          ; the boot file is extended
                    bra       parsein         ; look for more letters

* the q option. Nothing looks at qflag or qfname, so the program goes
* on to make a boot file as usual
quick               leay      1,y             ; step past the equals sign
                    sty       <qfname         ; save the pointer to the name
                    sta       <qflag          ; remember the q option

* open the whole device, whose name is the device name with an @ after
* it
getdev              puls      b,a             ; get the length of the name with a slash in A
                    leay      <bootdev,u      ; point at the space for the name
CopyDevLoop         sta       ,y+             ; put a character in the copy
                    lda       ,x+             ; get the next one
                    decb                      ; count down
                    bpl       CopyDevLoop     ; branch if there are more
                    sty       <devend         ; save where the copy ends
                    ldd       #PENTIR*256+C$SPAC ; this stands for the whole device
                    std       ,y++            ; put it after the name
                    lbsr      GetDest         ; ask for the destination disk
                    leax      <bootdev,u      ; point at the device name
                    lda       #UPDAT.         ; read and write
                    os9       I$Open          ; open the whole device
                    sta       <devpath        ; save its path
                    lbcs      ShowHelp        ; branch if that failed
                    leax      <devopts,u      ; point at the space for the options
                    clrb                      ; SS.Opt is zero
                    os9       I$GetStt        ; get the options of the device
                    lbcs      Bye             ; branch if that failed

                    ifeq      DOHD            ; only if hard disks are not allowed

                    leax      devopts,u       ; point at the options
                    lda       <(PD.TYP-PD.OPT)+devopts,u ; get the device type
                    bpl       AddTempName     ; branch if it is not a hard disk
                    clrb                      ; this is not shown as an error
                    leax      >HDGen,pcr      ; point at the message
                    lbra      WritExit        ; write it and leave

                    endc

* make the names for rename in bootdev, such as /D0/TempBoot OS9Boot.
* The first one alone is also the name of the new file. A device name
* of more than 12 characters does not fit
AddTempName         ldx       <devend         ; point past the device name
                    leay      >TempBoot,pcr   ; point at the name of the new file
                    lda       #PDELIM         ; put a slash before it
AddTempLoop         sta       ,x+             ; put a character in the buffer
                    lda       ,y+             ; get the next one
                    bpl       AddTempLoop     ; branch if it is not the end of the name
                    leay      >OS9Boot,pcr    ; point at the name of the boot file
AddBootLoop         lda       ,y+             ; get a character
                    sta       ,x+             ; put it in the buffer
                    bpl       AddBootLoop     ; branch if it was not the end of the name
                    tfr       x,d             ; take the end of the names
                    leax      <bootdev,u      ; point at their start
                    pshs      x               ; save that
                    subd      ,s++            ; get their length
                    std       <renamelen      ; save it for rename
                    ldd       #WRITE.*256+(READ.+WRITE.) ; write to the file and let its owner read and write it
                    os9       I$Create        ; make the new file
                    sta       <bfpath         ; save its path
                    lbcs      Bye             ; branch if that failed
                    ldx       #$0000          ; the high half of the size is zero
                    stx       <bootsize       ; nothing is written yet
                    ldu       #$3000          ; start with 12K so that the file is likely to be in one piece
                    ldb       #SS.Size        ; set the size of the file
                    os9       I$SetStt        ; ask for the space
                    lbcs      Bye             ; branch if that failed
                    ldu       <statptr        ; point at the data area again
                    bsr       StartBuffer     ; ask for the source disk and start the buffer

* merge the files named on standard input, one to a line, into the new
* file. A line that starts with an asterisk is a comment. An empty
* line or the end of the file ends the list
ReadBLst            leax      sectbuff,u      ; point at the line buffer
                    ldy       #256            ; read no more than this
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; read a line
                    bcs       ListEnd         ; branch if there was none
                    lda       ,x              ; get its first character
                    ldb       #E$EOF          ; take an empty line as the end of the file
                    cmpa      #C$CR           ; is the line empty
                    beq       ListEnd         ; branch if so
                    cmpa      #'*             ; is it a comment
                    beq       ReadBLst        ; branch if so to read the next one
                    lda       #READ.          ; the file is only read
                    os9       I$Open          ; open it
                    bcs       OpenErr         ; branch if that failed
                    sta       <parmpath       ; save its path
ReadModLoop         ldx       <copyptr        ; point at the free part of the copy buffer
                    ldd       <copysize       ; get the size of the buffer
                    subd      <copycount      ; take away what is in it
                    tfr       d,y             ; read as much as fits
                    lda       <parmpath       ; get the path of the file
                    os9       I$Read          ; read a part of it
                    bcc       CountRead       ; branch if there was more
                    cmpb      #E$EOF          ; was it just the end of the file
                    lbne      Bye             ; branch if not to leave with the error
                    os9       I$Close         ; close the file
                    clr       <parmpath       ; there is no file open now
                    bra       ReadBLst        ; read the next name

CountRead           tfr       y,d             ; take the number of bytes read
                    leax      d,x             ; step past them
                    stx       <copyptr        ; the next ones go there
                    addd      <copycount      ; add what was there before
                    std       <copycount      ; save the number of bytes in the buffer
                    cmpd      <copysize       ; is the buffer full
                    bcs       CheckMore       ; branch if not
                    bsr       FlushBuffer     ; write it and start again
                    bcs       ListErr         ; branch if that failed
CheckMore           tst       <parmpath       ; is there still a file open
                    bne       ReadModLoop     ; branch if so to read more of it
                    bra       ReadBLst        ; read the next name

* the list has ended. An error from this last write is not looked at
ListEnd             cmpb      #E$EOF          ; was it the end of the list
                    bne       ListErr         ; branch if not to leave with the error
                    bsr       WriteBuffer     ; write what is left in the buffer
                    bra       CloseBoot       ; go on

* show the name of a file that cannot be opened. The code saved here
* is not taken back, so B must come through the write
OpenErr             pshs      b               ; save the error code
                    leax      sectbuff,u      ; point at the name
                    ldy       #256            ; write no more than this
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write it
ListErr             lbra      Bye             ; leave with the error

* write the copy buffer and start it again
FlushBuffer         bsr       WriteBuffer     ; write it
                    bcs       FlushDone       ; branch if that failed
StartBuffer         lbsr      GetSrc          ; ask for the source disk
                    clra                      ; no bytes
                    clrb                      ; are in the buffer
                    std       <copycount      ; save that
                    leax      >copybuf,u      ; point at the start of the buffer
                    stx       <copyptr        ; the next bytes go there
FlushDone           rts                       ; return to the caller

* write the copy buffer to the new file. The cluster size is taken
* here, but only for a single drive. FShift then uses the copy of
* sector 0 in lsn0, which is not read until later, and not the one
* read here
WriteBuffer         lbsr      GetDest         ; ask for the destination disk
                    ldd       <copycount      ; get the number of bytes
                    beq       FlushDone       ; branch if there are none
                    tst       <sngldrv        ; is there only one drive
                    beq       WriteData       ; branch if not
                    lda       <devpath        ; get the path of the whole device
                    ldx       #$0000          ; the start of the disk
                    ldu       #$0000          ; is sector 0
                    os9       I$Seek          ; go there
                    ldu       <statptr        ; point at the data area again
                    bcs       FlushDone       ; branch if that failed
                    leax      sectbuff,u      ; point at the sector buffer
                    ldy       #256            ; read one sector
                    os9       I$Read          ; read it
                    bcs       FlushDone       ; branch if that failed
                    lbsr      FShift          ; find the number of shifts
                    sty       btshift,u       ; save it
WriteData           lda       <bfpath         ; get the path of the new file
                    leax      >copybuf,u      ; point at the copy buffer
                    ldy       <copycount      ; get the number of bytes
                    os9       I$Write         ; write them
                    bcs       FlushDone       ; branch if that failed
                    tfr       y,d             ; take the number written
                    addd      <bootsize       ; add those written before
                    std       <bootsize       ; save the size of the file
                    clrb                      ; there was no error
                    rts                       ; return to the caller

* all is written. Get the place of the file descriptor from the
* options, set the final size and close the file
CloseBoot           leax      <devopts,u      ; point at the space for the options
                    clrb                      ; SS.Opt is zero
                    lda       <bfpath         ; get the path of the new file
                    os9       I$GetStt        ; get its options
                    lbcs      Bye             ; branch if that failed
                    lda       <bfpath         ; get the path of the new file
                    ldx       #$0000          ; the high half of the size is zero
                    ldu       <bootsize       ; get the size of the file
                    ldb       #SS.Size        ; set the size of the file
                    os9       I$SetStt        ; give back what is not used
                    lbcs      Bye             ; branch if that failed
                    ldu       <statptr        ; point at the data area again
                    os9       I$Close         ; close the file
                    lbcs      ShowHelp        ; branch if that failed

* a boot file that is not extended must be in one piece. Its file
* descriptor shows if there is a second segment
                    tst       <eflag          ; is the file extended
                    bne       nonfrag         ; branch if so as it can be in pieces

                    ldx       <bfdlsn,u       ; get the sector of the file descriptor
                    lda       <bfdlsn+2,u     ; get the low byte of its number
                    clrb                      ; make a byte address of it
                    tfr       d,u             ; take the low half of that
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Seek          ; go to the file descriptor
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    leax      >copybuf,u      ; point at the copy buffer
                    ldy       #256            ; read one sector
                    os9       I$Read          ; read it
                    lbcs      Bye             ; branch if that failed
                    ldd       >copybuf+(FD.SEG+FDSL.S+FDSL.B),u ; get the size of the second segment
                    lbne      ItsFragd        ; branch if there is one

* delete the old boot file if sector 0 has one. An extended boot file
* has a size of zero there, so an old one of that kind is not deleted
* and rename then fails
nonfrag             lda       <devpath        ; get the path of the whole device
                    ldx       #$0000          ; go to the place
                    ldu       #DD.BT          ; of the boot file in sector 0
                    os9       I$Seek          ; which is DD.BT
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    leax      ddbt,u          ; point at the space for it
                    ldy       #DD.DAT-DD.BT   ; read the place and the size
                    os9       I$Read          ; of the boot file
                    lbcs      Bye             ; branch if that failed
                    ldd       <ddbtsz         ; get the size
                    beq       LoadRename      ; branch if there is no boot file
                    ldx       <devend         ; point past the device name
                    leay      >OS9Boot,pcr    ; point at the name of the boot file
                    lda       #PDELIM         ; put a slash before it
AddOldLoop          sta       ,x+             ; put a character in the buffer
                    lda       ,y+             ; get the next one
                    bpl       AddOldLoop      ; branch if it is not the end of the name
                    leax      <bootdev,u      ; point at the whole name
                    os9       I$Delete        ; delete the old boot file
                    ldx       <devend         ; point past the device name
                    leay      >TempBoot,pcr   ; point at the name of the new file
                    lda       #PDELIM         ; put a slash before it
AddNewLoop          sta       ,x+             ; put the names for rename back
                    lda       ,y+             ; get the next character
                    bpl       AddNewLoop      ; branch if it is not the end of the name

* with one drive get the rename command into memory from the source
* disk first
LoadRename          tst       <sngldrv        ; is there only one drive
                    beq       RunRename       ; branch if not
                    clra                      ; any kind of module will do
                    leax      >Rename,pcr     ; point at the name of the command
                    os9       F$Link          ; is it in memory
                    bcc       GotRename       ; branch if so
                    lbsr      GetSrc          ; ask for the source disk
                    os9       F$Load          ; load the command
                    lbcs      Bye             ; branch if that failed
                    lbsr      GetDest         ; ask for the destination disk
GotRename           tfr       u,d             ; take the address of the module
                    ldu       <statptr        ; point at the data area again
                    std       renamemod,u     ; save the address to unlink it later

* rename the new file to OS9Boot
RunRename           lda       #Objct          ; the command is machine code
                    clrb                      ; it needs no extra memory
                    leax      >Rename,pcr     ; point at the name of the command
                    ldy       <renamelen      ; get the length of its parameters
                    leau      <bootdev,u      ; point at its parameters
                    os9       F$Fork          ; start it
                    lbcs      Bye             ; branch if that failed
                    os9       F$Wait          ; wait for it to end
                    lbcs      Bye             ; branch if that failed
                    tstb                      ; did it work
                    lbne      Bye             ; branch if not to leave with its error
                    tst       <sngldrv        ; is there only one drive
                    beq       SetBootPtr      ; branch if not
                    ldu       <statptr        ; point at the data area again
                    ldd       renamemod,u     ; get the address of the command
                    tfr       d,u             ; take it
                    os9       F$UnLink        ; let it go
                    lbcs      Bye             ; branch if that failed

* put the place and the size of the boot file in sector 0. For an
* extended one that is the sector of the file descriptor and zero. The
* high byte of the sector goes to A but B is stored, which is zero
* here, so this is wrong if the descriptor is at sector 65536 or after
SetBootPtr          ldu       <statptr        ; point at the data area again
                    tst       <eflag          ; is the file extended
                    beq       oldstyle        ; branch if not
                    lda       <bfdlsn,u       ; get the high byte of the sector
                    stb       <ddbt           ; store B and not that byte
                    ldd       <bfdlsn+1,u     ; get the rest of the number
                    std       <ddbt+1         ; save it as the place
                    clr       <ddbtsz         ; the size is zero
                    clr       <ddbtsz+1       ; to show that this is a file descriptor
                    bra       around          ; write them

oldstyle            ldb       >firstlsn,u     ; get the high byte of the first sector
                    stb       <ddbt           ; save it as the place
                    ldd       >firstlsnlow,u  ; get the rest of the number
                    std       <ddbt+1         ; save that as well
                    ldd       <bootsize       ; get the size of the file
                    std       <ddbtsz         ; save it as the size
around              ldx       #$0000          ; go to the place
                    ldu       #DD.BT          ; of the boot file in sector 0
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Seek          ; which is DD.BT
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    leax      ddbt,u          ; point at the place and the size
                    ldy       #DD.DAT-DD.BT   ; get their length
                    os9       I$Write         ; write them
                    lbcs      Bye             ; branch if that failed

* read the first part of sector 0 and then the allocation map, which
* starts at sector 1
                    pshs      u               ; save the start of the data area
                    clra                      ; the start
                    clrb                      ; of the disk
                    tfr       d,x             ; is both halves
                    tfr       d,u             ; zero
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Seek          ; go there
                    lbcs      Bye             ; branch if that failed
                    puls      u               ; point at the data area again
                    leax      <lsn0,u         ; point at the space for it
                    ldy       #DD.DAT         ; read as far as the date
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Read          ; read it
                    lbcs      Bye             ; branch if that failed
                    ldd       #$0001          ; track 0 and sector 1
                    lbsr      Seek2LSN        ; go there
                    ldd       <lsn0+DD.MAP,u  ; get the size of the map
                    addd      #bitmbuf+256    ; add the data area and room for the stack
                    os9       F$Mem           ; ask for that much memory
                    leax      MemErr,pcr      ; point at the message
                    lbcs      WritExit        ; branch if that failed
                    tfr       y,s             ; put the stack at the end of it

                    leax      bitmbuf,u       ; point at the space for the map
                    ldy       <lsn0+DD.MAP,u  ; get the size of the map
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Read          ; read the map
                    leax      TrkErr,pcr      ; point at the message
                    lbcs      WritExit        ; branch if that failed

* see if the boot track can be used, and mark it as used in the map. A
* disk with the boot track on track 0, such as that of the Dragon,
* does not need this. If the first four sectors are in use, they must
* hold a boot track, which starts with OS. One with a nop as its fifth
* byte takes the whole track, and another one leaves the last three
* sectors, which must be free. This needs Bt.Sec to be below 3
                    ifne      Bt.Track        ; only if the boot track is not track 0
                    ldd       #Bt.Track*256+Bt.Sec ; the first sector of the boot track
                    ldy       #$0004          ; look at four sectors
                    lbsr      ABMClear        ; are they free
                    bcc       TestRest        ; branch if so
                    ldd       #Bt.Track*256+Bt.Sec ; the first sector of the boot track
                    lbsr      Seek2LSN        ; go there
                    leax      <tracktest,u    ; point at the space for its first bytes
                    ldy       #$0007          ; seven are enough
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Read          ; read them
                    lbcs      Bye             ; branch if that failed
                    leax      <tracktest,u    ; point at them
                    ldd       ,x              ; get the first two
                    cmpd      #256*'O+'S      ; is this a boot track
                    lbne      WarnUser        ; branch if not to leave the track alone
                    lda       $04,x           ; get the fifth byte
                    cmpa      #$12            ; is it a nop
                    beq       MarkTrack       ; branch if so as the whole track is in use
                    ldd       #Bt.Track*256+Bt.Sec+15 ; the sixteenth sector of the boot track
                    ldy       #$0003-Bt.Sec   ; look at the last three sectors
                    lbsr      ABMClear        ; are they free
                    lbcs      WarnUser        ; branch if not to leave the track alone
MarkTrack           clra                      ; get the number of sectors
                    ldb       <lsn0+DD.TKS,u  ; in a track
                    IFNE      Bt.Sec          ; only if the boot area does not start at sector 0
                    subb      #Bt.Sec         ; leave out the sectors before it
                    ENDC
                    tfr       d,y             ; mark that many
                    ldd       #Bt.Track*256+Bt.Sec ; from the first sector of the boot track
                    lbsr      ABMSet          ; mark them as used
                    bra       WriteMap        ; write the map

* the first four sectors are free, so all the others must be as well
TestRest            ldd       #Bt.Track*256+Bt.Sec+4 ; the fifth sector of the boot track
                    ldy       #$000E-Bt.Sec   ; look at the rest of the track
                    lbsr      ABMClear        ; are they free
                    lbcs      WarnUser        ; branch if not to leave the track alone
                    bra       MarkTrack       ; mark the track

* write the map back to the disk
WriteMap            ldd       #$0001          ; track 0 and sector 1
                    lbsr      Seek2LSN        ; go there
                    leax      bitmbuf,u       ; point at the map
                    ldy       <lsn0+DD.MAP,u  ; get its size
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Write         ; write it
                    lbcs      Bye             ; branch if that failed
                    ENDC

* get the boot track from the file that was given, or from memory
                    tst       <btflag         ; was a file given
                    beq       BTMem           ; branch if not
                    lbsr      GetSrc          ; ask for the source disk
                    ldx       btfname,u       ; point at its name
                    lda       #READ.          ; the file is only read
                    os9       I$Open          ; open it
                    lbcs      Bye             ; branch if that failed

                    ifne      0               ; this test is left out
                    ldb       #SS.Size        ; ask for the size of the file
                    os9       I$GetStt        ; get it
                    tfr       u,y             ; take the low half
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    cmpx      #$0000          ; is the high half zero
                    bne       BadBTrak        ; branch if not
                    cmpy      #$1200          ; is it 18 sectors of 256 bytes
                    beq       ReadBTrk        ; branch if so

BadBTrak            leax      BadTkMsg,pcr    ; point at the message
                    ldy       #BadTkMsgL      ; get its length
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write it
                    lbra      Bye             ; leave the program
                    else
                    ldy       #$1200          ; read 18 sectors of 256 bytes
                    endc

* read the boot track file. Y is the size to read, and as much as was
* read is written
ReadBTrk            leax      trackbuf,u      ; point at the buffer for it
                    os9       I$Read          ; read the file
                    lbcs      Bye             ; branch if that failed
                    os9       I$Close         ; close it
                    lbsr      GetDest         ; ask for the destination disk
                    ldd       #Bt.Track*256+Bt.Sec ; the first sector of the boot track
                    lbsr      Seek2LSN        ; go there
                    bra       WrBTrack        ; write the track

* take the boot track from memory. On Level 2 it starts six bytes
* before the Rel module and goes on to the end of page $1E of the
* block of 8K that Rel is in. That is page $FE in the map of the
* system
BTMem
                    ifgt      Level-1         ; is this Level 2 or above

                    pshs      u               ; save the start of the data area
                    lda       #Systm+Objct    ; Rel is a system module
                    leax      >TheRel,pcr     ; point at its name
                    os9       F$Link          ; find it in memory
                    lbcs      RelErr          ; branch if it is not there
                    tfr       u,d             ; take its address
                    puls      u               ; point at the data area again
                    subd      #$0006          ; step back to the start of the boot track
                    std       bootstart,u     ; save that
                    lda       #$E0            ; find the start
                    anda      bootstart,u     ; of its block of 8K
                    ora       #$1E            ; go to the last page to write
                    ldb       #$FF            ; and to the last byte of it
                    subd      bootstart,u     ; take away the start
                    addd      #$0001          ; count that last byte as well
                    tfr       d,y             ; that is the size to write
                    ldd       #Bt.Track*256+Bt.Sec ; the first sector of the boot track
                    lbsr      Seek2LSN        ; go there
                    ldx       bootstart,u     ; point at the start of the boot track

                    else

* on Level 1 it is at a fixed place
                    ldd       #Bt.Track*256+Bt.Sec ; the first sector of the boot track
                    lbsr      Seek2LSN        ; go there
                    ldx       #Bt.Start       ; point at the boot track in memory
                    ldy       #Bt.Size        ; get its size

                    endc

* write the Y bytes at X to the boot track and leave
WrBTrack            lda       <devpath        ; get the path of the whole device
                    os9       I$Write         ; write the track
                    lbcs      WriteErr        ; branch if that failed
                    os9       I$Close         ; close the device
                    lbcs      Bye             ; branch if that failed
                    clrb                      ; there was no error
                    lbra      Bye             ; leave the program

* convert the track in A and the sector in B to a logical sector
* number in D. The track and the number of sides are multiplied in 8
* bits, so the track must be below 128 on a disk with two sides
AbsLSN              pshs      b               ; save the sector
                    ldb       <lsn0+DD.FMT,u  ; get the format of the disk
                    andb      #FMT.SIDE       ; does it have two sides
                    beq       AbsLSN1         ; branch if not
                    ldb       #$02            ; count two sides
                    fcb       $8C             ; skip the next instruction as part of a cmpx
AbsLSN1             ldb       #$01            ; count one side
AbsLSN2             mul                       ; get the number of tracks before this one
                    lda       <lsn0+DD.TKS,u  ; get the number of sectors in a track
                    mul                       ; get the number of sectors before the track
                    addb      ,s+             ; add the sector
                    adca      #$00            ; add the carry to the high byte
                    rts                       ; return to the caller

* find how often to shift a sector number to divide it by DD.BIT, the
* number of sectors in a cluster, which is a power of two. Y is the
* number of shifts
FShift              pshs      d               ; save the register
                    ldd       lsn0+DD.BIT,u   ; get the number of sectors in a cluster
                    ldy       #-1             ; the first shift does not count
SF1                 lsra                      ; divide the number
                    rorb                      ; by two
                    leay      1,y             ; count the shift
                    cmpd      #0              ; is anything left
                    bne       SF1             ; branch if so
                    puls      d,pc            ; restore the register and return

* find the bit in the allocation map for the sector in D. X points at
* the map. On return X points at the byte and A has the one bit set. Y
* is kept
FindMapBit          pshs      y,d             ; save the sector number and the register
                    ldy       btshift,u       ; get the number of shifts for the cluster size
                    cmpy      #0              ; is a cluster one sector
                    beq       GBB3            ; branch if so
GBB2                lsra                      ; divide the sector number
                    rorb                      ; by two
                    leay      -1,y            ; count down the shifts
                    bne       GBB2            ; branch if there are more
GBB3                stb       ,s              ; save the low byte of the cluster number
                    andb      #7              ; keep the number of the bit
                    stb       1,s             ; save it
                    ldy       #3              ; divide by eight
                    ldb       ,s              ; get the low byte of the cluster number
GBB4                lsra                      ; divide the cluster number
                    rorb                      ; by two
                    leay      -1,y            ; count down the shifts
                    bne       GBB4            ; branch if there are more
                    leax      d,x             ; point at the byte in the map
                    puls      d               ; get the number of the bit in B
                    leay      <BitTable,pcr   ; point at the table of bits
                    lda       b,y             ; get the bit
                    puls      pc,y            ; restore the register and return

BitTable            fcb       $80,$40,$20,$10,$08,$04,$02,$01 ; the bit for each sector from the left

* prepare a test or a change of the map. A is the track, B the sector
* and Y the number of sectors. On return X points at the byte in the
* map, A is the first bit and Y is the number of clusters. A part of a
* cluster counts as one
Initcalc            bsr       AbsLSN          ; get the sector number
                    leax      bitmbuf,u       ; point at the map
                    bsr       FindMapBit      ; find the byte and the bit
                    pshs      d,y             ; save the bit and the number of sectors
                    ldy       btshift         ; get the number of shifts for the cluster size
                    cmpy      #0              ; is a cluster one sector
                    bne       ABM2            ; branch if not
                    puls      d,y,pc          ; restore the registers and return

ABM2                ldd       2,s             ; get the number of sectors
                    clr       bitflag,u       ; there is no remainder so far
ABMlp               lsra                      ; divide the number
                    rorb                      ; by two
                    bcc       ABMlp2          ; branch if there was no remainder
                    inc       bitflag,u       ; remember that there was
ABMlp2              leay      -1,y            ; count down the shifts
                    bne       ABMlp           ; branch if there are more
                    tst       bitflag,u       ; was there a remainder
                    beq       ABMnz           ; branch if not
                    incb                      ; count the part of a cluster as one more
ABMnz               tfr       d,y             ; return the number of clusters
                    ldd       ,s              ; get the bit again
                    leas      4,s             ; drop what was saved
ABM3                rts                       ; return to the caller

* test if sectors are free. In spite of the name this changes nothing
* in the map. A is the track, B the sector and Y the number of
* sectors. On return carry is clear if all of them are free. The
* registers are kept. The top of the stack holds the bits to test
ABMClear            pshs      x,y,b,a         ; save the registers
                    bsr       Initcalc        ; find the first byte and bit
                    sta       ,-s             ; save the bit
                    bmi       TestWhole       ; branch if a byte starts here
                    lda       ,x              ; get the byte from the map
                    sta       mapbyte,u       ; save it
TestBitLoop         anda      ,s              ; is this sector in use
                    bne       NotClear        ; branch if so
                    leay      -1,y            ; count down the sectors
                    beq       AreClear        ; branch if all are free
                    lda       mapbyte,u       ; get the byte again
                    lsr       ,s              ; go on to the next bit
                    bcc       TestBitLoop     ; branch if it is in the same byte
                    leax      $01,x           ; point at the next byte
TestWhole           lda       #$FF            ; test all the bits
                    sta       ,s              ; of the bytes that follow
                    bra       CountTested     ; see how many sectors are left

TestByteLoop        lda       ,x              ; get a byte from the map
                    anda      ,s              ; are any of the eight in use
                    bne       NotClear        ; branch if so
                    leax      $01,x           ; point at the next byte
                    leay      -$08,y          ; count down eight sectors
CountTested         cmpy      #$0008          ; are more than eight left
                    bhi       TestByteLoop    ; branch if so to test a whole byte
                    beq       TestLastByte    ; branch if there are just eight
                    lda       ,s              ; start with all the bits
TestMaskLoop        lsra                      ; take away a bit for each
                    leay      -$01,y          ; sector that is left
                    bne       TestMaskLoop    ; branch if there are more
                    coma                      ; turn that into the bits to test
                    sta       ,s              ; save them
TestLastByte        lda       ,x              ; get the last byte
                    anda      ,s              ; are any of them in use
                    bne       NotClear        ; branch if so
AreClear            andcc     #^Carry         ; clear carry as all are free
                    bra       TestDone        ; return

NotClear            orcc      #Carry          ; set carry as one is in use
TestDone            leas      $01,s           ; drop the bits
                    puls      pc,y,x,b,a      ; restore the registers and return

* mark sectors as used in the map. A is the track, B the sector and Y
* the number of sectors. The registers are kept
ABMSet              pshs      y,x,b,a         ; save the registers
                    lbsr      Initcalc        ; find the first byte and bit
                    sta       ,-s             ; save the bit
                    bmi       SetWhole        ; branch if a byte starts here
                    lda       ,x              ; get the byte from the map
SetBitLoop          ora       ,s              ; mark this sector
                    leay      -$01,y          ; count down the sectors
                    beq       SetLastByte     ; branch if all are marked
                    lsr       ,s              ; go on to the next bit
                    bcc       SetBitLoop      ; branch if it is in the same byte
                    sta       ,x              ; put the byte back
                    leax      $01,x           ; point at the next byte
SetWhole            lda       #$FF            ; mark whole bytes from here
                    bra       CountSet        ; see how many sectors are left

SetByteLoop         sta       ,x              ; mark all eight
                    leax      $01,x           ; point at the next byte
                    leay      -$08,y          ; count down eight sectors
CountSet            cmpy      #$0008          ; are more than eight left
                    bhi       SetByteLoop     ; branch if so to mark a whole byte
                    beq       SetLastByte     ; branch if there are just eight
SetMaskLoop         lsra                      ; take away a bit for each
                    leay      -$01,y          ; sector that is left
                    bne       SetMaskLoop     ; branch if there are more
                    coma                      ; turn that into the bits to mark
                    sta       ,s              ; save them
                    lda       ,x              ; get the last byte
                    ora       ,s              ; mark the sectors in it
SetLastByte         sta       ,x              ; put the byte back
                    leas      $01,s           ; drop the bits
                    puls      pc,y,x,b,a      ; restore the registers and return

* go to the track in A and the sector in B on the whole device. The
* program ends if that fails. The registers are kept
Seek2LSN            pshs      u,y,x,b,a       ; save the registers
                    lbsr      AbsLSN          ; get the sector number
                    pshs      a               ; save its high byte
                    tfr       b,a             ; the low byte times 256
                    clrb                      ; is the low half
                    tfr       d,u             ; of the byte address
                    puls      b               ; the high byte
                    clra                      ; is the high half
                    tfr       d,x             ; of the address
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Seek          ; go there
                    lbcs      WriteErr        ; branch if that failed
                    puls      pc,u,y,x,b,a    ; restore the registers and return

* write the first part of sector 0 from lsn0. Nothing calls this
                    clra                      ; the start
                    clrb                      ; of the disk
                    tfr       d,x             ; is both halves
                    tfr       d,u             ; zero
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Seek          ; go there
                    leax      <lsn0,u         ; point at the first part of sector 0
                    ldy       #DD.DAT         ; get its length
                    lda       <devpath        ; get the path of the whole device
                    os9       I$Write         ; write it
                    bcs       Bye             ; branch if that failed
                    rts                       ; return to the caller

* leave the program with a message
WriteErr            leax      >ErrWrit,pcr    ; point at the message
                    bra       WritExit        ; write it

* without the help text this drops the error code, so a bad name, or a
* device that cannot be opened, ends the program with nothing to show
* for it
BadName             ldb       #E$BPNam        ; the name of the device is wrong
ShowHelp            equ       *               ; show the help text or just leave
                    ifne      DOHELP          ; only with the help text
                    leax      >HelpMsg,pcr    ; point at the text
                    else
                    clrb                      ; there was no error
                    bra       Bye             ; leave the program
                    endc
WritExit            pshs      b               ; save the error code
                    lda       #$02            ; write to standard error
                    ldy       #256            ; write no more than this
                    os9       I$WritLn        ; write the message
                    puls      b               ; get the error code
Bye                 os9       F$Exit          ; leave the program

* ask for the source or the destination disk if there is only one
* drive, and wait for the key C. The registers are kept
GetSrc              pshs      u,y,x,b,a       ; save the registers
                    clra                      ; ask for the source disk
                    bra       TstSingl        ; see if there is a need to

GetDest             pshs      u,y,x,b,a       ; save the registers
                    lda       #$01            ; ask for the destination disk
TstSingl            tst       <sngldrv        ; is there only one drive
                    beq       NoPrompt        ; branch if not
AskUser             pshs      a               ; save which disk it is
AskUser2            tsta                      ; is it the source disk
                    bne       Ask4Dst         ; branch if not
Ask4Src             leax      >Source,pcr     ; point at the prompt
                    ldy       #SourceL        ; get its length
                    bra       ShowPrompt      ; write it

Ask4Dst             leax      >Destin,pcr     ; point at the prompt
                    ldy       #DestinL        ; get its length
ShowPrompt          bsr       DoWrite         ; write the prompt
                    leax      ,-s             ; make room for the key
                    ldy       #$0001          ; read one character
                    lda       #$02            ; read from standard error
                    os9       I$Read          ; wait for the key
                    lda       ,s+             ; get it
                    eora      #'C             ; is it a C
                    anda      #$DF            ; in either case
                    beq       GotC            ; branch if so
                    leax      >TheBell,pcr    ; point at the bell
                    ldy       #$0001          ; write one character
                    bsr       DoWrite         ; sound the bell
                    bsr       WriteCR         ; start a new line
                    lda       ,s              ; get which disk it is
                    bra       AskUser2        ; ask again

GotC                bsr       WriteCR         ; start a new line
                    puls      a               ; drop which disk it is
NoPrompt            puls      pc,u,y,x,b,a    ; restore the registers and return

* write the Y bytes at X to standard output
DoWrite             lda       #$01            ; write to standard output
                    os9       I$WritLn        ; write the text
                    rts                       ; return to the caller

* start a new line on standard output. The registers are kept
WriteCR             pshs      y,x,a           ; save the registers
                    lda       #$01            ; write to standard output
                    leax      >CarRet,pcr     ; point at a carriage return
                    ldy       #80             ; write no more than this
                    os9       I$WritLn        ; write it
                    puls      pc,y,x,a        ; restore the registers and return

* the errors that end with the status 1. An option that is not known
* comes to SoftExit with X at the device name, so the parameters are
* shown as the message
ItsFragd            leax      >BootFrag,pcr   ; point at the message
SoftExit            ldb       #$01            ; end with an error
                    bra       WritExit        ; write the message

WarnUser            leax      >TWarn,pcr      ; point at the message
                    bra       SoftExit        ; write it and leave

                    ifgt      Level-1         ; only on Level 2 and above
RelErr              leax      >CantRel,pcr    ; point at the message
                    lbra      WritExit        ; write it and leave with the error
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
