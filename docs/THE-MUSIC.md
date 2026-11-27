# The music

With Konami's **SCC sound cartridge with RAM** plugged in, the disk loads, for Boxing, Billiards and Hyper Sports 2, a 32 KB image into the cartridge's RAM. It carries a sound driver for the SCC chip and each game's new music. The driver is Nemesis 3's, relocated; four of its commands (0xF5-0xF7 and 0xDF) do nothing here. Without the cartridge, the games sound as in their ROM, through the PSG. Tennis and Hyper Olympic 1 have no SCC image.

The disk's menu has no music: only two effects (moving the arrow and choosing a game).

## How it was recorded

Each MP3 comes from **running the driver of the disk's SCC image** (tools/musica.py, with tools/motor_musica.py): it is asked for the tune with the same number the game asks for and left running frame by frame, 60 per second. The SCC and the PSG are synthesized from what it writes in each frame.

That driver has been compared with openMSX and its SCC+ cartridge. A probe (tools/omsx_scc.tcl) chooses the game in the menu, asks for a tune and logs each write to the SCC's registers. Replaying the same sequence here gives **893 out of 893** writes equal and in the same order with Boxing (0xA2), **835 out of 835** with Billiards (0x88) and **436 out of 436** with Hyper Sports 2 (0x96). tests/test_scc_openmsx.py checks it.

Only tunes are here; the sound effects are not published. The number is the one the game passes to the sound hook; with bit 7 set, the driver plays the SCC tune.

## Konami's Boxing

### 0xA2 (0:05)

Asked for at 0x4289, which then waits 0x50 frames.

<audio controls preload="none" src="audio/vol2_boxing_0xA2.mp3"></audio>

### 0xA5 (0:05)

Asked for by elige_la_escena_siguiente (0x5916).

<audio controls preload="none" src="audio/vol2_boxing_0xA5.mp3"></audio>

### 0xA8 (0:06)

Asked for by the same routine in scene 6 (0x591D).

<audio controls preload="none" src="audio/vol2_boxing_0xA8.mp3"></audio>

## Billiards

### 0x88: the table cleared (0:03)

When no coloured ball is left on the table (0x4E6D).

<audio controls preload="none" src="audio/vol2_billiards_0x88.mp3"></audio>

### 0x8A: GAME OVER (0:03)

The ending tune (0x44D4); it is not repeated if it is already playing.

<audio controls preload="none" src="audio/vol2_billiards_0x8A.mp3"></audio>

### 0x8D: the game starts (0:03)

When the menu choice is confirmed (0x4408), while it blinks for 0x50 frames.

<audio controls preload="none" src="audio/vol2_billiards_0x8D.mp3"></audio>

## Hyper Sports 2

### 0x96: bull's-eye (0:01)

<audio controls preload="none" src="audio/vol2_hypersports2_0x96.mp3"></audio>

### 0x99: get ready (0:01)

<audio controls preload="none" src="audio/vol2_hypersports2_0x99.mp3"></audio>

### 0x9C: the event starts (0:05)

<audio controls preload="none" src="audio/vol2_hypersports2_0x9C.mp3"></audio>

### 0x9F: end of the event (0:04)

<audio controls preload="none" src="audio/vol2_hypersports2_0x9F.mp3"></audio>

### 0xA2: the title with the credits (0:04)

<audio controls preload="none" src="audio/vol2_hypersports2_0xA2.mp3"></audio>

### 0xA5: change of event (0:03)

<audio controls preload="none" src="audio/vol2_hypersports2_0xA5.mp3"></audio>

### 0xA8: qualified (0:02)

<audio controls preload="none" src="audio/vol2_hypersports2_0xA8.mp3"></audio>

### 0xAB: the records table (0:20)

<audio controls preload="none" src="audio/vol2_hypersports2_0xAB.mp3"></audio>
