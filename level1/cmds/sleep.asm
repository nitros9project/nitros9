********************************************************************
* Sleep - Sleep for some ticks
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   2      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Sleep
                    ttl       Sleep for some ticks

* Disassembled 98/09/14 23:48:34 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
stack               rmb       450             ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /Sleep/         ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* number of ticks. Only the first five digits count. With no number D
* stays zero, and that makes the program sleep until it gets a signal
start               clra                      ; start with
                    clrb                      ; zero ticks
                    bsr       GetDigit        ; add the first digit
                    bsr       GetDigit        ; the second
                    bsr       GetDigit        ; the third
                    bsr       GetDigit        ; the fourth
                    bsr       GetDigit        ; and the fifth
                    tfr       d,x             ; take the number of ticks
                    os9       F$Sleep         ; sleep for that time
                    clrb                      ; there was no error
                    os9       F$Exit          ; leave the program

* multiply the number in D by ten and add the digit at X. X moves past
* it. If there is no digit at X both stay as they are
GetDigit            pshs      b,a             ; save the number
                    ldb       ,x              ; get a character
                    subb      #'0             ; make a number of it
                    bcs       DigitRet        ; branch if it is not a digit
                    cmpb      #9              ; is it more than nine
                    bhi       DigitRet        ; branch if so as it is not a digit
                    leax      1,x             ; step past it
                    pshs      b               ; save the digit
                    ldb       #10             ; multiply the high byte
                    mul                       ; by ten
                    stb       1,s             ; save that as the new high byte
                    lda       2,s             ; get the low byte
                    ldb       #10             ; multiply it
                    mul                       ; by ten
                    addb      ,s+             ; add the digit
                    adca      ,s              ; add the new high byte
                    std       ,s              ; save the new number
DigitRet            puls      pc,b,a          ; get the number and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
