# The games

Each game on the disk has been compared with its cartridge's ROM. tools/diferencias.py looks for each stretch of the disk image anywhere in the ROM, so it also finds the code Konami moved. Whatever does not come from the ROM is a **change**. Each one is explained in the listing with a "DISCO:" note, and a test checks that none is left unexplained (tests/test_cambios.py).

| Game | Changes | Bytes | What they are |
|---|---|---|---|
| Konami's Boxing | 4 | 10 | header, interrupt, an anti-copy trap and the sound |
| Konami's Tennis | 2 | 5 | header and an anti-copy trap |
| Billiards | 85 | 1,446 | new start-up, controls, menu and title, and the sound |
| Hyper Olympic 1 | 103 | 1,686 | the whole code relocated (against the Japanese ROM) |
| Hyper Sports 2 | 156 | 1,112 | the code relocated and 13 calls to the sound hook |

All five start the same way: the cartridge's "AB" header is zeroed, because the game is not started as a cartridge. The loader copies it to 0x4000 and jumps to its entry.

## Konami's Boxing (sectors 0x040-0x07F)

Four changes in 32 KB:

- **0x4000**: the "AB" header, zeroed.
- **0x40B8**: the interrupt vector points to the disk's hook, 0xC800, instead of 0x403D. The hook does the same as the cartridge's routine, but its music driver is the SCC cartridge's if there is one.
- **0x470E**: `ld (0x4F84),a` becomes three `nop`. It is an **anti-copy trap** of the cartridge: it writes a zero over the `pop af` at 0x4F84. In ROM the write does nothing; in RAM it would break the game.
- **0x6967**: `push hl / push de / push bc` becomes `jp 0xC880`. The sound request jumps to the hook; without an SCC cartridge, the hook does those three `push` and goes back to 0x696A.

## Konami's Tennis (sectors 0x080-0x09F)

Two changes: the header and **0x7A31**, where `ld (0x409A),a` becomes three `nop`. It is another trap: in RAM it would erase the `ret` of the interrupt handler at 0x409A. Tennis has no hook and no SCC image: it sounds through the PSG as on the cartridge.

## Billiards (sectors 0x0C0-0x0DF)

The one that changes most. On the disk it presents itself with its Japanese name, **VIDEO HUSTLER**, and brings a new menu:

![Video Hustler](imagenes/vol2_billiards_menu.png)

*(openMSX's video memory, dumped when the game has just painted the menu labels, and painted with tools/pantallas.py. The big title, run here from the disk, gives the same 768 bytes.)*

- **New start-up at 0x4000** (on the cartridge, INIT at 0x405F). It puts the hook 0xC800 on H.KEYI, uploads the font at 0x40DA (the cartridge's 48 characters, which were at 0x4136 in the ROM) and paints the new big title at 0x576E.
- **New menu, by keys**: 1 to 4 choose 1 or 2 players, with joystick or with keyboard. The texts are at 0x4275.
- **New controls reading** (0x4089, called by the hook every frame). With the keyboard it reads rows 7 and 8 of the matrix: the cursor keys act as the stick and SELECT as button B. With the joystick, the one in port 2 if player 2 is playing.
- **The table graphics in other characters**: the spare ball is character 0xEE (on the cartridge, 0x5F) and the attempt mark 0xEF (before, 0x5E).
- The VRAM routines go through the BIOS SETWRT. Two scoreboard addresses carry bit 14 set (0x785C, 0x786A), and the BIOS removes it: they are the same 0x385C and 0x386A.
- The sounds go to the hook (0xC82C and 0xC86F) instead of pide_un_sonido.
- Four bytes of the cartridge that **nobody read** (0x4462: 00 80 40 C0) are on the disk at 0x443D, and here they are used: they are the rows that 0x4429 clears.

## Hyper Olympic 1 (sectors 0x100-0x11F)

The disk starts from the **Japanese ROM**; the series' disassembly is of the English version. Konami reassembled it with the code in another order, so almost every call and jump points to another address. Of the 103 changes, each one is the same instruction as in the ROM with its target relocated, checked instruction by instruction (tools/comenta_cambios.py), or data that moves along with its pointers: the actor records, the melodies and the table of screens per event (0x4F39). The ROM routines 0x7F41 and 0x7F46 move to 0x6331 and 0x6336. Hyper Olympic 1 has no hook and no SCC image.

## Hyper Sports 2 (sectors 0x140-0x15F)

Relocated as well: 142 of the changes are ROM instructions with their target at another address. The other 13 are calls to the sound hook instead of the cartridge's routine. Among the routines that make them are AVISA_Y_ESPERA, UN_DISPARO, MIRA_SI_DA_EN_LA_DIANA and CUENTA_LAS_LUCES_DEL_JURADO. And the last 67 bytes (0x7FBD-0x7FFF), which are not empty in the ROM, are zero on the disk.
