;;; F$Send
;;;
;;; Send a signal to a process.
;;;
;;; Entry:   A = The process ID of the process to receive the signal.
;;;          B = The signal to send.
;;;
;;; Exit:   CC = Carry flag clear to indicate success.
;;;
;;; Error:   B = A non-zero error code.
;;;         CC = Carry flag set to indicate error.
;;;
;;; The signal is a single byte value in the rage 0 through 255. If the
;;; destination process
;;; is sleeping or waiting, the kernel activates the process so that it can
;;; process the signal.
;;; If the process installed a signal intercept routine using F$Icpt, F$Send
;;; calls into it.
;;; Otherwise, the signal terminates the receiving process, and the process
;;; returns that
;;; signal as its exit status. An exception is the wakeup signal: S$Wake. It
;;; doesn't cause
;;; the kernel to invoke signal intercept routine.
;;;
;;; The signal codes are:
;;;
;;;            - S$Kill - terminate the process (cannot be intercepted)
;;;            - S$Wake - wake up the process.
;;;            - S$Abort - keyboard termination sequence typed
;;;            - S$Intrpt - keyboard interrupt sequence typed
;;;
;;; The kernel reserves all signal between 0 and 127. Signals 128 to 255 are
;;; user-defined
;;; and can be used for interprocess communication.
;;;
;;; Ordinary sends to a process with a non-wake signal pending return an error.
;;; In Level Two, S$Kill supersedes pending signals after permission checks.
;;; A kill of an already-exited child succeeds without altering its saved
;;; status.
;;; After a pending-signal error, sleep a few ticks before retrying F$Send.

                  IFEQ    Level-1 ; begin conditional assembly for Level-1

FSend               lda       R$A,u     ; get the process ID of recipient
                    bne       getprocess@ ; if not 0, go find the process descriptor
                    inca                ; else increment A
FSendProcDesc       ldx       <D.Proc   ; get the current process descriptor
                    cmpa      P$ID,x    ; and the process ID
                    beq       FSendIncreaseBy ; branch if 0
                    bsr       getprocess@ ; else go find the process descriptor
FSendIncreaseBy     inca                ; increase A by 1
                    bne       FSendProcDesc ; branch if not error
                    clrb                ; clear the carry
                    rts                 ; return to the caller
getprocess@         ldx       <D.PrcDBT ; get the process descriptor table pointer
                    os9       F$Find64  ; find the 64 byte page associated with the process iD
                    bcc       FSendRecvProcDesc ; branch if found
                    ldb       #E$IPrcID ; else return an illegal process ID error
                    rts                 ; return to the caller
badid@              comb                ; set the carry flag
                    ldb       #E$IPrcID ; return an illegal process ID error
                    puls      pc,y,a    ; recover the stack and return to the caller
* Entry: A = recipient process ID
FSendRecvProcDesc   pshs      y,a       ; save the receipient process descriptor and
                    ldb       R$B,u     ; get the signal to send from the caller
                    bne       checkpending@ ; branch if not S$Kill
                    ldx       <D.Proc   ; else get current process descriptor
                    ldd       P$User,x  ; and its user id
                    beq       condemn@  ; branch if super user ID (it can send S$Kill)
                    cmpd      P$User,y  ; same as user of recipient process?
                    bne       badid@    ; no, cannot send S$Kill to another user's process
condemn@            lda       P$State,y ; get state of recipient
                    ora       #Condem   ; set condemn bit
                    sta       P$State,y ; and set it back
checkpending@       orcc      #FIRQMask+IRQMask ; mask interrupts
                    lda       <P$Signal,y ; get the recipient's pending signal, if any
                    beq       sendit@   ; branch if there is none
                    deca                ; is the pending signal the wake signal?
                    beq       sendit@   ; branch if so
                    comb                ; else set the carry flag
                    ldb       #E$USigP  ; indicate signal already pending
                    puls      pc,y,a    ; recover the stack and return to the caller
sendit@             ldb       R$B,u     ; get the signal to send from the caller
                    stb       <P$Signal,y ; store it in the recipient process descriptor
                    ldx       #(D.SProcQ-P$Queue) ; get pointer to sleep queue
                    bra       findprocess@ ; go find the process
match@              cmpx      $01,s     ; same as process descriptor of recipient?
                    bne       findprocess@ ; branch if not
                    lda       P$State,x ; else get state of recipient
                    bita      #TimSleep ; is it in a timed sleep?
                    beq       activate@ ; branch if not
                    ldu       P$SP,x    ; else get recipient stack pointer
                    ldd       R$X,u     ; get the number of ticks it's sleeping
                    beq       activate@ ; if X == 0 (sleep forever), then branch
                    ldu       P$Queue,x ; get the queue pointer of the recipient
                    beq       activate@ ; branch if empty
                    pshs      b,a       ; save off D temporarily
                    lda       P$State,u ; get the process' state
                    bita      #TimSleep ; is it in a timed sleep
                    puls      b,a       ; restore D
                    beq       activate@ ; branch if it isn't
                    ldu       P$SP,u    ; else get recipient stack pointer
                    addd      P$SP,u    ; add it to D
                    std       P$SP,u    ; save it back
                    bra       activate@ ; and continue
findprocess@        leay      ,x        ; point Y to the sender's process descriptor
                    ldx       P$Queue,y ; get the pointer to its current queue
                    bne       match@    ; branch if not empty
                    ldx       #(D.WProcQ-P$Queue) ; else load X with the wait queue pointer
loop@               leay      ,x        ; set Y to that entry
                    ldx       P$Queue,y ; and load X with the queue pointer of that process
                    beq       ex@       ; branch if empty
                    cmpx      $01,s     ; is it the recipient process descriptor?
                    bne       loop@     ; branch if not
activate@           ldd       P$Queue,x ; get the queue pointer in the first process descriptor
                    std       P$Queue,y ; and save it to the second process descriptor
                    lda       <P$Signal,x ; get the signal from the first process descriptor
                    deca                ; decrement it
                    bne       noclear@  ; branch if not 0 (wasn't S$Wake)
                    sta       <P$Signal,x ; clear the signal in the first process descriptor
noclear@            os9       F$AProc   ; insert it into the active queue
ex@                 clrb                ; clear carry
                    puls      pc,y,a    ; restore registers and return to the caller

                  ELSE

FSend               ldx       <D.Proc   ; get current process pointer
                    lda       R$A,u     ; get destination ID
                    bne       FSendDstDesc ; it's ok, go on
                    inca                ; add one
* Send signal to ALL process's
FSendFindMyself     ldx       <D.Proc   ; delivery clobbers X; reload the sender
                    cmpa      P$ID,x    ; find myself?
                    beq       FSendProcess ; yes, skip it
                    bsr       FSendDstDesc ; send the signal
FSendProcess        inca                ; move to next process
                    bne       FSendFindMyself ; go send it
                    clrb                ; clear errors
                    rts                 ; return

* X   = process descriptor ptr of singal sender
* A   = process ID to send signal to
* R$B = signal code
FSendDstDesc        lbsr      FGprocpTarget ; get pointer to destination descriptor
                    pshs      cc,a,y,u  ; preserve registers
                    bcs       FSendReturn ; error, can't get pointer return
                    tst       R$B,u     ; kill signal?
                    bne       FSendShutDownIrqs ; no, go on
                    ldd       P$User,x  ; get user #
                    beq       FSendShutDownIrqs ; he's super user, go on
                    cmpd      P$User,y  ; does he own the process?
                    beq       FSendShutDownIrqs ; yes, send the signal
                    ldb       #E$BPrcID ; get bad process error
                    inc       ,s        ; set Carry in CC on stack
FSendReturn         puls      cc,a,y,u,pc ; return

* Y = process descriptor of process receiving signal
FSendShutDownIrqs   orcc      #IntMasks ; shut down IRQ's
                    ldb       R$B,u     ; get signal code
                    bne       FSendTarget ; ordinary signals obey the pending slot
                    lda       P$State,y ; an exited child's slot is its saved status
                    bita      #Dead
                    bne       FSendReturn ; already terminated: succeed without changing it
                    ldb       #E$PrcAbt ; kill supersedes any pending signal
                    bra       FSendSigDesc
FSendTarget         equ       *
                    lda       <P$Signal,y ; already have a pending signal?
                    beq       FSendSigDesc ; nope, go on
                    deca                ; is it a wakeup signal?
                    beq       FSendSigDesc ; yes, skip ahead
                    inc       ,s        ; set carry on stack
                    ldb       #E$USigP  ; get pending signal error
                    puls      cc,a,y,u,pc ; return

* Update sleeping process queue
* Kill bypasses the pending-slot check. Ordinary rejected sends leave state
* unchanged; accepted signals can resume the recipient.
FSendSigDesc        tst       R$B,u     ; accepted kill request?
                    bne       FSendAccepted
                  IFNE    H6309
                    oim       #Condem,P$State,y
                  ELSE
                    lda       P$State,y
                    ora       #Condem
                    sta       P$State,y
                  ENDC
FSendAccepted       equ       *
                  IFNE    H6309
                    aim       #^Suspend,P$State,y
                  ELSE
                    lda       P$State,y
                    anda      #^Suspend
                    sta       P$State,y
                  ENDC
                    stb       P$Signal,y ; save accepted signal code in descriptor
                    ldx       #(D.SProcQ-P$Queue) ; get pointer to sleeping process queue
                  IFNE    H6309   ; begin conditional assembly for H6309
                    clrd                ; faster than 2 memory clears
                  ELSE
                    clra                ; clear A
                    clrb                ; clear B
                  ENDC
FSendProcess2       leay      ,x        ; point Y to this process
                    ldx       P$Queue,x ; get pointer to next process in chain
                    beq       FSendDwprocqPqueue ; last one, go check waiting list
                    ldu       P$SP,x    ; get process stack pointer
                    addd      R$X,u     ; add his sleep count
                    cmpx      2,s       ; is it destination process?
                    bne       FSendProcess2 ; no, skip to next process
                    pshs      d         ; save sleep count
                  IFNE    H6309   ; begin conditional assembly for H6309
                    tim       #TimSleep,P$State,x
                  ELSE
                    lda       P$State,x ; load A from P$State,x
                    bita      #TimSleep ; test bits in A against #TimSleep
                  ENDC
                    beq       FSendAdjustBy ; no, update queue
                    ldd       ,s        ; load D from ,s
                    beq       FSendAdjustBy ; branch if zero is set to FSendAdjustBy
                    ldd       R$X,u     ; load D from R$X,u
                  IFNE    H6309   ; begin conditional assembly for H6309
                    ldw       ,s
                    stw       R$X,u
                  ELSE
                    pshs      d         ; save d on the stack
                    ldd       2,s       ; load D from 2,s
                    std       R$X,u     ; store D at R$X,u
                    puls      d         ; restore d from the stack
                  ENDC
                    ldu       P$Queue,x ; load U from P$Queue,x
                    beq       FSendAdjustBy ; branch if zero is set to FSendAdjustBy
                    std       ,s        ; store D at ,s
                  IFNE    H6309   ; begin conditional assembly for H6309
                    tim       #TimSleep,P$State,u
                  ELSE
                    lda       P$State,u ; load A from P$State,u
                    bita      #TimSleep ; test bits in A against #TimSleep
                  ENDC
                    beq       FSendAdjustBy ; branch if zero is set to FSendAdjustBy
                    ldu       P$SP,u    ; load U from P$SP,u
                    ldd       ,s        ; load D from ,s
                    addd      R$X,u     ; add R$X,u to D
                    std       R$X,u     ; store D at R$X,u
FSendAdjustBy       leas      2,s       ; adjust stack pointer by 2,s
                    bra       FSendPqueue ; branch unconditionally to FSendPqueue
FSendDwprocqPqueue  ldx       #(D.WProcQ-P$Queue) ; load X from #(D.WProcQ-P$Queue)
FSendTarget2        leay      ,x        ; compute ,x into Y
                    ldx       P$Queue,x ; load X from P$Queue,x
                    beq       FSendReturn2 ; branch if zero is set to FSendReturn2
                    cmpx      2,s       ; compare X with 2,s
                    bne       FSendTarget2 ; branch if zero is clear to FSendTarget2
FSendPqueue         ldd       P$Queue,x ; load D from P$Queue,x
                    std       P$Queue,y ; store D at P$Queue,y
                    lda       P$Signal,x ; load A from P$Signal,x
                    deca                ; decrement A
                    bne       FSendActProc ; branch if zero is clear to FSendActProc
                    sta       P$Signal,x ; store A at P$Signal,x
                    lda       ,s        ; load A from ,s
                    tfr       a,cc      ; transfer register value a,cc
FSendActProc        os9       F$AProc   ; activate the process
FSendReturn2        puls      cc,a,y,u,pc ; restore & return

                  ENDC
