;;; BIN2HEX
;;;
;;; Convert a byte to two hexadecimal digits.
;;;
;;; Entry:   B = The binary value to convert.
;;;
;;; Exit:    A = The ASCII hexadecimal digit for the high four bits.
;;;          B = The ASCII hexadecimal digit for the low four bits.

                    section   .text

BIN2HEX:            pshs      b
                    lsrb                          get msn
                    lsrb
                    lsrb
                    lsrb
                    bsr       ToHex               convert msn
                    tfr       b,a                 1st digit in A
                    puls      b                   get lsn
                    andb      #%00001111          keep lsn

ToHex               addb      #'0                 convert to ascii
                    cmpb      #'9
                    bls       ToHex1
                    addb      #7                  convert plus 9 to A..F
ToHex1              rts

                    endsect

