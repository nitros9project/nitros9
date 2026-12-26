********************************************************************
* Asm - 6809/6309 Assembler
*
* ASM V1.6 - Microware version - 6309 instruction assembly by
*  L. Curtis Boyle
*
* Obtained by Boisy Pitre from L. Curtis Boyle on 10/12/2002
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      1999/05/11  Boisy G. Pitre
* Made compliant with 1900-2155.
*
*   7      2003/06/27  Rodney V. Hamilton
* Added 6309 bitfield instructions.
*
*   8      2003/07/28  Rodney V. Hamilton
* Enabled underscore and lowercase in symbols.
*
*   9      2004/03/20  Rodney V. Hamilton
* Added support for LDQ immediate, TFM register modes
* Copied the W indexed addressing code from ASM6309
* 0-register bug fixed, TFR now accepts R16->R8 xfers
* Added new IFDEF/IFNDF conditionals
*
*  10      2004/06/15  Rodney V. Hamilton
* Arbitrary-length labels allowed. (first 8 chars must be unique)
* Listing buffer overruns prevented. Opt W linewidth now 132 max.
* 6309 Reg2Reg ops now allow R16->R8 xfers. (sets warning flag)
* Listing fields spaced correctly, comment field auto-aligned.
*
*  10r1    2004/07/31  Rodney V. Hamilton
* Added "@" as valid symbol char. (but no local label support)
*
*  11      2019/03/25-2019/04/14  L. Curtis Boyle
* Minor optimizations, -O= will overwrite existing output file
* Expanded source line max length to 127 - I think it may work up to 132 fine (not tested)
* 6309 specific optimizations as well
*
*  11r1    2020/08/25-2020/08/30  L. Curtis Boyle
* Fixed bug in generating CRC's in programs that have lead in bytes before the module
*   header (like REL)
* Fixed bug on last line of mult-line listing if G option turned on and size >4 bytes

                    nam       Asm
                    ttl       6809/6309 Assembler

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $02             ; Rev 2 to fix CRC when block starts before MOD pseudo op (like REL)
edition             set       11              ; 11 adds -o doing overwrite (I hope)
DOCASE              equ       1               ; allow symbols that differ only by case
NEWDEF              equ       1               ; allow IFDEF and IFNDF
InBufSiz            equ       132             ; the longest source line which was once 120

                    mod       eom,name,tylg,atrv,asm,size ; module header

* the bits in printflags which start as 00110101
LitLine             equ       %10000000       ; print the line exactly as it is
Comment             equ       %01000000       ; the line has a comment
Operand             equ       %00100000       ; the line has an operand
Command             equ       %00010000       ; the line has a mnemonic
Label               equ       %00001000       ; the line has a label
NoObjct             equ       %00000100       ; set when the line has object code despite the name
PrintPC             equ       %00000001       ; print the address
DoNothng            equ       %00000000       ; nothing to print

                    IFNE      NEWDEF          ; with IFDEF and IFNDF
Numop               equ       162             ; the opcodes in the table with the pseudo ops counted
                    ELSE
Numop               equ       160             ; the opcodes in the table with the pseudo ops counted
                    ENDC                      ; NEWDEF

* the symbol table
* symindex points to a table with one entry for each first letter. it has 52
* entries, or 26 when lowercase and uppercase are treated the same, and each
* points to a linked list of the symbols with that letter. a symbol is 15 bytes
* $0-$7   : symbol name of up to 8 characters
* $8      : symbol type (0=undefined, 1=label, 2=SET, 3=EQU, 4=data)
* $9-$A   : value of the symbol
* $B-$C   : pointer to the next lower symbol with this first letter
* $D-$E   : pointer to the next higher symbol with this first letter
* a pointer of $0000 means there are no more in that direction

srcline             rmb       2               ; the line of source being assembled
headerbuf           rmb       2               ; the page header being built
listbuf             rmb       2               ; the listing line being built
pathstack           rmb       2               ; where the stack of open source paths starts
titlebuf            rmb       2               ; the title from TTL which is up to 79 characters and a zero
namebuf             rmb       2               ; the name from NAM which is up to 39 characters and a zero
temppostbyte        rmb       1               ; the postbyte of a 6309 bit instruction while its address is worked out
                    IFNE      DOCASE          ; with symbols that keep their case
casemask            rmb       1               ; the mask applied to the characters of a symbol
                    ELSE
casemask            rmb       1               ; not used
                    ENDC                      ; DOCASE
codebuf             rmb       2               ; the 256 byte object code buffer
symindex            rmb       2               ; the table of first letters that leads into the symbol table
symtabend           rmb       2               ; the end of the symbol table
listend             rmb       2               ; the end of the listing buffer
symname             rmb       2               ; the symbol name being read which is 8 characters and a zero
srcpath             rmb       1               ; the path to the current source file
objpath             rmb       1               ; the path to the object file or zero for none
listpath            rmb       1               ; the path for the listing which is standard output
codeptr             rmb       2               ; the next free place in the object code buffer
nextsym             rmb       2               ; the next free entry in the symbol table
pathstackptr        rmb       2               ; the top of the stack of open source paths
lineerrors          rmb       1               ; the number of errors in this line
totalwarnings       rmb       2               ; the number of warnings so far
programbytes        rmb       2               ; the number of program bytes generated
databytes           rmb       2               ; the number of data bytes allocated
totalerrors         rmb       2               ; the number of errors so far
blocknumber         rmb       1               ; the number of four byte blocks a long constant line has filled
printflags          rmb       1               ; what to print for this line using the bits defined above
dataops             rmb       1               ; nonzero when this line works on the data area
lastsym             rmb       2               ; the last symbol found or added
mnemonic            rmb       2               ; the start of the mnemonic in the source line
nextfield           rmb       2               ; the start of the field after the mnemonic
afterfield          rmb       2               ; just past the constants or string of this line
linesleft           rmb       1               ; the number of lines left on the page
pageheight          rmb       1               ; the lines on a page which is 66 unless changed
pagewidth           rmb       1               ; the characters in a line set with the W option
linenumber          rmb       2               ; the current line number
pagenumber          rmb       2               ; the current page number
columnsleft         rmb       1               ; the columns left in this row of the symbol listing
columns             rmb       1               ; the columns in a row of the symbol listing
passnumber          rmb       1               ; zero on the first pass and one on the second and $FF when interactive
setdpvalue          rmb       1               ; the direct page set by SETDP
codeaddress         rmb       2               ; the current code address
dataaddress         rmb       2               ; the current data address
listaddress         rmb       2               ; the address to show in the listing
instrsize           rmb       1               ; the number of bytes in this instruction
instrtype           rmb       1               ; the type and flags of this instruction from the opcode table
spare1              rmb       1               ; not used
spare2              rmb       1               ; not used
numhigh             rmb       1               ; the high byte of a 16 bit number
numlow              rmb       1               ; the low byte of a 16 bit number
addrsize            rmb       1               ; 1 for an 8 bit or direct address and $FF for 16 bit or extended and 0 for neither
indirect            rmb       1               ; nonzero for indirect addressing
indexdone           rmb       1               ; nonzero once an indexed address has been worked out
linewarnings        rmb       1               ; the number of warnings in this line
headerparity        rmb       1               ; the module header parity so far
crcvalue            rmb       3               ; the module CRC so far
skippedifs          rmb       1               ; how deep in conditionals that are being skipped
activeifs           rmb       1               ; how deep in conditionals that are being assembled
listopt             rmb       1               ; the L option for a listing
listwanted          rmb       1               ; nonzero when the command line asked for a listing
objopt              rmb       1               ; the O option for an object file
formfeedopt         rmb       1               ; the F option for form feeds
motorolaopt         rmb       1               ; the M option for the Motorola format
allcodeopt          rmb       1               ; the G option to list every line of a long constant
erroropt            rmb       1               ; the E option to print error messages
interactiveopt      rmb       1               ; the I option for interactive mode
symtabopt           rmb       1               ; the S option for a symbol table
condopt             rmb       1               ; the C option to list conditionals
narrowopt           rmb       1               ; the N option for a narrow listing
* the instruction being assembled goes here
prebyte             rmb       1               ; the prefix byte of the instruction
opcode              rmb       1               ; the opcode of the instruction
postbyte            rmb       1               ; the first byte after the opcode
operandbytes        rmb       1               ; the bytes after the postbyte
operandrest         rmb       2               ; the rest of the instruction
TmpNum              rmb       2               ; one or two bytes of scratch that is faster than the stack
OpTable             rmb       2               ; where the opcode table is so it is quicker to reach
SkipCRC             rmb       1               ; nonzero when a buffer write should leave the CRC alone
StartCRC            rmb       2               ; where in the buffer the CRC starts for a file with bytes before its module
                    rmb       4096-.          ; the buffers and the symbol table and the stack
size                equ       .               ; the size of the data area

name                fcs       /Asm/           ; module name
                    fcb       edition         ; edition number

asm                 tfr       u,d             ; start from the base of the data area
                    addd      #$01C0          ; leave 448 bytes for the variables and the stack
                    tfr       d,s             ; put the stack just below the buffers
                    std       <symname        ; the symbol name buffer comes first
                    addd      #9              ; which is 8 characters and a zero
                    std       <srcline        ; the source line buffer comes next
* LCB note: I$ReadLn reads up to 132 bytes, so a long source line runs 51 bytes
* into the header buffer. It was 120 bytes once, and 132 matches the longest
* line of a listing. It could go up to 212 by overlapping the whole header
* buffer, but the listing line buffer would need to grow as well.
                    addd      #81             ; allow 81 bytes before the header buffer starts
                    std       <headerbuf      ; the page header buffer comes next
                    addd      #133            ; which is 132 characters and a carriage return
                    std       <listbuf        ; the listing line buffer comes next
                    addd      #133-1          ; move to the last byte of the listing buffer
                    std       <listend        ; remember it to stop lines overrunning the buffer
                    addd      #13+1           ; pass that byte and 13 bytes for open source paths
                    std       <pathstack      ; the path stack grows from here towards the listing buffer
                    std       <pathstackptr   ; and it starts out empty
                    std       <titlebuf       ; the title buffer starts at the same address
                    addd      #80             ; which is 79 characters and a zero
                    std       <namebuf        ; the name buffer comes next
                    addd      #40             ; which is 39 characters and a zero
                    std       <codebuf        ; the object code buffer comes next
                    adda      #1              ; which is 256 bytes
                    std       <symindex       ; the table of first letters comes next
                    IFNE      DOCASE          ; are lowercase symbols kept apart
                    addd      #52*2           ; two bytes each for A to Z and a to z
                    ELSE
                    addd      #26*2           ; two bytes each for A to Z
                    ENDC                      ; DOCASE
                    std       <nextsym        ; symbols fill the memory from here
                    leau      >OpcodeTable,pc ; point at the opcode table
                    stu       <OpTable        ; keep the address where it is quicker to load
                    leau      -1,y            ; find the last byte of our memory
                    stu       <symtabend      ; the symbol table must stop there
* set the defaults, grouped in pairs to keep the code small
                    clra                      ; get a zero for the high byte
                    clrb                      ; and for the low byte
                    std       <listwanted     ; no listing asked for and no object file
                    std       <formfeedopt    ; no form feeds and not the Motorola format
                    std       <interactiveopt ; not interactive and no symbol table
                    std       <srcpath        ; no source path and no object path yet
                    sta       <passnumber     ; begin with the first pass
                    sta       <narrowopt      ; not a narrow listing
                    std       <StartCRC       ; no separate place to start the CRC yet
                    incb                      ; get a one in the low byte
                    std       <allcodeopt     ; no extra constant lines but do print error messages
                    stb       <condopt        ; list the conditionals
                    stb       <listpath       ; the listing goes to standard output
                    coma                      ; get a negative value
                    sta       <listopt        ; which means no listing
                    ldd       #66*256+79      ; the default is 66 lines of 79 characters
                    std       <pageheight     ; set the page height and width
                    IFNE      DOCASE          ; are lowercase symbols kept apart
                    ldb       #$7F            ; a mask that keeps the case of letters
                    stb       <casemask       ; make it the default for symbols
                    ENDC                      ; DOCASE
                    lbsr      ParseCommandLine ; open the source file and read the options
                    lda       <listopt        ; did the options turn the listing on
                    bmi       ClearTitleName  ; branch if not
                    inc       <listwanted     ; remember that a listing was asked for
ClearTitleName      ldx       <titlebuf       ; point at the title buffer
                    clr       ,x              ; make the title empty
                    ldx       <namebuf        ; point at the name buffer
                    clr       ,x              ; make the name empty
                    pshs      x,y,u           ; save the registers the clear routine uses
                    ldd       <symtabend      ; get the end of the symbol table
                    subd      <symindex       ; take away the start of the first letter table
                    tfr       d,x             ; pass the number of bytes to clear
                    ldu       <symindex       ; start at the first letter table
                    clrb                      ; clear to zeros
                    lbsr      StkBlClr        ; clear both symbol tables
                    puls      x,y,u           ; restore the registers
                    ldb       <interactiveopt ; is this interactive mode
                    beq       RunFirstPass    ; branch if not to make two passes
                    dec       <passnumber     ; mark the only pass with a negative number
                    bra       RunFinalPass    ; go and assemble what is typed

RunFirstPass        bsr       AssembleSource  ; make the first pass to collect the symbols
* seek to the beginning of the source file for the second pass
                    lda       <srcpath        ; get the path to the source file
                    ldu       #$0000          ; the low half of position zero
                    leax      ,u              ; and the high half
                    os9       I$Seek          ; go back to the start of the source file
                    inc       <passnumber     ; the second pass generates the code
RunFinalPass        bsr       AssembleSource  ; assemble the source for the last time
                    lda       #1              ; any nonzero value will do
                    sta       <SkipCRC        ; leave the CRC alone when the last bytes are written
                    lbra      FinishAssembly  ; write the last bytes and the summary then exit

AssembleSource      bsr       InitPassVars    ; start the pass with fresh counters
SourceLineLoop      lbsr      ReadSourceLine  ; read the next line of source
                    bcs       Rtrn2           ; return if there is no more source
                    bsr       ParseSourceLine ; assemble and list this line
                    bra       SourceLineLoop  ; keep going until the source runs out

* start the module CRC at $FFFFFF
InitCRC             ldd       #$FFFF          ; all ones is the starting value
                    std       <crcvalue       ; set the first two bytes
                    stb       <crcvalue+2     ; and the third
Rtrn2               rts                       ; return to the caller

* set the counters and addresses for the start of a pass
InitPassVars        clra                      ; get a zero for the high byte
                    clrb                      ; and for the low byte
                    std       <totalerrors    ; no errors yet
                    std       <totalwarnings  ; no warnings yet
                    std       <databytes      ; no data bytes allocated yet
                    std       <programbytes   ; no program bytes generated yet
                    std       <codeaddress    ; code starts at address zero
                    std       <dataaddress    ; data starts at address zero
                    stb       <setdpvalue     ; assume direct page zero
                    std       <skippedifs     ; not inside any conditional
                    incb                      ; make it a one
                    std       <pagenumber     ; start at page one
                    std       <linenumber     ; and at line one
                    ldd       <codebuf        ; get the start of the object code buffer
                    std       <codeptr        ; the buffer is empty
                    bsr       InitCRC         ; start a fresh CRC
                    lbra      PrintPageHeader ; start the first page of the listing and return

* assemble and list one line of source
ParseSourceLine     clra                      ; get a zero for the high byte
                    clrb                      ; and for the low byte
                    sta       <lineerrors     ; no errors in this line yet
                    sta       <blocknumber    ; no blocks of constants filled yet
                    sta       <dataops        ; no work on the data area yet
                    sta       <instrsize      ; no instruction bytes yet
                    std       <numhigh        ; clear the 16 bit number
                    std       <addrsize       ; no address size and not indirect
                    std       <indexdone      ; no indexed address done and no warnings yet
                    std       <prebyte        ; clear the prefix byte and the opcode
                    std       <postbyte       ; clear the first two bytes after the opcode
                    std       <operandrest    ; and the last two bytes
                    lda       #Operand+Command+NoObjct+PrintPC ; assume an ordinary instruction with an operand
                    sta       <printflags     ; set what to print for this line
                    ldd       <codeaddress    ; get the current code address
                    std       <listaddress    ; show that address in the listing
* look for a label
                    ldx       <srcline        ; point at the start of the source line
                    lda       ,x              ; get the first character
                    cmpa      #C$CR           ; is the line blank
                    beq       WholeLineComment ; branch if so
                    cmpa      #'*             ; is the whole line a comment
                    beq       WholeLineComment ; branch if so
                    cmpa      #C$SPAC         ; does it start with a space
                    beq       FindMnemonic    ; branch if so as there is no label
* there is a label
                    IFNE      H6309           ; is this for the 6309
                    oim       #Label,<printflags ; note that the line has a label
                    ELSE
                    ldb       <printflags     ; get what to print for this line
                    orb       #Label          ; note that the line has a label
                    stb       <printflags     ; save the flags
                    ENDC
                    lbsr      CopySymbolName  ; copy the label to the symbol name buffer
                    bcc       AddLineLabel    ; branch if the label is valid
                    ldb       #01             ; the bad label error
                    lbsr      ReportError     ; report it
                    bra       FindMnemonic    ; carry on with the rest of the line

AddLineLabel        tst       <skippedifs     ; are we in a conditional being skipped
                    bne       FindMnemonic    ; branch if so and do not define the label
                    lbsr      DefineLabel     ; add the label to the symbol table
                    bcc       FindMnemonic    ; branch if that worked
                    lbsr      ReportError     ; report the error it returned
* look for a mnemonic
FindMnemonic        lbsr      FindNextField   ; find the next field and get its first character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       ScanMnemonic    ; branch if not as there is a mnemonic
                    lda       <printflags     ; get the flags as TIM would be slower on a 6309
                    bita      #Label          ; is there a label on the line
                    beq       WholeLineComment ; branch if not and print the line as it is
                    lda       #Label+PrintPC  ; print only the label and the address
                    bra       StoreLineFlags  ; go and save the flags

WholeLineComment    lda       #LitLine        ; print the whole line as it is
StoreLineFlags      sta       <printflags     ; save what to print for this line
                    lda       <skippedifs     ; are we in a conditional being skipped
                    bne       CountSkippedLine ; branch if so and only count the line
                    lbra      BuildListLine   ; list the line and return

* find the end of the mnemonic and look it up
ScanMnemonic        stx       <mnemonic       ; save the start of the mnemonic
ScanMnemonicLoop    lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       LookUpMnemonic  ; branch if so
                    cmpa      #C$SPAC         ; is it the end of the mnemonic
                    bne       ScanMnemonicLoop ; loop back if not
                    lbsr      FindNextField   ; find the start of the operand
LookUpMnemonic      stx       <nextfield      ; save where the next field starts
                    ldx       <mnemonic       ; go back to the start of the mnemonic
                    ldb       #Numop          ; get the number of mnemonics in the table
                    ldy       <OpTable        ; point at the opcode table
                    lbsr      SearchMnemonics ; look the mnemonic up in the table
                    bcc       FoundMnemonic   ; branch if it was found
* the mnemonic is not in the table
BadMnemonicErr      ldb       #02             ; the bad instruction error
                    lbsr      ReportError     ; report it
                    ldb       #$03            ; leave room for three bytes in its place
                    stb       <instrsize      ; set the size of the instruction
                    IFNE      H6309           ; is this for the 6309
                    aim       #^Operand,<printflags ; there is no operand to print
                    ELSE
                    lda       <printflags     ; get what to print for this line
                    anda      #^Operand       ; there is no operand to print
                    sta       <printflags     ; save the flags
                    ENDC
                    ldx       <nextfield      ; go on from the field after the mnemonic
                    bra       CheckLineComment ; finish the line

* the mnemonic is in the table
* entry: Y=address of its opcode and flag bytes
FoundMnemonic       lda       <skippedifs     ; are we in a conditional being skipped
                    beq       SetUpInstruction ; branch if not
                    ldb       $01,y           ; get the type and flags of the instruction
                    andb      #%00001111      ; keep only the type
                    cmpb      #$0D            ; is it the start of another conditional
                    bne       CheckElseEndc   ; branch if not
                    inca                      ; go one level deeper
                    bra       SaveSkipDepth   ; save the new depth

CheckElseEndc       cmpb      #$0E            ; is it ELSE or ENDC
                    bne       CountSkippedLine ; branch if not and skip the line
                    deca                      ; come up one level
                    beq       SetUpInstruction ; branch if this one belongs to the skipped conditional
                    ldb       ,y              ; is it ELSE which has a nonzero opcode
                    bne       CountSkippedLine ; branch if so as the depth stays the same
SaveSkipDepth       sta       <skippedifs     ; save how deep we are
CountSkippedLine    inc       <linenumber+1   ; count the skipped line
                    bne       SkippedLineDone ; branch if the low byte did not wrap
                    inc       <linenumber     ; carry into the high byte
SkippedLineDone     rts                       ; done with this line

* save the opcode and work out the prefix byte if one is known to be needed
SetUpInstruction    ldd       ,y              ; get the opcode and the type and flags
                    sta       <opcode         ; save the opcode
                    stb       <instrtype      ; save the type and flags
                    lda       #$10            ; try the first prefix byte
                    bitb      #$10            ; does the opcode need it
                    bne       StorePrebyte    ; branch if so
                    inca                      ; try the second prefix byte
                    bitb      #$20            ; does the opcode need that one
                    beq       CallTypeHandler ; branch if there is no prefix
StorePrebyte        sta       <prebyte        ; save the prefix byte
                    inc       <instrsize      ; count it in the size of the instruction
* call the handler for this type of instruction
CallTypeHandler     leay      >TypeHandlers,pc ; point at the table of handlers
                    andb      #%00001111      ; keep only the type
                    lslb                      ; there are two bytes for each entry
                    ldd       b,y             ; get the offset to the handler
                    jsr       d,y             ; call the handler for this type
                    lda       <printflags     ; get what to print for this line
                    bita      #Operand        ; is there an operand
                    beq       CheckLineComment ; branch if not
                    lda       ,x              ; get the character after the operand
                    clr       ,x+             ; end the operand with a zero for the listing
                    cmpa      #C$CR           ; was it the end of the line
                    beq       FinishLine      ; branch if so as there is no comment
CheckLineComment    lbsr      FindNextField   ; find the next field
                    cmpa      #C$CR           ; is it the end of the line
                    beq       FinishLine      ; branch if so as there is no comment
* LCB 08/30/2020: with the L and G options together, a line of constants whose
* size is not a multiple of four no longer shows a stray comment on the last
* line of the block.
* LCB also noted that a comment on the first line was being lost after that.
                    ldb       <blocknumber    ; has a block of constants already been listed
                    bne       FinishLine      ; branch if so as the comment went with the first
                    ldb       <printflags     ; get what to print for this line
                    beq       FinishLine      ; branch if nothing is to be printed
                    orb       #Comment        ; add the comment to what is printed
                    stb       <printflags     ; save the flags
FinishLine          ldb       <interactiveopt ; is this interactive mode
                    beq       AdvanceCodeAddr ; branch if not
                    ldb       <lineerrors     ; are there any errors in this line
                    bne       BuildListLine   ; branch if so and leave the code address alone
AdvanceCodeAddr     ldd       <codeaddress    ; get the current code address
                    addb      <instrsize      ; add the size of this instruction
                    adca      #$00            ; carry into the high byte
                    std       <codeaddress    ; save the address of the next instruction
                    bra       BuildListLine   ; go and list the line

* fill the listing buffer with spaces, using a small stack blast for speed
* exit: X=start of the listing buffer
ClearListBuffer     pshs      cc,d,y,u        ; save the registers and leave three spare bytes
                    ldd       #132/4          ; the number of four byte blocks to fill
                    ldu       <listbuf        ; point at the start of the listing buffer
                    leau      >132,u          ; move to its end as the fill works backwards
                    ldx       #C$SPAC*256+C$SPAC ; fill with pairs of spaces
                    lbsr      FourBClr        ; fill the whole buffer
                    leas      3,s             ; drop the spare bytes
                    puls      y,u             ; restore the registers
PointAtListBuffer   ldx       <listbuf        ; return the start of the listing buffer
                    rts                       ; return to the caller

* convert the number in D to 5 decimal digits, stored at X
* A 6309 could keep the digit counter (Y) and current digit (,s) in E and F
AppendDecimal       pshs      u,y,b           ; save the registers and make room for a digit
                    leau      <PowersOfTen,pc ; point at the powers of ten
                    ldy       #5              ; there are five digits to make
NextPowerLoop       clr       ,s              ; start this digit at zero
SubtractPowerLoop   subd      ,u              ; take away the power of ten
                    blo       StoreDecimalDigit ; branch if that was once too often
                    inc       ,s              ; count it in the digit
                    bra       SubtractPowerLoop ; try to take away another

StoreDecimalDigit   addd      ,u++            ; put the last one back and move to the next power
                    stb       <TmpNum         ; save the low byte of the remainder
                    ldb       ,s              ; get the digit
                    addb      #'0             ; make it a character
                    stb       ,x+             ; add it to the output
                    ldb       <TmpNum         ; restore the low byte of the remainder
                    leay      -1,y            ; count the digit
                    bne       NextPowerLoop   ; loop back until all five are done
                    puls      pc,u,y,b        ; restore the registers and return

* powers of ten for the decimal conversion
PowersOfTen         fdb       10000           ; for the ten thousands digit
                    fdb       1000            ; for the thousands digit
                    fdb       100             ; for the hundreds digit
                    fdb       10              ; for the tens digit
                    fdb       1               ; for the units digit

* build the listing line, and add its object code to the code buffer
BuildListLine       ldb       <passnumber     ; is this the first pass
                    beq       PointAtListBuffer ; branch if so as nothing is listed
                    ldb       <printflags     ; is there anything to print for this line
                    beq       PointAtListBuffer ; branch if not
                    bsr       ClearListBuffer ; fill the listing buffer with spaces
                    tst       <narrowopt      ; is this a narrow listing
                    bne       CheckLiteralLine ; branch if so and leave out the line number
                    ldd       <linenumber     ; get the line number
                    bsr       AppendDecimal   ; put it at the start of the listing line
CheckLiteralLine    ldb       <printflags     ; get what to print for this line
                    bitb      #LitLine        ; is the whole line printed as it is
                    beq       ListTypeLetter  ; branch if not
                    ldb       #13             ; the source text starts at column 13
                    ldy       <srcline        ; point at the start of the source line
                    lbra      ListTextAtColumn ; copy the line to the listing

ListTypeLetter      bitb      #PrintPC        ; check whether this line shows an address
                    beq       ListCode        ; branch if not
                    lda       #'E             ; start with the letter for an error
                    ldb       <lineerrors     ; see if this line had any errors
                    bne       PutTypeLetter   ; branch if so to show the E
                    deca                      ; change the letter to a D for data
                    ldb       <dataops        ; see if this line worked on the data area
                    bne       PutTypeLetter   ; branch if so to show the D
                    lda       #'W             ; change the letter to a W for a warning
                    ldb       <linewarnings   ; see if this line had any warnings
                    beq       ShowAddress     ; branch if not as there is no letter to show
                    inc       <totalwarnings+1 ; add one to the total number of warnings
                    bne       PutTypeLetter   ; branch if the low byte did not wrap
                    inc       <totalwarnings  ; carry into the high byte
PutTypeLetter       ldb       #$06            ; the letter goes in column 6
                    lbsr      MoveToColumn    ; move the listing there
                    sta       ,x              ; put the letter in the listing
ShowAddress         ldb       #$08            ; the address goes in column 8
                    lbsr      MoveToColumn    ; move the listing there
                    ldd       <listaddress    ; get the address to show
                    lbsr      PutHexWordSpace ; add it to the listing as four hexadecimal digits
ListCode            ldb       <printflags     ; get the print flags
                    bitb      #NoObjct        ; check whether this line may have object code
                    beq       ListLabelField  ; branch if not
                    ldb       <instrsize      ; get the number of bytes in the instruction
                    beq       ListLabelField  ; branch if there are none
                    ldb       #prebyte        ; the low byte of the address of the instruction
                    tfr       dp,a            ; the high byte is the direct page
                    tfr       d,u             ; point at the instruction
                    ldb       ,u+             ; get the prefix byte
                    bne       PutCodeByte     ; branch if there is one to start with it
* add each byte of the instruction to the listing in hexadecimal and to the
* object code. instrsize counts them down, and includes any prefix byte
CodeByteLoop        ldb       ,u+             ; get the next byte of the instruction
PutCodeByte         pshs      b               ; save it while it is listed
                    lbsr      PutHexByte      ; add it to the listing as two hexadecimal digits
                    puls      a               ; get the byte back for the object code
                    ldb       <interactiveopt ; see if this is interactive mode
                    beq       KeepCodeByte    ; branch if not to keep the byte
                    ldb       <lineerrors     ; see if this line had any errors
                    bne       CountCodeByte   ; branch if so to leave the byte out of the object code
KeepCodeByte        lbsr      BufferCodeByte  ; add the byte to the object code
                    inc       <programbytes+1 ; count one more program byte
                    bne       CountCodeByte   ; branch if the low byte did not wrap
                    inc       <programbytes   ; carry into the high byte
CountCodeByte       dec       <instrsize      ; count off this byte
                    bne       CodeByteLoop    ; go back until all of them are done
ListLabelField      ldy       <srcline        ; point at the source line
                    ldb       <printflags     ; get the print flags
                    bitb      #Label          ; check for a label
                    beq       ListMnemonicField ; branch if there is none
                    ldb       #24             ; the label goes in column 24
                    bsr       MoveToColumn    ; move the listing there
                    bsr       CopyWord        ; copy the label
                    ldb       <printflags     ; get the print flags again
* ListMnemonicField is after the ldb <printflags as B already holds it (LCB)
ListMnemonicField   bitb      #Command        ; check for a mnemonic
                    beq       ListOperandField ; branch if there is none
                    ldb       #33             ; the mnemonic goes in column 33
                    bsr       MoveToColumn    ; move the listing there
                    bsr       CopyWord        ; copy the mnemonic
                    leay      1,y             ; step past the space or carriage return that ended it
                    ldb       <printflags     ; get the print flags again
* ListOperandField is after the ldb <printflags as B already holds it (LCB)
ListOperandField    bitb      #Operand        ; check for an operand
                    beq       ListCommentField ; branch if there is none
                    ldb       #39             ; the operand goes in column 39
                    bsr       MoveToColumn    ; move the listing there
                    ldy       <nextfield      ; point at the operand in the source line
                    lbsr      AppendString    ; copy it up to the zero or carriage return that ends it
                    ldb       <printflags     ; get the print flags again
* ListCommentField is after the ldb <printflags as B already holds it (LCB)
ListCommentField    bitb      #Comment        ; check for a comment
                    beq       CheckPrintLine  ; branch if there is none
                    ldb       #50             ; the comment goes in column 50
* copy the comment, or a whole line, to the listing
ListTextAtColumn    bsr       MoveToColumn    ; move the listing to the column in B
                    bsr       CopyWord        ; skip leading spaces and copy the first word
                    lbsr      AppendString    ; copy the rest of the line
                    ldb       <printflags     ; get the print flags again
CheckPrintLine      andb      #^Comment       ; ignore the comment flag
                    cmpb      #NoObjct        ; see if there was only object code and no line to print
                    beq       ListLineDone    ; branch if so as the listing gets nothing
                    lbsr      PrintListingLine ; print the line and start a new page if needed
                    inc       <linenumber+1   ; count one more line
                    bne       ListLineDone    ; branch if the low byte did not wrap
                    inc       <linenumber     ; carry into the high byte
ListLineDone        rts                       ; return to the caller

* copy a word that ends with a space or carriage return to the listing
CopyWord            lda       ,y+             ; get the next character of the source
                    cmpa      #C$SPAC         ; check for a leading space
                    beq       CopyWord        ; go back to skip it
CopyWordLoop        cmpa      #C$CR           ; check for the end of the line
                    beq       CopyWordDone    ; branch if so as the word is finished
                    cmpx      <listend        ; check for the end of the listing buffer
                    bhs       NextWordChar    ; branch if it is full to drop the character
                    sta       ,x+             ; add the character to the listing
NextWordChar        lda       ,y+             ; get the next character of the word
                    cmpa      #C$SPAC         ; check for the space that ends the word
                    bne       CopyWordLoop    ; go back if it is part of the word
CopyWordDone        leay      -1,y            ; step back to the character that ended the word
                    rts                       ; return to the caller

* move the listing to column B, or just leave one space if already past it
* entry: X=current position in the listing line (column 0 to 131)
*        B=column wanted
* exit:  X=new position in the listing line (column 0 to 131)
MoveToColumn        pshs      u               ; save the register used as a pointer
                    leax      1,x             ; always leave at least one space
                    tst       <narrowopt      ; see if this is a narrow listing
                    bne       MoveToColumnDone ; branch if so as one space is enough
                    ldu       <listbuf        ; point at the start of the listing line
                    leau      b,u             ; move along to the column asked for
                    stu       <TmpNum         ; keep the address of that column
                    cmpx      <TmpNum         ; compare it with the place reached so far
                    bhs       MoveToColumnDone ; branch if already there or past it
                    leax      ,u              ; carry on from the column asked for
MoveToColumnDone    puls      pc,u            ; restore the register and return

* report an error
* entry: B=error number, counting from 1
ReportError         pshs      u,y,x,d         ; save the registers and the error number
                    lda       <erroropt       ; see if error messages are wanted
                    beq       CountError      ; branch if not to just count the error
                    leay      <ErrorPrefix,pc ; point at the start of every error message
                    ldx       <listbuf        ; build the message in the listing buffer
                    lbsr      AppendString    ; copy the start and leave Y at the error table
                    clra                      ; clear the high byte of the table offset
                    decb                      ; count error numbers from zero
                    lslb                      ; each table entry is two bytes
* Y already points at ErrorTable, which follows the text just copied
                    ldd       d,y             ; get the offset of the message from the table
                    leay      d,y             ; point at the message
                    lbsr      AppendString    ; add the message to the line
                    ldb       1,s             ; get the error number back
                    cmpb      #24             ; check for the error that a file will not open
                    bne       PrintErrorLine  ; branch if it is any other error
                    ldy       2,s             ; get the file name that the caller had in X
                    lbsr      AppendString    ; add the file name to the line
PrintErrorLine      lbsr      PrintMessageLine ; print the error line
CountError          inc       <lineerrors     ; count one more error in this line
                    inc       <totalerrors+1  ; count one more error in all
                    bne       ReportErrorDone ; branch if the low byte did not wrap
                    inc       <totalerrors    ; carry into the high byte
ReportErrorDone     puls      pc,u,y,x,d      ; restore the registers and return

ErrorPrefix         fcc       '***** Error: ' ; the start of every error message
                    fcb       $00             ; end of the text

* offsets of the error messages from this table
ErrorTable          fdb       BadLabelMsg-ErrorTable ; error 1 is a bad label
                    fdb       BadInstrMsg-ErrorTable ; error 2 is an unknown instruction
                    fdb       InNumberMsg-ErrorTable ; error 3 is a badly written number
                    fdb       DivByZeroMsg-ErrorTable ; error 4 is a division by zero
                    fdb       BlankMsg-ErrorTable ; error 5 is blank
                    fdb       ExprSyntaxMsg-ErrorTable ; error 6 is a badly written expression
                    fdb       ParensMsg-ErrorTable ; error 7 is unbalanced parentheses
                    fdb       RedefinedNameMsg-ErrorTable ; error 8 is a name defined twice
                    fdb       UndefinedNameMsg-ErrorTable ; error 9 is a name that is not defined
                    fdb       PhasingMsg-ErrorTable ; error 10 is a value that changed between passes
                    fdb       SymTableFullMsg-ErrorTable ; error 11 is a full symbol table
                    fdb       AddressModeMsg-ErrorTable ; error 12 is an addressing mode that is not allowed
                    fdb       OutOfRangeMsg-ErrorTable ; error 13 is a value out of range
                    fdb       ResultTooBigMsg-ErrorTable ; error 14 is a value too big for a byte
                    fdb       RegNameMsg-ErrorTable ; error 15 is a bad register name
                    fdb       RegSizesMsg-ErrorTable ; error 16 is registers of different sizes
                    fdb       InputPathMsg-ErrorTable ; error 17 is trouble with the source file
                    fdb       ObjectPathMsg-ErrorTable ; error 18 is trouble with the object file
                    fdb       IndexRegMsg-ErrorTable ; error 19 is a bad index register
                    fdb       BracketMissingMsg-ErrorTable ; error 20 is a missing right bracket
                    fdb       NeedsLabelMsg-ErrorTable ; error 21 is a missing label
                    fdb       OptListMsg-ErrorTable ; error 22 is a bad option list
                    fdb       ConstDefMsg-ErrorTable ; error 23 is a badly written constant
                    fdb       CantOpenMsg-ErrorTable ; error 24 is a file that will not open
                    fdb       LabelNotAllowedMsg-ErrorTable ; error 25 is a label where none is allowed
                    fdb       CondNestingMsg-ErrorTable ; error 26 is badly nested conditionals

* the line copy loop from here is now part of AppendString (RVH)

* look for a mnemonic in the opcode table
* entry: Y=table to look in
*        X=mnemonic in the source line
*        B=number of entries in the table
* exit:  carry set if there is no match, and X=start of the mnemonic
*        carry clear if there is, Y=opcode and flags, X=just past the mnemonic
* this keeps X in the direct page, not on the stack, as it is only needed when
* there is no match, and does not keep B as every caller sets it again (LCB)
SearchMnemonics     stx       <TmpNum         ; remember where the mnemonic starts in the source
MatchMnemonicLoop   lda       ,y+             ; get the next letter of the table entry
                    bmi       MatchLastLetter ; branch if it is the last letter
                    eora      ,x+             ; compare it with the source
                    anda      #$DF            ; ignore any difference in case
                    beq       MatchMnemonicLoop ; go back while the letters match
SkipMnemonicLoop    lda       ,y+             ; get the next letter of the entry that did not match
                    bpl       SkipMnemonicLoop ; go back until past its last letter
TryNextMnemonic     leay      2,y             ; skip its opcode and flags to reach the next entry
                    ldx       <TmpNum         ; go back to the start of the mnemonic
                    decb                      ; count off this entry
                    bne       MatchMnemonicLoop ; go back if there are more to try
                    comb                      ; set carry as nothing matched
                    rts                       ; return to the caller

* all the letters match so far, and this is the last one
MatchLastLetter     eora      ,x+             ; compare the last letter with the source
                    anda      #$5F            ; ignore any difference in case and the high bit
                    bne       TryNextMnemonic ; branch if they differ to try the next entry
                    clrb                      ; clear carry as the mnemonic was found
                    rts                       ; return to the caller

* the opcode and pseudo opcode table
* the last character of each mnemonic has its high bit set
* the first byte after it is the base opcode before the addressing mode is added
* the second byte holds the type and flags
* the low 4 bits are the type which is the index into the handler table
* 0= LBRA and LBSR (long branches with no condition and no prefix byte)
* 1= immediate only with no choice of register, such as ORCC
* 2= 16 bit register commands
* 3= 8 bit register commands
* 4= CLR and the like, in memory or on A, B, D, E, F or W
* 5= inherent commands with no choice of register
* 6= LEAx, indexed only
* 7= register to register (TFR, EXG and the 6309 ones, zero register included)
* 8= stack push and pull (except for W which is type 5)
* 9= long branches with a condition
* A= short branches
* B= pseudo op
* C= pseudo op that may not have a label
* D= conditional pseudo ops (IFxx)
* E= ELSE and ENDC
* F= 6309 bit operations (OIM, BAND and the like)
* the high 4 bits are flags
* %00010000 : always needs a $10 prefix byte
* %00100000 : always needs a $11 prefix byte
* %01000000 : immediate mode is not allowed
* %10000000 : extended mode by default, which may not be used

OpcodeTable         fcs       "ORG"           ; pseudo op with no label
                    fcb       $00,$0C         ; selector 0 and type $C
                    fcs       "ENDC"          ; end of a conditional
                    fcb       $00,$0E         ; selector 0 and type $E
* long branches with no prefix byte
                    fcs       "LBRA"          ; long branch
                    fcb       $16,$00         ; opcode $16 and type $0
                    fcs       "LBSR"          ; long branch
                    fcb       $17,$00         ; opcode $17 and type $0
* immediate only with no choice of register
                    fcs       "ORCC"          ; immediate only
                    fcb       $1A,$01         ; opcode $1A and type $1
                    fcs       "ANDCC"         ; immediate only
                    fcb       $1C,$01         ; opcode $1C and type $1
                    fcs       "CWAI"          ; immediate only
                    fcb       $3C,$01         ; opcode $3C and type $1
                    fcs       "LDMD"          ; immediate only
                    fcb       $3d,$21         ; opcode $3D after $11 and type $1
                    fcs       "BITMD"         ; immediate only
                    fcb       $3c,$21         ; opcode $3C after $11 and type $1
* register to register commands (first, or ADD would match too early)
                    fcs       "ADDR"          ; register to register
                    fcb       $30,$17         ; opcode $30 after $10 and type $7
                    fcs       "ADCR"          ; register to register
                    fcb       $31,$17         ; opcode $31 after $10 and type $7
                    fcs       "SUBR"          ; register to register
                    fcb       $32,$17         ; opcode $32 after $10 and type $7
                    fcs       "SBCR"          ; register to register
                    fcb       $33,$17         ; opcode $33 after $10 and type $7
                    fcs       "ANDR"          ; register to register
                    fcb       $34,$17         ; opcode $34 after $10 and type $7
                    fcs       "ORR"           ; register to register
                    fcb       $35,$17         ; opcode $35 after $10 and type $7
                    fcs       "EORR"          ; register to register
                    fcb       $36,$17         ; opcode $36 after $10 and type $7
                    fcs       "CMPR"          ; register to register
                    fcb       $37,$17         ; opcode $37 after $10 and type $7

* 16 bit register commands
                    fcs       "ADDD"          ; 16 bit register
                    fcb       $C3,$02         ; opcode $C3 and type $2
                    fcs       "SUBD"          ; 16 bit register
                    fcb       $83,$02         ; opcode $83 and type $2
                    fcs       "LDD"           ; 16 bit register
                    fcb       $CC,$02         ; opcode $CC and type $2
                    fcs       "LDX"           ; 16 bit register
                    fcb       $8E,$02         ; opcode $8E and type $2
                    fcs       "LDU"           ; 16 bit register
                    fcb       $CE,$02         ; opcode $CE and type $2
                    fcs       "CMPX"          ; 16 bit register
                    fcb       $8C,$02         ; opcode $8C and type $2
                    fcs       "JSR"           ; 16 bit register
                    fcb       $8D,$42         ; opcode $8D and type $2 with no immediate mode
                    fcs       "STD"           ; 16 bit register
                    fcb       $CD,$42         ; opcode $CD and type $2 with no immediate mode
                    fcs       "STX"           ; 16 bit register
                    fcb       $8F,$42         ; opcode $8F and type $2 with no immediate mode
                    fcs       "STU"           ; 16 bit register
                    fcb       $CF,$42         ; opcode $CF and type $2 with no immediate mode
                    fcs       "CMPU"          ; 16 bit register
                    fcb       $83,$22         ; opcode $83 after $11 and type $2
                    fcs       "CMPS"          ; 16 bit register
                    fcb       $8C,$22         ; opcode $8C after $11 and type $2
                    fcs       "CMPD"          ; 16 bit register
                    fcb       $83,$12         ; opcode $83 after $10 and type $2
                    fcs       "CMPY"          ; 16 bit register
                    fcb       $8C,$12         ; opcode $8C after $10 and type $2
                    fcs       "LDY"           ; 16 bit register
                    fcb       $8E,$12         ; opcode $8E after $10 and type $2
                    fcs       "LDS"           ; 16 bit register
                    fcb       $CE,$12         ; opcode $CE after $10 and type $2
                    fcs       "STY"           ; 16 bit register
                    fcb       $8F,$52         ; opcode $8F after $10 and type $2 with no immediate mode
                    fcs       "STS"           ; 16 bit register
                    fcb       $CF,$52         ; opcode $CF after $10 and type $2 with no immediate mode
* 6309 additions
                    fcs       "SUBW"          ; 16 bit register
                    fcb       $80,$12         ; opcode $80 after $10 and type $2
                    fcs       "CMPW"          ; 16 bit register
                    fcb       $81,$12         ; opcode $81 after $10 and type $2
                    fcs       "SBCD"          ; 16 bit register
                    fcb       $82,$12         ; opcode $82 after $10 and type $2
                    fcs       "ANDD"          ; 16 bit register
                    fcb       $84,$12         ; opcode $84 after $10 and type $2
                    fcs       "BITD"          ; 16 bit register
                    fcb       $85,$12         ; opcode $85 after $10 and type $2
                    fcs       "LDW"           ; 16 bit register
                    fcb       $86,$12         ; opcode $86 after $10 and type $2
                    fcs       "STW"           ; 16 bit register
                    fcb       $87,$52         ; opcode $87 after $10 and type $2 with no immediate mode
                    fcs       "EORD"          ; 16 bit register
                    fcb       $88,$12         ; opcode $88 after $10 and type $2
                    fcs       "ADCD"          ; 16 bit register
                    fcb       $89,$12         ; opcode $89 after $10 and type $2
                    fcs       "ORD"           ; 16 bit register
                    fcb       $8A,$12         ; opcode $8A after $10 and type $2
                    fcs       "ADDW"          ; 16 bit register
                    fcb       $8B,$12         ; opcode $8B after $10 and type $2
                    fcs       "DIVQ"          ; 16 bit register
                    fcb       $8E,$22         ; opcode $8E after $11 and type $2
                    fcs       "MULD"          ; 16 bit register
                    fcb       $8F,$22         ; opcode $8F after $11 and type $2
                    fcs       "STQ"           ; 16 bit register
                    fcb       $CD,$52         ; opcode $CD after $10 and type $2 with no immediate mode
                    fcs       "LDQ"           ; 16 bit register
                    fcb       $CC,$12         ; opcode $CC after $10 and type $2
* 6309 bit masking commands that work in memory and have no prefix byte
* immediate mode is not allowed for these
                    fcs       "OIM"           ; 6309 bit operation
                    fcb       $01,$4F         ; opcode $01 and type $F with no immediate mode
                    fcs       "AIM"           ; 6309 bit operation
                    fcb       $02,$4F         ; opcode $02 and type $F with no immediate mode
                    fcs       "EIM"           ; 6309 bit operation
                    fcb       $05,$4F         ; opcode $05 and type $F with no immediate mode
                    fcs       "TIM"           ; 6309 bit operation
                    fcb       $0B,$4F         ; opcode $0B and type $F with no immediate mode
* 6309 bit manipulation commands that work in memory with a $11 prefix byte
* they only take a direct page address
                    fcs       "BAND"          ; 6309 bit operation
                    fcb       $30,$6F         ; opcode $30 after $11 and type $F with no immediate mode
                    fcs       "BIAND"         ; 6309 bit operation
                    fcb       $31,$6F         ; opcode $31 after $11 and type $F with no immediate mode
                    fcs       "BOR"           ; 6309 bit operation
                    fcb       $32,$6F         ; opcode $32 after $11 and type $F with no immediate mode
                    fcs       "BIOR"          ; 6309 bit operation
                    fcb       $33,$6F         ; opcode $33 after $11 and type $F with no immediate mode
                    fcs       "BEOR"          ; 6309 bit operation
                    fcb       $34,$6F         ; opcode $34 after $11 and type $F with no immediate mode
                    fcs       "BIEOR"         ; 6309 bit operation
                    fcb       $35,$6F         ; opcode $35 after $11 and type $F with no immediate mode
* these two must come before the generic LD and ST
                    fcs       "LDBT"          ; 6309 bit operation
                    fcb       $36,$6F         ; opcode $36 after $11 and type $F with no immediate mode
                    fcs       "STBT"          ; 6309 bit operation
                    fcb       $37,$6F         ; opcode $37 after $11 and type $F with no immediate mode
* 8 bit register commands (for A, B, E and F)
                    fcs       "ADD"           ; 8 bit register
                    fcb       $8B,$03         ; opcode $8B and type $3
                    fcs       "CMP"           ; 8 bit register
                    fcb       $81,$03         ; opcode $81 and type $3
                    fcs       "SUB"           ; 8 bit register
                    fcb       $80,$03         ; opcode $80 and type $3
                    fcs       "SBC"           ; 8 bit register
                    fcb       $82,$03         ; opcode $82 and type $3
                    fcs       "AND"           ; 8 bit register
                    fcb       $84,$03         ; opcode $84 and type $3
                    fcs       "BIT"           ; 8 bit register
                    fcb       $85,$03         ; opcode $85 and type $3
                    fcs       "LD"            ; 8 bit register
                    fcb       $86,$03         ; opcode $86 and type $3
                    fcs       "ST"            ; 8 bit register
                    fcb       $87,$43         ; opcode $87 and type $3 with no immediate mode
                    fcs       "EOR"           ; 8 bit register
                    fcb       $88,$03         ; opcode $88 and type $3
                    fcs       "ADC"           ; 8 bit register
                    fcb       $89,$03         ; opcode $89 and type $3
                    fcs       "OR"            ; 8 bit register
                    fcb       $8A,$03         ; opcode $8A and type $3
                    fcs       "DIVD"          ; 8 bit register
                    fcb       $8D,$23         ; opcode $8D after $11 and type $3
* commands in memory or on a register (A, B, E, F, D and W)
                    fcs       "NEG"           ; memory or accumulator
                    fcb       $00,$04         ; opcode $00 and type $4
                    fcs       "COM"           ; memory or accumulator
                    fcb       $03,$04         ; opcode $03 and type $4
                    fcs       "LSR"           ; memory or accumulator
                    fcb       $04,$04         ; opcode $04 and type $4
                    fcs       "ROR"           ; memory or accumulator
                    fcb       $06,$04         ; opcode $06 and type $4
                    fcs       "ASR"           ; memory or accumulator
                    fcb       $07,$04         ; opcode $07 and type $4
                    fcs       "LSL"           ; memory or accumulator
                    fcb       $08,$04         ; opcode $08 and type $4
                    fcs       "ASL"           ; memory or accumulator
                    fcb       $08,$04         ; opcode $08 and type $4
                    fcs       "ROL"           ; memory or accumulator
                    fcb       $09,$04         ; opcode $09 and type $4
                    fcs       "DEC"           ; memory or accumulator
                    fcb       $0A,$04         ; opcode $0A and type $4
                    fcs       "INC"           ; memory or accumulator
                    fcb       $0C,$04         ; opcode $0C and type $4
                    fcs       "TST"           ; memory or accumulator
                    fcb       $0D,$04         ; opcode $0D and type $4
                    fcs       "JMP"           ; memory or accumulator
                    fcb       $0E,$44         ; opcode $0E and type $4 with no immediate mode
                    fcs       "CLR"           ; memory or accumulator
                    fcb       $0F,$04         ; opcode $0F and type $4
* inherent commands with no choice of register
* each has a single opcode of its own
                    fcs       "RTS"           ; inherent
                    fcb       $39,$05         ; opcode $39 and type $5
                    fcs       "MUL"           ; inherent
                    fcb       $3D,$05         ; opcode $3D and type $5
                    fcs       "NOP"           ; inherent
                    fcb       $12,$05         ; opcode $12 and type $5
                    fcs       "SYNC"          ; inherent
                    fcb       $13,$05         ; opcode $13 and type $5
                    fcs       "DAA"           ; inherent
                    fcb       $19,$05         ; opcode $19 and type $5
                    fcs       "SEXW"          ; inherent
                    fcb       $14,$05         ; opcode $14 and type $5
                    fcs       "SEX"           ; inherent
                    fcb       $1D,$05         ; opcode $1D and type $5
                    fcs       "ABX"           ; inherent
                    fcb       $3A,$05         ; opcode $3A and type $5
                    fcs       "RTI"           ; inherent
                    fcb       $3B,$05         ; opcode $3B and type $5
                    fcs       "SWI2"          ; inherent
                    fcb       $3F,$15         ; opcode $3F after $10 and type $5
                    fcs       "SWI3"          ; inherent
                    fcb       $3F,$25         ; opcode $3F after $11 and type $5
                    fcs       "SWI"           ; inherent
                    fcb       $3F,$05         ; opcode $3F and type $5
                    fcs       "PSHSW"         ; inherent
                    fcb       $38,$15         ; opcode $38 after $10 and type $5
                    fcs       "PULSW"         ; inherent
                    fcb       $39,$15         ; opcode $39 after $10 and type $5
                    fcs       "PSHUW"         ; inherent
                    fcb       $3A,$15         ; opcode $3A after $10 and type $5
                    fcs       "PULUW"         ; inherent
                    fcb       $3B,$15         ; opcode $3B after $10 and type $5
* load effective address, indexed mode only
                    fcs       "LEAX"          ; load effective address
                    fcb       $30,$06         ; opcode $30 and type $6
                    fcs       "LEAY"          ; load effective address
                    fcb       $31,$06         ; opcode $31 and type $6
                    fcs       "LEAS"          ; load effective address
                    fcb       $32,$06         ; opcode $32 and type $6
                    fcs       "LEAU"          ; load effective address
                    fcb       $33,$06         ; opcode $33 and type $6
* register to register
                    fcs       "TFR"           ; register to register
                    fcb       $1F,$07         ; opcode $1F and type $7
                    fcs       "EXG"           ; register to register
                    fcb       $1E,$07         ; opcode $1E and type $7
                    fcs       "TFM"           ; register to register
                    fcb       $3B,$27         ; opcode $3B after $11 and type $7
* stack push and pull
                    fcs       "PSHS"          ; stack
                    fcb       $34,$08         ; opcode $34 and type $8
                    fcs       "PULS"          ; stack
                    fcb       $35,$08         ; opcode $35 and type $8
                    fcs       "PSHU"          ; stack
                    fcb       $36,$08         ; opcode $36 and type $8
                    fcs       "PULU"          ; stack
                    fcb       $37,$08         ; opcode $37 and type $8
* long branches with a condition (so not LBRA and LBSR) which share
* the opcodes of the short branches below
                    fcs       "LB"            ; long conditional branch
                    fcb       $00,$19         ; opcode $00 after $10 and type $9

* short branches
ShortBranchOps      fcs       "BSR"           ; short branch
                    fcb       $8D,$0A         ; opcode $8D and type $A
                    fcs       "BRA"           ; short branch
                    fcb       $20,$0A         ; opcode $20 and type $A
                    fcs       "BRN"           ; short branch
                    fcb       $21,$0A         ; opcode $21 and type $A
                    fcs       "BHI"           ; short branch
                    fcb       $22,$0A         ; opcode $22 and type $A
                    fcs       "BLS"           ; short branch
                    fcb       $23,$0A         ; opcode $23 and type $A
                    fcs       "BHS"           ; short branch
                    fcb       $24,$0A         ; opcode $24 and type $A
                    fcs       "BCC"           ; short branch
                    fcb       $24,$0A         ; opcode $24 and type $A
                    fcs       "BLO"           ; short branch
                    fcb       $25,$0A         ; opcode $25 and type $A
                    fcs       "BCS"           ; short branch
                    fcb       $25,$0A         ; opcode $25 and type $A
                    fcs       "BNE"           ; short branch
                    fcb       $26,$0A         ; opcode $26 and type $A
                    fcs       "BEQ"           ; short branch
                    fcb       $27,$0A         ; opcode $27 and type $A
                    fcs       "BVC"           ; short branch
                    fcb       $28,$0A         ; opcode $28 and type $A
                    fcs       "BVS"           ; short branch
                    fcb       $29,$0A         ; opcode $29 and type $A
                    fcs       "BPL"           ; short branch
                    fcb       $2A,$0A         ; opcode $2A and type $A
                    fcs       "BMI"           ; short branch
                    fcb       $2B,$0A         ; opcode $2B and type $A
                    fcs       "BGE"           ; short branch
                    fcb       $2C,$0A         ; opcode $2C and type $A
                    fcs       "BLT"           ; short branch
                    fcb       $2D,$0A         ; opcode $2D and type $A
                    fcs       "BGT"           ; short branch
                    fcb       $2E,$0A         ; opcode $2E and type $A
                    fcs       "BLE"           ; short branch
                    fcb       $2F,$0A         ; opcode $2F and type $A

* pseudo ops
                    fcs       "RMB"           ; pseudo op
                    fcb       $00,$0B         ; selector 0 and type $B
                    fcs       "FCC"           ; pseudo op
                    fcb       $01,$0B         ; selector 1 and type $B
                    fcs       "FDB"           ; pseudo op
                    fcb       $02,$0B         ; selector 2 and type $B
                    fcs       "FCS"           ; pseudo op
                    fcb       $03,$0B         ; selector 3 and type $B
                    fcs       "FCB"           ; pseudo op
                    fcb       $04,$0B         ; selector 4 and type $B
                    fcs       "EQU"           ; pseudo op
                    fcb       $05,$0B         ; selector 5 and type $B
                    fcs       "MOD"           ; pseudo op
                    fcb       $06,$0B         ; selector 6 and type $B
                    fcs       "EMOD"          ; pseudo op
                    fcb       $07,$0B         ; selector 7 and type $B
                    fcs       "SETDP"         ; pseudo op with no label
                    fcb       $07,$0C         ; selector 7 and type $C
                    fcs       "SET"           ; pseudo op
                    fcb       $08,$0B         ; selector 8 and type $B
                    fcs       "OS9"           ; pseudo op
                    fcb       $09,$0B         ; selector 9 and type $B
                    fcs       "END"           ; pseudo op with no label
                    fcb       $01,$0C         ; selector 1 and type $C
                    fcs       "NAM"           ; pseudo op with no label
                    fcb       $02,$0C         ; selector 2 and type $C
                    fcs       "OPT"           ; pseudo op with no label
                    fcb       $03,$0C         ; selector 3 and type $C
                    fcs       "TTL"           ; pseudo op with no label
                    fcb       $04,$0C         ; selector 4 and type $C
                    fcs       "PAG"           ; pseudo op with no label
                    fcb       $05,$0C         ; selector 5 and type $C
                    fcs       "SPC"           ; pseudo op with no label
                    fcb       $06,$0C         ; selector 6 and type $C
                    fcs       "USE"           ; pseudo op with no label
                    fcb       $08,$0C         ; selector 8 and type $C
* conditional assembly
                    fcs       "IFEQ"          ; conditional
                    fcb       $00,$0D         ; selector 0 and type $D
                    fcs       "IFNE"          ; conditional
                    fcb       $01,$0D         ; selector 1 and type $D
                    fcs       "IFLT"          ; conditional
                    fcb       $02,$0D         ; selector 2 and type $D
                    fcs       "IFLE"          ; conditional
                    fcb       $03,$0D         ; selector 3 and type $D
                    fcs       "IFGE"          ; conditional
                    fcb       $04,$0D         ; selector 4 and type $D
                    fcs       "IFGT"          ; conditional
                    fcb       $05,$0D         ; selector 5 and type $D
                    fcs       "IFP1"          ; conditional
                    fcb       $06,$0D         ; selector 6 and type $D
                    IFNE      NEWDEF          ; with IFDEF and IFNDF
                    fcs       "IFDEF"         ; conditional
                    fcb       $07,$0D         ; selector 7 and type $D
                    fcs       "IFNDF"         ; conditional
                    fcb       $08,$0D         ; selector 8 and type $D
                    ENDC                      ; NEWDEF
                    fcs       "ELSE"          ; end of a conditional
                    fcb       $01,$0E         ; selector 1 and type $E

BadLabelMsg         fcc       'bad label'     ; message 1 for a label that is not valid
                    fcb       $00             ; end of the message
BadInstrMsg         fcc       'bad instr'     ; message 2 for a mnemonic that is not known
                    fcb       $00             ; end of the message
InNumberMsg         fcc       'in number'     ; message 3 for a number that is not valid
                    fcb       $00             ; end of the message
DivByZeroMsg        fcc       'div by 0'      ; message 4 for dividing by zero
                    fcb       $00             ; end of the message
BlankMsg            fcc       ' '             ; message 5 is only a space
                    fcb       $00             ; end of the message
ExprSyntaxMsg       fcc       'expr syntax'   ; message 6 for an expression that is not valid
                    fcb       $00             ; end of the message
ParensMsg           fcc       'parens'        ; message 7 for parentheses that do not balance
                    fcb       $00             ; end of the message
RedefinedNameMsg    fcc       'redefined name' ; message 8 for a name that is already defined
                    fcb       $00             ; end of the message
UndefinedNameMsg    fcc       'undefined name' ; message 9 for a name that is never defined
                    fcb       $00             ; end of the message
PhasingMsg          fcc       'phasing'       ; message 10 for a value that differs between passes
                    fcb       $00             ; end of the message
SymTableFullMsg     fcc       'symbol table full' ; message 11 for no room left for symbols
                    fcb       $00             ; end of the message
AddressModeMsg      fcc       'address mode'  ; message 12 for an addressing mode that is not allowed
                    fcb       $00             ; end of the message
OutOfRangeMsg       fcc       'out of range'  ; message 13 for a value or branch out of range
                    fcb       $00             ; end of the message
ResultTooBigMsg     fcc       'result>255'    ; message 14 for a value that does not fit in a byte
                    fcb       $00             ; end of the message
RegNameMsg          fcc       'reg name'      ; message 15 for a register name that is not valid
                    fcb       $00             ; end of the message
RegSizesMsg         fcc       'reg sizes'     ; message 16 for registers that differ in size
                    fcb       $00             ; end of the message
InputPathMsg        fcc       'input path'    ; message 17 for trouble with the source file
                    fcb       $00             ; end of the message
ObjectPathMsg       fcc       'object path'   ; message 18 for trouble with the object file
                    fcb       $00             ; end of the message
IndexRegMsg         fcc       'index reg'     ; message 19 for an index register that is not valid
                    fcb       $00             ; end of the message
BracketMissingMsg   fcc       '] missing'     ; message 20 for indirect addressing that is not closed
                    fcb       $00             ; end of the message
NeedsLabelMsg       fcc       'needs label'   ; message 21 for a pseudo op that must have a label
                    fcb       $00             ; end of the message
OptListMsg          fcc       'opt list'      ; message 22 for an option that is not valid
                    fcb       $00             ; end of the message
ConstDefMsg         fcc       'const def'     ; message 23 for constants that are not valid
                    fcb       $00             ; end of the message
CantOpenMsg         fcc       /can't open /   ; message 24 which is followed by the file name
                    fcb       $00             ; end of the message
LabelNotAllowedMsg  fcc       'label not allowed' ; message 25 for a pseudo op that may not have a label
                    fcb       $00             ; end of the message
CondNestingMsg      fcc       'cond nesting'  ; message 26 for conditionals that do not pair up
                    fcb       $00             ; end of the message

* the handlers for each type of instruction, as offsets from this table
TypeHandlers        fdb       HandleLongBranch-TypeHandlers ; type 0 is LBRA and LBSR
                    fdb       HandleImmediateOnly-TypeHandlers ; type 1 is immediate only like ORCC and CWAI
                    fdb       HandleWordRegister-TypeHandlers ; type 2 is 16 bit register commands like ADDD
                    fdb       HandleByteReg-TypeHandlers ; type 3 is 8 bit register commands like ADDA
                    fdb       HandleReadWrite-TypeHandlers ; type 4 is commands in memory or on a register like CLR
                    fdb       HandleInherent-TypeHandlers ; type 5 is inherent commands like RTS
                    fdb       HandleLea-TypeHandlers ; type 6 is load effective address
                    fdb       HandleRegToReg-TypeHandlers ; type 7 is register to register
                    fdb       HandlePushPull-TypeHandlers ; type 8 is stack push and pull
                    fdb       HandleLongCond-TypeHandlers ; type 9 is long branches with a condition
                    fdb       HandleShortBranch-TypeHandlers ; type A is short branches
                    fdb       HandleDataPseudo-TypeHandlers ; type B is pseudo ops for data and general use
                    fdb       HandleNoLabelOp-TypeHandlers ; type C is pseudo ops that may not have a label
                    fdb       HandleIfPseudo-TypeHandlers ; type D is the conditional pseudo ops
                    fdb       HandleElseEndc-TypeHandlers ; type E is ELSE and ENDC
                    fdb       TypeF-TypeHandlers ; type F is 6309 bit operations like OIM and BAND

* type 0: LBRA and LBSR
HandleLongBranch    lda       #$03            ; these instructions are three bytes long
                    sta       <instrsize      ; set the size of the instruction
                    lbra      CalcLongOffset  ; go to work out the branch offset

* type 1: immediate mode only with the register fixed (ORCC, ANDCC and CWAI)
HandleImmediateOnly bsr       CheckImmediate  ; look for the number sign of immediate mode
                    bcc       twobyte         ; branch if it is there
                    ldb       #12             ; error 12 is address mode
                    lbsr      ReportError     ; report the error and carry on
* work out the size again, for the prefix byte may have been counted already
twobyte             lda       #$01            ; count one byte for the opcode
                    sta       <instrsize      ; set the size of the instruction
                    lda       <instrtype      ; get the flags of this instruction
                    bita      #$20            ; check for a $11 prefix byte
                    beq       ParseByteImmediate ; branch if there is none
                    inc       <instrsize      ; count one more byte for the prefix
ParseByteImmediate  bsr       ParseByteOperand ; get the immediate value as a byte
                    stb       <postbyte       ; put it after the opcode
                    inc       <instrsize      ; count one more byte for the value
Rtrn1               rts                       ; return to the caller


* get a word operand, for immediate and indexed modes and for branches
ParseWordOperand    lbsr      EvalExpression  ; work out the expression
                    bcs       ReportValueError ; branch if that failed to report it
                    rts                       ; return with the value in D

* get a byte operand, for immediate mode
ParseByteOperand    lbsr      EvalExpression  ; work out the expression
                    bcs       ReportValueError ; branch if that failed to report it
                    tsta                      ; see if the high byte is zero
                    beq       Rtrn1           ; return if so as the value fits in a byte
                    inca                      ; see if the high byte is $FF for a negative value
                    beq       Rtrn1           ; return if so and use the low byte
                    ldb       #14             ; error 14 is result>255
ReportValueError    lbsr      ReportError     ; report the error whose number is in B
                    ldd       #$FFFF          ; use a dummy value
ReturnCarrySet      orcc      #Carry          ; set carry for an error or no immediate mode
                    rts                       ; return to the caller

CheckImmediate      lbsr      FindNextField   ; skip to the operand
                    cmpa      #'#             ; check for the number sign of immediate mode
                    bne       ReturnCarrySet  ; branch if it is another mode
                    leax      1,x             ; step past the number sign
                    andcc     #^Carry         ; clear carry for immediate mode
                    rts                       ; return to the caller

* type 2: 16 bit register commands in all modes (ADDD, LDX, STU and the like)
HandleWordRegister  inc       <instrsize      ; count one byte for the opcode
                    bsr       CheckImmediate  ; look for the number sign of immediate mode
                    lbcs      ParseMemOperand ; branch if it is a memory mode
                    ldd       <prebyte        ; get the prefix byte and the opcode
                    cmpd      #$10CC          ; check for LDQ
                    beq       ldqimm          ; branch if so as it takes a 32 bit value
                    bsr       ParseWordOperand ; get the immediate value as a word
                    std       <postbyte       ; put it after the opcode
                    inc       <instrsize      ; count two more bytes for the value
                    inc       <instrsize      ; and the second of them
* check that immediate mode is allowed. this is here for the fall through
CheckImmAllowed     ldb       <instrtype      ; get the flags of this instruction
                    bitb      #%01000000      ; check whether immediate mode is not allowed
                    bne       ImmediateErr    ; branch if so to report it
                    rts                       ; return as it is allowed

ImmediateErr        ldb       #3              ; take a bad instruction as three bytes
                    stb       <instrsize      ; set the size of the instruction
                    ldb       #12             ; error 12 is address mode
                    lbra      ReportError     ; report the error and return from there

* LDQ immediate, which takes 32 bits of data
ldqimm              clra                      ; LDQ immediate has no prefix byte
                    incb                      ; make the opcode $CD
                    std       <prebyte        ; replace the prefix byte and the opcode
                    lda       #$5             ; LDQ immediate is five bytes long
                    sta       <instrsize      ; set the size of the instruction
                    bsr       rut32           ; convert the 32 bit number
                    bcc       finldq          ; branch if it is good
badnum              bne       outrng          ; branch if it is too big
                    ldb       #3              ; error 3 is in number
                    fcb       $8C             ; skip the next instruction
outrng              ldb       #13             ; error 13 is out of range
                    lbsr      ReportError     ; report the error
                    ldd       #$FFFF          ; use a dummy value
                    std       <numhigh        ; for the high word as well
finldq              std       <operandrest    ; put the low word at the end of the instruction
                    ldd       <numhigh        ; get the high word
                    std       <postbyte       ; put it after the opcode
                    rts                       ; return to the caller

* convert a 32 bit number for LDQ immediate
* exit: high word in numhigh, low word in D
* this should be merged into the number code at ParseNumber
rut32               leas      -8,s            ; make room for the digit and count and number
                    clra                      ; clear the high byte
                    clrb                      ; and the low byte
                    std       ,s              ; clear the digit and the count of digits
                    std       2,s             ; clear the high word of the number
                    std       4,s             ; clear the low word of the number
                    lbsr      FindNextField   ; skip spaces and get the first character
                    leax      1,x             ; step past it in case it gives the base
                    cmpa      #'%             ; check for a binary number
                    lbeq      dobin32         ; branch if so
                    cmpa      #'$             ; check for a hexadecimal number
                    beq       dohex32         ; branch if so
                    leax      -1,x            ; step back to the first digit of a decimal number
* convert a 32 bit decimal number
dodec32             lbsr      GetDecimalDigit ; get the next digit
                    bcs       notnum          ; branch if it is not a digit
                    stb       ,s              ; save the value of the digit
                    bsr       mul2            ; double the number so far
                    ldd       2,s             ; get the high word of twice the number
                    std       6,s             ; save it to add later
                    ldd       4,s             ; keep the low word of twice the number in D
                    bsr       mul2            ; make it four times the number
                    bsr       mul2            ; make it eight times the number
                    bcs       ovflow          ; branch if that is too big
                    addd      4,s             ; add twice the number to make ten times
                    std       4,s             ; save the low word
                    ldd       2,s             ; get the high word
                    IFNE      H6309           ; use the word instruction on a 6309
                    adcd      #0              ; add the carry from the low word
                    ELSE
                    adcb      #0              ; add the carry from the low word
                    adca      #0              ; and carry into the high byte
                    ENDC
                    bcs       ovflow          ; branch if that is too big
                    addd      6,s             ; add the high word of twice the number
                    bcs       ovflow          ; branch if that is too big
                    std       2,s             ; save the high word
                    ldd       4,s             ; get the low word
                    addb      ,s              ; add the new digit
                    adca      #0              ; carry into the high byte
                    std       4,s             ; save the low word
                    ldd       2,s             ; get the high word
                    IFNE      H6309           ; use the word instruction on a 6309
                    adcd      #0              ; add the carry from the low word
                    ELSE
                    adcb      #0              ; add the carry from the low word
                    adca      #0              ; and carry into the high byte
                    ENDC
                    bcs       ovflow          ; branch if that is too big
                    std       2,s             ; save the high word
                    inc       1,s             ; count one more digit
                    bra       dodec32         ; go back for the next digit

* double the number of the caller (keeps D)
* stack: 0-1 return address, 2-3 digit and count, 4-7 number
mul2                lsl       7,s             ; shift the lowest byte
mul2b               rol       6,s             ; shift the next byte
                    rol       5,s             ; and the next
                    rol       4,s             ; and leave the top bit in carry
                    rts                       ; return to the caller

* the number is finished. return its high word in numhigh and low word in D
notnum              leax      -1,x            ; step back to the character that is not a digit
                    tst       1,s             ; see if there were any digits
                    beq       setc32          ; branch if not with zero set for a bad number
                    ldd       2,s             ; get the high word of the number
                    std       <numhigh        ; return it in memory
                    ldd       4,s             ; return the low word in D
                    andcc     #^Carry         ; clear carry for a good number
                    bra       gotnum          ; go to free the work area

* the number does not fit in 32 bits. clear zero to say it is out of range
ovflow              andcc     #^Zero          ; clear zero for a number out of range
setc32              orcc      #Carry          ; set carry for an error
gotnum              leas      8,s             ; free the work area
                    rts                       ; return to the caller

* convert a 32 bit hexadecimal number
dohex32             lbsr      GetDecimalDigit ; get the next digit
                    bcc       notAF           ; branch if it is 0 to 9
                    cmpb      #'a             ; check for a lowercase letter
                    blo       nxtlt           ; branch if it is not one
                    subb      #'a-'A          ; make it uppercase
nxtlt               cmpb      #'A             ; check for a character below A
                    blo       notnum          ; branch if so as the number is finished
                    cmpb      #'F             ; check for a character above F
                    bhi       notnum          ; branch if so as the number is finished
                    subb      #'A-10          ; turn A to F into 10 to 15
notAF               stb       ,s              ; save the value of the digit
                    lda       2,s             ; get the top byte of the number
                    bita      #$F0            ; see if there is room for another digit
                    bne       ovflow          ; branch if not
                    bsr       mul2            ; double the number so far
                    bsr       mul2            ; make it four times the number
                    bsr       mul2            ; make it eight times the number
                    bsr       mul2            ; make it sixteen times the number
                    ldd       4,s             ; get the low word
                    adcb      ,s              ; add the new digit with carry already clear
                    adca      #0              ; carry into the high byte
                    std       4,s             ; save the low word
                    ldd       2,s             ; get the high word
                    IFNE      H6309           ; use the word instruction on a 6309
                    adcd      #0              ; add the carry from the low word
                    ELSE
                    adcb      #0              ; add the carry from the low word
                    adca      #0              ; and carry into the high byte
                    ENDC
                    bcs       ovflow          ; branch if that is too big
                    std       2,s             ; save the high word
                    inc       1,s             ; count one more digit
                    bra       dohex32         ; go back for the next digit

* convert a 32 bit binary number
dobin32             ldb       ,x+             ; get the next character
                    subb      #'0             ; turn it into a number
                    bcs       notnum          ; branch if it is below 0 as the number is finished
                    lsrb                      ; move the digit into carry
                    bne       notnum          ; branch if it was above 1 as the number is finished
                    rol       5,s             ; shift the digit into the lowest byte
                    bsr       mul2b           ; shift the other three bytes
                    bcs       ovflow          ; branch if that is too big
                    inc       1,s             ; count one more digit
                    bra       dobin32         ; go back for the next digit

* end of the 32 bit number conversions for LDQ immediate

* type 3: 8 bit register instructions (ADD, SUB, CMP and so on)
HandleByteReg       inc       <instrsize      ; count the opcode byte
                    ldd       <prebyte        ; get the prefix byte and the opcode
                    cmpd      #$118d          ; is this DIVD
                    beq       ByteRegModes    ; branch if so as it takes no register letter
                    lda       ,x+             ; get the register letter after the mnemonic
                    anda      #$5F            ; force it to uppercase
                    cmpa      #'A             ; is it register A
                    beq       ByteRegModes    ; branch if so as the base opcode is already right
                    cmpa      #'E             ; is it register E
                    beq       newreg          ; branch if so
                    cmpa      #'F             ; is it register F
                    bne       notnew          ; branch if not to try B
* E or F register
newreg              pshs      a               ; save the register letter
                    lda       <opcode         ; get the base opcode
                    cmpa      #$82            ; is it below SBC
                    blo       legalcmd        ; branch if so as SUB and CMP are allowed
                    cmpa      #$86            ; is it below LD
                    blo       illegal3        ; branch if so as SBC and AND and BIT are not allowed
                    cmpa      #$88            ; is it below EOR
                    blo       legalcmd        ; branch if so as LD and ST are allowed
                    cmpa      #$8b            ; is it below ADD
                    blo       illegal3        ; branch if so as EOR and ADC and OR are not allowed
* allowed for E and F, so set it up
legalcmd            lda       #$11            ; the prefix byte for E and F instructions
                    sta       <prebyte        ; put it before the opcode
                    inc       <instrsize      ; count the prefix byte
                    puls      a               ; recover the register letter
                    cmpa      #'F             ; is it register F
                    beq       SelectBOrF      ; branch if so to select it in the opcode
                    bra       ByteRegModes    ; register E uses the same opcode as A

notnew              cmpa      #'B             ; is it register B
                    beq       SelectBOrF      ; branch if so to select it in the opcode
                    bra       illegal2        ; any other letter is an illegal register

* illegal register, or an instruction that E and F do not have
illegal3            leas      1,s             ; drop the saved register letter
illegal2            leas      2,s             ; drop the return address to the dispatcher
                    lbra      BadMnemonicErr  ; report a bad instruction

* select B or F in the opcode
SelectBOrF          ldb       #$40            ; the opcode bit that selects B or F
                    orb       <opcode         ; merge it into the base opcode
                    stb       <opcode         ; save the new opcode
* work out the address mode (extended, direct page, indexed or immediate)
ByteRegModes        lbsr      CheckImmediate  ; look for the number sign of immediate mode
                    lbcs      ParseMemOperand ; branch if it is missing to try the memory modes
                    lbsr      CheckImmAllowed ; check that this instruction allows immediate mode
                    lbra      ParseByteImmediate ; read the 8 bit immediate value

* type 4: CLR, LSL and so on, on a register or on memory
HandleReadWrite     inc       <instrsize      ; count the opcode byte
                    lda       <opcode         ; get the base opcode
                    cmpa      #$0E            ; is this JMP
                    beq       MemoryOrJump    ; branch if so as it has no register form
* look for a register name joined to the mnemonic
                    lda       ,x              ; get the character after the mnemonic
                    anda      #$5F            ; force it to uppercase
* opcodes from $40 (A, D and E)
                    ldb       #$40            ; the opcode bits for A and D and E
                    cmpa      #'A             ; is it register A
                    beq       ApplyInherentMask ; branch if so to finish the opcode
                    cmpa      #'D             ; is it register D
                    bne       notD            ; branch if not
Legal10             lda       #$10            ; the prefix byte for D and W instructions
Legal11             sta       <prebyte        ; put the prefix before the opcode
                    inc       <instrsize      ; count the prefix byte
                    bra       ApplyInherentMask ; finish the opcode

notD                cmpa      #'E             ; is it register E
                    bne       notE            ; branch if not
chkEF               lda       <opcode         ; get the base opcode
                    beq       illegal         ; branch if NEG as E and F do not have it
                    cmpa      #$03            ; is it COM
                    beq       goodE           ; branch if so as that is allowed
                    cmpa      #$0A            ; is it a shift or rotate
                    blo       illegal         ; branch if so as E and F do not have them
goodE               lda       #$11            ; the prefix byte for E and F instructions
                    bra       Legal11         ; store it and finish the opcode

* opcodes from $50 (B, W and F)
notE                ldb       #$50            ; the opcode bits for B and W and F
                    cmpa      #'B             ; is it register B
                    beq       ApplyInherentMask ; branch if so to finish the opcode
                    cmpa      #'W             ; is it register W
                    bne       notW            ; branch if not
                    lda       <opcode         ; get the base opcode
                    beq       illegal         ; branch if NEG as there is no NEGW
                    cmpa      #$7             ; is it ASR
                    beq       illegal         ; branch if so as there is no ASRW
                    cmpa      #$8             ; is it LSL or ASL
                    bne       Legal10         ; branch if not as the rest are allowed with the D prefix
* illegal instructions go here
illegal             leas      2,s             ; drop the return address to the dispatcher
                    lbra      BadMnemonicErr  ; report a bad instruction

notW                cmpa      #'F             ; is it register F
                    bne       MemoryOrJump    ; branch if not as this must be a memory operand
                    bra       chkEF           ; check the instruction as for register E

MemoryOrJump        lbsr      ParseMemOperand ; work out the indexed or extended or direct address
                    ldb       <opcode         ; get the opcode with its address mode bits
                    bitb      #%11110000      ; is it still a direct page opcode
                    beq       InherentReturn  ; branch if so as it is already right
                    orb       #%01000000      ; move indexed and extended to the $60 and $70 rows
                    stb       <opcode         ; save the final opcode
                    rts                       ; return to the caller

* finish an instruction that works on a register
ApplyInherentMask   orb       <opcode         ; merge the register bits into the base opcode
                    stb       <opcode         ; save the final opcode
                    leax      1,x             ; step past the register letter
* clear the operand flag, which takes one instruction on the 6309
                    IFNE      H6309           ; use the 6309 instruction where there is one
                    aim       #^Operand,<printflags ; show that the line has no operand field
                    ELSE
                    ldb       #^Operand       ; every flag except operand present
                    andb      <printflags     ; clear that flag in the print flags
                    stb       <printflags     ; show that the line has no operand field
                    ENDC
InherentReturn      rts                       ; return to the caller

* type F: the 6309 bit instructions (OIM and so on, BAND and so on), added
* by RVH. They need special handling for the bit mask or the postbyte.
* commas separate the fields as Asm uses '.' in symbols and as the data counter
TypeF               lda       <instrtype      ; get the type and flags of the instruction
                    bita      #$20            ; does it have the $11 prefix byte
                    bne       TypeF2          ; branch if so as it works on a single bit
* OIM, AIM, EIM and TIM: the format is op #bitmask,address
* with the direct, extended and indexed modes and opcode changes of type 4
                    lbsr      HandleImmediateOnly ; read the immediate bit mask
                    stb       <temppostbyte   ; keep it as the address code overwrites the postbyte
                    clr       <postbyte       ; clear the postbyte for the address code
                    bsr       synchk          ; a comma must follow the bit mask
                    bsr       MemoryOrJump    ; work out the address and adjust the opcode
* move the address up by one to make room for the bit mask or postbyte
fixpost3            ldd       <operandbytes   ; get the two bytes after the postbyte
                    std       <operandrest    ; move them up by one byte
fixpost1            ldb       <postbyte       ; get the first byte of the address
                    lda       <temppostbyte   ; get the bit mask or register postbyte
                    std       <postbyte       ; store it ahead of the address
                    rts                       ; return to the dispatcher

* BAND to STBT: the format is op register,source bit,destination bit,address
* (direct page only, prefix byte $11). The first three fields make the
* postbyte: register (CC, A, B or E), 3 destination bits, 3 source bits
TypeF2              lbsr      FindNextField   ; find the operand field
                    leay      <BTable,pc      ; point at the table of bit instruction registers
                    ldb       #4              ; the number of registers in the table
                    stb       <instrsize      ; the instruction is also 4 bytes long
                    lbsr      FindRegInTable  ; look the register up in the table
                    lbcs      RegisterNameErr ; branch if it is not there to report the register name
                    sta       <temppostbyte   ; start the postbyte with the register bits
                    bsr       synchk          ; a comma must follow the register
                    bsr       getbit          ; get the source bit number
                    orb       <temppostbyte   ; merge it into bits 0 to 2 of the postbyte
                    stb       <temppostbyte   ; save the postbyte so far
                    bsr       synchk          ; a comma must follow the source bit
                    bsr       getbit          ; get the destination bit number
                    lslb                      ; move it up to bits 3 to 5
                    lslb                      ; second of the three shifts
                    lslb                      ; third of the three shifts
                    orb       <temppostbyte   ; merge it into the postbyte
                    stb       <temppostbyte   ; save the finished postbyte
                    bsr       synchk          ; a comma must follow the destination bit
                    lbsr      ParseMemOperand ; work out the address
                    lda       #$04            ; the instruction is always 4 bytes long
                    sta       <instrsize      ; undo what the address code added to the size
                    lda       <addrsize       ; get the address size flag
                    ble       AddressModeErr  ; branch if not direct to report the address mode
                    bra       fixpost1        ; put the postbyte ahead of the address

* get a bit number, which must be 0 to 7 or it is out of range
getbit              lbsr      ParseByteOperand ; evaluate the bit number
                    cmpd      #7              ; is it within a byte
                    bls       TypeF5          ; branch if so
                    ldb       #13             ; error 13 is out of range
                    bra       TypeFx          ; abandon the instruction and report it

* check for a comma and report an expression syntax error if there is none
synchk              lda       ,x+             ; get the next character of the operand
                    cmpa      #',             ; is it a comma
                    bne       TypeF6          ; branch if not
TypeF5              rts                       ; return to the caller

TypeF6              ldb       #06             ; error 6 is expression syntax
TypeFx              leas      2,s             ; drop the return address to the type F code
                    leax      -1,x            ; step back to the offending character
                    lbra      ReportError     ; report the error and return to the dispatcher

* registers for BAND and so on: 2 bytes of name, then the postbyte bits
BTable              fcb       'E,00,$C0       ; register E
                    fcb       'A,00,$80       ; register A
                    fcb       'B,00,$40       ; register B
                    fcb       'C,'C,$00       ; the condition codes
* end of type F

* type 5: fixed inherent instructions (no choice of register)
HandleInherent      inc       <instrsize      ; count the opcode byte
* clear the operand flag, which takes one instruction on the 6309
                    IFNE      H6309           ; use the 6309 instruction where there is one
                    aim       #^Operand,<printflags ; show that the line has no operand field
                    ELSE
                    ldb       <printflags     ; get the print flags
                    andb      #^Operand       ; clear the operand present flag
                    stb       <printflags     ; show that the line has no operand field
                    ENDC
FixedReturn         rts                       ; return to the dispatcher

* type 6: LEA (indexed mode only)
HandleLea           inc       <instrsize      ; count the opcode byte
                    lbsr      ParseMemOperand ; work out the indexed address
                    lda       <indexdone      ; was it an indexed address
                    bne       FixedReturn     ; branch if so as all is well
                    ldd       #$1212          ; otherwise use two NOP instructions
                    std       <opcode         ; store them in place of the instruction
                    ldb       #$02            ; the size of the two NOP instructions
                    stb       <instrsize      ; set the instruction size
AddressModeErr      ldb       #12             ; error 12 is address mode
                    lbra      ReportError     ; report it and return from there

* type 7: TFR, EXG, TFM and the register to register instructions
HandleRegToReg      inc       <instrsize      ; count the opcode byte
                    inc       <instrsize      ; count the postbyte
                    lbsr      FindNextField   ; find the operand field
                    lbsr      FindRegister    ; look up the first register
                    bcs       RegisterNameErr ; branch if it is not a register name
                    lda       <opcode         ; get the opcode
                    suba      #$38            ; is it one of the TFM opcodes $38 to $3B
                    sta       <temppostbyte   ; keep the result which is negative if not TFM
                    bmi       GetRegComma     ; branch if not TFM
                    cmpb      #4              ; is the register one of D X Y U or S
                    bls       r0mode          ; branch if so to look for a plus or minus sign
BadRegisterErr      comb                      ; flag the error
RegisterNameErr     ldb       #15             ; error 15 is register name
ReportRegErr        lbra      ReportError     ; report the error and return from there

* the first TFM register is allowed: look for a plus or minus sign
r0mode              lda       ,x+             ; get the character after the source register
                    cmpa      #'+             ; does the source count up
                    beq       tfmdec1         ; branch if so to expect the r+,r form
                    cmpa      #'-             ; does the source count down
                    bne       ckcomma         ; branch if not to expect the r,r+ form
* the TFM opcode from the table is $3B
tfmdec2             dec       <opcode         ; first of two steps down to $39 for r-,r-
tfmdec1             dec       <opcode         ; $3A for r+,r or $39 for r-,r-
* make sure a comma follows
GetRegComma         lda       ,x+             ; get the character after the first register
ckcomma             cmpa      #',             ; is it a comma
                    bne       BadRegisterErr  ; branch if not to report the register name
                    stb       <operandbytes   ; save the code of the first register
                    lbsr      FindNextField   ; skip any spaces before the second register
                    lbsr      FindRegister    ; look up the second register
                    bcs       RegisterNameErr ; branch if it is not a register name
                    tst       <temppostbyte   ; is this TFM
                    bmi       chkspc          ; branch if not
                    cmpb      #4              ; is the register one of D X Y U or S
                    bhi       BadRegisterErr  ; branch if not to report the register name
* the second TFM register is allowed: look for a plus or minus sign
                    lda       ,x+             ; get the character after the destination register
tfm39               cmpa      #'-             ; does the destination count down
                    bne       tfm38           ; branch if not
                    lda       #$39            ; the opcode for r-,r-
                    bra       verify          ; check that the source counts down too

tfm38               cmpa      #'+             ; does the destination count up
                    bne       tfm3a           ; branch if not
                    lda       #$3A            ; the opcode set when the source counts up
                    cmpa      <opcode         ; does the source count up as well
                    bne       tfm3b           ; branch if not
                    lda       #$38            ; the opcode for r+,r+
                    sta       <opcode         ; save it as the opcode
                    bra       chkspc          ; check that the operand ends here

tfm3b               inca                      ; the opcode for r,r+ is $3B
verify              cmpa      <opcode         ; does it match the form of the source
                    beq       chkspc          ; branch if so
tfmerr              comb                      ; flag the error
                    ldb       #12             ; error 12 is address mode
                    bra       ReportRegErr    ; report it and return from there

tfm3a               lda       #$3A            ; the opcode for r+,r
                    cmpa      <opcode         ; does the source count up
                    bne       tfmerr          ; branch if not as this form does not exist
                    leax      -1,x            ; step back to the character after the register
chkspc              lbsr      CheckOperandEnd ; a space or carriage return must follow
* all the register to register instructions: check the sizes
chksz               lda       <operandbytes   ; get the code of the source register
                    pshs      d               ; save the source and destination codes
                    cmpa      #12             ; is the source the zero register
                    beq       BuildRegPostbyte ; branch if so as it suits either size
                    eora      1,s             ; find the bits in which the codes differ
                    anda      #%00001000      ; keep the bit that marks an 8 bit register
                    beq       BuildRegPostbyte ; branch if the sizes match
                    anda      ,s              ; is the source the 8 bit register
                    bne       sizerr          ; branch if so as 8 to 16 bits is never allowed
                    lda       <opcode         ; get the opcode as 16 to 8 bits may be allowed
                    cmpa      #$1E            ; is this EXG
                    bne       sizewarn        ; branch if not as the rest only deserve a warning
sizerr              ldb       #16             ; error 16 is register sizes
                    leas      $02,s           ; drop the two register codes
                    bra       ReportRegErr    ; report it and return from there

sizewarn            inc       <linewarnings   ; warn that the register sizes differ
* build the postbyte
* entry: the source and destination register codes are on the stack
BuildRegPostbyte    puls      a               ; recover the source register code
                    lsla                      ; move it to the high half of the byte
                    lsla                      ; second of the four shifts
                    lsla                      ; third of the four shifts
                    lsla                      ; fourth of the four shifts
                    ora       ,s+             ; merge in the destination code and drop it
                    sta       <postbyte       ; save it as the postbyte
                    rts                       ; return to the dispatcher

* type 9: long branches except LBRA and LBSR
HandleLongCond      lda       #$04            ; a prefix and an opcode and a 16 bit offset
                    sta       <instrsize      ; set the instruction size
                    leax      -1,x            ; step back to the B of the mnemonic
                    ldb       #19             ; the number of short branches in the table
                    leay      >ShortBranchOps,pc ; point at the first short branch
                    lbsr      SearchMnemonics ; look the mnemonic up without its L
                    bcc       SetLongCondOpcode ; branch if it was found
                    leas      2,s             ; drop the return address to the dispatcher
                    lbra      BadMnemonicErr  ; report a bad instruction

SetLongCondOpcode   lda       ,y              ; get the opcode of the short branch
                    sta       <opcode         ; the long form uses it after the prefix
                    bra       CalcLongOffset  ; work out the 16 bit offset

* type A: short branches
HandleShortBranch   lda       #$02            ; an opcode and an 8 bit offset
                    sta       <instrsize      ; set the instruction size
                    lbsr      ParseWordOperand ; evaluate the branch target
                    subd      <codeaddress    ; make it relative to this instruction
                    subd      #$0002          ; allow for the size of the branch itself
                    cmpd      #127            ; is it too far forward
                    bgt       BranchRangeErr  ; branch if so
                    cmpd      #-128           ; is it within reach backward
                    bge       StoreShortOffset ; branch if so
BranchRangeErr      ldb       #13             ; error 13 is out of range
                    lbsr      ReportError     ; report it and carry on
                    ldb       #-2             ; make it a branch to itself instead
StoreShortOffset    stb       <postbyte       ; save the branch offset
                    rts                       ; return to the dispatcher

* type B: pseudo ops that may have a label
HandleDataPseudo    leau      <DataOpTable,pc ; point at the type B jump table
                    bra       JumpToPseudo    ; jump through it

* type C: pseudo ops that may not have a label
HandleNoLabelOp     ldb       <printflags     ; get the print flags
                    bitb      #Label          ; does this line have a label
                    beq       UseNoLabelTable ; branch if not
                    ldb       #25             ; error 25 is label not allowed
                    lbsr      ReportError     ; report it and carry on
UseNoLabelTable     leau      <DirectiveTable,pc ; point at the type C jump table
JumpToPseudo        lbsr      FindNextField   ; find the operand field
                    ldb       <opcode         ; get the number of the pseudo op
                    lslb                      ; two bytes for each entry
                    ldd       b,u             ; get the offset of its routine from the table
                    jmp       d,u             ; jump to the routine

* type D: conditionals (IFEQ and so on)
HandleIfPseudo      leau      <ConditionalTable,pc ; point at the type D jump table
                    bra       JumpToPseudo    ; jump through it

* jump table for type B, the pseudo ops that make data or set values
DataOpTable         fdb       HandleRMB-DataOpTable ; RMB reserves memory
                    fdb       HandleFCC-DataOpTable ; FCC forms a character string
                    fdb       HandleFDB-DataOpTable ; FDB forms double byte constants
                    fdb       HandleFCS-DataOpTable ; FCS forms a string with the high bit set on its last character
                    fdb       HandleFCB-DataOpTable ; FCB forms byte constants
                    fdb       HandleEQU-DataOpTable ; EQU gives a symbol a fixed value
                    fdb       HandleMOD-DataOpTable ; MOD starts a module
                    fdb       HandleEMOD-DataOpTable ; EMOD ends a module
                    fdb       HandleSET-DataOpTable ; SET gives a symbol a value that can change
                    fdb       HandleOS9-DataOpTable ; OS9 makes a system call

* jump table for type C, the pseudo ops that take no label
DirectiveTable      fdb       HandleOrg-DirectiveTable ; ORG sets the address
                    fdb       HandleEnd-DirectiveTable ; END ends the source
                    fdb       HandleNam-DirectiveTable ; NAM sets the program name
                    fdb       HandleOpt-DirectiveTable ; OPT sets the assembler options
                    fdb       HandleTtl-DirectiveTable ; TTL sets the title
                    fdb       HandlePag-DirectiveTable ; PAG starts a new page
                    fdb       HandleSpc-DirectiveTable ; SPC leaves blank lines
                    fdb       HandleSetdp-DirectiveTable ; SETDP sets the direct page
                    fdb       HandleUse-DirectiveTable ; USE includes another source file

* jump table for type D, the conditionals
ConditionalTable    fdb       HandleIfeq-ConditionalTable ; IFEQ tests for zero
                    fdb       HandleIfne-ConditionalTable ; IFNE tests for not zero
                    fdb       HandleIflt-ConditionalTable ; IFLT tests for less than zero
                    fdb       HandleIfle-ConditionalTable ; IFLE tests for zero or less
                    fdb       HandleIfge-ConditionalTable ; IFGE tests for zero or more
                    fdb       HandleIfgt-ConditionalTable ; IFGT tests for more than zero
                    fdb       HandleIfp1-ConditionalTable ; IFP1 tests for the first pass
                    IFNE      NEWDEF          ; include the symbol conditionals if wanted
                    fdb       Lidef-ConditionalTable ; IFDEF tests for a defined symbol
                    fdb       Lndef-ConditionalTable ; IFNDF tests for an undefined symbol
                    ENDC                      ; NEWDEF

* work out the offset for LBRA, LBSR and the other long branches
CalcLongOffset      lbsr      ParseWordOperand ; work out the address to branch to
                    subd      <codeaddress    ; make it relative to the current code address
                    subb      <instrsize      ; and then to the end of this instruction
                    sbca      #$00            ; carry the borrow into the high byte
                    std       <postbyte       ; save it as the branch offset
                    cmpd      #127            ; is it too far forward for a short branch
                    bgt       LongOffsetDone  ; branch if so
                    cmpd      #-128           ; is it too far back for a short branch
                    blt       LongOffsetDone  ; branch if so
                    inc       <linewarnings   ; warn that a short branch would do
LongOffsetDone      rts                       ; return to the caller

* type 8: push and pull registers on a stack
HandlePushPull      ldb       #$02            ; these instructions are always two bytes
                    stb       <instrsize      ; save that as the instruction size
                    lbsr      FindNextField   ; find the first register name
StackRegLoop        bsr       FindRegister    ; get the mask bit for this register
                    lbcs      RegisterNameErr ; branch if it is not a register name
                    ora       <postbyte       ; add it to the registers already named
                    sta       <postbyte       ; save it as the postbyte
                    lda       ,x+             ; get the character after the name
                    cmpa      #',             ; does another register follow
                    beq       StackRegLoop    ; branch if so
                    leax      -1,x            ; go back to the character that ended the list
                    rts                       ; return to the caller


* entry: X=start of the register name in the source
* exit:  A=mask bit for a push or pull
*        B=register number for EXG and TFR
FindRegister        leay      <RegisterTable,pc ; point at the register names
                    ldb       #16             ; there are 16 names to try
* the BAND group enters here with its own table in Y and entry count in B
FindRegInTable      pshs      x               ; save the start of the name in the source
RegNameLoop         lda       ,y              ; get the first character of this table name
                    beq       NextRegName     ; branch if this entry is empty
                    cmpa      ,x+             ; does the source character match
                    beq       RegCharMatches  ; branch if so
                    eora      #$20            ; change the case of the table character
                    cmpa      -1,x            ; does it match now
                    bne       NextRegName     ; branch if not
* the first character matches, so try the second
RegCharMatches      lda       1,y             ; get the second character of the table name
                    beq       FoundRegister   ; branch if the name has only one
                    cmpa      ,x+             ; does the second source character match
                    beq       FoundRegister   ; branch if so
                    adda      #$20            ; make the table character lowercase
                    cmpa      -1,x            ; does it match now
                    beq       FoundRegister   ; branch if so
* this is not the register we want, so try the next one
NextRegName         ldx       ,s              ; go back to the start of the name in the source
                    leay      3,y             ; move to the next table entry
                    decb                      ; count this entry as tried
                    bne       RegNameLoop     ; loop until every name has been tried
                    orcc      #Carry          ; flag that it is not a register name
                    puls      pc,x            ; restore the source pointer and return

* found the register name we wanted
FoundRegister       decb                      ; turn the count left into the register number
                    leas      2,s             ; drop the saved source pointer
                    lda       2,y             ; get the mask bit for a push or pull
                    andcc     #^Carry         ; flag that the name was found
                    rts                       ; return to the caller

* register table: 2 bytes for the name, then 1 byte for its push or pull mask
* the entries run from register 15 down to 0, so the position of each one
* gives the number used by register to register operations such as TFR
RegisterTable       fcb       'F,00,$00       ; F is register 15 and cannot be stacked
                    fcb       'E,00,$00       ; E is register 14 and cannot be stacked
                    fcb       00,00,$00       ; register 13 is a second zero register with no name
                    fcb       '0,00,$00       ; the zero register is register 12
                    fcb       'D,'P,$08       ; DP is register 11
                    fcb       'C,'C,$01       ; CC is register 10
                    fcb       'B,00,$04       ; B is register 9
                    fcb       'A,00,$02       ; A is register 8
                    fcb       'V,00,$00       ; V is register 7 and cannot be stacked here
                    fcb       'W,00,$00       ; W is register 6 and cannot be stacked here
                    fcb       'P,'C,$80       ; PC is register 5
                    fcb       'S,00,$40       ; S is register 4 and shares its mask bit with U
                    fcb       'U,00,$40       ; U is register 3
                    fcb       'Y,00,$20       ; Y is register 2
                    fcb       'X,00,$10       ; X is register 1
                    fcb       'D,00,$06       ; D is register 0 and stacks both A and B

* memory operands: indexed, extended and direct page addressing
ParseMemOperand     lbsr      FindNextField   ; find the start of the operand
                    bsr       CheckSizePrefix ; check for a forced address size
                    cmpa      #'[             ; is this indirect addressing
                    bne       CheckZeroOffset ; branch if not
                    inc       <indirect       ; flag indirect addressing
                    leax      1,x             ; skip the opening bracket
                    lda       ,x              ; get the character after it
                    bsr       CheckSizePrefix ; check for a forced address size inside the brackets
CheckZeroOffset     cmpa      #',             ; is it an index register with no offset
                    lbeq      NoOffsetIndex   ; branch if so
* the first character is not a comma
                    ldb       1,x             ; get the second character
                    cmpb      #',             ; was the first one a name by itself
                    bne       ParseOffset     ; branch if not
                    anda      #$DF            ; make the name uppercase
                    cmpa      #'A             ; is the offset in A
                    beq       MaskA           ; branch if so
                    cmpa      #'B             ; is the offset in B
                    beq       MaskB           ; branch if so
                    cmpa      #'D             ; is the offset in D
                    beq       MaskD           ; branch if so
                    cmpa      #'E             ; is the offset in E
                    beq       MaskE           ; branch if so
                    cmpa      #'F             ; is the offset in F
                    beq       MaskF           ; branch if so
                    cmpa      #'W             ; is the offset in W
                    beq       MaskW           ; branch if so
* not an accumulator offset, so try for a number or a label
ParseOffset         lbsr      ParseWordOperand ; work out the address or offset
                    bcc       SaveOffset      ; branch if it is good
                    clra                      ; use zero in place of a bad expression
                    clrb                      ; clear the low byte too
SaveOffset          std       <numhigh        ; save the address or offset
                    lda       ,x              ; get the character after the expression
                    cmpa      #',             ; does an index register follow
                    lbeq      OffsetIndexed   ; branch if so
                    ldb       <indirect       ; is this indirect addressing
                    bne       UseExtended     ; branch if so as it needs a full address
                    ldb       <addrsize       ; was the address size forced
                    bmi       UseExtended     ; branch if extended was asked for
                    bne       UseDirectPage   ; branch if direct page was asked for
                    lda       <numhigh        ; get the page of the address
                    cmpa      <setdpvalue     ; is it the current direct page
                    beq       UseDirectPage   ; branch if so to save a byte
                    bra       UseExtended     ; use extended addressing for any other page

* check for > or <, which force extended or direct page addressing
* sets addrsize to $FF for > and to $01 for <
* entry: A=character to check from the source
CheckSizePrefix     ldb       #$FF            ; assume a 16 bit address
                    cmpa      #'>             ; is 16 bit addressing asked for
                    beq       SetAddrSize     ; branch if so
                    cmpa      #'<             ; is 8 bit addressing asked for
                    bne       SizePrefixDone  ; branch if not
                    ldb       #$01            ; flag an 8 bit address
SetAddrSize         stb       <addrsize       ; save the address size
                    leax      1,x             ; skip the size character
                    lda       ,x              ; get the character after it
SizePrefixDone      rts                       ; return to the caller

* an offset in A comes here
MaskA               ldb       #%10000110      ; postbyte for an offset in A
                    bra       SkipAccumulator ; go and get the index register

* an offset in B comes here
MaskB               ldb       #%10000101      ; postbyte for an offset in B
                    bra       SkipAccumulator ; go and get the index register

* an offset in D comes here
MaskD               ldb       #%10001011      ; postbyte for an offset in D
                    bra       SkipAccumulator ; go and get the index register

* an offset in E comes here
MaskE               ldb       #%10000111      ; postbyte for an offset in E
                    bra       SkipAccumulator ; go and get the index register

* an offset in F comes here
MaskF               ldb       #%10001010      ; postbyte for an offset in F
                    bra       SkipAccumulator ; go and get the index register

* an offset in W comes here
MaskW               ldb       #%10001110      ; postbyte for an offset in W
SkipAccumulator     leax      1,x             ; skip the accumulator name
                    bra       GetIndexBase    ; go and get the index register

* extended and extended indirect addressing
UseExtended         ldd       <numhigh        ; get the full address
                    inc       <instrsize      ; count the high byte of the address
                    inc       <instrsize      ; count the low byte too
                    inc       <linewarnings   ; warn that extended addressing is used
                    tst       <indirect       ; is this indirect addressing
                    bne       ExtendedIndirect ; branch if so as it needs a postbyte
                    std       <postbyte       ; save the address after the opcode
* the 6309 oim leaves B alone, and no caller needs the opcode in B
                    IFNE      H6309           ; use the shorter 6309 instruction if possible
                    oim       #%00110000,<opcode ; change the opcode to its extended form
                    ELSE
                    ldb       #%00110000      ; opcode bits for extended addressing
                    orb       <opcode         ; add them to the opcode
                    stb       <opcode         ; save the extended opcode
                    ENDC
                    rts                       ; return to the caller

* extended indirect, for example JMP [$2000]
ExtendedIndirect    std       <operandbytes   ; save the address after the postbyte
                    ldb       #%10011111      ; postbyte for extended indirect
                    stb       <postbyte       ; save the postbyte
                    lbra      FinishIndexed   ; finish it as an indexed instruction

* direct page addressing
UseDirectPage       inc       <instrsize      ; count the address byte
                    ldb       #$01            ; flag a direct page address
                    stb       <addrsize       ; save that for the 6309 bit instructions
                    ldb       <numlow         ; get the low byte of the address
                    stb       <postbyte       ; save it after the opcode
                    ldb       <opcode         ; get the opcode
                    bitb      #%11110000      ; is it already in direct page form
                    beq       DirectPageDone  ; branch if so
                    orb       #%00010000      ; change the opcode to its direct page form
                    stb       <opcode         ; save the new opcode
DirectPageDone      rts                       ; return to the caller

* comes here if the first character is a comma, after any opening bracket
NoOffsetIndex       leax      1,x             ; skip the comma
                    clra                      ; there is no offset
                    clrb                      ; clear the low byte too
                    std       <numhigh        ; save the zero offset
                    ldd       ,x              ; get the next two characters
                    cmpd      #'-*256+'-      ; is this a decrement by two
                    beq       PreDecByTwo     ; branch if so
                    cmpa      #'-             ; is this a decrement by one
                    beq       PreDecByOne     ; branch if so
                    bsr       FindIndexReg    ; find the index register
                    lbcs      CheckPCOrW      ; branch if it is not one of X Y U or S
* found the index register
                    stb       <postbyte       ; save the register bits in the postbyte
                    ldd       ,x              ; get the two characters after the register
                    cmpd      #'+*256+'+      ; is this an increment by two
                    beq       PostIncByTwo    ; branch if so
                    cmpa      #'+             ; is this an increment by one
                    beq       PostIncByOne    ; branch if so
                    lbra      PickOffsetSize  ; treat it as an indexed address with a zero offset

* decrement by two
PreDecByTwo         leax      1,x             ; skip the first minus sign
                    ldb       #%10000011      ; postbyte for a decrement by two
                    bra       GetIndexBase    ; go and get the index register

* decrement by one
PreDecByOne         bsr       RejectIndirect  ; report an error if this is indirect
                    ldb       #%10000010      ; postbyte for a decrement by one
GetIndexBase        stb       <postbyte       ; save the mode in the postbyte
                    leax      1,x             ; skip the comma or minus sign
                    bsr       FindIndexReg    ; find the index register
                    bcc       MergeIndexBase  ; branch if it was found
*
* check for W, which is only allowed with a decrement by two. The other
* decrement and the accumulator offsets come here too, and are errors.
                    lda       ,x              ; get the register name again
                    anda      #$5F            ; make it uppercase
                    cmpa      #'W             ; is it W
                    bne       Noway           ; branch if not
                    ldb       <postbyte       ; get the mode from the postbyte
                    cmpb      #%10000011      ; is it a decrement by two
                    bne       Noway           ; branch if not as W allows nothing else here
                    leax      1,x             ; skip the register name
                    tst       <indirect       ; is this indirect addressing
                    beq       NormWMn         ; branch if not
                    ldb       #%11100000      ; postbyte for W decrement without its indirect bit
                    stb       <postbyte       ; save the postbyte
                    bra       FinishIndexed   ; go and finish the instruction

NormWMn             ldb       #%11101111      ; postbyte for a decrement of W
                    stb       <postbyte       ; save the postbyte
                    bra       FinishIndexed   ; go and finish the instruction

Noway               orcc      #Carry          ; flag an error
* end of the check for W
IndexRegErr         ldb       #19             ; the index register error message
                    lbsr      ReportError     ; report the error
                    clrb                      ; add no register bits to the postbyte
MergeIndexBase      orb       <postbyte       ; add the mode to the register bits
                    stb       <postbyte       ; save the postbyte
                    bra       FinishIndexed   ; go and finish the instruction

* increment by two
PostIncByTwo        ldb       #%10000001      ; postbyte bits for an increment by two
                    leax      1,x             ; skip the first plus sign
                    bra       MergePostInc    ; go and add them to the postbyte

* increment by one
PostIncByOne        bsr       RejectIndirect  ; report an error if this is indirect
                    ldb       #%10000000      ; postbyte bits for an increment by one
MergePostInc        leax      1,x             ; skip the last plus sign
                    orb       <postbyte       ; add the mode to the register bits
                    stb       <postbyte       ; save the postbyte
                    bra       FinishIndexed   ; go and finish the instruction

* an increment or decrement by one is illegal with indirect addressing
RejectIndirect      tst       <indirect       ; is this indirect addressing
                    beq       IndexedReturn   ; branch if not as the mode is allowed
                    ldb       #12             ; the address mode error message
                    lbra      ReportError     ; report the error and return from there

* exit: B=postbyte bits for the index register (X, Y, U or S)
*       carry set if it is not one of those
FindIndexReg        lda       ,x+             ; get the register name
                    anda      #$5F            ; make it uppercase
                    clrb                      ; the register bits for X are zero
                    cmpa      #'X             ; is it X
                    beq       GotIndexReg     ; branch if so
                    ldb       #%00100000      ; register bits for Y
                    cmpa      #'Y             ; is it Y
                    beq       GotIndexReg     ; branch if so
                    lslb                      ; shift them into the register bits for U
                    cmpa      #'U             ; is it U
                    beq       GotIndexReg     ; branch if so
                    ldb       #%01100000      ; register bits for S
                    cmpa      #'S             ; is it S
                    bne       NotIndexReg     ; branch if not
GotIndexReg         andcc     #^Carry         ; flag that the register was found
                    rts                       ; return to the caller

NotIndexReg         leax      -1,x            ; go back to the unknown name
                    orcc      #Carry          ; flag that it is not an index register
IndexedReturn       rts                       ; return to the caller

* the last part of indexed addressing
* this sets the indexed bit in the opcode itself, and the indirect bit in the
* postbyte. Both of these are compatible with the 6309 modes that use W as the
* index register, so this routine does not have to be changed for them.
* an oim would do here on the 6309, as nothing needs the opcode in B afterwards
FinishIndexed       ldb       #%00100000      ; opcode bit for indexed addressing
                    orb       <opcode         ; add it to the opcode
                    stb       <opcode         ; save the indexed opcode
                    inc       <instrsize      ; count the postbyte
                    inc       <indexdone      ; flag that the indexed address is done
                    tst       <indirect       ; is this indirect addressing
                    beq       CheckOperandEnd ; branch if not
* an oim would do here too
                    ldb       #%00010000      ; postbyte bit for indirect addressing
                    orb       <postbyte       ; add it to the postbyte
                    stb       <postbyte       ; save the postbyte
                    lda       ,x+             ; get the next character
                    cmpa      #']             ; is it the closing bracket
                    beq       CheckOperandEnd ; branch if so
                    ldb       #20             ; the missing bracket error message
                    bra       ReportOperandErr ; go and report it

CheckOperandEnd     lda       ,x              ; get the character after the operand
                    cmpa      #C$SPAC         ; does a space end the operand
                    beq       IndexedReturn   ; branch if so
                    cmpa      #C$CR           ; does the line end here
                    beq       IndexedReturn   ; branch if so
IndexModeErr        ldb       #12             ; the address mode error message
ReportOperandErr    lbra      ReportError     ; report the error and return from there

OffsetIndexed       leax      1,x             ; skip the comma
                    bsr       FindIndexReg    ; find the index register
                    bcs       CheckPCOrW      ; branch if not found to try PC and W
                    orb       <postbyte       ; add the register bits to the postbyte
                    stb       <postbyte       ; save the postbyte
PickOffsetSize      ldd       <numhigh        ; get the offset
                    tst       <addrsize       ; was the offset size forced
                    bmi       SetWordOffset   ; branch if 16 bits were asked for
                    bne       SetByteOffset   ; branch if 8 bits were asked for
* the 6309 can test the offset without loading it again
                    IFNE      H6309           ; use the shorter 6309 instruction if possible
                    tstd                      ; is the offset zero
                    ELSE
                    ldd       <numhigh        ; is the offset zero
                    ENDC
                    bne       TryFiveBitOffset ; branch if not
                    ldb       #%10000100      ; postbyte bits for no offset
                    bra       MergeIndexPostbyte ; go and add the register bits

TryFiveBitOffset    tst       <indirect       ; is this indirect addressing
                    bne       TryByteOffset   ; branch if so as it has no 5 bit offset
                    cmpd      #15             ; is it too big for 5 bits
                    bgt       TryByteOffset   ; branch if so
                    cmpd      #-16            ; is it too negative for 5 bits
                    blt       TryByteOffset   ; branch if so
                    andb      #%00011111      ; keep the 5 bits of the offset
                    bra       MergeIndexPostbyte ; go and add the register bits

TryByteOffset       cmpd      #127            ; is the offset over 127
                    bgt       SetWordOffset   ; use a 16 bit offset if so
                    cmpd      #-128           ; is it under -128
                    blt       SetWordOffset   ; use a 16 bit offset if so
SetByteOffset       stb       <operandbytes   ; save the 8 bit offset after the postbyte
                    inc       <instrsize      ; count the offset byte
                    ldb       #$88            ; postbyte for an 8 bit offset
                    bra       MergeIndexPostbyte ; merge it with the register bits

SetWordOffset       std       <operandbytes   ; save the 16 bit offset after the postbyte
                    inc       <instrsize      ; count both bytes of the offset
                    inc       <instrsize      ; this is the second
                    ldb       #$89            ; postbyte for a 16 bit offset
MergeIndexPostbyte  orb       <postbyte       ; merge in the index register bits
                    stb       <postbyte       ; save the finished postbyte
                    bra       FinishIndexed   ; finish the indexed instruction

CheckPCOrW          ldd       ,x              ; get the next two characters of the source
                    IFNE      H6309           ; if building for the 6309
                    andd      #$5F5F          ; force both to uppercase
                    ELSE
                    anda      #$5F            ; force the first to uppercase
                    andb      #$5F            ; force the second to uppercase
                    ENDC
                    cmpd      #'P*256+'C      ; is the base register PC
                    beq       GotPC           ; branch if so
                    cmpa      #'W             ; is it W
                    lbne      IndexRegErr     ; report a bad index register if not
                    leax      1,x             ; step past the W
                    ldd       <numhigh        ; get the offset
                    beq       TryWplus        ; with no offset look for the other W modes
                    std       <operandbytes   ; save the 16 bit offset after the postbyte
                    inc       <instrsize      ; count both bytes of the offset
                    inc       <instrsize      ; this is the second
                    tst       <indirect       ; is this indirect
                    bne       DoInd2          ; branch if so
                    ldb       #%10101111      ; postbyte for an offset from W
                    bra       SaveMsk         ; save it and finish

DoInd2              ldb       #%10110000      ; postbyte for an indirect offset from W
                    bra       SaveMsk         ; save it and finish

TryWplus            ldd       ,x              ; get the two characters after the W
                    cmpd      #'+*256+'+      ; is it a double increment
                    beq       DoWplus         ; branch if so
                    cmpa      #'+             ; is it a single increment
                    lbeq      IndexModeErr    ; W cannot do that so report the address mode
                    cmpa      #C$SPAC         ; does a space end the operand
                    beq       JustW           ; branch if so for plain W
                    cmpa      #C$CR           ; is it the end of the line
                    beq       JustW           ; branch if so for plain W
                    cmpa      #']             ; is it the end of an indirect address
                    lbne      IndexModeErr    ; report the address mode if not
JustW               tst       <indirect       ; is this indirect
                    bne       DoInd           ; branch if so
                    ldb       #%10001111      ; postbyte for plain W
SaveMsk             stb       <postbyte       ; save the postbyte
                    lbra      FinishIndexed   ; finish the indexed instruction

DoInd               ldb       #%10010000      ; postbyte for indirect through W
                    bra       SaveMsk         ; save it and finish

DoWplus             leax      2,x             ; step past the two plus signs
                    tst       <indirect       ; is this indirect
                    bne       Indplus         ; branch if so
                    ldb       #%11001111      ; postbyte for W with a double increment
                    bra       SaveMsk         ; save it and finish

Indplus             ldb       #%11010000      ; postbyte for indirect W with a double increment
                    bra       SaveMsk         ; save it and finish

* indexed from PC or PCR, which mean the same thing here
GotPC               leax      2,x             ; step past the PC
                    lda       ,x              ; get the next character
                    anda      #$5F            ; force it to uppercase
                    cmpa      #'R             ; is it the R of PCR
                    bne       CalcPCOffset    ; branch if not as PC alone means the same
                    leax      1,x             ; step past the R
CalcPCOffset        inc       <instrsize      ; count the first offset byte
                    ldd       <numhigh        ; get the target address
                    subd      <codeaddress    ; make it relative to the start of this line
                    subb      <instrsize      ; allow for the bytes counted so far
                    sbca      #$00            ; carry the borrow into the high byte
                    subd      #$0001          ; allow for the postbyte which is not counted yet
                    tst       <addrsize       ; was an offset size forced
                    bmi       SetPCWordOffset ; branch if 16 bit was asked for
                    beq       SetPCWordOffset ; use 16 bit too if nothing was asked for
                    stb       <operandbytes   ; save the 8 bit offset without checking its range
                    ldb       #$8C            ; postbyte for an 8 bit offset from PC
                    lbra      MergeIndexPostbyte ; merge it and finish

SetPCWordOffset     subd      #$0001          ; allow for the second offset byte
                    inc       <instrsize      ; count the second offset byte
                    std       <operandbytes   ; save the 16 bit offset after the postbyte
                    ldb       #$8D            ; postbyte for a 16 bit offset from PC
                    lbra      MergeIndexPostbyte ; merge it and finish

* RMB pseudo op
HandleRMB           bsr       EvalOrZero      ; work out how many bytes to reserve
                    pshs      d               ; save the size
                    addd      <databytes      ; add it to the data bytes allocated
                    std       <databytes      ; save the new total
                    bsr       TestLabelFlag   ; is there a label on this line
                    beq       GetRMBAddress   ; branch if not
                    lda       #$04            ; symbol type for a data label
                    bsr       SetSymbolType   ; mark the label as data
GetRMBAddress       bsr       GetLocation     ; get the address the space starts at
                    bsr       TestLabelFlag   ; is there a label on this line
                    beq       AddRMBSize      ; branch if not
                    bsr       SetSymbolValue  ; give the label that address
AddRMBSize          addd      ,s++            ; move past the reserved space
SetLocation         sta       <TmpNum         ; save the high byte of the new address
                    lda       <printflags     ; get the print flags
                    anda      #Label          ; keep only the label flag
                    ora       #Operand+Command+PrintPC ; show the operand and mnemonic and address
                    sta       <printflags     ; save the print flags
                    lda       <TmpNum         ; recover the high byte of the address
                    tst       <motorolaopt    ; is this Motorola format
                    beq       SetDataAddress  ; branch if not as OS-9 keeps data apart
                    std       <codeaddress    ; move the code address
                    rts                       ; return to the caller

SetDataAddress      std       <dataaddress    ; move the data address
                    inc       <dataops        ; mark the line as working on data
                    rts                       ; return to the caller

GetLocation         tst       <motorolaopt    ; is this Motorola format
                    beq       GetDataAddress  ; branch if not
                    ldd       <codeaddress    ; there is only the code address to use
                    rts                       ; return it

GetDataAddress      ldd       <dataaddress    ; get the data address
                    std       <listaddress    ; show it in the listing
                    rts                       ; return it

* evaluate the operand of RMB, EQU, SET and ORG
EvalOrZero          lbsr      EvalExpression  ; evaluate the expression
                    bcc       EvalOrZeroDone  ; return its value if it is good
                    lbsr      ReportError     ; report the error the evaluator gave
                    clra                      ; use zero for the value instead
                    clrb                      ; clear the low byte too
EvalOrZeroDone      rts                       ; return the value

* check whether this line has a label
* exit: zero flag clear if there is one, A and B preserved
TestLabelFlag       pshs      a               ; save A
                    lda       <printflags     ; get the print flags
                    bita      #Label          ; is there a label on this line
                    puls      pc,a            ; recover A and return with the answer in the zero flag

SetSymbolType       ldu       <lastsym        ; point at the symbol for this label
                    ldb       8,u             ; get its present type
                    bmi       SymbolTypeDone  ; leave it alone if it is already marked redefined
                    cmpb      #$02            ; is it a SET symbol
                    bne       StoreSymbolType ; store the new type if not
                    cmpa      #$02            ; is the new type SET as well
                    beq       StoreSymbolType ; branch if so as SET may be repeated
                    ora       #$80            ; mark the symbol as redefined
StoreSymbolType     sta       $08,u           ; save the symbol type
SymbolTypeDone      rts                       ; return to the caller

SetSymbolValue      tst       <passnumber     ; which pass is this
                    ble       StoreSymbolValue ; just store the value unless it is the second
                    cmpd      $09,u           ; is the value the same as before
                    beq       SymbolValueDone ; return if so
                    pshs      d               ; save the new value
                    lda       $08,u           ; get the symbol type
                    bmi       KeepNewValue    ; branch if it is already marked redefined
                    cmpa      #$02            ; is it a SET symbol
                    beq       KeepNewValue    ; branch if so as its value may change
                    ldb       #10             ; the phasing error
                    lbsr      ReportError     ; report that the value moved between passes
KeepNewValue        puls      d               ; recover the new value
StoreSymbolValue    std       9,u             ; save the value in the symbol table
SymbolValueDone     rts                       ; return to the caller

* EQU pseudo op
HandleEQU           lda       #$03            ; symbol type for EQU
                    bra       AssignSymbol    ; join the code for SET

* SET pseudo op
HandleSET           lda       #$02            ; symbol type for SET
AssignSymbol        bsr       TestLabelFlag   ; is there a label on this line
                    bne       AssignValue     ; branch if so
                    ldb       #21             ; the needs label error
                    lbsr      ReportError     ; report it
                    bra       AssignDone      ; and finish

AssignValue         bsr       SetSymbolType   ; set the type of the symbol
                    bsr       EvalOrZero      ; evaluate the operand
                    ldu       <lastsym        ; point at the symbol again
                    bsr       SetSymbolValue  ; give it the value
                    std       <listaddress    ; show the value in the listing
                    ldb       #Operand+Command+Label+PrintPC ; show all the fields but no object code
                    stb       <printflags     ; save the print flags
AssignDone          rts                       ; return to the caller

* FCC pseudo op
HandleFCC           lda       ,x+             ; get the opening delimiter
                    pshs      a               ; save it to look for the closing one
                    cmpa      #C$CR           ; is there no string at all
                    beq       ConstDefErr     ; report it if so
                    cmpa      #'/             ; delimiters go no higher than a slash
                    bhi       ConstDefErr     ; report it if this one does
                    bsr       SplitAfterString ; end the operand after the string
CopyFCCLoop         lda       ,x+             ; get the next character of the string
                    cmpa      ,s              ; is it the closing delimiter
                    beq       DropDelimiter   ; finish if so
                    cmpa      #C$CR           ; did the line end first
                    beq       ConstDefErr     ; report it if so
                    lbsr      AddCodeByte     ; add the character to the object code
                    bra       CopyFCCLoop     ; do the next one

ConstDefErr         ldb       #23             ; the const def error
                    lbsr      ReportError     ; report it
DropDelimiter       puls      pc,a            ; drop the delimiter and return

* FCS pseudo op
HandleFCS           lda       ,x+             ; get the opening delimiter
                    pshs      a               ; save it to look for the closing one
                    cmpa      #C$CR           ; is there no string at all
                    beq       ConstDefErr     ; report it if so
                    cmpa      #'/             ; delimiters go no higher than a slash
                    bhi       ConstDefErr     ; report it if this one does
                    bsr       SplitAfterString ; end the operand after the string
CopyFCSLoop         ldd       ,x+             ; get the next character and the one after
                    cmpa      #C$CR           ; did the line end first
                    beq       ConstDefErr     ; report it if so
                    cmpa      ,s              ; is it the closing delimiter
                    beq       DropDelimiter   ; finish if so
                    cmpb      ,s              ; does the closing delimiter come next
                    bne       AddFCSByte      ; branch if not
                    ora       #$80            ; set the high bit of the last character
AddFCSByte          bsr       AddCodeByte     ; add the character to the object code
                    bra       CopyFCSLoop     ; do the next one

SplitAfterString    pshs      x,a             ; save the string start and keep the delimiter to compare
                    leax      -1,x            ; step back to suit the loop
FindDelimiterLoop   leax      1,x             ; step to the next character
                    lda       ,x              ; get it
                    cmpa      #C$CR           ; did the line end without a delimiter
                    beq       CutAfterString  ; branch if so
                    cmpa      ,s              ; is it the closing delimiter
                    bne       FindDelimiterLoop ; keep looking if not
                    leax      1,x             ; step past the delimiter
                    lda       ,x              ; get the character after it
CutAfterString      clr       ,x+             ; put a zero there to end the operand
                    stx       <afterfield     ; save where the rest of the line starts
                    cmpa      #C$CR           ; was it the end of the line
                    bne       SplitStringDone ; branch if not
                    sta       ,x              ; put the carriage return back after the zero
SplitStringDone     puls      pc,x,a          ; recover the string start and return

* FCB pseudo op
HandleFCB           bsr       SplitAfterList  ; end the operand after the list
FCBValueLoop        lbsr      ParseByteOperand ; evaluate the next value as a byte
                    tfr       b,a             ; pass it in A
                    bsr       AddCodeByte     ; add it to the object code
                    lda       ,x+             ; get the character after the value
                    cmpa      #',             ; is there another value
                    beq       FCBValueLoop    ; do it if so
                    leax      -1,x            ; step back to the end of the list
                    rts                       ; return to the caller

* FDB pseudo op
HandleFDB           bsr       SplitAfterList  ; end the operand after the list
FDBValueLoop        lbsr      ParseWordOperand ; evaluate the next value as a word
                    pshs      b               ; save the low byte
                    bsr       AddCodeByte     ; add the high byte to the object code
                    puls      a               ; recover the low byte
                    bsr       AddCodeByte     ; add that as well
                    lda       ,x+             ; get the character after the value
                    cmpa      #',             ; is there another value
                    beq       FDBValueLoop    ; do it if so
                    leax      -1,x            ; step back to the end of the list
                    rts                       ; return to the caller

SplitAfterList      pshs      x               ; save the start of the list
ScanListLoop        lbsr      ParseWordOperand ; evaluate a value only to step past it
                    lda       ,x+             ; get the character after the value
                    cmpa      #',             ; is there another value
                    beq       ScanListLoop    ; step past that too if so
                    clr       -1,x            ; put a zero there to end the operand
                    stx       <afterfield     ; save where the rest of the line starts
                    cmpa      #C$CR           ; was it the end of the line
                    bne       SplitListDone   ; branch if not
                    sta       ,x              ; put the carriage return back after the zero
SplitListDone       puls      pc,x            ; recover the start of the list and return

* add the byte in A to the object code of this line
AddCodeByte         ldb       <instrsize      ; get the number of bytes held so far
                    cmpb      #4              ; is there room for another
                    blo       StoreInstrByte  ; branch if so
                    bsr       FlushCodeBlock  ; send out the four bytes and start again at zero
StoreInstrByte      std       <TmpNum         ; save the byte and its offset
                    tfr       dp,a            ; get the direct page
                    ldb       #opcode         ; point at the opcode where the bytes are held
                    tfr       d,u             ; make that a full address
                    ldd       <TmpNum         ; recover the byte and its offset
                    sta       b,u             ; store the byte
                    inc       <instrsize      ; count it
                    rts                       ; return to the caller

* send out the four bytes held when a fifth is added. This splits long FCB,
* FDB, FCC and FCS lines into blocks, which the G option lists one by one
FlushCodeBlock      pshs      x,d             ; save the byte and the offset and the source pointer
                    ldb       <blocknumber    ; is this the first block of the line
                    bne       FlushLaterBlock ; branch if not
                    ldx       <afterfield     ; point past the constants of this line
                    lbsr      CheckLineComment ; list the line with its comment and write the bytes
                    tst       <allcodeopt     ; should every block be listed
                    beq       HideNextBlock   ; branch if not
                    bra       ShowNextBlock   ; list the next block with its address

FlushLaterBlock     tst       <allcodeopt     ; should every block be listed
                    bne       ListLaterBlock  ; branch if so
                    lda       <listopt        ; get the listing option
                    pshs      a               ; save it
* B is reloaded in FinishLine so ldb #$FF and stb <listopt would be faster
                    clr       <listopt        ; clear the listing option
                    com       <listopt        ; make it $FF to turn the listing off
                    lbsr      FinishLine      ; write the bytes without listing them
                    puls      a               ; recover the listing option
                    sta       <listopt        ; put it back
HideNextBlock       ldb       #NoObjct        ; only write the object code of the next block
                    stb       <printflags     ; save the print flags
                    bra       StartNextBlock  ; start the next block

ListLaterBlock      lbsr      FinishLine      ; write the bytes and list them
ShowNextBlock       ldb       #NoObjct+PrintPC ; list only the address and object code of the next block
                    stb       <printflags     ; save the print flags
StartNextBlock      ldd       <codeaddress    ; get the code address which is now past this block
                    std       <listaddress    ; show it for the next block
                    clr       <instrsize      ; no bytes are held now
                    inc       <blocknumber    ; count the block
                    clr       1,s             ; return zero in B as the new offset
                    puls      pc,x,d          ; recover the byte and source pointer and return

* EMOD pseudo op
HandleEMOD          lbsr      FlushCodeWithCRC ; bring the CRC up to date and write the buffer out
                    ldd       <codebuf        ; get the start of the object code buffer
                    std       <codeptr        ; empty the buffer
                    ldd       <crcvalue       ; get the high two bytes of the CRC
                    coma                      ; complement the first byte
                    comb                      ; complement the second
                    std       <opcode         ; make them the first two bytes to output
                    ldb       <crcvalue+2     ; get the last byte of the CRC
                    comb                      ; complement it too
* the 6309 can do this in one instruction, as A is not needed later
                    IFNE      H6309           ; if building for the 6309
                    aim       #^Operand,<printflags ; there is no operand to show
                    ELSE
                    lda       <printflags     ; get the print flags
                    anda      #^Operand       ; there is no operand to show
                    sta       <printflags     ; save the print flags
                    ENDC
                    bra       SetThreeByteCode ; store the last byte and set the size

* OS9 pseudo op
HandleOS9           ldd       #$103F          ; the two bytes of a SWI2 instruction
                    std       <opcode         ; make them the opcode
                    lbsr      ParseByteOperand ; evaluate the system call number as a byte
SetThreeByteCode    stb       <operandbytes   ; save the call number or the last CRC byte
                    ldb       #3              ; three bytes in all
                    stb       <instrsize      ; save the size
                    rts                       ; return to the caller

* MOD pseudo op, slightly modified 08/25/2020 LCB
HandleMOD           ldd       <codeptr        ; get the next free place in the object code buffer
                    cmpd      <codebuf        ; is the buffer empty
                    beq       NoAdjst         ; branch if so
                    std       <StartCRC       ; start the CRC here to leave out the code before the module
NoAdjst             clra                      ; get a zero word
                    clrb                      ; clear the low byte too
                    stb       <headerparity   ; clear the header parity
                    std       <codeaddress    ; start the code addresses from zero
                    std       <listaddress    ; show zero in the listing
                    std       <dataaddress    ; start the data addresses from zero
                    lbsr      InitCRC         ; start a new CRC
                    lbsr      SplitAfterList  ; end the operand after the list
                    ldd       #M$ID12         ; the two sync bytes of a module
                    bsr       AddParityWord   ; add them to the header
                    bsr       AddHeaderWord   ; add the module size
                    bsr       AddCommaHeaderWord ; add the offset of the module name
                    bsr       ExpectComma     ; step past the comma
                    bsr       WriteHeaderByte ; add the type and language byte
                    bsr       ExpectComma     ; step past the comma
                    bsr       WriteHeaderByte ; add the attributes and revision byte
                    lda       <headerparity   ; get the parity of the header so far
                    coma                      ; complement it to make the check byte
                    bsr       AddHeaderByte   ; add that without changing the parity
                    lda       ,x              ; get the next character
                    cmpa      #',             ; are there more values
                    bne       ExpectCommaDone ; return if not
                    bsr       AddCommaHeaderWord ; add the execution offset then fall in for the data size
AddCommaHeaderWord  bsr       ExpectComma     ; step past the comma
AddHeaderWord       lbsr      ParseWordOperand ; evaluate the next value as a word
AddParityWord       pshs      b               ; save the low byte
                    tfr       a,b             ; take the high byte first
                    bsr       AddParityByte   ; add it to the header
                    puls      b               ; recover the low byte
AddParityByte       tfr       b,a             ; pass the byte in A
                    eorb      <headerparity   ; work it into the header parity
                    stb       <headerparity   ; save the header parity
AddHeaderByte       lbra      AddCodeByte     ; add the byte to the object code and return

WriteHeaderByte     lbsr      ParseByteOperand ; get the byte value of the next header field
                    bra       AddParityByte   ; write it and add it to the header parity

ExpectComma         lda       ,x+             ; take the character after the last field
                    cmpa      #',             ; is it the comma before the next field
                    beq       ExpectCommaDone ; branch if so
                    leax      -1,x            ; step back to the character that is wrong
                    ldb       #23             ; the const def message
                    lbsr      ReportError     ; report the error
                    leas      2,s             ; drop the return into the caller
ExpectCommaDone     rts                       ; return to whoever is left on the stack

* ORG pseudo op
HandleOrg           lbsr      EvalOrZero      ; work out the new address
                    std       <listaddress    ; show it in the listing
                    lbra      SetLocation     ; make it the code or data address

* END pseudo op
HandleEnd           ldb       <printflags     ; get the flags for this line
                    andb      #Label          ; keep only the label flag
                    orb       #Command        ; there is a mnemonic but no operand
                    stb       <printflags     ; save the flags
                    lbsr      BuildListLine   ; list the line now
                    lbsr      CloseSourceFile ; close this file and go back to the previous one
                    bcc       HandleEndDone   ; branch if there was one to go back to
                    leas      4,s             ; drop two return addresses to end the pass
HandleEndDone       rts                       ; return to the line handler or end the pass

* NAM pseudo op
HandleNam           ldb       #39             ; the most characters in a name
                    ldu       <namebuf        ; point at the name buffer
StoreHeading        lbsr      FindNextField   ; find the start of the text
                    lda       <passnumber     ; which pass is this
                    bne       CopyHeadingLoop ; always store the text on the second pass
                    lda       ,u              ; is there a heading from an earlier line
                    bne       StoreHeadingDone ; keep the first one for the first page
CopyHeadingLoop     lda       ,x+             ; get the next character of the text
                    cmpa      #C$CR           ; is it the end of the line
                    beq       EndHeading      ; branch if so
                    sta       ,u+             ; put it in the heading
                    decb                      ; count it against the limit
                    bne       CopyHeadingLoop ; loop until the heading is full
                    lda       #C$CR           ; look for the end of the line
SkipHeadingLoop     cmpa      ,x+             ; is this the end of the line
                    bne       SkipHeadingLoop ; loop until it is
EndHeading          clr       ,u              ; end the heading with a zero
                    leax      -1,x            ; step back to the carriage return
                    ldb       #Operand+Command ; list the mnemonic and the operand only
                    stb       <printflags     ; save the flags
StoreHeadingDone    rts                       ; return to the line handler

* TTL pseudo op
HandleTtl           ldb       #79             ; the most characters in a title
                    ldu       <titlebuf       ; point at the title buffer
                    bra       StoreHeading    ; store it the same way as a name

* PAG pseudo op
HandlePag           lbsr      StartNewPage    ; start a new page
DropLineListing     leas      2,s             ; drop the return so this line is not listed
                    rts                       ; go on to the next source line

* SPC pseudo op
HandleSpc           bsr       GetOptionNumber ; get the number of blank lines
                    bcc       SpaceLines      ; branch if it is a good number
                    ldb       #Operand+Command ; list the mnemonic and the operand only
                    stb       <printflags     ; save the flags
                    rts                       ; return so the bad line is listed

SpaceLines          stb       ,-s             ; keep the number of blank lines on the stack
                    beq       SpaceLinesDone  ; branch if there are none
SpaceLinesLoop      lbsr      PrintBlankLine  ; write a blank line
                    dec       ,s              ; count it
                    bne       SpaceLinesLoop  ; loop until all are written
SpaceLinesDone      leas      1,s             ; drop the count
                    bra       DropLineListing ; leave without listing this line

* OPT pseudo op; the command line options enter at ParseOption
HandleOpt           ldb       #Operand+Command ; list the mnemonic and the operand only
                    stb       <printflags     ; save the flags
                    lbsr      FindNextField   ; find the next option
ParseOption         clr       ,-s             ; assume there is no dash
                    lda       ,x+             ; get the first character of the option
                    cmpa      #'-             ; is it a dash
                    bne       FindOption      ; branch if not
                    com       ,s              ; remember the dash as $FF
                    lda       ,x+             ; get the option letter
FindOption          leau      <OptionTable,pc ; point at the table of on and off options
                    ldb       #8              ; the number of options in the table
                    cmpa      #'a             ; is the letter lowercase
                    blo       FindOptionLoop  ; branch if not
                    suba      #'a-'A          ; make it uppercase
FindOptionLoop      cmpa      ,u++            ; does the letter match this entry
                    beq       SetOptionFlag   ; branch if so
                    decb                      ; count the entry
                    bne       FindOptionLoop  ; loop until the table runs out
                    puls      b               ; take back the dash flag
                    cmpa      #'D             ; is it the page depth
                    beq       SetPageDepth    ; branch if so
                    cmpa      #'W             ; is it the page width
                    beq       SetPageWidth    ; branch if so
                    cmpa      #'L             ; is it the listing option
                    beq       SetListOption   ; branch if so
                    cmpa      #'N             ; is it the narrow listing
                    beq       SetNarrowOption ; branch if so
                    IFNE      DOCASE          ; when symbols can be case sensitive
* the U option controls the case of symbols
                    cmpa      #'U             ; is it the uppercase option
                    bne       OptionListErr   ; branch if not as nothing else is left
                    lda       #$5F            ; the mask that makes symbols uppercase
                    tstb                      ; was there a dash
                    beq       u.opt           ; branch if not
                    lda       #$7F            ; the mask that keeps both cases
u.opt               sta       <casemask       ; use this mask for symbols from now on
                    bra       NextOption      ; look for another option
                    ENDC                      ; DOCASE

* an unknown option letter or a bad number
OptionListErr       ldb       #22             ; the opt list message
                    lbra      ReportError     ; report the error and return

GetOptionNumber     lbsr      ParseNumber     ; convert the number after the letter
                    bcc       GetOptionNumDone ; branch if it is good
                    lbsr      ReportError     ; report whatever number is in B
                    orcc      #Carry          ; tell the caller it failed
GetOptionNumDone    rts                       ; return with the number in D

* an option in the OptionTable table comes here
* a dash on O gives a third state, which means overwrite the object file
* entry: ,s = 0 for no dash or $FF for a dash
*        A = the option letter in uppercase, U = just past its table entry
* the different flag for -O was added by LCB 04/08/2019
SetOptionFlag       cmpa      #'O             ; is it the object file option
                    bne       NotO            ; branch if not
                    lda       ,s              ; was there a dash
                    beq       NotO            ; branch if not
                    dec       ,s              ; make the stored flag 1 instead of 0
NotO                ldb       -1,u            ; get the direct page offset of the flag
                    tfr       dp,a            ; get the direct page for the high byte
                    tfr       d,u             ; point at the flag
                    puls      a               ; take back the dash flag
                    coma                      ; turn no dash into $FF and a dash into 0
                    sta       ,u              ; store the option flag
NextOption          lda       ,x+             ; get the character after the option
                    cmpa      #',             ; is it a comma
                    beq       ParseOption     ; take the next option straight away if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       HandleOpt       ; skip the spaces and take the next option if so
                    leax      -1,x            ; step back to the character that ended the list
                    rts                       ; return to the caller

* option table: the option letter, then the direct page offset of its flag
OptionTable         fcb       'C,condopt      ; list conditionals
                    fcb       'F,formfeedopt  ; use form feeds
                    fcb       'M,motorolaopt  ; use the Motorola format
                    fcb       'G,allcodeopt   ; list every line of a long constant
                    fcb       'E,erroropt     ; print error messages
                    fcb       'S,symtabopt    ; print the symbol table
                    fcb       'I,interactiveopt ; interactive mode
                    fcb       'O,objopt       ; write an object file

* W (page width) option
SetPageWidth        bsr       GetOptionNumber ; get the number of characters in a line
                    bcs       OptionListErr   ; report a bad option if there is no number
                    cmpb      #132            ; is it wider than the listing buffer
                    bls       StorePageWidth  ; branch if it fits
                    ldb       #132            ; use the widest line there is room for
StorePageWidth      stb       <pagewidth      ; save the page width
                    bra       NextOption      ; look for another option

* D (page depth) option
SetPageDepth        bsr       GetOptionNumber ; get the number of lines on a page
                    bcs       OptionListErr   ; report a bad option if there is no number
                    stb       <pageheight     ; save the page height
                    bra       NextOption      ; look for another option

* L (listing) option
SetListOption       tstb                      ; was there a dash
                    beq       TurnListingOn   ; branch if not
                    dec       <listopt        ; turn the listing down one level
                    bra       NextOption      ; look for another option

TurnListingOn       inc       <listopt        ; turn the listing up one level
                    bra       NextOption      ; look for another option

* N (narrow listing) option
SetNarrowOption     inc       <narrowopt      ; ask for the narrow layout
                    lda       #31             ; the width of a narrow listing
                    sta       <pagewidth      ; make it the page width
                    bra       TurnListingOn   ; a narrow listing is still a listing


* SETDP pseudo op
HandleSetdp         lbsr      ParseByteOperand ; get the new direct page number
                    bcs       ShowSetdpValue  ; keep the old one if it is bad
                    stb       <setdpvalue     ; save the new direct page
ShowSetdpValue      clra                      ; make the value 16 bits
                    std       <listaddress    ; show it in the address column
                    ldb       #Operand+Command+PrintPC ; list the address and mnemonic and operand
                    stb       <printflags     ; save the flags
                    inc       <dataops        ; mark the line with a D in the listing
                    rts                       ; return to the line handler

* USE pseudo op
HandleUse           lbsr      FindNextField   ; find the pathname
                    lbsr      OpenSourceFile  ; open the file or give up if it fails
                    fcb       $8c             ; skip the next instruction
BackOverSpace       leax      -1,x            ; step back over one space
                    ldb       -1,x            ; look at the character before this one
                    cmpb      #C$SPAC         ; is it a space
                    beq       BackOverSpace   ; loop back to the end of the pathname
                    ldu       <pathstackptr   ; get the stack of open source paths
                    ldb       <srcpath        ; get the path of the file being read
                    pshu      b               ; save it to go back to later
                    stu       <pathstackptr   ; update the stack pointer
                    sta       <srcpath        ; read from the new file from now on
                    ldb       #Operand+Command ; list the mnemonic and the operand only
                    stb       <printflags     ; save the flags
                    rts                       ; return to the line handler

HandleIfeq          bsr       EvalCondition   ; test the expression for IFEQ
                    bne       SkipCondLines   ; skip the lines unless it is zero
                    rts                       ; return and assemble the lines

HandleIfne          bsr       EvalCondition   ; test the expression for IFNE
                    beq       SkipCondLines   ; skip the lines if it is zero
                    rts                       ; return and assemble the lines

HandleIflt          bsr       EvalCondition   ; test the expression for IFLT
                    bge       SkipCondLines   ; skip the lines unless it is negative
                    rts                       ; return and assemble the lines

HandleIfle          bsr       EvalCondition   ; test the expression for IFLE
                    bgt       SkipCondLines   ; skip the lines if it is above zero
                    rts                       ; return and assemble the lines

HandleIfge          bsr       EvalCondition   ; test the expression for IFGE
                    blt       SkipCondLines   ; skip the lines if it is negative
                    rts                       ; return and assemble the lines

HandleIfgt          bsr       EvalCondition   ; test the expression for IFGT
                    ble       SkipCondLines   ; skip the lines unless it is above zero
                    rts                       ; return and assemble the lines

HandleIfp1          inc       <activeifs      ; count this conditional
                    ldb       #Command        ; there is no operand to list
                    bsr       SetCondListFlags ; set the flags if conditionals are listed
                    lda       <passnumber     ; which pass is this
                    bne       SkipCondLines   ; skip the lines unless it is the first
                    rts                       ; return and assemble the lines

SkipCondLines       inc       <skippedifs     ; start skipping lines
                    rts                       ; return to the line handler

EvalCondition       inc       <activeifs      ; count this conditional
                    ldb       #Operand+Command ; list the mnemonic and the operand only
                    bsr       SetCondListFlags ; set the flags if conditionals are listed
                    lbsr      ParseWordOperand ; work out the expression
                    bcc       CompareWithZero ; branch if it is good
                    puls      pc,d            ; drop the caller and assemble the lines

CompareWithZero     cmpd      #$0000          ; set the condition codes from the value
                    rts                       ; return for the caller to branch on them

SetCondListFlags    tst       <condopt        ; are conditionals to be listed
                    bne       StoreCondFlags  ; branch if so
                    clrb                      ; list nothing for this line
StoreCondFlags      stb       <printflags     ; save the flags
                    rts                       ; return to the caller

                    IFNE      NEWDEF          ; when there are symbol conditionals
Lidef               bsr       chkdef          ; look up the symbol for IFDEF
                    bls       SkipCondLines   ; skip the lines if it is not defined
                    rts                       ; return and assemble the lines

Lndef               bsr       chkdef          ; look up the symbol for IFNDF
                    bhi       SkipCondLines   ; skip the lines if it is defined
                    rts                       ; return and assemble the lines

chkdef              inc       <activeifs      ; count this conditional
                    lbsr      CopySymbolName  ; copy the symbol to the name buffer
                    bcs       bad.sym         ; branch if it is not a valid name
                    ldb       #Operand+Command ; list the mnemonic and the operand only
                    bsr       SetCondListFlags ; set the flags if conditionals are listed
                    pshs      u,y,x           ; save the registers that the search changes
                    lbsr      FindSymbol      ; look for it in the symbol table
* carry is set if it was not found, and zero is set if it is undefined
                    puls      x,y,u,pc        ; return with the condition codes intact

bad.sym             ldb       #01             ; the bad label message
                    lbra      ReportValueError ; report it and return with carry set
                    ENDC                      ; NEWDEF

* ENDC and ELSE pseudo ops
HandleElseEndc      ldb       #Command        ; there is no operand to list
                    bsr       SetCondListFlags ; set the flags if conditionals are listed
                    lda       <activeifs      ; is any conditional open
                    beq       CondNestingErr  ; branch if not
                    lda       <opcode         ; is it ELSE
                    bne       FlipCondition   ; branch if so
                    dec       <activeifs      ; close this conditional for ENDC
                    lda       <skippedifs     ; were its lines being skipped
                    beq       ElseEndcDone    ; branch if not
FlipCondition       lda       <skippedifs     ; are lines being skipped
                    beq       SkipCondLines   ; start skipping at ELSE if not
                    dec       <skippedifs     ; stop skipping
ElseEndcDone        rts                       ; return to the line handler

CondNestingErr      ldb       #26             ; the cond nesting message
                    lbsr      ReportError     ; report the error
                    clr       <skippedifs     ; make sure no lines are being skipped
                    rts                       ; return to the line handler

* add a label to the symbol table, or check it on the second pass
DefineLabel         pshs      u,y,x           ; save the registers
                    bsr       FindSymbol      ; look for the label in the symbol table
                    stx       <lastsym        ; remember the entry if it was found
                    ldb       <passnumber     ; which pass is this and keep the carry
                    bgt       CheckLabelPass2 ; branch if it is the second pass
                    bcc       LabelInTable    ; branch if the label is already there
                    lda       #$01            ; the symbol type for a label
                    ldu       <codeaddress    ; its value is the current code address
                    lbsr      AddSymbol       ; add it to the symbol table
                    stx       <lastsym        ; remember the new entry
                    bcc       SymbolOkReturn  ; return if it was added
                    bra       SymbolErrReturn ; return the error if not

LabelInTable        tsta                      ; has the symbol been defined
                    bne       CheckRedefined  ; branch if so
                    inca                      ; make it a label now
                    ldu       <codeaddress    ; its value is the current code address
                    sta       $08,x           ; store the symbol type
                    stu       $09,x           ; store the symbol value
                    bra       SymbolOkReturn  ; return with no error

CheckRedefined      cmpa      #$02            ; was it defined by SET
                    beq       SymbolOkReturn  ; allow it to be defined again if so
                    ora       #$80            ; mark the symbol as defined twice
                    sta       $08,x           ; store the marked type
RedefinedNameErr    ldb       #08             ; the redefined name message
                    bra       SymbolErrReturn ; return the error

CheckLabelPass2     bcc       CheckPhasing    ; branch if the label was found
UndefinedNameErr    ldb       #09             ; the undefined name message
                    bra       SymbolErrReturn ; return the error

CheckPhasing        tsta                      ; was the symbol ever defined
                    beq       UndefinedNameErr ; branch if not
                    bita      #$80            ; was it defined twice on the first pass
                    bne       RedefinedNameErr ; report it again if so
                    cmpa      #$01            ; is it an ordinary label
                    bne       SymbolOkReturn  ; leave other types to their pseudo ops
                    ldd       <codeaddress    ; get the current code address
                    cmpd      $09,x           ; is it the same as on the first pass
                    beq       SymbolOkReturn  ; return with no error if so
                    std       $09,x           ; use the new address from now on
                    ldb       #10             ; the phasing message
SymbolErrReturn     orcc      #Carry          ; flag the error
                    puls      pc,u,y,x        ; return with the message number in B

SymbolOkReturn      andcc     #^Carry         ; flag success
                    puls      pc,u,y,x        ; restore the registers and return

GetSymbolValue      pshs      u,y,x           ; save the registers
                    bsr       FindSymbol      ; look for the symbol in the table
                    ldb       <passnumber     ; which pass is this and keep the carry
                    bne       CheckSymDefined ; branch if it is not the first
                    bhs       LoadSymbolValue ; return the value if it was found
                    clra                      ; the type for an undefined symbol
                    ldu       #$0000          ; give it a value of zero for now
                    bsr       AddSymbol       ; add it to the symbol table
                    bcs       SymbolErrReturn ; return the error if that failed
                    bra       SymbolOkReturn  ; return the zero value

CheckSymDefined     lda       8,x             ; get the symbol type
                    beq       UndefinedNameErr ; report it if it was never defined
LoadSymbolValue     ldd       9,x             ; get the value of the symbol
                    bra       SymbolOkReturn  ; return with no error

* search the symbol table for a name; the carry is set if there is no match
FindSymbol          bsr       FindLetterList  ; find the list for its first letter
                    ldx       ,x              ; get the first entry in that list
                    bne       CompareSymbol   ; branch if there is one
                    leay      ,x              ; show that there is no parent entry
                    bra       SymbolNotFound  ; report that it was not found

CompareSymbol       pshs      x               ; save the address of this entry
                    ldy       <symname        ; point at the name being looked for
                    ldb       #8              ; the most characters in a name
CompareSymbolLoop   lda       ,y+             ; get the next character of the name
                    beq       CheckSymbolEnd  ; branch if the name ends here
                    cmpa      ,x+             ; does the entry have the same character
                    bne       SymbolDiffers   ; branch if not
                    decb                      ; count the character
                    bne       CompareSymbolLoop ; loop until all have been compared
SymbolMatched       puls      x               ; take back the address of the entry
                    clrb                      ; clear the carry to say it was found
                    lda       $08,x           ; return the symbol type
                    rts                       ; return to the caller

CheckSymbolEnd      cmpa      ,x+             ; does the name in the entry end here too
                    beq       SymbolMatched   ; branch if so as they match
SymbolDiffers       puls      y               ; take back the entry and keep the flags
                    bhi       TryGreaterSymbol ; branch if the name comes after this entry
                    ldx       11,y            ; follow the link to the lesser names
                    bne       CompareSymbol   ; loop if there is an entry
                    bra       SymbolNotFound  ; report that it was not found

TryGreaterSymbol    ldx       13,y            ; follow the link to the greater names
                    bne       CompareSymbol   ; loop if there is an entry
SymbolNotFound      orcc      #Carry          ; set the carry to say it was not found
                    rts                       ; return with the last entry in Y

* use the first letter of a symbol to index the table of linked lists
* exit: X = address of the list pointer for this symbol
FindLetterList      ldx       <symname        ; point at the symbol name
                    ldb       ,x              ; get its first letter
                    ldx       <symindex       ; point at the table of first letters
                    subb      #'A             ; count from zero for A
* lowercase symbols have their own lists
                    cmpb      #'a-'A          ; is it a lowercase letter
                    blo       IndexLetterList ; branch if not
                    subb      #'a-'Z-1        ; lowercase follows uppercase in the table
IndexLetterList     lslb                      ; each entry is two bytes
                    abx                       ; point at the entry for this letter
                    rts                       ; return to the caller

* add a new symbol to the table if there is room
AddSymbol           ldx       <nextsym        ; get the next free entry
                    pshs      x,a             ; save its address and the symbol type
                    leax      $0F,x           ; find the end of the new entry
                    cmpx      <symtabend      ; is it inside the symbol table
                    blo       LinkNewSymbol   ; branch if so
                    ldb       #11             ; the symbol table full message
FatalErr            clr       <listopt        ; turn the listing on so the message shows
                    lda       #$01            ; the number of the second pass
                    sta       <passnumber     ; nothing is printed on the first pass
                    lbsr      ReportError     ; report the error
                    lbra      ClosePathsAndExit ; close the source files and exit

LinkNewSymbol       stx       <nextsym        ; the free space now starts after this entry
                    sty       ,--s            ; save the parent entry and test it
                    bne       CompareNewName  ; branch if there is one
* start a new linked list with this symbol
                    leas      2,s             ; drop the empty parent
                    bsr       FindLetterList  ; find the entry for the first letter
                    leay      -$0B,x          ; allow for the offset of the lesser link
                    bra       FillNewSymbol   ; store the link and fill in the entry

* place the new symbol below or above the entry the search stopped at
CompareNewName      ldx       <symname        ; point at the new symbol name
CompareNewLoop      lda       ,x+             ; get the next character of the new name
                    cmpa      ,y+             ; compare it with the entry already there
                    beq       CompareNewLoop  ; keep going while they match
                    puls      y               ; get the entry pointer back
                    blo       FillNewSymbol   ; branch if the new name sorts lower to use the lower link
                    leay      2,y             ; otherwise step on to use the higher link
FillNewSymbol       ldx       1,s             ; get the address of the new entry
                    stx       $0B,y           ; link it from the entry found or the first letter table
                    ldy       <symname        ; point at the new symbol name
                    lda       ,y+             ; get its first character
CopySymbolLoop      sta       ,x+             ; store the character in the entry
                    lda       ,y+             ; get the next character of the name
                    bne       CopySymbolLoop  ; copy until the zero at the end
                    puls      x,a             ; get back the symbol type and the new entry
                    sta       8,x             ; store the symbol type
                    stu       9,x             ; store the symbol value
                    clrb                      ; clear the carry for no error
                    rts                       ; return with X at the new entry

* write D to the buffer at X as 4 hex digits and a space
PutHexWordSpace     bsr       PutHexWord      ; add the four digits
                    sta       <TmpNum         ; keep A for the caller
                    lda       #C$SPAC         ; get a space
                    sta       ,x+             ; add it to the output
                    lda       <TmpNum         ; get A back
                    rts                       ; return to the caller

* write D to the buffer at X as 4 hex digits
PutHexWord          exg       a,b             ; put the high byte in B
                    bsr       PutHexByte      ; write the high byte first
                    tfr       a,b             ; then fall through with the low byte
* write B to the buffer at X as 2 hex digits
PutHexByte          stb       <TmpNum         ; keep the whole byte
                    andb      #$F0            ; take the high digit first
                    lsrb                      ; move it down to the low four bits
                    lsrb                      ; second bit of four
                    lsrb                      ; third bit of four
                    lsrb                      ; last bit of four
                    bsr       PutHexDigit     ; write the high digit
                    ldb       <TmpNum         ; get the whole byte back
                    andb      #$0F            ; take the low digit and fall through
PutHexDigit         cmpb      #$09            ; is it a decimal digit
                    bls       StoreHexDigit   ; branch if so
                    addb      #$07            ; skip the characters between 9 and A
StoreHexDigit       addb      #'0             ; make it an ASCII digit or letter
                    stb       ,x+             ; add it to the output
                    rts                       ; return with X past the digit

* convert a number: % starts binary, $ starts hex, anything else is decimal
ParseNumber         clra                      ; clear D to make the work area
                    clrb                      ; both bytes of it
                    pshs      d               ; two bytes for the number so far
                    pshs      d               ; then the digit count and the digit itself
                    bsr       FindNextField   ; get the first character of the number
                    leax      1,x             ; move past it
                    cmpa      #'%             ; is it a binary number
                    beq       BinaryDigitLoop ; branch if so
                    cmpa      #'$             ; is it a hex number
                    bne       ParseDecimal    ; branch if not as it must be decimal
* hex number
HexDigitLoop        bsr       GetDecimalDigit ; get the next digit
                    bcc       AddHexDigit     ; branch if it is 0 to 9 and already converted
                    cmpb      #'a             ; is it lowercase
                    blo       CheckHexLetter  ; branch if not
                    subb      #'a-'A          ; make it uppercase
CheckHexLetter      cmpb      #'A             ; is it below the letter A
                    blo       EndOfNumber     ; branch if so as the number has ended
                    cmpb      #'F             ; is it above the letter F
                    bhi       EndOfNumber     ; branch if so as the number has ended
                    subb      #'A-10          ; turn A to F into 10 to 15
AddHexDigit         stb       ,s              ; save the digit
                    ldd       2,s             ; get the number so far
                    bita      #$F0            ; is the top digit already in use
                    bne       NumberTooBigErr ; branch if so as there is no room for another
                    lslb                      ; multiply by 2
                    rola                      ; through both bytes
                    lslb                      ; multiply by 4
                    rola                      ; through both bytes
                    lslb                      ; multiply by 8
                    rola                      ; through both bytes
                    lslb                      ; multiply by 16
                    rola                      ; through both bytes
                    addb      ,s              ; put the new digit in the space made
                    adca      #$00            ; bring in any carry from the low byte
                    std       2,s             ; save the new number
                    inc       1,s             ; count the digit
                    bra       HexDigitLoop    ; go back for the next one

* decimal number
ParseDecimal        leax      -1,x            ; go back to the first digit
DecimalDigitLoop    bsr       GetDecimalDigit ; get the next digit
                    bcs       EndOfNumber     ; branch if the number has ended
                    stb       ,s              ; save the digit
                    ldd       2,s             ; get the number so far
                    lslb                      ; multiply by 2
                    rola                      ; through both bytes
                    std       2,s             ; save twice the number
                    lslb                      ; multiply by 4
                    rola                      ; through both bytes
                    lslb                      ; multiply by 8
                    rola                      ; through both bytes
                    bcs       NumberTooBigErr ; branch if that overflowed
                    addd      2,s             ; add twice the number to make ten times
                    bcs       NumberTooBigErr ; branch if that overflowed
                    addb      ,s              ; add the new digit
                    adca      #$00            ; bring in any carry from the low byte
                    bcs       NumberTooBigErr ; branch if that overflowed
                    std       2,s             ; save the new number
                    inc       1,s             ; count the digit
                    bra       DecimalDigitLoop ; go back for the next one

* binary number
BinaryDigitLoop     ldb       ,x+             ; get the next digit
                    subb      #'0             ; convert it from ASCII
                    blo       EndOfNumber     ; branch if below 0 as the number has ended
                    lsrb                      ; move the bit into the carry
                    bne       EndOfNumber     ; branch if it was not 0 or 1 as the number has ended
                    rol       3,s             ; shift the bit into the number
                    rol       2,s             ; through the high byte as well
                    bcs       NumberTooBigErr ; branch if a set bit fell off the top
                    inc       1,s             ; count the digit
                    bra       BinaryDigitLoop ; go back for the next one

* get a decimal digit from the buffer at X
* entry: X=address of the current ASCII digit
* exit:  B=0 to 9 if it was a digit, carry clear, or
*        B=the character if it was not a digit, carry set
GetDecimalDigit     ldb       ,x+             ; get the next character
                    cmpb      #'0             ; is it below the digit 0
                    blo       NotDecimalDigit ; branch if so
                    cmpb      #'9             ; is it a digit
                    bls       GotDecimalDigit ; branch if so to convert it
NotDecimalDigit     orcc      #Carry          ; flag that it is not a digit
                    rts                       ; return with the character in B

* find the next text field by skipping spaces
* entry: X=address of the current place in the source line
* exit:  X=address of the start of the next field
*        A=first character of that field
FindNextField       lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       FindNextField   ; skip it if so
                    leax      -1,x            ; go back to the character found
                    rts                       ; return with the character in A

GotDecimalDigit     subb      #'0             ; convert the digit from ASCII
                    andcc     #^Carry         ; flag that it is a digit
                    rts                       ; return with the value in B

EndOfNumber         leax      -1,x            ; go back to the character that ended the number
                    tst       1,s             ; were there any digits
                    beq       NumberErr       ; branch if not with Z set for not a number
                    ldd       2,s             ; get the finished number
                    andcc     #^Carry         ; flag a good number
                    bra       DropNumberWork  ; return it

NumberTooBigErr     andcc     #^Zero          ; clear Z to show the number was too big
NumberErr           orcc      #Carry          ; flag the error
DropNumberWork      leas      4,s             ; drop the work area
                    rts                       ; return with the number in D

* 16 bit multiply: returns the low 16 bits of D*X in D, X=0
* the low 16 bits are the same signed or unsigned, so MULD would do on a 6309
Multiply16          pshs      x,d             ; save both numbers
                    lda       3,s             ; get the low byte of X
                    mul                       ; multiply it by the low byte of D
                    pshs      d               ; save it as the product so far
                    lda       2,s             ; get the high byte of D
                    ldb       5,s             ; get the low byte of X
                    mul                       ; multiply them for the high byte of the product
                    addb      ,s              ; add the high byte so far
                    stb       ,s              ; save the new high byte
                    ldd       3,s             ; get the low byte of D and the high byte of X
                    mul                       ; multiply them for the high byte of the product
                    addb      ,s              ; add the high byte so far
                    stb       ,s              ; save the finished high byte
                    ldd       ,s              ; get the finished product
                    ldx       #$0000          ; return zero in X
                    leas      6,s             ; drop the work area
                    rts                       ; return with the product in D

* 16 bit by 16 bit unsigned divide
* DIVQ on a 6309 would work only if D on entry does not have the high bit set,
* and the range of the dividend would have to be checked first
* returns X/D (D=quotient, X=remainder), or carry set if D is zero
Divide16            pshs      y,x,d           ; save the numbers and two bytes for the bit count
* a 6309 can test D directly
                    IFNE      H6309           ; test for the 6309
                    tstd                      ; is the divisor zero
                    ELSE
                    ldd       ,s              ; is the divisor zero
                    ENDC
                    bne       StartDivide     ; branch if not
                    orcc      #Carry          ; flag division by zero
                    bra       DropDivideWork  ; return the error

StartDivide         ldd       #16             ; start with no remainder and 16 bits to do
                    stb       4,s             ; save the bit count
                    clrb                      ; clear the rest of the remainder
DivideBitLoop       lsl       3,s             ; move the next bit out of the dividend
                    rol       2,s             ; through the high byte as well
                    rolb                      ; move it into the remainder
                    rola                      ; through the high byte as well
                    subd      ,s              ; try taking the divisor away
                    bmi       RestoreRemainder ; branch if it did not go
                    inc       3,s             ; set this bit of the quotient
                    bra       NextDivideBit   ; go on to the next bit

RestoreRemainder    addd      ,s              ; put the divisor back
NextDivideBit       dec       4,s             ; count the bit
                    bne       DivideBitLoop   ; go back until all 16 are done
                    tfr       d,x             ; return the remainder in X
                    ldd       2,s             ; get the quotient
                    andcc     #^Carry         ; flag no error
DropDivideWork      leas      6,s             ; drop the work area
                    rts                       ; return with the quotient and remainder

* expression evaluator: returns the value in D, or carry set and the error in B
EvalExpression      pshs      u,y             ; save the registers
                    leau      ,s              ; remember the stack level for the error exit
                    bsr       FindNextField   ; skip any leading spaces
                    bsr       EvalSum         ; work out the whole expression
                    andcc     #^Carry         ; flag no error
                    puls      pc,u,y          ; return with the value in D

EvalInParens        leax      1,x             ; skip the opening parenthesis
EvalSum             bsr       EvalProduct     ; work out the first term
                    pshs      d               ; keep it as the running total
SumLoop             lda       ,x              ; get the character after the term
                    cmpa      #'-             ; is it a minus sign
                    bne       CheckPlus       ; branch if not
                    bsr       EvalNextProduct ; work out the next term
* on a 6309 NEGD replaces the 3 lines after the ELSE
                    IFNE      H6309           ; test for the 6309
                    negd                      ; negate the term
                    ELSE
                    nega                      ; negate the term high byte first
                    negb                      ; then the low byte
                    sbca      #$00            ; take the borrow from the high byte
                    ENDC
                    bra       AddTerm         ; add it to the running total

CheckPlus           cmpa      #'+             ; is it a plus sign
                    bne       CheckExprEnd    ; branch if not
                    bsr       EvalNextProduct ; work out the next term
AddTerm             addd      ,s              ; add it to the running total
                    std       ,s              ; save the new total
                    bra       SumLoop         ; look for another term

CheckExprEnd        tsta                      ; is it the end of the text
                    beq       ReturnExprValue ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ReturnExprValue ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    beq       ReturnExprValue ; branch if so
                    cmpa      #',             ; is it a comma
                    beq       ReturnExprValue ; branch if so
                    cmpa      #')             ; is it a closing parenthesis
                    beq       ReturnExprValue ; branch if so
                    cmpa      #']             ; is it a closing bracket
                    beq       ReturnExprValue ; branch if so
ExprSyntaxErr       ldb       #06             ; error 6 is expr syntax
AbandonExpr         leas      ,u              ; drop everything stacked by the evaluator
                    orcc      #Carry          ; flag the error
                    puls      pc,u,y          ; return with the error number in B

ReturnExprValue     puls      pc,d            ; return with the running value in D

EvalNextProduct     leax      1,x             ; skip the plus or minus sign
EvalProduct         bsr       EvalBitwise     ; work out the first factor
                    pshs      d               ; keep it as the running product
ProductLoop         lda       ,x              ; get the character after the factor
                    cmpa      #'/             ; is it a divide sign
                    bne       CheckMultiply   ; branch if not
                    bsr       EvalNextBitwise ; work out the divisor
                    pshs      x               ; save the source pointer
                    ldx       2,s             ; get the running product as the dividend
                    lbsr      Divide16        ; divide it
                    bcc       SaveProduct     ; branch if that worked
                    ldb       #04             ; error 4 is div by 0
                    bra       AbandonExpr     ; give up on the expression

CheckMultiply       cmpa      #'*             ; is it a multiply sign
                    bne       ReturnExprValue ; branch if not to return the product
                    bsr       EvalNextBitwise ; work out the next factor
                    pshs      x               ; save the source pointer
                    ldx       2,s             ; get the running product
                    lbsr      Multiply16      ; multiply them
SaveProduct         puls      x               ; get the source pointer back
                    std       ,s              ; save the new product
                    bra       ProductLoop     ; look for another factor

EvalNextBitwise     leax      1,x             ; skip the multiply or divide sign
EvalBitwise         bsr       EvalUnary       ; work out the first value
                    pshs      d               ; keep it as the running value
BitwiseLoop         lda       ,x              ; get the character after the value
                    cmpa      #'&             ; is it a bitwise AND
                    bne       CheckBitwiseOr  ; branch if not
                    bsr       EvalNextUnary   ; work out the next value
* a 6309 has ANDD
                    IFNE      H6309           ; test for the 6309
                    andd      ,s              ; AND it with the running value
                    ELSE
                    andb      $01,s           ; AND the low bytes
                    anda      ,s              ; then the high bytes
                    ENDC
                    bra       SaveBitwise     ; save the result

CheckBitwiseOr      cmpa      #'!             ; is it a bitwise OR
                    bne       CheckBitwiseXor ; branch if not
                    bsr       EvalNextUnary   ; work out the next value
* a 6309 has ORD
                    IFNE      H6309           ; test for the 6309
                    ord       ,s              ; OR it with the running value
                    ELSE
                    orb       $01,s           ; OR the low bytes
                    ora       ,s              ; then the high bytes
                    ENDC
                    bra       SaveBitwise     ; save the result

CheckBitwiseXor     cmpa      #'?             ; is it a bitwise exclusive OR
                    bne       ReturnExprValue ; branch if not to return the value
                    bsr       EvalNextUnary   ; work out the next value
* a 6309 has EORD
                    IFNE      H6309           ; test for the 6309
                    eord      ,s              ; exclusive OR it with the running value
                    ELSE
                    eorb      $01,s           ; exclusive OR the low bytes
                    eora      ,s              ; then the high bytes
                    ENDC
SaveBitwise         std       ,s              ; save the new running value
                    bra       BitwiseLoop     ; look for another value

EvalNextUnary       leax      1,x             ; skip the bitwise operator
EvalUnary           lda       ,x              ; get the first character of the value
                    cmpa      #'^             ; is it a bitwise NOT
                    bne       CheckNegate     ; branch if not
                    bsr       EvalAfterUnary  ; work out the operand after it
* a 6309 has COMD
                    IFNE      H6309           ; test for the 6309
                    comd                      ; invert every bit
                    ELSE
                    comb                      ; invert the low byte
                    coma                      ; then the high byte
                    ENDC
                    bra       ReturnUnary     ; return the result

CheckNegate         cmpa      #'-             ; is it a minus sign
                    bne       CheckOpenParen  ; branch if not
                    bsr       EvalAfterUnary  ; work out the operand after it
* a 6309 has NEGD
                    IFNE      H6309           ; test for the 6309
                    negd                      ; negate the value
                    ELSE
                    nega                      ; negate the value high byte first
                    negb                      ; then the low byte
                    sbca      #$00            ; take the borrow from the high byte
                    ENDC
ReturnUnary         rts                       ; return with the value in D

EvalAfterUnary      leax      1,x             ; skip the NOT or minus sign
                    lda       ,x              ; get the first character of the operand
CheckOpenParen      cmpa      #'(             ; is it an opening parenthesis
                    bne       CheckCodeAddress ; branch if not
                    lbsr      EvalInParens    ; work out the expression inside
                    pshs      a               ; keep the high byte of its value
                    lda       ,x              ; get the character that ended it
                    cmpa      #')             ; is it a closing parenthesis
                    puls      a               ; get the high byte back
                    beq       SkipOperandChar ; branch if so to move past it
                    ldb       #07             ; error 7 is parens
                    leas      2,s             ; drop two bytes though the error exit resets the stack
RaiseExprErr        lbra      AbandonExpr     ; give up on the expression

CheckCodeAddress    cmpa      #'*             ; is it an asterisk for the current code address
                    bne       CheckDataAddress ; branch if not
                    ldd       <codeaddress    ; get the current code address
                    bra       SkipOperandChar ; move past the asterisk

CheckDataAddress    tst       <motorolaopt    ; is this the Motorola format
                    bne       CheckOneChar    ; branch if so as a period means nothing there
                    cmpa      #'.             ; is it a period for the current data address
                    bne       CheckOneChar    ; branch if not
                    ldd       <dataaddress    ; get the current data address
                    inc       <dataops        ; note that this line works on the data area
SkipOperandChar     leax      1,x             ; move past the character
                    rts                       ; return with the value in D

CheckOneChar        cmpa      #''             ; is it a single quote for a one character literal
                    bne       CheckTwoChars   ; branch if not
                    ldd       ,x++            ; get the quote and the character after it
                    clra                      ; lose the quote to leave the character
                    bra       CheckLiteralCR  ; check the character

CheckTwoChars       cmpa      #'"             ; is it a double quote for a two character literal
                    bne       EvalNumberOrLabel ; branch if not
                    leax      1,x             ; skip the quote
                    ldd       ,x++            ; get both characters
                    cmpa      #C$CR           ; did the line end at the first one
                    beq       BadOperandErr   ; branch if so
CheckLiteralCR      cmpb      #C$CR           ; did the line end at the last one
                    beq       BadOperandErr   ; branch if so
                    rts                       ; return with the characters in D

BadOperandErr       lbra      ExprSyntaxErr   ; report expr syntax

* labels and numbers come here
EvalNumberOrLabel   lbsr      ParseNumber     ; try it as a number
                    bcc       ReturnOperand   ; branch if it was a good one
                    beq       EvalLabel       ; branch if there were no digits to try it as a label
                    ldb       #03             ; error 3 is in number
                    bra       RaiseExprErr    ; give up on the expression

EvalLabel           bsr       CopySymbolName  ; copy the name into the symbol buffer
                    bcs       BadOperandErr   ; branch if it is not a name
                    lbsr      GetSymbolValue  ; look it up and get its value
                    bcs       RaiseExprErr    ; branch if that failed with the error number in B
                    andcc     #^Carry         ; flag no error
ReturnOperand       rts                       ; return with the value in D

* copy a symbol name from the source into the symbol name buffer.
* the name can be any length but its first 8 characters must be unique.
CopySymbolName      lbsr      FindNextField   ; find the start of the name
                    bsr       TestAlphabetic  ; the first character must be a letter
                    bcs       AlphaTestDone   ; return with carry set if it is not
                    pshs      u,y             ; save the registers the copy uses
                    ldu       <symname        ; point at the symbol name buffer
                    ldb       #8              ; only the first 8 characters are kept
                    leax      1,x             ; step over the first character
* a name can hold letters, digits, period, dollar, underscore and at sign
CopyLabelLoop       decb                      ; count this character
                    bmi       NextSymbolChar  ; branch if 8 are already stored
                    sta       ,u+             ; add it to the symbol name
* characters after the eighth are checked but not stored
NextSymbolChar      lda       ,x+             ; get the next character of the name
                    bsr       TestAlphabetic  ; see if it is a letter
                    bcc       CopyLabelLoop   ; branch if so to keep it
                    cmpa      #'_             ; is it an underscore
                    beq       CopyLabelLoop   ; branch if so to keep it
                    cmpa      #'@             ; is it an at sign
                    beq       CopyLabelLoop   ; branch if so to keep it
                    cmpa      #'9             ; is it above the digits
                    bhi       SymbolNameEnds  ; branch if so as the name has ended
                    cmpa      #'0             ; is it a digit
                    bhs       CopyLabelLoop   ; branch if so to keep it
                    cmpa      #'.             ; is it a period
                    beq       CopyLabelLoop   ; branch if so to keep it
                    cmpa      #'$             ; is it a dollar sign
                    beq       CopyLabelLoop   ; branch if so to keep it
SymbolNameEnds      leax      -1,x            ; step back to the character that ended the name
                    clr       ,u+             ; end the symbol name with a zero
                    puls      pc,u,y          ; restore the registers and return with carry clear

* test for a letter (A-Z or a-z), and set carry if it is not one. (RVH)
TestAlphabetic      cmpa      #'Z             ; is it above the uppercase letters
                    bhi       TestLowercase   ; branch if so to try lowercase
                    cmpa      #'A             ; set carry if it is below the uppercase letters
                    rts                       ; return with carry clear for an uppercase letter

TestLowercase       cmpa      #'z             ; is it above the lowercase letters
                    bhi       NotAlphabetic   ; branch if so as it is not a letter
                    cmpa      #'a             ; is it a lowercase letter
                    blo       AlphaTestDone   ; return with carry set if it is between the two cases
                    IFNE      DOCASE          ; if symbols can be case sensitive
                    anda      <casemask       ; fold it to uppercase if the mask says so
                    ELSE
                    anda      #$5F            ; fold it to uppercase
                    ENDC                      ; DOCASE
                    rts                       ; return with carry clear for a letter

NotAlphabetic       orcc      #Carry          ; set carry to say it is not a letter
AlphaTestDone       rts                       ; return with the answer in carry

* add a byte to the object code buffer, and write the buffer out when full.
* entry: A=byte to add
* the CRC is brought up to date when the buffer is written.
BufferCodeByte      pshs      x,d             ; save the registers used here
                    ldx       <codeptr        ; point at the next free place in the code buffer
                    sta       ,x+             ; store the byte there
                    stx       <codeptr        ; remember the new free place
                    cmpx      <symindex       ; is the buffer full
                    blo       CodeByteStored  ; branch if not
                    bsr       FlushCodeWithCRC ; write it out and update the CRC
                    ldx       <codebuf        ; point at the start of the code buffer
                    stx       <codeptr        ; start filling it again from there
CodeByteStored      puls      pc,x,d          ; restore the registers and return

* write out the object code buffer and update the CRC for the whole block
FlushCodeWithCRC    clr       <SkipCRC        ; ask for the CRC to be updated
* write out the object code buffer, updating the CRC only if SkipCRC is 0
FlushCodeBuffer     pshs      u,y,x,d         ; save the registers
* the CRC is updated here, before the test for an object file, because it
* must show in a listing even with no object file. One F$CRC call does the
* whole buffer.
* --- start of new code
                    ldd       <codeptr        ; get the end of the code in the buffer
                    subd      <codebuf        ; work out how many bytes are waiting
                    beq       FlushCodeDone   ; branch if there are none
* Edition 11, revision 2: fixes the CRC when code comes before MOD, as in REL.
* D is the number of bytes to write; the CRC may cover fewer. (LCB 08/25/20)
                    pshs      d               ; save the number of bytes to write
                    ldx       <StartCRC       ; did a module start partway through the buffer
                    beq       NoAltCRC        ; branch if not to use the whole buffer
                    ldd       <codeptr        ; get the end of the code in the buffer
                    subd      <StartCRC       ; work out how many bytes the module has here
                    ldx       <StartCRC       ; start the CRC at the module header
                    clr       <StartCRC       ; forget the module start now that it is used
                    clr       <StartCRC+1     ; and its low byte
                    bra       AltCRC          ; go and update the CRC without the bytes before the module

NoAltCRC            ldx       <codebuf        ; start the CRC at the start of the buffer
AltCRC              tfr       d,y             ; put the number of bytes where F$CRC wants it
                    lda       <SkipCRC        ; is the CRC to be left alone
                    bne       WritOnly        ; branch if so as this is the final write
StCRCGd             tfr       dp,a            ; get the high byte of the address of the CRC
                    ldb       #crcvalue       ; and the low byte
                    tfr       d,u             ; point at the CRC so far
                    os9       F$CRC           ; add the whole block to the CRC in one call
* --- end of new code
WritOnly            puls      y               ; get back the number of bytes to write
                    lda       <objopt         ; was an object file asked for
                    beq       FlushCodeDone   ; branch if not
                    lda       <passnumber     ; is this the first pass
                    beq       FlushCodeDone   ; branch if so as only the second pass writes code
                    ldx       <codebuf        ; point at the start of the code buffer
                    lda       <objpath        ; get the path to the object file
                    beq       FlushCodeDone   ; branch if it is not open
                    os9       I$Write         ; write the code to the object file
                    bcs       ObjectWriteErr  ; branch if that failed
FlushCodeDone       puls      d,x,y,u,pc      ; restore the registers and return

ObjectWriteErr      ldu       6,s             ; get back the U of the caller from the stack
                    os9       F$PErr          ; print the system error message
                    ldb       #18             ; the object path message
                    lbsr      ReportError     ; print it as an assembler error
                    lbra      PrintSummary    ; print the summary and exit without tidying the stack

* print an error message or summary line, with paging if a listing is on
PrintMessageLine    lda       <listwanted     ; did the command line ask for a listing
                    beq       WriteListLine   ; branch if not to write the line without paging
                    lda       <listopt        ; is the listing turned on at this point
                    bmi       WriteListLine   ; branch if not to write the line without paging
PrintListingLine    lda       <linesleft      ; are there lines left on this page
                    bne       WriteCountedLine ; branch if so
                    pshs      x               ; save the end of the line
                    lbsr      StartNewPage    ; start a new page with its header
                    puls      x               ; get back the end of the line
WriteCountedLine    bsr       WriteLineIfWanted ; write the line if it is wanted
                    lda       <passnumber     ; is this the first pass
                    beq       ResetListPointer ; branch if so as nothing was written
                    lda       <listopt        ; is the listing turned on
                    bmi       ResetListPointer ; branch if not as the page is not being counted
                    dec       <linesleft      ; one line less on this page
ResetListPointer    ldx       <listbuf        ; point back at the start of the listing line
                    rts                       ; return ready to build the next line

WriteLineIfWanted   lda       <listwanted     ; did the command line ask for a listing
                    beq       CheckErrorLine  ; branch if not to show only lines with errors
                    lda       <listopt        ; is the listing turned on at this point
                    bpl       WriteListLine   ; branch if so to write the line
CheckErrorLine      lda       <erroropt       ; are error messages wanted
                    beq       ResetListPointer ; branch if not to drop the line
                    lda       <lineerrors     ; were there any errors in this line
                    beq       ResetListPointer ; branch if not to drop the line
WriteListLine       lda       <passnumber     ; is this the first pass
                    beq       ResetListPointer ; branch if so as only the second pass lists
                    pshs      y,a             ; save the registers used here
                    bsr       AppendCR        ; end the line with a carriage return
                    ldb       <pagewidth      ; get the width of the page
                    ldx       <listbuf        ; point at the start of the line
                    abx                       ; point at the last column allowed
                    bsr       AppendCR        ; cut the line off there if it is longer
                    ldx       <listbuf        ; point back at the start of the line
                    ldy       #133            ; write up to 132 characters and a carriage return
                    lda       <listpath       ; get the path for the listing
                    os9       I$WritLn        ; write the line as far as its first carriage return
                    puls      pc,y,a          ; restore the registers and return

* add a carriage return to the end of the line at X
AppendCR            lda       #C$CR           ; get a carriage return
                    sta       ,x+             ; add it to the line
                    rts                       ; return with X just past it

* add the date and time to the line at X as MM/DD/YYYY hh:mm:ss
AppendDateTime      leas      -$06,s          ; make room for the 6 byte time packet
                    pshs      x               ; save the place in the line
                    leax      $02,s           ; point at the time packet
                    os9       F$Time          ; get the date and time from the system
                    puls      x               ; get back the place in the line
                    bcs       FreeDateBuffer  ; branch if that failed to add only a space
                    lda       $01,s           ; get the month
                    bsr       AppendTwoDigits ; add it as two digits
                    ldb       #'/             ; get a slash to separate the parts of the date
                    stb       ,x+             ; add it after the month
                    lda       $02,s           ; get the day
                    bsr       AppendTwoDigits ; add it as two digits
                    stb       ,x+             ; add another slash as B is preserved
* shorter fix for the years 1900 to 2155.
* ++START++
                    ldb       ,s              ; get the years since 1900
                    lda       #19-1           ; start one below the century 19
c.loop              inca                      ; count one more century
                    subb      #100            ; take 100 years away
                    bhs       c.loop          ; repeat until the years go below zero
                    addb      #100            ; put back the last 100 to get the year of the century
                    bsr       AppendTwoDigits ; add the century as two digits
                    tfr       b,a             ; get the year of the century
* ++END++
                    bsr       AppendTwoDigits ; add it as two digits
                    bsr       AppendSpace     ; add a space before the time
                    lda       $03,s           ; get the hour
                    bsr       AppendTwoDigits ; add it as two digits
                    ldb       #':             ; get a colon to separate the parts of the time
                    stb       ,x+             ; add it after the hour
                    lda       $04,s           ; get the minutes
                    bsr       AppendTwoDigits ; add them as two digits
                    stb       ,x+             ; add another colon as B is preserved
                    lda       $05,s           ; get the seconds
                    bsr       AppendTwoDigits ; add them as two digits
FreeDateBuffer      leas      $06,s           ; give back the room for the time packet
AppendSpace         lda       #C$SPAC         ; get a space
                    sta       ,x+             ; add it to the line
                    rts                       ; return with X just past it

* add the number in A to the line at X as two decimal digits
AppendTwoDigits     pshs      b               ; save the B of the caller
                    ldb       #'0-1           ; start one below the digit zero
CountTensLoop       incb                      ; count one more ten
                    suba      #10             ; take ten away
                    bhs       CountTensLoop   ; repeat until the number goes below zero
                    stb       ,x+             ; add the tens digit to the line
                    adda      #'0+10          ; put back the last ten and make it a digit
                    sta       ,x+             ; add the units digit to the line
                    puls      pc,b            ; restore B and return

* copy a string from Y to the listing line at X. Enter at AppendString.
* stops at a zero or carriage return; what does not fit is skipped.
StoreStringChar     cmpx      <listend        ; is the listing buffer full
                    bhs       AppendString    ; branch if so to skip the character
                    sta       ,x+             ; add the character to the line
AppendString        lda       ,y+             ; get the next character of the string
                    beq       StringAppended  ; branch if a zero ends the string
                    cmpa      #C$CR           ; is it a carriage return
                    bne       StoreStringChar ; branch if not to add it to the line
StringAppended      rts                       ; return with Y just past the end of the string

* start a new page with a form feed or enough carriage returns
StartNewPage        lda       <listopt        ; is the listing turned on
                    bmi       PageBreakDone   ; branch if not as there is no page to break
                    lda       <formfeedopt    ; are form feeds wanted
                    beq       FinishPageWithCRs ; branch if not to fill the page with blank lines
                    bsr       WriteFormFeed   ; write a form feed
                    bra       PrintPageHeader ; go and print the header of the new page

FinishPageWithCRs   ldb       <linesleft      ; get the number of lines left on the page
                    addb      #3              ; add the 3 blank lines at the foot of the page
                    bsr       WriteCRsLoop    ; write that many carriage returns
PrintPageHeader     ldx       <listbuf        ; get the start of the listing line
                    pshs      x               ; save it while the header is built
                    ldx       <headerbuf      ; point at the page header buffer
                    stx       <listbuf        ; build lines there for now
                    ldb       <pageheight     ; get the number of lines on a page
                    subb      #4              ; leave out 3 lines at the foot and 1 below the header
                    stb       <linesleft      ; set the number of lines left on this page
                    lbsr      ClearListBuffer ; fill the header with spaces
                    leay      <BannerText,pc  ; point at the name of the assembler
                    bsr       AppendString    ; add it to the header
                    lbsr      AppendDateTime  ; add the date and time
                    ldx       <listbuf        ; point at the start of the header
                    ldb       <pagewidth      ; get the width of the page
                    subb      #6              ; go back 6 columns from the right edge
                    abx                       ; point at the place for the page number
                    ldd       <pagenumber     ; get the page number
                    lbsr      AppendDecimal   ; add it as 5 digits
                    inc       <pagenumber+1   ; count this page
                    bne       AppendPageWord  ; branch if the low byte did not wrap
                    inc       <pagenumber     ; carry into the high byte
AppendPageWord      leax      -$08,x          ; go back over the number and room for the word before it
                    leay      <PageText,pc    ; point at the word Page
                    bsr       AppendString    ; add it over the first two digits of the number
                    leax      3,x             ; step past the three digits that remain
                    lbsr      PrintListingLine ; print the first line of the header
                    ldy       <namebuf        ; point at the name from NAM
                    bsr       AppendString    ; start the second line with it
                    bsr       AppendSpace     ; add a space
                    lda       #'-             ; get a dash to separate the name and title
                    sta       ,x+             ; add it to the line
                    bsr       AppendSpace     ; add another space
                    ldy       <titlebuf       ; point at the title from TTL
                    bsr       AppendString    ; add it to the line
                    lbsr      PrintListingLine ; print the second line of the header
                    puls      x               ; get back the start of the listing line
                    stx       <listbuf        ; build lines there again
                    ldb       #$01            ; leave one blank line below the header
WriteCRsLoop        bsr       WriteOneCR      ; write a carriage return
                    decb                      ; one less to write
                    bne       WriteCRsLoop    ; repeat until all are written
PageBreakDone       ldx       <listbuf        ; point at the start of the listing line
                    rts                       ; return ready to build the next line

WriteOneCR          lda       #C$CR           ; get a carriage return to write
                    fcb       $8c             ; skip the next instruction
WriteFormFeed       lda       #C$FORM         ; the character that ends a page
                    pshs      y,x,d           ; save the registers with the character on top
                    lda       <passnumber     ; which pass is this
                    beq       ListCharDone    ; branch if the first which lists nothing
                    lda       <listwanted     ; was a listing asked for
                    beq       ListCharDone    ; branch if not
                    lda       <listopt        ; is the listing switched on
                    bmi       ListCharDone    ; branch if not
                    lda       <listpath       ; the listing path
                    leax      ,s              ; point at the character on the stack
                    ldy       #$0001          ; one character to write
                    os9       I$WritLn        ; write it
ListCharDone        puls      pc,y,x,d        ; restore the registers and return

PageText            fcc       'Page '         ; goes before the page number in the header
                    fcb       $00             ; end of the text
BannerText          fcc       'Microware OS-9 Assembler RS Version 01.00.00    ' ; the program name in the page header
                    fcb       $00             ; end of the text
PromptText          fcc       'ASM:'          ; the prompt for interactive mode

ReadSourceLine      pshs      u,y,x,d         ; save the registers
                    lda       <interactiveopt ; is this interactive mode
                    beq       ReadLineLoop    ; branch if not as no prompt is needed
                    leax      <PromptText,pc  ; point at the prompt
                    ldy       #$0004          ; the length of the prompt
                    lda       <listpath       ; prompt on the listing path
                    os9       I$Write         ; write the prompt
ReadLineLoop        ldx       <srcline        ; point at the source line buffer
                    ldy       #InBufSiz       ; the longest line to read
                    lda       <srcpath        ; the current source file
                    os9       I$ReadLn        ; read the next source line
                    bcc       TabFix          ; branch if that worked to replace its tabs
                    cmpb      #E$EOF          ; was it the end of the file
                    bne       SourceReadErr   ; branch if it was another error
                    bsr       CloseSourceFile ; go back to the file that used this one
                    bcc       ReadLineLoop    ; branch if there was one to read its next line
                    bra       ReadLineDone    ; return with carry set at the end of the source

SourceReadErr       os9       F$PErr          ; print the system error
                    ldb       #17             ; the input path error message
                    lbsr      ReportError     ; report it as an assembler error
                    bsr       CloseSourceFile ; go back to the file that used this one
ReadLineDone        puls      pc,u,y,x,d      ; restore the registers and return

* go back to the source file that used the current one
CloseSourceFile     ldu       <pathstackptr   ; get the stack of open source paths
                    cmpu      <pathstack      ; is any path stacked
                    bne       PopSourcePath   ; branch if so to go back to it
                    orcc      #Carry          ; set carry as this was the outermost file
                    rts                       ; and return

* close the current source file and take the last path off the stack
PopSourcePath       lda       <srcpath        ; the file that has ended
                    pulu      b               ; get the path of the file that used it
                    stu       <pathstackptr   ; save the new top of the stack
                    stb       <srcpath        ; carry on reading from that file
                    os9       I$Close         ; close the ended file
                    bcc       CloseSourceDone ; branch if that worked
                    os9       F$PErr          ; print the system error
CloseSourceDone     rts                       ; return to the caller

* accept tabs in the source by turning them into spaces, added by RVH
* entry: X = the source line, Y = the number of characters read
TabFix              ldd       #C$RARR*256+C$SPAC ; a tab in A and a space in B
t.loop              cmpa      ,x+             ; is this character a tab
                    bne       t.next          ; branch if not
                    stb       -1,x            ; put a space in its place
t.next              leay      -1,y            ; count the character
                    bne       t.loop          ; branch if there are more in the line
                    andcc     #^Carry         ; clear carry for a good read
                    bra       ReadLineDone    ; restore the registers and return

ErrorsText          fcc       ' error(s)'     ; goes after the number of errors
                    fcb       $00             ; end of the text
WarningsText        fcc       ' warning(s)'   ; goes after the number of warnings
                    fcb       $00             ; end of the text
ProgramBytesText    fcc       ' program bytes generated' ; goes after the size of the program
                    fcb       $00             ; end of the text
DataBytesText       fcc       ' data bytes allocated' ; goes after the size of the data area
                    fcb       $00             ; end of the text
SymbolBytesText     fcc       ' bytes used for symbols' ; goes after the size of the symbol table
                    fcb       $00             ; end of the text

PrintHexTotal       pshs      d               ; keep the number for the decimal copy
                    lda       #'$             ; mark the hexadecimal number
                    sta       ,x+             ; put it in the listing buffer
                    lda       ,s              ; get the high byte of the number back
                    lbsr      PutHexWordSpace ; add four hexadecimal digits and a space
                    puls      d               ; get the number back
PrintDecimalTotal   lbsr      AppendDecimal   ; add the number as five decimal digits
                    leay      ,u              ; point at the text that follows it
                    lbsr      AppendString    ; add the text to the line
                    lbra      PrintMessageLine ; print the line and return

FinishAssembly      lbsr      FlushCodeBuffer ; write out what is left in the code buffer
PrintSummary        bsr       PrintBlankLine  ; leave a blank line before the summary
                    ldd       <totalerrors    ; the number of errors
                    leau      <ErrorsText,pc  ; point at the errors text
                    bsr       PrintDecimalTotal ; print the errors line
                    ldd       <totalwarnings  ; the number of warnings
                    leau      <WarningsText,pc ; point at the warnings text
                    bsr       PrintDecimalTotal ; print the warnings line
                    ldd       <programbytes   ; the number of program bytes
                    leau      <ProgramBytesText,pc ; point at the program bytes text
                    bsr       PrintHexTotal   ; print it in hexadecimal and decimal
                    ldd       <databytes      ; the number of data bytes
                    leau      <DataBytesText,pc ; point at the data bytes text
                    bsr       PrintHexTotal   ; print it in hexadecimal and decimal
                    ldd       <nextsym        ; the next free symbol table entry
                    subd      <symindex       ; less the start of the index gives the size
                    leau      <SymbolBytesText,pc ; point at the symbol bytes text
                    bsr       PrintHexTotal   ; print it in hexadecimal and decimal
                    lda       <symtabopt      ; was a symbol table asked for
                    beq       EndLastPage     ; branch if not
                    bsr       PrintSymbolTable ; print the symbol table
EndLastPage         lda       <interactiveopt ; is this interactive mode
                    bne       ClosePathsAndExit ; branch if so as there is no page to finish
                    lda       <formfeedopt    ; are form feeds wanted
                    beq       PadLastPage     ; branch if not
                    lbsr      WriteFormFeed   ; end the page with a form feed
                    bra       ClosePathsAndExit ; go and close the files

PadLastPage         ldb       <linesleft      ; the lines left on the page
                    addb      #$03            ; and three more for the bottom margin
                    lbsr      WriteCRsLoop    ; end the page with carriage returns
ClosePathsAndExit   ldu       <pathstackptr   ; get the stack of open source paths
ClosePathsLoop      cmpu      <pathstack      ; is the stack empty
                    beq       ExitAssembler   ; branch if so
                    pulu      a               ; get the next open path
                    os9       I$Close         ; close it
                    bra       ClosePathsLoop  ; go back for the next path

ExitAssembler       clrb                      ; report no error to the parent process
                    os9       F$Exit          ; end the assembler

PrintBlankLine      ldx       <listbuf        ; start at the front of the listing buffer
                    lbra      PrintListingLine ; print the blank line and return

* print the symbol table in order, which takes the lower links apart as it goes
PrintSymbolTable    ldb       <pagewidth      ; the characters in a line
                    lsrb                      ; divide it by 16 as each symbol takes 16
                    lsrb                      ; now divided by 4
                    lsrb                      ; now divided by 8
                    lsrb                      ; now the number of columns
                    stb       <columns        ; save the columns in a row
                    stb       <columnsleft    ; all of them are free in the first row
                    bsr       PrintBlankLine  ; leave a blank line before the table
                    ldu       <symindex       ; point at the index of first letters
                    IFNE      DOCASE          ; symbols keep their case
                    ldb       #52             ; one index entry for each letter of either case
                    ELSE
                    ldb       #26             ; one index entry for each letter
                    ENDC                      ; DOCASE
                    pshs      b               ; keep a count of the letters left
SymbolLetterLoop    ldy       ,u++            ; get the first symbol for this letter
                    beq       NextSymbolLetter ; branch if there is none
WalkLetterTree      pshs      u,y             ; save the index pointer and the top symbol
                    bra       WalkFromTop     ; go and find the lowest symbol

DescendToLower      leau      ,y              ; make this symbol the parent
                    tfr       d,y             ; move down to the lower symbol
FindLowestLoop      ldd       $0B,y           ; is there a lower symbol still
                    bne       DescendToLower  ; branch if so to move down to it
                    bsr       PrintSymbolEntry ; print the lowest symbol
                    ldy       $0D,y           ; get the symbols greater than it
                    sty       $0B,u           ; link them to the parent in its place
                    bne       FindLowestLoop  ; branch if there are any to print them next
WalkFromTop         ldu       ,s              ; go back to the top symbol for this letter
                    ldy       $0B,u           ; get the symbols lower than it
                    bne       FindLowestLoop  ; branch if any are left to print
                    leay      ,u              ; the top symbol is now the lowest
                    bsr       PrintSymbolEntry ; print it
                    puls      u,y             ; get the index pointer and the top symbol back
                    ldy       $0D,y           ; get the symbols greater than the top one
                    bne       WalkLetterTree  ; branch if there are any to print them
NextSymbolLetter    dec       ,s              ; count this letter as done
                    bne       SymbolLetterLoop ; branch if there are more letters
                    leas      1,s             ; drop the letter count
                    lbra      PrintListingLine ; print the last row and return

* add a symbol to the row, entry: X = the listing buffer, Y = the symbol
PrintSymbolEntry    pshs      u,y             ; save the parent and the symbol
                    ldd       9,y             ; get the value of the symbol
                    lbsr      PutHexWordSpace ; add it as four hexadecimal digits and a space
                    lda       8,y             ; get the type of the symbol
                    leau      <SymbolTypeLetters,pc ; point at the letters for the types
                    lda       a,u             ; get the letter for this type
                    ldb       #C$SPAC         ; with a space after it
                    std       ,x++            ; add both to the row
                    ldb       #8              ; the most characters in a name
ListSymbolLoop      lda       ,y+             ; get the next character of the name
                    bne       AddSymbolChar   ; branch if the name goes on
                    lda       #C$SPAC         ; pad a short name with spaces
AddSymbolChar       sta       ,x+             ; add it to the row
                    decb                      ; count the character
                    bne       ListSymbolLoop  ; branch if there are more to do
                    dec       <columnsleft    ; count this column as used
                    beq       EndSymbolRow    ; branch if the row is full
                    lda       #C$SPAC         ; a space between the columns
                    sta       ,x+             ; add it to the row
                    puls      pc,u,y          ; restore the registers and return

EndSymbolRow        lbsr      PrintListingLine ; print the row and start another
                    ldb       <columns        ; the columns in a row
                    stb       <columnsleft    ; all of them are free again
                    puls      pc,u,y          ; restore the registers and return

* the letter to print for each symbol type
SymbolTypeLetters   fcb       'U              ; type 0 is undefined
                    fcb       'L              ; type 1 is a label
                    fcb       'S              ; type 2 is from SET
                    fcb       'E              ; type 3 is from EQU
                    fcb       'D              ; type 4 is a data address

* open a source file
* entry: X = the file name
* exit: A = the path to the file, never returns if it cannot be opened
OpenSourceFile      lda       #READ.          ; open it to read
                    os9       I$Open          ; open the file
                    ldb       #24             ; the cannot open error message
                    lbcs      FatalErr        ; branch if that failed to report it and exit
                    rts                       ; return with the path in A

* open the source file and handle the options, entry: X = the command line
ParseCommandLine    pshs      y,x             ; save Y and the source file name
                    bsr       OpenSourceFile  ; open the source file
                    sta       <srcpath        ; make it the current source file
NextOptionField     lbsr      FindNextField   ; find the next option
                    cmpa      #C$CR           ; is it the end of the command line
                    beq       CommandLineDone ; branch if so
                    lbsr      ParseOption     ; handle a field of options
                    lda       <objopt         ; is an object file wanted
                    beq       CommandLineDone ; branch if not
                    lda       -1,x            ; get the last character read
                    anda      #$5F            ; make it uppercase
                    cmpa      #C$CR           ; was it the end of the command line
                    beq       UseDefaultObject ; branch if so to use the default name
                    ldb       ,x              ; get the character after the option
                    cmpd      #'O*256+'=      ; was the option followed by an equals sign
                    bne       UseDefaultObject ; branch if not to use the default name
                    ldb       #22             ; the option list error message
                    lda       <objpath        ; is an object file open already
                    bne       FatalOptionErr  ; branch if so as only one is allowed
                    leax      1,x             ; skip the equals sign to the file name
                    bsr       CreateObjectFile ; create the object file
                    bra       NextOptionField ; go back for more options

UseDefaultObject    lda       <objpath        ; is an object file open already
                    bne       CommandLineDone ; branch if so
                    ldx       ,s              ; name it after the source file
                    bsr       CreateObjectFile ; create it in the execution directory
CommandLineDone     puls      pc,y,x          ; restore the registers and return

FatalOptionErr      lbra      FatalErr        ; report the error and exit

DelFirst            ldx       ,s              ; get the object file name back
                    lda       #EXEC.          ; look in the execution directory
                    os9       I$DeletX        ; delete the old object file
                    bcs       NrmCrErr        ; branch if that failed
                    puls      x               ; get the object file name to try again
* create the object file with every permission except public write
* entry: X = the file name, exit: X = just past the name
CreateObjectFile    ldd       #(WRITE.+EXEC.)*256+$2F ; write to the execution directory
                    pshs      x               ; save the name in case the file must be deleted
                    os9       I$Create        ; create the object file
* if the file already exists and -O was given then delete it first and try
* again. objopt is 1 for -O and $FF for O, added by LCB
                    bcc       GdCreate        ; branch if that worked
                    cmpb      #E$CEF          ; was it because the file exists
                    bne       NrmCrErr        ; branch if it was another error
                    lda       <objopt         ; is overwriting allowed
                    bgt       DelFirst        ; branch if so to delete the old file
NrmCrErr            orcc      #Carry          ; set carry again for the error
                    ldb       #24             ; the cannot open error message
                    leas      2,s             ; drop the saved name
                    bra       FatalOptionErr  ; go and report the error

GdCreate            leas      2,s             ; drop the saved name
                    sta       <objpath        ; save the object file path
                    rts                       ; return to the caller

* clear memory quickly by pushing it like a stack, for both the 6809 and 6309
* entry: B = the byte to clear with. enter at StkBlCl2 instead with a two byte
*          value in D, which is useful for hardware text screens like those
*          in the Level 2 grfdrv
*        X = the number of bytes to clear
*        U = the start of the area to clear
* no registers are preserved
* for an area known to be a multiple of four bytes, load X with the value, A
*    and B with the block counts and U with the end of the area, then go to
*    NormClr with three bytes on the stack for it to drop, or call FourBClr
StkBlClr            tfr       b,a             ; use the byte for both halves of the value
StkBlCl2            exg       x,d             ; put the size in D and the value in X
                    IFNE      H6309           ; the 6309 can add D to U directly
                    addr      d,u             ; point just past the end of the area
                    ELSE
                    leau      d,u             ; point just past the end of the area
                    ENDC
                    pshs      b,x             ; save the value and the low byte of the size
                    lsra                      ; divide the size by 4
                    rorb                      ; carry the remainder into the low byte
                    lsra                      ; the second halving
                    rorb                      ; gives the number of four byte blocks
                    pshs      d               ; save the number of blocks
                    ldd       2,s             ; get the low byte of the size and the value
                    anda      #%00000011      ; how many bytes are left over
                    beq       NoOdd           ; branch if none
OverLp              lsra                      ; is there an odd byte
                    bcc       Do2             ; branch if not as two bytes must be left
                    stb       ,-u             ; clear the odd byte
Chk2Byte            lsra                      ; are there two more bytes
                    bcc       NoOdd           ; branch if not
Do2                 stx       ,--u            ; clear two bytes
NoOdd               ldd       ,s++            ; get the number of blocks
                    beq       ExitClrB        ; branch if there are none
NormClr             leay      ,x              ; copy the value to fill four bytes at a time
ClrLp               pshu      x,y             ; clear four bytes
                    decb                      ; count the block
                    bne       ClrLp           ; branch if there are more in this group
                    deca                      ; count a group of 256 blocks
                    bpl       ClrLp           ; branch if there is another
ExitClrB            puls      b,x,pc          ; drop the saved value and return

* clear an area that is known to be a multiple of four bytes
* entry: the three bytes that NormClr drops are pushed here
*   X = the two byte value to clear with
*   U = just past the end of the area to clear
*   A = the number of extra groups of 256 blocks to clear
*   B = the number of blocks in the first group, where 0 means 256
FourBClr            pshs      b,x             ; save registers for the shared exit to drop
                    bra       NormClr         ; go and clear the blocks

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
