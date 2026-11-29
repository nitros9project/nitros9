* Native Level Two F$Mem and local path-table boundary contracts.
                    use       defsfile
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,size
                    org       0
outpath             rmb       1
stage               rmb       1
index               rmb       1
loops               rmb       1
oldsize             rmb       2
oldtop              rmb       2
newsize             rmb       2
memcycles           rmb       2
pathcycles          rmb       2
paths               rmb       NumPaths
guard               rmb       16
report              rmb       12
before              rmb       P$Size
after               rmb       P$Size
                    rmb       512
size                equ       .
name                fcs       /KernCheck/
                    fcb       1
reportname          fcc       "/dd/kernel.bin"
                    fcb       C$CR
passed              fcc       /KERNELCONTRACTPASS/
                    fcb       C$CR
passedsize          equ       *-passed
failed              fcc       /KERNELCONTRACTFAIL stage /
failedsize          equ       *-failed
magic               fcc       /KCP1/
start               lda       #'0'
                    sta       stage,u
                    leax      reportname,pcr
                    lda       #WRITE.
                    ldb       #READ.+WRITE.
                    os9       I$Create
                    lbcs      fail
                    cmpa      #3
                    lbne      bad
                    sta       outpath,u
                    leax      guard,u
                    lda       #$3C
                    ldb       #16
guardinit           sta       ,x+
                    decb
                    bne       guardinit
                    clra
                    clrb
                    std       memcycles,u
                    std       pathcycles,u
                    os9       F$Mem
                    lbcs      fail
                    std       oldsize,u
                    sty       oldtop,u
                    cmpd      oldtop,u
                    lbne      bad
                    tstb
                    lbne      bad
                    cmpd      #$6000
                    lbhs      bad
                    leax      before,u
                    lbsr      descriptor
                    lda       #16
                    sta       loops,u
memloop             lda       #'1'
                    sta       stage,u
                    ldd       oldsize,u
                    addd      #$2001
                    os9       F$Mem
                    lbcs      fail
                    std       newsize,u
                    cmpd      oldsize,u
                    lbls      bad
                    pshs      d
                    tfr       y,d
                    cmpd      ,s++
                    lbne      bad
                    ldd       oldsize,u
                    addd      #$2100
                    cmpd      newsize,u
                    lbne      bad
* Touch and verify every new logical byte, retaining the original-data guard.
                    ldx       oldtop,u
                    lda       #$A5
memfill             sta       ,x+
                    cmpx      newsize,u
                    blo       memfill
                    ldx       oldtop,u
memread             lda       ,x+
                    cmpa      #$A5
                    lbne      bad
                    cmpx      newsize,u
                    blo       memread
                    lbsr      guardcheck
                    lda       #'2'
                    sta       stage,u
                    ldd       oldsize,u
                    os9       F$Mem
                    lbcs      fail
                    cmpd      oldsize,u
                    lbne      bad
                    cmpy      oldtop,u
                    lbne      bad
                    lbsr      guardcheck
                    ldd       memcycles,u
                    addd      #1
                    std       memcycles,u
                    dec       loops,u
                    lbne      memloop
* Requests that overflow rounding or would discard the live stack must fail.
                    lda       #'3'
                    sta       stage,u
                    ldy       #$4567
                    ldd       #$FFFF
                    os9       F$Mem
                    lbcc      bad
                    cmpb      #E$MemFul
                    lbne      bad
                    cmpy      #$4567
                    lbne      bad
                    ldd       #$0100
                    os9       F$Mem
                    lbcc      bad
                    cmpb      #E$DelSP
                    lbne      bad
                    clra
                    clrb
                    os9       F$Mem
                    lbcs      fail
                    cmpd      oldsize,u
                    lbne      bad
                    cmpy      oldtop,u
                    lbne      bad
                    lbsr      guardcheck
* Four paths are already open: standard 0/1/2 plus the evidence file at 3.
                    lda       #16
                    sta       loops,u
pathloop            lda       #'4'
                    sta       stage,u
                    clr       index,u
duploop             lda       #1
                    os9       I$Dup
                    lbcs      fail
                    ldb       index,u
                    leax      paths,u
                    sta       b,x
                    addb      #4
                    pshs      b
                    cmpa      ,s+
                    lbne      bad
                    inc       index,u
                    lda       index,u
                    cmpa      #NumPaths-4
                    blo       duploop
                    lda       #1
                    os9       I$Dup
                    lbcc      bad
                    cmpb      #E$PthFul
                    lbne      bad
                    lda       #1
                    os9       I$Dup
                    lbcc      bad
                    cmpb      #E$PthFul
                    lbne      bad
                    clr       index,u
closeloop           ldb       index,u
                    leax      paths,u
                    lda       b,x
                    os9       I$Close
                    lbcs      fail
                    inc       index,u
                    lda       index,u
                    cmpa      #NumPaths-4
                    blo       closeloop
                    lda       #1
                    os9       I$Dup
                    lbcs      fail
                    cmpa      #4
                    lbne      bad
                    os9       I$Close
                    lbcs      fail
                    ldd       pathcycles,u
                    addd      #1
                    std       pathcycles,u
                    dec       loops,u
                    lbne      pathloop
                    lda       #'5'
                    sta       stage,u
                    leax      after,u
                    lbsr      descriptor
* Kernel snapshots must retain PID, page count, first eight DAT mappings,
* and all sixteen local paths. Other live descriptor fields may change.
                    lda       before+P$ID,u
                    cmpa      after+P$ID,u
                    lbne      bad
                    lda       before+P$PagCnt,u
                    cmpa      after+P$PagCnt,u
                    lbne      bad
                    leax      before+P$DATImg,u
                    leay      after+P$DATImg,u
                    lbsr      compare16
                    leax      before+P$Path,u
                    leay      after+P$Path,u
                    lbsr      compare16
                    leax      magic,pcr
                    leay      report,u
                    ldb       #4
copymagic           lda       ,x+
                    sta       ,y+
                    decb
                    bne       copymagic
                    ldd       #16
                    std       report+4,u
                    ldd       memcycles,u
                    std       report+6,u
                    ldd       pathcycles,u
                    std       report+8,u
                    ldd       oldsize,u
                    std       report+10,u
                    leax      report,u
                    ldy       #12+P$Size*2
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
descriptor          pshs      x
                    os9       F$ID
                    puls      x
                    os9       F$GPrDsc
                    lbcs      fail
                    rts
compare16           ldb       #16
compareloop         lda       ,x+
                    cmpa      ,y+
                    lbne      bad
                    decb
                    bne       compareloop
                    rts
guardcheck          leax      guard,u
                    ldb       #16
guardloop           lda       ,x+
                    cmpa      #$3C
                    lbne      bad
                    decb
                    bne       guardloop
                    rts
bad                 ldb       #E$IllArg
fail                leax      failed,pcr
                    ldy       #failedsize
                    lda       #2
                    os9       I$Write
                    leax      stage,u
                    ldy       #1
                    lda       #2
                    os9       I$Write
                    ldb       #1
                    os9       F$Exit
                    emod
eom                 equ       *
