*******************************************************************
* Tsmon - Timesharing monitor
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.

                    nam       Tsmon
                    ttl       Timesharing monitor

* Disassembled 02/07/13 23:44:55 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       8

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
childid             rmb       1               ; the process number of the login program
parmptr             rmb       2               ; the parameters
parmlen             rmb       2               ; their size
inbuff              rmb       451             ; the character that was read and then the stack
size                equ       .               ; the size of the data area

name                fcs       /Tsmon/         ; the module name
                    fcb       edition         ; the edition number

Login               fcc       "LOGIN"         ; the program to run for each user
LoginPrm            fcb       C$CR            ; its parameters, which are empty

* a signal, such as the break key, must not end the monitor
IcptRtn             rti                       ; go on with the program

* the start of the program. X points at the parameters and D is their
* size. If they have the name of a device, the three standard paths go
* there
start               stx       <parmptr        ; save the parameters
                    std       <parmlen        ; save their size
                    leax      <IcptRtn,pcr    ; point at the signal routine
                    os9       F$Icpt          ; catch signals

* open the device again for each user
NextUser            ldx       <parmptr        ; get the parameters
                    ldd       <parmlen        ; get their size
                    cmpd      #2              ; is there more than a carriage return
                    bcs       WaitKey         ; branch if not to stay on this device
                    lda       ,x              ; get the first character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       WaitKey         ; branch if so
                    clra                      ; standard input
                    os9       I$Close         ; close it
                    lda       #UPDAT.         ; open it for reading and writing
                    os9       I$Open          ; open the device, which gets the path that is free now
                    bcs       Exit            ; branch if that failed
                    inca                      ; standard output
                    os9       I$Close         ; close it
                    inca                      ; standard error
                    os9       I$Close         ; close it
                    clra                      ; copy standard input
                    os9       I$Dup           ; to standard output
                    bcs       Exit            ; branch if that failed
                    os9       I$Dup           ; and to standard error
                    bcs       Exit            ; branch if that failed

* wait until somebody hits the enter key, and then run login
WaitKey             clra                      ; read from standard input
                    leax      inbuff,u        ; point at the buffer
                    ldy       #1              ; take only the carriage return
                    os9       I$ReadLn        ; wait for it
                    bcs       NextUser        ; branch if that failed to open the device again
                    lda       #Objct          ; any type of module in machine code
                    clrb                      ; no more memory than it asks for
                    leax      <Login,pcr      ; point at its name
                    leau      <LoginPrm,pcr   ; point at its parameters
                    ldy       #0              ; there are none
                    os9       F$Fork          ; start it
                    bcs       NextUser        ; branch if that failed to start again
                    sta       <childid        ; save its process number
WaitChild           os9       F$Wait          ; wait for a program to end
                    cmpa      <childid        ; is it the one from here
                    bne       WaitChild       ; branch if not
                    bra       NextUser        ; wait for the next user

Exit                os9       F$Exit          ; leave the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
