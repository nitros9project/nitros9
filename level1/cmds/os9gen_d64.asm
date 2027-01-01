********************************************************************
* OS9gen - Build and Link a Bootstrap File
*
* Ed.    Comments                                       Who YY/MM/DD
* ------------------------------------------------------------------
*   7    From Dragon OS-9 Level One VR 01.02.00
*   8    New os9gen saves from address $EF00 instead of $F000

* DragonDOS BOOT loads sectors (numbered from 0) 2-17 (4096 bytes) into
* RAM at location 9728. The first two bytes of sector 2 must be ASCII 'OS'
* for this to work. It then jumps to 9730 and begins execution.
*
* The boot code switches into RAM mode, and copies the entire section to
* $EF00 and jumps to $EF4F.
* The 4096 bytes contain a few bytes to do the RAM mode switch, then
* immediately after comes the kernel modules; OS9, OS9p2, Init and Boot
* The rest of the bootstrap is in the OS9Boot file. The disk head at LSN0
* contains the LSN of the bootstrap file in field DD.BT.

                    nam       OS9gen
                    ttl       Build and Link a Bootstrap File

* Disassembled 02/04/03 23:17:45 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       8

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
statptr             rmb       2               ; the start of the data area
bfpath              rmb       1               ; the path of the new boot file
devfd               rmb       1               ; the path of the whole device
parmpath            rmb       1               ; the path of the file being merged
unused1             rmb       1               ; cleared but not used
bootsize            rmb       2               ; the size of the boot file
ddbt                rmb       1               ; a copy of DD.BT which is where the boot file starts
ddbtlow             rmb       2               ; the low two bytes of it
ddbtsz              rmb       2               ; a copy of DD.BTSZ which is its size
renamelen           rmb       2               ; the length of the parameters for rename
devopts             rmb       20              ; the start of an options packet
bfdlsn              rmb       2               ; the part of it with the first sector of the file descriptor
bfdlsnlow           rmb       10              ; the low byte of that and the rest of the packet
devend              rmb       2               ; the end of the device name in bootdev
bootdev             rmb       32              ; the names that rename gets as its parameters

* the copy buffer, which goes on to the end of the data area. It also
* takes one sector at a time, and the names below are for the file
* descriptor of the boot file
copybuf             rmb       16              ; the start of the copy buffer
firstlsn            rmb       1               ; the high byte of the first sector of the file
firstlsnlow         rmb       7               ; the rest of that number and what follows it
seg2size            rmb       4522            ; the size of the second segment, the rest of the buffer and the stack
size                equ       .               ; the size of the data area

name                fcs       /OS9gen/        ; the module name
                    fcb       edition         ; the edition number

* the messages. Nothing uses the one that starts with Can't find
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use (caution): os9gen </devname>" ; how to use it
                    fcb       C$LF            ; go to the next line
                    fcc       " ..reads (std input) pathnames until eof," ; where the names of the modules come from
                    fcb       C$LF            ; go to the next line
                    fcc       "   merging paths into new OS9Boot file." ; what is done with them
                    fcb       C$CR            ; end of the line
                    fcc       "Can't find: "  ; meant for the name of a missing file
ErrWrit             fcb       C$LF            ; start on a new line
                    fcc       "Error writing kernel track" ; shown if the boot track cannot be written
                    fcb       C$CR            ; end of the line
TWarn               fcb       C$LF            ; start on a new line
                    fcc       "Warning - Kernel track has" ; shown if the boot track is not marked as used
                    fcb       C$LF            ; go to the next line
                    fcc       "not been allocated properly." ; the second line of the warning
                    fcb       C$LF            ; go to the next line
                    fcc       "Track not written." ; the third line of the warning
                    fcb       C$CR            ; end of the line
BootFrag            fcb       C$LF            ; start on a new line
                    fcc       "Error - OS9boot file fragmented" ; shown if the boot file is in more than one piece
                    fcb       C$LF            ; go to the next line
                    fcc       " This disk will not bootstrap." ; the second line of the message
                    fcb       C$CR            ; end of the line

* names, which end at the byte $FF
Rename              fcc       "RENAME "       ; the name of the command that renames the file
TempBoot            fcc       "TempBoot "     ; the name of the new file until it is complete
                    fcb       $FF             ; end of the name
OS9Boot             fcc       "OS9Boot"       ; the name of the boot file
                    fcb       C$CR            ; end of the parameters of rename
                    fcb       $FF             ; end of the name

* the start of the program. On entry U is the start of the data area
* and X points at the parameters
start               equ       *               ; the start of the program
                    clrb                      ; start with zero
                    stb       <unused1        ; not used
                    stu       <statptr        ; save the start of the data area
                    lda       #PDELIM         ; a device name starts with a slash
                    cmpa      ,x              ; does this one
                    lbne      ShowHelp        ; branch if not
                    os9       F$PrsNam        ; find the end of the name
                    lbcs      ShowHelp        ; branch if that failed
                    lda       #PDELIM         ; a second slash would be a file name
                    cmpa      ,y              ; is there one
                    lbeq      ShowHelp        ; branch if so

* open the whole device, whose name is the device name with an @ after
* it. A still holds the slash that goes in front
                    leay      <bootdev,u      ; point at the space for the name
CopyDevLoop         sta       ,y+             ; put a character in the copy
                    lda       ,x+             ; get the next one
                    decb                      ; count down
                    bpl       CopyDevLoop     ; branch if there are more
                    sty       <devend         ; save where the copy ends
                    lda       #PENTIR         ; this stands for the whole device
                    ldb       #C$SPAC         ; and a space ends the name
                    std       ,y++            ; put both after the name
                    leax      <bootdev,u      ; point at the device name
                    lda       #UPDAT.         ; read and write
                    os9       I$Open          ; open the whole device
                    sta       <devfd          ; save its path
                    lbcs      ShowHelp        ; branch if that failed

* make the names for rename in bootdev, such as /D0/TempBoot OS9Boot.
* The first one alone is also the name of the new file
                    ldx       <devend         ; point past the device name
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
                    lda       #WRITE.         ; the file is only written
                    ldb       #READ.+WRITE.   ; its owner can read and write it
                    os9       I$Create        ; make the new file
                    sta       <bfpath         ; save its path
                    lbcs      Bye             ; branch if that failed
                    ldx       #$0000          ; the high half of the size is zero
                    stx       <bootsize       ; nothing is written yet
                    ldu       #$4000          ; start with 16K so that the file is likely to be in one piece
                    ldb       #SS.Size        ; set the size of the file
                    os9       I$SetStt        ; ask for the space
                    lbcs      Bye             ; branch if that failed
                    ldu       <statptr        ; point at the data area again

* merge the files named on standard input, one to a line, into the new
* file. An empty line or the end of the file ends the list
ReadBLst            clra                      ; read from standard input
                    leax      <copybuf,u      ; point at the buffer
                    ldy       #4096           ; read no more than this
                    os9       I$ReadLn        ; read a line
                    bcs       ListEnd         ; branch if there was none
                    lda       ,x              ; get its first character
                    ldb       #E$EOF          ; take an empty line as the end of the file
                    cmpa      #C$CR           ; is the line empty
                    beq       ListEnd         ; branch if so
                    lda       #READ.          ; the file is only read
                    os9       I$Open          ; open it
                    bcs       OpenErr         ; branch if that failed
                    sta       <parmpath       ; save its path
ReadModLoop         lda       <parmpath       ; get the path of the file
                    leax      <copybuf,u      ; point at the buffer
                    ldy       #4096           ; read as much as this
                    os9       I$Read          ; read a part of it
                    bcs       ReadErr         ; branch if there was no more
                    tfr       y,d             ; take the number of bytes read
                    addd      <bootsize       ; add those before
                    std       <bootsize       ; save the size of the boot file
                    lda       <bfpath         ; get the path of the new file
                    os9       I$Write         ; write them
                    bcc       ReadModLoop     ; branch if that worked to read more
                    lbra      Bye             ; leave with the error

ReadErr             cmpb      #E$EOF          ; was it just the end of the file
                    lbne      Bye             ; branch if not to leave with the error
                    os9       I$Close         ; close the file
                    bra       ReadBLst        ; read the next name

* show the name of a file that cannot be opened. The code saved here
* is not taken back, so B must come through the write
OpenErr             pshs      b               ; save the error code
                    leax      <copybuf,u      ; point at the name
                    ldy       #256            ; write no more than this
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write it
ListErr             lbra      Bye             ; leave with the error

* the list has ended. Get the place of the file descriptor from the
* options, set the final size and close the file
ListEnd             cmpb      #E$EOF          ; was it the end of the list
                    bne       ListErr         ; branch if not to leave with the error
                    leax      devopts,u       ; point at the space for the options
                    ldb       #SS.Opt         ; ask for the options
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

* the boot file must be in one piece. Its file descriptor shows if
* there is a second segment
                    ldx       <bfdlsn,u       ; get the sector of the file descriptor
                    lda       <bfdlsnlow,u    ; get the low byte of its number
                    clrb                      ; make a byte address of it
                    tfr       d,u             ; take the low half of that
                    lda       <devfd          ; get the path of the whole device
                    os9       I$Seek          ; go to the file descriptor
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    leax      <copybuf,u      ; point at the buffer
                    ldy       #256            ; read one sector
                    os9       I$Read          ; read it
                    lbcs      Bye             ; branch if that failed
                    ldd       <seg2size,u     ; get the size of the second segment
                    lbne      ItsFragd        ; branch if there is one

* delete the old boot file if sector 0 has one
                    lda       <devfd          ; get the path of the whole device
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
                    beq       RunRename       ; branch if there is no boot file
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

* put the place and the size of the boot file in sector 0
                    ldu       <statptr        ; point at the data area again
                    ldb       <firstlsn,u     ; get the high byte of the first sector
                    stb       <ddbt           ; save it as the place
                    ldd       <firstlsnlow,u  ; get the rest of the number
                    std       <ddbtlow        ; save that as well
                    ldd       <bootsize       ; get the size of the file
                    std       <ddbtsz         ; save it as the size
                    ldx       #$0000          ; go to the place
                    ldu       #DD.BT          ; of the boot file in sector 0
                    lda       <devfd          ; get the path of the whole device
                    os9       I$Seek          ; which is DD.BT
                    ldu       <statptr        ; point at the data area again
                    lbcs      Bye             ; branch if that failed
                    leax      ddbt,u          ; point at the place and the size
                    ldy       #DD.DAT-DD.BT   ; get their length
                    os9       I$Write         ; write them
                    lbcs      Bye             ; branch if that failed

* see if the boot track is marked as used in the allocation map, as
* format does it. It starts at sector 2 and has 16 sectors, but the
* last test looks at sectors 16 and 19 and not at 16 and 17. If the
* read fails, the message shown is what is in the buffer
                    lbsr      SkLSN1          ; go to the map
                    leax      <copybuf,u      ; point at the buffer
                    ldy       #256            ; read one sector
                    os9       I$Read          ; read the start of the map
                    bcs       WritExit        ; branch if that failed
                    lda       ,x              ; get the bits for sectors 0 to 7
                    anda      #$3F            ; look at sectors 2 to 7
                    eora      #$3F            ; are they all in use
                    lbne      WarnUser        ; branch if not
                    lda       $01,x           ; get the bits for sectors 8 to 15
                    eora      #$FF            ; are they all in use
                    lbne      WarnUser        ; branch if not
                    lda       $02,x           ; get the bits for sectors 16 to 23
                    anda      #$90            ; look at sectors 16 and 19
                    eora      #$90            ; are they in use
                    lbne      WarnUser        ; branch if not

* write the boot track from memory. The read has left the device at
* sector 2, which is where it goes
                    ldx       #Bt.Start       ; point at the kernel in memory
                    ldy       #Bt.Size        ; get its size
                    lda       <devfd          ; get the path of the whole device
                    os9       I$Write         ; write the track
                    bcs       WriteErr        ; branch if that failed
                    os9       I$Close         ; close the device
                    bcs       Bye             ; branch if that failed
                    clrb                      ; there was no error
                    bra       Bye             ; leave the program

* leave the program with a message. All of these but ShowHelp end with
* the status zero
WriteErr            leax      >ErrWrit,pcr    ; point at the message
                    clrb                      ; this is not shown as an error
                    bra       WritExit        ; write it and leave

ShowHelp            leax      >HelpMsg,pcr    ; point at the help text
WritExit            pshs      b               ; save the error code
                    lda       #$02            ; write to standard error
                    ldy       #256            ; write no more than this
                    os9       I$WritLn        ; write the message
                    puls      b               ; get the error code
Bye                 os9       F$Exit          ; leave the program
ItsFragd            leax      >BootFrag,pcr   ; point at the message
                    clrb                      ; this is not shown as an error
                    bra       WritExit        ; write it and leave

* go to the allocation map, which starts at sector 1
SkLSN1              pshs      u               ; save the start of the data area
                    lda       <devfd          ; get the path of the whole device
                    ldx       #$0000          ; the high half of the address
                    ldu       #1*256          ; the low half is sector 1
                    os9       I$Seek          ; go there
                    puls      pc,u            ; restore the register and return

WarnUser            leax      >TWarn,pcr      ; point at the message
                    clrb                      ; this is not shown as an error
                    bra       WritExit        ; write it and leave

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
