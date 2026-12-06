;*---------------------------------------------------------------------------
;  :Program.	simulcra.asm
;  :Contents.	Slave for "Simulcra" from Simulcra
;  :Author.	Graham, Wepl
;  :Original	
;  :Version.	$Id: Simulcra.asm 1.3 2003/11/08 14:31:19 wepl Exp $
;  :History.	07.11.03 started based on resourced slave from Graham
;		29.11.26 enhanced slave version: engine in fast memory
;  :Requires.	-
;  :Copyright.	Public Domain
;  :Language.	68000 Assembler
;  :Translator.	Devpac 3.14, Barfly 2.9
;  :To Do.
;---------------------------------------------------------------------------*

	INCLUDE	whdload.i
	INCLUDE	whdmacros.i
	INCLUDE	exec/execbase.i

	IFD BARFLY
	OUTPUT	"wart:s/simulcra/Simulcra.Slave"
	BOPT	O+				;enable optimizing
	BOPT	OG+				;enable optimizing
	BOPT	ODd-				;disable mul optimizing
	BOPT	ODe-				;disable mul optimizing
	BOPT	w4-				;disable 64k warnings
	SUPER
	ENDC

; The game program is a relocatable file. Its start code moves the text to TEXT and
; adds TEXT to every address that the relocation table lists. The table stays in
; memory behind the loaded file until the game clears its BSS.
TEXT	= $1000			;where the game puts its text
LOADADR	= $D200			;where the slave loads the file (header of $1c bytes)
TEXTLEN	= $3BF68		;length of the text
RELTAB	= LOADADR+$1C+TEXTLEN	;relocation table
; The engine block: all game logic and all 3D code, with the tables between the
; routines. The slave moves this block to fast memory.
ENG0	= $9FDE			;first address of the block
ENG1	= $1F2F4		;first address behind the block
ENGLEN	= ENG1-ENG0
; Seven copper lists with the colors of the 3D view are in the block. The display
; hardware reads them, so they stay where they are in chip memory.
COP0	= $128B6		;first address of the copper lists
COP1	= $12932		;first address behind them
STACK	= $1000			;supervisor stack at the start of ExpMem
ENGROOM	= (ENGLEN+$FFF)&$FFFFF000
HISTROOM = $2000			;records of the interpolation (HISTSIZE)
	IFND POOL
POOL	= $38000			;memory for the allocator of the game
	ENDC
EXPSIZE	= STACK+ENGROOM+HISTROOM+POOL
HISCORE	= $AACA			;high score table, in the engine block
LOADLEN	= $3D400		;length of the loaded file
LOADSUM	= $92DD7A04		;sum of its longs, for the supported game version
; Game routines and variables that the fixed step rate uses.
STEP	= $1362A		;one logic step: runs the script of every object
RENDER	= $C9E0			;draws one frame and shows it
FIELDS	= $50BE			;long, counts the fields (the game's VBL interrupt)
CAMOLD	= 4932			;(a5) long, copied to CAMNEW before each frame
CAMNEW	= 4936
PALCYC	= 680			;(a5) word, color pulse position, +2 for each frame
PALFADE	= 2270			;(a5) word, fade level, changes for each frame

;============================================================================

_base		SLAVE_HEADER			;ws_Security + ws_ID
		dc.w	16			;ws_Version
		dc.w	WHDLF_NoError|WHDLF_Disk|WHDLF_EmulTrap|WHDLF_EmulTrapV	;ws_flags
		dc.l	$80000			;ws_BaseMemSize
		dc.l	0			;ws_ExecInstall
		dc.w	_start-_base		;ws_GameLoader
		dc.w	0			;ws_CurrentDir
		dc.w	0			;ws_DontCache
_keydebug	dc.b	0			;ws_keydebug
_keyexit	dc.b	$59			;ws_keyexit = F10
_expmem		dc.l	EXPSIZE			;ws_ExpMem
		dc.w	_name-_base		;ws_name
		dc.w	_copy-_base		;ws_copy
		dc.w	_info-_base		;ws_info
		dc.w	0			;ws_kickname
		dc.l	0			;ws_kicksize
		dc.w	0			;ws_crc

;============================================================================

	IFD BARFLY
	DOSCMD	"WDate  >T:date"
	ENDC

_name		dc.b	"Simulcra",0
_copy		dc.b	"1990 Graftgold",0
_info		dc.b	"adapted by Graham/Oxyron & Wepl",10
		dc.b	"Custom enhanced slave",10
		dc.b	"https://github.com/arttu76/enhanced-whd-slaves",10
		dc.b	"Version 2.0 "
		INCBIN	".date"
		dc.b	0
		dc.b	"$VER: Simulcra.Slave 2.0 "
		INCBIN	".date"
		dc.b	0
_namehi		dc.b	'Simulcra.hi',0
	EVEN

;======================================================================

_start	lea	(_resload,pc),a1
	move.l	a0,(a1)
	move.l	a0,a2			;A2 = resload
	move.l	(_expmem,pc),a7
	add.w	#STACK,a7

	lea	(_tags,pc),a0
	jsr	(resload_Control,a2)

	move.l	#$AA00,d0
	move.l	#$3D400,d1
	moveq	#1,d2			;disk
	lea	($D200).l,a0
	move.l	a0,a3
	jsr	(resload_DiskLoad,a2)

	; The enhancements use fixed addresses of the game program. Another
	; version of the program runs as with version 1.1 of the slave.
	move.l	a3,a0
	move.l	#LOADLEN/4-1,d0
	moveq	#0,d5
.sum	add.l	(a0)+,d5
	dbf	d0,.sum

	lea	(_pl,pc),a0
	move.l	a3,a1
	jsr	(resload_Patch,a2)

	cmp.l	#LOADSUM,d5
	bne.b	.other
	IFD PLAIN
	lea	(_plplain,pc),a0	;test build: no enhancement
	ELSE
	lea	(_plenh,pc),a0
	ENDC
	move.l	a3,a1
	jsr	(resload_Patch,a2)
.other

	move.w	#$4A6D,d0
	move.l	(_c2,pc),d1
	beq.b	lbC0000B2
	move.w	d0,($16FA8).l
lbC0000B2
	move.l	(_c3,pc),d1
	beq.b	lbC0000D0
	move.w	d0,($20326).l
	move.l	#$20000298,($174C8).l
	move.w	#$1C2,($174B6).l
lbC0000D0
	move.l	(_c4,pc),d1
	beq.b	lbC0000F0
	move.l	#$4E714A6D,($20246).l
	move.w	#$6006,($2024C).l
	move.w	#$2000,($174AC).l
lbC0000F0

	jmp	(a3)

_pl	PL_START
	PL_NOP	$4496,2
	PL_S	$4544,$45b6-$4544	;expmem detection
	PL_R	$4664			;chipmem detection
	PL_P	$4c50,_load
	PL_P	$4d66,_load
	PL_S	$4fca,$4ff2-$4fca	;disk access
	PL_PS	$601a,_keyboard
	PL_L	$69e6,-2		;CEND
	PL_PS	$6eb2,lbC000194
	PL_PS	$6f2a,lbC000182
	PL_PS	$6f6a,lbC000172
	PL_PS	$6fc2,lbC000162
	PL_PS	$7000,lbC00014C
	PL_PS	$7078,lbC00013C
	PL_PS	$11716-$d200,_loadhi
	PL_P	$ad50,_savehi
	PL_END

	IFD PLAIN
; Test build for comparison pictures: slave 1.1 with the fixed viewpoint only.
_plplain
	PL_START
	PL_PS	$4496,_plainhook	;as _engine: the game has moved its text
	PL_END
_plainhook
	move.l	a0,-(sp)
	move.w	#$4EB9,($AE64).l	;jsr _plainstep, was: jsr $1362A
	lea	(_plainstep,pc),a0
	move.l	a0,($AE66).l
	move.l	(_resload,pc),a0
	jsr	(resload_FlushCache,a0)
	move.l	(sp)+,a0
	jmp	($560C).l
_plainstep
	bsr.b	_viewpoint
	jmp	(STEP).l
	ENDC

	IFD VPH
; Test build for comparison pictures: hold the player craft at VPX, VPZ with the
; direction VPH. The player is the first object at the position in 468(a5),
; 470(a5), and the three objects behind it in the list are its parts.
_viewpoint
	movem.l	d0-d1/a0,-(sp)
	move.l	(510,a5),d0
.find	beq.b	.done
	move.l	d0,a0
	move.w	(8,a0),d1
	cmp.w	(468,a5),d1
	bne.b	.next
	move.w	(16,a0),d1
	cmp.w	(470,a5),d1
	beq.b	.found
.next	move.l	(4,a0),d0
	bra.b	.find
.found	moveq	#3,d1
.set	move.w	#VPX,(8,a0)
	move.w	#VPZ,(16,a0)
	move.w	#VPH,(38,a0)
	move.l	(4,a0),d0
	beq.b	.cam
	move.l	d0,a0
	tst.w	(2,a0)
	dbne	d1,.set
.cam	move.w	#-VPH,(2074,a5)
	clr.w	(680,a5)		;no color pulse: the same colors in each frame
.done	movem.l	(sp)+,d0-d1/a0
	rts
	ENDC

; The enhancements, for the supported game version only.
_plenh	PL_START
	PL_PS	$4496,_engine		;was: move.l a5,sp (removed), bsr $560C
	IF POOL
	PL_PS	$4544,_fastmem		;in the detection of expansion memory that
	PL_S	$454A,$45B6-$454A	;version 1.1 skips
	ENDC
	PL_END

_keyboard
	move.b	($BFEC01).l,d0		;original
	move.l	d0,-(sp)
	ror.b	#1,d0
	not.b	d0
	cmp.b	#$78,d0
	beq.b	lbC000A36
	cmp.b	(_keyexit,pc),d0
	beq.b	lbC000A36
	move.l	(sp)+,d0
	rts

lbC00013C
	move.w	d0,($9C,a0)
	move.w	d0,($9C,a0)
	asl.b	#5,d0
	rts

lbC00014C
	move.w	#8,($DFF09C).l
	move.w	#8,($DFF09C).l
	addq.l	#2,(a7)
	rts

lbC000162
	move.w	d0,($9C,a0)
	move.w	d0,($9C,a0)
	add.b	d0,d0
	rts

lbC000172
	move.w	d0,($9C,a0)
	move.w	d0,($9C,a0)
	lsr.w	#3,d0
	rts

lbC000182
	move.w	d0,($9C,a0)
	move.w	d0,($9C,a0)
	bclr	#12,d0
	addq.l	#2,(a7)
	rts

lbC000194
	move.w	#$2000,($DFF09C).l
	move.w	#$2000,($DFF09C).l
	addq.l	#2,(a7)
	rts

_load	movem.l	d2-d7/a0-a6,-(sp)
	lsr.w	#1,d3
	addx.w	d4,d4
	mulu.w	#11,d4
	subq.w	#1,d5
	add.w	d5,d4
	mulu.w	#$200,d4
	mulu.w	#$200,d6
	beq.b	lbC0001DA
	move.l	d4,d0
	move.l	d6,d1
	moveq	#1,d2
	movea.l	a2,a0
	movea.l	(_resload,pc),a2
	jsr	(resload_DiskLoad,a2)
lbC0001DA	movem.l	(sp)+,d2-d7/a0-a6
	moveq	#0,d0
	moveq	#0,d1
	rts

_loadhi	movem.l	d0-d7/a0-a6,-(sp)
	lea	(_namehi,pc),a0
	movea.l	(_resload,pc),a2
	jsr	(resload_GetFileSize,a2)
	cmp.l	#$6E,d0
	bne.b	lbC000240
	lea	(_namehi,pc),a0
	bsr	_hiscore
	movea.l	(_resload,pc),a2
	jsr	(resload_LoadFile,a2)
lbC000240	movem.l	(sp)+,d0-d7/a0-a6
	sub.l	a0,d0			;original
	addq.l	#2,d0			;original
	move.l	d0,(a0)+		;original
	rts

_savehi	movem.l	d0-d7/a0-a6,-(sp)
	move.l	(_c2,pc),d1
	add.l	(_c3,pc),d1
	add.l	(_c4,pc),d1
	bne.b	lbC000276
	lea	(_namehi,pc),a0
	bsr	_hiscore
	moveq	#$6E,d0
	movea.l	(_resload,pc),a2
	jsr	(resload_SaveFile,a2)
lbC000276
	movem.l	(sp)+,d0-d7/a0-a6
	movem.l	(sp)+,d2/d3/a2/a3	;original
	rts

lbC000A36	move.l	#TDREASON_OK,-(sp)
	movea.l	(_resload,pc),a0
	jmp	(resload_Abort,a0)

;======================================================================
; Move the engine block to fast memory.
; The game calls this from its start code at $547A, after it moved and relocated
; its text. The block goes to ExpMem+STACK. Every relocation entry that points
; into the block gets the distance added. An entry that is itself in the block
; is changed in the moved block, all other entries are changed in place.
; The block at its old place is not used after this.

_engine	movem.l	d0-d2/a0-a3,-(sp)
	move.l	(_expmem,pc),a1
	add.w	#STACK,a1
	move.l	a1,d2
	sub.l	#ENG0,d2		;D2 = distance
	lea	(_delta,pc),a0
	move.l	d2,(a0)
	lea	(ENG0).l,a0
	move.l	#(ENGLEN+3)/4-1,d0
.copy	move.l	(a0)+,(a1)+
	dbf	d0,.copy
	lea	(RELTAB).l,a2
	lea	(TEXT).l,a0
	add.l	(a2)+,a0		;first entry
	moveq	#0,d0
.entry	move.l	(a0),d1
	cmp.l	#ENG0,d1
	blo.b	.next
	cmp.l	#ENG1,d1
	bhs.b	.next
	cmp.l	#COP0,d1
	blo.b	.move
	cmp.l	#COP1,d1
	blo.b	.next			;a pointer to a copper list stays
.move	add.l	d2,d1
	move.l	a0,a3
	cmp.l	#ENG0,a0
	blo.b	.store
	cmp.l	#ENG1,a0
	bhs.b	.store
	add.l	d2,a3
.store	move.l	d1,(a3)
.next	move.b	(a2)+,d0
	beq.b	.done
	cmp.b	#1,d0
	bne.b	.add
	add.w	#254,a0
	bra.b	.next
.add	add.l	d0,a0
	bra.b	.entry
.done
	IFD TRASH
	; test build: an ILLEGAL in every word of the old block shows each use of it
	lea	(ENG0).l,a0
.trash	cmp.l	#COP0,a0
	blo.b	.ill
	cmp.l	#COP1,a0
	blo.b	.keep
.ill	move.w	#$4AFC,(a0)
.keep	addq.l	#2,a0
	cmp.l	#ENG1,a0
	blo.b	.trash
	ENDC
	lea	(_plengine,pc),a0	;patches in the moved block
	lea	(ENG0).l,a1
	add.l	d2,a1			;start of the moved block
	move.l	(_resload,pc),a2
	jsr	(resload_Patch,a2)
	move.l	(_attn,pc),d0
	btst	#AFB_68020,d0
	beq.b	.slow			;68000: the game keeps its own timing
	lea	(_pltime,pc),a0
	lea	(ENG0).l,a1
	add.l	d2,a1
	jsr	(resload_Patch,a2)
	lea	(_smc,pc),a0
	move.l	a0,($84).w		;trap #1, the game does not use it
	lea	(_v,pc),a0		;records behind the moved block
	move.l	(_expmem,pc),a1
	add.l	#STACK+ENGROOM,a1
	moveq	#3,d0
.rec	move.l	a1,(a0)+		;v_rec, v_save
	add.w	#RSIZE,a1
	dbf	d0,.rec
	IFND NOCACHE
	; WHDLoad turns both caches off if it has no MMU, because the game is in
	; BaseMem. With _smc the engine is safe for the instruction cache.
	move.l	#CACRF_EnableI,d0
	move.l	d0,d1
	jsr	(resload_SetCACR,a2)
	ENDC
.slow
	move.l	(_resload,pc),a0
	jsr	(resload_FlushCache,a0)
	movem.l	(sp)+,d0-d2/a0-a3
	jmp	($560C).l		;the call that the patch replaced

; Offsets are relative to the start of the block.
_plengine
	PL_START
	PL_PS	$12860-ENG0,_copper		;was: lea $128B6(pc),a1, move.w 2172(a5),d0
	PL_NOP	$12866-ENG0,2
	PL_PS	$AD30-ENG0,_fadein		;was move.w #255,2170(a5)
	PL_PS	$AD54-ENG0,_mapkey		;was: beq.b $AD5C, bsr $D1EA
	PL_PS	$C486-ENG0,_fade0		;map: was move.w #0,2170(a5), then a fade
	PL_PS	$C494-ENG0,_fade255		;was move.w #255,2170(a5), then a fade
	PL_PS	$C576-ENG0,_fade0		;end of the map
	PL_PS	$1AA56-ENG0,_mapblock		;was: bsr $1AA84, jsr $B086
	PL_NOP	$1AA5C-ENG0,4
	PL_END

; Patches for a 68020 or better.
_pltime	PL_START
	PL_P	$AE64-ENG0,_cycle	;was: 1 to 3 logic steps, then one frame
	PL_L	$1A40E-ENG0,$90780000+WINVAR	;was: subi.w #320,d0  now: sub.w WINVAR.w,d0
	PL_L	$1A42C-ENG0,$D2780000+WINVAR+2	;was: addi.w #320,d1  now: add.w (WINVAR+2).w,d1
	PL_L	$1A466-ENG0,$90780000+WINVAR+4	;the same for z
	PL_L	$1A484-ENG0,$D2780000+WINVAR+6
	; movem.l REGS,ADDRESS that writes instructions -> trap #1, see _smc
	PL_W	$1BD1C-ENG0,$4E41
	PL_W	$1BD24-ENG0,$4E41
	PL_W	$1BD2C-ENG0,$4E41
	PL_W	$1EBD8-ENG0,$4E41
	PL_W	$1EC76-ENG0,$4E41
	PL_W	$1ECDA-ENG0,$4E41
	PL_W	$1ECE2-ENG0,$4E41
	PL_W	$1EE32-ENG0,$4E41
	PL_W	$1EE3A-ENG0,$4E41
	PL_W	$1EECE-ENG0,$4E41
	PL_W	$1EED6-ENG0,$4E41
	PL_W	$1EF64-ENG0,$4E41
	PL_W	$1EF6C-ENG0,$4E41
	PL_W	$1EF74-ENG0,$4E41
	PL_END

;======================================================================
; Self-modifying code and the instruction cache.
; The polygon routine ($1BD06) and the line routine ($1EBB6) write the plane
; instructions for the color into their own loops, with 14 instructions of the
; form movem.l REGS,ADDRESS.L (48F9 MASK ADDRESS). REGS is d5-d6/a7 (mask $8060)
; or a5-a7 (mask $E000). The stack pointer holds data there, so the routines
; have no stack. In fast memory the instruction cache can still hold the old
; loop. The slave changes the first word of each movem to trap #1. The trap
; handler does the write and removes the changed code from the cache. It skips
; both if the loop already has these instructions.

_smc	movem.l	d0/a0-a1,-(sp)
	move.l	(12+2,sp),a0		;return address: MASK, ADDRESS
	move.w	(a0)+,d0
	move.l	(a0)+,a1
	move.l	a0,(12+2,sp)
	move	usp,a0
	cmp.w	#$8060,d0
	beq.b	.d5d6
	cmp.l	(a1),a5
	bne.b	.wa
	cmp.l	(4,a1),a6
	bne.b	.wa
	cmp.l	(8,a1),a0
	beq.b	.done
.wa	move.l	a5,(a1)
	move.l	a6,(4,a1)
	bra.b	.usp
.d5d6	cmp.l	(a1),d5
	bne.b	.wd
	cmp.l	(4,a1),d6
	bne.b	.wd
	cmp.l	(8,a1),a0
	beq.b	.done
.wd	move.l	d5,(a1)
	move.l	d6,(4,a1)
.usp	move.l	a0,(8,a1)
	move.l	(_attn,pc),d0
	btst	#AFB_68040,d0
	bne.b	.c040
	dc.l	$4E7A0002		;movec cacr,d0
	or.w	#$0008,d0		;CI: clear the instruction cache
	dc.l	$4E7B0002		;movec d0,cacr
	bra.b	.done
.c040	dc.w	$F4E9			;cpushl bc,(a1): write data out, then clear both caches
	lea	(11,a1),a1
	dc.w	$F4E9			;cpushl bc,(a1)
	nop
.done	movem.l	(sp)+,d0/a0-a1
	rte

;======================================================================
; Fixed step rate.
; The game does its logic in two parts. The cycle part (controls, timers, new
; enemies) runs one time for each frame. The step part (STEP, the scripts of
; all objects) runs one, two or three times for each frame: the game counts
; its frames each second and takes 1 step at 21 or more, 2 steps at 8 to 20,
; and 3 steps at 7 or less. An A500 draws about 10 frames each second, so it
; does 10 cycle parts and 20 steps each second. A faster machine does more
; cycle parts and, at 21 frames or more, a different number of steps.
;
; This routine replaces the end of the game's cycle routine at $AE14, from the
; first call of STEP. It keeps the schedule of the A500: one cycle part for
; each 5 fields and two steps in it. It draws a frame after each step if the
; machine is fast enough, so the player sees each state of the game world.
; Time is counted in half fields: 5 for a step, 10 for a cycle.

_cycle	move.l	a2,-(sp)
	lea	(_v,pc),a2
.wait	bsr.w	_due
	move.l	d0,d1
	sub.l	(v_next,a2),d1		;time that the logic is behind
	cmp.l	#3*PCYCLE,d1
	bgt.b	.sync			;after a pause or a long cycle
	cmp.l	#-PCYCLE,d1
	bge.b	.early
.sync	move.l	d0,(v_next,a2)		;restart the game time
	clr.w	(v_valid,a2)
	bra.b	.go
.early	tst.l	d1
	blt.b	.wait			;too early for the first step
.go	move.l	(v_next,a2),d0
	move.l	d0,(v_t,a2)		;game time of this cycle
	bsr.w	_dostep
	lea	(_v,pc),a2
	sf	(v_b,a2)
	st	(v_adv,a2)
.loop	tst.b	(v_b,a2)
	bne.b	.hasb
	bsr.w	_due			;second step when it is due
	move.l	(v_t,a2),d1
	add.l	#PSTEP,d1
	cmp.l	d1,d0
	blt.b	.draw
	move.l	d1,d0
	bsr.w	_dostep
	lea	(_v,pc),a2
	st	(v_b,a2)
.hasb	tst.b	(v_adv,a2)
	bne.b	.draw			;one frame in each cycle at least
	bsr.w	_due
	move.l	(v_t,a2),d1
	add.l	#PCYCLE,d1
	cmp.l	d1,d0
	bge.b	.end			;the first step of the next cycle is due
.draw	bsr.w	_drawframe
	lea	(_v,pc),a2
	bra.b	.loop
.end	move.l	d1,(v_next,a2)
	bsr.w	_clock			;a third step if the machine is a step behind,
	sub.l	(v_next,a2),d0		;as the game does at 7 frames or less
	cmp.l	#PSTEP,d0
	blt.b	.ret
	move.l	(v_next,a2),d0
	add.l	#PSTEP,(v_next,a2)
	bsr.b	_dostep
.ret	move.l	(sp)+,a2
	rts

; D0 = time in half lines: field counter * 626 + beam line * 2
_clock	move.l	(FIELDS).l,d0
	move.l	($DFF004).l,d1		;VPOSR, VHPOSR
	cmp.l	(FIELDS).l,d0
	bne.b	_clock
	lsr.l	#7,d1
	and.w	#$3FE,d1		;line * 2
	move.w	d1,-(sp)
	move.l	d0,d1
	swap	d1
	mulu	#HL,d0
	mulu	#HL,d1
	swap	d1
	clr.w	d1
	add.l	d1,d0
	moveq	#0,d1
	move.w	(sp)+,d1
	add.l	d1,d0
	rts

; D0 = time at which a frame is visible if the game starts to draw it now
_due	bsr.b	_clock
	add.l	(_v+v_rd,pc),d0
	rts

; One logic step for the game time D0. Stores the camera and the objects in a
; record for the interpolation.
_dostep	move.l	d0,-(sp)
	IFD VPH
	bsr.w	_viewpoint
	ENDC
	lea	(STEP).l,a0
	add.l	(_delta,pc),a0
	jsr	(a0)
	lea	(_v,pc),a0
	move.l	(v_rec,a0),a1		;the oldest record becomes the newest
	move.l	(v_rec+4,a0),(v_rec,a0)
	move.l	(v_rec+8,a0),(v_rec+4,a0)
	move.l	a1,(v_rec+8,a0)
	move.l	(sp)+,(a1)		;r_time
	move.l	a2,-(sp)
	move.l	a1,a2
	lea	(r_cam,a2),a1
	lea	(_camofs,pc),a0
	moveq	#NCAM-1,d1
.cam	move.w	(a0)+,d0
	move.w	(a5,d0.w),(a1)+
	dbf	d1,.cam
	moveq	#0,d1			;number of objects
	move.l	(OBJLIST,a5),d0
.obj	beq.b	.end
	cmp.w	#NOBJ,d1
	bge.b	.end
	move.l	d0,a0
	move.l	a0,(a1)+
	move.w	(8,a0),(a1)+		;the values of _objofs
	move.w	(12,a0),(a1)+
	move.w	(16,a0),(a1)+
	move.w	(38,a0),(a1)+
	move.w	(40,a0),(a1)+
	move.w	(42,a0),(a1)+
	addq.w	#1,d1
	move.l	(4,a0),d0		;next object
	bra.b	.obj
.end	move.w	d1,(r_n,a2)
	lea	(_v,pc),a0
	tst.w	(v_valid,a0)
	bne.b	.done
	st	(v_valid,a0)		;first step: the older records get the same
	moveq	#1,d1			;time and camera, and no objects
.first	move.l	(a0)+,a1		;v_rec is the first variable
	move.l	(a2),(a1)+
	clr.w	(a1)+
	move.l	(r_cam,a2),(a1)+
	move.l	(r_cam+4,a2),(a1)+
	move.l	(r_cam+8,a2),(a1)+
	dbf	d1,.first
.done	move.l	(sp)+,a2
	rts

; Draw one frame. The frame shows the camera and all objects between two
; logic steps, for the time one step before the time at which the frame is
; visible. The real values come back after the frame.
_drawframe
	movem.l	d2-d7/a2-a4/a6,-(sp)
	lea	(_v,pc),a0
.field	move.l	(FIELDS).l,d0		;one frame for each field at most:
	cmp.l	(v_field,a0),d0		;the display cannot show more
	beq.b	.field
	move.l	d0,(v_field,a0)
	bsr.w	_due
	sub.l	#PSTEP,d0		;time to show
	lea	(_v,pc),a0
	move.l	(v_rec+4,a0),a2		;between the two newest records?
	move.l	(v_rec+8,a0),a3
	moveq	#0,d7
	move.l	d0,d1
	sub.l	(a2),d1
	bge.b	.seg
	move.l	a3,d7			;no: between the two oldest. An object must
	move.l	a2,a3			;then be in the newest record too
	move.l	(v_rec,a0),a2
	move.l	d0,d1
	sub.l	(a2),d1
	bge.b	.seg
	moveq	#0,d1
.seg	cmp.l	#PSTEP,d1
	ble.b	.frac
	move.l	#PSTEP,d1
.frac	lsl.l	#8,d1
	divu	#PSTEP,d1
	move.w	d1,d5			;D5 = position between the records, 0 to 256
	move.l	a2,(v_ha,a0)		;older record
	move.l	a3,(v_hb,a0)		;newer record
	move.l	(v_save,a0),a6		;A6 = store for the real values
	lea	(r_cam,a2),a2
	lea	(r_cam,a3),a3
	lea	(_camofs,pc),a1
	moveq	#NCAM-1,d3
	moveq	#1<<(NCAM-1-CAMANG),d2	;bit set: the value is an angle
.cam	move.w	(a1)+,d0
	lea	(a5,d0.w),a4
	move.w	(a4),(a6)+
	bsr.w	_lerp
	move.w	d0,(a4)
	dbf	d3,.cam
	move.l	(_v+v_hb,pc),a0
	move.w	(r_n,a0),d6		;D6 = number of objects in the newer record
	moveq	#0,d4			;D4 = index of the object
	bra.b	.onext
.obj	move.l	(_v+v_hb,pc),a3
	move.w	d4,d0
	lsl.w	#4,d0
	lea	(r_obj,a3,d0.w),a3
	move.l	(a3)+,d0		;the object
	move.l	(_v+v_ha,pc),a0
	bsr.w	_find			;the same object one step before
	beq.b	.oskip
	lea	(4,a1),a2
	tst.l	d7
	beq.b	.oval
	move.l	d7,a0
	bsr.w	_find
	beq.b	.oskip
.oval	move.l	d0,(a6)+
	move.l	d0,-(sp)
	lea	(_objofs,pc),a1
	moveq	#NOBV-1,d3
	moveq	#OBJANG,d2
.oloop	move.w	(a1)+,d0
	move.l	(sp),a4
	add.w	d0,a4
	move.w	(a4),(a6)+
	bsr.w	_lerp
	move.w	d0,(a4)
	dbf	d3,.oloop
	addq.l	#4,sp
.oskip	addq.w	#1,d4
.onext	cmp.w	d6,d4
	blt.b	.obj
	clr.l	(a6)			;end of the stored values
	bsr.w	_window
	lea	(_v,pc),a2
	tst.b	(v_adv,a2)
	sne	d5			;the first frame of a cycle moves the colors
	ext.w	d5
	sf	(v_adv,a2)
	move.w	(PALCYC,a5),-(sp)
	move.w	(PALFADE,a5),-(sp)
	move.w	d5,-(sp)
	bsr.w	_clock
	move.l	d0,-(sp)
	move.l	(CAMOLD,a5),(CAMNEW,a5)
	lea	(RENDER).l,a0
	add.l	(_delta,pc),a0
	jsr	(a0)
	bsr.w	_clock
	sub.l	(sp)+,d0		;time that the frame took
	cmp.l	#4*PCYCLE,d0
	bls.b	.rd
	move.l	#4*PCYCLE,d0
.rd	lea	(_v,pc),a2
	add.l	(v_rd,a2),d0
	lsr.l	#1,d0
	move.l	d0,(v_rd,a2)		;average with the frames before
	tst.w	(sp)+
	bne.b	.adv
	move.w	(sp)+,(PALFADE,a5)
	move.w	(sp)+,(PALCYC,a5)
	bra.b	.back
.adv	addq.l	#4,sp
.back	move.l	(v_save,a2),a6		;real values back
	lea	(_camofs,pc),a1
	moveq	#NCAM-1,d3
.bcam	move.w	(a1)+,d0
	move.w	(a6)+,(a5,d0.w)
	dbf	d3,.bcam
.bobj	move.l	(a6)+,d0
	beq.b	.bend
	move.l	d0,a4
	lea	(_objofs,pc),a1
	moveq	#NOBV-1,d3
.bval	move.w	(a1)+,d0
	move.w	(a6)+,(a4,d0.w)
	dbf	d3,.bval
	bra.b	.bobj
.bend	movem.l	(sp)+,d2-d7/a2-a4/a6
	rts

; Set the terrain window for the frame. The game draws the ground from the
; camera -320 to +320 in x and z. The slave makes the window larger (VIEW) and
; moves its middle in the direction of the view, so that the new cells are in
; front of the camera. The move is SHIFT * direction, limited to NEAR in x and
; in z. The depth of a grid point is 4 * distance in
; front of the camera point + 2528. It must be 516 or more (the game has no
; reciprocal below that) and less than 9120. The point must also project to
; less than 512 pixels from the middle, the range of the clip tables.
_window	move.l	d2,-(sp)
	move.w	(2074,a5),d0		;direction of the camera
	neg.w	d0
	lea	(SINCOS).l,a0
	add.l	(_delta,pc),a0
	jsr	(a0)			;D0 = sin, D1 = cos, 16384 = 1: the direction
	muls	#4*SHIFT,d0		;of the view. The camera point is 224 units
	muls	#4*SHIFT,d1		;in front of the player, the eye is 632 units
	swap	d0			;behind the camera point
	swap	d1			;D0, D1 = move of the window, x and z
	move.w	#NEAR,d2		;not more than NEAR: the window must contain
	cmp.w	d2,d0			;the window of the game, or the ground has
	ble.b	.x1			;a gap below the craft
	move.w	d2,d0
.x1	cmp.w	d2,d1
	ble.b	.z1
	move.w	d2,d1
.z1	neg.w	d2
	cmp.w	d2,d0
	bge.b	.x2
	move.w	d2,d0
.x2	cmp.w	d2,d1
	bge.b	.z2
	move.w	d2,d1
.z2
	lea	(WINVAR).w,a0
	move.w	#VIEW,d2
	sub.w	d0,d2
	move.w	d2,(a0)+		;x from camera - (VIEW - move)
	add.w	d0,d2
	add.w	d0,d2
	move.w	d2,(a0)+		;to camera + (VIEW + move)
	sub.w	d0,d2
	sub.w	d1,d2
	move.w	d2,(a0)+
	add.w	d1,d2
	add.w	d1,d2
	move.w	d2,(a0)+
	move.l	(sp)+,d2
	rts

; Find object D0 in record A0. D4 = index at which it probably is.
; A1 = its entry, and Z clear. Not found: Z set.
_find	cmp.w	(r_n,a0),d4
	bge.b	.scan
	move.w	d4,d1
	lsl.w	#4,d1
	lea	(r_obj,a0,d1.w),a1
	cmp.l	(a1),d0
	beq.b	.found
.scan	move.w	(r_n,a0),d1
	lea	(r_obj,a0),a1
	bra.b	.next
.loop	cmp.l	(a1),d0
	beq.b	.found
	lea	(OSIZE,a1),a1
.next	dbf	d1,.loop
	moveq	#0,d1
	rts
.found	moveq	#1,d1
	rts

; D0 = value between (A2)+ and (A3)+ at position D5. Bit D3 of D2 set: an angle,
; which goes the short way round. If not, a jump of 512 or more is not divided.
_lerp	move.w	(a2)+,d0
	move.w	(a3)+,d1
	sub.w	d0,d1
	btst	d3,d2
	bne.b	.mul
	cmp.w	#512,d1
	bge.b	.jump
	cmp.w	#-512,d1
	bgt.b	.mul
.jump	add.w	d1,d0
	rts
.mul	muls	d5,d1
	asr.l	#8,d1
	add.w	d1,d0
	rts

SINCOS	= $1883A			;D0 = angle -> D0 = sin, D1 = cos
WINVAR	= $3F0				;4 words in unused low memory: terrain window
	IFND VIEW
VIEW	= 448				;half size of the terrain window, game: 320
	ENDC
	IFND SHIFT
SHIFT	= 256				;move of the window in the view direction,
	ENDC				;before the limit
NEAR	= VIEW-320			;limit of the move in x and in z
FADETO	= 2170				;target of the fade level, 0..255
FADENOW	= 2172				;fade level
FADESTEP = 8				;the interrupt moves the level this much in a field
LEVELMAP = $10F8			;pointer to the middle of the level map
MAPCELLS = 13				;cells that the test reads in x and in z
HL	= 626				;half lines in a PAL field
PSTEP	= 5*HL/2			;a logic step: 2.5 fields
PCYCLE	= 5*HL				;a game cycle: 5 fields
OBJLIST	= 510				;(a5) first object, next object in 4(object)
; values of the camera, as offsets from A5: x, height, z, direction, and the
; point x, z in front of the player
NCAM	= 6
CAMANG	= 3				;index of the direction
_camofs	dc.w	2068,2070,2072,2074,4948,4950
; values of an object: x, height, z and three angles
NOBV	= 6
OBJANG	= %000111			;bit for loop counter 2, 1, 0: the angles
_objofs	dc.w	8,12,16,38,40,42
; a record: the state of the game after one logic step
r_time	= 0				;game time of the step
r_n	= 4				;word, number of objects
r_cam	= 6				;NCAM words
r_obj	= r_cam+2*NCAM			;objects: pointer, NOBV words
OSIZE	= 4+2*NOBV			;16, _find and _drawframe shift by 4
NOBJ	= 64				;the game has about 12 active objects
RSIZE	= r_obj+NOBJ*OSIZE
SAVESIZE = 2*NCAM+NOBJ*OSIZE+4		;real values during a frame
HISTSIZE = 3*RSIZE+SAVESIZE
; variables
v_rec	= 0				;three records, the newest last
v_save	= 12				;store for the real values
v_ha	= 16				;older record of the frame
v_hb	= 20				;newer record of the frame
v_next	= 24				;game time of the next first step, half lines
v_t	= 28				;game time of this cycle
v_rd	= 32				;time that a frame takes
v_valid	= 36				;word, 0: the records are empty
v_b	= 38				;byte, the second step is done
v_adv	= 39				;byte, no frame in this cycle yet
v_field	= 40				;field in which the last frame started
_v	ds.b	44

; The color fade routine at $12858 takes the address of the copper lists relative
; to the PC. In the moved block that is the unused copy.
; The map view. The game fades the picture out and in before it draws the map,
; and out again at the end. Each fade is 32 fields. The slave sets the fade
; level to the target, so the fade routine of the game that follows ($D05E)
; sets the colors one time and returns.
_fade0	clr.w	(FADETO,a5)
	clr.w	(FADENOW,a5)
	rts

_fade255
	move.w	#255,(FADETO,a5)
	move.w	#255,(FADENOW,a5)
	rts

; The cycle loop at $AD3E has ended. The flags are from tst.b 1581(a5): not
; zero is the key of the map. The game then calls $D1EA, which sets the fade
; target to 0 and waits until the interrupt has moved the fade level to 0,
; 32 fields. The interrupt writes the colors only when it moves the level, so
; set the level to one step before the target.
_mapkey	bne.b	.map
	addq.l	#2,(sp)			;continue at $AD5C
	rts
.map	move.l	a0,-(sp)
	lea	(_frommap,pc),a0
	st	(a0)
	clr.w	(FADETO,a5)
	move.w	#FADESTEP,(FADENOW,a5)	;one step is left for the interrupt
	lea	($D1EA).l,a0
	add.l	(_delta,pc),a0
	move.l	a0,-(sp)
	move.l	(4,sp),a0
	move.l	(sp)+,(sp)		;return address of $D1EA is $AD5A
	rts

; The start of the cycle loop sets the fade target to 255, and the interrupt
; moves the fade level there in 32 fields. After the map, set the level to one
; step before the target.
_fadein	move.w	#255,(FADETO,a5)
	move.l	a0,-(sp)
	lea	(_frommap,pc),a0
	tst.b	(a0)
	beq.b	.fade
	sf	(a0)
	move.w	#255-FADESTEP,(FADENOW,a5)
.fade	move.l	(sp)+,a0
	rts

_frommap	dc.w	0

; The game draws the map as 14 * 14 squares of ground: $1AA84 draws the
; square around D0 = x, D1 = z, and $B086 is called after each square. Most
; squares of a level are empty. Do not draw a square when all its cells are
; empty (color 0). The level map has a word for each cell of 64 units, 128
; cells in a row, the middle of the level at (LEVELMAP). The game reads the
; cells from (x - 320) / 64 and (z - 320) / 64, 12 columns and 11 rows at most.
_mapblock
	movem.l	d2-d5,-(sp)
	move.w	d0,d2
	move.w	d1,d3
	sub.w	#320,d2
	cmp.w	#-4095,d2
	bge.b	.x
	move.w	#-4095,d2
.x	sub.w	#320,d3
	cmp.w	#-4095,d3
	bge.b	.z
	move.w	#-4095,d3
.z	asr.w	#6,d2			;first column, -64..63
	asr.w	#6,d3			;first row
	lsl.w	#7,d3
	add.w	d2,d3
	add.w	d3,d3
	move.l	(LEVELMAP).w,a0
	add.w	d3,a0
	moveq	#15,d4
	moveq	#MAPCELLS-1,d2
.row	move.l	a0,a1
	moveq	#MAPCELLS-1,d3
.cell	move.w	(a1)+,d5
	and.w	d4,d5
	dbne	d3,.cell
	bne.b	.draw
	lea	(256,a0),a0
	dbf	d2,.row
	movem.l	(sp)+,d2-d5
	bra.b	.after
.draw	movem.l	(sp)+,d2-d5
	lea	($1AA84).l,a0
	add.l	(_delta,pc),a0
	jsr	(a0)
.after	lea	($B086).l,a0
	add.l	(_delta,pc),a0
	jmp	(a0)

; The game has two lists of free memory. Its allocator $5662 takes memory from
; the list of expansion memory first, and from the list of chip memory if that
; fails. $569E takes chip memory only. The stacks of the tasks and the object
; data come from $5662. Version 1.1 skips the detection of expansion memory, so
; all of it is in chip memory. Give the game a part of ExpMem with its own
; routine $55C2, as the detection does: A0 = start, D0 = size, and the limits
; in 82(a5) and 86(a5).
	IF POOL
_fastmem
	move.l	(_expmem,pc),a0
	add.l	#STACK+ENGROOM+HISTROOM,a0
	move.l	a0,(82,a5)
	move.l	a0,a1
	move.l	#POOL/4,d0
.clr	clr.l	(a1)+
	subq.l	#1,d0
	bne.b	.clr
	move.l	a1,(86,a5)
	move.l	#POOL,d0
	jmp	($55C2).l
	ENDC

_copper	lea	(COP0).l,a1
	move.w	(2172,a5),d0
	rts

; A1 = high score table in the moved block
_hiscore
	lea	(HISCORE).l,a1
	add.l	(_delta,pc),a1
	rts

_delta	dc.l	0

_tags	dc.l	WHDLTAG_ATTNFLAGS_GET
_attn	dc.l	0
	dc.l	WHDLTAG_CUSTOM2_GET
_c2	dc.l	0
	dc.l	WHDLTAG_CUSTOM3_GET
_c3	dc.l	0
	dc.l	WHDLTAG_CUSTOM4_GET
_c4	dc.l	0
	dc.l	0
_resload	dl	0

	end
