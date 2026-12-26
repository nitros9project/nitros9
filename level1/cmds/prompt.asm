********************************************************************
* Prompt - Echo text and wait for a key
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/06/28  Boisy G. Pitre
* Created.

                    nam       Prompt
                    ttl       Echo text and wait for a key

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
inputbuf            rmb       16              ; the key that was pressed and room to spare
devopts             rmb       32              ; the options of the path
                    rmb       450             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Prompt/        ; the module name
                    fcb       edition         ; the edition number

cr                  fcb       C$CR            ; ends the line after the key

* the start of the program. X points at the parameters, which are the
* text to show, and D is their size. The text goes to standard output
* with no carriage return, so the cursor stays after it
start               subd      #$0001          ; leave out the carriage return at the end
                    beq       readkey         ; branch if there is no text
                    clra                      ; the text is less than 256 characters
                    tfr       d,y             ; take its length
                    lda       #1              ; write to standard output
                    os9       I$Write         ; write the text
                    bcs       exit            ; branch if that failed

* read one key from standard error, as standard input may be a file.
* The key must not be shown, so echo is off for that time. It is
* always on after that, even if it was off before
readkey             ldd       #2*256+SS.Opt   ; standard error and its options
                    leax      devopts,u       ; point at the space for them
                    os9       I$GetStt        ; get them
                    bcs       exit            ; branch if that failed
                    clr       (PD.EKO-PD.OPT),x ; turn echo off
                    os9       I$SetStt        ; set the options
                    leax      inputbuf,u      ; point at the space for the key
                    ldy       #$0001          ; one key is enough
                    os9       I$Read          ; wait for it
                    clrb                      ; SS.Opt is zero and an error does not matter
                    leax      devopts,u       ; point at the options
                    inc       (PD.EKO-PD.OPT),x ; turn echo on
                    os9       I$SetStt        ; set the options
                    leax      cr,pcr          ; point at a carriage return
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; end the line
exit                os9       F$Exit          ; leave the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
