# The maps

Of the 16 rounds, twelve share six maps and the other four have no walls. Each map is 22 rows of 24 tiles, one bit per tile: 66 bytes
(`pinta_mapa`, 0x451A). Every bit set is the same whole brick. The wall around the eagle is drawn separately, in the
open rounds too (`muro_base`, 0x4552).

These are the screens at the start of each one, at their real size, drawn from the ROM (`formatos.vram_ronda`) and
checked against what the cartridge leaves in VRAM in all 16 rounds; only the eagle and the player have been added.

| | |
|---|---|
| ![Round 1](imagenes/ronda_01.png) | ![Round 2](imagenes/ronda_02.png) |
| Round 1 | Rounds 2, 12 and 14 |
| ![Round 3](imagenes/ronda_03.png) | ![Round 4](imagenes/ronda_04.png) |
| Rounds 3, 7, 11 and 15, no walls | Rounds 4 and 9 |
| ![Round 5](imagenes/ronda_05.png) | ![Round 6](imagenes/ronda_06.png) |
| Rounds 5, 10 and 13 | Round 6 |
| ![Round 8](imagenes/ronda_08.png) | |
| Rounds 8 and 16 | |

The brick colour changes every four rounds and has four values (`color_ladrillo`, 0x456C), so a map that comes back
comes back in another colour. From round 17 it starts again.

## The map that never shows

![The unused map](imagenes/mapa_sin_uso.png)

Between the map of round 5 and that of round 6 there is another complete one, at 0x483A, with its 22 rows and its gap
for the eagle. The round table (0x4709) does not point to it: it is never seen. Here it is drawn as the game would
draw it, in the colours of round 1.

## The bricks

[![The bricks and the eagle](imagenes/ladrillos.png)](imagenes/ladrillos_1x1.png)

A brick breaks into halves and then into quarters. The game has nine drawings (0x38 to 0x40): whole, the four halves
and the four quarters. A shot looks at the two tiles in front of it, because it runs down the middle of the two the
tank takes up (`toca_pared`, 0x5D3B), and a 10 x 10 table says, for that pair of bricks and that heading, which ones
it hits (0x5E47). Another says what is left of them (0x5E27): a whole one loses the half facing the shot; a half one
loses another half, or goes; a quarter goes.

The brick does not change when it is hit but 24 frames later, when the spark goes out (`rompe_3`, 0x5F7B).
