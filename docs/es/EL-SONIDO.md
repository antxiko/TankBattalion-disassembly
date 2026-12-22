# El sonido

El sonido es una corrutina aparte (`sonido`, 0x58A6) que da un paso por cuadro, también en pausa. Hay once sonidos en
una tabla (0x5A25), cada uno con sus notas y su canal fijo; se piden poniendo un 1 en 0xEA00 + n y el motor lo quita
al acabar. Si dos coinciden en un canal, manda el que va después en la tabla.

Una nota es un byte: arriba, cuál de las doce, desde el la (0x5A0D); abajo, cuántas octavas sube. Un 0xD0 detrás cambia
la duración desde ahí, 0xC0 es silencio y 0xFF acaba (`nota_siguiente`, 0x59B3). Todas suenan igual: empiezan a volumen
14 y bajan uno por cuadro (`paso_volumen`, 0x598D).

Lo que sigue sale de ejecutar ese motor cuadro a cuadro con cada sonido pedido (`tools/sonidos.py`) y sintetizar lo
que escribe en el PSG. No está grabado de un MSX. Las notas leídas de la ROM se cotejan con lo que manda el motor.

| Sonido | Grabación |
|---|---|
| La salida de cada ronda, a tres canales, 288 cuadros; mientras suena, nadie se mueve (`musica_salida`, 0x43F0) | <audio controls src="../audio/salida.mp3"></audio> |
| El GAME OVER, a tres canales, 132 cuadros (`game_over`, 0x4310) | <audio controls src="../audio/final.mp3"></audio> |
| El disparo del jugador, canal A con ruido (`nace_disparo`, 0x4BE2) | <audio controls src="../audio/disparo.mp3"></audio> |
| Una explosión, canal B, solo ruido (`estalla_0`, 0x5EEF) | <audio controls src="../audio/explosion.mp3"></audio> |
| El motor del jugador, canal C: dos notas graves en cada paso (`mueve_motor`, 0x4C8E) | <audio controls src="../audio/motor.mp3"></audio> |
| La vida extra, canal C (`vida_suma`, 0x5801) | <audio controls src="../audio/vida_extra.mp3"></audio> |
| La mejora del tanque, canal C, una y otra vez mientras se transforma (`mejora`, 0x439A) | <audio controls src="../audio/mejora.mp3"></audio> |

Los disparos de los enemigos no suenan. El motor no tiene notas propias: son las dos últimas de la explosión (0x5B23).
