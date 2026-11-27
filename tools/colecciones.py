#!/usr/bin/env python3
"""Los datos del disquete (en este repo, solo el Vol. 2; los otros volumenes van cada uno en su repo) (lo que la maquinaria de tools/ lee; nada de esto va en el codigo).

Todo lo que hay aqui esta MEDIDO (2026-11-27):
- `tabla`: donde el cargador hace `ld a,(0xD540)` y salta por la tabla de los juegos
  (call al salto por tabla); `n` entradas.
- `juegos`: el nombre de cada entrada, por el cotejo con la ROM de cartucho (tools/juegos.py:
  trozos de 16 bytes en comun) o, donde no hay ROM, por la lista publicada de la coleccion.
- `rom`: la ROM de cartucho con la que se coteja (en comun/ROMS de DES_ASM), o None.
- `extra`: lecturas que hace el juego ya en marcha (no el cargador).
- `restos`: sectores con datos que nada de lo cargado lee (barrido estatico de las llamadas a
  0xF37D); con lo que se ha visto que son.
"""

ROMS = "../../../comun/ROMS/"     # desde tools/

DISCOS = {
    "vol2": dict(
        titulo="Konami Game Collection Vol. 2",
        tabla=0xC754, n=5,
        juegos=["Konami's Boxing", "Konami's Tennis", "Konami's Billiards", "Hyper Olympic 1",
                "Hyper Sports 2"],
        # lo NUEVO del disco, desensamblado: (nombre, primer sector, sectores, donde se ejecuta)
        modulos=[("arranque", 0x000, 1, 0xC000), ("cargador", 0x001, 8, 0xC100),
                 ("graficos", 0x020, 16, 0xA000), ("gancho_j0", 0x300, 1, 0xC800),
                 ("gancho_j2", 0x301, 1, 0xC800), ("gancho_j4", 0x302, 1, 0xC800),
                 # la imagen para el cartucho de sonido (sus bancos 0-3 en 0x4000-0xBFFF): el
                 # motor SCC y las musicas, no el juego (54, 26 y 77 trozos de 16 B en su ROM)
                 ("scc_j0", 0x180, 64, 0x4000), ("scc_j2", 0x1C0, 64, 0x4000),
                 ("scc_j4", 0x200, 64, 0x4000),
                 # los juegos tal como van en el disco (se copian a 0x4000): el codigo de su cartucho
                 # con los cambios del disco (tools/diferencias.py)
                 ("juego_j0", 0x040, 64, 0x4000), ("juego_j1", 0x080, 32, 0x4000),
                 ("juego_j2", 0x0C0, 32, 0x4000), ("juego_j3", 0x100, 32, 0x4000),
                 ("juego_j4", 0x140, 32, 0x4000)],
        rom=["Konami's Boxing (1985)(Konami)(JP)(en)[!][GoodMSX][RC-736].rom",
             "Konami's Tennis (1984)(Konami)(JP)(en)[!][GoodMSX][RC-720].rom",
             "Konami's Billiards (1984)(Konami)(JP)[RC-706].rom",
             "Track & Field 1. Hyper Olympic 1 (1984)(Konami)(JP)[RC-710].rom",
             "Hyper Sports 2 (1984)(Konami)(JP)(en)[!][GoodMSX][RC-717].rom"],
        restos={(0x0F, 0x1F): "restos de MSX-DOS 1.03 (MSXDOS.SYS y COMMAND.COM del disco de partida)"},
        # el desensamblado de cada cartucho en la serie (carpeta en desensamblados/): sus notas dicen
        # en que rutina o datos cae cada diferencia. El de Hyper Olympic 1 es de la version (en) de
        # GoodMSX y el disco casa con la japonesa: las direcciones se traducen de una ROM a la otra.
        desam=["BOXING_DISAM", "TENNIS_DISAM", "BILLIARDS_DISAM", "HYPEROLYMPIC1_DISAM", "HYPERSPORTS2_DISAM"],
    ),
}
