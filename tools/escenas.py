#!/usr/bin/env python3
"""Los GIF jugados. Cada partida (tools/jugador.py) se repite con sus teclas; de cada una se cortan los trozos que piden las ESCENAS. Cada cuadro
lo pinta tools/pinta.py con los datos de la ROM y se coteja con la VRAM del cartucho; lo que dura es lo que tardo el MSX.

Uso: escenas.py <carpeta> [partida ...]
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import espejo as E  # noqa: E402
import jugador as J  # noqa: E402
import maquina as M  # noqa: E402
import pinta as P  # noqa: E402
import vdp  # noqa: E402

SUCESOS = {0x4EDC: "golpe", 0x58BF: "gol", 0x598E: "atrapa", 0x5944: "rechaza", 0x5386: "icing", 0x50BC: "caida", 0x5647: "coge", 0x4A04: "saque", 0x568B: "le_da",
           0x6999: "descanso", 0x4926: "final", 0x6647: "premio", 0x4F9E: "choque"}


def corre(nombre, al_cuadro=None, desde=0, hasta=None, mira=True):
    """Repite la partida con el espejo. al_cuadro(n, maquina, estado). Devuelve [(cuadro, suceso, datos)]."""
    d = J.lee(nombre)
    m = M.Maquina()
    m.enciende()
    t, i, n, e, suc = d["teclas"], 0, 0, None, []
    m.pulsa()
    fin = min(hasta or d["cuadros"], d["cuadros"])
    r = m.mem

    def apunta(p):
        dato = {"golpe": lambda: (("tiro" if r[0xE14E] & 8 else "pase"), 1 + (r[M.CUAL] > 2)), "gol": lambda: 1 + (m.z.a & 1), "coge": lambda: (r[M.CUAL], r[M.DE_QUIEN])}
        s = SUCESOS[p]
        suc.append((n, s, dato[s]() if s in dato else None))
    while n < fin:
        while i < len(t) and t[i][0] == n:
            m.pulsa(*t[i][1])
            i += 1
        if e is None:
            if m.hasta(J.SERVIDO, 0x4069, 0x8666, tope=3000) != J.SERVIDO:       # empieza un partido, o la demostracion
                e = E.Espejo(m)
                e.sucesos, e.al_suceso = SUCESOS, apunta
                continue
            s = None
        else:
            s = e.paso()
        n += 1
        if r[M.DONDE] == 1:
            e = None
        if al_cuadro and n >= desde:
            al_cuadro(n, m, s if e else None)
    return suc


def imagen(o, escala=1):
    from PIL import Image
    im = Image.frombytes("P", (256, len(o) // 256), bytes(o))
    im.putpalette([v for c in vdp.PALETA for v in c] + [0] * 720)
    return im if escala == 1 else im.resize((im.width * escala, im.height * escala), Image.NEAREST)


def gif(ruta, cuadros, escala=1, tope=None):
    """cuadros: [(instante en cuadros del MSX, indices)]. Junta los iguales y reparte el tiempo en centesimas sin acumular error."""
    junto = []
    for t, o in cuadros[:-1]:
        if not junto or junto[-1][1] != o:
            junto.append((t, o))
    fin = cuadros[-1][0]
    ini = junto[0][0]
    marcas = [round((t - ini) * 100 / 60) for t, _ in junto] + [round((fin - ini) * 100 / 60)]
    dur = [max(2, b - a) * 10 for a, b in zip(marcas, marcas[1:])]
    ims = [imagen(o, escala) for _, o in junto]
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=dur, loop=0, optimize=False, disposal=1)
    print("%-34s %4d imagenes, %.1f s, %d KB" % (os.path.basename(ruta), len(ims), (fin - ini) / 60, os.path.getsize(ruta) // 1024), flush=True)


def busca(suc, que, dato=None, n=0, antes=None):
    """El cuadro del suceso n-esimo de esa clase; antes: que justo delante haya pasado esa otra cosa."""
    k = [i for i, (_, s, d) in enumerate(suc) if s == que and (dato is None or (dato(d) if callable(dato) else d == dato))]
    if antes:
        k = [i for i in k if any(s == antes[0] and (antes[1] is None or d == antes[1]) and suc[i][0] - c < antes[2] for c, s, d in suc[max(0, i - 6):i])]
    return suc[k[n]][0]


def robo(d):
    """Lo coge uno de un equipo cuando lo llevaba el otro."""
    return d[1] & 1 and (d[0] > 2) != bool(d[1] & 2)


# nombre del GIF: (partida, suceso, dato, cual, cuadros antes, cuadros despues, algo justo antes, uno de cada cuantos cuadros)
ESCENAS = {
    "saque": ("amateur", "saque", None, 1, 1, 190, None, 1),
    "gol_amateur": ("amateur", "gol", 1, 2, 120, 90, None, 1),
    "gol_semiprofesional": ("semiprofesional", "gol", 1, 1, 120, 90, None, 1),
    "gol_profesional": ("profesional", "gol", 1, 1, 120, 90, None, 1),
    "gol_encajado": ("perdido", "gol", 2, 1, 120, 90, None, 1),
    "publico_celebra": ("amateur", "gol", 1, 0, 0, 330, None, 2),
    "portero_atrapa": ("amateur", "atrapa", None, 0, 100, 60, None, 1),
    "portero_rechaza": ("perdido", "rechaza", None, 0, 70, 60, None, 1),
    "choque_y_caida": ("amateur", "caida", None, 0, 40, 70, None, 1),
    "robo": ("profesional", "coge", robo, 0, 60, 60, None, 1),
    "pase_del_ordenador": ("perdido", "golpe", ("pase", 2), 0, 40, 60, None, 1),
    "icing": ("perdido", "icing", None, 0, 130, 100, None, 1),
    "descanso": ("profesional", "descanso", None, 0, 2, 560, None, 3),
    "descanso_diez_goles": ("amateur", "descanso", None, 0, 2, 850, None, 3),
    "final_perdido": ("perdido", "final", None, 0, 90, 120, None, 2),
    "final_premio": ("amateur", "final", None, 0, 90, 120, None, 2),
    "dos_jugadores": ("dos", "gol", 2, 0, 150, 60, None, 1),
    "demostracion": ("muestra", "golpe", None, 0, 250, 250, None, 1),
}


def graba(carpeta, partida):
    suc = corre(partida)
    cortes = {}
    for n, (p, que, dato, cual, a, b, antes, cada) in ESCENAS.items():
        if p == partida:
            c = busca(suc, que, dato, cual, antes)
            cortes[n] = (c - a, c + b, [], cada)
    if not cortes:
        return 0, 0
    miradas, malas = [0], [0]

    def al_cuadro(n, m, s):
        d = [c for c in cortes.values() if c[0] <= n < c[1] and (n - c[0]) % c[3] == 0]
        if not d or s is None:
            return
        o = P.pantalla(s) if m.vr[1] & 0x40 else bytes([m.vr[7] & 15]) * 49152
        miradas[0] += 1
        malas[0] += o != m.indices()
        for c in d:
            c[2].append((m.cuadro, o))
    corre(partida, al_cuadro, min(c[0] for c in cortes.values()), max(c[1] for c in cortes.values()))
    for n, (_, _, q, _) in cortes.items():
        gif(os.path.join(carpeta, n + ".gif"), q)
    print("%s: %d cuadros cotejados, %d distintos" % (partida, miradas[0], malas[0]), flush=True)
    return miradas[0], malas[0]


def animaciones(carpeta):
    """Las que no hace falta jugar: el logotipo, la grada y lo que hace un jugador, al ritmo medido (dos cuadros del MSX por cada uno del juego)."""
    import imagenes as I
    gif(os.path.join(carpeta, "logotipo.gif"), [(2 * i, P.logotipo(2 * i % 25)) for i in range(26)], 2)
    for lado, cam in (("izquierda", (0, 5)), ("derecha", (0x24, 5))):
        o = []
        for i in (0, 1):
            d, c = P.juego_de_la_pista(lado, (lado, i))
            v = P.pinta_caracteres(P.vista(*cam), d, c)
            x = 0 if lado == "izquierda" else 256 - 56
            o.append(b"".join(bytes(v[y * 256 + x:y * 256 + x + 56]) for y in range(176)))
        gif2(os.path.join(carpeta, "publico_%s.gif" % lado), [(0, o[0]), (128, o[1]), (256, o[0])], 56, 3)

    def pinta_todos(anim, paso):
        cosas = [(20 + 52 * f + 208 * eq, 22, P.F.postura(anim, cara, paso, eq)) for eq in (0, 1) for f, cara in enumerate(P.F.CARAS)]
        return I.lamina(416, 60, cosas)
    patin = [(0, 0), (6, 1), (10, 0)]                                  # tres cuadros del juego un dibujo y dos el otro
    gif2(os.path.join(carpeta, "jugador_patina.gif"), [(t, pinta_todos("patinar", p)) for t, p in patin], 416, 2)
    tiro = [(8 * i, i + 1) for i in range(7)]                          # 28 cuadros del juego, del dibujo 1 al 7, cuatro cada uno; el disco sale en el 14
    gif2(os.path.join(carpeta, "jugador_tira.gif"), [(t, pinta_todos("tirar", p)) for t, p in tiro] + [(56, pinta_todos("patinar", 0)), (90, pinta_todos("patinar", 0))], 416, 2)
    gif2(os.path.join(carpeta, "jugador_cae.gif"), [(0, pinta_todos("patinar", 0)), (40, pinta_todos("caido", 0)), (120, pinta_todos("patinar", 0)), (150, b"")], 416, 2)


def gif2(ruta, cuadros, ancho, escala):
    """Como gif(), con otro ancho y sin juntar."""
    from PIL import Image
    ims = []
    for _, o in cuadros[:-1]:
        im = Image.frombytes("P", (ancho, len(o) // ancho), bytes(o))
        im.putpalette([v for c in vdp.PALETA for v in c] + [0] * 720)
        ims.append(im.resize((ancho * escala, im.height * escala), Image.NEAREST))
    marcas = [round(t * 100 / 60) for t, _ in cuadros]
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=[10 * (b - a) for a, b in zip(marcas, marcas[1:])], loop=0, optimize=False, disposal=1)
    print("%-34s %4d imagenes" % (os.path.basename(ruta), len(ims)), flush=True)


if __name__ == "__main__":
    if not sys.argv[2:]:
        animaciones(sys.argv[1])
    for p in sys.argv[2:] or sorted({e[0] for e in ESCENAS.values()}):
        graba(sys.argv[1], p)
