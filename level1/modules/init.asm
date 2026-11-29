********************************************************************
* Init - NitrOS-9 Configuration module
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
* 204      1998/10/12  Boisy G. Pitre
* Original OS-9 L2 Tandy distribution.
*
* 205      1998/10/20  Boisy G. Pitre
* Added CC3IO and Clock sections.
*
* 205r2    1998/10/20  Boisy G. Pitre
* Removed clock information from here.
*
*   1      2003/01/08  Boisy G. Pitre
* Restarted edition number back to 1, removed CMDS/cc3go reference and
* just have cc3go so that in certain cases, cc3go can be in the bootfile,
* and so that ROMmed systems don't have to have a special init module.
*
*          2003/11/05  Robert Gault
* Corrected CC3IO info regards mouse. Changed from fcb to fdb low res/ right
* Corrected OS9Defs to match.
*
*	   2006/07/06	P.Harvey-Smith.
* Conditionally excluded port messages on Dragon Alpha, due to insufficient
* space !
*

                    nam       Init
                    ttl       NitrOS-9 Configuration module

                    ifp1
                    use       defsfile
                    ifgt      Level-1
                    use       cocovtio.d
                    endc
                    endc

tylg                set       Systm+$00
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       1

*
* Usually, the last two words here would be the module entry
* address and the dynamic data size requirement. Neither value is
* needed for this module so they are pressed into service to show
* MaxMem and PollCnt. For example:
* $0FE0,$0015 means
* MaxMem = $0FE000
* PollCnt = $0015
*
                    mod       eom,name,tylg,atrv,$0FE0,$0015

***** USER MODIFIABLE DEFINITIONS HERE *****

*
* refer to
* "Configuration Module Entry Offsets"
* in os9.d
*
start               equ       *
                    fcb       $27                 entries in device table
                    fdb       DefProg             offset to program to fork
                    fdb       DefDev              offset to default disk device
                    fdb       DefCons             offset to default console device
                    fdb       DefBoot             offset to boot module name
                    fcb       $01                 write protect flag (?)
                    fcb       Level               OS level
                    fcb       NOS9VER             OS version
                    fcb       NOS9MAJ             OS major revision
                    fcb       NOS9MIN             OS minor revision
                    ifne      H6309
                    fcb       Proc6309+CRCOff     feature byte #1
                    else
                    fcb       CRCOff              feature byte #1
                    endc
                    fcb       $00                 feature byte #2
                    fdb       OSStr
                    fdb       InstStr
                    fdb       BuildStr
                    fcb       0,0                 reserved

                    ifgt      Level-1
* CC3IO section
                    fcb       Monitor             monitor type
                    fcb       0,1                 mouse info, low res right mouse
                    fcb       $1E                 key repeat start constant
                    fcb       $03                 key repeat delay constant
                    endc

name                fcs       "Init"
                    fcb       edition

DefProg             fcs       "SysGo"
DefDev              fcs       "/DD"
DefCons             fcs       "/Term"
DefBoot             fcs       "Boot"

*
* DragonAlpha boot tracks and the Corsham ROM have no space for descriptive
* strings. Corsham has a fixed 3840-byte payload limit before REL.
*

                    ifeq      dalpha+corsham
OSStr               equ       *
                    fcc       "NitrOS-9/"
                    ifne      H6309
                    fcc       /6309 /
                    else
                    fcc       /6809 /
                    endc
                    fcc       /Level /
                    fcb       '0+Level
                    ifne      NOS9VER
                    fcc       / v/
                    ifgt      NOS9VER/10
                    fcb       '0+(NOS9VER/10)
                    endc
                    fcb       '0+(NOS9VER%10)
                    fcc       /./
                    ifgt      NOS9MAJ/10
                    fcb       '0+(NOS9MAJ/10)
                    endc
                    fcb       '0+(NOS9MAJ%10)
                    fcc       /./
                    ifgt      NOS9MIN/10
                    fcb       '0+(NOS9MIN/10)
                    endc
                    fcb       '0+(NOS9MIN%10)
                    ifne      NOS9RC
                    fcb       C$CR,C$LF
                    fcc       /Release candidate /
                    ifgt      NOS9RC/10
                    fcb       '0+(NOS9RC/10)
                    endc
                    fcb       '0+(NOS9RC%10)
                    else
                    ifne      NOS9SUFFIX
                    use       buildsuffix
                    endc
                    fcb       C$CR,C$LF
                    fcc       /Official release/
                    endc
                    use       builddate
                    else
                    fcb       C$CR,C$LF
                    fcc       /Development version/
                    endc
                    fcb       0

InstStr             equ       *
                    ifne      coco1
                    fcc       "Radio Shack Color Computer"
                    else
                    ifne      deluxe
                    fcc       "Deluxe Color Computer"
                    else
                    ifne      coco2
                    fcc       "Radio Shack Color Computer 2"
                    else
                    ifne      coco2b
                    fcc       "Tandy Color Computer 2"
                    else
                    ifne      coco3
                    fcc       "Tandy Color Computer 3"
                    else
                    ifne      tano
                    fcc       "Tano Dragon (US)"
                    else
                    ifne      d64
                    fcc       "Dragon 64 (UK)"
                    else
                    ifne      dalpha
                    fcc       "Dragon Alpha"
                    else
                    ifne      dplus
                    fcc       "Dragon Plus"
                    else
                    ifne      atari
                    fcc       "Atari XL/XE"
                    else
                    ifne      mc09
                    fcb       $1B                 text in bright blue
                    fcc       "[94mMulticomp09"
                    fcb       $1B
                    fcc       "[0m"
                    else
                    ifne      coco3fpga
                    fcc       "Gary Becker's Coco3FPGA"
                    else
                    ifne      corsham
                    fcc       "Corsham 6809"
                    else
                    ifne      wildbits
                    fcc       "Wildbits"
                    else
                    ifne      picothing
                    fcc       "Pico-Thing"
                    else
                    ifne      immunity
                    fcc       "Color Computer 2 + i-MMU-nity"
                    else
                    fcc       "Unknown Machine"
                    endc                          match IFNE immunity
                    endc                          match IFNE picothing
                    endc                          match IFNE wildbits
                    endc                          match IFNE corsham
                    endc                          match IFNE coco3fpga
                    endc                          match IFNE mc09
                    endc                          match IFNE atari
                    endc                          match IFNE dplus
                    endc                          match IFNE dalpha
                    endc                          match IFNE d64
                    endc                          match IFNE tano
                    endc                          match IFNE coco3
                    endc                          match IFNE coco2b
                    endc                          match IFNE coco2
                    endc                          match IFNE delux
                    endc                          match IFNE coco1
                    fcb       0                   null-terminate the name string
                    else
* DragonAlpha and Corsham: retain valid offsets to an empty string.
OSStr               equ       *
InstStr             equ       *
                    fcb       0                   null-length string
                    endc                          match IFEQ dalpha+corsham
                    ifne      corsham
* Share the empty string; build metadata must not consume ROM space.
BuildStr            equ       OSStr
                    else
BuildStr
                    use       buildinfo
                    fcb       0                   null-length string
                    endc
                    
                    emod
eom                 equ       *
                    end
