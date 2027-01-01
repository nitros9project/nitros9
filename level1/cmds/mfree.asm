********************************************************************
* Mfree - Show free memory
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   5      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       Mfree
                    ttl       Show free memory

                    use       defsfile        ; the system definitions

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5
stdout              set       1               ; the path of standard output

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
fmbegin             rmb       2               ; the start of the free memory bitmap
fmend               rmb       2               ; the end of the free memory bitmap
leading             rmb       1               ; not zero once a digit has been printed
totalfree           rmb       1               ; the number of free pages in all
upper               rmb       2               ; the address after the free block
lower               rmb       2               ; the address of the free block
pages               rmb       1               ; the number of pages in the free block
bufptr              rmb       2               ; where the next character of the line goes
buffer              rmb       330             ; the line being built
stack               rmb       200             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Mfree/         ; the module name
                    fcb       edition         ; the edition number

* the messages. Each one ends at the character with its top bit set
header              fcb       C$LF            ; start with an empty line
                    fcc       " Address  pages" ; the names of the columns
                    fcb       C$LF            ; go to the next line
                    fcc       "--------- -----" ; a line under the names
                    fcb       $80+C$CR        ; end of the heading
totfree             fcb       C$LF            ; leave a line empty before the total
                    fcs       "Total pages free = " ; the text before the total
                    ifeq      wildbits+atari  ; the Wildbits and the Atari have no such graphics memory
gfxmem              fcs       "Graphics Memory " ; the text before the graphics memory address
notalloc            fcs       "Not Allocated" ; shown if there is no graphics memory in use
ataddr              fcs       "at: $"         ; the text before the address
                    endc

* show the free blocks of memory, then the total. The bitmap has a bit
* for each page of 256 bytes, and the bit is set if the page is in use
start               leay      buffer,u        ; point at the line buffer
                    sty       <bufptr         ; start the line there
                    leay      <header,pcr     ; point at the heading
                    bsr       ApndStr         ; add it to the line
                    bsr       print           ; write the heading
                    ldx       >D.FMBM         ; get the start of the memory bitmap
                    stx       <fmbegin        ; save it
                    ldx       >D.FMBM+2       ; get the end of the memory bitmap
                    stx       <fmend          ; save it
                    clra                      ; start with zero
                    clrb                      ; in both bytes
                    sta       <totalfree      ; no free pages were found so far
                    std       <upper          ; start at address zero
                    std       <lower          ; a free block would start there as well
                    stb       <pages          ; no pages in the block so far
                    ldx       <fmbegin        ; point at the bitmap
nextbyte            lda       ,x+             ; get the bits of the next eight pages
                    bsr       checkbits       ; count the free pages among them
                    cmpx      <fmend          ; is this the end of the bitmap
                    bcs       nextbyte        ; branch if not
                    bsr       printmemline    ; show the last free block
                    leay      <totfree,pcr    ; point at the text for the total
                    bsr       ApndStr         ; add it to the line
                    ldb       <totalfree      ; get the number of free pages
                    bsr       bDeci           ; add it in decimal
                    bsr       print           ; write the line
                    ifeq      wildbits+atari  ; the Wildbits and the Atari have no such graphics memory
                    lbsr      displaygfx      ; show where the graphics memory is
                    endc
                    clrb                      ; there was no error
                    os9       F$Exit          ; leave the program

* take the eight bits of A, one for each page, from the top down. Each
* of the three calls runs the code below it twice, so the last part
* runs eight times
checkbits           bsr       checkbit1@      ; do the first four bits then the others
checkbit1@          bsr       checkbit2@      ; do two bits then two more
checkbit2@          bsr       checkbit3@      ; do one bit then another
checkbit3@          lsla                      ; get the bit of the next page
                    bcs       printmemline    ; branch if the page is in use
                    inc       <totalfree      ; count a free page
                    inc       <pages          ; count it in this block as well
                    inc       <upper          ; go on to the address of the next page
                    rts                       ; return to the caller

* a page in use ends the free block before it. Show the block if it
* has any pages, with its first address, its last address and its
* number of pages, then start a new block at the next page
printmemline        pshs      b,a             ; save the registers
                    ldb       <pages          ; get the number of pages in the block
                    beq       zero@           ; branch if there are none
                    ldd       <lower          ; get the address of the block
                    bsr       dHexa           ; add it in hexadecimal
                    lda       #'-             ; put a dash between the two addresses
                    bsr       ApndA           ; add it to the line
                    ldd       <upper          ; get the address after the block
                    subd      #$0001          ; step back to its last byte
                    bsr       dHexa           ; add that in hexadecimal
                    bsr       aspace          ; add a space
                    bsr       aspace          ; add another space
                    ldb       <pages          ; get the number of pages
                    bsr       bDeci           ; add it in decimal
                    bsr       print           ; write the line
zero@               inc       <upper          ; step over the page in use
                    ldd       <upper          ; get the address after it
                    std       <lower          ; the next free block may start there
                    clr       <pages          ; it has no pages so far
                    puls      pc,b,a          ; restore the registers and return

* add the text at Y to the line. The text ends at the character with
* its top bit set. Y ends past it
ApndStr             lda       ,y              ; get a character
                    anda      #$7F            ; clear its top bit
                    bsr       ApndA           ; add it to the line
                    lda       ,y+             ; get it again to test the top bit
                    bpl       ApndStr         ; branch if it was not the last one
                    rts                       ; return to the caller

* write the line and start an empty one
print               pshs      y,x,a           ; save the registers
                    lda       #C$CR           ; end the line
                    bsr       ApndA           ; with a carriage return
                    leax      buffer,u        ; point at the line
                    stx       <bufptr         ; start the next line there
                    ldy       #80             ; write no more than this
                    lda       #stdout         ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,a        ; restore the registers and return

* add the number in B to the line in decimal, in three places with
* spaces for the zeros in front
bDeci               lda       #$FF            ; start one below zero
                    clr       <leading        ; no digit has been printed so far
loop1@              inca                      ; count a hundred
                    subb      #100            ; take it away
                    bcc       loop1@          ; branch if there was one to take
                    bsr       setlead@        ; add the hundreds digit
                    lda       #10             ; start at ten
add10@              deca                      ; count down a ten
                    addb      #10             ; give it back
                    bcc       add10@          ; branch if the rest is still below zero
                    bsr       setlead@        ; add the tens digit
                    tfr       b,a             ; take the units
                    inc       <leading        ; always print the last digit
* add the digit in A to the line, or a space if it is a zero and no
* other digit came before it
setlead@            tsta                      ; is the digit a zero
                    beq       nonzero@        ; branch if so
                    sta       <leading        ; there is now a digit in front
nonzero@            tst       <leading        ; has any digit been printed
                    bne       addoff@         ; branch if so
* add a space to the line
aspace              lda       #C$SPAC-'0      ; this makes a space after the next step
addoff@             adda      #'0             ; make it a character
                    cmpa      #'0+10          ; is it above the digit nine
                    bcs       ApndA           ; branch if not
                    adda      #$07            ; move up to the letters
* add the character in A to the line
ApndA               pshs      x               ; save the register
                    ldx       <bufptr         ; get where the next character goes
                    sta       ,x+             ; put it there
                    stx       <bufptr         ; save where the one after it goes
                    puls      pc,x            ; restore the register and return
* add the number in D to the line in hexadecimal, in four places with
* spaces for the zeros in front
dHexa               clr       <leading        ; no digit has been printed so far
                    bsr       dodigit@        ; add the high byte
                    tfr       b,a             ; take the low byte
dodigit@            pshs      a               ; save the byte
                    lsra                      ; move the high digit
                    lsra                      ; down to the low half
                    lsra                      ; of the byte
                    lsra                      ; one bit at a time
                    bsr       convdigit@      ; add the high digit
                    puls      a               ; get the byte again
convdigit@          anda      #$0F            ; keep only the low digit
                    bra       setlead@        ; add it to the line

                    ifeq      wildbits+atari  ; the Wildbits and the Atari have no such graphics memory

* show the address of the graphics memory, or that there is none
displaygfx          pshs      y,x             ; save the registers
                    leay      >gfxmem,pcr     ; point at the text for the graphics memory
                    bsr       ApndStr         ; add it to the line
                    lda       #stdout         ; ask the device of standard output
                    ldb       #SS.DStat       ; ask for its graphics memory
                    os9       I$GetStt        ; get the address
                    bcc       dogfx@          ; branch if there is one
                    leay      >notalloc,pcr   ; point at the text that there is none
                    bsr       ApndStr         ; add it to the line
                    bra       goprint@        ; write the line
dogfx@              leay      >ataddr,pcr     ; point at the text before the address
                    lbsr      ApndStr         ; add it to the line
                    tfr       x,d             ; take the address
                    bsr       dHexa           ; add it in hexadecimal
goprint@            puls      y,x             ; restore the registers
                    lbra      print           ; write the line and return
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
