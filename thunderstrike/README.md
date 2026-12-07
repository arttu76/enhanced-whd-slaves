# Thunderstrike: enhanced WHDLoad slave

This project extends the WHDLoad slave of Dark Angel and StingRay (slave version 1.1) for
Millennium's Thunderstrike (1990). The slave is version 1.1, the same as the
slave it is based on.

The enhancement has these parts:

- The game program runs from fast memory.
- The game draws the 3D window in a buffer in fast memory, and with the CPU only.
- The game world runs at one fixed pace on every fast machine: the pace of the original
  slave on an accelerated Amiga.
- The slave draws as many frames as the machine can. Each frame shows the camera and
  the objects between two steps of the game world.
- The frame interrupt of the game runs one time for each field, also on a fast CPU.

No tooltype is necessary. The enhancement is always on. The option of the original slave
(ButtonWait) works as before.

Paths in this file are relative to the `thunderstrike/` directory. The exceptions are
`tools/setup`, `tools/build`, `toolchain/` and `dist/`, which are at the repository root.
Addresses are addresses of the game program when it is in chip memory at `$400`, as with
the original slave. A field is one screen refresh, 1/50 second.

## What the slave changes

The base for the comparison is version 1.1 of the original slave.

### The game program in fast memory

The original slave loads the game program to chip memory at `$400`. An accelerator card
reads chip memory slowly. In the emulator, a 68020 at 33 MHz and one at 100 MHz draw the
same 8.5 frames each second.

The enhanced slave copies the program to fast memory and relocates it there. The copper
lists and the sound samples of the program stay in use in chip memory, because the
chipset reads chip memory only. This part is active on a 68020 or better when WHDLoad
has memory for it.

### The 3D window in fast memory, without the blitter

The game fills plain polygons with the blitter and waits for each blit. It fills
dithered polygons with the CPU, directly on the screen in chip memory.

With the enhanced slave the main loop of the game draws the 3D window in a buffer in
fast memory. All polygons are filled with the CPU. When a frame is complete, the slave
copies the window to the screen. The stack of the game is in fast memory too.

### Fixed step rate

The main loop of the game does one step of the game world and then draws one frame. So
the step rate follows the frame rate. On an Amiga 500 the opening scene has 5.5 steps
each second. With the original slave a 68020 has 8.3 to 8.8, so the game is 1.5 times
as fast there.

The enhanced slave does a step of the game world each 6 fields, which is 8.33 steps each
second. All speeds of the game depend on the step rate: the turn of the craft, the delay
of the camera, the blink of the messages. So the game plays as with the original slave
on an accelerated Amiga, which is 1.5 times as fast as on an Amiga 500. A test with the
pace of an Amiga 500 (9 fields for one step) felt too slow in play on a real Amiga.

A fast machine keeps this speed also when a frame takes longer than a step. It then does
steps without a drawn frame, 3 in a row at most, so the step rate stays the same and
only the frame rate goes down.

A 68000, or a machine without fast memory, does one step for each frame when it draws
slower than the step rate, as the original game does. So an Amiga 500 runs as before.

The step takes the same time on PAL and on NTSC.

### The craft selection screen

The craft selection screen moves and turns its objects by a fixed amount in each pass. An
Amiga 500 does about 10 passes each second there. With the original slave a 68020 at
33 MHz does about 19, and with the program in fast memory it would do about 50. The
enhanced slave gives a pass 3 fields at least, which is 16.7 passes each second.

### Frames between the steps

Between two steps the machine draws more frames. Each frame shows the camera and the
objects at a position between the last two steps, so the movement is smooth. The frame
rate is free: the machine draws as many frames as it can.

The machine starts the next frame at once after a screen swap. It does not wait for the
next field, as the game does. The display changes screens only between two fields. So a
frame that takes 1.5 fields is on the display for one field or for two fields, by turns.
Each frame shows the game world at the time of the field in which the display first
shows that frame.

A shot starts at the craft that fired it.

### The frame interrupt

The game counts fields and plays its sound in an interrupt that the copper list starts.
On a fast CPU the interrupt handler can start a second time in the same field. Then the
sound routine runs too often. The enhanced slave ends the handler when the chipset shows
no interrupt request.

## Install

You need the game installed with the original install package from
<https://www.whdload.de/games/Thunderstrike.html>.

1. Make a copy of `Thunderstrike.slave` in the drawer of the installed game.
2. Copy `dist/Thunderstrike.slave` into the drawer, with the same name.
3. Start the game as before.

## Supported game versions

The slave accepts the same disk image as version 1.1: the game program of `$26800` bytes
at offset `$2C00` of `Disk.1` must have the CRC16 `$F77A` (SPS release 406). The slave
stops with a "wrong version" message for a different program.

The tested disk is an IPF image with the SHA-256
`57c54218f358eaf8b62ea525ab195cd7209237a1bbdc13d5c0c670a9a3bcc141`.

## Limits

- The gain needs a 68020 or better and fast memory. On a 68000 the slave keeps the
  program in chip memory and uses the blitter, as version 1.1 does. Only the fixed game
  speed and the frame interrupt repair are active there. An Amiga 500 is slower than the
  step rate, so it runs as before.
- The slave asks WHDLoad for 200 KB of expansion memory. If WHDLoad has none, the game
  runs from chip memory. The same applies if the memory is not real fast memory: below
  `$200000`, or from `$C00000` to `$DFFFFF` (slow memory, which is on the chip memory
  bus).
- A fast machine that is more than 4 steps late does not catch up. It continues from
  the current time, so the game is slower there. This is also what happens after a
  pause or another screen.
- The game reads the mouse only in a step, 8.33 times each second.
- A frame shows the world up to 6 fields (0.12 second) behind the newest step. A test
  version that continued the last movement in place of this had no delay, but on a real
  Amiga the steering and the height jumped at each step, because the mouse changes them
  directly.
- The slave interpolates the position, the height and the heading of the camera, and
  the position and the three angles of each object. Other animation changes only with
  each step: for example the frames of an explosion and the instruments.
- A turn of more than 48 of 256 heading units in one step is not interpolated, because
  its direction is not clear. Such a turn moves in one step, as in the original.
- The step rate is 1.5 times that of an Amiga 500 in the opening scene of a round. It
  does not go down in a scene with more objects, as it does on an Amiga 500.
- The headings of the game have 256 steps for a full turn. A slow turn of the camera
  still moves in these steps.
- The craft selection screen and the menus draw directly to the screen, as in the
  original. The craft selection screen runs at 16.7 passes each second on a fast
  machine, against about 10 on an Amiga 500.
- On NTSC the music and the sound of the game run from the frame interrupt 60 times each
  second, as with the original slave. The slave corrects only the step rate.
- A new enemy, pod or explosion shows at its first position for one step and moves from
  the next step on.
- The time from a mouse movement to the first frame that shows a result is 6.6 fields
  on average and 10 fields at most (68020 at 33 MHz, in the emulator). That frame shows
  only the start of the movement. The complete movement of that step shows 6 fields
  later. With the original slave on an accelerated Amiga the complete movement shows
  after 6 to 12 fields. That value is calculated from its pass time of 6 fields, not
  measured.
- On a 68020 at 33 MHz a frame takes about 1.5 fields. Frames then stay on the display
  for one field and for two fields by turns. The test build `FIELDWAIT` shows each frame
  for two fields (25 frames each second).
- The copy of the draw buffer to chip memory takes about 12% of the frame time in the
  emulator. A test build that does not copy lines of one color again (`ROWS`) was
  correct, but not faster in the emulator.
- The game has no recorded demo. The main menu stayed on the screen for 85 seconds
  with no input.

## Build

```sh
tools/setup              # run once
tools/build thunderstrike
```

The result is `dist/Thunderstrike.slave`.

### What the builder must supply

Nothing. The slave contains no game data. To run the slave you need the installed game.

### Test builds

`DEFINES="..." OUT=file tools/build thunderstrike` makes a test build.

| Define | Effect |
|---|---|
| `-DFRAMECOUNT` | The slave writes the number of drawn frames to the long word at `$f8` and the number of fields to the long word at `$fc` |
| `-DNOFAST` | The program stays in chip memory |
| `-DNOBUF` | No draw buffer: the game draws on the screen |
| `-DNOSTACK` | The stack stays in chip memory |
| `-DNOCPUFILL` | Plain polygons use the blitter. Use it together with `-DNOBUF` |
| `-DNOSTEP` | No fixed step rate: one step for each frame |
| `-DSTEP=9` | The number of fields for one step of the game world. The default is 6. With 9 the game runs at the pace of an Amiga 500 |
| `-DDIFFTEST` | With `-DFRAMECOUNT`: the slave records which words of the program (`$1300` to `$13000`) the drawing part of the main loop changes, as a bit map at `$3A000` in chip memory |
| `-DPODTEST=65` | Each step makes object 2 a pod (kind 65, a shield pod) in front of the player. Use it to see the name of a pod in the view |
| `-DENDTEST=40` | The end of the round starts after 40 steps, without a completed round |
| `-DBLENDLOG=$3a000` | With `-DENDTEST`: for each frame of the end of the round the slave writes 8 bytes at this chip memory address: field, z of the player, roll of the player craft, the counter `$3E00`. The long word at `$f4` has the number of frames, 1024 at most |
| `-DJUMP=$400` | The largest move in one step that the slave still interpolates. The default is `$1000` |
| `-DTAPE` | Input from the step number, the same in each run: steering, height, thrust and fire |
| `-DFREEZE=600` | The game stops before step 601 with the interrupts off, and the long word at `$f0` is "FROZ". A debugger can then read the state after 600 steps |
| `-DNOBLEND` | Each frame shows the state of the last step. The code has the same length as the release |
| `-DALLSTEP` | A step in each pass, as in the original game |
| `-DSKIPTEST` | A drawn frame only for each 4th step. Use it with `-DALLSTEP` |
| `-DDIETEST=300` | The player dies after 300 steps |
| `-DFIELDWAIT` | The main loop waits for the next field after each screen swap, as the game does |
| `-DNOSTEPWAIT` | No wait for the last screen swap before a step |
| `-DNOFLIPWAIT` | No wait for the last screen swap at all. A control for `FLIPTEST` |
| `-DFLIPTEST` | With `-DFRAMECOUNT`: in each field the frame interrupt makes a sum of each 8th line of the 3D window of the visible screen, after the copper lists changed, and again one field later. `$e0` has the number of fields compared and `$e4` the number with a different sum |
| `-DPACELOG` | With `-DFRAMECOUNT`: was each frame shown in the field for which it was drawn? `$e0` yes, `$e4` shown later, `$e8` shown sooner |
| `-DPIXTEST` | With `-DFRAMECOUNT -DNOBLEND`: is the 3D window of each frame without a step equal to that of the frame of the step? `$e0` frames compared, `$e4` different. The two windows of the first difference are at `$28000` and `$30000` |
| `-DIDTEST=300` | With `-DFRAMECOUNT`: a log at `$3A000` of each new object, and of each object that is not new and moved more than 300 units in a step or whose timer went up. 12 bytes for each entry, the number is at `$f4` |
| `-DLATLOG` | With `-DFRAMECOUNT`: the time from a change of the mouse x to the field that shows the first frame of the step that read it. `$e0` number, `$e4` sum, `$e8` longest, in units of 1/6 field |
| `-DCLIPTEST=1` | With `-DFRAMECOUNT`: the longest edge of the polygons that go to the clip routine `$9A1C`. `$e0` polygons, `$e4` polygons with an edge of more than 32767, `$d8` longest x difference, `$dc` longest y difference. With the value 2 each frame has a random position and heading of the camera |
| `-DILLFILL` | The code and the variables of the chip memory copy of the program are filled with ILLEGAL (`$400` to `$13000`, without the copper lists) |
| `-DNOCOPY` | The draw buffer is not copied to the screen. The window stays empty. Use it to measure the time of the copy |
| `-DROWS` | The copy of the draw buffer does not copy a line of a bitplane that has only 0 bits or only 1 bits when the screen has the same |
| `-DROWTEST` | With `-DROWS -DFRAMECOUNT`: `$e0` lines not copied, `$e4` lines where the screen was different |
| `-DDIFFSTEP` | With `-DDIFFTEST`: record the passes with a step in place of the passes without a step |
| `-DSLOWDRAW=8` | Each frame takes 8 fields more. With `-DFRAMECOUNT` the long word at `$ec` has the time that the catch-up dropped, in units of 1/6 field |

## Test

Copy the slave to an installed game and start it with WHDLoad, on a real Amiga or in an
emulator. The tests in the table were made in the FS-UAE emulator with the A500 chipset.

| Test | Machine | Result |
|---|---|---|
| Start, title, presenter screens, main menu, craft screen, start of a round | A500 68000 with 1 MB slow memory. 68020 at 33 MHz and at 100 MHz with 8 MB fast memory | no fault seen |
| Frame rate and step rate in the opening scene | the same machines | see Measurements |
| Random joystick, mouse and fire input, 100 rounds of input | 68020 at 33 MHz | no fault, see Measurements |
| Map (F4) and pause (F10) in a round | 68020 at 33 MHz | the map and the statistics show, the round continues after a key |
| The round text in the 3D window, 6 screenshots in consecutive fields | 68020 at 33 MHz | complete in each one. Without the text patches it was in 1 of 6 |
| The name of a pod in the 3D window (test build `PODTEST`), 8 screenshots in consecutive fields | 68020 at 33 MHz | complete in each one |
| The end of a round (test builds `ENDTEST` and `BLENDLOG`), 1000 frames | 68020 at 33 MHz | the player position and the roll of the craft change in each frame. With `-DJUMP=$400` they changed only once for each step, from the moment the craft flew at full speed |
| Game state after 600 and after 2500 steps with the input of `TAPE` (test build `FREEZE`): the release logic, `NOBLEND` and `ALLSTEP` compared, program `$400` to `$26C00` and work memory `$42000` to `$68000` | 68020 at 33 MHz | equal, except the work data of the drawing part, the screen pointers, the interrupt counters and the state of the sound channels. Two runs of one build differ only in the interrupt counters. Before the view lists were made again before each step (see `LoopTop`), the statistics at `$B5D0` and `$B5D4` were different |
| The same after 600 steps: `ALLSTEP` with and without `SKIPTEST` | 68020 at 33 MHz | equal, with the same exceptions |
| Slow frames (test build `SLOWDRAW` with 4, 8 and 14 fields) | 68020 at 33 MHz | 8.4, 5.0 and 3.1 frames each second, and 8.1 to 8.7 steps each second in each case. No time dropped in a round |
| NTSC | 68020 at 33 MHz | 30 frames and 8.3 steps each second |
| Craft selection screen, passes each second | A500, 68020 at 33 MHz | A500 8.6 to 11.8 with both slaves. 68020: version 1.1 has 17 to 22, the enhanced slave 16 to 17 |
| 68020 with 1 MB slow memory and no fast memory | 68020 at 33 MHz | the program stays in chip memory, 8.3 frames and steps each second |
| Random joystick, mouse and fire input, 60 rounds of input, after the catch-up change | 68020 at 33 MHz | no fault |
| The same state comparison with a player death (`DIETEST=300`, state after 310 steps) and with the end of a round (`ENDTEST=300`, state after 360 steps), after the changes of version 04.12.2026 | 68020 at 33 MHz | equal, with the same exceptions |
| Pixel comparison (test build `PIXTEST`): 693 frames with no input, 1172 frames with the input of `TAPE` | 68020 at 33 MHz | each frame without a step is equal to the frame of its step. Before the pass counter was set back for these frames (see `PreRender`), one dot of the scanner had a different color in each of them |
| Writes to the visible screen (test build `FLIPTEST`), 4000 fields in a round | 68020 at 100 MHz | 1 field with a different 3D window, at the start of the round. The control build `NOFLIPWAIT` had 529. The build `NOSTEPWAIT` had 1 |
| Frame shown in the field for which it was drawn (test build `PACELOG`) | 68020 at 33 MHz and at 100 MHz, PAL. 68020 at 33 MHz, NTSC | 992 of 997, 1144 of 1176, 617 of 619 |
| New objects (test build `IDTEST=300`), 60 rounds of random input | 68020 at 33 MHz | 110 new objects recorded, 85 of them shots with a parent. No object that was not recorded as new moved more than 300 units in a step |
| Longest polygon edge at the clip routine `$9A1C` (test build `CLIPTEST`), 184000 polygons in play and 8000 with random camera positions | 68020 at 33 MHz | 2145 in x and 236 in y. The routine works to 32767, so its 16-bit arithmetic cannot overflow |
| Chip memory copy of the program filled with ILLEGAL (test build `ILLFILL`): menus, a round, random input | 68020 at 33 MHz | no fault, the main menu is equal to that of the release |
| Instructions of the program after 2500 steps, compared with the program on the disk | 68020 at 33 MHz | all executed instructions are equal, except at the patches of the slave. The game has no self-modifying code in the main loop |
| 68030, 68040 and 68060 with 8 MB fast memory: a round, then 20 rounds of random input | emulator default speed | no fault. 13.9, 33.3 and 33.3 frames each second, 8.3 steps each second |
| Row copy (test builds `ROWS` and `ROWTEST`), 40 rounds of random input with map and pause | 68020 at 33 MHz | 657504 lines not copied, 0 of them different on the screen. 33.1 to 33.3 frames each second with and without `ROWS` |
| Main menu with no input for 85 seconds | 68020 at 33 MHz | the menu stays. The game has no demo |
| Test build `DIFFTEST`, 300 fields in the opening scene | 68020 at 33 MHz | changed: scratch tables, values of the interrupt, and the counters `$A450`, `$AB9C`, `$AB9E` |
| Chip memory copy and fast memory copy of the sound samples compared after play | 68020 at 33 MHz | equal |
| Sprite and bitplane pointers in the copper lists | 68020 at 33 MHz | all in chip memory |

A person also played the slave on a real accelerated Amiga and judged the frame rate,
the controls and the step rate. The step of 6 fields is the result of that test. The
name of a pod that the game made itself and the end of a completed round were correct
there. No measurements were made there.

A person played the version of 04.12.2026 (frame pacing from the screen swap, new
objects) on an Amiga 600 with a Furia accelerator. The movement looked smooth. No
measurements were made there.

Not tested: a real 68030 or better (the emulator does not show cache faults), an ECS or
AGA chipset, a complete game through all arenas, the sound by ear in the emulator (it
ran without sound output), and WHDLoad without expansion memory.

## Game internals

### The program file

The game program is at offset `$2C00` of the disk, `$26800` bytes. It has the format of
an Atari ST program: a 28-byte header (`$601A`, text size `$25AEE`), the text, and then
a relocation table. The table has the offset of the first relocated long word and then
one byte for each next one. The byte is the distance to the next long word. The value 1
means 254 bytes and no long word. The value 0 ends the table. The table has 1962
entries.

The program starts with its own relocation code (`$41C` to `$452`), which uses this
table, and then continues at `$7AA`.

15 of the relocated long words are not addresses. They are copper instructions that set
the low word of COP1LC (`$0082xxxx`). The copper lists of the game are chained in this
way, so the lists must be below `$10000`.

### Memory layout

| Address | Content |
|---|---|
| `$400` to `$41C` | program header |
| `$456` to `$732` | copper lists. The game changes colors and bitplane pointers in them |
| `$732` to about `$13000` | code, with tables and variables between the routines (about 34 KB of code) |
| `$12A10` to `$12FFC` | sound routine |
| `$13000` to `$25E4A` | sound data and samples |
| `$41000` | top of the stack |
| `$42000` to `$60000` | work memory and tables |
| `$60000` to `$64000` | polygon work memory and draw lists |
| `$64000` to `$68000` | map, 64 x 64 cells with 4 bytes each |
| `$68000`, `$74000` | the two screens, 4 bitplanes of 8000 bytes each |

### Interrupts

The copper list ends with a write of `$8001` to INTREQ at line 249. This starts the
level 1 handler at `$A276`. The handler counts fields in `$A444` to `$A446` and in the
word at `$A370`, calls the sound routine `$12A10`, and clears the request at `$A338`.
`$273A` waits for the next count of `$A445`.

### The main loop

The main loop is at `$1D66` to `$1FB2`. One pass does this:

| Address | Action |
|---|---|
| `$1D66` to `$1DD0` | input and keys |
| `$1DE2` | clear the 3D window (`$25D4`, blitter, color 15) |
| `$1DE6` to `$1ED0` | the step of the game world: player, objects, shots |
| `$1ED4` to `$1EDC` | view values and the list of visible objects (`$9286`, `$92B6`, `$9380`) |
| `$1EE0` to `$1EF4` | ground and objects to polygons (`$8066`, `$8150`, `$820C`, `$8528`, `$9982`, `$99C0`) |
| `$1EF8` | draw the polygon list (`$E146`) |
| `$1EFE` to `$1F84` | instruments and overlays. Two calls run only when the low 4 bits of the pass counter `$3DFA` are 0 |
| `$1F8A` | swap the screens and wait for the next field (`$2778`) |
| `$1FAC` | count the pass in `$3DFA` |

The game has no clock in this loop. The step rate is the number of passes each second.

### Camera and objects

| Address | Content |
|---|---|
| `$538A`, `$538C` | position of the player, x and z. A map cell is 1024 units, and the 16-bit value wraps at the map border |
| `$5374` | heading of the camera, an angle in the low byte (256 for a full turn) |
| `$537E` | height of the camera |
| `$6FD8` to `$6FE0` | map cell and position in the cell. `$5268` calculates them from the position |
| `$9284` | number of object slots (24) |
| `$E99A` | objects, 64 bytes each. Offset 0 x, 2 height, 4 z, 18, 20 and 22 angles (20 is the heading), 30 kind (0 = free). 12 to 16 are the view coordinates, calculated by `$92B6`. Object 0 is the player |

### Drawing

The 3D window is 256 x 128 pixels. It starts 644 bytes after the start of a bitplane.
`$3DDA` is the visible screen and `$3DDE` the hidden screen. `$3DE6` is the address of
the window on the hidden screen. The draw routines of the main loop take it from there.
The swap routine `$2746` exchanges the screens and sets `$3DE6`.

`$E146` reads the polygon list at `$60264`. A table (`$2EEE`) gives a fill type for the
color of each polygon:

- Types 0 to 15 are the 16 plain colors. The game draws the outline in a buffer at
  `$61DBC`, fills it with the blitter, and copies it to each bitplane with the blitter
  (`$E196`, routines from `$10D0E`).
- The higher types are dither patterns. The scan line routine `$DD18` calculates the
  left and the right edge of each line and calls a span routine (table at `$E01C`). The
  span routine gets the left x in D0, the right x in D1 and the line address in A5.

The menus and the craft screen also draw text and pictures in the window with routines
that use `$3DDA` and `$3DDE`.

Four text routines print in the window of both screens at fixed addresses
(`lea $68284,a2` and `lea $74284,a2` at `$C970`, `$C99A`, `$CA5E`, `$CA8A`, `$CB84`,
`$CB92`, `$CC3E` and `$CC4C`). The main loop prints the round text with them in each
pass, after the polygons.

### Steering

`$4CE0` reads the mouse position `$A434`, which the frame interrupt keeps in a fixed
range. The distance from the center, less a dead zone, times the turn value of the craft
(`$53A4`) is the turn for this step. `$4D34` adds it to the heading of the craft
(`$5396`). The camera heading `$5374` follows the craft heading with a delay
(`$4E56`). At the end of a round `$4AE8` adds 1024 to the turn value `$53A8` in each
step, so the craft spins faster and faster.

### Counters in the drawing part

The part of the main loop that draws also counts. `$A530` shows the messages: it adds 1
to the blink phase `$A450` and takes 1 from each of the 12 message timers at `$A452` in
each pass. A message blinks with the phase, and one message starts a sound effect.
`$ABA0` moves two bar gauges one unit in each pass (`$AB9C`, `$AB9E`). `$AFE6` and
`$A9E4` have the counters `$AFE4` and `$A9E2`. The sound effect routine is `$12924`.

### Sound

The sound routine starts a sample at `$12F2E`: it writes the length and then the sample
address to the audio channel registers. It calculates the address relative to the
program counter. The samples are fixed data.

## How the slave works

### Check of the game version

As in version 1.1: CRC16 of the loaded program.

### Program in fast memory (`Patch`)

On a 68020 or better with expansion memory that is real fast memory, the slave copies the program from `$400` to
the start of the expansion memory. Then it relocates the copy with the table of the
program. A long word below `$800000` is an address and gets the address of the copy. A
higher value is a copper instruction and gets the chip memory address. The slave then
starts the program behind its own relocation code. All patches of version 1.1 apply to
the copy. The blitter wait patches search the copy.

### Copper lists (`SetCop`, `CopSync`, `CopCopy`)

The game writes colors and bitplane pointers to the copper lists in the copy, with
address modes that the slave cannot redirect. So the lists in the copy are the master.
The frame interrupt copies them (`$456` to `$732`) to chip memory in each field.
`SetCop` gives the copper the chip memory address of a list.

### Sound samples (`AudPtr`)

The patch at `$12F2E` gives the audio channel the address of the sample in the chip
memory copy of the program.

### Frame interrupt (`CopSync`)

The patch at `$A27A` reads INTREQR. If neither the copper request nor the software
request is set, it restores the registers and returns from the interrupt. If the copper
request is set, it counts a field for the slave.

The slave counts time in units. `FieldRate` measures the highest line of the beam in a
field before the game starts. A PAL field (312 lines) is 6 units and an NTSC field (262
lines) is 5 units. A step is 36 units on both.

### Fixed step rate (`LoopTop`, `CountStep`, `Every16`)

`LoopTop` is at the top of the main loop. It does a step when 6 fields have passed since
the last step. Then the pass continues as in the original. If no step is due, it clears
the window and continues at `$1ED4`, the part that draws.

With the draw buffer, the time that `LoopTop` compares is not the current time. It is
the time at which the display will show the frame of this pass (`ShowTime`, see below).
So the step is done in the pass whose frame is the first one on the display after the
step is due.

Without catch-up (a 68000, or no fast memory): if the last pass took 6 fields or more,
the machine is slower than the step rate. Then each pass does a step and the frame shows
the new state, as in the original.

With catch-up: each step is due 6 fields after the step before, also when the machine is
late. After the step, `PreRender` looks at the time. If the next step is due already,
the pass draws no frame: `PolyGate` (patch at `$1EE0`) goes past the polygons to the
instruments at `$1EFE`, and `PostRender` does no screen swap. The view lists and the
instruments still run, because the game logic reads their results. At most 3 passes in a
row draw no frame. A machine that is 4 steps late or more continues from the current
time.

Before each step `LoopTop` calls the view routines `$9286` and `$92B6` and the count of
the visible enemies `$AE90` again, if the last frame showed a state between two steps.
The step reads the number of enemies in view (`$AFE2`) for the danger gauge and for the
statistics of the round. Without this call that number came from a camera between two
steps.

### Craft selection screen (`SwapPace`)

The patch at `$2790` replaces the routine that swaps the screens and waits for a field.
It then waits until 3 fields have passed since its last call.

`CountStep` counts `$3DFA` only in a pass with a step. `Every16` lets the two calls for
each 16th pass run only in a pass with a step.

### Frames between the steps (`PreRender`, `PostRender`, `Snap`, `Blend`)

After a step `PreRender` stores the camera values and the position, the three angles and
the kind of each object (`Snap`). The state of the step before stays in a second buffer.

For each frame `Blend` writes values between the two states to the game, in proportion
to the time from the last step to the field that shows the frame. Positions wrap at 16 bits and angles at 8 bits. An
object whose kind changed, or that moved more than 4 map cells (`JUMP`, 4096 units), is
not interpolated. The same applies to an angle that changed by more than 48 units.

At the end of a round the craft flies 1089 units in each step. A limit of one map cell
was too low for that: the ground and the roll of the craft then moved only once for each
step.

`Blend` then calls `$5268` for the map cell values. `PostRender` writes the newest
state back after the frame.

After a pause of 12 fields or more the old state is set to the new state.

### Frame pacing (`PostRender`, `WaitFlip`, `TNow`, `ShowTime`)

The game swaps the screens in the copper lists, and the frame interrupt at line 249
copies the lists to chip memory. So a swap shows from the next field on. The game then
waits for that interrupt before it draws on the other screen (`$273A`).

With the draw buffer `PostRender` calls only the swap (`$2746`) and stores the time.
The next pass draws in the buffer, so it can start at once. `WaitFlip` waits until the
frame interrupt has taken the last swap. The slave calls it before each write to the
hidden screen: in the copy of the buffer (`BufCopy`), in `Flush`, and before a step of
the game world, because a step can open the map or another screen.

`TNow` gives the time in display lines: the frame interrupt adds the lines of a field
to a counter, and the beam position gives the lines since the interrupt. The slave
measures the time from the start of the drawing to the swap, and keeps the mean of the
last value and the value before (`_dur`). `ShowTime` adds this time to the current
position in the field. The result is the field interrupt after which the display shows
the frame. `Blend` uses that time, limited to the range of one step.

### New objects (`BornShot`, `BornFire`, `BornNew`, `BornBang`, `Births`)

The game makes a new object in a free slot at five places: the shot of the player
(`$531C`), the shot of another object (`$584E`, `$58F0`), a new enemy or pod (`$6F46`)
and the explosions when the player dies (`$4B96`). A patch at each place records the
slot, and for a shot the slot of the object that fired it.

After the step `Births` sets the old state of each new object. A shot gets the old
position of the object that fired it, so in the frames it leaves the craft where the
frame shows the craft. Other new objects get their new position as the old one. Without
this an object could move from the last position of another object of the same kind
that had the slot before.

### Counters of the drawing part (`HudGet`, `HudPut`, `Sfx`)

Before the frame of a step, the slave stores the counters of the drawing part (see Game
internals). A frame without a step gets these stored values, so it draws the same
messages and gauges as the frame of the step. After it the real values come back. The
patch at `$12924` stops the sound effects of a frame without a step. Without this the
messages blinked several times too fast.

The drawing part also reads the pass counter `$3DFA`: the scanner blinks the dot of the
player with its lowest bit (`$AEE2`, `$AF4A`, `$B052`). The step frame draws before the
count. So `PreRender` takes 1 from the counter for a frame without a step, and
`PostRender` adds it again.

### Names of the pods (`PreRender`)

The step of a pod (`$5DA8`) puts the pod on a list. The long word `$A5E2` points to the
end of the list. The drawing part (`$A63E`) takes the entries off the list and prints the
name of each pod at its place in the view. `PreRender` stores `$A5E2` after a step and
writes the stored value back before each frame without a step. Without this the name
showed only in the frame of a step, so it blinked.

### Draw buffer (`UseBuf`, `SetWin`, `ShowBuf`, `Clear0`, `Clear1`)

The buffer is in the expansion memory behind the program. `UseBuf` at the top of the
main loop puts its address in `$3DE6`. The clear routines `$25CC` and `$25D4` are
replaced with CPU loops, which work on the buffer and on the screen. At the start of the
screen swap `ShowBuf` copies the window from the buffer to the hidden screen, if the
game has cleared the buffer for this frame. The swap sets `$3DE6` to the screen again,
so the screens outside the main loop draw as in the original.

### Screen copies (`CopyF2B`, `CopyB2F`, `Flush`)

The game has two routines that copy one screen to the other (`$2676`, `$268A`). The map
of the arena (F4, `$AD4A`) draws in the window and then copies the hidden screen to the
visible screen. The slave replaces both routines. They first copy the buffer to the
hidden screen and give the draw routines the screen for the rest of the pass. Without
this the map stayed in the buffer and the game seemed to hang while it waited for a key.

### Text in the window (`TextA`, `TextB`)

The eight patches at the text routines give the address of the buffer in place of the
two screen addresses, while the main loop draws in the buffer. Without them the copy of
the buffer erased the text on each new frame.

### Plain polygons (`SolidPoly`, `SolidSpan`)

The patch at `$E178` sends a polygon with a plain color to the scan line routine
`$DD18`, with a span routine of the slave for that color. The span routine sets or
clears the bits of the span in each of the 4 bitplanes. The patch is active with the
draw buffer, and without it on a 68020 or better.

### Stack

The slave changes the operand of `lea $41000,sp` at `$7B4` to the end of the expansion
memory.

## Measurements

All numbers are from the FS-UAE emulator with the A500 chipset, in the opening scene of
the first round, with no input. The test build `FRAMECOUNT` counts frames and fields.
For the original slave the pass counter `$3DFA` and the field counter `$A370` of the
game give the numbers.

| Machine | Slave | Frames each second | Steps each second |
|---|---|---|---|
| A500 68000, 1 MB slow memory | 1.1 | 5.5 | 5.5 |
| A500 68000, 1 MB slow memory | 2.0 | 5.5 | 5.5 |
| 68020 at 33 MHz, 8 MB fast memory | 1.1 | 8.3 to 8.8 | 8.3 to 8.8 |
| 68020 at 33 MHz, 8 MB fast memory | 2.0 | 33 | 8.33 (measured 7.8 to 8.9 in windows of 5 seconds) |
| 68020 at 100 MHz, 8 MB fast memory | 1.1 | 8.3 | 8.3 |
| 68020 at 100 MHz, 8 MB fast memory | 2.0 | 47 to 50 | 8.33 (measured 8.2 to 8.8) |
| 68020 at 33 MHz, 8 MB fast memory, NTSC | 2.0 | 30 | 8.33 |

Steps of development on the 68020 at 33 MHz:

| Build | Frames each second |
|---|---|
| version 1.1 | 8.5 |
| program in fast memory, fixed step rate | 16.7 |
| and plain polygons with the CPU | 16.7 |
| and draw buffer in fast memory | 22 to 25 |
| and stack in fast memory | 25 |
| and the next frame starts at the screen swap | 33 |
| the same without the wait before a step (`NOSTEPWAIT`) | 34.7 |
| the same without the copy of the buffer (`NOCOPY`, no picture) | 37.5 |

With the program in fast memory but without the fixed step rate, a round ended after a
few seconds with no input, because the game ran several times too fast.

Random input (joystick, mouse, both fire buttons), 68020 at 33 MHz, test build
`FRAMECOUNT`: after 100 rounds of input the game had drawn 8451 frames in 23407 fields,
with no fault. The count includes the menus between the rounds of the game.

## Files

| Path | Content |
|---|---|
| `src/Thunderstrike.s` | source of the slave |
| `src/.date` | date in the version text |
| `game.conf` | build configuration for `tools/build` |

## Credits

The original slave is by Dark Angel and StingRay. Its install package, with the ReadMe
and the source, is at <https://www.whdload.de/games/Thunderstrike.html>.
