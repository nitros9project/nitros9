********************************************************************
* rbmem - Wildbits RAM and Flash Driver
*
* Don't be afraid to use the Flash chips!  RT
* In developing this driver an extreme and unrealistic amount of
* Flash write cycles have been carried out for months with no apparent
* effects as of this writing.
*
* On Init, this driver should detect the type of Flash
* 
* SST39VF1681 (K2/2MB)          undergoing testing
* SST39VF040 (JR2/256KB/512KB)  WORKS
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*
*   0/0    ????/??/??   ?
* Original RAM-only rbmem was written by Boisy P. but had no revision notes
*
*   1/1    2025/05/11   R Taylor
* Solid Flash writes, wear-reduction and write efficiency
*
*   1/2    2025/08/25   R Taylor
* Add support for 2MB SST Flash for K2
*
*   1/3    2025/10/15   R Taylor
* Optimizations, significant code reduction
*
*   1/4    2026/09/29   R Taylor
* Temporarily expose Flash on FLASHDIS cores only while detecting,
* reading, erasing or programming the chip.  Preserve every other
* MMU_IO_CTRL bit and restore the caller's interrupt state.

                    use       defsfile

* If 1, during Init the Flash ID is shown on the Wildbits text screen in the bottom right corner (80x30).
fDEBUG              equ       1
MAXDRIVES           equ       4
MMU_SLOT            equ       2
MMU_WINDOW          equ       $2000*MMU_SLOT
MMU_WORKSLOT        equ       MMU_SLOT_0+MMU_SLOT

tylg                set       Drivr+Objct
atrv                set       ReEnt+rev
rev                 set       $01
edition             set       5

                    mod       eom,name,tylg,atrv,ModEntry,size

                    org       DrvBeg
DrvTab              rmb       MAXDRIVES*DRVMEM       ; Drive tables, 1 per drive

CDrvTab             rmb       2
SaveMMU             rmb       1
SaveIO              rmb       1
SaveCC              rmb       1
FlashBlock          rmb       1
CacheBlock          rmb       1
RejectCount         rmb       1
CacheError          rmb       1
IsFlash             rmb       1
EmptySector         rmb       1

size                equ       .

                    fcb       DIR.+SHARE.+PREAD.+PWRIT.+PEXEC.+READ.+WRITE.+EXEC.

name                fcs       /rbmem/
                    fcb       edition

FLASH_ID_2MB_K2A    fdb       $BFC8
FLASH_ID_2MB_K2B    fdb       $BFC9
FLASH_ID_128K_JR2   fdb       $BFD5               SST brand for Jr2
FLASH_ID_256K_JR2   fdb       $BFD6               SST brand for Jr2
FLASH_ID_512K_JR2   fdb       $BFD7               SST brand for Jr2
* ERASE_WAIT retired 2026-08-30: erase completion is now DQ6
* toggle-polled in Erase4KSector (CPU-speed independent) instead of a
* cycle-calibrated delay. See the comment there.


ModEntry            lbra      Init
                    lbra      Read
                    lbra      Write
                    lbra      GetStat
                    lbra      SetStat
                    lbra      Term

* Init routine - only gets called once per driver initialized.
* Called if you INIZ the device as well.
* Entry: Y = Address of device descriptor.
*        U = Device memory area.
* NOTE: All of device memory (Except V.PORT) are cleared to 0's.
Init
                    ldb       #MAXDRIVES          get default # drives
                    pshs      b
                    stb       V.NDRV,u            save it
                    leax      DRVBEG,u            point to drive table start
t@
                    clr       <V.TRAK,x
                    dec       <V.TRAK,x
                    clr       DD.TOT,x
*     Cartridge (128KB) = 1024 total LSNs
* Onboard Flash (512KB) = 2048 total LSNs
                    ldd       #$800
                    std       DD.TOT+1,x
                    leax      DRVMEM,x
                    dec       ,s
                    bne       t@
                    puls      b
  
                    ldd       M$Port+1,y          Get port address in device descriptor
                    std       V.PORT,u            and save to device memory (used by CalcMMUBlock)

                    clr       isFlash,u

                ifgt Level-1
                    lbsr      ReadFlashID         If compatible Flash ID is seen, isFlash is set to 1 or 128
                    lbsr      ShowFlashID         Print the 4-character Flash ID in the bottom right of the 80x30 screen
                    lbsr      AskForCache         OS-9 Level II - only call to request a free 8K block of RAM
                    stb       CacheBlock,u        Save the block #
                else
                    clrb                          No error
                endc
                    rts                           Return with any error from the AskForCache routine

Term                clrb
                    rts


* Subroutine to calculate MMU block number and offset based on the requested sector.
*
* Entry:   Y = Path descriptor pointer.
*          U = Device memory pointer.
*        B:X = LSN to calculate for.
*
* Exit:    A = MMU block number we need to map in.
*          X = Offset within the MMU block to get sector from (always < 8KB).
*          Y = Sector buffer pointer for RBF.
CalcMMUBlock        lda       PD.DRV,y
                    cmpa      V.NDRV,u
                    bhs       drvex@
                    pshs      x,d
                    leax      DrvBeg,u
                    ldb       #DRVMEM
                    lda       PD.DRV,y
                    mul
                    leax      d,x
                    stx       CDrvTab,u
                    puls      x,d
                    cmpb      DD.TOT,x            Test the MSB of the sector number
                    bhi       sectex@             Branch if not 0 (error)
                    pshs      a,x                 Preserve the LSW of the sector number
                    ldx       CDrvTab,u            Point to the drive table
                    ldd       1,s                 Get LSW of sector from stack
                    cmpd      DD.TOT+1,x          Compare against the LSW of the sector to table's number of sectors
                    bhs       cleanex@            Sector number too large, exit with error
                    aslb                          D = D * 2
                    rola
                    aslb                          D = D * 4
                    rola
                    aslb                          D = D * 8
                    rola
                    ora       V.PORT+1,u          Set the block starting bit
                    sta       ,s                  Save the MMU block on the stack
                    clrb                          Calculate the offset within the 8KB block we want
                    lda       2,s                 Get the sector number off of the stack
                    anda      #$1F                Mask out all but what's within the 8KB address offset
                    addd      #MMU_WINDOW         Add the base address of the MMU slot
                    std       1,s                 Save the updated offset back on the stack
                    ldy       PD.BUF,y            Get the sector buffer address
                    puls      pc,x,a              Get the offset and MMU block, then return
cleanex@            leas      3,s                 Clean up the stack
sectex@             comb                          Set the carry
                    ldb       #E$Sect             Load the "bad sector" error
                    rts                           Return
drvex@              comb                          Set the carry
                    ldb       #$F0                Unit error (illegal drive number)
                    rts                           Return

* Entry: B:X = LSN to read (only X will be used).
*          Y = Path descriptor pointer.
*          U = Device memory pointer.
Read                lda       >MMU_WORKSLOT       Save the MMU block number
                    sta       SaveMMU,u
                    pshs      y,x                 Preserve the path descriptor & device memory pointers
                    bsr       CalcMMUBlock        Calculate the MMU block & offset for the sector
                    bcs       ex@                 Branch if error
                ifgt Level-1
                    sta       FlashBlock,u
                endc
                    orcc      #IntMasks
                ifgt Level-1
                ifdef jr                         Original Jr has fixed flash and no FLASHDIS RAM
                    bra       readram@           Copy directly to PD.BUF using the existing TfrSect
                endc
                    lda       FlashBlock,u
                    cmpa      #$40                $40-$9F: onboard Flash and cartridge
                    blo       readram@
                    cmpa      #$A0
                    bhs       readram@
                    lbsr      FlashSector2Cache   copy while Flash is briefly exposed
                    lda       CacheBlock,u        caller buffer may live in FLASHDIS RAM;
                    bsr       TfrSect             copy to it only after RAM is restored
                    bra       readgone@
readram@
                endc
                    bsr       TfrSect             Transfer the sector from the RAM drive to PD.BUF
                ifgt Level-1
readgone@
                endc
                    puls      y,x                 Restore the path descriptor & device memory pointers
                    leax      ,x                  Is this LSN0?
                    bne       CleanRWExit         Branch if not
                    ldx       PD.BUF,y            else get the path descriptor buffer into X
                    ldy       cDrvTab,u           Recall this drive's memory pointer from CalcMMUBlock routine
                    ldb       #DD.SIZ             Set the counter to the size
l@                  lda       ,x+                 Get a byte from the source
                    sta       ,y+                 Save it in the destination
                    decb                          Decrement the counter
                    bne       l@                  Branch of more to do
                    bra       CleanRWExit
ex@                 puls      y,x,pc              Restore registers and return

CleanRWExit         lda       SaveMMU,u
                    sta       >MMU_WORKSLOT       remap in system block 0
                    andcc     #^IntMasks          turn on interrupts and clear carry to indicate no error
                    clrb                          no errors
                    rts

* Entry: B:X = LSN to write.
*          Y = Path descriptor pointer.
*          U = Device memory pointer.
Write               lda       >MMU_WORKSLOT       Get the contents of working slot
                    sta       SaveMMU,u           Save in driver vars
                ifgt Level-1
                    pshs      y,x,d
                    lbsr      ReadFlashID         If compatible Flash ID is seen, isFlash is set to 1 or 128
                    lbsr      ShowFlashID         Print the 4-character Flash ID in the bottom right of the 80x30 screen
                    puls      x,y,d
                endc
                    lbsr      CalcMMUBlock        Calculate the MMU Block & the offset for the sector
                    bcs       x@                  Branch if error
                    orcc      #IntMasks           Mask interrupts
                    exg       x,y                 Make  X = sector buffer pointer, Y= offset within the MMU block
                ifgt      Level-1
                    sta       FlashBlock,u
                    tst       IsFlash,u
                    lbne      TfrFSect
                endc
                    bsr       TfrSect
                    bra       CleanRWExit
x@                  rts


* Transfer data between the RBF sector buffer & the RAM drive image sector buffer.
* Both READ and WRITE (with X,Y swapping between the two) call this routine.
TfrSect             sta       >MMU_WORKSLOT       switch in the working block 
* 6809 - Use StkBlCpy (either system wide or local to driver) ?
                    ldb       #64                 64 sets of 4 bytes to copy
                    pshs      b,u                 save the counter & U
                    leau      ,x                  point U to the source of the copy
l@                  pulu      d,x                 get 4 bytes
                    std       ,y++                save the first two bytes in the sector buffer
                    stx       ,y++                and the next one
                    dec       ,s                  decrement the 4 byte block counter
                    bne       l@                  branch until all 256 bytes are done
                    puls      b,u                 B = 0, restore U
*                    andcc     #^(IntMasks+Carry)  turn on interrupts and clear carry to indicate no error
                    rts                           return

GetStat             clrb
                    rts

SetStat             clrb
                    rts


*  =================================================================================
* |  Everything below this point is for the Flash Writable version of this driver   |
*  =================================================================================

                    ifgt      Level-1

* FLASHDIS is global.  These routines are used only around the individual
* chip bus phases below.  The driver module, system stack and device static
* storage are resident in the low boot blocks, which remain RAM in both modes.
* SaveIO preserves MMU shadow controls and every unrelated MMU_IO_CTRL bit.
FlashEnter          pshs      a
                    tfr       cc,a                caller CC
                    sta       SaveCC,u
                    orcc      #IntMasks            no IRQ may run while $40-$9F changes identity
                    lda       >MMU_IO_CTRL
                    sta       SaveIO,u
                    anda      #^FLASHDIS
                    sta       >MMU_IO_CTRL         $40-$7F Flash, $80-$9F expansion
                    puls      a,pc

FlashLeave          pshs      a
                    lda       SaveIO,u
                    sta       >MMU_IO_CTRL         restore RAM/Flash mode and all other bits
                    lda       SaveCC,u
                    tfr       a,cc
                    puls      a,pc

* The SST39LF010/020/040 and SST39VF010/020/040
* FLASH chips are 128K x8, 256K x8 and 5,124K x8
*
* With A MS -A1 = 0; SST Manufacturer's ID = BFH, is read with A0 = 0,
* SST39LF/VF010 Device ID = D5H, is read with A0 = 1.
* SST39LF/VF020 Device ID = D6H, is read with A0 = 1.
* SST39LF/VF040 Device ID = D7H, is read with A0 = 1.
* ST Manufacturer ID = 00BFH, is read with A0 = 0.
* SST39VF1681 Device ID = C8H, is read with A0 = 1.
* SST39VF1682 Device ID = C9H, is read with A0 = 1.
*
* Translation: The value we read from $6000 contains:
*  MSB = Manufacturer's ID = $BF (Microchip Technology - SST)
*  LSB = Device ID = $DF = 128KB of Flash
*                    $D6 = 256KB of Flash <----- Wildbits Flash cartridge
*                    $D7 = 512KB of Flash
*
* In summary: We better see $BFD6/$BFD7 or $BFC8/$BFC9 as the chip ID.
*
InitCmd             pshs      d
                    lda       V.PORT+1,u
                    anda      #$C0               Align to top of Flash chip
                    tst       isFlash,u
                    bmi       k2@
jr2@                adda      #$02               Chip block $02
                    ldb       #$AA
                    sta       >MMU_WORKSLOT
                    stb       >MMU_WINDOW+$1555  $AA->$5555 on chip
                    lda       V.PORT+1,u
                    anda      #$C0               Align to top of Flash chip
                    inca                         Flash chip block $01
                    ldb       #$55
                    sta       >MMU_WORKSLOT
                    stb       >MMU_WINDOW+$AAA   $55->$2AAA on chip
                    bra       x@
k2@                 ldb       #$AA
                    sta       >MMU_WORKSLOT
                    stb       >MMU_WINDOW+$AAA   $AA->$0AAA on chip
                    ldb       #$55
                    stb       >MMU_WINDOW+$555   $55->$0555 on chip
x@                  puls      d,pc

SendCmd             pshs      d
                    bsr       InitCmd
                    ldb       1,s                Get command byte from stack
                    lda       V.PORT+1,u
                    anda      #$C0               Align to top of Flash chip
                    tst       isFlash,u
                    bmi       k2@
jr2@                adda      #$02               Flash chip block $02
                    sta       >MMU_WORKSLOT
                    stb       >MMU_WINDOW+$1555  $5555 on chip
                    bra       x@
k2@                 sta       >MMU_WORKSLOT
                    stb       >MMU_WINDOW+$AAA   $0AAA on chip
x@                  puls      d,pc

ReadFlashID         pshs      cc
                    orcc      #IntMasks
                    lbsr      FlashEnter
* Save the current work-slot mapping BEFORE any probe. This push must be
* unconditional: the K2-ID match paths branch straight to s@, and s@
* pops it. When the save only happened on the Jr2 probe path, a K2 with
* matching flash ($BFC8/$BFC9) reached s@ one byte short - puls b ate
* the saved CC and puls cc,pc jumped through half the return address
* (dir /f0 crash/freeze before the ID could even be displayed).
                    ldb       >MMU_WORKSLOT
                    pshs      b
                    clr       IsFlash,u
                    dec       IsFlash,u           Test K2 Flash (isFlash is negative)
                    ldb       #$90
                    bsr       SendCmd
                    ldd       >MMU_WINDOW         Get ID of Flash Chip (if using MMU_SLOT_2)
                    tfr       d,x
                    ldb       #$F0
                    bsr       SendCmd
                    cmpx      FLASH_ID_2MB_K2A,pcr
                    beq       s@
                    cmpx      FLASH_ID_2MB_K2B,pcr
                    beq       s@
                    clr       IsFlash,u
                    inc       IsFlash,u           Test Jr2 Flash
                    ldb       #$90
                    bsr       SendCmd
                    ldd       >MMU_WINDOW         Get ID of Flash Chip (if using MMU_SLOT_2)
                    tfr       d,x
                    ldb       #$F0
                    bsr       SendCmd
                    cmpx      FLASH_ID_128K_JR2,pcr
                    beq       s@
                    cmpx      FLASH_ID_256K_JR2,pcr
                    beq       s@
                    cmpx      FLASH_ID_512K_JR2,pcr
                    beq       s@
                    clr       IsFlash,u           No Flash found
s@                  puls      b
                    stb       >MMU_WORKSLOT
                    lbsr      FlashLeave
                    puls      cc,pc

ShowFlashID         lda       #fDEBUG
                    beq       x@
                    pshs      cc
                    orcc      #IntMasks
                    ldb       >MMU_WORKSLOT
                    pshs      b
                    ldb       #TEXT_RAM_BLK       Text screen block #
                    stb       >MMU_WORKSLOT 
                    tfr       x,d
                    lsra                          Do cheap binary to 4-digit HEX ASCII string
                    lsra
                    lsra
                    lsra
                    bsr       Bin2AscHex
                    sta       >MMU_WINDOW+(29*80)+76
                    tfr       x,d
                    anda      #$0f
                    bsr       Bin2AscHex
                    sta       >MMU_WINDOW+(29*80)+77
                    tfr       x,d
                    tfr       b,a
                    lsra                          Do cheap binary to 4-digit HEX ASCII string
                    lsra
                    lsra
                    lsra
                    bsr       Bin2AscHex
                    sta       >MMU_WINDOW+(29*80)+78
                    tfr       x,d
                    tfr       b,a
                    anda      #$0f
                    bsr       Bin2AscHex
                    sta       >MMU_WINDOW+(29*80)+79
                    puls      b
                    stb       >MMU_WORKSLOT
                    puls      cc                  Does this restore CPU interrupt masks?
x@                  rts

Bin2AscHex          anda      #$0f
                    cmpa      #9
                    bls       d@
                    suba      #10
                    adda      #'A'
                    bra       x@
d@                  adda      #'0'
x@                  rts

* 8K block copier, using single MMU slot
* Entry: A = source block
*        B = destination block
* Exit: destination block stays in MMU slot
*       all registers restored

AskForCache         clr       RejectCount,u
afcTry@             ldb       #1                  Flash Write mode needs an 8K swap block of RAM
                    os9       F$AlHRAM             prefer high SRAM: $A0-$FB visible in both modes
                    bcs       afcFail@
                    cmpb      #$40
                    blo       afcGood@
                    cmpb      #$A0
                    blo       afcReject@
                    cmpb      #VICKY_BLK       $A0-$FB remain SRAM with FLASHDIS clear
                    blo       afcGood@
afcReject@
* Keep each rejected block allocated while asking for another, otherwise
* F$AlHRAM would return the same highest free block forever.  At most the
* 96 blocks in $40-$9F are held as one-byte block numbers on the system stack.
                    pshs      b
                    inc       RejectCount,u
                    bra       afcTry@
afcGood@            stb       CacheBlock,u
                    clr       CacheError,u
                    bra       afcRelease@
afcFail@            stb       CacheError,u        preserve the allocator's error while releasing rejects
afcRelease@         tst       RejectCount,u
                    beq       afcReleased@
afcFree@            puls      b                   most recently rejected block number
                    clra
                    tfr       d,x
                    ldb       #1
                    os9       F$DelRAM
                    dec       RejectCount,u
                    bne       afcFree@
afcReleased@        ldb       CacheError,u
                    bne       afcError@
                    ldb       CacheBlock,u
                    andcc     #^Carry
                    rts
afcError@           orcc      #Carry
* (2026-08-30: removed a leftover fDEBUG-era screen poke here that ran
* unconditionally - it wrote the block # into offset $4FF of whatever
* block sat in the work slot at Init, and its commented-out bcc meant
* an F$AllRAM error code would silently become CacheBlock.)
x@                  rts                           Return with any error, otherwise reg.b = cache block

Flash2Cache         pshs      u,x,y,d
                    ldx       #MMU_WINDOW
                    ldy       #4096               2 bytes per iteration = 8192
c@                  ldb       ,s                  get source block from reg.a position on stack
                    stb       >MMU_WORKSLOT 
                    ldu       ,x
                    ldb       1,s                 get destination block from reg.b position on stack
                    stb       >MMU_WORKSLOT 
                    stu       ,x++
                    leay      -1,y
                    bne       c@
                    puls      d,u,x,y,pc

* Copy one 256-byte Flash sector at X into the same offset of CacheBlock.
* Only the safe cache and low system stack are touched while Flash is exposed;
* the caller's PD.BUF is not accessed until FlashLeave restores system RAM.
FlashSector2Cache   pshs      d,x,y
                    lbsr      FlashEnter
                    ldy       #128
fsc@                ldb       FlashBlock,u
                    stb       >MMU_WORKSLOT
                    ldd       ,x
                    pshs      d
                    ldb       CacheBlock,u
                    stb       >MMU_WORKSLOT
                    puls      d
                    std       ,x++
                    leay      -1,y
                    bne       fsc@
                    lbsr      FlashLeave
                    puls      d,x,y,pc

CheckEmpty          pshs      b,y
                    lda       ,y
                    clrb
a@                  anda      ,y+
                    decb
                    bne       a@
                    coma                          $FF becomes $00 which sets CC.Z ?
                    tsta
                    puls      b,y,pc

* Copy 8K Flash block into 8K Cache.
* Copy OS-9 sector into correct spot in 8K Cache.
* Is old OS-9 sector empty?  No, erase the associated 4K Flash sector and write back the 4K Cache sector.
* Is old OS-9 sector empty?  Yes, write only the 256-byte sector back to Flash.

TfrFSect            lda       FlashBlock,u        copy from Flash block to Cache block
                    ldb       CacheBlock,u
                    lbsr      FlashEnter
                    bsr       Flash2Cache
                    lbsr      FlashLeave
                    bsr       CheckEmpty          is the OS-9 sector that's already on Flash empty?
                    sta       EmptySector,u       save empty status
                    pshs      x,y
                    lda       CacheBlock,u
                    lbsr      TfrSect             Write the 256-byte sector into the 8K Cache
                    puls      x,y
                    tst       EmptySector,u
                    beq       c@                  old OS-9 sector is empty, so we just need to write over Only It
                    tfr       y,d                 Y = address of OS-9 256-byte sector within the 8K Cache
                    anda      #$10                compute which half of the 8K Flash block it's in (A12 of address)
                    tfr       d,x               
                    leax      MMU_WINDOW,x        base start of the RAM copy of the new Flash sector to write back
                    lsra                          OS-9 sector on Flash is dirty (used), so we need to rewrite entire 4K Flash sector
                    lsra
                    lsra
                    lsra                          compute 0=1st half of 4K Flash sector, 1=2nd half
                    ldb       FlashBlock,u        what 8K Flash block is the sector in?
                    bsr       Erase4KSector
                    ldy       #4096               at this point X needs to point to the 4K Sector within the 8K Cache
                    bra       w@                  start writing 4K Sector from 8K Cache to Flash
c@                  tfr       y,x                 Y = address of OS-9 256-byte sector within the 8K Cache
                    ldy       #256                write only the OS-9 sector to Flash
w@                  lbsr      FlashEnter
wloop@              ldb       CacheBlock,u
                    stb       >MMU_WORKSLOT
                    lda       ,x
                    ldb       #$A0
                    lbsr      SendCmd
                    ldb       FlashBlock,u
                    stb       >MMU_WORKSLOT
* (2026-08-30) was "ldb ,x": that seeded the verify timeout below from
* an ARBITRARY pre-program flash read - $FF on erased flash gave 255
* polls, but over dirty content B could start at 1-2 and time out
* after a couple of polls (spurious #243 independent of CPU speed).
* clrb gives a deterministic 256-poll bound; the DQ6/DQ7 toggle reads
* below report true completion, so the count is only a hang guard
* (256 polls exceeds the 20us max byte-program time at any clock).
                    clrb
                    sta       ,x+                 REQUIRED: when address changes the data is latched
v@                  cmpa      -1,x
                    cmpa      -1,x                This is not a mistake
                    beq       g@
                    decb
                    bne       v@
                    lda       SaveMMU,u
                    sta       >MMU_WORKSLOT       remap in system block 0
                    lbsr      FlashLeave
                    ldb       #$F3                CRC ERROR - CRC error on read or write verify
                    andcc     #^IntMasks          turn on interrupts and clear carry to indicate no error
                    orcc      #1
                    rts
g@                  leay      -1,y
                    lbne      wloop@
                    lda       SaveMMU,u
                    sta       >MMU_WORKSLOT       remap in system block 0
                    lbsr      FlashLeave
                    andcc     #^IntMasks          turn on interrupts and clear carry to indicate no error
                    clrb                          no errors
                    rts


* 3.3 Sector Erase Operation
* The Sector Erase operation allows the system to erase
* the device on a sector-by-sector basis. The sector
* architecture is based on uniform sector size of
* 4 Kbytes. The Sector Erase operation is initiated by
* executing a six-byte command load sequence for
* Software Data Protection with Sector Erase command
* (30H) and Sector Address (SA) in the last bus cycle.
* The sector address is latched on the falling edge of the
* sixth WE# pulse, while the command (30H) is latched
* on the rising edge of the sixth WE# pulse. The internal
* Erase operation begins after the sixth WE# pulse. The
* End-of-Erase can be determined using either Data#
* Polling or Toggle Bit methods. See Figure 7-6 for timing
* waveforms. Any commands written during the Sector
* Erase operation will be ignored.
* During an internal Erase operation, any attempt to read
* DQ7 will produce a '0'. Once the internal Erase
* operation is completed, DQ7 will produce a '1'. The
* Data# Polling is valid after the rising edge of fourth
* WE# (or CE#) pulse for Program operation. For Sector
* or Chip Erase, the Data# Polling is valid after the rising
* edge of sixth WE# (or CE#) pulse.

Erase4KSector       pshs      x,b,a               reg.b = block num to erase
                    lbsr      FlashEnter
                    ldb       #$80
                    lbsr      SendCmd
                    lbsr      InitCmd
                    lda       #$50                Sector Erase command for K2
                    tst       IsFlash,u
                    bmi       k2@
                    lda       #$30                Sector Erase command for Jr2
k2@                 ldb       1,s                 get Flash block num from stack
                    stb       >MMU_WORKSLOT       map the Flash block in
                    tst       ,s	          which 4k sector of the 8k block do we erase?
                    bne       u@                  if reg.a = 1 then go erase 2nd sector
                    sta       >MMU_WINDOW         place address of 4k block on the address bus
                    bra       d@                  go to the delay routine
u@                  sta       >MMU_WINDOW+$1000   place address of 4k block on the address bus
* Turbo-proof erase wait (2026-08-30): the old ERASE_WAIT spin was
* calibrated in CPU cycles (~19ms at the stock 6.29MHz clock) against
* the SST39's 18ms TYPICAL / 25ms MAXIMUM sector-erase time - slow
* erases outran it even at stock speed (random #243 during format),
* and any faster CPU clock (turbo) shrinks the wait further. Poll the
* chip instead: DQ6 toggles on every read while an erase is running,
* so two consecutive equal reads mean the erase is truly complete -
* correct at any CPU speed. X only bounds a hang (65536 polls covers
* the 25ms max erase with wide margin at any clock this hardware can
* reach); on timeout the following program-verify reports the error.
d@                  ldx       #0                  poll bound, not a timer
w@                  lda       >MMU_WINDOW         DQ6 toggles on every read while erasing
                    cmpa      >MMU_WINDOW         two equal reads = erase complete
                    beq       e@
                    leax      -1,x
                    bne       w@
e@                  lbsr      FlashLeave
                    puls      a,b,x,pc

Wipe                clrb
                    pshs      cc
                    orcc      #IntMasks
                    lbsr      FlashEnter
                    ldb       #$80
                    lbsr      SendCmd
                    ldb       #$10			Place #$10 (Chip Erase Command) on the data bus
                    lbsr      SendCmd
                    lbsr      FlashLeave
                    puls      cc
x@                  rts                           return

                    endc

                    emod
eom                 equ       *
                    end
