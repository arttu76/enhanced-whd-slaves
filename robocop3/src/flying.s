; RoboCop 3 enhanced slave: the program FLYING.3D (the gyropack scenes)
;
; Test builds (tools/bld fly "-DNAME=1 ..."):
; STEP=n    only the steps 1..n (to measure each step), without it all steps
; TESTFIX=1 the frame time that the game logic sees is always 5 fields and the throttle
;           starts at 44, so the game makes the same frames with every step
; TESTBANK=1 the pointer starts at x = 120, so the player flies a left circle
; TESTCLIMB=1 the pointer starts at y = 105, so the player climbs
; Stage 2 (fixed game speed, frames between the steps), see FlyTop:
; FRAMECOUNT drawn frames, fields and steps in the longs at $f0, $f4, $f8
; NOBLEND   steps at the fixed pace, each frame shows the state of the last step
; ALLSTEP   a step in each pass (the logic still gets FLY_STEP fields)
; ORIGSTEP  with ALLSTEP: the pass of the original game (no separate render for the
;           logic, the render keeps what it changes). A control for the state test
; TAPE      input from the step number: pointer, left button (throttle and cannon)
; FREEZE=n  stop before step n+1 with the interrupts off, "FROZ" in the long at $fc
; DIFFTEST  which words the frame part of the main loop changes (see DiffSave)

; Fields for one step of the logic: one frame of FLYING.3D on the Amiga 500 with the
; original slave (-DPLAIN), from $1ce94/$1ce96 of each frame in play with inputs.
; Run 1: 83 frames: 5:8 6:16 7:14 8:30 9:4 10:5 11:6. Run 2: 91 frames, 777 fields:
; 7:8 8:42 9:28 10:11 11:1 12:1. Median 8 in both (mean 8.5), spread 5 to 12.
FLY_STEP equ 8

H_FLYING = $0928b69d		; directory hash of the name "FLYING.3D"

	IFND	STEP
STEP	= 99
	ENDC

FLY_SHOWN = $18dc4		; long: the screen in the copper list
FLY_DRAW = $18dc8		; long: the screen that the game draws (also in $c0)
FLY_COPPER = $1879a		; writes the plane pointers of FLY_SHOWN to the copper list
FLY_SWAP = $187c8		; the screen swap of the game
FLY_WAIT = $18a62		; the field wait of the game
FLY_ALLOC = $1acc2		; d0 = length, d2 = 0: returns a0 = memory from the heap
FLY_HEAPEND = $74adc		; the heap must end below the data file loaded here
FLY_CUR = $1cff8		; 3 longs: position of the player
FLY_OLD = $1d00a		; 3 longs: position of the player one frame ago

; The program is in memory at $17000. Patch it if it is the known version.
Flying	cmp.l	#$4eb90001,$171cc	; jsr $18a62
	bne.w	.rts
	cmp.l	#$8a624eb9,$171d0	; jsr $187c8
	bne.w	.rts
	cmp.l	#$4eb90003,$24a0c	; jsr $319ba
	bne.w	.rts
	cmp.l	#$23c80001,$17100	; move.l a0,$18dc8
	bne.w	.rts
	cmp.l	#$4eb90002,$1e056	; jsr $2474e
	bne.w	.rts
	cmp.l	#$3e3c0005,$31896
	bne.w	.rts
	cmp.l	#$3e3c0005,$318da
	bne.w	.rts
	cmp.l	#$3e3c0005,$31912
	bne.w	.rts
	cmp.l	#$4eb90001,$1721a	; jsr $1c302
	bne.w	.rts
	cmp.l	#$30390001,$1d5d6
	bne.w	.rts
	cmp.l	#$4e414eb9,$17220	; trap #1, jsr $1bd78
	bne.w	.rts
	cmp.w	#$4e44,$17228		; trap #4
	bne.w	.rts
	cmp.l	#$4df90001,$1d5ee	; lea $1d5fa,a6
	bne.w	.rts
	cmp.l	#$23f90004,$171a4	; move.l $4b5ea,$25558
	bne.w	.rts
	cmp.l	#$201f302a,$2166e	; move.l (sp)+,d0 / move.w 2(a2),d0
	bne.w	.rts
	cmp.l	#$32fc4e71,$17302	; move.w #$4e71,(a1)+
	bne.w	.rts
	cmp.l	#$b5ea0002,$171a8
	bne.w	.rts

	bsr.w	LineOn			; the line routine of the CPU (line.s)
	IFGE	STEP-8
	lea	$1bdba,a0		; the engine routines that the game calls
	bsr.w	Bind
	lea	engdraw(pc),a0
	move.l	d0,(a0)
	lea	$1bf4a,a0
	bsr.w	Bind
	lea	engcam(pc),a0
	move.l	d0,(a0)
	lea	s2vars(pc),a0
	moveq	#(S2VEND-s2vars)/2-1,d0
.clr	clr.w	(a0)+
	dbf	d0,.clr
	lea	fresh(pc),a0
	st	(a0)
	IFD	BLENDLOG
	clr.l	$ec.w
	lea	blog(pc),a0
	move.l	a0,$e8.w
	ENDC
	ENDC
	IFD	HCHECK
	clr.l	$d8.w
	clr.l	$dc.w
	clr.l	$e0.w
	clr.l	$e4.w
	ENDC
	lea	flybuf(pc),a0
	clr.l	(a0)
	lea	flypre(pc),a0
	clr.l	(a0)
	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)

	IFGE	STEP-1
	move.l	#CACRF_EnableI|CACRF_EnableD,d0	; the main loop does not do it now
	move.l	d0,d1
	move.l	resload(pc),a2
	jsr	resload_SetCACR(a2)
	ENDC

	IFGE	STEP-5
	lea	$314c6,a0		; the text routines, to fast memory
	lea	$319ba,a1
	bsr.w	Shadow
	lea	$314c6,a0		; typed message
	bsr.w	ShadowEntry
	lea	$3164c,a0		; text
	bsr.w	ShadowEntry
	lea	$316ea,a0		; one character
	bsr.w	ShadowEntry

	lea	$1de06,a0		; the dots on the ground
	lea	$1df60,a1
	bsr.w	Shadow
	lea	$1de06,a0
	bsr.w	ShadowEntry

	lea	$1d526,a0		; sky and ground
	lea	$1dde0,a1
	bsr.w	Shadow
	tst.l	d0
	beq.s	.rts
	lea	$1d5f0,a0		; "lea $1d5fa,a6" is a return address in the part
	add.l	d0,(a0,d0.l)
	lea	$1d542,a0
	bsr.w	ShadowEntry
	lea	$1d5d6,a0
	bsr.w	ShadowEntry
	ENDC

	IFGE	STEP-7
; The walk through the tree of the objects. It writes the camera position into its own
; instructions, with PC-relative addresses, so the copy changes the copy. As in the
; game, there is no cache flush: the values are the same in all calls of one frame.
	lea	$1c45c,a0
	lea	$1c5e8,a1
	bsr.w	Shadow
	lea	$1c46c,a0
	bsr.w	ShadowEntry

	lea	$18dfe,a0		; the line routine of the HUD (blitter lines)
	lea	$19002,a1
	bsr.w	Shadow
	lea	$18dfe,a0
	bsr.w	ShadowEntry

	lea	$22202,a0		; HUD and radar
	lea	$2294a,a1
	bsr.w	Shadow
	lea	$22202,a0
	bsr.w	ShadowEntry
	lea	$224d8,a0		; text "cannon"
	bsr.w	ShadowEntry
	lea	$225ba,a0		; text "heading"
	bsr.w	ShadowEntry

	lea	$1dfa0,a0		; the loop over the buildings (collision)
	lea	$1e0dc,a1
	bsr.w	Shadow
	lea	$1dfa0,a0
	bsr.w	ShadowEntry
	ENDC
.rts	rts

.pl	PL_START
	PL_PS	$24a0c,FlyTick
	IFGE	STEP-1
	PL_PS	$17220,FlyRender	; trap #1 (caches on, flush) and jsr $1bd78 (FlyRender2)
	PL_W	$17226,$4e71
	PL_W	$17228,$4e71		; trap #4: caches off, does nothing in this slave
	PL_PS	$1e056,FlyBox
	PL_PS	$2166e,FlyHeli		; the helicopters change 4 instructions: flush
	ENDC
	IFGE	STEP-2
	PL_PS	$17100,FlyAlloc
	PL_L	$171cc,$4e714e71	; no field wait before the swap,
	PL_W	$171d0,$4e71
	PL_PS	$171d2,FlySwap		; the swap does it if it must
	ENDC
	IFGE	STEP-3
	PL_PS	$1721a,FlyClear
	ENDC
	IFGE	STEP-4
	PL_P	$31896,FlyRowA
	PL_P	$318da,FlyRowB
	PL_P	$31912,FlyRowC
	ENDC
	IFGE	STEP-6
	IFND	NOFLYSTACK		; test: the stack stays in chip memory
	PL_PS	$171a4,FlyStack		; move.l $4b5ea,$25558 (10 bytes)
	ENDC
	PL_L	$171aa,$4e714e71
	ENDC
	IFGE	STEP-8
	PL_PS	$171e4,FlyTop		; jsr $24cea: the first logic call
	PL_PS	$17214,FlyCam		; jsr $1bf2c: camera
	PL_PS	$1bf42,FlyCamIn		; lea $185c0,a0 before the engine camera call
	PL_PS	$1be92,FlyTgt		; jsr $239a6: target lock in the render
	PL_PS	$1bdb8,FlyEng		; the three draw calls of the render
	PL_PS	$1bdd6,FlyEng
	PL_PS	$1be9e,FlyEng
	PL_PS	$1bdb2,FlyScen		; the two calls of the buildings walk
	PL_PS	$1be0a,FlyScen
	PL_PS	$213a0,FlyWin		; the end of the scene in the draw of the vehicles
	PL_W	$213a6,$6700		; beq.w $21424
	PL_W	$213a8,$21424-$213a8
	PL_W	$213aa,$6000		; bra.w $213cc
	PL_W	$213ac,$213cc-$213ac
	PL_L	$17408,($7000+FLY_STEP)<<16|$4e71	; frame time: move.b $24ae3,d0 -> moveq #FLY_STEP,d0
	PL_W	$1740c,$4e71
	PL_L	$17426,($7000+FLY_STEP)<<16|$4e71
	PL_W	$1742a,$4e71
	PL_L	$1743c,($7000+FLY_STEP)<<16|$4e71
	PL_W	$17440,$4e71
	PL_PS	$1727c,FlyFT		; jsr $173f4
	PL_PS	$17298,FlyColl		; jsr $1dfa0
	PL_PS	$172c0,FlyMsg		; the message timer
	IFD	TAPE
	PL_W	$24a80,$6000		; the interrupt does not fire the cannon
	PL_PS	$1c83a,TapeLmb
	PL_W	$1c840,$4e71
	PL_PS	$1ccfe,TapeLmb
	PL_W	$1cd04,$4e71
	PL_PS	$1cd0a,TapeRmb
	PL_W	$1cd10,$4e71
	ENDC
	ENDC
	IFD	TESTFIX
	PL_L	$24a1c,$4e714e71	; the frame interrupt does not count the fields,
	PL_W	$24a20,$4e71
	PL_W	$1744e,5		; each frame has 5
	PL_W	$1ce96,44		; throttle
	ENDC
	IFD	TESTCLIMB
	PL_W	$17182,105		; the pointer starts below the center: nose up
	ENDC
	IFD	TESTBANK
	PL_W	$1717a,120		; the pointer starts left of the center: a left circle
	ENDC
	PL_END

; Frame interrupt ($24a0c): count the field. Then the text timer of the game.
FlyTick	move.l	a0,-(sp)
	lea	ticks(pc),a0
	addq.l	#1,(a0)
	move.l	(sp)+,a0
	jmp	$319ba

; Before the render ($17220, trap #1 and jsr $1bd78). Trap #1 switched the caches on,
; and WHDLoad cleared them. The render writes the camera into its own code without a
; flush ($1c486, $1c4e0, $1c620), so keep one flush in each frame before it.
FlyRender
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	resload(pc),a0
	jsr	resload_FlushCache(a0)
	movem.l	(sp)+,d0-d1/a0-a1
	IFGE	STEP-8
	bra.w	FlyRender2
	ELSE
	jmp	$1bd78
	ENDC

; The helicopter loop ($21640-$2170a) adds d0 = $217b0 to the address operands of 4
; instructions at $21684-$216e0 (hidden accesses to $dff00c and $bfe001: dongle code,
; unchanged), runs them, and subtracts it again. d0 is not 0 once in 1000 calls
; ($217b4 = 1). The game ran this with the caches off. Here they are on, so flush
; after the add, before the changed instructions run. Replaces the 6 bytes at $2166e:
; move.l (sp)+,d0 and move.w 2(a2),d0.
FlyHeli	tst.l	d0
	beq.s	.go
	trap	#6			; flush (CacheFlush of the slave)
.go	move.l	4(sp),d0		; the d0 that the game saved
	move.l	(sp)+,(sp)
	move.w	2(a2),d0
	rts

; The game has made its two screens ($17100). Take a third one from its heap.
FlyAlloc
	move.l	a0,FLY_DRAW
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#32000,d0
	moveq	#0,d2
	jsr	FLY_ALLOC
	lea	flybuf(pc),a1
	clr.l	(a1)
	move.l	a0,d0
	add.l	#32000,d0
	cmp.l	#FLY_HEAPEND,d0
	bhi.s	.no
	move.l	a0,(a1)+		; as if the new screen is visible,
	move.l	FLY_SHOWN,(a1)+		; and the visible one comes next: the first swap
	move.l	ticks(pc),d0		; then frees the new screen
	subq.l	#1,d0
	move.l	d0,(a1)
.no	movem.l	(sp)+,d0-d2/a0-a1
	rts

; The screen swap of the main loop ($171d2), with three screens. The copper reads the
; plane pointers at line 19. The swap writes them only at line 20 or later, so the new
; screen is visible from the next field. Screens: the visible one, the one in the
; copper list (visible from the next field), and the one that the game draws. If no
; field started after the last swap, the screen in the copper list was never visible:
; the game draws it next. Else the game draws the screen that was visible before.
; No screen is drawn while it is visible, so the game does not wait for a field.
FlySwap	movem.l	d0-d2/d7/a0-a1,-(sp)
	lea	flybuf(pc),a1
	tst.l	(a1)
	beq.s	.plain
.beam	move.l	$dff004,d0
	lsr.l	#8,d0
	and.w	#$1ff,d0
	cmp.w	#20,d0
	blo.s	.beam
	cmp.w	lastline(pc),d0
	bhi.s	.beam
	move.l	ticks(pc),d0
	move.l	FLY_DRAW,d1		; the finished screen
	cmp.l	8(a1),d0
	beq.s	.same
	move.l	(a1),d2			; free: the screen that was visible
	move.l	4(a1),(a1)
	bra.s	.set
.same	move.l	4(a1),d2		; free: the screen that never was visible
.set	move.l	d1,4(a1)
	move.l	d0,8(a1)
	move.l	d1,FLY_SHOWN
	move.l	d2,FLY_DRAW
	move.l	d2,$c0.w
	jsr	FLY_COPPER
	IFGE	STEP-8
	bsr.w	FlyShown
	ENDC
.out
	IFGE	STEP-3
	bsr.w	FlyPre
	ENDC
	movem.l	(sp)+,d0-d2/d7/a0-a1
	rts
.plain	jsr	FLY_WAIT		; no third screen: as the game does it
	jsr	FLY_SWAP
	bra.s	.out

; The main loop starts ($171a4). From here the stack is in fast memory, at the end of
; the memory of the slave. The program leaves the loop with its saved stack pointer
; ($1876e), so nothing of the old stack is used in the loop.
FlyStack
	move.l	$4b5ea,$25558
	move.l	(sp)+,a0
	move.l	expmem(pc),d0
	add.l	#FASTSIZE,d0
	move.l	d0,sp
	jmp	(a0)

; Start the first blit of the clear (see FlyClear) on the new draw screen. The game
; logic runs while the blitter works: it does not draw. Changes d0-d1/a0-a1.
FlyPre	cmp.w	#150,$1dde0		; lines of the window
	bne.s	.no
	tst.w	$1dde4			; blitter modulo
	bne.s	.no
	cmp.w	#20,$1dde6		; words in a line
	bne.s	.no
	move.l	$c0.w,a0
	lea	flypre(pc),a1
	move.l	a0,(a1)
	lea	17000(a0),a0		; 17000 to 31000: the window in planes 2 and 3,
	moveq	#0,d0			; and the lines between them
	move.w	#350*64+20,d1
	bra.s	FlyBlit
.no	lea	flypre(pc),a0
	clr.l	(a0)
	rts

; Fill with the blitter. a0 = address, d0.w = value, d1.w = size (lines*64+20).
; Waits for the blitter first. Changes d0/a0.
FlyBlit	bsr.w	BlitWait
	move.w	d0,$dff074		; A data
	move.l	a0,$dff054
	lea	$dff000,a0
	moveq	#-1,d0
	move.l	d0,$44(a0)		; first and last word mask
	clr.w	$66(a0)			; modulo D
	move.l	#$01f00000,$40(a0)	; D = A
	move.w	d1,$58(a0)
	rts

; Collision of the player with one building ($1e056, the call of $2474e).
; a0 = position of the building (x, 0, z), a1 = its box (x, y, z low, then x, y, z high).
; The game writes the limits of the box into the code of its clip routine, flushes the
; caches, and tests the line from the old to the new position of the player. Its first
; test (x and z) finds no hit when both ends are on the same outer side of the box.
; This routine makes that test first, with the same compares. Then it skips the call.
FlyBox	movem.l	d0-d3,-(sp)
	move.l	(a0),d0
	move.l	d0,d1
	add.l	(a1),d0			; low x
	add.l	12(a1),d1		; high x
	move.l	FLY_CUR,d2
	move.l	FLY_OLD,d3
	cmp.l	d0,d2
	bgt.s	.x1
	cmp.l	d0,d3
	ble.s	.miss
.x1	cmp.l	d1,d2
	blt.s	.x2
	cmp.l	d1,d3
	bge.s	.miss
.x2	move.l	8(a0),d0
	move.l	d0,d1
	add.l	8(a1),d0		; low z
	add.l	20(a1),d1		; high z
	move.l	FLY_CUR+8,d2
	move.l	FLY_OLD+8,d3
	cmp.l	d1,d2
	blt.s	.z1
	cmp.l	d1,d3
	bge.s	.miss
.z1	cmp.l	d0,d2
	bgt.s	.z2
	cmp.l	d0,d3
	ble.s	.miss
.z2	movem.l	(sp)+,d0-d3
	jmp	$2474e
.miss	movem.l	(sp)+,d0-d3
	movem.l	FLY_OLD,d0-d2		; what the game does between the two calls
	movem.l	d0-d2,$1e0f4
	movem.l	FLY_CUR,d0-d2
	movem.l	d0-d2,$1e0e8
	lea	$1e0e8,a0
	lea	$1e0f4,a1
	moveq	#0,d0			; no hit
	add.l	#$1e08a-$1e05c,(sp)	; return behind the test call
	rts

; Clear the draw screen for a new frame ($1721a, the call of $1c302). The game clears
; 25 lines above and below the 3D window in 4 planes, fills plane 0 of the window with
; 1 and clears planes 2 and 3, all with the blitter, and waits for each blit. Here:
; - one blit clears 17000 to 31000 (the window in planes 2 and 3 and the lines between
;   them). FlyPre started it after the swap, if the swap is patched.
; - one blit fills plane 0 of the window, the CPU clears the other lines meanwhile.
; Then the game draws sky and ground into plane 1 ($1d5d6) and the dots ($1de06). Each
; blit there waits for the blitter first.
FlyClear
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	flypre(pc),d0
	cmp.l	$c0.w,d0
	beq.s	.have
	bsr.w	FlyPre
	move.l	flypre(pc),d0
	beq.s	.game
.have	lea	flypre(pc),a0
	clr.l	(a0)
	move.l	$c0.w,a0
	lea	32000(a0),a0
	moveq	#0,d6
	move.w	#1000,d7		; 31000 to 32000
	bsr.w	FillDown
	lea	-14000(a0),a0
	moveq	#0,d6
	move.w	#2000,d7		; 15000 to 17000
	bsr.w	FillDown
	move.l	a0,-(sp)
	move.l	$c0.w,a0
	lea	1000(a0),a0		; plane 0 of the window
	moveq	#-1,d0
	move.w	#150*64+20,d1
	bsr.w	FlyBlit
	move.l	(sp)+,a0
	lea	-6000(a0),a0
	moveq	#0,d6
	move.w	#2000,d7		; 7000 to 9000
	bsr.w	FillDown
	lea	-6000(a0),a0
	moveq	#0,d6
	move.w	#1000,d7		; 0 to 1000
	bsr.w	FillDown
	movem.l	(sp)+,d0-d7/a0-a6
	add.l	#1000,$c0.w
	IFD	HCHECK
	; Test build: $e4 = frames, $e0 = frames in which the sky and ground routine gets a
	; camera angle that is not a table entry (bits 4-5), $dc = the same for the player
	; angles (bits 0-1, read as table offsets by the HUD), $d8 = the angles of the last bad one
	addq.l	#1,$e4.w
	move.w	$185b6,d0
	or.w	$185ba,d0
	or.w	$185be,d0
	and.w	#$30,d0
	beq.s	.hc1
	addq.l	#1,$e0.w
	move.w	$185b6,$d8.w
	move.w	$185be,$da.w
.hc1	move.w	$1d004,d0
	or.w	$1d006,d0
	or.w	$1d008,d0
	and.w	#3,d0
	beq.s	.hc2
	addq.l	#1,$dc.w
.hc2
	ENDC
	jsr	$1d5d6			; sky and ground
	jsr	$1de06			; the dots on the ground
	sub.l	#1000,$c0.w
	rts
.game	movem.l	(sp)+,d0-d7/a0-a6
	jmp	$1c302

; The three loops that draw one character ($31896, $318da, $31912). a0 = address in
; plane 0, a1 = 6 words of the character, d1 = shift (0 to 7), d5 = character,
; a4 = widths. The game changes two bytes in each plane and line. Here: one word, and
; nothing for an empty line. The address can be odd, the CPU is a 68020 or better.
FlyRowA	moveq	#6-1,d7			; color 10
.line	move.w	(a1)+,d2
	lsr.w	d1,d2
	beq.s	.next
	or.w	d2,8000(a0)
	or.w	d2,24000(a0)
	not.w	d2
	and.w	d2,(a0)
	and.w	d2,16000(a0)
.next	lea	40(a0),a0
	dbf	d7,.line
FlyTail	add.w	d5,d5			; the end of the routine of the game ($318cc)
	move.w	(a4,d5.w),d5
	add.w	d5,$3194a
	rts

FlyRowB	moveq	#6-1,d7			; color 9
.line	move.w	(a1)+,d2
	lsr.w	d1,d2
	beq.s	.next
	or.w	d2,(a0)
	or.w	d2,24000(a0)
	not.w	d2
	and.w	d2,8000(a0)
	and.w	d2,16000(a0)
.next	lea	40(a0),a0
	dbf	d7,.line
	bra.s	FlyTail

FlyRowC	moveq	#6-1,d7			; color 0
.line	move.w	(a1)+,d2
	lsr.w	d1,d2
	beq.s	.next
	not.w	d2
	and.w	d2,(a0)
	and.w	d2,8000(a0)
	and.w	d2,16000(a0)
	and.w	d2,24000(a0)
.next	lea	40(a0),a0
	dbf	d7,.line
	bra.s	FlyTail

	IFD	DIFFTEST
; Test build: which words of $1000-$79000 and of the engine in fast memory does the part
; $1721a-$1727c change? A copy at expmem+FASTSIZE, then a bit map (bit 7 of the first
; byte = first word). $e0 = address of the copy, $e4 = number of compared passes.
DIFFCHIP = $78000
DIFFENG = $5800
DiffSave
	movem.l	d0/a0-a1,-(sp)
	move.l	expmem(pc),a1
	add.l	#FASTSIZE,a1
	move.l	a1,$e0.w
	lea	diffon(pc),a0
	tst.b	(a0)
	bne.s	.go
	st	(a0)
	clr.l	$e4.w
	move.l	a1,a0
	add.l	#DIFFCHIP+DIFFENG,a0
	move.l	#(DIFFCHIP+DIFFENG)/64-1,d0
.c0	clr.l	(a0)+
	subq.l	#1,d0
	bpl.s	.c0
.go
	lea	$1000.w,a0
	move.l	#DIFFCHIP/4-1,d0
.c1	move.l	(a0)+,(a1)+
	subq.l	#1,d0
	bpl.s	.c1
	move.l	expmem(pc),a0
	move.l	#DIFFENG/4-1,d0
.c2	move.l	(a0)+,(a1)+
	subq.l	#1,d0
	bpl.s	.c2
	movem.l	(sp)+,d0/a0-a1
	rts
DiffMark
	movem.l	d0-d2/a0-a2,-(sp)
	addq.l	#1,$e4.w
	move.l	expmem(pc),a1
	add.l	#FASTSIZE,a1
	move.l	a1,a2
	add.l	#DIFFCHIP+DIFFENG,a2		; bit map
	lea	$1000.w,a0
	move.l	#DIFFCHIP/2,d1
	bsr.s	.cmp
	move.l	expmem(pc),a0
	move.l	#DIFFENG/2,d1
	bsr.s	.cmp
	movem.l	(sp)+,d0-d2/a0-a2
	rts
.cmp	moveq	#0,d2			; word number
.w	cmp.w	(a0)+,(a1)+
	beq.s	.n
	move.l	d2,d0
	lsr.l	#3,d0
	not.b	d2			; bit 7 - (n & 7)
	bset	d2,(a2,d0.l)
	not.b	d2
.n	addq.l	#1,d2
	cmp.l	d1,d2
	blo.s	.w
	lsr.l	#3,d1
	add.l	d1,a2
	rts
diffon	dc.b	0
	EVEN
	ENDC

	INCLUDE	flying2.s

	CNOP	0,4
flypre	dc.l	0			; the draw screen for which the first blit of the clear is started
flybuf	dc.l	0			; the screen that is visible now (0: no third screen)
	dc.l	0			; the screen in the copper list
	dc.l	0			; value of ticks when it was written there
