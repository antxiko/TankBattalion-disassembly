#!/usr/bin/env python3
"""Las GIF: el cartucho corriendo en tools/cartucho_run.py y jugado por tools/guion.py o por teclas fijas.

    partida          la ronda 1 desde el principio, sin tocar nada
    aguila           la ronda 1, sin tocar nada: el tanque baja, se pone a la izquierda del aguila y dispara a la
                     derecha: dos disparos para el muro (0x5E27), uno que cambia el color del aguila y otro que la
                     destruye (0x5BBC); luego el GAME OVER y el titulo
    clase3           la ronda 10 con 19 enemigos dados por destruidos en la RAM: solo queda el de clase 3, que ahi
                     aguanta seis disparos (0x444D) y cambia de color con cada uno
    mejoras          la ronda 1 con las dos mejoras pedidas en la RAM (0xE020), a los 2 y a los 8 segundos
    estallido        recorte de la partida: el primer enemigo destruido (0xE540)
    estallido_c3     recorte de clase3: el de clase 3
    ladrillo         recorte de la partida: el primer ladrillo que se rompe (0xE5C0)

Uso: escenas.py <carpeta> [nombre...]
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import guion  # noqa: E402
import vdp  # noqa: E402
from cartucho_run import Cartucho, pulsa  # noqa: E402


def empieza(ronda=1, solo_el_ultimo=False):
    """Del titulo a la ronda, por el camino del juego; la ronda se cambia antes de 0x4442 (0x41B3)."""
    g = Cartucho()
    g.arranca()
    while not g.vdp.vram[0x2C26]:
        g.un_cuadro()
    g.cuadros(5)

    def vigila(pc):
        if pc == 0x41B3:
            g.mem[0xE030] = ronda - 1
            g.mem[0xE031] = int(str(ronda - 1), 16)
    g.vigila = vigila
    pulsa(g, ["espacio"])
    while not g.mem[0xE097]:
        g.un_cuadro()
    pulsa(g, [])
    g.vigila = None
    while g.mem[0xEA00]:
        g.un_cuadro()
    if solo_el_ultimo:
        for k in range(19):
            g.mem[0xE064 + k] |= 8                    # destruido (0x5BF7)
            d = 0xED3A + 32 * (k >> 2) + (k & 3)      # y sin su icono (0x5C0C)
            g.mem[d] = g.vdp.vram[d & 0x3FFF] = 0
        g.mem[0xE01C], g.mem[0xE04C] = 19, 1
    return g


def foto(g):
    return vdp.imagen(bytes(g.vdp.vram), bytes(g.vdp.regs), escala=1)


def resume(g, nombre, c):
    print(nombre, c, "cuadros; ronda", g.mem[0xE030], "por destruir", g.mem[0xE04C], "tanques", g.mem[0xE04D],
          "puntos", bytes(g.mem[0xE005:0xE009]).hex(), "mejora", g.mem[0xE099], "base", g.mem[0xE021], g.mem[0xE033])


def recorte(im, y, x):
    from PIL import Image
    x0, y0 = max(0, min(192, x + 8 - 28)), max(0, min(136, y + 8 - 28))
    return im.crop((x0, y0, x0 + 56, y0 + 56)).resize((168, 168), Image.NEAREST)


class Detalle:
    """Sigue la primera explosion de tanque (ficha 0xE540) o de pared (0xE5C0) de la clase pedida."""

    def __init__(self, base, clase=None, cola=16):
        self.base, self.clase, self.cola = base, clase, cola
        self.gif, self.ficha, self.sitio, self.queda, self.acabada = vdp.Gif(), None, None, cola, False

    def mira(self, g, im):
        m = g.mem
        if self.ficha is None:
            for k in range(8):
                a = self.base + 16 * k
                if m[a] and (self.clase is None or m[a + 4] == self.clase):
                    self.ficha, self.sitio = a, (m[a + 2], m[a + 3])
                    break
            else:
                return
        if self.queda <= 0:
            return
        self.gif.pon(recorte(im, *self.sitio), 1)
        self.acabada = self.acabada or not m[self.ficha]     # la ficha se puede volver a usar enseguida
        if self.acabada:
            self.queda -= 1


def juega(g, sal, nombre, tope, teclas, fin, detalles=(), cada=None):
    """detalles: (nombre, Detalle), que van cuadro a cuadro; la GIF entera, uno de cada dos."""
    gif, tras = vdp.Gif(), 0
    for c in range(tope):
        if cada:
            cada(g, c)
        pulsa(g, teclas(g, c))
        g.un_cuadro()
        im = foto(g)
        for _, d in detalles:
            d.mira(g, im)
        if c % 2:
            gif.pon(im, 2)
        if fin(g):
            tras += 1
            if tras > 90:
                break
    gif.guarda(os.path.join(sal, nombre + ".gif"))
    for n, d in detalles:
        assert d.ficha is not None, n
        d.gif.guarda(os.path.join(sal, n + ".gif"))
        print(n, len(d.gif), "imagenes")
    resume(g, nombre, c + 1)


def piloto():
    p = guion.Guion()
    return lambda g, c: p.teclas(g.mem)


def partida(sal):
    juega(empieza(), sal, "partida", 9000, piloto(), lambda g: g.mem[0xE030] > 1 or g.mem[0xE04D] == 0 or g.mem[0xE033],
          [("estallido", Detalle(0xE540, 1)), ("ladrillo", Detalle(0xE5C0))])


def aguila(sal):
    def teclas(g, c):
        m = g.mem
        if m[0xE033]:
            return []
        if m[0xE303] < 42:                            # hasta la fila 21, la del aguila
            return ["abajo"]
        return ["der", "espacio"] if m[0xE302] != 0 else ["espacio"]
    juega(empieza(), sal, "aguila", 1500, teclas, lambda g: g.mem[0xE033] and g.mem[0xE000] == 0,
          [("estallido_aguila", Detalle(0xE540, 4))])


def clase3(sal):
    juega(empieza(10, True), sal, "clase3", 5000, piloto(), lambda g: g.mem[0xE04C] == 0 or g.mem[0xE04D] == 0,
          [("estallido_c3", Detalle(0xE540, 3))])


def mejoras(sal):
    def cada(g, c):
        if c == 120:
            g.mem[0xE020] = 1
        if c == 480:
            g.mem[0xE020] = 2
    juega(empieza(), sal, "mejoras", 1200, piloto(), lambda g: False, cada=cada)


ESCENAS = dict(partida=partida, aguila=aguila, clase3=clase3, mejoras=mejoras)

if __name__ == "__main__":
    for n in sys.argv[2:] or ESCENAS:
        ESCENAS[n](sys.argv[1])
