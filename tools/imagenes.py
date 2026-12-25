#!/usr/bin/env python3
"""Las laminas y las pantallas fijas, dibujadas desde la ROM con tools/pinta.py. No ejecuta el juego.

Uso: imagenes.py <carpeta>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import pinta as P  # noqa: E402
import vdp  # noqa: E402

PAL = vdp.PALETA
HIELO = 7


def _pil():
    from PIL import Image, ImageDraw
    return Image, ImageDraw


def a_imagen(o, ancho=256):
    Image, _ = _pil()
    im = Image.frombytes("P", (ancho, len(o) // ancho), bytes(o))
    im.putpalette([v for c in PAL for v in c] + [0] * 720)
    return im.convert("RGB")


def guarda(im, carpeta, nombre, escala=1):
    Image, _ = _pil()
    if escala > 1:
        im = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
    im.save(os.path.join(carpeta, nombre + ".png"))
    print("%-34s %d x %d" % (nombre, *im.size))


def pista_entera():
    d, c = P.juego_de_la_pista(None)
    return bytes(P.pinta_caracteres(b"".join(F.pista()), d, c, F.ANCHO))


def lamina(ancho, alto, cosas, dibujos=None, fondo=HIELO):
    """cosas: [(x, y, [sprites (patron, color, dy, dx)])] sobre un fondo liso, sin el limite de cuatro por linea."""
    o = bytearray([fondo]) * (ancho * alto)
    for x, y, ss in cosas:
        P.pinta_sprites(o, [(y + dy - 1, x + dx, p, k) for p, k, dy, dx in ss], dibujos or P.dibujos_de_sprites(), 0, ancho, alto)
    return bytes(o)


def pantallas(d):
    guarda(a_imagen(P.logotipo(10)), d, "pantalla_logotipo", 2)
    guarda(a_imagen(P.titulo()), d, "pantalla_titulo", 2)
    for n in range(3):
        guarda(a_imagen(P.titulo(n)), d, "pantalla_nivel_%d" % (n + 1), 2)
    base = dict(dos=False, goles=(3, 1), reloj=(0, 0), periodo=2, nivel=0, camara=(0x12, 5), portero=None, jugadores=[None] * 6, disco=None, modo="final")
    n = P.nombres(base)
    for nombre, l, dos, g in (("gana_1", "gana1", False, (3, 1)), ("gana_2", "gana2", True, (1, 3)), ("gana_ordenador", "gana_ordenador", False, (1, 3)), ("empate", "empate", True, (2, 2))):
        e = dict(base, dos=dos, goles=g)
        n = P.nombres(e)
        P.pon_letrero(n, l)
        P.pon_letrero(n, "fin")
        guarda(a_imagen(P.pantalla(dict(e, nombres=n))), d, "final_" + nombre, 2)
    e = dict(base, goles=(6, 1))
    n = P.nombres(e)
    P.pon_letrero(n, "gana1")
    P.pon_letrero(n, "fin")
    guarda(a_imagen(P.pantalla(dict(e, nombres=P.premio(n), modo="premio"))), d, "premio_nice", 2)
    e = dict(base, goles=(0, 0), reloj=(0x20, 0), periodo=0, letrero="kokowa", modo="partido")
    guarda(a_imagen(P.pantalla(e)), d, "letrero_kokowa_sin_uso", 2)


def pista(d):
    Image, Draw = _pil()
    im = a_imagen(pista_entera(), 544)
    guarda(im, d, "pista")
    guarda(im.resize((272, 128), Image.BOX), d, "pista_peq")
    im = im.resize((1088, 512), Image.NEAREST)
    q = Draw.Draw(im)
    nada = (0, 0, 0)

    def raya(col, t, c, y=20):
        q.line([(col * 16, 14), (col * 16, 498)], fill=c, width=3)
        q.text((col * 16 + 5, y), t, fill=nada)
    raya(8, "icing", (200, 0, 0))
    raya(58, "icing", (200, 0, 0))
    raya(33, "mitad", (0, 0, 160))
    raya(26, "el programa tira de aqui a la izquierda", (0, 120, 0), 480)
    raya(42, "y de aqui a la derecha", (0, 120, 0), 480)
    for a in range(0x42E8, 0x4360, 24):
        for i in range(6):
            x, y = F.B(a + 2 * i, 2)
            k = (180, 0, 0) if i < 3 else (0, 0, 220)
            if a == 0x42E8:
                q.ellipse([x * 16 - 2, y * 16 - 2, x * 16 + 18, y * 16 + 18], outline=k, width=3)
                q.text((x * 16 + 5, y * 16 + 2), str(i % 3 + 1), fill=k)
    guarda(im, d, "pista_anotada")


def jugadores(d):
    cols = [("patinar", 0), ("patinar", 1)] + [("tirar", i) for i in range(1, 8)] + [("caido", 0)]
    for eq in (0, 1):
        cosas = [(20 + 52 * c, 18 + 52 * f, F.postura(n, cara, p, eq)) for f, cara in enumerate(F.CARAS) for c, (n, p) in enumerate(cols)]
        guarda(a_imagen(lamina(52 * len(cols), 52 * 4, cosas), 52 * len(cols)), d, "jugadores_equipo_%d" % (eq + 1), 2)


def portero(d):
    """Doce posturas: cada una, seis caracteres y el sprite rojo encima."""
    ancho = 6 * 40
    o = bytearray([HIELO]) * (ancho * 80)
    for lado in (0, 1):
        dd, cc = P.juego_de_la_pista(("izquierda", "derecha")[lado])
        for i in range(6):
            t = F.B(0x5F2F + 36 * lado + 6 * i, 6)
            x0, y0 = 8 + 40 * i, 8 + 40 * lado
            m = P.pinta_caracteres(t, dd, cc, 2)
            for y in range(24):
                o[(y0 + y) * ancho + x0:(y0 + y) * ancho + x0 + 16] = m[y * 16:y * 16 + 16]
            dy, dx, p, k = F.B(0x6082 + 24 * lado + 4 * i, 4)
            P.pinta_sprites(o, [(y0 + dy - 1, x0 + dx, p, k)], P.dibujos_de_sprites(), 0, ancho, 80)
    guarda(a_imagen(o, ancho), d, "porteros", 4)


def menudos(d):
    cosas = [(4 + 20 * i, 4, [(p, k, 0, 0)]) for i, (p, k) in enumerate(((0x70, 1), (0x74, 9), (0x74, 5), (0x74, 15), (0x74, 11), (0x80, 9), (0x7C, 5)))]
    guarda(a_imagen(lamina(144, 24, cosas), 144), d, "disco_y_flechas", 4)
    o = bytearray()
    dd, cc = P.juego_de_la_pista(None)
    n = bytearray(b" " * 32 * 5)
    for i in range(4):
        for f in range(3):
            n[32 * (f + 1) + 2 + 6 * i:32 * (f + 1) + 4 + 6 * i] = F.B(0x49C6 + 6 * i + 2 * f, 2)
    o = P.pinta_caracteres(n, dd, cc)
    guarda(a_imagen(o).crop((0, 0, 208, 40)), d, "arbitro", 4)


def pulidora(d):
    s = P.dibujos_de_sprites(True)
    cosas = []
    for v, a in enumerate((0x8CE3, 0x8CF6)):
        for i in range(2):
            q = F.B(a + 8 * i, 6)
            cosas.append((16 + 44 * (2 * v + i), 4, [(q[2 * k], q[2 * k + 1], 0, (0, -8, 8)[k]) for k in range(3)]))
    guarda(a_imagen(lamina(180, 24, cosas, s), 180), d, "pulidora", 4)


def restos(d):
    """0xB864: 27 caracteres y sus colores, tres figuras de 3 x 3 que no usa nadie."""
    dd, cc = F.B(0xB864, 216), F.B(0xB93C, 216)
    n = [f * 3 + c + 9 * k for f in range(3) for k in range(3) for c in range(3)]
    o = P.pinta_caracteres(bytes(n), dd, cc, 9)
    guarda(a_imagen(o, 72), d, "figuras_sin_uso", 5)


def juegos(d):
    todos = bytes(range(256))
    for n, (a, b) in (("titulo", P.juego_del_titulo()), ("pista", P.juego_de_la_pista(None))):
        guarda(a_imagen(P.pinta_caracteres(todos, a, b)), d, "caracteres_" + n, 3)
    for n, s, k in (("sprites", P.dibujos_de_sprites(), 64), ("sprites_pulidora", P.dibujos_de_sprites(True), 13), ("sprites_premio", P.dibujos_de_sprites(False, True), 8)):
        alto = (k + 15) // 16 * 18 + 2
        cosas = [(2 + 18 * (i % 16), 2 + 18 * (i // 16), [(4 * i, 15, 0, 0)]) for i in range(k)]
        guarda(a_imagen(lamina(290, alto, cosas, s, 1), 290), d, n, 3)


def tiros(d):
    """Lo medido por tools/medidas.py: desde donde entra un tiro a la porteria izquierda, con el portero solo y en el centro."""
    import json
    Image, Draw = _pil()
    ruta = os.path.join(os.path.dirname(AQUI), "work", "medidas.json")
    with open(ruta, encoding="utf-8") as f:
        m = json.load(f)
    base = a_imagen(pista_entera(), 544).crop((0, 0, 256, 256)).resize((512, 512), Image.NEAREST)
    im = Image.new("RGB", (3 * 520 - 8, 512), (255, 255, 255))
    flecha = {"centro": "-", "arriba": "/", "abajo": "\\"}
    for n in range(3):
        q = base.copy()
        t = Draw.Draw(q)
        t.text((230, 4), "LEVEL %d" % (n + 1), fill=(0, 0, 0))
        for i, fila in enumerate(m["filas"]):
            for j, col in enumerate(m["columnas"]):
                v = {k: m["tiros"]["%d %s" % (n + 1, k)][i][j] for k in flecha}
                k = max(v, key=v.get)
                x, y, r = col * 16 + 8, fila * 16 + 8, 11
                c = (0, 130, 0) if v[k] == m["azares"] else (230, 170, 0) if v[k] else (150, 150, 150)
                t.ellipse([x - r, y - r, x + r, y + r], fill=c if v[k] else None, outline=c, width=2)
                if v[k]:
                    dy = {"centro": 0, "arriba": -7, "abajo": 7}[k]
                    t.line([(x + 7, y - dy), (x - 7, y + dy)], fill=(255, 255, 255), width=3)
        im.paste(q, (n * 520, 0))
    guarda(im, d, "tiros_por_nivel")


def todo(d):
    os.makedirs(d, exist_ok=True)
    for f in (pantallas, pista, jugadores, portero, menudos, pulidora, restos, juegos, tiros):
        f(d)


if __name__ == "__main__":
    todo(sys.argv[1] if len(sys.argv) > 1 else "work/web")
