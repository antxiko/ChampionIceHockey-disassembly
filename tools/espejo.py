#!/usr/bin/env python3
"""El espejo: mientras el cartucho corre en tools/maquina.c, saca de sus variables que hay en la pantalla, la dibuja con tools/pinta.py (que
solo lee la ROM) y la compara, punto a punto, con lo que hay en la VRAM."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402
import pinta as P  # noqa: E402

FONDO, SERVIDO = 0x41F3, 0x4290                          # antes de pintar el fondo; el cuadro ya servido
GOL, ICING, ARBITRO, VISTA_NUEVA, DIBUJO = 0x65D5, 0x6509, 0x49DE, 0x60F7, 0x8A1A
PATINA, LETRA, FINAL, GANA, FIN, PREMIO = 0x6999, 0x6AC8, 0x4926, 0x651C, 0x65BE, 0x6647          # el descanso y el final
GRADAS = {0x438E: ("derecha", 0), 0x43BE: ("izquierda", 0), 0x43EB: ("derecha", 1), 0x445A: ("izquierda", 1)}


class Espejo:
    """paso() corre un cuadro del juego y devuelve el estado para pinta.pantalla()."""

    def __init__(self, m):
        self.m, self.lado, self.letrero, self.arbitro, self.nombres, self.grada = m, "izquierda", None, None, None, (None, 0)
        self.modo, self.tapas = "partido", 0x6BE3
        self.sucesos, self.al_suceso = (), None                # otras direcciones donde parar, y a quien avisar
        self.dibujo = [(5, 0, 0)] * 6                          # lo ultimo que se ha dibujado de cada uno: mirada, animacion y paso
        self.palo, self.equipo, self.cruzados = [(5, 0, 0)] * 6, [0, 0, 0, 1, 1, 1], 0

    def paso(self, tope=2000):
        m, r = self.m, self.m.mem
        while True:
            p = m.hasta(FONDO, SERVIDO, GOL, ICING, ARBITRO, VISTA_NUEVA, DIBUJO, PATINA, LETRA, FINAL, GANA, FIN, PREMIO, *GRADAS, *P.TAPAS, *self.sucesos, tope=tope)
            if p in self.sucesos:
                self.al_suceso(p)
            if p is None:
                return None
            if p == SERVIDO:
                return self.estado()
            if p == VISTA_NUEVA:
                self.letrero = self.arbitro = None
                self.modo = "descanso" if self.modo == "descanso" and m.w(m.z.sp) == 0x69AE else "partido"
                self.grada = (None, 0)
                self.nombres = bytearray(32) + P.vista(*P.F.B(0x61BA + 2 * r[0xE058], 2)) + bytearray(32)
            elif p == PATINA:
                self.modo = "descanso"
            elif p in P.TAPAS:
                self.tapas = P.TAPAS[p]
            elif p == LETRA:                                           # 0x6AA5: la letra de la columna por la que pasa
                hl = m.z.h << 8 | m.z.l
                self.nombres[0x18B + (hl - 0x6AD3) % 10] = P.F.B(hl, 1)[0]
            elif p == FINAL:
                self.modo = "final"
            elif p in (GANA, FIN):
                a, b = r[M.GOLES_1], r[M.GOLES_2]
                P.pon_letrero(self.nombres, "fin" if p == FIN else "empate" if a == b else "gana1" if a > b else "gana2" if r[M.JUGADORES] & 2 else "gana_ordenador")
            elif p == PREMIO:
                self.modo = "premio"
                self.nombres = P.premio(self.nombres)
            elif p in GRADAS:
                self.grada = GRADAS[p]
            elif p == DIBUJO:
                i, j = (m.z.ix - M.FICHAS) // 32, r[M.CUAL]
                if i < 6:
                    self.dibujo[i] = (r[m.z.ix + 6] & 15, r[m.z.ix + 8] >> 3 & 3, r[m.z.ix + 8] & 7)
                    self.equipo[i] = int(j > 2)                # 0x8AD6: y el color del cuerpo, tambien
                    if j < 6:                                  # 0x8AFC: el palo va por 0xE014, no por la ficha
                        self.palo[j] = self.dibujo[i]
                        if i != j:
                            self.cruzados += 1
            elif p == GOL:
                self.letrero = "gol"
                P.pon_letrero(self.nombres, "gol")
            elif p == ICING:
                self.letrero = "icing"
                P.pon_letrero(self.nombres, "icing")
            elif p == ARBITRO:
                hl = m.z.h << 8 | m.z.l
                self.arbitro = (r[0xE058], int(hl in (0x49CC, 0x49D8)))
                P.pon_arbitro(self.nombres, *self.arbitro)
            elif p == FONDO:
                self.mira_lado()
                if r[0xE020] & 0xC0:
                    self.vista()

    def mira_lado(self):
        """0x5F77: los dibujos del portero cambian al cruzar el centro."""
        r = self.m.mem
        x = r[M.CAM_X]
        if r[0xE058]:
            self.lado = "izquierda" if x < 0x12 else "derecha"
        elif x in (0x0D, 0x0E):
            self.lado = "izquierda"
        elif x in (0x16, 0x17):
            self.lado = "derecha"

    def vista(self):
        r = self.m.mem
        cam = (r[M.CAM_X], r[M.CAM_Y])
        v = P.vista(*cam)
        if r[0xE020] & 0x80:
            for i in (0xE043, 0xE04B):
                if r[i + 7] & 0x80:
                    P.pon_portero(v, cam, (r[i], r[i + 1], r[i + 2]))
        self.nombres = bytearray(32) + v + bytearray(32)

    def estado(self):
        m, r = self.m, self.m.mem
        s = M.SPRITES
        jug = []
        for i in range(6):
            f, a, p = M.FICHAS + 32 * i, s + 8 * i, M.PALOS + 4 * i
            if not r[f + 0x10] & 0x80:
                jug.append(None)
                continue
            jug.append(((r[a], r[a + 1]), (r[p], r[p + 1]), *self.dibujo[i], self.palo[i], self.equipo[i]))

        def par(a, *mas):
            return None if r[a + 2] == 0xF0 else (r[a], r[a + 1]) + mas
        k = [i for i in (0xE043, 0xE04B) if r[i] - r[M.CAM_X] == -1 or 0 <= r[i] - r[M.CAM_X] < 32]
        k = k[0] if k else 0xE043
        e = dict(dos=bool(r[M.JUGADORES] & 2), goles=(r[M.GOLES_1], r[M.GOLES_2]), reloj=(r[M.MINUTOS], r[M.SEGUNDOS]), periodo=r[M.PERIODO], nivel=r[M.NIVEL],
                 camara=(r[M.CAM_X], r[M.CAM_Y]), portero=(r[k], r[k + 1], r[k + 2]) if r[0xE1CA] != 0xF0 else None, jugadores=jug, disco=par(M.DISCO_Y) if r[0xE1CF] == 1 else None,
                 flecha1=par(0xE1D0), flecha2=par(0xE1D4), pase=par(0xE1D8, r[0xE1DB]), mira=par(0xE1DC, r[0xE1DF], r[0xE1DE] == 0x80), lado=self.lado, grada=self.grada,
                 letrero=self.letrero, arbitro=self.arbitro, al_reves=bool(r[M.CUENTA] & 1))       # la cuenta ya ha subido: impar, se subieron al reves
        e["modo"] = self.modo
        if self.modo == "descanso":
            f = 0xE160
            e["pulidora"] = (self.tapas, r[0xE188], r[0xE189], r[f + 8] >> 3 & 1, r[f + 8] & 7)
        n = self.nombres
        n[:32], n[736:] = P.marcador(e), P.pie(e)
        e["nombres"] = bytes(n)
        return e


def sprites_iguales(m, e):
    """Los 30 sprites que da el pintor contra los que ha puesto el juego en 0xE180."""
    r = bytes(m.mem[M.SPRITES:M.SPRITES + 120])
    return [i for i, q in enumerate(P.sprites(e)) if tuple(r[4 * i:4 * i + 4]) != tuple(q)]


def distintos(m, e):
    a, b = P.pantalla(e), m.indices()
    return sum(x != y for x, y in zip(a, b))
