"""El motor SCC de cada imagen, ejecutado aqui (tools/musica.py, lo que hace los MP3), escribe en
los registros del SCC exactamente lo mismo y en el mismo orden que en openMSX con el cartucho SCC+
(tests/cotejos/scc_jN.txt, grabados con tools/omsx_scc.tcl forzando una musica: Boxing 0xA2,
Billiards 0x88, Hyper Sports 2 0x96)."""
import os
import subprocess
import sys
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")


class TestSccOpenmsx(unittest.TestCase):
    def test_las_tres_imagenes(self):
        for n in (0, 2, 4):
            if not os.path.exists(os.path.join(RAIZ, "work", "vol2_scc_j%d.bin" % n)):
                self.skipTest("sin work/vol2_scc_j%d.bin (sale del disco con make trace)" % n)
            r = subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "coteja_scc.py"), "vol2",
                                "scc_j%d" % n, os.path.join(AQUI, "cotejos", "scc_j%d.txt" % n)],
                               capture_output=True, text=True, cwd=RAIZ)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)


if __name__ == "__main__":
    unittest.main()
