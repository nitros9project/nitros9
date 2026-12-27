********************************************************************
* Verify - Verify a module's CRC
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   6      2003/01/18  Boisy G. Pitre
* Option modified to require dash in front.

                    nam       Verify
                    ttl       Verify a module's CRC

* Disassembled 98/09/15 00:03:43 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       6

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. The buffer uses all the memory above its start up to
* the end, and the stack goes down from there
crc1                rmb       1               ; the first byte of the CRC
crc2                rmb       1               ; the second byte
crc3                rmb       1               ; the third byte
readcnt             rmb       2               ; the bytes of the module that are still to come
dovfy               rmb       1               ; not zero to write the modules with a new parity and CRC
bufptr              rmb       2               ; the start of the buffer
bufsiz              rmb       2               ; its size
bytesrd             rmb       57              ; the bytes in the buffer, in the first two bytes of this
stack               rmb       195             ; room for the stack
buffer              rmb       1000            ; the buffer
size                equ       .               ; the size of the data area

name                fcs       /Verify/        ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters and Y at their
* end. The modules come from standard input. With the option -u they
* go to standard output with a new parity and CRC, and without it a
* message tells if they are correct
start               leas      >buffer,u       ; put the stack below the buffer
                    sts       <bufptr         ; save the start of the buffer
                    tfr       y,d             ; get the end of the memory
                    subd      <bufptr         ; take the start of the buffer away
                    std       <bufsiz         ; save the size of the buffer
                    clr       <dovfy          ; only check the modules
SkipSpaces          ldd       ,x+             ; get two characters
                    cmpa      #C$SPAC         ; is the first one a space
                    beq       SkipSpaces      ; branch if so to skip it
                    andb      #$5F            ; make the second one upper case
                    cmpd      #'-*256+'U      ; is it the option
                    bne       NextModule      ; branch if not
                    inc       <dovfy          ; write the modules

* do the next module of the file
NextModule          ldd       #M$IDSize       ; get the size of the first part of a header
                    std       <readcnt        ; read that much
                    lbsr      DoRead          ; read it
                    bcs       ReadErr         ; branch if that failed
                    cmpy      #M$IDSize       ; did all of it come
                    bne       BadMod          ; branch if not
                    ldd       ,x              ; get the first two bytes
                    cmpd      #M$ID12         ; do they start a module
                    bne       BadMod          ; branch if not
                    bsr       DoCRCChk        ; do this module
                    bra       NextModule      ; do the next one

ReadErr             cmpb      #E$EOF          ; is it the end of the file
                    bne       Exit            ; branch if not
                    clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

BadMod              ldb       #E$BMID         ; this is not a module
                    bra       Exit            ; leave with that

* do the module whose header is in the buffer at X. First come the
* bytes before the parity, which is the complement of all of them
* together
DoCRCChk            clrb                      ; start with zero
                    lda       #M$Parity       ; get the number of these bytes
ParityLoop          eorb      ,x+             ; add the next one
                    deca                      ; count down
                    bne       ParityLoop      ; branch if there are more
                    lda       <dovfy          ; are the modules to be written
                    bne       UpdtHdrP        ; branch if so
                    eorb      ,x              ; add the parity
                    incb                      ; is that $FF now
                    beq       ParityGood      ; branch if so
                    leax      >HdrBad,pcr     ; point at the message for a bad parity
                    bra       WriteParity     ; write it

ParityGood          leax      >HdrGood,pcr    ; point at the message for a good one
WriteParity         lbsr      WriteLn         ; write the message
                    bra       CheckBody       ; go on with the CRC

UpdtHdrP            comb                      ; make the new parity
                    stb       ,x              ; put it in the header

* then comes the CRC of all but the last three bytes
CheckBody           ldx       <bufptr         ; point at the header
                    ldy       M$Size,x        ; get the size of the module
                    leay      -$03,y          ; leave out its CRC
                    sty       <readcnt        ; save the bytes to do
                    ldd       #$FFFF          ; start with
                    std       <crc1           ; all bits
                    stb       <crc3           ; of the CRC set
                    bsr       AddCRC          ; do the module without its CRC
                    lda       <dovfy          ; are the modules to be written
                    bne       UpdtCRC         ; branch if so
                    ldd       #3              ; add the CRC of the module too
                    std       <readcnt        ; it has three bytes
                    bsr       AddCRC          ; do that
                    lda       <crc1           ; a correct module
                    cmpa      #CRCCon1        ; gives this constant
                    bne       CRCIsBad        ; branch if it does not
                    ldd       <crc2           ; get the other two bytes
                    cmpd      #CRCCon23       ; are they right too
                    beq       CRCIsGood       ; branch if so
CRCIsBad            leax      >CRCBad,pcr     ; point at the message for a bad CRC
                    bra       WriteCRC        ; write it

CRCIsGood           leax      >CRCGood,pcr    ; point at the message for a good one
WriteCRC            bsr       WriteLn         ; write the message
                    bra       CheckRet        ; return

* write the new CRC and skip the old one
UpdtCRC             com       <crc1           ; the CRC of a module
                    com       <crc2           ; is the complement
                    com       <crc3           ; of this
                    lda       #1              ; write to standard output
                    leax      ,u              ; point at the CRC
                    ldy       #3              ; it has three bytes
                    os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    clra                      ; read from standard input
                    os9       I$Read          ; read the old CRC over it
                    bcs       Exit            ; branch if that failed
CheckRet            rts                       ; return to the caller

* add readcnt bytes of the module to the CRC, and write them if the
* modules are to be written. AddCRC starts with what is in the buffer
* at X already. On return bytesrd is zero
ReadBody            bsr       DoRead          ; read the next part
                    lbcs      Exit            ; branch if that failed
AddCRC              ldy       <bytesrd        ; get the bytes in the buffer
                    beq       ReadBody        ; branch if there are none
                    os9       F$CRC           ; add them to the CRC at the start of the data area
                    lda       <dovfy          ; are the modules to be written
                    beq       CountBytes      ; branch if not
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write them
                    lbcs      Exit            ; branch if that failed
CountBytes          ldd       <readcnt        ; get the bytes to do
                    subd      <bytesrd        ; take these away
                    std       <readcnt        ; save the rest
                    bne       ReadBody        ; branch if there are more
                    std       <bytesrd        ; the buffer is empty now
                    rts                       ; return to the caller

* read up to readcnt bytes, but no more than the buffer holds. On
* return X points at them and Y and bytesrd are how many came, or
* carry is set and B has the error code
DoRead              clra                      ; read from standard input
                    ldx       <bufptr         ; point at the buffer
                    ldy       <bufsiz         ; get its size
                    cmpy      <readcnt        ; is there more to read than that
                    bls       ExecRead        ; branch if so
                    ldy       <readcnt        ; read only what is needed
ExecRead            os9       I$Read          ; read it
                    sty       <bytesrd        ; save how many came
                    rts                       ; return to the caller

* write the message at X to standard error
WriteLn             lda       #2              ; write to standard error
                    ldy       #80             ; write no more than this
                    os9       I$WritLn        ; write the message
                    rts                       ; return to the caller

* the messages
HdrGood             fcc       "Header parity is correct." ; shown for a good header
                    fcb       C$CR            ; end of the line

HdrBad              fcc       "Header parity is INCORRECT !" ; shown for a bad header
                    fcb       C$CR            ; end of the line

CRCGood             fcc       "CRC is correct." ; shown for a good module
                    fcb       C$CR            ; end of the line

CRCBad              fcc       "CRC is INCORRECT !" ; shown for a bad module
                    fcb       C$CR            ; end of the line

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
