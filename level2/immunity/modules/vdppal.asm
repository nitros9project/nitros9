********************************************************************
* vdppal.asm - V9958 palette for the SuperSprite-FM+
*
* Shared by vdp9958.asm (text modes, SSFM=1/2) and vdpgfx.asm (bitmap,
* SSFM=3), so the default colours and the CoCo 3 conversion live in one
* place. Call VdpPalette / VdpSetPal between VdpOpen and VdpClose.
********************************************************************

* VdpPalette: R#16 = 0, then the 16 colours (RB,0G byte pairs)
VdpPalette
                    clra
                    sta       VDPCMD
                    lda       #$90
                    sta       VDPCMD
                    leax      VdpDefPal,pcr
                    ldb       #32
VdpP1               lda       ,x+
                    sta       VDPPAL
                    decb
                    bne       VdpP1
                    rts

* VdpSetPal: A = palette register (0-15), B = CoCo 3 colour (0-63, bits:
* 0 blue low, 1 green low, 2 red low, 3 blue high, 4 green high, 5 red
* high), converted to the V9958's 3 bits per channel with VdpCol.
VdpSetPal
                    pshs      d
                    anda      #$0F
                    sta       VDPCMD
                    lda       #$90
                    sta       VDPCMD    ; r#16 = palette register
                    ldb       1,s
                    andb      #$3F
                    aslb
                    leax      VdpCol,pcr
                    abx                 ; x = VdpCol + 2*colour
                    lda       ,x+
                    sta       VDPPAL    ; rb
                    lda       ,x
                    sta       VDPPAL    ; 0G
                    puls      d,pc

* Default palette (power-up and DefColr, $1B $30), RB,0G byte pairs. The
* order is the NitrOS-9 manual's: 0 white, 1 blue, 2 black, 3 green, 4 red,
* 5 yellow, 6 magenta, 7 cyan. The colour values come from your AGD palette
* (the MSX2 one); entries 9-15 are only my first guess at brighter versions
* of 1-7, change them freely.
VdpDefPal
                    fcb       $77,$07   0 white   (7,7,7)
                    fcb       $07,$00   1 blue    (0,0,7)  AGD 4
                    fcb       $00,$00   2 black
                    fcb       $22,$07   3 green   (2,7,2)  AGD 3
                    fcb       $70,$00   4 red     (7,0,0)  AGD 8
                    fcb       $62,$06   5 yellow  (6,6,2)  AGD 11
                    fcb       $77,$02   6 magenta (7,2,7)  AGD 13
                    fcb       $27,$07   7 cyan    (2,7,7)  AGD 7
                    fcb       $77,$07   8 white
                    fcb       $27,$03   9 light blue (2,3,7)  AGD 5
                    fcb       $55,$05   10 grey (5,5,5)       AGD 14
                    fcb       $33,$07   11 light green (3,7,3)
                    fcb       $73,$03   12 light red (7,3,3)
                    fcb       $73,$07   13 light yellow (7,7,3)
                    fcb       $77,$03   14 light magenta (7,3,7)
                    fcb       $37,$07   15 light cyan (3,7,7)

* CoCo 3 colour (6 bits: 0 blue low, 1 green low, 2 red low, 3 blue high,
* 4 green high, 5 red high) to the V9958 palette bytes (RB, 0G), 3 bits per
* channel: each 2-bit level 0-3 becomes 0, 2, 5, 7.
VdpCol
                    fcb       $00,$00,$02,$00,$00,$02,$02,$02 ; 0-3
                    fcb       $20,$00,$22,$00,$20,$02,$22,$02 ; 4-7
                    fcb       $05,$00,$07,$00,$05,$02,$07,$02 ; 8-11
                    fcb       $25,$00,$27,$00,$25,$02,$27,$02 ; 12-15
                    fcb       $00,$05,$02,$05,$00,$07,$02,$07 ; 16-19
                    fcb       $20,$05,$22,$05,$20,$07,$22,$07 ; 20-23
                    fcb       $05,$05,$07,$05,$05,$07,$07,$07 ; 24-27
                    fcb       $25,$05,$27,$05,$25,$07,$27,$07 ; 28-31
                    fcb       $50,$00,$52,$00,$50,$02,$52,$02 ; 32-35
                    fcb       $70,$00,$72,$00,$70,$02,$72,$02 ; 36-39
                    fcb       $55,$00,$57,$00,$55,$02,$57,$02 ; 40-43
                    fcb       $75,$00,$77,$00,$75,$02,$77,$02 ; 44-47
                    fcb       $50,$05,$52,$05,$50,$07,$52,$07 ; 48-51
                    fcb       $70,$05,$72,$05,$70,$07,$72,$07 ; 52-55
                    fcb       $55,$05,$57,$05,$55,$07,$57,$07 ; 56-59
                    fcb       $75,$05,$77,$05,$75,$07,$77,$07 ; 60-63
