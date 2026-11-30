* Native Level Two signals: synchronized children, no C or library wrappers.
                    use       defsfile
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,size
                    org       0
outpath             rmb       1
datapipe            rmb       1
control             rmb       1
savein              rmb       1
saveout             rmb       1
child               rmb       1
kind                rmb       1
rounds              rmb       1
recordptr           rmb       2
parent              rmb       1
oldprior            rmb       1
pending             rmb       1
seenpending         rmb       1
deadstate           rmb       1
sendresult          rmb       1
expected            rmb       1
stage               rmb       1
stable              rmb       1
polls               rmb       1
statmask            rmb       1
byte                rmb       1
report              rmb       10
records             rmb       528
before              rmb       P$Size
after               rmb       P$Size
scratch             rmb       P$Size
sysmap              rmb       16
pointer             rmb       2
pathcount           rmb       2
pathindex           rmb       1
pathpages           rmb       64
pathbuffer          rmb       256
                    rmb       512
size                equ       .
name                fcs       /SigCheck/
                    fcb       1
reportname          fcc       "/dd/signals.bin"
                    fcb       C$CR
pipename            fcc       "/pipe"
                    fcb       C$CR
worker              fcs       /SigChild/
params              fcb       'i',C$CR,'n',C$CR,'k',C$CR,'w',C$CR,'p',C$CR,'p',C$CR,'p',C$CR,'k',C$CR,'k',C$CR,'z',C$CR,'e',C$CR
magic               fcc       /SGP3/
passed              fcc       /SIGNALCONTRACTPASS/
                    fcb       C$CR
passedsize          equ       *-passed
failed              fcc       /SIGNALCONTRACTFAIL phase /
failedsize          equ       *-failed
start               clr       child,u
                    leax      records,u
                    stx       recordptr,u
                    lda       #'0'
                    sta       stage,u
                    leax      reportname,pcr
                    lda       #WRITE.
                    ldb       #READ.+WRITE.
                    os9       I$Create
                    lbcs      fail
                    cmpa      #3
                    lbne      bad
                    sta       outpath,u
                    lbsr      initpaths
                    lbsr      globalpaths
                    std       report+6,u
                    leax      before,u
                    lbsr      descriptor
                    lda       before+P$ID,u
                    sta       parent,u
                    lda       before+P$Prior,u
                    sta       oldprior,u
                    lda       #8
                    sta       rounds,u
round               lda       #1
                    sta       kind,u
nextcase            lbsr      forkchild
                    lda       #'R'
                    lbsr      receive
                    lda       kind,u
                    cmpa      #10
                    lbhs      exitedcase
                    cmpa      #5
                    lbhs      pendingcase
                    cmpa      #1
                    beq       handled
                    cmpa      #2
                    beq       unhandled
                    lda       #TimSleep
                    lbsr      blocked
                    lda       kind,u
                    cmpa      #3
                    beq       killed
* S$Wake must return from timed sleep without invoking an installed handler.
                    ldb       #S$Wake
                    lbsr      send
                    lda       #'W'
                    lbsr      receive
                    lda       #23
                    lbra      reaped
killed              ldb       #S$Kill
                    lbsr      send
                    lda       #E$PrcAbt
                    lbra      reaped
unhandled           lda       #SysState
                    lbsr      blocked
                    ldb       #$81
                    lbsr      send
                    lda       #$81
                    lbra      reaped
* Wake alone leaves an empty pipe read blocked and never calls the intercept.
handled             lda       #SysState
                    lbsr      blocked
                    ldb       #S$Wake
                    lbsr      send
                    lda       #SysState
                    lbsr      blocked
                    ldb       #$80
                    lbsr      send
                    lda       #'I'
                    lbsr      receive
                    lda       #'Z'
                    sta       byte,u
                    leax      byte,u
                    ldy       #1
                    lda       datapipe,u
                    os9       I$Write
                    lbcs      fail
                    lda       #'D'
                    lbsr      receive
                    lda       #37
                    lbra      reaped
* Parent cannot be displaced by the low-priority child during these sends.
* Every pending value is checked before and after the second F$Send.
pendingcase         lda       #TimSleep
                    lbsr      blocked
                    lda       child,u
                    ldb       #1
                    os9       F$SPrior
                    lbcs      fail
                    lda       parent,u
                    ldb       #255
                    os9       F$SPrior
                    lbcs      fail
                    lda       #'P'
                    sta       stage,u
                    lda       kind,u
                    cmpa      #7
                    beq       primewake
                    cmpa      #8
                    bne       preparesignal
* Waking a sleeper consumes S$Wake immediately. Queue another wake only
* after it is active, while this higher-priority parent still holds the CPU.
primewake           ldb       #S$Wake
                    lbsr      send
                    clr       pending,u
                    lbsr      checkpending
preparesignal       ldb       #$80
                    lda       kind,u
                    cmpa      #7
                    beq       firstwake
                    cmpa      #8
                    bne       firstsignal
firstwake           ldb       #S$Wake
firstsignal         stb       pending,u
                    lbsr      send
                    lbsr      checkpending
                    lda       pending,u
                    cmpa      #S$Wake
                    bne       choosecollision
                    ldb       #S$Wake
                    lbsr      send
                    lbsr      checkpending
choosecollision     lda       kind,u
                    cmpa      #5
                    beq       seconduser
                    cmpa      #6
                    beq       secondwake
                    cmpa      #7
                    beq       replacewake
                    cmpa      #8
                    beq       killwake
                    lbra      killwake
seconduser          ldb       #$81
                    bra       rejected
secondwake          ldb       #S$Wake
rejected            lbsr      rejectsend
                    bra       releasechild
replacewake         ldb       #$80
                    stb       pending,u
                    lbsr      send
                    lbsr      checkpending
                    bra       releasechild
killwake            ldb       #S$Kill
                    lbsr      send
                    lda       #E$PrcAbt
                    sta       pending,u
                    lbsr      checkpending
* User/wake sends cannot displace a kill. Repeated kill must succeed.
                    ldb       #$81
                    lbsr      rejectsend
                    ldb       #S$Wake
                    lbsr      rejectsend
                    ldb       #S$Kill
                    lbsr      send
                    clr       sendresult,u
                    lbsr      checkpending
releasechild        lda       parent,u
                    ldb       oldprior,u
                    os9       F$SPrior
                    lbcs      fail
                    lda       kind,u
                    cmpa      #8
                    bhs       killedpending
                    lda       #'P'
                    lbsr      receive
                    lda       #'G'
                    sta       byte,u
                    leax      byte,u
                    ldy       #1
                    lda       datapipe,u
                    os9       I$Write
                    lbcs      fail
                    lda       #'D'
                    lbsr      receive
                    lda       #41
                    lbra      reaped
killedpending       lda       #E$PrcAbt
                    lbra      reaped
* A dead child's P$Signal holds exit status, not a queued signal to replace.
exitedcase          clra
                    ldb       kind,u
                    cmpb      #10
                    beq       exitexpected
                    lda       #37
exitexpected        sta       expected,u
                    lda       #60
                    sta       polls,u
waitdead            ldx       #2
                    os9       F$Sleep
                    lbcs      fail
                    lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$State,u
                    bita      #Dead
                    bne       deadready
                    dec       polls,u
                    bne       waitdead
                    lbra      bad
deadready           sta       deadstate,u
                    lda       scratch+P$Signal,u
                    cmpa      expected,u
                    lbne      bad
                    ldb       #S$Kill
                    lbsr      send
                    lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$State,u
                    cmpa      deadstate,u
                    lbne      bad
                    lda       scratch+P$Signal,u
                    sta       seenpending,u
                    cmpa      expected,u
                    lbne      bad
                    lbra      reaped
rejectsend          lda       child,u
                    os9       F$Send
                    lbcc      bad
                    cmpb      #E$USigP
                    lbne      bad
                    stb       sendresult,u
                    lbsr      checkpending
                    rts
checkpending        lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$Signal,u
                    sta       seenpending,u
                    cmpa      pending,u
                    lbne      bad
                    lda       pending,u
                    cmpa      #E$PrcAbt
                    beq       pendingkill
                    lda       scratch+P$State,u
                    bita      #Condem+Dead
                    lbne      bad
                    rts
pendingkill         lda       scratch+P$State,u
                    bita      #Condem
                    lbeq      bad
                    rts
reaped              sta       expected,u
                    lda       #'W'
                    sta       stage,u
                    os9       F$Wait
                    lbcs      fail
                    cmpa      child,u
                    lbne      bad
                    cmpb      expected,u
                    lbne      bad
                    lbsr      record
                    os9       F$Wait
                    lbcc      bad
                    cmpb      #E$NoChld
                    lbne      bad
                    lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcc      bad
                    cmpb      #E$IPrcID
                    lbne      bad
                    clr       child,u
                    lda       datapipe,u
                    os9       I$Close
                    lbcs      fail
                    lda       control,u
                    os9       I$Close
                    lbcs      fail
                    inc       kind,u
                    lda       kind,u
                    cmpa      #11
                    lbls      nextcase
                    dec       rounds,u
                    lbne      round
                    lbsr      globalpaths
                    std       report+8,u
                    cmpd      report+6,u
                    lbne      bad
                    leax      after,u
                    lbsr      descriptor
                    leax      before+P$Path,u
                    leay      after+P$Path,u
                    ldb       #NumPaths
comparepaths        lda       ,x+
                    cmpa      ,y+
                    lbne      bad
                    decb
                    bne       comparepaths
                    leax      magic,pcr
                    leay      report,u
                    ldb       #4
copymagic           lda       ,x+
                    sta       ,y+
                    decb
                    bne       copymagic
                    ldd       #8
                    std       report+4,u
                    leax      report,u
                    ldy       #10+528+P$Size*2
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
                    lbcs      fail
                    clrb
                    os9       F$Exit
record              ldx       recordptr,u
                    lda       kind,u
                    sta       ,x+
                    lda       child,u
                    sta       ,x+
                    lda       expected,u
                    sta       ,x+
                    lda       #1
                    sta       ,x+
                    lda       sendresult,u
                    sta       ,x+
                    lda       seenpending,u
                    sta       ,x+
                    stx       recordptr,u
                    rts
forkchild           clr       sendresult,u
                    clr       seenpending,u
                    lda       #'F'
                    sta       stage,u
                    leax      pipename,pcr
                    lda       #UPDAT.
                    os9       I$Open
                    lbcs      fail
                    cmpa      #4
                    lbne      bad
                    sta       datapipe,u
                    leax      pipename,pcr
                    lda       #UPDAT.
                    os9       I$Open
                    lbcs      fail
                    cmpa      #5
                    lbne      bad
                    sta       control,u
                    clra
                    os9       I$Dup
                    lbcs      fail
                    sta       savein,u
                    lda       #1
                    os9       I$Dup
                    lbcs      fail
                    sta       saveout,u
                    clra
                    os9       I$Close
                    lbcs      fail
                    lda       #1
                    os9       I$Close
                    lbcs      fail
                    lda       datapipe,u
                    os9       I$Dup
                    lbcs      fail
                    tsta
                    lbne      bad
                    lda       control,u
                    os9       I$Dup
                    lbcs      fail
                    cmpa      #1
                    lbne      bad
                    ldb       kind,u
                    decb
                    lslb
                    leax      params,pcr
                    abx
                    pshs      u
                    tfr       x,u
                    leax      worker,pcr
                    ldy       #2
                    clra
                    clrb
                    os9       F$Fork
                    puls      u
                    lbcs      fail
                    sta       child,u
                    clra
                    os9       I$Close
                    lbcs      fail
                    lda       #1
                    os9       I$Close
                    lbcs      fail
                    lda       savein,u
                    os9       I$Dup
                    lbcs      fail
                    tsta
                    lbne      bad
                    lda       saveout,u
                    os9       I$Dup
                    lbcs      fail
                    cmpa      #1
                    lbne      bad
                    lda       savein,u
                    os9       I$Close
                    lbcs      fail
                    lda       saveout,u
                    os9       I$Close
                    lbcs      fail
                    rts
receive             sta       expected,u
                    lda       #'R'
                    sta       stage,u
                    leax      byte,u
                    ldy       #1
                    lda       control,u
                    os9       I$Read
                    lbcs      fail
                    cmpy      #1
                    lbne      bad
                    lda       byte,u
                    cmpa      expected,u
                    lbne      bad
                    rts
send                lda       #'S'
                    sta       stage,u
                    lda       child,u
                    os9       F$Send
                    lbcs      fail
                    rts
* No system-state time slicing: two live observations after a handshake
* identify the pipe sleep. TimSleep identifies the long user F$Sleep case.
blocked             sta       statmask,u
                    clr       stable,u
                    lda       #60
                    sta       polls,u
poll                ldx       #2
                    os9       F$Sleep
                    lbcs      fail
                    lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$State,u
                    bita      #Dead
                    lbne      bad
                    anda      statmask,u
                    cmpa      statmask,u
                    bne       unstable
                    inc       stable,u
                    lda       stable,u
                    cmpa      #2
                    beq       observed
                    bra       again
unstable            clr       stable,u
again               dec       polls,u
                    bne       poll
                    lbra      bad
observed            rts
* Count active kernel path descriptors via transient F$CpyMem mappings.
* This follows runtime-support.asm's existing system-map observer.
initpaths           clra
                    leax      sysmap,u
initloop            clrb
                    exg       a,b
                    std       ,x++
                    exg       a,b
                    inca
                    cmpa      #8
                    blo       initloop
                    rts
globalpaths         ldx       #D.SysDAT
                    leay      pointer,u
                    tfr       y,d
                    ldy       #2
                    lbsr      copysystem
                    ldx       pointer,u
                    leay      sysmap,u
                    tfr       y,d
                    ldy       #16
                    lbsr      copysystem
                    ldx       #D.PthDBT
                    leay      pointer,u
                    tfr       y,d
                    ldy       #2
                    lbsr      copysystem
                    ldx       pointer,u
                    leay      pathpages,u
                    tfr       y,d
                    ldy       #64
                    lbsr      copysystem
                    clra
                    clrb
                    std       pathcount,u
                    clr       pathindex,u
pathloop            leax      pathpages,u
                    ldb       pathindex,u
                    lda       b,x
                    beq       pathnext
                    clrb
                    tfr       d,x
                    leay      pathbuffer,u
                    tfr       y,d
                    ldy       #256
                    lbsr      copysystem
                    tst       pathindex,u
                    beq       skipbase
                    lda       pathbuffer,u
                    bsr       countpath
skipbase            lda       pathbuffer+64,u
                    bsr       countpath
                    lda       pathbuffer+128,u
                    bsr       countpath
                    lda       pathbuffer+192,u
                    bsr       countpath
pathnext            inc       pathindex,u
                    lda       pathindex,u
                    cmpa      #64
                    blo       pathloop
                    ldd       pathcount,u
                    rts
countpath           tsta
                    beq       countdone
                    ldd       pathcount,u
                    addd      #1
                    std       pathcount,u
countdone           rts
copysystem          pshs      u,x
                    tfr       d,u
                    ldd       2,s
                    addd      #sysmap
                    puls      x
                    os9       F$CpyMem
                    puls      u
                    lbcs      fail
                    rts
descriptor          pshs      x
                    os9       F$ID
                    puls      x
                    os9       F$GPrDsc
                    lbcs      fail
                    rts
bad                 ldb       #E$IllArg
fail                lda       child,u
                    beq       diagnose
                    ldb       #S$Kill
                    os9       F$Send
                    bcc       cleanupwait
                    cmpb      #E$USigP
                    bne       cleanupwait
                    ldx       #2
                    os9       F$Sleep
                    lda       child,u
                    ldb       #S$Kill
                    os9       F$Send
cleanupwait         os9       F$Wait
diagnose            leax      failed,pcr
                    ldy       #failedsize
                    lda       #2
                    os9       I$Write
                    leax      stage,u
                    ldy       #1
                    lda       #2
                    os9       I$Write
                    lda       kind,u
                    adda      #'0'
                    sta       byte,u
                    leax      byte,u
                    ldy       #1
                    lda       #2
                    os9       I$Write
                    ldb       #1
                    os9       F$Exit
                    emod
eom                 equ       *
