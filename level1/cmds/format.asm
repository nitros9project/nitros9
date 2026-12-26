********************************************************************
* Format - RBF Disk format program
*
* Notes:
*   1. If the TYP.DSQ bit in IT.TYP is clear, then the total number
*      of sectors is NOT multiplied by the bytes per sector.  This
*      means that descriptors using partition offsets will need to
*      fill IT.CYL, IT.SID and IT.SCT with values that reflect the
*      number of 256 byte sectors on the disk.
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*  22      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.
*
*  23      2003/01/06  JC
* Format incorrect/clusters summary: now, specifying cluster size works.
* Fixed bug where format showed an improper number of sectors formatted
* at the summary if the number of sectors was a large number.
* This was most notable when formatting large disks, such as hard drives.
*
*  24      2004/07/20  Boisy G. Pitre
* Revamped to display summary similar to OS-9/68K. Also, format now
* checks the TYPH.DSQ bit in order to query the drive for its size.
* A rolling track counter that stays on the same line is now used
* instead of the scrolling track counter, and 4 byte track numbers
* are now shown instead of 3 byte track numbers.
* Also, if a cluster size is not specified on the command line,
* the best one is automatically calculated.
*
*       2005-10-25  P.Harvey-Smith.
* Added support for formatting Dragon floppies, this is required because
* dragon floppies are aranged thus :-
*	LSN	Purpose
*	0	Standard LSN0
*	1	Blockmap
*	2-17	Boot area (as on track 35 of CoCo disk).
*	18	Begining of root dir
*	19+	Continuation of root dir ? and data sectors.
*
* Note as a limitation of this scheme, is that disks with more than 2048
* sectors, need to have a cluster size of 2 as only one sector is available
* for the block map.
*
* To format a floppy with dragon format, you need to use the command line
* parameter 'FD' (format, Dragon).
*
*       2005-10-26  P.Harvey-Smith
* Determined the purpose and commented some of the unknown memory vars,
* also renamed others to more closeley represent their purpose, e.g.
* there where two 'cluster size' vars, one was inface number of bytes in
* bitmap, so that got renamed :)
* Format can now correctly build a DragonData OS-9 compatible disk
* that can have (under OS-9) cobbler run on it, and will subsequently then
* boot.
*
*  25   2005-10-26  Boisy G. Pitre
* Fixed an issue where the bitmap sector wasn't being properly set up
* due to some incorrect assumptions.  The result was that copying a file
* to a newly formatted hard drive would, in cases where the drive was
* large, wipe out the bitmap sector and root directory area.
*
*       2020-01-05  David Ladd
* Added enhanced sector data for the special 20 sector per track on
* floppy disks.  Added new option E to allow using this enhanced
* sector data.

                    nam       Format
                    ttl       RBF Disk format program

* Disassembled 02/07/17 11:00:13 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

DOHELP              set       0               ; set to 1 to include the usage message
DOROLL              set       0               ; set to 1 to include the unused option screen

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       25

                    mod       eom,name,tylg,atrv,start,size ; module header

* working storage on the direct page. ClrWork clears everything from
* diskpath up to LSN0, so the variables ahead of diskpath start
* undefined
savedu              rmb       2               ; the data area pointer kept for restoring U
totsects            rmb       3               ; total sectors on the disk as 24 bits
tmpnum              rmb       4               ; a 32 bit number to print in decimal
sectmode            rmb       1               ; zero when the drive gave its size as a sector count
diskpath            rmb       1               ; path number of the open disk
currtrak            rmb       2               ; the track being formatted or verified
currside            rmb       2               ; the side being formatted in the first byte
idsizecode          rmb       1               ; size code written in each sector ID field
sectcount           rmb       2               ; sectors done so far in this track
trk0data            rmb       2               ; the layout table for track 0
trkdata             rmb       2               ; the layout table for all other tracks

* layoutptr walks the track layout table while a track is built
layoutptr           rmb       2               ; the place reached in the layout table
mfm                 rmb       1               ; non zero for double density
maxmfm              rmb       1               ; the highest density the drive can do
tpi                 rmb       1               ; non zero for 96 tracks per inch
numsides            rmb       1               ; number of sides to format
ncyls               rmb       2               ; number of cylinders

* the track builder uses only the low byte of trksects
trksects            rmb       2               ; sectors in the current track
sectors             rmb       2               ; sectors per track
sectors0            rmb       2               ; sectors per track on track 0
bps                 rmb       1               ; sector size in units of 256 bytes
dtype               rmb       1               ; disk device type from the descriptor
dns                 rmb       1               ; density capability byte from the descriptor
sas                 rmb       1               ; minimum segment allocation in sectors
ready               rmb       1               ; non zero to skip the ready question
dresult             rmb       2               ; result of a decimal conversion
interlv             rmb       1               ; sector interleave value
optptr              rmb       2               ; address of the options after the device name
clustsiz            rmb       1               ; sectors per cluster whether given or worked out
clustspecified      rmb       1               ; non zero if the cluster size was given as an option
NumBitmapBytes      rmb       2               ; number of bytes in the cluster allocation bitmap

* counters for the verify pass and the bitmap. The three bytes lsnhigh,
* lsnmid and lsnlow are one 24 bit sector number
badclust            rmb       1               ; non zero if this cluster holds a bad sector
clustcnt            rmb       1               ; sectors left to check in this cluster
NoRootFDSecs        rmb       1               ; sectors in the root directory with its file descriptor
NoSysSectors        rmb       2               ; sectors reserved for the system at the start of the disk
NoSysClusters       rmb       2               ; clusters reserved for the system
lsnspare            rmb       1               ; not used
lsnhigh             rmb       1               ; high byte of the sector being verified
lsnmid              rmb       1               ; middle byte of the sector being verified
lsnlow              rmb       1               ; low byte of the sector being verified
maplsn              rmb       2               ; sector number of the next bitmap sector
oksects             rmb       3               ; count of good clusters as 24 bits

* the bitmap is built one bit per cluster in optbuf and written a
* sector at a time
mapptr              rmb       2               ; the bitmap byte being filled
mapend              rmb       2               ; end of the bitmap sector buffer
bitcount            rmb       1               ; bits placed in the current bitmap byte

* positions in the track image, taken from the end of the layout table
fillstart           rmb       2               ; end of the track layout and start of the fill
idoffset            rmb       2               ; offset of the first sector ID field in the track
idstride            rmb       2               ; distance from one sector ID field to the next
unusedvar1          rmb       1               ; not used
unusedvar2          rmb       1               ; not used
noverify            rmb       1               ; non zero to skip the physical verify
dtentry             rmb       2               ; device table entry from I$Attach

* toffshi and toffs are added to the track number as one 16 bit value
toffshi             rmb       1               ; high byte of the track offset and always zero
toffs               rmb       1               ; track offset from PD.SToff
soffs               rmb       1               ; sector offset from PD.SToff
trk0mfm             rmb       1               ; non zero if track 0 is double density
cocofmt             rmb       1               ; non zero for the CoCo disk format
dolog               rmb       1               ; non zero for a logical format only

* the device name with its slash, then the entire device character and
* a space
* the device name with its slash, then the entire device character and
* a space
prmbuf              rmb       32              ; the device name

* the disk name, which ends at the character with its high bit set,
* then the interleave table with room for 40 sectors
dskname             rmb       32              ; the disk name given in double quotes
ilvtable            rmb       40              ; sector numbers in interleaved order

* options for Dragon disks and the 20 sector layout
IsDragon            rmb       1               ; holds DragonFlag for a Dragon disk
IsSpec20            rmb       1               ; non zero for the enhanced 20 sector layout
SaveRootLSN         rmb       3               ; saved copy of DD.DIR
AddedSysSecs        rmb       2               ; extra system sectors for the Dragon boot area

* the large buffers. The track image is built from LSN0 up to trackend
* and so runs over optbuf, numbuf and the file descriptor buffers.
* Between tracks the same space serves as separate sector buffers
LSN0                rmb       256             ; sector buffer and start of the track image
optbuf              rmb       256             ; device options and later the bitmap sector
numbuf              rmb       32              ; text of a number being printed
fdtbuf1             rmb       3               ; root file descriptor up to its date
fdtbuf2             rmb       9924            ; rest of the descriptor and of the track image
trackend            rmb       451             ; end of the track image and the stack
size                equ       .               ; size of the data area

name                fcs       /Format/        ; the module name
                    fcb       edition         ; the edition number

* the track layout tables are lists of byte pairs, a count and the
* value to repeat, ended by a zero pair. A floppy layout has a list
* for the start of the track, then a list used once for each sector,
* then the byte that fills the rest of the track, then two words: the
* offset of the first ID field from the start of the track, and the
* distance from one ID field to the next. The WD1773 turns $F5 to $F7
* into sync bytes and checksums, and $FC, $FE and $FB are the index,
* ID and data marks. The four ID bytes are zero here and are filled in
* for each sector. This first table is the hard disk sector data, 256
* bytes of $E5
hdsdat              fdb       $80E5,$80E5,$0000 ; 256 bytes of $E5 then the end

* single density floppy, start of the track
sgtdat              fdb       $0100,$28FF,$0600,$01FC,$0CFF,$0000 ; one $00 then 40 $FF then six $00 then index mark then 12 $FF

* single density floppy, one sector of 296 bytes. The first ID field
* is 67 bytes into the track
sgsdat              fdb       $0600,$01FE,$0400,$01F7,$0AFF,$0600 ; six $00 then ID mark and bytes then checksum then 10 $FF then six $00
                    fdb       $01FB,$80E5,$80E5,$01F7,$0AFF,$0000 ; data mark then 256 $E5 then checksum then 10 $FF
                    fcb       $FF             ; fill the rest of the track with $FF
sgfidp              fdb       $0043           ; offset of the first ID field
sgsize              fdb       $0128           ; bytes from one sector to the next

* double density floppy, start of the track
dbtdat              fdb       $504E,$0C00,$03F6,$01FC,$204E,$0000 ; 80 $4E then 12 $00 then three $F6 then index mark then 32 $4E

* double density floppy, one sector of 338 bytes. The first ID field
* is 144 bytes into the track
dbsdat              fdb       $0C00,$03F5,$01FE,$0400,$01F7,$164E ; 12 $00 then three $F5 then ID mark and bytes then checksum then 22 $4E
                    fdb       $0C00,$03F5,$01FB,$80E5,$80E5,$01F7 ; 12 $00 then three $F5 then data mark then 256 $E5 then checksum
                    fdb       $164E,$0000     ; 22 $4E to end the sector
                    fcb       $4E             ; fill the rest of the track with $4E
dbfidp              fdb       $0090           ; offset of the first ID field
dbsize              fdb       $0152           ; bytes from one sector to the next

* double density CoCo floppy, start of the track and one sector of 340
* bytes. The first ID field is 48 bytes into the track
dctdat              fdb       $204E,$0000,$0C00,$03F5,$01FE,$0400 ; 32 $4E and the end then 12 $00 then three $F5 then ID mark and bytes
                    fdb       $01F7,$164E,$0C00,$03F5,$01FB,$80E5 ; checksum then 22 $4E then 12 $00 then three $F5 then data mark then 128 $E5
                    fdb       $80E5,$01F7,$184E,$0000 ; 128 more $E5 then checksum then 24 $4E
                    fcb       $4E             ; fill the rest of the track with $4E
dcfidp              fdb       $0030           ; offset of the first ID field
dcsize              fdb       $0154           ; bytes from one sector to the next

* double density CoCo floppy with the enhanced layout, whose smaller
* gaps make room for 20 sectors per track. One sector takes 307 bytes
* and the first ID field is 20 bytes into the track
ectdat              fdb       $084E,$0000,$0800,$03F5,$01FE,$0400 ; eight $4E and the end then eight $00 then three $F5 then ID mark and bytes
                    fdb       $01F7,$0100,$1B00,$03F5,$01FB,$80E5 ; checksum then 28 $00 then three $F5 then data mark then 128 $E5
                    fdb       $80E5,$01F7,$0100,$0000 ; 128 more $E5 then checksum then one $00
                    fcb       $4E             ; fill the rest of the track with $4E
ecfidp              fdb       $0014           ; offset of the first ID field
ecsize              fdb       $0133           ; bytes from one sector to the next

* Dragon disks hold sector 0, one bitmap sector, a 16 sector boot area
* and then the root directory at sector 18. With only one bitmap
* sector, a disk of more than 2048 sectors needs a cluster size of 2
DragonFlag          equ       'd              ; value of IsDragon for a Dragon disk
DragonRootSec       equ       $12             ; the Dragon root directory is always at sector 18
DragonBootSize      equ       $10             ; sectors in the Dragon boot area

* program entry. X points at the parameters, a device name and then
* the options. Each step exits by itself on an error
start               stu       <savedu         ; keep the data area pointer
                    bsr       ClrWork         ; clear the work area
                    bsr       OpenDev         ; get the device name and open it
                    lbsr      Default         ; read the geometry and the options
                    lbsr      GetDTyp         ; choose the track layout and work out the size
                    lbsr      Proceed         ; show the summary and ask whether to go on
                    lbsr      Format          ; physically format the disk
                    lbsr      InitLSN0        ; build and write sector 0
                    lbsr      ReadLSN0        ; read sector 0 back as a check
                    lbsr      MkBMap          ; verify the disk and write the bitmap
                    lbsr      MkRootFD        ; write the root directory
                    ldu       <dtentry        ; get the device table entry
                    os9       I$Detach        ; release the device
                    clrb                      ; no error
Exit                os9       F$Exit          ; leave with the status in B

* clear the work area from diskpath up to LSN0. U points at the
* data area. Changes Y
ClrWork             leay      diskpath,u      ; point at the start of the area to clear
                    pshs      y               ; keep it as the limit
                    leay      >LSN0,u         ; start just past the end of the area
ClrOne              clr       ,-y             ; clear one byte going backwards
                    cmpy      ,s              ; back at the start yet
                    bhi       ClrOne          ; loop if not
                    clr       IsDragon,u      ; assume it is not a Dragon disk
                    clr       IsSpec20,u      ; assume the normal sector layout
                    clr       AddedSysSecs,u  ; no additional system sectors
                    clr       AddedSysSecs+1,u ; in the low byte either
                    puls      pc,y            ; drop the limit and return

* get the device name at X, attach the device and open the whole disk
* for writing. Leaves the path in diskpath, the device table entry in
* dtentry and the address of the options in optptr. The name must be a
* device name alone
OpenDev             lda       ,x+             ; get the first character of the device name
                    cmpa      #PDELIM         ; does it start a path name
                    beq       PrsPrm          ; branch if so
BadPath             ldb       #E$BPNam        ; otherwise it is a bad path name
                    lbra      PrtError        ; report it and exit

PrsPrm              os9       F$PrsNam        ; find the end of the device name
                    lbcs      PrtError        ; report the error if it is not legal
                    lda       #PDELIM         ; the path name separator
                    cmpa      ,y              ; does another name follow
                    beq       BadPath         ; it must be a device name alone
                    sty       <optptr         ; the options start after the name
                    leay      <prmbuf,u       ; point at the device name buffer
MovNam              sta       ,y+             ; save the separator or a name character
                    lda       ,x+             ; get the next name character
                    decb                      ; count it
                    bpl       MovNam          ; loop until the whole name is copied
                    leax      <prmbuf+1,u     ; I$Attach wants the name without the separator
                    lda       #C$SPAC         ; a space ends the name
                    sta       ,y              ; put it after the last character
                    clra                      ; use the access mode of the device
                    os9       I$Attach        ; attach the disk device
                    lbcs      PrtError        ; report the error if that failed
                    stu       <dtentry        ; save the device table entry
                    ldu       <savedu         ; restore the data area pointer
                    lda       #PENTIR         ; the mark that opens the entire device
                    ldb       #C$SPAC         ; a space to end the name
                    std       ,y              ; add both to the name for I$Open
                    lda       #WRITE.         ; open for writing
                    leax      <prmbuf,u       ; point at the device name
                    os9       I$Open          ; open the whole disk as one file
                    bcs       Exit            ; exit with the error if that failed
                    sta       <diskpath       ; save the path number
                    rts                       ; return to the main line

* get the geometry from the device descriptor, then apply the options
* from the command line
Default             bsr       Geometry        ; get the geometry from the descriptor
                    lbsr      DoOpts          ; then let the options change it
                    rts                       ; return to the main line

* sector size for each value of the TYPH.SSM bits, in units of 256
* bytes
ssztbl              fcb       $1,$2,$4,$8     ; units of 256 bytes for each sector size code

* read the device options and copy the geometry into the work area. If
* the type byte has TYPH.DSQ set the drive is also asked for its size
* with SS.DSize. A comes back as the sector size in units of 256
* bytes. If B is zero then X and Y hold the total number of sectors,
* otherwise X is the cylinders, B the sides and Y the sectors per
* track
Geometry            leax      >optbuf,u       ; point at the option buffer
                    clrb                      ; function code SS.Opt
                    os9       I$GetStt        ; read the device options
                    lbcs      Exit            ; exit if that failed
                    ldb       PD.SID-PD.OPT,x ; get the number of sides
                    stb       <numsides       ; save it
                    ldb       PD.SToff-PD.OPT,x ; get the packed track and sector offsets
                    beq       GetDensity      ; branch if both are zero
                    tfr       b,a             ; copy it to split the two halves
                    anda      #$0F            ; the track offset is the low four bits
                    sta       <toffs          ; save it
                    lsrb                      ; shift the sector offset down
                    lsrb                      ; from the high four bits
                    lsrb                      ; one more bit
                    lsrb                      ; now it is in the low four bits
                    stb       <soffs          ; save the sector offset
GetDensity          ldb       PD.DNS-PD.OPT,x ; get the density capability
                    stb       <dns            ; save it for the summary
                    andb      #DNS.MFM        ; can the drive do double density
                    stb       <mfm            ; use it as the density
                    stb       <maxmfm         ; and as the highest density allowed
                    ldb       <dns            ; get the density capability again
                    lsrb                      ; move the track density bit to bit 0
                    pshs      b               ; keep the shifted byte
                    andb      #$01            ; keep only the track density
                    stb       <tpi            ; zero is 48 or 135 and one is 96 tracks per inch
                    puls      b               ; get the shifted byte back
                    lsrb                      ; move the track 0 density bit to bit 0
                    andb      <maxmfm         ; only if the drive can do double density
                    stb       <trk0mfm        ; save the density of track 0
                    ldb       PD.TYP-PD.OPT,x ; get the device type
                    stb       <dtype          ; save it
                    andb      #TYP.CCF        ; is it the CoCo format
                    stb       <cocofmt        ; save the answer
                    beq       GetCylinders    ; branch if not
                    ldb       #$01            ; CoCo sectors are numbered from 1
                    stb       <soffs          ; so the sector offset is 1
                    clr       <toffs          ; and there is no track offset
GetCylinders        ldd       PD.CYL-PD.OPT,x ; get the number of cylinders
                    std       <ncyls          ; save it
                    ldb       <dtype          ; get the device type
                    andb      #TYPH.SSM       ; keep only the sector size code
                    leay      ssztbl,pcr      ; point at the sector size table
                    ldb       b,y             ; look the size up
                    stb       <bps            ; save it in units of 256 bytes
                    ldd       PD.SCT-PD.OPT,x ; get the sectors per track
                    std       <sectors        ; save it
                    ldd       PD.T0S-PD.OPT,x ; get the sectors per track for track 0
                    std       <sectors0       ; save it
                    ldb       PD.ILV-PD.OPT,x ; get the sector interleave
                    stb       <interlv        ; save it
                    ldb       PD.SAS-PD.OPT,x ; get the minimum segment allocation
                    stb       <sas            ; save it
                    ldb       #$01            ; one sector per cluster by default
                    stb       <clustsiz       ; save it
                    stb       <sectmode       ; and assume the size comes from the geometry
                    lda       <dtype          ; get the device type
                    bita      #TYPH.DSQ       ; can the drive report its own size
                    beq       nogo@           ; branch if not
                    lda       <diskpath       ; get the disk path
                    ldb       #SS.DSize       ; function code for the disk size
                    os9       I$GetStt        ; ask the drive for its size
                    bcs       err@            ; branch if that failed
                    sta       <bps            ; save the sector size in units of 256 bytes
                    stb       <sectmode       ; save which form the size came in
                    tstb                      ; is it a plain sector count
                    bne       chs@            ; branch if it is cylinders and sides and sectors
                    tfr       x,d             ; get the high word of the sector count
                    stb       <totsects       ; save its low byte as the high byte of 24 bits
                    sty       <totsects+1     ; save the low word
                    bra       nogo@           ; the size is complete
chs@                stx       <ncyls          ; save the number of cylinders
                    stb       <numsides       ; save the number of sides
                    sty       <sectors        ; save the sectors per track
                    sty       <sectors0       ; track 0 has the same number
nogo@               clrb                      ; no error
                    rts                       ; return to the caller
* the drive did not give its size. Print a message, then report the
* error in B and exit
err@                pshs      b               ; keep the error code
                    leax      CapErr,pcr      ; point at the message about the drive size
                    lda       #$02            ; standard error
                    ldy       #100            ; the most to write
                    os9       I$WritLn        ; print up to the carriage return
                    puls      b               ; get the error code back
                    lbra      PrtError        ; report it and exit

* process the options one after another until a character is not in
* the table. Each routine gets the table value in B and X just past
* the option character, moves X past what it uses and returns with the
* carry clear if all is well
DoOpts              ldx       <optptr         ; point at the options
NextOptionLoop      leay      >OptTbl,pcr     ; point at the option table
                    bsr       MatchOption     ; look the next character up
                    bcs       MatchOptDone    ; return if it is not an option
                    pshs      b,a             ; keep the option value
                    ldd       $02,y           ; get the offset of the routine from its entry
                    leay      d,y             ; make it an address
                    puls      b,a             ; get the option value back
                    jsr       ,y              ; process the option
                    bcc       NextOptionLoop  ; go on to the next option if there was no error
                    lbra      Exit            ; otherwise exit

* look up the option character at X. Returns with the carry clear, the
* entry in Y and its value in B, or with the carry set if there is no
* such option. X moves past the character
MatchOption         lda       ,x+             ; get the option character
MatchOptLoop        cmpa      ,y              ; is it this entry
                    bne       TryNextOpt      ; branch if not
                    ldb       $01,y           ; get the value that goes with it
                    clra                      ; clear the carry to say found
MatchOptDone        rts                       ; return with the answer in the carry

TryNextOpt          leay      $04,y           ; step to the next entry
                    tst       ,y              ; is it the end of the table
                    bne       MatchOptLoop    ; loop if not
                    coma                      ; set the carry to say not found
                    rts                       ; return to the option loop

* option table. Each entry is the option character, a value handed to
* its routine in B, and the offset of the routine from the entry. A
* zero byte ends the table
OptTbl
opt.1               fcc       /R/             ; R for ready
                    fcc       /Y/             ; any value that is not zero
                    fdb       DoReady-opt.1   ; offset of its routine
opt.2               fcc       /r/             ; the same in lowercase
                    fcc       /Y/             ; any value that is not zero
                    fdb       DoReady-opt.2   ; offset of its routine
opt.3               fcc       /S/             ; S for single density
                    fcc       / /             ; a space is stored as the density
                    fdb       DoDsity-opt.3   ; offset of its routine
opt.4               fcc       /s/             ; the same in lowercase
                    fcc       / /             ; a space is stored as the density
                    fdb       DoDsity-opt.4   ; offset of its routine
opt.5               fcc       /D/             ; D for double density
                    fcc       /M/             ; the letter M is stored as the density
                    fdb       DoDsity-opt.5   ; offset of its routine
opt.6               fcc       /d/             ; the same in lowercase
                    fcc       /M/             ; the letter M is stored as the density
                    fdb       DoDsity-opt.6   ; offset of its routine
opt.7               fcc       /"/             ; a double quote starts the disk name
                    fcb       $00             ; value not used
                    fdb       DoQuote-opt.7   ; offset of its routine
opt.8               fcc       /:/             ; a colon starts the interleave value
                    fcb       $00             ; value not used
                    fdb       DoColon-opt.8   ; offset of its routine
opt.9               fcc       "/"             ; a slash starts the cluster size
                    fcb       $00             ; value not used
                    fdb       DoClust-opt.9   ; offset of its routine
opt.10              fcc       /1/             ; 1 for single sided
                    fcb       $01             ; one side
                    fdb       Do1-opt.10      ; offset of its routine
opt.11              fcc       /2/             ; 2 for double sided
                    fcb       $02             ; two sides
                    fdb       Do2-opt.11      ; offset of its routine
opt.12              fcc       /'/             ; a single quote starts the number of cylinders
                    fcb       0               ; value not used
                    fdb       DoSQuote-opt.12 ; offset of its routine
opt.13              fcc       /L/             ; L for a logical format only
                    fcb       $01             ; value for the flag
                    fdb       DoL-opt.13      ; offset of its routine
opt.14              fcc       /l/             ; the same in lowercase
                    fcb       01              ; value for the flag
                    fdb       DoL-opt.14      ; offset of its routine
opt.15              fcc       /(/             ; an opening parenthesis is skipped
                    fcb       $00             ; value not used
                    fdb       DoLParen-opt.15 ; offset of its routine
opt.16              fcc       /)/             ; a closing parenthesis is skipped
                    fcb       $00             ; value not used
                    fdb       DoRParen-opt.16 ; offset of its routine
opt.17              fcc       /,/             ; a comma is skipped
                    fcb       $00             ; value not used
                    fdb       DoComa-opt.17   ; offset of its routine
opt.18              fcb       C$SPAC          ; a space is skipped
                    fcb       00              ; value not used
                    fdb       DoSpace-opt.18  ; offset of its routine

opt.19              fcb       'F              ; F starts the FD option for a Dragon disk
                    fcb       '               ; one space as a value that is not used
                    fdb       DoFormat-opt.19 ; offset of its routine
opt.20              fcb       'f              ; the same in lowercase
                    fcb       '               ; one space as a value that is not used
                    fdb       DoFormat-opt.20 ; offset of its routine
opt.21              fcc       /E/             ; E for the enhanced 20 sector layout
                    fcb       $01             ; value for the flag
                    fdb       DoEnhanced-opt.21 ; offset of its routine
opt.22              fcc       /e/             ; the same in lowercase
                    fcb       $01             ; value for the flag
                    fdb       DoEnhanced-opt.22 ; offset of its routine

                    fcb       $00             ; end of the table

* S and D options, for single and double density. B is the density,
* which must lie between the density of track 0 and the highest the
* drive can do
DoDsity             cmpb      <maxmfm         ; can the drive do this density
                    bgt       OptAbort        ; refuse the option if not
                    cmpb      <trk0mfm        ; is it lower than the density of track 0
                    blt       OptAbort        ; refuse the option if so
                    stb       <mfm            ; save the density
                    clrb                      ; no error

* separators between options. Nothing to do, and the carry is still
* clear from the table search
DoComa
DoRParen
DoLParen
DoSpace             rts                       ; nothing to do for a separator

* R option. Go ahead without asking the ready question
DoReady             stb       <ready          ; remember to skip the ready question
                    rts                       ; return to the option loop

* 1 and 2 options, for the number of sides in B. It cannot be more
* than the drive has
Do2
Do1                 cmpb      <numsides       ; does the drive have this many sides
                    bgt       OptAbort        ; refuse the option if not
                    stb       <numsides       ; save the number of sides
                    clrb                      ; no error
                    rts                       ; return to the option loop

* L option. Do a logical format only, without formatting the tracks
DoL                 stb       <dolog          ; remember to do a logical format only
                    clrb                      ; no error
                    rts                       ; return to the option loop

* an option that this drive cannot do. Print the abort message and
* exit
OptAbort            leax      >AbortOp,pcr    ; point at the option not allowed message
                    lbra      PExit           ; print it and exit

* double quote option, the disk name up to the closing quote. Keeps
* the first 32 characters in dskname with the high bit set on the last
* one, and skips the rest. An empty name becomes a single space
DoQuote             leay      <dskname,u      ; point at the disk name buffer
                    ldb       #C$SPAC         ; room for 32 characters
koQuote             lda       ,x+             ; get a character of the name
                    cmpa      #'"             ; is it the closing quote
                    beq       GotEndQuote     ; branch if so
                    sta       ,y+             ; save the character
                    decb                      ; count it
                    bne       KoQuote         ; loop until the buffer is full
SkipLongName        ldb       ,x+             ; the name is too long so skip the rest
                    cmpb      #'"             ; is it the closing quote
                    beq       BackToLastChar  ; branch if so
                    cmpb      #C$SPAC         ; is it a control character such as a carriage return
                    bcc       SkipLongName    ; loop if not
                    bra       BackToLastChar  ; treat it as the end of the name

GotEndQuote         lda       #C$SPAC         ; use a space if the name is empty
                    cmpb      #C$SPAC         ; is the count still untouched
                    beq       MarkNameEnd     ; branch if so as the name is empty
BackToLastChar      leay      -$01,y          ; step back to the last character saved
                    lda       ,y              ; get that character
MarkNameEnd         adda      #$80            ; set the high bit to end the name
                    sta       ,y              ; put it back
                    clrb                      ; no error
                    rts                       ; return to the option loop

* single quote option, the number of cylinders in decimal. The
* conversion also takes the closing quote
DoSQuote            lbsr      Decimal         ; read the number of cylinders
                    ldd       <dresult        ; get the number
                    std       <ncyls          ; use it in place of the descriptor value
                    rts                       ; return to the option loop

* colon option, the interleave value in decimal between colons. A
* value over 255 becomes 1
DoColon             lbsr      Decimal         ; read the interleave value
                    ldd       <dresult        ; get the number
                    tsta                      ; does it fit in one byte
                    beq       SetInterleave   ; branch if so
                    ldb       #$01            ; otherwise use an interleave of 1
SetInterleave       stb       <interlv        ; save it
                    rts                       ; return to the option loop

* FD option, a Dragon format disk. An F followed by any other
* character selects the ordinary format
DoFormat            lda       ,x+             ; get the letter after the F
                    cmpa      #'D             ; is it D for Dragon
                    beq       DoFmtDragon     ; branch if so
                    cmpa      #'d             ; is it a lowercase one
                    beq       DoFmtDragon     ; branch if so
                    clr       IsDragon,u      ; make it a CoCo or other ordinary disk
                    clrb                      ; no error
                    rts                       ; return to the option loop

* mark the disk as Dragon format and reserve its boot area of 16
* sectors
DoFmtDragon         lda       #DragonFlag     ; the mark for a Dragon disk
                    sta       IsDragon,u      ; save it

                    ldd       #DragonBootSize ; the Dragon boot area follows the bitmap
                    std       AddedSysSecs,u  ; reserve its sectors for the system

                    clrb                      ; no error
                    rts                       ; return to the option loop

* slash option, the cluster size in decimal between slashes. It is the
* number of sectors in a cluster, should be a power of 2, and should
* be at most 32 for CoCo OS-9. A value over 255 becomes 1
DoClust             lbsr      Decimal         ; read the cluster size
                    ldd       <dresult        ; get the number
                    tsta                      ; does it fit in one byte
                    beq       SetClustSize    ; branch if so
                    ldb       #$01            ; otherwise use one sector per cluster
SetClustSize        stb       <clustsiz       ; save it
                    stb       <clustspecified ; remember that the size was given
                    negb                      ; negate the size
                    decb                      ; less one gives its complement
                    andb      <clustsiz       ; meant to test for a power of 2 but always zero
                    beq       ClustSizeDone   ; so this branch is always taken
                    ldb       #$01            ; one sector per cluster if it were not
                    stb       <clustsiz       ; save it
ClustSizeDone       clrb                      ; no error
OptionReturn        rts                       ; return to the caller

* E option. Use the enhanced sector layout for 20 sectors per track,
* which GetDTyp applies only to CoCo format disks
DoEnhanced          stb       <IsSpec20       ; remember to use the enhanced layout
                    rts                       ; return to the option loop

* describe the device, then ask whether to go ahead. Returns if the
* user agrees, otherwise the program ends with no error. The ready
* option skips the first question, but a hard disk always gets its own
* warning. This also settles the sectors per track: the track 0 figure
* is used for all tracks in single density
Proceed                                       ; confirm the format with the user
                    tst       <dtype          ; is it a hard disk
                    bmi       h@              ; branch if so
                    lbsr      FloppySummary   ; describe the floppy and its layout
                    bra       n@              ; go and print the prompt
h@                  lbsr      HDSummary       ; describe the hard disk
n@                  leay      >optbuf,u       ; point at the device options
                    ldx       PD.T0S-PD.OPT,y ; assume the sectors per track of track 0
                    tst       <mfm            ; formatting in double density
                    beq       SetTrackSects   ; branch if not
                    ldx       PD.SCT-PD.OPT,y ; use the normal sectors per track instead
SetTrackSects       stx       <sectors        ; save the sectors per track
                    lbsr      LineFD          ; leave a blank line

* print the device name. It is held with the entire device mark after
* it, so the mark is replaced by a carriage return for the printing
* and then put back
                    leax      >FmtMsg,pcr     ; point at the formatting device message
                    ldy       #FmtMLen        ; length of the message
                    lbsr      Print           ; print it without a carriage return
                    leax      <prmbuf,u       ; point at the device name
                    tfr       x,y             ; scan it with Y
FindNameEndLoop     lda       ,y+             ; get the next character of the name
                    cmpa      #PENTIR         ; is it the entire device mark
                    bne       FindNameEndLoop ; keep looking if not
                    pshs      y               ; save the position after the mark
                    lda       #C$CR           ; end the name there for printing
                    sta       -$01,y          ; store it over the mark
                    lbsr      PrintLn         ; print the device name
                    puls      y               ; get the position back
                    lda       #PENTIR         ; the entire device mark again
                    sta       -$01,y          ; put it back for the later opens
                    lda       <ready          ; did the user give the ready option
                    bne       CheckHardDisk   ; skip the question if so
AskReady            leax      >Query,pcr      ; point at the ready question
                    ldy       #QueryLen       ; length of the question
                    lbsr      Input           ; ask it and get the answer
                    anda      #$DF            ; make it upper case
                    cmpa      #'Y             ; did the user say yes
                    bne       CheckForNo      ; branch if not
CheckHardDisk       tst       <dtype          ; is it a hard disk
                    bpl       OptionReturn    ; return if not
                    leax      >HDFmt,pcr      ; point at the hard disk warning
                    ldy       #HDFmtLen       ; length of the warning
                    lbsr      Input           ; show it and get the answer
                    anda      #$DF            ; make it upper case
                    cmpa      #'Y             ; did the user say yes
                    beq       OptionReturn    ; return if so
                    clrb                      ; no error to report
                    lbra      Exit            ; give up on any other answer

CheckForNo          clrb                      ; no error to report
                    cmpa      #'N             ; did the user say no
                    lbeq      Exit            ; leave if so
                    bra       AskReady        ; ask again after any other answer

* print text on standard output. LineFD prints an empty line, PrintLn
* prints the line at X up to its carriage return, and Print prints Y
* bytes at X or up to a carriage return
LineFD              leax      >CrRtn,pcr      ; point at a lone carriage return
PrintLn             ldy       #80             ; the most that one line can hold
Print               lda       #$01            ; standard output path
                    os9       I$WritLn        ; print up to the carriage return or the length
                    rts                       ; return with any error in carry

* print a question and read a one character answer. X is the text and
* Y its length. Returns the character in A with the other registers
* unchanged. A read error ends the program
Input               pshs      u,y,x,b,a       ; save the registers and make room for the answer
                    bsr       Print           ; print the question
                    leax      ,s              ; the answer goes over the saved A
                    ldy       #$0001          ; read a single character
                    clra                      ; from standard input
                    os9       I$Read          ; wait for the answer
                    lbcs      Exit            ; leave with the error if that failed
                    bsr       LineFD          ; move to the next line
                    puls      u,y,x,b,a       ; restore the registers with the answer in A
                    anda      #$7F            ; drop the parity bit
                    rts                       ; return the answer

* choose the track layouts, then work out the total number of sectors,
* the cluster size and the size of the bitmap. The layout of track 0
* can differ from the others, as it may be single density on a double
* density disk
GetDTyp             leax      >hdsdat,pcr     ; assume the hard disk sector data
                    stx       <trk0data       ; use it for track 0
                    ldb       <dtype          ; get the device type
                    bitb      #TYP.HARD+TYP.NSF ; is it a hard disk or a non standard format
                    bne       UseDoubleData   ; branch if so
                    tst       <cocofmt        ; is it a CoCo format disk
                    beq       NotCoCoDisk     ; branch if not
                    tst       <IsSpec20       ; did the user ask for the 20 sector layout
                    beq       cocodct         ; branch if not
                    leax      >ectdat,pcr     ; point at the enhanced CoCo track layout
                    bra       SaveTrack0Data  ; use it for every track

cocodct             leax      >dctdat,pcr     ; point at the CoCo track layout
                    bra       SaveTrack0Data  ; use it for every track

NotCoCoDisk         leax      >sgtdat,pcr     ; point at the single density track layout
                    tst       <mfm            ; formatting in double density
                    beq       SaveTrack0Data  ; use single density on every track if not
UseDoubleData       stx       <trk0data       ; keep the layout so far for track 0
                    leax      >dbtdat,pcr     ; point at the double density track layout
                    tst       <trk0mfm        ; is track 0 double density as well
                    beq       SaveTrackData   ; branch if not
SaveTrack0Data      stx       <trk0data       ; set the layout of track 0
SaveTrackData       stx       <trkdata        ; set the layout of the other tracks
                    tst       <sectmode       ; did the drive report its total size itself
                    beq       ack@            ; branch if so as the total is already set
* work out the total sectors from the geometry: sides times cylinders,
* less one track, times the sectors per track, plus the sectors of
* track 0. Skipped if the drive gave its total size
                    clra                      ; clear the high byte
                    ldb       <numsides       ; get the number of sides
                    tfr       d,y             ; make it the multiplier
                    clrb                      ; clear the top byte of the 24 bit number
                    ldx       <ncyls          ; get the number of cylinders
                    bsr       Mulbxty         ; work out the number of tracks
                    exg       d,x             ; bring the low word into D
                    subd      #$0001          ; leave out track 0 which is added below
                    bcc       NoCylBorrow     ; branch if there was no borrow
                    leax      -$01,x          ; take the borrow from the top byte
NoCylBorrow         exg       d,x             ; put the 24 bit number back in B and X
                    ldy       <sectors        ; get the sectors per track
                    bsr       Mulbxty         ; work out the sectors on those tracks
                    exg       d,x             ; bring the low word into D
                    addd      <sectors0       ; add the sectors of track 0
                    std       <totsects+1     ; save the low word of the total
                    exg       d,x             ; bring the top byte back into B
                    adcb      #$00            ; add the carry from the low word
                    stb       <totsects       ; save the top byte of the total
ack@                                          ; the total is known in device sectors

* a drive that reports its own size counts in its own sectors, so
* convert the total to 256 byte sectors. The sector size is held as 1,
* 2, 4 or 8 times 256 bytes
                    lda       <dtype          ; get the device type
                    bita      #TYPH.DSQ       ; does the drive report its own size
                    beq       mlex            ; branch if not as the sectors are already 256 bytes
                    dec       <bps            ; make the sector size a mask of the doublings needed
                    beq       mlex            ; branch if the sectors are 256 bytes
ml@                 lsl       <totsects+2     ; double the total sectors
                    rol       <totsects+1     ; carry into the middle byte
                    rol       <totsects       ; carry into the top byte
                    lsr       <bps            ; drop one bit of the mask
                    tst       <bps            ; any more doublings to do
                    bne       ml@             ; loop if so

* work out the size of the bitmap in bytes, one bit for each cluster.
* If it does not fit in 16 bits, double the cluster size and try
* again, unless the user chose the cluster size
mlex                lda       #$08            ; eight clusters for each bitmap byte
                    pshs      a               ; pass it as the divisor
                    ldx       <totsects+1     ; get the low word of the total sectors
                    ldb       <totsects       ; get the top byte of the total sectors
                    bsr       Div24by8        ; divide the total by eight
                    lda       <clustsiz       ; get the cluster size to try
                    pshs      a               ; pass it as the next divisor
                    bsr       Div24by8        ; get the bytes the bitmap needs
                    tstb                      ; does the size fit in 16 bits
                    beq       ClusterSizeOK   ; branch if so

                    tst       <clustspecified ; did the user choose the cluster size
                    bne       u@              ; branch if so as it cannot be changed
                    lsl       <clustsiz       ; try clusters twice as big
                    bcs       u@              ; give up if the size no longer fits a byte
                    leas      2,s             ; drop both used divisors
                    bra       mlex            ; work out the bitmap again
u@                  leax      >ClustMsg,pcr   ; point at the cluster size mismatch message
                    lbsr      PrintLn         ; print it
                    lbra      FormatAborted   ; say that the format is aborted and leave

ClusterSizeOK       leas      $02,s           ; drop both used divisors
                    stx       <NumBitmapBytes ; save the size of the bitmap in bytes
                    rts                       ; return with the total and cluster size settled

* multiply the 24 bit number in B and X by Y. Returns the low 24 bits
* of the result in B and X. The stack work area holds the multiplier
* at 0, the multiplicand at 2 and the result at 5
Mulbxty             lda       #$08            ; the work area is eight bytes
MulClr              clr       ,-s             ; clear one more byte of it
                    deca                      ; count it
                    bne       MulClr          ; loop until the area is clear
                    sty       ,s              ; save the multiplier
                    stb       $02,s           ; save the top byte of the multiplicand
                    stx       $03,s           ; save the low word of the multiplicand
MulLoop             ldd       ,s              ; get what is left of the multiplier
                    beq       MulZer          ; branch if every bit is done
                    lsra                      ; shift out its lowest bit
                    rorb                      ; through both bytes
                    std       ,s              ; save the rest of the multiplier
                    bcc       MulNoC          ; skip the addition if the bit was clear
                    ldd       $03,s           ; get the low word of the multiplicand
                    addd      $06,s           ; add it to the result
                    std       $06,s           ; save the low word of the result
                    lda       $02,s           ; get the top byte of the multiplicand
                    adca      $05,s           ; add it to the result with the carry
                    sta       $05,s           ; save the top byte of the result
MulNoC              ldd       $03,s           ; get the low word of the multiplicand
                    lslb                      ; double it
                    rola                      ; through both bytes
                    std       $03,s           ; save the low word
                    lda       $02,s           ; get the top byte
                    rola                      ; double it with the carry
                    sta       $02,s           ; save the top byte
                    bra       MulLoop         ; go and do the next bit

MulZer              leas      $05,s           ; drop everything but the result
                    puls      pc,x,b          ; return the result in B and X

* divide the 24 bit number in B and X by a power of two, rounding up.
* Enter at Div24by8 with the divisor as a byte pushed before the call.
* It is used up but stays on the stack for the caller to drop
HalveRoundUpLoop    pshs      x,b             ; put the 24 bit number on the stack
                    lsr       ,s              ; halve the top byte
                    ror       $01,s           ; halve the middle byte
                    ror       $02,s           ; halve the low byte and keep the remainder in carry
                    puls      x,b             ; get the halved number back
                    exg       d,x             ; bring the low word into D
                    adcb      #$00            ; round up if there was a remainder
                    adca      #$00            ; carry into the middle byte
                    exg       d,x             ; put the number back in B and X
                    adcb      #$00            ; carry into the top byte
Div24by8            lsr       $02,s           ; halve the divisor
                    bne       HalveRoundUpLoop ; halve the number until the divisor is used up
                    rts                       ; return the rounded result in B and X

* physically format every track of the device through SS.WTrk. Does
* nothing for a logical format, and asks first on a hard disk. Any
* error ends the program
Format              tst       <dolog          ; is only a logical format wanted
                    bne       FormatDone      ; skip the physical format if so
                    tst       <dtype          ; is it a hard disk
                    bpl       StartPhysFormat ; branch if not
                    leax      >Both,pcr       ; point at the physical and logical question
                    ldy       #BothLen        ; length of the question
                    lbsr      Input           ; ask it and get the answer
                    anda      #$DF            ; make it upper case
                    cmpa      #'Y             ; did the user say yes
                    beq       StartPhysFormat ; go and format the disk if so
                    cmpa      #'N             ; did the user say no
                    bne       Format          ; ask again after any other answer
FormatDone          rts                       ; return without touching the tracks

StartPhysFormat     lda       <diskpath       ; get the device path
                    ldb       #SS.Reset       ; the restore call
                    os9       I$SetStt        ; move the head to track 0
                    lbcs      Exit            ; leave with the error if that failed
                    ldd       #$0000          ; start at cylinder 0
                    std       <currtrak       ; save the current cylinder
                    inca                      ; the size code for 256 byte sectors
                    sta       <idsizecode     ; save it for the sector headers
FormatCylLoop       clr       <currside       ; start at side 0
FormatSideLoop      bsr       BuildTrackImage ; build the image of this track

* write one track. X is the track image, U the track number, and Y
* holds the side in its high byte and flags in its low byte: bit 0 is
* the side, bit 1 double density and bit 2 96 tracks per inch
                    leax      >LSN0,u         ; point at the track image
                    ldd       <currtrak       ; get the current cylinder
                    addd      <toffshi        ; add the track offset of the device
                    tfr       d,u             ; pass the track number in U
                    clrb                      ; start with single density and side 0
                    tst       <cocofmt        ; is it a CoCo format disk
                    bne       SetDoubleDens   ; branch if so as every track is double density
                    tst       <mfm            ; formatting in double density
                    beq       CheckTrackDens  ; branch if not
                    tst       <trk0mfm        ; is track 0 double density as well
                    bne       SetDoubleDens   ; branch if so
                    tst       <currtrak+1     ; is this cylinder 0
                    bne       SetDoubleDens   ; branch if not
                    tst       <currside       ; is this side 0
                    beq       CheckTrackDens  ; leave this one track in single density if so
SetDoubleDens       orb       #$02            ; set the double density bit
CheckTrackDens      tst       <tpi            ; is it a 96 track per inch drive
                    beq       AddSideBit      ; branch if not
                    orb       #$04            ; set the 96 track per inch bit
AddSideBit          lda       <currside       ; get the current side
                    beq       WriteTrack      ; branch if it is side 0
                    orb       #$01            ; set the side bit
WriteTrack          tfr       d,y             ; pass the side and the density bits in Y
                    lda       <diskpath       ; get the device path
                    ldb       #SS.WTrk        ; the write track call
                    os9       I$SetStt        ; write the whole track
                    lbcs      Exit            ; leave with the error if that failed
                    ldu       <savedu         ; restore the data pointer
                    ldb       <currside       ; get the current side
                    incb                      ; move to the next side
                    stb       <currside       ; save it
                    cmpb      <numsides       ; any sides left on this cylinder
                    bcs       FormatSideLoop  ; loop if so
                    ldd       <currtrak       ; get the current cylinder
                    addd      #$0001          ; move to the next cylinder
                    std       <currtrak       ; save it
                    cmpd      <ncyls          ; any cylinders left
                    bcs       FormatCylLoop   ; loop if so
                    rts                       ; return with every track written

* expand pairs of a count and a byte into the track image at X, until
* a zero pair. ExpandSector takes the pairs from the saved sector
* layout, ExpandPairs takes them from Y. Returns X past the last byte
* stored and Y past the zero pair
ExpandSector        ldy       <layoutptr      ; point at the byte pairs for one sector
ExpandPairs         ldd       ,y++            ; get the next count and byte
                    beq       ExpandDone      ; branch if this is the end marker
RepeatByteLoop      stb       ,x+             ; store the byte in the track image
                    deca                      ; count it
                    bne       RepeatByteLoop  ; loop until the run is complete
                    bra       ExpandPairs     ; go and get the next pair

* build the image of the current track in the buffer that later holds
* LSN0. A hard disk or a non standard format gets only the first list
* of its layout
BuildTrackImage     lda       <dtype          ; get the device type
                    bita      #TYP.HARD+TYP.NSF ; is it a hard disk or a non standard format
                    beq       BuildFloppyTrack ; branch if not
                    ldy       <trkdata        ; point at the track layout
                    leax      >LSN0,u         ; point at the track image
                    bsr       ExpandPairs     ; expand only the first list of the layout
ExpandDone          rts                       ; return with X and Y past what was used

* build a floppy track. Each layout is a list for the start of the
* track, a list for one sector, a filler byte, the offset of the first
* sector header and the distance between headers. The sectors are all
* built the same, and their headers are filled in afterwards
BuildFloppyTrack    ldy       <trkdata        ; assume the layout of the normal tracks
                    ldb       <sectors+1      ; and their sectors per track
                    tst       <currtrak+1     ; is this cylinder 0
                    bne       HaveTrackLayout ; branch if not
                    tst       <currside       ; is this side 0
                    bne       HaveTrackLayout ; branch if not
                    ldy       <trk0data       ; use the layout of track 0
                    ldb       <sectors0+1     ; and its sectors per track
HaveTrackLayout     sty       <layoutptr      ; save the layout position
                    stb       <sectcount+1    ; count the sectors to build
                    stb       <trksects+1     ; save the sectors on this track
                    bsr       MakeInterleave  ; make the sector order table
                    leax      >LSN0,u         ; point at the track image
                    bsr       ExpandPairs     ; write the gap at the start of the track
                    sty       <layoutptr      ; save the start of the sector layout
AddSectorLoop       bsr       ExpandSector    ; add one sector to the image
                    dec       <sectcount+1    ; count it
                    bne       AddSectorLoop   ; loop until every sector is built
                    lda       ,y+             ; get the filler byte after the sector layout
                    sty       <layoutptr      ; save the position of the header offsets
                    stx       <fillstart      ; save the end of the sectors
                    leay      >trackend,u     ; point past the end of the track image
                    sty       <dresult        ; save it as the limit
                    tfr       a,b             ; fill two bytes at a time
PadTrackLoop        std       ,x++            ; store the filler
                    cmpx      <dresult        ; is the image full
                    bcs       PadTrackLoop    ; loop if not
                    ldy       <layoutptr      ; point at the header offsets
                    ldd       ,y++            ; get the offset of the first sector header
                    std       <idoffset       ; save it
                    ldd       ,y              ; get the distance between sector headers
                    std       <idstride       ; save it

* fill in the sector headers. Each one is the cylinder, side, sector
* number and size code, with the track and sector offsets of the
* device added
                    clr       <sectcount+1    ; start at the first sector of the track
                    leax      >LSN0,u         ; point at the track image
                    ldd       <idoffset       ; get the offset of the first sector header
                    leay      >ilvtable,u     ; point at the sector order table
FillIDLoop          leax      d,x             ; move to the sector header
                    ldd       <currtrak+1     ; get the cylinder and the side
                    adda      <toffs          ; add the track offset
                    std       ,x              ; store them in the header
                    ldb       <sectcount+1    ; get the position on the track
                    lda       b,y             ; get the sector number that belongs there
                    incb                      ; move to the next position
                    stb       <sectcount+1    ; save it
                    ldb       <idsizecode     ; get the sector size code
                    adda      <soffs          ; add the sector offset
                    bcs       SectorRangeErr  ; branch if the sector number is too big
                    std       $02,x           ; store the sector number and size in the header
                    lda       <sectcount+1    ; get the number of headers done
                    cmpa      <trksects+1     ; was that the last one
                    bcc       TrackImageDone  ; return if so
                    ldd       <idstride       ; get the distance to the next header
                    bra       FillIDLoop      ; go and fill it in

TrackImageDone      rts                       ; return with the track image complete

* the sector number with its offset does not fit in a byte
SectorRangeErr      leax      >AbortSct,pcr   ; point at the sector number out of range message
                    lbra      PExit           ; print it and leave

* make the table that gives the sector number for each position on the
* track, spaced by the interleave. B is the number of sectors, and B
* and Y are kept. It is made for cylinders 0 and 1 only, as later
* cylinders use the same table. An interleave of zero or more than the
* number of sectors ends the program
MakeInterleave      pshs      y,b             ; save the registers
                    tfr       b,a             ; copy the sectors on this track
                    ldb       <currtrak+1     ; get the current cylinder
                    cmpb      #$01            ; is it past cylinder 1
                    bhi       InterleaveDone  ; keep the table already made if so
                    leax      >ilvtable,u     ; point at the sector order table
                    leay      a,x             ; point at its end
                    ldb       <interlv        ; get the interleave
                    bne       CheckInterleave ; branch if it is not zero
InterleaveErr       leax      >AbortIlv,pcr   ; point at the interleave out of range message
                    lbra      PExit           ; print it and leave

CheckInterleave     cmpb      <trksects+1     ; is it more than the sectors on this track
                    bhi       InterleaveErr   ; refuse it if so
                    nega                      ; make the step back from the end to the start

* the work area holds the step back to the start of the table at 0,
* the slot where this pass started at 2 and the end of the table at 4
                    pshs      y,x,b,a         ; save the step and the start and end of the table
                    clra                      ; start with sector number 0
PlaceSectorLoop     sta       ,x              ; put the sector number in this slot
                    inca                      ; move to the next sector number
                    cmpa      <trksects+1     ; is every sector placed
                    bne       AdvanceSlot     ; branch if not
                    leas      $06,s           ; drop the work area
InterleaveDone      puls      pc,y,b          ; restore the registers and return

AdvanceSlot         ldb       <interlv        ; get the interleave
                    abx                       ; step that many slots along
                    cmpx      $04,s           ; is it past the end of the table
                    bcs       SlotInTable     ; branch if not
                    ldb       ,s              ; get the step back to the start
                    leax      b,x             ; wrap round to the start of the table
SlotInTable         cmpx      $02,s           ; is it back where this pass started
                    bne       PlaceSectorLoop ; use the slot if not
                    leax      $01,x           ; take the slot after it as it is still free
                    stx       $02,s           ; start a new pass there
                    bra       PlaceSectorLoop ; go and fill it

* build the identification sector LSN0 and write it to the disk. It
* holds the size and format of the disk, the place of the root
* directory, the creation date, the volume name, the disk identity and
* the device options
InitLSN0            lbsr      ClrBuf          ; clear the sector buffer and point X at it
                    ldd       <totsects+1     ; get the low word of the total sectors
                    std       DD.TOT+1,x      ; store it in the identification sector
                    ldb       <totsects       ; get the top byte of the total sectors
                    stb       DD.TOT,x        ; store it as well
                    ldd       <sectors        ; get the sectors per track
                    std       <DD.SPT,x       ; store them as a word
                    stb       DD.TKS,x        ; store them as the track size in sectors
                    lda       <clustsiz       ; get the cluster size
                    sta       DD.BIT+1,x      ; store it as the sectors for each bitmap bit

* the root directory follows LSN0, the bitmap and any additional
* system sectors, which are only used for the boot area of a Dragon
* disk
                    clra                      ; clear the high byte
                    ldb       <NumBitmapBytes ; get the number of full bitmap sectors
                    tst       <NumBitmapBytes+1 ; is there a part sector as well
                    beq       HaveMapSects    ; branch if not
                    addd      #$0001          ; add a sector for the rest of the bitmap
HaveMapSects        addd      #$0001          ; add the identification sector itself
                    addd      AddedSysSecs,u  ; add the Dragon boot area if there is one
                    std       DD.DIR+1,x      ; the root directory comes after them

* build the disk format byte from the density, the sides and the track
* density
                    clra                      ; start with a single sided single density format
                    tst       <mfm            ; formatting in double density
                    beq       SetSideFlag     ; branch if not
                    ora       #FMT.DNS        ; set the double density bit
                    tst       <trk0mfm        ; is track 0 double density as well
                    beq       SetSideFlag     ; branch if not
                    ora       #$08            ; set the double density track 0 bit
SetSideFlag         ldb       <numsides       ; get the number of sides
                    cmpb      #$01            ; is there only one
                    beq       SetTrackDensFlag ; branch if so
                    ora       #FMT.SIDE       ; set the double sided bit
SetTrackDensFlag    tst       <tpi            ; is it a 96 track per inch drive
                    beq       SaveFormatByte  ; branch if not
                    ora       #FMT.TDNS       ; set the 96 track per inch bit
SaveFormatByte      sta       <DD.FMT,x       ; store the disk format byte
                    ldd       <NumBitmapBytes ; get the size of the bitmap in bytes
                    std       DD.MAP,x        ; store it
                    lda       #$FF            ; allow every kind of access
                    sta       DD.ATT,x        ; store the disk attributes
                    leax      >LSN0+DD.DAT,u  ; point at the creation date
                    os9       F$Time          ; store the time with the seconds in the name field
                    leax      >LSN0+DD.NAM,u  ; point at the volume name
                    leay      <dskname,u      ; point at the name from the command line
                    tst       ,y              ; did the user give a name
                    beq       AskDiskName     ; ask for one if not
CopyDiskNameLoop    lda       ,y+             ; get the next character of the name
                    sta       ,x+             ; store it in the volume name
                    bpl       CopyDiskNameLoop ; loop until the character with the top bit set
                    bra       MakeDiskID      ; go and make the disk identity

* ask for the volume name until one is given. The last character is
* marked by its top bit
AskDiskName         leax      >DName,pcr      ; point at the disk name question
                    ldy       #DNameLen       ; length of the question
                    lbsr      Print           ; print it
                    leax      >LSN0+DD.NAM,u  ; point at the volume name
                    ldy       #DD.OPT-DD.NAM+1 ; room for the name and a carriage return
                    clra                      ; from standard input
                    os9       I$ReadLn        ; read the name
                    bcc       TerminateName   ; branch if that worked
                    cmpa      #E$EOF          ; meant as an end of file test but the error is in B
                    bne       AskDiskName     ; ask again if not
FormatAborted       leax      >Aborted,pcr    ; point at the format aborted message
                    lbra      PExit           ; print it and leave

TerminateName       tfr       y,d             ; get the length that was read
                    leax      d,x             ; point past the last character
                    clr       ,-x             ; clear the carriage return
                    decb                      ; leave it out of the length
                    beq       AskDiskName     ; ask again if the name is empty
                    lda       ,-x             ; get the last character of the name
                    ora       #$80            ; set the top bit to mark the end
                    sta       ,x              ; put it back

* make the disk identity by adding up 32 words from the creation date
* on. They cover the date, the volume name and the start of the option
* area, which is still clear
MakeDiskID          leax      >LSN0+DD.DAT,u  ; point at the creation date
                    leay      <$40,x          ; point past the 64 bytes to add up
                    pshs      y               ; save it as the limit
                    ldd       #$0000          ; start the sum at zero
SumDiskIDLoop       addd      ,x++            ; add the next word
                    cmpx      ,s              ; is that all of them
                    bcs       SumDiskIDLoop   ; loop if not
                    leas      $02,s           ; drop the limit
                    std       >LSN0+DD.DSK,u  ; store the sum as the disk identity

                    lda       IsDragon,u      ; get the Dragon format flag
                    cmpa      #DragonFlag     ; is this a Dragon disk
                    bne       Nofixup         ; branch if not
                    bsr       FixForDragon    ; adjust the sector for a Dragon disk

NoFixup                                       ; the identification sector is ready for the options
                    lda       <diskpath       ; get the device path
                    ldb       #SS.Opt         ; the device options call
                    leax      >LSN0+DD.OPT,u  ; point at the option area of the sector
                    os9       I$GetStt        ; store the device options there
                    ldb       #SS.Reset       ; the restore call
                    os9       I$SetStt        ; move the head to track 0
                    lbcs      Exit            ; leave with the error if that failed
                    leax      >LSN0,u         ; point at the identification sector
                    lbra      WritSec         ; write it and return

* adjust LSN0 for a Dragon disk, which has room for only one bitmap
* sector. If the bitmap is bigger than that, halve it and use clusters
* of two sectors. Only a disk of the CoCo and Dragon type is changed.
* U is the data area and X is kept
FixForDragon                                  ; fit the bitmap into one sector
                    pshs      x               ; save the caller pointer
                    leax      LSN0,u          ; point at the identification sector

                    lda       dtype,u         ; get the device type
                    bita      #TYP.CCF        ; is it a CoCo or Dragon format disk
                    beq       DgnNoFix        ; leave it alone if not

                    ldd       DD.MAP,x        ; get the size of the bitmap in bytes
                    cmpd      #$ff            ; does it fit in the one sector a Dragon allows
                    bls       DgnMapOK        ; branch if so
                    lsra                      ; halve the size of the bitmap
                    rorb                      ; through both bytes
                    std       DD.MAP,x        ; store the new size
                    inc       DD.BIT+1,x      ; raise the cluster size from one to two

                    stb       <clustsiz       ; meant to be the cluster size but B is the bitmap size

DgnMapOK                                      ; the bitmap is small enough
DgnNoFix                                      ; nothing more to adjust
                    puls      x,pc            ; restore the pointer and return

* read LSN0 back to check that the disk works, with the device opened
* again so that RBF sees the new format. Leaves the device open for
* reading and writing. Any error reports a bad system sector and ends
* the program
ReadLSN0            lda       <diskpath       ; get the device path
                    os9       I$Close         ; close it
                    leax      <prmbuf,u       ; point at the device name
                    lda       #READ.          ; for reading only
                    os9       I$Open          ; open the whole device again
                    lbcs      BadSect         ; branch if that failed
                    sta       <diskpath       ; save the new path
                    leax      >LSN0,u         ; point at the sector buffer
                    ldy       #256            ; size of one sector
                    os9       I$Read          ; read the identification sector back
                    lbcs      BadSect         ; branch if that failed
                    lda       <diskpath       ; get the device path
                    os9       I$Close         ; close it
                    leax      <prmbuf,u       ; point at the device name
                    lda       #UPDAT.         ; for reading and writing
                    os9       I$Open          ; open the whole device again
                    lbcs      BadSect         ; branch if that failed
                    sta       <diskpath       ; save the new path

* keep the sector number of the root directory for later use
                    leax      LSN0,u          ; point at the identification sector
                    lda       DD.DIR,x        ; get the top byte of the root directory sector
                    ldx       DD.DIR+1,x      ; get the low word of it
                    sta       SaveRootLSN,u   ; save the top byte for later
                    stx       SaveRootLSN+1,u ; save the low word as well
                    rts                       ; return with the root directory known

* verify every sector of the disk and write the allocation bitmap.
* Hard drives are asked about physical verification first and floppies
* are always verified. Ends by printing the number of good sectors
MkBMap              lda       <dtype          ; look at the device type
                    clr       <noverify       ; assume the sectors will be verified
                    bita      #TYP.HARD       ; is it a hard drive
                    beq       nothd           ; branch if not as floppies are always verified
askphys             leax      >Verify,pcr     ; point at the physical verify question
                    ldy       #VerifyL        ; length of the question
                    lbsr      Input           ; ask it and get the answer
                    anda      #$DF            ; make the answer upper case
                    cmpa      #'Y             ; was it yes
                    beq       nothd           ; branch if so and leave verification on
                    cmpa      #'N             ; was it no
                    bne       askphys         ; ask again if it was neither
                    sta       <noverify       ; any nonzero value turns verification off

* set up the counters, the bitmap buffer pointers and the first bitmap
* sector number, which is 1
nothd               ldd       <sectors0       ; get the sectors on track zero
                    std       <trksects       ; use it as the length of the current track
                    clra                      ; clear D to initialize the counters
                    clrb                      ; low byte as well
                    sta       <oksects        ; no good clusters counted yet
                    std       <oksects+1      ; clear the low 16 bits of the count too
                    std       <currtrak       ; start at track zero
                    std       <sectcount      ; no sectors counted on this track
                    std       <lsnmid         ; start at sector zero of the disk
                    stb       <lsnhigh        ; clear the high byte of the sector number too
                    sta       <bitcount       ; no bits in the current bitmap byte yet
                    leax      >optbuf,u       ; point at the bitmap sector buffer
                    stx       <mapptr         ; the first bits go at its start
                    lbsr      ClrSec          ; clear the bitmap buffer
                    leax      256,x           ; point just past the bitmap buffer
                    stx       <mapend         ; remember where the buffer is full
                    clra                      ; make the high byte zero
                    ldb       #$01            ; the bitmap starts at sector one
                    std       <maplsn         ; make it the next bitmap sector to write
                    lda       <clustsiz       ; get the sectors in a cluster
                    sta       <clustcnt       ; start counting down the first cluster
                    clr       <badclust       ; no bad sector in this cluster yet

* work out the number of system sectors: sector zero, the bitmap,
* eight sectors for the root directory (its file descriptor and the
* data after it) and any extra system sectors
                    clra                      ; clear the high byte of the sector count
                    ldb       <NumBitmapBytes ; get the whole sectors used by the bitmap
                    tst       <NumBitmapBytes+1 ; does the bitmap end on a sector boundary
                    beq       GotBitmapSecs   ; branch if so
                    addd      #$0001          ; add a sector for the remaining bytes
GotBitmapSecs       addd      #$0009          ; add sector zero and eight for the root directory
                    addd      AddedSysSecs,u  ; add any extra system sectors such as the Dragon boot area
                    std       <NoSysSectors   ; save the number of system sectors
                    std       <NoSysClusters  ; start the cluster count from the same number
                    lda       <clustsiz       ; get the sectors in a cluster

* divide the system sectors by the cluster size, rounding up, to get
* the system clusters. The cluster size is a power of 2, so both are
* halved until the set bit of the size falls out
SysClusterLoop      lsra                      ; shift the cluster size down one bit
                    bcs       GotSysClusters  ; branch when its only set bit falls out
                    lsr       <NoSysClusters  ; halve the number of system clusters
                    ror       <NoSysClusters+1 ; carry the shift into the low byte
                    bcc       SysClusterLoop  ; loop if nothing was left over
                    inc       <NoSysClusters+1 ; round up to cover the odd sector
                    bne       SysClusterLoop  ; loop if the low byte did not wrap
                    inc       <NoSysClusters  ; carry into the high byte
                    bra       SysClusterLoop  ; go halve again

* take sector zero, the extra system sectors and the bitmap away again
* to get the sectors that belong to the root directory
GotSysClusters      ldd       <NoSysSectors   ; get the number of system sectors

                    subd      #$0001          ; leave out sector zero
                    subd      AddedSysSecs,u  ; leave out any extra system sectors
                    subb      <NumBitmapBytes ; leave out the whole bitmap sectors
                    sbca      #$00            ; take the borrow from the high byte
                    tst       <NumBitmapBytes+1 ; was there a partly used bitmap sector
                    beq       GotRootSecs     ; branch if not
                    subd      #$0001          ; leave that one out too

GotRootSecs         stb       <NoRootFDSecs   ; save the sectors left for the root directory

* main loop, once for every sector. Read the sector if verifying. A
* bad one marks its cluster as in use, and is fatal if it lies in the
* system area
CheckSectorLoop     tst       <noverify       ; are the sectors being verified
                    bne       OutScrn         ; branch if not
                    lda       <diskpath       ; get the disk path
                    leax      >LSN0,u         ; point at the sector buffer
                    ldy       #256            ; read one whole sector
                    os9       I$Read          ; read the next sector of the disk
                    bcc       OutScrn         ; branch if it is good
                    os9       F$PErr          ; report the read error
                    lbsr      NextSec         ; seek past the bad sector
                    lda       #$FF            ; get a nonzero flag value
                    sta       <badclust       ; mark this cluster as bad
                    tst       <lsnhigh        ; is the sector number above 65535
                    bne       OutScrn         ; branch if so as it is past the system area
                    ldx       <lsnmid         ; get the low 16 bits of the sector number
                    cmpx      <NoSysSectors   ; compare it with the size of the system area
                    bhi       OutScrn         ; carry on if the bad sector is beyond it

* print the bad system sector message and leave. PExit prints the
* message at X and exits with status 0
BadSect             leax      >BadSectM,pcr   ; point at the bad system sector message
PExit               lbsr      PrintLn         ; print the message at X
                    clrb                      ; return no error status
                    lbra      Exit            ; leave the program

* count the sector and, at the end of each track when verifying, show
* the track number as four hexadecimal digits after a carriage return
* so that it overwrites the last one
OutScrn             ldd       <sectcount      ; get the sectors counted on this track
                    addd      #$0001          ; count this one
                    std       <sectcount      ; save the new count
                    cmpd      <trksects       ; is the track complete
                    bcs       CountClustSec   ; branch if not
                    clr       <sectcount      ; start counting the next track from zero
                    clr       <sectcount+1    ; clear the low byte too
                    tst       <noverify       ; are the sectors being verified
                    bne       StartNextTrack  ; branch if not as no progress is shown
                    lda       #C$SPAC         ; get the space that ends the text
                    pshs      a               ; push it first as the text is built backwards
                    lda       <currtrak+1     ; get the low byte of the track number
                    lbsr      HexDigit        ; convert it to two hexadecimal digits
                    pshs      b,a             ; push the low digits
                    lda       <currtrak       ; get the high byte of the track number
                    lbsr      HexDigit        ; convert it to two hexadecimal digits
                    pshs      b,a             ; push the high digits
                    lda       #C$CR           ; get the carriage return that starts the text
                    pshs      a               ; push it in front of the digits
                    tfr       s,x             ; point at the finished text
                    ldy       #6              ; return and four digits and a space
                    lda       #$01            ; standard output path
                    os9       I$Write         ; show the track number over the last one
                    leas      $06,s           ; drop the text from the stack
StartNextTrack      ldd       <currtrak       ; get the current track number
                    addd      #$0001          ; move on to the next track
                    std       <currtrak       ; save it
                    ldd       <sectors        ; get the sectors on every other track
                    std       <trksects       ; use it as the length of the new track

* when the last sector of a cluster is done add its bit to the bitmap,
* and count the cluster if all of it was good
CountClustSec       dec       <clustcnt       ; count off a sector of this cluster
                    bne       StepSector      ; branch if the cluster is not complete
                    bsr       AddMapBit       ; add its bit to the bitmap
                    tst       <badclust       ; was any sector in the cluster bad
                    bne       StartCluster    ; branch if so as it does not count
                    ldd       <oksects+1      ; get the low 16 bits of the good cluster count
                    addd      #$0001          ; count this cluster
                    std       <oksects+1      ; save it
                    bcc       StartCluster    ; branch if there was no carry
                    inc       <oksects        ; carry into the high byte
StartCluster        clr       <badclust       ; clear the bad flag for the next cluster
                    lda       <clustsiz       ; get the sectors in a cluster
                    sta       <clustcnt       ; start counting down the next cluster

* step the 24 bit sector number and loop until it reaches the disk
* size
StepSector          ldb       <lsnhigh        ; get the high byte of the sector number
                    ldx       <lsnmid         ; get the low 16 bits of the sector number
                    leax      $01,x           ; step to the next sector
                    bne       CheckDiskEnd    ; branch if the low 16 bits did not wrap
                    incb                      ; carry into the high byte
CheckDiskEnd        cmpb      <totsects       ; compare the high byte with the disk size
                    bcs       MoreSectors     ; branch if still below the end
                    cmpx      <totsects+1     ; compare the low 16 bits with the disk size
                    bcc       PadBitmap       ; branch if that was the last sector
MoreSectors         stb       <lsnhigh        ; save the high byte of the new sector number
                    stx       <lsnmid         ; save its low 16 bits
                    lbra      CheckSectorLoop ; go check the next sector

* past the end of the disk, fill the rest of the bitmap sector with in
* use bits. AddMapBit writes the sector when it is full and moves the
* pointer back to the start of the buffer, which ends the loop
PadBitmap           lda       #$FF            ; get a nonzero flag value
                    sta       <badclust       ; mark everything past the end as in use
                    leay      >optbuf,u       ; point at the start of the bitmap buffer
PadBitmapLoop       cmpy      <mapptr         ; has the last bitmap sector been written out
                    beq       GoodSect        ; branch if so to show the good sector count
                    bsr       AddMapBit       ; add another bit for a cluster past the end
                    bra       PadBitmapLoop   ; loop until the buffer has been written

* shift the low bit of the bad cluster flag into the bitmap. After
* eight bits move to the next byte, and when the buffer is full write
* it out and start again with a clear one
AddMapBit           ldx       <mapptr         ; get the current bitmap byte
                    lda       <badclust       ; get the bad cluster flag
                    rora                      ; move its low bit into carry
                    rol       ,x+             ; shift the bit into the bitmap byte
                    inc       <bitcount       ; count the bits in this byte
                    lda       <bitcount       ; get the count
                    cmpa      #$08            ; is the byte full
                    bcs       MapBitDone      ; branch if not
                    clr       <bitcount       ; start the next byte with no bits
                    stx       <mapptr         ; save the pointer to the next byte
                    cmpx      <mapend         ; is the bitmap buffer full
                    bne       MapBitDone      ; branch if not
                    bsr       WrtSecs         ; write it as the next bitmap sector
                    leax      >optbuf,u       ; point at the start of the buffer
                    stx       <mapptr         ; the next bits go there
                    lbsr      ClrSec          ; clear the buffer for the next bitmap sector
MapBitDone          rts                       ; return to the caller

* convert the byte in A to two hexadecimal characters. Returns the
* upper digit in A and the lower digit in B
HexDigit            tfr       a,b             ; copy the byte for the lower digit
                    lsra                      ; shift the upper digit down
                    lsra                      ; second of four shifts
                    lsra                      ; third of four shifts
                    lsra                      ; the upper digit is now in the low four bits
                    andb      #$0F            ; keep only the lower digit
                    addd      #$3030          ; turn both digits into characters
                    cmpa      #'9             ; is the upper digit above nine
                    bls       UpperDigitDone  ; branch if not
                    adda      #$07            ; move it up to the letters A to F
UpperDigitDone      cmpb      #'9             ; is the lower digit above nine
                    bls       LowerDigitDone  ; branch if not
                    addb      #$07            ; move it up to the letters A to F
LowerDigitDone      rts                       ; return with the two characters in D

* print the number of good sectors in hexadecimal. The 24 bit count of
* good clusters is multiplied by the cluster size, a power of 2, by
* doubling it on the stack. The text is then pushed backwards, ending
* with six digits and a carriage return
GoodSect            lbsr      LineFD          ; start a new line
                    leax      >NumGood,pcr    ; point at the good sectors message
                    ldy       #NGoodLen       ; length of the message
                    lbsr      Print           ; print it
                    ldb       <clustsiz       ; get the sectors in a cluster
                    lda       <oksects        ; get the high byte of the good cluster count
                    ldx       <oksects+1      ; get its low 16 bits
                    pshs      x,a             ; put the 24 bit count on the stack
GoodSectorsLoop     lsrb                      ; shift the cluster size down one bit
                    bcs       GotGoodSectors  ; branch when its only set bit falls out
                    lsl       $02,s           ; double the count from the low byte up
                    rol       $01,s           ; carry the shift into the middle byte
                    rol       ,s              ; carry the shift into the high byte
                    bra       GoodSectorsLoop ; loop until multiplied by the cluster size

GotGoodSectors      puls      x,a             ; get the good sector count
                    ldb       #C$CR           ; get the carriage return that ends the text
                    pshs      b               ; push it first as the text is built backwards
                    tfr       d,y             ; keep the high byte of the count in Y
                    tfr       x,d             ; get the low 16 bits of the count
                    tfr       b,a             ; pick the low byte
                    bsr       HexDigit        ; convert it to two hexadecimal digits
                    pshs      b,a             ; push the low digits
                    tfr       x,d             ; get the middle byte of the count
                    bsr       HexDigit        ; convert it to two hexadecimal digits
                    pshs      b,a             ; push the middle digits
                    tfr       y,d             ; get the high byte of the count
                    bsr       HexDigit        ; convert it to two hexadecimal digits
                    pshs      b,a             ; push the high digits
                    tfr       s,x             ; point at the finished text
                    lbsr      PrintLn         ; print the six digits
                    leas      $07,s           ; drop the text from the stack
                    rts                       ; return to the caller

* write the bitmap buffer to the next bitmap sector. The bits of the
* system clusters are set first if it is the first bitmap sector.
* Unless the disk is finished, seeks back to the next sector to
* verify. Y is preserved
WrtSecs             pshs      y               ; save the caller Y
                    clra                      ; make the high byte zero
                    ldb       #$01            ; sector one is the first bitmap sector
                    cmpd      <maplsn         ; is this the first bitmap sector
                    bne       WriteMapSec     ; branch if not
                    leax      >optbuf,u       ; point at the bitmap buffer
                    clra                      ; high byte of the first bit number
                    ldy       <NoSysClusters  ; get the number of system clusters
                    clrb                      ; start at bit zero
                    os9       F$AllBit        ; mark the system clusters as in use
                    lbcs      BadSect         ; give up if that failed
WriteMapSec         lbsr      GetSec          ; seek to the bitmap sector
                    leax      >optbuf,u       ; point at the bitmap buffer
                    lbsr      WritSec         ; write it to the disk
                    ldd       <totsects       ; get the high 16 bits of the disk size
                    cmpd      <lsnhigh        ; compare them with the current sector number
                    bcs       AdvSec          ; branch if the disk ends before it
                    bhi       NxtSec          ; branch if there is more disk to check
                    ldb       <totsects+2     ; get the low byte of the disk size
                    cmpb      <lsnlow         ; compare it with the current sector number
                    bcc       AdvSec          ; branch if the last sector was reached
NxtSec              lbsr      NextSec         ; seek back to the next sector to verify
AdvSec              ldd       <maplsn         ; get the bitmap sector number
                    addd      #$0001          ; move on to the next one
                    std       <maplsn         ; save it for the next write
                    puls      pc,y            ; restore Y and return

* create the root directory: its file descriptor, a first directory
* sector with the parent and self entries, and empty sectors for the
* rest of its space
MkRootFD            lbsr      GetSec          ; seek past the bitmap
                    leax      >fdtbuf1,u      ; point at the file descriptor buffer
                    lbsr      ClrSec          ; clear it
                    leax      >fdtbuf2,u      ; point at the date last modified
                    os9       F$Time          ; put the current time there
                    leax      >fdtbuf1,u      ; point back at the file descriptor
                    lda       #DIR.+PEXEC.+PWRIT.+PREAD.+EXEC.+UPDAT. ; directory with every permission but shareable
                    sta       FD.ATT,x        ; set the attributes
                    lda       #$02            ; linked by both of its own directory entries
                    sta       FD.LNK,x        ; set the link count
                    clra                      ; high byte of the directory size
                    ldb       #DIR.SZ*2       ; room for the two entries every directory has
                    std       FD.SIZ+2,x      ; set the file size
                    ldb       <NoRootFDSecs   ; get the sectors kept for the root directory
                    decb                      ; leave out the file descriptor itself
                    stb       <FD.SEG+FDSL.B+1,x ; set the size of the first segment

                    ldd       SaveRootLSN+1,u ; get the low 16 bits of the root directory sector

                    addd      #$0001          ; the directory data follows its descriptor
                    std       <FD.SEG+FDSL.A+1,x ; set the start of the first segment
                    bsr       SeekRootLSN     ; seek to the root directory descriptor
                    bsr       WritSec         ; write the file descriptor
                    bsr       ClrBuf          ; get a clear buffer for the first directory sector

* build the first directory sector. Both entries point at the root
* directory itself
                    ldd       #$2EAE          ; two dots with the high bit set on the second
                    std       DIR.NM,x        ; name the first entry as the parent directory
                    stb       <DIR.SZ+DIR.NM,x ; name the second entry as the directory itself

                    ldd       SaveRootLSN+1,u ; get the low 16 bits of the root directory sector

                    std       <DIR.FD+1,x     ; the parent of the root is the root
                    std       <DIR.SZ+DIR.FD+1,x ; the second entry is the root as well
                    bsr       WritSec         ; write the first directory sector
                    bsr       ClrBuf          ; get a clear buffer for the other sectors

* write the remaining directory sectors, all empty
                    ldb       <NoRootFDSecs   ; get the sectors kept for the root directory
                    decb                      ; leave out the file descriptor
NextCnt             decb                      ; count off a directory sector
                    bne       NextWrt         ; branch if there are more to write
                    rts                       ; return to the caller

NextWrt             pshs      b               ; save the sector count
                    bsr       WritSec         ; write an empty directory sector
                    puls      b               ; restore the sector count
                    bra       NextCnt         ; go count it off

* seek to the root directory file descriptor, using the sector number
* saved from sector zero. All registers are preserved
SeekRootLSN         pshs      d,x,u           ; save the registers

                    ldx       SaveRootLSN,u   ; get the high 16 bits of the sector number
                    lda       SaveRootLSN+2,u ; get its low byte
                    clrb                      ; the position starts on a sector boundary
                    tfr       d,u             ; low 16 bits of the byte position
                    lbsr      SeekSec         ; seek to it

                    puls      d,x,u,pc        ; restore the registers and return

* clear a 256 byte buffer. ClrBuf clears the sector buffer, ClrSec the
* one at X. Returns with X at the buffer and D zero
ClrBuf              leax      >LSN0,u         ; point at the sector buffer
ClrSec              clra                      ; clear A as the fill byte and high offset
                    clrb                      ; start at offset zero and count 256 bytes
ClrLop              sta       d,x             ; clear a byte of the buffer
                    decb                      ; step down through the offsets
                    bne       ClrLop          ; loop until all 256 are clear
                    rts                       ; return with X still at the buffer

* write the 256 bytes at X to the current position of the disk. Leaves
* the program on an error
WritSec             lda       <diskpath       ; get the disk path
                    ldy       #256            ; write one whole sector
                    os9       I$Write         ; write the buffer at X
                    lbcs      Exit            ; leave with the error if that failed
                    rts                       ; return to the caller

* seek to the current bitmap sector. Turns its 16 bit sector number
* into a byte position in X and U and falls into SeekSec
GetSec              clra                      ; the top byte of the position is zero
                    ldb       <maplsn         ; get the high byte of the bitmap sector number
                    tfr       d,x             ; high 16 bits of the byte position
                    lda       <maplsn+1       ; get the low byte of the bitmap sector number
                    clrb                      ; the position starts on a sector boundary
                    tfr       d,u             ; low 16 bits of the byte position

* seek the disk to the byte position in X (high 16 bits) and U (low 16
* bits). Restores U to the data pointer and leaves the program on an
* error
SeekSec             lda       <diskpath       ; get the disk path
                    os9       I$Seek          ; move to the byte position in X and U
                    ldu       <savedu         ; restore the data pointer
                    lbcs      Exit            ; leave with the error if the seek failed
                    rts                       ; return to the caller

* seek to the sector after the current one, by adding 256 to its byte
* position
NextSec             ldx       <lsnhigh        ; get the high 16 bits of the sector number
                    lda       <lsnlow         ; get its low byte
                    clrb                      ; the position starts on a sector boundary
                    addd      #256            ; move on by one sector
                    tfr       d,u             ; low 16 bits of the byte position
                    bcc       SeekSec         ; seek there if there was no carry
                    leax      $01,x           ; carry into the high 16 bits
                    bra       SeekSec         ; seek to the next sector

* unused code that nothing reaches. It printed the 16 bit number at Y
* in decimal, with leading zeros shown as spaces. The high byte of Y
* holds the digit being counted and the low byte is a space until a
* digit other than zero has been seen
                    ldd       ,y              ; get the number to convert
                    leau      >LSN0,u         ; point at the text buffer
                    leax      >dcnums,pcr     ; point at the powers of ten
                    ldy       #$2F20          ; one below the digit zero and a leading space flag

OldDigitLoop        leay      >$0100,y        ; count up the digit in the high byte of Y
                    subd      ,x              ; take off the current power of ten
                    bcc       OldDigitLoop    ; loop until it no longer fits
                    addd      ,x++            ; add the last one back and step to the next power
                    pshs      b,a             ; save the remainder
                    ldd       ,x              ; was that the last power of ten
                    tfr       y,d             ; get the digit and the flag without changing the test
                    beq       OldLastDigit    ; branch if it was the last digit
                    ldy       #$2F30          ; later zeros are to be shown
                    cmpd      #$3020          ; is it still a leading zero
                    bne       OldStoreDigit   ; branch if not
                    ldy       #$2F20          ; stay in the leading zero state
                    tfr       b,a             ; show a space in place of the zero
OldStoreDigit       sta       ,u+             ; store the character
                    puls      b,a             ; restore the remainder
                    bra       OldDigitLoop    ; go convert the next digit

OldLastDigit        sta       ,u+             ; store the units digit
                    lda       #C$CR           ; get a carriage return
                    sta       ,u              ; end the text with it
                    ldu       <savedu         ; restore the data pointer
                    leas      $02,s           ; drop the remainder from the stack
                    leax      >LSN0,u         ; point at the text
                    lbsr      PrintLn         ; print the number
                    rts                       ; return to the caller

* powers of ten for the unused decimal printer, ended by a zero
dcnums              fdb       10000,1000,100,10,1,0 ; powers of ten and an ending zero

* convert the decimal digits at X to a 16 bit number in dresult. A
* value of zero or one above 65535 gives 1. X ends past the character
* that stopped the conversion
Decimal             ldd       #$0000          ; start with a value of zero
DecimalLoop         bsr       DecBin          ; add the next digit to the value
                    bcs       DecimalDefault  ; branch if it went over 65535
                    bne       DecimalLoop     ; loop until a character that is not a digit
                    std       <dresult        ; save the finished value
                    bne       DecimalDone     ; branch if it is not zero
DecimalDefault      ldd       #$0001          ; use one for zero or a value too large
                    std       <dresult        ; save it as the result
DecimalDone         rts                       ; return to the caller

* add one decimal digit to a number. Takes the value so far in D and
* the text at X, and returns the value times ten plus the digit in D
* with X advanced. Zero flag set means the character was not a digit,
* carry set means the value went over 65535
DecBin              pshs      y,b,a           ; save Y and put the value on the stack
                    ldb       ,x+             ; get the next character
                    subb      #'0             ; turn a digit into its value
                    cmpb      #10             ; is it a decimal digit
                    bcc       NotDecDigit     ; branch if not
                    lda       #$00            ; clear the high byte of the digit
                    ldy       #10             ; add the old value ten times
TimesTenLoop        addd      ,s              ; add it to the digit
                    bcs       DecBinDone      ; branch if the value went over 65535
                    leay      -$01,y          ; count off an addition
                    bne       TimesTenLoop    ; loop until all ten are done
                    std       ,s              ; replace the value on the stack
                    andcc     #^Zero          ; clear the zero flag to say a digit was used
DecBinDone          puls      pc,y,b,a        ; return with the value in D

NotDecDigit         orcc      #Zero           ; set the zero flag to say the number has ended
                    puls      pc,y,b,a        ; return with the value unchanged

* print an error and leave the program. Entry: B = error code. The
* usage text follows the error when the help option is built in. The
* exit status is always zero, so the caller never sees the failure
PrtError            lda       #$02            ; standard error path although the call only needs B
                    os9       F$PErr          ; print the error code in B
                    ifne      DOHELP          ; include the usage text when help is wanted
                    leax      <HelpMsg,pcr    ; point at the usage text
                    ldy       #HelpLen        ; length of the usage text
                    lda       #$02            ; standard error path
                    os9       I$WritLn        ; print the usage text
                    endc
                    clrb                      ; exit with no error status
                    os9       F$Exit          ; leave the program

* the usage text, left out of the normal build
                    ifne      DOHELP          ; the usage text is only built when help is wanted
HelpMsg             fcc       "Use: FORMAT /devname <opts>" ; the command syntax
                    fcb       C$LF            ; end of the syntax line
                    fcc       "  opts: R   - Ready" ; the option to skip the ready prompt
                    fcb       C$LF            ; end of the option line
                    fcc       "        S/D - density; single or double" ; the options to choose the density
                    fcb       C$LF            ; end of the option line
                    fcc       "        L   - Logical format only" ; the option to leave out the physical format
                    fcb       C$LF            ; end of the option line
                    fcc       /        "disk name"/ ; the option to give the disk name
                    fcb       C$LF            ; end of the option line
                    fcc       "        1/2 - number of sides" ; the options to choose the number of sides
                    fcb       C$LF            ; end of the option line
                    fcc       "        'No. of cylinders'   (in decimal)" ; the option to set the number of cylinders
                    fcb       C$LF            ; end of the option line
                    fcc       "        :Interleave value:   (in decimal)" ; the option to set the sector interleave
                    fcb       C$LF            ; end of the option line
                    fcc       "        /Cluster size/       (in decimal)" ; the option to set the sectors in a cluster
                    fcb       C$LF            ; end of the option line
                    fcc       "        FD - Dragon format disk" ; the option to make a Dragon disk
                    fcb       C$CR            ; end of the option line
                    fcc       "        E  - Enhanced CoCo 20 SPT" ; the option for the enhanced 20 sector format
                    fcb       C$CR            ; end of the usage text
HelpLen             equ       *-HelpMsg       ; length of the usage text
                    endc

* messages and prompts. Those that end in a carriage return are
* printed up to it, and the prompts are printed by length so that the
* answer stays on the same line
FmtMsg              fcc       "Formatting device: " ; shown before the device name
FmtMLen             equ       *-FmtMsg        ; length of the formatting message
Query                                         ; the prompt before formatting starts
                    fcc       "Ready?  "      ; asks for a yes or no answer
QueryLen            equ       *-Query         ; length of the ready prompt
CapErr              fcc       "ABORT can't get media capacity" ; the size query to the driver failed
                    fcb       C$CR            ; end of the message
AbortIlv            fcc       "ABORT Interleave value out of range" ; the interleave does not suit the sectors on a track
                    fcb       C$CR            ; end of the message
AbortSct            fcc       "ABORT Sector number out of range" ; a sector number is too large
                    fcb       C$CR            ; end of the message
AbortOp             fcc       "ABORT Option not allowed on Device" ; the device cannot do what an option asks
                    fcb       C$CR            ; end of the message
DName               fcc       "Disk name: "   ; the prompt for a disk name
DNameLen            equ       *-DName         ; length of the disk name prompt

* nothing refers to this prompt
                    fcc       "How many Cylinders (Tracks?) : " ; an old cylinder prompt that nothing uses

* this message has no ending of its own, so printing it goes on
* through the abort message that follows. The two must stay together
BadSectM            fcc       "Bad system sector, " ; runs on into the abort message below
Aborted             fcc       "FORMAT ABORTED" ; the format was given up
                    fcb       C$CR            ; end of the message

* the carriage return is both the end of this message and a blank line
* in its own right
ClustMsg            fcc       "Cluster size mismatch" ; the bitmap cannot cover the disk with this cluster size
CrRtn               fcb       C$CR            ; ends the message above and also prints a blank line
NumGood             fcc       "Number of good sectors: $" ; shown before the count in hexadecimal
NGoodLen            equ       *-NumGood       ; length of the good sectors message
HDFmt               fcc       "This is a HARD disk - are you sure? " ; the extra warning for a hard disk
HDFmtLen            equ       *-HDFmt         ; length of the hard disk warning
Both                fcc       "Both PHYSICAL and LOGICAL format? " ; asks whether to do the physical format too
BothLen             equ       *-Both          ; length of the physical format prompt
Verify              fcc       "Physical Verify desired? " ; asks whether to read every sector back
VerifyL             equ       *-Verify        ; length of the verify prompt

* the text of the format summary. Each title is lined up on its colon
* and printed by length, with its value after it
SUMH                                          ; the heading of the format summary
                    fcb       C$CR,C$LF       ; start on a fresh line
                    fcc       "      NitrOS-9 RBF Disk Formatter" ; the program title
                    fcb       C$CR,C$LF       ; end of the title line
                    fcc       "------------  Format Data  ------------" ; the rule above the format details
                    fcb       C$CR,C$LF       ; end of the rule
                    fcb       C$CR,C$LF       ; leave a blank line below the heading
SUMHL               equ       *-SUMH          ; length of the summary heading
FMT                 fcc       "      Floppy Disk Format: " ; title for the disk format name
FMTL                equ       *-FMT           ; length of the disk format title
TOF                 fcc       "            Track Offset: " ; title for the track offset
TOFL                equ       *-TOF           ; length of the track offset title
SOF                 fcc       "           Sector Offset: " ; title for the sector offset
SOFL                equ       *-SOF           ; length of the sector offset title
PFS                 fcc       "    Physical floppy size: " ; title for the floppy size in inches
PFSL                equ       *-PFS           ; length of the floppy size title
DC                  fcc       "           Disk capacity: " ; title for the disk capacity
DCL                 equ       *-DC            ; length of the disk capacity title
CSZ                 fcc       "            Cluster size: " ; title for the sectors in a cluster
CSZL                equ       *-CSZ           ; length of the cluster size title
SST                 fcc       "           Sectors/track: " ; title for the sectors on a track
SSTL                equ       *-SST           ; length of the sectors on a track title
TZST                fcc       "     Track zero sect/trk: " ; title for the sectors on track zero
TZSTL               equ       *-TZST          ; length of the track zero title
TPC                 fcc       "Total physical cylinders: " ; title for the physical cylinder count
TPCL                equ       *-TPC           ; length of the physical cylinders title
MSA                 fcc       " Minimum sect allocation: " ; title for the minimum sector allocation
MSAL                equ       *-MSA           ; length of the minimum allocation title
RF                  fcc       "        Recording format: " ; title for the recording format
RFL                 equ       *-RF            ; length of the recording format title
TD                  fcc       "    Track density in TPI: " ; title for the track density
TDL                 equ       *-TD            ; length of the track density title
NLC                 fcc       "Number of log. cylinders: " ; title for the logical cylinder count
NLCL                equ       *-NLC           ; length of the logical cylinders title
NS                  fcc       "      Number of surfaces: " ; title for the number of sides
NSL                 equ       *-NS            ; length of the number of sides title
SI                  fcc       "Sector interleave offset: " ; title for the sector interleave
SIL                 equ       *-SI            ; length of the sector interleave title
SCTS                fcc       " sectors"      ; follows the capacity in sectors
                    fcb       C$CR            ; end of the capacity line
SPPR                fcc       "                         (" ; indents the capacity in bytes below the one in sectors
SPPRL               equ       *-SPPR          ; length of the indent
PRSP                fcc       " bytes)"       ; follows the capacity in bytes
                    fcb       C$CR            ; end of the capacity in bytes
PRSPL               equ       *-PRSP          ; length including the carriage return

* the values that can follow a title, each ended by a carriage return
_CoCo               fcc       !CoCo!          ; name of the CoCo format
                    fcb       C$CR            ; end of the name
_Dragon             fcc       !Dragon!        ; name of the Dragon format
                    fcb       C$CR            ; end of the name
Standard            fcc       !Standard OS-9! ; name of the standard OS-9 format
                    fcb       C$CR            ; end of the name
Three5              fcc       !3 1/2"!        ; size of a small floppy
                    fcb       C$CR            ; end of the size
FiveQ               fcc       !5 1/4"!        ; size of a larger floppy
                    fcb       C$CR            ; end of the size

* double density is printed from here and single density one byte
* further on, so the two names share their ending
_MFM                fcc       /M/             ; runs on into the next name to read MFM
FM                  fcc       /FM/            ; name of single density recording
                    fcb       C$CR            ; end of the name
TPI48               fcc       /48/            ; tracks per inch of a 40 track floppy
                    fcb       C$CR            ; end of the density
TPI96               fcc       !96!            ; tracks per inch of an 80 track floppy
                    fcb       C$CR            ; end of the density
TPI135              fcc       !135!           ; tracks per inch of a small floppy
                    fcb       C$CR            ; end of the density

* show the format summary for a hard disk. A drive that reports its
* own size has no useful geometry, so the track and cylinder lines are
* left out for it
HDSummary                                     ; show the summary for a hard disk
                    bsr       ShowHeader      ; print the summary heading
                    lbsr      ShowDiskCapacity ; show the capacity in sectors and bytes
                    ldb       <dtype          ; get the device type
                    andb      #TYPH.DSQ       ; does the drive report its own size
                    bne       o@              ; branch if so as the geometry means nothing
                    lbsr      ShowSectorsTrack ; show the sectors on a track
                    lbsr      ShowSectorsTrackZero ; show the sectors on track zero
                    lbsr      ShowNumberSurfaces ; show the number of sides
                    lbsr      ShowTotalPhysCylinders ; show the number of cylinders
o@                  lbsr      ShowClusterSize ; show the sectors in a cluster
                    lbsr      ShowSAS         ; show the minimum sector allocation
                    rts                       ; return to the caller

* show the format summary for a floppy disk
FloppySummary                                 ; show the summary for a floppy disk
                    bsr       ShowHeader      ; print the summary heading
                    bsr       ShowDiskType    ; show the name of the disk format
                    bsr       ShowPhysFloppy  ; show the size of the floppy
                    lbsr      ShowSectorsTrack ; show the sectors on a track
                    lbsr      ShowSectorsTrackZero ; show the sectors on track zero
                    lbsr      ShowTotalPhysCylinders ; show the number of physical cylinders
                    lbsr      ShowTrackOffset ; show the track offset
                    lbsr      ShowSectorOffset ; show the sector offset
                    lbsr      ShowSAS         ; show the minimum sector allocation
                    lbsr      ShowRecordingFormat ; show single or double density
                    lbsr      ShowTrackDensity ; show the tracks per inch
                    lbsr      ShowNumberLogCylinders ; show the number of logical cylinders
                    lbsr      ShowNumberSurfaces ; show the number of sides
                    lbsr      ShowSectorInterleaveOffset ; show the sector interleave
                    rts                       ; return to the caller

* print the summary heading. Exit: A = standard output path, which the
* routines that print the lines count on
ShowHeader                                    ; print the heading of the summary
                    lda       #$01            ; standard output path which later calls rely on
                    leax      SUMH,pcr        ; point at the heading
                    ldy       #SUMHL          ; length of the heading
                    os9       I$Write         ; print it
                    rts                       ; return to the caller

* print the disk format: CoCo, Dragon or standard OS-9. The Dragon
* flag is only looked at when the device descriptor asks for the CoCo
* format. Entry: A = standard output path
ShowDiskType                                  ; print the line for the disk format
                    leax      FMT,pcr         ; point at the title
                    ldy       #FMTL           ; length of the title
                    os9       I$Write         ; print it
                    ldb       <dtype          ; get the device type
                    leax      _CoCo,pcr       ; assume the CoCo format name
                    bitb      #TYP.CCF        ; is it a CoCo format device
                    bne       n@              ; branch if so
t@                  leax      Standard,pcr    ; otherwise it is the standard OS-9 format
                    bra       s@              ; go and print the name
n@                  ldb       IsDragon,u      ; get the Dragon format flag
                    cmpb      #DragonFlag     ; was a Dragon disk asked for
                    bne       s@              ; keep the CoCo name if not
                    leax      _Dragon,pcr     ; use the Dragon format name
s@                  ldy       #80             ; more than the longest name
                    os9       I$WritLn        ; print the name up to its carriage return
                    rts                       ; return to the caller

* print the physical size of the floppy. Entry: A = standard output
* path
ShowPhysFloppy                                ; print the line for the floppy size
                    leax      PFS,pcr         ; point at the title
                    ldy       #PFSL           ; length of the title
                    os9       I$Write         ; print it
                    ldb       <dtype          ; get the device type
                    leax      FiveQ,pcr       ; assume the larger floppy size
                    bitb      #TYP.3          ; is it a small floppy
                    beq       n@              ; branch if not
t@                  leax      Three5,pcr      ; use the small floppy size
n@                  ldy       #80             ; more than the longest size
                    os9       I$WritLn        ; print the size up to its carriage return
                    rts                       ; return to the caller

* print the disk capacity on two lines, first as a count of 256 byte
* sectors and then as bytes in brackets. Entry: A = standard output
* path
ShowDiskCapacity                              ; print the capacity in sectors and in bytes
                    leax      DC,pcr          ; point at the title
                    ldy       #DCL            ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the top byte of the long number is zero
                    ldb       <totsects       ; get the high byte of the sector count
                    std       <tmpnum         ; save the high word of the number
                    ldd       <totsects+1     ; get the low word of the sector count
                    std       <tmpnum+2       ; save the low word of the number
                    leax      <tmpnum,u       ; point at the number to convert
                    leay      numbuf,u        ; point at the text buffer
                    lbsr      itoa            ; convert it to decimal text

* X points at the number text and Y holds its length. Add the word for
* sectors to the end of it
                    pshs      x               ; save the start of the text
                    tfr       y,d             ; copy the length of the text
                    leax      d,x             ; point just past the last digit
                    leay      SCTS,pcr        ; point at the word to add
go@                 lda       ,y+             ; get the next character of the word
                    sta       ,x+             ; add it to the number text
                    cmpa      #C$CR           ; was that the end of the word
                    bne       go@             ; loop until it is
                    puls      x               ; get back the start of the text
                    ldy       #80             ; more than the longest line
                    lda       #$01            ; standard output path
                    os9       I$WritLn        ; print the capacity in sectors

* put out the leading spaces and the opening bracket
                    leax      SPPR,pcr        ; point at the indent and opening bracket
                    ldy       #SPPRL          ; length of the indent
                    os9       I$Write         ; print it

* make the byte count by moving the three byte sector count up one
* byte, which multiplies it by 256
                    clra                      ; has no effect as D is loaded next
                    ldd       totsects,u      ; get the top two bytes of the sector count
                    std       tmpnum,u        ; use them as the high word of the byte count
                    lda       totsects+2,u    ; get the low byte of the sector count
                    clrb                      ; a zero low byte multiplies by 256
                    std       tmpnum+2,u      ; save the low word of the byte count
                    leax      <tmpnum,u       ; point at the number to convert
                    leay      numbuf,u        ; point at the text buffer
                    lbsr      itoa            ; convert it to decimal text

* X points at the number text and Y holds its length
                    lda       #$01            ; standard output path
                    os9       I$Write         ; print the capacity in bytes
                    leax      PRSP,pcr        ; point at the closing word and bracket
                    ldy       #PRSPL          ; length of the closing text
                    os9       I$WritLn        ; print it and end the line
                    rts                       ; return to the caller

* print the number of sectors on a track. This and the routines like
* it print a title by its length and then go to PrintNum for the
* value. Entry: A = standard output path
ShowSectorsTrack                              ; print the line for the sectors on a track
                    leax      SST,pcr         ; point at the title
                    ldy       #SSTL           ; length of the title
                    os9       I$Write         ; print it
                    ldd       <sectors        ; get the sectors on a track
                    lbra      PrintNum        ; print the number and return

* print the track offset
ShowTrackOffset                               ; print the line for the track offset
                    leax      TOF,pcr         ; point at the title
                    ldy       #TOFL           ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <toffs          ; get the track offset
                    lbra      PrintNum        ; print the number and return

* print the sector offset
ShowSectorOffset                              ; print the line for the sector offset
                    leax      sOF,pcr         ; point at the title
                    ldy       #SOFL           ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <soffs          ; get the sector offset
                    lbra      PrintNum        ; print the number and return

* print the number of sectors on track zero
ShowSectorsTrackZero                          ; print the line for the sectors on track zero
                    leax      TZST,pcr        ; point at the title
                    ldy       #TZSTL          ; length of the title
                    os9       I$Write         ; print it
                    ldd       <sectors0       ; get the sectors on track zero
                    lbra      PrintNum        ; print the number and return

* print the number of physical cylinders
ShowTotalPhysCylinders                        ; print the line for the physical cylinders
                    leax      TPC,pcr         ; point at the title
                    ldy       #TPCL           ; length of the title
                    os9       I$Write         ; print it
                    ldd       <ncyls          ; get the number of cylinders
                    lbra      PrintNum        ; print the number and return

* print the number of sectors in a cluster
ShowClusterSize                               ; print the line for the cluster size
                    leax      CSZ,pcr         ; point at the title
                    ldy       #CSZL           ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <clustsiz       ; get the sectors in a cluster
                    lbra      PrintNum        ; print the number and return

* print the minimum sector allocation
ShowSAS                                       ; print the line for the minimum sector allocation
                    leax      MSA,pcr         ; point at the title
                    ldy       #MSAL           ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <sas            ; get the minimum sector allocation
                    lbra      PrintNum        ; print the number and return

* print the recording format, MFM for double density or FM for single
* density. Entry: A = standard output path
ShowRecordingFormat                           ; print the line for the recording format
                    leax      RF,pcr          ; point at the title
                    ldy       #RFL            ; length of the title
                    os9       I$Write         ; print it
                    leax      _MFM,pcr        ; assume double density
                    tst       <mfm            ; is it double density
                    bne       n@              ; branch if so
                    leax      FM,pcr          ; use the single density name
n@                  ldy       #80             ; more than the longest name
                    os9       I$WritLn        ; print the name up to its carriage return
                    rts                       ; return to the caller

* print the track density. A small floppy is always 135 tracks per
* inch, and any other is 48 or 96 by the density byte. Entry: A =
* standard output path
ShowTrackDensity                              ; print the line for the track density
                    leax      TD,pcr          ; point at the title
                    ldy       #TDL            ; length of the title
                    os9       I$Write         ; print it
                    leax      TPI135,pcr      ; assume a small floppy
                    ldb       <dtype          ; get the device type
                    lsrb                      ; move the small floppy bit into carry
                    bcs       n@              ; branch if it is a small floppy
x@                  leax      TPI48,pcr       ; assume 48 tracks per inch
                    ldb       <dns            ; get the density byte
                    bitb      #DNS.DTD        ; is it a double track density device
                    beq       n@              ; branch if not
                    leax      TPI96,pcr       ; use 96 tracks per inch
n@                  ldy       #80             ; more than the longest density
                    os9       I$WritLn        ; print the density up to its carriage return
                    rts                       ; return to the caller

* print the number of logical cylinders, which is the same variable as
* the physical count
ShowNumberLogCylinders                        ; print the line for the logical cylinders
                    leax      NLC,pcr         ; point at the title
                    ldy       #NLCL           ; length of the title
                    os9       I$Write         ; print it
                    ldd       <ncyls          ; the same count as the physical cylinders
                    lbra      PrintNum        ; print the number and return

* print the number of sides
ShowNumberSurfaces                            ; print the line for the number of sides
                    leax      NS,pcr          ; point at the title
                    ldy       #NSL            ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <numsides       ; get the number of sides
                    bra       PrintNum        ; print the number and return

* print the sector interleave
ShowSectorInterleaveOffset                    ; print the line for the sector interleave
                    leax      SI,pcr          ; point at the title
                    ldy       #SIL            ; length of the title
                    os9       I$Write         ; print it
                    clra                      ; the high byte is zero
                    ldb       <interlv        ; get the sector interleave
                    bra       PrintNum        ; print the number and return

* print a decimal number on standard output and end the line. Leading
* zeros are not printed. Entry: D = number. Exit: A = standard output
* path
PrintNum                                      ; print the number in D and end the line
                    pshs      d               ; save it as the low word of a long number
                    clr       ,-s             ; make the high word zero
                    clr       ,-s             ; clear its other byte too
                    leax      ,s              ; point at the long number on the stack
                    leay      numbuf,u        ; point at the text buffer
                    bsr       itoa            ; convert it to decimal text
                    lda       #$01            ; standard output path
                    os9       I$Write         ; print the digits
                    leas      4,s             ; drop the long number
                    lbra      LineFd          ; end the line and return

* the powers of ten as 32 bit numbers, largest first, one for each
* digit that itoa makes
Base                fcb       $3B,$9A,$CA,$00 ; one thousand million
                    fcb       $05,$F5,$E1,$00 ; one hundred million
                    fcb       $00,$98,$96,$80 ; ten million
                    fcb       $00,$0f,$42,$40 ; one million
                    fcb       $00,$01,$86,$a0 ; one hundred thousand
                    fcb       $00,$00,$27,$10 ; ten thousand
                    fcb       $00,$00,$03,$e8 ; one thousand
                    fcb       $00,$00,$00,$64 ; one hundred
                    fcb       $00,$00,$00,$0a ; ten
                    fcb       $00,$00,$00,$01 ; one

* convert a 32 bit number to decimal text with commas between the
* thousands. Entry: X = address of the number, Y = address of the
* buffer, which needs 13 bytes. Exit: X = address of the first digit
* to show inside the buffer, Y = length of the text. The number at X
* is used up by the conversion
itoa                pshs      u,y             ; save the data pointer and the start of the buffer
                    tfr       y,u             ; use U to fill the buffer
                    ldb       #10             ; ten digits hold the largest long number
                    pshs      b               ; save the digit count on the stack
                    leay      Base,pcr        ; point at the largest power of ten
s@                  lda       #'0             ; start this digit at zero
                    sta       ,u              ; put it in the buffer
s1@                 bsr       Sub32           ; take the power of ten from the number
                    inc       ,u              ; count one more in this digit
                    bcc       s1@             ; loop until the number goes below zero
                    bsr       Add32           ; put back the one subtraction too many
                    dec       ,u+             ; correct the digit and move past it
                    dec       ,s              ; count down the digits left
                    beq       done@           ; branch if that was the last one
                    lda       ,s              ; get the number of digits left
                    cmpa      #$09            ; is the thousand million digit done
                    beq       comma@          ; follow it with a comma
                    cmpa      #$06            ; are the millions done
                    beq       comma@          ; follow them with a comma
                    cmpa      #$03            ; are the thousands done
                    bne       s2@             ; branch if no comma belongs here
comma@              ldb       #',             ; the separator between groups of three digits
                    stb       ,u+             ; add it to the text
s2@                 leay      4,y             ; point at the next lower power of ten
                    bra       s@              ; go and work out the next digit
done@               leas      1,s             ; drop the digit count

* the buffer now holds the full 13 characters, as in 1,234,567,890.
* Skip the zeros and commas at the front
                    ldb       #14             ; one more than the length with its commas
                    ldx       ,s++            ; get back the start of the buffer
a@                  decb                      ; count down the characters left
                    beq       ex@             ; branch if the whole number is zero
                    lda       ,x+             ; get the next character
                    cmpa      #'0             ; is it a leading zero
                    beq       a@              ; skip it if so
                    cmpa      #',             ; is it a comma among the leading zeros
                    beq       a@              ; skip it if so
                    clra                      ; the high byte of the length is zero
                    tfr       d,y             ; return the length in Y
v@                  leax      -1,x            ; step back to the first character to show
                    puls      u,pc            ; restore the data pointer and return
ex@                 ldy       #0001           ; a single zero is left to show
                    bra       v@              ; go and step back to it

* subtract one 32 bit number from another. Entry: X = address of the
* number to subtract from, Y = address of the number to take away.
* Exit: the result replaces the number at X, carry set if it went
* below zero
Sub32               ldd       2,x             ; get the low word of the number
                    subd      2,y             ; take away the low word at Y
                    std       2,x             ; save the low word of the result
                    ldd       ,x              ; get the high word of the number
                    sbcb      1,y             ; take away the third byte with the borrow
                    sbca      ,y              ; take away the top byte with the borrow
                    std       ,x              ; save the high word and leave the borrow in carry
                    rts                       ; return to the caller

* add two 32 bit numbers. Entry: X and Y = addresses of the numbers.
* Exit: the sum replaces the number at X
Add32               ldd       2,x             ; get the low word of the number
                    addd      2,y             ; add the low word at Y
                    std       2,x             ; save the low word of the result
                    ldd       ,x              ; get the high word of the number
                    adcb      1,y             ; add the third byte with the carry
                    adca      ,y              ; add the top byte with the carry
                    std       ,x              ; save the high word of the result
                    rts                       ; return to the caller

* an option screen with a progress line, left out of the normal build.
* Nothing refers to it even when it is built in
                    ifne      DOROLL          ; include the option screen when it is wanted
RollMsg             fcc       "        Recording Format:  FM/MFM" ; the recording format line
                    fcb       C$LF            ; end of the line
                    fcc       "    Track density in TPI:  48/96" ; the track density line
                    fcb       C$LF            ; end of the line
                    fcc       "     Number of Cylinders:  0000" ; the number of cylinders line
                    fcb       C$LF            ; end of the line
                    fcc       "      Number of Surfaces:  0000" ; the number of sides line
                    fcb       C$LF            ; end of the line
                    fcc       "Sector Interleave Offset:  0000" ; the sector interleave line
                    fcb       C$LF            ; end of the line
                    fcc       "               Disk type:  0000" ; the disk type line
                    fcb       C$LF            ; end of the line
                    fcc       "         Sectors/Cluster:  0000" ; the cluster size line
                    fcb       C$LF            ; end of the line
                    fcc       "           Sectors/Track:  0000" ; the sectors on a track line
                    fdb       $0A0A           ; two line feeds leave a blank line
                    fcc       "Sector: 00  Track: 00  Side: 00" ; the progress line
RollLen             equ       *-RollMsg       ; length of the option screen
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
