;;; DEC_BIN
;;;
;;; Decimal to binary conversion routine.
;;;
;;; Dependencies: DECTAB$, IS_DIGIT, IS_TERMIN
;;;
;;; Entry:   X = An ASCII string of 1 to 5 decimal digits terminated with a
;;;              space, comma, carriage return, or null. A leading minus sign
;;;              gives the two's complement of the value.
;;;          U = The caller's data area, which holds the one-byte sign flag.
;;;
;;; Exit:    D = The binary value.
;;;          Y = The address of the terminator, or the address after the
;;;              error character.
;;;         CC = Carry set if an error occurred (too large, or not numeric),
;;;              with D zero.
;;;

                    section   .bss
nega                rmb       1
                    endsect

                    section   .text

DEC_BIN:            clra                          set result to 0
                    clrb
                    pshs      a,b,x
                    leas      -1,s                temp variable

                    clr       nega,u
                    ldb       ,x+
                    cmpb      #'-
                    bne       decbn15
                    stb       nega,u
decbn1              ldb       ,X+                 get a digit
decbn15             lbsr      IS_DIGIT
                    bne       decbn3              end of string...
                    inca                          bump string len
                    bra       decbn1              loop for whole string

decbn3              lbsr      IS_TERMIN           valid terminator?
                    bne       error

ok                  tsta                          length = 0?
                    beq       error               yes, error
                    cmpa      #5                  more than 5 digits?
                    bhi       error               yes, error

                    ldx       3,s                 get start of string again

                    pshs      A
                    lda       ,x
                    cmpa      #'-
                    bne       decbn35
                    leax      1,x
decbn35             lda       #5                  max length
                    suba      ,S+                 adjust for offset
                    asla                          2 bytes per table entry
                    leay      DECTAB$,PCR         addr of conversion table
                    leay      A,Y                 add in offset for actual len

decbn4              lda       ,X+                 get a digit
                    suba      #$30                strip off ASCII
                    beq       decbn6              zero, skip
                    sta       ,s                  save digit=# of adds
                    ldd       1,S                 get binary data

decbn5              addd      ,Y                  add in table value
                    bcs       error               past 0, too big
                    dec       ,S                  count down digit size
                    bne       decbn5              loop til 0
                    std       1,S                 save binary data

decbn6              leay      2,Y                 next entry
                    tst       1,y                 end of table?
                    bne       decbn4              loop til done
                    clr       ,s+                 clean up and clear carry
                    bra       exit

error               clr       1,s                 force data = 0
                    clr       2,s
                    com       ,s+                 clean up and set carry

exit                tfr       x,y                 end of string/error char
                    puls      a,b,x
                    bcs       leave
                    tst       nega,u
                    beq       leave
                    subd      #$0001
                    coma
                    comb
                    andcc     #$FE
leave               rts

                    endsect
