********************************************************************
* go51 - The 51 column by 24 line video display
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??  ???
* From Dragon OS-9 Level One VR 01.02.00.

                    nam       go51
                    ttl       The 51 column by 24 line video display

* Disassembled 02/07/06 21:10:42 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
ioptr               rmb       2               ; the address of the KBVDIO module
drvrptr             rmb       2               ; the address of the drvr51 module
drvrsiz             rmb       2               ; the size of the drvr51 module
optbuf              rmb       32              ; the path options of standard output
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /go51/          ; the module name
                    fcb       edition         ; the edition number

* the names of the modules used. The new driver takes the name KBVDIO
* after the copy, so that the terminal descriptor still finds it
IOMod               fcs       /KBVDIO/        ; the name of the driver to be replaced
IOModL              equ       *-IOMod         ; the length of that name
Driver              fcs       /drvr51/        ; the name of the 51 column driver
Desc                fcs       /term/          ; the name of the terminal descriptor

* the program entry. The parameters are not used. Find the old driver
* and the new one, which must both be in memory already
start               leax      >IOMod,pcr      ; point at the name of the old driver
                    lbsr      DoLink          ; link to it
                    lbcs      Bye             ; branch if that failed
                    stx       ioptr,u         ; save the address of the old driver
                    lbsr      DoUnlink        ; only the address is needed
                    leax      >Driver,pcr     ; point at the name of the new driver
                    lbsr      DoLink          ; link to it
                    lbcs      Bye             ; branch if that failed
                    stx       drvrptr,u       ; save the address of the new driver
                    ldd       M$Size,x        ; get the size of the new driver
                    std       drvrsiz,u       ; save it for the copy

* copy the new driver over the old one with interrupts masked. The
* interrupt vector is first set to the alternate interrupt routine
                    pshs      u,cc            ; save the data area pointer and the interrupt masks
                    orcc      #IntMasks       ; keep interrupts out while the driver is replaced
                    ldx       >D.AltIRQ       ; get the alternate interrupt routine
                    stx       >D.IRQ          ; make it the interrupt routine
                    ldy       ioptr,u         ; copy to the old driver
                    ldx       drvrsiz,u       ; the number of bytes to copy
                    ldu       drvrptr,u       ; copy from the new driver
CopyDriverLoop      lda       ,u+             ; get the next byte of the new driver
                    sta       ,y+             ; store it over the old one
                    leax      -$01,x          ; count the byte
                    bne       CopyDriverLoop  ; loop until the whole module is copied

* set up the PIA control lines for sound. CA2 and CB2 of the first PIA
* go low, which selects the first sound source, and CB2 of the second
* PIA goes high, which turns the sound on. The CB1 interrupt of the
* first PIA, the field sync, is disabled
                    ldx       #$FF00          ; point at the first PIA
                    lda       $01,x           ; get control register A
                    ora       #$30            ; make CA2 an output set by bit 3
                    anda      #$F7            ; set CA2 low
                    sta       $01,x           ; store it to clear the low sound select line
                    lda       $03,x           ; get control register B
                    anda      #$F6            ; set CB2 low and disable the CB1 interrupt
                    ora       #$30            ; make CB2 an output set by bit 3
                    sta       $03,x           ; store it to clear the high sound select line
                    ldx       #$FF20          ; point at the second PIA
                    lda       $03,x           ; get control register B
                    ora       #$38            ; make CB2 an output and set it high
                    sta       $03,x           ; store it to turn the sound on
                    puls      u,cc            ; restore the data area pointer and the interrupt masks

* release the new driver and give the copy the old driver name. The
* module check value is not corrected
                    ldx       drvrptr,u       ; get the address of the new driver
                    lbsr      DoUnlink        ; it is no longer needed after the copy
                    ldx       ioptr,u         ; get the address of the replaced driver
                    ldd       M$Name,x        ; get the offset of its name
                    leax      d,x             ; point at the name
                    leay      >IOMod,pcr      ; point at the old driver name
                    ldb       #IOModL         ; the number of characters in it
CopyNameLoop        lda       ,y+             ; get the next character of the old name
                    sta       ,x+             ; store it over the new name
                    decb                      ; count the character
                    bne       CopyNameLoop    ; loop until the whole name is copied

* change the options of the open terminal path to allow lowercase and
* to have 24 lines on a page
                    lda       #$01            ; use the standard output path
                    ldb       #SS.Opt         ; ask for the path options
                    leax      optbuf,u        ; point at the options buffer
                    os9       I$GetStt        ; get the path options
                    bcs       Bye             ; branch if that failed
                    clr       (PD.UPC-PD.OPT),x ; allow lowercase on this path
                    lda       #24             ; the new screen has 24 lines
                    sta       (PD.PAG-PD.OPT),x ; make that the page length
                    lda       #$01            ; use the standard output path
                    ldb       #SS.Opt         ; set the path options
                    os9       I$SetStt        ; store the changed options
                    bcs       Bye             ; branch if that failed

* make the same changes in the terminal descriptor, for paths opened
* later
                    leax      >Desc,pcr       ; point at the terminal descriptor name
                    lda       #Devic+Objct    ; look for a device descriptor
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; link to the descriptor
                    tfr       u,x             ; keep its address
                    puls      u               ; restore the data area pointer
                    bcs       Bye             ; branch if the link failed
                    clr       <IT.UPC,x       ; allow lowercase on paths opened later
                    lda       #24             ; the new screen has 24 lines
                    sta       <IT.PAG,x       ; make that the page length for paths opened later
                    bsr       DoUnlink        ; the descriptor is no longer needed
                    clrb                      ; report no error

* end the program. B holds the status
Bye                 os9       F$Exit          ; end the program

* link to a device driver. X points at the name. Returns the module
* address in X, or the carry set and an error code in B. U is
* preserved
DoLink              pshs      u               ; save the data area pointer
                    lda       #Drivr+Objct    ; look for a device driver
                    os9       F$Link          ; link to the module
                    tfr       u,x             ; return its address in X
                    puls      pc,u            ; restore the data area pointer and return

* unlink the module at X. U is preserved
DoUnlink            pshs      u               ; save the data area pointer
                    tfr       x,u             ; pass the module address in U
                    os9       F$UnLink        ; unlink the module
                    puls      pc,u            ; restore the data area pointer and return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
