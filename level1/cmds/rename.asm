********************************************************************
* Rename - Rename a file
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*          2025/05/05  Boisy Pitre
* Added Microware comments from Soren Roug's Microware source archive.

                    nam       Rename
                    ttl       Rename a file

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       8

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area
parmptr             rmb       2               ; the name of the directory that the file is in
oldnam              rmb       2               ; where the old name starts
oldsiz              rmb       1               ; the length of the old name
nextparm            rmb       2               ; where the new name starts
newsiz              rmb       2               ; the length of the new name
sourceptr           rmb       2               ; where the parameters start
parentpath          rmb       1               ; the path of the directory
packet              rmb       60              ; the old and the new name with nulls after each of them
                    rmb       256             ; room for the stack
                    rmb       200             ; room for the parameters
size                equ       .               ; the size of the data area

name                fcs       /Rename/        ; the module name
                    fcb       edition         ; the edition number

* the start of the program. X points at the parameters, which are the
* path of the file and its new name, and D is their size. The file
* itself is never opened. Only its directory is, and that needs write
* permission. SS.Rename does the work there. It takes the two names in
* a packet of 60 bytes, 30 for each
start               cmpd      #4              ; the shortest is two names of one character
                    lbcs      bpnam           ; branch if this is shorter
SkipLeading         lda       ,x              ; get the first character
                    cmpa      #C$SPAC         ; is it a space
                    bne       SourceReady     ; branch if not
                    leax      1,x             ; step past it
                    bra       SkipLeading     ; look at the next one

SourceReady         stx       <parmptr        ; save where the path starts
                    stx       <sourceptr      ; and save it again to compare with later
ScanSource          lda       ,x+             ; get a character of the path
                    bmi       SourceEnd       ; branch if the top bit marks it as the last one
                    cmpa      #C$SPAC         ; is it a space or below that
                    bhi       ScanSource      ; branch if not
SourceEnd           cmpa      #C$CR           ; is it the end of the line
                    beq       bpnam           ; branch if so as there is no new name
SkipNew             lda       ,x              ; get a character
                    cmpa      #C$SPAC         ; is it a space
                    beq       NextNew         ; branch if so to skip it
                    cmpa      #C$COMA         ; is it a comma
                    bne       NewReady        ; branch if not as the new name starts here
NextNew             leax      1,x             ; step past it
                    bra       SkipNew         ; look at the next one

NewReady            stx       <nextparm       ; save where the new name starts
                    pshs      u               ; save the start of the data area
                    bsr       PFNS            ; find the parts of both names
                    puls      u               ; point at the data area again
                    bcs       Exit            ; branch if one of them is wrong
                    ldb       <oldsiz         ; get the length of the old name
                    cmpb      #29             ; is it too long
                    bhi       bpnam           ; branch if so
                    tstb                      ; is there one
                    beq       bpnam           ; branch if not

* fill the packet
                    leax      packet,u        ; point at it
                    ldb       #60             ; it has two fields of 30 bytes
ClearPacket         clr       ,x+             ; clear a byte
                    decb                      ; count down
                    bne       ClearPacket     ; branch if there are more
                    ldx       <oldnam         ; point at the old name
                    leay      packet,u        ; point at the first field
                    ldb       <oldsiz         ; get the length of the name
                    bsr       CopyName        ; copy it
                    ldx       <nextparm       ; point at the new name
                    leay      packet+30,u     ; point at the second field
                    ldb       <newsiz+1       ; get the low byte of its length
                    bsr       CopyName        ; copy it

* open the directory. If the path has more than one part, a carriage
* return over the last slash leaves the name of the directory
                    ldx       <oldnam         ; point at the old name
                    cmpx      <sourceptr      ; does the path start with it
                    beq       ParentReady     ; branch if so as the directory is the current one
                    lda       #C$CR           ; end the path
                    sta       -1,x            ; before the old name
ParentReady         ldx       <parmptr        ; point at the name of the directory
                    lda       #DIR.!WRITE.    ; open it as a directory to write to
                    os9       I$Open          ; open it
                    bcs       Exit            ; branch if that failed
                    sta       <parentpath     ; save its path
                    leax      packet,u        ; point at the packet
                    ldy       #60             ; it has two fields of 30 bytes
                    ldb       #SS.Rename      ; change a name in this directory
                    os9       I$SetStt        ; ask for that
                    pshs      b,cc            ; save the result
                    lda       <parentpath     ; get the path of the directory
                    os9       I$Close         ; close it
                    bcs       CloseError      ; branch if that failed
                    puls      b,cc            ; get the result back
                    bcs       Exit            ; branch if the rename failed
                    clrb                      ; B need not be zero after a call that worked
                    bra       Exit            ; leave the program

* the close failed. An error from the rename comes first, if there was
* one
CloseError          pshs      b               ; save the error from the close
                    ldb       1,s             ; get the saved condition codes
                    bitb      #1              ; is carry set there
                    puls      b               ; get the error from the close
                    beq       CloseFailure    ; branch if the rename worked
                    puls      b,cc            ; get the error from the rename
                    bra       Exit            ; leave with it

CloseFailure        leas      2,s             ; drop the result of the rename
Exit                os9       F$Exit          ; leave the program
bpnam               ldb       #E$BPNam        ; the path or the new name is wrong
                    bra       Exit            ; leave with that

* copy the B characters at X to Y and drop the top bit, which can mark
* the last one
CopyName            lda       ,x+             ; get a character
                    anda      #$7F            ; drop the top bit
                    sta       ,y+             ; put it in the copy
                    decb                      ; count down
                    bne       CopyName        ; branch if there are more
                    rts                       ; return to the caller

Dot                 fcc       "."             ; the name of the current directory
                    fcb       C$CR            ; end of the name

* find the old name, which is the last part of the path, and check the
* new name. This sets oldnam, oldsiz, nextparm and newsiz, and parmptr
* if the path has only one part. On return carry is set and B has the
* error code if one of them is wrong. U is changed
PFNS                ldx       <parmptr        ; point at the path
                    bsr       RBFPNam         ; get the end of its first part
                    ldu       <parmptr        ; point at the path again
                    lda       ,u              ; get its first character
                    cmpa      #PDELIM         ; does it start with a slash
                    beq       PFNS10          ; branch if so as the first part is a device
                    lda       ,y              ; get the character after the first part
                    cmpa      #PDELIM         ; is there another part
                    beq       PFNS10          ; branch if so
                    leau      <Dot,pcr        ; point at the name of the current directory
                    stu       <parmptr        ; the file is there
                    bra       PFNS20          ; the first part is the old name

PFNS10              leax      ,y              ; point after the first part
                    bsr       RBFPNam         ; get the end of the next one
                    bcs       PFNERR          ; branch if there is none
PFNS20              stx       <oldnam         ; save where this part starts
                    stb       <oldsiz         ; save its length
                    leax      ,y              ; point after it
                    bsr       RBFPNam         ; get the end of the next one
                    bcc       PFNS20          ; branch if there is one
                    ldb       <oldsiz         ; get the length of the last part
                    beq       PFNERR          ; branch if it is just dots
                    ldx       <nextparm       ; point at the new name
                    os9       F$PrsNam        ; get its length and its end
                    bcs       PFNERR          ; branch if it is not a name
                    lda       ,y              ; get the character after it
                    cmpa      #PDELIM         ; is there a slash
                    beq       PFNERR          ; branch if so as it must be a name alone
                    cmpb      #30             ; is it too long
                    bcc       PFNERR          ; branch if so
                    stx       <nextparm       ; save where the name itself starts
                    clra                      ; make a word of its length
                    std       <newsiz         ; save it
                    rts                       ; return with carry clear

PFNERR              comb                      ; set carry to show an error
                    ldb       #E$BPNam        ; the path or the new name is wrong
                    rts                       ; return to the caller

* get the length of the part of a path at X in B and its end in Y,
* like F$PrsNam, but take one or two dots as well. Their length is
* zero. On return carry is set if it is neither
RBFPNam             os9       F$PrsNam        ; is it a normal name
                    bcc       RBFPN50         ; branch if so
                    clrb                      ; start with zero
                    leau      ,x              ; work on a copy of the pointer
RBFPN10             lda       ,u+             ; get a character
                    bpl       RBFPN20         ; branch if it is not marked as the last one
                    incb                      ; count it
                    cmpa      #C$PERD!$80     ; is it a dot
                    bne       RBFPN30         ; branch if not
RBFPN20             incb                      ; count it
                    cmpa      #C$PERD         ; is it a dot
                    beq       RBFPN10         ; branch if so to go on
RBFPN30             decb                      ; leave out the character that is not a dot
                    beq       RBFPN40         ; branch if there were no dots
                    leay      -1,u            ; point at the end of the dots
                    cmpb      #$03            ; are there three or more
                    bcc       RBFPN40         ; branch if so
                    clrb                      ; show that it is just dots and clear carry
                    bra       RBFPN50         ; return

RBFPN40             coma                      ; set carry to show an error
RBFPN50             rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
