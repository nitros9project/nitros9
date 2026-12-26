********************************************************************
* Exbin - Motorola S-Record utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  67      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   1      2003/01/14  Boisy G. Pitre
* Restarted edition, removed Motorola copyright.

                    nam       Exbin
                    ttl       Motorola S-Record utility

* Disassembled 98/09/15 00:16:49 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
inpath              rmb       1               ; the path to the S-Record file
outpath             rmb       1               ; the path to the binary file
parmptr             rmb       2               ; the rest of the parameters
recaddr             rmb       1               ; the load address of the record
recaddrlow          rmb       1               ; the low byte of it and a scratch byte while reading digits
bufend              rmb       2               ; the end of the line buffer
recsum              rmb       1               ; the sum of the bytes in the record
nextaddr            rmb       2               ; the address that the next record must have
writelen            rmb       1               ; the number of bytes to write with this high byte always zero
datalen             rmb       1               ; the number of data bytes in the record
bytesleft           rmb       1               ; the number of bytes left to convert
rectype             rmb       1               ; the type digit as a number
gotaddr             rmb       1               ; nonzero once the first data record has set the address
nametext            rmb       2               ; the text to print before the name from the header
nametext2           rmb       2               ; the middle of the text
nametext3           rmb       2               ; the end of the text
linebuf             rmb       656             ; the line which is converted in place and then room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Exbin/         ; module name
                    fcb       edition         ; edition number

*         fcc   "Copyright 1982 Motorola, Inc."
*         fcb   $01

start               stx       <parmptr        ; save the start of the parameters
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the S-Record file
                    bcc       OpenOk          ; branch if that worked
Exit                os9       F$Exit          ; exit with the status in B
OpenOk              sta       <inpath         ; save the path
                    stx       <parmptr        ; save the place of the second name
                    lda       #WRITE.         ; open it to write
                    ldb       #SHARE.+PEXEC.+PWRIT.+PREAD.+EXEC.+UPDAT. ; anyone may read write and run it but only one at a time
                    os9       I$Create        ; create the binary file
                    bcs       Exit            ; exit if that failed
                    sta       <outpath        ; save the path
                    stx       <parmptr        ; save the rest of the parameters though nothing uses them
                    ldd       #$0000          ; get two zeros
                    std       <nextaddr       ; clear the next address
                    std       <writelen       ; clear the number of bytes to write
                    sta       <gotaddr        ; there is no address yet
                    ldx       #'N*256+'a      ; put Name= and a space in front of the line buffer
                    stx       <nametext       ; so that a header record can be printed with it
                    ldx       #'m*256+'e      ; the middle of the text
                    stx       <nametext2      ; save it
                    ldx       #'=*256+C$SPAC  ; the end of the text
                    stx       <nametext3      ; save it
* read the next line and look for the S that starts a record
ReadRecord          lda       <inpath         ; get the path to the S-Record file
                    leax      <linebuf,u      ; point at the line buffer
                    ldy       #$0100          ; all of it
                    os9       I$ReadLn        ; read the next line
                    lbcs      CheckEnd        ; branch if there is none
                    leax      <linebuf,u      ; point at the line
                    tfr       x,y             ; the bytes go back into the same buffer
                    tfr       x,d             ; get the address where it can be added to
                    addd      #$0100          ; add the size of the buffer
                    std       <bufend         ; save the end of the buffer
FindSLoop           lda       ,x+             ; get the next character
                    cmpa      #'S             ; does a record start here
                    beq       GotS            ; branch if so
                    cmpx      <bufend         ; is this the end of the buffer
                    bne       FindSLoop       ; loop back if not though the line may have ended before
                    bra       ReadRecord      ; there is no record so go on to the next line

GotS                lda       ,x+             ; get the type digit
                    suba      #'0             ; make it a number
                    sta       <rectype        ; save the type
                    beq       ParseRecord     ; branch if it is a header record
                    cmpa      #$09            ; is it the last record
                    bne       CheckType1      ; branch if not
                    bra       ReadRecord      ; it holds no data so go on to the next line

CheckType1          deca                      ; is it a data record
                    bne       ReadRecord      ; skip any other type without a message
* convert a header or data record to bytes at the start of linebuf
ParseRecord         bsr       ParseHexByte    ; get the byte count
                    sta       <recsum         ; the sum starts with it
                    suba      #$03            ; leave out the two address bytes and the checksum
                    sta       <datalen        ; save the number of data bytes
                    sta       <bytesleft      ; count them down from here
                    bsr       ParseHexWord    ; get the address
                    tst       <rectype        ; is it a header record
                    beq       DecodeLoop      ; branch if so as its address does not matter
                    pshs      x               ; save the place in the line
                    ldx       <nextaddr       ; get the address that should come next
                    lda       <gotaddr        ; has there been a data record before
                    beq       FirstAddress    ; branch if not
                    cmpx      <recaddr        ; does this record follow on from the last one
                    beq       SetNextAddress  ; branch if so
                    leax      >NonCtg,pcr     ; point at the message
                    bra       PrintError      ; print it and exit

FirstAddress        ldx       <recaddr        ; the first record may start anywhere
                    lda       #$01            ; the address is known from now on
                    sta       <gotaddr        ; set the flag
SetNextAddress      ldb       <datalen        ; get the number of data bytes
                    abx                       ; add it to the address
                    stx       <nextaddr       ; the next record must start there
                    puls      x               ; restore the place in the line
DecodeLoop          bsr       ParseHexByte    ; convert the next byte
                    sta       ,y+             ; save it over the text already used
                    dec       <bytesleft      ; one byte less
                    bpl       DecodeLoop      ; loop back until the checksum has been converted too
                    lda       <recsum         ; get the sum with the checksum added
                    inca                      ; it should be 255
                    beq       RecordOk        ; branch if it is
                    leax      >CSumErr,pcr    ; point at the message
* print the message at X and exit
PrintError          lda       #$02            ; standard error
                    ldy       #$00FF          ; more than the length of any message
                    os9       I$WritLn        ; print it as far as the carriage return
CleanExit           clrb                      ; no error
                    lbra      Exit            ; exit

RecordOk            lda       <rectype        ; is it a header record
                    bne       WriteData       ; branch if not
                    lda       #C$CR           ; end the name with a carriage return
                    sta       ,-y             ; put it over the checksum
                    lda       #$01            ; standard output
                    ldy       #$00FF          ; more than the longest name
                    leax      <nametext,u     ; point at the text in front of the name
                    os9       I$WritLn        ; print the name
                    lbra      ReadRecord      ; go on to the next line

WriteData           lda       <outpath        ; get the path to the binary file
                    ldy       <writelen       ; get the number of data bytes
                    leax      <linebuf,u      ; point at them
                    os9       I$Write         ; write them
                    lbcc      ReadRecord      ; go on to the next line if that worked
                    lbra      Exit            ; exit with the error

* a read failed, which may only be the end of the file
CheckEnd            cmpb      #E$EOF          ; is it the end of the file
                    beq       CleanExit       ; exit with no error if so
                    lbra      Exit            ; exit with the error

* convert four hexadecimal digits at X and save them in recaddr
ParseHexWord        bsr       ParseHexByte    ; convert the first two digits
                    sta       <recaddr        ; save the high byte and go on to the last two
* convert two hexadecimal digits at X and add the byte to recsum
* exit: A = the byte and X = just past them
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
                    sta       <recaddrlow     ; save the byte
                    adda      <recsum         ; add it to the sum
                    sta       <recsum         ; save the sum
                    lda       <recaddrlow     ; get the byte back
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
                    bra       PrintError      ; print it and exit

NonHex              fcc       "** Non-hex character encountered" ; a character was not a hexadecimal digit
                    fcb       C$BELL,C$CR     ; ring the bell and end the message
CSumErr             fcc       "** Checksum error detected" ; the bytes do not add up
                    fcb       C$BELL,C$CR     ; ring the bell and end the message
NonCtg              fcc       "** Non-contiguous address space detected" ; a record does not follow on from the last one
                    fcb       C$BELL,C$CR     ; ring the bell and end the message

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
