* Leave room for IBI by starting the game without the standard sign-on.
                    use       defsfile
                    mod       eom,name,Prgrm+Objct,ReEnt+1,start,$100
name                fcs       "SysGo"
                    fcb       1
date                fcb       85,6,1,0,0,0
root                fcs       "/DD"
commands            fcs       "/DD/CMDS"
bank                fcs       "BANK"
shell               fcs       "Shell"
cr                  fcb       C$CR

start               leax      date,pcr
                    os9       F$STime
                    leax      root,pcr
                    lda       #READ.
                    os9       I$ChgDir
                    leax      commands,pcr
                    lda       #EXEC.
                    os9       I$ChgDir
                    leax      bank,pcr
                    leau      cr,pcr
                    ldy       #1
                    ldd       #$1100
                    os9       F$Fork
                    bcs       console
                    os9       F$Wait
console             leax      shell,pcr
                    leau      cr,pcr
                    ldy       #1
                    ldd       #$1100
                    os9       F$Chain
                    emod
eom                 equ       *
                    end
