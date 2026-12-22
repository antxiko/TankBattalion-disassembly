# Los mapas

De las 16 rondas, doce se reparten seis mapas y las otras cuatro no tienen paredes. Cada mapa son 22 filas de 24 casillas, un bit por
casilla: 66 bytes (`pinta_mapa`, 0x451A). Todos los bits a 1 son el mismo ladrillo entero. El muro que rodea el
águila se pinta aparte, también en las rondas sin paredes (`muro_base`, 0x4552).

Aquí van las pantallas al empezar cada una, a su tamaño real, dibujadas desde la ROM (`formatos.vram_ronda`) y
cotejadas con lo que el cartucho deja en la VRAM en las 16 rondas; solo se han añadido el águila y el jugador.

| | |
|---|---|
| ![Ronda 1](../imagenes/ronda_01.png) | ![Ronda 2](../imagenes/ronda_02.png) |
| Ronda 1 | Rondas 2, 12 y 14 |
| ![Ronda 3](../imagenes/ronda_03.png) | ![Ronda 4](../imagenes/ronda_04.png) |
| Rondas 3, 7, 11 y 15, sin paredes | Rondas 4 y 9 |
| ![Ronda 5](../imagenes/ronda_05.png) | ![Ronda 6](../imagenes/ronda_06.png) |
| Rondas 5, 10 y 13 | Ronda 6 |
| ![Ronda 8](../imagenes/ronda_08.png) | |
| Rondas 8 y 16 | |

El color de los ladrillos cambia cada cuatro rondas y tiene cuatro valores (`color_ladrillo`, 0x456C), así que un
mapa que se repite sale de otro color. Desde la ronda 17 se vuelve al primero.

## El mapa que no sale

![El mapa sin uso](../imagenes/mapa_sin_uso.png)

Entre el mapa de la ronda 5 y el de la 6 hay otro entero, en 0x483A, con sus 22 filas y su hueco para el águila.
La tabla de las rondas (0x4709) no apunta a él: no se ve nunca. Aquí está dibujado como lo pintaría el juego, con los
colores de la ronda 1.

## Los ladrillos

[![Los ladrillos y el águila](../imagenes/ladrillos.png)](../imagenes/ladrillos_1x1.png)

Un ladrillo se rompe por mitades y luego por cuartos. El juego tiene nueve dibujos (0x38 a 0x40): entero, las cuatro
mitades y los cuatro cuartos. Un disparo mira las dos casillas que tiene delante, porque va por en medio de las dos
que ocupa el tanque (`toca_pared`, 0x5D3B), y una tabla de 10 x 10 dice, para esa pareja de ladrillos y ese rumbo, a
cuáles da (0x5E47). Otra dice en qué se quedan (0x5E27): a uno entero le quita la mitad que mira al disparo; a uno
medio, otra mitad, o desaparece; un cuarto desaparece.

El ladrillo no cambia al recibir el disparo sino 24 cuadros después, cuando se apaga la chispa
(`rompe_3`, 0x5F7B).
