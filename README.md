# Enhanced WHDLoad slaves: 688 Attack Sub and Powermonger

This repository has improved WHDLoad slaves for Amiga games. A slave is the small file
that lets WHDLoad run a game from a hard disk. Each slave here is the original slave of
the game with extra features.

| Game | Slave file | Based on | What the enhanced slave adds |
|---|---|---|---|
| 688 Attack Sub | `dist/688AttackSub.slave` | [688 Attack Sub slave 1.2](https://www.whdload.de/games/688AttackSub.html) by JOTD | the graphics of the PC VGA version |
| Powermonger | `dist/Powermonger.slave` | [Powermonger slave 1.4.1](https://www.whdload.de/games/Powermonger.html) by Wepl and Paraj | a much higher frame rate on fast Amigas |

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
| `688/`, `powermonger/` | one directory for each game: source and one `README.md` |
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

The original game does one step of the game world for each picture that it draws. So on
a faster Amiga the whole game runs too fast, and on a slow Amiga the picture updates
only a few times each second.

The enhanced slave separates the two. The game world always runs at the speed of an
Amiga 500. The machine draws as many pictures as it can between the steps of the world.
The result is a much higher frame rate on an accelerated Amiga, with the game speed that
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
steps. `tools/build` with no name builds all games, and stops at 688 if those pictures are
missing.

The repository contains no game data. Each game directory has a `README.md` that lists
what the builder must supply and describes the build of that game.

To test a slave, copy it to an installed game on a real Amiga or in an emulator such as
FS-UAE. You supply the Kickstart ROM and WHDLoad.

## Rules for the slaves

Every slave in this repository follows these rules:

- The slave keeps the full credits of the author of the original slave.
- The enhancements have one credit line: "Enhanced slave version". They name no person,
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
