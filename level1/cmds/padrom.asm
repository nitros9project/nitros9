********************************************************************
* PadROM - ROM padding utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/09/06  Boisy G. Pitre
* Started.

                    nam       PadROM
                    ttl       ROM padding utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Here are some tweakable options
DOHELP              set       0               ; 1 includes the help text and 0 leaves it out
STACKSZ             set       128             ; the stack size to allow for in bytes
PARMSZ              set       256             ; the parameter size to allow for in bytes

* Module header definitions
tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
parmptr             rmb       2               ; where the parameters start
filecnt             rmb       1               ; the number of names in the parameters
hexcnt              rmb       1               ; the number of digits found
hexvalue            rmb       2               ; the value of a hexadecimal number and so the size to pad to
openmode            rmb       1               ; the mode to open the files in
openpath            rmb       1               ; the path of the file
filesize            rmb       2               ; the size of the file
gota                rmb       1               ; not used
gotb                rmb       1               ; not used
padbyte             rmb       1               ; the byte to pad with
padpage             rmb       256             ; a page of that byte
cleartop            equ       .               ; everything before this is cleared at the start
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /PadROM/        ; the module name
                    fcb       edition         ; the edition number

* the help text is still the one of ngu, from which this program was
* made
                    ifne      DOHELP          ; only with the help text
HlpMsg              fcb       C$LF            ; start with an empty line
                    fcc       /Use: NGU [<opts>] <path> [<path>] [<opts>]/ ; how to use it
                    fcb       C$LF            ; go to the next line
                    fcc       /   -a    option 1/ ; the a option of ngu
                    fcb       C$LF            ; go to the next line
                    fcc       /   -b    option 2/ ; the b option of ngu
                    fcb       C$LF            ; go to the next line
                    fcc       /   -c=f  option 3/ ; the c option of ngu
                    fcb       C$LF            ; leave a line empty
CR                  fcb       C$CR            ; end of the text
HlpMsgL             equ       *-HlpMsg        ; the length of the help text
                    endc
BadSize             fcc       /padrom only pads up to $FFFF bytes/ ; shown for a file that is too large
                    fcb       C$CR            ; end of the line
BadSizeL            equ       *-BadSize       ; its length
BadPad              fcc       /file size exceeds pad size/ ; shown for a file above the size to pad to
                    fcb       C$CR            ; end of the line
BadPadL             equ       *-BadPad        ; its length
UnkOpt              fcc       /unknown option: / ; the text before an unknown option
UnkOptL             equ       *-UnkOpt        ; its length

* the start of the program. On entry U is the start of the data area,
* X and S are its end and the start of the parameters, Y is the end of
* the parameters and D is their size. DP is the page of U, and
* interrupts are on. First clear the variables up to cleartop
start               subd      #$0001          ; one byte is just the carriage return
                    lbeq      ShowHelp        ; branch if there are no parameters

                    pshs      u,x             ; save the registers
                    leax      cleartop,u      ; point at the end of what is cleared
                    ifne      H6309           ; only on a 6309
                    subr      u,x             ; get the number of bytes
                    tfr       x,w             ; use it as the count
                    clr       ,-s             ; put a zero on the stack
                    tfm       s,u+            ; copy it over all of them
                    leas      1,s             ; drop the zero
                    else
                    pshs      x               ; save the end
clrnxt              clr       ,u+             ; clear a byte
                    cmpu      ,s              ; was it the last one
                    bne       clrnxt          ; branch if not
                    leas      2,s             ; drop the end
                    endc
                    puls      x,u             ; restore the registers

InitVars            stx       <parmptr        ; save where the parameters start
                    lda       #UPDAT.         ; read and write the files
                    sta       <openmode       ; unless an option says otherwise
                    lda       #$FF            ; pad with $FF
                    sta       <padbyte        ; unless an option says otherwise

* the first pass over the parameters takes the options and puts nulls
* over them, so the second pass finds only the size and the names. X
* points at a character that is not a space
GetChar             lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       DoPadROM        ; branch if so to do the work
                    cmpa      #'-             ; does an option start here
                    beq       GetDash         ; branch if so
                    inc       <filecnt        ; count the size or a name
                    lbsr      SkipNSpc        ; skip it
ChkDash             lbsr      SkipSpcs        ; skip the spaces after it
                    bra       GetChar         ; look at the next word

* take the options after a dash. There can be more than one
GetDash             clr       -1,x            ; put a null over the dash
GetDash2            ldd       ,x+             ; get the letter and the character after it
                    ora       #$20            ; make the letter lower case
IsItX               cmpa      #'x             ; is it the option for files that can be run
                    bne       IsItC           ; branch if not
                    lda       #EXEC.+UPDAT.   ; open them with that attribute as well
                    sta       <openmode       ; save the mode
                    bra       FixCmdLn        ; put a null over it

IsItC               cmpa      #'c             ; is it the option for the byte to pad with
                    bne       BadOpt          ; branch if not
                    cmpb      #'=             ; does an equals sign follow
                    lbne      ShowHelp        ; branch if not to leave
                    clr       -$01,x          ; put a null over the letter
                    clr       ,x+             ; put a null over the equals sign
                    lbsr      Hex2Int         ; get the number
                    lda       <hexvalue+1     ; get its low byte
                    sta       <padbyte        ; pad with that
                    lda       ,x              ; get the character after it
                    cmpa      #C$SPAC         ; is it a space
                    beq       ChkDash         ; branch if so to look at the next word
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ChkDash         ; branch if so
                    lbra      ShowHelp        ; anything else is wrong

* go on after an option with no value
FixCmdLn            clr       -$01,x          ; put a null over the letter
                    cmpb      #'0             ; can the next character be an option
                    blt       ChkDash         ; branch if not to look at the next word
                    bra       GetDash         ; take it as an option

* show an unknown option. A is the option in lower case
BadOpt              leax      UnkOpt,pcr      ; point at the text before it
                    ldy       #UnkOptL        ; get its length
                    ldb       #C$CR           ; put a carriage return after the option
                    pshs      d               ; put both on the stack
                    lda       #$02            ; write to standard error
                    os9       I$Write         ; write the text
                    leax      ,s              ; point at the option
                    os9       I$WritLn        ; write it and end the line
                    puls      d               ; drop the two
                    lbra      ShowHelp        ; leave the program

* the second pass. Fill a page with the byte to pad with, then get the
* size, which is the first word, and pad each file after it. The
* options are nulls now, which SkipSpcs skips like spaces
DoPadROM            clrb                      ; count 256 bytes
                    lda       <padbyte        ; get the byte to pad with
                    leax      padpage,u       ; point at the page
fillpage            sta       ,x+             ; fill a byte
                    decb                      ; count down
                    bne       fillpage        ; branch if there are more

                    ldx       <parmptr        ; point at the parameters
                    lbsr      SkipSpcs        ; skip the spaces and nulls
                    lbsr      Hex2Int         ; get the size to pad to
                    dec       <filecnt        ; leave it out of the count of names
                    lbeq      ShowHelp        ; branch if there are no files
DoLoop              lbsr      SkipSpcs        ; skip the spaces and nulls
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ExitOk          ; branch if so as all are done
                    pshs      x               ; save the pointer to the name
                    bsr       ProcFile        ; pad the file
                    puls      x               ; point at the name again
                    lbsr      SkipNSpc        ; skip the name
                    bra       DoLoop          ; go on to the next one

* pad one file. X points at its name, with no spaces in front, and can
* have any value on return. The program ends if there is an error. The
* first write is left over from ngu. It takes the mode for a path
* number, so it fails unless that path is open
ProcFile            lda       <openmode       ; get the mode to open it in
                    ldy       #256            ; the size of a page
                    os9       I$Write         ; write to a path that should not be open
                    os9       I$Open          ; open the file
                    bcs       Exit            ; branch if that failed
                    sta       <openpath       ; save its path
                    ldb       #SS.Size        ; ask for the size of the file
                    pshs      u,x             ; save the registers
                    os9       I$GetStt        ; get it in X and U
                    stu       <filesize       ; save the low half
                    bcs       Exit            ; branch if that failed
                    cmpx      #0              ; is the high half zero
                    bne       toobig          ; branch if not
                    lda       <openpath       ; get the path of the file
                    os9       I$Seek          ; go to its end
                    bcs       Exit            ; branch if that failed
                    puls      x,u             ; restore the registers

* write whole pages and then what is left. D is the number of bytes to
* add, so its high byte is the number of pages
                    ldd       <hexvalue       ; get the size to pad to
                    subd      <filesize       ; take away the size of the file
                    bcs       padbad          ; branch if the file is larger
                    pshs      d               ; save the number of bytes to write
                    lda       <openpath       ; get the path of the file
                    leax      padpage,u       ; point at the page to pad with
                    tst       ,s              ; are there whole pages to write
                    beq       cont2           ; branch if not
                    ldy       #256            ; write a page
cont                os9       I$Write         ; write it
                    bcs       Exit            ; branch if that failed
                    dec       ,s              ; count down the pages
                    bne       cont            ; branch if there are more
cont2               puls      y               ; get the number of bytes left
                    os9       I$Write         ; write them
                    bcs       Exit            ; branch if that failed

                    os9       I$Close         ; close the file
                    rts                       ; return to the caller

* the errors in the size of a file. Both end with the status 1
toobig              lda       #$02            ; write to standard error
                    ldy       #BadSizeL       ; get the length of the message
                    leax      BadSize,pcr     ; point at the message
                    os9       I$WritLn        ; write it
                    bra       error1          ; leave with an error

padbad              lda       #$02            ; write to standard error
                    ldy       #BadPadL        ; get the length of the message
                    leax      BadPad,pcr      ; point at the message
                    os9       I$WritLn        ; write it
error1              ldb       #1              ; end with an error
                    bra       Exit            ; leave the program

* wrong parameters end here as well. Without the help text nothing is
* shown, and the status is zero
ShowHelp            equ       *               ; show the help text or just leave
                    ifne      DOHELP          ; only with the help text
                    leax      >HlpMsg,pcr     ; point at the text
                    ldy       #HlpMsgL        ; get its length
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write it
                    endc
ExitOk              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* skip spaces and nulls. X points at the text. On return A is the
* first other character and X points at it
SkipSpcs            lda       ,x+             ; get a character
                    beq       SkipSpcs        ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; branch if so
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip a word. X points at the text. On return A is the space, null or
* carriage return after the word and X points at it
SkipNSpc            lda       ,x+             ; get a character
                    beq       EatOut          ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       EatOut          ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       SkipNSpc        ; branch if not
EatOut              leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* get the hexadecimal number at X in hexvalue. It has one to four
* digits, with or without a dollar sign in front. X ends at the
* character after it, and nulls take the place of what was read.
* Without any digits hexvalue stays as it was. The digits go on the
* stack first, so the last one comes off first
Hex2Int             clr       <hexcnt         ; no digits so far
                    lda       ,x              ; get the first character
                    cmpa      #'$             ; is it a dollar sign
                    bne       Hex2Int2        ; branch if not
                    clr       ,x+             ; put a null over it
Hex2Int2            bsr       Hex2Nib         ; get the value of a digit
                    bcs       HexW2           ; branch if it is not one
                    pshs      b               ; save the value
                    inc       <hexcnt         ; count the digit
                    lda       <hexcnt         ; get the count
                    cmpa      #4              ; are there four
                    beq       HexW3           ; branch if so as that is all there can be
                    bra       Hex2Int2        ; get the next one

HexW2               tst       <hexcnt         ; were there any digits
                    beq       HexWDone        ; branch if not

HexW3               clra                      ; start with zero
                    clrb                      ; in both bytes
                    std       <hexvalue       ; save that

                    puls      b               ; get the last digit
                    stb       <hexvalue+1     ; it is the low half of the low byte
                    dec       <hexcnt         ; count it
                    beq       HexWDone        ; branch if there are no more
                    lsl       ,s              ; move the digit before it
                    lsl       ,s              ; to the high
                    lsl       ,s              ; half of
                    lsl       ,s              ; the byte
                    addb      ,s+             ; add the two
                    stb       <hexvalue+1     ; save the low byte
                    dec       <hexcnt         ; count it
                    beq       HexWDone        ; branch if there are no more
                    puls      b               ; get the second digit
                    stb       <hexvalue+0     ; it is the low half of the high byte
                    dec       <hexcnt         ; count it
                    beq       HexWDone        ; branch if there are no more
                    lsl       ,s              ; move the first digit
                    lsl       ,s              ; to the high
                    lsl       ,s              ; half of
                    lsl       ,s              ; the byte
                    addb      ,s+             ; add the two
                    stb       <hexvalue+0     ; save the high byte

HexWDone            rts                       ; return to the caller

* get the value of the hexadecimal digit at X in B. If it is one,
* carry is clear, X moves past it and a null takes its place. If not,
* carry is set and X stays. On return A is the character
Hex2Nib             lda       ,x              ; get the character
                    tfr       a,b             ; work on a copy
                    subb      #'0             ; make a digit of it
                    cmpb      #9              ; is it one
                    bls       IsHexDigit      ; branch if so
                    cmpb      #'a-'0          ; is it a small letter
                    bcs       SubLetter       ; branch if not
                    subb      #'a-'A          ; make it a capital letter
SubLetter           subb      #'A-'0-10       ; make a value from 10 of the letter
                    cmpb      #$0F            ; is it above F
                    bhi       NotHexDigit     ; branch if so
                    cmpb      #$0A            ; is it below A
                    bcs       NotHexDigit     ; branch if so
IsHexDigit          andcc     #^Carry         ; clear carry as it is a digit
                    clr       ,x              ; put a null over it
                    leax      $01,x           ; step past it
                    rts                       ; return to the caller

NotHexDigit         comb                      ; set carry as it is not a digit
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
