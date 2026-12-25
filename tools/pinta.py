#!/usr/bin/env python3
"""El pintor propio: dibuja la pantalla desde la ROM, sin el cartucho en marcha. Recibe un estado (que se ve y donde: camara, marcador,
jugadores, disco, porteros, letrero) y transcribe las rutinas que lo pintan. tools/espejo.py saca el estado de una partida ejecutada y
compara el resultado, punto a punto, con lo que hay en la VRAM.

    im = pantalla(estado)      256 x 192 indices de color
"""
import functools
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

ANCHO, ALTO = 256, 192
FUERA = 0xF0


# ---------------------------------------------------------------- caracteres
@functools.lru_cache(maxsize=None)
def juego_del_titulo():
    """0x82D6: los 256 caracteres del titulo; y 0x8806: el logotipo, del C8 al DF."""
    d, c = bytearray(F.despliega(F.LETRAS_TITULO)[0]), bytearray(F.despliega(F.COLOR_TITULO)[0])
    return bytes(d), bytes(c)


@functools.lru_cache(maxsize=None)
def juego_de_la_pista(portero="izquierda", grada=(None, 0)):
    """0x831E, con el portero que toca en los caracteres 10 a 2F (0x5F77) y la grada como la deja 0x4360: (que lado, dibujo 0 o 1)."""
    d, c = bytearray(F.despliega(F.LETRAS_PISTA)[0]), bytearray(F.despliega(F.COLOR_PISTA)[0])
    if portero:
        a, b = F.PORTEROS[portero == "derecha"]
        d[0x80:0x180], c[0x80:0x180] = F.B(a, 0x100), F.B(b, 0x100)
    lado, dibujo = grada
    if lado:
        i = lado == "izquierda"
        en = (0x490, 0x5A0)[i]
        for destino, origen in ((d, F.PUBLICO[i]), (c, F.PUBLICO[2 + i])):
            t = F.B(origen, 0xF0)
            destino[en:en + 0xF0] = t[0x78:] + t[:0x78] if dibujo else t
    return bytes(d), bytes(c)


def pinta_caracteres(nombres, dibujos, colores, ancho=32):
    """nombres: filas de caracteres. dibujos y colores, 2048 bytes, o uno por tercio de pantalla."""
    o = bytearray()
    tercios = isinstance(dibujos, (list, tuple))
    for f in range(len(nombres) // ancho):
        d, c = (dibujos[f // 8], colores[f // 8]) if tercios else (dibujos, colores)
        fila = nombres[f * ancho:(f + 1) * ancho]
        for y in range(8):
            for n in fila:
                p, k = d[n * 8 + y], c[n * 8 + y]
                o += _OCTETO[p, k]
    return o


class _Octetos(dict):
    def __missing__(self, pk):
        p, k = pk
        v = self[pk] = bytes((k >> 4 if p >> (7 - x) & 1 else k & 15) for x in range(8))
        return v


_OCTETO = _Octetos()


# ---------------------------------------------------------------- sprites
@functools.lru_cache(maxsize=None)
def dibujos_de_sprites(pulidora=False, premio=False):
    """0x82B1; el descanso (0x699C) y el premio (0x664A) cargan los suyos encima."""
    d = bytearray(F.despliega(F.SPRITES)[0])
    if pulidora:
        d[:0x1A0] = F.B(F.PULIDORA, 0x1A0)
    if premio:
        d[:0x100] = F.B(0x6739, 0x100)
    return bytes(d)


def pinta_sprites(o, sprites, dibujos, limite=4, ancho=ANCHO, alto=ALTO):
    """sprites: [(y, x, dibujo, color)] en orden de prioridad. Cuatro por linea, como el TMS9918."""
    en_linea = [0] * alto
    puesto = set()
    for y, x, p, k in sprites:
        p &= 0xFC
        for f in range(16):
            ly = (y + 1 + f) & 0xFF if alto == ALTO else y + 1 + f
            if not 0 <= ly < alto:
                continue
            en_linea[ly] += 1
            if limite and en_linea[ly] > limite:
                continue
            bits = dibujos[p * 8 + f] << 8 | dibujos[p * 8 + 16 + f]
            for i in range(16):
                q = x + i
                if bits >> (15 - i) & 1 and 0 <= q < ancho and k & 15 and (ly, q) not in puesto:
                    puesto.add((ly, q))
                    o[ly * ancho + q] = k & 15
    return o


# ---------------------------------------------------------------- la pantalla del partido
def letras(t):
    return bytes(0x3B if c == "@" else ord(c) for c in t)


def marcador(e):
    """0x60F7, 0x6456 y 0x63F8: la fila de arriba. Goles, minutos y segundos en decimal codificado."""
    f = bytearray(F.B(0x616A, 32))
    if not e["dos"]:
        f[14:17] = F.B(0x618A, 3)
    g1, g2 = e["goles"]
    f[8:10] = bytes([0x20 if g1 < 16 else 0x30 + (g1 >> 4), 0x30 + (g1 & 15)])
    f[11:13] = bytes([0x30 + (g2 >> 4), 0x30 + (g2 & 15)]) if g2 >= 16 else bytes([0x30 + g2, 0x20])
    m, s = e["reloj"]
    f[24:29] = bytes([0x30 + (m >> 4) if m >> 4 else 0x20, 0x30 + (m & 15), 0x3A, 0x30 + (s >> 4), 0x30 + (s & 15)])
    return f


def pie(e):
    """0x6139: PERIOD y LEVEL."""
    f = bytearray(F.B(0x618D, 32))
    f[3:6] = F.B(0x6447 + 3 * e["periodo"], 3)
    f[26] = 0x31 + e["nivel"]
    if e["dos"]:
        f[19:29] = F.B(0x61AD, 10)
    return f


def vista(col, fila):
    """0x6612: 22 filas de 32 columnas de la pista."""
    return bytearray(b"".join(F.B(F.PISTA + F.ANCHO * (fila + f) + col, 32) for f in range(22)))


def pon_portero(v, camara, portero):
    """0x5EB8 y 0x64BE: portero = (columna, media fila, marcas), encima de la vista."""
    col, media, marcas = portero
    x, y = col - camara[0], (media >> 1) - camara[1]
    if not (x == -1 or 0 <= x < 32):
        return
    n = 36 if marcas & 4 else 0
    if marcas & 0x80:
        n += (marcas & 3) * 12
    d = F.B(0x5F2F + n + (media & 1) * 6, 6)
    solo = x in (-1, 31)
    x = max(x, 0)
    for f in range(3):
        for c in range(1 if solo else 2):
            v[(y - 1 + f) * 32 + x + c] = d[2 * f + c]         # la fila 0 de la pantalla es el marcador


def sprite_portero(camara, portero):
    """0x602E: el sprite rojo que lleva encima."""
    col, media, marcas = portero
    x = col - camara[0]
    if not (x == -1 or 0 <= x < 32):
        return None
    n = 24 if marcas & 4 else 0
    if marcas & 0x80:
        n += (marcas & 3) * 8
    dy, dx, p, k = F.B(0x6082 + n + (media & 1) * 4, 4)
    return dy + (((media >> 1) - camara[1]) * 8 & 0xFF), dx + x * 8 & 0xFF, p, k


def pon_letrero(n, que):
    """Los letreros del partido, encima de la vista."""
    a, donde, k = {"icing": (0x6515, 0x18D, 7), "gol": (0x65E1, 0x18E, 6), "fin": (0x65CA, 0x16B, 11), "gana1": (0x6554, 0xC8, 17), "gana2": (0x6565, 0xC8, 17),
                   "gana_ordenador": (0x6576, 0xC8, 17), "empate": (0x6587, 0xCB, 11), "kokowa": (0x65FE, 0xC6, 20)}[que]
    n[donde:donde + k] = F.B(a, k)


def pon_arbitro(n, saque, soltado):
    """0x49DE: dos por tres caracteres donde se saca."""
    a = 0x49C6 + 6 * soltado + (12 if saque else 0)
    d = F.W(0x4A70 + 2 * saque) - 0x3800
    for f in range(3):
        n[d + 32 * f:d + 32 * f + 2] = F.B(a + 2 * f, 2)


ANIMACIONES = ("patinar", "tirar", "caido")


def sprites_de(e):
    """Los 30 sprites del partido en su orden: cuerpo y cara de los seis, los seis palos, el portero, el disco, las dos flechas, la del pase y
    la mira. Cada jugador: ((y, x) del cuerpo, (y, x) del palo, mirada, animacion, paso, (mirada, animacion, paso) del palo, equipo) o None. La mira: (y, x, color, es la de la izquierda)."""
    cuerpos, palos = [], []
    for i, j in enumerate(e["jugadores"]):
        if j is None:
            cuerpos += [(FUERA,) * 4] * 2
            palos.append((FUERA,) * 4)
            continue
        (y, x), (py, px), cara, anim, paso, palo, equipo = j
        a, b, _ = F.postura(ANIMACIONES[anim], cara, paso, equipo)
        c = F.postura(ANIMACIONES[palo[1]], palo[0], palo[2])[2]
        cuerpos += [(y, x, a[0], a[1]), (y, x, b[0], b[1])]
        palos.append((py, px, c[0], c[1]))
    o = cuerpos + palos
    o.append((sprite_portero(e["camara"], e["portero"]) or (0, 0, 0, 0)) if e["portero"] else (FUERA,) * 4)
    o.append(tuple(e["disco"]) + (0x70, 1) if e["disco"] else (FUERA,) * 4)
    for q, p, k in (("flecha1", 0x74, 9), ("flecha2", 0x74, 5), ("pase", 0x74, None)):
        v = e.get(q)
        o.append((v[0], v[1], p, k or v[2]) if v else (FUERA,) * 4)
    v = e.get("mira")
    o.append((v[0], v[1], (0x7C, 0x80)[v[3]], v[2]) if v else (FUERA,) * 4)
    return o + [(FUERA,) * 4] * 6                                  # los otros seis que sube 0x8366: cuentan para los cuatro por linea


def nombres(e):
    v = vista(*e["camara"])
    if e.get("portero"):
        pon_portero(v, e["camara"], e["portero"])
    n = marcador(e) + v + pie(e)
    if e.get("arbitro"):
        pon_arbitro(n, *e["arbitro"])
    if e.get("letrero"):
        pon_letrero(n, e["letrero"])
    return n


def pantalla(e):
    d, c = juego_de_la_pista(e.get("lado", "izquierda"), e.get("grada", (None, 0)))
    modo = e.get("modo", "partido")
    if modo == "premio":
        d, c = juego_del_premio(e.get("lado", "izquierda"))
    o = pinta_caracteres(e.get("nombres") or nombres(e), d, c)
    s = sprites(e)
    pinta_sprites(o, (s if not e.get("al_reves") else s[::-1]), dibujos_de_sprites(modo == "descanso", modo == "premio"), e.get("limite", 4))
    return bytes(o)


def sprites(e):
    return {"partido": sprites_de, "descanso": lambda e: sprites_del_descanso(*e["pulidora"]), "final": lambda e: [(0, 0, 0, 0)] * 30,
         "premio": lambda e: sprites_del_premio() + [(0, 0, 0, 0)] * 22}[e.get("modo", "partido")](e)


# ---------------------------------------------------------------- las otras pantallas
def titulo(flecha=None):
    """0x61CA y, con flecha (0 a 2), 0x636A: elegir nivel."""
    n = bytearray(b" " * 768)
    if flecha is None:
        for a, k, x, y in F.LETREROS:
            n[y * 32 + x:y * 32 + x + k] = F.B(a, k)
    else:
        for a, k, d in ((0x639F, 12, 0xEA), (0x63AB, 9, 0x148), (0x63B4, 19, 0x188), (0x63C7, 14, 0x1C8)):
            n[d:d + k] = F.B(a, k)
        n[F.W(0x63F2 + 2 * flecha) - 0x3800] = 0x3C
    return bytes(pinta_caracteres(n, *juego_del_titulo()))


def logotipo(paso):
    """0x8806: tres filas de ocho caracteres; los colores salen de 48 lineas, empezando cada cuadro una mas abajo."""
    d, c = map(bytearray, juego_del_titulo())
    d[0xC8 * 8:0xE0 * 8] = F.B(0x88DF, 0xC0)
    for f in range(3):
        c[(0xC8 + 8 * f) * 8:(0xD0 + 8 * f) * 8] = F.B(0x88AF + paso + 8 * f, 8) * 8
    n = bytearray(b" " * 768)
    for f in range(3):
        n[0x12C + 32 * f:0x134 + 32 * f] = F.B(0x8897 + 8 * f, 8)
    return bytes(pinta_caracteres(n, bytes(d), bytes(c)))


TAPAS = {0x6B37: 0x6BE3, 0x6BBB: 0x6C07, 0x6BC0: 0x6C0F, 0x6BCD: 0x6BFF, 0x6BD2: 0x6BF7, 0x6BD7: 0x6BE3}      # que dos sprites pone cada rutina


def sprites_del_descanso(tapas, y, x, vuelta, paso):
    """Dos tapas del color del hielo, delante, y la pulidora en tres sprites (0x8CE0 y 0x8CF3). Los demas, fuera."""
    a = 0x8CE3 if not vuelta else 0x8CF6
    d = F.B(a + 8 * paso, 6)
    t = F.B(tapas, 8)
    s = [tuple(t[:4]), tuple(t[4:8])]
    dx = (0, -8, 8)
    s += [(y, (x + dx[i]) & 0xFF, d[2 * i], d[2 * i + 1]) for i in range(3)]
    return s + [(FUERA,) * 4] * 25


def premio(n):
    """0x6647: encima de lo que hubiera en la pantalla."""
    n = bytearray(n)
    for i in range(5):
        n[0x1EC + 32 * i:0x1EF + 32 * i] = F.B(0x6712 + 3 * i, 3)
    for i in range(3):
        n[0x1CF + 32 * i:0x1D7 + 32 * i] = F.B(0x6721 + 8 * i, 8)
    return n


def juego_del_premio(portero="izquierda"):
    d, c = map(bytearray, juego_de_la_pista(portero))
    d[0x490:0x540], c[0x490:0x540] = F.B(0x6839, 0xB0), F.B(0x68E9, 0xB0)
    return bytes(d), bytes(c)


def sprites_del_premio():
    d = F.B(0x66F2, 32)
    return [tuple(d[4 * i:4 * i + 4]) for i in range(8)]
