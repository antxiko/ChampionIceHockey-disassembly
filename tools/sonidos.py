#!/usr/bin/env python3
"""Las musicas y los sonidos, sacados ejecutando el motor del cartucho: se deja el numero en 0xE280 y se llama a 0x78CC sesenta veces por
segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

PIEZAS = [("musica_titulo", 0x81), ("musica_empieza_periodo", 0x82), ("musica_partido", 0x83), ("musica_descanso", 0x84), ("musica_final", 0x85), ("fx_golpe_de_palo", 0x87),
          ("fx_fin_de_periodo", 0x88), ("fx_publico", 0x89), ("fx_portero", 0x8A), ("fx_choque", 0x8B), ("fx_rebote", 0x8C), ("fx_bocina", 0x8E), ("fx_silbato", 0x8F),
          ("sin_uso_86", 0x86), ("sin_uso_8D", 0x8D)]
MOTOR, PEDIDO, VOCES, FICHA = 0x78CC, 0xE280, 0xE282, 0x1C


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []
        self.mem[PEDIDO] = 0x80

    def _bios(self):
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
        super()._bios()

    def cuadro(self):
        self.escr = []
        self.llama(MOTOR)
        return self.escr

    def suena(self):
        return self.mem[PEDIDO] != 0x80 or any(self.mem[VOCES + FICHA * v] & 0x80 for v in range(5))

    def estado(self):
        """Lo que hace que la musica se repita igual: las voces enteras."""
        return bytes(self.mem[0xE281:VOCES + 5 * FICHA])


def captura(n, tope=12000):
    """Las escrituras en el PSG, cuadro a cuadro, hasta que calla o hasta que vuelve a un estado ya visto. Devuelve (cuadros, donde vuelve o
    None). La 82 acaba pidiendo la 83 (orden EE): se corta ahi."""
    m = Motor()
    m.mem[PEDIDO] = n
    out, visto = [], {}
    while m.suena():
        out.append(m.cuadro())
        if n == 0x82 and (m.mem[0xE285] | m.mem[0xE286] << 8) >= 0x7E54:
            return out[:-1], None
        e = m.estado()
        if e in visto:
            return out, visto[e]
        visto[e] = len(out)
        assert len(out) < tope
    return out, None


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, d in PIEZAS:
        c, vuelta = captura(d)
        assert not ps.sonido_mudo(c), n
        print("%-24s 0x%02X %4d cuadros, %.1f s%s" % (n, d, len(c), len(c) / 60, "" if vuelta is None else ", vuelve al cuadro %d" % vuelta), flush=True)
        c, fundido = ps.desarrolla(c, vuelta)
        ps.a_mp3(ps.sintetiza(c + [[]] * 12, 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), fundido)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
