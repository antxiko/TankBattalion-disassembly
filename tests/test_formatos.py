"""tools/formatos.py lee la ROM sin ejecutarla; aqui se coteja con el cartucho en marcha (tools/cartucho_run.py).
Va aparte del gate (tarda algo): python3 -m unittest tests.test_formatos"""

import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from cartucho_run import Cartucho, pulsa  # noqa: E402



def hasta(g, pc):
    """El cartucho, con sus interrupciones, hasta que va a ejecutar pc."""
    from cartucho_run import CICLOS_CUADRO
    for _ in range(3_000_000):
        if g.pc == pc:
            return
        g.paso()
        if g.pc == 0x406E:                       # parado: a la interrupcion siguiente
            g.ciclos = CICLOS_CUADRO
        if g.ciclos >= CICLOS_CUADRO:
            g.un_cuadro()
    raise RuntimeError("no se llega a 0x%04X" % pc)


def en_ronda(ronda):
    """Titulo, disparo y la ronda pedida (0xE030 antes de 0x4442), hasta el primer cuadro (0x41C8)."""
    g = Cartucho()
    g.arranca()
    hasta(g, 0x414B)
    pulsa(g, ["espacio"])
    hasta(g, 0x41B3)
    g.mem[0xE030] = ronda - 1
    g.mem[0xE031] = int(str(ronda - 1), 16)         # el numero que se ve, en BCD
    hasta(g, 0x41C8)
    pulsa(g, [])
    return g


class Vram(unittest.TestCase):
    def compara(self, v, e, partes, que):
        for a, b in partes:
            mal = [hex(a + i) for i, (x, y) in enumerate(zip(v[a:b], e[a:b])) if x != y]
            self.assertEqual(mal[:12], [], (que, len(mal)))

    def test_titulo(self):
        g = Cartucho()
        g.arranca()
        hasta(g, 0x4151)                          # el segundo cuadro del titulo: los colores ya han subido
        # del 0x71 al 0x7F no se usan y traen lo que hubiera en la RAM 0xF388-0xF3FF, que es de la BIOS
        self.compara(F.vram_titulo(), g.vdp.vram, ((0x1800, 0x1A60), (0x2000, 0x2388), (0x2C00, 0x2F00),
                                                   (0x2F80, 0x2F8F)), "titulo")

    def test_las_16_rondas(self):
        for r in range(1, 17):
            g = en_ronda(r)
            ram = bytearray(0x4000)
            ram[0x2F80:0x2FA0] = g.mem[0xEF80:0xEFA0]        # los colores suben en el cuadro siguiente
            v = F.vram_ronda(r)
            self.compara(v, ram, ((0x2F80, 0x2F91), (0x2F9B, 0x2FA0)), r)
            e = bytearray(g.vdp.vram)
            for f in range(24):                              # la reserva, debajo del panel, se pinta aparte
                if f >= 15 and f < 20:
                    e[0x2C18 + 32 * f:0x2C20 + 32 * f] = v[0x2C18 + 32 * f:0x2C20 + 32 * f]
            self.compara(v, e, ((0x2000, 0x22C0), (0x2300, 0x2800), (0x2C00, 0x2F00)), r)

    def test_la_reserva(self):
        for tanques in (1, 2, 3, 7, 8, 9, 13):
            g = Cartucho()
            g.llama(0x5076, sp=0xFF00)          # con la pila del juego: la de 0xF380 cae en su bufer
            v = bytearray(g.vdp.vram)
            g.mem[0xE04D], g.mem[0xE061] = tanques, int(str(tanques - 1), 16)
            g.llama(0x5817, sp=0xFF00)
            F.pinta_reserva(v, tanques)
            self.compara(v, g.vdp.vram, ((0x2000, 0x2800), (0x2C00, 0x2F00)), tanques)

    def test_los_tanques_de_las_mejoras(self):
        for a in (0x55C4, 0x5604):
            g = Cartucho()
            g.hl = a
            g.llama(0x4340)
            self.assertEqual(bytes(g.vdp.vram[0x26C0:0x2800]), F.tanque(a), hex(a))


class Tablas(unittest.TestCase):
    def test_dificultad(self):
        for r in (1, 2, 5, 9, 16, 17, 24, 25, 40):
            g = Cartucho()
            g.mem[0xE030] = r
            g.llama(0x4589)
            self.assertEqual([x & 3 for x in g.mem[0xE064:0xE078]], F.enemigos())
            for s, q in ((0, 20), (19, 15), (25, 14), (45, 9), (61, 4)):
                g.mem[0xE017], g.mem[0xE04C] = s, q
                g.llama(0x45F3)
                d = F.dificultad(r, s, q)
                self.assertEqual([g.mem[x] for x in (0xE100, 0xE103, 0xE106, 0xE109, 0xE10C, 0xE10E)],
                                 list(d.values()), (r, s, q))

    def test_puntos(self):
        for clase in (1, 2, 3):
            for de_frente in (True, False):
                for vuelo in (0, 8, 9, 39, 40, 69, 70, 120):
                    g = Cartucho()
                    g.mem[0xE045], g.mem[0xE044] = clase, vuelo
                    g.mem[0xE043], g.mem[0xE046] = (2, 6) if de_frente else (2, 0)
                    g.hl = 0xE545
                    g.llama(0x5C85)
                    puntos = int(bytes(g.mem[0xE005:0xE009]).hex())
                    self.assertEqual((puntos, g.mem[0xE545]), F.puntos_por(clase, de_frente, vuelo))


class Sonido(unittest.TestCase):
    def test_periodos_del_motor_igual_que_las_pistas(self):
        import sonidos as S
        for nombre, piezas in (("salida", "salida_a salida_b salida_c"), ("final", "final_a final_b final_c"),
                               ("vida_extra", "vida_extra"), ("mejora", "mejora")):
            cuadros = S.captura(S.PIEZAS[nombre])
            for p in piezas.split():
                canal, notas = F.pistas()[p]
                esperado = []
                for n, o, d in notas:
                    vol = 14
                    for _ in range(d):
                        esperado.append((None, 0) if n is None else (F.periodo(n, o), max(vol, 0)))
                        vol -= 1
                visto = []
                for esc in cuadros:
                    r = dict(esc)
                    visto.append((r[2 * canal] | r[2 * canal + 1] << 8, r[8 + canal]))
                visto = visto[1:1 + len(esperado)]           # lo de un cuadro sale en el siguiente
                visto = [(None, 0) if e[0] is None else v for v, e in zip(visto, esperado)]
                self.assertEqual(visto, esperado, p)


if __name__ == "__main__":
    unittest.main()
