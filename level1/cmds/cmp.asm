********************************************************************
* Cmp - Binary file comparison utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/01/20  Boisy G. Pitre
* Rewritten in assembly for size.

;;; cmp
;;;
;;; Syntax: cmp <filename1> <filename2>
;;; Function: Compares two files.
;;; Parameters:
;;;      filename1    The first file to compare.
;;;      filename2    The second file to compare.
;;;
;;; Notes:
;;;
;;; Opens two files and performs a comparison of the binary values of the
;;; corresponding
;;; data bytes of the files. If there are any differences, the file offset
;;; (address) and the values of the bytes from each file are displayed in
;;; hexadecimal. The comparison ends when end-of-file is encountered on either
;;; file, followed by a summary of the number of bytes compared and the number
;;; of differences
;;; found.

                    nam       Cmp
                    ttl       Binary file comparison utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* options that can be changed
DOHELP              set       0               ; set this to 1 to include the help message
CMPBUFSZ            set       1024            ; the number of bytes to read from each file at a time
STACKSZ             set       128             ; estimated stack size in bytes
PARMSZ              set       256             ; estimated parameter size in bytes

* module header definitions
tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
headdone            rmb       1               ; nonzero once the column headings have been printed
noneflag            rmb       1               ; nonzero once a difference has been found
f1path              rmb       1               ; the path to the first file
f2path              rmb       1               ; the path to the second file
f1read              rmb       2               ; the number of bytes in the last read from the first file
f2read              rmb       2               ; the number of bytes in the last read from the second file
f1namptr            rmb       2               ; the address of the first file name
f2namptr            rmb       2               ; the address of the second file name
f1namsiz            rmb       2               ; the length of the first file name
f2namsiz            rmb       2               ; the length of the second file name
cmpbytes            rmb       4               ; the number of bytes compared
difbytes            rmb       4               ; the number of bytes that differ
cleartop            equ       .               ; everything above here is cleared at the start
diffbuff            rmb       32              ; a line of output
f1buff              rmb       CMPBUFSZ        ; the data from the first file
f2buff              rmb       CMPBUFSZ        ; the data from the second file
* finally the stack for anything that is pushed
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

* the name and edition go here
name                fcs       /Cmp/           ; module name
                    fcb       edition         ; edition number

* the messages
                    ifne      DOHELP          ; is the help message included
HlpMsg              fcb       C$LF            ; start on a new line
                    fcc       /Use: Cmp <file1> <file2>/ ; the parameters
                    fcb       C$CR            ; end of the message
HlpMsgL             equ       *-HlpMsg        ; the length of the help message
                    endc
CmpHead             fcb       C$LF            ; start on a new line
                    fcc       " Differences"  ; the title of the list
                    fcb       C$LF            ; leave a line before the list
CrRtn               fcb       C$CR            ; end of the title and also used alone to print an empty line
None                fcc       "   None ..."   ; there are no differences
                    fcb       C$CR            ; end of the message
CmpHead2            fcc       "byte      #1 #2" ; the offset and the byte from each file
                    fcb       C$CR            ; end of the heading
CmpHead3            fcc       "========  == ==" ; underline the heading
                    fcb       C$CR            ; end of the line
ByteCmp             fcb       C$LF            ; leave a line after the list
                    fcc       "Bytes compared:   " ; goes before the number of bytes compared
ByteCmpL            equ       *-ByteCmp       ; the length of the text
ByteDif             fcc       "Bytes different:  " ; goes before the number of bytes that differ
ByteDifL            equ       *-ByteDif       ; the length of the text
IsLonger            fcc       " is longer"    ; goes after the name of the longer file
                    fcb       C$CR            ; end of the message

* the registers when this program is started:
*
*   +-----------------+  <--  Y          (highest address)
*   !   Parameter     !
*   !     Area        !
*   +-----------------+  <-- X, SP
*   !   Data Area     !
*   +-----------------+
*   !   Direct Page   !
*   +-----------------+  <-- U, DP       (lowest address)
*
*   D = parameter area size
*  PC = module entry point abs. address
*  CC = F=0, I=0, others undefined

* skip spaces
* entry: X = the text
* exit: X = the first character that is not a space
*       A = that character
SkipSpcs            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; skip it if so
                    leax      -1,x            ; step back to the character that is not a space
                    rts                       ; return

* measure a name
* entry: X = the name, which ends with a space or carriage return
* exit: Y = its length
*       X = the byte after the space or carriage return
StrLen              pshs      a               ; save the A of the caller
                    ldy       #$0000          ; start from zero
StrLenLp            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; does a space end the name
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$CR           ; does the end of the line end it
                    beq       StrLenEx        ; branch if so
                    leay      1,y             ; count the character
                    bra       StrLenLp        ; go back for the next one

StrLenEx            puls      a,pc            ; restore A and return

* the start of the program
* clear the data area as far as cleartop before the command line is read
start               pshs      u,x             ; save the registers for later
                    leax      <cleartop,u     ; point at the end of the area to clear
                    ifne      H6309           ; is this for the 6309
                    subr      u,x             ; get the size of the area
                    tfr       x,w             ; put it in W where the block move wants it
                    clr       ,-s             ; put a zero on the stack
                    tfm       s,u+            ; copy it over the whole area
                    leas      1,s             ; take it off again
                    else
                    pshs      x               ; save the end of the area
clrnxt              clr       ,u+             ; clear a byte
                    cmpu      ,s              ; is that all of it
                    bne       clrnxt          ; loop back if not
                    leas      2,s             ; drop the end of the area
                    endc
                    puls      x,u             ; restore the registers

                    lda       ,x              ; get the first character of the parameters
                    cmpa      #C$CR           ; is there nothing there
                    lbeq      ShowHelp        ; show the help if so
* open the first file on the command line
                    bsr       SkipSpcs        ; skip any spaces
                    stx       f1namptr,u      ; save the address of the name
                    bsr       StrLen          ; get its length
                    sty       f1namsiz        ; save it
                    ldx       f1namptr,u      ; go back to the start of the name
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the first file
                    lbcs      ShutDown        ; give up if that failed which loses the error
                    sta       <f1path         ; save the path
* open the second file on the command line
                    bsr       SkipSpcs        ; skip any spaces
                    stx       f2namptr,u      ; save the address of the name
                    bsr       StrLen          ; get its length
                    sty       f2namsiz        ; save it
                    ldx       f2namptr,u      ; go back to the start of the name
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the second file
                    lbcs      ShutDown        ; give up if that failed which loses the error
                    sta       <f2path         ; save the path

* print the title
                    lda       #$01            ; standard output
                    leax      CmpHead,pcr     ; point at the title
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return

DoCmp               lda       f1path          ; get the path to the first file
                    leax      f1buff,u        ; point at its buffer
                    ldy       #CMPBUFSZ       ; as many bytes as it holds
                    os9       I$Read          ; read the next part of the file
                    lbcs      ShutDown        ; finish at the end of the file or after any other error
                    sty       <f1read         ; save the number of bytes read

                    lda       f2path          ; get the path to the second file
                    leax      f2buff,u        ; point at its buffer
                    ldy       #CMPBUFSZ       ; as many bytes as it holds
                    os9       I$Read          ; read the next part of the file
                    lbcs      ShutDown        ; finish at the end of the file or after any other error
                    sty       <f2read         ; save the number of bytes read

* compare what was read
                    ldd       f1read,u        ; get the number of bytes from the first file
                    cmpd      f2read,u        ; is it more than from the second file
                    ble       Compare         ; branch if not
                    ldd       f2read,u        ; compare only as many as there are in both
Compare             leax      f1buff,u        ; point at the data from the first file
                    leay      f2buff,u        ; point at the data from the second file
CmpLoop             pshs      d               ; save the number of bytes left
                    lda       ,x              ; get the byte from the first file
                    cmpa      ,y              ; is it the same in the second file
                    beq       CmpOk           ; branch if so
                    bsr       ShowDiff        ; print the difference
CmpOk               leax      1,x             ; move on in the first file
                    leay      1,y             ; move on in the second file
                    ldd       <cmpbytes+2     ; get the low word of the number compared
                    addd      #$0001          ; count this byte
                    std       <cmpbytes+2     ; save it
                    bcc       CmpFwd          ; branch if there is no carry
                    ldd       <cmpbytes       ; get the high word
                    addd      #$0001          ; add the carry
                    std       <cmpbytes       ; save it
CmpFwd              ldd       ,s++            ; get back the number of bytes left
                    subd      #$0001          ; one byte less
                    bne       CmpLoop         ; loop back until they are all compared
                    bra       DoCmp           ; read more of both files

ShowDiff            pshs      x,y             ; save the addresses of the two bytes
                    tst       <headdone       ; have the headings been printed
                    bne       ShowDif1        ; branch if so
                    lda       #$01            ; standard output and also a nonzero value for the flags
                    sta       <noneflag       ; there is at least one difference
                    sta       <headdone       ; the headings need no printing again
                    leax      CmpHead2,pcr    ; point at the headings
                    ldy       #128            ; more than their length
                    os9       I$WritLn        ; print them as far as the carriage return
                    leax      CmpHead3,pcr    ; point at the underlines
                    os9       I$WritLn        ; print them
ShowDif1            leax      diffbuff,u      ; point at the line of output
                    ldd       <cmpbytes       ; get the high word of the offset
                    bsr       MkHexWrd        ; convert it
                    ldd       <cmpbytes+2     ; get the low word
                    bsr       MkHexWrd        ; convert it
                    ldd       #C$SPAC*256+C$SPAC ; two spaces
                    std       ,x++            ; add them to the line
                    ldb       [,s]            ; get the byte from the first file
                    bsr       MkHexByt        ; convert it
                    lda       #C$SPAC         ; one space
                    sta       ,x+             ; add it to the line
                    ldb       [2,s]           ; get the byte from the second file
                    bsr       MkHexByt        ; convert it
                    lda       #C$CR           ; end the line
                    sta       ,x              ; with a carriage return
                    leax      diffbuff,u      ; point at the start of the line
                    lda       #$01            ; standard output
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return

* count the difference
                    ldd       <difbytes+2     ; get the low word of the number that differ
                    addd      #$0001          ; count this one
                    std       <difbytes+2     ; save it
                    bcc       ShowDif2        ; branch if there is no carry
                    ldd       <difbytes       ; get the high word
                    addd      #$0001          ; add the carry
                    std       <difbytes       ; save it
ShowDif2            puls      x,y,pc          ; restore the registers and return

* convert a word to four hexadecimal digits
* entry: X = where to put them and D = the word
* exit: X = just past them
MkHexWrd            exg       a,b             ; convert the high byte first
                    bsr       MkHexByt        ; add it to the text
                    exg       a,b             ; get the low byte
                    bsr       MkHexByt        ; add it to the text
                    rts                       ; return

* convert a byte to two hexadecimal digits
* entry: X = where to put them and B = the byte
* exit: X = just past them
MkHexByt            pshs      d               ; save the byte
                    tfr       b,a             ; keep a copy for the low digit
                    lsrb                      ; move the high digit down
                    lsrb                      ; second of the four shifts
                    lsrb                      ; third of the four shifts
                    lsrb                      ; fourth of the four shifts
                    bsr       MakeChar        ; add it to the text
                    tfr       a,b             ; get the byte again
                    andb      #$0F            ; keep the low digit
                    bsr       MakeChar        ; add it to the text
                    puls      d,pc            ; restore the byte and return

MakeChar            cmpb      #$09            ; is it a decimal digit
                    bhi       IsLetter        ; branch if not
                    addb      #'0             ; make it an ASCII digit
                    fcb       $8C             ; skip the next two bytes by making them the operand of a compare
IsLetter            addb      #'A-10          ; make it a letter from A to F
                    stb       ,x+             ; add it to the text
                    rts                       ; return

ShutDown            lda       <f1path         ; get the path to the first file
                    beq       CloseF2         ; branch if it was never opened
                    os9       I$Close         ; close it
CloseF2             lda       <f2path         ; get the path to the second file
                    lbeq      ExitOk          ; exit with no summary if it was never opened
                    os9       I$Close         ; close it
                    lda       #$01            ; standard output for all the lines that follow
                    tst       <noneflag       ; were there any differences
                    bne       Summary1        ; branch if so
                    leax      None,pcr        ; point at the message that says there were none
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return
Summary1            leax      ByteCmp,pcr     ; point at the text
                    ldy       #ByteCmpL       ; all of it
                    os9       I$Write         ; print it
                    leax      diffbuff,u      ; point at the line of output
                    ldd       <cmpbytes       ; get the high word of the number compared
                    bsr       MkHexWrd        ; convert it
                    ldd       <cmpbytes+2     ; get the low word
                    bsr       MkHexWrd        ; convert it
                    ldb       #C$CR           ; end the line
                    stb       ,x              ; with a carriage return
                    leax      diffbuff,u      ; point at the start of the line
                    lda       #$01            ; standard output
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return
Summary2            leax      ByteDif,pcr     ; point at the text
                    ldy       #ByteDifL       ; all of it
                    os9       I$Write         ; print it
                    leax      diffbuff,u      ; point at the line of output
                    ldd       <difbytes       ; get the high word of the number that differ
                    bsr       MkHexWrd        ; convert it
                    ldd       <difbytes+2     ; get the low word
                    lbsr      MkHexWrd        ; convert it
                    ldb       #C$CR           ; end the line
                    stb       ,x              ; with a carriage return
                    leax      diffbuff,u      ; point at the start of the line
                    lda       #$01            ; standard output
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return

* see if one file is longer than the other. this only looks at the last read
* from each, so it can be wrong for files longer than the buffer
                    ldd       <f1read         ; get the size of the last read from the first file
                    cmpd      <f2read         ; was it the same for the second file
                    beq       ExitOk          ; exit if so
* leave an empty line
                    lda       #1              ; standard output
                    leax      CrRtn,pcr       ; point at a carriage return
                    ldy       #1              ; one character
                    os9       I$WritLn        ; print an empty line
                    ldx       <f1namptr       ; point at the name of the first file
                    ldy       <f1namsiz       ; get its length
* the first file may be the longer one
                    ldd       <f1read         ; get the size of its last read
                    cmpd      <f2read         ; was it more than for the second file
                    bgt       ShowLong        ; branch if so
* otherwise it is the second one
                    ldx       <f2namptr       ; point at the name of the second file
                    ldy       <f2namsiz       ; get its length
ShowLong            lda       #1              ; standard output
                    os9       I$Write         ; print the name
                    leax      IsLonger,pcr    ; point at the message
                    ldy       #128            ; more than its length
                    os9       I$WritLn        ; print it as far as the carriage return

ExitOk              clrb                      ; no error
Exit                os9       F$Exit          ; exit with the status in B

ShowHelp            equ       *               ; the help message if it is included
                    ifne      DOHELP          ; is it included
                    leax      >HlpMsg,pcr     ; point at the message
                    ldy       #HlpMsgL        ; all of it
                    lda       #$02            ; standard error
                    os9       I$WritLn        ; print it
                    endc
                    bra       ExitOk          ; exit with no error

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
