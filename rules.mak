# The NitrOS-9 Project
# Project-Wide Rules

# Environment variables are used to specify any directories other
# than the defaults below:
#
#   NITROS9DIR           - base directory of the NitrOS-9 project on your system
#   NITROS9_APPS_DIR     - base directory of the nitros9-apps project
#   LANGUAGES            - base directory of the nitros9-languages project
#
# If the defaults below are fine, then there is no need to set any
# environment variables.

# NitrOS-9 version

include $(NITROS9DIR)/recipes/support/epoch.mak

#################### DO NOT CHANGE ANYTHING BELOW THIS LINE ####################

CC		= c3
OS9		= os9

DEFSDIR		= $(NITROS9DIR)/defs
DSKDIR		= $(NITROS9DIR)/dsks


# If we're using the OS-9 emulator and the *real* OS-9 assembler,
# uncomment the following two lines.
#AS		= os9 /mnt2/src/ocem/os9/asm
#ASOUT		= o=

# Use the cross assembler
#AS		= os9asm -i=$(DEFSDIR)
AS		= lwasm --no-warn=ifp1 --6309 --format=os9 --pragma=pcaspcr,nosymbolcase,condundefzero,undefextern,dollarnotlocal,noforwardrefmax --includedir=$(DEFSDIR)
ASROM		= lwasm --no-warn=ifp1 --6309 --format=raw --pragma=pcaspcr,nosymbolcase,condundefzero,undefextern,dollarnotlocal,noforwardrefmax --includedir=$(DEFSDIR)
ASBIN		= lwasm --no-warn=ifp1 --6309 --format=decb --pragma=pcaspcr,nosymbolcase,condundefzero,undefextern,dollarnotlocal,noforwardrefmax --includedir=$(DEFSDIR)
ASOUT		= -o
ifdef LISTDIR
ASOUT		= --list=$(LISTDIR)/$@.lst --symbols -o
endif
AFLAGS		= -DNOS9VER=$(NOS9VER) -DNOS9MAJ=$(NOS9MAJ) -DNOS9MIN=$(NOS9MIN)
ifdef PORT
AFLAGS		+= -D$(PORT)=1
endif

# RMA/RLINK
ASM		= lwasm --no-warn=ifp1 --6309 --format=obj --pragma=pcaspcr,condundefzero,undefextern,dollarnotlocal,noforwardrefmax,export --includedir=. --includedir=$(DEFSDIR)
LINKER		= lwlink --format=os9
LWAR		= lwar -c

# Commands
MAKDIR		= $(OS9) makdir
RM		= rm -f
MERGE		= cat
MOVE		= mv
ECHO		= echo
CD		= cd
CP		= cp
OS9COPY		= $(OS9) copy -o=0
CPL		= $(OS9COPY) -l
TAR		= tar
CHMOD		= chmod
IDENT		= $(OS9) ident
IDENT_SHORT	= $(IDENT) -s
#UNIX2OS9	= u2o
#OS92UNIX	= o2u
OS9FORMAT	= os9 format -e
OS9FORMAT_SS35	= os9 format -e -t35 -ss -dd
OS9FORMAT_SS40	= os9 format -e -t40 -ss -dd
OS9FORMAT_SS80	= os9 format -e -t80 -ss -dd
OS9FORMAT_DS40	= os9 format -e -t40 -ds -dd
OS9FORMAT_DS80	= os9 format -e -t80 -ds -dd
OS9FORMAT_DW	= os9 format -t29126 -ss -dd
OS9FORMAT_SDC  = os9 format -e -t29126 -ss -dd
OS9FORMAT_SD  = os9 format -t29126 -ss -dd
OS9FORMAT_CART  = os9 format -e -t64 -ss -st16 -sa1
OS9GEN		= os9 gen
OS9RENAME	= os9 rename
OS9ATTR		= os9 attr -q
OS9ATTR_TEXT	= $(OS9ATTR) -npe -npw -pr -ne -w -r
OS9ATTR_EXEC	= $(OS9ATTR) -pe -npw -pr -e -w -r
PADROM		= $(OS9) padrom
MOUNT		= sudo mount
UMOUNT		= sudo umount
LOREMOVE	= sudo losetup -d
LOSETUP		= sudo losetup
LINK		= ln
ifeq ($(OS),W)
SOFTLINK	= $(LINK)	# Special case for Windows
else
SOFTLINK	= $(LINK) -s
endif
ARCHIVE		= zip -D -9 -j
DROP_EXTRA_SPACES = fn() { mv "$$1" "$$1.tmp" && sed 's/  */ /g' "$$1.tmp" > "$$1" && rm "$$1.tmp"; }; fn

# Directories
NITROS9_APPS_DIR ?= $(abspath $(NITROS9DIR)/../nitros9-apps)
LANGUAGES	?= $(abspath $(NITROS9DIR)/../nitros9-languages)
LEVEL1		= $(NITROS9DIR)/level1
LEVEL2		= $(NITROS9DIR)/level2
LEVEL3		= $(NITROS9DIR)/level3
NOSLIB		= $(NITROS9DIR)/lib
CC68L1          = $(LEVEL1)/coco1
CC368L2         = $(LEVEL2)/coco3
CC363L2         = $(LEVEL2)/coco3_6309
CC363L3         = $(LEVEL3)/coco3_6309

# HDD Drive ID's
ID0 = -DITDRV=0
ID1 = -DITDRV=1
ID2 = -DITDRV=2
ID3 = -DITDRV=3
ID4 = -DITDRV=4
ID5 = -DITDRV=5
ID6 = -DITDRV=6
ID7 = -DITDRV=7
SLAVE  = -DITDNS=1
MASTER = -DITDNS=0


# C-Cubed Rules
%.o: %.c
	$(CC) $(CFLAGS) $< -r

%.a: %.o
	lwar -c $@ $?

%: %.o
	$(LINKER) $(LFLAGS) $^ -o$@

%: %.a
	$(LINKER) $(LFLAGS) $^ -o$@

%.o: %.as
	$(ASM) $(AFLAGS) $< $(ASOUT)$@

# File managers
%.mn: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Device drivers
%.dr: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Device descriptors
%.dd: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Subroutine modules
%.sb: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Window device descriptors
%.dw: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Terminal device descriptors
%.dt: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# I/O subroutines
%.io: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# All other modules
%: %.asm
	$(AS) $(AFLAGS) $< $(ASOUT)$@

# Include an optional release file based on the port name that contains
# release variables set... e.g.:
# NOS9VER=26
# NOS9MAJ=1
# NOS9MIN=1
# NOS9RC=1
# NOS9DATE=2026-11-29
# NOS9SUFFIX=
-include $(NITROS9DIR)/release_$(PORT)

ifeq ($(NOS9MAJ),)
  NITROS9VER = DEV
else
  NITROS9VER = v$(NOS9VER).$(NOS9MAJ).$(NOS9MIN)$(NOS9SUFFIX)
endif

NOS9RC ?= 0
AFLAGS += -DNOS9RC=$(NOS9RC)

ifneq ($(strip $(NOS9SUFFIX)),)
  AFLAGS += -DNOS9SUFFIX=1
endif

default: all

.PHONY: buildinfo

init: buildinfo

buildinfo:
	@printf ' fcc "%s"\n' '$(NOS9SUFFIX)' > "$(NITROS9DIR)/defs/buildsuffix"
	@if test -n "$$SOURCE_DATE_EPOCH"; then \
		BUILDDATE="$$( $(BUILD_DATE) +%Y-%m-%d)" || exit 1; \
	else \
		BUILDDATE="$$(git log -1 --format=%as)"; \
	fi; \
	COMMITHASH="$$(git rev-parse --short HEAD)"; \
	BRANCHNAME="$$(git branch --show-current)"; \
	echo " fcc !$${BUILDDATE} ($${COMMITHASH} - $${BRANCHNAME})!" > "$(NITROS9DIR)/defs/buildinfo"; \
	printf ' fcc " %s"\n' "$(if $(strip $(NOS9DATE)),$(NOS9DATE),$${BUILDDATE})" > "$(NITROS9DIR)/defs/builddate";
