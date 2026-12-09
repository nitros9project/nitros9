# CoCo 3 DriveWire-oriented recipe defaults.

RECIPE = coco3_dw
STARTUP = $(NITROS9DIR)/level2/$(PORT)/startup.dw
OS9FORMAT_CMD = $(OS9FORMAT_DW)
DW_BOOT_MODULE ?= boot_dw
DWIO_MODULE ?= dwio.sb
KERNEL_TRACK = rel_80 $(DW_BOOT_MODULE) krn

RBF = rbf.mn rbdw.dr $(DWIO_MODULE) ddx0.dd x1.dd x2.dd x3.dd
SCF = scf.mn vtio.dr co3hires.sb snddrv_cc3.sb joydrv_joy.sb cowin.io \
	term_win80.dt w.dw w1.dw w2.dw w3.dw w4.dw w5.dw w6.dw w7.dw \
	w8.dw w9.dw w10.dw w11.dw w12.dw w13.dw w14.dw w15.dw \
	scdwv.dr n_scdwv.dd n1_scdwv.dd n2_scdwv.dd \
	n3_scdwv.dd n4_scdwv.dd n5_scdwv.dd \
	z1_scdwv.dd z2_scdwv.dd z3_scdwv.dd z4_scdwv.dd \
	z5_scdwv.dd z6_scdwv.dd z7_scdwv.dd \
	scdwp.dr p_scdwp.dd
CLOCK = clock_60hz clock2_dw

CMDS_EXTRA += dw inetd telnet httpd
