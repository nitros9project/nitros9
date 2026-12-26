*************************************************************
* BAWK Edition 3 - (Boisy's Awk) - Line processing utility
*
* (C) 1992 Boisy G. Pitre
*
*        BAWK is a line processing utility "similar", but not exactly
* the same as the UNIX counterpart.  For one, this version of BAWK is
* NOT a processing language.  Its a line processing program.  Don't
* get BAWK confused with AWK.  They are two totally different programs.
*
*        BAWK takes advantages of "fields" in lines of text.  A field
* is a word or symbol, separated by whitespace.  Each field is numbered
* sequentially from left to right.  An example of how BAWK see's fields
* in lines of text:
*
*        1  2    3  4
*        my name is boisy
*
*        The numbers above the words in the line represent the field
* numbers.  BAWK can extract any or all of these fields by their field
* number in any order, for a wide variety of useful formats.  These formats
* can then be piped to another program or to a file for processing.
*
* Usage:  BAWK [-a# -i -d? -l -f -F] "format field" [file] [...]
*
* NOTICE:  Options are CASE SENSITIVE!  Be aware of this when using BAWK.
*
*     Opts:
*        -d? = the optional delimiter you wish to use.
*              Ex. to use a colon as a delimiter in addition to
*                  the already used space, use -d:
*
*        -a# = Anchor start field to #th column.
*
*        -i  = prints lines even if the field doesn't exist.
*              This option tells BAWK to print the format string even
*              if the specified field is not found on the line.
*              Default is OFF.
*
*        -l  = Prints the name of the file currently being scanned.
*
*        -f  = Forks a shell with the expanded line as a parameter.  The
*              expanded line buffer is NOT printed.
*
*        -F  = Forks a shell with the expanded line as a parameter, and
*              prints the expanded line to StdOut.
*
* The format field can contain any characters you wish.  The special
* character '$' is used to denote field positions.  (Fields are from 1 to
* 255).  If you wanted to extract the 5th field in a line, you would include
* $5 in the format string.  BAWK would interpret this to be the fifth
* field, and would then expand it appropriately.  Looking at the previous
* example:
*
*        1  2    3  4
*        my name is boisy
*
*        NOTE: there is a special field, $0, which denotes the ENTIRE
* input line.
*
*        To tell BAWK to print the 3rd field in that line, the following
* command line would work:
*
*        echo my name is boisy | bawk "$3"
*
*        Note that the format string is ALWAYS contained in '"' quotes.
* You may also include non-specific info as part of the field.  I use the
* following line in my /DD/SYS/CRONTAB file to stop my BBS at 7:00 each
* morning:
*
*                 procs | fgrep -i "tsmon" | bawk -f "kill $1"
*
*        This line uses PROCS' output, and pipes it into FGREP.  FGREP then
* throws away any lines that don't contain the word tsmon.  The remaining
* lines that do contain the keyword are then piped to BAWK.  BAWK takes the
* first field of that line (the Process ID number of tsmon), and combines
* it in a format whose output looks like:  kill 3 (assuming 3 is the ID
* of the tsmon process).  Finally, that line is used as a parameter for
* shell execution.
*
*        You may also specify a filename or a list of them AFTER the format
* string.  When using filenames, you can tell BAWK to print the name of the
* file it is currently scanning (to StdOut) using the -f option.
*        To use '$' as a regular character in a format string, use $$.
*  BAWK does not interpret this as the '$' field specifier.
*
*        You can mix and match any number of fields for interesting
* combinations.  If you prefer military time instead of DATE's regular
* output, try this:
*
*              date | bawk -d, "$2 $1 $3"
*
*        This example also introduced the -d option.  This option allows
* you to specify another delimiter in addition to the already used space
* character.  A good example of this would be finding the 5th field in
* the /DD/SYS/PASSWORD file, whose delimiter is a comma, NOT a space.
*
*        Another useful option is -i.  This allows the inclusion of printing
* the format string even though that field is not found on the line.
* Take the previous example again:
*
*        1  2    3  4
*        my name is boisy
*
*        The following command line would print nothing:
*              echo my name is boisy | bawk "Name $5"
*
*        BUT this line will output 'Name ':
*              echo my name is boisy | bawk -i "Name $5"
*
*        Keep in mind that if the -i option is not used, NO lines will
* be printed unless ALL fields are qualified.
*
*
*        One other option worth noting is the -a option.  This option sets
* an "anchor" to the #th column.  Using our infamous example:
*
*        1  2    3  4
*        my name is boisy
*
*        The following command line would print 'name' because the anchor
* is set to the 3rd column (which is a space, ignored by BAWK):
*        echo my name is boisy | bawk -a3 "$1"
*
*        To print the names of all the modules in block $3F using MDIR:
*              mdir e | grep "3F" | bawk "Module: $8"
*
*        BAWK has very useful applications, making it a worthy addition to
* your OS-9 toolbox.  In addition to these features, BAWK works GREAT with
* Shell+'s wildcards!
*
*
* By: Boisy G. Pitre
*     Southern Station, Box 8455
*     Hattiesburg, MS  39406-8455
*     Internet:  bgpitre@seabass.st.usm.edu
*
*

                    nam       BAWK
                    ttl       Line processing utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

                    mod       Size,Name,Prgrm+Objct,ReEnt+1,Start,Finish ; module header

Name                fcs       /bawk/          ; module name
Ed                  fcb       3               ; edition number

Anchor              rmb       1               ; the column to start each line at or zero for the first
Path                rmb       1               ; the path to the current input file
IncFlag             rmb       1               ; nonzero to print lines that lack a field
FileFlag            rmb       1               ; nonzero to print the name of each file
ForkFlag            rmb       1               ; nonzero to run each line in a shell without printing it
FEFlag              rmb       1               ; nonzero to run each line in a shell and print it too
Delim               rmb       1               ; a second character that separates fields besides the space
FileBuff            rmb       60              ; the name of the current file
Format              rmb       250             ; the format string
Line                rmb       250             ; the line of input
ExpLine             rmb       4096            ; the line of output
Stack               rmb       200             ; room for the stack
Params              rmb       200             ; room for the parameters
Finish              equ       .               ; the size of the data area

HelpMess            fcc       /Usage:  BAWK [-d? -i -l -a# -f -F] "format_string" [file] [...]/ ; the options
                    fcb       C$CR            ; end of the message

Shell               fcc       "Shell"         ; the program that runs the lines
                    fcb       C$CR            ; end of the name

FileHead            fdb       C$LF,C$CR       ; start on a new line though this sends each code after a zero byte
                    fcc       "*** File: "    ; goes before the file name
FileHLen            equ       *-FileHead      ; the length of the text before the name

* convert a decimal number to a byte, which wraps round above 255
* entry: X = the first digit
* exit: B = the number, or 0 if there is no digit
*       X = the character after the last digit
Str2Byte            clrb                      ; start from zero
cnvloop             lda       ,x+             ; get the next character
                    cmpa      #'9             ; is it above 9
                    bhi       cnvdone         ; branch if so as the number is over
                    suba      #'0             ; make it a digit
                    blo       cnvdone         ; branch if it was below 0 as the number is over
                    pshs      a               ; save the digit
                    lda       #10             ; each digit so far is worth ten times more
                    mul                       ; multiply the number so far by it
                    addb      ,s+             ; add the digit
                    bra       cnvloop         ; go back for the next one

cnvdone             leax      -1,x            ; step back to the character that ended the number
                    rts                       ; return with the number in B

* copy a file name to FileBuff
* entry: X = the name, which ends with a space or carriage return
* exit: X is kept
SaveFile            pshs      x               ; save the start of the name
                    leay      FileBuff,u      ; point at the buffer
SaveF2              lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it the end of the name
                    bne       SaveF3          ; branch if not
                    lda       #C$CR           ; end the copy with a carriage return
SaveF3              sta       ,y+             ; store the character
                    cmpa      #C$CR           ; was that the end
                    bne       SaveF2          ; loop back if not
                    puls      x               ; go back to the start of the name
                    rts                       ; return

* move to the column that lines start at
* entry: X = the line
* exit: X = the character in that column, or the carriage return if the line is
*       shorter than that, and B is kept
AncLine             pshs      b               ; save the field number
                    tst       Anchor          ; is there a column to start at
                    beq       Return          ; branch if not to start at the first
AncLoop             ldb       Anchor          ; get the column
Anc2                lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       BackUp          ; branch if so as the line is too short
                    decb                      ; one column less to go
                    bne       Anc2            ; loop back until the column is reached
BackUp              leax      -1,x            ; step back to the character just read
Return              puls      b               ; restore the field number
                    rts                       ; return

* print the name of the file, with a heading, to standard output. X is kept
PrnFile             pshs      x               ; save the command line pointer
                    leax      FileHead,pcr    ; point at the text before the name
                    lda       #1              ; standard output
                    ldy       #FileHLen       ; all of it
                    os9       I$Write         ; write it as it is
                    lbcs      Error           ; exit if that failed
                    leax      FileBuff,u      ; point at the file name
                    lda       #1              ; standard output
                    ldy       #Format-FileBuff ; no more than the buffer holds
                    os9       I$WritLn        ; write the name
                    lbcs      Error           ; exit if that failed
                    puls      x               ; restore the command line pointer
                    rts                       ; return

* skip spaces
* entry: X = the text
* exit: X = the first character that is not a space, and A is kept
EatSpace            pshs      a               ; save the A of the caller
Eat2                lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Eat2            ; skip it if so
                    leax      -1,x            ; step back to the character that is not a space
                    puls      a               ; restore A
                    rts                       ; return

* the start of the program
Start               decb                      ; is there only a carriage return
                    lbeq      Help            ; show the help if so

                    clr       Path            ; read standard input unless a file is named
                    clr       IncFlag         ; skip lines that lack a field
                    clr       FileFlag        ; do not print file names
                    clr       Anchor          ; start at the first column
                    clr       FEFlag          ; do not run and print the lines
                    clr       ForkFlag        ; do not run the lines
                    lda       #C$SPAC         ; the space is a separator anyway
                    sta       Delim           ; so there is no second one yet

* read the command line
Parse               bsr       EatSpace        ; skip any spaces
                    lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Help            ; show the help if so as there is no format string
                    cmpa      #'-             ; is it an option
                    bne       IsItQ           ; branch if not
* an option
                    lda       ,x+             ; get the option letter
                    cmpa      #'a             ; is it the column to start at
                    bne       IsItF           ; branch if not
                    lbsr      Str2Byte        ; get the column number
                    stb       Anchor          ; save it
                    bra       Parse           ; look for another option

IsItF               cmpa      #'f             ; is it to run the lines
                    bne       IsItUpF         ; branch if not
                    lda       #$ff            ; any nonzero value will do
                    sta       ForkFlag        ; run each line
                    bra       Parse           ; look for another option

IsItUpF             cmpa      #'F             ; is it to run and print the lines
                    bne       IsItL           ; branch if not
                    lda       #$ff            ; any nonzero value will do
                    sta       FEFlag          ; run and print each line
                    bra       Parse           ; look for another option

IsItL               cmpa      #'l             ; is it to print the file names
                    bne       IsItI           ; branch if not
                    lda       #$FF            ; any nonzero value will do
                    sta       FileFlag        ; print the name of each file
                    bra       Parse           ; look for another option

IsItI               cmpa      #'i             ; is it to keep lines that lack a field
                    bne       IsItD           ; branch if not
                    lda       #$ff            ; any nonzero value will do
                    sta       IncFlag         ; print every line
                    bra       Parse           ; look for another option

IsItD               cmpa      #'d             ; is it the separator
                    bne       Help            ; show the help if not as there are no other options
                    lda       ,x+             ; get the character after the letter
                    sta       Delim           ; make it the second separator
                    bra       Parse           ; look for another option

* anything else must be the format string
IsItQ               cmpa      #'"             ; does the format string start here
                    bne       Help            ; show the help if not

* save the format string
SaveFmat            leay      Format,u        ; point at the buffer for it
SaveFmt2            lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Help            ; show the help if so as the closing quote is missing
                    cmpa      #'"             ; is it the closing quote
                    bne       SaveFmt3        ; branch if not
                    lda       #C$CR           ; end the copy with a carriage return
                    sta       ,y              ; store it
                    bra       ChkFile         ; look for a file name

SaveFmt3            sta       ,y+             ; store the character
                    bra       SaveFmt2        ; go back for the next one

ChkFile             lbsr      EatSpace        ; skip the spaces after the quote
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; is there a file name
                    beq       MainLine        ; branch if not to read standard input
                    bra       OpenFile        ; open the first file

* show the help
Help                leax      HelpMess,pcr    ; point at the help
                    lda       #2              ; standard error
                    os9       I$WritLn        ; print it
                    bra       Done            ; exit with no error

* a read failed, which may only be the end of the file
EOF                 cmpb      #E$EOF          ; is it the end of the file
                    bne       Error           ; exit with the error if not
                    lda       Path            ; get the path to the file
                    os9       I$Close         ; close it
                    puls      x               ; get back the command line pointer
                    tst       Path            ; was it standard input
                    beq       Done            ; branch if so as that is all there is
                    bra       FilePrs         ; look for another file

* exit
Done                clrb                      ; no error
Error               os9       F$Exit          ; exit with the status in B

* open the next file on the command line
FilePrs             lbsr      EatSpace        ; skip any spaces
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Done            ; branch if so as there are no more files

OpenFile            lbsr      SaveFile        ; save the name in case it is to be printed
                    lda       #READ.          ; open it to read
                    os9       I$Open          ; open the file
                    bcs       Error           ; exit if that failed
                    sta       Path            ; save the path
                    tst       FileFlag        ; is its name to be printed
                    beq       MainLine        ; branch if not
                    lbsr      PrnFile         ; print it

* read each line, build the output line from the format string, and print or
* run the result
MainLine            pshs      x               ; save the command line pointer until the end of the file

* read a line
ReadLine            lda       Path            ; get the path to the file
                    ldy       #ExpLine-Line   ; as many characters as the buffer holds
                    leax      Line,u          ; point at the line buffer
                    os9       I$ReadLn        ; read the next line
                    bcs       EOF             ; branch if there is none

* build the output line
ProcLine            leax      Format,u        ; point at the format string
                    leay      ExpLine,u       ; point at the output line

ParseFmt            lda       ,x+             ; get the next character of the format
                    cmpa      #'$             ; is it the start of a field number
                    beq       FieldPar        ; branch if so
PFmt2               sta       ,y+             ; add it to the output line
                    cmpa      #C$CR           ; was that the end of the format
                    bne       ParseFmt        ; loop back if not
                    tst       ForkFlag        ; is the line only to be run
                    bne       PFmt3           ; branch if so
                    bsr       Print           ; print it
                    tst       FEFlag          ; is it to be run as well
                    beq       ReadLine        ; branch if not to do the next line
PFmt3               lbsr      Fork            ; run it in a shell
                    bra       ReadLine        ; do the next line

FieldPar            lda       ,x+             ; get the character after the dollar sign
                    cmpa      #'$             ; is it another dollar sign
                    beq       PFmt2           ; branch if so to add just one
                    leax      -1,x            ; step back to the first digit
FieldP2             lbsr      Str2Byte        ; get the field number
                    tstb                      ; is it field zero
                    bne       Field1          ; branch if not

* $0 copies the whole line
                    pshs      x               ; save the format pointer
                    leax      Line,u          ; point at the line
                    lbsr      AncLine         ; move to the column to start at
CopyAll             lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Field3          ; branch if so to go on with the format
                    sta       ,y+             ; add it to the output line
                    bra       CopyAll         ; go back for the next one

Field1              pshs      x               ; save the format pointer
                    bsr       SetField        ; find the field
                    tstb                      ; was it found
                    beq       Field2          ; branch if so
                    tst       IncFlag         ; are lines that lack a field wanted
                    bne       Field2          ; branch if so though there is nothing to add
                    puls      x               ; drop the format pointer
                    bra       ReadLine        ; give up on this line and do the next one

Field2              bsr       Expand          ; add the field to the output line
Field3              puls      x               ; get back the format pointer
                    bra       ParseFmt        ; go on with the format

* find a field in the line
* entry: B = the number of the field
* exit: B = 0 if it was found and nonzero if not
*       X = the start of the field, or the carriage return if it was not found
SetField            leax      Line,u          ; point at the line
                    lbsr      AncLine         ; move to the column to start at
Skip                lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       Skip            ; skip it if so
                    cmpa      Delim           ; is it the other separator
                    beq       Skip            ; skip it if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Leave2          ; branch if so as the field is missing
                    decb                      ; this is the start of a field so count it
                    beq       Leave           ; branch if it is the one wanted
EatField            lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; does a space end the field
                    beq       Skip            ; branch if so to look for the next one
                    cmpa      Delim           ; does the other separator end it
                    beq       Skip            ; branch if so to look for the next one
                    cmpa      #C$CR           ; is it the end of the line
                    beq       Leave2          ; branch if so as the field is missing
                    bra       EatField        ; skip the rest of this field

Leave               clrb                      ; the field was found
Leave2              leax      -1,x            ; step back to its first character or the carriage return
ExExit              rts                       ; return

* copy the field at X to the output line at Y
Expand              lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; does a space end the field
                    beq       ExExit          ; return if so
                    cmpa      Delim           ; does the other separator end it
                    beq       ExExit          ; return if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ExExit          ; return if so
                    sta       ,y+             ; add it to the output line
                    bra       Expand          ; go back for the next one

* print the output line
Print               leax      ExpLine,u       ; point at the output line
                    ldy       #500            ; no more than 500 characters
                    lda       #1              ; standard output
                    os9       I$WritLn        ; write it as far as the carriage return
                    lbcs      Error           ; exit if that failed
                    rts                       ; return

* run the output line in a shell and wait for it
Fork                pshs      x,u             ; save the registers the calls use
                    lda       #Prgrm+Objct    ; a program in machine code
                    ldb       #16             ; give it 16 pages which is 4K of data
                    leax      Shell,pcr       ; point at the name of the shell
                    ldy       #Stack-ExpLine  ; pass the whole buffer as its parameters
                    leau      ExpLine,u       ; the output line is the command to run
                    os9       F$Fork          ; start the shell
                    lbcs      Error           ; exit if that failed
                    os9       F$Wait          ; wait for it to finish
                    puls      x,u             ; restore the registers
                    rts                       ; return

                    emod                      ; module CRC
Size                equ       *               ; the end of the module
                    end                       ; end of the source
