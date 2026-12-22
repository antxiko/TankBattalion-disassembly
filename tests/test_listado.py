"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado.

Con la ROM delante se lee ella; sin ella (un clon del repositorio), el binario que sale de reensamblar
el listado (`make verify` lo deja en work/tankbattalion.bin, igual que la ROM byte a byte).
"""

import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402

ASM = os.path.join(RAIZ, "src", "tankbattalion.asm")
_D = {}


def m(a, n=1):
    if "rom" not in _D:
        _D["rom"] = F.Rom()
    return _D["rom"].m(a, n)


def lineas():
    if "asm" not in _D:
        with open(ASM, encoding="utf-8") as f:
            _D["asm"] = f.read().splitlines()
    return _D["asm"]


def instrucciones():
    if "ins" not in _D:
        out = {}
        for ln in lineas():
            g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", ln)
            if g and not g.group(1).startswith("def"):
                out[int(g.group(2), 16)] = re.sub(r"\s+", " ", g.group(1)).strip()
        _D["ins"] = out
    return _D["ins"]


def quien_toca(texto):
    return sorted(a for a, i in instrucciones().items() if texto in i)


class Cartucho(unittest.TestCase):
    def test_cabecera_y_su_errata(self):
        self.assertEqual(m(0x4000, 4), bytes([0x41, 0x42, 0x20, 0x40]))   # AB, INIT 0x4020
        self.assertEqual(m(0x4012, 13), b"Tank Batalion")                 # con una sola T
        self.assertEqual(len(F.Rom().b), 0x2000)

    def test_registros_del_vdp(self):
        # SCREEN 1: nombres 0x2C00, colores 0x2F80, patrones 0x2000, atributos 0x2F00, sprites 0x1800 de 16x16
        r = m(0x40FC, 8)
        self.assertEqual(r, bytes([0x00, 0xC2, 0x0B, 0xBE, 0x04, 0x5E, 0x03, 0x00]))
        self.assertEqual((r[2] * 0x400, r[3] * 0x40, r[4] * 0x800, r[5] * 0x80, r[6] * 0x800),
                         (0x2C00, 0x2F80, 0x2000, 0x2F00, 0x1800))
        self.assertEqual(0xEC00 & 0x3FFF, 0x2C00)          # la misma direccion vale para la RAM y la VRAM

    def test_tres_corrutinas(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x4044, 0x4047, 0x404D, 0x4050, 0x41BF)],
                         ["ld de,0e840h", "ld bc,04110h", "ld de,0e880h", "ld bc,058a6h", "ld de,0e800h"])
        self.assertEqual(quien_toca("jp (hl)"), [0x5EEE])

    def test_relleno_y_texto_sin_uso(self):
        self.assertEqual(set(m(0x5FEE, 0x6000 - 0x5FEE)), {0xFF})
        self.assertEqual(m(0x4104, 12), b"@@@@@\0SCORE\0")
        self.assertEqual(quien_toca("04104h") + quien_toca("0410ah"), [])


class Partida(unittest.TestCase):
    def test_record_y_vidas(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x4110, 0x4113, 0x4114, 0x4115)],
                         ["ld hl,0e002h", "inc (hl)", "inc (hl)", "inc (hl)"])           # 30.000
        self.assertEqual(ins[0x4138], "ld hl,00703h")                                   # la primera a los 30.000, luego +70.000
        self.assertEqual(ins[0x57EE], "ld (hl),a")
        self.assertEqual((ins[0x419E], ins[0x419F]), ("inc a", "ld (0e04dh),a"))        # 3 tanques

    def test_la_base_aguanta_un_disparo_por_ronda(self):
        ins = instrucciones()
        self.assertEqual(quien_toca("(0e021h)"), [0x4362, 0x5BBC, 0x5BC3])
        self.assertEqual((ins[0x4476], ins[0x4479]), ("ld bc,00d00h", "ld hl,0e016h"))  # 0xE016-0xE022 a cero

    def test_seis_fichas_y_tablas_de_siete(self):
        self.assertEqual(instrucciones()[0x4A5F], "ld b,006h")
        self.assertEqual(F.dificultad(4)["enemigos"], 7)
        self.assertEqual(F.dificultad(1)["enemigos"], 3)

    def test_enemigos_de_cada_ronda(self):
        e = F.enemigos()
        self.assertEqual([k + 1 for k, c in enumerate(e) if c == 2], [7, 13])
        self.assertEqual([k + 1 for k, c in enumerate(e) if c == 3], [20])
        self.assertEqual([F.aguante(r) for r in (1, 2, 3, 4, 9, 10, 40)], [1, 2, 2, 3, 5, 6, 6])

    def test_puntos(self):
        t = [[F.puntos_por(c, f, v)[0] for v in (0, 9, 40, 70)] for c in (1, 2, 3) for f in (True, False)]
        self.assertEqual(t, [[800, 300, 150, 60], [300, 150, 60, 30], [1600, 800, 300, 150], [800, 300, 150, 60],
                             [5000, 1600, 800, 300], [1600, 800, 300, 150]])

    def test_que_da_la_mejora(self):
        ins = instrucciones()
        # premios 9 (clase 2, de frente, 9-39 cuadros), 0x0C (de lado, menos de 9) y 8 (de frente, menos de 9)
        self.assertEqual([ins[a] for a in (0x5CD3, 0x5CD7, 0x5CDB)], ["cp 009h", "cp 00ch", "cp 008h"])

    def test_velocidades_de_los_disparos(self):
        self.assertEqual([m(0x5023 + 8 * k + 1)[0] for k in range(5)], [2, 1, 2, 4, 5])
        self.assertEqual(list(m(0x501B, 8)), [0, 0x40, 0x60, 0x80, 0, 0xA0, 0xC0, 0xE0])

    def test_el_azar_empieza_siempre_igual(self):
        self.assertEqual(quien_toca("(0e014h)"), [0x56D6, 0x56ED])
        llaman = quien_toca("call azar")
        self.assertEqual(llaman, [0x4A35, 0x4B4A, 0x4D1F, 0x4D30, 0x4D95, 0x4DA8])       # ninguna en el titulo

    def test_rondas_desde_la_17(self):
        for r in range(17, 40):
            self.assertEqual(F.dificultad(r), F.dificultad(9 + (r - 1) % 8), r)
            self.assertEqual(F.puntero_mapa(r), F.puntero_mapa((r - 1) % 16 + 1), r)


class Mapas(unittest.TestCase):
    def test_la_tabla_y_el_mapa_sin_uso(self):
        p = [F.puntero_mapa(r) for r in range(1, 17)]
        self.assertEqual([r for r in range(1, 17) if p[r - 1] == 0], [3, 7, 11, 15])
        self.assertEqual(sorted(set(p) - {0}), [0x4729, 0x476B, 0x47B6, 0x47F8, 0x487C, 0x48BE])
        self.assertEqual([0x47F8 + 66, F.MAPA_SIN_USO + 66], [F.MAPA_SIN_USO, 0x487C])
        self.assertGreater(sum(map(sum, F.mapa_en(F.MAPA_SIN_USO))), 80)

    def test_las_tres_filas_de_sobra(self):
        self.assertEqual(m(0x47AD, 9), bytes([0, 0x78, 0, 0, 0x48, 0, 0, 0x48, 0]))     # solo el muro de la base

    def test_entradas_y_salida_libres(self):
        for r in range(1, 17):
            mp = F.mapa(r)
            if mp:
                for f, c in ((1, 2), (1, 21), (18, 8)):             # las dos entradas y el sitio del jugador
                    self.assertFalse(any(mp[f + y - 1][c + x - 1] for y in (0, 1) for x in (0, 1)), (r, f, c))


class Sonido(unittest.TestCase):
    def test_duraciones(self):
        p = F.pistas()
        d = {n: sum(x[2] for x in notas) for n, (_, notas) in p.items()}
        self.assertEqual([d[n] for n in ("salida_a", "salida_b", "salida_c")], [288] * 3)
        self.assertEqual([d[n] for n in ("final_a", "final_b", "final_c")], [132] * 3)
        self.assertEqual("".join("ABC"[p[n][0]] for n in F.SONIDOS), "ABCABCABCCC")

    def test_el_motor_es_la_cola_de_la_explosion(self):
        p = F.pistas()
        self.assertEqual(p["explosion"][1][-2:], p["motor"][1])
        self.assertEqual(F.Rom().w(0x5A25 + 4 * 8), 0x5B23)

    def test_los_dos_and_a_que_faltan(self):
        ins = instrucciones()
        self.assertEqual([ins[a] for a in (0x58F4, 0x58F6, 0x58FD)],
                         ["and 060h", "jr nz,sonido_ruido", "ld a,(0ea07h)"])
        self.assertTrue(ins[0x5900].startswith("jr z,"))
        self.assertEqual([ins[a] for a in (0x599A, 0x599C, 0x59A7, 0x59AC)],
                         ["cp 0ffh", "ret nz", "ld a,(0ea07h)", "ret"])
        self.assertTrue(ins[0x59AA].startswith("jr z,"))


class Textos(unittest.TestCase):
    def test_textos_y_traducciones(self):
        t = {a: s for a, s, _ in F.textos()}
        self.assertEqual(t[0x46B2], "PUSH SPACE KEY")
        self.assertEqual(t[0x46BA], "(C) 1980 1984 NAMCO LTD.")
        tr = F.traducciones()
        for a, s in t.items():
            if s:
                self.assertEqual(tr[a][0], s, hex(a))


class Listado(unittest.TestCase):
    def test_comentado_al_menos_al_45(self):
        n = c = 0
        for ln in lineas():
            g = re.match(r"^\t(\S+).*;([0-9a-f]{4})(.*)$", ln)
            if g and not g.group(1).startswith("def"):
                n += 1
                c += ";" in g.group(3)
        self.assertGreaterEqual(c / n, 0.45)


if __name__ == "__main__":
    unittest.main()
