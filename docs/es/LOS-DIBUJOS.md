# Los dibujos

Todos los gráficos que el disco añade a los juegos, con el sitio donde están y la rutina que los pone en pantalla. Los de dentro de cada juego que no cambian respecto a su cartucho están en el desensamblado de ese cartucho.

Las imágenes salen de **ejecutar el cargador** (tools/kgc_run.py) y pintar la memoria de vídeo resultante (tools/pantallas.py). El título y el menú se han comparado byte a byte con la memoria de vídeo de openMSX en el mismo punto del programa (tools/omsx_pantallas.tcl): el título es idéntico, y en el menú solo cambian los atributos de los sprites de la flecha.

## Las pantallas

| Pantalla | Imagen |
|---|---|
| La portada: el logotipo de Konami aparece línea a línea, y luego el título | ![Portada](../imagenes/vol2_portada.gif) |
| El título | ![Título](../imagenes/vol2_titulo.png) |
| El menú | ![Menú](../imagenes/vol2_menu.png) |
| El título y el menú nuevos de Billiards (VRAM de openMSX) | ![Video Hustler](../imagenes/vol2_billiards_menu.png) |

## La fuente del cargador

Los caracteres 0xD0 a 0xFF de los tres tercios: dígitos desde el 0xD0, el © en el 0xDA, el guion en el 0xE0 y las letras desde el 0xE1 (A).

![Fuente](../imagenes/vol2_fuente.png)

## La flecha del menú

Tres sprites de 16x16 en el mismo sitio, de colores 7, 5 y 4: cada uno por separado y los tres juntos.

![Flecha](../imagenes/vol2_flecha.png)

## Todos, con quién los pone

| Dibujo | Dónde | Formato | Quién lo pone | Adónde |
|---|---|---|---|---|
| Logotipo de Konami: patrones | cargador 0xC8A3-0xCA05 | comprimido (rle_vram, con el destino 0x2A00 delante) | pinta_logotipo (0xC7E5) | caracteres 0x40 y siguientes del tercio 1 |
| Logotipo de Konami: colores | cargador 0xCA22-0xCA44 | comprimido por filas (tabla 0xC86B; destinos en 0xC877) | descubre_linea, una línea por cuadro | 0x0A00-0x0DEF |
| Logotipo de Konami: nombres | (los calcula el código) | 6 filas de 21 | pinta_logotipo | 0x3907 |
| Colores sueltos | cargador 0xCA05-0xCA22 (29 bytes) | comprimido (rle_ram) | **nadie**: ningún puntero llega; y medido, con sus 29 bytes cambiados la VRAM sale idéntica en los 421 cuadros de portada, título y menú | — |
| Título: nombres | gráficos 0xA04B-0xA34B | tal cual, 32x24 | pinta_pantalla (0xA000), desde portada_acaba (0xC3D9) | 0x3800 |
| Título: patrones y colores de los tres tercios | gráficos 0xA34B-0xB537 | comprimidos (rle_vram) | pinta_pantalla | 0x2000-0x37FF y 0x0000-0x17FF |
| Fuente | cargador 0xCE45-0xCF67 | comprimida | pinta_fuente (0xCE31); colores a 0xF0 | caracteres 0xD0-0xFF de los tres tercios |
| PUSH SPACE KEY | cargador 0xC7D4-0xC7E5 | caracteres de la fuente | pulsa_espacio (0xC3EC), parpadeando | 0x3A69 |
| Menú: patrones y colores | gráficos 0xB537-0xB98C | comprimidos (rle_3) | pinta_menu (0xC658) | desde el carácter 1 de los tres tercios |
| Menú: nombres | gráficos 0xB98C-0xBC8C | tal cual | pinta_menu | 0x3800 |
| Flecha: patrones | cargador 0xC6AB-0xC70B | 3 sprites de 16x16 | pinta_menu | 0x1800 |
| Flecha: atributos | cargador 0xC69F-0xC6AB | Y 0x30, X 0x26, patrones 0, 4 y 8 | pinta_menu (a la copia de 0xD680); pon_cursor cambia la Y (tabla 0xC79A: 0x30, 0x48, 0x60, 0x78, 0x90) | 0x3B00, por la interrupción |
| Billiards: fuente | juego 0x40DA-0x425A (en el cartucho, 0x4136) | 48 caracteres de 8 bytes | el arranque nuevo (0x4026) y 0x47A9 | caracteres 0x30-0x5F |
| Billiards: rótulo VIDEO HUSTLER | juego 0x576E-0x5868 | lista formato B | carga_el_rotulo_grande (0x5756) | patrones y colores (768 bytes, 0x0600-0x277F) |
| Billiards: rótulos del menú | juego 0x4275-0x4301 | listas formato A | 0x43E8 y 0x4918 | tabla de nombres |

Los gráficos del módulo de 0xA000 acaban en 0xBC8C. Después vienen ceros hasta 0xBE00, y el último sector está sin escribir (0xE5, como lo deja el formateo).
