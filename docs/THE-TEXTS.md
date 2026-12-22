# The texts

Every text in the ROM, read with `tools/formatos.py` (`textos`). They are already in English; the Spanish page
translates them. They are not ASCII: each one is a record with how many characters there are, the first one and the
tile where it goes (`pinta_textos`, 0x4503). The namcot logo is one more record (0x46B6), and that of the game is
made of bricks (0x49A4).

| Address | Original | Meaning | Where |
|---|---|---|---|
| 0x46AA | SCORE | SCORE | title: the score |
| 0x46AE | HI-SCORE | HI-SCORE | title: the high score |
| 0x46B2 | PUSH SPACE KEY | PUSH THE SPACE KEY | title |
| 0x46BA | (C) 1980 1984 NAMCO LTD. | (C) 1980 1984 NAMCO LTD. | title |
| 0x46C2 | ALL RIGHTS RESERVED | ALL RIGHTS RESERVED | title |
| 0x46C7 | HI- | HI- (first half of HI-SCORE) | panel |
| 0x46CB | SCORE | SCORE (second half of HI-SCORE) | panel |
| 0x46CF | SCORE | SCORE | panel |
| 0x46D3 | ROUND | ROUND | panel |
| 0x46ED | GAME OVER | GAME OVER | in the middle of the field |
