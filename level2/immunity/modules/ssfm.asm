********************************************************************
* ssfm.asm - V9958 (SuperSprite-FM+) screens inside CoVDG
*
* DRAFT: lwasm syntax, NOT assembled, NOT tested.
*
* Included at the end of covdg.asm when assembled with -DSSFM=1. VTIO
* links a module named CoVDG for every device whose parity byte has bit 7
* clear, so a V9958 screen has to be a "personality" of CoVDG. The
* descriptor of a V9958 screen sets bit 6 of its parity byte (V.TYPE),
* and bit 5 for 80 columns (40 otherwise). The hooks in covdg.asm test
* that bit at Init, Term, Write, GetStat, SetStat and the select entry.
*
* SSFM=1: one extra V9958 screen (/V9, page 0) next to the VDG consoles.
* SSFM=3: like SSFM=1 (one /V9), but the screen is a bitmap (G4 for 40
* columns, G6 for 80) drawn by vdpgfx.asm instead of vdp9958.asm, with
* 16 colours per character. Only the IFEQ SSFM-3 blocks below differ.
* SSFM=2: every VDG-type console (/Term and /V1../V7) is a V9958 screen,
* in its own VRAM page, n*$2000 with n = 0 for /Term and 1-7 for /V1-/V7.
* All screens share one geometry, V9COLS (40 or 80), because the VDP has a
* single mode. The VDG keeps running (it still drives the clock); only the
* picture is routed away.
*
* A V9958 text screen uses none of the VDG graphics statics, so the few
* variables it needs live in unused VD.* fields.
********************************************************************

V9.Cols             equ       VD.Col    40 or 80 (also what SS.ScSiz returns)
V9.CurX             equ       VD.GCrsX  cursor column, 0-based
V9.CurY             equ       VD.GCrsY  cursor row, 0-based
V9.CurSv            equ       VD.CChar  screen code hidden under the cursor
V9.CurOn            equ       VD.CColr  0 = cursor off
V9.VNest            equ       VD.FFFlg  VdpOpen nesting depth
V9.SvCC             equ       VD.FF1    interrupt masks at the outer VdpOpen
V9.SvSlot           equ       VD.FF2    MPI slot at the outer VdpOpen (SLOTSW=1)
V9.Base             equ       VD.FFMem  2 bytes: VRAM address of this screen's page
V9.Page             equ       VD.FFSPt  screen number 0-7
V9.R7               equ       VD.Msk1   R#7: text colour (high nibble) / background
V9.Attr             equ       VD.Msk2   text attributes: $80 = reverse video (SSFM=3 also
*                                       $40 transparent characters, $20 bold)
V9.Alt              equ       VD.MCol   1 = characters are flagged (alternate colours)
V9.AltUsed          equ       VD.MCol2  1 = some cell of the screen may be flagged
V9.R12              equ       VD.PMask  R#12: alternate text / background colours
V9.St               equ       VD.FF6    escape-sequence state, see V9Swallow
V9.Skip             equ       VD.FFSTp  2 bytes: parameter bytes still to swallow

* Working area, device window and scratch (VD.Palet is 16 unused bytes,
* VD.HR2 / VD.HR3 / VD.MTabl / VD.PixBt are unused too). Coordinates are
* screen cells.
V9.AX               equ       VD.Palet  working area: column, row, width, height
V9.AY               equ       VD.Palet+1
V9.AW               equ       VD.Palet+2
V9.AH               equ       VD.Palet+3
V9.DX               equ       VD.Palet+4 device window: column, row, width, height
V9.DY               equ       VD.Palet+5
V9.DW               equ       VD.Palet+6
V9.DH               equ       VD.Palet+7
V9.OvTop            equ       VD.Palet+8 2 bytes: top overlay record in VRAM (0 = none)
V9.BAl              equ       VD.Palet+10 1 = area aligned to 8 columns (flags movable)
V9.NX               equ       VD.Palet+11 new area being set: column, row, width, height
V9.NY               equ       VD.Palet+12
V9.NW               equ       VD.Palet+13
V9.NH               equ       VD.Palet+14
V9.Err              equ       VD.PlFlg  error code to return with the last byte of a command
V9.Lop              equ       VD.SType  SSFM=3: LSet, logical operation 0-3 (V9958 IMP, AND, OR, EOR)
V9.CLop             equ       VD.Palet+15 ... applied to the drawing being done (0 otherwise)
V9.PatG             equ       VD.CFlg1  SSFM=3: Pattern group (0 = none) and buffer
V9.PatB             equ       VD.DGBuf
V9.PatW             equ       VD.HR2+2  the pattern tile's width while drawing (0 = none)
V9.PatH             equ       VD.HR3+2  ... and height
V9.FnH              equ       VD.FFMsk  SSFM=3: the selected font's first line, high
V9.FnL              equ       VD.CrsAL  ... and low byte (0 = the built-in font)
V9.WX               equ       VD.SBAdd  current window (device window or top overlay):
V9.WY               equ       VD.SBAdd+1 column, row, width, height
V9.WW               equ       VD.AGBuf
V9.WH               equ       VD.AGBuf+1
V9.OvEnd            equ       VD.MTabl  2 bytes: first free byte of the overlay save area
V9.Sv               equ       VD.HiRes  save switch of the OWSet being read
V9.OvR7             equ       VD.NChr2+1 SSFM=3: the colours of the OWSet being read
*                                       ($7E, $7F: free; the Level 2 VTIO uses the
*                                       static up to $37 and from $100)
V9.Hi               equ       VD.Blk    address bit 16 for VdpSetWr/Rd (4 or 0)
V9.SHi              equ       VD.GBuff  ditto for VdpChunk's source
V9.DHi              equ       VD.NBlk   ditto for VdpChunk's destination
V9.RMode            equ       VD.Mode   rectangle transfer: 0 save, 1 restore
V9.RRow             equ       VD.Chr1
V9.RPtr             equ       VD.ScrnA  2 bytes: save-area pointer for the cells
V9.RFPtr            equ       VD.ScrnE  2 bytes: ... for the flag bytes
V9.RFl              equ       VD.Alpha  1 = flag bytes are transferred too
V9.CwClr            equ       VD.TFlg1  1 = CWArea clears the whole window
V9.Brd              equ       VD.NChr2+2 SSFM=3: border colour + $10 (0 = it follows the background)
V9.R7Hw             equ       VD.CrsrA  SSFM=3: the border R#7 should show + $10 (0 = not yet set)
*                                       (VD.CrsrA is CoVDG's VDG cursor; from $80
*                                       up is VTIO's keyboard buffer, ReadBuf)
V9.T1               equ       VD.HR2    scratch, 2 bytes
V9.T2               equ       VD.HR3    scratch, 2 bytes
V9.T4               equ       VD.PixBt  scratch, 1 byte

                  IFEQ    SSFM-2
V9ALL               equ       1         every console is a V9958 screen
                  ELSE
V9ALL               equ       0
                  ENDC

                    IFNDEF    SSFMDBG
SSFMDBG             equ       0         1 = route the monitor to the V9958 at INIZ /V9
                  ENDC

                  IFEQ    SSFM-3
                    use       vdpgfx.asm
                  ELSE
                    use       vdp9958.asm
                  ENDC

********************************************************************
* Init - entered from the hook at the top of CoVDG's Init, with
* U,Y,X already pushed (we return through them).
********************************************************************
V9Init
                  IFNE    V9ALL
                    lda       #V9COLS   ; one geometry for all screens (build option)
                  ELSE
                    ldb       <V.TYPE,u
                    lda       #40
                    bitb      #$20
                    beq       V9I1
                    lda       #80
V9I1
                  ENDC
                    sta       <V9.Cols,u
                    lda       #V9COL
                    sta       <V9.R7,u  ; default text / background colours
                  IFEQ    SSFM-3
                    anda      #$0F      ; the border follows the background from
                    ora       #$10      ; the start (VdpSelPage, V9ApplyR7)
                    sta       V9.R7Hw,u
                  ENDC
                    lda       #V9ALT
                    sta       <V9.R12,u ; default alternate colours
                    lda       #V9CWCLR
                    sta       <V9.CwClr,u
                    lda       <V9.Cols,u
                    sta       <V9.AW,u  ; the working area and the device window are
                    sta       <V9.DW,u  ; the whole screen
                    sta       <V9.WW,u
                    lda       #V9ROWS
                    sta       <V9.AH,u
                    sta       <V9.DH,u
                    sta       <V9.WH,u
                    lda       #1
                    sta       <V9.BAl,u
                  IFNE    V9ALL
                    lda       <V.PORT+1,u ; device address low byte: $C0 = /Term,
                    suba      #A.TermV&$FF ; $C1-$C7 = /V1-/V7
                    anda      #7
                    sta       <V9.Page,u ; screen number
                    asla
                    asla
                    asla
                    asla
                    asla                ; n*32 = high byte of n*$2000
                    clrb
                    std       <V9.Base,u
                  ENDC
                    ldd       <V9.Base,u
                    addd      #16
                    std       <V9.OvEnd,u ; first record of the overlay save area
                    lda       #V9ROWS
                    sta       <VD.Row,u
                    lda       #1
                    sta       <VD.Rdy,u ; device ready
*                               VD.Start (= V.InfVld) is set at SS.Open, not
*                               here: see V9SetStat
                    sta       <V9.CurOn,u ; cursor on
                    leax      <VD.NChar,u ; where VTIO stores parameter bytes
                    stx       <VD.EPlt1,u
                    stx       <VD.EPlt2,u
                  IFNE    V9ALL
                    tst       <V9.Page,u
                    bne       V9I2
                    lbsr      VdpInitMode ; first screen (/Term): program the VDP once
                    lbsr      VdpInitPage
                    lbsr      VdpShow   ; and show it, so the console is visible
                    bra       V9I3
V9I2                lbsr      VdpInitPage ; other screens: only their own page
V9I3
                  ELSE
                    lbsr      VdpInitMode
                    lbsr      VdpInitPage
                  IFNE    SSFMDBG
                    lbsr      VdpShow   ; debug: show the V9958 right away
                  ENDC
                  ENDC
                    ldu       <D.CCMem  ; global memory
                    ldb       <G.BCFFlg,u
                    orb       #$02      ; flag VDGINT found, as CoVDG's Init does
                    stb       <G.BCFFlg,u
                    clrb
                    puls      pc,u,y,x

* Term - entered with U,Y,X pushed; ClrStat clears the statics and returns
V9Term
                    clr       <VD.Start,u ; no screen in use (CoVDG's Term does the same)
                    lbra      ClrStat

* Select entry (A = function code). 0 = this screen becomes the active
* one: point the VDP at its page and route the monitor to the V9958.
* Nothing else applies to a text screen (1 = update mouse packet).
V9Spec
                    tsta
                    bne       V9Sp9
                  IFEQ    SSFM-3
                    lbsr      VdpSelO   ; (also from VTIO's interrupt while a
                  ELSE                  ; long command lets interrupts in)
                    lbsr      VdpOpen
                    lbsr      VdpSelPage
                    lbsr      VdpClose
                  ENDC
                    lbsr      VdpShow
V9Sp9               clrb
                    rts

********************************************************************
* Write - A = character. VTIO has already gathered the parameter bytes
* of $02 (2), $05 and $1B (1) before calling here.
********************************************************************
V9Write
                    cmpa      #$20
                    blo       V9Ctl
                    lbsr      VdpPutChar
                    clrb
                    rts

V9Ctl               leax      V9Tbl,pcr
                    lsla
                    ldd       a,x
                    jmp       d,x

V9Tbl               fdb       V9Nop-V9Tbl $00
                    fdb       V9Home-V9Tbl $01 home cursor
                    fdb       V9XY-V9Tbl $02 move cursor
                    fdb       V9DelL-V9Tbl $03 delete line
                    fdb       V9EOL-V9Tbl $04 erase to end of line
                    fdb       V9Crsr-V9Tbl $05 cursor on/off
                    fdb       V9Right-V9Tbl $06
                    fdb       V9Nop-V9Tbl $07 bell (VTIO)
                    fdb       V9Left-V9Tbl $08
                    fdb       V9Up-V9Tbl $09
                    fdb       V9Down-V9Tbl $0A
                    fdb       V9EOS-V9Tbl $0B erase to end of screen
                    fdb       V9Cls-V9Tbl $0C clear screen
                    fdb       V9CR-V9Tbl $0D
                    fdb       V9Nop-V9Tbl $0E-$1A: graphics codes, not supported
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Esc-V9Tbl $1B escape
                    fdb       V9Nop-V9Tbl $1C-$1E
                    fdb       V9Nop-V9Tbl
                    fdb       V9Nop-V9Tbl
                    fdb       V9Attr-V9Tbl $1F attributes (VTIO has gathered the byte)

V9Nop               clrb
                    rts

V9Run               lbsr      VdpDo
                    clrb
                    rts

V9Home              leay      OpHome,pcr
                    bra       V9Run
V9DelL              leay      OpDelLine,pcr
                    bra       V9Run
V9EOL               leay      OpEraseEOL,pcr
                    lbra      V9Run
V9Right             leay      OpRight,pcr
                    lbra      V9Run
V9Left              leay      OpLeft,pcr
                    lbra      V9Run
V9Up                leay      OpUp,pcr
                    lbra      V9Run
V9Down              leay      OpDown,pcr
                    lbra      V9Run
V9EOS               leay      OpEraseEOS,pcr
                    lbra      V9Run
V9Cls               leay      OpCls,pcr
                    lbra      V9Run
V9CR                leay      OpCR,pcr
                    lbra      V9Run

* $02 col row: VTIO gathers the two bytes (ASCII + $20) into VD.NChar and
* VD.NChr2 and calls V9DoXY through the vector set by GChar.
V9XY                ldb       #2
                    leax      V9DoXY,pcr
                    lbra      GChar

V9DoXY              ldb       <VD.NChr2,u ; row
                    subb      #$20
                    lda       <VD.NChar,u ; column
                    suba      #$20
                    leay      OpGoto,pcr
                    lbra      V9Run

* $05 x: cursor off (x = $20) or on (anything else)
V9Crsr              lda       <VD.NChar,u
                    suba      #$20
                    sta       <V9.CurOn,u
                    leay      OpNone,pcr
                    lbra      V9Run

********************************************************************
* $1F x: VTIO has gathered x into VD.NChar. $20 turns reverse video on,
* $21 off. $24 flags the characters printed from now on (alternate colours
* or blink, 80 columns only), $25 stops. $30 inserts a line, $31 deletes
* one. Underline ($22, $23) is accepted and ignored.
********************************************************************
V9Attr              lda       <VD.NChar,u
                    cmpa      #$20
                    beq       V9RevOn
                    cmpa      #$21
                    beq       V9RevOff
                    cmpa      #$24
                    beq       V9AltOn
                    cmpa      #$25
                    beq       V9AltOff
                    cmpa      #$30
                    beq       V9Ins
                    cmpa      #$31
                    lbne      V9Nop
                    leay      OpDelLn,pcr
                    lbra      V9Run
V9Ins               leay      OpInsLn,pcr
                    lbra      V9Run
V9AltOn             lda       #1
                    sta       <V9.Alt,u
                    sta       <V9.AltUsed,u
                    clrb
                    rts
V9AltOff
                    clr       <V9.Alt,u
                    clrb
                    rts
                  IFEQ    SSFM-3
V9RevOn             lda       <V9.Attr,u ; (bits 6, 5: TCharSw, BoldSw)
                    ora       #$80
                    sta       <V9.Attr,u
                    clrb
                    rts
V9RevOff            lda       <V9.Attr,u
                    anda      #$7F
                    sta       <V9.Attr,u
                    clrb
                    rts
                  ELSE
V9RevOn             lda       #$80
                    sta       <V9.Attr,u
                    clrb
                    rts
V9RevOff
                    clr       <V9.Attr,u
                    clrb
                    rts
                  ENDC

********************************************************************
* $1B x ...: VTIO has gathered x (the command) into VD.NChar; the rest
* of the parameters have to be requested with GChar. GChar's buffer holds
* two bytes, so longer parameter lists are swallowed two bytes at a time
* by V9Swallow, without storing them.
*
* Honoured: $20 DWSet (area and colours), $21 Select, $22 OWSet, $23 OWEnd,
*   $25 CWArea,
*   $30 DefColr, $31 Palette, $32 FColor, $33 BColor.
*   SSFM=3 only: $35 ScaleSw; $40-$4B SetDPtr, RSetDPtr, Point, RPoint, Line, RLine,
*   LineM, RLineM, Box, RBox, Bar, RBar, $4F FFill, $50 Circle, $51
*   Ellipse, $52 Arc3P, $53 FCircle, $54 FEllipse (see V9Draw); $2E Pattern, $2F LSet; $3A Font; $39 GCSet, $4E PutGC; $3C TCharSw, $3D BoldSw; $29 DfnGPBuf, $2A KilBuf, $2B GPLoad,
*   $2C GetBlk, $2D PutBlk. $4C-$4E are swallowed as before.
* Private commands (not in the manual; $28, $37, $38, $3B and $3E are
* unused there), parameters are raw bytes (no +$20 offset):
*   $1B $28 n          CWArea clears the whole window (n <> 0)
*   $1B $3E reg val    writes a VDP register
*   $1B $3B hi lo val  writes a VRAM byte
*   $1B $38 hi lo      prints the VRAM byte at $hilo as two hex digits
*   $1B $37            prints Alt, AltUsed, Cols, Page and Attr (hex)
* Accepted without effect, so their bytes are not printed: all the others
* listed in V9EscTab (border colour, windows, working area, buffers,
* fonts, drawing, ...).
********************************************************************
V9Esc               lda       <VD.NChar,u
                    cmpa      #$20
                    lbeq      V9DWSet
                    cmpa      #$21
                    lbeq      L0209     ; coVDG's Select code, with A = $21
                    cmpa      #$22
                    lbeq      V9OWSet
                    cmpa      #$23
                    lbeq      V9OWEnd
                    cmpa      #$25
                    lbeq      V9CWArea
                    cmpa      #$28
                    lbeq      V9CwClrCmd
                    cmpa      #$2B
                    lbeq      V9GPLoad
                    cmpa      #$30
                    lbeq      V9DefCol
                    cmpa      #$31
                    lbeq      V9Palette
                    cmpa      #$32
                    lbeq      V9FColor
                    cmpa      #$33
                    lbeq      V9BColor
                    cmpa      #$37
                    lbeq      V9Stat
                    cmpa      #$38
                    lbeq      V9VDump
                    cmpa      #$3B
                    lbeq      V9VPoke
                    cmpa      #$3E
                    lbeq      V9RPoke
                  IFEQ    SSFM-3
                    cmpa      #$29
                    lbeq      V9Dfn     ; dfngpbuf
                    cmpa      #$2A
                    lbeq      V9Kil     ; kilbuf
                    cmpa      #$2C
                    lbeq      V9Get     ; getblk
                    cmpa      #$2D
                    lbeq      V9Put     ; putblk
                    cmpa      #$35
                    lbeq      V9Scl     ; scalesw
                    cmpa      #$2F
                    lbeq      V9LSet    ; lset
                    cmpa      #$2E
                    lbeq      V9Pat     ; pattern
                    cmpa      #$3A
                    lbeq      V9Font    ; font
                    cmpa      #$39
                    lbeq      V9GCSet   ; gcset
                    cmpa      #$3C
                    lbeq      V9TChar   ; tcharsw
                    cmpa      #$34
                    lbeq      V9Bord    ; border
                    cmpa      #$3D
                    lbeq      V9Bold    ; boldsw
                    cmpa      #$40      ; $40-$52: draw pointer, point, line,
                    blo       V9Ec1     ; box, bar, fill, circle, ellipse, arc
                    cmpa      #$54      ; ($53, $54: filled circle, ellipse)
                    lbls      V9Draw
V9Ec1
                  ENDC
                    cmpa      #$20
                    lblo      V9Nop
                    cmpa      #$52
                    lbhi      V9Nop
                    suba      #$20
                    leax      V9EscTab,pcr
                    ldb       a,x       ; number of parameter bytes
                    lbeq      V9Nop
                    clra
                    clr       <V9.St,u
                    lbra      V9Swallow

* Number of parameter bytes of $1B $20 ... $1B $52 (from the NitrOS-9
* windowing manual). $2B (GPLoad) is variable and handled separately.
V9EscTab
                    fcb       8,0,7,0,0,4,0,0 ; $20-$27
                    fcb       0,4,2,0,10,6,2,1 ; $28-$2F
                    fcb       0,2,1,1,1,1,1,0 ; $30-$37
                    fcb       0,2,2,0,1,1,0,1 ; $38-$3F
                    fcb       4,4,4,4,4,4,4,4 ; $40-$47
                    fcb       4,4,4,4,0,0,4,0 ; $48-$4F
                    fcb       2,4,12    ; $50-$52

********************************************************************
* V9Swallow - swallow D parameter bytes (they have to arrive before the
* next command), two at a time because GChar's buffer holds two bytes.
* V9.St says what follows when they are all in:
*   0 nothing, 1 DWSet: read the two colour bytes, 2 GPLoad: read the
*   two length bytes and swallow that many.
********************************************************************
V9Swallow
                    std       <V9.Skip,u
V9SwLp              ldd       <V9.Skip,u
                    lbeq      V9SwEnd
                    cmpd      #2
                    blo       V9Sw1
                    ldb       #2
                    bra       V9SwG
V9Sw1               ldb       #1
V9SwG               pshs      b
                    ldd       <V9.Skip,u
                    subb      ,s
                    sbca      #0
                    std       <V9.Skip,u
                    puls      b
                    leax      V9SwNext,pcr
                    lbra      GChar     ; gather B bytes, then continue at V9SwNext

V9SwNext
                    lbra      V9SwLp

V9SwEnd             lda       <V9.St,u
                    lbeq      V9SwFin   ; plain swallow finished
                    cmpa      #1
                    beq       V9SwDW
                    ldb       #2        ; gpload: the length bytes
                    leax      V9GpLen,pcr
                    lbra      GChar
V9SwDW              ldb       #2        ; dwset: PRN1 and PRN2
                    leax      V9DwCol,pcr
                    lbra      GChar

* End of a command: return the error code left in V9.Err (illegal window
* definition for DWSet, illegal coordinates or no memory for OWSet), if any.
V9SwFin             ldb       <V9.Err,u
                    lbeq      V9Nop
                    clr       <V9.Err,u
                    orcc      #1        ; carry set, B = the error code
                    rts

* $1B $20 STY CPX CPY SZX SZY PRN1 PRN2 PRN3: the rectangle CPX,CPY,SZX,SZY
* becomes the device window and the working area (cleared, cursor at its
* top left). STY is ignored (every screen is a text page). A rectangle that
* does not fit on the screen is ignored. PRN1 and PRN2 set the colours.
V9DWSet             ldb       #1        ; sty
                    leax      V9Dw1,pcr
                    lbra      GChar

V9Dw1               ldb       #2        ; cpx CPY
                    leax      V9Dw2,pcr
                    lbra      GChar

V9Dw2               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2        ; szx SZY
                    leax      V9Dw3,pcr
                    lbra      GChar

V9Dw3               ldd       <VD.NChar,u
                    std       <V9.NW,u
                    lda       <V9.NW,u
                    beq       V9Dw3e
                    lda       <V9.NH,u
                    beq       V9Dw3e
                    lda       <V9.NX,u
                    adda      <V9.NW,u
                    bcs       V9Dw3e
                    cmpa      <V9.Cols,u
                    bhi       V9Dw3e
                    lda       <V9.NY,u
                    adda      <V9.NH,u
                    bcs       V9Dw3e
                    cmpa      #V9ROWS
                    bhi       V9Dw3e
                    leay      OpSetDW,pcr
                    lbsr      VdpDo
                    bra       V9Dw4
V9Dw3e              lda       #E$IWDef  ; invalid: the error is returned with the last
                    sta       <V9.Err,u ; byte of the command
V9Dw4               lbsr      V9SetPag
                    ldb       #2        ; prn1 PRN2
                    leax      V9DwCol,pcr
                    lbra      GChar

* $1B $28 n (private): n <> 0: CWArea clears the whole window,
* n = 0: it leaves the text as it is (CoWin's behaviour).
V9CwClrCmd
                    ldb       #1
                    leax      V9CwC1,pcr
                    lbra      GChar
V9CwC1              lda       <VD.NChar,u
                    beq       V9CwC2
                    lda       #1
V9CwC2              sta       <V9.CwClr,u
                    clrb
                    rts

* $1B $25 CPX CPY SZX SZY (CWArea): the working area becomes this rectangle,
* relative to the current window (the device window or the top overlay);
* cursor to its top left. An empty rectangle, or one outside the window, is
* an illegal window definition
* (error returned, nothing changed). The same for a DWSet that does not fit
* on the screen.
V9CWArea
                    ldb       #2
                    leax      V9Cw1,pcr
                    lbra      GChar

V9Cw1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2
                    leax      V9Cw2,pcr
                    lbra      GChar

V9Cw2               ldd       <VD.NChar,u
                    std       <V9.NW,u
                    lda       <V9.NW,u
                    beq       V9Cw8
                    lda       <V9.NH,u
                    beq       V9Cw8
                    lda       <V9.NX,u
                    adda      <V9.NW,u
                    bcs       V9Cw8
                    cmpa      <V9.WW,u
                    bhi       V9Cw8
                    lda       <V9.NY,u
                    adda      <V9.NH,u
                    bcs       V9Cw8
                    cmpa      <V9.WH,u
                    bhi       V9Cw8
                    leay      OpSetCW,pcr
                    lbsr      VdpDo
                    lbsr      V9SetPag
                    clrb
                    rts
V9Cw8               comb                ; illegal window definition (the rectangle is
                    ldb       #E$IWDef  ; empty or outside the device window)
                    rts

* $1B $22 SVS CPX CPY SZX SZY PRN1 PRN2 (OWSet): open an overlay window on
* the rectangle CPX,CPY,SZX,SZY, relative to the device window. With SVS <> 0
* the area under it is saved and the overlay cleared; with SVS = 0 neither.
* With SSFM=3, PRN1 and PRN2 are the overlay's foreground and background,
* as on the CoCo 3, and OWEnd gives the parent its colours back; the text
* screens ignore them (an overlay uses its parent's colours). Illegal coordinates, or
* no room left to save the area, are returned as errors.
V9OWSet             ldb       #1        ; svs
                    leax      V9Ow1,pcr
                    lbra      GChar

V9Ow1               lda       <VD.NChar,u
                    sta       <V9.Sv,u
                    ldb       #2        ; cpx CPY
                    leax      V9Ow2,pcr
                    lbra      GChar

V9Ow2               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2        ; szx SZY
                    leax      V9Ow3,pcr
                    lbra      GChar

                  IFEQ    SSFM-3
V9Ow3               ldd       <VD.NChar,u
                    std       <V9.NW,u
                    ldb       #2        ; prn1 PRN2
                    leax      V9Ow5,pcr
                    lbra      GChar

V9Ow5               ldd       <VD.NChar,u ; the overlay's colours, as V9.R7
                    anda      #$0F
                    lsla
                    lsla
                    lsla
                    lsla
                    andb      #$0F
                    pshs      b
                    ora       ,s+
                    sta       <V9.OvR7,u
                    lda       <V9.NW,u
                    beq       V9Ow3e
                    lda       <V9.NH,u
                    beq       V9Ow3e
                    lda       <V9.NX,u
                    adda      <V9.NW,u
                    bcs       V9Ow3e
                    cmpa      <V9.DW,u
                    bhi       V9Ow3e
                    lda       <V9.NY,u
                    adda      <V9.NH,u
                    bcs       V9Ow3e
                    cmpa      <V9.DH,u
                    bhi       V9Ow3e
                    leay      OpOvSet,pcr
                    lbsr      VdpDo
                    lbsr      V9SetPag
                    lbra      V9SwFin
V9Ow3e              lda       #E$ICoord
                    sta       <V9.Err,u
                    lbra      V9SwFin
                  ELSE
V9Ow3               ldd       <VD.NChar,u
                    std       <V9.NW,u
                    lda       <V9.NW,u
                    beq       V9Ow3e
                    lda       <V9.NH,u
                    beq       V9Ow3e
                    lda       <V9.NX,u
                    adda      <V9.NW,u
                    bcs       V9Ow3e
                    cmpa      <V9.DW,u
                    bhi       V9Ow3e
                    lda       <V9.NY,u
                    adda      <V9.NH,u
                    bcs       V9Ow3e
                    cmpa      <V9.DH,u
                    bhi       V9Ow3e
                    leay      OpOvSet,pcr
                    lbsr      VdpDo
                    lbsr      V9SetPag
                    bra       V9Ow4
V9Ow3e              lda       #E$ICoord
                    sta       <V9.Err,u
V9Ow4               ldb       #2        ; prn1 PRN2 (ignored)
                    leax      V9OwCol,pcr
                    lbra      GChar

V9OwCol             lbra      V9SwFin
                  ENDC

* $1B $23 (OWEnd): close the top overlay window. Illegal window definition
* if there is none (the current window is the device window).
V9OWEnd             ldd       <V9.OvTop,u
                    beq       V9Oe8
                    leay      OpOvEnd,pcr
                    lbsr      VdpDo
                    lbsr      V9SetPag
                  IFEQ    SSFM-3
                    lbsr      V9ApplyR7 ; the border, back to the parent's
                  ENDC
                    clrb
                    rts
V9Oe8               comb
                    ldb       #E$IWDef
                    rts

* V9SetPag: SCF pauses output every PD.PAG lines, counting down V.LINE.
* After the area's height changes, set both to it for this device, and
* for every path open on it, as CoWin does.
V9SetPag
                    lda       <V9.AH,u
                    sta       V.LINE,u
                    ldx       V.PDLHd,u
V9Pg1               beq       V9Pg9
                    sta       PD.PAG,x
                    ldx       PD.PLP,x
                    bra       V9Pg1
V9Pg9               rts

V9DwCol
                  IFEQ    SSFM-3
                    tst       <V9.Err,u ; dwset was refused: no colours, no border
                    bne       V9Dc1
                  ENDC
                    ldd       <VD.NChar,u ; a = foreground, B = background (palette #)
                    anda      #$0F
                  IFNE    V9FG0
                    bne       V9Fa
                    lda       #8        ; foreground 0 -> entry 8
V9Fa
                  ENDC
                    asla
                    asla
                    asla
                    asla
                    andb      #$0F
                    pshs      b
                    ora       ,s+
                    sta       <V9.R7,u
                    lbsr      V9ApplyR7
                  IFEQ    SSFM-3
* In a bitmap the colours belong to the pixels: OpSetDW cleared the screen
* in the old background, so clear it again in the new one.
                    leay      OpDWCol,pcr
                    lbsr      VdpDo
V9Dc1
                  ENDC
                    clr       <V9.St,u
                  IFEQ    SSFM-3
                    ldb       #1        ; prn3: the border
                    leax      V9DwBd,pcr
                    lbra      GChar
                  ELSE
                    ldd       #1        ; prn3 (border): swallow
                    lbra      V9Swallow
                  ENDC

                  IFEQ    SSFM-3
* $1B $2B GRP BFN STY HSX LSX HSY LSY HBL LBL data...: GPLoad (vdpgfx.asm:
* OpGPHead makes the buffer and a staging area, OpGPData stores the data
* as it comes, OpGPConv turns it into our pixels at the end). Data that
* cannot be loaded (system groups, errors) is swallowed.
V9GPLoad            ldb       #2        ; grp BFN
                    leax      V9Gl1,pcr
                    lbra      GChar
V9Gl1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #1        ; sty
                    leax      V9Gl2,pcr
                    lbra      GChar
V9Gl2               lda       <VD.NChar,u
                    sta       <V9.NW,u
                    ldb       #2        ; hsx LSX
                    leax      V9Gl3,pcr
                    lbra      GChar
V9Gl3               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    ldb       #2        ; hsy LSY
                    leax      V9Gl4,pcr
                    lbra      GChar
V9Gl4               ldd       <VD.NChar,u
                    std       <V9.GY,u
                    ldb       #2        ; hbl LBL
                    leax      V9Gl5,pcr
                    lbra      GChar
V9Gl5               leay      OpGPHead,pcr
                    lbsr      VdpDoNC
                    ldd       <V9.Skip,u
                    beq       V9GlSw    ; not loaded: swallow the data
V9Gl6               ldd       <V9.GY,u  ; bytes still to come
                    beq       V9Gl9
                    cmpd      #1
                    beq       V9Gl7
                    ldb       #2
                    bra       V9Gl8
V9Gl7               ldb       #1
V9Gl8               leax      V9GlD,pcr
                    lbra      GChar
V9GlD               leay      OpGPData,pcr
                    lbsr      VdpDoNC
                    bra       V9Gl6
V9Gl9               leay      OpGPConv,pcr
                    lbsr      VdpDoNC
                    lbra      V9SwFin   ; returns the error, if any
V9GlSw              clr       <V9.St,u
                    ldd       <V9.GY,u
                    lbra      V9Swallow ; then V9SwFin returns the error, if any
                  ELSE
* $1B $2B GRP BFN STY HSX LSX HSY LSY HBL LBL data...: swallowed
V9GPLoad
                    lda       #2
                    sta       <V9.St,u
                    ldd       #7
                    lbra      V9Swallow
                  ENDC

V9GpLen             clr       <V9.St,u
                    ldd       <VD.NChar,u ; hbl:LBL = number of data bytes
                    lbra      V9Swallow

                  IFEQ    SSFM-3
* $1B $51 HBRx LBRx HBRy LBRy: ellipse around the draw pointer (radii).
* $1B $40-$4B HBX LBX HBY LBY: SetDPtr, Point, Line, LineM, Box, Bar with
* window coordinates (CoCo 3 pixels); the odd codes (RSetDPtr, RPoint,
* RLine, RLineM, RBox, RBar) take signed offsets from the draw pointer
* instead. Only SetDPtr and LineM move the draw pointer (LineM to the end
* point); Line, Box and Bar leave it where it was.
V9Draw              cmpa      #$4E
                    lbeq      V9PutGC   ; putgc: four parameter bytes
                    cmpa      #$53
                    lbeq      V9FCirc   ; filled circle: two parameter bytes
                    cmpa      #$54
                    beq       V9DrA     ; filled ellipse: four bytes
                    cmpa      #$52
                    lbeq      V9Arc     ; arc3p: twelve parameter bytes
                    cmpa      #$50
                    lbeq      V9Circ    ; circle has two parameter bytes
                    cmpa      #$51
                    beq       V9DrA     ; ellipse: four bytes, like the others
                    cmpa      #$4F
                    lbeq      V9FFill   ; ffill: no parameters
                    cmpa      #$4B
                    lbhi      V9Dr0     ; $4c-$4E: not supported here yet
V9DrA               sta       <V9.St,u  ; the command, while the parameters arrive
                    ldb       #2        ; hbx LBX
                    leax      V9Dr1,pcr
                    lbra      GChar

V9Dr1               ldd       <VD.NChar,u
                    std       <V9.Skip,u ; x
                    ldb       #2        ; hby LBY
                    leax      V9Dr2,pcr
                    lbra      GChar

V9Dr2               ldd       <VD.NChar,u ; y
                    ldx       <V9.Skip,u ; x
                    pshs      d
                    lda       <V9.St,u
                    cmpa      #$51      ; ellipse: radii, not offsets
                    beq       V9Dr2a
                    bita      #1        ; odd code: relative
V9Dr2a              puls      d         ; (PULS keeps the flags)
                    beq       V9Dr3
                    addd      <V9.DPY,u
                    pshs      d
                    tfr       x,d
                    addd      <V9.DPX,u
                    tfr       d,x
                    puls      d
V9Dr3               std       <V9.GY,u
                    stx       <V9.GX,u
                    lda       <V9.St,u
                    clr       <V9.St,u
                    anda      #$FE
                    cmpa      #$50      ; (ellipses: radii, not a point)
                    beq       V9Dr4
                    cmpa      #$54
                    beq       V9Dr4
                    ldx       <V9.GX,u  ; as CoWin: a point outside the
                    ldy       <V9.GY,u  ; window is refused, nothing drawn
                    lbsr      V9InWin   ; and the draw pointer unchanged
                    bcs       V9DrBad
V9Dr4
                    cmpa      #$40
                    beq       V9DrSet   ; setdptr
                    cmpa      #$42
                    beq       V9DrPt    ; point
                    cmpa      #$50
                    beq       V9DrEl    ; ellipse (radii in V9.GX, V9.GY)
                    cmpa      #$54
                    beq       V9DrFE    ; filled ellipse
                    cmpa      #$48
                    bhs       V9DrRc    ; box or Bar
                    leay      OpLine,pcr ; line or LineM
                    lbsr      V9DoP     ; (preserves A)
                    cmpa      #$46
                    bne       V9DrEnd   ; line: the pointer stays
V9DrSet             ldd       <V9.GX,u
                    std       <V9.DPX,u
                    ldd       <V9.GY,u
                    std       <V9.DPY,u
V9DrEnd             clrb
                    rts
V9DrBad             ldb       #E$ICoord
                    orcc      #1
                    rts

* V9InWin: X,Y = window coordinates -> carry set if outside the window
* (0 to logical width-1, height-1; negative values are huge here).
* Preserves D, X, Y.
V9InWin             pshs      d
                    lbsr      VdpLW
                    pshs      d
                    cmpx      ,s++
                    bhs       V9Iw9
                    lbsr      VdpLH
                    pshs      d
                    cmpy      ,s++
                    bhs       V9Iw9
                    andcc     #$FE
                    puls      d,pc
V9Iw9               orcc      #1
                    puls      d,pc
V9DrPt              leay      OpPoint,pcr
                    lbsr      V9DoP
                    clrb
                    rts
V9DrRc              leay      OpRect,pcr ; a = $48 box, $4A bar
                    lbsr      V9DoP
                    clrb
                    rts
V9DrEl              leay      OpEllipse,pcr
                    lbsr      V9DoP
                    clrb
                    rts
V9DrFE              leay      OpEllFill,pcr
                    lbsr      V9DoP
                    clrb
                    rts

* $1B $52 HBRx LBRx HBRy LBRy HX01 LX01 HY01 LY01 HX02 LX02 HY02 LY02:
* Arc3P. Two bytes at a time: the radii go to V9.GX/GY, the line's first
* point to V9.NX and V9.NW (free between commands), the second point's X to
* V9.Skip; its Y is still in VD.NChar when OpArc runs.
V9Arc               ldb       #2
                    leax      V9Ar1,pcr
                    lbra      GChar
V9Ar1               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    ldb       #2
                    leax      V9Ar2,pcr
                    lbra      GChar
V9Ar2               ldd       <VD.NChar,u
                    std       <V9.GY,u
                    ldb       #2
                    leax      V9Ar3,pcr
                    lbra      GChar
V9Ar3               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2
                    leax      V9Ar4,pcr
                    lbra      GChar
V9Ar4               ldd       <VD.NChar,u
                    std       <V9.NW,u
                    ldb       #2
                    leax      V9Ar5,pcr
                    lbra      GChar
V9Ar5               ldd       <VD.NChar,u
                    std       <V9.Skip,u
                    ldb       #2
                    leax      V9Ar6,pcr
                    lbra      GChar
V9Ar6               leay      OpArc,pcr
                    lbsr      V9DoP
                    lbra      V9SwFin   ; returns E$ICoord if the line was refused

* Get/Put buffers. Parameters two bytes at a time: GRP BFN go to V9.NX and
* V9.NY, coordinates to V9.GX/GY and V9.Skip; the last pair is still in
* VD.NChar when the operation runs. Errors come back through V9SwFin.
* $1B $29 GRP BFN HBL LBL: DfnGPBuf
V9Dfn               ldb       #2
                    leax      V9Df1,pcr
                    lbra      GChar
V9Df1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2
                    leax      V9Df2,pcr
                    lbra      GChar
V9Df2               leay      OpDfnGP,pcr
                    lbra      V9GpGo
* $1B $2A GRP BFN: KilBuf (BFN 0: the whole group)
V9Kil               ldb       #2
                    leax      V9Kl1,pcr
                    lbra      GChar
V9Kl1               leay      OpKilBuf,pcr
                    bra       V9GpGo
* $1B $2C GRP BFN HBX LBX HBY LBY HSX LSX HSY LSY: GetBlk
V9Get               ldb       #2
                    leax      V9Gt1,pcr
                    lbra      GChar
V9Gt1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2
                    leax      V9Gt2,pcr
                    lbra      GChar
V9Gt2               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    ldb       #2
                    leax      V9Gt3,pcr
                    lbra      GChar
V9Gt3               ldd       <VD.NChar,u
                    std       <V9.GY,u
                    ldb       #2
                    leax      V9Gt4,pcr
                    lbra      GChar
V9Gt4               ldd       <VD.NChar,u
                    std       <V9.Skip,u
                    ldb       #2
                    leax      V9Gt5,pcr
                    lbra      GChar
V9Gt5               leay      OpGetBlk,pcr
                    bra       V9GpGo
* $1B $2D GRP BFN HBX LBX HBY LBY: PutBlk
V9Put               ldb       #2
                    leax      V9Pt1,pcr
                    lbra      GChar
V9Pt1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    ldb       #2
                    leax      V9Pt2,pcr
                    lbra      GChar
V9Pt2               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    ldb       #2
                    leax      V9Pt3,pcr
                    lbra      GChar
V9Pt3               leay      OpPutBlk,pcr
                    lbsr      V9DoL     ; PutBlk follows LSet too
                    lbra      V9SwFin
V9GpGo              lbsr      VdpDo
                    lbra      V9SwFin   ; returns the operation's error, if any

* V9DoL: VdpDo for a drawing command, with the LSet logical operation
* (V9.CLop is 0 for everything else: text, FFill, GetBlk, GPLoad).
* Preserves A.
V9DoL               ldb       <V9.Lop,u
                    stb       <V9.CLop,u
                    lbsr      VdpDo
                    clr       <V9.CLop,u
                    rts

* V9DoP: V9DoL for the commands that also follow Pattern (all the drawing
* commands but PutBlk): the tile is prepared first, then put away.
* Preserves A.
V9DoP               tst       <V9.PatG,u
                    beq       V9DoL     ; no pattern
                    pshs      d,y
                    leay      OpPatOn,pcr
                    lbsr      VdpDo
                    puls      d,y
                    bsr       V9DoL
                    clr       <V9.PatW,u
                    rts

* $1B $2E GRP BFN: Pattern, GRP 0 = none. E$BadBuf if there is no such
* buffer.
V9Pat               ldb       #2
                    leax      V9Pq1,pcr
                    lbra      GChar
V9Pq1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    tsta
                    bne       V9Pq2
                    clr       <V9.PatG,u
                    clrb
                    rts
V9Pq2               leay      OpPatSel,pcr
                    lbsr      VdpDoNC
                    lbra      V9SwFin

* $1B $3A GRP BFN: Font, a font GPLoaded into group 200 (GRP 0: back to
* the built-in font). E$BadBuf if there is no such font.
V9Font              ldb       #2
                    leax      V9Fo1,pcr
                    lbra      GChar
V9Fo1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    tsta
                    bne       V9Fo2
                    clr       <V9.FnH,u
                    clr       <V9.FnL,u
                    clrb
                    rts
V9Fo2               leay      OpFntSel,pcr
                    lbsr      VdpDoNC
                    lbra      V9SwFin

* V9R7Shd: V9.R7Hw = the border R#7 must show + $10: the Border colour if
* one was set, else the background; but while an overlay is open, a border
* that follows the background keeps the device window's (left unchanged).
V9R7Shd             ldb       <V9.Brd,u
                    bne       V9Rs1
                    ldb       <V9.OvTop,u
                    orb       <V9.OvTop+1,u
                    bne       V9Rs9
                    ldb       <V9.R7,u
V9Rs1               andb      #$0F
                    orb       #$10
                    stb       V9.R7Hw,u
V9Rs9               rts

* $1B $34 PRN: Border. The V9958 border (R#7 bits 3-0) gets its own colour,
* and the screen's side margins are painted in it; until a Border (or a
* DWSet) the border follows the background, as before.
V9Bord              ldb       #1
                    leax      V9Bd1,pcr
                    lbra      GChar
V9Bd1               bsr       V9BdSet
                    clrb
                    rts
* the last byte of DWSet: its border, unless DWSet was refused; the error,
* if any, is returned here
V9DwBd              tst       <V9.Err,u
                    bne       V9Db9
                    bsr       V9BdSet
V9Db9               lbra      V9SwFin
V9BdSet             lda       <VD.NChar,u
                    anda      #$0F
                    ora       #$10
                    sta       <V9.Brd,u
                    lbsr      V9ApplyR7
                    leay      VdpMarg,pcr
                    lbra      VdpDo

* $1B $3C SW: TCharSw, 1 = characters drawn without their background;
* $1B $3D SW: BoldSw, 1 = bold characters (V9.Attr bits $40, $20)
V9TChar             ldb       #1
                    leax      V9Tc1,pcr
                    lbra      GChar
V9Tc1               ldb       #$40
                    bra       V9AtSw
V9Bold              ldb       #1
                    leax      V9Bo1,pcr
                    lbra      GChar
V9Bo1               ldb       #$20
V9AtSw              lda       <VD.NChar,u
                    beq       V9AtOff
                    orb       <V9.Attr,u
                    stb       <V9.Attr,u
                    clrb
                    rts
V9AtOff             comb
                    andb      <V9.Attr,u
                    stb       <V9.Attr,u
                    clrb
                    rts

* $1B $39 GRP BFN: GCSet, the graphics cursor's shape (GRP 0: none)
V9GCSet             ldb       #2
                    leax      V9Gs1,pcr
                    lbra      GChar
V9Gs1               ldd       <VD.NChar,u
                    std       <V9.NX,u
                    leay      OpGCSet,pcr
                    lbsr      VdpDoNC
                    lbra      V9SwFin

* $1B $4E HBX LBX HBY LBY: PutGC, the graphics cursor to a window point
* (in the window's own pixels, wrapping round past an edge: see OpPutGC)
V9PutGC             ldb       #2
                    leax      V9Pc1,pcr
                    lbra      GChar
V9Pc1               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    ldb       #2
                    leax      V9Pc2,pcr
                    lbra      GChar
V9Pc2               ldd       <VD.NChar,u
                    std       <V9.GY,u
                    clr       <V9.St,u
                    leay      OpPutGC,pcr
                    lbsr      VdpDoNC
                    clrb
                    rts

* $1B $2F LOP: LSet, 0 = store, 1 = AND, 2 = OR, 3 = XOR (only the low
* two bits are used)
V9LSet              ldb       #1
                    leax      V9Ls1,pcr
                    lbra      GChar
V9Ls1               lda       <VD.NChar,u
                    anda      #3
                    sta       <V9.Lop,u
                    clrb
                    rts

* $1B $4F: FFill, flood fill from the draw pointer in the foreground colour
V9FFill             leay      OpFFill,pcr
                    lbsr      V9DoP     ; Pattern and LSet too
                    clrb
                    rts

* $1B $50 HBR LBR: circle of radius R around the draw pointer
V9Circ              ldb       #2
                    leax      V9Ci1,pcr
                    lbra      GChar
V9Ci1               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    asra
                    rorb                ; cowin draws circles R wide, R/2 high
                    std       <V9.GY,u
                    lbra      V9DrEl

* $1B $53 HBR LBR: filled circle around the draw pointer (R wide, R/2 high)
V9FCirc             ldb       #2
                    leax      V9Fc1,pcr
                    lbra      GChar
V9Fc1               ldd       <VD.NChar,u
                    std       <V9.GX,u
                    asra
                    rorb
                    std       <V9.GY,u
                    lbra      V9DrFE

* $1B $35 BSW: ScaleSw, 00 = off (window pixels), else on (0-639, 0-191)
V9Scl               ldb       #1
                    leax      V9Sc1,pcr
                    lbra      GChar
V9Sc1               clr       <V9.NoScl,u
                    tst       <VD.NChar,u
                    bne       V9Sc2
                    inc       <V9.NoScl,u
V9Sc2               clrb
                    rts

* $1B $4C-$4F: swallow their parameters as before ($4F FFill has none)
V9Dr0               suba      #$20
                    leax      V9EscTab,pcr
                    ldb       a,x
                    lbeq      V9Nop
                    clra
                    clr       <V9.St,u
                    lbra      V9Swallow
                  ENDC

* $1B $30: default palette
V9DefCol
                    lbsr      VdpOpen
                    lbsr      VdpPalette
                  IFEQ    SSFM-3
                    lbsr      VdpPsDef
                  ENDC
                    lbsr      VdpClose
                    clrb
                    rts

* $1B $31 PRN CTN: palette register PRN := CoCo 3 colour CTN.
* SSFM=3 also takes $1B $31 $80+PRN RB 0G: the V9958's own colour (3 bits
* each of red, blue; green), as an MSX palette gives it.
V9Palette
                    ldb       #2
                    leax      V9DoPal,pcr
                    lbra      GChar

V9DoPal             ldd       <VD.NChar,u
                  IFEQ    SSFM-3
                    tsta                ; PRN $80-$8F (SSFM=3's own): CTN and
                    bmi       V9PalR    ; one more byte are the V9958's own RB, 0G
                  ENDC
                    lbsr      VdpOpen
                    lbsr      VdpSetPal
                  IFEQ    SSFM-3
                    lbsr      VdpPsSet  ; (A, B kept by VdpSetPal)
                  ENDC
                  IFNE    V9FG0
                    anda      #$0F
                    bne       V9Dp9
                    lda       #8        ; entry 8 follows entry 0 (see V9FG0)
                    lbsr      VdpSetPal
V9Dp9
                  ENDC
                    lbsr      VdpClose
                    clrb
                    rts
                  IFEQ    SSFM-3
V9PalR              std       <V9.NX,u  ; PRN, RB
                    ldb       #1
                    leax      V9PalR1,pcr
                    lbra      GChar
V9PalR1             lbsr      VdpOpen
                    lda       <V9.NX,u
                    anda      #$0F
                    sta       VDPCMD
                    lda       #$90
                    sta       VDPCMD    ; r#16 = palette register
                    lda       <V9.NY,u
                    sta       VDPPAL    ; RB
                    lda       <VD.NChar,u
                    sta       VDPPAL    ; 0G
                    lda       <V9.NY,u
                    ldb       <VD.NChar,u
                    lbsr      VdpRawCod ; the nearest CoCo 3 code for SS.Palet
                    lda       <V9.NX,u
                    lbsr      VdpPsSet
                    lbsr      VdpClose
                    clrb
                    rts
                  ENDC

* $1B $32 PRN: foreground colour, $1B $33 PRN: background colour. They
* are per screen (R#7); the border ($1B $34) follows the background, so
* it is accepted and ignored.
V9FColor
                    ldb       #1
                    leax      V9DoFC,pcr
                    lbra      GChar

V9BColor
                    ldb       #1
                    leax      V9DoBC,pcr
                    lbra      GChar

V9DoFC              tst       <V9.Alt,u
                    lbne      V9DoFA
                    ldb       <VD.NChar,u
                    andb      #$0F
                  IFNE    V9FG0
                    bne       V9Fb
                    ldb       #8
V9Fb
                  ENDC
                    aslb
                    aslb
                    aslb
                    aslb
                    lda       <V9.R7,u
                    anda      #$0F
                    pshs      b
                    ora       ,s+
                    sta       <V9.R7,u
                    lbra      V9ApplyR7

V9DoBC              tst       <V9.Alt,u
                    lbne      V9DoBA
                    lda       <VD.NChar,u
                    anda      #$0F
                    ldb       <V9.R7,u
                    andb      #$F0
                    pshs      b
                    ora       ,s+
                    sta       <V9.R7,u
                    lbra      V9ApplyR7

* $1B $3E RR VV (debugging): VDP register RR := VV. A wrong value can
* blank or scramble the display; select the screen again (CLEAR) to get
* R#2, R#3, R#7 and R#10 back.
V9RPoke             ldb       #2
                    leax      V9RP1,pcr
                    lbra      GChar

V9RP1               ldd       <VD.NChar,u ; a = register, B = value
                    exg       a,b       ; a = value, B = register
                    andb      #$3F
                    lbsr      VdpOpen
                    lbsr      VdpReg
                    lbsr      VdpClose
                    clrb
                    rts

* $1B $37 (debugging): prints five state bytes of this screen in hex
V9Stat              lda       <V9.Alt,u
                    lbsr      V9Hex
                    lda       <V9.AltUsed,u
                    lbsr      V9Hex
                    lda       <V9.Cols,u
                    lbsr      V9Hex
                    lda       <V9.Page,u
                    lbsr      V9Hex
                    lda       <V9.Attr,u
                    lbsr      V9Hex
                    clrb
                    rts

* $1B $38 HH LL (debugging): print the VRAM byte at $HHLL in hex
V9VDump             ldb       #2
                    leax      V9VD1,pcr
                    lbra      GChar

V9VD1               ldx       <VD.NChar,u ; the two bytes HH,LL form the address
                    lbsr      VdpOpen
                    lbsr      VdpGetAt
                    lbsr      VdpClose
                    lbsr      V9Hex
                    clrb
                    rts

* V9Hex: print A as two hex digits at the cursor
V9Hex               pshs      a
                    lsra
                    lsra
                    lsra
                    lsra
                    lbsr      V9Nib
                    puls      a
                    anda      #$0F
V9Nib               adda      #$30
                    cmpa      #$39
                    bls       V9Nb1
                    adda      #7
V9Nb1               lbra      VdpPutChar

* $1B $3B HH LL VV (debugging): VRAM byte at $HHLL := VV (A16 = 0)
V9VPoke             ldb       #2
                    leax      V9VP1,pcr
                    lbra      GChar

V9VP1               ldd       <VD.NChar,u ; hh:LL
                    std       <V9.Skip,u ; keep the address while the value arrives
                    ldb       #1
                    leax      V9VP2,pcr
                    lbra      GChar

V9VP2               lda       <VD.NChar,u ; value
                    ldx       <V9.Skip,u
                    lbsr      VdpOpen
                    lbsr      VdpPutAt
                    lbsr      VdpClose
                    clrb
                    rts

* The same two commands while the flag is on ($1F $24): they set the
* foreground or background of the alternate pair (R#12).
V9DoFA              ldb       <VD.NChar,u
                    andb      #$0F
                  IFNE    V9FG0
                    bne       V9Fc
                    ldb       #8
V9Fc
                  ENDC
                    aslb
                    aslb
                    aslb
                    aslb
                    lda       <V9.R12,u
                    anda      #$0F
                    pshs      b
                    ora       ,s+
                    sta       <V9.R12,u
                    lbra      V9ApplyR7

V9DoBA              lda       <VD.NChar,u
                    anda      #$0F
                    ldb       <V9.R12,u
                    andb      #$F0
                    pshs      b
                    ora       ,s+
                    sta       <V9.R12,u
                    lbra      V9ApplyR7

* Write R#7 now if this screen is the displayed one; otherwise it is
* written when the screen is selected.
V9ApplyR7
                  IFEQ    SSFM-3
                    lbsr      V9R7Shd   ; the border for R#7, kept for VdpSelPage
                  ENDC
                    tst       >WGlobal+G.CrDvFl
                    beq       V9Ar9
                    lbsr      VdpOpen
                  IFEQ    SSFM-3
                    lda       V9.R7Hw,u ; (only bits 3-0, the border, count)
                    beq       V9Ab4     ; none worked out yet: leave R#7 alone
                    anda      #$0F
                  ELSE
                    lda       <V9.R7,u
                  ENDC
                    ldb       #7
                    lbsr      VdpReg
                  IFEQ    SSFM-3
V9Ab4
                  ENDC
                    lda       <V9.R12,u
                    ldb       #12
                    lbsr      VdpReg
                    lbsr      VdpClose
V9Ar9               clrb
                    rts

********************************************************************
* GetStat - A = function code
********************************************************************
V9GetStat
                    ldx       PD.RGS,y
                    cmpa      #SS.ScSiz
                    beq       V9ScSiz
                    cmpa      #SS.Cursr
                    lbeq      V9Cursr
                  IFEQ    SSFM-3
                    cmpa      #SS.ScTyp
                    beq       V9ScTyp
                    cmpa      #SS.FBRgs
                    beq       V9FBRgs
                    cmpa      #SS.Palet
                    beq       V9Palet
                  ENDC
                    comb
                    ldb       #E$UnkSvc
                    rts

                  IFEQ    SSFM-3
* SS.ScTyp: the CoCo 3 type this screen stands for: 8 (320x192, 16
* colours) in 40 columns, 7 (640x192) in 80
V9ScTyp             lda       #8
                    ldb       <V9.Cols,u
                    cmpb      #80
                    bne       V9St1
                    lda       #7
V9St1               sta       R$A,x
                    clrb
                    rts
* SS.Palet: the 16 palette registers' CoCo 3 colour codes to the
* caller's buffer at X (from the copy kept in VRAM)
V9Palet             pshs      x,y
                    leas      -16,s
                    lbsr      VdpOpen
                    leay      ,s
                    lbsr      VdpPsGet
                    lbsr      VdpClose
                    pshs      u
                    ldx       18,s      ; the caller's registers
                    ldu       R$X,x
                    ldx       <D.Proc
                    ldb       P$Task,x
                    clra                ; from the system task
                    leax      2,s
                    ldy       #16
                    os9       F$Move
                    puls      u
                    leas      16,s
                    puls      x,y,pc
* SS.FBRgs: foreground in A, background in B, border in X
V9FBRgs             lda       <V9.R7,u
                    lsra
                    lsra
                    lsra
                    lsra
                    sta       R$A,x
                    ldb       <V9.R7,u
                    andb      #$0F
                    stb       R$B,x
                    lda       <V9.Brd,u ; the border, if it has its own colour
                    beq       V9Fb1
                    tfr       a,b
                    andb      #$0F
V9Fb1               clra
                    std       R$X,x
                    clrb
                    rts
                  ENDC

V9ScSiz             clra
                    ldb       <V9.AW,u
                    std       R$X,x
                    clra
                    ldb       <V9.AH,u
                    std       R$Y,x
                    clrb
                    rts

V9Cursr             clra
                    ldb       <V9.CurX,u
                    addb      #$20
                    std       R$X,x
                    clra
                    ldb       <V9.CurY,u
                    addb      #$20
                    std       R$Y,x
                  IFEQ    SSFM-3
                    lda       #$20      ; a bitmap has no screen codes: a space
                  ELSE
                    lda       <V9.CurSv,u
                    adda      #$20      ; screen code back to ASCII
                  ENDC
                    sta       R$A,x
                    clrb
                    rts

********************************************************************
* SetStat - A = function code. SS.Open marks the device as selectable by
* CLEAR. SS.ComSt (xmode/tmode) is accepted and ignored, since this screen
* always has true lower case.
********************************************************************
V9SetStat
                    cmpa      #SS.Open
                    beq       V9SSOp
                    cmpa      #SS.ComSt
                    beq       V9SS9
                    comb
                    ldb       #E$UnkSvc
                    rts
* SS.Open: VTIO has just replaced V.PORT by the device table entry, which
* its CLEAR search relies on. V.InfVld (= VD.Start) tells CLEAR that a
* device may be selected, so it is set here and not at Init: a device that
* was only INIZed has no valid V.PORT and selecting it hangs the machine.
V9SSOp              lda       #1
                    sta       <VD.Start,u
                    lda       <V9.AH,u
                    sta       PD.PAG,y  ; the new path pauses every AH lines
                    lbsr      V9SetPag
V9SS9               clrb
                    rts
