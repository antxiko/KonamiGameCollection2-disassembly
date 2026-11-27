# The disk

*Konami Game Collection Vol. 2* is a 720 KB floppy for the MSX, from 1988, with five games Konami had released before on cartridge: **Konami's Boxing**, **Konami's Tennis**, **Billiards**, **Hyper Olympic 1** and **Hyper Sports 2**. The disk has no file system: sector 0 starts Konami's own loader, which reads the games by sector number.

## How it starts

1. Disk BASIC loads **sector 0** at 0xC000 and runs it. It reads sectors 1 to 8 at 0xC100: the **loader** (4 KB).
2. The loader sets up memory and the VDP and **looks for an SCC sound cartridge with RAM** in the four slots. If it finds one, it notes its slot at 0xD514.
3. It reads **sector 14** and checks whether that gives an error: it is the disk's protection (see [Curiosities](CURIOSITIES.html)).
4. It reads sectors 0x20 to 0x2F at 0xA000: the **graphics** of the title and the menu (8 KB). From then on, the menu runs from the interrupt of each frame.

## The opening and the title

First the Konami logo appears line by line. Then comes the title, with "PUSH SPACE KEY" blinking 32 frames on and 32 off. The GIF is the 416 frames of the running loader, one in two:

![Opening](imagenes/vol2_portada.gif)

![Title](imagenes/vol2_titulo.png)

The video memory of the title, dumped from openMSX at the same point of the program, is **identical byte for byte** to this picture's.

## The menu

Space or fire goes to the menu. The arrow (three overlapping sprites, colours 7, 5 and 4) moves with up and down: from the last game it goes back to the first. With space, the loader checks the protection again, plays sound 2 and, after 64 frames, reads the game.

![Menu](imagenes/vol2_menu.png)

Patterns, colours and names are identical to openMSX's. Only the attributes of the arrow's sprites differ, which the menu alternates from one frame to the next.

The names are in katakana:

| On screen | Reading | The game |
|---|---|---|
| コナミのボクシング | Konami no bokushingu | Konami's Boxing (1985) |
| コナミのテニス | Konami no tenisu | Konami's Tennis (1985) |
| ハスラー | Hasurā | Billiards (1984); in Japan, *Video Hustler* |
| ハイパーオリンピック1 | Haipā orinpikku 1 | Hyper Olympic 1 (1984) |
| ハイパースポーツ2 | Haipā supōtsu 2 | Hyper Sports 2 (1984) |

The menu has **no music**: the loader's sound driver only has two effects, 1 (moving the arrow) and 2 (game chosen, a 26-frame arpeggio). From 3 on, all of them point to the end of the table.

## Each game, in two versions

Each game is on the disk as a **memory image**: 32 KB (Boxing) or 16 KB (the others). The loader copies it to 0x4000, puts its own one-sector interrupt **hook** at 0xC800 and jumps to the game.

If there is an SCC cartridge, for Boxing, Billiards and Hyper Sports 2 it also reads another 32 KB image, which it writes into the cartridge's RAM. That image carries the **SCC sound driver with the new music** and, inside it, the cartridge's own sound effects. The game asks the hook for its sounds and the hook sends them to the SCC cartridge. Without the cartridge, to the ROM's driver, through the PSG.

| Game | Game sectors | Hook | SCC image |
|---|---|---|---|
| Konami's Boxing | 0x040-0x07F (32 KB) | 0x300 | 0x180-0x1BF |
| Konami's Tennis | 0x080-0x09F (16 KB) | — | — |
| Billiards | 0x0C0-0x0DF (16 KB) | 0x301 | 0x1C0-0x1FF |
| Hyper Olympic 1 | 0x100-0x11F (16 KB) | — | — |
| Hyper Sports 2 | 0x140-0x15F (16 KB) | 0x302 | 0x200-0x23F |

What changes in each game against its cartridge is in [The games](THE-GAMES.html); the music, in [The music](THE-MUSIC.html).
