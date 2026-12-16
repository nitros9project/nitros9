* Native application-screen lifetime checks. Children inherit the shell's
* terminal paths; no child invokes SS.FScrn or SS.PRel before termination.
                    use       defsfile
                    use       cocovtio.d
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,size
                    org       0
termpath            rmb       1
child               rmb       1
helper              rmb       1
parent              rmb       1
kind                rmb       1
round               rmb       1
lastpid             rmb       1
reused              rmb       1
stage               rmb       1
polls               rmb       1
seen                rmb       1
param               rmb       4
pointer             rmb       2
device              rmb       2
bitmap              rmb       2
video               rmb       2
sysmap              rmb       16
oldscreen           rmb       10
screen              rmb       10
flags               rmb       4
scratch             rmb       P$Size
                    rmb       512
size                equ       .
name                fcs       /ScreenCheck/
                    fcb       1
termname            fcc       "/term"
                    fcb       C$CR
passmsg             fcc       /SCREENLIFETIMEPASS/
                    fcb       C$CR
passlen             equ       *-passmsg
failmsg             fcc       /SCREENLIFETIMEFAIL stage /
faillen             equ       *-failmsg
shellmsg            fcc       /SHELLWRITEWHILESCREENOWNED/
                    fcb       C$CR
shelllen            equ       *-shellmsg
start               lda       ,x
                    cmpa      #'k'
                    lbeq      owner
                    cmpa      #'a'
                    lbeq      owner
                    cmpa      #'h'
                    lbeq      helperstart
                    clr       child,u
                    clr       helper,u
                    clr       seen,u
                    clr       lastpid,u
                    clr       reused,u
                    lda       #'0'
                    sta       stage,u
                    leax      termname,pcr
                    lda       #UPDAT.
                    os9       I$Open
                    lbcs      fail
                    sta       termpath,u
                    os9       F$ID
                    sta       parent,u
                    leax      intercept,pcr
                    os9       F$Icpt
                    lbcs      fail
                    leax      sysmap,u
                    clra
initmap             clrb
                    exg       a,b
                    std       ,x++
                    exg       a,b
                    inca
                    cmpa      #8
                    blo       initmap
                    ldy       #2
                    leax      pointer,u
                    tfr       x,d
                    ldx       #D.SysDAT
                    lbsr      copy
                    leax      sysmap,u
                    tfr       x,d
                    ldx       pointer,u
                    ldy       #16
                    lbsr      copy
                    leax      device,u
                    tfr       x,d
                    ldx       #WGlobal+G.CurDev
                    ldy       #2
                    lbsr      copy
                    leax      bitmap,u
                    tfr       x,d
                    ldx       #D.BlkMap
                    ldy       #2
                    lbsr      copy
                    lda       #4
                    sta       round,u
nextround           lda       #'k'
                    sta       kind,u
                    lbsr      testcase
                    lda       #'a'
                    sta       kind,u
                    lbsr      testcase
                    dec       round,u
                    bne       nextround
* Parent blocks on the inherited terminal while an autonomous owner exits.
* A helper wakes it only after observing the owner's Dead bit. This exercises
* I$Close while PD.CPR/PD.RGS belong to the still-live parent's I$Read.
                    lda       #'b'
                    sta       kind,u
                    lbsr      testcase
                    tst       reused,u
                    lbeq      bad
                    lda       termpath,u
                    os9       I$Close
                    lbcs      fail
                    leax      passmsg,pcr
                    ldy       #passlen
                    lda       #1
                    os9       I$WritLn
                    clrb
                    os9       F$Exit

testcase            lda       #'1'
                    sta       stage,u
                    lda       kind,u
                    cmpa      #'b'
                    bne       setparam
                    lda       #'a'
setparam            sta       param,u
                    lda       #C$CR
                    sta       param+1,u
                    lbsr      spawn
                    sta       child,u
                    cmpa      lastpid,u
                    bne       savelastpid
                    inc       reused,u
savelastpid         sta       lastpid,u
                    lda       #120
                    sta       polls,u
waitready           ldx       #2
                    os9       F$Sleep
                    lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$State,u
                    bita      #Dead
                    lbne      bad
                    bita      #TimSleep
                    bne       ready
                    dec       polls,u
                    bne       waitready
                    lbra      bad
ready               lda       #'2'
                    sta       stage,u
                    lbsr      snapshot
                    ldb       screen,u
                    cmpb      #1
                    lbne      bad
                    leax      screen,u
                    leay      oldscreen,u
                    ldb       #10
saveold             lda       ,x+
                    sta       ,y+
                    decb
                    bne       saveold
* Parent still writes normally, but cannot allocate a child's screen.
                    leax      shellmsg,pcr
                    ldy       #shelllen
                    lda       #1
                    os9       I$WritLn
                    lbcs      fail
                    pshs      u
                    lda       #1
                    ldb       #SS.AScrn
                    ldx       #1
                    os9       I$SetStt
                    puls      u
                    lbcc      bad
                    cmpb      #E$DevBsy
                    lbne      bad
* A nonowner's voluntary release must not free the owner's screens.
                    lda       #1
                    ldb       #SS.PRel
                    os9       I$SetStt
                    lbcs      fail
                    lbsr      snapshot
                    leax      screen,u
                    leay      oldscreen,u
                    ldb       #10
nonownercheck       lda       ,x+
                    cmpa      ,y+
                    lbne      bad
                    decb
                    bne       nonownercheck
                    lda       kind,u
                    cmpa      #'b'
                    beq       busyread
                    cmpa      #'k'
                    bne       waitowner
                    lda       child,u
                    ldb       #S$Kill
                    os9       F$Send
                    lbcs      fail
                    bra       waitowner
busyread            lda       #'h'
                    sta       param,u
                    lda       child,u
                    sta       param+1,u
                    lda       parent,u
                    sta       param+2,u
                    lda       #C$CR
                    sta       param+3,u
                    lbsr      spawn
                    sta       helper,u
                    leax      seen,u
                    ldy       #1
                    lda       termpath,u
                    os9       I$Read
waitowner           lda       #'3'
                    sta       stage,u
                    os9       F$Wait
                    lbcs      fail
                    cmpa      child,u
                    beq       gotowner
                    cmpa      helper,u
                    lbne      bad
                    tstb
                    lbne      bad
                    clr       helper,u
                    bra       waitowner
gotowner            lda       kind,u
                    cmpa      #'k'
                    bne       normalstatus
                    cmpb      #E$PrcAbt
                    lbne      bad
                    bra       ownerstatusok
normalstatus        tstb
                    lbne      bad
ownerstatusok       clr       child,u
                    tst       helper,u
                    beq       verify
                    os9       F$Wait
                    lbcs      fail
                    tstb
                    lbne      bad
                    cmpa      helper,u
                    lbne      bad
                    clr       helper,u
verify              lda       #'4'
                    sta       stage,u
                    lbsr      snapshot
                    leax      screen,u
                    ldb       #10
checkzero           tst       ,x+
                    lbne      bad
                    decb
                    bne       checkzero
                    ldx       device,u
                    leax      HRS.Owner,x
                    leay      seen,u
                    tfr       y,d
                    ldy       #1
                    lbsr      copy
                    tst       seen,u
                    lbne      bad
* The hardware video-address shadow must no longer point into the freed
* displayed allocation (the fixture boots with 512K, one 64-block bank).
                    leax      video,u
                    tfr       x,d
                    ldx       #D.VOFF1
                    ldy       #2
                    lbsr      copy
                    lda       video,u
                    lsra
                    lsra
                    suba      oldscreen+1,u
                    cmpa      oldscreen+2,u
                    lblo      bad
* Every physical block from both screens must have been returned.
                    leax      oldscreen+1,u
                    lbsr      checkblocks
                    leax      oldscreen+4,u
                    lbsr      checkblocks
* A subsequent process can allocate and voluntarily release without a leak.
                    lda       #'5'
                    sta       stage,u
                    lbsr      allocate
                    lbsr      snapshot
                    lda       screen+1,u
                    sta       oldscreen+1,u
                    lda       #1
                    ldb       #SS.PRel
                    os9       I$SetStt
                    lbcs      fail
                    lbsr      snapshot
                    leax      screen,u
                    ldb       #10
checkreleased       tst       ,x+
                    lbne      bad
                    decb
                    bne       checkreleased
                    os9       F$ID
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    leax      scratch+P$DATImg,u
                    ldb       #8
                    pshs      b
                    clra
                    ldb       oldscreen+1,u
checkdat            cmpd      ,x
                    lbeq      bad
                    addd      #1
                    cmpd      ,x++
                    lbeq      bad
                    subd      #1
                    dec       ,s
                    bne       checkdat
                    leas      1,s
                    rts
checkblocks         clra
                    ldb       ,x
                    addd      bitmap,u
                    tfr       d,x
                    leay      flags,u
                    tfr       y,d
                    ldy       #2
                    lbsr      copy
                    lda       flags,u
                    ora       flags+1,u
                    bita      #RAMinUse
                    lbne      bad
                    rts
snapshot            ldx       device,u
                    leax      HRS.DGBuf,x
                    leay      screen,u
                    tfr       y,d
                    ldy       #10
                    lbsr      copy
                    rts
spawn               pshs      u
                    leau      param,u
                    leax      name,pcr
                    ldy       #4
                    clra
                    clrb
                    os9       F$Fork
                    puls      u
                    lbcs      fail
                    rts
copy                pshs      u,x
                    tfr       d,u
                    ldd       2,s
                    addd      #sysmap
                    puls      x
                    os9       F$CpyMem
                    puls      u
                    lbcs      fail
                    rts
allocate            pshs      u
                    lda       #1
                    ldb       #SS.AScrn
                    ldx       #1
                    os9       I$SetStt
                    puls      u
                    lbcs      fail
                    rts
owner               sta       kind,u
                    lbsr      allocate
                    lbsr      allocate
                    lda       #1
                    ldb       #SS.DScrn
                    ldy       #1
                    os9       I$SetStt
                    lbcs      fail
* Neither a duplicate close nor an independent open/close may release
* screens while this process retains its original terminal paths.
                    lda       #1
                    os9       I$Dup
                    lbcs      fail
                    os9       I$Close
                    lbcs      fail
                    leax      termname,pcr
                    lda       #UPDAT.
                    os9       I$Open
                    lbcs      fail
                    os9       I$Close
                    lbcs      fail
                    lda       #1
                    ldb       #SS.DScrn
                    ldy       #1
                    os9       I$SetStt
                    lbcs      fail
                    ldx       #180
                    lda       kind,u
                    cmpa      #'a'
                    beq       ownersleep
                    ldx       #6000
ownersleep          os9       F$Sleep
                    clrb
                    os9       F$Exit
helperstart         clr       seen,u
                    lda       1,x
                    sta       child,u
                    lda       2,x
                    sta       parent,u
helperpoll          ldx       #2
                    os9       F$Sleep
                    lda       parent,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    lbcs      fail
                    lda       scratch+P$State,u
                    bita      #SysState
                    beq       helperchild
                    inc       seen,u                        observe parent inside its blocking I$Read
helperchild         lda       child,u
                    leax      scratch,u
                    os9       F$GPrDsc
                    bcs       helperwake
                    lda       scratch+P$State,u
                    bita      #Dead
                    beq       helperpoll
helperwake          tst       seen,u
                    lbeq      bad
                    lda       parent,u
                    ldb       #S$Intrpt
                    os9       F$Send
                    clrb
                    os9       F$Exit
intercept           rti
bad                 ldb       #E$IllArg
fail                pshs      b
                    leax      failmsg,pcr
                    ldy       #faillen
                    lda       #2
                    os9       I$Write
                    leax      stage,u
                    ldy       #1
                    lda       #2
                    os9       I$Write
                    puls      b
                    os9       F$Exit
                    emod
eom                 equ       *
                    end
