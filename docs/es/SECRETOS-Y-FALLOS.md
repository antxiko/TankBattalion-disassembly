# Secretos y fallos

Lo que el código hace distinto de lo que parece, y lo que está en la ROM y no se usa. Cada cosa con su dirección; casi
todas se comprueban en `tests/test_listado.py`.

## Un mapa que no sale

En 0x483A hay un mapa entero al que no apunta ninguna de las 16 rondas. Está dibujado en
[LOS MAPAS](LOS-MAPAS.html).

## "Tank Batalion"

El nombre que lleva el cartucho en la cabecera (0x4012) está mal escrito, con una sola T: "Tank Batalion 1". No se ve
en pantalla.

## El azar siempre empieza igual

La semilla del azar (0xE014) se pone a cero al encender, con el resto de la RAM, y solo avanza cuando alguien pide un
número (`azar`, 0x56D5). En el título no lo pide nadie, así que da igual cuánto se tarde en empezar: la primera
partida tras encender arranca siempre con los mismos números, y si el jugador hace lo mismo, los enemigos también.

## Dos instrucciones que faltan

El motor de sonido mira dos veces si está sonando la explosión con `ld a,(0xEA07)` y salta según el resultado, pero en
el Z80 un `ld` no cambia las banderas: falta un `and a` detrás.

- En `sonido_ruido` (0x58FD) debía elegir entre dos ruidos, uno para la explosión y otro para el disparo. Siempre
  sale el mismo, el periodo 0x1E; el otro, 0x14 (0x5907), no se oye nunca.
- En `paso_salida` (en 0x59A7) debía dejar el ruido de la explosión si esta seguía sonando. En vez de eso, cualquier
  sonido que acaba lo quita (0xE911). Casi nunca se nota, porque el aviso de ruido del disparo (0xE910) se queda
  puesto desde el primer disparo hasta la ronda siguiente.

## Siete enemigos en seis sitios

Las tablas piden hasta 7 enemigos a la vez (0x4920), pero solo hay seis fichas (`sale_hueco`, 0x4A5F). El séptimo
espera a que haya sitio.

## Los 5.000 puntos, visto y no visto

El letrero con los puntos de un enemigo se ve 24 cuadros si es de clase 1 o 2, pero solo 8 si es de clase 3: el paso
que lo mantiene (`estalla_5`, 0x5F56) solo mira esas dos clases. El premio más alto del juego es el que menos se ve.

## El disparo rápido da más puntos

Los puntos no van por la distancia, sino por los cuadros que el disparo pasa en el aire (`premio`, 0x5C85). Con la
segunda mejora va a 5 puntos por cuadro en vez de 2, y desde el mismo sitio se cobra más.

## Un segundo sin enemigos nuevos

A los 20, 40 y 60 segundos de ronda cambian las tablas, y durante ese segundo entero la cuenta de la espera se
vuelve a poner tres cuadros antes del final (`dificultad_adelanta`, 0x4651). No llega nunca, y al acabar el segundo
sale uno enseguida, si caben más.

## Lo que sobra

- "@@@@@" y "SCORE" en ASCII (0x4104): el juego no usa letras ASCII.
- Tres filas de más detrás del mapa de la ronda 2 (0x47AD), con el muro del águila repetido.
- Dos trozos de código tras un salto, a los que no llega nadie (0x4B6E y 0x5BAA).
- 18 bytes a 0xFF al final (0x5FEE): es todo lo que quedaba libre.
