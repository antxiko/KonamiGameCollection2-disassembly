# Curiosities

## Konami had to switch off its own anti-copy traps

The Boxing and Tennis cartridges carry a trap against anyone copying them to RAM: **they write a zero over their own code**. In a ROM that write does nothing. In a RAM copy it breaks the game: in Boxing it turns the `pop af` at 0x4F84 into a `nop`, and in Tennis it erases the `ret` of the interrupt handler at 0x409A.

The disk loads the games precisely into RAM, so Konami had to remove them: on the disk, those two writes (`ld (0x4F84),a` at 0x470E and `ld (0x409A),a` at 0x7A31) are three `nop` each. They are three of the five bytes that change in the whole of Tennis; the other two are the header.

## A Billiards that becomes Video Hustler

On the disk, Billiards presents itself with its Japanese name, **VIDEO HUSTLER**, and with a menu the cartridge did not have: keys 1 to 4 choose one or two players, **with joystick or with keyboard**. For the keyboard, a new routine reads the cursor keys and uses SELECT as button B. It is the only one of the five whose presentation the disk changes ([The games](THE-GAMES.html)).

## Four bytes that come back to life

The Billiards cartridge carries four bytes (00 80 40 C0, at 0x4462) that no instruction reads. On the disk they are at 0x443D and **they are used**: they are the offsets of the rows that 0x4429 clears in the name table.

## Cartridges rebuilt, not copied

Boxing and Tennis are almost the ROM as it is: 10 and 5 bytes differ. Billiards, Hyper Olympic 1 and Hyper Sports 2, instead, were reassembled with the code in another order. Every call and every jump points to another address, even when the instruction is the same. Hyper Olympic 1 starts from the Japanese ROM, not the English one.

## A Nemesis 3 driver for games from 1984

The images for the SCC cartridge carry Nemesis 3's music driver, relocated, with new music for Boxing, Billiards and Hyper Sports 2. Next to it go **the original cartridge's sound effects**, through the PSG: the same routine the game had in its ROM, copied into the image.

Two of the images also carry an output to the PSG (0x509F-0x5178 in Boxing's, 0x50B2-0x518B in Hyper Sports 2's) that **nothing calls**: neither an instruction nor a pointer reaches it, and it does not run once while the tunes are playing.

## The disk's protection

Sector 14 carries "HPR-0006" at its byte 0xF0. The loader reads it with its own error routine, put on the DISKVE hook:

- If the read fails with **data error or sector not found**, it looks at what was read: the stretch has to add up to 0x0A and carry "HPR-0006" at 0xF0 (firma_ok, 0xCE09). If not, the screen stays off.
- With any other error, it does not pass.
- If the read **gives no error, it passes too**: 0xD550 starts at 0xC0, not zero. That is why the disk image, where sector 14 reads without error, boots.

Once passed, quita_lectura (0xCD6C) replaces the read with pon_firma, which copies the signature to 0x80F0 without touching the disk. When a game is chosen it is checked again, without reading.

## Leftovers from another disk

Sectors 0x0F to 0x1F are read by nobody: they are leftovers of MSX-DOS 1.03 (MSXDOS.SYS and COMMAND.COM) from the disk this one was made from. Of the 1,440 sectors, the disk reads 413; of the 1,010 left (besides those 17), 1,005 are unwritten (0xE5) and 5 are zero.

## What is still not known

- **0x4782 in Billiards**: a new routine that clears 0x80 bytes of patterns, writes sixteen colours and uploads the font. No instruction on the disk names that address: it has been disassembled because it runs straight on into 0x479E, which does run. Whether it is ever entered is not measured.
- **What the Boxing tunes are for**: where each one is asked for is known (0x4289, 0x5916 and 0x591D), but not at what moment of the fight it plays.
- **Whether the SCC tunes are new or arrangements** of the cartridge's: the driver and the scores are measured, the comparison of melodies is not done.
