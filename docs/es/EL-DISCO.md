# El disco

*Konami Game Collection Vol. 2* es un disquete de 720 KB para MSX, de 1988, con cinco juegos que Konami había sacado antes en cartucho: **Konami's Boxing**, **Konami's Tennis**, **Billiards**, **Hyper Olympic 1** y **Hyper Sports 2**. El disco no tiene sistema de ficheros: el sector 0 arranca un cargador propio de Konami, que lee los juegos por números de sector.

## Cómo arranca

1. El Disk BASIC carga el **sector 0** en 0xC000 y lo ejecuta. Lee los sectores 1 a 8 en 0xC100: el **cargador** (4 KB).
2. El cargador prepara la memoria y el VDP y **busca un cartucho de sonido SCC con RAM** en las cuatro ranuras. Si lo encuentra, apunta su ranura en 0xD514.
3. Lee el **sector 14** y mira si da error: es la protección del disco (ver [Curiosidades](CURIOSIDADES.html)).
4. Lee los sectores 0x20 a 0x2F en 0xA000: los **gráficos** del título y del menú (8 KB). Desde ahí, el menú funciona por la interrupción de cada cuadro.

## La portada y el título

Primero aparece el logotipo de Konami línea a línea. Después llega el título, con "PUSH SPACE KEY" parpadeando 32 cuadros sí y 32 no. El GIF son los 416 cuadros del cargador ejecutado, uno de cada dos:

![Portada](../imagenes/vol2_portada.gif)

![Título](../imagenes/vol2_titulo.png)

La memoria de vídeo del título, volcada de openMSX en el mismo punto del programa, es **idéntica byte a byte** a la de esta imagen.

## El menú

Con el espacio o el disparo se pasa al menú. La flecha (tres sprites superpuestos, de colores 7, 5 y 4) se mueve con arriba y abajo: del último juego vuelve al primero. Con el espacio, el cargador vuelve a mirar la protección, suena el efecto 2 y, tras 64 cuadros, lee el juego.

![Menú](../imagenes/vol2_menu.png)

Patrones, colores y nombres son idénticos a los de openMSX. Solo cambian los atributos de los sprites de la flecha, que el menú alterna de un cuadro a otro.

Los nombres van en katakana:

| En pantalla | Lectura | El juego |
|---|---|---|
| コナミのボクシング | Konami no bokushingu | Konami's Boxing (1985) |
| コナミのテニス | Konami no tenisu | Konami's Tennis (1985) |
| ハスラー | Hasurā | Billiards (1984); en Japón, *Video Hustler* |
| ハイパーオリンピック1 | Haipā orinpikku 1 | Hyper Olympic 1 (1984) |
| ハイパースポーツ2 | Haipā supōtsu 2 | Hyper Sports 2 (1984) |

El menú **no tiene música**: el motor de sonido del cargador solo tiene dos efectos, el 1 (mover la flecha) y el 2 (juego elegido, un arpegio de 26 cuadros). Del 3 en adelante, todos apuntan al final de la tabla.

## Cada juego, en dos versiones

Cada juego está en el disco como **imagen de memoria**: 32 KB (Boxing) o 16 KB (los demás). El cargador la copia en 0x4000, pone un **gancho** de interrupción propio de un sector en 0xC800 y salta al juego.

Si hay cartucho SCC, para Boxing, Billiards e Hyper Sports 2 lee además otra imagen de 32 KB, que escribe en la RAM del cartucho. Esa imagen trae el **motor de sonido SCC con las músicas nuevas** y, dentro, los efectos de sonido del propio cartucho. El juego pide los sonidos al gancho y el gancho los manda al cartucho SCC. Sin cartucho, al motor de la ROM, por el PSG.

| Juego | Sectores del juego | Gancho | Imagen SCC |
|---|---|---|---|
| Konami's Boxing | 0x040-0x07F (32 KB) | 0x300 | 0x180-0x1BF |
| Konami's Tennis | 0x080-0x09F (16 KB) | — | — |
| Billiards | 0x0C0-0x0DF (16 KB) | 0x301 | 0x1C0-0x1FF |
| Hyper Olympic 1 | 0x100-0x11F (16 KB) | — | — |
| Hyper Sports 2 | 0x140-0x15F (16 KB) | 0x302 | 0x200-0x23F |

Qué cambia en cada juego respecto a su cartucho está en [Los juegos](LOS-JUEGOS.html); las músicas, en [La música](LA-MUSICA.html).
