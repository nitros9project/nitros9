********************************************************************
* scsiquery - Get info on SCSI device through SS.DCmd call
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2008/01/21  Boisy G. Pitre
* Created while on the FPSO Kikeh in the South China Sea.

                    nam       scsiquery
                    ttl       Get info on SCSI device through the SS.DCmd call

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

* the data area. The first three are not used
code                rmb       1               ; the command code
lsn                 rmb       3               ; the number of the block
left                rmb       2               ; the number of blocks
path                rmb       1               ; the path of the device
numbuf              rmb       16              ; a number as text
txbuff              rmb       2048            ; the path name and then the answer to a command with room for a sector of a CD-ROM
                    rmb       200             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

* the messages
StartM              fcc       /SCSI Inquiry Utility/ ; the name of the program
cr                  fcb       C$CR            ; end of the line
VID                 fcc       /Vendor ID  : / ; the label for the maker
VIDL                equ       *-VID           ; its length
PID                 fcc       /Product ID : / ; the label for the product
PIDL                equ       *-PID           ; its length
RLV                 fcc       /Revision   : / ; the label for the revision
RLVL                equ       *-RLV           ; its length
LBA                 fcc       /Blocks     : / ; the label for the number of blocks
LBAL                equ       *-LBA           ; its length
BSZ                 fcc       /Block Size : / ; the label for the size of a block
BSZL                equ       *-BSZ           ; its length

* the SCSI commands. The driver always copies 14 bytes, so it takes
* some bytes after them too
InquiryUnit         fcb       $12,$00,$00,$00,96,$00 ; INQUIRY for up to 96 bytes
ReadCapacity        fcb       $25,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; READ CAPACITY

name                fcs       /scsiquery/     ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* name of the device. Fill the first 96 bytes of the buffer with
* spaces, as that is the most that INQUIRY returns
start               leay      txbuff,u        ; point at the buffer
                    ldd       #C$SPAC*256+96  ; fill 96 bytes with spaces
l@                  sta       ,y+             ; fill a byte
                    decb                      ; count down
                    bne       l@              ; branch if there are more
                    leay      txbuff,u        ; point at the buffer again

* copy the name to the buffer and put an at sign after it, which opens
* the whole device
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

                    leax      StartM,pcr      ; point at the name of the program
                    lda       #1              ; write to standard output
                    ldy       #100            ; write no more than this
                    os9       I$WritLn        ; write it

* ask the device what it is
                    leax      txbuff,u        ; put the answer here
                    leay      InquiryUnit,pcr ; point at the INQUIRY command
                    lda       path,u          ; get the path of the device
                    ldb       #SS.DCmd        ; send it a command
                    os9       I$SetStt        ; do that
                    lbcs      exit            ; branch if that failed

* show the maker, which is in bytes 8 to 15
                    leax      VID,pcr         ; point at the label
                    ldy       #VIDL           ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it

                    leax      txbuff+8,u      ; point at the maker
                    ldy       #15-8+1         ; it has 8 characters
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it
                    leax      cr,pcr          ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; end the line

* show the product, which is in bytes 16 to 31
                    leax      PID,pcr         ; point at the label
                    ldy       #PIDL           ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it

                    leax      txbuff+16,u     ; point at the product
                    ldy       #31-16+1        ; it has 16 characters
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it
                    leax      cr,pcr          ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; end the line

* show the revision, which is in bytes 32 to 35
                    leax      RLV,pcr         ; point at the label
                    ldy       #RLVL           ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it

                    leax      txbuff+32,u     ; point at the revision
                    ldy       #35-32+1        ; it has 4 characters
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it
                    leax      cr,pcr          ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; end the line

* ask the device for its size. The answer has two numbers of four
* bytes, the last block and the size of a block
                    leax      txbuff,u        ; put the answer here
                    leay      ReadCapacity,pcr ; point at the READ CAPACITY command
                    lda       path,u          ; get the path of the device
                    ldb       #SS.DCmd        ; send it a command
                    os9       I$SetStt        ; do that
                    bcs       exit            ; branch if that failed

* show the number of the last block
                    leax      LBA,pcr         ; point at the label
                    ldy       #LBAL           ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it

                    leax      txbuff,u        ; point at the number
                    leay      numbuf,u        ; put the text here
                    bsr       itoa            ; make text of it
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it

                    leax      cr,pcr          ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; end the line

* show the size of a block
                    leax      BSZ,pcr         ; point at the label
                    ldy       #BSZL           ; get its length
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it

                    leax      txbuff+4,u      ; point at the number
                    leay      numbuf,u        ; put the text here
                    bsr       itoa            ; make text of it
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write it

                    leax      cr,pcr          ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; end the line

exitok              clrb                      ; there was no error
exit                os9       F$Exit          ; leave the program

* make text of the number of 32 bits at X, with a comma between each
* three digits. Y points at a buffer for 13 characters. On return X
* points at the first character that is not a leading zero or comma,
* and Y is the length from there. The number at X is destroyed
itoa                pshs      u,y             ; save the registers
                    tfr       y,u             ; point at the buffer
                    ldb       #10             ; there are ten digits
                    pshs      b               ; save the count
                    leay      Base,pcr        ; point at the powers of ten
s@                  lda       #'0             ; start with zero
                    sta       ,u              ; put it in the buffer
s1@                 bsr       Sub32           ; take the power of ten away
                    inc       ,u              ; count it and keep carry
                    bcc       s1@             ; branch if there may be another
                    bsr       Add32           ; give the last one back
                    dec       ,u+             ; and do not count it
                    dec       ,s              ; count down the digits
                    beq       done@           ; branch if that was the last one
                    lda       ,s              ; get the digits that are left
                    cmpa      #9              ; is this after the billions
                    beq       comma@          ; branch if so
                    cmpa      #6              ; is this after the millions
                    beq       comma@          ; branch if so
                    cmpa      #3              ; is this after the thousands
                    bne       s2@             ; branch if not
comma@              ldb       #',             ; get a comma
                    stb       ,u+             ; put it in the buffer
s2@                 leay      4,y             ; point at the next power
                    bra       s@              ; do the next digit
done@               leas      1,s             ; drop the count

* skip the zeros and commas in front
                    ldb       #14             ; one more than the length of the text
                    ldx       ,s++            ; point at the buffer
a@                  decb                      ; count down
                    beq       ex@             ; branch if the number is zero
                    lda       ,x+             ; get a character
                    cmpa      #'0             ; is it a zero
                    beq       a@              ; branch if so to skip it
                    cmpa      #',             ; is it a comma
                    beq       a@              ; branch if so to skip it
                    clra                      ; make a word of the count
                    tfr       d,y             ; return it as the length
v@                  leax      -1,x            ; point back at the first character to show
                    puls      u,pc            ; restore the register and return
ex@                 ldy       #1              ; show one zero
                    bra       v@              ; point back at it

* take the 32 bits at Y away from those at X. On return carry is set
* if the result is below zero
Sub32               ldd       2,x             ; get the low word
                    subd      2,y             ; take the other one away
                    std       2,x             ; save it
                    ldd       ,x              ; get the high word
                    sbcb      1,y             ; take the other one away
                    sbca      ,y              ; with the borrow
                    std       ,x              ; save it and keep carry
                    rts                       ; return to the caller

* add the 32 bits at Y to those at X
Add32               ldd       2,x             ; get the low word
                    addd      2,y             ; add the other one
                    std       2,x             ; save it
                    ldd       ,x              ; get the high word
                    adcb      1,y             ; add the other one
                    adca      ,y              ; with the carry
                    std       ,x              ; save it
                    rts                       ; return to the caller

* the powers of ten
Base                fcb       $3B,$9A,$CA,$00 ; 1,000,000,000
                    fcb       $05,$F5,$E1,$00 ; 100,000,000
                    fcb       $00,$98,$96,$80 ; 10,000,000
                    fcb       $00,$0f,$42,$40 ; 1,000,000
                    fcb       $00,$01,$86,$a0 ; 100,000
                    fcb       $00,$00,$27,$10 ; 10,000
                    fcb       $00,$00,$03,$e8 ; 1,000
                    fcb       $00,$00,$00,$64 ; 100
                    fcb       $00,$00,$00,$0a ; 10
                    fcb       $00,$00,$00,$01 ; 1

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
