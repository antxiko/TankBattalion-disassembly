# Los dibujos

## Los tanques

[![Los seis tanques](../imagenes/tanques.png)](../imagenes/tanques_1x1.png)

De arriba abajo: el jugador, el jugador con la primera y la segunda mejora, y los enemigos de clase 1, 2 y 3. Las
clases 1 y 2 usan el mismo dibujo (0x55A4) y solo cambian de color. El de la clase 2 cambia cada ocho cuadros entre
cuatro (0x49FA); el de la 3 dice los disparos que le quedan: con uno es el 8, con dos el 9... y con seis el 5
(`cuadro_pinta`, 0x41F7).

En la ROM cada tanque son 32 bytes: 16 x 16 puntos mirando a la derecha. `monta_tanque` (0x50C5) lo gira tres veces
(`gira_90`, 0x5191) y hace además las versiones a medio paso, corridas cuatro puntos: 40 caracteres por tanque.

Los tanques no son sprites: se pintan con caracteres, como las paredes. Por eso andan de cuatro en cuatro
puntos.

## Los sprites

[![Los sprites](../imagenes/sprites.png)](../imagenes/sprites_1x1.png)

- las tres chispas de un ladrillo que se rompe; en la ROM, un cuarto de cada una (8 bytes), y los otros tres
  salen de girarlo;
- el disparo, 3 x 3 puntos;
- los dos estallidos de un tanque, de 32 x 32: cuatro sprites, también un cuarto girado tres veces
  (`cuatro_giros_32`, 0x52B5);
- los puntos, de 30 a 5.000, hechos con unas cifras pequeñas que solo se usan aquí (0x5544).

![Un tanque de clase 1](../imagenes/estallido.gif)
![El de clase 3](../imagenes/estallido_c3.gif)
![El águila](../imagenes/estallido_aguila.gif)

Los tres estallidos, ampliados tres veces y a su velocidad: un tanque de clase 1, el de clase 3 y el águila. Primero el
tanque se convierte en un cráter hecho de caracteres; luego los sprites, pequeño, grande y pequeño otra vez, ocho
cuadros cada uno; y al final los puntos, o el águila en ruinas (`explosion`, 0x5EC7).

Cuando hay muchos sprites en una línea el VDP solo enseña cuatro. `pon_sprite` (0x56F3) llena la lista un cuadro
desde el principio y otro desde el final, para que no falten siempre los mismos.

## Los caracteres

[![Los caracteres de la partida](../imagenes/caracteres.png)](../imagenes/caracteres_1x1.png)
[![Los caracteres del título](../imagenes/caracteres_titulo.png)](../imagenes/caracteres_titulo_1x1.png)

Primero, los de la partida; después, los del título. Las letras se guardan una sola vez y dos listas dicen
cuál va en cada carácter (0x51A9 y 0x51FB), así que cada texto está ya escrito en caracteres seguidos: para poner un
rótulo basta con saber el primero y cuántos son (`pinta_textos`, 0x4503). Los de la partida se cargan encima de los
del título y no borran lo que no pisan: por eso queda ahí algún trozo de rótulo.
