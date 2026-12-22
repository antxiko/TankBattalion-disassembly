# Secrets and bugs

What the code does differently from what it seems, and what is in the ROM and never used. Each with its address; most
are checked in `tests/test_listado.py`.

## A map that never shows

At 0x483A there is a complete map that none of the 16 rounds points to. It is drawn in [THE MAPS](THE-MAPS.html).

## "Tank Batalion"

The name the cartridge carries in its header (0x4012) is misspelt, with a single T: "Tank Batalion 1". It is never
shown on screen.

## Randomness always starts the same

The random seed (0xE014) is cleared at power-on with the rest of the RAM, and only moves on when somebody asks for a
number (`azar`, 0x56D5). Nobody does on the title, so it does not matter how long you take to start: the first game
after power-on always begins with the same numbers, and if the player does the same, so do the enemies.

## Two missing instructions

The sound engine checks twice whether the explosion is playing with `ld a,(0xEA07)` and then jumps on the result, but
on the Z80 an `ld` does not change the flags: an `and a` is missing after it.

- In `sonido_ruido` (0x58FD) it should pick one of two noises, one for the explosion and one for the shot. The same
  one always comes out, period 0x1E; the other, 0x14 (0x5907), is never heard.
- In `paso_salida` (at 0x59A7) it should leave the explosion noise on if it was still playing. Instead, any sound that
  ends turns it off (0xE911). It is hardly ever noticeable, because the noise flag of the shot (0xE910) stays on from
  the first shot until the next round.

## Seven enemies in six places

The tables ask for up to 7 enemies at once (0x4920), but there are only six slots (`sale_hueco`, 0x4A5F). The seventh
waits until there is room.

## 5,000 points, now you see them

The sign with the points of an enemy stays for 24 frames for classes 1 and 2, but only 8 for class 3: the step that
keeps it up (`estalla_5`, 0x5F56) only looks for those two classes. The highest prize in the game is the one shown
for the shortest time.

## The fast shot scores more

Points do not depend on distance, but on the frames the shot spends in the air (`premio`, 0x5C85). With the second
upgrade it moves 5 pixels per frame instead of 2, and the same place pays more.

## One second without new enemies

At 20, 40 and 60 seconds into the round the tables change, and for that whole second the waiting count is put back to
three frames before the end (`dificultad_adelanta`, 0x4651). It never gets there, and when the second is over one
comes out at once, if there is room.

## Leftovers

- "@@@@@" and "SCORE" in ASCII (0x4104): the game uses no ASCII letters.
- Three extra rows after the map of round 2 (0x47AD), with the wall of the eagle repeated.
- Two bits of code after a jump, which nobody reaches (0x4B6E and 0x5BAA).
- 18 bytes of 0xFF at the end (0x5FEE): that is all that was left free.
