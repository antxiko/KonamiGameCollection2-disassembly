# Konami Game Collection Vol. 2 - disassembly

*(También [en castellano](README.es.md).)*

The disassembly of **Konami Game Collection Vol. 2** (Konami, 1988; RA007, "Sports Series 1") for the MSX: one
720 KB disk with five Konami cartridges of 1984 and 1985 (Konami's Boxing, Konami's Tennis, Billiards, Hyper
Olympic 1 and Hyper Sports 2), Konami's own loader and no MSX-DOS.

- The **14 modules** reassemble byte for byte, and from them the **whole disk** is rebuilt (`make verify`, sha1).
- **28,277 instructions**, 40.3 % commented; the disk's new modules above 46 % and no thin routine.
- Each game compared with its cartridge: every byte that changes, explained (anti-copy traps switched off,
  Billiards turned into *Video Hustler* with a new menu, code relocated).
- The title and the menu drawn by running the loader and compared byte for byte with openMSX's video memory;
  the 14 SCC tunes played by the disk's own driver, which writes the same as in openMSX with the SCC+.

## The pages

- [The disk](docs/THE-DISK.md) · [The games](docs/THE-GAMES.md) · [The music](docs/THE-MUSIC.md) ·
  [The texts](docs/THE-TEXTS.md) · [The pictures](docs/THE-PICTURES.md)
- [Curiosities](docs/CURIOSITIES.md)
- [Under the hood](docs/UNDER-THE-HOOD.md)

## Rebuilding it

The disk image is not distributed. Put yours in `disk/vol2.dsk` (sha1 in `disk/SHA1SUMS`) and run
`make trace listado verify`. Details in [Under the hood](docs/UNDER-THE-HOOD.md).

## Legal

The games belong to Konami and its rights holders. The licence in `LICENSE` covers only the tools, comments,
analysis and documentation here.
