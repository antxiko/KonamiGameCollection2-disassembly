"""Las cifras de la web (tools/contenido_web.py) son las de los listados de hoy, y las dos lenguas
tienen las mismas paginas, con las mismas imagenes y los mismos audios."""
import os
import re
import subprocess
import sys
import unittest

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import contenido_web as cw                 # noqa: E402
from colecciones import DISCOS             # noqa: E402


class TestWeb(unittest.TestCase):
    def test_las_cifras_son_las_de_los_listados(self):
        mods = DISCOS["vol2"]["modulos"]
        ins = com = cod = byt = 0
        for m, s0, n, org in mods:
            asm = os.path.join(RAIZ, "src", "vol2_%s.asm" % m)
            out = subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "densidad.py"), asm],
                                 capture_output=True, text=True).stdout.strip().splitlines()[-1]
            a = re.search(r"(\d+) instrucciones, (\d+) comentarios", out)
            ins += int(a.group(1))
            com += int(a.group(2))
            txt = open(asm, encoding="utf-8").read()
            cod += sum(int(x) for x in re.findall(r"; CODIGO 0x[0-9a-f]+\.\.0x[0-9a-f]+\s+\((\d+) bytes\)", txt))
            byt += n * 512
        self.assertEqual(len(mods), cw.MODULOS)
        self.assertEqual(byt, cw.BYTES)
        self.assertEqual(cod, cw.CODIGO)
        self.assertEqual(ins, cw.INSTRUCCIONES)
        self.assertEqual(com, cw.COMENTARIOS)
        sha = open(os.path.join(RAIZ, "disk", "SHA1SUMS")).read()
        self.assertIn(cw.SHA1 + " *vol2.dsk", sha)

    def test_las_dos_lenguas_dicen_lo_mismo(self):
        for b in cw.PAGINAS:
            for en, es, *_ in b:
                t_en = open(os.path.join(RAIZ, "docs", en.replace(".html", ".md")), encoding="utf-8").read()
                t_es = open(os.path.join(RAIZ, "docs", "es", es.replace(".html", ".md")), encoding="utf-8").read()
                for pat in (r"imagenes/[\w.]+", r"audio/[\w.]+\.mp3", r"^\|", r"^#+ "):
                    self.assertEqual(len(re.findall(pat, t_en, re.M)), len(re.findall(pat, t_es, re.M)),
                                     "%s / %s: %s" % (en, es, pat))


if __name__ == "__main__":
    unittest.main()
