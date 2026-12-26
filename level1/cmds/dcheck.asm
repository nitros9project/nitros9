********************************************************************
* dcheck - Check Disk File Structure
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   4   ????/??/??
* From Tandy OS-9 Level One VR 02.00.00.
*
*   5   2002/07/21  Boisy G. Pitre
* Changed /D0 references to /DD.
*
*       2003/03/31  JB
* Completly disasembly to be more readable.
*
*   6   2008/05/24  Gene Hesketti ed 6
* Cleaning up the universal use of long branches when not required
*
*   7   2008/05/30  Gene heskett  ed 7
* Trying to add a few comments and an optimization or 2.
*	2008/05/31 Gene heskett adding comments

                    nam       dcheck
                    ttl       Check Disk File Structure

* Disassembled 03/03/27 00:00:24 by Disasm v1.5 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       $07

                    mod       eom,name,tylg,atrv,start,size ; module header
memtop              rmb       1               ; the argument count and later the top of data memory
argcopy             rmb       1               ; a copy of the argument count and later the low byte of the top
errno               rmb       2               ; the first argument pointer and later the last system error
arglist2            rmb       2               ; the second argument pointer
arglist3            rmb       2               ; the third argument pointer
filelist            rmb       2               ; the head of the list of open file structures
stdinptr            rmb       2               ; stdin which points at the file structure below
stdoutptr           rmb       2               ; the pointer to the standard output file structure
stderrptr           rmb       2               ; the pointer to the standard error file structure
stdinfile           rmb       6               ; the start of the standard input file structure
stdinflags          rmb       1               ; the standard input flags set to read and unbuffered
stdinpath           rmb       1               ; the standard input path number
stdinnext           rmb       3               ; the pointer to the next file structure and a spare byte
stdoutfile          rmb       6               ; the standard output file structure
stdoutflags         rmb       1               ; the standard output flags set to write and unbuffered
stdoutpath          rmb       1               ; the standard output path number
stdoutnext          rmb       2               ; the next file structure which is standard error
stdoutspare         rmb       1               ; the unused last byte of the structure
stderrfile          rmb       4               ; the start of the standard error file structure
stderrbuffer        rmb       2               ; the standard error buffer address
stderrflags         rmb       1               ; the standard error flags set to write and unbuffered
stderrpath          rmb       1               ; the standard error path number
stderrnext          rmb       2               ; the next file structure which is zero to end the list
                    rmb       1               ; a spare byte
libspare            rmb       204             ; unused and probably room for more file structures
statics             rmb       2693            ; the static data that Y points at then free memory and stack
size                equ       .               ; the size of the data area

* the static data, as offsets from Y
diskpath            equ       $0000           ; the path open on the whole disk
mappath             equ       $0002           ; the path of the work file for the rebuilt allocation map
dupmappath          equ       $0004           ; the path of the work file for questionable clusters
clustersize         equ       $0006           ; the number of sectors in a cluster
clustermask         equ       $0008           ; the cluster size less one
mapbytes            equ       $000A           ; the number of bytes in the allocation map
clustertotal        equ       $000C           ; the low word of the total sectors and then of the clusters
debugflag           equ       $000E           ; set by option d to show directories paths and marking
pathlistflag        equ       $0010           ; set by option p to print pathlists of questionable clusters
unusedflag          equ       $0012           ; set to list clusters in the map but in no file
savemapsflag        equ       $0014           ; set by option m to keep the work files
summaryflag         equ       $0016           ; set by option s to count only files and directories
dirdepth            equ       $0018           ; the number of directories nested at present
windowbase          equ       $001A           ; the first map sector in the window buffer of each map
mapptr              equ       $001E           ; the address of the current window buffer byte of each map
filecount           equ       $0022           ; the number of directory entries seen
dircount            equ       $0024           ; the number of directories entered
notinmapcount       equ       $0026           ; the number of clusters in files but not in the map
notinfilecount      equ       $0028           ; the number of clusters in the map but not in a file
dupcount            equ       $002A           ; the number of clusters allocated more than once
badfdcount          equ       $002C           ; the number of file descriptors with a bad segment
secondpass          equ       $002E           ; set during the second walk that prints pathlists
markingflag         equ       $0030           ; set while marking questionable clusters to stop recursion
mapsectors          equ       $0032           ; the number of whole sectors in the map
maptail             equ       $0034           ; the number of map bytes in the last part sector
pathsleft           equ       $0036           ; the number of directory paths that may still be opened
lsntext             equ       $0038           ; a sector number as hexadecimal text
endlsntext          equ       $0042           ; the end sector of a bad segment as hexadecimal text
totalsectors        equ       $004C           ; the three byte total number of sectors on the disk
volumename          equ       $004F           ; the volume name as a zero terminated string
mapname             equ       $0070           ; the pathlist of the allocation map work file
dupmapname          equ       $00AC           ; the pathlist of the questionable cluster work file
direntry            equ       $00E8           ; the current directory entry
pathnames           equ       $0108           ; pointers to the directory names that form the pathlist
currentname         equ       $0158           ; the name in the current entry as a zero terminated string
sectorbuf           equ       $0178           ; the buffer for sector zero file descriptors and map sectors
mapbuf              equ       $0278           ; the address of the allocation map window buffer
dupmapbuf           equ       $027A           ; the address of the questionable cluster window buffer
freebase            equ       $027C           ; the empty first block of the free memory list
freebasesize        equ       $027E           ; the size of that block which is always zero
freeptr             equ       $0280           ; where the next search for free memory starts

* check the allocation map of a disk against its files. in: D =
* argument count including the empty first one, second argument on the
* stack = argument pointer list. never returns, always ends in Exit
Main                pshs      b,a             ; save the argument count
                    leas      <-$22,s         ; make room for the working variables
                    clr       <$1F,s          ; build sector number zero for later
                    clrb                      ; zero for the other two bytes
                    stb       <$1E,s          ; middle byte of sector number zero
                    stb       <$1D,s          ; high byte of sector number zero
                    clrb                      ; zero for the counters and flags
                    clra                      ; in both bytes
                    std       <markingflag,y  ; not marking questionable clusters yet
                    std       <badfdcount,y   ; no bad file descriptors found
                    std       <dupcount,y     ; no clusters allocated twice
                    std       <notinfilecount,y ; no clusters missing from the files
                    std       <notinmapcount,y ; no clusters missing from the map
                    ldd       #$0001          ; flag value for on
                    std       <unusedflag,y   ; list unused clusters unless told not to
                    leax      >DefaultMapDir,pcr ; default directory for the work files
                    pshs      x               ; pass it as the source
                    leax      <mapname,y      ; point at the first work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Strcpy          ; start the first work file name
                    leas      $02,s           ; drop the argument
                    leax      >DefaultDupMapDir,pcr ; the same default directory again
                    pshs      x               ; pass it as the source
                    leax      >dupmapname,y   ; point at the second work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Strcpy          ; start the second work file name
                    leas      $02,s           ; drop the argument
NextArgLoop         ldd       <$22,s          ; get the count of arguments left
                    subd      #$0001          ; one fewer to look at
                    std       <$22,s          ; keep the new count
                    cmpd      #$0000          ; see if any are left
                    lble      ArgsDone        ; branch if there are none
                    ldx       <$26,s          ; get the argument list pointer
                    leax      $02,x           ; step to the next argument
                    stx       <$26,s          ; keep the new pointer
                    ldx       ,x              ; point at the text of the argument
                    ldb       ,x              ; get its first character
                    cmpb      #'-             ; see if it starts an option
                    lbne      ArgsDone        ; branch if not as it is the device name
                    ldd       [<$26,s]        ; get the address of the argument
                    addd      #$0001          ; step over the hyphen
                    std       ,s              ; keep it as the option pointer
OptionCharLoop      ldb       [,s]            ; get the next option character
                    beq       NextArgLoop     ; branch if this argument is finished
                    ldb       [,s]            ; get the option character again
                    clra                      ; make it 16 bits for the call
                    lbsr      ToLower         ; accept either case
                    stb       $02,s           ; keep the option letter
                    cmpb      #'b             ; is it the option to hide unused clusters
                    beq       OptHideUnused   ; branch if so
                    cmpb      #'d             ; is it the debug option
                    lbeq      OptDebug        ; branch if so
                    cmpb      #'m             ; is it the option to keep the work files
                    beq       OptSaveMaps     ; branch if so
                    cmpb      #'o             ; is it the option to show the usage text
                    beq       OptShowUsage    ; branch if so
                    cmpb      #'p             ; is it the option to print pathlists
                    beq       OptPathlists    ; branch if so
                    cmpb      #'s             ; is it the option for file counts only
                    beq       OptSummary      ; branch if so
                    cmpb      #'w             ; is it the option for the work directory
                    beq       OptWorkDir      ; branch if so
                    bra       OptIllegalErr   ; anything else is illegal

OptWorkDir          ldx       ,s              ; point at the option letter
                    ldb       $01,x           ; get the character after it
                    cmpb      #'=             ; an equals sign must follow
                    bne       OptWorkDirErr   ; branch if it does not
                    ldx       ,s              ; point at the option letter again
                    ldb       $02,x           ; get the first character of the pathlist
                    beq       OptWorkDirErr   ; branch if the pathlist is empty
                    ldd       ,s              ; get the option pointer
                    addd      #$0002          ; step over the letter and the equals sign
                    pshs      b,a             ; pass the pathlist as the source
                    leax      <mapname,y      ; point at the first work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Strcpy          ; put the first work file in that directory
                    leas      $02,s           ; drop the argument
                    ldd       ,s              ; get the option pointer again
                    addd      #$0002          ; step over the letter and the equals sign
                    pshs      b,a             ; pass the pathlist as the source
                    leax      >dupmapname,y   ; point at the second work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Strcpy          ; put the second work file there too
                    leas      $02,s           ; drop the argument
                    bra       NextOptionChar  ; go on to the next argument

OptWorkDirErr       leax      >NoWorkDirMsg,pcr ; say that a pathlist is needed
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $02,s           ; drop the argument
                    clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
                    bra       NextOptionChar  ; never reached as Exit does not return

OptSaveMaps         ldd       #$0001          ; flag value for on
                    std       <savemapsflag,y ; keep the work files at the end
                    bra       NextOptionChar  ; go on to the next option

OptHideUnused       clrb                      ; flag value for off
                    clra                      ; in both bytes
                    std       <unusedflag,y   ; do not list the unused clusters
                    bra       NextOptionChar  ; go on to the next option

OptSummary          ldd       #$0001          ; flag value for on
                    std       <summaryflag,y  ; only count files and directories
                    bra       NextOptionChar  ; go on to the next option

OptPathlists        ldd       #$0001          ; flag value for on
                    std       <pathlistflag,y ; print pathlists for questionable clusters
                    bra       NextOptionChar  ; go on to the next option

OptShowUsage        lbsr      PrintUsage      ; show how to use the command
                    clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
OptDebug            ldd       #$0001          ; flag value for on
                    std       debugflag,y     ; show each step of the work
                    bra       NextOptionChar  ; go on to the next option

OptIllegalErr       ldb       [,s]            ; get the character as it was typed
                    clra                      ; make it 16 bits
                    pshs      b,a             ; pass it for the message
                    leax      >BadOptionMsg,pcr ; say that the option is illegal
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $04,s           ; drop the arguments
                    clrb                      ; forget the arguments that are left
                    clra                      ; in both bytes
                    std       <$22,s          ; so the usage text is shown next
NextOptionChar      ldb       $02,s           ; get the option letter
                    cmpb      #'w             ; was it the work directory option
                    lbeq      NextArgLoop     ; branch if so as it used the whole argument
                    ldd       ,s              ; get the option pointer
                    addd      #$0001          ; step to the next character
                    std       ,s              ; keep the new pointer
                    lbra      OptionCharLoop  ; look at the next option

ArgsDone            ldd       <$22,s          ; get the count of arguments left
                    cmpd      #$0001          ; there must be only the device name
                    beq       CheckSummaryOpt ; branch if so
                    lbsr      PrintUsage      ; show how to use the command
                    clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
CheckSummaryOpt     ldd       <summaryflag,y  ; were only the file counts asked for
                    beq       CountPaths      ; branch if not
                    clrb                      ; flag value for off
                    clra                      ; in both bytes
                    std       debugflag,y     ; no debug output in that case
                    std       <savemapsflag,y ; no work files to keep
                    std       <pathlistflag,y ; no pathlists to print
CountPaths          ldd       #$000B          ; allow eleven directory paths
                    std       <pathsleft,y    ; keep the number that may be opened
                    ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       CountPathlistPath ; branch if so as there are no work files
                    ldd       <pathsleft,y    ; get the number of paths allowed
                    subd      #$0001          ; the first work file takes one
                    std       <pathsleft,y    ; keep the new number
CountPathlistPath   ldd       <pathlistflag,y ; are pathlists wanted
                    beq       CheckDeviceName ; branch if not as there is no second work file
                    ldd       <pathsleft,y    ; get the number of paths allowed
                    subd      #$0001          ; the second work file takes one
                    std       <pathsleft,y    ; keep the new number
CheckDeviceName     ldd       [<$26,s]        ; get the device name argument
                    lbsr      Strlen          ; measure it
                    cmpd      #$0000          ; see if it is empty
                    bne       AddLeadingSlash ; branch if there is a name
                    leax      >NoDeviceMsg,pcr ; say that no device was given
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $02,s           ; drop the argument
                    clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
AddLeadingSlash     clrb                      ; start both indexes at zero
                    clra                      ; in both bytes
                    std       <$19,s          ; where to store in the device name
                    std       <$17,s          ; where to read in the argument
                    ldd       [<$26,s]        ; get the device name argument
                    ldx       <$17,s          ; get the read index
                    ldb       d,x             ; get the first character
                    cmpb      #'/             ; does it start with a slash
                    beq       CopyDeviceLoop  ; branch if so
                    ldd       <$19,s          ; get the store index
                    addd      #$0001          ; step it on
                    std       <$19,s          ; keep the new store index
                    subd      #$0001          ; go back to the old one
                    leax      $03,s           ; point at the device name buffer
                    leax      d,x             ; point at the place to store
                    ldb       #'/             ; supply the missing slash
                    stb       ,x              ; put it in front of the name
CopyDeviceLoop      ldd       <$17,s          ; get the read index
                    addd      #$0001          ; step it on
                    std       <$17,s          ; keep the new read index
                    subd      #$0001          ; go back to the old one
                    ldx       [<$26,s]        ; point at the device name argument
                    ldb       d,x             ; get the next character
                    stb       $02,s           ; keep it for a moment
                    tstb                      ; see if it ends the name
                    beq       CheckAtSign     ; branch if so
                    ldd       <$19,s          ; get the store index
                    addd      #$0001          ; step it on
                    std       <$19,s          ; keep the new store index
                    subd      #$0001          ; go back to the old one
                    leax      $03,s           ; point at the device name buffer
                    leax      d,x             ; point at the place to store
                    ldb       $02,s           ; get the character back
                    stb       ,x              ; add it to the device name
                    bra       CopyDeviceLoop  ; copy the next character

CheckAtSign         ldd       <$19,s          ; get the length of the device name
                    leax      $02,s           ; point one byte before the name
                    ldb       d,x             ; get the last character of the name
                    cmpb      #'@             ; is it already an at sign
                    beq       EndDeviceName   ; branch if so
                    ldd       <$19,s          ; get the length of the device name
                    std       <$20,s          ; remember where the at sign goes
                    ldd       <$19,s          ; get the store index
                    addd      #$0001          ; step it on
                    std       <$19,s          ; keep the new store index
                    subd      #$0001          ; go back to the old one
                    leax      $03,s           ; point at the device name buffer
                    leax      d,x             ; point just past the name
                    ldb       #'@             ; an at sign opens the whole disk
                    stb       ,x              ; add it to the device name
EndDeviceName       ldd       <$19,s          ; get the store index
                    addd      #$0001          ; step it on
                    std       <$19,s          ; keep the new store index
                    subd      #$0001          ; go back to the old one
                    leax      $03,s           ; point at the device name buffer
                    leax      d,x             ; point just past the name
                    clr       ,x              ; end the string
                    ldd       #READ.          ; open for reading
                    pshs      b,a             ; pass the access mode
                    leax      $05,s           ; point at the device name
                    tfr       x,d             ; pass it in D
                    lbsr      Open            ; open the disk as one file
                    leas      $02,s           ; drop the argument
                    std       ,y              ; keep the path to the whole disk
                    cmpd      #$FFFF          ; see if the open failed
                    bne       ReadIdSector    ; branch if it worked
                    leax      $03,s           ; point at the device name
                    pshs      x               ; pass it for the message
                    leax      >OpenDeviceMsg,pcr ; say that it cannot be opened
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $04,s           ; drop the arguments
                    ldd       <errno          ; use the error code as the exit status
                    lbsr      Exit            ; close the files and leave
ReadIdSector        clrb                      ; zero for all three arguments
                    clra                      ; in both bytes
                    pshs      b,a             ; count from the start of the disk
                    pshs      b,a             ; low word of the position
                    pshs      b,a             ; high word of the position
                    ldd       ,y              ; get the path to the disk
                    lbsr      Lseek           ; go to the identification sector
                    leas      $06,s           ; drop the arguments
                    leax      >sectorbuf,y    ; point at the sector buffer
                    tfr       x,d             ; pass it in D
                    lbsr      ReadSector      ; read the identification sector
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.MAP+1,x      ; low byte of the allocation map size
                    clra                      ; make it 16 bits
                    pshs      b,a             ; save it for the sum
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.MAP,x        ; high byte of the allocation map size
                    clra                      ; make it 16 bits
                    tfr       b,a             ; move it to the high byte
                    clrb                      ; with nothing in the low byte
                    addd      ,s++            ; join the two bytes
                    std       mapbytes,y      ; keep the size of the map in bytes
                    ldd       mapbytes,y      ; get the size of the map
                    tfr       a,b             ; divide it by 256
                    clra                      ; as a 16 bit number
                    std       <mapsectors,y   ; keep the count of whole map sectors
                    ldd       mapbytes,y      ; get the size of the map
                    anda      #$00            ; drop the whole sectors
                    andb      #$FF            ; keep only the bytes left over
                    std       <maptail,y      ; bytes in the last part sector of the map
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.BIT+1,x      ; low byte of the cluster size
                    clra                      ; make it 16 bits
                    pshs      b,a             ; save it for the sum
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.BIT,x        ; high byte of the cluster size
                    clra                      ; make it 16 bits
                    tfr       b,a             ; move it to the high byte
                    clrb                      ; with nothing in the low byte
                    addd      ,s++            ; join the two bytes
                    std       clustersize,y   ; keep the sectors per cluster
                    ldd       clustersize,y   ; get the sectors per cluster
                    addd      #$FFFF          ; take away one to make a mask
                    std       clustermask,y   ; keep the mask for a sector within a cluster
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.TOT+2,x      ; low byte of the total sectors
                    clra                      ; make it 16 bits
                    pshs      b,a             ; save it for the sum
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.TOT+1,x      ; middle byte of the total sectors
                    clra                      ; make it 16 bits
                    tfr       b,a             ; move it to the high byte
                    clrb                      ; with nothing in the low byte
                    addd      ,s++            ; join the two bytes
                    std       clustertotal,y  ; keep the low 16 bits of the total
                    ldd       clustertotal,y  ; get the total sectors again
                    pshs      b,a             ; pass it as the dividend
                    ldd       clustersize,y   ; divide by the sectors per cluster
                    lbsr      DivideUnsigned  ; work out the number of clusters
                    std       clustertotal,y  ; keep the number of clusters
                    leax      >sectorbuf,y    ; point at the identification sector
                    tfr       x,d             ; move the address to D for the sum
                    addd      #DD.NAM         ; step to the volume name
                    pshs      b,a             ; pass it as the source
                    leax      <volumename,y   ; point at the volume name buffer
                    tfr       x,d             ; pass it in D
                    lbsr      Strhcpy         ; copy the name and end it with a zero
                    leas      $02,s           ; drop the argument
                    clrb                      ; start with the first byte
                    clra                      ; in both bytes
                    std       <$17,s          ; set the byte index
CopyTotalLoop       ldd       <$17,s          ; get the byte index
                    cmpd      #$0002          ; there are three bytes to copy
                    bgt       CutAtSign       ; branch if all are copied
                    ldd       <$17,s          ; get the byte index
                    leax      <totalsectors,y ; point at the total sectors
                    leax      d,x             ; point at the byte to store
                    pshs      x               ; save its address
                    ldd       <$19,s          ; get the byte index
                    leax      >sectorbuf,y    ; the total is first in the sector
                    ldb       d,x             ; get one byte of it
                    stb       [,s++]          ; store it and drop the address
                    ldd       <$17,s          ; get the byte index
                    addd      #$0001          ; step to the next byte
                    std       <$17,s          ; keep the new index
                    bra       CopyTotalLoop   ; copy the next byte

CutAtSign           ldd       <$20,s          ; get the position of the at sign
                    leax      $03,s           ; point at the device name
                    leax      d,x             ; point at the at sign
                    clr       ,x              ; cut it off to leave the plain device name
                    ldd       <summaryflag,y  ; were only the file counts asked for
                    lbne      GoToRootDir     ; branch if so to skip the disk details
                    leax      $03,s           ; point at the device name
                    pshs      x               ; pass it for the message
                    leax      <volumename,y   ; point at the volume name
                    pshs      x               ; pass it for the message
                    leax      >VolumeMsg,pcr  ; text for the volume and the device
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show which disk is being checked
                    leas      $04,s           ; drop the arguments
                    ldd       mapbytes,y      ; get the size of the map
                    pshs      b,a             ; pass it for the message
                    leax      >MapSizeMsg,pcr ; text for the size of the map
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the size of the allocation map
                    leas      $02,s           ; drop the argument
                    ldd       clustersize,y   ; get the sectors per cluster
                    cmpd      #$0001          ; is it just one
                    bne       ManyPerCluster  ; branch if there are more
                    leax      >OneSectorMsg,pcr ; text for a single sector
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the cluster size
                    bra       ShowTotalSectors ; go on to the total sectors

ManyPerCluster      ldd       clustersize,y   ; get the sectors per cluster
                    pshs      b,a             ; pass it for the message
                    leax      >ClusterSizeMsg,pcr ; text for more than one sector
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the cluster size
                    leas      $02,s           ; drop the argument
ShowTotalSectors    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it as the destination
                    leax      <totalsectors,y ; point at the total sectors
                    tfr       x,d             ; pass it in D
                    lbsr      FormatLsn       ; turn the total into text
                    leas      $02,s           ; drop the argument
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it for the message
                    leax      >TotalSectorsMsg,pcr ; text for the total sectors
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the size of the disk
                    leas      $02,s           ; drop the argument
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it as the destination
                    leax      >sectorbuf,y    ; point at the identification sector
                    tfr       x,d             ; move the address to D for the sum
                    addd      #DD.DIR         ; step to the root directory sector number
                    lbsr      FormatLsn       ; turn that sector number into text
                    leas      $02,s           ; drop the argument
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it for the message
                    leax      >RootSectorMsg,pcr ; text for the root directory
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show where the root directory starts
                    leas      $02,s           ; drop the argument
GoToRootDir         leax      $03,s           ; point at the device name
                    tfr       x,d             ; pass it in D
                    lbsr      Chdir           ; move to the root directory of the disk
                    cmpd      #$FFFF          ; see if that failed
                    bne       GetMapBuffers   ; branch if it worked
                    leax      >RootChdirMsg,pcr ; say that the root directory is out of reach
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $02,s           ; drop the argument
                    ldd       <errno          ; use the error code as the exit status
                    lbsr      Exit            ; close the files and leave
GetMapBuffers       ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       CountSystemSectors ; branch if so as no maps are needed
                    ldd       #$1000          ; ask for a 4K window
                    lbsr      Malloc          ; get memory for the first map
                    std       >mapbuf,y       ; keep the address of the window
                    cmpd      #$0000          ; see if there was enough memory
                    beq       NoMapMemoryErr  ; branch if not
                    ldd       <pathlistflag,y ; are pathlists wanted
                    beq       OpenMapFiles    ; branch if not as one map is enough
                    ldd       #$1000          ; ask for another 4K window
                    lbsr      Malloc          ; get memory for the second map
                    std       >dupmapbuf,y    ; keep the address of the window
                    cmpd      #$0000          ; see if there was enough memory
                    bne       OpenMapFiles    ; branch if so
NoMapMemoryErr      ldd       #$0004          ; the size to report in kilobytes
                    pshs      b,a             ; pass it for the message
                    leax      >NoMemoryMsg,pcr ; say that there is not enough memory
                    pshs      x               ; pass the message
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; show the message
                    leas      $04,s           ; drop the arguments
                    clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
OpenMapFiles        clrb                      ; this is map zero
                    clra                      ; in both bytes
                    pshs      b,a             ; pass the map index
                    leax      mappath,y       ; where to keep the path to the work file
                    pshs      x               ; pass its address
                    leax      <mapname,y      ; point at the first work file name
                    pshs      x               ; pass it as the name to finish
                    ldd       >mapbuf,y       ; pass the window of the first map
                    lbsr      OpenWorkFile    ; create an empty work file for the map
                    leas      $06,s           ; drop the arguments
                    ldd       <pathlistflag,y ; are pathlists wanted
                    beq       CountSystemSectors ; branch if not as one map is enough
                    ldd       #$0001          ; this is map one
                    pshs      b,a             ; pass the map index
                    leax      dupmappath,y    ; where to keep the path to the work file
                    pshs      x               ; pass its address
                    leax      >dupmapname,y   ; point at the second work file name
                    pshs      x               ; pass it as the name to finish
                    ldd       >dupmapbuf,y    ; pass the window of the second map
                    lbsr      OpenWorkFile    ; create a work file for questionable clusters
                    leas      $06,s           ; drop the arguments
CountSystemSectors  leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.MAP,x        ; get the whole sectors in the map
                    clra                      ; make it 16 bits
                    addd      #$0002          ; add this sector and the root descriptor
                    std       <$1B,s          ; start the count of system sectors
                    leax      >sectorbuf,y    ; point at the identification sector
                    ldb       DD.MAP+1,x      ; does the map end in a part sector
                    beq       ReadRootSize    ; branch if not
                    ldd       <$1B,s          ; get the count of system sectors
                    addd      #$0001          ; add one for the part sector
                    std       <$1B,s          ; keep the new count
ReadRootSize        clrb                      ; zero for the seek mode
                    clra                      ; in both bytes
                    pshs      b,a             ; count from the start of the disk
                    ldd       #FD.SEG+FDSL.B  ; offset of the first segment size
                    pshs      b,a             ; pass the offset in the sector
                    leax      >sectorbuf,y    ; point at the identification sector
                    tfr       x,d             ; move the address to D for the sum
                    addd      #DD.DIR         ; step to the root directory sector number
                    pshs      b,a             ; pass the address of the sector number
                    ldd       ,y              ; get the path to the disk
                    lbsr      SeekSector      ; go to the size in the root descriptor
                    leas      $06,s           ; drop the arguments
                    ldd       #$0002          ; the size is two bytes long
                    pshs      b,a             ; pass the number of bytes
                    leax      <$19,s          ; point at the first segment size
                    pshs      x               ; pass it as the buffer
                    ldd       ,y              ; get the path to the disk
                    lbsr      Read            ; read the size of the root directory
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; see if the read failed
                    bne       AddRootSize     ; branch if it worked
                    ldd       <errno          ; use the error code as the exit status
                    lbsr      Exit            ; close the files and leave
AddRootSize         ldd       <$1B,s          ; get the count of system sectors
                    addd      <$17,s          ; add the first segment of the root directory
                    std       <$1B,s          ; keep the new count
                    ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       StartFirstPass  ; branch if so to stay quiet
                    ldd       <$1B,s          ; get the count of system sectors
                    pshs      b,a             ; pass it for the message
                    leax      >SystemSectorsMsg,pcr ; text for the system sectors
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show how many sectors the system uses
                    leas      $02,s           ; drop the argument
StartFirstPass      clrb                      ; flag value for off
                    clra                      ; in both bytes
                    std       <secondpass,y   ; this is the first pass
                    leax      $03,s           ; point at the device name
                    stx       >pathnames,y    ; make it the start of every pathlist
                    ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       WalkTree        ; branch if so as there is no map to build
                    ldd       <$1B,s          ; get the count of system sectors
                    pshs      b,a             ; pass the number of sectors
                    leax      <$1F,s          ; point at sector number zero
                    pshs      x               ; pass it as the first sector
                    clrb                      ; this is map zero
                    clra                      ; in both bytes
                    pshs      b,a             ; pass the map index
                    ldd       mappath,y       ; get the path to the first work file
                    pshs      b,a             ; pass the path
                    ldd       >mapbuf,y       ; pass the window of the first map
                    lbsr      MarkClusters    ; mark the system sectors as in use
                    leas      $08,s           ; drop the arguments
                    leax      >BuildingMapMsg,pcr ; text for building the map
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; say that the map is being built
WalkTree            leax      $03,s           ; point at the device name
                    tfr       x,d             ; pass it in D
                    lbsr      CheckDirectory  ; walk every directory on the disk
                    ldd       <summaryflag,y  ; were only the file counts asked for
                    lbne      ReportBadFds    ; branch if so as there is no map to compare
                    leax      >CheckingMapMsg,pcr ; text for checking the map
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; say that the map is being checked
                    lbsr      CompareMaps     ; compare the map on disk with the new one
                    ldd       <pathlistflag,y ; are pathlists wanted
                    beq       ReportCounts    ; branch if not
                    ldd       <dupcount,y     ; were any clusters allocated twice
                    bne       StartSecondPass ; branch if so
                    ldd       <notinmapcount,y ; were any clusters missing from the map
                    beq       ReportCounts    ; branch if not as nothing is questionable
StartSecondPass     ldd       #$0001          ; flag value for on
                    std       <secondpass,y   ; this is the second pass
                    leax      >PathlistsMsg,pcr ; heading for the pathlists
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the heading
                    leax      $03,s           ; point at the device name
                    tfr       x,d             ; pass it in D
                    lbsr      CheckDirectory  ; walk the disk again to print the pathlists
ReportCounts        leax      >SummaryLineMsg,pcr ; an empty line before the results
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show it
                    ldd       <dupcount,y     ; were any clusters allocated twice
                    beq       ReportNotInMap  ; branch if not
                    ldd       <dupcount,y     ; get the number of them
                    pshs      b,a             ; pass it for the message
                    leax      >DupCountMsg,pcr ; text for clusters allocated twice
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show how many there are
                    leas      $02,s           ; drop the argument
                    ldd       <dupcount,y     ; get the number again
                    cmpd      #$0001          ; is it just one
                    beq       EndDupLine      ; branch if so
                    leax      >DupPluralMsg,pcr ; plural ending
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; add it to the message
EndDupLine          leax      >DupEndMsg,pcr  ; end of the line
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; finish the message
ReportNotInMap      ldd       <notinmapcount,y ; were any clusters missing from the map
                    beq       ReportNotInFiles ; branch if not
                    ldd       <notinmapcount,y ; get the number of them
                    pshs      b,a             ; pass it for the message
                    leax      >NotInMapCountMsg,pcr ; text for the number of clusters
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show how many there are
                    leas      $02,s           ; drop the argument
                    ldd       <notinmapcount,y ; get the number again
                    cmpd      #$0001          ; is it just one
                    beq       EndNotInMapLine ; branch if so
                    leax      >NotInMapPluralMsg,pcr ; plural ending
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; add it to the message
EndNotInMapLine     leax      >NotInMapEndMsg,pcr ; say they are in a file but not in the map
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; finish the message
ReportNotInFiles    ldd       <notinfilecount,y ; were any clusters missing from the files
                    beq       ReportBadFds    ; branch if not
                    ldd       <notinfilecount,y ; get the number of them
                    pshs      b,a             ; pass it for the message
                    leax      >NotInFileCountMsg,pcr ; text for the number of clusters
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show how many there are
                    leas      $02,s           ; drop the argument
                    ldd       <notinfilecount,y ; get the number again
                    cmpd      #$0001          ; is it just one
                    beq       EndNotInFileLine ; branch if so
                    leax      >NotInFilePluralMsg,pcr ; plural ending
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; add it to the message
EndNotInFileLine    leax      >NotInFileEndMsg,pcr ; say they are in the map but not in a file
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; finish the message
ReportBadFds        ldd       <badfdcount,y   ; were any file descriptors bad
                    beq       ReportVerdict   ; branch if not
                    ldd       <badfdcount,y   ; get the number of them
                    pshs      b,a             ; pass it for the message
                    leax      >BadFdCountMsg,pcr ; text for bad file descriptors
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show how many there are
                    leas      $02,s           ; drop the argument
                    ldd       <badfdcount,y   ; get the number again
                    cmpd      #$0001          ; is it just one
                    beq       EndBadFdLine    ; branch if so
                    leax      >BadFdPluralMsg,pcr ; plural ending
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; add it to the message
EndBadFdLine        leax      >BadFdEndMsg,pcr ; end of the line
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; finish the message
ReportVerdict       ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       ReportDirs      ; branch if so as nothing was checked
                    leax      <volumename,y   ; point at the volume name
                    pshs      x               ; pass it for the message
                    leax      >VerdictMsg,pcr ; text for the state of the disk
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; start the verdict on the volume
                    leas      $02,s           ; drop the argument
                    ldd       <badfdcount,y   ; were any file descriptors bad
                    bne       NotIntact       ; branch if so
                    ldd       <dupcount,y     ; were any clusters allocated twice
                    bne       NotIntact       ; branch if so
                    ldd       <notinmapcount,y ; were any clusters missing from the map
                    beq       ShowIntact      ; branch if not as unused clusters do no harm
NotIntact           leax      >VerdictNotMsg,pcr ; the word for a damaged disk
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; say that the disk is not intact
ShowIntact          leax      >VerdictIntactMsg,pcr ; the end of the verdict
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; finish the verdict
ReportDirs          ldd       <dircount,y     ; get the number of directories
                    cmpd      #$0001          ; is it just one
                    bne       ManyDirs        ; branch if there are more
                    leax      >OneDirectoryMsg,pcr ; text for a single directory
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the number of directories
                    bra       ReportFiles     ; go on to the files

ManyDirs            ldd       <dircount,y     ; get the number of directories
                    pshs      b,a             ; pass it for the message
                    leax      >DirectoriesMsg,pcr ; text for more than one directory
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the number of directories
                    leas      $02,s           ; drop the argument
ReportFiles         ldd       <filecount,y    ; get the number of files
                    cmpd      #$0001          ; is it just one
                    bne       ManyFiles       ; branch if not
                    leax      >OneFileMsg,pcr ; text for a single file
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the number of files
                    bra       CloseWorkFiles  ; go on to close the work files

ManyFiles           ldd       <filecount,y    ; get the number of files
                    pshs      b,a             ; pass it for the message
                    leax      >FilesMsg,pcr   ; text for any other number of files
                    tfr       x,d             ; pass it in D
                    lbsr      Printf          ; show the number of files
                    leas      $02,s           ; drop the argument
CloseWorkFiles      ldd       <summaryflag,y  ; were only the file counts asked for
                    bne       ExitMain        ; branch if so as there are no work files
                    clrb                      ; zero for the byte in the sector
                    clra                      ; in both bytes
                    pshs      b,a             ; pass the byte number
                    ldd       #$FFFF          ; no sector so just write out the window
                    pshs      b,a             ; pass the map sector number
                    clrb                      ; this is map zero
                    clra                      ; in both bytes
                    pshs      b,a             ; pass the map index
                    ldd       mappath,y       ; get the path to the first work file
                    pshs      b,a             ; pass the path
                    ldd       >mapbuf,y       ; pass the window of the first map
                    lbsr      SeekMap         ; write the window to the work file
                    leas      $08,s           ; drop the arguments
                    ldd       mappath,y       ; get the path to the first work file
                    lbsr      Close           ; close it
                    ldd       <savemapsflag,y ; are the work files to be kept
                    bne       CloseDupMap     ; branch if so
                    leax      <mapname,y      ; point at the first work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Unlink          ; delete the first work file
CloseDupMap         ldd       <pathlistflag,y ; are pathlists wanted
                    beq       ExitMain        ; branch if not as there is no second file
                    clrb                      ; zero for the byte in the sector
                    clra                      ; in both bytes
                    pshs      b,a             ; pass the byte number
                    ldd       #$FFFF          ; no sector so just write out the window
                    pshs      b,a             ; pass the map sector number
                    ldd       #$0001          ; this is map one
                    pshs      b,a             ; pass the map index
                    ldd       dupmappath,y    ; get the path to the second work file
                    pshs      b,a             ; pass the path
                    ldd       >dupmapbuf,y    ; pass the window of the second map
                    lbsr      SeekMap         ; write the window to the work file
                    leas      $08,s           ; drop the arguments
                    ldd       dupmappath,y    ; get the path to the second work file
                    lbsr      Close           ; close it
                    ldd       <savemapsflag,y ; are the work files to be kept
                    bne       ExitMain        ; branch if so
                    leax      >dupmapname,y   ; point at the second work file name
                    tfr       x,d             ; pass it in D
                    lbsr      Unlink          ; delete the second work file
ExitMain            clrb                      ; exit with status zero
                    clra                      ; in both bytes
                    lbsr      Exit            ; close the files and leave
                    leas      <$24,s          ; never reached as Exit does not return
                    rts                       ; never reached either

* print the usage text on standard error; nothing goes in and nothing
* comes back
PrintUsage          leax      >UsageMsg,pcr   ; point at the main usage text
                    pshs      x               ; pass it as the format
                    ldd       <stderrptr      ; send it to standard error
                    lbsr      Fprintf         ; print it
                    leas      $02,s           ; drop the arguments
                    leax      >UsageSummaryMsg,pcr ; point at the last usage line
                    pshs      x               ; pass it as the format
                    ldd       <stderrptr      ; send it to standard error
                    lbsr      Fprintf         ; print it
                    leas      $02,s           ; drop the arguments
                    rts                       ; return to the option parser

* write a 24 bit sector number as a dollar sign and six hexadecimal
* digits; D points at the number and the destination string is on the
* stack
FormatLsn           pshs      b,a             ; save the pointer to the sector number
                    ldx       ,s              ; point at the sector number
                    ldb       $02,x           ; take its lowest byte
                    clra                      ; widen it to 16 bits
                    pshs      b,a             ; hold it while the middle byte is fetched
                    ldx       $02,s           ; point at the sector number again
                    ldb       $01,x           ; take its middle byte
                    clra                      ; widen it to 16 bits
                    tfr       b,a             ; move the middle byte to the high half
                    clrb                      ; leave the low half empty
                    addd      ,s++            ; add the lowest byte to make the low word
                    pshs      b,a             ; pass the low word for the last four digits
                    ldb       [<$02,s]        ; take the highest byte of the sector number
                    clra                      ; widen it to 16 bits
                    pshs      b,a             ; pass it for the first two digits
                    leax      >LsnFormat,pcr  ; point at the format for a sector number
                    pshs      x               ; pass the format
                    ldd       $0A,s           ; get the destination string
                    lbsr      Sprintf         ; write the sector number there as text
                    leas      $08,s           ; drop the arguments and the saved pointer
                    rts                       ; return with the text built

* read the next 256 bytes of the whole disk into the buffer at D;
* returns the byte count and exits with a message if the sector is
* short
ReadSector          pshs      b,a             ; save the buffer address
                    ldd       #$0100          ; ask for one whole sector
                    pshs      b,a             ; pass the byte count
                    ldd       $02,s           ; get the buffer address
                    pshs      b,a             ; pass the buffer
                    ldd       ,y              ; get the path to the whole disk
                    lbsr      Read            ; read the sector
                    leas      $04,s           ; drop the arguments
                    cmpd      #$0100          ; did the whole sector arrive
                    beq       SectorReadOK    ; branch if so
                    leax      >ReadErrorMsg,pcr ; point at the fatal read error message
                    pshs      x               ; pass it as the format
                    ldd       <stderrptr      ; send it to standard error
                    lbsr      Fprintf         ; print it
                    leas      $02,s           ; drop the arguments
                    ldd       <errno          ; get the error code from the read
                    lbsr      Exit            ; give up with that status
SectorReadOK        ldd       #$0100          ; return the number of bytes read
                    leas      $02,s           ; drop the saved buffer address
                    rts                       ; return to the caller

* walk the directory named at D and everything below it, counting
* entries, marking their clusters and checking their segments; calls
* itself for each subdirectory, leaves the parent as the current
* directory and exits on a fatal error
CheckDirectory      pshs      b,a             ; save the directory name
                    leas      <-$2A,s         ; make room for the working variables
                    ldd       <dirdepth,y     ; get the number of directories nested so far
                    cmpd      #$0027          ; is there room for another level
                    blt       EnterDirectory  ; branch if so
                    ldd       #$0027          ; get the nesting limit for the message
                    pshs      b,a             ; pass the limit
                    leax      >TooDeepMsg,pcr ; point at the nested too deep message
                    pshs      x               ; pass it as the format
                    ldd       <stderrptr      ; send it to standard error
                    lbsr      Fprintf         ; print it
                    leas      $04,s           ; drop the arguments
                    clrb                      ; use a status of zero
                    clra                      ; clear the high byte too
                    lbsr      Exit            ; give up on the check
EnterDirectory      ldd       <dirdepth,y     ; get the nesting depth
                    addd      #$0001          ; count this directory as one more level
                    std       <dirdepth,y     ; save the new depth
                    ldd       debugflag,y     ; is the debug option on
                    beq       CountDirectory  ; branch if not
                    ldd       #$0001          ; start the indent at level one
                    std       ,s              ; save the level counter
DebugIndentLoop     ldd       <dirdepth,y     ; get the nesting depth
                    addd      #$FFFF          ; the first level has no indent
                    cmpd      ,s              ; has the indent reached this depth
                    ble       ShowDirName     ; branch if so
                    leax      >IndentMsg,pcr  ; point at two spaces
                    tfr       x,d             ; pass them as the format
                    lbsr      Printf          ; print one step of the indent
                    ldd       ,s              ; get the level counter
                    addd      #$0001          ; move on to the next level
                    std       ,s              ; save the level counter
                    bra       DebugIndentLoop ; go back for the next step

ShowDirName         ldd       <$2A,s          ; get the directory name
                    pshs      b,a             ; pass the name
                    leax      >DirNameFormat,pcr ; point at the plain string format
                    tfr       x,d             ; pass the format
                    lbsr      Printf          ; print the directory name
                    leas      $02,s           ; drop the argument
CountDirectory      ldd       <secondpass,y   ; is this the second walk
                    bne       ChangeToDir     ; branch if so as it was counted before
                    ldd       <dircount,y     ; get the number of directories
                    addd      #$0001          ; count this one
                    std       <dircount,y     ; save the new count
ChangeToDir         ldd       <$2A,s          ; get the directory name
                    lbsr      Chdir           ; make it the current directory
                    cmpd      #$FFFF          ; did that fail
                    bne       OpenThisDir     ; branch if not
                    ldd       <$2A,s          ; get the directory name
                    pshs      b,a             ; pass the name
                    leax      >ChgDirErrorMsg,pcr ; point at the cannot change directory message
                    pshs      x               ; pass it as the format
                    ldd       <stderrptr      ; send it to standard error
                    lbsr      Fprintf         ; print it
                    leas      $04,s           ; drop the arguments
                    lbsr      PrintPathlist   ; show where in the tree it failed
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; give up with that status
OpenThisDir         lbsr      OpenCurrentDir  ; open the directory for reading
                    std       $04,s           ; save its path
                    ldd       <pathsleft,y    ; get the number of paths still allowed
                    subd      #$0001          ; use up one of them
                    std       <pathsleft,y    ; save what is left
                    ldd       #$0001          ; seek from the current position
                    pshs      b,a             ; pass the seek mode
                    ldd       #DIR.SZ*2       ; skip the entries for the parent and itself
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word is zero
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the high word of the offset
                    ldd       $0A,s           ; get the directory path
                    lbsr      Lseek           ; move past the first two entries
                    leas      $06,s           ; drop the arguments
NextEntryLoop       ldd       #DIR.SZ         ; ask for one directory entry
                    pshs      b,a             ; pass the byte count
                    leax      >direntry,y     ; point at the entry buffer
                    pshs      x               ; pass the buffer
                    ldd       $08,s           ; get the directory path
                    lbsr      Read            ; read the next entry
                    leas      $04,s           ; drop the arguments
                    std       ,s              ; save the result of the read
                    cmpd      #$FFFF          ; was it an error or the end of the directory
                    lbeq      EndOfDirectory  ; branch if so as this directory is done
                    ldb       >direntry,y     ; get the first character of the name
                    beq       NextEntryLoop   ; skip the entry if it is deleted
                    ldd       <filecount,y    ; get the number of files
                    addd      #$0001          ; count this entry
                    std       <filecount,y    ; save the new count
                    leax      >direntry,y     ; point at the name in the entry
                    pshs      x               ; pass it as the source
                    leax      >currentname,y  ; point at the buffer for the current name
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strhcpy         ; make a plain string of the name
                    leas      $02,s           ; drop the argument
                    ldd       debugflag,y     ; is the debug option on
                    beq       MarkDescriptor  ; branch if not
                    lbsr      PrintPathlist   ; show the pathlist of this entry
MarkDescriptor      ldd       <summaryflag,y  ; are only the counts wanted
                    bne       ReadDescriptor  ; branch if so as no maps are kept
                    ldd       <secondpass,y   ; get the number of this walk
                    cmpd      #$0001          ; is it the second walk
                    bne       MarkFirstWalk   ; branch if not
                    ldd       clustersize,y   ; the descriptor takes one cluster
                    pshs      b,a             ; pass the sector count
                    leax      >direntry,y     ; point at the directory entry
                    tfr       x,d             ; move the address for arithmetic
                    addd      #DIR.FD         ; step to its file descriptor sector number
                    pshs      b,a             ; pass the sector number
                    ldd       #$0001          ; choose the map of questionable clusters
                    pshs      b,a             ; pass the map index
                    ldd       dupmappath,y    ; get the path of that work file
                    pshs      b,a             ; pass the path
                    ldd       >dupmapbuf,y    ; get the window buffer of that map
                    lbsr      MarkClusters    ; look for the descriptor in that map
                    leas      $08,s           ; drop the arguments
                    bra       ReadDescriptor  ; go and read the descriptor

MarkFirstWalk       ldd       clustersize,y   ; the descriptor takes one cluster
                    pshs      b,a             ; pass the sector count
                    leax      >direntry,y     ; point at the directory entry
                    tfr       x,d             ; move the address for arithmetic
                    addd      #DIR.FD         ; step to its file descriptor sector number
                    pshs      b,a             ; pass the sector number
                    clrb                      ; choose the rebuilt allocation map
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the map index
                    ldd       mappath,y       ; get the path of that work file
                    pshs      b,a             ; pass the path
                    ldd       >mapbuf,y       ; get the window buffer of that map
                    lbsr      MarkClusters    ; mark the descriptor as allocated
                    leas      $08,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the result
                    lbne      NextEntryLoop   ; skip the entry if it lies outside the map
ReadDescriptor      clrb                      ; seek from the start of the disk
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the seek mode
                    clrb                      ; start at the first byte of the sector
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the byte offset
                    leax      >direntry,y     ; point at the directory entry
                    tfr       x,d             ; move the address for arithmetic
                    addd      #DIR.FD         ; step to its file descriptor sector number
                    pshs      b,a             ; pass the sector number
                    ldd       ,y              ; get the path to the whole disk
                    lbsr      SeekSector      ; move to the file descriptor
                    leas      $06,s           ; drop the arguments
                    leax      >sectorbuf,y    ; point at the sector buffer
                    tfr       x,d             ; pass the buffer
                    lbsr      ReadSector      ; read the file descriptor
                    leax      >sectorbuf,y    ; point at the file descriptor
                    tfr       x,d             ; pass the buffer
                    lbsr      CheckSegments   ; check its segments and mark them
                    std       -$02,s          ; set the flags from the result
                    lbeq      NextEntryLoop   ; go on to the next entry unless it is a good directory
                    leax      >direntry,y     ; point at the name in the entry
                    pshs      x               ; pass it as the source
                    leax      $08,s           ; point at the copy of the name for this level
                    tfr       x,d             ; pass it as the destination
                    lbsr      Strhcpy         ; make a plain string of the name
                    leas      $02,s           ; drop the argument
                    ldd       <dirdepth,y     ; get the nesting depth
                    lslb                      ; two bytes for each name pointer
                    rola                      ; carry into the high byte
                    leax      >pathnames,y    ; point at the names that form the pathlist
                    leax      d,x             ; step to the slot for the next level
                    leau      $06,s           ; point at the name of the directory to enter
                    stu       ,x              ; add it to the pathlist
                    ldd       <pathsleft,y    ; may another path be opened
                    bne       DescendPathOpen ; branch if so
                    leax      <$28,s          ; point at the low word of the position
                    pshs      x               ; pass its address
                    leax      <$28,s          ; point at the high word of the position
                    pshs      x               ; pass its address
                    ldd       $08,s           ; get the directory path
                    lbsr      GetPosition     ; remember the position in this directory
                    leas      $04,s           ; drop the arguments
                    ldd       $04,s           ; get the directory path
                    lbsr      Close           ; close it to free a path for the next level
                    ldd       <pathsleft,y    ; get the number of paths still allowed
                    addd      #$0001          ; give one back
                    std       <pathsleft,y    ; save the new number
                    leax      $06,s           ; point at the name of the directory to enter
                    tfr       x,d             ; pass the name
                    lbsr      CheckDirectory  ; check that directory
                    lbsr      OpenCurrentDir  ; open this directory again
                    std       $04,s           ; save its new path
                    clrb                      ; seek from the start of the directory
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the seek mode
                    ldd       <$2A,s          ; get the low word of the old position
                    pshs      b,a             ; pass the low word
                    ldd       <$2A,s          ; get the high word of the old position
                    pshs      b,a             ; pass the high word
                    ldd       $0A,s           ; get the directory path
                    lbsr      Lseek           ; go back to where reading stopped
                    leas      $06,s           ; drop the arguments
                    lbra      NextEntryLoop   ; go on to the next entry

DescendPathOpen     leax      $06,s           ; point at the name of the directory to enter
                    tfr       x,d             ; pass the name
                    lbsr      CheckDirectory  ; check that directory
                    lbra      NextEntryLoop   ; go on to the next entry

EndOfDirectory      ldd       $04,s           ; get the directory path
                    lbsr      Close           ; close the directory
                    cmpd      #$FFFF          ; did that fail
                    bne       DirClosed       ; branch if not
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; give up with that status
DirClosed           ldd       <pathsleft,y    ; get the number of paths still allowed
                    addd      #$0001          ; give one back
                    std       <pathsleft,y    ; save the new number
                    leax      >ParentDirName,pcr ; point at the name of the parent directory
                    tfr       x,d             ; pass the name
                    lbsr      Chdir           ; go back up to the parent
                    cmpd      #$FFFF          ; did that fail
                    bne       LeaveDirectory  ; branch if not
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; give up with that status
LeaveDirectory      ldd       <dirdepth,y     ; get the nesting depth
                    subd      #$0001          ; leave this level
                    std       <dirdepth,y     ; save the new depth
                    leas      <$2C,s          ; drop the working variables and the name
                    rts                       ; return to the level above

* check every segment of the file descriptor at D against the size of
* the disk, then mark its clusters in the map for this walk; returns
* nonzero only for a sound directory, so the caller knows to enter it
CheckSegments       pshs      b,a             ; save the address of the descriptor
                    leas      -$07,s          ; make room for the working variables
                    clrb                      ; no bad segment seen yet
                    clra                      ; clear the high byte too
                    std       $02,s           ; clear the bad segment flag
                    ldd       #FD.SEG         ; start at the first segment entry
                    std       ,s              ; save the offset of the entry
CheckSegLoop        ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.A+2       ; choose the low byte of the start sector
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    tstb                      ; is it zero
                    bne       CheckSegEntry   ; branch if not as the entry is in use
                    ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.A+1       ; choose the middle byte of the start sector
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    tstb                      ; is it zero
                    bne       CheckSegEntry   ; branch if not as the entry is in use
                    ldd       $07,s           ; get the address of the descriptor
                    ldx       ,s              ; get the offset of the entry
                    ldb       d,x             ; get the high byte of the start sector
                    lbeq      SegCheckDone    ; a start sector of zero ends the list
CheckSegEntry       ldd       ,s              ; get the offset of the entry
                    cmpd      #$0100          ; is it past the end of the descriptor
                    lbge      SegCheckDone    ; branch if so as all entries are done
                    ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.B+1       ; choose the low byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    pshs      b,a             ; hold it while the high byte is fetched
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset of the entry
                    ldx       #FDSL.B         ; choose the high byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    tfr       b,a             ; move it to the high half
                    clrb                      ; leave the low half empty
                    addd      ,s++            ; add the low byte to make the size
                    pshs      b,a             ; pass the segment size
                    leax      $06,s           ; point at the end sector number
                    pshs      x               ; pass it as the destination
                    ldd       $0B,s           ; get the address of the descriptor
                    addd      $04,s           ; add the offset to reach the start sector
                    lbsr      AddToLsn        ; work out where the segment ends
                    leas      $04,s           ; drop the arguments
                    leax      <totalsectors,y ; point at the number of sectors on the disk
                    pshs      x               ; pass it as the second number
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset to reach the start sector
                    lbsr      CompareLsns     ; compare the start with the disk size
                    leas      $02,s           ; drop the argument
                    cmpd      #$0000          ; is the start beyond the disk
                    bgt       BadSegment      ; branch if so as the segment is bad
                    leax      <totalsectors,y ; point at the number of sectors on the disk
                    pshs      x               ; pass it as the second number
                    leax      $06,s           ; point at the end sector number
                    tfr       x,d             ; pass it as the first number
                    lbsr      CompareLsns     ; compare the end with the disk size
                    leas      $02,s           ; drop the argument
                    cmpd      #$0000          ; is the end within the disk
                    ble       NextSegToCheck  ; branch if so as the segment is good
BadSegment          ldd       <secondpass,y   ; is this the second walk
                    bne       FlagBadSegment  ; branch if so as it was reported before
                    leax      <lsntext,y      ; point at the text buffer for the start sector
                    pshs      x               ; pass it as the destination
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset to reach the start sector
                    lbsr      FormatLsn       ; write the start sector as text
                    leas      $02,s           ; drop the argument
                    leax      <endlsntext,y   ; point at the text buffer for the end sector
                    pshs      x               ; pass it as the destination
                    leax      $06,s           ; point at the end sector number
                    tfr       x,d             ; pass the sector number
                    lbsr      FormatLsn       ; write the end sector as text
                    leas      $02,s           ; drop the argument
                    leax      <endlsntext,y   ; point at the end sector text
                    pshs      x               ; pass it as the second value
                    leax      <lsntext,y      ; point at the start sector text
                    pshs      x               ; pass it as the first value
                    leax      >BadSegmentMsg,pcr ; point at the bad segment message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; report the bad segment
                    leas      $04,s           ; drop the arguments
                    lbsr      PrintPathlist   ; show which file it belongs to
FlagBadSegment      ldd       #$FFFF          ; get a true value
                    std       $02,s           ; flag the descriptor as bad
                    bra       SegCheckDone    ; stop looking at the segments

NextSegToCheck      ldd       ,s              ; get the offset of the entry
                    addd      #FDSL.S         ; step to the next segment entry
                    std       ,s              ; save the new offset
                    lbra      CheckSegLoop    ; go back and check that one

SegCheckDone        ldd       $02,s           ; was a bad segment found
                    beq       MarkSegments    ; branch if not
                    ldd       <secondpass,y   ; is this the second walk
                    bne       BadDescriptor   ; branch if so as it was counted before
                    ldd       <badfdcount,y   ; get the number of bad descriptors
                    addd      #$0001          ; count this one
                    std       <badfdcount,y   ; save the new count
BadDescriptor       clrb                      ; say it is not a directory to enter
                    clra                      ; clear the high byte too
                    leas      $09,s           ; drop the working variables and the address
                    rts                       ; return to the caller

MarkSegments        ldd       <summaryflag,y  ; are only the counts wanted
                    lbne      SegMarkDone     ; branch if so as no maps are kept
                    ldd       #FD.SEG         ; start again at the first segment entry
                    std       ,s              ; save the offset of the entry
MarkSegLoop         ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.A+2       ; choose the low byte of the start sector
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    tstb                      ; is it zero
                    bne       MarkSegEntry    ; branch if not as the entry is in use
                    ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.A+1       ; choose the middle byte of the start sector
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    tstb                      ; is it zero
                    bne       MarkSegEntry    ; branch if not as the entry is in use
                    ldd       $07,s           ; get the address of the descriptor
                    ldx       ,s              ; get the offset of the entry
                    ldb       d,x             ; get the high byte of the start sector
                    lbeq      SegMarkDone     ; a start sector of zero ends the list
MarkSegEntry        ldd       ,s              ; get the offset of the entry
                    cmpd      #$0100          ; is it past the end of the descriptor
                    lbge      SegMarkDone     ; branch if so as all entries are done
                    ldd       <secondpass,y   ; is this the second walk
                    bne       MarkSecondWalk  ; branch if so to use the other map
                    ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.B+1       ; choose the low byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    pshs      b,a             ; hold it while the high byte is fetched
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset of the entry
                    ldx       #FDSL.B         ; choose the high byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    tfr       b,a             ; move it to the high half
                    clrb                      ; leave the low half empty
                    addd      ,s++            ; add the low byte to make the size
                    pshs      b,a             ; pass the segment size as the sector count
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset to reach the start sector
                    pshs      b,a             ; pass the start sector number
                    clrb                      ; choose the rebuilt allocation map
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass the map index
                    ldd       mappath,y       ; get the path of that work file
                    pshs      b,a             ; pass the path
                    ldd       >mapbuf,y       ; get the window buffer of that map
                    lbsr      MarkClusters    ; mark the segment as allocated
                    leas      $08,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the result
                    beq       NextSegToMark   ; branch if it lies inside the map
                    ldd       #$FFFF          ; get a true value
                    std       $02,s           ; flag the descriptor as bad
                    bra       NextSegToMark   ; go on to the next segment

MarkSecondWalk      ldd       $07,s           ; get the address of the descriptor
                    addd      ,s              ; add the offset of the entry
                    ldx       #FDSL.B+1       ; choose the low byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    pshs      b,a             ; hold it while the high byte is fetched
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset of the entry
                    ldx       #FDSL.B         ; choose the high byte of the segment size
                    leax      d,x             ; point at that byte
                    ldb       ,x              ; get the byte
                    clra                      ; widen it to 16 bits
                    tfr       b,a             ; move it to the high half
                    clrb                      ; leave the low half empty
                    addd      ,s++            ; add the low byte to make the size
                    pshs      b,a             ; pass the segment size as the sector count
                    ldd       $09,s           ; get the address of the descriptor
                    addd      $02,s           ; add the offset to reach the start sector
                    pshs      b,a             ; pass the start sector number
                    ldd       #$0001          ; choose the map of questionable clusters
                    pshs      b,a             ; pass the map index
                    ldd       dupmappath,y    ; get the path of that work file
                    pshs      b,a             ; pass the path
                    ldd       >dupmapbuf,y    ; get the window buffer of that map
                    bsr       MarkClusters    ; look for the segment in that map
                    leas      $08,s           ; drop the arguments
NextSegToMark       ldd       ,s              ; get the offset of the entry
                    addd      #FDSL.S         ; step to the next segment entry
                    std       ,s              ; save the new offset
                    lbra      MarkSegLoop     ; go back and mark that one

SegMarkDone         ldd       $02,s           ; was a segment outside the map
                    beq       TestDirectoryBit ; branch if not
                    clrb                      ; say it is not a directory to enter
                    clra                      ; clear the high byte too
                    leas      $09,s           ; drop the working variables and the address
                    rts                       ; return to the caller

TestDirectoryBit    ldb       [<$07,s]        ; get the attributes from the descriptor
                    andb      #DIR.           ; keep only the directory bit
                    subb      #$00            ; set the flags from that bit
                    beq       ReturnIsDir     ; branch if it is an ordinary file
                    ldb       #$01            ; say it is a directory
ReturnIsDir         clra                      ; widen the answer to 16 bits
                    leas      $09,s           ; drop the working variables and the address
                    rts                       ; return the answer

* copy a string whose last character has bit 7 set and end the copy
* with a zero byte. takes the destination in D and the source on the
* stack and returns nothing useful
Strhcpy             pshs      b,a             ; save the destination pointer
StrhcpyLoop         ldx       $04,s           ; get the source pointer
                    ldb       ,x+             ; fetch the next source character
                    stx       $04,s           ; save the advanced source pointer
                    ldx       ,s              ; get the destination pointer
                    stb       ,x+             ; store the character
                    stx       ,s              ; save the advanced destination pointer
                    cmpb      #$80            ; is this the last character with bit 7 set
                    bcs       StrhcpyLoop     ; branch if not
                    clr       [,s]            ; end the copy with a zero byte
                    ldd       ,s              ; get the address of that zero byte
                    subd      #$0001          ; step back to the last character
                    std       ,s              ; save the pointer to it
                    ldb       [,s]            ; fetch the last character
                    andb      #$7F            ; strip its end marker bit
                    stb       [,s]            ; put the plain character back
                    leas      $02,s           ; drop the destination pointer
                    rts                       ; return to the caller

* mark a run of sectors in a work map and report every cluster that is
* already marked. takes the window buffer in D then the work file
* path, the map index, a pointer to the 24 bit start sector and the
* sector count on the stack. returns zero or minus one if the run
* leaves the map. nothing is changed in the second pass
MarkClusters        pshs      b,a             ; save the window buffer address
                    leas      <-$1C,s         ; make room for the working variables
                    ldd       <$26,s          ; get the sector count
                    anda      clustermask,y   ; keep only the part below a whole cluster
                    andb      clustermask+1,y ; in the low byte as well
                    std       -$02,s          ; set the flags from the result
                    beq       CopyStartLsn    ; branch if the count is whole clusters
                    ldd       clustermask,y   ; one less than the sectors in a cluster
                    pshs      b,a             ; pass it as the number to add
                    leax      $0C,s           ; point at the start sector number
                    pshs      x               ; pass it as the destination
                    ldd       <$28,s          ; get the pointer to the sector number given
                    lbsr      AddToLsn        ; skip the rest of the cluster holding the descriptor
                    leas      $04,s           ; drop the arguments
                    ldd       <$26,s          ; get the sector count
                    subd      clustermask,y   ; leave out the sectors just skipped
                    std       <$26,s          ; save the count of whole clusters in sectors
                    bra       LocateStart     ; go and work out the map position

CopyStartLsn        clrb                      ; clear the low byte
                    clra                      ; and the high byte to add nothing
                    pshs      b,a             ; pass zero as the number to add
                    leax      $0C,s           ; point at the start sector number
                    pshs      x               ; pass it as the destination
                    ldd       <$28,s          ; get the pointer to the sector number given
                    lbsr      AddToLsn        ; copy it unchanged
                    leas      $04,s           ; drop the arguments
LocateStart         leax      ,s              ; point at the sector number text
                    pshs      x               ; pass it as the destination
                    leax      $0C,s           ; point at the start sector number
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FormatLsn       ; make its hexadecimal text
                    leas      $02,s           ; drop the argument
                    leax      <$11,s          ; point at the bit number
                    pshs      x               ; pass it for the result
                    leax      <$11,s          ; point at the byte number in the map sector
                    pshs      x               ; pass it for the result
                    leax      <$11,s          ; point at the map sector number
                    pshs      x               ; pass it for the result
                    ldd       clustersize,y   ; get the sectors per cluster
                    pshs      b,a             ; pass them for the division
                    leax      <$2E,s          ; point at the sector count
                    pshs      x               ; pass it to be turned into clusters
                    leax      <$14,s          ; point at the start sector number
                    tfr       x,d             ; pass it as the first argument
                    lbsr      LsnToBit        ; find the map position of the first cluster
                    leas      $0A,s           ; drop the arguments
                    ldd       debugflag,y     ; is the debug option on
                    beq       SeekFirstByte   ; branch if not
                    leax      ,s              ; point at the sector number text
                    pshs      x               ; pass it as the destination
                    leax      $0C,s           ; point at the start sector number
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FormatLsn       ; make its hexadecimal text again
                    leas      $02,s           ; drop the argument
                    ldd       <$26,s          ; get the cluster count
                    pshs      b,a             ; pass it to be shown
                    leax      $02,s           ; point at the sector number text
                    pshs      x               ; pass it to be shown
                    leax      >SetBitsMsg,pcr ; point at the start and count message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; show where marking starts
                    leas      $04,s           ; drop the arguments
                    ldd       <$11,s          ; get the bit number
                    pshs      b,a             ; pass it to be shown
                    ldd       <$11,s          ; get the byte number
                    pshs      b,a             ; pass it to be shown
                    ldd       <$11,s          ; get the map sector number
                    pshs      b,a             ; pass it to be shown
                    leax      >SetBitsPlaceMsg,pcr ; point at the sector byte and bit message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; show the map position
                    leas      $06,s           ; drop the arguments
SeekFirstByte       ldd       $0F,s           ; get the byte number in the map sector
                    pshs      b,a             ; pass it on
                    ldd       $0F,s           ; get the map sector number
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the map index
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the path of the work file
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the window buffer address
                    lbsr      SeekMap         ; bring that part of the map into the window
                    leas      $08,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the result
                    beq       MakeStartMask   ; branch if the position is inside the map
                    ldd       #$FFFF          ; return minus one for out of range
                    leas      <$1E,s          ; drop the working variables
                    rts                       ; return to the caller

MakeStartMask       ldd       #$0080          ; start with the mask for bit number zero
                    ldx       <$11,s          ; get the bit number of the first cluster
                    beq       SaveStartMask   ; branch if the mask is already right
StartMaskLoop       asra                      ; move the mask one bit to the right
                    rorb                      ; through the low byte
                    leax      -$01,x          ; count the bit
                    bne       StartMaskLoop   ; branch if there are more to pass
SaveStartMask       stb       <$1B,s          ; save the bit mask
                    ldb       <$1B,s          ; fetch the mask again
                    cmpb      #$80            ; does the run start on a byte boundary
                    lbeq      MarkByteLoop    ; branch if so to mark whole bytes
MarkBitLoop         ldb       <$1B,s          ; fetch the bit mask
                    beq       LeadBitsDone    ; branch if this map byte is finished
                    ldd       <$26,s          ; get the clusters left
                    beq       LeadBitsDone    ; branch if there are none
                    ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    andb      <$1B,s          ; keep only the bit of this cluster
                    tstb                      ; is it already allocated
                    beq       SetOneBit       ; branch if not
                    ldd       #'1             ; report type for already allocated
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    andb      <$1D,s          ; keep only the bit of this cluster
                    clra                      ; make it a word
                    pshs      b,a             ; pass it as the bits to report
                    ldd       <$13,s          ; get the byte number in the map sector
                    pshs      b,a             ; pass it on
                    ldd       <$13,s          ; get the map sector number
                    lbsr      ReportClusters  ; report the cluster as previously allocated
                    leas      $06,s           ; drop the arguments
SetOneBit           ldd       <secondpass,y   ; is this the second pass
                    bne       NextMarkBit     ; branch if so as the map must not change
                    ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    leax      d,x             ; point at the entry for this map
                    pshs      x               ; save the address of the entry
                    ldd       <$24,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    orb       <$1D,s          ; add the bit of this cluster
                    ldx       [,s++]          ; get the address of the map byte
                    stb       ,x              ; mark the cluster as allocated
NextMarkBit         ldb       <$1B,s          ; fetch the bit mask
                    lda       #$01            ; one bit to shift
                    beq       SaveMarkMask    ; never taken as the count is one
MarkShiftLoop       lsrb                      ; move the mask to the next cluster
                    deca                      ; count the shift
                    bne       MarkShiftLoop   ; branch if there are more
SaveMarkMask        stb       <$1B,s          ; save the new mask
                    ldd       <$26,s          ; get the clusters left
                    subd      #$0001          ; one less to mark
                    std       <$26,s          ; save the count
                    addd      #$0001          ; restore the old count which is not used
                    bra       MarkBitLoop     ; go back for the next bit

LeadBitsDone        ldd       $0F,s           ; get the byte number in the map sector
                    addd      #$0001          ; move on to the next byte
                    std       $0F,s           ; save the byte number
                    ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    leax      d,x             ; point at the entry for this map
                    tfr       x,u             ; keep the address of the entry
                    ldd       ,u              ; get the pointer into the window
                    addd      #$0001          ; move it to the next map byte
                    std       ,u              ; save the pointer
MarkByteLoop        ldd       <$26,s          ; get the clusters left
                    cmpd      #$0008          ; are there enough to fill a map byte
                    lbcs      MarkTailBits    ; branch if not
                    ldd       $0F,s           ; get the byte number in the map sector
                    cmpd      #$00FF          ; is it still inside the sector
                    ble       MarkWholeByte   ; branch if so
                    clrb                      ; clear the low byte
                    clra                      ; and the high byte
                    std       $0F,s           ; start at the first byte of the next sector
                    ldd       $0F,s           ; get the byte number
                    pshs      b,a             ; pass it on
                    ldd       $0F,s           ; get the map sector number
                    addd      #$0001          ; move on to the next sector
                    std       $0F,s           ; save the sector number
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the map index
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the path of the work file
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the window buffer address
                    lbsr      SeekMap         ; bring the next map sector into the window
                    leas      $08,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the result
                    beq       MarkWholeByte   ; branch if the position is inside the map
                    ldd       #$FFFF          ; return minus one for out of range
                    leas      <$1E,s          ; drop the working variables
                    rts                       ; return to the caller

MarkWholeByte       ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    tstb                      ; are any of its eight clusters allocated
                    beq       SetWholeByte    ; branch if not
                    ldd       #'1             ; report type for already allocated
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    clra                      ; make it a word
                    pshs      b,a             ; pass it as the bits to report
                    ldd       <$13,s          ; get the byte number in the map sector
                    pshs      b,a             ; pass it on
                    ldd       <$13,s          ; get the map sector number
                    lbsr      ReportClusters  ; report the clusters as previously allocated
                    leas      $06,s           ; drop the arguments
SetWholeByte        ldd       <secondpass,y   ; is this the second pass
                    bne       NextMarkByte    ; branch if so as the map must not change
                    ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    leax      d,x             ; point at the entry for this map
                    ldb       #$FF            ; all eight bits set
                    stb       [,x]            ; mark the eight clusters as allocated
NextMarkByte        ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    leax      d,x             ; point at the entry for this map
                    tfr       x,u             ; keep the address of the entry
                    ldd       ,u              ; get the pointer into the window
                    addd      #$0001          ; move it to the next map byte
                    std       ,u              ; save the pointer
                    ldd       $0F,s           ; get the byte number in the map sector
                    addd      #$0001          ; move on to the next byte
                    std       $0F,s           ; save the byte number
                    ldd       <$26,s          ; get the clusters left
                    subd      #$0008          ; eight less to mark
                    std       <$26,s          ; save the count
                    lbra      MarkByteLoop    ; go back for the next whole byte

MarkTailBits        ldd       <$26,s          ; get the clusters left
                    lbeq      MarkDone        ; branch if there are none
                    ldd       #$0008          ; the bits in a map byte
                    subd      <$26,s          ; work out how many bits stay unused
                    pshs      b,a             ; save that as the shift count
                    ldd       #$00FF          ; start with a mask of all eight bits
                    ldx       ,s++            ; get the shift count back
                    beq       SaveTailMask    ; branch if there is nothing to shift
TailMaskLoop        lslb                      ; drop one cluster from the right of the mask
                    rola                      ; into the high byte
                    leax      -$01,x          ; count the shift
                    bne       TailMaskLoop    ; branch if there are more
SaveTailMask        stb       <$1B,s          ; save the mask for the last clusters
                    ldd       $0F,s           ; get the byte number in the map sector
                    cmpd      #$00FF          ; is it still inside the sector
                    ble       CheckTailBits   ; branch if so
                    clrb                      ; clear the low byte
                    clra                      ; and the high byte
                    std       $0F,s           ; start at the first byte of the next sector
                    ldd       $0F,s           ; get the byte number
                    pshs      b,a             ; pass it on
                    ldd       $0F,s           ; get the map sector number
                    addd      #$0001          ; move on to the next sector
                    std       $0F,s           ; save the sector number
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the map index
                    pshs      b,a             ; pass it on
                    ldd       <$26,s          ; get the path of the work file
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the window buffer address
                    lbsr      SeekMap         ; bring the next map sector into the window
                    leas      $08,s           ; drop the arguments
                    std       -$02,s          ; set the flags from the result
                    beq       CheckTailBits   ; branch if the position is inside the map
                    ldd       #$FFFF          ; return minus one for out of range
                    leas      <$1E,s          ; drop the working variables
                    rts                       ; return to the caller

CheckTailBits       ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    andb      <$1B,s          ; keep only the bits of the last clusters
                    tstb                      ; are any of them already allocated
                    beq       SetTailBits     ; branch if not
                    ldd       #'1             ; report type for already allocated
                    pshs      b,a             ; pass it on
                    ldd       <$24,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    andb      <$1D,s          ; keep only the bits of the last clusters
                    clra                      ; make them a word
                    pshs      b,a             ; pass them as the bits to report
                    ldd       <$13,s          ; get the byte number in the map sector
                    pshs      b,a             ; pass it on
                    ldd       <$13,s          ; get the map sector number
                    bsr       ReportClusters  ; report the clusters as previously allocated
                    leas      $06,s           ; drop the arguments
SetTailBits         ldd       <secondpass,y   ; is this the second pass
                    bne       MarkDone        ; branch if so as the map must not change
                    ldd       <$22,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    leax      d,x             ; point at the entry for this map
                    pshs      x               ; save the address of the entry
                    ldd       <$24,s          ; get the map index
                    lslb                      ; make it a word offset
                    rola                      ; in both bytes
                    leax      <mapptr,y       ; point at the table of map pointers
                    ldb       [d,x]           ; fetch the current map byte
                    orb       <$1D,s          ; add the bits of the last clusters
                    ldx       [,s++]          ; get the address of the map byte
                    stb       ,x              ; mark the clusters as allocated
MarkDone            clrb                      ; return zero for success
                    clra                      ; in both bytes
                    leas      <$1E,s          ; drop the working variables
                    rts                       ; return to the caller

* print and count each cluster whose bit is set in one map byte. takes
* the map sector in D then the byte number, the bits and the report
* type 1 2 or 3 as a character on the stack and returns nothing. with
* pathlists wanted it marks the cluster in the second map and in the
* second pass it prints the pathlist instead
ReportClusters      pshs      b,a             ; save the map sector number
                    leas      -$08,s          ; make room for the working variables
                    ldb       $0F,s           ; get the bits to report
                    stb       $04,s           ; keep them as the bits remaining
                    clrb                      ; clear the low byte
                    clra                      ; and the high byte
                    std       ,s              ; start at bit number zero
ReportBitLoop       ldb       $04,s           ; fetch the bits remaining
                    lbeq      ReportDone      ; branch if there are none left
                    ldb       $04,s           ; fetch the bits remaining
                    andb      #$80            ; keep only the leftmost bit
                    tstb                      ; is this cluster to be reported
                    lbeq      NextReportBit   ; branch if not
                    ldd       ,s              ; get the bit number
                    pshs      b,a             ; pass it on
                    ldd       $0E,s           ; get the byte number in the map sector
                    pshs      b,a             ; pass it on
                    ldd       $0C,s           ; get the map sector number
                    pshs      b,a             ; pass it on
                    ldd       clustersize,y   ; get the sectors per cluster
                    pshs      b,a             ; pass them on
                    leax      $0D,s           ; point at the sector number of the cluster
                    tfr       x,d             ; pass it for the result
                    lbsr      BitToLsn        ; turn the map position into a sector number
                    leas      $08,s           ; drop the arguments
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it as the destination
                    leax      $07,s           ; point at the sector number of the cluster
                    tfr       x,d             ; pass it as the first argument
                    lbsr      FormatLsn       ; make its hexadecimal text
                    leas      $02,s           ; drop the argument
                    ldd       <secondpass,y   ; is this the second pass
                    bne       ShowClusterPath ; branch if so to show the path
                    ldd       <$10,s          ; get the report type
                    cmpd      #'1             ; is it already allocated
                    bne       TryNotInMap     ; branch if not
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it to be shown
                    leax      >DupClusterMsg,pcr ; point at the previously allocated message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; report the cluster
                    leas      $02,s           ; drop the argument
                    ldd       <dupcount,y     ; get the count of previously allocated clusters
                    addd      #$0001          ; one more
                    std       <dupcount,y     ; save the count
                    bra       CheckPathlist   ; go and see if pathlists are wanted

TryNotInMap         ldd       <$10,s          ; get the report type
                    cmpd      #'2             ; is it in a file but not in the map
                    bne       TryNotInFile    ; branch if not
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it to be shown
                    leax      >NotInMapMsg,pcr ; point at the not in allocation map message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; report the cluster
                    leas      $02,s           ; drop the argument
                    ldd       <notinmapcount,y ; get the count of clusters missing from the map
                    addd      #$0001          ; one more
                    std       <notinmapcount,y ; save the count
                    bra       CheckPathlist   ; go and see if pathlists are wanted

TryNotInFile        ldd       <$10,s          ; get the report type
                    cmpd      #'3             ; is it in the map but not in a file
                    bne       CheckPathlist   ; branch if not
                    ldd       <unusedflag,y   ; are unused clusters to be listed
                    beq       CountNotInFile  ; branch if not and only count it
                    leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it to be shown
                    leax      >NotInFileMsg,pcr ; point at the not in file structure message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; report the cluster
                    leas      $02,s           ; drop the argument
CountNotInFile      ldd       <notinfilecount,y ; get the count of clusters missing from the files
                    addd      #$0001          ; one more
                    std       <notinfilecount,y ; save the count
                    bra       CheckPathlist   ; go and see if pathlists are wanted

ShowClusterPath     leax      <lsntext,y      ; point at the sector number text
                    pshs      x               ; pass it to be shown
                    leax      >ClusterPathMsg,pcr ; point at the cluster in path message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; show the cluster before its pathlist
                    leas      $02,s           ; drop the argument
CheckPathlist       ldd       <pathlistflag,y ; are pathlists wanted
                    beq       NextReportBit   ; branch if not
                    ldd       <secondpass,y   ; is this the second pass
                    bne       ShowPathlist    ; branch if so to print the pathlist
                    ldd       <markingflag,y  ; is the second map already being marked
                    bne       NextReportBit   ; branch if so to avoid endless recursion
                    ldd       #$0001          ; set the flag
                    std       <markingflag,y  ; note that the second map is being marked
                    ldd       clustersize,y   ; one cluster in sectors
                    pshs      b,a             ; pass it as the sector count
                    leax      $07,s           ; point at the sector number of the cluster
                    pshs      x               ; pass it on
                    ldd       #$0001          ; index of the questionable cluster map
                    pshs      b,a             ; pass it on
                    ldd       dupmappath,y    ; get the path of the second work file
                    pshs      b,a             ; pass it on
                    ldd       >dupmapbuf,y    ; get the window buffer of the second map
                    lbsr      MarkClusters    ; mark the cluster as questionable
                    leas      $08,s           ; drop the arguments
                    clrb                      ; clear the low byte
                    clra                      ; and the high byte
                    std       <markingflag,y  ; the second map is no longer being marked
                    bra       NextReportBit   ; go on to the next bit

ShowPathlist        lbsr      PrintPathlist   ; print the pathlist of the current file
NextReportBit       ldd       ,s              ; get the bit number
                    addd      #$0001          ; move on to the next bit
                    std       ,s              ; save the bit number
                    ldb       $04,s           ; fetch the bits remaining
                    lda       #$01            ; one bit to shift
                    beq       SaveReportBits  ; never taken as the count is one
ReportShiftLoop     lslb                      ; bring the next bit to the left
                    deca                      ; count the shift
                    bne       ReportShiftLoop ; branch if there are more
SaveReportBits      stb       $04,s           ; save the bits remaining
                    lbra      ReportBitLoop   ; go back for the next bit

ReportDone          leas      $0A,s           ; drop the working variables
                    rts                       ; return to the caller

* compare the allocation map on the disk with the rebuilt map byte by
* byte and report every cluster that is set in only one of them.
* nothing goes in and nothing comes out, the counts are kept by
* ReportClusters
CompareMaps         leas      -$0A,s          ; reserve room for the working values
                    clrb                      ; seek from the start of the disk
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the seek origin
                    ldd       #$0100          ; the allocation map starts at sector 1
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the high word of the offset
                    ldd       ,y              ; get the path to the whole disk
                    lbsr      Lseek           ; seek to the allocation map on the disk
                    leas      $06,s           ; drop the arguments
                    clrb                      ; start at the first byte of the sector
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the byte offset
                    clrb                      ; start at the first map sector
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the map sector
                    clrb                      ; use the rebuilt map which is number 0
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the map number
                    ldd       mappath,y       ; get the path to the rebuilt map
                    pshs      b,a             ; pass the work file path
                    ldd       >mapbuf,y       ; get the window buffer of the rebuilt map
                    lbsr      SeekMap         ; bring the start of the rebuilt map into the window
                    leas      $08,s           ; drop the arguments
                    leax      >sectorbuf,y    ; point at the sector buffer
                    tfr       x,d             ; pass it as the first argument
                    lbsr      ReadSector      ; read the first sector of the map on the disk
                    clrb                      ; start both offsets at zero
                    clra                      ; clear the high byte
                    std       $04,s           ; set the offset in the window
                    std       $06,s           ; set the offset in the sector buffer
                    clrb                      ; start at the first map byte
                    clra                      ; clear the high byte
                    std       ,s              ; set the map byte number
CompareByteLoop     ldd       ,s              ; get the map byte number
                    cmpd      mapbytes,y      ; compare it with the size of the allocation map
                    lbcc      CompareMapsDone ; branch if the whole map was compared
                    ldd       $06,s           ; get the offset in the sector buffer
                    leax      >sectorbuf,y    ; point at the sector buffer
                    ldb       d,x             ; get the map byte from the disk
                    eorb      [<mapptr,y]     ; find the bits that differ from the rebuilt map
                    stb       $08,s           ; save the differing bits
                    tstb                      ; check if there are any
                    lbeq      NextMapByte     ; branch if the two bytes are the same
                    ldd       ,s              ; get the map byte number
                    addd      #$0001          ; work out the number of the next byte
                    cmpd      mapbytes,y      ; check if this is the last map byte
                    bne       CheckOnlyInMap  ; branch if not
                    ldd       clustertotal,y  ; get the number of clusters on the disk
                    anda      #$00            ; only the low bits matter
                    andb      #$07            ; keep the number of clusters in the last byte
                    pshs      b,a             ; stack it for the subtraction
                    ldd       #$0008          ; a map byte holds eight clusters
                    subd      ,s++            ; get the number of unused bits in the last byte
                    pshs      b,a             ; stack it as the shift count
                    ldd       #$00FF          ; start with a mask of all bits
                    ldx       ,s++            ; get the shift count
                    beq       MaskLastByte    ; branch if there is nothing to shift
LastByteMaskLoop    lslb                      ; shift an unused bit out of the mask
                    rola                      ; carry it into the high byte
                    leax      -$01,x          ; count the shift
                    bne       LastByteMaskLoop ; loop until all unused bits are masked
MaskLastByte        pshs      b               ; stack the mask
                    ldb       $09,s           ; get the differing bits
                    andb      ,s+             ; ignore the bits beyond the last cluster
                    stb       $08,s           ; save the bits that still count
CheckOnlyInMap      ldd       $06,s           ; get the offset in the sector buffer
                    leax      >sectorbuf,y    ; point at the sector buffer
                    ldb       d,x             ; get the map byte from the disk
                    andb      $08,s           ; keep the bits set only in the map on the disk
                    stb       $09,s           ; save them as the bits to report
                    tstb                      ; check if there are any
                    beq       CheckOnlyInFiles ; branch if not
                    ldd       #'3             ; report them as in the map but not in the files
                    pshs      b,a             ; pass the report type
                    ldb       $0B,s           ; get the bits to report
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the bits
                    ldd       $08,s           ; get the offset in the window
                    pshs      b,a             ; pass it as the dividend
                    ldd       #$0100          ; divide by the size of a sector
                    lbsr      ModuloSigned    ; get the byte offset in its map sector
                    pshs      b,a             ; pass the byte offset
                    ldd       $0A,s           ; get the offset in the window
                    tfr       a,b             ; divide it by 256 for the sector in the window
                    sex                       ; extend it to 16 bits
                    addd      <windowbase,y   ; add the first map sector in the window
                    lbsr      ReportClusters  ; report each of these clusters
                    leas      $06,s           ; drop the arguments
CheckOnlyInFiles    ldb       $08,s           ; get the differing bits
                    andb      [<mapptr,y]     ; keep the bits set only in the rebuilt map
                    stb       $09,s           ; save them as the bits to report
                    tstb                      ; check if there are any
                    beq       NextMapByte     ; branch if not
                    ldd       #'2             ; report them as in the files but not in the map
                    pshs      b,a             ; pass the report type
                    ldb       $0B,s           ; get the bits to report
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the bits
                    ldd       $08,s           ; get the offset in the window
                    pshs      b,a             ; pass it as the dividend
                    ldd       #$0100          ; divide by the size of a sector
                    lbsr      ModuloSigned    ; get the byte offset in its map sector
                    pshs      b,a             ; pass the byte offset
                    ldd       $0A,s           ; get the offset in the window
                    tfr       a,b             ; divide it by 256 for the sector in the window
                    sex                       ; extend it to 16 bits
                    addd      <windowbase,y   ; add the first map sector in the window
                    lbsr      ReportClusters  ; report each of these clusters
                    leas      $06,s           ; drop the arguments
NextMapByte         ldd       <mapptr,y       ; get the pointer into the rebuilt map
                    addd      #$0001          ; step to the next byte
                    std       <mapptr,y       ; save the new pointer
                    ldd       $04,s           ; get the offset in the window
                    addd      #$0001          ; step to the next byte
                    std       $04,s           ; save the new offset
                    cmpd      #$1000          ; check for the end of the 4K window
                    blt       StepSectorByte  ; branch if still inside it
                    clrb                      ; go back to the start of the window
                    clra                      ; clear the high byte
                    std       $04,s           ; set the offset in the window
                    ldd       $04,s           ; the byte offset is zero as well
                    pshs      b,a             ; pass the byte offset
                    ldd       <windowbase,y   ; get the first map sector in the window
                    addd      #$0010          ; step to the next 16 sectors
                    pshs      b,a             ; pass the map sector
                    clrb                      ; use the rebuilt map which is number 0
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the map number
                    ldd       mappath,y       ; get the path to the rebuilt map
                    pshs      b,a             ; pass the work file path
                    ldd       >mapbuf,y       ; get the window buffer of the rebuilt map
                    lbsr      SeekMap         ; bring the next 4K of the rebuilt map into the window
                    leas      $08,s           ; drop the arguments
StepSectorByte      ldd       $06,s           ; get the offset in the sector buffer
                    addd      #$0001          ; step to the next byte
                    std       $06,s           ; save the new offset
                    cmpd      #$0100          ; check for the end of the sector
                    blt       StepMapByte     ; branch if still inside it
                    clrb                      ; go back to the start of the sector buffer
                    clra                      ; clear the high byte
                    std       $06,s           ; set the offset in the sector buffer
                    leax      >sectorbuf,y    ; point at the sector buffer
                    tfr       x,d             ; pass it as the first argument
                    lbsr      ReadSector      ; read the next sector of the map on the disk
StepMapByte         ldd       ,s              ; get the map byte number
                    addd      #$0001          ; step to the next byte
                    std       ,s              ; save the new number
                    lbra      CompareByteLoop ; go and compare the next byte

CompareMapsDone     leas      $0A,s           ; drop the working values
                    rts                       ; return to the caller

* append a unique work file name to the directory in the name buffer,
* create the file, fill it with zeros and start its window at map
* sector 0. D is the 4K window buffer, then the name buffer, the
* address for the path and the map number. exits on any error
OpenWorkFile        pshs      b,a             ; save the window buffer address
                    leas      <-$18,s         ; reserve room for the working values and the file name
                    ldd       <$20,s          ; get the map number
                    pshs      b,a             ; pass it for the end of the name
                    lbsr      Getpid          ; get the process number
                    pshs      b,a             ; pass it to make the name unique
                    leax      >WorkNameFormat,pcr ; point at the work file name format
                    pshs      x               ; pass the format
                    leax      $0A,s           ; point at the file name buffer
                    tfr       x,d             ; pass it as the destination
                    lbsr      Sprintf         ; build the work file name
                    leas      $06,s           ; drop the arguments
                    leax      $04,s           ; point at the work file name
                    pshs      x               ; pass it as the text to append
                    ldd       <$1E,s          ; get the buffer holding the work directory
                    lbsr      Strcat          ; append the file name to the directory
                    leas      $02,s           ; drop the argument
                    ldb       [<$1C,s]        ; get the first character of the pathlist
                    cmpb      #PDELIM         ; check for a full pathlist
                    bne       WorkFileErr     ; branch if it does not start with a slash
                    ldd       #UPDAT.         ; open for reading and writing
                    pshs      b,a             ; pass the access mode
                    ldd       <$1E,s          ; get the work file pathlist
                    lbsr      Creat           ; create the work file
                    leas      $02,s           ; drop the argument
                    std       [<$1E,s]        ; save the path for the caller
                    cmpd      #$FFFF          ; check for an error
                    bne       WorkFileCreated ; branch if the file was created
WorkFileErr         ldd       <$1C,s          ; get the work file pathlist
                    pshs      b,a             ; pass it for the message
                    leax      >OpenWorkFileMsg,pcr ; point at the cannot open work file message
                    pshs      x               ; pass the format
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; write the error message
                    leas      $04,s           ; drop the arguments
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
WorkFileCreated     clrb                      ; start at the first byte of the buffer
                    clra                      ; clear the high byte
                    std       ,s              ; set the buffer index
ClearWindowLoop     ldd       ,s              ; get the buffer index
                    cmpd      #$1000          ; check for the end of the 4K buffer
                    bge       CountMapBlocks  ; branch if all of it is clear
                    ldd       ,s              ; get the buffer index
                    addd      #$0001          ; step to the next byte
                    std       ,s              ; save the new index
                    subd      #$0001          ; get back the index before the step
                    ldx       <$18,s          ; get the window buffer address
                    leax      d,x             ; point at this byte of the buffer
                    clr       ,x              ; clear it
                    bra       ClearWindowLoop ; go and clear the next byte

CountMapBlocks      ldd       mapbytes,y      ; get the size of the allocation map
                    tfr       a,b             ; divide it by 256
                    clra                      ; clear the high byte
                    lsra                      ; divide by 2
                    rorb                      ; carry it into the low byte
                    lsra                      ; divide by 4
                    rorb                      ; carry it into the low byte
                    lsra                      ; divide by 8
                    rorb                      ; carry it into the low byte
                    lsra                      ; divide by 16
                    rorb                      ; carry it into the low byte
                    std       $02,s           ; save the number of whole 4K blocks
                    ldd       mapbytes,y      ; get the size of the allocation map
                    pshs      b,a             ; pass it as the dividend
                    ldd       #$1000          ; divide by the size of a block
                    lbsr      ModuloUnsigned  ; get the bytes left over
                    std       -$02,s          ; set the flags from the result
                    beq       ExtendWorkFile  ; branch if the map fills whole blocks
                    ldd       $02,s           ; get the number of blocks
                    addd      #$0001          ; add one for the part block
                    std       $02,s           ; save the number of blocks
ExtendWorkFile      clrb                      ; seek from the start of the file
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the seek origin
                    ldd       $04,s           ; get the number of blocks
                    lslb                      ; multiply it by 2
                    rola                      ; carry it into the high byte
                    lslb                      ; multiply it by 4
                    rola                      ; carry it into the high byte
                    lslb                      ; multiply it by 8
                    rola                      ; carry it into the high byte
                    lslb                      ; multiply it by 16 to count sectors
                    rola                      ; carry it into the high byte
                    tfr       b,a             ; multiply by 256 to count bytes
                    clrb                      ; clear the low byte
                    addd      #$FFFF          ; back up to the last byte of the file
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the high word of the offset
                    ldd       [<$24,s]        ; get the work file path
                    lbsr      Lseek           ; seek to the last byte of the file
                    leas      $06,s           ; drop the arguments
                    ldd       #$0001          ; write a single byte
                    pshs      b,a             ; pass the byte count
                    ldd       <$1A,s          ; get the cleared buffer
                    pshs      b,a             ; pass the buffer address
                    ldd       [<$22,s]        ; get the work file path
                    lbsr      Write           ; extend the file to its full size
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; check for an error
                    bne       ZeroWorkFile    ; branch if it was written
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
ZeroWorkFile        clrb                      ; seek from the start of the file
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the seek origin
                    clrb                      ; the low word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the high word of the offset
                    ldd       [<$24,s]        ; get the work file path
                    lbsr      Lseek           ; go back to the start of the file
                    leas      $06,s           ; drop the arguments
                    ldd       #$0001          ; start with the first block
                    std       ,s              ; set the block number
ZeroBlockLoop       ldd       ,s              ; get the block number
                    cmpd      $02,s           ; compare it with the number of blocks
                    bgt       ResetMapWindow  ; branch if all blocks are written
                    ldd       #$1000          ; write a whole 4K block
                    pshs      b,a             ; pass the byte count
                    ldd       <$1A,s          ; get the cleared buffer
                    pshs      b,a             ; pass the buffer address
                    ldd       [<$22,s]        ; get the work file path
                    lbsr      Write           ; write zeros to this block
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; check for an error
                    bne       NextZeroBlock   ; branch if it was written
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
NextZeroBlock       ldd       ,s              ; get the block number
                    addd      #$0001          ; step to the next block
                    std       ,s              ; save the new number
                    bra       ZeroBlockLoop   ; go and write the next block

ResetMapWindow      ldd       <$20,s          ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    leax      d,x             ; point at the entry for this map
                    clrb                      ; the window starts at map sector 0
                    clra                      ; clear the high byte
                    std       ,x              ; set the first sector in the window
                    ldd       <$20,s          ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <mapptr,y       ; point at the current byte pointers
                    leax      d,x             ; point at the entry for this map
                    ldd       <$18,s          ; get the window buffer address
                    std       ,x              ; start at the first byte of the window
                    leas      <$1A,s          ; drop the working values
                    rts                       ; return to the caller

* make the current byte pointer of a map point at a given map sector
* and byte, writing the 4K window back and reading another one when
* the sector is outside it. D is the window buffer, then the path, map
* number, map sector and byte offset. returns 0, or -1 if outside the
* map. sector -1 only writes the window back
SeekMap             pshs      b,a             ; save the window buffer address
                    ldd       $08,s           ; get the map sector wanted
                    cmpd      <mapsectors,y   ; compare it with the whole sectors in the map
                    blt       CheckMapWindow  ; branch if it is inside the map
                    ldd       $0A,s           ; get the byte offset wanted
                    cmpd      <maptail,y      ; compare it with the bytes in the last part sector
                    blt       CheckMapWindow  ; branch if it is accepted
                    ldd       <secondpass,y   ; check for the second walk
                    bne       SeekMapErr      ; branch if so as this was already reported
                    leax      >OutOfRangeMsg,pcr ; point at the segment out of range message
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; write the message
                    lbsr      PrintPathlist   ; followed by the pathlist of the file
SeekMapErr          ldd       #$FFFF          ; return an error
                    leas      $02,s           ; drop the buffer address
                    rts                       ; return to the caller

CheckMapWindow      ldd       $06,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    ldd       d,x             ; get the first map sector in the window
                    cmpd      $08,s           ; compare it with the sector wanted
                    bgt       MoveMapWindow   ; branch if the sector lies before the window
                    ldd       $06,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    ldd       d,x             ; get the first map sector in the window
                    addd      #$000F          ; work out the last sector in the window
                    cmpd      $08,s           ; compare it with the sector wanted
                    lbge      SetMapPointer   ; branch if the sector is in the window already
MoveMapWindow       clrb                      ; seek from the start of the file
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the seek origin
                    ldd       $08,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    ldd       d,x             ; get the first map sector in the window
                    tfr       b,a             ; multiply it by 256 for the file offset
                    clrb                      ; clear the low byte
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the high word of the offset
                    ldd       $0A,s           ; get the work file path
                    lbsr      Lseek           ; seek to where the window belongs
                    leas      $06,s           ; drop the arguments
                    ldd       #$1000          ; write the whole 4K window
                    pshs      b,a             ; pass the byte count
                    ldd       $02,s           ; get the window buffer address
                    pshs      b,a             ; pass the buffer address
                    ldd       $08,s           ; get the work file path
                    lbsr      Write           ; write the window back to the work file
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; check for an error
                    bne       SetWindowBase   ; branch if it was written
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
SetWindowBase       ldd       $06,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    leax      d,x             ; point at the entry for this map
                    pshs      x               ; save its address
                    ldd       $0A,s           ; get the map sector wanted
                    andb      #$F0            ; round it down to a multiple of 16
                    std       [,s++]          ; set the new first sector in the window
                    ldd       $08,s           ; get the map sector wanted
                    cmpd      #$FFFF          ; check for a request to flush only
                    beq       SetMapPointer   ; branch if so as nothing needs reading
                    clrb                      ; seek from the start of the file
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the seek origin
                    ldd       $08,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <windowbase,y   ; point at the first sector of each window
                    ldd       d,x             ; get the new first sector in the window
                    tfr       b,a             ; multiply it by 256 for the file offset
                    clrb                      ; clear the low byte
                    pshs      b,a             ; pass the low word of the offset
                    clrb                      ; the high word of the offset is zero
                    clra                      ; clear the high byte
                    pshs      b,a             ; pass the high word of the offset
                    ldd       $0A,s           ; get the work file path
                    lbsr      Lseek           ; seek to the new window
                    leas      $06,s           ; drop the arguments
                    ldd       #$1000          ; read a whole 4K window
                    pshs      b,a             ; pass the byte count
                    ldd       $02,s           ; get the window buffer address
                    pshs      b,a             ; pass the buffer address
                    ldd       $08,s           ; get the work file path
                    lbsr      Read            ; read the new window from the work file
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; check for an error
                    bne       SetMapPointer   ; branch if it was read
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
SetMapPointer       ldd       $06,s           ; get the map number
                    lslb                      ; two bytes for each map
                    rola                      ; carry it into the high byte
                    leax      <mapptr,y       ; point at the current byte pointers
                    leax      d,x             ; point at the entry for this map
                    pshs      x               ; save its address
                    ldd       $0A,s           ; get the map sector wanted
                    pshs      b,a             ; pass it as the dividend
                    ldd       #$0010          ; a window holds 16 sectors
                    lbsr      ModuloSigned    ; get the sector number in the window
                    tfr       b,a             ; multiply it by 256 for the offset in the window
                    clrb                      ; clear the low byte
                    addd      $02,s           ; add the window buffer address
                    addd      $0C,s           ; add the byte offset wanted
                    std       [,s++]          ; set the current byte pointer
                    clrb                      ; return zero for success
                    clra                      ; clear the high byte
                    leas      $02,s           ; drop the buffer address
                    rts                       ; return to the caller

* write the pathlist of the current directory entry to standard
* output, the directory names with a slash after each and then the
* entry name. nothing goes in and nothing comes out
PrintPathlist       leas      -$02,s          ; reserve room for the name index
                    clrb                      ; start with the device name
                    clra                      ; clear the high byte
                    std       ,s              ; set the name index
PathNameLoop        ldd       ,s              ; get the name index
                    cmpd      <dirdepth,y     ; compare it with the directory depth
                    bge       PrintLastName   ; branch if all directory names are written
                    ldd       ,s              ; get the name index
                    lslb                      ; two bytes for each pointer
                    rola                      ; carry it into the high byte
                    leax      >pathnames,y    ; point at the directory name pointers
                    ldd       d,x             ; get the pointer to this name
                    pshs      b,a             ; pass the directory name
                    leax      >PathPartFormat,pcr ; point at the name and slash format
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; write the name and a slash
                    leas      $02,s           ; drop the argument
                    ldd       ,s              ; get the name index
                    addd      #$0001          ; step to the next name
                    std       ,s              ; save the new index
                    bra       PathNameLoop    ; go and write the next name

PrintLastName       leax      >currentname,y  ; point at the name of the current entry
                    pshs      x               ; pass it for the output
                    leax      >PathEndFormat,pcr ; point at the name and new line format
                    tfr       x,d             ; pass it as the format
                    lbsr      Printf          ; write the name and end the line
                    leas      $04,s           ; drop the argument and the name index
                    rts                       ; return to the caller

* append one string to another. D is the destination, then the source.
* the result is not useful
Strcat              pshs      b,a             ; save the destination pointer
                    leas      -$04,s          ; reserve room that is never used
FindEndLoop         ldx       $04,s           ; get the destination pointer
                    ldb       ,x+             ; get the next character
                    stx       $04,s           ; save the advanced pointer
                    tstb                      ; check for the end of the string
                    bne       FindEndLoop     ; loop until the end is found
                    ldd       $04,s           ; get the pointer past the end
                    subd      #$0001          ; back up to the terminating zero
                    std       $04,s           ; start appending there
AppendLoop          ldb       [<$08,s]        ; get the next source character
                    ldx       $04,s           ; get the destination pointer
                    stb       ,x+             ; store the character
                    stx       $04,s           ; save the advanced destination pointer
                    ldx       $08,s           ; get the source pointer
                    ldb       ,x+             ; get the character that was just copied
                    stx       $08,s           ; save the advanced source pointer
                    tstb                      ; check for the end of the source
                    bne       AppendLoop      ; loop until the zero is copied
                    leas      $06,s           ; drop the pointer and the unused room
                    rts                       ; return to the caller

* open the current directory for reading. returns the path in D. on an
* error it reports the pathlist reached and exits
OpenCurrentDir      leas      -$02,s          ; reserve room for the path
                    ldd       #DIR.+READ.     ; open a directory for reading
                    pshs      b,a             ; pass the access mode
                    leax      >CurrentDirName,pcr ; point at the name of the current directory
                    tfr       x,d             ; pass it as the pathlist
                    lbsr      Open            ; open the current directory
                    leas      $02,s           ; drop the argument
                    std       ,s              ; save the path
                    cmpd      #$FFFF          ; check for an error
                    bne       CurrentDirOpened ; branch if it was opened
                    leax      >OpenDotMsg,pcr ; point at the cannot open directory message
                    pshs      x               ; pass the format
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; write the error message
                    leas      $02,s           ; drop the argument
                    leax      >PathlistIsMsg,pcr ; point at the pathlist heading
                    pshs      x               ; pass the format
                    ldd       <stderrptr      ; write to standard error
                    lbsr      Fprintf         ; write the heading
                    leas      $02,s           ; drop the argument
                    lbsr      PrintPathlist   ; followed by the pathlist reached so far
                    ldd       <errno          ; get the error code
                    lbsr      Exit            ; and exit with it
CurrentDirOpened    ldd       ,s              ; return the path
                    leas      $02,s           ; drop the saved path
                    rts                       ; return to the caller

* the messages

DefaultMapDir       fcc       "/DD"           ; default directory for the rebuilt map
                    fcb       0               ; end the string
DefaultDupMapDir    fcc       "/DD"           ; default directory for the questionable clusters map
                    fcb       0               ; end the string
NoWorkDirMsg        fcc       "dcheck: -w= requires pathlist argument" ; message for -w without a pathlist
                    fcb       C$LF,$00        ; end the line and the string
BadOptionMsg        fcc       "dcheck: illegal option '%c'" ; message for an unknown option letter
                    fcb       C$LF,$00        ; end the line and the string
NoDeviceMsg         fcc       "dcheck: no device specified" ; message for a missing device name
                    fcb       C$LF,$00        ; end the line and the string
OpenDeviceMsg       fcc       "dcheck: cannot open %s" ; message when the device cannot be opened
                    fcb       C$LF,$00        ; end the line and the string
VolumeMsg           fcc       "Volume - '%s' on device %s" ; volume name and device name
                    fcb       C$LF,$00        ; end the line and the string
MapSizeMsg          fcc       "$%04x bytes in allocation map" ; size of the allocation map
                    fcb       C$LF,$00        ; end the line and the string
OneSectorMsg        fcc       "1 sector per cluster" ; cluster size when it is one sector
                    fcb       C$LF,$00        ; end the line and the string
ClusterSizeMsg      fcc       "%d sectors per cluster" ; cluster size when it is larger
                    fcb       C$LF,$00        ; end the line and the string
TotalSectorsMsg     fcc       "%s total sectors on media" ; size of the disk
                    fcb       C$LF,$00        ; end the line and the string
RootSectorMsg       fcc       "Sector %s is start of root directory FD" ; where the root directory begins
                    fcb       C$LF,$00        ; end the line and the string
RootChdirMsg        fcc       "dcheck: cannot chd to root directory" ; message when the root directory cannot be entered
                    fcb       $00             ; end the string
NoMemoryMsg         fcc       "No memory available for bitmap buffer (%dK req.)" ; message when there is no room for the window buffers
                    fcb       C$LF,$00        ; end the line and the string
SystemSectorsMsg    fcc       "$%04x sectors used for id, allocation map and root directory" ; sectors at the start of the disk that are in use
                    fcb       C$LF,$00        ; end the line and the string
BuildingMapMsg      fcc       "Building allocation map work file..." ; progress message before walking the directories
                    fcb       C$LF,$00        ; end the line and the string
CheckingMapMsg      fcc       "Checking allocation map file..." ; progress message before comparing the maps
                    fcb       C$LF,$00        ; end the line and the string
PathlistsMsg        fcb       C$LF            ; leave a blank line before the pathlists heading
PathlistsText       fcc       "Pathlists for questionable clusters:" ; heading for the second walk
                    fcb       C$LF,$00        ; end the line and the string
SummaryLineMsg      fcb       C$LF,$00        ; blank line before the summary
DupCountMsg         fcc       "%d previously allocated clusters found" ; number of clusters allocated more than once
                    fcb       $00             ; end the string
DupPluralMsg        fcc       's'             ; plural ending when there is more than one
                    fcb       $00             ; end the string
DupEndMsg           fcb       C$LF,$00        ; end the line and the string
NotInMapCountMsg    fcc       "%d cluster"    ; number of clusters missing from the map
                    fcb       $00             ; end the string
NotInMapPluralMsg   fcb       's,$00          ; plural ending when there is more than one
NotInMapEndMsg      fcc       " in file structure but not in allocation map" ; rest of the line after the number of clusters
                    fcb       C$LF,$00        ; end the line and the string
NotInFileCountMsg   fcc       "%d cluster"    ; number of clusters missing from the files
                    fcb       $00             ; end the string
NotInFilePluralMsg  fcb       's,$00          ; plural ending when there is more than one
NotInFileEndMsg     fcc       " in allocation map but not in file structure" ; rest of the line after the number of clusters
NotInFileEndLine    fcb       C$LF,00         ; end the line and the string
BadFdCountMsg       fcc       "%d bad file descriptor sector" ; number of bad file descriptors
                    fcb       $00             ; end the string
BadFdPluralMsg      fcb       's,$00          ; plural ending when there is more than one
BadFdEndMsg         fcb       C$LF,$00        ; end the line and the string
VerdictMsg          fcb       C$LF            ; leave a blank line before the verdict
VerdictText         fcc       "'%s' file structure is " ; start of the verdict on the volume
                    fcb       0               ; end the string
VerdictNotMsg       fcc       "not "          ; added when faults were found
                    fcb       0               ; end the string
VerdictIntactMsg    fcc       "intact"        ; end of the verdict
                    fcb       C$LF,$00        ; end the line and the string
OneDirectoryMsg     fcc       "1 directory"   ; directory total when there is only the root
                    fcb       C$LF,$00        ; end the line and the string
DirectoriesMsg      fcc       "%d directories" ; directory total when there are more
                    fcb       C$LF,$00        ; end the line and the string
OneFileMsg          fcc       "1 file"        ; file total when there is one
                    fcb       C$LF,$00        ; end the line and the string
FilesMsg            fcc       "%d files"      ; file total otherwise
                    fcb       C$LF,$00        ; end the line and the string
UsageMsg            fcc       "Usage: dcheck [-opts] device_name " ; command line syntax
                    fcb       C$LF            ; next line
                    fcc       "  -w = pathlist to directory for work files" ; -w option
                    fcb       C$LF            ; next line
                    fcc       "  -p = print pathlists for questionable clusters" ; -p option
                    fcb       C$LF            ; next line
                    fcc       "  -m = save allocation map work files" ; -m option
                    fcb       C$LF            ; next line
                    fcc       "  -b = suppress listing of unused clusters" ; -b option
                    fcb       C$LF,$00        ; end the line and the string
UsageSummaryMsg     fcc       "  -s = display count of files and directories only" ; -s option
                    fcb       C$LF,$00        ; end the line and the string
LsnFormat           fcc       "$%02x%04x"     ; dollar sign and six hexadecimal digits
                    fcb       $00             ; end the string
ReadErrorMsg        fcc       "dcheck: fatal read error" ; message when a disk sector cannot be read
                    fcb       C$LF,$00        ; end the line and the string
TooDeepMsg          fcc       "dcheck: directories nested too deep (%d)" ; message when the directory limit is reached
                    fcb       C$LF,$00        ; end the line and the string
IndentMsg           fcb       C$SPAC,C$SPAC,$00 ; two spaces of indent for each directory level
DirNameFormat       fcc       "%s"            ; directory name when debugging
                    fcb       $00             ; end the string
ChgDirErrorMsg      fcc       "dcheck: cannot chgdir to '%s'" ; message when a directory cannot be entered
                    fcb       C$LF,$00        ; end the line and the string
ParentDirName       fcc       ".."            ; name of the parent directory
                    fcb       $00             ; end the string
BadSegmentMsg       fcc       "*** Bad FD segment (%s-%s) for file: " ; message for a segment beyond the end of the disk
                    fcb       $00             ; end the string
SetBitsMsg          fcc       "--> setbits: Start=%s Count=$%04x" ; debugging trace of the clusters to mark
                    fcb       $00             ; end the string
SetBitsPlaceMsg     fcc       " Sector=%02x Byte=%02x Bit=%1x <--" ; rest of the trace with the position in the map
                    fcb       C$LF,$00        ; end the line and the string
DupClusterMsg       fcc       "Cluster %s was previously allocated" ; report for a cluster allocated more than once
                    fcb       C$LF,$00        ; end the line and the string
NotInMapMsg         fcc       "Cluster %s in file structure but not in allocation map" ; report for a cluster missing from the map
                    fcb       C$LF,$00        ; end the line and the string
NotInFileMsg        fcc       "Cluster %s in allocation map but not in file structure" ; report for a cluster missing from the files
                    fcb       C$LF,$00        ; end the line and the string
ClusterPathMsg      fcc       "Cluster %s in path: " ; start of the pathlist report in the second walk
                    fcb       $00             ; end the string
WorkNameFormat      fcc       "/dcheck%02x%d" ; work file name with process number and map number
                    fcb       $00             ; end the string
OpenWorkFileMsg     fcc       "dcheck: cannot open workfile '%s'" ; message when a work file cannot be created
                    fcb       C$LF,$00        ; end the line and the string
OutOfRangeMsg       fcc       "*** Segment out of range in file: " ; message for clusters outside the allocation map
                    fcb       $00             ; end the string
PathPartFormat      fcc       "%s/"           ; directory name and a slash
                    fcb       $00             ; end the string
PathEndFormat       fcc       "%s"            ; last name of the pathlist
                    fcb       C$LF,$00        ; end the line and the string
CurrentDirName      fcb       C$PERD,$00      ; name of the current directory
OpenDotMsg          fcc       "dcheck: cannot open '.' directory" ; message when a directory cannot be opened
                    fcb       C$LF,$00        ; end the line and the string
PathlistIsMsg       fcc       "Pathlist is: " ; heading for the pathlist after an error
                    fcb       $00             ; end the string

* entry from F$Fork with X at the parameters and Y at the top of data
* memory and U and DP at the bottom. splits the parameter line into
* argv with an empty program name in front and clears the data area
* and sets up stdin stdout and stderr then calls Main and exits with
* its result
start               equ       *               ; entry point from F$Fork
                    clrb                      ; start the argument count at zero
                    stb       ,u++            ; clear it and point at the argument pointer list
rdarg               lda       ,x+             ; get the next parameter character
                    cmpa      #C$CR           ; end of the parameter line
                    beq       ArgsScanned     ; branch if so
                    bsr       IsSpace         ; is it a space or tab
                    beq       rdarg           ; skip it if so
                    leax      -$01,x          ; step back to the start of the argument
                    stx       ,u++            ; add its address to the pointer list
                    inc       <memtop         ; count one more argument
ScanArgLoop         lda       ,x+             ; get the next character of the argument
                    cmpa      #C$CR           ; end of the parameter line
                    beq       ArgsScanned     ; branch if so
                    bsr       IsSpace         ; does a space or tab end the argument
                    bne       ScanArgLoop     ; keep scanning if not
                    clr       -$01,x          ; end the argument with a null
                    bra       rdarg           ; look for the next one

ArgsScanned         clr       ,-x             ; end the last argument with a null
                    lda       <memtop         ; get the argument count
                    sta       <argcopy        ; keep a copy for the low byte of argc
                    clra                      ; make a null pointer
                    clrb                      ; both halves
                    pshs      b,a             ; it marks the end of argv
PushArgLoop         tst       <memtop         ; any arguments left to push
                    beq       ArgsPushed      ; branch if not
                    dec       <memtop         ; count this one off
                    ldd       ,--u            ; get the last pointer still in the list
                    pshs      b,a             ; push it so that argv ends up in order
                    bra       PushArgLoop     ; go back for the one before it

ArgsPushed          pshs      x               ; push an empty string as the program name
                    leax      ,s              ; argv starts here
                    pshs      x               ; pass it as the second argument of Main
                    leax      -$02,s          ; find the address the next push will use
                    pshs      x               ; keep it as the end of the area to clear
                    leax      ,u              ; start at the bottom of the pointer list
ClearDataLoop       clr       ,x+             ; clear one byte of the data area
                    cmpx      ,s              ; reached the stack yet
                    bcs       ClearDataLoop   ; loop back if not
                    puls      x               ; drop the end address
                    leau      -2,u            ; point back at the start of the data area
                    leax      <stdinfile,u    ; point at the FILE structure for standard input
                    stx       <stdinptr       ; make it stdin
                    stx       <filelist       ; and the first in the list of open files
                    leax      <stdoutfile,u   ; point at the FILE structure for standard output
                    stx       <stdoutptr      ; make it stdout
                    stx       <stdinnext      ; and the next in the list
                    leax      <stderrfile,u   ; point at the FILE structure for standard error
                    stx       <stderrptr      ; make it stderr
                    stx       <stdoutnext     ; and the last in the list
                    lda       #$05            ; flags for read and unbuffered
                    sta       <stdinflags     ; set them for standard input
                    lda       #$06            ; flags for write and unbuffered
                    sta       <stdoutflags    ; set them for standard output
                    sta       <stderrflags    ; and for standard error
                    clra                      ; path 0
                    sta       <stdinpath      ; is standard input
                    inca                      ; path 1
                    sta       <stdoutpath     ; is standard output
                    inca                      ; path 2
                    sta       <stderrpath     ; is standard error
                    ldd       ,u              ; get the argument count as 16 bits
                    addd      #$0001          ; count the program name too
                    sty       <memtop         ; remember the top of data memory
                    leay      >statics,u      ; point Y at the static data for good
                    lbsr      Main            ; run the program
                    bra       Exit            ; exit with whatever Main returned

* test the character in A for a space or tab. returns Z set if it is
* either. used only by the startup code
IsSpace             cmpa      #C$SPAC         ; is it a space
                    beq       IsSpaceDone     ; return with Z set if so
                    cmpa      #$09            ; is it a tab
IsSpaceDone         rts                       ; return with the answer in the Z flag

* close every open file and end the process with the status in D.
* never returns
Exit                pshs      b,a             ; save the exit status
CloseFilesLoop      ldd       <filelist       ; get the first open file
                    beq       FilesClosed     ; branch if none are left
                    ldd       <filelist       ; get the first open file
                    lbsr      Fclose          ; close it and take it off the list
                    bra       CloseFilesLoop  ; go back for the next

FilesClosed         ldd       ,s              ; get the exit status
                    lbsr      ExitProcess     ; end the process
                    leas      $02,s           ; drop the exit status
                    rts                       ; never reached

* format into the buffer at D. the format and then the values are on
* the stack
Sprintf             pshs      b,a             ; save the destination
                    leax      $06,s           ; point at the first value to print
                    pshs      x               ; pass it as the argument pointer
                    ldd       $06,s           ; get the format
                    pshs      b,a             ; pass it
                    ldd       $04,s           ; get the destination
                    bsr       Vsprintf        ; build the text there
                    leas      $04,s           ; drop the arguments
                    leas      $02,s           ; drop the destination
                    rts                       ; return to the caller

* format a line in a 256 byte stack buffer and write it to the FILE in
* D. the format and then the values are on the stack. returns the
* result of Fputs
Fprintf             pshs      b,a             ; save the FILE pointer
                    leas      >-$0100,s       ; make room for 256 characters of text
                    leax      >$0106,s        ; point at the first value to print
                    pshs      x               ; pass it as the argument pointer
                    ldd       >$0106,s        ; get the format
                    pshs      b,a             ; pass it
                    leax      $04,s           ; point at the text buffer
                    tfr       x,d             ; make it the destination
                    bsr       Vsprintf        ; build the text there
                    leas      $04,s           ; drop the arguments
                    ldd       >$0100,s        ; get the FILE pointer
                    pshs      b,a             ; pass it
                    leax      $02,s           ; point at the text buffer
                    tfr       x,d             ; make it the string to write
                    lbsr      Fputs           ; write the text to the file
                    leas      $02,s           ; drop the argument
                    leas      >$0102,s        ; drop the buffer and the FILE pointer
                    rts                       ; return with the result of Fputs

* the same as Fprintf but with the format in D and the output to
* stdout. returns the result of Puts
Printf              pshs      b,a             ; save the format
                    leas      >-$0100,s       ; make room for 256 characters of text
                    leax      >$0104,s        ; point at the first value to print
                    pshs      x               ; pass it as the argument pointer
                    ldd       >$0102,s        ; get the format
                    pshs      b,a             ; pass it
                    leax      $04,s           ; point at the text buffer
                    tfr       x,d             ; make it the destination
                    bsr       Vsprintf        ; build the text there
                    leas      $04,s           ; drop the arguments
                    leax      ,s              ; point at the text buffer
                    tfr       x,d             ; make it the string to write
                    lbsr      Puts            ; write the text to standard output
                    leas      >$0102,s        ; drop the buffer and the format
                    rts                       ; return with the result of Puts

* the formatter behind the printf routines. takes the output pointer
* in D with the format and the address of the first value on the
* stack. knows %d %u %x %o %c and %s with a minus sign and leading
* zero and width and precision. precision counts for strings only
Vsprintf            pshs      b,a             ; save the output pointer
                    leas      >-$010D,s       ; make room for the text buffer and variables
FormatLoop          ldx       >$0111,s        ; point at the next format character
                    ldb       ,x+             ; get it and step past it
                    stx       >$0111,s        ; save the advanced format pointer
                    stb       ,s              ; save the character
                    tstb                      ; is it the end of the format
                    lbeq      FormatDone      ; branch if so
                    ldb       ,s              ; get the character back
                    cmpb      #'%             ; does it start a conversion
                    beq       GotPercent      ; branch if so
                    ldd       >$010D,s        ; get the output pointer
                    addd      #$0001          ; step past the character
                    std       >$010D,s        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $02,s           ; get the character
                    stb       [,s++]          ; copy it to the output unchanged
                    bra       FormatLoop      ; go on with the format

GotPercent          leax      $0D,s           ; point at the text buffer
                    stx       $09,s           ; start the converted text there
                    ldd       #$0006          ; default precision is 6
                    std       $04,s           ; set it
                    clr       $07,s           ; assume right justified
                    ldb       #C$SPAC         ; pad with spaces
                    stb       $08,s           ; unless a zero says otherwise
                    clr       $06,s           ; no precision given yet
                    ldb       [>$0111,s]      ; get the character after the percent sign
                    cmpb      #'-             ; does it ask for left justified
                    bne       CheckFieldWidth ; branch if not
                    ldd       >$0111,s        ; get the format pointer
                    addd      #$0001          ; step past the minus sign
                    std       >$0111,s        ; save it advanced
                    ldb       #$01            ; true
                    stb       $07,s           ; remember to justify on the left
CheckFieldWidth     ldb       [>$0111,s]      ; get the next format character
                    clra                      ; make it 16 bits
                    lbsr      IsDigit         ; is it a digit
                    addd      #$0000          ; set the flags from the result
                    beq       NoFieldWidth    ; branch if no width is given
                    ldb       [>$0111,s]      ; get the digit again
                    cmpb      #'0             ; is it a leading zero
                    bne       ParseWidth      ; branch if not
                    ldb       #'0             ; pad with zeros
                    stb       $08,s           ; instead of spaces
ParseWidth          leax      >$0111,s        ; get the address of the format pointer
                    tfr       x,d             ; pass it so that the pointer moves on
                    lbsr      ParseNumber     ; read the width
                    std       $02,s           ; save it
                    bra       CheckPrecision  ; see about a precision

NoFieldWidth        clrb                      ; no width given
                    clra                      ; so make it zero
                    std       $02,s           ; save it
CheckPrecision      ldb       [>$0111,s]      ; get the next format character
                    cmpb      #'.             ; does a precision follow
                    bne       GetConversion   ; branch if not
                    ldd       >$0111,s        ; get the format pointer
                    addd      #$0001          ; step past the point
                    std       >$0111,s        ; save it advanced
                    leax      >$0111,s        ; get the address of the format pointer
                    tfr       x,d             ; pass it so that the pointer moves on
                    lbsr      ParseNumber     ; read the precision
                    std       $04,s           ; save it
                    ldb       #$01            ; true
                    stb       $06,s           ; remember that a precision was given
GetConversion       ldx       >$0111,s        ; point at the conversion letter
                    ldb       ,x+             ; get it and step past it
                    stx       >$0111,s        ; save the advanced format pointer
                    stb       ,s              ; save the letter
                    ldb       ,s              ; get it back
                    clra                      ; make it 16 bits
                    lbsr      ToLower         ; accept either case
                    cmpb      #'d             ; signed decimal
                    beq       ConvDecimal     ; branch if so
                    cmpb      #'u             ; unsigned decimal
                    beq       ConvUnsigned    ; branch if so
                    cmpb      #'x             ; hexadecimal
                    beq       ConvHex         ; branch if so
                    cmpb      #'o             ; octal
                    beq       ConvOctal       ; branch if so
                    cmpb      #'c             ; single character
                    beq       ConvChar        ; branch if so
                    cmpb      #'s             ; string
                    lbeq      ConvString      ; branch if so
                    lbra      ConvLiteral     ; anything else is copied as it is

* the d conversion
ConvDecimal         ldd       [>$0113,s]      ; get the value to print
                    cmpd      #$0000          ; is it negative
                    bge       ConvUnsigned    ; branch if not
                    ldd       $09,s           ; get the text pointer
                    addd      #$0001          ; step past the sign
                    std       $09,s           ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       #'-             ; minus sign
                    stb       [,s++]          ; put it in front of the digits
                    ldd       [>$0113,s]      ; get the value again
                    nega                      ; make it positive
                    negb                      ; in both bytes
                    sbca      #$00            ; with the borrow
                    std       [>$0113,s]      ; put it back for the unsigned conversion
                    ldd       $02,s           ; get the width
                    subd      #$0001          ; the sign takes up one place
                    std       $02,s           ; save what is left

* the u conversion
ConvUnsigned        ldb       #10             ; number base 10
                    stb       $01,s           ; save it
                    bra       ConvNumber      ; convert the number

* the x conversion
ConvHex             ldb       #16             ; number base 16
                    stb       $01,s           ; save it
                    bra       ConvNumber      ; convert the number

* the o conversion
ConvOctal           ldb       #8              ; number base 8
                    stb       $01,s           ; save it
ConvNumber          ldb       $01,s           ; get the number base
                    clra                      ; make it 16 bits
                    pshs      b,a             ; pass it
                    ldx       >$0115,s        ; point at the next value
                    ldd       ,x++            ; get it and step past it
                    stx       >$0115,s        ; save the advanced argument pointer
                    pshs      b,a             ; pass the value
                    leax      $0D,s           ; get the address of the text pointer
                    tfr       x,d             ; pass it so that the pointer moves on
                    lbsr      FormatNumber    ; write the digits into the text buffer
                    leas      $04,s           ; drop the arguments
                    clra                      ; make the digit count 16 bits
                    pshs      b,a             ; keep it for the subtraction
                    ldd       $04,s           ; get the width
                    subd      ,s++            ; less the digits written
                    std       $02,s           ; save how much padding is needed
                    bra       EmitField       ; send the field out

* the c conversion
ConvChar            ldd       $09,s           ; get the text pointer
                    addd      #$0001          ; step past the character
                    std       $09,s           ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldx       >$0115,s        ; point at the next value
                    ldd       ,x++            ; get it and step past it
                    stx       >$0115,s        ; save the advanced argument pointer
                    stb       [,s++]          ; put the character in the text buffer
                    ldd       $02,s           ; get the width
                    subd      #$0001          ; less one character
                    std       $02,s           ; save how much padding is needed
                    bra       EmitField       ; send the field out

* the s conversion
ConvString          ldb       $06,s           ; was a precision given
                    bne       GetStringArg    ; branch if so
                    ldd       #256            ; otherwise allow 256 characters
                    std       $04,s           ; as the most to copy
GetStringArg        ldx       >$0113,s        ; point at the next value
                    ldd       ,x++            ; get the string pointer and step past it
                    stx       >$0113,s        ; save the advanced argument pointer
                    std       $0B,s           ; save the string pointer
CopyStringLoop      ldb       [<$0B,s]        ; get the next character of the string
                    beq       EmitField       ; branch at the end of the string
                    ldd       $04,s           ; may more characters be copied
                    beq       EmitField       ; branch if not
                    ldd       $09,s           ; get the text pointer
                    addd      #$0001          ; step past the character
                    std       $09,s           ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldx       $0D,s           ; point at the string
                    ldb       ,x+             ; get the character and step past it
                    stx       $0D,s           ; save the advanced string pointer
                    stb       [,s++]          ; put the character in the text buffer
                    ldd       $04,s           ; get the characters still allowed
                    subd      #$0001          ; count this one off
                    std       $04,s           ; save the rest
                    ldd       $02,s           ; get the width
                    subd      #$0001          ; less one character
                    std       $02,s           ; save how much padding is needed
                    bra       CopyStringLoop  ; go back for the next character

EmitField           clr       [<$09,s]        ; end the converted text with a null
                    leax      $0D,s           ; point at the text buffer
                    stx       $09,s           ; go back to the start of the text
                    ldb       $07,s           ; is the field left justified
                    bne       CopyFieldLoop   ; skip the leading padding if so
LeadPadLoop         ldd       $02,s           ; get the padding still needed
                    subd      #$0001          ; count one off
                    std       $02,s           ; save the rest
                    addd      #$0001          ; get back the old count
                    cmpd      #$0000          ; was any padding needed
                    ble       CopyFieldLoop   ; branch if not
                    ldd       >$010D,s        ; get the output pointer
                    addd      #$0001          ; step past the padding
                    std       >$010D,s        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $0A,s           ; get the padding character
                    stb       [,s++]          ; send it to the output
                    bra       LeadPadLoop     ; go back for more padding

CopyFieldLoop       ldx       $09,s           ; point at the converted text
                    ldb       ,x+             ; get the next character and step past it
                    stx       $09,s           ; save the advanced text pointer
                    stb       [>$010D,s]      ; send it to the output
                    tstb                      ; was it the null at the end
                    beq       FieldCopied     ; branch if so
                    ldd       >$010D,s        ; get the output pointer
                    addd      #$0001          ; step past the character
                    std       >$010D,s        ; save it advanced
                    bra       CopyFieldLoop   ; go back for the next character

FieldCopied         ldb       $07,s           ; is the field left justified
                    lbeq      FormatLoop      ; go on with the format if not
TrailPadLoop        ldd       $02,s           ; get the padding still needed
                    subd      #$0001          ; count one off
                    std       $02,s           ; save the rest
                    addd      #$0001          ; get back the old count
                    cmpd      #$0000          ; was any padding needed
                    lble      FormatLoop      ; go on with the format if not
                    ldd       >$010D,s        ; get the output pointer
                    addd      #$0001          ; step past the padding
                    std       >$010D,s        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $0A,s           ; get the padding character
                    stb       [,s++]          ; send it to the output
                    bra       TrailPadLoop    ; go back for more padding

ConvLiteral         ldd       >$010D,s        ; get the output pointer
                    addd      #$0001          ; step past the character
                    std       >$010D,s        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $02,s           ; get the letter after the percent sign
                    stb       [,s++]          ; copy it to the output
                    lbra      FormatLoop      ; go on with the format

FormatDone          clr       [>$010D,s]      ; end the output with a null
                    leas      >$010F,s        ; drop the variables and the output pointer
                    rts                       ; return to the caller

* write an unsigned number as digits in any base up to 16. takes the
* address of the output pointer in D with the value and the base on
* the stack. moves the pointer past the digits and returns their
* number in D
FormatNumber        pshs      b,a             ; save the address of the output pointer
                    leas      -$03,s          ; make room for the start position and a digit
                    ldd       [<$03,s]        ; get the output pointer
                    std       ,s              ; remember where the digits start
                    ldd       $07,s           ; get the value
                    pshs      b,a             ; pass it as the dividend
                    ldd       $0B,s           ; get the number base
                    lbsr      ModuloUnsigned  ; find the lowest digit
                    stb       $02,s           ; save it
                    ldd       [<$03,s]        ; get the output pointer
                    addd      #$0001          ; step past the digit
                    std       [<$03,s]        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $04,s           ; get the digit
                    cmpb      #10             ; is it 10 or more
                    bcc       FirstHexDigit   ; branch if so
                    ldb       $04,s           ; get the digit
                    addb      #'0             ; turn it into a decimal character
                    bra       StoreFirstDigit ; store it

FirstHexDigit       ldb       $04,s           ; get the digit
                    addb      #'A-10          ; turn it into a letter from A upwards
StoreFirstDigit     stb       [,s++]          ; put the character in the output
NextDigitLoop       ldd       $07,s           ; get the value
                    pshs      b,a             ; pass it as the dividend
                    ldd       $0B,s           ; get the number base
                    lbsr      DivideUnsigned  ; take off the digit just written
                    std       $07,s           ; save what is left of the value
                    addd      #$0000          ; set the flags from the result
                    beq       DigitsDone      ; branch if nothing is left
                    ldd       $07,s           ; get the value
                    pshs      b,a             ; pass it as the dividend
                    ldd       $0B,s           ; get the number base
                    lbsr      ModuloUnsigned  ; find the lowest digit
                    stb       $02,s           ; save it
                    ldd       [<$03,s]        ; get the output pointer
                    addd      #$0001          ; step past the digit
                    std       [<$03,s]        ; save it advanced
                    subd      #$0001          ; get back the old position
                    pshs      b,a             ; keep it for the store
                    ldb       $04,s           ; get the digit
                    cmpb      #10             ; is it 10 or more
                    bcc       NextHexDigit    ; branch if so
                    ldb       $04,s           ; get the digit
                    addb      #'0             ; turn it into a decimal character
                    bra       StoreNextDigit  ; store it

NextHexDigit        ldb       $04,s           ; get the digit
                    addb      #'A-10          ; turn it into a letter from A upwards
StoreNextDigit      stb       [,s++]          ; put the character in the output
                    bra       NextDigitLoop   ; go back for the next digit

DigitsDone          ldx       [<$03,s]        ; point past the last digit
                    clr       ,x              ; end the digits with a null
                    ldd       ,s              ; get the start of the digits
                    lbsr      Strrev          ; put them in reading order
                    ldd       [<$03,s]        ; get the end of the digits
                    subd      ,s              ; less the start gives the count
                    clra                      ; which fits in one byte
                    leas      $05,s           ; drop the variables and the argument
                    rts                       ; return with the number of digits

* take the FILE in D off the list of open files then flush it and
* close its path and free it. returns 1 if all went well or -1 if the
* close failed or the FILE is not in the list
Fclose              pshs      b,a             ; save the FILE pointer
                    leas      -$05,s          ; make room for the variables
                    clrb                      ; null pointer
                    clra                      ; both halves
                    std       $02,s           ; there is no previous file yet
                    ldd       <filelist       ; get the first open file
                    std       ,s              ; start the search there
FindFileLoop        ldd       ,s              ; get the file being looked at
                    beq       FileNotOpenErr  ; branch if the list has run out
                    ldd       ,s              ; get it again
                    cmpd      $05,s           ; is it the one to close
                    bne       NextOpenFile    ; branch if not
                    ldd       $02,s           ; get the previous file
                    beq       UnlinkHeadFile  ; branch if there is none
                    ldd       $02,s           ; get the previous file
                    addd      #$0008          ; point at its link to the next file
                    pshs      b,a             ; keep that address for the store
                    ldx       $02,s           ; point at the file to close
                    ldd       $08,x           ; get the file after it
                    std       [,s++]          ; link the previous file to that one
                    bra       FlushAndClose   ; go and close it

UnlinkHeadFile      ldx       ,s              ; point at the file to close
                    ldd       $08,x           ; get the file after it
                    std       <filelist       ; make that the first in the list
FlushAndClose       clr       $04,s           ; no error so far
                    ldd       $05,s           ; get the FILE pointer
                    lbsr      Fflush          ; write out anything still in its buffer
                    ldx       $05,s           ; point at the FILE structure
                    ldb       $07,x           ; get its path number
                    clra                      ; make it 16 bits
                    lbsr      Close           ; close the path
                    cmpd      #$FFFF          ; did that fail
                    bne       FreeClosedFile  ; branch if not
                    ldb       #$01            ; true
                    stb       $04,s           ; remember the error
FreeClosedFile      ldd       $05,s           ; get the FILE pointer
                    bsr       FreeFile        ; release its memory
                    ldb       $04,s           ; did the close fail
                    beq       FcloseGood      ; branch if not
                    ldd       #$FFFF          ; return -1 for an error
                    leas      $07,s           ; drop the variables and the FILE pointer
                    rts                       ; return to the caller

FcloseGood          ldd       #$0001          ; return 1 for success
                    leas      $07,s           ; drop the variables and the FILE pointer
                    rts                       ; return to the caller

NextOpenFile        ldd       ,s              ; get the file being looked at
                    std       $02,s           ; it becomes the previous file
                    ldx       ,s              ; point at it
                    ldd       $08,x           ; get the file after it
                    std       ,s              ; look at that one next
                    bra       FindFileLoop    ; go on with the search

FileNotOpenErr      ldd       #$FFFF          ; return -1 as the file is not open
                    leas      $07,s           ; drop the variables and the FILE pointer
                    rts                       ; return to the caller

* free the buffer of the FILE in D if it was allocated and then the
* structure itself unless it is stdin stdout or stderr
FreeFile            pshs      b,a             ; save the FILE pointer
                    ldd       ,s              ; get it back
                    addd      #$0006          ; point at its flags
                    tfr       d,x             ; ready to read them
                    ldb       ,x              ; get the flags
                    andb      #$08            ; was its buffer allocated by Malloc
                    tstb                      ; set the flags from the result
                    beq       CheckStdFiles   ; branch if not
                    ldx       ,s              ; point at the FILE structure
                    ldd       $04,x           ; get its buffer address
                    lbsr      Free            ; release the buffer
CheckStdFiles       ldd       ,s              ; get the FILE pointer
                    cmpd      <stdinptr       ; is it standard input
                    beq       FreeFileDone    ; branch if so
                    ldd       ,s              ; get the FILE pointer
                    cmpd      <stdoutptr      ; is it standard output
                    beq       FreeFileDone    ; branch if so
                    ldd       ,s              ; get the FILE pointer
                    cmpd      <stderrptr      ; is it standard error
                    bne       FreeFileBlock   ; branch if not
FreeFileDone        leas      $02,s           ; drop the FILE pointer
                    rts                       ; return without releasing the structure

FreeFileBlock       ldd       ,s              ; get the FILE pointer
                    lbsr      Free            ; release the structure
                    leas      $02,s           ; drop the FILE pointer
                    rts                       ; return to the caller

* reads a decimal number from text. D holds the address of the text
* pointer, which is left at the first character that is not a digit.
* returns the value in D, zero if there are no digits
ParseNumber         pshs      b,a             ; save the address of the text pointer
                    leas      -$02,s          ; make room for the value
                    clrb                      ; start the value at zero
                    clra                      ; clear the high byte too
                    std       ,s              ; save the starting value
ParseNumberLoop     ldx       [<$02,s]        ; point at the next character
                    ldb       ,x              ; get the character
                    clra                      ; widen it to sixteen bits
                    lbsr      IsDigit         ; see if it is a digit
                    addd      #$0000          ; set the flags from the result
                    beq       ParseNumberDone ; branch if it is not a digit
                    ldx       [<$02,s]        ; point at the digit again
                    ldb       ,x+             ; get it and step past it
                    stx       [<$02,s]        ; save the advanced text pointer
                    clra                      ; widen the digit to sixteen bits
                    pshs      b,a             ; keep the digit for the addition
                    ldd       $02,s           ; get the value so far
                    pshs      b,a             ; pass it as the number to multiply
                    ldd       #$000A          ; multiply by the decimal base
                    lbsr      MultiplySigned  ; make room for the new digit
                    addd      ,s++            ; add the digit character
                    subd      #'0             ; take off the ASCII offset
                    std       ,s              ; save the new value
                    bra       ParseNumberLoop ; go look for another digit

ParseNumberDone     ldd       ,s              ; return the value
                    leas      $04,s           ; drop the value and the argument
                    rts                       ; return to the caller

* writes the string at D to standard output through Fputs. it adds no
* newline, unlike the C library puts. returns the result of Fputs
Puts                pshs      b,a             ; save the string address
                    ldd       <stdoutptr      ; get the standard output file
                    pshs      b,a             ; pass it as the file to write
                    ldd       $02,s           ; get the string address
                    bsr       Fputs           ; write the string to standard output
                    leas      $02,s           ; drop the file argument
                    leas      $02,s           ; drop the string address
                    rts                       ; return with the result of the write

* reverses the string at D in place
Strrev              pshs      b,a             ; save the string address
                    leas      -$05,s          ; make room for two indexes and a character
                    clrb                      ; start the left index at zero
                    clra                      ; clear the high byte too
                    std       ,s              ; save the left index
                    ldd       $05,s           ; get the string address
                    lbsr      Strlen          ; measure the string
                    subd      #$0001          ; make it the index of the last character
                    std       $02,s           ; save it as the right index
StrrevLoop          ldd       ,s              ; get the left index
                    cmpd      $02,s           ; compare it with the right index
                    bge       StrrevDone      ; branch if they have met
                    ldd       ,s              ; get the left index
                    ldx       $05,s           ; point at the string
                    ldb       d,x             ; get the left character
                    stb       $04,s           ; save it for the exchange
                    ldd       $05,s           ; get the string address
                    addd      ,s              ; add the left index
                    pshs      b,a             ; save the address of the left character
                    ldd       $04,s           ; get the right index
                    ldx       $07,s           ; point at the string
                    ldb       d,x             ; get the right character
                    stb       [,s++]          ; store it on the left
                    ldd       $05,s           ; get the string address
                    addd      $02,s           ; add the right index
                    pshs      b,a             ; save the address of the right character
                    ldb       $06,s           ; get the saved left character
                    stb       [,s++]          ; store it on the right
                    ldd       ,s              ; get the left index
                    addd      #$0001          ; move it right by one
                    std       ,s              ; save the left index
                    ldd       $02,s           ; get the right index
                    subd      #$0001          ; move it left by one
                    std       $02,s           ; save the right index
                    bra       StrrevLoop      ; go exchange the next pair

StrrevDone          leas      $07,s           ; drop the work area and the argument
                    rts                       ; return to the caller

* writes the string at D to the file structure passed as the second
* argument. it expands tabs to every eighth column, turns each newline
* into a carriage return and writes a line at a time. returns the
* string address or minus one on a write error
Fputs               pshs      b,a             ; save the string address
                    leas      >-$0107,s       ; make room for the line buffer and pointers
                    ldd       >$010B,s        ; get the file to write
                    lbsr      Fflush          ; write out anything already buffered
                    ldd       >$0107,s        ; get the string address
                    std       $01,s           ; make it the source pointer
                    leax      $07,s           ; point at the line buffer
                    stx       $03,s           ; make it the output pointer
FputsLoop           ldb       [<$01,s]        ; get the next source character
                    lbeq      FputsEndOfString ; branch if the string has ended
                    ldb       [<$01,s]        ; get the character again
                    cmpb      #C$LF           ; is it a newline
                    bne       FputsNotNewline ; branch if not
                    ldb       #C$CR           ; use a carriage return instead
                    stb       [<$03,s]        ; end the line with it
                    ldd       #$0100          ; allow a whole buffer to be written
                    pshs      b,a             ; pass it as the byte count
                    leax      $09,s           ; point at the line buffer
                    pshs      x               ; pass it as the data to write
                    ldx       >$010F,s        ; point at the file structure
                    ldb       $07,x           ; get its path number
                    clra                      ; widen it to sixteen bits
                    lbsr      Writeln         ; write the line up to the carriage return
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; did the write fail
                    bne       FputsRestartLine ; branch if not
                    ldd       #$FFFF          ; return minus one for an error
                    leas      >$0109,s        ; drop the work area and the argument
                    rts                       ; return to the caller

FputsRestartLine    leax      $07,s           ; point at the line buffer
                    stx       $03,s           ; start the next line there
                    bra       FputsNextChar   ; go on to the next character

FputsNotNewline     ldb       [<$01,s]        ; get the source character
                    cmpb      #$09            ; is it a tab
                    bne       FputsCopyChar   ; branch if not
                    ldd       $03,s           ; get the output pointer
                    leax      $07,s           ; point at the line buffer
                    pshs      x               ; save its address for the subtraction
                    subd      ,s++            ; work out the current column
                    pshs      b,a             ; pass it as the number to divide
                    ldd       #$0008          ; tab stops are eight columns apart
                    lbsr      ModuloSigned    ; find how far past a tab stop we are
                    pshs      b,a             ; save that for the subtraction
                    ldd       #$0008          ; get the width of a tab stop
                    subd      ,s++            ; work out the spaces to the next stop
                    std       $05,s           ; save the number of spaces to add
FputsTabLoop        ldd       $05,s           ; get the number of spaces left
                    beq       FputsNextChar   ; branch if none are left
                    ldd       $03,s           ; get the output pointer
                    addd      #$0001          ; move it on by one
                    std       $03,s           ; save the output pointer
                    subd      #$0001          ; get back the address before the step
                    pshs      b,a             ; save it as the place to store
                    ldb       #C$SPAC         ; get a space
                    stb       [,s++]          ; store it in the line buffer
                    ldd       $05,s           ; get the number of spaces left
                    subd      #$0001          ; count this one
                    std       $05,s           ; save the number of spaces left
                    bra       FputsTabLoop    ; go add another space

FputsCopyChar       ldd       $03,s           ; get the output pointer
                    addd      #$0001          ; move it on by one
                    std       $03,s           ; save the output pointer
                    subd      #$0001          ; get back the address before the step
                    pshs      b,a             ; save it as the place to store
                    ldb       [<$03,s]        ; get the source character
                    stb       [,s++]          ; copy it to the line buffer
FputsNextChar       ldd       $01,s           ; get the source pointer
                    addd      #$0001          ; step to the next character
                    std       $01,s           ; save the source pointer
                    lbra      FputsLoop       ; go look at the next character

FputsEndOfString    clr       [<$03,s]        ; end the text in the line buffer
                    ldd       $03,s           ; get the output pointer
                    leax      $07,s           ; point at the line buffer
                    pshs      x               ; save its address for the comparison
                    cmpd      ,s++            ; is anything waiting in the line buffer
                    beq       FputsDone       ; branch if not
                    leax      $07,s           ; point at the line buffer
                    tfr       x,d             ; pass it as the string to measure
                    lbsr      Strlen          ; measure the unfinished line
                    pshs      b,a             ; pass the length as the byte count
                    leax      $09,s           ; point at the line buffer
                    pshs      x               ; pass it as the data to write
                    ldx       >$010F,s        ; point at the file structure
                    ldb       $07,x           ; get its path number
                    clra                      ; widen it to sixteen bits
                    lbsr      Write           ; write the unfinished line
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; did the write fail
                    bne       FputsDone       ; branch if not
                    ldd       #$FFFF          ; return minus one for an error
                    leas      >$0109,s        ; drop the work area and the argument
                    rts                       ; return to the caller

FputsDone           ldd       >$0107,s        ; return the string address
                    leas      >$0109,s        ; drop the work area and the argument
                    rts                       ; return to the caller

* puts the character in D into the buffer of the file passed as the
* second argument, calling FlushBuffer when there is no room. returns
* the character or minus one. nothing in dcheck calls it
Fputc               pshs      b,a             ; save the character
                    ldd       $04,s           ; get the file structure address
                    addd      #$0002          ; move on to its count of free bytes
                    tfr       d,x             ; point at the count
                    ldd       ,x              ; get the count
                    subd      #$0001          ; allow for this character
                    std       ,x              ; save the new count
                    cmpd      #$0000          ; is there still room in the buffer
                    blt       FputcBufferFull ; branch if not
                    ldd       [<$04,s]        ; get the file buffer position
                    addd      #$0001          ; move it on by one
                    std       [<$04,s]        ; save the new position
                    subd      #$0001          ; get back the address before the step
                    pshs      b,a             ; save it as the place to store
                    ldb       $03,s           ; get the character
                    stb       [,s++]          ; store it in the file buffer
                    clra                      ; return the character
                    bra       FputcDone       ; go drop the argument

FputcBufferFull     ldd       #$0001          ; ask for the character to be stored
                    pshs      b,a             ; pass that as the store flag
                    ldd       $06,s           ; get the file structure address
                    pshs      b,a             ; pass it as the file to flush
                    ldb       $05,s           ; get the character
                    clra                      ; widen it to sixteen bits
                    bsr       FlushBuffer     ; empty the buffer and store the character
                    leas      $04,s           ; drop the arguments
FputcDone           leas      $02,s           ; drop the character
                    rts                       ; return to the caller

* writes out the buffer of a file and starts it again, allocating the
* buffer on first use. D holds a character, the second argument is the
* file and the third is one to store that character or zero only to
* flush. returns the character or minus one on an error
FlushBuffer         pshs      b,a             ; save the character argument
                    leas      -$03,s          ; make room for the byte count and character
                    ldb       $04,s           ; get the character
                    stb       $02,s           ; save it where it can be written from
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$02            ; keep only the write flag
                    cmpb      #$00            ; is the file open for writing
                    beq       FlushBufferErr  ; branch if not
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$30            ; keep the end of file and error flags
                    cmpb      #$00            ; is either of them set
                    beq       FlushStart      ; branch if not
FlushBufferErr      ldd       #$FFFF          ; return minus one for an error
                    leas      $05,s           ; drop the work area and the argument
                    rts                       ; return to the caller

FlushStart          ldb       $0A,s           ; is there a character to store
                    beq       FlushNoChar     ; branch if not
                    ldd       #$0001          ; count the character not yet stored
                    bra       FlushCountPending ; go save that count

FlushNoChar         clrb                      ; there is no extra character to count
                    clra                      ; clear the high byte too
FlushCountPending   pshs      b,a             ; save the extra count for the subtraction
                    ldd       $09,s           ; get the file structure address
                    addd      #$0002          ; move on to its count of free bytes
                    pshs      b,a             ; save the address of the count
                    ldd       #$0100          ; get the size of a file buffer
                    subd      [,s++]          ; take off the free bytes
                    subd      ,s++            ; take off the character not yet stored
                    std       ,s              ; save the number of bytes to write
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$04            ; keep only the unbuffered flag
                    cmpb      #$00            ; is the file unbuffered
                    bne       FlushChooseMode ; branch if so
                    ldx       $07,s           ; point at the file structure
                    ldd       $04,x           ; does it already have a buffer
                    bne       FlushChooseMode ; branch if so
                    ldd       $07,s           ; get the file structure address
                    addd      #$0004          ; move on to its buffer address
                    pshs      b,a             ; save the place to store the address
                    ldd       #$0100          ; ask for a whole file buffer
                    lbsr      Malloc          ; allocate the memory
                    std       [,s++]          ; save the buffer address in the file
                    cmpd      #$0000          ; did the allocation work
                    bne       FlushNewBuffer  ; branch if so
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,u             ; point at the flags
                    ldb       ,u              ; get the flags
                    orb       #$04            ; make the file unbuffered instead
                    stb       ,u              ; save the new flags
                    bra       FlushChooseMode ; go write without a buffer

FlushNewBuffer      clrb                      ; a new buffer has nothing to write
                    clra                      ; clear the high byte too
                    std       ,s              ; save the number of bytes to write
FlushChooseMode     ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$04            ; keep only the unbuffered flag
                    tstb                      ; is the file unbuffered
                    beq       FlushWriteBuffer ; branch if not
                    ldb       $0A,s           ; is there a character to write
                    beq       FlushResetCount ; branch if not
                    ldd       #$0001          ; write just one byte
                    pshs      b,a             ; pass it as the byte count
                    leax      $04,s           ; point at the saved character
                    pshs      x               ; pass it as the data to write
                    ldx       $0B,s           ; point at the file structure
                    ldb       $07,x           ; get its path number
                    clra                      ; widen it to sixteen bits
                    lbsr      Write           ; write the character
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; did the write fail
                    bne       FlushResetCount ; branch if not
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,u             ; point at the flags
                    ldb       ,u              ; get the flags
                    orb       #$20            ; record the write error
                    stb       ,u              ; save the new flags
                    ldd       #$FFFF          ; return minus one for an error
                    leas      $05,s           ; drop the work area and the argument
                    rts                       ; return to the caller

FlushWriteBuffer    ldd       ,s              ; get the number of bytes to write
                    beq       FlushResetCount ; branch if there are none
                    ldd       ,s              ; get the number of bytes to write
                    pshs      b,a             ; pass it as the byte count
                    ldx       $09,s           ; point at the file structure
                    ldd       $04,x           ; get its buffer address
                    pshs      b,a             ; pass it as the data to write
                    ldx       $0B,s           ; point at the file structure
                    ldb       $07,x           ; get its path number
                    clra                      ; widen it to sixteen bits
                    lbsr      Write           ; write out the buffer
                    leas      $04,s           ; drop the arguments
                    cmpd      #$FFFF          ; did the write fail
                    bne       FlushResetCount ; branch if not
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,u             ; point at the flags
                    ldb       ,u              ; get the flags
                    orb       #$20            ; record the write error
                    stb       ,u              ; save the new flags
                    ldd       #$FFFF          ; return minus one for an error
                    leas      $05,s           ; drop the work area and the argument
                    rts                       ; return to the caller

FlushResetCount     ldd       $07,s           ; get the file structure address
                    addd      #$0002          ; move on to its count of free bytes
                    pshs      b,a             ; save the address of the count
                    ldd       $09,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$04            ; keep only the unbuffered flag
                    tstb                      ; is the file unbuffered
                    beq       FlushWholeFree  ; branch if not
                    clrb                      ; an unbuffered file has no free bytes
                    clra                      ; clear the high byte too
                    bra       FlushSaveCount  ; go save the count

FlushWholeFree      ldd       #$0100          ; the whole buffer is free again
FlushSaveCount      std       [,s++]          ; save the count of free bytes
                    ldx       $07,s           ; point at the file structure
                    ldd       $04,x           ; get its buffer address
                    std       [<$07,s]        ; start again at the front of the buffer
                    ldb       $0A,s           ; is there a character to store
                    beq       FlushBufferDone ; branch if not
                    ldd       $07,s           ; get the file structure address
                    addd      #$0006          ; move on to its flags
                    tfr       d,x             ; point at the flags
                    ldb       ,x              ; get the flags
                    andb      #$04            ; keep only the unbuffered flag
                    cmpb      #$00            ; is the file unbuffered
                    bne       FlushBufferDone ; branch if so as it is already written
                    ldd       [<$07,s]        ; get the file buffer position
                    addd      #$0001          ; move it on by one
                    std       [<$07,s]        ; save the new position
                    subd      #$0001          ; get back the address before the step
                    pshs      b,a             ; save it as the place to store
                    ldb       $06,s           ; get the character
                    stb       [,s++]          ; store it first in the empty buffer
                    ldd       $07,s           ; get the file structure address
                    addd      #$0002          ; move on to its count of free bytes
                    pshs      b,a             ; save the address of the count
                    ldd       #$00FF          ; one byte of the buffer is now used
                    std       [,s++]          ; save the count of free bytes
FlushBufferDone     ldb       $04,s           ; get the character
                    clra                      ; return it as the result
                    leas      $05,s           ; drop the work area and the argument
                    rts                       ; return to the caller

* writes out anything buffered for the file structure at D. returns
* zero or minus one on an error
Fflush              pshs      b,a             ; save the file structure address
                    clrb                      ; there is no character to store
                    clra                      ; clear the high byte too
                    pshs      b,a             ; pass zero as the store flag
                    ldd       $02,s           ; get the file structure address
                    pshs      b,a             ; pass it as the file to flush
                    clrb                      ; pass zero as the character
                    clra                      ; clear the high byte too
                    lbsr      FlushBuffer     ; write out the buffer
                    leas      $04,s           ; drop the arguments
                    leas      $02,s           ; drop the file structure address
                    rts                       ; return with the result of the flush

* allocates the number of bytes in D from a circular list of free
* blocks, asking Sbrk for more memory when nothing fits. each block
* starts with a link and a size in units of four bytes. returns the
* address in D or zero if there is no memory
Malloc              pshs      b,a             ; save the number of bytes wanted
                    leas      -$08,s          ; make room for the block pointers and size
                    ldd       $08,s           ; get the number of bytes wanted
                    addd      #$0003          ; round up to a whole unit
                    lsra                      ; divide by two
                    rorb                      ; carry the bit into the low byte
                    lsra                      ; divide by two again to count units of four
                    rorb                      ; carry the bit into the low byte
                    addd      #$0001          ; add a unit for the block header
                    std       $06,s           ; save the number of units needed
                    ldd       >freeptr,y      ; get the place to start searching
                    std       $02,s           ; make it the previous block
                    cmpd      #$0000          ; is there a free list yet
                    bne       MallocFirstBlock ; branch if so
                    leax      >freebase,y     ; point at the empty first block
                    stx       $02,s           ; make it the previous block
                    stx       >freeptr,y      ; start searching from it
                    stx       >freebase,y     ; link it to itself
                    clrb                      ; give it a size of zero
                    clra                      ; clear the high byte too
                    std       >freebasesize,y ; save the size of the empty block
MallocFirstBlock    ldd       [<$02,s]        ; follow the link from the previous block
                    std       ,s              ; make that the current block
MallocLoop          ldx       ,s              ; point at the current block
                    ldd       $02,x           ; get its size in units
                    cmpd      $06,s           ; compare it with the units needed
                    bcs       MallocTooSmall  ; branch if it is too small
                    ldx       ,s              ; point at the current block
                    ldd       $02,x           ; get its size again
                    cmpd      $06,s           ; is it exactly the right size
                    bne       MallocSplitBlock ; branch if not
                    ldd       [,s]            ; get the link to the block after it
                    std       [<$02,s]        ; unlink the current block from the list
                    bra       MallocFound     ; go return the block

MallocSplitBlock    ldd       ,s              ; get the address of the current block
                    addd      #$0002          ; move on to its size
                    tfr       d,u             ; point at the size
                    ldd       ,u              ; get the size in units
                    subd      $06,s           ; take off the units needed
                    std       ,u              ; leave the rest on the free list
                    ldd       ,s              ; get the address of the current block
                    addd      #$0002          ; move on to its size
                    tfr       d,x             ; point at the size
                    ldd       ,x              ; get the units that remain free
                    lslb                      ; multiply by two
                    rola                      ; carry the bit into the high byte
                    lslb                      ; multiply by two again to get bytes
                    rola                      ; carry the bit into the high byte
                    pshs      b,a             ; save the byte count for the addition
                    ldd       $02,s           ; get the address of the current block
                    addd      ,s++            ; find where the free part ends
                    std       ,s              ; make the tail the current block
                    ldd       ,s              ; get the address of the new block
                    addd      #$0002          ; move on to its size
                    pshs      b,a             ; save the place to store the size
                    ldd       $08,s           ; get the number of units needed
                    std       [,s++]          ; save it as the size of the new block
MallocFound         ldd       $02,s           ; get the previous block
                    std       >freeptr,y      ; start the next search there
                    ldd       ,s              ; get the address of the block found
                    addd      #$0004          ; step past the block header
                    leas      $0A,s           ; drop the work area and the argument
                    rts                       ; return the address of the memory

MallocTooSmall      ldd       ,s              ; get the current block
                    cmpd      >freeptr,y      ; is the search back where it started
                    bne       MallocNextBlock ; branch if not
                    ldd       $06,s           ; get the number of units needed
                    lslb                      ; multiply by two
                    rola                      ; carry the bit into the high byte
                    lslb                      ; multiply by two again to get bytes
                    rola                      ; carry the bit into the high byte
                    lbsr      Sbrk            ; ask the system for more memory
                    std       $04,s           ; save the address of the new memory
                    cmpd      #$FFFF          ; was the request refused
                    bne       MallocAddMemory ; branch if not
                    clrb                      ; return zero for no memory
                    clra                      ; clear the high byte too
                    leas      $0A,s           ; drop the work area and the argument
                    rts                       ; return to the caller

MallocAddMemory     ldd       $04,s           ; get the address of the new memory
                    addd      #$0002          ; move on to its size
                    pshs      b,a             ; save the place to store the size
                    ldd       $08,s           ; get the number of units needed
                    std       [,s++]          ; save it as the size of the new block
                    ldd       $04,s           ; get the address of the new memory
                    addd      #$0004          ; step past the block header
                    bsr       Free            ; put the new block on the free list
                    ldd       >freeptr,y      ; get the block in front of the new one
                    std       ,s              ; carry on the search from it
MallocNextBlock     ldd       ,s              ; get the current block
                    std       $02,s           ; make it the previous block
                    ldd       [,s]            ; follow its link
                    std       ,s              ; make the next block the current one
                    lbra      MallocLoop      ; go try that block

* puts the memory at D back on the free list, which is kept in address
* order, and joins it to the free blocks on either side where they
* touch
Free                pshs      b,a             ; save the address of the memory
                    leas      -$04,s          ; make room for two block pointers
                    ldd       $04,s           ; get the address of the memory
                    subd      #$0004          ; step back to the block header
                    std       ,s              ; save it as the block to free
                    ldd       >freeptr,y      ; get the place to start searching
                    std       $02,s           ; make it the current list block
FreeLoop            ldd       ,s              ; get the block to free
                    cmpd      $02,s           ; compare it with the list block
                    bls       FreeCheckWrap   ; branch if it is not above that
                    ldd       ,s              ; get the block to free
                    cmpd      [<$02,s]        ; compare it with the next list block
                    bcs       FreeJoinNext    ; branch if it belongs between the two
FreeCheckWrap       ldd       $02,s           ; get the list block
                    cmpd      [<$02,s]        ; compare it with the next list block
                    bcs       FreeNextBlock   ; branch if the list does not wrap here
                    ldd       ,s              ; get the block to free
                    cmpd      $02,s           ; compare it with the last list block
                    bhi       FreeJoinNext    ; branch if it belongs after the last
                    ldd       ,s              ; get the block to free
                    cmpd      [<$02,s]        ; compare it with the first list block
                    bcs       FreeJoinNext    ; branch if it belongs before the first
FreeNextBlock       ldd       [<$02,s]        ; follow the link to the next list block
                    std       $02,s           ; make it the current list block
                    bra       FreeLoop        ; go test the next gap

FreeJoinNext        ldd       ,s              ; get the block to free
                    addd      #$0002          ; move on to its size
                    tfr       d,x             ; point at the size
                    ldd       ,x              ; get the size in units
                    lslb                      ; multiply by two
                    rola                      ; carry the bit into the high byte
                    lslb                      ; multiply by two again to get bytes
                    rola                      ; carry the bit into the high byte
                    addd      ,s              ; find the end of the freed block
                    cmpd      [<$02,s]        ; does the next list block start there
                    bne       FreeLinkNext    ; branch if not
                    ldd       [<$02,s]        ; get the next list block
                    addd      #$0002          ; move on to its size
                    pshs      b,a             ; save the address of that size
                    ldd       $02,s           ; get the freed block
                    addd      #$0002          ; move on to its size
                    tfr       d,u             ; point at the size
                    ldd       ,u              ; get the size of the freed block
                    addd      [,s++]          ; add the size of the next block
                    std       ,u              ; save the size of the joined block
                    ldx       [<$02,s]        ; point at the next list block
                    ldd       ,x              ; get the link it holds
                    std       [,s]            ; give that link to the freed block
                    bra       FreeJoinPrevious ; go look at the block before

FreeLinkNext        ldd       [<$02,s]        ; get the next list block
                    std       [,s]            ; link the freed block to it
FreeJoinPrevious    ldd       $02,s           ; get the list block in front
                    addd      #$0002          ; move on to its size
                    tfr       d,x             ; point at the size
                    ldd       ,x              ; get the size in units
                    lslb                      ; multiply by two
                    rola                      ; carry the bit into the high byte
                    lslb                      ; multiply by two again to get bytes
                    rola                      ; carry the bit into the high byte
                    addd      $02,s           ; find the end of the block in front
                    cmpd      ,s              ; does the freed block start there
                    bne       FreeLinkPrevious ; branch if not
                    ldd       ,s              ; get the freed block
                    addd      #$0002          ; move on to its size
                    pshs      b,a             ; save the address of that size
                    ldd       $04,s           ; get the list block in front
                    addd      #$0002          ; move on to its size
                    tfr       d,u             ; point at the size
                    ldd       ,u              ; get the size of the block in front
                    addd      [,s++]          ; add the size of the freed block
                    std       ,u              ; save the size of the joined block
                    ldd       [,s]            ; get the link from the freed block
                    std       [<$02,s]        ; give that link to the block in front
                    bra       FreeDone        ; go set the search start

FreeLinkPrevious    ldd       ,s              ; get the freed block
                    std       [<$02,s]        ; link the block in front to it
FreeDone            ldd       $02,s           ; get the list block in front
                    std       >freeptr,y      ; start the next search there
                    leas      $06,s           ; drop the work area and the argument
                    rts                       ; return to the caller

* test whether the character in D is a digit. returns one if so and
* zero if not
IsDigit             pshs      b,a             ; stack the character to test
                    ldb       $01,s           ; get the character
                    cmpb      #'0             ; is it below the digits
                    bcs       NotDigit        ; branch if so
                    ldb       $01,s           ; get the character again
                    cmpb      #'9             ; is it above the digits
                    bhi       NotDigit        ; branch if so
                    ldb       #$01            ; it is a digit so answer one
                    bra       DigitDone       ; return it

NotDigit            clrb                      ; not a digit so answer zero
DigitDone           clra                      ; make the answer 16 bits
                    leas      $02,s           ; drop the character
                    rts                       ; return to the caller

* convert the character in D to lower case. any other character comes
* back unchanged in D
ToLower             pshs      b,a             ; stack the character to convert
                    ldb       $01,s           ; get the character
                    clra                      ; make it 16 bits
                    bsr       IsUpper         ; is it an upper case letter
                    addd      #$0000          ; set the flags from the result
                    beq       KeepCase        ; branch if not
                    ldb       $01,s           ; get the letter
                    addb      #$20            ; make it lower case
                    bra       LowerDone       ; return it

KeepCase            ldb       $01,s           ; return the character unchanged
LowerDone           clra                      ; make the result 16 bits
                    leas      $02,s           ; drop the character
                    rts                       ; return to the caller

* test whether the character in D is an upper case letter. returns one
* if so and zero if not
IsUpper             pshs      b,a             ; stack the character to test
                    ldb       $01,s           ; get the character
                    cmpb      #'A             ; is it below the upper case letters
                    bcs       NotUpper        ; branch if so
                    ldb       $01,s           ; get the character again
                    cmpb      #'Z             ; is it above the upper case letters
                    bhi       NotUpper        ; branch if so
                    ldb       #$01            ; it is upper case so answer one
                    bra       UpperDone       ; return it

NotUpper            clrb                      ; not upper case so answer zero
UpperDone           clra                      ; make the answer 16 bits
                    leas      $02,s           ; drop the character
                    rts                       ; return to the caller

* copy a string and its null. D is the destination and the source
* pointer is on the stack. nothing useful comes back
Strcpy              pshs      b,a             ; stack the destination pointer
StrcpyLoop          ldd       ,s              ; get the destination pointer
                    addd      #$0001          ; step past the byte about to be stored
                    std       ,s              ; keep it for the next character
                    subd      #$0001          ; go back to the byte to store at
                    pshs      b,a             ; stack its address
                    ldx       $06,s           ; point at the next source character
                    ldb       ,x+             ; get it and step past it
                    stx       $06,s           ; keep the source pointer
                    stb       [,s++]          ; store the character and drop its address
                    tstb                      ; was it the null at the end
                    bne       StrcpyLoop      ; loop until it is copied
                    leas      $02,s           ; drop the destination pointer
                    rts                       ; return to the caller

* return in D the length of the string at D, not counting the null
Strlen              pshs      b,a             ; stack the string pointer
                    leas      -$02,s          ; make room for the scan pointer
                    ldd       $02,s           ; get the start of the string
                    std       ,s              ; start scanning there
StrlenLoop          ldb       [,s]            ; get the next character
                    beq       StrlenDone      ; branch if it is the null at the end
                    ldd       ,s              ; get the scan pointer
                    addd      #$0001          ; step past the character
                    std       ,s              ; keep the scan pointer
                    bra       StrlenLoop      ; look at the next one

StrlenDone          ldd       ,s              ; get the address of the null
                    subd      $02,s           ; less the start gives the length
                    leas      $04,s           ; drop the scan and string pointers
                    rts                       ; return the length

* multiply D by the number on the stack, signed, giving the low 16
* bits in D. removes the stacked number itself
MultiplySigned      leas      -$05,s          ; make room for the sign and working values
                    clr       ,s              ; assume the product is positive
                    bsr       MakePositive    ; make the multiplier positive and note its sign
                    std       $01,s           ; save the multiplier
                    ldd       $07,s           ; get the stacked multiplicand
                    bsr       MakePositive    ; make it positive and note its sign
                    std       $07,s           ; put it back
                    lda       $02,s           ; get the low byte of the multiplier
                    ldb       $08,s           ; get the low byte of the multiplicand
                    mul                       ; multiply the low bytes
                    std       $03,s           ; start the product with that
                    lda       $01,s           ; get the high byte of the multiplier
                    ldb       $08,s           ; get the low byte of the multiplicand
                    mul                       ; multiply them
                    tfr       b,a             ; move the result up to the high byte
                    clrb                      ; with nothing in the low byte
                    addd      $03,s           ; add the product so far
                    std       $03,s           ; save the new product
                    lda       $02,s           ; get the low byte of the multiplier
                    ldb       $07,s           ; get the high byte of the multiplicand
                    mul                       ; multiply them
                    tfr       b,a             ; move the result up to the high byte
                    clrb                      ; with nothing in the low byte
                    addd      $03,s           ; add the product so far
                    tst       ,s              ; did the signs differ
                    bpl       ProductSigned   ; branch if not
                    nega                      ; negate the high byte of the product
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
ProductSigned       ldx       $05,s           ; get the return address
                    leas      $09,s           ; drop the working values and the multiplicand
                    jmp       ,x              ; return the product

* make D positive. if it was negative the sign byte in the frame of
* MultiplySigned is flipped
MakePositive        tsta                      ; is the number negative
                    bpl       IsPositive      ; branch if not
                    com       $02,s           ; flip the sign byte of the caller
                    nega                      ; negate the high byte
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
IsPositive          rts                       ; return the positive number

* return in D the remainder of the stacked dividend divided by D. it
* is negated if the signs of the two differ. removes the dividend
* itself
ModuloSigned        ldx       $02,s           ; get the stacked dividend
                    bsr       SplitSigns      ; make both positive and compare their signs
                    pshs      cc              ; save the sign flag
                    stx       $03,s           ; put back the positive dividend
                    puls      cc              ; recover the sign flag
                    bra       WantRemainder   ; go and find the remainder

* return in D the unsigned remainder of the stacked dividend divided
* by D, or zero if D is zero. removes the dividend itself
ModuloUnsigned      andcc     #^Negative      ; the result is never negative
WantRemainder       orcc      #Carry          ; ask for the remainder
                    pshs      cc              ; save the sign and the choice of result
                    ldx       #$0000          ; a zero divisor gives a remainder of zero
                    puls      cc              ; recover the sign and the choice
                    bra       DivideCore      ; go and divide

* return in D the unsigned quotient of the stacked dividend divided by
* D, or $FFFF if D is zero. removes the dividend itself. DivideCore is
* shared with the remainder routines: carry set on entry asks for the
* remainder, negative set asks for a negated result, X holds the
* result for a zero divisor
DivideUnsigned      ldx       #$FFFF          ; a zero divisor gives the largest quotient
                    andcc     #^(Negative+Carry) ; ask for an unsigned quotient
DivideCore          leas      -$03,s          ; make room for the bit count and divisor
                    pshs      cc              ; save the sign and the choice of result
                    std       $02,s           ; save the divisor
                    bne       DivisorNotZero  ; branch if it is not zero
                    puls      cc              ; discard the saved flags
                    tfr       x,d             ; get the result for a zero divisor
                    bra       DivideDone      ; return it

DivisorNotZero      lda       #$01            ; there is at least one quotient bit
                    sta       $01,s           ; start the bit count
AlignDivisorLoop    tst       $02,s           ; is the top bit of the divisor set
                    bmi       DivisorAligned  ; branch if it is lined up
                    lsl       $03,s           ; shift the low byte of the divisor left
                    rol       $02,s           ; shift the high byte
                    inc       $01,s           ; count one more quotient bit
                    bra       AlignDivisorLoop ; test the top bit again

DivisorAligned      ldd       $06,s           ; get the dividend
                    clr       $06,s           ; clear the high byte of the quotient
                    clr       $07,s           ; clear the low byte
DivideBitLoop       subd      $02,s           ; try to subtract the divisor
                    bcc       DivisorFits     ; branch if it went
                    addd      $02,s           ; put back what was taken
                    andcc     #^Carry         ; the quotient bit is zero
                    bra       StoreQuotientBit ; store the bit

DivisorFits         orcc      #Carry          ; the quotient bit is one
StoreQuotientBit    rol       $07,s           ; shift the bit into the quotient
                    rol       $06,s           ; and on into the high byte
                    lsr       $02,s           ; shift the high byte of the divisor right
                    ror       $03,s           ; shift the low byte
                    dec       $01,s           ; count the quotient bit
                    bne       DivideBitLoop   ; loop until all are done
                    puls      cc              ; recover the sign and the choice of result
                    bcs       SetResultSign   ; branch if the remainder is wanted
                    pshs      cc              ; save the sign flag
                    ldd       $06,s           ; get the quotient
                    puls      cc              ; recover the sign flag
SetResultSign       bpl       DivideDone      ; branch if the result is positive
                    nega                      ; negate the high byte of the result
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
DivideDone          ldx       $03,s           ; get the return address
                    leas      $07,s           ; drop the working values and the dividend
                    jmp       ,x              ; return the result

* make the divisor in D and the dividend in X positive. returns with
* negative set if their signs differed
SplitSigns          pshs      u               ; save the register used to hold the divisor
                    tfr       d,u             ; keep the divisor
                    pshs      x               ; stack the dividend
                    eora      ,s++            ; compare the signs and drop the dividend
                    andcc     #^Carry         ; clear carry and leave the sign flag alone
                    pshs      cc              ; save the sign flag for the caller
                    tfr       x,d             ; get the dividend
                    bsr       AbsoluteValue   ; make it positive
                    tfr       d,x             ; hand it back as the dividend
                    tfr       u,d             ; get the divisor
                    bsr       AbsoluteValue   ; make it positive
                    puls      pc,u,cc         ; return with the sign flag set if the signs differ

* return the absolute value of D in D
AbsoluteValue       tsta                      ; is the number negative
                    bpl       AbsoluteDone    ; branch if not
                    nega                      ; negate the high byte
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
AbsoluteDone        rts                       ; return the positive number

* extend the data area by D bytes. returns the address of the new
* memory in D, or minus one with the error in errno
Sbrk                pshs      b,a             ; stack the number of bytes wanted
                    leax      >-statics,y     ; point at the start of the data area
                    tfr       x,d             ; ready to do arithmetic on it
                    nega                      ; negate the high byte of the address
                    negb                      ; negate the low byte
                    sbca      #$00            ; take the borrow from the high byte
                    addd      <memtop         ; add the top of memory to get the present size
                    addd      ,s              ; add the bytes wanted
                    pshs      y               ; save the static data pointer
                    os9       F$Mem           ; ask for a data area of that size
                    puls      y               ; recover the static data pointer
                    puls      x               ; recover the number of bytes wanted
                    bcs       SbrkErr         ; branch if there is no more memory
                    ldd       <memtop         ; the old top is where the new memory starts
                    leax      d,x             ; work out the new top
                    stx       <memtop         ; save the new top of memory
                    rts                       ; return the address of the new memory

SbrkErr             clra                      ; make the error code 16 bits
                    std       <errno          ; save it as the last error
                    ldd       #$FFFF          ; return minus one for failure
                    rts                       ; return to the caller

* make the pathlist at D the data directory. returns zero, or minus
* one with the error in errno
Chdir               tfr       d,x             ; point at the directory pathlist
                    lda       #READ.          ; only read access is needed
                    os9       I$ChgDir        ; make it the data directory
                    bcc       ChdirOK         ; branch if that worked
                    std       <errno          ; save the error code
                    ldd       #$FFFF          ; return minus one for failure
                    rts                       ; return to the caller

ChdirOK             clra                      ; return zero for success
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

* find the allocation map bit for a sector. D points at the 24 bit
* sector number and the stack holds the count pointer, the sectors in
* a cluster, and pointers for the map sector, byte and bit. the count
* is changed from sectors to clusters
LsnToBit            leas      -$04,s          ; make room for a copy of the sector number
                    ldu       $06,s           ; point at the sector count
                    tfr       d,x             ; point at the sector number
                    ldd       ,x              ; get its upper two bytes
                    std       ,s              ; copy them
                    lda       $02,x           ; get its low byte
                    sta       $02,s           ; copy that too
                    ldd       $08,s           ; get the sectors in a cluster
                    bra       TestClusterSize ; go and test for a cluster of one sector

LsnHalveLoop        lsr       ,s              ; halve the high byte of the sector number
                    ror       $01,s           ; halve the middle byte
                    ror       $02,s           ; halve the low byte
                    bcc       HalveCount      ; branch if there was no remainder
                    inc       $02,s           ; round up to the next cluster
                    bne       HalveCount      ; branch if there is no carry
                    inc       $01,s           ; carry into the middle byte
                    bne       HalveCount      ; branch if there is no carry
                    inc       ,s              ; carry into the high byte
HalveCount          lsr       ,u              ; halve the high byte of the count
                    ror       1,u             ; halve the low byte
TestClusterSize     lsra                      ; halve the high byte of the cluster size
                    rorb                      ; halve the low byte
                    bcc       LsnHalveLoop    ; loop until its only set bit falls out
                    clra                      ; the bit number has no high byte
                    ldb       $02,s           ; get the low byte of the cluster number
                    andb      #$07            ; the lowest three bits give the bit number
                    ldu       $0E,s           ; point at where the bit number goes
                    std       ,u              ; store the bit number
                    ldd       $01,s           ; get the lower two bytes of the cluster number
                    lsra                      ; divide by eight for the byte in the map
                    rorb                      ; through the low byte
                    lsra                      ; second shift of three
                    rorb                      ; through the low byte
                    lsra                      ; third shift
                    rorb                      ; through the low byte
                    clra                      ; keep only the byte within its sector
                    ldu       $0C,s           ; point at where the byte number goes
                    std       ,u              ; store the byte number
                    ldd       ,s              ; get the upper two bytes of the cluster number
                    lsra                      ; divide by eight for the sector of the map
                    rorb                      ; through the low byte
                    lsra                      ; second shift of three
                    rorb                      ; through the low byte
                    lsra                      ; third shift
                    rorb                      ; through the low byte
                    ldu       $0A,s           ; point at where the map sector goes
                    std       ,u              ; store the map sector
                    leas      $04,s           ; drop the copy of the sector number
                    rts                       ; return to the caller

* the reverse of LsnToBit. turns the map sector, byte and bit on the
* stack into a 24 bit sector number stored where D points
BitToLsn            tfr       d,x             ; point at where the sector number goes
                    clra                      ; start from zero
                    clrb                      ; in both bytes
                    std       ,x              ; clear its upper two bytes
                    stb       $02,x           ; clear its low byte
                    ldd       $04,s           ; get the map sector
                    lslb                      ; multiply by eight for 256 cluster units
                    rola                      ; through the high byte
                    lslb                      ; second shift of three
                    rola                      ; through the high byte
                    lslb                      ; third shift
                    rola                      ; through the high byte
                    std       ,x              ; store the upper two bytes of the cluster number
                    ldd       $06,s           ; get the byte in the map sector
                    lslb                      ; multiply by eight for its first cluster
                    rola                      ; through the high byte
                    lslb                      ; second shift of three
                    rola                      ; through the high byte
                    lslb                      ; third shift
                    rola                      ; through the high byte
                    addd      $01,x           ; add the lower two bytes so far
                    std       $01,x           ; store the sum
                    bcc       AddBitNumber    ; branch if there is no carry
                    inc       ,x              ; carry into the high byte
AddBitNumber        addd      $08,s           ; add the bit number
                    std       $01,x           ; store the finished lower two bytes
                    bcc       ScaleByCluster  ; branch if there is no carry
                    inc       ,x              ; carry into the high byte
ScaleByCluster      ldd       $02,s           ; get the sectors in a cluster
                    bra       TestClusterShift ; go and test for a cluster of one sector

LsnDoubleLoop       lsl       $02,x           ; double the low byte of the sector number
                    rol       $01,x           ; double the middle byte
                    rol       ,x              ; double the high byte
TestClusterShift    asra                      ; halve the high byte of the cluster size
                    rorb                      ; halve the low byte
                    bne       LsnDoubleLoop   ; loop until the low byte is empty
                    rts                       ; return to the caller

* add a 16 bit number to the 24 bit sector number at D and store the
* sum at the second pointer. returns zero
AddToLsn            tfr       d,x             ; point at the starting sector number
                    ldu       $02,s           ; point at where the sum goes
                    ldb       ,x              ; get the high byte
                    stb       ,u              ; copy it
                    ldd       $01,x           ; get the lower two bytes
                    addd      $04,s           ; add the number of sectors
                    std       1,u             ; store the sum
                    bcc       AddToLsnDone    ; branch if there is no carry
                    inc       ,u              ; carry into the high byte
AddToLsnDone        clra                      ; return zero
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

* compare the 24 bit sector number at D with the one at the stacked
* pointer. returns minus one, zero or one for less, equal or greater
CompareLsns         tfr       d,x             ; point at the first sector number
                    ldu       $02,s           ; point at the second
                    ldb       ,x              ; get the high byte of the first
                    cmpb      ,u              ; compare it with the second
                    bhi       LsnGreater      ; branch if the first is greater
                    bcs       LsnLess         ; branch if the first is less
                    ldd       $01,x           ; get the lower two bytes of the first
                    cmpd      1,u             ; compare them with the second
                    bhi       LsnGreater      ; branch if the first is greater
                    bcs       LsnLess         ; branch if the first is less
                    clra                      ; they are equal so return zero
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

LsnLess             ldd       #$FFFF          ; return minus one for less
                    rts                       ; return to the caller

LsnGreater          ldd       #$0001          ; return one for greater
                    rts                       ; return to the caller

* get the position of the path in D and store its upper and lower
* halves through the two stacked pointers. returns zero, or minus one
* without setting errno
GetPosition         tfr       b,a             ; move the path number for the call
                    ldb       #SS.Pos         ; ask for the file position
                    os9       I$GetStt        ; get it from the file manager
                    bcs       GetPositionErr  ; branch if that failed
                    tfr       x,d             ; get the upper half of the position
                    ldx       $04,s           ; point at where the lower half goes
                    stu       ,x              ; store the lower half
                    ldx       $02,s           ; point at where the upper half goes
                    std       ,x              ; store the upper half
                    clra                      ; return zero for success
                    clrb                      ; in both bytes
                    bra       GetPositionDone ; go and return

GetPositionErr      ldd       #$FFFF          ; return minus one for failure
GetPositionDone     rts                       ; return to the caller

* open the pathlist at D with the stacked mode. returns the path
* number, or minus one with the error in errno. exits the program if
* the device is not an RBF disk
Open                tfr       d,x             ; point at the pathlist
                    lbsr      ProbeRBF        ; check the device before a raw disk open
                    lbcs      SetErrno        ; branch if that failed
                    lda       $03,s           ; get the access mode
                    os9       I$Open          ; open the file
                    lbcs      SetErrno        ; branch if that failed
                    lbsr      RequireRBF      ; make sure the path is on an RBF device
                    bcc       dcheckopenok@   ; branch if it is
                    pshs      b,cc            ; save the error code and carry
                    os9       I$Close         ; close the path
                    puls      b,cc            ; recover the error code
                    os9       F$Exit          ; exit with that error
dcheckopenok@       tfr       a,b             ; the path number is the result
                    clra                      ; make it 16 bits
                    rts                       ; return to the caller

* close the path in D. returns zero, or minus one with the error in
* errno
Close               tfr       b,a             ; move the path number for the call
                    os9       I$Close         ; close the path
                    bcs       SetErrno        ; branch if that failed
                    clra                      ; return zero for success
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

* read from the path in D into the stacked buffer, up to the stacked
* count. returns the bytes read, or minus one on an error or at end of
* file
Read                pshs      y               ; save the static data pointer
                    tfr       b,a             ; move the path number for the call
                    ldx       $04,s           ; point at the buffer
                    ldy       $06,s           ; get the number of bytes to read
                    os9       I$Read          ; read them
                    puls      x               ; recover the static data pointer
                    exg       x,y             ; put it back and get the bytes read
                    bcs       SetErrno        ; branch if the read failed
                    tfr       x,d             ; return the number of bytes read
                    rts                       ; return to the caller

* write the stacked count of bytes from the stacked buffer to the path
* in D. returns the bytes written, or minus one
Write               pshs      y               ; save the static data pointer
                    tfr       b,a             ; move the path number for the call
                    ldx       $04,s           ; point at the buffer
                    ldy       $06,s           ; get the number of bytes to write
                    os9       I$Write         ; write them
                    puls      x               ; recover the static data pointer
                    exg       x,y             ; put it back and get the bytes written
                    bcs       SetErrno        ; branch if the write failed
                    tfr       x,d             ; return the number of bytes written
                    rts                       ; return to the caller

* read one line from the path in D into the stacked buffer, up to the
* stacked count. returns the bytes read, or minus one. nothing calls
* it
Readln              pshs      y               ; save the static data pointer
                    tfr       b,a             ; move the path number for the call
                    ldx       $04,s           ; point at the buffer
                    ldy       $06,s           ; get the most bytes to read
                    os9       I$ReadLn        ; read one line
                    puls      x               ; recover the static data pointer
                    exg       x,y             ; put it back and get the bytes read
                    bcs       SetErrno        ; branch if the read failed
                    tfr       x,d             ; return the number of bytes read
                    rts                       ; return to the caller

* write one line from the stacked buffer to the path in D, up to the
* stacked count. returns the bytes written, or minus one
Writeln             pshs      y               ; save the static data pointer
                    tfr       b,a             ; move the path number for the call
                    ldx       $04,s           ; point at the line
                    ldy       $06,s           ; get the most bytes to write
                    os9       I$WritLn        ; write up to the carriage return
                    puls      x               ; recover the static data pointer
                    exg       x,y             ; put it back and get the bytes written
                    bcs       SetErrno        ; branch if the write failed
                    tfr       x,d             ; return the number of bytes written
                    rts                       ; return to the caller

* common error exit of the system call routines, reached by a branch.
* saves the error code in B as errno and returns minus one
SetErrno            clra                      ; make the error code 16 bits
                    std       <errno          ; save it as the last error
                    ldd       #$FFFF          ; return minus one for failure
                    rts                       ; return to the caller

* create the file at D with the stacked mode. if that fails it deletes
* the file and tries once more. returns the path number, or minus one
* with the error in errno
Creat               tfr       d,x             ; point at the pathlist
                    lda       #WRITE.         ; assume write access only
                    ldb       $03,s           ; get the mode asked for
                    bmi       CreatModeSet    ; branch if the directory bit is set
                    tfr       b,a             ; copy the mode
                    anda      #UPDAT.         ; keep only the read and write access
CreatModeSet        orb       #READ.          ; always let the owner read the file
                    pshs      x,b,a           ; save the pathlist and the modes
                    os9       I$Create        ; create the file
                    puls      u,x             ; recover the modes and the pathlist
                    exg       x,u             ; swap them into their usual registers
                    bcc       CreatOK         ; branch if the file was created
                    pshs      x               ; save the pathlist
                    os9       I$Delete        ; delete any file of that name
                    puls      x               ; recover the pathlist
                    bcs       SetErrno        ; branch if the delete failed
                    tfr       u,d             ; get the modes back
                    os9       I$Create        ; try once more to create the file
                    bcs       SetErrno        ; branch if that failed too
CreatOK             tfr       a,b             ; the path number is the result
                    clra                      ; make it 16 bits
                    rts                       ; return to the caller

* seek the path in D to a sector. the stack holds a pointer to the 24
* bit sector number, an offset below 256 and the seek mode. builds the
* 32 bit position and falls into Lseek
SeekSector          pshs      b,a             ; save the path number
                    ldx       $04,s           ; point at the sector number
                    ldd       ,x              ; get its upper two bytes
                    std       $04,s           ; they are the upper half of the position
                    clrb                      ; a sector starts at byte zero
                    lda       $02,x           ; get the low byte of the sector number
                    addd      $06,s           ; add the offset in the sector
                    std       $06,s           ; that is the lower half of the position
                    puls      b,a             ; recover the path number and go on to seek

* seek the path in D to a 32 bit offset on the stack. the mode is 0
* from the start, 1 from the present position or 2 from the end.
* returns zero, not the position, or minus one
Lseek               tfr       b,a             ; move the path number for the call
                    ldb       $07,s           ; get where the offset counts from
                    ldx       $02,s           ; get the upper half of the offset
                    ldu       $04,s           ; get the lower half
                    decb                      ; is it from the present position
                    bne       SeekTestEnd     ; branch if not
                    ldb       #SS.Pos         ; ask for the file position
                    os9       I$GetStt        ; get it from the file manager
                    bcs       SetErrno        ; branch if that failed
                    bra       SeekAddOffset   ; go and add the offset

SeekTestEnd         decb                      ; is it from the end of the file
                    bne       SeekToPosition  ; branch if not as it is from the start
                    ldb       #SS.Size        ; ask for the file size
                    os9       I$GetStt        ; get it from the file manager
                    bcs       SetErrno        ; branch if that failed
SeekAddOffset       exg       d,u             ; get the lower half and keep the path number
                    addd      $04,s           ; add the lower half of the offset
                    exg       d,u             ; put back the sum and the path number
                    exg       d,x             ; get the upper half and keep the path number
                    adcb      $03,s           ; add the upper half of the offset with carry
                    adca      $02,s           ; through its high byte
                    exg       d,x             ; put back the sum and the path number
SeekToPosition      os9       I$Seek          ; move to that position
                    bcs       SetErrno        ; branch if that failed
                    clra                      ; return zero for success
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

* delete the file at D. returns zero, or minus one with the error in
* errno
Unlink              tfr       d,x             ; point at the pathlist
                    os9       I$Delete        ; delete the file
                    bcs       SetErrno        ; branch if that failed
                    clra                      ; return zero for success
                    clrb                      ; in both bytes
                    rts                       ; return to the caller

* end the program with the status in B
ExitProcess         os9       F$Exit          ; end the program with that status

* return the process number in D
Getpid              bsr       GetIds          ; ask who we are
                    tfr       a,b             ; the process number is the result
                    clra                      ; make it 16 bits
                    rts                       ; return to the caller

* return the process number in A and the user number in X
GetIds              pshs      y               ; save the static data pointer
                    os9       F$ID            ; get the process number and user number
                    tfr       y,x             ; hand back the user number
                    puls      y               ; recover the static data pointer
                    rts                       ; return to the caller

name                equ       *               ; the module name starts here
                    fcs       /dcheck/        ; module name
                    fcb       edition         ; edition number

* check the device of a raw disk pathlist at X. with an @ it opens the
* device directory and exits the program if it is not RBF. other
* failures return carry set and the error in B. without an @ it
* returns at once. A, X and Y are kept
ProbeRBF            pshs      a,x,y           ; save the registers the caller needs
                    tfr       x,y             ; start at the front of the pathlist
probeloop@          lda       ,y              ; get the next character
                    beq       probeok@        ; branch if there is no raw disk mark
                    cmpa      #'@             ; is it the raw disk mark
                    beq       proberaw@       ; branch if so
                    leay      1,y             ; step past the character
                    bra       probeloop@      ; look at the next one
proberaw@           clr       ,y              ; end the pathlist before the mark
                    pshs      y               ; save where the mark was
                    lda       #DIR.+READ.     ; open the root directory for reading
                    os9       I$Open          ; open the device
                    bcs       proberestore@   ; branch if that failed
                    lbsr      RequireRBF      ; make sure it is an RBF device
                    pshs      b,cc            ; save the error code and carry
                    os9       I$Close         ; close the path again
                    puls      b,cc            ; recover the error code and carry
proberestore@       puls      y               ; recover where the mark was
                    pshs      cc              ; save the carry
                    lda       #'@             ; get the raw disk mark
                    sta       ,y              ; put it back in the pathlist
                    puls      cc              ; recover the carry
                    bcc       probedone@      ; branch if the device is good
                    cmpb      #E$BTyp         ; is it the wrong kind of device
                    bne       probeerror@     ; branch if it is some other error
                    os9       F$Exit          ; exit with that error
probeerror@         coma                      ; set carry for an error
probedone@          puls      a,x,y,pc        ; restore the registers and return
probeok@            clrb                      ; clear carry as there is nothing to check
                    puls      a,x,y,pc        ; restore the registers and return
                    use       rbfguard.asm    ; include shared definitions or implementation
                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
