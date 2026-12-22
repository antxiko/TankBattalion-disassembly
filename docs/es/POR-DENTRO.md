# Por dentro

## Rehacer la ROM

La imagen del cartucho no se distribuye. Con la tuya en la raíz como `tankbattalion.rom` (8.192 bytes, sha1
`5bbcbd47f05a2742cfb0cad88856eb2df6e469fe`):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # los tests
    make imagenes     # las imágenes de la web (necesita PIL)
    make gif          # las GIF jugadas (necesita PIL)
    make musica       # los MP3 (necesita lameenc)
    make web          # las páginas, con Jekyll

`make verify` reensambla `src/tankbattalion.asm` con pasmo y lo compara con la ROM: tiene que salir igual byte a byte.
`make sanity` comprueba lo que el reensamblado no ve: que ningún byte declarado como datos se esté leyendo como
código, que ningún punto de entrada caiga en una zona de datos y que no quede ni un byte sin asignar.

## Las cifras

| | |
|---|---|
| bytes de código | 5.452 |
| bytes de datos, con nombre | 2.740 |
| bytes sin identificar | 0 |
| instrucciones | 2.999 |
| instrucciones comentadas | 1.505 (50,2 %) |
| rutinas y etiquetas | 341 (ninguna por debajo del 10 % comentado) |

Las dan `make sanity` y `make densidad`, y `tests/test_web.py` comprueba que la portada y esta página dicen lo mismo
que el listado.

## Tres corrutinas

El programa son tres tareas que se turnan, cada una con su pila de 64 bytes:

- la **partida** (`partida`, 0x4110), con el título y el cuadro de juego;
- el **sonido** (`sonido`, 0x58A6);
- el **árbitro** (`arbitro`, 0x4248), que mira si han destruido el águila, si han dado al jugador o si no quedan
  enemigos, y lleva las esperas, el cambio de ronda y el GAME OVER.

`crea_corrutina` (0x40CF) arranca una, `sigue_corrutina` (0x40DE) la reanuda y `cede` (0x40E8) vuelve al que la llamó.
En el fondo de cada pila se guarda la del otro lado, y `cede` lo encuentra redondeando la suya a un múltiplo de 64.
Así, una espera de dos segundos es un bucle de 120 `cede` (`espera_120`, 0x4390), sin contadores ni estados.

La interrupción (`interrupcion`, 0x4070) no vuelve nunca: pone la pila desde arriba, da un paso al sonido, lee los
mandos y, si no hay pausa, manda los sprites a la VRAM y da un paso a la partida.

## Un mapa con dos direcciones

La pantalla es SCREEN 1, con la tabla de nombres en la VRAM 0x2C00, y el juego guarda una copia en la RAM, en 0xEC00.
No es casualidad: el VDP solo mira 14 bits de la dirección, y los 14 bajos de 0xEC00 son 0x2C00. Con la misma
dirección en HL, `ld (hl),a` escribe la RAM y la llamada a WRTVRM, la VRAM (`pinta_forma`, 0x455B). Los colores
(0xEF80) y los sprites (0xEF00) hacen lo mismo.

Esa copia es también el mapa de choques: un tanque puede pasar si las casillas de delante están a cero
(`mira_alrededor`, 0x4E1F), y los propios tanques, que son caracteres, se estorban solos.

## Cómo piensan los enemigos

En cada cuadro se mueve un solo tanque: de cada ocho, dos son del jugador y seis de los enemigos (`turno`, 0x4FA6).
Cuando le toca, el enemigo elige rumbo (`piensa_enemigo`, 0x4D10):

1. Al azar, según la ronda y los enemigos que queden, persigue o no.
2. Si persigue, va a por el jugador o a por el águila: a por el jugador, los de las tres fichas pares; a por el
   águila, los otros tres, y todos cuando ya han salido 16. Según por dónde cae, hay ocho órdenes en que probar los
   cuatro rumbos (0x4EFB); la media vuelta se deja para el final.
3. Si no persigue, sigue recto o prueba un orden al azar. En las rondas 4, 8, 12, 13, 14 y 16 casi nunca sigue recto
   (16 de 256 veces); en las demás, casi siempre (de 200 a 240).

Si el jugador se pone en la fila de arriba, donde salen, no lo persiguen, y una de cada ocho veces prefieren bajar.

Dispara el que está en la misma fila o columna que el jugador o el águila, al azar (`disparan_enemigos`, 0x4B2F), sin
mirar si hay paredes en medio ni si apunta hacia allí. Aparte, cada cierto tiempo dispara uno por turno
(`dispara_por_turno`, 0x4B70). El de clase 3 lo hace 224 de cada 256 veces.

## Una ayuda para doblar esquinas

El tanque anda de media en media casilla y los huecos son de dos casillas justas. Si el jugador pide girar y hay
pared, `esquina_casillas` (0x4CB1) mira las dos casillas de ese lado: si solo está libre la segunda, el hueco viene
ahora y el tanque sigue recto; si solo está libre la primera y va a medio paso, se ha pasado y vuelve atrás
(`esquina_vuelve`, 0x4CE7). Se nota como que el tanque entra solo en los huecos.

## La RAM

| dirección | qué hay |
|---|---|
| 0xE000 | récord (0xE001), puntos (0xE005), mandos (0xE012), semilla del azar (0xE014), reloj de la ronda (0xE016) |
| 0xE030 | la ronda; 0xE04C, enemigos por destruir; 0xE04D, tanques que quedan |
| 0xE064 | los 20 enemigos de la ronda: clase y si están por salir, en pantalla o destruidos |
| 0xE100 | la dificultad de este momento; en 0xE110, las seis tablas de la ronda |
| 0xE300 | el jugador, el águila (0xE320) y seis enemigos (0xE340), 32 bytes cada uno |
| 0xE400 | los disparos: dos del jugador y ocho de los enemigos (0xE440) |
| 0xE540 | las explosiones: ocho de tanque y ocho de ladrillo (0xE5C0) |
| 0xE800 | las tres pilas |
| 0xEA00 | el sonido |
| 0xEC00 | la pantalla, casilla a casilla |

## Las herramientas

- `tools/z80trace.py` traza el flujo desde los puntos de entrada de `src/tankbattalion.entries`; `tools/mkasm.py`
  escribe el listado con las notas de `src/tankbattalion.notes`.
- `tools/cartucho_run.py` ejecuta el cartucho en un Z80 escrito en Python, con el VDP de `tools/vdp.py`.
- `tools/formatos.py` lee de la ROM, sin ejecutarla, los mapas, los gráficos, la dificultad, los puntos, los textos y
  los sonidos; `tests/test_formatos.py` lo compara con el cartucho en marcha.
- `tools/guion.py` juega con las reglas del listado y `tools/escenas.py` graba las GIF; `tools/imagenes.py` y `tools/sonidos.py` hacen las
  imágenes y los MP3.
