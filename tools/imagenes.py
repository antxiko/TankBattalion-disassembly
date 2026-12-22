#!/usr/bin/env python3
"""Las imagenes de la web, leidas de la ROM con tools/formatos.py (cotejado con el cartucho en
tests/test_formatos.py) y pintadas con la paleta de tools/vdp.py.

    titulo.png             la pantalla del titulo (x2; _1x1)
    ronda_NN.png           la pantalla al empezar una ronda de cada mapa, con la base y el jugador (1:1)
    mapa_sin_uso.png       lo mismo con el mapa de 0x483A, al que no apunta ninguna ronda
    tanques.png            los seis tanques en los cuatro rumbos, con sus colores (x3; _1x1)
    sprites.png            chispas, estallidos (cuatro sprites juntos), disparo y letreros de puntos (x3; _1x1)
    ladrillos.png          los nueve ladrillos y la base entera, de otro color y rota (x4; _1x1)
    caracteres.png, caracteres_titulo.png   los 256 caracteres con sus colores (x2; _1x1)
    partida.gif            la ronda 1 jugada por tools/guion.py (con `gif`)

Uso: imagenes.py <carpeta> [gif]
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import vdp  # noqa: E402


def lienzo(w, h, fondo=1):
    from PIL import Image
    return Image.new("RGB", (w, h), vdp.PALETA[fondo])


def guarda_doble(im1, sal, nombre, escala):
    from PIL import Image
    im1.save(os.path.join(sal, nombre + "_1x1.png"))
    im1.resize((im1.width * escala, im1.height * escala), Image.NEAREST).save(os.path.join(sal, nombre + ".png"))


def caracter(px, pat8, color, x0, y0):
    tinta, fondo = color >> 4, color & 15
    for f in range(8):
        for k in range(8):
            c = tinta if pat8[f] & (0x80 >> k) else fondo
            px[x0 + k, y0 + f] = vdp.PALETA[c or 1]


def dibujo16(px, spr32, color, x, y):
    for c in range(2):
        for f in range(16):
            for k in range(8):
                if spr32[16 * c + f] & (0x80 >> k):
                    px[x + 8 * c + k, y + f] = vdp.PALETA[color]


def pantalla(v):
    v = bytearray(v)
    v[0x2F00] = 0xD0                                  # sin sprites
    return vdp.imagen(bytes(v), F.regs(), escala=1).convert("RGB")


def ronda(n):
    v = F.vram_ronda(n)
    F.pinta_base(v)
    F.pinta_jugador(v)
    return pantalla(v)


def sin_uso():
    v = F.vram_ronda(1, paredes=False)
    F.pinta_paredes(v, F.mapa_en(F.MAPA_SIN_USO))
    F.pinta_base(v)
    F.pinta_jugador(v)
    v[0x2EBB:0x2EBD] = bytes(2)                       # no es de ninguna ronda
    return pantalla(v)


# (dibujo, color): el jugador (0x416D), sus mejoras (0x43B5, 0x43BA) y las tres clases; la 2 cambia de color cada
# ocho cuadros (0x49FA) y la 3 segun lo que aguanta (0x4200): aqui el primero y con un disparo por aguantar
TANQUES = [(0x5624, 0xA0), (0x55C4, 0xA0), (0x5604, 0xA0), (0x55A4, 0x70), (0x55A4, 0x50), (0x55E4, 0x80)]


def tanques(sal):
    im = lienzo(4 * 20 + 4, 6 * 20 + 4)
    px = im.load()
    for f, (a, color) in enumerate(TANQUES):
        t = F.tanque(a)
        for r in range(4):
            for k in range(4):
                caracter(px, t[8 * (4 * r + k):8 * (4 * r + k) + 8], color,
                         4 + 20 * r + 8 * (k & 1), 4 + 20 * f + 8 * (k >> 1))
    guarda_doble(im, sal, "tanques", 3)


def estallido(px, s, base, color, x, y):
    """0x5F22: los cuatro cuartos, con los pasos acumulados de 0x5FD4."""
    rom = F.Rom()
    dy = dx = 0
    for k in range(4):
        a, b = rom.m(0x5FD4 + 2 * k, 2)
        dy, dx = (dy + a) & 0xFF, (dx + b) & 0xFF
        sy, sx = (dy + 128 & 255) - 128, (dx + 128 & 255) - 128
        n = base + 4 * k
        dibujo16(px, s[8 * n:8 * n + 32], color, x + 8 + sx, y + 8 + sy)


def sprites(sal):
    s = F.sprites()
    im = lienzo(190, 72)
    px = im.load()
    for k, (n, c) in enumerate(((0x00, 6), (0x04, 10), (0x08, 9), (0x2C, 15))):
        dibujo16(px, s[8 * n:8 * n + 32], c, 4 + 20 * k, 10)
    estallido(px, s, 0x0C, 6, 90, 4)
    estallido(px, s, 0x1C, 9, 130, 4)
    for k in range(7):
        n = 0x30 + 4 * k
        dibujo16(px, s[8 * n:8 * n + 32], 15, 4 + 24 * k, 46)
    guarda_doble(im, sal, "sprites", 3)


def ladrillos(sal):
    v = F.vram_ronda(1)
    im = lienzo(9 * 12 + 4, 38)
    px = im.load()

    def pon(c, x, y):
        caracter(px, v[0x2000 + 8 * c:0x2008 + 8 * c], v[0x2F80 + (c >> 3)], x, y)
    for k in range(9):
        pon(0x38 + k, 4 + 12 * k, 4)
    for j, c in enumerate((0x50, 0x4C, 0x10)):
        for k in range(4):
            pon(c + k, 4 + 24 * j + 8 * (k & 1), 18 + 8 * (k >> 1))
    guarda_doble(im, sal, "ladrillos", 4)


def tabla(v, sal, nombre):
    im = lienzo(16 * 9 + 1, 16 * 9 + 1, fondo=14)
    px = im.load()
    for c in range(256):
        caracter(px, v[0x2000 + 8 * c:0x2008 + 8 * c], v[0x2F80 + (c >> 3)], 1 + 9 * (c % 16), 1 + 9 * (c // 16))
    guarda_doble(im, sal, nombre, 2)


RONDAS = (1, 2, 3, 4, 5, 6, 8)


def main(sal):
    os.makedirs(sal, exist_ok=True)
    guarda_doble(pantalla(F.vram_titulo()), sal, "titulo", 2)
    for n in RONDAS:
        ronda(n).save(os.path.join(sal, "ronda_%02d.png" % n))
    sin_uso().save(os.path.join(sal, "mapa_sin_uso.png"))
    tanques(sal)
    sprites(sal)
    ladrillos(sal)
    v = F.vram_ronda(1)
    v[0x2F91:0x2F96] = bytes([0x50]) * 5              # lo que ponen 0x423B y 0x4212 en cada cuadro
    v[0x2F96:0x2F9B] = bytes([0x80]) * 5
    tabla(v, sal, "caracteres")
    tabla(F.vram_titulo(), sal, "caracteres_titulo")


def partida_gif(sal, cuadros=1800):
    """La ronda 1 desde que acaba su musica, jugada por tools/guion.py; una imagen cada dos cuadros."""
    from cartucho_run import Cartucho, pulsa
    import guion
    g = Cartucho()
    g.arranca()
    while not g.vdp.vram[0x2C26]:                     # el titulo, pintado (0x4148)
        g.un_cuadro()
    g.cuadros(5)
    pulsa(g, ["espacio"])
    while not g.mem[0xE097]:                          # la partida en marcha (0x41CD)
        g.un_cuadro()
    pulsa(g, [])
    while g.mem[0xEA00]:                              # la musica de la salida (0x41E2)
        g.un_cuadro()
    gif = vdp.Gif()
    piloto = guion.Guion()
    for c in range(cuadros):
        pulsa(g, piloto.teclas(g.mem))
        g.un_cuadro()
        if c % 2:
            gif.pon(vdp.imagen(bytes(g.vdp.vram), bytes(g.vdp.regs), escala=1), 2)
        if g.mem[0xE019] or g.mem[0xE033]:
            print("cuadro", c, "le han dado" if g.mem[0xE019] else "base destruida")
            g.cuadros(1)
            if g.mem[0xE033]:
                break
    gif.guarda(os.path.join(sal, "partida.gif"))
    print("partida.gif", c + 1, "cuadros; por destruir", g.mem[0xE04C], "tanques", g.mem[0xE04D],
          "puntos", bytes(g.mem[0xE005:0xE009]).hex(), "mejora", g.mem[0xE099], "base tocada", g.mem[0xE021])


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[2] == "gif":
        partida_gif(sys.argv[1])
    else:
        main(sys.argv[1] if len(sys.argv) > 1 else "docs/imagenes")
