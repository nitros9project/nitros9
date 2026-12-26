********************************************************************
* Format - Initialize disk media
*
* Ed.    Comments                                       Who YY/MM/DD
* ------------------------------------------------------------------
*  18    From Dragon OS-9 Level One VR 01.02.00

* The Dragon edition is slightly different from the Color Computer's
* Even though the strings  "Change from 96tpi to 48tpi? "
* and "Double sided? " are in here Dragon doesn't use them.

                    nam       Format
                    ttl       Initialize disk media

* Disassembled 02/07/09 18:53:41 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       18

                    mod       eom,name,tylg,atrv,start,size ; module header

* general variables. ClrWork clears them at the start, all but the
* first
savedu              rmb       2               ; start of the data area
PathNm              rmb       1               ; path number of the device being formatted
currtrak            rmb       2               ; track being formatted or verified
currside            rmb       2               ; side being formatted and an unused byte
sizecode            rmb       1               ; sector size code for the sector headers
sectcount           rmb       2               ; sectors read so far on this track
trk0data            rmb       2               ; layout table for track 0 side 0
trkdata             rmb       2               ; layout table for all other tracks
layoutptr           rmb       2               ; current place in the layout table

* disk geometry, first taken from the options of the device descriptor
* and then changed by the command line. The track builder uses only
* the low byte of the sector counts
mfm                 rmb       1               ; not zero for double density
tpi                 rmb       1               ; not zero for 96 tracks per inch
numsides            rmb       1               ; number of sides
ncyls               rmb       2               ; number of cylinders
trksects            rmb       2               ; sectors on the track being verified
sectors             rmb       2               ; sectors on a normal track
sectors0            rmb       2               ; sectors on track 0 side 0
dtype               rmb       1               ; device type from the descriptor
ready               rmb       1               ; not zero to skip the ready question

* values from the command line. While a track is built dresult is used
* again, to hold the end of the track buffer
dresult             rmb       2               ; decimal option value or end of the track buffer
interlv             rmb       1               ; sector interleave
optionptr           rmb       2               ; rest of the command line after the device name

* size of the disk, its clusters and its bitmap. The total is three
* bytes, high byte first
totsects            rmb       3               ; total sectors on the disk as 24 bits
ClustSz             rmb       1               ; sectors in each cluster
NumBitmapBytes      rmb       2               ; bytes in the allocation bitmap

* state of the verify pass, the bitmap being built and the system area
* at the start of the disk
badclust            rmb       1               ; not zero if this cluster has a bad sector
clustcnt            rmb       1               ; sectors left in this cluster
NoRootFDSecs        rmb       1               ; sectors for the root directory and its descriptor
NoSysSectors        rmb       2               ; sectors reserved at the start of the disk
NoSysClusters       rmb       2               ; clusters reserved and an unused byte
vfylsn              rmb       3               ; sector being verified as 24 bits
maplsn              rmb       2               ; sector number for the next system sector written
goodclusts          rmb       2               ; number of good clusters found
mapptr              rmb       2               ; place in the bitmap buffer
mapend              rmb       2               ; end of the bitmap buffer
mapbits             rmb       1               ; bits already put in this bitmap byte

* where things go in the track image being built
trkfill             rmb       2               ; where the end of track filler starts but never read
idoffset            rmb       2               ; offset of the first sector header in the track
idspacing           rmb       4               ; distance between sector headers with two unused bytes

* flags and the device table entry
skipvfy             rmb       1               ; not zero to skip the physical verify
dtentry             rmb       2               ; device table entry from the attach
cocofmt             rmb       1               ; not zero for the Color Computer track layout

* names and the interleave table. The device path buffer is 32 bytes:
* a slash, the name, then the entire device character and a space
DevPath             rmb       1               ; device pathlist starting with its slash
Device              rmb       31              ; device name without the slash
dskname             rmb       32              ; disk name given in quotes
ilvtable            rmb       40              ; sector number for each position on the track

* image of sector 0, 256 bytes, laid out by the DD symbols. The same
* address starts the track buffer, which runs on through the buffers
* after it as far as trkbufend
LSN0                rmb       256             ; sector buffer and start of the track buffer

* option buffer, used again for the bitmap sector being built, then
* the buffer for the root file descriptor
DDBuf               rmb       256             ; device options and later the bitmap sector
fdtbuf1             rmb       3               ; root file descriptor attributes and owner
fdtbuf2             rmb       9924            ; rest of the descriptor and of the track buffer
trkbufend           rmb       451             ; end of the track buffer and room for the stack
size                equ       .               ; size of the data area

name                fcs       /Format/        ; module name
                    fcb       edition         ; edition number

* three words copied to offset $F0 of sector 0. They are zero here and
* their purpose is not known
TailWord1           fdb       $0000           ; first word for the end of sector 0
TailWord2           fdb       $0000           ; second word for the end of sector 0
TailWord3           fdb       $0000           ; third word for the end of sector 0

* track layout tables. Each part is a list of pairs, a count and the
* byte to repeat, ended by a zero word. The hard disk layout is only
* 256 bytes of $E5
hdsdat              fdb       $80E5,$80E5,$0000 ; 256 bytes of $E5 then the end

* single density layout: the start of the track, then the part
* repeated for each sector, then the byte that fills the rest of the
* track. The last two words are the offset of the first sector header
* (track, side, sector, size code) and the distance from one header to
* the next. $F7 makes the disk controller write a checksum
sgtdat              fdb       $0100,$28FF,$0600,$01FC,$0CFF,$0000 ; gap then index mark then gap then the end
                    fdb       $0600,$01FE,$0400,$01F7,$0AFF,$0600 ; header sync and mark then blank header and checksum and gap
                    fdb       $01FB,$80E5,$80E5,$01F7,$0AFF,$0000 ; data sync and mark then data and checksum and gap
                    fcb       $FF             ; filler to the end of the track
                    fdb       $0043           ; offset of the first sector header
                    fdb       $0128           ; distance between sector headers

* double density layout, in the same form. $F5 and $F6 make the disk
* controller write the sync bytes
dbtdat              fdb       $504E,$0C00,$03F6,$01FC,$204E,$0000 ; gap then sync and index mark then gap then the end
                    fdb       $0C00,$03F5,$01FE,$0400,$01F7,$164E ; header sync and mark then blank header and checksum and gap
                    fdb       $0C00,$03F5,$01FB,$80E5,$80E5,$01F7 ; data sync and mark then data and checksum
                    fdb       $164E,$0000     ; gap after the sector then the end
                    fcb       $4E             ; filler to the end of the track
                    fdb       $0090           ; offset of the first sector header
                    fdb       $0152           ; distance between sector headers

* double density layout in Color Computer format, in the same form but
* without an index mark
dctdat              fdb       $204E,$0000     ; gap with no index mark then the end
                    fdb       $0800,$03F5,$01FE,$0400,$01F7,$164E ; header sync and mark then blank header and checksum and gap
                    fdb       $0C00,$03F5,$01FB,$80E5,$80E5,$01F7 ; data sync and mark then data and checksum
                    fdb       $184E,$0000     ; gap after the sector then the end
                    fcb       $4E             ; filler to the end of the track
                    fdb       $002C           ; offset of the first sector header
                    fdb       $0150           ; distance between sector headers

* program entry point. X points at the parameters and U at the data
* area
start               equ       *               ; program entry point
                    stu       <savedu         ; save the data area pointer
                    bsr       ClrWork         ; clear the work area
                    bsr       OpenDev         ; parse the device name and open the device
                    bsr       Default         ; read the geometry and options and ask to proceed
                    lbsr      GetDTyp         ; choose the track layout and work out the disk size
                    lbsr      AskBoth         ; format the tracks unless told not to
                    lbsr      InitLSN0        ; build and write sector 0
                    lbsr      ReadLSN0        ; read sector 0 back
                    lbsr      MkBMap          ; verify the disk and write the bitmap
                    lbsr      MkRootFD        ; write the root directory
                    ldu       <dtentry        ; point at the device table entry
                    os9       I$Detach        ; detach the device
                    clrb                      ; report no error
Exit                os9       F$Exit          ; end the program with the status in B

* clear the variables from the path number up to the sector 0 buffer.
* The saved data pointer is left alone
ClrWork             leay      PathNm,u        ; point at the first variable to clear
                    pshs      y               ; save it as the stopping place
                    leay      >LSN0,u         ; point past the last variable to clear
ClrOne              clr       ,-y             ; clear the next byte down
                    cmpy      ,s              ; see if that was the first variable
                    bhi       ClrOne          ; branch if there are more
                    puls      pc,y            ; drop the stopping place and return

* parse the device name at X, attach the device and open all of it for
* writing. Only a single path element is allowed. Saves the path
* number, the device table entry and the place where the options start
OpenDev             lda       ,x+             ; get the first character of the parameters
                    cmpa      #PDELIM         ; see if it starts a device name
                    beq       PrsPrm          ; branch if so
BadPath             ldb       #E$BPNam        ; report a bad path name
                    lbra      ErrExit         ; show the error and the help text

PrsPrm              os9       F$PrsNam        ; parse the device name
                    lbcs      ErrExit         ; branch if it is not valid
                    lda       #PDELIM         ; prepare to look for a second path element
                    cmpa      ,y              ; see if one follows the device name
                    beq       BadPath         ; branch if so as only a device is allowed
                    sty       <optionptr      ; save where the options start

* copy the device name from the parameter to the device path buffer,
* with its slash
                    leay      <DevPath,u      ; point at the device path buffer
MovNam              sta       ,y+             ; store the slash or the next name character
                    lda       ,x+             ; get the next name character
                    decb                      ; count it
                    bpl       MovNam          ; branch until the whole name is stored
                    leax      <Device,u       ; point at the name without its slash
                    lda       #C$SPAC         ; prepare a space
                    sta       ,y              ; end the name for the attach

                    clra                      ; use the access modes of the device
                    os9       I$Attach        ; attach the device
                    lbcs      ErrExit         ; branch if that failed
                    stu       <dtentry        ; save the device table entry
                    ldu       <savedu         ; restore the data area pointer
                    lda       #PENTIR         ; prepare the character that opens the entire device
                    ldb       #C$SPAC         ; and a space to end the path name
                    std       ,y              ; add both to the device name
                    lda       #WRITE.         ; prepare to open for writing
                    leax      <DevPath,u      ; point at the device path
                    os9       I$Open          ; open the entire device as one file
                    bcs       Exit            ; exit with the error if that failed
                    sta       <PathNm         ; save the path number
                    rts                       ; return with the device open

* read the geometry, process the options and ask whether to proceed
Default             bsr       Geometry        ; read the device geometry
                    bsr       DoOpts          ; process the options
                    lbsr      Proceed         ; show the drive name and ask to proceed
                    rts                       ; return ready to format

* read the options of the open device and save its geometry. The path
* number is still in A. The cluster size is set to one sector
Geometry            leax      >DDBuf,u        ; point at the option buffer
                    clrb                      ; ask for the path options
                    os9       I$GetStt        ; read the options of the device
                    bcs       Exit            ; exit with the error if that failed
                    ldb       PD.SID-PD.OPT,x ; get the number of sides
                    stb       <numsides       ; save it
                    ldb       PD.DNS-PD.OPT,x ; get the density flags
                    pshs      b               ; keep them for the track spacing
                    andb      #DNS.MFM        ; isolate the double density flag
                    stb       <mfm            ; save it
                    puls      b               ; recover the density flags
                    lsrb                      ; move the track spacing flag to bit 0
                    andb      #$01            ; isolate it
                    stb       <tpi            ; save it as the 96 tracks per inch flag
                    ldd       PD.CYL-PD.OPT,x ; get the number of cylinders
                    std       <ncyls          ; save it
                    ldb       PD.TYP-PD.OPT,x ; get the device type
                    stb       <dtype          ; save it
                    andb      #TYP.CCF        ; isolate the Color Computer format flag
                    stb       <cocofmt        ; save it
                    ldd       PD.SCT-PD.OPT,x ; get the sectors on a normal track
                    std       <sectors        ; save them
                    ldd       PD.T0S-PD.OPT,x ; get the sectors on track 0 side 0
                    std       <sectors0       ; save them
                    ldb       PD.ILV-PD.OPT,x ; get the sector interleave
                    stb       <interlv        ; save it
                    ldb       #$01            ; prepare one sector in each cluster
                    stb       <ClustSz        ; make that the cluster size
                    clrb                      ; report no error
                    rts                       ; return with the geometry saved

* process the options after the device name. Each routine is called
* with its table value in B and X at the next character, and returns
* with carry set to end the program. The first character that is not
* in the table ends the options without a message
DoOpts              ldx       <optionptr      ; point at the rest of the command line
OptionLoop          leay      >OptTbl,pcr     ; point at the option table
                    bsr       FindOption      ; look up the next character
                    bcs       FindOptionDone  ; return at the first character that is not an option
                    pshs      b,a             ; keep the option value
                    ldd       $02,y           ; get the offset of the routine from its entry
                    leay      d,y             ; turn it into an address
                    puls      b,a             ; recover the option value in B
                    jsr       ,y              ; call the option routine
                    bcc       OptionLoop      ; branch for the next option if it worked
                    lbra      Exit            ; otherwise exit with the status in B

* look up the next character at X in the table at Y. Returns with
* carry clear, Y at the entry and its value in D, or with carry set if
* it is not there
FindOption          lda       ,x+             ; get the next option character
FindOptionLoop      cmpa      ,y              ; compare it with this table entry
                    bne       NextOption      ; branch if it does not match
                    ldb       $01,y           ; get the value for this option
                    clra                      ; clear carry to report a match
FindOptionDone      rts                       ; return with carry set if there was no match

NextOption          leay      $04,y           ; step to the next table entry
                    tst       ,y              ; see if the table has ended
                    bne       FindOptionLoop  ; branch if not
                    coma                      ; set carry to report no match
                    rts                       ; return with no option found

* option table. Each entry is the character, the value passed in B and
* the offset from the entry to its routine. A zero byte ends the table
OptTbl              fcb       'R,'Y           ; R answers the ready question with yes
                    fdb       DoReady-*+2     ; offset from this entry to its routine
                    fcb       'r,'Y           ; the same in lowercase
                    fdb       DoReady-*+2     ; offset from this entry to its routine
                    fcb       '",$00          ; quote starts the disk name
                    fdb       DoQuote-*+2     ; offset from this entry to its routine
                    fcb       ':,$00          ; colon starts the interleave value
                    fdb       DoColon-*+2     ; offset from this entry to its routine
                    fcb       'C,$00          ; C chooses the Color Computer format
                    fdb       DoCoCo-*+2      ; offset from this entry to its routine
                    fcb       'c,$00          ; the same in lowercase
                    fdb       DoCoCo-*+2      ; offset from this entry to its routine
                    fcb       '(,$00          ; opening parenthesis is skipped
                    fdb       DoSpace-*+2     ; offset from this entry to its routine
                    fcb       '),$00          ; closing parenthesis is skipped
                    fdb       DoSpace-*+2     ; offset from this entry to its routine
                    fcb       ',,$00          ; comma is skipped
                    fdb       DoSpace-*+2     ; offset from this entry to its routine
                    fcb       C$SPAC,$00      ; space is skipped
                    fdb       DoSpace-*+2     ; offset from this entry to its routine
                    fcb       $00             ; end of the option table

* set the density from B. Nothing in the option table comes here. The
* return after it serves the characters that are skipped
DoDsity             stb       <mfm            ; save the density though no option comes here
DoSpace             rts                       ; return with nothing more to do

* skip the ready question
DoReady             stb       <ready          ; save the flag that skips the ready question
                    rts                       ; return for the next option

* set the number of sides from B. Nothing in the option table comes
* here
DoSides             stb       <numsides       ; save the number of sides though no option comes here
                    rts                       ; return for the next option

* format in the Color Computer layout
DoCoCo              inc       <cocofmt        ; choose the Color Computer track layout
                    rts                       ; return for the next option

* copy the disk name between quotes at X to dskname, up to 32
* characters, with the high bit set on the last one. The rest of a
* longer name is skipped. An empty name becomes one space
DoQuote             leay      <dskname,u      ; point at the disk name buffer
                    ldb       #32             ; allow for the longest disk name
DiskNameLoop        lda       ,x+             ; get the next character of the name
                    cmpa      #'"             ; see if it is the closing quote
                    beq       GotEndQuote     ; branch if so
                    sta       ,y+             ; store the name character
                    decb                      ; count it
                    bne       DiskNameLoop    ; branch if there is room for more
SkipToQuote         ldb       ,x+             ; get a character beyond the longest name
                    cmpb      #'"             ; see if it is the closing quote
                    beq       MarkLastChar    ; branch if so
                    cmpb      #C$SPAC         ; see if it is a control character
                    bcc       SkipToQuote     ; branch if not to keep looking
                    bra       MarkLastChar    ; end the name at a control character

GotEndQuote         lda       #C$SPAC         ; prepare a space for an empty name
                    cmpb      #32             ; see if any characters were stored
                    beq       SetNameEnd      ; branch if not
MarkLastChar        leay      -$01,y          ; back up to the last character stored
                    lda       ,y              ; get that character
SetNameEnd          adda      #$80            ; set its high bit to end the name
                    sta       ,y              ; store the end of the name
                    clrb                      ; report no error
                    rts                       ; return for the next option

* set the number of cylinders from a decimal number at X. Nothing in
* the option table comes here
                    lbsr      Decimal         ; read the number of cylinders though no option comes here
                    ldd       <dresult        ; get the value
                    std       <ncyls          ; save it as the number of cylinders
                    rts                       ; return for the next option

* set the interleave from a decimal number at X. A value over 255
* becomes 1
DoColon             lbsr      Decimal         ; read the interleave value
                    ldd       <dresult        ; get the value
                    tsta                      ; see if it fits in one byte
                    beq       SaveInterlv     ; branch if so
                    ldb       #$01            ; otherwise use an interleave of 1
SaveInterlv         stb       <interlv        ; save the interleave
OptionReturn        rts                       ; return to the caller

* set the cluster size from a decimal number at X. It must be a power
* of 2, and anything else becomes 1. Nothing in the option table comes
* here
                    lbsr      Decimal         ; read the cluster size though no option comes here
                    ldd       <dresult        ; get the value
                    tsta                      ; see if it fits in one byte
                    beq       SaveClustSz     ; branch if so
                    ldb       #$01            ; otherwise use one sector in each cluster
SaveClustSz         stb       <ClustSz        ; save the cluster size
                    negb                      ; negate the size
                    decb                      ; and take one to make a mask of its other bits
                    andb      <ClustSz        ; see if the size is a power of 2
                    beq       ClustSzDone     ; branch if so
                    ldb       #$01            ; otherwise use one sector in each cluster
                    stb       <ClustSz        ; save the corrected cluster size
ClustSzDone         clrb                      ; report no error
                    rts                       ; return for the next option

* show the title and the drive name, then ask whether to go ahead
* unless the ready option was given. A no ends the program without an
* error. A single density disk uses the track 0 sector count for every
* track
Proceed             leax      >Title,pcr      ; point at the program title
                    lbsr      PrintLn         ; show it
                    leay      >DDBuf,u        ; point at the device options
                    ldx       PD.T0S-PD.OPT,y ; get the sectors on track 0 side 0
                    tst       <mfm            ; see if the disk is double density
                    beq       SaveSectors     ; branch if not to use that for every track
                    ldx       PD.SCT-PD.OPT,y ; get the sectors on a normal track
SaveSectors         stx       <sectors        ; save the sectors on a normal track
                    leax      >FmtMsg,pcr     ; point at the start of the drive message
                    ldy       #FmtMLen        ; get its length
                    lbsr      Print           ; show it
                    leax      <DevPath,u      ; point at the device path
                    tfr       x,y             ; keep its start for showing it
FindEntireLoop      lda       ,y+             ; get the next character of the path
                    cmpa      #PENTIR         ; see if it is the entire device character
                    bne       FindEntireLoop  ; branch if not
                    pshs      y               ; save the place after it
                    lda       #C$CR           ; prepare a carriage return
                    sta       -$01,y          ; end the device name there for showing it
                    lbsr      PrintLn         ; show the device name
                    puls      y               ; recover the place
                    lda       #PENTIR         ; prepare the entire device character
                    sta       -$01,y          ; put it back in the path
                    lda       <ready          ; see if the ready option was given
                    bne       OptionReturn    ; return without asking if so
AskReady            leax      >Query,pcr      ; point at the ready question
                    ldy       #QueryLen       ; get its length
                    lbsr      GetYN           ; ask it and read the answer
                    anda      #$DF            ; make the answer uppercase
                    cmpa      #'Y             ; see if the answer is yes
                    beq       OptionReturn    ; return to go ahead if so
                    clrb                      ; prepare to exit with no error
                    cmpa      #'N             ; see if the answer is no
                    lbeq      Exit            ; exit if so
                    bra       AskReady        ; ask again after any other answer

* start a new line on standard output
LineFD              leax      >HelpCR,pcr     ; point at a lone carriage return

* show the line at X, up to its carriage return and at most 80
* characters
PrintLn             ldy       #80             ; allow for a line of 80 characters

* write the text at X to standard output. Y is the length
Print               lda       #$01            ; use standard output
                    os9       I$WritLn        ; write as far as the carriage return or the length
                    rts                       ; return with any error in B

* show the question at X, Y characters long, and read an answer of one
* character. Returns the answer in A with the other registers kept. A
* read error or the end of the input ends the program
GetYN               pshs      u,y,x,b,a       ; save the registers and make room for the answer
                    bsr       Print           ; show the question
                    leax      ,s              ; point at the saved A for the answer
                    ldy       #$0001          ; read one character
                    clra                      ; use standard input
                    os9       I$Read          ; read the answer
                    lbcs      Exit            ; exit with the error if that failed
                    bsr       LineFD          ; start a new line
                    puls      u,y,x,b,a       ; recover the registers with the answer in A
                    anda      #$7F            ; clear the parity bit of the answer
                    rts                       ; return the answer in A

* choose the track layouts and work out the total sectors and the size
* of the bitmap
GetDTyp             leax      >hdsdat,pcr     ; point at the hard disk layout
                    stx       <trk0data       ; use it for track 0
                    ldb       <dtype          ; get the device type
                    bitb      #TYP.HARD+TYP.NSF ; see if it is a hard disk or a nonstandard format
                    bne       SaveTrkData     ; branch if so to use it for all tracks
                    ldb       <cocofmt        ; see if this is Color Computer format
                    beq       FloppyLayout    ; branch if not
                    leax      >dctdat,pcr     ; point at the Color Computer layout
                    bra       SaveTrkData     ; use it for all tracks

FloppyLayout        leax      >sgtdat,pcr     ; point at the single density layout
                    stx       <trk0data       ; use it for track 0
                    tst       <mfm            ; see if the disk is double density
                    beq       SaveTrkData     ; branch if not to use it for all tracks
                    leax      >dbtdat,pcr     ; point at the double density layout
SaveTrkData         stx       <trkdata        ; save the layout for the other tracks

* total sectors: sides times cylinders, less the first track, times
* the sectors on a track, plus the sectors on track 0 side 0
                    clra                      ; clear the high byte of the multiplier
                    ldb       <numsides       ; get the number of sides
                    tfr       d,y             ; multiply by the sides
                    clrb                      ; clear the high byte of the number
                    ldx       <ncyls          ; get the number of cylinders
                    bsr       Mulbxty         ; work out the total number of track sides
                    exg       d,x             ; bring the low word into D
                    subd      #$0001          ; leave out track 0 side 0
                    bcc       LessOneTrack    ; branch if there was no borrow
                    leax      -$01,x          ; take the borrow from the high byte
LessOneTrack        exg       d,x             ; put the words back in order
                    ldy       <sectors        ; multiply by the sectors on a normal track
                    bsr       Mulbxty         ; work out the sectors beyond the first track
                    exg       d,x             ; bring the low word into D
                    addd      <sectors0       ; add the sectors on track 0 side 0
                    std       <totsects+1     ; save the low word of the total
                    exg       d,x             ; bring the high byte into B
                    adcb      #$00            ; add the carry
                    stb       <totsects       ; save the high byte of the total

* size of the bitmap in bytes: the total sectors divided by 8 and by
* the cluster size, rounded up. If it needs more than two bytes the
* format is given up
                    lda       #$08            ; prepare to divide by 8 bits in a byte
                    pshs      a               ; pass the divisor on the stack
                    ldx       <totsects+1     ; get the low word of the total sectors
                    ldb       <totsects       ; get the high byte of the total sectors
                    bsr       Div24by8        ; work out the bytes for one bit a sector
                    lda       <ClustSz        ; get the cluster size
                    pshs      a               ; pass it as the next divisor
                    bsr       Div24by8        ; work out the bytes for one bit a cluster
                    tstb                      ; see if the size fits in two bytes
                    beq       SaveMapSize     ; branch if so
                    leax      >ClustMsg,pcr   ; point at the cluster size message
                    lbsr      PrintLn         ; show it
                    lbra      AbortErr        ; give up the format

SaveMapSize         leas      $02,s           ; drop both divisors
                    stx       <NumBitmapBytes ; save the size of the bitmap
                    rts                       ; return with the disk size known

* multiply the 24 bit number in B and X by Y. Returns the 24 bit
* result in B and X
Mulbxty             lda       #$08            ; prepare to make eight bytes of room
MulClr              clr       ,-s             ; clear one byte of it
                    deca                      ; count it
                    bne       MulClr          ; branch until all are clear
                    sty       ,s              ; save the multiplier
                    stb       $02,s           ; save the high byte of the number
                    stx       $03,s           ; save its low word
MulLoop             ldd       ,s              ; get what is left of the multiplier
                    beq       MulZer          ; branch if it is used up
                    lsra                      ; shift the multiplier right
                    rorb                      ; to bring its lowest bit into carry
                    std       ,s              ; save what is left
                    bcc       MulNoC          ; branch if that bit was clear
                    ldd       $03,s           ; get the low word of the shifted number
                    addd      $06,s           ; add it to the low word of the result
                    std       $06,s           ; save the low word of the result
                    lda       $02,s           ; get the high byte of the shifted number
                    adca      $05,s           ; add it to the high byte with the carry
                    sta       $05,s           ; save the high byte of the result
MulNoC              ldd       $03,s           ; get the low word of the number
                    lslb                      ; double it
                    rola                      ; and carry into its high byte
                    std       $03,s           ; save the low word
                    lda       $02,s           ; get the highest byte of the number
                    rola                      ; double it with the carry
                    sta       $02,s           ; save the highest byte
                    bra       MulLoop         ; go round for the next bit

MulZer              leas      $05,s           ; drop everything but the result
                    puls      pc,x,b          ; return the result in B and X

* divide the 24 bit number in B and X by the byte at 2,S on entry to
* Div24by8, which must be a power of 2. The divisor stays on the
* stack. Returns the result in B and X, rounded up at each halving
HalveRoundUp        pshs      x,b             ; put the number where it can be shifted
                    lsr       ,s              ; halve the high byte
                    ror       $01,s           ; carry into the middle byte
                    ror       $02,s           ; and into the low byte
                    puls      x,b             ; recover the halved number
                    exg       d,x             ; bring the low word into D
                    adcb      #$00            ; round up by the bit shifted out
                    adca      #$00            ; carry into the upper byte of the word
                    exg       d,x             ; put the words back in order
                    adcb      #$00            ; carry into the high byte
Div24by8            lsr       $02,s           ; halve the divisor
                    bne       HalveRoundUp    ; branch until it has been used up
                    rts                       ; return the result in B and X

* ask whether a hard disk needs a physical format and return if not.
* Floppy disks always get one
AskBoth             tst       <dtype          ; see if this is a hard disk
                    bpl       FormatDisk      ; branch if not to format every track
                    leax      >Both,pcr       ; point at the physical format question
                    ldy       #BothLen        ; get its length
                    lbsr      GetYN           ; ask it and read the answer
                    anda      #$DF            ; make the answer uppercase
                    cmpa      #'Y             ; see if the answer is yes
                    beq       FormatDisk      ; branch if so
                    cmpa      #'N             ; see if the answer is no
                    bne       AskBoth         ; ask again after any other answer
                    rts                       ; return with only the logical format to do

* write every side of every track. The write track call takes the
* buffer in X, the track in U and in the low byte of Y the side in bit
* 0, double density in bit 1 and 96 tracks per inch in bit 2
FormatDisk          lda       <PathNm         ; get the device path number
                    ldb       #SS.Reset       ; ask to move the head to track 0
                    os9       I$SetStt        ; restore the drive
                    lbcs      Exit            ; exit with the error if that failed
                    ldd       #$0000          ; prepare track 0
                    std       <currtrak       ; make it the current track
                    inca                      ; prepare the code for sectors of 256 bytes
                    sta       <sizecode       ; save it for the sector headers
FormatTrackLoop     clr       <currside       ; start each track at side 0
FormatSideLoop      bsr       BuildTrack      ; build the track image
                    leax      >LSN0,u         ; point at the track buffer
                    ldu       <currtrak       ; pass the track number in U
                    clrb                      ; start with no format flags
                    tst       <mfm            ; see if the disk is double density
                    beq       CheckTpi        ; branch if not
                    tst       <cocofmt        ; see if this is Color Computer format
                    bne       SetDoubleDens   ; branch if so as track 0 is double density too
                    tst       <currtrak+1     ; see if this is track 0
                    bne       SetDoubleDens   ; branch if not
                    tst       <currside       ; see if this is side 0
                    beq       CheckTpi        ; branch if so as it stays single density
SetDoubleDens       orb       #$02            ; flag double density
CheckTpi            tst       <tpi            ; see if the disk has 96 tracks per inch
                    beq       CheckSide       ; branch if not
                    orb       #$04            ; flag 96 tracks per inch
CheckSide           lda       <currside       ; get the current side
                    beq       WriteTrack      ; branch if it is side 0
                    orb       #$01            ; flag side 1
WriteTrack          tfr       d,y             ; pass the side and flags in Y
                    lda       <PathNm         ; get the device path number
                    ldb       #SS.WTrk        ; ask to write a whole track
                    os9       I$SetStt        ; write the track image
                    lbcs      Exit            ; exit with the error if that failed
                    ldu       <savedu         ; restore the data area pointer
                    ldb       <currside       ; get the current side
                    incb                      ; step to the next side
                    stb       <currside       ; save it
                    cmpb      <numsides       ; see if all sides are done
                    bcs       FormatSideLoop  ; branch if not
                    ldd       <currtrak       ; get the current track
                    addd      #$0001          ; step to the next track
                    std       <currtrak       ; save it
                    cmpd      <ncyls          ; see if all tracks are done
                    bcs       FormatTrackLoop ; branch if not
                    rts                       ; return with the disk formatted

* expand the next part of a track layout into the track buffer at X.
* NextLayoutPart carries on from layoutptr and FillRunLoop takes the
* table address in Y. Returns X past the bytes stored and Y past the
* zero word
NextLayoutPart      ldy       <layoutptr      ; pick up the layout where it was left
FillRunLoop         ldd       ,y++            ; get the next count and byte to repeat
                    beq       BuildTrackDone  ; return at the end of this part of the layout
FillByteLoop        stb       ,x+             ; store the byte in the track buffer
                    deca                      ; count it
                    bne       FillByteLoop    ; branch until the run is complete
                    bra       FillRunLoop     ; go round for the next run

* build the image of the current track in the buffer at LSN0. A hard
* disk needs only one sector of data
BuildTrack          lda       <dtype          ; get the device type
                    bita      #TYP.HARD+TYP.NSF ; see if it is a hard disk or a nonstandard format
                    beq       BuildFloppyTrack ; branch if not to build a floppy track
                    ldy       <trkdata        ; point at the layout table
                    leax      >LSN0,u         ; point at the track buffer
                    bsr       FillRunLoop     ; fill it with one sector of data
BuildTrackDone      rts                       ; return with the buffer built

* build the image of one floppy track in the track buffer, from the
* layout tables of byte counts and values. The first side of track 0
* has a layout and a number of sectors of its own unless the disk is
* in CoCo format. The rest of the buffer is filled with the byte that
* follows the layout, and then the address field of each sector gets
* its track, side, sector number and size code
BuildFloppyTrack    ldy       <trkdata        ; assume the ordinary track layout
                    ldb       <sectors+1      ; and the sectors on an ordinary track
                    tst       <cocofmt        ; is this a CoCo format disk
                    bne       GotLayout       ; branch if so as every track is alike
                    tst       <currtrak+1     ; is this track 0
                    bne       GotLayout       ; branch if not
                    tst       <currside       ; is this side 0
                    bne       GotLayout       ; branch if not
                    ldy       <trk0data       ; the first track has its own layout
                    ldb       <sectors0+1     ; and its own number of sectors
GotLayout           sty       <layoutptr      ; remember the layout being followed
                    stb       <sectcount+1    ; count the sectors still to lay down
                    stb       <trksects+1     ; keep the number of sectors on this track
                    bsr       BuildInterleave ; work out the order of the sectors
                    leax      >LSN0,u         ; point at the track buffer
                    bsr       FillRunLoop     ; lay down the gap at the start of the track
                    sty       <layoutptr      ; the sector layout follows the track header
LaySectorLoop       bsr       NextLayoutPart  ; lay down one sector from its layout
                    dec       <sectcount+1    ; count the sector
                    bne       LaySectorLoop   ; branch until every sector is laid down
                    lda       ,y+             ; get the byte that fills the rest of the track
                    sty       <layoutptr      ; the sector address offsets come next
                    stx       <trkfill        ; remember where the sectors end
                    leay      >trkbufend,u    ; point past the end of the track buffer
                    sty       <dresult        ; keep it as the limit of the fill
                    tfr       a,b             ; make a pair of fill bytes
FillTrackLoop       std       ,x++            ; fill the rest of the track
                    cmpx      <dresult        ; is the buffer full
                    bcs       FillTrackLoop   ; branch if not
                    ldy       <layoutptr      ; point at the sector address offsets
                    ldd       ,y++            ; get the offset of the first address field
                    std       <idoffset       ; keep it
                    ldd       ,y              ; get the distance from one address field to the next
                    std       <idspacing      ; keep it too
                    clr       <sectcount+1    ; start with the first sector

* number the sectors. The two words after the fill byte give the
* offset of the first address field and the distance between address
* fields. Sector numbers start from 1 on a CoCo format disk and from 0
* on any other
                    leax      >LSN0,u         ; point at the track buffer
                    ldd       <idoffset       ; start at the first address field
                    leay      >ilvtable,u     ; point at the sector order table
AddressLoop         leax      d,x             ; step to the address field of this sector
                    ldd       <currtrak+1     ; get the track and side numbers
                    std       ,x              ; put them in the address field
                    ldb       <sectcount+1    ; get the position of this sector on the track
                    lda       b,y             ; look up its sector number
                    incb                      ; move on to the next position
                    stb       <sectcount+1    ; save it for the next time round
                    ldb       <sizecode       ; get the sector size code
                    tst       <cocofmt        ; is this a CoCo format disk
                    beq       GotSectorNumber ; branch if not as sectors count from 0
                    inca                      ; sectors count from 1 on a CoCo disk
GotSectorNumber     std       $02,x           ; put the sector number and size in the address field
                    lda       <sectcount+1    ; get the number of address fields filled in
                    cmpa      <trksects+1     ; have all the sectors been numbered
                    bcc       TrackImageDone  ; branch if so
                    ldd       <idspacing      ; get the distance to the next address field
                    bra       AddressLoop     ; go and fill it in

TrackImageDone      rts                       ; return with the track image complete

* fill the sector order table for the interleave. B is the number of
* sectors on the track; Y and B are kept. The table is only built for
* tracks 0 and 1, as later tracks are the same as track 1. An
* interleave of zero, or above the number of sectors, ends the program
BuildInterleave     pshs      y,b             ; save the layout pointer and the number of sectors
                    tfr       b,a             ; keep the number of sectors for the table arithmetic
                    ldb       <currtrak+1     ; get the track number
                    cmpb      #$01            ; is this track 0 or track 1
                    bhi       InterleaveDone  ; branch if later as the table is already right
                    leax      >ilvtable,u     ; point at the sector order table
                    leay      a,x             ; point past its last entry
                    ldb       <interlv        ; get the interleave
                    bne       CheckInterleave ; branch if there is one
InterleaveErr       leax      >Abort,pcr      ; point at the interleave message
                    lbra      PExit           ; print it and give up

CheckInterleave     cmpb      <trksects+1     ; is the interleave more than the sectors on the track
                    bhi       InterleaveErr   ; branch if so as it cannot work
                    nega                      ; make the step that wraps back round the table

* on the stack from here: the step that wraps back by one track, the
* interleave, the position where the present round began and the end
* of the table
                    pshs      y,x,b,a         ; save the wrap step and interleave and table limits
                    clra                      ; start with sector 0
PlaceSectorLoop     sta       ,x              ; put the sector number in this position
                    inca                      ; move on to the next sector number
                    cmpa      <trksects+1     ; have all the sectors been placed
                    bne       NextPosition    ; branch if not
                    leas      $06,s           ; drop the working values
InterleaveDone      puls      pc,y,b          ; restore the registers and return

NextPosition        ldb       <interlv        ; get the interleave
                    abx                       ; step that many positions along the table
                    cmpx      $04,s           ; is that past the end of the table
                    bcs       PositionInTable ; branch if not
                    ldb       ,s              ; get the step back by one whole track
                    leax      b,x             ; wrap round to the start of the table
PositionInTable     cmpx      $02,s           ; is this where the present round began
                    bne       PlaceSectorLoop ; branch if not as the position is free
                    leax      $01,x           ; move on to the next free position
                    stx       $02,s           ; start a new round there
                    bra       PlaceSectorLoop ; go and place the next sector

* build sector 0, the identification sector, in the sector buffer and
* write it. It holds the size and format of the disk, the place of the
* root directory, the creation date, the volume name and the drive
* options. The layout is sector 0, the bitmap, 16 sectors for the boot
* area, then the root directory
InitLSN0            lbsr      ClrBuf          ; clear the sector buffer and point at it
                    ldd       <totsects+1     ; get the low 16 bits of the total sectors
                    std       DD.TOT+1,x      ; record them
                    ldb       <totsects       ; get the top 8 bits of the total sectors
                    stb       DD.TOT,x        ; record them as well
                    ldd       <sectors        ; get the sectors on each track
                    std       <DD.SPT,x       ; record them
                    stb       DD.TKS,x        ; record the low byte as the track size
                    lda       <ClustSz        ; get the cluster size
                    sta       DD.BIT+1,x      ; record it as the sectors for each bitmap bit
                    clra                      ; make a 16 bit sector count
                    ldb       <NumBitmapBytes ; get the whole sectors in the bitmap
                    tst       <NumBitmapBytes+1 ; are there any bytes left over
                    beq       GotBitmapSectors ; branch if not
                    addd      #$0001          ; they need one more sector
GotBitmapSectors    addd      #$0001          ; allow for this identification sector
                    addd      #16             ; allow for the 16 sectors of the boot area
                    std       DD.DIR+1,x      ; record where the root directory descriptor goes
                    clra                      ; start with single density and one side and 48 tracks per inch
                    tst       <mfm            ; is the disk double density
                    beq       GotDensity      ; branch if not
                    ora       #FMT.DNS        ; flag double density
GotDensity          ldb       <numsides       ; get the number of sides
                    cmpb      #$01            ; is there only one
                    beq       GotSides        ; branch if so
                    ora       #FMT.SIDE       ; flag a double sided disk
GotSides            tst       <tpi            ; is the drive 96 tracks per inch
                    beq       GotTrackDensity ; branch if not
                    ora       #FMT.TDNS       ; flag the higher track density
GotTrackDensity     sta       <DD.FMT,x       ; record the disk format
                    ldd       <NumBitmapBytes ; get the number of bytes in the bitmap
                    std       DD.MAP,x        ; record it
                    lda       #$FF            ; allow every kind of access
                    sta       DD.ATT,x        ; record it as the disk attributes
                    leax      >LSN0+DD.DAT,u  ; point at the creation date
                    os9       F$Time          ; fill in the time now
                    leax      >LSN0+DD.NAM,u  ; point at the volume name
                    leay      <dskname,u      ; point at the name given on the command line
                    tst       ,y              ; was a name given
                    beq       AskDiskName     ; branch if not
CopyDiskNameLoop    lda       ,y+             ; get a character of the name
                    sta       ,x+             ; copy it to the volume name
                    bpl       CopyDiskNameLoop ; branch until the last character is copied
                    bra       MakeDiskID      ; go and make the disk identity

* no name came from the command line, so ask for one. An empty line
* asks again. The last character is marked with its high bit
AskDiskName         leax      >DName,pcr      ; point at the disk name prompt
                    ldy       #DNameLen       ; get its length
                    lbsr      Print           ; ask for the name
                    leax      >LSN0+DD.NAM,u  ; point at the volume name
                    ldy       #33             ; allow 32 characters and a carriage return
                    clra                      ; use standard input
                    os9       I$ReadLn        ; read the name
                    bcc       GotDiskName     ; branch if that worked
                    cmpa      #E$EOF          ; meant to look for end of file but the code is in B
                    bne       AskDiskName     ; ask again
AbortErr            leax      >Aborted,pcr    ; point at the message that the format is aborted
                    lbra      PExit           ; print it and give up

GotDiskName         tfr       y,d             ; get the number of characters read
                    leax      d,x             ; point past the last one
                    clr       ,-x             ; clear the carriage return
                    decb                      ; leave it out of the count
                    beq       AskDiskName     ; ask again if the line was empty
                    lda       ,-x             ; get the last character of the name
                    ora       #$80            ; mark it as the end of the name
                    sta       ,x              ; put it back

* the disk identity is the 16 bit sum of the 64 bytes from the
* creation date onwards, which takes in the volume name
MakeDiskID          leax      >LSN0+DD.DAT,u  ; point at the creation date
                    leay      <$40,x          ; point 64 bytes further on
                    pshs      y               ; keep that as the end of the sum
                    ldd       #$0000          ; start the sum at zero
DiskIDLoop          addd      ,x++            ; add in two bytes of date and name
                    cmpx      ,s              ; has the end been reached
                    bcs       DiskIDLoop      ; branch if not
                    leas      $02,s           ; drop the end pointer
                    std       >LSN0+DD.DSK,u  ; record the sum as the disk identity
                    ldd       >TailWord1,pcr  ; get the first of three constants which are all zero
                    std       >LSN0+$F0,u     ; store it near the end of the sector
                    ldd       >TailWord2,pcr  ; get the second constant
                    std       >LSN0+$F2,u     ; store it next
                    ldd       >TailWord3,pcr  ; get the third constant
                    std       >LSN0+$F4,u     ; store it last
                    lda       <PathNm         ; get the path to the disk
                    ldb       #SS.Opt         ; ask for the path options
                    leax      >LSN0+DD.OPT,u  ; point at the option area of the sector
                    os9       I$GetStt        ; record the options of the drive
                    ldb       #SS.Reset       ; ask for the head to go back to track 0
                    os9       I$SetStt        ; restore the drive
                    lbcs      Exit            ; leave if that failed
                    leax      >LSN0,u         ; point at the finished sector
                    lbra      WritSec         ; write it and return

* close the disk and open it again for reading, read sector 0 back,
* and open it once more for update. This makes the system take up the
* new format. Any failure is reported as a bad system sector
ReadLSN0            lda       <PathNm         ; get the path to the disk
                    os9       I$Close         ; close it
                    leax      <DevPath,u      ; point at the device name
                    lda       #READ.          ; open it for reading only
                    os9       I$Open          ; open the freshly formatted disk
                    lbcs      BadSectorErr    ; give up if that failed
                    sta       <PathNm         ; save the new path
                    leax      >LSN0,u         ; point at the sector buffer
                    ldy       #256            ; ask for one whole sector
                    os9       I$Read          ; read the identification sector back
                    lbcs      BadSectorErr    ; give up if that failed
                    lda       <PathNm         ; get the path to the disk
                    os9       I$Close         ; close it again
                    leax      <DevPath,u      ; point at the device name
                    lda       #UPDAT.         ; open it for reading and writing
                    os9       I$Open          ; open it so that the driver knows the new format
                    lbcs      BadSectorErr    ; give up if that failed
                    sta       <PathNm         ; save the path for the rest of the work
                    rts                       ; return with the disk open

* read every sector, unless the user of a hard disk says not to, and
* build and write the allocation bitmap, which starts at sector 1. A
* bit that is set is a cluster in use or bad
MkBMap              lda       <dtype          ; get the device type
                    clr       <skipvfy        ; assume the sectors will be verified
                    bita      #TYP.HARD       ; is it a hard disk
                    beq       StartBitmap     ; branch if not as a floppy is always verified
AskVerify           leax      >Verify,pcr     ; point at the verify question
                    ldy       #VerifyLen      ; get its length
                    lbsr      GetYN           ; ask whether to read every sector
                    anda      #$DF            ; make the answer upper case
                    cmpa      #'Y             ; is it yes
                    beq       StartBitmap     ; branch if so
                    cmpa      #'N             ; is it no
                    bne       AskVerify       ; ask again if it is neither

                    sta       <skipvfy        ; flag that the sectors are not to be verified

* clear the counters and set up the bitmap buffer
StartBitmap         ldd       <sectors0       ; get the sectors on the first track
                    std       <trksects       ; make that the limit for the first track
                    clra                      ; make a 16 bit zero
                    clrb                      ; clear the low byte as well
                    std       <goodclusts     ; no good clusters so far
                    std       <currtrak       ; start at track 0
                    std       <sectcount      ; no sectors counted on this track
                    std       <vfylsn+1       ; start at the first sector of the disk
                    stb       <vfylsn         ; clear the top byte of the sector number as well
                    sta       <mapbits        ; no bits in the present bitmap byte
                    leax      >DDBuf,u        ; point at the bitmap buffer
                    stx       <mapptr         ; start filling it at the first byte
                    lbsr      ClrSec          ; clear it
                    leax      >$0100,x        ; point past its end
                    stx       <mapend         ; keep that as the limit
                    clra                      ; make a 16 bit sector number
                    ldb       #$01            ; the bitmap starts at sector 1
                    std       <maplsn         ; remember which bitmap sector comes next
                    lda       <ClustSz        ; get the cluster size
                    sta       <clustcnt       ; count down the sectors in the first cluster
                    clr       <badclust       ; no bad sector in this cluster yet

* work out the sectors the system needs: sector 0, the bitmap, 16 for
* the boot area and 8 for the root directory. They are rounded up to
* whole clusters, and what is left over goes to the root directory.
* The cluster size is a power of two, so halving both until it reaches
* one does the division
                    clra                      ; make a 16 bit sector count
                    ldb       <NumBitmapBytes ; get the whole sectors in the bitmap
                    tst       <NumBitmapBytes+1 ; are there any bytes left over
                    beq       AddSystemSectors ; branch if not
                    addd      #$0001          ; they need one more sector
AddSystemSectors    addd      #$0009          ; add the identification sector and 8 for the root directory
                    addd      #16             ; add the 16 sectors of the boot area
                    std       <NoSysSectors   ; save the number of system sectors
                    lda       <ClustSz        ; get the cluster size
SystemClusterLoop   lsra                      ; halve it
                    bcs       GotSystemClusters ; branch when the division is done
                    lsr       <NoSysSectors   ; halve the system sectors to match
                    ror       <NoSysSectors+1 ; carry on into the low byte
                    bcc       SystemClusterLoop ; branch if they divided exactly
                    inc       <NoSysSectors+1 ; round up to a whole cluster
                    bne       SystemClusterLoop ; branch if there is no carry
                    inc       <NoSysSectors   ; carry into the high byte
                    bra       SystemClusterLoop ; go and halve again

GotSystemClusters   ldb       <NoSysSectors+1 ; get the number of system clusters
                    stb       <NoSysClusters  ; save it for marking the bitmap
                    lda       <ClustSz        ; get the cluster size
                    mul                       ; turn the clusters back into sectors
                    std       <NoSysSectors   ; save the system sectors rounded up to whole clusters
                    subd      #$0001          ; leave out the identification sector
                    subb      <NumBitmapBytes ; leave out the whole bitmap sectors
                    sbca      #$00            ; carry the borrow into the high byte
                    subd      #16             ; leave out the boot area
                    tst       <NumBitmapBytes+1 ; is there a part filled bitmap sector
                    beq       GotRootSectors  ; branch if not
                    subd      #$0001          ; leave that out as well
GotRootSectors      stb       <NoRootFDSecs   ; the rest belong to the root directory

* check the next sector. A bad one marks its whole cluster, but a bad
* one among the system sectors ends the program
CheckSectorLoop     tst       <skipvfy        ; are the sectors to be verified
                    bne       CountSector     ; branch if not
                    lda       <PathNm         ; get the path to the disk
                    leax      >LSN0,u         ; point at the sector buffer
                    ldy       #256            ; ask for one whole sector
                    os9       I$Read          ; try to read the next sector
                    bcc       CountSector     ; branch if it is good
                    os9       F$PErr          ; report the error
                    lbsr      NextSec         ; step over the bad sector
                    lda       #$FF            ; make a flag for a bad sector
                    sta       <badclust       ; mark the whole cluster as bad
                    tst       <vfylsn         ; is it beyond the first 65536 sectors
                    bne       CountSector     ; branch if so as it is not a system sector
                    ldx       <vfylsn+1       ; get the number of the bad sector
                    cmpx      <NoSysSectors   ; compare it with the number of system sectors
                    bhi       CountSector     ; branch if the system can do without it

* give up with the bad system sector message. The entry after it
* prints the message at X and leaves the program with no error status
BadSectorErr        leax      >BadSect,pcr    ; point at the bad system sector message
PExit               lbsr      PrintLn         ; print the message
                    clrb                      ; report no error to the parent
                    lbra      Exit            ; leave the program

* count the sector on its track. At the end of each track its number
* is shown as three hexadecimal digits, 16 to a line, when the sectors
* are being verified
CountSector         ldd       <sectcount      ; get the sectors counted on this track
                    addd      #$0001          ; count this one
                    std       <sectcount      ; save the count
                    cmpd      <trksects       ; is that the end of the track
                    bcs       CountCluster    ; branch if not
                    clr       <sectcount      ; start counting again for the next track
                    clr       <sectcount+1    ; clear the low byte as well
                    tst       <skipvfy        ; are the sectors being verified
                    bne       NextTrack       ; branch if not as it goes too fast to show
                    lda       #C$SPAC         ; get a space to follow the number
                    pshs      a               ; put it at the end of the text
                    lda       <currtrak+1     ; get the low byte of the track number
                    lbsr      HexDigit        ; convert it to two digits
                    pshs      b,a             ; put them in front of the space
                    lda       <currtrak       ; get the high byte of the track number
                    lbsr      HexDigit        ; convert it to two digits
                    pshs      b               ; keep only the lower digit
                    tfr       s,x             ; point at the finished text
                    ldy       #4              ; it is three digits and a space
                    lbsr      Print           ; show the track number
                    lda       $02,s           ; get the last digit
                    cmpa      #'F             ; is it the sixteenth number on the line
                    bne       DropTrackText   ; branch if not
                    lbsr      LineFD          ; start a new line
DropTrackText       leas      $04,s           ; drop the text
NextTrack           ldd       <currtrak       ; get the track number
                    addd      #$0001          ; move on to the next track
                    std       <currtrak       ; save it
                    ldd       <sectors        ; get the sectors on an ordinary track
                    std       <trksects       ; make that the limit from now on

* at the end of each cluster put its bit in the bitmap and count it if
* it is good
CountCluster        dec       <clustcnt       ; count the sector off the cluster
                    bne       NextLSN         ; branch if the cluster is not finished
                    bsr       AddBitmapBit    ; put the cluster in the bitmap
                    tst       <badclust       ; was there a bad sector in it
                    bne       StartCluster    ; branch if so
                    ldx       <goodclusts     ; get the number of good clusters
                    leax      $01,x           ; count this one
                    stx       <goodclusts     ; save the count
StartCluster        clr       <badclust       ; the next cluster starts out good
                    lda       <ClustSz        ; get the cluster size
                    sta       <clustcnt       ; count down the sectors in the next cluster

* move on to the next sector until the whole disk has been covered
NextLSN             ldb       <vfylsn         ; get the top byte of the sector number
                    ldx       <vfylsn+1       ; get the rest of it
                    leax      $01,x           ; move on to the next sector
                    bne       CompareLSN      ; branch if there is no carry
                    incb                      ; carry into the top byte
CompareLSN          cmpb      <totsects       ; compare the top byte with the size of the disk
                    bcs       SaveLSN         ; branch if there is more to do
                    cmpx      <totsects+1     ; compare the rest with the size of the disk
                    bcc       PadBitmap       ; branch if that was the last sector
SaveLSN             stb       <vfylsn         ; save the top byte of the sector number
                    stx       <vfylsn+1       ; save the rest of it
                    lbra      CheckSectorLoop ; go and check the next sector

* the disk is finished. Pad the last bitmap sector with set bits until
* it is full and has been written
PadBitmap           lda       #$FF            ; make a flag for a sector in use
                    sta       <badclust       ; the bits past the end of the disk are not free
                    leay      >DDBuf,u        ; point at the start of the bitmap buffer
PadBitmapLoop       cmpy      <mapptr         ; has the last bitmap sector been written
                    beq       GoodSect        ; branch if so
                    bsr       AddBitmapBit    ; pad the bitmap with one more bit
                    bra       PadBitmapLoop   ; go and see if it is full

* add one bit to the bitmap, taken from the bad cluster flag. A full
* buffer is written to the disk and cleared
AddBitmapBit        ldx       <mapptr         ; point at the bitmap byte being filled
                    lda       <badclust       ; get the bad cluster flag
                    rora                      ; move it into the carry
                    rol       ,x+             ; shift it into the byte and move past it
                    inc       <mapbits        ; count the bit
                    lda       <mapbits        ; get the number of bits in the byte
                    cmpa      #$08            ; is the byte full
                    bcs       AddBitDone      ; branch if not
                    clr       <mapbits        ; start a new byte
                    stx       <mapptr         ; save the pointer to it
                    cmpx      <mapend         ; is the bitmap sector full
                    bne       AddBitDone      ; branch if not
                    bsr       WriteBitmap     ; write it to the disk
                    leax      >DDBuf,u        ; point at the bitmap buffer
                    stx       <mapptr         ; start filling it from the first byte
                    lbsr      ClrSec          ; clear it for the next bitmap sector
AddBitDone          rts                       ; return with the bit in place

* convert the byte in A to two hexadecimal characters, the high digit
* in A and the low digit in B
HexDigit            tfr       a,b             ; keep a copy for the low digit
                    lsra                      ; move the high digit down
                    lsra                      ; by a second bit
                    lsra                      ; by a third bit
                    lsra                      ; by the last bit
                    andb      #$0F            ; keep only the low digit
                    addd      #$3030          ; turn both into characters
                    cmpa      #'9             ; is the high digit above nine
                    bls       HighDigitDone   ; branch if not
                    adda      #$07            ; move it up to the letters
HighDigitDone       cmpb      #'9             ; is the low digit above nine
                    bls       LowDigitDone    ; branch if not
                    addb      #$07            ; move it up to the letters
LowDigitDone        rts                       ; return with the digits in A and B

* print the number of good sectors as six hexadecimal digits. It is
* the number of good clusters multiplied by the cluster size, worked
* out in 24 bits
GoodSect            lbsr      LineFD          ; start a new line
                    leax      >NumGood,pcr    ; point at the good sectors message
                    ldy       #NumGoodLen     ; get its length
                    lbsr      Print           ; print it
                    ldb       <ClustSz        ; get the cluster size
                    clra                      ; clear the top byte of a 24 bit number
                    ldx       <goodclusts     ; get the number of good clusters
                    pshs      x,a             ; put the 24 bit number on the stack
GoodSectorLoop      lsrb                      ; halve the cluster size
                    bcs       ShowGoodSectors ; branch when it reaches one
                    lsl       $02,s           ; double the low byte of the count
                    rol       $01,s           ; carry on into the middle byte
                    rol       ,s              ; carry on into the top byte
                    bra       GoodSectorLoop  ; go and halve again

ShowGoodSectors     puls      x,a             ; get the number of good sectors
                    ldb       #C$CR           ; end the text with a carriage return
                    pshs      b               ; put it at the end of the text
                    tfr       d,y             ; keep the top byte
                    tfr       x,d             ; get the low 16 bits
                    tfr       b,a             ; pick out the low byte
                    bsr       HexDigit        ; convert it to two digits
                    pshs      b,a             ; put them in front of the carriage return
                    tfr       x,d             ; get the low 16 bits again
                    bsr       HexDigit        ; convert the middle byte
                    pshs      b,a             ; put it in front of the low byte
                    tfr       y,d             ; get the top byte back
                    bsr       HexDigit        ; convert it as well
                    pshs      b,a             ; put it at the front
                    tfr       s,x             ; point at the finished number
                    lbsr      PrintLn         ; print it
                    leas      $07,s           ; drop the text
                    rts                       ; return with the summary printed

* write the bitmap buffer to the next bitmap sector. The system
* clusters are marked in the first one. The disk is then moved back to
* where the checking left off if there is more to check. Y is kept
WriteBitmap         pshs      y               ; save the caller value
                    clra                      ; make a 16 bit sector number
                    ldb       #$01            ; the first bitmap sector is sector 1
                    cmpd      <maplsn         ; is this the first one
                    bne       WriteBitmapSector ; branch if not
                    leax      >DDBuf,u        ; point at the bitmap
                    clra                      ; make a 16 bit count
                    ldb       <NoSysClusters  ; get the number of system clusters
                    tfr       d,y             ; pass it as the number of bits
                    clrb                      ; start at the first bit
                    os9       F$AllBit        ; mark the system clusters as in use
                    lbcs      BadSectorErr    ; give up if that failed
WriteBitmapSector   lbsr      GetSec          ; seek to the bitmap sector
                    leax      >DDBuf,u        ; point at the bitmap
                    lbsr      WritSec         ; write it
                    ldd       <totsects       ; get the top 16 bits of the total sectors
                    cmpd      <vfylsn         ; compare them with the present sector number
                    bcs       NextBitmapSector ; branch if that is past the end of the disk
                    bhi       ResumeChecking  ; branch if there are sectors left to check
                    ldb       <totsects+2     ; get the low byte of the total sectors
                    cmpb      <vfylsn+2       ; compare it with the present sector number
                    bcc       NextBitmapSector ; branch if there is nothing left to check
ResumeChecking      lbsr      NextSec         ; go back to where checking left off
NextBitmapSector    ldd       <maplsn         ; get the bitmap sector number
                    addd      #$0001          ; move on to the next one
                    std       <maplsn         ; save it
                    puls      pc,y            ; restore the register and return

* make the root directory after the boot area: its file descriptor, a
* first sector with the two entries that both lead to the directory
* itself, and then empty sectors
MkRootFD            ldd       #16             ; allow for the boot area after the bitmap
                    addd      <maplsn         ; add the sector that follows the bitmap
                    std       <maplsn         ; save the sector of the root directory descriptor
                    bsr       GetSec          ; seek to it
                    leax      >fdtbuf1,u      ; point at the descriptor buffer
                    bsr       ClrSec          ; clear it
                    leax      >fdtbuf2,u      ; point at the date last modified
                    os9       F$Time          ; fill in the time now
                    leax      >fdtbuf1,u      ; point at the descriptor again
                    lda       #DIR.+PEXEC.+PWRIT.+PREAD.+EXEC.+UPDAT. ; a directory that everyone may read and write and execute
                    sta       FD.ATT,x        ; record the attributes
                    lda       #$02            ; it is linked from its own two entries
                    sta       FD.LNK,x        ; record the link count
                    clra                      ; make a 16 bit size
                    ldb       #DIR.SZ*2       ; two entries of 32 bytes each
                    std       FD.SIZ+2,x      ; record the size of the directory
                    ldb       <NoRootFDSecs   ; get the sectors set aside for the root directory
                    decb                      ; leave out the descriptor itself
                    stb       <FD.SEG+FDSL.B+1,x ; record the length of its only segment
                    ldd       <maplsn         ; get the sector of the descriptor
                    addd      #$0001          ; the directory starts in the next one
                    std       <FD.SEG+FDSL.A+1,x ; record where the segment starts
                    bsr       WritSec         ; write the descriptor
                    bsr       ClrBuf          ; clear the sector buffer and point at it
                    ldd       #$2EAE          ; get a full stop and one that ends a name
                    std       DIR.NM,x        ; name the parent entry with two of them
                    stb       <DIR.SZ+DIR.NM,x ; name the entry for the directory itself with one
                    ldd       <maplsn         ; get the sector of the root descriptor
                    std       <DIR.FD+1,x     ; the root directory is its own parent
                    std       <DIR.SZ+DIR.FD+1,x ; and the second entry is the directory itself
                    bsr       WritSec         ; write the first sector of the directory
                    bsr       ClrBuf          ; clear the sector buffer for the empty sectors
                    ldb       <NoRootFDSecs   ; get the sectors set aside for the root directory
EmptySectorLoop     decb                      ; count one off
                    bne       WriteEmptySector ; branch if there are more to write
                    rts                       ; return with the directory complete

WriteEmptySector    pshs      b               ; save the count
                    bsr       WritSec         ; write an empty directory sector
                    puls      b               ; get the count back
                    bra       EmptySectorLoop ; go and see if there are more

* clear the 256 byte sector buffer and return with X pointing at it.
* The second entry clears the 256 bytes at X. A and B return as zero
ClrBuf              leax      >LSN0,u         ; point at the sector buffer
ClrSec              clra                      ; clear the byte to store and the high offset
                    clrb                      ; start at offset 0 and then work down from 255
ClrSecLoop          sta       d,x             ; clear one byte
                    decb                      ; move on to the next
                    bne       ClrSecLoop      ; branch until all 256 are clear
                    rts                       ; return with X at the buffer

* write the 256 bytes at X at the present position of the disk. An
* error ends the program
WritSec             lda       <PathNm         ; get the path to the disk
                    ldy       #256            ; write one whole sector
                    os9       I$Write         ; write it at the present position
                    lbcs      Exit            ; leave if that failed
                    rts                       ; return with the sector written

* seek to the bitmap or root directory sector whose 16 bit number is
* held in memory. The entry further down seeks to the position in X
* and U, and gets the data area pointer back into U. An error ends the
* program
GetSec              clra                      ; clear the top byte of the position
                    ldb       <maplsn         ; get the high byte of the sector number
                    tfr       d,x             ; make the high half of the position
                    lda       <maplsn+1       ; get the low byte of the sector number
                    clrb                      ; a sector starts at a multiple of 256
                    tfr       d,u             ; make the low half of the position
SeekSec             lda       <PathNm         ; get the path to the disk
                    os9       I$Seek          ; move to the position
                    ldu       <savedu         ; get the data area pointer back
                    lbcs      Exit            ; leave if the seek failed
                    rts                       ; return with the disk in position

* seek to the sector after the one being checked
NextSec             ldx       <vfylsn         ; get the high half of the position
                    lda       <vfylsn+2       ; get the low byte of the sector number
                    clrb                      ; a sector starts at a multiple of 256
                    addd      #$0100          ; move on by one sector
                    tfr       d,u             ; make the low half of the position
                    bcc       SeekSec         ; branch if there is no carry
                    leax      $01,x           ; carry into the high half
                    bra       SeekSec         ; go and seek to it

* nothing calls this code. It prints the 16 bit number at Y in
* decimal, with spaces for leading zeros. The high byte of Y counts up
* the digit and the low byte is the character that stands for a zero
                    ldd       ,y              ; get the number to print
                    leau      >LSN0,u         ; build the text in the sector buffer
                    leax      >DecimalPowers,pcr ; point at the powers of ten
                    ldy       #$2F20          ; one below the digit 0 with a space for leading zeros
DecimalDigitLoop    leay      >$0100,y        ; count up the digit
                    subd      ,x              ; take away the power of ten
                    bcc       DecimalDigitLoop ; branch if it still fits
                    addd      ,x++            ; put back the one too many and move on
                    pshs      b,a             ; save the remainder
                    ldd       ,x              ; is this the last power of ten
                    tfr       y,d             ; get the digit and the leading zero character
                    beq       LastDecimalDigit ; branch if so
                    ldy       #$2F30          ; a later zero is to be printed as a zero
                    cmpd      #$3020          ; is this a leading zero
                    bne       StoreDecimalDigit ; branch if not
                    ldy       #$2F20          ; stay with spaces for leading zeros
                    tfr       b,a             ; print a space in its place
StoreDecimalDigit   sta       ,u+             ; put the character in the text
                    puls      b,a             ; get the remainder back
                    bra       DecimalDigitLoop ; go and work out the next digit

LastDecimalDigit    sta       ,u+             ; put the last digit in the text
                    lda       #C$CR           ; end it with a carriage return
                    sta       ,u              ; put that in the text
                    ldu       <savedu         ; get the data area pointer back
                    leas      $02,s           ; drop the remainder
                    leax      >LSN0,u         ; point at the text
                    lbsr      PrintLn         ; print it
                    rts                       ; return with the number printed

* the powers of ten for the decimal conversion, ended by a zero
DecimalPowers       fdb       10000,1000,100,10,1,0 ; the powers of ten and a zero to end them

* read a decimal number from the text at X and save it. A number that
* is zero, missing or above 65535 is saved as one. X ends past the
* character that stopped it
Decimal             ldd       #$0000          ; start from zero
DecimalLoop         bsr       DecBin          ; take in one digit
                    bcs       DecimalDefault  ; branch if the number is too big
                    bne       DecimalLoop     ; branch if there may be more digits
                    std       <dresult        ; save the number
                    bne       DecimalDone     ; branch if it is not zero
DecimalDefault      ldd       #$0001          ; use one in place of nothing or too much
                    std       <dresult        ; save it
DecimalDone         rts                       ; return with the number saved

* take one decimal digit from the text at X into the number in D. Zero
* is set when the character was not a digit, and carry is set when the
* number is too big. X moves past the character and Y is kept
DecBin              pshs      y,b,a           ; save the number so far
                    ldb       ,x+             ; get the next character
                    subb      #'0             ; turn a digit into its value
                    cmpb      #10             ; is it a digit
                    bcc       NotDecimalDigit ; branch if not
                    lda       #$00            ; make the value 16 bits
                    ldy       #10             ; add the number so far ten times
TimesTenLoop        addd      ,s              ; add it once
                    bcs       DecBinDone      ; branch if the number is too big
                    leay      -$01,y          ; count the addition
                    bne       TimesTenLoop    ; branch until all ten are done
                    std       ,s              ; replace the saved number with the new one
                    andcc     #^Zero          ; flag that there may be more digits
DecBinDone          puls      pc,y,b,a        ; return with the number in D

NotDecimalDigit     orcc      #Zero           ; flag the end of the number
                    puls      pc,y,b,a        ; return with the number unchanged in D

* report the error code in B, print the help and leave the program
* with no error status
ErrExit             lda       #$02            ; use standard error
                    os9       F$PErr          ; report the error in B
                    leax      <HelpMsg,pcr    ; point at the help text
                    ldy       #340            ; longer than the text as it stops at a carriage return
                    lda       #$02            ; use standard error
                    os9       I$WritLn        ; print the help
                    clrb                      ; report no error to the parent
                    os9       F$Exit          ; leave the program

* the messages. The empty line shares the carriage return that ends
* the title
Title               fcb       C$LF            ; start on a new line
                    fcc       "DRAGON FORMAT UTILITY" ; the program title
HelpCR              fcb       C$CR            ; ends the title and also serves as an empty line
HelpMsg             fcc       "Use: FORMAT /devname <opts>" ; how to use the program
                    fcb       C$LF            ; end of the usage line
                    fcc       "  opts: R  - Ready" ; the option that skips the ready question
                    fcb       C$LF            ; end of the option line
                    fcc       /        "disk name"/ ; the option that names the disk
                    fcb       C$LF,C$CR       ; a blank line and the end of the help
FmtMsg              fcc       "Formatting drive " ; comes before the device name
FmtMLen             equ       *-FmtMsg        ; length of the formatting message

Query               fcc       "y (yes) or n (no)" ; the answers that are allowed
                    fcb       C$LF            ; the question goes on a line of its own
                    fcc       "Ready?  "      ; asks for leave to start
QueryLen            equ       *-Query         ; length of the ready question

* error messages and prompts. The bad system sector message has no
* carriage return, so it runs on into the aborted message. Four of the
* questions are left over from another edition and are never used
Abort               fcc       "ABORT Interleave value out of range" ; the interleave is zero or more than the sectors on a track
                    fcb       C$CR            ; end of the interleave message
DName               fcc       "Disk name: "   ; asks for the volume name
DNameLen            equ       *-DName         ; length of the disk name prompt
                    fcc       "How many Cylinders (Tracks?) : " ; a question that is never asked
BadSect             fcc       "Bad system sector, " ; runs on into the message below
Aborted             fcc       "FORMAT ABORTED" ; the format was given up
                    fcb       C$CR            ; end of the aborted message
ClustMsg            fcc       "Cluster size mismatch" ; the disk is too big for the cluster size
                    fcb       C$CR            ; end of the cluster message
                    fcc       "Double density? " ; a question that is never asked
TPIChg              fcc       "Change from 96tpi to 48tpi? " ; a question that is never asked
DSided              fcc       "Double sided? " ; a question that is never asked
NumGood             fcc       "Number of good sectors: $" ; comes before the number of good sectors in hexadecimal
NumGoodLen          equ       *-NumGood       ; length of the good sectors message
Both                fcc       "Both PHYSICAL and LOGICAL format? " ; asks whether a hard disk needs a physical format
BothLen             equ       *-Both          ; length of the format question
Verify              fcc       "Physical Verify desired? " ; asks whether to read every sector of a hard disk
VerifyLen           equ       *-Verify        ; length of the verify question

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
