#!/usr/bin/env python3
"""Los formatos del cartucho, leidos de la ROM: graficos comprimidos, la pista, los trozos de fondo que se cambian, los dibujos de los
jugadores, los letreros y los sonidos. Aqui no se ejecuta nada del juego ni se dibuja."""
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
ORG = 0x4000
with open(os.path.join(RAIZ, "icehockey.rom"), "rb") as _f:
    ROM = _f.read()

# los bloques comprimidos: 2048 bytes cada uno al desplegarlos
LETRAS_TITULO, LETRAS_PISTA, COLOR_TITULO, COLOR_PISTA, SPRITES = 0x9200, 0x9691, 0x9D61, 0x9FE3, 0xA3C3
PISTA, ANCHO, ALTO = 0xAA44, 68, 32
PULIDORA = 0xB2C4                     # los sprites del descanso, 416 bytes seguidos
PUBLICO = (0x44C9, 0x45B9, 0x46A9, 0x4799)       # dibujos y colores del publico: fondo derecho e izquierdo
PORTEROS = ((0xB464, 0xB664), (0xB564, 0xB764))  # dibujos y colores del portero de la izquierda y del de la derecha
SONIDOS = {0x81 + i: ROM[0x390E + 2 * i] | ROM[0x390F + 2 * i] << 8 for i in range(15)}


def B(a, n):
    return ROM[a - ORG:a - ORG + n]


def W(a):
    return ROM[a - ORG] | ROM[a - ORG + 1] << 8


def despliega(a, n=0x800):
    """0x8EF1: un byte de cuenta; con el bit 7, esos bytes seguidos; sin el, uno repetido. Devuelve (bytes, donde acaba)."""
    o = bytearray()
    while len(o) < n:
        k = ROM[a - ORG]
        if k & 0x80:
            k = min(k & 0x7F, n - len(o))                 # el ultimo grupo se corta al llegar a n
            o += B(a + 1, k)
            a += 1 + k
        else:
            o += B(a + 1, 1) * min(k, n - len(o))
            a += 2
    return bytes(o), a


def pista():
    """32 filas de 68 caracteres."""
    return [B(PISTA + ANCHO * f, ANCHO) for f in range(ALTO)]


# ---------------------------------------------------------------- los dibujos de los jugadores: 0x8A1A
CARAS = {5: 0, 6: 1, 9: 2, 10: 3}       # 0x8A6A: arriba-izquierda, abajo-izquierda, arriba-derecha, abajo-derecha; las demas dan 0
POSTURAS = {"patinar": 0x8B37, "tirar": 0x8B9A, "caido": 0x8C9D}
COLOR_EQUIPO = (8, 5)                   # 0x8ADD: el equipo 1 y el equipo 2


def postura(nombre, cara, paso, equipo=0):
    """Los tres sprites de un paso: [(patron, color, dy, dx)] en orden de sprite."""
    a = POSTURAS[nombre]
    ultimo = ROM[a + 1 - ORG]
    e = B(a + 3 + 8 * ((ultimo + 1) * ROM[0x8A6A - ORG + cara] + paso), 8)
    s = lambda v: v - 256 if v > 127 else v                      # noqa: E731
    return [(e[0], COLOR_EQUIPO[equipo], 0, 0), (e[2], e[3], 0, 0), (e[4], e[5], s(e[6]), s(e[7]))]


def pasos(nombre):
    """Cuantos pasos tiene y cuantos cuadros del juego dura cada uno."""
    a = POSTURAS[nombre]
    return ROM[a + 1 - ORG] + 1, ROM[a - ORG]


def texto(a, n):
    return "".join(chr(c) if 32 <= c < 0x5B else "(c)" if c == 0x3B else "?" for c in B(a, n)).replace(";", "(c)")


# ---------------------------------------------------------------- los letreros: (texto, donde, cuantos, columna, fila)
LETREROS = [(0x627E, 5, 14, 2), (0x6283, 10, 11, 3), (0x628D, 16, 8, 4), (0x629D, 16, 8, 5), (0x62AD, 22, 5, 6), (0x62C3, 22, 5, 7), (0x62D9, 8, 12, 8), (0x62E1, 9, 11, 9),
            (0x62EA, 18, 7, 10), (0x62FC, 18, 7, 11), (0x630E, 18, 7, 12), (0x6320, 17, 7, 13), (0x6331, 23, 4, 17), (0x6348, 23, 4, 19), (0x635F, 11, 10, 22)]
