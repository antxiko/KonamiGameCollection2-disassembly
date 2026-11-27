# Konami Game Collection Vol. 2 - desensamblado

*(Also [in English](README.md).)*

El desensamblado de **Konami Game Collection Vol. 2** (Konami, 1988; RA007, "Sports Series 1") para MSX: un disco
de 720 KB con cinco cartuchos de Konami de 1984 y 1985 (Konami's Boxing, Konami's Tennis, Billiards, Hyper
Olympic 1 e Hyper Sports 2), un cargador propio de Konami y sin MSX-DOS.

- Los **14 módulos** se reensamblan byte a byte y con ellos sale **el disco entero** (`make verify`, sha1).
- **28.277 instrucciones**, el 40,3 % comentadas; los módulos nuevos del disco, por encima del 46 % y sin
  rutinas flojas.
- Cada juego comparado con su cartucho: cada byte que cambia, explicado (trampas anticopia desactivadas,
  Billiards convertido en *Video Hustler* con un menú nuevo, código recolocado).
- El título y el menú, dibujados ejecutando el cargador y comparados byte a byte con la memoria de vídeo de
  openMSX; las 14 músicas SCC, tocadas por el motor del propio disco, que escribe lo mismo que en openMSX con el
  SCC+.

## Las páginas

- [El disco](docs/es/EL-DISCO.md) · [Los juegos](docs/es/LOS-JUEGOS.md) · [La música](docs/es/LA-MUSICA.md) ·
  [Los textos](docs/es/LOS-TEXTOS.md) · [Los dibujos](docs/es/LOS-DIBUJOS.md)
- [Curiosidades](docs/es/CURIOSIDADES.md)
- [Por dentro](docs/es/POR-DENTRO.md)

## Reproducirlo

La imagen del disco no se distribuye. Pon la tuya en `disk/vol2.dsk` (sha1 en `disk/SHA1SUMS`) y ejecuta
`make trace listado verify`. El detalle, en [Por dentro](docs/es/POR-DENTRO.md).

## Legal

Los juegos son de Konami y de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los
comentarios, el análisis y la documentación de aquí.
