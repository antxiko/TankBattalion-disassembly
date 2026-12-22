#!/usr/bin/env python3
"""Los sonidos del cartucho, sacados ejecutando su motor: el cartucho parado en el titulo, donde la corrutina del
sonido (0x58A6) corre igual que en la partida, y los encargos puestos en 0xEA00 + n como los pone el juego; lo que
escribe al PSG (WRTPSG) va a tools/psg_sintesis.py.

    salida       0xEA00-0xEA02, la musica con que empieza cada ronda (0x43F0)
    final        0xEA03-0xEA05, la del GAME OVER (0x4323)
    disparo      0xEA06 y el ruido 0xE910 (0x4BEB)
    explosion    0xEA07 y el ruido 0xE911 (0x5EEF)
    motor        0xEA08, uno cada cuatro cuadros mientras se anda (0x4C8E): 60 cuadros
    vida_extra   0xEA09 (0x5812)
    mejora       0xEA0A, repetido los 120 cuadros que dura la transformacion (0x439A)

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

# nombre: ({direccion: valor} al empezar, cada cuantos cuadros se repite, durante cuantos)
PIEZAS = {
    "salida": ({0xEA00: 1, 0xEA01: 1, 0xEA02: 1}, 0, 0),
    "final": ({0xEA03: 1, 0xEA04: 1, 0xEA05: 1}, 0, 0),
    "disparo": ({0xEA06: 1, 0xE910: 1}, 0, 0),
    "explosion": ({0xEA07: 1, 0xE911: 1}, 0, 0),
    "motor": ({0xEA08: 1}, 4, 60),
    "vida_extra": ({0xEA09: 1}, 0, 0),
    "mejora": ({0xEA0A: 1}, 1, 120),
}


def captura(pieza, tope=3600):
    """Las escrituras al PSG (R0-R13) de cada cuadro, hasta que no queda ningun encargo y calla."""
    from cartucho_run import Cartucho
    encargo, cada, durante = pieza
    g = Cartucho()
    escr = []
    base = g._bios

    def bios():
        if g.pc == 0x0093 and g.a < 14:
            escr.append((g.a, g.e))
        base()
    g._bios = bios
    g.arranca()
    while g.mem[0xE00D] != 3 or not g.vdp.vram[0x2C26]:      # el titulo, pintado
        g.un_cuadro()
    g.cuadros(3)
    out, vacios = [], 0
    for c in range(tope):
        if c == 0 or (cada and c < durante and c % cada == 0):
            for d, v in encargo.items():
                g.mem[d] = v
        escr.clear()
        g.un_cuadro()
        out.append(list(escr))
        vacios = vacios + 1 if not any(g.mem[0xEA00:0xEA0B]) and c >= durante else 0
        if vacios == 2:
            return out
    raise RuntimeError("no acaba")


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for nombre, pieza in PIEZAS.items():
        cuadros = captura(pieza)
        assert not ps.sonido_mudo(cuadros), nombre
        ruta = os.path.join(carpeta, nombre + ".mp3")
        ps.a_mp3(ps.sintetiza(cuadros, 60, {7: 0xB8}), ruta)
        print(ruta, len(cuadros), "cuadros", "%.1f s" % (len(cuadros) / 60))


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")
