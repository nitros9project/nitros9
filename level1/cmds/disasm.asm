********************************************************************
* Disasm - 6809/6309 disassembler
*
* Disasm v1.5 (c) 1988 by Ron Lammardo
* 6309 additions by L. Curtis Boyle Jan. 1993
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      1987/03/12  Ron Lammardo
* Added code for line,address,obj display added options 'o' and 'x'.
*
*   3      1987/04/02  Ron Lammardo
* Added code to provide commented disassembly of device descriptors.
*
*   4      1987/11/16  Ron Lammardo
* Fixed restart link failure, added code to display direct page addresses.
*
*   5      1988/02/22  Ron Lammardo
* Added code to display dp/u offsets; added code to display fcb bytes
* preceding eom; added code for z option (hex input disassembly);
* added code to display date/time run
*
*          1993/01/23  L. Curtis Boyle
* Added code to handle 6309 instruction set additions
*
*          2003/04/22  Rodney V. Hamilton
* Added 4-digit year output.
*
*          2003/07/09  Rodney V. Hamilton
* Changed output format of 6309 Bit commands.
*
*          2003/08/14  Rodney V. Hamilton
* Added code to output "end" line
*
*          2004/03/11  Rodney V. Hamilton
* Updated TFM register selection
*
*          2004/07/15  Robert Gault
* Added code to indicate manual start and end for disassembly.
*
*          2004/08/08  Robert Gault
* Changed getbyte routine to make "in memory" and disk i/o synchronize.
* This also required a slight change to gotmod. Added testing so that manual
* end/stop can't exceed module length. Almost have L lables working in Label
* field. If there should be lables and you don't see them, use the s option
* with s$0004$length_of_module. Then you should be able to use any values
* for start/stop and the L labels will still be present.
* Change in z option required by change in getbyte.
* S option uses fake data size. Added minor changes suggested by R.V.H.
*
*         2005/10/13  Robert Gault
* Forced to shrink labeltab size so that os9boot could be disassembled.
*   6     2019/07/25  L. Curtis Boyle
* Fixed bug where PSHU/PULU would try and push/pull U onto itself. (chk.f7)
* Also, changed edition # since _so_ many changes (including 6309 support)
*  have been added since edition 5
*   6r1   2020/12/08  L. Curtis Boyle
* Added I$ModDsc to I/O SWI2 call names

                    nam       Disasm
                    ttl       6809/6309 disassembler

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

typ                 set       Prgrm+Objct
attrev              set       ReEnt+revision
revision            set       $01
edtn                set       6
edition             equ       $30+edtn        ; edition as an ascii digit for the banner

                    mod       eom,mname,typ,attrev,start,datend ; module header

* the opcode type table holds offsets from the start of the module, so
* the dispatch code needs the address of the header
pcrzero             equ       *-$0D           ; address of the module header for relative jumps

mname               fcs       /Disasm/        ; module name
                    fcb       edtn            ; edition byte after the name

* the two letters of the drive in the use line that is written to the
* listing
dfltdrv             fcc       /dd/            ; drive named in the use line of the listing
cr                  set       C$CR            ; line terminator in the descriptor text tables

* the data area. Several flags are cleared two at a time as words, so
* their order matters
stackhld            rmb       2               ; stack pointer at entry for unwinding
ureghold            rmb       2               ; data area pointer at entry
xreghold            rmb       2               ; the command line or module name being used
xsave               rmb       2               ; table insertion point while shifting entries
dsave               rmb       2               ; last word converted to hexadecimal
startadr            rmb       2               ; address of the first instruction to decode
modadr              rmb       2               ; address of the linked module
s_start             rmb       2               ; first address asked for with the s option
s_end               rmb       2               ; end address asked for with the s option
address             rmb       2               ; module offset of the byte last fetched
addrsave            rmb       2               ; saved address while the data area is listed
lineadr             rmb       2               ; where the next text goes in the output line
objadr              rmb       2               ; where the next object code digits go
crntadr             rmb       2               ; next byte to fetch from a module in memory
modend              rmb       2               ; module size or the limit set for reading
nameadr             rmb       2               ; module offset of the module name
size                rmb       2               ; data size of the module
temp                rmb       2               ; scratch counter and subtraction operand
readpos             rmb       2               ; where the next fetched byte is remembered
readcnt             rmb       1               ; bytes fetched since the last line was written
readclr             rmb       1               ; set to keep the fetched bytes at the end
byte                rmb       1               ; byte last fetched from the module
TFMFlag             rmb       1               ; set while decoding a TFM instruction
bitcom              rmb       1               ; set while decoding a bit instruction
indirct             rmb       1               ; set while decoding an indirect address
hexstrng            rmb       4               ; four hexadecimal digits of a converted word
decstrng            rmb       5               ; five decimal digits of a converted word
testbyte            rmb       1               ; current opcode or table index
register            rmb       1               ; base register letter of an indexed address
labladr             rmb       2               ; end of the label table
highadr             rmb       2               ; start of the data offset table
utabend             rmb       2               ; end of the data offset table
path                rmb       1               ; path number of the module file
pass                rmb       1               ; zero on the first pass and nonzero on the second
diskio              rmb       1               ; nonzero when reading the module from disk
objcnt              rmb       1               ; bytes shown in the object code column
tylghold            rmb       1               ; type and language byte of the module
atrvhold            rmb       1               ; attribute and revision byte of the module
revshold            rmb       1               ; revision number of the module

* the option flags. pass with diskio, m.opt with o.opt, s.opt with
* x.opt, z.opt with u.opt and op.cnt with descript are pairs that are
* cleared together
m.opt               rmb       1               ; m option to use a module in memory
o.opt               rmb       1               ; o option to show addresses and object code
s.opt               rmb       1               ; s option to give the start and end
x.opt               rmb       1               ; x option to use the execution directory
z.opt               rmb       1               ; z option to decode hexadecimal input
u.opt               rmb       1               ; u option to leave data offsets as numbers
op.cnt              rmb       1               ; number of options seen
descript            rmb       1               ; nonzero when the module is a device descriptor
mgradr              rmb       2               ; module offset of the file manager name
drvadr              rmb       2               ; module offset of the device driver name
desctype            rmb       1               ; device type byte of the descriptor
printadr            rmb       2               ; next entry in the descriptor text table
initsize            rmb       2               ; module offset of the end of the initialization table
counter             rmb       1               ; decimal digit being counted up
countdec            rmb       2               ; power of ten being subtracted
numline             rmb       2               ; number of the last line written
runtime             rmb       6               ; date and time of the run

* the output line. linenum, holdadr and holdobj are written only with
* the o option, otherwise the line starts at holdline. Some copies run
* past holdline into holdname, which has been used or is filled again
* by then
linenum             rmb       8               ; line number column
holdadr             rmb       5               ; address column
holdobj             rmb       11              ; object code column
holdline            rmb       56              ; source text column

* names and header lines saved while the header is read. Each ends
* with a carriage return
holdname            rmb       32              ; module name followed by a carriage return
namehold            rmb       32              ; manager or driver name from a descriptor
hldtylg             rmb       40              ; saved type and language line
hldatrv             rmb       40              ; saved attribute line
hldrev              rmb       40              ; saved revision line
hldttl              rmb       40              ; saved title line
pathlist            rmb       80              ; unused path name buffer
readbuff            rmb       20              ; bytes fetched since the last line was written

* the label table grows from the start of labeltab and the data offset
* table grows down from utabend. The symbol table is full when they
* meet
labeltab            rmb       $1D0C           ; label addresses from below and data offsets from above
lbtblend            rmb       1               ; unused label table end marker
                    rmb       255             ; room for the stack
datend              equ       .               ; size of the data area

* the names of the F$ calls, eight characters each, indexed by the
* call number. These calls are the sequence $10 $3F followed by the
* number. Unused numbers need an entry of question marks to keep the
* rest in step
os9f$tab            equ       *               ; first name in the F$ call table
                    fcc       /F$Link  /      ; call $00 to link to a module in memory
                    fcc       /F$Load  /      ; call $01 to load a module from a file
                    fcc       /F$UnLink/      ; call $02 to unlink a module
                    fcc       /F$Fork  /      ; call $03 to start a new process
                    fcc       /F$Wait  /      ; call $04 to wait for a child process to end
                    fcc       /F$Chain /      ; call $05 to replace this process with a new module
                    fcc       /F$Exit  /      ; call $06 to end this process
                    fcc       /F$Mem   /      ; call $07 to change the data memory size
                    fcc       /F$Send  /      ; call $08 to send a signal to a process
                    fcc       /F$Icpt  /      ; call $09 to set the signal handler
                    fcc       /F$Sleep /      ; call $0A to suspend the process for a time
                    fcc       /F$SSpd  /      ; call $0B to suspend another process
                    fcc       /F$ID    /      ; call $0C to get the process and user numbers
                    fcc       /F$SPrior/      ; call $0D to set the priority of a process
                    fcc       /F$SSWI  /      ; call $0E to set a software interrupt vector
                    fcc       /F$PErr  /      ; call $0F to print an error message
                    fcc       /F$PrsNam/      ; call $10 to parse one name of a path
                    fcc       /F$CmpNam/      ; call $11 to compare two names
                    fcc       /F$SchBit/      ; call $12 to search a bit map for free bits
                    fcc       /F$AllBit/      ; call $13 to allocate bits in a bit map
                    fcc       /F$DelBit/      ; call $14 to free bits in a bit map
                    fcc       /F$Time  /      ; call $15 to get the date and time
                    fcc       /F$STime /      ; call $16 to set the date and time
                    fcc       /F$CRC   /      ; call $17 to calculate a module check value
                    fcc       /F$GPrDsc/      ; call $18 to copy a process descriptor
                    fcc       /F$GBlkMp/      ; call $19 to copy the system block map
                    fcc       /F$GModDr/      ; call $1A to copy the module directory
                    fcc       /F$CpyMem/      ; call $1B to copy memory of another process
                    fcc       /F$SUser /      ; call $1C to set the user number
                    fcc       /F$UnLoad/      ; call $1D to unlink a module by name
                    fcc       /F$Alarm /      ; call $1E to set the system alarm
                    fcc       /????????/      ; call $1F is reserved and has no name
                    fcc       /????????/      ; call $20 is reserved and has no name
                    fcc       /F$NMLink/      ; call $21 to link to a module without mapping it
                    fcc       /F$NMLoad/      ; call $22 to load a module without mapping it
                    fcc       /????????/      ; call $23 is the debugger call which is shown as unknown
                    fcc       /????????/      ; call $24 is reserved and has no name
                    fcc       /F$TPS   /      ; call $25 to get the ticks per second
                    fcc       /F$TimAlm/      ; call $26 to set an alarm for one process
                    fcc       /F$VIRQ  /      ; call $27 to install or remove a virtual interrupt
                    fcc       /F$SRqMem/      ; call $28 to request system memory
                    fcc       /F$SRtMem/      ; call $29 to return system memory
                    fcc       /F$IRQ   /      ; call $2A to add or remove an interrupt polling entry
                    fcc       /F$IOQu  /      ; call $2B to wait in an input and output queue
                    fcc       /F$AProc /      ; call $2C to add a process to the active queue
                    fcc       /F$NProc /      ; call $2D to start the next process
                    fcc       /F$VModul/      ; call $2E to validate a module
                    fcc       /F$Find64/      ; call $2F to find a 64 byte block
                    fcc       /F$All64 /      ; call $30 to allocate a 64 byte block
                    fcc       /F$Ret64 /      ; call $31 to return a 64 byte block
                    fcc       /F$SSvc  /      ; call $32 to install system calls
                    fcc       /F$IODel /      ; call $33 to delete an input and output module
                    fcc       /F$SLink /      ; call $34 to link to a module for the system
                    fcc       /F$Boot  /      ; call $35 to load the bootstrap file
                    fcc       /F$BtMem /      ; call $36 to request memory for the bootstrap file
                    fcc       /F$GProcP/      ; call $37 to get a process descriptor pointer
                    fcc       /F$Move  /      ; call $38 to move data between address spaces
                    fcc       /F$AllRAM/      ; call $39 to allocate memory blocks
                    fcc       /F$AllImg/      ; call $3A to allocate memory blocks for a process image
                    fcc       /F$DelImg/      ; call $3B to free memory blocks of a process image
                    fcc       /F$SetImg/      ; call $3C to set the memory image of a process
                    fcc       /F$FreeLB/      ; call $3D to find a free low block
                    fcc       /F$FreeHB/      ; call $3E to find a free high block
                    fcc       /F$AllTsk/      ; call $3F to allocate a task number for a process
                    fcc       /F$DelTsk/      ; call $40 to free the task number of a process
                    fcc       /F$SetTsk/      ; call $41 to set the task registers of a process
                    fcc       /F$ResTsk/      ; call $42 to reserve a task number
                    fcc       /F$RelTsk/      ; call $43 to release a task number
                    fcc       /F$DATLog/      ; call $44 to convert a block and offset to an address
                    fcc       /F$DATTmp/      ; call $45 to make a temporary memory image
                    fcc       /F$LDAXY /      ; call $46 to load A from X in another memory image
                    fcc       /F$LDAXYP/      ; call $47 to load A from X and step in another image
                    fcc       /F$LDDDXY/      ; call $48 to load D from D plus X in another image
                    fcc       /F$LDABX /      ; call $49 to load A from X in another task
                    fcc       /F$STABX /      ; call $4A to store A at X in another task
                    fcc       /F$AllPrc/      ; call $4B to allocate a process descriptor
                    fcc       /F$DelPrc/      ; call $4C to free a process descriptor
                    fcc       /F$ELink /      ; call $4D to link through a module directory entry
                    fcc       /F$FModul/      ; call $4E to find a module directory entry
                    fcc       /F$MapBlk/      ; call $4F to map a memory block
                    fcc       /F$ClrBlk/      ; call $50 to clear a mapped memory block
                    fcc       /F$DelRAM/      ; call $51 to free memory blocks
                    fcc       /F$GCMDir/      ; call $52 to pack the module directory
                    fcc       /F$AlHRAM/      ; call $53 to allocate high memory blocks

* the names of the I$ calls, eight characters each, indexed by the
* call number less $80
os9i$tab            equ       *               ; first name in the I$ call table
                    fcc       /I$Attach/      ; call $80 to attach a device
                    fcc       /I$Detach/      ; call $81 to detach a device
                    fcc       /I$Dup   /      ; call $82 to duplicate a path number
                    fcc       /I$Create/      ; call $83 to create a file
                    fcc       /I$Open  /      ; call $84 to open a file
                    fcc       /I$MakDir/      ; call $85 to make a directory
                    fcc       /I$ChgDir/      ; call $86 to change a default directory
                    fcc       /I$Delete/      ; call $87 to delete a file
                    fcc       /I$Seek  /      ; call $88 to seek to a position in a file
                    fcc       /I$Read  /      ; call $89 to read bytes
                    fcc       /I$Write /      ; call $8A to write bytes
                    fcc       /I$ReadLn/      ; call $8B to read a line of text
                    fcc       /I$WritLn/      ; call $8C to write a line of text
                    fcc       /I$GetStt/      ; call $8D to get the status of a path
                    fcc       /I$SetStt/      ; call $8E to set the status of a path
                    fcc       /I$Close /      ; call $8F to close a path
                    fcc       /I$DeletX/      ; call $90 to delete a file in a chosen directory
                    fcc       /I$ModDsc/      ; call $91 to change a device descriptor in memory

* shown for a call number that is in neither table
bados9op            fcc       /????????/      ; name shown for a call outside the tables

* the mode bytes used by the three opcode tables say what follows an
* instruction, and so how its operand is read and shown
*   $FF a direct page address of one byte
*   $FE nothing, as the byte is unknown and shown as fcb
*   $FD nothing, as the instruction is complete
*   $FC a relative address of two bytes
*   $FB an immediate value of one byte
*   $FA a pair of registers in one byte
*   $F9 a relative address of one byte
*   $F8 an indexed address with one or more post bytes
*   $F7 the list of registers for a push or a pull
*   $F6 one byte, but no entry uses this mode
*   $F5 a system call number after swi
*   $F4 an extended address of two bytes
*   $F3 an immediate value of two bytes
*   $F2 an immediate value of four bytes
*   $F1 an immediate value then a memory address
*   $F0 a post byte and a direct page address for the bit instructions
*
* the instructions that start with $10. Each entry of seven bytes has
* the second byte of the opcode, a mode byte and a name of five
* characters. An entry with opcode $00 ends the table
get10tab            equ       *               ; instructions that start with $10
                    fcb       $21             ; opcode $1021
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbrn /         ; long branch never
                    fcb       $22             ; opcode $1022
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbhi /         ; long branch if higher
                    fcb       $23             ; opcode $1023
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbls /         ; long branch if lower or the same
                    fcb       $24             ; opcode $1024
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbcc /         ; long branch if carry is clear
                    fcb       $25             ; opcode $1025
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbcs /         ; long branch if carry is set
                    fcb       $26             ; opcode $1026
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbne /         ; long branch if not equal
                    fcb       $27             ; opcode $1027
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbeq /         ; long branch if equal
                    fcb       $28             ; opcode $1028
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbvc /         ; long branch if overflow is clear
                    fcb       $29             ; opcode $1029
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbvs /         ; long branch if overflow is set
                    fcb       $2a             ; opcode $102A
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbpl /         ; long branch if plus
                    fcb       $2b             ; opcode $102B
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbmi /         ; long branch if minus
                    fcb       $2c             ; opcode $102C
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbge /         ; long branch if greater or equal
                    fcb       $2d             ; opcode $102D
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lblt /         ; long branch if less
                    fcb       $2e             ; opcode $102E
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lbgt /         ; long branch if greater
                    fcb       $2f             ; opcode $102F
                    fcb       $fc             ; relative branch of two bytes
                    fcc       /lble /         ; long branch if less or equal
                    fcb       $30             ; opcode $1030
                    fcb       $fa             ; a pair of registers
                    fcc       /addr /         ; add one register to another
                    fcb       $31             ; opcode $1031
                    fcb       $fa             ; a pair of registers
                    fcc       /adcr /         ; add one register and carry to another
                    fcb       $32             ; opcode $1032
                    fcb       $fa             ; a pair of registers
                    fcc       /subr /         ; subtract one register from another
                    fcb       $33             ; opcode $1033
                    fcb       $fa             ; a pair of registers
                    fcc       /sbcr /         ; subtract one register and borrow from another
                    fcb       $34             ; opcode $1034
                    fcb       $fa             ; a pair of registers
                    fcc       /andr /         ; and one register into another
                    fcb       $35             ; opcode $1035
                    fcb       $fa             ; a pair of registers
                    fcc       /orr  /         ; or one register into another
                    fcb       $36             ; opcode $1036
                    fcb       $fa             ; a pair of registers
                    fcc       /eorr /         ; exclusive or one register into another
                    fcb       $37             ; opcode $1037
                    fcb       $fa             ; a pair of registers
                    fcc       /cmpr /         ; compare two registers
                    fcb       $38             ; opcode $1038
                    fcb       $fd             ; no operand
                    fcc       /pshsw/         ; push W on the system stack
                    fcb       $39             ; opcode $1039
                    fcb       $fd             ; no operand
                    fcc       /pulsw/         ; pull W from the system stack
                    fcb       $3a             ; opcode $103A
                    fcb       $fd             ; no operand
                    fcc       /pshuw/         ; push W on the user stack
                    fcb       $3b             ; opcode $103B
                    fcb       $fd             ; no operand
                    fcc       /puluw/         ; pull W from the user stack
                    fcb       $40             ; opcode $1040
                    fcb       $fd             ; no operand
                    fcc       /negd /         ; negate D
                    fcb       $43             ; opcode $1043
                    fcb       $fd             ; no operand
                    fcc       /comd /         ; complement D
                    fcb       $44             ; opcode $1044
                    fcb       $fd             ; no operand
                    fcc       /lsrd /         ; shift D right
                    fcb       $46             ; opcode $1046
                    fcb       $fd             ; no operand
                    fcc       /rord /         ; rotate D right through carry
                    fcb       $47             ; opcode $1047
                    fcb       $fd             ; no operand
                    fcc       /asrd /         ; shift D right and keep its sign
                    fcb       $48             ; opcode $1048
                    fcb       $fd             ; no operand
                    fcc       /asld /         ; shift D left
                    fcb       $49             ; opcode $1049
                    fcb       $fd             ; no operand
                    fcc       /rold /         ; rotate D left through carry
                    fcb       $4a             ; opcode $104A
                    fcb       $fd             ; no operand
                    fcc       /decd /         ; decrement D
                    fcb       $4c             ; opcode $104C
                    fcb       $fd             ; no operand
                    fcc       /incd /         ; increment D
                    fcb       $4d             ; opcode $104D
                    fcb       $fd             ; no operand
                    fcc       /tstd /         ; test D
                    fcb       $4f             ; opcode $104F
                    fcb       $fd             ; no operand
                    fcc       /clrd /         ; clear D
                    fcb       $53             ; opcode $1053
                    fcb       $fd             ; no operand
                    fcc       /comw /         ; complement W
                    fcb       $54             ; opcode $1054
                    fcb       $fd             ; no operand
                    fcc       /lsrw /         ; shift W right
                    fcb       $56             ; opcode $1056
                    fcb       $fd             ; no operand
                    fcc       /rorw /         ; rotate W right through carry
                    fcb       $59             ; opcode $1059
                    fcb       $fd             ; no operand
                    fcc       /rolw /         ; rotate W left through carry
                    fcb       $5a             ; opcode $105A
                    fcb       $fd             ; no operand
                    fcc       /decw /         ; decrement W
                    fcb       $5c             ; opcode $105C
                    fcb       $fd             ; no operand
                    fcc       /incw /         ; increment W
                    fcb       $5d             ; opcode $105D
                    fcb       $fd             ; no operand
                    fcc       /tstw /         ; test W
                    fcb       $5f             ; opcode $105F
                    fcb       $fd             ; no operand
                    fcc       /clrw /         ; clear W
                    fcb       $80             ; opcode $1080
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /subw /         ; subtract from W
                    fcb       $81             ; opcode $1081
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /cmpw /         ; compare W
                    fcb       $82             ; opcode $1082
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /sbcd /         ; subtract with borrow from D
                    fcb       $83             ; opcode $1083
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /cmpd /         ; compare D
                    fcb       $84             ; opcode $1084
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /andd /         ; and into D
                    fcb       $85             ; opcode $1085
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /bitd /         ; test bits of D
                    fcb       $86             ; opcode $1086
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /ldw  /         ; load W
                    fcb       $88             ; opcode $1088
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /eord /         ; exclusive or into D
                    fcb       $89             ; opcode $1089
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /adcd /         ; add with carry to D
                    fcb       $8a             ; opcode $108A
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /ord  /         ; or into D
                    fcb       $8b             ; opcode $108B
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /addw /         ; add to W
                    fcb       $8c             ; opcode $108C
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /cmpy /         ; compare Y
                    fcb       $8e             ; opcode $108E
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /ldy  /         ; load Y
                    fcb       $90             ; opcode $1090
                    fcb       $ff             ; direct page address of one byte
                    fcc       /subw /         ; subtract from W
                    fcb       $91             ; opcode $1091
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpw /         ; compare W
                    fcb       $92             ; opcode $1092
                    fcb       $ff             ; direct page address of one byte
                    fcc       /sbcd /         ; subtract with borrow from D
                    fcb       $93             ; opcode $1093
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpd /         ; compare D
                    fcb       $94             ; opcode $1094
                    fcb       $ff             ; direct page address of one byte
                    fcc       /andd /         ; and into D
                    fcb       $95             ; opcode $1095
                    fcb       $ff             ; direct page address of one byte
                    fcc       /bitd /         ; test bits of D
                    fcb       $96             ; opcode $1096
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ldw  /         ; load W
                    fcb       $97             ; opcode $1097
                    fcb       $ff             ; direct page address of one byte
                    fcc       /stw  /         ; store W
                    fcb       $98             ; opcode $1098
                    fcb       $ff             ; direct page address of one byte
                    fcc       /eord /         ; exclusive or into D
                    fcb       $99             ; opcode $1099
                    fcb       $ff             ; direct page address of one byte
                    fcc       /adcd /         ; add with carry to D
                    fcb       $9a             ; opcode $109A
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ord  /         ; or into D
                    fcb       $9b             ; opcode $109B
                    fcb       $ff             ; direct page address of one byte
                    fcc       /addw /         ; add to W
                    fcb       $9c             ; opcode $109C
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpy /         ; compare Y
                    fcb       $9e             ; opcode $109E
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ldy  /         ; load Y
                    fcb       $9f             ; opcode $109F
                    fcb       $ff             ; direct page address of one byte
                    fcc       /sty  /         ; store Y
                    fcb       $a0             ; opcode $10A0
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /subw /         ; subtract from W
                    fcb       $a1             ; opcode $10A1
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpw /         ; compare W
                    fcb       $a2             ; opcode $10A2
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /sbcd /         ; subtract with borrow from D
                    fcb       $a3             ; opcode $10A3
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpd /         ; compare D
                    fcb       $a4             ; opcode $10A4
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /andd /         ; and into D
                    fcb       $a5             ; opcode $10A5
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /bitd /         ; test bits of D
                    fcb       $a6             ; opcode $10A6
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ldw  /         ; load W
                    fcb       $a7             ; opcode $10A7
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /stw  /         ; store W
                    fcb       $a8             ; opcode $10A8
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /eord /         ; exclusive or into D
                    fcb       $a9             ; opcode $10A9
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /adcd /         ; add with carry to D
                    fcb       $aa             ; opcode $10AA
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ord  /         ; or into D
                    fcb       $ab             ; opcode $10AB
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /addw /         ; add to W
                    fcb       $ac             ; opcode $10AC
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpy /         ; compare Y
                    fcb       $ae             ; opcode $10AE
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ldy  /         ; load Y
                    fcb       $af             ; opcode $10AF
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /sty  /         ; store Y
                    fcb       $b0             ; opcode $10B0
                    fcb       $f4             ; extended address of two bytes
                    fcc       /subw /         ; subtract from W
                    fcb       $b1             ; opcode $10B1
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpw /         ; compare W
                    fcb       $b2             ; opcode $10B2
                    fcb       $f4             ; extended address of two bytes
                    fcc       /sbcd /         ; subtract with borrow from D
                    fcb       $b3             ; opcode $10B3
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpd /         ; compare D
                    fcb       $b4             ; opcode $10B4
                    fcb       $f4             ; extended address of two bytes
                    fcc       /andd /         ; and into D
                    fcb       $b5             ; opcode $10B5
                    fcb       $f4             ; extended address of two bytes
                    fcc       /bitd /         ; test bits of D
                    fcb       $b6             ; opcode $10B6
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ldw  /         ; load W
                    fcb       $b7             ; opcode $10B7
                    fcb       $f4             ; extended address of two bytes
                    fcc       /stw  /         ; store W
                    fcb       $b8             ; opcode $10B8
                    fcb       $f4             ; extended address of two bytes
                    fcc       /eord /         ; exclusive or into D
                    fcb       $b9             ; opcode $10B9
                    fcb       $f4             ; extended address of two bytes
                    fcc       /adcd /         ; add with carry to D
                    fcb       $ba             ; opcode $10BA
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ord  /         ; or into D
                    fcb       $bb             ; opcode $10BB
                    fcb       $f4             ; extended address of two bytes
                    fcc       /addw /         ; add to W
                    fcb       $bc             ; opcode $10BC
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpy /         ; compare Y
                    fcb       $be             ; opcode $10BE
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ldy  /         ; load Y
                    fcb       $bf             ; opcode $10BF
                    fcb       $f4             ; extended address of two bytes
                    fcc       /sty  /         ; store Y
                    fcb       $ce             ; opcode $10CE
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /lds  /         ; load S
                    fcb       $dc             ; opcode $10DC
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ldq  /         ; load Q
                    fcb       $dd             ; opcode $10DD
                    fcb       $ff             ; direct page address of one byte
                    fcc       /stq  /         ; store Q
                    fcb       $de             ; opcode $10DE
                    fcb       $ff             ; direct page address of one byte
                    fcc       /lds  /         ; load S
                    fcb       $df             ; opcode $10DF
                    fcb       $ff             ; direct page address of one byte
                    fcc       /sts  /         ; store S
                    fcb       $ec             ; opcode $10EC
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ldq  /         ; load Q
                    fcb       $ed             ; opcode $10ED
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /stq  /         ; store Q
                    fcb       $ee             ; opcode $10EE
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /lds  /         ; load S
                    fcb       $ef             ; opcode $10EF
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /sts  /         ; store S
                    fcb       $fc             ; opcode $10FC
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ldq  /         ; load Q
                    fcb       $fd             ; opcode $10FD
                    fcb       $f4             ; extended address of two bytes
                    fcc       /stq  /         ; store Q
                    fcb       $fe             ; opcode $10FE
                    fcb       $f4             ; extended address of two bytes
                    fcc       /lds  /         ; load S
                    fcb       $ff             ; opcode $10FF
                    fcb       $f4             ; extended address of two bytes
                    fcc       /sts  /         ; store S
                    fcb       $00             ; end the table and match any other opcode
                    fcb       $fe             ; one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    pag                       ; start a new page in the listing

* the instructions that start with $11, laid out like the table before
* it
get11tab            equ       *               ; instructions that start with $11
                    fcb       $30             ; opcode $1130
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /band /         ; and a memory bit into a register
                    fcb       $31             ; opcode $1131
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /biand/         ; and an inverted memory bit into a register
                    fcb       $32             ; opcode $1132
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /bor  /         ; or a memory bit into a register
                    fcb       $33             ; opcode $1133
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /bior /         ; or an inverted memory bit into a register
                    fcb       $34             ; opcode $1134
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /beor /         ; exclusive or a memory bit into a register
                    fcb       $35             ; opcode $1135
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /bieor/         ; exclusive or an inverted memory bit into a register
                    fcb       $36             ; opcode $1136
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /ldbt /         ; load a register bit from memory
                    fcb       $37             ; opcode $1137
                    fcb       $f0             ; bit of a register and a bit in memory
                    fcc       /stbt /         ; store a register bit in memory
                    fcb       $38             ; opcode $1138
                    fcb       $fa             ; a pair of registers
                    fcc       /tfm  /         ; copy a block of memory
                    fcb       $39             ; opcode $1139
                    fcb       $fa             ; a pair of registers
                    fcc       /tfm  /         ; copy a block of memory
                    fcb       $3a             ; opcode $113A
                    fcb       $fa             ; a pair of registers
                    fcc       /tfm  /         ; copy a block of memory
                    fcb       $3b             ; opcode $113B
                    fcb       $fa             ; a pair of registers
                    fcc       /tfm  /         ; copy a block of memory
                    fcb       $3c             ; opcode $113C
                    fcb       $fb             ; immediate value of one byte
                    fcc       /bitmd/         ; test bits of MD
                    fcb       $3d             ; opcode $113D
                    fcb       $fb             ; immediate value of one byte
                    fcc       /ldmd /         ; load MD
                    fcb       $3f             ; opcode $113F
                    fcb       $fd             ; no operand
                    fcc       /swi3 /         ; software interrupt three
                    fcb       $43             ; opcode $1143
                    fcb       $fd             ; no operand
                    fcc       /come /         ; complement E
                    fcb       $4a             ; opcode $114A
                    fcb       $fd             ; no operand
                    fcc       /dece /         ; decrement E
                    fcb       $4c             ; opcode $114C
                    fcb       $fd             ; no operand
                    fcc       /ince /         ; increment E
                    fcb       $4d             ; opcode $114D
                    fcb       $fd             ; no operand
                    fcc       /tste /         ; test E
                    fcb       $4f             ; opcode $114F
                    fcb       $fd             ; no operand
                    fcc       /clre /         ; clear E
                    fcb       $53             ; opcode $1153
                    fcb       $fd             ; no operand
                    fcc       /comf /         ; complement F
                    fcb       $5a             ; opcode $115A
                    fcb       $fd             ; no operand
                    fcc       /decf /         ; decrement F
                    fcb       $5c             ; opcode $115C
                    fcb       $fd             ; no operand
                    fcc       /incf /         ; increment F
                    fcb       $5d             ; opcode $115D
                    fcb       $fd             ; no operand
                    fcc       /tstf /         ; test F
                    fcb       $5f             ; opcode $115F
                    fcb       $fd             ; no operand
                    fcc       /clrf /         ; clear F
                    fcb       $80             ; opcode $1180
                    fcb       $fb             ; immediate value of one byte
                    fcc       /sube /         ; subtract from E
                    fcb       $81             ; opcode $1181
                    fcb       $fb             ; immediate value of one byte
                    fcc       /cmpe /         ; compare E
                    fcb       $83             ; opcode $1183
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /cmpu /         ; compare U
                    fcb       $86             ; opcode $1186
                    fcb       $fb             ; immediate value of one byte
                    fcc       /lde  /         ; load E
                    fcb       $8b             ; opcode $118B
                    fcb       $fb             ; immediate value of one byte
                    fcc       /adde /         ; add to E
                    fcb       $8c             ; opcode $118C
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /cmps /         ; compare S
                    fcb       $8d             ; opcode $118D
                    fcb       $fb             ; immediate value of one byte
                    fcc       /divd /         ; divide D
                    fcb       $8e             ; opcode $118E
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /divq /         ; divide Q
                    fcb       $8f             ; opcode $118F
                    fcb       $f3             ; immediate value of two bytes
                    fcc       /muld /         ; multiply D
                    fcb       $90             ; opcode $1190
                    fcb       $ff             ; direct page address of one byte
                    fcc       /sube /         ; subtract from E
                    fcb       $91             ; opcode $1191
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpe /         ; compare E
                    fcb       $93             ; opcode $1193
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpu /         ; compare U
                    fcb       $96             ; opcode $1196
                    fcb       $ff             ; direct page address of one byte
                    fcc       /lde  /         ; load E
                    fcb       $97             ; opcode $1197
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ste  /         ; store E
                    fcb       $9b             ; opcode $119B
                    fcb       $ff             ; direct page address of one byte
                    fcc       /adde /         ; add to E
                    fcb       $9c             ; opcode $119C
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmps /         ; compare S
                    fcb       $9d             ; opcode $119D
                    fcb       $ff             ; direct page address of one byte
                    fcc       /divd /         ; divide D
                    fcb       $9e             ; opcode $119E
                    fcb       $ff             ; direct page address of one byte
                    fcc       /divq /         ; divide Q
                    fcb       $9f             ; opcode $119F
                    fcb       $ff             ; direct page address of one byte
                    fcc       /muld /         ; multiply D
                    fcb       $a0             ; opcode $11A0
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /sube /         ; subtract from E
                    fcb       $a1             ; opcode $11A1
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpe /         ; compare E
                    fcb       $a3             ; opcode $11A3
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpu /         ; compare U
                    fcb       $a6             ; opcode $11A6
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /lde  /         ; load E
                    fcb       $a7             ; opcode $11A7
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ste  /         ; store E
                    fcb       $ab             ; opcode $11AB
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /adde /         ; add to E
                    fcb       $ac             ; opcode $11AC
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmps /         ; compare S
                    fcb       $ad             ; opcode $11AD
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /divd /         ; divide D
                    fcb       $ae             ; opcode $11AE
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /divq /         ; divide Q
                    fcb       $af             ; opcode $11AF
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /muld /         ; multiply D
                    fcb       $b0             ; opcode $11B0
                    fcb       $f4             ; extended address of two bytes
                    fcc       /sube /         ; subtract from E
                    fcb       $b1             ; opcode $11B1
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpe /         ; compare E
                    fcb       $b3             ; opcode $11B3
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpu /         ; compare U
                    fcb       $b6             ; opcode $11B6
                    fcb       $f4             ; extended address of two bytes
                    fcc       /lde  /         ; load E
                    fcb       $b7             ; opcode $11B7
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ste  /         ; store E
                    fcb       $bb             ; opcode $11BB
                    fcb       $f4             ; extended address of two bytes
                    fcc       /adde /         ; add to E
                    fcb       $bc             ; opcode $11BC
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmps /         ; compare S
                    fcb       $bd             ; opcode $11BD
                    fcb       $f4             ; extended address of two bytes
                    fcc       /divd /         ; divide D
                    fcb       $be             ; opcode $11BE
                    fcb       $f4             ; extended address of two bytes
                    fcc       /divq /         ; divide Q
                    fcb       $bf             ; opcode $11BF
                    fcb       $f4             ; extended address of two bytes
                    fcc       /muld /         ; multiply D
                    fcb       $c0             ; opcode $11C0
                    fcb       $fb             ; immediate value of one byte
                    fcc       /subf /         ; subtract from F
                    fcb       $c1             ; opcode $11C1
                    fcb       $fb             ; immediate value of one byte
                    fcc       /cmpf /         ; compare F
                    fcb       $c6             ; opcode $11C6
                    fcb       $fb             ; immediate value of one byte
                    fcc       /ldf  /         ; load F
                    fcb       $cb             ; opcode $11CB
                    fcb       $fb             ; immediate value of one byte
                    fcc       /addf /         ; add to F
                    fcb       $d0             ; opcode $11D0
                    fcb       $ff             ; direct page address of one byte
                    fcc       /subf /         ; subtract from F
                    fcb       $d1             ; opcode $11D1
                    fcb       $ff             ; direct page address of one byte
                    fcc       /cmpf /         ; compare F
                    fcb       $d6             ; opcode $11D6
                    fcb       $ff             ; direct page address of one byte
                    fcc       /ldf  /         ; load F
                    fcb       $d7             ; opcode $11D7
                    fcb       $ff             ; direct page address of one byte
                    fcc       /stf  /         ; store F
                    fcb       $db             ; opcode $11DB
                    fcb       $ff             ; direct page address of one byte
                    fcc       /addf /         ; add to F
                    fcb       $e0             ; opcode $11E0
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /subf /         ; subtract from F
                    fcb       $e1             ; opcode $11E1
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /cmpf /         ; compare F
                    fcb       $e6             ; opcode $11E6
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /ldf  /         ; load F
                    fcb       $e7             ; opcode $11E7
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /stf  /         ; store F
                    fcb       $eb             ; opcode $11EB
                    fcb       $f8             ; indexed with one or more post bytes
                    fcc       /addf /         ; add to F
                    fcb       $f0             ; opcode $11F0
                    fcb       $f4             ; extended address of two bytes
                    fcc       /subf /         ; subtract from F
                    fcb       $f1             ; opcode $11F1
                    fcb       $f4             ; extended address of two bytes
                    fcc       /cmpf /         ; compare F
                    fcb       $f6             ; opcode $11F6
                    fcb       $f4             ; extended address of two bytes
                    fcc       /ldf  /         ; load F
                    fcb       $f7             ; opcode $11F7
                    fcb       $f4             ; extended address of two bytes
                    fcc       /stf  /         ; store F
                    fcb       $fb             ; opcode $11FB
                    fcb       $f4             ; extended address of two bytes
                    fcc       /addf /         ; add to F
                    fcb       $00             ; end the table and match any other opcode
                    fcb       $fe             ; one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    pag                       ; start a new page in the listing

* the instructions of one byte. The position in the table is the
* opcode, so each entry of six bytes has only a mode byte and a name
* of five characters. Entries $10 and $11 are never used as the code
* looks in the other tables for them
optable             fcb       $00             ; a spare byte as the code steps past one before each entry
tab0x               equ       *               ; opcodes $00 to $0F start here
                    fcb       $ff             ; opcode $00 with a direct page address
                    fcc       /neg  /         ; negate memory
                    fcb       $f1             ; opcode $01 with an immediate value and a memory address
                    fcc       /oim  /         ; or a value into memory
                    fcb       $f1             ; opcode $02 with an immediate value and a memory address
                    fcc       /aim  /         ; and a value into memory
                    fcb       $ff             ; opcode $03 with a direct page address
                    fcc       /com  /         ; complement memory
                    fcb       $ff             ; opcode $04 with a direct page address
                    fcc       /lsr  /         ; shift memory right
                    fcb       $f1             ; opcode $05 with an immediate value and a memory address
                    fcc       /eim  /         ; exclusive or a value into memory
                    fcb       $ff             ; opcode $06 with a direct page address
                    fcc       /ror  /         ; rotate memory right through carry
                    fcb       $ff             ; opcode $07 with a direct page address
                    fcc       /asr  /         ; shift memory right and keep its sign
                    fcb       $ff             ; opcode $08 with a direct page address
                    fcc       /lsl  /         ; shift memory left
                    fcb       $ff             ; opcode $09 with a direct page address
                    fcc       /rol  /         ; rotate memory left through carry
                    fcb       $ff             ; opcode $0A with a direct page address
                    fcc       /dec  /         ; decrement memory
                    fcb       $f1             ; opcode $0B with an immediate value and a memory address
                    fcc       /tim  /         ; test bits of memory
                    fcb       $ff             ; opcode $0C with a direct page address
                    fcc       /inc  /         ; increment memory
                    fcb       $ff             ; opcode $0D with a direct page address
                    fcc       /tst  /         ; test memory
                    fcb       $ff             ; opcode $0E with a direct page address
                    fcc       /jmp  /         ; jump
                    fcb       $ff             ; opcode $0F with a direct page address
                    fcc       /clr  /         ; clear memory
tab1x               equ       *               ; opcodes $10 to $1F start here
                    fcb       $fe             ; opcode $10 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fe             ; opcode $11 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $12 with no operand
                    fcc       /nop  /         ; no operation
                    fcb       $fd             ; opcode $13 with no operand
                    fcc       /sync /         ; wait for an interrupt line
                    fcb       $fd             ; opcode $14 with no operand
                    fcc       /sexw /         ; sign extend W into Q
                    fcb       $fe             ; opcode $15 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fc             ; opcode $16 with a relative address of two bytes
                    fcc       /lbra /         ; long branch always
                    fcb       $fc             ; opcode $17 with a relative address of two bytes
                    fcc       /lbsr /         ; long branch to subroutine
                    fcb       $fe             ; opcode $18 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $19 with no operand
                    fcc       /daa  /         ; decimal adjust A
                    fcb       $fb             ; opcode $1A with an immediate value of one byte
                    fcc       /orcc /         ; or into the condition codes
                    fcb       $fe             ; opcode $1B is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fb             ; opcode $1C with an immediate value of one byte
                    fcc       /andcc/         ; and into the condition codes
                    fcb       $fd             ; opcode $1D with no operand
                    fcc       /sex  /         ; sign extend B into D
                    fcb       $fa             ; opcode $1E with a pair of registers
                    fcc       /exg  /         ; exchange two registers
                    fcb       $fa             ; opcode $1F with a pair of registers
                    fcc       /tfr  /         ; copy one register to another
tab2x               equ       *               ; opcodes $20 to $2F start here
                    fcb       $f9             ; opcode $20 with a relative address of one byte
                    fcc       /bra  /         ; branch always
                    fcb       $f9             ; opcode $21 with a relative address of one byte
                    fcc       /brn  /         ; branch never
                    fcb       $f9             ; opcode $22 with a relative address of one byte
                    fcc       /bhi  /         ; branch if higher
                    fcb       $f9             ; opcode $23 with a relative address of one byte
                    fcc       /bls  /         ; branch if lower or the same
                    fcb       $f9             ; opcode $24 with a relative address of one byte
                    fcc       /bcc  /         ; branch if carry is clear
                    fcb       $f9             ; opcode $25 with a relative address of one byte
                    fcc       /bcs  /         ; branch if carry is set
                    fcb       $f9             ; opcode $26 with a relative address of one byte
                    fcc       /bne  /         ; branch if not equal
                    fcb       $f9             ; opcode $27 with a relative address of one byte
                    fcc       /beq  /         ; branch if equal
                    fcb       $f9             ; opcode $28 with a relative address of one byte
                    fcc       /bvc  /         ; branch if overflow is clear
                    fcb       $f9             ; opcode $29 with a relative address of one byte
                    fcc       /bvs  /         ; branch if overflow is set
                    fcb       $f9             ; opcode $2A with a relative address of one byte
                    fcc       /bpl  /         ; branch if plus
                    fcb       $f9             ; opcode $2B with a relative address of one byte
                    fcc       /bmi  /         ; branch if minus
                    fcb       $f9             ; opcode $2C with a relative address of one byte
                    fcc       /bge  /         ; branch if greater or equal
                    fcb       $f9             ; opcode $2D with a relative address of one byte
                    fcc       /blt  /         ; branch if less
                    fcb       $f9             ; opcode $2E with a relative address of one byte
                    fcc       /bgt  /         ; branch if greater
                    fcb       $f9             ; opcode $2F with a relative address of one byte
                    fcc       /ble  /         ; branch if less or equal
tab3x               equ       *               ; opcodes $30 to $3F start here
                    fcb       $f8             ; opcode $30 with an indexed address
                    fcc       /leax /         ; load an effective address into X
                    fcb       $f8             ; opcode $31 with an indexed address
                    fcc       /leay /         ; load an effective address into Y
                    fcb       $f8             ; opcode $32 with an indexed address
                    fcc       /leas /         ; load an effective address into S
                    fcb       $f8             ; opcode $33 with an indexed address
                    fcc       /leau /         ; load an effective address into U
                    fcb       $f7             ; opcode $34 with a list of registers
                    fcc       /pshs /         ; push registers on the system stack
                    fcb       $f7             ; opcode $35 with a list of registers
                    fcc       /puls /         ; pull registers from the system stack
                    fcb       $f7             ; opcode $36 with a list of registers
                    fcc       /pshu /         ; push registers on the user stack
                    fcb       $f7             ; opcode $37 with a list of registers
                    fcc       /pulu /         ; pull registers from the user stack
                    fcb       $fe             ; opcode $38 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $39 with no operand
                    fcc       /rts  /         ; return from subroutine
                    fcb       $fd             ; opcode $3A with no operand
                    fcc       /abx  /         ; add B to X
                    fcb       $fd             ; opcode $3B with no operand
                    fcc       /rti  /         ; return from interrupt
                    fcb       $fb             ; opcode $3C with an immediate value of one byte
                    fcc       /cwai /         ; clear flags and wait for an interrupt
                    fcb       $fd             ; opcode $3D with no operand
                    fcc       /mul  /         ; multiply A by B
                    fcb       $fe             ; opcode $3E is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $f5             ; opcode $3F and a system call number
                    fcc       /swi  /         ; software interrupt
tab4x               equ       *               ; opcodes $40 to $4F start here
                    fcb       $fd             ; opcode $40 with no operand
                    fcc       /nega /         ; negate A
                    fcb       $fe             ; opcode $41 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fe             ; opcode $42 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $43 with no operand
                    fcc       /coma /         ; complement A
                    fcb       $fd             ; opcode $44 with no operand
                    fcc       /lsra /         ; shift A right
                    fcb       $fe             ; opcode $45 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $46 with no operand
                    fcc       /rora /         ; rotate A right through carry
                    fcb       $fd             ; opcode $47 with no operand
                    fcc       /asra /         ; shift A right and keep its sign
                    fcb       $fd             ; opcode $48 with no operand
                    fcc       /lsla /         ; shift A left
                    fcb       $fd             ; opcode $49 with no operand
                    fcc       /rola /         ; rotate A left through carry
                    fcb       $fd             ; opcode $4A with no operand
                    fcc       /deca /         ; decrement A
                    fcb       $fe             ; opcode $4B is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $4C with no operand
                    fcc       /inca /         ; increment A
                    fcb       $fd             ; opcode $4D with no operand
                    fcc       /tsta /         ; test A
                    fcb       $fe             ; opcode $4E is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $4F with no operand
                    fcc       /clra /         ; clear A
tab5x               equ       *               ; opcodes $50 to $5F start here
                    fcb       $fd             ; opcode $50 with no operand
                    fcc       /negb /         ; negate B
                    fcb       $fe             ; opcode $51 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fe             ; opcode $52 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $53 with no operand
                    fcc       /comb /         ; complement B
                    fcb       $fd             ; opcode $54 with no operand
                    fcc       /lsrb /         ; shift B right
                    fcb       $fe             ; opcode $55 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $56 with no operand
                    fcc       /rorb /         ; rotate B right through carry
                    fcb       $fd             ; opcode $57 with no operand
                    fcc       /asrb /         ; shift B right and keep its sign
                    fcb       $fd             ; opcode $58 with no operand
                    fcc       /lslb /         ; shift B left
                    fcb       $fd             ; opcode $59 with no operand
                    fcc       /rolb /         ; rotate B left through carry
                    fcb       $fd             ; opcode $5A with no operand
                    fcc       /decb /         ; decrement B
                    fcb       $fe             ; opcode $5B is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $5C with no operand
                    fcc       /incb /         ; increment B
                    fcb       $fd             ; opcode $5D with no operand
                    fcc       /tstb /         ; test B
                    fcb       $fe             ; opcode $5E is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fd             ; opcode $5F with no operand
                    fcc       /clrb /         ; clear B
tab6x               equ       *               ; opcodes $60 to $6F start here
                    fcb       $f8             ; opcode $60 with an indexed address
                    fcc       /neg  /         ; negate memory
                    fcb       $f1             ; opcode $61 with an immediate value and a memory address
                    fcc       /oim  /         ; or a value into memory
                    fcb       $f1             ; opcode $62 with an immediate value and a memory address
                    fcc       /aim  /         ; and a value into memory
                    fcb       $f8             ; opcode $63 with an indexed address
                    fcc       /com  /         ; complement memory
                    fcb       $f8             ; opcode $64 with an indexed address
                    fcc       /lsr  /         ; shift memory right
                    fcb       $f1             ; opcode $65 with an immediate value and a memory address
                    fcc       /eim  /         ; exclusive or a value into memory
                    fcb       $f8             ; opcode $66 with an indexed address
                    fcc       /ror  /         ; rotate memory right through carry
                    fcb       $f8             ; opcode $67 with an indexed address
                    fcc       /asr  /         ; shift memory right and keep its sign
                    fcb       $f8             ; opcode $68 with an indexed address
                    fcc       /lsl  /         ; shift memory left
                    fcb       $f8             ; opcode $69 with an indexed address
                    fcc       /rol  /         ; rotate memory left through carry
                    fcb       $f8             ; opcode $6A with an indexed address
                    fcc       /dec  /         ; decrement memory
                    fcb       $f1             ; opcode $6B with an immediate value and a memory address
                    fcc       /tim  /         ; test bits of memory
                    fcb       $f8             ; opcode $6C with an indexed address
                    fcc       /inc  /         ; increment memory
                    fcb       $f8             ; opcode $6D with an indexed address
                    fcc       /tst  /         ; test memory
                    fcb       $f8             ; opcode $6E with an indexed address
                    fcc       /jmp  /         ; jump
                    fcb       $f8             ; opcode $6F with an indexed address
                    fcc       /clr  /         ; clear memory
tab7x               equ       *               ; opcodes $70 to $7F start here
                    fcb       $f4             ; opcode $70 with an extended address
                    fcc       /neg  /         ; negate memory
                    fcb       $f1             ; opcode $71 with an immediate value and a memory address
                    fcc       /oim  /         ; or a value into memory
                    fcb       $f1             ; opcode $72 with an immediate value and a memory address
                    fcc       /aim  /         ; and a value into memory
                    fcb       $f4             ; opcode $73 with an extended address
                    fcc       /com  /         ; complement memory
                    fcb       $f4             ; opcode $74 with an extended address
                    fcc       /lsr  /         ; shift memory right
                    fcb       $f1             ; opcode $75 with an immediate value and a memory address
                    fcc       /eim  /         ; exclusive or a value into memory
                    fcb       $f4             ; opcode $76 with an extended address
                    fcc       /ror  /         ; rotate memory right through carry
                    fcb       $f4             ; opcode $77 with an extended address
                    fcc       /asr  /         ; shift memory right and keep its sign
                    fcb       $f4             ; opcode $78 with an extended address
                    fcc       /lsl  /         ; shift memory left
                    fcb       $f4             ; opcode $79 with an extended address
                    fcc       /rol  /         ; rotate memory left through carry
                    fcb       $f4             ; opcode $7A with an extended address
                    fcc       /dec  /         ; decrement memory
                    fcb       $f1             ; opcode $7B with an immediate value and a memory address
                    fcc       /tim  /         ; test bits of memory
                    fcb       $f4             ; opcode $7C with an extended address
                    fcc       /inc  /         ; increment memory
                    fcb       $f4             ; opcode $7D with an extended address
                    fcc       /tst  /         ; test memory
                    fcb       $f4             ; opcode $7E with an extended address
                    fcc       /jmp  /         ; jump
                    fcb       $f4             ; opcode $7F with an extended address
                    fcc       /clr  /         ; clear memory
tab8x               equ       *               ; opcodes $80 to $8F start here
                    fcb       $fb             ; opcode $80 with an immediate value of one byte
                    fcc       /suba /         ; subtract from A
                    fcb       $fb             ; opcode $81 with an immediate value of one byte
                    fcc       /cmpa /         ; compare A
                    fcb       $fb             ; opcode $82 with an immediate value of one byte
                    fcc       /sbca /         ; subtract with borrow from A
                    fcb       $f3             ; opcode $83 with an immediate value of two bytes
                    fcc       /subd /         ; subtract from D
                    fcb       $fb             ; opcode $84 with an immediate value of one byte
                    fcc       /anda /         ; and into A
                    fcb       $fb             ; opcode $85 with an immediate value of one byte
                    fcc       /bita /         ; test bits of A
                    fcb       $fb             ; opcode $86 with an immediate value of one byte
                    fcc       /lda  /         ; load A
                    fcb       $fe             ; opcode $87 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fb             ; opcode $88 with an immediate value of one byte
                    fcc       /eora /         ; exclusive or into A
                    fcb       $fb             ; opcode $89 with an immediate value of one byte
                    fcc       /adca /         ; add with carry to A
                    fcb       $fb             ; opcode $8A with an immediate value of one byte
                    fcc       /ora  /         ; or into A
                    fcb       $fb             ; opcode $8B with an immediate value of one byte
                    fcc       /adda /         ; add to A
                    fcb       $f3             ; opcode $8C with an immediate value of two bytes
                    fcc       /cmpx /         ; compare X
                    fcb       $f9             ; opcode $8D with a relative address of one byte
                    fcc       /bsr  /         ; branch to subroutine
                    fcb       $f3             ; opcode $8E with an immediate value of two bytes
                    fcc       /ldx  /         ; load X
                    fcb       $fe             ; opcode $8F is one unknown byte
                    fcc       /fcb  /         ; not an instruction
tab9x               equ       *               ; opcodes $90 to $9F start here
                    fcb       $ff             ; opcode $90 with a direct page address
                    fcc       /suba /         ; subtract from A
                    fcb       $ff             ; opcode $91 with a direct page address
                    fcc       /cmpa /         ; compare A
                    fcb       $ff             ; opcode $92 with a direct page address
                    fcc       /sbca /         ; subtract with borrow from A
                    fcb       $ff             ; opcode $93 with a direct page address
                    fcc       /subd /         ; subtract from D
                    fcb       $ff             ; opcode $94 with a direct page address
                    fcc       /anda /         ; and into A
                    fcb       $ff             ; opcode $95 with a direct page address
                    fcc       /bita /         ; test bits of A
                    fcb       $ff             ; opcode $96 with a direct page address
                    fcc       /lda  /         ; load A
                    fcb       $ff             ; opcode $97 with a direct page address
                    fcc       /sta  /         ; store A
                    fcb       $ff             ; opcode $98 with a direct page address
                    fcc       /eora /         ; exclusive or into A
                    fcb       $ff             ; opcode $99 with a direct page address
                    fcc       /adca /         ; add with carry to A
                    fcb       $ff             ; opcode $9A with a direct page address
                    fcc       /ora  /         ; or into A
                    fcb       $ff             ; opcode $9B with a direct page address
                    fcc       /adda /         ; add to A
                    fcb       $ff             ; opcode $9C with a direct page address
                    fcc       /cmpx /         ; compare X
                    fcb       $ff             ; opcode $9D with a direct page address
                    fcc       /jsr  /         ; jump to subroutine
                    fcb       $ff             ; opcode $9E with a direct page address
                    fcc       /ldx  /         ; load X
                    fcb       $ff             ; opcode $9F with a direct page address
                    fcc       /stx  /         ; store X
tabax               equ       *               ; opcodes $A0 to $AF start here
                    fcb       $f8             ; opcode $A0 with an indexed address
                    fcc       /suba /         ; subtract from A
                    fcb       $f8             ; opcode $A1 with an indexed address
                    fcc       /cmpa /         ; compare A
                    fcb       $f8             ; opcode $A2 with an indexed address
                    fcc       /sbca /         ; subtract with borrow from A
                    fcb       $f8             ; opcode $A3 with an indexed address
                    fcc       /subd /         ; subtract from D
                    fcb       $f8             ; opcode $A4 with an indexed address
                    fcc       /anda /         ; and into A
                    fcb       $f8             ; opcode $A5 with an indexed address
                    fcc       /bita /         ; test bits of A
                    fcb       $f8             ; opcode $A6 with an indexed address
                    fcc       /lda  /         ; load A
                    fcb       $f8             ; opcode $A7 with an indexed address
                    fcc       /sta  /         ; store A
                    fcb       $f8             ; opcode $A8 with an indexed address
                    fcc       /eora /         ; exclusive or into A
                    fcb       $f8             ; opcode $A9 with an indexed address
                    fcc       /adca /         ; add with carry to A
                    fcb       $f8             ; opcode $AA with an indexed address
                    fcc       /ora  /         ; or into A
                    fcb       $f8             ; opcode $AB with an indexed address
                    fcc       /adda /         ; add to A
                    fcb       $f8             ; opcode $AC with an indexed address
                    fcc       /cmpx /         ; compare X
                    fcb       $f8             ; opcode $AD with an indexed address
                    fcc       /jsr  /         ; jump to subroutine
                    fcb       $f8             ; opcode $AE with an indexed address
                    fcc       /ldx  /         ; load X
                    fcb       $f8             ; opcode $AF with an indexed address
                    fcc       /stx  /         ; store X
tabbx               equ       *               ; opcodes $B0 to $BF start here
                    fcb       $f4             ; opcode $B0 with an extended address
                    fcc       /suba /         ; subtract from A
                    fcb       $f4             ; opcode $B1 with an extended address
                    fcc       /cmpa /         ; compare A
                    fcb       $f4             ; opcode $B2 with an extended address
                    fcc       /sbca /         ; subtract with borrow from A
                    fcb       $f4             ; opcode $B3 with an extended address
                    fcc       /subd /         ; subtract from D
                    fcb       $f4             ; opcode $B4 with an extended address
                    fcc       /anda /         ; and into A
                    fcb       $f4             ; opcode $B5 with an extended address
                    fcc       /bita /         ; test bits of A
                    fcb       $f4             ; opcode $B6 with an extended address
                    fcc       /lda  /         ; load A
                    fcb       $f4             ; opcode $B7 with an extended address
                    fcc       /sta  /         ; store A
                    fcb       $f4             ; opcode $B8 with an extended address
                    fcc       /eora /         ; exclusive or into A
                    fcb       $f4             ; opcode $B9 with an extended address
                    fcc       /adca /         ; add with carry to A
                    fcb       $f4             ; opcode $BA with an extended address
                    fcc       /ora  /         ; or into A
                    fcb       $f4             ; opcode $BB with an extended address
                    fcc       /adda /         ; add to A
                    fcb       $f4             ; opcode $BC with an extended address
                    fcc       /cmpx /         ; compare X
                    fcb       $f4             ; opcode $BD with an extended address
                    fcc       /jsr  /         ; jump to subroutine
                    fcb       $f4             ; opcode $BE with an extended address
                    fcc       /ldx  /         ; load X
                    fcb       $f4             ; opcode $BF with an extended address
                    fcc       /stx  /         ; store X
tabcx               equ       *               ; opcodes $C0 to $CF start here
                    fcb       $fb             ; opcode $C0 with an immediate value of one byte
                    fcc       /subb /         ; subtract from B
                    fcb       $fb             ; opcode $C1 with an immediate value of one byte
                    fcc       /cmpb /         ; compare B
                    fcb       $fb             ; opcode $C2 with an immediate value of one byte
                    fcc       /sbcb /         ; subtract with borrow from B
                    fcb       $f3             ; opcode $C3 with an immediate value of two bytes
                    fcc       /addd /         ; add to D
                    fcb       $fb             ; opcode $C4 with an immediate value of one byte
                    fcc       /andb /         ; and into B
                    fcb       $fb             ; opcode $C5 with an immediate value of one byte
                    fcc       /bitb /         ; test bits of B
                    fcb       $fb             ; opcode $C6 with an immediate value of one byte
                    fcc       /ldb  /         ; load B
                    fcb       $fe             ; opcode $C7 is one unknown byte
                    fcc       /fcb  /         ; not an instruction
                    fcb       $fb             ; opcode $C8 with an immediate value of one byte
                    fcc       /eorb /         ; exclusive or into B
                    fcb       $fb             ; opcode $C9 with an immediate value of one byte
                    fcc       /adcb /         ; add with carry to B
                    fcb       $fb             ; opcode $CA with an immediate value of one byte
                    fcc       /orb  /         ; or into B
                    fcb       $fb             ; opcode $CB with an immediate value of one byte
                    fcc       /addb /         ; add to B
                    fcb       $f3             ; opcode $CC with an immediate value of two bytes
                    fcc       /ldd  /         ; load D
                    fcb       $f2             ; opcode $CD with an immediate value of four bytes
                    fcc       /ldq  /         ; load Q
                    fcb       $f3             ; opcode $CE with an immediate value of two bytes
                    fcc       /ldu  /         ; load U
                    fcb       $fe             ; opcode $CF is one unknown byte
                    fcc       /fcb  /         ; not an instruction
tabdx               equ       *               ; opcodes $D0 to $DF start here
                    fcb       $ff             ; opcode $D0 with a direct page address
                    fcc       /subb /         ; subtract from B
                    fcb       $ff             ; opcode $D1 with a direct page address
                    fcc       /cmpb /         ; compare B
                    fcb       $ff             ; opcode $D2 with a direct page address
                    fcc       /sbcb /         ; subtract with borrow from B
                    fcb       $ff             ; opcode $D3 with a direct page address
                    fcc       /addd /         ; add to D
                    fcb       $ff             ; opcode $D4 with a direct page address
                    fcc       /andb /         ; and into B
                    fcb       $ff             ; opcode $D5 with a direct page address
                    fcc       /bitb /         ; test bits of B
                    fcb       $ff             ; opcode $D6 with a direct page address
                    fcc       /ldb  /         ; load B
                    fcb       $ff             ; opcode $D7 with a direct page address
                    fcc       /stb  /         ; store B
                    fcb       $ff             ; opcode $D8 with a direct page address
                    fcc       /eorb /         ; exclusive or into B
                    fcb       $ff             ; opcode $D9 with a direct page address
                    fcc       /adcb /         ; add with carry to B
                    fcb       $ff             ; opcode $DA with a direct page address
                    fcc       /orb  /         ; or into B
                    fcb       $ff             ; opcode $DB with a direct page address
                    fcc       /addb /         ; add to B
                    fcb       $ff             ; opcode $DC with a direct page address
                    fcc       /ldd  /         ; load D
                    fcb       $ff             ; opcode $DD with a direct page address
                    fcc       /std  /         ; store D
                    fcb       $ff             ; opcode $DE with a direct page address
                    fcc       /ldu  /         ; load U
                    fcb       $ff             ; opcode $DF with a direct page address
                    fcc       /stu  /         ; store U
tabex               equ       *               ; opcodes $E0 to $EF start here
                    fcb       $f8             ; opcode $E0 with an indexed address
                    fcc       /subb /         ; subtract from B
                    fcb       $f8             ; opcode $E1 with an indexed address
                    fcc       /cmpb /         ; compare B
                    fcb       $f8             ; opcode $E2 with an indexed address
                    fcc       /sbcb /         ; subtract with borrow from B
                    fcb       $f8             ; opcode $E3 with an indexed address
                    fcc       /addd /         ; add to D
                    fcb       $f8             ; opcode $E4 with an indexed address
                    fcc       /andb /         ; and into B
                    fcb       $f8             ; opcode $E5 with an indexed address
                    fcc       /bitb /         ; test bits of B
                    fcb       $f8             ; opcode $E6 with an indexed address
                    fcc       /ldb  /         ; load B
                    fcb       $f8             ; opcode $E7 with an indexed address
                    fcc       /stb  /         ; store B
                    fcb       $f8             ; opcode $E8 with an indexed address
                    fcc       /eorb /         ; exclusive or into B
                    fcb       $f8             ; opcode $E9 with an indexed address
                    fcc       /adcb /         ; add with carry to B
                    fcb       $f8             ; opcode $EA with an indexed address
                    fcc       /orb  /         ; or into B
                    fcb       $f8             ; opcode $EB with an indexed address
                    fcc       /addb /         ; add to B
                    fcb       $f8             ; opcode $EC with an indexed address
                    fcc       /ldd  /         ; load D
                    fcb       $f8             ; opcode $ED with an indexed address
                    fcc       /std  /         ; store D
                    fcb       $f8             ; opcode $EE with an indexed address
                    fcc       /ldu  /         ; load U
                    fcb       $f8             ; opcode $EF with an indexed address
                    fcc       /stu  /         ; store U
tabfx               equ       *               ; opcodes $F0 to $FF start here
                    fcb       $f4             ; opcode $F0 with an extended address
                    fcc       /subb /         ; subtract from B
                    fcb       $f4             ; opcode $F1 with an extended address
                    fcc       /cmpb /         ; compare B
                    fcb       $f4             ; opcode $F2 with an extended address
                    fcc       /sbcb /         ; subtract with borrow from B
                    fcb       $f4             ; opcode $F3 with an extended address
                    fcc       /addd /         ; add to D
                    fcb       $f4             ; opcode $F4 with an extended address
                    fcc       /andb /         ; and into B
                    fcb       $f4             ; opcode $F5 with an extended address
                    fcc       /bitb /         ; test bits of B
                    fcb       $f4             ; opcode $F6 with an extended address
                    fcc       /ldb  /         ; load B
                    fcb       $f4             ; opcode $F7 with an extended address
                    fcc       /stb  /         ; store B
                    fcb       $f4             ; opcode $F8 with an extended address
                    fcc       /eorb /         ; exclusive or into B
                    fcb       $f4             ; opcode $F9 with an extended address
                    fcc       /adcb /         ; add with carry to B
                    fcb       $f4             ; opcode $FA with an extended address
                    fcc       /orb  /         ; or into B
                    fcb       $f4             ; opcode $FB with an extended address
                    fcc       /addb /         ; add to B
                    fcb       $f4             ; opcode $FC with an extended address
                    fcc       /ldd  /         ; load D
                    fcb       $f4             ; opcode $FD with an extended address
                    fcc       /std  /         ; store D
                    fcb       $f4             ; opcode $FE with an extended address
                    fcc       /ldu  /         ; load U
                    fcb       $f4             ; opcode $FF with an extended address
                    fcc       /stu  /         ; store U
                    pag                       ; start a new page in the listing

* set testing to one to assemble the code that lists the symbol table
testing             equ       0               ; set to one to list the symbol table at the end

* the register names of a register byte, two characters each
regtab              fcc       /d x y u s pcw v a b ccdp0 0 e f / ; sixteen register names in register byte order

* the register names of the push and pull instructions, two characters
* each from bit seven down. The user stack instructions name s where
* the others name u
stackreg            fcc       /pcu y x dpb a cc/ ; names from bit seven down for the system stack
ustckreg            fcc       /pcs y x dpb a cc/ ; names from bit seven down for the user stack

* one separator for each of year, month, day, hour, minute and second
timesplt            fcc       '// :: '        ; characters that follow each part of the date and time

* the module titles for the ttl line, 21 characters each. Types five
* to eleven have no entry, and types twelve to fifteen follow type
* four
title               equ       *               ; first module type title
                    fcc       /program module       / ; type one
                    fcc       /subroutine module    / ; type two
                    fcc       /multi-module         / ; type three
                    fcc       /data module          / ; type four
                    fcc       /os9 system module    / ; type twelve
                    fcc       /os9 file manager     / ; type thirteen
                    fcc       /os9 device driver    / ; type fourteen
                    fcc       /os9 device descriptor/ ; type fifteen
badindx             fcc       /?????????????????????/ ; question marks for an unknown index mode

* the module type names for the tylg line, five characters each, in
* the same order as the titles
devtype             equ       *               ; first module type name
                    fcc       /Prgrm/         ; program
                    fcc       /Sbrtn/         ; subroutine
                    fcc       /Multi/         ; multiple module
                    fcc       / Data/         ; data
                    fcc       /Systm/         ; operating system
                    fcc       /FlMgr/         ; file manager
                    fcc       /Drivr/         ; device driver
                    fcc       /Devic/         ; device descriptor
                    fcc       /?????/         ; unknown type

* the language names for the tylg line, eight characters each,
* starting at language one
language            equ       *               ; first language name
                    fcc       /Objct   /      ; object code
                    fcc       /ICode   /      ; basic intermediate code
                    fcc       /PCode   /      ; pascal intermediate code
                    fcc       /CCode   /      ; c intermediate code
                    fcc       /CblCode /      ; cobol intermediate code
                    fcc       /FrtnCode/      ; fortran intermediate code
                    fcc       /???????? /     ; unknown language

* the attribute names for the atrv line. The code copies them without
* the trailing space
reent.              fcc       /ReEnt /        ; reentrant attribute name
modprot.            fcc       /Modprot /      ; module protection attribute name

* the pieces of text that make up the listing and the messages. Each
* is followed by its length
line010             fcc       /         ifp1/ ; begin the first pass conditional
line011             fcb       C$CR            ; end the line
ln010sz             equ       *-line010       ; length with the carriage return
line020             fcc       %         use   /% ; text ahead of the drive name
ln020sz             equ       *-line020       ; length of that text
line025             fcc       %/defs/defsfile% ; path of the definitions after the drive name
                    fcb       C$CR            ; end the line
ln025sz             equ       *-line025       ; length with the carriage return
line030             fcc       /         endc/ ; finish the first pass conditional
                    fcb       C$CR            ; end the line
ln030sz             equ       *-line030       ; length with the carriage return

* eighty blanks, used to clear all or part of a line
line040             fcc       /                    / ; blanks for the line number and address
                    fcc       /                    / ; blanks for the object code and source text
                    fcc       /                    / ; more blanks for the source text
                    fcc       /                    / ; blanks to make eighty in all

line050             fcc       /         mod   / ; module line for an ordinary module
                    fcc       /eom,name,tylg,/ ; name and type operands
                    fcc       /atrv,start,size/ ; attribute and size operands
                    fcb       C$CR            ; end the line
ln050sz             equ       *-line050       ; length with the carriage return
line060             fcc       %fcs   /%       ; name string up to its delimiter
ln060sz             equ       *-line060       ; length of the text
line070             fcc       /u0000    rmb   / ; data area line without its size
ln070sz             equ       *-line070       ; length of the text
line080             fcc       /<u/            ; prefix of a direct page data label
line085             fcc       /<$/            ; prefix of a plain direct page address
line090             fcc       /fcb   $/       ; byte constant ahead of its digits
ln090sz             equ       *-line090       ; length of the text
line100             fcc       /name     equ   */ ; label of the module name
ln100sz             equ       *-line100       ; length of the text
line110             fcc       /         rmb   / ; reserve memory with no label
ln110sz             equ       *-line110       ; length of the text
line120             fcc       /size     equ   ./ ; data size label
                    fcb       C$CR            ; end the line
ln120sz             equ       *-line120       ; length with the carriage return
line130             fcc       /start    equ   */ ; program entry label
                    fcb       C$CR            ; end the line
ln130sz             equ       *-line130       ; length with the carriage return
line140             fcc       /swi2/          ; opcode shown for an unknown system call
ln140sz             equ       *-line140       ; length of the text
line150             fcc       /os9   /        ; opcode of a system call
ln150sz             equ       *-line150       ; length of the text
line160             fcc       /         ttl   / ; title line ahead of the title
ln160sz             equ       *-line160       ; length of the text
line170             fcc       /         emod/ ; module check value line
                    fcb       C$CR            ; end the line
ln170sz             equ       *-line170       ; length with the carriage return
line180             fcc       /eom      equ   */ ; end of module label
                    fcb       C$CR            ; end the line
ln180sz             equ       *-line180       ; length with the carriage return
line181             fcc       /         end/  ; end of the source
                    fcb       C$CR            ; end the line
ln181sz             equ       *-line181       ; length with the carriage return
line190             fcc       /equ   */       ; equate for a label at the end of the module
ln190sz             equ       *-line190       ; length of the text

* the message ends at its carriage return, so the module name that is
* added after it is not printed
line200             fcb       C$LF            ; start on a new line
                    fcc       /error: can't link to module/ ; link and load both failed
                    fcb       C$CR            ; end the line
ln200sz             equ       *-line200       ; length with the carriage return
line210             fcc       /* Disassembled / ; banner ahead of the date and time
ln210sz             equ       *-line210       ; length of the text
line215             fcc       /by Disasm v1./ ; program version for the banner
                    fcb       edition         ; edition digit
                    fcc       / (C) 1988 by RML/ ; copyright notice
ln215sz             equ       *-line215       ; length of the text
line220             fcc       /,pcr/          ; program counter relative operand
ln220sz             equ       *-line220       ; length of the text
line230             fcb       C$LF            ; start on a new line
                    fcc       /* entries in symbol table :$/ ; symbol count shown when testing
ln230sz             equ       *-line230       ; length of the text
line240             fcb       C$LF            ; start on a new line
                    fcb       C$LF            ; leave a blank line
                    fcc       /error: symbol table full/ ; the label and offset tables have met
                    fdb       C$BELL*256+C$CR ; beep and end the line
ln240sz             equ       *-line240       ; length of the message
line250             fcb       C$LF            ; start on a new line
                    fcb       C$LF            ; leave a blank line
                    fcc       /error: illegal option/ ; an option letter is not known
                    fdb       C$BELL*256+C$CR ; beep and end the line
ln250sz             equ       *-line250       ; length of the message
line260             fcb       C$LF            ; start on a new line
                    fcc       %error: no module/path name found% ; the command line is empty
                    fcb       C$LF            ; start a new line
                    fcc       /use Disasm -? for help/ ; say how to get the help text
                    fdb       C$BELL*256+C$CR ; beep and end the line
ln260sz             equ       *-line260       ; length of the message

* the help text shown for the ? option
line270             fcb       C$LF            ; start on a new line
                    fcc       /  Disasm v1./  ; program name and version
                    fcb       edition         ; edition digit
                    fcc       / (for 6809 & 6309 code) options:/ ; heading of the option list
                    fcb       C$LF            ; start a new line
                    fcc       /  Disasm -m modname/ ; form that uses a module in memory
                    fcb       C$LF            ; start a new line
                    fcc       /    will link to module 'modname' -/ ; the module is linked if possible
                    fcc       / if not found,will load module/ ; otherwise it is loaded
                    fcb       C$LF            ; start a new line
                    fcb       C$LF            ; leave a blank line
                    fcc       /  Disasm modname/ ; form that reads a module file
                    fcb       C$LF            ; start a new line
                    fcc       /    will 'read' the module from the/ ; the file is read from the path
                    fcc       / specified path without loading/ ; nothing is loaded
                    fcb       C$LF,C$LF       ; end the line and leave a blank line
                    fcc       /  Disasm -z {hex data}/ ; form that takes hexadecimal digits
                    fcb       C$LF            ; start a new line
                    fcc       /    will disassemble the data input on the comand line/ ; the digits come from the command line
                    fcb       C$LF            ; start a new line
                    fcc       /    as if it were part of a module in memory/ ; they are decoded like module code
                    fcb       C$LF,C$LF       ; end the line and leave a blank line
                    fcc       /  other options:/ ; heading of the remaining options
                    fcb       C$LF            ; start a new line
                    fcc       /    o = display line number,address,object code & source code/ ; full listing option
                    fcb       C$LF            ; start a new line
                    fcc       /    s = indicate disassembly start & end/ ; partial disassembly option
                    fcb       C$LF            ; start a new line
                    fcc       /        syntax   -s$ssss$eeee/ ; form of the start and end addresses
                    fcb       C$LF            ; start a new line
                    fcc       /    x = take modules from execution directory/ ; execution directory option
                    fcb       C$LF            ; start a new line
                    fcc       '    u = do not convert u/dp offsets to symbolic labels' ; option to keep offsets as numbers
                    fcb       C$LF,C$LF       ; end the line and leave a blank line
                    fcc       /  any combination of options is allowed (lower or upper case)/ ; options may be combined in either case
                    fcb       C$LF            ; start a new line
                    fcc       /    but they must immediately follow the '-' and there must be/ ; they come straight after the hyphen
                    fcb       C$LF            ; start a new line
                    fcc       /    no spaces separating options./ ; with no spaces between them
                    fcb       C$LF            ; end the last line
ln270sz             equ       *-line270       ; length of the help text

* more pieces of the header lines
line280             fcc       /         nam   / ; module name line ahead of the name
ln280sz             equ       *-line280       ; length of the text
line290             fcc       /tylg     set   / ; type and language line ahead of its value
ln290sz             equ       *-line290       ; length of the text
line300             fcc       /atrv     set   / ; attribute line ahead of its value
ln300sz             equ       *-line300       ; length of the text
line310             fcc       /rev      set   $/ ; revision line ahead of its value
ln310sz             equ       *-line310       ; length of the text
line320             fcc       /+rev/          ; revision added to the attributes
ln320sz             equ       *-line320       ; length of the text
line330             fcc       /         mod   / ; module line for a device descriptor
                    fcc       /eom,name,tylg,/ ; name and type operands
                    fcc       /atrv,mgrnam,drvnam/ ; attribute and manager and driver operands
                    fcb       C$CR            ; end the line
ln330sz             equ       *-line330       ; length with the carriage return

* text for the fixed part of a device descriptor
line340             fcc       /mode byte/     ; device mode byte
ln340sz             equ       *-line340       ; length of the text
line350             fcc       /extended controller address/ ; extended part of the controller address
ln350sz             equ       *-line350       ; length of the text
line360             fcc       / physical controller address/ ; address of the controller
ln360sz             equ       *-line360       ; length of the text
line370             fcc       /fdb   $/       ; word constant ahead of its digits
ln370sz             equ       *-line370       ; length of the text
line380             fcc       /fcb   initsize-*-1  initilization table size/ ; size byte of the initialization table
ln380sz             equ       *-line380       ; length of the text
line390             fcc       /device type:0=scf,1=rbf,2=pipe,3=scf/ ; device type byte and its values
ln390sz             equ       *-line390       ; length of the text
line400             fcc       /initsize equ   */ ; label at the end of the initialization table
ln400sz             equ       *-line400       ; length of the text
line410             fcc       /mgrnam   equ   */ ; label of the file manager name
ln410sz             equ       *-line410       ; length of the text
line420             fcc       /drvnam   equ   */ ; label of the device driver name
ln420sz             equ       *-line420       ; length of the text
line430             fcc       /fdb   name copy of descriptor name address/ ; word that points at the device name copy
ln430sz             equ       *-line430       ; length of the text

* text for the initialization table of a disk descriptor. Each entry
* starts with a digit and ends with a carriage return. 1 is a byte, 2
* is a word and 3 is a pointer to a copy of the device name and has no
* text. The last entry is used again for every byte that remains
rbfprint            fcc       /1drive number/ ; drive number
                    fcb       cr              ; end the entry
                    fcc       /1step rate/    ; step rate code
                    fcb       cr              ; end the entry
                    fcc       /1drive device type/ ; drive type flags
                    fcb       cr              ; end the entry
                    fcc       /1media density:0=single,1=double/ ; density flags
                    fcb       cr              ; end the entry
                    fcc       /2number of cylinders (tracks)/ ; number of cylinders is a word
                    fcb       cr              ; end the entry
                    fcc       /1number of sides/ ; number of sides
                    fcb       cr              ; end the entry
                    fcc       /1verify disk writes:0=on/ ; verify flag which is on when zero
                    fcb       cr              ; end the entry
                    fcc       /2# of sectors per track/ ; sectors per track is a word
                    fcb       cr              ; end the entry
                    fcc       /2# of sectors per track (track 0)/ ; sectors on track zero is a word
                    fcb       cr              ; end the entry
                    fcc       /1sector interleave factor/ ; sector interleave
                    fcb       cr              ; end the entry
                    fcc       /1minimum size of sector allocation/ ; smallest allocation in sectors
                    fcb       cr              ; end the entry
                    fcc       /1?/            ; any further byte is unknown
                    fcb       cr              ; end the entry

* text for the initialization table of a character device descriptor,
* in the same form. It is also used for every device type other than a
* disk
scfprint            equ       *               ; first text for character devices and others
                    fcc       /1case:0=up&lower,1=upper only/ ; case flag
                    fcb       cr              ; end the entry
                    fcc       /1backspace:0=bsp,1=bsp then sp & bsp/ ; backspace behaviour
                    fcb       cr              ; end the entry
                    fcc       /1delete:0=bsp over line,1=return/ ; delete line behaviour
                    fcb       cr              ; end the entry
                    fcc       /1echo:0=no echo/ ; echo flag
                    fcb       cr              ; end the entry
                    fcc       /1auto line feed:0=off/ ; automatic line feed flag
                    fcb       cr              ; end the entry
                    fcc       /1end of line null count/ ; nulls sent after each line
                    fcb       cr              ; end the entry
                    fcc       /1pause:0=no end of page pause/ ; end of page pause flag
                    fcb       cr              ; end the entry
                    fcc       /1lines per page/ ; lines on a page
                    fcb       cr              ; end the entry
                    fcc       /1backspace character/ ; backspace key
                    fcb       cr              ; end the entry
                    fcc       /1delete line character/ ; delete line key
                    fcb       cr              ; end the entry
                    fcc       /1end of record character/ ; end of record character
                    fcb       cr              ; end the entry
                    fcc       /1end of file character/ ; end of file key
                    fcb       cr              ; end the entry
                    fcc       /1reprint line character/ ; reprint line key
                    fcb       cr              ; end the entry
                    fcc       /1duplicate last line character/ ; duplicate last line key
                    fcb       cr              ; end the entry
                    fcc       /1pause character/ ; pause key
                    fcb       cr              ; end the entry
                    fcc       /1interrupt character/ ; interrupt key
                    fcb       cr              ; end the entry
                    fcc       /1quit character/ ; quit key
                    fcb       cr              ; end the entry
                    fcc       /1backspace echo character/ ; character sent to echo a backspace
                    fcb       cr              ; end the entry
                    fcc       /1line overflow character (bell)/ ; character sent when the line is too long
                    fcb       cr              ; end the entry
                    fcc       /1init value for dev ctl reg/ ; device control register setting
                    fcb       cr              ; end the entry
                    fcc       /1baud rate/    ; baud rate code
                    fcb       cr              ; end the entry
                    fcc       /3/             ; word that points at the device name copy
                    fcc       /1acia xon char/ ; character that resumes output
                    fcb       cr              ; end the entry
                    fcc       /1acia xoff char/ ; character that stops output
                    fcb       cr              ; end the entry
                    fcc       /1(szx) number of columns for display/ ; columns on the display
                    fcb       cr              ; end the entry
                    fcc       /1(szy) number of rows for display/ ; rows on the display
                    fcb       cr              ; end the entry
                    fcc       /1window number/ ; window number
                    fcb       cr              ; end the entry
                    fcc       /1data in rest of descriptor valid/ ; flag that the window defaults are valid
                    fcb       cr              ; end the entry
                    fcc       /1(sty) window type/ ; window type
                    fcb       cr              ; end the entry
                    fcc       /1(cpx) x cursor position/ ; starting column of the cursor
                    fcb       cr              ; end the entry
                    fcc       /1(cpy) y cursor position/ ; starting row of the cursor
                    fcb       cr              ; end the entry
                    fcc       /1(prn1) foreground color/ ; foreground color
                    fcb       cr              ; end the entry
                    fcc       /1(prn2) background color/ ; background color
                    fcb       cr              ; end the entry
                    fcc       /1(prn3) border color/ ; border color
                    fcb       cr              ; end the entry
scfpend             fcc       /1?/            ; any further byte is unknown
                    fcb       cr              ; end the entry

* program entry. X points at the command line, D holds its length and
* U points at the data area. Set up the tables, clear the options and
* fall into the first pass
start               equ       *               ; program entry with the parameters at X
                    sts       <stackhld       ; save the stack for unwinding at the end
                    stx       <xreghold       ; save the start of the command line
                    stu       <ureghold       ; save the data area pointer
                    cmpd      #2              ; is there anything besides the carriage return
                    bhs       pathok          ; branch if so
                    leax      line260,pcr     ; otherwise say that a name is needed
                    ldy       #ln260sz        ; length of the message
                    lbra      prterror        ; print it and exit

pathok              equ       *               ; the command line holds something

* the label table starts out empty. The data offset table starts with
* offset zero and an end mark, 500 bytes below the stack pointer so
* that the stack has room
                    leax      labeltab,u      ; point at the label table
                    stx       <labladr        ; it starts out empty
                    clra                      ; form a zero word
                    clrb                      ; without a second clear
                    std       ,x++            ; clear the first table entry
                    leax      -500,s          ; leave 500 bytes below the stack pointer
                    stx       <utabend        ; the data offset table ends there
                    ldd       #$ffff          ; highest possible offset
                    std       ,x              ; mark the end of the table with it
                    ldd       #0              ; offset zero is always listed
                    std       ,--x            ; put it in front of the end mark
                    stx       <highadr        ; the offset table starts there
                    std       <pass           ; clear the pass number and disk flag
                    std       <m.opt          ; clear the m and o options
                    std       <s.opt          ; clear the s and x options
                    std       <z.opt          ; clear the z and u options
                    std       <op.cnt         ; clear the option count and descriptor flag
                    lbsr      clrline         ; blank the output line

* start a pass. The first pass collects labels and data offsets and
* writes nothing. The second pass comes back here to write the
* listing. A start and end given with the s option take effect in the
* second pass, and the end cannot be past the end of the module
restart             equ       *               ; each pass begins here
                    clr       <readcnt        ; no bytes have been fetched
                    clr       <readclr        ; let each line reset the fetched bytes
                    leax      readbuff,u      ; point at the fetched byte buffer
                    stx       <readpos        ; begin filling it from the start
                    ldd       #0              ; form a zero line number
                    std       <numline        ; restart the line numbers
                    tst       <pass           ; is this the first pass
                    beq       rest2           ; branch if so
                    tst       <s.opt          ; was a start and end given
                    beq       rest2           ; branch if not
                    ldx       <s_start        ; get the start address given
                    stx       <startadr       ; begin decoding there
                    ldx       <s_end          ; get the end address given
                    cmpx      <modend         ; is it past the end of the module
                    bhi       sopt1           ; keep the module end if so
                    bra       rest3           ; otherwise stop at the end given

rest2               ldx       #$ffff          ; no limit until the module size is known
rest3               stx       <modend         ; set the limit for reading
sopt1               ldx       <xreghold       ; point at the command line or module name
                    tst       <pass           ; is this the first pass
                    lbeq      getprm          ; read the options if so

* write the listing header in the second pass, from the lines saved in
* the first. The name, title, type, attribute and revision lines are
* left out with the s option
                    lbsr      clrline         ; blank the output line
                    tst       <s.opt          ; was a start and end given
                    bne       sopt2           ; skip the header lines if so
                    leay      line280,pcr     ; point at the module name line
                    ldb       #ln280sz        ; length of its text
                    lbsr      mergline        ; begin the line with it
                    leay      holdname,u      ; point at the name saved in the first pass
                    ldb       #$44            ; copy past its carriage return
                    lbsr      mergline        ; add the name to the line
                    lbsr      writline        ; write the line
                    leay      hldttl,u        ; point at the title line saved in the first pass
                    ldb       #40             ; copy all of it
                    lbsr      mergline        ; move it to the output line
                    lbsr      writline        ; write the title line
                    lbsr      writline        ; write a blank line

* write the banner with the date and time of the run and a four digit
* year
sopt2               leax      holdobj,u       ; the banner begins in the object code column
                    tst       <o.opt          ; is the full listing wanted
                    bne       time010         ; branch if so
                    leax      holdline,u      ; otherwise use the source text column
time010                                       ; the banner position is chosen
                    stx       <lineadr        ; set where the line begins
                    leay      line210,pcr     ; point at the banner text
                    ldb       #ln210sz        ; length of the banner text
                    lbsr      mergline        ; put it on the line
                    leax      runtime,u       ; point at the date and time buffer
                    os9       F$Time          ; get the date and time
                    lbcs      exit            ; exit if that failed
                    lda       #6              ; year month day hour minute and second
                    sta       <temp           ; count the six parts
                    leay      timesplt,pcr    ; point at the separators
                    ldb       ,x+             ; get the years since 1900
                    clra                      ; clear the high byte
                    addd      #1900           ; form a four digit year
                    pshs      x               ; save the date pointer
                    pshs      y               ; save the separator pointer
                    lbsr      mergdec         ; add the year to the line
                    bra       time025         ; go and add its separator

* add one two digit part of the date or time and the separator after
* it
time020                                       ; each two digit part comes here
                    ldb       ,x+             ; get the next part of the date or time
                    clra                      ; clear the high byte
                    pshs      x               ; save the date pointer
                    pshs      y               ; save the separator pointer
                    leay      decstrng,u      ; point at the digit buffer
                    lbsr      getdec          ; convert the part to five digits
                    leay      decstrng+3,u    ; point at the last two
                    ldb       #2              ; only those are wanted
                    lbsr      mergline        ; add them to the line
time025                                       ; the number is on the line
                    puls      y               ; recover the separator pointer
                    lda       ,y+             ; get the separator for this part
                    lbsr      movechar        ; add it to the line
                    puls      x               ; recover the date pointer
                    dec       <temp           ; count the part
                    bne       time020         ; loop until all six are done
                    leay      line215,pcr     ; point at the program version text
                    ldb       #ln215sz        ; length of the text
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write the banner
                    lbsr      writline        ; write a blank line

* write the conditional that includes the definitions file
                    leay      line010,pcr     ; point at the conditional text
                    ldb       #ln010sz        ; length with its carriage return
                    lbsr      mergline        ; put it on the line
                    lbsr      writline        ; write the line
                    leay      line020,pcr     ; point at the use text
                    ldb       #ln020sz        ; length of the text
                    lbsr      mergline        ; put it on the line
                    leay      dfltdrv,pcr     ; point at the default drive name
                    ldb       #2              ; it has two characters
                    lbsr      mergline        ; add the drive to the path
                    leay      line025,pcr     ; point at the rest of the path
                    ldb       #ln025sz        ; length with its carriage return
                    lbsr      mergline        ; finish the path
                    lbsr      writline        ; write the use line
                    leay      line030,pcr     ; point at the end of the conditional
                    ldb       #ln030sz        ; length with its carriage return
                    lbsr      mergline        ; put it on the line
                    lbsr      writline        ; write the line

* write the type, attribute and revision lines, each with its value in
* the address column
                    tst       <s.opt          ; was a start and end given
                    bne       sopt3           ; skip the type and revision lines if so
                    ldb       <tylghold       ; get the type and language byte
                    bsr       movehdr         ; show it in the address column
                    leay      hldtylg,u       ; point at the saved type line
                    ldb       #$50            ; copy past its carriage return
                    lbsr      mergline        ; move it to the output line
                    lbsr      writline        ; write the type line
                    ldb       <atrvhold       ; get the attribute byte
                    bsr       movehdr         ; show it in the address column
                    leay      hldatrv,u       ; point at the saved attribute line
                    ldb       #$50            ; copy past its carriage return
                    lbsr      mergline        ; move it to the output line
                    lbsr      writline        ; write the attribute line
                    ldb       <revshold       ; get the revision number
                    bsr       movehdr         ; show it in the address column
                    leay      hldrev,u        ; point at the saved revision line
                    ldb       #$50            ; copy past its carriage return
                    lbsr      mergline        ; move it to the output line
                    lbsr      writline        ; write the revision line

* open or link to the module again for the second pass
sopt3               ldx       <xreghold       ; point at the module name
                    tst       <diskio         ; was the module read from disk
                    lbne      diskmod         ; open the file again if so
                    lbra      mem020          ; otherwise link to the module again

* show a header byte in the address column. B holds the byte. A, B, X
* and Y are changed
movehdr             equ       *               ; show the byte in B as four digits
                    clra                      ; clear the high byte
                    lbsr      gethex          ; convert it to hexadecimal
                    leax      holdadr,u       ; point at the address column
                    leay      hexstrng,u      ; point at the digits
                    ldb       #4              ; copy all four
                    lbsr      merge           ; put them in the column
                    rts                       ; return to the caller

* read the command line in the first pass. X points at it. Without a
* hyphen it is the path of a module file
getprm              lda       ,x+             ; get the next command line character
                    cmpa      #C$SPAC         ; is it a space
                    beq       getprm          ; skip it if so
                    leax      -1,x            ; step back to the first character
                    stx       <xreghold       ; remember where the name begins
                    cmpa      #'-             ; does an option list follow
                    lbne      diskmod         ; otherwise it is the path of a file
                    leax      1,x             ; step over the hyphen

* read the option letters after the hyphen, in either case. X points
* at the next letter. The first character that is not an option ends
* the list
getopt              equ       *               ; each option letter comes here
                    lda       ,x+             ; get the next option letter
                    sta       <byte           ; keep it as typed for later tests
                    anda      #$df            ; make a letter upper case
                    cmpa      #'M             ; is it the memory option
                    bne       gtopt010        ; branch if not
                    inc       <m.opt          ; use a module in memory
                    inc       <op.cnt         ; count the option
                    bra       getopt          ; look for another letter

gtopt010            cmpa      #'O             ; is it the full listing option
                    bne       gtopt020        ; branch if not
                    inc       <o.opt          ; show addresses and object code
                    inc       <op.cnt         ; count the option
                    bra       getopt          ; look for another letter

gtopt020            equ       *               ; not the full listing option
                    cmpa      #'X             ; is it the execution directory option
                    bne       gtopt030        ; branch if not
                    inc       <x.opt          ; open the file in the execution directory
                    inc       <op.cnt         ; count the option
                    bra       getopt          ; look for another letter

gtopt030            equ       *               ; not the execution directory option
                    cmpa      #'Z             ; is it the hexadecimal input option
                    bne       gtopt040        ; branch if not
                    inc       <z.opt          ; decode digits from the command line
                    inc       <op.cnt         ; count the option
                    bra       getopt          ; look for another letter

gtopt040            equ       *               ; here when the letter was not Z
                    cmpa      #'U             ; is it the U option
                    bne       gtopt050        ; branch if not
                    inc       <u.opt          ; keep u and direct page offsets as plain numbers
                    inc       <op.cnt         ; count the option
                    bra       getopt          ; go and look at the next letter

* the S option takes a start and an end address as -s$ssss$eeee. Each
* needs its dollar sign and all four digits
gtopt050            equ       *               ; here when the letter was not U
                    cmpa      #'S             ; is it the S option for a chosen address range
                    bne       gtopt060        ; branch if not
                    bsr       gtoptS          ; get the start address
                    bcs       badopt          ; branch if it was not given properly
                    std       <s_start        ; keep it as where disassembly starts
                    bsr       gtoptS          ; get the end address
                    bcs       badopt          ; branch if it was not given properly
                    addd      #3              ; allow for the three bytes the end test looks ahead
                    std       <s_end          ; keep it as where disassembly stops
                    inc       <s.opt          ; note that a range was chosen
                    inc       <op.cnt         ; count the option
                    lbra      getopt          ; go and look at the next letter

* get a four digit hexadecimal address from the option text at X.
* Spaces before the dollar sign are skipped. The digits are
* overwritten by the bytes they stand for. Returns the address in D, X
* past the digits and carry clear, or carry set if there is no dollar
* sign
gtoptS              lda       ,x+             ; get the next character of the address
                    cmpa      #C$SPAC         ; is it a space
                    beq       gtoptS          ; skip it if so
                    cmpa      #'$             ; does the address start with a dollar sign
                    bne       gtoptS2         ; branch if not
                    lbsr      u$hexin         ; turn the hexadecimal digits into bytes in place
                    clrb                      ; clear carry to report success
                    ldd       ,x              ; get the address just converted
                    leax      4,x             ; step past its four digits
                    rts                       ; return the address in D

gtoptS2             equ       *               ; here when there was no dollar sign
                    comb                      ; set carry to report the error
                    rts                       ; return the error

* the character is not an option letter. A question mark shows the
* help text. Anything else ends the options
gtopt060            equ       *               ; here when the letter was not S
                    lda       <byte           ; get the character as it was typed
                    cmpa      #'?             ; is it a request for help
                    bne       chkopt          ; branch if not
                    leax      line270,pcr     ; point at the help text
                    ldy       #ln270sz        ; get its length
                    lbra      prterror        ; show it and exit

* with the Z option the rest of the command line is hexadecimal data
* to disassemble. It is converted in place and read as if it were a
* module in memory, in a single pass
chkopt              equ       *               ; here at the first character that is not an option
                    tst       <z.opt          ; was hexadecimal data given on the command line
                    beq       optest          ; branch if not
                    lbsr      u$hexin         ; convert the typed digits to bytes in place
                    leay      3,y             ; allow for the three bytes the end test looks ahead
                    sty       <modend         ; keep it as the end of the data
                    stx       <crntadr        ; read from the converted bytes
                    ldd       #$FFFF          ; one less than the first address
                    std       <address        ; because every read steps the address first
                    lda       #1              ; there is only one pass over typed data
                    sta       <pass           ; so go straight to the printing pass
                    leax      line011,pcr     ; point at a carriage return
                    ldy       #1              ; one character to write
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; put out a blank line
                    lbcs      exit            ; branch if that failed
                    lbra      readbyte        ; start disassembling

* at least one option must have been recognised, or the text after the
* minus sign is an error
optest              tst       <op.cnt         ; were any options recognised
                    bne       memmod          ; branch if so to find the module
badopt              equ       *               ; here when an option is not valid
                    leax      line250,pcr     ; point at the illegal option message
                    ldy       #ln250sz        ; get its length
                    lbra      prterror        ; show it and exit

* open the file that holds the module at X. Each pass opens it again.
* U is left alone
diskmod             equ       *               ; here to read the module from a file
                    inc       <diskio         ; note that input comes from disk
                    lda       #READ.          ; open the file for reading
                    tst       <x.opt          ; was the execution directory asked for
                    beq       open            ; branch if not
                    ora       #EXEC.          ; look in the execution directory
open                os9       I$Open          ; open the module file
                    lbcs      exit            ; branch if that failed
                    sta       <path           ; keep the path number
                    bra       gotmod          ; start on the module header

* find the module name after the options, then get the module from
* memory or from disk
memmod              equ       *               ; here once the options are done
mem010              lda       ,x+             ; get the next character of the command line
                    cmpa      #C$SPAC         ; is it a space
                    beq       mem010          ; skip it if so
                    leax      -1,x            ; step back to the start of the name
                    stx       <xreghold       ; keep it for the second pass and any error message
                    tst       <m.opt          ; is the module to come from memory
                    beq       diskmod         ; branch if not to read it from disk

* link to the module, loading it first if it is not in memory. Each
* pass links again, so it is unlinked twice at the end
mem020              equ       *               ; here to find the module in memory
                    clra                      ; accept any type and language
                    os9       F$Link          ; link to the module
                    bcc       gotmod          ; branch if it was already in memory
                    clra                      ; accept any type and language
                    ldx       <xreghold       ; point at the module name again
                    os9       F$Load          ; load it from the execution directory
                    lbcs      nolink          ; branch if it could not be found

* start a pass over the module. The first pass collects the labels and
* u offsets and the second prints. The address starts one below zero
* because each read steps it first. Memory and disk input both start
* at the first byte of the module
gotmod              equ       *               ; here with the module linked or its file open
                    stu       <modadr         ; keep the module address for unlinking
                    stu       <crntadr        ; start reading at the module header
                    ldu       <ureghold       ; get the data area pointer back
                    ldx       #-1             ; one less than the first offset
                    stx       <address        ; because every read steps the address first
                    tst       <pass           ; is this the pass that collects labels
                    beq       gotmod2         ; branch if so to read the header
                    tst       <s.opt          ; was an address range chosen
                    bne       gotmod3         ; branch if so as the header is not wanted

* read the sync bytes and the module size. With an address range the
* second pass skips this, so the end address the user gave is kept
gotmod2             lbsr      getbyte2        ; read past the module sync bytes
                    lbsr      getbyte2        ; get the module size
                    std       <modend         ; keep it as the end of the module

* print the mod statement with the first four bytes of the header as
* its object code
gotmod3             lbsr      clrline         ; start a fresh output line
                    tst       <s.opt          ; was an address range chosen
                    lbne      gotmod4         ; branch if so as no header is printed
                    lda       #M$ID1          ; get the first module sync byte
                    lbsr      moveobj         ; add it to the object code column
                    lda       #M$ID2          ; get the second module sync byte
                    lbsr      moveobj         ; add it to the object code column
                    ldd       <modend         ; get the high byte of the module size
                    lbsr      moveobj         ; add it to the object code column
                    ldd       <modend         ; get the module size again
                    tfr       b,a             ; move its low byte to A
                    lbsr      moveobj         ; add it to the object code column
                    leay      holdadr,u       ; point at the address column
                    lda       #'0             ; the header is at offset zero
                    sta       ,y+             ; fill in the first digit
                    sta       ,y+             ; fill in the second digit
                    sta       ,y+             ; fill in the third digit
                    sta       ,y+             ; fill in the last digit
                    leay      line050,pcr     ; point at the mod statement for a program
                    ldb       #ln050sz        ; get its length
                    tst       <descript       ; is the module a device descriptor
                    beq       prtmod          ; branch if not
                    leay      line330,pcr     ; point at the mod statement for a descriptor
                    ldb       #ln330sz        ; get its length
prtmod              equ       *               ; here with the right mod statement
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; print the line

* read the rest of the header. The type, attribute, revision and title
* lines are built in buffers of their own, because the second pass
* prints them ahead of the mod statement
                    lbsr      getbyte2        ; get the offset of the module name
                    std       <nameadr        ; keep it to find the name later
                    leay      hldtylg,u       ; point at the buffer for the type and language line
                    lbsr      clrhld          ; clear it and make it the output line
                    leay      line290,pcr     ; point at the start of the tylg statement
                    ldb       #ln290sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      getbyte         ; get the type and language byte
                    stb       <tylghold       ; keep it for the second pass
                    andb      #TypeMask       ; keep only the type
                    tstb                      ; set the flags from the type
                    beq       badtype         ; branch if there is no type
                    cmpb      #Data           ; is it one of the first four types
                    bls       goodtype        ; branch if so as they have names
                    cmpb      #Systm          ; is it one of the four system types
                    bhs       goodtype        ; branch if so as they have names
badtype             equ       *               ; here when the type has no name
                    lbsr      mvchr005        ; add a dollar sign
                    lbsr      merghex         ; add the type in hexadecimal
                    bra       chklang         ; go on to the language

* types $10 to $40 and $C0 to $F0 have names. Bring them together as 0
* to 7 to index the names and the titles
goodtype            equ       *               ; here when the type has a name
                    lsrb                      ; move the type to the low four bits
                    lsrb                      ; second shift
                    lsrb                      ; third shift
                    lsrb                      ; last shift
                    cmpb      #Systm/16       ; is it one of the system types
                    blo       type010         ; branch if not
                    subb      #$7             ; close the gap so system types follow the first four
                    cmpb      #8              ; is it a device descriptor
                    bne       type010         ; branch if not
                    inc       <descript       ; note that this module is a descriptor
type010             subb      #1              ; count types from zero
                    stb       <testbyte       ; keep it to choose the title too
                    lda       #$5             ; five characters in each type name
                    mul                       ; get the offset of the name
                    leay      devtype,pcr     ; point at the type names
                    leay      d,y             ; point at the one for this type
                    ldb       #5              ; get its length
                    lbsr      mergline        ; add it to the line
chklang             equ       *               ; here to add the language
                    lbsr      mvchr008        ; join the two with a plus sign
                    ldb       <byte           ; get the type and language byte again
                    andb      #LangMask       ; keep only the language
                    tstb                      ; set the flags from the language
                    beq       badlang         ; branch if there is no language
                    cmpb      #6              ; is it one of the six known languages
                    bls       goodlang        ; branch if so
badlang             equ       *               ; here when the language has no name
                    lbsr      mvchr005        ; add a dollar sign
                    lbsr      merghex         ; add the language in hexadecimal
                    bra       lang010         ; go and end the line

goodlang            equ       *               ; here when the language has a name
                    subb      #1              ; count languages from zero
                    leay      language,pcr    ; point at the language names
                    lda       #8              ; eight characters in each language name
                    mul                       ; get the offset of the name
                    leay      d,y             ; point at the one for this language
                    ldb       #8              ; get its length
                    lbsr      mergline        ; add it to the line
lang010             equ       *               ; here with the type and language line complete
                    lda       #C$CR           ; get a carriage return
                    lbsr      movechar        ; end the line with it

* build the title line from the module type
chkattr             equ       *               ; here to build the title line
                    leay      hldttl,u        ; point at the buffer for the title line
                    lbsr      clrhld          ; clear it and make it the output line
                    leay      line160,pcr     ; point at the start of the ttl statement
                    ldb       #ln160sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    ldb       <testbyte       ; get the module type counted from zero
                    lda       #$15            ; 21 characters in each title
                    mul                       ; get the offset of the title
                    leay      title,pcr       ; point at the titles
                    leay      d,y             ; point at the one for this type
                    ldb       #$15            ; get its length
                    lbsr      mergline        ; add it to the line
                    lda       #C$CR           ; get a carriage return
                    lbsr      movechar        ; end the line with it

* build the attributes line. A module with any other mix of attributes
* gets them as a number
                    leay      hldatrv,u       ; point at the buffer for the attributes line
                    lbsr      clrhld          ; clear it and make it the output line
                    leay      line300,pcr     ; point at the start of the atrv statement
                    ldb       #ln300sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      getbyte         ; get the attributes and revision byte
                    stb       <atrvhold       ; keep it for the second pass
                    andb      #AttrMask       ; keep only the attributes
                    cmpb      #ReEnt          ; is the module only re-entrant
                    beq       attr.r          ; branch if so
                    cmpb      #ModProt        ; is only the module protect bit set
                    beq       attr.m          ; branch if so
                    lbsr      mvchr005        ; otherwise add a dollar sign
                    lbsr      merghex         ; add the attributes in hexadecimal
                    bra       chkrevs         ; go and add the revision

attr.r              equ       *               ; here when the module is re-entrant
                    leay      reent.,pcr      ; point at the name of that attribute
                    ldb       #5              ; get its length
                    bra       moveattr        ; go and add it

attr.m              equ       *               ; here when the module protect bit is set
                    leay      modprot.,pcr    ; point at the name of that attribute
                    ldb       #7              ; get its length
moveattr            lbsr      mergline        ; add the name to the line
chkrevs             leay      line320,pcr     ; point at the text that adds the revision
                    ldb       #ln320sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lda       #C$CR           ; get a carriage return
                    lbsr      movechar        ; end the line with it

* build the revision line, then read past the header parity byte
                    leay      hldrev,u        ; point at the buffer for the revision line
                    lbsr      clrhld          ; clear it and make it the output line
                    leay      line310,pcr     ; point at the start of the rev statement
                    ldb       #ln310sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    ldb       <byte           ; get the attributes and revision byte again
                    andb      #RevsMask       ; keep only the revision
                    stb       revshold        ; keep it for the second pass
                    lbsr      merghex         ; add it to the line in hexadecimal
                    lda       #C$CR           ; get a carriage return
                    lbsr      movechar        ; end the line with it
                    lbsr      getbyte         ; read past the header parity byte

* a device descriptor has its own header layout from here. Other
* modules have the execution offset and the data area size
                    tst       <descript       ; is the module a device descriptor
                    lbne      descrhdr        ; branch if so as the rest of its header differs
                    lbsr      getbyte2        ; get the offset where execution starts
                    std       <startadr       ; keep it to know where the code begins
                    lbsr      getbyte2        ; get the data area size

* with an address range the data size is not known, so a stand-in is
* used. The size also ends the table of u offsets
gotmod4             tst       <s.opt          ; was an address range chosen
                    beq       gotmod5         ; branch if not
                    ldd       #$3D0C-510      ; use a made up data size as the header was not read
gotmod5             std       <size           ; keep the data area size
                    ldx       <utabend        ; point at the end of the table of u offsets
                    std       ,x              ; end the table with the data area size
                    lbsr      clrline         ; start a fresh output line

* list the data area. The current address is borrowed to show each
* offset
                    ldx       <address        ; get the current address
                    stx       <addrsave       ; keep it while the data area is listed
                    ldx       <highadr        ; point at the first entry of the table of u offsets
                    tst       <u.opt          ; are offsets to stay as plain numbers
                    beq       movedp          ; branch if not
                    ldx       <utabend        ; point at the end of the table
                    clra                      ; clear the high byte of an offset of zero
                    clrb                      ; clear the low byte too
                    std       ,--x            ; make it the only entry before the size

* print one rmb statement for each entry in the table of u offsets,
* with the gap to the next entry as its size. The size of the data
* area ends the table
movedp              equ       *               ; here for each data area variable
                    ldd       ,x++            ; get its offset
                    pshs      x               ; keep the place in the table
                    std       <address        ; use the offset as the current address
                    lbsr      adrmove         ; show it in the address column
                    leay      line070,pcr     ; point at the text of an rmb statement
                    ldb       #ln070sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    leay      linenum,u       ; point at the start of the line
                    lda       #'D             ; the address is in the data area
                    sta       6,y             ; mark it with a D ahead of the address
                    leax      holdadr,u       ; point at the offset in hexadecimal
                    leay      25,y            ; point at the four zeros of the label
                    ldb       #4              ; four digits to copy
                    exg       x,y             ; swap them to suit the copy routine
                    lbsr      merge           ; put the offset into the label
                    puls      x               ; get the place in the table back
                    ldd       ,x              ; get the offset of the next variable
                    subd      -2,x            ; the difference is the size of this one
                    pshs      x               ; keep the place in the table
                    lbsr      mergdec         ; add the size to the line in decimal
                    lbsr      writline        ; print the line
                    puls      x               ; get the place in the table back
                    ldd       ,x              ; get the next offset again
                    cmpd      <size           ; is it the end of the data area
                    bne       movedp          ; branch if not to list the next variable

* print the size statement that ends the data area, then put the
* module address back
                    ldd       <size           ; get the data area size
                    lbsr      gethex          ; convert it to hexadecimal
                    leay      hexstrng,u      ; point at the digits
                    leax      holdadr,u       ; point at the address column
                    ldb       #4              ; four digits to copy
                    lbsr      merge           ; show the size as the address
                    leay      linenum,u       ; point at the start of the line
                    leay      6,y             ; point just ahead of the address column
                    lda       #'D             ; the address is in the data area
                    sta       ,y              ; mark it with a D
                    leay      line120,pcr     ; point at the size statement
                    ldb       #ln120sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; print the line
                    ldx       <addrsave       ; get the module address back
                    stx       <address        ; make it the current address again
                    tst       <s.opt          ; was an address range chosen
                    lbne      getstart        ; branch if so as the name is not wanted

* print everything between the header and the module name as data
* bytes
findname            equ       *               ; here for each byte ahead of the name
                    lbsr      getbyte         ; get the next byte
                    ldx       <nameadr        ; get the offset of the module name
                    cmpx      <address        ; has the name been reached
                    beq       getname         ; branch if so
                    lbsr      fcbline         ; print the byte as data
                    bra       findname        ; go and look at the next one

* print the name statement and the module name
getname             equ       *               ; here at the first character of the name
                    lbsr      clrline         ; start a fresh output line
                    lbsr      adrmove         ; show the address
                    leay      line100,pcr     ; point at the name statement
                    ldb       #ln100sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; print the line
                    leay      holdname,u      ; point at the buffer for the module name
                    lbsr      movename        ; print the name and keep a copy

* look for the start of the code. The address can match before a byte
* is read only when a range was chosen, which lets a range start at
* $0000
getstart            equ       *               ; here to look for the first instruction
                    ldx       <address        ; get the current address
                    cmpx      <startadr       ; is it already where disassembly starts
                    beq       readbyte        ; branch if so

* print everything ahead of the code as data bytes, or pass over it
* silently when a range was chosen
gets3               equ       *               ; here for each byte ahead of the code
                    lbsr      getbyte         ; get the next byte
                    ldx       <address        ; get its address
                    cmpx      <startadr       ; is it where disassembly starts
                    beq       gotstart        ; branch if so
gets2               tst       <s.opt          ; was an address range chosen
                    bne       gets3           ; branch if so as skipped bytes are not printed
                    lbsr      fcbline         ; print the byte as data
                    bra       gets3           ; go and look at the next one

* print the start label, unless a range was chosen, and go on with the
* first opcode which has already been read
gotstart            equ       *               ; here at the first byte of the code
                    lbsr      clrline         ; start a fresh output line
                    tst       <s.opt          ; was an address range chosen
                    bne       sopt4           ; branch if so as there is no start label to print
                    lbsr      adrmove         ; show the address
                    leay      line130,pcr     ; point at the start statement
                    ldb       #ln130sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; print the line
sopt4               lda       <byte           ; get the first opcode again
                    lbsr      moveobj         ; put it back in the object code column
                    bra       testop          ; go and disassemble it

* the main loop. Read an opcode and disassemble the instruction. The
* operand routines come back here after printing their line
readbyte            lbsr      getbyte         ; get the next opcode
testop              equ       *               ; here with an opcode in the current byte
                    clr       <bitcom         ; no bit instruction is in progress
                    lbsr      moveadr         ; add the address and any label to the line
                    lda       <byte           ; get the opcode
                    cmpa      #$10            ; is it the first prefix byte
                    bne       test11          ; branch if not to try the other prefix
                    lbsr      getbyte         ; get the opcode after the prefix
                    cmpb      #$3f            ; is it an OS-9 system call
                    bne       test10          ; branch if not
                    lbsr      getbyte         ; get the function code
                    tfr       b,a             ; move it to A for the lookup
                    ldb       #$3f            ; ask for the name of a system call
                    lbsr      getop           ; add the name to the line
                    cmpa      #'?             ; did the name come back as question marks
                    bne       os9ok           ; branch if not to print the system call

* the function code of the system call is not known. Print a plain
* swi2 instruction with the function code after it as a data byte
                    leax      holdobj,u       ; point at the object code column
                    stx       <objadr         ; start filling it again
                    clr       <objcnt         ; no bytes are in it yet
                    lda       #$10            ; get the prefix byte
                    lbsr      moveobj         ; put it in the object code column
                    lda       #$3f            ; get the swi2 opcode
                    lbsr      moveobj         ; put it in the object code column
                    ldx       <objadr         ; point just past those two bytes
                    ldd       #C$SPAC*256+C$SPAC ; get two spaces
                    std       ,x              ; blank out the function code
                    ldx       <lineadr        ; get the end of the line so far
                    leax      -15,x           ; step back over the os9 and the question marks
                    stx       <lineadr        ; write over them
                    leay      line140,pcr     ; point at the swi2 instruction
                    ldb       #ln140sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; print the line
                    lda       <testbyte       ; get the function code back
                    sta       <byte           ; make it the current byte
                    lbsr      fcbline         ; print it as data
                    bra       readbyte        ; go on to the next instruction

* the system call has a name, so its line is complete
os9ok               lbsr      writline        ; print the system call
                    bra       readbyte        ; go on to the next instruction

* an opcode after the $10 prefix that is not a system call
test10              tfr       b,a             ; move the opcode to A for the lookup
                    ldb       #$10            ; ask for an opcode that follows the first prefix
                    lbsr      getop           ; add its name and get its type
                    cmpb      #$fe            ; is the opcode unknown
                    bne       chkreslt        ; branch if not
                    lda       #$10            ; otherwise the prefix byte is to be printed as data
                    bra       tst11.1         ; go and print it

* an opcode after the $11 prefix
test11              cmpa      #$11            ; is it the second prefix byte
                    bne       onebyte         ; branch if not as it is an ordinary opcode
                    lbsr      getbyte         ; get the opcode after the prefix
                    tfr       b,a             ; move it to A for the lookup
                    ldb       #$11            ; ask for an opcode that follows the second prefix
                    lbsr      getop           ; add its name and get its type
                    cmpb      #$fe            ; is the opcode unknown
                    bne       chkreslt        ; branch if not
                    lda       #$11            ; otherwise the prefix byte is to be printed as data

* the opcode after the prefix is not valid. Print the prefix in A as a
* data byte, then try the byte after it as an opcode of its own
tst11.1             ldb       <byte           ; get the byte after the prefix
                    pshs      b               ; keep it for later
                    sta       <byte           ; make the prefix the current byte
                    ldx       <address        ; get the address of the second byte
                    leax      -1,x            ; step back to the prefix
                    stx       <address        ; make that the current address
                    lbsr      fcbline         ; print the prefix as data
                    puls      b               ; get the second byte back
                    stb       <byte           ; make it the current byte again
                    tfr       b,a             ; move it to A
                    lbsr      moveobj         ; put it in the object code column
                    ldx       <address        ; get the address of the prefix
                    leax      1,x             ; step on to the second byte
                    stx       <address        ; make that the current address
                    lbra      testop          ; try the second byte as an opcode of its own

* operand routines by opcode type, from type $FF down to type $F0.
* Each entry is an offset from the start of the module
rslttab             fdb       chk.ff          ; type $FF is a direct page address
                    fdb       dofcb           ; type $FE is an unknown opcode
                    fdb       chk.fd          ; type $FD has no operand
                    fdb       chk.fc          ; type $FC is a two byte relative address
                    fdb       chk.fb          ; type $FB is a one byte immediate value
                    fdb       chk.fa          ; type $FA is a pair of registers
                    fdb       chk.f9          ; type $F9 is a one byte relative address
                    fdb       chk.f8          ; type $F8 is indexed
                    fdb       chk.f7          ; type $F7 is a list of registers to push or pull
                    fdb       chk.f6          ; type $F6 is a byte shown in hexadecimal
                    fdb       chk.f5          ; type $F5 is a software interrupt followed by a data byte
                    fdb       chk.f4          ; type $F4 is an extended address
                    fdb       chk.f3          ; type $F3 is a two byte immediate value
                    fdb       chk.f2          ; type $F2 is a four byte immediate value
                    fdb       chk.f1          ; type $F1 is an immediate value and a memory operand
                    fdb       chk.f0          ; type $F0 is a bit instruction

* an opcode without a prefix
onebyte             clrb                      ; ask for an opcode without a prefix
                    lbsr      getop           ; add its name and get its type

* go to the operand routine for the opcode type in B. A type below $F0
* is not valid and is printed as data
chkreslt            cmpb      #$f0            ; is it a type in the table
                    blo       dofcb           ; branch if not to print the byte as data
                    comb                      ; turn the type into an index that counts from zero
                    lslb                      ; two bytes in each entry
                    leax      rslttab,pcr     ; point at the table of operand routines
                    ldd       b,x             ; get the offset of the routine for this type
                    leax      pcrzero,pcr     ; point at the start of the module
                    jmp       d,x             ; go to the routine

* print an illegal opcode as a data byte
dofcb               lbsr      fcbline         ; print the byte as data
                    lbra      readbyte        ; go on to the next instruction

* finish a direct page operand. The address byte becomes <uxxxx and
* goes in the u table, or <$00xx when symbolic labels are switched off
* with the u option. The chk routines are reached through rslttab with
* the opcode in testbyte and the line built as far as the operand
chk.ff              leay      line080,pc      ; point at the symbolic direct page prefix
                    tst       <u.opt          ; check whether symbolic labels are switched off
                    beq       ff.010          ; branch if they are wanted
                    leay      line085,pcr     ; use the plain hexadecimal prefix instead
ff.010              ldb       #2              ; both prefixes are two characters long
                    lbsr      mergline        ; add the prefix to the output line
                    lbsr      getbyte         ; get the direct page address byte
                    clra                      ; widen it to a 16 bit value
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    tst       <u.opt          ; check the symbolic label option again
                    lbeq      indx046         ; branch if the offset belongs in the u table

* finish an inherent instruction, which has no operand bytes. This is
* also the common exit once a line is complete: write it and go on to
* the next instruction
chk.fd              lbsr      writline        ; write the finished line
                    lbra      readbyte        ; go on to the next instruction

* finish a long branch with its 16 bit relative offset
chk.fc              lbsr      getbyte2        ; get the 16 bit relative offset
                    lbsr      reladr.2        ; add the target label to the line
                    bra       chk.fd          ; write the line and continue

* finish an 8 bit immediate operand
chk.fb              lbsr      mvchr004        ; add the immediate sign
                    lbsr      mvchr005        ; add the hexadecimal sign
                    lbsr      getbyte         ; get the immediate value
                    lbsr      merghex         ; add it as two hexadecimal digits
                    bra       chk.fd          ; write the line and continue

* finish an operand made of two registers, for TFR, EXG, TFM and the
* 6309 register to register operations. The high four bits of the post
* byte are the source and the low four bits the destination. The TFM
* opcodes are $38 for r1+,r2+ then $39 for r1-,r2- then $3A for r1+,r2
* and $3B for r1,r2+
chk.fa              lda       <testbyte       ; get the opcode
                    clr       <TFMFlag        ; assume it is not a block transfer
                    cmpa      #$38            ; check for the first TFM opcode
                    blo       normtf          ; branch if below the TFM range
                    cmpa      #$3b            ; check for the last TFM opcode
                    bhi       normtf          ; branch if above the TFM range
                    inc       <TFMFlag        ; remember that this is a TFM
normtf              lbsr      getbyte         ; get the byte holding both registers
                    pshs      b               ; save it for the destination register
                    lsrb                      ; move the source register to the low four bits
                    lsrb                      ; second of four shifts
                    lsrb                      ; third of four shifts
                    lsrb                      ; the source register number is now in B
                    bsr       fa.020          ; add the source register name
                    lda       <testbyte       ; get the opcode again
                    cmpa      #$38            ; check for the first TFM opcode
                    blo       notTFM          ; branch if not a TFM
                    cmpa      #$3B            ; check for the form with a fixed source
                    bhs       notTFM          ; branch if the source takes no sign
                    cmpa      #$39            ; check for the form that counts down
                    bne       Tplus1          ; branch if the source counts up
                    lbsr      mvchr009        ; add a minus after the source register
                    bra       notTFM          ; go on to the destination

Tplus1              lbsr      mvchr008        ; add a plus after the source register
notTFM              lbsr      mvchr003        ; separate the two registers with a comma
                    puls      b               ; get the register byte back
                    andb      #$0f            ; keep only the destination register
                    bsr       fa.020          ; add the destination register name
                    lda       <testbyte       ; get the opcode again
                    cmpa      #$38            ; check for the first TFM opcode
                    blo       notTFM2         ; branch if not a TFM
                    cmpa      #$3B            ; check for the last TFM opcode
                    bhi       notTFM2         ; branch if not a TFM
                    cmpa      #$3A            ; check for the form with a fixed destination
                    beq       notTFM2         ; branch if the destination takes no sign
                    cmpa      #$39            ; check for the form that counts down
                    bne       Tplus2          ; branch if the destination counts up
                    lbsr      mvchr009        ; add a minus after the destination register
                    bra       notTFM2         ; go and finish the line

Tplus2              lbsr      mvchr008        ; add a plus after the destination register
notTFM2             lbsr      writline        ; write the finished line
                    lbra      readbyte        ; go on to the next instruction

* add the name of register number B to the line. Only registers 0 to 4
* are legal in a TFM. An illegal register is shown as two question
* marks. Falls into movereg
fa.020              tst       <TFMFlag        ; check whether this is a TFM
                    beq       normreg         ; branch if not as every register is allowed
                    cmpb      #4              ; only D X Y U and S are legal in a TFM
                    bhi       badreg          ; branch if the register is illegal
normreg             lslb                      ; each name takes two bytes
                    leax      regtab,pc       ; point at the register name table
                    ldd       b,x             ; get the two characters of the name
                    bra       movereg         ; add the name to the line and return

badreg              ldd       #'?*256+'?      ; show an illegal register as two question marks

* add the register name in A and B to the line, leaving out B if it is
* a space
movereg             lbsr      movechar        ; add the first character of the name
                    cmpb      #C$SPAC         ; check for a one letter name
                    beq       mvreg010        ; branch if there is no second character
                    tfr       b,a             ; move the second character into place
                    lbsr      movechar        ; add it to the line
mvreg010            rts                       ; return to the caller

* finish a short branch with its 8 bit relative offset
chk.f9              lbsr      getbyte         ; get the 8 bit relative offset
                    lbsr      reladr.1        ; add the target label to the line
                    lbra      chk.fd          ; write the line and continue

* base registers for the indexed modes: the register bits of the post
* byte, then the name
indxregs            fcb       %00000000,'x    ; register bits and name for X
                    fcb       %00100000,'y    ; register bits and name for Y
                    fcb       %01000000,'u    ; register bits and name for U
                    fcb       %01100000,'s    ; register bits and name for S

* indexed modes for both plain and indirect addressing. Each entry is
* the post byte without its register and indirect bits, then the
* offset of its routine from the module start. A zero byte ends the
* table and any pattern not listed is illegal
indxjmp             fcb       %10000100       ; no offset
                    fdb       indx010         ; routine for no offset
                    fcb       %10001000       ; 8 bit offset
                    fdb       indx.3          ; routine for an 8 bit offset
                    fcb       %10001001       ; 16 bit offset
                    fdb       indx.4          ; routine for a 16 bit offset
                    fcb       %10000110       ; accumulator A offset
                    fdb       indx.5          ; routine for an A offset
                    fcb       %10000101       ; accumulator B offset
                    fdb       indx.6          ; routine for a B offset
                    fcb       %10001011       ; accumulator D offset
                    fdb       indx.7          ; routine for a D offset
                    fcb       %10000111       ; accumulator E offset on the 6309
                    fdb       indx.E          ; routine for an E offset
                    fcb       %10001010       ; accumulator F offset on the 6309
                    fdb       indx.F          ; routine for an F offset
                    fcb       %10001110       ; accumulator W offset on the 6309
                    fdb       indx.W          ; routine for a W offset
                    fcb       %10000000       ; increment by one
                    fdb       indx.8          ; routine for increment by one
                    fcb       %10000001       ; increment by two
                    fdb       indx.9          ; routine for increment by two
                    fcb       %10000010       ; decrement by one
                    fdb       indx.10         ; routine for decrement by one
                    fcb       %10000011       ; decrement by two
                    fdb       indx.11         ; routine for decrement by two
                    fcb       %10001100       ; 8 bit offset from the program counter
                    fdb       indx.12         ; routine for an 8 bit program counter offset
                    fcb       %10001101       ; 16 bit offset from the program counter
                    fdb       indx.13         ; routine for a 16 bit program counter offset
                    fcb       %10001111       ; W as the base register on the 6309
                    fdb       indx.Wm         ; routine for the W base modes
                    fcb       0               ; end of table as any other pattern is illegal

* finish an indexed operand, with a post byte and up to two offset
* bytes. Finds the base register, then the mode, then jumps to the
* routine for the mode. The 6309 modes based on W share bit patterns
* with other modes, so they are picked out first
chk.f8              clr       <indirct        ; assume the mode is not indirect
                    lbsr      getbyte         ; get the index post byte
                    andb      #%10011111      ; drop the bits that select the W mode
                    cmpb      #%10001111      ; check for W as the base register
                    beq       isw             ; branch if it is
                    cmpb      #%10010000      ; check for W as the base of an indirect mode
                    beq       isw             ; branch if it is
                    ldb       <byte           ; get the whole post byte back
                    bra       notw            ; go and look up the base register

isw                 ldb       #'w             ; the base register is W
                    bra       streg           ; go and save its name

notw                andb      #%01100000      ; keep only the base register bits
                    leax      indxregs-2,pc   ; start one entry before the register table
f8.10               leax      2,x             ; step to the next entry
                    cmpb      ,x              ; compare the register bits
                    bne       f8.10           ; loop until they match
                    ldb       1,x             ; get the register name
streg               stb       <register       ; save the base register name
                    ldb       <byte           ; get the whole post byte back
                    andb      #%10011111      ; drop the base register bits

* sort out the modes that are not in the table: the 5 bit offset, the
* indirect W modes and extended indirect. The rest go through indxjmp
                    cmpb      #%00100000      ; check for a 5 bit offset
                    blo       indx.2          ; branch if it is one
                    cmpb      #%10010000      ; check for the lowest indirect mode
                    blo       f8.15           ; branch if the mode is not indirect
                    lbsr      mvchr001        ; open the indirect bracket
                    inc       <indirct        ; remember to close it later
                    cmpb      #%10010000      ; check for an indirect W mode
                    lbeq      indx.Wm         ; branch if it is one
                    cmpb      #%10010010      ; indirect decrement by one is not allowed
                    lbeq      indx.15         ; branch if the mode is illegal
                    cmpb      #%10011111      ; check for extended indirect
                    lbeq      indx.14         ; branch if it is that
                    andb      #%10001111      ; drop the indirect bit for the table search
f8.15               leax      indxjmp-3,pc    ; start one entry before the mode table
f8.20               leax      3,x             ; step to the next entry
                    cmpb      ,x              ; compare the mode
                    beq       f8.30           ; branch if it matches
                    tst       ,x              ; check for the end of the table
                    lbeq      indx.15         ; branch if the mode is illegal
                    bra       f8.20           ; keep searching

f8.30               ldd       1,x             ; get the routine offset from the module start
                    leax      pcrzero,pc      ; point at the start of the module
                    jmp       d,x             ; jump to the routine for this mode

* 5 bit offset in B. Negative offsets are shown as a minus sign and a
* positive number
indx.2              andb      #$1f            ; keep only the 5 bit offset
                    pshs      b               ; save it on the stack
                    cmpb      #$0f            ; check the sign of the offset
                    bls       indx2.1         ; branch if it is positive
                    ldb       #$20            ; 5 bit offsets wrap at 32
                    subb      ,s              ; work out the size of the negative offset
                    stb       ,s              ; replace the saved offset
                    lbsr      mvchr009        ; add the minus sign
indx2.1             lbsr      mvchr005        ; add the hexadecimal sign
                    puls      a               ; drop the saved offset as B still holds it
                    bra       indx3.1         ; go and add the offset to the line

* 8 bit offset. Negative offsets are shown as a minus sign and a
* positive number
indx.3              lbsr      getbyte         ; get the 8 bit offset
                    lbsr      mvchr006        ; force an 8 bit offset when reassembled
                    cmpb      #$7f            ; check the sign of the offset
                    bls       indx3.0         ; branch if it is positive
                    clra                      ; widen the offset to 16 bits
                    std       <temp           ; save it for the subtraction
                    ldd       #$0100          ; 8 bit offsets wrap at 256
                    subd      <temp           ; work out the size of the negative offset
                    lbsr      mvchr009        ; add the minus sign
indx3.0             lbsr      mvchr005        ; add the hexadecimal sign
indx3.1             lbsr      merghex         ; add the offset as two hexadecimal digits
                    lbra      indx010         ; go and add the base register

* 16 bit offset. Negative offsets are shown as a minus sign and a
* positive number
indx.4              lbsr      mvchr007        ; force a 16 bit offset when reassembled
                    lbsr      getbyte2        ; get the 16 bit offset
                    pshs      d               ; save it on the stack
                    cmpd      #$7fff          ; check the sign of the offset
                    bls       indx4.1         ; branch if it is positive
                    puls      d               ; get the offset back
                    std       <temp           ; save it for the subtraction
                    ldd       #$ffff          ; start the negation with every bit set
                    subd      <temp           ; invert the offset
                    addd      #1              ; finish the negation
                    pshs      d               ; save the size of the offset
                    lbsr      mvchr009        ; add the minus sign
indx4.1             lbsr      mvchr005        ; add the hexadecimal sign
                    puls      d               ; get the offset back
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    bra       indx010         ; go and add the base register

* accumulator offsets. Each entry point loads the accumulator name and
* shares the code at indx5.1
indx.5              lda       #'a             ; the offset is in A
indx5.1             lbsr      movechar        ; add the accumulator name
                    bra       indx010         ; go and add the base register

indx.6              lda       #'b             ; the offset is in B
                    bra       indx5.1         ; go and add the name

indx.7              lda       #'d             ; the offset is in D
                    bra       indx5.1         ; go and add the name

indx.E              lda       #'e             ; the offset is in E
                    bra       indx5.1         ; go and add the name

indx.F              lda       #'f             ; the offset is in F
                    bra       indx5.1         ; go and add the name

indx.W              lda       #'w             ; the offset is in W
                    bra       indx5.1         ; go and add the name

* increment by one, written ,R+
indx.8              lbsr      isub010         ; add the comma and the base register
indx8.1             lbsr      mvchr008        ; add a plus sign
                    bra       indx040         ; go and finish the operand

* increment by two, written ,R++
indx.9              lbsr      isub010         ; add the comma and the base register
                    lbsr      mvchr008        ; add the first plus sign
                    bra       indx8.1         ; go and add the second plus sign

* decrement by one, written ,-R
indx.10             lbsr      mvchr003        ; add the comma
indx10.1            lbsr      isub020         ; add a minus sign and the base register
                    bra       indx040         ; go and finish the operand

* decrement by two, written ,--R
indx.11             lbsr      mvchr003        ; add the comma
                    lbsr      mvchr009        ; add the first minus sign
                    bra       indx10.1        ; go and add the second one and the register

* 8 bit offset from the program counter, written as a label and ,pcr
indx.12             lbsr      mvchr006        ; force an 8 bit offset when reassembled
                    lbsr      getbyte         ; get the 8 bit offset
                    lbsr      reladr.1        ; add the target label to the line
                    bra       indx030         ; go and add the program counter suffix

* 16 bit offset from the program counter, written as a label and ,pcr
indx.13             lbsr      mvchr007        ; force a 16 bit offset when reassembled
                    lbsr      getbyte2        ; get the 16 bit offset
                    lbsr      reladr.2        ; add the target label to the line
                    bra       indx030         ; go and add the program counter suffix

* extended indirect, with a 16 bit address
indx.14             lbsr      mvchr007        ; force extended addressing when reassembled
                    lbsr      mvchr005        ; add the hexadecimal sign
                    lbsr      getbyte2        ; get the 16 bit address
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    bra       indx040         ; go and finish the operand

* 6309 modes with W as the base register. The caller has set the
* register name to w and set the indirect flag if it is needed
indx.Wm             ldb       <byte           ; get the whole post byte back
                    andb      #%01100000      ; keep only the W mode bits
                    cmpb      #%00000000      ; check for W without an offset
                    beq       indx010         ; branch if it is that
                    cmpb      #%00100000      ; check for W with a 16 bit offset
                    lbeq      indx.4          ; branch if it is that
                    cmpb      #%01000000      ; check for increment by two
                    beq       indx.9          ; branch if it is that
                    bra       indx.11         ; only decrement by two is left

* illegal indexed mode, shown as question marks
indx.15             leay      badindx,pcr     ; point at a run of question marks
                    ldb       #5              ; five of them mark an illegal mode
                    lbsr      mergline        ; add them to the line
                    bra       indx040         ; go and finish the operand

* add the comma and the base register to the operand
indx010             lbsr      isub010         ; add the comma and the base register
                    bra       indx040         ; go and finish the operand

* add ,pcr to the operand
indx030             leay      line220,pc      ; point at the program counter suffix
                    ldb       #ln220sz        ; get its length
                    lbsr      mergline        ; add it to the line

* finish an indexed operand. Closes the bracket of an indirect mode.
* If the base register is U and symbolic labels are wanted, an offset
* inside the data area is rewritten from $xx or $xxxx to uxxxx and
* recorded in the u table
indx040             tst       <indirct        ; check for an indirect mode
                    beq       indx041         ; branch if there is no bracket to close
                    lbsr      mvchr002        ; close the indirect bracket
indx041             lda       <register       ; get the base register name
                    cmpa      #'u             ; only offsets from U become data labels
                    bne       indx090         ; branch if the base is not U
                    tst       <u.opt          ; check whether symbolic labels are switched off
                    bne       indx090         ; branch if they are not wanted
                    ldd       <dsave          ; get the last value turned into hexadecimal
                    cmpd      <size           ; compare it with the size of the data area
                    bhi       indx090         ; branch if it lies outside the data area
                    leax      holdline+15,u   ; point at the operand field of the line

* look for the hexadecimal sign in the operand and turn the number
* into a four digit u label
indx042             lda       ,x+             ; get the next character of the operand
                    cmpa      #'u             ; check for the base register name
                    beq       indx090         ; branch if there was no number before it
                    cmpa      #'$             ; check for the hexadecimal sign
                    bne       indx042         ; loop until it is found
                    lda       #'u             ; a data label starts with a letter u
                    sta       -1,x            ; put it in place of the hexadecimal sign
                    lda       2,x             ; get the character after two digits
                    cmpa      #',             ; a comma means there are only two digits
                    bne       indx046         ; branch if there are already four digits
                    stx       <xsave          ; save the position of the first digit
                    ldx       <lineadr        ; point at the end of the line
                    leax      1,x             ; allow for the decrement at the loop top
indx044             lda       ,-x             ; get a character starting from the end
                    sta       2,x             ; move it two places to the right
                    cmpx      <xsave          ; check whether the first digit has moved
                    bne       indx044         ; loop until it has
                    ldd       #'0*256+'0      ; two zeros pad the label to four digits
                    std       ,x              ; put them before the digits
                    ldx       <lineadr        ; get the old end of the line
                    leax      2,x             ; allow for the two extra digits
                    stx       <lineadr        ; save the new end of the line

* on the first pass, insert the offset in dsave in the u table. The
* table is in ascending order and grows down from the top of the label
* space towards the L label table, so lower entries are moved down one
* place to make room
indx046             tst       <pass           ; check which pass this is
                    bne       indx090         ; branch if the table is already complete
                    ldd       <dsave          ; get the offset to record
                    ldx       <highadr        ; point at the lowest entry of the u table
                    leax      -2,x            ; allow for the increment at the loop top
indx050             leax      2,x             ; step to the next entry
                    cmpd      ,x              ; compare the offset with this entry
                    beq       indx090         ; branch if it is already in the table
                    bhi       indx050         ; loop while the entry is lower
                    leax      -2,x            ; step back to the last lower entry
                    stx       <xsave          ; save where the new entry will go
                    ldx       <highadr        ; get the start of the u table
                    leax      -2,x            ; move it down to make room for one entry
                    stx       <highadr        ; save the new start of the table
                    cmpx      <labladr        ; check for a collision with the L label table
                    lbls      rladr2.3        ; branch if the symbol tables are full
indx052             ldd       2,x             ; get the entry above the gap
                    std       ,x              ; move it down into the gap
                    leax      2,x             ; step to the next entry
                    cmpx      <xsave          ; check for the place of the new entry
                    bne       indx052         ; loop until it is reached
                    ldd       <dsave          ; get the offset again
                    std       ,x              ; put it in its place in the table

* leave the operand code. The bit operations call this code as a
* subroutine and set bitcom to get control back. Everything else
* writes the line and goes on to the next instruction
indx090             tst       <bitcom         ; check for a call from the bit operations
                    beq       notbit          ; branch if this is an ordinary operand
                    rts                       ; return to the bit operation code

notbit              lbsr      writline        ; write the finished line
                    lbra      readbyte        ; go on to the next instruction

* add a comma and the base register name to the line
isub010             lbsr      mvchr003        ; add the comma
                    bra       isub025         ; go and add the register name

* add a minus sign and the base register name to the line
isub020             lbsr      mvchr009        ; add a minus sign
isub025             lda       <register       ; get the base register name
                    lbsr      movechar        ; add it to the line
                    rts                       ; return to the caller

* operand handlers, reached through the opcode type table. Each one
* adds its operand to the output line and ends at chk.fd, which writes
* the line and reads the next instruction. This one is for push and
* pull: turn each bit of the mask into a register name, using the user
* stack names for opcodes $36 and $37, and drop the last comma
chk.f7              equ       *               ; handle a push or pull register list
                    lbsr      getbyte         ; fetch the register mask that follows the opcode
                    leay      stackreg,pcr    ; point at the register names for the system stack
                    lda       <testbyte       ; recover the opcode
                    cmpa      #$36            ; see if it works on the user stack
                    blo       SStack          ; branch if it is the system stack
                    leay      ustckreg-stackreg,y ; use the names for the user stack instead
SStack              lda       #%10000000      ; start with the program counter in the top bit
                    sta       <testbyte       ; save the mask of the bit being tested
                    lda       #8              ; there are eight registers to test
f7.010              pshs      a               ; save the number of registers left
                    ldx       ,y++            ; get the two character name of this register
                    ldb       <byte           ; get the register mask
                    andb      <testbyte       ; keep only the bit for this register
                    beq       f7.020          ; branch if the register is not in the list
                    tfr       x,d             ; move the name to D
                    lbsr      movereg         ; add the name to the line
                    lbsr      mvchr003        ; add a comma after it
f7.020              lda       <testbyte       ; get the bit just tested
                    lsra                      ; move on to the next register
                    sta       <testbyte       ; save the new test bit
                    puls      a               ; recover the number of registers left
                    deca                      ; count this one
                    bne       f7.010          ; loop until all eight are tested
                    ldx       <lineadr        ; point past the last comma
                    leax      -1,x            ; step back over the comma
                    stx       <lineadr        ; drop it from the line
                    lbra      chk.fd          ; finish the line

* one byte operand shown as two hexadecimal digits with no prefix. No
* entry in the opcode tables uses this type
chk.f6              lbsr      getbyte         ; fetch the operand byte
                    clra                      ; make it a word
                    lbsr      merghex         ; add it as two hexadecimal digits
                    lbra      chk.fd          ; finish the line

* swi. The instruction line is written first and the byte that follows
* it is then shown as an fcb
chk.f5              lbsr      writline        ; write out the swi line
                    lbsr      getbyte         ; fetch the byte that follows the swi
                    lbsr      fcbline         ; show it as data
                    lbra      readbyte        ; go on to the next instruction

* extended address: > and $ then four hexadecimal digits
chk.f4              lbsr      mvchr007        ; add the greater than sign that forces extended
                    lbsr      mvchr005        ; add the dollar sign
f4.010              lbsr      getbyte2        ; fetch the two byte operand
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    lbra      chk.fd          ; finish the line

* two byte immediate value: # and $ then four hexadecimal digits
chk.f3              lbsr      mvchr004        ; add the number sign for immediate
                    lbsr      mvchr005        ; add the dollar sign
                    bra       f4.010          ; go and add the two byte value

* four byte immediate value: # and $ then eight hexadecimal digits
chk.f2              lbsr      mvchr004        ; add the number sign for immediate
                    lbsr      mvchr005        ; add the dollar sign
                    lbsr      getbyte2        ; fetch the high word of the value
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    bra       f4.010          ; go and add the low word

* in memory operations (aim, oim, eim and tim): a one byte immediate
* value, a comma, then a direct page, indexed or extended address. The
* mode comes from the high nibble of the opcode in testbyte
chk.f1              lbsr      mvchr004        ; add the number sign for immediate
                    lbsr      mvchr005        ; add the dollar sign
                    lbsr      getbyte         ; fetch the immediate mask byte
                    lbsr      merghex         ; add it as two hexadecimal digits
                    lbsr      mvchr003        ; add the comma before the address
                    ldb       <testbyte       ; recover the opcode
                    andb      #%11110000      ; keep the addressing mode nibble
                    lbeq      chk.ff          ; branch if it is direct page
                    cmpb      #%01100000      ; see if it is indexed
                    lbeq      chk.f8          ; branch if so
                    cmpb      #%01110000      ; see if it is extended
                    beq       chk.f4          ; branch if so
                    lbsr      mvchr010        ; add a question mark for an unknown mode
                    lbra      chk.fd          ; finish the line

* 6309 bit operations (ldbt and the like). The byte after the opcode
* has the register in bits 7 and 6 and a bit number in each of bits 5
* to 3 and 2 to 0. The register, the two bit numbers (low field first)
* and a direct page address are added to the line
chk.f0              lbsr      getbyte         ; fetch the register and bit number byte
                    andb      #%11000000      ; keep the register field
                    beq       iscc            ; branch if it is the condition codes
                    cmpb      #%01000000      ; see if it is A
                    bne       tryb            ; branch if not
                    ldd       #'a*256+32      ; name register A
                    bra       gotregn         ; go and add the name

tryb                cmpb      #%10000000      ; see if it is B
                    bne       is.e            ; branch if not
                    ldd       #'b*256+32      ; name register B
                    bra       gotregn         ; go and add the name

is.e                ldd       #'e*256+32      ; name the undefined register code as E
                    bra       gotregn         ; go and add the name

iscc                ldd       #'c*256+'c      ; name the condition codes register
gotregn             lbsr      movereg         ; add the register name to the line
                    lbsr      mvchr003        ; add a comma after it
                    lda       <byte           ; get the register and bit number byte
                    bsr       getbit          ; add the bit number in the low three bits
                    lda       <byte           ; get the register and bit number byte again
                    lsra                      ; bring the other bit number down
                    lsra                      ; the second of three shifts
                    lsra                      ; the third of three shifts
                    bsr       getbit          ; add that bit number
                    inc       <bitcom         ; make the offset table code return here

* this repeats the direct page handler. bitcom is set so that the code
* that records the data offset returns here instead of writing the
* line
                    leay      line080,pc      ; point at the prefix for a symbolic address
                    tst       <u.opt          ; see if symbolic labels are wanted
                    beq       f0.010          ; branch if so
                    leay      line085,pcr     ; use the plain hexadecimal prefix instead
f0.010              ldb       #2              ; either prefix is two characters long
                    lbsr      mergline        ; add the prefix to the line
                    lbsr      getbyte         ; fetch the direct page address
                    clra                      ; make it a word
                    lbsr      merghex2        ; add it as four hexadecimal digits
                    tst       <u.opt          ; see if symbolic labels are wanted
                    bne       nou             ; branch if not
                    lbsr      indx046         ; record the offset in the data label table
nou                 lbra      chk.fd          ; finish the line

* add the bit number in the low three bits of A to the line, followed
* by a comma
getbit              anda      #%00000111      ; keep the bit number
                    adda      #'0             ; make it a digit
                    lbsr      movechar        ; add it to the line
                    lbra      mvchr003        ; add a comma and return

* add the label for a relative address to the line and collect the
* target for the second pass. reladr.1 takes an 8 bit offset in byte
* and reladr.2 a 16 bit offset in D. address must point at the last
* byte of the offset, so the target is counted from the byte after it
reladr.1            lda       #'L             ; labels start with L
                    lbsr      movechar        ; add it to the line
                    clra                      ; clear the high byte of the offset
                    ldb       <byte           ; get the offset
                    addd      <address        ; add the address of the offset byte
                    addd      #1              ; count from the next instruction
                    pshs      a               ; save the high byte of the target
                    lda       <byte           ; get the offset again
                    cmpa      #$7f            ; see if it is a backward branch
                    puls      a               ; recover the high byte of the target
                    bls       rladr2.1        ; branch if it goes forward
                    subd      #$0100          ; extend the sign of the offset
                    bra       rladr2.1        ; go and record the target

reladr.2            pshs      a               ; save the high byte of the offset
                    lda       #'L             ; labels start with L
                    lbsr      movechar        ; add it to the line
                    puls      a               ; recover the high byte of the offset
                    addd      <address        ; add the address of the last offset byte
                    addd      #1              ; count from the next instruction

* on the first pass add the target in D to labeltab unless it is
* already there. The label table grows down the page towards the data
* label table that starts at highadr. On either pass the target is
* then added to the line as four hexadecimal digits
rladr2.1            tst       <pass           ; see which pass this is
                    bne       rladr2.4        ; branch if the labels are already collected
                    leay      labeltab,u      ; point at the label table
rladr2.2            cmpd      ,y              ; see if this target is already there
                    beq       rladr2.4        ; branch if so
                    leay      2,y             ; move to the next entry
                    cmpy      <labladr        ; see if that is the end of the table
                    blo       rladr2.2        ; loop if not
                    ldx       <labladr        ; point at the first free entry
                    std       ,x++            ; add the target to the table
                    stx       <labladr        ; save the new end of the table
                    leax      2,x             ; allow room for one more entry
                    cmpx      <highadr        ; see if it would meet the data label table
                    blo       rladr2.4        ; branch if there is still room

* the two tables have met. Report it, then leave through the module
* release code
rladr2.3            leax      line240,pcr     ; point at the symbol table full message
                    ldy       #ln240sz        ; the longest it can be
                    lda       #2              ; send it to standard error
                    os9       I$WritLn        ; write the message
                    lbra      unlink          ; go and release the module

rladr2.4            lbsr      merghex2        ; add the address to the label name
                    rts                       ; return to the caller

* end of the module, reached from inside getbyte when the check bytes
* or a read error are met. The stack is reset because the depth is not
* known. After the first pass everything starts again; after the
* second any bytes read but not yet shown are written as fcb lines
endit               lds       <stackhld       ; drop everything on the stack
endit010            tst       <pass           ; see which pass this is
                    bne       endit020        ; branch if it is the second
endit015            inc       <pass           ; move on to the second pass
                    lbsr      close           ; close the input file
                    lbra      restart         ; start again from the top

endit020            ldb       <readcnt        ; get the number of bytes not yet shown
                    beq       endit024        ; branch if there are none
                    inc       <readclr        ; keep the read buffer as lines are written
                    clra                      ; make the count a word
                    std       <temp           ; save it for the subtraction
                    ldd       <address        ; get the current address
                    subd      <temp           ; go back to the first byte not shown
                    std       <address        ; make it the current address
                    leax      readbuff,u      ; point at the bytes not shown
endit022            ldb       ,x+             ; get the next one
                    stx       <readpos        ; save the read position
                    stb       <byte           ; make it the current byte
                    lbsr      fcbline         ; show it as data
                    ldd       <address        ; get its address
                    addd      #1              ; move to the next byte
                    std       <address        ; save the new address
                    ldx       <readpos        ; recover the read position
                    dec       <readcnt        ; count the byte
                    bne       endit022        ; loop until all are shown

* write the closing lines: emod with the three check bytes, the eom
* equate, a label equate if the end address is referenced, and end.
* They are left out for data typed on the command line and for a
* manual start and end range
endit024            tst       <z.opt          ; see if the data came from the command line
                    lbne      clrexit         ; branch if so as there is no module end to show
                    tst       <s.opt          ; see if only a range was wanted
                    lbne      endit032        ; branch if so to skip the end of module lines
                    clr       <readclr        ; let the read buffer be reset again
                    lbsr      clrline         ; start a new line
                    lbsr      adrmove         ; show the address of the check bytes
                    ldx       #$ffff          ; use the highest address
                    stx       <modend         ; let the check bytes be read
                    lbsr      getbyte         ; read the first check byte
                    lbsr      getbyte         ; read the second
                    lbsr      getbyte         ; read the third
                    leay      line170,pcr     ; point at the emod line
                    ldb       #ln170sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      adrmove         ; show the address of the module end
                    leay      line180,pcr     ; point at the eom line
                    ldb       #ln180sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      moveadr         ; add a label if this address is referenced
                    leax      holdline,u      ; point at the label field
                    lda       ,x              ; get its first character
                    cmpa      #C$SPAC         ; see if a label was added
                    beq       endit030        ; branch if not
                    leay      line190,pcr     ; point at the equate text
                    ldb       #ln190sz        ; its length
                    lbsr      mergline        ; add it after the label
                    lbsr      writline        ; write it out
endit030            lbsr      clrline         ; start a new line
                    leay      line181,pcr     ; point at the end line
                    ldb       #ln181sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
endit032            bsr       close           ; close the input file

* debugging aid: list every collected label address as a comment, then
* the number of entries in the label table
                    ifeq      testing-1       ; only when testing is turned on
                    lbsr      clrline         ; start a new line
                    lda       #C$SPAC         ; use a space
                    lbsr      movechar        ; add it to the line
                    lbsr      writline        ; write a blank line
                    leay      labeltab,u      ; point at the label table
endit040            ldd       ,y++            ; get the next label address
                    pshs      y               ; save the table position
                    lda       #'*             ; start a comment line
                    lbsr      movechar        ; add the star
                    lda       #C$SPAC         ; follow it with a space
                    lbsr      movechar        ; add it to the line
                    lbsr      merghex2        ; add the label address
                    lbsr      writline        ; write the line out
                    puls      y               ; recover the table position
                    cmpy      <labladr        ; see if that is the end of the table
                    bls       endit040        ; loop if not
                    leay      line230,pcr     ; point at the symbol table size message
                    ldb       #ln230sz        ; its length
                    lbsr      mergline        ; add it to the line
                    ldd       <labladr        ; get the end of the table
                    leax      labeltab,u      ; point at the start of the table
                    stx       <labladr        ; save it for the subtraction
                    subd      <labladr        ; work out the size in bytes
                    lsra                      ; halve it to count the entries
                    rorb                      ; finish the halving
                    lbsr      merghex2        ; add the number of entries
                    lbsr      writline        ; write the line out
                    endc

* a module in memory was linked once in each pass, so release it twice
                    tst       <diskio         ; see if the module was read from a file
                    lbne      clrexit         ; exit if so as nothing is linked
                    lda       #2              ; one link was made in each pass
                    sta       <byte           ; use it to count the links

* release the module at modadr as many times as byte says, then exit
unlink              ldu       <modadr         ; point at the linked module
                    os9       F$UnLink        ; release one link to it
                    lbcs      exit            ; exit with the error if that failed
                    dec       <byte           ; count the link released
                    bne       unlink          ; loop until all are released
                    lbra      clrexit         ; exit without an error

* close the input file if the module is being read from one
close               tst       <diskio         ; see if the module is read from a file
                    beq       close010        ; branch if not
                    lda       <path           ; get the path number of the file
                    os9       I$Close         ; close the file
                    lbcs      exit            ; exit with the error if that failed
close010            rts                       ; return to the caller

                    pag                       ; start a new listing page

* device descriptor. Show the rest of the header, then the
* initialization table with a description beside each value, then the
* names. mgradr and drvadr get the offsets of the file manager and
* driver names and initsize the address where the table ends
descrhdr            lbsr      getbyte2        ; fetch the offset of the file manager name
                    std       <mgradr         ; save it
                    lbsr      getbyte2        ; fetch the offset of the driver name
                    std       <drvadr         ; save it
                    lbsr      clrline         ; start a new line
                    lbsr      getbyte         ; fetch the mode byte
                    lbsr      fcbline         ; show it as data
                    leay      line340,pcr     ; point at the mode byte text
                    ldb       #ln340sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      getbyte         ; fetch the extended controller address
                    lbsr      fcbline         ; show it as data
                    leay      line350,pcr     ; point at the extended address text
                    ldb       #ln350sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      getbyte2        ; fetch the physical controller address
                    lbsr      fdbline         ; show it as a word
                    leay      line360,pcr     ; point at the physical address text
                    ldb       #ln360sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      getbyte         ; fetch the length of the initialization table
                    lbsr      moveadr         ; add a label if this address is referenced
                    clra                      ; clear the high byte of the length
                    ldb       <byte           ; get the table length
                    addd      <address        ; add the address of the length byte
                    addd      #1              ; the table starts on the next byte
                    std       <initsize       ; save the address where the table ends
                    leay      line380,pcr     ; point at the table length text
                    ldb       #ln380sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbsr      getbyte         ; fetch the device type
                    stb       <desctype       ; save it
                    lbsr      fcbline         ; show it as data
                    leay      line390,pcr     ; point at the device type text
                    ldb       #ln390sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out

* choose the list of field descriptions: the disk list for a random
* block device and the character device list for every other type
                    leax      scfprint,pcr    ; point at the character device field list
                    stx       <printadr       ; use it unless this is a disk
                    lda       <desctype       ; get the device type
                    cmpa      #DT.RBF         ; see if it is a random block device
                    bne       getdescr        ; branch if not
                    leax      rbfprint,pcr    ; point at the disk field list
                    stx       <printadr       ; use that one instead

* show the next field. Each list entry is a size code and a text that
* ends in a carriage return. Code 1 is a byte, 2 a word, and 3 the
* copy of the descriptor name address, which has no text. The start of
* the text stays on the stack until the text is added
getdescr            ldx       <printadr       ; get the position in the field list
                    lda       ,x+             ; get the size code of this field
                    pshs      x               ; save the start of the field text
                    cmpa      #'2             ; see if the field is a word
                    lbeq      descr2          ; branch if so
                    cmpa      #'3             ; see if it is the copy of the name address
                    lbeq      descr3          ; branch if so
                    lbsr      getbyte         ; fetch the field byte
                    ldd       <address        ; get its address
                    cmpd      <initsize       ; see if the initialization table ends here
                    bne       desc010         ; branch if not
                    lbsr      clrline         ; start a new line
                    lbsr      adrmove         ; show the address
                    leay      line400,pcr     ; point at the initsize equate
                    ldb       #ln400sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out

* see if one of the three names starts at this byte. If so write its
* equate and then the name as an fcs line, and look again at the byte
* after it. Once a name has been seen every other byte is described as
* unknown
desc010             ldd       <address        ; get the current address
                    cmpd      <nameadr        ; see if the module name starts here
                    bne       desc015         ; branch if not
                    leay      line100,pcr     ; point at the name equate
                    ldb       #ln100sz        ; its length
                    leax      holdname,u      ; point at the module name buffer
                    bra       desc030         ; go and show the name

desc015             cmpd      <mgradr         ; see if the file manager name starts here
                    bne       desc020         ; branch if not
                    leay      line410,pcr     ; point at the mgrnam equate
                    ldb       #ln410sz        ; its length
                    leax      namehold,u      ; point at the spare name buffer
                    bra       desc030         ; go and show the name

desc020             cmpd      <drvadr         ; see if the driver name starts here
                    bne       desc040         ; branch if not
                    leay      line420,pcr     ; point at the drvnam equate
                    ldb       #ln420sz        ; its length
                    leax      namehold,u      ; point at the spare name buffer
desc030             pshs      x               ; save the buffer for the name
                    pshs      b               ; save the length of the equate
                    leax      holdobj,u       ; point at the object code column
                    ldd       #$2020          ; use two spaces
                    std       ,x++            ; blank the first two characters
                    std       ,x++            ; blank the next two
                    std       ,x++            ; blank two more
                    std       ,x++            ; blank the last two
                    puls      b               ; recover the length of the equate
                    lbsr      mergline        ; add the equate to the line
                    lbsr      adrmove         ; show the address
                    lbsr      writline        ; write the line out
                    puls      y               ; point at the buffer for the name
                    lbsr      movename        ; show the name as an fcs line
                    lbsr      getbyte         ; fetch the byte after the name
                    puls      x               ; drop the field text pointer
                    leax      scfpend,pcr     ; point at the last field in the list
                    leax      1,x             ; skip its size code
                    pshs      x               ; make it the text for the byte just read
                    stx       <printadr       ; save it as the list position
                    bra       desc010         ; see if another name starts here

desc040             lbsr      fcbline         ; show the byte as data
                    bra       mergdesc        ; go and add the field text

* a two byte field shown as an fdb
descr2              lbsr      getbyte2        ; fetch the field word
                    lbsr      fdbline         ; show it as a word
                    bra       mergdesc        ; go and add the field text

* the copy of the descriptor name address, always written as a
* reference to name
descr3              stx       <printadr       ; skip the size code as this field has no text
                    lbsr      getbyte2        ; fetch the copy of the name address
                    lbsr      moveadr         ; add a label if this address is referenced
                    leay      line430,pcr     ; point at the line for the name address
                    ldb       #ln430sz        ; its length
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write it out
                    lbra      getdescr        ; go on to the next field

* add the description at the top of the stack to the line, write it,
* and move to the next field. A description that ends in a question
* mark is the last in its list and is used again for every byte that
* follows
mergdesc            clrb                      ; start the text length at zero
                    puls      x               ; get the start of the field text
                    pshs      x               ; keep it for the copy
desc050             lda       ,x+             ; get the next character of the text
                    cmpa      #C$CR           ; see if that is the end of the text
                    beq       desc060         ; branch if so
                    incb                      ; count the character
                    bra       desc050         ; loop until the end is found

desc060             stx       <printadr       ; the next field follows the carriage return
                    lda       ,--x            ; get the last character of the text
                    cmpa      #'?             ; see if this is the unknown field
                    bne       desc070         ; branch if not
                    leax      -1,x            ; step back to its size code
                    stx       <printadr       ; use it again for the next byte
desc070             puls      y               ; point at the field text
                    lbsr      mergline        ; add it to the line
                    lbsr      writline        ; write the line out
                    lbra      getdescr        ; go on to the next field

* convert hexadecimal text to bytes, stored over the text itself. X
* points at the text. On exit X is unchanged and Y has the number of
* bytes. Spaces and commas between bytes are skipped and any other
* character that is not a digit ends the conversion
u$hexin             pshs      a,b             ; save the registers of the caller
                    pshs      x               ; save the start of the text
                    leay      ,x              ; read from where the bytes will be stored
hexin010            bsr       hexin030        ; convert the next pair of digits
                    bcs       hexin020        ; branch if there are no more
                    stb       ,x+             ; store the byte over the text
                    bra       hexin010        ; loop until the digits run out

hexin020            tfr       x,d             ; get the end of the converted bytes
                    subd      ,s              ; work out how many there are
                    tfr       d,y             ; return the count in Y
                    puls      x               ; recover the start of the bytes
                    puls      a,b,pc          ; recover the registers and return

* convert one or two digits at Y to a byte in B. A digit on its own is
* taken as the whole byte. Carry is set if there is no digit;
* otherwise Y ends past the digits
hexin030            ldb       ,y+             ; get the next character
                    cmpb      #',             ; see if it is a comma
                    beq       hexin030        ; skip it if so
hexin050            cmpb      #C$SPAC         ; see if it is a space
                    beq       hexin030        ; skip it if so
                    leay      -$01,y          ; step back to the character
                    bsr       hexin080        ; convert the first digit
                    bcs       hexin070        ; branch if it is not a digit
                    pshs      b               ; save the first digit
                    bsr       hexin080        ; convert the second digit
                    bcs       hexin060        ; branch if there is only one digit
                    asl       ,s              ; move the first digit to the high four bits
                    asl       ,s              ; the second of four shifts
                    asl       ,s              ; the third of four shifts
                    asl       ,s              ; the last of four shifts
                    addb      ,s              ; put the second digit in the low four bits
                    stb       ,s              ; save the finished byte
hexin060            clrb                      ; clear carry to show a byte was found
                    puls      b               ; recover the byte
hexin070            rts                       ; return to the caller

* convert the hexadecimal digit at Y, in either case, to its value in
* B and step past it. Carry is set and Y left alone if it is not a
* digit
hexin080            ldb       ,y              ; get the character
                    subb      #'0             ; take off the bias of the decimal digits
                    cmpb      #$09            ; see if it is a decimal digit
                    bls       hexin100        ; branch if so
                    cmpb      #'a-'0          ; see if it could be lowercase
                    blo       hexin090        ; branch if not
                    subb      #'a-'A          ; make it uppercase
hexin090            subb      #'A-'0-10       ; bring A down to ten
                    cmpb      #$0F            ; see if it is above F
                    bhi       hexin110        ; branch if so
                    cmpb      #$0A            ; see if it is below A
                    bcs       hexin110        ; branch if so
hexin100            andcc     #^Carry         ; clear carry to show a digit was found
                    leay      $01,y           ; step past the digit
                    rts                       ; return to the caller

hexin110            comb                      ; set carry to show it is not a digit
                    rts                       ; return to the caller

* convert the word in D to four upper case hexadecimal digits at
* hexstrng. Y is kept, A and B are lost. The word is also left in
* dsave, which the indexed operand code reads back later. gethx010
* converts the byte in A to two digits at Y, and gethx020 the digit in
* A to one
gethex              std       <dsave          ; keep the value for the operand code
                    pshs      y               ; save the caller output pointer
                    leay      hexstrng,u      ; point at the hexadecimal text
                    pshs      b               ; keep the low byte
                    bsr       gethx010        ; convert the high byte first
                    puls      a               ; recover the low byte
                    bsr       gethx010        ; convert that too
                    puls      y,pc            ; restore the pointer and return

gethx010            pshs      a               ; keep the whole byte
                    lsra                      ; bring the high digit down
                    lsra                      ; by one bit
                    lsra                      ; by another
                    lsra                      ; until it fills the low four bits
                    bsr       gethx020        ; write the high digit
                    puls      a               ; recover the byte
                    anda      #$0f            ; keep only the low digit
                    bsr       gethx020        ; write the low digit
                    rts                       ; return to the caller

gethx020            adda      #'0             ; make it a decimal digit
                    cmpa      #$3a            ; is it past nine
                    blt       gethx030        ; branch if not
                    adda      #$07            ; move up to the letters A to F
gethx030            sta       ,y+             ; store the digit
                    rts                       ; return to the caller

* convert the word in D to five decimal digits at Y, with leading
* zeros. Y ends past the text and X is kept. Each digit is found by
* repeated subtraction of its power of ten
getdec              pshs      x               ; save the caller X
                    ldx       #10000          ; count the ten thousands
                    bsr       getdc010        ; write that digit
                    ldx       #01000          ; count the thousands
                    bsr       getdc010        ; write that digit
                    ldx       #00100          ; count the hundreds
                    bsr       getdc010        ; write that digit
                    ldx       #00010          ; count the tens
                    bsr       getdc010        ; write that digit
                    stb       <counter        ; what is left is the units
                    bsr       getdc030        ; write the last digit
                    puls      x,pc            ; restore X and return

* write one decimal digit at Y: how many times the power of ten in X
* goes into D. The remainder is left in D. getdc030 writes the digit
* already in counter
getdc010            stx       <countdec       ; keep the power of ten
                    clr       <counter        ; start the digit at zero
getdc020            cmpd      <countdec       ; is there another one in the value
                    blo       getdc030        ; branch if not
                    subd      <countdec       ; take one away
                    inc       <counter        ; and count it in the digit
                    bra       getdc020        ; try again

getdc030            pshs      b               ; save the low byte of the remainder
                    ldb       <counter        ; get the digit
                    addb      #'0             ; make it a character
                    stb       ,y+             ; add it to the text
                    puls      b,pc            ; restore the remainder and return

* read the next two bytes of the module into D, high byte first
getbyte2            bsr       getbyte         ; read the high byte
                    tfr       b,a             ; move it into place
                    bsr       getbyte         ; read the low byte which leaves A alone
                    rts                       ; return with the word in D

* add the byte in B to the output line as two hexadecimal digits, the
* last two characters of hexstrng
merghex             equ       *               ; add the byte in B as two digits
                    clra                      ; the high digits are not wanted
                    bsr       gethex          ; convert it to four digits
                    leay      hexstrng,u      ; point at the hexadecimal text
                    leay      2,y             ; skip the two leading zeros
                    ldb       #2              ; two characters to add
                    lbsr      mergline        ; add them to the output line
                    rts                       ; return to the caller

* add the word in D to the output line as four hexadecimal digits
merghex2            bsr       gethex          ; convert the word to four digits
                    leay      hexstrng,u      ; point at the hexadecimal text
                    ldb       #4              ; four characters to add
                    lbsr      mergline        ; add them to the output line
                    rts                       ; return to the caller

* add the word in D to the output line in decimal without leading
* zeros. Zero prints as a single digit
mergdec             pshs      a,b             ; save the value
                    leay      decstrng,u      ; point at the decimal text
                    lda       #'0             ; start with a zero digit
                    sta       ,y              ; in case that is the whole answer
                    puls      a,b             ; recover the value
                    cmpd      #0              ; is the value zero
                    bne       mergd010        ; branch if not
                    ldb       #1              ; one character is enough
                    lbra      mergline        ; add the single zero and return

mergd010            bsr       getdec          ; convert it to five digits
                    leay      decstrng,u      ; go back to the first digit
                    ldb       #6              ; one more than the number of digits
chkdecln            decb                      ; one less digit to print
                    lda       ,y+             ; get the next digit
                    cmpa      #'0             ; is it a leading zero
                    beq       chkdecln        ; skip it if so
                    leay      -1,y            ; step back to the first digit wanted
                    lbra      mergline        ; add the rest to the line and return

* read the next byte of the module into B, and leave it in byte as
* well. The current address moves up by one, the byte is added to the
* object code column and it is held in readbuff until the line is
* printed. The registers other than B are kept. At the check bytes
* that end the module, or on any read error, it does not return: it
* goes to endit, which resets the stack
getbyte             pshs      x,y,a           ; save the caller registers
                    ldx       <address        ; get the address of the last byte read
                    leax      1,x             ; move on to the next one
                    stx       <address        ; make that the current address
                    leax      3,x             ; allow for the three check bytes at the end
                    cmpx      <modend         ; has the module body run out
                    lbhs      endit           ; finish this pass if so
                    tst       <diskio         ; is the module coming from disk
                    bne       getdisk         ; branch if so

* the module is in memory. The pointer is moved after the byte is
* read, which keeps this in step with reading from disk
                    ldx       <crntadr        ; point at the next byte in memory
                    ldb       ,x+             ; get it and step past it
                    stx       <crntadr        ; save the pointer for next time
                    stb       <byte           ; keep the byte
                    bra       gotbyte         ; go and record it

* the module is on disk, so read one byte from its path
getdisk             leax      byte,u          ; point at the byte variable
                    ldy       #1              ; one byte to read
                    lda       <path           ; get the module file path
                    os9       I$Read          ; read the next byte
                    lbcs      endit           ; treat any error as the end of the module
                    ldb       <byte           ; get the byte just read
gotbyte             lda       <byte           ; the converter wants it in A
                    bsr       moveobj         ; add it to the object code column
                    ldb       <byte           ; get the byte for the caller
                    ldx       <readpos        ; point past the bytes held for this line
                    stb       ,x+             ; hold this one as well
                    stx       <readpos        ; save the new position
                    inc       <readcnt        ; count it
                    puls      x,y,a,pc        ; restore the registers and return the byte in B

* convert the byte in A to hexadecimal and add it to the object code
* column. B, X and Y are kept. Only the first four bytes of a line are
* shown
moveobj             pshs      x,y,b           ; save the caller registers
                    ldb       <objcnt         ; get the number of bytes shown so far
                    cmpb      #4              ; is the column full at four
                    bhs       moverts         ; leave this one out if so
                    inc       <objcnt         ; count this byte
                    lbsr      gethex          ; convert it to hexadecimal
                    ldx       <objadr         ; point at the end of the object code
                    leay      hexstrng,u      ; the first two digits are the byte
                    lda       ,y+             ; get the high digit
                    lbsr      getupc          ; pass it through the case filter
                    sta       ,x+             ; add it to the column
                    lda       ,y              ; get the low digit
                    lbsr      getupc          ; pass it through the case filter
                    sta       ,x+             ; add it to the column
                    stx       <objadr         ; save the new end of the column
moverts             puls      x,y,b,pc        ; restore the registers and return

* clear the 40 character hold string at Y and make it the current
* line, so that text can be added to it. X, B and Y are kept
clrhld              sty       <lineadr        ; make this string the current line
                    pshs      x,b             ; save the caller registers
                    tfr       y,x             ; it is also the place to clear
                    leay      line040,pcr     ; point at the spaces
                    ldb       #40             ; the hold strings are 40 characters long
                    bsr       merge           ; fill the string with spaces
                    ldy       <lineadr        ; give the caller the string pointer back
                    puls      x,b,pc          ; restore the registers and return

* clear every part of the output line, which is the line number,
* address, object code and source text, and set the pointers back to
* the start of the last two. All registers are kept
clrline             pshs      x,y,a,b         ; save the caller registers
                    leax      holdline,u      ; point at the source text column
                    stx       <lineadr        ; the next text goes there
                    leax      holdobj,u       ; point at the object code column
                    stx       <objadr         ; the next object byte goes there
                    leax      linenum,u       ; clear from the line number onwards
                    clr       <objcnt         ; no object bytes are shown yet
                    leay      line040,pcr     ; point at the spaces
                    ldb       #80             ; the length of the whole output line
                    bsr       merge           ; fill it with spaces
                    puls      x,y,a,b,pc      ; restore the registers and return

* add the B characters at Y to the end of the current line. X, Y and B
* are changed
mergline            ldx       <lineadr        ; point at the end of the current line
                    bsr       merge           ; add the string
                    stx       <lineadr        ; save the new end of the line
                    rts                       ; return to the caller

* copy B characters from Y to X. X and Y end past the text, B ends as
* zero and A is kept
merge               pshs      a               ; save the caller A
merge010            lda       ,y+             ; get the next character
                    sta       ,x+             ; copy it
                    decb                      ; count it
                    bne       merge010        ; loop until all are copied
                    puls      a,pc            ; restore A and return

* end the current line with a carriage return, write it to standard
* output and clear it. Nothing is written on the first pass. The line
* starts at the line number with the o option, and at the source text
* without it. The bytes held for the line are dropped, unless readclr
* says that the held bytes are themselves being printed
writline            pshs      x,y             ; save the caller registers
                    tst       <pass           ; is this the first pass
                    beq       wrtln010        ; print nothing if so
                    ldd       <numline        ; get the last line number
                    addd      #1              ; move on to the next
                    std       <numline        ; save it
                    leay      linenum,u       ; point at the line number column
                    lbsr      getdec          ; write the number as five digits
                    ldx       <lineadr        ; point at the end of the line
                    lda       #C$CR           ; get a carriage return
                    sta       ,x+             ; end the line with it
                    tfr       x,d             ; copy the end address for the length
                    leax      linenum,u       ; start from the line number column
                    tst       <o.opt          ; is the full listing wanted
                    bne       wrtln005        ; branch if so
                    leax      holdline,u      ; else start from the source text
wrtln005            stx       <temp           ; keep the start address
                    subd      <temp           ; work out the length
                    tfr       d,y             ; the write call wants it in Y
                    lbsr      send            ; write the line
wrtln010            bsr       clrline         ; start a fresh line
                    tst       <readclr        ; are held bytes being printed at the end
                    bne       wrtln020        ; leave the held bytes alone if so
                    leax      readbuff,u      ; point at the held bytes buffer
                    stx       <readpos        ; start filling it from the beginning
                    clr       <readcnt        ; no bytes are held now
wrtln020            puls      x,y,pc          ; restore the registers and return

* write the current address into the address column of the output
* line. X is kept
adrmove             pshs      x               ; save the caller X
                    ldd       <address        ; get the current address
                    lbsr      gethex          ; convert it to four digits
                    leax      hexstrng,u      ; point at those digits
                    leay      holdadr,u       ; point at the address column
                    ldb       #4              ; four digits to copy
adrmv010            lda       ,x+             ; get the next digit
                    lbsr      getupc          ; pass it through the case filter
                    sta       ,y+             ; put it in the column
                    decb                      ; count it
                    bne       adrmv010        ; loop until all four are copied
                    puls      x,pc            ; restore X and return

* fill the label column, nine characters wide. On the second pass the
* address column is filled too, and an address found in the label
* table gets its label, an L and four digits. Otherwise the column is
* left as spaces
moveadr             tst       <pass           ; is this the first pass
                    beq       mvadr020        ; only leave a gap if so
                    bsr       adrmove         ; show the address in its column
                    leay      labeltab,u      ; point at the label table
                    ldd       <address        ; get the address to look for
mvadr010            cmpy      <labladr        ; is this the end of the table
                    beq       mvadr020        ; no label is needed if so
                    cmpd      ,y              ; is this address in the table
                    beq       mvadr030        ; branch if so
                    leay      2,y             ; step to the next entry
                    bra       mvadr010        ; try that one

mvadr020            leay      line040,pcr     ; point at the spaces
                    ldb       #9              ; the width of the label column
                    lbsr      mergline        ; leave the column empty
                    rts                       ; return to the caller

mvadr030            lda       #'L             ; labels start with this letter
                    bsr       movechar        ; add it to the line
                    ldd       <address        ; the address is the rest of the name
                    lbsr      merghex2        ; add it as four digits
                    leay      line040,pcr     ; point at the spaces
                    ldb       #4              ; enough to fill the label column
                    lbsr      mergline        ; add them to the line
                    rts                       ; return to the caller

* each of these adds one fixed character to the output line
mvchr001            lda       #'[             ; get an opening bracket
                    bra       movechar        ; add it to the line

mvchr002            lda       #']             ; get a closing bracket
                    bra       movechar        ; add it to the line

mvchr003            lda       #',             ; get a comma
                    bra       movechar        ; add it to the line

mvchr004            lda       #'#             ; get the immediate sign
                    bra       movechar        ; add it to the line

mvchr005            lda       #'$             ; get the hexadecimal sign
                    bra       movechar        ; add it to the line

mvchr006            lda       #'<             ; get the direct page sign
                    bra       movechar        ; add it to the line

mvchr007            lda       #'>             ; get the extended address sign
                    bra       movechar        ; add it to the line

mvchr008            lda       #'+             ; get a plus sign
                    bra       movechar        ; add it to the line

mvchr009            lda       #'-             ; get a minus sign
                    bra       movechar        ; add it to the line

mvchr010            lda       #'?             ; get a question mark and fall through

* add the character in A to the end of the current line. X is left at
* the new end
movechar            ldx       <lineadr        ; point at the end of the line
                    sta       ,x+             ; add the character
                    stx       <lineadr        ; save the new end of the line
                    rts                       ; return to the caller

* read a module name and print it as a string directive. byte holds
* its first character and Y points at the place to save the name,
* which is ended with a carriage return there. The last character of
* the name has its high bit set
movename            pshs      y               ; save the place for the name
                    lbsr      clrline         ; start a fresh line
                    bsr       moveadr         ; show the address and any label
                    leay      line060,pcr     ; point at the string directive text
                    ldb       #ln060sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    ldb       <byte           ; get the first character of the name
                    tfr       b,a             ; the converter wants it in A
                    lbsr      moveobj         ; show it as object code
                    puls      y               ; recover the place for the name
getnm010            cmpb      #$80            ; is this the last character
                    bhs       getnm020        ; branch if its high bit is set
                    stb       ,y+             ; save the character
                    tfr       b,a             ; copy it for the line
                    bsr       movechar        ; add it to the line
                    lbsr      getbyte         ; read the next character
                    bra       getnm010        ; go and check it

getnm020            subb      #$80            ; clear the high bit
                    stb       ,y+             ; save the last character
                    tfr       b,a             ; copy it for the line
                    bsr       movechar        ; add it to the line
                    ldb       #C$CR           ; get a carriage return
                    stb       ,y              ; end the saved name with it
                    lda       #'/             ; get the closing delimiter
                    bsr       movechar        ; add it to the line
                    lbsr      writline        ; print the line
                    rts                       ; return to the caller

* print the byte in byte as a byte directive, with its character as a
* comment if it has one. For a device descriptor the line is left open
* so that the caller can add a description
fcbline             lbsr      clrline         ; start a fresh line
                    lbsr      moveadr         ; show the address and any label
                    leay      line090,pcr     ; point at the byte directive text
                    ldb       #ln090sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    ldb       <byte           ; get the byte
                    lbsr      merghex         ; add it as two digits
                    leay      hexstrng,u      ; point at the hexadecimal text again
                    leay      2,y             ; skip to the last two digits
                    pshs      x               ; save the end of line pointer

                    ldx       <objadr         ; point at the object code column
                    lda       ,y+             ; get the high digit
                    sta       ,x+             ; show it as object code
                    lda       ,y              ; get the low digit
                    sta       ,x+             ; show it as object code
                    stx       <objadr         ; save the new end of the column
                    puls      x               ; restore the end of line pointer
                    lda       #C$SPAC         ; get a space
                    lbsr      movechar        ; put it after the operand
                    tst       <descript       ; is this a device descriptor
                    bne       fcbl030         ; let the caller finish the line if so
                    lda       <byte           ; get the byte again
                    cmpa      #C$SPAC         ; is it a control character or space
                    bls       fcbl020         ; show no character if so
                    cmpa      #'z             ; is it a plain printable character
                    bls       fcbl010         ; branch if so
                    suba      #$80            ; try it without the high bit
                    cmpa      #C$SPAC         ; is that a control character or space
                    bls       fcbl020         ; show no character if so
                    cmpa      #'z             ; is it past the letters
                    bgt       fcbl020         ; show no character if so
fcbl010             lbsr      movechar        ; add the character as a comment
fcbl020             lbsr      writline        ; print the line
fcbl030             rts                       ; return to the caller

* start a line with the word in D as a word directive. The address
* shown is that of its first byte, one below the current address. The
* line is left open for the caller to finish
fdbline             pshs      d               ; save the word
                    lbsr      clrline         ; start a fresh line
                    ldd       <address        ; get the address of its second byte
                    pshs      d               ; save it
                    subd      #1              ; step back to its first byte
                    std       <address        ; use that for the label and address columns
                    lbsr      moveadr         ; show the address and any label
                    puls      d               ; recover the real address
                    std       <address        ; put it back
                    leay      line370,pcr     ; point at the word directive text
                    ldb       #ln370sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    puls      d               ; recover the word
                    lbsr      merghex2        ; add it as four digits
                    leay      hexstrng,u      ; point at those digits again
                    ldb       #4              ; four digits although nothing uses the count
                    pshs      x               ; save the end of line pointer
                    ldx       <objadr         ; point at the object code column
                    ldd       ,y++            ; get the first two digits
                    std       ,x++            ; show them as object code
                    ldd       ,y++            ; get the last two digits
                    std       ,x++            ; show them as object code
                    stx       <objadr         ; save the new end of the column
                    puls      x               ; restore the end of line pointer
                    lda       #C$SPAC         ; get a space
                    lbsr      movechar        ; put it after the operand
                    rts                       ; return with the line still open

* meant to make a letter in A upper case. Characters up to and
* including the last small letter come back unchanged. The digits from
* gethex are upper case already
getupc              cmpa      #'z             ; is it no higher than the last small letter
                    bls       getup010        ; leave it alone if so
                    anda      #$df            ; clear the lower case bit
getup010            rts                       ; return to the caller

* on the second pass write the line at X, at most Y characters long,
* to standard output. Clear the output line on both passes
send                tst       <pass           ; is this the first pass
                    beq       send010         ; print nothing if so
                    lda       #1              ; standard output path
                    os9       I$WritLn        ; write the line
                    lbcs      exit            ; give up if that failed
send010             lbsr      clrline         ; start a fresh line
                    rts                       ; return to the caller

* find an opcode and add its name and a space to the output line. A
* holds the opcode. B is zero for a one byte opcode, $10 or $11 for
* the second byte after that prefix, or $3F when A is a system call
* code. The operand type is returned in B, except for a system call,
* and the last character of the name in A
getop               sta       <testbyte       ; save the opcode
                    tstb                      ; is there a prefix or system call code
                    bne       chkos9          ; branch if so
                    ldb       #6              ; each table entry is six bytes
                    mul                       ; work out the offset
                    leay      optable,pcr     ; point at the one byte opcode table
                    leay      d,y             ; point just before the entry

* add the name of the table entry at Y. The operand type is one byte
* in and the name follows it
getrest             leay      1,y             ; step to the operand type
                    lda       ,y+             ; get it and step to the name
                    tfr       a,b             ; copy it for the caller
                    pshs      b               ; save it as the result
                    ldb       #5              ; the names are five characters long
moveop              lda       ,y+             ; get the next character of the name
                    lbsr      movechar        ; add it to the line
                    decb                      ; count it
                    bne       moveop          ; loop until the whole name is copied
                    pshs      a               ; save the last character for the caller
                    lda       #C$SPAC         ; get a space
                    lbsr      movechar        ; put it after the name
                    puls      a               ; recover the last character
                    puls      b,pc            ; return the operand type in B

* add the name of a system call. The function calls and the input and
* output calls have a table each, with eight characters to a name and
* no gaps
chkos9              cmpb      #$3f            ; is it a system call
                    bne       chk10           ; branch if not
                    leay      line150,pcr     ; point at the system call mnemonic
                    ldb       #ln150sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    cmpa      #I$Attach       ; is it an input or output call
                    bhs       i$os9           ; branch if so
                    cmpa      #$54            ; is it past the last function call
                    bhs       bados9          ; branch if so
                    leay      os9f$tab,pcr    ; point at the function call names
                    bra       getos9          ; go and find the name

i$os9               cmpa      #I$ModDsc       ; is it past the last input or output call
                    bhi       bados9          ; branch if so
                    leay      os9i$tab,pcr    ; point at the input and output call names
                    suba      #I$Attach       ; number them from zero
                    bra       getos9          ; go and find the name

bados9              leay      bados9op,pcr    ; point at the unknown call name
                    clra                      ; it is the only entry there
getos9              ldb       #8              ; each name is eight characters long
                    mul                       ; work out the offset
                    leay      d,y             ; point at the name
                    pshs      b               ; balance the pull at the end of the copy
                    ldb       #8              ; eight characters to copy
                    bra       moveop          ; go and copy them

* search a prefix table for the opcode in A. Each entry is the opcode,
* the operand type and a five character name. A zero opcode ends the
* table, and that last entry serves for any opcode not found
chk10               sta       <testbyte       ; save the second opcode byte
                    cmpb      #$10            ; is it the first prefix
                    beq       load10          ; branch if so
                    cmpb      #$11            ; is it the second prefix
                    beq       load11          ; branch if so
                    clr       <testbyte       ; match nothing for any other code
load11              leay      get11tab,pcr    ; point at the second prefix table
                    bra       loop10          ; go and search it

load10              leay      get10tab,pcr    ; point at the first prefix table
loop10              lda       ,y              ; get the opcode of this entry
                    tsta                      ; is it the end of the table
                    beq       getrest         ; use the unknown entry there if so
                    cmpa      <testbyte       ; is it the opcode wanted
                    beq       getrest         ; branch if so
                    leay      7,y             ; step to the next entry
                    bra       loop10          ; try that one

* the module could be neither linked nor loaded, so print a message
* and leave
nolink              lbsr      clrline         ; start a fresh line
                    leay      line200,pcr     ; point at the link error message
                    ldb       #ln200sz        ; get its length
                    lbsr      mergline        ; add it to the line
                    ldy       <xreghold       ; point at the module name typed
                    ldb       #$20            ; copy 32 characters even if the name is shorter
                    lbsr      mergline        ; add them to the line
                    lda       #C$CR           ; get a carriage return
                    lbsr      movechar        ; end the line with it
                    leax      holdline,u      ; point at the start of the message
                    ldy       #80             ; the most to write

* write the message at X, at most Y characters long, to standard error
* and leave with no error status. clrexit leaves with no error, and
* exit with the status in B
prterror            lda       #2              ; standard error path
                    os9       I$WritLn        ; write the message
clrexit             clrb                      ; report no error
exit                os9       F$Exit          ; leave with the status in B

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
