********************************************************************
* DTerm - Simple serial terminal for SCF devices
*
* Usage: dterm [/dev] [text]
*
* Opens /dev (default /T1) and connects it to the console.
* If text is given, DTerm sends it to the device, followed by CR.
* Example: dterm /t1 ATDT bbs.example.com:23
* The shell reads "&" as "run in background". Do not put "&" in
* the text; type commands such as AT&K4 in DTerm.
*
* The console is slower than 9600 baud. The driver sends XOFF when
* its receive queue fills, so set the modem to obey XON/XOFF from
* the computer (AT&K4 on the XRoar modem), or data is lost.
*
* Press BREAK to get the menu:
*   Q      quit (the call stays up)
*   H      hang up the modem (+++ then ATH)
*   BREAK  send the BREAK code ($05)
*   other  go back to the terminal
* CTRL-BREAK sends ESC.
*
* Incoming ANSI sequences are converted to CoHR codes: cursor
* position, cursor moves, clear screen, clear line, reverse and
* underline. Other sequences are discarded. CP437 line drawing
* characters are shown as | - + #.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2026/12/05  Claude
* First version, for the Dragon 64 6551 port.

                    nam       DTerm
                    ttl       Simple serial terminal

                  IFP1
                    use       defsfile
                  ENDC

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

NPARMS              equ       8         ANSI parameters kept
INSZ                equ       64        bytes read from device in one call
OUTSZ               equ       256       console output buffer (must be 256)
STACKSZ             equ       256

                    mod       eom,name,tylg,atrv,start,size

                    org       0
t1path              rmb       1         device path number
cmdmode             rmb       1         1 = menu shown, wait for key
astate              rmb       1         ANSI parser state (0-3)
npar                rmb       1         index of current ANSI parameter
digit               rmb       1
rep                 rmb       1
incnt               rmb       1         bytes left in inbuf
outcnt              rmb       1         bytes in outbuf (wraps at 256)
busy                rmb       1         something happened in this pass
saved               rmb       1         bit 0 path 0, bit 1 path 1, bit 2 device
kbchar              rmb       1
dialptr             rmb       2
params              rmb       NPARMS
opt0                rmb       32        saved options of path 0
opt1                rmb       32        saved options of path 1
optt                rmb       32        saved options of the device
work                rmb       32
inbuf               rmb       INSZ
outbuf              rmb       OUTSZ
                    rmb       STACKSZ
size                equ       .

name                fcs       /DTerm/
                    fcb       edition

defdev              fcc       "/T1"
                    fcb       C$CR

banner              fcc       "DTerm 1 - BREAK for menu"
                    fcb       C$CR,C$LF
bannerl             equ       *-banner

menumsg             fcb       C$CR,C$LF
                    fcc       "Q quit, H hang up, BREAK send BREAK, other: back"
                    fcb       C$CR,C$LF
menul               equ       *-menumsg

hupmsg              fcb       C$CR,C$LF
                    fcc       "Hanging up..."
                    fcb       C$CR,C$LF
hupl                equ       *-hupmsg

byemsg              fcb       C$CR,C$LF
                    fcc       "DTerm ends"
                    fcb       C$CR,C$LF
byel                equ       *-byemsg

plus3               fcc       "+++"
athcmd              fcc       "ATH"
                    fcb       C$CR

icpt                rti

********************************************************************
* Entry: X = parameters, U = data area
start               clra
                    leay      ,u
                    ldb       #params+NPARMS ; clear the small variables
clrv                sta       ,y+
                    decb
                    bne       clrv
                    pshs      x
                    leax      icpt,pcr
                    os9       F$Icpt
                    puls      x
                    lbsr      skipsp
                    cmpa      #'/       ; device name given?
                    beq       opendev
                    pshs      x
                    leax      defdev,pcr
                    lda       #UPDAT.
                    os9       I$Open
                    puls      x
                    bra       opened
opendev             lda       #UPDAT.
                    os9       I$Open    ; x moves past the name
opened              bcc       opened2
                    os9       F$Exit
opened2             sta       <t1path
                    lbsr      skipsp
                    stx       <dialptr

* Set raw options on the console paths and the device
                    clra
                    leax      opt0,u
                    lbsr      rawopt
                    bcs       raw1
                    lda       #%001
                    ora       <saved
                    sta       <saved
raw1                lda       #1
                    leax      opt1,u
                    lbsr      rawopt
                    bcs       raw2
                    lda       #%010
                    ora       <saved
                    sta       <saved
raw2                lda       <t1path
                    leax      optt,u
                    lbsr      rawopt
                    lbcs      exit
                    lda       #%100
                    ora       <saved
                    sta       <saved

                    leax      banner,pcr
                    ldy       #bannerl
                    lbsr      print

* Send the text from the command line, if there is some
                    ldx       <dialptr
                    lda       ,x
                    cmpa      #C$CR
                    beq       mainlp
                    pshs      x
dlen                lda       ,x+
                    cmpa      #C$CR
                    bne       dlen
                    tfr       x,d
                    subd      ,s        ; length with the CR
                    tfr       d,y
                    puls      x
                    lda       <t1path
                    os9       I$Write

********************************************************************
* Main loop
mainlp              clr       <busy
                    lda       <t1path
                    ldb       #SS.Ready
                    os9       I$GetStt
                    bcs       chkkbd
                    tstb
                    bne       rdcnt
                    incb
rdcnt               cmpb      #INSZ
                    bls       rddev
                    ldb       #INSZ
rddev               clra
                    tfr       d,y
                    lda       <t1path
                    leax      inbuf,u
                    os9       I$Read
                    bcs       chkkbd
                    tfr       y,d
                    stb       <incnt
                    lbsr      filter
                    inc       <busy

chkkbd              clra
                    ldb       #SS.Ready
                    os9       I$GetStt
                    bcs       idle
                    clra
                    leax      kbchar,u
                    ldy       #1
                    os9       I$Read
                    bcs       idle
                    bsr       dokey
                    inc       <busy
idle                tst       <busy
                    bne       mainlp
                    ldx       #1
                    os9       F$Sleep
                    bra       mainlp

* Skip spaces at X; return A = first other character
skipsp              lda       ,x+
                    cmpa      #C$SPAC
                    beq       skipsp
                    leax      -1,x
                    rts

********************************************************************
* Handle one key in kbchar
dokey               lda       <kbchar
                    tst       <cmdmode
                    bne       menukey
                    cmpa      #$05      ; break?
                    beq       showmenu
sendkey             lda       <t1path
                    leax      kbchar,u
                    ldy       #1
                    os9       I$Write
                    rts
showmenu            inc       <cmdmode
                    leax      menumsg,pcr
                    ldy       #menul
                    bra       print
menukey             clr       <cmdmode
                    cmpa      #$05
                    beq       sendkey
                    anda      #$DF      ; to upper case
                    cmpa      #'Q
                    beq       quit
                    cmpa      #'H
                    beq       hangup
                    rts

hangup              leax      hupmsg,pcr
                    ldy       #hupl
                    bsr       print
                    ldx       #60       ; guard time, 1.2 s at 50 Hz
                    os9       F$Sleep
                    leax      plus3,pcr
                    ldy       #3
                    lda       <t1path
                    os9       I$Write
                    ldx       #60
                    os9       F$Sleep
                    leax      athcmd,pcr
                    ldy       #4
                    lda       <t1path
                    os9       I$Write
                    rts

quit                leax      byemsg,pcr
                    ldy       #byel
                    bsr       print
                    clrb

* Restore the options, close the device and exit with error B
exit                pshs      b
                    lda       <saved
                    bita      #%100
                    beq       ex1
                    lda       <t1path
                    leax      optt,u
                    bsr       setopt
ex1                 lda       <saved
                    bita      #%010
                    beq       ex2
                    lda       #1
                    leax      opt1,u
                    bsr       setopt
ex2                 lda       <saved
                    bita      #%001
                    beq       ex3
                    clra
                    leax      opt0,u
                    bsr       setopt
ex3                 lda       <t1path
                    os9       I$Close
                    puls      b
                    os9       F$Exit

* Write Y bytes at X to path 1
print               lda       #1
                    os9       I$Write
                    rts

setopt              ldb       #SS.Opt
                    os9       I$SetStt
                    rts

* Save the options of path A at X, then turn off echo, line feed,
* pause, upper case, signal keys and EOF on it.
rawopt              pshs      a,x
                    ldb       #SS.Opt
                    os9       I$GetStt
                    bcs       rawx
                    lda       ,x        ; only for SCF paths
                    cmpa      #DT.SCF
                    bne       rawok
                    leay      work,u
                    ldb       #32
rawcp               lda       ,x+
                    sta       ,y+
                    decb
                    bne       rawcp
                    leay      work,u
                    clr       PD.UPC-PD.OPT,y
                    clr       PD.EKO-PD.OPT,y
                    clr       PD.ALF-PD.OPT,y
                    clr       PD.PAU-PD.OPT,y
                    clr       PD.EOF-PD.OPT,y
                    clr       PD.PSC-PD.OPT,y
                    clr       PD.INT-PD.OPT,y
                    clr       PD.QUT-PD.OPT,y
                    lda       ,s
                    leax      work,u
                    ldb       #SS.Opt
                    os9       I$SetStt
                    bra       rawx
rawok               clrb
rawx                puls      a,x,pc

********************************************************************
* Output buffer. Y = next free byte in outbuf.

* Put A in the output buffer; keep B and X
putc                sta       ,y+
                    inc       <outcnt
                    bne       putcx
                    bsr       flush
putcx               rts

* Write the output buffer to path 1; keep D and X
flush               pshs      d,x
                    leax      outbuf,u
                    pshs      x
                    tfr       y,d
                    subd      ,s++
                    beq       flushx
                    tfr       d,y
                    lda       #1
                    os9       I$Write
flushx              leay      outbuf,u
                    clr       <outcnt
                    puls      d,x,pc

********************************************************************
* Send incnt bytes from inbuf through the ANSI filter to the console
filter              leax      inbuf,u
                    leay      outbuf,u
                    clr       <outcnt
filtlp              tst       <incnt
                    beq       flush
                    lda       ,x+
                    dec       <incnt
                    bsr       fchar
                    bra       filtlp

* One character in A
fchar               ldb       <astate
                    beq       st0
                    decb
                    lbeq      st1
                    decb
                    lbeq      st2
                    clr       <astate   ; state 3: drop one character
                    rts

* State 0: normal text
st0                 cmpa      #$1B
                    bne       st0a
                    ldb       #1
                    stb       <astate
                    rts
st0a                cmpa      #$7F
                    bhi       hibyte
                    beq       drop
                    cmpa      #C$SPAC
                    bhs       putc
                    cmpa      #$09      ; tab: CoHR $09 is cursor up
                    bne       st0b
                    lda       #C$SPAC
                    bra       putc
st0b                cmpa      #$07
                    beq       putc
                    cmpa      #$08
                    beq       putc
                    cmpa      #$0A
                    beq       putc
                    cmpa      #$0C
                    beq       putc
                    cmpa      #$0D
                    beq       putc
drop                rts

* Bytes $80-$FF: CP437 line drawing to ASCII
hibyte              ldb       #'|
                    cmpa      #$B3
                    beq       hput
                    cmpa      #$BA
                    beq       hput
                    ldb       #'-
                    cmpa      #$C4
                    beq       hput
                    cmpa      #$CD
                    beq       hput
                    ldb       #'#
                    cmpa      #$B0
                    blo       hdot
                    cmpa      #$B2
                    bls       hput
                    cmpa      #$DB
                    blo       hplus
                    cmpa      #$DF
                    bls       hput
hdot                ldb       #'.
                    bra       hput
hplus               ldb       #'+
hput                tfr       b,a
                    lbra      putc

* State 1: after ESC
st1                 clr       <astate
                    cmpa      #'[
                    bne       st1a
                    ldb       #2
                    stb       <astate
                    clr       <npar
                    pshs      x
                    leax      params,u
                    ldb       #NPARMS
st1clr              clr       ,x+
                    decb
                    bne       st1clr
                    puls      x,pc
st1a                cmpa      #'(
                    beq       st1s
                    cmpa      #')
                    bne       st1b
st1s                ldb       #3
                    stb       <astate
                    rts
st1b                cmpa      #'c       ; reset: clear the screen
                    bne       drop
                    lda       #$0C
                    lbra      putc

* State 2: in a CSI sequence
st2                 cmpa      #'0
                    blo       st2a
                    cmpa      #'9
                    bhi       st2a
                    suba      #'0
                    sta       <digit
                    pshs      x
                    leax      params,u
                    ldb       <npar
                    abx
                    lda       ,x
                    ldb       #10
                    mul
                    tsta
                    bne       st2sat
                    addb      <digit
                    bcs       st2sat
                    stb       ,x
                    puls      x,pc
st2sat              ldb       #255
                    stb       ,x
                    puls      x,pc
st2a                cmpa      #';
                    bne       st2b
                    ldb       <npar
                    cmpb      #NPARMS-1
                    bhs       st2r
                    incb
                    stb       <npar
st2r                rts
st2b                cmpa      #$40      ; private and middle bytes: stay
                    blo       st2r
                    clr       <astate
                    cmpa      #$7E
                    bhi       st2r
                    cmpa      #'H
                    beq       cup
                    cmpa      #'f
                    beq       cup
                    cmpa      #'J
                    beq       ed
                    cmpa      #'K
                    beq       el
                    cmpa      #'m
                    beq       sgr
                    ldb       #$09      ; coHR up
                    cmpa      #'A
                    beq       move
                    ldb       #$0A      ; down
                    cmpa      #'B
                    beq       move
                    ldb       #$06      ; right
                    cmpa      #'C
                    beq       move
                    ldb       #$08      ; left
                    cmpa      #'D
                    beq       move
                    rts

* Cursor move: send B n times
move                lda       <params
                    bne       move1
                    inca
move1               cmpa      #80
                    bls       move2
                    lda       #80
move2               sta       <rep
movelp              tfr       b,a
                    lbsr      putc
                    dec       <rep
                    bne       movelp
                    rts

* Cursor position: ESC [ row ; col H
cup                 lda       #$02
                    lbsr      putc
                    lda       <params+1
                    beq       cup1
                    deca
cup1                cmpa      #50
                    bls       cup2
                    lda       #50
cup2                adda      #C$SPAC
                    lbsr      putc
                    lda       <params
                    beq       cup3
                    deca
cup3                cmpa      #23
                    bls       cup4
                    lda       #23
cup4                adda      #C$SPAC
                    lbra      putc

* Erase in display
ed                  lda       <params
                    cmpa      #2
                    bne       ed0
                    lda       #$0C
                    lbra      putc
ed0                 tsta
                    bne       edx
                    lda       #$0B
                    lbra      putc
edx                 rts

* Erase in line
el                  lda       <params
                    bne       el2
                    lda       #$04
                    lbra      putc
el2                 cmpa      #2
                    bne       edx
                    lda       #$03
                    lbra      putc

* Select graphic rendition: reverse and underline only
sgr                 clr       <rep
sgrlp               ldb       <rep
                    pshs      x
                    leax      params,u
                    lda       b,x
                    puls      x
                    bsr       sgr1
                    inc       <rep
                    lda       <rep
                    cmpa      <npar
                    bls       sgrlp
                    rts
sgr1                tsta
                    bne       sgr4
                    ldb       #'G       ; reverse off
                    bsr       escb
                    ldb       #'I       ; underline off
                    bra       escb
sgr4                ldb       #'H
                    cmpa      #4
                    beq       escb
                    ldb       #'F
                    cmpa      #7
                    beq       escb
                    ldb       #'I
                    cmpa      #24
                    beq       escb
                    ldb       #'G
                    cmpa      #27
                    beq       escb
                    rts
escb                lda       #$1B
                    lbsr      putc
                    tfr       b,a
                    lbra      putc

                    emod
eom                 equ       *
                    end
