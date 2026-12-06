; RoboCop 3 enhanced slave, FLYING.3D stage 2: a fixed game speed, and frames between
; the steps of the game logic. Included by flying.s.
;
; The original main loop ($171ae) does in each pass: swap, logic, camera, render (with
; parts of the logic in it), instruments and texts (with more logic). The logic gets
; the fields of the last frame for the player movement ($173f4: $1ce94, $1d248).
;
; Here a step of the logic is due each STEPF fields. A pass with a step does all of the
; original pass. The logic gets FLY_STEP for the fields (the Amiga 500 frame). A pass without a step only
; draws: FlyTop sends it from the first logic call to the camera call ($17214).
;
; The render of the game holds logic: the target lock ($239a6) reads the view
; position of the objects that the render made, and moves the target box by 2 pixels
; in each call; the end of the scene is tested in the draw of the vehicles ($213c2);
; the explosions count their pictures ($24036); the turrets turn ($21452) and the
; helicopters lose their pitch ($2158c). So a pass with a step first runs the render
; once with the state of the step and without drawing (Light): the engine draw calls
; and the buildings walk do nothing there. All that the logic reads comes from this
; render, as in the original game. Then each frame (with or without a step) is drawn
; with the state between the last two steps, and after the render the slave writes
; back the true state of all that the render can change (FlyRender2). The test build
; DIFFTEST checks that a pass without a step leaves the memory as it was.

STEPF	= FLY_STEP		; fields for one step
FL_JUMP	= 4096			; a larger move in one step is not interpolated
TURNMAX	= $3000			; a larger turn in one step is not interpolated
FL_NOBJ	= 33			; the objects at $4a8e6, 46 bytes each, with
OBJ0	= $4a8e6		; the angles at +28 and the position at +34
FL_SNAPLEN	= 44+FL_NOBJ*18
FL_LINES	= 313			; lines of a PAL field

; ---------------------------------------------------------------------------
; The first logic call of the pass ($171e4, jsr $24cea). Decide if a step is due.
FlyTop	movem.l	d0-d2/a0-a1,-(sp)
	IFD	DIFFTEST
	lea	isdraw(pc),a0
	tst.b	(a0)
	beq.s	.nodm
	move.l	ticks(pc),-(sp)
	bsr.w	DiffMark
	bsr.w	DiffTime
.nodm
	ENDC
	lea	isdraw(pc),a0
	sf	(a0)
	bsr.w	TNow
	lea	ttop(pc),a0		; time of the top of the pass
	move.l	d0,(a0)
	move.w	d1,4(a0)
	move.l	d0,d2			; a slow machine: the last pass took a step or more
	sub.l	lasttop(pc),d2
	lea	lasttop(pc),a0
	move.l	d0,(a0)
	lea	slow(pc),a0
	cmp.l	#STEPF,d2
	shs	(a0)
	moveq	#0,d2			; the field that will show the frame of this pass
	move.w	pre(pc),d2
	add.w	dur(pc),d2
	bsr.w	ShowAt
	move.l	d0,d1
	sub.l	laststep(pc),d1
	lea	laststep(pc),a0
	IFD	ALLSTEP
	bra.s	.now
	ELSE
	tst.b	slow-laststep(a0)
	bne.s	.now			; slow: a step in each pass, as the original
	cmp.l	#STEPF,d1
	blt.s	.nostep
	cmp.l	#2*STEPF,d1
	bge.s	.fresh			; late or after a pause: start again from now
	add.l	#STEPF,(a0)
	bra.s	.step
	ENDC
.fresh	st	fresh-laststep(a0)
.now	move.l	d0,(a0)
.step	lea	stepped(pc),a0
	st	(a0)
	lea	flypre(pc),a0		; the Light render can draw into the screen: the
	clr.l	(a0)			; clear starts its blit again after it
	lea	nsteps(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f8.w
	ENDC
	IFD	FREEZE
	cmp.l	#FREEZE+1,(a0)
	bne.s	.nofrz
	move.w	#$7fff,$dff09a
	move.l	#"FROZ",$fc.w
.frz	bra.s	.frz
.nofrz
	ENDC
	IFD	TAPE
	bsr.w	Tape
	ENDC
	movem.l	(sp)+,d0-d2/a0-a1
	jmp	$24cea

.nostep	lea	stepped(pc),a0
	sf	(a0)
	st	isdraw-stepped(a0)
	IFD	DIFFTEST
	move.l	ticks(pc),-(sp)
	bsr.w	DiffSave
	bsr.w	DiffTime
	ENDC
	movem.l	(sp)+,d0-d2/a0-a1
	move.l	#$17214,(sp)		; to the camera call, past the logic
	rts

; ---------------------------------------------------------------------------
; The camera call ($17214, jsr $1bf2c). With a step: the camera of the game, the new
; state, the Light render. Then (each pass) the state of the frame.
FlyCam	move.l	a0,-(sp)
	lea	stepped(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	beq.s	.frame
	jsr	$1bf2c
	movem.l	d0-d7/a0-a6,-(sp)
	lea	cur(pc),a0		; the last step becomes the old state
	lea	old(pc),a1
	move.w	#FL_SNAPLEN/2-1,d0
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
	lea	cur(pc),a1
	bsr.w	Snap
	lea	fresh(pc),a0
	tst.b	(a0)
	beq.s	.old
	sf	(a0)
	lea	cur(pc),a0		; no old state: no movement
	lea	old(pc),a1
	move.w	#FL_SNAPLEN/2-1,d0
.cp2	move.w	(a0)+,(a1)+
	dbf	d0,.cp2
.old
	IFND	ORIGSTEP
	lea	light(pc),a0		; the render of the step for the logic
	st	(a0)
	jsr	$1bd78
	lea	light(pc),a0
	sf	(a0)
	ENDC
	bsr.w	TNow			; the time of the logic, for the next decision
	lea	ttop(pc),a0
	bsr.w	Since
	cmp.l	#2000,d0
	bls.s	.p1
	move.l	#2000,d0
.p1	add.w	pre(pc),d0
	lsr.w	#1,d0
	lea	pre(pc),a0
	move.w	d0,(a0)
	movem.l	(sp)+,d0-d7/a0-a6
.frame	movem.l	d0-d7/a0-a6,-(sp)
	bsr.w	TNow
	lea	t0(pc),a0		; the start of the frame
	move.l	d0,(a0)
	move.w	d1,4(a0)
	moveq	#0,d2
	move.w	dur(pc),d2
	bsr.w	ShowAt
	sub.l	laststep(pc),d0		; fields from the step to the frame
	bpl.s	.f1
	moveq	#0,d0
.f1	cmp.l	#STEPF,d0
	bls.s	.f2
	moveq	#STEPF,d0
.f2	move.b	slow(pc),d1
	beq.s	.f3
	moveq	#STEPF,d0		; slow: the new state, as the original
.f3
	IFD	NOBLEND
	moveq	#STEPF,d0
	ENDC
	IFD	ORIGSTEP
	moveq	#STEPF,d0
	ENDC
	move.l	d0,d7
	bsr.w	R1Get			; all that the render can change
	bsr.w	Blend
	IFD	BLENDLOG
	; Test build: for each frame 16 bytes: field, fields since the step, step
	; number, player z, x of helicopter 0, z of helicopter 0. $ec = number (max 512).
	lea	blog(pc),a0
	move.l	$ec.w,d0
	cmp.l	#512,d0
	bhs.s	.nolog
	addq.l	#1,$ec.w
	lsl.l	#4,d0
	add.l	d0,a0
	move.w	ticks+2(pc),(a0)+
	move.b	d7,(a0)+
	move.b	stepped(pc),(a0)+
	move.l	$1d000,(a0)+
	move.l	$4acda+34,(a0)+
	move.l	$4acda+42,(a0)+
.nolog
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; The camera of the game calls the engine ($1bf42, lea $185c0,a0 before jsr $7a968).
; Keep the angles d0-d2 of the call.
FlyCamIn
	move.l	a0,-(sp)
	lea	camargs(pc),a0
	move.w	d0,(a0)+
	move.w	d1,(a0)+
	move.w	d2,(a0)
	move.l	(sp)+,a0
	lea	$185c0,a0
	rts

; a2 = 3 words of camera angles: call the camera routine of the engine with the
; position at $185c0, as the game does. Changes no register.
CamCall	movem.l	d0-d7/a0-a6,-(sp)
	move.w	(a2)+,d0
	ext.l	d0
	move.w	(a2)+,d1
	ext.l	d1
	move.w	(a2),d2
	ext.l	d2
	lea	$185c0,a0
	move.l	engcam(pc),a1
	jsr	(a1)
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; The render ($17220, after the flush). It draws the state that Blend wrote. The
; target lock and the end test do nothing in it (FlyTgt, FlyWin). Then the true state
; comes back, also in the camera of the engine.
FlyRender2
	IFD	ORIGSTEP
	jmp	$1bd78
	ELSE
	move.l	a0,-(sp)
	lea	neutral(pc),a0
	st	(a0)
	move.l	(sp)+,a0
	jsr	$1bd78
	movem.l	d0-d7/a0-a6,-(sp)
	lea	neutral(pc),a0
	sf	(a0)
	bsr.w	R1Put
	lea	camargs(pc),a2
	bsr.s	CamCall
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC

FlyTgt	move.l	a0,-(sp)		; jsr $239a6 in the render
	lea	neutral(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.rts
	jmp	$239a6
.rts	rts

FlyEng	move.l	a0,-(sp)		; jsr (draw) in the render
	lea	light(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.rts
	move.l	engdraw(pc),-(sp)
.rts	rts

; a0 = operand of a jsr of the game to the call table of the engine: d0 = the routine.
; The table entry is "jmp stub(pc)", the stub "pea offset.w" and a jump to the code
; that writes entry+offset into the jsr of the caller at the first call.
Bind	move.l	(a0),a0
	move.l	a0,d0
	cmp.w	#$4efa,(a0)
	bne.s	.rts
	move.l	a0,a1
	add.w	2(a0),a1
	addq.l	#2,a1
	cmp.w	#$4878,(a1)
	bne.s	.rts
	move.w	2(a1),a1
	add.l	a1,d0
.rts	rts

FlyScen	move.l	a0,-(sp)		; jsr $1c46c, the buildings, in the render
	lea	light(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.rts
	jmp	$1c46c
.rts	rts

; The end test in the draw of the vehicles ($213a0). a1 = vehicle, d2 = its z.
; Returns Z = 1: no end. Only in the render of the step.
FlyWin	move.l	a0,-(sp)
	lea	neutral(pc),a0
	tst.b	(a0)
	movem.l	(sp)+,a0
	bne.s	.no
	cmpi.w	#0,$17ca4
	beq.s	.no
	cmpi.b	#2,$252e7
	beq.s	.no
	tst.b	$214ee
	bne.s	.no
	cmp.l	#7500,d2
	blt.s	.no
	andi.b	#$fb,ccr
	rts
.no	ori.b	#4,ccr
	rts

; After the render ($1727c, jsr $173f4): the frame time, only with a step.
FlyFT	move.l	a0,-(sp)
	lea	isdraw(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.rts
	jmp	$173f4
.rts	rts

; The collision with the buildings ($17298, jsr $1dfa0): only with a step.
FlyColl	move.l	a0,-(sp)
	lea	isdraw(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.rts
	jmp	$1dfa0
.rts	rts

; The message timer ($172c0, subq.w #1,$17310). It counts only with a step. The call
; is at $172b6, and the routine changes it to nop at the end ($172fe). As there, and
; then a flush: the game has no flush there, and the caches are on.
FlyMsg	addq.l	#4,sp
	move.l	a0,-(sp)
	lea	isdraw(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0
	bne.s	.draw
	subq.w	#1,$17310
	beq.s	.end
.draw	jmp	$172ca
.end	move.l	(sp),a1			; $172fe: the jsr before the return address
	subq.l	#6,a1
	move.w	#$4e71,(a1)+
	move.w	#$4e71,(a1)+
	move.w	#$4e71,(a1)+
	trap	#6			; flush
	rts

; The swap took place (FlySwap): the time of the frame, and the count.
FlyShown
	movem.l	d0-d2/a0,-(sp)
	lea	t0(pc),a0
	bsr.w	Since
	cmp.l	#2000,d0
	bls.s	.d
	move.l	#2000,d0
.d	add.w	dur(pc),d0
	lsr.w	#1,d0
	lea	dur(pc),a0
	move.w	d0,(a0)
	lea	nframes(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f0.w
	move.l	ticks(pc),$f4.w
	ENDC
	movem.l	(sp)+,d0-d2/a0
	rts

	IFD	DIFFTEST
; Test build: the time of the copy and the compare does not count. 4(sp) = ticks
; before. Pops it.
DiffTime
	movem.l	d0/a0,-(sp)
	move.l	ticks(pc),d0
	sub.l	12(sp),d0
	lea	laststep(pc),a0
	add.l	d0,(a0)
	add.l	d0,lasttop-laststep(a0)
	add.l	d0,ttop-laststep(a0)
	movem.l	(sp)+,d0/a0
	move.l	(sp)+,(sp)
	rts
	ENDC

; ---------------------------------------------------------------------------
; Time. d0 = field (ticks), d1 = line in it.
TNow	move.l	ticks(pc),d0
	move.l	$dff004,d1
	cmp.l	ticks(pc),d0
	bne.s	TNow
	lsr.l	#8,d1
	and.l	#$1ff,d1
	rts
; a0 = time (field.l, line.w): d0 = lines from then to now. Changes d1.
Since	bsr.s	TNow
	sub.l	(a0),d0
	cmp.l	#30,d0
	bls.s	.s
	moveq	#30,d0
.s	mulu.w	#FL_LINES,d0
	add.l	d1,d0
	moveq	#0,d1
	move.w	4(a0),d1
	sub.l	d1,d0
	bpl.s	.p
	moveq	#0,d0
.p	rts
; d2 = lines from now to the swap: d0 = the field that shows the frame. The swap
; writes the copper list at line 20 or later, so the next field shows it.
ShowAt	bsr.s	TNow
	add.l	d2,d1
	divu.w	#FL_LINES,d1
	and.l	#$ffff,d1
	add.l	d1,d0
	addq.l	#1,d0
	rts

; ---------------------------------------------------------------------------
; a1 = buffer: store the state that the frames interpolate.
Snap	lea	camargs(pc),a0
	move.w	(a0)+,(a1)+		; 0: angles of the engine camera call
	move.w	(a0)+,(a1)+
	move.w	(a0)+,(a1)+
	move.w	$185b6,(a1)+		; 6: camera angles
	move.w	$185ba,(a1)+
	move.w	$185be,(a1)+
	movem.l	$185c0,d0-d2		; 12: camera position
	movem.l	d0-d2,(a1)
	lea	12(a1),a1
	move.l	$1d004,(a1)+		; 24: player angles (12 bits)
	move.w	$1d008,(a1)+
	move.w	$1c2ee,(a1)+		; 30: camera mode
	movem.l	$1cff8,d0-d2		; 32: player position
	movem.l	d0-d2,(a1)
	lea	12(a1),a1
	lea	OBJ0,a0			; 44: objects
	moveq	#FL_NOBJ-1,d3
.o	movem.l	34(a0),d0-d2
	movem.l	d0-d2,(a1)
	lea	12(a1),a1
	move.l	28(a0),(a1)+
	move.w	32(a0),(a1)+
	lea	46(a0),a0
	dbf	d3,.o
	rts

; d7 = fields from the step to the frame (0 to STEPF). Write old + (cur-old)*d7/STEPF
; to the game, and give the camera to the engine.
Blend	lea	old(pc),a2
	lea	cur(pc),a3
	move.w	30(a3),d0		; camera
	cmp.w	30(a2),d0
	bne.s	.camcur			; the view changed
	moveq	#12,d5
	bsr.w	.far3
	bhi.s	.camcur
	lea	bargs(pc),a0
	moveq	#0,d5
	bsr.w	.angc
	move.w	d0,(a0)+
	moveq	#2,d5
	bsr.w	.angc
	move.w	d0,(a0)+
	moveq	#4,d5
	bsr.w	.angc
	move.w	d0,(a0)
	moveq	#6,d5
	bsr.w	.angc
	move.w	d0,$185b6
	moveq	#8,d5
	bsr.w	.angc
	move.w	d0,$185ba
	moveq	#10,d5
	bsr.w	.angc
	move.w	d0,$185be
	moveq	#12,d5
	bsr.w	.lin
	move.l	d0,$185c0
	moveq	#16,d5
	bsr.w	.lin
	move.l	d0,$185c4
	moveq	#20,d5
	bsr.w	.lin
	move.l	d0,$185c8
	bra.s	.cam
.camcur	lea	bargs(pc),a0		; the camera of the step
	move.l	(a3),(a0)
	move.w	4(a3),4(a0)
	move.w	6(a3),$185b6
	move.w	8(a3),$185ba
	move.w	10(a3),$185be
	move.l	12(a3),$185c0
	move.l	16(a3),$185c4
	move.l	20(a3),$185c8
.cam	lea	bargs(pc),a2
	bsr.w	CamCall
	lea	old(pc),a2
	moveq	#32,d5			; player
	bsr.w	.far3
	bhi.s	.plcur
	moveq	#32,d5
	bsr.w	.lin
	move.l	d0,$1cff8
	moveq	#36,d5
	bsr.w	.lin
	move.l	d0,$1cffc
	moveq	#40,d5
	bsr.w	.lin
	move.l	d0,$1d000
	moveq	#24,d5
	bsr.w	.ang12
	move.w	d0,$1d004
	moveq	#26,d5
	bsr.w	.ang12
	move.w	d0,$1d006
	moveq	#28,d5
	bsr.w	.ang12
	move.w	d0,$1d008
	bra.s	.obj
.plcur	move.l	32(a3),$1cff8
	move.l	36(a3),$1cffc
	move.l	40(a3),$1d000
	move.l	24(a3),$1d004
	move.w	28(a3),$1d008
.obj	lea	OBJ0,a1
	moveq	#44,d5
	moveq	#FL_NOBJ-1,d6
.o	bsr.s	.far3
	bhi.s	.ocur
	bsr.s	.lin
	move.l	d0,34(a1)
	addq.w	#4,d5
	bsr.s	.lin
	move.l	d0,38(a1)
	addq.w	#4,d5
	bsr.s	.lin
	move.l	d0,42(a1)
	addq.w	#4,d5
	bsr.s	.ang
	move.w	d0,28(a1)
	addq.w	#2,d5
	bsr.s	.ang
	move.w	d0,30(a1)
	addq.w	#2,d5
	bsr.s	.ang
	move.w	d0,32(a1)
	addq.w	#2,d5
	bra.s	.onx
.ocur	move.l	(a3,d5.w),34(a1)	; a jump: the state of the step
	move.l	4(a3,d5.w),38(a1)
	move.l	8(a3,d5.w),42(a1)
	move.l	12(a3,d5.w),28(a1)
	move.w	16(a3,d5.w),32(a1)
	add.w	#18,d5
.onx	lea	46(a1),a1
	dbf	d6,.o
	rts

; three longs at d5: hi = one moved more than FL_JUMP
.far3	moveq	#3-1,d1
	move.w	d5,d2
.f	move.l	(a3,d2.w),d0
	sub.l	(a2,d2.w),d0
	bpl.s	.f1
	neg.l	d0
.f1	cmp.l	#FL_JUMP,d0
	bhi.s	.fx
	addq.w	#4,d2
	dbf	d1,.f
	cmp.l	#FL_JUMP,d0		; ls
.fx	rts
; d0 = the long at d5, interpolated (the move is at most FL_JUMP)
.lin	move.l	(a3,d5.w),d0
	sub.l	(a2,d5.w),d0
	muls.w	d7,d0
	divs.w	#STEPF,d0
	ext.l	d0
	add.l	(a2,d5.w),d0
	rts
; d0 = the angle word at d5 (16 bits), interpolated
.ang	move.w	(a3,d5.w),d0
	sub.w	(a2,d5.w),d0
	move.w	d0,d1
	bpl.s	.a1
	neg.w	d1
.a1	cmp.w	#TURNMAX,d1
	bhi.s	.acur
	muls.w	d7,d0
	divs.w	#STEPF,d0
	add.w	(a2,d5.w),d0
	rts
.acur	move.w	(a3,d5.w),d0
	rts
; a camera angle: the sky and ground ($1dca4) and the HUD ($22244) use angle/16 as
; a byte offset into the table of sine and cosine pairs (4 bytes each) without a mask.
; The game keeps these angles at multiples of 64, so a frame between steps rounds to one.
.angc	bsr.s	.ang
	cmp.w	#STEPF,d7
	bhs.s	.c9
	add.w	#32,d0
	and.w	#$ffc0,d0
.c9	rts
; the same for a player angle (12 bits). The game keeps them at multiples of 4 ($1ced4),
; the HUD ($2287c) uses them as table offsets, so a frame between steps rounds too.
.ang12	move.w	(a3,d5.w),d0
	sub.w	(a2,d5.w),d0
	lsl.w	#4,d0
	move.w	d0,d1
	bpl.s	.b1
	neg.w	d1
.b1	cmp.w	#TURNMAX,d1
	bhi.s	.bcur
	muls.w	d7,d0
	divs.w	#STEPF,d0
	asr.w	#4,d0
	add.w	(a2,d5.w),d0
	cmp.w	#STEPF,d7
	bhs.s	.b9
	addq.w	#2,d0
	and.w	#$ffc,d0
.b9	and.w	#$fff,d0
	rts
.bcur	move.w	(a3,d5.w),d0
	rts

; ---------------------------------------------------------------------------
; The memory that the render can change and the logic reads, or that Blend writes:
; camera, player, the objects with the explosions, the player object and its shadow,
; the lists of the explosions, the flash of the cannon. R1Get stores it before the
; frame, R1Put writes it back after the render.
R1List	dc.l	$185b4,$185cc
	dc.l	$1cff8,$1d00c
	dc.l	$1beb2,$1beb4
	dc.l	$24176,$24244
	dc.l	OBJ0,$4b5ea
	dc.l	0
R1Get	movem.l	d0/a0-a3,-(sp)
	lea	R1List(pc),a2
	lea	r1buf(pc),a1
.r	move.l	(a2)+,d0
	beq.s	.x
	move.l	d0,a0
	move.l	(a2)+,a3
.c	move.w	(a0)+,(a1)+
	cmp.l	a3,a0
	blo.s	.c
	bra.s	.r
.x	movem.l	(sp)+,d0/a0-a3
	rts
R1Put	movem.l	d0/a0-a3,-(sp)
	lea	R1List(pc),a2
	lea	r1buf(pc),a1
.r	move.l	(a2)+,d0
	beq.s	.x
	move.l	d0,a0
	move.l	(a2)+,a3
.c	move.w	(a1)+,(a0)+
	cmp.l	a3,a0
	blo.s	.c
	bra.s	.r
.x	movem.l	(sp)+,d0/a0-a3
	rts

	IFD	TAPE
; ---------------------------------------------------------------------------
; Test build: input from the step number. Pointer x and y, the left button (throttle
; up and cannon). The cannon of the interrupt runs here, once for each field of a step.
Tape	movem.l	d0-d1/a0,-(sp)
	move.l	nsteps(pc),d0
	IFD	TAPE3
	IFND	TGT
TGT	= $4aa28			; robot head 2 (a target of the lock)
	ENDC
	; steer at the object TGT with its view position from the last render of a step
	; (the same in each build), the cannon on 3 of 4 steps
	movem.l	d2-d3,-(sp)
	move.w	#160,d1
	move.w	#100,d2
	cmp.l	#30,d0
	blo.s	.a9
	move.w	#TAPE3,d1
	move.w	TGT+18,d3		; z (high word)
	ble.s	.a9
	move.l	TGT+10,d0
	asr.l	#8,d0
	divs.w	d3,d0
	asr.w	#2,d0
	cmp.w	#25,d0
	ble.s	.a1
	moveq	#25,d0
.a1	cmp.w	#-25,d0
	bge.s	.a2
	moveq	#-25,d0
.a2	move.w	#160,d1
	add.w	d0,d1
	move.l	TGT+14,d0
	asr.l	#8,d0
	divs.w	d3,d0
	asr.w	#2,d0
	cmp.w	#12,d0
	ble.s	.a3
	moveq	#12,d0
.a3	cmp.w	#-12,d0
	bge.s	.a4
	moveq	#-12,d0
.a4	sub.w	d0,d2
.a9	move.w	d1,$1d106
	move.w	d2,$1d108
	movem.l	(sp)+,d2-d3
	move.l	nsteps(pc),d0
	lea	tapefire(pc),a0
	cmp.l	#30,d0
	blo.s	.fire
	moveq	#3,d1
	and.w	d0,d1
	sne	(a0)
	bra.s	.t3
	ELSE
	IFD	TAPE2
	; a left circle with a little pitch, the cannon on 3 of 4 steps
	move.w	#160,d1
	cmp.l	#30,d0
	blo.s	.t0
	move.w	#TAPE2,d1
.t0	move.w	d1,$1d106
	move.w	d0,d1
	lsr.w	#3,d1
	and.w	#3,d1
	add.w	#99,d1
	move.w	d1,$1d108
	lea	tapefire(pc),a0
	cmp.l	#30,d0
	blo.s	.fire
	moveq	#3,d1
	and.w	d0,d1
	sne	(a0)
	bra.s	.t3
	ELSE
	moveq	#63,d1
	and.w	d0,d1
	cmp.w	#32,d1
	blo.s	.t1
	eor.w	#63,d1
.t1	sub.w	#16,d1
	muls.w	#3,d1
	add.w	#160,d1
	move.w	d1,$1d106
	moveq	#31,d1
	and.w	d0,d1
	cmp.w	#16,d1
	blo.s	.t2
	eor.w	#31,d1
.t2	sub.w	#8,d1
	add.w	d1,d1
	add.w	#100,d1
	move.w	d1,$1d108
	ENDC
	ENDC
	lea	tapefire(pc),a0
	cmp.l	#30,d0
	blo.s	.fire
	moveq	#3,d1
	and.w	d0,d1
	seq	(a0)
	bra.s	.t3
.fire	st	(a0)
.t3	tst.b	(a0)
	beq.s	.x
	moveq	#STEPF-1,d1
.can	tst.b	$176a4
	bne.s	.x
	move.l	$2256e,a0
	tst.w	(a0)
	beq.s	.x
	movem.l	d1,-(sp)
	pea	.ret(pc)
	movem.l	d0-a6,-(sp)
	jmp	$24a84			; the cannon part of the interrupt
.ret	movem.l	(sp)+,d1
	dbf	d1,.can
.x	movem.l	(sp)+,d0-d1/a0
	rts
TapeLmb	move.l	d0,-(sp)		; Z = 1: the left button is down
	move.b	tapefire(pc),d0
	not.b	d0
	movem.l	(sp)+,d0
	rts
TapeRmb	move.l	d0,-(sp)		; Z = 0: the right button is up
	moveq	#1,d0
	movem.l	(sp)+,d0
	rts
	ENDC

	CNOP	0,4
camargs	dc.w	0,0,0			; angles of the last camera call of the game
bargs	dc.w	0,0,0			; angles of the camera of the frame
engdraw	dc.l	0			; the draw routine of the engine
engcam	dc.l	0			; the camera routine of the engine
	CNOP	0,4
s2vars
laststep dc.l	0			; field at which the last step was due
lasttop	dc.l	0			; field of the top of the last pass
ttop	dc.l	0			; time of the top of this pass
	dc.w	0
t0	dc.l	0			; time of the start of the frame
	dc.w	0
pre	dc.w	0			; lines of the logic in a pass with a step
dur	dc.w	0			; lines from the start of the frame to the swap
nframes	dc.l	0
nsteps	dc.l	0
stepped	dc.b	0			; this pass has a step
isdraw	dc.b	0			; this pass only draws
slow	dc.b	0			; the last pass took a step or more
fresh	dc.b	0			; no old state
neutral	dc.b	0			; in the render of a frame
light	dc.b	0			; in the render of the step (no drawing)
tapefire dc.b	0
	CNOP	0,4
S2VEND
old	ds.b	FL_SNAPLEN
cur	ds.b	FL_SNAPLEN
	IFD	BLENDLOG
blog	ds.b	512*16
	ENDC
r1buf	ds.b	$4b5ea-OBJ0+($185cc-$185b4)+($1d00c-$1cff8)+2+($24244-$24176)
	CNOP	0,4
