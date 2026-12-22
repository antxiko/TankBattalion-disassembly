# Los mapas

De las 16 rondas, doce se reparten seis mapas y las otras cuatro no tienen paredes. Cada mapa son 22 filas de 24 casillas, un bit por
casilla: 66 bytes (`pinta_mapa`, 0x451A). Todos los bits a 1 son el mismo ladrillo entero. El muro que rodea el
águila se pinta aparte, también en las rondas sin paredes (`muro_base`, 0x4552).

Aquí van las pantallas al empezar cada una, a su tamaño real, dibujadas desde la ROM (`formatos.vram_ronda`) y
cotejadas con lo que el cartucho deja en la VRAM en las 16 rondas; solo se han añadido el águila, el jugador y la reserva.

| | | |
|---|---|---|
| ![Ronda 1](../imagenes/ronda_01.png) | ![Ronda 2](../imagenes/ronda_02.png) | ![Ronda 3](../imagenes/ronda_03.png) |
| Ronda 1 | Ronda 2 | Ronda 3 |
| ![Ronda 4](../imagenes/ronda_04.png) | ![Ronda 5](../imagenes/ronda_05.png) | ![Ronda 6](../imagenes/ronda_06.png) |
| Ronda 4 | Ronda 5 | Ronda 6 |
| ![Ronda 7](../imagenes/ronda_07.png) | ![Ronda 8](../imagenes/ronda_08.png) | ![Ronda 9](../imagenes/ronda_09.png) |
| Ronda 7 | Ronda 8 | Ronda 9 |
| ![Ronda 10](../imagenes/ronda_10.png) | ![Ronda 11](../imagenes/ronda_11.png) | ![Ronda 12](../imagenes/ronda_12.png) |
| Ronda 10 | Ronda 11 | Ronda 12 |
| ![Ronda 13](../imagenes/ronda_13.png) | ![Ronda 14](../imagenes/ronda_14.png) | ![Ronda 15](../imagenes/ronda_15.png) |
| Ronda 13 | Ronda 14 | Ronda 15 |
| ![Ronda 16](../imagenes/ronda_16.png) |  |  |
| Ronda 16 |  |  |

Los mapas se repiten así: la 2, la 12 y la 14; la 4 y la 9; la 5, la 10 y la 13; la 8 y la 16. La 1 y la 6 no se repiten, y
la 3, la 7, la 11 y la 15 no tienen paredes. El color de los ladrillos cambia cada cuatro rondas y tiene cuatro valores (`color_ladrillo`, 0x456C), así que un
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

![Un ladrillo que se rompe](../imagenes/ladrillo.gif)

El ladrillo no cambia al recibir el disparo sino 24 cuadros después, cuando se apaga la chispa
(`rompe_3`, 0x5F7B).
