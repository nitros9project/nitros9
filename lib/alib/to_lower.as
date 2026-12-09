;;; TO_LOWER
;;;
;;; Convert a character to lowercase.
;;;
;;; Dependencies: IS_UPPER
;;;
;;; Entry:   B = The character to convert to lowercase
;;;
;;; Exit:    B = The lowercase version of the character.
;;;
;;; All registers except B are preserved, including CC.

                    section   .text

TO_LOWER:           pshs      cc
                    lbsr      IS_UPPER            only uppercase can be converted
                    bne       tolox               no upper, exit
                    addb      #$20                make lowercase

tolox               puls      cc,pc

                    endsect

