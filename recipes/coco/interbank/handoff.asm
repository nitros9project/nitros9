* Preserve the shared game data area while the previous program unloads.
                    use       defsfile
                    mod       endmod,name,Prgrm+Objct,ReEnt+1,start,$5185
                    ifne      Replay
name                fcs       "REPLAY"
target              fcs       "CHOOSE"
                    else
name                fcs       "RUN"
target              fcs       "IBI"
                    endc
start               leax      target,pcr
                    ldd       #$1100
                    ldy       #0
                    os9       F$Chain
                    emod
endmod              equ       *
                    end
