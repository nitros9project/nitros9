********************************************************************
* mpi - Determines if a Multi-Pak Interface is present
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2004/03/16  Rodney Hamilton
* Created.
*
*   1r1    2004/05/08  Boisy G. Pitre
* Fixed a problem where wrong message was being reported due to buggy
* code, placed there by me :(

                    nam       mpi
                    ttl       Determines if a Multi-Pak is present

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
                    rmb       200             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /mpi/           ; the module name
                    fcb       edition         ; the edition number

* the message. Without a Multi-Pak it is written from the first part
* on
no                  fcc       "No "           ; the start of the message if there is none
mpi                 fcc       "MPI found"     ; the message
                    fcb       C$CR            ; end of the line

* look for the slot register of the Multi-Pak. The test flips four
* bits that select no slot and looks if the register keeps them. The
* slots stay as they were
start               equ       *               ; the start of the program
                    tfr       cc,b            ; save the interrupt masks
                    ldx       #$FF7F          ; point at the slot register
                    lda       #$CC            ; the bits to flip which are not slot numbers
                    orcc      #IntMasks       ; no interrupt may use the register now
                    eora      ,x              ; flip them in what the register holds
                    sta       ,x              ; write that back
                    cmpa      ,x              ; did the register keep it
                    beq       is_mpi          ; branch if so as there is a Multi-Pak
                    leax      <no,pcr         ; point at the message that there is none
                    bra       doit            ; go and write it

is_mpi              leax      <mpi,pcr        ; point at the message that there is one
doit                tfr       b,cc            ; allow interrupts again if they were
                    ldy       #100            ; write no more than this
                    lda       #$01            ; write to standard output
                    os9       I$WritLn        ; write the message
                    bcs       Finish          ; branch if that failed
                    clrb                      ; there was no error
Finish              os9       F$Exit          ; leave the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
