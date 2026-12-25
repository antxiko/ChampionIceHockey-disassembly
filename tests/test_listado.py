"""Lo que se comprueba leyendo la ROM y el listado, sin ejecutar el juego. Sin numpy ni PIL."""
import json
import math
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


class Listado(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.asm = lee("src", "icehockey.asm")
        cls.notas = lee("src", "icehockey.notes")
        cls.traza = json.loads(lee("work", "icehockey.trace.json"))
        cls.ins = {}
        for ln in cls.asm.splitlines():
            m = re.match(r"\t(?!def)([^;]*);([0-9a-f]{4})\b(.*)", ln)
            if m:
                cls.ins[int(m.group(2), 16)] = (m.group(1).strip(), m.group(3).strip())

    def nombra(self, a, b, fuera=()):
        """Las instrucciones, de fuera del tramo, que llevan una direccion entre a y b."""
        return [hex(d) for d, (t, _) in self.ins.items() if not a <= d < b and d not in fuera for x in re.findall(r"0([0-9a-f]{4})h", t) if a <= int(x, 16) < b]

    def llaman(self, nombre):
        return [d for d, (t, _) in self.ins.items() if re.search(r"\b%s$" % nombre, t)]

    def test_cobertura(self):
        cod = sum(b - a for k, a, b in self.traza["blocks"] if k == "c")
        self.assertEqual((cod, 0x8000 - cod), (14449, 18319))
        self.assertEqual(len(self.ins), 6704)
        con = sum(1 for _, c in self.ins.values() if ";" in c)
        self.assertGreater(con / len(self.ins), 0.50)

    def test_datos_sin_huecos_ni_pisados(self):
        v = [0] * 0x8000
        for k, a, b in self.traza["blocks"]:
            if k == "c":
                for i in range(a, b):
                    v[i - 0x4000] += 1
        for a, b in re.findall(r"^D 0x(\w+) 0x(\w+)", self.notas, re.M):
            for i in range(int(a, 16), int(b, 16)):
                v[i - 0x4000] += 1
        self.assertEqual([hex(i + 0x4000) for i, n in enumerate(v) if n != 1], [])

    def test_rutinas_con_nombre(self):
        for t, _ in self.ins.values():
            self.assertNotRegex(t, r"^call .*L_[0-9A-F]{4}$")

    def test_quien_firma(self):
        self.assertEqual(F.texto(0x635F, 11), "(c) SEGA 1986")
        for x in (b"PONY", b"CANYON", b"HAL ", b"PROSOFT", b"NEMESIS"):
            self.assertNotIn(x, F.ROM)
        self.assertEqual(F.ROM.count(b"SEGA"), 1)                          # y el logotipo, que es un dibujo

    def test_compresion_encadenada(self):
        """Los cinco bloques comprimidos dan 2048 bytes cada uno y cada uno acaba donde empieza el siguiente."""
        d = (F.LETRAS_TITULO, F.LETRAS_PISTA, F.COLOR_TITULO, F.COLOR_PISTA, F.SPRITES, F.PISTA)
        self.assertEqual([F.despliega(a)[1] for a in d[:5]], list(d[1:]))
        self.assertEqual(F.PISTA + F.ANCHO * F.ALTO, F.PULIDORA)

    def test_textos(self):
        self.assertEqual(F.texto(0x65FE, 20), "KOKOWA  DEMO  DESUYO")
        self.assertEqual(F.texto(0x639F, 54), "SELECT LEVEL1 AMATEUR2 SEMI-PROFESSIONAL3 PROFESSIONAL")
        self.assertEqual(F.texto(0x6554, 62), " WINNER PLAYER 1  WINNER PLAYER 2  WINNER COMPUTER  TIED GAME ")
        self.assertEqual(F.texto(0x6447, 15), "1ST2ND3RD4TH5TH")

    def test_pantallas_que_no_pide_nadie(self):
        """A la rutina 0x60B2 se llega siempre con el numero puesto justo antes: ni la 0C, ni la 0F, ni la 12, ni la 13."""
        orden = sorted(self.ins)
        pide = set()
        for i, d in enumerate(orden):
            if re.match(r"(call|jp) pantalla$", self.ins[d][0]):
                a = [self.ins[x][0] for x in orden[i - 2:i]]
                n = [re.match(r"ld a,0?([0-9a-f]+)h$", t) for t in a]
                n = [m for m in n if m]
                self.assertTrue(n, hex(d))
                pide.add(int(n[-1].group(1), 16))
        self.assertEqual(set(range(0x16)) - pide, {0, 8, 0x0A, 0x0C, 0x0F, 0x12, 0x13})
        self.assertEqual((len(self.llaman("pantalla_08")), len(self.llaman("pantalla_0A"))), (1, 1))          # la 8 y la A se llaman por su nombre
        for n in ("pantalla_0F", "pantalla_12", "pantalla_13"):
            self.assertEqual(self.llaman(n), [], n)

    def test_el_hielo_de_debajo_y_la_R(self):
        """0x6AE7: el texto 2 es la pista tal cual; el 3, lo mismo con la R de PERIOD."""
        hielo = F.pista()[16][29:39]
        self.assertEqual(F.B(0x6AE7, 10), hielo)
        self.assertEqual([(i, chr(b)) for i, (a, b) in enumerate(zip(hielo, F.B(0x6AF1, 10))) if a != b], [(6, "R")])
        self.assertEqual(F.texto(0x6AD3, 10)[6], "R")

    def test_distancias(self):
        """0x6FAB: diez veces la distancia, con un punto de margen (tres en un caso)."""
        t = F.B(0x6FAB, 256)
        malos = sum(abs(t[16 * y + x] - 10 * math.hypot(x, y)) > 1.6 for y in range(16) for x in range(16))
        self.assertLess(malos, 14)

    def test_miras_iguales(self):
        """La mira del programa: la rutina del nivel 3 es la del 2, con las direcciones de sus propias escrituras."""
        self.assertEqual(F.B(0x7543, 0x3A), F.B(0x757D, 0x3A))

    def test_ordenes_por_nivel(self):
        o = [list(F.B(0x7884 + 8 * i, 8)) for i in range(9)]
        self.assertEqual([sorted(set(x)) for x in o[:3]], [[2, 3, 4, 5], [1, 2, 3], [6, 7, 8]])
        self.assertEqual([[x.count(0x28), x.count(0x29)] for x in o[3:]], [[8, 0], [2, 6], [0, 8], [8, 0], [2, 6], [0, 8]])

    def test_restos(self):
        """Lo que damos por no usado: nadie lo nombra fuera de si mismo."""
        for a, b in ((0xB864, 0xBA14), (0x6A9C, 0x6AA5), (0x53A9, 0x53B6), (0x73F3, 0x7411), (0x742F, 0x744D), (0x7474, 0x7491), (0x7CD7, 0x7CEA), (0x8561, 0x856F)):
            self.assertEqual(self.nombra(a, b), [], hex(a))
        for n in ("resto_fondo", "resto_acercarse", "resto_bordes", "resto_al_centro", "resto_calla", "resto_lee_vram", "orden_09_"):
            self.assertEqual(self.llaman(n), [], n)
        self.assertEqual(F.B(0x7CE6, 4), bytes([0x9F, 0xBF, 0xDF, 0xFF]))

    def test_sonidos_que_no_pide_nadie(self):
        orden = sorted(self.ins)
        pide = set()
        for i, d in enumerate(orden):
            if self.ins[d][0] == "ld (0e280h),a":
                m = re.match(r"ld a,0(8[0-9a-f])h$", self.ins[orden[i - 1]][0])
                self.assertTrue(m, hex(d))
                pide.add(int(m.group(1), 16))
        self.assertEqual(set(range(0x81, 0x90)) - pide, {0x86, 0x8D})

    def test_sin_fuera_de_juego_ni_faltas(self):
        """0xE037 solo se escribe con gol, icing o disco parado: no hay otra cosa que pare el juego."""
        d = [x for x, (t, _) in self.ins.items() if t == "ld (0e037h),a"]
        self.assertEqual([hex(x) for x in d], ["0x40fc", "0x538b", "0x5879", "0x58bf", "0x59ae", "0x8702", "0x8ec4"])

    def test_no_quedan_nombres_de_otros(self):
        for f in ("src/icehockey.notes", "work/INFORME-WEB.md", "tools/escenas.py", "tools/pinta.py", "tools/maquina.py", "tools/maquina.c", "tools/formatos.py",
                  "tools/sonidos.py", "tools/imagenes.py", "tools/jugador.py", "tools/espejo.py", "tools/medidas.py", "Makefile"):
            t = lee(*f.split("/")).lower()
            for x in ("hal lab", "butamaru", "soccer", "balon", "futbol", "boxeador", "atracador", "conso" + "la", "conso" + "le"):
                self.assertNotIn(x, t, f)


if __name__ == "__main__":
    unittest.main()
