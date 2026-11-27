"""Cada sector con datos de cada disquete tiene dueno (tools/mapa.py)."""
import hashlib
import os
import sys
import unittest

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import mapa                                 # noqa: E402
from colecciones import DISCOS              # noqa: E402


class TestMapa(unittest.TestCase):
    def setUp(self):
        for nombre in DISCOS:
            if not os.path.exists(os.path.join(RAIZ, "disk", nombre + ".dsk")):
                self.skipTest("sin disk/%s.dsk (la imagen no se distribuye)" % nombre)

    def test_discos_base(self):
        for linea in open(os.path.join(RAIZ, "disk", "SHA1SUMS")):
            h, f = linea.split()
            if not os.path.exists(os.path.join(RAIZ, "disk", f.lstrip("*"))):
                self.skipTest("sin disk/%s (la imagen no se distribuye)" % f.lstrip("*"))
            d = open(os.path.join(RAIZ, "disk", f.lstrip("*")), "rb").read()
            self.assertEqual(hashlib.sha1(d).hexdigest(), h, f)

    def test_sin_sectores_sin_dueno(self):
        for nombre in DISCOS:
            if not os.path.exists(os.path.join(RAIZ, "disk", nombre + ".dsk")):
                self.skipTest("sin disk/%s.dsk (la imagen no se distribuye)" % nombre)
            m = mapa.mapa(nombre)
            sin = [s for s, d in enumerate(m) if "?" in d]
            self.assertEqual(sin, [], nombre)

    def test_restos_de_msxdos(self):
        for nombre, c in DISCOS.items():
            for (a, b), que in c["restos"].items():
                if "MSX-DOS" in que:
                    d = mapa.lee_disco(nombre)[a * 512:(b + 1) * 512]
                    self.assertIn(b"MSX-DOS version 1.03", d, nombre)
                    self.assertIn(b"COMMAND version 1.11", d, nombre)

    def test_cada_juego_lee_algo(self):
        for nombre, c in DISCOS.items():
            duenos = {d for d, *_ in mapa.lecturas(nombre)}
            for i in range(c["n"]):
                if c["juegos"][i] is not None:
                    self.assertIn("j%d" % i, duenos, (nombre, i))


if __name__ == "__main__":
    unittest.main()
