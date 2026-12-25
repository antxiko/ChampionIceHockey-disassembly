#!/usr/bin/env python3
"""Partidos jugados solo con las teclas. Antes de cada decision, el buscador prueba en una copia de la maquina que pasaria con cada direccion
(y, con el disco y la porteria a la vista, con cada tiro) y se queda con la mejor. El partido se guarda como la lista de teclas, cuadro a cuadro
del juego, en work/partidas/<nombre>.json; repite() lo vuelve a jugar desde que se enciende el ordenador, sin tocar la memoria.

Uso: jugador.py <nombre>        nombres en PARTIDAS
"""
import json
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import maquina as M  # noqa: E402

CARPETA = os.path.join(os.path.dirname(AQUI), "work", "partidas")
SERVIDO = 0x4290
DIRECCIONES = [(), ("arriba",), ("abajo",), ("izquierda",), ("derecha",), ("arriba", "izquierda"), ("arriba", "derecha"), ("abajo", "izquierda"), ("abajo", "derecha")]
TRAMO = 12                                     # cuadros del juego entre decisiones


class Partida:
    def __init__(self):
        self.m = M.Maquina()
        self.m.enciende()
        self.n, self.teclas, self.puestas = 0, [], ()

    def pon(self, *que):
        if tuple(que) != self.puestas:
            self.puestas = tuple(que)
            self.teclas.append([self.n, list(que)])
        self.m.pulsa(*que)

    def cuadros(self, n=1):
        for _ in range(n):
            assert self.m.hasta(SERVIDO, tope=3000) is not None
            self.n += 1

    def empieza(self, nivel=0, dos=False):
        """Del logotipo al primer saque. nivel, de 0 a 2."""
        r = self.m.mem
        while not (r[M.DONDE] == 1 and r[0xE032] > 5 and r[0xE02C] == 3):
            self.cuadros()
        self.pon("2" if dos else "1")
        self.cuadros(3)
        self.pon()
        if not dos:
            self.cuadros(12)
            while r[M.NIVEL] != nivel:
                self.pon("abajo")
                while r[M.NIVEL] < nivel:
                    self.cuadros()
                self.pon()
                self.cuadros(4)
            self.cuadros(20)
            self.pon("espacio")
            self.cuadros(3)
            self.pon()
        assert r[M.DONDE] == 0 and r[M.NIVEL] == nivel

    def guarda(self, nombre, **mas):
        os.makedirs(CARPETA, exist_ok=True)
        with open(os.path.join(CARPETA, nombre + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(dict(cuadros=self.n, teclas=self.teclas, **mas), f)


def lee(nombre):
    with open(os.path.join(CARPETA, nombre + ".json"), encoding="utf-8") as f:
        return json.load(f)


def jugando(r):
    """En marcha: ni saque, ni gol, ni descanso."""
    return r[M.MARCAS_RELOJ] & 0x80 and not r[M.PASADO]


def vale(r, g0, guarda=False, equipo=1):
    """Lo buena que es la situacion para ese equipo. g0, los goles de antes. guarda: solo se trata de tener el disco y de no encajar."""
    yo, otro = (0, 1) if equipo == 1 else (1, 0)
    g = r[M.GOLES_1], r[M.GOLES_2]
    v = 20000 * ((g[yo] - g0[yo]) - (g[otro] - g0[otro]))
    if r[M.PASADO] & 3:
        v += 20000 if (r[M.PASADO] & 3 == 2) == (equipo == 1) else -20000
    if guarda:
        v = min(v, 0) - (20000 if v > 0 else 0)
    izquierda = bool(r[M.PERIODO] & 1) != (equipo == 1)           # el equipo 1 ataca a la izquierda en los periodos 1 y 3
    col, fila = r[0xE15B], r[0xE15C]
    avance = (60 - col) if izquierda else (col - 7)
    v += (6 if not guarda else 0) * avance - 3 * abs(fila - 16)
    mio = r[M.DE_QUIEN] == (1 if equipo == 1 else 3)
    if r[M.DE_QUIEN] & 1:
        v += 500 if mio else -500
        if mio and avance > 50:
            v -= 40 * (avance - 50)                               # detras de la porteria no se marca
    if not mio:
        f = M.FICHAS + 32 * (min(r[M.LLEVADO_1], 2) if equipo == 1 else 3 + min(r[M.LLEVADO_2], 2))      # sin nadie a la vista, 0x6CEA deja un numero cualquiera
        v -= 5 * (abs(r[f + 0x1B] - col) + abs(r[f + 0x1C] - fila))
    return v


def del_equipo(teclas, equipo):
    return tuple(teclas) if equipo == 1 else tuple(M.TECLAS_2[t] for t in teclas)


def prueba(p, guion, largo, guarda=False, equipo=1, otras=()):
    """Corre el guion [(teclas, cuadros)] y largo cuadros mas, con las otras teclas fijas; no deja rastro."""
    m, r = p.m, p.m.mem
    g0 = r[M.GOLES_1], r[M.GOLES_2]
    e = m.guarda()
    for t, n in guion:
        m.pulsa(*del_equipo(t, equipo), *otras)
        for _ in range(n):
            m.hasta(SERVIDO, tope=3000)
            if r[M.PASADO]:
                break
    for _ in range(largo):
        if not jugando(r):
            break
        m.hasta(SERVIDO, tope=3000)
    v = vale(r, g0, guarda, equipo)
    m.recupera(e)
    return v


def decide(p, guarda=False, equipo=1, otras=()):
    """El mejor guion para ahora."""
    r = p.m.mem
    mio, suyo = (1, 3) if equipo == 1 else (3, 1)
    mejor = max(((prueba(p, [(d, TRAMO)], 8 if not guarda else 24, guarda, equipo, otras), i, [(d, TRAMO)]) for i, d in enumerate(DIRECCIONES)), key=lambda x: (x[0], -x[1]))
    if not guarda and r[M.DE_QUIEN] == mio and r[0xE1DE] != 0xF0:                     # con el disco y la mira a la vista
        for a in (0, 10, 22):
            for lado in ((), ("arriba",), ("abajo",)):
                if a and not lado:
                    continue
                g = ([(lado, a)] if a else []) + [(lado + ("espacio",), 3), (lado, 13)]
                v = prueba(p, g, 45, False, equipo, otras)
                if v > 10000:
                    return v, 0, g
    elif r[M.DE_QUIEN] == suyo and mejor[0] < -10000:                   # el tiro del contrario va dentro: el boton lo atrapa
        for d in DIRECCIONES:
            g = [(d + ("espacio",), 3), (d, TRAMO - 3)]
            v = prueba(p, g, 20, guarda, equipo, otras)
            if v > mejor[0]:
                mejor = (v, 0, g)
    return mejor


def juega(nombre, nivel, hasta=None, tope_goles=99, dice=print):
    """Un partido entero contra el ordenador. Con tope_goles, al llegar a esa ventaja deja de tirar a puerta y guarda el disco."""
    p = Partida()
    p.empieza(nivel)
    r = p.m.mem
    t, ultimo = time.time(), None
    final = 0
    while True:
        if r[M.PERIODO] == 2 and r[M.MARCAS_RELOJ] & 1:
            final = 1
        if final and r[M.DONDE] == 1:
            break
        if not jugando(r) or not r[0xE15B]:
            p.pon()
            if final:
                gm = (r[M.GOLES_1], r[M.GOLES_2])
            p.cuadros()
            continue
        _, _, g = decide(p, r[M.GOLES_1] - r[M.GOLES_2] >= tope_goles)
        for teclas, n in g:
            p.pon(*teclas)
            for _ in range(n):
                p.cuadros()
                if not jugando(r):
                    break
        k = (r[M.GOLES_1], r[M.GOLES_2], r[M.PERIODO], r[M.MINUTOS])
        if k != ultimo:
            ultimo = k
            dice("periodo %d  %02X:%02X  %X-%X  %.0f s" % (k[2] + 1, k[3], r[M.SEGUNDOS], k[0], k[1], time.time() - t), flush=True)
    p.cuadros(30)
    p.guarda(nombre, nivel=nivel, goles=["%X" % gm[0], "%X" % gm[1]])
    return gm


def muestra(nombre="muestra"):
    """Sin tocar nada: el logotipo, el titulo y la demostracion."""
    p = Partida()
    while p.m.mem[M.DONDE] != 2:
        p.cuadros()
    while p.m.mem[M.DONDE] == 2:
        p.cuadros()
    p.guarda(nombre, nivel=0)


def dos(nombre="dos", topes=(-99, 3)):
    """Dos jugadores, los dos con sus teclas. El 1 solo defiende; el 2 deja de tirar cuando gana de tres."""
    p = Partida()
    p.empieza(0, True)
    r = p.m.mem
    final, planes = 0, [[], []]
    gm = None
    while not (final and r[M.DONDE] == 1):
        if r[M.PERIODO] == 2 and r[M.MARCAS_RELOJ] & 1:
            final = 1
        if final:
            gm = (r[M.GOLES_1], r[M.GOLES_2])
        if not jugando(r) or not r[0xE15B]:
            planes = [[], []]
            p.pon()
            p.cuadros()
            continue
        dif = r[M.GOLES_1] - r[M.GOLES_2]
        ahora = [del_equipo(q[0], e + 1) if q else () for e, q in enumerate(planes)]
        for e in (0, 1):
            if not planes[e]:
                _, _, g = decide(p, (dif, -dif)[e] >= topes[e], e + 1, ahora[1 - e])
                planes[e] = [t for t, n in g for _ in range(n)]
        p.pon(*del_equipo(planes[0].pop(0), 1), *del_equipo(planes[1].pop(0), 2))
        p.cuadros()
    p.cuadros(30)
    p.guarda(nombre, nivel=0, dos=True, goles=["%X" % gm[0], "%X" % gm[1]])
    return gm


def quieto(nombre, nivel=0, dos=False, guion=()):
    """Un partido sin tocar nada, o con un guion fijo [(teclas, cuadros)] que se repite."""
    p = Partida()
    p.empieza(nivel, dos)
    r = p.m.mem
    final, i, gm = 0, 0, None
    while not (final and r[M.DONDE] == 1):
        if r[M.PERIODO] == 2 and r[M.MARCAS_RELOJ] & 1:
            final = 1
        if final:
            gm = (r[M.GOLES_1], r[M.GOLES_2])
        if guion:
            total = sum(n for _, n in guion)
            k = i % total
            for t, n in guion:
                if k < n:
                    break
                k -= n
            p.pon(*(t if jugando(r) else ()))
        p.cuadros()
        i += 1
    p.cuadros(30)
    p.guarda(nombre, nivel=nivel, dos=dos, goles=["%X" % gm[0], "%X" % gm[1]])
    return gm


def repite(nombre):
    """Generador: vuelve a jugar la partida; da la maquina en cada cuadro del juego, recien servido."""
    d = lee(nombre)
    m = M.Maquina()
    m.enciende()
    teclas, i = d["teclas"], 0
    m.pulsa()
    for n in range(d["cuadros"]):
        while i < len(teclas) and teclas[i][0] == n:
            m.pulsa(*teclas[i][1])
            i += 1
        m.hasta(SERVIDO, tope=3000)
        yield n, m


PARTIDAS = {"botones": lambda: quieto("botones", 2, False, [(("espacio", "graph"), 1)]), "muestra": muestra, "dos": dos, "amateur": lambda: juega("amateur", 0, tope_goles=12), "semiprofesional": lambda: juega("semiprofesional", 1, tope_goles=4),
            "profesional": lambda: juega("profesional", 2, tope_goles=3), "perdido": lambda: quieto("perdido", 2), "dos_quietos": lambda: quieto("dos_quietos", 0, True)}

if __name__ == "__main__":
    print(PARTIDAS[sys.argv[1]]())
