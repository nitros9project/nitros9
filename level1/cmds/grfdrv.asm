********************************************************************
* GrfDrv - Graphics module
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*   2      2018/03/06  Various minor optimizations, and some 6309 optimizations

                    nam       GrfDrv
                    ttl       Graphics module

* Disassembled 02/04/05 23:44:21 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    use       cocovtio.d
                    endc

tylg                set       Systm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       2

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
size                equ       .               ; the module has no static storage of its own

* the variables DrawLine keeps on the stack, as offsets from S
LnPxMsk1            rmb       1               ; the mask of the pixel being drawn
LnPxMsk2            rmb       1               ; the mask of the last pixel of the line
LnAddr1             rmb       2               ; the screen address of the last pixel of the line
LnErrTerm           rmb       2               ; the error term whose sign picks the next step
LnXDir              rmb       1               ; the step across of -1 for left or +1 for right
LnYDir              rmb       1               ; the step in bytes of -32 for up or +32 for down
LnXDist             rmb       2               ; the number of pixels across
LnYDist             rmb       2               ; the number of rows up or down
LnX1                rmb       1               ; the X coordinate of the end of the line
LnY1                rmb       1               ; the Y coordinate of the end of the line
LnSpare             rmb       1               ; a spare byte that nothing uses
LnStkSz             equ       .               ; the size of the line variables on the stack

                    fcb       $07             ; mode byte allowing read write and execute

name                fcs       /GrfDrv/        ; the module name
                    fcb       edition         ; the module edition

* the entry table. The caller enters three bytes apart for initialise,
* write, get status, set status and terminate. Terminate is last so it
* needs no branch or padding
start               bra       Term            ; initialise has nothing to do
                    nop                       ; pad the entry to three bytes
                    bra       Write           ; draw for a display code
                    nop                       ; pad the entry to three bytes
                    bra       GetStat         ; get status is not supported
                    nop                       ; pad the entry to three bytes
                    bra       SetStat         ; set status is not supported
                    nop                       ; pad the entry to three bytes
Term                clrb                      ; terminate has nothing to do so clear the error
                    rts                       ; return to the caller

* get status and set status are not supported and return E$UnkSvc with
* carry set
GetStat                                       ; share the error with set status
SetStat             comb                      ; set carry to flag the error
                    ldb       #E$UnkSvc       ; prepare the unknown service error
                    rts                       ; return it

* draw for a display code. A is the code from $15 to $1D and U the
* static storage. Each routine that needs parameters leaves the
* address to continue at and returns, and the caller jumps back there
* when they are in
Write               suba      #$15            ; count the display codes from zero
                    leax      <Table,pcr      ; point at the table of routines
                    lsla                      ; two bytes for each entry
                    ldd       a,x             ; get the offset of the routine
                    jmp       d,x             ; jump to it

* the offsets of the routines for display codes $15 to $1F
Table               fdb       Do15-Table      ; $15 set the graphics cursor
                    fdb       Do16-Table      ; $16 draw a line
                    fdb       Do17-Table      ; $17 erase a line
                    fdb       Do18-Table      ; $18 set a point
                    fdb       Do19-Table      ; $19 erase a point
                    fdb       Do1A-Table      ; $1A draw a circle
                    fdb       Term-Table      ; $1B is an escape code handled by the caller
                    fdb       Do1C-Table      ; $1C erase a circle
                    fdb       Do1D-Table      ; $1D flood fill
                    fdb       Term-Table      ; $1E is handled by the caller
                    fdb       Term-Table      ; $1F is handled by the caller

* correct the two parameters for the screen. V.NChar holds X and Y,
* one byte each. Y is held to 191 and X is halved on a screen 128
* pixels wide. Returns the result in V.NChar and in D with X in A and
* Y in B
FixXY               ldd       <V.NChar,u      ; get the X and Y parameters
                    cmpb      #192            ; is Y past the top of the screen
                    blo       YInRange        ; branch if not
                    ldb       #191            ; otherwise hold it at the top row
YInRange            tst       <V.Mode,u       ; is the screen 256 pixels wide
                    bmi       SaveCoords      ; branch if so
                    lsra                      ; otherwise halve X for 128 pixels
SaveCoords          std       <V.NChar,u      ; save the corrected coordinates
                    rts                       ; return with them in D

* $15 set the graphics cursor
Do15                leax      <SetGC,pcr      ; continue at SetGC once the parameters are in

* ask for two parameters. X is the routine to continue at
GChar2              ldb       #2              ; two parameters are wanted
                    lbra      GChar           ; ask the caller to collect them

* the parameters are in, so move the graphics cursor to them
SetGC               bsr       FixXY           ; correct the coordinates for the screen
                    std       <V.GCrsX,u      ; make them the graphics cursor
                    clrb                      ; clear the error
                    rts                       ; return to the caller

* $17 erase a line. This is a line in color zero, and the mask is put
* back at the end
Do17                clr       <V.Msk1,u       ; draw in color zero to erase

* $16 draw a line from the graphics cursor to the X and Y given
Do16                leax      <DrawLine,pcr   ; continue at DrawLine once the parameters are in
                    bra       GChar2          ; collect the X and Y of the end of the line

* draw the line and leave the graphics cursor at its end. Every step
* goes one pixel across or one row up or down, never both. The sign of
* the error term picks which: a step across takes off the number of
* rows and a vertical step adds the number of pixels across
DrawLine            bsr       FixXY           ; correct the coordinates for the screen
                    leas      -LnStkSz,s      ; make room for the line variables
                    std       LnX1,s          ; save the end of the line
                    jsr       [<V.CnvVct,u]   ; find its screen address and pixel mask
                    stx       LnAddr1,s       ; save the address to know when to stop
                    sta       LnPxMsk2,s      ; save the mask to go with it
                    ldd       <V.GCrsX,u      ; the line starts at the graphics cursor
                    jsr       [<V.CnvVct,u]   ; find its screen address and pixel mask
                    sta       LnPxMsk1,s      ; save the mask of the first pixel
                    clra                      ; clear the high byte
                    clrb                      ; clear the low byte
                    std       LnErrTerm,s     ; start the error term at zero
                    lda       #191            ; Y counts up from the bottom row
                    suba      <V.GCrsY,u      ; so turn it into a row counted from the top
                    sta       <V.GCrsY,u      ; save the starting row
                    lda       #191            ; take the bottom row again
                    suba      <V.NChr2,u      ; turn the end of the line into a row too
                    sta       <V.NChr2,u      ; save the ending row
                    lda       #-1             ; assume the line runs left
                    sta       LnXDir,s        ; save the step across
                    clra                      ; clear the high byte for a 16 bit subtraction
                    ldb       <V.GCrsX,u      ; get the X coordinate of the start
                    subb      <V.NChar,u      ; take off the X coordinate of the end
                    sbca      #$00            ; carry the borrow into the high byte
                    bpl       SaveXDist       ; branch if the end is to the left or in line
                    ifne      H6309           ; a 6309 can negate D in one instruction
                    negd                      ; make the distance positive
                    else
                    nega                      ; make the distance positive
                    negb                      ; negate the low byte
                    sbca      #$00            ; carry the borrow into the high byte
                    endc
                    neg       LnXDir,s        ; the line runs right instead
SaveXDist           std       LnXDist,s       ; save the number of pixels across
                    bne       SetYStep        ; branch if the line is not vertical
                    ldd       #-1             ; a negative error term that never changes
                    std       LnErrTerm,s     ; makes every step a vertical one
SetYStep            lda       #-32            ; assume the line runs up by one row of 32 bytes
                    sta       LnYDir,s        ; save the step up or down
                    clra                      ; clear the high byte for a 16 bit subtraction
                    ldb       <V.GCrsY,u      ; get the row of the start
                    subb      <V.NChr2,u      ; take off the row of the end
                    sbca      #$00            ; carry the borrow into the high byte
                    bpl       SaveYDist       ; branch if the end is above or in line
                    ifne      H6309           ; a 6309 can negate D in one instruction
                    negd                      ; make the distance positive
                    else
                    nega                      ; make the distance positive
                    negb                      ; negate the low byte
                    sbca      #$00            ; carry the borrow into the high byte
                    endc
                    neg       LnYDir,s        ; the line runs down instead
SaveYDist           std       LnYDist,s       ; save the number of rows
                    bra       LineLoop        ; start with the first pixel

* the main drawing loop. It is entered here after a step across, with
* the new mask in A, and at the next label for the first pixel and
* after a vertical step. X is the screen address
AfterXStep          sta       LnPxMsk1,s      ; save the mask of the next pixel
                    ldd       LnErrTerm,s     ; get the error term
                    subd      LnYDist,s       ; take off the rows for a step across
                    std       LnErrTerm,s     ; save the new error term
LineLoop            lda       LnPxMsk1,s      ; get the mask of the current pixel
                    bsr       PlotPixel       ; draw it
                    cmpx      LnAddr1,s       ; is this the address of the end of the line
                    bne       PickLineStep    ; branch if not
                    lda       LnPxMsk1,s      ; get the mask of the pixel just drawn
                    cmpa      LnPxMsk2,s      ; is it the last pixel
                    beq       LineDone        ; branch if so as the line is finished
PickLineStep        ldd       LnErrTerm,s     ; get the error term
                    bpl       StepAcross      ; branch if it is time to step across
                    addd      LnXDist,s       ; add the pixels across for a vertical step
                    std       LnErrTerm,s     ; save the new error term
                    lda       LnYDir,s        ; get the signed step of one row
                    leax      a,x             ; move up or down one row
                    bra       LineLoop        ; draw the next pixel

* step one pixel across. The mask moves within the byte, and goes to
* the next byte when a bit falls off the end
StepAcross          lda       LnPxMsk1,s      ; get the mask of the current pixel
                    ldb       LnXDir,s        ; get the direction across
                    bpl       StepRight       ; branch if going right
                    lsla                      ; move the mask one bit left
                    ldb       <V.Mode,u       ; is the screen 256 pixels wide
                    bmi       CheckLeftEdge   ; branch if so as a pixel is one bit
                    lsla                      ; otherwise a pixel is two bits
CheckLeftEdge       bcc       AfterXStep      ; branch if still inside the byte
                    lda       <V.4A,u         ; get the mask of the rightmost pixel in a byte
                    leax      -1,x            ; move to the byte on the left
                    bra       AfterXStep      ; go on with the line

StepRight           lsra                      ; move the mask one bit right
                    ldb       <V.Mode,u       ; is the screen 256 pixels wide
                    bmi       CheckRightEdge  ; branch if so as a pixel is one bit
                    lsra                      ; otherwise a pixel is two bits
CheckRightEdge      bcc       AfterXStep      ; branch if still inside the byte
                    lda       <V.MCol,u       ; get the mask of the leftmost pixel in a byte
                    leax      1,x             ; move to the byte on the right
                    bra       AfterXStep      ; go on with the line

* the line is finished
LineDone            ldd       LnX1,s          ; get the end of the line
                    std       <V.GCrsX,u      ; make it the graphics cursor
                    leas      LnStkSz,s       ; drop the line variables

* put back the foreground color mask, which an erase cleared, and
* return without error
RestoreMask         lda       <V.Msk2,u       ; get the mask of the foreground color
                    sta       <V.Msk1,u       ; draw in it again after any erase
                    clrb                      ; clear the error
                    rts                       ; return to the caller

* $1C erase a circle. This is a circle in color zero
Do1C                clr       <V.Msk1,u       ; draw in color zero to erase

* $1A draw a circle around the graphics cursor with the radius given
Do1A                leax      <Circle,pcr     ; continue at Circle once the parameter is in
                    ldb       #$01            ; only the radius is wanted

* ask the caller to collect parameters. B is how many and X the
* routine to continue at
GChar               stb       <V.NGChr,u      ; save the number of parameters to collect
                    stx       <V.RTAdd,u      ; save where to continue after the last one
                    clrb                      ; clear the error
                    rts                       ; return to collect them

* $19 erase a point. This is a point in color zero
Do19                clr       <V.Msk1,u       ; draw in color zero to erase

* $18 set a point at the X and Y given
Do18                leax      <DrawPnt,pcr    ; continue at DrawPnt once the parameters are in
                    lbra      GChar2          ; collect the X and Y of the point

* draw the point and leave the graphics cursor there
DrawPnt             lbsr      FixXY           ; correct the coordinates for the screen
                    std       <V.GCrsX,u      ; make them the graphics cursor
                    bsr       DrwPt2          ; draw the point there
                    bra       RestoreMask     ; restore the color mask and return

* draw one point. A is the X and B the Y coordinate, already corrected
* for the screen. V.CnvVct is the routine in the caller that turns
* them into a screen address in X and a pixel mask in A
DrwPt2              jsr       [<V.CnvVct,u]   ; find the screen address and pixel mask

* draw one pixel in the color of V.Msk1. X is the screen address and A
* the pixel mask. Changes A and B
PlotPixel           tfr       a,b             ; copy the pixel mask
                    ifne      H6309           ; a 6309 can merge the two registers directly
                    comb                      ; select the other pixels in the byte
                    andb      ,x              ; keep them as they are on the screen
                    anda      <V.Msk1,u       ; take the color for this pixel
                    orr       b,a             ; merge it with the other pixels
                    sta       ,x              ; put the byte back on the screen
                    else
                    comb                      ; select the other pixels in the byte
                    andb      ,x              ; keep them as they are on the screen
                    stb       ,x              ; clear this pixel on the screen
                    anda      <V.Msk1,u       ; take the color for this pixel
                    ora       ,x              ; merge it with the other pixels
                    sta       ,x              ; put the byte back on the screen
                    endc
                    rts                       ; return to the caller

* draw a circle with the radius in V.NChr2, working out one eighth and
* copying it to the rest. On the stack are the X offset at 0, the Y
* offset at 1 and the 16 bit decision value at 2. Offsets are on a
* scale of 256 across in both modes
Circle              leas      -4,s            ; make room for the circle variables
                    clra                      ; clear the high byte
                    ldb       <V.NChr2,u      ; get the radius
                    std       ,s              ; start with X at zero and Y at the radius
                    addd      ,s              ; double the radius
                    ifne      H6309           ; a 6309 can negate D in one instruction
                    negd                      ; negate twice the radius
                    else
                    nega                      ; negate twice the radius
                    negb                      ; negate the low byte
                    sbca      #$00            ; carry the borrow into the high byte
                    endc
                    addd      #$0003          ; the decision value starts at 3 less twice the radius
                    std       2,s             ; save it
CircleLoop          lda       ,s              ; get the X offset
                    cmpa      1,s             ; has it reached the Y offset
                    bhs       CircleLast      ; branch if so as the eighth is finished
                    ldb       1,s             ; get the Y offset
                    bsr       PlotEightPoints ; draw the point in all eight parts
                    clra                      ; clear the high byte
                    ldb       2,s             ; get the sign of the decision value
                    bpl       CircleStepIn    ; branch if Y has to come in
                    ldb       ,s              ; get the X offset
                    lslb                      ; multiply it by four
                    rola                      ; carry into the high byte
                    lslb                      ; second doubling
                    rola                      ; carry into the high byte
                    addd      #$0006          ; add 6 for a step across only
                    bra       CircleAddStep   ; go and add it to the decision value

CircleStepIn        dec       1,s             ; bring Y in by one
                    clra                      ; clear the high byte for a 16 bit subtraction
                    ldb       ,s              ; get the X offset
                    subb      1,s             ; take off the new Y offset
                    sbca      #$00            ; carry the borrow into the high byte
                    lslb                      ; multiply the difference by four
                    rola                      ; carry into the high byte
                    lslb                      ; second doubling
                    rola                      ; carry into the high byte
                    addd      #10             ; add 10 for a step across and in
CircleAddStep       addd      2,s             ; add the change to the decision value
                    std       2,s             ; save the new decision value
                    inc       ,s              ; move X out by one
                    bra       CircleLoop      ; go on to the next point

CircleLast          lda       ,s              ; get the X offset
                    cmpa      1,s             ; did the offsets meet exactly
                    bne       CircleDone      ; branch if not as there is no diagonal point
                    ldb       1,s             ; get the Y offset
                    bsr       PlotEightPoints ; draw the points on the diagonals
CircleDone          leas      4,s             ; drop the circle variables
                    lbra      RestoreMask     ; restore the color mask and return

* draw the eight points that mirror one another around the center. A
* and B are the two offsets, both positive. On the stack are 16 bit
* copies: the first at 0, the second at 2, minus the first at 4 and
* minus the second at 6
PlotEightPoints     leas      -8,s            ; make room for four signed offsets
                    sta       ,s              ; save the first offset for now
                    clra                      ; extend the second offset to 16 bits
                    std       2,s             ; save it as positive
                    ifne      H6309           ; a 6309 can negate D in one instruction
                    negd                      ; negate the second offset
                    else
                    nega                      ; negate the second offset
                    negb                      ; negate the low byte
                    sbca      #$00            ; carry the borrow into the high byte
                    endc
                    std       6,s             ; save it as negative
                    ldb       ,s              ; get the first offset back
                    clra                      ; extend it to 16 bits
                    std       ,s              ; save it as positive
                    ifne      H6309           ; a 6309 can negate D in one instruction
                    negd                      ; negate the first offset
                    else
                    nega                      ; negate the first offset
                    negb                      ; negate the low byte
                    sbca      #$00            ; carry the borrow into the high byte
                    endc
                    std       4,s             ; save it as negative
                    ldx       6,s             ; pair minus the first with minus the second
                    bsr       PlotCirclePoint ; draw left of and below the center
                    ldd       4,s             ; minus the first offset across
                    ldx       2,s             ; the second offset up
                    bsr       PlotCirclePoint ; draw left of and above the center
                    ldd       ,s              ; the first offset across
                    ldx       2,s             ; the second offset up
                    bsr       PlotCirclePoint ; draw right of and above the center
                    ldd       ,s              ; the first offset across
                    ldx       6,s             ; minus the second offset up
                    bsr       PlotCirclePoint ; draw right of and below the center
                    ldd       2,s             ; the second offset across
                    ldx       ,s              ; the first offset up
                    bsr       PlotCirclePoint ; draw right of and above the center
                    ldd       2,s             ; the second offset across
                    ldx       4,s             ; minus the first offset up
                    bsr       PlotCirclePoint ; draw right of and below the center
                    ldd       6,s             ; minus the second offset across
                    ldx       4,s             ; minus the first offset up
                    bsr       PlotCirclePoint ; draw left of and below the center
                    ldd       6,s             ; minus the second offset across
                    ldx       ,s              ; the first offset up
                    bsr       PlotCirclePoint ; draw left of and above the center
                    leas      8,s             ; drop the offsets
                    rts                       ; return to the caller

* draw one point of a circle if it is on the screen. D is the signed
* offset across from the center and X the signed offset up. The center
* is at the graphics cursor
PlotCirclePoint                               ; take the offsets from the center in D and X
                    ifne      H6309           ; a 6309 can keep the X offset in W
                    tfr       d,w             ; save the X offset
                    else
                    pshs      d               ; save the X offset
                    endc
                    ldb       <V.GCrsY,u      ; get the Y coordinate of the center
                    abx                       ; add it to the Y offset
                    cmpx      #$0000          ; is the point below the screen
                    bmi       RowOffScreen    ; branch if so
                    cmpx      #191            ; is it above the screen
                    ble       RowOnScreen     ; branch if not
RowOffScreen                                  ; the row is off the screen
                    ifne      H6309           ; a 6309 has nothing on the stack
                    rts                       ; return without drawing
                    else
                    puls      pc,d            ; drop the X offset and return without drawing
                    endc

RowOnScreen         ldb       <V.GCrsX,u      ; get the X coordinate of the center
                    clra                      ; extend it to 16 bits
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    bmi       AddXOffset      ; branch if so
                    lslb                      ; otherwise double it to match the offsets
                    rola                      ; carry into the high byte
AddXOffset                                    ; the center is now on a scale of 256
                    ifne      H6309           ; a 6309 can add the registers directly
                    addr      w,d             ; add the X offset
                    else
                    addd      ,s++            ; add the X offset and drop it
                    endc
                    tsta                      ; is the point between 0 and 255 across
                    beq       ColumnOnScreen  ; branch if so
                    rts                       ; otherwise return without drawing

ColumnOnScreen                                ; both coordinates now fit in a byte
                    ifne      H6309           ; a 6309 can use E instead of the stack
                    tfr       b,e             ; save the X coordinate
                    tfr       x,d             ; move the Y coordinate into B
                    tfr       e,a             ; put the X coordinate in A
                    else
                    pshs      b               ; save the X coordinate
                    tfr       x,d             ; move the Y coordinate into B
                    puls      a               ; put the X coordinate in A
                    endc
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    lbmi      DrwPt2          ; draw the point and return if so
                    lsra                      ; otherwise halve X for 128 pixels
                    lbra      DrwPt2          ; draw the point and return

* $1D flood fill from the graphics cursor in the current color. It
* fills the run of pixels through the seed, then works through a stack
* of spans, each a run whose neighboring row is still to be searched.
* V.4D is the color number being replaced, V.4E the same color as a
* whole byte, V.4C the color number last read and V.4F the vertical
* direction. On the stack are the left end and row at 1, the right end
* and row at 3 and the start or right end of the current run at 5. The
* byte at 0 is not used
Do1D                clr       <V.FFFlag,u     ; clear the error left by any earlier fill
                    leas      -7,s            ; make room for the fill variables
                    lbsr      InitFillStack   ; make sure there is an empty span stack
                    lbcs      FillExit        ; give up if there is no memory for it
                    ifne      H6309           ; a 6309 can keep the mode in a register
                    lde       <V.Mode,u       ; hold the screen mode in E for quicker tests
                    endc
                    lda       #-1             ; the first span looks down from the seed row
                    sta       <V.4F,u         ; save the vertical direction
                    ldd       <V.GCrsX,u      ; the seed is at the graphics cursor
                    lbsr      TestPixel       ; read its color
                    lda       <V.4C,u         ; get the color number just read
                    sta       <V.4D,u         ; make it the color to replace
                    ifne      H6309           ; the mode is in E on a 6309
                    tste                      ; is the screen 256 pixels wide
                    else
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    endc
                    bpl       FourColorMask   ; branch if not
                    tsta                      ; is the color to replace zero
                    beq       SaveSeedMask    ; branch if so as its mask is zero too
                    lda       #$FF            ; otherwise every bit in the byte is set
                    bra       SaveSeedMask    ; go and save the mask

* the whole byte color masks for four color mode. Vtio has a copy of
* this table
Mode1Clr            fcb       $00,$55,$aa,$ff ; the masks of colors 0 to 3 in four color mode

* turn color number A into a whole byte mask
FourColorMask       leax      <Mode1Clr,pcr   ; point at the masks for four colors
                    lda       a,x             ; get the mask of the color to replace
SaveSeedMask        sta       <V.4E,u         ; save it to spot whole bytes of that color
                    cmpa      <V.Msk1,u       ; is it the color being drawn
                    lbeq      FillExit        ; there is nothing to fill if so
                    ldd       <V.GCrsX,u      ; start at the seed

* find the left end of the run through the seed, then fill to its
* right end
SeedLeftLoop        suba      #$01            ; move one pixel left
                    bcs       SeedLeftEnd     ; branch if past the left edge
                    lbsr      TestPixel       ; is it the color to replace
                    beq       SeedLeftLoop    ; branch if so to keep going left
SeedLeftEnd         inca                      ; step back to the last pixel that matched
                    std       1,s             ; save the left end and row of the seed run
SeedFillLoop        lbsr      FillPixel       ; fill a pixel or a whole byte
                    adda      #$01            ; move to the next pixel
                    bcs       SeedRightEnd    ; branch if past the right edge
                    lbsr      TestPixel       ; is it the color to replace
                    bcs       SeedRightEnd    ; branch if past the right edge
                    beq       SeedFillLoop    ; branch if so to keep filling
SeedRightEnd        deca                      ; step back to the right end of the run
                    ldx       1,s             ; get the left end and row
                    lbsr      PushSpan        ; remember to look below the run
                    neg       <V.4F,u         ; turn the direction round
                    lbsr      PushSpan        ; remember to look above it too

* take a span and search the row next to it, up when V.4F is +1 and
* down when it is -1. Y counts up from the bottom of the screen
NextSpan            lbsr      PopSpan         ; take the next span off the stack
                    lbcs      FillExit        ; branch if there are none left
                    tst       <V.4F,u         ; which way does the span look
                    bpl       SpanRowAbove    ; branch if up
                    subb      #$01            ; otherwise move down a row
                    bcs       NextSpan        ; drop the span if that is below the screen
                    std       3,s             ; save the right end and the new row
                    tfr       x,d             ; get the left end and the old row
                    decb                      ; move it down as well
                    bra       StartSpanRow    ; go and search the new row

SpanRowAbove        incb                      ; move up a row
                    cmpb      #191            ; is that above the screen
                    bhi       NextSpan        ; drop the span if so
                    std       3,s             ; save the right end and the new row
                    tfr       x,d             ; get the left end and the old row
                    incb                      ; move it up as well
StartSpanRow        std       1,s             ; save the left end and the new row
                    lbsr      TestPixel       ; test the pixel at the left end
                    bcs       NextSpan        ; drop the span if it is off the screen

* find where the first run in the new row starts, which may be left of
* the span
ScanLeftLoop        bne       ScanRightLoop   ; branch if it is not the color to replace
                    suba      #$01            ; otherwise look further left
                    bcc       TestLeftPixel   ; branch if still on the screen
                    inca                      ; step back to the left edge
                    bra       CheckSpanEnd    ; the run starts there

TestLeftPixel       lbsr      TestPixel       ; test the pixel
                    bcc       ScanLeftLoop    ; branch if it is on the screen
ScanRightLoop       adda      #$01            ; move one pixel right
                    bcs       NextSpan        ; drop the span if past the right edge
CheckSpanEnd        cmpd      3,s             ; is it past the right end of the span
                    bhi       NextSpan        ; drop the span if so
                    bsr       TestPixel       ; test the pixel
                    bcs       NextSpan        ; drop the span if it is off the screen
                    bne       ScanRightLoop   ; keep looking if it does not match
                    std       5,s             ; save the start of the run

* if the run reaches left of the span, the row the span came from has
* to be searched there too, so stack a span looking back
                    cmpd      1,s             ; does the run reach left of the span
                    bhs       StartRun        ; branch if not
                    ldd       1,s             ; get the left end and row of the span
                    decb                      ; take one from the row
                    cmpd      5,s             ; compare it with the start of the run
                    beq       StartRun        ; never equal because the rows differ
                    neg       <V.4F,u         ; turn the direction round
                    ldx       5,s             ; get the left end and row of the overhang
                    lbsr      PushSpan        ; remember to look back past the left end
                    neg       <V.4F,u         ; restore the direction
StartRun            ldd       5,s             ; get the start of the run

* fill the run, stack it as a new span, then look for another run
* before the right end of the span
SaveRunStart        std       1,s             ; save the left end and row of the run
RunFillLoop         bsr       TestPixel       ; test the pixel
                    bcs       RunEnd          ; branch if past the right edge
                    bne       RunEnd          ; branch if the run has ended
                    bsr       FillPixel       ; fill a pixel or a whole byte
                    adda      #$01            ; move to the next pixel
                    bcc       RunFillLoop     ; keep filling until past the right edge
RunEnd              deca                      ; step back to the right end of the run
                    ldx       1,s             ; get the left end and row
                    lbsr      PushSpan        ; remember to look beyond the run
                    std       5,s             ; save the right end of the run
                    adda      #$01            ; move past it
                    bcs       CheckRightOver  ; branch if past the right edge
FindRunLoop         cmpd      3,s             ; has the search reached the right end of the span
                    bhs       CheckRightOver  ; branch if so
                    adda      #$01            ; move to the next pixel
                    bsr       TestPixel       ; test it
                    bcs       CheckRightOver  ; branch if off the screen
                    bne       FindRunLoop     ; keep looking if it does not match
                    bra       SaveRunStart    ; otherwise fill another run

* if the last run reaches at least two pixels right of the span, stack
* a span looking back there
CheckRightOver      lda       3,s             ; get the right end of the span
                    inca                      ; the pixel beyond it did not match
                    inca                      ; so an overhang starts two to the right
                    sta       3,s             ; save the start of the overhang
                    cmpa      #$02            ; did that wrap past the right edge
                    lblo      NextSpan        ; take the next span if so
                    ldd       5,s             ; get the right end of the last run
                    cmpd      3,s             ; does it reach the overhang
                    lblo      NextSpan        ; take the next span if not
                    neg       <V.4F,u         ; turn the direction round
                    ldx       3,s             ; get the left end and row of the overhang
                    lbsr      PushSpan        ; remember to look back past the right end
                    lbra      NextSpan        ; take the next span

* finish the fill. Returns E$Write with carry set if the span stack
* overflowed, otherwise no error. This includes the case where there
* was no memory for the stack
FillExit            leas      7,s             ; drop the fill variables
                    clrb                      ; assume no error and clear carry
                    ldb       <V.FFFlag,u     ; did the span stack overflow
                    beq       FillReturn      ; branch if not
CarrySetExit        orcc      #Carry          ; set carry to flag the error or the end
FillReturn          rts                       ; return to the caller

* test one pixel. A is the X and B the Y coordinate, and both are
* kept. Returns carry set if the pixel is off the screen, otherwise
* carry clear with zero set if the pixel is the color being replaced.
* Leaves its color number in V.4C
TestPixel           pshs      d               ; save the coordinates
                    cmpb      #191            ; is the row above the screen
                    bhi       PixelOffScreen  ; branch if so
                    ifne      H6309           ; the mode is in E on a 6309
                    tste                      ; is the screen 256 pixels wide
                    else
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    endc
                    bmi       ReadPixel       ; branch if so as every X is valid
                    cmpa      #127            ; is X past the right edge
                    bhi       PixelOffScreen  ; branch if so
ReadPixel           jsr       [<V.CnvVct,u]   ; find the screen address and pixel mask
                    tfr       a,b             ; copy the pixel mask
                    andb      ,x              ; pick out the bits of the pixel
ShiftPixelLoop      bita      #$01            ; has the mask reached the low end of the byte
                    bne       CompareSeed     ; branch if so
                    lsra                      ; move the mask right
                    lsrb                      ; move the pixel with it
                    ifne      H6309           ; the mode is in E on a 6309
                    tste                      ; is the screen 256 pixels wide
                    else
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    endc
                    bmi       ShiftPixelLoop  ; branch if so as a pixel is one bit
                    lsra                      ; otherwise move the mask a second bit
                    lsrb                      ; move the pixel with it
                    bra       ShiftPixelLoop  ; check the mask again

CompareSeed         stb       <V.4C,u         ; save the color number of the pixel
                    cmpb      <V.4D,u         ; is it the color to replace
                    andcc     #^Carry         ; clear carry but keep the zero flag
                    puls      pc,d            ; return with the coordinates restored

PixelOffScreen      orcc      #Carry          ; set carry for a pixel off the screen
                    puls      pc,d            ; return with the coordinates restored

* fill at the coordinates in A and B. If the pixel is the first in a
* byte that is all the color being replaced, the whole byte is filled
* and A moves to its last pixel. Otherwise one pixel is drawn and A is
* kept
FillPixel           pshs      d               ; save the coordinates
                    jsr       [<V.CnvVct,u]   ; find the screen address and pixel mask
                    bita      #%10000000      ; is it the leftmost pixel in the byte
                    beq       FillOnePixel    ; branch if not
                    ldb       <V.4E,u         ; get a whole byte of the color to replace
                    cmpb      ,x              ; does the screen byte match it
                    bne       FillOnePixel    ; branch if not
                    ldb       <V.Msk1,u       ; get a whole byte of the drawing color
                    stb       ,x              ; fill the whole byte
                    puls      d               ; restore the coordinates
                    ifne      H6309           ; the mode is in E on a 6309
                    tste                      ; is the screen 256 pixels wide
                    else
                    tst       <V.Mode,u       ; is the screen 256 pixels wide
                    endc
                    bmi       SkipEightPixels ; branch if so
                    adda      #$03            ; move to the last of four pixels
                    rts                       ; return to the caller

SkipEightPixels     adda      #$07            ; move to the last of eight pixels
                    rts                       ; return to the caller

FillOnePixel        lbsr      PlotPixel       ; draw the one pixel
                    puls      pc,d            ; return with the coordinates restored

* get an empty span stack, allocating it the first time. Returns carry
* set if there is no memory
InitFillStack       ldx       <V.FFSTp,u      ; get the top of the span stack
                    beq       AllocFillStack  ; branch if there is no stack yet
                    stx       <V.FFSPt,u      ; otherwise empty it
                    clrb                      ; clear the error
                    rts                       ; return to the caller

* allocate the 512 byte span stack, enough for 128 spans
AllocFillStack      pshs      u               ; save the static storage pointer
                    ldd       #512            ; the stack holds 128 spans of 4 bytes
                    os9       F$SRqMem        ; ask the system for the memory
                    bcc       AllocOk         ; branch if it was granted
                    puls      pc,u            ; otherwise return with the error

AllocOk             tfr       u,d             ; move the memory address into D
                    puls      u               ; restore the static storage pointer
                    std       <V.FFMem,u      ; save the start of the memory
                    addd      #512            ; the stack grows down from the end
                    std       <V.FFSTp,u      ; save the top of the stack
                    std       <V.FFSPt,u      ; the stack starts out empty
                    clrb                      ; clear the error
                    rts                       ; return to the caller

* put a span on the stack. A is the right end, X the left end and row,
* and V.4F the direction. An entry is four bytes: the direction, the
* left end, the row and the right end. Keeps D. A full stack drops the
* span and leaves E$Write in V.FFFlag
PushSpan            pshs      d               ; save the right end and row
                    ldd       <V.FFSPt,u      ; get the span stack pointer
                    subd      #$0004          ; make room for a span
                    cmpd      <V.FFMem,u      ; is that below the start of the memory
                    blo       SpanStackFull   ; branch if so as the stack is full
                    std       <V.FFSPt,u      ; save the new stack pointer
                    tfr       d,y             ; point at the new span
                    lda       <V.4F,u         ; get the vertical direction
                    sta       ,y              ; save it in the first byte
                    stx       1,y             ; save the left end and the row after it
                    puls      d               ; get the right end back
                    sta       3,y             ; save it in the last byte
                    rts                       ; return to the caller

SpanStackFull       ldb       #E$Write        ; use a write error for a full stack
                    stb       <V.FFFlag,u     ; report it when the fill has finished
                    puls      pc,d            ; return with the span dropped

* take a span off the stack. Returns the direction in V.4F, the left
* end and row in X, the right end in A and the row in B. Carry is set
* if the stack is empty
PopSpan             ldd       <V.FFSPt,u      ; get the span stack pointer
                    cmpd      <V.FFSTp,u      ; is the stack empty
                    lbhs      CarrySetExit    ; return with carry set if so
                    tfr       d,y             ; point at the span
                    addd      #$0004          ; step over its four bytes
                    std       <V.FFSPt,u      ; save the new stack pointer
                    lda       ,y              ; get the vertical direction
                    sta       <V.4F,u         ; make it the current one
                    ldd       1,y             ; get the left end and the row
                    tfr       d,x             ; return them in X
                    lda       3,y             ; return the right end in A and the row in B
                    andcc     #^Carry         ; clear carry for a span found
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
