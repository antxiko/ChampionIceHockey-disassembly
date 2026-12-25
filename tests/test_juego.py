"""Lo que se comprueba ejecutando el cartucho en nuestra maquina (hace falta la BIOS y gcc; sin ellos, falla)."""
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import escenas as S  # noqa: E402
import espejo as E  # noqa: E402
import formatos as F  # noqa: E402
import jugador as J  # noqa: E402
import maquina as M  # noqa: E402
import medidas as D  # noqa: E402
import pinta as P  # noqa: E402
import sonidos  # noqa: E402


def distintos(a, b):
    return sum(x != y for x, y in zip(a, b))


def en_partido(nivel=0, dos=False):
    p = J.Partida()
    p.empieza(nivel, dos)
    while not J.jugando(p.m.mem):
        p.cuadros()
    return p


def repasa(nombre, cada=11):
    """La partida entera con sus teclas: (cuadros mirados, cuadros con algun punto distinto, sucesos, goles del final)."""
    c, g = [0, 0], [None]

    def al_cuadro(n, m, s):
        r = m.mem
        if r[M.DONDE] == 0:
            g[0] = "%X-%X" % (r[M.GOLES_1], r[M.GOLES_2])
        if s and n % cada == 0 and m.vr[1] & 0x40:
            c[0] += 1
            c[1] += P.pantalla(s) != m.indices()
    suc = S.corre(nombre, al_cuadro)
    return c[0], c[1], suc, g[0]


class Pantallas(unittest.TestCase):
    def test_logotipo_titulo_y_nivel(self):
        p = J.Partida()
        m = p.m
        m.hasta(0x8848)
        m.hasta(J.SERVIDO)
        for _ in range(60):
            m.hasta(J.SERVIDO)
            self.assertEqual(distintos(P.logotipo((m.mem[0xE02D] - 1) % 25), m.indices()), 0)
        m.hasta(0x85E1)
        m.cuadros(3)
        self.assertEqual(distintos(P.titulo(), m.indices()), 0)
        m.pulsa("1")
        m.hasta(0x8632)
        m.pulsa()
        m.cuadros(20)
        for n in (0, 1, 2, 0):
            self.assertEqual(m.mem[M.NIVEL], n)
            self.assertEqual(distintos(P.titulo(n), m.indices()), 0)
            m.pulsa("abajo")
            while m.mem[M.NIVEL] == n:
                m.cuadros(1)
            m.pulsa()
            m.cuadros(12)

    def test_la_pista_entera(self):
        """Las 37 x 11 posiciones de la camara: lo que pone 0x6612 en la VRAM contra la pista de la ROM."""
        m = en_partido().m
        base = m.guarda()
        vistas = 0
        for x in range(37):
            for y in range(11):
                m.recupera(base)
                m.mem[M.CAM_X], m.mem[M.CAM_Y] = x, y
                m.z.sp = 0xE3F0
                m.pw(0xE3F0, 0x40A7)
                m.z.iff, m.z.pc = 0, 0x6612
                self.assertEqual(m.hasta(0x40A7, tope=20), 0x40A7)
                self.assertEqual(bytes(m.vram[0x3820:0x3AE0]), bytes(P.vista(x, y)), (x, y))
                vistas += 1
        self.assertEqual(vistas, 407)


class Partidos(unittest.TestCase):
    def test_ganado_en_amateur(self):
        n, malos, suc, goles = repasa("amateur")
        self.assertEqual((malos, goles), (0, "10-0"))
        self.assertGreater(n, 4000)
        self.assertEqual([sum(s == q for _, s, _ in suc) for q in ("descanso", "final", "premio")], [2, 1, 1])

    def test_ganado_en_semiprofesional(self):
        n, malos, suc, goles = repasa("semiprofesional")
        self.assertEqual((malos, goles), (0, "5-0"))
        self.assertEqual(sum(s == "premio" for _, s, _ in suc), 1)

    def test_ganado_en_profesional(self):
        n, malos, suc, goles = repasa("profesional")
        self.assertEqual((malos, goles), (0, "3-0"))
        self.assertEqual(sum(s == "premio" for _, s, _ in suc), 0)             # gana de menos de cinco

    def test_perdido(self):
        """Sin tocar nada en PROFESSIONAL: 41 goles del ordenador."""
        n, malos, suc, goles = repasa("perdido", 17)
        self.assertEqual((malos, goles), (0, "0-41"))

    def test_dos_jugadores(self):
        n, malos, suc, goles = repasa("dos", 17)
        self.assertEqual((malos, goles), (0, "%s-%s" % tuple(J.lee("dos")["goles"])))
        self.assertGreater(int(goles.split("-")[1]), int(goles.split("-")[0]))

    def test_demostracion(self):
        n, malos, suc, goles = repasa("muestra", 3)
        self.assertEqual(malos, 0)
        self.assertGreater(n, 300)

    def test_teclas_del_segundo(self):
        """E, X, S y F mueven al equipo 2."""
        for t, bit in (("e", 1), ("x", 2), ("s", 4), ("f", 8), ("ctrl", 16), ("tab", 32)):
            p = en_partido(0, True)
            p.m.pulsa(t)
            p.cuadros(3)
            self.assertEqual((p.m.mem[M.MANDO_2], p.m.mem[M.MANDO_1]), (bit, 0), t)

    def test_pausa(self):
        p = en_partido()
        m, r = p.m, p.m.mem
        p.cuadros(20)
        m.pulsa("stop")
        m.cuadros(8)
        m.pulsa()
        m.cuadros(8)
        self.assertEqual(r[0xE01D], 0xFF)
        a = bytes(r[0xE00E:0xE011]), bytes(r[0xE080:0xE200])
        m.cuadros(200)
        self.assertEqual((bytes(r[0xE00E:0xE011]), bytes(r[0xE080:0xE200])), a)
        m.pulsa("stop")
        m.cuadros(8)
        m.pulsa()
        m.cuadros(60)
        self.assertNotEqual(bytes(r[0xE00E:0xE011]), a[0])


class Reglas(unittest.TestCase):
    def test_tiros(self):
        """Desde la columna 17 y la fila 24, con arriba apretado: gol siempre en los tres niveles. Desde la 16, de frente, nunca."""
        p = en_partido()
        p.cuadros(4)
        b = p.m.guarda()
        for nivel in range(3):
            q = [D.un_tiro(p, b, 17, 24, "arriba", a, nivel) for a in range(5, 128, 16)]
            self.assertEqual(q, ["gol"] * 8, nivel)
            q = [D.un_tiro(p, b, 17, 16, "centro", a, nivel) for a in range(5, 128, 16)]
            self.assertNotIn("gol", q, nivel)

    def test_boton_apretado(self):
        """Con espacio apretado el ordenador no tira nunca; con GRAPH, no pasa nunca. Sin tocar nada, hace las dos cosas."""
        for nivel in range(3):
            libre, tirar, pasar = D.golpes(nivel, (), 9000), D.golpes(nivel, ("espacio",), 9000), D.golpes(nivel, ("graph",), 9000)
            self.assertGreater(min(libre["tiros_2"], libre["pases_2"]), 0)
            self.assertEqual(tirar["tiros_2"], 0)
            self.assertEqual(pasar["pases_2"], 0)

    def test_cien_goles(self):
        """99 y uno mas: 00."""
        self.assertEqual(D.cien(), 0)

    def test_no_se_ve_el_tercer_dibujo(self):
        """Patinando se alternan el primero (3 cuadros) y el segundo (2): el tercero no sale nunca, y es igual que el primero."""
        c = D.patinar()
        self.assertEqual(sorted(c), ["0", "1"])
        self.assertEqual((max(set(c["0"]), key=c["0"].count), max(set(c["1"]), key=c["1"].count)), (3, 2))
        for cara in F.CARAS:
            self.assertEqual(F.postura("patinar", cara, 0), F.postura("patinar", cara, 2))

    def test_ritmo(self):
        self.assertAlmostEqual(D.ritmo(3000), 2, delta=.15)


class Sonidos(unittest.TestCase):
    def test_duraciones(self):
        d = {n: len(sonidos.captura(n)[0]) for _, n in sonidos.PIEZAS}
        self.assertEqual(d, {0x81: 209, 0x82: 144, 0x83: 981, 0x84: 616, 0x85: 171, 0x86: 37, 0x87: 34, 0x88: 81, 0x89: 209, 0x8A: 9, 0x8B: 16, 0x8C: 25, 0x8D: 40, 0x8E: 85, 0x8F: 71})
        self.assertEqual(sonidos.captura(0x83)[1], 21)


if __name__ == "__main__":
    unittest.main()
