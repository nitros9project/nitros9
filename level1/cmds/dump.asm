********************************************************************
* Dump - Show file contents in hex
*
* Dump follows the function of the original Microware version but now
* supports large files over 64K, and is free from the problems of garbage
* in wide listings.
*
* In addition it now allows dumping of memory modules and command modules
* in the execution directory.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   6      2002/12/23  Boisy G. Pitre
* Incorporated R. Telkman's additions from 1987, added -d option,
* added defs to conditionally assemble without help or screen size check.
*
*          2003/01/17  Boisy G. Pitre
* Removed -d option.
*
*          2003/01/21  Boisy G. Pitre
* Narrow screen now shows properly, only dumps 16 bits worth of address
* data to make room.
*
*          2003/03/03  Boisy G. Pitre
* Fixed bug where header would be shown even if there was no data in a file.
*
*   7      2003/06/06  Rodney V. Hamilton
* Restored Rubout processing for terminals.
*
*   8      2022/11/21-27  L. Curtis Boyle
* Fixed bug where it will not allow filenames with '-' chars in them to open
* Also shrunk option parsing code & more fully commented source

                    nam       Dump
                    ttl       Show file contents in hex

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Tweakable options
DOSCSIZ             set       1               ; include the screen size check when not zero
DOHELP              set       0               ; include the help message when not zero
BUFSZ               set       80              ; size of the output line buffer which must not exceed 127

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       1
edition             set       8

                    org       0               ; the data area
nonopts             rmb       1               ; not zero once a file or module name has been found
D.Prm               rmb       2               ; the next parameter to read
D.Hdr               rmb       1               ; not zero to leave out the header lines
D.Mem               rmb       1               ; not zero to dump a module in memory instead of a file
                    ifne      DOSCSIZ         ; when the screen size check is included
narrow              rmb       1               ; not zero to use the 32 column layout
                    endc
Mode                rmb       1               ; the access mode for opening files
D.Opn               rmb       1               ; the path to the file being dumped
D.Beg               rmb       2               ; the next byte to dump from a module in memory
D.End               rmb       2               ; the end of the module in memory
AddrMSW             rmb       2               ; the high word of the 32 bit address being shown
AddrLSW             rmb       2               ; the low word of the 32 bit address being shown
D.Len               rmb       2               ; the number of source bytes on each output line
HexPtr              rmb       2               ; where the next hexadecimal digit goes in the line buffer
ASCIIPtr            rmb       2               ; where the next ASCII character goes in the line buffer
Datbuf              rmb       16              ; the source bytes read from the file for one line
Txtbuf              rmb       BUFSZ           ; the buffer where each output line is built
                    rmb       128             ; room for the stack and the parameters
datsz               equ       .               ; the size of the data area

                    mod       length,name,tylg,atrv,start,datsz ; module header

* the module name and edition
name                fcs       /Dump/          ; module name
                    fcb       edition         ; module edition

* the header for the wide layout, used when the screen has room for
* more columns than the headings take. Each line shows a 32 bit
* address, 16 bytes in hexadecimal and the same bytes in ASCII. The
* headings have no carriage return of their own and run on into caret,
* which is also printed alone as an empty line
title               fcc       /Address   0 1  2 3  4 5  6 7  8 9  A B  C D  E F  0 2 4 6 8 A C E/ ; the wide column headings
titlelen            equ       *-title         ; the length of the wide column headings

caret               fcb       C$CR            ; ends the wide headings and also prints a blank line
flund               fcc       /-------- ---- ---- ---- ---- ---- ---- ---- ----  ----------------/ ; the wide underline
                    fcb       C$CR            ; end of the wide underline
                    ifne      DOSCSIZ         ; when the screen size check is included

* the header for the narrow layout, used on a 32 column screen. Each
* line shows the low 16 bits of the address, 8 bytes in hexadecimal
* and the same bytes in ASCII. The headings are two rows printed by a
* single write
short               fcc       /     0 1 2 3 4 5 6 7  0 2 4 6/ ; the first row of narrow headings
                    fcb       C$LF            ; move down to the second row
                    fcc       /Addr 8 9 A B C D E F  8 A C E/ ; the second row of narrow headings
                    fcb       C$CR            ; end of the narrow headings
shund               fcc       /==== +-+-+-+-+-+-+-+- +-+-+-+-/ ; the narrow underline
                    fcb       C$CR            ; end of the narrow underline
                    endc

* the program starts here with X pointing at the parameters and U at
* the data area. Set the default options
start               stx       <D.Prm          ; save the pointer to the parameters
                    clra                      ; zero for the default settings
                    sta       <D.Hdr          ; print the header lines by default
                    sta       <D.Mem          ; dump from a file by default
                    sta       <nonopts        ; no file or module name has been found yet
                    inca                      ; make the read access mode which is also the standard output path
                    sta       <Mode           ; open files for reading by default
                    ifne      DOSCSIZ         ; when the screen size check is included
                    clr       <narrow         ; assume a wide screen

* choose the layout from the width of standard output. If the size is
* not available the wide layout is used. A still holds 1, which is
* both the path number and the value that marks a narrow screen
                    ldb       #SS.ScSiz       ; ask for the screen size
                    os9       I$GetStt        ; get the width of standard output in X
                    bcs       Pass1           ; branch if that failed and stay with the wide layout
                    cmpx      #titlelen+1     ; is the screen wide enough for the wide layout
                    bge       PrePass         ; branch if so
                    sta       <narrow         ; use the narrow layout
PrePass             ldx       <D.Prm          ; point at the parameters again
                    endc

* the first pass handles the options and skips the names. X points at
* the parameters. Several letters may follow one hyphen, and there may
* be several groups of options, before or after the names. Each option
* is overwritten with spaces so that the second pass sees only names
Pass1               lda       ,x+             ; get the next parameter character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Pass1           ; loop if so to skip it
                    cmpa      #C$CR           ; is it the end of the parameters
                    beq       Pass2           ; branch if so to process the names
                    cmpa      #'-             ; does it start an option
                    bne       Pass1           ; loop if not as it belongs to a name

* a hyphen only starts an option at the very beginning of the
* parameters or after a space. Anywhere else it is part of a name
                    pshs      x               ; keep the parameter pointer
                    leax      -1,x            ; step back to the hyphen
                    cmpx      <D.Prm          ; is the hyphen the very first parameter character
                    puls      x               ; recover the parameter pointer and leave the flags alone
                    beq       OptPass0        ; branch if so as nothing comes before it
                    lda       -2,x            ; get the character before the hyphen
                    cmpa      #C$SPAC         ; is it a space
                    bne       Pass1           ; branch if not as the hyphen is inside a name
OptPass0            ldb       #C$SPAC         ; a space to hide the option from the second pass
                    stb       -1,x            ; write it over the hyphen

* process the letters after a hyphen. X points at the next letter and
* B holds a space to write over it
OptPass             lda       ,x+             ; get the next option letter
                    cmpa      #C$SPAC         ; is it the space after this group of options
                    beq       Pass1           ; branch if so to look for more options
                    cmpa      #C$CR           ; is it the end of the parameters
                    beq       Pass2           ; branch if so to process the names
                    anda      #$DF            ; make the option letter upper case
                    stb       -1,x            ; write a space over the option letter
IsItH               cmpa      #'H             ; is it the option to leave out the header
                    bne       IsItM           ; branch if not
                    sta       <D.Hdr          ; turn off the header lines
                    bra       OptPass         ; go on to the next option letter

IsItM               cmpa      #'M             ; is it the option to dump a module in memory
                    bne       IsItX           ; branch if not
                    sta       <D.Mem          ; dump from memory instead of a file
                    bra       OptPass         ; go on to the next option letter

IsItX               cmpa      #'X             ; is it the option to use the execution directory
                    bne       ShowHelp        ; branch if not as the option is unknown
                    lda       <Mode           ; get the access mode
                    ora       #EXEC.          ; add execute access to search the execution directory
                    sta       <Mode           ; save the new access mode
                    bra       OptPass         ; go on to the next option letter

                    ifne      DOHELP          ; when the help message is included

* print the help message on standard error and exit without an error
ShowHelp            leax      HelpMsg,pcr     ; point at the help message
                    lda       #2              ; the standard error path
                    ldy       #HelpLen        ; the length of the help message
                    os9       I$Write         ; print the help message
                    bra       ExitOk          ; exit without an error
                    endc

* the second pass dumps each name in turn. Only names and spaces are
* left in the parameters by now. DumpFile returns X pointing past the
* name it used
Pass2               ldx       <D.Prm          ; go back to the start of the parameters
Pass21              lda       ,x+             ; get the next parameter character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Pass21          ; loop if so to skip it
Pass22              cmpa      #C$CR           ; is it the end of the parameters
                    beq       EndOfL          ; branch if so
                    leax      -1,x            ; step back to the first character of the name
                    sta       <nonopts        ; note that a name has been found
                    bsr       DumpFile        ; dump the file or module
                    bra       Pass21          ; go on to the next name

* at the end of the parameters, dump standard input if no name was
* given. The memory option needs a name, so without one it is treated
* as a bad option
EndOfL              tst       <nonopts        ; was any name found
                    bne       ExitOk          ; branch if so as everything has been dumped
                    tst       <D.Mem          ; was a module in memory asked for
                    bne       ShowHelp        ; branch if so as its name is missing
                    clra                      ; the standard input path
                    bsr       DumpIn          ; dump standard input
                    ifeq      DOHELP          ; when the help message is left out
ShowHelp                                      ; a bad option just exits without a message
                    endc

* exit without an error, or at DoExit with the error code in B
ExitOk              clrb                      ; report no error
DoExit              os9       F$Exit          ; exit with the status in B

* link to the module in memory whose name is at X and dump it. The
* link moves X past the name
mlink               clra                      ; accept a module of any type and language
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; link to the module named at X
                    stu       <D.Beg          ; save the start of the module
                    puls      u               ; recover the data area pointer and leave the flags alone
                    bcc       DumpIn          ; branch if the link worked to dump the module
                    bra       DoExit          ; exit with the link error

* dump one file or module. X points at its name, and on return points
* at the parameters after it. A file that will not open normally is
* tried again as a directory. Any error exits the program
DumpFile            tst       <D.Mem          ; is this a module in memory
                    bne       mlink           ; branch if so to link to it
                    lda       <Mode           ; get the access mode
                    tfr       x,y             ; keep the name pointer in case the open fails
                    os9       I$Open          ; open the file
                    bcc       DumpIn          ; branch if that worked
                    tfr       y,x             ; point at the name again
                    ora       #DIR.           ; add directory access
                    os9       I$Open          ; try to open it as a directory
                    bcs       DoExit          ; branch if that failed too

* dump from the open path in A, or from the module at D.Beg when
* dumping memory. X points at the parameters still to be read. The end
* of the module is worked out in either case but is only used for
* memory
DumpIn              stx       <D.Prm          ; save the pointer to the rest of the parameters
                    sta       <D.Opn          ; save the path number which is not used for a module
                    ldx       <D.Beg          ; point at the module in memory
                    ldd       M$Size,x        ; get the module size
                    leax      d,x             ; point past the end of the module
                    stx       <D.End          ; save the end of the module
                    clra                      ; start the address at zero
                    clrb                      ; clear the low byte as well
                    tfr       d,x             ; clear the high word of the address

* the top of the loop for each output line. X and D hold the 32 bit
* address, with carry set if adding to the low word overflowed. A
* header is printed before every 16 lines unless it is turned off, but
* not when there is nothing left to dump
onpas               std       <AddrLSW        ; save the low word of the address
                    bhs       notbg           ; branch if it did not wrap round
                    leax      1,x             ; carry into the high word
notbg               stx       <AddrMSW        ; save the high word of the address
                    tst       <D.Hdr          ; are the header lines turned off
                    bne       nohed           ; branch if so
                    ifne      DOSCSIZ         ; when the screen size check is included
                    tst       <narrow         ; is this the wide layout
                    beq       flpag           ; branch if so to print a header every 256 bytes
                    aslb                      ; double the low byte to print a header every 128 bytes
                    endc
flpag               tstb                      ; is this line due a header
                    bne       nohed           ; branch if not
                    lbsr      iseof           ; is there anything left to dump
                    bcc       flpag2          ; branch if so to print the header
                    ldx       <D.Prm          ; point at the rest of the parameters
                    rts                       ; return to go on to the next name

* print an empty line, the headings and the underline, and set the
* number of source bytes on each line to suit the layout
flpag2              leax      caret,pcr       ; point at an empty line
                    lbsr      print           ; print it above the header
                    ldb       #16             ; show 16 source bytes on each line
                    leax      title,pcr       ; point at the wide headings
                    leay      flund,pcr       ; point at the wide underline
                    ifne      DOSCSIZ         ; when the screen size check is included
                    tst       <narrow         ; is this the wide layout
                    beq       doprt           ; branch if so
                    ldb       #8              ; show only 8 source bytes on each line
                    leax      short,pcr       ; point at the narrow headings
                    leay      shund,pcr       ; point at the narrow underline
                    endc
doprt               pshs      y               ; keep the underline pointer while the headings print
                    clra                      ; extend the byte count to a word
                    std       <D.Len          ; save the number of source bytes on each line
                    bsr       print           ; print the headings
                    puls      x               ; recover the underline pointer
                    bsr       print           ; print the underline

* set up the output line. The ASCII part starts at offset 50 in the
* wide layout and 22 in the narrow one. The whole buffer is filled
* with spaces, so a short last line still lines up
nohed               leax      Txtbuf,u        ; point at the output line buffer
                    stx       <HexPtr         ; start the hexadecimal part at its beginning
                    ldb       <D.Len+1        ; get the number of source bytes on each line
                    lda       #3              ; allow three characters for each source byte
                    mul                       ; work out the width of the hexadecimal part
                    addd      #2              ; add two more to reach the ASCII part
                    ifne      DOSCSIZ         ; when the screen size check is included
                    tst       <narrow         ; is this the wide layout
                    beq       leayit          ; branch if so
                    subd      #4              ; start the ASCII part four characters sooner
                    endc
leayit              leay      d,x             ; point at the start of the ASCII part
                    sty       <ASCIIPtr       ; save it as the next ASCII position
                    lda       #C$SPAC         ; a space to clear the line buffer with
                    ldb       #BUFSZ-1        ; start at the last byte of the buffer
clbuf               sta       b,x             ; put a space in the buffer
                    decb                      ; step back one byte
                    bpl       clbuf           ; loop until the whole buffer is clear
                    ldb       #AddrMSW        ; offset of the address in the data area
                    ifne      DOSCSIZ         ; when the screen size check is included
                    tst       <narrow         ; is this the wide layout
                    beq       adlop           ; branch if so to show all four bytes
                    incb                      ; skip the first byte of the high word
                    incb                      ; skip the second byte to show only the low word
                    endc

* add the address to the line, as eight digits in the wide layout or
* the low four in the narrow one, then read the source bytes
adlop               lda       b,u             ; get the next byte of the address
                    lbsr      onbyt           ; add it to the line as two digits
                    incb                      ; step to the next byte of the address
                    cmpb      #AddrMSW+4      ; has the whole address been added
                    bne       adlop           ; loop if not
                    ldx       <HexPtr         ; get the next hexadecimal position
                    leax      1,x             ; leave a space after the address
                    stx       <HexPtr         ; save the new position
                    bsr       readi           ; get the source bytes for this line
                    bcs       eofck           ; branch if there are none or the read failed

* add the source bytes to the line in pairs. X points at the next byte
* and B holds the number left. The wide layout has a space between
* pairs
onlin               lbsr      onchr           ; add a source byte to both parts of the line
                    decb                      ; count the byte
                    ble       enlin           ; branch if that was the last one
                    lbsr      onchr           ; add the second byte of the pair
                    decb                      ; count the byte
                    ble       enlin           ; branch if that was the last one
                    ifne      DOSCSIZ         ; when the screen size check is included
                    tst       <narrow         ; is this the narrow layout
                    bne       onlin           ; loop if so without a space between pairs
                    endc
                    lda       #C$SPAC         ; a space to separate the pairs
                    lbsr      savec           ; add it to the hexadecimal part
                    bra       onlin           ; go on to the next pair

* end the line after the last ASCII character, print it, and move the
* address on to the next line
enlin               lda       #C$CR           ; a carriage return to end the line
                    ldx       <ASCIIPtr       ; get the position after the last ASCII character
                    sta       ,x              ; end the line there
                    leax      Txtbuf,u        ; point at the start of the line
                    bsr       print           ; print the line
                    ldd       <AddrLSW        ; get the low word of the address
                    ldx       <AddrMSW        ; get the high word of the address
                    addd      <D.Len          ; move on by the number of bytes on a line
                    lbra      onpas           ; start the next line with any carry still set

* print the text at X on standard output, up to a carriage return or
* the size of the line buffer. An error exits the program. Changes A
* and Y
print               ldy       #BUFSZ          ; the most characters to print
                    lda       #1              ; the standard output path
                    os9       I$WritLn        ; print up to the carriage return
                    lbcs      DoExit          ; branch if that failed
                    rts                       ; return to the caller

* get the source bytes for the next output line. Returns X pointing at
* the bytes and their number in B, which is less than a full line at
* the end. On an error returns carry set and the code in B
readi               ldy       <D.Len          ; get the number of source bytes on each line
                    clrb                      ; clear the count in case the read fails
                    tst       <D.Mem          ; is this a module in memory
                    bne       redad           ; branch if so
                    leax      Datbuf,u        ; point at the source byte buffer
                    lda       <D.Opn          ; get the path to read from
                    os9       I$Read          ; read enough bytes for one line
                    bcs       reded           ; branch if that failed with the error in B
                    tfr       y,d             ; return the number of bytes read in B
reded               rts                       ; return to the caller

* get the next bytes of a module in memory, where they are used in
* place instead of being copied. Returns the same as readi
redad               bsr       iseofm          ; get the number of bytes left in the module
                    bcc       setct           ; branch if there are any
                    rts                       ; return the end of file error

setct               subd      <D.Len          ; is there a full line left
                    bcs       redof           ; branch if not to use what is left
                    clra                      ; nothing to add to a full line
                    clrb                      ; clear the low byte as well
redof               addd      <D.Len          ; get the number of bytes for this line
                    clr       -1,s            ; clear carry to report success without changing D
                    leay      d,x             ; point past the bytes for this line
                    sty       <D.Beg          ; save where the next line starts
                    rts                       ; return to the caller

* handle an error from readi. At the end of the file return carry set,
* B clear and X pointing at the rest of the parameters. Any other
* error exits the program
eofck               cmpb      #E$EOF          ; is it the end of the file
                    orcc      #Carry          ; set carry and leave the zero flag alone
                    lbne      DoExit          ; branch if it was any other error
                    clrb                      ; clear the end of file error
                    ldx       <D.Prm          ; point at the rest of the parameters
                    rts                       ; return to go on to the next name

* test for the end of the file or module. Returns carry set and the
* end of file error in B if there is nothing left. Any other error
* from the test is ignored and left for the next read to report
iseof               tst       <D.Mem          ; is this a module in memory
                    bne       iseofm          ; branch if so
                    lda       <D.Opn          ; get the path to the file
                    ldb       #SS.EOF         ; ask whether the file is at its end
                    os9       I$GetStt        ; test for the end of the file
                    cmpb      #E$EOF          ; is the file at its end
                    beq       iseofex         ; branch if so
                    clrb                      ; clear carry to report more to come
iseofok             rts                       ; return to the caller

iseofex             orcc      #Carry          ; set carry to report an error
                    ldb       #E$EOF          ; the end of file error
                    rts                       ; return to the caller

* test for the end of the module in memory. Returns the number of
* bytes left in D and X pointing at the next one, or carry set and the
* end of file error in B if there are none
iseofm              ldd       <D.End          ; get the end of the module
                    ldx       <D.Beg          ; point at the next byte to dump
                    subd      <D.Beg          ; work out the number of bytes left
                    beq       iseofex         ; branch if there are none
                    andcc     #^Carry         ; clear carry to report more to come
                    rts                       ; return to the caller

* add the low nibble of A to the hexadecimal part of the line as one
* digit. Changes A
onibl               anda      #$0F            ; keep only the low nibble
                    cmpa      #9              ; is it a decimal digit
                    bls       nocom           ; branch if so
                    adda      #7              ; skip the characters between 9 and A
nocom               adda      #'0             ; make it an ASCII digit

* add the character in A to the hexadecimal part of the line. Keeps
* every register
savec               pshs      x               ; save the source pointer
                    ldx       <HexPtr         ; get the next hexadecimal position
                    sta       ,x+             ; add the character to the line
                    stx       <HexPtr         ; save the new position
                    puls      x,pc            ; recover the source pointer and return

* add the source byte at X to both parts of the line. A byte that is
* not printable once its high bit is ignored shows as a full stop.
* Returns X pointing at the next byte and keeps B
onchr               lda       ,x+             ; get the next source byte
                    bsr       onbyt           ; add it to the line as two digits
                    pshs      x,a             ; save the source pointer and the byte
                    anda      #$7F            ; ignore the high bit
                    cmpa      #C$SPAC         ; is it a control character
                    blo       cntrl           ; branch if so
                    cmpa      #$7F            ; is it a printable character
                    blo       savet           ; branch if so to show it as it is
cntrl               lda       #'.             ; show a full stop instead
savet               ldx       <ASCIIPtr       ; get the next ASCII position
                    sta       ,x+             ; add the character to the line
                    stx       <ASCIIPtr       ; save the new position
                    puls      a,x,pc          ; recover the byte and source pointer and return

* add the byte in A to the hexadecimal part of the line as two digits.
* Keeps every register
onbyt               pshs      a               ; save the byte
                    lsra                      ; start moving the high nibble down
                    lsra                      ; shift it a second time
                    lsra                      ; shift it a third time
                    lsra                      ; leave the high nibble in the low four bits
                    bsr       onibl           ; add the digit for the high nibble
                    lda       ,s              ; get the byte again
                    bsr       onibl           ; add the digit for the low nibble
                    puls      a,pc            ; recover the byte and return

                    ifne      DOHELP          ; when the help message is included

* the help message
HelpMsg             fcc       "Use: Dump [opts] [<path>] [opts]" ; the command syntax
                    fcb       C$CR,C$LF       ; end of the syntax line
                    fcc       "  -h = no header" ; the option to leave out the header
                    fcb       C$CR,C$LF       ; end of the option line
                    fcc       "  -m = module in memory" ; the option to dump a module in memory
                    fcb       C$CR,C$LF       ; end of the option line
                    fcc       "  -x = file in exec dir" ; the option to use the execution directory
                    fcb       C$CR,C$LF       ; end of the option line
HelpLen             equ       *-HelpMsg       ; the length of the help message
                    endc

                    emod                      ; module CRC
length              equ       *               ; the end of the module
                    end                       ; end of the source
