# 688 Attack Sub: enhanced WHDLoad slave

This directory holds an enhanced version of the WHDLoad slave for the Amiga port of
688 Attack Sub (Electronic Arts, 1990). The base is the slave of JOTD, version 1.2. The
game still runs in its 32-color low-resolution screen.

The enhancements are always active. The slave needs no tooltype and reads none.

Paths in this file are relative to the `688/` directory. The exceptions are `tools/setup`,
`tools/build`, `toolchain/`, `dist/` and `images/688/`, which are at the repository root.

## What the slave changes

- The title screen shows the PC VGA title picture in 32 colors.
- The two control rooms (Los Angeles and Alfa) show the PC VGA pictures in 32 colors.
  Dialogs over a room have the PC colors too.
- The periscope view has a sky and sea gradient. The original draws one flat color for
  the sky and one for the sea.
- The land in the periscope view has the PC colors.
- The slave adds night missions. The original Amiga game has only day missions. With the
  slave, a mission is by day or by night, selected at random when the mission starts, as
  on the PC. At night the sky and sea are dark and the ships are red.
- The contour imaging display of the Los Angeles has the blue water gradient of the PC
  game. The original draws one flat blue. The Alfa has no contour imaging display. The
  CONTOUR button of the Alfa only turns the depth colors of its flat map on and off.
- A change of screen has no wipe animation. The new screen appears at once, which is also
  faster. The reason is technical. The enhanced pictures have their own 32 colors, and the
  Amiga screen has only one set of 32 colors at a time. A wipe shows parts of the old and
  the new picture together, so one of them would have wrong colors during the wipe. The
  slave keeps the old picture in its own colors until the new screen is ready, and then
  changes the picture and the colors in one step.
- The pointer no longer leaves a piece of the old screen behind after a change of screen.
  This is a bug of the original game, and it also occurs with the original slave. The
  enhanced slave corrects it.

The protection patches of version 1.2 are unchanged.

The slave needs 128 KB more memory than version 1.2: 256 KB of additional memory, where
version 1.2 needs 128 KB. WHDLoad supplies this memory by itself. You do not set a
tooltype for it. (`FASTMEMSIZE` is the name of this value in the source.)

The root `images/688/` directory has pictures that compare the original slave, this slave and
the PC game.

## Install

1. Install the game with the original WHDLoad package of JOTD
   (<https://www.whdload.de/games/688AttackSub.html>).
2. Replace `688AttackSub.slave` in the game drawer with `dist/688AttackSub.slave`.

No tooltype is needed. The game needs the Kickstart 1.3 image `kick34005.A500` and
`kick34005.A500.RTB` in `Devs:Kickstarts`, as with the original slave. The quit key is
`*` on the numeric keypad.

## Supported game versions

The game executable `688` exists in two versions. The slave supports both and stops with
"wrong version" for any other size.

| Size of `688` | Source | Patch list | Address table |
|---|---|---|---|
| 141368 bytes | the `[cr MAD]` disk | `pl_section0_v2` | `gtab_v2` |
| 141312 bytes | SPS 0093 | `pl_section0_sps93` | `gtab_sps93` |

The code at the hooks is the same in both versions, at other offsets. `tools/vmap.py`
maps the offsets. The hooks reach game functions and variables through the table `gaddr`.
`patch_main` fills it from the address table of the version.

## Limits

- The slave contains artwork of the PC game.
- The contour display uses pen 5 for the gradient. If the game draws something in pen 5
  in that view, it gets a wrong color. No case was seen.
- The wipe animation between screens is removed.
- Day or night is random. A user cannot select it.

## Build

The build runs on Debian Linux. Do the steps in this order.

1. Install the packages. The last two are for the picture tool:

   ```sh
   sudo apt install build-essential wget lhasa python3-numpy python3-pil
   ```

2. Install the toolchain. Run this once, at the repository root:

   ```sh
   tools/setup
   ```

   It downloads three archives and installs them into `toolchain/`, which git ignores:
   the vasm assembler as source (<http://sun.hasenbraten.de/vasm/>), the WHDLoad developer
   archive (<https://whdload.de/>) and the NDK 3.2 include files (Aminet). If a download
   fails, the script prints the address and the file name. The vasm site can refuse the
   download tool. Then get the file with a browser, save it under that name in
   `toolchain/downloads/` and run `tools/setup` again.

3. Convert the PC pictures. Run this in the `688/` directory. The section "Convert the PC
   pictures" below has the details:

   ```sh
   cd 688
   python3 tools/mkart.py <directory of your PC game> art
   cd ..
   ```

4. Build the slave, at the repository root:

   ```sh
   tools/build 688              # writes dist/688AttackSub.slave, about 130 KB
   ```

`tools/build` assembles `src/688AttackSub.s` straight into `dist/688AttackSub.slave`.
`game.conf` holds the build settings. The source includes the pictures of `art/` in the
slave. `game.sh` stops the build with a message if a picture is missing.

For a test build, set `DEFINES` and `OUT`:

```sh
DEFINES="-DDEVELOPER=1" OUT=/some/file.slave tools/build 688
```

| Define | Effect |
|---|---|
| `DEVELOPER` | The slave has two test aids, see "Test". |

Run `python3 tools/gen_sky.py` in the `688/` directory only after a change to the
gradient ramps. It writes `src/sky_tab.i`.

### What the builder must supply

A person who only wants to play needs none of this. Copy `dist/688AttackSub.slave` over
the slave of the installed game.

The repository holds no game data. To build the slave in `dist/`, supply these files:

| Input | Where it goes | Needed for |
|---|---|---|
| The PC (DOS) version of the game: `TITLE.PAK`, `TITLE.PAL`, `688.PAK`, `688.PAL`, `ALFA.PAK`, `ALFA.PAL` | any directory, given to `tools/mkart.py` | the pictures in `art/` |

To run the slave, you also need an installed game: the WHDLoad package of JOTD and the
game files `688` and `688.mlb` from your own disk.

The directories `originals/`, `work/` and `art/` are for these files and for unpacked
copies of them. Git ignores them.

### Convert the PC pictures

The `.p32` pictures come from the PC version of the game. `tools/mkart.py` converts them
from the PC files `TITLE.PAK`, `TITLE.PAL`, `688.PAK`, `688.PAL`, `ALFA.PAK` and
`ALFA.PAL`. The tool needs Python 3 with numpy and Pillow (Debian packages `python3-numpy`
and `python3-pil`). Run it in the `688/` directory:

```sh
python3 tools/mkart.py <directory of the PC game> <output directory>
```

The tool writes `Title.p32`, `LosAngeles.p32` and `Alfa.p32`. Use `art` as the output
directory. The tool creates the directory.

The build includes the three files of `art/` with `INCBIN`. The repository does not hold
the pictures. Convert them from your own PC game before you run `tools/build 688`.

## Test

The repository has no emulator and no test tools. To try a slave, copy it over
`688AttackSub.slave` in the drawer of an installed game. Then start the game on a real
Amiga or in any emulator. One example is FS-UAE with a Kickstart ROM and WHDLoad, which
you supply.

A slave built with `-DDEVELOPER=1` has two test aids inside `IFD DEVELOPER`. It removes
the idle pause of the pre-mission loop, which fires at once in the warp mode of an
emulator. It reads the WHDLoad tooltype `CUSTOM2`: 1 is always day and 2 is always night.
The slave in `dist/` does not call `resload_Control` and reads no tooltype.

The tests during development ran in FS-UAE, with tools that are not in the repository.
The configuration was an A500 with a 68000, Kickstart 1.3 under WHDLoad, 512 KB chip
memory and 1.5 MB slow memory. The game was the 141368-byte executable, with no custom
tooltype.

- A slave with `DEVELOPER`: title, radio room, periscope view by day, contour imaging
  display (forward, port and starboard).
- The slave as in `dist/`: title and Los Angeles control room with the
  pause dialog over it. This was tested with the `.p32` files in the `data` drawer and
  without them.

Tested with earlier builds of the same hooks, not repeated after the tooltype was removed:
the mission menu, the Alfa control room, a message dialog over a room, ship control, sonar
and the night colors. The 141312-byte executable was tested then for the title, the Los
Angeles control room and the periscope view at night.

Tested with the slave of `dist/` on the Alfa: the control room, the radio room with the
mission orders, and the navigation board with the CONTOUR button on and off.

Not tested: a real Amiga, an accelerated machine and the end-of-mission pictures.

## Game internals

This section describes the game program. The next section describes what the slave does
with it.

Offsets are hunk offsets of the 141368-byte executable. The code hunk is $151d8 bytes. An
offset from $151d8 is in the data hunk at (offset - $151d8). `tools/hunk.py` writes this
flat image and `tools/disv.py` reads its disassembly (`work/re/688.dis`).

### Program

- Compiled C (Aztec). `a4` is the data base register. Do not change `a4` before a call
  into the game.
- The game draws through graphics.library: `SetAPen`, `Move`, `Draw`, `RectFill`,
  `SetRast`, `BltBitMap`, `LoadRGB4`. It reads the mouse buttons from $bfe001 and $dff016.
- Two Intuition screens (320x200, 5 planes) make a double buffer. `$1ebb2` and `$1ebb6`
  hold the screens. `$1e46a` selects the front screen. `$1ebc6` is the RastPort that the
  drawing functions use. `$2ffa` selects the back screen and `$30c0` the front screen.
- The game leaves less than 40 KB of free memory.

| Offset | Function |
|---|---|
| `$2faa` | draw a full-screen picture (argument: picture) |
| `$2ebc` | `(file name, item)`: draw one item of a `.cls` file. A station screen, or a message dialog from `m.cls`. |
| `$40d0` | read one key from the window port. Table at `$1587c` maps raw keys. |
| `$47a0` | load 32 colors on both screens and store the table pointer in `$15878` |
| `$8bca` | draw the map in the view window (x 8..176, y 28..120) |
| `$cfec` | draw the 3D view. Argument 32 is the periscope, 16 the other 3D view. |
| `$fc62` | fill the view buffer: 61 rows of pen 9, 31 rows of pen 1 |
| `$fc4a` | fill the view buffer with pen 1 (mode 16) |
| `$137fe` | landscape renderer for the view buffer |
| `$ab46` | dialog (arguments: x, y, number) |
| `$ec70`, `$ecc0`, `$ed44`, `$edc8` | pixel, horizontal line, vertical line, rectangle |

### Palettes

- `$157f8`: 16 base colors, then 14 blue map shades and 2 greens.
- `$15838`: the same 16 base colors, then 16 greys for ships and photos.
- `$1570e` is 1 when the greys are loaded. The map code then loads `$157f8` again. The
  slave sets this flag after it loads a control room palette.
- The periscope view uses `$15838`. Sky is pen 9 ($55d). Sea is pen 1 ($22a).

### Files of the game

- `.MLB` library: 16-bit little-endian count, 16-bit value 6, then entries of 32-bit
  offset, 32-bit size and a 13-byte name. `tools/mlb.py` lists and extracts.
- `.ENC` and `MAIN.EGA`: 16-color pictures. `.BIT`: sound samples. `.CLS`: screen
  definitions. `.TOK`: mission texts.
- PC version: `TITLE.PAK`, `688.PAK`, `ALFA.PAK` are raw 320x200 bytes with 768-byte
  8-bit palettes. `DAY.PAL` and `NIGHT.PAL` are full 256-color palettes. Entries
  16..79 are the sky ramp. Entries 96..143 are a blue ramp for the other 3D view.

### The 141312-byte executable

The second version (SPS 0093) has the same code with small changes in some functions.
All hook sites hold the same instructions. Code offsets differ by -40 to +84 bytes.
The data hunk starts 56 bytes lower (`$151a0`).

`tools/vmap.py` aligns the code hunks of the two files and maps an offset. Do not align
the data hunks by content: the long zero tail gives a wrong match. The slave holds the
addresses of each version in `gtab_v2` and `gtab_sps93` (`src/gfx688.s`) and fills the
table `gaddr` when it patches the game. The hooks of the second version are in the patch
list `pl_section0_sps93`.

The data hunk does not shift by one amount. Most variables are 56 bytes lower, some in
the middle of the hunk are 58 bytes lower (`$15e82` is `$15e48`). `tools/vmap.py` maps a
data offset through the code that references it. Do not compute it from another
variable.

### Keys and the pointer in the game

- Return acts as a click at the pointer. The game keeps the last key code, so a Return
  that closes a dialog also clicks the screen below. Use mouse clicks.
- A letter key moves the pointer to a hotspot. F2 to F9 change the station. F2 is the
  radio room, F4 ship control, F5 the periscope, F7 weapons, F8 sonar.
- The first loop of a mission opens the pause dialog after 250 idle ticks ($43e). In the
  warp mode of an emulator this happens at once. A slave built with `DEVELOPER` patches
  it out.
- The first mission needs the orders from the radio room: SEND CODE at (82,156), then
  Esc. PERISCOPE at (220,81) raises the periscope.

### PC renderer

`GAME.EXE` is a Turbo C program packed with EXEPACK. `tools/unexepack.py` writes the load
image. `tools/dosdis.py` disassembles it. The addresses below are offsets in that image.
The data segment starts at 0x13060.

- 0x0572: at the start of a mission in VGA mode, the game calls 0xdb69. That routine
  loads `DAY.PAL` if `rand()` is odd and `NIGHT.PAL` if it is even. Day or night is
  random for each mission.
- 0xbe81 draws the 3D view. The view type is the same as on the Amiga: 0x20 is the
  periscope, 0x10 is the other 3D view. A jump table at ds:0x9d38 selects the fill
  routine for the video mode. Mode 5 (VGA) uses 0xbf48.
- Periscope fill (type 0x20), 93 rows: the first row has palette entry 79. Each of the
  next 61 rows has one entry less, down to entry 18 on row 61. The 31 sea rows start at
  entry 62 and go up one entry on each second row, to entry 77 on the last row. The sea
  uses the sky ramp. It is a darker copy of the upper sky.
- The other 3D view (type 0x10) has 45 rows. They use entries 143 down to 99.
- Entries 144..158 are greys in `DAY.PAL` and reds in `NIGHT.PAL`.

`tools/gen_sky.py` uses the same entries for each row. The Amiga view has 61 sky rows,
so the sky stops at entry 19.

### PC `.LZW` files

The PC `.LZW` files hold the same 16-color `.ENC` pictures as the Amiga version, with
LZW compression. `tools/unlzw.py` decodes them. `END0..4`, `SURFA..G` and `MAIN` are
byte-identical to the Amiga `.ENC` files after decoding. `ALFA` differs but has the same
format. `TARGETS.LZW` is a data table, not a picture. The PC game has 256-color art only
in `TITLE.PAK`, `688.PAK` and `ALFA.PAK`.

Format: 16-bit count of codes, 16-bit unpacked size, the first byte as it is, then LZW
codes with the low bit first. The code width goes from 9 to 12 bits. The first free code
is 256. There is no clear code. The table starts again when it holds 4096 codes.

## How the slave works

### Hooks

`src/688AttackSub.s` loads the executable with `LoadSeg` and applies one patch list with
`resload_Patch`: `pl_section0_v2` or `pl_section0_sps93`. The patch list also holds the
four protection patches of version 1.2. The hooks are in `src/gfx688.s`. The slave always
applies them. It reads no tooltype.

| Offset | Original | Hook | What the hook does |
|---|---|---|---|
| `$22a` | `jsr $2faa` (title) | `hook_title` | draw the title, then load `Title.p32` |
| `$238` | `jsr $40a6` (wait for key) | `hook_title_key` | clear both screens, load `$157f8` |
| `$3e0` | `jsr $2faa` (control room) | `hook_room` | draw the room, then load the room picture |
| `$d156` | `jsr $fc62` | `hook_skyfill` | periscope view: dithered fill, attach the copper list |
| `$d14e` | `jsr $fc4a` | `hook_ctfill` | contour imaging display: dithered fill of pens 1 and 5, attach its copper list |
| `$2a4` | `jsr $143de` (`rand`, mission start) | `hook_mission` | select day or night at random, then call `rand` |
| `$1258` | `jsr $8bca` | `hook_map` | remove the copper list, then draw the map |
| `$1390c` | 12 bytes: height to pen 10 or pen 1 | `hook_landcol` | land pen from the PC height table. A sea cell is not drawn (jump to `$13950`). |
| `$13936` | `#2` (pixel above a land column) | a word patch, no hook | `#0`, a black pixel as on the PC |
| `$2ebc` | `link a5,#-4` / `clr.w $1dfee` | `hook_loadscreen` | a station file starts a change of screen (see "Screen changes"). `m.cls` and `stat.cls` change nothing. |
| `$3136` | `link a5,#-28` / `move.w $1e46a,d0` (wipe) | `hook_wipe` | show the new screen at once, for every caller. The wipe loop is not used. |
| `$32d4` | `jsr $3054` / `unlk a5` (flip at the end of the wipe) | `hook_flipcall` | build the copper list of the hidden screen, flip, load the colors again |
| `$c732` | `link a5,#-8` / `move.w $1e46a,d0` (copy between the screens) | `hook_copy` | end a deferral that no wipe ended |
| `$47a4` | `movea.l $1ebb2,a0` (in the palette routine) | `hook_setpal` | while a room picture is shown, replace the default palette `$157f8` by the room palette |

The control room pictures set all 32 colors (pens 0..15 are the PC EGA colors). The
hooks at `$2ebc`, `$1258` and `$d156` load `$157f8` again and clear `$1570e` when the
game leaves the room.

### Picture loader and the `.p32` format

A `.p32` file is 40064 bytes: five 320x200 bitplanes of 8000 bytes each, then 32
big-endian color words (12-bit RGB).

The game first draws its own 16-color picture. The hook then reads the `.p32` file into
the bitplanes of the screen and loads the 32 colors. The game leaves less than 40 KB of
free memory, so the slave reads the file in parts with `resload_LoadFileOffset`.

The three pictures are inside the slave. The slave also looks for `Title.p32`,
`LosAngeles.p32` and `Alfa.p32` in the `data` drawer. A file in the `data` drawer is used
before the built-in picture.

In a control room picture, pens 0 to 15 are the 16 base colors of the PC palette. Pens 16
to 31 are fitted to the picture. When the game leaves the room, the slave loads the Amiga
colors again.

### Periscope gradient

The game renders the periscope view into a 168x92 chunky buffer. It fills 61 rows with
pen 9 (sky) and 31 rows with pen 1 (sea). It draws land and ships over them and converts
the buffer to the screen at x 8..175, y 28..119.

The slave replaces the fill. Each row gets a 4x4 ordered dither of pens 1 and 9. A user
copper list sets COLOR01 and COLOR09 to two adjacent 12-bit shades on each line of the
view. It sets them back to the game colors right of the view (x 178 to 186). The panel
right of the view uses pens 1 and 9 too, so the colors must be back before x 204.

The row colors are those of the PC VGA game (`DAY.PAL` and `NIGHT.PAL`). The tables are
in `src/sky_tab.i`. `tools/gen_sky.py` writes that file.

The land renderer of the game draws each sea cell of the map as solid pen 1, on about 15
rows below the horizon. The slave skips these cells, as the PC game does, so the dither
of the sea stays. The top pixel of a land column is light green, brown or yellow for the
height of the land, with a black pixel above it.

No palette entry is lost. Ships keep their 16 greys and the interface keeps its 16
colors. At night the 16 greys become 16 reds, as on the PC.

The fill costs the same as the original fill. The slave attaches the copper list when the
view is drawn and removes it when a map or another screen is drawn.

### Land in the periscope view

The land renderer at `$137fe` draws one column for each map cell. The entry has the
height of the cell. The Amiga game draws the top pixel in pen 10 when the height is 208
or more, else in pen 1. It draws pen 2 below the top pixel and one pen 2 pixel above it.
A sea cell is a pen 1 pixel, so the renderer draws solid pen 1 over the sea fill on
about 15 rows below the horizon.

The PC game (GAME.EXE 0x941e builds the table, 0xb9e6 draws a column in VGA) does not
draw a cell with a height below 202. Heights 202..217 are color 10 (light green),
218..237 color 6 (brown), 238..253 color 14 (yellow). The pixel above the top pixel is
color 0. The slave uses these values and does not draw the sea cells.

### Edge column of the view

The map is one pixel wider than the 3D view. When the periscope view replaces the map,
the last map column (x 175) stays on the screen in pens 16..31. The original game shows
it as a grey line. The slave clears the column when it attaches the copper list.

### Night colors

The hook at `$2a4` writes pens 16..31 of the view palette at `$15838`: the original
greys by day, 16 reds from `NIGHT.PAL` entries 144..158 at night. The game loads
`$15838` for the periscope view and for photos.

### Contour imaging display

The contour imaging display (button C of the map control) is view type 16 of `$cfec`. It
uses the same view buffer as the periscope. The game calls `$fc4a`, which fills all 92
rows with pen 1. The default palette (`$157f8`) is loaded. Pens in the view, measured
during development on the navigation board: 1 water, 9 sea bed body, 16..31 sea bed lines
and land, and 0, 7, 10, 11, 12, 15 for the compass, the depth scale and the labels. Pens
2, 5, 6 and 13 were not on the screen.

The hook at `$d14e` (`$d174` in the 141312-byte executable) fills the rows with a dither
of pens 1 and 5 from the table `ct_dither`. The copper list sets COLOR01 and COLOR05.
The periscope method (pens 1 and 9) is not possible here, because the sea bed body is
pen 9. If the game draws something in pen 5 in this view, it gets a wrong color. No
case was seen.

Row colors: the PC game draws 45 rows with entries 143 down to 99. `DAY.PAL` and
`NIGHT.PAL` have the same values for entries 96..143. The PC sea bed always covers the
rows below row 45. The Amiga sea bed is lower in the view, so the table goes on to entry
96 on row 47 and keeps that color to row 91.

`sky_kind` is the gradient that the game drew last (0 periscope, 1 contour display).
`sky_cur` is the gradient of the attached copper list. `sky_on` replaces the list when
the two differ.

### Copper list

The slave builds one `UCopList` for each screen with `UCopperListInit`, `CWait`,
`CMove` and `CBump`. It writes the pointer to `ViewPort.UCopIns` and calls
`RethinkDisplay`. To remove the list it clears the pointer and calls `RethinkDisplay`.

The horizontal position of `CWait` is the raw copper position, (View.DxOffset + x) / 2.
A `MOVE` lands 8 low-resolution pixels after its `WAIT`. Measured in FS-UAE during development: a
wait for x 171 lands the first `MOVE` at x 182.

### Screen changes

The picture hooks change the palette, so a wipe would show the old picture in the new
colors. The slave removes the wipe for every change of screen. The old picture keeps its
colors while the game loads the new screen. The new screen then appears at once.

The game has two Intuition screens (`$1ebb2`, `$1ebb6`). `$1e46a` tells which one is in
front. A change of station works like this:

1. `$2ffa` selects the hidden screen as the draw target (`$30c0` selects the visible one).
2. `$2ebc(file, item)` loads and draws the station file on the hidden screen. This is
   the slow part. The game first draws item 1 of `stat.cls` (status line) on the
   visible screen.
3. `$3136` copies the picture to the visible screen in growing rectangles (`$f3ae`),
   then calls `$3054`: `ScreenToFront` for the hidden screen.
4. `$2ffa`, `$311a` (`$c732`: copy between the screens), `$30c0`.

The control room is drawn by `$2faa` at `$3e0`, also on the hidden screen, and the wipe
follows at `$3e8`.

The game also draws to the hidden screen inside a station (3D view, map). A hidden
draw target does not mean a change of screen.

The slave does this, so that the old picture never shows the colors of the new one:

- `begin_trans` starts a change of screen. It runs when the room is drawn (`hook_room`),
  when the game draws anything to the hidden screen while a room picture is visible
  (`room_restore`: the room is static, so this means that the game leaves it), and when
  a station file (`radio`, `peri`, `sonar`, `wcr`, `nav`, `status`) is loaded to the
  hidden screen while the periscope gradient is visible.
- Until the wipe, `hook_setpal` does not load colors (it returns to `$47f8`, which
  stores the palette pointer in `$15878`), and `sky_on` and `sky_off` only record the
  wanted state.
- `hook_wipe` then sets the copper list state on both screens, loads the palette of
  `$15878` on the hidden screen, calls the flip, and skips the copy loop. The new
  screen appears at once. It does this for all 12 callers of the wipe.
- The wipe leaves the same picture on both screens, and the game relies on that: the
  radio room restores the background of its typing head from the hidden screen.
  `hook_wipe` copies the five bitplanes to the other screen after the flip.

Two facts about Kickstart 1.3 matter here. `LoadRGB4` on a hidden screen sets its
ColorMap but not its copper list, so a hidden screen comes back with the colors of the
time when it was last visible. And the flip takes effect some frames after
`ScreenToFront` returns. So before each flip `hidden_fresh` loads the colors on the
hidden screen and builds its copper list again with `MakeVPort` (with `VP_HIDE` clear
for the call). After the flip `shown_reload` waits until `VP_HIDE` is clear on the new
front screen and loads the colors once more.

An earlier version turned the old picture grey during the load. It is not needed: the
old picture keeps its own colors until the new screen appears.

During development, the colors on the screen at one moment were read from a dump of chip
memory. The copper list at `GfxBase->LOFlist` holds them.

### Dialogs over a control room

The game draws a message dialog over the current screen with `$2ebc("m.cls", item)`.
An example is "You must get your mission orders from the radio room first" before the
first mission. The room picture stays on the screen, so the hook at `$2ebc` must not
load the default palette for `m.cls`. Before this rule the room showed wrong colors
after the dialog.

When a dialog closes, the game can also load `$157f8` itself (`$97ac`, `$d480`: it does
this when `$1570e` is set). The hook at `$47a4` replaces that palette by the room
palette while the room picture is shown.

### Pointer

The game draws its own pointer: `$f000(x, y)` saves the background, draws the pointer
and sets `$15e82`. `$f2b8` puts the saved background back, into the bitmap of the
current draw target. `$eff4` hides the pointer.

The game keeps the saved background over a change of screen. The first move of the
pointer then puts a piece of the old screen on the new one, until the game draws that
area again. This also happens with the original slave. `hook_wipe` clears `$15e82`:
both screens hold the new picture without a pointer at that moment.

## Measurements

### Where the time of a change of station goes

Measured during development with a cycle-exact profiler in FS-UAE (A500 configuration,
enhanced slave without the wipe): room to sonar. From the first load to the flip: 115
fields (2.3 s). The game loads `stat.cls` 1 field after the key, starts `sonar.cls` at
field 20 and flips at field 116.

Share of the traced CPU time, by self time:

| Part | Share | Note |
|---|---|---|
| Kickstart code | about 35% | Mostly the dispatch of the timer interrupt, see below. |
| Text routine `$f6fc` | 24% | 79 strings. It writes each character row to each bitplane with a long read and a long write. |
| The four primitives `$ec70`, `$ecc0`, `$ed44`, `$edc8` | about 10% with their graphics.library calls | 603 calls |
| Draw list interpreter `$ea94` | 8% | |
| Map row conversion `$fcc2` | 7% | 93 rows of the sonar map |
| Interrupt handler `$12b9e` and the code near it | 7% | |
| Slave | 5% | 1% of it is the 40 KB copy after the flip |
| Unpack `$ec5a` | 1% | |

The game runs a timer interrupt at about 1000 Hz all the time (3191 interrupts in 153
fields). Its handler `$12b9e` counts a sound timer down and calls `$b6b8`, which adds 1
to the millisecond counter `$15974`. On a 68000 the interrupt costs roughly a third of
the CPU, in every part of the game.

The game has no fixed delay in this path. `$f8c4` waits for the next millisecond tick
and ran twice.

The profiler recorded nothing in an A1200 configuration. So there is no measurement for
an accelerated machine.

Consequence: faster primitives would save at most 10%. The plan to replace them was
dropped.

## Files

| Path | Content |
|---|---|
| `src/688AttackSub.s` | the slave, from JOTD's source: version check, patch lists, loader |
| `src/gfx688.s` | the enhancements: hooks, picture loader, copper lists |
| `src/sky_tab.i` | gradient tables, written by `tools/gen_sky.py` |
| `art/*.p32` | the converted PC pictures for the slave in `dist/`. Not in git. |
| `game.conf` | build settings, read by the root `tools/build` |
| `game.sh` | build check: stops the build if a picture of `art/` is missing |
| `originals/` | your own input archives. Not in git. |
| `tools/mkart.py` | convert the PC pictures to `.p32` files |
| `tools/gen_sky.py` | write `src/sky_tab.i` from the PC day and night ramps |
| `tools/vmap.py` | map offsets of the 141368-byte executable to the 141312-byte one |
| `tools/hunk.py`, `tools/mlb.py`, `tools/disv.py` | reverse-engineering helpers for the Amiga files |
| `tools/unexepack.py`, `tools/dosdis.py` | unpack and disassemble the PC `GAME.EXE` |
| `tools/unlzw.py` | decode a PC `.LZW` picture to the `.ENC` format |
| `tools/pwd688.py` | list the radio code questions and answers from `PASSWORD.CLS` |
| `work/` | unpacked inputs and reverse-engineering files (`work/re/`). Not in git. |

The built slave is `dist/688AttackSub.slave` at the repository root.

## Credits

The original slave and its source are by JOTD, from Wepl sources. This slave keeps their
credit ("adapted by JOTD") and adds the lines "Custom enhanced slave" and the URL of this repository. The source came
from `688AttackSub.lha` (WHDLoad install version 1.2).

The history of the original slave is in the ReadMe of its install package
(<https://www.whdload.de/games/688AttackSub.html>).

The enhancements were written by AI. The slave keeps version 1.2, the version of the slave
it is based on.

688 Attack Sub is copyright 1990 Electronic Arts. The PC pictures are part of the PC
version of the game.
