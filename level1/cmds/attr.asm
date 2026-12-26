********************************************************************
* Attr - Modify file attributes
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  11      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*  12      2005/11/23	CRH
* Now uses SS.FD to read and write the FD sector

;;; attr
;;;
;;; Syntax: attr <filename> [permission]
;;; Function: Examine or change a file's security permissions.
;;; Parameters:
;;;     filename    The name of the file to examine or change.
;;;     permission  One or more file attributes to apply.
;;; Options:
;;;     -d   Clear the directory attribute (the directory must be empty).
;;;      s   The file is single-user and can serve only one user at a time.
;;;      r   Only the owner can read the file.
;;;      w   Only the owner can write to the file.
;;;      e   Only the owner can execute the file.
;;;     pr   Anyone can read the file.
;;;     pw   Anyone can write to the file.
;;;     pe   Anyone can execute the file.
;;;     -a   Don't display attributes when modifying.
;;;
;;; Notes:
;;;
;;; Type the command name followed by the name of the file you want to change.
;;; Next, type a list of the permissions to turn on or off. Turn a permission
;;; on by typing its abbreviation or off by typing its abbreviation preceded by
;;; a dash. attr has no effect on permissions you don't specify.
;;;
;;; If you don't specify any permissions, attr displays the file's current
;;; attributes. You can't change the attributes of a file you don't own. User 0
;;; can change the attributes of any file in the system.
;;;
;;; Use attr to change a directory into a file after deleting all the
;;; directory's files. You can't change a file to a directory with attr. Use
;;; makdir instead.
;;;
;;; Examples:
;;;
;;;  To remove public read and write permission from the file myfile, type:
;;;
;;;      attr myfile -pr -pw [ENTER]
;;;
;;; To give read, write, and execute permission to everyone for the file
;;; myfile, type:
;;;
;;;      attr myfile r w e pr pw pe [ENTER]
;;;
;;; To display the current permissions of the file datalog, type:
;;;
;;;      attr datalog [ENTER]


                    nam       Attr
                    ttl       Modify file attributes

* disassembled 98/09/11 11:44:51 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile
                    endc

DOHELP              set       0

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       12

                    mod       eom,name,tylg,atrv,start,size ; module header

fpath               rmb       1               ; the path to the file
parmptr             rmb       2               ; the start of the command line parameters
cmdperms            rmb       2               ; the permissions after the file name on the command line
onOrOff             rmb       1               ; zero to turn options on and nonzero to turn them off
showem              rmb       1               ; zero to keep quiet after setting and nonzero to show them
pathopts            rmb       PD.OPT          ; room for the path options though nothing uses it
dirent              rmb       DIR.SZ          ; one directory entry read while checking for emptiness
                    rmb       DIR.SZ          ; room for a second entry though nothing uses it
fdesc               rmb       FD.SEG          ; the file descriptor sector read with SS.FD
attrbuf             rmb       260             ; the attribute line built for printing
stack               rmb       200             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Attr/          ; the module name
                    fcb       edition         ; the edition number

                    ifne      DOHELP          ; the help text is only assembled when wanted
HelpMsg             fcb       C$LF            ; start the help message on a new line
                    fcc       "Use: Attr <pathname> {[-]<opts>}" ; the usage line
                    fcb       C$LF            ; end the usage line
                    fcc       " opts: -d s r w e pr pw pe -a" ; the list of options
                    fcb       C$CR            ; end the help message
                    endc
NotOwner            fcb       C$LF            ; start the not owner message on a new line
                    fcc       "You do not own that file." ; refuse a file the user does not own
                    fcb       C$CR            ; end the not owner message
UseMkDir            fcb       C$LF            ; start the directory message on a new line
                    fcc       "Use Makdir to create a directory" ; the directory bit can only be turned off here
                    fcb       C$CR            ; end the directory message
DirNtEmt            fcb       C$LF            ; start the not empty message on a new line
                    fcc       "ERROR; the directory is not empty" ; refuse to make a directory with entries a file
                    fcb       C$CR            ; end the not empty message
Attrs               fcc       "dsewrewr"      ; the attribute letters from the top bit down
                    fcb       $FF             ; mark the end of the letters

start               stx       <parmptr        ; keep the parameter pointer for the retries
                    clr       <showem         ; start the show flag at zero
                    com       <showem         ; then flip it so the attributes are shown by default
* open the file named at X, first as a file for write
                    clra                      ; no longer needed as A is loaded next
                    lda       #WRITE.         ; changing the attributes needs write access
                    os9       I$Open          ; open the file named on the command line
                    bcc       GotPath         ; branch if it opened
* if that fails try without write permission
                    ldx       <parmptr        ; point at the file name again
                    lda       #READ.          ; try for read access only
                    os9       I$Open          ; open the file again
                    bcc       GotPath         ; branch if it opened
* if that fails try it as a directory for update
                    ldx       <parmptr        ; point at the file name again
                    lda       #DIR.+UPDAT.    ; try it as a directory for update
                    os9       I$Open          ; open it as a directory
                    bcc       GotPath         ; branch if it opened
* and last of all as a directory for read only
                    ldx       <parmptr        ; point at the file name again
                    lda       #DIR.+READ.     ; try it as a directory for read only
                    os9       I$Open          ; open it as a directory one last time
                    bcs       CheckFDRead     ; branch if every attempt failed
GotPath             sta       <fpath          ; keep the path number
                    stx       <cmdperms       ; keep the pointer past the file name
                    lbsr      RequireRBF      ; make sure the file is on an RBF device
                    lbcs      AttrTypeError   ; close the path and exit if it is not
                    lda       <fpath          ; read from this path
                    ldb       #SS.FD          ; ask for the file descriptor sector
                    leax      fdesc,u         ; point at the file descriptor buffer
                    ldy       #FD.SEG         ; read the whole sector
                    os9       I$GetStt        ; read the file descriptor
CheckFDRead         bcs       ShowHelp        ; give up quietly if the open or read failed
                    os9       F$ID            ; get the user number of this process
                    cmpy      #$0000          ; check for the super user
                    beq       OwnerOK         ; branch if so as it may change any file
                    cmpy      <fdesc+FD.OWN,u ; check the user owns the file
                    bne       NoPerm          ; branch if not
OwnerOK             ldx       <cmdperms       ; point at the permissions on the command line
                    lbsr      ProcOpt         ; read the first option
                    bcs       ShowAttrs       ; branch if none to just show the attributes
* process the rest of the options on the command line
ProcOpts            lbsr      ProcOpt         ; read the next option
                    bcc       ProcOpts        ; loop while there are more
                    clrb                      ; no error so far
                    lda       ,x              ; look at what stopped the options
                    cmpa      #C$CR           ; check for the end of the line
                    bne       ShowHelp        ; branch if something else to show the help
                    lda       <fpath          ; write to this path
                    ldb       #SS.FD          ; set the file descriptor
                    leax      fdesc,u         ; point at the file descriptor buffer
                    ldy       #1              ; write only the attribute byte
                    os9       I$SetStt        ; write out the new attributes
                    bcs       ShowHelp        ; branch if that failed
                    lda       <fpath          ; close this path
                    os9       I$Close         ; close the file
                    bcs       ShowHelp        ; branch if that failed
                    ldb       <showem         ; check the show flag
                    beq       Exit            ; branch if the attributes are not wanted
ShowAttrs                                     ; print the attributes of the file
                    ldb       <fdesc+FD.ATT,u ; get the attribute byte
                    leax      >Attrs,pcr      ; point at the attribute letters
                    leay      <attrbuf,u      ; point at the attribute line buffer
                    lda       ,x+             ; get the first letter
LetterLoop          lslb                      ; move the next attribute bit into carry
                    bcs       StoreLetter     ; branch if it is set to keep the letter
                    lda       #'-             ; show a dash for an attribute that is off
StoreLetter         sta       ,y+             ; put the letter or dash in the line
                    lda       ,x+             ; get the next letter
                    bpl       LetterLoop      ; loop until the end of the letters
                    lda       #C$CR           ; end the line
                    sta       ,y+             ; put it in the buffer
                    leax      <attrbuf,u      ; point at the attribute line
                    clrb                      ; exit without an error
                    bra       PrintAndExit    ; print it and exit

ShowHelp            equ       *               ; the exit taken for any bad usage or error
                    ifne      DOHELP          ; print the help only when it is assembled
                    leax      >HelpMsg,pcr    ; point at the help message
                    else
                    clrb                      ; exit without an error and without the help
                    bra       Exit            ; so exit now
                    endc

* print the line X points to on standard error and exit with B
PrintAndExit
                    pshs      b               ; save the exit status
                    lda       #2              ; to the standard error path
                    ldy       #256            ; at most 256 bytes
                    os9       I$WritLn        ; print the line
                    comb                      ; set the carry for the exit
                    puls      b               ; get the exit status back
Exit                os9       F$Exit          ; stop the program

NoPerm              clrb                      ; exit without an error
                    leax      >NotOwner,pcr   ; point at the not owner message
                    bra       PrintAndExit    ; print it and exit

* tell the user to use makdir to turn the directory bit on
UseMakdir                                     ; refuse to turn the directory bit on
                    leax      >UseMkDir,pcr   ; point at the directory message
                    clrb                      ; exit without an error
                    bra       PrintAndExit    ; print it and exit

* check that the directory has no entries past dot dot and dot
* if it has any this prints a message and exits
* so it only returns when the directory is empty
VerifyDirEmpty                                ; check the directory being made a file is empty
                    pshs      u,y,x           ; save the registers
                    lda       <fpath          ; seek on this path
                    ldx       #$0000          ; the high word of the position is zero
                    ldu       #DIR.SZ*2       ; skip the dot dot and dot entries
                    os9       I$Seek          ; seek past them
                    ldu       4,s             ; get the data area pointer back
                    bcs       Exit            ; branch if the seek failed
ReadEntryLoop       leax      <dirent,u       ; point at the directory entry buffer
                    ldy       #DIR.SZ         ; read one entry
                    os9       I$Read          ; read the directory entry
                    bcs       DirReadDone     ; branch if that failed or at the end
                    tst       ,x              ; check for a deleted or unused entry
                    beq       ReadEntryLoop   ; branch if so to read the next one
                    leax      >DirNtEmt,pcr   ; point at the not empty message
                    clrb                      ; exit without an error
                    bra       PrintAndExit    ; print it and exit

DirReadDone         puls      u,y,x           ; get the registers back
                    cmpb      #E$EOF          ; check for the end of the directory
                    bne       ShowHelp        ; branch if another error to exit quietly
                    rts                       ; return as the directory is empty

* the attribute table
* each entry holds the attribute bits then the option letters then $FF
* and $00 ends the table
AttrTbl             fcb       DIR.|SHARE.|READ.|WRITE.|EXEC.|PREAD.|PWRIT.|PEXEC.,'A,$FF ; a shows the attributes and dash a hides them
                    fcb       DIR.,'D,$FF     ; the directory bit
                    fcb       SHARE.,'S,$FF   ; the single user bit
                    fcb       READ.,'R,$FF    ; the owner read bit
                    fcb       WRITE.,'W',$FF  ; the owner write bit
                    fcb       EXEC.,'E,$FF    ; the owner execute bit
                    fcb       PREAD.,'P,'R,$FF ; the public read bit
                    fcb       PWRIT.,'P,'W,$FF ; the public write bit
                    fcb       PEXEC.,'P,'E,$FF ; the public execute bit
                    fcb       $00             ; mark the end of the table

* process the next option on the command line
* Entry: X = pointer to the next option on the command line
ProcOpt             clr       <onOrOff        ; assume the option turns the attribute on
SkipSpaceLoop       lda       ,x+             ; get the next character on the command line
                    cmpa      #C$SPAC         ; check for a space
                    beq       SkipSpaceLoop   ; branch if so to skip it
                    cmpa      #C$COMA         ; check for a comma
                    beq       SkipSpaceLoop   ; branch if so to skip it
                    cmpa      #'-             ; check for a dash
                    bne       GotSign         ; branch if not as the option turns it on
                    com       <onOrOff        ; flip the flag so the option turns it off
                    lda       ,x+             ; skip past the dash
GotSign             leax      -1,x            ; back up to the first letter of the option
                    leay      >AttrTbl,pcr    ; point at the attribute table
TableLoop           ldb       ,y+             ; get the attribute bits of this entry
                    pshs      y,x             ; save the option and table pointers
                    beq       OptErr          ; branch if at the end of the table
OptCmp              lda       ,x+             ; get the next character of the option
                    eora      ,y+             ; compare it with the letter in the table
                    anda      #$DF            ; ignoring the case of the letter
                    beq       OptCmp          ; loop while the letters match
                    lda       -1,y            ; get the table byte that did not match
                    bmi       OptMatched      ; branch if the whole entry matched
                    puls      y,x             ; get the option and table pointers back
SkipEntryLoop       lda       ,y+             ; get the next byte of this entry
                    bpl       SkipEntryLoop   ; loop until past the end of the entry
                    bra       TableLoop       ; try the next entry

OptMatched          lda       ,-x             ; back up to the character after the option
                    cmpa      #'0             ; check it ends the option
                    bcc       OptErr          ; branch if not as the option is unknown
                    cmpb      #DIR.|SHARE.|READ.|WRITE.|EXEC.|PREAD.|PWRIT.|PEXEC. ; check for the a option
                    beq       SetShowFlag     ; branch if so to set the show flag
                    bitb      #DIR.           ; check for the directory bit
                    beq       ApplyAttr       ; branch if not
                    tst       <onOrOff        ; check whether it is being turned on or off
                    lbeq      UseMakdir       ; branch if on as only makdir makes directories
                    lbsr      VerifyDirEmpty  ; check the directory is empty and exit if it is not
ApplyAttr           puls      y,b,a           ; drop the option pointer and get the table pointer back
                    lda       <fdesc+FD.ATT,u ; get the attribute byte
                    eora      <onOrOff        ; invert it if turning the attribute off
                    ora       -$01,y          ; set the bit of this option
                    eora      <onOrOff        ; invert it back so the bit is cleared if turning off
                    sta       <fdesc+FD.ATT,u ; keep the new attribute byte
                    clrb                      ; no error
                    rts                       ; return

SetShowFlag         eorb      <onOrOff        ; a sets the show flag and dash a clears it
                    stb       <showem         ; keep the show flag
                    clrb                      ; no error
                    puls      pc,y,b,a        ; drop the option pointer and return

OptErr              coma                      ; report an unknown option or the end of the options
                    puls      pc,y,x          ; get the pointers back and return

AttrTypeError       pshs      b,cc            ; save the error code and carry
                    lda       <fpath          ; close this path
                    os9       I$Close         ; close the file
                    puls      b,cc            ; get the error code and carry back
                    os9       F$Exit          ; exit with the error
                    use       rbfguard.asm    ; the shared RequireRBF check that the path is on a disk
                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
