********************************************************************
* devs - Show device table entries
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      ????/??/??
* Original version.
*
*   3      ????/??/??  Alan DeKok
* Reworked.
*
*   3      2003/01/07  Boisy G. Pitre
* Renamed to devs ala OS-9/68K, reworked.
*
*   4      2026/09/27  Mark Murray
* Added -a to also list every device descriptor module in memory.

                    nam       devs
                    ttl       Show device table entries

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       4

                    mod       eom,name,tylg,atrv,start,size ; module header

* the size limit on the copy of the device table. A larger table is
* cut short at this many entries
MaxEnts             set       64              ; the most device table entries that are shown

                    org       0               ; the data area

* the data area. The Level 2 part holds copies of system memory, which
* a Level 2 process cannot read directly
memstrt             rmb       2               ; the start of the data area
outptr              rmb       2               ; where the next character goes in the line buffer
counter             rmb       1               ; the device table entries left to show
narrow              rmb       1               ; nonzero when the screen is too narrow for the wide layout
curdte              rmb       2               ; the device table entry being shown
ddevtbl             rmb       2               ; the address of the device table in the system
devcount            rmb       1               ; the number of device table entries to show
descptr             rmb       2               ; the address of the device descriptor being shown
numbytes            rmb       1               ; the width of the name field being filled
allflag             rmb       1               ; nonzero to list every descriptor as well
mdcur               rmb       2               ; the current module directory entry
mdend               rmb       2               ; the end of the module directory
lnbuff              rmb       80              ; the output line being built
                    ifgt      Level-1         ; Level 2 copies system memory before reading it
datimg              rmb       4               ; the address of our copy of the system DAT image
mdsys               rmb       2               ; the system address of the module directory
datptr              rmb       2               ; the local copy of the DAT image of the module
modptr              rmb       2               ; the module address within its DAT image
devtbcpy            rmb       MaxEnts*DEVSIZ  ; the copy of the device table
descrip             rmb       256             ; the copy of the device descriptor
syspdesc            rmb       P$Size          ; the copy of the system process descriptor
mdbuf               rmb       4096            ; the copy of the module directory
                    endc
stack               rmb       200             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /devs/          ; the module name
                    fcb       edition         ; the edition number

* headings for the device table, each with its length including the
* carriage return. Names starting with N are the narrow layout, used
* when the screen cannot hold the wide one
Header1             fcc       /Device Table at: / ; the text before the device table address
x12Len              equ       *-Header1       ; the length of that text
NHeader             fcc       /Dv Desc  Drvr   Stat  File  Usr/ ; the first narrow heading line
                    fcb       C$CR            ; end the line
NHeaderL            equ       *-NHeader       ; the length of the first narrow heading
NHeader2            fcc       /Nm Port  Name    Mem  Mgr   Cnt/ ; the second narrow heading line
                    fcb       C$CR            ; end the line
NHeader2L           equ       *-NHeader2      ; the length of the second narrow heading
NUndln              fcc       /-------  -----------  ----  ---/ ; the narrow underline
                    fcb       C$CR            ; end the line
NUndlnL             equ       *-NUndln        ; the length of the narrow underline
Header              fcc       /Device Desc  Driver Static  File    Usr/ ; the first wide heading line
                    fcb       C$CR            ; end the line
HeaderL             equ       *-Header        ; the length of the first wide heading
Header2             fcc       /Name   Port  Name      Mem  Manager Cnt/ ; the second wide heading line
                    fcb       C$CR            ; end the line
Header2L            equ       *-Header2       ; the length of the second wide heading
Undln               fcc       /-----------  -------------  ------- ---/ ; the wide underline
MyCR                fcb       C$CR            ; end the line and also serve as the blank line
UndlnL              equ       *-Undln         ; the length of the wide underline

* headings for the list of every device descriptor, again in wide and
* narrow layouts
AHeader             fcc       /Device Desc  Driver   File     Link/ ; the first wide heading line for descriptors
                    fcb       C$CR            ; end the line
AHeaderL            equ       *-AHeader       ; the length of the first wide descriptor heading
AHeader2            fcc       /Name   Port  Name     Manager  Cnt/ ; the second wide heading line for descriptors
                    fcb       C$CR            ; end the line
AHeader2L           equ       *-AHeader2      ; the length of the second wide descriptor heading
AUndln              fcc       /-----------  -------- -------  ----/ ; the wide underline for descriptors
                    fcb       C$CR            ; end the line
AUndlnL             equ       *-AUndln        ; the length of the wide descriptor underline
NAHeader            fcc       /Dv Desc  Drvr   File   Lnk/ ; the first narrow heading line for descriptors
                    fcb       C$CR            ; end the line
NAHeaderL           equ       *-NAHeader      ; the length of the first narrow descriptor heading
NAHeader2           fcc       /Nm Port  Name   Mgr    Cnt/ ; the second narrow heading line for descriptors
                    fcb       C$CR            ; end the line
NAHeader2L          equ       *-NAHeader2     ; the length of the second narrow descriptor heading
NAUndln             fcc       /-------  ------ ------ ---/ ; the narrow underline for descriptors
                    fcb       C$CR            ; end the line
NAUndlnL            equ       *-NAUndln       ; the length of the narrow descriptor underline
Init                fcs       /Init/          ; the module that holds the system configuration

* entry: X points at the parameters. The option -? shows the help and
* -a also lists every device descriptor module in memory. Only the
* first two characters are looked at
start               ldd       ,x              ; get the first two parameter characters
                    cmpd      #'-*256+'?      ; is help wanted
                    lbeq      Help            ; branch if so
                    clr       <allflag        ; assume only the device table is wanted
                    andb      #$DF            ; make the option letter upper case
                    cmpd      #'-*256+'A      ; is it the option for every descriptor
                    bne       noall           ; branch if not
                    inc       <allflag        ; list every descriptor as well

* show as many entries as the Init module says the device table has,
* up to the size of our buffer
noall               lda       #MaxEnts        ; start with the most entries we have room for
                    sta       <devcount       ; use that as the number to show
                    leax      Init,pcr        ; point at the name of the configuration module
                    clra                      ; accept any module type
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; find the configuration module
                    bcs       Exit            ; give up if it is missing
                    lda       <DevCnt,u       ; get the size of the device table
                    os9       F$UnLink        ; we are finished with the module
                    puls      u               ; recover the data area pointer
                    cmpa      <devcount       ; does the table have at least as many as we have room for
                    bge       cont            ; branch if so
                    sta       <devcount       ; otherwise show only what the table holds

* choose the wide or narrow layout from the width of the screen. A
* path that cannot report its size gets the wide layout
cont                stu       <memstrt        ; remember where the data area starts
                    clr       <narrow         ; assume the screen is wide
                    lda       #$01            ; ask about standard output
                    ldb       #SS.ScSiz       ; we want the size of the screen
                    os9       I$GetStt        ; get the number of columns in X
                    bcs       cont2           ; stay wide if the size is not known
                    cmpx      #HeaderL+1      ; is there room to spare beside the wide heading
                    bge       cont2           ; branch if so
                    sta       <narrow         ; use the narrow layout
cont2               leax      >MyCR,pcr       ; point at a carriage return
                    ldy       #$0001          ; just the one character
                    os9       I$WritLn        ; start with a blank line
                    lbcs      Exit            ; branch if that failed
                    leax      >Header1,pcr    ; introduce the device table address
                    ldy       #x12Len         ; get the length of the text
                    os9       I$Write         ; write it and stay on the same line
                    lbcs      Exit            ; branch if that failed

* get the system process descriptor, whose DAT image lets F$CpyMem
* read system memory
                    ifgt      Level-1         ; Level 2 needs the system memory map to reach the table
                    lda       #$01            ; the system is process one
                    leax      >syspdesc,u     ; point at the buffer for its descriptor
                    os9       F$GPrDsc        ; get a copy of the system process descriptor
                    bcs       Exit            ; branch if that failed
                    leax      <P$DATImg,x     ; point at the DAT image inside the copy
                    stx       <datimg         ; keep it for copying from system memory
                    endc
                    bra       GetTableAddr    ; go and find the device table

* leave the program. ClnExit reports success and Exit returns the
* error code in B
ClnExit             clrb                      ; report no error
Exit                os9       F$Exit          ; return to the caller with the status in B

* fetch the address of the device table and show it after the heading
* text
GetTableAddr        equ       *               ; find out where the device table is
                    ifgt      Level-1         ; Level 2 copies the pointer from system memory
                    ldu       <memstrt        ; get the data area pointer
                    leau      <ddevtbl,u      ; copy to our own table pointer
                    ldd       <datimg         ; copy from the system address space
                    ldx       #D.DevTbl       ; the system variable that holds the table address
                    ldy       #$0002          ; the size of a pointer
                    os9       F$CpyMem        ; fetch the address of the device table
                    lbcs      Exit            ; branch if that failed
                    ldu       <memstrt        ; get the data area pointer
                    ldd       <ddevtbl        ; get the table address to show
                    else
                    ldd       >D.DevTbl       ; Level 1 can read the pointer directly
                    std       <ddevtbl        ; keep the address of the device table
                    endc
                    leay      <lnbuff,u       ; point at the line buffer
                    sty       <outptr         ; start a new line there
                    lbsr      HexWord         ; add the table address in hexadecimal
                    lbsr      PrintBuf        ; finish the heading line

                    lda       #$01            ; write to standard output
                    leax      >MyCR,pcr       ; point at a carriage return
                    ldy       #$0001          ; just the one character
                    os9       I$WritLn        ; leave a blank line
                    lbcs      Exit            ; branch if that failed

* show the two heading lines and the underline in the chosen layout
                    leax      >Header,pcr     ; assume the first wide heading
                    ldy       #HeaderL        ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       branch1         ; branch if not
                    leax      >NHeader,pcr    ; use the first narrow heading instead
                    ldy       #NHeaderL       ; get its length
branch1             os9       I$WritLn        ; show the first heading line
                    lbcs      Exit            ; branch if that failed

                    leax      >Header2,pcr    ; assume the second wide heading
                    ldy       #Header2L       ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       branch2         ; branch if not
                    leax      >NHeader2,pcr   ; use the second narrow heading instead
                    ldy       #NHeader2L      ; get its length
branch2             os9       I$WritLn        ; show the second heading line
                    lbcs      Exit            ; branch if that failed
                    leax      >Undln,pcr      ; assume the wide underline
                    ldy       #UndlnL         ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       branch3         ; branch if not
                    leax      >NUndln,pcr     ; use the narrow underline instead
                    ldy       #NUndlnL        ; get its length
branch3             os9       I$WritLn        ; underline the headings
                    lbcs      Exit            ; branch if that failed

* at Level 2 copy the device table into our own memory. At Level 1 use
* it where it is
                    ifgt      Level-1         ; Level 2 works on a copy of the table
                    ldu       <memstrt        ; get the data area pointer
                    lda       <devcount       ; get the number of entries
                    ldb       #DEVSIZ         ; and the size of each one
                    mul                       ; work out how many bytes to copy
                    tfr       d,y             ; pass that as the byte count
                    leau      >devtbcpy,u     ; point at the buffer for the table
                    ldx       <ddevtbl        ; copy from the device table
                    ldd       <datimg         ; in the system address space
                    os9       F$CpyMem        ; copy the device table
                    lbcs      Exit            ; branch if that failed
                    stu       <curdte         ; start at the first entry of the copy
                    else
                    ldd       <ddevtbl        ; Level 1 reads the table in place
                    std       <curdte         ; start at its first entry
                    endc
                    ldb       <devcount       ; get the number of entries
                    stb       <counter        ; count them down as they are shown

* show every entry of the device table
TableLoop           bsr       ShowEntry       ; show this entry if it is in use
                    dec       <counter        ; count it
                    lbeq      Done            ; branch if that was the last

                    ldx       <curdte         ; get the current entry
                    leax      DEVSIZ,x        ; move to the next one
                    stx       <curdte         ; make it the current entry
                    bra       TableLoop       ; go and show it

* show one device table entry: device name, port address, driver name,
* static storage address, file manager name and use count. Entry:
* curdte points at the device table entry. An entry without a
* descriptor is unused and shows nothing
ShowEntry           ldu       <memstrt        ; get the data area pointer
                    leay      <lnbuff,u       ; point at the line buffer
                    sty       <outptr         ; start a new line there
                    lda       #C$SPAC         ; blank out the name field
                    ldb       #5              ; assume the wide name field
                    tst       <narrow         ; is the screen narrow
                    beq       BlankFieldLoop  ; branch if not
                    ldb       #3              ; use the narrow name field instead
BlankFieldLoop      sta       ,y+             ; store a space
                    decb                      ; count it
                    bne       BlankFieldLoop  ; until the field is blank

                    ldx       <curdte         ; get the current entry
                    ldx       V$DESC,x        ; get its device descriptor
                    bne       HaveDescriptor  ; branch if there is one
                    rts                       ; show nothing for an unused entry

HaveDescriptor      equ       *               ; X is the address of the descriptor
                    ifgt      Level-1         ; Level 2 copies the descriptor first
                    pshs      u               ; save the data area pointer
                    leau      >descrip,u      ; point at the descriptor buffer
                    ldd       <datimg         ; copy from the system address space
                    ldy       #256            ; enough for a whole descriptor
                    os9       F$CpyMem        ; copy the descriptor
                    puls      u               ; recover the data area pointer
                    lbcs      Exit            ; branch if the copy failed

                    leax      >descrip,u      ; point at the copied descriptor
                    else
                    stx       <descptr        ; Level 1 reads the descriptor in place
                    endc
                    ldd       M$Name,x        ; get the offset of the device name
                    leax      d,x             ; point at the device name
                    lda       #5              ; assume the wide name field
                    tst       <narrow         ; is the screen narrow
                    beq       branch4         ; branch if not
                    lda       #3              ; use the narrow name field instead
branch4             bsr       Str2Buf         ; add the device name

                    ifgt      Level-1         ; get the descriptor again
                    leax      >descrip,u      ; from the copy at Level 2
                    else
                    ldx       <descptr        ; from where it lives at Level 1
                    endc
                    tst       <narrow         ; is the screen narrow
                    bne       skip1           ; skip the extended address byte if so
                    lda       M$Port,x        ; get the extended byte of the port address
                    lbsr      HexByte         ; add it in hexadecimal
                    ldy       <outptr         ; get the line position
                    leay      -1,y            ; drop the space after the byte
                    sty       <outptr         ; so that the rest of the address follows on
skip1               ldd       M$Port+1,x      ; get the low word of the port address
                    lbsr      HexWord         ; add it in hexadecimal
                    lbsr      Space           ; add a second space
                    ldd       M$PDev,x        ; get the offset of the driver name
                    leax      d,x             ; point at the driver name
                    lda       #9              ; assume the wide driver field
                    tst       <narrow         ; is the screen narrow
                    beq       branch5         ; branch if not
                    lda       #7              ; use the narrow driver field instead
branch5             bsr       Str2Buf         ; add the driver name
                    ldx       <curdte         ; get the current entry
                    ldd       V$STAT,x        ; get the address of the driver static storage
                    lbsr      HexWord         ; add it in hexadecimal
                    lbsr      Space           ; add a second space
                    ifgt      Level-1         ; get the descriptor again
                    leax      >descrip,u      ; from the copy at Level 2
                    else
                    ldx       <descptr        ; from where it lives at Level 1
                    endc
                    ldd       M$FMGr,x        ; get the offset of the file manager name
                    leax      d,x             ; point at the file manager name
                    lda       #9              ; assume the wide file manager field
                    tst       <narrow         ; is the screen narrow
                    beq       branch6         ; branch if not
                    lda       #7              ; use the narrow file manager field instead
branch6             bsr       Str2Buf         ; add the file manager name
                    ldx       <curdte         ; get the current entry
                    lda       V$USRS,x        ; get the use count
                    lbsr      HexByte         ; add it in hexadecimal
                    ldx       <outptr         ; get the line position
                    leax      -1,x            ; drop the trailing space
                    bra       EndLine         ; finish the line and return

* the device table is finished, so list every descriptor as well if
* that was asked for
Done                tst       <allflag        ; is every descriptor wanted as well
                    lbeq      ClnExit         ; branch if not
                    lbsr      ListAll         ; list the descriptors in memory
                    lbra      ClnExit         ; exit without error

* end the line buffer with a carriage return and write it to standard
* output. PrintBuf ends the line at outptr and EndLine ends it at X.
* Exit: U is the data area pointer
PrintBuf            ldx       <outptr         ; get the end of the line
EndLine             lda       #C$CR           ; end it with a carriage return
                    sta       ,x              ; store that in the line buffer
                    ldu       <memstrt        ; get the data area pointer
                    leax      <lnbuff,u       ; point at the start of the line
                    ldy       #80             ; write no more than the buffer holds
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; show the line
                    lbcs      Exit            ; branch if that failed
                    rts                       ; return to the caller

* add a name to the line buffer in a field of fixed width. Entry: A is
* the width of the field, X points at a name whose last character has
* the high bit set. The name is cut short if need be so that the field
* always ends with at least one space
Str2Buf             sta       <numbytes       ; save the width of the field
                    clrb                      ; nothing has been added yet
                    bra       NameLoop        ; start with the first character

PutNameChar         lbsr      Put2Buf         ; add the character to the line
NameLoop            incb                      ; count the next column
                    cmpb      <numbytes       ; is it the last column of the field
                    bcc       NSpaces         ; branch if so to leave a space there
                    lda       ,x+             ; get the next character of the name
                    bpl       PutNameChar     ; branch if it is not the last one
                    anda      #$7F            ; clear the end of name marker
                    lbsr      Put2Buf         ; add the last character to the line
                    cmpb      <numbytes       ; is the field already full
                    bcc       FieldDone       ; branch if so but this never happens

* fill the rest of the field with spaces
NSpaces             lbsr      Space           ; add a space
                    incb                      ; count the column
                    cmpb      <numbytes       ; is the field full
                    bcs       NSpaces         ; branch if not
FieldDone           rts                       ; return to the caller

* add numbers to the line buffer in hexadecimal, followed by a space.
* HexWord takes the word in D and HexByte the byte in A. Space adds
* just a space. X is preserved
HexWord             pshs      b               ; save the low byte
                    bsr       MakeHex         ; add the high byte in hexadecimal
                    puls      a               ; recover the low byte
HexByte             bsr       MakeHex         ; add the byte in hexadecimal
Space               lda       #C$SPAC         ; follow it with a space
                    bra       Put2Buf         ; add it to the line and return

* add the byte in A to the line buffer as two hexadecimal digits
MakeHex             tfr       a,b             ; keep a copy for the low digit
                    lsra                      ; bring the high digit down
                    lsra                      ; by four bits
                    lsra                      ; in all
                    lsra                      ; to the low half
                    bsr       PutHexDigit     ; add the high digit
                    tfr       b,a             ; get the low digit
PutHexDigit         anda      #$0F            ; keep only the one digit
                    cmpa      #$0A            ; is it ten or more
                    bcs       MakeDigitChar   ; branch if not
                    adda      #'A-'9-1        ; skip the characters between nine and A
MakeDigitChar       adda      #'0             ; turn the digit into a character

* add the character in A to the line buffer and advance outptr. All
* other registers are preserved
Put2Buf             pshs      x               ; save the pointer of the caller
                    ldx       <outptr         ; get the line position
                    sta       ,x+             ; store the character
                    stx       <outptr         ; save the new line position
                    puls      pc,x            ; recover the pointer and return

* list every device descriptor module in the module directory,
* attached or not, with its link count, which is nonzero while it is
* in use
ListAll             ldu       <memstrt        ; get the data area pointer
                    lda       #$01            ; write to standard output
                    leax      >MyCR,pcr       ; point at a carriage return
                    ldy       #$0001          ; just the one character
                    os9       I$WritLn        ; separate this list from the device table
                    lbcs      Exit            ; branch if that failed
                    leax      >AHeader,pcr    ; assume the first wide heading
                    ldy       #AHeaderL       ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       abranch1        ; branch if not
                    leax      >NAHeader,pcr   ; use the first narrow heading instead
                    ldy       #NAHeaderL      ; get its length
abranch1            os9       I$WritLn        ; show the first heading line
                    lbcs      Exit            ; branch if that failed
                    leax      >AHeader2,pcr   ; assume the second wide heading
                    ldy       #AHeader2L      ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       abranch2        ; branch if not
                    leax      >NAHeader2,pcr  ; use the second narrow heading instead
                    ldy       #NAHeader2L     ; get its length
abranch2            os9       I$WritLn        ; show the second heading line
                    lbcs      Exit            ; branch if that failed
                    leax      >AUndln,pcr     ; assume the wide underline
                    ldy       #AUndlnL        ; get its length
                    tst       <narrow         ; is the screen narrow
                    beq       abranch3        ; branch if not
                    leax      >NAUndln,pcr    ; use the narrow underline instead
                    ldy       #NAUndlnL       ; get its length
abranch3            os9       I$WritLn        ; underline the headings
                    lbcs      Exit            ; branch if that failed

* find the module directory. At Level 2 F$GModDr copies it to X,
* returning the end of the copied entries in Y and the system address
* of the original in U. The copy includes the DAT images that the
* entries point at
                    ifgt      Level-1         ; Level 2 works on a copy of the module directory
                    leax      >mdbuf,u        ; point at the buffer for the directory
                    pshs      u               ; save the data area pointer
                    os9       F$GModDr        ; copy the module directory
                    sty       <mdend          ; save the end of the entries in the copy
                    stu       <mdsys          ; save where the directory lives in the system
                    puls      u               ; recover the data area pointer
                    leax      >mdbuf,u        ; start at the first entry of the copy
                    else
                    ldx       >D.ModDir       ; Level 1 reads the module directory in place
                    ldd       >D.ModDir+2     ; get the end of the directory
                    std       <mdend          ; save it
                    endc
                    stx       <mdcur          ; start with the first entry

* look at each entry of the module directory and show those that are
* device descriptors
ALoop               ldx       <mdcur          ; get the current entry
                    cmpx      <mdend          ; is it past the end
                    bhs       AExit           ; branch if so
                    ifgt      Level-1         ; Level 2 has to copy the module to look at it
                    ldd       MD$MPDAT,x      ; get the DAT image of the module
                    beq       ANext           ; skip an unused entry
                    subd      <mdsys          ; make it an offset into the module directory
                    leay      >mdbuf,u        ; point at our copy of the directory
                    leay      d,y             ; find the DAT image in the copy
                    sty       <datptr         ; save it for the copy routine
                    ldd       MD$MPtr,x       ; get the module address within that image
                    std       <modptr         ; save that for the copy routine
                    ldy       #M$Port+3       ; start with just the header
                    bsr       CopyMod         ; copy the header
                    bcs       ANext           ; skip a module that cannot be read
                    leax      >descrip,u      ; point at the copied header
                    lda       M$Type,x        ; get the module type and language
                    anda      #TypeMask       ; keep only the type
                    cmpa      #Devic          ; is it a device descriptor
                    bne       ANext           ; skip it if not
                    ldd       M$Size,x        ; get the size of the module
                    cmpd      #256            ; is it bigger than the buffer
                    bls       ASize           ; branch if not
                    ldd       #256            ; otherwise take only what fits
ASize               tfr       d,y             ; pass that as the byte count
                    bsr       CopyMod         ; copy the whole descriptor
                    bcs       ANext           ; skip it if it cannot be read
                    ldx       <mdcur          ; get the current entry
                    ldb       MD$Link+1,x     ; get the low byte of the link count
                    leax      >descrip,u      ; point at the copied descriptor
                    else
                    ldy       MD$MPtr,x       ; get the module address
                    beq       ANext           ; skip an unused entry
                    lda       M$Type,y        ; get the module type and language
                    anda      #TypeMask       ; keep only the type
                    cmpa      #Devic          ; is it a device descriptor
                    bne       ANext           ; skip it if not
                    ldb       MD$Link,x       ; get the link count which is one byte at Level 1
                    tfr       y,x             ; point at the descriptor itself
                    endc
                    bsr       PrtDesc         ; show the descriptor
ANext               ldx       <mdcur          ; get the current entry
                    leax      MD$ESize,x      ; move to the next one
                    stx       <mdcur          ; make it the current entry
                    bra       ALoop           ; go and look at it

AExit               rts                       ; return to the caller

                    ifgt      Level-1         ; only Level 2 has to copy modules

* copy the start of the current module into descrip. Entry: Y is the
* number of bytes, datptr and modptr locate the module. Exit: carry
* set and the error code in B if the copy failed. U is preserved
CopyMod             ldd       <datptr         ; get the DAT image of the module
                    ldx       <modptr         ; get the module address within it
                    pshs      u               ; save the data area pointer
                    leau      >descrip,u      ; point at the descriptor buffer
                    os9       F$CpyMem        ; copy that much of the module
                    puls      u,pc            ; return with the carry set if that failed
                    endc

* show one line for a device descriptor: device name, port address,
* driver name, file manager name and link count. Entry: X points at
* the descriptor, B is the link count, U is the data area pointer
PrtDesc             pshs      b               ; save the link count
                    stx       <descptr        ; save the address of the descriptor
                    leay      <lnbuff,u       ; point at the line buffer
                    sty       <outptr         ; start a new line there
                    ldd       M$Name,x        ; get the offset of the device name
                    leax      d,x             ; point at the device name
                    lda       #5              ; assume the wide name field
                    tst       <narrow         ; is the screen narrow
                    beq       pbranch1        ; branch if not
                    lda       #3              ; use the narrow name field instead
pbranch1            lbsr      Str2Buf         ; add the device name
                    ldx       <descptr        ; get the descriptor again
                    tst       <narrow         ; is the screen narrow
                    bne       pskip1          ; skip the extended address byte if so
                    lda       M$Port,x        ; get the extended byte of the port address
                    lbsr      HexByte         ; add it in hexadecimal
                    ldy       <outptr         ; get the line position
                    leay      -1,y            ; drop the space after the byte
                    sty       <outptr         ; so that the rest of the address follows on
pskip1              ldd       M$Port+1,x      ; get the low word of the port address
                    lbsr      HexWord         ; add it in hexadecimal
                    lbsr      Space           ; add a second space
                    ldd       M$PDev,x        ; get the offset of the driver name
                    leax      d,x             ; point at the driver name
                    lda       #9              ; assume the wide driver field
                    tst       <narrow         ; is the screen narrow
                    beq       pbranch2        ; branch if not
                    lda       #7              ; use the narrow driver field instead
pbranch2            lbsr      Str2Buf         ; add the driver name
                    ldx       <descptr        ; get the descriptor again
                    ldd       M$FMGr,x        ; get the offset of the file manager name
                    leax      d,x             ; point at the file manager name
                    lda       #9              ; assume the wide file manager field
                    tst       <narrow         ; is the screen narrow
                    beq       pbranch3        ; branch if not
                    lda       #7              ; use the narrow file manager field instead
pbranch3            lbsr      Str2Buf         ; add the file manager name
                    puls      a               ; recover the link count
                    lbsr      HexByte         ; add it in hexadecimal
                    ldx       <outptr         ; get the line position
                    leax      -1,x            ; drop the trailing space
                    lbra      EndLine         ; finish the line and return

* show the help text and exit
Help                lda       #1              ; write to standard output
                    leax      HMsg,pcr        ; point at the help text
                    ldy       #HLen           ; get its length
                    os9       I$Write         ; show the help
                    clrb                      ; report no error
                    os9       F$Exit          ; return to the caller

* the help text. The line ends are stored as words, so a zero byte
* comes before each carriage return and line feed
HMsg                fcc       /devs: show devices in device table/ ; say what the command does
                    fdb       C$CR,C$LF       ; end the line with a zero before each control character
                    fcc       /  -a  also list every device descriptor in memory/ ; describe the option
                    fdb       C$CR,C$LF       ; end the line in the same way
HLen                equ       *-HMsg          ; the length of the help text

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
