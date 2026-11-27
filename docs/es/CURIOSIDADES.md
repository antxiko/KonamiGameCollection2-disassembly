# Curiosidades

## Konami tuvo que desactivar sus propias trampas anticopia

Los cartuchos de Boxing y Tennis llevan una trampa contra quien los copie a RAM: **escriben un cero sobre su propio código**. En una ROM esa escritura no hace nada. En una copia en RAM rompe el juego: en Boxing convierte en `nop` el `pop af` de 0x4F84, y en Tennis borra el `ret` del manejador de interrupción de 0x409A.

El disco carga los juegos precisamente en RAM, así que Konami tuvo que quitarlas: en el disco, esas dos escrituras (`ld (0x4F84),a` en 0x470E y `ld (0x409A),a` en 0x7A31) son tres `nop` cada una. Son tres de los cinco bytes que cambian en todo Tennis; los otros dos son la cabecera.

## Un Billiards que se vuelve Video Hustler

En el disco, Billiards se presenta con su nombre japonés, **VIDEO HUSTLER**, y con un menú que el cartucho no tenía: las teclas 1 a 4 eligen uno o dos jugadores, **con joystick o con teclado**. Para el teclado, una rutina nueva lee los cursores y usa SELECT como botón B. Es el único de los cinco al que el disco le cambia la presentación ([Los juegos](LOS-JUEGOS.html)).

## Cuatro bytes que vuelven a la vida

El cartucho de Billiards lleva cuatro bytes (00 80 40 C0, en 0x4462) que ninguna instrucción lee. En el disco están en 0x443D y **sí se usan**: son el desplazamiento de las filas que borra 0x4429 en la tabla de nombres.

## Cartuchos vueltos a montar, no copiados

Boxing y Tennis son casi la ROM tal cual: 10 y 5 bytes distintos. Billiards, Hyper Olympic 1 e Hyper Sports 2, en cambio, se volvieron a ensamblar con el código en otro orden. Cada llamada y cada salto apunta a otra dirección, aunque la instrucción sea la misma. Hyper Olympic 1 parte de la ROM japonesa, no de la inglesa.

## Un motor de Nemesis 3 para juegos de 1984

Las imágenes para el cartucho SCC llevan el motor de música de Nemesis 3, recolocado, con músicas nuevas para Boxing, Billiards e Hyper Sports 2. Junto a él van **los efectos de sonido del cartucho original**, por el PSG: la misma rutina que el juego tenía en su ROM, copiada en la imagen.

Dos de las imágenes traen además una salida al PSG (0x509F-0x5178 en la de Boxing, 0x50B2-0x518B en la de Hyper Sports 2) que **nada llama**: ni una instrucción ni un puntero llegan a ella, y no se ejecuta ni una vez con las músicas sonando.

## La protección del disco

El sector 14 lleva "HPR-0006" en su byte 0xF0. El cargador lo lee con su propia rutina de error, puesta en el gancho DISKVE:

- Si la lectura falla con **error de datos o sector no encontrado**, mira lo leído: el tramo tiene que sumar 0x0A y llevar "HPR-0006" en 0xF0 (firma_ok, 0xCE09). Si no, la pantalla se queda apagada.
- Con cualquier otro error, no pasa.
- Si la lectura **no da error, también pasa**: 0xD550 empieza en 0xC0, distinto de cero. Por eso la imagen del disco, donde el sector 14 se lee sin error, arranca.

Una vez pasada, quita_lectura (0xCD6C) cambia la lectura por pon_firma, que copia la firma a 0x80F0 sin tocar el disco. Al elegir juego se vuelve a comprobar, ya sin leer.

## Restos de otro disco

Los sectores 0x0F a 0x1F no los lee nadie: son restos de MSX-DOS 1.03 (MSXDOS.SYS y COMMAND.COM) del disco del que se partió. De los 1.440 sectores, el disco lee 413; de los 1.010 restantes (fuera de esos 17), 1.005 están sin escribir (0xE5) y 5 a cero.

## Lo que aún no se sabe

- **0x4782 de Billiards**: una rutina nueva que borra 0x80 bytes de patrones, escribe dieciséis colores y sube la fuente. Ninguna instrucción del disco nombra esa dirección: se ha desensamblado porque sigue de corrido hasta 0x479E, que sí se ejecuta. No está medido si se entra por ella.
- **El significado de las músicas de Boxing**: se sabe dónde se pide cada una (0x4289, 0x5916 y 0x591D), pero no se ha visto en qué momento del combate suena.
- **Si las músicas SCC son nuevas o arreglos** de las del cartucho: el motor y las partituras están medidos, la comparación de melodías no está hecha.
