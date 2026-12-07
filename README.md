# Enhanced WHDLoad slaves: 688 Attack Sub, Powermonger, RoboCop 3, Shuttle, Simulcra and Thunderstrike

This repository has improved WHDLoad slaves for Amiga games. A slave is the small file
that lets WHDLoad run a game from a hard disk. Each slave here is the original slave of
the game with extra features.

| Game | Slave file | Based on | What the enhanced slave adds |
|---|---|---|---|
| 688 Attack Sub | `dist/688AttackSub.slave` | [688 Attack Sub slave 1.2](https://www.whdload.de/games/688AttackSub.html) by JOTD | the graphics of the PC VGA version |
| Powermonger | `dist/Powermonger.slave` | [Powermonger slave 1.5](https://www.whdload.de/games/Powermonger.html) by Wepl, Paraj and Thomas Severinsen | a much higher frame rate on fast Amigas |
| RoboCop 3 | `dist/RoboCop3.slave` | [RoboCop 3 slave 1.3](https://www.whdload.de/games/RoboCop3.html) by Mr.Larmer | a much higher frame rate on fast Amigas, with the step rate of an Amiga 500 (steps of the game world each second) |
| Shuttle | `dist/Shuttle.slave` | [Shuttle slave 1.0](https://www.whdload.de/games/Shuttle.html) by Codetapper/Action and JOTD | a higher frame rate and more detailed 3D graphics on fast Amigas, and fixes for bugs that could leave the screen black for the whole game |
| Simulcra | `dist/Simulcra.slave` | [Simulcra slave 1.1](https://www.whdload.de/games/Simulcra.html) by Graham/Oxyron and Wepl | a much higher frame rate and a longer view distance on fast Amigas |
| Thunderstrike | `dist/Thunderstrike.slave` | [Thunderstrike slave 1.1](https://www.whdload.de/games/Thunderstrike.html) by Dark Angel and StingRay | a much higher frame rate on fast Amigas, with a fixed step rate (steps of the game world each second) |

The authors of the original slaves did the hard work: they made these games run from a
hard disk. The enhanced slaves only add to that work. Each slave keeps the full credits
of its original author.

## How to use these enhancements

You need the game already installed on your Amiga with WHDLoad.

1. Download the `.slave` file of the game from the [`dist`](dist) directory.
2. Open the drawer of the installed game on your Amiga.
3. Make a copy of the old `.slave` file in that drawer, so that you can go back.
4. Copy the new `.slave` file into the drawer, with the same name as the old file.
5. Start the game as before.

You do not have to change anything else. No tooltypes are necessary.

## Repository layout

| Path | Content |
|---|---|
| `dist/` | the built slaves, ready to copy |
| `images/` | comparison screenshots, in one directory for each game |
| `688/`, `powermonger/`, `robocop3/`, `shuttle/`, `simulcra/`, `thunderstrike/` | one directory for each game: source and one `README.md` |
| `tools/` | the setup and build scripts that all games share |

## 688 Attack Sub

The Amiga game has 16-color pictures and flat colors. The PC VGA version of the same game
looks better. The enhanced slave gives the Amiga game the PC look. The game still runs on
a standard Amiga 500 with 1 MB of memory.

- The title screen and the two control rooms show the PC VGA pictures in 32 colors.
- The periscope view has a smooth sky and sea, not two flat colors.
- The land in the periscope view has the PC colors.
- The slave adds night missions, which the original Amiga game does not have. A mission
  is by day or by night at random, as on the PC. At night the ships are red.
- The contour display of the sea bed has a smooth blue background.
- A new screen appears at once, without the slow wipe. This is faster. It is also
  necessary: the enhanced pictures use their own colors, and the Amiga can show only one
  set of colors at a time. During a wipe, parts of the old and the new screen are visible
  together, so one of them would have wrong colors.

The slave works with both known versions of the game.

The picture shows the original Amiga game, the enhanced slave and the PC VGA game. From
top to bottom: the title screen, the control rooms of the Los Angeles and the Alfa, the
periscope view by day and by night, and the contour display.

![Comparison of the original Amiga game, the enhanced slave and the PC VGA game](images/688/all.png)

Technical details: [`688/README.md`](688/README.md).

## Powermonger

The original game does one step of the game world for each frame that it draws. So on
a faster Amiga the whole game runs too fast, and on a slow Amiga the screen updates
only a few times each second.

The enhanced slave separates the two. The game world always runs at the speed of an
Amiga 500. The machine draws as many frames as it can between the steps of the world.
The result is a much higher frame rate on an accelerated Amiga, with the step rate that
the designers intended.

Frame rates measured in the FS-UAE emulator:

| Machine | Original slave | Enhanced slave |
|---|---|---|
| Amiga 500 (68000) | about 4 | about 4 |
| 68020 at 14 MHz | about 6, and the game runs 1.6 times too fast | about 13 |
| 68020 at 37.5 MHz | about 7 | about 30 |
| 68030 at 50 MHz | about 12, and the game runs about 3 times too fast | 44 to 49 |

The numbers are frames each second. An Amiga 500 gets no higher frame rate. The gain is
on machines with a 68020 or better and fast memory.

The options of the original slave still work.

Technical details: [`powermonger/README.md`](powermonger/README.md).

## RoboCop 3

The original game does one step of the game logic for each frame that it draws, and the
original slave runs everything from chip memory. An accelerated Amiga therefore gets only
a few more frames each second than an Amiga 500, and the game runs a little faster there.

The enhanced slave does these things on a 68020 or better with fast memory:

- It runs the 3D engine, the polygon fill and the busiest routines of each scene from
  fast memory, and draws lines and clears screens with the CPU.
- It keeps the game at the speed of an Amiga 500, measured for each scenario, on every
  fast machine.
- It draws as many frames as the machine can. Between two steps of the game it puts the
  camera and the moving objects at the positions in between, so the movement is smooth.

Frame rates measured in the FS-UAE emulator on a 68020 at 33 MHz with fast memory, in
play:

| Scenario | Original slave | Enhanced slave |
|---|---|---|
| 1 and 2, corridor | 8 to 8.5 | 23 to 29 |
| 3, driving | 7 | 20 |
| 4, flying | 10 | 27 to 34 |
| 5, fight | 9 | 25 |

The numbers are frames each second. An Amiga 500 gets no higher frame rate. Only the PAL
version of the game gets the enhancement.

Technical details: [`robocop3/README.md`](robocop3/README.md).

## Shuttle

Shuttle: The Space Flight Simulator fills its 3D polygons with the blitter. With the
original slave, an accelerated Amiga therefore draws only a few frames each second.

The enhanced slave does these things on a 68020 or better with fast memory:

- The game draws the 3D screen into fast memory with the CPU, instead of using the
  blitter.
- The game keeps its data in fast memory, which makes it faster. With the original slave
  the data is in slow chip memory, because a fault in the game made fast memory unsafe.
  The enhanced slave avoids that fault.
- The slave uses the higher detail models of the PC version for the Earth and for the
  ground at the launch sites. The data is inside the slave, so you only copy the slave.
- "High" in the Detail Complexity window now selects the highest detail level of the
  game. On the Amiga this level was not available before: "High" selected only the
  middle level.

The enhanced slave also repairs three faults of the game on a fast CPU. With the original
slave, the screen can stay black for a long time at the start, or for the whole game.

Frame rates measured in the FS-UAE emulator, in the running demo of the game with the
highest detail:

| Machine | Original game code | Enhanced slave |
|---|---|---|
| Amiga 500 (68000) | 1.4 | 1.4 |
| 68020 at 33 MHz with fast memory | 5.5 | 9.3 |
| 68020 at 100 MHz with fast memory | 6.6 | 14.2 |

The numbers are frames each second. The enhanced slave draws more detail in these
numbers (with the detail of the original, it draws 10.6 and 15.4). The game itself draws 17.2 frames each second at
most. The game adjusts its simulation to the frame time, so the speed of objects does not
change.

The picture shows the launch pad in the running demo, with the original slave and with
the enhanced slave.

![Comparison of the original slave and the enhanced slave](images/shuttle/pair.png)

Technical details: [`shuttle/README.md`](shuttle/README.md).

## Simulcra

The original slave puts the whole game in chip memory. An accelerator card reads chip
memory only at about the speed of an Amiga 500. So the game draws about 10 frames each
second on an Amiga 500, and also on a much faster Amiga.

The enhanced slave does these things:

- It moves the game engine to fast memory, where a fast CPU can run it at full speed.
- It gives the game fast memory for its own data.
- It keeps the game at the speed of an Amiga 500. The game world changes 20 times each
  second on every machine.
- It draws as many frames as the machine can. Between two changes of the game world it
  puts the camera and all objects at the positions in between, so the movement is smooth.
- It draws the ground 1.8 times as far ahead.
- It opens the map view faster: without the fades, and without the draw of empty parts
  of the map.

Frame rates measured in the FS-UAE emulator, in the first level:

| Machine | Original slave | Enhanced slave |
|---|---|---|
| Amiga 500 (68000) | 10 | 10 |
| 68020 at 33 MHz with fast memory | 10 | 29 to 44 |

The numbers are frames each second. The gain needs a 68020 or better and fast memory.

The picture shows the original slave and the enhanced slave at the same place of the
first level, with the same direction of view. The enhanced slave draws the ground further
ahead.

![Comparison of the original slave and the enhanced slave](images/simulcra/pair.png)

If the icon of the game has the tooltype `NoCache`, remove it.

The options of the original slave still work.

Technical details: [`simulcra/README.md`](simulcra/README.md).

## Thunderstrike

The original game does one step of the game world for each frame that it draws, and the
original slave runs the game from chip memory. An accelerated Amiga therefore gets only
a few more frames each second than an Amiga 500.

The enhanced slave does these things on a 68020 or better with fast memory:

- It runs the game program from fast memory.
- The game draws the 3D view into fast memory with the CPU, instead of using the blitter.
- It keeps the game at one speed. The game world changes 8.33 times each second on
  every fast machine, on PAL and on NTSC. That is the speed of the original slave on an
  accelerated Amiga. If a frame takes too long, the step rate stays and the frame rate
  goes down.
- It draws as many frames as the machine can. Between two changes of the game world it
  puts the camera and all objects at the positions in between, so the movement is smooth.

Frame rates measured in the FS-UAE emulator, in the opening scene of the first round:

| Machine | Original slave | Enhanced slave |
|---|---|---|
| Amiga 500 (68000) | 5.5 | 5.5 |
| 68020 at 33 MHz with fast memory | 8.5 | 33 |
| 68020 at 100 MHz with fast memory | 8.3 | 47 to 50 |

The numbers are frames each second. An Amiga 500 gets no higher frame rate.

The option of the original slave still works.

Technical details: [`thunderstrike/README.md`](thunderstrike/README.md).

## Build

You only need this section if you want to change a slave. To play, use the files in
`dist`.

The slaves are built on Debian Linux. The repository needs no other project. One script
installs the toolchain in the directory `toolchain/`:

```sh
sudo apt install build-essential wget lhasa
tools/setup              # run once: downloads and installs the toolchain
tools/build powermonger  # build one game into dist/
```

`tools/setup` downloads three things:

- the vasm assembler, as source from <http://sun.hasenbraten.de/vasm/>, and compiles it
- the WHDLoad developer archive from <https://whdload.de/>
- the Amiga include files (NDK 3.2) from <https://aminet.net/package/dev/misc/NDK3.2>

If a download fails, the script prints the address and the file name. The vasm site can
refuse the download tool. Then get the file with a browser, save it under that name in
`toolchain/downloads/` and run `tools/setup` again.

688 Attack Sub needs more steps before `tools/build 688`: two Python packages and
pictures from your own PC version of the game. [`688/README.md`](688/README.md) has the
steps. Shuttle needs data files from your own PC version of the game before
`tools/build shuttle`. [`shuttle/README.md`](shuttle/README.md) has the steps.
`tools/build` with no name builds all games, and stops at a game if its PC files are
missing.

The repository contains no game data. Each game directory has a `README.md` that lists
what the builder must supply and describes the build of that game.

To test a slave, copy it to an installed game on a real Amiga or in an emulator such as
FS-UAE. You supply the Kickstart ROM and WHDLoad.

## Rules for the slaves

Every slave in this repository follows these rules:

- The slave keeps the full credits of the author of the original slave.
- The enhancements add two lines at the end of the slave info: "Custom enhanced slave" and
  the URL of this repository. They name no person other than in the URL,
  because an AI wrote them. The AI needed a lot of guidance from a person on what to
  write and how to write it, but that guidance does not make the person an author.
- The enhanced features are always on. The slave needs no custom tooltype to turn them on.
- The options of the original slave stay as they are.

## Rules for the game-specific README.md

Each game directory has one document, its `README.md`. A game has no other document. The
root `README.md` describes each game for a person who only wants to play. The `README.md`
of the game has all technical information.

Every game `README.md` has these sections, with these headings, in this order:

| Heading | Content |
|---|---|
| Title and introduction | the game, the original slave and its version, and how paths are written |
| What the slave changes | each change that a player sees, compared with the original slave |
| Install | how to replace the slave of an installed game |
| Supported game versions | the versions of the game that the slave accepts, and how to identify them |
| Limits | what the slave does not do, and the known disadvantages |
| Build | the build commands, "What the builder must supply", the test builds and the steps that only this game needs |
| Test | how to try a slave, what was tested, and what was not tested |
| Game internals | how the game program works: addresses, data and file formats |
| How the slave works | each patch and each routine of the slave |
| Measurements | measured numbers, with the machine and the method |
| Files | a table of the files in the game directory |
| Credits | the authors of the original slave, with a link to the original install package. Do not copy its ReadMe or history: link to it. |

The subsections below these headings are free. If a game has nothing for a section, keep
the heading and say so in one sentence.
