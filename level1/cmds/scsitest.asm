********************************************************************
* scsitest - Test a SCSI device through the SS.DCmd call
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2005/12/11  Boisy G. Pitre
* Created.

                    nam       scsitest
                    ttl       Test a SCSI device through the SS.DCmd call

                    ifp1
                    use       defsfile        ; the system definitions
                    use       scfdefs
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. The first three are the SCSI command READ
code                rmb       1               ; the command code
lsn                 rmb       3               ; the number of the block
left                rmb       2               ; the number of blocks and a control byte
path                rmb       1               ; the path of the device
txbuff              rmb       2048            ; the path name and then the data with room for a sector of a CD-ROM
                    rmb       200             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

* the messages and the SCSI commands
IntroM              fcc       /SCSI Direct Command Test/ ; the name of the program
                    fcb       C$CR            ; end of the line
StartM              fcc       /Sending START UNIT... / ; shown before the device is started
StartML             equ       *-StartM        ; its length
Done                fcc       /Done!/         ; shown after each step
                    fcb       C$CR            ; end of the line
StartUnit           fcb       $1B,$00,$00,$00,$01,$00 ; START STOP UNIT with the start bit set
StopM               fcc       /Sending STOP UNIT.../ ; shown before the device is stopped
StopML              equ       *-StopM         ; its length
StopUnit            fcb       $1B,$00,$00,$00,$00,$00 ; START STOP UNIT with the start bit clear
ReadM               fcc       /Testing READ... / ; shown before the read
ReadML              equ       *-ReadM         ; its length

name                fcs       /scsitest/      ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* name of the device. Set up the READ command for one block and copy
* the name to the buffer with an at sign after it, which opens the
* whole device
start               leay      txbuff,u        ; point at the buffer
                    lda       #$08            ; the command is READ
                    sta       <code           ; save it
                    clr       <lsn            ; start
                    clr       <lsn+1          ; at
                    clr       <lsn+2          ; block zero
                    lda       #1              ; read one block
                    sta       <left           ; save that
                    clr       <left+1         ; the control byte is zero
l@                  lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ok@             ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       ok@             ; branch if so
                    sta       ,y+             ; put it in the buffer
                    bra       l@              ; get the next one
ok@                 ldd       #'@*256+C$CR    ; get the at sign and the end of the line
                    std       ,y              ; put them after the name
                    leax      txbuff,u        ; point at the name

                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the device
                    lbcs      exit            ; branch if that failed
                    sta       path,u          ; save its path

                    leax      IntroM,pcr      ; point at the name of the program
                    lda       #1              ; write to standard output
                    ldy       #100            ; write no more than this
                    os9       I$WritLn        ; write it

* start the device, read a block, stop the device and start it again
                    bsr       DoStartUnit     ; start it
                    bcs       exit            ; branch if that failed

                    bsr       DoReadSector    ; read a block
                    bcs       exit            ; branch if that failed

                    bsr       DoStopUnit      ; stop it
                    bcs       exit            ; branch if that failed

                    bsr       DoStartUnit     ; start it again
                    bcs       exit            ; branch if that failed

exitok              clrb                      ; there was no error
exit                os9       F$Exit          ; leave the program

* start the device. On return carry is set and B has the error code if
* that failed
DoStartUnit         leax      StartM,pcr      ; point at the message
                    ldy       #StartML        ; get its length
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it

                    leay      StartUnit,pcr   ; point at the command
                    lda       path,u          ; get the path of the device
                    ldb       #SS.DCmd        ; send it a command
                    os9       I$SetStt        ; do that
                    bcs       exit@           ; branch if that failed
                    leax      Done,pcr        ; point at the word done
                    ldy       #100            ; write no more than this
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it
exit@               rts                       ; return to the caller

* read the next block. As the number goes up first, this is block 1
* the first time. On return carry is set and B has the error code if
* that failed
DoReadSector        leax      ReadM,pcr       ; point at the message
                    lda       #1              ; write to standard output
                    ldy       #READML         ; get its length
                    os9       I$Write         ; write it

                    ldd       <lsn+1          ; get the low word of the block number
                    addd      #1              ; go to the next block
                    std       <lsn+1          ; save it
                    bcc       w               ; branch if there was no carry
                    inc       <lsn            ; add it to the high byte
w                   lda       <lsn            ; this value is not used

                    leay      code,u          ; point at the command
                    leax      txbuff,u        ; put the data here
                    lda       <path           ; get the path of the device
                    ldb       #SS.DCmd        ; send it a command
                    os9       I$SetStt        ; do that
                    bcs       exit@           ; branch if that failed
                    leax      Done,pcr        ; point at the word done
                    ldy       #100            ; write no more than this
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it
exit@               rts                       ; return to the caller

* stop the device. On return carry is set and B has the error code if
* that failed
DoStopUnit          leax      StopM,pcr       ; point at the message
                    ldy       #StopML         ; get its length
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it

                    leay      StopUnit,pcr    ; point at the command
                    lda       path,u          ; get the path of the device
                    ldb       #SS.DCmd        ; send it a command
                    os9       I$SetStt        ; do that
                    bcs       exit@           ; branch if that failed
                    leax      Done,pcr        ; point at the word done
                    ldy       #100            ; write no more than this
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it
exit@               rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
