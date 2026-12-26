********************************************************************
* Free - Print disk free space
*
* Author: Robert Doggett
* Defaults to current data directory
* Also shows Volume name, create date, capacity.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4      ????/??/??
* Buffered Bitmap sector I/O.
*
*   5      1983/01/13
* Added quotes around disk name
*
*   6      1983/04/01
* Increased Bitmap buffer from 256 to 4096 bytes
* From Tandy OS-9 Level One VR 02.00.00.
*
*   7      ????/??/??
* Y2K fixed.
*
*           2025/05/05  Boisy G. Pitre
* Added Microware comments from Soren Roug's Microware sources.

                    nam       Free
                    ttl       Print disk free space

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       7

                    mod       eom,name,tylg,atrv,start,size ; module header

* where the allocation bitmap is on the disk and how much of it is
* read at a time. The bitmap starts at the second sector
MAPOFF              equ       $100            ; the byte offset of the allocation bitmap on the disk
BITBUFSZ            equ       4096            ; the size of the bitmap buffer

                    org       0               ; the data area

* the data area. The three byte numbers have the high byte first
zersup              rmb       1               ; zero while leading zeros are being suppressed
linpos              rmb       2               ; the next free position in the output line
devpath             rmb       1               ; the path to the disk
avail               rmb       3               ; the number of free sectors
largst              rmb       3               ; the size of the largest free block in sectors
segmnt              rmb       3               ; the size of the free block being counted
frlbuf              rmb       80              ; the output line
dskbuf              rmb       DD.NAM+32       ; the start of the identification sector
bmapend             rmb       2               ; the end of the bitmap bytes in the buffer
BITBUFF             rmb       BITBUFSZ        ; the bitmap buffer
                    rmb       250             ; room for the stack
                    rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Free/          ; the module name
                    fcb       edition         ; the edition number
                    ifne      DOHELP          ; include the help text if it is wanted

* the help text, only present when DOHELP is set
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: free [/diskname]" ; the syntax line
                    fcb       C$LF            ; end the syntax line
                    fcc       " tells how many disk sectors are unused" ; what the command does
                    fcb       C$CR            ; end the help text
                    endc
HelpSz              equ       *-HelpMsg       ; the length of the help text

* the pieces of the report. Each ends at the character with the high
* bit set
CREATE              fcs       /" created on:/ ; follows the volume name
CAPCTY              fcs       "Capacity:"     ; comes before the size of the disk
SECTRS              fcs       " sectors ("    ; follows the size of the disk
CLUSTR              fcs       "-sector clusters)" ; follows the number of sectors in a cluster
SPACE               fcs       " free sectors, largest block" ; follows the free sector count
LONG                fcs       " sectors"      ; follows the size of the largest block

                    pag                       ; start a new page in the listing

* the program entry. X points at the parameters and D holds their
* length. Use the device named by the parameter, or the device of the
* current data directory if there is none
start               leay      frlbuf,u        ; point at the output line
                    sty       <linpos         ; start with an empty line
                    cmpd      #$0000          ; is there a parameter
                    beq       FREE30          ; branch if not to use the default
                    lda       ,x+             ; get the first character
                    cmpa      #C$CR           ; is the parameter list empty
                    beq       FREE30          ; branch if so to use the default
                    cmpa      #PDELIM         ; does it start a device name
                    beq       FREE10          ; branch if so

* the parameter is not a device name. Show the help text if it is
* included, then end with no error
FREE05              equ       *               ; the parameter is not a device name
                    ifne      DOHELP          ; show the help text if it is included
                    leax      >HelpMsg,pcr    ; point at the help text
                    ldy       #HelpSz         ; the most that can be written
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write the help text
                    endc
                    lbra      ExitOk          ; finish without an error

* copy the slash and the device name to the output line, which serves
* as the pathname buffer. F$PrsNam gives the length without the slash
* in B, so the loop runs one time more than that. Anything after the
* first name is ignored
FREE10              leax      -$01,x          ; step back to the slash
                    pshs      x               ; save the start of the device name
                    os9       F$PrsNam        ; check the name and get its length
                    puls      x               ; point at the slash again
                    bcs       FREE05          ; branch if the name is bad
FREE20              lda       ,x+             ; get the next character of the name
                    lbsr      FROCHR          ; add it to the pathname
                    subb      #$01            ; count it with the slash as one extra
                    bcc       FREE20          ; loop until the whole name is copied

* add the entire device character and open the disk as one file. With
* no device name the pathname is that character alone, which means the
* current data directory device
FREE30              lda       #PENTIR         ; ask for the entire device
                    lbsr      FROCHR          ; add that to the pathname
                    lbsr      FRSPAC          ; end the pathname with a space
                    leax      frlbuf,u        ; point at the pathname
                    stx       <linpos         ; empty the line for the output to come
                    lda       #READ.          ; the disk is only read
                    os9       I$Open          ; open the disk as one large file
                    sta       <devpath        ; save the path to the disk
                    bcs       FREE35          ; branch if the open failed
                    leax      <dskbuf,u       ; point at the identification sector buffer
                    ldy       #DD.NAM+32      ; read as far as the end of the volume name
                    os9       I$Read          ; read the start of the identification sector
FREE35              lbcs      Exit            ; branch if the open or the read failed

* write the volume name in quotation marks and the creation date
                    lbsr      FREOL           ; write a blank line
                    lda       #'"             ; get a quotation mark
                    lbsr      FROCHR          ; put it before the volume name
                    leay      DSKBUF+DD.NAM,u ; point at the volume name
                    lbsr      FRNAME          ; add it to the line
                    dec       <linpos+1       ; drop the space after the name
                    leay      >CREATE,pcr     ; point at the closing quotation mark and created text
                    lbsr      FRNAME          ; add it to the line
                    lbsr      FRDATE          ; add the creation date
                    lbsr      FREOL           ; write the line

* write the size of the disk in sectors and the number of sectors in a
* cluster, which is what one bit of the bitmap stands for
                    leay      >CAPCTY,pcr     ; point at the capacity text
                    lbsr      FRNAME          ; add it to the line
                    leax      <DSKBUF+DD.TOT,u ; point at the total number of sectors
                    lbsr      FRITOA          ; add it to the line in decimal
                    leay      >SECTRS,pcr     ; point at the sectors text
                    lbsr      FRNAME          ; add it to the line
                    dec       <linpos+1       ; drop the space after the parenthesis
                    ldd       <DSKBUF+DD.BIT  ; get the number of sectors in a cluster
                    pshs      b,a             ; make it the low two bytes of a number
                    clr       ,-s             ; make the high byte zero
                    leax      ,s              ; point at the three byte number
                    lbsr      FRITOA          ; add it to the line in decimal
                    leas      $03,s           ; drop the number from the stack
                    leay      >CLUSTR,pcr     ; point at the cluster text
                    lbsr      FRNAME          ; add it to the line
                    lbsr      FREOL           ; write the line

* clear the three counts and move to the start of the bitmap
                    clra                      ; get a zero for the high bytes
                    clrb                      ; make it a zero word for the low bytes
                    sta       <avail          ; clear the free sector count
                    std       <avail+1        ; clear its low two bytes
                    sta       <segmnt         ; clear the size of the current free block
                    std       <segmnt+1       ; clear its low two bytes
                    sta       <largst         ; clear the size of the largest free block
                    std       <largst+1       ; clear its low two bytes
                    lda       <devpath        ; get the path to the disk
                    ldx       #$0000          ; the high word of the position is zero
                    pshs      u               ; save the data area pointer
                    ldu       #MAPOFF         ; the low word is the start of the bitmap
                    os9       I$Seek          ; move to the bitmap
                    puls      u               ; restore the data area pointer

* read the bitmap one buffer at a time. DD.MAP in the copy of the
* identification sector counts down the bytes that are left
FREE40              leax      >BITBUFF,u      ; point at the bitmap buffer
                    ldd       #BITBUFSZ       ; plan to fill the whole buffer
                    cmpd      <DSKBUF+DD.MAP  ; is there more of the bitmap than that
                    bls       FREE42          ; branch if there is at least that much
                    ldd       <DSKBUF+DD.MAP  ; otherwise read only what is left
FREE42              leay      d,x             ; find the end of the bytes to be read
                    sty       <bmapend        ; save it as the end of the loop
                    tfr       d,y             ; the number of bytes to read
                    lda       <devpath        ; get the path to the disk
                    os9       I$Read          ; read the next part of the bitmap
                    bcs       Exit            ; branch if that failed

* add the sectors of every free cluster in the buffer to the free
* sector count
FREE45              lda       ,x+             ; get the next bitmap byte
                    bsr       FRBITS          ; count its free clusters
                    stb       ,-s             ; keep the count on the stack
                    beq       FREE70          ; branch if none are free
FREE50              ldd       <avail+1        ; get the low two bytes of the free sector count
                    addd      <DSKBUF+DD.BIT  ; add the sectors in one cluster
                    std       <avail+1        ; save the low two bytes
                    bcc       FREE60          ; branch if there is no carry
                    inc       <avail          ; carry into the high byte
FREE60              dec       ,s              ; count the cluster
                    bne       FREE50          ; loop until every free cluster is added
FREE70              leas      $01,s           ; drop the count from the stack
                    cmpx      <bmapend        ; is this the end of the buffer
                    bcs       FREE45          ; loop if not

* go back for more of the bitmap. At the end close the last free
* block, as no cluster in use may follow it
                    ldd       <DSKBUF+DD.MAP  ; get the bitmap bytes that were left
                    subd      #BITBUFSZ       ; take off a full buffer
                    std       <DSKBUF+DD.MAP  ; save what is left now
                    bhi       FREE40          ; loop if there is more to read
                    bsr       FRBT60          ; close the last free block

* write the free sector count and the size of the largest free block
                    leax      avail,u         ; point at the free sector count
                    lbsr      FRITOA          ; add it to the line in decimal
                    leay      >SPACE,pcr      ; point at the free sectors text
                    bsr       FRNAME          ; add it to the line
                    leax      largst,u        ; point at the size of the largest block
                    lbsr      FRITOA          ; add it to the line in decimal
                    leay      >LONG,pcr       ; point at the closing sectors text
                    bsr       FRNAME          ; add it to the line
                    bsr       FREOL           ; write the line

* close the disk and end the program. At Exit B holds the status
                    lda       <devpath        ; get the path to the disk
                    os9       I$Close         ; close the disk
                    bcs       Exit            ; branch if that failed

ExitOk              clrb                      ; report no error
Exit                os9       F$Exit          ; end the program

* count the free clusters in one bitmap byte and keep track of the
* longest run of them. A holds the byte, where a clear bit is a free
* cluster. Returns the number of free clusters in B and destroys A.
* The nested calls run the code at FRBT30 eight times, high bit first
FRBITS              clrb                      ; start with no free clusters
                    cmpa      #$FF            ; is every cluster in use
                    beq       FRBT60          ; branch if so to close the current free block
                    bsr       FRBT10          ; do the first four bits then fall in for the rest
FRBT10              bsr       FRBT20          ; do two bits then fall in for two more
FRBT20              bsr       FRBT30          ; do one bit then fall in for another
FRBT30              lsla                      ; move the next bit into the carry
                    bcs       FRBT60          ; branch if the cluster is in use
                    incb                      ; count the free cluster
                    pshs      b,a             ; save the bitmap byte and the count
                    ldd       <segmnt+1       ; get the low two bytes of the current block size
                    addd      <DSKBUF+DD.BIT  ; add the sectors in one cluster
                    std       <segmnt+1       ; save the low two bytes
                    bcc       FRBT50          ; branch if there is no carry
                    inc       <segmnt         ; carry into the high byte
FRBT50              puls      pc,b,a          ; restore the registers and return

* end the current free block. Keep its size if it is the largest so
* far, then clear it. D is preserved
FRBT60              pshs      b,a             ; save the bitmap byte and the count
                    ldd       <segmnt         ; get the high two bytes of the current block size
                    cmpd      <largst         ; compare them with the largest so far
                    bhi       FRBT70          ; branch if this block is larger
                    bne       FRBT80          ; branch if it is smaller
                    ldb       <segmnt+2       ; get the low byte of the current block size
                    cmpb      <largst+2       ; compare it with the largest so far
                    bls       FRBT80          ; branch if this block is no larger
FRBT70              sta       <largst         ; save the high byte as the new largest
                    ldd       <segmnt+1       ; get the low two bytes
                    std       <largst+1       ; save them as well
FRBT80              clr       <segmnt         ; start a new block of no sectors
                    clr       <segmnt+1       ; clear the middle byte
                    clr       <segmnt+2       ; clear the low byte
                    puls      pc,b,a          ; restore the registers and return

* add text to the output line with a space after it. Y points at the
* text, which ends at the character with the high bit set, and is left
* past it. Destroys A. Falls into FRSPAC for the space
FRNAME              lda       ,y              ; get the next character
                    anda      #$7F            ; clear the end of text bit
                    bsr       FROCHR          ; add the character to the line
                    lda       ,y+             ; get the character again with its end bit
                    bpl       FRNAME          ; loop until the last character is done

* add a space to the output line. Destroys A
FRSPAC              lda       #C$SPAC         ; get a space

* add the character in A to the output line. Every register but the
* condition codes is preserved. The length of the line is not checked
FROCHR              pshs      x               ; save the caller value of X
                    ldx       <linpos         ; get the position in the output line
                    sta       ,x+             ; store the character
                    stx       <linpos         ; save the new position
                    puls      pc,x            ; restore X and return

* write the output line with a carriage return at its end and make it
* empty again. An error from the write is ignored
FREOL               pshs      y,x,a           ; save the registers
                    lda       #C$CR           ; get a carriage return
                    bsr       FROCHR          ; end the line with it
                    leax      frlbuf,u        ; point at the start of the line
                    stx       <linpos         ; empty the line for the next user
                    ldy       #dskbuf-frlbuf  ; write no more than the whole buffer
                    lda       #$01            ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,a        ; restore the registers and return

                    pag                       ; start a new page in the listing

* the powers of ten as three byte numbers, one for each digit
Base                fcb       $98,$96,$80     ; ten million
                    fcb       $0f,$42,$40     ; one million
                    fcb       $01,$86,$a0     ; one hundred thousand
                    fcb       $00,$27,$10     ; ten thousand
                    fcb       $00,$03,$e8     ; one thousand
                    fcb       $00,$00,$64     ; one hundred
                    fcb       $00,$00,$0a     ; ten
                    fcb       $00,$00,$01     ; one

* add the three byte number at X to the output line in decimal, with
* commas and without leading zeros. Destroys A. The count on the stack
* runs from 10 to 1 and includes the two comma places, 8 and 4. B and
* X together hold what is left of the number
FRITOA              lda       #10             ; count eight digits and two comma places
                    pshs      y,x,b,a         ; save the registers with the count on top
                    leay      <Base,pcr       ; point at the powers of ten
                    clr       <zersup         ; suppress leading zeros
                    ldb       ,x              ; get the high byte of the number
                    ldx       $01,x           ; get the low two bytes
FRIT10              lda       #-1             ; start one below zero
FRIT20              inca                      ; count one more subtraction
                    exg       d,x             ; bring the low two bytes into D
                    subd      $01,y           ; subtract the low part of the power of ten
                    exg       d,x             ; put the low two bytes back in X
                    sbcb      ,y              ; subtract the high part and the borrow
                    bcc       FRIT20          ; loop until the result goes below zero
                    bsr       FRZSUP          ; add the digit to the line
                    exg       d,x             ; bring the low two bytes into D
                    addd      $01,y           ; add back the last subtraction
                    exg       d,x             ; put the low two bytes back in X
                    adcb      ,y              ; add back the high part and the carry
                    leay      $03,y           ; move to the next lower power of ten
                    dec       ,s              ; count the digit
                    beq       FRIT40          ; branch if that was the last
                    lda       ,s              ; get the count
                    cmpa      #$01            ; is the units digit next
                    bne       FRIT30          ; branch if not
                    sta       <zersup         ; always show the units digit
FRIT30              bita      #$03            ; does a comma belong here
                    bne       FRIT10          ; loop if not
                    dec       ,s              ; count the comma place
                    tst       <zersup         ; has a digit been shown yet
                    beq       FRIT10          ; loop without a comma if not
                    lda       #C$COMA         ; get a comma
                    bsr       FROCHR          ; add it to the line
                    bra       FRIT10          ; go and do the next digit

FRIT40              puls      pc,y,x,b,a      ; restore the registers and return

                    pag                       ; start a new page in the listing

* add the creation date to the output line as YYYY/MM/DD. The time is
* not shown
FRDATE              leax      <DSKBUF+DD.DAT,u ; point at the creation date
                    bsr       FRPNUM          ; add the year with its century
                    bsr       FRDT10          ; add the month then fall in for the day

* add a slash and the byte at X as two digits, or three if it is 100
* or more. X moves past the byte. FRDATE calls this for the month and
* falls into it for the day
FRDT10              lda       #'/             ; get the date separator
                    lbsr      FROCHR          ; add it to the line

                    clr       <zersup         ; suppress a leading zero
                    ldb       ,x+             ; get the month or the day
                    lda       #-1             ; start one below zero
FRPN10              inca                      ; count one more hundred
                    subb      #100            ; take one hundred away
                    bcc       FRPN10          ; loop until the result goes below zero
                    bsr       FRZSUP          ; show the hundreds digit if there is one

* add two digits to the output line. B holds the value less 100, and
* zeros are always shown. The tens digit is found by adding tens until
* the result is no longer negative. Falls into FRZSUP for the units
* digit
FRPN05              lda       #10             ; start one above the largest digit
                    sta       <zersup         ; always show the last two digits
FRPN20              deca                      ; try the next lower tens digit
                    addb      #10             ; add ten back
                    bcc       FRPN20          ; loop until the result is no longer negative
                    bsr       FRZSUP          ; add the tens digit to the line
                    tfr       b,a             ; pass on the units digit

* add the digit in A to the output line, unless it is a leading zero
* and zersup is still zero. Destroys A
FRZSUP              tsta                      ; is the digit zero
                    beq       FRZS10          ; branch if so
                    sta       <zersup         ; stop suppressing zeros
FRZS10              tst       <zersup         ; are zeros still suppressed
                    bne       FRZS20          ; branch if not to show the digit
                    rts                       ; return without showing it

* add the year at X to the output line as four digits. The byte counts
* from 1900 and X moves past it. The century is made as its value less
* 100, which is the form FRPN05 wants
FRPNUM              ldb       ,x+             ; get the year since 1900
                    lda       #$AE            ; start one below 175 which will show as 19
FRPN30              inca                      ; count one more century
                    subb      #100            ; take one hundred years away
                    bcc       FRPN30          ; loop until the result goes below zero
                    pshs      b               ; save the year within the century less one hundred
                    tfr       a,b             ; pass on the century in the same form
                    bsr       FRPN05          ; add the century to the line
                    puls      b               ; get the year within the century
                    bra       FRPN05          ; add its two digits to the line

FRZS20              adda      #'0             ; make the digit a character
                    lbra      FROCHR          ; add it to the line and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
