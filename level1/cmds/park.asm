********************************************************************
* Park - Park a hard drive
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   2      2002/07/13  Boisy G. Pitre
* Changed name to a mixture of upper/lowercase.

                    nam       Park
                    ttl       Park a hard drive

* Disassembled 02/07/06 21:41:10 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; 1 includes the help text and 0 leaves it out

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
parmptr             rmb       2               ; where the next word of the parameters starts
devname             rmb       20              ; the name of the device
devbuff             rmb       502             ; the length of that name and then room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Park/          ; the module name
                    fcb       edition         ; the edition number

                    ifne      DOHELP          ; only with the help text
HelpMsg             fcb       C$LF            ; start with an empty line
                    fcc       "Use:  Park <devname> [...]" ; how to use it
                    fcb       C$LF            ; go to the next line
                    fcc       "      To park hard disk heads" ; what it does
                    fcb       C$LF            ; go to the next line
                    fcc       "      on inner track of drive" ; the rest of that
                    fcb       C$LF,C$CR       ; leave a line empty and end the text
HelpMsgL            equ       *-HelpMsg       ; its length
                    endc

* the text that comes after the name of a device
Parked              fcc       " has been parked. " ; shown if the drive is parked
                    fcb       C$CR            ; end of the line
ParkedLen           equ       *-Parked        ; its length

NoOpen              fcc       " cannot be opened." ; shown if the device cannot be opened
                    fcb       C$CR            ; end of the line
NoOpenL             equ       *-NoOpen        ; its length

NoPark              fcc       " has not been parked." ; shown if the driver cannot park the drive
                    fcb       C$CR            ; end of the line
NoParkL             equ       *-NoPark        ; its length

* the start of the program. X points at the parameters, which are the
* names of the devices to park. The status is zero even if one of them
* cannot be parked
start               bsr       SkipSpcs        ; skip the spaces before the first name
                    cmpa      #C$CR           ; are there no names
                    beq       ShowHelp        ; branch if so
NextDev             cmpa      #PDELIM         ; does a device name start here
                    bne       ShowHelp        ; branch if not
                    bsr       CopyDev         ; copy the name
                    lda       #READ.          ; the device is only read
                    os9       I$Open          ; open the whole device
                    bcs       OpenErr         ; branch if that failed
                    ldb       #SS.SQD         ; this parks the heads
                    os9       I$SetStt        ; ask the driver to do it
                    bcs       NotPark         ; branch if that failed
                    os9       I$Close         ; close the device
                    bsr       ShowDev         ; show its name
                    leax      >Parked,pcr     ; point at the text after it
                    ldy       #ParkedLen      ; get its length

* write the text at X to the path in A and go on to the next device
WriteMsg            os9       I$WritLn        ; write it
                    ldx       <parmptr        ; point at the next word
                    lda       ,x              ; get its first character
                    cmpa      #C$CR           ; is it the end of the line
                    bne       NextDev         ; branch if not
ExitOk              clrb                      ; there was no error
                    os9       F$Exit          ; leave the program
ShowHelp            equ       *               ; show the help text or just leave
                    ifne      DOHELP          ; only with the help text
                    lda       #2              ; write to standard error
                    leax      >HelpMsg,pcr    ; point at the text
                    ldy       #HelpMsgL       ; get its length
                    os9       I$WritLn        ; write it
                    endc
                    bra       ExitOk          ; leave the program

* show the name of the device. On return A is the path of standard
* error for the text that follows
ShowDev             leax      devname,u       ; point at the name
                    lda       #2              ; write to standard error
                    ldy       <devbuff        ; get its length
                    os9       I$Write         ; write it
                    rts                       ; return to the caller

* the errors for one device
OpenErr             bsr       ShowDev         ; show its name
                    leax      >NoOpen,pcr     ; point at the text after it
                    ldy       #NoOpenL        ; get its length
                    bra       WriteMsg        ; write it and go on

NotPark             os9       I$Close         ; close the device
                    bsr       ShowDev         ; show its name
                    leax      >NoPark,pcr     ; point at the text after it
                    ldy       #NoParkL        ; get its length
                    bra       WriteMsg        ; write it and go on

* skip spaces. X points at the text. On return A is the first
* character that is not a space and X points at it
SkipSpcs            lda       ,x              ; get the character
                    cmpa      #C$SPAC         ; is it a space
                    bne       SkipDone        ; branch if not
                    leax      1,x             ; step past it
                    bra       SkipSpcs        ; look at the next one

SkipDone            rts                       ; return to the caller

* copy the device name at X to devname and put an @ after it, which
* stands for the whole device. The length that is saved leaves out the
* @. On return X points at the copy, and parmptr at the next word. The
* length is not checked, and a name of more than 19 characters runs
* into devbuff
CopyDev             clrb                      ; start with zero
                    leay      devname,u       ; point at the space for the name
                    pshs      y               ; save that
CopyX2Y             lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space or the end of the line
                    bls       EndDev          ; branch if so
                    sta       ,y+             ; put it in the copy
                    incb                      ; count it
                    bra       CopyX2Y         ; go on to the next one

EndDev              lda       #PENTIR         ; this stands for the whole device
                    sta       ,y+             ; put it after the name
                    leax      -1,x            ; point back at the character after the name
                    bsr       SkipSpcs        ; skip the spaces there
                    stx       <parmptr        ; save where the next word starts
                    clra                      ; make a word of the length
                    std       <devbuff,u      ; save it
                    puls      pc,x            ; point at the copy and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
