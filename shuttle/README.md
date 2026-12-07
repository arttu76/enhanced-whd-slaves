# Shuttle: enhanced WHDLoad slave

This project extends the WHDLoad slave of Codetapper/Action and JOTD (slave version 1.0)
for "Shuttle: The Space Flight Simulator" by Vektor Grafix (Virgin Games, 1991). The slave
is version 1.0, the same as the slave it is based on.

The enhancement has these parts:

- On a 68020 or better, the game draws the 3D screen into fast memory. The slave copies
  each finished frame to the display.
- The slave does the blitter operations on that memory with the CPU.
- The game takes its data from fast memory. Version 1.0 keeps it in chip memory.
- Three faults of the game on a fast CPU are repaired. They gave a black screen at the
  start, for a random time or for the whole game.
- On a 68020 or better, "High" in the window Detail Complexity is the highest detail
  level of the game. The Amiga version has this level in its data, but it never uses it.
- On a 68020 or better, the game uses the Earth model and the ground maps of the DOS
  version, which have more detail. The slave contains this data.

No tooltype is needed. The enhancement is always on.

Paths in this file are relative to the `shuttle/` directory. The exceptions are
`tools/setup`, `tools/build`, `toolchain/` and `dist/`, which are at the repository root.
Addresses are offsets in the code hunk of the game program `shuttle`, as in the patch
lists of the slave. An address with the words "data hunk" is an offset in the third hunk
of the program.

## What the slave changes

The base for the comparison is version 1.0 of the original slave.

### The 3D screen in fast memory

The game fills each polygon with the blitter: one blitter operation for each screen line
of the polygon. The blitter is not faster on a fast CPU, and CPU access to chip memory is
slow too. So the frame rate of the original slave is 5 to 7 frames each second on a fast
68020, with the highest detail.

On a 68020 or better, the enhanced slave gives the game two bitmaps in fast memory for
the 3D screen. The game draws into them. When a frame is complete, the slave copies it to
chip memory, into the buffer that the display shows next.

The blitter cannot reach fast memory. The slave has a polygon fill for the CPU, and it
does every other blitter operation that uses one of these bitmaps with the CPU too. A
blitter operation that uses chip memory only still uses the blitter.

On a 68000 the slave does not change the drawing of the game.

### The fast heap of the game

The game has its own memory manager with two heaps, one in chip memory and one in fast
memory. Version 1.0 turns the fast heap off, because the game then fails its own heap
checks. Its ReadMe says that the cause was not found and that the fault depends on the
address of the fast memory.

The cause is that the game starts blitter operations on data in the fast heap. The
blitter then writes to a wrong address in chip memory. Because the enhanced slave does
these operations with the CPU, it leaves the fast heap on when the fast bitmaps are on.

### No wait behind the buffer swap

After each swap of the two screen buffers, the game waits for the vertical blank. The
enhanced slave puts this wait in front of the next swap. The game computes the next frame
in that time.

### Repairs for a fast CPU

- At the start, the game finds out if the display is PAL or NTSC. Its test polls two
  interrupt request bits while the same interrupts are enabled. On a fast CPU the test
  ends only by chance. The screen is black for a long and random time. The slave does the
  test with the two interrupts off.
- The game starts the copper at address 0, where the exception vectors of the CPU are.
  The slave gives the copper a valid list.
- After each file that the game loads, the display registers can keep the values of the
  Kickstart screen, and the copper can stay on the Kickstart copper list. The screen is
  then black for the rest of the game. This depends on the CPU speed: in the emulator it
  happens at 25 to 35 MHz and not at 14, 28, 40, 50 or 100 MHz. The slave sets the
  display registers and the copper list address in each vertical blank.

### The highest detail level

The game has three detail levels for the shapes and three for the maps (the ground maps
and the Earth). The window Detail Complexity of the DOS version has "High", "Medium" and
"Low". The Amiga version has only "High" and "Low", and its "High" is level 2, the
"Medium" of the DOS version. Level 3 is in the shape data and in the draw code of the
Amiga version, but nothing sets it. For example, the launch tower has its girders only at
level 3.

On a 68020 or better with fast memory, the enhanced slave makes "High" level 3, for Map
and for Shape. The game starts with level 3. "Low" is level 1 as before.

The picture shows the launch pad in the running demo. The left side is detail level 2,
as with the original slave. The right side is the enhanced slave. The two viewpoints are
not exactly equal, because the demo does not run the same way two times.

![Launch pad with the original slave and with the enhanced slave](../images/shuttle/pair.png)

The left picture was made with the test build `NODETAIL3` and `NOPCDATA` of the
enhanced slave, which draws the same detail as the original slave. Both sides ran on a
68020 at 33 MHz with fast memory in FS-UAE, with the test build `FRAMECOUNT`.

### Earth and ground maps of the DOS version

The DOS version of the game has three models of the Earth. The Amiga version has only the
one with the lowest detail. The ground maps of the two launch sites (Kennedy Space Center
and Vandenberg) have about three times the points in the DOS version.

On a 68020 or better with fast memory, the enhanced slave gives the game the best Earth
model and the two ground maps of the DOS version. The data is inside the slave. The game
files on the disk do not change.

| Data | Amiga version | With the enhanced slave |
|---|---|---|
| Earth | 1890 points, 379 polygons | 4592 points, 1245 polygons |
| Ground map, Kennedy Space Center | 101 points, 19 polygons | 253 points, 53 polygons |
| Ground map, Vandenberg | 71 points, 14 polygons | 228 points, 16 polygons |

## Install

You need the game installed with the original install package from
<https://www.whdload.de/games/Shuttle.html>, and the Kickstart 1.3 image that the package
asks for.

1. Make a copy of `Shuttle.Slave` in the drawer of the installed game.
2. Copy `dist/Shuttle.slave` into the drawer, with the name `Shuttle.Slave`.
3. Start the game as before.

In the game, the menu Orbiter, Game Setup, Detail Complexity sets the detail. The
defaults are the highest values.

## Supported game versions

The enhancement is active for one version of the game program: the file `shuttle` of
342656 bytes, SHA-256
`7f08fc80eb090b196ca565d339be22811f2e36f6b4467c57ca95637ae69447a8`. Version 1.0 has the
same check, by the file length. With a different program the slave starts the game
without a patch, as version 1.0 does.

The tested disks are the two disks of the original release as IPF images:

| Disk | SHA-256 |
|---|---|
| 1 | `452673a893b0bbeb2ef1226b4a1374c5531d8839035730b45136b69a57c085c7` |
| 2 | `688384f43cfa913a5f4195795ae78b3bebce72390b0bc1b3e32dfb012ea1f94c` |

## Limits

- The gain needs a 68020 or better and fast memory. On a 68000 the game draws as before.
  If the slave cannot get 64000 bytes of fast memory, the game also draws as before.
- The game has its own limit of the frame rate. It waits until 58 ms have passed since
  the frame before, so it draws 17.2 frames each second at most. The slave does not
  change this limit.
- Detail level 3 has more to draw than level 2, so the frame rate with "High" is lower
  than it would be at level 2. Level 2 can not be selected in the window.
- The game data stays in chip memory where the game puts it there. On a 68020 at 100 MHz
  about half of the frame time is game code that reads this data.
- The copy of a frame to the display takes 32000 bytes of chip memory writes for each
  frame.
- The fast heap of the game is on. The stress test found no fault, but version 1.0
  had it off for a reason, and only a part of the game was tested.
- The slave needs 64000 bytes of fast memory more than version 1.0. The memory that the
  slave asks from WHDLoad is the same (512 KB chip memory and 512 KB other memory).
- The Earth and the ground maps of the DOS version are used only when the fast bitmaps
  are on (68020 or better, fast memory). The 3D shapes are those of the Amiga version.
- The DOS data has more polygons, so a frame with the Earth or the ground of a launch
  site takes longer than with the Amiga data. This was not measured.
- The effect of the DOS data on the picture was not confirmed. The game loads it (the
  resource table and the loaded data were read from memory). But at detail level 2 the
  launch site looked the same with the DOS ground map and with the Amiga ground map, and
  at level 3 the two were not compared. In orbit the running demo showed the Earth only
  as sea, so the continents of the DOS Earth model were not in view.
- The slave file has 41848 bytes. Version 1.0 has 5756.
- The slave was tested in the FS-UAE emulator only, not on a real Amiga.

## Build

Do the steps of the Build section in the root `README.md` first. Then:

```sh
tools/build shuttle
```

The result is `dist/Shuttle.slave`.

### What the builder must supply

The directory `RESOURCE` of the DOS version of the game (the files `_INDEX` and `_DATA1`
to `_DATA4`, `_DATA234`, `_DATA34`). The repository does not contain it.

1. Copy the directory `RESOURCE` to `originals/`, so that `originals/RESOURCE/_INDEX`
   is there.
2. Run `tools/pcdata.py`. It writes the packed data of three resources (`plan earth1`,
   `mppr ksc`, `mppr vand`) to `pc/` and their lengths to `pc/pc.i`.
3. Run `tools/build shuttle`.

`tools/build` stops with a message if the files in `pc/` are missing. `originals/` and
`pc/` are not in git.

### Test builds

```sh
DEFINES="-DFRAMECOUNT=1" OUT=test.slave tools/build shuttle
```

| Define | Effect |
|---|---|
| `FRAMECOUNT=1` | The slave counts the frames in the longword at `$f8`. The game does not take a random seed from the beam position, so the running demo is the same in each run. |
| `NOFB=1` | No fast bitmaps, no CPU blits, no fast heap: the drawing of version 1.0, with the three repairs. |
| `NODISPFIX=1` | Without the two repairs of the copper and the display registers. |
| `NOFASTHEAP=1` | Fast bitmaps, but the fast heap of the game stays off. |
| `NOSWAPWAIT=1` | The wait for the vertical blank stays behind the swap. |
| `NODETAIL3=1` | "High" stays detail level 2. |
| `NOPCDATA=1` | Without the data of the DOS version. This build needs no files in `pc/` if you also remove the check in `game.sh`. |
| `NOPCEARTH=1`, `NOPCMAPS=1` | Without the Earth model, or without the ground maps, of the DOS version. |
| `FORCEFB=1` | Fast bitmaps also on a 68000 and from any memory. |
| `SOFTBLIT=1` | Every blitter operation is done with the CPU, also in chip memory. |

## Test

To try a slave, copy it to an installed game in an emulator or on a real Amiga. The
install script of the package copies all files of the two disks, without the directory
`s`, into the directory `data`.

These tests were done in FS-UAE with an A500 chipset (OCS, 512 KB chip memory). "Fast"
means a 68020 with 8 MB of fast memory. The 3D scene is the running demo (menu Orbiter,
Running Demo) with the highest detail.

| Test | Machine | Result |
|---|---|---|
| Start, title, language, main menu, Game Setup, running demo | A500 68000, 68020 without fast memory, fast at 14, 33 and 100 MHz | no fault |
| Title screen after the start | fast at 14, 25, 28, 30, 32, 33, 35, 40, 50 and 100 MHz | visible. Without the repairs it is black at 25, 30, 32, 33 and 35 MHz |
| Test build `SOFTBLIT` and `FORCEFB`: language screen and main menu, compared with the screenshots of the original slave | fast at 14 MHz | 0 different pixels |
| First mission (approach and landing): start, cockpit, then random keys, mouse moves and clicks for about 4000 frames | fast at 33 MHz | no fault. The mission ended with the debriefing screen |
| Running demo for 2000 fields and more | A500 68000, fast at 14, 33 and 100 MHz | no fault |

| Running demo from the start to orbit, 30000 fields, with the DOS Earth and ground maps | fast at 100 MHz | no fault |
| Window Detail Complexity: start values, then Shape "Low", Shape "High", Map "Low", Map "High", with the two variables read from memory | fast at 33 MHz | start 3 and 3. "Low" sets 1, "High" sets 3 |
| Launch tower in the running demo | A500 68000, fast at 33 MHz | A500: the tower without girders, as with version 1.0. Fast: the tower with girders |
| Test build `NOPCEARTH` (DOS ground maps only) and a build with the middle DOS Earth model: running demo | fast at 33 and 100 MHz | no fault |
| The best DOS Earth model without the three changes of the Earth code | fast at 33 MHz | the game stops with a memory alert when it loads the model |

Not tested: a real Amiga, a 68030 or better, a machine with an ECS or AGA chipset, the
missions after the first, the load and save of the mission log, and the NTSC display.

## Game internals

### The program file

`shuttle` is an AmigaDOS program of 342656 bytes with three hunks:

| Hunk | Length | Content |
|---|---|---|
| 0 | `$3F824` | code, with tables and variables |
| 1 | `$54`, chip memory | copper list of the PAL test |
| 2 | `$5E8C`, chip memory | data: variables, tables, copper instructions |

Hunk 1 is in chip memory too. It has the copper list of the PAL test at `$c`.

The game runs under Kickstart 1.3 (the slave uses the Kickstart emulation of WHDLoad). It
takes the interrupts and the hardware, and gives them back to Kickstart for each file
access (`$b510` and `$b62c`). The word at `$ab38` is negative while the game has the
interrupts.

### Resources

The game data is in archive files (`_data1`, `_data12`, `_data2`) with one index file
`_index`. The DOS version uses the same format. The index has the text `Indx`, at offset
8 the offset of the entry table and at offset 12 the number of archives. The archive
names follow from offset 16, 80 bytes each. The entry table has a word with the number of
entries, a word, and then entries of 26 bytes: 4 characters type, 8 characters name, a
byte with the archive (from 1), a byte with the compression (0 to 3), and three longwords:
offset, packed length, unpacked length. The numbers are little-endian.

Compression 0 is no compression. Compression 1 is a run length code. Compression 2 is a
static Shannon-Fano code. Compression 3 is compression 2 and then compression 1.

`$172e` reads the index and makes a table of resources in memory. An entry has 26 bytes:

| Offset | Content |
|---|---|
| 0 | name, 8 characters |
| 8 | compression |
| 9 | archive, from 1 |
| `$a` | type, as an index into the type table at `$d2` (10 bytes for each type: name, load routine, flags) |
| `$c` | offset in the archive |
| `$10` | packed length, a word |
| `$12` | unpacked length, a word |
| `$14` | address of the data, or 0 |
| `$18` | use count |

`$1d8c` loads a resource. `$1e98` takes a buffer of the packed length and reads the data
from the archive. `$1df2` takes a block of the unpacked length and unpacks. Then the load
routine of the type runs. For the Earth (`plan`) it is `$38520`, which swaps the bytes of
each word, because the file is little-endian.

### The Earth file

The file has three words, then for each block two words (the offset of the block from
the start of the file, and a number). A block has two words (the offsets to its points
and to its polygons, from the block), the points (a count, then two words for each point)
and the polygons (a count, then for each polygon a byte with the number of corners, a
byte with the color, and a word for each corner).

Three places add the offset of a block to the start of the file: `$3853e` (load
routine), `$38796` (draw routine of a block) and `$37ef2`. They use `adda.w`, which takes
the offset as a signed number. So a block can not start behind byte 32767.

### Memory

`$b3f0` makes the heaps. The chip heap is the largest free block of chip memory less
`$5000` bytes. The fast heap is the largest free block of fast memory (`$b446`: `AvailMem`
with `MEMF_FAST|MEMF_LARGEST`). The allocator is `$afdc` (D0 = length, D1 = flags, A1 =
owner). With bit 4 of the flags set, it takes the block from the fast heap if there is
one. Before each allocation, `$af60` checks both heaps and stops the game if a heap is
damaged.

### Screens

A bitmap record has: the address of the bitmap, the width (320), the height (200), the
number of planes (4), the bytes of a plane row (40), the bytes of a line (160), and the
address of copper instructions with the plane pointers. `$ce50` makes the bitmap and the
copper instructions of a record. `$cee2` frees them.

The bitmap has the four planes line by line: 40 bytes of plane 0, then plane 1, 2 and 3.
Line 0 is the last line in memory.

The 3D screen has two bitmap records, `$278b0` and `$278c2`, made at `$27952` and
`$2795c`. The variables "front screen" (data hunk `$4a06`) and "back screen" (`$4a0a`)
point to screen records, and the first longword of a screen record points to a bitmap
record. `$ccaa` swaps front and back. It sets the draw target (data hunk `$4a4a`, the
bitmap record of the back screen). `$d0c6` makes the front screen the draw target for a
time, and `$d0f4` ends that.

The copper list of a screen is a chain of sections. Each section sets `COP1LC` to the
next section and `COP2LC` to a list of register writes, and jumps to that list. The list
ends with a jump to `COP1LC`. The last section waits for line 244, sets `COP1LC` to an end
list and jumps there. The end list requests the copper interrupt at line 244 and at line
304. The handler of the copper interrupt (`$aa3e`) writes the list of the front screen
(data hunk `$46c8`) to `COP1LC` and calls a list of routines. One of them sets the flag
"vertical blank since the last swap" (data hunk `$4a56`).

`$cb98` sets `BPLCON0` (`$4200`), `DIWSTRT`, `DIWSTOP`, `DDFSTRT`, `DDFSTOP` and the
modulos (`$78`). No copper list of the game sets these registers.

### Drawing

| Address | Routine |
|---|---|
| `$dc48` | polygon fill: one blit for each screen line, `BLTCON0` = `$07ca` |
| `$d37c` | line. A horizontal line is one blit (`$d4a4`). Other lines are drawn with the CPU (`$d4ae`, `$d6c6`). |
| `$c968` | sprite with a mask and a shift (`$0fca`, `$0bca`) |
| `$e69a`, `$e83c`, `$ebbc` | bitmap, text and pattern blits (`$072a`, `$07ca`, `$0b0a`, `$0bfa`) |

The game has 12 instructions that start the blitter (a write to `BLTSIZE`): `$c9de`,
`$ca0e`, `$d4a4`, `$dd12`, `$dd7e`, `$e742`, `$e9d2`, `$ea5c`, `$ea8a`, `$eb14`, `$ecb4`
and `$ed62`.

The level 3 interrupt handler of the game (`$acfc`) also runs for each blitter interrupt,
79 times in a field on an A500. It has no work to do for the blitter.

### Time

A CIA timer interrupt adds 8 to the game clock (data hunk `$49ec`) 125 times each second,
so the clock counts milliseconds. `$22a98` takes the time since the frame before for the
simulation. `$22ace` waits until this time is 58 ms or more. This limits the game to 17.2
frames each second. In a test with 20 ms the game drew 18.9 frames each second at 100
MHz and showed no fault in the running demo. The effect on the simulation is not known.

The running demo changes the game clock (`$35b74`), and the game takes random numbers
from the beam position (`$b1ec`). So two runs of the demo are not equal.

### Detail compared with the DOS version

This is the result of a comparison of the data files of both versions. The DOS data was
unpacked with a program written for this comparison.

| Data | Amiga | DOS |
|---|---|---|
| 3D shapes | 23 shapes. 17 have the same geometry as in the DOS version, with the same detail levels. | 24 shapes. Some have small additions: rings (laboratory, solar panel, boosters), a second state of the drogue parachute. |
| Earth | one model: 1890 points, 379 polygons | three models. The best has 4592 points and 1245 polygons. The Amiga model is the DOS model with the lowest detail. |
| Ground map, Kennedy Space Center | 101 points, 19 polygons | 253 points, 53 polygons |
| Ground map, Vandenberg | 71 points, 14 polygons | 228 points, 16 polygons |

The Amiga shape files are larger than the DOS files because of the encoding, not because
of more geometry. The Earth files and the ground map files have the same format in both
versions. The table of the Earth models in the Amiga program (`$1b046`) has three
entries, all for the same model.

## How the slave works

### Check of the game version

As in version 1.0, the slave compares the length of the file `shuttle` with 342656. All
patches are for this file. `_base` gets the address of the code hunk.

### PAL test (`_palwait`)

`_palwait` replaces the wait loop at `$ae6c`. It turns the vertical blank and the copper
interrupt off in `INTENA`, does the test of the game (two vertical blanks, then the copper
request bit), stores the result in the flag of the game, and turns the two interrupts on
again.

### Copper start (`_cop0`, `_cop1`)

`_cop0` replaces `move.l #0,COP1LC` at `$aa28`. It writes a copper list of two
instructions (request the copper interrupt, end) into hunk 1, in the place of the copper
list of the PAL test, and gives its address to `COP1LC`. `_cop1` replaces the
write of `COP1LC` in the copper interrupt (`$aa42`). If the game has no front screen yet,
it uses the same list.

### Display registers (`_vbl`)

`_vbl` is called in the vertical blank handler of the game (`$c2c0`). If the game has a
front screen, it writes the display registers with the values of `$cb98` and writes the
copper list of the front screen to `COP1LC`.

### Fast bitmaps (`_fbinit`, `_mkdesc`, `_rmdesc`)

`_fbinit` runs after the patches of version 1.0. On a 68020 or better it takes 64000
bytes of fast memory for two bitmaps and applies the patch list `pl_fb`.

`_mkdesc` replaces the two calls of `$ce50` for the 3D screen. After the game has made the
chip bitmap and the copper instructions, `_mkdesc` keeps the address of the chip bitmap
and puts the address of a fast bitmap into the record. The copper instructions keep the
chip bitmap. `_rmdesc` puts the chip bitmap back before the game frees a record.

### Copy to the display (`_swap`, `_swap3d`, `_front`, `_flush`)

`_flush` copies a fast bitmap to its chip bitmap, 32000 bytes.

`_swap` is called at the start of `$ccaa`. It copies the bitmap of the back screen, which
becomes the front screen.

`_swap3d` replaces the call of `$ccaa` in the swap of the 3D screen (`$a22e`) and the
wait loop behind it. It does the wait of the game first, then the swap. The wait makes
sure that the display has taken the front buffer of the swap before. Only then the copy
can write to the other buffer.

`_front` is called at `$d0f4`, when the game stops drawing into the front screen. It
copies the bitmap of the front screen.

### Polygon fill (`_fill`)

`_fill` is called at the start of the polygon fill (`$dc4c`). If the bitmap is in chip
memory, it continues with the fill of the game. If not, it fills with the CPU: for each
line and each plane, the first and the last word through a mask, and the words between
them as longwords. All 16 fill patterns of the game are one word that repeats (0 or
`$ffff` for each plane), so the word of a plane comes from the bit of the color.

### Blitter operations (`_blit`)

The patch list changes the five `lea $dff000,an` instructions of the blit routines
(`$c968`, `$d3f2`, `$e69a`, `$e83c`, `$ebbc`) to the address of `_shadow`, a block of 256
bytes in the slave. The routines then write the blitter registers to this block, and they
read "blitter not busy" from it.

Each of the 10 instructions that start the blitter in these routines is 4 bytes long. The
patch list replaces it with a call (`jsr (d16,pc)`) of one of four stubs. The stubs are in
the 32 bytes of the PAL test that `_palwait` jumps over (`$ae72`). A stub puts `BLTSIZE`
on the stack and jumps to `_blit`.

`_blit` looks at the pointers of the channels that are on. If one points behind the chip
memory, it does the blit with the CPU. If not, it writes the registers from `_shadow` to
the blitter, starts it and waits until it is done.

The CPU blit does the area mode of the blitter: the channels A, B and C with a pointer or
a data register, the first and last word masks, the shifts of A and B, the modulos, the
ascending and the descending direction, and each minterm. The line mode and the fill mode
are not there. The game does not use them. The blit with `BLTCON0` = `$07ca` and no shift
has its own short loop.

### Detail level 3

The shape detail is the word at data hunk `$322a` and the map detail is the word at data
hunk `$5860`. The start code sets both to 2 (`$32518`, `$32520`). The window Detail
Complexity has a table in the data hunk at `$b52` with a record for each button: a word
(button), a long (variable) and a word (value). "High" has the value 2 for both.

The shape programs test the shape detail (the launch tower draws its girders only at 3).
The ground map code draws an element if its level is not above the map detail
(`$36c34`), and `$38446` takes the Earth model from a table with one entry for each
level.

`pl_fb` changes the two start values to 3. `_fbinit` changes the two "High" values in
the table to 3.

### Data of the DOS version (`_resindex`, `_resread`, `_earth1` to `_earth3`)

The slave contains three resources of the DOS version as they are in its archives
(packed): the Earth model `earth1` and the ground maps `ksc` and `vand`. `_pctab` has
for each one the type and the name of the Amiga resource that it replaces, the
compression and the two lengths.

`_resindex` is called when the game has made its table of resources (`$190a`). For each
of the three resources it changes the entry: compression and lengths of the DOS data, the
archive number `$7f`, and as offset the place of the data in the slave.

`_resread` is called in `$1e98` where the game takes the archive number (`$1eca`). For
archive `$7f` it copies the data from the slave into the buffer of the game and continues
behind the read from the file. The game then unpacks the data with its own routines.

The best Earth model has 35142 bytes, and 34 of its 313 blocks start behind byte 32767.
`_earth1`, `_earth2` and `_earth3` replace the three places that add a block offset. They
add it as a number without sign.

### Fast heap

`pl_fb` puts the call of `AvailMem` back at `$b450`, which version 1.0 replaces with
`moveq #0,d0`.

## Measurements

FS-UAE, A500 chipset, cycle exact. The scene is the first 2000 fields (40 seconds) of the
running demo with the highest detail, with the test build `FRAMECOUNT`. "Version 1.0" is
the test build `NOFB`: the drawing of version 1.0 with the three repairs, which the game
needs to show a picture at 33 MHz.

| Machine | Version 1.0, frames | Enhanced, frames | Version 1.0, frames each second | Enhanced, frames each second |
|---|---|---|---|---|
| A500 68000 | 58 | 58 | 1.4 | 1.4 |
| 68020 at 14 MHz, fast memory | 156 | 218 | 3.9 | 5.5 |
| 68020 at 33 MHz, fast memory | 218 | 422 and 427 | 5.5 | 10.6 |
| 68020 at 100 MHz, fast memory | 264 | 616 | 6.6 | 15.4 |

Two runs of version 1.0 at 33 MHz gave 218 and 218 frames.

These numbers are with detail level 2 in both columns (the enhanced slave as the test
build `NODETAIL3` and `NOPCDATA`). With detail level 3 and the data of the DOS version,
as in `dist/`, the enhanced slave drew 373 frames at 33 MHz (9.3 frames each second) and
568 frames at 100 MHz (14.2).

Where the time goes, from profiles of 100 fields:

| Machine and build | Result |
|---|---|
| A500, version 1.0 | 21% in the interrupt handler for the blitter interrupts, 7.5% in the wait loops for the blitter |
| 68020 at 33 MHz, version 1.0 | 38% in the wait loops for the blitter, 11% in the interrupt handler |
| 68020 at 33 MHz, CPU fill into chip memory | 58% in the fill. One frame fills 72000 words. |
| 68020 at 100 MHz, enhanced | 65% game code (50% of all time in instructions that read or write chip memory), 12% copy to the display, about 10% fill |

## Files

| Path | Content |
|---|---|
| `src/ShuttleHD.s` | source of the slave |
| `src/.date` | date in the version text |
| `tools/pcdata.py` | takes the three resources of the DOS version for the slave |
| `game.conf` | build configuration for `tools/build` |
| `game.sh` | check of the build: the files in `pc/` must be there |
| `originals/` | not in git: the directory `RESOURCE` of the DOS version, from the builder |
| `pc/` | not in git: output of `tools/pcdata.py` |

## Credits

The original slave is by Codetapper/Action and JOTD. Its install package, with the ReadMe
and the history, is at <https://www.whdload.de/games/Shuttle.html>.
