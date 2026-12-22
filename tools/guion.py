#!/usr/bin/env python3
"""El guion que juega la partida de la GIF, sacado del listado:

    - el jugador: 0xE300; +2 rumbo, +3 fila y +4 columna en medias casillas (impar, a medio paso); anda media
      casilla cada cuatro cuadros (0x4FA6), o sea, una casilla cada ocho
    - los enemigos: 0xE340, seis fichas de 0x20 bytes con lo mismo; +0 a 1, en juego
    - los disparos de los enemigos: 0xE440, ocho fichas; +1 clase, +2 rumbo, +3 Y, +4 X en puntos, y avanzan
      1, 2 o 4 puntos por cuadro segun la clase (0x5023)
    - un disparo da si las dos coordenadas distan menos de 7 puntos (0x5D25) y se para en la primera pared, por
      las casillas de 0x5DFF
    - el mapa: 0xEC00, 32 casillas por fila; 0 es libre, 0x30 el borde y 0x38-0x40 ladrillo
    - el disparo, apretado, se repite cada 12 cuadros si no hay otro en el aire (0x4AEA)
    - la base (0xE320) cae tambien con los disparos propios (0x5B90): hacia ella no se dispara

En cada casilla: de los caminos de hasta ocho pasos que no se cruzan con ningun disparo, el que acaba mas cerca de
tener un enemigo en linea y a la vista; ya en linea y de cara, quieto y disparando.
"""
from collections import deque

RUMBO = {(0, 1): 0, (-1, 0): 2, (0, -1): 4, (1, 0): 6}
TECLA = {(0, 1): "der", (-1, 0): "arriba", (0, -1): "izq", (1, 0): "abajo"}
BASE = (21, 11)
PASO = 8                                              # cuadros por casilla
HORIZONTE = 8


def pared(c):
    return c == 0x30 or 0x38 <= c <= 0x40


class Guion:
    def __init__(self):
        self.tecla = None

    def casilla(self, m, f, c):
        return m[0xEC00 + 32 * f + c]

    def libre(self, m, f, c):
        """El tanque ocupa 2x2 casillas; la base y su muro cuentan como pared."""
        for y in (f, f + 1):
            for x in (c, c + 1):
                if pared(self.casilla(m, y, x)) or (BASE[0] <= y <= BASE[0] + 1 and BASE[1] <= x <= BASE[1] + 1):
                    return False
        return True

    def a_la_vista(self, m, a, b):
        """a y b en la misma fila o columna sin paredes en medio: el rumbo de a hacia b, o None."""
        (f, c), (g, d) = a, b
        if c == d and f != g:
            r = (1, 0) if g > f else (-1, 0)
            tramo = [(y, x) for y in range(min(f, g), max(f, g)) for x in (c, c + 1)]
        elif f == g and c != d:
            r = (0, 1) if d > c else (0, -1)
            tramo = [(y, x) for x in range(min(c, d), max(c, d)) for y in (f, f + 1)]
        else:
            return None
        return None if any(pared(self.casilla(m, y, x)) for y, x in tramo) else r

    def peligro(self, m):
        """Por cuadro, donde estara cada disparo enemigo: [[(Y, X), ...] por cuadro]."""
        out = [[] for _ in range(PASO * HORIZONTE + 1)]
        for k in range(8):
            s = 0xE440 + 32 * k
            if not m[s]:
                continue
            v = {1: 1, 2: 2, 3: 4}[m[s + 1]]
            r, y, x = m[s + 2], m[s + 3], m[s + 4]
            dy, dx = {0: (0, v), 2: (-v, 0), 4: (0, -v), 6: (v, 0)}[r]
            for t in range(len(out)):
                f, c = (y + 8) >> 3, (x + 8) >> 3
                if t and (pared(self.casilla(m, min(f, 23), min(c, 31)))
                          and pared(self.casilla(m, min(y >> 3, 23), min(x >> 3, 31)))):
                    break
                out[t].append((y, x, r))
                y, x = y + dy, x + dx
                if not (0 <= y < 192 and 0 <= x < 192):
                    break
        return out

    def dado(self, tiros, t, y, x, cara):
        """Un disparo le da en el cuadro t con el tanque en (y, x) puntos; los que vienen de frente se anulan con los
        propios mientras queda sitio."""
        for u in range(max(0, t - 1), min(len(tiros), t + 2)):
            for (sy, sx, r) in tiros[u]:
                if abs(sy - y) < 9 and abs(sx - x) < 9:
                    if cara is not None and r == cara ^ 4 and u >= 14:
                        continue
                    return True
        return False

    def teclas(self, m):
        if m[0xE300] != 1 or m[0xE01A]:
            self.tecla = None
            return []
        y, x, rumbo = m[0xE303], m[0xE304], m[0xE302]
        if y & 1 or x & 1:                            # a medio paso: se acaba
            return self.pulsa(m, y, x, rumbo)
        aqui = (y >> 1, x >> 1)
        malos = [((m[a + 3] + 1) >> 1, (m[a + 4] + 1) >> 1) for a in range(0xE340, 0xE400, 32) if m[a] == 1]
        tiros = self.peligro(m)
        metas = self.metas(m, malos)
        dist = self.distancias(m, metas, malos)
        cara = next((RUMBO[r] for b in malos for r in [self.a_la_vista(m, aqui, b)] if r and RUMBO[r] == rumbo), None)
        # busqueda por tiempo: (casilla, paso) con lo que se ha hecho primero
        mejor, orden = None, 0
        cola = deque([(aqui, 0, None)])
        vistos = {(aqui, 0, None)}
        while cola:
            p, n, primero = cola.popleft()
            if n == HORIZONTE or (n and p in metas):
                nota = (dist.get(p, 999) + n, n, orden)
                orden += 1
                if mejor is None or nota < mejor[0]:
                    mejor = (nota, primero)
                continue
            for d in [None] + list(TECLA):
                q = p if d is None else (p[0] + d[0], p[1] + d[1])
                if d and (not self.libre(m, *q) or any(abs(q[0] - f) < 2 and abs(q[1] - c) < 2 for f, c in malos)):
                    continue
                if any(self.dado(tiros, PASO * n + t, 8 * p[0] + (q[0] - p[0]) * t, 8 * p[1] + (q[1] - p[1]) * t,
                                 cara if d is None else None) for t in range(0, PASO + 1, 2)):
                    continue
                e = (q, n + 1, primero if n else (d or "quieto"))
                if e not in vistos:
                    vistos.add(e)
                    cola.append(e)
        if cara is not None and not any(self.dado(tiros, t, 8 * aqui[0], 8 * aqui[1], cara)
                                        for t in range(0, PASO * 2)):
            self.tecla = None                         # en linea, de cara y sin nada encima: quieto y disparando
        elif mejor:
            d = mejor[1]
            if aqui in metas and (d == "quieto" or mejor[0][0] >= dist.get(aqui, 999)):
                r = metas[aqui]
                q = (aqui[0] + r[0], aqui[1] + r[1])
                d = r if not any(self.dado(tiros, t, 8 * q[0], 8 * q[1], None) for t in range(0, 24, 2)) else d
            self.tecla = None if d == "quieto" else TECLA[d]
        else:
            self.tecla = None
        return self.pulsa(m, y, x, rumbo)

    def metas(self, m, malos):
        """Las casillas con un enemigo en linea y a la vista, a tres casillas o mas: {casilla: rumbo}. Los que estan
        mas cerca de la base, primero."""
        out = {}
        for b in sorted(malos, key=lambda b: abs(b[0] - BASE[0]) + abs(b[1] - BASE[1])):
            for d in TECLA:
                for k in range(1, 20):
                    p = (b[0] + d[0] * k, b[1] + d[1] * k)
                    if not (1 <= p[0] <= 21 and 2 <= p[1] <= 21) or not self.libre(m, *p):
                        break
                    if k >= 3:
                        r = (-d[0], -d[1])
                        if not self.hacia_la_base(p, RUMBO[r]):
                            out.setdefault(p, r)
        return out

    def distancias(self, m, metas, malos):
        dist = {p: 0 for p in metas}
        q = deque(metas)
        while q:
            p = q.popleft()
            for d in TECLA:
                n = (p[0] + d[0], p[1] + d[1])
                if n not in dist and 1 <= n[0] <= 21 and 2 <= n[1] <= 21 and self.libre(m, *n):
                    dist[n] = dist[p] + 1
                    q.append(n)
        return dist

    @staticmethod
    def hacia_la_base(p, rumbo):
        f, c = p
        return (rumbo == 6 and 8 <= c <= 14) or (f >= 18 and ((rumbo == 0 and c < 12) or (rumbo == 4 and c > 11)))

    def pulsa(self, m, y, x, rumbo):
        out = [self.tecla] if self.tecla else []
        if not self.hacia_la_base((y >> 1, x >> 1), rumbo):
            out.append("espacio")
        return out
