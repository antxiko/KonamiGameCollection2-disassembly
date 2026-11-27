#!/usr/bin/env python3
"""EL CONTENIDO de la web de este disco: lo unico que es de la Konami Game Collection Vol. 2.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de ningun juego: lo leen de aqui.

Cifras medidas sobre los listados (2026-11-27): MODULOS = tools/colecciones.py (vol2); CODIGO = bytes de
codigo de los 14 listados (las cabeceras "CODIGO" de mkasm); BYTES = lo que rehacen los listados
(make verify); INSTRUCCIONES y COMENTARIOS = tools/densidad.py sobre los 14; el disco
ejecutado lee 413 sectores (tools/mapa.py); 17 son restos de MSX-DOS; el resto, 1.005 a 0xE5 y 5 a cero.
"""

NOMBRE = "Konami Game Collection Vol. 2"
EDITOR = "Konami"
ANIO = 1988
REPOSITORIO = "https://github.com/antxiko/KonamiGameCollection2-disassembly"
SHA1 = "dc3678d2f2ccffe61941d71a959432260d0a455a"   # disk/SHA1SUMS

SECTORES = 1440
MODULOS = 14
BYTES = 210944
CODIGO = 54167
INSTRUCCIONES = 28277
COMENTARIOS = 11385
JUEGOS = 5
MUSICAS = 14


def mil(n, idioma):
    return f"{n:,}".replace(",", "." if idioma == "es" else ",")


def densidad(idioma):
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


SOPORTE = {"es": ("El disco", "del disco"), "en": ("The disk", "disk")}

CIFRAS = {
    "es": [(str(JUEGOS), "juegos de cartucho de 1984 y 1985 en un disco de 720 KB"),
           (str(MODULOS), "m&oacute;dulos que rehacen el disco byte a byte"),
           (mil(BYTES, "es"), "bytes desensamblados, todo lo que el disco lee"),
           (mil(CODIGO, "es"), "bytes de c&oacute;digo"),
           (str(MUSICAS), "m&uacute;sicas para el cartucho SCC, en MP3"),
           (densidad("es") + " %", "del listado comentado")],
    "en": [(str(JUEGOS), "cartridge games from 1984 and 1985 on one 720 KB disk"),
           (str(MODULOS), "modules that rebuild the disk byte for byte"),
           (mil(BYTES, "en"), "bytes disassembled, everything the disk reads"),
           (mil(CODIGO, "en"), "bytes of code"),
           (str(MUSICAS), "tunes for the SCC cartridge, as MP3"),
           (densidad("en") + "%", "of the listing commented")],
}

PIE_LEGAL = {
    "es": "<em>Konami Game Collection Vol. 2</em> es un disco de Konami para MSX, de 1988. Todos los derechos "
          "siguen siendo de sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, "
          "y la imagen del disco no se distribuye.",
    "en": "<em>Konami Game Collection Vol. 2</em> is a 1988 Konami disk for the MSX. All rights remain with their "
          "holders. This is preservation, study and documentation work, and the disk image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Konami Game Collection Vol. 2 - desensamblado comentado",
        claim="Cinco cartuchos de Konami en un disquete: Konami's Boxing, Konami's Tennis, Billiards, Hyper "
              "Olympic 1 y Hyper Sports 2. No son copias de la ROM: Konami los volvi&oacute; a montar para que "
              "corran en RAM, les quit&oacute; sus propias trampas anticopia, cambi&oacute; el men&uacute; de "
              "Billiards y, si hay un cartucho de sonido SCC con RAM, carga m&uacute;sica nueva para tres de "
              "ellos.",
        ficha=["Konami - <b>(c) 1988</b> - RA007", "<b>1 disco</b> de 720 KB", "<b>MSX</b>",
               "Volcado <b>%s</b>" % SHA1[:8]],
        aviso="<b>Aqu&iacute; no hay capturas.</b> Las pantallas del disco salen de <b>ejecutar su cargador</b> "
              "en un Z80 escrito para esto (tools/kgc_run.py) y pintar la memoria de v&iacute;deo con "
              "c&oacute;digo nuestro (tools/pantallas.py), y se han comparado byte a byte con la de openMSX. "
              "Las m&uacute;sicas salen de ejecutar el motor SCC del propio disco.",
    ),
    "en": dict(
        titulo="Konami Game Collection Vol. 2 - commented disassembly",
        claim="Five Konami cartridges on one floppy: Konami's Boxing, Konami's Tennis, Billiards, Hyper Olympic 1 "
              "and Hyper Sports 2. They are not copies of the ROMs: Konami rebuilt them to run in RAM, removed "
              "its own anti-copy traps, changed the Billiards menu and, if an SCC sound cartridge with RAM is "
              "plugged in, loads new music for three of them.",
        ficha=["Konami - <b>(c) 1988</b> - RA007", "<b>1 disk</b> of 720 KB", "<b>MSX</b>",
               "Dump <b>%s</b>" % SHA1[:8]],
        aviso="<b>There are no screenshots here.</b> The disk's screens come from <b>running its loader</b> on a "
              "Z80 written for this (tools/kgc_run.py) and painting the video memory with our own code "
              "(tools/pantallas.py), and they have been compared byte for byte with openMSX's. The music comes "
              "from running the disk's own SCC sound driver.",
    ),
}

BLOQUES = {"es": ["El juego", "Curiosidades", "Por dentro"], "en": ["The game", "Curiosities", "Under the hood"]}

PAGINAS = [
    [("THE-DISK.html", "EL-DISCO.html", "The disk", "El disco",
      "how it starts, the title, the menu and the sound cartridge",
      "c&oacute;mo arranca, el t&iacute;tulo, el men&uacute; y el cartucho de sonido"),
     ("THE-GAMES.html", "LOS-JUEGOS.html", "The games", "Los juegos",
      "the five games against their cartridges: every byte that changes and why",
      "los cinco juegos contra sus cartuchos: cada byte que cambia y para qu&eacute;"),
     ("THE-MUSIC.html", "LA-MUSICA.html", "The music", "La m&uacute;sica",
      "the 14 SCC tunes of Boxing, Billiards and Hyper Sports 2, played by the disk's own driver",
      "las 14 m&uacute;sicas SCC de Boxing, Billiards y Hyper Sports 2, tocadas por el motor del disco"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "every text on the disk, translated, with who writes it",
      "todos los textos del disco, traducidos y con qui&eacute;n los escribe"),
     ("THE-PICTURES.html", "LOS-DIBUJOS.html", "The pictures", "Los dibujos",
      "every graphic on the disk with the routine that puts it on screen",
      "todos los gr&aacute;ficos del disco con la rutina que los pone en pantalla")],
    [("CURIOSITIES.html", "CURIOSIDADES.html", "Curiosities", "Curiosidades",
      "anti-copy traps switched off, a Billiards that becomes Video Hustler, bytes that come back to life "
      "and what is still not known",
      "trampas anticopia desactivadas, un Billiards que se vuelve Video Hustler, bytes que vuelven a la vida "
      "y lo que a&uacute;n no se sabe")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the disk, the sector map, the 14 modules and the tools",
      "rehacer el disco, el mapa de sectores, los 14 m&oacute;dulos y las herramientas")],
]

VIEJAS = {}

LOGOTIPO = "vol2_titulo.png"
