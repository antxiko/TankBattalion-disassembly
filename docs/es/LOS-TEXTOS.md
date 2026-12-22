# Los textos

Todos los textos de la ROM, leídos con `tools/formatos.py` (`textos`). Ya están en inglés; aquí van con su
traducción. No están en ASCII: cada uno es una ficha con cuántos caracteres son, el primero y la casilla donde va
(`pinta_textos`, 0x4503). El logotipo de namcot es otra ficha más (0x46B6), y el del juego va en ladrillos (0x49A4).

| Dirección | Original | Castellano | Dónde |
|---|---|---|---|
| 0x46AA | SCORE | PUNTOS | título: los puntos |
| 0x46AE | HI-SCORE | RÉCORD | título: el récord |
| 0x46B2 | PUSH SPACE KEY | PULSA LA BARRA ESPACIADORA | título |
| 0x46BA | (C) 1980 1984 NAMCO LTD. | (C) 1980 1984 NAMCO LTD. | título |
| 0x46C2 | ALL RIGHTS RESERVED | TODOS LOS DERECHOS RESERVADOS | título |
| 0x46C7 | HI- | RÉCORD (primera mitad) | panel |
| 0x46CB | SCORE | RÉCORD (segunda mitad) | panel |
| 0x46CF | SCORE | PUNTOS | panel |
| 0x46D3 | ROUND | RONDA | panel |
| 0x46ED | GAME OVER | FIN DE LA PARTIDA | en medio del campo |
