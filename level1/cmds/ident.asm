********************************************************************
* Ident - Show module information
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*    6     ????/??/??  Kim Kempf
* Make -v flag be no verify
*
*          1982/12/30  Kim Kempf
* Add -x option
*
*   7      1093/02/18  Kim Kempf
* Display read-only header bit
* From Tandy OS-9 Level One VR 02.00.00.
*
*   8      2003/04/11  Boisy G. Pitre
* Now reports modules with a lang of Obj6309.
*
*   8r1    2005/03/07  Boisy G. Pitre
* Fixed so that an unsupported language shows ????

                    nam       Ident
                    ttl       Show module information

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; set this to 1 to include the help text

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       8

                    mod       eom,name,tylg,atrv,start,size ; module header

NAMLEN              set       32              ; the longest module name to read from a file

                    org       0               ; the data area

* the data area
linpos              rmb       2               ; the next free position in the output line
pathptr             rmb       2               ; the name of the file or module, just past its first character
bufcnt              rmb       2               ; the number of bytes in the disk buffer
bufptr              rmb       2               ; the start of the disk buffer
bufsiz              rmb       2               ; the size of the disk buffer
dolink              rmb       1               ; not zero for a module in memory
short               rmb       1               ; not zero for the short form
modvfy              rmb       1               ; not zero to skip the CRC check
fperm               rmb       1               ; the mode to open the file in
modptr              rmb       2               ; the address of the module header
modcrc              rmb       3               ; the CRC stored in the module
crc                 rmb       3               ; the CRC worked out from the module
modedit             rmb       1               ; the edition of the module
zersup              rmb       1               ; not zero once a digit has been shown
zersupbl            rmb       1               ; not zero to show leading zeros as spaces
path                rmb       1               ; the path to the file
mtype               rmb       1               ; the type and language of the module
modrev              rmb       1               ; the attributes and revision of the module
dskmodln            rmb       2               ; the module length and later the bytes left to check
dskbase1            rmb       2               ; the high half of the position of the module in the file
dskbase2            rmb       2               ; the low half of that position
linbuf              rmb       80              ; the output line
dskbuf              rmb       14              ; the header of the module read from the file
nambuf              rmb       NAMLEN          ; the module name read from the file
                    rmb       1               ; the edition when the name is as long as it can be
namsaf              rmb       251             ; a name without an end stops here, and the stack grows down to here

* the disk buffer starts at stack and runs to the end of memory, over
* the parameters. The stack itself is below it, in namsaf
stack               rmb       2048            ; the start of the disk buffer
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Ident/         ; the module name
                    fcb       edition         ; the edition number

                    ifne      DOHELP          ; include the help text if it is wanted

* the help text, only present when DOHELP is set
HelpMsg             fcb       C$LF            ; start on a new line
                    fcc       "Use: Ident [-opts] <path> [-opts]" ; the syntax line
                    fcb       C$LF            ; end the line
                    fcc       "  -m = module in memory" ; the memory option
                    fcb       C$LF            ; end the line
                    fcc       "  -s = short form" ; the short form option
                    fcb       C$LF            ; end the line
                    fcc       "  -v = don't verify CRC" ; the option to skip the CRC check
                    fcb       C$LF            ; end the line
                    fcc       "  -x = file in exec dir" ; the execution directory option
                    fcb       C$CR            ; end the help text
HelpLen             set       *-HelpMsg       ; the length of the help text
                    endc

* the messages. Each ends at the character with the high bit set
M_MInc              fcs       "Module header is incorrect!" ; shown when the memory module has no valid header
M_Hdr               fcs       "Header for: "  ; comes before the module name
M_MSiz              fcs       "Module size:"  ; comes before the module size
M_MCRC              fcs       "Module CRC: "  ; comes before the module CRC
M_HdrP              fcs       "Hdr parity: "  ; comes before the header parity
M_ExOff             fcs       "Exec. off:  "  ; comes before the execution offset
M_DatSz             fcs       "Data Size:  "  ; comes before the size of the data area
M_TLAR              fcs       "Ty/La At/Rv:"  ; comes before the type and attribute bytes
M_Edtn              fcs       "Edition:    "  ; comes before the edition
M_Mod               fcs       "mod,"          ; follows the module type
M_ReEn              fcs       "re-en,"        ; shown for a module that can be shared
M_NonShr            fcs       "non-shr,"      ; shown for a module that cannot be shared
M_RO                fcs       "R/O"           ; shown for a module that is write protected
M_RW                fcs       "R/W"           ; shown for a module that can be written to
M_Good              fcs       "(Good)"        ; follows a CRC that is right
M_Bad               fcc       "(Bad)"         ; follows a CRC that is wrong
                    fcb       $80+C$BELL      ; ring the bell and end the message

* the names of the module types, as offsets from the start of the
* table. The high half of the type and language byte is the index
TypeTbl             fcb       T_BAD-TypeTbl   ; type 0 is not used
                    fcb       T_PR-TypeTbl    ; type 1 is a program
                    fcb       T_SU-TypeTbl    ; type 2 is a subroutine module
                    fcb       T_MU-TypeTbl    ; type 3 is a multiple module
                    fcb       T_DA-TypeTbl    ; type 4 is a data module
                    fcb       T_U5-TypeTbl    ; type 5 is free for the user
                    fcb       T_U6-TypeTbl    ; type 6 is free for the user
                    fcb       T_U7-TypeTbl    ; type 7 is free for the user
                    fcb       T_U8-TypeTbl    ; type 8 is free for the user
                    fcb       T_U9-TypeTbl    ; type 9 is free for the user
                    fcb       T_UA-TypeTbl    ; type 10 is free for the user
                    fcb       T_UB-TypeTbl    ; type 11 is free for the user
                    fcb       T_SY-TypeTbl    ; type 12 is a system module
                    fcb       T_FM-TypeTbl    ; type 13 is a file manager
                    fcb       T_DRV-TypeTbl   ; type 14 is a device driver
                    fcb       T_DSC-TypeTbl   ; type 15 is a device descriptor
T_BAD               fcs       "bad type for"  ; the name of type 0
T_PR                fcs       "Prog"          ; the name of type 1
T_SU                fcs       "Subr"          ; the name of type 2
T_MU                fcs       "Multi"         ; the name of type 3
T_DA                fcs       "Data"          ; the name of type 4
T_U5                fcs       "Usr 5"         ; the name of type 5
T_U6                fcs       "Usr 6"         ; the name of type 6
T_U7                fcs       "Usr 7"         ; the name of type 7
T_U8                fcs       "Usr 8"         ; the name of type 8
T_U9                fcs       "Usr 9"         ; the name of type 9
T_UA                fcs       "Usr A"         ; the name of type 10
T_UB                fcs       "Usr B"         ; the name of type 11
T_SY                fcs       "System"        ; the name of type 12
T_FM                fcs       "File Man"      ; the name of type 13
T_DRV               fcs       "Dev Dvr"       ; the name of type 14
T_DSC               fcs       "Dev Dsc"       ; the name of type 15

* the names of the languages, as offsets from the start of the table.
* The low half of the type and language byte is the index
LangTbl             fcb       L_DA-LangTbl    ; language 0 is data
                    fcb       L_68-LangTbl    ; language 1 is 6809 code
                    fcb       L_B09-LangTbl   ; language 2 is BASIC09 code
                    fcb       L_PSC-LangTbl   ; language 3 is Pascal code
                    fcb       L_C-LangTbl     ; language 4 is C code
                    fcb       L_COB-LangTbl   ; language 5 is COBOL code
                    fcb       L_FOR-LangTbl   ; language 6 is FORTRAN code
                    fcb       L_63-LangTbl    ; language 7 is 6309 code
                    fcb       L_BAD-LangTbl   ; language 8 is not used
                    fcb       L_BAD-LangTbl   ; language 9 is not used
                    fcb       L_BAD-LangTbl   ; language 10 is not used
                    fcb       L_BAD-LangTbl   ; language 11 is not used
                    fcb       L_BAD-LangTbl   ; language 12 is not used
                    fcb       L_BAD-LangTbl   ; language 13 is not used
                    fcb       L_BAD-LangTbl   ; language 14 is not used
                    fcb       L_BAD-LangTbl   ; language 15 is not used
L_DA                fcs       "Data,"         ; the name of language 0
L_68                fcs       "6809 obj,"     ; the name of language 1
L_B09               fcs       "BASIC09 I-code," ; the name of language 2
L_PSC               fcs       "PASCAL P-code," ; the name of language 3
L_C                 fcs       "C I-code,"     ; the name of language 4
L_COB               fcs       "COBOL I-code," ; the name of language 5
L_FOR               fcs       "FORTRAN I-code," ; the name of language 6
L_63                fcs       "6309 obj,"     ; the name of language 7
L_BAD               fcs       "????"          ; shown for the languages that are not used

* the program entry. X points at the parameters and Y at the end of
* memory. All the memory above the stack is the disk buffer, so more
* memory makes the CRC check of a file quicker
start               leas      >stack,u        ; move the stack to just before the disk buffer
                    sts       <bufptr         ; save the start of the buffer
                    tfr       y,d             ; the end of memory
                    subd      <bufptr         ; take off the start of the buffer
                    std       <bufsiz         ; save the size of the buffer
                    leay      <linbuf,u       ; point at the output line
                    sty       <linpos         ; start with an empty line
                    clr       <dolink         ; assume a module in a file
                    clr       <short          ; assume the full form
                    clr       <modvfy         ; assume that the CRC is to be checked
                    clr       <zersupbl       ; leave out leading zeros
                    lda       #READ.          ; look in the data directory
                    sta       <fperm          ; save that as the mode to open the file in
                    ldd       #0              ; a zero for the next two
                    std       <pathptr        ; no name found yet
                    std       <bufcnt         ; the disk buffer is empty

* go through the parameters. The first character that is not a
* separator or a hyphen starts the name. The rest of the name is
* looked at in the same way, so a hyphen in the name is taken as the
* start of an option
IDNT02              lda       ,x+             ; get the next character
IDNT03              cmpa      #C$SPAC         ; is it a space
                    beq       IDNT02          ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    beq       IDNT02          ; branch if so to skip it
                    cmpa      #C$CR           ; is it the end of the line
                    beq       IDNT10          ; branch if so
                    cmpa      #'-             ; does it start an option
                    beq       IDNT05          ; branch if so
                    ldy       <pathptr        ; is there a name already
                    bne       IDNT02          ; branch if so as only the first one is used
                    stx       <pathptr        ; save the name with X one past its first character
                    bra       IDNT02          ; do the next character

* the characters after a hyphen are options. A character below 0 ends
* them
IDNT05              lda       ,x+             ; get the next character
                    cmpa      #'-             ; is it another hyphen
                    beq       IDNT05          ; branch if so to skip it
                    cmpa      #'0             ; can it be an option
                    bcs       IDNT03          ; branch if not as the options end here

* M is for a module in memory
                    eora      #'M             ; is it an M
                    anda      #$DF            ; take small and capital letters as the same
                    bne       IDNT06          ; branch if not
                    inc       <dolink         ; look in memory and not in a file
                    bra       IDNT05          ; do the next option

* S is for the short form
IDNT06              lda       -1,x            ; get the option again
                    eora      #'S             ; is it an S
                    anda      #$DF            ; take small and capital letters as the same
                    bne       IDNT07          ; branch if not
                    inc       <short          ; show one line for each module
                    bra       IDNT05          ; do the next option

* V is for no CRC check
IDNT07              lda       -1,x            ; get the option again
                    eora      #'V             ; is it a V
                    anda      #$DF            ; take small and capital letters as the same
                    bne       IDNT08          ; branch if not
                    inc       <modvfy         ; skip the CRC check
                    bra       IDNT05          ; do the next option

* X is for a file in the execution directory
IDNT08              lda       -1,x            ; get the option again
                    eora      #'X             ; is it an X
                    anda      #$DF            ; take small and capital letters as the same
                    bne       IDNT09          ; branch if not
                    lda       #EXEC.+READ.    ; look in the execution directory
                    sta       <fperm          ; save that as the mode to open the file in
                    bra       IDNT05          ; do the next option

IDNT09              lbra      ShowHelp        ; an unknown option so show the help text

* all the parameters have been read
IDNT10              ldx       <pathptr        ; get the name
                    lbeq      ShowHelp        ; branch if there is none to show the help text
                    leax      -1,x            ; step back to its first character

                    tst       <dolink         ; is it a module in memory
                    beq       DSKMOD          ; branch if not

* show a module in memory. U points at the module after the link, with
* the data area address on the stack
                    pshs      u               ; save the start of the data area
                    clra                      ; any module type will do
                    os9       F$Link          ; find the module
                    lbcs      IDNT99          ; exit with the error if there is none
                    stu       <modptr         ; save the address of the module
                    ldd       M$ID,u          ; get the first two bytes of the module
                    cmpd      #M$ID12         ; do they mark a module header
                    beq       IDNT12          ; branch if so
                    puls      u               ; point at the data area again
IDNT11              leay      >M_MInc,pcr     ; point at the message
                    lbsr      OutName         ; add it to the line
                    lbsr      OutEol          ; write the line
                    clrb                      ; no error
                    lbra      IDNT99          ; end the program

* copy the CRC from the last three bytes of the module
IDNT12              ldd       M$Size,u        ; get the module size
                    subd      #3              ; take off the size of the CRC
                    leax      d,u             ; point at the CRC in the module
                    puls      u               ; point at the data area again
                    leay      <modcrc,u       ; point at the place for the copy
                    pshs      u               ; save the start of the data area
                    lda       #3              ; the number of bytes in a CRC
IDNT20              ldb       ,x+             ; get the next byte
                    stb       ,y+             ; add it to the copy
                    deca                      ; one byte fewer to go
                    bne       IDNT20          ; loop until all three are copied
                    puls      u               ; point at the data area again

                    lbsr      SHOMOD          ; show the module

                    ldu       <modptr         ; point at the module
                    os9       F$UnLink        ; the module is no longer needed
                    lbcs      IDNT99          ; exit with the error if that failed
                    clrb                      ; no error
                    lbra      IDNT99          ; end the program

* show every module in a file. The high bit in namsaf ends a name that
* has no end of its own
DSKMOD              lda       #$80            ; a byte with the high bit set
                    sta       <namsaf         ; end any name that fills the name buffer
                    lda       <fperm          ; get the mode to open the file in
                    os9       I$Open          ; open the file
                    lbcs      IDNT99          ; exit with the error if that failed
                    sta       <path           ; save the path number
                    ldd       #0              ; the start of the file
                    std       <dskbase1       ; the high half of the position
                    std       <dskbase2       ; the low half of the position
                    std       <dskmodln       ; there is no module before the first one

* go to the end of the last module, where the next one should start. A
* header with a size of zero does not move the position, so the same
* bytes are then read for ever
DSKM05              ldd       <dskbase2       ; get the low half of the position
                    addd      <dskmodln       ; add the length of the last module
                    std       <dskbase2       ; save the new low half
                    bcc       DSKM07          ; branch if that did not go over 16 bits
                    ldd       <dskbase1       ; get the high half
                    addd      #1              ; add the carry
                    std       <dskbase1       ; save the new high half
DSKM07              pshs      u               ; save the start of the data area
                    ldx       <dskbase1       ; the high half of the position
                    ldu       <dskbase2       ; the low half of the position
                    lda       <path           ; the path to the file
                    os9       I$Seek          ; go to the start of the module
                    lbcs      IDNT99          ; exit with the error if that failed
                    puls      u               ; point at the data area again
                    leax      <dskbuf,u       ; point at the header buffer
                    stx       <modptr         ; use it as the address of the module
                    ldy       #M$Port         ; read a whole header
                    os9       I$Read          ; read the header
                    bcc       DSKM08          ; branch if there was something to read
                    cmpb      #E$EOF          ; was it the end of the file
                    bne       IDNT99          ; exit with the error if not
                    bra       DSKM99          ; finish without an error

DSKM08              ldd       M$ID,x          ; get the first two bytes
                    cmpd      #M$ID12         ; do they mark a module header
                    beq       DSKM10          ; branch if so
                    ldd       #1              ; step over one byte
                    std       <dskmodln       ; take that as the length of the last module
                    lbra      DSKM05          ; look there for a header

* read the CRC of the module. The position is worked out from the end
* of the module, and three is taken off after the carry has been
* noted, so it is wrong when the module ends in the first three bytes
* of a new 64K
DSKM10              pshs      u,x             ; save the header and data area addresses
                    ldd       M$Size,x        ; get the module size
                    std       <dskmodln       ; save it to find the next module
                    addd      <dskbase2       ; add the start of the module
                    tfr       d,u             ; the low half of the end of the module
                    leau      -3,u            ; step back to the CRC and keep the carry
                    ldx       <dskbase1       ; the high half of the position
                    bcc       DSKM15          ; branch if the end is in the same 64K
                    leax      1,x             ; go on to the next 64K
DSKM15              lda       <path           ; the path to the file
                    os9       I$Seek          ; go to the CRC
                    bcs       IDNT99          ; exit with the error if that failed
                    puls      u,x             ; get the header and data area addresses
                    leax      <modcrc,u       ; point at the place for the CRC
                    ldy       #3              ; the number of bytes in a CRC
                    lda       <path           ; the path to the file
                    os9       I$Read          ; read the CRC
                    bcs       IDNT99          ; exit with the error if that failed

* read the module name and the edition byte after it
                    pshs      u,x             ; save the registers for the seek
                    ldy       <modptr         ; point at the header
                    ldd       M$Name,y        ; get the offset of the name
                    addd      <dskbase2       ; add the start of the module
                    tfr       d,u             ; the low half of the position of the name
                    ldx       <dskbase1       ; the high half of the position
                    bcc       DSKM20          ; branch if the name is in the same 64K
                    leax      1,x             ; go on to the next 64K
DSKM20              lda       <path           ; the path to the file
                    os9       I$Seek          ; go to the name
                    bcs       IDNT99          ; exit with the error if that failed
                    puls      u,x             ; get the registers again
                    leax      >nambuf,u       ; point at the name buffer
                    ldy       #NAMLEN+1       ; the longest name and the edition
                    lda       <path           ; the path to the file
                    os9       I$Read          ; read the name
                    bcs       IDNT99          ; exit with the error if that failed

                    bsr       SHOMOD          ; show the module
                    lbra      DSKM05          ; go on to the next module

* the end of the file. Any part of it that is not a module was skipped
* without a message
DSKM99              clrb                      ; no error
                    bra       IDNT99          ; end the program

* the parameters are wrong. Show the help text if it is included
ShowHelp            equ       *               ; the parameters are wrong
                    ifne      DOHELP          ; show the help text if it is included
                    lda       #1              ; write to standard output
                    leax      >HelpMsg,pcr    ; point at the help text
                    ldy       #HelpLen        ; the length of the help text
                    os9       I$WritLn        ; write the help text
                    endc
                    clrb                      ; no error

IDNT99              os9       F$Exit          ; end the program

* show the module whose header is at modptr
SHOMOD              tst       <short          ; is the short form wanted
                    lbne      ShoShrt         ; branch if so

* the full form. Start with the name
                    lbsr      OutEol          ; write an empty line
                    leay      >M_Hdr,pcr      ; point at the heading
                    lbsr      OutName         ; add it to the line
                    lbsr      ShoName         ; add the module name and get the edition
                    lbsr      OutEol          ; write the line

* the module size
                    leay      >M_MSiz,pcr     ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldy       <modptr         ; point at the header
                    ldd       M$Size,y        ; get the module size
                    lbsr      HexLine         ; show it in hexadecimal and decimal

* the CRC, with the result of the check unless that is not wanted
                    leay      >M_MCRC,pcr     ; point at the text
                    lbsr      OutName         ; add it to the line
                    lbsr      CRCOut          ; add the CRC
                    tst       <modvfy         ; is the check to be skipped
                    bne       SHOM07          ; branch if so
                    lbsr      CheckCRC        ; check the CRC
                    tsta                      ; is it right
                    beq       SHOM05          ; branch if so
                    leay      >M_Bad,pcr      ; point at the text for a wrong CRC
                    lbsr      OutName         ; add it to the line
                    bra       SHOM07          ; write the line

SHOM05              leay      >M_Good,pcr     ; point at the text for a right CRC
                    lbsr      OutName         ; add it to the line
SHOM07              lbsr      OutEol          ; write the line

* the header parity
                    leay      >M_HdrP,pcr     ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldy       <modptr         ; point at the header
                    ldb       M$Parity,y      ; get the header parity
                    lbsr      Hex2Out         ; add it to the line
                    lbsr      OutEol          ; write the line

* the execution offset and the data size, which are shown only for
* programs and device drivers
                    ldy       <modptr         ; point at the header
                    ldb       M$Type,y        ; get the type and language
                    stb       <mtype          ; save them
                    andb      #TypeMask       ; keep the type
                    cmpb      #Drivr          ; is it a device driver
                    beq       SHOM10          ; branch if so
                    cmpb      #Prgrm          ; is it a program
                    bne       SHOM20          ; branch if not as it has neither

SHOM10              leay      >M_ExOff,pcr    ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldy       <modptr         ; point at the header
                    ldd       M$Exec,y        ; get the execution offset
                    lbsr      HexLine         ; show it in hexadecimal and decimal

                    leay      >M_DatSz,pcr    ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldy       <modptr         ; point at the header
                    ldd       M$Mem,y         ; get the size of the data area
                    lbsr      HexLine         ; show it in hexadecimal and decimal

* the edition
SHOM20              leay      >M_Edtn,pcr     ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldb       <modedit        ; get the edition
                    pshs      b               ; save it for the decimal number
                    lbsr      Hex2Out         ; add it in hexadecimal
                    ldb       #5              ; the size of the gap
                    lbsr      SpaceOut        ; add the gap
                    puls      b               ; get the edition again
                    clra                      ; make it a word
                    lbsr      DecOut          ; add it in decimal
                    lbsr      OutEol          ; write the line

* the two header bytes that hold the type, language, attributes and
* revision
                    leay      >M_TLAR,pcr     ; point at the text
                    lbsr      OutName         ; add it to the line
                    ldb       <mtype          ; get the type and language
                    lbsr      Hex2Out         ; add them to the line
                    ldy       <modptr         ; point at the header
                    ldb       M$Revs,y        ; get the attributes and revision
                    stb       <modrev         ; save them
                    lbsr      Hex2Out         ; add them to the line
                    lbsr      OutEol          ; write the line

* the same two bytes in words
                    ldb       <mtype          ; get the type and language
                    lsrb                      ; move the type down
                    lsrb                      ; two places
                    lsrb                      ; three places
                    lsrb                      ; all four places
                    leax      >TypeTbl,pcr    ; point at the type table
                    lda       b,x             ; get the offset of the name
                    leay      a,x             ; point at the name
                    lbsr      OutName         ; add it to the line
                    leay      >M_Mod,pcr      ; point at the word for a module
                    lbsr      OutName         ; add it to the line

                    ldb       <mtype          ; get the type and language
                    andb      #LangMask       ; keep the language
                    leax      >LangTbl,pcr    ; point at the language table
                    lda       b,x             ; get the offset of the name
                    leay      a,x             ; point at the name
                    lbsr      OutName         ; add it to the line

                    ldb       <modrev         ; get the attributes and revision
                    bitb      #ReEnt          ; can the module be shared
                    beq       ATTR10          ; branch if not
                    leay      >M_ReEn,pcr     ; point at the text for a shared module
                    lbsr      OutName         ; add it to the line
                    bra       ATTR20          ; go on with the write protection

ATTR10              leay      >M_NonShr,pcr   ; point at the text for a module that is not shared
                    lbsr      OutName         ; add it to the line
ATTR20              bitb      #ModProt        ; can the module be written to
                    beq       ATTR25          ; branch if not
                    leay      >M_RW,pcr       ; point at the text for writing allowed
                    bra       SHOM98          ; add it to the line

ATTR25              leay      >M_RO,pcr       ; point at the text for reading only
SHOM98              lbsr      OutName         ; add it to the line
                    lbsr      OutEol          ; write the line
                    rts                       ; return to the caller

* add the module name to the line and save the edition, which is the
* byte after the name
ShoName             tst       <dolink         ; is the module in memory
                    beq       SHON02          ; branch if not
                    ldy       <modptr         ; point at the header
                    ldd       M$Name,y        ; get the offset of the name
                    leay      d,y             ; point at the name
                    bra       SHON05          ; add it to the line

SHON02              leay      >nambuf,u       ; point at the name read from the file

SHON05              lbsr      OutName         ; add the name and leave Y just past it
                    lda       ,y              ; get the edition
                    sta       <modedit        ; save it
                    rts                       ; return to the caller

* show the module on one line. The edition is the first item on the
* line, but it is not known until the name has been read. So a gap is
* left for it and filled at the end
ShoShrt             ldb       #6              ; the width of the edition and a space
                    lbsr      SpaceOut        ; leave a gap for the edition

                    ldy       <modptr         ; point at the header
                    ldb       M$Type,y        ; get the type and language
                    lbsr      Hex2Out         ; add them to the line
                    bsr       CRCOut          ; add the CRC
                    tst       <modvfy         ; is the check to be skipped
                    beq       SHOS05          ; branch if not
                    lda       #C$SPAC         ; show a space in place of the result
                    bra       SHOS10          ; add it to the line

SHOS05              bsr       CheckCRC        ; check the CRC
                    tsta                      ; is it right
                    bne       SHOS10          ; branch if not with a question mark in A
                    lda       #C$PERD         ; show a full stop for a right CRC
SHOS10              lbsr      OutChar         ; add it to the line
                    lbsr      PutSpc          ; leave a space
                    bsr       ShoName         ; add the module name and get the edition
                    ldx       <linpos         ; get the end of the line
                    pshs      x               ; save it
                    leax      <linbuf,u       ; point at the start of the line
                    stx       <linpos         ; go back to the gap
                    ldb       <modedit        ; get the edition
                    inc       <zersupbl       ; fill the gap with spaces before the number
                    clra                      ; make the edition a word
                    lbsr      BinDec          ; add it in decimal
                    clr       <zersupbl       ; leave out leading zeros again
                    puls      x               ; get the end of the line
                    stx       <linpos         ; go on from there
                    lbsr      OutEol          ; write the line
                    rts                       ; return to the caller

* add the CRC stored in the module to the line
CRCOut              lda       #'$             ; the sign for hexadecimal
                    lbsr      OutChar         ; add it to the line
                    ldd       <modcrc         ; get the first two bytes
                    lbsr      Bin4Hx          ; add four digits
                    ldb       <modcrc+2       ; get the last byte
                    lbsr      Bin2Hs          ; add two digits and a space
                    rts                       ; return to the caller

* work out the CRC of the whole module. With its own CRC included a
* good module always gives the same constant. Returns with A zero if
* the CRC is right, or a question mark if not
CheckCRC            ldd       #$FFFF          ; the value to start from
                    std       <crc            ; the first two bytes
                    stb       <crc+2          ; the last byte
                    pshs      u,y,x           ; save the registers
                    leau      <crc,u          ; point at the CRC as F$CRC wants it
                    tst       <dolink         ; is the module in memory
                    beq       Check50         ; branch if not

* the module is in memory, so do it all at once
                    ldx       <modptr         ; point at the module
                    ldy       M$Size,x        ; the length of the module with its CRC
                    os9       F$CRC           ; work out the CRC
                    lbcs      IDNT99          ; exit with the error if that failed
                    bra       Check60         ; see if it is right

* the module is in a file, so go back to its start and do one buffer
* at a time
Check50             pshs      u,x             ; save the registers for the seek
                    ldx       <dskbase1       ; the high half of the position
                    ldu       <dskbase2       ; the low half of the position
                    lda       <path           ; the path to the file
                    os9       I$Seek          ; go to the start of the module
                    puls      u,x             ; get the registers again
                    lbcs      IDNT99          ; exit with the error if that failed
                    ldd       <dskmodln       ; get the module length
                    pshs      b,a             ; save it as DskCRC counts it down
                    bsr       DskCRC          ; work out the CRC
                    puls      b,a             ; get the module length again
                    std       <dskmodln       ; put it back to find the next module

Check60             puls      u,y,x           ; get the registers again
                    lda       <crc            ; get the first byte of the result
                    cmpa      #CRCCon1        ; is it right
                    bne       Check90         ; branch if not
                    ldd       <crc+1          ; get the other two bytes
                    cmpd      #CRCCon23       ; are they right
                    bne       Check90         ; branch if not
                    bra       Check95         ; the CRC is right

Check90             lda       #'?             ; say that the CRC is wrong
                    rts                       ; return to the caller

Check95             clra                      ; say that the CRC is right
                    rts                       ; return to the caller

* read the next part of the module into the disk buffer. Never reads
* past the end of the module. Returns with the carry of the read
GetBuf              lda       <path           ; the path to the file
                    ldx       <bufptr         ; point at the disk buffer
                    ldy       <bufsiz         ; the size of the buffer
                    cmpy      <dskmodln       ; is there more of the module than that
                    bls       GetBuf10        ; branch if so to fill the buffer
                    ldy       <dskmodln       ; read only the rest of the module
GetBuf10            os9       I$Read          ; read it
                    sty       <bufcnt         ; save the number of bytes read
                    rts                       ; return to the caller

* work out the CRC of a module in a file. U points at the CRC. The
* entry is at DskCRC, with the buffer empty and the module length in
* dskmodln
DskCRC10            bsr       GetBuf          ; read the next part of the module
                    lbcs      IDNT99          ; exit with the error if that failed
DskCRC              ldy       <bufcnt         ; get the number of bytes in the buffer
                    beq       DskCRC10        ; branch if it is empty to read some
                    os9       F$CRC           ; add them to the CRC
                    ldd       <dskmodln       ; get the number of bytes left
                    subd      <bufcnt         ; take off the ones just done
                    std       <dskmodln       ; save the new number
                    bne       DskCRC10        ; loop until the whole module is done
                    std       <bufcnt         ; the buffer is empty
                    rts                       ; return to the caller

* show D in hexadecimal and in decimal and write the line
HexLine             pshs      b,a             ; save the number
                    bsr       Hex4Out         ; add it in hexadecimal
                    ldb       #3              ; the size of the gap
                    bsr       SpaceOut        ; add the gap
                    puls      b,a             ; get the number again
                    bsr       DecOut          ; add it in decimal
                    bsr       OutEol          ; write the line
                    rts                       ; return to the caller

* add the high half of B as one digit. Nothing calls this or LoNybble
HiNybble            pshs      b,a             ; save the byte
                    andb      #$F0            ; keep the high half
                    lsrb                      ; move it down
                    lsrb                      ; two places
                    lsrb                      ; three places
                    lsrb                      ; all four places
DoNybble            lda       #'$             ; the sign for hexadecimal
                    bsr       OutChar         ; add it to the line
                    lbsr      HexChr          ; add the digit
                    ldb       #2              ; the size of the gap
                    bsr       SpaceOut        ; add the gap
                    puls      pc,b,a          ; return to the caller

* add the low half of B as one digit
LoNybble            pshs      b,a             ; save the byte
                    andb      #$0F            ; keep the low half
                    bra       DoNybble        ; add it to the line

* add the text at Y to the line, up to and including the character
* with the high bit set. Returns with Y just past the text
OutName             lda       ,y              ; get the next character
                    anda      #$7F            ; take off the end mark
                    bsr       OutChar         ; add it to the line
                    lda       ,y+             ; get the character with its mark and step past it
                    bpl       OutName         ; loop until the mark is found

* add a space to the line, or at OutChar the character in A. OutName
* falls into this and so adds a space after every text
Outspace            lda       #C$SPAC         ; a space

OutChar             pshs      x               ; save X for the caller
                    ldx       <linpos         ; the next free position in the line
                    sta       ,x+             ; add the character
                    stx       <linpos         ; move the position on
                    puls      pc,x            ; return to the caller

* end the line with a carriage return, write it and start a new one.
* Keeps the registers
OutEol              pshs      y,x,a           ; save the registers
                    lda       #C$CR           ; a carriage return
                    bsr       OutChar         ; end the line
                    leax      <linbuf,u       ; point at the start of the line
                    stx       <linpos         ; start again with an empty line
                    ldy       #80             ; the most that can be written
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,a        ; return to the caller

* add D as four hexadecimal digits with the sign in front and a space
* after
Hex4Out             pshs      a               ; save the high byte
                    lda       #'$             ; the sign for hexadecimal
                    bsr       OutChar         ; add it to the line
                    puls      a               ; get the high byte again
                    bsr       Bin4Hs          ; add the digits and a space
                    rts                       ; return to the caller

* add B as two hexadecimal digits with the sign in front and a space
* after
Hex2Out             pshs      a               ; save A for the caller
                    lda       #'$             ; the sign for hexadecimal
                    bsr       OutChar         ; add it to the line
                    puls      a               ; get A again
                    bsr       Bin2Hs          ; add the digits and a space
                    rts                       ; return to the caller

* add the low half of B as one hexadecimal digit with the sign in
* front. Nothing calls this
Hex1Out             pshs      a               ; save A for the caller
                    lda       #'$             ; the sign for hexadecimal
                    bsr       OutChar         ; add it to the line
                    puls      a               ; get A again
                    bsr       HexChr          ; add the digit
                    rts                       ; return to the caller

* add D as a decimal number with the sign for decimal in front
DecOut              pshs      a               ; save the high byte
                    lda       #'#             ; the sign for decimal
                    bsr       OutChar         ; add it to the line
                    puls      a               ; get the high byte again
                    bsr       BinDec          ; add the number
                    rts                       ; return to the caller

* add as many spaces as B says. Keeps the registers
SpaceOut            pshs      b,a             ; save the registers
Space01             tstb                      ; are there any more to add
                    ble       Space99         ; branch if not
                    bsr       Outspace        ; add a space
                    decb                      ; one space fewer to go
                    bra       Space01         ; see if that was the last

Space99             puls      pc,b,a          ; return to the caller

* add D as four hexadecimal digits and a space
Bin4Hs              bsr       Bin4Hx          ; add the digits
                    bra       PutSpc          ; add the space and return

* add B as two hexadecimal digits and a space
Bin2Hs              bsr       Bin2Hx          ; add the digits

* add a space to the line. Keeps A
PutSpc              pshs      a               ; save A for the caller
                    lda       #C$SPAC         ; a space
                    bsr       OutChar         ; add it to the line
                    puls      pc,a            ; return to the caller

* add D as four hexadecimal digits. The low byte is done by falling
* into Bin2Hx
Bin4Hx              exg       a,b             ; do the high byte first
                    bsr       Bin2Hx          ; add its two digits
                    tfr       a,b             ; get the low byte

* add B as two hexadecimal digits. The second one is done by falling
* into HexChr
Bin2Hx              pshs      b               ; save the byte
                    andb      #$F0            ; keep the high half
                    lsrb                      ; move it down
                    lsrb                      ; two places
                    lsrb                      ; three places
                    lsrb                      ; all four places
                    bsr       HexChr          ; add the first digit
                    puls      b               ; get the byte again
                    andb      #$0F            ; keep the low half

* add the number in B, from 0 to 15, as one hexadecimal digit
HexChr              cmpb      #9              ; is it a decimal digit
                    bls       HxChr2          ; branch if so
                    addb      #7              ; step over the characters between 9 and A
HxChr2              addb      #'0             ; make it a character
                    exg       a,b             ; OutChar takes the character from A
                    lbsr      OutChar         ; add it to the line
                    exg       a,b             ; put A and B back
                    rts                       ; return to the caller

* add D as a decimal number of up to five digits. Each digit is found
* by taking away its power of ten until that is too much. The byte
* pushed from B counts how many times that was possible
BinDec              pshs      u,y,b           ; save the registers and make room for the digit
                    leau      <TnsTbl,pcr     ; point at the powers of ten
                    clr       <zersup         ; no digit has been shown yet
                    ldy       #5              ; the number of digits

BinDc2              clr       ,s              ; start this digit at zero
BinDc3              subd      ,u              ; take off the power of ten
                    bcs       BinDc4          ; branch if that was too much
                    inc       ,s              ; count it in the digit
                    bra       BinDc3          ; take off another

BinDc4              addd      ,u++            ; put the last one back and step to the next power
                    pshs      b               ; save the low byte
                    ldb       1,s             ; get the digit
                    exg       a,b             ; put it in A and keep the high byte in B
                    bsr       ZeroSup         ; show it unless it is a leading zero
                    exg       a,b             ; put the high byte back
                    puls      b               ; get the low byte again
                    cmpy      #2              ; is only the last digit left
                    bgt       BinDc5          ; branch if there are more
                    inc       <zersup         ; show the last digit even if it is zero
BinDc5              leay      -1,y            ; one digit fewer to go
                    bne       BinDc2          ; loop until all are done
                    puls      pc,u,y,b        ; return to the caller

* the powers of ten for the decimal digits
TnsTbl              fdb       10000,1000,100,10,1 ; ten thousands down to ones

* add the digit in A to the line. A leading zero is left out, or shown
* as a space when zersupbl is set
ZeroSup             tsta                      ; is it zero
                    beq       Zero10          ; branch if so
                    sta       <zersup         ; every zero after this one is shown
Zero10              tst       <zersup         ; has a digit been shown
                    bne       Zero20          ; branch if so to show this one
                    tst       <zersupbl       ; is a space wanted in its place
                    beq       Zero15          ; branch if not
                    lda       #C$SPAC         ; a space
                    bra       Zero30          ; add it to the line

Zero15              rts                       ; return to the caller

Zero20              adda      #'0             ; make it a character
Zero30              lbra      OutChar         ; add it to the line and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
