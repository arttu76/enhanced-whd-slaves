; RoboCop 3 enhanced slave: the program DRIVING.3D

H_DRIVING = $0a240d00		; directory hash of the name "DRIVING.3D"

; Stage 2: fields for one step of the logic = one frame on the Amiga 500 with the
; original slave. Measured in play (cockpit view, gas and steering, 1500 fields, 160
; frames): median 9, spread 8 (33 frames), 9 (63), 10 (48), 11 (11), 12 (4), 15 (1).
; The logic gets this value as "fields in this frame" ($18292). $2231a divides by
; ($18292 - 2), so the value must be 3 or more.
DRV_STEP equ	9

DRV_DRAW = $c0			; long: the screen that the game draws
DRV_SHOW = $1bf3c		; long: the screen that the copper list shows
DRV_NEXT = $1bf40		; long: the screen that the game draws (the same as DRV_DRAW)
DRV_COP2 = $1785c		; long: the second copper list (it tells the view)
DRV_NEW	= $20c9c		; 3 longs: position of the player
DRV_OLD	= $20ca8		; 3 longs: position of the player in the last frame
DRV_KIND = $1d1f2		; byte: memory of the machine, "N" = no second half megabyte
DRV_HEAP = $1d15a		; long: free pointer of the second heap of the game
DRV_HEND = $1d156		; long: end of that heap
DRV_PLAY = $d0000		; the music routine is loaded here, inside that heap

	IFND	DRVSTEP			; for measurements: 1 = pacing and clear only,
DRVSTEP	= 9			; 2 = and the walls, 3 = and the text, 4 = and small
				; routines, 9 = all
	ENDC
	IFND	DRV3				; -DDRV3=0: no third screen
DRV3	= 1
	ENDC

; The program is in memory at $17000. Patch it if it is the known version.
Driving
	cmp.l	#$4eb90001,$1721e	; jsr $19dda
	bne.w	.rts
	cmp.l	#$00018f14,$17226	; jsr $18f14
	bne.w	.rts
	cmp.l	#$4eb90001,$17106	; jsr $18ae6
	bne.w	.rts
	cmp.l	#$8ae64eb9,$1710a
	bne.w	.rts
	cmp.l	#$0c39004e,$1d0d6	; the memory routine: cmp.b #"N",$1d1f2
	bne.w	.rts
	cmp.l	#$41fa113c,$18ee6	; the routine that writes the screen to the copper list
	bne.w	.rts
	cmp.l	#$4a790002,$2943e	; tst.w $294d0
	bne.w	.rts
	cmp.l	#$41f90002,$23aba	; lea $23bee,a0
	bne.w	.rts
	cmp.l	#$3bee43f9,$23abe
	bne.w	.rts
	cmp.l	#$48e73014,$2b4ca	; movem.l d2-d3/a3/a5,-(sp)
	bne.w	.rts
	cmp.l	#$4a390002,$2b568	; tst.b $2bb22
	bne.w	.rts
	cmp.l	#$4a390001,$19b32	; tst.b $17854
	bne.w	.rts
	cmp.l	#$e848e849,$270c2	; lsr.w #4,d0, lsr.w #4,d1
	bne.w	.rts
	cmp.l	#$90a90022,$229b4	; sub.l 34(a1),d0
	bne.w	.rts
	cmp.l	#$3e0048c7,$25b0e	; move.w d0,d7, ext.l d7
	bne.w	.rts
	cmp.l	#$43f90003,$26ee6	; lea $39e74,a1
	bne.w	.rts
	cmp.l	#$48e7c080,$26f2c	; movem.l d0-d1/a0,-(sp)
	bne.w	.rts
	cmp.l	#$4a806602,$2004e	; tst.l d0, bne.s
	bne.w	.rts
	cmp.l	#$4cd10007,$2003e	; movem.l (a1),d0-d2
	bne.w	.rts
	lea	DsSites(pc),a0		; stage 2: the calls of the main loop
.site	move.l	(a0)+,d0
	beq.s	.sok
	move.l	d0,a1
	cmp.w	#$4eb9,(a1)+
	bne.w	.rts
	move.l	(a0)+,d0
	cmp.l	(a1),d0
	bne.w	.rts
	bra.s	.site
.sok
	bsr.w	LineOn			; the line routine of the CPU (line.s)
	lea	drv3rd(pc),a0
	clr.l	(a0)
	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)
	bsr.w	DsInit			; stage 2 (drvstep.s part of this file)

	IF	DRVSTEP>=3
	lea	$2b568,a0		; the text routines, to fast memory
	lea	$2ba5c,a1
	bsr.w	Shadow
	lea	$2b568,a0		; message
	bsr.w	ShadowEntry
	lea	$2b6ee,a0		; text
	bsr.w	ShadowEntry
	lea	$2b78c,a0		; one character
	bsr.w	ShadowEntry
	ENDC

	IF	DRVSTEP>=4
	lea	$19b32,a0		; the masked copy of the top of the wheel
	lea	$19bc6,a1
	bsr.w	Shadow
	lea	$19b32,a0
	bsr.w	ShadowEntry

	IF	DRVSTEP<5
	lea	$270c2,a0		; one step of a traffic car
	lea	$270fe,a1
	bsr.w	Shadow
	lea	$270c2,a0
	bsr.w	ShadowEntry
	ENDC

	lea	$229b4,a0		; distance of two points
	lea	$229d6,a1
	bsr.w	Shadow
	lea	$229b4,a0
	bsr.w	ShadowEntry

	lea	$25b0e,a0		; angle of a direction (the traffic cars use it)
	lea	$26178,a1
	bsr.w	Shadow
	lea	$25b0e,a0
	bsr.w	ShadowEntry
	ENDC

; The walk through the tree of the map ($2004e, three times in each frame). It writes
; the bounds of the view into its own compare instructions, through "lea (pc)", so
; the copy changes the copy. The game has no cache flush for this (the changed
; instructions are far back in time when they run again), and the copy does the same.
	IF	DRVSTEP>=5
	lea	$26ee6,a0		; the loop of the 30 traffic cars and one step of a car.
	lea	$270fe,a1		; For a car near the player the loop has dongle code
	bsr.w	Shadow			; that changes itself ($26f2c-$26fa2): there the copy
	tst.l	d0			; jumps back to the game, and the game does the rest
	beq.s	.cars			; of the cars of this frame.
	lea	$26f2c,a0
	add.l	d0,a0
	move.w	#$4ef9,(a0)+
	move.l	#$26f2c,(a0)
	lea	$26ee6,a0
	bsr.w	ShadowEntry
	lea	$270c2,a0
	bsr.w	ShadowEntry
.cars
	lea	$2003e,a0
	lea	$201ca,a1
	bsr.w	Shadow
	tst.l	d0
	beq.s	.nowalk
	lea	$2010a,a0		; the walk itself, in the copy
	add.l	d0,a0
	lea	drvwalk(pc),a1
	move.l	a0,(a1)
	lea	$200b4,a0		; bsr.s $2010a / movem.l (sp)+,... / rts:
	add.l	d0,a0			; flush first (DrvWalkT)
	move.w	#$4ef9,(a0)+
	pea	DrvWalkT(pc)
	move.l	(sp)+,(a0)+
	move.w	#$4e71,(a0)
	lea	$2004e,a0
	bsr.w	ShadowEntry
.nowalk
	ENDC
.rts	rts

.pl	PL_START
	PL_PS	$17106,DrvAlloc
	PL_PS	$1721e,DrvNoWait
	PL_PS	$17224,DrvSwap
	IF	DRVSTEP>=2
	PL_P	$23aba,DrvWalls
	ENDC
	PL_PS	$2943e,DrvTick
	PL_PS	$1722a,DsTop		; stage 2: keys, the first logic call
	PL_PS	$17236,DsLogic		; the logic calls $25688-$270fe
	PL_PS	$17262,DsPre		; the camera, before the drawing
	PL_PS	$17270,DsPix		; the pixel under the car
	PL_PS	$1737c,DsEnd		; the frame time, at the end of the pass
	IFD	TAPE
	PL_S	$29454,6		; test: the text timer and the input of the
	PL_S	$29480,$294aa-$29480	; interrupt run at the step (DsTape)
	PL_PS	$209be,DTapeLmb		; btst #6,$bfe001
	PL_NOP	$209c4,2
	PL_PS	$209ca,DTapeRmb		; btst #2,$dff016
	PL_NOP	$209d0,2
	PL_PS	$209f0,DTapeJoy		; move.w $dff00a,d1
	PL_PS	$20a24,DTapeJoy
	ENDC
	PL_END

; Frame interrupt: count the field. Replaces "tst.w $294d0".
DrvTick	move.l	a0,-(sp)
	lea	ticks(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f4.w
	ENDC
	move.l	(sp)+,a0
	IFD	TAPE
	cmp.b	d0,d0			; test: the countdown runs at the step
	rts
	ENDC
	tst.w	$294d0
	rts

; The start of the program made its two screens and now loads its files ($18ae6).
; Get a third screen from the second heap of the game, if that heap has the room
; below the music routine. Without a third screen DrvSwap works with two.
DrvAlloc
	movem.l	d0-d2/a0-a1,-(sp)
	lea	drv3rd(pc),a1
	clr.l	(a1)
	IF	DRV3
	cmp.b	#"N",DRV_KIND
	beq.s	.no
	move.l	DRV_HEAP,d0
	cmp.l	#$80000,d0
	blo.s	.no
	add.l	#32800,d0
	cmp.l	DRV_HEND,d0
	bhi.s	.no
	cmp.l	#DRV_PLAY,d0
	bhi.s	.no
	move.l	#32800,d0
	moveq	#1,d2
	jsr	$1d0d6			; the memory routine of the game, a0 = memory
	move.l	a0,(a1)
	ENDC
.no	movem.l	(sp)+,d0-d2/a0-a1
	jmp	$18ae6

; The main loop waited for beam line 255 here ($19dda), directly before the screen
; swap. d0 is what that wait returns.
DrvNoWait
	move.l	#256,d0
	rts

; The screen swap of the main loop ($18f14). The game then clears the new draw screen
; at once, so that screen must not be visible any more.
; With the third screen: the screens go around. The new draw screen is the one that
; was visible before the last swap. It is free when the last swap took effect, and
; that is so after one field (WaitFlip waits only if this frame took less than a
; field). So the main loop does not wait for the beam at all. This is used when the
; game clears the whole draw screen in each frame ($1d2e6). In the other view (second
; copper list $1b738, clear routine $20ebc) the game may keep parts of the picture in
; its two screens, so there the swap is the swap of the game, and then a wait until
; it took effect.
DrvSwap	move.l	drv3rd(pc),d0
	beq.s	.two
	cmp.l	#$1b738,DRV_COP2
	beq.s	.two
	bsr.w	WaitFlip
	bsr.w	SafeBeam
	move.l	DRV_SHOW,d1
	move.l	DRV_NEXT,DRV_SHOW
	move.l	d0,DRV_NEXT
	move.l	d0,DRV_DRAW.w
	lea	drv3rd(pc),a0
	move.l	d1,(a0)
	jmp	$18ee6			; write the visible screen to the copper list
.two	bsr.w	SafeBeam
	jsr	$18f14
	bra.w	WaitFlip

; The test of the player against the boxes of the walls ($23aba). a2 = list of boxes,
; 3 longs each: address of the 4 edge offsets (x min, x max, z min, z max), x, z.
; The end of the list is -1. For each box the game writes the edges into the compare
; instructions of its clip routine ($2b42a), flushes the caches and clips the way of
; the player against the box ($2afec). The clip routine says "no hit" at once when
; both ends of the way are on the same outer side of the box. This routine makes that
; test first and gives only the other boxes to the game.
DrvWalls
	movem.l	d4-d7,-(sp)
	move.l	DRV_NEW,d4
	move.l	DRV_NEW+8,d5
	move.l	DRV_OLD,d6
	move.l	DRV_OLD+8,d7
.loop	cmp.l	#-1,(a2)
	beq.s	.end
	move.l	(a2),a3
	move.l	4(a2),d0
	move.l	d0,d1
	add.l	(a3),d0			; x min
	add.l	4(a3),d1		; x max
	move.l	8(a2),d2
	move.l	d2,d3
	add.l	8(a3),d2		; z min
	add.l	12(a3),d3		; z max
	cmp.l	d0,d4
	bgt.s	.t1
	cmp.l	d0,d6
	ble.s	.skip
.t1	cmp.l	d1,d4
	blt.s	.t2
	cmp.l	d1,d6
	bge.s	.skip
.t2	cmp.l	d3,d5
	blt.s	.t3
	cmp.l	d3,d7
	bge.s	.skip
.t3	cmp.l	d2,d5
	bgt.s	.full
	cmp.l	d2,d7
	ble.s	.skip
.full	movem.l	(sp)+,d4-d7
	lea	$23bee,a0		; the instruction that the patch replaced
	jmp	$23ac0			; the game tests this box and comes back for the next
.skip	lea	12(a2),a2
	bra.s	.loop
.end	movem.l	(sp)+,d4-d7
	rts

; The copy of the walk wrote the bounds into its compare instructions ($20070-$200b0).
; The game does not flush here (it ran with the caches off, or the lines were old).
; With the caches always on, and on a 68040 or 68060 with a copyback data cache, the
; new compares must be flushed before they run. Replaces "bsr.s $2010a / movem.l
; (sp)+,d2-d7/a2-a6 / rts" at $200b4 in the copy.
DrvWalkT
	trap	#6			; flush the caches (CacheFlush)
	pea	.ret(pc)
	move.l	drvwalk(pc),-(sp)
	rts				; bsr to $2010a in the copy
.ret	movem.l	(sp)+,d2-d7/a2-a6
	rts

drvwalk	dc.l	0			; address of $2010a in the copy
drv3rd	dc.l	0			; the third screen, 0 = none

;--------------------------------------------------------------------------------------
; Stage 2: a fixed game speed, and frames between the steps.
;
; The main loop ($171fa) does the logic ($2973e keys, $25688 stolen car, $26ee6 traffic,
; $2026e player, $2180e, $2494a, $21e62, $270fe), then the camera ($2a3e6), the 3D
; picture ($1fcc2), the pixel test under the car ($24502), the dashboard and the texts,
; and the frame time ($17422). A step of the logic is due each DSTEP fields. A pass
; without a step skips the logic calls and only draws. Each frame shows the camera,
; the player, the stolen car and the traffic at a state between the last two steps.
;
; The pixel test $24502 reads the pixel at (160,110) of the screen that is visible,
; which is the frame of the pass before (the original game reads the frame of the
; last step there). So a step starts only when the visible frame shows the true state
; of the last step. When a step is due and the last frame was a blended one, this pass
; draws the true state, and the step comes in the next pass.
;
; The frame interrupt moves the throttle, the steering, the pitch $20cb4 and the
; height $20ca0 in each field ($2090e). These are not interpolated and not written back.
;--------------------------------------------------------------------------------------

DSTEP	= DRV_STEP		; fields for one step
	IFND	JUMP
JUMP	= 2048			; the largest move in a step that is interpolated
	ENDC
TURN	= $3000			; the largest turn in a step that is interpolated
LINES	= 313			; lines of a PAL field
NOBJ	= 33			; moving objects: 3 single ones and 30 traffic cars
OBJSN	= 22			; snapshot of an object: shape, 3 angles, 3 positions
SNAPLEN	= 10+18+NOBJ*OBJSN
NEFF	= 24			; effects (smoke, sparks) that are kept, at most
RLEN	= 36+NEFF*6		; the counters of the drawing part: 33 bytes (DsRTab),
				; a pad byte, the number of effects, the effects

DsSites	dc.l	$1722a,$2973e,$17236,$25688,$17262,$2a3e6,$17270,$24502
	dc.l	$1737c,$17422,0

; After the program is patched: the start state of stage 2.
DsInit	movem.l	d0/a0,-(sp)
	lea	dsvars(pc),a0
	move.w	#(dsvend-dsvars)/2-1,d0
.c	clr.w	(a0)+
	dbf	d0,.c
	lea	dslast(pc),a0
	move.l	ticks(pc),d0
	sub.l	#2*DSTEP,d0
	move.l	d0,(a0)
	lea	dsltrue(pc),a0
	st	(a0)
	lea	dsdur(pc),a0
	move.w	#2*LINES,(a0)
	IFD	KILLTEST
	lea	killn(pc),a0
	clr.l	(a0)
	ENDC
	movem.l	(sp)+,d0/a0
	rts

; d0 = fields, d1 = line: the time now
DsNow	move.l	ticks(pc),d0
	move.l	$dff004,d1
	cmp.l	ticks(pc),d0
	bne.s	DsNow
	lsr.l	#8,d1
	and.l	#$1ff,d1
	rts

; Replaces "jsr $2973e" (keys) directly after the screen swap. Decide if this pass
; does a step.
DsTop	movem.l	d0-d3/a0-a1,-(sp)
	bsr.w	DsNow
	move.l	d0,d2			; the time of the swap. dsdur: the time of a
	move.l	d1,d3			; pass from swap to swap, mean of the last two
	sub.l	dst0f(pc),d0
	cmp.l	#8,d0
	bhi.s	.nodur
	mulu.w	#LINES,d0
	add.l	d3,d0
	sub.l	dst0l(pc),d0
	bmi.s	.nodur
	cmp.l	#8*LINES,d0
	bhi.s	.nodur
	add.w	dsdur(pc),d0
	lsr.w	#1,d0
	lea	dsdur(pc),a0
	move.w	d0,(a0)
.nodur	lea	dst0f(pc),a0
	move.l	d2,(a0)
	move.l	d3,dst0l-dst0f(a0)
	; The field in which the display shows the frame of this pass: after the swap
	; at the top of the next pass (WaitFlip there: at least a field after the swap
	; of this pass).
	move.l	d3,d0
	add.w	dsdur(pc),d0
	divu.w	#LINES,d0
	ext.l	d0
	add.l	d2,d0
	move.l	flipat(pc),d1
	addq.l	#1,d1
	cmp.l	d1,d0
	bhs.s	.f1
	move.l	d1,d0
.f1	addq.l	#1,d0
	lea	dsfp(pc),a0
	move.l	d0,(a0)
	lea	dsstep(pc),a1
	sf	(a1)
	sf	dsforce-dsstep(a1)
	sub.l	dslast(pc),d0		; fields from the last step to that field
	lea	dslast(pc),a0
	IFD	ALLSTEP
	cmp.l	#4*DSTEP,d0		; test: a step in each pass
	shs	dsfresh-dsstep(a1)
	bra.s	.new
	ELSE
	cmp.l	#DSTEP,d0
	ble.w	.nostep			; the frame shows a state up to the last step
	tst.b	dsltrue-dsstep(a1)
	bne.s	.due
	st	dsforce-dsstep(a1)	; the visible frame is not the true state
	bra.w	.nostep
.due	cmp.l	#2*DSTEP,d0
	ble.s	.add
	cmp.l	#4*DSTEP,d0		; late, or after a pause: a new start
	shs	dsfresh-dsstep(a1)
	bra.s	.new
.add	add.l	#DSTEP,(a0)
	bra.s	.step
	ENDC
.new	move.l	dsfp(pc),d0		; this frame shows the new step
	sub.l	#DSTEP,d0
	move.l	d0,(a0)
.step	st	(a1)
	lea	dssteps(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f8.w
	ENDC
	IFD	FREEZE
	cmp.l	#FREEZE+1,(a0)		; test: stop before step FREEZE+1
	bne.s	.nofrz
	move.w	#$7fff,$dff09a
	move.l	#$46524f5a,$fc.w	; "FROZ"
.frz	bra.s	.frz
.nofrz
	ENDC
	lea	dscur(pc),a0		; the last step becomes the old state
	lea	dsold(pc),a1
	move.w	#SNAPLEN/2-1,d0
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
	IFD	TAPE
	bsr.w	DsTape
	ENDC
	IFD	KILLTEST
	bsr.w	KillStep
	ENDC
	movem.l	(sp)+,d0-d3/a0-a1
	jmp	$2973e
.nostep	movem.l	(sp)+,d0-d3/a0-a1
	rts

; Replaces "jsr $25688", the first logic call after the clear. A pass without a step
; goes on at $17260 (trap #1, then the camera).
DsLogic	move.b	dsstep(pc),-(sp)
	tst.b	(sp)+
	beq.s	.skip
	jmp	$25688
.skip	addq.l	#4,sp
	jmp	$17260

; Replaces "jsr $24502": the pixel test under the car is logic.
DsPix	move.b	dsstep(pc),-(sp)
	tst.b	(sp)+
	beq.s	.rts
	jmp	$24502
.rts	rts

; Replaces "jsr $2a3e6" (camera) before the 3D picture.
DsPre	movem.l	d0-d7/a0-a6,-(sp)
	move.b	dsstep(pc),d0
	beq.s	.nost
	jsr	$2a3e6			; the camera of the true state, as in the game
	lea	dscur(pc),a1
	bsr.w	DsSnap
	lea	dsfresh(pc),a0
	tst.b	(a0)
	bne.s	.fr
	tst.b	dshave-dsfresh(a0)
	bne.s	.old
.fr	sf	(a0)
	st	dshave-dsfresh(a0)
	lea	dscur(pc),a0		; no old state: no movement
	lea	dsold(pc),a1
	move.w	#SNAPLEN/2-1,d0
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
.old	lea	dspre(pc),a1		; the counters of the drawing part before the
	bsr.w	DsRGet			; frame of this step
	bra.s	.frac
.nost	lea	dspost(pc),a1		; a pass without a step draws the same counters
	bsr.w	DsRGet			; as the frame of the step
	lea	dspre(pc),a1
	bsr.w	DsRPut
.frac	moveq	#DSTEP,d7
	IFND	NOBLEND
	IFND	ALLSTEP
	move.b	dsforce(pc),d2
	bne.s	.got
	move.l	dsfp(pc),d0		; fields from the step before the last
	sub.l	dslast(pc),d0
	bpl.s	.f2
	moveq	#0,d0
.f2	cmp.l	d7,d0
	bhs.s	.got
	move.l	d0,d7
.got
	ENDC
	ENDC
	lea	dstrue(pc),a0
	cmp.w	#DSTEP,d7
	seq	(a0)
	move.w	d7,dsfrac-dstrue(a0)
	beq.s	.true
	bsr.w	DsCamSave		; a state between two steps: blend, then the
	bsr.w	DsBlend			; camera of that state
	lea	dsblend(pc),a0
	st	(a0)
	jsr	$2a3e6
	bsr.w	DsCamPut
	bra.s	.x2
.true	move.b	dsstep(pc),d0
	bne.s	.x			; the camera of this step is in place
	bsr.w	DsCamSave
	jsr	$2a3e6
	bsr.w	DsCamPut
.x	moveq	#DSTEP,d7
.x2
	IFD	BLENDLOG
	; Test: for each frame 16 bytes in dslog: field, fields since the step before
	; (6 = true state), player x, stolen car x, x of traffic car 0 and of the
	; object that the 3D picture gets. The long at $e0 is the address of the log,
	; $e4 the number of frames.
	lea	dslogn(pc),a0
	move.l	(a0),d0
	cmp.l	#BLENDLOG,d0
	bhs.s	.nolog
	addq.l	#1,(a0)
	move.l	(a0),$e4.w
	lsl.l	#4,d0
	lea	dslog(pc),a1
	move.l	a1,$e0.w
	add.l	d0,a1
	move.l	ticks(pc),d0
	move.w	d0,(a1)+
	move.w	dsfrac(pc),(a1)+
	move.l	$20c9c,(a1)+
	move.l	$25a1a,(a1)+
	move.l	$39e74+34,(a1)+
.nolog
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	IFD	BLENDLOG
dslogn	dc.l	0
dslog	ds.b	BLENDLOG*16
	ENDC

; Replaces "jsr $17422" at the end of the pass.
DsEnd	movem.l	d0-d2/a0-a2,-(sp)
	lea	dsblend(pc),a0
	tst.b	(a0)
	beq.s	.nb
	sf	(a0)
	bsr.w	DsUnblend		; the true state again
.nb	move.b	dsstep(pc),d0
	bne.s	.st
	lea	dspost(pc),a1
	bsr.w	DsRPut
.st	lea	dsltrue(pc),a0
	move.b	dstrue(pc),(a0)
	lea	dsframes(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f0.w
	ENDC
	movem.l	(sp)+,d0-d2/a0-a2
	jsr	$17422			; the game: frame time, clears the field counter
	move.w	#DSTEP,$18292		; the logic gets DSTEP fields for each step
	moveq	#0,d0
	move.w	$20c92,d0		; speed * fields, as $17422 does
	mulu.w	#DSTEP,d0
	move.w	d0,$20c94
	rts

; The variables of the camera routine $2a3e6 that it changes in each call: the ring of
; the last 4 positions of the player ($2a8d0, index $2a9f0), the turn of the views 10
; and 11 ($2a9f4, $2a9f6) and the nearest point of view 4 ($2ab20).
DsCamSave
	lea	$2a8d0,a0
	lea	dscam(pc),a1
	moveq	#($2a9fc-$2a8d0)/4-1,d0
.c	move.l	(a0)+,(a1)+
	dbf	d0,.c
	move.l	$2ab20,(a1)+
	move.l	$2ab24,(a1)+
	rts
DsCamPut
	lea	$2a8d0,a1
	lea	dscam(pc),a0
	moveq	#($2a9fc-$2a8d0)/4-1,d0
.c	move.l	(a0)+,(a1)+
	dbf	d0,.c
	move.l	(a0)+,$2ab20
	move.l	(a0)+,$2ab24
	rts

; The counters of the drawing part (they advance once in each frame in the game):
; the effects of the 3D picture ($245c0: frame 50(a1) and shape 22(a1) of each), the
; animations at the stolen car ($261ba, $26264), the noise ($1cc0c, $1c7e2, random
; number $1cd36, colour $1a022) and the message pointer ($2b568).
; The number of effects ($24632) can grow between DsRGet and DsRPut: the death of the
; player starts in the text routine ($1ca80 -> $1cb00, after the 3D picture, in each
; pass) and makes an effect there. DsRPut writes back only the effects that DsRGet
; stored. (The release wrote all effects of the new number: the new one got a frame
; 0 from the buffer, then $245c0 took its shape from the long before the shape table
; ($24630), and the engine jumped through that garbage: a hang or an exception.)
; a1 = buffer: store them.
DsRGet	lea	DsRTab(pc),a0
.t	move.l	(a0)+,d0
	beq.s	.eff
	move.l	d0,a2
	move.w	(a0)+,d0
.b	move.b	(a2)+,(a1)+
	subq.w	#1,d0
	bne.s	.b
	bra.s	.t
.eff	addq.l	#1,a1			; pad: the words below are even
	bsr.s	DsNEff
	move.w	d0,(a1)+		; the number of effects now
	bra.s	.e1
.e	move.l	(a0)+,a2
	move.l	22(a2),(a1)+
	move.w	50(a2),(a1)+
.e1	dbf	d0,.e
	rts
; a1 = buffer: put them back
DsRPut	lea	DsRTab(pc),a0
.t	move.l	(a0)+,d0
	beq.s	.eff
	move.l	d0,a2
	move.w	(a0)+,d0
.b	move.b	(a1)+,(a2)+
	subq.w	#1,d0
	bne.s	.b
	bra.s	.t
.eff	addq.l	#1,a1
	bsr.s	DsNEff
	cmp.w	(a1)+,d0		; only the effects that the buffer has: an
	bls.s	.e1			; effect that is new since then keeps its own
	move.w	-2(a1),d0		; shape and frame
	bra.s	.e1
.e	move.l	(a0)+,a2
	move.l	(a1)+,22(a2)
	move.w	(a1)+,50(a2)
.e1	dbf	d0,.e
	rts
; d0 = number of effects, a0 = their list
DsNEff	moveq	#0,d0
	move.w	$24632,d0
	cmp.w	#NEFF,d0
	bls.s	.n
	moveq	#NEFF,d0
.n	lea	$2465c,a0
	rts

DsRTab	dc.l	$1cccc
	dc.w	2
	dc.l	$1c836
	dc.w	2
	dc.l	$1a022
	dc.w	2
	dc.l	$1cd36
	dc.w	4
	dc.l	$2617a
	dc.w	4
	dc.l	$2619a
	dc.w	4
	dc.l	$26178
	dc.w	2
	dc.l	$3aa40+22
	dc.w	4
	dc.l	$3aa6e+22
	dc.w	4
	dc.l	$2bb26
	dc.w	1
	dc.l	$17860
	dc.w	4
	dc.l	0

; The moving objects: shape 22(a1), angles 28(a1), position 34(a1).
DsObjs	dc.l	$39d76			; the stolen car
	dc.l	$39e46,$39e18		; two objects of the scenario
	; then the 30 traffic cars, 66 bytes each, from $39e74

; a1 = buffer: store the state of the step
DsSnap	move.l	$20c9c,(a1)+		; the player: x, z, heading
	move.l	$20ca4,(a1)+
	move.w	$20cb6,(a1)+
	lea	$25a1a,a0		; the stolen car: x, y, z, 3 angles
	moveq	#18/2-1,d0
.s	move.w	(a0)+,(a1)+
	dbf	d0,.s
	moveq	#NOBJ-1,d1
	lea	DsObjs(pc),a2
	move.l	#$39e74-66,d2
.o	cmp.w	#NOBJ-3-1,d1		; the first 3 are single objects
	bgt.s	.single
	add.l	#66,d2
	move.l	d2,a0
	bra.s	.got
.single	move.l	(a2)+,a0
.got	move.l	22(a0),(a1)+
	lea	28(a0),a0
	moveq	#18/2-1,d0
.w	move.w	(a0)+,(a1)+
	dbf	d0,.w
	dbf	d1,.o
	rts

; d7 = fields since the step before the last (0 to DSTEP-1). Write the state
; old + (cur - old) * d7 / DSTEP to the game.
DsBlend	lea	dsold(pc),a2
	lea	dscur(pc),a3
	lea	$20c9c,a0		; the player
	bsr.w	.pos2
	bne.s	.pj
	move.l	d4,$20c9c
	move.l	d5,$20ca4
	addq.l	#8,a2
	addq.l	#8,a3
	bsr.w	.ang
	move.w	d0,$20cb6
	bra.s	.stolen
.pj	lea	10(a2),a2		; a jump: no blend
	lea	10(a3),a3
.stolen	bsr.w	.pos3			; x, y, z of the stolen car
	bne.s	.sj
	movem.l	d4-d6,$25a1a
	lea	12(a2),a2
	lea	12(a3),a3
	bsr.w	.ang
	move.w	d0,$25a26
	bsr.w	.ang
	move.w	d0,$25a28
	bsr.w	.ang
	move.w	d0,$25a2a
	bra.s	.objs
.sj	lea	18(a2),a2
	lea	18(a3),a3
.objs	moveq	#NOBJ-1,d3
	lea	DsObjs(pc),a4
	move.l	#$39e74-66,a5
.o	cmp.w	#NOBJ-3-1,d3		; the first 3 are single objects
	bgt.s	.single
	lea	66(a5),a5
	move.l	a5,a1
	bra.s	.got
.single	move.l	(a4)+,a1
.got	move.l	(a3)+,d0		; the shape
	cmp.l	(a2)+,d0
	bne.s	.oj			; a new object in this slot: no blend
	lea	6(a2),a2
	lea	6(a3),a3
	bsr.s	.pos3
	lea	-6(a2),a2
	lea	-6(a3),a3
	bne.s	.oj
	movem.l	d4-d6,34(a1)
	bsr.s	.ang
	move.w	d0,28(a1)
	bsr.s	.ang
	move.w	d0,30(a1)
	bsr.s	.ang
	move.w	d0,32(a1)
	lea	12(a2),a2
	lea	12(a3),a3
	bra.s	.on
.oj	lea	18(a2),a2
	lea	18(a3),a3
.on	dbf	d3,.o
	rts

; positions: a2/a3 at x (and z 8 bytes later for .pos2). d4, d5 (, d6) = blended.
; Returns NE when one moved more than JUMP.
.pos2	move.l	(a2),d1
	move.l	(a3),d0
	bsr.s	.lin
	bne.s	.r
	move.l	d0,d4
	move.l	4(a2),d1
	move.l	4(a3),d0
	bsr.s	.lin
	bne.s	.r
	move.l	d0,d5
	cmp.b	d0,d0			; EQ
.r	rts
.pos3	move.l	(a2),d1
	move.l	(a3),d0
	bsr.s	.lin
	bne.s	.r
	move.l	d0,d4
	move.l	4(a2),d1
	move.l	4(a3),d0
	bsr.s	.lin
	bne.s	.r
	move.l	d0,d5
	move.l	8(a2),d1
	move.l	8(a3),d0
	bsr.s	.lin
	bne.s	.r
	move.l	d0,d6
	cmp.b	d0,d0			; EQ
	rts
; d1 = old, d0 = new: d0 = old + (new - old) * d7 / DSTEP, EQ. Or NE for a jump.
.lin	sub.l	d1,d0
	cmp.l	#JUMP,d0
	bgt.s	.far
	cmp.l	#-JUMP,d0
	blt.s	.far
	muls.w	d7,d0
	divs.w	#DSTEP,d0
	ext.l	d0
	add.l	d1,d0
	cmp.b	d0,d0			; EQ
	rts
.far	moveq	#1,d0			; NE
	rts
; next angle word: d0 = blended, a multiple of 64. A large turn is not blended.
.ang	move.w	(a3)+,d0
	move.w	(a2)+,d1
	sub.w	d1,d0
	cmp.w	#TURN,d0
	bgt.s	.anew
	cmp.w	#-TURN,d0
	blt.s	.anew
	muls.w	d7,d0
	divs.w	#DSTEP,d0
	add.w	d1,d0
	and.w	#-64,d0
	rts
.anew	move.w	-2(a3),d0
	rts

; The true state of the last step back to the game. The 3D picture wrote the blended
; player into its object $39d48 and the position of each effect from its parent:
; write them again from the true state, as the game had them.
DsUnblend
	movem.l	d2/a2,-(sp)
	lea	dscur(pc),a1
	move.l	(a1)+,$20c9c
	move.l	(a1)+,$20ca4
	move.w	(a1)+,$20cb6
	lea	$25a1a,a0
	moveq	#18/2-1,d0
.s	move.w	(a1)+,(a0)+
	dbf	d0,.s
	moveq	#NOBJ-1,d1
	lea	DsObjs(pc),a2
	move.l	#$39e74-66,d2
.o	cmp.w	#NOBJ-3-1,d1		; the first 3 are single objects
	bgt.s	.single
	add.l	#66,d2
	move.l	d2,a0
	bra.s	.got
.single	move.l	(a2)+,a0
.got	addq.l	#4,a1			; the shape is not changed
	lea	28(a0),a0
	moveq	#18/2-1,d0
.w	move.w	(a1)+,(a0)+
	dbf	d0,.w
	dbf	d1,.o
	move.w	$2a9f2,d0		; the views where $1fcc2 writes the player object
	cmp.w	#3,d0
	beq.s	.nopl
	cmp.w	#6,d0
	beq.s	.nopl
	cmp.w	#7,d0
	beq.s	.nopl
	cmp.w	#8,d0
	beq.s	.nopl
	lea	$39d48,a0
	move.w	$20cb4,d0
	and.w	#-64,d0
	move.w	d0,28(a0)
	move.w	$20cb6,d0
	and.w	#-64,d0
	move.w	d0,30(a0)
	move.w	$20cb8,d0
	and.w	#-64,d0
	move.w	d0,32(a0)
	move.l	$20c9c,34(a0)
	move.l	$20ca0,38(a0)
	move.l	$20ca4,42(a0)
.nopl	bsr.w	DsNEff			; the effects: the position of the parent
	bra.s	.e1
.e	move.l	(a0)+,a1
	move.l	46(a1),a2
	move.l	34(a2),34(a1)
	move.l	38(a2),38(a1)
	move.l	42(a2),42(a1)
.e1	dbf	d0,.e
	movem.l	(sp)+,d2/a2
	rts

	IFD	KILLTEST
; Test: KILLTEST=N1 (1 to 9999): the player dies (efficiency 0) at step N1.
; KILLTEST=N2+10000: from step N2 the stolen car has no energy and the player is put on
; it in each step, so that it is defeated (the first car, then the van).
; Called at each step before the logic. KillLoad: the same at each pass of the main
; loop of the original slave (-DPLAIN), from Loaded (RoboCop3.s).
KillStep
	movem.l	d0-d1/a0,-(sp)
	lea	killn(pc),a0
	addq.l	#1,(a0)
	move.l	(a0),d0
	move.l	#KILLTEST,d1
	cmp.l	#10000,d1
	bhs.s	.car
	cmp.l	d1,d0
	blo.s	.x
	tst.b	$17854			; the death has not started yet
	bne.s	.x
	tst.w	$1cc0a
	ble.s	.x
	clr.w	$1cc0a
	bra.s	.x
.car	sub.l	#10000,d1
	cmp.l	d1,d0
	blo.s	.x
	tst.b	$17856			; the end of the scenario has started
	bne.s	.x
	tst.b	$25ab0			; the stolen car is defeated now
	bne.s	.x
	clr.w	$25aae
	move.l	$25a1a,$20c9c
	move.l	$25a1a+8,$20ca4
.x	movem.l	(sp)+,d0-d1/a0
	rts
killn	dc.l	0

; a0 = the file that was loaded. The original slave: a hook at the keys call.
KillLoad
	move.b	enh(pc),d0
	bne.s	.rts
	cmp.l	#$17000,a0
	bne.s	.rts
	cmp.l	#$4eb90002,$1722a
	bne.s	.rts
	cmp.w	#$973e,$1722e
	bne.s	.rts
	cmp.l	#$4eb90001,$1721e	; DRIVING.3D
	bne.s	.rts
	move.w	#$4eb9,$1722a
	pea	KillPass(pc)
	move.l	(sp)+,$1722c
	lea	killn(pc),a1
	clr.l	(a1)
.rts	rts
KillPass
	bsr.w	KillStep
	jmp	$2973e
	ENDC

	IFD	TAPE
; Test: the same input in each run, from the step number. And the parts of the frame
; interrupt that are game logic (countdown, text timer, input $2090e, lights) run here,
; DSTEP times for each step, so that the logic does not depend on the time of a step.
DsTape	movem.l	d0-a6,-(sp)
	move.l	dssteps(pc),d0
	moveq	#127,d1
	and.l	d0,d1
	lea	tapel(pc),a0
	moveq	#0,d2			; gas: steps 0-39 and 60-89 of each 128
	cmp.w	#40,d1
	blo.s	.g
	cmp.w	#60,d1
	blo.s	.ng
	cmp.w	#90,d1
	bhs.s	.ng
.g	moveq	#1,d2
.ng	move.b	d2,(a0)+
	moveq	#0,d2			; brake: steps 110-117
	cmp.w	#110,d1
	blo.s	.nb
	cmp.w	#118,d1
	bhs.s	.nb
	moveq	#1,d2
.nb	move.b	d2,(a0)+
	moveq	#0,d2			; steering: right at 50, left at 75, back at 100
	cmp.w	#50,d1
	bne.s	.s1
	moveq	#24,d2
.s1	cmp.w	#75,d1
	bne.s	.s2
	moveq	#-48,d2
.s2	cmp.w	#100,d1
	bne.s	.s3
	moveq	#24,d2
.s3	move.b	d2,(a0)+		; tapedx
	moveq	#DSTEP-1,d7
.f	move.w	d7,-(sp)
	tst.w	$294d0
	beq.s	.f1
	subq.w	#1,$294d0
.f1	jsr	$2ba5c
	jsr	$19f24
	tst.w	$80a
	bne.s	.mouse
	jsr	$203c4
	bra.s	.f2
.mouse	jsr	$2090e
.f2	jsr	$2453e
	lea	tapedx(pc),a0		; the mouse moves in the first field only
	clr.b	(a0)
	move.w	(sp)+,d7
	dbf	d7,.f
	movem.l	(sp)+,d0-a6
	rts

; btst #6,$bfe001: EQ = the left button is down
DTapeLmb	move.l	a0,-(sp)
	lea	tapel(pc),a0
	tst.b	(a0)
	eori.b	#4,ccr			; (a0) not 0: EQ
	move.l	(sp)+,a0
	rts
; btst #2,$dff016: EQ = the right button is down
DTapeRmb	move.l	a0,-(sp)
	lea	taper(pc),a0
	tst.b	(a0)
	eori.b	#4,ccr
	move.l	(sp)+,a0
	rts
; move.w $dff00a,d1: the mouse counters, x moves by tapedx
DTapeJoy	move.l	a0,-(sp)
	lea	tapemx(pc),a0
	move.b	tapedx(pc),d1
	add.b	d1,(a0)
	moveq	#0,d1
	move.b	(a0),d1
	move.l	(sp)+,a0
	rts
tapel	dc.b	0
taper	dc.b	0
tapedx	dc.b	0
tapemx	dc.b	0
	ENDC

	CNOP	0,4
dsvars
dslast	dc.l	0		; the field of the last step
dssteps	dc.l	0		; steps
dsframes dc.l	0		; drawn frames
dst0f	dc.l	0		; field and line of the last DsPre
dst0l	dc.l	0
dsfp	dc.l	0		; the field that shows the frame of this pass
dsfrac	dc.w	0		; fields of the state of this frame, 6 = true
dsdur	dc.w	0		; lines from DsPre to the swap, mean of the last two
dsstep	dc.b	0		; this pass does a step
dsforce	dc.b	0		; this pass draws the true state (the next step is due)
dstrue	dc.b	0		; this pass draws the true state
dsltrue	dc.b	0		; the last frame showed the true state
dsblend	dc.b	0		; the game has a blended state now
dsfresh	dc.b	0		; no old state (first step, or after a pause)
dshave	dc.b	0		; the old state is valid
	EVEN
dsold	ds.b	SNAPLEN
dscur	ds.b	SNAPLEN
dspre	ds.b	RLEN
dspost	ds.b	RLEN
dscam	ds.b	$2a9fc-$2a8d0+8
	EVEN
dsvend
