********************************************************************
* Date - Print Date/Time
*
* Greetings;                                     September 25, 1996
*
* This 'Date' module, date5, has been expanded a wee bit to
* make it smart enough to handle dates to the year 2099.
*
* In order to have it do it in a math conversion, I would have had to
* make the 8 bit math it does into 16 bit, and there aren't enough
* registers in the 6809 to pull that off in a reasonable code size.
* So it still does 8 bit math, but only has a 1900-2099 year total
* range.  This is more than the recently converted clock for the Disto
* 4n1 I just uploaded, as that clock now has a range from 1980 to 2079.
* A simple subtraction determines if it prints a leading 20, and the
* contents of the register after the subtraction, or it reloads the
* string pointer to point at 19 and reloads the year register to get
* the year 00-99 to print.
*
* This contains no 6309 specific code, so Nitros9 and a 6309 cpu
* are not required to use it, box stock is fine.
*
* Gene Heskett, <gene_heskett@wvlink.mpl.com>
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      1996/09/25  Gene Heskett
* Made Y2K compliant.
*
*   6      1999/05/07  Boisy G. Pitre
* Made compliant with 1900-2155.
*
*   7      2003/01/14  Boisy G. Pitre
* New option is now -t, code compacted a bit.
*
*   8      2004/06/07  Rodney V. Hamilton
* Compacted date conversion and printing.

                    nam       Date
                    ttl       Print Date/Time

                    ifp1
                    use       defsfile
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       8

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
sysyear             rmb       1               ; the year since 1900
sysmonth            rmb       1               ; the month
sysday              rmb       1               ; the day of the month
syshour             rmb       1               ; the hour
sysmin              rmb       1               ; the minute
syssec              rmb       1               ; the second
bufptr              rmb       2               ; where the line to print starts
buffer              rmb       40              ; the line to print
                    rmb       400             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Date/          ; module name
                    fcb       edition         ; edition number

MonTable            fcs       '???'           ; shown when the month is not valid
                    fcs       'January'       ; month 1
                    fcs       'February'      ; month 2
                    fcs       'March'         ; month 3
                    fcs       'April'         ; month 4
                    fcs       'May'           ; month 5
                    fcs       'June'          ; month 6
                    fcs       'July'          ; month 7
                    fcs       'August'        ; month 8
                    fcs       'September'     ; month 9
                    fcs       'October'       ; month 10
                    fcs       'November'      ; month 11
                    fcs       'December'      ; month 12

start               pshs      x               ; save the start of the command line
                    leax      sysyear,u       ; point at the six bytes for the date and time
                    leau      buffer,u        ; U is the next free place in the line from here on
                    stu       <bufptr         ; save where the line starts
                    os9       F$Time          ; get the date and time
                    bsr       Add2Buff        ; put the date in the line
                    ldd       [,s++]          ; get the first two characters of the command line
                    andb      #$DF            ; make the option letter upper case
                    cmpd      #'-*256+'T      ; is it the time option
                    bne       PrBuff          ; print only the date if not
                    ldd       #C$SPAC*256+C$SPAC ; get two spaces
                    std       ,u++            ; to separate the time from the date
                    bsr       DoTime          ; add the time to the line
PrBuff              lda       #C$CR           ; get a carriage return
                    sta       ,u+             ; to end the line
                    lda       #1              ; to standard output
                    ldx       <bufptr         ; point at the start of the line
                    ldy       #40             ; most the line can be
                    os9       I$WritLn        ; print the line
                    bcs       Exit            ; exit with the error if that failed
                    clrb                      ; no error
Exit                os9       F$Exit          ; exit with the error code

DoTime              ldb       <syshour        ; get the hour
                    bsr       Byte2ASC        ; add it to the line
                    ldb       <sysmin         ; get the minute
                    bsr       AddColonByte    ; add it after a colon
                    ldb       <syssec         ; get the second and add it the same way
AddColonByte        lda       #':             ; get a colon
                    sta       ,u+             ; put it before the number
                    bra       Byte2ASC        ; add the number and return

Add2Buff            leay      >MonTable,pcr   ; point at the invalid month text before january
                    ldb       <sysmonth       ; get the month
                    beq       AddMonth        ; zero is not a valid month
                    cmpb      #12             ; check it against december
                    bhi       AddMonth        ; anything later is not valid
SkipMonthLoop       lda       ,y+             ; get the next character of this name
                    bpl       SkipMonthLoop   ; loop until the last one which has its high bit set
                    decb                      ; count off one name
                    bne       SkipMonthLoop   ; skip the next name if the month is further on
AddMonth            bsr       PrtStrng        ; add the month name and a space
                    ldb       <sysday         ; get the day
                    bsr       Byte2ASC        ; add it to the line
                    ldd       #C$COMA*256+C$SPAC ; get a comma and a space
                    std       ,u++            ; add them to the line
                    lda       <sysyear        ; get the year since 1900
                    ldb       #19-1           ; start one century early as the loop adds one first
CntyLp              incb                      ; move on a century
                    suba      #100            ; take its hundred years off
                    bhs       CntyLp          ; loop until there are none left to take
                    adda      #100            ; put back the hundred taken too many
                    pshs      a               ; save the year within the century
                    bsr       Byte2ASC        ; add the century to the line
                    puls      b               ; recover the year and fall through to add it

* add B to the line as two decimal digits
* there is no hundreds digit to do as the values are 00 to 99
Byte2ASC            lda       #'0-1           ; start one below the digit zero
Tens                inca                      ; move on to the next tens digit
                    subb      #10             ; take ten off the number
                    bcc       Tens            ; loop until it goes below zero
                    sta       ,u+             ; add the tens digit to the line
                    addb      #'0+10          ; put back the ten and make the rest a digit
                    stb       ,u+             ; add the ones digit to the line
                    rts                       ; return

*  *  *  *  *  *  *  *  *  *  *
* add a string to the line clearing the high bit that ends it then add a space
PrtStrng            lda       ,y              ; get the next character
                    anda      #$7F            ; clear the high bit that marks the last one
                    sta       ,u+             ; add it to the line
                    lda       ,y+             ; get it again with its high bit
                    bpl       PrtStrng        ; loop until the last character is done
                    lda       #C$SPAC         ; get a space
                    sta       ,u+             ; add it after the text
                    rts                       ; return

*  *  *  *  *  *  *  *  *  *  *
* all done here folks
                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source

