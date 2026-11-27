"""Cada juego del disco contra su cartucho: todo cambio de verdad (src/<disco>_juego_jN.cambios,
de tools/diferencias.py) explicado en el listado -una linea que lo toca lleva un comentario
"DISCO: ..."- y la densidad del listado no por debajo de la del cartucho (menos 1 punto: lo
nuevo se comenta aparte)."""
import glob
import os
import re
import subprocess
import sys
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")
sys.path.insert(0, os.path.join(RAIZ, "tools"))
from colecciones import DISCOS             # noqa: E402

LINEA = re.compile(r"^\t\S.*?;\s?([0-9a-f]{4})\b(.*)$")


def lineas(asm):
    """[(direccion, fin, comentario)] de cada instruccion o fila de datos."""
    out = []
    for ln in open(asm, encoding="utf-8"):
        m = LINEA.match(ln.rstrip("\n"))
        if m:
            c = m.group(2)     # el comentario (tras `;` en el codigo, tras la columna de texto en los datos)
            out.append([int(m.group(1), 16), None, c])
    for k in range(len(out) - 1):
        out[k][1] = out[k + 1][0]
    if out:
        out[-1][1] = out[-1][0] + 1
    return out


def densidad(asm):
    r = subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "densidad.py"), asm],
                       capture_output=True, text=True)
    return float(r.stdout.strip().splitlines()[-1].split(",")[-1].strip(" %"))


class TestCambios(unittest.TestCase):
    def test_cada_cambio_explicado_y_densidad_del_cartucho(self):
        hechos = 0
        for nombre, c in DISCOS.items():
            for m, s0, n, org in c.get("modulos", []):
                if not m.startswith("juego_j"):
                    continue
                i = int(m[len("juego_j"):])
                asm = os.path.join(RAIZ, "src", "%s_%s.asm" % (nombre, m))
                cambios = os.path.join(RAIZ, "src", "%s_%s.cambios" % (nombre, m))
                ls = lineas(asm)
                sin = []
                for ln in open(cambios, encoding="utf-8"):
                    if ln.startswith("#"):
                        continue
                    a, b = (int(x, 16) for x in ln.split()[:2])
                    if not any(x < b and y > a and "DISCO" in t for x, y, t in ls):
                        sin.append("0x%04X-0x%04X" % (a, b))
                self.assertEqual(sin, [], "%s %s: %d cambios sin explicar: %s" % (
                    nombre, m, len(sin), " ".join(sin[:12])))
                cart = glob.glob(os.path.join(RAIZ, "..", c["desam"][i], "src", "*.asm"))
                if cart:      # el desensamblado del cartucho, si esta al lado (repo de la serie)
                    self.assertGreaterEqual(densidad(asm), densidad(cart[0]) - 1.0, "%s %s" % (nombre, m))
                hechos += 1
        self.assertGreaterEqual(hechos, 5)


if __name__ == "__main__":
    unittest.main()
