;*---------------------------------------------------------------------------
;  :Program.	ShuttleHD.s
;  :Contents.	Slave for "Shuttle"
;  :Author.	JOTD, from Wepl sources
;  :Original	v1 
;  :Version.	2.0 (the header of slave 1.0 named "Syndicate" here, the slave
;		that its source started from)
;  :History.	%DATE% started
;		30.11.26 enhanced slave version: draw buffers in fast memory,
;			 blits with the CPU, fast heap of the game, display fixes
;  :Requires.	-
;  :Copyright.	Public Domain
;  :Language.	68000 Assembler
;  :Translator.	Devpac 3.14, Barfly 2.9
;  :To Do.
;---------------------------------------------------------------------------*

	INCDIR	Include:
	INCLUDE	whdload.i
	INCLUDE	whdmacros.i
	INCLUDE	lvo/dos.i
	INCLUDE	exec/execbase.i
	INCLUDE	exec/memory.i

	IFD BARFLY
	OUTPUT	"Shuttle.slave"
	BOPT	O+				;enable optimizing
	BOPT	OG+				;enable optimizing
	BOPT	ODd-				;disable mul optimizing
	BOPT	ODe-				;disable mul optimizing
	BOPT	w4-				;disable 64k warnings
	BOPT	wo-			;disable optimizer warnings
	SUPER
	ENDC

;============================================================================
;CHIP_ONLY

	IFD	CHIP_ONLY
CHIPMEMSIZE	= $100000
FASTMEMSIZE	= $0000	
	ELSE
CHIPMEMSIZE	= $80000
FASTMEMSIZE	= $80000
	ENDC
NUMDRIVES	= 1
WPDRIVES	= %0000

BLACKSCREEN
;DISKSONBOOT
;DEBUG
;INITAGA
HDINIT
;HRTMON
IOCACHE		= 11000
;MEMFREE	= $200
;NEEDFPU
;SETPATCH
;STACKSIZE = 10000
BOOTDOS
	IFD	CHIP_ONLY
CACHECHIPDATA		; test
	ELSE
CACHE
	ENDC
	
SEGTRACKER

slv_Version	= 17
slv_Flags	= WHDLF_NoError|WHDLF_Examine|WHDLF_EmulTrap|WHDLF_ClearMem
slv_keyexit	= $5D	; num '*'

;============================================================================

	include	whdload/kick13.s

;============================================================================

	IFD BARFLY
	DOSCMD	"WDate  >T:date"
	ENDC


DECL_VERSION:MACRO
	dc.b	"1.0 "
	INCBIN	".date"
	ENDM

slv_name	dc.b	"Shuttle"
		IFD	CHIP_ONLY
		dc.b	" (CHIP/debug mode)"
		ENDC
		
			dc.b	0
slv_copy	dc.b	"1991 Vektor Grafix/Virgin",0
slv_info	dc.b	"adapted by Codetapper/Action! & JOTD",10,10
		dc.b	"from Wepl excellent KickStarter 34.005",10,10
		dc.b	"Version 1.0 (17-may-2022  23:44:26)"
		dc.b	10,10
		dc.b	"Custom enhanced slave",10
		dc.b	"https://github.com/arttu76/enhanced-whd-slaves",0
slv_CurrentDir:
	dc.b	"data",0
	
slv_config:
	dc.b	0
	

_program:
	dc.b	"shuttle",0
_args	
	dc.b	"",10
_args_end
	dc.b	0
_noargs
	dc.b	10
_noargs_end
	dc.b	0

	dc.b	"$","VER: slave "
	DECL_VERSION
	EVEN

_bootdos
	clr.l	$0.W

	move.l	(_resload,pc),a2		;A2 = resload

	pea	smc_trap_15(pc)
	move.l	(a7)+,$BC.W
	pea	smc_trap_14(pc)
	move.l	(a7)+,$80.W
	pea	smc_trap_01(pc)
	move.l	(a7)+,$84.W
	
	;get tags
		lea	(_tag,pc),a0
		jsr	(resload_Control,a2)
	
	;open doslib
		lea	(_dosname,pc),a1
		move.l	(4),a6
		jsr	(_LVOOldOpenLibrary,a6)
		move.l	d0,a6			;A6 = dosbase

        IFD CHIP_ONLY
        movem.l a6,-(a7)
		move.l	$4.w,a6
        move.l  #$20000-$1BE78,d0
        move.l  #MEMF_CHIP,d1
        jsr _LVOAllocMem(a6)
        movem.l (a7)+,a6

        ENDC
	
		lea	_program(pc),a0
		lea	_args(pc),a1
		moveq	#_args_end-_args,d0
		lea	patch_main(pc),a5
		bsr	_load_exe
	;quit
_quit		pea	TDREASON_OK
		move.l	(_resload,pc),a2
		jmp	(resload_Abort,a2)

check_version
	lea	_program(pc),a0
	jsr	resload_GetFileSize(a2)
	lea		pl_main(pc),a0
	cmp.l	#342656,d0
	beq.b	.ok
	lea		pl_empty(pc),a0
	rts
.ok
	lea	(_verok,pc),a1
	st	(a1)
	rts
wrongver
	pea	TDREASON_WRONGVER
	move.l	_resload(pc),-(a7)
	addq.l	#resload_Abort,(a7)
	rts	
; < d7: seglist (APTR)

patch_main
	move.l	_resload(pc),a2
	bsr	check_version
	move.l	d7,a1
	jsr	resload_PatchSeg(a2)
	move.l	d7,d0
	lsl.l	#2,d0
	addq.l	#4,d0
	lea	(_base,pc),a0
	move.l	d0,(a0)			;address of the code of the game
	IFND	NOFB
	bsr	_fbinit
	ENDC
	rts

	
pl_empty
	PL_START
	
	PL_END

pl_main:
	PL_START
		

	; game believes it's running from HD
	PL_B	$0b360,$60
	
	; disable fastmem data block,
	; for some reason, allowing
	; to run with fast memory makes the game trigger
	; some sanity checks. Not happening if the fastmem
	; block is allocated in chip, or if the game is running
	; without whdload on WinUAE kick 3.9, but failing on a real
	; A1200 probably because fastmem is not located at the
	; same address so not really a whdload issue...
	; that's frustrating.
	; probably game internal memory allocation is failing...
	
	PL_L	$0b450,$70004E71
	
	; self-modifying code fixes
	PL_W	$0c92e,$4E4F
	PL_W	$02246,$4E40
	PL_W	$0226a,$4E40
	PL_W	$0235a,$4E40
	PL_W	$023aa,$4E40
	PL_W	$023f0,$4E40
	PL_W	$02486,$4E40
	PL_W	$024d6,$4E40
	PL_W	$0252a,$4E40
	PL_PS	$0c78a,fix_smc_1
	PL_PS	$0c7c4,fix_smc_2
	PL_PS	$0c826,fix_smc_3
	PL_PS	$0c88e,fix_smc_3
	PL_PS	$0d4ee,fix_smc_4
	PL_PS	$0d58a,fix_smc_5
	PL_PS	$0d642,fix_smc_6
	PL_PS	$0d718,fix_smc_4
	PL_PS	$0d7ca,fix_smc_5
	PL_PS	$0d8e8,fix_smc_6
	PL_PS	$0da32,fix_smc_5
	PL_PSS	$0ddf4,fix_smc_7,2

	
	;PL_PS	$0aff8,check_null
	; sanity checks that trigger only with fastmem...
	; removing some sanity checks allow to see
	; part of the demo then it crashes...
	;PL_NOP	$0afd8,2
	;PL_NOP	$AFFC,2
	;PL_R	$051ea
	
	; dbf delay for sound
	PL_PSS	$35e1c,soundtracker_loop,2
	
	; intercept music player load
	PL_W	$3f79a,$4E41

	; enhanced slave version
	PL_PS	$0ae6c,_palwait
	IFND	NODISPFIX
	PL_PSS	$0aa28,_cop0,2
	PL_PSS	$0aa42,_cop1,4
	PL_PS	$0c2c0,_vbl
	ENDC
	IFD	FRAMECOUNT
	PL_PS	$0ca84,_framecount	;test build: count the frames at $f8
	PL_R	$0b1ec			;and: no random seed from the beam position
	ENDC
	
	PL_END

pl_music
	PL_START
	PL_P	$276,soundtracker_loop	; longer delay for dma sound
	PL_PSS	$3b0,dma_wait_1,2
	PL_PSS	$3da,dma_wait_1,2
	PL_END
	

dma_wait_1
	MOVE.W	26(A4),_custom+dmacon
soundtracker_loop
	move.w  d0,-(a7)
	move.w	#5,d0
.bd_loop1
	move.w  d0,-(a7)
    move.b	$dff006,d0	; VPOS
.bd_loop2
	cmp.b	$dff006,d0
	beq.s	.bd_loop2
	move.w	(a7)+,d0
	dbf	d0,.bd_loop1
	;;;addq.l	#2,(a7)  harmful if not used with PSS!!
	move.w	(a7)+,d0
	rts 



fix_smc_1
	ROL.W	D2,D0			;0c78a: e578
	MOVE.W	D0,D1			;0c78c: 3200
	NOT.W	D1			;0c78e: 4641
	bra	_flushcache
fix_smc_2
	ROR.L	D2,D0			;0c7c4: e4b8
	MOVE.L	D0,D1			;0c7c6: 2200
	NOT.L	D1			;0c7c8: 4681
	bra	_flushcache
fix_smc_3
	OR.W	D4,D0			;0c826: 8044
	MOVE.W	D0,D1			;0c828: 3200
	NOT.W	D1			;0c82a: 4641
	bra	_flushcache
fix_smc_4
	CLR.W	D0			;0d4ee: 4240
	EORI.W	#$000f,D2		;0d4f0: 0a42000f
	bra	_flushcache
fix_smc_5
	NEG.W	D7			;0d58a: 4447
	ADD.W	D7,D7			;0d58c: de47
	ADD.W	D7,D2			;0d58e: d447
	bra	_flushcache
fix_smc_6
	NEG.W	D3			;0d642: 4443
	ADD.W	D3,D3			;0d644: d643
	ADD.W	D3,D2			;0d646: d443
	bra	_flushcache
fix_smc_7
	MOVEA.L	18(A0),A2		;0ddf4: 24680012
	MOVEA.L	22(A0),A3		;0ddf8: 26680016
	bra	_flushcache
	
smc_trap_01
.after_rte
	movem.l	d0-d1/a0-a2,-(a7)
	move.l	a2,a1
	lea		pl_music(pc),a0
	move.l	_resload(pc),a2
	jsr		resload_Patch(a2)
	movem.l	(a7)+,d0-d1/a0-a2
	
	jsr	(a2)
	
	rte
	
smc_trap_15
	subq.w	#1,d5
	bsr	_flushcache
	rte
	
smc_trap_14
	move.l	a0,-(a7)
	lea		.after_rte(pc),a0
	move.l	a0,6(a7)
	move.l	(a7)+,a0
	rte
.after_rte
	bra	_flushcache
	
;============================================================================
; Enhanced slave version
;============================================================================

; The start code of the game finds out if the display is PAL or NTSC. A copper
; list requests the copper interrupt on a line that only a PAL display has. The
; game waits for two vertical blanks and then reads the copper request. It polls
; the request bits in INTREQR, but the same two interrupts are enabled, and the
; interrupt handler clears the bits. The poll sees a bit only if it reads it
; before the CPU takes the interrupt. A 68000 does that. A faster CPU does it
; seldom, so the screen stays black for a long and random time.
; Do the same test with the two interrupts off.
; The call replaces $ae6c: move.w #$30,$9c(a0). A0 = _custom.
PALFLAG	= $ae8e				;address of the flag, in: sne $46cc.l
_palwait
	move.w	(intenar,a0),d1
	move.w	#INTF_VERTB|INTF_COPER,(intena,a0)
	move.w	#INTF_VERTB|INTF_COPER,(intreq,a0)
	moveq	#1,d0
.wait	btst	#INTB_VERTB,(intreqr+1,a0)
	beq.b	.wait
	move.w	#INTF_VERTB,(intreq,a0)
	btst	#INTB_COPER,(intreqr+1,a0)
	dbne	d0,.wait
	sne	d0
	move.l	(sp),a1			;$ae72
	move.l	(PALFLAG-$ae72,a1),a1	;the flag, a byte in the data hunk: not 0 = PAL
	move.b	d0,(a1)
	and.w	#INTF_VERTB|INTF_COPER,d1
	or.w	#INTF_SETCLR,d1
	move.w	d1,(intena,a0)
	add.l	#$ae92-$ae72,(sp)
	rts

; The polygon fill of the game ($dc48) draws each screen line of a polygon with
; one blitter operation, and waits for the blitter before each. The screen has
; four bitplanes, stored line by line: 40 bytes of plane 0, then plane 1, 2
; and 3, so a line has 160 bytes. Line 0 is the last line in memory. The blit
; copies a pattern of four rows (one for each plane) through a mask of the first
; and the last word. All 16 patterns are one word that repeats (0 or $ffff).
; On a fast CPU the blitter and its start are the limit. Fill with the CPU.
; The call replaces $dc4c: tst.b $11(a0), bne.w $dd8a.
; A0 = span record: (a0) x left, 2(a0) first line, 4(a0) x right, 6(a0) last
; line, $10(a0) not 0 = the same x on all lines, $11(a0) not 0 = nothing to
; draw, $12(a0) and $16(a0) = lists of x left and x right for each line.
; A2 = pointer to the address of the screen, D0 = color.
_fill	move.l	(sp)+,a1		;$dc52
	tst.b	($11,a0)
	bne.w	.end
	cmp.l	#CHIPMEMSIZE,(a2)
	bcc.b	.cpu
	jmp	(2,a1)			;chip memory: the fill of the game, $dc54
.cpu	move.l	($dc66-$dc52,a1),a3	;offset of each line in the screen
	lsl.w	#4,d0			;the color: bit 0 is plane 0
	moveq	#3,d2
.pat	add.b	d0,d0
	subx.w	d1,d1
	move.w	d1,-(sp)		;word of plane 3, 2, 1, 0: 0 or $ffff
	dbf	d2,.pat
	move.w	(2,a0),d1
	move.w	(6,a0),d5
	sub.w	d1,d5			;lines-1
	move.l	(a2),a1
	add.w	d1,d1
	add.w	(a3,d1.w),a1		;first line
	move.b	($10,a0),-(sp)		;flag: same x on all lines
	beq.b	.lists
	move.l	a0,a2
	lea	(4,a0),a3
	bra.b	.line
.lists	move.l	($12,a0),a2
	move.l	($16,a0),a3
.line	move.w	(a2),d2
	move.w	(a3),d3
	tst.b	(sp)
	bne.b	.same
	addq.l	#2,a2
	addq.l	#2,a3
.same	moveq	#-16,d4
	move.w	d2,d1
	and.w	d4,d2
	and.w	d3,d4
	eor.w	d2,d1			;bit in the first word
	eor.w	d4,d3			;bit in the last word
	sub.w	d2,d4
	blt.b	.next
	move.l	a1,a0
	lsr.w	#3,d2
	add.w	d2,a0			;first word of plane 0
	lsr.w	#4,d4			;words-1
	moveq	#-1,d0
	lsr.w	d1,d0
	move.w	d0,d1			;mask of the first word
	move.w	#$8000,d0
	asr.w	d3,d0
	move.w	d0,d3			;mask of the last word
	move.w	(2,sp),d0
	bsr.b	.plane
	lea	(40,a0),a0
	move.w	(4,sp),d0
	bsr.b	.plane
	lea	(40,a0),a0
	move.w	(6,sp),d0
	bsr.b	.plane
	lea	(40,a0),a0
	move.w	(8,sp),d0
	bsr.b	.plane
.next	lea	(-160,a1),a1
	dbf	d5,.line
	lea	(10,sp),sp
.end	movem.l	(sp)+,d2-d7/a0/a2-a6
	rts

; D0 = word of the plane (0 or $ffff), A0 = first word, D1 and D3 = masks,
; D4 = words-1
.plane	move.l	a0,a5
	move.w	d1,d2
	move.w	d4,d7
	beq.b	.last1
	move.w	(a5),d6
	eor.w	d0,d6
	and.w	d2,d6
	eor.w	d6,(a5)+
	subq.w	#1,d7			;words between the first and the last
	beq.b	.last
	ext.l	d0
	lsr.w	#1,d7
	bcc.b	.even
	move.w	d0,(a5)+
.even	subq.w	#1,d7
	bmi.b	.last
.mid	move.l	d0,(a5)+
	dbf	d7,.mid
.last	moveq	#-1,d2
.last1	and.w	d3,d2
	move.w	(a5),d6
	eor.w	d0,d6
	and.w	d2,d6
	eor.w	d6,(a5)
	rts

; The display code of the game starts ($aa02) with the copper at address 0:
; move.l #0,COP1LC and a write to COPJMP1. The copper then runs the exception
; vectors of the CPU as a copper list. The high word of a vector is the
; register and the low word is the data. With the game in fast memory at
; $9xxxxx, these are writes to DDFSTRT ($92) to ADKCON ($9e), or waits. What
; the copper does there depends on the addresses and on the position of the
; beam, so on the speed of the CPU. The result can be a black screen for the
; whole game, because the copper lists of the game do not set these registers
; again. The game also needs a copper interrupt to show its first copper list,
; and only the copper can request it.
; Give the copper a list that requests the copper interrupt and ends. The list
; is in the second hunk of the game (chip memory), in the place of the copper
; list of the PAL test ($c), which is not used after the start.
; The call replaces $aa28: move.l #0,$80(a0). A0 = _custom.
_cop0	move.l	(_base,pc),a1
	add.l	#$ae5a,a1		;in: move.l #$c,$80(a0)
	move.l	(a1),a1
	move.l	#(intreq<<16)|INTF_SETCLR|INTF_COPER,(a1)
	move.l	#$fffffffe,(4,a1)
	move.l	a1,(cop1lc,a0)
	rts

; The copper interrupt of the game ($aa3e) writes the address of the copper
; list of the front screen to COP1LC. This address is 0 until the game has
; made a screen. Use the list of _cop0 then.
; The call replaces $aa42: move.l $46c8.l,$dff080.l. All registers are saved.
_cop1	move.l	(_base,pc),a1
	move.l	a1,a0
	add.l	#$aa24,a0		;in: move.l #0,$46c8.l
	move.l	(a0),a0
	move.l	(a0),d0
	bne.b	.set
	add.l	#$ae5a,a1
	move.l	(a1),d0
.set	move.l	d0,(_custom+cop1lc)
	rts

; The game sets the display registers one time ($cb98). For each file that it
; loads, it gives the interrupts back to Kickstart. Kickstart then shows its
; own copper list, which sets the display registers for its own screen. After
; the load the game takes the interrupts again, but its copper lists do not set
; these registers, and the copper can stay on the Kickstart list, because only
; a copper list of the game requests the copper interrupt that shows the game
; screen again. On an A500 the timing lets the game screen come back. On a
; faster CPU the screen can stay black.
; In each vertical blank interrupt of the game, set the registers as $cb98 does
; and write the list of the front screen to COP1LC. The copper takes it at the
; next vertical blank. Do not start the copper here (COPJMP1): on an A500 the
; game then gets no copper interrupt and waits forever.
; The call replaces $c2c0: jsr $bc6e.l. All registers are saved.
_vbl	move.l	(_base,pc),a0
	add.l	#$bc6e,a0
	jsr	(a0)
	move.l	(_base,pc),a0
	add.l	#$aa24,a0		;in: move.l #0,$46c8.l
	move.l	(a0),a0
	move.l	(a0),d0			;copper list of the front screen
	beq.b	.no
	lea	(_custom),a0
	move.w	#$4200,(bplcon0,a0)
	move.w	#0,(bplcon1,a0)
	move.w	#$24,(bplcon2,a0)
	move.w	#$38,(ddfstrt,a0)
	move.w	#$d0,(ddfstop,a0)
	move.w	#$2c81,(diwstrt,a0)
	move.w	#$f4c2,(diwstop,a0)
	move.w	#$78,(bpl1mod,a0)
	move.w	#$78,(bpl2mod,a0)
	move.l	d0,(cop1lc,a0)
.no	rts

;----------------------------------------------------------------------------
; Draw buffers in fast memory
;
; The game draws the 3D screen into a back buffer in chip memory and then swaps
; the two buffers. Each buffer is a bitmap of 320 x 200 pixels with 4 planes,
; 32000 bytes. Chip memory is slow, and the blitter is not faster on a fast CPU.
; With a 68020 or better, the slave gives the game two bitmaps in fast memory
; for the 3D screen. The game draws into them. Before a bitmap becomes visible,
; the slave copies it to the bitmap in chip memory that the display shows.
; The blitter cannot reach fast memory. The slave does each blit that uses one
; of the fast bitmaps with the CPU (_blit). All other blits use the blitter.

FBSIZE	= 32000				;bytes of one bitmap
FBNUM	= 2

; D7 = segment list of the game, A2 = resload
_fbinit	movem.l	d0-d1/a0-a2/a6,-(sp)
	move.b	(_verok,pc),d0
	beq.b	.no
	IFND	FORCEFB
	move.l	(_attn,pc),d0
	btst	#AFB_68020,d0
	beq.b	.no
	ENDC
	move.l	#FBSIZE*FBNUM,d0
	move.l	#MEMF_FAST|MEMF_CLEAR,d1
	IFD	FORCEFB
	move.l	#MEMF_CLEAR,d1
	ENDC
	move.l	(4).w,a6
	jsr	(_LVOAllocMem,a6)
	tst.l	d0
	beq.b	.no
	lea	(_fb,pc),a0
	move.l	d0,(a0)
	lea	(pl_fb,pc),a0
	move.l	d7,a1
	jsr	(resload_PatchSeg,a2)
	IFND	NODETAIL3
	; the buttons "High" of Map and Shape in the window Detail Complexity:
	; records of a word (button), a long (variable) and a word (value) in the
	; data hunk at $b52. The value is 2. Make it 3.
	move.l	(_base,pc),a0
	add.l	#$ae8e,a0		;in: sne $46cc.l, an address in the data hunk
	move.l	(a0),a0
	cmp.w	#2,($b60-$46cc,a0)
	bne.b	.nohigh
	cmp.w	#2,($b70-$46cc,a0)
	bne.b	.nohigh
	move.w	#3,($b60-$46cc,a0)
	move.w	#3,($b70-$46cc,a0)
.nohigh
	ENDC
	lea	(.leas,pc),a0		;the blit routines write to the shadow registers
	lea	(_shadow,pc),a1
.lea	move.l	(a0)+,d0
	beq.b	.no
	move.l	(_base,pc),a2
	move.l	a1,(a2,d0.l)
	bra.b	.lea
.no	movem.l	(sp)+,d0-d1/a0-a2/a6
	rts
; the operands of: lea $dff000,an
.leas	dc.l	$c968+2,$d3f2+2,$e69a+2,$e83c+2,$ebbc+2,0

BLITJ	MACRO				;\1 = address of move.w dn,$58(an), \2 = stub
	PL_L	\1,$4eba0000+((\2-\1-2)&$ffff)
	ENDM

pl_fb	PL_START
	; The game has a heap in fast memory for the data that it marks as free
	; to be there. Slave 1.0 turns this heap off ($b450), because the game
	; then fails its heap checks. The cause: the game starts blits on data in
	; that heap. The blitter reaches chip memory only, so it writes to a wrong
	; address in chip memory. _blit does these blits with the CPU, so the heap
	; can be on.
	IFND	NOFASTHEAP
	PL_L	$0b450,$4eaeff28	;jsr _LVOAvailMem(a6), as in the game
	ENDC
	PL_PS	$0dc4c,_fill
	; The game has three detail levels for the shapes and for the maps (the
	; ground maps and the Earth). The DOS version has "High", "Medium" and
	; "Low" in the window Detail Complexity. The Amiga version has "High" and
	; "Low" only, and its "High" is level 2, the "Medium" of the DOS version.
	; Level 3 is in the shape programs and in the draw code, but nothing sets
	; it. Make "High" level 3: at the start here, and for the two buttons of
	; the window in _fbinit.
	IFND	NODETAIL3
	PL_W	$3251a,3		;start value of the shape detail (was 2)
	PL_W	$32522,3		;start value of the map detail (was 2)
	ENDC
	IFND	NOPCDATA
	PL_PS	$0190a,_resindex
	PL_PSS	$01eca,_resread,2
	PL_PS	$3853e,_earth1
	PL_PS	$38796,_earth2
	PL_PS	$37ef2,_earth3
	ENDC
	PL_PS	$27952,_mkdesc
	PL_PS	$2795c,_mkdesc
	PL_PS	$0cee8,_rmdesc
	PL_PS	$0ccaa,_swap
	IFND	NOSWAPWAIT
	PL_PS	$0a22e,_swap3d
	ENDC
	PL_PS	$0d0f8,_front
	; four stubs in the dead code behind _palwait: push BLTSIZE, go to _blit
	PL_L	$0ae72,$3f01600c	;move.w d1,-(sp), bra.b $ae82
	PL_L	$0ae76,$3f036008	;move.w d3,-(sp), bra.b $ae82
	PL_L	$0ae7a,$3f066004	;move.w d6,-(sp), bra.b $ae82
	PL_L	$0ae7e,$3f074e71	;move.w d7,-(sp), nop
	PL_P	$0ae82,_blit
	; each start of the blitter (move.w dn,$58(an)) calls a stub: jsr (d16,pc)
	BLITJ	$0c9de,$ae7a
	BLITJ	$0ca0e,$ae7a
	BLITJ	$0d4a4,$ae7e
	BLITJ	$0e742,$ae76
	BLITJ	$0e9d2,$ae72
	BLITJ	$0ea5c,$ae72
	BLITJ	$0ea8a,$ae72
	BLITJ	$0eb14,$ae72
	BLITJ	$0ecb4,$ae76
	BLITJ	$0ed62,$ae76
	PL_END

; The game makes the bitmap of a bitmap record ($ce50). A0 = record: (a0)
; bitmap, 4(a0) width, 6(a0) height, 8(a0) planes, $e(a0) copper instructions
; with the plane pointers. The two calls at $27952 and $2795c make the two
; bitmaps of the 3D screen. Keep the chip bitmap for the display, and give the
; game a fast bitmap to draw into.
_mkdesc	move.l	a2,-(sp)
	move.l	a0,a2
	move.l	(_base,pc),a1
	add.l	#$ce50,a1
	jsr	(a1)
	move.l	(a2),d0			;chip bitmap
	beq.b	.x
	move.l	d0,d1
	sub.l	(_fb,pc),d1
	cmp.l	#FBSIZE*FBNUM,d1
	bcs.b	.x			;has a fast bitmap
	cmp.l	#$014000c8,(4,a2)
	bne.b	.x
	cmp.w	#4,(8,a2)
	bne.b	.x
	lea	(_pair,pc),a0
	move.l	(_fb,pc),a1
	moveq	#FBNUM-1,d1
.slot	tst.l	(a0)
	beq.b	.free
	addq.l	#4,a0
	add.l	#FBSIZE,a1
	dbf	d1,.slot
	bra.b	.x
.free	move.l	d0,(a0)			;the chip bitmap of this fast bitmap
	move.l	a1,(a2)
.x	move.l	(sp)+,a2
	rts

; The game frees a bitmap ($cee2). Give it the chip bitmap back.
; The call replaces $cee8: move.l (a2),d0, beq.b $cef6, clr.l (a2).
_rmdesc	move.l	(a2),d0
	beq.b	.none
	move.l	d1,-(sp)
	move.l	d0,d1
	sub.l	(_fb,pc),d1
	cmp.l	#FBSIZE*FBNUM,d1
	bcc.b	.chip
	divu	#FBSIZE,d1
	lsl.w	#2,d1
	lea	(_pair,pc),a0
	move.l	(a0,d1.w),d0
	clr.l	(a0,d1.w)
.chip	move.l	(sp)+,d1
	clr.l	(a2)
	rts
.none	addq.l	#8,(sp)			;$cef6
	rts

; The game swaps the front and the back buffer ($ccaa). The back buffer becomes
; visible: copy its fast bitmap to chip memory first.
; The call replaces $ccaa: movea.l $4a06.l,a0.
_swap	move.l	(sp),a0			;$ccb0: movea.l $4a0a.l,a1
	move.l	(2,a0),a1		;address of the variable "back screen"
	tst.l	(a1)
	beq.b	.no
	move.l	(a1),a0
	move.l	(a0),a0			;its bitmap record
	bsr.b	_flush
.no	move.l	(-4,a1),a0		;"front screen", as the game does here
	rts

; The swap of the 3D screen ($a22e) calls $ccaa and then waits for the vertical
; blank, because the display takes the new front buffer there and the game must
; not draw into the old one before that. With the fast bitmaps the game does
; not draw into chip memory. Only the copy at the next swap does. So wait for
; the vertical blank before the swap, not behind it: the game has done the next
; frame in that time.
; The call replaces $a22e: jsr $ccaa.l. The wait loop of the game follows:
; tst.w $ab38.l, bpl, tst.b $4a56.l, beq.
_swap3d	move.l	(sp),a0			;$a234
	move.l	(2,a0),a1		;not negative: no interrupts now
	move.l	(10,a0),a0		;not 0: vertical blank since the last swap
.wait	tst.w	(a1)
	bpl.b	.wait
	tst.b	(a0)
	beq.b	.wait
	move.l	(_base,pc),a0
	add.l	#$ccaa,a0
	jsr	(a0)
	add.l	#$a244-$a234,(sp)	;behind the wait loop
	rts

; The game can draw into the front buffer: $d0c6 makes it the draw target and
; $d0f4 goes back. Copy the fast bitmap of the front buffer when this ends.
; The call replaces $d0f8: movea.l $d118.l,a0.
_front	move.l	(sp),a0			;$d0fe
	move.l	($d108-$d0fe,a0),a0	;address of the variable "draw target"
	move.l	(a0),a0
	bsr.b	_flush
	move.l	(sp),a0
	move.l	($d0d0-$d0fe,a0),a0	;address of $d118, from: move.l $4a0a.l,$d118.l
	move.l	(a0),a0
	rts

; Copy a fast bitmap to its chip bitmap. A0 = bitmap record or 0.
_flush	movem.l	d0-d1/a0-a1,-(sp)
	move.l	a0,d0
	beq.b	.x
	move.l	(a0),d0
	sub.l	(_fb,pc),d0
	cmp.l	#FBSIZE*FBNUM,d0
	bcc.b	.x
	divu	#FBSIZE,d0
	lsl.w	#2,d0
	lea	(_pair,pc),a1
	move.l	(a1,d0.w),d1
	beq.b	.x
	move.l	d1,a1
	move.l	(a0),a0
	move.w	#FBSIZE/16-1,d0
.copy	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	dbf	d0,.copy
.x	movem.l	(sp)+,d0-d1/a0-a1
	rts

; One blit. The blit routines of the game write the blitter registers to
; _shadow and not to the hardware. Here: BLTSIZE on the stack, below it the
; return address. If a channel that is on points to memory that is not chip
; memory (a fast bitmap, or a block of the fast heap of the game), do the blit
; with the CPU. If not, write the registers to the blitter and wait until
; it is done (the routines of the game read "blitter not busy" from _shadow).
WAITBLIT MACRO
	btst	#6,(dmaconr,a6)
.wb\@	btst	#6,(dmaconr,a6)
	bne.b	.wb\@
	ENDM
INFB	MACRO				;\1 = bit of BLTCON0, \2 = pointer register
	btst	#\1,d6
	beq.b	.nf\@
	cmp.l	(\2,a5),d5
	bls.w	.soft
.nf\@
	ENDM

	RSRESET
w_step	rs.w	1			;2, or -2 for a descending blit
w_ash	rs.w	1			;shift counts for lsr.l
w_bsh	rs.w	1
w_aold	rs.w	1			;word before, for the shift
w_bold	rs.w	1
w_bcon	rs.w	1			;B, if the channel is off
w_w	rs.w	1			;words in a row
w_h	rs.w	1			;rows
w_first	rs.w	1
w_amod	rs.w	1
w_bmod	rs.w	1
w_cmod	rs.w	1
w_dmod	rs.w	1
w_k	rs.w	8			;minterm table
w_SIZE	rs.b	0

_blit	movem.l	d0-d7/a0-a6,-(sp)
	move.w	(60,sp),d7		;BLTSIZE
	lea	(_shadow,pc),a5
	lea	(_custom),a6
	move.w	(dmacon,a5),d0		;a routine sets "blitter priority" here
	beq.b	.nodma
	move.w	d0,(dmacon,a6)
	clr.w	(dmacon,a5)
.nodma	move.w	(bltcon0,a5),d6
	IFND	SOFTBLIT
	move.l	#CHIPMEMSIZE,d5
	INFB	8,bltdpt
	INFB	9,bltcpt
	INFB	10,bltbpt
	INFB	11,bltapt
	WAITBLIT
	move.w	d6,(bltcon0,a6)
	move.w	(bltcon1,a5),(bltcon1,a6)
	move.l	(bltafwm,a5),(bltafwm,a6)
	move.l	(bltcpt,a5),(bltcpt,a6)
	move.l	(bltbpt,a5),(bltbpt,a6)
	move.l	(bltapt,a5),(bltapt,a6)
	move.l	(bltdpt,a5),(bltdpt,a6)
	move.l	(bltcmod,a5),(bltcmod,a6)
	move.l	(bltamod,a5),(bltamod,a6)
	move.w	(bltcdat,a5),(bltcdat,a6)
	move.w	(bltbdat,a5),(bltbdat,a6)
	move.w	(bltadat,a5),(bltadat,a6)
	move.w	d7,(bltsize,a6)
	WAITBLIT
	bra.w	.done
	ENDC

.soft	WAITBLIT			;a blit before this one must end first
	lea	(_work,pc),a4
	move.w	d7,d0
	and.w	#$3f,d0
	bne.b	.w1
	moveq	#64,d0
.w1	move.w	d0,(w_w,a4)
	lsr.w	#6,d7
	bne.b	.h1
	move.w	#1024,d7
.h1	move.w	d7,(w_h,a4)
	move.l	(bltapt,a5),a0
	move.l	(bltbpt,a5),a1
	move.l	(bltcpt,a5),a2
	move.l	(bltdpt,a5),a3

	; the common blit: copy B through the mask A, no shift ($07ca)
	cmp.w	#$07ca,d6
	bne.b	.any
	tst.w	(bltcon1,a5)
	bne.b	.any
	move.w	(bltadat,a5),d3
.frow	move.w	(w_w,a4),d5
	move.w	d3,d0
	and.w	(bltafwm,a5),d0
.fcol	subq.w	#1,d5
	bne.b	.fmid
	and.w	(bltalwm,a5),d0
.fmid	move.w	(a1)+,d1
	move.w	(a2)+,d2
	eor.w	d2,d1
	and.w	d0,d1
	eor.w	d2,d1
	move.w	d1,(a3)+
	move.w	d3,d0
	tst.w	d5
	bne.b	.fcol
	add.w	(bltbmod,a5),a1
	add.w	(bltcmod,a5),a2
	add.w	(bltdmod,a5),a3
	subq.w	#1,d7
	bne.b	.frow
	bra.w	.done

	; any other blit
.any	move.w	(bltcon1,a5),d5
	moveq	#12,d0
	move.w	d6,d1
	lsr.w	d0,d1			;shift of A
	move.w	d5,d2
	lsr.w	d0,d2			;shift of B
	moveq	#2,d0
	move.l	(bltcmod,a5),d3		;C and B modulo
	move.l	(bltamod,a5),d4		;A and D modulo
	btst	#1,d5
	beq.b	.asc
	moveq	#-2,d0			;descending: the words shift to the left
	neg.w	d1
	add.w	#16,d1
	neg.w	d2
	add.w	#16,d2
	neg.w	d3
	neg.w	d4
	swap	d3
	swap	d4
	neg.w	d3
	neg.w	d4
	swap	d3
	swap	d4
.asc	move.w	d0,(w_step,a4)
	move.w	d1,(w_ash,a4)
	move.w	d2,(w_bsh,a4)
	move.w	d3,(w_bmod,a4)
	swap	d3
	move.w	d3,(w_cmod,a4)
	move.w	d4,(w_dmod,a4)
	swap	d4
	move.w	d4,(w_amod,a4)
	; minterm table: for the bit pairs 7/6, 5/4, 3/2, 1/0 of the minterm,
	; a word (high xor low) and a word (low), each bit as 0 or $ffff
	lea	(w_k,a4),a6
	move.w	d6,d1
	moveq	#3,d0
.k	moveq	#0,d2
	add.b	d1,d1
	subx.w	d2,d2
	moveq	#0,d3
	add.b	d1,d1
	subx.w	d3,d3
	eor.w	d3,d2
	move.w	d2,(a6)+
	move.w	d3,(a6)+
	dbf	d0,.k
	clr.w	(w_aold,a4)
	clr.w	(w_bold,a4)
	; B data register, shifted, for a blit without the B channel
	moveq	#0,d3
	move.w	(bltbdat,a5),d3
	btst	#1,d5
	beq.b	.bc
	swap	d3
.bc	move.w	(w_bsh,a4),d2
	lsr.l	d2,d3
	move.w	d3,(w_bcon,a4)

.row	move.w	(w_w,a4),d5
	st	(w_first,a4)
.col	; A
	move.w	(bltadat,a5),d0
	btst	#3,(bltcon0,a5)
	beq.b	.a1
	move.w	(a0),d0
	add.w	(w_step,a4),a0
.a1	tst.b	(w_first,a4)
	beq.b	.a2
	and.w	(bltafwm,a5),d0
	sf	(w_first,a4)
.a2	cmp.w	#1,d5
	bne.b	.a3
	and.w	(bltalwm,a5),d0
.a3	move.w	(w_ash,a4),d4
	btst	#1,(bltcon1+1,a5)
	bne.b	.ad
	move.w	(w_aold,a4),d3
	swap	d3
	move.w	d0,d3
	bra.b	.as
.ad	move.w	d0,d3
	swap	d3
	move.w	(w_aold,a4),d3
.as	move.w	d0,(w_aold,a4)
	lsr.l	d4,d3
	move.w	d3,d0
	; B
	move.w	(w_bcon,a4),d1
	btst	#2,(bltcon0,a5)
	beq.b	.b3
	move.w	(a1),d1
	add.w	(w_step,a4),a1
	move.w	(w_bsh,a4),d4
	btst	#1,(bltcon1+1,a5)
	bne.b	.bd
	move.w	(w_bold,a4),d3
	swap	d3
	move.w	d1,d3
	bra.b	.bs
.bd	move.w	d1,d3
	swap	d3
	move.w	(w_bold,a4),d3
.bs	move.w	d1,(w_bold,a4)
	lsr.l	d4,d3
	move.w	d3,d1
.b3	; C
	move.w	(bltcdat,a5),d2
	btst	#1,(bltcon0,a5)
	beq.b	.c1
	move.w	(a2),d2
	add.w	(w_step,a4),a2
.c1	; D = minterm of A (d0), B (d1), C (d2)
	lea	(w_k,a4),a6
	move.w	(a6)+,d3
	and.w	d2,d3
	move.w	(a6)+,d6
	eor.w	d6,d3			;A and B
	move.w	(a6)+,d4
	and.w	d2,d4
	move.w	(a6)+,d6
	eor.w	d6,d4			;A and not B
	eor.w	d4,d3
	and.w	d1,d3
	eor.w	d4,d3			;A
	move.w	(a6)+,d4
	and.w	d2,d4
	move.w	(a6)+,d6
	eor.w	d6,d4			;not A and B
	move.w	(a6)+,d7
	and.w	d2,d7
	move.w	(a6)+,d6
	eor.w	d6,d7			;not A and not B
	eor.w	d7,d4
	and.w	d1,d4
	eor.w	d7,d4			;not A
	eor.w	d4,d3
	and.w	d0,d3
	eor.w	d4,d3
	btst	#0,(bltcon0,a5)
	beq.b	.d1
	move.w	d3,(a3)
	add.w	(w_step,a4),a3
.d1	subq.w	#1,d5
	bne.w	.col
	btst	#3,(bltcon0,a5)
	beq.b	.m1
	add.w	(w_amod,a4),a0
.m1	btst	#2,(bltcon0,a5)
	beq.b	.m2
	add.w	(w_bmod,a4),a1
.m2	btst	#1,(bltcon0,a5)
	beq.b	.m3
	add.w	(w_cmod,a4),a2
.m3	btst	#0,(bltcon0,a5)
	beq.b	.m4
	add.w	(w_dmod,a4),a3
.m4	subq.w	#1,(w_h,a4)
	bne.w	.row

.done	movem.l	(sp)+,d0-d7/a0-a6
	addq.l	#2,sp			;BLTSIZE
	rts

_base	dc.l	0			;address of the code of the game
_fb	dc.l	0			;the fast bitmaps
_pair	dcb.l	FBNUM,0			;the chip bitmap of each fast bitmap
_verok	dc.w	0
_work	dcb.b	w_SIZE,0
_shadow	dcb.b	$100,0			;the blitter registers, as the game wrote them

;----------------------------------------------------------------------------
; Earth and ground maps of the DOS version
;
; The DOS version of the game has three models of the Earth and the Amiga
; version has only the one with the lowest detail. The ground maps of the two
; launch sites have about three times the points in the DOS version. The
; resource files have the same format and the same packing in both versions.
; The slave contains the packed data of the best Earth model and of the two
; ground maps of the DOS version (tools/pcdata.py). It gives them to the game
; in the place of the Amiga resources.

	IFND	NOPCDATA
	INCLUDE	"pc/pc.i"

; The game has read the file _index and made its table of resources ($172e).
; An entry has 26 bytes: 0 name (8 characters), 8 packing, 9 archive (from 1),
; $a type (index into the type table), $c offset in the archive, $10 packed
; length (word), $12 unpacked length (word), $14 address of the data, $18 use
; count. Change the entries of the three resources: packing and lengths of the
; DOS data, archive $7f, and as offset the place of the data in the slave.
; The call replaces $190a: jsr $b108.l (free the buffer of the file).
_resindex
	movem.l	d0-d3/a0-a3,-(sp)
	move.l	(_base,pc),a1
	add.l	#$b108,a1
	jsr	(a1)
	move.l	(_base,pc),a3
	move.l	a3,a0
	add.l	#$1862,a0		;in: move.l a0,$13b0.l
	move.l	(a0),a0
	move.l	(a0),a0			;table of resources
	move.l	a3,a1
	add.l	#$1840,a1		;in: move.w d0,$13b4.l
	move.l	(a1),a1
	move.w	(a1),d3			;number of entries
	add.l	#$1894,a3		;in: lea $d2.l,a2
	move.l	(a3),a3			;type table: 10 bytes for each type, 0 name
	bra.b	.next
.entry	moveq	#0,d0
	move.b	($a,a0),d0
	mulu	#10,d0
	move.l	(a3,d0.l),d0		;type
	lea	(_pctab,pc),a1
.try	move.l	(a1),d1
	beq.b	.no
	cmp.l	d1,d0
	bne.b	.other
	move.l	(4,a1),d1
	cmp.l	(a0),d1
	bne.b	.other
	move.l	(8,a1),d1
	cmp.l	(4,a0),d1
	bne.b	.other
	move.b	(13,a1),(8,a0)
	move.b	#$7f,(9,a0)
	move.l	(18,a1),($c,a0)
	move.w	(14,a1),($10,a0)
	move.w	(16,a1),($12,a0)
	bra.b	.no
.other	lea	(22,a1),a1
	bra.b	.try
.no	lea	($1a,a0),a0
.next	dbf	d3,.entry
	movem.l	(sp)+,d0-d3/a0-a3
	rts

; The Earth file has a table with the offset of each block from the start of
; the file, as a word. The game adds this word as a signed number, so a block
; can not start behind byte 32767. The Earth model of the Amiga version has
; 14744 bytes. The best model of the DOS version has 35142 bytes. Three places
; in the game add a block offset to the start of the file. Add it as a number
; without sign there.
; _earth1 replaces $3853e in the load routine of the Earth:
; move.w (a1),d0, movea.l a0,a1, adda.w d0,a1.
_earth1	moveq	#0,d0
	move.w	(a1),d0
	move.l	a0,a1
	add.l	d0,a1
	rts

; _earth2 replaces $38796 in the draw routine of a block:
; adda.w d0,a0, move.l a0,-(a7), adda.w (a0),a0.
_earth2	and.l	#$ffff,d0
	add.l	d0,a0
	move.l	(sp),-(sp)
	move.l	a0,(4,sp)		;move.l a0,-(a7) of the game
	add.w	(a0),a0			;from the block to its points: a short way
	rts

; _earth3 replaces $37ef2: adda.w d0,a0, bsr.w $38714.
_earth3	and.l	#$ffff,d0
	add.l	d0,a0
	move.l	(_base,pc),-(sp)
	add.l	#$38714,(sp)
	rts

; The game reads the packed data of a resource from its archive ($1e98). It
; has a buffer of the packed length. For archive $7f, copy the data from the
; slave and continue behind the read.
; The call replaces $1eca: moveq #0,d0, move.b 9(a0),d0, subq.w #1,d0.
; A0 = entry, A1 = buffer. On the stack: return address, A0, and the registers
; A0 and A2 that the routine saved.
_resread
	cmp.b	#$7f,(9,a0)
	beq.b	.pc
	moveq	#0,d0
	move.b	(9,a0),d0
	subq.w	#1,d0
	rts
.pc	addq.l	#8,sp
	lea	(_pctab,pc),a2
	add.l	($c,a0),a2
	moveq	#0,d0
	move.w	($10,a0),d0
	move.l	a1,a0
.copy	move.b	(a2)+,(a0)+
	subq.l	#1,d0
	bne.b	.copy
	move.l	(_base,pc),a0
	add.l	#$1f66,a0		;movea.l a1,a0, jsr $b12c.l, movem.l (sp)+,a0/a2, rts
	jmp	(a0)

	ENDC

	IFD	FRAMECOUNT
; Test build: count the frames in the long at $f8.
; The call replaces $ca84: move.l $49ec.l,d0 (the clock of the game).
_framecount
	addq.l	#1,($f8).w
	move.l	a0,-(sp)
	move.l	(4,sp),a0		;$ca8a: sub.l $49f0.l,d0
	move.l	(2,a0),a0
	move.l	(-4,a0),d0
	move.l	(sp)+,a0
	rts
	ENDC

; < a0: program name
; < a1: arguments
; < d0: argument string length
; < a5: patch routine (0 if no patch routine)

_load_exe:
	movem.l	d0-a6,-(a7)
	move.l	d0,d2
	move.l	a0,a3
	move.l	a1,a4
	move.l	a0,d1
	jsr	(_LVOLoadSeg,a6)
	move.l	d0,d7			;D7 = segment
	beq	.end			;file not found

	;patch here
	cmp.l	#0,A5
	beq.b	.skip
	movem.l	d2/d7/a4,-(a7)

	jsr	(a5)
	bsr	_flushcache
	movem.l	(a7)+,d2/d7/a4
.skip
	;call
	move.l	d7,a1
	add.l	a1,a1
	add.l	a1,a1

	move.l	a4,a0
	move.l	($44,a7),d0		;stacksize
	sub.l	#5*4,d0			;required for MANX stack check
	movem.l	d0/d7/a2/a6,-(a7)
	move.l	d2,d0			; argument string length
	jsr	(4,a1)
	movem.l	(a7)+,d1/d7/a2/a6

	;remove exe
	move.l	d7,d1
	jsr	(_LVOUnLoadSeg,a6)

	movem.l	(a7)+,d0-a6
	rts

.end
	move.l	a3,-(a7)
	jsr	(_LVOIoErr,a6)
	move.l	d0,-(a7)
	pea	TDREASON_DOSREAD
	move.l	(_resload,pc),-(a7)
	add.l	#resload_Abort,(a7)
	rts


; < D0: numbers of vertical positions to wait
beamdelay
.bd_loop1
	move.w  d0,-(a7)
        move.b	$dff006,d0	; VPOS
.bd_loop2
	cmp.b	$dff006,d0
	beq.s	.bd_loop2
	move.w	(a7)+,d0
	dbf	d0,.bd_loop1
	rts

_tag		dc.l	WHDLTAG_CUSTOM1_GET
skip_intro	dc.l	0
		dc.l	WHDLTAG_ATTNFLAGS_GET
_attn		dc.l	0
		dc.l	0
vbl_counter
	dc.l	0

	IFND	NOPCDATA
; The data is at the end of the slave, so that it is not between the code and
; the variables.
; type, name of the Amiga resource, packing, packed and unpacked length, data
_pctab
	IFND	NOPCEARTH
	dc.l	'plan','eart','h3  '
	dc.w	PC_EARTH_PACKING,PC_EARTH_PACKED,PC_EARTH_UNPACKED
	dc.l	_pcearth-_pctab
	ENDC
	IFND	NOPCMAPS
	dc.l	'mppr','ksc ','    '
	dc.w	PC_KSC_PACKING,PC_KSC_PACKED,PC_KSC_UNPACKED
	dc.l	_pcksc-_pctab
	dc.l	'mppr','vand','    '
	dc.w	PC_VAND_PACKING,PC_VAND_PACKED,PC_VAND_UNPACKED
	dc.l	_pcvand-_pctab
	ENDC
	dc.l	0
_pcearth	INCBIN	"pc/earth.bin"
	EVEN
_pcksc	INCBIN	"pc/ksc.bin"
	EVEN
_pcvand	INCBIN	"pc/vand.bin"
	EVEN
	ENDC
	END
