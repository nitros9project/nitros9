                    nam       Modem
                    ttl       Modem Command/Response Utility

********************************************************************
* Modem - Modem Response Handler
* Will evolve into a full AT command issuer and response parser.
*

* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*          2025/07/13  R Taylor
* Added -R option to reset the FIFO
*
*          2025/12/23  R Taylor
* Added -L option to specify # of lines to read from device
*
*          2026/02/25  R Taylor
* Added delay before closing modem device after last string char is sent
*
*          2026/04/12  R Taylor
* Test: Changed command to read-only from /device
* Use Echo >/dev for writing

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       8

* Here are some tweakable options
STACKSZ             set       256             ; the stack size to allow for in bytes
PARMSZ              set       256             ; the parameter size to allow for in bytes

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
path                rmb       1               ; the path of the device
cfgpath             rmb       1               ; not used
param               rmb       2               ; where the next word of the parameters starts
d.linestoread       rmb       1               ; the number of lines to read as set by the options
linestoread         rmb       1               ; the lines still to read
d.ptr               rmb       2               ; the start of the buffer
d.size              rmb       2               ; the size of the buffer which is not used
timeout             rmb       1               ; the periods still to wait
d.timeout           rmb       1               ; the periods to wait as set by the options or zero for ever
d.time1             rmb       6               ; not used
d.time2             rmb       6               ; not used
d.buff              rmb       128             ; a line of names from standard input
d.pathname          rmb       128             ; not used
d.buffer            rmb       2496            ; the buffer at its smallest
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Modem/         ; the module name
                    fcb       edition         ; the edition number

* text. Only do.string uses the first two, and nothing uses the last
devicestr           fcs       "/wz"           ; the device that do.string writes to
crlf                fcb       13,10,0         ; the end of a line for the modem
aliasdir            fcs       "/dd/sys/modem.conf" ; the name of a settings file

* the start of the program. On entry U is the start of the data area,
* X and S are its end and the start of the parameters, Y is the end of
* the parameters and D is their size. The least is one byte, for a
* carriage return
start               subd      #$0001          ; one byte is just the carriage return
                    lbeq      Exit            ; branch if there are no parameters

                    ldb       #1              ; read one line
                    stb       <d.linestoread  ; unless an option says otherwise
                    ldb       #1              ; wait for one period
                    stb       <d.timeout      ; unless an option says otherwise
                    leay      d.buffer,u      ; point at the buffer
                    stx       <param          ; save where the parameters start
                    tfr       s,d             ; take the end of the data area
                    pshs      y               ; save the start of the buffer
                    subd      ,s++            ; get the room between the two
                    subd      #STACKSZ+PARMSZ ; leave space for the stack
                    std       <d.size         ; save the size of the buffer
                    leay      d.buffer,u      ; point at the buffer again
                    sty       <d.ptr          ; save where it starts
                    bra       do.opts         ; take the options

* skip double quotes. X points at the text. On return A is the first
* other character and X points at it. Nothing calls this
quote               lda       ,x+             ; get a character
                    cmpa      #'"             ; is it a double quote
                    beq       quote           ; branch if so to skip it
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip spaces. X points at the text. On return A is the first
* character that is not a space and X points at it
space               lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       space           ; branch if so to skip it
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip a word. X points at the text. On return A is the space or the
* carriage return after the word and X points at it. Nothing calls
* this
nonspace            lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       nospacex        ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    bne       nonspace        ; branch if not to skip it
nospacex            leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* take the next word of the parameters. It is an option if it starts
* with a dash and the name of a device if not
do.opts             ldx       <param          ; point at the next word
do.opts2            lbsr      space           ; skip the spaces before it
                    stx       <param          ; save where it starts

                    cmpa      #$00            ; is it a null
                    lbeq      Exit            ; branch if so as all is done

                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      Exit            ; branch if so as all is done

                    cmpa      #'-             ; is it an option
                    lbne      do.readfile     ; branch if not to read the device

                    leax      1,x             ; step past the dash
                    lda       ,x+             ; get the letter after it
                    anda      #$DF            ; make it upper case
                    cmpa      #'L             ; is it the option for the number of lines
                    beq       do.l            ; branch if so
                    cmpa      #'W             ; is it the option to wait for ever
                    beq       do.w            ; branch if so
                    cmpa      #'T             ; is it the option for the time to wait
                    beq       do.t            ; branch if so
                    cmpa      #'R             ; is it the option to reset the buffers
                    beq       do.reset        ; branch if so
                    cmpa      #'Z             ; is it the option to take names from standard input
                    lbeq      do.z            ; branch if so
                    ldb       #E$IllArg       ; the option is not known
                    lbra      Error           ; leave with the error

* the option to wait for ever for the first character
do.w                clr       <d.timeout      ; zero stands for no limit
                    bra       do.opts2        ; take the next word

* the option for the time to wait. The unit is the time that 4096
* looks at the device take, so it depends on the speed of the machine
do.t                lbsr      ASC2Int         ; get the number
                    stb       <d.timeout      ; save it
                    bra       do.opts2        ; take the next word

* the option for the number of lines, which counts only when there is
* no limit on the time
do.l                lbsr      ASC2Int         ; get the number
                    tstb                      ; is it zero
                    bne       do.l1           ; branch if not
                    ldb       #1              ; read at least one line
do.l1               stb       <d.linestoread  ; save it
                    bra       do.opts2        ; take the next word

* the option to reset the first in first out buffers of the WizFi360.
* It sets the reset bit for a moment and leaves the resets of the chip
* and the serial port as they are
do.reset            lda       WizFi.Base+WizFi_ResetReg ; get the reset register
                    anda      #WizFi.ChipRst|WizFi.FifoRst|WizFi.UartRst ; keep the three reset bits
                    ora       #WizFi.FifoRst  ; set the one for the buffers
                    sta       WizFi.Base+WizFi_ResetReg ; start the reset
                    exg       a,a             ; wait a little
                    exg       a,a             ; wait a little more
                    anda      #^WizFi.FifoRst ; clear the bit
                    sta       WizFi.Base+WizFi_ResetReg ; end the reset
                    bra       do.opts2        ; take the next word

* send a string to the modem, then a carriage return and a line feed.
* X points at the double quote before the string. A second double
* quote, a null or a carriage return ends it. Two double quotes stand
* for one, and a backslash takes the next character as it is. Nothing
* branches here now, as echo does this job
do.string           leax      1,x             ; step past the double quote
                    pshs      x               ; save the pointer to the string
                    leax      devicestr,pcr   ; point at the device name
                    lda       #WRITE.         ; the device is only written
                    os9       I$Open          ; open it
                    lbcs      read.ex         ; branch if that failed
                    sta       <path           ; save its path
                    puls      x               ; point at the string
do.sw               ldd       ,x              ; get the next two characters
                    cmpd      #'"*256+'"      ; are they two double quotes
                    beq       do.esc          ; branch if so to send one
                    cmpa      #'"             ; is it the end of the string
                    beq       do.sx           ; branch if so
                    cmpa      #$00            ; is it a null
                    lbeq      do.sx           ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      do.sx           ; branch if so
                    cmpa      #'\             ; is it a backslash
                    bne       do.chr          ; branch if not
do.esc              leax      1,x             ; step to the character after it
do.chr              ldy       #1              ; send one character
                    lda       <path           ; get the path of the device
                    os9       I$Write         ; send it
                    lbcs      read.ex         ; branch if that failed
                    leax      1,x             ; point at the next character
                    bra       do.sw           ; go on with it

do.sx               leax      crlf,pcr        ; point at the end of a line
                    ldy       #2              ; send both characters of it
                    lda       <path           ; get the path of the device
                    os9       I$Write         ; send them
                    lbcs      read.ex         ; branch if that failed
                    ldx       #0              ; count 65536 times
do.delay            mul                       ; use up some time
                    leax      -1,x            ; count down
                    bne       do.delay        ; branch if there is more time to wait
                    lda       <path           ; get the path of the device
                    os9       I$Close         ; close it
                    lbra      Exit            ; leave the program

* read from the device named in the parameters and show what comes.
* This ends with a jump to do.opts and not with a return, and the name
* always comes from the parameters, so it is of no use to do.z
do.readfile         lbsr      space           ; skip the spaces before the name
                    ldb       <d.timeout      ; get the time to wait
                    stb       <timeout        ; start with all of it
                    ldb       <d.linestoread  ; get the number of lines
                    stb       <linestoread    ; start with all of them
                    ldx       <param          ; point at the name
                    lda       #READ.          ; the device is only read
                    os9       I$Open          ; open it
                    lbcs      read.ex         ; branch if that failed
                    sta       <path           ; save its path
                    stx       <param          ; save where the next word starts
do.readfile2        bsr       do.listen       ; show what comes from it
                    lbcs      Error           ; branch if that failed
                    lda       <path           ; get the path of the device
                    os9       I$Close         ; close it
                    lbra      do.opts         ; take the next word

* show what comes from the device. With no limit on the time this
* waits for the first character, and ends after the number of lines
* asked for or after 256 empty periods. wizlog1 waits in this way for
* the line that announces a connection. With a limit it goes on until
* that many periods were empty, with no count of the lines. A
* character starts a new period but does not give back the empty ones.
* On return carry is set with an error code in B if a read or a write
* failed
do.listen           tst       <timeout        ; is there a limit on the time
                    bne       do.gather       ; branch if so
                    lda       <path           ; get the path of the device
                    ldb       #SS.Ready       ; ask if there is a character
                    pshs      x               ; save the register
                    os9       I$GetStt        ; look at the device
                    puls      x               ; get the register back
                    bcs       do.listen       ; branch if there is nothing yet
                    bra       d@              ; go and read it
do.gather           ldx       #4096           ; look this many times in a period
l@                  lda       <path           ; get the path of the device
                    ldb       #SS.Ready       ; ask if there is a character
                    pshs      x               ; save the counter
                    os9       I$GetStt        ; look at the device
                    puls      x               ; get the counter back
                    bcc       d@              ; branch if there is one
rfdel               leax      -1,x            ; count down the looks
                    bne       l@              ; branch if there are more in this period
                    dec       <timeout        ; count down the periods
                    bne       do.gather       ; branch if there are more
                    clrb                      ; nothing more came and that is no error
                    bra       read.ex         ; return to the caller
d@                  lda       <path           ; get the path of the device
                    ldy       #1              ; read one character
                    ldx       <d.ptr          ; point at the buffer
                    os9       I$Read          ; read it
                    bcs       read.ex         ; branch if that failed
                    ldy       #1              ; write one character
                    lda       #1              ; write to standard output
                    ldx       <d.ptr          ; point at the buffer
                    os9       I$Write         ; write it
                    bcs       read.ex         ; branch if that failed
                    tst       <d.timeout      ; is there a limit on the time
                    bne       do.gather       ; branch if so as the lines do not count
                    lda       ,x              ; get the character
                    cmpa      #C$LF           ; is it the end of a line
                    bne       do.gather       ; branch if not
                    dec       <linestoread    ; count down the lines
                    bne       do.gather       ; branch if there are more to read
                    clrb                      ; all the lines have come
read.ex             rts                       ; return to the caller

* close the file at its end. Nothing branches here
chk.err             cmpb      #E$EOF          ; was it just the end of the file
                    bne       read.ex         ; branch if not to return the error

                    lda       <path           ; get the path of the file
                    os9       I$Close         ; close it
                    rts                       ; return to the caller

* leave the program. The byte $21 is the opcode of brn, which takes
* the clrb after it as its offset, so the error code in B is kept
Error               coma                      ; set carry to show an error
                    fcb       $21             ; skip the next instruction
Exit                clrb                      ; there was no error
                    os9       F$Exit          ; leave the program

* read the devices named on standard input, one to a line. A line that
* starts with an asterisk is a comment. An empty line or the end of
* the file stops it. This does not work, as do.readfile takes the name
* from param, which still points at the option
do.z                leax      d.buff,u        ; point at the line buffer
                    ldy       #127            ; leave a byte of it unused
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; read a line
                    bcc       do.z2           ; branch if there was one
                    cmpb      #E$EOF          ; was it the end of the file
                    beq       Exit            ; branch if so as all are done
                    bra       Error           ; leave with the error

do.z2               lda       ,x              ; get the first character of the line
                    cmpa      #'*             ; is the line a comment
                    beq       do.z            ; branch if so to read the next one
                    lbsr      space           ; skip the spaces before the name
                    cmpa      #C$CR           ; is the line empty
                    beq       Exit            ; branch if so as all are done
                    pshs      x               ; save the pointer to the name
                    lbsr      do.readfile     ; read the device
                    puls      x               ; drop the pointer
                    bcc       do.z            ; read the next line if that worked
                    bra       Error           ; leave with the error

* get the decimal number at X in B. X ends past the character after
* the number, even if that is the carriage return at the end of the
* parameters. Only the low byte of a number above 255 is kept, and A
* is that character less the digit zero
ASC2Int             clrb                      ; start with zero
shgn10              lda       ,x+             ; get a character
                    suba      #'0             ; make a digit of it
                    cmpa      #9              ; is it a digit
                    bhi       shgn20          ; branch if not as the number has ended
                    pshs      a               ; save the digit
                    lda       #10             ; ten times
                    mul                       ; what there is so far
                    addb      ,s+             ; add the digit
                    bcc       shgn10          ; go on unless the sum is too large
shgn20              rts                       ; return with the number

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
