* Controlled native child: intercepts, interrupted PipeMan read, and sleep.
                    use       defsfile
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,size
                    org       0
mode                rmb       1
event               rmb       1
count               rmb       1
error               rmb       1
byte                rmb       1
hexbytes            rmb       9
                    rmb       512
size                equ       .
name                fcs       /SigChild/
                    fcb       1
failedmsg           fcc       /SIGNALCHILDFAIL /
failedlen           equ       *-failedmsg
start               lda       ,x
                    sta       mode,u
                    clr       event,u
                    clr       count,u
                    cmpa      #'n'
                    beq       ready
                    leax      intercept,pcr
                    cmpa      #'p'
                    beq       install
                    cmpa      #'i'
                    beq       install
                    leax      fatalintercept,pcr
install             os9       F$Icpt
                    lbcs      fail
ready               lda       #'R'
                    lbsr      token
                    lda       mode,u
                    cmpa      #'i'
                    lbeq      interrupted
                    cmpa      #'z'
                    beq       exitok
                    cmpa      #'e'
                    beq       exit37
                    cmpa      #'n'
                    beq       nohandler
                    ldx       #6000
                    os9       F$Sleep
                    lbcs      fail
                    cmpx      #0
                    lbeq      fail
                    lda       mode,u
                    cmpa      #'p'
                    beq       pendingdone
                    cmpa      #'w'
                    lbne      fail
                    lda       #'W'
                    lbsr      token
                    ldb       #23
                    os9       F$Exit
pendingdone         lda       event,u
                    cmpa      #$80
                    lbne      fail
                    lda       count,u
                    cmpa      #1
                    lbne      fail
                    lda       #'P'
                    lbsr      token
                    leax      byte,u
                    ldy       #1
                    clra
                    os9       I$Read
                    lbcs      fail
                    cmpy      #1
                    lbne      fail
                    lda       byte,u
                    cmpa      #'G'
                    lbne      fail
                    lda       count,u
                    cmpa      #1
                    lbne      fail
                    lda       #'D'
                    lbsr      token
                    ldb       #41
                    os9       F$Exit
exitok              clrb
                    os9       F$Exit
exit37              ldb       #37
                    os9       F$Exit
nohandler           leax      byte,u
                    ldy       #1
                    clra
                    os9       I$Read
                    lbra      fail
interrupted         leax      byte,u
                    ldy       #1
                    clra
                    os9       I$Read
                    lbcc      fail
* Classic PipeMan reports EOF for an interrupted empty read (zero bytes),
* not the signal number. The later successful read proves the pipe survives.
                    cmpb      #E$EOF
                    lbne      fail
                    cmpy      #0
                    lbne      fail
                    lda       byte,u
                    cmpa      #'R'
                    lbne      fail
                    lda       event,u
                    cmpa      #$80
                    lbne      fail
                    lda       count,u
                    cmpa      #1
                    lbne      fail
                    lda       #'I'
                    lbsr      token
                    leax      byte,u
                    ldy       #1
                    clra
                    os9       I$Read
                    lbcs      fail
                    cmpy      #1
                    lbne      fail
                    lda       byte,u
                    cmpa      #'Z'
                    lbne      fail
                    lda       count,u
                    cmpa      #1
                    lbne      fail
                    lda       #'D'
                    lbsr      token
                    ldb       #37
                    os9       F$Exit
token               sta       byte,u
                    leax      byte,u
                    ldy       #1
                    lda       #1
                    os9       I$Write
                    lbcs      fail
                    rts
* RTI must restore the interrupted context, including the child's data U.
intercept           stb       event,u
                    inc       count,u
                    ldx       #$1234
                    ldy       #$5678
                    ldu       #$9ABC
                    ldd       #$A55A
                  IFNE    H6309
                    ldw       #$C33C
                  ENDC
                    rti
* If a wake/kill is wrongly intercepted, its wait status exposes the error.
fatalintercept      ldb       #99
                    os9       F$Exit
fail                stb       error,u
                    leax      failedmsg,pcr
                    ldy       #failedlen
                    lda       #2
                    os9       I$Write
                    leax      mode,u
                    leay      hexbytes,u
                    ldb       #4
hexloop             pshs      b
                    lda       ,x+
                    pshs      a
                    lsra
                    lsra
                    lsra
                    lsra
                    bsr       nibble
                    sta       ,y+
                    puls      a
                    anda      #$0F
                    bsr       nibble
                    sta       ,y+
                    puls      b
                    decb
                    bne       hexloop
                    lda       #C$CR
                    sta       ,y
                    leax      hexbytes,u
                    ldy       #9
                    lda       #2
                    os9       I$Write
                    ldb       #97
                    os9       F$Exit
nibble              adda      #'0'
                    cmpa      #'9'
                    bls       digit
                    adda      #7
digit               rts
                    emod
eom                 equ       *
