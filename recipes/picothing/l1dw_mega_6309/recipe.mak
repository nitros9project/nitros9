# Pico-Thing Level 1 "mega" recipe, HD6309 native (DriveWire boot).
#
# As l1dw_mega but assembled in HD6309 native mode: a DriveWire boot of
# the expanded payload.  See ../l1dw/recipe.mak (DriveWire boot) and
# ../mega.mak (payload).

include ../l1dw/recipe.mak
include ../mega.mak

RECIPE = picothing_dw_mega
