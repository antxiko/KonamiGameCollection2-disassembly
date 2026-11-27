; ==========================================================================
; Konami Game Collection - vol2 - cargador (se ejecuta en 0xC100)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x0c100


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
lcd78h:	equ 0x0cd78

; ======================================================================
; CODIGO 0xc100..0xc39d  (669 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El cargador (sectores 1-8 en 0xC100): menu, proteccion y carga de los juegos  =====
; ----------------------------------------------------------------------
cargador:		; lo salta el arranque: prepara la RAM y el VDP, busca el cartucho de sonido, mira la proteccion y deja el menu andando por el gancho de interrupcion
	di			;c100
	im 1		;c101   ; interrupciones en modo 1 (0x0038)
	ld sp,0d7f0h		;c103   ; pila bajo 0xD7F0
	ld hl,0fd9fh		;c106   ; copia los 5 bytes de H.TIMI (0xFD9F) a 0xD7F0: el gancho del disco, para llamarlo luego
	ld de,0d7f0h		;c109   ; a 0xD7F0
	ld bc,00005h		;c10c   ; 5 bytes (un salto y un ret)
	ldir		;c10f   ; copia
	ld a,0c9h		;c111   ; 0xC9 = ret
	ld (0fd9ah),a		;c113   ; H.KEYI (0xFD9A) sin nada
	ld (0fd9fh),a		;c116   ; H.TIMI (0xFD9F) sin nada
	ld hl,0d300h		;c119   ; 0xD300-0xD6FF a cero (lo del sonido y los sprites)
	ld de,0d301h		;c11c   ; de uno al siguiente
	ld bc,003ffh		;c11f   ; 0x400 bytes
	ld (hl),000h		;c122   ; el primero a cero
	ldir		;c124   ; y se arrastra
	ld hl,0d000h		;c126   ; 0xD000-0xD2FF a cero
	ld de,0d001h		;c129
	ld bc,002ffh		;c12c
	ld (hl),000h		;c12f   ; el primero a cero
	ldir		;c131   ; y se arrastra
	ld hl,0d553h		;c133   ; DISKVE (0xF323) apunta a 0xD553...
	ld (0f323h),hl		;c136
	ld hl,error_disco		;c139   ; ...y 0xD553 a error_disco: si una lectura falla, se reintenta
	ld (0d553h),hl		;c13c   ; la direccion de la rutina, en 0xD553
	call inicio_vdp_psg		;c13f   ; VDP y PSG iniciales
	call busca_scc		;c142   ; busca el cartucho de sonido con RAM (su ranura en 0xD514; 0xFF si no esta)
	ld a,(0f342h)		;c145   ; la RAM en la pagina 1 (0x4000-0x7FFF)
	ld h,040h		;c148   ; pagina 1
	call 00024h		;c14a   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c14d   ; y en la pagina 2 (0x8000-0xBFFF)
	ld h,080h		;c150   ; pagina 2
	call 00024h		;c152   ; BIOS ENASLT - Switches to specified slot and page definitively
	call proteccion		;c155   ; la proteccion: lee el sector 14 (0xD550 = 0 si no la pasa)
	di			;c158   ; sin interrupciones
	call llama_timi_256		;c159   ; 256 llamadas al H.TIMI del disco
	ld a,0c3h		;c15c   ; H.KEYI = jp interrupcion: el menu va por interrupciones
	ld (0fd9ah),a		;c15e   ; H.KEYI = 0xC3 (jp)...
	ld hl,interrupcion		;c161   ; ...interrupcion
	ld (0fd9bh),hl		;c164   ; la direccion del salto
	xor a			;c167   ; 0xD550 a cero
	ld (0d550h),a		;c168
	call 0013eh		;c16b   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP (borra la interrupcion pendiente)
	ei			;c16e   ; y las interrupciones abiertas
espera:		; el cargador se queda aqui: todo lo demas lo hace la interrupcion
	jr espera		;c16f   ; para siempre
interrupcion:		; H.KEYI, una vez por cuadro: el sonido y, si no se esta ya dentro, las teclas y el paso del menu
	call 0013eh		;c171   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP
	di			;c174   ; sin interrupciones mientras se mira
	ld hl,0d506h		;c175   ; 0xD506: 1 mientras se atiende una interrupcion
	ld a,(hl)			;c178   ; la de antes
	and a			;c179   ; cero: no habia otra
	ld (hl),001h		;c17a   ; marca: dentro
	jp nz,sal_interrupcion		;c17c   ; si ya habia una a medias, se sale
	call motor_sonido		;c17f   ; el motor de sonido del menu
	xor a			;c182   ; fuera
	ld (0d506h),a		;c183   ; 0xD506 = 0
	di			;c186   ; sin interrupciones
	ld hl,0d505h		;c187   ; 0xD505: 1 mientras corre el paso del menu
	ld a,(hl)			;c18a   ; el de antes
	and a			;c18b   ; cero: no habia otro paso a medias
	jr nz,sal_interrupcion		;c18c   ; el paso anterior aun no acabo: solo sonido
	inc (hl)			;c18e   ; marca: dentro
	ei			;c18f   ; se deja entrar la siguiente interrupcion (para el sonido)
	call lee_controles		;c190   ; lee mando y teclado
	call paso_menu		;c193   ; un paso de la maquina de estados del menu
	xor a			;c196   ; fuera
	ld (0d505h),a		;c197   ; 0xD505 = 0
sal_interrupcion:		; lee el estado del VDP y vuelve con las interrupciones abiertas
	call 0013eh		;c19a   ; BIOS RDVDP - Reads VDP status register
	ei			;c19d   ; interrupciones abiertas
	ret			;c19e   ; vuelta
suma_hl:		; HL += A
	add a,l			;c19f
	ld l,a			;c1a0   ; a L
	ret nc			;c1a1   ; sin acarreo, ya esta
	inc h			;c1a2   ; con acarreo, H + 1
	ret			;c1a3
suma_de:		; DE += A
	add a,e			;c1a4
	ld e,a			;c1a5   ; a E
	ret nc			;c1a6   ; sin acarreo, ya esta
	inc d			;c1a7   ; con acarreo, D + 1
	ret			;c1a8
salta_tabla:		; salta a la entrada A de la tabla de direcciones que va justo detras del call
	pop hl			;c1a9   ; HL = la tabla (la vuelta del call)
	add a,a			;c1aa   ; 2 bytes por entrada
	call suma_hl		;c1ab   ; HL = tabla + 2A
	ld a,(hl)			;c1ae   ; la palabra: el byte bajo...
	inc hl			;c1af
	ld h,(hl)			;c1b0   ; ...y el alto
	ld l,a			;c1b1   ; HL = el destino
	jp (hl)			;c1b2   ; a la entrada A
llama_timi_256:		; 256 llamadas seguidas al H.TIMI del disco copiado en 0xD7F0 (probablemente para que el Disk BASIC cuente su tiempo y pare el motor)
	ld b,000h		;c1b3   ; B = 0: 256 vueltas
L_C1B5:
	push bc			;c1b5   ; guarda la cuenta
	call 0d7f0h		;c1b6   ; el H.TIMI del disco
	pop bc			;c1b9
	dec b			;c1ba   ; una menos
	jr nz,L_C1B5		;c1bb   ; hasta 256
	ret			;c1bd
error_disco:		; DISKVE: devuelve C = 1, reintentar la lectura
	ld c,001h		;c1be   ; C = 1: reintentar
	ret			;c1c0

; ----------------------------------------------------------------------
; -----  La carga de cada juego (tabla en 0xC75A, por 0xD540)  -----
; ----------------------------------------------------------------------
carga_boxing:		; Konami's Boxing: imagen SCC (sectores 0x180), gancho (sector 0x300), el juego (0x40-0x7F) y salta a 0x40AF
	ld de,00180h		;c1c1   ; desde el sector 0x180: la imagen para el cartucho de sonido
	call carga_scc		;c1c4   ; si hay cartucho de sonido
	ld de,00300h		;c1c7   ; el sector 0x300 a 0xC800: el gancho de este juego
	call lee_gancho		;c1ca   ; a 0xC800
	ld a,(0f341h)		;c1cd   ; la RAM en la pagina 1
	ld h,040h		;c1d0   ; pagina 1
	call 00024h		;c1d2   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld de,08000h		;c1d5   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c1d8   ; BDOS 0x1A: el bufer
	call 0f37dh		;c1da
	ld l,000h		;c1dd   ; unidad 0
	ld h,020h		;c1df   ; 32 sectores (16 KB)
	ld de,00040h		;c1e1   ; desde el sector 0x40
	ld c,02fh		;c1e4   ; BDOS 0x2F: leer
	call 0f37dh		;c1e6
	ld hl,08000h		;c1e9   ; de 0x8000 a 0x4000: la primera mitad del juego
	ld de,04000h		;c1ec   ; a 0x4000
	ld bc,04000h		;c1ef   ; 16 KB
	ldir		;c1f2
	ld l,000h		;c1f4   ; los otros 32 sectores (0x60) se quedan en 0x8000
	ld h,020h		;c1f6   ; 32 sectores
	ld de,00060h		;c1f8   ; desde el sector 0x60
	ld c,02fh		;c1fb   ; BDOS 0x2F: leer
	call 0f37dh		;c1fd
	call llama_timi_256_di		;c200   ; 256 llamadas al H.TIMI del disco, con las interrupciones cortadas
	jp 040afh		;c203   ; a la entrada de Boxing
carga_tennis:		; Konami's Tennis: sin imagen SCC ni gancho; 32 sectores (0x80) a 0x4000 y salta a 0x409B
	ld a,(0f341h)		;c206   ; la RAM en la pagina 1
	ld h,040h		;c209
	call 00024h		;c20b   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld de,08000h		;c20e   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c211
	call 0f37dh		;c213
	ld l,000h		;c216   ; unidad 0
	ld h,020h		;c218   ; 32 sectores (16 KB)
	ld de,00080h		;c21a   ; desde el sector 0x80
	ld c,02fh		;c21d   ; BDOS 0x2F: leer
	call 0f37dh		;c21f
	ld hl,08000h		;c222   ; de 0x8000 a 0x4000
	ld de,04000h		;c225
	ld bc,04000h		;c228
	ldir		;c22b
	call llama_timi_256_di		;c22d   ; 256 llamadas al H.TIMI del disco, con las interrupciones cortadas
	jp 0409bh		;c230   ; a la entrada de Tennis
carga_billiards:		; Konami's Billiards: imagen SCC (0x1C0), gancho (0x301), 32 sectores (0xC0) a 0x4000 y salta a 0x4000
	ld de,001c0h		;c233   ; imagen SCC desde el sector 0x1C0
	call carga_scc		;c236   ; si hay cartucho de sonido
	ld de,00301h		;c239   ; el gancho: sector 0x301
	call lee_gancho		;c23c   ; a 0xC800
	ld a,(0f341h)		;c23f   ; la RAM en la pagina 1
	ld h,040h		;c242
	call 00024h		;c244   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld de,08000h		;c247   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c24a
	call 0f37dh		;c24c
	ld l,000h		;c24f
	ld h,020h		;c251   ; 32 sectores (16 KB)
	ld de,000c0h		;c253   ; desde el sector 0xC0
	ld c,02fh		;c256
	call 0f37dh		;c258
	ld hl,08000h		;c25b   ; de 0x8000 a 0x4000
	ld de,04000h		;c25e
	ld bc,04000h		;c261
	ldir		;c264
	call llama_timi_256_di		;c266   ; 256 llamadas al H.TIMI del disco, con las interrupciones cortadas
	jp 04000h		;c269   ; a 0x4000
carga_hyper_olympic_1:		; Hyper Olympic 1: sin imagen SCC ni gancho; 32 sectores (0x100) a 0x4000 y salta a 0x4080
	ld a,(0f341h)		;c26c   ; la RAM en la pagina 1
	ld h,040h		;c26f
	call 00024h		;c271   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld de,08000h		;c274   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c277
	call 0f37dh		;c279
	ld l,000h		;c27c
	ld h,020h		;c27e   ; 32 sectores (16 KB)
	ld de,00100h		;c280   ; desde el sector 0x100
	ld c,02fh		;c283
	call 0f37dh		;c285
	ld hl,08000h		;c288   ; de 0x8000 a 0x4000
	ld de,04000h		;c28b
	ld bc,04000h		;c28e
	ldir		;c291
	call llama_timi_256_di		;c293   ; 256 llamadas al H.TIMI del disco, con las interrupciones cortadas
	jp 04080h		;c296   ; a 0x4080
carga_hyper_sports_2:		; Hyper Sports 2: imagen SCC (0x200), gancho (0x302), 32 sectores (0x140) a 0x4000 y salta a 0x4000
	ld de,00200h		;c299   ; imagen SCC desde el sector 0x200
	call carga_scc		;c29c   ; si hay cartucho de sonido
	ld de,00302h		;c29f   ; el gancho: sector 0x302
	call lee_gancho		;c2a2   ; a 0xC800
	ld a,(0f341h)		;c2a5   ; la RAM en la pagina 1
	ld h,040h		;c2a8
	call 00024h		;c2aa   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld de,08000h		;c2ad   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c2b0
	call 0f37dh		;c2b2
	ld l,000h		;c2b5
	ld h,020h		;c2b7   ; 32 sectores (16 KB)
	ld de,00140h		;c2b9   ; desde el sector 0x140
	ld c,02fh		;c2bc
	call 0f37dh		;c2be
	ld hl,08000h		;c2c1   ; de 0x8000 a 0x4000
	ld de,04000h		;c2c4
	ld bc,04000h		;c2c7
	ldir		;c2ca
	call llama_timi_256_di		;c2cc   ; 256 llamadas al H.TIMI del disco, con las interrupciones cortadas
	jp 04000h		;c2cf   ; a 0x4000
llama_timi_256_di:		; como llama_timi_256, con las interrupciones cortadas antes
	di			;c2d2
	ld b,000h		;c2d3   ; B = 0: 256 vueltas
L_C2D5:
	push bc			;c2d5
	call 0d7f0h		;c2d6   ; el H.TIMI del disco
	pop bc			;c2d9
	dec b			;c2da   ; una menos
	jr nz,L_C2D5		;c2db   ; hasta 256
	ret			;c2dd
lee_gancho:		; lee el sector DE en 0xC800 (el gancho de interrupcion del juego)
	push de			;c2de   ; el sector
	ld de,0c800h		;c2df   ; bufer de la BDOS = 0xC800
	ld c,01ah		;c2e2   ; BDOS 0x1A
	call 0f37dh		;c2e4
	pop de			;c2e7   ; DE = el sector
	ld hl,00100h		;c2e8   ; H = 1 sector, unidad 0
	ld c,02fh		;c2eb   ; BDOS 0x2F: leer
	call 0f37dh		;c2ed
	ret			;c2f0
carga_scc:		; si hay cartucho de sonido: lee 64 sectores desde DE y los deja en sus bancos 0-3, y lo pone como una MegaROM de Konami (bancos 0-3 en 0x4000-0xBFFF)
	ld a,(0d514h)		;c2f1   ; 0xFF: no hay cartucho
	inc a			;c2f4   ; 0xFF + 1 = 0
	ret z			;c2f5
	push de			;c2f6   ; el primer sector
	call bancos_0_1		;c2f7   ; el cartucho en la pagina 1, con los bancos 0 y 1
	ld de,08000h		;c2fa   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c2fd
	call 0f37dh		;c2ff
	pop de			;c302   ; DE = el sector
	push de			;c303   ; y guardado otra vez
	ld hl,02000h		;c304   ; 32 sectores (16 KB) desde DE
	ld c,02fh		;c307   ; BDOS 0x2F: leer
	call 0f37dh		;c309
	ld hl,08000h		;c30c   ; a 0x4000: los bancos 0 y 1 del cartucho
	ld de,04000h		;c30f
	ld bc,04000h		;c312
	ldir		;c315   ; copia (al cartucho)
	call bancos_2_3		;c317   ; ahora los bancos 2 y 3
	ld de,08000h		;c31a   ; bufer de la BDOS = 0x8000
	ld c,01ah		;c31d
	call 0f37dh		;c31f
	pop de			;c322   ; DE = el primer sector
	ld hl,00020h		;c323   ; los 32 sectores siguientes (DE + 0x20)
	add hl,de			;c326
	ex de,hl			;c327   ; a DE
	ld hl,02000h		;c328
	ld c,02fh		;c32b   ; BDOS 0x2F: leer
	call 0f37dh		;c32d
	ld hl,08000h		;c330   ; a los bancos 2 y 3
	ld de,04000h		;c333
	ld bc,04000h		;c336   ; 16 KB
	ldir		;c339   ; copia (al cartucho)
	ld e,020h		;c33b   ; 0xBFFE = 0x20
	ld hl,0bffeh		;c33d   ; 0xBFFE del cartucho
	call escribe_cartucho		;c340
	ld e,000h		;c343   ; 0x5000 = banco 0
	ld hl,05000h		;c345   ; 0x5000 del cartucho, con E = 0
	call escribe_cartucho		;c348
	ld hl,07000h		;c34b   ; 0x7000 = banco 1
	call escribe_cartucho		;c34e
	ld hl,09000h		;c351   ; 0x9000 = banco 2
	call escribe_cartucho		;c354
	ld hl,0b000h		;c357   ; 0xB000 = banco 3
escribe_cartucho:		; escribe E en HL del cartucho de sonido (WRSLT) y deja E + 1
	push de			;c35a
	ld a,(0d514h)		;c35b   ; la ranura del cartucho
	call 00014h		;c35e   ; BIOS WRSLT - Writes a value to an address in another slot | WRSLT: (HL) = E en esa ranura
	pop de			;c361
	inc e			;c362   ; E + 1 para el siguiente
	ret			;c363
bancos_2_3:		; el cartucho en la pagina 1 con los bancos 2 y 3 (A = 2)
	ld a,002h		;c364
	jr L_C369		;c366   ; los dos con el mismo codigo
bancos_0_1:		; el cartucho en la pagina 1 con los bancos 0 y 1 (A = 0)
	xor a			;c368   ; A = 0
L_C369:
	push af			;c369   ; el banco
	ld a,(0d514h)		;c36a   ; el cartucho en la pagina 1
	ld h,040h		;c36d   ; pagina 1
	call 00024h		;c36f   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld hl,0bffeh		;c372   ; 0xBFFE = 0x20 antes de cambiar de banco
	ld e,020h		;c375   ; 0x20
	ld a,(0d514h)		;c377   ; la ranura
	call 00014h		;c37a   ; BIOS WRSLT - Writes a value to an address in another slot | WRSLT
	pop af			;c37d   ; A = el banco
	ld (05000h),a		;c37e   ; 0x5000: el banco A en 0x4000-0x5FFF
	inc a			;c381   ; el siguiente
	ld (07000h),a		;c382   ; 0x7000: el banco A+1 en 0x6000-0x7FFF
	ld hl,0bffeh		;c385   ; 0xBFFE = 0x3F antes de escribir en los bancos
	ld e,03fh		;c388   ; 0x3F
	ld a,(0d514h)		;c38a   ; la ranura
	call 00014h		;c38d   ; BIOS WRSLT - Writes a value to an address in another slot | WRSLT
	ret			;c390

; ----------------------------------------------------------------------
; -----  El menu: maquina de estados (0xD500 estado, 0xD501 subestado)  -----
; ----------------------------------------------------------------------
paso_menu:		; un paso del menu por cuadro: cuenta el cuadro y salta por el estado
	ld hl,0d503h		;c391   ; 0xD503: cuadros desde que empezo
	inc (hl)			;c394   ; un cuadro mas
	ld bc,(0d500h)		;c395   ; C = estado, B = subestado
	ld a,c			;c399   ; A = el estado
	call salta_tabla		;c39a   ; por el estado: 0 portada, 1 "push space key", 2 prepara el menu, 3 el menu

; ----------------------------------------------------------------------
; DATOS tabla_estados: las rutinas de los 4 estados del menu, que salta_tabla
;   toma tras el `call` (0 portada 0xC3A5, 1 "push space key" 0xC3EC, 2
;   prepara el menu 0xC404, 3 el menu 0xC418)
;   0xc39d..0xc3a5  (8 bytes)
DATA_tabla_estados:
	defw 0c3a5h,0c3ech,0c404h,0c418h	; c39d  -> portada pulsa_espacio prepara_menu menu

; ======================================================================
; CODIGO 0xc3a5..0xc3a9  (4 bytes)
; ======================================================================


portada:		; estado 0, por el subestado: 0 pinta, 1 descubre el logotipo, 2 espera
	ld a,b			;c3a5   ; A = el subestado
	call salta_tabla		;c3a6   ; por el subestado

; ----------------------------------------------------------------------
; DATOS tabla_subestados_portada: las rutinas de los 3 subestados de la
;   portada (0xC3AF, 0xC3BA, 0xC3CD), tras el `call salta_tabla`
;   0xc3a9..0xc3af  (6 bytes)
DATA_tabla_subestados_portada:
	defw 0c3afh,0c3bah,0c3cdh	; c3a9  -> portada_pinta portada_descubre portada_espera

; ======================================================================
; CODIGO 0xc3af..0xc3e2  (51 bytes)
; ======================================================================


portada_pinta:		; subestado 0: VDP, pantalla en blanco y el logotipo sin colores
	call pon_vdp		;c3af   ; los registros del VDP
	call borra_pantalla		;c3b2   ; borra sprites y tabla de nombres
	call pinta_logotipo		;c3b5   ; el logotipo y sus nombres
	jr $+47		;c3b8   ; al subestado siguiente
portada_descubre:		; subestado 1: cada dos cuadros, una linea mas de color del logotipo; con espacio o disparo se salta al final
	ld a,(0d508h)		;c3ba   ; bits 4-5: espacio o disparo, recien pulsado
	and 030h		;c3bd   ; 0x30: bits 4 y 5
	jr nz,portada_acaba		;c3bf   ; pulsado: se acaba la portada
	ld a,(0d503h)		;c3c1   ; solo los cuadros impares
	rra			;c3c4   ; el bit 0 al acarreo
	ret nc			;c3c5   ; cuadro par: nada
	call descubre_linea		;c3c6   ; una linea mas de color
	ret nz			;c3c9   ; aun faltan lineas
	xor a			;c3ca   ; el logotipo esta entero: espera 256 cuadros
	jr $+25		;c3cb   ; 0xD504 = 0: 256 cuadros
portada_espera:		; subestado 2: espera 0xD504 cuadros o espacio o disparo
	ld a,(0d508h)		;c3cd
	and 030h		;c3d0   ; bits 4 y 5
	jr nz,portada_acaba		;c3d2   ; pulsado: se acaba
	ld hl,0d504h		;c3d4   ; la cuenta
	dec (hl)			;c3d7   ; una menos
	ret nz			;c3d8   ; aun no
portada_acaba:		; los graficos del menu (modulo de 0xA000), la fuente, y al estado 1
	call 0a000h		;c3d9   ; el modulo de graficos (sectores 0x20-0x2F)
	call pinta_fuente		;c3dc   ; la fuente
	jp estado_mas		;c3df   ; al estado 1

; ----------------------------------------------------------------------
; DATOS ld_a_20: un `ld a,0x20` suelto: ni el trazado ni la ejecucion (menu
;   con teclas y las cargas) pasan por aqui, y nada lo apunta
;   0xc3e2..0xc3e4  (2 bytes)
DATA_ld_a_20:
	defb 03eh,020h	; c3e2

; ======================================================================
; CODIGO 0xc3e4..0xc451  (109 bytes)
; ======================================================================


pon_cuenta:		; 0xD504 = A y al subestado siguiente
	ld (0d504h),a		;c3e4   ; la cuenta
subestado_mas:		; al subestado siguiente
	ld hl,0d501h		;c3e7   ; el subestado
	inc (hl)			;c3ea   ; mas uno
	ret			;c3eb
pulsa_espacio:		; estado 1: "push space key" parpadeando (32 cuadros si, 32 no); espacio o disparo pasa al estado siguiente
	ld de,0c7d4h		;c3ec   ; el texto, en 0xC7D4
	ld a,(0d503h)		;c3ef   ; bit 5 del cuadro: se ve o no
	bit 5,a		;c3f2   ; Z si toca borrar
	push af			;c3f4
	call nz,texto		;c3f5   ; se escribe
	pop af			;c3f8   ; el Z de antes
	call z,borra_texto		;c3f9   ; se borra
	ld a,(0d508h)		;c3fc   ; espacio o disparo
	and 030h		;c3ff   ; bits 4 y 5
	ret z			;c401   ; nada pulsado
	jr estado_mas		;c402   ; al estado 2
prepara_menu:		; estado 2: borra, pinta la lista de juegos y el cursor
	call borra_pantalla		;c404   ; borra sprites y nombres
	call pinta_menu		;c407   ; pinta el menu
	ld a,020h		;c40a   ; 32 cuadros
	ld (0d504h),a		;c40c   ; 0xD504
estado_mas:		; al estado siguiente, subestado 0
	ld hl,0d500h		;c40f
	inc (hl)			;c412   ; estado + 1
	xor a			;c413
	ld (0d501h),a		;c414   ; subestado 0
	ret			;c417
menu:		; estado 3
	jp menu_paso		;c418   ; el menu, por su paso
esconde_sprites:		; los 128 bytes de atributos de sprite (0x3B00) a 0xC3: los 32 fuera de la pantalla
	ld hl,03b00h		;c41b   ; la tabla de atributos de sprite
	ld bc,00080h		;c41e   ; 128 bytes (32 sprites x 4)
	ld a,0c3h		;c421   ; Y = 0xC3: por debajo de la pantalla
	call 00056h		;c423   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	xor a			;c426   ; A = 0
	ret			;c427
lee_tabla:		; HL = la palabra A de la tabla HL
	add a,a			;c428   ; 2 bytes por entrada
	add a,l			;c429   ; + L
	ld l,a			;c42a
	jr nc,L_C42E		;c42b   ; sin acarreo
	inc h			;c42d   ; con acarreo, H + 1
L_C42E:
	ld a,(hl)			;c42e   ; la palabra: el byte bajo...
	inc hl			;c42f
	ld h,(hl)			;c430   ; ...y el alto
	ld l,a			;c431
	ret			;c432
lee_byte:		; A = el byte A de la tabla HL
	call suma_hl		;c433   ; HL + A
	ld a,(hl)			;c436   ; A = el byte
	ret			;c437
borra_pantalla:		; sprites fuera y la tabla de nombres (0x3800, 0x300 bytes) a cero
	call esconde_sprites		;c438
	ld hl,03800h		;c43b   ; la tabla de nombres
	ld bc,00300h		;c43e   ; 0x300 bytes (32 x 24)
	xor a			;c441   ; a cero
	jp 00056h		;c442   ; BIOS FILVRM - Fills VRAM with value | FILVRM y vuelve
vram_escribe:		; SETWRT en HL, y C' = el puerto de datos del VDP (de 0x0007)
	ex af,af'			;c445
	call 00053h		;c446   ; BIOS SETWRT - Enables VDP to write | SETWRT: la VRAM a escribir desde HL
	exx			;c449
	ld a,(00007h)		;c44a   ; el puerto de datos del VDP, el de la BIOS (0x0007)
	ld c,a			;c44d   ; en C'
	exx			;c44e
	ex af,af'			;c44f
	ret			;c450

; ----------------------------------------------------------------------
; DATOS rutinas_vram_sueltas: tres rutinas de VRAM (SETRD y puerto de lectura;
;   LDIRVM con DE y HL cambiados; ese LDIRVM en los tres tercios): ni el
;   trazado ni la ejecucion pasan por aqui, y nada las apunta
;   0xc451..0xc472  (33 bytes)
DATA_rutinas_vram_sueltas:
	defb 0cdh,050h,000h,0d9h,03ah,006h,000h,04fh,0d9h,0c9h,0ebh,0c3h,05ch,000h,0d9h,006h	; c451  .P..:..O....\...
	defb 003h,0d9h,0c5h,0d5h,0cdh,05bh,0c4h,011h,000h,008h,019h,0d1h,0c1h,0d9h,010h,0f1h	; c461  .....[..........
	defb 0c9h	; c471

; ======================================================================
; CODIGO 0xc472..0xc4d9  (103 bytes)
; ======================================================================


rellena_3:		; FILVRM tres veces, en HL, HL + 0x800 y HL + 0x1000 (los tres tercios de la pantalla)
	ld d,003h		;c472   ; tres tercios
L_C474:
	push bc			;c474
	push de			;c475
	call 00056h		;c476   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	ld de,00800h		;c479   ; el tercio siguiente: + 0x800
	add hl,de			;c47c
	pop de			;c47d
	pop bc			;c47e
	dec d			;c47f   ; uno menos
	jr nz,L_C474		;c480
	ret			;c482
rle_3:		; descomprime DE (rle_vram) tres veces, en HL, HL + 0x800 y HL + 0x1000
	ld b,003h		;c483   ; tres tercios
L_C485:
	push bc			;c485
	push de			;c486
	call rle_vram		;c487   ; descomprime DE en HL
	ld de,00800h		;c48a   ; el tercio siguiente: + 0x800
	add hl,de			;c48d
	pop de			;c48e   ; DE otra vez al principio de los datos
	pop bc			;c48f
	djnz L_C485		;c490   ; uno menos
	ret			;c492
texto:		; escribe en VRAM la lista de textos DE (palabra = direccion, bytes, 0xFE otra direccion, 0xFF fin)
	ld c,0ffh		;c493   ; C = 0xFF: el texto se ve
texto_dir:		; la direccion VRAM de la palabra DE
	ex de,hl			;c495
	ld e,(hl)			;c496   ; la direccion VRAM (palabra en DE)
	inc hl			;c497
	ld d,(hl)			;c498
	ex de,hl			;c499
	inc de			;c49a   ; DE = el primer byte del texto
texto_byte:		; cada byte AND C a la VRAM (C = 0xFF se ve, C = 0 se borra)
	ld a,(de)			;c49b   ; el byte
	inc de			;c49c
	ld b,a			;c49d
	inc b			;c49e   ; 0xFF: fin
	ret z			;c49f
	inc b			;c4a0   ; 0xFE: otra direccion
	jr z,texto_dir		;c4a1
	and c			;c4a3   ; AND C: el byte o cero
	call 0004dh		;c4a4   ; BIOS WRTVRM - Writes data in VRAM | a la VRAM
	inc hl			;c4a7   ; la posicion siguiente
	jr texto_byte		;c4a8
borra_texto:		; la lista de textos DE, escrita a cero
	ld c,000h		;c4aa   ; C = 0: el texto se borra
	jr texto_dir		;c4ac
rle_vram_dir:		; rle_vram con la direccion VRAM delante, en la palabra DE
	ex de,hl			;c4ae
	ld e,(hl)			;c4af   ; la direccion VRAM, palabra en DE
	inc hl			;c4b0
	ld d,(hl)			;c4b1
	ex de,hl			;c4b2
	inc de			;c4b3   ; DE = el primer byte comprimido
rle_vram:		; descomprime DE a la VRAM (HL): n = 1-0x7F repite el byte siguiente n veces; 0x81-0xFF copia n - 0x80 bytes; 0x80 cambia de direccion (palabra detras); 0 fin
	call vram_escribe		;c4b4   ; SETWRT en HL; C' el puerto
L_C4B7:
	ld a,(de)			;c4b7   ; 0: fin
	and a			;c4b8
	ret z			;c4b9   ; 0: fin
	inc de			;c4ba
	ld b,a			;c4bb   ; B = el byte entero
	and 07fh		;c4bc   ; bit 7 a cero: repeticion
	cp b			;c4be   ; igual que antes: bit 7 a cero
	jr z,rle_repite		;c4bf
	and a			;c4c1   ; 0x80: direccion nueva
	jr z,rle_vram_dir		;c4c2
	ld b,a			;c4c4   ; B = n - 0x80, los bytes a copiar
rle_copia:		; n bytes tal cual
	ld a,(de)			;c4c5   ; el byte siguiente
	inc de			;c4c6
	exx			;c4c7
	out (c),a		;c4c8   ; a la VRAM (C' = el puerto)
	exx			;c4ca
	djnz rle_copia		;c4cb   ; n veces
	jr L_C4B7		;c4cd   ; al byte de control siguiente
rle_repite:		; el byte siguiente, n veces
	ld a,(de)			;c4cf   ; el byte a repetir
	inc de			;c4d0
L_C4D1:
	exx			;c4d1
	out (c),a		;c4d2   ; a la VRAM
	exx			;c4d4
	djnz L_C4D1		;c4d5   ; n veces
	jr L_C4B7		;c4d7   ; al byte de control siguiente

; ----------------------------------------------------------------------
; DATOS espejo_suelto: dos rutinas que copian patrones dandoles la vuelta (bit
;   0 por bit 7): ni el trazado ni la ejecucion pasan por aqui, y nada las
;   apunta
;   0xc4d9..0xc50c  (51 bytes)
DATA_espejo_suelto:
	defb 0cdh,0e5h,0c4h,03eh,020h,0cdh,0a4h,0c1h,00dh,020h,0f5h,0c9h,0d5h,006h,010h,0cdh	; c4d9  ...> .... ......
	defb 04ah,000h,0cdh,001h,0c5h,0ebh,0cdh,04dh,000h,0ebh,01ch,023h,010h,0f1h,07bh,0d6h	; c4e9  J......M...#..{.
	defb 020h,05fh,0cbh,063h,028h,0e7h,0d1h,0c9h,0c5h,04fh,006h,008h,0cbh,019h,017h,010h	; c4f9   _.c(....O......
	defb 0fbh,0c1h,0c9h	; c509

; ======================================================================
; CODIGO 0xc50c..0xc531  (37 bytes)
; ======================================================================


inicio_vdp_psg:		; mezclador del PSG (0xB8), sonido 0xD5 (callar), VRAM a cero y los registros del VDP
	ld a,0b8h		;c50c   ; registro 7 del PSG = 0xB8: tonos de los canales A, B y C, sin ruido
	call pon_mezclador		;c50e
	ld a,0d5h		;c511   ; sonido 0xD5: todo callado
	call suena		;c513
	ld hl,00000h		;c516   ; los 16 KB de VRAM a cero
	ld bc,04000h		;c519   ; 16 KB
	xor a			;c51c   ; a cero
	call 00056h		;c51d   ; BIOS FILVRM - Fills VRAM with value | FILVRM
pon_vdp:		; los registros 0-7 del VDP desde 0xC531
	ld hl,0c531h		;c520   ; los valores de los registros
	ld d,008h		;c523   ; 8 registros
	ld c,000h		;c525   ; desde el 0
L_C527:
	ld b,(hl)			;c527   ; B = el valor
	call 00047h		;c528   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP: registro C = B
	inc hl			;c52b
	inc c			;c52c   ; registro siguiente
	dec d			;c52d   ; uno menos
	jr nz,L_C527		;c52e
	ret			;c530

; ----------------------------------------------------------------------
; DATOS registros_vdp: 0x02 0xE2 0x0E 0x7F 0x07 0x76 0x03 (0xEF: el 7 lo pone
;   pon_borde): SCREEN 2, sprites 16x16; nombres en 0x3800, colores en 0x0000,
;   patrones en 0x2000, atributos de sprite en 0x3B00, patrones de sprite en
;   0x1800
;   0xc531..0xc539  (8 bytes)
DATA_registros_vdp:
	defb 002h,0e2h,00eh,07fh,007h,076h,003h,0efh	; c531  .....v..

; ======================================================================
; CODIGO 0xc539..0xc69f  (358 bytes)
; ======================================================================


pon_borde:		; registro 7 del VDP = B
	ld c,007h		;c539   ; registro 7: color del borde y del texto
	jp 00047h		;c53b   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP
lee_controles:		; mando y teclado a 0xD509 (ahora) y 0xD508 (recien pulsado); las teclas de funcion a 0xD511 y 0xD510
	call lee_mando		;c53e   ; A = mando y teclado
	call guarda_controles		;c541   ; a 0xD509/0xD508
	call lee_funciones		;c544   ; A = las teclas de funcion
	ld hl,0d511h		;c547   ; a 0xD511/0xD510
	jr guarda_pulsado		;c54a
guarda_controles:		; 0xD509 = A; 0xD508 = lo que esta en A y no estaba antes
	ld hl,0d509h		;c54c
guarda_pulsado:		; (HL) = A, (HL-1) = lo recien pulsado
	ld c,(hl)			;c54f   ; C = lo de antes
	ld (hl),a			;c550   ; lo de ahora
	xor c			;c551   ; lo que cambio...
	and (hl)			;c552   ; ...y esta pulsado ahora
	dec hl			;c553
	ld (hl),a			;c554   ; a la casilla de antes (HL - 1)
	ret			;c555
lee_mando:		; A = mando 1 (RDPSG 14) OR teclado (filas 4 y 8): bit 0 arriba, 1 abajo, 2 izquierda, 3 derecha, 4 espacio o disparo A, 5 disparo B o la M
	ld e,08fh		;c556   ; registro 15 del PSG = 0x8F: lee el puerto del mando 1
	ld a,00fh		;c558   ; registro 15
	call 00093h		;c55a   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,00eh		;c55d   ; registro 14: el mando, bits a 0 los pulsados
	di			;c55f   ; sin interrupciones mientras se lee
	call 00096h		;c560   ; BIOS RDPSG - Reads value from PSG-register | RDPSG: el mando
	ei			;c563
	cpl			;c564   ; a 1 los pulsados, 6 bits
	and 03fh		;c565
	push af			;c567   ; guarda el mando
	ld a,004h		;c568   ; fila 4 del teclado
	call 00141h		;c56a   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	cpl			;c56d   ; a 1 las pulsadas
	rlca			;c56e   ; el bit 2 (M) al bit 5
	rlca			;c56f
	rlca			;c570
	and 020h		;c571   ; solo ese bit
	ld e,a			;c573
	ld a,008h		;c574   ; fila 8: cursores y espacio
	call 00141h		;c576   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	cpl			;c579   ; a 1 las pulsadas
	rrca			;c57a   ; dos a la derecha: espacio al bit 6, izquierda al 2, arriba al 3, abajo al 4, derecha al 5
	rrca			;c57b
	ld b,a			;c57c
	and 004h		;c57d   ; la izquierda, bit 2
	or e			;c57f   ; con la M
	ld c,a			;c580
	ld a,b			;c581
	rrca			;c582   ; dos mas: arriba al 1, abajo al 2, derecha al 3, espacio al 4
	rrca			;c583
	ld b,a			;c584
	and 018h		;c585   ; derecha (bit 3) y espacio (bit 4)
	or c			;c587
	ld c,a			;c588
	ld a,b			;c589
	rrca			;c58a   ; uno mas: arriba al bit 0, abajo al 1
	and 003h		;c58b   ; arriba y abajo
	or c			;c58d
	pop bc			;c58e   ; B = el mando
	or b			;c58f   ; mando OR teclado
	ret			;c590
lee_funciones:		; A = teclas de las filas 6 y 7 (F1-F5 y las de al lado), a 1 las pulsadas
	ld a,006h		;c591   ; fila 6
	call 00141h		;c593   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	cpl			;c596   ; a 1 las pulsadas
	and 0e0h		;c597   ; los bits 5-7 (F1, F2, F3)
	ld e,a			;c599
	ld a,007h		;c59a   ; fila 7
	call 00141h		;c59c   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	cpl			;c59f   ; a 1 las pulsadas
	and 003h		;c5a0   ; bits 0-1 (F4, F5)
	or e			;c5a2   ; juntas
	rlca			;c5a3   ; a los bits 0-4
	rlca			;c5a4
	rlca			;c5a5
	and 01fh		;c5a6
	ret			;c5a8

; ----------------------------------------------------------------------
; -----  El cartucho de sonido con RAM  -----
; ----------------------------------------------------------------------
busca_scc:		; recorre las 4 ranuras (y sus 4 subranuras si estan expandidas) buscando un cartucho de sonido con RAM; deja la ranura en 0xD514, o 0xFF
	ld bc,00400h		;c5a9   ; 4 ranuras (B), desde la 0 (C)
	ld hl,0fcc1h		;c5ac   ; EXPTBL: bit 7, ranura expandida
L_C5AF:
	push bc			;c5af   ; guarda cuenta y puntero
	push hl			;c5b0
	ld a,(hl)			;c5b1   ; EXPTBL de la ranura C
	bit 7,a		;c5b2
	jr nz,L_C5BC		;c5b4   ; expandida: las 4 subranuras
	ld a,c			;c5b6   ; sin expandir: la ranura C
	call prueba_ranura		;c5b7   ; la prueba
	jr L_C5BF		;c5ba
L_C5BC:
	call prueba_subranuras		;c5bc
L_C5BF:
	pop hl			;c5bf
	pop bc			;c5c0
	ret c			;c5c1   ; encontrado (acarreo)
	inc hl			;c5c2   ; la entrada de EXPTBL siguiente
	inc c			;c5c3   ; la ranura siguiente
	djnz L_C5AF		;c5c4   ; las 4
	ld a,0ffh		;c5c6   ; en ninguna: 0xFF
	ld (0d514h),a		;c5c8   ; 0xD514 = 0xFF: no hay cartucho
	ret			;c5cb
prueba_subranuras:		; las 4 subranuras de la ranura C
	and 080h		;c5cc   ; el bit 7 (expandida)...
	or c			;c5ce   ; ...y la ranura: subranura 0
	ld b,004h		;c5cf   ; 4 subranuras
L_C5D1:
	push bc			;c5d1
	call prueba_ranura		;c5d2   ; la prueba
	pop bc			;c5d5
	ret c			;c5d6   ; encontrado
	add a,004h		;c5d7   ; la subranura siguiente (bits 2-3)
	djnz L_C5D1		;c5d9
	ret			;c5db
prueba_ranura:		; prueba la ranura A; vuelve con acarreo si tiene el cartucho, y la pagina 2 otra vez con la RAM
	ld (0d514h),a		;c5dc   ; la ranura que se prueba
	call prueba_ram		;c5df   ; la prueba (acarreo: si)
	push af			;c5e2   ; guarda el acarreo
	ld a,(0f342h)		;c5e3   ; la RAM otra vez en la pagina 2 (0xF342)
	ld h,080h		;c5e6   ; pagina 2
	call 00024h		;c5e8   ; BIOS ENASLT - Switches to specified slot and page definitively | ENASLT
	pop af			;c5eb
	jr nc,L_C5F3		;c5ec   ; sin acarreo: no esta
	ld a,(0d514h)		;c5ee   ; A = la ranura...
	scf			;c5f1   ; ...y acarreo: encontrado
	ret			;c5f2
L_C5F3:
	ld a,(0d514h)		;c5f3   ; A = la ranura...
	and a			;c5f6   ; ...sin acarreo
	ret			;c5f7
prueba_ram:		; la ranura A en la pagina 2, escribe sus 8 bancos y los relee
	ld h,080h		;c5f8   ; pagina 2
	call 00024h		;c5fa   ; BIOS ENASLT - Switches to specified slot and page definitively | ENASLT: la ranura A en 0x8000
	call escribe_bancos		;c5fd   ; escribe los 8 bancos
	call relee_bancos		;c600   ; y los relee
	ret			;c603
relee_bancos:		; 0xBFFE = 0x20 y, banco a banco (0-7 en 0x9000), mira que 0x9000-0x9003 tengan su numero; sin acarreo al primero que falle
	ld a,020h		;c604   ; 0x20
	ld (0bffeh),a		;c606   ; en 0xBFFE
	ld c,000h		;c609   ; banco 0
	ld b,008h		;c60b   ; 8 bancos
L_C60D:
	ld a,c			;c60d   ; el banco C...
	ld (09000h),a		;c60e   ; ...en 0x8000-0x9FFF
	call mira_banco		;c611   ; tiene su numero?
	ret nc			;c614   ; no: sin acarreo
	inc c			;c615   ; el siguiente
	djnz L_C60D		;c616
	scf			;c618   ; los 8: acarreo
	ret			;c619
mira_banco:		; 0x9000-0x9001 y 0x9002-0x9003 iguales al banco C: acarreo
	ld hl,(09000h)		;c61a   ; las dos primeras palabras
	call mira_palabra		;c61d   ; la primera
	ret nc			;c620   ; no
	ld hl,(09002h)		;c621   ; la segunda
mira_palabra:		; L = H = C: acarreo
	ld a,l			;c624   ; el byte bajo...
	cp h			;c625   ; ...igual que el alto
	jr nz,L_C62D		;c626
	cp c			;c628   ; y que el banco
	jr nz,L_C62D		;c629
	scf			;c62b   ; si: acarreo
	ret			;c62c
L_C62D:
	and a			;c62d   ; no: sin acarreo
	ret			;c62e
escribe_bancos:		; en los 8 bancos (0-7 en 0x9000), su numero en 0x9000-0x9003
	ld c,000h		;c62f   ; banco 0
	ld b,008h		;c631   ; 8 bancos
L_C633:
	push bc			;c633
	call elige_banco		;c634   ; el banco C en 0x8000, escribible
	ld l,c			;c637   ; HL = el banco, dos veces
	ld h,c			;c638
	ld (09000h),hl		;c639   ; 0x9000-0x9001
	ld (09002h),hl		;c63c   ; 0x9002-0x9003
	pop bc			;c63f
	inc c			;c640   ; el siguiente
	djnz L_C633		;c641
	ld a,020h		;c643   ; al acabar, 0xBFFE = 0x20
	ld (0bffeh),a		;c645
	ret			;c648
elige_banco:		; 0xBFFE = 0x20, 0x9000 = banco C, 0xBFFE = 0x3F
	ld a,020h		;c649
	ld (0bffeh),a		;c64b   ; en 0xBFFE
	ld a,c			;c64e
	ld (09000h),a		;c64f   ; en 0x9000: el banco C en 0x8000-0x9FFF
	ld a,03fh		;c652
	ld (0bffeh),a		;c654   ; en 0xBFFE
	ret			;c657

; ----------------------------------------------------------------------
; -----  El menu de los juegos  -----
; ----------------------------------------------------------------------
pinta_menu:		; borra; la lista de juegos (patrones de 0xB537, colores de 0xB8D3 y nombres de 0xB98C, del modulo de graficos); el cursor (3 sprites) en el primer juego
	call borra_pantalla		;c658
	ld hl,0d680h		;c65b   ; los 32 sprites fuera (Y = 0xE0)
	ld b,080h		;c65e   ; 128 bytes: 32 sprites
L_C660:
	ld (hl),0e0h		;c660   ; Y = 0xE0: fuera de la pantalla
	inc hl			;c662
	djnz L_C660		;c663   ; los 128
	ld hl,02008h		;c665   ; patrones a partir del 1 (0x2008)
	ld de,0b537h		;c668   ; los patrones comprimidos (modulo de graficos)
	call rle_3		;c66b   ; en los tres tercios
	ld hl,00008h		;c66e   ; colores a partir del 1 (0x0008)
	ld de,0b8d3h		;c671   ; los colores comprimidos
	call rle_3		;c674   ; en los tres tercios
	ld de,03800h		;c677   ; la tabla de nombres entera
	ld hl,0b98ch		;c67a   ; la tabla de nombres del menu (modulo de graficos)
	ld bc,00300h		;c67d   ; 0x300 bytes
	call 0005ch		;c680   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	xor a			;c683   ; el juego 0
	ld (0d540h),a		;c684   ; 0xD540 = 0: el primer juego
	ld hl,0c69fh		;c687   ; los 3 sprites del cursor
	ld de,0d680h		;c68a   ; a los 3 primeros sprites
	ld bc,0000ch		;c68d   ; 12 bytes
	ldir		;c690
	ld de,01800h		;c692   ; sus patrones de sprite, 3 de 16x16 (0x60 bytes)
	ld hl,0c6abh		;c695   ; a la tabla de patrones de sprite
	ld bc,00060h		;c698   ; 0x60 bytes
	call 0005ch		;c69b   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ret			;c69e

; ----------------------------------------------------------------------
; DATOS sprites_cursor: los 3 sprites del cursor: Y 0x30, X 0x26, patrones 0,
;   4 y 8, colores 7, 5 y 4
;   0xc69f..0xc6ab  (12 bytes)
DATA_sprites_cursor:
	defb 030h,026h,000h,007h,030h,026h,004h,005h,030h,026h,008h,004h	; c69f  0&..0&..0&..

; ----------------------------------------------------------------------
; DATOS patrones_cursor: los patrones de sprite del cursor (3 de 16x16)
;   0xc6ab..0xc70b  (96 bytes)
DATA_patrones_cursor:
	defb 000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c6ab  ................
	defb 000h,000h,000h,000h,000h,0c0h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c6bb  ................
	defb 000h,000h,000h,000h,000h,000h,001h,01fh,000h,000h,000h,000h,000h,000h,000h,000h	; c6cb  ................
	defb 000h,000h,000h,000h,000h,000h,0f0h,0fch,000h,000h,000h,000h,000h,000h,000h,000h	; c6db  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,01fh,001h,001h,001h,000h,000h,000h,000h	; c6eb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0fch,0f0h,0c0h,000h,000h,000h,000h,000h	; c6fb  ................

; ======================================================================
; CODIGO 0xc70b..0xc711  (6 bytes)
; ======================================================================


menu_paso:		; estado 3, por 0xD541: 0 elige, 1 espera, 2 carga
	ld a,(0d541h)		;c70b   ; el paso del menu
	call salta_tabla		;c70e   ; por el paso

; ----------------------------------------------------------------------
; DATOS tabla_menu: menu_elige, menu_espera, menu_carga
;   0xc711..0xc717  (6 bytes)
DATA_tabla_menu:
	defb 017h,0c7h,043h,0c7h,04fh,0c7h	; c711

; ======================================================================
; CODIGO 0xc717..0xc75a  (67 bytes)
; ======================================================================


menu_elige:		; arriba y abajo mueven el cursor; con espacio o disparo, otra vez la proteccion: si no la pasa, pantalla apagada; si la pasa, musica 2 y a esperar 64 cuadros
	call mueve_cursor		;c717   ; arriba y abajo
	call sprites_a_vram		;c71a   ; los sprites a la VRAM
	ld a,(0d508h)		;c71d   ; espacio o disparo
	and 030h		;c720   ; bits 4 y 5
	ret z			;c722   ; nada pulsado
	call proteccion		;c723   ; la proteccion otra vez
	ld a,(0d550h)		;c726   ; 0xD550: la proteccion
	and a			;c729   ; cero: no se paso
	jr nz,elegido		;c72a   ; la pasa
	ld c,001h		;c72c   ; no: registro 1 del VDP = 0, pantalla apagada (y el menu se queda ahi)
	ld b,000h		;c72e   ; valor 0
	call 00047h		;c730   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP
	ret			;c733
elegido:		; sonido 2 y 64 cuadros de espera
	ld a,002h		;c734   ; sonido 2: el juego elegido
	call suena		;c736
	ld a,040h		;c739   ; 64 cuadros
	ld (0d504h),a		;c73b   ; a 0xD504
menu_mas:		; al paso siguiente del menu
	ld hl,0d541h		;c73e
	inc (hl)			;c741   ; paso + 1
	ret			;c742
menu_espera:		; 64 cuadros y sonido 0xD5 (callar)
	ld hl,0d504h		;c743   ; la cuenta
	dec (hl)			;c746   ; una menos
	ret nz			;c747   ; aun no
	ld a,0d5h		;c748   ; 0xD5: callar
	call suena		;c74a
	jr menu_mas		;c74d   ; al paso siguiente
menu_carga:		; H.KEYI otra vez con ret y a la carga del juego 0xD540
	ld a,0c9h		;c74f   ; 0xC9 = ret
	ld (0fd9ah),a		;c751   ; H.KEYI: se acaba el menu por interrupciones
	ld a,(0d540h)		;c754   ; el juego elegido
	call salta_tabla		;c757   ; a su carga

; ----------------------------------------------------------------------
; DATOS tabla_juegos: la carga de cada juego: Boxing, Tennis, Billiards, Hyper
;   Olympic 1, Hyper Sports 2
;   0xc75a..0xc764  (10 bytes)
DATA_tabla_juegos:
	defb 0c1h,0c1h,006h,0c2h,033h,0c2h,06ch,0c2h,099h,0c2h	; c75a  ....3.l...

; ======================================================================
; CODIGO 0xc764..0xc79a  (54 bytes)
; ======================================================================


mueve_cursor:		; arriba: juego anterior (del 0 pasa al 4); abajo: siguiente (del 4 vuelve al 0); pone la Y del cursor y suena el 1
	ld hl,0d540h		;c764   ; el juego elegido
	ld a,(0d508h)		;c767   ; bit 0 arriba, bit 1 abajo
	rra			;c76a   ; bit 0 (arriba) al acarreo
	jr c,L_C771		;c76b   ; arriba
	rra			;c76d   ; bit 1 (abajo)
	jr c,L_C77D		;c76e   ; abajo
	ret			;c770   ; ni uno ni otro
L_C771:
	ld a,(hl)			;c771   ; el juego
	dec a			;c772   ; el anterior
	cp 004h		;c773   ; del 0 sale 0xFF, que no es menor que 4: al 4, el ultimo
	jr c,L_C779		;c775   ; 0-3: vale
	ld a,004h		;c777   ; si no, el 4
L_C779:
	ld (hl),a			;c779   ; guardado
	jp pon_cursor		;c77a   ; pon el cursor
L_C77D:
	ld a,(hl)			;c77d   ; el juego
	inc a			;c77e   ; el siguiente
	cp 005h		;c77f   ; 5 juegos
	jr c,L_C784		;c781   ; 0-4: vale
	xor a			;c783   ; si no, el 0
L_C784:
	ld (hl),a			;c784   ; guardado
pon_cursor:		; la Y del cursor (0xC79A) en los 3 sprites y sonido 1
	ld hl,0c79ah		;c785   ; la Y de cada juego
	call lee_byte		;c788   ; A = la del juego A
	ld (0d680h),a		;c78b   ; la Y del sprite 0...
	ld (0d684h),a		;c78e   ; ...del 1...
	ld (0d688h),a		;c791   ; ...y del 2
	ld a,001h		;c794   ; sonido 1: el cursor
	call suena		;c796
	ret			;c799

; ----------------------------------------------------------------------
; DATOS y_cursor: la Y del cursor en cada juego: 0x30 0x48 0x60 0x78 0x90
;   0xc79a..0xc79f  (5 bytes)
DATA_y_cursor:
	defb 030h,048h,060h,078h,090h	; c79a

; ======================================================================
; CODIGO 0xc79f..0xc7c9  (42 bytes)
; ======================================================================


sprites_a_vram:		; los 32 sprites de 0xD680 a la tabla de atributos (0x3B00), empezando cada cuadro 7 mas alla (0xD507): si coinciden mas de 4 en una linea, parpadean en vez de desaparecer
	ld hl,03b00h		;c79f   ; la tabla de atributos de sprite
	call vram_escribe		;c7a2   ; SETWRT; C' el puerto
	exx			;c7a5
	ld hl,0d507h		;c7a6   ; 0xD507: por que sprite se empieza
	ld a,(hl)			;c7a9
	add a,01ch		;c7aa   ; 7 sprites mas alla (7 x 4 bytes)...
	and 07ch		;c7ac   ; ...de los 32
	ld (hl),a			;c7ae
	ld e,a			;c7af   ; E = el desplazamiento del sprite
	ld d,020h		;c7b0   ; 32 sprites
L_C7B2:
	ld a,e			;c7b2
	ld hl,0d680h		;c7b3   ; la copia de los atributos en RAM
	add a,l			;c7b6   ; + el desplazamiento
	ld l,a			;c7b7
	ld b,004h		;c7b8   ; 4 bytes: Y, X, patron, color
L_C7BA:
	outi		;c7ba   ; al VDP
	jp nz,L_C7BA		;c7bc   ; los 4
	ld a,e			;c7bf
	add a,00ch		;c7c0   ; 3 sprites mas alla (3 x 4 bytes)...
	and 07ch		;c7c2   ; ...de los 32
	ld e,a			;c7c4
	dec d			;c7c5   ; uno menos
	jr nz,L_C7B2		;c7c6   ; los 32
	ret			;c7c8

; ----------------------------------------------------------------------
; DATOS sprites_seguidos: copia los 128 bytes de 0xD680 a la VRAM seguidos: ni
;   el trazado ni la ejecucion pasan por aqui, y nada lo apunta
;   0xc7c9..0xc7d4  (11 bytes)
DATA_sprites_seguidos:
	defb 021h,080h,0d6h,006h,080h,0edh,0a3h,0c2h,0ceh,0c7h,0c9h	; c7c9  !..........

; ----------------------------------------------------------------------
; DATOS texto_pulsa: "push space key" en 0x3A69 (fila 19, columna 9): las
;   letras de la fuente van de 0xE1 (a) en adelante
;   0xc7d4..0xc7e5  (17 bytes)
DATA_texto_pulsa:
	defb 069h,03ah,0f0h,0f5h,0f3h,0e8h,000h,0f3h,0f0h,0e1h,0e3h,0e5h,000h,0ebh,0e5h,0f9h	; c7d4  i:..............
	defb 0ffh	; c7e4

; ======================================================================
; CODIGO 0xc7e5..0xc86b  (134 bytes)
; ======================================================================


pinta_logotipo:		; los patrones del logotipo (0xC8A3 a 0x2A00), sus colores a cero (invisible) y sus nombres: 6 filas de 21 en 0x3907
	ld hl,00000h		;c7e5   ; 0xD50E y 0xD50F a cero: linea 0, fila 0
	ld (0d50eh),hl		;c7e8
	ld de,0c8a3h		;c7eb   ; los patrones del logotipo
	call rle_vram_dir		;c7ee   ; a la VRAM (direccion 0x2A00 delante)
	ld hl,00a00h		;c7f1   ; los colores de los caracteres 0x40 y siguientes del tercio 1...
	ld bc,003f0h		;c7f4   ; 0x3F0 bytes
	xor a			;c7f7   ; ...a cero: el logotipo no se ve
	call 00056h		;c7f8   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	ld hl,03907h		;c7fb   ; fila 8, columna 7 de la tabla de nombres
	ld a,040h		;c7fe   ; desde el caracter 0x40
	ld c,006h		;c800   ; 6 filas
	ld de,0000bh		;c802   ; 32 - 21 de una fila a la siguiente
L_C805:
	ld b,015h		;c805   ; 21 columnas
L_C807:
	call 0004dh		;c807   ; BIOS WRTVRM - Writes data in VRAM | a la VRAM
	inc hl			;c80a   ; la columna siguiente
	inc a			;c80b   ; el caracter siguiente
	djnz L_C807		;c80c   ; las 21
	add hl,de			;c80e   ; la fila siguiente
	dec c			;c80f   ; una menos
	jr nz,L_C805		;c810
	ret			;c812

; ----------------------------------------------------------------------
; -----  El logotipo, linea a linea  -----
; ----------------------------------------------------------------------
descubre_linea:		; una linea de pixeles mas del color del logotipo; Z cuando ya estan las 6 filas
	ld a,(0d50fh)		;c813   ; 0xD50F: la fila de caracteres (0-5)
	cp 006h		;c816   ; las 6 hechas...
	ld c,a			;c818
	ret z			;c819   ; ...Z: acabado
	ld a,(0d50eh)		;c81a   ; 0xD50E: la linea dentro de la fila (0-7)
	and 007h		;c81d   ; linea 0: fila nueva
	ld a,c			;c81f   ; A = la fila
	push af			;c820
	call z,colores_fila		;c821   ; al empezar fila: sus colores, a 0x8000
	pop af			;c824   ; A = la fila
	ld hl,0c877h		;c825   ; la direccion de color de la fila (0xC877)
	call lee_tabla		;c828   ; HL = la direccion de color de la fila
	ex de,hl			;c82b   ; a DE
	ld hl,0d50eh		;c82c
	ld a,(hl)			;c82f   ; la linea
	and 007h		;c830
	ld c,a			;c832   ; C = la linea
	cp 007h		;c833   ; la 7: la ultima de la fila
	jr nz,L_C839		;c835
	inc hl			;c837   ; la fila...
	inc (hl)			;c838   ; ...siguiente
L_C839:
	inc a			;c839   ; la linea siguiente...
	and 007h		;c83a   ; ...de 8
	ld (0d50eh),a		;c83c
	ld a,c			;c83f   ; DE = color de la fila + la linea
	call suma_de		;c840
	ld a,c			;c843   ; y HL = 0x8000 + la linea
	ld hl,08000h		;c844
	call suma_hl		;c847
	ex de,hl			;c84a   ; HL = la VRAM, DE = los colores
	ld b,015h		;c84b   ; 21 caracteres
L_C84D:
	ld a,(de)			;c84d   ; el color de esa linea del caracter
	call 0004dh		;c84e   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	ld a,008h		;c851   ; el caracter siguiente en VRAM (8 bytes)
	call suma_de		;c853
	ld a,008h		;c856   ; y en los colores leidos
	call suma_hl		;c858
	djnz L_C84D		;c85b   ; los 21
	inc b			;c85d   ; B = 1: NZ, aun no se acabo
	ret			;c85e
colores_fila:		; descomprime los colores de la fila A (tabla 0xC86B) en 0x8000
	ld hl,0c86bh		;c85f
	call lee_tabla		;c862   ; HL = los colores de la fila A
	ld de,08000h		;c865   ; a 0x8000
	jp rle_ram		;c868   ; descomprime

; ----------------------------------------------------------------------
; DATOS tabla_colores: los colores de cada una de las 6 filas del logotipo,
;   comprimidos (rle_ram)
;   0xc86b..0xc877  (12 bytes)
DATA_tabla_colores:
	defb 022h,0cah,027h,0cah,02ch,0cah,033h,0cah,03ah,0cah,03fh,0cah	; c86b  ".'.,.3.:.?.

; ----------------------------------------------------------------------
; DATOS tabla_filas: la direccion de color de cada fila: 0x0A00, 0x0AA8,
;   0x0B50, 0x0BF8, 0x0CA0, 0x0D48
;   0xc877..0xc883  (12 bytes)
DATA_tabla_filas:
	defb 000h,00ah,0a8h,00ah,050h,00bh,0f8h,00bh,0a0h,00ch,048h,00dh	; c877  ....P.....H.

; ======================================================================
; CODIGO 0xc883..0xc8a3  (32 bytes)
; ======================================================================


rle_ram_dir:		; cambia de destino: la palabra en HL
	ld e,(hl)			;c883   ; el destino nuevo, la palabra en HL
	inc hl			;c884
	ld d,(hl)			;c885
	inc hl			;c886
rle_ram:		; como rle_vram, pero a la RAM (DE)
	ld a,(hl)			;c887   ; el byte de control
	and a			;c888
	ret z			;c889   ; 0: fin
	inc hl			;c88a
	ld b,a			;c88b   ; B = el byte entero
	and 07fh		;c88c   ; sin el bit 7
	cp b			;c88e   ; igual: bit 7 a cero, repeticion
	jr z,rle_ram_repite		;c88f
	and a			;c891   ; 0x80: destino nuevo
	jr z,rle_ram_dir		;c892
	ld c,a			;c894   ; BC = n - 0x80
	ld b,000h		;c895
	ldir		;c897   ; copia los n bytes
	jr rle_ram		;c899   ; al byte de control siguiente
rle_ram_repite:		; el byte siguiente, n veces
	ld a,(hl)			;c89b   ; el byte a repetir
	inc hl			;c89c
L_C89D:
	ld (de),a			;c89d   ; n veces
	inc de			;c89e
	djnz L_C89D		;c89f
	jr rle_ram		;c8a1   ; al byte de control siguiente

; ----------------------------------------------------------------------
; DATOS logotipo: los patrones del logotipo, comprimidos (rle_vram, con la
;   direccion 0x2A00 delante)
;   0xc8a3..0xca05  (354 bytes)
DATA_logotipo:
	defb 000h,02ah,018h,000h,002h,007h,003h,00fh,002h,01fh,081h,03fh,008h,0ffh,002h,0f8h	; c8a3  .*.........?....
	defb 003h,0f0h,003h,0e0h,07fh,000h,00dh,000h,087h,001h,003h,00fh,07fh,03fh,07fh,07fh	; c8b3  .............?..
	defb 00ah,0ffh,082h,0fch,0f0h,003h,0c0h,002h,080h,07fh,000h,083h,001h,003h,007h,003h	; c8c3  ................
	defb 00fh,081h,03fh,009h,0ffh,087h,0feh,0fch,0f8h,0f8h,0f0h,0f8h,0c0h,00bh,000h,002h	; c8d3  ..?.............
	defb 001h,083h,003h,07fh,07fh,00bh,0ffh,002h,0feh,083h,0fch,080h,080h,006h,000h,002h	; c8e3  ................
	defb 03ch,002h,078h,092h,079h,0f3h,0f7h,0ffh,01fh,03eh,07ch,0f9h,0f3h,0e3h,0c3h,087h	; c8f3  <.x.y....>|.....
	defb 01fh,07fh,0f8h,0f0h,0e0h,0e0h,003h,0c0h,084h,0f0h,0f8h,078h,078h,003h,079h,002h	; c903  ...........xx.y.
	defb 07fh,083h,0ffh,0f7h,0f7h,003h,0e7h,002h,00fh,003h,01eh,003h,03ch,088h,003h,007h	; c913  ............<...
	defb 00fh,00eh,01eh,03ch,038h,078h,005h,0e0h,003h,0e1h,002h,07eh,083h,0feh,0f6h,0f6h	; c923  ...<8x.....~....
	defb 003h,0eeh,002h,00fh,088h,01fh,01dh,03dh,03bh,07bh,073h,0f1h,0f1h,003h,0e3h,003h	; c933  .......=.{s.....
	defb 0c7h,002h,0e0h,003h,0c0h,003h,080h,008h,000h,003h,01fh,003h,03fh,002h,07fh,008h	; c943  ............?...
	defb 0ffh,083h,0f0h,0e0h,0e0h,003h,0c0h,002h,080h,007h,000h,087h,007h,003h,007h,007h	; c953  ................
	defb 00fh,01fh,03fh,009h,0ffh,089h,0f8h,0fch,0f8h,0f8h,0f0h,0e0h,0c0h,000h,000h,003h	; c963  ..?.............
	defb 001h,003h,003h,002h,007h,088h,0efh,0e7h,0e7h,0c7h,0c7h,0c3h,083h,083h,003h,087h	; c973  ................
	defb 003h,0c7h,092h,0e3h,0e0h,080h,080h,081h,081h,083h,0c7h,0ffh,0feh,0fbh,0f3h,0f3h	; c983  ................
	defb 0f7h,0e7h,0c7h,08fh,00fh,003h,0c7h,003h,087h,002h,007h,002h,078h,088h,079h,0f1h	; c993  ............x.y.
	defb 0f3h,0f7h,0e7h,0efh,070h,0f0h,003h,0ffh,002h,081h,081h,001h,003h,0e3h,003h,0e7h	; c9a3  ....p...........
	defb 002h,0efh,002h,0ceh,081h,0cfh,003h,08fh,002h,00fh,088h,0f7h,0e7h,0c7h,0cfh,08fh	; c9b3  ................
	defb 08fh,01eh,01eh,003h,08fh,003h,01eh,002h,03ch,090h,007h,008h,017h,014h,017h,014h	; c9c3  ........<.......
	defb 008h,007h,080h,040h,020h,0a0h,020h,0a0h,040h,080h,011h,000h,085h,003h,00fh,01fh	; c9d3  ...@ . .@.......
	defb 03fh,07fh,00bh,0ffh,086h,0fch,0f0h,0e0h,0c0h,080h,080h,07fh,000h,00ah,000h,003h	; c9e3  ?...............
	defb 001h,003h,003h,002h,007h,009h,0ffh,002h,0feh,003h,0fch,002h,0f8h,07fh,000h,009h	; c9f3  ................
	defb 000h,000h	; ca03

; ----------------------------------------------------------------------
; DATOS colores_sueltos: un bloque mas de colores comprimidos (rle_ram, 29
;   bytes): ni tabla_colores ni nada apunta aqui; y medido: con sus 29 bytes
;   cambiados por 0x5A, la VRAM sale identica en los 421 cuadros de portada,
;   titulo y menu
;   0xca05..0xca22  (29 bytes)
DATA_colores_sueltos:
	defb 07fh,090h,029h,090h,07fh,090h,029h,090h,020h,090h,020h,060h,068h,0e0h,018h,090h	; ca05  ..)...). . `h...
	defb 020h,060h,070h,0e0h,07fh,060h,029h,060h,07fh,060h,029h,060h,000h	; ca15   `p..`)`.`)`.

; ----------------------------------------------------------------------
; DATOS colores_logotipo: los colores de las 6 filas (tabla_colores)
;   0xca22..0xca44  (34 bytes)
DATA_colores_logotipo:
	defb 07fh,090h,029h,090h,000h,07fh,090h,029h,090h,000h,020h,090h,020h,060h,068h,0e0h	; ca22  ..)....).. . `h.
	defb 000h,018h,090h,020h,060h,070h,0e0h,000h,07fh,060h,029h,060h,000h,07fh,060h,029h	; ca32  ... `p...`)`..`)
	defb 060h,000h	; ca42

; ======================================================================
; CODIGO 0xca44..0xccb8  (628 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; -----  El sonido del menu (PSG, 3 canales en 0xD300, 0xD30F y 0xD31E)  -----
; ----------------------------------------------------------------------
suena:		; hace sonar el sonido A, guardando los registros
	di			;ca44   ; sin interrupciones (el motor corre en ellas)
	push hl			;ca45
	push de			;ca46
	push bc			;ca47
	push af			;ca48
	call suena_a		;ca49   ; el trabajo
	pop af			;ca4c
	pop bc			;ca4d
	pop de			;ca4e
	pop hl			;ca4f
	ei			;ca50   ; interrupciones abiertas
	ret			;ca51
suena_a:		; bits 6-7 de A, el canal en que empieza; bits 0-5, el numero (tabla 0xCCC2): del 9 en adelante usa 2 o 3 canales; si el canal ya tiene uno de numero mayor, no suena
	ld c,a			;ca52   ; C = el sonido entero
	and 0c0h		;ca53   ; bits 6-7
	ld hl,0d302h		;ca55   ; 0 (o 0xC0): desde el canal A (0xD302)
	jr z,L_CA66		;ca58
	cp 0c0h		;ca5a
	jr z,L_CA66		;ca5c
	bit 6,a		;ca5e   ; 0x40: desde el canal B (0xD311)
	ld l,011h		;ca60
	jr nz,L_CA66		;ca62
	ld l,020h		;ca64   ; 0x80: desde el canal C (0xD320)
L_CA66:
	ld b,002h		;ca66   ; B = 2 canales
	ld a,c			;ca68
	and 03fh		;ca69   ; el numero
	cp 009h		;ca6b   ; del 0 al 8: 1 canal
	jr c,L_CA76		;ca6d
	cp 00bh		;ca6f   ; 9 y 10: 2 canales
	jr c,L_CA77		;ca71
	inc b			;ca73   ; del 11 en adelante: 3 canales
	jr L_CA77		;ca74
L_CA76:
	dec b			;ca76   ; 1 canal
L_CA77:
	ld a,(hl)			;ca77   ; el sonido que ya suena en el canal
	and 03fh		;ca78   ; su numero
	ld e,a			;ca7a
	ld a,c			;ca7b
	and 03fh		;ca7c   ; el nuevo
	cp e			;ca7e   ; no suena encima de uno de numero mayor
	ret c			;ca7f   ; menor que el que suena: no
	add a,a			;ca80   ; 2 bytes por canal
	ld de,0ccc2h		;ca81   ; la tabla de sonidos
	call suma_de		;ca84   ; DE = la entrada del sonido
	dec l			;ca87   ; HL = la duracion del canal (+0)
	dec l			;ca88
suena_canal:		; por canal: duracion 1, numero, y la direccion de sus notas
	ld (hl),001h		;ca89   ; +0: cuenta 1 (empieza ya)
	inc l			;ca8b
	ld (hl),001h		;ca8c   ; +1: duracion 1
	inc l			;ca8e
	ld (hl),c			;ca8f   ; +2: el sonido
	inc l			;ca90
	ld a,(de)			;ca91   ; +3 y +4: la direccion de las notas
	ld (hl),a			;ca92
	inc l			;ca93
	inc de			;ca94
	ld a,(de)			;ca95
	ld (hl),a			;ca96
	ld a,006h		;ca97   ; +10...
	add a,l			;ca99
	ld l,a			;ca9a
	xor a			;ca9b   ; ...a cero: las vueltas
	ld (hl),a			;ca9c
	ld a,005h		;ca9d   ; al canal siguiente (15 bytes)
	add a,l			;ca9f
	ld l,a			;caa0
	inc de			;caa1   ; la entrada siguiente
	djnz suena_canal		;caa2   ; los canales del sonido
	ret			;caa4
repite:		; 0xFE: repite el tramo (ix+10 cuenta las vueltas)
	inc hl			;caa5   ; el numero de vueltas
	ld a,(ix+00ah)		;caa6   ; las dadas
	inc a			;caa9   ; una mas
	cp (hl)			;caaa   ; ya estan todas
	jr z,L_CAC0		;caab
	jp m,L_CAB1		;caad   ; con 0: para siempre
	dec a			;cab0
L_CAB1:
	ld (ix+00ah),a		;cab1   ; guardada
	inc hl			;cab4   ; la direccion a la que se vuelve
	ld a,(hl)			;cab5
	ld (ix+003h),a		;cab6   ; +3
	inc hl			;cab9
	ld a,(hl)			;caba
	ld (ix+004h),a		;cabb   ; +4
	jr L_CAC9		;cabe
L_CAC0:
	inc hl			;cac0   ; se salta la direccion
	inc hl			;cac1
	xor a			;cac2   ; las vueltas a cero
	ld (ix+00ah),a		;cac3
	call avanza		;cac6   ; y se sigue detras
L_CAC9:
	inc (ix+000h)		;cac9   ; cuenta + 1, para que canal la baje y lea ya
	jr canal		;cacc   ; a leer
mezclador:		; pone tono o ruido del canal en el registro 7 del PSG (copia en 0xD32D)
	ld a,(0d32dh)		;cace   ; el registro 7 como esta
	ld e,a			;cad1
	ld a,(ix+005h)		;cad2   ; bits 0-1 del instrumento: tono y ruido
	and 003h		;cad5
	ld d,a			;cad7
	ld a,c			;cad8   ; C = el registro de tono del canal (1, 3 o 5)
	cp 001h		;cad9
	jr z,L_CADE		;cadb
	dec a			;cadd   ; el numero del canal (0, 2, 4)...
L_CADE:
	ld b,a			;cade   ; ...en B
	bit 1,d		;cadf   ; bit 1 a 0: el tono, apagado
	call z,L_CB04		;cae1
	bit 1,d		;cae4   ; bit 1 a 1: encendido
	call nz,L_CB00		;cae6
	ld a,b			;cae9   ; el bit del canal...
	rlca			;caea   ; ...tres mas alla: el del ruido
	rlca			;caeb
	rlca			;caec
	bit 0,d		;caed   ; bit 0 a 0: el ruido, apagado
	call z,L_CB04		;caef
	bit 0,d		;caf2   ; bit 0 a 1: encendido
	call nz,L_CB00		;caf4
pon_mezclador:		; registro 7 del PSG = A (y su copia 0xD32D)
	ld (0d32dh),a		;caf7   ; la copia
	ld e,a			;cafa
	ld a,007h		;cafb   ; registro 7
	jp 00093h		;cafd   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
L_CB00:
	cpl			;cb00   ; el bit a cero (encendido)
	and e			;cb01
	ld e,a			;cb02
	ret			;cb03
L_CB04:
	or e			;cb04   ; el bit a uno (apagado)
	ld e,a			;cb05
	ret			;cb06
motor_sonido:		; una vez por cuadro: los tres canales
	ld a,(0d32dh)		;cb07   ; el registro 7, otra vez
	call pon_mezclador		;cb0a
	ld c,001h		;cb0d   ; C = 1: el registro de tono alto del canal A
	ld ix,0d300h		;cb0f   ; el canal A
	exx			;cb13   ; los registros de recambio: B y DE
	ld b,003h		;cb14   ; tres canales de 15 bytes
	ld de,0000fh		;cb16   ; 15 bytes por canal
L_CB19:
	exx			;cb19   ; el canal
	ld a,(ix+002h)		;cb1a   ; +2: el sonido
	or a			;cb1d   ; 0: nada
	jr nz,L_CB25		;cb1e
	call calla_canal		;cb20   ; calla
	jr L_CB28		;cb23
L_CB25:
	call canal		;cb25   ; lo hace sonar
L_CB28:
	inc c			;cb28   ; el registro del canal siguiente
	inc c			;cb29
	exx			;cb2a
	add ix,de		;cb2b   ; IX + 15
	djnz L_CB19		;cb2d   ; los 3
	ret			;cb2f
canal:		; un canal: si acabo la nota, lee la siguiente
	ld a,(ix+002h)		;cb30   ; el sonido
	and 0c0h		;cb33   ; bits 6-7
	cp 0c0h		;cb35   ; 0xC0: una musica
	jp z,caida		;cb37
	dec (ix+000h)		;cb3a   ; los efectos: la cuenta
	ret nz			;cb3d   ; aun suena la nota
lee_nota:		; lee las ordenes del canal: 0xFE repite, 0xFF fin, 0x2x instrumento y duracion, 0x1x ruido, el resto nota
	ld l,(ix+003h)		;cb3e   ; la posicion
	ld h,(ix+004h)		;cb41
	ld a,(hl)			;cb44   ; la orden
	cp 0feh		;cb45   ; 0xFE: repetir
	jp z,repite		;cb47
	jp nc,calla_canal		;cb4a   ; 0xFF: fin
	ld a,(ix+002h)		;cb4d   ; musica?
	and 0c0h		;cb50
	cp 0c0h		;cb52
	ld a,(hl)			;cb54
	jp z,nota_musica		;cb55
	and 0f0h		;cb58   ; el nibble alto
	cp 020h		;cb5a   ; 0x2x: instrumento y duracion
	jr nz,L_CB88		;cb5c
	ld a,(hl)			;cb5e   ; +5: el instrumento
	ld (ix+005h),a		;cb5f
	inc hl			;cb62
	ld a,(hl)			;cb63   ; +1: la duracion
	ld (ix+001h),a		;cb64
	inc hl			;cb67
	ld a,(ix+005h)		;cb68   ; el instrumento
	cp 020h		;cb6b   ; 0x20 justo: silencio
	jr nz,L_CB74		;cb6d
	dec hl			;cb6f   ; la siguiente orden es la que se acaba de leer
	xor a			;cb70   ; volumen 0
	ld b,a			;cb71
	jr L_CBA2		;cb72
L_CB74:
	bit 3,a		;cb74   ; bit 3: con envolvente
	jr z,L_CB88		;cb76
	ld a,(hl)			;cb78   ; el periodo de la envolvente
	ld e,a			;cb79
	ld a,00ch		;cb7a   ; registro 12
	call 00093h		;cb7c   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc hl			;cb7f
	ld a,(hl)			;cb80   ; el byte bajo
	ld e,a			;cb81
	ld a,00bh		;cb82   ; registro 11
	call 00093h		;cb84   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc hl			;cb87
L_CB88:
	ld a,(hl)			;cb88   ; la orden siguiente
	and 0f0h		;cb89
	cp 010h		;cb8b   ; 0x1x: ruido
	jr nz,L_CB9A		;cb8d
	ld a,(hl)			;cb8f   ; el periodo del ruido...
	and 00fh		;cb90
	add a,a			;cb92   ; ...por 2
	ld e,a			;cb93
	ld a,006h		;cb94   ; registro 6
	call 00093h		;cb96   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc hl			;cb99
L_CB9A:
	ld a,(hl)			;cb9a   ; la nota: nibble alto el volumen...
	and 0f0h		;cb9b
	ld b,a			;cb9d
	xor (hl)			;cb9e   ; ...nibble bajo, el periodo alto
	ld d,a			;cb9f
	inc hl			;cba0
	ld e,(hl)			;cba1   ; y el periodo bajo
L_CBA2:
	call avanza		;cba2   ; guarda la posicion
	ex de,hl			;cba5   ; HL = el periodo
	call pon_tono		;cba6   ; al PSG
	ld a,b			;cba9   ; el volumen...
	rrca			;cbaa
	rrca			;cbab
	rrca			;cbac
	rrca			;cbad
	ld h,a			;cbae   ; ...a H
	ld a,(ix+001h)		;cbaf   ; la duracion...
	ld (ix+000h),a		;cbb2   ; ...a la cuenta
	jr volumen		;cbb5   ; y el volumen al PSG
calla_canal:		; el canal sin sonido
	xor a			;cbb7   ; nada
	ld (ix+002h),a		;cbb8   ; +2: sin sonido
	ld h,a			;cbbb   ; volumen 0
	ld (ix+005h),a		;cbbc   ; +5: sin instrumento
	ld (ix+00ch),a		;cbbf   ; +12
	jr volumen		;cbc2
L_CBC4:
	dec (ix+009h)		;cbc4   ; la cuenta de la caida
L_CBC7:
	ld a,(ix+008h)		;cbc7   ; el volumen de ahora
	dec a			;cbca   ; uno menos
	ret m			;cbcb   ; por debajo de 0: nada
	ld (ix+008h),a		;cbcc   ; guardado
	ld h,a			;cbcf   ; en H
volumen:		; pone el volumen del canal (registro 8-10, o la envolvente)
	call mezclador		;cbd0   ; el mezclador del canal
	ld a,c			;cbd3   ; el registro de volumen: 8 + canal
	rrca			;cbd4
	add a,088h		;cbd5
	ld d,a			;cbd7
	bit 3,(ix+005h)		;cbd8   ; bit 3: envolvente
	jr z,L_CBE7		;cbdc
	ld e,h			;cbde   ; la forma de la envolvente (H)
	ld a,00dh		;cbdf   ; registro 13
	call 00093h		;cbe1   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,010h		;cbe4   ; volumen 16: por envolvente
	ld h,a			;cbe6
L_CBE7:
	ld a,d			;cbe7   ; el registro de volumen
	ld e,h			;cbe8   ; el volumen
	jp 00093h		;cbe9   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
caida:		; la caida de volumen de la nota
	dec (ix+000h)		;cbec   ; musica: la cuenta
	jp z,lee_nota		;cbef   ; acabo la nota: la siguiente
	dec (ix+009h)		;cbf2   ; la cuenta de la caida
	ld a,(ix+009h)		;cbf5
	cp (ix+000h)		;cbf8   ; llega a la cuenta de la nota?
	jr nz,L_CBC4		;cbfb   ; no: baja el volumen
	ld e,a			;cbfd
	ld a,(ix+00eh)		;cbfe   ; el volumen minimo
	cp e			;cc01   ; comparado con el de ahora
	ld a,e			;cc02
	jr nc,L_CBC7		;cc03   ; aun queda: baja
	ret			;cc05
nota_musica:		; la nota de una musica (canales con los bits 6-7 a 1)
	ld a,(hl)			;cc06   ; la orden de musica
	and 0f0h		;cc07
	cp 0d0h		;cc09   ; 0xDx: la unidad de duracion
	ld a,(hl)			;cc0b
	jr nz,L_CC15		;cc0c
	and 00fh		;cc0e   ; x
	ld (ix+00bh),a		;cc10   ; +11
	inc hl			;cc13
	ld a,(hl)			;cc14
L_CC15:
	cp 0f0h		;cc15   ; 0xFx: volumen y caida
	jr c,L_CC31		;cc17
	and 00fh		;cc19   ; x
	ld (ix+007h),a		;cc1b   ; +7: el volumen
	inc hl			;cc1e
	ld a,(hl)			;cc1f   ; el byte siguiente
	and 0f0h		;cc20
	rrca			;cc22
	rrca			;cc23
	rrca			;cc24
	rrca			;cc25
	ld (ix+00dh),a		;cc26   ; nibble alto: +13, cuando empieza la caida
	ld a,(hl)			;cc29
	and 00fh		;cc2a
	ld (ix+00eh),a		;cc2c   ; nibble bajo: +14, el volumen minimo
	inc hl			;cc2f
	ld a,(hl)			;cc30
L_CC31:
	cp 0e0h		;cc31   ; 0xEx: octava o desafinado
	jr c,L_CC46		;cc33
	and 00fh		;cc35
	bit 3,a		;cc37   ; bit 3 a uno...
	jr z,L_CC41		;cc39
	ld (ix+00ch),a		;cc3b   ; ...+12: desafina (periodo + 1)
	inc hl			;cc3e
	jr nota_musica		;cc3f   ; otra orden
L_CC41:
	ld (ix+006h),a		;cc41   ; +6: la octava
	inc hl			;cc44
	ld a,(hl)			;cc45
L_CC46:
	and 00fh		;cc46   ; la nota: nibble bajo, cuantas unidades dura
	ld b,a			;cc48
	ld a,(ix+00bh)		;cc49   ; la unidad
	jr z,L_CC53		;cc4c   ; 0: una unidad
L_CC4E:
	add a,(ix+00bh)		;cc4e   ; por n
	djnz L_CC4E		;cc51
L_CC53:
	ld (ix+001h),a		;cc53   ; +1: la duracion
	ld a,(hl)			;cc56
	call avanza		;cc57   ; guarda la posicion
	and 0f0h		;cc5a   ; nibble alto: la nota (0-11; 12 silencio)
	rrca			;cc5c
	rrca			;cc5d
	rrca			;cc5e
	rrca			;cc5f
	ld b,a			;cc60
	sub 00ch		;cc61   ; 12: silencio (volumen 0)
	jr z,L_CC68		;cc63
	ld a,(ix+007h)		;cc65   ; si no, el volumen
L_CC68:
	ld (ix+008h),a		;cc68   ; +8: el de ahora
	ld d,a			;cc6b
	ld e,(ix+001h)		;cc6c   ; la duracion...
	ld (ix+000h),e		;cc6f   ; ...a la cuenta
	ld a,(ix+00dh)		;cc72   ; + cuando empieza la caida
	add a,e			;cc75
	ld (ix+009h),a		;cc76   ; +9
	ld a,b			;cc79
	ld hl,0ccb8h		;cc7a   ; el periodo de la nota...
	call suma_hl		;cc7d
	ld l,(hl)			;cc80   ; ...a HL
	ld h,000h		;cc81
	ld a,(ix+006h)		;cc83   ; la octava
	or a			;cc86   ; 0: la mas alta
	jr z,pon_tono		;cc87
	ld b,a			;cc89
L_CC8A:
	add hl,hl			;cc8a   ; el periodo por 2, una vez por octava
	djnz L_CC8A		;cc8b
pon_tono:		; el periodo HL al tono del canal (registros 0-5 del PSG)
	ld a,(ix+00ch)		;cc8d   ; desafinado?
	or a			;cc90
	jr z,L_CC94		;cc91
	inc hl			;cc93   ; periodo + 1
L_CC94:
	ld a,c			;cc94   ; el registro alto del tono
	ld e,h			;cc95   ; H
	call 00093h		;cc96   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,c			;cc99   ; el registro bajo
	dec a			;cc9a
	ld e,l			;cc9b   ; L
	call 00093h		;cc9c   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,(ix+002h)		;cc9f   ; musica?
	and 0c0h		;cca2
	cp 0c0h		;cca4
	ret nz			;cca6   ; no: ya esta
	ld h,d			;cca7   ; el volumen
	ld a,002h		;cca8   ; instrumento 2: tono
	ld (ix+005h),a		;ccaa
	jp volumen		;ccad   ; el volumen al PSG
avanza:		; guarda HL + 1 como la posicion del canal
	inc hl			;ccb0
	ld (ix+003h),l		;ccb1   ; +3 y +4: la posicion
	ld (ix+004h),h		;ccb4
	ret			;ccb7

; ----------------------------------------------------------------------
; DATOS notas: el periodo de las 12 notas de la octava mas alta (se dobla una
;   vez por octava)
;   0xccb8..0xccc2  (10 bytes)
DATA_notas:
	defb 06bh,065h,05fh,05ah,055h,050h,04ch,047h,043h,040h	; ccb8  ke_ZUPLGC@

; ----------------------------------------------------------------------
; DATOS sonidos: la tabla de los sonidos (del 3 en adelante apuntan a 0xCD5C,
;   el fin) y sus notas. El menu NO tiene musica: solo dos efectos, el 1
;   (mover el cursor) y el 2 (juego elegido: un arpegio de 26 cuadros en un
;   canal), medidos ejecutando este motor (motor_sonido 0xCB07, suena 0xCA44)
;   con tools/motor_musica.py
;   0xccc2..0xcd5d  (155 bytes)
DATA_sonidos:
	defb 03ch,039h,0f2h,0cch,027h,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh	; ccc2  <9..'.\.\.\.\.\.
	defb 05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh	; ccd2  \.\.\.\.\.\.\.\.
	defb 05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh,05ch,0cdh	; cce2  \.\.\.\.\.\.\.\.
	defb 022h,001h,0b0h,030h,0b0h,037h,0b0h,033h,0c0h,02fh,0c0h,029h,0b0h,025h,0a0h,021h	; ccf2  "..0.7.3./.).%.!
	defb 090h,024h,080h,021h,060h,030h,060h,037h,060h,033h,060h,02fh,060h,029h,050h,025h	; cd02  .$.!`0`7`3`/`)P%
	defb 050h,021h,050h,024h,040h,030h,030h,037h,040h,02fh,030h,029h,030h,025h,030h,021h	; cd12  P!P$@007@/0)0%0!
	defb 030h,024h,030h,021h,0ffh,022h,001h,040h,0d8h,0a0h,0cfh,0c0h,0b0h,0c0h,094h,0c0h	; cd22  0$0!.".@........
	defb 06fh,0c0h,053h,0c0h,03eh,0c0h,02eh,0b0h,023h,080h,01ah,060h,0b0h,070h,094h,080h	; cd32  o.S.>...#..`.p..
	defb 06fh,090h,053h,080h,03eh,070h,02eh,060h,023h,060h,01ah,050h,094h,050h,06fh,050h	; cd42  o.S.>p.`#`.P.PoP
	defb 053h,050h,03eh,040h,02eh,040h,023h,030h,01ah,0ffh,0ffh	; cd52  SP>@.@#0...

; ======================================================================
; CODIGO 0xcd5d..0xcd79  (28 bytes)
; ======================================================================


proteccion_ok:		; la proteccion pasada: ya no se vuelve a leer el disco
	call quita_lectura		;cd5d   ; lee y quita la lectura
	ret			;cd60
proteccion_mal:		; la proteccion no pasada: pantalla apagada
	call quita_lectura		;cd61   ; lee y quita la lectura
	ld c,001h		;cd64
	ld b,000h		;cd66   ; registro 1 del VDP = 0: pantalla apagada
	call 00047h		;cd68   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP
	ret			;cd6b
quita_lectura:		; cambia las dos llamadas a la BDOS de lee_proteccion: la primera por un `ret` (0xCD78) y la lectura por pon_firma (0xCD79)
	ld hl,lcd78h		;cd6c   ; un ret
	ld (0cd9ah),hl		;cd6f   ; en la llamada a la BDOS 0x1A
	ld hl,0cd79h		;cd72   ; pon_firma
	ld (0cdb9h),hl		;cd75   ; en la llamada a la BDOS 0x2F
L_CD78:
	ret			;cd78   ; el ret que se usa en vez de la BDOS

; ----------------------------------------------------------------------
; DATOS pon_firma: codigo que se usa cuando ya se paso la proteccion (lo pone
;   quita_lectura): copia "HPR-0006" a 0x80F0 y va a firma_ok
;   0xcd79..0xcd89  (16 bytes)

; ----------------------------------------------------------------------
; -----  La proteccion: el sector 14  -----
; ----------------------------------------------------------------------
DATA_pon_firma:
	defb 011h,0f0h,080h,021h,029h,0ceh,00eh,008h,0edh,0b0h,021h,000h,080h,0c3h,009h,0ceh	; cd79  ...!).....!.....

; ======================================================================
; CODIGO 0xcd89..0xce29  (160 bytes)
; ======================================================================


proteccion:		; lee el sector 14; si no la pasa, pantalla apagada; y deja de leer el disco las veces siguientes
	call lee_proteccion		;cd89   ; la lectura
	ld a,(0d550h)		;cd8c   ; 0xD550: 0 si no se paso
	or a			;cd8f   ; cero: no
	jr z,$-47		;cd90   ; proteccion_mal
	jr $-53		;cd92   ; proteccion_ok
lee_proteccion:		; lee el sector 14 en 0x8000 con su propia rutina de error; 0xD550 empieza en 0xC0 (distinto de cero), asi que si la lectura no da error, se pasa
	ld de,08000h		;cd94   ; bufer de la BDOS = 0x8000
	ld c,01ah		;cd97   ; BDOS 0x1A
	call 0f37dh		;cd99   ; (esta llamada la cambia quita_lectura por un ret)
	ld hl,(0f323h)		;cd9c   ; guarda DISKVE
	push hl			;cd9f
	ld hl,0d551h		;cda0   ; DISKVE -> 0xD551 -> error_proteccion
	ld (0f323h),hl		;cda3
	ld hl,error_proteccion		;cda6   ; la rutina de error
	ld (0d551h),hl		;cda9   ; en 0xD551
	ld a,l			;cdac   ; 0xD550 = 0xC0
	ld (0d550h),a		;cdad
	ld de,0000eh		;cdb0   ; el sector 14
	ld hl,00100h		;cdb3   ; H = 1 sector, unidad 0
	ld c,02fh		;cdb6   ; BDOS 0x2F
	call 0f37dh		;cdb8   ; (esta llamada la cambia quita_lectura por pon_firma)
	pop hl			;cdbb   ; DISKVE como estaba
	ld (0f323h),hl		;cdbc
	ret			;cdbf
error_proteccion:		; DISKVE durante la lectura del sector 14 (C = el error): con error de datos (4) o sector no encontrado (8) mira lo leido; con cualquier otro, no se pasa
	ld a,c			;cdc0   ; C = el error
	cp 004h		;cdc1
	jr z,L_CDC9		;cdc3   ; 4: error de datos
	cp 008h		;cdc5   ; 8: sector no encontrado
	jr nz,firma_mal		;cdc7
L_CDC9:
	ld hl,08000h		;cdc9   ; lo leido
	push hl			;cdcc
	call suma_512		;cdcd   ; su suma
	cp 00ah		;cdd0   ; 0x0A?
	pop hl			;cdd2
	jr z,firma_ok		;cdd3   ; si: mira la firma
	ld hl,0d000h		;cdd5   ; si no, busca en 0xD000-0xFFFF un tramo que empiece por 0xE5 y sume 0x0A
	ld bc,03000h		;cdd8   ; 12 KB
L_CDDB:
	ld a,0e5h		;cddb   ; 0xE5...
	cp (hl)			;cddd   ; ...aqui?
	call z,mira_tramo		;cdde   ; si: mira el tramo
	inc hl			;cde1   ; el byte siguiente
	dec bc			;cde2
	ld a,b			;cde3
	or c			;cde4
	jr nz,L_CDDB		;cde5   ; los 12 KB
	jr firma_mal		;cde7   ; nada: no se pasa
mira_tramo:		; el tramo de 512 bytes en HL suma 0x0A: a firma_ok (quitando la vuelta)
	push bc			;cde9
	push hl			;cdea
	call suma_512		;cdeb   ; la suma del tramo
	cp 00ah		;cdee   ; 0x0A?
	jr nz,L_CDF8		;cdf0   ; no
	pop hl			;cdf2
	pop bc			;cdf3
	inc sp			;cdf4   ; fuera la vuelta del call: a firma_ok
	inc sp			;cdf5
	jr firma_ok		;cdf6
L_CDF8:
	pop hl			;cdf8
	pop bc			;cdf9
	ret			;cdfa
suma_512:		; A = la suma de los 512 bytes desde HL
	ld bc,00200h		;cdfb   ; 512 bytes
	sub a			;cdfe   ; A = 0
L_CDFF:
	add a,(hl)			;cdff   ; suma
	inc hl			;ce00
	dec bc			;ce01
	ld e,a			;ce02   ; guarda la suma
	ld a,b			;ce03
	or c			;ce04
	ld a,e			;ce05   ; la suma otra vez
	jr nz,L_CDFF		;ce06   ; los 512
	ret			;ce08
firma_ok:		; en HL + 0xF0 tiene que estar "HPR-0006": 0xD550 = 0xFF; si no, 0
	ld bc,000f0h		;ce09   ; HL + 0xF0
	add hl,bc			;ce0c
	ld de,0ce29h		;ce0d   ; la firma
	ld b,008h		;ce10   ; 8 bytes
L_CE12:
	ld a,(de)			;ce12   ; el de la firma...
	cp (hl)			;ce13   ; ...igual al leido?
	jr nz,firma_mal		;ce14   ; no: no se pasa
	inc hl			;ce16
	inc de			;ce17
	djnz L_CE12		;ce18   ; los 8
	ld a,0ffh		;ce1a   ; 0xFF: pasada
	ld (0d550h),a		;ce1c
	ld c,000h		;ce1f   ; C = 0: ignorar el error
	ret			;ce21
firma_mal:		; 0xD550 = 0 y C = 0 (ignorar el error)
	sub a			;ce22   ; A = 0
	ld (0d550h),a		;ce23   ; 0xD550 = 0: no pasada
	ld c,000h		;ce26   ; C = 0: ignorar el error
	ret			;ce28

; ----------------------------------------------------------------------
; DATOS firma: "HPR-0006": los 8 bytes que lleva el sector 14 en su 0xF0
;   0xce29..0xce31  (8 bytes)
DATA_firma:
	defb 048h,050h,052h,02dh,030h,030h,030h,036h	; ce29  HPR-0006

; ======================================================================
; CODIGO 0xce31..0xce45  (20 bytes)
; ======================================================================


pinta_fuente:		; la fuente del menu (0xCE45) en los patrones 0xD0 y siguientes de los tres tercios, y sus colores a 0xF0 (blanco)
	ld de,0ce45h		;ce31   ; la fuente comprimida
	ld hl,02680h		;ce34   ; desde el caracter 0xD0 del tercio 0
	call rle_3		;ce37   ; en los tres tercios
	ld a,0f0h		;ce3a   ; blanco sobre transparente
	ld hl,00680h		;ce3c   ; los colores desde el caracter 0xD0
	ld bc,00158h		;ce3f   ; 0x158 bytes (43 caracteres)
	jp rellena_3		;ce42   ; en los tres tercios

; ----------------------------------------------------------------------
; DATOS fuente: la fuente del menu, comprimida (rle_vram)
;   0xce45..0xcf67  (290 bytes)
DATA_fuente:
	defb 08bh,000h,01ch,022h,063h,063h,063h,022h,01ch,000h,018h,038h,004h,018h,0c9h,07eh	; ce45  ..."ccc"...8...~
	defb 000h,03eh,063h,003h,00eh,03ch,070h,07fh,000h,03eh,063h,003h,00eh,003h,063h,03eh	; ce55  .>c..<p..>c...c>
	defb 000h,00eh,01eh,036h,066h,066h,07fh,006h,000h,07fh,060h,07eh,063h,003h,063h,03eh	; ce65  ...6ff....`~c.c>
	defb 000h,03eh,063h,060h,07eh,063h,063h,03eh,000h,07fh,063h,006h,00ch,018h,018h,018h	; ce75  .>c`~cc>..c.....
	defb 000h,03eh,063h,063h,03eh,063h,063h,03eh,000h,03eh,063h,063h,03fh,003h,063h,03eh	; ce85  .>cc>cc>.>cc?.c>
	defb 03ch,042h,099h,0a1h,0a1h,099h,042h,03ch,028h,000h,004h,000h,001h,07eh,004h,000h	; ce95  <B....B<(....~..
	defb 0c1h,01ch,036h,063h,063h,07fh,063h,063h,000h,07eh,063h,063h,07eh,063h,063h,07eh	; cea5  ..6cc.cc.~cc~cc~
	defb 000h,03eh,063h,060h,060h,060h,063h,03eh,000h,07ch,066h,063h,063h,063h,066h,07ch	; ceb5  .>c```c>.|fcccf|
	defb 000h,07fh,060h,060h,07eh,060h,060h,07fh,000h,07fh,060h,060h,07eh,060h,060h,060h	; cec5  ..``~``...``~```
	defb 000h,03eh,063h,060h,067h,063h,063h,03fh,000h,063h,063h,063h,07fh,063h,063h,063h	; ced5  .>c`gcc?.ccc.ccc
	defb 000h,03ch,005h,018h,083h,03ch,000h,01fh,004h,006h,08bh,066h,03ch,000h,063h,066h	; cee5  .<...<.....f<.cf
	defb 06ch,078h,07ch,06eh,067h,000h,006h,060h,093h,07fh,000h,063h,077h,07fh,07fh,06bh	; cef5  lx|ng..`...cw..k
	defb 063h,063h,000h,063h,073h,07bh,07fh,06fh,067h,063h,000h,03eh,005h,063h,0a3h,03eh	; cf05  cc.cs{.ogc.>.c.>
	defb 000h,07eh,063h,063h,063h,07eh,060h,060h,000h,03eh,063h,063h,063h,06fh,066h,03dh	; cf15  .~ccc~``.>cccof=
	defb 000h,07eh,063h,063h,062h,07ch,066h,063h,000h,03eh,063h,060h,03eh,003h,063h,03eh	; cf25  .~ccb|fc.>c`>.c>
	defb 000h,07eh,006h,018h,001h,000h,006h,063h,082h,03eh,000h,004h,063h,0a3h,036h,01ch	; cf35  .~.....c.>..c.6.
	defb 008h,000h,063h,063h,06bh,06bh,07fh,077h,022h,000h,063h,076h,03ch,01ch,01eh,037h	; cf45  ..cckk.w".cv<..7
	defb 063h,000h,066h,066h,07eh,03ch,018h,018h,018h,000h,07fh,007h,00eh,01ch,038h,070h	; cf55  c.ff~<........8p
	defb 07fh,000h	; cf65

; ----------------------------------------------------------------------
; DATOS ceros: a cero hasta el final del cargador
;   0xcf67..0xd100  (409 bytes)
DATA_ceros:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cf67  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cf77  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cf87  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cf97  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cfa7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cfb7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cfc7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cfd7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cfe7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; cff7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d007  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d017  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d027  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d037  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d047  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d057  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d067  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d077  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d087  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d097  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0a7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0b7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0c7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0d7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0e7  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h	; d0f7  .........
