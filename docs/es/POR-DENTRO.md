# Por dentro

## Rehacer el disco

El disco no se distribuye. Con la imagen propia en disk/vol2.dsk (sha1 dc3678d2f2ccffe61941d71a959432260d0a455a):

    make listado     # los 14 listados, desde las notas
    make verify      # reensambla cada módulo y rehace vol2.dsk entero: sha1 OK
    make test        # los tests

`make verify` rehace los **210.944 bytes** que el disco lee desde los listados, y el resto de sectores tal como están, hasta dar el sha1 del disco.

## El mapa de sectores

El cargador se ha ejecutado (tools/kgc_run.py): el arranque, el menú y la carga de cada juego, con cartucho SCC y sin él. Así se sabe quién lee cada sector (tools/mapa.py). No queda ningún sector sin dueño.

| Sectores | Qué es | Dónde se carga |
|---|---|---|
| 0x000 | arranque | 0xC000 |
| 0x001-0x008 | cargador: menú, protección, cargas, sonido del menú | 0xC100 |
| 0x00E | la protección ("HPR-0006") | 0x8000 |
| 0x00F-0x01F | restos de MSX-DOS 1.03; no los lee nadie | — |
| 0x020-0x02F | gráficos del título y del menú | 0xA000 |
| 0x040-0x07F | Konami's Boxing | 0x4000 |
| 0x080-0x09F | Konami's Tennis | 0x4000 |
| 0x0C0-0x0DF | Billiards | 0x4000 |
| 0x100-0x11F | Hyper Olympic 1 | 0x4000 |
| 0x140-0x15F | Hyper Sports 2 | 0x4000 |
| 0x180-0x1BF | imagen SCC de Boxing | RAM del cartucho SCC |
| 0x1C0-0x1FF | imagen SCC de Billiards | RAM del cartucho SCC |
| 0x200-0x23F | imagen SCC de Hyper Sports 2 | RAM del cartucho SCC |
| 0x300, 0x301, 0x302 | ganchos de Boxing, Billiards e Hyper Sports 2 | 0xC800 |

El cargador escribe la imagen SCC en el cartucho con WRSLT, por sus bancos 0x5000/0x7000/0x9000/0xB000, y lo deja como una MegaROM de Konami. Para sonar, el gancho pone el cartucho en las páginas 1 y 2, llama a 0x4003 o 0x4009 (pedir un sonido) o a 0x4006 (un cuadro del motor), y vuelve a poner la RAM.

## Los 14 módulos

| Módulo | Sectores | Bytes | Código | Instrucciones | Comentadas |
|---|---|---|---|---|---|
| arranque | 0x000 | 512 | 64 | 26 | 65,4 % |
| cargador | 0x001-0x008 | 4.096 | 2.502 | 1.285 | 65,7 % |
| graficos | 0x020-0x02F | 8.192 | 75 | 26 | 96,2 % |
| gancho_j0 (Boxing) | 0x300 | 512 | 165 | 86 | 46,5 % |
| gancho_j2 (Billiards) | 0x301 | 512 | 249 | 128 | 46,1 % |
| gancho_j4 (Hyper Sports 2) | 0x302 | 512 | 251 | 127 | 47,2 % |
| scc_j0 | 0x180-0x1BF | 32.768 | 4.927 | 2.380 | 48,8 % |
| scc_j2 | 0x1C0-0x1FF | 32.768 | 4.659 | 2.239 | 48,0 % |
| scc_j4 | 0x200-0x23F | 32.768 | 4.947 | 2.378 | 46,6 % |
| juego_j0 (Boxing) | 0x040-0x07F | 32.768 | 6.932 | 3.740 | 51,8 % |
| juego_j1 (Tennis) | 0x080-0x09F | 16.384 | 7.882 | 4.255 | 32,0 % |
| juego_j2 (Billiards) | 0x0C0-0x0DF | 16.384 | 5.267 | 2.908 | 38,8 % |
| juego_j3 (Hyper Olympic 1) | 0x100-0x11F | 16.384 | 9.329 | 5.038 | 32,5 % |
| juego_j4 (Hyper Sports 2) | 0x140-0x15F | 16.384 | 6.918 | 3.661 | 25,5 % |
| **total** | | **210.944** | **54.167** | **28.277** | **40,3 %** |

Los módulos nuevos del disco (arranque, cargador, gráficos, ganchos e imágenes SCC) pasan del 46 %, sin rutinas flojas. Cada juego hereda los comentarios del desensamblado de su cartucho, que ya es de la serie, y su densidad no baja de la del cartucho menos un punto (tests/test_cambios.py).

## Cómo se hizo

- **Ejecutar para saber qué es código**: tools/cobertura.py ejecuta el cargador (menú, teclas y la carga de cada juego) y deja las direcciones por las que pasa. tools/traza.py traza desde ahí, y desde las entradas que dan los ganchos.
- **Los juegos contra su cartucho**: tools/diferencias.py empareja la imagen con la ROM buscando cada tramo en cualquier sitio; tools/clasifica_cambios.py y tools/comenta_cambios.py ponen a cada cambio su "DISCO:" (comparando la instrucción con la de la ROM en el mismo sitio); tools/hereda_juego.py lleva los comentarios del cartucho.
- **El motor SCC**: tools/hereda_notas.py lleva los comentarios de Nemesis 3, Space Manbow y Pennant Race 2 (el mismo motor, en otras direcciones); tools/lee_datos_scc.py identifica los datos ejecutando cada música y cada efecto.
- **Cotejos con openMSX**: tools/omsx_pantallas.tcl y tools/omsx_billiards.tcl (la memoria de vídeo, por puntos de ruptura del programa), y tools/omsx_scc.tcl con tools/coteja_scc.py (cada escritura en el SCC).
