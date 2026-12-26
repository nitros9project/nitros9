********************************************************************
* Cobbler - Write OS9Boot to a disk
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   7      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*          2002/07/20  Boisy G. Pitre
* Modified source to allow for OS-9 Level One and Level Two assembly.
*
*	   2005/11/03  P.Harvey-Smith.
* Added the ability to assemble for either CoCo or Dragon.
*
*        2011/09/13 Robert Gault
* Added support for DD.BIT cluster size.
* Removed hard coded FAT buffer and calculated the size from DD.BIT.
* Added error message if not enough memory for buffer.
* Moved common code into subroutine for CheckAlloc & Allocate.
*
*        2011/09/16 Robert Gault
* Corrected a typo which occured when committing code. Exit of Initcalc had
* ABM3 in wrong place.
*
*        2011/09/18 Robert Gault
* Cleaned up code and removed multiple calculations of shift divisor by
* calculating it once and storing it in data.
* Corrected sector count calculation to include partial clusters.
*
*        2014/12/09 Robert Gault
* Report fragmented OS9Boot as normal but suggest using -e option if
* used with modern Boot module that can handle fragmentation.

                    nam       Cobbler
                    ttl       Write OS9Boot to a disk

* Disassembled 02/07/06 13:08:41 by Disasm v1.6 (C) 1988 by RML

* the next line is only needed to assemble this file on its own. it should not
* be used in the NitrOS-9 project

*Level    equ       2

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       1               ; set this to 0 to leave out the help message

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       9

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
lsn0buff            rmb       26              ; the first part of sector zero of the disk
newbpath            rmb       1               ; the path to the new boot file
devpath             rmb       3               ; the path to the whole disk with two spare bytes
EndDevName          rmb       2               ; the end of the device name in fullbnam
btshift             rmb       2               ; the number of right shifts that divide by the cluster size
bitflag             rmb       1               ; nonzero if that division left a remainder
fullbnam            rmb       20              ; the name of the device and then of the boot file
namerest            rmb       16              ; more room for the name
BootBuf             rmb       7               ; the start of the boot track to see whether it holds boot code
kernelstart         rmb       2               ; the address of the kernel to write
LSNBitmapByte       rmb       1               ; a byte of the allocation map while its bits are tested
datimage            rmb       16              ; the memory map of the system process
pathopts            rmb       20              ; the path options of the new boot file
bootfdlsn           rmb       2               ; the sector of its file descriptor which is PD.FD in the options
optsrest            rmb       10              ; the low byte of it and the rest of the options
bffdbuf             rmb       16              ; the file descriptor of the new boot file
seglsn              rmb       1               ; its first segment starts here
segrest             rmb       7               ; the rest of that segment
seg2size            rmb       232             ; the size of the second segment and the rest of the sector
eflag               rmb       1               ; nonzero if the -e option was given
bootloc             rmb       3               ; the sector of the file descriptor of the new boot file
                    ifgt      Level-1         ; is this for Level 2
copybuff            rmb       76              ; a copy of the system variables and then of each part of the boot file
sysdatptr           rmb       8316            ; the address of the memory map of the system process and more room
                    endc

bitmbuf             equ       .               ; the allocation map goes here in memory asked for later
size                equ       .               ; the size of the data area

name                fcs       /Cobbler/       ; module name
                    fcb       edition         ; edition number

BlockZeroDAT        fcb       $00             ; a memory map that gives access to block zero
                    fcb       $00             ; the second byte of the block number

                    ifne      DOHELP          ; is the help message included
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: COBBLER </devname> [<opts>]" ; the parameters
                    fcb       C$LF            ; start on a new line
                    fcc       "     to create a new system disk" ; what it does
                    fcb       C$LF            ; start on a new line
                    fcc       "-e = extended boot (fragmentation permitted)" ; what the option does
                    fcb       C$CR            ; end of the message
                    endc
WritErr             fcb       C$LF            ; start on a new line
                    fcc       "Error writing kernel track" ; the write of the kernel failed
                    fcb       C$CR            ; end of the message
                    fcb       C$LF            ; start on a new line
                    fcc       "Error - cannot gen to hard disk" ; nothing uses this message
                    fcb       C$CR            ; end of the message
SeekErr             fcb       C$LF            ; start on a new line
                    fcc       "Error seeking sector" ; a move to a sector failed
                    fcb       C$CR            ; end of the message
                    ifne      DRAGON          ; is this for the Dragon
FileWarn            fcb       C$LF            ; start on a new line
                    fcc       "Warning - not a Dragon " ; the root directory is not where a Dragon disk has it
                    fcb       C$LF            ; start on a new line
                    fcc       "disk."         ; the rest of that

                    else
FileWarn            fcb       C$LF            ; start on a new line
                    fcc       "Warning - file(s) present" ; the boot track is in use
                    fcb       C$LF            ; start on a new line
                    fcc       "on track 34 - this track" ; the rest of that

                    endc

                    fcb       C$LF            ; start on a new line
                    fcc       "not rewritten." ; so it was left alone
                    fcb       C$CR            ; end of the message
BootFrag            fcb       C$LF            ; start on a new line
                    fcc       "Error - OS9boot file fragmented" ; the boot file is in more than one piece
                    fcb       C$LF            ; start on a new line
                    fcc       "try using 'cobbler /dev -e' with" ; the option that allows that
                    fcb       C$LF            ; start on a new line
                    fcc       "current NitrOS-9 systems." ; but the boot module must support it
                    fcb       C$CR            ; end of the message
                    ifgt      Level-1         ; is this for Level 2
RelMsg              fcb       C$LF            ; start on a new line
                    fcc       "Error - can't link to Rel module" ; the kernel could not be found in memory
                    fcb       C$CR            ; end of the message
                    endc
BootName            fcc       "OS9Boot "      ; the name of the boot file
                    fcb       $FF             ; end of the name
RelNam              fcc       "Rel"           ; the first module in the kernel track
                    fcb       $FF             ; end of the name
* there may not be enough memory for the allocation map
MemSpace            fcc       "There is not enough memory for buffer space" ; the allocation map does not fit in memory
                    fcb       C$CR            ; end of the message

DragonRootSec       equ       $12             ; the root directory of a Dragon disk is always in sector 18

start               clrb                      ; no error so far
                    stb       eflag,u         ; the -e option has not been given
                    lda       #PDELIM         ; a device name must start with a slash
                    cmpa      ,x              ; does it
                    lbne      ShowHelp        ; show the help if not

                    os9       F$PrsNam        ; find the end of the name
                    lbcs      ShowHelp        ; show the help if it is not a name

                    lda       ,y              ; get the character after the name
                    cmpa      #PDELIM         ; is there a second slash which would mean a file name
                    lbeq      ShowHelp        ; show the help if so

                    cmpa      #C$CR           ; is that the end of the line
                    beq       godoit          ; branch if so as there are no options
                    cmpa      #C$SPAC         ; is it a space
                    lbne      ShowHelp        ; show the help if not
parseopt            lda       ,y+             ; get the next character
                    cmpa      #'-             ; is it the start of an option
                    beq       parsein         ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       godoit          ; branch if so
                    bra       parseopt        ; skip anything else

parsein             lda       ,y+             ; get the option letter
                    anda      #$DF            ; make it uppercase
                    cmpa      #'E             ; is it the option that allows a boot file in pieces
                    lbne      ShowHelp        ; show the help if not
                    inc       eflag,u         ; remember it
godoit              lda       #PDELIM         ; start with a slash
                    leay      <fullbnam,u     ; point at the buffer for the name
CopyDevName         sta       ,y+             ; store the slash and then each character
                    lda       ,x+             ; get the next character
                    decb                      ; one character less
                    bpl       CopyDevName     ; loop back until the whole name is copied

                    sty       <EndDevName     ; save the place where it ends
                    ldd       #PENTIR*256+C$SPAC ; add the character that means the whole disk and a space
                    std       ,y++            ; store both
                    leax      <fullbnam,u     ; point at the name
                    lda       #UPDAT.         ; open it to read and write
                    os9       I$Open          ; open the whole disk
                    sta       <devpath        ; save the path
                    lbcs      ShowHelp        ; show the help if that failed

                    ldx       <EndDevName     ; get the place where the device name ends
                    leay      >BootName,pcr   ; point at the name of the boot file
                    lda       #PDELIM         ; start with a slash
AppendBootName      sta       ,x+             ; store it and then each character
                    lda       ,y+             ; get the next character
                    bpl       AppendBootName  ; loop back until the end of the name

                    pshs      u               ; save the data pointer
                    clra                      ; get two zeros
                    clrb                      ; for the word
                    tfr       d,x             ; the high word of the position
                    tfr       d,u             ; the low word of the position
                    lda       <devpath        ; get the path to the disk
                    os9       I$Seek          ; move to sector zero
                    lbcs      Bye             ; exit if that failed
                    puls      u               ; restore the data pointer
                    leax      lsn0buff,u      ; point at its buffer
                    ldy       #DD.DAT         ; as far as the start and size of the boot file
                    lda       <devpath        ; get the path to the disk
                    os9       I$Read          ; read the start of sector zero
                    lbcs      Bye             ; exit if that failed
                    lbsr      FShift          ; work out how to divide by the cluster size
                    sty       btshift,u       ; save the number of shifts
                    ldd       <DD.MAP         ; get the size of the allocation map
                    addd      #size+256       ; add the data area and 256 bytes for the stack
                    os9       F$Mem           ; ask for that much memory
                    lbcs      NoMem           ; branch if there is not enough
                    tfr       y,s             ; move the stack to the end of it

                    ldd       <DD.BSZ         ; get the size of the present boot file
                    bne       delit           ; branch if there is one
                    tst       eflag,u         ; a file in pieces has no size here
                    beq       CreateBoot      ; branch without the option though such a file may still be there

delit               leax      <fullbnam,u     ; point at the name of the boot file
                    os9       I$Delete        ; delete it

                    clra                      ; get two zeros
                    clrb                      ; for the word
                    sta       <DD.BT          ; there is no boot file now
                    std       <DD.BT+1        ; clear the rest of the sector number
                    std       <DD.BSZ         ; clear the size
                    lbsr      WriteLSN0       ; write that to sector zero

CreateBoot          lda       #WRITE.         ; open the file to write
                    ldb       #READ.+WRITE.   ; give the owner read and write permission
                    leax      <fullbnam,u     ; point at its name
                    os9       I$Create        ; create the new boot file
                    sta       <newbpath       ; save the path
                    lbcs      Bye             ; exit if that failed

                    ifgt      Level-1         ; is this for Level 2
* Level 2: copy the start of the system variables here to find the address and
* size of the boot file, then copy the file through a buffer
                    leax      >BlockZeroDAT,pcr ; point at the map for block zero
                    tfr       x,d             ; where the call wants it
                    ldx       #$0000          ; start at address zero
                    ldy       #$0090          ; 144 bytes which is as far as the last variable needed
                    pshs      u               ; save the data pointer
                    leau      >copybuff,u     ; point at the buffer for them
                    os9       F$CpyMem        ; copy the system variables
                    lbcs      Bye             ; exit if that failed
                    puls      u               ; restore the data pointer
                    leax      >BlockZeroDAT,pcr ; point at the map for block zero
                    tfr       x,d             ; where the call wants it
                    ldx       >sysdatptr,u    ; get the address of the memory map of the system process
                    ldy       #$0010          ; two bytes for each of eight blocks
                    pshs      u               ; save the data pointer
                    leau      <datimage,u     ; point at the buffer for the map
                    os9       F$CpyMem        ; copy it
                    puls      u               ; restore the data pointer
                    lbcs      Bye             ; exit if that failed
                    leax      >copybuff,u     ; point at the copy of the system variables
                    ldd       <D.BtPtr,x      ; get the address of the boot file in the system process
                    pshs      b,a             ; save it as the address to copy from
                    ldd       <D.BtSz,x       ; get the size of the boot file
                    std       <DD.BSZ         ; save it for sector zero
                    pshs      b,a             ; save it as the number of bytes left
CopyBootLoop        ldy       #$2000          ; copy 8K at a time
                    cmpy      ,s              ; is there less than that left
                    bls       CopyChunk       ; branch if not
                    ldy       ,s              ; copy only what is left
CopyChunk           pshs      y               ; save the number of bytes in this part
                    leax      <datimage,u     ; point at the memory map of the system process
                    tfr       x,d             ; where the call wants it
                    ldx       $04,s           ; get the address to copy from
                    pshs      u               ; save the data pointer
                    leau      >copybuff,u     ; point at the buffer for the part
                    os9       F$CpyMem        ; copy it
                    lbcs      Bye             ; exit if that failed
                    puls      u               ; restore the data pointer
                    ldy       ,s              ; get the number of bytes in this part
                    leax      >copybuff,u     ; point at them
                    lda       <newbpath       ; get the path to the new file
                    os9       I$Write         ; write them
                    lbcs      Bye             ; exit if that failed
                    puls      b,a             ; get the number of bytes in this part
                    ldy       $02,s           ; get the address it came from
                    leay      d,y             ; move past it
                    sty       $02,s           ; save the address of the next part
                    nega                      ; make the number of bytes negative
                    negb                      ; the low byte as well
                    sbca      #$00            ; finish the borrow from the low byte
                    ldy       ,s              ; get the number of bytes left
                    leay      d,y             ; take away this part
                    sty       ,s              ; save it
                    bne       CopyBootLoop    ; go back for the next part if there is more
                    leas      $04,s           ; drop the address and the number of bytes

                    else

* Level 1: write the boot file from where it is in memory
                    ldd       >D.BTHI         ; get the end of the boot file in memory
                    subd      >D.BTLO         ; take away its start
                    tfr       d,y             ; that is the number of bytes to write
                    std       <DD.BSZ         ; save it for sector zero
                    ldx       >D.BTLO         ; point at the boot file in memory
                    lda       <newbpath       ; get the path to the new file
                    os9       I$Write         ; write it
                    lbcs      Bye             ; exit if that failed

                    endc

                    leax      <pathopts,u     ; point at the buffer for the options
                    clrb                      ; SS.Opt is zero and reads the path options
                    lda       <newbpath       ; get the path to the new file
                    os9       I$GetStt        ; get them to find the file descriptor
                    lbcs      Bye             ; exit if that failed

                    lda       <newbpath       ; get the path to the new file
                    os9       I$Close         ; close it

                    lbcs      ShowHelp        ; show the help if that failed
                    pshs      u               ; save the data pointer
                    ldx       <pathopts+(PD.FD-PD.OPT),u ; get the high two bytes of the sector of the file descriptor
                    lda       <pathopts+(PD.FD+2-PD.OPT),u ; get the low byte
                    stx       bootloc,u       ; save the sector in case the file is in pieces
                    sta       bootloc+2,u     ; save the low byte of it
                    clrb                      ; a sector starts at a multiple of 256
                    tfr       d,u             ; the low word of the position
                    lda       <devpath        ; get the path to the disk
                    os9       I$Seek          ; move to the file descriptor
                    puls      u               ; restore the data pointer
                    lbcs      Bye             ; exit if that failed

                    leax      bffdbuf,u       ; point at its buffer
                    ldy       #256            ; one sector
                    os9       I$Read          ; read the file descriptor
                    lbcs      Bye             ; exit if that failed
                    ldd       >bffdbuf+(FD.SEG+FDSL.S+FDSL.B),u ; is there a second segment
                    pshs      cc              ; save the answer
                    tst       eflag,u         ; was the -e option given
                    bne       extend          ; branch if so
                    puls      cc              ; get back the answer
                    lbne      IsFragd         ; give up if the file is in pieces
                    bra       notfragd        ; branch if it is not

extend              puls      cc              ; get back the answer
                    beq       notfragd        ; branch if the file is in one piece
                    ldb       bootloc,u       ; get the high byte of the sector of the file descriptor
                    stb       <DD.BT          ; the boot module needs that to find all of the pieces
                    ldd       bootloc+1,u     ; get the low two bytes
                    std       <DD.BT+1        ; save them
                    clra                      ; get two zeros
                    clrb                      ; for the word
                    std       <DD.BSZ         ; a size of zero marks a file in pieces
                    bra       sendit          ; go on to write sector zero

notfragd            equ       *               ; the file is in one piece
                    ldb       >bffdbuf+(FD.SEG),u ; get the high byte of the sector where the file starts
                    stb       <DD.BT          ; save it for sector zero
                    ldd       >bffdbuf+(FD.SEG+1),u ; get the low two bytes
                    std       <DD.BT+1        ; save them
sendit              equ       *               ; the start and size of the boot file are ready
                    lbsr      WriteLSN0       ; write them to sector zero

                    ldd       #$0001          ; the allocation map starts at sector 1
                    lbsr      Seek2LSN        ; move there
                    leax      >bitmbuf,u      ; point at its buffer
                    ldy       <DD.MAP         ; the number of bytes in the map
                    lda       <devpath        ; get the path to the disk
                    os9       I$Read          ; read the map
                    lbcs      Bye             ; exit if that failed

* on the Dragon there is no need to look for files in the boot area. it is on
* track 0 straight after the allocation map and before the root directory, so
* it can never have files in it. but this must be a disk with the Dragon
* format, so check that the root directory is where that has it, which is
* sector 18
                    ifne      DRAGON          ; is this for the Dragon
                    ldd       <DD.DIR+1       ; get the sector of the root directory
                    cmpd      #DragonRootSec  ; is it where a Dragon disk has it
                    beq       RewriteBitmap   ; branch if so as the boot area is always free
                    lbra      TrkAlloc        ; give up if not
                    else

                    ldd       #(Bt.Track*256)+Bt.Sec ; the start of the boot track
                    ldy       #$0004          ; look at the first four sectors
                    lbsr      CheckAlloc      ; are any of them in use
                    bcc       CheckTrackRest  ; branch if not

                    ldd       #(Bt.Track*256)+Bt.Sec ; the start of the boot track
                    lbsr      Seek2LSN        ; move there
                    leax      <BootBuf,u      ; point at the buffer
                    ldy       #$0007          ; seven bytes are enough
                    lda       <devpath        ; get the path to the disk
                    os9       I$Read          ; read the start of the track
                    lbcs      Bye             ; exit if that failed

                    leax      <BootBuf,u      ; point at what was read
                    ldd       ,x              ; get the first two bytes
                    cmpa      #'O             ; boot code starts with OS
                    lbne      TrkAlloc        ; give up if this does not as files are using the track
                    cmpb      #'S             ; test the second letter
                    lbne      TrkAlloc        ; give up if it is not there

                    lda       $04,x           ; get the fifth byte
                    cmpa      #$12            ; is it a NOP
                    beq       MarkBootTrack   ; branch if so as the boot code already has the whole track

                    ldd       #(Bt.Track*256)+Bt.Sec+$0F ; the end of the track which older boot code did not use
                    ldy       #$0003          ; look at the last three sectors
                    lbsr      CheckAlloc      ; are any of them in use
                    lbcs      TrkAlloc        ; give up if so as files are using them

MarkBootTrack       clra                      ; mark the whole track as in use
                    ldb       <DD.TKS         ; get the number of sectors in a track
                    tfr       d,y             ; as the number to mark
                    ldd       #(Bt.Track*256)+Bt.Sec ; the start of the boot track
                    lbsr      Allocate        ; mark them
                    bra       RewriteBitmap   ; go on to write the map

CheckTrackRest      ldd       #(Bt.Track*256)+Bt.Sec+$04 ; the fifth sector of the boot track
                    ldy       #$000E          ; look at the other 14 sectors
                    lbsr      CheckAlloc      ; are any of them in use
                    lbcs      TrkAlloc        ; give up if so as files are using them
                    bra       MarkBootTrack   ; mark the track as in use

                    endc

RewriteBitmap       ldd       #$0001          ; the allocation map starts at sector 1
                    lbsr      Seek2LSN        ; move there
                    leax      >bitmbuf,u      ; point at the new map
                    ldy       <DD.MAP         ; the number of bytes in the map
                    lda       <devpath        ; get the path to the disk
                    os9       I$Write         ; write the map
                    lbcs      Bye             ; exit if that failed

                    ifgt      Level-1         ; is this for Level 2
* Level 2: link to Rel, which is in memory with the rest of the kernel track
                    pshs      u               ; save the data pointer
                    lda       #Systm+Objct    ; a system module in machine code
                    leax      >RelNam,pcr     ; point at the name of the first module in the kernel
                    os9       F$Link          ; find it in memory
                    lbcs      NoRel           ; branch if it is not there
                    tfr       u,d             ; get the address of its header
                    puls      u               ; restore the data pointer
                    subd      #$0006          ; six bytes come before it in the kernel track
                    std       <kernelstart,u  ; save the address of the kernel
                    lda       #$E0            ; keep the number of the 8K block it is in
                    anda      <kernelstart,u  ; by taking the high three bits of the address
                    ora       #$1E            ; the kernel ends at $1EFF in its block
                    ldb       #$FF            ; the low byte of that
                    subd      <kernelstart,u  ; take away the start
                    addd      #$0001          ; count the last byte too
                    tfr       d,y             ; that is the number of bytes to write
                    ldd       #(Bt.Track*256)+Bt.Sec ; the start of the boot track
                    lbsr      Seek2LSN        ; move there
                    lda       <devpath        ; get the path to the disk
                    ldx       <kernelstart,u  ; point at the kernel

                    else

* Level 1: the kernel track is at Bt.Start
                    ldd       #(Bt.Track*256)+Bt.Sec ; the start of the boot track
                    lbsr      Seek2LSN        ; move there
                    lda       <devpath        ; get the path to the disk
                    ldx       #Bt.Start       ; the address of the kernel in memory
                    ldy       #Bt.Size        ; the number of bytes to write

                    endc

                    os9       I$Write         ; write the kernel to the boot track
                    lbcs      WriteBad        ; branch if that failed
                    os9       I$Close         ; close the disk
                    lbcs      Bye             ; exit if that failed
                    clrb                      ; no error
                    lbra      Bye             ; exit

* convert a track and sector to a sector number on the disk
* entry: A = the track and B = the sector
* exit: D = the sector number
AbsLSN              pshs      b               ; save the sector
                    ldb       <DD.FMT         ; get the format of the disk
                    andb      #$01            ; does it have two sides
                    beq       OneSide         ; branch if not
                    ldb       #$02            ; two tracks for each cylinder
                    bra       MultiplyTrack   ; go on to multiply

OneSide             ldb       #$01            ; one track for each cylinder
MultiplyTrack       mul                       ; get the number of tracks before this one
                    lda       <DD.TKS         ; get the number of sectors in a track
                    mul                       ; get the number of sectors before this track
                    addb      ,s+             ; add the sector
                    adca      #$00            ; with the carry
                    rts                       ; return with the sector number in D

* work out the number of shifts that divide by the cluster size in DD.BIT
* exit: Y = the number of shifts
FShift              pshs      d               ; save D for the caller
                    ldd       lsn0buff+DD.BIT,u ; get the number of sectors for each bit of the map
                    ldy       #-1             ; the first shift does not count
SF1                 lsra                      ; halve it
                    rorb                      ; the low byte as well
                    leay      1,y             ; count the shift
                    cmpd      #0              ; is there anything left
                    bne       SF1             ; loop back if so
                    puls      d,pc            ; restore D and return

* find a sector in the allocation map
* entry: D = the sector number and X = the map
* exit: X = the byte of the map and A = the bit in it
GetBitmapBit        pshs      y,d             ; save Y and the sector number
                    ldy       btshift,u       ; get the number of shifts
                    cmpy      #0              ; is there one sector for each bit
                    beq       GBB3            ; branch if so as there is nothing to divide
GBB2                lsra                      ; halve the sector number
                    rorb                      ; the low byte as well
                    leay      -1,y            ; one shift less
                    bne       GBB2            ; loop back until it is a cluster number
GBB3                stb       ,s              ; save the low byte of the cluster
                    andb      #7              ; the low three bits give the place in the byte
                    stb       1,s             ; save them
                    ldy       #3              ; three shifts divide by 8
                    ldb       ,s              ; get back the low byte of the cluster
GBB4                lsra                      ; halve the cluster number
                    rorb                      ; the low byte as well
                    leay      -1,y            ; one shift less
                    bne       GBB4            ; loop back until it is a byte number
* D is now the byte number in the map
                    leax      d,x             ; point at that byte of the map
                    puls      d               ; get the place in the byte in B
                    leay      <BitTable,pcr   ; point at the table of bits
                    lda       b,y             ; get the bit
                    puls      pc,y            ; restore Y and return

BitTable            fcb       $80,$40,$20,$10,$08,$04,$02,$01 ; the bit for each place in a byte

* the start of both CheckAlloc and Allocate
* entry: A = the track, B = the sector and Y = the number of sectors
* exit: A = the bit, X = the byte of the map and Y = the number of clusters
Initcalc            bsr       AbsLSN          ; get the sector number
                    leax      >bitmbuf,u      ; point at the allocation map
                    bsr       GetBitmapBit    ; find the byte and bit for the sector
                    pshs      d,y             ; save the bit and the number of sectors
                    ldy       btshift,u       ; get the number of shifts
                    cmpy      #0              ; is there one sector for each bit
                    bne       CA2             ; branch if not
                    puls      d,y,pc          ; restore them and return as there is nothing to divide

CA2                 ldd       2,s             ; get the number of sectors
                    clr       bitflag,u       ; no remainder yet
* divide the number of sectors by the cluster size
CAloop              lsra                      ; halve it
                    rorb                      ; the low byte as well
                    bcc       CAlp2           ; branch if nothing was lost
                    inc       bitflag,u       ; remember that there was a remainder
CAlp2               leay      -1,y            ; one shift less
                    bne       CAloop          ; loop back until it is a number of clusters
                    tst       bitflag,u       ; was there a remainder
                    beq       CAnz            ; branch if not
                    incb                      ; count the last part of a cluster as a whole one
CAnz                tfr       d,y             ; the number of clusters to look at
                    ldd       ,s              ; get back the bit
                    leas      4,s             ; drop the bit and the number of sectors
                    rts                       ; return

* see whether any of a range of sectors is in use
* entry: A = the track, B = the sector and Y = the number of sectors
* exit: carry set if at least one is in use
CheckAlloc          pshs      y,x,b,a         ; save the registers
                    bsr       Initcalc        ; find the byte and bit and the number of clusters
                    sta       ,-s             ; save the bit
                    bmi       TestWholeBytes  ; branch if it is the first in its byte

                    lda       ,x              ; get the byte from the map
                    sta       <LSNBitmapByte  ; save it as testing the bit changes A
TestFirstBits       anda      ,s              ; is this cluster in use
                    bne       SectorsInUse    ; branch if so

                    leay      -$01,y          ; one cluster less
                    beq       SectorsFree     ; branch if they are all free

                    lda       <LSNBitmapByte  ; get back the byte from the map
                    lsr       ,s              ; go on to the next bit
                    bcc       TestFirstBits   ; loop back until the end of the byte

                    leax      $01,x           ; go on to the next byte
TestWholeBytes      lda       #$FF            ; every bit of a byte
                    sta       ,s              ; save it as the bits to test
                    bra       TestCount       ; start with the number left

TestByteLoop        lda       ,x              ; get the next byte from the map
                    anda      ,s              ; are any of its clusters in use
                    bne       SectorsInUse    ; branch if so

                    leax      $01,x           ; go on to the next byte
                    leay      -$08,y          ; eight clusters less
TestCount           cmpy      #$0008          ; are there more than 8 left
                    bhi       TestByteLoop    ; test a whole byte if so
                    beq       TestLastByte    ; branch if there are just 8

                    lda       ,s              ; get a byte with every bit set
TestMaskLoop        lsra                      ; clear one more from the top
                    leay      -$01,y          ; one cluster less
                    bne       TestMaskLoop    ; loop back until only the bits after the last cluster are set

                    coma                      ; turn it round to get the bits to test
                    sta       ,s              ; save them
TestLastByte        lda       ,x              ; get the last byte from the map
                    anda      ,s              ; are any of those clusters in use
                    bne       SectorsInUse    ; branch if so

SectorsFree         andcc     #^Carry         ; clear carry as they are all free
                    bra       CheckExit       ; go on to return

SectorsInUse        orcc      #Carry          ; set carry as at least one is in use
CheckExit           leas      $01,s           ; drop the saved bit
                    puls      pc,y,x,b,a      ; restore the registers and return


* mark a range of sectors as in use in the copy of the map in memory
* entry: A = the track, B = the sector and Y = the number of sectors
Allocate            pshs      y,x,b,a         ; save the registers
                    lbsr      Initcalc        ; find the byte and bit and the number of clusters
                    sta       ,-s             ; save the bit
                    bmi       MarkWholeBytes  ; branch if it is the first in its byte

                    lda       ,x              ; get the byte from the map
MarkFirstBits       ora       ,s              ; mark this cluster
                    leay      -$01,y          ; one cluster less
                    beq       MarkLastByte    ; branch if they are all marked

                    lsr       ,s              ; go on to the next bit
                    bcc       MarkFirstBits   ; loop back until the end of the byte

                    sta       ,x              ; put the byte back in the map
                    leax      $01,x           ; go on to the next byte
MarkWholeBytes      lda       #$FF            ; every bit of a byte
                    bra       MarkCount       ; start with the number left

MarkByteLoop        sta       ,x              ; mark a whole byte
                    leax      $01,x           ; go on to the next byte
                    leay      -$08,y          ; eight clusters less
MarkCount           cmpy      #$0008          ; are there more than 8 left
                    bhi       MarkByteLoop    ; mark a whole byte if so
                    beq       MarkLastByte    ; branch if there are just 8
MarkMaskLoop        lsra                      ; clear one more from the top
                    leay      -$01,y          ; one cluster less
                    bne       MarkMaskLoop    ; loop back until only the bits after the last cluster are set

                    coma                      ; turn it round to get the bits to mark
                    sta       ,s              ; save them
                    lda       ,x              ; get the last byte from the map
                    ora       ,s              ; mark those clusters
MarkLastByte        sta       ,x              ; put the byte back in the map
                    leas      $01,s           ; drop the saved bit
                    puls      pc,y,x,b,a      ; restore the registers and return

* move to a sector on the disk
* entry: A = the track and B = the sector

Seek2LSN            pshs      u,y,x,b,a       ; save the registers
                    lbsr      AbsLSN          ; get the sector number
                    pshs      a               ; save its high byte
                    tfr       b,a             ; multiply the sector number by 256
                    clrb                      ; the low byte of the position is zero
                    tfr       d,u             ; the low word of the position
                    puls      b               ; get back the high byte
                    clra                      ; the rest of the high word is zero
                    tfr       d,x             ; the high word of the position
                    lda       <devpath        ; get the path to the disk
                    os9       I$Seek          ; move there
                    bcs       SeekBad         ; branch if that failed
                    puls      pc,u,y,x,b,a    ; restore the registers and return

WriteLSN0           pshs      u               ; save the data pointer
                    clra                      ; get two zeros
                    clrb                      ; for the word
                    tfr       d,x             ; the high word of the position
                    tfr       d,u             ; the low word of the position
                    lda       <devpath        ; get the path to the disk
                    os9       I$Seek          ; move to sector zero

                    puls      u               ; restore the data pointer
                    leax      lsn0buff,u      ; point at its buffer
                    ldy       #DD.DAT         ; as far as the start and size of the boot file
                    lda       <devpath        ; get the path to the disk
                    os9       I$Write         ; write it
                    bcs       Bye             ; exit if that failed
                    rts                       ; return

ShowHelp            equ       *               ; the help message if it is included
                    ifne      DOHELP          ; is it included
                    leax      >HelpMsg,pcr    ; point at the message
                    else
                    clrb                      ; no error
                    bra       Bye             ; exit
                    endc

DisplayErrorAndExit pshs      b               ; save the error
                    lda       #$02            ; standard error
                    ldy       #256            ; more than the length of any message
                    os9       I$WritLn        ; print it as far as the carriage return
                    comb                      ; set carry
                    puls      b               ; get back the error
Bye                 os9       F$Exit          ; exit with the status in B

IsFragd             leax      >BootFrag,pcr   ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       DisplayErrorAndExit ; print it and exit

WriteBad            leax      >WritErr,pcr    ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       DisplayErrorAndExit ; print it and exit

SeekBad             leax      SeekErr,pcr     ; point at the message
                    clrb                      ; the exit status will be zero
                    bsr       DisplayErrorAndExit ; print it and exit
TrkAlloc            leax      >FileWarn,pcr   ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       DisplayErrorAndExit ; print it and exit

NoMem               leax      >MemSpace,pcr   ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       DisplayErrorAndExit ; print it and exit

                    ifgt      Level-1         ; is this for Level 2
NoRel               leax      >RelMsg,pcr     ; point at the message
                    bra       DisplayErrorAndExit ; print it and exit with the error in B
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
