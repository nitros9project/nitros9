********************************************************************
* krn - NitrOS-9 Level 2 Kernel
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  19r6    2002/08/21  Boisy G. Pitre
* Assembles to the os9p1 module that works on my NitrOS-9 system.
*
*  19r7    2002/09/26  Boisy G. Pitre
* Added check for CRC feature bit in init module
*
*  19r8    2003/09/22  Boisy G. Pitre
* Back-ported to OS-9 Level Two.
*
*  19r8    2004/05/22  Boisy G. Pitre
* Renamed to 'krn'
*
*  19r9    2004/07/12  Boisy G. Pitre
* F$SRqMem now properly scans the DAT images of the system to update
* the D.SysMem map.
*
*  19r10   2019/11/15-2019/12/26  L. Curtis Boyle
* Optimized register stack copies on 6809 in 4 spots (Loop5, RtiLoop, Looper
*   & Loop4)
*   Saves over 70 cycles per system call that switches between user &
*   system states
* Changed F$Move to use D.IRQTmp to eliminate some TFR's, and changed it so
*   pshs cc/puls cc replace with orc #IntMask/andcc ^#IntMasks (faster)
* Also changed it to pulu routine again (for >64 byte copies, 14 cycles
*   faster per 8 bytes copied)
* Shrunk 6309 code by 1 byte in F$VModul
* 6309-Removed 2 BRN's from F$LDAXY, as they were not 2.01 source, and
*   don't appear to useful since F$LDDDXY does the same type of MMU mapping
*   without delays.
* Moved F$CpyMem from KrnP2, which allows shortcut bsr calls to F$Move,etc. Much,
*   much faster. (6809)
*
*  20r00   2023/10/17  Boisy Gene Pitre
* Ported to the Wildbits 6809
*
*  20r01   2024/01/05  E. J. Jaquay
* Correct overlapping ifne wildbits and ifne H6308 conditionals near line 163

                    nam       krn
                    ttl       NitrOS-9 Level 2 Kernel

                  IFP1
                    use       defsfile  ; include source file defsfile
                  ENDC

* defines for customizations
Revision            set       00        ; module revision
Edition             set       20        ; module Edition

* The absolute address of where Kernel starts in memory.
                  IFNE    picothing ; begin conditional assembly for picothing
Where               equ       $EC00     ; picothing
                  ELSE
                  IFNE    wildbits ; begin conditional assembly for wildbits
Where               equ       $EE00     ; wildbits
                  ELSE
Where               equ       $F000     ; coCo 3
                  ENDC
                  ENDC

                    mod       eom,MName,Systm,ReEnt+Revision,entry,0 ; define OS-9 module header

MName               fcs       /Krn/
                    fcb       Edition   ; define byte value(s) Edition

* FILL - all unused bytes are now here
                  IFNE    H6309   ; begin conditional assembly for H6309
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www/
                  ELSE
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                    fcc       /www.nitros9.org /
                  ELSE
                  IFNE    immunity ; begin conditional assembly for immunity
* The i-MMU-nity changes below are net 1 byte larger than the code they
* replace (-8 for the block reservation, +5 for the slot 1 text screen
* block, +4 for marking it in use), so pad by 1 less to keep the tail of
* krn at the same address.
                    fcc       /www.nit/
                  ELSE
                    fcc       /www.nitr/
                  ENDC
                  ENDC
                  ENDC

* The dispatch table.
* The kernel copies this to low RAM starting at D.Clock.
DisTable            fdb       FAlltskSleepProcQ+Where ; d.Clock absolute address at the start
                    fdb       XSWI3+Where ; d.XSWI3
                    fdb       XSWI2+Where ; d.XSWI2
                    fdb       D.Crash   ; d.XFIRQ crash on an FIRQ
                    fdb       XIRQ+Where ; d.XIRQ
                    fdb       XSWI+Where ; d.XSWI
                    fdb       D.Crash   ; d.XNMI crash on an NMI
                    fdb       $0055     ; d.ErrRst ??? Not used as far as I can tell
                    fdb       Sys.Vec+Where ; initial Kernel system call vector
DisSize             equ       *-DisTable ; define assembler symbol DisSize

* DO NOT ADD ANYTHING BETWEEN THESE 2 TABLES: see code using 'SubSiz', below
LowSub              equ       $0160     ; start of low memory subroutines
SubStrt             equ       *         ; define assembler symbol SubStrt
* D.Flip0 - switch to system task 0.
R.Flip0             equ       *         ; define assembler symbol R.Flip0
                  IFNE    H6309   ; begin conditional assembly for H6309
                    aim       #$FE,<D.TINIT ; map type 0
                    lde       <D.TINIT  ; another 2 bytes saved if GrfDrv does: tfr cc,e
                    ste       >DAT.Task ; and we can use A here, instead of E
                  ELSE
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds raw task# (0-31), not CoCo3 GIME INIT0.
* anda #$FE only clears bit 0, which doesn't give 0 for tasks > 1.
* Write 0 directly to switch to system task.  D.TINIT is NOT modified
* so the user's task# is preserved for later restore.
                    pshs      a         save off A
                    clra                task 0 = system
                    sta       >DAT.Task switch to system task
                    puls      a         recover A
                  ELSE
                    pshs      a         ; save off A
                    lda       <D.TINIT  ; get the value from the shadow register
                    anda      #$FE      ; force the task register to 0
                    sta       <D.TINIT  ; save it back to the shadow register
                    sta       >DAT.Task ; and to the DAT hardware
                    puls      a         ; recover A
                  ENDC
                  ENDC
                    clr       <D.SSTskN ; clear the system task number
                    tfr       x,s       ; transfer X to the stack
                    tfr       a,cc      ; and A to CC
                    rts                 ; return to caller
* Don't add any code here: See L0065, below.
SubSiz              equ       *-SubStrt ; define assembler symbol SubSiz
* Interrupt service routine
Vectors             jmp       [<-(D.SWI3-D.XSWI3),x] ; (-$10) (Jmp to 2ndary vector)

*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
* Wildbits crash code dumps the registers at the shadow RAM page in $FDXX and
* then loops forever
CrashCode
* Dump the registers.
                    orcc      #IntMasks ; mask interrupts
                    pshs      u         ; save U
                    ldu       #$20      ; point to where registers will go
                    pshu      x,s,pc    ; save X, S, PC (X just a placeholder)
                    pshu      cc,dp,d,x,y ; push the rest of the registers
                    puls      d         ; get U on the stack into D
                    std       8,u       ; store it in the "hole" created earlier
                    ldd       #$DEAD    ; get a marker value so we can visually see the crash when dumping
                    pshu      d         ; push it
* Copy state of MMU registers.
                    ldx       #MMU_MEM_CTRL ; get the address of the MMU registers
                    ldy       #0        ; point to the crash dump area
loop@               ldd       ,x++      ; get two source bytes
                    std       ,y++      ; and save them
                    cmpx      #$FFB0    ; are we at the end of the MMU register space?
                    blt       loop@     ; branch if not
* Branch forever.
forever@            bra       forever@  ; simply branch forever
                  ENDC
*]]] Wildbits PORT

                  IFNE    picothing ; begin conditional assembly for picothing
* PicoBtBug - boot debug character output to virtual MC6850 ACIA
*
* Called via D.BtBug (set up below).  Character to print is in A.
* Polls TDRE (bit 1 of status register) before transmitting.
* Masks bit 7 off for printing (OS-9 name terminator) but preserves
* CC so callers like I.VBlock's name.prt can test N after return.
PicoBtBug           pshs      cc,a,b    save CC (for callers that test N after return)
                    anda      #$7F      strip bit 7 so last-char-of-name prints as ASCII
p@                  ldb       ACIA.Ctrl read ACIA status register
                    bitb      #%00000010 transmit data register empty?
                    beq       p@        no, keep polling
                    sta       ACIA.Data transmit the character
                    puls      cc,a,b,pc restore CC, A, B and return

* PicoBtHex - print B as two hex digits via D.BtBug
*
* Input:  B = byte to print
* Output: none
* All registers preserved
PicoBtHex           pshs      a         save A (B preserved throughout)
                    tfr       b,a       copy byte
                    lsra                shift high nibble into low bits
                    lsra
                    lsra
                    lsra
                    anda      #$0F      mask to nibble
                    adda      #'0       convert to ASCII digit
                    cmpa      #'9+1     past '9'?
                    blo       hi@       no, it is 0-9
                    adda      #'A-'9-1  yes, shift to A-F
hi@                 jsr       <D.BtBug  print high nibble character
                    tfr       b,a       reload original byte
                    anda      #$0F      mask low nibble
                    adda      #'0       convert to ASCII digit
                    cmpa      #'9+1     past '9'?
                    blo       lo@       no, it is 0-9
                    adda      #'A-'9-1  yes, shift to A-F
lo@                 jsr       <D.BtBug  print low nibble character
                    puls      a,pc      restore A and return

* PicoCrash - crash handler for D.Crash
*
* Prints '!' on the ACIA and loops forever.
PicoCrash           orcc      #IntMasks mask interrupts
                    lda       #'!       crash marker character
cr@                 ldb       ACIA.Ctrl read ACIA status register
                    bitb      #%00000010 transmit data register empty?
                    beq       cr@       no, keep polling
                    sta       ACIA.Data transmit the character
cr2@                bra       cr2@      loop forever
                  ENDC

* The Kernel entry point.
entry               equ       *         ; define assembler symbol entry
                  IFNE    BtPreld ; begin conditional assembly for BtPreld
* The loader preloaded the bootfile and passed its start in X and its
* size in Y; keep them above the system block that is about to be cleared.
                    stx       $2000     ; stash pointer to bootfile in memory
                    sty       $2002     ; stash size of bootfile
                  ENDC
* Initialize the system block (the lowest 8KB of memory).
*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
* Wildbits-specific initialization to get the Wildbits to a sane state.
                    orcc      #IntMasks ; mask interrupts
                    ldd       #$FF00    ; A = $FF, B = $00
                    tfr       b,dp      ; transfer 0 to direct page
* Scrub the FPGA interrupt controller - ALL four groups.  The controller
* registers survive everything short of a hardware reset (wbreset, the
* reset button, a power cycle), so a software reboot (bootos9, feu
* re-entry, crash restart) arrives here with the previous session's
* unmasked bits and stale pending latches intact - and an inherited
* unmasked source with no handler installed re-fires forever (the
* wizi-then-reboot interrupt storm).  Kernel cold start is the ONLY
* safe place for absolute stores: it runs before any driver installs.
* Anything later (clock Init runs at the first F$STime, after vtio and
* mousedrv are live) must touch only its own bits, per-bit RMW.
* Masks first, then pendings: an edge landing mid-sequence latches
* harmlessly behind the mask.  Drivers clear + unmask their own bits
* at their own Init.
                    sta       INT_MASK_0 ; A = $FF; mask all set 0 interrupts
                    sta       INT_MASK_1 ; A = $FF; mask all set 1 interrupts
                    sta       INT_MASK_2 ; A = $FF; mask all set 2 interrupts
                    sta       INT_MASK_3 ; A = $FF; mask all set 3 interrupts
                    sta       INT_PENDING_0 ; A = $FF; clear any pending set 0 interrupts
                    sta       INT_PENDING_1 ; A = $FF; clear any pending set 1 interrupts
                    sta       INT_PENDING_2 ; A = $FF; clear any pending set 2 interrupts
                    sta       INT_PENDING_3 ; A = $FF; clear any pending set 3 interrupts
* Set up DAT registers. Here, B = 0
                    ldx       #DAT.Regs ; point X to the DAT registers
loop@               stb       ,x+       ; write 8K bank to DAT to bank register
                    incb                ; increment B
                    cmpb      #8        ; are we done?
                    bne       loop@     ; branch if not

* The Wildbits allows for both $FDXX and $FFFX to be held constant regardless of the
* state of the MMU DAT registers. This feature is turned on by two bits that
* expose internal RAM of those areas.
* When the kernel loads in RAM, we must copy $FDXX into this internal RAM by
* flipping bit 0 in the I/O control register back and forth.
                    ldx       #$FD00    ; point to the shadow RAM area
                    ldb       MMU_IO_CTRL ; get the control byte
l@                  andb      #~%00000001 ; clear the FDXX bit to disable shadow RAM
                    stb       MMU_IO_CTRL ; turn off the FDXX internal RAM bit
                    lda       ,x        ; get the source byte
                    orb       #%00000011 ; set the FDXX bit to enable shadow RAM (also turn on FFFX  bit)
                    stb       MMU_IO_CTRL ; turn on the FDXX internal RAM bit
                    sta       ,x+       ; save byte to internal RAM
                    cmpx      #$FE00    ; are we at the end yet?
                    bne       l@        ; branch if not

* The bit for FFFX is also on now. Copy the known Level 2 vectors.
                    ldx       #$FFF2    ; load the vector destination
                    ldd       #$FDEE    ; start at the first vector value
l@                  std       ,x++      ; store the vector value in the destination
                    cmpx      #$0000    ; are we done?
                    beq       done@     ; branch if so
                    addd      #$0003    ; else add 3
                    bra       l@        ; and do again
done@               ldx       #$0000    ; start clearing at this address
                    ldy       #$2000    ; for this many bytes
*]]] Wildbits PORT
                  ELSE
* REL has cleared page 0 already, so start at address $100.
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldq       #$01001f00 ; start address to clear & # bytes to clear
                    leay      <entry+2,pc ; point to a 0
                    tfm       y,d+      ; transfer memory block using y,d+
                    std       <D.CCStk  ; set pointer to top of global memory to $2000
                    lda       #$01      ; set task user table to $0100
                  ELSE
                  IFNE    picothing ; begin conditional assembly for picothing
                    ldx       #$0000    picothing has no REL to clear page 0
                    ldy       #$2000    clear all of pages 0 and 1
                  ELSE
                    ldx       #$100     ; start clearing at this address
                    ldy       #$2000-$100 ; for this many bytes
                  ENDC
                  ENDC
                  ENDC

                  IFEQ    H6309   ; begin conditional assembly for H6309
                    clra                ; set D
                    clrb                ; to $0000
l@                  std       ,x++      ; now clear memory 16 bits at a time
                    leay      -2,y      ; decrement the counter
                    bne       l@        ; and continue until done
                    stx       <D.CCStk  ; set pointer to top of global memory to $2000
                    inca                ; set D to $0100
                  ENDC

*[[[ Wildbits PORT
* Use <D.Crash to store a crash routine that we can use for debugging.
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    pshs      b         ; save B onto the stack
                    ldb       #$7E      ; get the JMP instruction op-code
                    stb       <D.Crash  ; and save it at D.Crash
                    leax      CrashCode,pcr ; then get the address of the crash code
                    stx       <D.Crash+1 ; and store it at D.Crash+1
* Wildbits doesn't use D.BtBug. We put an RTS here just in case it's called somewhere.
                    ldb       #$39      ; put RTS instruction
                    stb       <D.BtBug  ; in D.BtBug since we don't use it
                    puls      b         ; recover B from the stack
                  ENDC
*]]] Wildbits PORT

                  IFNE    picothing ; begin conditional assembly for picothing
* Enable D.BtBug - boot debug prints on the ACIA console.
* Change $7E to $39 (RTS) and comment leax/stx to disable.
                    pshs      b
                    ldb       #$7E      JMP extended opcode
                    stb       <D.BtBug  store opcode at D.BtBug
                    leax      PicoBtBug,pcr address of the ACIA output routine
                    stx       <D.BtBug+1 store 2-byte target address
                    ldb       #$7E      JMP opcode for D.Crash (always active)
                    stb       <D.Crash  store JMP opcode at D.Crash
                    leax      PicoCrash,pcr address of crash handler
                    stx       <D.Crash+1 store 2-byte target address
                    ldb       #$01      protect vector area from stray writes
                    stb       >WatchCtl arm watchpoint: $FFF0-$FFFF becomes read-only
                    puls      b
                  ENDC

* Set up system variables in DP
                    std       <D.Tasks  ; set the task structure pointer to $0100
                    addb      #$20      ; D is now $0120
                    std       <D.TskIPt ; set the task image table pointer
                    clrb                ; D is now $0100

********************************************************************
* The memory block map is a data structure that kernel uses to manage
* physical memory. Physical memory is assigned in 8KB "blocks".
* Kernel reserves 256 bytes for this map; therefore, the maximum physical
* memory size is 256*8KB=2MB.
* D.BlkMap is a pointer to the start of the map (set to $0200, below).
* D.BlkMap+2 is a pointer to the end of the map.
* Rather than simply setting it to $0300, the memory sizing routine sets
* the end pointer.
* Presumably, this makes it faster to search for unused pages, and also acts
* as a mechanism to avoid assigning non-existent memory. A value of 0 indicates
* an unused block. Since the system block is initialized to $0000 above, every
* block starts off marked as unused. The initial reservation of blocks occurs
* below, after the memory sizing.
* See "Level 2 flags" in os9.d for other byte values.

                    inca                ; D is now $0200
                    std       <D.BlkMap ; save this as the block map pointer
                    addb      #$40      ; D is now $0240
                    std       <D.BlkMap+2 ; save this as the end map pointer
                    clrb                ; D is now $0200
                    inca                ; D is now $0300
                    std       <D.SysDis ; set the system service dispatch table pointer
                    inca                ; D is now $0400
                    std       <D.UsrDis ; set the user dispatch table pointer
                    inca                ; D is now $0500
                    std       <D.PrcDBT ; set the process descriptor block pointer
                    inca                ; D is now $0600
                    std       <D.SysPrc ; set the system process descriptor pointer
                    std       <D.Proc   ; set the user process descriptor pointer
                    adda      #$02      ; D is now $0800
                    tfr       d,s       ; set the stack pointer
                    inca                ; D is now $0900
                    std       <D.SysStk ; set the system stack base pointer
                    std       <D.SysMem ; set the system memory map pointer
                    inca                ; D is now $0A00
                    std       <D.ModDir ; set the module directory start pointer
                    std       <D.ModEnd ; set the module directory end pointer
                    adda      #$06      ; D is now $1000
                    std       <D.ModDir+2 ; set the secondary module directory start pointer
                    std       <D.ModDAT ; set the module directory DAT pointer
                    std       <D.CCMem  ; set the start of global memory pointer
* In following line, CRC=ON if it is STA <D.CRC, CRC=OFF if it is a STB <D.CRC
                    stb       <D.CRC    ; set the CRC checking flag to off

                  IFNE    BtPreld ; begin conditional assembly for BtPreld
                    ldx       $2000     ; get pointer to bootfile in memory stashed earlier
                    stx       <D.BtPtr  ; save it in globals
                    ldx       $2002     ; get bootfile size stashed earlier
                    stx       <D.BtSz   ; save it in globals
                  ENDC

* Initialize the interrupt vector tables, and move pointer data down to page 0.
*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    leay      >DisTable,pcr ; point to the table of absolute vector addresses
                  ELSE
*]]] Wildbits PORT
                  IFNE    picothing ; begin conditional assembly for picothing
                    leay      >DisTable,pcr ; picothing islands push DisTable past 8-bit pcr range
                  ELSE
                    leay      <DisTable,pcr ; point to the table of absolute vector addresses
                  ENDC
                  ENDC
                    ldx       #D.Clock  ; and get the address to put it in memory
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldf       #DisSize  ; get the size of the table; E=0 from TFM, above
                    tfm       y+,x+     ; move it over
                  ELSE
                    ldb       #DisSize  ; get the size of the table
l@                  lda       ,y+       ; load a byte from the source
                    sta       ,x+       ; store a byte to the destination
                    decb                ; bump up the counter
                    bne       l@        ; loop if we're not done
                  ENDC

* Initialize D.Flip0 routine in low memory by copying the lump of code down from R.Flip0.
* ASSUME: Y is left pointing to R.Flip0 by the previous copy loop.
                    ldu       #LowSub   ; somewhere in block 0 that's never modified
                    stu       <D.Flip0  ; switch to system task 0
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldf       #SubSiz   ; get the code size to copy
                    tfm       y+,u+     ; then copy it over
                  ELSE
                    ldb       #SubSiz   ; get the code size to copy
l@                  lda       ,y+       ; load a byte from the source
                    sta       ,u+       ; store a byte to the destination
                    decb                ; bump up the countercounter
                    bne       l@        ; loop if not done
                  ENDC

* Initialize secondary interrupt vectors to all point to vectors for now.
* ASSUME: Y is left pointing to vectors by the previous copy loop.
                    leau      ,y        ; move the pointer to a faster register
l@                  stu       ,x++      ; set all IRQ vectors to go to vectors for now
                    cmpx      #D.NMI    ; are we at the end?
                    bls       l@        ; branch if not

* Initialize user interrupt vectors.
                    ldx       <D.XSWI2  ; get the SWI2 (os9 command) service routine pointer
                    stx       <D.UsrSvc ; save it as the user service routine pointer
                    ldx       <D.XIRQ   ; get the IRQ service routine pointer
                    stx       <D.UsrIRQ ; save it as the user IRQ routine pointer
                    leax      >SysCall,pc ; get the system state call entry point
                    stx       <D.SysSvc ; store it in the system state service routine vector
                    stx       <D.XSWI2  ; and in the cross-SWI2 vector
                    leax      >S.SysIRQ,pc ; get the system state IRQ entry point
                    stx       <D.SysIRQ ; store it in the system state IRQ service routine vector
                    stx       <D.XIRQ   ; and in the cross-IRQ vctor
                    leax      >S.SvcIRQ,pc ; get the user state IRQ entry point
                    stx       <D.SvcIRQ ; store it in the user state RIQ service routine vector
                    leax      >S.Poll,pc ; get the IRQ polling routine entry point
                    stx       <D.Poll   ; and store it in the IRQ polling routine vector
                    leax      >S.AltIRQ,pc ; get the alternate IRQ entry point
                    stx       <D.AltIRQ ; and store it in the alternate IRQ polling routine vector
                  IFEQ    wildbits ; begin conditional assembly for wildbits
                    lda       #'K       ; debug: signal that we are in Kernel
                    jsr       <D.BtBug  ; ---
                  ENDC
                    leax      >S.Flip1,pc ; get the "flip 1" entry point
                    stx       <D.Flip1  ; and store it in the "flip 1" vector
* Setup system calls.
                    leay      >SysCalls,pc ; point to the system call address table
                    lbsr      InstallSvc ; and perform the installation
* Initialize the system process descriptor.
                    ldu       <D.PrcDBT ; get the process table pointer
                    ldx       <D.SysPrc ; and the system process pointer
* These overlap because it is quicker than trying to strip the high byte from X.
                    stx       ,u        ; save it as the first process in table
                    stx       1,u       ; save it as the second as well
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #$01,P$ID,x ; set process ID to 1 (inited to 0)
                    oim       #SysState,P$State,x ; set to system state (inited to 0)
                  ELSE
                    ldd       #$01*256+SysState ; get the PID and system state flags
                    sta       P$ID,x    ; set the PID
                    stb       P$State,x ; set state to system
                  ENDC
                    clra                ; A = 0
                    sta       <D.SysTsk ; set the system task as task #0
                    sta       P$Task,x  ; and in the system process descriptor
                    coma                ; set up the priority & age ($FF)
                    sta       P$Prior,x ; set the priority
                    sta       P$Age,x   ; and the age
                    leax      <P$DATImg,x ; point to the DAT image
                    stx       <D.SysDAT ; save it as a pointer in page 0
                  IFNE    H6309   ; begin conditional assembly for H6309
* actually, since block 0 is tfm'd to be zero, we can skip the next 2 lines
                    clrd                ; D = 0
                  ELSE
                    clra                ; A = 0
                    clrb                ; B = 0
                  ENDC
                    std       ,x++      ; initialize the first block to 0 (for this DP)

********************************************************************
* The DAT image is a data structure that indicates which
* Dynamic Address Translator (DAT) mapping registers are in use.
* A preloaded bootfile whose kernel block is ordinary RAM gets all 7
* remaining slots free (see below): Dat.BlCt-ROMCount-RAMCount = 8 - 1 = 7
                  IFNE    BtPreld-KrnFixW ; begin conditional assembly for BtPreld-KrnFixW
                    lda       #$07      ; initialize all rest of the blocks to be free
                  ELSE
*]]] Wildbits PORT
*[[[ i-MMU-nity PORT
* Slot 1 ($2000-$3FFF) of the system map permanently holds Bt.Block, a
* motherboard block the VDG can display: covdg keeps its text screens there
* (the boot screen is its $200-$3FF). Pages $20-$3F are reserved below.
                  IFNE    immunity ; begin conditional assembly for immunity
                    ldu       #Bt.Block ; the VDG text screen block
                    stu       ,x++      ; in slot 1
                    lda       #$05      ; initialize the other 5 blocks to be free
                  ELSE
*]]] i-MMU-nity PORT
* Dat.BlCt-ROMCount-RAMCount = 8 - 1 - 1 = 6
                    lda       #$06      ; initialize the rest of the blocks to be free
                  ENDC
                  ENDC
                    ldu       #DAT.Free ; load the free marker
l@                  stu       ,x++      ; store it
                    deca                ; bump up the counter
                    bne       l@        ; loop if not done

* A preloaded bootfile includes krn, so where the kernel block is ordinary
* RAM, F$SRqMem allocates it later with the rest of the bootfile and we
* DON'T mark it in our DAT image.  A fixed kernel window (KrnFixW) is never
* allocated, so it is always marked.
                  IFEQ    BtPreld-KrnFixW ; begin conditional assembly for BtPreld-KrnFixW
                    ldu       #KrnBlk   ; get the block where the kernel resides
                    stu       ,x        ; and save it in the last 8K slot
                  ENDC

                    ldx       <D.Tasks  ; point to the task user table
                    inc       ,x        ; mark the 1st entry as used (system)
                    inc       1,x       ; mark the 2nd entry as used (GrfDrv)

                  IFNE    picothing ; begin conditional assembly for picothing
* Initialize DAT RAM for tasks 1-31: clear slots 0-6, set slot 7 = KrnBlk.
* The Pico firmware identity-maps task 0 at power-on, but all other tasks
* have random/identity values.  Without slot 7 = kernel page, any task
* switch makes the kernel and interrupt stubs invisible -> instant crash.
                    ldx       #DAT.Regs+8 start at task 1 (skip task 0)
                    lda       #DAT.TkCt-1 31 tasks to initialize
                    pshs      a
pt_dat@             clra
                    ldb       #DAT.BlCt-1 clear 7 slots
pt_clr@             sta       ,x+       clear this slot
                    decb
                    bne       pt_clr@
                    lda       #KrnBlk   kernel page for slot 7
                    sta       ,x+       set slot 7 = kernel page
                    dec       ,s        count tasks
                    bne       pt_dat@   next task
                    puls      a
                  ENDC

********************************************************************
* The system memory map is a data structure that manages the
* 64KB of CPU address space. D.SysMem points to the start of the
* (set to $0900, above). The map is a fixed size of 256 bytes. Each
* byte in the map represents one 256-byte "page" (256 entries of 256
* bytes is 64KB). A value of 0 indicates an unused page, and since the
* system block has been initialized to 0 above, every page starts off
* marked as unused.
* See "Level 2 flags" in os9.d for other byte values.

* Update the system memory map to reserve the area used for global memory.
                    ldx       <D.SysMem ; get the system memory map pointer
*[[[ i-MMU-nity PORT
* Also reserve pages $20-$3F (system slot 1, the VDG text screen block) so
* F$SRqMem never hands them out; covdg manages them.
                  IFNE    immunity ; begin conditional assembly for immunity
                    ldb       #$40      ; globals ($00-$1F) plus text screens ($20-$3F)
                  ELSE
*]]] i-MMU-nity PORT
                    ldb       <D.CCStk  ; get the MSB of the top of kernel memory
                  ENDC
* X indexes the system memory map.
* B represents the number of 256-byte pages available.
* Walk through the map, changing the corresponding elements from 0
* (the initialization value) to 1 (indicating 'used'). Higher
* entries in the map remain as 0 (indicating 'unused').
KrnMarkUsed         inc       ,x+       ; mark it as used
                    decb                ; done?
                    bne       KrnMarkUsed ; no, go back till done

*[[[ Wildbits PORT
* Reserve MMU slot 2 ($4000-$5FFF, pages $40-$5F) in the system page map.
* The wildbits device drivers use slot 2 as their temporary map window for
* VKY, flash and RAM-disk blocks (IRQs masked, slot saved and restored
* around each window). F$SRqMem allocates system pages from the top of the
* map DOWNWARD, so under enough load (about 17 pages in use) it grew the
* system map into this slot and process descriptors - whose second page is
* the process's SYSTEM STACK - landed inside the window. A driver's pushes
* and pulls while a VKY or flash block was mapped then hit that block instead
* of the stack: the slot was restored with junk, live descriptors vanished
* and the CPU wandered (the 2026-08/09 "one character on screen, then
* freeze" crash under load and the lost /f0,/f1 (E$Sect 241) incidents, both
* machines, any speed - proven by RAM dumps over the debug port on
* 2026-09-02). Marking these 32 pages used keeps the kernel out of slot 2
* for good, at the cost of 8K of system RAM; the system DAT image entry for
* slot 2 stays free, so the drivers' window never aliases live kernel
* memory. 12 bytes, paid from the CrashDump fill.
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    ldx       <D.SysMem ; get the system memory map pointer
                    leax      $40,x     ; page $40 = first page of slot 2
                    ldb       #$20      ; 32 pages = the whole slot
KrnRsvSlot2         inc       ,x+       ; mark it as used
                    decb                ; done?
                    bne       KrnRsvSlot2 ; no, keep going
                  ENDC
*]]] Wildbits PORT

                  IFNE    KrnFixW ; begin conditional assembly for KrnFixW
* Mark the fixed kernel window's pages ($E0-$FF) as in use so F$SRqMem never
* allocates them: the window is one physical page (KrnBlk), shared by every
* task, and holds the kernel.
                    leax      $E0-$20,x ; point to page $E0 in the system memory map
                    ldb       #32       ; 32 pages in the window
KrnRsvWin           inc       ,x+       ; mark this page as used
                    decb                ; done?
                    bne       KrnRsvWin ; no, keep going
                  ENDC

                  IFNE    RAMBlks ; begin conditional assembly for RAMBlks
* The RAM size is fixed, so skip the memory sizing check.
                    ldx       <D.BlkMap ; get the pointer to 8KB block map
                    lda       #$01      ; get the "allocated" flag
                    sta       ,x        ; mark block 0 (global memory) as allocated
                  IFNE    KrnFixW ; begin conditional assembly for KrnFixW
                    sta       KrnBlk,x  ; and the fixed kernel block
                  ENDC
                    ldd       <D.BlkMap ; get the start of the block map
                    addd      #RAMBlks  ; one entry per 8KB block
                    std       <D.BlkMap+2 ; save the memory block map end pointer
                  ELSE
********************************************************************
* Determine how many 8KB blocks of physical memory are available and
* update the memory block map end pointer (D.BlkMap+2) accordingly.
* This memory sizing routine uses the location at X (D.BlkMap) as
* a scratch location. At exit, it leaves this location at 1 which
* has the side-effect of marking block 0 as used. It is essential that
* this occurs, because that block needs to be reserved as it's used for
* global memory.
                    ldx       <D.BlkMap ; get the pointer to 8KB block map
                    inc       KrnBlk,x  ; mark the block holding kernel as used

                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldq       #$00080100 ; e=Marker, D=Block # to check
KrnBlock            asld                ; get next block #
                    stb       >DAT.Regs+5 ; map block into block 6 of my task
                    ste       >-$6000,x ; save marker to that block
                    cmpe      ,x        ; did it ghost to block 0?
                    bne       KrnBlock  ; no, keep going till ghost is found
                    stb       <D.MemSz  ; save # of 8KB memory blocks that exist
                    addr      x,d       ; add number of blocks to block map start
                  ELSE
                    ldd       #$0008    ; load the initial value
KrnBlock            aslb                ; B <= 1 (hi bit goes into carry, 0 goes into low bit)
                    rola                ; A <= 1 (carry goes into low bit, hi bit goes into carry)
                    stb       >DAT.Regs+5 ; save B into the slot
                    pshs      a         ; save A onto the stack
                    lda       #$01      ; get the test value
                    sta       >-$6000,x ; save it in the offset value
                    cmpa      ,x        ; compare against the value here
                    puls      a         ; recover A
                    bne       KrnBlock  ; branch if the previous comparison failed
                    stb       <D.MemSz  ; else we have our memory size now
                    pshs      x         ; save X
                    addd      ,s++      ; add X into D and recover the stack
                  ENDC
                    std       <D.BlkMap+2 ; save the newly computed memory block map end pointer

********************************************************************
* Initial reservation of blocks in the memory block map. Code above
* reserved one block (block 0) for global memory and one block
* (usually block $3F) for Krn.
*
* At this point, the value of D indicates the memory size:
* $0210 = 128KB  ( 16 8KB blocks)
* $0220 = 256KB  ( 32 8KB blocks)
* $0240 = 512KB  ( 64 8KB blocks)
* $0280 = 1024KB (128 8KB blocks)
* $0300 = 2048KB (256 8KB blocks)
*[[[ i-MMU-nity PORT
* The i-MMU-nity has at least 512K, so there are no missing blocks to mark.
* Instead reserve MMU blocks $38-$3E, the CoCo 1/2 motherboard RAM and the
* only RAM the SAM/VDG can display ($3F holds krn). NotRAM, not RAMinUse, so
* F$AllRAM/F$AlHRAM skip them and F$DelRAM can't free them; covdg claims a
* screen block by setting RAMinUse on it. $3E stays reserved as the block
* DAT.Free maps unused slots to. Bt.Block ($3B) is then marked RAMinUse
* below. X=D.BlkMap here.
                  IFNE    immunity ; begin conditional assembly for immunity
                    leax      $38,x     ; first motherboard block
                    ldd       #NotRAM*256+7 ; reserve 7 blocks, $38-$3E
                  ELSE
*]]] i-MMU-nity PORT
                    bitb      #%00110000 ; is the block above 128K-256K?
                    beq       Mc09KrnStart ; yes, no need to mark block map
                    tstb                ; is it 2 meg?
                    beq       Mc09KrnStart ; yes, skip this
* Mark blocks from 128k-256K to block $3F as NOT RAM.
                    abx                 ; add the maximum block number to block map start address
                    leax      -1,x      ; skip good blocks that are RAM
                    lda       #NotRAM   ; load the "Not RAM" flag
                    subb      #$3F      ; calculate the number of blocks to mark as not RAM
                  ENDC
l@                  sta       ,x+       ; mark them all
                    decb                ; are we done?
                    bne       l@        ; not yet
*[[[ i-MMU-nity PORT
* Bt.Block is system RAM in use: slot 1 of the system map always holds it.
* Marked NotRAM, F$AllImg would fail with E$MemFul whenever F$SRqMem asks
* it for slots 0-1, which it does when a request straddles two slots that
* are both already mapped.
                  IFNE    immunity ; begin conditional assembly for immunity
                    lda       #RAMinUse ; get the RAM in use flag
                    sta       Bt.Block-$3F,x ; mark Bt.Block (X=D.BlkMap+$3F here)
                  ENDC
*]]] i-MMU-nity PORT

                  ENDC

* ASSUME: however we got here, B=0
Mc09KrnStart

                  IFNE    BtPreld ; begin conditional assembly for BtPreld
* The loader preloaded the bootfile, so allocate the memory it occupies
* (F$Boot would normally do this, but there is no F$Boot here).  It was
* loaded into 8KB blocks ending at the top of the system map, so fake the
* block map to show the lower blocks as allocated, which makes F$SRqMem
* (and F$AllImg) allocate exactly the blocks that hold the bootfile.  The
* bootfile must not start in block 1, or the count below would wrap.
* ASSUME: X points to the block map
                    ldb       <D.BtPtr  ; get the pointer to the bootfile
                    lsrb                ; B = B / 2
                    lsrb                ; B = B / 4
                    lsrb                ; B = B / 8
                    lsrb                ; B = B / 16
                    lsrb                ; B = B / 32
                    decb                ; decrement B
                    pshs      b         ; save on the stack
                    lda       #RAMInUse ; get the "RAM in use flag"
l@                  sta       b,x       ; store the flag in the appropriate offset
                    decb                ; decrement the counter
                    bne       l@        ; branch if more
                  IFNE    KrnFixW ; begin conditional assembly for KrnFixW
* The fixed kernel window is never allocated: take only the part below it.
                    ldd       #$E000    ; the start of the window
                    subd      <D.BtPtr  ; less the start of the bootfile
                  ELSE
                    ldd       <D.BtSz   ; get the bootfile size
                  ENDC
                    os9       F$SRqMem  ; allocate the needed amount of memory

                    clra                ; set the "block free" flag
                    puls      b         ; recover the offset we saved earlier on the stack
l@                  sta       b,x       ; store the flag in the appropriate offset
                    decb                ; decrement the counter
                    bne       l@        ; branch if more
* Validate every module in the bootfile, krn included.
                    ldx       <D.BtPtr  ; get start address of the bootfile in memory
                    ldd       <D.BtSz   ; get the bootfile size
                  ELSE
                    ldx       #Bt.Start ; start address of the boot track in memory
                    lda       #18       ; size of the boot track is $1800
                  ENDC

* Verify the modules in the boot area and update/build a module index.
                    lbsr      I.VBlock  ; perform module validation
                    bsr       KrnSystemMemoryMap ; then mark the system map

                  IFEQ    BtPreld ; begin conditional assembly for BtPreld
* BGP - Load bootfile and link to init. We no longer try to link to init first and then
* call F$Boot. This saves bytes.
* boot_fat32.asm uses $0800 scratch while S is still below $0800.
* Keep this call before adopting D.SysStk ($0900); its stack page is not free later.
                    os9       F$Boot    ; load bootfile here +BGP+
                    bcs       KrnBadCantCrsh ; error, go crash +BGP+
                  ENDC
                    leax      <init,pc  ; point to 'Init' module name
                    bsr       link      ; try & link it
                    bcs       KrnBadCantCrsh ; error, go crash

* BGP - Commented out the following lines since I moved F$Boot above
*                    bcc       L01BF               no error, go on
*L01B8               os9       F$Boot              error linking init, try & load boot file
*                    bcc       L01B0               got it, try init again
*                    bra       L01CE               error, re-booting do D.Crash

* So far, so good. Save the pointer to the init module and execute krnp2.
KrnInitModule       stu       <D.Init   ; save the init module pointer
                    lda       Feature1,u ; get feature byte #1 from the init module
                    bita      #CRCOn    ; is the CRC feature on?
                    beq       ShowI     ; if not, continue
                    inc       <D.CRC    ; else increment the CRC flag

ShowI
                  IFEQ    wildbits ; begin conditional assembly for wildbits
                    lda       #'i       ; debug: signal that we found the init module
                    jsr       <D.BtBug  ; perform the action
                  ENDC

KrnKrnp2sName       leax      <krnp2,pc ; point to krnp2's name
                    bsr       link      ; try to link it

* BGP - Removed the following lines as krnp2 is ALWAYS in the bootfile and F$Boot is called above.
* Also saves needed critical space since F$CpyMem is now part of krn.
*                    bcc       L01D0               branch if it worked
*                    os9       F$Boot              else it doesn't exist; try re-booting
* WARNING: the next line has the potential to infinitely loop if krnp2 is not in the
* bootfile that F$Boot loaded.
*                    bcc       L01C1               branch if no error, let's try to link it again
*

KrnJumpKrnp2        jmp       ,y        ; jump into krnp2

* BGP - This line was above L01D0 but now moved below since above lines are commented.
KrnBadCantCrsh      jmp       <D.Crash  ; obviously can't do it, crash machine

* Update the system memory map to reserve the area the kernel uses.
KrnSystemMemoryMap  ldx       <D.SysMem ; get the system memory map pointer
                  IFNE    BtPreld ; begin conditional assembly for BtPreld
                    lda       #NotRAM   ; get the "not RAM" flag
                    ldb       <D.BtPtr  ; and the boot pointer MSB
                  ELSE
                    ldd       #NotRAM*256+(Bt.Start/256) ; B = MSB of start of the boot area
                  ENDC
                    abx                 ; point to Bt.Start - start of the boot area
                    comb                ; we have $FF-$ED pages to mark as "RAM in use"
                    sta       b,x       ; mark I/O as not RAM
KrnRAMUseFlag       lda       #RAMinUse ; get the "RAM in use" flag
KrnMarkPage         sta       ,x+       ; mark this page
                    decb                ; done?
                    bne       KrnMarkPage ; no, keep going
                    ldx       <D.BlkMap ; get the pointer to the start of the block map
                    sta       KrnBlk,x  ; mark kernel block as "RAM in use", instead of "Module in block"
S.AltIRQ            rts                 ; return

* Link module pointed to by X
link                lda       #Systm    ; attempt to link to a system module
                    os9       F$Link    ; link to it
                    rts                 ; return

init                fcs       'Init'
krnp2               fcs       'krnp2'

* Service vector call pointers
SysCalls            fcb       F$Link    ; define byte value(s) F$Link
                    fdb       FLink-*-2 ; define word value(s) FLink-*-2
                    fcb       F$PrsNam  ; define byte value(s) F$PrsNam
                    fdb       FPrsNam-*-2 ; define word value(s) FPrsNam-*-2
                    fcb       F$CmpNam  ; define byte value(s) F$CmpNam
                    fdb       FCmpNam-*-2 ; define word value(s) FCmpNam-*-2
                    fcb       F$CmpNam+SysState ; define byte value(s) F$CmpNam+SysState
                    fdb       FSCmpNam-*-2 ; define word value(s) FSCmpNam-*-2
                    fcb       F$CRC     ; define byte value(s) F$CRC
                    fdb       FCRC-*-2  ; define word value(s) FCRC-*-2
                    fcb       F$SRqMem+SysState ; define byte value(s) F$SRqMem+SysState
                    fdb       FSRqMem-*-2 ; define word value(s) FSRqMem-*-2
                    fcb       F$SRtMem+SysState ; define byte value(s) F$SRtMem+SysState
                    fdb       FSRtMem-*-2 ; define word value(s) FSRtMem-*-2
                    fcb       F$AProc+SysState ; define byte value(s) F$AProc+SysState
                    fdb       FAProc-*-2 ; define word value(s) FAProc-*-2
                    fcb       F$NProc+SysState ; define byte value(s) F$NProc+SysState
                    fdb       FNProc-*-2 ; define word value(s) FNProc-*-2
                    fcb       F$VModul+SysState ; define byte value(s) F$VModul+SysState
                    fdb       FVModul-*-2 ; define word value(s) FVModul-*-2
                    fcb       F$SSvc+SysState ; define byte value(s) F$SSvc+SysState
                    fdb       FSSvc-*-2 ; define word value(s) FSSvc-*-2
                    fcb       F$SLink+SysState ; define byte value(s) F$SLink+SysState
                    fdb       FSLink-*-2 ; define word value(s) FSLink-*-2
                    fcb       F$Boot+SysState ; define byte value(s) F$Boot+SysState
                    fdb       FBoot-*-2 ; define word value(s) FBoot-*-2
                    fcb       F$BtMem+SysState ; define byte value(s) F$BtMem+SysState
                    fdb       FSRqMem-*-2 ; define word value(s) FSRqMem-*-2
                    fcb       F$CpyMem  ; define byte value(s) F$CpyMem
                    fdb       FCpyMem-*-2 ; define word value(s) FCpyMem-*-2
                    fcb       F$Move+SysState ; define byte value(s) F$Move+SysState
                    fdb       FMove-*-2 ; define word value(s) FMove-*-2
                    fcb       F$AllImg+SysState ; define byte value(s) F$AllImg+SysState
                    fdb       FAllImg-*-2 ; define word value(s) FAllImg-*-2
                    fcb       F$SetImg+SysState ; define byte value(s) F$SetImg+SysState
                    fdb       FSetImg-*-2 ; define word value(s) FSetImg-*-2
                    fcb       F$FreeLB+SysState ; define byte value(s) F$FreeLB+SysState
                    fdb       FSFreeLB-*-2 ; define word value(s) FSFreeLB-*-2
                    fcb       F$FreeHB+SysState ; define byte value(s) F$FreeHB+SysState
                    fdb       FFreeHB-*-2 ; define word value(s) FFreeHB-*-2
                    fcb       F$AllTsk+SysState ; define byte value(s) F$AllTsk+SysState
                    fdb       FAllTsk-*-2 ; define word value(s) FAllTsk-*-2
                    fcb       F$DelTsk+SysState ; define byte value(s) F$DelTsk+SysState
                    fdb       FDelTsk-*-2 ; define word value(s) FDelTsk-*-2
                    fcb       F$SetTsk+SysState ; define byte value(s) F$SetTsk+SysState
                    fdb       FSetTsk-*-2 ; define word value(s) FSetTsk-*-2
                    fcb       F$ResTsk+SysState ; define byte value(s) F$ResTsk+SysState
                    fdb       FResTsk-*-2 ; define word value(s) FResTsk-*-2
                    fcb       F$RelTsk+SysState ; define byte value(s) F$RelTsk+SysState
                    fdb       FRelTsk-*-2 ; define word value(s) FRelTsk-*-2
                    fcb       F$DATLog+SysState ; define byte value(s) F$DATLog+SysState
                    fdb       FDATLog-*-2 ; define word value(s) FDATLog-*-2
                    fcb       F$LDAXY+SysState ; define byte value(s) F$LDAXY+SysState
                    fdb       FLDAXY-*-2 ; define word value(s) FLDAXY-*-2
                    fcb       F$LDDDXY+SysState ; define byte value(s) F$LDDDXY+SysState
                    fdb       FLDDDXY-*-2 ; define word value(s) FLDDDXY-*-2
                    fcb       F$LDABX+SysState ; define byte value(s) F$LDABX+SysState
                    fdb       FLDABX-*-2 ; define word value(s) FLDABX-*-2
                    fcb       F$STABX+SysState ; define byte value(s) F$STABX+SysState
                    fdb       FSTABX-*-2 ; define word value(s) FSTABX-*-2
                    fcb       F$ELink+SysState ; define byte value(s) F$ELink+SysState
                    fdb       FELink-*-2 ; define word value(s) FELink-*-2
                    fcb       F$FModul+SysState ; define byte value(s) F$FModul+SysState
                    fdb       FFModul-*-2 ; define word value(s) FFModul-*-2
                    fcb       F$VBlock+SysState ; define byte value(s) F$VBlock+SysState
                    fdb       FVBlock-*-2 ; define word value(s) FVBlock-*-2
                  IFNE    H6309+wildbits ; begin conditional assembly for H6309+wildbits
                    fcb       F$DelRAM  ; define byte value(s) F$DelRAM
                    fdb       FDelRAM-*-2 ; define word value(s) FDelRAM-*-2
                  ENDC
                    fcb       $80       ; define byte value(s) $80

* SWI3 vector entry
XSWI3               lda       #P$SWI3   ; point to the SWI3 vector
                    fcb       $8C       ; skip 2 bytes

* SWI vector entry
XSWI                lda       #P$SWI    ; point to the SWI vector
                    ldx       <D.Proc   ; get the current process descriptor
                    ldu       a,x       ; is this a user defined SWI[x]?
                    beq       KrnSysCallSvc ; no, go get the option byte
GoUser              lbra      KrnJoin3  ; else call the users's routine

* SWI2 vector entry
XSWI2               ldx       <D.Proc   ; get the current process descriptor
                    ldu       P$SWI2,x  ; any SWI vector?
                    bne       GoUser    ; yes, go execute it

* Process software interrupts from a user state.
*
* Entry: X = The process descriptor pointer of process that made system call.
*        U = The register stack pointer.
KrnSysCallSvc       ldu       <D.SysSvc ; get the system call service vector
                    stu       <D.XSWI2  ; set the cross-SWI2 vector
                    ldu       <D.SysIRQ ; get the interrupt service vector
                    stu       <D.XIRQ   ; set the cross-IRQ vector
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #SysState,P$State,x ; mark the process as in system state
                  ELSE
                    lda       P$State,x ; get the process' state
                    ora       #SysState ; set the system state flag
                    sta       P$State,x ; store it back in the process descriptor
                  ENDC
* Copy the register stack to the process descriptor.
                    sts       P$SP,x    ; save the stack pointer
                    leas      (P$Stack-R$Size),x ; point S to the register stack destination
                  IFNE    H6309   ; begin conditional assembly for H6309
                    leau      R$Size-1,s ; point to the last byte of the destination register stack
                    leay      -1,y      ; point to the caller's register stack in $FEE1
                    ldw       #R$Size   ; get size of the register stack
                    tfm       y-,u-     ; perform the transfer
                    leau      ,s        ; needed because the TFM is u-, not -u (post, not pre)
                  ELSE
* Note! R$Size MUST BE an EVEN number of bytes for this to work!
                    leau      R$Size,s  ; point to the last byte of the destination register stack
                    lda       #R$Size/2 ; get the number of words to copy in A
l@                  ldx       ,--y      ; get the source bytes
                    stx       ,--u      ; save them in the destination
                    deca                ; decrement the counter
                    bne       l@        ; branch until done
                  ENDC
                    andcc     #^IntMasks ; unmask interrupts
* B = the function code already from calling process: DON'T USE IT!
                    ldx       R$PC,u    ; get where the program counter was from the process
                    leax      1,x       ; move the program counter past the op-code
                    stx       R$PC,u    ; save updated the update program counter back
* Execute the system call.
                    ldy       <D.UsrDis ; get the user dispatch table pointer
                    lbsr      ExecSvcCall ; go execute the op-code
                  IFNE    H6309   ; begin conditional assembly for H6309
                    aim       #^IntMasks,R$CC,u ; unmask interrupts in the caller's CC
                  ELSE
                    lda       R$CC,u    ; get the caller's CC
                    anda      #^IntMasks ; unmask interrupts
                    sta       R$CC,u    ; and save it back
                  ENDC
                    ldx       <D.Proc   ; get the current process descriptor
                  IFNE    H6309   ; begin conditional assembly for H6309
                    aim       #^(SysState+TimOut),P$State,x ; turn off the system state and timeout flags
                  ELSE
                    lda       P$State,x ; get the process state
                    anda      #^(SysState+TimOut) ; turn off the system state and timeout flags
                    sta       P$State,x ; and save it back
                  ENDC

* Check for image change now, which lets stuff like F$MapBlk and F$ClrBlk
* do the short-circuit thing, too. Adds about 20 cycles to each system call.
                    lbsr      TstImg    ; it doesn't hurt to call this twice
                    lda       P$State,x ; get current state of the process
                    ora       <P$Signal,x ; is there a pending signal?
                    sta       <D.Quick  ; save quick return flag
                    beq       AllClr    ; if nothing changed, do full checks

DoFull              bsr       CpSysStkTo ; move the stack frame back to user state
                    lbra      KrnJoin   ; go back to the process

* add ldu P$SP,x, etc...
AllClr              equ       *         ; define assembler symbol AllClr
                  IFNE    H6309   ; begin conditional assembly for H6309
                    inc       <D.QCnt   ; increment the flag
                    aim       #$1F,<D.QCnt ; apply immediate bit operation #$1F,<D.QCnt
                    beq       DoFull    ; every 32 system calls, do the full check
                    ldw       #R$Size   ; get the size of the register stack
                    ldy       #Where+SWIStack ; and the stack at top of memory
                    orcc      #IntMasks ; mask interrupts
                    tfm       u+,y+     ; move the stack to the top of memory
                  ELSE
                    lda       <D.QCnt   ; get the flag
                    inca                ; increment it
                    anda      #$1F      ; clear these bits
                    sta       <D.QCnt   ; and save it back
                    beq       DoFull    ; branch if zero
* NOTE: Need to preserve X here - needed for BackTo1 routine
*   (Currently in fnproc.asm). 145 cycles vs. original 213 cycles
                    ldb       #R$Size   ; else get the size of the register stack
                    ldy       #Where+SWIStack ; and the stack at the top of memory
                    orcc      #IntMasks ; mask interrupts
l@                  lda       ,u+       ; get the source byte
                    sta       ,y+       ; save it at the destination
                    decb                ; decrement the counter
                    bne       l@        ; branch if not done
                  ENDC
                    lbra      BackTo1   ; return to the user

* Copy the register stack from user to system.
*
* Entry: U = The pointer to the register stack in the process descriptor.
CpUsrStkTo          pshs      cc,x,y,u  ; preserve registers
                    lda       P$Task,x  ; copy from the process's task
                    ldb       <D.SysTsk ; to the system task
                    ldx       P$SP,x    ; from the process's stack
                    bra       CpRegStk  ; go copy it

* Copy the register stack from system to user.
*
* Entry: U = The pointer to the register stack in the process descriptor.
CpSysStkTo          pshs      cc,x,y,u  ; preserve registers
                    lda       <D.SysTsk ; copy from the system task
                    ldb       P$Task,x  ; to the process's task
                    ldx       P$SP,x    ; get the process's stack
                    exg       x,u       ; and copy from the register stack to it

* Copy a register stack.  F$Move maps both sides through their own DAT
* images, so this works wherever the process descriptor is, even in the
* $A000-$DFFF window that F$Move uses.
*
* Entry: A = The source task number.
*        B = The destination task number.
*        X = The source register stack.
*        U = The destination register stack.
CpRegStk            ldy       #R$Size   ; get the size of the register stack
                    lbsr      FMoveTarget ; copy it
                    puls      cc,x,y,u,pc ; restore & return

* Process software interrupts from system state.
*
* Entry: U = The register stack pointer.
SysCall             leau      ,s        ; get the pointer to the register stack
                    lda       <D.SSTskN ; get the system task number (0 = system, 1 = GrfDrv)
                    clr       <D.SSTskN ; force the system process
                    pshs      a         ; save the system task number
                    lda       ,u        ; restore the caller's CC register (R$CC = $00)
                    tfr       a,cc      ; make it current
                    ldx       R$PC,u    ; get my caller's PC register
                    leax      1,x       ; move the PC to next position
                    stx       R$PC,u    ; save my caller's updated PC register
                    ldy       <D.SysDis ; get the system dispatch table pointer
                    bsr       ExecSvcCall ; execute the system call
                    puls      a         ; restore the system state task number
                    lbra      KrnSysProcDesc ; return to the process

* Entry: X = system call vector to jump to
Sys.Vec             jmp       ,x        ; execute the service call

* Execute the system call.
*
* Entry: B = System call op-code
*        Y = System dispatch table pointer (D.SysDis or D.UsrDis)
ExecSvcCall
                    lslb                ; is it a I/O call? (also multiplies by 2 for offset)
                    bcc       GetSvcVector ; no, go get normal vector
* Execute I/O system calls.
                    ldx       IOEntry,y ; else get IOMan vector
* Execute the system call.
CallSvcVector       pshs      u         ; preserve the register stack pointer
                    jsr       [D.SysVec] ; perform a vectored system call
                    puls      u         ; restore the pointer
UpdateCallerCC      tfr       cc,a      ; move CC to A for a stack update
                    bcc       MergeCallerCC ; go update it if no error from call
                    stb       R$B,u     ; save the error code to caller's B
MergeCallerCC       ldb       R$CC,u    ; get the caller's CC, R$CC = $00
                  IFNE    H6309   ; begin conditional assembly for H6309
                    andd      #$2FD0    ; [A]=H,N,Z,V,C [B]=E,F,I
                    orr       b,a       merge them together
                  ELSE
                    anda      #$2F      ; [A]=H,N,Z,V,C
                    andb      #$D0      ; [B]=E,F,I
                    pshs      b         ; save B on the stack
                    ora       ,s+       ; oR A with it
                  ENDC
                    sta       R$CC,u    ; store it in the caller's CC, R$CC = $00
                    rts                 ; return

* Execute regular system calls
GetSvcVector
                    clra                ; clear the MSB of the offset
                    ldx       d,y       ; get the vector to call
                    bne       CallSvcVector ; it's initialized, go execute it
                    comb                ; set the carry for error
                    ldb       #E$UnkSvc ; get the error code
                    bra       UpdateCallerCC ; return with it

                    use       fssvc.asm ; include source file fssvc.asm

                    use       flink.asm ; include source file flink.asm

                    use       fvmodul.asm ; include source file fvmodul.asm

                    use       ffmodul.asm ; include source file ffmodul.asm

                    use       fprsnam.asm ; include source file fprsnam.asm

                    use       fcmpnam.asm ; include source file fcmpnam.asm

                    use       fsrqmem.asm ; include source file fsrqmem.asm

                  IFNE    H6309+wildbits ; begin conditional assembly for H6309+wildbits
                    use       fdelram.asm ; include source file fdelram.asm
                  ENDC

                    use       fallimg.asm ; include source file fallimg.asm

                    use       ffreehb.asm ; include source file ffreehb.asm

                    use       fdatlog.asm ; include source file fdatlog.asm

                    use       fld.asm   ; include source file fld.asm

                    use       fcpymem.asm ; include source file fcpymem.asm

                    use       fmove.asm ; include source file fmove.asm

                    use       fldabx.asm ; include source file fldabx.asm

                    use       falltsk.asm ; include source file falltsk.asm

                    use       faproc.asm ; include source file faproc.asm

* System IRQ service routine.
XIRQ                ldx       <D.Proc   ; get the current process pointer
                    sts       P$SP,x    ; save the stack pointer
                    lds       <D.SysStk ; get the system stack pointer
                    ldd       <D.SysSvc ; set the system service routine to current
                    std       <D.XSWI2  ; store it in the cross-SWI2 vector
                    ldd       <D.SysIRQ ; set the system IRQ routine to current
                    std       <D.XIRQ   ; store it in the cross-IRQ vector
                    jsr       [>D.SvcIRQ] ; execute interrupt service routine
                    bcc       KrnShutDownInts ; branch if the routine was serviced

                    ldx       <D.Proc   ; get the current process pointer
                    ldb       P$Task,x  ; and the task of the process
                    ldx       P$SP,x    ; get it's stack pointer

                    pshs      u,d,cc    ; save some registers
                    leau      ,s        ; point to a 'caller register stack'
                    lbsr      FLdabxTarget ; do a LDB 0,X in task B
                    puls      u,d,cc    ; and now A (R$A,U) = the CC we want

                    ora       #IntMasks ; disable its interrupts
                    lbsr      FLdabxCarry ; save it back
KrnShutDownInts     orcc      #IntMasks ; shut down interrupts
                    ldx       <D.Proc   ; get the current process pointer
                    tst       <D.QIRQ   ; was it a clock interrupt?
                    lbne      FNprocJoin ; if not, do a quick return

                    lda       P$State,x ; get its state
                    bita      #TimOut   ; is it timed out?
                    bne       KrnTimeoutFlag ; yes, wake it up
* Update the active process queue.
                    ldu       #(D.AProcQ-P$Queue) ; point to the active process queue
                    ldb       #Suspend  ; get the suspend flag
KrnActiveProcess    ldu       P$Queue,u ; get an active process pointer
                    beq       UseProcessStack ; branch if empty
                    bitb      P$State,u ; is it suspended?
                    bne       KrnActiveProcess ; yes, go to the next one in the chain
                    ldb       P$Prior,x ; get the current process priority
                    cmpb      P$Prior,u ; do we bump this one?
                    blo       KrnTimeoutFlag ; branch if lower

UseProcessStack     ldu       P$SP,x    ; get the stack pointer
                    bra       FNprocCndmnByDdly ; and branch

KrnTimeoutFlag      anda      #^TimOut  ; clear the timeout flag
                    sta       P$State,x ; and save it to the process descriptor

KrnJoin             equ       *         ; define assembler symbol KrnJoin
KrnActivateProcess  bsr       FAprocTarget ; activate next process

                    use       fnproc.asm ; include source file fnproc.asm

* The following routines must appear no earlier than $E00 for the CoCo 3
* (or $D00 for the Wildbits) when assembled, as they have to always be in the
* constant RAM page ($FE00-$FEFF for CoCo 3, $FD00-$FDFF for the Wildbits).

* Offsets within the kernel module, mapped to $FE00..$FEFF by the CoCo GIME.
CoCoCommonPage      equ       $0E00     fixed common-page start
CoCoVectorTail6809  equ       $0E81     6809 tail leaves vectors ending at $FF00
CoCoVectorTail6309  equ       $0E86     shorter 6309 task return permits a later tail
CoCoVectorEnd       equ       $0F00     end of fixed interrupt vectors
* CoCo task-return preparation runs before switching maps. Keep this prefix
* outside the constant page, leaving room for every post-switch instruction.
                  IFNE    coco3+coco3fpga ; conditional assembly
KrnFrcSysTask       clra                ; clear accumulator A and carry
KrnSysProcDesc      ldx       <D.SysPrc ; load X from <D.SysPrc
                    lbsr      TstImg    ; call helper TstImg
                    orcc      #IntMasks ; set selected CC bits with #IntMasks
                    sta       <D.SSTskN ; save A in <D.SSTskN
                    beq       Fst2      ; branch when equal or zero Fst2
                    ora       <D.TINIT  ; merge A with <D.TINIT
                    sta       <D.TINIT  ; save A in <D.TINIT
                    lbra      KrnRestoreTask ; continue unconditionally KrnRestoreTask
                    fill      255,CoCoCommonPage-* ; pad to the required layout
                  ENDC            ; conditional assembly

* The i-MMU-nity return path retains its separate fixed-page layout.
                  IFNE    immunity ; preserve the Dragon port's layout
                    fill      0,$0DF1-* ; align its 6809 common-page routines
                  ENDC            ; finish i-MMU-nity padding

* Wildbits: keep the task-switch returns below in the $FD00 constant page.
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    fill      255,$0ED7-* ; pad to the required layout
                  ENDC

* The default routine for D.SysIRQ.
S.SysIRQ
                    lda       <D.SSTskN ; get the current task number
                    beq       FastIRQ   ; use the super-fast version for system state
                    clr       <D.SSTskN ; clear out the memory copy (task 0)
                    jsr       [>D.SvcIRQ] ; call the routine (normally Clock calling D.Poll)
                    inc       <D.SSTskN ; save the task number for system state
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds raw task#, just write it to DAT.Task
                    lda       <D.TINIT  get the user's task number
                    sta       >DAT.Task switch to user task
                  ELSE
                    lda       #1        ; get task 1
                    ora       <D.TINIT  ; merge the task bit into the shadow version
                    sta       <D.TINIT  ; update the shadow register
IRQTaskSwitch       sta       >DAT.Task ; save to the DAT as well
                  ENDC
                    bra       DoneIRQ   ; check for error and exit

FastIRQ             jsr       [>D.SvcIRQ] ; call the orutine (normally Clock calling D.Poll)
DoneIRQ             bcc       KrnReturn ; no error on IRQ, so exit
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #IntMasks,0,s ; setup RTI to shut interrupts off again
                  ELSE
                    lda       ,s        ; get the CC on the stack
                    ora       #IntMasks ; mask interrupts
                    sta       ,s        ; and store it back
                  ENDC
KrnReturn           rti                 ; return

* Return from a system call.
                  IFEQ    coco3+coco3fpga   ; conditional assembly
KrnFrcSysTask       clra                ; force system task # to 0 (system)
KrnSysProcDesc      ldx       <D.SysPrc ; get the system process descriptor pointer
                    lbsr      TstImg    ; check the image, and F$SetTsk (preserves A)
                    orcc      #IntMasks ; shut off interrupts
                    sta       <D.SSTskN ; save the task number for system state
                    beq       Fst2      ; if task 0, we're done
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds raw task#, just write it to DAT.Task
                    lda       <D.TINIT  get the user's task number
                  ELSE
                    ora       <D.TINIT  ; merge task bit into the shadow register
                    sta       <D.TINIT  ; update the shadow register
                  ENDC
                  ENDC            ; conditional assembly
KrnRestoreTask      sta       >DAT.Task ; save to the DAT as well
Fst2                leas      ,u        ; put stack ptr into U
                    rti                 ; return

* Switch to a new process.
*
* Entry: X = The Process descriptor pointer.
*        U = The stack pointer.
KrnJoin2            equ       *         ; define assembler symbol KrnJoin2
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds the raw task# (set by KrnWeGngBack); write it
* straight to the DAT.  The CoCo3 task-1 bit set (ora/oim #$01) corrupts an
* even task number, so it is wrong for the Pico-Thing's N-task DAT - on both
* the 6809 and HD6309 builds.
                    lda       <D.TINIT  get the user's task number
                  ELSE
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #$01,<D.TINIT ; switch the shadow register to task 1
                    lda       <D.TINIT  ; get the shadow register
                  ELSE
                    lda       <D.TINIT  ; get the shadow register
                    ora       #$01      ; set it to task 1
                    sta       <D.TINIT  ; save it back
                  ENDC
                  ENDC
                    sta       >DAT.Task ; save it to the DAT
                    leas      ,y        ; point to the new stack
                    tstb                ; is the stack at SWISTACK?
                    bne       MyRTI     ; no, we're doing a system-state rti
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldf       #R$Size   ; e=0 from call to KrnWeGngBack before
                    ldu       #Where+SWIStack ; point to the stack
                    tfm       u+,y+     ; move the stack from the top of memory to user memory
                  ELSE
                    ldb       #R$Size/2 ; get the number of bytes to move
                    ldu       #Where+SWIStack ; point to the stack
l@                  ldx       ,u++      ; get the bytes
                    stx       ,y++      ; and store them in the destination
                    decb                ; decrement the counter
                    bne       l@        ; branch if not done
                  ENDC
MyRTI               rti                 ; return from IRQ


* Execute routine in task 1 pointed to by U.
* This comes from user requested SWI vectors.
KrnJoin3            equ       *         ; define assembler symbol KrnJoin3
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds the raw task#; write it straight to the DAT
* (the CoCo3 ora/oim #$01 toggle is wrong for the N-task DAT, both CPUs)
                    ldb       <D.TINIT  get the user's task number
                  ELSE
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #$01,<D.TINIT ; switch the shadow register to task 1
                    ldb       <D.TINIT  ; get the shadow register
                  ELSE
                    ldb       <D.TINIT  ; get the shadow register
                    orb       #$01      ; set it to task 1
                    stb       <D.TINIT  ; save it back
                  ENDC
                  ENDC
                    stb       >DAT.Task ; save it to the DAT
                    jmp       ,u        ; jump to the routine

* Flip to task 1 (used by WindInt to switch to GrfDrv) (pointed to
*  by <D.Flip1). All registers are already preserved on stack for the RTI.
S.Flip1             ldb       #2        ; get the tsk image entry number x2 for Grfdrv (task 1)
                    bsr       KrnWeGngBack ; copy over the DAT image
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT set by KrnWeGngBack, write directly (GrfDrv not used;
* the CoCo3 ora/oim #$01 toggle is wrong for the N-task DAT, both CPUs)
                    lda       <D.TINIT  get the task number
                  ELSE
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #$01,<D.TINIT ; switch the shadow register to task 1
                    lda       <D.TINIT  ; get a copy of the shadow register
                  ELSE
                    lda       <D.TINIT  ; get a copy of the shadow register
                    ora       #$01      ; force task register to 1
                    sta       <D.TINIT  ; save it back
                  ENDC
                  ENDC
                    sta       >DAT.Task ; save it to the DAT
                    inc       <D.SSTskN ; increment the system state task number
                    rti                 ; return

* Set up the MMU in task 1, B=Task # to swap to, shifted left 1 bit.
KrnWeGngBack        equ       *
                  IFEQ    picothing ; assemble when not picothing
                    cmpb      <D.Task1N ; are we going back to the same task?
                    beq       KrnReturn2 ; without the DAT image changing?
                    stb       <D.Task1N ; no, save current task in map type 1
                  ENDC
                  IFNE    picothing ; begin conditional assembly for picothing
* hardware DAT registers are persistent per task.
* TstImg/F$SetTsk already copied if ImgChg was set.
                    lsrb                raw task number
                    stb       <D.TINIT  save for DAT.Task write sites
                    rts
                  ELSE
*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    lda       MMU_MEM_CTRL ; get the memory control register
                    anda      #~EDIT_LUT ; turn off all EDIT_LUT bits
                    ora       #EDIT_LUT_1 ; and OR with EDIT_LUT_1
                    sta       MMU_MEM_CTRL ; save it back to the memory control register
                    ldx       #DAT.Regs ; get the MMU start register for the process
*]]] Wildbits PORT
                  ELSE
                    ldx       #DAT.Regs+8 ; get the MMU start register for process
                  ENDC
                  ENDC
                  IFEQ    picothing ; assemble when not picothing
                    ldu       <D.TskIPt ; get the task image pointer table
                    ldu       b,u       ; and the address of the DAT image
                  ENDC
* COME HERE FROM FALLTSK
* Update 8 MMU mappings.
* X = address of 1st DAT MMU register to update
* U = address of DAT image to update into MMU
KrnActualMMUBlock   leau      1,u       ; point to the actual MMU block
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing DAT uses 1 byte per block register (not 2).
* 8 single-byte copies replace the 4 double-byte copies used by CoCo3.
                    lda       #DAT.BlCt loop counter for all 8 blocks
                    pshs      a         save counter
PicoT_L             lda       ,u++      get block number (skip high byte of 2-byte entry)
                    sta       ,x+       store to 1-byte DAT register
                    dec       ,s        done?
                    bne       PicoT_L   no, keep going
* Force slot 7 to kernel page so stubs and vectors are always reachable.
* Pico-Thing has no constant block; kernel page must always be in slot 7.
                    lda       #KrnBlk   physical page of the kernel
                    sta       -1,x      overwrite slot 7 (X points past it after loop)
                    puls      a,pc      clean stack and return
                  ELSE
                  IFNE    H6309   ; begin conditional assembly for H6309
                    lde       #4        ; get the number of banks/2 for the task
                  ELSE
                    lda       #4        ; get the number of banks/2 for the task
                    pshs      a         ; save A
                  ENDC
KrnBank             lda       ,u++      ; get a bank
                    ldb       ,u++      ; and next one
                    std       ,x++      ; save it to MMU
                  IFNE    H6309   ; begin conditional assembly for H6309
                    dece                ; done?
                  ELSE
                    dec       ,s        ; done?
                  ENDC
                    bne       KrnBank   ; no, keep going
                  IFEQ    H6309   ; begin conditional assembly for H6309
* 6809 - 10 cyc down to 8
*                   leas      1,s                 eat temporary stack
                    puls      a,pc      ; eat temporary stack and return
                  ENDC
*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    clr       MMU_MEM_CTRL ; clear the DAT control flags
                  ENDC
*]]] Wildbits PORT
                  ENDC
KrnReturn2          rts                 ; return

*[[[ Wildbits PORT
                  IFNE    wildbits ; begin conditional assembly for wildbits
* KrnTail: the offset where the constant-page tail (FIRQVCT and everything
* after it, which must live in the $FDxx page the hardware keeps mapped) has
* to start. The padding below is computed by lwasm from it, so code added or
* removed above needs no hand-maintained fill count any more; if the code
* ever overruns the tail the count goes negative and the assembly FAILS
* ("Invalid fill length") instead of silently moving the tail.
KrnTail             equ       $0F7F
CrashDump           fill      255,KrnTail-*  ; pad up to the tail (computed at assembly time)
                  ENDC
*]]] Wildbits PORT

* CoCo vectors at $FEEE-$FEFF are fixed by REL/ROM. Keep the common-page
* tail anchored when instructions above it shrink or grow. Negative fill
* fails assembly if the kernel overruns the available space.
                  IFNE    coco3+coco3fpga   ; conditional assembly
                  IFNE    H6309   ; conditional assembly
                    fill      255,CoCoVectorTail6309-* ; pad to the required layout
                  ELSE            ; conditional assembly
                    fill      255,CoCoVectorTail6809-* ; pad to the required layout
                  ENDC            ; conditional assembly
                  ENDC            ; conditional assembly

* Execute FIRQ vector (called from $FEF4)
FIRQVCT             ldx       #D.FIRQ   ; get the DP offset of the vector
                    bra       KrnFasterClrXxxx ; go execute it

* Execute IRQ vector (called from $FEF7)
IRQVCT              orcc      #IntMasks ; disable interrupts
                    ldx       #D.IRQ    ; get the DP offset of the vector

* Execute interrupt vector, B=DP Vector offset
KrnFasterClrXxxx    clra                ; (faster than CLR >$xxxx)
                    sta       >DAT.Task ; force to task 0 (system state)
                  IFNE    H6309   ; begin conditional assembly for H6309
                    tfr       0,dp      ; setup the DP
                  ELSE
                    tfr       a,dp      ; aSSUME: A=0 from earlier
                  ENDC
MapGrf              equ       *         ; come here from elsewhere, too
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: force task 0 directly (masking bit 0 with anda/aim #$FE does
* not yield task 0 for tasks > 1).  Applies to both the 6809 and HD6309
* builds; D.TINIT is preserved here (the task is restored later).
                    clra                task 0 = system
                  ELSE
                  IFNE    H6309   ; begin conditional assembly for H6309
                    aim       #$FE,<D.TINIT ; switch the shadow register to system state
                    lda       <D.TINIT  ; set the DAT again just in case timer is used
                  ELSE
                    lda       <D.TINIT  ; get the shadow register
                    anda      #$FE      ; clear the task 0 bit
                    sta       <D.TINIT  ; and save it back
                  ENDC
                  ENDC
MapT0               sta       >DAT.Task ; come here from elsewhere, too
                    jmp       [,x]      ; execute it

* Execute SWI3 vector (called from $FEEE).
SWI3VCT             orcc      #IntMasks ; disable interrupts
                    ldx       #D.SWI3   ; get the DP offset of the vector
                    bra       SWICall   ; go execute it

* Execute SWI2 vector (called from $FEF1)
SWI2VCT             orcc      #IntMasks ; disable interrupts
                    ldx       #D.SWI2   ; get the DP offset of the vector

* This routine is called from an SWI, SWI2, or SWI3.
* It saves 1 cycle on system state system calls.
* It saves about 200 cycles (calls to I.LDABX and L029E) on GrvDrv system
* and user state system calls.
SWICall             ldb       [R$PC,s]  ; get the op-code of the system call
                  IFNE    picothing ; begin conditional assembly for picothing
* Pico-Thing: D.TINIT holds the process task number and is deliberately
* not cleared in system state (the task is preserved for later restore),
* so it cannot distinguish a system-state caller from a user-state
* caller.  CoCo3's D.TINIT bit 0 tracks the current map and can.  The
* Pico firmware mirrors task writes into the read register, so read the
* hardware instead: task 0 means the SWI was issued from system state.
                    lda       >DAT.Task get the task the SWI was issued from
                    beq       KrnFasterClrXxxx system state: dispatch on the current stack
* User-state caller: A = the caller's task number.  Stay in the caller's
* map and fall through to copy the register frame to SWIStack (the sta
* below rewrites the same task, harmlessly sharing the common tail).
* GrfDrv is not used on Pico-Thing, so no D.SSTskN test is needed.
                  ELSE
* NOTE: Alan DeKok claims that this is BAD.  It crashed Colin McKay's
* CoCo 3.  Instead, we should do a clra/sta >DAT.Task.
*         clr   >DAT.Task       go to map type 1
                    clra                ; clear A
                    sta       >DAT.Task ; and save it in the DAT
                  IFNE    H6309   ; begin conditional assembly for H6309
                    tfr       0,dp      ; set the direct page to 0
                  ELSE
                    tfr       a,dp      ; set the direct page to 0 (assume A = 0)
                  ENDC

* These lines add a total of 81 addition cycles to each SWI(2,3) call,
* and 36 bytes+12 for R$Size in the constant page at the constant page.
* It takes no more time for a SWI(2,3) from system state than previously,
* and adds 14 cycles to each SWI(2,3) call from grfdrv.
* For processes that re-vector SWI, SWI3, it adds 81 cycles, but SWI(3)
* CANNOT be vectored to L0EBF because the user SWI service routine has been
* changed.
                    lda       <D.TINIT  ; get the shadow register
                    bita      #$01      ; check it without changing it

* Change to LBEQ R.SysSvc to avoid JMP [,X]
* and add R.SysSvc STA >DAT.Task ???
                    beq       MapT0     ; in map 0; restore the hardware and do system service
                    tst       <D.SSTskN ; get system state 0,1
                    bne       MapGrf    ; if in grfdrv, go to map 0 and do system service
                  ENDC

* The preceding few lines are necessary, as all SWI's still pass through
* here before being vectored to the system service routine, which
* doesn't copy the stack from user state.
                    sta       >DAT.Task ; go to map type X again to get the user's stack
* a byte less, a cycle more than ldy #$FEED-R$Size, or ldy #$F000+SWIStack
                    leay      <SWIStack,pc ; where to put the register stack: to $DF in the constant page
                    tfr       s,u       ; get a copy of where the stack is
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldw       #R$Size   ; get the size of the stack
                    tfm       u+,y+     ; move the stack to the top of memory
                  ELSE
                    pshs      x         ; save X
                    lda       #R$Size/2 ; move stack to top of memory (A is reset in KrnFasterClrXxxx, no need to preserve)
l@                  ldx       ,u++      ; get the bytes
                    stx       ,y++      ; and save them
                    deca                ; decrement the counter
                    bne       l@        ; branch if not done
                    puls      x         ; restore X
                  ENDC
                    bra       KrnFasterClrXxxx ; go from map type 1 to map type 0

* Execute SWI vector (called from $FEFA)
SWIVCT              ldx       #D.SWI    ; get the DP offset of the vector
                    bra       SWICall   ; go execute it

* Execute NMI vector (called from $FEFD)
NMIVCT              ldx       #D.NMI    ; get the DP offset of the vector
                    bra       KrnFasterClrXxxx ; go execute it

* The end of the kernel module is here
                    emod
eom                 equ       *         ; define assembler symbol eom

* What follows after the kernel module is the register stack, starting
* at $FEDD (6309), $FEDF (CoCo 3 6809), or $FDDF (Wildbits).
* The kernel uses this register stack area to save the caller's registers in
* the constant page because it doesn't get "switched out" no matter the
* contents of the MMU registers.
                  IFNE    wildbits ; begin conditional assembly for wildbits
                    fdb       Where+CrashCode ; define word value(s) Where+CrashCode
                  ENDC

SWIStack
                  IFNE    coco3+immunity
                  IFNE    H6309
                  IFNE    SWIStack-$0EDD
                    error     CoCo 3 6309 register stack must be at $FEDD
                  ENDC
                  ELSE
                  IFNE    SWIStack-$0EDF
                    error     CoCo 3 6809 register stack must be at $FEDF
                  ENDC
                  ENDC
                  ENDC
                    fcc       /REGISTER STACK/    same # bytes as R$Size for 6809
                  IFNE    H6309   ; begin conditional assembly for H6309
                    fcc       /63/                if 6309, add two more spaces
                  ENDC

                    fcb       $55       ; d.ErrRst

* This list of addresses ends up at $FEEE (CoCo 3) or $FDEE (Wildbits) after the
* kernel loads into memory.  All interrupts come through the 6809 vectors at
* $FFF0-$FFFE and get directed to here. From here, the BRA takes CPU control
* to the various handlers in the kernel.
* FILL lengths resolve after instruction sizing. A negative squared delta
* rejects either layout drift without a pass-one conditional on '*'.
                  IFNE    coco3+coco3fpga+immunity ; select ports with fixed interrupt vectors
                    fill      0,-((*-$0EEE)*(*-$0EEE)) ; require vectors at $FEEE
                  ENDC            ; finish CoCo vector-start check
                    bra       SWI3VCT   ; sWI3 vector comes here
                    nop       ;         no operation placeholder
                    bra       SWI2VCT   ; sWI2 vector comes here
                    nop       ;         no operation placeholder
                    bra       FIRQVCT   ; fIRQ vector comes here
                    nop       ;         no operation placeholder
                    bra       IRQVCT    ; iRQ vector comes here
                    nop       ;         no operation placeholder
                    bra       SWIVCT    ; sWI vector comes here
                    nop       ;         no operation placeholder
                    bra       NMIVCT    ; nMI vector comes here
                    nop       ;         no operation placeholder

                  IFNE    coco3+coco3fpga+immunity ; check the fixed vector-page end
                    fill      0,-((*-CoCoVectorEnd)*(*-CoCoVectorEnd)) ; require end at $FF00
                  ENDC            ; conditional assembly
                    end
