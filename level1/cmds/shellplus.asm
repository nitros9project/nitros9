********************************************************************
* Shellplus - Enhanced shell for NitrOS-9
*
* Modified by L. Curtis Boyle from original 2.2 disassembly
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  21      ????/??/??
* Original Tandy/Microware version.
*
*  22/2    ????/??/??
* History and numerous features added.
*
*  23      2010/01/19  Boisy G. Pitre
* Added code to honor S$HUP signal and exit when received to support
* networking.

                    nam       Shell
                    ttl       Enhanced shell for NitrOS-9

* Disassembled 93/04/15 14:58:18 by Disasm v1.6 (C) 1988 by RML
* Signals: Signals 2 & 3 are assigned new keys to handle forward/backward
* command history. Signal $B (11) is the signal sent out on a key being ready
* for normal command processing

                    ifp1
                    use       defsfile
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       23

                    mod       eom,name,tylg,atrv,start,size ; module header

savedstdin          rmb       1               ; saved duplicate of standard input to restore after redirection
savedstdout         rmb       1               ; saved duplicate of standard output to restore after redirection
savedstderr         rmb       1               ; saved duplicate of standard error to restore after redirection
datapages           rmb       1               ; number of 256 byte pages of data memory for the forked module
cmdname             rmb       2               ; pointer to the name of the module or script to run
paramsize           rmb       2               ; size of the parameters for the current command group
paramptr            rmb       2               ; pointer to the parameters of the current command group
progdatasize        rmb       2               ; data area size of the module run by a runtime language
cmdchar             rmb       1               ; first character that was not a keyword
groupdepth          rmb       1               ; nesting depth of parenthesised command groups
lastsignal          rmb       1               ; signal caught by the intercept routine and not yet handled
scriptmode          rmb       1               ; extra open mode bits for a script file
filemodname         rmb       2               ; pointer to the module name read from a file header
workpath            rmb       1               ; path number of the file or directory being worked on
killparent          rmb       1               ; set by Z= to kill the parent process
allowzero           rmb       1               ; set when a parsed number may be zero
numcompare          rmb       1               ; set when IF compares numbers rather than strings
leftlength          rmb       1               ; length of the left IF operand
rightlength         rmb       1               ; length of the right IF operand
immortalshell       rmb       1               ; nonzero for an immortal shell
* PreParseLine clears only the 24 bytes from savedstdin to rightlength
closemode           rmb       1               ; how the standard paths are closed or restored
lastpath            rmb       2               ; last standard path number to close or restore
logenabled          rmb       1               ; shell logging on when nonzero
noprompt            rmb       1               ; prompting off when nonzero
echoon              rmb       1               ; echo input lines when nonzero
noexpand            rmb       1               ; variable expansion off when nonzero
exitonerror         rmb       1               ; kill the shell on an error when nonzero
priorityproc        rmb       1               ; process number for SETPR
forkpriority        rmb       1               ; priority for the forked process or zero to inherit
spare23             rmb       2               ; not used
stacktop            rmb       2               ; stack pointer to restore after an error
dataptr             rmb       1               ; start of the data area to restore after an error
spare28             rmb       1               ; not used
pwdmode             rmb       1               ; open mode for the directories walked by PWD or PXD
pwdptr              rmb       2               ; start of the pathname being built by PWD
dirlsn              rmb       2               ; sector of the directory being named
dirlsnlow           rmb       1               ; low byte of the directory sector
parentlsn           rmb       1               ; sector of the parent directory
parentlsnmid        rmb       1               ; middle byte of the parent directory sector
parentlsnlow        rmb       1               ; low byte of the parent directory sector
childlsn            rmb       2               ; sector of the directory to find in its parent
childlsnlow         rmb       3               ; low byte of the sector to find in the parent
pwdvalid            rmb       1               ; nonzero when the cached data directory name is valid
pxdvalid            rmb       1               ; nonzero when the cached execution directory name is valid
pwdcache            rmb       1               ; pointer to the cached data directory name
pwdcachelow         rmb       1               ; low byte of the cached data directory name pointer
pxdcache            rmb       2               ; pointer to the cached execution directory name
pwdquiet            rmb       1               ; nonzero to build the directory name without printing it
pwdbufstart         rmb       2               ; start of the PWD buffer to stop an overflow
pathptr             rmb       2               ; pointer to the pathname being opened
* shell prompt flag
cwdshown            rmb       1               ; prompt already holds the current directory
ifstate             rmb       1               ; IF result zero true one ELSE two false
iflevel             rmb       1               ; depth of nested IF lines being skipped
seekinglabel        rmb       1               ; nonzero while GOTO looks for its label
onerrgoto           rmb       1               ; nonzero when ONERR GOTO is set
lasterror           rmb       1               ; last error code for the %* variable
nextptr             rmb       2               ; pointer to resume parsing at
messageptr          rmb       2               ; pointer to the message for a wildcard error
messagesize         rmb       2               ; size of the message for a wildcard error
createattr          rmb       1               ; attributes for a file created by redirection
haspathname         rmb       1               ; nonzero when the wildcard has a pathname
wildstack           rmb       2               ; stack pointer saved during wildcard expansion
expandsize          rmb       2               ; bytes in the expanded line buffer
filespec            rmb       2               ; pointer to the wildcard file specification
expandpos           rmb       2               ; next free position in the expanded line buffer
onerrend            rmb       2               ; pointer to the end of the ONERR GOTO label
userid              rmb       2               ; user number from F$ID
forcelog            rmb       1               ; log the line even with logging off
nowait              rmb       1               ; nonzero when there is no child to wait for
indevtype           rmb       1               ; device type of standard input zero for SCF
ifoperator          rmb       1               ; IF comparison bits one equal two less four greater
datamodule          rmb       1               ; links held on a data module being run
datamodname         rmb       2               ; pointer to the name of the data module
interceptptr        rmb       2               ; pointer to the intercept routine memory
scriptpos           rmb       2               ; next line in the linked script module
scriptmod           rmb       2               ; header of the linked script module
scriptend           rmb       2               ; end of the text in the linked script module
scriptlinked        rmb       1               ; nonzero when M= has linked a script module
initdone            rmb       1               ; nonzero once the startup parameters are done
devnamebuf          rmb       1               ; slash in front of the standard input device name
devnametext         rmb       71              ; standard input device name
pwddevname          rmb       20              ; device name for the start of a PWD pathname
pwddevnametail      rmb       13              ; rest of the PWD device name buffer
modheader           rmb       13              ; first bytes of a file to see if it is a module
modname             rmb       5               ; module name read from the file
sparee8             rmb       3               ; part of the module name buffer
spareeb             rmb       4               ; part of the module name buffer
rangechar           rmb       10              ; wildcard range character being tried
sparef9             rmb       6               ; part of the module name buffer
chainstack          rmb       37              ; stack top for F$Chain
linebuf             rmb       81              ; input line and general work buffer
operand2            rmb       119             ; second half of the line buffer for the right IF operand
procnumtext         rmb       2               ; last two digits of the process number in ASCII
spare1ee            rmb       1               ; not used
twodigits           rmb       2               ; two ASCII digits from a byte conversion
* shell prompt parsing flags
pidshown            rmb       1               ; prompt already holds the process number
devshown            rmb       1               ; prompt already holds the standard output device
inquotes            rmb       1               ; inside quotes in the prompt string
dateshown           rmb       1               ; prompt already holds the date
timeshown           rmb       1               ; prompt already holds the time
timeread            rmb       1               ; date and time already read for this prompt
promptsize          rmb       2               ; size of the expanded prompt
promptstr           rmb       25              ; prompt string as set by P=
promptlf            rmb       1               ; line feed in front of the expanded prompt
prompttext          rmb       199             ; expanded prompt
timepacket          rmb       6               ; date and time packet from F$Time
datetext            rmb       8               ; date as text
datesep             rmb       1               ; end of the date then a space before the time
timetext            rmb       9               ; time as text ending with a carriage return
pwdbuf              rmb       131             ; data directory pathname built by PWD
pxdbuf              rmb       131             ; execution directory pathname built by PXD
pwdentry            rmb       29              ; directory entry read by PWD
pwdentrylsn         rmb       2               ; file descriptor sector of that entry
pwdlsnlow           rmb       1               ; low byte of that sector
interceptarea       rmb       400             ; intercept memory reused to build parameters
uservars            rmb       810             ; user shell variables 0 to 9 of 81 bytes each
subvars             rmb       810             ; shellsub variables 0 to 9 of 81 bytes each
gotolabel           rmb       80              ; label that GOTO is looking for
onerrlabel          rmb       81              ; label for ONERR GOTO
direntry            rmb       32              ; directory entry read for wildcards
logpathname         rmb       32              ; shell log pathname opened for append
execpaths           rmb       400             ; PATH= directories each ending with a carriage return
expandbuf           rmb       2048            ; line after wildcard expansion 2048 bytes
* this block is a work buffer shared by several functions
workbuf             rmb       80              ; line and process descriptor work buffer
leftnumend          rmb       1               ; end of the left IF number
rightnumber         rmb       80              ; right IF number padded with zeros
rightnumend         rmb       238             ; end of the right IF number
workbufend          rmb       10              ; end of the line work buffer
historyend          rmb       2               ; end of the history buffers
historynext         rmb       2               ; where the next history line goes
historystart        rmb       2               ; oldest history line
historycount        rmb       1               ; number of lines in the history
historyline         rmb       1               ; number of the history line being recalled
savedquit           rmb       1               ; original keyboard quit character
savedintr           rmb       1               ; original keyboard interrupt character
spare1810           rmb       1               ; not used
savednulls          rmb       1               ; original end of line null count
keysaltered         rmb       1               ; nonzero when the path options must be restored
historyptr          rmb       2               ; pointer to the history line being recalled
historybuf          rmb       808             ; history line copies
stackarea           rmb       963             ; stack space
size                equ       .               ; size of the data area
name                equ       *               ; start of the module name
ShellName           fcs       /Shell/         ; module name
                    fcb       edition         ; edition number
LanguageTable       fcb       Prgrm+PCode     ; PascalS runs compiled Pascal modules
                    fcs       'PascalS'       ; Pascal runtime
                    fcb       Sbrtn+CblCode   ; RunC runs C intermediate code modules
                    fcs       'RunC'          ; C runtime
                    fcb       Sbrtn+ICode     ; RunB runs Basic09 intermediate code
RunBName            fcs       'RunB'          ; Basic09 runtime
                    fcb       $00,$00,$00,$00,$00,$00,$00,$00,$00 ; end of the table and room for more
Banner              fcb       C$LF            ; line feed in front of the banner
                    fcc       'Shell+ v2.2a ' ; banner text
NulByte             fcb       $00             ; null byte also ends the banner
DefaultPrompt       fcc       '{@|#}$:                 ' ; default prompt with device number and directory
LogStartText        fcc       '+++START+++'   ; marks the start of a session in the log
                    fcb       C$CR            ; end of the line
LogEndText          fcc       '+++END+++'     ; marks the end of a session in the log
                    fcb       C$CR            ; end of the line
* intercept routine
SignalIntercept     stb       <lastsignal     ; remember the signal for the main loop
* added by Boisy Pitre for hang up
* note: we exit even if the shell is immortal
                    cmpb      #S$HUP          ; hang up signal
                    lbeq      exit            ; exit even if the shell is immortal
* end of the hang up addition by Boisy Pitre
                    rti                       ; return to the interrupted code

start               leas      -5,s            ; reserve five bytes of scratch on the stack
                    pshs      y,x,d           ; save the parameter area pointers and size
                    leax      >historybuf,u   ; point at the history buffer area
                    stx       >historynext,u  ; the next history entry goes at its start
                    stx       >historystart,u ; and so does the oldest entry
                    leax      >stackarea-historybuf,x ; step to the end of the history area
                    stx       >historyend,u   ; save the end of the history area
                    clr       >keysaltered,u  ; no path options to restore yet
                    clr       >historyline,u  ; no current history line
                    clr       >historycount,u ; the history buffer is empty
                    ldx       2,s             ; reload the parameter pointer though it is not used here
                    ldb       #$FF            ; clear the first 255 bytes of the data area
                    lbsr      ClearMem        ; clear them
                    sts       <stacktop       ; remember the stack pointer for error recovery
                    stu       <dataptr        ; remember the data area pointer
                    leax      >interceptarea,u ; point at the intercept routine memory
                    stx       <interceptptr   ; save it
                    leax      <SignalIntercept,pc ; point at the signal intercept routine
                    os9       F$Icpt          ; install it
                    lbsr      GetIDs          ; make the two digit process number string
                    lbsr      MakeLogName     ; make the shell logging pathname
                    leax      <DefaultPrompt,pc ; point at the default prompt string
                    lbsr      CmdPEq          ; make it the shell prompt
                    leax      >uservars,u     ; point at the shell variables
                    ldd       #C$CR*256+20    ; a carriage return blanks each of the 20 variables
BlankVarsLoop       sta       ,x              ; blank this variable
                    leax      <81,x           ; move to the next variable
                    decb                      ; count it
                    bne       BlankVarsLoop   ; branch until the user and shellsub variables are all blank
                    sta       >execpaths,u    ; empty the PATH= list
                    sta       >execpaths+1,u  ; with a second carriage return
                    puls      x,d             ; recover the parameter pointer and size
                    std       <paramsize      ; save the parameter size
                    beq       SetupInput      ; branch if there are no parameters
                    lbsr      PreParseLine    ; run the parameters as a command line
                    lbcs      ExitOrRestart   ; branch if that failed
                    tst       <cmdchar        ; did the parameters run a command
                    lbne      ExitNoError     ; branch if so as the shell has done its job
SetupInput          lbsr      GetInputType    ; find out what kind of device standard input is
                    inc       <initdone       ; flag that the shell has started
                    lds       ,s++            ; parameters are done so take the stack to the top of memory
                    sts       <stacktop       ; save the top of the stack
                    stu       <dataptr        ; save the data area pointer
ShowBanner          leax      >Banner,pc      ; point at the Shell+ banner
                    tst       <noprompt       ; is prompting turned off
                    bne       LogStart        ; branch if so
                    ldy       #NulByte-Banner ; length of the banner
                    lda       #$01            ; to standard output
                    os9       I$Write         ; write the banner
                    lbcs      ShellExit       ; branch to exit if that failed
                    bsr       MakeDateTime    ; make the date and time strings
                    lbsr      WriteStdErr     ; write them to standard error
                    lbcs      ShellExit       ; branch to exit if that failed
LogStart            clra                      ; zero
                    sta       <forcelog       ; log the start only if logging is turned on
                    leax      >LogStartText,pc ; point at the start marker for the log
                    lbsr      LogInputLine    ; write it to the log if logging is on
                    tst       <noprompt       ; is prompting turned off
                    bne       ReadNextLine    ; branch if so to read the first line
                    bra       MainLoop        ; otherwise prompt first

MakeDateTime        clr       >timeread,u     ; neither the date nor the time is done yet
                    lbsr      GetDateTime     ; make the current date and time strings
                    lda       #C$SPAC         ; separate the date from the time
                    sta       >datesep,u      ; with a space
                    leax      >datetext,u     ; point at the date and time string
                    rts                       ; return

* shell just booted goes here
MainLoop            lbsr      RefreshPrompt   ; update the expanded prompt if it needs it
                    leax      >promptlf,u     ; point at the expanded prompt with its leading line feed
                    ldy       >promptsize,u   ; get its size
WritePrompt         tst       <noprompt       ; is prompting turned off
                    bne       ReadNextLine    ; branch if so
                    lbsr      WriteLnStdErr   ; write the prompt to standard error
* shell already booted goes here
ReadNextLine        clra                      ; standard input
                    leax      >linebuf,u      ; point at the input line buffer
                    tst       <scriptlinked   ; is a M= memory script supplying the lines
                    beq       ReadStdin       ; branch if not
                    ldy       <scriptpos      ; get the read position in the memory script
                    cmpy      <scriptend      ; is it at the end of the script
                    lbhs      GotEOF          ; branch if so to treat it as end of file
                    ldb       #200            ; copy at most 200 characters
                    pshs      x               ; save the line buffer pointer
CopyModLineLoop     lda       ,y+             ; get a character from the script
                    sta       ,x+             ; copy it to the line buffer
                    decb                      ; count it
                    beq       SkipModLineLoop ; branch if the line buffer is full
                    cmpy      <scriptend      ; at the end of the script
                    bhs       SaveModPtr      ; branch if so
                    cmpa      #C$CR           ; end of the line
                    bne       CopyModLineLoop ; branch if not to copy more
SaveModPtr          sty       <scriptpos      ; save the new read position
                    puls      x               ; point at the line buffer again
                    bra       GotInput        ; run the line

SkipModLineLoop     lda       ,y+             ; skip the rest of an overlong line
                    cmpy      <scriptend      ; at the end of the script
                    bhs       SaveModPtr      ; branch if so
                    cmpa      #C$CR           ; end of the line
                    bne       SkipModLineLoop ; branch if not
                    bra       SaveModPtr      ; save the read position

ReadStdin           tst       <indevtype      ; is standard input a script file
                    bne       ReadInputLine   ; branch if so to read a line
                    ldd       #SS.Relea       ; standard input release keyboard and mouse signals
                    os9       I$SetStt        ; release them
                    lbsr      SetHistoryKeys  ; make the arrow keys send the history signals
* then ask for the keyboard signal again
EnableKeySignal     clr       <lastsignal     ; no signal received yet
                    os9       I$SetStt        ; ask for a signal when input is ready
* note: this bra CheckSignal is required for type ahead to work
                    bra       CheckSignal     ; check for a signal already waiting as type ahead needs this

* note: does not seem to get back here when the abort bug appears
SleepLoop           ldx       #$0000          ; sleep until a signal arrives
                    os9       F$Sleep         ; sleep
CheckSignal         lbra      CheckHistSignal ; check for a history signal

* signal received is not PD.QUT or PD.INT goes here
CheckKeySignal      cmpb      #$0B            ; is it the input ready signal
                    bne       SleepLoop       ; branch if not to sleep again
* keyboard input received signal goes here
ReadInputLine       leax      >linebuf,u      ; point at the line buffer
                    clra                      ; read from standard input
                    ldy       #200            ; at most 200 characters
                    lbra      ReadHistLine    ; read the line handling the history keys

* comes here after a line or signal is received and processed
* note: if a line was received, PD.QUT and PD.INT are back to normal values
GotLine             bcc       GotInput        ; branch if a line was read
                    cmpb      #E$EOF          ; end of file
                    beq       GotEOF          ; branch if so

ShellError          lds       <stacktop       ; reset the stack
                    ldu       <dataptr        ; and the data area pointer
                    stb       <lasterror      ; save the error code
                    tst       <onerrgoto      ; is an ONERR GOTO active
                    bne       PrintError      ; branch if so to report the error
                    tst       <immortalshell  ; is the shell immortal
                    bne       PrintError      ; branch if so to report the error
                    tst       <exitonerror    ; should an error kill the shell
                    bne       ExitOrRestart   ; branch if so

PrintError          os9       F$PErr          ; report the error
                    tst       <onerrgoto      ; is an ONERR GOTO active
                    lbeq      MainLoop        ; branch if not to prompt for the next line
                    clr       <onerrgoto      ; the ONERR GOTO is used up
                    leax      >onerrlabel,u   ; point at the ONERR label name
                    lbsr      CmdGOTO         ; go to that label
                    lbra      MainLoop        ; prompt for the next line

* no error received on the line
GotInput            cmpy      #$0001          ; was the line just a carriage return
                    bhi       ParseLine       ; branch if not to run it
                    lbsr      RefreshPrompt   ; update the date and time and the expanded prompt
                    leax      >prompttext,u   ; point at the expanded prompt without its line feed
                    ldy       >promptsize,u   ; get its size
                    lbra      WritePrompt     ; write the prompt and read the next line

* no errors, got an input line and there is something in it
ParseLine           lbsr      PreParseLine    ; run the command line
                    pshs      cc              ; save the result
                    tst       <seekinglabel   ; searching for a GOTO label
                    bne       CheckParse      ; branch if so
                    clr       <lasterror      ; clear the last error code
CheckParse          puls      cc              ; recover the result
                    lbcc      MainLoop        ; branch if no error to prompt again
                    tstb                      ; an error code of zero
                    lbeq      MainLoop        ; branch if so to prompt again
                    tst       <seekinglabel   ; searching for a GOTO label
                    bne       ShellError      ; branch if so to handle the error
                    stb       <lasterror      ; save the error code
                    bra       ShellError      ; handle the error

EofMsg              fcc       'eof'           ; message for end of file
                    fcb       C$CR            ; terminated

* end of file (the escape key) received
GotEOF              tst       <noprompt       ; is prompting turned off
                    bne       ExitNoError     ; branch if so to skip the message
                    leax      <EofMsg,pc      ; point at the end of file message
                    bsr       WriteStdErr     ; write it to standard error
ExitNoError         clrb                      ; no error
* possible shell error to process
ExitOrRestart       lda       <immortalshell  ; is the shell immortal
                    lbne      ImmortalRestart ; branch if so to reset the paths and start again
* shell not immortal so the exit routine is in here
ShellExit           pshs      u,b,cc          ; save the error code and flags
                    tst       <scriptlinked   ; is a M= memory script linked
                    beq       ModUnlinked     ; branch if not
                    ldu       <scriptmod      ; point at the module
                    os9       F$UnLink        ; unlink it
ModUnlinked         puls      u,b,cc          ; recover the error code and flags
* EX with no module name (or a nonexistent one) comes here
LogEndExit          pshs      b,cc            ; save the error code and flags
                    leax      >LogEndText,pc  ; point at the end marker for the log
                    lbsr      LogInputLine    ; write it and close the log
                    puls      b,cc            ; recover the error code and flags
exit                os9       F$Exit          ; terminate the shell

WriteStdErr         ldy       #80             ; write at most 80 characters
WriteLnStdErr       lda       #$02            ; to standard error
                    os9       I$WritLn        ; write the line
                    rts                       ; return

GetInputType        pshs      y,x,d           ; save the registers
                    ldd       #SS.Relea       ; standard input release keyboard and mouse signals
                    os9       I$SetStt        ; release them
                    bcc       GetPathOpts     ; branch if the device allows it
                    lda       #$01            ; otherwise treat it as a script file
                    bra       SaveInputType   ; save that

GetPathOpts         leax      >linebuf,u      ; point at a buffer for the path options
                    clra                      ; standard input
                    clrb                      ; get the options
                    os9       I$GetStt        ; read them
                    lda       >linebuf,u      ; get the device type

SaveInputType       sta       <indevtype      ; save the device type
                    puls      pc,y,x,d        ; restore the registers and return

* R= command (redirect specific paths)
CmdREq              lda       ,x              ; get the first redirection character
                    cmpa      #'<             ; redirecting input
                    beq       ParseRedirect   ; branch if so
                    cmpa      #'>             ; redirecting output or error
                    lbne      PrintWhat       ; branch to say WHAT if not
ParseRedirect       pshs      x               ; save the redirection pointer
                    leay      >ModifierTable,pc ; point at the modifier table
                    lbsr      MatchKeyword    ; find the modifier
                    lbcs      PrintWhat       ; branch to say WHAT if it is not there
                    ldd       ,y              ; get its routine offset
                    jsr       d,y             ; do the redirection
                    stx       <nextptr        ; save the position after the redirection
                    puls      x               ; recover the redirection pointer
                    lbcs      RestorePaths    ; branch to restore the paths if it failed

SkipRedirLoop       lda       ,x+             ; get a redirection character
                    cmpa      #'<             ; input
                    beq       SkipRedirLoop   ; branch if so to skip it
                    cmpa      #'>             ; output or error
                    beq       SkipRedirLoop   ; branch if so to skip it
                    cmpa      #'-             ; overwrite
                    beq       SkipRedirLoop   ; branch if so to skip it
                    cmpa      #'+             ; append
                    beq       SkipRedirLoop   ; branch if so to skip it
                    leax      -1,x            ; back up to the device or file name
                    bsr       RedirectRest    ; record the new device and parse the rest
                    clrb                      ; start at standard input
CloseSavedLoop      pshs      b               ; save the path number
                    lda       b,u             ; get the saved copy of this path
                    beq       NextSavedPath   ; branch if there is none
                    os9       I$Close         ; close it so the redirection stays
NextSavedPath       puls      b               ; recover the path number
                    clr       b,u             ; forget the saved copy
                    incb                      ; next path
                    cmpb      #$03            ; all three standard paths
                    blo       CloseSavedLoop  ; branch until they are all done
                    ldx       <nextptr        ; point past the redirected name
                    rts                       ; return

* Z= command (immortal shell setting, but kill the parent process)
CmdZEq              inc       <killparent     ; flag that the parent must be killed
* I= command (immortal shell setting)
CmdIEq              lbsr      RedirectAll     ; redirect all three standard paths to the device
                    lbcs      RestorePaths    ; branch to restore the paths if that failed
                    bsr       RedirectRest    ; record the new device and parse the rest
                    bra       MakeImmortal    ; make the shell immortal

* fill the device name buffer at devnamebuf, write a NUL to standard output
* then parse # @ $E0 $ ( ) and release any keyboard and mouse signals
RedirectRest        pshs      x               ; save the name pointer
                    ldb       #SS.DevNm       ; get device name
                    leax      <devnamebuf,u   ; point at the device name buffer
                    lda       #'/             ; device names start with a slash
                    sta       ,x+             ; store it
                    clra                      ; standard input
                    os9       I$GetStt        ; get the device name
                    puls      x               ; recover the name pointer
                    lbcs      RestorePaths    ; branch to restore the paths if that failed
                    ldy       #$0001          ; write one character
                    pshs      x               ; save the name pointer
                    leax      >NulByte,pc     ; point at a null
                    lda       #1              ; to standard output
                    os9       I$Write         ; write the null
                    puls      x               ; recover the name pointer
                    lbcs      RestorePaths    ; branch to restore the paths if that failed
                    lbsr      RebuildPrompt   ; parse the rest of the line
                    lbsr      GetInputType    ; check the new standard input device
                    rts                       ; return

MakeImmortal        inc       <immortalshell  ; make the shell immortal
                    inc       <closemode      ; close the saved paths rather than restore them
                    lbsr      RestorePaths    ; close them
                    clr       <closemode      ; back to normal path handling
                    tst       <killparent     ; should the parent be killed
                    beq       ImmortalDone    ; branch if not
                    ifeq      Level-1         ; Level 1 reads the process descriptor directly
                    ldx       <D.Proc         ; point at our process descriptor
                    else
                    os9       F$ID            ; get our process ID
                    pshs      x               ; save the line pointer
                    leax      >workbuf,u      ; point at the process descriptor buffer
                    os9       F$GPrDsc        ; get a copy of our process descriptor
                    endc
                    lda       P$PID,x         ; get the parent process ID
                    ifgt      Level-1         ; Level 2 only
                    puls      x               ; recover the line pointer
                    endc
                    beq       RedirectRest    ; branch back if the parent is the system
                    clrb                      ; the kill signal
                    os9       F$Send          ; send it to the parent
                    lbcs      ShellError      ; branch to the error handler if that failed
ImmortalDone        clrb                      ; no error
                    stb       <killparent     ; the parent has been dealt with
                    rts                       ; return

* command list
CmdList             fdb       FindEndOfLine-* ; handler for a comment line
                    fcs       '*'             ; the * command
                    fdb       CmdW-*          ; handler to wait for a child process
                    fcs       'W'             ; the W command
                    fdb       CmdCHD-*        ; handler to change the data directory
                    fcs       'CHD'           ; the CHD command
                    fdb       CmdCHX-*        ; handler to change the execution directory
                    fcs       'CHX'           ; the CHX command
                    fdb       CmdCLS-*        ; handler to clear the screen
                    fcs       'CLS'           ; the CLS command
                    fdb       CmdCHD-*        ; handler to change the data directory
                    fcs       'CD'            ; the CD command
                    fdb       CmdCHX-*        ; handler to change the execution directory
                    fcs       'CX'            ; the CX command
                    fdb       CmdEX-*         ; handler to chain to a program
                    fcs       'EX'            ; the EX command
                    fdb       CmdKill-*       ; handler to send a process the kill signal
                    fcs       'KILL'          ; the KILL command
                    fdb       CmdX-*          ; handler to kill the shell on an error
                    fcs       'X'             ; the X command
                    fdb       CmdNX-*         ; handler to do not kill the shell on an error
                    fcs       '-X'            ; the -X command
                    fdb       CmdPEq-*        ; handler to set the prompt
                    fcs       'P='            ; the P= command
                    fdb       CmdP-*          ; handler to turn prompting on
                    fcs       'P'             ; the P command
                    fdb       CmdNP-*         ; handler to turn prompting off
                    fcs       '-P'            ; the -P command
                    fdb       CmdT-*          ; handler to turn input echo on
                    fcs       'T'             ; the T command
                    fdb       CmdNT-*         ; handler to turn input echo off
                    fcs       '-T'            ; the -T command
                    fdb       CmdSETPR-*      ; handler to set a process priority
                    fcs       'SETPR'         ; the SETPR command
                    fdb       CmdIEq-*        ; handler to immortal shell on a device
                    fcs       'I='            ; the I= command
                    fdb       CmdREq-*        ; handler to redirect standard paths
                    fcs       'R='            ; the R= command
                    fdb       CmdZEq-*        ; handler to immortal shell and kill the parent
                    fcs       'Z='            ; the Z= command
                    fdb       CmdSEMI-*       ; handler for a null command
                    fcs       ';'             ; the ; command
                    fdb       CmdPWD-*        ; handler to show the data directory
                    fcs       '.PWD'          ; the .PWD command
                    fdb       CmdPXD-*        ; handler to show the execution directory
                    fcs       '.PXD'          ; the .PXD command
                    fdb       CmdMEq-*        ; handler to run a memory script
                    fcs       'M='            ; the M= command
                    fdb       CmdVAR-*        ; handler to show the shell variables
                    fcs       'VAR.'          ; the VAR. command
                    fdb       CmdV-*          ; handler to turn variable expansion on
                    fcs       'V'             ; the V command
                    fdb       CmdNV-*         ; handler to turn variable expansion off
                    fcs       '-V'            ; the -V command
                    fdb       CmdPATHEq-*     ; handler to set the command search path
                    fcs       'PATH='         ; the PATH= command
                    fdb       CmdPAUSE-*      ; handler to wait for a key
                    fcs       'PAUSE'         ; the PAUSE command
                    fdb       CmdINC-*        ; handler to increment a shell variable
                    fcs       'INC.'          ; the INC. command
                    fdb       CmdDEC-*        ; handler to decrement a shell variable
                    fcs       'DEC.'          ; the DEC. command
                    fdb       CmdIF-*         ; handler to test a condition
                    fcs       'IF'            ; the IF command
                    fdb       CmdTHEN-*       ; handler to start of the true part
                    fcs       'THEN'          ; the THEN command
                    fdb       CmdELSE-*       ; handler to start of the false part
                    fcs       'ELSE'          ; the ELSE command
                    fdb       CmdTHEN-*       ; handler to end of an IF
                    fcs       'FI'            ; the FI command
                    fdb       CmdTHEN-*       ; handler to end of an IF
                    fcs       'ENDIF'         ; the ENDIF command
                    fdb       CmdCLRIF-*      ; handler to clear the IF state
                    fcs       'CLRIF'         ; the CLRIF command
                    fdb       CmdGOTO-*       ; handler to jump to a label
GotoName            fcs       'GOTO'          ; the GOTO command
                    fdb       CmdONERR-*      ; handler to jump to a label on an error
                    fcs       'ONERR'         ; the ONERR command
                    fdb       CmdL-*          ; handler to turn logging on
                    fcs       'L'             ; the L command
                    fdb       CmdNL-*         ; handler to turn logging off
                    fcs       '-L'            ; the -L command
                    fdb       CmdSTARTUP-*    ; handler to run the startup file
                    fcs       'S.T.A.R.T.U.P' ; the S.T.A.R.T.U.P command
                    fdb       $0000           ; end of the command table
ModifierTable       fdb       CmdPIPE-*       ; handler for a pipe
                    fcs       '!'             ; the ! pipe modifier
                    fdb       CmdPIPE-*       ; handler for a pipe
                    fcs       '|'             ; the | pipe modifier
                    fdb       CmdSEMIC-*      ; handler to run commands one after another
                    fcs       ';'             ; the ; modifier
                    fdb       CmdAmp-*        ; handler to run in the background
                    fcs       '&'             ; the & modifier
                    fdb       CmdCR-*         ; handler for the end of the line
                    fcb       $80+C$CR        ; the carriage return modifier
RedirectTable       fdb       CmdIOE-*        ; handler to redirect all three standard paths
                    fcs       '<>>>'          ; the <>>> modifier
                    fdb       CmdIE-*         ; handler to redirect standard input and error
                    fcs       '<>>'           ; the <>> modifier
                    fdb       CmdIO-*         ; handler to redirect standard input and output
                    fcs       '<>'            ; the <> modifier
                    fdb       CmdOE-*         ; handler to redirect standard output and error
                    fcs       '>>>'           ; the >>> modifier
                    fdb       CmdErr-*        ; handler to redirect standard error
                    fcs       '>>'            ; the >> modifier
                    fdb       CmdIn-*         ; handler to redirect standard input
                    fcs       '<'             ; the < modifier
                    fdb       CmdOut-*        ; handler to redirect standard output
                    fcs       '>'             ; the > modifier
                    fdb       CmdMem-*        ; handler to set the data memory size
                    fcs       '#'             ; the # modifier
                    fdb       CmdCaret-*      ; handler to set the priority
                    fcs       '^'             ; the ^ modifier
                    fdb       $0000           ; end of the modifier table

GroupChars          fcb       C$CR            ; characters that end a command group
                    fcc       '()'            ; and that open and close one
                    fcb       $ff             ; end of the list
SingleModChars      fcb       C$CR            ; characters that end a command
                    fcc       '!#&;<>^|'      ; the modifiers
                    fcb       $ff             ; end of the list

* subroutine: clears B bytes of memory to NUL starting at U
ClearMem            pshs      u               ; save the start of the area
ClearMemLoop        clr       ,u+             ; clear a byte
                    decb                      ; count it
                    bne       ClearMemLoop    ; until all are clear
                    puls      pc,u            ; restore the start and return

* pre-parse the parameters passed to this shell, copying them from the
*   parameter area to workbuf and checking whether raw mode @ is allowed
* also expands the variables %* and %0 to %9 and the shellsub %%0 to %%9
* Entry: X = pointer to the parameter area
PreParseLine        ldb       #immortalshell  ; every direct page byte before the immortal flag
                    bsr       ClearMem        ; clear them but leave the shell immortal if it was
                    tst       <initdone       ; is the shell just starting
                    lbeq      ParseStatement  ; yes so skip pre-parsing
                    leay      >workbufend,u   ; point at the end of the pre-parse buffer
                    pshs      y               ; keep it for the full test
                    leay      >workbuf,u      ; point at the pre-parse buffer
PreParseLoop        bsr       CopyParmChar    ; copy the next character eating a raw @
                    cmpa      #C$CR           ; end of the line
                    beq       PreParseEnd     ; yes so terminate and parse it
                    cmpy      ,s              ; is the buffer full
                    beq       PreParseEnd     ; yes so terminate and parse it
                    tst       <noexpand       ; is variable expansion off
                    bne       PreParseLoop    ; yes so copy the next character
                    cmpa      #'%             ; is it a shell variable
                    bne       PreParseLoop    ; no so copy the next character
                    leay      -1,y            ; back over the stored percent sign
                    pshs      x               ; save the parameter position
                    lda       ,x              ; get the first character of the variable name
                    cmpa      #'*             ; is it the last error code
                    beq       ExpandErrCode   ; yes so expand the error code
                    leax      >uservars,u     ; point at the user variable table
                    cmpa      #'%             ; a second percent means a shellsub variable
                    bne       VarNumber       ; no so it is a user variable
                    puls      x               ; get the parameter pointer back
                    leax      1,x             ; skip the second percent sign
                    lda       ,x              ; get the shellsub variable number
                    pshs      x               ; save the parameter position again
                    leax      >subvars,u      ; point at the shellsub variable table
* Entry: A = ASCII 0 to 9 for either a shell or a shellsub variable number
VarNumber           cmpa      #'9             ; above the digits
                    bhi       CopyVarLoop     ; yes so use the table start
                    cmpa      #'0             ; below the digits
                    blo       CopyVarLoop     ; yes so use the table start
                    suba      #'0             ; make the digit binary
                    ldb       #81             ; size of each variable entry
                    mul                       ; offset of that entry
                    leax      d,x             ; point at that variable
                    incb                      ; flag that the digit must be skipped
CopyVarLoop         bsr       CopyParmChar    ; copy a character of the variable
                    cmpy      2,s             ; is the pre-parse buffer full
                    beq       PreParseFull    ; yes so terminate and parse it
                    cmpa      #C$CR           ; end of the variable
                    bne       CopyVarLoop     ; no so keep copying
                    leay      -1,y            ; back over the copied carriage return
                    puls      x               ; get the parameter position back
                    tstb                      ; was a digit used
                    beq       PreParseLoop    ; no so carry on pre-parsing
SkipVarName         leax      1,x             ; skip the variable name character
                    bra       PreParseLoop    ; carry on pre-parsing

* copy a character from the parameter area to the command line buffer,
*   eating an @ if the user is not the super user (number 0)
* Entry: X = pointer to the current position in the original parameters
*        Y = pointer to the current position in the new pre-parsed buffer
CopyParmChar        lda       ,x+             ; get a parameter character
                    cmpa      #'@             ; is it a raw mode @
                    bne       StoreParmChar   ; no so store it
                    pshs      y,a             ; save the registers
                    os9       F$ID            ; get the user number
                    cmpy      #$0000          ; is it the super user
                    puls      y,a             ; restore the registers
                    beq       StoreParmChar   ; yes so let the @ through
                    rts                       ; otherwise drop it

StoreParmChar       sta       ,y+             ; store the character
                    rts                       ; return

* shell variable %* (for the last error code) requested
* put the error code into the pre-parsed command line buffer
ExpandErrCode       puls      x               ; get the parameter pointer back
                    lbsr      PutErrorCode    ; put the error code in the buffer
                    leay      3,y             ; skip the three digits just added
                    bra       SkipVarName     ; skip the asterisk and carry on

PreParseFull        leas      2,s             ; drop the parameter pointer
PreParseEnd         lda       #C$CR           ; terminate the pre-parse buffer
                    sta       ,y              ; with a carriage return
                    puls      y               ; drop the end of buffer pointer
                    leax      >workbuf,u      ; point at the pre-parse buffer again
                    bra       ParseStatement  ; parse the line

LongLineMsg         fcb       C$LF            ; start the message on a new line
                    fcc       'Expanded line too long' ; the expanded line too long message
                    fcb       C$CR            ; end of the message
DotDirName          fcc       '.'             ; the current directory name
DotDirCR            fcb       C$CR            ; end of the name and of the message

* parse the command line buffer, already pre-parsed (the user 0 raw mode
*   checks and the shell and shellsub variable expansion are already done)
* Entry: X = pointer to the pre-parsed command line buffer
ParseStatement      lda       ,x              ; get the first character of the line
                    cmpa      #'*             ; is it a comment
                    beq       NoWildcards     ; yes so copy it without expansion
                    cmpa      #':             ; does it start with a colon
                    bne       CheckWildOn     ; no so leave the pointer
                    leax      1,x             ; skip the colon
CheckWildOn         cmpa      #':             ; was there a colon
* note: beq here means wildcards are off by default, bne would mean on
                    beq       WildExpand      ; yes so expand wildcards
* no wildcard processing
NoWildcards         leay      >expandbuf,u    ; point at the expanded buffer
                    lbsr      CopyToCR        ; copy the line up to its carriage return
                    leax      >expandbuf,u    ; point at the expanded buffer
                    ldy       #workbuf-expandbuf ; size of the expanded buffer
                    lbra      RunExpandedLine ; process the line as it stands

* wildcard processor
* Entry: X = pointer to the current position in the pre-parsed line
* first set up the error message for when the buffer gets full
WildExpand          leay      >LongLineMsg,pc ; point at the line too long message
                    sty       <messageptr     ; keep it for the error exit
                    ldy       #DotDirName-LongLineMsg ; length of the message
                    sty       <messagesize    ; keep that too
                    leay      >DotDirCR,pc    ; point at a carriage return
                    sty       <nextptr        ; keep that pointer
                    sts       <wildstack      ; save the stack pointer for the exit
                    leay      >expandbuf,u    ; point at the expanded buffer
                    sty       <expandpos      ; it is the output position
                    clra                      ; clear the
                    clrb                      ; directory path and sizes
                    sta       <workpath       ; no directory path open
                    sta       <haspathname    ; no path part in this word
                    std       <expandsize     ; expanded buffer is empty
                    bra       WildNextChunk   ; start the main wildcard loop

WildCopyChunk       lbsr      CopyWord        ; copy the chunk up to a special character
WildNextChunk       lbsr      FindWildcard    ; find the next wildcard or special character
                    bcc       WildCopyChunk   ; branch if a special character came first
* wildcard character found
                    pshs      x               ; save the start of the wildcard word
                    bsr       FindSlash       ; look for a slash in the word
                    ldx       ,s              ; get the word start back
                    bcc       NoPathName      ; branch if there is no path part
* found a slash (part of a path) so keep looking for the last slash to find
*   the filename (not pathname) portion
LastSlashLoop       bsr       FindSlash       ; look for another slash
                    bcc       GotPathName     ; branch if there is none
                    stx       <pathptr        ; remember the latest slash
                    bra       LastSlashLoop   ; look for more

* found one or more slash path dividers in the current parameter
* Entry: <pathptr = pointer just past the last slash found
GotPathName         inc       <haspathname    ; flag that the word has a path part
                    ldx       <pathptr        ; get the filename part
                    puls      y               ; get the word start
                    sty       <pathptr        ; remember where the path starts
                    pshs      x               ; save the filename part for later
                    lda       #C$SPAC         ; replace the last slash
                    sta       -1,x            ; with a space to end the path name
                    tfr       y,x             ; point at the path name
                    bra       OpenWildDir     ; open that directory

* parse from the current position in the pre-parsed line until a shell
*   special character or a slash (part of a path) is found
* Entry: X = pointer to the current position in the pre-parsed line
* Exit: carry clear if a special shell character was found
*       carry set if a slash was found
*       X = pointer to the character after the one found
FindSlash           clrb                      ; assume a special character
                    lda       ,x+             ; get the next character
                    lbsr      IsSpecialChar   ; is it a special character
                    beq       FindSlashExit   ; yes so return
                    cmpa      #'/             ; is it a slash
                    bne       FindSlash       ; no so keep looking
                    comb                      ; flag the slash
FindSlashExit       rts                       ; return

* no slash found in the parameter at all
NoPathName          clr       <haspathname    ; flag no path part
                    leax      >DotDirName,pc  ; search the current directory
* Entry: X = pointer to the pathname of the directory
*        0-1,s = pointer to the filename specification to look for in it
OpenWildDir         lda       #DIR.+READ.     ; open the directory for reading
                    os9       I$Open          ; open it
                    lbcs      WildcardErr     ; branch if that failed
                    sta       <workpath       ; keep the directory path number
                    puls      x               ; get the filename part back
                    lbsr      FindWildcard    ; look for a wildcard in it
                    lbcc      DirSpecial      ; branch if a special character came first
SkipSepLoop         lda       ,x+             ; get a pattern character
                    cmpa      #C$CR           ; end of the line
                    lbeq      ExpansionDone   ; yes so finish the expanded line
                    cmpa      #',             ; is it a comma
                    beq       SkipSepLoop     ; yes so skip it
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSepLoop     ; yes so skip it
                    leax      -1,x            ; back up to the pattern start
                    stx       <filespec       ; keep the pattern pointer
                    lda       <workpath       ; get the directory path number
                    pshs      u               ; save the data pointer
                    ldx       #$0000          ; position past the dot
                    ldu       #DIR.SZ*2       ; and dot dot entries
                    os9       I$Seek          ; seek there
                    lbcs      WildcardErr     ; branch if that failed
                    puls      u               ; restore the data pointer
ReadEntryLoop       leax      >direntry,u     ; point at the directory entry buffer
                    pshs      x               ; save the pointer
                    lda       <workpath       ; get the directory path number
                    ldy       #DIR.SZ         ; one directory entry
                    os9       I$Read          ; read it
                    lbcs      DirReadErr      ; branch at the end of the directory or on error
                    puls      y               ; get the entry buffer pointer back
                    lda       ,y              ; get the first character of the name
                    tsta                      ; is the entry deleted
                    beq       ReadEntryLoop   ; yes so skip it
                    ldx       <filespec       ; get the pattern pointer
                    bsr       MatchName       ; does this name match the pattern
                    bcs       ReadEntryLoop   ; no so try the next entry
                    tst       <haspathname    ; was there a path part
                    beq       CopyMatchName   ; no so copy just the name
                    ldx       <pathptr        ; point at the path part
                    lbsr      CopyWord        ; copy the path
                    ldx       <expandpos      ; get the expanded buffer position
                    lda       #'/             ; put a slash between the path
                    sta       -1,x            ; and the name
CopyMatchName       leax      >direntry,u     ; point at the matched name
                    lbsr      CopyWord        ; copy it to the expanded buffer
                    bra       ReadEntryLoop   ; try the next entry

* check for a shell special character (other than the wildcards and the
*   shell variables) in the current byte of the pre-parsed buffer
* Entry: X = pointer to the next character in the parameter buffer
*        A = current character in the parameter buffer
* Exit: beq if a shell special character was found, bne if a regular one
*       A = the character that was checked
IsSpecialChar       pshs      x               ; save the pointer
                    cmpa      #'(             ; group start
                    beq       SpecialExit     ; yes so return equal
                    cmpa      #')             ; group end
                    beq       SpecialExit     ; yes so return equal
                    cmpa      #C$SPAC         ; space
                    beq       SpecialExit     ; yes so return equal
                    cmpa      #',             ; comma
                    beq       SpecialExit     ; yes so return equal
                    leax      >SingleModChars,pc ; point at the sorted table of the rest
SpecialTblLoop      cmpa      ,x+             ; compare with the next table entry
                    bhi       SpecialTblLoop  ; keep going while above it
SpecialExit         puls      pc,x            ; return equal if it matched

* if wildcards were found in pre-parsing, filename comparisons happen here
* Entry: X = pointer to the current character of the pre-parsed pattern
*        Y = pointer to the start of the current directory entry filename
* Exit: carry set if no match
*       carry clear if a match
MatchName           ldd       ,x+             ; get the pattern character and the one after
MatchNameChar       cmpa      #'*             ; multiple character wildcard
                    beq       MatchStar       ; yes so handle it
                    cmpa      #'?             ; single character wildcard
                    beq       MatchQuery      ; yes so handle it
                    cmpa      #'[             ; start of a range
                    lbeq      MatchRange      ; yes so handle it
                    bsr       IsSpecialChar   ; is it a special character
                    beq       NoMatch         ; yes so the pattern ended early
                    bsr       ToUpper         ; make the pattern character uppercase
                    pshs      a               ; save it
                    bsr       DirCharUpper    ; make the name character uppercase
                    eora      ,s+             ; are they the same
                    bne       NoMatch         ; no so no match
MatchNextChar       lda       ,y+             ; get the name character again and advance
                    bpl       MatchName       ; branch if the name has not ended
                    ldd       ,x              ; the name ended so look at the pattern
                    bsr       IsSpecialChar   ; has the pattern ended too
                    beq       MatchAtEnd      ; yes so it matches
                    cmpa      #'*             ; is it a star
                    bne       NoMatch         ; no so no match
                    tfr       b,a             ; look at the character after the star
                    bsr       IsSpecialChar   ; has the pattern ended
                    bne       NoMatch         ; no so no match
MatchAtEnd          lda       -1,y            ; get the last name character
MarkNameEnd         anda      #$7F            ; clear its end of name bit
                    ldb       #C$SPAC         ; follow it with a space
                    std       -1,y            ; to end the name for copying
                    clrb                      ; flag a match
                    rts                       ; return

NoMatch             comb                      ; flag no match
                    rts                       ; return

* force a character to uppercase
DirCharUpper        lda       ,y              ; get the name character
                    anda      #$7F            ; clear its end of name bit
ToUpper             cmpa      #'A             ; is it a letter or above
                    blo       ToUpperExit     ; no so leave it
                    anda      #$DF            ; make it uppercase
ToUpperExit         rts                       ; return

* found the ? wildcard for a single character
MatchQuery          cmpb      #'*             ; is a star next
                    beq       MatchNextChar   ; yes so match any character
                    cmpb      #',             ; is the next character a name character
                    bhi       MatchNextChar   ; yes so match any character
                    lda       ,y+             ; the pattern ends here so get the name character
                    bpl       NoMatch         ; no match if the name goes on
                    bra       MarkNameEnd     ; the name ended too so match

SkipToNameEnd       lda       ,y+             ; get a name character
                    bpl       SkipToNameEnd   ; until the end of the name
                    bra       MarkNameEnd     ; then end the name and match

* found the * wildcard for multiple characters
MatchStar           lda       ,x+             ; get the character after the star
                    bsr       IsSpecialChar   ; has the pattern ended
                    beq       SkipToNameEnd   ; yes so the rest of the name matches
                    cmpa      #'?             ; is it a single character wildcard
                    beq       StarWildRetry   ; yes so try it at each position
                    cmpa      #'[             ; is it a range
                    beq       StarWildRetry   ; yes so try it at each position
                    bsr       ToUpper         ; make it uppercase
                    pshs      a               ; save it
StarSearchLoop      bsr       DirCharUpper    ; get an uppercase name character
                    eora      ,s+             ; is it the resync character
                    beq       StarResync      ; yes so try matching from here
StarNextChar        leas      -1,s            ; keep the resync character
                    lda       ,y+             ; get the name character and advance
                    bpl       StarSearchLoop  ; try again if the name goes on
                    leas      1,s             ; drop the resync character
                    bra       NoMatch         ; no match

* the loop above keeps reusing the resync character on the stack

* found a possible resync character match after the *
StarResync          leas      -1,s            ; keep the resync character
                    pshs      y,x             ; save both pointers
                    bsr       MatchNextChar   ; match the rest from here
                    puls      y,x             ; restore both pointers
                    leas      1,s             ; drop the resync character
                    bcs       StarNextChar    ; branch if that failed
                    rts                       ; return with a match

StarWildNext        lda       ,y+             ; get the next name character
                    bmi       NoMatch         ; no match if the name has ended
* ? or [ found after * in the pattern
StarWildRetry       pshs      y,x             ; save both pointers
                    ldd       -1,x            ; get the wildcard and the character after it
                    lbsr      MatchNameChar   ; match the rest from here
                    puls      y,x             ; restore both pointers
                    bcs       StarWildNext    ; branch if that failed
                    rts                       ; return with a match

* range wildcard here
* Entry: X = pointer to the first pattern character after the [
MatchRange          ldd       ,x+             ; get a range character and the one after
                    bsr       ToUpper         ; make the first uppercase
                    exg       b,a             ; swap them
                    bsr       ToUpper         ; make the second uppercase
                    exg       b,a             ; swap them back
                    cmpa      #']             ; end of the range
                    beq       NoMatch         ; yes so no match
                    cmpa      #'-             ; is it a span
                    beq       RangeSpanLoop   ; yes so walk the span
* special case for [x] which acts as a normal character (no range or wildcard)
                    sta       <rangechar      ; keep the range character
                    bsr       DirCharUpper    ; get an uppercase name character
                    eora      <rangechar      ; is it the range character
                    beq       SkipRangeLoop   ; yes so skip the rest of the range
* special case for [xyz] where one of these characters must match
                    bra       MatchRange      ; no so try the next range character

* an actual range so get the character at the end of the range
* Entry: B = high character of the range
*        <rangechar = current character (within the range) being checked
RangeSpanLoop       inc       <rangechar      ; next character in the span
                    cmpb      <rangechar      ; is it the end of the span
                    beq       MatchRange      ; yes so test it as a single character
                    lbsr      DirCharUpper    ; get an uppercase name character
                    eora      <rangechar      ; is it this span character
                    bne       RangeSpanLoop   ; no so try the next one
SkipRangeLoop       ldd       ,x+             ; get the next range character
                    cmpa      #']             ; end of the range
                    bne       SkipRangeLoop   ; no so keep skipping
                    lbra      MatchNextChar   ; carry on matching

* error reading from the current directory
DirReadErr          cmpb      #E$EOF          ; end of the directory
                    lbne      WildcardErr     ; no so report the error
                    ldx       <filespec       ; get the pattern pointer
                    lda       -1,x            ; get the separator before it
                    bsr       AppendChar      ; append it to the expanded buffer
SkipSpecLoop        lda       ,x+             ; get the next pattern character
                    stx       <filespec       ; keep the pattern pointer
                    cmpa      #C$CR           ; end of the line
                    lbeq      ExpansionDone   ; yes so finish the expanded line
                    lbsr      IsSpecialChar   ; is it a special character
                    bne       SkipSpecLoop    ; no so keep skipping
                    pshs      x               ; save the pattern pointer
                    ldx       <expandpos      ; get the expanded buffer position
                    sta       -1,x            ; replace the last character with it
                    puls      x               ; get the pattern pointer back
                    bra       NextWildWord    ; close and carry on

* special shell character found right after the open of the directory path
* Entry: X = pointer to the filename (not pathname) with a special character
DirSpecial          bsr       CopyWord        ; copy up to the special character
                    bsr       CloseDirPath    ; close the directory path
                    lbra      WildCopyChunk   ; carry on with the line

NextWildWord        bsr       CloseDirPath    ; close the directory path
                    lbra      WildNextChunk   ; carry on with the line

* CopyQuoted copies \x keeping the backslash only when x is not a wildcard
CopyQuoted          lda       ,x+             ; get the quoted character
                    bsr       IsWildcard      ; is it a wildcard
                    beq       AppendQuoted    ; yes so append it without the backslash
                    leax      -2,x            ; no so back up to the backslash
                    lda       ,x+             ; and append the backslash
AppendQuoted        bsr       AppendChar      ; append the character
* special shell characters found go here
* this part copies a filename from X to the expanded buffer, handling quoted
*   wildcards and ending at a carriage return, * ? or special shell character
CopyWord            lda       ,x+             ; get a character
                    cmpa      #'\             ; is it a backslash quote
                    beq       CopyQuoted      ; yes so handle the quoted character
                    cmpa      #C$CR           ; end of the line
                    beq       ExpansionDone   ; yes so finish the expanded line
                    bsr       IsQueryOrStar   ; is it a wildcard
                    beq       AppendChar      ; yes so append it and return
                    lbsr      IsSpecialChar   ; is it a special character
                    beq       AppendChar      ; yes so append it and return
                    bsr       AppendChar      ; append the character
                    bra       CopyWord        ; keep copying

* add a character to the expanded line buffer
* Entry: A = character to append to the expanded line buffer
*        <expandpos = current position in the expanded line buffer
*        <expandsize = current size of the expanded line buffer
* Exit: <expandpos and <expandsize updated
AppendChar          pshs      x,a             ; save the registers
                    ldx       <expandpos      ; get the expanded buffer position
                    sta       ,x+             ; store the character
                    stx       <expandpos      ; keep the new position
                    ldd       <expandsize     ; get the expanded buffer size
                    addd      #$0001          ; count the character
                    cmpd      #workbuf-expandbuf ; is the buffer full
                    bhi       BufFullErr      ; yes so report the line too long
                    std       <expandsize     ; keep the new size
                    puls      pc,x,a          ; restore the registers and return

* close the directory path
CloseDirPath        lda       <workpath       ; get the directory path number
                    beq       CloseDirDone    ; branch if there is no directory open
                    os9       I$Close         ; close the directory
                    clr       <workpath       ; mark no directory path open
CloseDirDone        rts                       ; return

* wildcard checks
* Entry: A = character to check
* Exit: beq if it is any of the three wildcard characters, bne if not
IsWildcard          cmpa      #'[             ; is it the range wildcard
                    beq       WildCheckDone   ; branch if so
IsQueryOrStar       cmpa      #'?             ; is it the single character wildcard
                    beq       WildCheckDone   ; branch if so
                    cmpa      #'*             ; is it the multiple character wildcard
                    beq       WildCheckDone   ; branch if so
WildCheckDone       rts                       ; return with the result in the zero flag

* look for the next wildcard or special shell character in the pre-parsed line
* Entry: X = current position in the pre-parsed line
* Exit: X = same as on entry
*   if a wildcard character was found
*       B = number of characters before the wildcard
*       A = the wildcard character found
*       carry set
*   if a special shell character was found
*       B = 0
*       carry clear
*       A = special character found: C$CR ( ) , space ! # & ; < > ^ |
FindWildcard        pshs      x               ; save the current parameter pointer
                    bra       WildScanLoop    ; start scanning for a wildcard or special character

QuotedChar          lda       ,x+             ; get the character after the backslash
                    bsr       IsWildcard      ; is it a wildcard character
                    beq       WildScanLoop    ; branch to skip over it if so
                    leax      -1,x            ; otherwise back up to the character after the backslash
WildScanLoop        lda       ,x+             ; get the next parameter character
                    cmpa      #'\             ; is it the backslash that quotes a wildcard
                    beq       QuotedChar      ; branch to handle the quoted character
                    lbsr      IsSpecialChar   ; check for the other special shell characters
                    beq       GotSpecialChar  ; branch if one was found
                    bsr       IsWildcard      ; check for a wildcard character
                    bne       WildScanLoop    ; branch to scan on if not
* one of the three wildcard characters found so process it
                    pshs      a               ; save the wildcard character
                    tfr       x,d             ; copy the parameter pointer for the subtraction
                    subd      1,s             ; distance from the start of this chunk
                    subd      #$0001          ; less the wildcard character itself
                    puls      a               ; restore the wildcard character
                    orcc      #Carry          ; flag that a wildcard was found
                    puls      pc,x            ; return with the original parameter pointer

* exit with B = 0, carry clear and A = the special character found (which
*   ends the current chunk being checked and can be a carriage return)
GotSpecialChar      clrb                      ; no characters and carry clear
                    puls      pc,x            ; return with the original parameter pointer

* expanded buffer full error
BufFullErr          comb                      ; flag an error
                    ldb       #E$BufSiz       ; the expanded buffer is full
WildcardErr         pshs      b,cc            ; save the error code
                    bsr       CloseDirPath    ; close the directory path if open
                    ldx       <messageptr     ; point at the message text
                    ldy       <messagesize    ; get the message length
                    lda       #$02            ; to standard error
                    os9       I$WritLn        ; print the message
                    puls      b,cc            ; restore the error code
                    lbra      ShellError      ; exit through the shell error handler

ExpansionDone       lda       #C$CR           ; terminate the expanded filenames buffer
                    bsr       AppendChar      ; append the carriage return
                    ldy       <expandsize     ; get the expanded buffer size
                    leax      >expandbuf,u    ; point at the start of the expanded buffer
                    bsr       CloseDirPath    ; close the directory path
                    lds       <wildstack      ; recover the stack pointer saved before expansion
* at this point the expanded buffer is complete and ready to go (either from
*  the wildcard routine or by simply copying the original parameter buffer)

* main entry point once the line is expanded or needed no wildcards
* Entry: X = pointer to the start of the expanded buffer
RunExpandedLine     tst       <echoon         ; is echo of input lines on
                    beq       TestIfState     ; branch if not
                    lbsr      WriteLnStdErr   ; echo the line to standard error
TestIfState         tst       <ifstate        ; is a false IF or ELSE in progress
                    beq       IfStateTrue     ; branch if not
                    lbsr      FindIfWord      ; check whether the line is an IF type statement
                    tsta                      ; was one found
                    lbpl      SkipConditional ; branch to process it if so
SkipThisLine        clrb                      ; no error
                    rts                       ; return without running the line

* the current IF type statement has a true result
IfStateTrue         tst       <seekinglabel   ; are we searching for a GOTO label
                    beq       LogThenParse    ; branch to run the line if not
                    lda       ,x+             ; get the first character of the line
                    cmpa      #'*             ; is it a comment line
                    bne       SkipThisLine    ; branch to skip the line if not
                    lbsr      SkipToNonSpace  ; skip the spaces before the label
                    leay      >linebuf,u      ; point at the temporary buffer
                    lbsr      CopyLabel       ; copy the label into it
                    lda       ,x              ; get the first character of the label
                    cmpa      #'\             ; is it a backslash which cancels the GOTO
                    beq       EndGotoSearch   ; branch to cancel the GOTO if so
                    leax      >gotolabel,u    ; point at the GOTO label being searched for
                    clra                      ; start with a character that is not a carriage return
MatchLabelLoop      cmpa      #C$CR           ; reached the end of the label
                    beq       EndGotoSearch   ; branch if the whole label matched
                    lda       ,x+             ; get the next GOTO label character
                    cmpa      ,y+             ; does it match the line label
                    beq       MatchLabelLoop  ; branch to keep comparing if so
                    bra       SkipThisLine    ; no match so skip the line

* GOTO label found or GOTO search cancelled
EndGotoSearch       clr       <seekinglabel   ; we are no longer searching for a GOTO label
                    clrb                      ; no error
                    leas      2,s             ; discard the return address
                    lbra      MainLoop        ; go back to the shell prompt

LogThenParse        bsr       LogInputLine    ; log the line if logging is on
                    bra       ParseCmdLine    ; then parse and run it

LogInputLine        pshs      x               ; save the line pointer
                    tst       <initdone       ; is the shell still initialising
                    beq       LogLineDone     ; branch to skip logging if so
                    tst       <forcelog       ; is logging forced
                    bne       LogUnlessComment ; branch to log if so
                    tst       <logenabled     ; is logging turned on
                    beq       LogLineDone     ; branch if not
LogUnlessComment    lda       ,x              ; get the first character of the line
                    cmpa      #'*             ; is it a comment line
                    beq       LogLineDone     ; branch to skip logging it if so
                    ifgt      Level-1         ; only Level 2 has user numbers
                    ldy       #$0000          ; user number zero for the super user
                    os9       F$SUser         ; become the super user to open the log file
                    endc
                    leax      >logpathname,u  ; point at the log filename
                    ldd       #WRITE.*256+UPDAT. ; write access with read and write attributes
                    lbsr      OpenOutFile     ; open or create the log file
                    bcs       LogLineDone     ; branch if that failed
                    lbsr      MakeDateTime    ; build the date and time strings
                    lda       #C$SPAC         ; get a space
                    sta       <$11,x          ; separate the time stamp from the line
                    ldy       #$0012          ; length of the time stamp and space
                    lda       <workpath       ; get the log file path number
                    os9       I$Write         ; write the time stamp
                    bcs       CloseLogFile    ; branch to close if that failed
                    ldx       ,s              ; get the line pointer back
                    ldy       #$0800          ; write up to the maximum line length
                    lda       <workpath       ; get the log file path number
                    os9       I$WritLn        ; write the line to the log file
CloseLogFile        lda       <workpath       ; get the log file path number
                    os9       I$Close         ; close the log file
LogLineDone                                   ; end of logging
                    ifgt      Level-1         ; only Level 2 has user numbers
                    ldy       <userid         ; get the original user number back
                    os9       F$SUser         ; change back to the original user
                    endc
                    puls      pc,x            ; restore the line pointer and return

* parse the input line
* Entry: X = pointer to the current character in the line buffer
ParseCmdLine        clra                      ; zero for the defaults below
                    sta       <forkpriority   ; do not change the forked process priority
                    sta       <datapages      ; use the default data size for the forked process
                    sta       <lastsignal     ; no signal waiting
                    leay      >CmdList,pc     ; point at the main command table
                    lbsr      RunKeywords     ; run any built-in commands at the start of the line
                    bcs       ParseLineDone   ; branch if a command returned an error
                    cmpa      #C$CR           ; is the line now at its end
                    beq       ParseLineDone   ; branch if so
                    sta       <cmdchar        ; save the first character that is not a command
                    cmpa      #'(             ; is it the start of a command group
                    bne       NotCmdGroup     ; branch if not
                    leay      >ShellName,pc   ; point at the Shell module name
                    sty       <cmdname        ; a child shell runs the group
                    leax      1,x             ; skip the open parenthesis
                    stx       <paramptr       ; save the start of the group
CountGroupStart     inc       <groupdepth     ; one more level of group nesting
GroupScanLoop       leay      >GroupChars,pc  ; point at the group characters to look for
                    lbsr      FindListChar    ; find the end of line or a parenthesis skipping quoted text
                    cmpa      #'(             ; is it another group start
                    beq       CountGroupStart ; branch to count it if so
                    cmpa      #')             ; is it a group end
                    bne       CheckUnrun      ; branch to print WHAT if not
                    dec       <groupdepth     ; one less level of group nesting
                    bne       GroupScanLoop   ; branch to keep scanning if still nested
                    lda       #C$CR           ; get a carriage return
                    sta       -1,x            ; replace the close parenthesis with it
                    bra       ParseModifiers  ; go check for modifiers

NotCmdGroup         bsr       ParsePathname   ; check for a pathname and its redirection modifiers
                    bcs       ParseLineDone   ; branch if no valid pathname
* found a valid pathname
ParseModifiers      leay      >SingleModChars,pc ; point at the modifier characters
                    bsr       FindListChar    ; find the next modifier
                    tfr       x,d             ; copy the end pointer for the subtraction
                    subd      <paramptr       ; size from the start of the group or command
                    std       <paramsize      ; save the size of the group
                    leax      -1,x            ; back up to the modifier character
                    leay      >ModifierTable,pc ; point at the modifier command table
                    bsr       RunKeywords     ; run the modifier routine
                    bcs       ParseLineDone   ; branch if the modifier returned an error
                    ldy       <cmdname        ; is a command still waiting to run
CheckUnrun          lbne      PrintWhat       ; branch to print WHAT if so
                    cmpa      #C$CR           ; was the last character a carriage return
                    bne       ParseCmdLine    ; branch to parse the rest of the line if not
ParseLineDone       lbra      RestorePaths    ; line done so restore the standard paths

* Entry: X = pointer to the text to check for a valid pathname (. and .. too)
* Exit: carry set if not a valid pathname
*       carry clear if there was one
*       <cmdname = pointer to the first character where we started
*       <paramptr = pointer past any redirection, memory or priority modifier
ParsePathname       stx       <cmdname        ; save the start of the pathname
                    bsr       ParseOneName    ; parse the first name of the pathname
                    bcs       ParsePathDone   ; branch if there is no valid name
* found a valid first name
EatPathLoop         bsr       ParseOneName    ; parse the next name of the pathlist
                    bcc       EatPathLoop     ; branch to keep going until the pathlist ends
                    leay      >RedirectTable,pc ; point at the redirection and memory and priority table
                    bsr       RunKeywords     ; run any redirection memory or priority modifiers
                    stx       <paramptr       ; save the end of the pathname and modifiers
ParsePathDone       rts                       ; return

ParseOneName        os9       F$PrsNam        ; parse a pathname element
                    bcc       PastPathName    ; branch if it was a valid name
                    lda       ,x+             ; get the first character
                    cmpa      #'.             ; is it a period
                    bne       BadPathNameErr  ; branch if not as it is a bad name
                    cmpa      ,x+             ; is it a double period
                    beq       PathNameOK      ; branch to leave X past the double period
                    leay      -1,x            ; point past the single period
PastPathName        leax      ,y              ; move X past the name
PathNameOK          clra                      ; no error
                    rts                       ; return

BadPathNameErr      comb                      ; flag an error
                    leax      -1,x            ; back up to the bad character
                    ldb       #E$BPNam        ; bad path name
                    rts                       ; return the error

* Entry: Y = pointer to a command table such as CmdList
RunKeywords         bsr       CheckSeparator  ; skip separators before the next keyword
                    pshs      y               ; save the command table pointer
                    bsr       MatchKeyword    ; look for a keyword from the table
                    bcs       NoKeyword       ; branch if none was found
                    ldd       ,y              ; get the routine offset
                    jsr       d,y             ; run the routine for the keyword
                    puls      y               ; restore the command table pointer
                    bcc       RunKeywords     ; branch to look for more keywords if no error
                    rts                       ; return the routine error

NoKeyword           clra                      ; no error
                    lda       ,x              ; return the character that was not a keyword
                    puls      pc,y            ; restore the command table pointer and return

* start searching at the beginning of the current command list
* for looking for single character modifiers
RestartCharList     puls      y               ; discard the advanced list pointer
FindListChar        pshs      y               ; save the start of the character list
                    lda       ,x+             ; get the next command line character
ListCharLoop        tst       ,y              ; reached the end of the list
                    bmi       RestartCharList ; branch to restart the list with the next character
                    cmpa      #'"             ; is it a double quote
                    bne       CompareListChar ; branch if not
SkipQuoteLoop       lda       ,x+             ; get the next quoted character
                    cmpa      #C$CR           ; reached the end of line
                    beq       ListCharDone    ; branch to return the carriage return
                    cmpa      #'"             ; is it the closing double quote
                    bne       SkipQuoteLoop   ; branch to keep skipping if not
                    lda       ,x+             ; get the character after the quotes
CompareListChar     cmpa      ,y+             ; is it the current list character
                    bne       ListCharLoop    ; branch to try the next list entry if not
ListCharDone        puls      pc,y            ; return with the character found

* Exit: carry clear after spaces or commas or at a modifier, set otherwise
CheckSeparator      pshs      x               ; save the line pointer
                    lda       ,x+             ; get the next line character
                    cmpa      #C$SPAC         ; is it a space
                    beq       GotSeparator    ; branch to skip spaces if so
                    cmpa      #',             ; is it a comma
                    beq       GotSeparator    ; branch to skip spaces if so
                    leax      >SingleModChars,pc ; point at the sorted modifier characters
ModCharLoop         cmpa      ,x+             ; compare with the next modifier
                    bhi       ModCharLoop     ; branch while the character is greater
                    puls      pc,x            ; restore the line pointer with carry clear if a modifier

GotSeparator        leas      2,s             ; discard the saved line pointer
SkipToNonSpace      lda       #C$SPAC         ; get a space
SkipSpaceLoop       cmpa      ,x+             ; is it a space
                    beq       SkipSpaceLoop   ; branch to skip it if so
                    leax      -1,x            ; back up to the first non-space character
* ; (first pass) comes here
CmdSEMI             andcc     #^Carry         ; no error
                    rts                       ; return

* match a keyword from the command table at Y against the line at X
MatchKeyword        pshs      y,x             ; save the command table and line pointers
                    leay      2,y             ; skip the first routine offset
TryKeywordLoop      ldx       ,s              ; start at the saved line pointer
KeyCharLoop         lda       ,x+             ; get the next line character
                    lbsr      ToUpperCase     ; make it uppercase
                    eora      ,y+             ; compare with the keyword character
                    lsla                      ; move the end of keyword bit into carry
                    bne       NextKeyword     ; branch to the next keyword if different
                    bcc       KeyCharLoop     ; branch until the last keyword character
                    lda       -$01,y          ; get the last keyword character again
                    cmpa      #'|+$80         ; is it the pipe
                    beq       KeywordFound    ; branch as no separator is needed
                    cmpa      #'^+$80         ; is it the caret
                    beq       KeywordFound    ; branch as no separator is needed
                    cmpa      #'A+$80         ; is it any other special character
                    blo       KeywordFound    ; branch as no separator is needed
                    bsr       CheckSeparator  ; skip the separator after a word keyword
                    bcs       NextKeyword     ; branch if not followed by a separator or modifier
KeywordFound        clra                      ; no error
                    puls      pc,y,d          ; return with Y past the keyword and X at the next character

NextKeyword         leay      -1,y            ; back up to the mismatched character
SkipKeyLoop         lda       ,y+             ; get a keyword character
                    bpl       SkipKeyLoop     ; branch until the end of the keyword
                    sty       2,s             ; save the pointer to the next routine offset
                    ldd       ,y++            ; get the routine offset
                    bne       TryKeywordLoop  ; branch to try the next keyword unless the table ended
                    comb                      ; flag that no keyword matched
                    puls      pc,y,x          ; restore the pointers and return

StartupName         fcc       'startup'       ; the startup file name
                    fcb       C$CR            ; terminates the parameter

* create a child shell to run the startup file
CmdSTARTUP                                    ; run the startup file in a child shell
                    pshs      u,y,x           ; save the registers
                    leax      ShellName,pc    ; point at the Shell module name
                    leau      StartupName,pc  ; point at the startup parameter
                    ldy       #CmdSTARTUP-StartupName ; size of the parameter
                    ifgt      Level-1         ; Level 2 shell needs more data memory
                    ldd       #(Prgrm+Objct)*256+$1F ; program object module with 31 pages of data
                    else
                    ldd       #(Prgrm+Objct)*256+$02 ; program object module with two pages of data
                    endc
                    os9       F$Fork          ; fork a shell to run the startup file
                    bcs       StartupDone     ; branch if that failed
                    os9       F$Wait          ; wait until the startup file has finished
StartupDone         puls      u,y,x           ; restore the registers
                    clrb                      ; no error
                    rts                       ; return

* EX command
CmdEX               lbsr      ParsePathname   ; check for a module name
                    bcs       ExNoModule      ; branch if there is none
                    clra                      ; standard input path
                    bsr       CloseStdPath    ; close it
                    bsr       CloseNextStdPath ; close standard output
                    bsr       CloseNextStdPath ; close standard error
                    lbsr      FindEndOfLine   ; find the end of the line
                    leax      1,x             ; point past the carriage return
                    tfr       x,d             ; copy the end pointer for the subtraction
                    subd      <paramptr       ; size of the parameters for the new program
                    std       <paramsize      ; save it
                    lbsr      SetForkRegs     ; find the module to chain to and its parameters
                    leas      >chainstack,u   ; move the stack to the end of the direct page
                    os9       F$Chain         ; chain to the new program
                    lbra      ExitOrRestart   ; chain failed so handle the error

ExNoModule          clrb                      ; no error
                    lbra      LogEndExit      ; close the log file and exit the shell

CloseNextStdPath    inca                      ; next standard path number
CloseStdPath        pshs      a               ; save the path number
                    lbra      DropSavedPath   ; close the path if it is open

* CHX and CX commands
CmdCHX              clr       <pxdvalid       ; the execution directory name is no longer valid
                    lda       #DIR.+EXEC.     ; execution directory mode
                    os9       I$ChgDir        ; make it the execution directory
                    rts                       ; return

* CHD and CD commands
CmdCHD              lda       #DIR.+READ.     ; read access fixes the original update mode
                    os9       I$ChgDir        ; change the data directory
                    bcs       ChdDone         ; branch if that failed
                    clr       <pwdvalid       ; the data directory name is no longer valid
                    tst       <cwdshown       ; does the prompt show the current directory
                    beq       ChdDone         ; branch if not
                    bsr       RebuildPrompt   ; rebuild the shell prompt
ChdDone             rts                       ; return

* L command - logging on
CmdL                lda       #$01            ; turn logging on
                    bra       SetLogging      ; go store the flag

* -L command - logging off
CmdNL               clra                      ; turn logging off
SetLogging          sta       <logenabled     ; store the logging flag
                    rts                       ; return

* P command - prompting on
CmdP                clra                      ; turn prompting on
                    bra       SetPrompting    ; go store the flag

* -P command - prompting off
CmdNP               lda       #$01            ; turn prompting off
SetPrompting        sta       <noprompt       ; store the prompting flag
                    rts                       ; return

* T command - echo input on
CmdT                lda       #$01            ; turn echo of input on
                    bra       SetEcho         ; go store the flag

* -T command - echo input off
CmdNT               clra                      ; turn echo of input off
SetEcho             sta       <echoon         ; store the echo flag
                    rts                       ; return

* V command - turn variable expansion on
CmdV                clra                      ; turn variable expansion on
                    bra       SetVarExpand    ; go store the flag

* -V command - turn variable expansion off
CmdNV               lda       #$01            ; turn variable expansion off
SetVarExpand        sta       <noexpand       ; store the variable expansion flag
                    rts                       ; return

* X command - kill the shell when an error occurs on
CmdX                lda       #$01            ; kill the shell on an error
                    bra       SetKillOnErr    ; go store the flag

* -X command - kill the shell when an error occurs off
CmdNX               clra                      ; do not kill the shell on an error
SetKillOnErr        sta       <exitonerror    ; store the kill on error flag
                    rts                       ; return

RefreshPrompt       tst       >dateshown,u    ; does the prompt show the date
                    bne       RebuildPrompt   ; branch to rebuild it if so
                    tst       >timeshown,u    ; does the prompt show the time
                    bne       RebuildPrompt   ; branch to rebuild it if so
                    rts                       ; the prompt needs no change

RebuildPrompt       pshs      y,x             ; save the registers
                    bra       ExpandPrompt    ; rebuild the expanded shell prompt

* make the default prompt the shell prompt string
UseDefaultPrompt    puls      y               ; restore Y
                    pshs      x               ; save X
                    leax      >DefaultPrompt,pc ; point at the default prompt
                    bsr       CmdPEq          ; make it the working prompt
                    puls      pc,x            ; restore X and return

* P= (prompt set) command
* make the shell prompt string (default or user specified)
* Entry: X = pointer to the source of the new shell prompt string
CmdPEq              pshs      y               ; save Y
                    leay      >promptstr,u    ; point at the working prompt buffer
                    ldd       #C$LF*256+22    ; line feed and the maximum prompt length plus one
                    sta       ,y+             ; the prompt starts with a line feed
                    bsr       CopyQuotedWord  ; copy the prompt handling quotes
                    bra       CheckEmptyPrompt ; use the default prompt if the new one is empty

CopyQuotedWord      clr       >inquotes,u     ; start with no quoted string in progress
CopyQuotedLoop      lda       ,x+             ; get the next character of the source string
                    cmpa      #'"             ; is it a double quote
                    bne       NotQuote        ; branch if not
                    leax      1,x             ; step past the character after the quote
                    tst       >inquotes,u     ; are we already inside quotes
                    bne       CopyDone        ; branch if so since this quote closes the string
                    inc       >inquotes,u     ; note that we are now inside quotes
                    leax      -1,x            ; step back to the character just after the quote
                    bra       CopyQuotedLoop  ; go check the next character

NotQuote            cmpa      #C$CR           ; is it a carriage return
                    beq       CopyDone        ; branch if so since the string has ended
                    cmpa      #C$SPAC         ; is it a space
                    beq       GotSpaceSemi    ; branch if so to see if it is quoted
                    cmpa      #';             ; is it a semicolon
                    bne       StoreChar       ; branch if not to store it
* semicolon or space found
GotSpaceSemi        tst       >inquotes,u     ; are we inside quotes
                    beq       CopyDone        ; branch if not since the separator ends the string
StoreChar           tstb                      ; is the destination full
                    beq       CopyQuotedLoop  ; branch if so to skip the character but keep parsing
                    decb                      ; count one more character used
                    sta       ,y+             ; store the character in the destination
                    bra       CopyQuotedLoop  ; go get the next character

CopyDone            clr       ,y              ; end the destination with a NUL
                    leax      -1,x            ; step back to the character that ended the string
                    rts                       ; return to the caller

CheckEmptyPrompt    cmpb      #22             ; was the prompt empty with the count untouched
                    beq       UseDefaultPrompt ; branch if so to use the default prompt
                    pshs      x               ; save the pointer to the end of the source prompt

* create the expanded shell prompt from the shell prompt string
ExpandPrompt        leay      >promptstr,u    ; point at the shell prompt string
                    leax      >promptlf,u     ; point at the expanded prompt buffer
                    pshs      x               ; remember where the expanded prompt starts
                    clr       >devshown,u     ; output device name not yet inserted
                    clr       >pidshown,u     ; process number not yet inserted
                    clr       >dateshown,u    ; date not yet inserted
                    clr       >timeshown,u    ; time not yet inserted
                    clr       >timeread,u     ; date and time strings not yet built
                    clr       >cwdshown,u     ; working directory not yet inserted
ExpandLoop          lda       ,y+             ; get the next character of the prompt string
                    lbeq      ExpandDone      ; branch if it is the NUL at the end
                    cmpa      #'#             ; does it ask for the process number
                    bne       NotProcessNum   ; branch if not
* process number
                    tst       >pidshown,u     ; has the process number been inserted already
                    bne       ExpandLoop      ; branch if so since it appears only once
                    inc       >pidshown,u     ; note that the process number is inserted
                    ldd       >procnumtext,u  ; get the two digit process number
                    std       ,x++            ; put it in the expanded prompt
                    bra       ExpandLoop      ; go get the next prompt character

NotProcessNum       cmpa      #'@             ; does it ask for the output device name
                    beq       DoDeviceName    ; branch if so
                    cmpa      #$E0            ; or the alternative marker with the high bit set
                    bne       NotDeviceName   ; branch if not
* standard output path device name
DoDeviceName        tst       >devshown,u     ; has the device name been inserted already
                    bne       ExpandLoop      ; branch if so since it appears only once
                    ldd       #$01*256+SS.DevNm ; ask for the device name of standard output
                    os9       I$GetStt        ; copy the name into the expanded prompt
                    bcs       ExpandLoop      ; branch if that failed to leave it out
                    inc       >devshown,u     ; note that the device name is inserted
FindNameEnd         lda       ,x+             ; get a character of the device name
                    bpl       FindNameEnd     ; branch until the last one with the high bit set
                    anda      #$7F            ; clear the high bit of the last character
                    sta       -1,x            ; put the plain character back
                    bra       ExpandLoop      ; go get the next prompt character

NotDeviceName       cmpa      #'$             ; does it ask for the working directory
                    bne       NotWorkDir      ; branch if not
* current working directory
                    tst       <cwdshown       ; has the working directory been inserted already
                    bne       ExpandLoop      ; branch if so since it appears only once
                    inc       <cwdshown       ; note that the working directory is inserted
                    lda       #$01            ; ask for the directory name without printing it
                    sta       <pwdquiet       ; set the quiet flag for the directory name routine
                    lbsr      WorkDirPath     ; work out the name of the working directory
                    tstb                      ; did that succeed
                    lbne      ExpandLoop      ; branch if not to leave it out
                    pshs      y               ; save the prompt string pointer
                    ldy       <pwdptr         ; point at the working directory name
* copy a string: Y = source string pointer, X = prompt buffer pointer
CopyToPrompt        lda       ,y+             ; get a character of the inserted text
                    sta       ,x+             ; put it in the expanded prompt
                    cmpa      #C$CR           ; was it the carriage return at the end
                    bne       CopyToPrompt    ; branch if not to copy the next one
                    leax      -1,x            ; step back over the carriage return
                    puls      y               ; restore the prompt string pointer
                    bra       ExpandLoop      ; go get the next prompt character

NotWorkDir          cmpa      #'(             ; does it ask for the current date
                    bne       NotDate         ; branch if not
* current date
                    tst       >dateshown,u    ; has the date been inserted already
                    bne       ExpandLoop      ; branch if so since it appears only once
                    inc       >dateshown,u    ; note that the date is inserted
                    bsr       GetDateTime     ; build the date and time strings
                    pshs      y               ; save the prompt string pointer
                    leay      >datetext,u     ; point at the date string
                    bra       CopyToPrompt    ; go copy it into the expanded prompt

NotDate             cmpa      #')             ; does it ask for the current time
                    bne       StoreRaw        ; branch if not to store the character as it is
* current time
                    tst       >timeshown,u    ; has the time been inserted already
                    lbne      ExpandLoop      ; branch if so since it appears only once
                    inc       >timeshown,u    ; note that the time is inserted
                    bsr       GetDateTime     ; build the date and time strings
                    pshs      y               ; save the prompt string pointer
                    leay      >timetext,u     ; point at the time string
                    bra       CopyToPrompt    ; go copy it into the expanded prompt

StoreRaw            sta       ,x+             ; store the ordinary character in the expanded prompt
                    lbra      ExpandLoop      ; go get the next prompt character

ExpandDone          sta       ,x              ; end the expanded prompt with a NUL
                    tfr       x,d             ; get the end of the expanded prompt
                    subd      ,s++            ; subtract the start to get its length
                    std       >promptsize,u   ; save the length of the expanded prompt
                    puls      pc,y,x          ; restore the registers and return

* separator table for the date and time strings
DateSeparators      fcc       '//'            ; separators after the year and the month
                    fcb       C$CR            ; ends the date string
                    fcc       '::'            ; separators after the hours and the minutes
                    fcb       C$CR            ; ends the time string

* get the current date into datetext and the time into timetext
GetDateTime         pshs      y,x             ; save the prompt string and buffer pointers
                    tst       >timeread,u     ; have the strings been built already
                    bne       DateTimeDone    ; branch if so since one call does both
                    inc       >timeread,u     ; note that the strings are built
                    leax      >timepacket,u   ; point at the date and time packet buffer
                    os9       F$Time          ; get the current date and time
                    leay      >datetext,u     ; point at the date string
                    clrb                      ; start at the first separator
DateTimeLoop        lda       ,x+             ; get the next byte of the time packet
                    bsr       ByteToAscii     ; convert it to two decimal digits
                    pshs      b               ; save the separator index
                    ldd       >twodigits,u    ; get the two digits
                    std       ,y++            ; put them in the date or time string
                    puls      b               ; restore the separator index
                    pshs      y               ; save the string pointer
                    leay      >DateSeparators,pc ; point at the separator table
                    lda       b,y             ; get the separator for this field
                    puls      y               ; restore the string pointer
                    sta       ,y+             ; put the separator after the digits
                    incb                      ; move on to the next separator
                    cmpb      #6              ; have all six fields been done
                    bne       DateTimeLoop    ; branch if not to convert the next
DateTimeDone        puls      pc,y,x          ; restore the pointers and return

ByteToAscii         pshs      y,x,d           ; save the registers
                    leay      >SaveTwoDigits,pc ; point at the routine that keeps the digits
                    lbra      ByteToDecimal   ; convert the byte to decimal digits

SaveTwoDigits       ldd       $04,s           ; get the tens and units digits
                    std       >twodigits,u    ; keep them for the caller
                    rts                       ; return to the converter

* search for the carriage return in the string at X
* comment lines starting with * come here
FindEndOfLine       lda       #C$CR           ; we want the carriage return
FindCRLoop          cmpa      ,x+             ; have we reached it yet
                    bne       FindCRLoop      ; branch if not to keep looking
                    cmpa      ,-x             ; point back at it and clear the carry
                    rts                       ; return to the caller

RestoreInOut        pshs      d,cc            ; save the registers and the error status
                    lda       #$01            ; restore only standard input and output
                    bra       RestoreUpTo     ; go restore them

* any errors from any of the CmdList subroutines go here
* if a child process had an error or status code it goes here (nowait
* cleared, B = status code)
RestorePaths        pshs      d,cc            ; save the error code and the flags
                    lda       #$02            ; restore all three standard paths
RestoreUpTo         sta       <lastpath       ; remember the last path to restore
                    clra                      ; start with standard input
RestoreLoop         bsr       RestorePath     ; restore this path
                    inca                      ; move on to the next path
                    cmpa      <lastpath       ; have we done the last one yet
                    bls       RestoreLoop     ; branch if not
* note: puls pc,d,cc could possibly be used here as the carry is the same
                    ror       ,s+             ; drop the saved flags keeping the carry
                    puls      pc,d            ; restore the error code and return

RestorePath         pshs      a               ; save the path number
                    tst       <closemode      ; how should the paths be restored
                    bmi       ClosePath       ; branch if we only close the path
                    bne       DropSavedPath   ; branch if we keep the redirection and drop the saved copy
                    tst       a,u             ; was this path redirected
                    beq       RestorePathDone ; branch if not since there is nothing to do
                    os9       I$Close         ; close the redirected path
                    lda       a,u             ; get the saved copy of the original path
                    os9       I$Dup           ; duplicate it back into the standard path

* close the saved copy of the path whose number is on the stack, if open
DropSavedPath       ldb       ,s              ; get the path number
                    lda       b,u             ; get the saved copy of the original path
                    beq       RestorePathDone ; branch if there is none
                    clr       b,u             ; forget the saved copy
ClosePath           os9       I$Close         ; close the path
RestorePathDone     puls      pc,a            ; restore the path number and return

WhatMsg             fcc       'WHAT?'         ; error message for a bad command line
                    fcb       C$CR            ; ends the message

PrintWhat           bsr       RestorePaths    ; restore the three standard paths
                    leax      <WhatMsg,pc     ; point at the error message
                    lbsr      WriteStdErr     ; write it to standard error
                    clrb                      ; no error number
                    coma                      ; but flag an error
                    rts                       ; return to the caller

ImmortalRestart     inc       <closemode      ; keep the current paths and drop the saved copies
                    bsr       RestorePaths    ; drop the saved copies of the standard paths
                    lda       #$FF            ; from now on just close the paths
                    sta       <closemode      ; set the restore mode
                    bsr       RestoreInOut    ; close standard input and output
                    leax      <devnamebuf,u   ; point at the device name the immortal shell started on
                    lbsr      RedirectInOut   ; reopen it as standard input and output
                    lbcs      ShellExit       ; branch if that failed to end the shell
                    lda       #$02            ; standard error
                    bsr       RestorePath     ; close it
                    lbsr      ErrToOutput     ; make standard error a copy of standard output
                    clr       <closemode      ; back to normal path restoring
                    lbra      ShowBanner      ; restart the shell

* < processing
CmdIn               ldd       #0*256+READ.    ; standard input opened for reading
                    orb       <scriptmode     ; add the execution directory flag for a script
                    bra       RedirectPath    ; go redirect it

* >> processing
CmdErr              ldd       #2*256+C$CR     ; standard error and a carriage return
                    stb       -$02,x          ; end the command line at the redirection
                    bra       RedirectWrite   ; go open it for writing

* > processing
CmdOut              lda       #$01            ; standard output
RedirectWrite       ldb       #WRITE.         ; open it for writing
                    bra       RedirectPath    ; go redirect it

* if from Z= or I=, A = 0 and B = 3 (UPDAT.)
RedirectNoCR        tst       a,u             ; has this path been redirected already
                    bne       PrintWhat       ; branch if so to complain
                    pshs      d               ; save the path number and the mode
                    tst       <closemode      ; are we only reopening closed paths
                    bmi       OpenRedirect    ; branch if so since there is no original to save
                    bra       SaveStdPath     ; go save the original path

RedirectPath        tst       a,u             ; has this path been redirected already
                    bne       PrintWhat       ; branch if so to complain
                    pshs      d               ; save the path number and the mode
                    ldb       #C$CR           ; get a carriage return
                    stb       -$01,x          ; end the command line at the redirection

SaveStdPath         os9       I$Dup           ; make a copy of the original standard path
                    lbcs      RedirectDone    ; branch if that failed
                    ldb       ,s              ; get the path number
                    sta       b,u             ; keep the copy so the path can be restored
                    lda       ,s              ; get the path number again
                    os9       I$Close         ; close the standard path to free its number

OpenRedirect        lda       1,s             ; get the open mode
                    bmi       DupRedirect     ; branch if we copy another standard path
                    ldb       ,s              ; get the path number
                    lbsr      CheckStdName    ; is the name one of the standard paths
                    tsta                      ; did it give a path to copy
                    bpl       OpenByName      ; branch if not to open the name
DupRedirect         anda      #$0F            ; keep just the path number
                    os9       I$Dup           ; copy it into the freed standard path
                    bra       RedirectDone    ; go finish

OpenByName          ldb       #PREAD.+WRITE.+READ. ; attributes for a new file
                    bita      #WRITE.         ; is it opened for writing
                    bne       OpenWritePath   ; branch if so to create or open the file
                    pshs      a               ; save the open mode
                    ldd       ,x              ; get the first two characters of the name
                    andb      #$5F            ; make the second one uppercase
                    cmpd      #'/*256+'W      ; is it a window device
                    puls      a               ; restore the open mode
                    bne       OpenForRead     ; branch if not
                    ora       #WRITE.         ; open the window for update
                    os9       I$Open          ; open it as the standard path
                    bcs       RedirectDone    ; branch if that failed
                    pshs      x               ; save the name pointer
                    leax      >NulByte,pc     ; point at a NUL
                    ldy       #$0001          ; write one byte
                    clra                      ; to standard input
                    os9       I$Write         ; write the NUL to the new window
                    puls      x               ; restore the name pointer
                    bra       RedirectDone    ; go finish

OpenForRead         os9       I$Open          ; open the file as the standard path
                    bra       RedirectDone    ; go finish

OpenOutFile         pshs      d               ; save the open mode and attributes
OpenWritePath       stb       <createattr     ; remember the attributes in case it is created
                    ldb       ,x              ; get the first character of the name
                    cmpb      #'+             ; does a plus ask to append
                    bne       NotAppend       ; branch if not
                    leax      $01,x           ; skip the plus
                    os9       I$Open          ; open the existing file
                    bcs       CheckOpenErr    ; branch if that failed
                    pshs      u,x             ; save the registers that get stat uses
                    ldb       #SS.Size        ; ask for the file size
                    os9       I$GetStt        ; get the size of the file
                    os9       I$Seek          ; move to the end of the file
                    bra       SetFileSize     ; go set the size

NotAppend           cmpb      #'-             ; does a minus ask to overwrite
                    bne       CreateFile      ; branch if not to create a new file
                    leax      1,x             ; skip the minus
                    os9       I$Open          ; open the existing file
                    bcs       CheckOpenErr    ; branch if that failed
                    pshs      u,x             ; save the registers that set stat uses
                    ldx       #$0000          ; a size of zero
                    tfr       x,u             ; for both halves
SetFileSize         ldb       #SS.Size        ; set the file size
                    os9       I$SetStt        ; to the end or to zero
                    puls      u,x             ; restore the registers
                    bra       RedirectDone    ; go finish

CheckOpenErr        cmpb      #E$PNNF         ; was the file not there
                    beq       CreateFile      ; branch if so to create it
                    orcc      #Carry          ; otherwise flag the error
                    bra       RedirectDone    ; go finish

CreateFile          ldb       <createattr     ; get the attributes for the new file
                    os9       I$Create        ; create the file as the standard path

RedirectDone        sta       <workpath       ; leave the path number for the caller
                    stb       1,s             ; return the error code in B
                    lda       #$00            ; clear the register without touching the carry
                    sta       <scriptmode     ; clear the script execution flag
                    puls      pc,d            ; restore the registers and return

RedirectInUpd       ldd       #0*256+UPDAT.   ; standard input opened for update
                    lbra      RedirectNoCR    ; go redirect it

* <>>> processing
CmdIOE              lda       #C$CR           ; get a carriage return
                    sta       -$04,x          ; end the command line at the redirection
* I= and Z= both come here straight away
RedirectAll         bsr       RedirectInOut   ; redirect standard input and output
                    bcc       ErrToOutput     ; branch if that worked to redirect standard error too
RedirectExit        rts                       ; return to the caller

* <> processing
CmdIO               lda       #C$CR           ; get a carriage return
                    sta       -$02,x          ; end the command line at the redirection

RedirectInOut       bsr       RedirectInUpd   ; redirect standard input for update
                    bcs       RedirectExit    ; branch if that failed
                    ldd       #$0180          ; make standard output a copy of standard input
                    lbra      RedirectNoCR    ; go redirect it

* <>> processing
CmdIE               lda       #C$CR           ; get a carriage return
                    sta       -$03,x          ; end the command line at the redirection
                    bsr       RedirectInUpd   ; redirect standard input for update
                    bcs       RedirectExit    ; branch if that failed
                    ldd       #$0280          ; make standard error a copy of standard input
                    lbra      RedirectNoCR    ; go redirect it

* >>> processing
CmdOE               lda       #C$CR           ; get a carriage return
                    sta       -$03,x          ; end the command line at the redirection
                    ldd       #1*256+WRITE.   ; standard output opened for writing
                    lbsr      RedirectNoCR    ; redirect it
                    bcs       RedirectExit    ; branch if that failed
ErrToOutput         ldd       #$0281          ; make standard error a copy of standard output
                    lbra      RedirectNoCR    ; go redirect it

CheckStdName        pshs      x,d             ; save the name pointer and the path numbers
                    ldd       ,x++            ; get the first two characters of the name
                    cmpd      #'/*256+'0      ; is it below /0
                    bcs       NotStdName      ; branch if so since it is an ordinary name
                    cmpd      #'/*256+'2      ; is it above /2
                    bhi       NotStdName      ; branch if so since it is an ordinary name
                    pshs      x,d             ; save the name pointer and the characters
                    lbsr      CheckSeparator  ; does a separator follow the name
                    puls      x,d             ; restore the name pointer and the characters
                    bcs       NotStdName      ; branch if not since it is an ordinary name
                    andb      #$03            ; turn the digit into a path number
                    cmpb      1,s             ; is it the path being redirected
                    bne       OpenStdDevice   ; branch if not
                    ldb       b,u             ; get the saved copy of the original path
UseStdPath          orb       #$80            ; flag that this path should be copied
                    stb       ,s              ; return it in A
                    puls      d               ; get the path to copy and the path number
                    leas      2,s             ; keep the pointer past the name
                    rts                       ; return to the caller

NotStdName          puls      pc,x,d          ; restore the name pointer and return

OpenStdDevice       tst       $01,s           ; is the path being redirected standard input
                    bne       UseStdPath      ; branch if not to copy the standard path
                    pshs      x               ; save the pointer past the name
                    tfr       b,a             ; the standard path whose device we want
                    leax      >pwddevname,u   ; point at the buffer for the device name
                    ldb       #'/             ; a device name starts with a slash
                    stb       ,x+             ; put it in the buffer
                    ldb       #SS.DevNm       ; ask for the device name
                    os9       I$GetStt        ; get the device name of that path
                    bcs       OpenStdDone     ; branch if that failed
                    leax      -1,x            ; step back to include the slash
                    lda       #UPDAT.         ; open the device for update
                    os9       I$Open          ; open it as standard input
OpenStdDone         puls      x               ; restore the pointer past the name
                    leas      6,s             ; drop the saved registers and our return address
                    lbra      RedirectDone    ; finish for the redirection routine

TrueMsg             fcc       'TRUE '         ; answer printed when an IF test passes
NewlineMsg          fcb       C$CR            ; ends both messages
FalseMsg            fcc       'FALSE'         ; answer printed when an IF test fails
                    fcb       C$CR            ; ends the message

CmdIF               lda       ,x+             ; get the first character after IF
                    cmpa      #'[             ; is it an opening bracket
                    bne       IfNotBracket    ; branch if not
                    lbsr      NextNonSpace    ; skip the spaces after the bracket
IfNotBracket        cmpa      #'-             ; is it an option
                    lbne      IfCompare       ; branch if not to try the comparisons
                    ldb       ,x+             ; get the option letter
                    lbsr      NextNonSpace    ; skip the spaces after it
                    leax      -$01,x          ; step back to the first character after them
                    tfr       b,a             ; move the option letter to A
                    lbsr      ToUpperCase     ; make it uppercase
                    cmpa      #'Y             ; is it the yes or no question
                    bne       IfFileTest      ; branch if not to try the file tests
IfAskLoop           pshs      x               ; save the command line pointer
                    leax      >linebuf,u      ; point at the temporary buffer
                    ldy       #$0001          ; read one character
                    lda       #$02            ; from standard error
                    os9       I$Read          ; read the answer
                    lbcs      IfSyntaxErr     ; branch if that failed
                    lda       ,x              ; get the character read
                    puls      x               ; restore the command line pointer
                    lbsr      ToUpperCase     ; make it uppercase
                    cmpa      #'Y             ; is it Y
                    beq       IfGotAnswer     ; branch if so
                    cmpa      #'N             ; is it N
                    bne       IfAskLoop       ; branch if not to read another key
IfGotAnswer         pshs      a               ; save the answer
                    leax      >NewlineMsg,pc  ; point at a carriage return
                    lda       #$02            ; to standard error
                    ldy       #$0001          ; write one byte
                    os9       I$WritLn        ; end the line after the answer
                    puls      a               ; restore the answer
                    clrb                      ; clear the error code
                    cmpa      #'Y             ; was it Y
                    beq       IfTrue          ; branch if so to answer true
                    bra       IfFalse         ; otherwise answer false

IfFileTest          clrb                      ; start with no access mode bits for a plain file test
                    cmpa      #'F             ; is it the plain file existence test
                    beq       TryFileOpen     ; yes so open with no access mode
                    cmpa      #'E             ; is it the execution directory test
                    bne       IfNotExec       ; branch if not
                    orb       #EXEC.          ; open relative to the execution directory
                    bra       TryFileOpen     ; go and try the open

IfNotExec           cmpa      #'R             ; is it the readable test
                    bne       IfNotRead       ; branch if not
                    orb       #READ.          ; open for reading
                    bra       TryFileOpen     ; go and try the open

IfNotRead           cmpa      #'W             ; is it the writable test
                    bne       IfNotWrite      ; branch if not
                    orb       #WRITE.         ; open for writing
                    bra       TryFileOpen     ; go and try the open

IfNotWrite          cmpa      #'D             ; is it the directory test
                    lbne      IfSyntaxErr     ; no other test letter is legal
                    orb       #DIR.           ; open as a directory
TryFileOpen         tfr       b,a             ; the access mode goes in A for the open
                    os9       I$Open          ; try to open the file with that mode
                    bcs       IfFalse         ; branch if it is not there or not allowed
                    os9       I$Close         ; it was there so close it again
                    bra       IfTrue          ; and the condition is true

IfFalse             lda       #$02            ; state two means the condition is false
                    sta       <ifstate        ; skip lines until ELSE or ENDIF
                    leax      >FalseMsg,pc    ; point at the FALSE message
                    bra       EchoIfResult    ; go and echo it

IfTrue              clr       <ifstate        ; state zero means the condition is true
                    leax      >TrueMsg,pc     ; point at the TRUE message
EchoIfResult        tst       <echoon         ; is command echo on
                    beq       CmdTHEN         ; branch if not
                    ldy       #6              ; the message is six bytes with its carriage return
                    lda       #$02            ; to the standard error path
                    os9       I$WritLn        ; show the result of the IF
CmdTHEN             leax      >linebuf,u      ; point at the temporary buffer
                    lda       #C$CR           ; make it an empty line so the rest is ignored
                    sta       ,x              ; so nothing more on this line is parsed
                    clrb                      ; no error
                    rts                       ; return

NextNonSpace        lda       ,x+             ; get the next character from the line
                    cmpa      #C$SPAC         ; is it a space
                    beq       NextNonSpace    ; keep skipping spaces
                    rts                       ; return with the first nonspace character in A

TestCompareOp       cmpa      #'=             ; is it an equals sign
                    bne       NotEqualSign    ; branch if not
                    lda       <ifoperator     ; get the comparison operator bits so far
                    ora       #$01            ; add the equal to bit
                    bra       SaveCompareOp   ; go and save them

NotEqualSign        cmpa      #'<             ; is it a less than sign
                    bne       NotLessSign     ; branch if not
                    lda       <ifoperator     ; get the comparison operator bits so far
                    ora       #$02            ; add the less than bit
                    bra       SaveCompareOp   ; go and save them

NotLessSign         cmpa      #'>             ; is it a greater than sign
                    bne       NotCompareOp    ; branch if not
                    lda       <ifoperator     ; get the comparison operator bits so far
                    ora       #$04            ; add the greater than bit
SaveCompareOp       sta       <ifoperator     ; save the comparison operator bits
                    clra                      ; clear carry to say it was an operator
                    rts                       ; return

NotCompareOp        coma                      ; set carry to say it was not an operator
                    rts                       ; return

IfCompare           cmpa      #'+             ; is it a numeric comparison
                    bne       NotNumeric      ; branch if not
                    inc       <numcompare     ; flag that both sides are compared as numbers
                    bra       StartCompare    ; skip ahead

NotNumeric          leax      -1,x            ; back up to the first character of the left side
StartCompare        clr       <ifoperator     ; no comparison operator seen yet
                    pshs      u               ; save the data area pointer
                    leau      >linebuf,u      ; point at the temporary buffer for both sides
                    ldb       #180            ; clear 180 bytes of it
                    lbsr      ClearMem        ; fill it with zero bytes
                    puls      u               ; get the data area pointer back
                    leay      >linebuf,u      ; copy the left side to the temporary buffer
                    ldb       #81             ; allow up to 81 characters
CopyLeftLoop        lda       ,x+             ; get the next character from the line
                    lbsr      ToUpperCase     ; make it uppercase so case does not matter
                    sta       ,y+             ; store it in the left side buffer
                    cmpa      #C$CR           ; end of the line
                    lbeq      IfSyntaxErr     ; yes so there is no operator and that is an error
                    bsr       TestCompareOp   ; is it a comparison operator
                    bcc       GotLeftSide     ; branch if so
                    decb                      ; count one more character
                    bne       CopyLeftLoop    ; keep copying until the limit
                    lbra      IfSyntaxErr     ; the left side is too long

GotLeftSide         negb                      ; work out the length of the left side
                    addb      #81             ; from the characters left out of 81
                    stb       <leftlength     ; save the left side length
                    clra                      ; make a zero byte
                    sta       -$01,y          ; end the left side over the operator
                    lda       ,x              ; look at the character after the operator
                    bsr       TestCompareOp   ; is that an operator too
                    bcs       CopyRightSide   ; branch if not
                    leax      $01,x           ; skip the second operator character
CopyRightSide       leay      >operand2,u     ; copy the right side to its buffer
                    ldb       #81             ; allow up to 81 characters
CopyRightLoop       lda       ,x+             ; get the next character from the line
                    bsr       ToUpperCase     ; make it uppercase so case does not matter
                    sta       ,y+             ; store it in the right side buffer
                    cmpa      #C$CR           ; end of the line
                    beq       GotRightSide    ; yes so the right side is complete
                    decb                      ; count one more character
                    bne       CopyRightLoop   ; keep copying until the limit
                    bra       IfSyntaxErr     ; the right side is too long

GotRightSide        negb                      ; work out the length of the right side
                    addb      #81             ; from the characters left out of 81
                    stb       <rightlength    ; save the right side length
                    clra                      ; make a zero byte
                    sta       -$01,y          ; end the right side over the carriage return
                    tst       <numcompare     ; is it a numeric comparison
                    beq       CompareText     ; branch if not
                    leax      >workbuf,u      ; point at the numeric comparison buffers
                    ldd       #'0*256+180     ; fill 180 bytes with ASCII zero characters
FillZeroLoop        sta       ,x+             ; store a zero character
                    decb                      ; count one more
                    bne       FillZeroLoop    ; until all 180 are filled
                    leax      >linebuf,u      ; point at the left side
                    ldb       <leftlength     ; get the left side length
                    leax      b,x             ; point just past its last character
                    leay      >leftnumend,u   ; point just past the left numeric field
                    bsr       RightJustify    ; copy the left side in right justified
                    leax      >operand2,u     ; point at the right side
                    ldb       <rightlength    ; get the right side length
                    leax      b,x             ; point just past its last character
                    leay      >rightnumend,u  ; point just past the right numeric field
                    bsr       RightJustify    ; copy the right side in right justified
                    leax      >workbuf,u      ; point at the left numeric field
                    leay      >rightnumber,u  ; point at the right numeric field
                    bra       CompareSides    ; go and compare the two fields

RightJustify        lda       ,-x             ; copy a character backwards from the end
                    sta       ,-y             ; into the end of the numeric field
                    decb                      ; count one more
                    bne       RightJustify    ; until the whole side is copied
                    rts                       ; return

CompareText         leax      >linebuf,u      ; point at the left side text
                    leay      >operand2,u     ; point at the right side text
CompareSides        ldb       #80             ; compare 80 characters
CompareLoop         lda       ,x+             ; get a character from the left side
                    cmpa      ,y+             ; compare it with the right side
                    blo       LeftIsLess      ; branch if the left side is less
                    bhi       LeftIsGreater   ; branch if the left side is greater
                    decb                      ; count one more character
                    bne       CompareLoop     ; keep going while they match
                    lda       <ifoperator     ; both sides are equal so get the operator bits
                    bita      #$01            ; true if the operator includes equal to
                    bra       PickResult      ; go and set the result

LeftIsLess          lda       <ifoperator     ; the left side is less so get the operator bits
                    bita      #$02            ; true if the operator includes less than
                    bra       PickResult      ; go and set the result

LeftIsGreater       lda       <ifoperator     ; the left side is greater so get the operator bits
                    bita      #$04            ; true if the operator includes greater than
PickResult          lbne      IfTrue          ; branch if the condition holds
                    lbra      IfFalse         ; otherwise the condition is false

* convert a character to uppercase if it is a letter
ToUpperCase         cmpa      #'a             ; is it below lowercase a
                    blo       ToUpperDone     ; yes so leave it alone
                    cmpa      #'z             ; is it above lowercase z
                    bhi       ToUpperDone     ; yes so leave it alone
                    suba      #'a-'A          ; make the lowercase letter uppercase
ToUpperDone         rts                       ; return

IfSyntaxErr         comb                      ; set carry for an error
                    ldb       #$01            ; the IF line is not valid
                    lbra      ShellError      ; go to the error handler

SkipConditional     cmpa      #$03            ; is it CLRIF
                    beq       CmdCLRIF        ; yes so stop skipping
                    cmpa      #$02            ; is it ENDIF or FI
                    bne       SkipNotEndif    ; branch if not
                    dec       <iflevel        ; close one skipped nested IF
                    blt       CmdCLRIF        ; branch if that ends the IF we are skipping
                    bra       SkipLineDone    ; otherwise keep skipping

SkipNotEndif        cmpa      #$01            ; is it ELSE
                    bne       SkipNestedIf    ; branch if not
                    lda       <ifstate        ; get the IF state
                    cmpa      #$02            ; were we skipping a false condition
                    bne       SkipLineDone    ; no so keep skipping to ENDIF
                    tst       <iflevel        ; is this ELSE inside a skipped nested IF
                    beq       CmdCLRIF        ; no so start running the ELSE lines
                    bra       SkipLineDone    ; yes so keep skipping

SkipNestedIf        inc       <iflevel        ; it is an IF so count one more nested IF
                    bra       SkipLineDone    ; and keep skipping

CmdCLRIF            clr       <ifstate        ; no IF in effect
                    clr       <iflevel        ; no nested IF depth
SkipLineDone        clrb                      ; no error
                    rts                       ; return

* table of 7 bytes per entry
* the first 5 bytes are the name, high bit set and NUL padded
* byte 6 is the number of name bytes used and byte 7 is the token (0 to 3)
IfWordTable         fcs       'IF'            ; IF entry name
                    fcb       0,0,0,2,0       ; padding then length two and token zero
                    fcs       'ELSE'          ; ELSE entry name
                    fcb       0,4,1           ; padding then length four and token one
                    fcs       'ENDIF'         ; ENDIF entry name
                    fcb       5,2             ; length five and token two
                    fcs       'FI'            ; FI entry name
                    fcb       0,0,0,2,2       ; padding then length two and token two
                    fcs       'CLRIF'         ; CLRIF entry name
                    fcb       5,3             ; length five and token three
                    fcb       $ff             ; end of table marker

FindIfWord          leay      <IfWordTable,pc ; point at the IF keyword table
IfWordLoop          ldb       5,y             ; get the length of the keyword in this entry
                    os9       F$CmpNam        ; does the line start with this keyword
                    bcs       NextIfWord      ; branch if not
                    lda       6,y             ; get the token number of the keyword
                    ldb       b,x             ; get the character after the keyword
                    cmpb      #C$CR           ; is it a carriage return
                    beq       IfWordDone      ; yes so the keyword matched
                    cmpb      #C$SPAC         ; is it a space
                    beq       IfWordDone      ; yes so the keyword matched
NextIfWord          leay      7,y             ; point at the next table entry
                    lda       ,y              ; get its first character
                    cmpa      #$FF            ; is it the end of table marker
                    beq       IfWordDone      ; yes so return with A negative for no match
* note: this inca seems to be useless as F$CmpNam does not use A
                    inca                      ; not needed since the compare does not use A
                    bra       IfWordLoop      ; try this entry

CmdELSE             lda       #$01            ; state one means skip lines until ENDIF
                    sta       <ifstate        ; skip lines from the ELSE onwards
                    lbra      CmdTHEN         ; ignore the rest of the line

CmdONERR            lbsr      CheckSeparator  ; is there anything after ONERR
                    bne       DoOnErrGoto     ; branch if so
                    clr       <onerrgoto      ; ONERR alone cancels the error trap
IfWordDone          rts                       ; return

DoOnErrGoto         leay      >GotoName,pc    ; point at the GOTO keyword
                    ldb       #4              ; it is four characters long
                    os9       F$CmpNam        ; does GOTO come next
                    lbcs      PrintWhat       ; no so say WHAT
                    leax      4,x             ; skip past GOTO
                    lbsr      SkipToNonSpace  ; skip spaces before the label
                    leay      >onerrlabel,u   ; point at the error label buffer
                    lda       ,x              ; get the first character of the label
                    cmpa      #'+             ; is the label further on in the script
                    bne       SaveOnErrLabel  ; branch if not
                    sta       ,y+             ; keep the plus sign in the buffer
                    leax      1,x             ; skip past the plus sign
SaveOnErrLabel      bsr       CopyLabel       ; copy the label name to the buffer
                    inc       <onerrgoto      ; flag that an error trap is set
FindLabelEnd        lda       ,x+             ; get a character from the line
                    leay      >SingleModChars,pc ; point at the command terminator table
CheckTermLoop       cmpa      ,y+             ; is it this terminator
                    bhi       CheckTermLoop   ; not yet so try the next one
                    blo       FindLabelEnd    ; not a terminator so try the next character
                    leax      -1,x            ; point back at the terminator
                    stx       <onerrend       ; save where the label ends
                    rts                       ; return

CmdGOTO             lda       ,x              ; get the first character of the label
                    cmpa      #'+             ; is the label further on in the script
                    bne       GotoFromStart   ; branch if not
                    leax      1,x             ; skip past the plus sign
                    bra       SaveGotoLabel   ; search from here on

GotoFromStart       tst       <scriptlinked   ; is the script in a linked data module
                    beq       RewindScript    ; branch if not
                    ldy       <scriptmod      ; point at the start of the module
                    ldd       M$Exec,y        ; get the offset to the script text
                    leay      d,y             ; point at the first line of the script
                    sty       <scriptpos      ; read from the first line again
                    bra       SaveGotoLabel   ; go and save the label

RewindScript        pshs      u,x             ; save the data area and line pointers
                    clra                      ; on the standard input path
                    ldx       #$0000          ; seek to the beginning of the file
                    tfr       x,u             ; with the position high and low words both zero
                    os9       I$Seek          ; rewind the script file
                    puls      u,x             ; get the data area and line pointers back
                    lbcs      ShellError      ; branch if the seek failed
SaveGotoLabel       lbsr      SkipToNonSpace  ; skip spaces before the label
                    leay      >gotolabel,u    ; point at the GOTO label buffer
                    bsr       CopyLabel       ; copy the label name to the buffer
                    lda       #C$CR           ; end the line at the label
                    sta       ,x              ; so nothing more on this line is run
                    inc       <seekinglabel   ; flag that we are searching for a label
                    rts                       ; return

* copy a label from X to Y, ending it at the first illegal character with C$CR
* Exit: X = pointer to the start of the label name in the user's buffer
*       Y = pointer to the start of the buffer copy of the label name
CopyLabel           pshs      y,x             ; save the source and buffer pointers
                    ldb       #79             ; allow up to 78 characters
CopyLabelLoop       decb                      ; count one more character
                    beq       EndLabel        ; branch if the label is at its limit
                    lda       ,x+             ; get a character of the label
                    sta       ,y+             ; store it in the buffer
                    cmpa      #'A             ; is it a letter or above
                    bhs       CopyLabelLoop   ; yes so it belongs to the label
                    cmpa      #'0             ; is it below the digits
                    blo       EndLabel        ; yes so the label ends here
                    cmpa      #'9             ; is it a digit
                    bls       CopyLabelLoop   ; yes so it belongs to the label
EndLabel            lda       #C$CR           ; end the label with a carriage return
                    sta       -1,y            ; over the character that ended it
                    clrb                      ; no error
                    puls      pc,y,x          ; restore the pointers and return

* M= command (run a data module as a script, startup parameters only)
CmdMEq              ldb       #C$CR           ; get a carriage return
                    stb       -$01,x          ; end the command word before the module name
                    tst       <scriptlinked   ; is a script module already linked
                    bne       MEqWhat         ; yes so say WHAT
                    tst       <initdone       ; are we past the startup parameters
                    bne       MEqWhat         ; yes so M= is no longer allowed
                    lda       #Data           ; the script must be a data module
                    pshs      u,y,x           ; save the data area and line pointers
                    os9       F$Link          ; link to the named module
                    bcs       MEqLinkErr      ; branch if it is not there
                    stu       <scriptmod      ; save the start address of the module
                    sty       <scriptpos      ; save the first line of the script
                    ldd       M$Size,u        ; get the module size
                    addd      <scriptmod      ; add the start of the module
                    subd      #$0003          ; less the three byte CRC
                    std       <scriptend      ; save where the script ends
                    inc       <scriptlinked   ; flag that a script module is linked
                    puls      u,y,x           ; get the data area and line pointers back
                    leax      -$01,x          ; back up to the end of the name
                    lbra      CheckSeparator  ; go on parsing the line

MEqLinkErr          puls      u,y,x           ; get the data area and line pointers back
MEqWhat             lbra      PrintWhat       ; say WHAT

* VAR. command
CmdVAR              leay      >uservars,u     ; point at the user variables
                    lda       ,x+             ; get the character after VAR.
                    cmpa      #'?             ; is it a question mark
                    beq       ListVariables   ; yes so list all variables
                    cmpa      #'=             ; is it an equals sign
                    beq       SetVariable     ; yes so load variable zero from the line
                    cmpa      #C$SPAC         ; is it a space
                    beq       ReadVariable    ; yes so read variable zero
                    cmpa      #';             ; is it a semicolon
                    beq       ReadVariable    ; yes so read variable zero
                    cmpa      #'9             ; is it above the digits
                    bhi       ReadVariable    ; yes so read variable zero
                    cmpa      #'0             ; is it below the digits
                    bcs       ReadVariable    ; yes so read variable zero
                    suba      #'0             ; make the digit a variable number
                    ldb       #81             ; each variable is 81 bytes
                    mul                       ; work out its offset
                    leay      d,y             ; point at that variable
                    lda       ,x+             ; get the next character
                    cmpa      #'=             ; is it an equals sign
                    beq       SetVariable     ; yes so load the variable from the line
ReadVariable        leax      -$01,x          ; back up over the character just read
                    pshs      x               ; save the line pointer
                    tfr       y,x             ; point at the variable
                    ldy       #81             ; read up to 81 characters
                    lda       #$02            ; from the standard error path
                    os9       I$ReadLn        ; read the variable from the keyboard
                    puls      pc,x            ; restore the line pointer and return

SetVariable         ldb       #80             ; allow up to 80 characters
                    lbsr      CopyQuotedWord  ; copy the string into the variable
                    lda       #C$CR           ; get a carriage return
                    sta       ,y              ; end the variable with it
                    rts                       ; return

UserVarsMsg         fcb       C$LF            ; line feed before the heading
                    fcc       'User Variables :' ; heading for the user variables
                    fcb       C$CR            ; end of the heading

SubVarsMsg          fcb       C$LF            ; line feed before the heading
                    fcc       'Shell Sub Variables :' ; heading for the shell sub variables
                    fcb       C$CR            ; end of the heading

ListVariables       pshs      x               ; save the line pointer
                    clrb                      ; start at variable zero
                    leax      >UserVarsMsg,pc ; point at the user variables heading
                    bsr       ListVarSet      ; list the user variables
                    leay      >subvars,u      ; point at the shell sub variables
                    clrb                      ; start at variable zero
                    leax      >SubVarsMsg,pc  ; point at the shell sub variables heading
                    bsr       ListVarSet      ; list the shell sub variables
                    puls      pc,x            ; restore the line pointer and return

ListVarSet          pshs      y,b             ; save the variables pointer and number
                    lbsr      WriteStdErr     ; print the heading to standard error
                    puls      y,b             ; get the variables pointer and number back
ListVarLoop         pshs      y,b             ; save the variables pointer and number
                    lda       #81             ; each variable is 81 bytes
                    mul                       ; work out the offset of this one
                    leay      d,y             ; point at this variable
                    leax      >linebuf,u      ; point at the temporary buffer for the line
                    ldd       #'V*256+'A      ; get the first two characters of VAR.
                    std       ,x++            ; store them
                    ldd       #'R*256+'.      ; get the last two characters of VAR.
                    std       ,x++            ; store them
                    lda       ,s              ; get the variable number
                    adda      #'0             ; make it a digit
                    ldb       #'=             ; follow it with an equals sign
                    std       ,x++            ; store them
CopyValueLoop       lda       ,y+             ; get a character of the variable
                    sta       ,x+             ; copy it to the line
                    cmpa      #C$CR           ; end of the variable
                    bne       CopyValueLoop   ; branch if not
                    leax      >linebuf,u      ; point at the line
                    ldy       #87             ; write up to 87 characters
                    lda       #$01            ; to the standard output path
                    os9       I$WritLn        ; show the variable
                    puls      y,b             ; get the variables pointer and number back
                    bcs       ListVarErr      ; branch if the write failed
                    incb                      ; next variable number
                    cmpb      #10             ; are all ten done
                    bcs       ListVarLoop     ; branch if not
                    rts                       ; return

ListVarErr          puls      y               ; drop the return address of the listing
                    puls      pc,x            ; restore the line pointer and return the error

* INC. command (increment a shell variable by one)
CmdINC              bsr       ReadVarNumber   ; get the variable value as a number
                    lbcs      ShellError      ; branch if that failed
                    addd      #$0001          ; add one to it
                    bra       StoreVarNumber  ; go and store it back

* DEC. command (decrement a shell variable by one)
CmdDEC              bsr       ReadVarNumber   ; find the variable and read its number
                    lbcs      ShellError      ; branch if that failed
                    subd      #$0001          ; count it down by one
StoreVarNumber      bsr       FormatDecimal   ; write the number back as five digits
                    lda       #C$CR           ; terminate the variable
                    sta       $05,y           ; after its five digits
                    ldx       <nextptr        ; point past the variable name on the command line
                    clrb                      ; no error
                    rts                       ; return

ReadVarNumber       inc       <allowzero      ; allow a zero result in later number parsing
                    leay      >uservars,u     ; point at the shell variables
                    lda       ,x+             ; get the variable number
                    stx       <nextptr        ; save the parse pointer past it
                    cmpa      #'0             ; below the digit zero
                    bcs       BadVarName      ; branch if so as it is no variable
                    cmpa      #'9             ; above the digit nine
                    bhi       BadVarName      ; branch if so as it is no variable
                    suba      #'0             ; turn the digit into the variable number
                    ldb       #81             ; each variable is 81 bytes long
                    mul                       ; find the offset of this one
                    leay      d,y             ; point at its contents
                    tfr       y,x             ; read the number from there
                    bra       ParseDecimal    ; go read it

BadVarName          leas      2,s             ; discard our return address
                    lbra      PrintWhat       ; report WHAT to the command caller

ParseDecimal        pshs      y               ; keep the start of the variable
                    leas      -$05,s          ; make a five byte work area
                    tfr       s,y             ; point at it
                    clr       $03,y           ; start the total at zero
                    clr       $04,y           ; both bytes of it
ParseDigitLoop      clr       $02,y           ; clear the high byte for the addition below
                    lda       ,x+             ; get the next character
                    suba      #'0             ; turn a digit into its value
                    cmpa      #$09            ; is it a decimal digit
                    bhi       GotNonDigit     ; branch if not as the number has ended
                    pshs      a               ; keep the digit value
                    lda       #10             ; ten times
                    ldb       $03,y           ; the high byte of the total
                    mul                       ; multiply
                    std       ,y              ; keep that product
                    lda       $04,y           ; get the low byte of the total
                    ldb       #10             ; ten times
                    mul                       ; multiply
                    addd      $01,y           ; add the low byte of the high product shifted up
                    std       $01,y           ; keep the total times ten
                    clra                      ; clear the high byte of the digit
                    puls      b               ; get the digit value back
                    addd      $01,y           ; add it to the total times ten
                    std       $03,y           ; save the new total
                    bra       ParseDigitLoop  ; go for the next digit

GotNonDigit         ldd       3,y             ; return the total
                    leas      5,s             ; discard the work area
                    puls      pc,y            ; restore the start of the variable and return

* powers of ten for converting a two byte number to ASCII
PowersOfTen         fdb       10000           ; ten thousands
                    fdb       1000            ; thousands
                    fdb       100             ; hundreds
                    fdb       10              ; tens
                    fdb       1               ; units
                    fdb       0               ; end of the table

FormatDecimal       pshs      y,x,d           ; save the registers
                    pshs      b               ; make room for the digit character
                    leax      >PowersOfTen,pc ; point at the powers of ten
FormatDigitLoop     pshs      d               ; keep the number
                    ldb       #'/             ; one below the digit zero
                    stb       2,s             ; start the digit there
                    puls      d               ; get the number back
CountDigitLoop      inc       ,s              ; count one more of this power
                    subd      ,x              ; take the power off
                    bcc       CountDigitLoop  ; branch while the number is not used up
                    addd      ,x++            ; undo the last subtraction and move to the next power
                    pshs      d               ; keep the remainder
                    ldb       $02,s           ; get the digit
                    stb       ,y+             ; add it to the variable
                    lda       $01,x           ; see if the next power is the end of the table
                    puls      d               ; get the remainder back leaving the flags
                    bne       FormatDigitLoop ; branch if there are more digits to do
                    puls      b               ; discard the digit character
                    puls      pc,y,x,d        ; restore the registers and return

* PAUSE command - may display a text message, then waits for a key press or
* a mouse button (Level 2 only)
CmdPAUSE            ldy       #394            ; write up to 394 characters of the message
                    lda       #$02            ; on standard error
                    os9       I$WritLn        ; display the message
                    lbcs      ShellError      ; branch if that failed
                    tfr       y,d             ; get the number of characters written
                    leax      d,x             ; point past them
                    leax      -1,x            ; point at the last character written
                    pshs      x               ; keep it as the new parse pointer
                    ldd       #$02*256+SS.SSig ; ask standard error to signal when a key is pressed
                    ldx       #$000A          ; with signal 10
                    os9       I$SetStt        ; set up the key signal
                    lbcs      ShellError      ; branch if that failed
                    ifgt      Level-1         ; Level 2 only
                    ldb       #SS.MsSig       ; and on a mouse button press
                    os9       I$SetStt        ; set up the button signal
                    lbcs      ShellError      ; branch if that failed
                    endc
                    ldx       #$0000          ; sleep until one of the signals arrives
                    os9       F$Sleep         ; wait for the key or button
                    ldb       #SS.Relea       ; then release the signals
                    os9       I$SetStt        ; on standard error
                    clrb                      ; no error
                    puls      pc,x            ; return with the parse pointer after the message

* parse PATH= and add the paths to the PATH= buffer list
CmdPATHEq                                     ; set the paths searched for commands
                    pshs      x               ; keep the pointer to the text after PATH=
                    lda       ,x              ; get the first character
                    cmpa      #'?             ; is it a question mark
                    beq       ShowPaths       ; branch if so to list the current paths
                    pshs      u               ; keep the data area pointer
                    leau      >execpaths,u    ; point at the PATH= buffer
PathEntryLoop       lda       ,x+             ; get a character of the next path
                    cmpa      #C$SPAC         ; is it a space
                    beq       PathEntryLoop   ; branch if so to skip spaces before the path
                    sta       ,u+             ; start the path with it
PathCharLoop        leay      >SingleModChars,pc ; point at the command modifier characters
ModifierScanLoop    cmpa      ,y+             ; is it this modifier
                    bhi       ModifierScanLoop ; branch while the character sorts after it
                    beq       PathListEnd     ; branch if a modifier ends the path list
                    lda       ,x+             ; get the next character of the path
                    sta       ,u+             ; add it to the buffer
                    cmpa      #C$SPAC         ; is it a space
                    bne       PathCharLoop    ; branch if not to check it against the modifiers
                    lda       #C$CR           ; a space ends one path
                    sta       -1,u            ; so replace it with a carriage return
                    bra       PathEntryLoop   ; go start the next path

* note: any modifier (not only C$CR but ! # & ; < > ^ |) stops PATH= parsing
PathListEnd         leax      -1,x            ; back up to the modifier character
                    stx       2,s             ; return the parse pointer from there
                    lda       #C$CR           ; get a carriage return
                    sta       -1,u            ; end the last path with it
                    sta       ,u              ; and one more to end the list
                    puls      u               ; restore the data area pointer
                    puls      pc,x            ; return with the new parse pointer

ShowPaths           leax      >execpaths,u    ; point at the start of the PATH= buffer
ShowPathLoop        ldy       #400            ; write up to 400 characters
                    lda       #$01            ; on standard output
                    os9       I$WritLn        ; print one path
                    lbcs      ShellError      ; branch if that failed
                    tfr       y,d             ; get the number of characters written
                    leax      d,x             ; point past them
                    lda       ,x              ; get the next character
                    cmpa      #C$CR           ; is it the carriage return ending the list
                    bne       ShowPathLoop    ; branch if not to print the next path
                    puls      x               ; restore the parse pointer
                    leax      1,x             ; step past the question mark and return
                    rts                       ; return

* ^ (set the priority on the fly) command
CmdCaret            ldb       #C$CR           ; get a carriage return
                    stb       -$01,x          ; to end the command before the modifier
                    ldb       <forkpriority   ; has a priority been set already
                    lbne      PrintWhat       ; branch if so to report WHAT
                    lbsr      GetDecimal      ; read the priority as a number
                    stb       <forkpriority   ; keep it for the fork
                    lbra      CheckSeparator  ; go parse the rest of the modifiers

* # (set the data memory size) command
CmdMem              ldb       #C$CR           ; get a carriage return
                    stb       -1,x            ; to end the command before the modifier
                    ldb       <datapages      ; has a data memory size been set already
                    lbne      PrintWhat       ; branch if so to report WHAT
                    lbsr      GetDecimal      ; read the size as a number
                    eora      #'K             ; is the next character a K
                    anda      #$DF            ; in either case
                    bne       SaveMemSize     ; branch if not as the size is in 256 byte pages
                    leax      1,x             ; step past the K
                    lda       #4              ; four pages to a kilobyte
                    mul                       ; turn kilobytes into pages
                    tsta                      ; more than 255 pages
                    lbne      PrintWhat       ; branch if so to report WHAT
SaveMemSize         stb       <datapages      ; keep the data memory size for the fork
                    lbra      CheckSeparator  ; go parse the rest of the command line

* carriage return processing
CmdCR               leax      -1,x            ; back up to the carriage return
                    lbsr      RunCommand      ; start the command
                    bra       CommandStarted  ; go wait for it

* ; (separator) command (also called by others)
CmdSEMIC            lbsr      RunAtSeparator  ; end the command and start it
CommandStarted      bcs       EndShellSub     ; branch if that failed
                    lbsr      RestorePaths    ; restore the standard paths
                    tst       <nowait         ; was it a shellsub with no child to wait for
                    bne       ChildDone       ; branch if so
                    bsr       WaitForChild    ; wait for the child to finish

ChildDone           bcs       EndShellSub     ; branch if the child failed or was signalled
                    lbsr      CheckSeparator  ; skip to the next field
                    cmpa      #C$CR           ; is it the end of the line
                    bne       ClearError      ; branch if not
                    leas      4,s             ; discard two return addresses to end the line
ClearError          clrb                      ; no error

* child process had a signal or status code
EndShellSub         pshs      cc              ; keep the error status
                    clr       <nowait         ; no shellsub is waiting any more
                    puls      cc              ; restore the error status
                    lbra      RestorePaths    ; restore the standard paths and return

* & (background operation) command
CmdAmp              lbsr      RunAtSeparator  ; end the command and start it
                    bcs       EndShellSub     ; branch if that failed
                    bsr       EndShellSub     ; restore the standard paths
                    ldb       #'&             ; an ampersand before the process number
                    lbsr      WriteProcessNum ; print the process number
                    bra       ChildDone       ; go on with the line without waiting

* W command - wait for a child to die
CmdW                clra                      ; wait for any child
* entered here if commands are separated with ; (or () groups)
WaitForChild        pshs      a               ; keep the process number we want
ChildWaitLoop       os9       F$Wait          ; wait for a child to finish or for a signal
                    tst       <lastsignal     ; did the shell get a signal
                    beq       ChildExited     ; branch if not as a child has finished
* shell was interrupted by a signal while waiting
                    ldb       <lastsignal     ; get the signal
                    cmpb      #S$Abort        ; was it a keyboard abort
                    bne       CheckExitCode   ; branch if not
                    lda       ,s              ; get the process number we want
                    beq       CheckExitCode   ; branch if there is none
                    os9       F$Send          ; pass the abort on to the child
                    clr       ,s              ; stop waiting for a particular process
                    bra       ChildWaitLoop   ; wait again until the child finishes

* child did F$Exit or was aborted - the key eating should go here
* Entry: A = process ID number of the dead child
*        B = exit (error) code from the child
ChildExited         lbcs      WaitReturn      ; branch if the wait failed
                    cmpa      ,s              ; is it the child we wanted
                    beq       CheckExitCode   ; branch if so
                    tst       ,s              ; did we want a particular child
                    beq       ShowDeadChild   ; branch if not
* a child died, but not the one we were waiting for
                    tstb                      ; did this other child fail
                    beq       ChildWaitLoop   ; branch if not to wait for the one we want
* child died with an error on exit
ShowDeadChild       pshs      b               ; keep the exit status of the child
                    bsr       EndShellSub     ; restore the standard paths
                    ldb       #'-             ; a minus sign before the process number
                    lbsr      WriteProcessNum ; report the finished process
                    puls      b               ; get the exit status back

CheckExitCode       tstb                      ; is there an error or signal code
                    beq       WaitReturn      ; branch if not
                    cmpb      #S$Intrpt       ; was it a keyboard interrupt
                    beq       eatchar         ; branch if so to eat the key
                    cmpb      #S$Abort        ; was it a keyboard abort
                    bne       errexit         ; branch if not to return the code as an error

* at this point the child died from signal 2 or 3 (CTRL-E or CTRL-C) and the
*  matching key is still the first character in the PD.BUF of this device so
* 1) if immortal, disable the keyboard signal and eat the key from the buffer
* 2) exit from here with carry set and the signal (2 or 3) in B
eatchar             pshs      b,x,y           ; keep the signal and the registers
                    ldd       #SS.Ready       ; ask whether standard input has data ready
                    os9       I$GetStt        ; check the device
                    bcs       NotSCF          ; branch if no character is waiting
                    lda       <immortalshell  ; is the shell immortal
                    beq       NotSCF          ; branch if not so leave the character
eat                 clra                      ; on standard input
                    leas      -PD.OPT,s       ; make a buffer for the path options
                    leax      ,s              ; point at it
                    clrb                      ; read the options
                    os9       I$GetStt        ; get the path options
                    lda       ,x              ; get the device type
                    beq       Eatkey          ; branch if a terminal to eat the key
NoChar              leas      PD.OPT,s        ; discard the option buffer
                    bra       NotSCF          ; leave a script file alone

* have to eat the key so turn echo off first
Eatkey              clr       PD.EKO-PD.OPT,x ; turn echo off
                    os9       I$SetStt        ; while the key is read
                    ldd       #SS.Relea       ; release the keyboard and mouse signals on standard input
                    os9       I$SetStt        ; so reading the key raises no signal
                    leax      ,-s             ; make a one byte buffer
                    ldy       #1              ; read one character
                    os9       I$Read          ; eat the key
                    leas      1,s             ; discard the buffer
                    ldd       #SS.SSig        ; ask standard input to signal when a key is ready
                    ldx       #$B             ; with signal 11
                    os9       I$SetStt        ; turn the key signal back on
                    leax      ,s              ; point at the option buffer again
                    inc       PD.EKO-PD.OPT,x ; turn echo back on
                    clra                      ; on standard input
                    clrb                      ; write the options
                    os9       I$SetStt        ; restore echo
                    leas      PD.OPT,s        ; discard the option buffer
                    ldb       historyline,u   ; get the current history line number
                    cmpb      #1              ; is it the first
                    bhi       Previous        ; branch if not
                    ldb       historycount,u  ; wrap round to the last line
                    incb                      ; one past it for the decrement
Previous            decb                      ; step back to the previous line
                    lbsr      FindHistEntry   ; point at that history line
                    lda       ,y              ; get its first character
                    sta       ,x              ; put it in the freed option buffer
                    ldd       #SS.Fill        ; fill the keyboard buffer of standard input
                    ldy       #$8001          ; with one character and no carriage return
                    os9       I$SetStt        ; so the character is read next
NotSCF              puls      b,x,y           ; restore the signal and the registers
errexit             coma                      ; return the code as an error
WaitReturn          puls      pc,a            ; discard the process number and return

* Level 2: if the data area is under 4.25K (17 pages) force it up to 7.75K
* Exit: A = type and language
*       X = current source line parsing pointer (module name to chain)
*       Y = size of the parameter area
*       U = pointer to the parameter area
*       B = size of the data area in pages
SetForkRegs         lda       #Prgrm+Objct    ; a program module in 6809 object code
                    ldb       <datapages      ; get the data memory size in pages
                    ifgt      Level-1         ; Level 2 only
                    cmpb      #$11            ; is it at least 17 pages
                    bhs       GotDataSize     ; branch if so
                    ldb       #$1F            ; otherwise give it 31 pages
                    stb       <datapages      ; keep that size
                    endc
GotDataSize         andcc     #^Carry         ; no error
                    ldx       <cmdname        ; point at the module name
                    ldy       <paramsize      ; get the size of the parameters
                    ldu       <paramptr       ; point at the parameters
                    rts                       ; return

* copy a string from X to Y until a carriage return is copied
CopyToCR            lda       ,x+             ; get a character
                    sta       ,y+             ; copy it
                    cmpa      #C$CR           ; is it a carriage return
                    bne       CopyToCR        ; branch if not to copy more
                    rts                       ; return

* try to load the module to execute from a file (it is not in memory)
* Entry: X = pointer to the module name
FindCommandFile     lda       #EXEC.          ; look in the execution directory first
                    os9       I$Open          ; open the file there
                    bcc       FoundCommand    ; branch if it was found
* possibly search through the PATH= settings
                    inc       <scriptmode     ; open a script found on a path for reading
                    leax      >execpaths,u    ; point at the PATH= list
PathSearchLoop      clrb                      ; no error
                    lda       ,x              ; get the first character of the next path
                    cmpa      #C$CR           ; is it the end of the list
                    lbeq      RunScript       ; branch if so as it was found nowhere
                    leay      >linebuf,u      ; point at the work buffer
                    bsr       CopyToCR        ; copy the path into it
                    pshs      x               ; keep the pointer to the next path
                    lda       #'/             ; get a slash
                    sta       -1,y            ; to join the path and the name
                    ldx       <cmdname        ; point at the command name
                    bsr       CopyToCR        ; add it to the path
                    leax      >linebuf,u      ; point at the full pathname
                    lda       #READ.          ; open for reading
                    os9       I$Open          ; try to open it
                    puls      x               ; restore the pointer to the next path
                    bcs       PathSearchLoop  ; branch if not there to try the next path
                    leax      >linebuf,u      ; point at the full pathname
                    stx       <cmdname        ; use it as the command name from now on
FoundCommand        leax      >modheader,u    ; point at the buffer for the module header
                    ldy       #77             ; read the header and up to 64 name characters
                    os9       I$Read          ; read the start of the file
                    bcc       HeaderRead      ; branch if that worked
                    cmpb      #E$EOF          ; was the file just short
                    bne       CloseCmdFile    ; branch if not as that is a real error
HeaderRead          tst       <scriptmode     ; was it found on a path
                    bne       CheckModuleID   ; branch if so
                    ldb       #EXEC.          ; otherwise open a script in the execution directory
                    stb       <scriptmode     ; keep that open mode
CheckModuleID       pshs      a               ; keep the path number
                    ldd       M$ID,x          ; get the first two bytes
                    cmpd      #M$ID12         ; is it a module header
                    puls      a               ; restore the path number
                    beq       IsModule        ; branch if so
* not a module so possibly a shell script
                    os9       I$Close         ; close the file as it is not a module
                    clrb                      ; no error
                    dec       <scriptmode     ; was it found on a path
                    lbeq      RunScript       ; branch if so to run it as a script
                    inc       <scriptmode     ; otherwise restore the execution mode
                    lbra      RunScript       ; go run it as a script

* seems to be an OS-9 module
IsModule            clr       <scriptmode     ; open no script
                    ldy       M$Name,x        ; get the offset of the module name
                    leax      >modname,u      ; point where the name is when it follows the header
                    cmpy      #M$Mem+2        ; does the name follow the header directly
                    beq       ParseModName    ; branch if so as it has been read already
                    pshs      u               ; keep the data area pointer
                    tfr       y,u             ; seek to the name
                    ldx       #$0000          ; in the first 64 kilobytes
                    os9       I$Seek          ; move to the module name
                    puls      u               ; restore the data area pointer
                    bcs       CloseCmdFile    ; branch if that failed
                    ldy       #64             ; read up to 64 characters
                    leax      >modname,u      ; into the name buffer
                    os9       I$Read          ; read the module name
                    bcs       CloseCmdFile    ; branch if that failed
ParseModName        pshs      a               ; keep the path number
                    os9       F$PrsNam        ; find the end of the module name
                    puls      a               ; restore the path number
                    bcs       CloseCmdFile    ; branch if it is not a valid name
                    cmpb      #64             ; is it longer than 64 characters
                    bhi       NameTooLong     ; branch if so to report a bad pathname
                    clrb                      ; no error
CloseCmdFile        pshs      b,cc            ; keep the error status
                    os9       I$Close         ; close the file
                    puls      b,cc            ; restore the error status
                    lbcs      RunCommandErr   ; branch if there was an error
                    leax      >modheader,u    ; point at the module header
                    lda       M$Type,x        ; get the module type
                    ldy       M$Mem,x         ; get the data size of the module
                    cmpa      #Data           ; is it a data module
                    bne       FileNotData     ; branch if not
                    bsr       LinkOrLoad      ; link or load it
                    lbcs      RunCommandErr   ; branch if that failed
                    lbra      RunDataModule   ; go run the data module

LinkOrLoad          leax      >modname,u      ; point at the module name
                    ifgt      Level-1         ; Level 2 only
                    os9       F$NMLink        ; link it without mapping it in
                    else
                    pshs      u               ; keep the data area pointer which the link replaces
                    os9       F$Link          ; link the module if it is in memory
                    puls      u               ; restore the data area pointer
                    endc
                    bcc       UseHeaderName   ; branch if it was in memory
                    ldx       <cmdname        ; point at the command pathname
                    ifgt      Level-1         ; Level 2 only
                    os9       F$NMLoad        ; load it without mapping it in
                    else
                    pshs      u               ; keep the data area pointer which the load replaces
                    os9       F$Load          ; load the module from the file
                    puls      u               ; restore the data area pointer
                    endc
                    bcc       UseHeaderName   ; branch if it loaded
                    rts                       ; return with the error

UseHeaderName       leax      >modname,u      ; point at the name from the module header
                    stx       <cmdname        ; run the module by that name
                    rts                       ; return with carry clear

FileNotData         cmpa      #ShellSub+Objct ; is the file a shellsub module
                    bne       FileNotSub      ; branch if not
                    bsr       LinkOrLoad      ; link it or load it from the file
                    lbcs      RunCommandErr   ; branch if that failed
                    bra       CallShellSub    ; go and call the shellsub

FileNotSub          cmpa      #Prgrm+Objct    ; is the file a 6809 program module
                    lbne      FindRuntime     ; branch if not to look for a run time language
                    leax      >modname,u      ; point at the name from the module header
                    stx       <filemodname    ; unlink by that name after the fork
                    lbra      ForkModule      ; go and fork it

NameTooLong         lbsr      BadPathNameErr  ; module name too long so make a bad pathname error
                    bra       CloseCmdFile    ; close the file and return the error

* call a shellsub module
CallShellSub        clra                      ; any type or language will match
                    ldx       <cmdname        ; point at the module name
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; link to the shellsub to find its entry point
                    puls      u               ; restore the data area pointer
                    lbcs      RunCommandErr   ; branch if it could not be linked
                    ldx       <cmdname        ; point at the module name again
                    ifgt      Level-1         ; Level 2 can unload by name
                    os9       F$UnLoad        ; drop the extra link from the name lookup
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link to find the module header
                    os9       F$Unlink        ; drop that link
                    os9       F$Unlink        ; and drop the extra link from the name lookup
                    puls      a,b,x,y,u       ; restore the registers
                    endc
                    lbcs      RunCommandErr   ; branch if it could not be unlinked
                    ldx       <paramptr       ; point at the current group as the parameters
                    ldd       <paramsize      ; get the size of the parameter area
                    leau      >subvars,u      ; point at the shellsub variable area
                    jsr       ,y              ; call the shellsub module
                    pshs      b,a,cc          ; save its error status
                    clra                      ; clear the pointer
                    clrb                      ; to the name from the module header
                    std       <filemodname    ; as a shellsub needs no unlink by that name
                    ldx       <cmdname        ; point at the shellsub module name
                    ifgt      Level-1         ; Level 2 can unload by name
                    os9       F$UnLoad        ; drop our link to the shellsub
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link to find the module header
                    os9       F$Unlink        ; drop that link
                    os9       F$Unlink        ; and drop our link to the shellsub
                    puls      a,b,x,y,u       ; restore the registers
                    endc
                    std       <cmdname        ; clear the module name pointer
                    inc       <nowait         ; flag that there is no child process to wait for
                    puls      pc,u,y,x,d,cc   ; restore the registers and the shellsub status and return

RunAtSeparator      lda       #C$CR           ; get a carriage return
                    sta       -1,x            ; to end the command at the separator
RunCommand          clr       <datamodule     ; no data module linked yet
                    pshs      u,y,x           ; save the registers
                    ldx       <cmdname        ; point at the command name
                    ldd       ,x              ; get its first two characters
                    andb      #$5F            ; force the second one to uppercase
                    cmpd      #'/*256+'W      ; is it a /W window device
                    bne       NotWindow       ; branch if not
                    comb                      ; set the carry for an error
                    ldb       #E$BMode        ; a window is not a command so bad mode error
                    lbra      RunCommandErr   ; return the error

NotWindow           clra                      ; any type or language will match
                    ifgt      Level-1         ; Level 2 can link by name without mapping
                    os9       F$NMLink        ; is the module already in memory
                    else
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; is the module already in memory
                    puls      u               ; restore the data area pointer
                    endc
                    lbcs      FindCommandFile ; branch if not to look for it on disk
                    cmpa      #ShellSub+Objct ; is it a shellsub module
                    beq       CallShellSub    ; branch if so to call it
                    ldx       <cmdname        ; point at the module name again
                    ifgt      Level-1         ; Level 2 can unload by name
                    os9       F$UnLoad        ; drop the link count back down
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link to find the module header
                    os9       F$Unlink        ; drop that link
                    os9       F$Unlink        ; and drop the link from the name lookup
                    puls      a,b,x,y,u       ; restore the registers
                    endc
                    pshs      y               ; save the data area size
                    ldx       <cmdname        ; point at the module name again
                    leay      >ShellName,pc   ; point at the name Shell
                    ldb       #$05            ; length of the name Shell
                    os9       F$CmpNam        ; is the command Shell
                    puls      y               ; restore the data area size
                    bcs       NotShell        ; branch if not
                    ldb       5,x             ; get the character after the name
                    cmpb      #C$CR           ; is Shell the whole command
                    lbeq      RunSubShell     ; branch if so to pass on the paths
                    cmpb      #C$SPAC         ; is it followed by a space
                    lbeq      RunSubShell     ; branch if so to pass on the paths
* not a Shell or shellsub module
NotShell            cmpa      #Prgrm+Objct    ; is it a 6809 program module
                    lbeq      ForkModule      ; branch if so to fork it
                    cmpa      #Data           ; is it a data module
                    bne       FindRuntime     ; branch if not to look for a run time language
                    inc       <datamodule     ; flag a data module that is already in memory
RunDataModule       inc       <datamodule     ; flag a data module to run as a memory script
                    ldx       <cmdname        ; point at the module name
                    os9       F$PrsNam        ; find the length of the name
                    ldy       <interceptptr   ; point at the intercept data area
                    leay      $0A,y           ; skip its first ten bytes
                    sty       <paramptr       ; make it the start of the current group
                    sty       <datamodname    ; remember where the data module name is
                    ldx       #60             ; largest size of a group
                    stx       <paramsize      ; save it as the group size
                    ldx       <cmdname        ; point at the module name
CopyDataName        lda       ,x+             ; get a character of the name
                    sta       ,y+             ; and copy it into the buffer
                    decb                      ; count it
                    bne       CopyDataName    ; branch until the whole name is copied
                    lda       #C$CR           ; get a carriage return
                    sta       ,y+             ; to end the name
                    clrb                      ; no error so far
                    lbra      RunScript       ; go and run it in a shell

* not 6809 object code or a data module either
FindRuntime         sty       <progdatasize   ; save the data area size the module needs
                    leax      >LanguageTable,pc ; point at the run time language table
RuntimeLoop         tst       ,x              ; is this the end of the table
                    lbeq      NoModuleErr     ; branch if so with a module not found error
                    cmpa      ,x+             ; does the module type match this entry
                    beq       GotRuntime      ; branch if so
SkipRuntimeName     tst       ,x+             ; skip a character of the run time name
                    bpl       SkipRuntimeName ; branch until the last character is passed
                    bra       RuntimeLoop     ; go and try the next entry

* found a run time language match
GotRuntime          ldd       <paramptr       ; get the start of the current group
                    subd      <cmdname        ; less the start of the module name
                    addd      <paramsize      ; plus the group size
                    std       <paramsize      ; is the size from the module name to the end
                    ldd       <cmdname        ; get the start of the module name
                    std       <paramptr       ; so the module name becomes the first parameter
                    pshs      y,x             ; save the data area size and the run time name
                    leax      >RunBName,pc    ; point at the name RunB
                    cmpx      ,s              ; is RunB the run time module needed
                    bne       RuntimeReady    ; branch if not to fork it as it is
* RunB needed so put the parameters in parentheses with quotes and commas
                    ldx       <paramptr       ; point at the program name
                    leay      >interceptarea,u ; point at the buffer to build the RunB line in
                    bsr       CopyParam       ; copy the program name
                    beq       EndRunBLine     ; branch if there are no parameters
                    ldd       ,x              ; get the first two parameter characters
                    cmpd      #'(*256+'"      ; are the parameters already in RunB form
                    beq       RuntimeReady    ; branch if so to use the line as it is
                    lda       #C$SPAC         ; get a space
                    sta       ,y+             ; to start the parameter list
                    ldd       #'(*256+'"      ; get an open parenthesis and quote
                    std       ,y++            ; to open the first parameter
QuoteParamLoop      bsr       CopyParam       ; copy the next parameter
                    beq       CloseParams     ; branch if it was the last one
                    ldd       #'"*256+',      ; get a quote and a comma
                    std       ,y++            ; to close this parameter
                    lda       #'"             ; get a quote
                    sta       ,y+             ; to open the next parameter
                    bra       QuoteParamLoop  ; go and copy the next parameter

CloseParams         ldd       #'"*256+')      ; get a quote and close parenthesis
                    std       ,y++            ; to close the parameter list
                    lda       #C$CR           ; get a carriage return
EndRunBLine         sta       ,y+             ; to end the line
                    tfr       y,d             ; get the end of the line
                    leay      >interceptarea,u ; point at the start of the line
                    sty       <paramptr       ; make it the start of the current group
                    subd      <paramptr       ; work out the size of the line
                    std       <paramsize      ; save it as the group size
RuntimeReady        puls      y,x             ; restore the data area size and the run time name
                    lbra      SetForkName     ; go and fork the run time module

* copy from X to Y until either a carriage return or a space is hit
* if it finds a space it eats them until the next non-space character
CopyParam           lda       ,x+             ; get a character
                    cmpa      #C$SPAC         ; is it a space
* this used to branch to CheckSpace which tested for a space again
                    beq       EatSpacesLoop   ; branch if so to skip the spaces
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ParamEnd        ; branch if so
                    sta       ,y+             ; copy the character
                    bra       CopyParam       ; go and get the next one

EatSpacesLoop       lda       ,x+             ; get the next character
CheckSpace          cmpa      #C$SPAC         ; is it another space
                    beq       EatSpacesLoop   ; branch if so to skip it as well
ParamEnd            leax      -$01,x          ; step back to the character after the spaces
                    cmpa      #C$CR           ; return equal at the end of the line
                    rts                       ; return

* note: this cmpb and lbeq seem to be useless as B is always clear coming
* into this routine
RunScript           cmpb      #E$BMode        ; was there a bad mode error
                    lbeq      RunCommandErr   ; branch if so to return it
                    ldx       <paramsize      ; get the size of the current group
                    leax      5,x             ; add room for the shell options
                    stx       <paramsize      ; save the new size
                    tst       <datamodule     ; is it a data module
                    bne       RunScriptShell  ; branch if so to run it as a memory script
                    ldx       <cmdname        ; point at the script pathname
                    ldu       4,s             ; get back the data area pointer
                    lbsr      CmdIn           ; take standard input from the script
                    lbcs      RunCommandErr   ; branch if that failed
                    bra       RunScriptShell  ; go and run it in a shell

* ScriptOpts runs script files and memory scripts, PathEqText a Shell command
ScriptOpts          fcc       '-P X '         ; prompting off and exit on error
PathEqText          fcc       'PATH= '        ; pass on the paths of this shell
                    fcb       C$CR            ; end of the options

RunSubShell         leax      <PathEqText,pc  ; point at the paths option alone
                    bra       BuildShellLine  ; go and build the shell command line

RunScriptShell      leax      <ScriptOpts,pc  ; point at the script shell options
BuildShellLine      leay      >workbuf,u      ; point at the buffer for the shell command line
                    lbsr      CopyToCR        ; copy the options
                    leay      -1,y            ; point back at the carriage return
                    leax      >execpaths,u    ; point at the PATH= list
* copy all the paths to the buffer, turning each carriage return into a space
CopyPathsLoop       lda       ,x              ; get the first character of the next path
                    cmpa      #C$CR           ; is it the end of the list
                    beq       PathsCopied     ; branch if so
                    lbsr      CopyToCR        ; copy the path
                    lda       #C$SPAC         ; get a space
                    sta       -1,y            ; to separate it from the next path
                    bra       CopyPathsLoop   ; go and copy the next path

PathsCopied         lda       #';             ; get a command separator
                    sta       -1,y            ; to end the PATH= command
                    tst       <datamodule     ; is it a data module
                    beq       AppendGroup     ; branch if not
                    ldd       #'M*256+'=      ; get the option for a memory script
                    std       ,y++            ; to run the data module
AppendGroup         ldx       <paramptr       ; point at the start of the current group
                    lbsr      CopyToCR        ; copy the rest of the command line
                    leax      >workbuf,u      ; point at the shell command line
                    stx       <paramptr       ; make it the start of the current group
                    tfr       y,d             ; get the end of the line
                    pshs      x               ; save the start of the line
                    subd      ,s++            ; work out the size of the line
                    std       <paramsize      ; save it as the group size
                    leax      >ShellName,pc   ; point at the name Shell

SetForkName         stx       <cmdname        ; save the name of the module to fork
ForkModule          ldx       <cmdname        ; point at the name of the module to fork
                    lda       #Prgrm+Objct    ; 6809 program module
                    ifgt      Level-1         ; Level 2 can link by name without mapping
                    os9       F$NMLink        ; is it in memory and how much data does it need
                    else
                    pshs      u               ; save the data area pointer
                    os9       F$Link          ; is it in memory and how much data does it need
                    tfr       u,y             ; keep the module header pointer
                    puls      u               ; restore the data area pointer
                    endc
                    bcc       GotForkModule   ; branch if it is
                    ifgt      Level-1         ; Level 2 can load by name without mapping
                    os9       F$NMLoad        ; try loading it from the execution directory
                    else
                    pshs      u               ; save the data area pointer
                    os9       F$Load          ; try loading it from the execution directory
                    tfr       u,y             ; keep the module header pointer
                    puls      u               ; restore the data area pointer
                    endc
                    bcs       RunCommandErr   ; branch if it could not be loaded
GotForkModule
                    ifeq      Level-1         ; Level 1 gets the size from the module header
                    ldy       M$Mem,y         ; get the data area size the module needs
                    endc
                    tst       <datapages      ; was a memory size given
                    bne       SetForkPrior    ; branch if so
                    tfr       y,d             ; get the data area size the module needs
                    addd      <progdatasize   ; add the data size the program module needs
                    addd      #$00FF          ; round up to a whole page
                    sta       <datapages      ; save the number of pages of data memory
SetForkPrior        clr       ,-s             ; room to save our own priority
                    ldb       <forkpriority   ; get the priority to fork with
                    beq       DnePrior        ; branch if none so it inherits ours
                    ifeq      Level-1         ; Level 1 can read the process descriptor directly
                    ldx       <D.Proc         ; point at our process descriptor
                    else
                    leax      >workbuf,u      ; point at the buffer for our process descriptor
                    os9       F$ID            ; get our process number
                    os9       F$GPrDsc        ; get a copy of our process descriptor
                    endc
                    ldb       P$Prior,x       ; get our priority
                    stb       ,s              ; save it to put back after the fork
                    ldb       <forkpriority   ; get the priority for the new process
                    os9       F$SPrior        ; set ours so that the child will inherit it
DnePrior            lbsr      SetForkRegs     ; set up the registers for the fork
                    os9       F$Fork          ; create the new process
                    pshs      d,cc            ; save the error status and the new process number
                    ldb       3,s             ; get our original priority back
                    beq       UnlinkForked    ; branch if it was not changed
                    os9       F$ID            ; get our process number
                    os9       F$SPrior        ; put our priority back
UnlinkForked        lda       #Prgrm+Objct    ; 6809 program module
                    ldx       <filemodname    ; point at the name from the module header
                    bne       DropForkLink    ; branch if there is one to unlink by that
                    ldx       <cmdname        ; otherwise point at the command name
DropForkLink
                    ifgt      Level-1         ; Level 2 can unload by name
                    os9       F$UnLoad        ; drop the link count back down
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link to find the module header
                    os9       F$Unlink        ; drop that link
                    os9       F$Unlink        ; and drop the link from the name lookup
                    puls      a,b,x,y,u       ; restore the registers
                    endc
                    clra                      ; clear both
                    clrb                      ; module name pointers
                    std       <filemodname    ; clear the header module name pointer
                    std       <cmdname        ; clear the command name pointer
                    lda       <datamodule     ; get the data module flag
                    cmpa      #$01            ; was it loaded from disk
                    bne       ForkDone        ; branch if not
                    lda       #Data           ; data module
                    ldx       <datamodname    ; point at the data module name
                    ifgt      Level-1         ; Level 2 can unload by name
                    os9       F$UnLoad        ; drop the link count back down
                    else
                    pshs      a,b,x,y,u       ; save the registers
                    os9       F$Link          ; link to find the module header
                    os9       F$Unlink        ; drop that link
                    os9       F$Unlink        ; and drop the link from the load
                    puls      a,b,x,y,u       ; restore the registers
                    endc
ForkDone            puls      cc,d            ; get back the fork error status and process number
                    leas      1,s             ; discard our saved priority
                    puls      pc,u,y,x        ; restore the registers and return

NoModuleErr         ldb       #E$NEMod        ; module not found error
RunCommandErr       coma                      ; set the carry for an error
                    puls      pc,u,y,x        ; restore the registers and return

PipeName            fcc       '/pipe'         ; pipe device for the PIPE command
                    fcb       C$CR            ; end of the name

CmdPIPE             pshs      x               ; save the command line pointer
                    leax      <PipeName,pc    ; point at the pipe device name
                    ldd       #$0103          ; standard output opened for update
                    lbsr      RedirectNoCR    ; open the pipe as standard output
                    puls      x               ; restore the command line pointer
                    bcs       JustReturn      ; branch if that failed
                    lbsr      RunAtSeparator  ; run the command that writes the pipe
                    bcs       JustReturn      ; branch if that failed
                    lda       ,u              ; is the original standard input saved
                    bne       PipeToStdin     ; branch if so
                    os9       I$Dup           ; make a copy of standard input
                    bcs       JustReturn      ; branch if that failed
                    sta       ,u              ; save it as the original standard input
PipeToStdin         clra                      ; standard input
                    os9       I$Close         ; close it
                    lda       #$01            ; standard output is the pipe
                    os9       I$Dup           ; copy it to standard input for the next command
                    lda       #$01            ; standard output
                    lbsr      RestorePath     ; put back the original standard output
                    lda       #$02            ; standard error
                    lbra      RestorePath     ; put back the original standard error and return

* filename for the shell log, in append mode because of the leading +
LogFileName         fcc       '+/dd/log/uxxx' ; log file opened in append mode
                    fcb       C$CR            ; end of the name

* make the shell logging filename at logpathname,u
MakeLogName         leax      <LogFileName,pc ; point at the log file name
                    leay      >logpathname,u  ; point at the buffer for the log file name
                    lbsr      CopyToCR        ; copy the name
                    leay      -4,y            ; point at where the first digit goes
                    lda       <userid+1       ; get the low byte of the user number
                    pshs      y,x,d           ; save the registers
                    leay      <CopyDigits,pc  ; point at the routine to copy the digits
                    bra       ByteToDecimal   ; go and convert it and put it in the name

PutErrorCode        lda       <lasterror      ; get the last error code
                    pshs      y,x,d           ; save the registers
                    leay      <CopyDigits,pc  ; point at the routine to copy the digits
                    bra       ByteToDecimal   ; go and convert it and put it in the buffer

CopyDigits          ldy       $0B,s           ; get the caller pointer for the digits
                    ldd       $03,s           ; get the first two digits
                    std       ,y++            ; copy them
                    lda       $05,s           ; get the last digit
                    sta       ,y              ; copy it too
JustReturn          rts                       ; return

SaveProcessNum      ldd       4,s             ; get the last two digits of the process number
                    std       >procnumtext,u  ; save them and return
                    rts                       ; return

GetIDs              pshs      y,x,d           ; save the registers
                    os9       F$ID            ; get our process number and user number
                    sty       <userid         ; save the user number
                    leay      <SaveProcessNum,pc ; point at the routine to save two digits
                    bra       ByteToDecimal   ; go and convert the process number

* write the process number to standard error after the prefix in B
WriteProcessNum     pshs      y,x,d           ; save the registers
                    leay      >WriteStdErr,pc ; point at the routine to write to standard error

* Entry: A = byte to convert, B = prefix character, Y = routine to call
* Exit: calls Y with X at the prefix then three digits and a carriage return

ByteToDecimal       pshs      y,x,b           ; save the registers and the prefix character
                    leax      1,s             ; point at where the digits go on the stack
                    ldb       #'0-1           ; one below the character zero
HundredsLoop        incb                      ; count up the hundreds digit
                    suba      #100            ; take off a hundred
                    bhs       HundredsLoop    ; branch until it goes below zero
                    stb       ,x+             ; save the hundreds digit
                    ldb       #'9+1           ; one above the character nine
TensLoop            decb                      ; count down the tens digit
                    adda      #10             ; add back ten
                    bhs       TensLoop        ; branch until it goes above zero
                    stb       ,x+             ; save the tens digit
                    adda      #'0             ; make the units digit a character
                    ldb       #C$CR           ; get a carriage return
                    std       ,x              ; save the units digit and the carriage return
                    leax      ,s              ; point at the prefix character and the digits
                    jsr       ,y              ; call the routine to use them
                    leas      5,s             ; discard the digits
                    puls      pc,y,x,d        ; restore the registers and return

* KILL command
CmdKill             bsr       GetDecimal      ; get the number of the process to kill
                    cmpb      #2              ; is it the system process or the first shell
                    bls       BadNumberErr    ; branch if so to print WHAT
                    tfr       b,a             ; process number for the signal
                    clrb                      ; kill signal
                    os9       F$Send          ; send it to the process
                    rts                       ; return

* clear the screen by writing $0C to standard output
ClrByte             fcb       $0C             ; form feed clears the screen
ClrLen              equ       *-ClrByte       ; length of the clear screen string

CmdCLS                                        ; the CLS command clears the screen
                    pshs      x               ; preserve the command line pointer
                    lda       #$01            ; write to standard output
                    leax      ClrByte,pcr     ; point at the clear screen character
                    ldy       #ClrLen         ; one byte to write
                    os9       I$Write         ; clear the screen
                    puls      x,pc            ; restore the command line pointer and return

* read a decimal number at X into B
* (used for process numbers, priorities and data memory sizes)
GetDecimal          clrb                      ; start the number at zero
DecimalLoop         lda       ,x+             ; get the next character of the number
                    suba      #$30            ; turn the ASCII digit into its value
                    cmpa      #9              ; is it a decimal digit
                    bhi       DecimalDone     ; branch if not to end the number
                    pshs      a               ; save the digit value
                    lda       #10             ; multiply the number so far by ten
                    mul                       ; shift the number one decimal place
                    addb      ,s+             ; add in the new digit
                    bcc       DecimalLoop     ; keep going unless the number passed 255
DecimalDone         lda       ,-x             ; back up to the character that ended the number
                    bcs       DecimalErr      ; branch if the number passed 255 to fail
                    tst       <allowzero      ; is a zero result allowed
                    bne       JustReturn      ; branch if so to return
                    tstb                      ; otherwise is the number zero
                    bne       JustReturn      ; branch if not to return
DecimalErr          leas      2,s             ; discard the return address to fail the command
BadNumberErr        lbra      PrintWhat       ; print WHAT and give up

* SETPR command
CmdSETPR            bsr       GetDecimal      ; get the process number
                    stb       <priorityproc   ; save the process number
                    lbsr      CheckSeparator  ; find the next field after commas or spaces
                    bsr       GetDecimal      ; get the priority
                    lda       <priorityproc   ; get the process number back
                    os9       F$SPrior        ; set the priority of the process
                    rts                       ; return

BadNameMsg          fcc       'pwd: bad name in path' ; error message for an unreadable directory name
                    fcb       C$CR            ; end of the message
DotsPath            fcc       '.......................................' ; leading dots that build the parent directory paths
DotPath             fcc       '.'             ; the current directory path
                    fcb       C$CR            ; end of the dot path
ReadErrMsg          fcc       'pwd: read error' ; error message for a failed directory read
                    fcb       C$CR            ; end of the message

CmdPWD              clr       <pwdquiet       ; print the path rather than build it quietly
WorkDirPath         pshs      y,x             ; preserve the registers
                    leay      >pwdbuf,u       ; point at the data directory path buffer
                    lda       #DIR.+READ.     ; open the data directory for reading
                    tst       <pwdvalid       ; is the saved data directory path still valid
                    beq       BuildPath       ; branch if not to build it
                    ldx       <pwdcache       ; point at the saved data directory path
                    bra       WritePwd        ; go and print it

* .PXD command
CmdPXD              clr       <pwdquiet       ; print the path rather than build it quietly
                    pshs      y,x             ; preserve the registers
                    leay      >pxdbuf,u       ; point at the execution directory path buffer
                    lda       #DIR.+EXEC.+READ. ; open the execution directory for reading
                    tst       <pxdvalid       ; is the saved execution directory path still valid
                    beq       BuildPath       ; branch if not to build it
                    ldx       <pxdcache       ; point at the saved execution directory path
                    bra       WritePwd        ; go and print it

BuildPath           sta       <pwdmode        ; save the open mode
                    sty       <pwdbufstart    ; save the start of the path buffer
                    leax      >$0080,y        ; point at the end of the path buffer
                    lda       #C$CR           ; get a carriage return
                    sta       ,x              ; end the path with it
                    stx       <pwdptr         ; the path is built backwards from here
                    leax      <DotPath,pc     ; point at the current directory path
                    stx       <pathptr        ; save it as the directory to open
                    bsr       OpenPwdDir      ; open the current directory
                    lbsr      ReadDotEntries  ; read its parent and self entries
ClimbLoop           ldd       <dirlsn         ; get the sector of this directory
                    std       <childlsn       ; save it to find in the parent
                    lda       <dirlsnlow      ; get the last byte of the sector number
                    sta       <childlsnlow    ; save it too
                    bsr       CheckRoot       ; is this directory its own parent
                    beq       PwdAtRoot       ; branch if so as this is the root
                    lda       <workpath       ; get the directory path
                    os9       I$Close         ; close this directory
                    lbcs      PwdCloseErr     ; branch if that failed
                    ldx       <pathptr        ; get the dot path we opened
                    leax      -$01,x          ; add one more dot to reach the parent
                    stx       <pathptr        ; save the new dot path
                    bsr       OpenPwdDir      ; open the parent directory
                    bsr       ReadDotEntries  ; read its parent and self entries
                    bsr       MatchEntryLoop  ; find the entry for the directory we came from
                    leax      >pwdentry,u     ; point at the name in that entry
                    lbsr      PrependName     ; add the name to the front of the path
                    bra       ClimbLoop       ; climb another level

PwdAtRoot           lda       <workpath       ; get the root directory path
                    ldb       #SS.DevNm       ; ask for the device name
                    leax      >pwddevname,u   ; point at the device name buffer
                    os9       I$GetStt        ; get the device name
                    bsr       PrependName     ; add the device name to the front of the path
PwdDone             lda       <workpath       ; get the directory path
                    os9       I$Close         ; close the directory
                    ldx       <pwdptr         ; point at the finished path
                    lda       <pwdmode        ; get the open mode
                    bita      #EXEC.          ; was it the execution directory
                    bne       CacheExecPath   ; branch if so
                    inc       <pwdvalid       ; mark the data directory path as valid
                    stx       <pwdcache       ; remember where the data directory path starts
                    bra       WritePwd        ; go and print it

CacheExecPath       inc       <pxdvalid       ; mark the execution directory path as valid
                    stx       <pxdcache       ; remember where the execution directory path starts
WritePwd            ldy       #$0083          ; the longest path to print
                    lda       #$01            ; write to standard output
                    clrb                      ; no error
                    lbra      PwdReturn       ; print the path and return

OpenPwdDir          lda       <pwdmode        ; get the open mode
                    os9       I$Open          ; open the directory
                    sta       <workpath       ; save the directory path number
                    rts                       ; return

ReadPwdEntry        lda       <workpath       ; get the directory path number
                    leax      >pwdentry,u     ; point at the directory entry buffer
                    ldy       #$0020          ; read one directory entry
                    os9       I$Read          ; read the entry
                    rts                       ; return

MatchEntryLoop      bsr       ReadPwdEntry    ; read the next directory entry
                    bcs       PwdReadErr      ; branch if that failed
                    leax      >pwdentrylsn,u  ; point at the sector number in the entry
                    leay      >childlsn,u     ; point at the sector we are looking for
                    bsr       CompareLSN      ; is this the entry we want
                    bne       MatchEntryLoop  ; branch if not to read another
                    rts                       ; return

CheckRoot           leax      >dirlsn,u       ; point at the sector of this directory
                    leay      >parentlsn,u    ; point at the sector of its parent
CompareLSN          ldd       ,x++            ; compare the first two bytes
                    cmpd      ,y++            ; with the other sector number
                    bne       CompareDone     ; branch if they differ
                    lda       ,x              ; get the last byte
                    cmpa      ,y              ; compare it too
CompareDone         rts                       ; return with the result in the flags

ReadDotEntries      bsr       ReadPwdEntry    ; read the parent entry
                    ldd       >pwdentrylsn,u  ; get the parent sector number
                    std       <parentlsn      ; save it
                    lda       >pwdlsnlow,u    ; get the last byte of the parent sector number
                    sta       <parentlsnlow   ; save it too
                    bsr       ReadPwdEntry    ; read the self entry
                    ldd       >pwdentrylsn,u  ; get the sector number of this directory
                    std       <dirlsn         ; save it
                    lda       >pwdlsnlow,u    ; get the last byte of the sector number
                    sta       <dirlsnlow      ; save it too
                    rts                       ; return

PrependName         os9       F$PrsNam        ; find the length of the name
                    bcs       PwdNameErr      ; branch if it is not a valid name
                    ldx       <pwdptr         ; get the current start of the path
                    pshs      b               ; save the name length
                    incb                      ; allow for the slash
                    clra                      ; make the length sixteen bits
                    std       <childlsn       ; save it to subtract
                    tfr       x,d             ; move the path start to D
                    subd      <childlsn       ; find where the name would start
                    cmpd      <pwdbufstart    ; would it run off the start of the buffer
                    bls       PathTooLong     ; branch if so
                    puls      b               ; get the name length back
CopyNameLoop        lda       ,-y             ; get a name character from the end
                    anda      #$7F            ; clear the end of name bit
                    sta       ,-x             ; put it in front of the path
                    decb                      ; count down the name
                    bne       CopyNameLoop    ; branch if more to copy
                    lda       #PDELIM         ; get a slash
                    sta       ,-x             ; put it in front of the name
                    stx       <pwdptr         ; save the new start of the path
                    rts                       ; return

PathTooLong         lda       #'*             ; get a star to show the path was cut short
                    sta       ,-x             ; put it in front of the path
                    stx       <pwdptr         ; save the new start of the path
                    leas      3,s             ; discard the name length and return address
                    lbra      PwdDone         ; close the directory and print what we have

PwdCloseErr         pshs      b,cc            ; save the error code and carry
                    bra       PwdExit         ; return the error

PwdNameErr          leax      >BadNameMsg,pc  ; point at the bad name message
                    bra       PwdReportErr    ; go and report it

PwdReadErr          leax      >ReadErrMsg,pc  ; point at the read error message
PwdReportErr        leas      $02,s           ; discard the return address
                    ldd       #$02FF          ; write to standard error and return an error code
PwdReturn           stx       <pwdptr         ; save the string to report
                    pshs      b,cc            ; save the error code and carry
                    tst       <pwdquiet       ; are we building the path quietly
                    bne       PwdExit         ; branch if so
                    os9       I$WritLn        ; write the path or message
PwdExit             puls      b,cc            ; get the error code and carry back
                    puls      y,x,pc          ; restore the registers and return

SetHistoryKeys      leax      >linebuf,u      ; point at the path options buffer
                    clrb                      ; ask for the path options
                    os9       I$GetStt        ; get the current path options
                    tst       ,x              ; is it an SCF device
                    bne       SetupKeySignal  ; branch if not to leave the keys alone
                    inc       >keysaltered,u  ; flag that the keys must be restored
                    ldd       <PD.INT-PD.OPT,x ; get the interrupt and quit characters
                    sta       >savedintr,u    ; save the original interrupt character
                    stb       >savedquit,u    ; save the original quit character
                    ifne      picothing       ; is this a Pico-Thing
                    ldd       #$8D8C          ; use its down and up arrow keys
                    else
                    ldd       #$0A0C          ; use the down and up arrow keys
                    endc
                    std       <PD.INT-PD.OPT,x ; make the arrows the interrupt and quit keys
                    lda       PD.NUL-PD.OPT,x ; get the end of line null count
                    sta       >savednulls,u   ; save the original count
                    lda       #$05            ; use five nulls
                    sta       PD.NUL-PD.OPT,x ; set the new null count
                    clra                      ; standard input
                    clrb                      ; set the path options
                    os9       I$SetStt        ; use the new keys

* non-SCF devices go here (for example a script file would be RBF)
SetupKeySignal      ldb       #SS.SSig        ; send a signal when data is ready
                    ldx       #$000B          ; the signal to send
                    rts                       ; return so the caller sets it up

* X is still $B from SetupKeySignal
* called when the F$Sleep at SleepLoop is woken by a keyboard or mouse signal
CheckHistSignal     ldb       <lastsignal     ; get the signal received
                    clr       <lastsignal     ; mark it as dealt with
                    cmpb      #S$Abort        ; was it the quit key
                    bne       NotAbortSig     ; branch if not
                    bsr       HistoryNewLine  ; start a new line if not yet in the history
                    bra       HistoryBack     ; go back in the history

NotAbortSig         cmpb      #S$Intrpt       ; was it the interrupt key
                    lbne      CheckKeySignal  ; branch if not to check for a key press
                    bsr       HistoryNewLine  ; start a new line if not yet in the history
                    bra       HistoryForward  ; go forward in the history

* keyboard abort or keyboard interrupt signal
HistoryNewLine      tst       >historyline,u  ; are we already moving through the history
                    bne       NewLineDone     ; branch if so
                    bsr       FakeEmptyLine   ; set up a carriage return to write
                    os9       I$WritLn        ; write it to standard input
NewLineDone         rts                       ; return

ReadHistLine        os9       I$ReadLn        ; read the rest of the line
                    bcc       GotCmdLine      ; branch if there was no error
* note: when the abort a sub-forked program bug occurs, the ReadLn above
* exits with carry set and B = 0 (error 0)
                    cmpb      #S$Abort        ; was the read cut short by the quit key
                    beq       HistoryBack     ; branch if so to go back in the history
                    cmpb      #S$Intrpt       ; was it the interrupt key
                    beq       HistoryForward  ; branch if so to go forward in the history
                    lbra      ParseWithError  ; parse with the error

GotCmdLine          cmpy      #$0001          ; is the line only a carriage return
                    lbeq      ParseNoError    ; branch if so to parse it without saving it
                    lbra      AddHistory      ; save the line in the history and parse it

* set up a one byte empty line on standard input (perhaps should be output)
FakeEmptyLine       lda       #C$CR           ; get a carriage return
                    leax      >linebuf,u      ; point at the temporary buffer
                    sta       ,x              ; put the carriage return there
                    clra                      ; standard input
                    ldy       #$0001          ; one byte
                    rts                       ; return

* PD.QUT (redefined to go back one entry in the history buffer)
HistoryBack         tst       >historycount,u ; are there any lines in the history
                    bne       StepBack        ; branch if so
                    bsr       FakeEmptyLine   ; set up an empty line
                    lbra      ParseNoError    ; parse it

StepBack            ldb       >historyline,u  ; get the current history entry number
                    cmpb      #$01            ; is it the first one
                    bls       WrapToNewest    ; branch if so to wrap to the newest
                    cmpb      >historycount,u ; is it past the last one
                    bhi       WrapToNewest    ; branch if so to go back to the newest
                    decb                      ; step back one entry
                    stb       >historyline,u  ; make it the current entry
                    bra       ShowHistEntry   ; go and show it

WrapToNewest        ldb       >historycount,u ; get the newest entry number
                    stb       >historyline,u  ; make it the current entry
                    bra       ShowHistEntry   ; go and show it

* PD.INT (redefined to go forward one entry in the history buffer)
HistoryForward      tst       >historycount,u ; are there any lines in the history
                    bne       StepForward     ; branch if so
                    bsr       FakeEmptyLine   ; set up an empty line
                    lbra      ParseNoError    ; parse it

StepForward         ldb       >historyline,u  ; get the current history entry number
                    cmpb      >historycount,u ; is it the last one or beyond
                    bhs       WrapToOldest    ; branch if so to wrap to the oldest
                    incb                      ; step forward one entry
                    stb       >historyline,u  ; make it the current entry
                    bra       ShowHistEntry   ; go and show it

WrapToOldest        ldb       #$01            ; get the oldest entry number
                    stb       >historyline,u  ; make it the current entry
ShowHistEntry       bsr       FindHistEntry   ; find that history entry
                    sty       >historyptr,u   ; save the pointer to it
                    leax      >prompttext,u   ; point at the expanded shell prompt
                    ldy       >promptsize,u   ; get the length of the prompt
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write the prompt again
                    bsr       FillFromHistory ; put the entry in the read buffer
                    bcc       EchoHistEntry   ; branch if that worked
                    lbra      ParseWithError  ; parse with the error

* find the history entry we want
* Entry: B = history entry number (from 1)
* Exit: Y = pointer to the history buffer entry we wanted
FindHistEntry       ldy       >historystart,u ; point at the oldest history entry
EntryCountLoop      decb                      ; count down to the entry we want
                    beq       FoundHistEntry  ; branch if this is it
SkipEntryLoop       tst       ,y+             ; is this the end of the entry
                    beq       NextHistEntry   ; branch if so
                    lbsr      WrapHistory     ; wrap round the end of the history
                    bra       SkipEntryLoop   ; keep looking for the end

NextHistEntry       lbsr      WrapHistory     ; wrap round the end of the history
                    bra       EntryCountLoop  ; go on to the next entry

FoundHistEntry      rts                       ; return

FillFromHistory     leax      >linebuf,u      ; point at the temporary buffer
                    ldy       >historyptr,u   ; point at the current history entry
                    clrb                      ; start the length at zero
CopyHistLoop        lda       ,y+             ; get a character of the entry
                    beq       FillReadBuffer  ; branch if it is the end
                    sta       ,x+             ; copy it to the temporary buffer
                    incb                      ; count it
                    lbsr      WrapHistory     ; wrap round the end of the history
                    bra       CopyHistLoop    ; copy the next character

FillReadBuffer      clra                      ; make the length sixteen bits
                    decb                      ; leave out the carriage return
                    tfr       d,y             ; move the length to Y
                    leax      >linebuf,u      ; point at the copy of the entry
                    ldb       #SS.Fill        ; ask to fill the read buffer
                    os9       I$SetStt        ; fill it with the history entry
                    rts                       ; return

* successful SS.Fill from the history buffer goes here
EchoHistEntry       lda       #$01            ; write to standard output
                    os9       I$Write         ; show the history entry
                    leax      >linebuf,u      ; point at the temporary buffer
                    tfr       y,d             ; get the number of bytes written
                    lda       #C$BSP          ; get a backspace
BackspaceLoop       sta       ,x+             ; fill the buffer with backspaces
                    decb                      ; count them
                    bne       BackspaceLoop   ; branch if more to fill
                    leax      >linebuf,u      ; point at the backspaces
                    lda       #$01            ; write to standard output
                    os9       I$Write         ; move the cursor back to the start of the entry
                    ldd       #SS.Relea       ; release the keyboard signal
                    os9       I$SetStt        ; the fill already took the key out of the buffer
                    ldb       #SS.SSig        ; send a signal when data is ready
                    ldx       #$000B          ; the signal to send on a key press
                    lbra      EnableKeySignal ; set it up again and wait for keys

* put a new entry into the history buffer, adjusting the number used
* Entry: Y = number of bytes read by ReadLn (not 1)
AddHistory          pshs      y               ; preserve the number of bytes read
                    tfr       y,d             ; count the bytes in D
                    ldy       >historynext,u  ; point at where the next history entry goes
                    leax      >linebuf,u      ; point at the line just read
AddHistLoop         lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it a control character
                    bhs       StoreHistChar   ; branch if not to save it
                    lda       #C$SPAC         ; save a space instead
StoreHistChar       sta       ,y+             ; save the character in the history
                    bsr       WrapHistory     ; wrap round the end of the history
                    cmpy      >historystart,u ; have we reached the oldest entry
                    bne       NoDropOldest    ; branch if not
                    bsr       DropOldest      ; drop the oldest entry
NoDropOldest        decb                      ; count down the bytes left
                    bne       AddHistLoop     ; branch if more to save
                    clr       ,y+             ; end the entry with a null
                    bsr       WrapHistory     ; wrap round the end of the history
                    cmpy      >historystart,u ; have we reached the oldest entry
                    bne       NoDropAtEnd     ; branch if not
                    bsr       DropOldest      ; drop the oldest entry
NoDropAtEnd         inc       >historycount,u ; count the new entry
                    sty       >historynext,u  ; save where the next history entry goes
                    puls      y               ; restore the number of bytes read
                    clra                      ; clear the high byte
                    leax      >linebuf,u      ; point at the line again
                    bra       ParseNoError    ; parse it without an error

* reset the pointer to the new first entry in the history buffer
DropOldest          pshs      y               ; preserve the place in the history
                    ldy       >historystart,u ; point at the oldest entry
DropOldestLoop      tst       ,y+             ; is this the end of the entry
                    beq       DroppedOldest   ; branch if so
                    bsr       WrapHistory     ; wrap round the end of the history
                    bra       DropOldestLoop  ; keep looking for the end

DroppedOldest       bsr       WrapHistory     ; wrap round the end of the history
                    dec       >historycount,u ; one less line in the history
                    sty       >historystart,u ; the next entry is now the oldest
                    puls      pc,y            ; restore the place in the history and return

* if we are at the end of the history buffer, wrap to the beginning (raw, has
*   nothing to do with entry numbers)
WrapHistory         cmpy      >historyend,u   ; are we at the end of the history buffer
                    bne       WrapDone        ; branch if not
                    leay      >historybuf,u   ; go back to the start of the history buffer
WrapDone            rts                       ; return

ParseNoError        bsr       RestoreKeys     ; put back the normal interrupt and quit keys
                    andcc     #^Carry         ; no error
                    lbra      GotLine         ; process the command line

ParseWithError      bsr       RestoreKeys     ; put back the normal interrupt and quit keys
                    orcc      #Carry          ; flag the error
                    lbra      GotLine         ; process the command line

* restore the null count and the quit and interrupt keys of all three paths
RestoreKeys         pshs      x,d             ; preserve the registers
                    tst       >keysaltered,u  ; were the keys changed
                    beq       RestoreDone     ; branch if not
                    leas      <-PD.OPT,s      ; make room for the path options on the stack
                    leax      ,s              ; point at the room
                    clrb                      ; ask for the path options
                    clra                      ; standard input
                    bsr       RestorePathKeys ; restore its keys and null count
                    lda       #$01            ; standard output
                    bsr       RestorePathKeys ; restore its keys and null count
                    lda       #$02            ; standard error
                    bsr       RestorePathKeys ; restore its keys and null count
                    leas      <PD.OPT,s       ; discard the path options
                    clr       >keysaltered,u  ; the keys no longer need restoring
                    clr       >historyline,u  ; no longer moving through the history
RestoreDone         puls      pc,x,d          ; restore the registers and return

* restore the path options to the saved keyboard quit and interrupt keys and
* end of line null count
RestorePathKeys     pshs      a               ; preserve the path number
                    os9       I$GetStt        ; get the current path options
                    lda       >savedquit,u    ; get the original quit character
                    sta       <PD.QUT-PD.OPT,x ; put it in the path options
                    lda       >savedintr,u    ; get the original interrupt character
                    sta       <PD.INT-PD.OPT,x ; put it in the path options
                    lda       >savednulls,u   ; get the original end of line null count
                    sta       PD.NUL-PD.OPT,x ; put it in the path options
                    puls      a               ; get the path number back
                    os9       I$SetStt        ; set the restored path options
                    rts                       ; return

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source

