"""Los dos juegos del Vol. 2 que van casi intactos: los bytes que cambian, uno a uno."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import juegos                              # noqa: E402

CAMBIOS = {
    # Boxing: sin cabecera "AB"; gancho de interrupcion a 0xC800 (era 0x403D); fuera el
    # `ld (0x4F84),a` (en RAM pisaria el codigo); 0x6967 `push hl/de/bc` -> `jp 0xC880`
    0: {0x4000: (0x41, 0x00), 0x4001: (0x42, 0x00), 0x40B8: (0x3D, 0x00), 0x40B9: (0x40, 0xC8),
        0x470E: (0x32, 0x00), 0x470F: (0x84, 0x00), 0x4710: (0x4F, 0x00),
        0x6967: (0xE5, 0xC3), 0x6968: (0xD5, 0x80), 0x6969: (0xC5, 0xC8)},
    # Tennis: sin cabecera; fuera el `ld (0x409A),a`
    1: {0x4000: (0x41, 0x00), 0x4001: (0x42, 0x00),
        0x7A31: (0x32, 0x00), 0x7A32: (0x9A, 0x00), 0x7A33: (0x40, 0x00)},
}


RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


class TestJuegos(unittest.TestCase):
    def setUp(self):
        from colecciones import DISCOS, ROMS
        if not os.path.exists(os.path.join(RAIZ, "disk", "vol2.dsk")):
            self.skipTest("sin disk/vol2.dsk (la imagen no se distribuye)")
        for f in DISCOS["vol2"]["rom"]:
            if f and not os.path.exists(os.path.join(RAIZ, "tools", ROMS, f)):
                self.skipTest("sin la ROM %s" % f)

    def test_boxing_y_tennis(self):
        for i, esperado in CAMBIOS.items():
            img, _, _ = juegos.imagen("vol2", i)
            r = juegos.rom("vol2", i)
            self.assertEqual(len(img), len(r))
            dif = {0x4000 + j: (a, b) for j, (a, b) in enumerate(zip(r, img)) if a != b}
            self.assertEqual(dif, esperado, i)

    def test_entradas_de_boxing_y_tennis(self):
        # el cargador salta a la entrada de la ROM (Boxing 0x40AF, Tennis 0x409B)
        self.assertEqual(juegos.imagen("vol2", 0)[1], 0x40AF)
        self.assertEqual(juegos.imagen("vol2", 1)[1], 0x409B)


if __name__ == "__main__":
    unittest.main()
