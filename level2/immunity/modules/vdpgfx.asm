********************************************************************
* vdpgfx.asm  v1 - V9958 bitmap console for the SuperSprite-FM+ (SSFM=3)
*
* Tested on a Dragon 64 and a CoCo 2 (DraCo64) with the SuperSprite-FM+,
* in 40 and 80 columns, against a CoCo 3 running the same programs.
*
* Included by ssfm.asm instead of vdp9958.asm when SSFM=3. It offers the
* same entry points (VdpOpen/Close, VdpMux/Show/Hide, VdpReg, VdpGetAt/
* PutAt, VdpPalette, VdpSetPal, VdpInitMode, VdpInitPage, VdpSelPage,
* VdpDo, VdpPutChar and the Op* routines), so ssfm.asm and covdg.asm are
* unchanged apart from the few IFEQ SSFM-3 blocks in ssfm.asm.
*
* Screen modes (V9.Cols comes from the descriptor, as for SSFM=1):
*   40 columns: G4, 256x192x16, 128 bytes per line, 4 pages of 32K
*   80 columns: G6, 512x192x16, 256 bytes per line, 2 pages of 64K
* Characters are 6x8 (the same font as the text modes) = 3 bytes per row
* in both modes. 40*6 = 240 and 80*6 = 480 pixels, centred with an 8 (G4)
* or 16 (G6) pixel left margin. 24 rows * 8 = 192 lines (R#9 LN=0).
*
* Every character is drawn with its own colours: the current V9.R7
* (foreground high nibble, background low nibble), or V9.R12 while $1F $24
* is on, swapped for reverse video. FColor/BColor therefore only change
* what is printed afterwards, as in CoWin. Palette changes recolour the
* whole screen at once.
*
* The CPU draws the glyphs; scrolling, insert/delete line, clearing and
* the overlay save/restore are done by the VDP command engine (HMMM,
* HMMV), the cursor with LMMV in XOR mode (no screen code to save).
*
* VRAM: page 0 is the screen. Above it (G4: lines 256-1023, the other 3
* pages; G6: lines 256-511, the upper 64K):
*   line 256: the Get/Put buffer list, 1K (G4 lines 256-263, G6 256-259);
*   from line 264 upwards: overlay window records (V9.OvEnd = next free);
*   from line 991 (G4) / 495 (G6) downwards: Get/Put buffers;
*   the last 4K ($1F000-$1FFFF: G4 lines 992-1023, G6 lines 496-511):
*   FFill's list of runs still to fill.
* Overlays and buffers share the space between them. A record is one header line (V9HDR bytes written by the CPU at
* the start of the line) followed by the saved rectangle, 8 lines per
* text row, copied there with HMMM at X = 0. V9.OvTop and V9.OvEnd hold
* line numbers (OvTop = 0: no overlay).
*
* Not available in this mode: SS.Cursr returns a space as the character
* under the cursor (a bitmap has no screen codes).
********************************************************************

                  IFNE    MPI
VDPDAT              equ       $FF58     port 0: VRAM data
VDPCMD              equ       $FF59     port 1: status, registers, VRAM address
VDPPAL              equ       $FF5A     port 2: palette
VDPIND              equ       $FF5B     port 3: indirect register (R#17)
VIDMUX              equ       $FF5E     0 = V9958, 1 = MC6847
                  ELSE
VDPDAT              equ       $FF78
VDPCMD              equ       $FF79
VDPPAL              equ       $FF7A
VDPIND              equ       $FF7B
VIDMUX              equ       $FF7E
                  ENDC
MPICFG              equ       $FF7F     MPI slot select register
                    IFNDEF    V9SLOT
V9SLOT              equ       0
                  ENDC

V9ROWS              equ       24
V9R9                equ       $00       R#9: 192 lines, 60 Hz (as the text modes)
V9R8                equ       $0A       R#8: VR + SPD (sprites off), TP off: colour 0
*                           is palette entry 0, not transparent
V9R18               equ       $00       R#18: display adjust (the text modes use $04
*                           because their picture is narrower)
V9CWCLR             equ       1         1: CWArea clears the whole window
V9HDR               equ       14        size of an overlay record header
V9COL               equ       $51       default colours: 5 (yellow) on 1 (blue)
V9ALT               equ       $C1       default $1F $24 colours: 12 on 1
V9FG0               equ       0         colour 0 needs no redirection in the
*                           graphics modes (see V9R8); keep it 0 here
V9STRD              equ       1         1: read S#0 when the VDP is closed
V9CURH              equ       8         cursor height in lines, from the bottom of
*                           the cell (8 = block, 1 or 2 = underline)
V9OVL0              equ       264       first pixel line of the overlay save area
*                           (lines 256-263/259 hold the Get/Put buffer list)
V9CB                equ       15        size of a command block, see VdpExec

* Scratch for the rectangle routines (the blink-table scratch of
* vdp9958.asm, unused here): column, row, width, height, destination row.
V9.QX               equ       V9.T1
V9.QY               equ       V9.T1+1
V9.QW               equ       V9.T2
V9.QH               equ       V9.T2+1
V9.QD               equ       V9.T4
* Drawing ($1B $40-$47): the draw pointer and the target point, in window
* coordinates (CoCo 3 pixels). V9.RPtr / V9.RFPtr belong to vdp9958.asm's
* rectangle copy and are free in this mode; V9.T1 / V9.T2 are only used by
* the rectangle routines, which the drawing operations do not call.
V9.DPX              equ       V9.RPtr   2 bytes: draw pointer X
V9.DPY              equ       V9.RFPtr  2 bytes: draw pointer Y
V9.GX               equ       V9.T1     2 bytes: target X
V9.GY               equ       V9.T2     2 bytes: target Y
V9.NoScl            equ       V9.RRow   1 = ScaleSw off ($1B $35 00), 0 = scaling on
V9.ClS              equ       V9.T4     VdpClipLn bounds: 0 window coordinates, 1 pixels
V9.ArcOn            equ       V9.SHi    1 = OpEllipse draws an arc (see OpArc)
V9.FSP              equ       V9.Skip   2 bytes: FFill list pointer (VRAM $F000-$FFEF,
*                           upper 64K); V9.Skip is only used between commands
* V9.CurSv holds the XOR colour of the cursor while it is drawn, 0 when
* it is not (it is not a screen code in this mode).

********************************************************************
* VdpOpen / VdpClose - as in vdp9958.asm
********************************************************************
VdpOpen
                    pshs      a,cc
                    orcc      #$50
                    tst       V9.VNest,u
                    lbne      VdpO1
                    lda       ,s
                    anda      #$50
                    sta       V9.SvCC,u
                  IFNE    SLOTSW
                    lda       MPICFG
                    sta       V9.SvSlot,u
                    lda       #V9SLOT
                    sta       MPICFG
                  ENDC
                  IFNE    V9FAST
                    sta       $FFD9     ; SAM: 1.78 MHz while we work (the
                  ENDC                  ; VDG picture is garbled meanwhile)
VdpO1               inc       V9.VNest,u
                    lda       ,s
                    ora       #$50
                    sta       ,s
                    puls      cc,a,pc

VdpClose
                    pshs      a,cc
                    dec       V9.VNest,u
                    lbne      VdpC1
                  IFNE    V9FAST
                    sta       $FFD8     ; SAM: back to 0.89 MHz
                  ENDC
                  IFNE    V9STRD
                    lda       VDPCMD
                  ENDC
                  IFNE    SLOTSW
                    lda       V9.SvSlot,u
                    sta       MPICFG
                  ENDC
                    lda       ,s
                    anda      #$AF
                    ora       V9.SvCC,u
                    sta       ,s
VdpC1               puls      cc,a,pc

********************************************************************
* VdpMux / VdpShow / VdpHide - as in vdp9958.asm
********************************************************************
VdpMux
                    pshs      cc,b
                    orcc      #$50
                  IFNE    SLOTSW
                    ldb       MPICFG
                    pshs      b
                    ldb       #V9SLOT
                    stb       MPICFG
                  ENDC
                    sta       VIDMUX
                  IFNE    SLOTSW
                    puls      b
                    stb       MPICFG
                  ENDC
                    puls      cc,b,pc

VdpShow             clra
                    lbra      VdpMux
VdpHide             lda       #1
                    lbra      VdpMux

********************************************************************
* Low-level VDP access (between VdpOpen and VdpClose)
********************************************************************
* VdpReg: A = value, B = register number
VdpReg              sta       VDPCMD
                    orb       #$80
                    stb       VDPCMD
                    rts

* VdpSetWr / VdpSetRd: X = VRAM address, V9.Hi = 4 for the upper 64K.
* Clobber A,B.
VdpSetWr
                  IFNE    V9FAST
                    lbsr      VdpWait   ; at 1.78 MHz the CPU can reach the VRAM
                  ENDC                  ; while a command still runs: wait first
                    tfr       x,d
                    pshs      d
                    lsra
                    lsra
                    lsra
                    lsra
                    lsra
                    lsra
                    ora       V9.Hi,u
                    sta       VDPCMD
                    lda       #$8E
                    sta       VDPCMD    ; r#14
                    puls      d
                    stb       VDPCMD
                    anda      #$3F
                    ora       #$40
                    sta       VDPCMD
                    rts

VdpSetRd
                  IFNE    V9FAST
                    lbsr      VdpWait   ; at 1.78 MHz the CPU can reach the VRAM
                  ENDC                  ; while a command still runs: wait first
                    tfr       x,d
                    pshs      d
                    lsra
                    lsra
                    lsra
                    lsra
                    lsra
                    lsra
                    ora       V9.Hi,u
                    sta       VDPCMD
                    lda       #$8E
                    sta       VDPCMD
                    puls      d
                    stb       VDPCMD
                    anda      #$3F
                    sta       VDPCMD
                    rts

* VdpPutAt: A = byte, X = VRAM address. VdpGetAt: X = address, A = byte.
* (Only the debugging commands $1B $38 / $1B $3B use them here.)
VdpPutAt
                    pshs      a
                    lbsr      VdpWait
                    lbsr      VdpSetWr
                    puls      a
                    sta       VDPDAT
                    rts

VdpGetAt
                    lbsr      VdpWait
                    lbsr      VdpSetRd
                    lda       VDPDAT
                    rts

* VdpStream: send B bytes from X to port 1 (value,register|$80 pairs)
VdpStream
VdpS1               lda       ,x+
                    sta       VDPCMD
                    decb
                    bne       VdpS1
                    rts

********************************************************************
* Command engine
********************************************************************
* VdpWait: wait until the command engine is idle (S#2 bit 0, CE). Reading
* S#2 needs R#15 = 2; R#15 is put back to 0 at once, because VdpClose
* reads S#0. Between polls the interrupt masks of the outer VdpOpen are
* restored for a moment, so a long HMMM (a G6 scroll takes tens of ms)
* does not stop the clock. With SLOTSW=1 they stay masked: the MPI slot is
* switched to the SuperSprite and an interrupt routine could need the
* disk controller's slot. Preserves all registers.
VdpWait
                    pshs      a,cc
VdpW1               lda       #2
                    sta       VDPCMD
                    lda       #$8F
                    sta       VDPCMD    ; r#15 = 2
                    lda       VDPCMD    ; s#2
                    pshs      a
                    clra
                    sta       VDPCMD
                    lda       #$8F
                    sta       VDPCMD    ; r#15 = 0
                    puls      a
                    bita      #1
                    beq       VdpW9
                    bsr       VdpBreath ; let pending interrupts in
                    bra       VdpW1
VdpW9               puls      cc,a,pc

* VdpBreath: inside VdpOpen, let pending interrupts in for a moment, so
* the clock and the other drivers keep going during long work. With slot
* switching the MPI goes back to the slot it had (the one the system
* expects) meanwhile. Preserves all registers.
VdpBreath
                    pshs      a
                  IFNE    SLOTSW
                    lda       V9.SvSlot,u
                    sta       MPICFG
                  ENDC
                    tfr       cc,a
                    anda      #$AF
                    ora       V9.SvCC,u
                    tfr       a,cc
                    nop
                    orcc      #$50
                  IFNE    SLOTSW
                    lda       #V9SLOT
                    sta       MPICFG
                  ENDC
                    puls      a,pc

* VdpExec: X = command block, V9CB bytes:
*   +0 SX  +2 SY  +4 DX  +6 DY  +8 NX  +10 NY   (16 bits, big endian)
*   +12 CLR  +13 ARG  +14 CMD
* Waits for the engine, then writes R#32-R#46 through port 3 with R#17
* auto-increment (low byte first, as the VDP wants). Writing R#46 starts
* the command. Preserves all registers.
VdpExec
                    pshs      d,x
                    lbsr      VdpWait
                    lda       #32
                    sta       VDPCMD
                    lda       #$91
                    sta       VDPCMD    ; r#17 = 32, auto increment
                    ldb       #6
VdpEx1              lda       1,x
                    sta       VDPIND    ; low byte
                    lda       ,x
                    sta       VDPIND    ; high byte
                    leax      2,x
                    decb
                    bne       VdpEx1
                    lda       ,x+
                    sta       VDPIND    ; r#44 clr
                    lda       ,x+
                    sta       VDPIND    ; r#45 arg
                    lda       ,x
                    sta       VDPIND    ; r#46 cmd: go
                    puls      d,x,pc

* VdpPX: A = absolute column -> D = its X pixel (margin + 6*column)
VdpPX
                    ldb       #6
                    mul
                    addd      #8
                    pshs      d
                    lda       V9.Cols,u
                    cmpa      #80
                    puls      d         ; (PULS D keeps the flags)
                    bne       VdpPX9
                    addd      #8        ; g6: 16-pixel margin
VdpPX9              rts

* VdpPY: A = absolute row -> D = its first pixel line
VdpPY
                    ldb       #8
                    mul
                    rts

* VdpBg: A = the background colour in both pixels of a byte (HMMV)
VdpBg
                    lda       V9.R7,u
                    anda      #$0F
                    ldb       #$11
                    mul
                    tfr       b,a
                    rts

* VdpFillQ: fill the cells V9.QX,QY,QW,QH (absolute) with the background
* colour. Nothing if the width or height is 0.
VdpFillQ
                    lda       V9.QW,u
                    beq       VdpFq9
                    lda       V9.QH,u
                    beq       VdpFq9
                    leas      -V9CB,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    lda       V9.QX,u
                    lbsr      VdpPX
                    std       4,s
                    lda       V9.QY,u
                    lbsr      VdpPY
                    std       6,s
                    lda       V9.QW,u
                    ldb       #6
                    mul
                    std       8,s
                    lda       V9.QH,u
                    ldb       #8
                    mul
                    std       10,s
                    lbsr      VdpBg
                    sta       12,s
                    clr       13,s
                    lda       #$C0      ; hmmv
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
VdpFq9              rts

* VdpMoveQ: move the cells V9.QX,QY,QW,QH (absolute) to row V9.QD, same
* columns. Rows may overlap: moving down starts from the bottom line
* (ARG DIY = 1).
VdpMoveQ
                    lda       V9.QW,u
                    beq       VdpMq9
                    lda       V9.QH,u
                    beq       VdpMq9
                    leas      -V9CB,s
                    lda       V9.QX,u
                    lbsr      VdpPX
                    std       0,s       ; sx
                    std       4,s       ; dx
                    lda       V9.QW,u
                    ldb       #6
                    mul
                    std       8,s
                    lda       V9.QH,u
                    ldb       #8
                    mul
                    std       10,s
                    clr       12,s
                    clr       13,s
                    lda       #$D0      ; hmmm
                    sta       14,s
                    lda       V9.QD,u
                    cmpa      V9.QY,u
                    bhi       VdpMq2
                    lda       V9.QY,u   ; up: top line first
                    lbsr      VdpPY
                    std       2,s
                    lda       V9.QD,u
                    lbsr      VdpPY
                    std       6,s
                    bra       VdpMq3
VdpMq2              lda       V9.QY,u   ; down: bottom line first
                    adda      V9.QH,u
                    lbsr      VdpPY
                    subd      #1
                    std       2,s
                    lda       V9.QD,u
                    adda      V9.QH,u
                    lbsr      VdpPY
                    subd      #1
                    std       6,s
                    lda       #$08      ; diy
                    sta       13,s
VdpMq3              leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
VdpMq9              rts

* VdpClrAll: the whole bitmap (margins included, 212 lines) in the
* background colour.
VdpClrAll
                    leas      -V9CB,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    std       4,s
                    std       6,s
                    lda       V9.Cols,u
                    cmpa      #80
                    bne       VdpCa1
                    ldd       #512
                    bra       VdpCa2
VdpCa1              ldd       #256
VdpCa2              std       8,s
                    ldd       #212
                    std       10,s
                    lbsr      VdpBg
                    sta       12,s
                    clr       13,s
                    lda       #$C0      ; hmmv
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
                    rts

* VdpClsA: CLS of the whole screen
VdpClsA             lbsr      VdpClrAll
* VdpMarg: the side margins (8 pixels each side in G4, 16 in G6) in the
* border colour, when the border has its own (V9.Brd); else nothing
VdpMarg             lda       V9.Brd,u
                    beq       VdpMg9
                    anda      #$0F
                    pshs      a
                    lsla
                    lsla
                    lsla
                    lsla
                    ora       ,s+       ; both pixels of a byte
                    leas      -V9CB,s
                    sta       12,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    std       4,s       ; left margin from X = 0
                    std       6,s
                    clr       13,s
                    lda       #$C0      ; hmmv
                    sta       14,s
                    ldd       #192
                    std       10,s
                    lbsr      VdpLnPx   ; margin = (line width - text width) / 2
                    std       4,s
                    ldb       V9.Cols,u
                    lda       #6
                    mul
                    pshs      d
                    ldd       4+2,s
                    subd      ,s++
                    lsra
                    rorb
                    std       8,s
                    ldd       #0
                    std       4,s
                    leax      ,s
                    lbsr      VdpExec
                    lbsr      VdpLnPx   ; right margin
                    subd      8,s
                    std       4,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
VdpMg9              rts

* Palette: VdpPalette, VdpSetPal, VdpDefPal, VdpCol (shared with vdp9958.asm)
                    use       vdppal.asm

********************************************************************
* The palette registers can't be read back, so a copy of the 16 CoCo 3
* colour codes is kept for SS.Palet in the last 16 bytes of VRAM
* ($1FFF0-$1FFFF, just past the FFill list). Called with the VDP open.
********************************************************************
V9PSAV              equ       $FFF0     (upper 64K)

* VdpPsSet: A = palette register, B = its CoCo 3 colour code
VdpPsSet            pshs      d,x
                    lbsr      VdpWait
                    ldx       #V9PSAV
                    lda       0,s
                    anda      #$0F
                    leax      a,x
                    lda       #4
                    sta       V9.Hi,u
                    lbsr      VdpSetWr
                    ldb       1,s
                    stb       VDPDAT
                    clr       V9.Hi,u
                    puls      d,x,pc

* VdpPsDef: the default palette's codes (VdpDefPal's colours)
VdpPsDef            pshs      d,x
                    leax      VdpDefCod,pcr
                    clra
VdpPd1              ldb       ,x+
                    lbsr      VdpPsSet
                    inca
                    cmpa      #16
                    bne       VdpPd1
                    puls      d,x,pc
VdpDefCod           fcb       63,9,0,18,36,54,45,27
                    fcb       63,11,56,23,39,55,47,31

* VdpPsGet: the 16 codes to RAM at Y
VdpPsGet            pshs      d,x,y
                    lbsr      VdpWait
                    ldx       #V9PSAV
                    lda       #4
                    sta       V9.Hi,u
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    ldb       #16
VdpPg1              lda       VDPDAT
                    sta       ,y+
                    decb
                    bne       VdpPg1
                    puls      d,x,y,pc

* VdpRawCod: A = RB, B = 0G (the V9958's 3 bits a channel) -> B = the
* nearest CoCo 3 colour code (2 bits a channel)
VdpRawCod           pshs      d         ; 1 RB, 2 0G after the next
                    clr       ,-s       ; 0 the code
                    lda       1,s
                    lsra
                    lsra
                    lsra
                    lsra
                    lsra                ; red level 0-3
                    ldb       #$20
                    bsr       VdpRw1
                    lda       2,s
                    lsra
                    anda      #3        ; green
                    ldb       #$10
                    bsr       VdpRw1
                    lda       1,s
                    anda      #7
                    lsra                ; blue
                    ldb       #$08
                    bsr       VdpRw1
                    puls      b
                    leas      2,s
                    rts
* VdpRw1: A = level 0-3, B = the channel's high bit: ORs the code (2,s)
VdpRw1              bita      #2
                    beq       VdpRw2
                    pshs      b
                    orb       3,s
                    stb       3,s
                    puls      b
VdpRw2              bita      #1
                    beq       VdpRw3
                    lsrb
                    lsrb
                    lsrb
                    orb       2,s
                    stb       2,s
VdpRw3              rts

* VdpAscii: A = ASCII, returns A = glyph number (ASCII - $20, else space)
VdpAscii
                    cmpa      #$20
                    blo       VdpA0
                    cmpa      #$7F
                    bhi       VdpA0
                    suba      #$20
                    rts
VdpA0               clra
                    rts

********************************************************************
* VdpGlyph - A = ASCII. Draw it in the cursor cell.
*   A 4-byte table on the stack turns each pair of font bits (bits 7-2 of
*   a font byte are the 6 pixels, left first) into one VRAM byte:
*   00 bg:bg  01 bg:fg  10 fg:bg  11 fg:fg  (high nibble = left pixel).
*   Address of the cell's first line: G4 (row*4):(4+3*col),
*   G6 (row*8):(8+3*col); the next line is +128 (G4) or +256 (G6).
*   Stack: 0-3 table, 4 lines left, 5 work, 6-7 line step.
********************************************************************
VdpGlyph
                    leas      -9,s      ; 0-7 a glyph read from VRAM, 8 the code
                    sta       8,s
                    lda       V9.FnH,u
                    ora       V9.FnL,u
                    beq       VdpGl1    ; the built-in font
                    lda       8,s
                    bmi       VdpGl1    ; (a font has codes $00-$7F)
                    lbsr      VdpWait
                    lda       V9.FnH,u
                    ldb       V9.FnL,u
                    lbsr      VdpLineAddr
                    lda       8,s
                    ldb       #8
                    mul
                    lbsr      VdpAOff
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    leay      0,s
                    ldb       #8
VdpGl0              lda       VDPDAT
                    sta       ,y+
                    decb
                    bne       VdpGl0
                    leay      0,s
                    bra       VdpGl2
VdpGl1              lda       8,s
                    lbsr      VdpAscii
                    ldb       #8
                    mul
                    leay      VdpFont,pcr
                    leay      d,y       ; y = the glyph's 8 bytes
VdpGl2              leas      -8,s
                    lda       V9.R7,u
                    tst       V9.Alt,u
                    beq       VdpGy1
                    lda       V9.R12,u  ; $1F $24: alternate colours
VdpGy1              sta       5,s       ; fg:bg
                    anda      #$0F
                    ldb       #$11
                    mul
                    stb       0,s       ; bg:bg
                    lda       5,s
                    lsra
                    lsra
                    lsra
                    lsra
                    ldb       #$11
                    mul
                    stb       3,s       ; fg:fg
                    tst       V9.Attr,u ; $80 = reverse video
                    bpl       VdpGy2
                    lda       0,s
                    ldb       3,s
                    stb       0,s
                    sta       3,s
VdpGy2              lda       0,s
                    anda      #$F0
                    sta       5,s
                    lda       3,s
                    anda      #$0F
                    ora       5,s
                    sta       1,s       ; bg:fg
                    lda       3,s
                    anda      #$F0
                    sta       5,s
                    lda       0,s
                    anda      #$0F
                    ora       5,s
                    sta       2,s       ; fg:bg
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpGy3
                    ldd       #128
                    bra       VdpGy4
VdpGy3              ldd       #256
VdpGy4              std       6,s       ; line step
                    lda       V9.AX,u
                    adda      V9.CurX,u
                    ldb       #3
                    mul                 ; b = 3*column
                    addb      #4
                    lda       V9.Cols,u
                    cmpa      #80
                    bne       VdpGy5
                    addb      #4        ; g6: 8 + 3*column
VdpGy5              stb       5,s       ; low byte of the address
                    lda       V9.AY,u
                    adda      V9.CurY,u
                    lsla
                    lsla                ; g4: row*4
                    ldb       V9.Cols,u
                    cmpb      #80
                    bne       VdpGy6
                    lsla                ; g6: row*8
VdpGy6              ldb       5,s
                    tfr       d,x       ; x = VRAM address of the first line
                    lda       #8
                    sta       4,s
                    lbsr      VdpWait   ; a command may still be using the cell
VdpGy7              lda       V9.Attr,u
                    bita      #$40
                    lbne      VdpGyT    ; transparent characters
                    lbsr      VdpSetWr
                    lbsr      VdpGyB    ; font byte (bold if so)
                    clrb
                    lsla
                    rolb
                    lsla
                    rolb                ; b = pixels 0,1
                    sta       5,s
                    ldb       b,s
                    stb       VDPDAT
                    lda       5,s
                    clrb
                    lsla
                    rolb
                    lsla
                    rolb                ; pixels 2,3
                    sta       5,s
                    ldb       b,s
                    stb       VDPDAT
                    lda       5,s
                    clrb
                    lsla
                    rolb
                    lsla
                    rolb                ; pixels 4,5
                    ldb       b,s
                    stb       VDPDAT
VdpGy8              tfr       x,d
                    addd      6,s
                    tfr       d,x       ; next line
                    dec       4,s
                    bne       VdpGy7
                    leas      17,s
                    rts

* VdpGyB: A = the next font byte (Y+), made bold ($1B $3D) by ORing in
* itself one pixel to the right
VdpGyB              lda       ,y+
                    pshs      b
                    ldb       V9.Attr,u
                    bitb      #$20
                    puls      b
                    beq       VdpGyB9
                    pshs      a
                    lsra
                    ora       ,s+
VdpGyB9             rts

* VdpGyT: one row of a transparent character ($1B $3C), entered from
* VdpGy7 with its frame (0-3 colour table, 4 lines, 5 work, 6-7 step): the
* 3 bytes under the row are read, and only the font's pixels get the
* foreground; the rest keeps what was there.
VdpGyT              leas      -4,s      ; 0-2 bytes read, 3 index (frame +4)
                    lbsr      VdpSetRd
                    lda       VDPDAT
                    sta       0,s
                    lda       VDPDAT
                    sta       1,s
                    lda       VDPDAT
                    sta       2,s
                    lbsr      VdpSetWr
                    lbsr      VdpGyB    ; font byte (bold if so)
                    sta       9,s
                    clr       3,s
VdpGyT1             lda       9,s
                    clrb
                    lsla
                    rolb
                    lsla
                    rolb                ; b = the next two pixels
                    sta       9,s
                    clra                ; their nibble mask
                    bitb      #2
                    beq       VdpGyT2
                    lda       #$F0
VdpGyT2             bitb      #1
                    beq       VdpGyT3
                    ora       #$0F
VdpGyT3             pshs      a         ; mask (frame +5)
                    ldb       4,s
                    incb
                    lda       b,s       ; the byte read
                    pshs      a         ; (frame +6)
                    lda       1,s
                    coma
                    anda      0,s       ; old pixels outside the mask
                    sta       0,s
                    lda       1,s
                    anda      9,s       ; fg:fg under the mask
                    ora       0,s
                    leas      2,s
                    sta       VDPDAT
                    inc       3,s
                    lda       3,s
                    cmpa      #3
                    bne       VdpGyT1
                    leas      4,s
                    lbra      VdpGy8

********************************************************************
* Cursor: an LMMV in XOR mode over the bottom V9CURH lines of the cell,
* with fg XOR bg, so the cell's two colours swap (15 if they are equal).
* Drawing it again removes it. V9.CurSv keeps the XOR colour while it is
* shown (FColor/BColor can change V9.R7 in between).
********************************************************************
VdpCurShow
                    clr       V9.CurSv,u
                    tst       V9.CurOn,u
                    beq       VdpCs9
                    lda       V9.R7,u
                    tfr       a,b
                    lsrb
                    lsrb
                    lsrb
                    lsrb
                    anda      #$0F
                    pshs      b
                    eora      ,s+
                    bne       VdpCs1
                    lda       #$0F
VdpCs1              sta       V9.CurSv,u
                    lbra      VdpCurXor
VdpCs9              rts

VdpCurHide
                    lda       V9.CurSv,u
                    beq       VdpCh9
                    clr       V9.CurSv,u
                    lbra      VdpCurXor
VdpCh9              rts

* VdpCurXor: A = colour to XOR into the cursor cell
VdpCurXor
                    pshs      a
                    leas      -V9CB,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    lda       V9.AX,u
                    adda      V9.CurX,u
                    lbsr      VdpPX
                    std       4,s
                    lda       V9.AY,u
                    adda      V9.CurY,u
                    inca
                    lbsr      VdpPY
                    subd      #V9CURH
                    std       6,s
                    ldd       #6
                    std       8,s
                    ldd       #V9CURH
                    std       10,s
                    lda       V9CB,s
                    sta       12,s
                    clr       13,s
                    lda       #$83      ; lmmv, logical operation XOR
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB+1,s
                    rts

********************************************************************
* VdpInitMode - program G4 (40 columns) or G6 (80), load the palette.
* VdpInitPage - empty overlay stack, clear the bitmap, draw the cursor.
* VdpSelPage  - the screen becomes the displayed one: R#2 (page 0) and
*               R#7 (border = background).
********************************************************************
VdpInitMode
                    lbsr      VdpOpen
                  IFNE    V9STRD
                    lda       VDPCMD
                  ENDC
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpIm80
                    leax      VdpG4Tab,pcr
                    bra       VdpIm1
VdpIm80             leax      VdpG6Tab,pcr
VdpIm1              ldb       #V9GLEN
                    lbsr      VdpStream
                    lbsr      VdpPalette
                    lbsr      VdpPsDef  ; its copy for SS.Palet
                    lbra      VdpClose

VdpInitPage
                    lbsr      VdpOpen
                    ldd       #0
                    std       V9.OvTop,u
                    ldd       #V9OVL0
                    std       V9.OvEnd,u
                    clr       V9.CurSv,u
                    ldd       #0
                    std       V9.DPX,u  ; draw pointer at 0,0
                    std       V9.DPY,u
                    clr       V9.NoScl,u ; scaling on, as on the CoCo 3
                    lbsr      VdpGInit  ; no Get/Put buffers
                    lbsr      VdpGcIni  ; graphics cursor: top left, not shown
                    lbsr      VdpClrAll
                    lbsr      OpCls
                    lbsr      VdpCurShow
                    lbra      VdpClose

VdpSelPage
                    lda       #$1F
                    ldb       #2
                    lbsr      VdpReg    ; r#2: page 0
                    lda       V9.R7Hw,u ; r#7: the border V9ApplyR7 worked out
                    bne       VdpSq1    ; (or the background, before the first)
                    lda       V9.R7,u
VdpSq1              anda      #$0F
                    ldb       #7
                    lbra      VdpReg

* VdpSelO: VdpSelPage with the SuperSprite's slot selected here, not by
* VdpOpen: VTIO may switch screens from its interrupt while a long command
* has interrupts let in (VdpBreath, MPI back on the system's slot), and
* VdpOpen, already nested then, would not select it.
VdpSelO             pshs      cc,a
                    orcc      #$50
                  IFNE    SLOTSW
                    lda       MPICFG
                    pshs      a
                    lda       #V9SLOT
                    sta       MPICFG
                  ENDC
                    bsr       VdpSelPage
                  IFNE    SLOTSW
                    puls      a
                    sta       MPICFG
                  ENDC
                    puls      cc,a,pc

* G4: 256x192x16. Pairs of (value, register|$80).
VdpG4Tab            fcb       $06,$80   R#0  M4 M3
                    fcb       $42,$81   R#1  display on, 16x16 sprites
                    fcb       $EF,$85   R#5  sprite colours $7400, attributes $7600
                    fcb       $00,$8B   R#11
                    fcb       $0F,$86   R#6  sprite patterns $7800
                    fcb       $1F,$82   R#2  page 0
                    fcb       V9R8,$88  R#8
                    fcb       V9R9,$89  R#9
                    fcb       V9COL,$87 R#7  border (low nibble)
                    fcb       $00,$97   R#23 no vertical scroll
                    fcb       V9R18,$92 R#18
                    fcb       $00,$99   R#25
                    fcb       $00,$8F   R#15 status register 0
                    fcb       $00,$8E   R#14
V9GLEN              equ       *-VdpG4Tab

* G6: 512x192x16 (same length as the G4 table)
VdpG6Tab            fcb       $0A,$80   R#0  M5 M3
                    fcb       $42,$81
                    fcb       $F7,$85   R#5  sprite colours $F800, attributes $FA00
                    fcb       $01,$8B   R#11
                    fcb       $1E,$86   R#6  sprite patterns $F000
                    fcb       $1F,$82
                    fcb       V9R8,$88
                    fcb       V9R9,$89
                    fcb       V9COL,$87
                    fcb       $00,$97
                    fcb       V9R18,$92
                    fcb       $00,$99
                    fcb       $00,$8F
                    fcb       $00,$8E

********************************************************************
* Operations. Each runs inside VdpDo with the cursor hidden and VdpOpen
* held, and gets the caller's A and B. Cursor positions are relative to
* the working area (V9.AX, V9.AY, V9.AW, V9.AH).
********************************************************************
OpNone              rts

OpCR                clr       V9.CurX,u
                    rts

OpHome              clr       V9.CurX,u
                    clr       V9.CurY,u
                    rts

OpLeft              lda       V9.CurX,u
                    beq       OpL1
                    dec       V9.CurX,u
                    rts
OpL1                lda       V9.CurY,u
                    beq       OpL9
                    dec       V9.CurY,u
                    lda       V9.AW,u
                    deca
                    sta       V9.CurX,u
OpL9                rts

OpRight             lda       V9.CurX,u
                    inca
                    cmpa      V9.AW,u
                    bhs       OpR1
                    sta       V9.CurX,u
                    rts
OpR1                lda       V9.CurY,u
                    inca
                    cmpa      V9.AH,u
                    bhs       OpR9
                    sta       V9.CurY,u
                    clr       V9.CurX,u
OpR9                rts

OpUp                lda       V9.CurY,u
                    beq       OpU9
                    dec       V9.CurY,u
OpU9                rts

OpDown              lbra      VdpLF

OpGoto              cmpa      V9.AW,u
                    bhs       OpG9
                    cmpb      V9.AH,u
                    bhs       OpG9
                    sta       V9.CurX,u
                    stb       V9.CurY,u
OpG9                rts

* OpDelLine ($03) falls into OpEraseEOL
OpDelLine
                    clr       V9.CurX,u
OpEraseEOL
                    lda       V9.AX,u
                    adda      V9.CurX,u
                    sta       V9.QX,u
                    lda       V9.AY,u
                    adda      V9.CurY,u
                    sta       V9.QY,u
                    lda       V9.AW,u
                    suba      V9.CurX,u
                    sta       V9.QW,u
                    lda       #1
                    sta       V9.QH,u
                    lbra      VdpFillQ

OpEraseEOS
                    lbsr      OpEraseEOL
                    lda       V9.AH,u
                    suba      V9.CurY,u
                    deca                ; rows below the cursor
                    beq       VdpEs9
                    sta       V9.QH,u
                    lda       V9.AX,u
                    sta       V9.QX,u
                    lda       V9.AW,u
                    sta       V9.QW,u
                    lda       V9.AY,u
                    adda      V9.CurY,u
                    inca
                    sta       V9.QY,u
                    lbra      VdpFillQ
VdpEs9              rts

OpCls               clr       V9.CurX,u
                    clr       V9.CurY,u
* The whole screen is cleared with its side margins too: the CoCo 3 has
* none, so they follow the background, like the border
                    ldd       V9.AX,u   ; ax, AY
                    bne       VdpClsK
                    lda       V9.AW,u
                    cmpa      V9.Cols,u
                    bne       VdpClsW
                    lda       V9.AH,u
                    cmpa      #V9ROWS
                    lbeq      VdpClsA
VdpClsW              ldd       V9.AX,u
VdpClsK
                    std       V9.QX,u
                    ldd       V9.AW,u   ; aw, AH
                    std       V9.QW,u
                    lbra      VdpFillQ

* OpDWCol (SSFM=3 only, called by ssfm.asm after DWSet has set the new
* colours): the whole bitmap in the new background, cursor home.
OpDWCol             lbsr      VdpClrAll
                    clr       V9.CurX,u
                    clr       V9.CurY,u
                    rts

* VdpLF: line feed, scrolling the area when it passes its last row
VdpLF               inc       V9.CurY,u
                    lda       V9.CurY,u
                    cmpa      V9.AH,u
                    blo       VdpLF9
                    lda       V9.AH,u
                    deca
                    sta       V9.CurY,u
                    clra
                    lbra      VdpRowsUp
VdpLF9              rts

* OpInsLn (1F 30): insert a line at the cursor row
OpInsLn
                    lda       V9.AH,u
                    suba      V9.CurY,u
                    deca                ; rows to move down
                    beq       VdpIn3
                    sta       V9.QH,u
                    lda       V9.AX,u
                    sta       V9.QX,u
                    lda       V9.AW,u
                    sta       V9.QW,u
                    lda       V9.AY,u
                    adda      V9.CurY,u
                    sta       V9.QY,u
                    inca
                    sta       V9.QD,u
                    lbsr      VdpMoveQ
VdpIn3              lda       V9.CurY,u
                    lbra      VdpRowBlank

* OpDelLn (1F 31): delete the cursor row
OpDelLn             lda       V9.CurY,u
                    lbra      VdpRowsUp

* VdpRowsUp: A = first row (relative). Rows A+1..AH-1 move up one row,
* the last row is blanked.
VdpRowsUp
                    pshs      a
                    lda       V9.AH,u
                    suba      ,s
                    deca                ; rows to move
                    beq       VdpRu2
                    sta       V9.QH,u
                    lda       V9.AX,u
                    sta       V9.QX,u
                    lda       V9.AW,u
                    sta       V9.QW,u
                    lda       V9.AY,u
                    adda      ,s
                    sta       V9.QD,u
                    inca
                    sta       V9.QY,u
                    lbsr      VdpMoveQ
VdpRu2              leas      1,s
                    lda       V9.AH,u
                    deca
* VdpRowBlank: A = row relative to the area. Blank its cells.
VdpRowBlank
                    adda      V9.AY,u
                    sta       V9.QY,u
                    lda       V9.AX,u
                    sta       V9.QX,u
                    lda       V9.AW,u
                    sta       V9.QW,u
                    lda       #1
                    sta       V9.QH,u
                    lbra      VdpFillQ

* OpSetDW: as in vdp9958.asm (whole screen cleared, window = V9.NX..NH)
OpSetDW             clr       V9.AX,u
                    clr       V9.AY,u
                    lda       V9.Cols,u
                    sta       V9.AW,u
                    lda       #V9ROWS
                    sta       V9.AH,u
                    lbsr      OpCls
                    ldd       V9.NX,u
                    std       V9.DX,u
                    std       V9.AX,u
                    std       V9.WX,u
                    ldd       V9.NW,u
                    std       V9.DW,u
                    std       V9.AW,u
                    std       V9.WW,u
                    ldd       #0
                    std       V9.OvTop,u ; any overlay is gone
                    ldd       #V9OVL0
                    std       V9.OvEnd,u
                    ldd       #0
                    std       V9.DPX,u  ; draw pointer back to 0,0
                    std       V9.DPY,u
                    rts

* OpSetCW: as in vdp9958.asm
OpSetCW             lda       V9.WX,u
                    adda      V9.NX,u
                    sta       V9.AX,u
                    lda       V9.WY,u
                    adda      V9.NY,u
                    sta       V9.AY,u
                    ldd       V9.NW,u
                    std       V9.AW,u
                    clr       V9.CurX,u
                    clr       V9.CurY,u
                    tst       V9.CwClr,u
                    beq       VdpCw9
                    ldd       V9.WX,u
                    std       V9.NX,u
                    ldd       V9.WW,u
                    std       V9.NW,u
                    lbsr      VdpClrRect
VdpCw9              rts

* VdpClrRect: blank the rectangle V9.NX..NH (absolute)
VdpClrRect
                    ldd       V9.NX,u
                    std       V9.QX,u
                    ldd       V9.NW,u
                    std       V9.QW,u
                    lbra      VdpFillQ

********************************************************************
* Overlay windows (see the VRAM notes at the top). Header, V9HDR bytes:
* +0 previous OvTop, +2 flags (bit 0: the area was saved), +3 previous
* working area, +7 previous window, +11 previous cursor, +13 previous
* colours (V9.R7).
********************************************************************
* VdpLineAddr: D = pixel line -> X = VRAM address of its first byte,
* V9.Hi = its bit 16 (4 or 0). G4: line*128, G6: line*256.
VdpLineAddr
                    pshs      d
                    clr       V9.Hi,u
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpLa6
                    lda       ,s        ; g4: bit 16 = line bit 9
                    bita      #2
                    beq       VdpLa1
                    ldb       #4
                    stb       V9.Hi,u
VdpLa1              ldd       ,s
                    anda      #1        ; line bits 8-0
                    lsra
                    rorb                ; b = line bits 8-1, carry = bit 0
                    tfr       b,a       ; (TFR and LDB leave the carry alone)
                    ldb       #0
                    bcc       VdpLa2
                    ldb       #$80
VdpLa2              tfr       d,x
                    puls      d,pc
VdpLa6              lda       ,s        ; g6: bit 16 = line bit 8
                    anda      #1
                    beq       VdpLa7
                    ldb       #4
                    stb       V9.Hi,u
VdpLa7              lda       1,s
                    clrb
                    tfr       d,x
                    puls      d,pc

* VdpHdrPut: B bytes from RAM at Y to VRAM at X (V9.Hi set by VdpLineAddr)
VdpHdrPut
                    pshs      b
                    lbsr      VdpSetWr
                    ldb       ,s+
VdpHp1              lda       ,y+
                    sta       VDPDAT
                    decb
                    bne       VdpHp1
                    clr       V9.Hi,u
                    rts

* VdpHdrGet: B bytes from VRAM at X to RAM at Y
VdpHdrGet
                    pshs      b
                    lbsr      VdpSetRd
                    ldb       ,s+
VdpHg1              lda       VDPDAT
                    sta       ,y+
                    decb
                    bne       VdpHg1
                    clr       V9.Hi,u
                    rts

* OpOvSet: open an overlay on V9.NX..NH (relative to the device window;
* V9.Sv = save switch). The record takes 1 line, plus the lines of the
* saved area folded into strips (VdpGStr) when it is saved. On failure V9.Err gets an error code and nothing changes.
OpOvSet             lda       V9.DX,u
                    adda      V9.NX,u
                    sta       V9.NX,u
                    lda       V9.DY,u
                    adda      V9.NY,u
                    sta       V9.NY,u
                    ldd       #1
                    pshs      d         ; lines needed, at ,s
                    tst       V9.Sv,u
                    beq       VdpOv1
                    lda       V9.NH,u   ; 1 + the lines of the folded save
                    ldb       #8
                    mul
                    tfr       d,x
                    lda       V9.NW,u
                    ldb       #6
                    mul
                    lbsr      VdpGHs
                    addd      #1
                    std       ,s
VdpOv1              ldd       V9.OvEnd,u
                    addd      ,s
                    pshs      d         ; end of the new record
                    lbsr      VdpGBot   ; the lowest line used by Get/Put buffers
                    cmpd      ,s++
                    bhs       VdpOv4
                    leas      2,s
                    lda       #E$NoRAM
                    sta       V9.Err,u
                    rts
VdpOv4              leas      -V9HDR,s  ; header, built on the stack
                    ldd       V9.OvTop,u
                    std       0,s
                    clr       2,s
                    tst       V9.Sv,u
                    beq       VdpOv5
                    lda       #1
                    sta       2,s
VdpOv5              ldd       V9.AX,u
                    std       3,s
                    ldd       V9.AW,u
                    std       5,s
                    ldd       V9.WX,u
                    std       7,s
                    ldd       V9.WW,u
                    std       9,s
                    ldd       V9.CurX,u
                    std       11,s
                    lda       V9.R7,u
                    sta       13,s
                    lbsr      VdpWait
                    ldd       V9.OvEnd,u
                    lbsr      VdpLineAddr
                    leay      ,s
                    ldb       #V9HDR
                    lbsr      VdpHdrPut
                    leas      V9HDR,s
                    tst       V9.Sv,u
                    beq       VdpOv6
                    leas      -GS.SIZE,s ; screen -> folded save area
                    lda       V9.NX,u
                    lbsr      VdpPX
                    std       GS.X,s
                    lda       V9.NY,u
                    lbsr      VdpPY
                    std       GS.Y,s
                    ldd       V9.OvEnd,u
                    addd      #1
                    std       GS.LINE,s
                    lda       V9.NW,u
                    ldb       #6
                    mul
                    std       GS.W,s
                    std       GS.WP,s
                    lda       V9.NH,u
                    ldb       #8
                    mul
                    std       GS.N,s
                    tfr       d,x
                    ldd       GS.W,s
                    lbsr      VdpGHs
                    std       GS.HS,s
                    lda       #1
                    sta       GS.DIR,s
                    leay      ,s
                    lbsr      VdpGStr
                    leas      GS.SIZE,s
VdpOv6              ldd       V9.OvEnd,u
                    std       V9.OvTop,u
                    addd      ,s++
                    std       V9.OvEnd,u
                    ldd       V9.NX,u
                    std       V9.WX,u
                    std       V9.AX,u
                    ldd       V9.NW,u
                    std       V9.WW,u
                    std       V9.AW,u
                    lda       V9.OvR7,u ; the overlay's own colours
                    sta       V9.R7,u
                    tst       V9.Sv,u
                    beq       VdpOv7
                    lbra      OpCls
VdpOv7              clr       V9.CurX,u
                    clr       V9.CurY,u
                    rts

* OpOvEnd: close the top overlay, restore what it covered (if saved) and
* the previous window, working area and cursor.
OpOvEnd             ldd       V9.OvTop,u
                    bne       VdpOe1
                    lda       #E$IWDef
                    sta       V9.Err,u
                    rts
VdpOe1              leas      -V9HDR,s
                    lbsr      VdpWait
                    ldd       V9.OvTop,u
                    lbsr      VdpLineAddr
                    leay      ,s
                    ldb       #V9HDR
                    lbsr      VdpHdrGet
                    lda       2,s
                    anda      #1
                    beq       VdpOe3
                    leas      -GS.SIZE,s ; folded save area -> screen
                    ldd       V9.OvTop,u
                    addd      #1
                    std       GS.LINE,s
                    lda       V9.WX,u
                    lbsr      VdpPX
                    std       GS.X,s
                    lda       V9.WY,u
                    lbsr      VdpPY
                    std       GS.Y,s
                    lda       V9.WW,u
                    ldb       #6
                    mul
                    std       GS.W,s
                    std       GS.WP,s
                    lda       V9.WH,u
                    ldb       #8
                    mul
                    std       GS.N,s
                    tfr       d,x
                    ldd       GS.W,s
                    lbsr      VdpGHs
                    std       GS.HS,s
                    clr       GS.DIR,s
                    leay      ,s
                    lbsr      VdpGStr
                    leas      GS.SIZE,s
VdpOe3              ldd       3,s
                    std       V9.AX,u
                    ldd       5,s
                    std       V9.AW,u
                    ldd       7,s
                    std       V9.WX,u
                    ldd       9,s
                    std       V9.WW,u
                    ldd       11,s
                    std       V9.CurX,u
                    lda       13,s      ; the parent's colours
                    sta       V9.R7,u
                    ldd       V9.OvTop,u
                    std       V9.OvEnd,u
                    ldd       0,s
                    std       V9.OvTop,u
                    leas      V9HDR,s
                    rts

********************************************************************
* Drawing. Coordinates are CoCo 3 window coordinates, relative to the
* working area, as CoWin uses them:
*   scaling on (the default, ScaleSw $1B $35 01): X 0-639 and Y 0-191 cover
*     the whole working area, whatever its size;
*   scaling off ($1B $35 00): CoCo 3 pixels of the window, 8 per column and
*     per row (0 .. 8*columns-1, 0 .. 8*rows-1).
* VdpLW / VdpLH give that logical width / height; VdpGPos maps a point onto
* the working area's pixels (6 per column, 8 per row). Points outside the
* working area are not drawn; lines, boxes, bars and ellipses are clipped.
********************************************************************
* VdpFg: A = the foreground colour (low nibble)
VdpFg
                    lda       V9.R7,u
                    lsra
                    lsra
                    lsra
                    lsra
                    rts

* VdpLW / VdpLH: D = the logical width / height of the working area (see
* above): 640 / 192 with scaling on, 8*columns / 8*rows with it off.
VdpLW
                    tst       V9.NoScl,u
                    bne       VdpLW1
                    ldd       #640
                    rts
VdpLW1              lda       V9.AW,u
                    ldb       #8
                    mul
                    rts
VdpLH
                    tst       V9.NoScl,u
                    bne       VdpLH1
                    ldd       #192
                    rts
VdpLH1              lda       V9.AH,u
                    ldb       #8
                    mul
                    rts

* VdpScX / VdpScY: D = an unsigned distance in window coordinates -> D =
* the same distance in pixels: D * (6*columns) / logical width, or
* D * (8*rows) / logical height, rounded. Preserve X and Y.
VdpScX
                    pshs      x,y
                    pshs      d
                    lbsr      VdpLW
                    tfr       d,y       ; c = logical width
                    lda       V9.AW,u
                    ldb       #6
                    mul
                    tfr       d,x       ; b = width in pixels (<= C)
                    puls      d
                    lbsr      VdpMulDiv
                    puls      x,y,pc
VdpScY
                    pshs      x,y
                    pshs      d
                    lbsr      VdpLH
                    tfr       d,y
                    lda       V9.AH,u
                    ldb       #8
                    mul
                    tfr       d,x
                    puls      d
                    lbsr      VdpMulDiv
                    puls      x,y,pc

* VdpGSzX / VdpGSzY: D = a GetBlk size in window coordinates -> D = the
* pixels from V9.GX (V9.GY) to V9.GX+size-1, both ends included, as a Box
* drawn over the same coordinates covers them (scaling each end, not the
* size, so nothing is lost to rounding). 0 for a size of 0 (Z set).
VdpGSzX
                    subd      #1
                    bcs       VdpGz0
                    addd      V9.GX,u
                    lbsr      VdpMapX
                    pshs      d
                    ldd       V9.GX,u
                    lbsr      VdpMapX
                    bra       VdpGz1
VdpGSzY
                    subd      #1
                    bcs       VdpGz0
                    addd      V9.GY,u
                    lbsr      VdpMapY
                    pshs      d
                    ldd       V9.GY,u
                    lbsr      VdpMapY
VdpGz1              pshs      d
                    ldd       2,s
                    subd      ,s++
                    addd      #1
                    leas      2,s
                    rts
VdpGz0              ldd       #0
                    rts

* VdpSgX / VdpSgY: D = a signed distance in window coordinates -> D = the
* same signed distance in pixels. Negative values are scaled as their
* magnitude, so a shape keeps its symmetry. Preserve X and Y.
VdpSgX
                    clr       ,-s       ; sign
                    tsta
                    bpl       VdpSx1
                    inc       ,s
                    coma
                    comb
                    addd      #1
VdpSx1              lbsr      VdpScX
                    tst       ,s+
                    beq       VdpSx2
                    coma
                    comb
                    addd      #1
VdpSx2              rts
VdpSgY
                    clr       ,-s
                    tsta
                    bpl       VdpSy1
                    inc       ,s
                    coma
                    comb
                    addd      #1
VdpSy1              lbsr      VdpScY
                    tst       ,s+
                    beq       VdpSy2
                    coma
                    comb
                    addd      #1
VdpSy2              rts

* VdpMapX / VdpMapY: D = a signed window coordinate (inside the working
* area or not) -> D = the screen pixel. Preserve X and Y.
VdpMapX
                    lbsr      VdpSgX
                    pshs      d
                    lda       V9.AW,u   ; the last coordinate may round up to
                    ldb       #6        ; the area's width: keep it on the
                    mul                 ; last pixel (639 -> 239, not 240)
                    subd      #1
                    cmpd      ,s
                    bge       VdpMx1
                    std       ,s
VdpMx1
                    lda       V9.AX,u
                    lbsr      VdpPX     ; + the area's left pixel
                    addd      ,s++
                    rts
VdpMapY
                    lbsr      VdpSgY
                    pshs      d
                    lda       V9.AH,u   ; (the same for the last line)
                    ldb       #8
                    mul
                    subd      #1
                    cmpd      ,s
                    bge       VdpMy1
                    std       ,s
VdpMy1
                    lda       V9.AY,u
                    lbsr      VdpPY     ; + the area's top line
                    addd      ,s++
                    rts

* VdpGPos: X,Y = window coordinates -> X,Y = screen pixels. Carry set (X,Y
* unchanged) when the point is outside the working area. Clobbers D.
VdpGPos
                    lbsr      VdpLW
                    pshs      d
                    cmpx      ,s++
                    bhs       VdpGp9    ; (negative values are huge here)
                    lbsr      VdpLH
                    pshs      d
                    cmpy      ,s++
                    bhs       VdpGp9
                    tfr       x,d
                    lbsr      VdpMapX
                    tfr       d,x
                    tfr       y,d
                    lbsr      VdpMapY
                    tfr       d,y
                    andcc     #$FE
                    rts
VdpGp9              orcc      #1
                    rts

* OpPoint: PSET at V9.GX,GY in the foreground colour
OpPoint
                    ldx       V9.GX,u
                    ldy       V9.GY,u
                    lbsr      VdpGPos
                    bcs       VdpPt9
                    tst       V9.PatW,u
                    beq       VdpPt1
                    ldd       #1        ; a pattern: one pixel of it
                    std       V9.GX,u
                    std       V9.GY,u
                    lbra      VdpQr
VdpPt1              leas      -V9CB,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    stx       4,s       ; dx
                    sty       6,s       ; dy
                    std       8,s
                    std       10,s
                    lbsr      VdpFg
                    sta       12,s
                    clr       13,s
                    lda       #$50      ; pset
                    ora       V9.CLop,u ; with the LSet operation
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
VdpPt9              rts

* VdpMulDiv: D = A, X = B, Y = C (unsigned, B <= C, C > 0) -> D = A*B/C,
* rounded to the nearest. A 32-bit product plus C/2, then a 16-step
* shift-and-subtract division (the quotient fits 16 bits because B <= C).
* Preserves X and Y.
*   Stack: 0 step counter, 1-4 product (1 = MSB), 5 A, 7 B, 9 C.
VdpMulDiv
                    pshs      d,x,y
                    leas      -5,s
                    lda       6,s
                    ldb       8,s
                    mul
                    std       3,s       ; alo*Blo
                    lda       5,s
                    ldb       7,s
                    mul
                    std       1,s       ; ahi*Bhi
                    lda       6,s
                    ldb       7,s
                    mul                 ; alo*Bhi
                    addd      2,s
                    std       2,s
                    bcc       VdpMd1
                    inc       1,s
VdpMd1              lda       5,s
                    ldb       8,s
                    mul                 ; ahi*Blo
                    addd      2,s
                    std       2,s
                    bcc       VdpMd2
                    inc       1,s
VdpMd2              ldd       9,s
                    lsra
                    rorb                ; c/2, to round
                    addd      3,s
                    std       3,s
                    bcc       VdpMd6
                    inc       2,s
                    bne       VdpMd6
                    inc       1,s
VdpMd6              lda       #16
                    sta       0,s
                    ldd       1,s       ; remainder = high word of the product
VdpMd3              lsl       4,s
                    rol       3,s
                    rolb
                    rola                ; remainder:low word << 1
                    bcs       VdpMd4    ; 17-bit remainder: certainly >= C
                    cmpd      9,s
                    blo       VdpMd5
VdpMd4              subd      9,s
                    inc       4,s       ; quotient bit
VdpMd5              dec       0,s
                    bne       VdpMd3
                    ldd       3,s       ; quotient
                    leas      11,s
                    rts

* VdpIntp: Y = {pa, qa, pb, qb, bb}, five signed words: the point P (pa,pb)
* and Q (qa,qb) of a line, and a boundary value bb of the b axis lying
* between pb and qb. D = the a coordinate where the line crosses b = bb:
*   pa + (qa-pa)*(bb-pb)/(qb-pb)
* Preserves X and Y.
VdpIntp
                    pshs      x
                    clr       ,-s       ; sign of qa-pa
                    ldd       2,y
                    subd      0,y
                    bpl       VdpIp1
                    inc       ,s
                    coma
                    comb
                    addd      #1
VdpIp1              pshs      d         ; |qa-pa|
                    ldd       8,y
                    subd      4,y
                    bpl       VdpIp2
                    coma
                    comb
                    addd      #1
VdpIp2              tfr       d,x       ; |bb-pb|
                    ldd       6,y
                    subd      4,y
                    bpl       VdpIp3
                    coma
                    comb
                    addd      #1        ; |qb-pb|
VdpIp3              pshs      y
                    tfr       d,y
                    ldd       2,s       ; |qa-pa|
                    lbsr      VdpMulDiv
                    puls      y         ; now 0,s |qa-pa|  2,s sign
                    tst       2,s
                    beq       VdpIp4
                    coma
                    comb
                    addd      #1
VdpIp4              addd      0,y       ; + pa
                    leas      3,s
                    puls      x,pc

* VdpOut: Y = a point (x, y). A = its outcode: 1 left (x < 0), 2 right
* (x > xmax), 4 top (y < 0), 8 bottom (y > ymax). Only called by
* VdpClipLn: xmax and ymax are at 2,s and 4,s on entry. Clobbers B.
VdpOut
                    clr       ,-s       ; the code; xmax now at 3,s, ymax at 5,s
                    ldd       ,y
                    bpl       VdpOt1
                    inc       ,s
                    bra       VdpOt2
VdpOt1              cmpd      3,s
                    ble       VdpOt2
                    lda       ,s
                    ora       #2
                    sta       ,s
VdpOt2              ldd       2,y
                    bpl       VdpOt3
                    lda       ,s
                    ora       #4
                    sta       ,s
                    bra       VdpOt4
VdpOt3              cmpd      5,s
                    ble       VdpOt4
                    lda       ,s
                    ora       #8
                    sta       ,s
VdpOt4              puls      a,pc

* VdpClipLn: X = {x1, y1, x2, y2}, a line (each in -$4000..$3FFF) in
* window coordinates (V9.ClS = 0) or in pixels relative to the working
* area's top left corner (V9.ClS = 1). Cohen-Sutherland: the ends are moved
* onto the working area's edges. Carry set when no part of the line is
* inside. Point 1 is always the one moved, so the ends may come back swapped.
*   Stack: 0 xmax, 2 ymax, 4 code of point 1, 5 code of point 2.
VdpClipLn
                    leas      -6,s
                    tst       V9.ClS,u
                    bne       VdpCn0
                    lbsr      VdpLW
                    subd      #1
                    std       0,s       ; xmax
                    lbsr      VdpLH
                    subd      #1
                    std       2,s       ; ymax
                    bra       VdpCn1
VdpCn0              lda       V9.AW,u
                    ldb       #6
                    mul
                    subd      #1
                    std       0,s       ; xmax: width in pixels - 1
                    lda       V9.AH,u
                    ldb       #8
                    mul
                    subd      #1
                    std       2,s       ; ymax
VdpCn1              leay      ,x
                    lbsr      VdpOut
                    sta       4,s
                    leay      4,x
                    lbsr      VdpOut
                    sta       5,s
                    ora       4,s
                    lbeq      VdpCnOk   ; both inside
                    lda       4,s
                    anda      5,s
                    lbne      VdpCnNo   ; both beyond the same edge
                    lda       4,s
                    bne       VdpCn2
                    ldd       0,x       ; point 1 is inside: swap the ends
                    ldy       4,x
                    std       4,x
                    sty       0,x
                    ldd       2,x
                    ldy       6,x
                    std       6,x
                    sty       2,x
                    lda       5,s
                    sta       4,s
VdpCn2              leas      -10,s     ; {pa,qa,pb,qb,bb}; xmax 10,s ymax 12,s code 14,s
                    bita      #$0C
                    beq       VdpCn4
                    ldd       0,x       ; top or bottom edge: solve x
                    std       0,s
                    ldd       4,x
                    std       2,s
                    ldd       2,x
                    std       4,s
                    ldd       6,x
                    std       6,s
                    lda       14,s
                    bita      #4
                    bne       VdpCn3
                    ldd       12,s      ; bottom: ymax
                    bra       VdpCn3a
VdpCn3              ldd       #0        ; top: 0
VdpCn3a             std       8,s
                    leay      ,s
                    lbsr      VdpIntp
                    std       0,x
                    ldd       8,s
                    std       2,x
                    bra       VdpCn6
VdpCn4              ldd       2,x       ; left or right edge: solve y
                    std       0,s
                    ldd       6,x
                    std       2,s
                    ldd       0,x
                    std       4,s
                    ldd       4,x
                    std       6,s
                    lda       14,s
                    bita      #1
                    bne       VdpCn5
                    ldd       10,s      ; right: xmax
                    bra       VdpCn5a
VdpCn5              ldd       #0        ; left: 0
VdpCn5a             std       8,s
                    leay      ,s
                    lbsr      VdpIntp
                    std       2,x
                    ldd       8,s
                    std       0,x
VdpCn6              leas      10,s
                    lbra      VdpCn1
VdpCnOk             leas      6,s
                    andcc     #$FE
                    rts
VdpCnNo             leas      6,s
                    orcc      #1
                    rts

* OpLine: LINE from the draw pointer to V9.GX,GY in the foreground colour,
* clipped to the working area.
OpLine
                    leas      -8,s
                    ldd       V9.DPX,u
                    std       0,s
                    ldd       V9.DPY,u
                    std       2,s
                    ldd       V9.GX,u
                    std       4,s
                    ldd       V9.GY,u
                    std       6,s
                    leax      ,s
                    lbsr      VdpLineW
                    leas      8,s
                    rts

* VdpLineW: X = {x1,y1,x2,y2}, a line in window coordinates. Draws it in
* the foreground colour, clipped to the working area (the block is changed:
* clipping, then the ends in pixels). Coordinates outside -$4000..$3FFF are
* ignored (they would overflow the clipping arithmetic).
VdpLineW
                    ldd       0,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLw9
                    ldd       2,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLw9
                    ldd       4,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLw9
                    ldd       6,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLw9
                    clr       V9.ClS,u
                    lbsr      VdpClipLn
                    bcs       VdpLw9    ; nothing inside
                    ldd       0,x
                    lbsr      VdpMapX
                    std       0,x
                    ldd       2,x
                    lbsr      VdpMapY
                    std       2,x
                    ldd       4,x
                    lbsr      VdpMapX
                    std       4,x
                    ldd       6,x
                    lbsr      VdpMapY
                    std       6,x
                    lbra      VdpLineDraw
VdpLw9              rts

* VdpLineS: X = {x1,y1,x2,y2}, a line in screen pixels, anywhere. Draws it
* clipped to the working area (the block is changed).
*   Stack: 0 the area's top line, 2 its left pixel.
VdpLineS
                    lda       V9.AX,u
                    lbsr      VdpPX
                    pshs      d
                    lda       V9.AY,u
                    lbsr      VdpPY
                    pshs      d
                    ldd       0,x       ; relative to the area's corner
                    subd      2,s
                    std       0,x
                    ldd       4,x
                    subd      2,s
                    std       4,x
                    ldd       2,x
                    subd      0,s
                    std       2,x
                    ldd       6,x
                    subd      0,s
                    std       6,x
                    ldd       0,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLs9
                    ldd       2,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLs9
                    ldd       4,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLs9
                    ldd       6,x
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpLs9
                    lda       #1
                    sta       V9.ClS,u
                    lbsr      VdpClipLn
                    pshs      cc
                    clr       V9.ClS,u
                    puls      cc
                    bcs       VdpLs9    ; nothing inside
                    ldd       0,x       ; back to screen pixels
                    addd      2,s
                    std       0,x
                    ldd       4,x
                    addd      2,s
                    std       4,x
                    ldd       2,x
                    addd      0,s
                    std       2,x
                    ldd       6,x
                    addd      0,s
                    std       6,x
                    leas      4,s
                    lbra      VdpLineDraw
VdpLs9              leas      4,s
                    rts

* VdpLineDraw: X = {x1,y1,x2,y2}, a line in screen pixels inside the
* working area. LINE in the foreground colour. The VDP wants the start
* (DX,DY), the long side (NX) and the short side (NY) as distances, with MAJ
* (ARG bit 0: the long side is Y) and the directions DIX (bit 2: to the
* left) and DIY (bit 3: up).
VdpLineDraw
                    tst       V9.PatW,u
                    lbne      VdpQl     ; a pattern: pixel by pixel
                    leas      -V9CB,s
                    ldd       0,x
                    std       4,s       ; dx = x1
                    ldd       2,x
                    std       6,s       ; dy = y1
                    clr       13,s      ; arg
                    ldd       4,x
                    subd      0,x       ; x2 - x1
                    bpl       VdpLd1
                    coma
                    comb
                    addd      #1
                    std       8,s
                    lda       13,s
                    ora       #$04      ; dix: to the left
                    sta       13,s
                    bra       VdpLd2
VdpLd1              std       8,s
VdpLd2              ldd       6,x
                    subd      2,x       ; y2 - y1
                    bpl       VdpLd3
                    coma
                    comb
                    addd      #1
                    std       10,s
                    lda       13,s
                    ora       #$08      ; diy: up
                    sta       13,s
                    bra       VdpLd4
VdpLd3              std       10,s
VdpLd4              ldd       10,s
                    cmpd      8,s
                    bls       VdpLd5    ; |dy| <= |dx|: the long side is X
                    ldy       8,s       ; long side is Y: swap NX and NY
                    std       8,s
                    sty       10,s
                    lda       13,s
                    ora       #$01      ; maj
                    sta       13,s
VdpLd5              ldd       #0
                    std       0,s
                    std       2,s
                    lbsr      VdpFg
                    sta       12,s
                    lda       #$70      ; line
                    ora       V9.CLop,u ; with the LSet operation
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
                    rts

* VdpClX / VdpClY: D = signed window X / Y -> D clamped to the working
* area (0 .. logical width-1 / height-1)
VdpClX
                    pshs      d
                    lbsr      VdpLW
                    bra       VdpCl0
VdpClY
                    pshs      d
                    lbsr      VdpLH
VdpCl0              subd      #1
                    pshs      d         ; maximum at 0,s, value at 2,s
                    ldd       2,s
                    bmi       VdpCl1    ; negative: 0
                    cmpd      0,s
                    bls       VdpCl2
                    ldd       0,s       ; past the edge: the maximum
                    bra       VdpCl2
VdpCl1              ldd       #0
VdpCl2              leas      4,s
                    rts

* VdpLmmv: fill V9.GX x V9.GY dots at screen pixel X,Y with the foreground
* colour (LMMV, dot-exact). Preserves X and Y.
VdpLmmv
                    tst       V9.PatW,u
                    lbne      VdpQr     ; a pattern: tiles instead
                    lbsr      VdpFg
* VdpLmmC: the same in colour A (no pattern)
VdpLmmC
                    pshs      a,x,y
                    leas      -V9CB,s
                    ldd       #0
                    std       0,s
                    std       2,s
                    ldd       V9CB+1,s
                    std       4,s       ; dx
                    ldd       V9CB+3,s
                    std       6,s       ; dy
                    ldd       V9.GX,u
                    std       8,s
                    ldd       V9.GY,u
                    std       10,s
                    lda       V9CB,s
                    sta       12,s
                    clr       13,s
                    lda       #$80      ; lmmv, logical operation IMP
                    ora       V9.CLop,u ; or LSet's (Box, Bar)
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
                    puls      a,x,y,pc

* OpRect: A = $48 (Box: the outline) or $4A (Bar: filled). The rectangle
* goes from the draw pointer to V9.GX,GY, both corners included, clipped to
* the working area.
OpRect
                    pshs      a         ; the command
                    ldd       V9.DPX,u
                    lbsr      VdpClX
                    tfr       d,x
                    ldd       V9.DPY,u
                    lbsr      VdpClY
                    tfr       d,y
                    lbsr      VdpGPos
                    lbcs      VdpRc9
                    pshs      x,y       ; corner 1 (0,s x1  2,s y1  4,s cmd)
                    ldd       V9.GX,u
                    lbsr      VdpClX
                    tfr       d,x
                    ldd       V9.GY,u
                    lbsr      VdpClY
                    tfr       d,y
                    lbsr      VdpGPos   ; x,Y = corner 2
                    lbcs      VdpRc8
                    tfr       x,d
                    subd      0,s       ; x2 - x1
                    bpl       VdpRc1
                    coma
                    comb
                    addd      #1        ; left is x2 (already in X)
                    bra       VdpRc2
VdpRc1              ldx       0,s       ; left is x1
VdpRc2              addd      #1
                    std       V9.GX,u   ; width
                    tfr       y,d
                    subd      2,s       ; y2 - y1
                    bpl       VdpRc3
                    coma
                    comb
                    addd      #1        ; top is y2 (already in Y)
                    bra       VdpRc4
VdpRc3              ldy       2,s       ; top is y1
VdpRc4              addd      #1
                    std       V9.GY,u   ; height
                    lda       4,s
                    leas      5,s
                    cmpa      #$4A
                    lbeq      VdpLmmv   ; bar: one filled rectangle
                    ldd       V9.GY,u   ; box: four edges that do not
                    pshs      d         ; overlap (so XOR leaves the corners)
                    ldd       V9.GX,u
                    pshs      d         ; 0,s width  2,s height
                    ldd       #1
                    std       V9.GY,u
                    lbsr      VdpLmmv   ; top
                    ldd       2,s
                    cmpd      #2
                    blo       VdpRc7    ; one line high: that was all
                    pshs      y
                    tfr       y,d
                    addd      4,s
                    subd      #1
                    tfr       d,y
                    lbsr      VdpLmmv   ; bottom
                    puls      y
                    ldd       2,s
                    subd      #2
                    beq       VdpRc7    ; two lines high: no sides
                    std       V9.GY,u
                    leay      1,y
                    ldd       #1
                    std       V9.GX,u
                    lbsr      VdpLmmv   ; left
                    ldd       0,s
                    cmpd      #2
                    blo       VdpRc7    ; one pixel wide: no right side
                    tfr       x,d
                    addd      0,s
                    subd      #1
                    tfr       d,x
                    lbsr      VdpLmmv   ; right
VdpRc7              leas      4,s
                    rts
VdpRc8              leas      4,s
VdpRc9              leas      1,s
                    rts

* VdpSin: sin(k * 90/16 degrees) * 256, k = 0..16
VdpSin              fdb       0,25,50,74,98,121,142,162,181,198,213,226,237,245,251,255,256

* OpEllipse: ellipse centred on the draw pointer, radii V9.GX (X) and V9.GY
* (Y) in window coordinates (Circle passes R and R/2, as CoWin does). The
* centre and the radii are turned into pixels first and the ellipse is
* built around that pixel, so both halves are mirror images. Drawn as 64
* lines, 16 per quadrant, through VdpLineS, so it is clipped too.
* For k = 1..16 the offsets (rx*cos, ry*sin) of point k are worked out once
* and the side k-1 -> k is drawn in the four quadrants by flipping signs.
* With V9.ArcOn set (OpArc), only the part of each side lying on the kept
* side of the arc's line is drawn (see VdpSide): a side crossing the line
* is cut where it crosses, found by halving it 6 times.
*   Stack: 0 previous ox, 2 previous oy, 4 ox, 6 oy, 8 k, 9 quadrant,
*   10-17 the line given to VdpLineS, 18 centre X, 20 centre Y (pixels),
*   22 side of the previous point, 23 side of point k (1 = kept),
*   24-27 kept end, 28-31 dropped end of the halving, 32 halving count.
EL.SIZE             equ       34
OpEllipse
                    clr       V9.ArcOn,u
VdpElGo
                    ldd       V9.GX,u   ; radii up to $3FFF (keeps sums in range)
                    addd      #$3FFF
                    cmpd      #$7FFE
                    lbhi      VdpEl9
                    ldd       V9.GY,u
                    addd      #$3FFF
                    cmpd      #$7FFE
                    lbhi      VdpEl9
                    ldd       V9.DPX,u
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpEl9    ; centre too far away
                    ldd       V9.DPY,u
                    addd      #$4000
                    cmpd      #$8000
                    lbhs      VdpEl9
                    ldd       V9.GX,u
                    bpl       VdpEl0
                    coma
                    comb
                    addd      #1
VdpEl0              lbsr      VdpScX
                    std       V9.GX,u   ; |rx| in pixels
                    ldd       V9.GY,u
                    bpl       VdpEl1
                    coma
                    comb
                    addd      #1
VdpEl1              lbsr      VdpScY
                    std       V9.GY,u   ; |ry| in lines
                    leas      -EL.SIZE,s
                    ldd       V9.DPX,u
                    lbsr      VdpMapX
                    std       18,s      ; centre in pixels
                    ldd       V9.DPY,u
                    lbsr      VdpMapY
                    std       20,s
                    ldd       V9.GX,u
                    std       0,s       ; point 0: (rx, 0)
                    ldd       #0
                    std       2,s
                    lda       #1
                    sta       8,s
VdpEl2              leay      VdpSin,pcr
                    ldb       #16
                    subb      8,s
                    aslb
                    ldx       b,y       ; cos k = sin (16-k)
                    ldy       #256
                    ldd       V9.GX,u
                    lbsr      VdpMulDiv
                    std       4,s       ; ox = rx*cos
                    leay      VdpSin,pcr
                    ldb       8,s
                    aslb
                    ldx       b,y
                    ldy       #256
                    ldd       V9.GY,u
                    lbsr      VdpMulDiv
                    std       6,s       ; oy = ry*sin
                    clr       9,s
                    tst       V9.ArcOn,u
                    lbmi      VdpElF    ; filled: rows instead of sides
VdpEl3              ldd       18,s      ; the side in this quadrant
                    addd      0,s
                    std       10,s
                    ldd       20,s
                    addd      2,s
                    std       12,s
                    ldd       18,s
                    addd      4,s
                    std       14,s
                    ldd       20,s
                    addd      6,s
                    std       16,s
                    tst       V9.ArcOn,u
                    lbeq      VdpEl3d   ; whole ellipse: draw every side
                    ldx       0,s
                    ldy       2,s
                    lbsr      VdpSide
                    sta       22,s
                    ldx       4,s
                    ldy       6,s
                    lbsr      VdpSide
                    sta       23,s
                    anda      22,s
                    lbne      VdpEl3d   ; both ends kept
                    lda       22,s
                    ora       23,s
                    lbeq      VdpEl3s   ; both ends dropped
                    lda       22,s      ; one end each side: halve the side
                    beq       VdpEl3a
                    ldd       0,s       ; previous point kept
                    std       24,s
                    ldd       2,s
                    std       26,s
                    ldd       4,s
                    std       28,s
                    ldd       6,s
                    std       30,s
                    bra       VdpEl3b
VdpEl3a             ldd       4,s       ; point k kept
                    std       24,s
                    ldd       6,s
                    std       26,s
                    ldd       0,s
                    std       28,s
                    ldd       2,s
                    std       30,s
VdpEl3b             lda       #6
                    sta       32,s
VdpEl3c             ldd       24,s      ; the middle
                    addd      28,s
                    asra
                    rorb
                    tfr       d,x
                    ldd       26,s
                    addd      30,s
                    asra
                    rorb
                    tfr       d,y
                    pshs      x,y
                    lbsr      VdpSide
                    puls      x,y
                    tsta
                    beq       VdpEl3e
                    stx       24,s      ; kept: the crossing is further on
                    sty       26,s
                    bra       VdpEl3f
VdpEl3e             stx       28,s      ; dropped: the crossing is before it
                    sty       30,s
VdpEl3f             dec       32,s
                    bne       VdpEl3c
                    lda       22,s      ; the dropped end becomes the crossing
                    beq       VdpEl3g
                    ldd       18,s      ; point k was dropped
                    addd      24,s
                    std       14,s
                    ldd       20,s
                    addd      26,s
                    std       16,s
                    bra       VdpEl3d
VdpEl3g             ldd       18,s      ; the previous point was dropped
                    addd      24,s
                    std       10,s
                    ldd       20,s
                    addd      26,s
                    std       12,s
VdpEl3d             leax      10,s
                    lbsr      VdpLineS
VdpEl3s             lda       9,s
                    inc       9,s
                    bita      #1
                    bne       VdpEl4
                    ldd       0,s       ; after quadrants 0 and 2: flip X
                    coma
                    comb
                    addd      #1
                    std       0,s
                    ldd       4,s
                    coma
                    comb
                    addd      #1
                    std       4,s
                    bra       VdpEl5
VdpEl4              ldd       2,s       ; after quadrants 1 and 3: flip Y
                    coma
                    comb
                    addd      #1
                    std       2,s
                    ldd       6,s
                    coma
                    comb
                    addd      #1
                    std       6,s
VdpEl5              lda       9,s
                    cmpa      #4
                    lblo      VdpEl3    ; (after 4 flips the signs are back)
VdpEl6              ldd       4,s
                    std       0,s       ; point k becomes the previous one
                    ldd       6,s
                    std       2,s
                    inc       8,s
                    lda       8,s
                    cmpa      #16
                    lbls      VdpEl2
                    leas      EL.SIZE,s
VdpEl9              rts

* VdpElF: filled ellipse, the rows between the previous point (0,s 2,s) and
* point k (4,s 6,s) of the first quadrant: for each row y the half width x
* is read off that side, and the row from centre-x to centre+x is drawn at
* centre+y and centre-y. Point k's row is drawn now, the previous point's
* row was drawn with the side before (k = 1 starts at row 0).
*   Stack (OpEllipse's): 24 pa (previous ox), 26 qa (ox), 28 pb (previous
*   oy), 30 qb (oy), 32 y, as VdpIntp wants them; 0 and 2 keep the row's
*   ends while it is drawn twice (they are reloaded at VdpEl6).
VdpElF              ldd       0,s
                    std       24,s
                    ldd       4,s
                    std       26,s
                    ldd       2,s
                    std       28,s
                    ldd       6,s
                    std       30,s
                    ldb       8,s
                    cmpb      #1
                    beq       VdpElF0   ; k = 1: from row 0
                    ldd       2,s       ; else from the row after the previous point
                    addd      #1
                    bra       VdpElF1
VdpElF0             ldd       #0
VdpElF1             std       32,s
VdpElF2             ldd       32,s
                    cmpd      6,s
                    lbgt      VdpEl6    ; side done
                    ldd       30,s
                    cmpd      28,s
                    bne       VdpElF3
                    ldd       24,s      ; flat side: the wider end
                    bra       VdpElF4
VdpElF3             leay      24,s
                    lbsr      VdpIntp   ; half width at row y
VdpElF4             std       14,s
                    ldd       18,s
                    subd      14,s
                    std       10,s      ; x1
                    std       0,s
                    ldd       18,s
                    addd      14,s
                    std       14,s      ; x2
                    std       2,s
                    ldd       20,s
                    addd      32,s
                    std       12,s
                    std       16,s
                    leax      10,s
                    lbsr      VdpLineS  ; the row below the centre
                    ldd       32,s
                    beq       VdpElF5   ; row 0 only once
                    ldd       0,s
                    std       10,s
                    ldd       2,s
                    std       14,s
                    ldd       20,s
                    subd      32,s
                    std       12,s
                    std       16,s
                    leax      10,s
                    lbsr      VdpLineS  ; the row above the centre
VdpElF5             ldd       32,s
                    addd      #1
                    std       32,s
                    bra       VdpElF2

********************************************************************
* Pattern ($1B $2E GRP BFN). While a drawing command runs (see V9DoP in
* ssfm.asm) the buffer's top left 32x8 pixels at most, ANDed with the
* foreground colour as CoWin does, are kept at X = 0 of the tile lines
* (VdpTileY, page 0 lines 248-255), and V9.PatW,
* V9.PatH give the tile's size (PatW = 0: no pattern). VdpLmmv, OpPoint and
* VdpLineDraw then copy from the tile, aligned to the screen's pixel grid.
********************************************************************

* VdpTileY: D = the tile's first line: 248 of page 0, under the 192
* visible lines and the 212 that a clear covers. Page 0 below line 212
* holds FFill's run log, then the sprite tables (as MSX SCREEN 5 / 7).
VdpTileY
                    ldd       #248
                    rts

* VdpTileX: D = the tile's X: 0 in G4, 256 in G6 (where X 0-31 of line
* 248 is the sprite colour table)
VdpTileX
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpTx1
                    ldd       #0
                    rts
VdpTx1              ldd       #256
                    rts

********************************************************************
* Graphics cursor (GCSet $1B $39, PutGC $1B $4E): sprite 0, 16x16, in
* the foreground colour, its shape from a pointer buffer (raw 1 bit
* rows, as stdptrs GPLoads them into group 202). In G6 sprites have
* half the horizontal resolution (each sprite dot is 2 pixels).
********************************************************************

* VdpSprA: X = the sprite attribute table (V9.Hi = 0); D = the colour
* table, the pattern table is at VdpSprP
VdpSprA
                    clr       V9.Hi,u
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpSa1
                    ldx       #$7600
                    ldd       #$7400
                    rts
VdpSa1              ldx       #$FA00
                    ldd       #$F800
                    rts
VdpSprP
                    clr       V9.Hi,u
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpSp1
                    ldx       #$7800
                    rts
VdpSp1              ldx       #$F000
                    rts

* OpGCSet: V9.NX, NY = group, buffer of the shape; group 0 = no cursor.
* E$BadBuf if there is no such pointer.
*   Stack: 0-31 the sprite's pattern, 32 bytes per row, 33 rows, 34 row,
*   35 the buffer's list entry
OpGCSet
                    lda       V9.NX,u
                    bne       VdpGs0a
                    lda       #V9R8     ; no cursor: sprites off
                    ldb       #8
                    lbra      VdpReg
VdpGs0a             ldb       V9.NY,u
                    lbsr      VdpGFind
                    lbcs      VdpGcBB
                    leas      -(35+GP.ESZ),s
                    leay      35,s
                    lbsr      VdpGRd
                    ldd       GE.HS+35,s
                    cmpd      #$FFFF
                    lbne      VdpGcB1   ; not a pointer (raw) buffer
                    leax      0,s       ; an empty pattern
                    ldb       #32
VdpGs0b             clr       ,x+
                    decb
                    bne       VdpGs0b
                    ldd       GE.W+35,s ; bytes per row
                    addd      #7
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    stb       32,s
                    ldd       GE.H+35,s ; rows, 16 at most
                    tsta
                    bne       VdpGs0c
                    cmpb      #16
                    bls       VdpGs0d
VdpGs0c             ldb       #16
VdpGs0d             stb       33,s
                    clr       34,s
VdpGs0e             ldb       34,s      ; each row: its first two bytes
                    cmpb      33,s
                    bhs       VdpGs0g
                    lda       32,s
                    mul
                    pshs      d
                    lbsr      VdpWait
                    ldd       GE.LINE+35+2,s
                    lbsr      VdpLineAddr
                    puls      d
                    lbsr      VdpAOff
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    ldb       34,s
                    leax      0,s
                    lda       VDPDAT
                    sta       b,x       ; left half: patterns 0, 1
                    lda       32,s
                    cmpa      #2
                    blo       VdpGs0f
                    lda       VDPDAT
                    addb      #16
                    sta       b,x       ; right half: patterns 2, 3
VdpGs0f             inc       34,s
                    bra       VdpGs0e
VdpGs0g             lbsr      VdpWait   ; the pattern -> patterns 0-3
                    lbsr      VdpSprP
                    lbsr      VdpSetWr
                    leax      0,s
                    ldb       #32
VdpGs0h             lda       ,x+
                    sta       VDPDAT
                    decb
                    bne       VdpGs0h
                    lbsr      VdpSprA   ; colours: 16 lines of the foreground
                    tfr       d,x
                    lbsr      VdpSetWr
                    lbsr      VdpFg
                    anda      #$0F
                    ldb       #16
VdpGs0i             sta       VDPDAT
                    decb
                    bne       VdpGs0i
                    lda       #V9R8&$FD ; sprites on (where it was: a new shape
                    ldb       #8        ; keeps the cursor's place, as on CoWin)
                    lbsr      VdpReg
                    leas      35+GP.ESZ,s
                    rts
VdpGcB1             leas      35+GP.ESZ,s
VdpGcBB             lda       #E$BadBuf
                    sta       V9.Err,u
                    rts

* VdpGcIni: sprite 0 at the window's top left with pattern 0, and the
* end mark (Y = 216) on sprite 1, so nothing else shows when GCSet
* turns the sprites on
VdpGcIni
                    ldx       #0
                    ldy       #0
                    lbsr      VdpGcPos
                    lbsr      VdpSprA
                    leax      2,x
                    lbsr      VdpSetWr
                    clra                ; (not CLR: it would read the port
                    sta       VDPDAT    ; first and skip a byte)
                    sta       VDPDAT
                    lda       #216
                    sta       VDPDAT
                    rts

* OpPutGC: the graphics cursor to V9.GX, V9.GY. As on CoWin these are
* the window's own pixels whatever ScaleSw says (320 or 640 wide, as the
* CoCo 3 types 8 and 7, by 192), and a point past the edge wraps round.
OpPutGC
                    lda       V9.NoScl,u
                    pshs      a
                    lda       #1
                    sta       V9.NoScl,u
                    lbsr      VdpLW
                    pshs      d
                    ldd       V9.GX,u
VdpPg2              cmpd      ,s        ; X past the right edge: wraps
                    blo       VdpPg3
                    subd      ,s
                    bra       VdpPg2
VdpPg3              tfr       d,x
                    lbsr      VdpLH
                    std       ,s
                    ldd       V9.GY,u
VdpPg4              cmpd      ,s
                    blo       VdpPg5
                    subd      ,s
                    bra       VdpPg4
VdpPg5              tfr       d,y
                    leas      2,s
                    bsr       VdpGcPos
                    puls      a
                    sta       V9.NoScl,u
                    rts
* VdpGcPos: sprite 0 to window point X, Y
*   Stack: 0 pixel X, 2 pixel Y
VdpGcPos
                    pshs      x,y
                    ldd       0,s
                    lbsr      VdpMapX
                    std       0,s
                    ldd       2,s
                    lbsr      VdpMapY
                    decb                ; a sprite shows one line below its Y
                    stb       2,s
                    lbsr      VdpWait
                    lbsr      VdpSprA
                    lbsr      VdpSetWr
                    lda       2,s
                    sta       VDPDAT    ; Y
                    ldd       0,s
                    pshs      d
                    ldb       V9.Cols,u
                    cmpb      #80
                    puls      d
                    bne       VdpGp1
                    lsra                ; G6: sprite X counts 2 pixels
                    rorb
VdpGp1              stb       VDPDAT    ; X
                    leas      4,s
                    rts

* OpPatSel: V9.NX, NY = group, buffer -> the pattern, or E$BadBuf in
* V9.Err if there is no such buffer
OpPatSel
                    lda       V9.NX,u
                    ldb       V9.NY,u
                    lbsr      VdpGFind
                    bcs       VdpQs1
                    ldd       V9.NX,u
                    std       V9.PatG,u
                    rts
VdpQs1              lda       #E$BadBuf
                    sta       V9.Err,u
                    rts

* OpPatOn: prepare the tile for the drawing command about to run. Nothing
* (PatW = 0) if the buffer has gone. V9.CLop must still be 0.
*   Stack: 0 tile width, 1.. the buffer's list entry.
OpPatOn
                    clr       V9.PatW,u
                    lda       V9.PatG,u
                    ldb       V9.PatB,u
                    lbsr      VdpGFind
                    lbcs      VdpQo9
                    leas      -(GP.ESZ+1),s
                    leay      1,s
                    lbsr      VdpGRd
                    ldd       GE.HS+1,s
                    cmpd      #$FFFF
                    lbeq      VdpQo8    ; a font
                    ldd       GE.H+1,s
                    lbeq      VdpQo8
                    cmpd      #8
                    bls       VdpQo1
                    ldd       #8
VdpQo1              stb       V9.PatH,u
                    ldd       GE.W+1,s
                    lbeq      VdpQo8
                    cmpd      #32
                    bls       VdpQo2
                    ldd       #32
VdpQo2              stb       0,s
                    leas      -GS.SIZE,s ; copy the tile from the strips (IMP)
                    ldd       GE.LINE+1+GS.SIZE,s
                    std       GS.LINE,s
                    ldd       GE.HS+1+GS.SIZE,s
                    std       GS.HS,s
                    ldd       GE.W+1+GS.SIZE,s
                    lbsr      VdpGWp
                    std       GS.WP,s
                    clra
                    ldb       GS.SIZE,s
                    std       GS.W,s
                    ldb       V9.PatH,u
                    std       GS.N,s
                    lbsr      VdpTileX
                    std       GS.X,s
                    lbsr      VdpTileY
                    std       GS.Y,s
                    clr       GS.DIR,s
                    leay      ,s
                    lbsr      VdpGStr
                    leas      GS.SIZE,s
                    ldd       V9.GX,u   ; AND it with the foreground colour
                    pshs      d
                    ldd       V9.GY,u
                    pshs      d
                    clra
                    ldb       4,s
                    std       V9.GX,u
                    ldb       V9.PatH,u
                    std       V9.GY,u
                    lbsr      VdpTileY
                    tfr       d,y
                    lbsr      VdpTileX
                    tfr       d,x
                    lda       #1        ; LMMV with AND
                    sta       V9.CLop,u
                    lbsr      VdpLmmv
                    clr       V9.CLop,u
                    puls      d
                    std       V9.GY,u
                    puls      d
                    std       V9.GX,u
                    lda       0,s
                    sta       V9.PatW,u ; patterned from now on
VdpQo8              leas      GP.ESZ+1,s
VdpQo9              rts

* VdpRm: D mod X (X = 1..255). Preserves X and Y. A power of two (the
* usual pattern sizes, 32 and 8) is a mask.
VdpRm
                    pshs      d,x
                    ldd       2,s
                    subd      #1
                    pshs      d         ; 0 X-1, 2 value, 4 X
                    anda      4,s
                    andb      5,s
                    pshs      d
                    ldd       ,s++      ; X AND (X-1) = 0: a power of two
                    bne       VdpRm0
                    ldd       2,s
                    anda      0,s
                    andb      1,s
                    leas      4,s
                    puls      x,pc
VdpRm0              leas      2,s
                    puls      d,x
*   Stack: 0 bit counter, 1 value
                    pshs      d
                    lda       #16
                    pshs      a
                    ldd       #0
VdpRm1              asl       2,s
                    rol       1,s
                    rolb
                    rola
                    pshs      x
                    cmpd      ,s++
                    blo       VdpRm2
                    pshs      x
                    subd      ,s++
VdpRm2              dec       0,s
                    bne       VdpRm1
                    leas      3,s
                    rts

* VdpQr: VdpLmmv with the pattern: V9.GX x V9.GY at screen pixel X,Y,
* copied from the tile (LMMM with the LSet operation) in pieces that line
* up with the tile grid. Preserves X and Y.
*   Stack: 0 x, 2 y, 4 x end, 6 y end, 8 tile column of the first x,
*   10 tile row, 12 piece height, 14 tile line, 16 tile column, 18 piece
*   width; X at 20, Y at 22.
VdpQr
                    pshs      x,y
                    leas      -20,s
                    ldd       V9.GX,u
                    lbeq      VdpQr9
                    ldd       V9.GY,u
                    lbeq      VdpQr9
                    tfr       x,d
                    addd      V9.GX,u
                    std       4,s
                    tfr       y,d
                    addd      V9.GY,u
                    std       6,s
                    sty       2,s
                    ldb       V9.PatW,u
                    clra
                    tfr       d,x
                    ldd       20,s
                    lbsr      VdpRm
                    std       8,s
                    ldb       V9.PatH,u
                    clra
                    tfr       d,x
                    ldd       22,s
                    lbsr      VdpRm
                    std       10,s
                    lbsr      VdpTileY
                    std       14,s
VdpQr1              ldd       2,s       ; each band of rows
                    cmpd      6,s
                    lbhs      VdpQr9
                    ldb       V9.PatH,u
                    clra
                    subd      10,s
                    std       12,s
                    ldd       6,s
                    subd      2,s
                    cmpd      12,s
                    bhs       VdpQr2
                    std       12,s
VdpQr2              ldd       20,s
                    std       0,s
                    ldd       8,s
                    std       16,s
VdpQr3              ldd       0,s       ; each piece of the band
                    cmpd      4,s
                    bhs       VdpQr5
                    ldb       V9.PatW,u
                    clra
                    subd      16,s
                    std       18,s
                    ldd       4,s
                    subd      0,s
                    cmpd      18,s
                    bhs       VdpQr4
                    std       18,s
VdpQr4              ldd       12,s
                    pshs      d         ; ny
                    ldd       20,s
                    pshs      d         ; nx (18 + 2)
                    ldd       6,s
                    pshs      d         ; dy (2 + 4)
                    ldd       6,s
                    pshs      d         ; dx (0 + 6)
                    ldd       22,s      ; sy = tile line + tile row (14 + 8)
                    addd      18,s      ; (10 + 8)
                    pshs      d
                    lbsr      VdpTileX
                    addd      26,s
                    pshs      d         ; sx = tile X + column (16 + 10)
                    lbsr      VdpLmmm
                    leas      12,s
                    ldd       0,s
                    addd      18,s
                    std       0,s
                    ldd       #0
                    std       16,s
                    bra       VdpQr3
VdpQr5              ldd       2,s
                    addd      12,s
                    std       2,s
                    ldd       #0
                    std       10,s
                    lbra      VdpQr1
VdpQr9              leas      20,s
                    puls      x,y,pc

* VdpQl: VdpLineDraw with the pattern. X = {x1,y1,x2,y2} in pixels.
* Horizontal and vertical lines are rectangles (VdpQr), others are drawn
* a pixel at a time (Bresenham). V9.GX and V9.GY are kept.
*   Stack: 0 x, 2 y, 4 |dx|, 6 |dy|, 8 error, 10 x step, 11 y step,
*   12 x2, 14 y2; 16 the saved V9.GY, 18 V9.GX.
VdpQl
                    ldd       V9.GX,u
                    pshs      d
                    ldd       V9.GY,u
                    pshs      d
                    leas      -16,s
                    ldd       0,x
                    std       0,s
                    ldd       2,x
                    std       2,s
                    ldd       4,x
                    std       12,s
                    ldd       6,x
                    std       14,s
                    lda       #1
                    sta       10,s
                    sta       11,s
                    ldd       12,s
                    subd      0,s
                    bpl       VdpQl1
                    coma
                    comb
                    addd      #1
                    neg       10,s
VdpQl1              std       4,s
                    ldd       14,s
                    subd      2,s
                    bpl       VdpQl2
                    coma
                    comb
                    addd      #1
                    neg       11,s
VdpQl2              std       6,s
                    ldd       4,s
                    beq       VdpQl7    ; vertical
                    ldd       6,s
                    beq       VdpQl7    ; horizontal
                    ldd       4,s
                    subd      6,s
                    std       8,s       ; error = dx - dy
VdpQl3              ldx       0,s       ; the pixel
                    ldy       2,s
                    ldd       #1
                    std       V9.GX,u
                    std       V9.GY,u
                    lbsr      VdpQr
                    ldd       0,s
                    cmpd      12,s
                    bne       VdpQl4
                    ldd       2,s
                    cmpd      14,s
                    beq       VdpQl9    ; the last one
VdpQl4              ldd       8,s       ; e2 = 2 * error
                    aslb
                    rola
                    pshs      d         ; (2 pushed)
                    addd      8,s       ; e2 + dy > 0: a step in X
                    ble       VdpQl5
                    ldd       10,s
                    subd      8,s
                    std       10,s
                    ldb       12,s
                    sex
                    addd      2,s
                    std       2,s
VdpQl5              puls      d
                    cmpd      4,s       ; e2 < dx: a step in Y
                    bge       VdpQl3
                    ldd       8,s
                    addd      4,s
                    std       8,s
                    ldb       11,s
                    sex
                    addd      2,s
                    std       2,s
                    bra       VdpQl3
VdpQl7              ldx       0,s       ; a rectangle from the smaller ends
                    tst       10,s
                    bpl       VdpQl8
                    ldx       12,s
VdpQl8              ldy       2,s
                    tst       11,s
                    bpl       VdpQl8a
                    ldy       14,s
VdpQl8a             ldd       4,s
                    addd      #1
                    std       V9.GX,u
                    ldd       6,s
                    addd      #1
                    std       V9.GY,u
                    lbsr      VdpQr
VdpQl9              leas      16,s
                    puls      d
                    std       V9.GY,u
                    puls      d
                    std       V9.GX,u
                    rts

* OpEllFill: filled ellipse ($1B $53 FCircle, $1B $54 FEllipse), the same
* shape as OpEllipse's outline.
OpEllFill
                    lda       #$80
                    sta       V9.ArcOn,u
                    lbra      VdpElGo

* VdpSMul: D * X (signed 16 bits) -> the 32-bit signed product at Y (big
* endian). Preserves X and Y.
VdpSMul
                    pshs      x,y
                    clr       ,-s       ; sign of the product
                    tsta
                    bpl       VdpSm1
                    inc       ,s
                    coma
                    comb
                    addd      #1
VdpSm1              pshs      d         ; 0 |a|  2 sign  3 b
                    ldd       3,s
                    bpl       VdpSm2
                    coma
                    comb
                    addd      #1
                    pshs      d
                    lda       4,s
                    eora      #1
                    sta       4,s
                    puls      d
VdpSm2              pshs      d         ; 0 |b|  2 |a|  4 sign
                    lda       3,s
                    ldb       1,s
                    mul
                    std       2,y       ; alo*blo
                    lda       2,s
                    ldb       0,s
                    mul
                    std       0,y       ; ahi*bhi
                    lda       3,s
                    ldb       0,s
                    mul                 ; alo*bhi
                    addd      1,y
                    std       1,y
                    bcc       VdpSm3
                    inc       0,y
VdpSm3              lda       2,s
                    ldb       1,s
                    mul                 ; ahi*blo
                    addd      1,y
                    std       1,y
                    bcc       VdpSm4
                    inc       0,y
VdpSm4              tst       4,s
                    beq       VdpSm5
                    com       0,y       ; negative: two's complement
                    com       1,y
                    com       2,y
                    com       3,y
                    inc       3,y
                    bne       VdpSm5
                    inc       2,y
                    bne       VdpSm5
                    inc       1,y
                    bne       VdpSm5
                    inc       0,y
VdpSm5              leas      5,s
                    puls      x,y,pc

* VdpSide: X,Y = a point, as an offset in pixels from the ellipse centre.
* A = 1 if it is on the kept side of the arc's line A -> B (A = V9.NX,
* V9.NW; B = V9.Skip, VD.NChar; offsets in pixels too), 0 if not:
*   kept when (bx-ax)*(py-ay) - (by-ay)*(px-ax) <= 0
* (with Y downwards: the side to the left of A -> B, as CoWin does: a line
* drawn from left to right keeps the upper part).
*   Stack: 0-3 first product, 4-7 second product, 8 px, 10 py.
VdpSide
                    pshs      x,y
                    leas      -8,s
                    ldd       10,s
                    subd      V9.NW,u
                    tfr       d,x       ; py - ay
                    ldd       V9.Skip,u
                    subd      V9.NX,u   ; bx - ax
                    leay      0,s
                    lbsr      VdpSMul
                    ldd       8,s
                    subd      V9.NX,u
                    tfr       d,x       ; px - ax
                    ldd       VD.NChar,u
                    subd      V9.NW,u   ; by - ay
                    leay      4,s
                    lbsr      VdpSMul
                    ldd       0,s       ; first <= second (32 bits, signed)?
                    cmpd      4,s
                    blt       VdpSd1
                    bgt       VdpSd0
                    ldd       2,s
                    cmpd      6,s
                    bls       VdpSd1
VdpSd0              clra
                    bra       VdpSd2
VdpSd1              lda       #1
VdpSd2              leas      12,s
                    rts

* OpArc: Arc3P. Radii in V9.GX, V9.GY; the line, as offsets from the centre
* in window coordinates: point 1 in V9.NX (word) and V9.NW (word), point 2
* in V9.Skip and VD.NChar (the last parameter pair). As in CoWin, the line's
* points must lie in the normal coordinate range (0 .. logical width-1,
* 0 .. logical height-1): otherwise nothing is drawn and the command
* returns E$ICoord (189). The line is turned into pixels, then the ellipse
* code draws only the kept part.
OpArc
                    lbsr      VdpLW
                    pshs      d
                    lbsr      VdpLH
                    pshs      d         ; 0,s logical height  2,s logical width
                    ldd       V9.NX,u
                    cmpd      2,s       ; (negative values are huge here)
                    bhs       VdpAr8
                    ldd       V9.Skip,u
                    cmpd      2,s
                    bhs       VdpAr8
                    ldd       V9.NW,u
                    cmpd      0,s
                    bhs       VdpAr8
                    ldd       VD.NChar,u
                    cmpd      0,s
                    bhs       VdpAr8
                    leas      4,s
                    ldd       V9.NX,u
                    lbsr      VdpSgX
                    std       V9.NX,u
                    ldd       V9.NW,u
                    lbsr      VdpSgY
                    std       V9.NW,u
                    ldd       V9.Skip,u
                    lbsr      VdpSgX
                    std       V9.Skip,u
                    ldd       VD.NChar,u
                    lbsr      VdpSgY
                    std       VD.NChar,u
                    lda       #1
                    sta       V9.ArcOn,u
                    lbra      VdpElGo
VdpAr8              leas      4,s
                    lda       #E$ICoord
                    sta       V9.Err,u  ; returned at the end of the command
                    rts

* ===================================================================
* FFill: flood fill from the draw pointer. Every pixel connected to it
* (up, down, left, right) that has the same colour as the pixel under the
* draw pointer is painted in the foreground colour, inside the working area.
* Scanline method: a seed point is widened left and right into a run of
* that colour, the run is painted with one LMMV, and the rows above and
* below are scanned for runs still to do; the first pixel of each such run
* is put on a list kept in VRAM ($1F000-$1FFEF, 1020 entries of 4 bytes).
* If the list fills up, the remaining seeds are dropped (the fill stops
* short rather than overwrite anything).
* With a Pattern or an LSet operation the fill is done twice: pass 1 in
* plain colour as above (a pattern could leave pixels of the colour being
* replaced, and the fill would never end), keeping each run in a log;
* pass 2 draws the logged runs again with the pattern and LSet (for LSet,
* each run first gets back the colour it had).
* ===================================================================
* VdpRdSet: X = pixel x, Y = pixel line (screen) -> VRAM read address of
* the byte holding that pixel (G4: line*128 + x/2, G6: line*256 + x/2).
* Waits for the command engine first. Preserves X and Y.
VdpRdSet
                    pshs      x,y
                    lbsr      VdpWait
                    tfr       y,d       ; b = line (0-211)
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpRs6
                    lda       #128
                    mul                 ; g4: line*128
                    bra       VdpRs7
VdpRs6              tfr       b,a
                    clrb                ; g6: line*256
VdpRs7              pshs      d
                    tfr       x,d
                    lsra
                    rorb                ; x/2
                    addd      ,s++
                    tfr       d,x
                    clr       V9.Hi,u
                    lbsr      VdpSetRd
                    puls      x,y,pc

* VdpPix: X = pixel x, Y = pixel line -> A = its colour. Preserves X, Y.
VdpPix
                    lbsr      VdpRdSet
                    lda       VDPDAT
                    pshs      a
                    tfr       x,d
                    bitb      #1        ; odd x?
                    puls      a         ; (PULS keeps the flags)
                    bne       VdpPx1
                    lsra                ; even x: high nibble
                    lsra
                    lsra
                    lsra
                    rts
VdpPx1              anda      #$0F      ; odd x: low nibble
                    rts

* VdpFPush: put the seed X,Y on the fill list. Carry set if it is full.
* Preserves X and Y.
VdpFPush
                    pshs      d
                    ldd       V9.FSP,u
                    cmpd      #$FFF0
                    bhs       VdpFp9
                    pshs      x,y
                    lbsr      VdpWait
                    ldx       V9.FSP,u
                    lda       #4
                    sta       V9.Hi,u   ; upper 64K
                    lbsr      VdpSetWr
                    clr       V9.Hi,u
                    lda       0,s
                    sta       VDPDAT
                    lda       1,s
                    sta       VDPDAT
                    lda       2,s
                    sta       VDPDAT
                    lda       3,s
                    sta       VDPDAT
                    puls      x,y
                    ldd       V9.FSP,u
                    addd      #4
                    std       V9.FSP,u
                    andcc     #$FE
                    puls      d,pc
VdpFp9              orcc      #1
                    puls      d,pc

* VdpFPop: take the last seed from the fill list into X,Y. Carry set if
* the list is empty. Clobbers D.
VdpFPop
                    ldd       V9.FSP,u
                    cmpd      #$F000
                    bls       VdpFo9
                    subd      #4
                    std       V9.FSP,u
                    tfr       d,x
                    lbsr      VdpWait
                    lda       #4
                    sta       V9.Hi,u
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    lda       VDPDAT
                    ldb       VDPDAT
                    pshs      d
                    lda       VDPDAT
                    ldb       VDPDAT
                    tfr       d,y
                    puls      x
                    andcc     #$FE
                    rts
VdpFo9              orcc      #1
                    rts

* OpFFill. Stack frame (offsets from S inside OpFFill; the scanning
* subroutine VdpFScan sees them 2 higher):
*   0 left pixel  2 right pixel  4 top line  6 bottom line (working area)
*   8 scan x  10 row  12 run start  14 run end  16 neighbour row
*   18 colour to replace  19 in-a-run flag  20 current VRAM byte
FF.L                equ       0
FF.R                equ       2
FF.T                equ       4
FF.B                equ       6
FF.X                equ       8
FF.Y                equ       10
FF.XL               equ       12
FF.XR               equ       14
FF.NY               equ       16
FF.TGT              equ       18
FF.RUN              equ       19
FF.CUR              equ       20
FF.PW               equ       22        Pattern tile width (0 = none) and
FF.LOP              equ       23        LSet operation, put aside for pass 2
FF.LOG              equ       24        next free byte of the run log
FF.LEND             equ       26        the log's end
FF.TG2              equ       28        the colour to replace, in both nibbles
FF.SIZE             equ       30
OpFFill
                    ldx       V9.DPX,u
                    ldy       V9.DPY,u
                    lbsr      VdpGPos
                    lbcs      VdpFf99   ; draw pointer outside the area
                    leas      -FF.SIZE,s
                    stx       FF.X,s
                    sty       FF.Y,s
                    lda       V9.PatW,u ; pass 1 fills in plain colour
                    sta       FF.PW,s
                    lda       V9.CLop,u
                    sta       FF.LOP,s
                    clr       V9.PatW,u
                    clr       V9.CLop,u
                    lbsr      VdpFLog
                    std       FF.LOG,s
                    stx       FF.LEND,s
                    lda       V9.AX,u
                    lbsr      VdpPX
                    std       FF.L,s
                    lda       V9.AW,u
                    ldb       #6
                    mul
                    addd      FF.L,s
                    subd      #1
                    std       FF.R,s
                    lda       V9.AY,u
                    lbsr      VdpPY
                    std       FF.T,s
                    lda       V9.AH,u
                    ldb       #8
                    mul
                    addd      FF.T,s
                    subd      #1
                    std       FF.B,s
                    ldx       FF.X,s
                    ldy       FF.Y,s
                    lbsr      VdpPix
                    sta       FF.TGT,s
                    lsla                ; and doubled, to test 2 pixels at once
                    lsla
                    lsla
                    lsla
                    ora       FF.TGT,s
                    sta       FF.TG2,s
                    lbsr      VdpFg
                    cmpa      FF.TGT,s
                    lbeq      VdpFf9    ; already the fill colour: nothing to do
                    ldd       #$F000
                    std       V9.FSP,u  ; empty list
                    lbsr      VdpFPush
VdpFf1              lbsr      VdpBreath ; (interrupts in, once per run)
                    lbsr      VdpFPop   ; next seed
                    lbcs      VdpFf9    ; none left: done
                    lbsr      VdpPix
                    cmpa      FF.TGT,s
                    bne       VdpFf1    ; already painted
                    stx       FF.XL,s
                    stx       FF.XR,s
                    sty       FF.Y,s
VdpFf2              ldx       FF.XL,s   ; widen to the left, pixel by pixel
                    cmpx      FF.L,s
                    beq       VdpFf3
                    leax      -1,x
                    lbsr      VdpPix
                    cmpa      FF.TGT,s
                    bne       VdpFf3
                    stx       FF.XL,s
                    bra       VdpFf2
VdpFf3              ldd       FF.XR,s   ; widen to the right, reading in order
                    cmpd      FF.R,s
                    bhs       VdpFf6
                    addd      #1
                    std       FF.X,s
                    tfr       d,x
                    lbsr      VdpRdSet
                    ldb       FF.X+1,s
                    bitb      #1
                    beq       VdpFf4
                    lda       VDPDAT    ; odd start: its byte now
                    sta       FF.CUR,s
VdpFf4              ldb       FF.X+1,s
                    bitb      #1
                    bne       VdpFf4o
                    lda       VDPDAT
                    sta       FF.CUR,s
                    cmpa      FF.TG2,s  ; both pixels of the colour, and both
                    bne       VdpFf4h   ; inside: take them together
                    ldd       FF.X,s
                    addd      #1
                    cmpd      FF.R,s
                    bhi       VdpFf4i
                    std       FF.XR,s
                    cmpd      FF.R,s
                    lbhs      VdpFf6
                    addd      #1
                    std       FF.X,s
                    bra       VdpFf4
VdpFf4i             lda       FF.CUR,s
VdpFf4h             lsra
                    lsra
                    lsra
                    lsra
                    bra       VdpFf4g
VdpFf4o             lda       FF.CUR,s
                    anda      #$0F
VdpFf4g             cmpa      FF.TGT,s
                    bne       VdpFf6
                    ldd       FF.X,s
                    std       FF.XR,s
                    cmpd      FF.R,s
                    bhs       VdpFf6
                    addd      #1
                    std       FF.X,s
                    bra       VdpFf4
VdpFf6              ldd       FF.XR,s   ; paint the run
                    subd      FF.XL,s
                    addd      #1
                    std       V9.GX,u
                    ldd       #1
                    std       V9.GY,u
                    ldx       FF.XL,s
                    ldy       FF.Y,s
                    lbsr      VdpLmmv
                    lda       FF.PW,s   ; a pattern or LSet: log the run
                    ora       FF.LOP,s
                    beq       VdpFf6b
                    ldd       FF.LOG,s
                    addd      #6
                    cmpd      FF.LEND,s
                    bhi       VdpFf6b   ; log full: this run stays plain
                    lbsr      VdpWait
                    ldx       FF.LOG,s
                    clr       V9.Hi,u
                    lbsr      VdpSetWr
                    ldd       FF.Y,s
                    sta       VDPDAT
                    stb       VDPDAT
                    ldd       FF.XL,s
                    sta       VDPDAT
                    stb       VDPDAT
                    ldd       V9.GX,u
                    sta       VDPDAT
                    stb       VDPDAT
                    ldd       FF.LOG,s
                    addd      #6
                    std       FF.LOG,s
VdpFf6b             ldd       FF.Y,s    ; the row above
                    cmpd      FF.T,s
                    bls       VdpFf7
                    subd      #1
                    std       FF.NY,s
                    lbsr      VdpFScan
VdpFf7              ldd       FF.Y,s    ; the row below
                    cmpd      FF.B,s
                    lbhs      VdpFf1
                    addd      #1
                    std       FF.NY,s
                    lbsr      VdpFScan
                    lbra      VdpFf1
VdpFf9              lda       FF.PW,s   ; pass 2: the logged runs again,
                    ora       FF.LOP,s  ; with the pattern and LSet
                    beq       VdpFz9
                    lda       FF.PW,s
                    sta       V9.PatW,u
                    lda       FF.LOP,s
                    sta       V9.CLop,u
                    lbsr      VdpFLog
                    std       FF.X,s    ; read pointer
VdpFz1              lbsr      VdpBreath
                    ldd       FF.X,s
                    cmpd      FF.LOG,s
                    bhs       VdpFz9
                    lbsr      VdpWait
                    ldx       FF.X,s
                    clr       V9.Hi,u
                    lbsr      VdpSetRd
                    lda       VDPDAT
                    ldb       VDPDAT
                    tfr       d,y       ; row
                    lda       VDPDAT
                    ldb       VDPDAT
                    pshs      d         ; left pixel
                    lda       VDPDAT
                    ldb       VDPDAT
                    std       V9.GX,u   ; width
                    puls      x
                    ldd       #1
                    std       V9.GY,u
                    tst       V9.CLop,u
                    beq       VdpFz2
                    lda       V9.PatW,u ; LSet: first the colour that was
                    ldb       V9.CLop,u ; there, so the logic works on it
                    pshs      d
                    clr       V9.PatW,u
                    clr       V9.CLop,u
                    lda       FF.TGT+2,s
                    lbsr      VdpLmmC
                    puls      d
                    sta       V9.PatW,u
                    stb       V9.CLop,u
VdpFz2              lbsr      VdpLmmv   ; pattern (VdpQr) or colour, with LSet
                    ldd       FF.X,s
                    addd      #6
                    std       FF.X,s
                    bra       VdpFz1
VdpFz9              leas      FF.SIZE,s
VdpFf99             rts

* VdpFLog: D = the run log's first VRAM byte, X = its end (page 0, from
* line 212 to the sprite tables: G4 $6A00-$73FF, G6 $D400-$EFFF)
VdpFLog
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpFl1
                    ldx       #$7400
                    ldd       #$6A00
                    rts
VdpFl1              ldx       #$F000
                    ldd       #$D400
                    rts

* VdpFScan: scan row FF.NY from FF.XL to FF.XR (OpFFill's frame, 2 higher
* here) and put the first pixel of every run of the colour to replace on
* the fill list. Pixels are read in order; after a push (which moves the
* VRAM address) reading starts again at the next unread byte.
VdpFScan
                    clr       FF.RUN+2,s
                    ldx       FF.XL+2,s ; X = pixel, Y = the row throughout
                    ldy       FF.NY+2,s
                    lbsr      VdpRdSet
                    tfr       x,d
                    bitb      #1
                    beq       VdpFs1
                    lda       VDPDAT    ; odd start: its low pixel alone
                    anda      #$0F
                    bsr       VdpFsPix
                    leax      1,x
VdpFs1              cmpx      FF.XR+2,s ; X even here: a byte, two pixels
                    bhi       VdpFs9
                    lda       VDPDAT
                    sta       FF.CUR+2,s
                    cmpx      FF.XR+2,s
                    beq       VdpFsL    ; only its high pixel is in the span
                    cmpa      FF.TG2+2,s
                    bne       VdpFs3
                    tst       FF.RUN+2,s ; both of the colour
                    bne       VdpFs2
                    inc       FF.RUN+2,s ; a run starts: its seed
                    lbsr      VdpFPush
                    leax      2,x
                    lbsr      VdpRdSet  ; (the push moved the VRAM address)
                    bra       VdpFs1
VdpFs2              leax      2,x
                    bra       VdpFs1
VdpFs3              lsra                ; neither of the colour: no run
                    lsra
                    lsra
                    lsra
                    cmpa      FF.TGT+2,s
                    beq       VdpFs4
                    lda       FF.CUR+2,s
                    anda      #$0F
                    cmpa      FF.TGT+2,s
                    beq       VdpFs4
                    clr       FF.RUN+2,s
                    leax      2,x
                    bra       VdpFs1
VdpFs4              lda       FF.CUR+2,s ; one of each: pixel by pixel
                    lsra
                    lsra
                    lsra
                    lsra
                    bsr       VdpFsPix
                    leax      1,x
                    lda       FF.CUR+2,s
                    anda      #$0F
                    bsr       VdpFsPix
                    leax      1,x
                    bra       VdpFs1
VdpFsL              lsra
                    lsra
                    lsra
                    lsra
                    bsr       VdpFsPix
VdpFs9              rts

* VdpFsPix: A = the colour of pixel X on row Y (VdpFScan's frame, 4 higher
* here): a seed where a run starts; after a push the VRAM address is set
* again to the next byte not read yet. Preserves X, Y.
VdpFsPix
                    cmpa      FF.TGT+4,s
                    bne       VdpFsP8
                    tst       FF.RUN+4,s
                    bne       VdpFsP9
                    inc       FF.RUN+4,s
                    lbsr      VdpFPush
                    pshs      x
                    tfr       x,d
                    orb       #1
                    addd      #1
                    tfr       d,x
                    lbsr      VdpRdSet
                    puls      x,pc
VdpFsP8             clr       FF.RUN+4,s
VdpFsP9             rts

* ===================================================================
* Get/Put buffers (DfnGPBuf, KilBuf, GetBlk, PutBlk). A buffer is a
* rectangle of screen pixels kept folded in a band of VRAM lines (see
* VdpGStr), so GetBlk and PutBlk are LMMM block copies, one per strip. The list of buffers is 64 entries of
* GP.ESZ bytes at line 256; entry 0 only holds the lowest line in use by
* buffers (they are taken from the top of the free space downwards).
* A killed buffer leaves a hole (group 0, lines kept) that a new buffer
* of no more lines can take; holes at the bottom are given back.
* ===================================================================
GP.LINE             equ       256       the list's first line
GP.ESZ              equ       16
GP.NENT             equ       64
GE.GRP              equ       0         group (0 = free entry or hole)
GE.BFN              equ       1         buffer number
GE.LINE             equ       2         first VRAM line of the buffer's band
GE.RL               equ       4         lines in the band (0 = unused entry)
GE.W                equ       6         stored block width (pixels, 0 = empty)
GE.H                equ       8         stored block height (lines)
GE.LEN              equ       10        size in bytes (as CoWin counts it)
GE.HS               equ       12        rows per strip (see VdpGStr)

* Folded storage: a block W pixels wide is kept as strips side by side
* across the VRAM line, each strip holding HS of its rows: strip j (rows
* j*HS ..) at X = j * pitch (W rounded up to even), from the band's first
* line. As many strips as fit in a line (256 pixels in G4, 512 in G6), so
* a narrow block takes few lines: a 32x8 pattern takes 1 line, not 8.
* Overlay saves are kept the same way.

* VdpGWp: D = a block's width -> D = its strip pitch (even)
VdpGWp
                    addd      #1
                    andb      #$FE
                    rts

* VdpGHs: D = width, X = height (pixels, both 1 or more) -> D = rows per
* strip = height / strips per line, rounded up. Preserves Y.
*   Stack: 0 pitch, then strips per line; 2 height.
VdpGHs
                    pshs      x,y
                    bsr       VdpGWp
                    pshs      d
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpHs1
                    ldd       #256
                    bra       VdpHs2
VdpHs1              ldd       #512
VdpHs2              ldx       #0
VdpHs3              subd      0,s
                    bcs       VdpHs4
                    leax      1,x
                    bra       VdpHs3
VdpHs4              stx       0,s       ; strips per line
                    bne       VdpHs5
                    ldx       #1
                    stx       0,s
VdpHs5              ldd       2,s
                    addd      0,s
                    subd      #1
                    ldx       #0
VdpHs6              subd      0,s
                    bcs       VdpHs7
                    leax      1,x
                    bra       VdpHs6
VdpHs7              tfr       x,d
                    leas      4,s
                    puls      y,pc

* VdpGStr: copy a folded block between its band and a place on the screen
* (or anywhere in VRAM), its first rows and columns: Y = a parameter
* block (GS.*). LMMM, so V9.CLop applies (0 but for PutBlk).
GS.LINE             equ       0         the band's first line
GS.HS               equ       2         rows per strip
GS.WP               equ       4         strip pitch
GS.W                equ       6         columns to copy
GS.N                equ       8         rows to copy (from row 0)
GS.X                equ       10        the place: X
GS.Y                equ       12        ... Y
GS.DIR              equ       14        0: band -> place, 1: place -> band
GS.SIZE             equ       16
*   Stack: 0 first row of this strip, 2 its X; Y at 4.
VdpGStr
                    pshs      y
                    leas      -4,s
                    ldd       #0
                    std       0,s
                    std       2,s
VdpGs1              ldy       4,s
                    ldd       GS.N,y
                    subd      0,s
                    lbls      VdpGs9    ; all rows done
                    cmpd      GS.HS,y
                    bls       VdpGs2
                    ldd       GS.HS,y
VdpGs2              pshs      d         ; ny
                    ldd       GS.W,y
                    pshs      d         ; nx
                    tst       GS.DIR,y
                    bne       VdpGs3
                    ldd       GS.Y,y
                    addd      4,s
                    pshs      d         ; dy = place y + first row
                    ldd       GS.X,y
                    pshs      d         ; dx
                    ldd       GS.LINE,y
                    pshs      d         ; sy
                    ldd       12,s
                    pshs      d         ; sx = strip x
                    bra       VdpGs4
VdpGs3              ldd       GS.LINE,y
                    pshs      d         ; dy
                    ldd       8,s
                    pshs      d         ; dx = strip x
                    ldd       GS.Y,y
                    addd      8,s
                    pshs      d         ; sy = place y + first row
                    ldd       GS.X,y
                    pshs      d         ; sx
VdpGs4              lbsr      VdpLmmm
                    leas      12,s
                    ldy       4,s
                    ldd       0,s
                    addd      GS.HS,y
                    std       0,s
                    ldd       2,s
                    addd      GS.WP,y
                    std       2,s
                    bra       VdpGs1
VdpGs9              leas      4,s
                    puls      y,pc

* VdpGTop: D = the line just above the buffer space (G4 992, G6 496)
VdpGTop
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpGt1
                    ldd       #992
                    rts
VdpGt1              ldd       #496
                    rts

* VdpGEnt: A = entry number -> X = its VRAM address, V9.Hi set. Waits for
* the command engine. Clobbers D.
VdpGEnt
                    lbsr      VdpWait
                    pshs      a
                    ldd       #GP.LINE
                    lbsr      VdpLineAddr
                    ldb       ,s+
                    clra
                    aslb
                    rola
                    aslb
                    rola
                    aslb
                    rola
                    aslb
                    rola                ; entry * 16
                    leax      d,x
                    rts

* VdpGRd / VdpGWr: A = entry number, Y = a GP.ESZ-byte copy in RAM.
* Preserve A and Y.
VdpGRd
                    pshs      a,y
                    lbsr      VdpGEnt
                    ldb       #GP.ESZ
                    lbsr      VdpHdrGet
                    puls      a,y,pc
VdpGWr
                    pshs      a,y
                    lbsr      VdpGEnt
                    ldb       #GP.ESZ
                    lbsr      VdpHdrPut
                    puls      a,y,pc

* VdpGBot: D = the lowest line used by buffers. VdpGSBot: D = new value.
VdpGBot
                    pshs      x
                    clra
                    lbsr      VdpGEnt
                    lbsr      VdpSetRd
                    lda       VDPDAT
                    ldb       VDPDAT
                    clr       V9.Hi,u
                    puls      x,pc
VdpGSBot
                    pshs      d,x
                    clra
                    lbsr      VdpGEnt
                    lbsr      VdpSetWr
                    puls      d
                    sta       VDPDAT
                    stb       VDPDAT
                    clr       V9.Hi,u
                    puls      x,pc

* VdpGInit: an empty list (all zero, lowest line = the top of the space)
VdpGInit
                    clra
                    lbsr      VdpGEnt
                    lbsr      VdpSetWr
                    clr       V9.Hi,u
                    ldx       #GP.NENT*GP.ESZ
                    clra
VdpGi1              sta       VDPDAT
                    leax      -1,x
                    bne       VdpGi1
                    lbsr      VdpGTop
                    lbra      VdpGSBot

* VdpGFind: A = group, B = buffer -> A = its entry number (carry clear),
* or carry set if there is none. Clobbers B and X.
VdpGFind
                    pshs      d
                    lda       #1
                    pshs      a         ; 0 entry  1 group  2 buffer
VdpGf1              lda       ,s
                    lbsr      VdpGEnt
                    lbsr      VdpSetRd
                    lda       VDPDAT
                    ldb       VDPDAT
                    clr       V9.Hi,u
                    tsta
                    beq       VdpGf2    ; free
                    cmpa      1,s
                    bne       VdpGf2
                    cmpb      2,s
                    bne       VdpGf2
                    puls      a
                    leas      2,s
                    andcc     #$FE
                    rts
VdpGf2              inc       ,s
                    lda       ,s
                    cmpa      #GP.NENT
                    blo       VdpGf1
                    leas      3,s
                    orcc      #1
                    rts

* VdpGNew: Y = a new entry (group, buffer, size, length; GE.RL = lines
* needed). Takes a hole with enough lines, or an unused entry and lines
* below the lowest buffer, sets GE.LINE (and GE.RL, for a hole) and writes
* it. A = its entry number; carry set with B = error code if impossible.
*   Stack: 0 entry number, 1-16 a copy of an entry, 17 Y.
VdpGNew
                    pshs      y
                    leas      -17,s
                    lda       #1
                    sta       0,s
VdpGn1              lda       0,s       ; first a hole big enough
                    leay      1,s
                    lbsr      VdpGRd
                    lda       1+GE.GRP,s
                    bne       VdpGn2    ; in use
                    ldd       1+GE.RL,s
                    beq       VdpGn2    ; unused entry
                    ldy       17,s
                    cmpd      GE.RL,y
                    blo       VdpGn2    ; too small
                    std       GE.RL,y   ; take it, with all its lines
                    ldd       1+GE.LINE,s
                    std       GE.LINE,y
                    bra       VdpGnW
VdpGn2              inc       0,s
                    lda       0,s
                    cmpa      #GP.NENT
                    blo       VdpGn1
                    lda       #1        ; then an unused entry
                    sta       0,s
VdpGn3              lda       0,s
                    leay      1,s
                    lbsr      VdpGRd
                    lda       1+GE.GRP,s
                    bne       VdpGn4
                    ldd       1+GE.RL,s
                    beq       VdpGn5
VdpGn4              inc       0,s
                    lda       0,s
                    cmpa      #GP.NENT
                    blo       VdpGn3
                    ldb       #E$TblFul
                    bra       VdpGnE
VdpGn5              lbsr      VdpGBot   ; lines below the lowest buffer
                    pshs      d
                    subd      V9.OvEnd,u ; free lines above the overlays
                    ldy       19,s
                    cmpd      GE.RL,y
                    blo       VdpGnM
                    puls      d
                    subd      GE.RL,y
                    std       GE.LINE,y
                    lbsr      VdpGSBot
VdpGnW              lda       0,s
                    ldy       17,s
                    lbsr      VdpGWr
                    leas      17,s
                    andcc     #$FE
                    puls      y,pc
VdpGnM              leas      2,s
                    ldb       #E$NoRAM
VdpGnE              leas      17,s
                    orcc      #1
                    puls      y,pc

* VdpGKill: A = entry number. It becomes a hole (group 0, lines kept);
* then VdpGTrim gives back the holes at the bottom of the buffer space.
VdpGKill
                    pshs      a         ; (the font test below needs A)
                    leas      -GP.ESZ,s
                    leay      ,s
                    lbsr      VdpGRd
                    ldd       GE.LINE,s ; the selected font: back to the
                    cmpa      V9.FnH,u  ; built-in one
                    bne       VdpGk1
                    cmpb      V9.FnL,u
                    bne       VdpGk1
                    clr       V9.FnH,u
                    clr       V9.FnL,u
VdpGk1
                    clr       GE.GRP,s
                    clr       GE.BFN,s
                    lda       GP.ESZ,s  ; the entry number again
                    leay      ,s
                    lbsr      VdpGWr
                    leas      GP.ESZ+1,s
VdpGTrim
                    leas      -17,s     ; 0 entry number, 1-16 a copy
VdpGr0              lda       #1
                    sta       0,s
VdpGr1              lda       0,s
                    leay      1,s
                    lbsr      VdpGRd
                    lda       1+GE.GRP,s
                    bne       VdpGr2
                    ldd       1+GE.RL,s
                    beq       VdpGr2
                    lbsr      VdpGBot
                    cmpd      1+GE.LINE,s
                    bne       VdpGr2
                    addd      1+GE.RL,s ; a hole at the bottom: give it back
                    lbsr      VdpGSBot
                    ldd       #0
                    std       1+GE.RL,s
                    std       1+GE.LINE,s
                    lda       0,s
                    leay      1,s
                    lbsr      VdpGWr
                    bra       VdpGr0    ; and look again from the start
VdpGr2              inc       0,s
                    lda       0,s
                    cmpa      #GP.NENT
                    blo       VdpGr1
                    leas      17,s
                    rts

* VdpLmmm: block copy, LMMM (dot exact). Stack before the call:
*   0 ret  2 SX  4 SY  6 DX  8 DY  10 NX  12 NY
VdpLmmm
                    leas      -V9CB,s
                    ldd       V9CB+2,s
                    std       0,s
                    ldd       V9CB+4,s
                    std       2,s
                    ldd       V9CB+6,s
                    std       4,s
                    ldd       V9CB+8,s
                    std       6,s
                    ldd       V9CB+10,s
                    std       8,s
                    ldd       V9CB+12,s
                    std       10,s
                    clr       12,s
                    clr       13,s
                    lda       #$90      ; lmmm, logical operation IMP
                    ora       V9.CLop,u ; or LSet's (PutBlk)
                    sta       14,s
                    leax      ,s
                    lbsr      VdpExec
                    leas      V9CB,s
                    rts

* VdpGFit: clip a block to the working area. 0,s.. of the CALLER (2 higher
* here): x0 at GF.X, y0 at GF.Y, width GF.W, height GF.H (pixels).
GF.X                equ       16
GF.Y                equ       18
GF.W                equ       20
GF.H                equ       22
VdpGFit
                    lda       V9.AX,u
                    lbsr      VdpPX
                    pshs      d
                    lda       V9.AW,u
                    ldb       #6
                    mul
                    addd      ,s++
                    subd      GF.X+2,s  ; pixels from x0 to the right edge
                    cmpd      GF.W+2,s
                    bhs       VdpGt2
                    std       GF.W+2,s
VdpGt2              lda       V9.AY,u
                    lbsr      VdpPY
                    pshs      d
                    lda       V9.AH,u
                    ldb       #8
                    mul
                    addd      ,s++
                    subd      GF.Y+2,s  ; lines from y0 to the bottom edge
                    cmpd      GF.H+2,s
                    bhs       VdpGt3
                    std       GF.H+2,s
VdpGt3              rts

* OpGetBlk: GRP BFN in V9.NX/V9.NY, position V9.GX,GY and size V9.Skip,
* VD.NChar in window coordinates. Frame: 0-15 the entry, 16 x0, 18 y0,
* 20 width, 22 height (pixels), 24 length (bytes), 26 entry number.
OpGetBlk
                    leas      -30,s
                    ldx       V9.GX,u
                    ldy       V9.GY,u
                    lbsr      VdpGPos
                    lbcs      VdpGbIC   ; position outside the window
                    stx       GF.X,s
                    sty       GF.Y,s
                    ldd       V9.Skip,u
                    cmpd      #$3FFF
                    lbhi      VdpGbIC
                    lbsr      VdpGSzX
                    bne       VdpGb1
                    ldd       #1
VdpGb1              std       GF.W,s
                    ldd       VD.NChar,u
                    cmpd      #$3FFF
                    lbhi      VdpGbIC
                    lbsr      VdpGSzY
                    bne       VdpGb2
                    ldd       #1
VdpGb2              std       GF.H,s
                    lbsr      VdpGFit
                    ldd       GF.W,s    ; the lines its strips take
                    ldx       GF.H,s
                    lbsr      VdpGHs
                    std       28,s
                    ldd       GF.W,s    ; length = (width*height+1)/2
                    ldx       GF.H,s
                    leay      0,s
                    lbsr      VdpSMul
                    ldd       2,s
                    addd      #1
                    std       2,s
                    bcc       VdpGb3
                    inc       1,s
VdpGb3              lsr       0,s
                    ror       1,s
                    ror       2,s
                    ror       3,s
                    ldd       2,s
                    std       24,s
                    lda       V9.NX,u
                    lbeq      VdpGbBB
                    ldb       V9.NY,u
                    lbeq      VdpGbBB
                    lbsr      VdpGFind
                    bcs       VdpGb6    ; new buffer
                    sta       26,s
                    leay      0,s
                    lbsr      VdpGRd
                    ldd       24,s
                    cmpd      GE.LEN,s
                    lbhi      VdpGbBS   ; bigger than the buffer
                    ldd       28,s
                    cmpd      GE.RL,s
                    bls       VdpGb8    ; fits in its band
                    lda       26,s      ; another shape: move it to a new band
                    lbsr      VdpGKill
                    ldd       28,s
                    std       GE.RL,s
                    lda       V9.NX,u
                    sta       GE.GRP,s
                    lda       V9.NY,u
                    sta       GE.BFN,s
                    bra       VdpGb7
VdpGb6              leay      0,s       ; a new entry
                    ldb       #GP.ESZ
VdpGb6a             clr       ,y+
                    decb
                    bne       VdpGb6a
                    lda       V9.NX,u
                    sta       GE.GRP,s
                    lda       V9.NY,u
                    sta       GE.BFN,s
                    ldd       28,s
                    std       GE.RL,s
                    ldd       24,s
                    std       GE.LEN,s
VdpGb7              leay      0,s
                    lbsr      VdpGNew
                    bcs       VdpGbE
                    sta       26,s
VdpGb8              ldd       GF.W,s
                    std       GE.W,s
                    ldd       GF.H,s
                    std       GE.H,s
                    ldd       28,s
                    std       GE.HS,s
                    lda       26,s
                    leay      0,s
                    lbsr      VdpGWr
                    leas      -GS.SIZE,s ; copy: screen -> buffer strips
                    ldd       GE.LINE+GS.SIZE,s
                    std       GS.LINE,s
                    ldd       28+GS.SIZE,s
                    std       GS.HS,s
                    ldd       GF.W+GS.SIZE,s
                    std       GS.W,s
                    lbsr      VdpGWp
                    std       GS.WP,s
                    ldd       GF.H+GS.SIZE,s
                    std       GS.N,s
                    ldd       GF.X+GS.SIZE,s
                    std       GS.X,s
                    ldd       GF.Y+GS.SIZE,s
                    std       GS.Y,s
                    lda       #1
                    sta       GS.DIR,s
                    leay      ,s
                    lbsr      VdpGStr
                    leas      GS.SIZE,s
                    leas      30,s
                    rts
VdpGbIC             lda       #E$ICoord
                    bra       VdpGbX
VdpGbBS             lda       #E$BufSiz
                    bra       VdpGbX
VdpGbBB             lda       #E$BadBuf
                    bra       VdpGbX
VdpGbE              tfr       b,a
VdpGbX              sta       V9.Err,u
                    leas      30,s
                    rts

* OpPutBlk: GRP BFN in V9.NX/V9.NY, position V9.GX, VD.NChar (window
* coordinates). Frame as OpGetBlk's (no length or entry number).
OpPutBlk
                    leas      -24,s
                    lda       V9.NX,u
                    ldb       V9.NY,u
                    lbsr      VdpGFind
                    lbcs      VdpPbBB
                    leay      0,s
                    lbsr      VdpGRd
                    ldd       GE.HS,s
                    cmpd      #$FFFF
                    beq       VdpPb9    ; a font: no picture
                    ldd       GE.W,s
                    beq       VdpPb9    ; nothing stored in it yet
                    ldx       V9.GX,u
                    ldy       VD.NChar,u
                    lbsr      VdpGPos
                    bcs       VdpPbIC
                    stx       GF.X,s
                    sty       GF.Y,s
                    ldd       GE.W,s
                    std       GF.W,s
                    ldd       GE.H,s
                    std       GF.H,s
                    lbsr      VdpLnPx   ; a style 9 picture (as wide as a VRAM
                    cmpd      GE.W,s    ; line) takes the whole screen width:
                    bne       VdpPbF    ; from X = 0, down from Y, cut only by
                    ldd       #0        ; the bottom of the screen
                    std       GF.X,s
                    ldd       #192
                    subd      GF.Y,s
                    cmpd      GE.H,s
                    bhs       VdpPbC
                    std       GF.H,s
                    bra       VdpPbC
VdpPbF              lbsr      VdpGFit
VdpPbC              leas      -GS.SIZE,s ; copy: buffer strips -> screen
                    ldd       GE.LINE+GS.SIZE,s
                    std       GS.LINE,s
                    ldd       GE.HS+GS.SIZE,s
                    std       GS.HS,s
                    ldd       GE.W+GS.SIZE,s
                    lbsr      VdpGWp
                    std       GS.WP,s
                    ldd       GF.W+GS.SIZE,s
                    std       GS.W,s
                    ldd       GF.H+GS.SIZE,s
                    std       GS.N,s
                    ldd       GF.X+GS.SIZE,s
                    std       GS.X,s
                    ldd       GF.Y+GS.SIZE,s
                    std       GS.Y,s
                    clr       GS.DIR,s
                    leay      ,s
                    lbsr      VdpGStr
                    leas      GS.SIZE,s
VdpPb9              leas      24,s
                    rts
VdpPbIC             lda       #E$ICoord
                    bra       VdpPbX
VdpPbBB             lda       #E$BadBuf
VdpPbX              sta       V9.Err,u
                    leas      24,s
                    rts

* OpDfnGP: GRP BFN in V9.NX/V9.NY, length (bytes) in VD.NChar. Reserves a
* band of lines holding that many bytes; GetBlk fills it later.
OpDfnGP
                    leas      -GP.ESZ,s
                    lda       V9.NX,u
                    beq       VdpDgBB
                    ldb       V9.NY,u
                    beq       VdpDgBB
                    lbsr      VdpGFind
                    bcc       VdpDgBB   ; already defined
                    leay      0,s
                    ldb       #GP.ESZ
VdpDg1              clr       ,y+
                    decb
                    bne       VdpDg1
                    lda       V9.NX,u
                    sta       GE.GRP,s
                    lda       V9.NY,u
                    sta       GE.BFN,s
                    ldd       VD.NChar,u
                    bne       VdpDg2
                    ldd       #1
VdpDg2              std       GE.LEN,s
                    lda       V9.Cols,u ; lines = bytes / bytes per line, rounded up
                    cmpa      #80
                    beq       VdpDg3
                    ldd       GE.LEN,s
                    addd      #127
                    bcc       VdpDg2a
                    ldd       #$FFFF
VdpDg2a             lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb                ; g4: / 128
                    bra       VdpDg4
VdpDg3              ldd       GE.LEN,s
                    addd      #255
                    bcc       VdpDg3a
                    ldd       #$FFFF
VdpDg3a             tfr       a,b       ; g6: / 256
                    clra
VdpDg4              std       GE.RL,s
                    leay      0,s
                    lbsr      VdpGNew
                    bcs       VdpDgE
                    leas      GP.ESZ,s
                    rts
VdpDgBB             lda       #E$BadBuf
                    bra       VdpDgX
VdpDgE              tfr       b,a
VdpDgX              sta       V9.Err,u
                    leas      GP.ESZ,s
                    rts

* OpKilBuf: GRP BFN in VD.NChar / VD.NChr2. BFN 0: the whole group.
OpKilBuf
                    lda       VD.NChar,u
                    beq       VdpKbBB
                    ldb       VD.NChr2,u
                    beq       VdpKb2    ; the whole group
                    lbsr      VdpGFind
                    bcs       VdpKbBB
                    lbra      VdpGKill
VdpKb2              leas      -17,s     ; 0 entry number, 1-16 a copy
                    lda       #1
                    sta       0,s
VdpKb3              lda       0,s
                    leay      1,s
                    lbsr      VdpGRd
                    lda       1+GE.GRP,s
                    cmpa      VD.NChar,u
                    bne       VdpKb4
                    lda       0,s
                    lbsr      VdpGKill
VdpKb4              inc       0,s
                    lda       0,s
                    cmpa      #GP.NENT
                    blo       VdpKb3
                    leas      17,s
                    rts
VdpKbBB             lda       #E$BadBuf
                    sta       V9.Err,u
                    rts

* ===================================================================
* GPLoad ($1B $2B GRP BFN STY HSX LSX HSY LSY HBL LBL data): a picture in
* a CoCo 3 format (STY 5: 640 wide, 1 bit per pixel; 6: 320 wide, 2 bits;
* 7: 640 wide, 2 bits; 8: 320 wide, 4 bits; rows padded to whole bytes)
* becomes a buffer in our pixels: the width is scaled like the X
* coordinates of a full screen (640 units = 6*columns pixels; a 320-wide
* pixel is 2 units), the height stays. The data arrives a byte or two at a
* time, so it is first stored as it comes in a staging area below the
* lowest buffer (not recorded anywhere: it is only needed until the end of
* the command), with a 16-byte header in front:
*   0 entry number, 1 bits per pixel, 2 HSX, 4 HSY, 6 HBL, 8 the buffer's
*   first line, 10 its width in pixels, 12 bytes per source row
* While the data streams in: V9.Skip = the staging area's first line (0 =
* the data is being thrown away), V9.GX = bytes stored, V9.GY = bytes
* still to come. Groups 200 (fonts) and 202 (pointers) are kept as raw
* bytes for Font and GCSet, groups 203-205 (the standard patterns) for
* Pattern; the other system groups are thrown away without an error.
* ===================================================================
* VdpDoNC: as VdpDo, without hiding and showing the cursor (for steps
* that do not touch the screen)
VdpDoNC             pshs      d,x
                    lbsr      VdpOpen
                    ldd       ,s
                    jsr       ,y
                    lbsr      VdpClose
                    puls      d,x,pc

* VdpAOff: X,V9.Hi = a 17-bit VRAM address; add D to it
VdpAOff             pshs      d
                    tfr       x,d
                    addd      ,s++
                    tfr       d,x
                    bcc       VdpAo9
                    lda       #4
                    sta       V9.Hi,u
VdpAo9              rts

* OpGPHead: GRP BFN in V9.NX/NY, STY in V9.NW, HSX in V9.GX, HSY in V9.GY,
* HBL in VD.NChar. Makes the buffer and the staging area.
*   Frame: 0-15 the entry, 16 HSX, 18 HSY, 20 HBL, 22 bits per pixel,
*   23 units per pixel, 24 width, 26 bytes per row, 28 entry number,
*   30 staging line, 32-47 the staging header.
GL.SIZE             equ       48
OpGPHead
                    leas      -GL.SIZE,s
                    ldd       V9.GX,u
                    std       16,s
                    ldd       V9.GY,u
                    std       18,s
                    ldd       VD.NChar,u
                    std       20,s
                    std       V9.GY,u   ; bytes still to come
                    ldd       #0
                    std       V9.GX,u
                    std       V9.Skip,u ; thrown away unless all goes well
                    clr       46,s      ; 1 = a pattern: groups 203-205, or 32x8;
                    clr       47,s      ; 2 = a font: group 200
                    lda       V9.NX,u
                    lbeq      VdpGhBB
                    cmpa      #200
                    blo       VdpGhG
                    beq       VdpGhR
                    cmpa      #202
                    bne       VdpGhP
VdpGhR              lda       #2        ; fonts (200) and pointers (202): the
                    sta       46,s      ; bytes kept as they come
                    bra       VdpGhG1
VdpGhP              cmpa      #203      ; stdpats_2/_4/_16 are kept (Pattern),
                    lblo      VdpGh99   ; other system groups are thrown away
                    cmpa      #205
                    lbhi      VdpGh99
                    inc       46,s
VdpGhG              ldd       16,s      ; 32x8 is the pattern size: treated
                    cmpd      #32       ; as a pattern in any group
                    bne       VdpGhG1
                    ldd       18,s
                    cmpd      #8
                    bne       VdpGhG1
                    lda       #1
                    sta       46,s
VdpGhG1
                    ldb       V9.NY,u
                    lbeq      VdpGhBB
                    lda       V9.NW,u   ; sty -> bits per pixel, units per pixel
                    ldb       #1
                    cmpa      #5
                    beq       VdpGh1
                    ldb       #2
                    cmpa      #7
                    beq       VdpGh1
                    cmpa      #6
                    beq       VdpGh2
                    ldb       #4
                    cmpa      #9
                    beq       VdpGhN
                    cmpa      #8
                    lbne      VdpGhWT   ; not a graphics type
VdpGh2              lda       #2        ; 320-wide types: 2 units per pixel
                    bra       VdpGh3
VdpGh1              lda       #1        ; 640-wide types
                    bra       VdpGh3
VdpGhN              lda       #3        ; 9 (SSFM=3's own): this screen's own
                    sta       46,s      ; pixels, as many as a VRAM line holds
                    lbsr      VdpLnPx   ; (256 G4, 512 G6), 4 bits, rows of
                    cmpd      16,s      ; HSX/2 bytes; stored as they come
                    lbne      VdpGhIA
                    ldd       18,s
                    tsta
                    lbne      VdpGhIA
                    ldd       18,s      ; HBL = HSY * bytes per line
                    pshs      d
                    lda       V9.Cols,u
                    cmpa      #80
                    puls      d         ; (PULS keeps the flags, LDD would not)
                    beq       VdpGhN6
                    lslb
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    lslb
                    rola
                    bra       VdpGhN7
VdpGhN6             tfr       b,a
                    clrb
VdpGhN7             cmpd      20,s
                    lbne      VdpGhIA
                    ldd       #$0401    ; 4 bits, 1:1
                    exg       a,b
VdpGh3              stb       22,s
                    sta       23,s
                    ldd       16,s      ; sizes up to $3FFF
                    lbeq      VdpGhIA
                    cmpd      #$3FFF
                    lbhi      VdpGhIA
                    ldd       18,s
                    lbeq      VdpGhIA
                    cmpd      #$3FFF
                    lbhi      VdpGhIA
                    lbsr      VdpBpp    ; the bits per pixel the length implies
                    ldd       16,s
                    tst       46,s
                    lbne      VdpGh5    ; pattern groups: 1:1, as the tile is used
                    ldd       16,s      ; width = HSX*units * 6*columns / 640
                    tst       23,s
                    lsr       23,s
                    beq       VdpGh4
                    aslb
                    rola
VdpGh4              pshs      d
                    lda       V9.Cols,u
                    ldb       #6
                    mul
                    tfr       d,x       ; 6*columns (<= 640)
                    ldy       #640
                    puls      d
                    lbsr      VdpMulDiv
                    bne       VdpGh5
                    ldd       #1
VdpGh5              std       24,s
                    lbsr      VdpLnPx   ; wider than a VRAM line: refused
                    cmpd      24,s
                    lblo      VdpGhIA
                    ldd       16,s      ; bytes per row = (HSX*bpp + 7) / 8
                    ldb       22,s
                    lsrb
                    pshs      b
                    ldd       17,s      ; (HSX again: B pushed above)
                    tst       ,s
                    beq       VdpGh6
VdpGh5a             aslb
                    rola
                    lsr       ,s
                    bne       VdpGh5a
VdpGh6              leas      1,s
                    addd      #7
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    std       26,s
                    lda       V9.NX,u   ; an existing buffer is replaced
                    ldb       V9.NY,u
                    lbsr      VdpGFind
                    bcs       VdpGh7
                    lbsr      VdpGKill
VdpGh7              leay      0,s
                    ldb       #GP.ESZ
VdpGh7a             clr       ,y+
                    decb
                    bne       VdpGh7a
                    lda       V9.NX,u
                    sta       GE.GRP,s
                    lda       V9.NY,u
                    sta       GE.BFN,s
                    ldd       18,s
                    std       GE.H,s
                    ldd       24,s      ; folded: the lines its strips take
                    ldx       18,s
                    lbsr      VdpGHs
                    std       GE.RL,s
                    std       GE.HS,s
                    lda       46,s
                    cmpa      #2
                    bne       VdpGh7b
                    ldd       20,s      ; a font: its bytes, one after the other
                    lbsr      VdpBLn
                    std       GE.RL,s
                    ldd       #$FFFF    ; (HS $FFFF marks a font)
                    std       GE.HS,s
VdpGh7b             ldd       24,s
                    std       GE.W,s
                    ldd       20,s
                    std       GE.LEN,s
                    leay      0,s
                    lbsr      VdpGNew
                    lbcs      VdpGhE
                    sta       28,s
                    lda       46,s
                    cmpa      #3
                    bne       VdpGhStg
                    ldd       GE.LINE,s ; style 9: the data goes straight into
                    std       V9.Skip,u ; its band (OpGPData adds 16 for the
                    ldd       #-16      ; staging header: start 16 lower)
                    std       V9.GX,u
                    lbra      VdpGh99
VdpGhStg            ldd       20,s      ; staging lines = (16 + HBL) / bytes per line, up
                    addd      #16
                    lbcs      VdpGhNR2  ; (more than 64K: no room, without wrapping)
                    pshs      d
                    lda       V9.Cols,u
                    cmpa      #80
                    puls      d
                    beq       VdpGh8
                    addd      #127
                    lbcs      VdpGhNR2
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb                ; g4: / 128
                    bra       VdpGh9
VdpGh8              addd      #255
                    lbcs      VdpGhNR2
                    tfr       a,b
                    clra                ; g6: / 256
VdpGh9              pshs      d
                    lbsr      VdpGBot
                    subd      V9.OvEnd,u ; free lines between overlays and buffers
                    cmpd      ,s
                    blo       VdpGhNR
                    lbsr      VdpGBot
                    subd      ,s++
                    std       30,s
                    lda       28,s      ; the staging header
                    sta       32,s
                    lda       22,s
                    sta       33,s
                    ldd       16,s
                    std       34,s
                    ldd       18,s
                    std       36,s
                    ldd       20,s
                    std       38,s
                    ldd       GE.LINE,s
                    std       40,s
                    ldd       24,s
                    std       42,s
                    ldd       26,s
                    std       44,s
                    lbsr      VdpWait
                    ldd       30,s
                    lbsr      VdpLineAddr
                    leay      32,s
                    ldb       #16
                    lbsr      VdpHdrPut
                    ldd       30,s
                    std       V9.Skip,u ; ready for the data
VdpGh99             leas      GL.SIZE,s
                    rts
VdpGhNR             leas      2,s
VdpGhNR2            lda       28,s      ; no room: give the buffer back
                    lbsr      VdpGKill
                    lda       #E$NoRAM
                    bra       VdpGhX
VdpGhWT             lda       #E$IWDef  ; CoWin returns 195 for a bad type
                    bra       VdpGhX
VdpGhIA             lda       #E$IllArg
                    bra       VdpGhX
VdpGhBB             lda       #E$BadBuf
                    bra       VdpGhX
VdpGhE              tfr       b,a
VdpGhX              sta       V9.Err,u
                    leas      GL.SIZE,s
                    rts

* VdpBpp: OpGPHead's STY gives the bits per pixel (22,s of the caller) and
* the units per pixel (23,s). The standard files (stdpats_16 ...) say STY 5
* for every kind, so when the length HBL does not match that, the bits per
* pixel are taken from it: 4 (with 320-wide units), 2 or 1. Only checked
* when a row is under 256 bytes and HSY under 256.
*   Caller's frame here at +2: HSX 18,s, HSY 20,s, HBL 22,s, bpp 24,s.
VdpBpp
                    ldd       20,s      ; HSY
                    tsta
                    bne       VdpBp9
                    lda       24,s      ; the type's own first
                    bsr       VdpBpT
                    beq       VdpBp9
                    lda       #4
                    bsr       VdpBpT
                    bne       VdpBp2
                    ldd       #$0402    ; 4 bits, 320-wide units
                    bra       VdpBp8
VdpBp2              lda       #2
                    bsr       VdpBpT
                    bne       VdpBp3
                    lda       #2
                    ldb       25,s
                    bra       VdpBp8
VdpBp3              lda       #1
                    bsr       VdpBpT
                    bne       VdpBp9
                    ldd       #$0101
VdpBp8              std       24,s
VdpBp9              rts
* VdpBpT: A = bits per pixel -> Z set if (HSX*A+7)/8 * HSY = HBL
*   (here HSX 20,s, HSY 22,s, HBL 24,s)
VdpBpT
                    pshs      a         ; HSX 21,s HSY 23,s HBL 25,s
                    ldd       21,s
VdpBpT1             lsr       ,s
                    beq       VdpBpT2
                    aslb
                    rola
                    bra       VdpBpT1
VdpBpT2             leas      1,s
                    addd      #7
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    tsta
                    bne       VdpBpT9   ; 256 bytes or more: no (Z clear)
                    lda       23,s
                    mul
                    cmpd      24,s
VdpBpT9             rts

* OpGPData: store the byte (or two, if two more are expected) in
* VD.NChar/VD.NChr2 in the staging area.
OpGPData
                    lbsr      VdpWait
                    ldd       V9.Skip,u
                    lbsr      VdpLineAddr
                    ldd       V9.GX,u
                    addd      #16
                    lbsr      VdpAOff
                    lbsr      VdpSetWr
                    clr       V9.Hi,u
                    lda       VD.NChar,u
                    sta       VDPDAT
                    ldd       V9.GY,u
                    cmpd      #1
                    beq       VdpGd1
                    lda       VD.NChr2,u
                    sta       VDPDAT
                    ldd       V9.GX,u
                    addd      #2
                    std       V9.GX,u
                    ldd       V9.GY,u
                    subd      #2
                    std       V9.GY,u
                    rts
VdpGd1              ldd       V9.GX,u
                    addd      #1
                    std       V9.GX,u
                    ldd       #0
                    std       V9.GY,u
                    rts

* OpGPConv: turn the staged data into the buffer's pixels.
*   Frame: 0-15 the staging header, 16 row, 18 target column, 20 source
*   column, 22 accumulator, 24 source row offset, 26 packed byte,
*   27 source Hi, 28 source row address, 30 target Hi, 31 target row
*   address, 33 pixel mask, 34 rows per strip, 36 strip pitch, 38 row in
*   the strip, 40 the strip's X.
GC.SIZE             equ       42
OpGPConv
                    lda       V9.NW,u   ; style 9: already in place
                    cmpa      #9
                    lbeq      VdpGc99
                    ldd       V9.Skip,u
                    lbeq      VdpGc99   ; nothing staged
                    leas      -GC.SIZE,s
                    lbsr      VdpWait
                    ldd       V9.Skip,u
                    lbsr      VdpLineAddr
                    leay      0,s
                    ldb       #16
                    lbsr      VdpHdrGet
                    lda       14,s
                    cmpa      #2
                    lbeq      VdpGcF    ; a font: copied as it is
                    lda       #1        ; pixel mask = 2^bpp - 1
                    ldb       1,s
VdpGc0              lsla
                    decb
                    bne       VdpGc0
                    deca
                    sta       33,s
                    ldd       10,s      ; the buffer's strips
                    ldx       4,s
                    lbsr      VdpGHs
                    std       34,s
                    ldd       10,s
                    lbsr      VdpGWp
                    std       36,s
                    ldd       #0
                    std       38,s
                    std       40,s
                    std       16,s      ; row 0
                    ldd       #16
                    std       24,s      ; first source row after the header
VdpGc1              ldd       V9.Skip,u ; this row's source address
                    lbsr      VdpLineAddr
                    ldd       24,s
                    lbsr      VdpAOff
                    lda       V9.Hi,u
                    sta       27,s
                    stx       28,s
                    ldd       8,s       ; this row's target address
                    addd      38,s      ; (the row in its strip)
                    lbsr      VdpLineAddr
                    lda       V9.Hi,u
                    sta       30,s
                    stx       31,s
                    clr       V9.Hi,u
                    ldd       #0
                    std       18,s      ; target column
                    std       20,s      ; source column
                    std       22,s      ; accumulator
* the source pixel: bit offset = column * bpp, byte = bit offset / 8,
* right shift = 8 - (bit offset mod 8 + bpp)
VdpGc2              lda       1,s       ; bpp
                    pshs      a         ; (1 pushed)
                    ldd       21,s      ; source column
VdpGc2a             lsr       ,s        ; * bpp (1, 2 or 4)
                    beq       VdpGc2b
                    aslb
                    rola
                    bra       VdpGc2a
VdpGc2b             leas      1,s
                    pshs      d         ; bit offset (2 pushed)
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb                ; byte offset
                    tfr       d,y
                    lda       29,s      ; source Hi (27 + 2)
                    sta       V9.Hi,u
                    ldx       30,s      ; source row address (28 + 2)
                    tfr       y,d
                    lbsr      VdpAOff
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    lda       VDPDAT
                    ldb       1,s       ; bit offset, low byte
                    andb      #7
                    addb      3,s       ; + bpp (1 + 2)
                    negb
                    addb      #8
                    beq       VdpGc3a
VdpGc2c             lsra
                    decb
                    bne       VdpGc2c
VdpGc3a             leas      2,s
VdpGc3              anda      33,s      ; the pixel's colour
                    tst       14,s      ; a pattern group: 1 and 2 bit pixels
                    beq       VdpGc3c   ; become masks (CoWin ANDs the pattern
                    ldb       1,s       ; with the colour)
                    cmpb      #4
                    beq       VdpGc3c
                    cmpb      #1
                    bne       VdpGc3b
                    tsta
                    beq       VdpGc3c
                    lda       #$0F      ; 1 bit: set = all four bits
                    bra       VdpGc3c
VdpGc3b             pshs      a         ; 2 bits: v becomes v*5 (3 -> 15)
                    lsla
                    lsla
                    ora       ,s+
VdpGc3c
                    ldb       19,s      ; target column even or odd?
                    bitb      #1
                    bne       VdpGc4
                    lsla
                    lsla
                    lsla
                    lsla
                    sta       26,s      ; left pixel: keep it
                    bra       VdpGc5
VdpGc4              ora       26,s      ; right pixel: write the pair
                    lbsr      VdpGcPut
VdpGc5              ldd       22,s      ; next source column: acc += HSX,
                    addd      2,s       ; while acc >= width: acc -= width, i++
                    std       22,s
VdpGc5a             ldd       22,s
                    cmpd      10,s
                    blo       VdpGc6
                    subd      10,s
                    std       22,s
                    ldd       20,s
                    addd      #1
                    std       20,s
                    bra       VdpGc5a
VdpGc6              ldd       18,s      ; next target column
                    addd      #1
                    std       18,s
                    cmpd      10,s
                    lblo      VdpGc2
                    ldb       11,s      ; odd width: the last left pixel alone
                    bitb      #1
                    beq       VdpGc7
                    lda       26,s
                    ldd       18,s
                    subd      #1
                    std       18,s
                    lda       26,s
                    lbsr      VdpGcPut
VdpGc7
                    lbsr      VdpBreath ; let interrupts in between rows
                    ldd       38,s      ; next row: in this strip or the next
                    addd      #1
                    cmpd      34,s
                    blo       VdpGc8
                    ldd       40,s
                    addd      36,s
                    std       40,s
                    ldd       #0
VdpGc8              std       38,s
                    ldd       24,s
                    addd      12,s
                    std       24,s
                    ldd       16,s
                    addd      #1
                    std       16,s
                    cmpd      4,s
                    lblo      VdpGc1
VdpGcEnd            leas      GC.SIZE,s
VdpGc99             rts

* VdpGcF: a font's HBL bytes (6,s) from the staging area to its band
* (line 8,s), one by one. 16 counts, 26 holds the byte.
VdpGcF              ldd       #0
                    std       16,s
VdpGcF1             ldd       16,s
                    cmpd      6,s
                    lbhs      VdpGcEnd
                    ldd       V9.Skip,u
                    lbsr      VdpLineAddr
                    ldd       16,s
                    addd      #16       ; after the staging header
                    lbsr      VdpAOff
                    lbsr      VdpSetRd
                    clr       V9.Hi,u
                    lda       VDPDAT
                    sta       26,s
                    ldd       8,s
                    lbsr      VdpLineAddr
                    ldd       16,s
                    lbsr      VdpAOff
                    lbsr      VdpSetWr
                    clr       V9.Hi,u
                    lda       26,s
                    sta       VDPDAT
                    ldd       16,s
                    addd      #1
                    std       16,s
                    andb      #63       ; let interrupts in every 64 bytes
                    bne       VdpGcF1
                    lbsr      VdpBreath
                    bra       VdpGcF1

* VdpLnPx: D = the pixels in a VRAM line (G4 256, G6 512)
VdpLnPx
                    lda       V9.Cols,u
                    cmpa      #80
                    beq       VdpLp1
                    ldd       #256
                    rts
VdpLp1              ldd       #512
                    rts

* VdpBLn: D = bytes -> D = the VRAM lines that hold them
VdpBLn
                    pshs      d
                    lda       V9.Cols,u
                    cmpa      #80
                    puls      d
                    beq       VdpBl1
                    addd      #127
                    bcc       VdpBl0
                    ldd       #$FFFF
VdpBl0              lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    lsra
                    rorb
                    rts
VdpBl1              addd      #255
                    bcc       VdpBl2
                    ldd       #$FFFF
VdpBl2              tfr       a,b
                    clra
                    rts

* OpFntSel: V9.NX, NY = group, buffer of a font -> it is selected for
* the text, or E$BadBuf in V9.Err
OpFntSel
                    lda       V9.NX,u
                    ldb       V9.NY,u
                    lbsr      VdpGFind
                    bcs       VdpFn9
                    leas      -GP.ESZ,s
                    leay      ,s
                    lbsr      VdpGRd
                    ldd       GE.HS,s
                    cmpd      #$FFFF
                    bne       VdpFn8    ; not a font
                    ldd       GE.LINE,s
                    sta       V9.FnH,u
                    stb       V9.FnL,u
                    leas      GP.ESZ,s
                    rts
VdpFn8              leas      GP.ESZ,s
VdpFn9              lda       #E$BadBuf
                    sta       V9.Err,u
                    rts

* VdpGcPut: A = a byte of two pixels for target column 18,s of the
* caller (2 higher here): written at the row address + column / 2.
VdpGcPut
                    pshs      a
                    ldx       34,s      ; target row address (31 + 3)
                    lda       33,s      ; target Hi (30 + 3)
                    sta       V9.Hi,u
                    ldd       21,s      ; target column (18 + 3)
                    addd      43,s      ; + the strip's X (40 + 3)
                    lsra
                    rorb
                    lbsr      VdpAOff
                    lbsr      VdpSetWr
                    clr       V9.Hi,u
                    puls      a
                    sta       VDPDAT
                    rts

********************************************************************
* Entry points for the co-module (as in vdp9958.asm)
********************************************************************
VdpDo               pshs      d,x
                    lbsr      VdpOpen
                    lbsr      VdpCurHide
                    ldd       ,s
                    jsr       ,y
                    lbsr      VdpCurShow
                    lbsr      VdpClose
                    puls      d,x,pc

VdpPutChar
                    pshs      d,x,y
                    lbsr      VdpOpen
                    lbsr      VdpCurHide
                    lda       ,s
                    lbsr      VdpGlyph
                    inc       V9.CurX,u
                    lda       V9.CurX,u
                    cmpa      V9.AW,u
                    blo       VdpPc1
                    clr       V9.CurX,u
                    lbsr      VdpLF
VdpPc1              lbsr      VdpCurShow
                    lbsr      VdpClose
                    puls      d,x,y,pc

                    use       vdpfont.asm
