******************************************************************
* dirsort - Directory sorting utility
*
* This is an asm version of a Basic09 directory sort
* that was published in a Coco newsletter.
* Original and ml routine by Robert Gault, Nov. 2005
*
* The program uses a version of Shellsort published
* in a May 1983, BYTE article by Terry Barron and
* George Diehr (both at University of Washington)
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* -------------------------------------------------------------
*   1      2005/12/19  Robert Gault
* Very fast and fairly simple
*
*   2      2005/12/20  Robert Gault
* Minor change of use /dd/defs/defsfile to use defsfile. The first
* was for my OS-9 system. The current one is for the NitrOS-9
* project.

                    nam       dirsort
                    ttl       Directory sorting utility

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

* If you want built-in help change the next line.
HELP                set       FALSE           ; leave the built in help out

TyLg                set       Prgrm+Objct
* Re-entrant means multiple users possible
AtRev               set       ReEnt+Rev
Rev                 set       1

* Create module header, needed by all OS-9 modules
                    mod       Eom,Name,TyLg,AtRev,Start,Size ; module header

* data area. The sort works on entry numbers counted from 1 and turns
* them into addresses in the buffer as needed
DPptr               rmb       2               ; pointer to our direct page and data area
dirsize             rmb       2               ; directory size in bytes less the first two entries
count               rmb       2               ; number of entries to sort
entryI              rmb       2               ; pointer to entry i
entryJ              rmb       2               ; pointer to entry j
entryID             rmb       2               ; pointer to entry i plus the gap
Tx                  rmb       DIR.SZ          ; holds one entry while others are moved
i                   rmb       2               ; index of the entry being placed
j                   rmb       2               ; index used to move back through the entries
NminusD             rmb       2               ; last value of i in a pass
path                rmb       1               ; path number of the directory
D                   rmb       2               ; shellsort gap between compared entries
                    rmb       40              ; room for the stack

* the first memory request is small and the system rounds it up to
* whole pages of 256 bytes. At entry the stack is not here, so the
* program moves it below the buffer
stack               equ       .               ; top of our stack
Size                equ       .               ; initial data size without the directory buffer

* start of the directory buffer. The memory for it is requested once
* the size of the directory is known
buffer              equ       .               ; directory entries are read in from here

* module name, edition number and author credit
Name                equ       *               ; module name follows
                    fcs       /dirsort/       ; the module name
                    fcb       1               ; edition number
                    fcc       /Written by Robert Gault, 2005/ ; author credit kept in the module

* default directory name, used when no name is given
default             fcb       C$PERD,C$CR     ; name of the current directory

* starting gaps for the shellsort. Each row holds the largest number
* of entries it serves and the gap 2^INT(LN(N))-1, worked out in
* advance so that no logarithm is needed. The last row is beyond what
* memory allows but covers every count up to about 2000
Dtable              fdb       2,0             ; up to 2 entries start with a gap of 0
                    fdb       7,1             ; up to 7 entries start with a gap of 1
                    fdb       20,3            ; up to 20 entries start with a gap of 3
                    fdb       54,7            ; up to 54 entries start with a gap of 7
                    fdb       148,15          ; up to 148 entries start with a gap of 15
                    fdb       403,31          ; up to 403 entries start with a gap of 31
                    fdb       1096,63         ; up to 1096 entries start with a gap of 63
                    fdb       2980,127        ; up to 2980 entries start with a gap of 127
DTEnd               equ       *               ; end of the gap table

* program entry. X points at the parameters, D holds their length and
* U points at the data area. Sort the named directory, or the current
* one if no name is given
Start               equ       *               ; program entry point
                    stu       <DPptr          ; save the data area pointer
                    leas      stack,u         ; move the stack below the directory buffer
                    cmpd      #0              ; were any parameters given
                    beq       UseCurrentDir   ; branch if not to use the current directory
SkipSpaceLoop       lda       ,x+             ; get the next parameter character
                    cmpa      #C$SPAC         ; is it a space
                    beq       SkipSpaceLoop   ; skip it if so
                    cmpa      #C$CR           ; is it the end of the line
                    bne       GotName         ; branch if not as a name was given
UseCurrentDir       leax      default,pcr     ; use the current directory
                    bra       OpenDirectory   ; go and open it

                    ifne      HELP            ; when the built in help is wanted
GotName             cmpa      #'?             ; is it a question mark
                    lbeq      syntax          ; show the syntax if so
                    cmpa      #'-             ; is it an attempt at an option
                    lbeq      syntax          ; show the syntax if so
                    leax      -1,x            ; step back to the start of the name
                    else
GotName             leax      -1,x            ; step back to the start of the name
                    endc

* open the directory for this program alone and check its size. The
* first two entries, dot and dot dot, are never moved
OpenDirectory       lda       #DIR.+SHARE.+UPDAT. ; update a directory with no other users
                    os9       I$Open          ; open the directory
                    lbcs      error           ; branch if that failed
                    sta       <path           ; save the directory path number
                    ldb       #SS.Size        ; ask for the file size
                    os9       I$GetStt        ; get the directory size in X and U
                    cmpx      #0              ; does the size need more than 16 bits
                    lbne      Tlarge          ; branch if so as it is too big to sort
                    tfr       u,d             ; get the low word of the size
                    cmpd      #4*DIR.SZ       ; are there two entries beyond the first two
                    lblo      getreal         ; branch if not as there is nothing to sort
                    subd      #2*DIR.SZ       ; leave out the entries for dot and dot dot
                    std       <dirsize        ; save the number of bytes to sort
                    addd      #Size           ; add our own data in front of the buffer
                    os9       F$Mem           ; ask for memory to hold it all
                    lbcs      Tlarge          ; branch if there is not enough

* read every entry after the first two into the buffer
                    lda       <path           ; get the directory path number
                    ldx       #0              ; high word of the file position
                    ldu       #2*DIR.SZ       ; low word is just past dot and dot dot
                    os9       I$Seek          ; move to the first entry to sort
                    ldu       <DPptr          ; recover the data area pointer
                    ldy       <dirsize        ; number of bytes to sort
                    leax      buffer,u        ; point at the directory buffer
                    os9       I$Read          ; read all the entries to sort

* calculate the number of entries. Each takes 32 bytes, so any
* remainder would mean a corrupt directory and is ignored
                    ldx       #0              ; clear X although it is reloaded before use
                    ldd       <dirsize        ; get the number of bytes to sort
                    ifne      H6309           ; when built for the 6309
                    lsrd                      ; divide by 2
                    lsrd                      ; divide by 4
                    lsrd                      ; divide by 8
                    lsrd                      ; divide by 16
                    lsrd                      ; divide by 32 to give the number of entries
                    else
                    lsra                      ; divide the high byte by 2
                    rorb                      ; carry its low bit into the low byte
                    lsra                      ; divide by 4
                    rorb                      ; and the low byte with it
                    lsra                      ; divide by 8
                    rorb                      ; and the low byte with it
                    lsra                      ; divide by 16
                    rorb                      ; and the low byte with it
                    lsra                      ; divide by 32
                    rorb                      ; leaving the number of entries in D
                    endc
                    std       <count          ; save the number of entries

* find the first row of the gap table that covers the number of
* entries
                    leax      Dtable,pcr      ; point at the gap table
                    leay      DTEnd,pcr       ; point past the end of the gap table
                    pshs      y               ; keep the end for the loop test
FindGapLoop         cmpd      ,x              ; does this row cover the number of entries
                    bls       GotGap          ; branch if so to use its gap
                    leax      4,x             ; move to the next row
                    cmpx      ,s              ; was that the last row
                    bne       FindGapLoop     ; loop if not
                    leas      2,s             ; drop the end of table pointer
                    lbra      Tlarge          ; report a directory too large to sort

GotGap              leas      2,s             ; drop the end of table pointer
                    ldd       2,x             ; get the starting gap from the row
                    std       <D              ; save it as the current gap

* shellsort with a gap that is halved after each pass, ending after
* the pass with a gap of 1. Names in a directory are unique, so
* testing for lower is as good as testing for lower or equal
GapPassLoop         ldd       #1              ; start the pass at the first entry
                    std       <i              ; save it as i
                    ldd       <count          ; get the number of entries
                    subd      <D              ; the last i has a partner one gap further on
                    std       <NminusD        ; save it as the end of the pass

* compare entry i with its partner one gap further on, for i from 1 to
* the number of entries less the gap
NextPairLoop        ldd       <i              ; get i
                    addd      <D              ; add the gap to index its partner
                    lbsr      point           ; get the address of the partner
                    stx       <entryID        ; save the partner address
                    tfr       x,y             ; compare it as the second entry
                    ldd       <i              ; get i
                    lbsr      point           ; get the address of entry i
                    stx       <entryI         ; save the address of entry i
                    lbsr      compare         ; is entry i below its partner
                    bcs       NextPair        ; branch if so as the pair is in order

* the pair is out of order. Hold the partner, move entry i into its
* slot, and drop the held entry into slot i if nothing lies one gap
* further back
                    ldx       <entryID        ; point at the partner
                    leay      Tx,u            ; point at the holding entry
                    lbsr      movexy          ; hold the partner while entries move
                    ldx       <entryI         ; point at entry i
                    ldy       <entryID        ; point at the partner slot
                    bsr       movexy          ; move entry i up one gap
                    ldd       <i              ; get i
                    cmpd      <D              ; is there an entry one gap further back
                    bhi       LookBack        ; branch if so to look further back
                    ldy       <entryI         ; point at the slot entry i has left
                    leax      Tx,u            ; point at the held entry
                    bsr       movexy          ; put the held entry there
                    bra       NextPair        ; go on to the next i

* look back through the entries one gap at a time, moving each one up
* until the place for the held entry is found
LookBack            ldd       <i              ; get i
                    subd      <D              ; step back one gap
                    std       <j              ; save it as j
LookBackLoop        bsr       point           ; get the address of entry j
                    stx       <entryJ         ; save the address of entry j
                    tfr       x,y             ; compare it as the second entry
                    leax      Tx,u            ; point at the held entry
                    lbsr      compare         ; is the held entry below entry j
                    bcc       PlaceHeld       ; branch if not as its place is found
                    ldd       <j              ; get j
                    addd      <D              ; add the gap
                    bsr       point           ; get the address one gap above entry j
                    tfr       x,y             ; make it the destination
                    ldx       <entryJ         ; point at entry j
                    bsr       movexy          ; move entry j up one gap
                    ldd       <j              ; get j
                    subd      <D              ; step back one gap
                    std       <j              ; save the new j
                    cmpd      #1              ; is it still a valid index
                    bge       LookBackLoop    ; loop if so

* the slot one gap above j is free, so the held entry goes there
PlaceHeld           leay      Tx,u            ; point at the held entry
                    ldd       <j              ; get j
                    addd      <D              ; the free slot is one gap above it
                    bsr       point           ; get the address of the free slot
                    exg       x,y             ; make the slot the destination
                    bsr       movexy          ; put the held entry in its place

* step to the next i, and at the end of the pass halve the gap
NextPair            ldd       <i              ; get i
                    addd      #1              ; step to the next entry
                    std       <i              ; save the new i
                    cmpd      <NminusD        ; is the pass complete
                    bls       NextPairLoop    ; loop if not
                    ldd       <D              ; get the current gap
                    ifne      H6309           ; when built for the 6309
                    lsrd                      ; halve the gap
                    else
                    lsra                      ; halve the high byte of the gap
                    rorb                      ; and the low byte with it
                    endc
                    std       <D              ; save the new gap
                    cmpd      #1              ; is there still a gap to sort with
                    lbhs      GapPassLoop     ; make another pass if so

* write the sorted entries back over the old ones, just after dot and
* dot dot, and exit
                    lda       <path           ; get the directory path number
                    ldx       #0              ; high word of the file position
                    ldu       #2*DIR.SZ       ; low word is just past dot and dot dot
                    os9       I$Seek          ; move back to the first sorted entry
                    lda       <path           ; get the directory path number
                    ldu       <DPptr          ; recover the data area pointer
                    leax      buffer,u        ; point at the sorted entries
                    ldy       <dirsize        ; number of bytes sorted
                    os9       I$Write         ; write the entries back to the directory
                    clrb                      ; report no error
                    os9       F$Exit          ; exit and let the system close the path

                    ifne      H6309           ; when built for the 6309

* copy one directory entry. X points at the source and Y at the
* destination, and both end just past their entries. This version uses
* the 6309 block move and changes W
movexy              ldw       #DIR.SZ         ; size of a directory entry
                    tfm       x+,y+           ; copy the whole entry
                    rts                       ; return to the caller
                    else

* copy one directory entry. X points at the source and Y at the
* destination, and both end just past their entries. Changes D
movexy              ldb       #DIR.SZ/2       ; number of words in a directory entry
                    pshs      b               ; keep the count on the stack
CopyWordLoop        ldd       ,x++            ; get the next word of the source entry
                    std       ,y++            ; store it in the destination entry
                    dec       ,s              ; count the word
                    bne       CopyWordLoop    ; loop until the entry is copied
                    puls      b,pc            ; drop the count and return
                    endc

* convert the entry number in D, counted from 1, to the address of the
* entry in X. U must point at the data area. Changes D. Overflow is
* not tested because the directory size has already been checked
point               leax      buffer,u        ; point at the first entry
                    subd      #1              ; make the index count from zero
                    ifne      H6309           ; when built for the 6309
                    lsld                      ; multiply by 2
                    lsld                      ; multiply by 4
                    lsld                      ; multiply by 8
                    lsld                      ; multiply by 16
                    lsld                      ; multiply by 32 to give the offset
                    else
                    lslb                      ; multiply the low byte by 2
                    rola                      ; carry its high bit into the high byte
                    lslb                      ; multiply by 4
                    rola                      ; and the high byte with it
                    lslb                      ; multiply by 8
                    rola                      ; and the high byte with it
                    lslb                      ; multiply by 16
                    rola                      ; and the high byte with it
                    lslb                      ; multiply by 32
                    rola                      ; leaving the offset in D
                    endc
                    leax      d,x             ; add the offset to the buffer address
                    rts                       ; return with the address in X

* compare the names of two directory entries. X points at the first
* and Y at the second. Returns carry set if the first belongs before
* the second and clear otherwise. Deleted entries, which start with a
* zero byte, sort to the end. The last character of a name has its
* high bit set, and a name that is the start of another goes before
* it. Upper case sorts before lower case. Changes D, X and Y
compare             ldb       #DIR.FD-DIR.NM  ; length of the name field
                    pshs      b               ; keep the count on the stack
CompareCharLoop     ldb       ,y+             ; get the next character of the second name
                    lda       ,x+             ; get the next character of the first name
                    beq       FirstIsAfter    ; branch if the first entry is deleted
                    tstb                      ; is the second entry deleted
                    beq       FirstIsBefore   ; branch if so
                    tsta                      ; is this the last character of the first name
                    bmi       FirstEnds       ; branch if so
                    tstb                      ; is this the last character of the second name
                    bmi       SecondEnds      ; branch if so
                    pshs      b               ; put the second character where it can be compared
                    cmpa      ,s+             ; compare the characters and drop it
                    beq       CharsMatch      ; branch if they match to try the next pair
                    bra       CompareDone     ; return the result of the comparison

* the first name belongs after the second
FirstIsAfter        clra                      ; clear carry as the first name is not lower
                    bra       CompareDone     ; return the result

* the first name belongs before the second
FirstIsBefore       coma                      ; set carry as the first name goes first
                    bra       CompareDone     ; return the result

* compare the characters in A and B without their high bits. Returns
* the flags of the comparison
CompareStripped     anda      #$7f            ; strip the end of name bit from the first character
                    andb      #$7f            ; strip the end of name bit from the second character
                    pshs      b               ; put the second character where it can be compared
                    cmpa      ,s+             ; compare the characters and drop it
                    rts                       ; return with the flags set

* the first name ends here. If the characters match it is the shorter
* name or the same one
FirstEnds           bsr       CompareStripped ; compare without the end of name bits
                    beq       FirstIsBefore   ; branch if equal as the first name is no longer
                    bra       CompareDone     ; return the result of the comparison

* the second name ends here. If the characters match the first name is
* the longer one
SecondEnds          bsr       CompareStripped ; compare without the end of name bits
                    beq       FirstIsAfter    ; branch if equal as the first name is longer
                    bra       CompareDone     ; return the result of the comparison

* the characters match, so go on to the next pair while any of the
* name field is left
CharsMatch          dec       ,s              ; count the character
                    bne       CompareCharLoop ; loop until the name field is exhausted
                    clra                      ; treat names with no end mark as not lower
CompareDone         puls      b,pc            ; drop the count and return with carry intact

* any failure to open the directory ends here
error               leax      nodir,pcr       ; point at the open failure message
                    ldy       #endnd-nodir    ; length of the message

* show a message and exit. X points at the text and Y holds its
* length. The exit status is always zero
write               lda       #1              ; write to standard output
                    os9       I$Write         ; show the message
                    clrb                      ; report no error
                    os9       F$Exit          ; exit to the system

* message for a directory that cannot be opened
nodir               equ       *               ; open failure message
                    fcc       /Directory does not exist!/ ; shown when the directory cannot be opened
                    fcb       C$CR,C$LF       ; end the line
endnd               equ       *               ; end of the open failure message

* the directory is too big to sort or there is not enough memory for
* it
Tlarge              leax      big,pcr         ; point at the too large message
                    ldy       #endbig-big     ; length of the message
                    bra       write           ; show it and exit

* message for a directory that does not fit
big                 equ       *               ; too large message
                    fcc       /Either the directory is too large or there is insufficient / ; shown when the entries do not fit in memory
                    fcc       /memory./       ; rest of the message
                    fcb       C$CR,C$LF       ; end the line
endbig              equ       *               ; end of the too large message

* the directory has fewer than two entries to sort
getreal             leax      huh,pcr         ; point at the too few entries message
                    ldy       #endhuh-huh     ; length of the message
                    clr       ,-s             ; push a zero byte that is never used
                    bra       write           ; show it and exit

* message for a directory with nothing to sort
huh                 equ       *               ; too few entries message
                    fcc       /Get real! You can't sort less than 2 items./ ; shown when there is nothing to sort
                    fcb       C$CR,C$LF       ; end the line
endhuh              equ       *               ; end of the too few entries message

                    ifne      HELP            ; when the built in help is wanted

* show the built in help and exit
syntax              leax      usage,pcr       ; point at the help text
                    ldy       #enduse-usage   ; length of the help text
                    clr       ,-s             ; push a zero byte that is never used
                    lbra      write           ; show it and exit

* help text
usage               fcc       /USAGE: dirsort will sort any directory. If no directory/ ; what the command does
                    fcb       C$CR,C$LF       ; end the line
                    fcc       /       name is given, the current directory will be sorted./ ; what happens without a name
                    fcb       C$CR,C$LF       ; end the line
                    fcc       /EX:    dirsort    dirsort .    dirsort ../ ; examples of use
                    fcb       C$CR,C$LF       ; end the line
                    fcc       "       dirsort /dd/cmds" ; example with a full path name
                    fcb       C$CR,C$LF       ; end the line
enduse              equ       *               ; end of the help text
                    endc

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
