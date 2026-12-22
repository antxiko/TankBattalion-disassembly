#!/usr/bin/env python3
"""Los datos del cartucho leidos de la ROM sin ejecutarla, tal como los usa el codigo.

    mapa(ronda)            las paredes de una ronda: 22 filas x 24 casillas, True = ladrillo (0x451A); None sin paredes
    enemigos()             la clase de los 20 enemigos de cada ronda (0x4704)
    dificultad(r, s, q)    lo que vale cada tabla en la ronda r, a los s segundos y con q enemigos por destruir (0x45F3)
    puntos_por(c, f, v)    los puntos del enemigo de clase c, dado de frente o no, con v cuadros de vuelo (0x5C85)
    letra(n)               el dibujo n de la lista de 0x5344
    tanque(a)              los 40 caracteres de un tanque a partir de su dibujo de 32 bytes (0x50C5)
    vram_titulo()          la VRAM entera del titulo
    vram_ronda(r)          la VRAM al empezar la ronda r, sin tanques ni base
    pistas()               los once sonidos: (nota, octava, cuadros)
    textos()               los textos, con lo que dice cada caracter
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Rom:
    def __init__(self, ruta=None):
        if ruta is None:
            ruta = os.path.join(RAIZ, "tankbattalion.rom")
            if not os.path.exists(ruta):
                ruta = os.path.join(RAIZ, "work", "tankbattalion.bin")
        with open(ruta, "rb") as f:
            self.b = f.read()

    def m(self, a, n=1):
        return self.b[a - 0x4000:a - 0x4000 + n]

    def u8(self, a):
        return self.b[a - 0x4000]

    def w(self, a):
        return self.b[a - 0x4000] | self.b[a - 0x3FFF] << 8


FILAS, COLUMNAS = 22, 24
MAPA_SIN_USO = 0x483A


def mapa_en(a, rom=None):
    """0x4533: tres bytes por fila, del bit 7 al 0; a 1, ladrillo entero (0x38)."""
    rom = rom or Rom()
    return [[bool(rom.u8(a + 3 * f + c // 8) & (0x80 >> (c & 7))) for c in range(COLUMNAS)] for f in range(FILAS)]


def puntero_mapa(ronda, rom=None):
    rom = rom or Rom()
    return rom.w(0x4709 + 2 * ((ronda - 1) & 15))


def mapa(ronda, rom=None):
    a = puntero_mapa(ronda, rom)
    return mapa_en(a, rom) if a else None


def enemigos(rom=None):
    """0x4593: dos bits por enemigo, los altos primero."""
    rom = rom or Rom()
    return [(b >> k) & 3 for b in rom.m(0x4704, 5) for k in (6, 4, 2, 0)]


def aguante(ronda):
    """0x444D: los disparos que aguanta el de clase 3."""
    return min((ronda & 0xFF) // 2 + 1, 6)


def color_ladrillo(ronda, rom=None):
    """0x456C."""
    rom = rom or Rom()
    return rom.u8(0x49F6 + (((ronda - 1) & 15) >> 2))


def dificultad(ronda, segundos=0, quedan=20, rom=None):
    """0x45AE y 0x45F3: {enemigos, espera, recto, punteria, disparo, perseguir}."""
    rom = rom or Rom()
    r = (ronda - 1) & 0xFF
    if r >= 16:
        r = (r & 15) | 8
    b1, b2 = rom.m(0x4900 + 2 * r, 2)
    juego = [(b1 >> (2 * k)) & 3 for k in range(4)] + [b2 & 3, (b2 >> 2) & 3]
    t = 0 if segundos < 20 else 1 if segundos < 40 else 2 if segundos < 60 else 3
    q = 0 if quedan < 5 else 1 if quedan < 10 else 2 if quedan < 15 else 3
    v = [rom.u8(0x4920 + 16 * k + 4 * juego[k] + (q if k == 5 else t)) for k in range(6)]
    return dict(zip(("enemigos", "espera", "recto", "punteria", "disparo", "perseguir"), v))


def premio(k, rom=None):
    """0x572D: el premio k de 0x574E, en BCD."""
    rom = rom or Rom()
    lo, hi = rom.m(0x574E + 2 * k, 2)
    return int("%02X%02X" % (hi, lo))


def puntos_por(clase, de_frente, vuelo, rom=None):
    """0x5C85: (puntos, sprite del letrero)."""
    rom = rom or Rom()
    d = 0 if vuelo < 9 else 1 if vuelo < 0x28 else 2 if vuelo < 0x46 else 3
    s = rom.u8(0x5E0F + 8 * (clase - 1) + (0 if de_frente else 4) + d)
    return premio(((s - 0x30) >> 2) + 1, rom), s


# ---------------------------------------------------------------- graficos

def letra(n, rom=None):
    rom = rom or Rom()
    return rom.m(0x5344 + 8 * n, 8)


def gira_90(c):
    """0x5191: el bit k de la fila f pasa a la fila k, bit 7 - f."""
    return bytes(sum(((c[f] >> k) & 1) << (7 - f) for f in range(8)) for k in range(8))


def gira(dibujo, guion, rom=None):
    """0x5154: el dibujo y sus tres giros, segun el guion de 0x5227 (16x16), 0x5237 (24x16), 0x531C o 0x532C."""
    rom = rom or Rom()
    buf = bytearray(0x100)
    buf[:len(dibujo)] = dibujo
    base, de = 0, 0
    while True:
        b = rom.u8(guion)
        guion += 1
        if b == 0xFE:
            return buf
        if b == 0xFF:
            base += 8
            de = base
            continue
        hl = de + (-8 if b == 0xF8 else b)
        g = gira_90(buf[de:de + 8])
        for k in range(8):                              # 0x519B mete los bits por la derecha de lo que hay
            buf[hl + k] = g[k]
        de = hl


def corre_4(izq, der):
    """0x5106: la mitad derecha de izq y la izquierda de der."""
    return bytes(((a << 4) | (b >> 4)) & 0xFF for a, b in zip(izq, der))


def tanque(a, rom=None):
    """0x50C5: 16 caracteres en su casilla (rumbos 0, 2, 4, 6) y 24 entre dos."""
    rom = rom or Rom()
    b16 = gira(rom.m(a, 32), 0x5227, rom)
    blanco = letra(1, rom)
    medio = b""
    for f in (0, 16):
        i, d = bytes(b16[f:f + 8]), bytes(b16[f + 8:f + 16])
        medio += corre_4(blanco, i) + corre_4(i, d) + corre_4(d, blanco)
    return bytes(b16[:0x80]) + bytes(gira(medio, 0x5237, rom)[:0xC0])


def _pone_letras(ram, a, n, destino, rom):
    for k in range(n):
        x = rom.u8(a + k)
        if x:
            ram[destino + 8 * k:destino + 8 * k + 8] = letra(x, rom)


def sprites(rom=None):
    """0x524F: los 0x260 bytes de 0x1800, los sprites 0x00-0x48."""
    rom = rom or Rom()
    s = bytearray(0x260)
    for a, d in ((0x54B4, 0), (0x54BC, 0x20), (0x54C4, 0x40)):
        s[d:d + 0x20] = gira(rom.m(a, 8), 0x532C, rom)[:0x20]
    for a, d in ((0x52BC, 0x60), (0x52DC, 0xE0)):
        s[d:d + 0x80] = _cuartos(a, rom)
    s[0x160:0x180] = rom.m(0x52FC, 0x20)
    _pone_letras(s, 0x5330, 0x1C, 0x180, rom)
    return bytes(s)


def _cuartos(a, rom):
    """0x52B5: lo que deja 0x5154 con el guion 0x531C, copiado desde 0xE710 (A = 0x60 en BC: 0x80 bytes)."""
    return bytes(gira(rom.m(a, 32), 0x531C, rom)[:0x80])


def patrones(partida=True, rom=None):
    """Los 2 KB de 0x2000: los del titulo (0x5052) o los de la partida (0x5076), que se ponen encima de ellos."""
    rom = rom or Rom()
    ram = bytearray(0x1000)
    ram[:0x260] = sprites(rom)
    ram[:0xA0] = rom.m(0x534C, 0xA0)
    _pone_letras(ram, 0x51A9, 0x52, 0xA0, rom)
    ram[0x340:0x388] = rom.m(0x54EC, 0x48)
    if partida:
        _pone_letras(ram, 0x51FB, 0x2C, 0x140, rom)
        ram[0x2A0:0x2C0] = gira(rom.m(0x54BC, 8), 0x532C, rom)[:0x20]
        for a, d in ((0x55A4, 0x300), (0x55A4, 0x440), (0x55E4, 0x580), (0x5624, 0x6C0)):
            ram[d:d + 0x140] = tanque(a, rom)
    return bytes(ram[:0x800])


def _pinta_textos(v, a, rom):
    """0x4503."""
    while rom.u8(a):
        n, c, d = rom.u8(a), rom.u8(a + 1), rom.w(a + 2) & 0x3FFF
        for k in range(n):
            v[d + k] = c + k
        a += 4


def _pinta_bcd(v, casilla, digitos, ceros):
    """0x5786: los digitos, quitando hasta `ceros` ceros de delante; en la columna 23 no se borra."""
    d = casilla & 0x3FFF
    for x in digitos:
        if x == 0 and ceros > 0:
            ceros -= 1
            if d & 0x1F != 0x17:
                v[d] = 0
        else:
            ceros = 0
            v[d] = x + 1
        d += 1


def _digitos(n, cuantos):
    return [int(c) for c in str(n).rjust(cuantos, "0")]


RECORD = 30000


def _base(partida, rom):
    v = bytearray(0x4000)
    v[0x1800:0x1A60] = sprites(rom)
    v[0x2000:0x2800] = patrones(partida, rom)
    return v


def vram_titulo(rom=None):
    """0x411D-0x4148 con los puntos a cero."""
    rom = rom or Rom()
    v = _base(False, rom)
    v[0x2F80:0x2F8F] = rom.m(0x469B, 15)
    _pinta_textos(v, 0x46AA, rom)
    a = 0x49A4
    for _ in range(6):
        n, d = rom.u8(a), rom.w(a + 1) & 0x3FFF
        a += 3
        for k in range(n):
            b = rom.u8(a + k // 2)
            x = b >> 4 if k & 1 else b & 15              # el nibble bajo, primero
            v[d + k] = x + 0x67 if x else 0
        a += (n + 1) // 2
    _pinta_bcd(v, 0xEC51, _digitos(RECORD, 8), 6)
    _pinta_bcd(v, 0xEC44, _digitos(0, 8), 6)
    return v


def _forma(v, casilla, caracter, paso, forma, rom):
    """0x455B."""
    d = casilla & 0x3FFF
    v[d] = caracter
    while rom.u8(forma):
        d += rom.u8(forma)
        caracter += paso
        v[d] = caracter
        forma += 1


def pinta_paredes(v, m, rom=None):
    rom = rom or Rom()
    if m:
        for f in range(FILAS):
            for c in range(COLUMNAS):
                if m[f][c]:
                    v[0x2C21 + 32 * f + c] = 0x38
    _forma(v, 0xEE8A, 0x38, 0, 0x499C, rom)


def vram_ronda(ronda, rom=None, paredes=True):
    """0x4154-0x41BC y 0x4442: letras, colores, borde, rotulos, iconos, numero, paredes y muro de la base.
    Sin la base, los tanques, los marcadores ni la reserva, que se pintan despues."""
    rom = rom or Rom()
    v = _base(True, rom)
    v[0x2F80:0x2F8F] = rom.m(0x469B, 15)
    v[0x2F85:0x2F91] = rom.m(0x4980, 12)
    v[0x2F9B:0x2FA0] = bytes([0xA0]) * 5
    v[0x2F87] = v[0x2F88] = color_ladrillo(ronda, rom)
    for c in range(23):
        v[0x2C01 + c] = v[0x2C01 + 32 * 23 + c] = 0x30
        v[0x2C01 + 32 * c] = v[0x2C17 + 32 * c] = 0x30
    if paredes:
        pinta_paredes(v, mapa(ronda, rom), rom)
    _pinta_textos(v, 0x46D8, rom)
    _pinta_textos(v, 0x46C7, rom)
    _pinta_bcd(v, 0xEEBB, _digitos(ronda % 100, 2), 1)
    return v


def pinta_base(v, rom=None):
    _forma(v, 0xEEAB, 0x50, 1, 0x498C, rom or Rom())


CARACTER_TANQUE = {0: 0xD8, 1: 0x60, 2: 0x88, 3: 0xB0}


def pinta_jugador(v, rom=None):
    """El tanque de 0x46F2 en su casilla, mirando arriba (0x4F2D)."""
    _forma(v, 0xEE48, 0xD8 + 4, 1, 0x498C, rom or Rom())


def pinta_reserva(v, tanques, rom=None):
    """0x5817: la reserva (los tanques sin contar el que juega): hasta seis iconos; con siete o mas, uno alto, "=" y el
    numero. El icono son los caracteres 0x58-0x5D, del tanque del jugador sin mejora mirando arriba."""
    rom = rom or Rom()
    t, n = tanque(0x5624, rom), tanques - 1
    if n < 7:
        if n:
            v[0x22C0:0x22E0] = t[8 * 4:8 * 8]
        for k in range(6):
            d = 0xEDF9 + rom.u8(0x58A0 + k)
            _forma(v, d, 0x58 if k < n else 0, 1 if k < n else 0, 0x498C, rom)
        return
    v[0x22C0:0x22F0] = t[8 * 22:8 * 28]
    _forma(v, 0xEE19, 0x58, 1, 0x4996, rom)
    v[0x2E3B] = 0x1F
    _pinta_bcd(v, 0xEE3C, _digitos(n % 100, 2), 1)


def regs(rom=None):
    r = bytearray((rom or Rom()).m(0x40FC, 8))
    r[1] = 0xE2
    return bytes(r)


# ---------------------------------------------------------------- sonido

SONIDOS = ["salida_a", "salida_b", "salida_c", "final_a", "final_b", "final_c", "disparo", "explosion", "motor",
           "vida_extra", "mejora"]


def notas(a, rom=None):
    """0x59B3: [(nota 0-11 o None, octava, cuadros)] hasta el 0xFF."""
    rom = rom or Rom()
    out, dur = [], 0
    while rom.u8(a) != 0xFF:
        b = rom.u8(a)
        a += 1
        if rom.u8(a) == 0xD0:
            dur = rom.u8(a + 1)
            a += 2
        out.append((None if b >= 0xC0 else b >> 4, b & 15, dur))
    return out


def pistas(rom=None):
    """{sonido: (canal, notas)}: el canal es 0, 1 o 2 (0xEA40, 0xEA43, 0xEA46)."""
    rom = rom or Rom()
    return {n: ((rom.w(0x5A27 + 4 * k) - 0xEA40) // 3, notas(rom.w(0x5A25 + 4 * k), rom))
            for k, n in enumerate(SONIDOS)}


def periodo(nota, octava, rom=None):
    return (rom or Rom()).w(0x5A0D + 2 * nota) >> octava


# ---------------------------------------------------------------- textos

LETRAS = {1: " ", **{2 + n: str(n) for n in range(10)}, 0x0C: "R", 0x0D: "O", 0x0E: "U", 0x0F: "N", 0x10: "D",
          0x15: "G", 0x16: "A", 0x17: "M", 0x18: "E", 0x19: "V", 0x1A: "H", 0x1B: "I", 0x1C: "-", 0x1D: "S",
          0x1E: "C", 0x1F: "(C)", 0x20: "L", 0x21: "T", 0x22: "P", 0x23: "K", 0x24: "Y", 0x3E: "=", 0x3F: "."}


def que_letra(caracter, rom=None):
    """Lo que dice un caracter: hasta el 0x13 la letra es el numero + 1; del 0x14 al 0x65, la lista de 0x51A9."""
    n = caracter + 1 if caracter < 0x14 else (rom or Rom()).u8(0x51A9 + caracter - 0x14)
    return LETRAS.get(n, "" if 0x25 <= n <= 0x2C else "[%02X]" % n)


# (la ficha de 0x4503 -cuantos, el primero, donde- y para que)
TEXTOS = [(0x46AA, "titulo: puntos"), (0x46AE, "titulo: record"), (0x46B2, "titulo: pulsar"),
          (0x46B6, "titulo: logotipo"), (0x46BA, "titulo: copyright"), (0x46C2, "titulo: derechos"),
          (0x46C7, "panel: record"), (0x46CB, "panel: record"), (0x46CF, "panel: puntos"),
          (0x46D3, "panel: ronda"), (0x46ED, "fin de la partida")]


def textos(rom=None):
    rom = rom or Rom()
    out = []
    for a, que in TEXTOS:
        n, c = rom.m(a, 2)
        t = "".join(que_letra(c + k, rom) for k in range(n)).strip()
        if a == 0x46BA:                                     # el copyright sigue en otra ficha, una casilla mas alla
            t += " " + "".join(que_letra(rom.u8(a + 5) + k, rom) for k in range(rom.u8(a + 4))).strip()
        out.append((a, t, que))
    return out


def traducciones():
    """{direccion: (original, castellano, ingles)} de tools/traducciones.tsv."""
    out = {}
    with open(os.path.join(RAIZ, "tools", "traducciones.tsv"), encoding="utf-8") as f:
        for ln in f.read().splitlines():
            if ln and not ln.startswith("#"):
                a, o, es, en = ln.split("\t")
                out[int(a, 16)] = (o, es, en)
    return out


if __name__ == "__main__":
    for t in textos():
        print("%04X %r %s" % t)
    for r in range(1, 17):
        print(r, "%04X" % puntero_mapa(r), aguante(r), [list(dificultad(r, s, q).values()) for s, q in
              ((0, 20), (20, 14), (40, 9), (60, 4))])
    for c in (1, 2, 3):
        print(c, [[puntos_por(c, f, v)[0] for v in (0, 9, 40, 70)] for f in (True, False)])
    print(enemigos())
    for n, (c, p) in pistas().items():
        print(n, "ABC"[c], sum(x[2] for x in p), p)
