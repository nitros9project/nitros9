********************************************************************
* p[wx]d - Print work/execution directory
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.

                    nam       p[wx]d
                    ttl       Print work/execution directory

* Disassembled 98/09/10 23:50:10 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. The path is built from the end to the start, so it
* grows down in memory from buffer over the end of dentry. The first
* 32 bytes of dentry are for a directory entry, which leaves room for
* a path of 128 characters
fildes              rmb       1               ; the path of the directory
bufptr              rmb       2               ; the start of the part of the path found so far
thisfd              rmb       3               ; the sector of this directory
parentfd            rmb       3               ; the sector of its parent
childfd             rmb       5               ; the sector of the directory below whose name is needed
dentry              rmb       160             ; a directory entry and then room for the path
buffer              rmb       1               ; the carriage return at the end of the path
sttbuf              rmb       282             ; the name of the device and the stack
size                equ       .               ; the size of the data area

* this source makes two programs. PXD gives pxd for the execution
* directory and PWD gives pwd for the data directory
                    ifne      PXD             ; is this pxd
name                fcs       /pxd/           ; the module name
                    else
                    ifne      PWD             ; is this pwd
name                fcs       /pwd/           ; the module name
                    endc
                    endc
                    fcb       edition         ; the edition number

                    ifne      PXD             ; is this pxd
badnam              fcc       "pxd"           ; the program name for the message
                    else
                    ifne      PWD             ; is this pwd
badnam              fcc       "pwd"           ; the program name for the message
                    endc
                    endc
                    fcc       ": bad name in path" ; shown if a name in a directory is wrong
                    fcb       C$CR            ; end of the line

* the name of the parent is these two dots, and the name of this
* directory is the second one alone
dotdot              fcc       "."             ; the first dot
dot                 fcc       "."             ; the second dot
cr                  fcb       C$CR            ; end of the names
rdmsg               fcc       "read error"    ; shown if the name cannot be found
                    fcb       C$CR            ; end of the line

* the start of the program. It goes up from the current directory to
* the root. In each parent it looks for the entry of the directory it
* came from and puts the name in front of the path
start               leax      buffer,u        ; point at the end of the path
                    lda       #C$CR           ; end the line
                    sta       ,x              ; there
                    stx       <bufptr         ; the path is empty so far
                    leax      dot,pcr         ; point at the name of this directory
                    bsr       open            ; open it
                    sta       <fildes         ; save its path
                    lbsr      rdtwo           ; get the sectors of this directory and its parent
                    ldd       <thisfd         ; get the sector of this directory
                    std       <childfd        ; save it to look for in the parent
                    lda       <thisfd+2       ; get its low byte
                    sta       <childfd+2      ; save that as well

* go up one level
pdloop              leax      thisfd,u        ; point at the sector of this directory
                    leay      parentfd,u      ; point at the sector of its parent
                    bsr       attop           ; are they the same
                    beq       there           ; branch if so as this is the root
                    leax      dotdot,pcr      ; point at the name of the parent
                    ifne      PXD             ; is this pxd
                    lda       #DIR.+EXEC.+READ. ; change the execution directory
                    else
                    ifne      PWD             ; is this pwd
                    lda       #DIR.+READ.     ; change the data directory
                    endc
                    endc
                    os9       I$ChgDir        ; make the parent the current directory
                    lda       <fildes         ; get the path of the directory below it
                    os9       I$Close         ; close it
                    bcs       exit            ; branch if that failed
                    leax      dot,pcr         ; point at the name of this directory
                    bsr       open            ; open it
                    bsr       rdtwo           ; get the sectors of it and its parent
                    bsr       findmtch        ; find the entry of the directory below
                    lbsr      prsent          ; put its name in front of the path
                    ldd       <thisfd         ; get the sector of this directory
                    std       <childfd        ; save it to look for in the parent
                    lda       <thisfd+2       ; get its low byte
                    sta       <childfd+2      ; save that as well
                    bra       pdloop          ; go up one more level

* this is the root. The name of the device goes in front, and the path
* is complete
there               lda       <fildes         ; get the path of the root
                    ldb       #SS.DevNm       ; ask for the name of the device
                    leax      sttbuf,u        ; point at the space for it
                    os9       I$GetStt        ; get it
                    bsr       prsnam          ; put it in front of the path

                    ldx       <bufptr         ; point at the path
                    ldy       #129            ; write no more than this
                    lda       #$01            ; write to standard output
                    os9       I$WritLn        ; write the path
                    lda       <fildes         ; get the path of the root
                    os9       I$Close         ; close it
                    clrb                      ; there was no error
exit                lbra      exit1           ; leave the program

* open the directory whose name is at X. On return A is its path. The
* program ends if that fails or if it is not on a disk
                    ifne      PXD             ; is this pxd
open                lda       #DIR.+EXEC.+READ. ; open the execution directory
                    else
                    ifne      PWD             ; is this pwd
open                lda       #DIR.+READ.     ; open the data directory
                    endc
                    endc
                    os9       I$Open          ; open it
                    lbcs      exit1           ; branch if that failed
                    lbsr      RequireRBF      ; is it on an RBF device
                    bcc       pdopenok@       ; branch if so
                    pshs      b,cc            ; save the error code
                    os9       I$Close         ; close the directory
                    puls      b,cc            ; restore the error code
                    lbra      exit1           ; leave with the error
pdopenok@           rts                       ; return to the caller

* read the next directory entry into dentry
readent             lda       <fildes         ; get the path of the directory
                    leax      dentry,u        ; point at the space for the entry
                    ldy       #DIR.SZ         ; get the size of an entry
                    os9       I$Read          ; read it
                    rts                       ; return to the caller

* find the entry of the directory whose sector is in childfd. The
* program ends if there is none
findmtch            lda       <fildes         ; get the path of the directory
                    bsr       readent         ; read an entry
                    bcs       cantread        ; branch if that failed
                    leax      dentry,u        ; point at the entry
                    leax      <DIR.FD,x       ; point at the sector in it
                    leay      childfd,u       ; point at the sector to look for
                    bsr       attop           ; are they the same
                    bne       FindMtch        ; branch if not to read the next one
                    rts                       ; return to the caller

* compare the 3 bytes at X with those at Y
attop               ldd       ,x++            ; get the first two bytes
                    cmpd      ,y++            ; are they the same
                    bne       AttopDone       ; branch if not
                    lda       ,x              ; get the last byte
                    cmpa      ,y              ; is that the same
AttopDone           rts                       ; return with zero set if so

* get the sectors of this directory and its parent. RBF puts the entry
* for the parent first and the one for the directory itself after it
rdtwo               bsr       readent         ; read the entry for the parent
                    ldd       <dentry+DIR.FD  ; get its sector
                    std       <parentfd       ; save it
                    lda       <dentry+DIR.FD+2 ; get the low byte
                    sta       <parentfd+2     ; save that as well
                    bsr       readent         ; read the entry for the directory itself
                    ldd       <dentry+DIR.FD  ; get its sector
                    std       <thisfd         ; save it
                    lda       <dentry+DIR.FD+2 ; get the low byte
                    sta       <thisfd+2       ; save that as well
                    rts                       ; return to the caller

* put the name in dentry, or at prsnam the name at X, in front of the
* path with a slash before it. The length of the path is not checked
prsent              leax      dentry,u        ; point at the name
prsnam              os9       F$PrsNam        ; get its length in B and its end in Y
                    bcs       IlglName        ; branch if it is not a name
                    ldx       <bufptr         ; point at the start of the path
prsloop             lda       ,-y             ; get a character from the end of the name
                    anda      #$7F            ; drop the bit that marks the last one
                    sta       ,-x             ; put it in front of the path
                    decb                      ; count down
                    bne       prsloop         ; branch if there are more
                    lda       #PDELIM         ; put a slash
                    sta       ,-x             ; in front of the name
                    stx       <bufptr         ; save the start of the path
                    rts                       ; return to the caller

* leave the program with a message. B has the error code
IlglName            leax      badnam,pcr      ; point at the message
                    bra       wrerr           ; write it

cantread            leax      rdmsg,pcr       ; point at the message
wrerr               lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write the message
exit1               os9       F$Exit          ; leave the program

                    use       rbfguard.asm
                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
