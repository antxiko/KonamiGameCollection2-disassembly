# The pictures

Every graphic the disk adds to the games, with where it is and the routine that puts it on screen. Those inside each game that do not change from its cartridge are in that cartridge's disassembly.

The images come from **running the loader** (tools/kgc_run.py) and painting the resulting video memory (tools/pantallas.py). The title and the menu have been compared byte for byte with openMSX's video memory at the same point of the program (tools/omsx_pantallas.tcl): the title is identical, and in the menu only the attributes of the arrow's sprites differ.

## The screens

| Screen | Image |
|---|---|
| The opening: the Konami logo appears line by line, then the title | ![Opening](imagenes/vol2_portada.gif) |
| The title | ![Title](imagenes/vol2_titulo.png) |
| The menu | ![Menu](imagenes/vol2_menu.png) |
| The new title and menu of Billiards (openMSX's VRAM) | ![Video Hustler](imagenes/vol2_billiards_menu.png) |

## The loader's font

Characters 0xD0 to 0xFF of the three thirds: digits from 0xD0, © at 0xDA, the dash at 0xE0 and the letters from 0xE1 (A).

![Font](imagenes/vol2_fuente.png)

## The menu arrow

Three 16x16 sprites in the same place, colours 7, 5 and 4: each one alone and the three together.

![Arrow](imagenes/vol2_flecha.png)

## All of them, with who puts them

| Graphic | Where | Format | Who puts it | Where to |
|---|---|---|---|---|
| Konami logo: patterns | loader 0xC8A3-0xCA05 | compressed (rle_vram, with the target 0x2A00 in front) | pinta_logotipo (0xC7E5) | characters 0x40 onwards of third 1 |
| Konami logo: colours | loader 0xCA22-0xCA44 | compressed by rows (table 0xC86B; targets at 0xC877) | descubre_linea, one line per frame | 0x0A00-0x0DEF |
| Konami logo: names | (worked out by the code) | 6 rows of 21 | pinta_logotipo | 0x3907 |
| Stray colours | loader 0xCA05-0xCA22 (29 bytes) | compressed (rle_ram) | **nobody**: no pointer reaches them; and measured: with their 29 bytes changed, the VRAM comes out identical in the 421 frames of opening, title and menu | — |
| Title: names | graphics 0xA04B-0xA34B | as is, 32x24 | pinta_pantalla (0xA000), from portada_acaba (0xC3D9) | 0x3800 |
| Title: patterns and colours of the three thirds | graphics 0xA34B-0xB537 | compressed (rle_vram) | pinta_pantalla | 0x2000-0x37FF and 0x0000-0x17FF |
| Font | loader 0xCE45-0xCF67 | compressed | pinta_fuente (0xCE31); colours to 0xF0 | characters 0xD0-0xFF of the three thirds |
| PUSH SPACE KEY | loader 0xC7D4-0xC7E5 | font characters | pulsa_espacio (0xC3EC), blinking | 0x3A69 |
| Menu: patterns and colours | graphics 0xB537-0xB98C | compressed (rle_3) | pinta_menu (0xC658) | from character 1 of the three thirds |
| Menu: names | graphics 0xB98C-0xBC8C | as is | pinta_menu | 0x3800 |
| Arrow: patterns | loader 0xC6AB-0xC70B | 3 sprites of 16x16 | pinta_menu | 0x1800 |
| Arrow: attributes | loader 0xC69F-0xC6AB | Y 0x30, X 0x26, patterns 0, 4 and 8 | pinta_menu (to the copy at 0xD680); pon_cursor changes the Y (table 0xC79A: 0x30, 0x48, 0x60, 0x78, 0x90) | 0x3B00, through the interrupt |
| Billiards: font | game 0x40DA-0x425A (on the cartridge, 0x4136) | 48 characters of 8 bytes | the new start-up (0x4026) and 0x47A9 | characters 0x30-0x5F |
| Billiards: VIDEO HUSTLER title | game 0x576E-0x5868 | format B list | carga_el_rotulo_grande (0x5756) | patterns and colours (768 bytes, 0x0600-0x277F) |
| Billiards: menu labels | game 0x4275-0x4301 | format A lists | 0x43E8 and 0x4918 | name table |

The graphics of the 0xA000 module end at 0xBC8C. Zeros follow up to 0xBE00, and the last sector is unwritten (0xE5, as formatting leaves it).
