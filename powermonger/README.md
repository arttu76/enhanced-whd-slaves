# Powermonger: enhanced WHDLoad slave

This project extends the WHDLoad slave of Wepl (version 1.5, with the 1.4 update by Paraj
and Wepl and the 1.5 game bug fixes by Thomas Severinsen) for Bullfrog's Powermonger (1990,
Electronic Arts). The slave is version 1.5, the same as the slave it is based on.

The enhancement is called Enhanced framerate. It has three parts:

- The world runs at the pace of an Amiga 500 on every machine.
- The drawing runs as fast as the machine allows.
- With fast memory, the terrain renderer runs from fast memory, and only the changed parts
  of the screen go to chip memory.

No tooltype is needed. The enhancement is always on. The options of the original slave
(CUSTOM1, CUSTOM2, CUSTOM3, CUSTOM4) work as before.

Paths in this file are relative to the `powermonger/` directory. The exceptions are
`tools/setup`, `tools/build`, `toolchain/` and `dist/`, which are at the repository root.

## What the slave changes

The base for the comparison is version 1.5 of the original slave. Version 1.5 adds optional
fixes for bugs in the game code to version 1.4.1 (CUSTOM4, all off by default). The slave has
them unchanged. Most measurements and tests in this file were made with version 1.4.1 as the
base, before version 1.5 existed.

### Fixed step rate

The original game runs one world step per pass of its main loop, and a pass lasts as long
as the drawing. The step rate is therefore the drawing speed of the machine. An A500 needs
12 to 13 fields per pass, which gives about 4 world ticks per second. Version 1.4 on a
50 MHz 68030 with fast memory needs about 4 fields per pass, so the world runs about three
times too fast. CUSTOM2 of version 1.4 limits the rate of the passes, and with it the frame
rate.

The enhanced slave separates the two. It patches four places in the main loop
(`$128ea`-`$13194`):

| Address | Slave routine | What it does |
|---|---|---|
| `$12938` | `_tickgate` | Runs the world step only when the field counter of the game (`$3b796`) reaches the next due time. The step is due every 13 fields (`TICKFIELDS`). |
| `$12986` | `_drawgate` | Draws on every pass. While the world is behind the clock, it leaves the drawing out, for at most 8 passes in a row (`MAXSKIP`). |
| `$129c2` | `_ticklogic` | Runs the per-pass game logic (people, effects, phase counter) only in a pass with a world step. In the other passes it still draws the rain or snow, the compass needle and the map markers. |
| `$129da` | `_tickcommands` | Processes the command queue of the captains only in a pass with a world step. |

The value 13 is the average of the A500 in the emulator: 12.95 fields per tick over 20
intervals of a hands-off game. When the game is paused, or the clock is more than 52 fields
behind, the clock restarts.

The camera and the input handling still run once per pass. Turning and moving the view
therefore finish sooner at higher frame rates.

### Drawing rate

Between two world ticks the slave draws as many frames as the machine can. These frames
show the same world. Only the camera, the interface and the weather animation change.
Nothing is interpolated.

With fast memory, version 1.4 already draws into buffers in fast memory and copies each
finished frame to chip memory. The enhanced slave adds this:

- The terrain renderer (`$e1d4`-`$f14a`, the triangle rasteriser and the span filler) is
  copied to fast memory. Its loop is longer than the 256-byte instruction cache of a 68020,
  so in chip memory every instruction fetch waits for the chip bus.
- The game no longer waits for the display before it draws a frame. It waits only before
  it copies the finished frame to chip memory.

### Copy of changed parts only

The copy of a finished frame to chip memory is 32000 bytes, and chip writes are slow. In a
profile of the emulated 68020 at 37.5 MHz the copy took 24% of all cycles.

The slave keeps a shadow in fast memory for each of the two chip buffers. The shadow holds
what the chip buffer contains. The in-game copy compares the new frame with the shadow in
16-byte blocks and writes only the blocks that differ. Menus and sequences copy everything.
Every 64th in-game copy is complete too. The places that draw straight into a chip buffer
mark the shadows stale, which makes the next copy complete.

### Memory and CPU

| Machine | What the slave does |
|---|---|
| 68000 or 68010 | Fixed step rate. Drawing stays in chip memory, as in the original. CUSTOM1=2 turns the fast memory path on if WHDLoad has the extra memory. |
| 68020 or better with fast memory | Fixed step rate, drawing and terrain renderer in fast memory, copy of changed parts only. |
| 68020 or better without fast memory, or CUSTOM1=1 | Fixed step rate. Drawing stays in chip memory. |

The slave needs 512 KB of chip memory and asks WHDLoad for 512 KB more (`ws_ExpMem`,
optional), as version 1.4 does. Without that memory the slave draws in chip memory. With
it, the memory holds the stack, three display buffers, the textures, the sprites, two
tables, the renderer copy and the two shadows (32000 bytes each).

CUSTOM1 selects the fast memory path: Auto (0), Off (1), On (2). Auto turns it on for a
68020 or better. Version 1.4 turns it on for a 68030 or better. That is the only change to
an original option. CUSTOM2 (frame rate limit), CUSTOM3 (trainer options) and CUSTOM4 (game bug fixes) are
unchanged.

A machine benefits in two ways. Every machine faster than an A500 gets the correct game
speed. A 68020 or better with fast memory also gets a higher frame rate.

## Install

1. Install the game with the original install package of Wepl (Powermonger 1.5 from
   whdload.de). The install package 1.4.1 also works.
2. Copy `dist/Powermonger.slave` over `Powermonger.Slave` in the game drawer.

No tooltype is needed. This works on a real Amiga and in any emulator, for example FS-UAE
with a Kickstart ROM and WHDLoad. The repository holds no game data, no ROM and no WHDLoad.

## Supported game versions

The slave supports what the slave of Wepl supports: a DIC image (`Disk.1`) of the original
disk. The tests used an image decoded from an IPF of the original disk. All 1760 sectors
decoded with valid checksums. These are the inputs of the tests:

| File | What | SHA-256 |
|---|---|---|
| `Powermonger.lha` | the install package 1.4.1 from whdload.de | `7fbcd87c45a2e1de99443938bbd486284fe311a36250e35a2d6ea5bf14ccd2a3` |
| `Powermonger.lha` | the install package 1.5 from whdload.de | `22a6d64a3e8cb8736a9cda7ade1cbc4d4c876ba7601f022f242bd60dcc1cd227` |
| `PowerMonger.ipf` | an image of the original disk | `ed45f984baecb61760a9b32e8397dd284a68ba16013f75bcd96a8a97f81efec8` |

The slave accepts a second decruncher variant of `RUN_PROG` that some cracks have. No crack
was tested, and a crack that changes the game program does not match the patch addresses.

## Limits

- The enhancement has no off switch. For the original behaviour use the slave of Wepl.
- Frames between two world ticks show the same world. People move once per tick, about four
  times per second, as on an A500.
- The camera moves and turns faster at higher frame rates. The rain animation runs faster
  too.
- An order to a captain takes effect at the next world tick, at most 13 fields later.
- `TICKFIELDS` (13) comes from a hands-off game on the emulated A500, which keeps one view.
  Views that the player turns or zooms, and large battles, are not measured.
- The renderer copy and the copy of changed parts need fast memory.

## Build

The build runs on Debian Linux. It needs the packages `build-essential`, `wget` and
`lhasa`. Run the commands from the repository root.

Install the toolchain once:

```
tools/setup
```

`tools/setup` downloads three things and installs them in `toolchain/`, which git ignores.
They are the vasm assembler (built from the official source), the WHDLoad developer archive
and the NDK 3.2 include files. If a download fails, the script prints the address and the
file name. The vasm site can refuse the download tool. Then get the file with a browser,
save it under that name in `toolchain/downloads/` and run `tools/setup` again.

Build the slave:

```
tools/build powermonger
```

This assembles `src/powermonger.asm` and writes `dist/Powermonger.slave`
(3076 bytes).

### What the builder must supply

The build needs no game data. To run the slave, you need an installed game: the install
package of Wepl and a disk image (`Disk.1`) of your own disk.

### Test builds

Set `DEFINES` and `OUT` to assemble a test build with source switches into another file:

```
DEFINES="-DQUICKSTART=1" OUT=/some/file.slave tools/build powermonger
```

| Switch | What it does |
|---|---|
| `QUICKSTART=1` | No intro and no name entry. The game starts a random land with a constant random seed. The slave counts the drawn frames at `$f8` and stores the address of the shadows at `$f4`. |
| `NORELOC=1` | Leaves the terrain renderer in chip memory, for comparisons. |
| `SPIN=1` | Turns the camera on every drawn frame, so every frame differs. |

Use `NORELOC` and `SPIN` together with `QUICKSTART`, as the measurements did. Do not
distribute a test build.

### Notes for changes

- `game.conf` sets `VASM_FLAGS` to the flags of Wepl's winstalls repository. Do not add
  `-devpac`. It turns off the optimizations of vasm, and the slave then keeps absolute
  references. WHDLoad refuses such a slave with "Slave is illegal, contains relocations".
- `src/.date` holds the version date. The source includes it with `INCBIN` in the info text
  and in the `$VER:` string.
- The build writes `Powermonger.slave`. The install package calls the file
  `Powermonger.Slave`. The Amiga file system ignores the case, and Linux does not.
- The game seeds its random numbers from the beam position. Compare runs only with
  `QUICKSTART=1` builds.
- A routine that the main loop calls after the drawing can draw into the frame too. If you
  move such a routine to the world tick, its graphics blink. See "Drawing inside logic
  routines" in [How the slave works](#drawing-inside-logic-routines).
- The table at the end of [Slave patches](#slave-patches) shows how to make sure
  that the patches are in place in a running game.

## Test

These tests ran in FS-UAE during development, with tools that are not in the repository.
They used this slave without a CUSTOM tooltype (WHDLoad options `PRELOAD SPLASHDELAY=0
NOREQ` only):

- Before the tooltype of the development builds was removed, the source built
  byte-identical to the last development build (SHA-256 `1d1fcf74...`).
- The normal build boots on the emulated A500 and shows the intro title screen. The test
  tools could not click, so the normal build was not driven past the intro.
- The `QUICKSTART=1` build (the same code, without intro and name entry) reaches the game
  view on the emulated A500, 14 MHz 68020 and 50 MHz 68030. On all three the main loop holds
  the patches at `$12938`, `$12986`, `$129c2` and `$129da`. On the two machines with fast
  memory `$e81c` jumps to the renderer copy and `$4626` calls the slave.
- Three intervals of 10 seconds on the `QUICKSTART=1` build gave these numbers:

| Emulated machine | Frames per second | Fields per world tick |
|---|---|---|
| A500 (7 MHz 68000, no fast memory) | 3.7-4.2 | 12.96-13.04 |
| 14 MHz 68020, fast memory | 12.2-14.1 | 12.91-13.04 |
| 37.5 MHz 68020, fast memory | 30.1-30.7 | 12.97-13.01 |
| 50 MHz 68030, fast memory | 44.1-49.0 | 12.95-13.16 |

- A check of the shadows on the 14 MHz 68020 took 10 samples. Both shadows were valid in
  each sample, with 0 mismatches between the chip buffers and their shadows.

Tested earlier with the development builds (see [Measurements](#measurements)): the long hands-off
game on three machines, and the shadow check on the turning view.

Not tested:

- Real hardware. Every result is from the emulator.
- Play with the mouse and the keyboard: orders, a battle, saving and loading a game.
- The end sequence and the other places that draw straight into a chip buffer.
- CUSTOM1=1, CUSTOM1=2, CUSTOM2 and CUSTOM3 with this slave.
- A 68000 with fast memory, NTSC, and a cracked disk image.

## Game internals

This section describes the game program. The next section describes what the slave does
with it.

Addresses are absolute: the slave decrunches `RUN_PROG` to `$1400`, so a code address
minus `$1400` is the offset in the decrunched program. Wepl's patches name the same
addresses.

### Memory

The game uses fixed chip addresses up to the top of the 512 KB base memory. Important
addresses:

| Address | What |
|---|---|
| `$535c2`, `$535c6`, `$df16` | `BitplanePtr1`-`3`: the front, back and third display buffers (32000 bytes each, 4 planes of 8000 bytes) |
| `$535d6` | `BufferSwapped`: the level 3 handler sets it at the vertical blank after a swap |
| `$3b796` | `FrameCounter`: one count per field (level 3 handler, `$1702`) |
| `$535ba`, `$71b52` | the world tick counters (once per world step) |
| `$7e000` | a phase counter that world code reads (`$5cf4`, `$63c0`, `$6eb4`, `$152c4`) |
| `$7e002`, `$7e004` | the frame skip: draw every `$7e002`th pass, `$7e004` counts down |
| `$7e006` | paused when not zero |
| `$7e00a` | the seed of an effect generator in `$1b3c0` (only `$1b3c0` reads it) |
| `$7e0b4` | the random seed. The game sets it from the beam position (`$137ce`, `$bb5a`) |
| `$7e030` | the captains' command queue, 6 bytes per captain |
| `$6577c` | the world state that a save game holds (`$18be1` bytes) |
| `$6d984` | 128-byte records that `$14450` updates, probably a draw list |
| `$77b7a` | the person records, 50 bytes each (position at offset 8, step at 12 and 13, state at 31) |

With ExpMem in fast memory, v1.4 puts the stack, the three display buffers, the textures,
the masking tables (`$e51c`-`$e81c`) and the dialog data there (`_initbuffers`,
`_fastpatches`). Enhanced framerate adds the terrain renderer
([The terrain renderer in fast memory](#the-terrain-renderer-in-fast-memory)) and two
32000-byte shadows ([Copy only changed screen parts](#copy-only-changed-screen-parts)).
`_initbuffers` runs once: the game program calls its start routine `$1286c` once (`$1480`),
and new games and the menus run inside that routine's loop.

### The main loop

The in-game main loop runs from `$128ea` to the `bra` at `$13194`. One pass does this:

1. Clamps the camera (`$128ea`-`$12932`).
2. If the game is not paused (`$12938`: `tst.w $7e006`), increments the tick counters and,
   if `46(a2)` is not zero, runs the world step: `$12114`, `$6c34`, `$db64`, `$44f6`.
3. Counts down the frame skip (`$12986`). On a drawing pass it waits for the previous swap
   (`$129a2`: `jsr $1ac4`), draws (`$12636`) and, if not paused, draws more (`$171d0`,
   `$f152`, the terrain).
4. If not paused, runs `$1b3c0` (effects, the phase counter `$7e000`), `$1719a`, `$15e98`
   and `$14450` (the people: state machine and movement).
5. Runs `$7274` (the command queue), `$8298`, the camera turn (`$f854`), `$da7c`, `$7a38`
   and the input handling (`$12a14`-`$13170`, keys and mouse).
6. On a drawing pass, swaps the buffers (`$13178`: `jsr $1a6c`).

The swap routine (`$1a6c`) exchanges `BitplanePtr1` and `BitplanePtr2`, toggles
`$1ab8`, writes the copper list for the other buffer to `cop1lc` and clears
`BufferSwapped`. The level 3 handler (`$16d6`) reads the mouse (`$1ade`), sets
`BufferSwapped` and increments the field counters.

### Game time

The original game advances the world once per pass, and a pass lasts as long as the
drawing. The step rate is therefore the machine's drawing speed:

| Machine, opening view of the land of the QUICKSTART test build | Fields per pass | World ticks per second |
|---|---|---|
| A500 | 12-13 | about 4 |
| 50 MHz 68030 with fast memory (v1.4) | about 4 | about 12.5 |

v1.4's CUSTOM2 caps the rate of drawing passes (`_ingamewaitswap` waits on `FrameCounter`).
The world still advances once per pass.

Some game logic uses real time already: the world step sets timers as `FrameCounter` plus a
duration (`$12182`-`$121b8`), and `$bc76` and `$136da` add the low word of `FrameCounter`
to random values.

## How the slave works

### How it loads

The slave is a direct slave for a DIC disk image (`ws_Flags` Disk, NoError, NoDivZero, no
Kickstart), with a v18 header for `ws_config`. `ws_BaseMemSize` is `$80000` and `ws_ExpMem`
asks for an optional `$80000`.

1. The slave loads the disk directory (512 bytes at disk offset `$1600`) to `$400`. The
   directory lists the files by name, start track, end track and length: `START_UP`,
   `INTRODAT`, `RUN_PROG`, `TEXTURES`, `QAZ.PAK`, the sprites, `MAP.PAK` and others.
2. It loads and runs the intro (`INTRODAT` to `$22674`, `START_UP` to `$1000`).
3. It loads `RUN_PROG` to `$1000` and decrunches it to `$1400`. The decruncher signature at
   `RUN_PROG+4` is `$227c0000` in the original disk and `$61064cdf` in some cracks. The
   slave accepts both.
4. It applies its patches (the list in `_Start`, see [Slave patches](#slave-patches)) and
   jumps to `$1400`.

### Enhanced framerate

The slave advances the world by the field clock. No tooltype turns this on or off.

- `_tickgate` replaces `tst.w $7e006` at `$12938`. It runs the world step when
  `FrameCounter` reaches `_nexttick` and then adds `TICKFIELDS` (13, the A500's average,
  see [Measurements](#measurements)). When paused, or more than `MAXBEHIND` (52, four
  ticks) fields behind, the clock restarts. It sets `_ticked` for the rest of the pass.
- `_ticklogic` replaces `jsr $1b3c0` at `$129c2`. It calls `$1b3c0`, `$1719a`, `$15e98` and
  `$14450` when `_ticked` is set. A `bra.s` at `$129c8` jumps over the other three
  calls. In a pass without a world step it calls only the drawing that these routines do
  (see [Drawing inside logic routines](#drawing-inside-logic-routines)).
- `_tickcommands` replaces `jsr $7274` at `$129da`. It processes the captains' command
  queue only when `_ticked` is set. On an A500 a pass and a tick took about the same time,
  so the queue ran about once per tick there too. An order takes effect at the next tick, at
  most 13 fields later.
- `_drawgate` replaces `subi.w #1,$7e004` at `$12986` (with a `nop` at `$1298c`). It draws
  on every pass, except while the clock is still due after the world step. Then it leaves
  out the drawing, at most `MAXSKIP` (8) passes in a row, so the world catches up.
- With fast memory, `_doswap` waits for `BufferSwapped` before it copies a frame to chip
  memory, and `_ingamewaitswap` no longer waits before drawing. The drawing goes to a buffer in fast
  memory that is not shown, so only the copy has to wait for the previous swap.

Still once per pass: `$8298`, `$da7c`, `$7a38`, the input handling and the camera. The
camera is not game logic, so it stays per pass on purpose. The keyboard steps
(`$130a8`-`$130fa`: 10 units, `$f854`: 16 units) and the quarter-turn animation (`$12868`
added to `$f854` until a multiple of 64) finish sooner at higher frame rates. That is the
faster response that the higher frame rate is for. Smaller steps per pass would make the
camera slower on slow machines, and steps per tick would leave the extra frames unchanged.

`CUSTOM1` Auto turns on fast-memory drawing for a 68020 or better (`AFF_68020`). v1.4 does
that only for a 68030 or better. `CUSTOM1` Off and On work as in v1.4.

### Drawing inside logic routines

Some routines that the main loop calls after the drawing (`$129c2`-`$129d9`) also draw into
the frame that is being built (`BitplanePtr2`). If such a routine runs only in passes with a
world step, its graphics are only in those frames. The frames between them do not have the
graphics, so they blink at the tick rate. The players reported blinking map markers, a
blinking compass needle and blinking rain. In a pass without a world step, `_ticklogic`
does this drawing without the logic:

| Routine | Draws | Logic in it | What `_ticklogic` calls without a world step |
|---|---|---|---|
| `$1b3c0` | rain or snow (`$1b060`, while `$71b56` is not 0) | effects, the season's weather countdown `$71b58`, the phase counter `$7e000` | `$1b060` with the arguments of the call at `$1b550`: `d0`=16, `d1`=194, `d2`=4, `d7`=`$71b56` |
| `$1719a` | the compass needle, from the camera angle `$f854` | none | `$1719a` |
| `$15e98` | the captains' markers on the map (through `$e4b6`) | none | `$15e98` |
| `$14450` | nothing found | the people | nothing |

`$71b56` selects the effect: 1 is rain and 2 is snow (snow takes the path at `$1b1b4`).
The season (`$7dfe4`) sets it from the table at `$1b5b2`. `$1b060` advances the animation
phase at `$1b2de` on each call, so the rain moves faster at higher frame rates. The marker
of the selected captain still flashes once per tick, from the bit `$71b55`, as in the
original.

`_tickcommands` (`$7274`) and the world step can reach drawing code too. The frame test
below found no other difference, but it covers a quiet scene only.

To find such drawing, capture consecutive drawn frames and compare each frame with the
previous one. In a still view, a frame without a world step must equal the frame before
it. A difference right after a tick frame shows graphics that only the tick frame has.
Then set a watchpoint in the debugger of the emulator on a byte of that area in
`BitplanePtr2`. Set it from `$129b6` (after the main drawing) and read the return address on
the stack when it triggers. A static search for code that reads `BitplanePtr2` is not
enough. It missed `$1719a`.

Two runs of the same build on the same machine give the same world state at the same tick.
Runs on different machines or builds do not, for two reasons. The random seed comes from
the beam position, and the field timers fall on different ticks. A test build with
`QUICKSTART=1` sets the seed to a constant. Expect differences across machines even then,
because of the field timers.

### The terrain renderer in fast memory

The terrain renderer is `$e1d4`-`$f14a`:

- `$e81c` is a triangle rasteriser. It takes the corners in `d0`-`d2` and the colour in
  `d3`, clips (`$eabc`, tables at `$efba` and `$f082`), builds a span table at `$ea9c` and
  jumps to the span filler.
- `$e1d8` is the span filler. It writes textured spans to the four planes of the back
  buffer, with the masking table (`a6`) and the texture (`a5`). `$e1d4` holds the buffer
  address, which the main loop writes (`$1297a`).

The tile renderer `$f152` calls `$e81c` 24 times per tile. In a profile of the emulated
A500 with a 14 MHz 68020 (100 fields, fast memory on) the span filler took 44% of all cycles
and the rasteriser 11%. The
loop is longer than the 68020's 256-byte instruction cache, so every instruction fetch went
to chip memory.

With fast memory, `_fastrender` (called from the end of `_fastpatches`)
copies `$e1d4`-`$f14a` to fast memory and fixes these references:

| Where | What | Fix |
|---|---|---|
| `$e3b4`, `$e3fc`, `$e4b6`, `$e81c` | entries from outside | `jmp` to the copy |
| `$1297a` | `move.l a0,$e1d4` | writes the copy's `$e1d4` |
| `$e1e4` | `add.l $f85c(pc),d6`, out of range from fast memory | `bsr.w` to a stub with `add.l $f85c.l,d6` |
| `$ead2` | `move.b d1,$efb8.l`, an absolute write to the block's own data | writes the copy |
| `$e4c4` | the masking table address that `_fastpatches` sets | copied after `_fastpatches` |

The block does not touch the custom chips or the CIAs, and it does not call code outside
the block. A scan with capstone found no other code that refers to it, and each piece of
data that only looked like a reference was checked by hand.

### Copy only changed screen parts

With fast memory the game draws into a buffer there, and `_doswap` copies each finished frame
(32000 bytes) to the chip buffer that the next swap shows. Chip writes are slow. In a
profile of the emulated A500 with a 37.5 MHz 68020 the copy took 24% of all cycles, about 42
cycles per `move.l`.

`_initshadows` (called once by `_initbuffers`) allocates a 32000-byte
shadow in fast memory for each of the two chip buffers (`$434a6` for `CurBufferOffset` 0,
`$3b7a6` for 4). `_shadowcopy` replaces the copy:

- On the in-game swap (`_ingameswap` sets `_ingame`) with a valid shadow, it compares the new
  frame with the shadow in 16-byte blocks and writes a block to the chip buffer and the
  shadow only when it differs.
- On every other swap (menus, sequences: `_swapbuffers`), with a stale shadow, and on every
  64th in-game swap (`SHADOWREFRESH`), it copies everything and writes the shadow too. The
  shadow is valid after that.

In fast-memory mode only these places draw straight into a chip buffer, through
`_currentfb` (v1.4's comment in `_initbuffers`: "Other references ruled out"): `$4626`
(a sprite in the world step), `$1aa7e` (text), `$1add0` and `$1ad26` (after a file load),
and `_endseq` (the end picture). `_initshadows` replaces the first four with `jsr` to
`_fbdraw1`-`_fbdraw3`, which do the original load and mark both shadows stale. `_endseq`
marks them stale too. The marks use `movem`, `lea` and `Scc`, which keep the condition codes.
In 100 fields of play none of the four ran.

A check script, which is not in the repository, tested the shadows during development. It
stopped the emulated machine at the main loop and compared both chip buffers with their
shadows. A test build with `QUICKSTART=1` stores the address of the shadows at `$f4` for
such a check. The development builds of that time had two tooltypes that no longer exist.
One turned the enhancement on, and one turned the partial copy on.

| Emulated machine and test build | Samples | Mismatches where the shadow is valid |
|---|---|---|
| 37.5 MHz 68020, `QUICKSTART=1`, enhancement on, partial copy on | 15 | 0 |
| 37.5 MHz 68020, `QUICKSTART=1`, enhancement off (original speed), partial copy on, CUSTOM1=2 | 8 | 0 |
| 50 MHz 68030, `QUICKSTART=1`, enhancement on, partial copy on | 10 | 0 |
| 37.5 MHz 68020, `QUICKSTART=1 SPIN=1`, enhancement on, partial copy on | 10 | 0 |

At 5 stops in the `QUICKSTART=1` build and 8 in the `SPIN=1` build, the chip buffer that is
shown also equals the finished frame in fast memory (`BitplanePtr1`) byte for byte.

Without fast memory the partial copy does nothing. On the emulated A500, also with
`CUSTOM1=2`, WHDLoad gives no ExpMem and the display stays in chip memory (`BitplanePtr1`
`$3b7a6`). The game runs as without the partial copy (3.6-3.9 frames per second, 13.0-13.3
fields per tick).

A test build with `SPIN=1` turns the camera by 4 units on every frame drawn. Every frame
then differs, which is the worst case for the comparison.

### Slave patches

Wepl's and Paraj's patches (v1.4.1), as published. Version 1.5 adds the CUSTOM4 patches
of Thomas Severinsen (`PL_IFC4X 0` to `4`). They are not listed here. The ReadMe of
version 1.5 describes them.


| Address | Patch |
|---|---|
| `$1400+$aca0` | the copylock: `moveq` with the expected value |
| `$1474` | `nop`s: the check for expansion memory |
| `$dd94` | `_load_dd94`: the file loader, from the disk image |
| `$1a2d0+$1400` | "insert Powermonger disk": jumps over the request |
| `$1bdfa`, `$1ac02+$1400` | the save disk format: `rts` and `illegal` |
| `$1bf2e`, `$1ac54+$1400` | load and save games as files in `save/` |
| `$1a510+$1400` | `rts` |
| `$12870` | `_initbuffers`: the fast-memory display buffers and the swap patches |
| `$c73a`, `$bcc4` | the manual protection: no wait, dismissed at once |
| `$1aca0` | `_palfadedelay`: the palette fade delay |
| `$2462+$1400` | `_bug1`: an access fault (word read from `$82120`) |
| `$142a`, `$68` | the keyboard interrupt (`_keyb`), with the quit key |
| `$13762`, `$1ad04` | CUSTOM3 bit 0, "All maps conquered": `_alllevels` marks every map as conquered in a new game, and the first game can be won (`PL_IFC3X 0`) |
| `$db22` | CUSTOM3 bit 1, "Win on retire": `bra` (`PL_IFC3X 1`) |
| `$1a70`, `$1ad4`, `$129a2`, `$13178`, `$1ae4e` | fast-memory drawing: swap, wait and end sequence (`_initbuffers`) |
| `$e4c4`, `$f154`, `$82ac`, `$df22`... | the textures, masking tables and dialog data in fast memory (`_fastpatches`) |

Added for Enhanced framerate: `$12938`, `$12986`, `$1298c`, `$129c2`, `$129c8`
and `$129da` (see [Enhanced framerate](#enhanced-framerate)), and with fast memory
the renderer relocation (see
[The terrain renderer in fast memory](#the-terrain-renderer-in-fast-memory)) and for the
partial copy `$4626`, `$1aa7e`, `$1add0`-`$1add9` and `$1ad26`-`$1ad2f` (see
[Copy only changed screen parts](#copy-only-changed-screen-parts)).

Fixed in v1.4.1: the patch at `$129a2` repeats the two game instructions that it
overwrites. Version 1.4.1 has `move.w $3b79,$3b79c`, with one digit missing. The game
code reads `$3b79a`. On a 68000 with CUSTOM1=2, the read from the odd address stopped
the game with an Address Error when the first game started. On a 68020 or later the
read gave a wrong value but no visible fault. The slave now reads `$3b79a`.

A test build with `QUICKSTART=1` also skips the name entry (`$136bc`), starts a random land
(`$13712`) and sets the random seed to constants (`$137ce`, `$bb5a`, `$bc62`).

To make sure that the enhanced path is patched in, read these addresses in a debugger once
the game program runs:

| Address | Original instruction | Patched |
|---|---|---|
| `$12938` | `tst.w $7e006` | `4eb9` (`jsr`) and the address of `_tickgate` in the slave |
| `$12986` | `subi.w #1,$7e004` | `4eb9`, the address of `_drawgate`, then `4e71` at `$1298c` |
| `$129c2`, `$129da` | `jsr $1b3c0`, `jsr $7274` | `4eb9` and slave addresses (`_ticklogic`, `_tickcommands`) |
| `$e81c` (fast memory only) | renderer code | `4ef9` (`jmp`) and an address in fast memory |

## Measurements

All numbers come from FS-UAE, not from real hardware. They were measured during development
with scripts that are not in the repository. The scripts read the tick counter, the field
counter and the count of drawn frames (`$f8` in a `QUICKSTART=1` build) from the emulator.

Most numbers come from development builds that had two tooltypes. One turned the enhancement
on, and one turned the partial copy on. Both tooltypes no longer exist. The code that they
turned on is the code that now always runs. "Enhancement on" and "enhancement off" in the
tables mean the first tooltype. "v1.4" and "original speed" mean a run with the enhancement
off.

Each machine is an FS-UAE machine. "A500" is a 7 MHz 68000 without fast memory. The 68020
machines are an A500 with a 68020 at 14 MHz or 37.5 MHz and fast memory. The 37.5 MHz one is
like a Furia accelerator. The 68030 machine has a 50 MHz 68030 and fast memory.

### Version 2.0b

The opening view of the `QUICKSTART=1` land with the constant seed, three intervals of 10
seconds, PAL, enhancement on, `CUSTOM1` Auto, `TICKFIELDS` 13:

| Emulated machine | Frames per second | Fields per tick |
|---|---|---|
| A500 (7 MHz 68000, no fast memory) | 3.7-3.9 | 12.8-13.2 |
| 14 MHz 68020, fast memory | 13.3-13.4 | 13.0 |
| 37.5 MHz 68020, fast memory | 25.7-27.0 | 12.9-13.2 |
| 50 MHz 68030, fast memory | 42.3-43.1 | 12.9-13.1 |

v1.4 on the same view (original speed, fast memory on) gave these numbers. The 50 MHz 68030
drew about 12.5 frames per second at about 4 fields per tick. The 37.5 MHz 68020 drew about
7 at 7 fields per tick. The 14 MHz 68020 drew about 6.4 at 7.8 fields per tick. With the
enhancement off, a frame and a tick are the same, so the game ran 1.6 to 3 times too fast
there.

### Full copy against the copy of changed parts

Intervals of 10 seconds, enhancement on. The 37.5 MHz 68020 ran three intervals, and the
other two machines ran two.
"Still" is the hands-off view of the `QUICKSTART=1` build, and "turning" is the `SPIN=1`
build. The numbers are frames per second.

| Emulated machine | View | Full copy | Partial copy |
|---|---|---|---|
| 14 MHz 68020 | still | 13.1-13.4 | 13.2-13.7 |
| 37.5 MHz 68020 | still | 25.7-27.4 | 31.6-32.6 |
| 37.5 MHz 68020 | turning | 25.4-27.2 | 27.6-28.8 |
| 50 MHz 68030 | still | 42.3-42.4 | 49.3-49.9 |

A second check on the 37.5 MHz 68020 ran each case twice, the second time in the reverse
order, with four intervals of 15 seconds. The frames drawn per emulated second over all four
intervals:

| View | Full copy, run 1 / run 2 | Partial copy, run 1 / run 2 | Gain |
|---|---|---|---|
| still | 26.1 / 26.2 | 31.4 / 31.1 | 20% |
| turning | 25.7 / 25.6 | 27.4 / 27.4 | 7% |

The fields per tick stayed at 12.8-13.2 in all of them. Even when the view turns, the
panel, the icons and the frame around the 3D view do not change, so fewer blocks go to chip
memory. On the 14 MHz 68020 the comparison costs about as much as it saves.

These runs were made before `_ticklogic` drew the compass needle, the map markers and the
rain in passes without a world step ([Drawing inside logic
routines](#drawing-inside-logic-routines)). After that change, with the partial copy always
on, three intervals of 15 seconds on the 37.5 MHz 68020 gave 30.6, 29.6 and 27.4 frames per
second in the still view at 12.95-13.06 fields per tick. A full-copy run with that change
was not made, so the cost of the extra drawing is not measured separately.

### On the way

The same view, PAL, `TICKFIELDS` 12, in the order the changes were made:

| Emulated machine | Build and options | Frames per second | Fields per tick |
|---|---|---|---|
| 50 MHz 68030 | v1.4, original speed | about 12.5 | about 4 |
| 50 MHz 68030 | enhancement on, the world step only | 12-13 | 11.5-12.4 |
| 14 MHz 68020 | enhancement on, CUSTOM1=1 (no fast memory) | 5.4-5.5 | 11.7-12.0 |
| 14 MHz 68020 | enhancement on, CUSTOM1=2, without the renderer relocation | 6.5-7.1 | 11.5-12.6 |
| 14 MHz 68020 | enhancement on, CUSTOM1=2, with the relocation | 8.1 | 12.1 |
| 14 MHz 68020 | enhancement on, CUSTOM1=2, relocation and no wait before drawing | 8.9 | 11.9 |
| 14 MHz 68020 | CUSTOM1=2 (v1.4, original speed), constant seed | about 6.4 | 7.8 |
| 14 MHz 68020 | enhancement on, CUSTOM1=1, constant seed | 5.5-5.7 | 12.0 |
| 14 MHz 68020 | enhancement on, CUSTOM1=2 or Auto, all the changes above, constant seed | 13.0-13.2 | 12.0 |

The last rows also run `$1b3c0`, `$1719a`, `$15e98`, `$14450` and `$7274` once per tick, not
once per pass, which leaves more time for drawing.

The original game on the emulated A500 (`QUICKSTART=1`, constant seed, enhancement off) ran
for 20 intervals of about 4100 fields each. It needed 12.52 to 13.35 fields per tick, 12.95
on average. The tick rate measurements above used `TICKFIELDS` 12.

A long hands-off game showed the game pace (`QUICKSTART=1` with the constant seed,
enhancement on, `TICKFIELDS` 12). None of the three runs lost the game within the run.

| Emulated machine | Ticks | Fields | Fields per tick |
|---|---|---|---|
| 14 MHz 68020, CUSTOM1=1 | 5198 | 63400 | 12.2 |
| 50 MHz 68030, CUSTOM1=2, no relocation | 3675 | 44464 | 12.1 |
| 14 MHz 68020, CUSTOM1=2, relocation | 4308 | 52576 | 12.2 |

A profile on the 14 MHz 68020, with the relocation and before the wait change, gave these
shares. The renderer copy took about 31%, the frame copy to chip memory (`_doswap`) about
12%, and the wait for the swap about 12%. The 68030 MMU core of FS-UAE records no
instructions in a profile, so 68030 profiles need `--uae_mmu_model=0`.

## Files

| Path | What |
|---|---|
| `src/powermonger.asm` | the slave source |
| `src/.date` | the version date that the source includes |
| `game.conf` | the build settings that the root `tools/build` reads |

## Credits

- Original slave: Wepl. The slave info reads "installed & fixed by Wepl".
- Update 1.4 (fast memory drawing, frame rate limit, trainer options): Paraj and Wepl. The
  slave info reads "update by paraj".
- Update 1.5 (optional fixes for bugs in the game code, CUSTOM4): Thomas Severinsen. The
  slave info reads "bug fixes by Thomas Severinsen".
- Media support for the original install: Peter Schreck and Harley Kingston.
- Upstream source: `https://github.com/wepl/winstalls`, `games/Powermonger`, commit
  `2d48a570` (version 1.5). Version 2.0b used commit `c12fcf04` (version 1.4.1).
- This version adds the lines "Custom enhanced slave" and the URL of this repository to the slave info. The enhancements
  were written by AI.

The ReadMe of the original install package (<https://www.whdload.de/games/Powermonger.html>)
has the history of the original slave, the requirements, the quit keys and the steps for
`sgsaver`. They are still valid for this slave.

Version 2.0b (28.11.2026) of this project adds the changes that this document describes.
The version of 07.12.2026 uses version 1.5 of the original slave as its base. From then on,
the version number of the slave is the version of the slave it is based on.
Report problems with the enhanced slave to this repository, not to the WHDLoad bug form.
