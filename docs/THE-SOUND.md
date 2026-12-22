# The sound

The sound is a coroutine of its own (`sonido`, 0x58A6) that takes one step per frame, even when paused. There are
eleven sounds in a table (0x5A25), each with its notes and its fixed channel; they are asked for by putting a 1 in
0xEA00 + n and the engine clears it when they end. If two meet on a channel, the later one in the table wins.

A note is one byte: the top half says which of the twelve, from A (0x5A0D); the bottom half, how many octaves up. A
0xD0 after it changes the length from there on, 0xC0 is silence and 0xFF ends (`nota_siguiente`, 0x59B3). They all
sound alike: they start at volume 14 and drop by one each frame (`paso_volumen`, 0x598D).

What follows comes from running that engine frame by frame with each sound asked for (`tools/sonidos.py`) and
synthesising what it writes to the PSG. It is not recorded from an MSX. The notes read from the ROM are checked
against what the engine sends.

| Sound | Recording |
|---|---|
| The start of every round, three channels, 288 frames; nobody moves while it plays (`musica_salida`, 0x43F0) | <audio controls src="audio/salida.mp3"></audio> |
| GAME OVER, three channels, 132 frames (`game_over`, 0x4310) | <audio controls src="audio/final.mp3"></audio> |
| The player's shot, channel A with noise (`nace_disparo`, 0x4BE2) | <audio controls src="audio/disparo.mp3"></audio> |
| An explosion, channel B, noise only (`estalla_0`, 0x5EEF) | <audio controls src="audio/explosion.mp3"></audio> |
| The player's engine, channel C: two low notes on every step (`mueve_motor`, 0x4C8E) | <audio controls src="audio/motor.mp3"></audio> |
| Extra life, channel C (`vida_suma`, 0x5801) | <audio controls src="audio/vida_extra.mp3"></audio> |
| The tank upgrade, channel C, over and over while it changes (`mejora`, 0x439A) | <audio controls src="audio/mejora.mp3"></audio> |

Enemy shots make no sound. The engine has no notes of its own: they are the last two of the explosion (0x5B23).
