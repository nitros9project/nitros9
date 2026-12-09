                  IFEQ    Level-1 ; begin conditional assembly for Level-1

* This is called when there's no signal handler.
* The process exits with signal value as exit code.
NoSigHandler        ldb       P$State,x ; get process state in process descriptor
                    orb       #SysState ; oR in system state flag
                    stb       P$State,x ; and save it back
                    ldb       <P$Signal,x ; get the signal sent to the process
                    andcc     #^(IntMasks) ; unmask interrupts
                    os9       F$Exit    ; perform exit on this process

;;; F$NProc
;;;
;;; Execute the next process in the active process queue.
;;;
;;; Entry: None.
;;;
;;; Exit:  None. Control doesn't return to the caller.
;;;
;;; F$NProc takes the next process out of the active process queue and initiates its execution.
;;; If the queue doesn't contain a process, the kernel waits for an interrupt and then checks the
;;; queue again. The process calling F$NProc must already be in one of the three process queues.
;;; If it isn't, it becomes unknown to the system even though the process descriptor still exists
;;; and can be displayed by `procs`.

FNProc              clra                ; A = 0
                    clrb                ; D = $0000
                    std       <D.Proc   ; clear out current process descriptor pointer
                    bra       nextactive@ ; branch to get next active process
* Execution goes here when there are no active processes.
wait@               cwai      #^(IntMasks) ; halt processor waiting for an interrupt
nextactive@         orcc      #IntMasks ; mask interrupts
                    ldx       <D.AProcQ ; get next active process
                    beq       wait@     ; cWAI if none
                    ldd       P$Queue,x ; get queue ptr
                    std       <D.AProcQ ; store in active queue
                    stx       <D.Proc   ; store in current process
                    lds       P$SP,x    ; get process' stack ptr
CheckState          ldb       P$State,x ; get state
                    bmi       exit@     ; branch if system state
                    bitb      #Condem   ; process condemned?
                    bne       NoSigHandler ; branch if so...
                    ldb       <P$Signal,x ; get signal no
                    beq       restorevec@ ; branch if none
                    decb                ; decrement
                    beq       savesig@  ; branch if wake up
                    ldu       <P$SigVec,x ; get signal handler address
                    beq       NoSigHandler ; branch if none
                    ldy       <P$SigDat,x ; get data address
                    ldd       R$Y,s     ; get caller's Y
* Set up new return stack for RTI.
                    pshs      u,y,d     ; new PC (sigvec), new U (sigdat), same Y
                    ldu       6+R$X,s   ; old X via U
                    lda       <P$Signal,x ; signal ...
                    ldb       6+R$DP,s  ; and old DP ...
                    tfr       d,y       ; via Y
                    ldd       6+R$CC,s  ; old CC and A via D
                    pshs      u,y,d     ; same X, same DP / new B (signal), same A / CC
                    clrb                ; clear B
savesig@            stb       <P$Signal,x ; clear process's signal
restorevec@         ldd       <P$SWI2,x ; get SWI2 vector stored in process descriptor
                    std       <D.SWI2   ; and restore it to system globals
                    ldd       <D.UsrIRQ ; get user state IRQ vector
                    std       <D.SvcIRQ ; and restore it to the main service vector
exit@               rti                 ; return from the interrupt

                  ELSE

FNProc
                    ldx       <D.SysPrc ; get system process descriptor
                    stx       <D.Proc   ; save it as current
                    lds       <D.SysStk ; get system stack pointer
                    andcc     #^IntMasks ; re-enable IRQ's (to allow pending one through)
                    fcb       $8C       ; skip the next 2 bytes

FNprocReEnblIrqs    cwai      #^IntMasks ; re-enable IRQ's and wait for one
FNprocShutOffInts   orcc      #IntMasks ; shut off interrupts again
                    lda       #Suspend  ; get suspend suspend state flag
                    ldx       #D.AProcQ-P$Queue ; for start of loop, setup to point to current process

* Loop to find next active process that is not Suspended
FNprocPrvsLinkProc  leay      ,x        ; point y to previous link (process dsc. ptr)
                    ldx       P$Queue,y ; get process dsc. ptr for next active process
                    beq       FNprocReEnblIrqs ; none, allow any pending IRQ thru & try again
                    bita      P$State,x ; there is one, is it Suspended?
                    bne       FNprocPrvsLinkProc ; yes, skip it & try next one

* Found a process in line ready to be started
                    ldd       P$Queue,x ; get next process dsc. ptr in line after found one
                    std       P$Queue,y ; save the next one in line in previous' next ptr
                    stx       <D.Proc   ; make new process dsc. the current one
                    lbsr      FAlltskHasHaveTask ; go check or make a task # for the found process
                    bcs       KrnActivateProcess ; couldn't get one, go to next process in line
                    lda       <D.TSlice ; reload # ticks this process can run
                    sta       <D.Slice  ; save as new tick counter for process
                    ldu       P$SP,x    ; get the process stack pointer
                    lda       P$State,x ; get it's state
                    lbmi      KrnFrcSysTask ; if in System State, switch to system task (0)
FNprocCndmnByDdly   bita      #Condem   ; was it condemned by a deadly signal?
                    bne       FNprocJoin2 ; yes, go exit with Error=the signal code #
                    lbsr      TstImg    ; do a F$SetTsk if the ImgChg flag is set
FNprocSignals       ldb       <P$Signal,x ; any signals?
                    beq       FNprocJoin ; no, go on
                    decb                ; is it a wake up signal?
                    beq       FNprocSignal ; yes, go wake it up
                    leas      -R$Size,s ; make a register buffer on stack
                    leau      ,s        ; point to it
                    lbsr      CpUsrStkTo ; copy the stack from process to our copy of it
                    lda       <P$Signal,x ; get last signal
                    sta       R$B,u     ; save it to process' B

                    ldd       <P$SigVec,x ; any intercept trap?
                    beq       FNprocJoin2 ; no, go force the process to F$Exit
                    std       R$PC,u    ; save vector to it's PC
                    ldd       <P$SigDat,x ; get pointer to intercept data area
                    std       R$U,u     ; save it to it's U
                    ldd       P$SP,x    ; get it's stack pointer
                    subd      #R$Size   ; take off register stack
                    std       P$SP,x    ; save updated SP
                    lbsr      CpSysStkTo ; copy modified stack back overtop process' stack
                    leas      R$Size,s  ; purge temporary stack
FNprocSignal        clr       <P$Signal,x ; clear the signal

* No signals go here
FNprocJoin          equ       *         ; define assembler symbol
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #$01,<D.Quick
                  ELSE
                    ldb       <D.Quick  ; load B from <D.Quick
                    orb       #$01      ; merge #$01 into B
                    stb       <D.Quick  ; store B at <D.Quick
                  ENDC
BackTo1             equ       *         ; define assembler symbol
FNprocUsrsSysCall   ldu       <D.UsrSvc ; get current User's system call service routine ptr
                    stu       <D.XSWI2  ; save as SWI2 service routine ptr
                    ldu       <D.UsrIRQ ; get IRQ entry point for user state
                    stu       <D.XIRQ   ; save as IRQ service routine ptr

                    ldb       P$Task,x  ; get task number
                    lslb                ; 2 bytes per entry in D.TskIpt
                    ldy       P$SP,x    ; get stack pointer
                    lbsr      KrnWeGngBack ; re-map the DAT image, if necessary
                    ldb       <D.Quick  ; get quick return flag
                  IFNE    coco3
                    lbra      KrnJoin2  ; cross padding before the constant page
                  ELSE
                    bra       KrnJoin2  ; go switch GIME over to new process & run
                  ENDC

* Process a signal (process had no signal trap)
FNprocJoin2         equ       *         ; define assembler symbol
                  IFNE    H6309   ; begin conditional assembly for H6309
                    oim       #SysState,P$State,x Put process into system state
                  ELSE
                    ldb       P$State,x ; load B from P$State,x
                    orb       #SysState ; merge #SysState into B
                    stb       P$State,x ; store B at P$State,x
                  ENDC
                    leas      >P$Stack,x ; point SP to process' stack
                    andcc     #^IntMasks ; turn interrupts on
                    ldb       <P$Signal,x ; get signal that process received
                    clr       <P$Signal,x ; clear out the one in process dsc.
                    os9       F$Exit    ; exit with signal # being error code

S.SvcIRQ            jmp       [>D.Poll] ; call IOMAN for IRQ polling

                  ENDC
