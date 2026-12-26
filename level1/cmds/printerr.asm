********************************************************************
* Printerr - OS-9 Level One printerr routine
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   7      2002/07/13  Boisy G. Pitre
* Changed /D0 to /DD.

                    nam       Printerr
                    ttl       OS-9 Level One printerr routine

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       7

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area of the system call, which is on the stack. Only the
* first part of the program runs as a process, and it uses none of
* this
s.erpath            rmb       1               ; the path of standard error
s.flpath            rmb       1               ; the path of the file with the messages
s.errcod            rmb       1               ; the error code
                    rmb       2               ; not used
s.buffer            rmb       81              ; a line of that file
size                equ       .               ; the size of the data area

name                fcs       /Printerr/      ; the module name
                    fcb       edition         ; the edition number

ErrFile             fcc       "/DD/SYS/ERRMSG" ; the file with the messages
                    fcb       C$CR            ; end of the name

ErrMsg              fcc       "Error #"       ; the text before the error number
                    fcb       $FF             ; end of the text

* the table for F$SSvc with one system call in it
SysSVC              fcb       F$PErr          ; the number of the call
                    fdb       FPErr-*-2       ; the distance to its code from the next byte
                    fcb       $80             ; end of the table

* the start of the program. It puts the new F$PErr in the place of the
* old one. The link keeps the module in memory after the program has
* ended. Level 2 allows F$SSvc only in the system state, so there the
* call fails, and the program does not say so
start               clra                      ; any kind of module will do
                    leax      <name,pcr       ; point at the name of this module
                    os9       F$Link          ; count one more user of it
                    bcs       error           ; branch if that failed
                    leay      <SysSVC,pcr     ; point at the table
                    os9       F$SSvc          ; set the new system call
                    clrb                      ; there was no error
error               os9       F$Exit          ; leave the program

* the new F$PErr. It runs in the system state. U points at the
* registers of the caller, whose B is the error code. It writes the
* number as the old one did and then the lines for it from the file.
* The caller never gets an error
FPErr               ldx       <D.Proc         ; point at the process descriptor of the caller
                    lda       P$PATH+2,x      ; get its path for standard error
                    beq       Exit2           ; branch if it is not open
                    leas      <-size,s        ; make room for the data area on the stack
                    ldb       R$B,u           ; get the error code
                    leau      ,s              ; point at the data area
                    sta       s.erpath,u      ; save the path
                    stb       s.errcod,u      ; save the error code
                    bsr       PErrOrg         ; write the error number
                    lda       #READ.          ; the file is only read
                    leax      >ErrFile,pcr    ; point at the name of the file
                    os9       I$Open          ; open it
                    sta       s.flpath,u      ; save its path
                    bcs       Exit1           ; branch if that failed
                    bsr       FindErr         ; find the line for the error
                    bcs       Close           ; branch if there is none
                    bne       Close           ; this does not branch as a line was found

* write that line and all the lines after it that do not start with a
* digit
NxtLine             bsr       WriteLn         ; write the line
                    bsr       ReadLine        ; read the next one
                    bcs       Close           ; branch if there is none
                    ldb       ,x              ; get its first character
                    cmpb      #'0             ; does the next error start here
                    bcs       NxtLine         ; branch if not
Close               lda       s.flpath,u      ; get the path of the file
                    os9       I$Close         ; close it
Exit1               leas      <size,s         ; give back the room for the data area
Exit2               clrb                      ; there was no error
                    rts                       ; return to the system

* find the line for the error. The number in it must not be followed
* by a digit or a letter. On return carry is set if there is none
FindErr             bsr       ReadLine        ; read a line
                    bcs       FindRts         ; branch if there are no more
                    bsr       ASC2Byte        ; get the number at its start
                    cmpa      #'0             ; does a character that may be text follow
                    bcc       FindErr         ; branch if so to read the next line
                    cmpb      s.errcod,u      ; is it the number of this error
                    bne       FindErr         ; branch if not to read the next line
FindRts             rts                       ; return to the caller

* read a line of the file into s.buffer. On return X points at it
ReadLine            lda       s.flpath,u      ; get the path of the file
                    leax      s.buffer,u      ; point at the buffer
                    ldy       #80             ; read no more than this
                    os9       I$ReadLn        ; read a line
                    rts                       ; return to the caller

* write the text Error # and the error code as three digits. The
* hundreds are counted up until the number is below zero, and the tens
* down from there until it is not, which leaves the ones
PErrOrg             leax      >ErrMsg,pcr     ; point at the text
                    leay      s.buffer,u      ; point at the buffer
                    lda       ,x+             ; get the first character
CopyLoop            sta       ,y+             ; put it in the buffer
                    lda       ,x+             ; get the next one
                    bpl       CopyLoop        ; branch if it is not the end of the text
                    ldb       s.errcod,u      ; get the error code
                    lda       #'0-1           ; start one below the digit zero
Hundreds            inca                      ; count a hundred
                    subb      #100            ; take it away
                    bcc       Hundreds        ; branch if there may be another
                    sta       ,y+             ; put the hundreds in the buffer
                    lda       #'9+1           ; start one above the digit nine
Tens                deca                      ; count a ten down
                    addb      #10             ; give it back
                    bcc       Tens            ; branch if the number is still below zero
                    sta       ,y+             ; put the tens in the buffer
                    tfr       b,a             ; take the ones
                    adda      #'0             ; make a digit of them
                    ldb       #C$CR           ; end the line
                    std       ,y+             ; put both in the buffer
                    leax      s.buffer,u      ; point at the buffer

* write the line at X to standard error of the caller
WriteLn             ldy       #80             ; write no more than this
                    lda       s.erpath,u      ; get the path
                    os9       I$WritLn        ; write the line
                    rts                       ; return to the caller

* get the decimal number at X in B. On return A is the character after
* the number, or the last digit read if the number is above 255
ASC2Byte            clrb                      ; start with zero
ASC2BLp             lda       ,x+             ; get a character
                    suba      #'0             ; make a digit of it
                    cmpa      #9              ; is it one
                    bhi       ASC2BEx         ; branch if not
                    pshs      a               ; save the digit
                    lda       #10             ; ten times
                    mul                       ; what there is so far
                    addb      ,s+             ; add the digit
                    bcc       ASC2BLp         ; go on unless the sum is too large
ASC2BEx             lda       -1,x            ; get the last character read
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
