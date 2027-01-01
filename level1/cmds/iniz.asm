********************************************************************
* Iniz - Initialize a device
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   4      2003/01/13  Boisy G. Pitre
* Tightened code, changed behavior slightly.

                    nam       Iniz
                    ttl       Initialize a device

* Disassembled 98/09/10 22:56:37 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       4

lsize               equ       80              ; the longest line of names to read

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
rbuffer             rmb       lsize+1         ; the line of device names and one spare byte
stack               rmb       64              ; room for the stack
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Iniz/          ; the module name
                    fcb       edition         ; the edition number

* the program entry. X points at the parameters. With no parameters
* the device names are read from standard input
start               lda       ,x              ; get the first parameter character
                    cmpa      #C$CR           ; is the parameter line empty
                    beq       ReadnInz        ; branch if so to read the names instead

* attach every device named in the line at X. The devices are never
* detached, so each one stays initialized after the program ends.
* I$Attach leaves X just past the name
InizDev             lda       ,x+             ; get the next character of the list
                    cmpa      #C$CR           ; is this the end of the line
                    beq       ExitOk          ; branch if so as all the devices are done
                    cmpa      #C$SPAC         ; is it a space between names
                    beq       InizDev         ; branch if so to skip it
                    cmpa      #PDELIM         ; does the name start with a slash
                    beq       AttachIt        ; branch if so as X is already past it
                    leax      -1,x            ; step back to the first character of the name
AttachIt            clra                      ; any access mode will do
                    os9       I$Attach        ; initialize the device or count one more user
                    bcs       Exit            ; exit with the error if that failed
                    bra       InizDev         ; go on to the next name

* read one line of device names from standard input. Any lines after
* the first are not read
ReadnInz            clra                      ; read from standard input
                    leax      rbuffer,u       ; point at the read buffer
                    ldy       #lsize          ; the longest line to read
                    os9       I$ReadLn        ; read one line of names
                    bcc       InizDev         ; branch if a line was read to work through it
                    cmpb      #E$EOF          ; was it the end of the file
                    bne       Exit            ; exit with the error if not
ExitOk              clrb                      ; no error
Exit                os9       F$Exit          ; end the program

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
