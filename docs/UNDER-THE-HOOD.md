# Under the hood

## Rebuilding the ROM

The cartridge image is not distributed. With yours in the root as `tankbattalion.rom` (8,192 bytes, sha1
`5bbcbd47f05a2742cfb0cad88856eb2df6e469fe`):

    make comprueba    # the sha256 of the dump
    make              # tracing, listing, byte-for-byte reassembly and checks
    make test         # the tests
    make imagenes     # the pictures of the site (needs PIL)
    make gif          # the GIFs played (needs PIL)
    make musica       # the MP3s (needs lameenc)
    make web          # the pages, with Jekyll

`make verify` reassembles `src/tankbattalion.asm` with pasmo and compares it with the ROM: it must come out identical
byte for byte. `make sanity` checks what reassembly cannot see: that no byte declared as data is being read as code,
that no entry point falls in a data area and that not one byte is left unassigned.

## The numbers

| | |
|---|---|
| bytes of code | 5,452 |
| bytes of data, named | 2,740 |
| bytes unidentified | 0 |
| instructions | 2,999 |
| instructions commented | 1,505 (50.2%) |
| routines and labels | 341 (none under 10% commented) |

They come from `make sanity` and `make densidad`, and `tests/test_web.py` checks that the front page and this one say
the same as the listing.

## Three coroutines

The program is three tasks taking turns, each with its own 64-byte stack:

- the **game** (`partida`, 0x4110), with the title and the game frame;
- the **sound** (`sonido`, 0x58A6);
- the **referee** (`arbitro`, 0x4248), which watches whether the eagle has been destroyed, the player hit or the
  enemies finished, and handles the waits, the change of round and GAME OVER.

`crea_corrutina` (0x40CF) starts one, `sigue_corrutina` (0x40DE) resumes it and `cede` (0x40E8) goes back to whoever
called it. The bottom of each stack holds the stack of the other side, and `cede` finds it by rounding its own down to
a multiple of 64. So a two-second wait is a loop of 120 `cede` (`espera_120`, 0x4390), with no counters or states.

The interrupt (`interrupcion`, 0x4070) never returns: it sets the stack from the top, gives the sound a step, reads
the controls and, if not paused, sends the sprites to VRAM and gives the game a step.

## One map, two addresses

The screen is SCREEN 1, with the name table at VRAM 0x2C00, and the game keeps a copy in RAM, at 0xEC00. That is no
accident: the VDP only looks at 14 bits of the address, and the low 14 of 0xEC00 are 0x2C00. With the same address in
HL, `ld (hl),a` writes RAM and the call to WRTVRM writes VRAM (`pinta_forma`, 0x455B). The colours (0xEF80) and the
sprites (0xEF00) do the same.

That copy is also the collision map: a tank can go through if the tiles ahead are zero (`mira_alrededor`, 0x4E1F), and
the tanks themselves, being characters, get in each other's way with no extra code.

## How the enemies think

Only one tank moves in each frame: out of every eight, two are the player's and six the enemies' (`turno`, 0x4FA6).
When its turn comes, the enemy picks a heading (`piensa_enemigo`, 0x4D10):

1. At random, depending on the round and the enemies left, it chases or not.
2. If it chases, it goes for the player or for the eagle: for the player, those in the three even slots; for the
   eagle, the other three, and all of them once 16 have come out. Depending on where the target lies there are eight
   orders in which to try the four headings (0x4EFB); turning back is left for last.
3. If it does not chase, it goes straight on or tries an order at random. In rounds 4, 8, 12, 13, 14 and 16 it hardly
   ever goes straight on (16 times out of 256); in the others, nearly always (200 to 240).

If the player is on the top row, where they come out, they do not chase, and one time in eight they would rather go
down.

An enemy fires, at random, when it is in the same row or column as the player or the eagle
(`disparan_enemigos`, 0x4B2F), without checking for walls in between or whether it faces that way. Besides, every so
often one fires in turn (`dispara_por_turno`, 0x4B70). The class 3 tank does it 224 times out of 256.

## Help around the corners

The tank moves half a tile at a time and the gaps are exactly two tiles wide. If the player asks for a turn and there
is a wall, `esquina_casillas` (0x4CB1) looks at the two tiles on that side: if only the second is free, the gap is
coming and the tank goes straight on; if only the first is free and it is half-way through a step, it has gone past
and steps back (`esquina_vuelve`, 0x4CE7). It feels as if the tank slid into the gaps by itself.

## The RAM

| address | what is there |
|---|---|
| 0xE000 | high score (0xE001), score (0xE005), controls (0xE012), random seed (0xE014), round clock (0xE016) |
| 0xE030 | the round; 0xE04C, enemies to destroy; 0xE04D, tanks left |
| 0xE064 | the 20 enemies of the round: class and whether they are waiting, on screen or destroyed |
| 0xE100 | the difficulty right now; at 0xE110, the six tables of the round |
| 0xE300 | the player, the eagle (0xE320) and six enemies (0xE340), 32 bytes each |
| 0xE400 | the shots: two of the player's and eight of the enemies' (0xE440) |
| 0xE540 | the explosions: eight for tanks and eight for bricks (0xE5C0) |
| 0xE800 | the three stacks |
| 0xEA00 | the sound |
| 0xEC00 | the screen, tile by tile |

## The tools

- `tools/z80trace.py` traces the flow from the entry points in `src/tankbattalion.entries`; `tools/mkasm.py` writes
  the listing with the notes in `src/tankbattalion.notes`.
- `tools/cartucho_run.py` runs the cartridge on a Z80 written in Python, with the VDP in `tools/vdp.py`.
- `tools/formatos.py` reads the maps, the graphics, the difficulty, the points, the texts and the sounds from the ROM
  without running it; `tests/test_formatos.py` compares it with the running cartridge.
- `tools/guion.py` plays with the rules in the listing and `tools/escenas.py` records the GIFs; `tools/imagenes.py` and `tools/sonidos.py` make the
  pictures and the MP3s.
