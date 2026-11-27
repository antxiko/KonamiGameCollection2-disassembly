# The texts

Almost no text on the disk is in ASCII. The loader's texts use the characters of its own font; the menu's are drawings in the name table. This table gathers every text the disk puts on screen or stores, apart from those the games already had on their cartridge.

## From the loader and the menu

| Text | Translation | Where it is | Who writes it |
|---|---|---|---|
| ©KONAMI 1988 | | title graphics (0xA04B, name table) | pinta_pantalla (0xA000) |
| Game Collection Vol.2 ™ | | title graphics | pinta_pantalla (0xA000) |
| PUSH SPACE KEY | | loader 0xC7D4; letters from character 0xE1 (a) | pulsa_espacio (0xC3EC), 32 frames on and 32 off, on row 19, column 9 |
| =MENU= | | menu graphics (0xB98C) | pinta_menu (0xC658) |
| コナミのボクシング | Konami's boxing (Konami's Boxing) | menu graphics | pinta_menu |
| コナミのテニス | Konami's tennis (Konami's Tennis) | menu graphics | pinta_menu |
| ハスラー | Hustler (Billiards) | menu graphics | pinta_menu |
| ハイパーオリンピック1 | Hyper Olympic 1 | menu graphics | pinta_menu |
| ハイパースポーツ2 | Hyper Sports 2 | menu graphics | pinta_menu |
| HPR-0006 | | sector 14, at its byte 0xF0; a copy in the loader, 0xCE29 | not shown: it is the protection's signature |

## The new ones in Billiards

Billiards is the only game whose texts the disk changes (format A list at 0x4275, letters from character 0xD1 = A):

| Text | Meaning |
|---|---|
| VIDEO HUSTLER | Video Hustler, the game's Japanese name (big title, 0x576E) |
| © Konami 1984 | |
| PLAY SELECT | |
| 1-key 1PLAYER with JOYSTICK | key 1: one player with joystick |
| 2-key 2PLAYERS with JOYSTICK | key 2: two players with joystick |
| 3-key 1PLAYER with KEYBOARD | key 3: one player with keyboard |
| 4-key 2PLAYERS with KEYBOARD | key 4: two players with keyboard |

"-key" is characters 0xD0, 0xEC and 0xED, and "with" 0xEE and 0xEF. They are painted by 0x43E8 and 0x4918.
