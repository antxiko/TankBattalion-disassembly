# The game

[![The title](imagenes/titulo.png)](imagenes/titulo_1x1.png)

The title is not a screenshot: it is the VRAM left by `titulo` (0x411D), read from the ROM with
`tools/formatos.py` (`vram_titulo`) and checked byte by byte against the running cartridge. The logo is made of the
same bricks as the walls of the game (0x49A4).

## Controls

The cursor keys or either of the two joysticks move the tank; SPACE, Z, X or the buttons fire
(`lee_mandos`, 0x5644). STOP pauses, only during a game. On a diagonal, the last straight direction asked for is used
(`mueve_tanque`, 0x4C59).

Each press is one shot; if held down, another one comes out every 12 frames, as long as none is still in the air
(`dispara_jugador`, 0x4AEA).

## A game

You have to destroy the 20 tanks of the round, which come in through the two top corners, before they hit you or
destroy the eagle.

![A game, played in our emulator](imagenes/partida.gif)

The GIF is a real game: the cartridge runs in our Z80 and `tools/guion.py` plays it with the rules in the listing.
It reads the tanks (0xE300 and 0xE340) and the shots (0xE440) from RAM and looks for a way to a place with an enemy
in line without crossing any shot. It is the first 1,800 frames of round 1: nine tanks destroyed, none lost and the
first upgrade.

## The three enemy tanks

Every round brings the same ones in the same order (0x4704):

| Class | Which | Colour | Its shot, in pixels per frame | Takes |
|---|---|---|---|---|
| 1 | the other 17 | light blue | 1 | one shot |
| 2 | the 7th and the 13th | flashes through four | 2 | one shot |
| 3 | the 20th | depends on what it has left | 4 | round / 2 + 1 shots, 6 at most |

All three move at the same speed: half a tile every eight frames. The player goes twice as fast
(`turno`, 0x4FA6), and the player's shot moves 2 pixels per frame.

## The points

An enemy is worth more the closer it is hit, and more head-on than from the side or behind (`premio`, 0x5C85).
Head-on means that the shot travels opposite to the way the tank faces. What is measured is not the distance but the
frames the shot has been flying:

| | under 9 | 9 to 39 | 40 to 69 | 70 or more |
|---|---|---|---|---|
| class 1, head-on | 800 | 300 | 150 | 60 |
| class 1, side or behind | 300 | 150 | 60 | 30 |
| class 2, head-on | 1,600 | 800 | 300 | 150 |
| class 2, side or behind | 800 | 300 | 150 | 60 |
| class 3, head-on | 5,000 | 1,600 | 800 | 300 |
| class 3, side or behind | 1,600 | 800 | 300 | 150 |

Each shot taken by the class 3 tank also gives 300 points (`da_enemigo`, 0x5BCF).

## The tank upgrade

Only class 2 tanks give it, and only depending on how they are hit (`premio_mejora`, 0x5CBA):

- the **first**, with a head-on hit under 40 frames of flight, or from the side or behind under 9: from then on two
  of your shots can be in the air;
- the **second**, if you already have the first, only head-on and under 9 frames: the shot goes from 2 to 5 pixels
  per frame.

While the tank changes, for two seconds, everything stops and the enemy shots disappear (`mejora`, 0x439A). The
upgrade carries over from round to round and is lost with the tank. If you reach the second one and lose the tank,
you cannot earn another until the next round (0xE022).

## The eagle

It takes one shot per round: the first changes its colour and the second blows it up and ends the game, however many
tanks you have left (`da_base`, 0x5BBC). Your own shots count too.

## Lives

You start with three tanks and a high score of 30,000 (`partida`, 0x4110). There is one more tank at 30,000 points,
another at 70,000 and then every 70,000, up to 980,000 (`mira_vida_extra`, 0x57D8).

After losing a tank the round goes on: the walls stay broken, the enemies already destroyed do not come back and the
ones that were on screen join the queue again (`otra_vez`, 0x42A2).

## The rounds

Each round picks one set from each of six tables (0x4900 and 0x4920): how many enemies there can be at once, how long
between one and the next, whether they go straight or change heading, how much they fire and how much they chase. Five
change with time, at 20, 40 and 60 seconds into the round, and the sixth, how eager they are to chase, with the
enemies left (`dificultad_ahora`, 0x45F3).

| Round | Enemies at once at the start | Frames between them | They chase at the start, out of 256 | They fire when in line with the eagle, out of 256 |
|---|---|---|---|---|
| 1 | 3 | 180 | 32 | 24 |
| 2 | 3 | 120 | 48 | 24 |
| 4 | 6 | 60 | 240 | 56 |
| 8 | 6 | 60 | 240 | 144 |
| 14 | 6 | 60 | 240 | 255 |

Rounds 3, 7, 11 and 15 have no walls, and in them the enemies chase and aim as little as in round 1. From round 17 the maps repeat and the difficulty is
that of rounds 9 to 16.
