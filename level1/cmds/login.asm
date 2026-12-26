********************************************************************
* Login - Timeshare login utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   7      ????/??/??
* Beginning of history
*
*   8      1982/12/02  WGP
* Conditionals added for LI, LII assembly
*
*   9      1982/12/03  KKK
* Optimized MOTD code for LI
*
*  16      ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*  17      1999/05/11  Boisy G. Pitre
* Fixed for years 1900-2155.
*
*  18      2002/07/20  Boisy G. Pitre
* Changed icpt routine rts to rti, put in conditionals for Level One
* not to execute the os9 F$SUser command.
*
*  19      2010/01/29  Boisy G. Pitre
* Changed icpt routine to honor the S$HUP signal and exit

                    nam       Login
                    ttl       Timeshare login utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       19

                    mod       eom,name,tylg,atrv,start,size ; module header

NUMTRIES            set       3               ; the number of tries before login gives up

MAXTRY              set       3               ; not used
LINSIZ              set       80              ; the longest line of input
normal              equ       0               ; not used
small               equ       1               ; not used
Screen              equ       normal          ; not used
PSWBSZ              equ       128             ; the longest record in the password file
C$PWDL              set       C$COMA          ; the character between the fields of a record

                    org       0               ; the data area

* the data area
narrow              rmb       1               ; not used, once a flag for a narrow screen
passpath            rmb       1               ; the path to the password file
motdpath            rmb       1               ; the path to the message of the day, or zero if there is none
retries             rmb       1               ; the number of tries left
procid              rmb       1               ; the process ID of this program
priority            rmb       1               ; the priority of the user
passline            rmb       2               ; the next field of the password file record
rdbufptr            rmb       2               ; the next part of the input line
buffnext            rmb       2               ; the next free position in the output line
convbyte            rmb       1               ; not zero once a digit has been shown
timebuff            rmb       5               ; the time, whose sixth byte goes into linebuff
linebuff            rmb       PSWBSZ          ; the record from the password file
readbuff            rmb       LINSIZ          ; the line typed by the user
outbuf              rmb       LINSIZ          ; the output line
popts               rmb       PD.OPT          ; the options of the terminal
stack               rmb       251             ; room for the stack
size                equ       .               ; the size of the data area

* the module name and edition
name                fcs       /Login/         ; the module name
                    fcb       edition         ; the edition number

initmod             fcs       "init"          ; the name of the system configuration module

* the password file has one line for each user, with these fields
* between commas. The user name, the password, the user ID from 0 to
* 65535, the priority from 1 to 255, the execution directory, the data
* directory, and the command to run with its parameters. The user ID
* can also be a group and a user with a full stop between them
                    pag                       ; start a new page in the listing

* the file names and the messages
passfile            fcc       "SYS/PASSWORD"  ; the name of the password file
                    fcb       C$CR            ; end the name
UName               fcb       C$LF            ; start on a new line
                    fcc       "User name?: "  ; asks for the user name
UNameLen            equ       *-UName         ; the length of the question

Who                 fcc       "Who?"          ; shown when the user name is not known
                    fcb       C$CR            ; end the message

Pass                fcc       "Password: "    ; asks for the password
PassLen             equ       *-Pass          ; the length of the question
nvPass              fcc       "Invalid password." ; shown when the password is wrong
                    fcb       C$CR            ; end the message

ProcNum             fcb       C$LF            ; start on a new line
                    fcc       "Process #"     ; comes before the process number
ProcNumL            equ       *-ProcNum       ; the length of the text

lo1                 fcc       " logged on "   ; comes before the time
lo1len              equ       *-lo1           ; the length of the text

* this form for a narrow screen is not used
lo2                 fcc       " logged on "   ; comes before the time
                    fcb       C$LF            ; the time goes on a new line
lo2len              equ       *-lo2           ; the length of the text

Welcome             fcc       "Welcome!"      ; shown when the user is logged on
                    fcb       C$CR            ; end the message

DirNotFnd           fcc       "Directory not found." ; shown when a directory in the password file is missing
                    fcb       C$CR            ; end the message

* this message has no end of its own, so the next two are written with
* it
Syntax              fcb       C$LF            ; start on a new line
                    fcc       "Syntax Error in password file" ; shown when the password file record is wrong

onthe               fcc       "on the "       ; comes between the system name and the machine name
onthel              equ       *-onthe         ; the length of the text

Sorry               fcb       C$LF            ; start on a new line
                    fcc       "It's been nice communicating with you." ; shown when there are no more tries
                    fcb       C$LF            ; start a new line
                    fcc       "Better luck next time." ; the rest of that message
                    fcb       C$CR            ; end the message

MOTDStr             fcc       "SYS/MOTD"      ; the name of the message of the day file
                    fcb       C$CR            ; end the name

root                fcc       "...... "       ; five directories up, which should be the root directory

* the signal routine. End the program if the terminal has hung up and
* ignore every other signal
IcptRtn             cmpb      #S$HUP          ; has the terminal hung up
                    lbeq      Exit            ; end the program if so
                    rti                       ; go on with the program

* get the length of the text at X, which ends with a zero byte.
* Returns with the length in D. Keeps X
strlen              pshs      x               ; save the start of the text
                    ldd       #-1             ; so that the zero byte is not counted
go@                 addd      #$0001          ; count the character
                    tst       ,x+             ; is it the zero byte
                    bne       go@             ; loop until it is found
                    puls      x,pc            ; return with the length in D

                    pag                       ; start a new page in the listing

* the program entry. X points at the parameters and D holds their
* length. A user name can be given there, with the password after it.
* Level 2 first makes this process a super user, so that it can set
* any user ID later
start               pshs      y,x             ; save the parameters
                    leax      <IcptRtn,pcr    ; point at the signal routine
                    os9       F$Icpt          ; use it for every signal
                    ifgt      Level-1         ; only Level 2 changes the user ID
                    bcs       LOG01           ; branch if the signal call failed
                    ldy       #0              ; the super user ID
                    os9       F$SUser         ; become the super user
                    endc
LOG01               puls      y,x             ; get the parameters
                    lbcs      Exit            ; exit with the error if one of the calls failed
                    leay      >outbuf,u       ; point at the output line
                    sty       <buffnext       ; start with an empty line
                    leay      >readbuff,u     ; point at the input line
                    sty       <rdbufptr       ; start at its first character
                    std       ,--s            ; save the length of the parameters
                    beq       LOG04           ; branch if there are none
LOG03               lda       ,x+             ; get the next character
                    sta       ,y+             ; copy it to the input line
                    cmpa      #C$CR           ; is it the end of the line
                    bne       LOG03           ; loop until it is

* go to the root directory and open the password file. The path is
* relative, so this works on any device
LOG04               lda       #READ.          ; open the directory for reading
                    leax      >root,pcr       ; point at the path to the root directory
                    os9       I$ChgDir        ; go to the root directory
                    lda       #READ.          ; open the file for reading
                    leax      >passfile,pcr   ; point at the name of the password file
                    os9       I$Open          ; open the password file
                    lbcs      Exit            ; exit with the error if that failed
                    sta       <passpath       ; save the path number
                    lda       #NUMTRIES       ; the number of tries
                    sta       <retries        ; save it
                    ldd       ,s++            ; are there any parameters
                    beq       LOG05           ; branch if not
                    ldx       <rdbufptr       ; point at the input line
                    lda       ,x              ; get its first character
                    cmpa      #C$CR           ; is the line empty
                    bne       LOG15           ; branch if not to try that name first
* show the system name, the machine name and the time. The two names
* come from the Init module, which is never unlinked
LOG05               leax      initmod,pcr     ; point at the module name
                    clra                      ; any module type will do
                    pshs      u               ; save the start of the data area
                    os9       F$Link          ; find the Init module
                    tfr       u,x             ; point at the module
                    puls      u               ; point at the data area again
                    bcs       LOG10           ; leave the line out if there is no such module
                    pshs      x               ; save the start of the module
                    ldd       OSName,x        ; get the offset of the system name
                    leax      d,x             ; point at the system name
                    lbsr      strlen          ; get its length
                    tfr       d,y             ; copystr takes it from Y
                    lbsr      copystr         ; add the name to the line
                    lbsr      putspace        ; add a space
                    leax      onthe,pcr       ; point at the next text
                    ldy       #onthel         ; the length of the text
                    lbsr      copystr         ; add it to the line

                    puls      x               ; point at the Init module again
                    ldd       InstallName,x   ; get the offset of the machine name
                    leax      d,x             ; point at the machine name
                    lbsr      strlen          ; get its length
                    tfr       d,y             ; copystr takes it from Y
                    lbsr      strandtime      ; add the name and the time to the line
                    lbsr      WRITA           ; write the line

* ask for the user name, unless there are no tries left
LOG10               dec       <retries        ; one try fewer is left
                    leax      >Sorry,pcr      ; point at the message for that, which keeps the sign flag
                    lbmi      TOOB10          ; branch if there are no more tries
                    leax      >readbuff,u     ; point at the input line
                    stx       <rdbufptr       ; start again at its first character
                    leax      >UName,pcr      ; point at the question
                    ldy       #UNameLen       ; the length of the question
                    lbsr      INPLIN          ; ask for the user name
                    bcs       LOG20           ; branch if nothing could be read
LOG15               lbsr      readpassword    ; look for the name in the password file
                    bcc       LOG30           ; branch if it is there
LOG20               leax      >Who,pcr        ; point at the message for an unknown user
LOG25               lbsr      writeX          ; write the message
                    bra       LOG10           ; try again

* the user name is right, so compare the password. If the line has
* nothing after the name, compare first with an empty password and
* then ask for one. The password goes into the input line after the
* name and a comma
LOG30               lbsr      CHKNAM          ; compare the password
                    bcc       LOG40           ; branch if it is right
                    ldx       <rdbufptr       ; point at the rest of the input line
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; has the password been given already
                    bne       LOG35           ; branch if so as it is wrong
                    lda       #C$PWDL         ; the character between two fields
                    sta       ,x+             ; put it after the name
                    stx       <rdbufptr       ; the password goes after it
                    lbsr      killecho        ; turn the echo off
                    leax      >Pass,pcr       ; point at the question
                    ldy       #PassLen        ; the length of the question
                    lbsr      INPLIN          ; ask for the password
                    lbsr      setopts         ; put the terminal options back and keep the carry
                    bcs       LOG20           ; branch if nothing could be read
                    lbsr      CHKNAM          ; compare the password
                    bcc       LOG40           ; branch if it is right

* the password is wrong for this record. The same name may be in the
* file again with another password, so go on from the next record
LOG35               leax      >readbuff,u     ; point at the input line
                    stx       <rdbufptr       ; start again at its first character
                    lbsr      SEAR10          ; look for the name in the rest of the file
                    bcc       LOG30           ; branch if it is there to compare that password
                    leax      >nvPass,pcr     ; point at the message for a wrong password
                    bra       LOG25           ; write it and try again

* the user is known. Get the user ID and the priority from the record
LOG40               lda       <passpath       ; the path to the password file
                    os9       I$Close         ; close it
                    lbsr      GETNUM          ; get the user ID
                    tfr       d,y             ; F$SUser takes it from Y
                    ifgt      Level-1         ; only Level 2 changes the user ID
                    os9       F$SUser         ; become that user
                    endc
                    lbsr      GETNUM          ; get the priority
                    tsta                      ; is it more than 255
                    lbne      TOOBAD          ; branch if so as the record is wrong
                    tstb                      ; is it zero
                    lbeq      TOOBAD          ; branch if so as the record is wrong
                    stb       <priority       ; save the priority
                    os9       F$ID            ; get the process ID
                    sta       <procid         ; save it

* open the message of the day before the directory is changed. Then go
* to the two directories of the user
                    lda       #READ.          ; open the file for reading
                    leax      >MOTDStr,pcr    ; point at the name of the file
                    os9       I$Open          ; open the message of the day
                    bcc       LOG50           ; branch if it is there
                    clra                      ; there is no message
LOG50               sta       <motdpath       ; save the path number
                    lda       #EXEC.          ; change the execution directory
                    bsr       CHGDIR          ; go to the one in the record
                    lda       #READ.+WRITE.   ; change the data directory
                    bsr       CHGDIR          ; go to the one in the record

* write the process number and the time, then the welcome and the
* message of the day
                    leax      >ProcNum,pcr    ; point at the text
                    ldy       #ProcNumL       ; the length of the text
                    lbsr      copystr         ; add it to the line
                    leax      procid,u        ; point at the process ID
                    lbsr      PRTNUM          ; add it to the line
                    leax      >lo1,pcr        ; point at the text
                    ldy       #lo1len         ; the length of the text
                    bsr       strandtime      ; add it and the time to the line and write it
                    leax      >Welcome,pcr    ; point at the welcome
                    bsr       writeX          ; write it
                    lbsr      MOTD            ; show the message of the day
                    clrb                      ; no error

* find the parameters of the command. The command name is taken to end
* at the first character that comes before the digits. A full stop and
* a slash do so as well, so for a name with one of those in it the
* parameters start too early
                    ldx       <passline       ; point at the command name
                    leau      ,x              ; start looking there
LOG80               lda       ,u+             ; get the next character
                    cmpa      #'0             ; can it be part of the name
                    bcc       LOG80           ; loop until the end of the name
                    cmpa      #C$PWDL         ; is it a comma
                    beq       LOG82           ; branch if so to skip it
                    leau      -1,u            ; step back to the character
LOG82               lda       ,u+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       LOG82           ; branch if so to skip it
                    leau      -1,u            ; step back to the first parameter
                    pshs      u               ; save the start of the parameters
                    ldy       #0              ; no characters so far
LOG85               lda       ,u+             ; get the next character
                    leay      1,y             ; count it
                    cmpa      #C$CR           ; is it the end of the line
                    bne       LOG85           ; loop until it is
                    puls      u               ; point at the parameters again

* set the priority and run the command in place of this program
                    lda       <procid         ; the process ID of this program
                    ldb       <priority       ; the priority of the user
                    os9       F$SPrior        ; set the priority
                    ldd       #Objct*256      ; 6809 code of any type with its own data size
                    os9       F$Chain         ; run the command in this process
                    os9       F$PErr          ; that failed so show the error
Exit                os9       F$Exit          ; end the program

* go to the directory in the next field of the record, with the access
* mode in A. Then step to the field after it
CHGDIR              ldx       <passline       ; point at the directory name
                    os9       I$ChgDir        ; go to the directory
                    bcs       CHDERR          ; branch if that failed
                    ldx       <passline       ; point at the directory name again
CHGD10              lda       ,x+             ; get the next character
                    cmpa      #C$CR           ; is it the end of the line
                    beq       TOOBAD          ; branch if so as a field is missing
                    cmpa      #C$PWDL         ; is it the end of the field
                    bne       CHGD10          ; loop until it is
                    lda       #C$SPAC         ; a space
CHGD20              cmpa      ,x+             ; does the next field start with a space
                    beq       CHGD20          ; loop until it does not
                    leax      ,-x             ; step back to its first character
                    stx       <passline       ; save the place of the next field
                    rts                       ; return to the caller

* the ways to give up. Each one writes a message and ends without an
* error
CHDERR              leax      >DirNotFnd,pcr  ; point at the message for a missing directory
                    bra       TOOB10          ; write it and end the program

TOOBAD              leax      >Syntax,pcr     ; point at the message for a wrong record
TOOB10              bsr       writeX          ; write the message
                    clrb                      ; no error
                    os9       F$Exit          ; end the program

* write the line at X, up to its carriage return
writeX              ldy       #256            ; the most that can be written
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    rts                       ; return to the caller

* add the text at X to the line, then two spaces and the date and
* time. Y holds the length of the text. DATTIM also writes the line
strandtime          bsr       copystr         ; add the text to the line
                    lbsr      putspace        ; add a space
                    lbsr      putspace        ; add another one
                    lbra      DATTIM          ; add the time and write the line

* add the text at X to the line. Y holds its length, which can be zero
copystr             cmpy      #0              ; is there any text
                    beq       copyex          ; branch if not
                    lda       ,x+             ; get the next character
                    lbsr      puta            ; add it to the line
                    leay      -1,y            ; one character fewer to go
                    bne       copystr         ; loop until all are added
copyex              rts                       ; return to the caller

* ask the question at X, whose length is in Y, and read the answer to
* the place in rdbufptr. Returns with the carry of the read
INPLIN              bsr       copystr         ; add the question to the line
                    lbsr      writestr        ; write it without a carriage return
                    ldx       <rdbufptr       ; the place for the answer
                    ldy       #LINSIZ         ; the most to read
                    clra                      ; read from standard input
                    os9       I$ReadLn        ; read the answer
                    rts                       ; return to the caller

* turn off the echo of standard input, so that the password does not
* show. The options are read to popts, and setopts writes them again.
* The offsets here are wrong, as options start at PD.OPT and not at
* PD.FST. So the type is taken from the wrong byte, and the byte that
* is cleared is not the echo flag but one after the options that can
* be set. The echo stays on
killecho            pshs      x,b,a           ; save the registers
                    leax      >popts,u        ; point at the place for the options
                    ldb       #SS.Opt         ; the path options call
                    clra                      ; ask about standard input
                    os9       I$GetStt        ; get the options
                    bcs       notscf          ; branch if that failed
                    lda       (PD.OPT-PD.FST),x ; meant to get the device type
                    cmpa      #DT.SCF         ; is it a terminal
                    bne       notscf          ; branch if not
                    lda       (PD.EKO-PD.FST),x ; meant to get the echo flag
                    pshs      a               ; save it
                    clr       (PD.EKO-PD.FST),x ; meant to turn the echo off
                    bsr       setopts         ; write the options
                    puls      a               ; get the flag again
                    sta       (PD.EKO-PD.FST),x ; put it back in popts for the next setopts
                    puls      pc,x,b,a        ; return to the caller

* standard input is not a terminal. Mark popts so that setopts does
* nothing
notscf              lda       #$FF            ; a type that is not used
                    sta       (PD.OPT-PD.FST),x ; save it as the device type
                    puls      pc,x,b,a        ; return to the caller

* write the options in popts to standard input. Keeps the registers
* and the flags
setopts             pshs      x,b,a,cc        ; save the registers and the flags
                    leax      >popts,u        ; point at the options
                    lda       (PD.OPT-PD.FST),x ; meant to get the device type
                    cmpa      #DT.SCF         ; is it a terminal
                    bne       KILECH10        ; branch if not
                    ldb       #SS.Opt         ; the path options call
                    clra                      ; set them for standard input
                    os9       I$SetStt        ; set the options
KILECH10            puls      pc,x,b,a,cc     ; return to the caller

* look for the user name in the password file. The search starts at
* the first record, or at SEAR10 with the next one. Returns with carry
* clear when it is found, with passline at the password field and
* rdbufptr after the name. Returns with carry set at the end of the
* file
readpassword        pshs      u               ; save the start of the data area
                    lda       <passpath       ; the path to the password file
                    ldx       #0              ; the high half of the position
                    leau      ,x              ; the low half of the position
                    os9       I$Seek          ; go to the start of the file
                    puls      u               ; point at the data area again
SEAR10              lda       <passpath       ; the path to the password file
                    leax      >linebuff,u     ; point at the place for the record
                    ldy       #PSWBSZ         ; the most to read
                    os9       I$ReadLn        ; read a record
                    bcs       SEAR90          ; branch at the end of the file
                    stx       <passline       ; start at the first field of the record
                    bsr       CHKNAM          ; compare the name
                    bcs       SEAR10          ; branch if it differs to try the next record
                    stx       <passline       ; go on with the next field
SEAR90              rts                       ; return to the caller

* compare the next field of the record with the next part of the input
* line. Returns with carry set if they differ. If not, both pointers
* are moved past the field and carry is clear. Two characters are the
* same here when they differ only in bit 5. That makes small and
* capital letters equal, but also a hyphen and the carriage return
CHKNAM              ldx       <passline       ; point at the field
                    ldy       <rdbufptr       ; point at the input
CHKN10              lda       ,x+             ; get the next character of the field
                    cmpa      #C$PWDL         ; is it the end of the field
                    beq       CHKN90          ; branch if so
                    cmpa      #C$CR           ; is it the end of the record
                    beq       CHKN80          ; branch if so
                    eora      ,y+             ; get the bits that differ from the input
                    anda      #^$20           ; ignore bit 5
                    beq       CHKN10          ; loop while they are the same
CHKNER              comb                      ; report that they differ
                    rts                       ; return to the caller

CHKN80              leax      -1,x            ; step back to the end of the record
CHKN90              lda       ,y+             ; get the next character of the input
                    cmpa      #C$PWDL         ; is it a comma
                    beq       CHKN99          ; branch if so to skip it
                    cmpa      #'0             ; is there more of the name in the input
                    bcc       CHKNER          ; branch if so as they differ
                    leay      -1,y            ; step back to the character after the name
CHKN99              lda       ,y+             ; get the next character
                    cmpa      #C$SPAC         ; is it a space
                    beq       CHKN99          ; branch if so to skip it
                    leay      -1,y            ; step back to the first other character
                    sty       <rdbufptr       ; save the place in the input
                    stx       <passline       ; save the place in the record
                    clrb                      ; report that they are the same
                    rts                       ; return to the caller

* show the message of the day, one line at a time. The entry is at
* MOTD. A line that fills the buffer has no carriage return, and then
* writeX goes on into the output line
MOTD10              lbsr      writeX          ; write the line
MOTD                lda       <motdpath       ; the path to the message
                    beq       MOTD99          ; branch if there is none
                    leax      >readbuff,u     ; use the input line as the buffer
                    ldy       #LINSIZ         ; the most to read
                    os9       I$ReadLn        ; read a line
                    bcc       MOTD10          ; branch if there is one
                    lda       <motdpath       ; the path to the message
                    os9       I$Close         ; close it
MOTD99              clrb                      ; no error
                    rts                       ; return to the caller

* get the number in the next field of the record. Returns with the
* number in D and passline at the field after it. A full stop
* separates a group from a user, each up to 255, and the group then
* goes in the high byte. The stack holds the group, then the number so
* far, then the registers. Anything wrong with the number ends the
* program
GETNUM              ldx       <passline       ; point at the field
                    clra                      ; start the number at zero
                    clrb                      ; clear the low byte too
                    pshs      y,x,b,a         ; save the number and the registers
                    pshs      b               ; the group is zero
GETN10              ldb       ,x+             ; get the next character
                    cmpb      #C$PERD         ; is it a full stop
                    bne       GETN20          ; branch if not
                    tsta                      ; is the group more than 255
                    lbne      TOOBAD          ; branch if so as the record is wrong
                    ldb       2,s             ; get the number so far
                    stb       ,s              ; it is the group
                    clr       2,s             ; start the user at zero
                    bra       GETN10          ; do the next character

GETN20              subb      #'0             ; turn the character into its value
                    cmpb      #9              ; is it a digit
                    bhi       GETN90          ; branch if not as the number has ended
                    clra                      ; make the digit a word
                    ldy       #10             ; add the number so far ten times
GETN30              addd      1,s             ; add it once
                    lbcs      TOOBAD          ; branch if that is over 65535 as the record is wrong
                    leay      -1,y            ; one time fewer to go
                    bne       GETN30          ; loop until that is done
                    std       1,s             ; save the new number
                    bra       GETN10          ; do the next character

GETN90              lda       -1,x            ; get the character after the number
                    cmpa      #C$PWDL         ; is it the end of the field
                    lbne      TOOBAD          ; branch if not as the record is wrong
                    stx       <passline       ; save the place of the next field
                    lda       ,s+             ; get the group
                    beq       GETN99          ; branch if it is zero or was not given
                    tst       ,s              ; is the user more than 255
                    lbne      TOOBAD          ; branch if so as the record is wrong
                    sta       ,s              ; put the group in the high byte
GETN99              puls      pc,y,x,b,a      ; return with the number in D

* add the date and time to the line as YYYY/MM/DD HH:MM:SS and write
* it. Several routines from here on call the next instruction, or a
* label further down, and then fall into the same code again, which
* saves space
DATTIM              leax      timebuff,u      ; point at the place for the time
                    os9       F$Time          ; get the date and time
                    bsr       Y2K             ; add the date
                    bsr       putspace        ; add a space
                    bsr       DTIM50          ; add the time of day
                    bra       WRITA           ; write the line

DTIM50              bsr       PRTNUM          ; add the hour
                    bsr       putcolon        ; add a colon and the minute and then do the same for the second
putcolon            lda       #':             ; a colon
                    bra       DTIM60          ; add it and the next number

* add the year as four digits. The clock counts years from 1900
Y2K                 lda       #19             ; the century of the year 1900
                    ldb       ,x              ; get the year
CntyLp              subb      #100            ; take off a hundred years
                    bcs       GotCntry        ; branch if that was too much
                    inca                      ; count the century
                    bra       CntyLp          ; take off another hundred

GotCntry            addb      #100            ; put the last hundred back
                    stb       ,x              ; save the year in the century
                    tfr       a,b             ; get the century
PrCnty              bsr       PRTN05          ; add the century
                    bsr       PRTNUM          ; add the year
                    bsr       Slash           ; add a slash and the month and then do the same for the day
Slash               lda       #'/             ; a slash
DTIM60              bsr       puta            ; add the separator and fall into the next number

* add the byte at X to the line as two or three digits. X is moved
* past it. The entry PRTN05 takes the number from B
PRTNUM              ldb       ,x+             ; get the number
PRTN05              lda       #'0-1           ; one below the digit 0
                    clr       <convbyte       ; no digit has been shown yet
PRTN10              inca                      ; count the hundreds
                    subb      #100            ; take off a hundred
                    bcc       PRTN10          ; loop until that is too much
                    bsr       ZERSUP          ; add the digit unless it is zero
                    lda       #'9+1           ; one above the digit 9
PRNT20              deca                      ; count the tens down from ten
                    addb      #10             ; put ten back
                    bcc       PRNT20          ; loop until the number is not negative
                    bsr       puta            ; add the digit
                    tfr       b,a             ; get what is left
                    adda      #'0             ; make it a digit
                    bra       puta            ; add it and return

* add the digit in A to the line, but not if it is a leading zero
ZERSUP              inc       <convbyte       ; assume that it is shown
                    cmpa      #'0             ; is it zero
                    bne       puta            ; branch if not to show it
                    dec       <convbyte       ; no digit has been shown after all
                    bne       puta            ; branch if one was shown before
                    rts                       ; return to the caller

* add a space to the line, or at puta the character in A. Keeps X
putspace            lda       #C$SPAC         ; a space
puta                pshs      x               ; save X for the caller
                    ldx       <buffnext       ; the next free position in the line
                    sta       ,x+             ; add the character
                    stx       <buffnext       ; move the position on
                    puls      pc,x            ; return to the caller

* end the line with a carriage return and write it. The entry writestr
* writes it as it is. Both start a new line and keep the registers
WRITA               pshs      a               ; save A for the caller
                    lda       #C$CR           ; a carriage return
                    bsr       puta            ; end the line
                    puls      a               ; get A again
writestr            pshs      y,x,b,a         ; save the registers
                    leax      >outbuf,u       ; point at the start of the line
                    ldd       <buffnext       ; the end of the line
                    stx       <buffnext       ; start again with an empty line
                    subd      <buffnext       ; get the length of the line
                    tfr       d,y             ; the number of characters to write
                    lda       #1              ; write to standard output
                    os9       I$WritLn        ; write the line
                    puls      pc,y,x,b,a      ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
