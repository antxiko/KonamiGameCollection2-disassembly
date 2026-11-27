# Los juegos

Cada juego del disco se ha comparado con la ROM de su cartucho. tools/diferencias.py busca cada tramo de la imagen del disco en cualquier sitio de la ROM, así que también encuentra el código que Konami cambió de sitio. Lo que no sale de la ROM es un **cambio**. Cada uno está explicado en el listado con una nota "DISCO:", y un test comprueba que no queda ninguno sin explicar (tests/test_cambios.py).

| Juego | Cambios | Bytes | Qué son |
|---|---|---|---|
| Konami's Boxing | 4 | 10 | cabecera, interrupción, una trampa anticopia y el sonido |
| Konami's Tennis | 2 | 5 | cabecera y una trampa anticopia |
| Billiards | 85 | 1.446 | arranque, mandos, menú y rótulo nuevos, y el sonido |
| Hyper Olympic 1 | 103 | 1.686 | el código recolocado entero (contra la ROM japonesa) |
| Hyper Sports 2 | 156 | 1.112 | el código recolocado y 13 llamadas al gancho de sonido |

Los cinco empiezan igual: la cabecera "AB" del cartucho está a cero, porque el juego no se arranca como cartucho. El cargador lo copia a 0x4000 y salta a su entrada.

## Konami's Boxing (sectores 0x040-0x07F)

Cuatro cambios en 32 KB:

- **0x4000**: la cabecera "AB", a cero.
- **0x40B8**: el vector de la interrupción apunta al gancho del disco, 0xC800, en vez de a 0x403D. El gancho hace lo mismo que la rutina del cartucho, pero su motor de música es el del cartucho SCC si lo hay.
- **0x470E**: `ld (0x4F84),a` pasa a ser tres `nop`. Es una **trampa anticopia** del cartucho: escribe un cero sobre el `pop af` de 0x4F84. En ROM la escritura no hace nada; en RAM rompería el juego.
- **0x6967**: `push hl / push de / push bc` pasa a ser `jp 0xC880`. La orden de sonido salta al gancho; sin cartucho SCC, el gancho hace esos tres `push` y vuelve a 0x696A.

## Konami's Tennis (sectores 0x080-0x09F)

Dos cambios: la cabecera y **0x7A31**, `ld (0x409A),a` pasa a ser tres `nop`. Es otra trampa: en RAM borraría el `ret` del manejador de interrupción de 0x409A. Tennis no tiene gancho ni imagen SCC: suena por el PSG como en el cartucho.

## Billiards (sectores 0x0C0-0x0DF)

Es el que más cambia. En el disco se presenta con su nombre japonés, **VIDEO HUSTLER**, y trae un menú nuevo:

![Video Hustler](../imagenes/vol2_billiards_menu.png)

*(La memoria de vídeo de openMSX, volcada cuando el juego acaba de pintar los rótulos del menú, y pintada con tools/pantallas.py. El rótulo grande, ejecutado aquí desde el disco, da los mismos 768 bytes.)*

- **Arranque nuevo en 0x4000** (en el cartucho, INIT en 0x405F). Pone el gancho 0xC800 en H.KEYI, sube la fuente de 0x40DA (los 48 caracteres del cartucho, que en la ROM estaban en 0x4136) y pinta el rótulo grande nuevo de 0x576E.
- **Menú nuevo, por teclas**: con 1 a 4 se elige 1 o 2 jugadores, con joystick o con teclado. Los textos están en 0x4275.
- **Lectura de mandos nueva** (0x4089, la llama el gancho en cada cuadro). Con teclado lee las filas 7 y 8 de la matriz: los cursores hacen de palanca y SELECT de botón B. Con joystick, el del puerto 2 si juega el jugador 2.
- **Gráficos de la mesa en otros caracteres**: la bola de reserva es el 0xEE (en el cartucho, el 0x5F) y la marca de intento el 0xEF (antes el 0x5E).
- Las rutinas de VRAM van por SETWRT de la BIOS. Dos direcciones del marcador llevan el bit 14 puesto (0x785C, 0x786A), y la BIOS lo quita: son las mismas 0x385C y 0x386A.
- Los sonidos van al gancho (0xC82C y 0xC86F) en vez de a pide_un_sonido.
- Cuatro bytes del cartucho que **nadie leía** (0x4462: 00 80 40 C0) están en el disco en 0x443D, y aquí sí se usan: son las filas que borra 0x4429.

## Hyper Olympic 1 (sectores 0x100-0x11F)

El disco parte de la **ROM japonesa**; el desensamblado de la serie es el de la versión inglesa. Konami la volvió a ensamblar con el código en otro orden, así que casi todas las llamadas y saltos apuntan a otra dirección. De los 103 cambios, cada uno es la misma instrucción que en la ROM con el destino recolocado, comprobado instrucción a instrucción (tools/comenta_cambios.py), o datos que cambian de sitio con sus punteros: las fichas de actor, las melodías y la tabla de pantallas por prueba (0x4F39). Las rutinas 0x7F41 y 0x7F46 de la ROM pasan a 0x6331 y 0x6336. Hyper Olympic 1 no tiene gancho ni imagen SCC.

## Hyper Sports 2 (sectores 0x140-0x15F)

También recolocado: 142 de los cambios son instrucciones de la ROM con el destino en otra dirección. Los otros 13 son llamadas al gancho de sonido, en vez de a la rutina del cartucho. Las llaman, entre otras, AVISA_Y_ESPERA, UN_DISPARO, MIRA_SI_DA_EN_LA_DIANA y CUENTA_LAS_LUCES_DEL_JURADO. Y los 67 bytes del final (0x7FBD-0x7FFF), que en la ROM no están vacíos, en el disco están a cero.
