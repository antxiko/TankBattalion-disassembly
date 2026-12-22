# Tank Battalion - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Tank Battalion** (Namcot, 1984) para MSX: un cartucho de 8 KB.

- **100 %** del binario explicado: 5.452 bytes de código y 2.740 de datos con nombre; ni un byte sin asignar.
- **50,2 %** de las instrucciones comentadas, 341 rutinas y etiquetas.
- El listado se reensambla en el volcado **byte a byte** (`make verify`).
- Todas las imágenes y sonidos salen de leer la ROM o de ejecutarla en un Z80 escrito en Python (`make imagenes`, `make gif`, `make musica`); los mapas, los gráficos, las tablas de dificultad y las melodías leídos de la ROM se cotejan con el cartucho en marcha.
- Un mapa completo que ninguna ronda usa, un nombre mal escrito en la cabecera y dos instrucciones que faltan en el motor de sonido están en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).

La web: <https://antxiko.github.io/TankBattalion-disassembly/es/>
(en inglés: <https://antxiko.github.io/TankBattalion-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `tankbattalion.rom` (sha1 `5bbcbd47...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de Namco (Bandai Namco) y de quien tenga sus derechos. La licencia de `LICENSE` cubre solo las herramientas, comentarios, análisis y documentación de aquí. Ver [AVISO-LEGAL.md](AVISO-LEGAL.md).
