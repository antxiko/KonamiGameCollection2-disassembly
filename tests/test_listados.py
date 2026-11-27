"""Cada listado de src/ reensambla (pasmo) a los bytes de su modulo en el disquete."""
import os
import subprocess
import sys
import tempfile
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")
sys.path.insert(0, os.path.join(RAIZ, "tools"))
from colecciones import DISCOS             # noqa: E402


class TestListados(unittest.TestCase):
    def test_cada_modulo_byte_a_byte(self):
        hechos = 0
        for nombre, c in DISCOS.items():
            if not os.path.exists(os.path.join(RAIZ, "disk", nombre + ".dsk")):
                self.skipTest("sin disk/%s.dsk (la imagen no se distribuye)" % nombre)
            dsk = open(os.path.join(RAIZ, "disk", nombre + ".dsk"), "rb").read()
            for m, s0, n, org in c.get("modulos", []):
                asm = os.path.join(RAIZ, "src", "%s_%s.asm" % (nombre, m))
                with tempfile.TemporaryDirectory(dir=os.path.join(RAIZ, "work")) as t:
                    out = os.path.join(t, "o.bin")
                    r = subprocess.run(["pasmo", "--bin", asm, out], capture_output=True, text=True)
                    self.assertEqual(r.returncode, 0, "%s %s: %s" % (nombre, m, r.stderr[:300]))
                    self.assertEqual(open(out, "rb").read(), dsk[s0 * 512:(s0 + n) * 512],
                                     "%s %s" % (nombre, m))
                hechos += 1
        self.assertGreaterEqual(hechos, 6)


if __name__ == "__main__":
    unittest.main()
