********************************************************************
* CPUType - Identify 6809 or 6309
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??  Alan DeKok
* Started.
*
*   2      2003/04/02  Boisy G. Pitre
* Fixed a crash bug on 6809, now just reports 6809 message on a 6809.
*
*   3      2003/04/23  Rodney V. Hamilton
* Rearranged code, used short offsets.

                    nam       CPUType
                    ttl       Identify 6809 or 6309

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+Rev
rev                 set       $00
edition             set       3

                    org       0               ; the data area
                    rmb       $0100           ; room for the stack
size                equ       .               ; the size of the data area

                    mod       eom,name,tylg,atrv,start,size ; module header

name                fcs       /CPUType/       ; module name
                    fcb       edition         ; edition number

c.6809              fcc       /CPU: 6809/     ; the message for a 6809
                    fcb       C$CR            ; end of the message

c.6309              fcc       /CPU: 6309, running in / ; the first half of the message for a 6309
L6309               equ       *-c.6309        ; its length

m.6809              fcc       /6809 mode./    ; the second half in emulation mode
                    fcb       C$CR            ; end of the message

m.6309              fcc       /6309 native mode./ ; the second half in native mode
                    fcb       C$CR            ; end of the message

* the start of the program
* find out whether this is a 6309 or a 6809
Start               ldd       #$FFFF          ; make sure that D is not zero
                    leax      <c.6809,pc      ; point at the message for a 6809
                    fdb       $104F           ; CLRD on a 6309 but a 6809 ignores the first byte and does only CLRA
                    tstb                      ; is B still not zero
                    bne       print           ; branch if so as this is a 6809
is.6309             leax      <c.6309,pc      ; point at the message for a 6309
                    ldy       #L6309          ; all of it
                    lda       #1              ; standard output
                    os9       I$Write         ; print the first half

* only a 6309 gets here
* find out whether it is in native mode by returning from a made up interrupt,
* which takes 14 bytes from the stack in native mode and 12 in emulation mode
                    pshs      cc,dp,x,y,u     ; save every register but D
                    fdb       $1038           ; PSHSW to save W as well
                    leay      <native,pc      ; the program counter to use in native mode
                    leax      <emulate,pc     ; the program counter to use in emulation mode
                    pshs      x,y             ; save them where the return will find them
                    pshs      cc,d,dp,x,y,u   ; add the rest of a frame for a return from interrupt
                    orcc      #Entire         ; set the entire bit though the copy of CC above is already saved
                    rti                       ; native mode takes two more bytes so it returns to the other address

emulate             leas      2,s             ; drop the address for native mode
                    clrb                      ; not in native mode
                    fcb       $8C             ; skip the next two bytes by making them the operand of a compare
native              ldb       #1              ; in native mode
                    puls      u               ; get back W
                    fdb       $1F36           ; TFR U,W to restore it
                    puls      cc,dp,x,y,u     ; restore the other registers

emumsg              leax      <m.6809,pc      ; point at the second half for emulation mode
                    tstb                      ; is this native mode
                    beq       print           ; branch if not
                    leax      <m.6309,pc      ; point at the second half for native mode

print               ldy       #$0100          ; more than the length of any message
                    lda       #1              ; standard output
                    os9       I$WritLn        ; print it as far as the carriage return
                    clrb                      ; no error
                    os9       F$Exit          ; exit

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
