# The graphics

## The tanks

[![The six tanks](imagenes/tanques.png)](imagenes/tanques_1x1.png)

From top to bottom: the player, the player with the first and the second upgrade, and the class 1, 2 and 3 enemies.
Classes 1 and 2 share the drawing (0x55A4) and differ only in colour. Class 2 changes every eight frames among four
(0x49FA); class 3 tells the shots it has left: with one it is colour 8, with two 9... and with six, 5
(`cuadro_pinta`, 0x41F7).

In the ROM each tank is 32 bytes: 16 x 16 pixels facing right. `monta_tanque` (0x50C5) rotates it three times
(`gira_90`, 0x5191) and also makes the half-step versions, shifted four pixels: 40 characters per tank.

The tanks are not sprites: they are drawn with characters, like the walls. That is why they move four pixels at a
time.

## The sprites

[![The sprites](imagenes/sprites.png)](imagenes/sprites_1x1.png)

- the three sparks of a breaking brick; the ROM holds a quarter of each (8 bytes), and the other three come from
  rotating it;
- the shot, 3 x 3 pixels;
- the two blasts of a tank, 32 x 32: four sprites, again a quarter rotated three times
  (`cuatro_giros_32`, 0x52B5);
- the points, from 30 to 5,000, made of small figures used only here (0x5544).

![A class 1 tank](imagenes/estallido.gif)
![The class 3 tank](imagenes/estallido_c3.gif)
![The eagle](imagenes/estallido_aguila.gif)

The three blasts, three times larger and at their own speed: a class 1 tank, the class 3 one and the eagle. First the
tank turns into a crater made of characters; then the sprites, small, large and small again, eight frames each; and
last the points, or the eagle in ruins (`explosion`, 0x5EC7).

When there are many sprites on a line the VDP shows only four. `pon_sprite` (0x56F3) fills the list from the start in
one frame and from the end in the next, so that the missing ones are not always the same.

## The characters

[![The characters of the game](imagenes/caracteres.png)](imagenes/caracteres_1x1.png)
[![The characters of the title](imagenes/caracteres_titulo.png)](imagenes/caracteres_titulo_1x1.png)

First, those of the game; then, those of the title. The letters are stored only once and two lists say
which one goes into each character (0x51A9 and 0x51FB), so every text is already written in consecutive characters: to
put up a sign it is enough to know the first one and how many there are (`pinta_textos`, 0x4503). Those of the game
are loaded over those of the title and do not wipe what they do not cover: that is why bits of old signs remain.
