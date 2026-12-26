********************************************************************
* Deldir - Delete a directory
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   3      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*   4      2003/01/14  Boisy G. Pitre
* Updated to add -e instead of e to dir.
*
*          2003/06/21  Boisy G. Pitre
* Optimized for size.
*
*   5      2026/11/08
* Enumerate with SS.ReadDir; only RBF needs ATTR before directory deletion.

                    nam       Deldir
                    ttl       Delete a directory

* disassembled 98/09/10 23:18:11 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile
                    use       readdir.d       ; the layout of an SS.ReadDir entry
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       5               ; edition number

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area
parmptr             rmb       2               ; the name being worked on in the command line
fpath               rmb       1               ; the path to the file or directory
what2do             rmb       1               ; the last answer where 1 is delete and 2 is list and 4 is yes
stats               rmb       32              ; the path options of the directory
spare1              rmb       4               ; not used
spare2              rmb       4               ; not used
entryname           rmb       10              ; the name of the entry to delete which runs on through the next three
entryname2          rmb       6               ; more of the entry name
entryname3          rmb       15              ; more of the entry name
entryname4          rmb       1               ; the last byte of the entry name
isdir               rmb       1               ; nonzero when the path is a directory
spare3              rmb       1               ; not used
namelen             rmb       2               ; the length of the last name in the path plus one
entrylen            rmb       2               ; the length of the entry name plus its carriage return
buffer              rmb       336             ; the answer typed or the parameters for dir and attr
size                equ       .               ; the size of the data area

name                fcs       /Deldir/        ; module name
                    fcb       edition         ; edition number

start               bsr       OpenPath        ; open the next file or directory named
                    bcs       OpenErr         ; exit with the error if that failed
                    bsr       IsDirectory     ; is it a directory
                    bcc       CloseAndDelete  ; no so there is nothing to empty first
                    lbsr      PromptUser      ; ask what to do with the directory
                    bcs       OpenErr         ; exit if the answer was to quit
                    lbsr      DeleteContents  ; delete everything in the directory
                    bcs       OpenErr         ; exit with the error if that failed
                    lbsr      ClearDirAttr    ; make the directory a file if the disk needs that
                    bcs       OpenErr         ; exit with the error if that failed
CloseAndDelete      lda       <fpath          ; get the path number
                    os9       I$Close         ; close the file or empty directory
                    bcs       Exit            ; exit with the error if that failed
                    ldx       <parmptr        ; point at its name
                    os9       I$Delete        ; delete it and move past its name
                    bcs       Exit            ; exit with the error if that failed
                    lda       ,x              ; get the next character of the command line
                    cmpa      #C$CR           ; is it the end of the line
                    bne       start           ; do the next name if not
                    clrb                      ; no error
                    bra       Exit            ; and finish

OpenErr             pshs      b               ; save the error code
                    lda       <fpath          ; get the path number
                    os9       I$Close         ; close the path
                    puls      b               ; recover the error code
                    orcc      #Carry          ; flag the error
Exit                os9       F$Exit          ; exit with the error code


OpenPath            clr       <isdir          ; not known to be a directory yet
                    stx       <parmptr        ; save where the name starts
                    lda       #READ.+WRITE.   ; try it as a file first
                    os9       I$Open          ; open the file
                    bcs       TryDirectory    ; it may be a directory if that failed
                    sta       <fpath          ; save the path number
                    bra       OpenOk          ; a file needs nothing more

TryDirectory        ldx       <parmptr        ; point at the name again
                    lda       #DIR.+READ.     ; try it as a directory
                    os9       I$Open          ; open the directory
                    bcs       OpenDone        ; return the error if that failed too
                    sta       <fpath          ; save the path number
                    lda       #DIR.           ; get a nonzero value
                    sta       <isdir          ; note that it is a directory
PathNameLoop        ldx       <parmptr        ; point at what is left of the pathlist
                    os9       F$PrsNam        ; find the end of its first name
                    clra                      ; make the length a word
                    incb                      ; count the character after the name too
                    std       <namelen        ; save the length plus one
                    lda       ,y              ; get the character after the name
                    cmpa      #PDELIM         ; is there more of the pathlist
                    bne       OpenOk          ; this is the last name if not
                    lda       #C$CR           ; get a carriage return
                    sta       ,y+             ; end the name there and move past it
                    lda       #READ.          ; change the data directory
                    ldx       <parmptr        ; point at the name
                    os9       I$ChgDir        ; move into that directory
                    bcs       OpenDone        ; return the error if that failed
                    sty       <parmptr        ; carry on from the next name
                    bra       PathNameLoop    ; do the next name in the pathlist

OpenOk              clr       <what2do        ; no answer yet and this clears the carry
OpenDone            rts                       ; return

* tell a file from a directory by how it opened, not by its path options
IsDirectory         clrb                      ; clear the carry for a file
                    tst       <isdir          ; is it a directory
                    beq       IsDirDone       ; return with the carry clear if not
                    orcc      #Carry          ; set the carry for a directory
IsDirDone           rts                       ; return

Prompt              fcb       C$LF            ; start on a new line
                    fcc       "Deleting directory file. " ; the first line of the question
                    fcb       C$LF            ; end the first line
                    fcc       "List directory, delete directory, or quit ? (l/d/q) " ; the second line of the question
PromptL             equ       *-Prompt        ; the length of the question

Cont                fcb       C$LF            ; start on a new line
                    fcc       "Continue? (y/n) " ; the question after the listing
ContL               equ       *-Cont          ; the length of the question

PromptUser                                    ; ask what to do with the directory
                    tstb                      ; B is zero here as IsDirectory cleared it
                    bne       PromptDone      ; return if it is not
                    lda       #$01            ; to standard output
                    leax      <Prompt,pcr     ; point at the question
                    ldy       #PromptL        ; get its length
                    os9       I$WritLn        ; print it
                    bcs       PromptDone      ; return the error if that failed
                    bsr       ReadKey         ; get the answer
                    bcs       PromptDone      ; return the error if it was to quit
                    ldb       <what2do        ; get the answer
                    cmpb      #$01            ; was it to delete
                    bne       ListFirst       ; list the directory first if not
                    clrb                      ; no error
                    bra       PromptDone      ; return to delete the directory

ListFirst           bsr       ListDir         ; list the directory
                    bcs       PromptDone      ; return the error if that failed
                    leax      <Cont,pcr       ; point at the second question
                    ldy       #ContL          ; get its length
                    lda       #$01            ; to standard output
                    os9       I$WritLn        ; ask whether to continue
                    bcs       PromptDone      ; return the error if that failed
                    bsr       ReadKey         ; get the answer
PromptDone          rts                       ; return

DIR                 fcc       "DIR"           ; the command that lists a directory
                    fcb       C$CR            ; the end of its name
DIROPTS             fcc       "-E "           ; the option for a full listing
DIROPTL             equ       *-DIROPTS       ; the length of the option
ListDir             pshs      u               ; save the data area pointer
                    leau      <buffer,u       ; build the parameters in the buffer
                    pshs      u               ; save where they start
                    ldb       #DIROPTL        ; get the length of the option
                    leax      <DIROPTS,pcr    ; point at the option
                    lbsr      CopyChars       ; copy it to the buffer
                    ldx       <parmptr        ; point at the directory name
                    ldd       <namelen        ; get its length plus one
                    decb                      ; take off the one
                    lbsr      CopyChars       ; copy the name after the option
                    lda       #C$CR           ; get a carriage return
                    sta       ,u+             ; end the parameters with it
                    tfr       u,d             ; get the end of the parameters
                    subd      ,s              ; take off the start
                    tfr       d,y             ; to give their length in Y
                    puls      u               ; point U at the parameters
                    leax      <DIR,pcr        ; point at the command name
                    lda       #Prgrm+Objct    ; it is a 6809 program
                    clrb                      ; it needs no extra memory
                    os9       F$Fork          ; run dir
                    puls      u               ; recover the data area pointer
                    bcs       PromptDone      ; return the error if that failed
                    os9       F$Wait          ; wait for the listing to finish
                    rts                       ; return

ReadKey             leax      <buffer,u       ; point at the buffer
                    ldy       #80             ; most it may take
                    clra                      ; from standard input
                    os9       I$ReadLn        ; read the answer
                    bcs       ReadKeyDone     ; return the error if that failed
SkipSpaceLoop       lda       ,x+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpaceLoop   ; skip it if so
                    anda      #$DF            ; make the letter upper case
                    cmpa      #'Y             ; is it yes
                    beq       GotYes          ; branch if so
                    cmpa      #'L             ; is it list
                    beq       GotList         ; branch if so
                    cmpa      #'D             ; is it delete
                    beq       GotDelete       ; branch if so
                    bra       GotQuit         ; anything else means quit

GotDelete           ldb       #$01            ; the value for delete
                    bra       SaveAnswer      ; save it

GotList             ldb       #$02            ; the value for list
                    bra       SaveAnswer      ; save it

GotYes              ldb       #$04            ; the value for yes
SaveAnswer          stb       <what2do        ; save the answer
                    clrb                      ; no error
*         bra   ReadKeyDone
                    rts                       ; return

GotQuit             ldb       #$01            ; quitting is error 1
                    orcc      #Carry          ; flag the error
ReadKeyDone         rts                       ; return

DelDir              fcc       "DELDIR"        ; this command run again for each entry
                    fcb       C$CR            ; the end of its name

DotDot              fcc       ".."            ; the parent directory
                    fcb       C$CR            ; the end of its name

DeleteContents      ldb       <what2do        ; get the last answer
                    bitb      #$05            ; was it delete or yes
                    beq       NotConfirmed    ; stop if it was neither
                    lda       <fpath          ; get the path to the directory
                    pshs      u               ; save the data area pointer
                    ldu       #0              ; start at the first entry as SS.ReadDir leaves out the dot entries
                    ldx       #$0000          ; the high word of the position is zero too
                    os9       I$Seek          ; go to the start of the directory
                    puls      u               ; recover the data area pointer
                    bcs       ContentsDone    ; return the error if that failed
DeleteEntryLoop     bsr       ReadEntry       ; get the name of the next entry
                    bcs       CheckDirEnd     ; stop if there is none
                    ldx       <parmptr        ; point at the directory name
                    lda       #READ.          ; change the data directory
                    os9       I$ChgDir        ; move into the directory being emptied
                    bcs       ContentsDone    ; return the error if that failed
                    ldy       <entrylen       ; get the length of the parameters
                    clrb                      ; it needs no extra memory
                    lda       #Prgrm+Objct    ; it is a 6809 program
                    pshs      u               ; save the data area pointer
                    leau      <entryname,u    ; the entry name is the parameters
                    leax      <DelDir,pcr     ; point at the command name
                    os9       F$Fork          ; run deldir on the entry
                    puls      u               ; recover the data area pointer
                    bcs       ContentsDone    ; return the error if that failed
                    os9       F$Wait          ; wait for it to finish
                    bcs       ContentsDone    ; return the error if that failed
                    tstb                      ; did the child fail to delete the entry
                    bne       ChildError      ; pass its error on if so
                    leax      <DotDot,pcr     ; point at the name of the parent directory
                    lda       #READ.          ; change the data directory
                    os9       I$ChgDir        ; move back out of the directory
                    bcc       DeleteEntryLoop ; do the next entry
CheckDirEnd         cmpb      #E$EOF          ; is it just the end of the directory
                    bne       ChildError      ; return any other error
                    clrb                      ; no error as the directory is empty
                    rts                       ; return

*         bra   ContentsDone
NotConfirmed        ldb       #$01            ; not confirmed is error 1
ChildError          orcc      #Carry          ; flag the error
ContentsDone        rts                       ; return

ReadEntry           lda       <fpath          ; get the path to the directory
                    leax      <entryname,u    ; point at the entry name buffer
                    ldy       #RD.NameSize    ; ask for the name part of the entry only
                    ldb       #SS.ReadDir     ; to read the next directory entry
                    os9       I$GetStt        ; read it
                    bcs       ReadEntryDone   ; return the error or the end of the directory
                    lda       ,x              ; get the first character of the name
                    beq       ReadEntry       ; skip an entry with no name
                    os9       F$PrsNam        ; find the end of the name
                    lda       -$01,y          ; get its last character
                    anda      #$7F            ; clear the high bit that marks it
                    sta       -$01,y          ; put it back
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the name with it
                    clra                      ; make the length a word
                    incb                      ; count the carriage return too
                    std       <entrylen       ; save the length of the parameters
ReadEntryDone       rts                       ; return

ATTR                fcc       "ATTR"          ; the command that changes attributes
                    fcb       C$CR            ; the end of its name

ATTROPTS            fcc       " -d"           ; the option that clears the directory attribute
                    fcb       C$CR            ; the end of the parameters
ATTROPTL            equ       *-ATTROPTS      ; the length of the option and carriage return

* RBF only deletes a directory once its directory attribute is cleared
* other file managers (pcf is one) check and remove directories themselves
ClearDirAttr        lda       <fpath          ; get the path to the directory
                    ldb       #SS.Opt         ; to read the path options
                    leax      stats,u         ; point at the options buffer
                    os9       I$GetStt        ; read the path options
                    bcs       AttrReturn      ; return the error if that failed
                    lda       stats,u         ; get the device type
                    cmpa      #DT.RBF         ; is it an RBF disk
                    beq       RBFAttr         ; clear the directory attribute if so
                    clrb                      ; no error and nothing to do
AttrReturn          rts                       ; return

RBFAttr             pshs      u               ; save the data area pointer
                    leau      <buffer,u       ; build the parameters in the buffer
                    pshs      u               ; save where they start
                    ldd       <namelen        ; get the length of the directory name plus one
                    decb                      ; take off the one
                    ldx       <parmptr        ; point at the directory name
                    bsr       CopyChars       ; copy it to the buffer
                    leax      <ATTROPTS,pcr   ; point at the option
                    ldb       #ATTROPTL       ; get its length with the carriage return
                    bsr       CopyChars       ; copy it after the name
                    tfr       u,d             ; get the end of the parameters
                    subd      ,s              ; take off the start
                    tfr       d,y             ; to give their length in Y
                    puls      u               ; point U at the parameters
                    leax      <ATTR,pcr       ; point at the command name
                    clrb                      ; it needs no extra memory
                    lda       #Prgrm+Objct    ; it is a 6809 program
                    os9       F$Fork          ; run attr
                    bcs       AttrDone        ; return the error if that failed
                    os9       F$Wait          ; wait for it to finish
                    bcs       AttrDone        ; return the error if that failed
                    tstb                      ; did attr report an error
                    beq       AttrDone        ; return if not
                    orcc      #Carry          ; flag the error
AttrDone            puls      u               ; recover the data area pointer
                    rts                       ; return

CopyChars           decb                      ; count off a character
                    lda       ,x+             ; get the next one
                    sta       ,u+             ; copy it
                    tstb                      ; any left to copy
                    bne       CopyChars       ; loop until all are copied
                    rts                       ; return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source

