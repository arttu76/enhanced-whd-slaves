# Thunderstrike: enhanced WHDLoad slave

This project extends the WHDLoad slave of Dark Angel and StingRay (slave version 1.1) for
Millennium's Thunderstrike (1990). The slave is version 2.0.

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

### Fixed game speed

The main loop of the game does one step of the game world and then draws one frame. So
the game speed follows the frame rate. On an Amiga 500 the opening scene has 5.5 steps
each second. With the original slave a 68020 has 8.3 to 8.8, so the game is 1.5 times
as fast there.

The enhanced slave does a step of the game world each 6 fields, which is 8.33 steps each
second. All speeds of the game depend on the step rate: the turn of the craft, the delay
of the camera, the blink of the messages. So the game plays as with the original slave
on an accelerated Amiga, which is 1.5 times as fast as on an Amiga 500. A test with the
pace of an Amiga 500 (9 fields for one step) felt too slow in play on a real Amiga.

A machine that draws slower than this does one step for each frame, as the original
game does. So an Amiga 500 runs as before.

### Frames between the steps

Between two steps the machine draws more frames. Each frame shows the camera and the
objects at a position between the last two steps, so the movement is smooth. The frame
rate is free: the machine draws as many frames as it can.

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
  runs from chip memory. If WHDLoad takes this memory from chip memory, the game works
  but has no gain.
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
  original. The rotating craft on the selection screen still turns faster on a fast CPU.
- In the emulator the frame rate stops at 25 frames each second on a 68020 at 33 MHz.
  The work for one frame is a little more than one field there, and the game shows a new
  frame only at a field.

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
| `-DNOSTEP` | No fixed game speed: one step for each frame |
| `-DSTEP=9` | The number of fields for one step of the game world. The default is 6. With 9 the game runs at the pace of an Amiga 500 |
| `-DDIFFTEST` | With `-DFRAMECOUNT`: the slave records which words of the program (`$1300` to `$13000`) the drawing part of the main loop changes, as a bit map at `$3A000` in chip memory |
| `-DPODTEST=65` | Each step makes object 2 a pod (kind 65, a shield pod) in front of the player. Use it to see the name of a pod in the view |
| `-DENDTEST=40` | The end of the round starts after 40 steps, without a completed round |
| `-DBLENDLOG=$3a000` | With `-DENDTEST`: for each frame of the end of the round the slave writes 8 bytes at this chip memory address: field, z of the player, roll of the player craft, the counter `$3E00`. The long word at `$f4` has the number of frames, 1024 at most |
| `-DJUMP=$400` | The largest move in one step that the slave still interpolates. The default is `$1000` |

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
| Test build `DIFFTEST`, 300 fields in the opening scene | 68020 at 33 MHz | changed: scratch tables, values of the interrupt, and the counters `$A450`, `$AB9C`, `$AB9E` |
| Chip memory copy and fast memory copy of the sound samples compared after play | 68020 at 33 MHz | equal |
| Sprite and bitplane pointers in the copper lists | 68020 at 33 MHz | all in chip memory |

A person also played the slave on a real accelerated Amiga and judged the frame rate,
the controls and the game speed. The step of 6 fields is the result of that test. The
name of a pod that the game made itself and the end of a completed round were correct
there. No measurements were made there.

Not tested: a 68030 or better in the emulator, an ECS or AGA chipset, a complete game
through all arenas, the sound by ear in the emulator (it ran without sound output), and
WHDLoad without expansion memory.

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

The game has no clock in this loop. The game speed is the number of passes.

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

On a 68020 or better with expansion memory, the slave copies the program from `$400` to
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

### Fixed game speed (`LoopTop`, `CountStep`, `Every16`)

`LoopTop` is at the top of the main loop. It does a step when 6 fields have passed since
the last step. Then the pass continues as in the original. If no step is due, it clears
the window and continues at `$1ED4`, the part that draws.

If the last pass took 6 fields or more, the machine is slower than the step rate. Then
each pass does a step and the frame shows the new state, as in the original.

`CountStep` counts `$3DFA` only in a pass with a step. `Every16` lets the two calls for
each 16th pass run only in a pass with a step.

### Frames between the steps (`PreRender`, `PostRender`, `Snap`, `Blend`)

After a step `PreRender` stores the camera values and the position, the three angles and
the kind of each object (`Snap`). The state of the step before stays in a second buffer.

For each frame `Blend` writes values between the two states to the game, in proportion
to the fields since the last step. Positions wrap at 16 bits and angles at 8 bits. An
object whose kind changed, or that moved more than 4 map cells (`JUMP`, 4096 units), is
not interpolated. The same applies to an angle that changed by more than 48 units.

At the end of a round the craft flies 1089 units in each step. A limit of one map cell
was too low for that: the ground and the roll of the craft then moved only once for each
step.

`Blend` then calls `$5268` for the map cell values. `PostRender` writes the newest
state back after the frame.

After a pause of 12 fields or more the old state is set to the new state.

### Counters of the drawing part (`HudGet`, `HudPut`, `Sfx`)

Before the frame of a step, the slave stores the counters of the drawing part (see Game
internals). A frame without a step gets these stored values, so it draws the same
messages and gauges as the frame of the step. After it the real values come back. The
patch at `$12924` stops the sound effects of a frame without a step. Without this the
messages blinked several times too fast.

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
| 68020 at 33 MHz, 8 MB fast memory | 2.0 | 25 | 8.33 (measured 7.9 to 8.9 in windows of 5 seconds) |
| 68020 at 100 MHz, 8 MB fast memory | 1.1 | 8.3 | 8.3 |
| 68020 at 100 MHz, 8 MB fast memory | 2.0 | 33 to 37 (measured with steps of 8 fields) | 8.33 |

Steps of development on the 68020 at 33 MHz:

| Build | Frames each second |
|---|---|
| version 1.1 | 8.5 |
| program in fast memory, fixed game speed | 16.7 |
| and plain polygons with the CPU | 16.7 |
| and draw buffer in fast memory | 22 to 25 |
| and stack in fast memory | 25 |

With the program in fast memory but without the fixed game speed, a round ended after a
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
