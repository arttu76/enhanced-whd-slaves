# RoboCop 3: enhanced WHDLoad slave

This project extends the WHDLoad slave of Mr.Larmer (slave version 1.3) for Digital
Image Design's RoboCop 3 (Ocean, 1992). The slave is version 1.3, the same as the
slave it is based on.

The enhancement has these parts:

- The 3D engine, the polygon fill routines and the hot routines of each game program run
  from fast memory.
- Screen clears, copies and lines use the CPU where the blitter only made the CPU wait.
  Most programs draw to three screens, so the CPU does not wait for the display.
- The game world runs at one fixed pace on every fast machine: the pace of an Amiga 500,
  measured for each scenario.
- The slave draws as many frames as the machine can. Each frame shows the camera and the
  objects between two steps of the game world.

No tooltype is necessary. The enhancement is always on.

Paths in this file are relative to the `robocop3/` directory. The exceptions are
`tools/setup`, `tools/build`, `toolchain/` and `dist/`, which are at the repository root.
Addresses are addresses in chip memory, where the game loads its files. A field is one
screen refresh, 1/50 second. A step is one pass of the game logic.

## What the slave changes

The base for the comparison is version 1.3 of the original slave.

### The game programs

The game has a common part (file `CODE`, `$8CB8` to `$17000`), a 3D engine (file
`DISK.INFO`, at `$79000`) and one program for each kind of scene. All programs load to
`$17000`.

| Program | Scenes |
|---|---|
| `CORRIDOR.3D` | arcade scenarios 1 and 2, the corridor missions of the movie |
| `DRIVING.3D` | arcade scenario 3, the driving missions of the movie |
| `FLYING.3D` | arcade scenario 4, the flying missions of the movie |
| `FIGHTING.3D` | arcade scenario 5, the fight of the movie |
| `SHOOTOUT.3D` | one movie mission |

The slave has a patch file for each program. It checks the bytes of a program before it
patches it. A program that the slave does not know runs as with the original slave.

### Code in fast memory

The original slave runs everything in chip memory, which an accelerator reads slowly. The
enhanced slave copies the 3D engine and the 60 polygon fill routines to fast memory. It
changes each reference to the engine in each loaded file to the copy. For each program
it also copies the routines that take the most time (text, drawing, collision) to fast
memory and puts a jump at the old place.

### Drawing

- The blitter line routine of the common part (`$8D32`) is replaced by a CPU routine for
  the known programs.
- Screen clears and screen copies use the CPU, or the CPU and the blitter together on
  different bitplanes.
- Corridor, driving, flying and shootout draw to three screens. The CPU starts the next
  frame at once after a screen swap and waits only before it writes to a screen that the
  display can still show.
- The fight redraws only the parts of its background picture that the last frame changed.

### Fixed step rate

Each program does one step of the game logic and then draws one frame. Most of the game
moves by a fixed amount in each step: enemies, traffic, shots, animations, the fight. So
on a fast machine the game runs faster than on an Amiga 500.

The enhanced slave does one step each N fields. N is the median length of one frame on
an Amiga 500 with the original slave, measured in play for each scenario:

| Scenario | Program | N | Steps each second |
|---|---|---|---|
| 1 | `CORRIDOR.3D` | 8 | 6.25 |
| 2 | `CORRIDOR.3D` (level `ALLEY1`) | 10 | 5.00 |
| 3 | `DRIVING.3D` | 9 | 5.56 |
| 4 | `FLYING.3D` | 8 | 6.25 |
| 5 | `FIGHTING.3D` | 9 | 5.56 |
| movie | `SHOOTOUT.3D` | 10 | 5.00 |

The corridor missions of the movie use the value of scenario 1. The step rate depends
only on the field counter, so it is the same on every CPU. Game values that count fields
for one frame get N in each step, so the logic is the same as on an Amiga 500.

A 68000, or a machine without fast memory, runs as with the original slave.

### Frames between the steps

Between two steps the machine draws more frames. Each frame shows the camera, the player
and each moving object at a position between the last two steps, in proportion to the
field in which the display shows that frame. An object that is new, that changed its
shape, or that moved or turned more than a limit in one step is not interpolated. What
the frame interrupt already moves in each field (cross hair, player turn in the corridor,
steering in the car) stays as it is.

Some logic reads the drawn frame: the hit test in the corridor, the ground under the car
in the driving scene. The slave makes sure that this logic reads a frame of the true
state of its own step:

- Corridor: each step draws one frame that the display does not show.
- Driving: a step starts only when the shown frame is of the true state.
- Flying: the logic parts of the render run once with the true state, then the shown
  frame is drawn from the blended state.

Counters that the drawing code advances (effects, animations, text timers) advance only
in a step. Sound effects start only in a step.

### Cache

The original slave switches the caches off during parts of the game. The enhanced slave
keeps them on. It adds a cache flush where the game writes into its own code without one:
the camera routine of the engine, the shootout program, and parts of the driving and
flying programs.

## Install

You need the game installed with the original install package from
<https://www.whdload.de/games/RoboCop3.html>.

1. Make a copy of `RoboCop3.slave` in the drawer of the installed game.
2. Copy `dist/RoboCop3.slave` into the drawer, with the same name.
3. Start the game as before.

## Supported game versions

The slave accepts the same versions as version 1.3: the PAL and the NTSC version. The
enhancement is active only for the PAL version. The NTSC version runs as with version
1.3.

The tested disks are IPF images with these SHA-256 values:

| Disk | SHA-256 |
|---|---|
| 1 | `c6de8fccf2b17815b309e41a4196749054fc1f60fb456198cafcc24178a83dd8` |
| 2 | `31cad4278f283ca3648ad19c37b19eaf8b899de4a442fdce5a6797249ee778ea` |
| 3 | `ed9fea3f323d25a42ba57131f72209ebc18393023eff6790e239408da1247bdc` |

## Limits

- The gain needs a 68020 or better and fast memory. WHDLoad must give the slave
  `$36000` bytes of expansion memory.
- The frame rate is limited by chip memory in big polygon scenes. A faster CPU then
  gives little more. The driving scene gains least.
- In the corridor, one frame of each step is not shown (see "Frames between the steps").
  So the corridor shows fewer frames than it draws. Tests to show that frame, or to draw
  only a part of it, gave no gain or were not safe.
- The movie mission `CORRIDOR.3D 03` starts in a heavy scene: about 10 frames each
  second at 33 MHz with the enhanced slave, against 5.5 with the original slave.

## Build

```sh
tools/setup              # run once
tools/build robocop3
```

The result is `dist/RoboCop3.slave`.

### What the builder must supply

Nothing. The slave contains no game data. To run the slave you need the installed game.

### Test builds

`DEFINES="..." OUT=file tools/build robocop3` makes a test build.

| Define | Effect |
|---|---|
| `-DPLAIN` | The enhancement is off. The slave behaves as version 1.3 |
| `-DFRAMECOUNT` | The slave writes drawn frames, fields and steps to the long words at `$F0`, `$F4` and `$F8` |
| `-DNOBLEND` | Steps at the fixed pace, each frame shows the state of the last step |
| `-DALLSTEP` | A step in each pass, as in the original game |
| `-DSHOOTTEST` | Arcade scenario 1 starts `SHOOTOUT.3D` in place of `CORRIDOR.3D` |
| `-DNOLINE` | The game's own blitter line routine stays in use |

The program files have more test options (input from the step number, a stop after N
steps, logs of the blended values). Each program file describes its own options.

## Test

The tests were made in the FS-UAE emulator with the A500 chipset, on a 68020 at 33 MHz
with 8 MB fast memory unless the table says otherwise.

| Test | Result |
|---|---|
| Steps and frames each second, scenarios 1 to 5, at 33 MHz and 200 MHz | see Measurements. The step rate was 50/N in each one |
| One session from the menu: scenarios 1, 5, 3, 4, 2, 5, 1, each with 1000 fields of input | no fault. The patches were active in each program each time |
| Game state with the same recorded input after 150 to 800 steps: release, `NOBLEND` and `ALLSTEP` compared, for each program | equal, except the screens, screen pointers, interrupt counters, sound state and the jump addresses of the slave |
| Fight to the end of the timer with hits on both sides, 12900 fields | no fault, 5.55 steps each second |
| Corridor lift ride up one floor, then 2600 fields of play with an enemy kill | no fault, 6.25 steps each second through the ride |
| `SHOOTOUT.3D` with `SHOOTTEST`, at 33 MHz and 200 MHz, with hits | no fault, 4.99 steps each second |
| Movie mode: news breaks, `DRIVING.3D 01`, `CORRIDOR.3D 03` and `04`, `SHOOTOUT.3D`, high score | no fault. Some script lines were skipped in a test build to reach the later missions |
| Chip memory `$F0000` to `$F7CFF` (the third screen of `SHOOTOUT.3D`) during the movie | not used by any other program |
| Amiga 500 (68000, 1 MB chip memory), scenarios 1, 3 and 5 | the same frame counts as version 1.3, within one frame |
| 3000 fields of play with inputs in each program, and a second start from the menu | no fault |

A person played the driving scene with a test build of this slave on an Amiga 600 with a
Furia accelerator (68EC020 at 33 MHz). The movement was smooth and the mouse control
good. That build still used a step of 6 fields, and the traffic was too fast. The step
lengths of the Amiga 500 are the result of that test.

The same person played the release candidate on that machine. In the driving scene the
game stopped with an exception when the second stolen car (the van) was defeated. A
WHDLoad core dump showed an effect object with a bad shape pointer. The slave restored
the frame and shape of the effects by the effect count at the time of the restore. When
the game made a new effect between the save and the restore, the new effect got data
that was never saved. The slave now restores only the effects that it saved. With this
change the van defeat ran without a fault on the same machine.

In the flying scene the horizon jumped to the ground color whenever the rotation
changed. The sky and ground routine and the HUD use the camera angles as offsets into a
table of sine and cosine pairs, without a mask. The game keeps these angles at
multiples of 64, and the player angles at multiples of 4. The blended angles were not
multiples, so the routine read wrong table values. The slave now rounds the blended
angles to these multiples. A test build (`-DHCHECK`) counted 112 bad frames in 352
before the change and 0 in about 1900 after it, in hard turns and rolls.

Then the flying scene stopped with "Illegal Instruction" or "Line 1111 Emulator" on that
machine, always at `$22944`, the last instruction of the radar dot routine. The code in
memory was correct, and the emulator never showed the fault. The fault also came with
the caches off. It did not come with the stack in chip memory. So it needs the stack in
fast memory and the radar routine in chip memory. The routine that copies code to fast memory (`Shadow`) did not change calls
to targets in the second part of a copied range, so the radar routine ran from chip
memory. With that repaired, the radar runs from fast memory, and the fault did not come
again on the same machine. The cause on the hardware side is not known.

A long test in the emulator found one more fault in `Shadow`. It also changed calls to
the first address after a copied range. In corridor scenario 2, seven calls to `$2aa8e`
then went past the end of the copy, and the game stopped with "Illegal Instruction" about
1250 fields after the start. This happened on 68030 and 68060 setups. With the repair, the
same input passes that point.

The same test found a fault in the driving scene. The loops that store and blend the
moving objects took 30 objects from the table of 3 single objects, and only 3 traffic
cars. The extra entries were code bytes, read as addresses. With a 24-bit address bus,
these addresses are mirrors of the custom chip registers. So each step wrote to the
blitter, DMA and interrupt registers. In the emulator, the blitter then stopped and the
game waited for it forever. With the repair, 10 runs of 6000 fields did not stop.

With these repairs, the A600 with the Furia accelerator played arcade scenario 3 to the
end, including the van, then scenario 4 to the end in the same session. Then it played
scenario 2 to the end, and scenario 5 for some time. No fault came. The control and the horizon in scenario 4 were
correct.

Not tested: a real 68030 or better, an ECS or AGA chipset, the NTSC version with the
enhancement, a complete movie playthrough, a win in the fight, the corridor lift down, and
the sound by ear.

## Game internals

| Address | Content |
|---|---|
| `$C0` | draw base of all drawing routines |
| `$8D32` | blitter line routine of the common part |
| `$9E72` | table of the 60 fill routines |
| `$1280E` | the movie script (`MOVEFLOW.ENG`, `.FRC`, `.GRM`) |
| `$17000` | start of the loaded program |
| `$79000` | 3D engine, call table `$79004` to `$79048` |

Main loops: `CORRIDOR.3D` `$175CA`, `DRIVING.3D` `$171FA`, `FLYING.3D` `$171AE`,
`FIGHTING.3D` `$172E4`, `SHOOTOUT.3D` `$17126`.

The code has sequences `tst.b $DFF00C` / `bset #7,$BFE001` / `bclr #7,$BFE001`. The
programs count them and stop on purpose if some are missing. The slave keeps all of them.

## How the slave works

- `RoboCop3.s`: the original slave, the check of the game version, the copies to fast
  memory (`Loaded`, `FillFix`, `Shadow`), the cache traps, frame pacing (`WaitFlip`,
  `SafeBeam`) and the table of the programs.
- `line.s`: the CPU line routine (`LineCPU`), on for known programs only.
- `corridor.s`, `driving.s`, `flying.s` with `flying2.s`, `fighting.s`, `shootout.s`: one
  patch file for each program. Each file has the step length at its top, with the
  measured values, and comments on each patch.

## Measurements

FS-UAE with the A500 chipset, test build `FRAMECOUNT`, about 1000 fields of play with
inputs in each scenario.

| Scenario | Frames each second, version 1.3, 33 MHz | Frames each second, 2.0, 33 MHz | Frames each second, 2.0, 200 MHz | Steps each second, 2.0 |
|---|---|---|---|---|
| 1 corridor | 8 | 29 | 39 | 6.25 |
| 2 corridor | 8.5 | 23 | 28 | 5.00 |
| 3 driving | 7 | 20 | 24 | 5.56 |
| 4 flying | 10 | 27 to 34 | 39 | 6.25 |
| 5 fight | 9 | 25 | 47 | 5.56 |
| shootout | 10 | 18 | 17 | 5.00 |

With version 1.3 the game logic runs once for each frame, so its steps each second are
equal to its frames each second. On an Amiga 500 both versions draw the same number of
frames.

## Files

| Path | Content |
|---|---|
| `src/RoboCop3.s` | source of the slave |
| `src/line.s`, `src/corridor.s`, `src/driving.s`, `src/flying.s`, `src/flying2.s`, `src/fighting.s`, `src/shootout.s` | patch files, included by `RoboCop3.s` |
| `src/.date` | date in the version text |
| `game.conf` | build configuration for `tools/build` |

## Credits

The original slave is by Mr.Larmer. Its install package, with the ReadMe and the source,
is at <https://www.whdload.de/games/RoboCop3.html>.
