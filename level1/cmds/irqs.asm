********************************************************************
* irqs - Show interrupt polling table
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??  Kevin Darling
* Created.
*
*   2      ????/??/??  Gene Heskett
* Modified.
*
*   3      2003/01/07  Boisy G. Pitre
* Streamlined and fixed problems.

                    nam       irqs
                    ttl       Show interrupt polling table

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

rev                 set       $00
edition             set       3

MaxDEnts            set       32              ; the most device table entries to look at
MaxPEnts            set       32              ; the most polling table entries to look at

                    mod       eom,name,prgrm+objct,reent+rev,start,endmem ; module header

                    org       0               ; the data area

* the data area
usaver              rmb       2               ; the start of the data area
narrow              rmb       1               ; not zero when the screen is too narrow for the full headings
polcount            rmb       1               ; the number of polling table entries to look at
devcount            rmb       1               ; the number of device table entries to look at
datptr              rmb       2               ; the address of the system DAT image in syspdesc
notuse              rmb       2               ; not used
outptr              rmb       2               ; the next free position in the output line
counter             rmb       1               ; counts polling entries and also the width of a driver name
devptr              rmb       2               ; not used
tblptr              rmb       2               ; not used
dpvars              rmb       9               ; not used
rptbuf              rmb       80              ; the output line

* these two must stay together as Level 2 fills them with one copy
ddevtbl             rmb       2               ; the address of the device table
dpoltbl             rmb       2               ; the address of the polling table
                    ifgt      Level-1         ; Level 2 has to copy the system tables into its own memory
poltable            rmb       32*POLSIZ       ; the copy of the polling table
devtable            rmb       32*DEVSIZ       ; the copy of the device table
modulep             rmb       256             ; the start of the driver module being shown
syspdesc            rmb       P$Size          ; the copy of the system process descriptor
                    endc
sstack              rmb       200             ; room for the stack
endmem              equ       .               ; the size of the data area

* the module name and edition
name                fcs       "irqs"          ; the module name
                    fcb       edition         ; the edition number

* the headings. The narrow set is for screens that cannot hold the
* third line of the wide set
PollHdr             fcc       "Polling Table at: " ; comes before the address of the polling table
PollHdrL            equ       *-PollHdr       ; the length of that text
Device              fcc       " Device Table at: " ; comes before the address of the device table
DeviceL             equ       *-Device        ; the length of that text
NTopline            fcc       " Device    Drvr   IRQ   Flip" ; the first line of the narrow heading
                    fcb       C$CR            ; end the line
NToplineL           equ       *-NTopline      ; the length of that line
NLine2              fcc       "Port Mem   Name   Vect  Mask Pr" ; the second line of the narrow heading
                    fcb       C$CR            ; end the line
NLine2L             equ       *-NLine2        ; the length of that line
NLine3              fcc       "---- ----  -----------  ---- --" ; the third line of the narrow heading
                    fcb       C$CR            ; end the line
NLine3L             equ       *-NLine3        ; the length of that line
Topline             fcc       " Device    Driver  IRQ   Flip     " ; the first line of the wide heading
                    fcb       C$CR            ; end the line
ToplineL            equ       *-Topline       ; the length of that line
Line2               fcc       "Port Mem   Name  Vector  &Mask Pty" ; the second line of the wide heading
                    fcb       C$CR            ; end the line
Line2L              equ       *-Line2         ; the length of that line
Line3               fcc       "---- ----  ------------  ----- ---" ; the third line of the wide heading
crtn                fcb       C$CR            ; end the line and also used alone as an empty line
Line3L              equ       *-Line3         ; the length of that line
Init                fcs       /Init/          ; the name of the system configuration module

* the program entry. The Init module gives the sizes of the polling
* and device tables. Use those sizes, but never more than this program
* has room to copy
start               stu       <usaver         ; keep the start of the data area for after calls that change U
                    lda       #MaxDEnts       ; start with the most device entries there is room for
                    sta       <devcount       ; save that as the device count
                    lda       #MaxPEnts       ; start with the most polling entries there is room for
                    sta       <polcount       ; save that as the polling count
                    clra                      ; any module type will do
                    leax      Init,pcr        ; point at the module name
                    os9       F$Link          ; find the Init module
                    bcs       errexit         ; exit with the error if there is none
                    ldd       PollCnt,u       ; get the polling count in A and the device count in B
                    os9       F$UnLink        ; the module is no longer needed
                    ldu       <usaver         ; point at the data area again
                    cmpa      <polcount       ; is the polling table as large as the limit
                    bge       chkdev          ; branch if so to keep the limit
                    sta       <polcount       ; use the real size
chkdev              cmpb      <devcount       ; is the device table as large as the limit
                    bge       ChkWidth        ; branch if so to keep the limit
                    stb       <devcount       ; use the real size

* choose the narrow headings if the screen is not wide enough for the
* wide ones. A device that cannot tell its size gets the wide ones
ChkWidth            clr       <narrow         ; assume a wide screen
                    lda       #1              ; ask about standard output
                    ldb       #SS.ScSiz       ; the screen size call
                    os9       I$GetStt        ; get the number of columns in X
                    bcs       WriteHdr        ; branch if the device does not know
                    cmpx      #Line3L+1       ; is there room for the widest line
                    bge       WriteHdr        ; branch if so
                    sta       <narrow         ; A is 1 so this selects the narrow headings

* write an empty line and the first heading. A still holds the path
* number
WriteHdr            leax      >crtn,pcr       ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; write an empty line
                    bcs       errexit         ; exit with the error if that failed
                    leax      >PollHdr,pcr    ; point at the first heading
                    ldy       #PollHdrL       ; the length of the heading
                    os9       I$Write         ; write the heading
                    bcs       errexit         ; exit with the error if that failed
                    ifgt      Level-1         ; Level 2 needs the memory map of the system
                    lda       #1              ; the system is process 1
                    leax      syspdesc,u      ; point at the buffer
                    os9       F$GPrDsc        ; copy the system process descriptor
                    bcs       errexit         ; exit with the error if that failed
                    leax      P$DatImg,x      ; point at the memory map in the copy
                    stx       <datptr         ; save it for the copies from system memory
                    endc
                    bra       ShowAddrs       ; go on with the table addresses

okexit              clrb                      ; no error
errexit             os9       F$Exit          ; end the program

* get the addresses of the two tables from the system globals and show
* them, each after its heading
ShowAddrs           leay      rptbuf,u        ; point at the output line
                    sty       <outptr         ; start with an empty line
                    ifgt      Level-1         ; Level 2 copies the globals from system memory
                    leau      ddevtbl,u       ; point at the place for the two addresses
                    ldd       <datptr         ; the memory map of the system
                    ldx       #D.DevTbl       ; the first of the two addresses
                    ldy       #4              ; copy D.DevTbl and D.PolTbl as they are together
                    os9       F$CpyMem        ; copy the two addresses
                    bcs       errexit         ; exit with the error if that failed
                    ldu       <usaver         ; point at the data area again
                    else
                    ldd       >D.DevTbl       ; get the device table address
                    std       <ddevtbl        ; save it
                    ldd       >D.PolTbl       ; get the polling table address
                    std       <dpoltbl        ; save it
                    endc
                    ldd       <dpoltbl        ; get the polling table address
                    lbsr      OutHex          ; add it to the line in hexadecimal
                    lbsr      WriteReport     ; write the line
                    leax      >Device,pcr     ; point at the second heading
                    ldy       #DeviceL        ; the length of the heading
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write the heading
                    leax      rptbuf,u        ; point at the output line
                    stx       <outptr         ; start again with an empty line
                    ldd       <ddevtbl        ; get the device table address
                    lbsr      OutHex          ; add it to the line in hexadecimal
                    lbsr      WriteReport     ; write the line
                    lda       #1              ; write to standard output
                    leax      >crtn,pcr       ; point at a carriage return
                    ldy       #1              ; write one character
                    os9       I$WritLn        ; write an empty line
                    bcs       errexit         ; exit with the error if that failed

* write the three heading lines, wide or narrow
                    leax      >Topline,pcr    ; point at the wide first line
                    ldy       #ToplineL       ; its length
                    tst       <narrow         ; is the screen narrow
                    beq       WriteTopline    ; branch if not
                    leax      >NTopline,pcr   ; point at the narrow first line
                    ldy       #NToplineL      ; its length
WriteTopline        os9       I$WritLn        ; write the first line
                    bcs       errexit         ; exit with the error if that failed
                    leax      >Line2,pcr      ; point at the wide second line
                    ldy       #Line2L         ; its length
                    tst       <narrow         ; is the screen narrow
                    beq       WriteLine2      ; branch if not
                    leax      >NLine2,pcr     ; point at the narrow second line
                    ldy       #NLine2L        ; its length
WriteLine2          os9       I$WritLn        ; write the second line
                    bcs       errexit         ; exit with the error if that failed
                    leax      >Line3,pcr      ; point at the wide third line
                    ldy       #Line3L         ; its length
                    tst       <narrow         ; is the screen narrow
                    beq       WriteLine3      ; branch if not
                    leax      >NLine3,pcr     ; point at the narrow third line
                    ldy       #NLine3L        ; its length
WriteLine3          os9       I$WritLn        ; write the third line
                    lbcs      errexit         ; exit with the error if that failed
                    ifgt      Level-1         ; Level 2 works on copies of the tables

* copy the polling table from system memory
                    lda       <polcount       ; the number of polling entries
                    ldb       #POLSIZ         ; the size of one entry
                    mul                       ; the size of the table
                    tfr       d,y             ; the number of bytes to copy
                    ldx       <dpoltbl        ; the address in system memory
                    ldd       <datptr         ; the memory map of the system
                    leau      poltable,u      ; point at the place for the copy
                    os9       F$CpyMem        ; copy the polling table
                    ldu       <usaver         ; point at the data area again
                    lbcs      errexit         ; exit with the error if that failed

* copy the device table from system memory
                    lda       <devcount       ; the number of device entries
                    ldb       #DEVSIZ         ; the size of one entry
                    mul                       ; the size of the table
                    tfr       d,y             ; the number of bytes to copy
                    ldx       <ddevtbl        ; the address in system memory
                    ldd       <datptr         ; the memory map of the system
                    leau      devtable,u      ; point at the place for the copy
                    os9       F$CpyMem        ; copy the device table
                    ldu       <usaver         ; point at the data area again
                    lbcs      errexit         ; exit with the error if that failed
                    endc

* show every polling table entry that is in use. An entry with no
* static storage address is empty. OutDriver uses counter as well and
* leaves it at 8, or 7 on a narrow screen. So after an entry with a
* known driver the loop looks at seven or six more entries, whatever
* the size of the table
                    ldb       <polcount       ; the number of entries to look at
                    stb       <counter        ; count them down here
                    ifgt      Level-1         ; Level 2 reads its copy of the table
                    leax      poltable,u      ; point at the first entry of the copy
                    else
                    ldx       <dpoltbl        ; point at the first entry
                    endc
PollLoop            ldd       Q$STAT,x        ; get the static storage address
                    beq       NextPoll        ; branch if the entry is empty
                    bsr       ShowIRQ         ; show the entry
NextPoll            dec       <counter        ; one entry fewer to go
                    lbeq      okexit          ; finish if that was the last
                    leax      POLSIZ,x        ; step to the next entry
                    bra       PollLoop        ; look at it

* show the polling table entry at X as one line: the port address, the
* static storage address, the driver name, the service routine
* address, the flip byte, the mask byte and the priority. Falls into
* WriteReport and returns with X unchanged
ShowIRQ             leay      rptbuf,u        ; point at the output line
                    sty       <outptr         ; start with an empty line
                    ldd       Q$POLL,x        ; get the address of the status port
                    lbsr      OutHex          ; add it to the line
                    ldd       Q$STAT,x        ; get the static storage address
                    lbsr      OutHex          ; add it to the line
                    lbsr      OutSpace        ; leave a wider gap before the name
                    bsr       OutDriver       ; add the name of the driver
                    ldd       Q$SERV,x        ; get the address of the service routine
                    lbsr      OutHex          ; add it to the line
                    lbsr      OutSpace        ; leave a wider gap
                    lda       Q$FLIP,x        ; get the flip byte
                    lbsr      OutByte         ; add it to the line
                    tst       <narrow         ; is the screen narrow
                    bne       ShowMask        ; branch if so to save the space
                    lbsr      OutSpace        ; leave a gap before the mask
ShowMask            lda       Q$MASK,x        ; get the mask byte
                    lbsr      OutByteSpace    ; add it to the line with a space
                    tst       <narrow         ; is the screen narrow
                    bne       ShowPrty        ; branch if so to save the space
                    lbsr      OutSpace        ; leave a wider gap
ShowPrty            lda       Q$PRTY,x        ; get the priority
                    lbsr      OutByte         ; add it to the line

* end the output line with a carriage return and write it. Keeps X
WriteReport         pshs      x               ; save the polling table entry
                    ldx       <outptr         ; the end of the line
                    lda       #C$CR           ; a carriage return
                    sta       ,x              ; end the line
                    leax      rptbuf,u        ; point at the start of the line
                    ldy       #80             ; the most that can be written
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    lbcs      errexit         ; exit with the error if that failed
                    puls      x,pc            ; return to the caller

* add the driver name for the polling table entry at X. The device
* table is searched for a device whose static storage starts in the
* same page of memory, which is enough because storage is given out in
* whole pages. If there is none the name from the line before is left
* in place, as the entry is likely to be a second one of the same
* driver
OutDriver           pshs      x               ; save the polling table entry
                    ldb       <devcount       ; the number of devices to look at
                    pshs      b               ; count them down on the stack
                    ldb       Q$STAT,x        ; get the page of the static storage
                    ifgt      Level-1         ; Level 2 reads its copy of the table
                    leax      devtable,u      ; point at the first device of the copy
                    else
                    ldx       <ddevtbl        ; point at the first device
                    endc
FindDevLoop         cmpb      V$STAT,x        ; is the storage of this device in the same page
                    beq       Match           ; branch if so as this is the driver
                    leax      DEVSIZ,x        ; step to the next device
                    dec       ,s              ; one device fewer to go
                    bne       FindDevLoop     ; loop until all have been looked at
                    leas      1,s             ; drop the count
                    ldy       <outptr         ; the place for the name
                    leay      8,y             ; step over the name left by the line before
                    sty       <outptr         ; go on after it
                    puls      x,pc            ; return to the caller

* the device has no driver module, so leave the name empty. The entry
* pushed by OutDriver is still on the stack here, so the rts goes to
* the wrong place
BlankName           ldy       <outptr         ; the place for the name
                    ldb       #8              ; the width of a name
                    lda       #C$SPAC         ; a space
BlankLoop           sta       ,y+             ; add a space
                    decb                      ; one space fewer to go
                    bne       BlankLoop       ; loop until the name is filled
                    sty       <outptr         ; go on after it
                    rts                       ; return to the caller

* the device is found. Get the name of its driver from the module
* header, and show it cut or filled up to seven characters and a
* space, or six and a space on a narrow screen
Match               puls      b               ; drop the device count
                    ldx       V$DRIV,x        ; get the address of the driver module
                    beq       BlankName       ; branch if there is none
                    ifgt      Level-1         ; Level 2 copies the start of the driver module
                    pshs      u               ; save the start of the data area
                    leau      modulep,u       ; point at the place for the copy
                    ldd       <datptr         ; the memory map of the system
                    ldy       #256            ; hope that the name is in the first 256 bytes
                    os9       F$CpyMem        ; copy the start of the module
                    puls      u               ; point at the data area again
                    lbcs      errexit         ; exit with the error if that failed
                    leax      modulep,u       ; point at the copy
                    endc
                    ldd       M$Name,x        ; get the offset of the name
                    leax      d,x             ; point at the name
                    lda       #8              ; the width on a wide screen
                    tst       <narrow         ; is the screen narrow
                    beq       storeit         ; branch if not
                    lda       #7              ; the width on a narrow screen
storeit             sta       <counter        ; save the width
                    clrb                      ; no characters so far
                    bra       NameLoop        ; start with the first character

OutNameChar         bsr       OutChar         ; add the character to the line
NameLoop            incb                      ; count the character
                    cmpb      <counter        ; is there room for it and a space
                    bcc       PadLoop         ; branch if not to cut the name here
                    lda       ,x+             ; get the next character of the name
                    bpl       OutNameChar     ; branch if it is not the last
                    anda      #$7F            ; take off the end mark
                    bsr       OutChar         ; add the last character to the line
                    cmpb      <counter        ; is the name filled up already
                    bcc       NameDone        ; branch if so
PadLoop             bsr       OutSpace        ; add a space
                    incb                      ; count the space
                    cmpb      <counter        ; is the name filled up
                    bcs       PadLoop         ; loop until it is
NameDone            puls      x,pc            ; return to the caller

* add numbers and characters to the output line. OutHex adds D as four
* digits and a space, OutByteSpace adds A as two digits and a space,
* OutByte adds A as two digits, OutDigit adds the low half of A as one
* digit and OutChar adds the character in A. Each one falls into the
* next where that saves code. X is kept
OutHex              pshs      b               ; save the low byte
                    bsr       OutByte         ; add the high byte
                    puls      a               ; get the low byte
OutByteSpace        bsr       OutByte         ; add the two digits
OutSpace            lda       #C$SPAC         ; a space
                    bra       OutChar         ; add it and return

OutByte             tfr       a,b             ; save the byte
                    lsra                      ; move the high half down
                    lsra                      ; two places
                    lsra                      ; three places
                    lsra                      ; all four places
                    bsr       OutDigit        ; add the first digit
                    tfr       b,a             ; get the byte again for the second digit
OutDigit            anda      #$0F            ; keep one digit
                    cmpa      #10             ; is it a decimal digit
                    bcs       MakeAscii       ; branch if so
                    adda      #7              ; step over the characters between 9 and A
MakeAscii           adda      #'0             ; make it a character
OutChar             pshs      x               ; save X for the caller
                    ldx       <outptr         ; the next free position in the line
                    sta       ,x+             ; add the character
                    stx       <outptr         ; move the position on
                    puls      pc,x            ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
