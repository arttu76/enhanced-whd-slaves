; RoboCop 3 enhanced slave: the line routine of the common code ($8d32), for all programs

; The file "CODE" is in memory and enh is set (Start). If the line routine is the known
; one, LineOn may replace it later. The common code stays in memory for all programs.
LinePatch
	cmp.l	#$e64833c0,$8d32
	bne.s	.rts
	cmp.l	#$00008d26,$8d36
	bne.s	.rts
	move.l	a0,-(sp)
	lea	lineok(pc),a0
	st	(a0)
	move.l	(sp)+,a0
.rts	rts

; The patch routine of a program calls LineOn if LineCPU is not slower for it. Loaded
; calls LineOff before each program file at $17000 is patched, so a program that does
; not call LineOn (or an unknown one) has the routine of the game. Both keep all
; registers and do not flush (Loaded flushes after the patch routine).
LineOn	move.l	a0,-(sp)
	lea	lineok(pc),a0
	tst.b	(a0)
	beq.s	.rts
	IFD	NOLINE			; test: NOLINE = the routine of the game for all
	bra.s	.rts
	ENDC
	move.w	#$4ef9,$8d32
	lea	LineCPU(pc),a0
	move.l	a0,$8d34
.rts	move.l	(sp)+,a0
	rts

LineOff	move.l	a0,-(sp)
	lea	lineok(pc),a0
	tst.b	(a0)
	beq.s	.rts
	move.l	#$e64833c0,$8d32	; lsr.w #3,d0 / move.w d0,$8d26
	move.l	#$00008d26,$8d36
.rts	move.l	(sp)+,a0
	rts

lineok	dc.b	0,0			; not 0: the line routine is the known one

; One step in x. \1 = r or l. a0 = byte, d0 = bit
LINEX	MACRO
	IFC	"\1","r"
	subq.w	#1,d0
	bpl.s	.k\@
	moveq	#7,d0
	addq.l	#1,a0
	ELSE
	addq.w	#1,d0
	cmp.w	#8,d0
	bne.s	.k\@
	moveq	#0,d0
	subq.l	#1,a0
	ENDC
.k\@
	ENDM

; A line in one bitplane. \1 = bset or bclr, \2 = x or y (the long side), \3 = r or l
; (x direction). a0 = byte, d0 = bit, d1 = error value, d2/d3 = steps of the error
; value, d4 = pixels - 1, a2 = distance to the next line
LINEPASS MACRO
.l\@	\1	d0,(a0)
	tst.w	d1
	bmi.s	.s\@
	add.w	d2,d1
	IFC	"\2","x"
	add.l	a2,a0
	ELSE
	LINEX	\3
	ENDC
	bra.s	.m\@
.s\@	add.w	d3,d1
.m\@
	IFC	"\2","x"
	LINEX	\3
	ELSE
	add.l	a2,a0
	ENDC
	dbf	d4,.l\@
	rts
	ENDM

; One step in x for the fast way. \1 = r or l. a0 = word, d0 = bit
LINEFX	MACRO
	IFC	"\1","r"
	subq.w	#1,d0
	bpl.s	.k\@
	jsr	(a3)
	moveq	#15,d0
	addq.l	#2,a0
	ELSE
	addq.w	#1,d0
	cmp.w	#16,d0
	bne.s	.k\@
	jsr	(a3)
	moveq	#0,d0
	subq.l	#2,a0
	ENDC
.k\@
	ENDM

; A line in all bitplanes, the fast way. \1 = x or y (the long side), \2 = r or l
LINEFAST MACRO
.l\@	bset	d0,d6
	tst.w	d1
	bmi.s	.s\@
	add.w	d2,d1
	IFC	"\1","x"
	jsr	(a3)
	add.l	a2,a0
	ELSE
	LINEFX	\2
	ENDC
	bra.s	.m\@
.s\@	add.w	d3,d1
.m\@
	IFC	"\1","x"
	LINEFX	\2
	ELSE
	jsr	(a3)
	add.l	a2,a0
	ENDC
	dbf	d4,.l\@
	jmp	(a3)
	ENDM

; d0 = color * 8, d1/d2 = x and y of the first point, d3/d4 = of the last point.
; The routine of the game draws the line with the blitter, one blit for each bitplane,
; and waits for each blit. This one sets the same pixels with the CPU: the blitter
; starts at the first point, and sets as many pixels as the long side of the line has
; steps, so not the last point. All bitplanes get the same pixels, because the error
; value of the blitter is back at its first value at the end of a blit. The blitter
; registers get the same values as in the game, only no blit starts.
LineCPU	lsr.w	#3,d0
	move.w	d0,$8d26
	cmp.w	d1,d3
	bne.s	.go
	cmp.w	d2,d4
	bne.s	.go
	rts
.go	movem.l	a0/a3-a6,-(sp)
	bsr.w	BlitWait
	move.w	d0,d7			; d7 = color
	move.w	$8d2e,d5		; bytes in a line
	move.w	d5,$dff060
	move.w	d5,$dff066
	move.w	d5,a2
	mulu.w	d2,d5
	move.l	$c0.w,a1
	add.l	d5,a1
	move.w	d1,d0
	lsr.w	#3,d0
	add.w	d0,a1			; a1 = byte of the first pixel in bitplane 0
	moveq	#7,d6
	and.w	d1,d6
	eor.w	#7,d6			; d6 = bit of the first pixel
	moveq	#15,d0
	and.w	d1,d0
	ror.w	#4,d0
	or.w	#$0b08,d0
	move.w	$8d30,d5
	subq.w	#1,d5
	btst	d5,d7			; BLTCON0 as for the last bitplane
	beq.s	.c0
	eor.w	#$00c2,d0
.c0	move.w	d0,a6
	moveq	#0,d5			; d5 = direction: 4 = up, 2 = left, 1 = x is the long side
	sub.w	d2,d4
	bpl.s	.dy
	neg.w	d4
	move.w	a2,d0
	neg.w	d0
	move.w	d0,a2
	addq.w	#4,d5
.dy	sub.w	d1,d3
	bpl.s	.dx
	neg.w	d3
	addq.w	#2,d5
.dx	cmp.w	d3,d4
	bge.s	.ym
	exg	d3,d4
	addq.w	#1,d5
.ym	add.w	d3,d3			; d3 = 2 * short side, d4 = long side
	move.w	d3,$dff062
	move.w	d3,d1
	sub.w	d4,d1
	move.w	d1,$dff052
	move.w	d1,a4			; a4 = first error value
	lea	.oct(pc),a3
	moveq	#0,d0
	move.b	(a3,d5.w),d0
	tst.w	d1
	bpl.s	.pl
	or.w	#$40,d0
.pl	move.w	d1,d2
	sub.w	d4,d2			; d2 = 2 * short side - 2 * long side
	move.w	d2,$dff064
	move.w	#$8000,$dff074
	move.w	#$ffff,$dff072
	move.w	#$ffff,$dff044
	move.w	a6,$dff040
	move.w	d0,$dff042
	subq.w	#1,d4
	cmp.w	#4,$8d30		; the usual screen (4 bitplanes, 8000 bytes apart):
	bne.s	.slow			; one pass for all bitplanes
	cmp.l	#8000,$8d28
	beq.w	.fast
.slow	move.w	d4,a5			; a5 = pixels - 1
	and.w	#3,d5
	add.w	d5,d5
	add.w	d5,d5
	lea	.tab(pc),a3
	add.w	d5,a3			; a3 = the two passes for this direction
	move.w	$8d30,d5
	subq.w	#1,d5			; d5 = bitplanes - 1
.plane	move.l	a1,a0
	move.w	d6,d0
	move.w	a4,d1
	move.w	a5,d4
	move.w	(a3),a6
	lsr.w	#1,d7
	bcc.s	.do
	move.w	2(a3),a6
.do	jsr	.tab(pc,a6.w)
	add.l	$8d28,a1
	dbf	d5,.plane
	movem.l	(sp)+,a0/a3-a6
	rts

.tab	dc.w	.yrc-.tab,.yrs-.tab
	dc.w	.xrc-.tab,.xrs-.tab
	dc.w	.ylc-.tab,.yls-.tab
	dc.w	.xlc-.tab,.xls-.tab
.oct	dc.b	$01,$11,$09,$15,$05,$19,$0d,$1d
.yrc	LINEPASS bclr,y,r
.yrs	LINEPASS bset,y,r
.xrc	LINEPASS bclr,x,r
.xrs	LINEPASS bset,x,r
.ylc	LINEPASS bclr,y,l
.yls	LINEPASS bset,y,l
.xlc	LINEPASS bclr,x,l
.xls	LINEPASS bset,x,l

; The fast way. The pixels of one word of the screen are collected in d6 and written
; to the four bitplanes together (LinePut).
; a0 = word, d0 = bit (15 = left), d1 = error value, d2/d3 = its steps, d4 = pixels - 1,
; a2 = distance to the next line, a3 = the write routine for the color
.fast	move.l	a1,d0
	btst	#0,d0
	beq.s	.even
	subq.l	#1,a1
	bra.s	.odd
.even	addq.w	#8,d6
.odd	move.l	a1,a0
	move.w	d6,d0
	and.w	#15,d7
	lsl.w	#5,d7
	lea	LinePut(pc),a3
	add.w	d7,a3
	moveq	#0,d6
	and.w	#3,d5
	add.w	d5,d5
	move.w	.ftab(pc,d5.w),d5
	jsr	.ftab(pc,d5.w)
	movem.l	(sp)+,a0/a3-a6
	rts
.ftab	dc.w	.fyr-.ftab,.fxr-.ftab,.fyl-.ftab,.fxl-.ftab
.fyr	LINEFAST y,r
.fxr	LINEFAST x,r
.fyl	LINEFAST y,l
.fxl	LINEFAST x,l

; Write the collected pixels (d6) of one screen word (a0) to four bitplanes, 32 bytes
; of code for each color. Changes d7, clears d6.
LINEPUT	MACRO
	CNOP	0,32
	tst.w	d6
	beq.s	.r\@
	move.w	d6,d7
	not.w	d7
	IFNE	\1&1
	or.w	d6,(a0)
	ELSE
	and.w	d7,(a0)
	ENDC
	IFNE	\1&2
	or.w	d6,8000(a0)
	ELSE
	and.w	d7,8000(a0)
	ENDC
	IFNE	\1&4
	or.w	d6,16000(a0)
	ELSE
	and.w	d7,16000(a0)
	ENDC
	IFNE	\1&8
	or.w	d6,24000(a0)
	ELSE
	and.w	d7,24000(a0)
	ENDC
	moveq	#0,d6
.r\@	rts
	ENDM

	CNOP	0,32
LinePut
LPC	SET	0
	REPT	16
	LINEPUT	LPC
LPC	SET	LPC+1
	ENDR
	CNOP	0,4
