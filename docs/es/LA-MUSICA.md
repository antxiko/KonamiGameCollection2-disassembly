# La música

Con el **cartucho de sonido SCC con RAM** de Konami enchufado, el disco carga para Boxing, Billiards e Hyper Sports 2 una imagen de 32 KB en la RAM del cartucho. Lleva un motor de sonido para el chip SCC y las músicas nuevas de cada juego. El motor es el de Nemesis 3, recolocado; de sus órdenes, cuatro (0xF5-0xF7 y 0xDF) aquí no hacen nada. Sin cartucho, los juegos suenan como en su ROM, por el PSG. Tennis e Hyper Olympic 1 no tienen imagen SCC.

El menú del disco no tiene música: solo dos efectos (mover la flecha y elegir juego).

## Cómo se han grabado

Cada MP3 sale de **ejecutar el motor de la imagen SCC del disco** (tools/musica.py, con tools/motor_musica.py): se le pide la música con el mismo número que pide el juego y se le deja correr cuadro a cuadro, a 60 por segundo. El SCC y el PSG se sintetizan a partir de lo que escribe en cada cuadro.

Ese motor se ha comparado con openMSX y su cartucho SCC+. Una sonda (tools/omsx_scc.tcl) elige el juego en el menú, pide una música y apunta cada escritura en los registros del SCC. Al repetir la misma secuencia aquí salen **893 de 893** escrituras iguales y en el mismo orden con Boxing (0xA2), **835 de 835** con Billiards (0x88) y **436 de 436** con Hyper Sports 2 (0x96). Lo comprueba tests/test_scc_openmsx.py.

Solo hay músicas; los efectos no se publican. El número es el que el juego pasa al gancho de sonido; con el bit 7 puesto, el motor toca la música SCC.

## Konami's Boxing

### 0xA2 (0:05)

La pide 0x4289, que después espera 0x50 cuadros.

<audio controls preload="none" src="../audio/vol2_boxing_0xA2.mp3"></audio>

### 0xA5 (0:05)

La pide elige_la_escena_siguiente (0x5916).

<audio controls preload="none" src="../audio/vol2_boxing_0xA5.mp3"></audio>

### 0xA8 (0:06)

La pide la misma rutina en la escena 6 (0x591D).

<audio controls preload="none" src="../audio/vol2_boxing_0xA8.mp3"></audio>

## Billiards

### 0x88: la mesa limpia (0:03)

Cuando no queda ninguna bola de color en la mesa (0x4E6D).

<audio controls preload="none" src="../audio/vol2_billiards_0x88.mp3"></audio>

### 0x8A: GAME OVER (0:03)

La música del final (0x44D4); no se repite si ya está sonando.

<audio controls preload="none" src="../audio/vol2_billiards_0x8A.mp3"></audio>

### 0x8D: empieza la partida (0:03)

Al confirmar la elección del menú (0x4408), mientras parpadea durante 0x50 cuadros.

<audio controls preload="none" src="../audio/vol2_billiards_0x8D.mp3"></audio>

## Hyper Sports 2

### 0x96: en el centro de la diana (0:01)

<audio controls preload="none" src="../audio/vol2_hypersports2_0x96.mp3"></audio>

### 0x99: preparados (0:01)

<audio controls preload="none" src="../audio/vol2_hypersports2_0x99.mp3"></audio>

### 0x9C: empieza la prueba (0:05)

<audio controls preload="none" src="../audio/vol2_hypersports2_0x9C.mp3"></audio>

### 0x9F: fin de la prueba (0:04)

<audio controls preload="none" src="../audio/vol2_hypersports2_0x9F.mp3"></audio>

### 0xA2: el rótulo con los créditos (0:04)

<audio controls preload="none" src="../audio/vol2_hypersports2_0xA2.mp3"></audio>

### 0xA5: cambio de prueba (0:03)

<audio controls preload="none" src="../audio/vol2_hypersports2_0xA5.mp3"></audio>

### 0xA8: calificado (0:02)

<audio controls preload="none" src="../audio/vol2_hypersports2_0xA8.mp3"></audio>

### 0xAB: la tabla de récords (0:20)

<audio controls preload="none" src="../audio/vol2_hypersports2_0xAB.mp3"></audio>
