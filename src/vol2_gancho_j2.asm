; ==========================================================================
; Konami Game Collection - vol2 - gancho_j2 (se ejecuta en 0xC800)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x0c800


; ======================================================================
; CODIGO 0xc800..0xc8f9  (249 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El gancho de Konami's Billiards (sector 0x301 en 0xC800)  =====
; ----------------------------------------------------------------------
interrupcion:		; la interrupcion del juego: el motor de sonido (motor_scc), y si el juego no esta ya dentro, sus dos rutinas de cada cuadro (0x4089 y 0x4328)
	di			;c800   ; sin interrupciones
	call 0013eh		;c801   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP
	ld hl,0d506h		;c804   ; 0xD506: 1 mientras se atiende
	ld a,(hl)			;c807
	and a			;c808
	ret nz			;c809   ; ya habia una a medias
	inc (hl)			;c80a   ; marca: dentro
	call motor_scc		;c80b   ; el motor de sonido
	xor a			;c80e   ; fuera
	ld (0d506h),a		;c80f
	ld hl,0e005h		;c812   ; 0xE005: la marca del propio juego
	bit 0,(hl)		;c815
	jr nz,L_C827		;c817   ; el juego aun no acabo su paso
	ld (hl),001h		;c819   ; marca del juego
	ei			;c81b   ; interrupciones abiertas
	call 04089h		;c81c   ; rutina del juego (0x4089)
	call 04328h		;c81f   ; rutina del juego (0x4328)
	di			;c822
	xor a			;c823   ; 0xE005 a cero
	ld (0e005h),a		;c824
L_C827:
	call 0013eh		;c827   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP
	ei			;c82a
	ret			;c82b
suena:		; la orden de sonido del juego (la llaman nueve `call 0xC82C`): guarda todos los registros y va a suena_a
	push af			;c82c   ; guarda AF, BC, HL y DE...
	push bc			;c82d
	push hl			;c82e
	push de			;c82f
	exx			;c830   ; ...y los de recambio
	push bc			;c831
	push hl			;c832
	push de			;c833
	call suena_a		;c834   ; el trabajo
	pop de			;c837   ; los saca en orden inverso
	pop hl			;c838
	pop bc			;c839
	exx			;c83a   ; los normales
	pop de			;c83b
	pop hl			;c83c
	pop bc			;c83d
	pop af			;c83e
	ei			;c83f   ; interrupciones abiertas
	ret			;c840
suena_a:		; con el cartucho de sonido, la orden de la imagen SCC (0x4003, A = el sonido); sin el, la de la ROM (0x5BAC)
	push af			;c841
	ld a,(0d514h)		;c842   ; el cartucho de sonido
	cp 0ffh		;c845
	jr z,suena_rom		;c847   ; no esta
	ld h,080h		;c849   ; el cartucho en la pagina 2...
	call 00024h		;c84b   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0d514h)		;c84e   ; ...y en la pagina 1
	ld h,040h		;c851
	call 00024h		;c853   ; BIOS ENASLT - Switches to specified slot and page definitively
	pop af			;c856   ; A = el sonido
	call 04003h		;c857   ; imagen SCC: la orden de sonido
	ld a,(0f342h)		;c85a   ; la RAM en la pagina 1
	ld h,040h		;c85d
	call 00024h		;c85f   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c862   ; y en la pagina 2
	ld h,080h		;c865
	call 00024h		;c867   ; BIOS ENASLT - Switches to specified slot and page definitively
	ret			;c86a
suena_rom:		; sin cartucho: la orden de la ROM
	pop af			;c86b
	jp 05bach		;c86c   ; 0x5BAC
suena_2:		; la otra orden de sonido del juego (dos `call 0xC86F`): como suena, con la entrada 0x4009 de la imagen SCC o 0x5BB2 de la ROM
	push af			;c86f   ; guarda AF, BC, HL y DE...
	push bc			;c870
	push hl			;c871
	push de			;c872
	exx			;c873   ; ...y los de recambio
	push bc			;c874
	push hl			;c875
	push de			;c876
	call suena_2_a		;c877   ; el trabajo
	pop de			;c87a   ; los saca en orden inverso
	pop hl			;c87b
	pop bc			;c87c
	exx			;c87d   ; los normales
	pop de			;c87e
	pop hl			;c87f
	pop bc			;c880
	pop af			;c881
	ei			;c882   ; interrupciones abiertas
	ret			;c883
suena_2_a:		; con el cartucho, 0x4009 de la imagen SCC; sin el, 0x5BB2
	push af			;c884
	ld a,(0d514h)		;c885   ; el cartucho de sonido
	cp 0ffh		;c888
	jr z,suena_2_rom		;c88a   ; no esta
	ld h,080h		;c88c   ; el cartucho en la pagina 2...
	call 00024h		;c88e   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0d514h)		;c891   ; ...y en la pagina 1
	ld h,040h		;c894
	call 00024h		;c896   ; BIOS ENASLT - Switches to specified slot and page definitively
	pop af			;c899   ; A = el sonido
	call 04009h		;c89a   ; imagen SCC: la segunda orden
	ld a,(0f342h)		;c89d   ; la RAM en la pagina 1
	ld h,040h		;c8a0
	call 00024h		;c8a2   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c8a5   ; y en la pagina 2
	ld h,080h		;c8a8
	call 00024h		;c8aa   ; BIOS ENASLT - Switches to specified slot and page definitively
	ret			;c8ad
suena_2_rom:		; sin cartucho: la orden de la ROM
	pop af			;c8ae
	jp 05bb2h		;c8af   ; 0x5BB2
motor_scc:		; una vez por cuadro: el motor de la imagen SCC (0x4006); sin cartucho, el de la ROM (0x5BF6)
	di			;c8b2
	ld a,(0d514h)		;c8b3   ; el cartucho de sonido
	cp 0ffh		;c8b6
	jp z,05bf6h		;c8b8   ; no esta: el de la ROM
	ld h,080h		;c8bb   ; el cartucho en la pagina 2...
	call 00024h		;c8bd   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0d514h)		;c8c0   ; ...y en la pagina 1
	ld h,040h		;c8c3
	call 00024h		;c8c5   ; BIOS ENASLT - Switches to specified slot and page definitively
	call 04006h		;c8c8   ; imagen SCC: el motor, un cuadro
	ld a,(0f342h)		;c8cb   ; la RAM en la pagina 1
	ld h,040h		;c8ce
	call 00024h		;c8d0   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c8d3   ; y en la pagina 2
	ld h,080h		;c8d6
	jp 00024h		;c8d8   ; BIOS ENASLT - Switches to specified slot and page definitively
inicia_scc:		; la llama el juego una vez (0x46AE): con el cartucho, CALSLT a 0x4000 de la imagen SCC (su arranque del sonido); sin el, nada
	ld a,(0d514h)		;c8db   ; el cartucho de sonido
	cp 0ffh		;c8de
	ret z			;c8e0   ; no esta: nada
	ld h,080h		;c8e1   ; el cartucho en la pagina 2
	call 00024h		;c8e3   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld iy,(0d513h)		;c8e6   ; IY alto = la ranura (0xD514)
	ld ix,04000h		;c8ea   ; 0x4000 de la imagen SCC
	call 0001ch		;c8ee   ; BIOS CALSLT - Executes inter-slot call | CALSLT
	ld a,(0f343h)		;c8f1   ; la RAM en la pagina 2
	ld h,080h		;c8f4
	jp 00024h		;c8f6   ; BIOS ENASLT - Switches to specified slot and page definitively

; ----------------------------------------------------------------------
; DATOS ceros: a cero hasta el final del sector
;   0xc8f9..0xca00  (263 bytes)
DATA_ceros:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c8f9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c909  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c919  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c929  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c939  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c949  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c959  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c969  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c979  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c989  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c999  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9a9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9b9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9c9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9d9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9e9  ................
	defb 000h,000h,000h,000h,000h,000h,000h	; c9f9
