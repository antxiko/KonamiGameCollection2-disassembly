# Los textos

En el disco casi ningún texto va en ASCII. Los del cargador usan los caracteres de su propia fuente; los del menú son dibujos de la tabla de nombres. Esta tabla recoge todos los textos que el disco pone en pantalla o guarda, fuera de los que los juegos ya traían en su cartucho.

## Del cargador y el menú

| Texto | Traducción | Dónde está | Quién lo escribe |
|---|---|---|---|
| ©KONAMI 1988 | | gráficos del título (0xA04B, tabla de nombres) | pinta_pantalla (0xA000) |
| Game Collection Vol.2 ™ | | gráficos del título | pinta_pantalla (0xA000) |
| PUSH SPACE KEY | PULSA LA BARRA ESPACIADORA | cargador 0xC7D4; letras desde el carácter 0xE1 (a) | pulsa_espacio (0xC3EC), 32 cuadros sí y 32 no, en la fila 19, columna 9 |
| =MENU= | =MENÚ= | gráficos del menú (0xB98C) | pinta_menu (0xC658) |
| コナミのボクシング | El boxeo de Konami (Konami's Boxing) | gráficos del menú | pinta_menu |
| コナミのテニス | El tenis de Konami (Konami's Tennis) | gráficos del menú | pinta_menu |
| ハスラー | Hustler (Billiards) | gráficos del menú | pinta_menu |
| ハイパーオリンピック1 | Hyper Olympic 1 | gráficos del menú | pinta_menu |
| ハイパースポーツ2 | Hyper Sports 2 | gráficos del menú | pinta_menu |
| HPR-0006 | | sector 14, en su byte 0xF0; copia en el cargador, 0xCE29 | no sale en pantalla: es la firma de la protección |

## Los nuevos de Billiards

Billiards es el único juego al que el disco le cambia los textos (lista formato A en 0x4275, letras desde el carácter 0xD1 = A):

| Texto | Traducción |
|---|---|
| VIDEO HUSTLER | Video Hustler, el nombre japonés del juego (rótulo grande, 0x576E) |
| © Konami 1984 | |
| PLAY SELECT | ELIGE CÓMO JUGAR |
| 1-key 1PLAYER with JOYSTICK | tecla 1: un jugador con joystick |
| 2-key 2PLAYERS with JOYSTICK | tecla 2: dos jugadores con joystick |
| 3-key 1PLAYER with KEYBOARD | tecla 3: un jugador con teclado |
| 4-key 2PLAYERS with KEYBOARD | tecla 4: dos jugadores con teclado |

"-key" son los caracteres 0xD0, 0xEC y 0xED, y "with" el 0xEE y el 0xEF. Los pintan 0x43E8 y 0x4918.
