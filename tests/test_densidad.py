"""Cada listado de lo nuevo de src/ explicado (los juegos, en test_cambios.py): al menos el 40 % de sus instrucciones con comentario, y
ninguna rutina floja (6 o mas instrucciones y menos del 10 % comentadas), por tools/densidad.py."""
import os
import subprocess
import sys
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")
sys.path.insert(0, os.path.join(RAIZ, "tools"))
from colecciones import DISCOS             # noqa: E402


class TestDensidad(unittest.TestCase):
    def test_cada_modulo_al_40_por_ciento_y_sin_flojas(self):
        hechos = 0
        for nombre, c in DISCOS.items():
            for m, s0, n, org in c.get("modulos", []):
                if m.startswith("juego_j"):    # los juegos: tests/test_cambios.py
                    continue
                asm = os.path.join(RAIZ, "src", "%s_%s.asm" % (nombre, m))
                r = subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "densidad.py"), asm],
                                   capture_output=True, text=True)
                lineas = r.stdout.strip().splitlines()
                flojas = [x for x in lineas if "por debajo del 10 %" in x][0]
                total = lineas[-1]
                self.assertTrue(flojas.split()[1] == "0", "%s %s: %s" % (nombre, m, flojas))
                pc = float(total.split(",")[-1].strip(" %"))
                self.assertGreaterEqual(pc, 40.0, "%s %s: %s" % (nombre, m, total))
                hechos += 1
        self.assertGreaterEqual(hechos, 6)


if __name__ == "__main__":
    unittest.main()
