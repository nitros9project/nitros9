********************************************************************
* Echo - Echo text
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Echo
                    ttl       Echo text

* Disassembled 98/09/10 22:44:14 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       5

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
stackarea           rmb       450             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Echo/          ; the module name
                    fcb       edition         ; the edition number

* write the parameters to standard output. X already points at them
* and D holds their length, with the carriage return that ends them
start               tfr       d,y             ; the parameter length is the number of characters to write
                    lda       #1              ; to standard output
                    os9       I$WritLn        ; write the parameters up to the carriage return
                    bcs       Exit            ; exit with the error if that failed
                    clrb                      ; no error
Exit                os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
