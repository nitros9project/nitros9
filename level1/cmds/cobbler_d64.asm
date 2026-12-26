********************************************************************
* Cobbler - Make a bootstrap file
*
* Ed.    Comments                                       Who YY/MM/DD
* ------------------------------------------------------------------
*   5    From Dragon OS-9 Level One VR 01.02.00
*   6    New cobbler saves from address $EF00 instead of $F000

                    nam       Cobbler
                    ttl       Make a bootstrap file

* Disassembled 02/04/03 23:11:02 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       6

                    mod       eom,name,tylg,atrv,start,size ; module header

newpath             rmb       1               ; the path to the new boot file
DevFd               rmb       3               ; the path to the whole disk with two spare bytes
BTLSN               rmb       1               ; the sector where the boot file starts as kept in sector zero
btlsnlow            rmb       2               ; the low two bytes of it
BtSiz               rmb       2               ; the size of the boot file
sttbuf              rmb       20              ; the path options of the new boot file
bootfdlsn           rmb       2               ; the sector of its file descriptor which is PD.FD in the options
optsrest            rmb       10              ; the low byte of it and the rest of the options
nameend             rmb       2               ; the end of the device name in devnam
devnam              rmb       32              ; the name of the device and then of the boot file
secbuff             rmb       16              ; a buffer for one sector
seglsn              rmb       1               ; the first segment in a file descriptor starts here
segrest             rmb       7               ; the rest of that segment
seg2size            rmb       682             ; the size of the second segment and the rest of the buffer and stack
size                equ       .               ; the size of the data area

name                fcs       /Cobbler/       ; module name
                    fcb       edition         ; edition number

HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: Cobbler </devname>" ; the parameters
                    fcb       C$LF            ; start on a new line
                    fcc       "    to create a new system disk" ; what it does
                    fcb       C$CR            ; end of the message
TrackMsg            fcb       C$LF            ; start on a new line
                    fcc       "Error writing kernel track" ; the write of the kernel failed
                    fcb       C$CR            ; end of the message
AllocMsg            fcb       C$LF            ; start on a new line
                    fcc       "Warning - Kernel track has" ; the boot area is not marked as in use
                    fcb       C$LF            ; start on a new line
                    fcc       "not been allocated properly." ; the rest of the reason
                    fcb       C$LF            ; start on a new line
                    fcc       "Track not written." ; so it was left alone
                    fcb       C$CR            ; end of the message
FragMsg             fcb       C$LF            ; start on a new line
                    fcc       "Error - OS9boot file fragmented" ; the boot file is in more than one piece
                    fcb       C$LF            ; start on a new line
                    fcc       " This disk will not bootstrap." ; the boot code cannot load that
                    fcb       C$CR            ; end of the message
BfNam               fcc       "OS9Boot "      ; the name of the boot file
                    fcb       $FF             ; end of the name
start               equ       *               ; the program starts here
                    clrb                      ; no error so far
                    lda       #PDELIM         ; a device name must start with a slash
                    cmpa      ,x              ; does it
                    lbne      Usage           ; show the help if not
                    os9       F$PrsNam        ; find the end of the name
                    lbcs      Usage           ; show the help if it is not a name
                    lda       #PDELIM         ; a second slash would mean a file name
                    cmpa      ,y              ; is there one
                    lbeq      Usage           ; show the help if so
                    leay      <devnam,u       ; point at the buffer for the name
CopyDevName         sta       ,y+             ; store the slash and then each character
                    lda       ,x+             ; get the next character
                    decb                      ; one character less
                    bpl       CopyDevName     ; loop back until the whole name is copied
                    sty       <nameend        ; save the place where it ends
                    lda       #PENTIR         ; add the character that means the whole disk
                    ldb       #C$SPAC         ; and a space to end the name
                    std       ,y++            ; store both
                    leax      <devnam,u       ; point at the name
                    lda       #UPDAT.         ; open it to read and write
                    os9       I$Open          ; open the whole disk
                    sta       <DevFd          ; save the path
                    lbcs      Usage           ; show the help if that failed
                    ldx       <nameend        ; get the place where the device name ends
                    leay      >BfNam,pcr      ; point at the name of the boot file
                    lda       #PDELIM         ; start with a slash
AppendBootName      sta       ,x+             ; store it and then each character
                    lda       ,y+             ; get the next character
                    bpl       AppendBootName  ; loop back until the end of the name
                    lda       <DevFd          ; get the path to the disk
                    pshs      u               ; save the data pointer
                    ldx       #$0000          ; the high word of the position
                    ldu       #DD.BT          ; where sector zero keeps the start and size of the boot file
                    os9       I$Seek          ; move there
                    puls      u               ; restore the data pointer
                    lbcs      Exit            ; exit if that failed
                    leax      BTLSN,u         ; point at the buffer for them
                    ldy       #$0005          ; three bytes for the sector and two for the size
                    os9       I$Read          ; read them
                    lbcs      Exit            ; exit if that failed
                    ldd       <BtSiz          ; get the size of the present boot file
                    beq       CreateBoot      ; branch if there is none
                    leax      <devnam,u       ; point at its name
                    os9       I$Delete        ; delete it
                    clra                      ; get two zeros
                    clrb                      ; for the word
                    sta       <BTLSN          ; there is no boot file now
                    std       <btlsnlow       ; clear the rest of the sector number
                    std       <BtSiz          ; clear the size
                    lbsr      UpLSN0          ; write that to sector zero
CreateBoot          lda       #WRITE.         ; open the file to write
                    ldb       #UPDAT.         ; give the owner read and write permission
                    leax      <devnam,u       ; point at its name
                    os9       I$Create        ; create the new boot file
                    sta       <newpath        ; save the path
                    lbcs      Exit            ; exit if that failed
                    ldd       >$0068          ; get the end of the boot file in memory from D.BTHI
                    subd      >$0066          ; take away its start from D.BTLO
                    tfr       d,y             ; that is the number of bytes to write
                    std       <BtSiz          ; save it as the size too
                    ldx       >$0066          ; point at the boot file in memory
                    lda       <newpath        ; get the path to the new file
                    os9       I$Write         ; write it
                    lbcs      Exit            ; exit if that failed
                    leax      sttbuf,u        ; point at the buffer for the options
                    ldb       #SS.OPT         ; read the path options
                    os9       I$GetStt        ; get them to find the file descriptor
                    lbcs      Exit            ; exit if that failed
                    lda       <newpath        ; get the path to the new file
                    os9       I$Close         ; close it
                    lbcs      Usage           ; show the help if that failed
                    pshs      u               ; save the data pointer
                    ldx       <bootfdlsn,u    ; get the high two bytes of the sector number
                    lda       <optsrest,u     ; get the low byte
                    clrb                      ; a sector starts at a multiple of 256
                    tfr       d,u             ; the low word of the position
                    lda       <DevFd          ; get the path to the disk
                    os9       I$Seek          ; move to the file descriptor
                    puls      u               ; restore the data pointer
                    lbcs      Exit            ; exit if that failed
                    leax      <secbuff,u      ; point at the sector buffer
                    ldy       #$0100          ; one sector
                    os9       I$Read          ; read the file descriptor
                    lbcs      Exit            ; exit if that failed
                    ldd       <seg2size,u     ; is there a second segment
                    lbne      Fragd           ; give up if so as the boot file is in pieces
                    ldb       <seglsn,u       ; get the high byte of the sector where the file starts
                    stb       <BTLSN          ; save it for sector zero
                    ldd       <segrest,u      ; get the low two bytes
                    std       <btlsnlow       ; save them
                    lbsr      UpLSN0          ; write the start and size to sector zero
                    lbsr      SkLSN1          ; move to the allocation map
                    leax      <secbuff,u      ; point at the sector buffer
                    ldy       #$0100          ; one sector
                    os9       I$Read          ; read the map which leaves the path at the boot area
                    bcs       wrerr           ; branch if that failed though X points at the buffer and not at a message
                    lda       ,x              ; get the bits for sectors 0 to 7
                    anda      #$3F            ; sectors 2 to 7 are in the boot area
                    eora      #$3F            ; are they all in use
                    bne       NotAllo         ; give up if not
                    lda       $01,x           ; get the bits for sectors 8 to 15
                    eora      #$FF            ; are they all in use
                    bne       NotAllo         ; give up if not
                    lda       $02,x           ; get the bits for sectors 16 to 23
                    anda      #$90            ; look at sectors 16 and 19
                    eora      #$90            ; are they in use
                    bne       NotAllo         ; give up if not
                    ldx       #Bt.Start       ; the address of the kernel in memory
                    ldy       #Bt.Size        ; the number of bytes to write
                    lda       <DevFd          ; get the path to the disk
                    os9       I$Write         ; write the kernel to the boot area
                    bcs       ETrack          ; branch if that failed
                    os9       I$Close         ; close the disk
                    bcs       Exit            ; exit if that failed
                    clrb                      ; no error
                    bra       Exit            ; exit

SkLSN1              pshs      u               ; save the data pointer
                    lda       <DevFd          ; get the path to the disk
                    ldx       #$0000          ; the high word of the position
                    ldu       #$0100          ; the allocation map is in sector 1
                    os9       I$Seek          ; move there
                    puls      pc,u            ; restore the data pointer and return

Usage               leax      >HelpMsg,pcr    ; point at the help message
wrerr               pshs      b               ; save the error
                    lda       #$02            ; standard error
                    ldy       #$0100          ; more than the length of any message
                    os9       I$WritLn        ; print it as far as the carriage return
                    comb                      ; set carry
                    puls      b               ; get back the error
Exit                os9       F$Exit          ; exit with the status in B

Fragd               leax      >FragMsg,pcr    ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       wrerr           ; print it and exit

ETrack              leax      >TrackMsg,pcr   ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       wrerr           ; print it and exit

* the boot area is not marked as in use
NotAllo             leax      >AllocMsg,pcr   ; point at the message
                    clrb                      ; the exit status will be zero
                    bra       wrerr           ; print it and exit

* write the start and size of the boot file to sector zero
UpLSN0              pshs      u               ; save the data pointer
                    ldx       #$0000          ; the high word of the position
                    ldu       #DD.BT          ; where sector zero keeps the start and size of the boot file
                    lda       <DevFd          ; get the path to the disk
                    os9       I$Seek          ; move there
                    puls      u               ; restore the data pointer
                    bcs       Exit            ; exit if that failed
                    leax      BTLSN,u         ; point at the start and size
                    ldy       #$0005          ; three bytes for the sector and two for the size
                    os9       I$Write         ; write them
                    bcs       Exit            ; exit if that failed
                    rts                       ; return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
