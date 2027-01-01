********************************************************************
* XMode/TMode - SCF device/path descriptor utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      1989/06/21  Bruce Isted
* Released to public domain.
*
*   2      2004/07/29  Boisy G. Pitre
* Revamped to also assemble as tmode

                    nam       XMode/TMode
                    ttl       SCF device/path descriptor utility

* TMode's smaller option table and code keep several branches in short range.
* Let LWASM select their widths without changing the larger XMode build.
                    ifne      TMODE           ; only for tmode
                    pragma    autobranchlength ; let the assembler choose the size of the branches
                    endc

DOHELP              set       0               ; 1 to include the help text

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

BuffSize            equ       34              ; the longest text that can be shown
Edtn                equ       2               ; the edition number
MaxSize             equ       $80             ; the largest module that fits in the buffer
NameSize            equ       4               ; the longest device name
rev                 equ       0               ; the revision number

                    org       0               ; the data area
Count               rmb       1               ; the bytes of the option that are left
DataPtr             rmb       2               ; the next byte of the option
HexIn               rmb       2               ; the number from the command line
                    ifne      XMODE           ; only for xmode
ModAddr             rmb       2               ; the descriptor in memory, or zero for a file
ModSize             rmb       2               ; the size of the module
OptEnd              rmb       2               ; the offset of the end of the options in the module
                    endc
PathNmbr            rmb       1               ; the path of the file or of the device
ParmPtr             rmb       2               ; the option that is being read, for an error message
TxtPtr              rmb       2               ; the entry of the option in the table
Buffer              rmb       BuffSize        ; a text to write
ModBuff             rmb       MaxSize         ; a copy of the module or of the path options
stack               rmb       $0200           ; room for the stack and the parameters
MemSize             equ       .               ; the size of the data area

                    mod       Size,Name,Prgrm+Objct,ReEnt+rev,Entry,MemSize ; module header

Name                equ       *               ; the module name
                    ifne      XMODE           ; it has two names
                    fcc       "X"             ; the first letter of xmode
                    else
                    fcc       "T"             ; the first letter of tmode
                    endc
                    fcs       "Mode"          ; the rest of both
                    fcb       Edtn            ; the edition number

* the options. Each entry has a space and the name, then the offset of
* the option, and then its size. If the offset has its sign bit set,
* it is where the module has the offset of a text. The size zero is
* for an option that cannot be changed. A byte with its sign bit set
* ends the table
OptTable
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcc       " nam"          ; device name
                    fcb       Sign+M$Name,NameSize ; offset of the offset of the text, and its longest length
                    fcc       " mgr"          ; file manager name
                    fcb       Sign+M$FMgr,0   ; offset of the offset of the text, which cannot be changed
                    fcc       " ddr"          ; device driver name
                    fcb       Sign+M$PDev,0   ; offset of the offset of the text, which cannot be changed
                    fcc       " hpn"          ; hardware page number
                    fcb       M$Port,1        ; offset in the module and size
                    fcc       " hpa"          ; hardware port address
                    fcb       M$Port+1,2      ; offset in the module and size
                    endc
                    fcc       " upc"          ; upper case only
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.UPC,1        ; offset in the module and size
                    else
                    fcb       PD.UPC-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " bso"          ; backspace method
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.BSO,1        ; offset in the module and size
                    else
                    fcb       PD.BSO-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " dlo"          ; delete line method
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.DLO,1        ; offset in the module and size
                    else
                    fcb       PD.DLO-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " eko"          ; echo
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.EKO,1        ; offset in the module and size
                    else
                    fcb       PD.EKO-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " alf"          ; automatic line feed
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.ALF,1        ; offset in the module and size
                    else
                    fcb       PD.ALF-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " nul"          ; nulls at the end of a line
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.NUL,1        ; offset in the module and size
                    else
                    fcb       PD.NUL-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " pau"          ; page pause
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.PAU,1        ; offset in the module and size
                    else
                    fcb       PD.PAU-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " pag"          ; page length
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.PAG,1        ; offset in the module and size
                    else
                    fcb       PD.PAG-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " bsp"          ; backspace character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.BSP,1        ; offset in the module and size
                    else
                    fcb       PD.BSP-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " del"          ; delete line character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.DEL,1        ; offset in the module and size
                    else
                    fcb       PD.DEL-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " eor"          ; end of record character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.EOR,1        ; offset in the module and size
                    else
                    fcb       PD.EOR-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " eof"          ; end of file character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.EOF,1        ; offset in the module and size
                    else
                    fcb       PD.EOF-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " rpr"          ; reprint line character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.RPR,1        ; offset in the module and size
                    else
                    fcb       PD.RPR-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " dup"          ; duplicate line character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.DUP,1        ; offset in the module and size
                    else
                    fcb       PD.DUP-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " psc"          ; pause character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.PSC,1        ; offset in the module and size
                    else
                    fcb       PD.PSC-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " int"          ; interrupt character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.INT,1        ; offset in the module and size
                    else
                    fcb       PD.INT-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " qut"          ; quit character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.QUT,1        ; offset in the module and size
                    else
                    fcb       PD.QUT-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " bse"          ; backspace echo character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.BSE,1        ; offset in the module and size
                    else
                    fcb       PD.BSE-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " ovf"          ; overflow character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.OVF,1        ; offset in the module and size
                    else
                    fcb       PD.OVF-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " par"          ; type and parity code
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.PAR,1        ; offset in the module and size
                    else
                    fcb       PD.PAR-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " bau"          ; baud rate code
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.BAU,1        ; offset in the module and size
                    else
                    fcb       PD.BAU-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " xon"          ; XON character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.XON,1        ; offset in the module and size
                    else
                    fcb       PD.XON-PD.OPT,1 ; offset in the path options and size
                    endc
                    fcc       " xof"          ; XOFF character
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcb       IT.XOFF,1       ; offset in the module and size
                    else
                    fcb       PD.XOFF-PD.OPT,1 ; offset in the path options and size
                    endc
                    ifne      XMODE           ; xmode uses the device descriptor
                    fcc       " col"          ; columns of the display
                    fcb       IT.COL,1        ; offset in the module and size
                    fcc       " row"          ; rows of the display
                    fcb       IT.ROW,1        ; offset in the module and size
                    ifgt      Level-1         ; only Level 2 has windows
                    fcc       " xtp"          ; extended type code
                    fcb       IT.XTYP,1       ; offset in the module and size
                    fcc       " wnd"          ; window number
                    fcb       IT.WND,1        ; offset in the module and size
                    fcc       " val"          ; valid window flag
                    fcb       IT.VAL,1        ; offset in the module and size
                    fcc       " sty"          ; window screen type
                    fcb       IT.STY,1        ; offset in the module and size
                    fcc       " cpx"          ; x position of the corner
                    fcb       IT.CPX,1        ; offset in the module and size
                    fcc       " cpy"          ; y position of the corner
                    fcb       IT.CPY,1        ; offset in the module and size
                    fcc       " fgc"          ; foreground colour
                    fcb       IT.FGC,1        ; offset in the module and size
                    fcc       " bgc"          ; background colour
                    fcb       IT.BGC,1        ; offset in the module and size
                    fcc       " bdc"          ; border colour
                    fcb       IT.BDC,1        ; offset in the module and size
                    endc
                    endc
TablOpts            equ       (*-OptTable)/6  ; the number of entries
                    fcb       $80             ; the end of the table

* the texts
                    ifne      DOHELP          ; only with the help text
UseMsg              fcb       C$LF            ; start a new line
                    fcc       "Usage:  XMode [/<device> || -<pathlist> || -?] [option] [option] [...]" ; a line of the text
                    fcb       C$LF,C$LF       ; an empty line
                    fcc       "Purpose:  To report or alter current option settings of SCF device" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "          descriptors in memory or on disk in single module files." ; a line of the text
                    fcb       C$LF,C$LF       ; an empty line
                    fcc       "Options:  nam, mgr, ddr, hpn, hpa, upc, bso, dlo, eko, alf, nul, pau," ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "          pag, bsp, del, eor, eof, rpr, dup, psc, int, qut, bse, ovf," ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "          par, bau, xon, xof, col, row, xtp, wnd, val, sty, cpx, cpy," ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "          fgc, bgc, bdc" ; a line of the text
                    fcb       C$LF,C$LF       ; an empty line
                    fcc       "Examples:  xmode /t2" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               Prints the current option settings of the /T2 descriptor" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               in memory." ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "           xmode -modules/t4.dd nam=T2 bau=6 hpa=ff6c eof=1B" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               Changes the module name in the MODULES/T4.dd file to T2," ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               sets the baud rate code to 6,  the hardware port address" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               to $FF6C, and the end of file character to $1B." ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "           xmode -?" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "               Prints more complete information on all of the options." ; a line of the text
                    fcb       C$CR            ; end of the text
UseLen              equ       *-UseMsg        ; its length

HelpMsg             fcb       C$LF            ; start a new line
                    fcc       "The NAM option accepts only a legal OS-9 module name with a maximum of" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "4 characters.  It is up to the user to ensure that there is adequate" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "room for the module name, and if required to rename the disk file to" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "suit the new module name.  The MGR and DDR options can't be changed." ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "All other options require hexadecimal numbers (0 through FFFF).  XTP is" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "for certain ACIA descriptors only.  WND, VAL, STY, CPX, CPY, FGC, BGC," ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "and BDC are for window descriptors only." ; a line of the text
                    fcb       C$LF,C$LF       ; an empty line
                    fcc       "nam Device Name         mgr File Manager Name   ddr Device Driver Name" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "hpn H'ware Page Number  hpa H'ware Port Address upc Case Lock Flag" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "bso Backspace Method    dlo Delete Line Method  eko Screen Echo Flag" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "alf Auto Linefeed Flag  nul End Of Line Nulls   pau Page Pause Flag" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "pag Page Length         bsp Backspace Character del Delete Line Char" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "eor End Of Record Char  eof End Of File Char    rpr Reprint Line Char" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "dup Duplicate Line Char psc Pause Character     int Interrupt Character" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "qut Quit Character      bse Backspace Echo Char ovf Overflow Character" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "par Type (Parity) Code  bau Baud Rate Code      xon XON Character" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "xof XOFF Character      col Display Columns     row Display Rows" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "xtp Extended Type Code  wnd Window Number       val Valid Window Flag" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "sty Window Screen Type  cpx X Corner Position   cpy Y Corner Position" ; a line of the text
                    fcb       C$LF            ; start a new line
                    fcc       "fgc Foreground Colour   bgc Background Colour   bdc Border Colour" ; a line of the text
                    fcb       C$CR            ; end of the text
HelpLen             equ       *-HelpMsg       ; its length
                    endc

Equal               fcc       "="             ; shown between the name and the value

TypeMsg             fcc       "Not an SCF "   ; shown if the device is of another type
                    ifne      XMODE           ; the end depends on the name
                    fcc       "descriptor!"   ; for xmode
                    else
                    fcc       "path!"         ; for tmode
                    endc
CR                  fcb       C$CR            ; end of the line
TypeLen             equ       *-TypeMsg       ; its length

                    ifne      XMODE           ; only for xmode
Sizemsg             fcc       "Module size out of range!" ; shown if the module does not fit or its options are wrong
                    fcb       C$CR            ; end of the line
Sizelen             equ       *-Sizemsg       ; its length
                    endc

SynMsg              fcc       "Syntax error:  " ; shown before the option that is wrong
SynLen              equ       *-SynMsg        ; its length

* show one of the messages and leave. The help text comes after it if
* DOHELP is 1
                    ifne      DOHELP          ; only with the help text
MuchHelp            leax      HelpMsg,pc      ; point at the long help text
                    ldy       #HelpLen        ; get its length
                    bra       Helpprnt        ; write it
                    endc

                    ifne      XMODE           ; only for xmode
BadSize             leax      Sizemsg,pc      ; point at the message for the size
                    ldy       #Sizelen        ; get its length
                    bra       AddHelp         ; write it
                    endc

BadType             leax      TypeMsg,pc      ; point at the message for the type
                    ldy       #TypeLen        ; get its length

AddHelp             lda       #2              ; write to standard error
                    os9       I$WritLn        ; write the message
Help
                    ifne      DOHelp          ; only with the help text
                    leax      UseMsg,pc       ; point at the short help text
                    ldy       #UseLen         ; get its length
Helpprnt            lda       #2              ; write to standard error
                    os9       I$WritLn        ; write it
                    endc
                    lbra      OkayEnd2        ; leave with no error

* the start of the program. X points at the parameters. For xmode they
* start with a slash and the name of a device, or a dash and the name
* of a file. For tmode they can start with a period and the number of
* a standard path. The options come after that
Entry
                    ifne      XMODE           ; only for xmode
                    ldd       #0              ; there is
                    std       <ModAddr        ; no descriptor in memory
                    sta       <PathNmbr       ; and no file
                    endc
                    ldd       ,x+             ; get the first two characters
                    ifne      XMODE           ; only for xmode
                    cmpa      #'-             ; is it the name of a file
                    bne       Link            ; branch if not
                    else
                    stx       <ParmPtr        ; save the pointer
                    clr       <PathNmbr       ; use standard input if no path is given
                    cmpa      #'.             ; is it the number of a path
                    bne       Process         ; branch if not
                    subb      #'0             ; make a number of it
                    lbmi      Syntax          ; branch if it is below zero
                    cmpb      #2              ; is it a standard path
                    lbgt      Syntax          ; branch if not
                    stb       <PathNmbr       ; save it
                    leax      2,x             ; step past it
                    endc
                    ifne      DOHELP          ; only with the help text
                    cmpb      #'?             ; is it a call for help
                    beq       MuchHelp        ; branch if so
                    endc
                    ifne      XMODE           ; only for xmode

* read the descriptor from a file
                    lda       #UPDAT.         ; open it for reading and writing
                    os9       I$Open          ; open the file
                    bcs       Help            ; branch if that failed
                    stx       <ParmPtr        ; save where the options start
                    sta       <PathNmbr       ; save the path
                    ldy       #MaxSize        ; read as much as fits
                    leax      ModBuff,u       ; point at the buffer
                    os9       I$Read          ; read the module
                    lbcs      Error           ; branch if that failed
                    ldb       M$Opt,x         ; get the size of its options
                    clra                      ; make a word of it
                    addd      #M$DTyp         ; add where they start
                    std       <OptEnd         ; save where they end
                    ldd       M$Size,x        ; get the size of the module
                    cmpd      #MaxSize        ; does it fit
                    bhi       BadSize         ; branch if not
                    std       <ModSize        ; save it
                    bra       GotIt           ; go on with the options

* find the descriptor in memory and copy it
Link                cmpa      #'/             ; is it the name of a device
                    bne       Help            ; branch if not
                    pshs      u               ; save the data pointer
                    lda       #Devic          ; a device descriptor
                    os9       F$Link          ; find it
                    bcs       Help            ; branch if it is not there
                    stx       <ParmPtr        ; save where the options start
                    tfr       u,x             ; point at the module
                    puls      u               ; get the data pointer back
                    stx       <ModAddr        ; save the address of the module
                    ldb       M$Opt,x         ; get the size of its options
                    clra                      ; make a word of it
                    addd      #M$DTyp         ; add where they start
                    std       <OptEnd         ; save where they end
                    ldd       M$Size,x        ; get the size of the module
                    cmpd      #MaxSize        ; does it fit
                    lbhi      BadSize         ; branch if not
                    std       <ModSize        ; save it
                    tfr       d,y             ; copy that many bytes
                    pshs      u               ; save the data pointer
                    leau      ModBuff,u       ; point at the buffer

GetModLp            lda       ,x+             ; get a byte
                    sta       ,u+             ; copy it
                    leay      -1,y            ; count down
                    bne       GetModLp        ; branch if there are more
                    puls      u               ; get the data pointer back

GotIt               ldd       <OptEnd         ; get the end of the options
                    cmpd      <ModSize        ; is it inside the module
                    lbhs      BadSize         ; branch if not
                    leax      ModBuff,u       ; point at the copy
                    lda       M$DTyp,x        ; is it a character device
                    lbne      BadType         ; branch if not
                    ldx       <ParmPtr        ; point at the parameters
                    lbsr      SkipSpac        ; skip the spaces
                    cmpa      #C$CR           ; are there no options
                    lbeq      Info            ; branch if so to show them all
                    leax      -1,x            ; point back at the first option
                    else

* get the options of the path
Process             leax      -1,x            ; point back at the first character
                    stx       <ParmPtr        ; save that
                    leax      ModBuff,u       ; point at the buffer
                    lda       <PathNmbr       ; get the path
                    clrb                      ; SS.Opt is zero
                    os9       I$GetStt        ; get the options
                    tst       ,x              ; is it a character device
                    lbne      BadType         ; branch if not
                    ldx       <ParmPtr        ; point at the parameters
                    lbsr      SkipSpac        ; skip the spaces
                    cmpa      #C$CR           ; are there no options
                    lbeq      Info            ; branch if so to show them all
                    leax      -1,x            ; point back at the first option
                    endc

* do the options of the command line, each of which is a name, an
* equal sign and a value. They change only the copy, so that nothing
* happens if one of them is wrong
FindLp10            lbsr      SkipSpac        ; skip the spaces
                    stx       <ParmPtr        ; save where the option is
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      Verify          ; branch if so to use the copy
                    leay      OptTable-6,pc   ; point one entry before the table
                    pshs      u               ; save the data pointer
                    ldu       ,x++            ; get the second and third letters
                    ora       #$20            ; make the first one lower case
                    exg       d,u             ; get these two
                    ora       #$20            ; make the second one lower case
                    orb       #$20            ; and the third one
                    exg       d,u             ; put them back

FindLp20            leay      6,y             ; go to the next entry
                    tst       ,y              ; is that the end of the table
                    bmi       Syntax          ; branch if so
                    cmpa      1,y             ; is the first letter right
                    bne       FindLp20        ; branch if not
                    cmpu      2,y             ; are the other two right
                    bne       FindLp20        ; branch if not
                    puls      u               ; get the data pointer back
                    sty       <TxtPtr         ; save the entry
                    ldd       ,x+             ; get the next two characters and step past the first
                    cmpa      #'=             ; is there an equal sign
                    bne       Syntax          ; branch if not
                    cmpb      #C$CR           ; is there no value
                    beq       Syntax          ; branch if so
                    cmpb      #C$SPAC         ; is there a space
                    beq       Syntax          ; branch if so
                    ldb       5,y             ; get the size of the option
                    beq       Syntax          ; branch if it cannot be changed
                    stb       <Count          ; save it
                    ldb       4,y             ; get its offset
                    ifne      XMODE           ; only xmode has names
                    bpl       NumOpt          ; branch if it is a number

* change the device name. The new one goes over the old one, so there
* must be room for it in the module
                    andb      #^Sign          ; clear the sign bit
                    clra                      ; make a word of it
                    cmpd      <ModSize        ; is it inside the module
                    bhs       Syntax          ; branch if not
                    leay      ModBuff,u       ; point at the copy
                    ldd       b,y             ; get the offset of the name
                    cmpd      <ModSize        ; is it inside the module
                    bhs       Syntax          ; branch if not
                    leay      d,y             ; point at the name
                    pshs      y               ; save that
                    os9       F$PrsNam        ; is the new one a legal name
                    puls      y               ; get the pointer to the old one back
                    bcs       Syntax          ; branch if it is not
                    cmpa      #C$SPAC         ; does a space end it
                    beq       ChkLen          ; branch if so
                    cmpa      #C$CR           ; does the line end there
                    bne       Syntax          ; branch if not

ChkLen              cmpb      <Count          ; is it too long
                    bhi       Syntax          ; branch if so

SetChrLp            lda       ,x+             ; get a character
                    sta       ,y+             ; put it in the copy
                    decb                      ; count down
                    bne       SetChrLp        ; branch if there are more
                    lda       -1,y            ; get the last one
                    ora       #Sign           ; mark it as the end
                    sta       -1,y            ; put it back
                    lbra      FindLp10        ; do the next option
                    else
                    lbra      NumOpt          ; all options of tmode are numbers
                    endc

* show the option that is wrong and leave
Syntax              leax      SynMsg,pc       ; point at the message
                    ldy       #SynLen         ; get its length
                    lda       #2              ; write to standard error
                    os9       I$Write         ; write it
                    ldx       <ParmPtr        ; point after the first character of the option
                    leax      -1,x            ; point at that character
                    pshs      x               ; save it
                    ldy       #0              ; start with no length

CntLoop             leay      1,y             ; count a character
                    lda       ,x+             ; get it
                    cmpa      #C$CR           ; is it the end of the line
                    beq       SynSay          ; branch if so
                    cmpa      #C$SPAC         ; is it a space
                    bne       CntLoop         ; branch if not

SynSay              puls      x               ; point at the option
                    lda       #2              ; write to standard error
                    os9       I$Write         ; write it
                    lbra      OkayEnd         ; leave with no error

* get the hexadecimal number at X and put it in the option
NumOpt
                    ifne      XMODE           ; only xmode knows the end of the options
                    clra                      ; make a word of the offset
                    cmpd      <OptEnd         ; is it inside the options
                    bhs       Syntax          ; branch if not as this descriptor does not have it
                    endc
                    clr       <HexIn          ; start
                    clr       <HexIn+1        ; with zero

SetNumLp            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it the end of the number
                    beq       SetNum2         ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       SetNum1         ; branch if so
                    suba      #'0             ; make a number of it
                    bmi       Syntax          ; branch if it is not a digit
                    cmpa      #10             ; is it below ten
                    bcs       Num             ; branch if so
                    anda      #$5F            ; make a letter upper case
                    suba      #$11-$0A        ; make it ten or more
                    cmpa      #10             ; is it below A
                    bcs       Syntax          ; branch if so as it is not a digit
                    cmpa      #16             ; is it above F
                    bcc       Syntax          ; branch if so as it is not a digit

Num                 ldb       #16             ; move the digit to
                    mul                       ; the upper four bits
                    pshs      b               ; save that
                    ldd       <HexIn          ; get the number so far
                    rol       ,s              ; shift
                    rolb                      ; the first
                    rola                      ; bit in
                    rol       ,s              ; shift
                    rolb                      ; the second
                    rola                      ; bit in
                    rol       ,s              ; shift
                    rolb                      ; the third
                    rola                      ; bit in
                    rol       ,s              ; shift
                    rolb                      ; the last
                    rola                      ; bit in
                    std       <HexIn          ; save the number
                    puls      b               ; drop the digit
                    bra       SetNumLp        ; do the next one

SetNum1             leax      -1,x            ; point back at the end of the line

SetNum2             ldb       4,y             ; get the offset of the option
                    leay      ModBuff,u       ; point at the copy
                    leay      b,y             ; point at the option
                    ldd       <HexIn          ; get the number
                    dec       <Count          ; does the option have one byte
                    beq       SetOne          ; branch if so
                    std       ,y              ; change both bytes
                    lbra      FindLp10        ; do the next option

SetOne              tsta                      ; does the number fit in one byte
                    lbne      Syntax          ; branch if not
                    stb       ,y              ; change it

SetNDone            lbra      FindLp10        ; do the next option

* skip the spaces at X. On return A has the character after them and X
* points after that one
SkipSpac            lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpac        ; branch if so to skip it
                    rts                       ; return to the caller

* all the options were right, so use the copy. For xmode it needs a
* new CRC. It goes to the file or to the descriptor in memory
Verify
                    ifne      XMODE           ; only for xmode
                    pshs      u               ; save the data pointer
                    leau      ModBuff,u       ; point at the copy
                    tfr       u,x             ; that is where the module starts
                    ldy       M$Size,x        ; get its size
                    leay      -3,y            ; leave out the CRC
                    tfr       y,d             ; do that many bytes
                    leau      d,u             ; point at the CRC
                    lda       #$FF            ; start
                    sta       ,u              ; with
                    sta       1,u             ; all bits
                    sta       2,u             ; of it set
                    pshs      u               ; save where it is
                    os9       F$CRC           ; work it out
                    puls      u               ; point at it again
                    com       ,u+             ; a module has
                    com       ,u+             ; the complement
                    com       ,u              ; of it
                    lda       <PathNmbr       ; is there a file
                    beq       MemMod          ; branch if not
                    ldx       #0              ; go to byte
                    tfr       x,u             ; zero
                    os9       I$Seek          ; of the file
                    bcs       Error           ; branch if that failed
                    puls      u               ; get the data pointer back
                    leax      ModBuff,u       ; point at the copy
                    ldy       <ModSize        ; get its size
                    os9       I$Write         ; write it over the old one
                    else
                    leax      ModBuff,u       ; point at the copy
                    lda       <PathNmbr       ; get the path
                    clrb                      ; SS.Opt is zero
                    os9       I$SetStt        ; set the options
                    endc
                    bra       OkayEnd         ; leave with no error

                    ifne      XMODE           ; only for xmode
MemMod              ldu       ,s              ; get the data pointer
                    leax      ModBuff,u       ; point at the copy
                    ldy       <ModSize        ; get its size
                    ldu       <ModAddr        ; point at the descriptor

PutModLp            lda       ,x+             ; get a byte
                    sta       ,u+             ; put it in the descriptor
                    leay      -1,y            ; count down
                    bne       PutModLp        ; branch if there are more
                    puls      u               ; get the data pointer back
                    bra       OkayEnd2        ; leave with no error
                    endc

OkayEnd

* leave the program. Error is for a system call that failed and has
* its code in B
OkayEnd2            clrb                      ; there was no error
Error
                    ifne      XMODE           ; only for xmode
                    pshs      b,cc            ; save the result
                    ldu       <ModAddr        ; is there a descriptor from memory
                    beq       Bye             ; branch if not
                    os9       F$UnLink        ; let it go

Bye                 puls      b,cc            ; get the result back
                    endc
                    os9       F$Exit          ; leave the program

* end the line on standard output
OutCR               leax      CR,pc           ; point at a carriage return
                    ldy       #1              ; write one character
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it
                    rts                       ; return to the caller

* show all the options, eight to a line. For tmode the name of the
* device comes first
Info
                    ifne      TMODE           ; only for tmode
                    lda       <PathNmbr       ; get the path
                    leax      Buffer,u        ; point at the space for the name
                    ldb       #PDELIM         ; start it
                    stb       ,x+             ; with a slash
                    ldb       #SS.DevNm       ; ask for the name of the device
                    os9       I$GetStt        ; get it
go@                 ldb       ,x+             ; get a character
                    bpl       go@             ; branch if it is not the last one
                    andb      #$7F            ; drop the bit that marks it
                    stb       -1,x            ; put it back
                    ldb       #C$CR           ; end
                    stb       ,x              ; the line
                    leax      Buffer,u        ; point at the name
                    ldy       #80             ; write no more than this
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write it
                    endc

                    leax      OptTable,pc     ; point at the options
                    stx       <TxtPtr         ; start with the first one

                    clr       ,-s             ; none have been shown
InfoLoop            ldx       <TxtPtr         ; point at the entry
                    ldy       #4              ; a space and the name
                    lbsr      OutPut          ; write them
                    leax      Equal,pc        ; point at the equal sign
                    ldy       #1              ; write one character
                    lbsr      OutPut          ; write it
                    ldx       <TxtPtr         ; point at the entry again
                    ldb       4,x             ; get the offset of the option
                    ifne      XMODE           ; only xmode has names
                    bpl       PrintHex        ; branch if it is a number
                    andb      #^Sign          ; clear the sign bit
                    clra                      ; make a word of it
                    cmpd      <ModSize        ; is it inside the module
                    bhs       MovePtr         ; branch if not to leave the value empty
                    leay      ModBuff,u       ; point at the copy
                    ldd       b,y             ; get the offset of the text
                    cmpd      <ModSize        ; is it inside the module
                    bhs       MovePtr         ; branch if not to leave the value empty
                    leay      d,y             ; point at the text
                    lda       #BuffSize       ; copy no more than this
                    leax      Buffer,u        ; point at the buffer
                    clr       <Count          ; count the characters

CharCopy            ldb       ,y+             ; get a character
                    bpl       NotLast         ; branch if it is not the last one
                    andb      #^Sign          ; drop the bit that marks it
                    lda       #1              ; make it the last one here

NotLast             stb       ,x+             ; copy it
                    inc       <Count          ; count it
                    deca                      ; was that the last one
                    bne       CharCopy        ; branch if not
                    ldb       <Count          ; get the count
                    tfr       d,y             ; with a high byte of zero
                    leax      Buffer,u        ; point at the buffer
                    bsr       OutPut          ; write the text
                    bra       MovePtr         ; go to the next option
                    endc

* show an option that is a number
PrintHex            ldx       <TxtPtr         ; point at the entry
                    ldb       5,x             ; get the size of the option
                    stb       <Count          ; save it
                    ldb       4,x             ; get its offset
                    ifne      XMODE           ; only xmode knows the end of the options
                    clra                      ; make a word of it
                    cmpd      <OptEnd         ; is it inside the options
                    bhs       MovePtr         ; branch if not to leave the value empty
                    endc
                    leax      ModBuff,u       ; point at the copy
                    abx                       ; point at the option
                    stx       <DataPtr        ; save that

NumLoop             ldx       <DataPtr        ; point at the next byte
                    lda       ,x+             ; get it
                    stx       <DataPtr        ; save where the one after it is
                    pshs      a               ; save the byte
                    lsra                      ; get
                    lsra                      ; the
                    lsra                      ; upper
                    lsra                      ; four bits
                    bsr       OutOne          ; show them
                    puls      a               ; get the byte back
                    anda      #$0F            ; get the lower four bits
                    bsr       OutOne          ; show them
                    dec       <Count          ; was that the last byte
                    bne       NumLoop         ; branch if not

MovePtr             ldx       <TxtPtr         ; point at the entry
                    leax      6,x             ; go to the next one
                    stx       <TxtPtr         ; save that
                    ldb       ,s+             ; get the count of the options
                    incb                      ; count this one
                    cmpb      #TablOpts       ; was that the last one
                    lbeq      OkayEnd         ; branch if so
                    pshs      b               ; save the count
                    bitb      #7              ; have eight more been shown
                    lbne      InfoLoop        ; branch if not
                    lbsr      OutCR           ; end the line
                    lbra      InfoLoop        ; show the next option

* show the hexadecimal digit in A
OutOne              cmpa      #10             ; is it below ten
                    bcs       Number          ; branch if so
                    adda      #$11-10         ; go on with the letters

Number              adda      #'0             ; make a character of it
                    sta       <Buffer         ; put it in the buffer
                    leax      Buffer,u        ; point at it
                    ldy       #1              ; write one character

* write Y characters at X to standard output
OutPut              lda       #1              ; write to standard output
                    os9       I$Write         ; write them
                    lbcs      Error           ; branch if that failed
                    rts                       ; return to the caller

                    emod                      ; module CRC
Size                equ       *               ; the end of the module
                    end                       ; end of the source
