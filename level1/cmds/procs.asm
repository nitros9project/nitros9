********************************************************************
* Procs - Show processes
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   9      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*  10      2003/01/14  Boisy G. Pitre
* Now uses -e instead of e.

                    nam       Procs
                    ttl       program module

* Disassembled 02/04/05 13:22:14 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       10

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. The table of processes is built down from PsBuf, with
* 9 bytes for each. They are the process number, its standard input
* path, its pages of memory, its priority, its state, the address of
* its module and its user number, where the last two have two bytes
* each. The state is 1 for active, 2 for waiting and 3 for sleeping. A
* module address of zero ends the table
narrow              rmb       1               ; not zero for a screen of less than 50 columns
eflag               rmb       1               ; not zero to show the processes of all users
aproc               rmb       2               ; the first process in the active queue
wproc               rmb       2               ; the first process in the waiting queue
sproc               rmb       2               ; the first process in the sleeping queue
myuid               rmb       2               ; the user number of this process
numflag             rmb       1               ; not zero after the first digit that is not a zero
bufptr              rmb       2               ; where the next character of the line goes
buffer              rmb       87              ; the line to write
linespare           rmb       132             ; more room for the line
proctab             rmb       2156            ; the table of processes
PsBuf               rmb       450             ; the end of that table and then the stack
size                equ       .               ; the size of the data area

name                fcs       /Procs/         ; the module name
                    fcb       edition         ; the edition number

* the headings and states for a narrow screen and then for a wide one
HdrSh               fcb       C$LF            ; start with an empty line
                    fcc       "Usr #  id pty sta mem pri mod" ; the heading
                    fcb       C$CR            ; end of the line
DshSh               fcs       "----- --- --- --- --- -------" ; the line below it
ActSh               fcs       " act "         ; the process is in the active queue
WaiSh               fcs       " wai "         ; the process waits for a child to end
SleSh               fcs       " sle "         ; the process sleeps
HdrLo               fcb       C$LF            ; start with an empty line
                    fcc       "Usr #  id pty  state   mem primary module" ; the heading
                    fcb       C$CR            ; end of the line
DshLo               fcs       "----- --- --- -------- --- --------------" ; the line below it
ActLo               fcs       "  active  "    ; the process is in the active queue
WaiLo               fcs       "  waiting "    ; the process waits for a child to end
SleLo               fcs       " sleeping "    ; the process sleeps

* the start of the program. X points at the parameters
start               clr       <eflag          ; show only the processes of this user
                    clr       <narrow         ; use the wide lines
                    pshs      y,x,b,a         ; save the registers
                    lda       #1              ; ask the device of standard output
                    ldb       #SS.ScSiz       ; for the size of its screen
                    os9       I$GetStt        ; get it
                    bcc       CheckWidth      ; branch if that worked
                    cmpb      #E$UnkSvc       ; is the size just not known
                    beq       WidthDone       ; branch if so to use the wide lines
                    puls      y,x,b,a         ; restore the registers and so lose the error code
                    lbra      Exit            ; leave the program

CheckWidth          cmpx      #50             ; is there room for the wide lines
                    bge       WidthDone       ; branch if so
                    inc       <narrow         ; use the narrow lines
WidthDone           puls      y,x,b,a         ; restore the registers

* the only option is -e in either case, which shows the processes of
* all users. It must come first
                    ldd       ,x+             ; get the first two characters
                    andb      #$DF            ; make the letter upper case
                    cmpd      #'-*256+'E      ; is it the option
                    bne       GetQueues       ; branch if not
                    inc       <eflag          ; show all the processes

* copy what is needed from the process descriptors. No interrupt may
* change the queues in that time. This reads the memory of the system,
* which a program can do only on Level 1
GetQueues           leax      buffer,u        ; point at the line buffer
                    stx       <bufptr         ; the line is empty
                    orcc      #IntMasks       ; no interrupts from here
                    ldx       >D.AProcQ       ; get the active queue
                    stx       <aproc          ; save it
                    ldx       >D.WProcQ       ; get the waiting queue
                    stx       <wproc          ; save it
                    ldx       >D.SProcQ       ; get the sleeping queue
                    stx       <sproc          ; save it
                    ldx       >D.Proc         ; point at the descriptor of this process
                    ldd       P$User,x        ; get its user number
                    std       <myuid          ; save it
                    pshs      u               ; save the start of the data area
                    leau      >PsBuf,u        ; build the table down from here
                    lda       #1              ; these are active
                    ldx       <aproc          ; point at the first one
                    lbsr      LoopP           ; put them in the table
                    lda       #2              ; these are waiting
                    ldx       <wproc          ; point at the first one
                    lbsr      LoopP           ; put them in the table
                    lda       #3              ; these are sleeping
                    ldx       <sproc          ; point at the first one
                    lbsr      LoopP           ; put them in the table
                    andcc     #^IntMasks      ; allow interrupts again
                    clra                      ; a module address
                    clrb                      ; of zero
                    pshu      b,a             ; ends the
                    pshu      b,a             ; table
                    puls      u               ; point at the data area again

* write the heading
                    tst       <narrow         ; is the screen narrow
                    beq       WideHdr         ; branch if not
                    leay      >HdrSh,pcr      ; point at the narrow heading
                    lbsr      WritY           ; put it in the line
                    lbsr      WrBuf           ; write the line
                    leay      >DshSh,pcr      ; point at the line below it
                    lbsr      WritY           ; put it in the line
                    lbsr      WrBuf           ; write the line
                    bra       ShowTab         ; show the processes

WideHdr             leay      >HdrLo,pcr      ; point at the wide heading
                    lbsr      WritY           ; put it in the line
                    lbsr      WrBuf           ; write the line
                    leay      >DshLo,pcr      ; point at the line below it
                    lbsr      WritY           ; put it in the line
                    lbsr      WrBuf           ; write the line

* show the processes, one to a line. X points at the entry in the
* table
ShowTab             leax      >PsBuf,u        ; start at the end of the table
NextW               leax      -$09,x          ; step down to the next entry
                    ldd       $05,x           ; get the address of its module
                    beq       Finish          ; branch if that was the last one
                    ldd       $07,x           ; get the user number
                    lbsr      WrWord          ; put it in the line
                    lbsr      WrSpc           ; put a space after it
                    ldb       ,x              ; get the process number
                    lbsr      WrByte          ; put it in the line
                    lbsr      WrSpc           ; put a space after it
                    ldb       $03,x           ; get the priority
                    lbsr      WrByte          ; put it in the line
                    lda       $04,x           ; get the state
                    tst       <narrow         ; is the screen narrow
                    beq       ActWide         ; branch if not
                    leay      >ActSh,pcr      ; point at the short word for active
                    bra       CheckAct        ; see if that is right

ActWide             leay      >ActLo,pcr      ; point at the long word for active
CheckAct            cmpa      #1              ; is the process active
                    beq       ShowState       ; branch if so
                    tst       <narrow         ; is the screen narrow
                    beq       WaiWide         ; branch if not
                    leay      >WaiSh,pcr      ; point at the short word for waiting
                    bra       CheckWai        ; see if that is right

WaiWide             leay      >WaiLo,pcr      ; point at the long word for waiting
CheckWai            cmpa      #2              ; is the process waiting
                    beq       ShowState       ; branch if so
                    tst       <narrow         ; is the screen narrow
                    beq       SleWide         ; branch if not
                    leay      >SleSh,pcr      ; point at the short word for sleeping
                    bra       ShowState       ; put it in the line

SleWide             leay      >SleLo,pcr      ; point at the long word for sleeping
ShowState           bsr       WritY           ; put the word in the line
                    ldb       $02,x           ; get the pages of memory
                    bsr       WrByte          ; put them in the line
                    bsr       WrSpc           ; put a space after them
                    ldy       $05,x           ; point at the module
                    ldd       M$Name,y        ; get the offset of its name
                    leay      d,y             ; point at the name
                    bsr       WritY           ; put it in the line
                    bsr       WrSpc           ; put a space after it
                    tst       <narrow         ; is the screen narrow
                    bne       EndLine         ; branch if so as there is no room for more
                    lda       #'<             ; show where the input comes from
                    bsr       WriCh           ; put that in the line
                    lda       $01,x           ; get the path of standard input
                    lbsr      FindPath        ; point at its path descriptor
                    bcs       EndLine         ; branch if there is none
                    ldy       PD.DEV,y        ; point at the entry in the device table
                    ldy       V$DESC,y        ; point at the device descriptor
                    ldd       M$Name,y        ; get the offset of its name
                    leay      d,y             ; point at the name
                    bsr       WritY           ; put it in the line
EndLine             bsr       WrBuf           ; write the line
                    lbra      NextW           ; show the next process

Finish              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* put the text at Y in the line. The top bit marks its last character.
* A heading has no such mark after its carriage return, so the line
* below it goes into the buffer as well, but WrBuf writes only as far
* as the carriage return
WritY               lda       ,y              ; get a character
                    anda      #$7F            ; drop the top bit
                    bsr       WriCh           ; put it in the line
                    lda       ,y+             ; get it again
                    bpl       WritY           ; branch if it was not the last one
                    rts                       ; return to the caller

* end the line, write it and start a new one. No more than 80
* characters are written
WrBuf               pshs      y,x,a           ; save the registers
                    lda       #C$CR           ; end the line
                    bsr       WriCh           ; put that in the line
                    leax      buffer,u        ; point at its start
                    stx       <bufptr         ; the next line starts there too
                    ldy       #80             ; write no more than this
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,a        ; restore the registers and return

* put the number in B in the line as three characters, with spaces for
* leading zeros. The hundreds are counted up until the number is below
* zero, and the tens down from there until it is not
WrByte              clr       <numflag        ; no digit has come yet
                    lda       #$FF            ; start one below zero
HundredsLoop        inca                      ; count a hundred
                    subb      #100            ; take it away
                    bcc       HundredsLoop    ; branch if there may be another
                    bsr       WrDigit         ; put the hundreds in the line
                    lda       #10             ; start with ten
TensLoop            deca                      ; count a ten down
                    addb      #10             ; give it back
                    bcc       TensLoop        ; branch if the number is still below zero
                    bsr       WrDigit         ; put the tens in the line
                    tfr       b,a             ; take the ones
                    adda      #'0             ; make a digit of them
                    bra       WriCh           ; put them in the line

* put the digit in A in the line, or a space if it is a leading zero
WrDigit             tsta                      ; is it a zero
                    beq       CheckLead       ; branch if so
                    sta       <numflag        ; remember that a digit has come
CheckLead           tst       <numflag        ; has a digit come
                    bne       WrAscii         ; branch if so

* put a space in the line. This value and the digit zero make a space
WrSpc               lda       #C$SPAC-'0      ; make a space of the next instruction
WrAscii             adda      #'0             ; make a character of it

* put the character in A in the line. The registers are kept
WriCh               pshs      x               ; save the register
                    ldx       <bufptr         ; get where it goes
                    sta       ,x+             ; put it there
                    stx       <bufptr         ; save where the next one goes
                    puls      pc,x            ; restore the register and return

* the powers of ten from 10000 to 1. The last byte ends the table
PowTable            fcb       $27,$10,$03,$e8,$00,$64,$00,$0a,$00,$01,$ff ; each of them has two bytes

* put the number in D in the line as five characters, with spaces for
* leading zeros. The high byte of Y counts up the digit from one below
* the character zero. Its low byte is a space before the first digit
* that is not a zero, and the character zero after it. The registers
* are kept
WrWord              pshs      x,y,a,b         ; save the registers
                    leax      <PowTable,pcr   ; point at the powers of ten
                    ldy       #$2F20          ; no digit has come yet
SubLoop             leay      >$0100,y        ; count one up in the digit
                    subd      ,x              ; take the power of ten away
                    bcc       SubLoop         ; branch if there may be another
                    addd      ,x++            ; give the last one back and point at the next power
                    pshs      b,a             ; save what is left
                    tfr       y,d             ; take the digit and the low byte
                    tst       ,x              ; was that the last power
                    bmi       LastDigit       ; branch if so
                    ldy       #$2F30          ; a digit has come
                    cmpd      #'0*256+C$SPAC  ; is this a leading zero
                    bne       PutDigit        ; branch if not
                    ldy       #$2F20          ; no digit has come yet
                    lda       #C$SPAC         ; show a space for it
PutDigit            bsr       WriCh           ; put it in the line
                    puls      b,a             ; get what is left
                    bra       SubLoop         ; get the next digit

LastDigit           bsr       WriCh           ; put it in the line even if it is a zero
                    leas      $02,s           ; drop what is left
                    puls      pc,y,x,b,a      ; restore the registers and return

* put the processes of a queue in the table. A is their state, X
* points at the first process and U at the table. On return U is below
* the new entries. D and Y are kept
LoopP               pshs      y,b,a           ; save the registers
                    leax      ,x              ; is there a process
                    beq       EndP            ; branch if not
NextP               ldd       P$User,x        ; get its user number
                    tst       <eflag          ; are all users to be shown
                    bne       AddEntry        ; branch if so
                    cmpd      <myuid          ; is it the user of this process
                    bne       ContP           ; branch if not to skip it
AddEntry            pshu      b,a             ; put the user number in the table
                    lda       P$Prior,x       ; get the priority
                    ldb       ,s              ; get the state from the stack
                    ldy       <P$PModul,x     ; get the address of the module
                    pshu      y,b,a           ; put these three in the table
                    lda       P$PagCnt,x      ; get the pages of memory
                    pshu      a               ; put them in the table
                    lda       P$ID,x          ; get the process number
                    ldb       <P$PATH,x       ; get the path of standard input
                    pshu      b,a             ; put these two in the table
ContP               ldx       P$Queue,x       ; point at the next process in the queue
                    bne       NextP           ; branch if there is one
EndP                puls      pc,y,b,a        ; restore the registers and return

* find the descriptor of the path in A. The table at D.PthDBT has the
* high byte of the address of each page, and a page holds four
* descriptors of 64 bytes. On return Y points at it, or carry is set
* if there is none. The other registers are kept
FindPath            pshs      x,b,a           ; save the registers
                    ldx       >D.PthDBT       ; point at the table of pages
                    tsta                      ; is there a path
                    beq       NoPath          ; branch if not
                    clrb                      ; divide the path number
                    lsra                      ; by four
                    rorb                      ; so that A
                    lsra                      ; is the page
                    rorb                      ; and B is the place in it
                    lda       a,x             ; get the address of the page
                    tfr       d,y             ; point at the descriptor
                    beq       NoPath          ; branch if there is no such page
                    tst       ,y              ; is the descriptor in use
                    bne       PathDone        ; branch if so with carry clear
NoPath              coma                      ; set carry as there is no such path
PathDone            puls      pc,x,b,a        ; restore the registers and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
