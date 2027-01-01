********************************************************************
* NGU - The "Next Great Utility"
*
* NGU is a template for writing utilities under OS-9/6809. It has
* robust option handling and is littered with comments to help you
* write your own utilities.
*
* NGU uses a two-pass method for parsing the command line.  On the
* first pass, dash options are processed and internal flags are set
* accordingly.  As the options are processed, they are cleared to
* spaces so that they won't be present on the second pass.
*
*  e.g.
*       1st pass:   ngu -x foo1 -y foo2 -t=bar1 -ab
*       2nd pass:   ngu    foo1    foo2
*
* For the second pass, NGU parses the remaining arguments, which don't
* begin with -. Presumably these are filenames or other names that are to be
* processed.
*
* Features:
*    - Written for 6809 and 6309 processors in fast, compact
*      assembly language.
*
*    - Both options and files can be specified anywhere
*      on the command line
*          (i.e ngu -a test1 -b test2 -c=foo)
*
*    - Multiple options can be combined behind one dash:
*          (i.e ngu -ab test1 -c=foo test2 test3)
*
*    - Several useful assembly routines are provided for
*      copying strings and determining string length.
*
* Limitations:
*    - Only single character option names can be processed.
*      Multi-character option names (i.e. -delete) aren't supported.
*
*    - The current file counter is one byte, counting a maximum
*      of 255 files.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   1      2003/01/11  Boisy G. Pitre
* Put your development info here.

                    nam       NGU
                    ttl       The "Next Great Utility"

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* Here are some tweakable options
DOHELP              set       1               ; 1 includes the help text and 0 leaves it out
STACKSZ             set       128             ; the stack size to allow for in bytes
PARMSZ              set       256             ; the parameter size to allow for in bytes
COPTSIZ             set       64              ; the size of the buffer for the value of the c option

* Module header definitions
tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

                    mod       eom,name,tylg,atrv,start,size ; module header

                    org       0               ; the data area

* the data area. Your own variables go here. The template itself uses
* the first four, which must stay
parmptr             rmb       2               ; where the parameters start
bufptr              rmb       2               ; the start of the large buffer
bufsiz              rmb       2               ; the size of the large buffer
filecnt             rmb       1               ; the number of names in the parameters

* these belong to the example and will change
gota                rmb       1               ; not zero if the a option was given
gotb                rmb       1               ; not zero if the b option was given
coptflg             rmb       1               ; not zero if the c option was given
cleartop            equ       .               ; everything before this is cleared at the start
copt                rmb       COPTSIZ         ; the text that came after -c=

* a buffer that grows with the memory modifier of the shell. Not all
* utilities need one. It must be the last thing before the stack
                    ifgt      Level-1         ; is this Level 2 or above
bigbuff             rmb       8*1024          ; 8K there
                    else
bigbuff             rmb       512             ; and 512 bytes on Level 1
                    endc
                    rmb       STACKSZ+PARMSZ  ; room for the stack and the parameters
size                equ       .               ; the size of the data area

name                fcs       /NGU/           ; the module name
                    fcb       edition         ; the edition number

* constant text goes here
                    ifne      DOHELP          ; only with the help text
HlpMsg              fcb       C$LF            ; start with an empty line
                    fcc       /Use: NGU [<opts>] <path> [<path>] [<opts>]/ ; how to use it
                    fcb       C$LF            ; go to the next line
                    fcc       /   -a    option 1/ ; the a option
                    fcb       C$LF            ; go to the next line
                    fcc       /   -b    option 2/ ; the b option
                    fcb       C$LF            ; go to the next line
                    fcc       /   -c=f  option 3/ ; the c option
                    fcb       C$LF            ; leave a line empty
CR                  fcb       C$CR            ; end of the text and also used by ProcFile
HlpMsgL             equ       *-HlpMsg        ; the length of the help text
                    endc
UnkOpt              fcc       /unknown option: / ; the text before an unknown option
UnkOptL             equ       *-UnkOpt        ; its length

* the start of the program. On entry U is the start of the data area,
* X and S are its end and the start of the parameters, Y is the end of
* the parameters and D is their size. DP is the page of U, and
* interrupts are on. First clear the variables up to cleartop
start               pshs      u,x             ; save the registers
                    leax      <cleartop,u     ; point at the end of what is cleared
                    ifne      H6309           ; only on a 6309
                    subr      u,x             ; get the number of bytes
                    tfr       x,w             ; use it as the count
                    clr       ,-s             ; put a zero on the stack
                    tfm       s,u+            ; copy it over all of them
                    leas      1,s             ; drop the zero
                    else
                    pshs      x               ; save the end
clrnxt              clr       ,u+             ; clear a byte
                    cmpu      ,s              ; was it the last one
                    bne       clrnxt          ; branch if not
                    leas      2,s             ; drop the end
                    endc
                    puls      x,u             ; restore the registers

* work out how large the buffer is
                    leay      bigbuff,u       ; point at the buffer
                    stx       <parmptr        ; save where the parameters start
                    sty       <bufptr         ; save where the buffer starts
                    tfr       s,d             ; take the end of the data area
                    ifne      H6309           ; only on a 6309
                    subr      y,d             ; take away the start of the buffer
                    else
                    pshs      y               ; save the start of the buffer
                    subd      ,s++            ; get the room between the two
                    endc
                    subd      #STACKSZ+PARMSZ ; leave space for the stack
                    std       <bufsiz         ; save the size of the buffer

* the first pass over the parameters takes the options and puts nulls
* over them, so the second pass finds only the names. X points at a
* carriage return if there are no parameters. Take the next three
* lines out if yours needs none
                    lda       ,x              ; get the first character
                    cmpa      #C$CR           ; are there no parameters
                    lbeq      ShowHelp        ; branch if so to show the help text
GetChar             lda       ,x+             ; get a character
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      DoNGU           ; branch if so to do the work
                    cmpa      #'-             ; does an option start here
                    beq       GetDash         ; branch if so
                    inc       <filecnt        ; count a name
                    lbsr      SkipNSpc        ; skip the name
ChkDash             lbsr      SkipSpcs        ; skip the spaces after it
                    bra       GetChar         ; look at the next word

* take the options after a dash. There can be more than one
GetDash             clr       -1,x            ; put a null over the dash or the last option
GetDash2            ldd       ,x+             ; get the letter and the character after it
                    ora       #$20            ; make the letter lower case
IsItA               cmpa      #'a             ; is it the a option
                    bne       IsItB           ; branch if not
                    inc       <gota           ; remember it
                    bra       FixCmdLn        ; put a null over it

IsItB               cmpa      #'b             ; is it the b option
                    bne       IsItC           ; branch if not
                    inc       <gotb           ; remember it
                    bra       FixCmdLn        ; put a null over it

IsItC               cmpa      #'c             ; is it the c option
                    bne       BadOpt          ; branch if not
                    tst       <coptflg        ; was it given before
                    bne       BadOpt          ; branch if so as that is an error
                    cmpb      #'=             ; does an equals sign follow
                    lbne      ShowHelp        ; branch if not to show the help text
                    inc       <coptflg        ; remember it
                    clr       -$01,x          ; put a null over the letter
                    clr       ,x+             ; put a null over the equals sign

* copy the text after -c= to copt and put nulls over it in the
* parameters. The character that ends it is copied as well, so there
* is room for 62 before it
                    lda       ,x              ; get the first character of the text
                    lbeq      ShowHelp        ; branch if there is none
                    cmpa      #C$SPAC         ; is it a space
                    lbeq      ShowHelp        ; branch if so as there is no text
                    cmpa      #C$CR           ; is it the end of the line
                    lbeq      ShowHelp        ; branch if so as there is no text
                    leay      <copt,u         ; point at the buffer for it
                    tfr       y,d             ; take its address
                    addd      #COPTSIZ        ; get the address of its end
                    pshs      b,a             ; save that
CopyOptLoop         lda       ,x              ; get a character
                    clr       ,x+             ; put a null over it
                    sta       ,y+             ; put it in the buffer
                    cmpy      ,s              ; is the buffer full
                    beq       OptTooLong      ; branch if so
                    tsta                      ; was it a null
                    beq       CopyOptEnd      ; branch if so as the text has ended
                    cmpa      #C$SPAC         ; was it a space
                    beq       CopyOptEnd      ; branch if so as the text has ended
                    cmpa      #C$CR           ; was it the end of the line
                    bne       CopyOptLoop     ; branch if not to go on
CopyOptEnd          leax      -1,x            ; point back at the character after the text
                    sta       ,x              ; put it back
                    leas      $02,s           ; drop the end of the buffer
                    lbra      ChkDash         ; look at the next word

OptTooLong          leas      $02,s           ; drop the end of the buffer
                    ldb       #E$BufSiz       ; the text is too long
                    orcc      #Carry          ; set carry to show an error
                    lbra      Exit            ; leave the program

* go on after an option with no value
FixCmdLn            clr       -$01,x          ; put a null over the letter
                    cmpb      #'0             ; can the next character be an option
                    lblt      ChkDash         ; branch if not to look at the next word
                    lbra      GetDash         ; take it as an option

* show an unknown option, then the help text. A is the option in lower
* case
BadOpt              leax      UnkOpt,pcr      ; point at the text before it
                    ldy       #UnkOptL        ; get its length
                    ldb       #C$CR           ; put a carriage return after the option
                    pshs      d               ; put both on the stack
                    lda       #$02            ; write to standard error
                    os9       I$Write         ; write the text
                    leax      ,s              ; point at the option
                    os9       I$WritLn        ; write it and end the line
                    puls      d               ; drop the two
                    lbra      ShowHelp        ; show the help text

* the second pass. The options are nulls now, which SkipSpcs skips
* like spaces. Take the next two lines out if yours can do without
* names
DoNGU               tst       <filecnt        ; are there any names
                    lbeq      ShowHelp        ; branch if not to show the help text
                    ldx       <parmptr        ; point at the parameters
DoLoop              lbsr      SkipSpcs        ; skip the spaces and nulls
                    cmpa      #C$CR           ; is it the end of the line
                    beq       ExitOk          ; branch if so as all are done
                    pshs      x               ; save the pointer to the name
                    bsr       ProcFile        ; do the work for it
                    puls      x               ; point at the name again
                    lbsr      SkipNSpc        ; skip the name
                    bra       DoLoop          ; go on to the next one

* do the work for one name. X points at it, with no spaces in front,
* and can have any value on return. This example writes the name and a
* carriage return
ProcFile            pshs      x               ; save the pointer to the name
                    lda       #$01            ; write to standard output
                    bsr       StrLen          ; get the length of the name
                    puls      x               ; point at the name again
                    os9       I$Write         ; write it
                    leax      CR,pcr          ; point at a carriage return
                    os9       I$WritLn        ; end the line
                    rts                       ; return to the caller

ShowHelp            equ       *               ; show the help text and leave
                    ifne      DOHELP          ; only with the help text
                    leax      >HlpMsg,pcr     ; point at the text
                    ldy       #HlpMsgL        ; get its length
                    lda       #$02            ; write to standard error
                    os9       I$WritLn        ; write it
                    endc
ExitOk              clrb                      ; there was no error
Exit                os9       F$Exit          ; leave the program

* get the length of the word at X in Y. A space, a null or a carriage
* return ends it. X ends past that character
StrLen              pshs      a               ; save the register
                    ldy       #$0000          ; start with zero
StrLenLp            lda       ,x+             ; get a character
                    beq       StrLenEx        ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       StrLenEx        ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       StrLenEx        ; branch if so
                    leay      1,y             ; count it
                    bra       StrLenLp        ; look at the next one

StrLenEx            puls      a,pc            ; restore the register and return

* copy the word at X to Y. A space, a null or a carriage return ends
* it and is not copied. On return D is the number of characters, X is
* past the character that ended it and Y is past the copy. The example
* does not use this
StrCpy              pshs      u               ; save the register
                    ldu       #$0000          ; start with zero
CopyFnLp            lda       ,x+             ; get a character
                    beq       CopyFnEx        ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       CopyFnEx        ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    beq       CopyFnEx        ; branch if so
                    sta       ,y+             ; put it in the copy
                    leau      1,u             ; count it
                    bra       CopyFnLp        ; go on to the next one

CopyFnEx            tfr       u,d             ; return the count in D
                    puls      u,pc            ; restore the register and return

* skip spaces and nulls. X points at the text. On return A is the
* first other character and X points at it
SkipSpcs            lda       ,x+             ; get a character
                    beq       SkipSpcs        ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpcs        ; branch if so
                    leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

* skip a word. X points at the text. On return A is the space, null or
* carriage return after the word and X points at it
SkipNSpc            lda       ,x+             ; get a character
                    beq       EatOut          ; branch if it is a null
                    cmpa      #C$SPAC         ; is it a space
                    beq       EatOut          ; branch if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       SkipNSpc        ; branch if not
EatOut              leax      -1,x            ; point back at the character
                    rts                       ; return to the caller

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
