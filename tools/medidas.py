#!/usr/bin/env python3
"""Lo que se mide ejecutando el juego. Los tiros a puerta se prueban colocando al jugador con el disco (ahi SI se toca la memoria: se quitan
los otros cinco y se pone al que tira en su casilla); lo demas son partidos con las teclas solas.

Uso: medidas.py            escribe work/medidas.json
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import jugador as J  # noqa: E402
import maquina as M  # noqa: E402

COLUMNAS, FILAS, AZARES = (11, 14, 17, 20, 23, 26), (4, 8, 12, 16, 20, 24, 28), range(3, 128, 8)
MIRAS = {"centro": (), "arriba": ("arriba",), "abajo": ("abajo",)}


def coloca(p, col, fila, azar):
    """El primero del equipo 1, solo ante la porteria izquierda, con el disco y parado."""
    m, r = p.m, p.m.mem
    cy = max(0, min(10, fila - 11))
    r[M.CAM_X], r[M.CAM_Y] = 0, cy
    for a in range(0xE020, 0xE024):
        r[a] = 0
    for i in range(6):
        f, s, q = M.FICHAS + 32 * i, M.SPRITES + 8 * i, M.PALOS + 4 * i
        for k in range(32):
            r[f + k] = 0
        for k in range(8):
            r[s + k] = 0xF0
        for k in range(4):
            r[q + k] = 0xF0
        r[f + 0x1B], r[f + 0x1C] = 0x3C, 16
    f, s = M.FICHAS, M.SPRITES
    r[f + 0x10], r[f + 6], r[f + 0x0E], r[f + 0x1B], r[f + 0x1C], r[f + 0x0B], r[f + 0x0C] = 0x81, 5, 0x80, col, fila, 2, 2
    r[s] = r[s + 4] = (fila - cy + 1) * 8
    r[s + 1] = r[s + 5] = col * 8
    for k in range(6):
        r[M.DISCO + k] = 0
    r[M.DISCO + 0x0E], r[M.DISCO + 0x0F], r[M.DISCO + 0x16], r[M.DISCO + 0x10] = 0x80, 0, 0, 0x87
    r[M.DE_QUIEN], r[M.LLEVADO_1], r[M.LLEVADO_2], r[M.MIRA], r[0xE059], r[0xE053] = 1, 0, 0, 0x2C, 0xFF, 0
    r[0xE044], r[0xE045], r[0xE03D], r[0xE03E] = 0x20, 0x81, 0xFF, 0xFF
    m.z.r = azar


def un_tiro(p, base, col, fila, mira, azar, nivel):
    """'gol', 'atrapa', 'fuera'."""
    m, r = p.m, p.m.mem
    m.recupera(base)
    coloca(p, col, fila, azar)
    r[M.NIVEL] = nivel
    t = MIRAS[mira]
    for teclas, n in ((t, 16), (t + ("espacio",), 3), (t, 60)):
        m.pulsa(*teclas)
        for _ in range(n):
            m.hasta(J.SERVIDO, tope=3000)
            if r[M.PASADO] & 3:
                return "gol" if r[M.PASADO] & 2 else "fuera"
            if r[M.PASADO]:
                return "atrapa"
    return "fuera"


def tiros():
    p = J.Partida()
    p.empieza(0)
    while not J.jugando(p.m.mem):
        p.cuadros()
    p.cuadros(4)
    base = p.m.guarda()
    o = {}
    for nivel in range(3):
        for mira in MIRAS:
            o["%d %s" % (nivel + 1, mira)] = [[sum(un_tiro(p, base, c, f, mira, a, nivel) == "gol" for a in AZARES) for c in COLUMNAS] for f in FILAS]
    return o


def golpes(nivel, teclas=(), cuadros=9000, dos=False):
    """Pases y tiros de cada equipo en un trozo de partido con las teclas fijas. Y desde que columna tira el ordenador."""
    p = J.Partida()
    p.empieza(nivel, dos)
    m, r = p.m, p.m.mem
    c = {"pases_1": 0, "tiros_1": 0, "pases_2": 0, "tiros_2": 0, "atrapados": 0, "icing": 0}
    columnas = {}
    n = 0
    while n < cuadros:
        m.pulsa(*(teclas if J.jugando(r) else ()))
        x = m.hasta(J.SERVIDO, 0x4EDC, 0x59AC, 0x5386, tope=3000)
        if x == 0x4EDC:
            eq = 1 if r[M.CUAL] < 3 else 2
            que = "tiros" if r[0xE14E] & 8 else "pases"
            c["%s_%d" % (que, eq)] += 1
            if eq == 2 and que == "tiros":
                columnas[r[0xE15B]] = columnas.get(r[0xE15B], 0) + 1
        elif x == 0x59AC:
            c["atrapados"] += 1
        elif x == 0x5386:
            c["icing"] += 1
        else:
            n += bool(J.jugando(r))
    c["goles"] = "%X-%X" % (r[M.GOLES_1], r[M.GOLES_2])
    c["columnas"] = {str(k): columnas[k] for k in sorted(columnas)}
    return c


def cien():
    """Con 99 goles en el marcador (puestos a mano), el siguiente gol del 1. Devuelve el marcador."""
    p = J.Partida()
    p.empieza(0)
    r = p.m.mem
    while not J.jugando(r):
        p.cuadros()
    r[M.GOLES_1], r[M.PASADO] = 0x99, 2
    p.cuadros(3)
    return r[M.GOLES_1]


def patinar(cuadros=600):
    """Lo que dura cada dibujo del jugador que se lleva, con la direccion siempre apretada: {dibujo: [seguidos]}."""
    import espejo as E
    p = J.Partida()
    p.empieza(0)
    r = p.m.mem
    while not J.jugando(r):
        p.cuadros()
    e = E.Espejo(p.m)
    e.nombres = bytearray(768)                                     # solo interesan los dibujos
    p.m.pulsa("arriba", "derecha")
    o = []
    for i in range(cuadros):
        s = e.paso()
        j = s["jugadores"][r[M.LLEVADO_1]] if r[M.LLEVADO_1] < 3 else None
        if J.jugando(r) and j and j[3] == 0:
            if o and o[-1][0] == (r[M.LLEVADO_1], j[4]):
                o[-1][1] += 1
            else:
                o.append([(r[M.LLEVADO_1], j[4]), 1])
    c = {}
    for (_, d), n in o[1:-1]:
        c.setdefault(str(d), []).append(n)
    return c


def ritmo(cuadros=6000):
    """Cuadros del MSX por cada cuadro del juego, jugando."""
    p = J.Partida()
    p.empieza(0)
    while not J.jugando(p.m.mem):
        p.cuadros()
    a = p.m.cuadro
    p.cuadros(cuadros)
    return (p.m.cuadro - a) / cuadros


def todo():
    o = {"columnas": COLUMNAS, "filas": FILAS, "azares": len(AZARES), "tiros": tiros()}
    for n in range(3):
        o["quieto_%d" % (n + 1)] = golpes(n)
        o["espacio_apretado_%d" % (n + 1)] = golpes(n, ("espacio",))
        o["graph_apretado_%d" % (n + 1)] = golpes(n, ("graph",))
        o["los_dos_apretados_%d" % (n + 1)] = golpes(n, ("graph", "espacio"))
    o["cien"], o["patinar"], o["ritmo"] = cien(), patinar(), ritmo()
    return o


if __name__ == "__main__":
    d = todo()
    with open(os.path.join(os.path.dirname(AQUI), "work", "medidas.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1)
    for k, v in d["tiros"].items():
        print(k)
        for fl, w in zip(FILAS, v):
            print("   fila %2d " % fl, " ".join("%3d%%" % (100 * x // len(AZARES)) for x in w))
    for k, v in d.items():
        if k not in ("tiros", "columnas", "filas", "azares"):
            print(k, v)
