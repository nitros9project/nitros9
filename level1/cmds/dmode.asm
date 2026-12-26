********************************************************************
* DMode - Disk descriptor utility
*
* RBF descriptor utility similar to xmode.
* Use: dmode </devicename> [options]
*      dmode -<filename>   [options]
*       (allows dmode use on a saved desc)
*       (-filename will use data dir for default)
*      dmode -?  will give bit definitions
* If no options given, just returns desc info.
* All numbers must be in HEX.
* dmode
* dmode /h0 cyl=0200 sas=8 ilv=4
* dmode /d0
* dmode -?
* dmode -/d1/modules/d2.dd cyl=0028
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*          1986/09/23  Kevin Darling
* Oversized and kludgy, but works.
* Apologies for lack of comments.
*
*          1986/10/01  Kevin Darling
*
*          1986/10/02  Kevin Darling
* This version will do desc file on disk also.
*
*          1989/08/24  Roger A. Krupski (HARDWAREHACK)
* Fixed "lower case bug", allowed "$" prefix for hex
*
* -------- NitrOS9 DMODE HISTORY -----------------------------------
* 8 / 1    2003/01/31  Boisy G Pitre
* Initial import - added to standard CMDS distribution
*
* 8 / 1    2003/09/04  Boisy G Pitre
* Redid history comments to new format
*
* 1 / 4    2004/02/19  Boisy G Pitre
* Old source replaced by fcb hex dump of new dmode.bin
* May be a back-port from Carl Kreider's dmode for OSK
*
* 2 / 4    2004/02/28  Rodney V. Hamilton
* Disassembled new dmode, added comments and KD/RAK mods.

                    nam       DMode
                    ttl       program module

* Disassembled 2004/02/21 08:59:24 by Disasm v1.5 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $04

                    mod       eom,name,tylg,atrv,start,size ; module header

* set this to zero to leave out the older dmode compatibility: the tos
* option name and the dollar sign prefix on numbers
OLDMODS             equ       1               ; accept the old option spelling and the dollar sign prefix when not zero

* the data area. desc holds a copy of the whole descriptor module,
* which is changed there and only written back once every option has
* been accepted
hexcnt              rmb       1               ; the number of bytes or characters left in the option
dataptr             rmb       2               ; the descriptor byte being printed
hexin               rmb       2               ; the hexadecimal number being read
module              rmb       2               ; the linked descriptor or zero when a file is used
msize               rmb       2               ; the size of the whole module including its CRC
dsize               rmb       2               ; the size of the descriptor headers and option table
parmptr             rmb       2               ; the next parameter to read
path                rmb       1               ; the path to the descriptor file or zero when in memory
txtptr              rmb       2               ; the option table entry in use
buffer              rmb       10              ; the output buffer for a name or a digit
buflen              equ       .-buffer        ; the size of the output buffer
desc                rmb       80              ; the working copy of the descriptor
descmax             equ       .-desc          ; the largest module that fits the working copy
                    rmb       512             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /DMode/         ; module name
                    fcb       $02             ; module edition

* the options table for RBF descriptors. Each entry is six bytes: a
* leading space and a three character option name, the offset of the
* field in the module, and the size of the field in bytes. If the high
* bit of the offset is set the field is a pointer to a name, and the
* size is the longest name that may be set. A size of zero means the
* option cannot be changed
otable              fcc       " nam"          ; the name of the module
                    fcb       M$Name!$80      ; offset of the pointer to the module name
                    fcb       3               ; the longest name that may be set
nxtopt              equ       *-otable        ; the size of one table entry
optlen              equ       nxtopt-2        ; the length of the option name in an entry
optoff              equ       nxtopt-2        ; where the field offset is in an entry
optsiz              equ       nxtopt-1        ; where the field size is in an entry
                    fcc       " mgr"          ; the name of the file manager
                    fcb       M$FMgr!$80,0    ; offset of the pointer to the name which cannot be changed
                    fcc       " ddr"          ; the name of the device driver
                    fcb       M$PDev!$80,0    ; offset of the pointer to the name which cannot be changed
                    fcc       " hpn"          ; the hardware page number
                    fcb       M$Port,1        ; one byte of extended port address
                    fcc       " hpa"          ; the hardware port address
                    fcb       M$Port+1,2      ; two bytes of base port address
                    fcc       " drv"          ; the drive number
                    fcb       IT.DRV,1        ; one byte of physical drive number
                    fcc       " stp"          ; the step rate
                    fcb       IT.STP,1        ; one byte of step rate code
                    fcc       " typ"          ; the drive type
                    fcb       IT.TYP,1        ; one byte of device type
                    fcc       " dns"          ; the density
                    fcb       IT.DNS,1        ; one byte of media density
                    fcc       " cyl"          ; the cylinders
                    fcb       IT.CYL,2        ; two bytes of cylinder count
                    fcc       " sid"          ; the sides
                    fcb       IT.SID,1        ; one byte of side count
                    fcc       " vfy"          ; the write verify flag
                    fcb       IT.VFY,1        ; one byte where zero means verify
                    fcc       " sct"          ; the sectors per track
                    fcb       IT.SCT,2        ; two bytes of default sectors per track
                    fcc       " t0s"          ; the sectors on track zero
                    fcb       IT.T0S,2        ; two bytes of default sectors for track zero
                    fcc       " ilv"          ; the sector interleave
                    fcb       IT.ILV,1        ; one byte of interleave factor
                    fcc       " sas"          ; the segment allocation size
                    fcb       IT.SAS,1        ; one byte of minimum allocation in sectors
                    fcc       " wpc"          ; the write precompensation
                    fcb       IT.WPC,1        ; one byte of write precompensation cylinder for a hard disk
                    fcc       " ofs"          ; the partition offset
                    fcb       IT.OFS,2        ; two bytes of starting cylinder offset for a hard disk
                    fcc       " rwc"          ; the reduced write current
                    fcb       IT.RWC,2        ; two bytes of reduced write current cylinder for a hard disk
otblsiz             equ       (*-otable)/nxtopt ; the number of options that are printed

* entries from here on are accepted but not printed
                    ifne      OLDMODS         ; accept the old option spelling when enabled
                    fcc       " tos"          ; the old spelling of t0s which is accepted but not printed
                    fcb       IT.T0S,2        ; two bytes of default sectors for track zero
                    endc
                    fcb       $80             ; mark the end of the table

* the usage text
usage               fcb       C$LF            ; start on a new line
                    fcc       "Usage:  DMode [/<device> || -<pathlist> || -?] [option] [option] [...]" ; show the command syntax
                    fcb       C$LF            ; end the line
                    fcb       C$LF            ; leave a blank line
                    fcc       "Purpose:  To report or alter current option settings of RBF device" ; say what the command is for
                    fcb       C$LF            ; end the line
                    fcc       "          descriptors in memory or on disk in single module files." ; finish the purpose
                    fcb       C$LF            ; end the line
                    fcb       C$LF            ; leave a blank line
                    fcc       "Options:  nam, mgr, ddr, hpn, hpa, drv, stp, typ, dns, cyl, sid, vfy," ; list the options
                    fcb       C$LF            ; end the line
                    fcc       "          sct, t0s, ilv, sas, wpc, ofs, rwc." ; finish the list of options
                    fcb       C$LF            ; end the line
                    fcb       C$LF            ; leave a blank line
                    fcc       "Examples:  dmode /dd" ; show how to print a descriptor
                    fcb       C$LF            ; end the line
                    fcc       "               Prints the current option settings of the /DD descriptor" ; explain the first example
                    fcb       C$LF            ; end the line
                    fcc       "               in memory." ; finish the first explanation
                    fcb       C$LF            ; end the line
                    fcc       "           dmode -modules/h0.dd nam=H1 drv=1 cyl=03FF rwc=ffff" ; show how to change a descriptor file
                    fcb       C$LF            ; end the line
                    fcc       "               Changes the module name in the MODULES/H0.dd file to H1," ; explain the name change
                    fcb       C$LF            ; end the line
                    fcc       "               sets the physical drive number to 1, cylinders to $03FF," ; explain the drive and cylinder changes
                    fcb       C$LF            ; end the line
                    fcc       "               and the Reduced Write Current cylinder to $FFFF." ; explain the reduced write current change
                    fcb       C$LF            ; end the line
                    fcc       "           dmode -?" ; show how to ask for more help
                    fcb       C$LF            ; end the line
                    fcc       "               Prints more complete information on all of the options." ; explain the last example
                    fcb       C$CR            ; end of the usage text
uselen              equ       *-usage         ; the length of the usage text

* the option help, printed for dmode -?
infomsg             fcb       C$LF            ; start on a new line
                    fcc       "The NAM option accepts only a legal OS-9 module name with a maximum of" ; explain the limit on a new name
                    fcb       C$LF            ; end the line
                    fcc       "3 characters.  It is up to the user to ensure that there is adequate" ; warn that the name must fit
                    fcb       C$LF            ; end the line
                    fcc       "room for the module name, and if required to rename the disk file to" ; warn that the file may need renaming
                    fcb       C$LF            ; end the line
                    fcc       "suit the new module name.  The MGR and DDR options can't be changed." ; say which options are read only
                    fcb       C$LF            ; end the line
                    fcc       "All other options require hexadecimal numbers (0 through FFFF).  The" ; explain how numbers are given
                    fcb       C$LF            ; end the line
                    fcc       "WPC, OFS, and RWC options are for WDDisk descriptors only." ; say which options are for hard disks only
                    fcb       C$LF            ; end the line
                    fcb       C$LF            ; leave a blank line
                    fcc       "nam  Device Descriptor Name             " ; describe the nam option
                    fcc       "mgr  File Manager Name" ; describe the mgr option
                    fcb       C$LF            ; end the line
                    fcc       "ddr  Device Driver Name                 " ; describe the ddr option
                    fcc       "hpn  Hardware Page Number" ; describe the hpn option
                    fcb       C$LF            ; end the line
                    fcc       "hpa  Hardware Port Address              " ; describe the hpa option
                    fcc       "drv  Physical Drive Number" ; describe the drv option
                    fcb       C$LF            ; end the line
                    fcc       "stp  Step Rate Code                     " ; describe the stp option
                    fcc       "typ  Drive Type" ; describe the typ option
                    fcb       C$LF            ; end the line
                    fcc       "dns  Drive/Disk Density                 " ; describe the dns option
                    fcc       "cyl  Drive Cylinders" ; describe the cyl option
                    fcb       C$LF            ; end the line
                    fcc       "sid  Drive Sides (Heads)                " ; describe the sid option
                    fcc       "vfy  Write Verify Flag" ; describe the vfy option
                    fcb       C$LF            ; end the line
                    fcc       "sct  Sectors Per Track                  " ; describe the sct option
                    fcc       "t0s  Sectors On Track Zero" ; describe the t0s option
                    fcb       C$LF            ; end the line
                    fcc       "ilv  Sector Interleave Factor           " ; describe the ilv option
                    fcc       "sas  Segment Allocation Size" ; describe the sas option
                    fcb       C$LF            ; end the line
                    fcc       "wpc  Write Precompensation Code         " ; describe the wpc option
                    fcc       "ofs  Partition Offset Cylinder" ; describe the ofs option
                    fcb       C$LF            ; end the line
                    fcc       "rwc  Reduced Write Current Cylinder" ; describe the rwc option
                    fcb       C$CR            ; end of the option help
infolen             equ       *-infomsg       ; the length of the option help

* the text printed between an option name and its value
equal               fcb       '=              ; goes between an option name and its value

* the messages. The carriage return that ends the first one is also
* printed alone to end a line
rbfmsg              fcb       C$LF            ; start on a new line
                    fcc       "Not an RBF descriptor!" ; the descriptor is for some other file manager
cr                  fcb       C$CR            ; end of the message and a carriage return to print alone
rbflen              equ       *-rbfmsg        ; the length of the wrong type message

sizmsg              fcb       C$LF            ; start on a new line
                    fcc       "Module size out of range!" ; the module does not fit or its sizes disagree
                    fcb       C$CR            ; end of the message
sizlen              equ       *-sizmsg        ; the length of the size message

synmsg              fcb       C$LF            ; start on a new line
                    fcc       "Syntax error:  " ; goes before the option that was refused
synlen              equ       *-synmsg        ; the length of the syntax message

* print the option help on standard error and leave
morehelp            leax      >infomsg,pcr    ; point at the option help
                    ldy       #infolen        ; its length
                    bra       helpprnt        ; print it and leave

* report a module that is too big for the working copy, or too small
* for its own option table. The usage text follows the message
toobig              leax      >sizmsg,pcr     ; point at the size message
                    ldy       #sizlen         ; its length
                    bra       errprnt         ; print it and the usage

* report a descriptor that is not for an RBF device. The usage text
* follows the message
notrbf              leax      >rbfmsg,pcr     ; point at the wrong type message
                    ldy       #rbflen         ; its length

* print the message at X with its length in Y on standard error, then
* the usage text
errprnt             lda       #2              ; standard error
                    os9       I$WritLn        ; print the message

* print the usage text on standard error and leave. Failures to open
* or link the descriptor also come here
help                leax      >usage,pcr      ; point at the usage text
                    ldy       #uselen         ; its length

* print the text at X with its length in Y on standard error and leave
* with no error status
helpprnt            lda       #2              ; standard error
                    os9       I$WritLn        ; print the help
                    lbra      okayend2        ; leave without an error

* the program entry. X points at the parameters. A leading dash gives
* a descriptor file, a slash gives a device name, and -? asks for the
* option help
start               equ       *               ; the program begins here
                    ldd       #0              ; nothing is open or linked yet
                    std       <module         ; no module is linked
                    sta       <path           ; no file is open
                    ldd       ,x+             ; get the first two parameter characters
                    cmpa      #'-             ; is it a descriptor file
                    bne       link            ; branch if not
                    cmpb      #'?             ; is it a request for more help
                    beq       morehelp        ; branch if so

* read the descriptor from a file. A file name without a full path is
* found in the data directory
                    lda       #UPDAT.         ; the file is read and may be written back
                    os9       I$Open          ; open the descriptor file
                    bcs       help            ; show the usage if that failed
                    stx       <parmptr        ; remember where the options start
                    sta       <path           ; save the path number
                    ldy       #descmax        ; read no more than the working copy holds
                    leax      <desc,u         ; point at the working copy
                    os9       I$Read          ; read the descriptor
                    lbcs      error           ; branch if that failed
                    ldb       <M$Opt,x        ; get the size of the option table
                    clra                      ; make it 16 bits
                    addd      #M$DTyp         ; add the size of the headers
                    std       <dsize          ; save the descriptor size without names and CRC
                    ldd       M$Size,x        ; get the module size including its CRC
                    cmpd      #descmax        ; does it fit the working copy
                    bhi       toobig          ; branch if not
                    std       <msize          ; save the module size
                    bra       gotit           ; go check the descriptor

* copy the descriptor from memory. A and X hold the first parameter
* character and the address after it
link                cmpa      #PDELIM         ; otherwise it must be a device name
                    bne       help            ; show the usage if not
                    pshs      u               ; save the data area pointer
                    lda       #Devic          ; only look for a device descriptor
                    os9       F$Link          ; link to the descriptor in memory
                    bcs       help            ; show the usage if that failed
                    stx       <parmptr        ; remember where the options start
                    tfr       u,x             ; move the module address to X
                    puls      u               ; recover the data area pointer
                    stx       <module         ; save the module address for the update and unlink
                    ldb       <M$Opt,x        ; get the size of the option table
                    clra                      ; make it 16 bits
                    addd      #M$DTyp         ; add the size of the headers
                    std       <dsize          ; save the descriptor size without names and CRC
                    ldd       M$Size,x        ; get the module size including its CRC
                    cmpd      #descmax        ; does it fit the working copy
                    lbhi      toobig          ; branch if not
                    std       <msize          ; save the module size
                    tfr       d,y             ; count the bytes in Y
                    pshs      u               ; save the data area pointer
                    leau      <desc,u         ; point at the working copy
mloop               lda       ,x+             ; get a byte of the module
                    sta       ,u+             ; put it in the working copy
                    leay      -1,y            ; count it
                    bne       mloop           ; loop until the whole module is copied
                    puls      u               ; recover the data area pointer

* both ways in meet here with the descriptor in the working copy.
* Check that it is a sensible RBF descriptor, then print it if there
* are no options
gotit               ldd       <dsize          ; get the size of the headers and option table
                    cmpd      <msize          ; compare it with the whole module
                    lbcc      toobig          ; branch if the module is too small to hold them
                    leax      <desc,u         ; point at the working copy
                    lda       <IT.DTP,x       ; get the device type
                    cmpa      #DT.RBF         ; is it a random block device
                    lbne      notrbf          ; branch if not
                    ldx       <parmptr        ; point at the options
                    lbsr      skipspc         ; skip the spaces before them
                    cmpa      #C$CR           ; are there any options
                    lbeq      info            ; show the current settings if not
                    leax      -1,x            ; step back to the first option character

* find and set the options. X points at the parameters. Each option
* name is matched without regard to case against the table, and the
* end of the line goes on to update the descriptor
findopt             lbsr      skipspc         ; get the first character of the next option
                    stx       <parmptr        ; remember it in case of a syntax error
                    cmpa      #C$CR           ; is it the end of the parameters
                    lbeq      verify          ; update the descriptor if so
                    leay      >(otable-nxtopt),pcr ; start one entry before the option table
                    pshs      u               ; save the data area pointer
                    ldu       ,x++            ; get the second and third characters
                    ora       #'a-'A          ; make the first character lowercase
                    exg       d,u             ; bring the other two into D
                    ora       #'a-'A          ; make the second character lowercase
                    orb       #'a-'A          ; make the third character lowercase
                    exg       d,u             ; put them back in U
flup20              leay      nxtopt,y        ; move to the next table entry
                    tst       ,y              ; is it the end of the table
                    bmi       syntax          ; the option is unknown if so
                    cmpa      1,y             ; does the first character match after the space
                    bne       flup20          ; try the next entry if not
                    cmpu      2,y             ; do the other two characters match
                    bne       flup20          ; try the next entry if not

* the option was found. Y points at its table entry and X at the
* character after the name, which must be an equals sign with a value
* straight after it
                    puls      u               ; recover the data area pointer
                    sty       <txtptr         ; remember the table entry
                    ldd       ,x+             ; get the character after the name and the one after that
                    cmpa      #'=             ; is there an equals sign
                    bne       syntax          ; branch if not
                    cmpb      #C$CR           ; is the value missing at the end of the line
                    beq       syntax          ; branch if so
                    cmpb      #C$SPAC         ; is the value missing before a space
                    beq       syntax          ; branch if so
                    ldb       optsiz,y        ; get the size of the field
                    beq       syntax          ; branch if the field cannot be changed
                    stb       <hexcnt         ; save the field size
                    ldb       optoff,y        ; get the field offset and its type flag
                    bpl       setnum          ; branch if the field holds a number

* change a name option. B holds the flagged offset of the name
* pointer, X points at the new name and hexcnt holds the longest
* length allowed. The new name goes over the old one, so the user must
* make sure there is room for it in the module
                    andb      #$7F            ; drop the flag that marks a name
                    clra                      ; make the offset 16 bits
                    cmpd      <msize          ; is the pointer inside the module
                    bcc       syntax          ; branch if not
                    leay      <desc,u         ; point at the working copy
                    ldd       b,y             ; get the offset of the name
                    cmpd      <msize          ; is the name inside the module
                    bcc       syntax          ; branch if not
                    leay      d,y             ; point at the old name
                    pshs      y               ; save it as the call changes Y
                    os9       F$PrsNam        ; check the new name and get its length
                    puls      y               ; recover the old name pointer
                    bcs       syntax          ; branch if the new name is not legal
                    cmpa      #C$SPAC         ; does a space follow the name
                    beq       nameok          ; accept it if so
                    cmpa      #C$CR           ; does the line end after the name
                    bne       syntax          ; branch if not
nameok              cmpb      <hexcnt         ; is the name longer than the field allows
                    bhi       syntax          ; branch if so
ncopy               lda       ,x+             ; get a character of the new name
                    sta       ,y+             ; put it over the old name
                    decb                      ; count it
                    bne       ncopy           ; loop until the name is copied
                    lda       -1,y            ; get the last character again
                    ora       #$80            ; set the high bit to end the name
                    sta       -1,y            ; put it back
                    lbra      findopt         ; go look for another option

* report a syntax error and leave without changing the descriptor.
* parmptr points one past the start of the option at fault, which is
* printed after the message
syntax              leax      >synmsg,pcr     ; point at the syntax message
                    ldy       #synlen         ; its length
                    lda       #2              ; standard error
                    os9       I$Write         ; print the start of the message
                    ldx       <parmptr        ; get the parameter pointer back
                    leax      -1,x            ; step back to the start of the option
                    pshs      x               ; save it while counting
                    ldy       #0              ; start with a length of zero
slup                leay      1,y             ; count this character
                    lda       ,x+             ; get the character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       synsay          ; stop there if so
                    cmpa      #C$SPAC         ; is it the end of the option
                    bne       slup            ; keep counting if not
synsay              puls      x               ; recover the start of the option
                    lda       #2              ; standard error
                    os9       I$Write         ; print the option and the character that ended it
                    lbra      okayend         ; end the line and leave

* change a number option. B holds the field offset, Y points at the
* table entry and X at the value
setnum              clra                      ; make the field offset 16 bits
                    cmpd      <dsize          ; is the field inside the option table
                    bcc       syntax          ; branch if not
                    clr       <hexin          ; start with a value of zero
                    clr       <hexin+1        ; clear the low byte too

* read a hexadecimal number into hexin. It ends at a space or the end
* of the line
setloop             lda       ,x+             ; get the next character of the number
                    ifne      OLDMODS         ; allow the dollar sign prefix when enabled
                    cmpa      #'$             ; is it a dollar sign
                    beq       setloop         ; ignore it if so
                    endc
                    cmpa      #C$SPAC         ; does a space end the number
                    beq       setnum2         ; go set the field if so
                    cmpa      #C$CR           ; does the line end here
                    beq       setnum1         ; branch if so

* turn the hexadecimal character in A into its value
                    suba      #'0             ; turn a digit into its value
                    bmi       syntax          ; branch if it is below the digits
                    cmpa      #10             ; is it a decimal digit
                    bcs       num             ; branch if so
                    anda      #$5F            ; make a letter uppercase
                    suba      #'A-'0-10       ; turn a letter into its value
                    cmpa      #10             ; is it below the letters
                    bcs       syntax          ; branch if so
                    cmpa      #16             ; is it above F
                    bcc       syntax          ; branch if so

* shift the digit in A into the low end of hexin. The multiply puts
* the digit in the high half of a byte, and the rotates then feed it
* in one bit at a time
num                 ldb       #16             ; to move the digit to the high half of B
                    mul                       ; shift it up four bits
                    pshs      b               ; save the digit for shifting out
                    ldd       <hexin          ; get the number so far
                    rol       ,s              ; take the first bit of the digit
                    rolb                      ; shift it into the low byte
                    rola                      ; carry on into the high byte
                    rol       ,s              ; take the second bit of the digit
                    rolb                      ; shift it into the low byte
                    rola                      ; carry on into the high byte
                    rol       ,s              ; take the third bit of the digit
                    rolb                      ; shift it into the low byte
                    rola                      ; carry on into the high byte
                    rol       ,s              ; take the last bit of the digit
                    rolb                      ; shift it into the low byte
                    rola                      ; carry on into the high byte
                    std       <hexin          ; save the new number
                    puls      b               ; drop the used digit
                    bra       setloop         ; go get another digit

* store the number in the field, as one or two bytes by the size in
* the table
setnum1             leax      -1,x            ; step back so the carriage return is found again
setnum2             ldb       optoff,y        ; get the field offset
                    leay      <desc,u         ; point at the working copy
                    leay      b,y             ; point at the field
                    ldd       <hexin          ; get the new value
                    dec       <hexcnt         ; is it a one byte field
                    beq       setone          ; branch if so
                    std       ,y              ; set the two byte field
                    lbra      findopt         ; go look for another option

setone              tsta                      ; does the value fit in one byte
                    lbne      syntax          ; refuse it if not
                    stb       ,y              ; set the one byte field
                    lbra      findopt         ; go look for another option

* skip spaces at X. Returns the first other character in A with X one
* past it
skipspc             lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       skipspc         ; keep looking if so
                    rts                       ; return the first other character in A

* update the CRC of the working copy, then write the module back to
* its file or over the module in memory
verify              pshs      u               ; save the data area pointer
                    leau      <desc,u         ; point at the working copy
                    tfr       u,x             ; keep the module address in X
                    ldy       M$Size,x        ; get the size of the module
                    leay      -3,y            ; leave out the CRC itself
                    tfr       y,d             ; use it as an offset too
                    leau      d,u             ; point at the CRC
                    lda       #$FF            ; start the CRC with all bits set
                    sta       0,u             ; set the first byte
                    sta       1,u             ; set the second byte
                    sta       2,u             ; set the third byte
                    pshs      u               ; save the CRC pointer
                    os9       F$CRC           ; calculate the new CRC
                    puls      u               ; recover the CRC pointer
                    com       ,u+             ; store the complement of the first byte
                    com       ,u+             ; complement the second byte
                    com       ,u              ; complement the third byte
                    lda       <path           ; was the descriptor read from a file
                    beq       memmod          ; branch if it is in memory
                    ldx       #0              ; the high half of the file position
                    tfr       x,u             ; the low half as well
                    os9       I$Seek          ; go back to the start of the file
                    bcs       error           ; branch if that failed
                    puls      u               ; recover the data area pointer
                    leax      <desc,u         ; point at the working copy
                    ldy       <msize          ; write the whole module
                    os9       I$Write         ; update the descriptor file
                    bra       okayend         ; end the line and leave

* copy the working copy over the module in memory. The data area
* pointer is on the stack
memmod              ldu       ,s              ; get the data area pointer but leave it stacked
                    leax      <desc,u         ; point at the working copy
                    ldy       <msize          ; copy the whole module
                    ldu       <module         ; point at the module in memory
move                lda       ,x+             ; get a byte of the working copy
                    sta       ,u+             ; put it in the module
                    leay      -1,y            ; count it
                    bne       move            ; loop until the module is updated
                    puls      u               ; recover the data area pointer
                    bra       okayend2        ; leave without an error

* the ways out: okayend ends the line first, okayend2 leaves with no
* error, and error leaves with the status in B. A linked descriptor is
* released on the way
okayend             bsr       outcr           ; end the line
okayend2            clrb                      ; there is no error to report
error               pshs      b,cc            ; save the exit status
                    ldu       <module         ; get the linked module
                    beq       bye             ; branch if there is none
                    os9       F$UnLink        ; release the descriptor
bye                 puls      b,cc            ; recover the exit status
                    os9       F$Exit          ; and leave

* print a carriage return on standard output
outcr               leax      >cr,pcr         ; point at a carriage return
                    ldy       #1              ; print one character
                    lda       #1              ; standard output
                    os9       I$WritLn        ; end the line
                    rts                       ; return to the caller

* print the current settings, one name=value for each option. The
* count of options left is kept on the stack
info                bsr       outcr           ; start on a new line
                    ldb       #otblsiz        ; count the options that are printed
                    pshs      b               ; keep the count on the stack
                    leax      >otable,pcr     ; point at the first option
                    stx       <txtptr         ; make it the current entry
ilup                ldx       <txtptr         ; get the current entry
                    ldy       #optlen         ; the length of the name and its leading space
                    lbsr      output          ; print the option name
                    leax      >equal,pcr      ; point at the equals sign
                    ldy       #1              ; print one character
                    lbsr      output          ; print the equals sign
                    ldx       <txtptr         ; get the current entry back
                    ldb       optoff,x        ; get the field offset and its type flag
                    bpl       outnum          ; branch if the field holds a number

* print the name a pointer field leads to. B holds the flagged offset
* of the pointer. The end of the name has its high bit set
                    andb      #$7F            ; drop the flag that marks a name
                    clra                      ; make the offset 16 bits
                    cmpd      <msize          ; is the pointer inside the module
                    bcc       inext           ; leave the value blank if not
                    leay      <desc,u         ; point at the working copy
                    ldd       b,y             ; get the offset of the name
                    cmpd      <msize          ; is the name inside the module
                    bcc       inext           ; leave the value blank if not
                    leay      d,y             ; point at the name
                    lda       #buflen         ; copy no more than the buffer holds
                    leax      <buffer,u       ; point at the output buffer
                    clr       <hexcnt         ; no characters are copied yet
sloop               ldb       ,y+             ; get a character of the name
                    bpl       scopy           ; branch if it is not the last
                    andb      #$7F            ; drop the end of name flag
                    lda       #1              ; make this the last one to copy
scopy               stb       ,x+             ; put it in the output buffer
                    inc       <hexcnt         ; count the characters copied
                    deca                      ; one less to copy
                    bne       sloop           ; loop until the name ends or the buffer is full
                    ldb       <hexcnt         ; get the length copied as A is now zero
                    tfr       d,y             ; make it the number of characters to print
                    leax      <buffer,u       ; point at the output buffer
                    bsr       output          ; print the name
                    bra       inext           ; go on to the next option

* print a number field. A field beyond the option table of this
* descriptor is left blank
outnum              ldx       <txtptr         ; get the current entry
                    ldb       optsiz,x        ; get the size of the field
                    stb       <hexcnt         ; save it as the byte count
                    ldb       optoff,x        ; get the field offset
                    clra                      ; make it 16 bits
                    cmpd      <dsize          ; is the field inside the option table
                    bcc       inext           ; leave the value blank if not
                    leax      <desc,u         ; point at the working copy
                    abx                       ; point at the field
                    stx       <dataptr        ; save the field pointer

* print hexcnt bytes from dataptr as hexadecimal digits
outhex              ldx       <dataptr        ; get the field pointer
                    lda       ,x+             ; get the next byte of the number
                    stx       <dataptr        ; save the pointer to the byte after it
                    pshs      a               ; save the byte for its second digit
                    lsra                      ; move the high half down
                    lsra                      ; two bits so far
                    lsra                      ; three bits so far
                    lsra                      ; now it is the first digit
                    bsr       outone          ; print the first digit
                    puls      a               ; recover the byte
                    anda      #$0F            ; keep the low half
                    bsr       outone          ; print the second digit
                    dec       <hexcnt         ; one less byte to print
                    bne       outhex          ; loop until the number is printed

* move to the next option. A new line starts whenever the number left
* is a multiple of eight, so the three names have the first line and
* eight numbers go on each of the others
inext               ldx       <txtptr         ; get the current entry
                    leax      nxtopt,x        ; move to the next entry
                    stx       <txtptr         ; make it the current entry
                    dec       ,s              ; one less option to print
                    lbeq      okayend         ; end the line and leave after the last
                    ldb       ,s              ; get the number of options left
                    bitb      #$07            ; is it a multiple of eight
                    lbne      ilup            ; stay on this line if not
                    lbsr      outcr           ; start a new line
                    lbra      ilup            ; go print the next option

* print the low half of a byte in A as one hexadecimal digit
outone              cmpa      #10             ; is it a decimal digit
                    bcs       number          ; branch if so
                    adda      #'A-'0-10       ; skip from the digits to the letters
number              adda      #'0             ; make it a character
                    sta       <buffer         ; put it in the output buffer
                    leax      <buffer,u       ; point at it
                    ldy       #1              ; print one character

* print the text at X with its length in Y on standard output. An
* error ends the program
output              lda       #1              ; standard output
                    os9       I$Write         ; print the text
                    lbcs      error           ; branch if that failed
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
