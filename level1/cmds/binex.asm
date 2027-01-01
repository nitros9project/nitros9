********************************************************************
* Binex - Motorola S-Record utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  67      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*  68      2003/01/14  Boisy G. Pitre
* Restarted edition; removed Motorola copyright.

;;; binex
;;;
;;; Syntax: binex <filename1> <filename2>
;;; Function: Converts a binary file into an S-Record file.
;;; Parameters:
;;;     filename1   The name of the file to convert.
;;;     filename2   The name of the file in which to store the converted code.
;;;
;;; Notes:
;;;
;;; binex converts the specified OS-9 binary file filename1 to an S-Record file
;;; and gives the new file the name filename2. If filename1 is a non-binary
;;; load module file, a warning message asks you if binex should proceed
;;; anyway. Press Y to continue with the conversion, or any other key to
;;; terminate.
;;;
;;; The program asks you for a program name and a starting load address. It
;;; stores this information in a header record. Although OS-9 is
;;; position-independent and does not require absolute addressing, S-Record
;;; files do.
;;;
;;; Examples:
;;;
;;; To convert scanner into an S-Record file scanner.s1, type:
;;;
;;;     binex /d0/cmds/scanner scanner.s1 [ENTER]
;;;
;;; The command responds with:
;;;
;;;     Enter starting address for file:
;;;     $100 [ENTER]
;;;     Enter name for header record:
;;;     scanner [ENTER]
;;;
;;;
;;; To download scanner.s1 to a device using the serial port /T1, type:
;;;
;;;     list scanner.s1 >/t1 [ENTER]
;;;
;;; An S-Record is a type of text file that contains records representing
;;; binary data in hexadecimal character form. Most commercial PROM
;;; programmers, emulators, logic analyzers, and similar RS-232 devices can
;;; directly accept this Motorola standard format. You can also use S-Record
;;; files to transmit data over data links that can only handle character-type
;;; data or to convert OS-9 assembler or compiler-generated programs to load on
;;; non-OS-9 systems. For example, to convert the binary file zap to an
;;; S-Record file
;;; zap.sr, type:
;;;
;;;     binex /d0/cmds/zap /d1/sr/zap.sr

                    nam       Binex
                    ttl       Motorola S-Record utility

* Disassembled 98/09/15 00:08:52 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

inpath              rmb       1               ; the path to the binary file
outpath             rmb       1               ; the path to the S-Record file
parmptr             rmb       2               ; the rest of the parameters
startaddr           rmb       1               ; the high byte of the starting address
startlow            rmb       1               ; the low byte of it and a scratch byte while reading digits
gotfirst            rmb       1               ; nonzero once the first block of the file has been read
datalen             rmb       2               ; the number of data bytes in this record
reccount            rmb       1               ; the record starts here with its byte count
recaddr             rmb       2               ; the load address of the record
recdata             rmb       1               ; the data starts here and first holds the name for the header
recrest             rmb       31              ; the rest of the data
recsum              rmb       1               ; the checksum when the record is full
rectext             rmb       1               ; the record as text starts here with an S
rectype             rmb       1               ; the type digit
counttext           rmb       2               ; the byte count in hexadecimal
addrtext            rmb       2               ; the address in hexadecimal and first the starting address as typed
addrlowtext         rmb       2               ; its last two digits
datatext            rmb       656             ; the data and checksum in hexadecimal and then room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Binex/         ; module name
                    fcb       edition         ; edition number

*         fcc   "Copyright 1982 Motorola, Inc."
*         fcb   $01

start               stx       <parmptr        ; save the start of the parameters
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the binary file
                    bcc       openok          ; branch if that worked
Exit                os9       F$Exit          ; exit with the status in B
openok              sta       <inpath         ; save the path
                    stx       <parmptr        ; save the place of the second name
                    lda       #WRITE.         ; open it to write
                    ldb       #SHARE.+PEXEC.+PWRIT.+PREAD.+EXEC.+UPDAT. ; anyone may read write and run it but only one at a time
                    os9       I$Create        ; create the S-Record file
                    bcs       Exit            ; exit if that failed
                    sta       <outpath        ; save the path
                    stx       <parmptr        ; save the rest of the parameters though nothing uses them
                    ldd       #$0000          ; get two zeros
                    sta       <gotfirst       ; no block has been read yet
                    std       <recaddr        ; a header record has address zero
                    std       <counttext      ; clear the byte count text
                    ldx       #'S*256+'0      ; every record starts with S and the header is type 0
                    stx       <rectext        ; set the start of the record text
                    ldx       #'0*256+'0      ; two zero digits
                    stx       <addrtext       ; fill in the starting address with zeros
                    stx       <addrlowtext    ; all four digits
* ask for the starting address
AskAddress          leax      >AskStart,pcr   ; point at the question
                    lda       #$01            ; standard output
                    ldy       #AskStrtL       ; all of it
                    os9       I$Write         ; ask for the starting address
                    leax      <addrtext,u     ; the answer goes where the address text will be
                    lda       #$00            ; standard input
                    ldy       #$0005          ; four digits and a carriage return
                    os9       I$ReadLn        ; read the answer
                    leay      -$01,y          ; leave out the carriage return
                    cmpy      #$0000          ; was nothing typed
                    beq       AskAddress      ; ask again if so
                    cmpy      #$0004          ; were there four digits
                    bhi       AskAddress      ; ask again if there were more
                    beq       SaveStart       ; branch if so as nothing needs moving
* fewer than four digits were typed, so move them to the right and put
* zeros in front
                    tfr       y,d             ; get the number of digits
                    pshs      b               ; save it
                    decb                      ; make it the offset of the last digit
                    leax      <addrtext,u     ; point at the digits
                    leay      $04,x           ; point just past the place for four
ShiftDigitsLoop     lda       b,x             ; get the next digit starting from the last
                    sta       ,-y             ; move it to the right
                    decb                      ; one digit less
                    bpl       ShiftDigitsLoop ; loop back until they are all moved
                    ldb       #$04            ; there must be four digits
                    subb      ,s+             ; work out how many are missing
                    lda       #'0             ; fill them in with zeros
leading0            sta       ,-y             ; put a zero in front
                    decb                      ; one less to go
                    bgt       leading0        ; loop back until there are four
SaveStart           lbsr      ParseHexWord    ; convert the address to binary
                    leax      >AskName,pcr    ; point at the question
                    lda       #$01            ; standard output
                    ldy       #AskNameL       ; all of it
                    os9       I$Write         ; ask for the name
                    leax      recdata,u       ; the name is the data of the header record
                    lda       #$00            ; standard input
                    ldy       #$0015          ; up to 20 characters and a carriage return
                    os9       I$ReadLn        ; read the answer
                    leay      -$01,y          ; leave out the carriage return
                    cmpy      #$0000          ; was nothing typed
                    bne       BuildRecord     ; write the header record if there is a name
* read the next block of the file
ReadBlock           lda       <inpath         ; get the path to the binary file
                    leax      recdata,u       ; point at the data of the record
                    ldy       #$0020          ; 32 bytes make a full record
                    os9       I$Read          ; read the next block
                    lbcs      CheckEnd        ; branch if that failed
                    cmpy      #$0000          ; was anything read
                    lbeq      CheckEnd        ; branch if not
                    lda       <gotfirst       ; is this the first block
                    bne       BuildRecord     ; branch if not
                    inc       <gotfirst       ; the next one is not the first
                    lda       #'1             ; data records are type 1
                    sta       <rectype        ; set the type
                    ldx       <startaddr      ; get the starting address
                    stx       <recaddr        ; the first data record starts there
                    ldx       recdata,u       ; get the first two bytes of the file
                    cmpx      #M$ID12         ; are they the start of a module
                    beq       BuildRecord     ; branch if so
                    leax      >Alert,pcr      ; point at the warning
                    pshs      y               ; save the number of bytes read
                    ldy       #AlertL         ; all of it
                    lda       #$01            ; standard output
                    os9       I$Write         ; ask whether to go on
                    leax      <datatext,u     ; the answer can go in the data text
                    ldy       #$0002          ; one character and a carriage return
                    lda       #$00            ; standard input
                    os9       I$ReadLn        ; read the answer
                    puls      y               ; restore the number of bytes read
                    lda       <datatext,u     ; get the answer
                    anda      #$DF            ; in either case
                    cmpa      #'Y             ; is it a Y
                    beq       BuildRecord     ; branch if so
CleanExit           clrb                      ; no error
                    os9       F$Exit          ; exit

* write a record, entry: Y = the number of data bytes, which are at recdata,
* with rectype and recaddr set
BuildRecord         sty       <datalen        ; save the number of data bytes
                    tfr       y,d             ; get it where it can be added to
                    addb      #$03            ; count the two address bytes and the checksum too
                    stb       <reccount       ; set the byte count of the record
                    leax      reccount,u      ; point at the start of the record
                    clra                      ; start the sum from zero
                    ldb       ,x              ; add up everything but the checksum
SumLoop             adda      ,x+             ; add the next byte
                    decb                      ; one byte less
                    bne       SumLoop         ; loop back until they are all added
                    coma                      ; the checksum is the complement of the sum
                    sta       ,x              ; put it after the data
                    leax      reccount,u      ; point at the start of the record
                    leay      <counttext,u    ; point at the text after the type
                    ldb       ,x              ; get the byte count
                    incb                      ; count the byte count itself
HexLoop             bsr       ByteToHex       ; convert the next byte to two digits
                    decb                      ; one byte less
                    bne       HexLoop         ; loop back until they are all converted
                    ldb       #C$CR           ; end the line
                    stb       ,y              ; with a carriage return
                    leax      <rectext,u      ; point at the start of the text
                    ldy       #$0073          ; more than the longest record
                    lda       <outpath        ; get the path to the S-Record file
                    os9       I$WritLn        ; write the record
                    lbcs      Exit            ; exit if that failed
                    ldd       <recaddr        ; get the address of this record
                    addd      <datalen        ; add the number of data bytes
                    std       <recaddr        ; the next one follows on
                    lbra      ReadBlock       ; go back for the next block

* nothing was read. at the end of the file write the last record, then exit
CheckEnd            cmpb      #E$EOF          ; is it the end of the file
                    lbne      Exit            ; exit with the error if not
                    lda       #'9             ; the last record is type 9
                    cmpa      <rectype        ; has that been written already
                    beq       CleanExit       ; branch if so as the file is finished
                    sta       <rectype        ; set the type
                    ldx       <startaddr      ; get the starting address
                    stx       <recaddr        ; the last record gives it as the place to start
                    ldy       #$0000          ; it has no data
                    bra       BuildRecord     ; write it

* convert four hexadecimal digits at X and save them in startaddr
ParseHexWord        bsr       ParseHexByte    ; convert the first two digits
                    sta       <startaddr      ; save the high byte and go on to the last two
* convert two hexadecimal digits at X, exit: A = the byte and X = just past them
ParseHexByte        lda       ,x+             ; get the first digit
                    bsr       ParseHexDigit   ; convert it
                    lsla                      ; move it up to the high four bits
                    lsla                      ; second of the four shifts
                    lsla                      ; third of the four shifts
                    lsla                      ; fourth of the four shifts
                    anda      #$F0            ; clear the low four bits
                    pshs      a               ; save it
                    lda       ,x+             ; get the second digit
                    bsr       ParseHexDigit   ; convert it
                    adda      ,s+             ; put the two together
                    sta       <startlow       ; save the byte
                    adda      <recsum         ; add it to a sum that nothing uses
                    sta       <recsum         ; save the sum though a full record puts its checksum there
                    lda       <startlow       ; get the byte back
                    rts                       ; return

* convert the hexadecimal digit in A, or print a message and exit if it is not one
ParseHexDigit       suba      #'0             ; make a decimal digit
                    bmi       NonHexFound     ; branch if it was below 0
                    cmpa      #$09            ; was it a digit
                    ble       HexDigitDone    ; branch if so
                    suba      #'A-'9-1        ; allow for the characters between 9 and A
                    cmpa      #$0F            ; is it above F
                    bhi       NonHexFound     ; branch if so which includes the lowercase letters
HexDigitDone        rts                       ; return with the digit in A

NonHexFound         leax      >NonHex,pcr     ; point at the message
                    lda       #$02            ; standard error
                    ldy       #$00FF          ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return
                    lbra      CleanExit       ; exit with no error though the address was bad

* add the byte at X to the text at Y as two hexadecimal digits, and step past both
ByteToHex           pshs      b,a             ; save the registers
                    lda       ,x+             ; get the byte
                    tfr       a,b             ; keep a copy for the low digit
                    lsra                      ; move the high digit down
                    lsra                      ; second of the four shifts
                    lsra                      ; third of the four shifts
                    lsra                      ; fourth of the four shifts
                    bsr       DigitToHex      ; convert it
                    sta       ,y+             ; add it to the text
                    tfr       b,a             ; get the low digit
                    bsr       DigitToHex      ; convert it
                    sta       ,y+             ; add it to the text
                    puls      pc,b,a          ; restore the registers and return

* convert the low four bits of A to a hexadecimal digit
DigitToHex          anda      #$0F            ; keep one digit
                    adda      #'0             ; make it an ASCII digit
                    cmpa      #'9             ; is it above 9
                    bls       DigitDone       ; branch if not
                    adda      #'A-'9-1        ; move it up to the letters A to F
DigitDone           rts                       ; return with the character in A

NonHex              fcc       "** NON-HEX CHARACTER ENCOUNTERED" ; the starting address was not hexadecimal
                    fcb       C$BELL,C$CR     ; ring the bell and end the message
AskName             fcc       "Enter name for header record: " ; ask for the name
AskNameL            equ       *-AskName       ; the length of the question
AskStart            fcc       "Enter starting address for file: $" ; ask for the starting address
AskStrtL            equ       *-AskStart      ; the length of the question
Alert               fcb       C$BELL,C$CR,C$LF ; ring the bell and start on a new line
                    fcc       "** Not a binary load module file.  Proceed anyway (Y/N)? " ; ask whether to go on
AlertL              equ       *-Alert         ; the length of the warning

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
