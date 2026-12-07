# Simulcra: enhanced WHDLoad slave

This project extends the WHDLoad slave of Graham/Oxyron and Wepl (slave version 1.1,
install package 1.1.1) for Graftgold's Simulcra (1990). The slave is version 1.1, the same as the
slave it is based on.

The enhancement has these parts:

- The game engine runs from fast memory.
- The game takes its stacks and its object data from fast memory.
- The game logic runs at the pace of an Amiga 500 on every machine.
- The slave draws as many frames as the machine can. Each frame shows the camera and
  the objects between two logic steps.
- The slave draws the ground 1.8 times as far ahead.
- The slave opens the map view faster.

No tooltype is needed. The enhancement is always on. The options of the original slave
(CUSTOM2, CUSTOM3, CUSTOM4) work as before.

Paths in this file are relative to the `simulcra/` directory. The exceptions are
`tools/setup`, `tools/build`, `toolchain/` and `dist/`, which are at the repository root.
Addresses are addresses of the running game, with the game program at `$1000`.

## What the slave changes

The base for the comparison is version 1.1 of the original slave.

### The engine in fast memory

The original slave loads the whole game into chip memory. An accelerator reads chip memory
at about the speed of an A500, so the game draws about 10 frames each second on an A500
and also on a 68020 at 33 MHz.

The enhanced slave moves the engine block (`$9FDE`-`$1F2F4`: the game logic, the 3D code
and their tables, 86806 bytes) to fast memory. On a 68020 at 33 MHz with fast memory, one
frame then takes 1.7 fields. On the A500 it takes 4.6 fields.

On a 68020 or better, the slave also turns the instruction cache on. WHDLoad leaves the
caches off on a machine without MMU, because the game is in chip memory.

### Fast memory for the data of the game

The game has its own memory manager, which can use expansion memory. The original slave
turns the search for expansion memory off, so the stacks of the game and the data of the
objects are in chip memory. The enhanced slave gives the game 224 KB of fast memory. On a
68020 at 33 MHz the frame rate at the start of the first level went from 29 to 43.

### Fixed step rate

The original game measures its own frame rate and does 1, 2 or 3 logic steps for each
frame. This holds the step rate only up to 20 frames each second. A faster machine
runs the game too fast.

On a 68020 or better, the enhanced slave uses the schedule of the A500: one game cycle
each 5 fields, with two logic steps in it. A game cycle is one run of the main routine of
the game: controls, timers, new enemies and the logic steps. The game world therefore
changes 20 times each second on every machine.

On a 68000 the slave does not change the timing of the game.

### Frames between the logic steps

On a 68020 or better, the slave draws frames without a pause, as many as the machine
can, up to one for each field of the display. For each frame it calculates the time at which the frame will be visible. It
then puts the camera and each object at the position between the last logic steps that
agrees with this time, draws the frame, and puts the real values back. The movement on
the screen is smooth although the game world changes only 20 times each second.

The frame shows the game world one logic step (50 ms) late. The slave needs this delay
because it can only go between two known states.

### View distance of the ground

The original game draws the ground in a square of 320 units to each side of the camera
point, which is 224 units in front of the craft. On a 68020 or better, the enhanced slave
makes the square 448 units to each side and moves its middle 128 units in the direction of
the view. The ground then reaches 576 units in front of the camera point, and it is 1.4
times as wide. The near edge of the square stays where the game has it, so the ground
below the craft goes to the bottom of the picture as in the original game. The objects do
not change: the game already draws them up to about 868 units away.

![Original slave and enhanced slave at three places](../images/simulcra/all.png)

### The map view

The key F2 shows the map of the level. The game also shows it at the start of a level.
The original game needs about 5.3 seconds to show the map after the key F2: three fades
of 0.64 seconds each, and then about 3.4 seconds to draw the map. The enhanced slave
changes two things, on every machine:

- It removes the three fades before the map, the fade at the end of the map and the fade
  of the game picture after the map. The picture changes at once.
- It does not draw the squares of the map that hold no ground. The map on the screen is
  the same.

On a 68020 at 33 MHz the map is then complete in less than half a second.

## Install

You need the game installed with the original install package from
<https://www.whdload.de/games/Simulcra.html>.

1. Make a copy of `Simulcra.Slave` in the drawer of the installed game.
2. Copy `dist/Simulcra.slave` into the drawer, with the name `Simulcra.Slave`.
3. Start the game as before.

If the icon has the tooltype `NoCache`, remove it. With `NoCache` the game still works,
but it is slower.

## Supported game versions

The slave accepts each disk image that version 1.1 accepts. The enhancement is active for
one version of the game program only: the program of 250880 bytes at offset `$AA00` of
`Disk.1` whose longwords have the sum `$92DD7A04`. The slave calculates this sum when it
starts. With a different program the slave works as version 1.1 does.

The tested disk is the original release as an IPF image with the SHA-256
`0cdd86ff10ffcef2c966eee7ed84d89e637de0577e2b78b294c237432c9d8b1c`.

## Limits

- The frame shows the game world 50 ms late, see "Frames between the logic steps".
- The slave moves only the position and the angles of the camera and of the objects
  between the logic steps. Particles (explosion parts), animation frames and the cockpit
  change with the logic, 10 or 20 times each second.
- If an object moves 512 units or more in one step, the slave does not divide that
  movement. The object jumps, as in the original game.
- The gain needs fast memory. If WHDLoad takes the expansion memory from chip memory or
  from slow memory, the step rate is correct but the frame rate stays near 10.
- The slave draws one frame for each game cycle at least. If the machine is a logic
  step late after that, the slave adds a third logic step, as the original game does at
  7 frames or less.
- The slave needs 324 KB more memory than version 1.1 (`ExpMem` is `$51000`, version 1.1
  has `$1000`).
- The time base of the frames assumes the 313 lines of a PAL field.
- The larger ground square has about two times the cells, so one frame takes longer.
  On the 68020 at 33 MHz the frame rate went from 26 to 34 down to 20 to 29, before the
  fast memory for the data of the game.
- The map view has no fades. The original game fades the picture to black and back.
- A square larger than 448 does not fit the grid buffers of the game (16 by 16 points).
- The kernel of the game, its drivers and the music routine stay in chip memory. They use
  about 9% of the time on a 68020 at 33 MHz.
- The slave was tested in the FS-UAE emulator only, not on a real Amiga.

## Build

Do the steps of the Build section in the root `README.md` first. Then:

```sh
tools/build simulcra
```

The result is `dist/Simulcra.slave`.

### What the builder must supply

Nothing. The build needs no game data.

### Test builds

A test build puts an `ILLEGAL` instruction in each word of the old place of the engine
block. A use of the old block then stops the game or shows as a wrong picture.

```sh
DEFINES="-DTRASH=1" OUT=trash.slave tools/build simulcra
```

`-DNOCACHE=1` makes a slave that leaves the instruction cache as WHDLoad sets it.

`-DVIEW=n -DSHIFT=n` set the half size of the ground square and its move in the view
direction before the limit (the defaults are 448 and 256, the game has 320 and 0).

`-DVPH=n -DVPX=n -DVPZ=n` make a slave that holds the craft at the position `VPX`, `VPZ`
with the direction `VPH`, and stops the color pulse. With `-DPLAIN=1` in addition, the
slave has no enhancement: it works as version 1.1 with only this fixed viewpoint. These
two builds made the pairs in `images/simulcra/all.png`.

## Test

To try a slave, copy it to an installed game in an emulator or on a real Amiga. The disk
image `Disk.1` comes from the install package (RawDIC makes it from the original disk).

These tests were done in FS-UAE, in the first level, with the slave from `dist/` if the
row does not say something different:

| Test | Machine | Result |
|---|---|---|
| Start, title, high scores, map, level 1 | A500 68000; 68020 at 14 MHz and at 33 MHz with 8 MB fast memory; 68030 at 50 MHz with MMU | no fault |
| Same joystick input for 100 fields | original on A500 against enhanced on 68020 at 33 MHz | same position of the player |
| Rate of the logic, traced for 100 fields | original on A500 against enhanced on 68020 at 33 MHz | 20 game cycles and 40 logic steps in both |
| Test build `TRASH`, random joystick and key input (map, wings, pause) for 31000 fields | 68020 at 33 MHz | no fault: nothing uses the old block |
| Interpolated camera values of 45 frames in a row, while the player moves | 68020 at 33 MHz | each value changes in one direction, no step back |
| Larger ground square: turn and move sequence, and random input for 29000 fields with the test build `TRASH` | 68020 at 33 MHz | no fault |
| Map view: picture of the map with the slave before and after the change | 68020 at 33 MHz | equal, only the random stars are different |
| Map view: open and close three times | 68020 at 33 MHz | the game continues each time, with the correct colors |
| Fast memory for the data: test build `TRASH`, random joystick and key input, 83000 fields with a block of 192 KB and 81000 fields with the final build | 68020 at 33 MHz | no fault, 29 to 49 frames each second. The second run ended with a lost game and the "Mission failed" screen |
| Fast memory for the data: rate of the logic, traced for 100 fields | 68020 at 33 MHz | 40 logic steps, as before |
| Final build: level 1, map, random joystick and key input for 33000 fields | A500 68000 | no fault, 10 frames each second |
| Final build with CUSTOM2, CUSTOM3 and CUSTOM4: the seven places that these options change, read from the moved block and compared with the original slave | 68020 at 33 MHz | the same values as with the original slave. Random input for 17000 fields: no fault |
| Final build: level 1, map, random joystick and key input for 29000 fields | 68040 | no fault, 36 to 49 frames each second |

Not tested: a real Amiga, a 68060, the levels after the first, and the end of a game
with the save of the high scores.

## Game internals

### The program file

The game program is on `Disk.1` at offset `$AA00`, `$3D400` bytes. It has the format of an
Atari ST program: a header of `$1C` bytes (`601A`, length of the text `$3BF68`), the text,
and a relocation table. The table has the offset of the first relocated longword and then
one byte for each next one (the distance, or 1 for a distance of 254 with no entry). It
lists 4324 longwords.

The slave loads the file to `$D200`. The start code of the game (file offset `$43E4`) adds
`$1000` to each listed longword, copies the text to `$1000` and continues there at `$547A`.
Register A5 has the value `$1000` in all game code, and most variables are addressed
relative to A5. The relocation table stays in memory at `$49184` until the game clears its
BSS.

757 entries of the table have bit 31 set. They are in the data behind `$2E3BC` and point
into that data. The slave does not use them.

### Memory layout

| Address | Content |
|---|---|
| `$1000`-`$53C8` | variables, addressed relative to A5, and tables |
| `$53C8`-`$80FC` | kernel: start code, memory lists, tasks, interrupts, with its variables |
| `$80FC`-`$9FDE` | data that does not change |
| `$9FDE`-`$1F2F4` | game module: data header, high scores (`$AACA`), game logic, 3D code |
| `$1F2F4`-`$2B6C4` | data |
| `$2B6C4`-`$2E3BC` | drivers (display, input, sound) |
| `$2E3BC`-`$3CF68` | object data |

The kernel has a memory manager with two lists, one for chip memory and one for other
memory. The original slave skips the memory search of the game (`$5528`), so the game has
chip memory only.

The allocator `$5662` takes memory from the list of expansion memory (`28(a5)`) first. If
that fails, it takes memory from the list of chip memory (`50(a5)`). The allocator `$569E`
takes chip memory only. The drivers for the display and the sound (`$2B6C4`-`$2E3BC`) use
`$569E`. The kernel takes the stacks of the tasks from `$5662`, and the game takes the
data of its objects from there. `$55C2` adds a block of memory to the list of expansion
memory: A0 is the start and D0 is the size. The limits of the block are in `82(a5)` and
`86(a5)`.

The game loads its files into memory from `$5662` (`$B5D6`). The table of the 33 files is
at `694(a5)`, with a use count for each file. The directory on the disk has the sizes: the
30 level files (`LEVEL0`-`4`, `SHIP1`-`5`, `CHIP1`-`5`, `CITY1`-`5`, `FORT1`-`5`,
`MAZE1`-`5`) have 2376 to 6894 bytes, `TITPIC.DAT` has 14446, `DOCK2.DAT` 11682 and
`ENDSEQ.DAT` 18284 bytes. The level map itself is a buffer of 32768 bytes for every level.

### The cycle routine

The main loop of a level is at `$AD3E`. It calls the cycle routine `$AE14` one time for
each frame:

| Address | What it does |
|---|---|
| `$AFD8` | reads the keys (pause, map and others) |
| `$B086` | reads the controls, through the pointer in `1558(a5)` |
| `$AE24` | counts the cycles in `556(a5)` for animations |
| `$B158`, `$B1B6` | make the active area around the player |
| `$BA2E` | timer for new enemies, counts cycles |
| `$1AD12` | moves the particles |
| `$1362A` | logic step: runs the script of each object. Called 1, 2 or 3 times |
| `$C9E0` | draws the frame and shows it |

The VBL interrupt (`$D2B4`) copies the number of frames of the last 50 fields to
`693(a5)`. The cycle routine does 1 logic step if this number is 21 or more, 2 steps from
8 to 20, and 3 steps at 7 or less. The timer for new enemies also reads it: below 9
frames the game makes no new enemies.

The field counter of the game is the longword at `$50BE`. The VBL interrupt adds 1 to it.

### The draw routine

`$C9E0` clears the 3D view (`$121FE`), copies the camera from `2068(a5)`-`2076(a5)`,
draws the ground and the objects, updates the cockpit (`$CC26`), builds the colors
(`$D3F6`) and changes the screen (`$CFF8`). The game has three screen buffers and three
sets of color tables, and it rotates them together.

`$CC26` counts the words `666(a5)`-`686(a5)` down. Each is set to 2 when a part of the
cockpit changes, so that the part is drawn into all three buffers. These counters count
frames, not time. `$D3F6` adds 2 to the color pulse position `680(a5)` and changes the
fade level `2270(a5)` for each frame.

The colors of the 3D view are in seven copper lists at `$128B6`-`$12932`, inside the game
module. The display driver puts jumps to them into its own copper list.

### The ground

The draw routine of the ground (`$1A3EE`) takes the camera point `4940(a5)`, `4944(a5)`
minus and plus 320 as the square to draw. The ground is a grid of cells of 64 units. The
routine transforms each grid point: the depth is 4 times the distance in front of the
camera point, plus 2528 (the eye is 632 units behind the camera point). Three tables set
the limits of the square:

- The table of reciprocals `5010(a5)` has entries for a depth from 516 to 9120.
- The clip tables `$376C` and `$3B6C` are for a projected position of less than 512
  pixels from the middle. A point outside gets a wrong clip code, and the polygon routine
  then jumps to a wrong address.
- The buffers for the grid points (96 bytes for a row, 1536 bytes in all) hold 16 by 16
  points. The square of 320 uses 12 by 12.

The view direction is (-sin, cos) of the camera direction `2074(a5)`.

### The map view

The routine `$C424` shows the map. `$AD24` calls it at the start of a level and after the
key F2. After the key F2, the cycle loop ends and `$AD56` first calls `$D1EA`, which
fades the game picture out in 32 fields. `$C424` then does these steps:

1. It sets the fade target `2170(a5)` to 0 and calls the fade routine `$D05E`. The fade
   routine waits one field, sets the colors for the fade level `2172(a5)`, and moves the
   level 8 units to the target. From 255 to 0 this is 32 fields.
2. It changes the screen buffers (`$CFAE`), sets the target to 255 and fades again.
3. It calls `$1AA32`, which draws the level as 14 by 14 squares of ground. The middle of
   a square goes from -3776 to 3712 in steps of 576, in x and in z. For each square it
   calls `$1AA84`, which draws the ground from the middle minus 320 to the middle plus
   320 with the code of the ground routine, and then `$B086`.
4. It waits in a loop and draws the position of the player, until a key ends the map.
5. It sets the fade target to 0 and fades (`$C576`).

The level map is an array of words, one for each cell of 64 units, with 128 cells in a
row. The pointer at `$10F8` is the cell in the middle of the level. The low 4 bits of a
word are the color of the cell. Color 0 is an empty cell: the game draws nothing for it.
In the first level, 14376 of the 16384 cells are empty.

The draw of one square costs about 8200 instructions, also when the square is empty.

### Self-modifying code

The polygon routine (`$1BD06`) and the line routine (`$1EBB6`) take 12 bytes of
instructions for the color from the table at `$1EAB6` (16 entries of 16 bytes: `and` or
`or` for each of the four bitplanes) and write them into their loops with
`movem.l d5-d6/a7,ADDRESS` or `movem.l a5-a7,ADDRESS`. There are 14 of these instructions.
Both routines use the stack pointer as a data register. The old stack pointer is in
`$1BA3C`.

## How the slave works

### Check of the game version

After the load, the slave adds all longwords of the file and compares the sum with
`LOADSUM`. If the sum is different, the slave applies only the patches of version 1.1.

### Move of the engine block (`_engine`)

The patch at file offset `$4496` (address `$547A`) calls `_engine` when the game has
relocated and moved its text. `_engine` does this:

1. It copies the block `ENG0`-`ENG1` to `ExpMem+$1000`. The records of the interpolation
   are behind it, at `ExpMem+$17000`, and the memory for the game at `ExpMem+$19000`.
2. It reads the relocation table. For each entry that points into the block, it adds the
   distance of the move. If the entry is itself in the block, the slave changes the copy.
   If not, it changes the entry in place. 417 entries are in the block and 112 are outside
   (tables of routines in the variables, and the jump of the kernel to the game module).
3. It does not change entries that point to the copper lists (`COP0`-`COP1`). The display
   hardware cannot read fast memory, so these lists stay in chip memory.
4. It applies the patches to the moved block and sets the trap #1 vector.

After the move, no code and no data of the old block is used, except the copper lists.
The game addresses its other data relative to A5 or with absolute addresses, and these do
not change. No instruction outside the block refers to the block relative to the PC, and
the block refers to nothing outside relative to the PC.

The start of the block is at `$9FDE` and not at the first routine (`$AB50`), because two
instructions in the block take the address of the data header relative to the PC.

### Fast memory for the game (`_fastmem`)

The patch at file offset `$4544` (address `$5528`) is in the search for expansion memory
that version 1.1 skips. It calls `_fastmem` and then skips the rest of the search.
`_fastmem` clears 224 KB at `ExpMem+$19000`, writes the limits to `82(a5)` and `86(a5)`,
and calls `$55C2`, as the search of the game does for a block that it finds. The game then
takes 136 KB from this block in the first level. If the block is full, the allocator of
the game uses chip memory.

The size is from this calculation:

| Use | Size |
|---|---|
| Buffers with a fixed size that the game module allocates (object list 37376, level map 32768, draw buffer 32768, and 6 small ones) | 113680 bytes |
| Stacks and data of the kernel and the drivers, from the measurement | about 11 KB |
| `DOCK2.DAT` | 11682 bytes |
| Level file, `LEVEL0.DAT` in the first level | 2376 bytes |
| Sum, as measured in the first level | 136 KB |

The level file is the only part that changes with the level. The largest level file is
`MAZE4.DAT` with 6894 bytes. The worst case is: the largest level file two times (the old
one and the new one at a change of level) and the end sequence `ENDSEQ.DAT` with 18284
bytes. This is about 166 KB. The block of 224 KB leaves 58 KB for that case.

The block must be smaller than 256 KB. The game keeps the files that it has loaded in
memory if 256 KB or more of expansion memory are free (`cmpi.l #262144,44(a5)` at
`$B664`). With a smaller block it releases a file after use, as it does with version 1.1.

### Patches in the moved block

| Address | Original | Patch | Why |
|---|---|---|---|
| `$12860` | `lea $128B6(pc),a1`, `move.w 2172(a5),d0` | `jsr _copper` | the fade routine must write to the copper lists in chip memory |
| `$AD30` | `move.w #255,2170(a5)` | `jsr _fadein` | no fade of the game picture after the map |
| `$AD54` | `beq.b $AD5C`, `bsr $D1EA` | `jsr _mapkey` | no fade of the game picture before the map |
| `$C486`, `$C576` | `move.w #0,2170(a5)` | `jsr _fade0` | map view without fades |
| `$C494` | `move.w #255,2170(a5)` | `jsr _fade255` | map view without fades |
| `$1AA56` | `bsr $1AA84`, `jsr $B086` | `jsr _mapblock` | do not draw the empty squares of the map |
| `$AE64` | 1 to 3 calls of `$1362A`, then `$C9E0` | `jmp _cycle` | fixed step rate and frames between the steps, 68020 or better |
| 14 addresses from `$1BD1C` to `$1EF74` | `movem.l REGS,ADDRESS` (`48F9`) | `trap #1` (`4E41`) | writes of instructions, 68020 or better |

### Fixed step rate (`_cycle`)

The slave counts time in half lines of the display: the field counter of the game
multiplied by 626, plus two times the beam line (`_clock`). A logic step is 1565 (2.5
fields), a game cycle is 3130. `v_rd` is the average time that a frame takes, and "due
time" is the current time plus `v_rd`: the time at which a frame is visible if the game
starts to draw it now.

`_cycle` runs one time for each game cycle, after the cycle part of the game (controls,
timers, particles):

1. If the logic is more than three cycles behind the due time, or more than one cycle
   ahead (first cycle, pause), the game time restarts. If the first step is not due, it
   waits.
2. It does the first logic step.
3. In a loop: when the second step is due, it does the second step. When the second step
   is done, one frame is drawn, and the first step of the next cycle is due, the loop
   ends. If not, it draws a frame.
4. If the current time is a step or more behind the game time, it does a third step.

A logic step runs when its game time is before the due time. So a step can run early, by
the time of one frame at most, and a frame never has to wait for a step.

The first frame of a game cycle changes the color pulse `680(a5)` and the fade
`2270(a5)`. For the other frames the slave saves and restores these values, so that
they keep the speed of the A500.

### Frames between the logic steps (`_dostep`, `_drawframe`)

After each logic step, `_dostep` writes a record: the game time of the step, six values
of the camera, and for each object in the list `510(a5)` its address and six values.

| Values | Where |
|---|---|
| camera: x, height, z, direction | `2068(a5)`, `2070(a5)`, `2072(a5)`, `2074(a5)` |
| point in front of the player: x, z | `4948(a5)`, `4950(a5)` |
| object: x, height, z | `8`, `12`, `16` of the object |
| object: three angles | `38`, `40`, `42` of the object |

The slave keeps the last three records. They are in `ExpMem` behind the moved block.

`_drawframe` takes the due time minus one logic step as the time to show. This time is
between the two newest records or between the two oldest. It calculates the position
between the two records as a fraction of 256, and for each value writes
`older + (newer - older) * fraction / 256`. An angle goes the short way round. A position
that changes by 512 or more is not divided. An object must be in both records, and in the
newest record too, or it stays as it is. Then `_drawframe` calls the draw routine, measures
its time for `v_rd`, and writes all real values back.

### View distance of the ground (`_window`)

Four patches replace the constants 320 in `$1A40E`-`$1A486` (`subi.w #320,d0`,
`addi.w #320,d1`, two times) with `sub.w` and `add.w` of four words in unused low memory
(`$3F0`-`$3F7`). `_window` sets these words before each frame: `VIEW` minus and plus the
move of the square in x, and the same in z. The move is `SHIFT` (256) multiplied by the
view direction, from the sine routine of the game (`$1883A`). `_window` then limits the
move in x and the move in z to `VIEW` - 320, which is 128 units.

The limit makes sure that the square of the slave always contains the square of the game.
Without it, the near edge moves away from the craft and the ground has a gap at the bottom
of the picture. `SHIFT` is larger than the limit so that the move is at the limit in more
view directions. With a `SHIFT` of 128, a corner behind the camera gets a depth of 506 at
45 degrees, which is below the smallest depth of the game.

With these values, the smallest depth of a grid point is 718 (the same as in the game)
and the largest is 5786, and each point projects to 370 pixels or less from the middle,
for every view direction. The game has 263 pixels.

### The map view (`_fade0`, `_fade255`, `_mapblock`)

`_fade0` and `_fade255` replace the instruction that sets the fade target. They set the
target and also the fade level `2172(a5)` to the same value. The call of the fade routine
of the game stays. It then waits one field, sets the colors one time and returns.

`_mapkey` replaces the test of the map key behind the cycle loop. `$D1EA` sets the fade
target to 0 and waits until the interrupt has moved the fade level to 0, which is 32
fields. The interrupt writes the colors only in a field in which it moves the level. So
`_mapkey` sets the level to 8, one step before the target, before it calls `$D1EA`, and
sets a flag. `_fadein` replaces the instruction that sets the fade target to 255 at the
start of the cycle loop. If the flag is set, it also sets the level to 247. At the start of a level the flag is
not set, and the game picture fades in as before.

`_mapblock` replaces the draw of one square of the map. It calculates the first cell as
the game does: the middle minus 320, limited to -4095, divided by 64. It reads 13 by 13
cells of the level map from there. The game reads 12 columns and 11 rows at most. If one
cell has a color, `_mapblock` calls `$1AA84`. In both cases it calls `$B086`, as the game
does after each square. In the first level 110 of the 196 squares have ground.

### Writes of instructions (`_smc`)

In fast memory the instruction cache can hold the old instructions of a loop that the
game has changed. The trap handler `_smc` reads the register mask and the address behind
the `trap #1`, compares the registers with the instructions at the address, and returns
if they are equal. If not, it writes the three longwords and removes them from the cache:
with the `CI` bit of the CACR on a 68020 or 68030, with two `cpushl bc` on a 68040 or
68060. The handler runs in supervisor mode, so it needs no user stack.

An earlier version used `cinvl ic`. With copyback cache on a 68040 or 68060, the new
instructions can still be in the data cache and not in memory. The instruction cache
then reads the old instructions from memory again. `cpushl bc` writes the data cache
line to memory and then clears both caches. Nobody has tested this on a 68040 or 68060.

### High scores

The high score table is in the block. `_loadhi` and `_savehi` add the distance of the
move to its address (`_hiscore`).

## Measurements

All numbers are from FS-UAE with cycle-exact CPU and memory timing, in the first level.
The frame rate is the number that the game itself counts in `693(a5)`. The first number
is at the start of the level, the second after 600 fields of movement. The times are from
instruction traces of 60 or 100 fields.

| Machine | Slave | Frames each second | Time of one frame |
|---|---|---|---|
| A500, 68000, 512 KB chip and 1.5 MB slow memory | 1.1 | 10 | 4.6 fields |
| A500, 68000 | 2.0 | 11, 9 | not measured |
| 68020 at 14 MHz, 8 MB fast memory | 1.1 | 10 | not measured |
| 68020 at 14 MHz, 8 MB fast memory | 2.0 | 27, 24 | not measured |
| ECS, 68020 at 33 MHz, 8 MB fast memory | 1.1 | 10 | not measured |
| ECS, 68020 at 33 MHz, 8 MB fast memory | 2.0 | 43, 29 to 44 | not measured |

The rows of version 2.0 on the A500 and on the 68020 at 14 MHz are from the build before
the larger ground square. The A500 does not get the larger square. In that build the
68030 at 50 MHz with MMU gave 50 and 35 to 48.

In a trace of 100 fields on the 68020 at 33 MHz, before the larger ground square, the
game did 20 cycle parts and 40 logic steps, as the original does on the A500, and drew
55 frames. The slave and
WHDLoad together used 4.6% of the time (interpolation, clock, trap handler).

Steps on the way, on the 68020 at 33 MHz:

| Build | Frames each second | Time of one frame |
|---|---|---|
| engine in fast memory, timing of the game | 26 to 30, game too fast | not measured |
| fixed step rate, one frame for each logic step, cache off | 20 | 1.93 fields |
| the same, instruction cache on | 20 | 1.68 fields |
| frames between the logic steps | 34, 26 to 28 | 1.67 fields |
| ground square 448, moved 128 | 29, 20 to 27 | not measured |
| fast memory for the data of the game | 43, 29 to 44 | not measured |

With the chip memory timing of the emulator switched off (not a real machine), version
1.1 gave 43 to 50 frames each second.

A logic step takes 0.17 fields on the A500 and 0.07 fields on the 68020 at 33 MHz.

The map view, from profiles of 100 fields:

| Slave | Machine | Squares drawn | Squares each field | Time of the draw |
|---|---|---|---|---|
| version 1.1 | A500, and 68020 at 33 MHz | 196 | 1.1 | about 172 fields (3.4 s) |
| version 2.0, all squares | 68020 at 33 MHz | 196 | 3.6 | 55 fields (1.1 s) |
| version 2.0, no empty squares | 68020 at 33 MHz | 110 | 3.0 | about 37 fields (0.7 s) |
| version 2.0, no empty squares, fast memory for the data | 68020 at 33 MHz | 110 | 6.5 | 17 fields (0.34 s) |

The times of version 1.1 and of the row without fast memory for the data are calculated from the squares each field,
because the profile did not hold the complete draw. The fades of the original game add 64
fields (1.3 s) before the draw: 2 fades of 32 fields, from the code. Only the last 28
fields of them were seen in a profile. A third fade of 32 fields is before them after the
key F2. A profile showed 22 fields of it.

In a trace of 100 fields of the final build on the 68020 at 33 MHz, the game did 40 logic
steps and drew 88 frames.

## Files

| Path | Content |
|---|---|
| `src/Simulcra.asm` | source of the slave |
| `src/.date` | date in the version text |
| `game.conf` | build configuration for `tools/build` |

## Credits

The original slave is by Graham/Oxyron and Wepl. Its install package, with the ReadMe and
the history, is at <https://www.whdload.de/games/Simulcra.html>.
