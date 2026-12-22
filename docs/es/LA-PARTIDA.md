# La partida

[![El título](../imagenes/titulo.png)](../imagenes/titulo_1x1.png)

El título no es una captura: es la VRAM que deja `titulo` (0x411D), leída de la ROM con `tools/formatos.py`
(`vram_titulo`) y cotejada byte a byte con el cartucho en marcha. El logotipo está hecho con los mismos ladrillos
que las paredes del juego (0x49A4).

## Los mandos

Los cursores o cualquiera de los dos mandos mueven el tanque; ESPACIO, Z, X o los botones disparan
(`lee_mandos`, 0x5644). STOP hace pausa, solo durante la partida. Con una diagonal vale la última dirección recta
que se pidió (`mueve_tanque`, 0x4C59).

Cada pulsación es un disparo; si se mantiene apretado, sale otro cada 12 cuadros, siempre que no quede uno en el
aire (`dispara_jugador`, 0x4AEA).

## Una partida

Hay que destruir los 20 tanques de la ronda, que salen por las dos esquinas de arriba, sin que den al jugador ni
destruyan el águila.

![Una partida jugada en nuestro emulador](../imagenes/partida.gif)

La GIF es una partida de verdad: el cartucho corre en nuestro Z80 y `tools/guion.py` la juega con las reglas del
listado. Lee en la RAM los tanques (0xE300 y 0xE340) y los disparos (0xE440), y busca el camino a un sitio
desde el que tenga un enemigo en línea sin cruzarse con ningún disparo. Son los primeros 1.800 cuadros de la ronda
1: nueve tanques destruidos, ninguno perdido y la primera mejora.

## Los tres tanques enemigos

En todas las rondas salen los mismos y en el mismo orden (0x4704):

| Clase | Cuáles | Color | Su disparo, en puntos por cuadro | Aguanta |
|---|---|---|---|---|
| 1 | los otros 17 | azul claro | 1 | un disparo |
| 2 | el 7 y el 13 | parpadea entre cuatro | 2 | un disparo |
| 3 | el 20 | según lo que le quede | 4 | ronda / 2 + 1 disparos, 6 como mucho |

Los tres andan igual de rápido: media casilla cada ocho cuadros. El jugador va al doble (`turno`, 0x4FA6) y su
disparo avanza 2 puntos por cuadro.

## Los puntos

Un enemigo vale más cuanto más cerca se le da, y más de frente que de lado o por detrás (`premio`, 0x5C85). De
frente es que el disparo va en sentido contrario al que mira el tanque. Lo que se mide no es la distancia, sino los
cuadros que ha volado el disparo:

| | menos de 9 | 9 a 39 | 40 a 69 | 70 o más |
|---|---|---|---|---|
| clase 1, de frente | 800 | 300 | 150 | 60 |
| clase 1, de lado o por detrás | 300 | 150 | 60 | 30 |
| clase 2, de frente | 1.600 | 800 | 300 | 150 |
| clase 2, de lado o por detrás | 800 | 300 | 150 | 60 |
| clase 3, de frente | 5.000 | 1.600 | 800 | 300 |
| clase 3, de lado o por detrás | 1.600 | 800 | 300 | 150 |

Cada disparo que aguanta el de clase 3 da además 300 puntos (`da_enemigo`, 0x5BCF).

## La mejora del tanque

Solo la dan los de clase 2, y solo según cómo se les dé (`premio_mejora`, 0x5CBA):

- la **primera**, dándole de frente con menos de 40 cuadros de vuelo, o de lado o por detrás con menos de 9: ya
  puede haber dos disparos propios en el aire;
- la **segunda**, si ya se lleva la primera, solo de frente y con menos de 9 cuadros: el disparo pasa de 2 a 5
  puntos por cuadro.

Mientras el tanque se transforma, dos segundos, todo se para, y los disparos enemigos desaparecen
(`mejora`, 0x439A). La mejora pasa de una ronda a otra y se pierde con el tanque. Quien llega a la segunda y pierde
el tanque no puede ganar otra hasta la ronda siguiente (0xE022).

## El águila

Aguanta un disparo por ronda: con el primero cambia de color y con el segundo estalla y se acaba la partida, queden
los tanques que queden (`da_base`, 0x5BBC). Los disparos propios también cuentan.

## Vidas

Se empieza con tres tanques y un récord de 30.000 (`partida`, 0x4110). Hay un tanque más a los 30.000 puntos, otro a
los 70.000 y luego cada 70.000, hasta los 980.000 (`mira_vida_extra`, 0x57D8).

Al perder un tanque la ronda sigue: las paredes se quedan rotas, los enemigos destruidos no vuelven y los que había
en pantalla se ponen otra vez a la cola (`otra_vez`, 0x42A2).

## Las rondas

Cada ronda elige un juego de cada una de seis tablas (0x4900 y 0x4920): cuántos enemigos puede haber a la vez, cuánto
se espera entre uno y otro, si van rectos o cambian de rumbo, cuánto disparan y cuánto persiguen. Cinco cambian con
el tiempo, a los 20, 40 y 60 segundos de ronda, y la sexta, las ganas de perseguir, con los enemigos que quedan
(`dificultad_ahora`, 0x45F3).

| Ronda | Enemigos a la vez al empezar | Cuadros entre uno y otro | Persiguen al empezar, de 256 veces | Disparan si están en línea con el águila, de 256 |
|---|---|---|---|---|
| 1 | 3 | 180 | 32 | 24 |
| 2 | 3 | 120 | 48 | 24 |
| 4 | 6 | 60 | 240 | 56 |
| 8 | 6 | 60 | 240 | 144 |
| 14 | 6 | 60 | 240 | 255 |

Las rondas 3, 7, 11 y 15 no tienen paredes, y en ellas los enemigos persiguen y apuntan tan poco como en la 1. Desde la 17, los mapas se repiten y la
dificultad es la de las rondas 9 a 16.
