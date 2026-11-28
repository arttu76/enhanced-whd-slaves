;*---------------------------------------------------------------------------
;  gfx688.s: enhanced graphics for the 688 Attack Sub slave
;
;  Offsets in the comments are hunk offsets of the 141368-byte executable. Code hunk
;  offsets are below $151d8. Offsets from $151d8 are in the data hunk (offset - $151d8).
;  tools/vmap.py maps them to the 141312-byte executable.
;
;  1. Title and control rooms: after the game draws its 16-color picture, the slave
;     draws a 5-bitplane picture from a file over it and loads a 32-color palette.
;     Without the file, the original picture stays.
;  2. Periscope view: the game fills a 168x92 chunky buffer with 61 rows of pen 9
;     (sky) and 31 rows of pen 1 (sea). The slave fills it with a dither of the two
;     pens and attaches a user copper list that sets COLOR01 and COLOR09 on every
;     line of the view, and sets them back right of the view.
;---------------------------------------------------------------------------*

; Game addresses. The game exists in two versions (141368 and 141312 bytes). The slave
; fills the table `gaddr` from `gtab_v2` or `gtab_sps93` when it patches the game. A
; G_ or V_ symbol is the offset of its entry in `gaddr`. The tables hold hunk offsets:
; below the DATA0 value of the version the offset is in the code hunk, from there on
; it is in the data hunk (offset - DATA0). G_ = game function, V_ = game variable.
G_DRAWPIC	= 0	; draw full-screen picture (arg: picture)
G_WAITKEY	= 4
G_SETPAL	= 8	; LoadRGB4 32 colors on both screens (arg: table)
G_MAP		= 12
G_RAND		= 16	; rand()
G_LANDNEXT	= 20	; land renderer: test for the last cell of the row
V_SUBTYPE	= 24	; 0 = Los Angeles, else Alfa
V_GREYFLAG	= 28	; 1: upper 16 colors are not the map ramp
V_PAL_DEFAULT	= 32	; 16 base colors, 16 map colors
V_PAL_VIEW	= 36	; 16 base colors, 16 greys (3D view, photos)
V_INTBASE	= 40
V_GFXBASE	= 44
V_SCREEN1	= 48
V_SCREEN2	= 52
V_RASTPORT	= 56	; RastPort the game draws to
V_LOADFLAG	= 60
V_VIEWBUF	= 64	; chunky buffer of the 3D view
G_SETPALTAIL	= 68	; end of the palette routine: store the pointer, unlk, rts
G_FLIP		= 72	; bring the hidden screen to the front
G_WIPEEND	= 76	; end of the wipe: jsr G_FLIP, unlk, rts
V_CURPAL	= 80	; pointer to the palette that was loaded last
V_FRONTFLAG	= 84	; which screen is in front
V_PTRFLAG	= 88	; the pointer is drawn and its background is saved
GADDR_COUNT	= 23

	IFND	sc_ViewPort
sc_ViewPort	= 44
sc_RastPort	= 84
	ENDC
	IFND	vp_UCopIns
vp_UCopIns	= 20
	ENDC

VIEW_TOP	= 28			; first screen line of the view
VIEW_ROWS	= 92
VIEW_BYTES	= 168
COPWAIT_LEFT	= 0			; user copper list h position, start of line
; The h position of a user copper list is the raw copper position: (View DxOffset + x) / 2.
; A MOVE lands 8 lores pixels after its WAIT. The colors must be back after the view
; (x 175) and before the panel (x 204): the two MOVEs land near x 178 and x 186.
VIEW_RESTORE_X	= 167

PIC_PLANE	= 8000
PIC_SIZE	= 5*PIC_PLANE+64

; address of a data hunk variable
GVAR	MACRO	; flat offset, address register
	move.l	gaddr+\1(pc),\2
	ENDM
; call a game function
GCALL	MACRO	; code offset
	move.l	gaddr+\1(pc),a0
	jsr	(a0)
	ENDM

;--- title -------------------------------------------------------------------

hook_title
	move.l	4(a7),-(a7)
	GCALL	G_DRAWPIC
	addq.l	#4,a7
	movem.l	d0-a6,-(a7)
	lea	name_title(pc),a0
	lea	pal_title(pc),a2
	moveq	#0,d2			; all 32 colors from the file
	bsr	show_picture
	tst.l	d0
	beq.b	.orig
	lea	title_shown(pc),a0
	st	(a0)
.orig	movem.l	(a7)+,d0-a6
	rts

hook_title_key
	GCALL	G_WAITKEY
	movem.l	d0-a6,-(a7)
	lea	title_shown(pc),a0
	tst.b	(a0)
	beq.b	.no
	sf	(a0)
	; clear both screens, then give the game its palette back
	GVAR	V_SCREEN1,a2
	bsr	.clear
	GVAR	V_SCREEN2,a2
	bsr	.clear
	GVAR	V_PAL_DEFAULT,a0
	move.l	a0,-(a7)
	GCALL	G_SETPAL
	addq.l	#4,a7
.no	movem.l	(a7)+,d0-a6
	rts
.clear	move.l	(a2),a1
	lea	(sc_RastPort,a1),a1
	moveq	#0,d0
	GVAR	V_GFXBASE,a6
	move.l	(a6),a6
	jmp	(_LVOSetRast,a6)

;--- control rooms -----------------------------------------------------------

hook_room
	bsr	begin_trans		; the wipe at $3e8 follows
	move.l	4(a7),-(a7)
	GCALL	G_DRAWPIC
	addq.l	#4,a7
	movem.l	d0-a6,-(a7)
	bsr	sky_off
	lea	name_la(pc),a0
	GVAR	V_SUBTYPE,a1
	tst.w	(a1)
	beq.b	.la
	lea	name_alfa(pc),a0
.la	lea	pal_room(pc),a2
	moveq	#0,d2			; all 32 colors from the file: pens 0..15 are the PC colors
	bsr	show_picture
	tst.l	d0
	beq.b	.orig
	lea	room_pal(pc),a0
	st	(a0)
	; the game restores its map colors when this flag is set, as after the periscope
	GVAR	V_GREYFLAG,a0
	move.w	#1,(a0)
.orig	movem.l	(a7)+,d0-a6
	rts

; a0 = file name, a2 = 32-word palette buffer, d2 = number of leading colors taken
; from the game's default palette
; returns d0 = 0 if the file is not there or the screen is not 320 wide, 5 planes
; The planes are loaded from the file straight into the bitmap the game draws to. The
; game leaves too little free memory for a 40 KB buffer.
show_picture
	movem.l	d2-d7/a2-a6,-(a7)
	move.l	a0,a3
	move.l	_resload(pc),a5
	jsr	(resload_GetFileSize,a5)
	moveq	#0,d7			; d7 = built-in picture, 0 = load the file
	cmp.l	#PIC_SIZE,d0
	beq.b	.have
	; no file: use the picture inside the slave
	lea	art_tab(pc),a1
	lea	name_title(pc),a0
	cmp.l	a0,a3
	beq.b	.emb
	addq.l	#4,a1
	lea	name_la(pc),a0
	cmp.l	a0,a3
	beq.b	.emb
	addq.l	#4,a1
.emb	move.l	a1,d7
	add.l	(a1),d7
.have
	; a4 is the data base register of the game's compiled code: it must not change
	; before a game function is called
	GVAR	V_RASTPORT,a0
	move.l	(a0),a0
	move.l	4(a0),a6		; BitMap
	cmp.w	#40,(a6)		; bm_BytesPerRow
	bne	.fail
	cmp.b	#5,5(a6)		; bm_Depth
	bne	.fail
	addq.l	#8,a6			; bm_Planes
	moveq	#0,d5			; file offset
	moveq	#5-1,d6
.plane	move.l	(a6)+,a1
	move.l	#PIC_PLANE,d0
	bsr.b	.get
	add.l	#PIC_PLANE,d5
	dbf	d6,.plane
	; palette: 32 words at the end of the file
	lea	pal_file(pc),a1
	moveq	#64,d0
	bsr.b	.get
	; d2 colors of the game, the rest from the file
	GVAR	V_PAL_DEFAULT,a0
	lea	pal_file(pc),a1
	move.l	a2,a6
	moveq	#32-1,d0
.pal	move.w	(a0)+,d1
	move.w	(a1)+,d3
	tst.w	d2
	bgt.b	.game
	move.w	d3,d1
.game	subq.w	#1,d2
	move.w	d1,(a6)+
	dbf	d0,.pal
	move.l	a2,-(a7)
	GCALL	G_SETPAL
	addq.l	#4,a7
	moveq	#1,d0
	bra.b	.out
.fail	moveq	#0,d0
.out	movem.l	(a7)+,d2-d7/a2-a6
	rts
; copy d0 bytes (a multiple of 4) at picture offset d5 to a1
.get	tst.l	d7
	bne.b	.mem
	move.l	d5,d1
	move.l	a3,a0
	jmp	(resload_LoadFileOffset,a5)
.mem	move.l	d7,a0
	add.l	d5,a0
	lsr.w	#2,d0
	subq.w	#1,d0
.cp	move.l	(a0)+,(a1)+
	dbf	d0,.cp
	rts

;--- periscope sky and sea ---------------------------------------------------

; replaces the fill at $fc62 (trashes d0,d1,a0 like the original)
hook_skyfill
	lea	sky_kind(pc),a0
	clr.b	(a0)
view_fill
	movem.l	d2/a1,-(a7)
	GVAR	V_VIEWBUF,a0
	move.l	(a0),a0
	bsr	sky_table
	moveq	#VIEW_ROWS-1,d0
.row	move.l	4(a1),d1
	addq.l	#8,a1
	moveq	#VIEW_BYTES/4-1,d2
.fill	move.l	d1,(a0)+
	dbf	d2,.fill
	dbf	d0,.row
	movem.l	(a7)+,d2/a1
	movem.l	d0-a6,-(a7)
	bsr	room_restore
	bsr	sky_on
	movem.l	(a7)+,d0-a6
	rts

; Contour imaging display: replaces the call of the fill at $fc4a (92 rows of pen 1).
; The rows get a dither of pens 1 and 5. The copper list sets COLOR01 and COLOR05 on
; each line of the view. The sea bed uses pen 9 and pens 16..31, and no pen 5.
hook_ctfill
	lea	sky_kind(pc),a0
	move.b	#1,(a0)
	bra.b	view_fill

; start of a mission, replaces the jsr to the game's rand() at $2a4.
; The PC game picks the day or the night palette at random here (GAME.EXE 0xdb69).
; The slave does the same. A build with DEVELOPER reads CUSTOM2 for tests: 1 = day, 2 = night.
hook_mission
	movem.l	d1/a0,-(a7)
	IFD	DEVELOPER
	move.l	custom2(pc),d0
	subq.l	#1,d0
	beq.b	.set			; day
	subq.l	#1,d0
	beq.b	.night
	ENDC
	move.w	$dff006,d0		; beam position: the player's key timing makes it random
	move.w	d0,d1
	lsr.w	#8,d1
	eor.w	d1,d0
	lsr.w	#1,d0			; drop the lowest horizontal bit
	and.w	#1,d0
	IFD	DEVELOPER
	bra.b	.set
.night	moveq	#1,d0
	ENDC
.set	lea	sky_night(pc),a0
	move.b	d0,(a0)
	; pens 16..31 of the view palette: greys by day, reds at night (PC NIGHT.PAL 144..158)
	lea	view_day(pc),a0
	tst.b	d0
	beq.b	.pal
	lea	view_night(pc),a0
.pal	move.l	a1,-(a7)
	GVAR	V_PAL_VIEW,a1
	lea	(32,a1),a1
	moveq	#16-1,d1
.copy	move.w	(a0)+,(a1)+
	dbf	d1,.copy
	move.l	(a7)+,a1
	movem.l	(a7)+,d1/a0
	move.l	gaddr+G_RAND(pc),a0
	jmp	(a0)

; Land color of the periscope view, replaces 12 bytes at $1390c.
; The Amiga game has two colors: height 208 and more is pen 10, the rest is pen 1.
; The PC game (GAME.EXE 0x9437) has four: below 202 sea, 202..217 light green,
; 218..237 brown, from 238 yellow.
; The Amiga game draws a sea cell as solid pen 1, over the dither of the sea fill.
; The PC game does not draw it. The hook does the same: it leaves the column loop
; ($13950: test for the last cell of the row).
; < -2(a0) = height of the map cell   > d4 = pen of the top pixel
hook_landcol
	moveq	#0,d4
	move.b	-2(a0),d4
	cmp.w	#202,d4
	bcs.b	.skip
	cmp.w	#218,d4
	bcs.b	.green
	cmp.w	#238,d4
	bcs.b	.brown
	moveq	#14,d4
	rts
.green	moveq	#10,d4
	rts
.brown	moveq	#6,d4
	rts
.skip	move.l	gaddr+G_LANDNEXT(pc),d4
	move.l	d4,(a7)
	rts

; > a1 = gradient table for the day or night choice
sky_table
	lea	ct_dither(pc),a1
	move.b	sky_kind(pc),d0
	bne.b	.day
	lea	sky_day_dither(pc),a1
	move.b	sky_night(pc),d0
	beq.b	.day
	lea	sky_night_dither(pc),a1
.day	rts

; give the game its 16 base colors back when it leaves a control room
room_restore
	lea	room_pal(pc),a0
	tst.b	(a0)
	beq.b	.rts
	; The room picture is static: when the game draws to the hidden screen, it is
	; leaving the room, whatever it draws first (a station file, or the map of the
	; sonar station). The change of screen begins here, so the colors stay until
	; the new screen appears.
	bsr	draw_hidden
	beq.b	.now
	bsr	begin_trans
.now	lea	room_pal(pc),a0
	sf	(a0)
	GVAR	V_PAL_DEFAULT,a0
	move.l	a0,-(a7)
	GCALL	G_SETPAL
	addq.l	#4,a7
	GVAR	V_GREYFLAG,a0
	clr.w	(a0)
.rts	rts

; In the game's palette routine ($47a0), replaces `movea.l $1ebb2,a0` at $47a4.
; While a 32-color room picture is shown, the game must not load its default palette:
; it does that when a dialog over the room closes. The slave gives it the room palette.
; < 8(a5) = palette   > a0 = screen 1
hook_setpal
	move.b	room_pal(pc),d0
	beq.b	.go
	GVAR	V_PAL_DEFAULT,a0
	cmp.l	8(a5),a0
	bne.b	.go
	lea	pal_room(pc),a0
	move.l	a0,8(a5)
.go	move.b	in_trans(pc),d0
	beq.b	.now
	; change of screen: do not load the colors now (see "screen changes")
	move.l	gaddr+G_SETPALTAIL(pc),(a7)
	rts
.now	GVAR	V_SCREEN1,a0
	move.l	(a0),a0
	rts

hook_map
	movem.l	d0-a6,-(a7)
	bsr	room_restore
	bsr	sky_off
	movem.l	(a7)+,d0-a6
	move.l	gaddr+G_MAP(pc),a0
	jmp	(a0)

; entry of the loader at $2ebc(file name, item): link.w a5,#-4 ; clr.w $1dfee
; It draws one item of a .cls file: a station screen or a dialog.
hook_loadscreen
	move.l	(a7)+,a0
	link.w	a5,#-4
	movem.l	d0-a6,-(a7)
	move.l	8(a5),a2		; file name
	; "m.cls" holds the message dialogs and "stat.cls" the status line. They are
	; drawn over the current screen, so its picture, colors and copper list stay.
	lea	n_m(pc),a0
	bsr	name_is
	beq	.done
	lea	n_stat(pc),a0
	bsr	name_is
	beq	.done
	lea	n_peri(pc),a0
	bsr	name_is
	seq	d3			; d3 = the periscope station file
	bsr	sky_want
	subq.b	#1,d0
	seq	d4			; d4 = the gradient is on
	move.b	d3,d0
	and.b	d4,d0
	bne	.done			; a part of the periscope station is drawn again
	; A station file, drawn on the hidden screen while a room picture or the
	; periscope view is visible: a change of screen. The wipe follows.
	lea	n_stations(pc),a0
.find	bsr	name_is
	beq.b	.stat
.skip	tst.b	(a0)+
	bne.b	.skip
	tst.b	(a0)
	bne.b	.find
	bra.b	.old
.stat	bsr	draw_hidden
	beq.b	.old
	move.b	room_pal(pc),d0
	or.b	d4,d0
	beq.b	.old
	bsr	begin_trans
.old	bsr	room_restore
	bsr	sky_off
.done	GVAR	V_LOADFLAG,a0
	clr.w	(a0)
	movem.l	(a7)+,d0-a6
	jmp	(a0)

; < a0 = lower case pattern, a2 = file name   > Z set if the name starts with it
name_is	movem.l	d0-d1/a0/a2,-(a7)
.next	move.b	(a0)+,d0
	beq.b	.out			; end of the pattern: match, Z set
	move.b	(a2)+,d1
	cmp.b	#'A',d1
	bcs.b	.cmp
	cmp.b	#'Z',d1
	bhi.b	.cmp
	or.b	#$20,d1
.cmp	cmp.b	d0,d1
	beq.b	.next
.out	movem.l	(a7)+,d0-d1/a0/a2
	rts

; attach the gradient copper list to both screens
sky_on	bsr	sky_want
	subq.b	#1,d0
	bne.b	.new
	move.b	sky_cur(pc),d0
	cmp.b	sky_kind(pc),d0
	beq.b	sky_rts			; this list is on already
.new	move.b	in_trans(pc),d0
	beq.b	.now
	moveq	#1,d0
	bra.b	sky_defer
.now	moveq	#1,d0
	bsr.b	sky_set
	bra	rethink

; detach it
sky_off	bsr	sky_want
	subq.b	#2,d0
	beq.b	sky_rts
	move.b	in_trans(pc),d0
	beq.b	.now
	moveq	#2,d0
	bra.b	sky_defer
.now	moveq	#2,d0
	bsr.b	sky_set
	bra	rethink

sky_defer
	lea	pend_sky(pc),a0
	move.b	d0,(a0)
sky_rts	rts

; > d0 = wanted state of the copper list: 1 on, 2 off
sky_want
	move.b	pend_sky(pc),d0
	bne.b	.rts
	move.b	sky_active(pc),d0
	beq.b	.off
	moveq	#1,d0
.rts	rts
.off	moveq	#2,d0
	rts

; < d0 = 1: attach the copper list to both screens, 2: detach it. No RethinkDisplay.
sky_set	movem.l	d2/a2-a3,-(a7)
	move.b	d0,d2
	lea	pend_sky(pc),a0
	clr.b	(a0)
	lea	sky_active(pc),a0
	cmp.b	#1,d2
	seq	(a0)
	lea	ucl_ct(pc),a3		; one pair of lists for the contour display,
	move.b	sky_kind(pc),d0		; one for day, one for night
	lea	sky_cur(pc),a0
	move.b	d0,(a0)
	bne.b	.day
	lea	ucl_day(pc),a3
	move.b	sky_night(pc),d0
	beq.b	.day
	lea	ucl_night(pc),a3
.day	GVAR	V_SCREEN1,a2
	bsr.b	.one
	addq.l	#4,a3
	GVAR	V_SCREEN2,a2
	bsr.b	.one
	movem.l	(a7)+,d2/a2-a3
	rts
.one	move.l	(a2),a2
	moveq	#0,d0
	cmp.b	#1,d2
	bne.b	.put
	bsr.b	clear_edge
	move.l	(a3),d0
	bne.b	.put
	bsr	build_ucl
	move.l	d0,(a3)
.put	move.l	d0,(sc_ViewPort+vp_UCopIns,a2)
	rts

; The map is one pixel wider than the 3D view. Its last column (x 175) stays on the
; screen next to the view, in pens 16..31: grey by day, red at night. Clear it.
; < a2 = screen
clear_edge
	movem.l	d0-d1/a0-a1,-(a7)
	move.l	(sc_RastPort+4,a2),a0	; rp_BitMap
	addq.l	#8,a0			; bm_Planes
	moveq	#5-1,d1
.plane	move.l	(a0)+,a1
	lea	(VIEW_TOP*40+175/8,a1),a1
	moveq	#VIEW_ROWS-1,d0
.row	bclr	#7-(175&7),(a1)
	lea	(40,a1),a1
	dbf	d0,.row
	dbf	d1,.plane
	movem.l	(a7)+,d0-d1/a0-a1
	rts

rethink	GVAR	V_INTBASE,a6
	move.l	(a6),a6
	jmp	(_LVORethinkDisplay,a6)

;--- screen changes ---------------------------------------------------------------
; The game draws a new station on its hidden screen (slow: load and unpack), wipes
; it onto the visible screen ($3136) and brings the hidden screen to the front
; ($3054). A change of the colors or of the copper list during the hidden drawing
; would show on the old picture. So from begin_trans to the wipe such a change is
; deferred, and hook_wipe shows the new screen at once, with its colors, in place of
; the wipe. hook_wipe does that for every change of screen.
; The game also draws to the hidden screen inside a station (3D view, map), so a
; hidden draw target alone does not mean a change of screen.

; > Z clear if the game draws to the hidden screen. Keeps all registers.
draw_hidden
	movem.l	d0/a0-a1,-(a7)
	bsr.b	front_screen
	GVAR	V_RASTPORT,a1
	move.l	(a1),a1
	lea	(-sc_RastPort,a1),a1
	cmp.l	a0,a1
	movem.l	(a7)+,d0/a0-a1		; movem does not change the flags
	rts

; > a0 = the screen in front (IntuitionBase->FirstScreen)
front_screen
	GVAR	V_INTBASE,a0
	move.l	(a0),a0
	move.l	(60,a0),a0		; ib_FirstScreen
	rts

; A change of screen begins. From here to the wipe, changes of the colors and of the
; copper list are deferred, so the old picture keeps its look.
begin_trans
	movem.l	d0-a6,-(a7)
	lea	in_trans(pc),a0
	st	(a0)
	movem.l	(a7)+,d0-a6
	rts

; < a0 = ViewPort, a1 = 32 color words
loadrgb	move.l	a6,-(a7)
	GVAR	V_GFXBASE,a6
	move.l	(a6),a6
	moveq	#32,d0
	jsr	(_LVOLoadRGB4,a6)
	move.l	(a7)+,a6
	rts

; < a0 = screen: load the current palette of the game on it
load_current
	lea	(sc_ViewPort,a0),a0
	GVAR	V_CURPAL,a1
	move.l	(a1),a1
	bra.b	loadrgb

; Entry of the wipe at $3136: link.w a5,#-28 ; move.w $1e46a,d0
; The slave shows every new screen at once, without the wipe animation. Give both
; screens the new copper state and the hidden screen the new colors, bring it to the
; front, then give the other screen the colors and the picture.
hook_wipe
	addq.l	#4,a7			; the wipe loop is not used: no return to it
	link.w	a5,#-28
	movem.l	d2-d7/a2-a6,-(a7)
	lea	in_trans(pc),a0
	sf	(a0)
	; The game draws its own pointer and saves the background under it. It keeps
	; that copy over a change of screen, so the first move of the pointer puts a
	; piece of the old screen on the new one (a bug of the game). Both screens get
	; the new picture without a pointer here, so the game can forget the copy.
	GVAR	V_PTRFLAG,a0
	clr.w	(a0)
	bsr	sky_want
	bsr	sky_set
	bsr	hidden_fresh		; a2 = hidden screen, a3 = screen in front
	GCALL	G_FLIP
	move.l	a2,a0
	bsr	shown_reload
	move.l	a3,a0
	bsr	load_current
	; The wipe leaves the same picture on both screens, and the game needs that:
	; it restores backgrounds from the hidden screen (the typing head of the radio
	; room). Copy the picture to the screen that is hidden now.
	move.l	(sc_RastPort+4,a2),a0	; rp_BitMap
	move.l	(sc_RastPort+4,a3),a1
	addq.l	#8,a0			; bm_Planes
	addq.l	#8,a1
	moveq	#5-1,d1
.plane	move.l	(a0)+,a4
	move.l	(a1)+,a5
	move.w	#PIC_PLANE/4-1,d0
.copy	move.l	(a4)+,(a5)+
	dbf	d0,.copy
	dbf	d1,.plane
	movem.l	(a7)+,d2-d7/a2-a6
	unlk	a5
	rts

; > a2 = hidden screen, a3 = screen in front
; Give the hidden screen the current colors before it comes to the front. LoadRGB4 on
; a hidden screen sets only its ColorMap, and the flip shows the copper list that the
; screen had when it was last visible. So build that copper list again (MakeVPort
; makes nothing for a ViewPort with VP_HIDE: clear the flag for the call).
hidden_fresh
	movem.l	d0-d1/a0-a1/a6,-(a7)
	bsr	front_screen
	move.l	a0,a3
	GVAR	V_SCREEN1,a2
	move.l	(a2),a2
	cmp.l	a2,a3
	bne.b	.hid
	GVAR	V_SCREEN2,a2
	move.l	(a2),a2
.hid	move.l	a2,a0
	bsr	load_current
	GVAR	V_GFXBASE,a6
	move.l	(a6),a6
	move.w	(sc_ViewPort+32,a2),-(a7)	; vp_Modes
	bclr	#5,(sc_ViewPort+32,a2)		; VP_HIDE ($2000) is bit 5 of the high byte
	move.l	(gb_ActiView,a6),a0
	lea	(sc_ViewPort,a2),a1
	jsr	(_LVOMakeVPort,a6)
	move.w	(a7)+,(sc_ViewPort+32,a2)
	movem.l	(a7)+,d0-d1/a0-a1/a6
	rts

; < a0 = the screen that was brought to the front
; A color load on a hidden screen sets its ColorMap but not its copper list, and the
; flip takes effect some frames after the call. Wait until the screen is shown, then
; load the colors again.
shown_reload
	movem.l	d2/a2/a6,-(a7)
	move.l	a0,a2
	moveq	#50-1,d2
.wait	move.w	(sc_ViewPort+32,a2),d0	; vp_Modes
	btst	#13,d0			; VP_HIDE
	beq.b	.shown
	bsr.b	.tof
	dbf	d2,.wait
.shown	bsr.b	.tof
	move.l	a2,a0
	bsr	load_current
	movem.l	(a7)+,d2/a2/a6
	rts
.tof	GVAR	V_GFXBASE,a6
	move.l	(a6),a6
	jmp	(_LVOWaitTOF,a6)

; End of the wipe at $32d4: jsr $3054 (flip) ; unlk a5 ; rts. Replaces the jsr and the unlk.
; A hidden screen keeps the copper list of the time when it was last visible. So give
; it the current colors before each flip (hidden_fresh), and load them again when it
; is shown.
hook_flipcall
	movem.l	a2-a3,-(a7)
	bsr	hidden_fresh
	GCALL	G_FLIP
	move.l	a2,a0
	bsr	shown_reload
	movem.l	(a7)+,a2-a3
	move.l	(a7)+,a0
	unlk	a5
	jmp	(a0)

; Entry of the copy between the two screens at $c732: link.w a5,#-8 ; move.w $1e46a,d0
; Safety net: the game shows a hidden picture without the wipe. End the deferral.
hook_copy
	move.l	(a7)+,a0
	link.w	a5,#-8
	move.b	in_trans(pc),d0
	beq.b	.go
	movem.l	d1-a6,-(a7)
	lea	in_trans(pc),a0
	sf	(a0)
	bsr	sky_want
	bsr	sky_set
	GVAR	V_SCREEN1,a0
	move.l	(a0),a0
	bsr	load_current
	GVAR	V_SCREEN2,a0
	move.l	(a0),a0
	bsr	load_current
	bsr	rethink
	movem.l	(a7)+,d1-a6
.go	GVAR	V_FRONTFLAG,a1
	move.w	(a1),d0
	jmp	(a0)

; > d0 = new user copper list (0 if no memory)
build_ucl
	movem.l	d2-d7/a2-a6,-(a7)
	moveq	#12,d0			; sizeof(struct UCopList)
	move.l	#$10001,d1		; MEMF_PUBLIC|MEMF_CLEAR
	move.l	4.w,a6
	jsr	(_LVOAllocMem,a6)
	move.l	d0,d7
	beq	.out
	GVAR	V_GFXBASE,a6
	move.l	(a6),a6
	move.l	d7,a0
	move.l	#VIEW_ROWS*8+8,d0
	jsr	(_LVOUCopperListInit,a6)
	bsr	sky_table
	move.l	a1,a4
	move.l	#$192,d3		; second color register and its palette offset:
	moveq	#9*2,d2			; COLOR09 for the periscope
	move.b	sky_kind(pc),d0
	beq.b	.reg
	move.l	#$18a,d3		; COLOR05 for the contour display
	moveq	#5*2,d2
.reg	GVAR	V_PAL_DEFAULT,a5	; colors 1 and 9 outside the view
	move.l	(gb_ActiView,a6),a0
	move.w	(v_DxOffset,a0),d4
	ext.l	d4
	add.l	#VIEW_RESTORE_X,d4
	lsr.l	#1,d4			; h position of the restore
	moveq	#VIEW_TOP,d5
	moveq	#VIEW_ROWS-1,d6
.row	move.l	d5,d0
	moveq	#COPWAIT_LEFT,d1
	bsr	.wait
	IFD	CALIB
	move.l	#$18e,d0
	move.w	#$aaa,d1
	bsr	.move
	ENDC
	move.l	#$182,d0
	move.w	(a4)+,d1
	bsr	.move
	move.l	d3,d0
	move.w	(a4)+,d1
	bsr	.move
	addq.l	#4,a4
	move.l	d5,d0
	move.l	d4,d1
	bsr	.wait
	IFD	CALIB
	move.l	#$18e,d0		; test: COLOR07 turns red where the restore lands
	move.w	#$f00,d1
	bsr	.move
	ENDC
	move.l	#$182,d0
	move.w	(1*2,a5),d1
	bsr	.move
	move.l	d3,d0
	move.w	(a5,d2.w),d1
	bsr	.move
	addq.l	#1,d5
	dbf	d6,.row
	move.l	#10000,d0		; CEND
	move.l	#255,d1
	bsr	.wait
	move.l	d7,d0
.out	movem.l	(a7)+,d2-d7/a2-a6
	rts
.wait	move.l	d7,a1
	jsr	(_LVOCWait,a6)
	move.l	d7,a1
	jmp	(_LVOCBump,a6)
.move	move.l	d7,a1
	and.l	#$fff,d1
	jsr	(_LVOCMove,a6)
	move.l	d7,a1
	jmp	(_LVOCBump,a6)

;--- data --------------------------------------------------------------------

gaddr		dcb.l	GADDR_COUNT,0
; DATA0, then the offsets in the order of the G_ and V_ symbols
gtab_v2	dc.l	$151d8
		dc.l	$2faa	; G_DRAWPIC
		dc.l	$40a6	; G_WAITKEY
		dc.l	$47a0	; G_SETPAL
		dc.l	$8bca	; G_MAP
		dc.l	$143de	; G_RAND
		dc.l	$13950	; G_LANDNEXT
		dc.l	$1564a	; V_SUBTYPE
		dc.l	$1570e	; V_GREYFLAG
		dc.l	$157f8	; V_PAL_DEFAULT
		dc.l	$15838	; V_PAL_VIEW
		dc.l	$1eba6	; V_INTBASE
		dc.l	$1ebaa	; V_GFXBASE
		dc.l	$1ebb2	; V_SCREEN1
		dc.l	$1ebb6	; V_SCREEN2
		dc.l	$1ebc6	; V_RASTPORT
		dc.l	$1dfee	; V_LOADFLAG
		dc.l	$1e6e2	; V_VIEWBUF
		dc.l	$47f8	; G_SETPALTAIL
		dc.l	$3054	; G_FLIP
		dc.l	$32d4	; G_WIPEEND
		dc.l	$15878	; V_CURPAL
		dc.l	$1e46a	; V_FRONTFLAG
		dc.l	$15e82	; V_PTRFLAG
; DATA0, then the offsets in the order of the G_ and V_ symbols
gtab_sps93	dc.l	$151a0
		dc.l	$2faa	; G_DRAWPIC
		dc.l	$40f6	; G_WAITKEY
		dc.l	$47f0	; G_SETPAL
		dc.l	$8c1a	; G_MAP
		dc.l	$143b6	; G_RAND
		dc.l	$13928	; G_LANDNEXT
		dc.l	$15612	; V_SUBTYPE
		dc.l	$156d6	; V_GREYFLAG
		dc.l	$157c0	; V_PAL_DEFAULT
		dc.l	$15800	; V_PAL_VIEW
		dc.l	$1eb6e	; V_INTBASE
		dc.l	$1eb72	; V_GFXBASE
		dc.l	$1eb7a	; V_SCREEN1
		dc.l	$1eb7e	; V_SCREEN2
		dc.l	$1eb8e	; V_RASTPORT
		dc.l	$1dfb6	; V_LOADFLAG
		dc.l	$1e6aa	; V_VIEWBUF
		dc.l	$4848	; G_SETPALTAIL
		dc.l	$3054	; G_FLIP
		dc.l	$32d4	; G_WIPEEND
		dc.l	$15840	; V_CURPAL
		dc.l	$1e432	; V_FRONTFLAG
		dc.l	$15e48	; V_PTRFLAG
ucl_day		dc.l	0,0
ucl_night	dc.l	0,0
ucl_ct		dc.l	0,0
sky_kind	dc.b	0		; gradient that the game drew last: 0 periscope, 1 contour display
sky_cur		dc.b	0		; gradient of the attached copper list
sky_active	dc.b	0
pend_sky	dc.b	0		; deferred copper list change: 1 on, 2 off
in_trans	dc.b	0		; change of screen: changes of the display are deferred
sky_night	dc.b	0
room_pal	dc.b	0
title_shown	dc.b	0
name_title	dc.b	"Title.p32",0
name_la		dc.b	"LosAngeles.p32",0
name_alfa	dc.b	"Alfa.p32",0
n_m		dc.b	"m.",0
n_stat		dc.b	"stat.",0
n_peri		dc.b	"peri.",0
n_stations	dc.b	"radio.",0,"peri.",0,"sonar.",0,"wcr.",0,"nav.",0,"status.",0,0
	EVEN
view_day	dc.w	$000,$011,$022,$133,$244,$355,$466,$577,$688,$799,$8aa,$9bb,$acc,$bdd,$cee,$dff
view_night	dc.w	$500,$600,$700,$711,$811,$822,$922,$933,$a44,$b55,$b66,$c77,$d88,$e99,$eaa,$fbb
pal_title	dcb.w	32,0
pal_room	dcb.w	32,0
pal_file	dcb.w	32,0

	INCLUDE	sky_tab.i

; The pictures inside the slave. A file in the data drawer
; is used before the built-in picture. This must stay at the end of the slave.
	CNOP	0,4
art_tab		dc.l	art_title-art_tab
		dc.l	art_la-(art_tab+4)
		dc.l	art_alfa-(art_tab+8)
art_title	INCBIN	"Title.p32"
art_la		INCBIN	"LosAngeles.p32"
art_alfa	INCBIN	"Alfa.p32"
