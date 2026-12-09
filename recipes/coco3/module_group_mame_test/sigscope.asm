* Native Level Two signal ownership and broadcast contracts.
                    use       defsfile
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,size
                    org       0
stage               rmb       1
parent              rmb       1
oldprior            rmb       1
olduser             rmb       2
children            rmb       3
index               rmb       1
round               rmb       1
polls               rmb       1
savedstate          rmb       1
outpath             rmb       1
recordptr           rmb       2
report              rmb       4
records             rmb       128
sysmap              rmb       16
queueptr            rmb       2
queuepolls          rmb       1
scratch             rmb       P$Size
                    rmb       512
size                equ       .
name                fcs       /SigScope/
                    fcb       1
workerparams        fcb       'a',C$CR,'b',C$CR,'c',C$CR
reportname          fcc       "/dd/sigscope.bin"
                    fcb       C$CR
magic               fcc       /SSC1/
passed              fcc       /SIGNALSCOPEPASS/
                    fcb       C$CR
passedsize          equ       *-passed
failed              fcc       /SIGNALSCOPEFAIL/
                    fcb       C$CR
failedsize          equ       *-failed
start               lda       ,x
                    cmpa      #'a'
                    lbeq      worker
                    cmpa      #'b'
                    lbeq      worker
                    cmpa      #'c'
                    lbeq      worker
                    leax      children,u
                    ldb       #3
clearids            clr       ,x+
                    decb
                    bne       clearids
                    leax      records,u
                    ldb       #128
clearrecords        clr       ,x+
                    decb
                    bne       clearrecords
                    lda       #'1'
                    sta       stage,u
                    os9       F$ID
                    sta       parent,u
                    sty       olduser,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$Prior,u
                    sta       oldprior,u
                    leax      reportname,pcr
                    lda       #WRITE.
                    ldb       #READ.+WRITE.
                    os9       I$Create
                    lbcs      fail
                    sta       outpath,u
                    leax      records,u
                    stx       recordptr,u
                    lbsr      initmap
                    lda       #1
                    sta       round,u
next                lda       #'2'
                    sta       stage,u
                    ldy       #1
                    os9       F$SUser
                    lbcs      fail
                    clr       index,u
spawn               lda       #'F'
                    sta       stage,u
                    ldb       index,u
                    lslb
                    leax      workerparams,pcr
                    abx
                    pshs      u
                    tfr       x,u
                    leax      name,pcr
                    ldy       #2
                    clra
                    clrb
                    os9       F$Fork
                    puls      u
                    lbcs      fail
                    leax      children,u
                    ldb       index,u
                    sta       b,x
                    lda       #60
                    sta       polls,u
waitsleep           lda       #'T'
                    sta       stage,u
                    ldx       #2
                    os9       F$Sleep
                    lbcs      fail
                    lbsr      childdesc
                    lda       scratch+P$State,u
                    bita      #Dead
                    lbne      fail
                    bita      #TimSleep
                    bne       sleeping
                    dec       polls,u
                    bne       waitsleep
                    lbra      fail
sleeping            lda       #'U'
                    sta       stage,u
                    ldd       scratch+P$User,u
                    ldy       #1
                    tst       index,u
                    beq       checkuid
                    lda       index,u
                    cmpa      #1
                    bne       sameuid
                    ldy       #2
sameuid             ldd       scratch+P$User,u
checkuid            pshs      y
                    cmpd      ,s++
                    lbne      fail
                    inc       index,u
                    lda       index,u
                    cmpa      #3
                    lblo      spawn
                    lda       #'3'
                    sta       stage,u
                    lda       parent,u
                    ldb       #255
                    os9       F$SPrior
                    lbcs      fail
                    ldx       recordptr,u
                    lda       round,u
                    sta       ,x
                    ldd       children,u
                    std       1,x
                    lda       children+2,u
                    sta       3,x
* Foreign kill is rejected both with an empty slot and a pending user signal.
                    lda       #'4'
                    sta       stage,u
                    lda       #1
                    sta       index,u
                    lbsr      childdesc
                    lda       scratch+P$State,u
                    sta       savedstate,u
                    lbsr      deniedkill
                    ldx       recordptr,u
                    stb       4,x
                    lbsr      childdesc
                    lda       scratch+P$Signal,u
                    lbne      fail
                    lda       scratch+P$State,u
                    cmpa      savedstate,u
                    lbne      fail
                    lbsr      childid
                    ldb       #$80
                    os9       F$Send
                    lbcs      fail
                    lbsr      deniedkill
                    ldx       recordptr,u
                    stb       5,x
                    lbsr      childdesc
                    lda       scratch+P$Signal,u
                    cmpa      #$80
                    lbne      fail
                    ldx       recordptr,u
                    sta       6,x
                    lda       scratch+P$State,u
                    cmpa      savedstate,u
                    lbne      fail
* Put a pending signal on the first recipient too. Broadcast must continue
* past its E$USigP to wake the final recipient. Wake is safe for the shell.
                    clr       index,u
                    lbsr      childid
                    ldb       #$80
                    os9       F$Send
                    lbcs      fail
                    lda       #'5'
                    sta       stage,u
                    clra
                    ldb       #S$Wake
                    os9       F$Send
                    lbcs      fail
                    ldx       recordptr,u
                    clr       9,x
                    clr       index,u
                    lbsr      childdesc
                    lda       scratch+P$Signal,u
                    cmpa      #$80
                    lbne      fail
                    lda       #'B'
                    sta       stage,u
                    inc       index,u
                    lbsr      childdesc
                    lda       scratch+P$Signal,u
                    cmpa      #$80
                    lbne      fail
                    lda       scratch+P$State,u
                    cmpa      savedstate,u
                    lbne      fail
                    ldx       recordptr,u
                    anda      #Condem
                    sta       7,x
                    lda       #'C'
                    sta       stage,u
                    inc       index,u
                    lbsr      childdesc
                    lda       scratch+P$State,u
                    anda      #Condem+Dead
                    lbne      fail
                    ldx       recordptr,u
                    sta       8,x
                    lda       scratch+P$Signal,u
                    lbne      fail
                    lbsr      notsleeping
* UID 1 broadcast kill must skip UID 2 and continue to the last UID 1 child.
                    lda       #'6'
                    sta       stage,u
                    clra
                    ldb       #S$Kill
                    os9       F$Send
                    lbcs      fail
                    ldx       recordptr,u
                    clr       10,x
                    clr       index,u
checkkill           lbsr      childdesc
                    lda       scratch+P$Signal,u
                    cmpa      #E$PrcAbt
                    lbne      fail
                    lda       scratch+P$State,u
                    bita      #Condem
                    lbeq      fail
                    inc       index,u
                    inc       index,u
                    lda       index,u
                    cmpa      #3
                    blo       checkkill
                    lda       #1
                    sta       index,u
                    lbsr      childdesc
                    lda       scratch+P$State,u
                    cmpa      savedstate,u
                    lbne      fail
                    lda       scratch+P$Signal,u
                    cmpa      #$80
                    lbne      fail
* Self must not be included in either broadcast.
                    lda       parent,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$Signal,u
                    lbne      fail
                    ldx       recordptr,u
                    sta       15,x
                    lda       scratch+P$State,u
                    bita      #Condem+Dead
                    lbne      fail
* Root's direct kill overrides the foreign child's pending signal.
                    lda       #'7'
                    sta       stage,u
                    ldy       #0
                    os9       F$SUser
                    lbcs      fail
                    lbsr      childid
                    ldb       #S$Kill
                    os9       F$Send
                    lbcs      fail
                    lbsr      childdesc
                    lda       scratch+P$Signal,u
                    cmpa      #E$PrcAbt
                    lbne      fail
                    lda       parent,u
                    ldb       oldprior,u
                    os9       F$SPrior
                    lbcs      fail
                    lda       #3
                    sta       polls,u
reap                lda       #'8'
                    sta       stage,u
                    os9       F$Wait
                    lbcs      fail
                    cmpb      #E$PrcAbt
                    lbne      fail
                    leax      children,u
                    clrb
findpid             cmpa      b,x
                    beq       foundpid
                    incb
                    cmpb      #3
                    blo       findpid
                    lbra      fail
foundpid            clr       b,x
                    ldx       recordptr,u
                    leax      11,x
                    lda       b,x
                    lbne      fail
                    lda       #E$PrcAbt
                    sta       b,x
* Reaped descriptors must reject sends, rather than silently accepting.
                    leax      recordptr,u
                    ldx       ,x
                    leax      1,x
                    lda       b,x
                    ldb       #S$Kill
                    os9       F$Send
                    lbcc      fail
                    cmpb      #E$IPrcID
                    lbne      fail
                    ldx       recordptr,u
                    stb       14,x
                    dec       polls,u
                    bne       reap
                    os9       F$Wait
                    lbcc      fail
                    cmpb      #E$NoChld
                    lbne      fail
                    ldx       recordptr,u
                    leax      16,x
                    stx       recordptr,u
                    inc       round,u
                    lda       round,u
                    cmpa      #8
                    lbls      next
                    ldy       olduser,u
                    os9       F$SUser
                    lbcs      fail
                    leax      magic,pcr
                    ldd       ,x
                    std       report,u
                    ldd       2,x
                    std       report+2,u
                    leax      report,u
                    ldy       #132
                    lda       outpath,u
                    os9       I$Write
                    lbcs      fail
                    lda       outpath,u
                    os9       I$Close
                    lbcs      fail
                    leax      passed,pcr
                    ldy       #passedsize
                    lda       #1
                    os9       I$WritLn
                    clrb
                    os9       F$Exit
* Observe the actual sleep queue: TimSleep stays set until a woken child runs.
initmap             clra
                    leax      sysmap,u
maploop             clrb
                    exg       a,b
                    std       ,x++
                    exg       a,b
                    inca
                    cmpa      #8
                    blo       maploop
                    ldx       #D.SysDAT
                    leay      queueptr,u
                    tfr       y,d
                    ldy       #2
                    lbsr      copysystem
                    ldx       queueptr,u
                    leay      sysmap,u
                    tfr       y,d
                    ldy       #16
                    lbsr      copysystem
                    rts
notsleeping         ldx       #D.SProcQ
                    leay      queueptr,u
                    tfr       y,d
                    ldy       #2
                    lbsr      copysystem
                    lda       #255
                    sta       queuepolls,u
queueloop           ldx       queueptr,u
                    beq       queueend
                    leay      scratch,u
                    tfr       y,d
                    ldy       #P$Size
                    lbsr      copysystem
                    lda       scratch+P$ID,u
                    cmpa      children+2,u
                    lbeq      fail
                    ldd       scratch+P$Queue,u
                    std       queueptr,u
                    dec       queuepolls,u
                    bne       queueloop
                    lbra      fail
queueend            rts
copysystem          pshs      u,x
                    tfr       d,u
                    ldd       2,s
                    addd      #sysmap
                    puls      x
                    os9       F$CpyMem
                    puls      u
                    lbcs      fail
                    rts
childid             leax      children,u
                    ldb       index,u
                    lda       b,x
                    rts
childdesc           lbsr      childid
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    rts
deniedkill          lbsr      childid
                    ldb       #S$Kill
                    os9       F$Send
                    lbcc      fail
                    cmpb      #E$BPrcID
                    lbne      fail
                    rts
worker              ldy       #1
                    cmpa      #'b'
                    bne       workeruid
                    ldy       #2
workeruid           os9       F$SUser
                    lbcs      workerfail
                    os9       F$ID
                    ldb       #1
                    os9       F$SPrior
                    lbcs      workerfail
                    leax      fatal,pcr
                    os9       F$Icpt
                    lbcs      workerfail
workersleep         ldx       #6000
                    os9       F$Sleep
                    bra       workersleep
workerfail          ldb       #98
                    os9       F$Exit
fatal               ldb       #99
                    os9       F$Exit
fail                ldy       #0
                    os9       F$SUser
                    clr       index,u
cleanup             lbsr      childid
                    beq       cleanupnext
                    ldb       #S$Kill
                    os9       F$Send
cleanupnext         inc       index,u
                    lda       index,u
                    cmpa      #3
                    blo       cleanup
                    leax      failed,pcr
                    ldy       #failedsize
                    lda       #2
                    os9       I$WritLn
                    leax      stage,u
                    ldy       #1
                    lda       #2
                    os9       I$Write
                    ldb       #1
                    os9       F$Exit
                    emod
eom                 equ       *
