; ==========================================================================
; Champion Ice Hockey - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: "AB" e INIT en 0x4010
;   0x4000..0x4010  (16 bytes)

; ----------------------------------------------------------------------
; =====  Cabecera del cartucho y arranque  =====
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 041h,042h,010h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB.@............

; ======================================================================
; CODIGO 0x4010..0x42d8  (712 bytes)
; ======================================================================


arranque:		; INIT: pila, gancho de la interrupcion, variables y la ranura de la pagina 2
	di			;4010   ; sin interrupciones hasta tenerlo todo puesto
	ld sp,0e400h		;4011   ; la pila, justo encima de las variables
	im 1		;4014   ; la BIOS atiende la interrupcion en 0x0038
	ld a,0c3h		;4016   ; un JP...
	ld (0fd9ah),a		;4018   ; ...en H.KEYI, que la BIOS llama en cada interrupcion
	ld hl,interrupcion		;401b   ; a donde salta: la rutina 0x41C4
	ld (0fd9bh),hl		;401e
	ld hl,0e000h		;4021   ; las variables, de 0xE000 a 0xE400
	ld de,0e001h		;4024
	ld bc,00400h		;4027
	ld (hl),l			;402a   ; L vale 0: pone el primer cero y ldir lo repite
	ldir		;402b   ; todos iguales
	call 00138h		;402d   ; BIOS RSLREG - Reads the primary slot register | en que ranura esta la pagina 1, que es donde corre el cartucho
	rrca			;4030
	rrca			;4031
	and 003h		;4032   ; los dos bits de la pagina 1
	ld c,a			;4034
	ld b,000h		;4035
	ld hl,0fcc1h		;4037   ; EXPTBL: esta expandida esa ranura?
	add hl,bc			;403a
	or (hl)			;403b   ; con la marca de expandida
	ld c,a			;403c
	inc hl			;403d
	inc hl			;403e
	inc hl			;403f
	inc hl			;4040
	ld a,(hl)			;4041   ; cuatro mas alla, en SLTTBL, las subranuras de esa ranura
	and 0c0h		;4042   ; la de la pagina 3
	or c			;4044   ; el numero de ranura completo para ENASLT
	ld hl,08000h		;4045   ; la pagina 2: ahi esta la otra mitad del cartucho
	call 00024h		;4048   ; BIOS ENASLT - Switches to specified slot and page definitively | y desde aqui se ven los 32 KB
vuelve_al_titulo:		; Se vuelve aqui al acabar el partido y su pantalla final
	call prepara_pantalla		;404b   ; los registros, la VRAM a cero y los graficos del titulo
	call calla_todo		;404e   ; las cinco voces y los tres volumenes
	ld a,001h		;4051   ; en blanco
	call pantalla		;4053
	call fuera_fichas		;4056   ; fuera sprites y fichas
	call enciende		;4059   ; pantalla encendida
	call portada		;405c   ; logotipo, titulo, nivel y demostracion: solo vuelve cuando alguien elige jugar
	xor a			;405f
	ld (0e058h),a		;4060   ; el primer saque, en el centro
	ld hl,00000h		;4063   ; los goles de los dos a cero
	ld (0e00ch),hl		;4066   ; los goles del 1

; ----------------------------------------------------------------------
; =====  El partido  =====
; ----------------------------------------------------------------------
empieza_periodo:		; Veinte minutos en el reloj y saque
	call reloj_a_veinte		;4069   ; 20:00, parado
	ld a,082h		;406c   ; la musica de empezar el periodo
	ld (0e280h),a		;406e   ; el sonido pedido
saque:		; Se vuelve aqui en cada saque: gol, icing, disco parado y periodo nuevo
	call apaga_todo		;4071   ; se apaga la pantalla mientras se monta
	call fuera_fichas		;4074   ; las fichas a cero, los sprites fuera y los porteros sin sitio
	call porteros_a_su_sitio		;4077   ; los dos porteros en su sitio
	ld a,002h		;407a   ; la pista y el marcador
	call pantalla		;407c
	call coloca_jugadores		;407f   ; los seis jugadores en su sitio, segun donde se saca
	ld a,0ffh		;4082   ; nadie espera un pase
	ld (0e059h),a		;4084   ; quien espera el pase
	ld hl,00000h		;4087   ; de cada equipo se lleva al primero
	ld (0e041h),hl		;408a   ; a quien se lleva del 1
	call reparte_ordenes		;408d   ; y las ordenes de los que no se llevan
	ld hl,0e090h		;4090   ; el estado de los seis: su numero, del 1 al 6
	ld b,006h		;4093   ; 6 veces
	ld a,001h		;4095
	ld de,00020h		;4097
numera_jugador:		; Los seis, cada uno con su rutina de aparecer
	ld (hl),a			;409a
	inc a			;409b
	add hl,de			;409c
	djnz numera_jugador		;409d
	call ceremonia		;409f   ; la ceremonia del saque: el arbitro y el disco
	ld hl,0e011h		;40a2   ; las marcas del reloj
	set 7,(hl)		;40a5   ; el reloj echa a andar

; ----------------------------------------------------------------------
; -----  La vuelta del partido: un cuadro  -----
; ----------------------------------------------------------------------
vuelta_del_partido:		; Un cuadro del partido
	call entran_en_la_vista		;40a7   ; saca a los que han entrado en la vista
	call reparte_si_cambia		;40aa   ; si ha cambiado quien lleva el disco, reparte ordenes otra vez
	ld ix,0e080h		;40ad   ; la ficha del primer jugador
	ld iy,0e180h		;40b1   ; los sprites del primero
	xor a			;40b5
	ld (0e014h),a		;40b6   ; empezando por el 0
un_jugador:		; Las siete fichas: seis jugadores y el disco
	call segun_estado		;40b9   ; lo suyo: ordenes, velocidad, choques
	call anima_ficha		;40bc   ; su animacion
	call mueve_ficha		;40bf   ; y su paso en la pantalla
	ld de,00008h		;40c2   ; sus sprites
	add iy,de		;40c5
	ld de,00020h		;40c7   ; la ficha siguiente
	add ix,de		;40ca
	ld a,(0e014h)		;40cc   ; que ficha se mira, de 0 a 6
	inc a			;40cf
	ld (0e014h),a		;40d0   ; que ficha se mira, de 0 a 6
	cp 007h		;40d3   ; siete: el disco es la ultima
	jr nz,un_jugador		;40d5   ; falta alguno
	call tropiezos		;40d7   ; choques entre jugadores
	call marcas_de_mando		;40da   ; a quien se lleva y a donde se apunta
	call sigue_al_disco		;40dd   ; la camara sigue al disco
	call porteros		;40e0   ; los porteros
	call vuelven_los_de_fuera		;40e3   ; los de fuera de la vista vuelven hacia ella
	call de_quien_es		;40e6   ; de quien es el disco
	call pausa		;40e9   ; STOP para el juego
	call espera		;40ec   ; espera a la interrupcion
	ld a,(0e037h)		;40ef   ; gol, icing o disco parado?
	ld b,a			;40f2
	and a			;40f3
	jr z,mira_el_reloj		;40f4   ; nada: mira el reloj
	ld hl,0e011h		;40f6   ; las marcas del reloj
	res 7,(hl)		;40f9   ; el reloj se para
	xor a			;40fb
	ld (0e037h),a		;40fc   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ld (0e020h),a		;40ff   ; la camara, quieta
	ld a,b			;4102
	and 003h		;4103   ; bits 0 y 1: gol, y de quien
	jr nz,ha_sido_gol		;4105   ; gol
	bit 7,b		;4107   ; bit 7: el portero ha parado el disco
	jr nz,pausa_del_silbato		;4109   ; parada: saque sin letrero
	jr ha_sido_icing		;410b   ; lo que queda es icing
ha_sido_gol:		; Un gol: marcador, bocina, letrero y publico
	ld c,001h		;410d   ; un gol
	call suma_goles		;410f   ; bit 0 de B: a que marcador
	call calla_todo		;4112   ; las cinco voces y los tres volumenes
	ld a,08eh		;4115   ; la bocina del gol
	ld (0e280h),a		;4117   ; el sonido pedido
	di			;411a   ; que la interrupcion no toque la VRAM a la vez
	ld a,011h		;411b   ; " GOAL "
	call pantalla		;411d
	ei			;4120   ; ya puede
	call pausa_larga		;4121   ; dos veces 65.535 vueltas
	ld a,089h		;4124   ; el publico
	ld (0e280h),a		;4126   ; el sonido pedido
	ld a,081h		;4129
	ld (0e036h),a		;412b   ; el publico se pone a saltar
	jr pausa_del_silbato		;412e
ha_sido_icing:		; Icing: silbato y letrero
	call calla_todo		;4130   ; las cinco voces y los tres volumenes
	ld a,08fh		;4133   ; el silbato
	ld (0e280h),a		;4135   ; el sonido pedido
	di			;4138   ; que la interrupcion no toque la VRAM a la vez
	ld a,00dh		;4139   ; " ICING "
	call pantalla		;413b
pausa_del_silbato:		; 256 cuadros antes de sacar
	ld hl,00000h		;413e
	ld (0e032h),hl		;4141   ; los cuadros que lleva esta pantalla
pausa_vuelta:		; Mientras, el publico se mueve si ha sido gol
	call espera		;4144   ; pide el cuadro y espera a que lo sirvan
	di			;4147   ; que la interrupcion no toque la VRAM a la vez
	call publico_salta		;4148   ; los dos dibujos del publico
	ei			;414b   ; ya puede
	ld hl,(0e032h)		;414c   ; los cuadros que lleva esta pantalla
	ld de,00100h		;414f   ; 256 cuadros
	and a			;4152
	sbc hl,de		;4153
	jr c,pausa_vuelta		;4155   ; todavia no
	sub a			;4157
	ld (0e036h),a		;4158   ; el publico se sienta
	ld (0e053h),a		;415b   ; no hay icing pendiente
	ld a,083h		;415e   ; la musica del partido
	ld (0e280h),a		;4160   ; el sonido pedido
	jp saque		;4163   ; y saque
mira_el_reloj:		; Se ha acabado el periodo?
	ld a,(0e011h)		;4166   ; las marcas del reloj
	bit 0,a		;4169   ; lo pone el reloj al llegar a cero
	jp z,vuelta_del_partido		;416b   ; sigue el partido
	sub a			;416e
	ld (0e020h),a		;416f   ; las marcas de la camara, de lado
	ld a,088h		;4172   ; el fin del periodo
	ld (0e280h),a		;4174   ; el sonido pedido
	call pausa_larga		;4177   ; dos veces 65.535 vueltas
	call pausa_larga		;417a   ; dos veces 65.535 vueltas
	ld a,(0e013h)		;417d   ; el periodo, de 0 a 2
	inc a			;4180   ; el periodo siguiente
	cp 003h		;4181   ; hay tres; los letreros del cuarto y del quinto no salen nunca
	jr c,descanso		;4183   ; falta algun periodo: descanso
	di			;4185   ; que la interrupcion no toque la VRAM a la vez
	ld a,002h		;4186   ; la pista y el marcador
	call pantalla		;4188
	ei			;418b   ; ya puede
	call fin_del_partido		;418c   ; quien gana y, si toca, el premio
	ld a,(0e00bh)		;418f   ; guarda lo que ha de sobrevivir: jugadores y nivel...
	ld b,a			;4192
	ld a,(0e012h)		;4193   ; el nivel, de 0 a 2
	ld c,a			;4196
	push bc			;4197
	ld hl,(0e00ch)		;4198   ; ...y los goles
	push hl			;419b
	ld hl,0e000h		;419c   ; y borra las variables, tambien las de sonido
	ld de,0e001h		;419f
	ld bc,003f0h		;41a2
	ld (hl),l			;41a5   ; a cero
	ldir		;41a6   ; todos iguales
	pop hl			;41a8
	ld (0e00ch),hl		;41a9   ; los goles del 1
	pop bc			;41ac
	ld a,b			;41ad
	ld (0e00bh),a		;41ae   ; cuantos juegan: 0, uno; 2, dos
	ld a,c			;41b1
	ld (0e012h),a		;41b2   ; el nivel, de 0 a 2
	jp vuelve_al_titulo		;41b5   ; al logotipo de SEGA
descanso:		; La maquina de pulir el hielo anuncia el periodo que viene
	push af			;41b8
	call pulidora		;41b9   ; cruza la pantalla dejando las letras a su paso y vuelve borrandolas
	ei			;41bc   ; ya puede
	pop af			;41bd
	ld (0e013h),a		;41be   ; el periodo nuevo
	jp empieza_periodo		;41c1   ; otra vez veinte minutos

; ----------------------------------------------------------------------
; =====  La interrupcion: pantalla, mandos, reloj y sonido  =====
; ----------------------------------------------------------------------
interrupcion:		; La llama H.KEYI en cada cuadro
	call calla_al_vdp		;41c4   ; el VDP no pide mas interrupciones hasta acabar esta
	exx			;41c7   ; los dos juegos de registros a salvo
	ex af,af'			;41c8
	push ix		;41c9   ; la ficha de ahora, a salvo
	push iy		;41cb   ; y sus sprites
	call lee_estado		;41cd   ; lee el estado del VDP, que baja su aviso
	call tecla_stop		;41d0   ; la tecla STOP
	ld a,(0e01dh)		;41d3   ; la pausa
	and a			;41d6   ; en pausa no se hace nada
	jp nz,sale_de_la_interrupcion		;41d7   ; avisa al que espera y el VDP vuelve a pedir interrupciones
	ld a,(0e01ch)		;41da   ; la peticion de cuadro
	and a			;41dd
	jp z,solo_sonido		;41de   ; la partida no ha acabado su cuadro: solo suena
	ld a,(0e030h)		;41e1   ; la cuenta de cuadros
	and 001h		;41e4   ; un cuadro si y otro no...
	jr z,sprites_al_reves		;41e6
	call sube_sprites		;41e8   ; ...los sprites en su orden...
	jr marcador_y_fondo		;41eb
sprites_al_reves:		; ...o al reves, para repartir el parpadeo de los cuatro por linea
	call sube_sprites_al_reves		;41ed   ; los mismos, del ultimo al primero
marcador_y_fondo:		; El reloj y, si la vista se ha movido, el fondo
	call anda_el_reloj		;41f0   ; trece cuadros por segundo
	ld a,(0e020h)		;41f3   ; las marcas de la camara, de lado
	and 0c0h		;41f6   ; bits 6 y 7: hay que pintar el fondo
	jr z,lee_los_mandos		;41f8
	ld a,014h		;41fa   ; la vista de la pista
	call pantalla		;41fc
	ld ix,0e043h		;41ff   ; los porteros van pintados encima
	xor a			;4203
	ld (0e014h),a		;4204   ; que ficha se mira, de 0 a 6
un_portero_pintado:		; Los dos
	ld a,00bh		;4207   ; un portero
	call pantalla		;4209
	ld de,00008h		;420c   ; cada portero, 8 bytes
	add iy,de		;420f
	add ix,de		;4211
	ld a,(0e014h)		;4213   ; que ficha se mira, de 0 a 6
	inc a			;4216
	ld (0e014h),a		;4217   ; que ficha se mira, de 0 a 6
	cp 002h		;421a
	jr nz,un_portero_pintado		;421c
	ld a,(0e020h)		;421e   ; las marcas de la camara, de lado
	and 03fh		;4221   ; ya esta pintado
	ld (0e020h),a		;4223   ; las marcas de la camara, de lado
lee_los_mandos:		; Marcador de goles, mandos y cuentas
	ld a,009h		;4226   ; los goles
	call pantalla		;4228
	call lee_mandos		;422b   ; L, el jugador 1
	ld a,(0e016h)		;422e   ; lo de antes, para ver solo lo recien apretado
	ld (0e017h),a		;4231   ; el del 1 en el cuadro de antes
	ld a,(0e056h)		;4234   ; botones y teclas de los menus
	ld (0e057h),a		;4237   ; los del cuadro de antes
	ld a,l			;423a
	and 03fh		;423b
	ld (0e016h),a		;423d   ; el mando del 1
	ld a,(0e01ah)		;4240   ; el mando del 2
	ld (0e01bh),a		;4243   ; lo de antes del 2
	ld a,h			;4246   ; cuatro direcciones y dos botones
	and 03fh		;4247
	ld (0e01ah),a		;4249   ; el mando del 2
	ld a,h			;424c
	ld h,000h		;424d
	and 070h		;424f   ; alguien del 2 ha apretado un boton o la tecla 2?
	jr z,mira_al_uno		;4251
	ld h,080h		;4253   ; bit 7: el 2
mira_al_uno:		; Lo mismo del 1
	ld a,l			;4255
	and 070h		;4256   ; boton o tecla 1
	jr z,apunta_teclas		;4258
	ld a,040h		;425a   ; bit 6: el 1
	or h			;425c
	ld h,a			;425d
apunta_teclas:		; La marca comun de los dos, para los menus
	ld a,l			;425e
	and 03fh		;425f
	or h			;4261
	ld (0e056h),a		;4262   ; botones y teclas de los menus
	ld a,(0e030h)		;4265   ; la cuenta de cuadros
	inc a			;4268
	ld (0e030h),a		;4269   ; la cuenta de cuadros
	ld hl,(0e032h)		;426c   ; los cuadros que lleva esta pantalla
	inc hl			;426f
	ld (0e032h),hl		;4270   ; los cuadros que lleva esta pantalla
	ld ix,0e080h		;4273   ; la ficha del primer jugador
	ld de,00020h		;4277
	ld b,008h		;427a   ; las ocho fichas
cuenta_animacion:		; Al que esta en pantalla y se mueve le corre la animacion
	bit 7,(ix+010h)		;427c   ; en pantalla?
	jr z,siguiente_cuenta		;4280
	bit 7,(ix+008h)		;4282   ; animandose?
	jr z,siguiente_cuenta		;4286
	inc (ix+009h)		;4288   ; los cuadros que lleva este dibujo
siguiente_cuenta:		; La ficha siguiente
	add ix,de		;428b
	djnz cuenta_animacion		;428d
	xor a			;428f
	ld (0e01ch),a		;4290   ; cuadro servido
solo_sonido:		; El sonido corre siempre, aunque la partida se retrase
	call sonido		;4293   ; en cada cuadro
sale_de_la_interrupcion:		; Avisa al que espera y el VDP vuelve a pedir interrupciones
	ld a,0ffh		;4296
	ld (0e015h),a		;4298   ; el aviso de cuadro hecho
	ex af,af'			;429b
	exx			;429c
	pop iy		;429d
	pop ix		;429f
	call enciende		;42a1   ; registro 1 = E2
	ei			;42a4
	ret			;42a5

; ----------------------------------------------------------------------
; =====  Los saques  =====
; ----------------------------------------------------------------------
coloca_jugadores:		; Columna y fila de los seis, segun donde se saca y el periodo
	ld a,(0e058h)		;42a6   ; donde se saca
	ld l,a			;42a9
	ld h,000h		;42aa
	add hl,hl			;42ac   ; por 2
	ld de,042d8h		;42ad   ; ocho sitios, uno por marca del saque
	add hl,de			;42b0
	ld a,(hl)			;42b1
	inc hl			;42b2
	ld h,(hl)			;42b3
	ld l,a			;42b4
	ld a,(0e013h)		;42b5   ; el periodo, de 0 a 2
	bit 0,a		;42b8   ; el segundo periodo? van con los campos cambiados
	jr z,a_las_fichas		;42ba
	ld de,0000ch		;42bc   ; en el segundo periodo van cambiados de campo: 12 bytes mas alla
	add hl,de			;42bf
a_las_fichas:		; Seis parejas
	ld ix,0e080h		;42c0   ; la ficha del primer jugador
	ld de,00020h		;42c4
	ld b,006h		;42c7   ; 6 veces
coloca_uno:		; Columna y fila
	ld a,(hl)			;42c9
	ld (ix+01bh),a		;42ca   ; su columna en la pista
	inc hl			;42cd
	ld a,(hl)			;42ce
	ld (ix+01ch),a		;42cf   ; su fila en la pista
	inc hl			;42d2
	add ix,de		;42d3
	djnz coloca_uno		;42d5
	ret			;42d7

; ----------------------------------------------------------------------
; DATOS donde_se_saca: Ocho direcciones; solo se piden la 0 (centro) y las
;   impares (las cuatro esquinas)
;   0x42d8..0x42e8  (16 bytes)
DATA_donde_se_saca:
	defw 042e8h,04300h,042e8h,04318h,042e8h,04330h,042e8h,04348h	; 42d8

; ----------------------------------------------------------------------
; DATOS sitios_del_saque: Cinco saques; en cada uno, seis parejas (columna,
;   fila) para los periodos primero y tercero, y otras seis para el segundo
;   0x42e8..0x4360  (120 bytes)
DATA_sitios_del_saque:
	defb 025h,00fh,02ch,014h,02ch,00ah,01dh,00fh,016h,014h,016h,00ah	; 42e8  %.,.,.......
	defb 01dh,00fh,016h,014h,016h,00ah,025h,00fh,02ch,014h,02ch,00ah	; 42f4  ......%.,.,.
	defb 014h,007h,016h,002h,016h,00fh,00ch,007h,00ah,003h,00ch,00fh	; 4300  ............
	defb 00ch,007h,00ah,003h,00ch,00fh,014h,007h,016h,002h,016h,00fh	; 430c  ............
	defb 014h,017h,016h,00fh,016h,01bh,00ch,017h,00ch,00fh,00ah,01bh	; 4318  ............
	defb 00ch,017h,00ch,00fh,00ah,01bh,014h,017h,016h,00fh,016h,01bh	; 4324  ............
	defb 036h,007h,038h,003h,036h,00fh,02eh,007h,02bh,003h,02bh,00fh	; 4330  6.8.6...+.+.
	defb 02eh,007h,02bh,002h,02bh,00fh,036h,007h,038h,002h,036h,00fh	; 433c  ..+.+.6.8.6.
	defb 036h,017h,036h,00fh,038h,01bh,02eh,017h,02bh,00fh,02bh,01bh	; 4348  6.6.8...+.+.
	defb 02eh,017h,02bh,00fh,02bh,01bh,036h,017h,036h,00fh,038h,01bh	; 4354  ..+.+.6.6.8.

; ======================================================================
; CODIGO 0x4360..0x44c9  (361 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El publico celebra el gol  =====
; ----------------------------------------------------------------------
publico_salta:		; Cada 64 cuadros cambia el dibujo de la grada
	ld hl,0e036h		;4360   ; el publico: bit 7, salta
	bit 7,(hl)		;4363   ; bit 7: hay fiesta
	ret z			;4365
	dec (hl)			;4366   ; una menos
	ld a,(hl)			;4367
	and 03fh		;4368   ; cuando los seis bits de abajo llegan a cero
	ret nz			;436a
	ld a,(0e024h)		;436b   ; la columna de la camara
	cp 012h		;436e   ; la vista en la mitad izquierda o en la derecha?
	jr c,grada_izquierda_mira		;4370   ; la grada que se ve
	bit 6,(hl)		;4372   ; bit 6: cual de los dos dibujos toca
	jr nz,grada_derecha_b		;4374
	ld (hl),0cfh		;4376   ; vuelve a contar 64
	jp pinta_grada_derecha		;4378   ; treinta caracteres, del 92 al AF, en los tres tercios
grada_derecha_b:		; El otro dibujo, a la derecha
	ld (hl),08fh		;437b
	jp pinta_grada_derecha_b		;437d   ; las dos mitades cambiadas
grada_izquierda_mira:		; La de la porteria izquierda
	bit 6,(hl)		;4380
	jr nz,grada_izquierda_b		;4382
	ld (hl),0cfh		;4384
	jp pinta_grada_izquierda		;4386   ; del B4 al D1
grada_izquierda_b:		; El otro dibujo, a la izquierda
	ld (hl),08fh		;4389
	jp pinta_grada_izquierda_b		;438b   ; lo mismo a la izquierda
pinta_grada_derecha:		; Treinta caracteres, del 92 al AF, en los tres tercios
	ld hl,044c9h		;438e   ; sus dibujos
	ld de,00490h		;4391   ; dibujos del tercio 1, desde el 92
	ld bc,000f0h		;4394   ; treinta caracteres de 8 bytes
	call copia_y_guarda		;4397   ; a_vram sin perder HL ni BC
	ld de,00c90h		;439a   ; dibujos del tercio 2, desde el 92
	call copia_y_guarda		;439d   ; a_vram sin perder HL ni BC
	ld de,01490h		;43a0   ; dibujos del tercio 3, desde el 92
	call copia_y_guarda		;43a3   ; a_vram sin perder HL ni BC
	ld hl,046a9h		;43a6   ; y sus colores
	ld de,02490h		;43a9   ; colores del tercio 1, desde el 92
	call copia_y_guarda		;43ac   ; a_vram sin perder HL ni BC
	ld de,02c90h		;43af   ; colores del tercio 2, desde el 92
	call copia_y_guarda		;43b2   ; a_vram sin perder HL ni BC
	ld hl,046a9h		;43b5   ; Sus colores
	ld de,03490h		;43b8   ; colores del tercio 3, desde el 92
	jp a_vram		;43bb
pinta_grada_izquierda:		; Del B4 al D1
	ld hl,045b9h		;43be   ; Lo mismo para la grada izquierda
	ld de,005a0h		;43c1   ; dibujos del tercio 1, desde el B4
	ld bc,000f0h		;43c4
	call copia_y_guarda		;43c7   ; a_vram sin perder HL ni BC
	ld de,00da0h		;43ca   ; dibujos del tercio 2, desde el B4
	call copia_y_guarda		;43cd   ; a_vram sin perder HL ni BC
	ld de,015a0h		;43d0   ; dibujos del tercio 3, desde el B4
	call copia_y_guarda		;43d3   ; a_vram sin perder HL ni BC
	ld hl,04799h		;43d6   ; Sus colores
	ld de,025a0h		;43d9   ; colores del tercio 1, desde el B4
	call copia_y_guarda		;43dc   ; a_vram sin perder HL ni BC
	ld de,02da0h		;43df   ; colores del tercio 2, desde el B4
	call copia_y_guarda		;43e2   ; a_vram sin perder HL ni BC
	ld de,035a0h		;43e5   ; colores del tercio 3, desde el B4
	jp a_vram		;43e8
pinta_grada_derecha_b:		; Las dos mitades cambiadas: la primera donde estaba la segunda
	ld hl,044c9h		;43eb   ; Treinta dibujos
	ld de,00508h		;43ee   ; dibujos del tercio 1, desde el A1
	ld bc,00078h		;43f1   ; media grada: quince caracteres
	call copia_y_guarda		;43f4   ; a_vram sin perder HL ni BC
	ld hl,04541h		;43f7
	ld de,00490h		;43fa   ; dibujos del tercio 1, desde el 92
	call copia_y_guarda		;43fd   ; a_vram sin perder HL ni BC
	ld hl,044c9h		;4400   ; Treinta dibujos
	ld de,00d08h		;4403   ; dibujos del tercio 2, desde el A1
	call copia_y_guarda		;4406   ; a_vram sin perder HL ni BC
	ld hl,04541h		;4409
	ld de,00c90h		;440c   ; dibujos del tercio 2, desde el 92
	call copia_y_guarda		;440f   ; a_vram sin perder HL ni BC
	ld hl,044c9h		;4412   ; Treinta dibujos
	ld de,01508h		;4415   ; dibujos del tercio 3, desde el A1
	call copia_y_guarda		;4418   ; a_vram sin perder HL ni BC
	ld hl,04541h		;441b
	ld de,01490h		;441e   ; dibujos del tercio 3, desde el 92
	call copia_y_guarda		;4421   ; a_vram sin perder HL ni BC
	ld hl,046a9h		;4424   ; Sus colores
	ld de,02508h		;4427   ; colores del tercio 1, desde el A1
	call copia_y_guarda		;442a   ; a_vram sin perder HL ni BC
	ld hl,04721h		;442d
	ld de,02490h		;4430   ; colores del tercio 1, desde el 92
	call copia_y_guarda		;4433   ; a_vram sin perder HL ni BC
	ld hl,046a9h		;4436   ; Sus colores
	ld de,02d08h		;4439   ; colores del tercio 2, desde el A1
	call copia_y_guarda		;443c   ; a_vram sin perder HL ni BC
	ld hl,04721h		;443f
	ld de,02c90h		;4442   ; colores del tercio 2, desde el 92
	call copia_y_guarda		;4445   ; a_vram sin perder HL ni BC
	ld hl,046a9h		;4448   ; Sus colores
	ld de,03508h		;444b   ; colores del tercio 3, desde el A1
	call copia_y_guarda		;444e   ; a_vram sin perder HL ni BC
	ld hl,04721h		;4451
	ld de,03490h		;4454   ; colores del tercio 3, desde el 92
	jp a_vram		;4457
pinta_grada_izquierda_b:		; Lo mismo a la izquierda
	ld hl,045b9h		;445a   ; Lo mismo para la grada izquierda
	ld de,00618h		;445d   ; dibujos del tercio 1, desde el C3
	ld bc,00078h		;4460
	call copia_y_guarda		;4463   ; a_vram sin perder HL ni BC
	ld hl,04631h		;4466
	ld de,005a0h		;4469   ; dibujos del tercio 1, desde el B4
	call copia_y_guarda		;446c   ; a_vram sin perder HL ni BC
	ld hl,045b9h		;446f   ; Lo mismo para la grada izquierda
	ld de,00e18h		;4472   ; dibujos del tercio 2, desde el C3
	call copia_y_guarda		;4475   ; a_vram sin perder HL ni BC
	ld hl,04631h		;4478
	ld de,00da0h		;447b   ; dibujos del tercio 2, desde el B4
	call copia_y_guarda		;447e   ; a_vram sin perder HL ni BC
	ld hl,045b9h		;4481   ; Lo mismo para la grada izquierda
	ld de,01618h		;4484   ; dibujos del tercio 3, desde el C3
	call copia_y_guarda		;4487   ; a_vram sin perder HL ni BC
	ld hl,04631h		;448a
	ld de,015a0h		;448d   ; dibujos del tercio 3, desde el B4
	call copia_y_guarda		;4490   ; a_vram sin perder HL ni BC
	ld hl,04799h		;4493   ; Sus colores
	ld de,02618h		;4496   ; colores del tercio 1, desde el C3
	call copia_y_guarda		;4499   ; a_vram sin perder HL ni BC
	ld hl,04811h		;449c
	ld de,025a0h		;449f   ; colores del tercio 1, desde el B4
	call copia_y_guarda		;44a2   ; a_vram sin perder HL ni BC
	ld hl,04799h		;44a5   ; Sus colores
	ld de,02e18h		;44a8   ; colores del tercio 2, desde el C3
	call copia_y_guarda		;44ab   ; a_vram sin perder HL ni BC
	ld hl,04811h		;44ae
	ld de,02da0h		;44b1   ; colores del tercio 2, desde el B4
	call copia_y_guarda		;44b4   ; a_vram sin perder HL ni BC
	ld hl,04799h		;44b7   ; Sus colores
	ld de,03618h		;44ba   ; colores del tercio 3, desde el C3
	call copia_y_guarda		;44bd   ; a_vram sin perder HL ni BC
	ld hl,04811h		;44c0
	ld de,035a0h		;44c3   ; colores del tercio 3, desde el B4
	jp a_vram		;44c6

; ----------------------------------------------------------------------
; DATOS grada_derecha: Treinta dibujos: quince de una postura y quince de la
;   otra
;   0x44c9..0x45b9  (240 bytes)
DATA_grada_derecha:
	defb 00fh,003h,0a7h,007h,027h,087h,001h,01dh	; 44c9  ....'...
	defb 0f0h,0f8h,001h,001h,0fch,0e0h,0a0h,0f8h	; 44d1  ........
	defb 00eh,00eh,0f0h,030h,0f0h,0f8h,0fch,0feh	; 44d9  ...0....
	defb 001h,081h,0b0h,0e3h,0a3h,0c3h,001h,001h	; 44e1  ........
	defb 0ffh,0ffh,0ffh,01fh,00fh,007h,007h,001h	; 44e9  ........
	defb 01ch,0f3h,0f0h,0f0h,0fch,0ffh,060h,0f8h	; 44f1  ......`.
	defb 0a0h,0eeh,00fh,01dh,03dh,03dh,039h,07bh	; 44f9  ....==9{
	defb 081h,0c0h,0a0h,0f0h,0b8h,0c0h,081h,001h	; 4501  ........
	defb 007h,0ffh,0ffh,0e3h,0e3h,0c3h,001h,0ffh	; 4509  ........
	defb 0b0h,0f8h,0a0h,0e0h,0ffh,081h,0ffh,0c1h	; 4511  ........
	defb 0d0h,0f0h,0d8h,0f8h,0f8h,0f8h,0f8h,0fch	; 4519  ........
	defb 003h,003h,003h,0a0h,0e0h,0a0h,0e0h,081h	; 4521  ........
	defb 003h,007h,01fh,0f8h,0f8h,0f8h,0f8h,0fch	; 4529  ........
	defb 07eh,0c0h,0a3h,0fbh,0a3h,0c3h,07fh,003h	; 4531  ~.......
	defb 0a0h,0f0h,0f0h,0c0h,001h,001h,003h,007h	; 4539  ........
	defb 0c3h,080h,09fh,04fh,00fh,04eh,001h,00dh	; 4541  ...O.N..
	defb 0f0h,0f8h,0ffh,0f8h,0c3h,060h,0f8h,063h	; 4549  .....`.c
	defb 007h,007h,0f0h,030h,0f0h,0f0h,0f8h,0f8h	; 4551  ...0....
	defb 001h,081h,0b0h,0e3h,0a3h,0c3h,001h,001h	; 4559  ........
	defb 0ffh,0ffh,0c3h,0c3h,0f3h,00fh,003h,0b1h	; 4561  ........
	defb 00eh,0f0h,0f8h,0fch,08ch,08eh,003h,060h	; 4569  .......`
	defb 0c3h,0efh,0f0h,0e1h,0f1h,071h,079h,07bh	; 4571  .....qy{
	defb 081h,0c0h,040h,0e0h,060h,0c0h,081h,001h	; 4579  ..@.`...
	defb 007h,0ffh,0ffh,00fh,007h,0c3h,001h,0ffh	; 4581  ........
	defb 0f8h,0a0h,0e0h,0ffh,081h,0ffh,0ffh,0c1h	; 4589  ........
	defb 0f0h,0b0h,0f8h,0b8h,0f8h,0f8h,0f8h,0fch	; 4591  ........
	defb 003h,003h,003h,0a0h,0e0h,0a0h,0e0h,081h	; 4599  ........
	defb 083h,087h,08fh,08fh,088h,088h,0f8h,0fch	; 45a1  ........
	defb 07eh,0c0h,07fh,0f8h,07fh,0c3h,07fh,003h	; 45a9  ~.......
	defb 0a0h,0f0h,0f0h,0c0h,001h,0ffh,001h,003h	; 45b1  ........

; ----------------------------------------------------------------------
; DATOS grada_izquierda: Lo mismo para la grada izquierda
;   0x45b9..0x46a9  (240 bytes)
DATA_grada_izquierda:
	defb 0ffh,0ffh,0ffh,0f8h,0f0h,0e0h,0e0h,080h	; 45b9  ........
	defb 080h,081h,00dh,0c7h,0c5h,0c3h,080h,080h	; 45c1  ........
	defb 070h,070h,00fh,00ch,00fh,01fh,03fh,07fh	; 45c9  pp....?.
	defb 00fh,01fh,080h,080h,03fh,007h,005h,01fh	; 45d1  ....?...
	defb 0f0h,0c0h,0e5h,0e0h,0e4h,0e1h,080h,0b8h	; 45d9  ........
	defb 00dh,01fh,005h,007h,0ffh,081h,0ffh,083h	; 45e1  ........
	defb 0e0h,0ffh,0ffh,0c7h,0c7h,0c3h,080h,0ffh	; 45e9  ........
	defb 081h,003h,005h,00fh,01dh,003h,081h,080h	; 45f1  ........
	defb 005h,077h,0f0h,0b8h,0bch,0bch,09ch,0deh	; 45f9  .w......
	defb 038h,0cfh,00fh,00fh,03fh,0ffh,006h,01fh	; 4601  8...?...
	defb 005h,00fh,00fh,003h,080h,080h,0c0h,0e0h	; 4609  ........
	defb 07eh,003h,0c5h,0dfh,0c5h,0c3h,0feh,0c0h	; 4611  ~.......
	defb 0c0h,0e0h,0f8h,01fh,01fh,01fh,01fh,03fh	; 4619  .......?
	defb 0c0h,0c0h,0c0h,005h,007h,005h,007h,081h	; 4621  ........
	defb 00bh,00fh,01bh,01fh,01fh,01fh,01fh,03fh	; 4629  .......?
	defb 0ffh,0ffh,0c3h,0c3h,0cfh,0f0h,0c0h,08dh	; 4631  ........
	defb 080h,081h,00dh,0c7h,0c5h,0c3h,080h,080h	; 4639  ........
	defb 0e0h,0e0h,00fh,00ch,00fh,00fh,01fh,01fh	; 4641  ........
	defb 00fh,01fh,0ffh,01fh,0c3h,006h,01fh,0c6h	; 4649  ........
	defb 0c3h,001h,0f9h,0f2h,0f0h,072h,080h,0b0h	; 4651  .....r..
	defb 01fh,005h,007h,0ffh,081h,0ffh,0ffh,083h	; 4659  ........
	defb 0e0h,0ffh,0ffh,0f0h,0e0h,0c3h,080h,0ffh	; 4661  ........
	defb 081h,003h,002h,007h,006h,003h,081h,080h	; 4669  ........
	defb 0c3h,0f7h,00fh,087h,08fh,08eh,09eh,0deh	; 4671  ........
	defb 070h,00fh,01fh,03fh,031h,071h,0c0h,006h	; 4679  p..?1q..
	defb 005h,00fh,00fh,003h,080h,0ffh,080h,0c0h	; 4681  ........
	defb 07eh,003h,0feh,01fh,0feh,0c3h,0feh,0c0h	; 4689  ~.......
	defb 0c1h,0e1h,0f1h,0f1h,011h,011h,01fh,03fh	; 4691  .......?
	defb 0c0h,0c0h,0c0h,005h,007h,005h,007h,081h	; 4699  ........
	defb 00fh,00dh,01fh,01dh,01fh,01fh,01fh,03fh	; 46a1  .......?

; ----------------------------------------------------------------------
; DATOS color_grada_derecha: Sus colores
;   0x46a9..0x4799  (240 bytes)
DATA_color_grada_derecha:
	defb 0e4h,0c4h,0cbh,0cbh,0cbh,0cbh,0b4h,0b4h	; 46a9  ........
	defb 0c9h,0c9h,0b3h,0b3h,063h,0b6h,0b6h,0b6h	; 46b1  ....c...
	defb 0b1h,0b1h,0b9h,0b9h,0a9h,0d9h,0d9h,0d9h	; 46b9  ........
	defb 0e9h,094h,0b4h,0b4h,0b4h,0b4h,094h,0e9h	; 46c1  ........
	defb 0eeh,0eeh,0eeh,0ech,0ech,0ech,0ech,0e1h	; 46c9  ........
	defb 0a4h,043h,0d3h,0d3h,0d3h,0ddh,0b1h,0b1h	; 46d1  .C......
	defb 0b6h,0b6h,0a6h,043h,043h,043h,043h,043h	; 46d9  ...CCCCC
	defb 0d1h,0b1h,0b1h,0b1h,0b1h,0b1h,0d1h,0edh	; 46e1  ........
	defb 0e9h,0eeh,0eeh,0b3h,0b3h,0e3h,0e3h,033h	; 46e9  .......3
	defb 0b1h,0b1h,0b1h,0a1h,011h,0c1h,0cch,0c4h	; 46f1  ........
	defb 0b1h,0b1h,0b4h,0d4h,0d4h,0d4h,0d4h,0e4h	; 46f9  ........
	defb 0a4h,0b4h,0b1h,0b1h,0b1h,0b1h,0b1h,041h	; 4701  .......A
	defb 0edh,0edh,0edh,0e3h,0e3h,0e3h,0e3h,0e3h	; 4709  ........
	defb 083h,0b8h,0b8h,0b8h,0d8h,0d8h,0d6h,0e3h	; 4711  ........
	defb 0b4h,0b4h,0a4h,0a4h,0e4h,0edh,0edh,0edh	; 4719  ........
	defb 0e4h,0e4h,0cbh,0cbh,0cbh,0cbh,0b4h,0b4h	; 4721  ........
	defb 0c9h,0c9h,033h,083h,086h,0b6h,0b6h,0b6h	; 4729  ..3.....
	defb 0a1h,0a1h,0b9h,0b9h,0a9h,0d9h,0d9h,0d9h	; 4731  ........
	defb 0e9h,094h,0b4h,0b4h,0b4h,0b4h,094h,0e9h	; 4739  ........
	defb 0eeh,0eeh,0b2h,0b2h,0a2h,0ech,0e1h,0e1h	; 4741  ........
	defb 0a4h,0d3h,0d3h,0d3h,0d3h,0d3h,0d1h,0b1h	; 4749  ........
	defb 0b6h,0a6h,0a3h,043h,043h,043h,043h,043h	; 4751  ...CCCCC
	defb 0d1h,0b1h,0b1h,0b1h,0b1h,0b1h,0d1h,0edh	; 4759  ........
	defb 0e9h,0eeh,0eeh,0e3h,0e3h,0e3h,0e3h,033h	; 4761  .......3
	defb 0b1h,0b1h,0b1h,011h,0c1h,0cch,0cch,0c4h	; 4769  ........
	defb 0b1h,0b1h,0b4h,0b4h,0d4h,0d4h,0d4h,0e4h	; 4771  ........
	defb 0a4h,0b4h,0b1h,0b1h,0b1h,0b1h,0b1h,041h	; 4779  .......A
	defb 0edh,0edh,0edh,0edh,0eah,0eah,0e3h,0e3h	; 4781  ........
	defb 083h,0b8h,086h,0b8h,0b6h,0b8h,0d6h,0e3h	; 4789  ........
	defb 0b4h,0b4h,0a4h,0a4h,0d4h,0ddh,0edh,0edh	; 4791  ........

; ----------------------------------------------------------------------
; DATOS color_grada_izquierda: Sus colores
;   0x4799..0x4889  (240 bytes)
DATA_color_grada_izquierda:
	defb 0eeh,0eeh,0eeh,0ech,0ech,0ech,0ech,0e1h	; 4799  ........
	defb 0e9h,094h,0b4h,0b4h,0b4h,0b4h,094h,0e9h	; 47a1  ........
	defb 0b1h,0b1h,0b9h,0b9h,0a9h,0d9h,0d9h,0d9h	; 47a9  ........
	defb 0c9h,0c9h,0b3h,0b3h,063h,0b6h,0b6h,0b6h	; 47b1  ....c...
	defb 0e4h,0c4h,0cbh,0cbh,0cbh,0cbh,0b4h,0b4h	; 47b9  ........
	defb 0b1h,0b1h,0b1h,0a1h,011h,0c1h,0cch,0c4h	; 47c1  ........
	defb 0e9h,0eeh,0eeh,0e3h,0e3h,0e3h,0e3h,033h	; 47c9  .......3
	defb 0d1h,0b1h,0b1h,0b1h,0b1h,0b1h,0d1h,0edh	; 47d1  ........
	defb 0b6h,0b6h,0a6h,043h,043h,043h,043h,043h	; 47d9  ...CCCCC
	defb 0a4h,043h,0d3h,0d3h,0d3h,0ddh,0b1h,0b1h	; 47e1  .C......
	defb 0b4h,0b4h,0a4h,0a4h,0e4h,0edh,0edh,0edh	; 47e9  ........
	defb 083h,0b8h,0b8h,0b8h,0b8h,0b8h,086h,0e3h	; 47f1  ........
	defb 0edh,0edh,0edh,0e3h,0e3h,0e3h,0e3h,0e3h	; 47f9  ........
	defb 0a4h,0b4h,0b1h,0b1h,0b1h,0b1h,0b1h,041h	; 4801  .......A
	defb 0b1h,0b1h,0b4h,0d4h,0d4h,0d4h,0d4h,0e4h	; 4809  ........
	defb 0eeh,0eeh,0c2h,0c2h,0c2h,0ech,0e1h,0b1h	; 4811  ........
	defb 0e9h,094h,0b4h,0b4h,0b4h,0b4h,094h,0e9h	; 4819  ........
	defb 0a1h,0a1h,0b9h,0b9h,0a9h,0d9h,0d9h,0d9h	; 4821  ........
	defb 0c9h,0c9h,033h,083h,0b6h,0b6h,0b6h,0b6h	; 4829  ..3.....
	defb 0e4h,0e4h,0cbh,0cbh,0cbh,0cbh,0b4h,0b4h	; 4831  ........
	defb 0b1h,0b1h,0b1h,011h,0c1h,0cch,0cch,0c4h	; 4839  ........
	defb 0e9h,0eeh,0eeh,0e3h,0e3h,0e3h,0e3h,033h	; 4841  .......3
	defb 0d1h,0b1h,0b1h,0b1h,0b1h,0b1h,0d1h,0edh	; 4849  ........
	defb 0b6h,0a6h,0a3h,043h,043h,043h,043h,043h	; 4851  ...CCCCC
	defb 0a4h,0d3h,0d3h,0d3h,0d3h,0d3h,0d1h,0b1h	; 4859  ........
	defb 0b4h,0b4h,0a4h,0a4h,0d4h,0ddh,0edh,0edh	; 4861  ........
	defb 083h,0b8h,0b6h,0b8h,0b6h,0b8h,086h,0e3h	; 4869  ........
	defb 0edh,0edh,0edh,0edh,0eah,0eah,0e3h,0e3h	; 4871  ........
	defb 0a4h,0b4h,0b1h,0b1h,0b1h,0b1h,0b1h,041h	; 4879  .......A
	defb 0b1h,0b1h,0b4h,0b4h,0d4h,0d4h,0d4h,0e4h	; 4881  ........

; ======================================================================
; CODIGO 0x4889..0x49c6  (317 bytes)
; ======================================================================


copia_y_guarda:		; a_vram sin perder HL ni BC
	push hl			;4889
	push bc			;488a
	call a_vram		;488b
	pop bc			;488e
	pop hl			;488f
	ret			;4890

; ----------------------------------------------------------------------
; =====  Quien entra y quien sale de la vista  =====
; ----------------------------------------------------------------------
entran_en_la_vista:		; Los que estan fuera y caen dentro de la pantalla
	ld ix,0e080h		;4891   ; la ficha del primer jugador
	ld b,007h		;4895   ; los siete, con el disco
mira_si_entra:		; Uno
	ld a,(ix+010h)		;4897   ; que rutina le toca
	and a			;489a   ; 0: esta fuera
	jr nz,siguiente_que_entra		;489b
	ld hl,(0e024h)		;489d   ; la esquina de la vista
	ld a,(ix+01bh)		;48a0   ; su columna en la pista
	ld c,a			;48a3
	sub l			;48a4
	jr c,siguiente_que_entra		;48a5   ; a la izquierda de la vista
	cp 01fh		;48a7   ; 31 columnas
	jr nc,siguiente_que_entra		;48a9
	ld a,(ix+01ch)		;48ab   ; su fila en la pista
	ld c,a			;48ae
	sub h			;48af
	jr c,siguiente_que_entra		;48b0   ; por encima
	cp 001h		;48b2   ; la fila 1
	jr c,siguiente_que_entra		;48b4
	cp 015h		;48b6   ; 21 filas
	jr nc,siguiente_que_entra		;48b8
	ld a,007h		;48ba   ; su numero, del 1 al 7: con ese estado aparece solo
	sub b			;48bc
	inc a			;48bd
	ld (ix+010h),a		;48be   ; que rutina le toca
siguiente_que_entra:		; Las siete fichas
	ld de,00020h		;48c1   ; la ficha siguiente
	add ix,de		;48c4
	djnz mira_si_entra		;48c6
	ld ix,0e080h		;48c8   ; el equipo 1
	call equipo_fuera		;48cc   ; si no queda ninguno de los tres en la pantalla
	ld de,00060h		;48cf   ; y el 2, tres fichas mas alla
	add ix,de		;48d2
equipo_fuera:		; Si no queda ninguno de los tres en la pantalla
	bit 7,(ix+010h)		;48d4   ; en pantalla?
	ret nz			;48d8
	bit 7,(ix+030h)		;48d9
	ret nz			;48dd
	bit 7,(ix+050h)		;48de
	ret nz			;48e2
	call una_casilla		;48e3   ; el primero vuelve una casilla en cada cuadro
	ld hl,0ffffh		;48e6   ; y las ordenes se reparten otra vez
	ld (0e054h),hl		;48e9   ; a quien se llevaba del 1
	ret			;48ec

; ----------------------------------------------------------------------
; =====  De quien es el disco  =====
; ----------------------------------------------------------------------
de_quien_es:		; Bit 0: lo lleva alguien; bit 1: del equipo 2
	ld hl,0e03bh		;48ed   ; de quien es el disco
	ld a,(hl)			;48f0
	ld (0e03ch),a		;48f1   ; de quien era
	ld a,(0e14eh)		;48f4   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	bit 7,a		;48f7   ; el bit 7 del disco dice si lo lleva alguien
	jr z,suelto		;48f9
	set 0,(hl)		;48fb
	ld a,(0e156h)		;48fd   ; quien lleva el disco
	cp 003h		;4900   ; los tres ultimos son del equipo 2
	jr nc,es_del_dos		;4902
	res 1,(hl)		;4904
	jr nadie_espera		;4906
es_del_dos:		; Del 2
	set 1,(hl)		;4908
nadie_espera:		; Se acabo la espera del pase
	ld hl,00000h		;490a   ; sin tiempo pendiente
	ld (0e05ah),hl		;490d   ; lo que le falta al pase para llegar
suelta_al_que_espera:		; Quien esperaba el pase puede moverse
	ld a,0ffh		;4910
	ld (0e059h),a		;4912   ; quien espera el pase
	ret			;4915
suelto:		; El disco va solo
	res 1,(hl)		;4916
	res 0,(hl)		;4918
	ld hl,(0e05ah)		;491a   ; lo que le falta al pase para llegar
	ld a,l			;491d
	or h			;491e
	jr z,suelta_al_que_espera		;491f
	dec hl			;4921   ; uno menos
	ld (0e05ah),hl		;4922   ; lo que le falta al pase para llegar
	ret			;4925

; ----------------------------------------------------------------------
; =====  El final  =====
; ----------------------------------------------------------------------
fin_del_partido:		; GAME OVER, el ganador y el premio
	ld hl,0e180h		;4926   ; los sprites, a la fila 0
	ld de,0e181h		;4929
	ld bc,00080h		;492c
	ld (hl),000h		;492f   ; a cero
	ldir		;4931   ; todos iguales
	sub a			;4933
	ld (0e020h),a		;4934   ; las marcas de la camara, de lado
	di			;4937   ; que la interrupcion no toque la VRAM a la vez
	ld a,00eh		;4938   ; quien ha ganado
	call pantalla		;493a
	ld a,010h		;493d   ; " GAME OVER "
	call pantalla		;493f
	ld a,(0e00bh)		;4942   ; cuantos juegan: 0, uno; 2, dos
	and a			;4945
	jr nz,final_puesto		;4946   ; con dos jugadores no hay premio
	ld a,(0e00dh)		;4948   ; los goles del 2
	ld c,a			;494b
	ld a,(0e00ch)		;494c   ; los goles del 1
	sub c			;494f   ; goles del jugador menos goles del ordenador
	jr c,final_puesto		;4950   ; pierde
	daa			;4952   ; en decimal
	cp 005h		;4953   ; cinco o mas de diferencia
	jr c,final_puesto		;4955
	ld a,015h		;4957   ; el premio
	call pantalla		;4959
final_puesto:		; La musica del final
	ei			;495c   ; ya puede
	ld a,085h		;495d   ; la musica del final
	ld (0e280h),a		;495f   ; el sonido pedido
	ld hl,00000h		;4962
	ld (0e032h),hl		;4965   ; los cuadros que lleva esta pantalla
espera_final:		; 258 cuadros
	call espera		;4968   ; pide el cuadro y espera a que lo sirvan
	ld hl,(0e032h)		;496b   ; los cuadros que lleva esta pantalla
	ld de,00102h		;496e   ; 258
	and a			;4971
	sbc hl,de		;4972
	jr nz,espera_final		;4974
	ret			;4976

; ----------------------------------------------------------------------
; =====  La ceremonia del saque  =====
; ----------------------------------------------------------------------
ceremonia:		; Jugadores a sus puestos, el arbitro estira el brazo y aparece el disco
	ld ix,0e080h		;4977   ; la ficha del primer jugador
	ld iy,0e180h		;497b   ; los sprites del primero
	xor a			;497f
	ld (0e014h),a		;4980   ; que ficha se mira, de 0 a 6
pon_a_cada_uno:		; Los siete
	call segun_estado		;4983
	call anima_ficha		;4986   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;4989   ; suma la velocidad a la posicion, con fraccion
	ld de,00008h		;498c   ; sus sprites
	add iy,de		;498f
	ld de,00020h		;4991   ; la ficha siguiente
	add ix,de		;4994
	ld a,(0e014h)		;4996   ; que ficha se mira, de 0 a 6
	inc a			;4999
	ld (0e014h),a		;499a   ; que ficha se mira, de 0 a 6
	cp 007h		;499d
	jr nz,pon_a_cada_uno		;499f
	call enciende		;49a1   ; se enciende la pantalla
	call espera		;49a4   ; pide el cuadro y espera a que lo sirvan
	call arbitro_uno		;49a7   ; el arbitro, quieto
	call arbitro_dos		;49aa   ; el arbitro, con el brazo estirado
	ld a,080h		;49ad
	ld (0e020h),a		;49af   ; la vista, otra vez entera: borra al arbitro
	ld a,004h		;49b2
	ld (0e030h),a		;49b4   ; la cuenta de cuadros
	call porteros		;49b7   ; solo el que se ve
	call espera		;49ba   ; pide el cuadro y espera a que lo sirvan
	ld ix,0e100h		;49bd   ; la ficha del quinto...
	ld (ix+050h),007h		;49c1   ; ...mas 50: el estado 7 del disco, que aparece en el cuadro siguiente
	ret			;49c5

; ----------------------------------------------------------------------
; DATOS arbitro: Cuatro dibujos del arbitro, dos de ancho por tres de alto:
;   visto desde arriba. En el centro (con el trozo de linea roja) y en las
;   esquinas; quieto y con el brazo estirado
;   0x49c6..0x49de  (24 bytes)
DATA_arbitro:
	defb 066h,067h	; 49c6
	defb 02fh,05bh	; 49c8
	defb 05ch,05dh	; 49ca
	defb 066h,067h	; 49cc
	defb 02fh,05eh	; 49ce
	defb 05fh,05dh	; 49d0
	defb 0b0h,0b0h	; 49d2
	defb 02fh,05bh	; 49d4
	defb 05ch,05dh	; 49d6
	defb 0b0h,0b0h	; 49d8
	defb 02fh,05eh	; 49da
	defb 05fh,05dh	; 49dc

; ======================================================================
; CODIGO 0x49de..0x4a70  (146 bytes)
; ======================================================================


pinta_arbitro:		; Tres filas de dos caracteres, donde diga la marca del saque
	push af			;49de
	push hl			;49df
	ld a,(0e058h)		;49e0   ; donde se saca
	add a,a			;49e3   ; por 2
	ld l,a			;49e4
	ld h,000h		;49e5
	ld de,04a70h		;49e7   ; donde, segun el saque
	add hl,de			;49ea
	ld e,(hl)			;49eb
	inc hl			;49ec
	ld d,(hl)			;49ed
	ld b,003h		;49ee   ; tres filas
	pop hl			;49f0
	pop af			;49f1
fila_del_arbitro:		; Una fila
	push bc			;49f2
	ld bc,00002h		;49f3
	di			;49f6   ; que la interrupcion no toque la VRAM a la vez
	call a_vram		;49f7
	ei			;49fa   ; ya puede
	ld bc,00020h		;49fb   ; la fila de abajo
	add hl,bc			;49fe
	ex de,hl			;49ff
	pop bc			;4a00
	djnz fila_del_arbitro		;4a01
	ret			;4a03
arbitro_uno:		; Quieto
	ld hl,00000h		;4a04
	ld (0e032h),hl		;4a07   ; los cuadros que lleva esta pantalla
	ld a,004h		;4a0a   ; a 4: toca mover los porteros
	ld (0e030h),a		;4a0c   ; la cuenta de cuadros
	ld a,080h		;4a0f
	ld (0e020h),a		;4a11   ; las marcas de la camara, de lado
	call porteros		;4a14   ; solo el que se ve
	call espera		;4a17   ; pide el cuadro y espera a que lo sirvan
	ld b,003h		;4a1a
	ld hl,049c6h		;4a1c   ; su dibujo en el centro
	ld a,(0e058h)		;4a1f   ; donde se saca
	and a			;4a22
	jr z,pinta_arbitro_uno		;4a23
	ld hl,049d2h		;4a25   ; y en las esquinas
pinta_arbitro_uno:		; Lo pone
	call pinta_arbitro		;4a28   ; tres filas de dos caracteres, donde diga la marca del saque
espera_arbitro_uno:		; 64 cuadros
	call espera		;4a2b   ; pide el cuadro y espera a que lo sirvan
	ld hl,(0e032h)		;4a2e   ; los cuadros que lleva esta pantalla
	ld de,00040h		;4a31   ; 64
	and a			;4a34
	sbc hl,de		;4a35
	jr c,espera_arbitro_uno		;4a37
	ret			;4a39
arbitro_dos:		; Con el brazo estirado
	ld hl,00000h		;4a3a
	ld (0e032h),hl		;4a3d   ; los cuadros que lleva esta pantalla
	ld a,004h		;4a40
	ld (0e030h),a		;4a42   ; la cuenta de cuadros
	ld a,080h		;4a45
	ld (0e020h),a		;4a47   ; las marcas de la camara, de lado
	call porteros		;4a4a   ; solo el que se ve
	call espera		;4a4d   ; pide el cuadro y espera a que lo sirvan
	ld b,003h		;4a50
	ld hl,049cch		;4a52   ; el otro dibujo, en el centro
	ld a,(0e058h)		;4a55   ; donde se saca
	and a			;4a58
	jr z,pinta_arbitro_dos		;4a59
	ld hl,049d8h		;4a5b   ; y en las esquinas
pinta_arbitro_dos:		; Lo pone
	call pinta_arbitro		;4a5e   ; tres filas de dos caracteres, donde diga la marca del saque
espera_arbitro_dos:		; Otros 64
	call espera		;4a61   ; pide el cuadro y espera a que lo sirvan
	ld hl,(0e032h)		;4a64   ; los cuadros que lleva esta pantalla
	ld de,00040h		;4a67   ; 64
	and a			;4a6a
	sbc hl,de		;4a6b
	jr c,espera_arbitro_dos		;4a6d
	ret			;4a6f

; ----------------------------------------------------------------------
; DATOS sitio_del_arbitro: Ocho direcciones de la tabla de nombres, una por
;   marca del saque
;   0x4a70..0x4a80  (16 bytes)
DATA_sitio_del_arbitro:
	defw 0388fh,0384fh,0388fh,0390fh,03871h,0384fh,038aeh,0390fh	; 4a70

; ======================================================================
; CODIGO 0x4a80..0x4a92  (18 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Las fichas: que hace cada una  =====
; ----------------------------------------------------------------------
segun_estado:		; IX: la ficha; salta segun su estado
	ld a,(ix+010h)		;4a80   ; que rutina le toca
	and 07fh		;4a83   ; sin la marca de en pantalla
	add a,a			;4a85   ; por 2
	ld e,a			;4a86
	ld d,000h		;4a87
	ld hl,04a92h		;4a89   ; 0 fuera de la vista
	add hl,de			;4a8c
	ld a,(hl)			;4a8d
	inc hl			;4a8e
	ld h,(hl)			;4a8f
	ld l,a			;4a90
	jp (hl)			;4a91   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS estados: 0 fuera de la vista; 1 a 6, un jugador; 7, el disco; 8 y 9,
;   nada
;   0x4a92..0x4aa6  (20 bytes)
DATA_estados:
	defw 04aa6h,04aa7h,04b08h,04b29h,04b4ah,04b6bh,04b8ch,04badh,04aa6h,04aa6h	; 4a92

; ======================================================================
; CODIGO 0x4aa6..0x4c09  (355 bytes)
; ======================================================================


estado_nada:		; Fuera de la vista: nada
	ret			;4aa6
jugador_1:		; El primero del equipo 1
	bit 7,(ix+010h)		;4aa7   ; en pantalla?
	jr z,aparece_1		;4aab
	call decide		;4aad   ; quien lo lleva: el mando o el programa
mueve_jugador:		; Lo comun de los seis
	call donde_mira		;4ab0   ; hacia donde mira
	call pasa_o_tira		;4ab3   ; pase, tiro y caida
	call choca		;4ab6   ; los choques con otro jugador
	call anima		;4ab9   ; si anda, se anima
	call acelera_x		;4abc   ; la velocidad de lado
	call acelera_y		;4abf   ; y la de arriba abajo
	jp vallas_y_disco		;4ac2   ; vallas, porterias, disco y portero
aparece_1:		; Mirando al campo contrario
	ld a,(0e013h)		;4ac5   ; el periodo, de 0 a 2
	bit 0,a		;4ac8   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_1_cambiado		;4aca
	ld (ix+006h),005h		;4acc   ; arriba a la izquierda
	jp aparece		;4ad0   ; pone sus sprites donde dice su casilla
aparece_1_cambiado:		; En el segundo periodo, al reves
	ld (ix+006h),009h		;4ad3   ; arriba a la derecha
aparece:		; Pone sus sprites donde dice su casilla
	set 7,(ix+010h)		;4ad7   ; ya esta en pantalla
	ld a,001h		;4adb
	ld (ix+012h),a		;4add   ; la espera de lado
	ld (ix+014h),a		;4ae0   ; la espera de alto
	call anda		;4ae3   ; con la animacion en marcha
	ld hl,(0e024h)		;4ae6   ; la columna de la camara
	ld a,(ix+01bh)		;4ae9   ; su columna en la pista
	sub l			;4aec
	add a,a			;4aed   ; por 8
	add a,a			;4aee
	add a,a			;4aef   ; por ocho: de casillas a puntos
	ld (iy+001h),a		;4af0   ; su X
	ld (iy+005h),a		;4af3   ; su X
	ld a,(ix+01ch)		;4af6   ; su fila en la pista
	sub h			;4af9
	add a,a			;4afa   ; por 8
	add a,a			;4afb
	add a,a			;4afc
	add a,008h		;4afd   ; la fila empieza un poco mas abajo: arriba van los marcadores
	ld (iy+000h),a		;4aff   ; la Y del cuerpo
	ld (iy+004h),a		;4b02   ; la Y de la cara
	jp pon_dibujo		;4b05   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira
jugador_2:		; El segundo del equipo 1
	bit 7,(ix+010h)		;4b08   ; en pantalla?
	jr z,aparece_2		;4b0c
	call decide		;4b0e
	jp mueve_jugador		;4b11   ; lo comun de los seis
aparece_2:		; Mirando arriba a la izquierda
	ld a,(0e013h)		;4b14   ; el periodo, de 0 a 2
	bit 0,a		;4b17   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_2_cambiado		;4b19
	ld (ix+006h),005h		;4b1b   ; hacia donde mira
	jp aparece		;4b1f   ; pone sus sprites donde dice su casilla
aparece_2_cambiado:		; O a la derecha
	ld (ix+006h),009h		;4b22   ; hacia donde mira
	jp aparece		;4b26   ; pone sus sprites donde dice su casilla
jugador_3:		; El tercero del equipo 1
	bit 7,(ix+010h)		;4b29   ; en pantalla?
	jr z,aparece_3		;4b2d
	call decide		;4b2f
	jp mueve_jugador		;4b32   ; lo comun de los seis
aparece_3:		; Mirando abajo a la izquierda
	ld a,(0e013h)		;4b35   ; el periodo, de 0 a 2
	bit 0,a		;4b38   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_3_cambiado		;4b3a
	ld (ix+006h),006h		;4b3c   ; hacia donde mira
	jp aparece		;4b40   ; pone sus sprites donde dice su casilla
aparece_3_cambiado:		; O a la derecha
	ld (ix+006h),00ah		;4b43   ; hacia donde mira
	jp aparece		;4b47   ; pone sus sprites donde dice su casilla
jugador_4:		; El primero del equipo 2
	bit 7,(ix+010h)		;4b4a   ; en pantalla?
	jr z,aparece_4		;4b4e
	call decide		;4b50
	jp mueve_jugador		;4b53   ; lo comun de los seis
aparece_4:		; Mirando abajo a la derecha
	ld a,(0e013h)		;4b56   ; el periodo, de 0 a 2
	bit 0,a		;4b59   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_4_cambiado		;4b5b
	ld (ix+006h),00ah		;4b5d   ; hacia donde mira
	jp aparece		;4b61   ; pone sus sprites donde dice su casilla
aparece_4_cambiado:		; O a la izquierda
	ld (ix+006h),006h		;4b64   ; hacia donde mira
	jp aparece		;4b68   ; pone sus sprites donde dice su casilla
jugador_5:		; El segundo del equipo 2
	bit 7,(ix+010h)		;4b6b   ; en pantalla?
	jr z,aparece_5		;4b6f
	call decide		;4b71
	jp mueve_jugador		;4b74   ; lo comun de los seis
aparece_5:		; Mirando arriba a la derecha
	ld a,(0e013h)		;4b77   ; el periodo, de 0 a 2
	bit 0,a		;4b7a   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_5_cambiado		;4b7c
	ld (ix+006h),009h		;4b7e   ; hacia donde mira
	jp aparece		;4b82   ; pone sus sprites donde dice su casilla
aparece_5_cambiado:		; O a la izquierda
	ld (ix+006h),005h		;4b85   ; hacia donde mira
	jp aparece		;4b89   ; pone sus sprites donde dice su casilla
jugador_6:		; El tercero del equipo 2
	bit 7,(ix+010h)		;4b8c   ; en pantalla?
	jr z,aparece_6		;4b90
	call decide		;4b92
	jp mueve_jugador		;4b95   ; lo comun de los seis
aparece_6:		; Mirando arriba a la derecha
	ld a,(0e013h)		;4b98   ; el periodo, de 0 a 2
	bit 0,a		;4b9b   ; el segundo periodo? van con los campos cambiados
	jr nz,aparece_6_cambiado		;4b9d
	ld (ix+006h),009h		;4b9f   ; hacia donde mira
	jp aparece		;4ba3   ; pone sus sprites donde dice su casilla
aparece_6_cambiado:		; O abajo a la izquierda
	ld (ix+006h),006h		;4ba6   ; hacia donde mira
	jp aparece		;4baa   ; pone sus sprites donde dice su casilla
el_disco:		; Rebotes, porterias, portero y quien lo lleva
	bit 7,(ix+010h)		;4bad   ; en pantalla?
	jr z,aparece_disco		;4bb1
	ld iy,0e1cch		;4bb3   ; la Y del disco
	ld a,(ix+00fh)		;4bb7   ; su cuenta
	and a			;4bba
	jr z,mueve_disco		;4bbb
	dec (ix+00fh)		;4bbd   ; cuadros en los que no se puede coger
mueve_disco:		; Lo que le puede pasar
	call vallas_del_disco		;4bc0   ; las vallas
	call porteria_para_disco		;4bc3   ; las porterias
	call portero_para		;4bc6   ; el portero
	call va_con_el_jugador		;4bc9   ; si lo lleva alguien, va pegado a su palo
	jp mira_icing		;4bcc   ; y si cruza la linea de fondo, el icing
aparece_disco:		; Donde se saca, con un punto de azar
	set 7,(ix+010h)		;4bcf   ; si: en pantalla
	ld iy,0e1cch		;4bd3   ; la Y del disco
	ld (ix+012h),001h		;4bd7   ; la espera de lado
	ld (ix+014h),001h		;4bdb   ; la espera de alto
	ld (ix+00ch),000h		;4bdf   ; que sprites tiene
	push iy		;4be3   ; y sus sprites
	pop de			;4be5
	ld a,(0e058h)		;4be6   ; donde se saca
	ld c,a			;4be9
	ld b,000h		;4bea
	ld hl,04c0fh		;4bec   ; segun la marca del saque
	add hl,bc			;4bef
	ld a,(hl)			;4bf0   ; la altura en la pantalla
	ld (de),a			;4bf1
	inc de			;4bf2
	ld hl,04c0ch		;4bf3   ; X 119
	ld a,r		;4bf6   ; el registro R decide...
	bit 0,a		;4bf8
	jr nz,pon_disco		;4bfa
	ld hl,04c09h		;4bfc   ; X 120, dibujo 70 y color 1
pon_disco:		; ...si cae un punto a la izquierda
	ld bc,00003h		;4bff
	ldir		;4c02   ; columna, dibujo y color
	xor a			;4c04
	ld (0e058h),a		;4c05   ; el saque siguiente, en el centro
	ret			;4c08

; ----------------------------------------------------------------------
; DATOS disco_a: X 120, dibujo 70 y color 1
;   0x4c09..0x4c0c  (3 bytes)
DATA_disco_a:
	defb 078h,070h,001h	; 4c09

; ----------------------------------------------------------------------
; DATOS disco_b: X 119: un punto mas a la izquierda
;   0x4c0c..0x4c0f  (3 bytes)
DATA_disco_b:
	defb 077h,070h,001h	; 4c0c

; ----------------------------------------------------------------------
; DATOS alto_del_disco: La Y del disco por marca de saque
;   0x4c0f..0x4c17  (8 bytes)
DATA_alto_del_disco:
	defb 058h,038h,058h,078h,058h,038h,058h,078h	; 4c0f  X8XxX8Xx

; ======================================================================
; CODIGO 0x4c17..0x4d66  (335 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Patinar: la velocidad  =====
; ----------------------------------------------------------------------
acelera_x:		; De lado: gana un paso cada dos cuadros con la direccion apretada, y pierde uno cada seis sin ella
	ld c,013h		;4c17   ; 19 pasos de velocidad como mucho...
	bit 7,(ix+00eh)		;4c19   ; lleva el disco?
	jr z,tope_x		;4c1d
	ld c,011h		;4c1f   ; ...y 17 con el disco: el que lo lleva es mas lento
tope_x:		; El tope de este cuadro
	ld (ix+015h),c		;4c21   ; su tope de velocidad
	ld e,001h		;4c24   ; sin apretar, pierde uno por cuadro
	bit 4,(ix+00eh)		;4c26   ; caido no acelera
	jr nz,frena_x		;4c2a
	ld a,(0e018h)		;4c2c   ; las teclas del que se mira
	and 00ch		;4c2f   ; izquierda y derecha
	jr z,frena_x		;4c31
	ld c,a			;4c33
	bit 0,(ix+00eh)		;4c34   ; se mueve de lado?
	jr nz,mismo_lado		;4c38   ; parado sale hacia donde se aprieta
	ld a,(ix+007h)		;4c3a   ; su rumbo
	and 0f3h		;4c3d   ; sin lo de lado
	or c			;4c3f
	ld (ix+007h),a		;4c40   ; su rumbo
mismo_lado:		; Aprieta hacia donde va?
	ld e,005h		;4c43   ; frenar cuesta cinco veces menos si se aprieta al contrario
	ld a,(ix+007h)		;4c45   ; su rumbo
	and 00ch		;4c48
	xor c			;4c4a
	jr nz,frena_x		;4c4b   ; al contrario: frena
	ld a,(ix+012h)		;4c4d   ; la espera de lado
	add a,004h		;4c50   ; sube de cuatro en cuatro
	cp 006h		;4c52   ; y con seis, un paso mas
	jr nc,paso_mas_x		;4c54
	ld (ix+012h),a		;4c56   ; la espera de lado
	ret			;4c59
paso_mas_x:		; Un paso mas, hasta el tope
	ld c,(ix+015h)		;4c5a   ; su tope de velocidad
	ld a,(ix+011h)		;4c5d   ; los pasos de velocidad de lado
	cp c			;4c60
	jr nc,tope_alcanzado_x		;4c61
	inc (ix+011h)		;4c63   ; los pasos de velocidad de lado
	set 0,(ix+00eh)		;4c66   ; si: se mueve de lado
	jr apunta_velocidad_x		;4c6a
tope_alcanzado_x:		; Se queda en el tope
	ld (ix+011h),c		;4c6c   ; los pasos de velocidad de lado
apunta_velocidad_x:		; A la tabla
	ld (ix+012h),000h		;4c6f   ; la espera de lado
	jp velocidad_x		;4c73   ; del paso a puntos por cuadro
frena_x:		; La inercia
	ld a,(ix+012h)		;4c76   ; la espera de lado
	sub e			;4c79
	ld (ix+012h),a		;4c7a   ; la espera de lado
	jr c,paso_menos_x		;4c7d
	ret nz			;4c7f   ; todavia no toca
paso_menos_x:		; Un paso menos
	ld (ix+012h),000h		;4c80   ; la espera de lado
	ld a,(ix+011h)		;4c84   ; los pasos de velocidad de lado
	and a			;4c87
	jr z,parado_x		;4c88
	dec (ix+011h)		;4c8a   ; los pasos de velocidad de lado
	jr nz,sigue_x		;4c8d
parado_x:		; Parado de lado
	res 0,(ix+00eh)		;4c8f   ; no: se mueve de lado
	ld a,(ix+007h)		;4c93   ; su rumbo
	and 0f3h		;4c96   ; sin rumbo de lado
	ld (ix+007h),a		;4c98   ; su rumbo
	jp velocidad_x		;4c9b   ; del paso a puntos por cuadro
sigue_x:		; Sigue deslizandose
	set 0,(ix+00eh)		;4c9e   ; si: se mueve de lado
	ld (ix+012h),006h		;4ca2   ; seis cuadros mas a esa velocidad
	jp velocidad_x		;4ca6   ; del paso a puntos por cuadro
acelera_y:		; Lo mismo de arriba abajo
	ld e,001h		;4ca9
	bit 4,(ix+00eh)		;4cab   ; caido?
	jr nz,frena_y		;4caf
	ld a,(0e018h)		;4cb1   ; las teclas del que se mira
	and 003h		;4cb4   ; arriba y abajo
	jr z,frena_y		;4cb6
	ld c,a			;4cb8
	bit 1,(ix+00eh)		;4cb9   ; se mueve de alto?
	jr nz,mismo_alto		;4cbd
	ld a,(ix+007h)		;4cbf   ; su rumbo
	and 0fch		;4cc2   ; sin lo de alto
	or c			;4cc4
	ld (ix+007h),a		;4cc5   ; su rumbo
mismo_alto:		; Aprieta hacia donde va?
	ld e,005h		;4cc8
	ld a,(ix+007h)		;4cca   ; su rumbo
	and 003h		;4ccd
	xor c			;4ccf
	jr nz,frena_y		;4cd0
	ld a,(ix+014h)		;4cd2   ; la espera de alto
	add a,004h		;4cd5
	cp 006h		;4cd7
	jr nc,paso_mas_y		;4cd9
	ld (ix+014h),a		;4cdb   ; la espera de alto
	ret			;4cde
paso_mas_y:		; Un paso mas
	ld c,(ix+015h)		;4cdf   ; su tope de velocidad
	ld a,(ix+013h)		;4ce2   ; los pasos de velocidad de alto
	cp c			;4ce5
	jr nc,tope_alcanzado_y		;4ce6
	inc (ix+013h)		;4ce8   ; los pasos de velocidad de alto
	set 1,(ix+00eh)		;4ceb   ; si: se mueve de alto
	jr apunta_velocidad_y		;4cef
tope_alcanzado_y:		; Se queda en el tope
	ld (ix+013h),c		;4cf1   ; los pasos de velocidad de alto
apunta_velocidad_y:		; A la tabla
	ld (ix+014h),000h		;4cf4   ; la espera de alto
	jp velocidad_y		;4cf8   ; del paso a puntos por cuadro
frena_y:		; La inercia
	ld a,(ix+014h)		;4cfb   ; la espera de alto
	sub e			;4cfe
	ld (ix+014h),a		;4cff   ; la espera de alto
	jr c,paso_menos_y		;4d02
	ret nz			;4d04
paso_menos_y:		; Un paso menos
	ld (ix+014h),000h		;4d05   ; la espera de alto
	ld a,(ix+013h)		;4d09   ; los pasos de velocidad de alto
	and a			;4d0c
	jr z,parado_y		;4d0d
	dec (ix+013h)		;4d0f   ; los pasos de velocidad de alto
	jr nz,sigue_y		;4d12
parado_y:		; Parado de arriba abajo
	res 1,(ix+00eh)		;4d14   ; no: se mueve de alto
	ld a,(ix+007h)		;4d18   ; su rumbo
	and 0fch		;4d1b   ; sin lo de alto
	ld (ix+007h),a		;4d1d   ; su rumbo
	jp velocidad_y		;4d20   ; del paso a puntos por cuadro
sigue_y:		; Sigue deslizandose
	set 1,(ix+00eh)		;4d23   ; si: se mueve de alto
	ld (ix+014h),006h		;4d27   ; la espera de alto
	jp velocidad_y		;4d2b   ; del paso a puntos por cuadro
velocidad_x:		; Del paso a puntos por cuadro
	ld l,(ix+011h)		;4d2e   ; los pasos de velocidad de lado
	call mira_velocidad		;4d31
	ld (ix+001h),a		;4d34   ; los puntos por cuadro
	ld (ix+000h),h		;4d37   ; su velocidad de lado, la fraccion
	ret			;4d3a
velocidad_y:		; Del paso a puntos por cuadro
	ld l,(ix+013h)		;4d3b   ; los pasos de velocidad de alto
	call mira_velocidad		;4d3e
	ld (ix+004h),a		;4d41   ; los puntos por cuadro
	ld (ix+003h),h		;4d44   ; su velocidad de alto, la fraccion
	ret			;4d47
mira_velocidad:		; L: el paso. Devuelve en A los puntos y en H la fraccion
	ld h,000h		;4d48
	add hl,hl			;4d4a   ; por 2
	ld a,(ix+007h)		;4d4b   ; su rumbo
	and 00ch		;4d4e   ; va de lado?
	jr z,recto		;4d50
	ld a,(ix+007h)		;4d52   ; su rumbo
	and 003h		;4d55   ; y de arriba abajo?
	jr z,recto		;4d57
	ld de,04da6h		;4d59   ; en diagonal: 22/256 de punto por paso
	jr lee_velocidad		;4d5c
recto:		; 32/256 de punto por paso
	ld de,04d66h		;4d5e   ; 32 velocidades de 0 a 3,9 puntos por cuadro
lee_velocidad:		; Byte alto delante
	add hl,de			;4d61
	ld a,(hl)			;4d62
	inc hl			;4d63
	ld h,(hl)			;4d64
	ret			;4d65

; ----------------------------------------------------------------------
; DATOS velocidad_recta: 32 velocidades de 0 a 3,9 puntos por cuadro; el juego
;   no pasa de la 19
;   0x4d66..0x4da6  (64 bytes)
DATA_velocidad_recta:
	defb 000h,000h,000h,020h,000h,040h,000h,060h,000h,080h,000h,0a0h,000h,0c0h,000h,0e0h	; 4d66  ... .@.`........
	defb 001h,000h,001h,020h,001h,040h,001h,060h,001h,080h,001h,0a0h,001h,0c0h,001h,0e0h	; 4d76  ... .@.`........
	defb 002h,000h,002h,020h,002h,040h,002h,060h,002h,080h,002h,0a0h,002h,0c0h,002h,0e0h	; 4d86  ... .@.`........
	defb 003h,000h,003h,020h,003h,040h,003h,060h,003h,080h,003h,0a0h,003h,0c0h,003h,0e0h	; 4d96  ... .@.`........

; ----------------------------------------------------------------------
; DATOS velocidad_diagonal: Las mismas por 0,69: en diagonal no se corre mas
;   0x4da6..0x4de6  (64 bytes)
DATA_velocidad_diagonal:
	defb 000h,000h,000h,016h,000h,02ch,000h,042h,000h,058h,000h,06eh,000h,084h,000h,09ah	; 4da6  .....,.B.X.n....
	defb 000h,0b0h,000h,0c6h,000h,0dch,000h,0f2h,001h,008h,001h,01eh,001h,034h,001h,04ah	; 4db6  .............4.J
	defb 001h,060h,001h,076h,001h,08ch,001h,0a2h,001h,0b8h,001h,0ceh,001h,0e4h,001h,0fah	; 4dc6  .`.v............
	defb 002h,010h,002h,026h,002h,03ch,002h,052h,002h,068h,002h,07eh,002h,094h,002h,0aah	; 4dd6  ...&.<.R.h.~....

; ======================================================================
; CODIGO 0x4de6..0x5b79  (3475 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Hacia donde mira, pasar y tirar  =====
; ----------------------------------------------------------------------
donde_mira:		; El dibujo: siempre una diagonal
	ld e,(ix+006h)		;4de6   ; hacia donde mira
	ld a,(ix+00eh)		;4de9   ; su estado
	and 01ch		;4dec   ; tirando, pasando o caido no se gira
	jr nz,mira_alto		;4dee
	ld a,(0e018h)		;4df0   ; las teclas del que se mira
	and 00ch		;4df3   ; izquierda o derecha
	jr z,mira_alto		;4df5
	ld c,a			;4df7
	ld a,e			;4df8
	and 0f3h		;4df9   ; sin lo de lado
	or c			;4dfb
	ld (ix+006h),a		;4dfc   ; hacia donde mira
	ld e,a			;4dff
mira_alto:		; Arriba o abajo
	ld b,(ix+018h)		;4e00   ; sus marcas de valla y porteria
	ld a,b			;4e03
	and 0c2h		;4e04   ; pegado a la valla o a la porteria?
	jr nz,mira_adentro		;4e06
	ld a,(ix+00eh)		;4e08   ; su estado
	and 01ch		;4e0b
	jr nz,dibuja_mirada		;4e0d
	ld a,(0e018h)		;4e0f   ; las teclas del que se mira
	and 003h		;4e12   ; arriba o abajo
	jr z,dibuja_mirada		;4e14
	ld c,a			;4e16
	ld a,e			;4e17
	and 0fch		;4e18   ; sin lo de alto
	or c			;4e1a
	ld (ix+006h),a		;4e1b   ; hacia donde mira
	jp pon_dibujo		;4e1e   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira
mira_adentro:		; Contra la valla o la porteria mira siempre hacia dentro
	ld a,e			;4e21
	and 0fch		;4e22   ; sin lo de alto
	ld e,a			;4e24
	bit 1,b		;4e25
	jr nz,segun_la_valla		;4e27
	bit 6,b		;4e29
	jr nz,mira_arriba		;4e2b
	jr mira_abajo		;4e2d
segun_la_valla:		; La de arriba o la de abajo
	ld a,(0e025h)		;4e2f   ; la fila de la camara
	cp 005h		;4e32   ; la vista esta en la mitad de abajo?
	jr nc,mira_arriba		;4e34
mira_abajo:		; Abajo
	set 1,e		;4e36
	jr apunta_mirada		;4e38
mira_arriba:		; Arriba
	set 0,e		;4e3a
apunta_mirada:		; Se la guarda
	ld (ix+006h),e		;4e3c   ; hacia donde mira
dibuja_mirada:		; Y pone el dibujo
	jp pon_dibujo		;4e3f   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira
anima:		; Mueve las piernas si anda o si se aprieta algo
	ld a,(ix+00eh)		;4e42   ; su estado
	ld c,a			;4e45
	and 01ch		;4e46
	ret nz			;4e48
	ld a,c			;4e49
	and 003h		;4e4a   ; bits 0 y 1: se mueve
	jr nz,anda		;4e4c
	ld a,(0e018h)		;4e4e   ; las teclas del que se mira
	and 00fh		;4e51   ; alguna direccion
	jr z,parado		;4e53
anda:		; Con la animacion en marcha
	ld a,(ix+008h)		;4e55   ; su animacion
	and 080h		;4e58
	or 080h		;4e5a
	ld (ix+008h),a		;4e5c   ; su animacion
	ret			;4e5f
parado:		; El dibujo quieto
	ld a,(ix+008h)		;4e60   ; su animacion
	and 007h		;4e63
	ld (ix+008h),a		;4e65   ; su animacion
	ret			;4e68
pasa_o_tira:		; Boton A pasa, boton B tira
	bit 4,(ix+00eh)		;4e69   ; caido, no
	ret nz			;4e6d
	ld a,(ix+00eh)		;4e6e   ; su estado
	and 00ch		;4e71   ; ya esta en ello?
	jr z,mira_botones		;4e73
	dec (ix+00fh)		;4e75   ; la cuenta del golpe
	jr z,acaba_el_gesto		;4e78
	ld a,(ix+00fh)		;4e7a   ; su cuenta
	cp 00eh		;4e7d   ; a la mitad del gesto sale el disco
	jr z,sale_el_disco		;4e7f
	ret			;4e81
acaba_el_gesto:		; Otra vez a patinar
	ld a,(ix+008h)		;4e82   ; su animacion
	and 080h		;4e85
	ld (ix+008h),a		;4e87   ; su animacion
	ld a,(ix+00eh)		;4e8a   ; su estado
	and 073h		;4e8d
	ld (ix+00eh),a		;4e8f   ; su estado
	ret			;4e92
mira_botones:		; Solo quien lleva el disco
	bit 7,(ix+00eh)		;4e93   ; lleva el disco?
	ret z			;4e97
	ld hl,0e018h		;4e98   ; las teclas del que se mira
	bit 4,(hl)		;4e9b   ; GRAPH o el boton A
	jr z,mira_tiro		;4e9d
	inc hl			;4e9f
	bit 4,(hl)		;4ea0   ; si en el cuadro de antes ya se apretaba, no vale
	jr nz,mira_tiro		;4ea2
	set 2,(ix+00eh)		;4ea4   ; va a pasar
	jr empieza_gesto		;4ea8
mira_tiro:		; Espacio o el boton B
	ld hl,0e018h		;4eaa   ; las teclas del que se mira
	bit 5,(hl)		;4ead
	ret z			;4eaf
	inc hl			;4eb0
	bit 5,(hl)		;4eb1   ; recien apretado
	ret nz			;4eb3
	set 3,(ix+00eh)		;4eb4   ; va a tirar
empieza_gesto:		; 28 cuadros
	ld (ix+00fh),01ch		;4eb8   ; su cuenta
	ld (ix+008h),088h		;4ebc   ; su animacion
	jp gira_al_tirar		;4ec0   ; mira hacia donde va a mandar el disco
sale_el_disco:		; El palo golpea
	ld a,(ix+00eh)		;4ec3   ; su estado
	and 00ch		;4ec6
	ld c,a			;4ec8
	ld a,087h		;4ec9   ; el golpe del palo
	ld (0e280h),a		;4ecb   ; el sonido pedido
	ld a,(0e14eh)		;4ece   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	and 0f3h		;4ed1   ; sin lo de lado
	or c			;4ed3   ; el disco se queda con la marca de pase o de tiro
	ld (0e14eh),a		;4ed4   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	ld a,00fh		;4ed7   ; 15 cuadros sin que nadie lo coja
	ld (0e14fh),a		;4ed9   ; cuadros sin que nadie pueda cogerlo
	call lanza		;4edc   ; a donde va
	jp puede_ser_icing		;4edf   ; y si puede ser icing
gira_al_tirar:		; Mira hacia donde va a mandar el disco
	bit 2,(ix+00eh)		;4ee2   ; pasando?
	jr nz,gira_al_pasar		;4ee6
	bit 3,(ix+00eh)		;4ee8   ; tirando?
	ret z			;4eec
	ld a,(0e1deh)		;4eed   ; la marca de la porteria
	cp 0f0h		;4ef0   ; no se ve: tira hacia donde mira
	ret z			;4ef2
	cp 080h		;4ef3   ; 80: la porteria izquierda
	jr nz,mira_porteria_derecha		;4ef5
	ld a,(0e013h)		;4ef7   ; el periodo, de 0 a 2
	bit 0,a		;4efa   ; el segundo periodo? van con los campos cambiados
	jr nz,tira_a_la_izquierda		;4efc
	jr z,tira_a_la_derecha		;4efe
mira_porteria_derecha:		; La derecha
	ld a,(0e013h)		;4f00   ; el periodo, de 0 a 2
	bit 0,a		;4f03   ; el segundo periodo? van con los campos cambiados
	jr nz,tira_a_la_derecha		;4f05
tira_a_la_izquierda:		; Solo si es la del contrario
	ld a,(0e03bh)		;4f07   ; de quien es el disco
	bit 1,a		;4f0a   ; el equipo 2?
	ret z			;4f0c
	ld b,004h		;4f0d
	jr gira		;4f0f
tira_a_la_derecha:		; Igual
	ld a,(0e03bh)		;4f11   ; de quien es el disco
	bit 1,a		;4f14   ; el equipo 2?
	ret z			;4f16
	ld b,008h		;4f17
	jr gira		;4f19
gira_al_pasar:		; Hacia el companero marcado
	ld a,(0e03ah)		;4f1b   ; quien recibe, de 0 a 2: FALLO, al equipo 2 le falta sumar 3 y mira a uno del 1
	ld l,a			;4f1e
	ld h,000h		;4f1f
	add hl,hl			;4f21   ; por 4
	add hl,hl			;4f22
	ld de,0e1b1h		;4f23   ; cuatro bytes por palo
	add hl,de			;4f26
	ld a,(hl)			;4f27
	ld c,a			;4f28
	ld a,(0e1cdh)		;4f29   ; la X del disco
	sub c			;4f2c
	ld b,004h		;4f2d   ; a la izquierda...
	jr nc,gira		;4f2f
	ld b,008h		;4f31   ; ...o a la derecha
gira:		; Solo cambia de lado
	ld a,(ix+006h)		;4f33   ; hacia donde mira
	and 0f3h		;4f36   ; sin lo de lado
	or b			;4f38
	ld (ix+006h),a		;4f39   ; hacia donde mira
	ret			;4f3c

; ----------------------------------------------------------------------
; =====  Los choques entre jugadores  =====
; ----------------------------------------------------------------------
choca:		; Si acaba de tropezar con otro
	bit 4,(ix+00eh)		;4f3d   ; caido?
	jr z,mira_choque		;4f41
	dec (ix+00fh)		;4f43   ; lo que le queda en el hielo
	jr nz,mira_choque		;4f46
	res 4,(ix+00eh)		;4f48   ; en pie otra vez
	jp anima		;4f4c   ; mueve las piernas si anda o si se aprieta algo
mira_choque:		; Con quien
	ld a,(ix+017h)		;4f4f   ; sus choques
	and 018h		;4f52   ; bits 3 y 4: ha tropezado
	ret z			;4f54
	ld b,(ix+007h)		;4f55   ; su rumbo
	ld a,(ix+01ah)		;4f58   ; con quien ha tropezado
	push ix		;4f5b   ; la ficha de ahora, a salvo
	add a,a			;4f5d   ; su ficha: 32 bytes por jugador
	add a,a			;4f5e
	add a,a			;4f5f
	add a,a			;4f60
	add a,a			;4f61
	ld e,a			;4f62
	ld d,000h		;4f63
	ld ix,0e080h		;4f65   ; la ficha del primer jugador
	add ix,de		;4f69
	ld (0e02ah),ix		;4f6b   ; se la guarda
	ld a,(ix+007h)		;4f6f   ; su rumbo
	cp b			;4f72   ; van los dos igual?
	jr nz,choque_de_verdad		;4f73
	call da_la_vuelta		;4f75   ; el otro rebota
	ld l,(ix+007h)		;4f78   ; y se separan un punto
	call un_punto		;4f7b
	pop ix		;4f7e
	jp fuera_marcas		;4f80   ; se borran las marcas de choque de los dos
choque_de_verdad:		; Rumbos distintos
	pop ix		;4f83
	bit 4,(ix+00eh)		;4f85   ; caido?
	jr nz,mira_apoyado		;4f89
	ld a,08bh		;4f8b   ; el choque
	ld (0e280h),a		;4f8d   ; el sonido pedido
mira_apoyado:		; El que esta contra la valla no se mueve
	ld a,(ix+017h)		;4f90   ; sus choques
	and 0c2h		;4f93
	jr z,cambian_velocidad		;4f95
	ld a,(ix+00eh)		;4f97   ; su estado
	and 003h		;4f9a   ; bits 0 y 1: iba andando
	jr z,apoyado_yo		;4f9c
cambian_velocidad:		; Se cambian la velocidad y el rumbo
	ld a,(ix+011h)		;4f9e   ; los pasos de velocidad de lado
	ld (0e026h),a		;4fa1   ; sus pasos de velocidad de lado
	ld a,(ix+013h)		;4fa4   ; los pasos de velocidad de alto
	ld (0e027h),a		;4fa7   ; los de alto
	ld a,(ix+007h)		;4faa   ; su rumbo
	ld (0e029h),a		;4fad   ; su rumbo
	push ix		;4fb0   ; la ficha de ahora, a salvo
	ld ix,(0e02ah)		;4fb2   ; ahora, la ficha del otro
	ld a,(ix+017h)		;4fb6   ; sus choques
	and 0c2h		;4fb9
	jr z,el_otro_libre		;4fbb
	ld a,(ix+00eh)		;4fbd   ; su estado
	and 003h		;4fc0
	jr z,apoyado_el_otro		;4fc2
el_otro_libre:		; Tampoco esta contra la valla: cambio completo
	ld d,(ix+013h)		;4fc4   ; los pasos de velocidad de alto
	ld e,(ix+011h)		;4fc7   ; los pasos de velocidad de lado
	ld l,(ix+007h)		;4fca   ; su rumbo
	ld a,(0e026h)		;4fcd   ; al otro, lo mio
	ld (ix+011h),a		;4fd0   ; los pasos de velocidad de lado
	ld a,(0e027h)		;4fd3   ; los de alto
	ld (ix+013h),a		;4fd6   ; los pasos de velocidad de alto
	ld a,(0e029h)		;4fd9   ; su rumbo
	ld (ix+007h),a		;4fdc   ; su rumbo
	pop ix		;4fdf   ; y a mi, lo del otro
	ld (ix+011h),e		;4fe1   ; los pasos de velocidad de lado
	ld (ix+013h),d		;4fe4   ; los pasos de velocidad de alto
	ld (ix+007h),l		;4fe7   ; su rumbo
	jr separa_y_cae		;4fea
apoyado_yo:		; Yo estoy contra la valla
	push ix		;4fec   ; la ficha de ahora, a salvo
	ld ix,(0e02ah)		;4fee   ; la ficha del otro
	ld a,(ix+017h)		;4ff2   ; sus choques
	and 0c2h		;4ff5
	jr z,rebota_el_otro		;4ff7
	ld a,(ix+00eh)		;4ff9   ; su estado
	and 003h		;4ffc
	jr nz,rebota_el_otro		;4ffe
	pop ix		;5000
	jr ahora_el_otro		;5002
rebota_el_otro:		; El otro sale rebotado
	call da_la_vuelta		;5004   ; el rumbo contrario, en los dos ejes
	pop ix		;5007
	jr ahora_el_otro		;5009
apoyado_el_otro:		; El otro esta contra la valla
	res 3,(ix+017h)		;500b   ; no: ha tropezado
	res 4,(ix+017h)		;500f   ; no: ha tropezado
	pop ix		;5013
	call da_la_vuelta		;5015   ; el rumbo contrario, en los dos ejes
	ld l,(ix+007h)		;5018   ; su rumbo
	call un_punto		;501b
	call se_cae		;501e   ; si iba deprisa, se cae
	jp ahora_el_otro		;5021   ; lo mismo con el otro
separa_y_cae:		; Un punto aparte, y a ver quien cae
	ld l,(ix+007h)		;5024   ; su rumbo
	call un_punto		;5027
	call se_cae		;502a   ; con 17 pasos de velocidad o mas en un eje, al hielo
ahora_el_otro:		; Lo mismo con el otro
	ld a,(ix+01ah)		;502d   ; con quien ha tropezado
	push ix		;5030   ; la ficha de ahora, a salvo
	push iy		;5032   ; y sus sprites
	add a,a			;5034   ; por 8
	add a,a			;5035
	add a,a			;5036
	ld e,a			;5037
	ld d,000h		;5038
	ld iy,0e180h		;503a   ; los sprites del primero
	add iy,de		;503e
	add a,a			;5040   ; por 4
	add a,a			;5041
	ld e,a			;5042
	ld ix,0e080h		;5043   ; la ficha del primer jugador
	add ix,de		;5047
	ld l,(ix+007h)		;5049   ; su rumbo
	call un_punto		;504c
	call se_cae		;504f   ; con 17 pasos de velocidad o mas en un eje, al hielo
	pop iy		;5052
	pop ix		;5054
fuera_marcas:		; Se borran las marcas de choque de los dos
	push ix		;5056   ; la ficha de ahora, a salvo
	ld ix,(0e02ah)		;5058   ; la ficha del otro
	res 3,(ix+017h)		;505c   ; no: ha tropezado
	res 4,(ix+017h)		;5060   ; no: ha tropezado
	pop ix		;5064
	res 3,(ix+017h)		;5066   ; no: ha tropezado
	res 4,(ix+017h)		;506a   ; no: ha tropezado
	ret			;506e
un_punto:		; L: el rumbo; mueve el cuerpo un punto hacia alli
	bit 0,l		;506f   ; arriba
	jr z,un_punto_abajo		;5071
	dec (iy+000h)		;5073   ; la Y del cuerpo
	dec (iy+004h)		;5076   ; la Y de la cara
un_punto_abajo:		; Abajo
	bit 1,l		;5079
	jr z,un_punto_izquierda		;507b
	inc (iy+000h)		;507d   ; la Y del cuerpo
	inc (iy+004h)		;5080   ; la Y de la cara
un_punto_izquierda:		; Izquierda
	bit 2,l		;5083
	jr z,un_punto_derecha		;5085
	dec (iy+001h)		;5087   ; su X
	dec (iy+005h)		;508a   ; su X
un_punto_derecha:		; Derecha
	bit 3,l		;508d
	ret z			;508f
	inc (iy+001h)		;5090   ; su X
	inc (iy+005h)		;5093   ; su X
	ret			;5096
da_la_vuelta:		; El rumbo contrario, en los dos ejes
	ld a,(ix+007h)		;5097   ; su rumbo
	ld b,a			;509a
	and 00ch		;509b
	ld a,b			;509d
	jr z,vuelta_alto		;509e
	xor 00ch		;50a0   ; de lado
	ld b,a			;50a2
vuelta_alto:		; De arriba abajo
	and 003h		;50a3
	ld a,b			;50a5
	jr z,apunta_vuelta		;50a6
	xor 003h		;50a8   ; arriba por abajo
apunta_vuelta:		; Lo guarda
	ld (ix+007h),a		;50aa   ; su rumbo
	ret			;50ad
se_cae:		; Con 17 pasos de velocidad o mas en un eje, al hielo
	ld a,(ix+011h)		;50ae   ; los pasos de velocidad de lado
	cp 011h		;50b1   ; 17 de lado
	jr nc,al_hielo		;50b3
	ld a,(ix+013h)		;50b5   ; los pasos de velocidad de alto
	cp 011h		;50b8   ; o 17 de arriba abajo
	jr c,no_se_cae		;50ba
al_hielo:		; Se cae y pierde el disco
	set 4,(ix+00eh)		;50bc   ; si: caido
	ld (ix+008h),010h		;50c0   ; la animacion de la caida
	call pon_dibujo		;50c4   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira
	bit 7,(ix+00eh)		;50c7   ; lo llevaba?
	jr z,no_se_cae		;50cb
	ld a,(0e14eh)		;50cd   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	and 073h		;50d0   ; el disco queda suelto, como pasado
	or 004h		;50d2
	ld (0e14eh),a		;50d4   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	ld a,00fh		;50d7   ; 15 cuadros sin que nadie lo coja
	ld (0e14fh),a		;50d9   ; cuadros sin que nadie pueda cogerlo
	res 7,(ix+00eh)		;50dc   ; no: lleva el disco
	xor a			;50e0   ; sin icing
	ld (0e053h),a		;50e1   ; la linea donde seria icing
no_se_cae:		; Deja el gesto que tuviera
	res 3,(ix+017h)		;50e4   ; no: ha tropezado
	res 4,(ix+017h)		;50e8   ; no: ha tropezado
	ld a,(ix+00eh)		;50ec   ; su estado
	and 0f3h		;50ef   ; sin lo de lado
	ld (ix+00eh),a		;50f1   ; su estado
	ld a,028h		;50f4   ; 40 cuadros en el hielo
	ld (ix+00fh),a		;50f6   ; su cuenta
	call velocidad_x		;50f9   ; del paso a puntos por cuadro
	jp velocidad_y		;50fc   ; del paso a puntos por cuadro

; ----------------------------------------------------------------------
; =====  El disco: pegado al palo, pasado o tirado  =====
; ----------------------------------------------------------------------
va_con_el_jugador:		; Copia la ficha y el rumbo del que lo lleva y se pone en su palo
	bit 7,(ix+00eh)		;50ff   ; lo lleva alguien?
	jr z,va_solo		;5103
	push iy		;5105   ; y sus sprites
	ld l,(ix+016h)		;5107   ; quien lo lleva
	ld h,000h		;510a
	ld iy,0e180h		;510c   ; los sprites del que lo lleva
	add hl,hl			;5110   ; por 8
	add hl,hl			;5111
	add hl,hl			;5112
	ex de,hl			;5113
	add iy,de		;5114
	ex de,hl			;5116
	add hl,hl			;5117   ; por 4
	add hl,hl			;5118
	ld de,0e080h		;5119   ; y su ficha
	add hl,de			;511c
	ld de,0e140h		;511d   ; las velocidades y el rumbo, tal cual
	ld bc,00008h		;5120
	ldir		;5123   ; los copia
	ld de,00009h		;5125
	add hl,de			;5128   ; y su casilla
	ld de,0e151h		;5129   ; los pasos de velocidad del disco
	ld bc,00004h		;512c
	ldir		;512f   ; los copia
	ld a,004h		;5131   ; cuatro puntos a un lado
	ld e,(ix+006h)		;5133   ; segun donde mira
	bit 0,e		;5136
	jr nz,mira_a_un_lado		;5138
	bit 2,e		;513a
	jr nz,palo_abajo		;513c
	neg		;513e   ; la distancia, siempre positiva
palo_abajo:		; Mira abajo: 17 puntos mas abajo
	ld b,011h		;5140
	jr pon_en_el_palo		;5142
mira_a_un_lado:		; Mirando arriba
	bit 2,e		;5144
	jr nz,palo_arriba		;5146
	neg		;5148   ; la distancia, siempre positiva
palo_arriba:		; 17 puntos mas arriba
	ld b,0efh		;514a
pon_en_el_palo:		; Donde queda el disco
	add a,(iy+001h)		;514c   ; su X
	ld (0e1cdh),a		;514f   ; la X del disco
	ld a,b			;5152
	add a,(iy+000h)		;5153   ; la Y del cuerpo
	ld (0e1cch),a		;5156   ; la Y del disco
	pop iy		;5159
va_solo:		; No lo lleva nadie
	ret			;515b
lanza:		; Le da velocidad al disco: pase o tiro
	push ix		;515c   ; la ficha de ahora, a salvo
	push iy		;515e   ; y sus sprites
	ld ix,0e140h		;5160   ; la ficha del disco
	ld iy,0e1cch		;5164   ; la Y del disco
	ld a,(ix+00eh)		;5168   ; su estado
	bit 3,a		;516b   ; bit 3: tiro; bit 2: pase
	jr nz,es_tiro		;516d
	bit 2,a		;516f
	ret z			;5171
	and 07fh		;5172   ; ya no lo lleva nadie
	ld (ix+00eh),a		;5174   ; su estado
	ld a,00dh		;5177
	ld (0e028h),a		;5179   ; queda en la variable de paso
	ld a,(0e03ah)		;517c   ; a quien iria el pase
	ld c,a			;517f
	ld a,(0e014h)		;5180   ; que ficha se mira, de 0 a 6
	cp 003h		;5183   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,pase_del_dos		;5185   ; el equipo del que pasa
	ld a,c			;5187
	jr hay_companero		;5188
pase_del_dos:		; Los tres ultimos
	ld a,c			;518a
	add a,003h		;518b
hay_companero:		; Si el marcado es el mismo, tira recto
	cp (ix+016h)		;518d   ; quien lo lleva
	jp z,tiro_recto		;5190   ; hacia donde se mueve, a 3 puntos por cuadro
	ld hl,00280h		;5193   ; el pase: 2,5 puntos por cuadro en el eje mas largo
	ld (0e026h),hl		;5196   ; la velocidad del pase
	ld (0e059h),a		;5199   ; quien lo recibe se queda quieto esperandolo
	ld l,a			;519c
	ld h,000h		;519d
	add hl,hl			;519f   ; por 4
	add hl,hl			;51a0
	ld de,0e1b0h		;51a1   ; apunta al palo del que recibe
	add hl,de			;51a4
	ld a,(hl)			;51a5
	ld e,a			;51a6
	inc hl			;51a7
	ld a,(hl)			;51a8
	ld d,a			;51a9
	jr reparte_velocidad		;51aa
es_tiro:		; A la porteria marcada
	and 07fh		;51ac
	ld (ix+00eh),a		;51ae   ; su estado
	ld a,010h		;51b1
	ld (0e028h),a		;51b3   ; queda en la variable de paso
	ld a,(0e1deh)		;51b6   ; el dibujo de la mira: 80 izquierda, 7C derecha, F0 ninguna
	cp 0f0h		;51b9   ; no se ve porteria: recto
	jr z,tiro_recto		;51bb
	cp 080h		;51bd   ; la izquierda?
	jr nz,porteria_derecha_vista		;51bf
	ld a,(ix+016h)		;51c1   ; quien lo lleva
	cp 003h		;51c4
	jr nc,ataca_a_la_izquierda		;51c6
	jr ataca_a_la_derecha		;51c8
porteria_derecha_vista:		; La derecha
	ld a,(ix+016h)		;51ca   ; quien lo lleva
	cp 003h		;51cd
	jr nc,ataca_a_la_derecha		;51cf
ataca_a_la_izquierda:		; En el segundo periodo, cada uno a la otra
	ld a,(0e013h)		;51d1   ; el periodo, de 0 a 2
	bit 0,a		;51d4   ; el segundo periodo? van con los campos cambiados
	jr z,tiro_recto		;51d6
	jr tiro_apuntado		;51d8
ataca_a_la_derecha:		; Igual
	ld a,(0e013h)		;51da   ; el periodo, de 0 a 2
	bit 0,a		;51dd   ; el segundo periodo? van con los campos cambiados
	jr nz,tiro_recto		;51df
tiro_apuntado:		; A la altura de la marca
	ld hl,00300h		;51e1   ; el tiro: 3 puntos por cuadro en el eje mas largo
	ld (0e026h),hl		;51e4   ; la velocidad del tiro
	ld a,(0e1dch)		;51e7   ; la Y de la mira
	ld e,a			;51ea
	ld a,(0e1ddh)		;51eb   ; la X de la mira
	ld d,a			;51ee
reparte_velocidad:		; Un eje a tope y el otro en proporcion
	ld hl,(0e026h)		;51ef   ; la velocidad del tiro
	ex de,hl			;51f2
	call reparte		;51f3
	ld (ix+000h),l		;51f6   ; la velocidad de lado
	ld (ix+001h),h		;51f9   ; los puntos por cuadro
	ld (ix+003h),e		;51fc   ; y la de arriba abajo
	ld (ix+004h),d		;51ff   ; los puntos por cuadro
	ld a,c			;5202   ; cuadros que tardara en llegar
	ld (0e05ah),a		;5203   ; lo que le falta al pase para llegar
	ld a,b			;5206
	ld (0e05bh),a		;5207   ; su byte alto
	pop iy		;520a
	pop ix		;520c
	ret			;520e
tiro_recto:		; Hacia donde se mueve, a 3 puntos por cuadro
	ld hl,00300h		;520f
	ld a,(ix+007h)		;5212   ; su rumbo
	and a			;5215
	jr nz,recto_x		;5216   ; si esta parado...
	ld a,(ix+006h)		;5218   ; ...hacia donde mira
	ld (ix+007h),a		;521b   ; su rumbo
recto_x:		; Se mueve de lado?
	ld c,a			;521e
	and 00ch		;521f
	jr z,recto_sin_x		;5221
	ld (ix+000h),l		;5223   ; su velocidad de lado, la fraccion
	ld (ix+001h),h		;5226   ; los puntos por cuadro
	jr recto_y		;5229
recto_sin_x:		; No
	ld (ix+000h),l		;522b   ; su velocidad de lado, la fraccion
	ld (ix+001h),l		;522e   ; los puntos por cuadro
recto_y:		; Se mueve de arriba abajo?
	ld a,c			;5231
	and 003h		;5232
	jr z,recto_sin_y		;5234
	ld (ix+003h),l		;5236   ; su velocidad de alto, la fraccion
	ld (ix+004h),h		;5239   ; los puntos por cuadro
	jr acaba_lanza		;523c
recto_sin_y:		; No
	ld (ix+003h),l		;523e   ; su velocidad de alto, la fraccion
	ld (ix+004h),l		;5241   ; los puntos por cuadro
acaba_lanza:		; Recupera los registros
	pop iy		;5244
	pop ix		;5246
	ret			;5248
ret_suelto:		; Un ret detras de otro: no llega nadie
	ret			;5249
reparte:		; HL: a donde; DE: la velocidad mas alta. Devuelve HL y DE, y en BC los cuadros
	ld a,(iy+001h)		;524a   ; su X
	sub h			;524d   ; la distancia de lado
	jr z,reparte_alto		;524e
	jr c,reparte_derecha		;5250   ; a que lado cae
	set 2,(ix+007h)		;5252   ; a la izquierda
	res 3,(ix+007h)		;5256   ; no: rumbo a la derecha
	jr reparte_alto		;525a
reparte_derecha:		; A la derecha
	neg		;525c   ; la distancia, siempre positiva
	set 3,(ix+007h)		;525e   ; si: rumbo a la derecha
	res 2,(ix+007h)		;5262   ; no: rumbo a la izquierda
reparte_alto:		; La de arriba abajo
	ld h,a			;5266
	ld a,(iy+000h)		;5267   ; la Y del disco
	sub l			;526a
	jr z,cual_es_mas		;526b
	jr c,reparte_abajo		;526d
	set 0,(ix+007h)		;526f   ; arriba
	res 1,(ix+007h)		;5273   ; no: rumbo abajo
	jr cual_es_mas		;5277
reparte_abajo:		; Abajo
	neg		;5279   ; la distancia, siempre positiva
	set 1,(ix+007h)		;527b   ; si: rumbo abajo
	res 0,(ix+007h)		;527f   ; no: rumbo arriba
cual_es_mas:		; El eje mas largo se lleva la velocidad
	ld l,a			;5283
	ld a,d			;5284
	or e			;5285
	jr z,sin_reparto		;5286   ; sin velocidad no hay nada que repartir
	ld a,l			;5288
	sub h			;5289
	jr z,los_dos_iguales		;528a   ; iguales?
	jr nc,largo_el_alto		;528c   ; que eje es mas largo
	push hl			;528e   ; el largo es el de lado
	ld l,000h		;528f   ; por 256: la distancia, con fraccion
	call cuantas_veces		;5291   ; los cuadros: distancia entre velocidad
	ld a,b			;5294
	or c			;5295
	pop hl			;5296
	jr z,sin_reparto		;5297   ; llega en cero cuadros
	push de			;5299
	push bc			;529a
	ld h,l			;529b
	ld l,000h		;529c   ; por 256
	ld d,b			;529e
	ld e,c			;529f
	call cuantas_veces		;52a0   ; y el otro eje, distancia entre cuadros
	ld d,b			;52a3
	ld e,c			;52a4
	pop bc			;52a5
	pop hl			;52a6
	ret			;52a7
los_dos_iguales:		; 45 grados
	ld h,l			;52a8
	ld l,000h		;52a9
	call cuantas_veces		;52ab   ; BC = HL / DE, restando
sin_reparto:		; Los dos a la misma velocidad
	ld h,d			;52ae
	ld l,e			;52af
	ret			;52b0
largo_el_alto:		; El largo es el de arriba abajo
	push hl			;52b1
	ld h,l			;52b2
	ld l,000h		;52b3
	call cuantas_veces		;52b5   ; BC = HL / DE, restando
	ld a,b			;52b8
	or c			;52b9
	pop hl			;52ba
	jr z,sin_reparto		;52bb
	push de			;52bd
	push bc			;52be
	ld l,000h		;52bf
	ld d,b			;52c1
	ld e,c			;52c2
	call cuantas_veces		;52c3   ; BC = HL / DE, restando
	ld h,b			;52c6
	ld l,c			;52c7
	pop bc			;52c8
	pop de			;52c9
	ret			;52ca
cuantas_veces:		; BC = HL / DE, restando
	ld bc,00000h		;52cb   ; todavia ninguna
una_resta:		; Cabe otra vez?
	sbc hl,de		;52ce
	jr c,fin_de_restas		;52d0
	inc bc			;52d2   ; una mas
	jr una_resta		;52d3
fin_de_restas:		; Ya no
	ret			;52d5

; ----------------------------------------------------------------------
; =====  Los que no se ven  =====
; ----------------------------------------------------------------------
vuelven_los_de_fuera:		; Cada 32 cuadros, una casilla hacia la vista
	ld a,(0e030h)		;52d6   ; la cuenta de cuadros
	and 01fh		;52d9   ; uno de cada 32 cuadros
	ret nz			;52db
	ld ix,0e080h		;52dc   ; la ficha del primer jugador
	ld b,007h		;52e0   ; 7 veces
uno_de_fuera:		; Los siete
	bit 7,(ix+010h)		;52e2   ; en pantalla?
	jr nz,siguiente_de_fuera		;52e6
	call una_casilla		;52e8
siguiente_de_fuera:		; La ficha siguiente
	ld de,00020h		;52eb   ; la ficha siguiente
	add ix,de		;52ee
	djnz uno_de_fuera		;52f0
	ret			;52f2
una_casilla:		; IX: la ficha; se acerca a la vista
	ld l,(ix+01bh)		;52f3   ; su columna en la pista
	ld h,(ix+01ch)		;52f6   ; su fila en la pista
	ld a,(0e025h)		;52f9   ; la fila de la camara
	ld c,a			;52fc
	sub h			;52fd
	jr c,por_debajo		;52fe
	inc h			;5300   ; la vista esta mas abajo
	ld (ix+01ch),h		;5301   ; su fila en la pista
	ret			;5304
por_debajo:		; Mas alla de la fila 20 de la vista
	ld a,c			;5305
	add a,014h		;5306
	sub h			;5308
	jr nc,por_un_lado		;5309
	dec h			;530b
	ld (ix+01ch),h		;530c   ; su fila en la pista
	ret			;530f
por_un_lado:		; De lado
	ld a,(0e024h)		;5310   ; la columna de la camara
	ld c,a			;5313
	sub l			;5314
	jr c,por_la_derecha		;5315
	inc l			;5317
	ld (ix+01bh),l		;5318   ; su columna en la pista
	ret			;531b
por_la_derecha:		; Mas alla de la columna 30
	ld a,c			;531c
	add a,01eh		;531d
	sub l			;531f
	jr nc,ya_dentro		;5320
	dec l			;5322
	ld (ix+01bh),l		;5323   ; su columna en la pista
ya_dentro:		; Dentro: nada
	ret			;5326

; ----------------------------------------------------------------------
; =====  Icing  =====
; ----------------------------------------------------------------------
puede_ser_icing:		; Al pasar o tirar: desde el campo propio puede ser icing
	ld hl,0e014h		;5327   ; que ficha se mira, de 0 a 6
	ld de,0e053h		;532a   ; la linea de fondo donde seria icing, o cero
	ld a,(0e013h)		;532d   ; el periodo, de 0 a 2
	and 001h		;5330
	jr nz,segundo_periodo		;5332
	ld a,(ix+01bh)		;5334   ; su columna en la pista
	cp 021h		;5337   ; de que lado de la linea del centro
	jr nc,desde_la_derecha		;5339
	ld a,(hl)			;533b
	cp 003h		;533c   ; desde la mitad izquierda solo cuenta el equipo que ataca a la derecha
	jr c,sin_icing		;533e
icing_derecha:		; La linea derecha: columna 58
	ld a,03ah		;5340
	ld (de),a			;5342
	ret			;5343
sin_icing:		; No cuenta
	sub a			;5344
	ld (de),a			;5345
	ret			;5346
desde_la_derecha:		; Desde la mitad derecha
	ld a,(hl)			;5347
	cp 003h		;5348
	jr nc,sin_icing		;534a
icing_izquierda:		; La linea izquierda: columna 7
	ld a,007h		;534c
	ld (de),a			;534e
	ret			;534f
segundo_periodo:		; Los campos, cambiados
	ld a,(ix+01bh)		;5350   ; su columna en la pista
	cp 021h		;5353   ; la columna 33
	jr nc,segundo_derecha		;5355
	ld a,(hl)			;5357
	cp 003h		;5358
	jr nc,sin_icing		;535a
	jr icing_derecha		;535c
segundo_derecha:		; Desde la mitad derecha
	ld a,(hl)			;535e
	cp 003h		;535f
	jr c,sin_icing		;5361
	jr icing_izquierda		;5363
mira_icing:		; El disco ha llegado solo al fondo?
	bit 7,(ix+00eh)		;5365   ; lo lleva alguien: no
	ret nz			;5369
	ld a,(ix+01bh)		;536a   ; su columna en la pista
	cp 03ah		;536d   ; el fondo derecho
	jr nc,en_el_fondo		;536f
	cp 008h		;5371   ; y el izquierdo
	ret nc			;5373
en_el_fondo:		; Es la linea que tocaba?
	ld c,a			;5374
	ld a,(0e053h)		;5375   ; la linea donde seria icing
	and a			;5378
	ret z			;5379   ; no hay icing pendiente
	cp c			;537a
	ret nz			;537b
	ld a,(0e15ch)		;537c   ; la fila del disco
	cp 00bh		;537f   ; delante de la porteria, filas 11 a 18, no se pita
	jr c,icing		;5381
	cp 013h		;5383
	ret c			;5385
icing:		; Se apunta, y el saque en la esquina de ese fondo
	ld a,(0e037h)		;5386   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	or 040h		;5389   ; bit 6: icing
	ld (0e037h),a		;538b   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ld c,000h		;538e
	ld a,(0e15bh)		;5390   ; la columna del disco
	cp 021h		;5393   ; a la derecha del centro
	jr nc,icing_abajo		;5395
	set 2,c		;5397
icing_abajo:		; En la mitad de abajo
	ld a,(0e15ch)		;5399   ; la fila del disco
	cp 00fh		;539c
	jr c,icing_saque		;539e
	set 1,c		;53a0
icing_saque:		; La marca del saque: siempre impar
	set 0,c		;53a2
	ld a,c			;53a4
	ld (0e058h),a		;53a5   ; donde se saca
	ret			;53a8
resto_fondo:		; Seis instrucciones que nadie llama: comparan la columna con 63 y con 4 y vuelven, o caen en vallas_y_disco
	ld a,(ix+01bh)		;53a9   ; su columna en la pista
	cp 03fh		;53ac   ; la columna 63
	jr nc,resto_fondo_b		;53ae
	cp 004h		;53b0   ; la columna 4
	jr c,resto_fondo_b		;53b2
	ret			;53b4
resto_fondo_b:		; ld a,a: no hace nada
	ld a,a			;53b5

; ----------------------------------------------------------------------
; =====  Vallas, porterias y disco  =====
; ----------------------------------------------------------------------
vallas_y_disco:		; Lo que puede tocar un jugador
	call cuenta_botones		;53b6   ; los cuadros desde que cada equipo apreto un boton
	call vallas_del_jugador		;53b9   ; las vallas
	call coge_el_disco		;53bc   ; el disco
	call portero_para_jugador		;53bf   ; el portero
	jp porteria_para_jugador		;53c2   ; y la porteria
vallas_del_jugador:		; No deja pasar y le quita la velocidad
	res 1,(ix+017h)		;53c5   ; no: contra la valla
	res 1,(ix+018h)		;53c9   ; no: cerca de la valla
	ld a,(0e024h)		;53cd   ; la columna de la camara
	cp 006h		;53d0   ; las seis primeras columnas: se ve la valla izquierda
	jr c,valla_de_lado		;53d2
	sub 01eh		;53d4   ; o las seis ultimas: la derecha
	jr c,valla_de_alto		;53d6
	add a,006h		;53d8
valla_de_lado:		; La X de la valla segun la camara
	ld l,a			;53da
	ld h,000h		;53db
	ld de,05be1h		;53dd   ; La X de las vallas de los lados para un jugador
	add hl,de			;53e0
	ld b,(ix+007h)		;53e1   ; su rumbo
	ld a,(0e024h)		;53e4   ; la columna de la camara
	cp 006h		;53e7
	ld a,(hl)			;53e9
	jr nc,valla_derecha		;53ea
	cp (iy+001h)		;53ec   ; su X
	jp c,valla_de_alto		;53ef   ; las de arriba y abajo
	res 2,b		;53f2   ; pierde ese rumbo
	ld (ix+002h),0ffh		;53f4   ; la fraccion de X
	jr contra_la_valla		;53f8
valla_derecha:		; Lo mismo a la derecha
	cp (iy+001h)		;53fa   ; su X
	jr nc,valla_de_alto		;53fd
	inc a			;53ff
	res 3,b		;5400
	ld (ix+002h),000h		;5402   ; la fraccion de X
contra_la_valla:		; Lo pone en la valla y parado de lado
	ld (iy+001h),a		;5406   ; su X
	ld (iy+005h),a		;5409   ; su X
	ld (ix+011h),000h		;540c   ; los pasos de velocidad de lado
	res 0,(ix+00eh)		;5410   ; no: se mueve de lado
	ld (ix+007h),b		;5414   ; su rumbo
	set 1,(ix+017h)		;5417   ; si: contra la valla
valla_de_alto:		; Las de arriba y abajo
	ld a,(0e025h)		;541b   ; la fila de la camara
	cp 002h		;541e   ; dos filas arriba
	jr c,valla_alto		;5420
	sub 009h		;5422   ; y dos abajo
	jr c,cerca_de_la_valla		;5424
	add a,002h		;5426
valla_alto:		; La Y de la valla segun la camara
	add a,a			;5428   ; por 2
	ld l,a			;5429
	ld h,000h		;542a
	ld de,05bfbh		;542c   ; La Y de las vallas de arriba y abajo
	add hl,de			;542f
	ld b,(ix+007h)		;5430   ; su rumbo
	ld a,(0e025h)		;5433   ; la fila de la camara
	cp 002h		;5436
	ld a,(hl)			;5438
	jr nc,valla_abajo		;5439
	cp (iy+000h)		;543b   ; la Y del cuerpo
	jr c,cerca_de_la_valla		;543e
	ld (ix+005h),0ffh		;5440   ; la fraccion de Y
	res 0,b		;5444
	jr contra_la_valla_alto		;5446
valla_abajo:		; La de abajo
	cp (iy+000h)		;5448   ; la Y del cuerpo
	jr nc,cerca_de_la_valla		;544b
	inc a			;544d
	res 1,b		;544e
	ld (ix+005h),000h		;5450   ; la fraccion de Y
contra_la_valla_alto:		; Lo pone en la valla y parado
	ld (iy+000h),a		;5454   ; la Y del cuerpo
	ld (iy+004h),a		;5457   ; la Y de la cara
	ld (ix+013h),000h		;545a   ; los pasos de velocidad de alto
	res 1,(ix+00eh)		;545e   ; no: se mueve de alto
	ld (ix+007h),b		;5462   ; su rumbo
	set 1,(ix+017h)		;5465   ; si: contra la valla
cerca_de_la_valla:		; El segundo valor: esta muy cerca, y mira hacia dentro
	inc hl			;5469
	ld a,(hl)			;546a
	cp 060h		;546b
	jr nc,cerca_abajo		;546d
	cp (iy+000h)		;546f   ; la Y del cuerpo
	jr nc,marca_cerca		;5472
	ret			;5474
cerca_abajo:		; Abajo
	cp (iy+000h)		;5475   ; la Y del cuerpo
	ret nc			;5478
marca_cerca:		; Lo apunta
	set 1,(ix+018h)		;5479   ; si: cerca de la valla
	ret			;547d
vallas_del_disco:		; El disco rebota
	res 1,(ix+017h)		;547e   ; no: contra la valla
	res 1,(ix+018h)		;5482   ; no: cerca de la valla
	ld a,(0e024h)		;5486   ; la columna de la camara
	cp 006h		;5489
	jr c,disco_valla_lado		;548b
	sub 01eh		;548d
	jr c,disco_valla_alto		;548f
	add a,006h		;5491
disco_valla_lado:		; La X de la valla segun la camara
	ld l,a			;5493
	ld h,000h		;5494
	ld de,05beeh		;5496   ; Y para el disco
	add hl,de			;5499
	ld b,(ix+007h)		;549a   ; su rumbo
	ld a,(0e024h)		;549d   ; la columna de la camara
	cp 006h		;54a0
	ld a,(hl)			;54a2
	jr nc,disco_valla_derecha		;54a3
	cp (iy+001h)		;54a5   ; su X
	jp c,disco_valla_alto		;54a8   ; las de arriba y abajo
	ld (ix+002h),0ffh		;54ab   ; la fraccion de X
	set 3,b		;54af   ; da la vuelta
	res 2,b		;54b1
	jr disco_rebota		;54b3
disco_valla_derecha:		; A la derecha
	cp (iy+001h)		;54b5   ; su X
	jr nc,disco_valla_alto		;54b8
	inc a			;54ba
	ld (ix+002h),000h		;54bb   ; la fraccion de X
	set 2,b		;54bf
	res 3,b		;54c1
disco_rebota:		; Rebota y pierde un cuarto de velocidad
	ld (iy+001h),a		;54c3   ; su X
	ld (ix+007h),b		;54c6   ; su rumbo
	call pierde_un_cuarto		;54c9   ; las dos velocidades por tres cuartos, y el tiro pasa a ser pase
	bit 7,(ix+00eh)		;54cc   ; lleva el disco?
	jr nz,disco_valla_alto		;54d0
	ld a,08ch		;54d2   ; el rebote
	ld (0e280h),a		;54d4   ; el sonido pedido
disco_valla_alto:		; Las de arriba y abajo
	ld a,(0e025h)		;54d7   ; la fila de la camara
	cp 002h		;54da
	jr c,disco_valla_alto_y		;54dc
	sub 009h		;54de
	ret c			;54e0
	add a,002h		;54e1
disco_valla_alto_y:		; La Y segun la camara
	ld l,a			;54e3
	ld h,000h		;54e4
	ld de,05c05h		;54e6   ; Y para el disco
	add hl,de			;54e9
	ld b,(ix+007h)		;54ea   ; su rumbo
	ld a,(0e025h)		;54ed   ; la fila de la camara
	cp 002h		;54f0
	ld a,(hl)			;54f2
	jr nc,disco_valla_abajo		;54f3
	cp (iy+000h)		;54f5   ; la Y del disco
	ret c			;54f8
	ld (ix+005h),0ffh		;54f9   ; la fraccion de Y
	set 1,b		;54fd
	res 0,b		;54ff
	jp disco_rebota_alto		;5501
disco_valla_abajo:		; La de abajo
	cp (iy+000h)		;5504   ; la Y del disco
	ret nc			;5507
	inc a			;5508
	ld (ix+005h),000h		;5509   ; la fraccion de Y
	set 0,b		;550d
	res 1,b		;550f
disco_rebota_alto:		; Rebota
	ld (iy+000h),a		;5511   ; la Y del disco
	ld (ix+007h),b		;5514   ; su rumbo
	ld a,08ch		;5517   ; el rebote
	ld (0e280h),a		;5519   ; el sonido pedido
	jp pierde_un_cuarto		;551c   ; las dos velocidades por tres cuartos, y el tiro pasa a ser pase
pierde_un_cuarto:		; Las dos velocidades por tres cuartos, y el tiro pasa a ser pase: ya se puede coger
	push ix		;551f   ; la ficha de ahora, a salvo
	ld ix,0e140h		;5521   ; la ficha del disco
	res 3,(ix+00eh)		;5525   ; no: tirando
	set 2,(ix+00eh)		;5529   ; si: pasando
	pop ix		;552d
	ld hl,(0e140h)		;552f   ; la ficha del disco
	call por_tres_cuartos		;5532
	ld (0e140h),hl		;5535   ; la ficha del disco
	ld hl,(0e143h)		;5538   ; su velocidad de alto
	call por_tres_cuartos		;553b
	ld (0e143h),hl		;553e   ; su velocidad de alto
	ret			;5541
por_tres_cuartos:		; HL
	ld b,h			;5542   ; una vez
	ld c,l			;5543
	add hl,hl			;5544   ; por 2
	add hl,bc			;5545   ; tres
	srl h		;5546
	rr l		;5548   ; entre cuatro
	srl h		;554a
	rr l		;554c
	ret			;554e

; ----------------------------------------------------------------------
; =====  Quien tropieza con quien  =====
; ----------------------------------------------------------------------
tropiezos:		; Cada uno de los seis contra los otros cinco
	ld ix,0e080h		;554f   ; la ficha del primer jugador
	ld iy,0e180h		;5553   ; los sprites del primero
	sub a			;5557
	ld (0e014h),a		;5558   ; que ficha se mira, de 0 a 6
tropieza_uno:		; Si esta en pantalla
	bit 7,(ix+010h)		;555b   ; en pantalla?
	jr z,siguiente_tropiezo		;555f
	ld b,006h		;5561
	ld hl,0e180h		;5563   ; los sprites del primero
	ld de,0e090h		;5566   ; que rutina le toca al primero
contra_otro:		; El otro
	push hl			;5569
	push de			;556a
	ld a,(de)			;556b
	and a			;556c   ; fuera de la vista: no
	jr z,otro_mas		;556d
	ld a,(0e014h)		;556f   ; que ficha se mira, de 0 a 6
	ld c,a			;5572
	ld a,006h		;5573
	sub b			;5575
	cp c			;5576
	jp z,otro_mas		;5577   ; consigo mismo: no
	inc hl			;557a
	ld c,(hl)			;557b
	dec hl			;557c
	ld e,00ch		;557d   ; doce puntos a la derecha...
	ld a,(iy+000h)		;557f   ; la Y del cuerpo
	sub (hl)			;5582
	jr nc,cerca_de_alto		;5583
	ld e,0f4h		;5585   ; ...o a la izquierda
	neg		;5587   ; la distancia, siempre positiva
cerca_de_alto:		; A menos de 12 puntos de alto
	cp 00ch		;5589
	jp nc,otro_mas		;558b   ; el siguiente
	ld (0e026h),a		;558e   ; la distancia de alto
	ld d,00ch		;5591
	ld a,(iy+001h)		;5593   ; su X
	sub c			;5596
	jr nc,cerca_de_lado		;5597
	ld d,0f4h		;5599
	neg		;559b   ; la distancia, siempre positiva
cerca_de_lado:		; Y a menos de 12 de lado
	cp 00ch		;559d
	jr nc,otro_mas		;559f
	ld c,a			;55a1
	ld a,(0e026h)		;55a2   ; la distancia de alto
	cp c			;55a5   ; por donde se tocan menos
	jr c,aparta_de_lado		;55a6
	ld a,(hl)			;55a8
	add a,e			;55a9   ; lo aparta de arriba abajo
	ld (iy+000h),a		;55aa   ; la Y del cuerpo
	ld (iy+004h),a		;55ad   ; la Y de la cara
	jr apunta_tropiezo		;55b0
aparta_de_lado:		; Lo aparta de lado
	inc hl			;55b2
	ld a,(hl)			;55b3
	add a,d			;55b4
	ld (iy+001h),a		;55b5   ; su X
	ld (iy+005h),a		;55b8   ; su X
apunta_tropiezo:		; Se guarda con quien
	set 3,(ix+017h)		;55bb   ; si: ha tropezado
	ld a,006h		;55bf
	sub b			;55c1
	ld (ix+01ah),a		;55c2   ; con quien ha tropezado
	pop de			;55c5
	pop hl			;55c6
	jr siguiente_tropiezo		;55c7
otro_mas:		; El siguiente
	pop de			;55c9
	ld hl,00020h		;55ca
	add hl,de			;55cd
	ex de,hl			;55ce
	pop hl			;55cf
	push de			;55d0
	ld de,00008h		;55d1   ; sus sprites
	add hl,de			;55d4
	pop de			;55d5
	djnz contra_otro		;55d6
	res 3,(ix+017h)		;55d8   ; no: ha tropezado
siguiente_tropiezo:		; El jugador siguiente
	ld a,(0e014h)		;55dc   ; que ficha se mira, de 0 a 6
	inc a			;55df
	ld (0e014h),a		;55e0   ; que ficha se mira, de 0 a 6
	cp 006h		;55e3
	ret z			;55e5
	ld de,00008h		;55e6   ; sus sprites
	add iy,de		;55e9
	ld de,00020h		;55eb   ; la ficha siguiente
	add ix,de		;55ee
	jp tropieza_uno		;55f0   ; si esta en pantalla

; ----------------------------------------------------------------------
; =====  Coger el disco  =====
; ----------------------------------------------------------------------
coge_el_disco:		; Le basta tocarlo, con el cuerpo o con el palo
	ld a,(0e14fh)		;55f3   ; cuadros sin que nadie pueda cogerlo
	and a			;55f6   ; recien pasado, tirado o robado: todavia no
	ret nz			;55f7
	ld a,(ix+00eh)		;55f8   ; su estado
	and 090h		;55fb   ; caido o ya con el: no
	ret nz			;55fd
	ld a,(0e03bh)		;55fe   ; de quien es el disco
	ld b,a			;5601
	bit 0,b		;5602   ; lo lleva alguien?
	jr z,con_el_cuerpo		;5604
	ld a,(0e014h)		;5606   ; que ficha se mira, de 0 a 6
	bit 1,b		;5609
	jr nz,lo_lleva_el_dos		;560b
	cp 003h		;560d   ; del mismo equipo no se quita
	jr nc,con_el_cuerpo		;560f
	ret			;5611
lo_lleva_el_dos:		; El equipo 2
	cp 003h		;5612
	ret nc			;5614
con_el_cuerpo:		; A menos de 8 puntos
	ld a,(0e1cdh)		;5615   ; la X del disco
	sub (iy+001h)		;5618   ; su X
	jr nc,alto_del_cuerpo		;561b
	neg		;561d   ; la distancia, siempre positiva
alto_del_cuerpo:		; Y de alto
	sub 008h		;561f
	jp nc,con_el_palo		;5621   ; el mismo equipo no se lo quita
	ld a,(0e1cch)		;5624   ; la Y del disco
	sub (iy+000h)		;5627   ; la Y del cuerpo
	jr nc,dentro_del_cuerpo		;562a
	neg		;562c   ; la distancia, siempre positiva
dentro_del_cuerpo:		; Menos de 8
	sub 008h		;562e
	jp nc,con_el_palo		;5630   ; el mismo equipo no se lo quita
toca_el_disco:		; Suelto se coge; tirado, le rebota
	ld a,(0e14eh)		;5633   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	bit 3,a		;5636
	jr nz,le_da_el_tiro		;5638
	ld hl,0e08eh		;563a   ; se lo quita a quien lo tuviera
	ld de,00020h		;563d
	ld b,006h		;5640   ; 6 veces
quita_a_todos:		; Los seis
	res 7,(hl)		;5642
	add hl,de			;5644
	djnz quita_a_todos		;5645
	set 7,(ix+00eh)		;5647   ; si: lleva el disco
	ld e,(ix+006h)		;564b   ; hacia donde mira
	bit 0,e		;564e
	jr nz,cogido_arriba		;5650
	ld b,011h		;5652   ; el disco, a su palo
	ld c,004h		;5654
	bit 2,e		;5656
	jr nz,cogido		;5658
	ld c,0fch		;565a
	jr cogido		;565c
cogido_arriba:		; Mirando arriba
	ld c,004h		;565e
	ld b,0efh		;5660
	bit 2,e		;5662
	jr nz,cogido		;5664
	ld c,0fch		;5666
cogido:		; Donde queda
	ld a,c			;5668
	add a,(iy+001h)		;5669   ; su X
	ld (0e1cdh),a		;566c   ; la X del disco
	ld a,b			;566f
	add a,(iy+000h)		;5670   ; la Y del cuerpo
	ld (0e1cch),a		;5673   ; la Y del disco
	ld hl,0e14eh		;5676   ; el estado del disco: 7, lo llevan; 3, tiro; 2, pase
	set 7,(hl)		;5679   ; lo lleva alguien, y ya no es pase ni tiro
	res 2,(hl)		;567b
	res 3,(hl)		;567d
	ld a,(0e014h)		;567f   ; que ficha se mira, de 0 a 6
	ld (0e156h),a		;5682   ; quien lleva el disco
	ld a,010h		;5685   ; 16 cuadros sin que se lo puedan quitar
	ld (0e14fh),a		;5687   ; cuadros sin que nadie pueda cogerlo
	ret			;568a
le_da_el_tiro:		; El tiro le da: rebota a media velocidad
	push ix		;568b   ; la ficha de ahora, a salvo
	ld ix,0e140h		;568d   ; la ficha del disco
	res 3,(ix+00eh)		;5691   ; el tiro pasa a ser pase
	set 2,(ix+00eh)		;5695   ; si: pasando
	ld a,(ix+007h)		;5699   ; su rumbo
	ld c,a			;569c
	and 00ch		;569d
	ld a,c			;569f   ; da la vuelta de lado
	jr z,rebota_alto		;56a0
	xor 00ch		;56a2   ; izquierda por derecha
	ld c,a			;56a4
rebota_alto:		; Y de arriba abajo
	and 003h		;56a5
	jr z,media_velocidad		;56a7
	ld a,c			;56a9
	xor 003h		;56aa   ; arriba por abajo
	ld c,a			;56ac
media_velocidad:		; Las dos, a la mitad
	ld (ix+007h),c		;56ad   ; su rumbo
	ld l,(ix+000h)		;56b0   ; su velocidad de lado, la fraccion
	ld h,(ix+001h)		;56b3   ; los puntos por cuadro
	srl h		;56b6
	rr l		;56b8
	ld (ix+000h),l		;56ba   ; su velocidad de lado, la fraccion
	ld (ix+001h),h		;56bd   ; los puntos por cuadro
	ld l,(ix+003h)		;56c0   ; su velocidad de alto, la fraccion
	ld h,(ix+004h)		;56c3   ; los puntos por cuadro
	srl h		;56c6
	rr l		;56c8
	ld (ix+003h),l		;56ca   ; su velocidad de alto, la fraccion
	ld (ix+004h),h		;56cd   ; los puntos por cuadro
	ld (ix+00fh),014h		;56d0   ; 20 cuadros sin que nadie lo coja
	pop ix		;56d4
	ret			;56d6
con_el_palo:		; El mismo equipo no se lo quita
	ld a,(0e03bh)		;56d7   ; de quien es el disco
	ld b,a			;56da
	bit 0,b		;56db
	jr z,mira_el_palo		;56dd
	ld a,(0e014h)		;56df   ; que ficha se mira, de 0 a 6
	bit 1,b		;56e2
	jr nz,palo_del_dos		;56e4
	cp 003h		;56e6   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,mira_el_palo		;56e8
	ret			;56ea
palo_del_dos:		; El equipo 2
	cp 003h		;56eb
	ret nc			;56ed
mira_el_palo:		; La punta del palo segun donde mira
	push iy		;56ee   ; y sus sprites
	ld a,(0e014h)		;56f0   ; que ficha se mira, de 0 a 6
	ld l,a			;56f3
	ld h,000h		;56f4
	add hl,hl			;56f6   ; por 4
	add hl,hl			;56f7
	ex de,hl			;56f8   ; el sprite de su palo
	ld iy,0e1b0h		;56f9   ; el palo del primero
	add iy,de		;56fd
	ld e,(ix+006h)		;56ff   ; hacia donde mira
	bit 0,e		;5702
	jr nz,palo_hacia_arriba		;5704
	ld b,002h		;5706
	ld c,001h		;5708
	jr palo_de_lado		;570a
palo_hacia_arriba:		; Mirando arriba
	ld b,002h		;570c
	ld c,0ffh		;570e
palo_de_lado:		; Y de lado
	bit 2,e		;5710
	jr nz,punta_de_lado		;5712
	ld b,0feh		;5714
punta_de_lado:		; A menos de 4 puntos de lado
	ld a,(iy+001h)		;5716   ; su X
	add a,c			;5719
	ld c,a			;571a
	ld a,(0e1cdh)		;571b   ; la X del disco
	sub c			;571e
	jr nc,punta_cerca		;571f
	neg		;5721   ; la distancia, siempre positiva
punta_cerca:		; Si
	sub 004h		;5723
	jr nc,punta_lejos		;5725
	ld a,(iy+000h)		;5727   ; la Y del palo
	add a,b			;572a
	ld b,a			;572b
	ld a,(0e1cch)		;572c   ; la Y del disco
	sub b			;572f
	jr nc,punta_de_alto		;5730
	neg		;5732   ; la distancia, siempre positiva
punta_de_alto:		; Y a menos de 10 de alto
	sub 00ah		;5734
	pop iy		;5736
	jp c,toca_el_disco		;5738   ; suelto se coge
	ret			;573b
punta_lejos:		; No llega
	pop iy		;573c
	ret			;573e

; ----------------------------------------------------------------------
; =====  La porteria y el portero  =====
; ----------------------------------------------------------------------
porteria_para_jugador:		; Un jugador no la atraviesa: se queda en el borde
	res 7,(ix+018h)		;573f   ; no: junto a la porteria, por abajo
	res 6,(ix+018h)		;5743   ; no: junto a la porteria, por arriba
	res 7,(ix+017h)		;5747   ; no: contra la porteria
	call caja_de_la_porteria		;574b   ; bordes de la porteria en pantalla, en E026 a E029
	xor 0ffh		;574e   ; FF: no se ve porteria
	ret z			;5750
	call por_donde_toca		;5751   ; por donde la toca
	bit 7,c		;5754   ; justo encima
	jr nz,mira_hacia_arriba		;5756
	bit 6,c		;5758   ; justo debajo
	jr nz,mira_hacia_abajo		;575a
	ld a,c			;575c
	and 00fh		;575d
	ret z			;575f
	set 7,(ix+017h)		;5760   ; pegado a ella
	bit 2,c		;5764
	jr z,por_la_derecha_de_la_red		;5766
	ld a,(0e026h)		;5768   ; el borde izquierdo de la caja
	ld (iy+001h),a		;576b   ; su X
	ld (iy+005h),a		;576e   ; su X
	ld (ix+002h),000h		;5771   ; la fraccion de X
	res 3,(ix+007h)		;5775   ; no: rumbo a la derecha
	jr por_arriba_de_la_red		;5779
por_la_derecha_de_la_red:		; Por la derecha
	bit 3,c		;577b
	jr z,por_arriba_de_la_red		;577d
	ld a,(0e027h)		;577f   ; el derecho
	ld (iy+001h),a		;5782   ; su X
	ld (iy+005h),a		;5785   ; su X
	ld (ix+002h),0ffh		;5788   ; la fraccion de X
	res 2,(ix+007h)		;578c   ; no: rumbo a la izquierda
por_arriba_de_la_red:		; Por arriba
	bit 0,c		;5790
	jr z,por_abajo_de_la_red		;5792
	ld a,(0e028h)		;5794   ; el de arriba
	ld (iy+000h),a		;5797   ; la Y del cuerpo
	ld (iy+004h),a		;579a   ; la Y de la cara
	ld (ix+005h),000h		;579d   ; la fraccion de Y
	res 1,(ix+007h)		;57a1   ; no: rumbo abajo
mira_hacia_arriba:		; Marca de arriba
	set 6,(ix+018h)		;57a5   ; si: junto a la porteria, por arriba
	ret			;57a9
por_abajo_de_la_red:		; Por abajo
	bit 1,c		;57aa
	ret z			;57ac
	ld a,(0e029h)		;57ad   ; el de abajo
	ld (iy+000h),a		;57b0   ; la Y del cuerpo
	ld (iy+004h),a		;57b3   ; la Y de la cara
	ld (ix+005h),0ffh		;57b6   ; la fraccion de Y
	res 0,(ix+007h)		;57ba   ; no: rumbo arriba
mira_hacia_abajo:		; Marca de abajo
	set 7,(ix+018h)		;57be   ; si: junto a la porteria, por abajo
	ret			;57c2
porteria_para_disco:		; Gol o rebote en la red
	call caja_de_la_porteria		;57c3   ; bordes de la porteria en pantalla, en E026 a E029
	xor 0ffh		;57c6
	ret z			;57c8
	ld a,(0e024h)		;57c9   ; la columna de la camara
	cp 012h		;57cc   ; la vista en la mitad izquierda o en la derecha?
	jr nc,boca_derecha		;57ce
	ld a,(0e027h)		;57d0   ; el derecho
	sub 014h		;57d3   ; la boca de la izquierda, 20 puntos mas adentro que para un jugador
	ret c			;57d5
	ld (0e027h),a		;57d6   ; el derecho
	jr encoge_porteria		;57d9
boca_derecha:		; La de la derecha
	ld a,(0e026h)		;57db   ; el borde izquierdo de la caja
	add a,014h		;57de
	ret c			;57e0
	ld (0e026h),a		;57e1   ; el borde izquierdo de la caja
encoge_porteria:		; El disco es mas pequeno: 5 puntos menos por cada lado
	ld a,(0e026h)		;57e4   ; el borde izquierdo de la caja
	add a,005h		;57e7
	ret c			;57e9
	ld (0e026h),a		;57ea   ; el borde izquierdo de la caja
	ld a,(0e027h)		;57ed   ; el derecho
	sub 005h		;57f0
	ret c			;57f2
	ld (0e027h),a		;57f3   ; el derecho
	ld a,(0e028h)		;57f6   ; el de arriba
	add a,006h		;57f9   ; seis por arriba
	ret c			;57fb
	ld (0e028h),a		;57fc   ; el de arriba
	ld a,(0e029h)		;57ff   ; el de abajo
	sub 007h		;5802   ; y siete por abajo
	ret c			;5804
	ld (0e029h),a		;5805   ; el de abajo
	call por_donde_toca		;5808   ; la caja de E026 a E029 contra el sprite IY
	bit 2,c		;580b   ; por la izquierda?
	jr z,disco_por_la_derecha		;580d
	ld a,(0e026h)		;580f   ; el borde izquierdo de la caja
	ld (iy+001h),a		;5812   ; su X
	ld (ix+002h),000h		;5815   ; la fraccion de X
	ld a,(0e024h)		;5819   ; la columna de la camara
	cp 012h		;581c   ; en la porteria derecha, por ahi se entra
	jr nc,entra_por_la_izquierda		;581e
rebota_en_la_red:		; Por ahi no hay boca: rebota
	ld a,(ix+007h)		;5820   ; su rumbo
	xor 00ch		;5823   ; izquierda por derecha
	ld (ix+007h),a		;5825   ; su rumbo
	jr disco_por_arriba		;5828
disco_por_la_derecha:		; Por la derecha?
	bit 3,c		;582a
	jr z,disco_por_arriba		;582c
	ld a,(0e027h)		;582e   ; el derecho
	ld (iy+001h),a		;5831   ; su X
	ld (ix+002h),0ffh		;5834   ; la fraccion de X
	ld a,(0e024h)		;5838   ; la columna de la camara
	cp 012h		;583b   ; la vista en la mitad izquierda o en la derecha?
	jr c,entra_por_la_derecha		;583d   ; en la izquierda, por ahi se entra
rebota_en_la_red_b:		; Rebota
	ld a,(ix+007h)		;583f   ; su rumbo
	xor 00ch		;5842   ; izquierda por derecha
	ld (ix+007h),a		;5844   ; su rumbo
disco_por_arriba:		; Por arriba
	bit 0,c		;5847
	jr z,disco_por_abajo		;5849
	ld a,(0e028h)		;584b   ; el de arriba
	ld (iy+000h),a		;584e   ; la Y del disco
	ld (ix+005h),000h		;5851   ; la fraccion de Y
	jr rebota_de_alto		;5855
disco_por_abajo:		; O por abajo
	bit 1,c		;5857
	ret z			;5859
	ld a,(0e029h)		;585a   ; el de abajo
	ld (iy+000h),a		;585d   ; la Y del disco
	ld (ix+005h),0ffh		;5860   ; la fraccion de Y
rebota_de_alto:		; Rebota y pierde un cuarto
	ld a,(ix+007h)		;5864   ; su rumbo
	xor 003h		;5867   ; arriba por abajo
	ld (ix+007h),a		;5869   ; su rumbo
	call pierde_un_cuarto		;586c   ; las dos velocidades por tres cuartos, y el tiro pasa a ser pase
	ld a,08ch		;586f   ; el rebote
	ld (0e280h),a		;5871   ; el sonido pedido
	ld a,(0e037h)		;5874   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	and 080h		;5877   ; se queda solo lo del portero
	ld (0e037h),a		;5879   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ret			;587c
entra_por_la_izquierda:		; Tiene que ir hacia ella...
	bit 3,(ix+007h)		;587d   ; rumbo a la derecha?
	jr z,rebota_en_la_red		;5881
	ld de,00010h		;5883   ; ...a 1/16 de punto por cuadro o mas
	ld a,(ix+000h)		;5886   ; su velocidad de lado, la fraccion
	ld l,a			;5889
	ld a,(ix+001h)		;588a   ; los puntos por cuadro
	ld h,a			;588d
	and a			;588e
	sbc hl,de		;588f
	jr c,rebota_en_la_red		;5891
	ld a,(0e013h)		;5893   ; el periodo, de 0 a 2
	bit 0,a		;5896   ; el segundo periodo? van con los campos cambiados
	jr z,gol_del_dos		;5898
	jr gol_del_uno		;589a
entra_por_la_derecha:		; Lo mismo en la izquierda: el disco viene de la derecha
	bit 2,(ix+007h)		;589c   ; rumbo a la izquierda?
	jr z,rebota_en_la_red_b		;58a0
	ld de,00010h		;58a2   ; a 1/16 de punto por cuadro o mas
	ld a,(ix+000h)		;58a5   ; su velocidad de lado, la fraccion
	ld l,a			;58a8
	ld a,(ix+001h)		;58a9   ; los puntos por cuadro
	ld h,a			;58ac
	and a			;58ad
	sbc hl,de		;58ae
	jr c,rebota_en_la_red_b		;58b0
	ld a,(0e013h)		;58b2   ; el periodo, de 0 a 2
	bit 0,a		;58b5   ; el segundo periodo? van con los campos cambiados
	jr z,gol_del_uno		;58b7
gol_del_dos:		; Marca el equipo 2
	ld a,001h		;58b9
	jr gol		;58bb
gol_del_uno:		; Marca el equipo 1
	ld a,002h		;58bd
gol:		; Se apunta y el disco se para
	ld (0e037h),a		;58bf   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ld hl,0e140h		;58c2   ; la ficha del disco
	ld de,0e141h		;58c5
	ld (ix+000h),000h		;58c8   ; su velocidad de lado, la fraccion
	ld bc,00005h		;58cc   ; sus dos velocidades a cero
	ldir		;58cf   ; los copia
	ld a,08eh		;58d1   ; la bocina del gol
	ld (0e280h),a		;58d3   ; el sonido pedido

; ----------------------------------------------------------------------
; =====  El portero para  =====
; ----------------------------------------------------------------------
portero_para:		; Al disco suelto que le llega
	ld a,(0e03bh)		;58d6   ; de quien es el disco
	bit 0,a		;58d9   ; lo lleva alguien?
	ret nz			;58db   ; si lo lleva alguien, lo atraviesa
	call caja_del_portero		;58dc   ; lo mismo con el portero
	xor 0ffh		;58df   ; FF: no hay portero a la vista
	ret z			;58e1
	ld a,(0e026h)		;58e2   ; el borde izquierdo de la caja
	add a,005h		;58e5   ; cinco puntos menos a cada lado: el disco es pequeno
	ret c			;58e7
	ld (0e026h),a		;58e8   ; el borde izquierdo de la caja
	ld a,(0e027h)		;58eb   ; el derecho
	sub 005h		;58ee
	ret c			;58f0
	ld (0e027h),a		;58f1   ; el derecho
	ld a,(0e028h)		;58f4   ; el de arriba
	add a,003h		;58f7
	ret c			;58f9
	ld (0e028h),a		;58fa   ; el de arriba
	ld a,(0e029h)		;58fd   ; el de abajo
	sub 004h		;5900
	ret c			;5902
	ld (0e029h),a		;5903   ; el de abajo
	call por_donde_toca		;5906   ; por donde le ha dado
	ld a,(0e024h)		;5909   ; la columna de la camara
	cp 012h		;590c   ; la vista en la mitad izquierda o en la derecha?
	jr c,frente_al_izquierdo		;590e
	bit 2,c		;5910   ; de frente, el de la derecha
	jr z,le_da_por_arriba		;5912
	ld a,(0e026h)		;5914   ; el borde izquierdo de la caja
	ld b,(iy+001h)		;5917   ; su X
	ld (iy+001h),a		;591a   ; su X
	ld (iy+005h),a		;591d
	ld a,(0e03eh)		;5920   ; cuadros desde el ultimo boton del que defiende la derecha
	ld (ix+002h),000h		;5923   ; la fraccion de X
	jr rechaza_o_atrapa		;5927
frente_al_izquierdo:		; De frente, el de la izquierda
	bit 3,c		;5929
	jr z,le_da_por_arriba		;592b
	ld a,(0e027h)		;592d   ; el derecho
	ld b,(iy+001h)		;5930   ; su X
	ld (iy+001h),a		;5933   ; su X
	ld (iy+005h),a		;5936
	ld a,(0e03dh)		;5939   ; cuadros desde el ultimo boton del que defiende la izquierda
	ld (ix+002h),0ffh		;593c   ; la fraccion de X
rechaza_o_atrapa:		; Con un boton apretado en los 32 cuadros de antes, lo atrapa
	cp 020h		;5940
	jr c,lo_atrapa		;5942
	ld a,(ix+007h)		;5944   ; si no, lo rechaza
	xor 00ch		;5947   ; izquierda por derecha
	ld (ix+007h),a		;5949   ; su rumbo
	ld a,08ah		;594c   ; el portero la para
	ld (0e280h),a		;594e   ; el sonido pedido
le_da_por_arriba:		; Por arriba
	bit 0,c		;5951
	jr z,le_da_por_abajo		;5953
	ld a,(0e028h)		;5955   ; el de arriba
	ld (iy+000h),a		;5958   ; la Y del disco
	ld (iy+004h),a		;595b
	ld (ix+005h),000h		;595e   ; la fraccion de Y
	jr portero_desvia		;5962
le_da_por_abajo:		; Por abajo
	bit 1,c		;5964
	jr nz,rebota_por_abajo		;5966
	ld b,(iy+001h)		;5968   ; su X
	ld a,c			;596b
	and 00fh		;596c
	jr nz,tocado_por_dentro		;596e
	ret			;5970
rebota_por_abajo:		; Rebota
	ld a,(0e029h)		;5971   ; el de abajo
	ld (iy+000h),a		;5974   ; la Y del disco
	ld (iy+004h),a		;5977
	ld (ix+005h),0ffh		;597a   ; la fraccion de Y
portero_desvia:		; Desviado de arriba abajo
	ld a,(ix+007h)		;597e   ; su rumbo
	xor 003h		;5981   ; arriba por abajo
	ld (ix+007h),a		;5983   ; su rumbo
	xor a			;5986
	ld (0e053h),a		;5987   ; la linea donde seria icing
	call pierde_un_cuarto		;598a   ; las dos velocidades por tres cuartos, y el tiro pasa a ser pase
	ret			;598d
lo_atrapa:		; Se queda el disco: saque
	ld (iy+001h),b		;598e   ; su X
	ld (iy+005h),b		;5991
	ld a,(ix+007h)		;5994   ; su rumbo
	and 0f0h		;5997
	ld (ix+007h),a		;5999   ; el disco, quieto
	ld bc,00005h		;599c
	push ix		;599f   ; la ficha de ahora, a salvo
	pop hl			;59a1
	ld e,l			;59a2
	ld d,h			;59a3
	inc de			;59a4
	ld (hl),000h		;59a5   ; a cero
	ldir		;59a7   ; todos iguales
	ld a,(0e037h)		;59a9   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	set 7,a		;59ac   ; bit 7: disco parado
	ld (0e037h),a		;59ae   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	call calla_todo		;59b1   ; las cinco voces y los tres volumenes
	ld a,08fh		;59b4   ; el silbato
	ld (0e280h),a		;59b6   ; el sonido pedido
	ld c,000h		;59b9   ; el saque, en la esquina de ese lado
	ld a,(0e15bh)		;59bb   ; la columna del disco
	cp 021h		;59be
	jr c,atrapa_abajo		;59c0
	set 2,c		;59c2
atrapa_abajo:		; Abajo o arriba
	ld a,(0e15ch)		;59c4   ; la fila del disco
	cp 00fh		;59c7
	jr c,atrapa_saque		;59c9
	set 1,c		;59cb
atrapa_saque:		; La marca del saque
	set 0,c		;59cd
	ld a,c			;59cf
	ld (0e058h),a		;59d0   ; donde se saca
	ret			;59d3
tocado_por_dentro:		; FALLO: mira en C un bit que 0x5A9B deja en A; no se cumple nunca
	bit 4,c		;59d4
	ret z			;59d6
	ld b,(iy+001h)		;59d7   ; su X
	jp lo_atrapa		;59da   ; se queda el disco
portero_para_jugador:		; Un jugador choca con el portero y sale rebotado
	call caja_del_portero		;59dd   ; lo mismo con el portero
	xor 0ffh		;59e0
	ret z			;59e2
	call por_donde_toca		;59e3   ; la caja de E026 a E029 contra el sprite IY
	bit 2,c		;59e6
	jr z,choca_por_la_derecha		;59e8
	ld a,(0e026h)		;59ea   ; el borde izquierdo de la caja
	ld (iy+001h),a		;59ed   ; su X
	ld (iy+005h),a		;59f0   ; su X
	ld (ix+002h),000h		;59f3   ; la fraccion de X
	jr da_la_vuelta_lado		;59f7
choca_por_la_derecha:		; Por la derecha
	bit 3,c		;59f9
	jr z,choca_por_arriba		;59fb
	ld a,(0e027h)		;59fd   ; el derecho
	ld (iy+001h),a		;5a00   ; su X
	ld (iy+005h),a		;5a03   ; su X
	ld (ix+002h),0ffh		;5a06   ; la fraccion de X
da_la_vuelta_lado:		; De lado
	ld a,(ix+007h)		;5a0a   ; su rumbo
	xor 00ch		;5a0d   ; izquierda por derecha
	ld (ix+007h),a		;5a0f   ; su rumbo
choca_por_arriba:		; Por arriba
	bit 0,c		;5a12
	jr z,choca_por_abajo		;5a14
	ld a,(0e028h)		;5a16   ; el de arriba
	ld (iy+000h),a		;5a19   ; la Y del cuerpo
	ld (iy+004h),a		;5a1c   ; la Y de la cara
	ld (ix+005h),000h		;5a1f   ; la fraccion de Y
	jr da_la_vuelta_alto		;5a23
choca_por_abajo:		; Por abajo
	bit 1,c		;5a25
	ret z			;5a27
	ld a,(0e029h)		;5a28   ; el de abajo
	ld (iy+000h),a		;5a2b   ; la Y del cuerpo
	ld (iy+004h),a		;5a2e   ; la Y de la cara
	ld (ix+005h),0ffh		;5a31   ; la fraccion de Y
da_la_vuelta_alto:		; De arriba abajo
	ld a,(ix+007h)		;5a35   ; su rumbo
	xor 003h		;5a38   ; arriba por abajo
	ld (ix+007h),a		;5a3a   ; su rumbo
	ret			;5a3d
por_donde_toca:		; La caja de E026 a E029 contra el sprite IY. C: 0 arriba, 1 abajo, 2 izquierda, 3 derecha; 6 y 7, a menos de 16 puntos
	ld c,000h		;5a3e
	ld a,(0e026h)		;5a40   ; el borde izquierdo de la caja
	sub (iy+001h)		;5a43   ; su X
	ret nc			;5a46   ; a la izquierda de la caja
	neg		;5a47   ; la distancia, siempre positiva
	cp 004h		;5a49   ; cuatro puntos de borde
	jr nc,borde_derecho		;5a4b
	set 2,c		;5a4d
borde_derecho:		; El derecho
	ld a,(0e027h)		;5a4f   ; el derecho
	sub (iy+001h)		;5a52   ; su X
	jr c,fuera_de_la_caja		;5a55
	cp 004h		;5a57
	jr nc,borde_de_arriba		;5a59
	set 3,c		;5a5b
borde_de_arriba:		; El de arriba
	ld a,(0e028h)		;5a5d   ; el de arriba
	sub (iy+000h)		;5a60   ; la Y del cuerpo
	jr nc,casi_por_arriba		;5a63
	neg		;5a65   ; la distancia, siempre positiva
	cp 004h		;5a67
	jr nc,borde_de_abajo		;5a69
	set 0,c		;5a6b
borde_de_abajo:		; El de abajo
	ld a,(0e029h)		;5a6d   ; el de abajo
	sub (iy+000h)		;5a70   ; la Y del cuerpo
	jr c,casi_por_abajo		;5a73
	cp 004h		;5a75
	jr nc,dentro_del_todo		;5a77
	set 1,c		;5a79
	ret			;5a7b
casi_por_arriba:		; A menos de 16 por encima
	ld c,000h		;5a7c
	ld a,(0e028h)		;5a7e   ; el de arriba
	sub 010h		;5a81
	cp (iy+000h)		;5a83   ; la Y del cuerpo
	ret nc			;5a86
	set 7,c		;5a87
	ret			;5a89
casi_por_abajo:		; A menos de 16 por debajo
	ld c,000h		;5a8a
	ld a,(0e029h)		;5a8c   ; el de abajo
	add a,010h		;5a8f
	cp (iy+000h)		;5a91   ; la Y del cuerpo
	ret c			;5a94
	set 6,c		;5a95
	ret			;5a97
fuera_de_la_caja:		; No la toca
	ld c,000h		;5a98
	ret			;5a9a
dentro_del_todo:		; FALLO: el 10 se queda en A, y quien llama lo busca en C
	ld a,010h		;5a9b
	ret			;5a9d
cuenta_botones:		; Los cuadros desde que cada equipo apreto un boton
	ld a,(0e042h)		;5a9e   ; a quien se lleva del 2
	add a,003h		;5aa1   ; al que se lleva del equipo 2
	ld c,a			;5aa3
	ld a,(0e014h)		;5aa4   ; que ficha se mira, de 0 a 6
	cp c			;5aa7
	jr z,es_del_dos_boton		;5aa8
	ld hl,0e041h		;5aaa   ; a quien se lleva del 1
	cp (hl)			;5aad   ; o del 1
	ret nz			;5aae
	ld a,(0e013h)		;5aaf   ; el periodo, de 0 a 2
	bit 0,a		;5ab2   ; el segundo periodo? van con los campos cambiados
	jr z,del_portero_derecho		;5ab4
del_portero_izquierdo:		; El equipo que defiende la izquierda
	ld a,(0e018h)		;5ab6   ; las teclas del que se mira
	and 030h		;5ab9   ; cualquiera de los dos botones
	jr z,sube_la_izquierda		;5abb
	xor a			;5abd
	ld (0e03dh),a		;5abe   ; cuadros desde el ultimo boton del que defiende la izquierda
	jr sin_contar		;5ac1
sube_la_izquierda:		; Uno mas, hasta 255
	ld a,(0e03dh)		;5ac3   ; cuadros desde el ultimo boton del que defiende la izquierda
	cp 0ffh		;5ac6
	jr z,sin_contar		;5ac8
	inc a			;5aca
	ld (0e03dh),a		;5acb   ; cuadros desde el ultimo boton del que defiende la izquierda
	ret			;5ace
es_del_dos_boton:		; El equipo 2
	ld a,(0e013h)		;5acf   ; el periodo, de 0 a 2
	bit 0,a		;5ad2   ; el segundo periodo? van con los campos cambiados
	jr z,del_portero_izquierdo		;5ad4
del_portero_derecho:		; El que defiende la derecha
	ld a,(0e018h)		;5ad6   ; las teclas del que se mira
	and 030h		;5ad9   ; cualquiera de los dos botones
	jr z,sube_la_derecha		;5adb
	xor a			;5add
	ld (0e03eh),a		;5ade   ; cuadros desde el ultimo boton del que defiende la derecha
	jr sin_contar		;5ae1
sube_la_derecha:		; Uno mas
	ld a,(0e03eh)		;5ae3   ; cuadros desde el ultimo boton del que defiende la derecha
	cp 0ffh		;5ae6
	jr z,sin_contar		;5ae8
	inc a			;5aea
	ld (0e03eh),a		;5aeb   ; cuadros desde el ultimo boton del que defiende la derecha
sin_contar:		; Ya esta
	ret			;5aee
caja_de_la_porteria:		; Bordes de la porteria en pantalla, en E026 a E029; FF si no se ve
	ld de,05b79h		;5aef   ; la izquierda
	ld a,(0e024h)		;5af2   ; la columna de la camara
	cp 00ch		;5af5   ; las doce primeras columnas de la vista
	jr c,lee_la_caja		;5af7
	sub 018h		;5af9
	jr c,sin_porteria		;5afb
	ld de,05b91h		;5afd   ; y la derecha
lee_la_caja:		; Izquierda y derecha, de la tabla
	ld l,a			;5b00
	ld h,000h		;5b01
	add hl,hl			;5b03   ; por 2
	add hl,de			;5b04
	ld a,(hl)			;5b05
	ld (0e026h),a		;5b06   ; el borde izquierdo de la caja
	inc hl			;5b09
	ld a,(hl)			;5b0a
	ld (0e027h),a		;5b0b   ; el derecho
	ld a,(0e025h)		;5b0e   ; la fila de la camara
	add a,a			;5b11   ; por 8
	add a,a			;5b12
	add a,a			;5b13
	ld b,a			;5b14
	ld a,05ch		;5b15   ; y la altura, segun la camara
	sub b			;5b17
	ld (0e028h),a		;5b18   ; el de arriba
	add a,044h		;5b1b   ; 68 puntos de alto
	ld (0e029h),a		;5b1d   ; el de abajo
	ret			;5b20
sin_porteria:		; Ninguna a la vista
	ld a,0ffh		;5b21
	ret			;5b23
caja_del_portero:		; Lo mismo con el portero
	ld bc,0e044h		;5b24   ; la altura del portero de la izquierda
	ld de,05badh		;5b27   ; Los del portero izquierdo
	ld a,(0e024h)		;5b2a   ; la columna de la camara
	cp 00ch		;5b2d   ; el izquierdo
	jr c,lee_caja_portero		;5b2f
	sub 018h		;5b31
	jr c,sin_portero		;5b33
	ld bc,0e04ch		;5b35   ; y el derecho
	ld de,05bc5h		;5b38   ; Los del derecho
lee_caja_portero:		; De la tabla
	ld l,a			;5b3b
	ld h,000h		;5b3c
	add hl,hl			;5b3e   ; por 2
	add hl,de			;5b3f
	ld a,(hl)			;5b40
	ld (0e026h),a		;5b41   ; el borde izquierdo de la caja
	inc hl			;5b44
	ld a,(hl)			;5b45
	ld (0e027h),a		;5b46   ; el derecho
	ld d,000h		;5b49
	ld e,000h		;5b4b
	ld a,(bc)			;5b4d
	cp 01ch		;5b4e
	jr nz,portero_abajo		;5b50
	ld d,0fch		;5b52   ; arriba del todo, 4 puntos menos
	jr alto_del_portero		;5b54
portero_abajo:		; Y abajo del todo
	cp 023h		;5b56
	jr nz,alto_del_portero		;5b58
	ld e,004h		;5b5a   ; 4 puntos mas
alto_del_portero:		; Su altura, segun la camara
	ld a,(0e025h)		;5b5c   ; la fila de la camara
	add a,a			;5b5f   ; por 8
	add a,a			;5b60
	add a,a			;5b61
	ld l,a			;5b62
	ld a,(bc)			;5b63
	sub 002h		;5b64
	add a,a			;5b66   ; por 4
	add a,a			;5b67
	sub l			;5b68
	sub 004h		;5b69
	add a,d			;5b6b
	ld (0e028h),a		;5b6c   ; el de arriba
	add a,01ch		;5b6f   ; 28 puntos de alto
	add a,e			;5b71
	ld (0e029h),a		;5b72   ; el de abajo
	ret			;5b75
sin_portero:		; Ninguno a la vista
	ld a,0ffh		;5b76
	ret			;5b78

; ----------------------------------------------------------------------
; DATOS bordes_porteria_izquierda: Los bordes de la porteria izquierda para
;   cada columna de la camara: parejas (izquierda, derecha)
;   0x5b79..0x5b91  (24 bytes)
DATA_bordes_porteria_izquierda:
	defb 030h,058h	; 5b79
	defb 028h,050h	; 5b7b
	defb 020h,048h	; 5b7d
	defb 018h,040h	; 5b7f
	defb 010h,068h	; 5b81
	defb 008h,030h	; 5b83
	defb 000h,028h	; 5b85
	defb 000h,020h	; 5b87
	defb 000h,018h	; 5b89
	defb 000h,010h	; 5b8b
	defb 000h,008h	; 5b8d
	defb 000h,000h	; 5b8f

; ----------------------------------------------------------------------
; DATOS bordes_porteria_derecha: Los de la derecha
;   0x5b91..0x5bad  (28 bytes)
DATA_bordes_porteria_derecha:
	defb 0f8h,0ffh	; 5b91
	defb 0f0h,0ffh	; 5b93
	defb 0e8h,0ffh	; 5b95
	defb 0e0h,0ffh	; 5b97
	defb 0d8h,0ffh	; 5b99
	defb 0d0h,0f8h	; 5b9b
	defb 0c8h,0f0h	; 5b9d
	defb 0c0h,0e8h	; 5b9f
	defb 0b8h,0e0h	; 5ba1
	defb 0b0h,0d8h	; 5ba3
	defb 0a8h,0d0h	; 5ba5
	defb 0a0h,0c8h	; 5ba7
	defb 098h,0c0h	; 5ba9
	defb 090h,0b8h	; 5bab

; ----------------------------------------------------------------------
; DATOS bordes_portero_izquierdo: Los del portero izquierdo
;   0x5bad..0x5bc5  (24 bytes)
DATA_bordes_portero_izquierdo:
	defb 038h,05ah	; 5bad
	defb 030h,052h	; 5baf
	defb 028h,04ah	; 5bb1
	defb 020h,042h	; 5bb3
	defb 018h,06ah	; 5bb5
	defb 010h,032h	; 5bb7
	defb 008h,02ah	; 5bb9
	defb 000h,022h	; 5bbb
	defb 000h,01ah	; 5bbd
	defb 000h,012h	; 5bbf
	defb 000h,00ah	; 5bc1
	defb 000h,002h	; 5bc3

; ----------------------------------------------------------------------
; DATOS bordes_portero_derecho: Los del derecho
;   0x5bc5..0x5be1  (28 bytes)
DATA_bordes_portero_derecho:
	defb 0f6h,0ffh	; 5bc5
	defb 0eeh,0ffh	; 5bc7
	defb 0e6h,0ffh	; 5bc9
	defb 0deh,0ffh	; 5bcb
	defb 0d6h,0f8h	; 5bcd
	defb 0ceh,0f0h	; 5bcf
	defb 0c6h,0e8h	; 5bd1
	defb 0beh,0e0h	; 5bd3
	defb 0b6h,0d8h	; 5bd5
	defb 0aeh,0d0h	; 5bd7
	defb 0a6h,0c8h	; 5bd9
	defb 09eh,0c0h	; 5bdb
	defb 096h,0b8h	; 5bdd
	defb 08eh,0b0h	; 5bdf

; ----------------------------------------------------------------------
; DATOS valla_x_jugador: La X de las vallas de los lados para un jugador
;   0x5be1..0x5bee  (13 bytes)
DATA_valla_x_jugador:
	defb 02ah,022h,01ah,012h,00ah,002h,0f6h,0eeh,0e6h,0deh,0d6h,0ceh,0c6h	; 5be1  *"...........

; ----------------------------------------------------------------------
; DATOS valla_x_disco: Y para el disco
;   0x5bee..0x5bfb  (13 bytes)
DATA_valla_x_disco:
	defb 027h,01fh,017h,00fh,007h,002h,0fdh,0f5h,0edh,0e5h,0ddh,0d5h,0cdh	; 5bee  '............

; ----------------------------------------------------------------------
; DATOS valla_y_jugador: La Y de las vallas de arriba y abajo: donde para y
;   donde ya mira hacia dentro
;   0x5bfb..0x5c05  (10 bytes)
DATA_valla_y_jugador:
	defb 012h,022h	; 5bfb
	defb 00ah,01ah	; 5bfd
	defb 0a1h,091h	; 5bff
	defb 09ch,08ch	; 5c01
	defb 0a1h,091h	; 5c03

; ----------------------------------------------------------------------
; DATOS valla_y_disco: Y para el disco
;   0x5c05..0x5c0a  (5 bytes)
DATA_valla_y_disco:
	defb 00ah,005h,0a7h,09fh,0a7h	; 5c05

; ======================================================================
; CODIGO 0x5c0a..0x5e33  (553 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La camara  =====
; ----------------------------------------------------------------------
sigue_al_disco:		; Salta media pantalla cuando el disco se acerca a un borde
	ld hl,0e020h		;5c0a   ; las marcas de la camara, de lado
	ld a,(0e1cdh)		;5c0d   ; la X del disco
	cp 030h		;5c10   ; a 48 puntos del borde izquierdo
	jr nc,borde_derecha		;5c12
	set 2,(hl)		;5c14
	res 3,(hl)		;5c16
	jr mira_alto_camara		;5c18
borde_derecha:		; A 48 del derecho
	cp 0d0h		;5c1a
	jr c,mira_alto_camara		;5c1c
	set 3,(hl)		;5c1e
	res 2,(hl)		;5c20
mira_alto_camara:		; Lo mismo arriba y abajo
	inc hl			;5c22
	ld a,(0e1cch)		;5c23   ; la Y del disco
	cp 030h		;5c26   ; 48 puntos
	jr nc,borde_abajo		;5c28
	set 2,(hl)		;5c2a
	res 3,(hl)		;5c2c
	jr mueve_camara		;5c2e
borde_abajo:		; Abajo
	cp 090h		;5c30
	jr c,mueve_camara		;5c32
	set 3,(hl)		;5c34
	res 2,(hl)		;5c36
mueve_camara:		; Dos casillas de lado y dos de alto por cuadro
	call paso_de_lado		;5c38   ; una casilla de lado
	call paso_de_lado		;5c3b   ; una casilla de lado
	call paso_de_alto		;5c3e   ; una casilla de alto
	call paso_de_alto		;5c41   ; una casilla de alto
	ld a,(0e020h)		;5c44   ; las marcas de la camara, de lado
	bit 7,a		;5c47
	ret z			;5c49
	ret			;5c4a
paso_de_lado:		; Una casilla de lado
	ld a,012h		;5c4b   ; el salto: 18 columnas
	ld (0e026h),a		;5c4d   ; lo que mide un salto
	ld a,024h		;5c50   ; y la ultima, la 36
	ld (0e027h),a		;5c52   ; la ultima casilla
	ld a,(0e020h)		;5c55   ; las marcas de la camara, de lado
	ld (0e028h),a		;5c58   ; las marcas del eje
	ld a,(0e024h)		;5c5b   ; la columna de la camara
	ld (0e029h),a		;5c5e   ; la casilla de la camara
	ld a,(0e022h)		;5c61   ; lo que queda del salto de lado
	ld (0e02ah),a		;5c64   ; lo que queda del salto
	call un_paso		;5c67   ; lo comun de los dos ejes
	ld a,(0e020h)		;5c6a   ; las marcas de la camara, de lado
	and 0c0h		;5c6d
	ld c,a			;5c6f
	ld a,(0e028h)		;5c70   ; las marcas del eje
	or c			;5c73
	ld (0e020h),a		;5c74   ; las marcas de la camara, de lado
	ld a,(0e029h)		;5c77   ; la casilla de la camara
	ld (0e024h),a		;5c7a   ; la columna de la camara
	ld a,(0e02ah)		;5c7d   ; lo que queda del salto
	ld (0e022h),a		;5c80   ; lo que queda del salto de lado
	ret			;5c83
paso_de_alto:		; Una casilla de alto
	ld a,005h		;5c84   ; el salto: 5 filas
	ld (0e026h),a		;5c86   ; lo que mide un salto
	ld a,00ah		;5c89   ; y la ultima, la 10
	ld (0e027h),a		;5c8b   ; la ultima casilla
	ld a,(0e021h)		;5c8e   ; las marcas de la camara, de alto
	ld (0e028h),a		;5c91   ; las marcas del eje
	ld a,(0e025h)		;5c94   ; la fila de la camara
	ld (0e029h),a		;5c97   ; la casilla de la camara
	ld a,(0e023h)		;5c9a   ; lo que queda del salto de alto
	ld (0e02ah),a		;5c9d   ; lo que queda del salto
	call un_paso		;5ca0   ; lo comun de los dos ejes
	ld a,(0e028h)		;5ca3   ; las marcas del eje
	ld (0e021h),a		;5ca6   ; las marcas de la camara, de alto
	ld a,(0e029h)		;5ca9   ; la casilla de la camara
	ld (0e025h),a		;5cac   ; la fila de la camara
	ld a,(0e02ah)		;5caf   ; lo que queda del salto
	ld (0e023h),a		;5cb2   ; lo que queda del salto de alto
	ret			;5cb5
un_paso:		; Lo comun de los dos ejes
	ld a,(0e028h)		;5cb6   ; las marcas del eje
	ld b,a			;5cb9
	bit 4,a		;5cba   ; bit 4: ya esta moviendose hacia atras
	jr nz,atras		;5cbc
	bit 5,a		;5cbe   ; bit 5: hacia delante
	jr nz,adelante		;5cc0
	and 00ch		;5cc2   ; bits 2 y 3: lo pide el disco
	ret z			;5cc4
	ld a,b			;5cc5
	bit 3,a		;5cc6
	jr nz,empieza_adelante		;5cc8
	bit 0,a		;5cca   ; bit 0: ya esta en el borde
	ret nz			;5ccc
	res 1,a		;5ccd
	set 4,a		;5ccf
	ld b,a			;5cd1
	ld a,(0e026h)		;5cd2   ; lo que mide un salto
	ld (0e02ah),a		;5cd5   ; lo que queda del salto
atras:		; Una casilla menos
	ld a,(0e029h)		;5cd8   ; la casilla de la camara
	dec a			;5cdb
	ld (0e029h),a		;5cdc   ; la casilla de la camara
	jr nz,atras_cuenta		;5cdf
	ld a,b			;5ce1
	set 0,a		;5ce2   ; bit 0: ha llegado al borde
	res 4,a		;5ce4
	ld b,a			;5ce6
atras_cuenta:		; Queda salto?
	ld a,(0e02ah)		;5ce7   ; lo que queda del salto
	dec a			;5cea
	ld (0e02ah),a		;5ceb   ; lo que queda del salto
	jr nz,atras_corre		;5cee
	res 4,b		;5cf0
atras_corre:		; Todo se mueve 8 puntos al reves
	ld c,008h		;5cf2
	jr corre_todo		;5cf4
empieza_adelante:		; Hacia delante
	bit 1,a		;5cf6
	ret nz			;5cf8
	res 0,a		;5cf9
	set 5,a		;5cfb
	ld b,a			;5cfd
	ld a,(0e026h)		;5cfe   ; lo que mide un salto
	ld (0e02ah),a		;5d01   ; lo que queda del salto
adelante:		; Una casilla mas
	ld a,(0e027h)		;5d04   ; la ultima casilla
	ld c,a			;5d07
	ld a,(0e029h)		;5d08   ; la casilla de la camara
	inc a			;5d0b
	ld (0e029h),a		;5d0c   ; la casilla de la camara
	cp c			;5d0f
	jr c,adelante_cuenta		;5d10
	ld a,b			;5d12
	set 1,a		;5d13   ; bit 1: ha llegado al otro borde
	res 5,a		;5d15
	ld b,a			;5d17
adelante_cuenta:		; Queda salto?
	ld a,(0e02ah)		;5d18   ; lo que queda del salto
	dec a			;5d1b
	ld (0e02ah),a		;5d1c   ; lo que queda del salto
	jr nz,adelante_corre		;5d1f
	res 5,b		;5d21
adelante_corre:		; Ocho puntos al reves
	ld c,0f8h		;5d23
corre_todo:		; Los sprites, con la pista
	call corre_sprites		;5d25   ; de que eje se trata
	ld a,b			;5d28
	and 0f3h		;5d29   ; sin lo de lado
	ld (0e028h),a		;5d2b   ; las marcas del eje
	ld a,(0e020h)		;5d2e   ; las marcas de la camara, de lado
	set 7,a		;5d31   ; el fondo, a pintar
	ld (0e020h),a		;5d33   ; las marcas de la camara, de lado
	ret			;5d36
corre_sprites:		; De que eje se trata
	push bc			;5d37
	ld ix,0e080h		;5d38   ; la ficha del primer jugador
	ld iy,0e180h		;5d3c   ; los sprites del primero
	xor a			;5d40
	ld (0e014h),a		;5d41   ; que ficha se mira, de 0 a 6
	ld a,(0e027h)		;5d44   ; la ultima casilla
	cp 00ah		;5d47
	jr z,corre_de_alto		;5d49
	call corre_lado		;5d4b
	pop bc			;5d4e
	ret			;5d4f
corre_de_alto:		; De arriba abajo
	call corre_alto		;5d50   ; de arriba abajo
	pop bc			;5d53
	ret			;5d54
corre_lado:		; De lado
	ld hl,0e1b1h		;5d55   ; la X del palo del primero
corre_uno_lado:		; Los seis
	push bc			;5d58
	bit 7,(ix+010h)		;5d59   ; en pantalla?
	jr z,siguiente_lado		;5d5d
	ld a,(iy+001h)		;5d5f   ; su X
	add a,c			;5d62
	cp 0f1h		;5d63   ; se sale de la pantalla?
	jr nc,sale_por_un_lado		;5d65
	ld (iy+001h),a		;5d67   ; su X
	ld (iy+005h),a		;5d6a   ; su X
	ld a,(hl)			;5d6d
	add a,c			;5d6e
	ld (hl),a			;5d6f
	jr siguiente_lado		;5d70
sale_por_un_lado:		; Fuera de la vista
	ld a,(0e020h)		;5d72   ; las marcas de la camara, de lado
	cpl			;5d75
	ld e,a			;5d76
	push hl			;5d77
	call fuera_por_lado		;5d78
	pop hl			;5d7b
siguiente_lado:		; El siguiente
	pop bc			;5d7c
	call otra_ficha		;5d7d   ; ficha, sprites y palo del siguiente
	cp 006h		;5d80
	jr nz,corre_uno_lado		;5d82
	ld a,(0e1cdh)		;5d84   ; y el disco
	add a,c			;5d87
	ld (0e1cdh),a		;5d88   ; la X del disco
	ret			;5d8b
corre_alto:		; De arriba abajo
	ld hl,0e1b0h		;5d8c   ; el palo del primero
corre_uno_alto:		; Los seis
	push bc			;5d8f
	bit 7,(ix+010h)		;5d90   ; en pantalla?
	jr z,siguiente_alto		;5d94
	ld a,(iy+000h)		;5d96   ; la Y del cuerpo
	add a,c			;5d99
	cp 0a9h		;5d9a   ; se sale por abajo?
	jr nc,sale_por_arriba		;5d9c
	cp 008h		;5d9e   ; o por arriba
	jr c,sale_por_arriba		;5da0
	ld (iy+000h),a		;5da2   ; la Y del cuerpo
	ld (iy+004h),a		;5da5   ; la Y de la cara
	ld a,(hl)			;5da8
	add a,c			;5da9
	ld (hl),a			;5daa
	jr siguiente_alto		;5dab
sale_por_arriba:		; Fuera de la vista
	ld a,(0e021h)		;5dad   ; las marcas de la camara, de alto
	rra			;5db0
	rra			;5db1
	cpl			;5db2
	ld e,a			;5db3
	push hl			;5db4
	call fuera_por_alto		;5db5
	pop hl			;5db8
siguiente_alto:		; El siguiente
	pop bc			;5db9
	call otra_ficha		;5dba   ; ficha, sprites y palo del siguiente
	cp 006h		;5dbd
	jr nz,corre_uno_alto		;5dbf
	ld a,(0e1cch)		;5dc1   ; y el disco
	add a,c			;5dc4
	ld (0e1cch),a		;5dc5   ; la Y del disco
	ret			;5dc8
otra_ficha:		; Ficha, sprites y palo del siguiente
	ld de,00020h		;5dc9   ; la ficha siguiente
	add ix,de		;5dcc
	ld de,00008h		;5dce   ; sus sprites
	add iy,de		;5dd1
	ld de,00004h		;5dd3   ; el siguiente palo
	add hl,de			;5dd6
	ld a,(0e014h)		;5dd7   ; que ficha se mira, de 0 a 6
	inc a			;5dda
	ld (0e014h),a		;5ddb   ; que ficha se mira, de 0 a 6
	ret			;5dde

; ----------------------------------------------------------------------
; =====  Los porteros  =====
; ----------------------------------------------------------------------
porteros:		; Solo el que se ve
	ld ix,0e043h		;5ddf   ; el portero de la izquierda
	ld b,002h		;5de3
un_portero:		; Los dos
	push bc			;5de5
	call dibujos_de_porteros		;5de6   ; sus dibujos, que comparten sitio
	ld hl,0e024h		;5de9   ; la columna de la camara
	ld a,(ix+000h)		;5dec   ; la columna del portero
	sub (hl)			;5def
	cp 0ffh		;5df0   ; esta en la vista?
	jr z,a_la_vista		;5df2
	cp 020h		;5df4
	jr nc,portero_fuera		;5df6
a_la_vista:		; Se mueve uno de cada cuatro cuadros
	ld a,(0e030h)		;5df8   ; la cuenta de cuadros
	and 003h		;5dfb
	jr nz,pinta_portero		;5dfd
	call manda_portero		;5dff   ; quien lo lleva y si se prepara
	call mueve_portero		;5e02   ; media casilla
pinta_portero:		; Los caracteres y el sprite
	set 7,(ix+007h)		;5e05   ; lo que hay que pintar de el
	call donde_se_pinta		;5e09   ; la casilla de la pantalla y los seis caracteres
	call sprite_del_portero		;5e0c   ; el sprite rojo que lleva encima
	pop bc			;5e0f
	ret			;5e10
portero_fuera:		; Su sprite, fuera
	ld hl,0e1c8h		;5e11   ; el sprite del portero
	ld de,0e1c9h		;5e14   ; su X
	ld (hl),000h		;5e17   ; a cero
	ld bc,00003h		;5e19
	ldir		;5e1c   ; todos iguales
	ld de,00008h		;5e1e   ; sus sprites
	add ix,de		;5e21
	pop bc			;5e23
	djnz un_portero		;5e24
	ret			;5e26
porteros_a_su_sitio:		; Las dos fichas del principio
	ld hl,05e33h		;5e27   ; Columna, media fila, marcas y cinco a cero
	ld de,0e043h		;5e2a   ; el portero de la izquierda
	ld bc,00010h		;5e2d
	ldir		;5e30   ; los copia
	ret			;5e32

; ----------------------------------------------------------------------
; DATOS fichas_de_porteros: Columna, media fila, marcas y cinco a cero: el de
;   la izquierda y el de la derecha
;   0x5e33..0x5e43  (16 bytes)
DATA_fichas_de_porteros:
	defb 009h,020h,001h,000h,000h,000h,000h,000h	; 5e33  . ......
	defb 039h,020h,005h,000h,000h,000h,000h,000h	; 5e3b  9 ......

; ======================================================================
; CODIGO 0x5e43..0x5f2f  (236 bytes)
; ======================================================================


manda_portero:		; Quien lo lleva y si se prepara
	call teclas_del_portero		;5e43   ; las teclas, o el programa
	ld a,(0e018h)		;5e46   ; las teclas del que se mira
	and 003h		;5e49   ; arriba o abajo
	jr z,mira_si_se_prepara		;5e4b
	ld c,a			;5e4d
	ld a,(ix+002h)		;5e4e   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	and 0fch		;5e51   ; sin lo de alto
	or c			;5e53
	ld (ix+002h),a		;5e54   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
mira_si_se_prepara:		; Con el disco cerca cambia de postura
	ld a,(0e15bh)		;5e57   ; la columna del disco
	cp 010h		;5e5a   ; de la columna 8 a la 15
	jr nc,cerca_del_derecho		;5e5c
	cp 008h		;5e5e
	jr nc,postura_de_parar		;5e60
postura_normal:		; De pie
	ld a,(ix+002h)		;5e62   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	bit 7,a		;5e65
	ret z			;5e67
	and 07fh		;5e68
	or 008h		;5e6a   ; hay que volver a pintarlo
	ld (ix+002h),a		;5e6c   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	ret			;5e6f
cerca_del_derecho:		; De la 50 a la 59
	cp 03ch		;5e70
	jr nc,postura_normal		;5e72
	cp 032h		;5e74
	jr c,postura_normal		;5e76
postura_de_parar:		; Agachado
	ld a,(ix+002h)		;5e78   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	bit 7,a		;5e7b
	ret nz			;5e7d
	or 088h		;5e7e
	ld (ix+002h),a		;5e80   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	ret			;5e83
mueve_portero:		; Media casilla
	ld hl,0e020h		;5e84   ; las marcas de la camara, de lado
	bit 3,(ix+002h)		;5e87   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	jr z,lo_piden		;5e8b
	set 7,(hl)		;5e8d
	res 3,(ix+002h)		;5e8f   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	jr sube_portero		;5e93
lo_piden:		; Si se aprieta
	ld a,(0e018h)		;5e95   ; las teclas del que se mira
	and 003h		;5e98   ; arriba o abajo
	ret z			;5e9a
sube_portero:		; Hacia arriba
	bit 0,(ix+002h)		;5e9b   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	jr z,baja_portero		;5e9f
	ld a,01ch		;5ea1   ; hasta la media fila 28
	cp (ix+001h)		;5ea3   ; su altura, en medias filas
	ret z			;5ea6
	dec (ix+001h)		;5ea7   ; su altura, en medias filas
	jr a_repintar		;5eaa
baja_portero:		; O hacia abajo, hasta la 35
	ld a,023h		;5eac
	cp (ix+001h)		;5eae   ; su altura, en medias filas
	ret z			;5eb1
	inc (ix+001h)		;5eb2   ; su altura, en medias filas
a_repintar:		; La vista, a pintar
	set 7,(hl)		;5eb5
	ret			;5eb7
donde_se_pinta:		; La casilla de la pantalla y los seis caracteres
	ld hl,0e025h		;5eb8   ; la fila de la camara
	ld a,(ix+001h)		;5ebb   ; su altura, en medias filas
	rrca			;5ebe
	and 01fh		;5ebf   ; entre ocho: de puntos a casillas
	sub (hl)			;5ec1
	ld l,a			;5ec2
	ld h,000h		;5ec3
	add hl,hl			;5ec5   ; por 32
	add hl,hl			;5ec6
	add hl,hl			;5ec7
	add hl,hl			;5ec8
	add hl,hl			;5ec9   ; 32 caracteres por fila
	ld b,002h		;5eca
	ld c,000h		;5ecc
	push hl			;5ece
	ld hl,0e024h		;5ecf   ; la columna de la camara
	ld a,(ix+000h)		;5ed2   ; la columna del portero
	sub (hl)			;5ed5
	cp 0ffh		;5ed6
	jr z,asoma_izquierda		;5ed8
	cp 01fh		;5eda
	jr z,media_anchura		;5edc
	jr apunta_sitio		;5ede
asoma_izquierda:		; Se ve solo la columna derecha
	ld c,001h		;5ee0
	xor a			;5ee2
media_anchura:		; Una sola columna
	ld b,001h		;5ee3
apunta_sitio:		; En la tabla de nombres
	ld e,a			;5ee5
	ld d,000h		;5ee6
	ld a,(ix+007h)		;5ee8   ; lo que hay que pintar de el
	and 080h		;5eeb
	or b			;5eed
	ld (ix+007h),a		;5eee   ; lo que hay que pintar de el
	pop hl			;5ef1
	add hl,de			;5ef2
	ld de,03800h		;5ef3   ; la tabla de nombres
	add hl,de			;5ef6
	ld (ix+006h),h		;5ef7   ; byte alto
	ld (ix+005h),l		;5efa   ; su sitio en la pantalla
	ld a,(ix+002h)		;5efd   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	ld l,a			;5f00
	and 004h		;5f01   ; que dibujo: porteria...
	ld b,a			;5f03
	add a,a			;5f04   ; por 8
	add a,a			;5f05
	add a,a			;5f06
	add a,b			;5f07
	ld c,a			;5f08
	ld a,l			;5f09
	bit 7,a		;5f0a
	jr z,media_fila		;5f0c
	and 003h		;5f0e   ; ...hacia donde se mueve, si esta preparado...
	add a,a			;5f10   ; por 4
	add a,a			;5f11
	ld b,a			;5f12
	add a,a			;5f13   ; por 2
	add a,b			;5f14
	add a,c			;5f15
	ld c,a			;5f16
media_fila:		; ...y si cae en media fila
	ld a,(ix+001h)		;5f17   ; su altura, en medias filas
	and 001h		;5f1a
	add a,a			;5f1c   ; por 2
	ld b,a			;5f1d
	add a,a			;5f1e   ; por 2
	add a,b			;5f1f
	add a,c			;5f20
	ld l,a			;5f21
	ld h,000h		;5f22
	ld bc,05f2fh		;5f24   ; Doce dibujos de 2 x 3 caracteres
	add hl,bc			;5f27
	ld (ix+004h),h		;5f28   ; byte alto
	ld (ix+003h),l		;5f2b   ; sus caracteres
	ret			;5f2e

; ----------------------------------------------------------------------
; DATOS caracteres_del_portero: Doce dibujos de 2 x 3 caracteres: seis del de
;   la izquierda y seis del de la derecha
;   0x5f2f..0x5f77  (72 bytes)
DATA_caracteres_del_portero:
	defb 011h,012h,013h,014h,0b0h,0b0h	; 5f2f
	defb 015h,016h,017h,018h,019h,01ah	; 5f35
	defb 02ah,02bh,017h,02ch,019h,01ah	; 5f3b
	defb 025h,026h,027h,028h,013h,029h	; 5f41
	defb 011h,01bh,013h,01ch,01dh,01eh	; 5f47
	defb 015h,021h,017h,022h,023h,024h	; 5f4d
	defb 011h,012h,013h,014h,0b0h,0b0h	; 5f53
	defb 015h,016h,017h,018h,019h,01ah	; 5f59
	defb 021h,022h,023h,018h,024h,01ah	; 5f5f
	defb 01bh,01ch,01dh,012h,01eh,014h	; 5f65
	defb 025h,012h,026h,027h,028h,029h	; 5f6b
	defb 015h,016h,02ah,018h,02bh,02ch	; 5f71

; ======================================================================
; CODIGO 0x5f77..0x6082  (267 bytes)
; ======================================================================


dibujos_de_porteros:		; Los dos porteros usan los mismos 32 caracteres: se cambian al pasar la camara por el centro
	ld a,(0e058h)		;5f77   ; donde se saca
	and a			;5f7a
	jr z,dibujos_al_vuelo		;5f7b   ; al sacar de una esquina, segun donde se saque
	ld a,(0e024h)		;5f7d   ; la columna de la camara
	cp 012h		;5f80   ; la vista en la mitad izquierda o en la derecha?
	jr c,dibujos_del_izquierdo		;5f82
	jr dibujos_del_derecho		;5f84
dibujos_al_vuelo:		; Justo al cruzar el centro
	ld a,(0e024h)		;5f86   ; la columna de la camara
	cp 00eh		;5f89
	jr z,dibujos_del_izquierdo		;5f8b
	cp 00dh		;5f8d
	jr z,dibujos_del_izquierdo		;5f8f
	cp 017h		;5f91
	jr z,dibujos_del_derecho		;5f93
	cp 016h		;5f95
	ret nz			;5f97
dibujos_del_derecho:		; Los del portero de la derecha, a los tres tercios
	di			;5f98   ; que la interrupcion no toque la VRAM a la vez
	ld hl,0b564h		;5f99   ; 32 caracteres
	ld de,00080h		;5f9c   ; dibujos del tercio 1, desde el 10
	ld bc,00100h		;5f9f   ; 256 bytes
	call a_vram		;5fa2
	ld hl,0b564h		;5fa5   ; 32 caracteres
	ld de,00880h		;5fa8   ; dibujos del tercio 2, desde el 10
	ld bc,00100h		;5fab   ; 256 bytes
	call a_vram		;5fae
	ld hl,0b564h		;5fb1   ; 32 caracteres
	ld de,01080h		;5fb4   ; dibujos del tercio 3, desde el 10
	ld bc,00100h		;5fb7   ; 256 bytes
	call a_vram		;5fba
	ld hl,0b764h		;5fbd   ; Sus colores
	ld de,02080h		;5fc0   ; colores del tercio 1, desde el 10
	ld bc,00100h		;5fc3   ; 256 bytes
	call a_vram		;5fc6
	ld hl,0b764h		;5fc9   ; Sus colores
	ld de,02880h		;5fcc   ; colores del tercio 2, desde el 10
	ld bc,00100h		;5fcf   ; 256 bytes
	call a_vram		;5fd2
	ld hl,0b764h		;5fd5   ; Sus colores
	ld de,03080h		;5fd8   ; colores del tercio 3, desde el 10
	ld bc,00100h		;5fdb   ; 256 bytes
	call a_vram		;5fde
	ei			;5fe1   ; ya puede
	ret			;5fe2
dibujos_del_izquierdo:		; Los del de la izquierda
	di			;5fe3   ; que la interrupcion no toque la VRAM a la vez
	ld hl,0b464h		;5fe4   ; 32 caracteres
	ld de,00080h		;5fe7   ; dibujos del tercio 1, desde el 10
	ld bc,00100h		;5fea   ; 256 bytes
	call a_vram		;5fed
	ld hl,0b464h		;5ff0   ; 32 caracteres
	ld de,00880h		;5ff3   ; dibujos del tercio 2, desde el 10
	ld bc,00100h		;5ff6   ; 256 bytes
	call a_vram		;5ff9
	ld hl,0b464h		;5ffc   ; 32 caracteres
	ld de,01080h		;5fff   ; dibujos del tercio 3, desde el 10
	ld bc,00100h		;6002   ; 256 bytes
	call a_vram		;6005
	ld hl,0b664h		;6008   ; Sus colores
	ld de,02080h		;600b   ; colores del tercio 1, desde el 10
	ld bc,00100h		;600e   ; 256 bytes
	call a_vram		;6011
	ld hl,0b664h		;6014   ; Sus colores
	ld de,02880h		;6017   ; colores del tercio 2, desde el 10
	ld bc,00100h		;601a   ; 256 bytes
	call a_vram		;601d
	ld hl,0b664h		;6020   ; Sus colores
	ld de,03080h		;6023   ; colores del tercio 3, desde el 10
	ld bc,00100h		;6026   ; 256 bytes
	call a_vram		;6029
	ei			;602c   ; ya puede
	ret			;602d
sprite_del_portero:		; El sprite rojo que lleva encima
	ld hl,0e025h		;602e   ; la fila de la camara
	ld a,(ix+001h)		;6031   ; su altura, en medias filas
	rrca			;6034
	and 01fh		;6035   ; entre ocho: de puntos a casillas
	sub (hl)			;6037
	add a,a			;6038   ; por 8
	add a,a			;6039
	add a,a			;603a
	ld d,a			;603b
	ld a,(ix+002h)		;603c   ; sus marcas: 0 sube, 1 baja, 2 el de la derecha, 3 repintar, 7 agachado
	ld l,a			;603f
	and 004h		;6040
	add a,a			;6042   ; por 2
	ld c,a			;6043
	add a,a			;6044   ; por 2
	add a,c			;6045
	ld c,a			;6046
	ld a,l			;6047
	bit 7,a		;6048
	jr z,sprite_media_fila		;604a
	and 003h		;604c
	add a,a			;604e   ; por 8
	add a,a			;604f
	add a,a			;6050
	add a,c			;6051
	ld c,a			;6052
sprite_media_fila:		; Que sprite
	ld a,(ix+001h)		;6053   ; su altura, en medias filas
	and 001h		;6056
	add a,a			;6058   ; por 4
	add a,a			;6059
	add a,c			;605a
	ld c,a			;605b
	ld b,000h		;605c
	ld hl,06082h		;605e   ; Doce
	add hl,bc			;6061
	ld a,(hl)			;6062
	add a,d			;6063
	ld (0e1c8h),a		;6064   ; el sprite del portero
	ex de,hl			;6067
	ld hl,0e024h		;6068   ; la columna de la camara
	ld a,(ix+000h)		;606b   ; la columna del portero
	sub (hl)			;606e
	add a,a			;606f   ; por 8
	add a,a			;6070
	add a,a			;6071
	ex de,hl			;6072
	inc hl			;6073
	add a,(hl)			;6074
	ld (0e1c9h),a		;6075   ; su X
	inc hl			;6078
	ld de,0e1cah		;6079   ; su dibujo
	ld bc,00002h		;607c
	ldir		;607f   ; los copia
	ret			;6081

; ----------------------------------------------------------------------
; DATOS sprites_del_portero: Doce: cuanto se corre en alto y en ancho, dibujo
;   y color
;   0x6082..0x60b2  (48 bytes)
DATA_sprites_del_portero:
	defb 000h,000h,084h,006h	; 6082
	defb 004h,000h,084h,006h	; 6086
	defb 000h,000h,090h,006h	; 608a
	defb 004h,000h,090h,006h	; 608e
	defb 004h,000h,08ch,006h	; 6092
	defb 008h,000h,08ch,006h	; 6096
	defb 000h,000h,088h,006h	; 609a
	defb 004h,000h,088h,006h	; 609e
	defb 000h,000h,098h,006h	; 60a2
	defb 004h,000h,098h,006h	; 60a6
	defb 004h,000h,094h,006h	; 60aa
	defb 008h,000h,094h,006h	; 60ae

; ======================================================================
; CODIGO 0x60b2..0x60bf  (13 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Las pantallas y los letreros  =====
; ----------------------------------------------------------------------
pantalla:		; A: cual de las 22
	add a,a			;60b2   ; por 2
	ld e,a			;60b3
	ld d,000h		;60b4
	ld hl,060bfh		;60b6   ; Veintidos rutinas
	add hl,de			;60b9
	ld e,(hl)			;60ba
	inc hl			;60bb
	ld d,(hl)			;60bc
	ex de,hl			;60bd
	jp (hl)			;60be   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS pantallas: Veintidos rutinas; la 0C y la 0D son la misma
;   0x60bf..0x60eb  (44 bytes)
DATA_pantallas:
	defw 060ebh,060ech,060f7h,061cah	; 60bf  -> pantalla_00 pantalla_01 pantalla_02 pantalla_03
	defw 0636ah,063d5h,063dah,063f8h	; 60c7  -> pantalla_04 pantalla_05 pantalla_06 pantalla_07
	defw 06431h,06456h,064b0h,064beh	; 60cf  -> pantalla_08 pantalla_09 pantalla_0A pantalla_0B
	defw 06509h,06509h,0651ch,06592h	; 60d7  -> pantalla_0D pantalla_0D pantalla_0E pantalla_0F
	defw 065beh,065d5h,065e7h,065f3h	; 60df  -> pantalla_10 pantalla_11 pantalla_12 pantalla_13
	defw 06612h,06647h	; 60e7  -> pantalla_14 pantalla_15

; ======================================================================
; CODIGO 0x60eb..0x616a  (127 bytes)
; ======================================================================


pantalla_00:		; Nada
	ret			;60eb
pantalla_01:		; Toda la tabla de nombres con espacios
	ld hl,03800h		;60ec   ; fila 0, columna 0
	ld bc,00300h		;60ef
	ld a,020h		;60f2
	jp llena_vram		;60f4
pantalla_02:		; La pista: marcador, periodo, nivel y la vista
	call graficos_de_la_pista		;60f7   ; la pista, las letras y el publico, en los tres tercios
	xor a			;60fa   ; sin salto pendiente
	ld (0e020h),a		;60fb   ; las marcas de la camara, de lado
	ld (0e021h),a		;60fe   ; las marcas de la camara, de alto
	ld a,(0e058h)		;6101   ; donde se saca
	add a,a			;6104   ; por 2
	ld de,061bah		;6105   ; la vista, donde se saque
	ld l,a			;6108
	ld h,000h		;6109
	add hl,de			;610b
	ld a,(hl)			;610c
	ld (0e024h),a		;610d   ; la columna de la camara
	inc hl			;6110
	ld a,(hl)			;6111
	ld (0e025h),a		;6112   ; la fila de la camara
	ld a,014h		;6115   ; la vista de la pista
	call pantalla		;6117
	ld hl,0616ah		;611a   ; la fila de arriba: 1UP - 2UP TIME
	ld de,03800h		;611d   ; fila 0, columna 0
	ld bc,00020h		;6120   ; 32 bytes
	call a_vram		;6123
	ld a,(0e00bh)		;6126   ; cuantos juegan: 0, uno; 2, dos
	and 002h		;6129
	jr nz,pantalla_02_abajo		;612b
	ld hl,0618ah		;612d   ; con un jugador, CPU en vez de 2UP
	ld de,0380eh		;6130   ; fila 0, columna 14
	ld bc,00003h		;6133   ; 3 bytes
	call a_vram		;6136
pantalla_02_abajo:		; La fila de abajo: PERIOD y LEVEL
	ld hl,0618dh		;6139   ; "PERIOD LEVEL"
	ld de,03ae0h		;613c   ; fila 23, columna 0
	ld bc,00020h		;613f   ; 32 bytes
	call a_vram		;6142
	call pantalla_08		;6145   ; el numero de periodo
	call pantalla_0A		;6148   ; y el nivel
	call pantalla_07		;614b   ; y el reloj
	ld a,(0e00bh)		;614e   ; cuantos juegan: 0, uno; 2, dos
	and 002h		;6151
	jr z,pantalla_02_vista		;6153
	ld hl,061adh		;6155   ; con dos jugadores no hay nivel: lo borra
	ld de,03af3h		;6158   ; fila 23, columna 19
	ld bc,0000ah		;615b   ; 10 bytes
	call a_vram		;615e
pantalla_02_vista:		; A pintar
	ld a,(0e020h)		;6161   ; las marcas de la camara, de lado
	set 7,a		;6164
	ld (0e020h),a		;6166   ; las marcas de la camara, de lado
	ret			;6169

; ----------------------------------------------------------------------
; DATOS texto_1UP: "1UP - 2UP TIME": 32 letras
;   0x616a..0x618a  (32 bytes)
DATA_texto_1UP:
	defb 020h,020h,020h,020h,031h,055h,050h,020h,020h,020h,02dh,020h,020h,020h,032h,055h,050h,020h,020h,054h,049h,04dh,045h,020h,020h,020h,020h,020h,020h,020h,020h,020h	; 616a      1UP   -   2UP  TIME         

; ----------------------------------------------------------------------
; DATOS texto_CPU: "CPU"
;   0x618a..0x618d  (3 bytes)
DATA_texto_CPU:
	defb 043h,050h,055h	; 618a

; ----------------------------------------------------------------------
; DATOS texto_PERIOD_LEVEL: "PERIOD LEVEL": 32 letras
;   0x618d..0x61ad  (32 bytes)
DATA_texto_PERIOD_LEVEL:
	defb 020h,020h,020h,020h,020h,020h,020h,050h,045h,052h,049h,04fh,044h,020h,020h,020h,020h,020h,020h,020h,04ch,045h,056h,045h,04ch,020h,020h,020h,020h,020h,020h,020h	; 618d         PERIOD       LEVEL       

; ----------------------------------------------------------------------
; DATOS texto_sin_nivel: Espacios para borrar el nivel
;   0x61ad..0x61ba  (13 bytes)
DATA_texto_sin_nivel:
	defb 020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h	; 61ad               

; ----------------------------------------------------------------------
; DATOS vista_del_saque: Columna y fila de la camara por marca de saque
;   0x61ba..0x61ca  (16 bytes)
DATA_vista_del_saque:
	defb 012h,005h	; 61ba
	defb 001h,001h	; 61bc
	defb 012h,005h	; 61be
	defb 001h,009h	; 61c0
	defb 012h,005h	; 61c2
	defb 023h,001h	; 61c4
	defb 012h,005h	; 61c6
	defb 023h,009h	; 61c8

; ======================================================================
; CODIGO 0x61ca..0x627e  (180 bytes)
; ======================================================================


pantalla_03:		; El titulo: quince lineas de caracteres
	ld hl,0627eh		;61ca   ; el rotulo, doce trozos
	ld de,0384eh		;61cd   ; fila 2, columna 14
	ld bc,00005h		;61d0   ; 5 bytes
	call a_vram		;61d3
	ld hl,06283h		;61d6
	ld de,0386bh		;61d9   ; fila 3, columna 11
	ld bc,0000ah		;61dc   ; 10 bytes
	call a_vram		;61df
	ld hl,0628dh		;61e2
	ld de,03888h		;61e5   ; fila 4, columna 8
	ld bc,00010h		;61e8   ; 16 bytes
	call a_vram		;61eb
	ld hl,0629dh		;61ee
	ld de,038a8h		;61f1   ; fila 5, columna 8
	ld bc,00010h		;61f4   ; 16 bytes
	call a_vram		;61f7
	ld hl,062adh		;61fa
	ld de,038c5h		;61fd   ; fila 6, columna 5
	ld bc,00016h		;6200   ; 22 bytes
	call a_vram		;6203
	ld hl,062c3h		;6206
	ld de,038e5h		;6209   ; fila 7, columna 5
	ld bc,00016h		;620c   ; 22 bytes
	call a_vram		;620f
	ld hl,062d9h		;6212
	ld de,0390ch		;6215   ; fila 8, columna 12
	ld bc,00008h		;6218   ; 8 bytes
	call a_vram		;621b
	ld hl,062e1h		;621e
	ld de,0392bh		;6221   ; fila 9, columna 11
	ld bc,00009h		;6224   ; 9 bytes
	call a_vram		;6227
	ld hl,062eah		;622a
	ld de,03947h		;622d   ; fila 10, columna 7
	ld bc,00012h		;6230   ; 18 bytes
	call a_vram		;6233
	ld hl,062fch		;6236
	ld de,03967h		;6239   ; fila 11, columna 7
	ld bc,00012h		;623c   ; 18 bytes
	call a_vram		;623f
	ld hl,0630eh		;6242
	ld de,03987h		;6245   ; fila 12, columna 7
	ld bc,00012h		;6248   ; 18 bytes
	call a_vram		;624b
	ld hl,06320h		;624e
	ld de,039a7h		;6251   ; fila 13, columna 7
	ld bc,00011h		;6254   ; 17 bytes
	call a_vram		;6257
	ld hl,06331h		;625a   ; "1PLAY PUSH 1 KEY"
	ld de,03a24h		;625d   ; fila 17, columna 4
	ld bc,00017h		;6260   ; 23 bytes
	call a_vram		;6263
	ld hl,06348h		;6266   ; "2PLAY PUSH 2 KEY"
	ld de,03a64h		;6269   ; fila 19, columna 4
	ld bc,00017h		;626c   ; 23 bytes
	call a_vram		;626f
	ld hl,0635fh		;6272   ; "(c) SEGA 1986"
	ld de,03acah		;6275   ; fila 22, columna 10
	ld bc,0000bh		;6278   ; 11 bytes
	jp a_vram		;627b

; ----------------------------------------------------------------------
; DATOS rotulo: CHAMPION ICE HOCKEY dibujado con caracteres: doce filas
;   0x627e..0x6331  (179 bytes)
DATA_rotulo:
	defb 08dh,08fh,020h,091h,093h	; 627e
	defb 089h,08bh,020h,08eh,090h,020h,092h,094h,020h,095h	; 6283  .. .. .. .
	defb 085h,087h,020h,08ah,08ch,020h,020h,020h,020h,020h,020h,020h,096h,020h,081h,097h	; 628d  .. ..       . ..
	defb 086h,088h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,082h,098h	; 629d  ..            ..
	defb 081h,083h,020h,020h,020h,020h,09ch,09dh,09eh,0a1h,0a2h,0a3h,0a1h,0a2h,09eh,020h,020h,020h,020h,020h,099h,093h	; 62ad  ..    .........     ..
	defb 082h,084h,020h,020h,020h,020h,020h,09fh,020h,09fh,020h,0a4h,0a8h,0a9h,0aah,020h,020h,020h,020h,020h,09ah,09bh	; 62c3  ..     . . ....     ..
	defb 09fh,020h,09fh,020h,0a5h,0abh,0ach,0adh	; 62d9  . . ....
	defb 09ch,0a0h,09eh,0a7h,0a2h,0a6h,0a7h,0a2h,09eh	; 62e1  .........
	defb 0aeh,020h,0aeh,0b6h,0b9h,0bah,0b6h,0b9h,0bah,0aeh,0beh,0c1h,0b6h,0b9h,0c4h,0aeh,020h,0aeh	; 62ea  . .............. .
	defb 0afh,0b2h,0b4h,0b7h,020h,0b7h,0b7h,020h,0bch,0b7h,0bfh,020h,0afh,0b2h,0c5h,0c7h,0c9h,0cbh	; 62fc  .... .. ... ......
	defb 0b0h,0b3h,0b5h,0b7h,020h,0b7h,0b7h,020h,0bdh,0b7h,0c0h,0c2h,0b0h,0b3h,0c6h,0c8h,0cah,0cch	; 630e  .... .. ..........
	defb 0b1h,020h,0b1h,0b8h,0b9h,0bbh,0b8h,0b9h,0bbh,0b1h,020h,0c3h,0b8h,0b9h,0c4h,020h,0b1h	; 6320  . ........ .... .

; ----------------------------------------------------------------------
; DATOS texto_1PLAY: "1PLAY PUSH 1 KEY"
;   0x6331..0x6348  (23 bytes)
DATA_texto_1PLAY:
	defb 020h,020h,020h,020h,031h,050h,04ch,041h,059h,020h,050h,055h,053h,048h,020h,031h,020h,04bh,045h,059h,020h,020h,020h	; 6331      1PLAY PUSH 1 KEY   

; ----------------------------------------------------------------------
; DATOS texto_2PLAY: "2PLAY PUSH 2 KEY"
;   0x6348..0x635f  (23 bytes)
DATA_texto_2PLAY:
	defb 020h,020h,020h,020h,032h,050h,04ch,041h,059h,020h,050h,055h,053h,048h,020h,032h,020h,04bh,045h,059h,020h,020h,020h	; 6348      2PLAY PUSH 2 KEY   

; ----------------------------------------------------------------------
; DATOS texto_SEGA: "(c) SEGA 1986"
;   0x635f..0x636a  (11 bytes)
DATA_texto_SEGA:
	defb 03bh,020h,053h,045h,047h,041h,020h,031h,039h,038h,036h	; 635f  ; SEGA 1986

; ======================================================================
; CODIGO 0x636a..0x639f  (53 bytes)
; ======================================================================


pantalla_04:		; Elegir nivel
	ld a,001h		;636a   ; en blanco
	call pantalla		;636c
	ld hl,0639fh		;636f   ; "SELECT LEVEL"
	ld de,038eah		;6372   ; fila 7, columna 10
	ld bc,0000ch		;6375   ; 12 bytes
	call a_vram		;6378
	ld hl,063abh		;637b   ; "1 AMATEUR"
	ld de,03948h		;637e   ; fila 10, columna 8
	ld bc,00009h		;6381   ; 9 bytes
	call a_vram		;6384
	ld hl,063b4h		;6387   ; "2 SEMI-PROFESSIONAL"
	ld de,03988h		;638a   ; fila 12, columna 8
	ld bc,00013h		;638d   ; 19 bytes
	call a_vram		;6390
	ld hl,063c7h		;6393   ; "3 PROFESSIONAL"
	ld de,039c8h		;6396   ; fila 14, columna 8
	ld bc,0000eh		;6399   ; 14 bytes
	jp a_vram		;639c

; ----------------------------------------------------------------------
; DATOS texto_niveles: "SELECT LEVEL", "1 AMATEUR", "2 SEMI-PROFESSIONAL" y "3
;   PROFESSIONAL"
;   0x639f..0x63d5  (54 bytes)
DATA_texto_niveles:
	defb 053h,045h,04ch,045h,043h,054h,020h,04ch,045h,056h,045h,04ch	; 639f  SELECT LEVEL
	defb 031h,020h,041h,04dh,041h,054h,045h,055h,052h	; 63ab  1 AMATEUR
	defb 032h,020h,053h,045h,04dh,049h,02dh,050h,052h,04fh,046h,045h,053h,053h,049h,04fh,04eh,041h,04ch	; 63b4  2 SEMI-PROFESSIONAL
	defb 033h,020h,050h,052h,04fh,046h,045h,053h,053h,049h,04fh,04eh,041h,04ch	; 63c7  3 PROFESSIONAL

; ======================================================================
; CODIGO 0x63d5..0x63f2  (29 bytes)
; ======================================================================


pantalla_05:		; La flecha del nivel elegido
	ld b,03ch		;63d5   ; el caracter de la flecha
	jp pon_flecha		;63d7
pantalla_06:		; Borra la flecha
	ld b,020h		;63da
pon_flecha:		; B: el caracter
	ld a,(0e012h)		;63dc   ; el nivel, de 0 a 2
	add a,a			;63df   ; por 2
	ld e,a			;63e0
	ld d,000h		;63e1
	ld hl,063f2h		;63e3   ; Tres casillas
	add hl,de			;63e6
	ld e,(hl)			;63e7
	inc hl			;63e8
	ld d,(hl)			;63e9
	ex de,hl			;63ea
	ld a,b			;63eb
	di			;63ec   ; que la interrupcion no toque la VRAM a la vez
	call un_caracter		;63ed
	ei			;63f0   ; ya puede
	ret			;63f1

; ----------------------------------------------------------------------
; DATOS sitio_de_la_flecha: Tres casillas
;   0x63f2..0x63f8  (6 bytes)
DATA_sitio_de_la_flecha:
	defw 03946h,03986h,039c6h	; 63f2

; ======================================================================
; CODIGO 0x63f8..0x6447  (79 bytes)
; ======================================================================


pantalla_07:		; El reloj
	ld hl,03818h		;63f8   ; fila 0, columna 24
	ld de,0e00eh		;63fb   ; los minutos
	ld c,000h		;63fe   ; los minutos, sin el cero de delante
	call dos_cifras		;6400
	inc hl			;6403
	inc de			;6404
	ld a,03ah		;6405   ; los dos puntos
	call un_caracter		;6407
	inc hl			;640a
	ld c,0ffh		;640b   ; y los segundos, con el
	jp dos_cifras		;640d
dos_cifras:		; DE: el numero; C: 0 para quitar el cero de delante
	ld a,(de)			;6410
	rrca			;6411   ; entre 16
	rrca			;6412
	rrca			;6413
	rrca			;6414
	and 00fh		;6415
	jr nz,cifra		;6417
	ld b,a			;6419
	ld a,c			;641a
	and a			;641b
	ld a,b			;641c
	jr nz,cifra		;641d
	ld a,020h		;641f
	jr pon_cifra		;6421
cifra:		; A caracter
	or 030h		;6423
pon_cifra:		; A la pantalla
	call un_caracter		;6425
	inc hl			;6428
	ld a,(de)			;6429
	and 00fh		;642a
	or 030h		;642c
	jp un_caracter		;642e
pantalla_08:		; El numero de periodo
	ld a,(0e013h)		;6431   ; el periodo, de 0 a 2
	ld c,a			;6434
	add a,a			;6435   ; por 2
	add a,c			;6436
	ld e,a			;6437
	ld d,000h		;6438
	ld hl,06447h		;643a   ; "1ST2ND3RD4TH5TH"
	add hl,de			;643d
	ld de,03ae3h		;643e   ; fila 23, columna 3
	ld bc,00003h		;6441   ; 3 bytes
	jp a_vram		;6444

; ----------------------------------------------------------------------
; DATOS texto_periodos: "1ST2ND3RD4TH5TH": el cuarto y el quinto no se usan
;   0x6447..0x6456  (15 bytes)
DATA_texto_periodos:
	defb 031h,053h,054h	; 6447
	defb 032h,04eh,044h	; 644a
	defb 033h,052h,044h	; 644d
	defb 034h,054h,048h	; 6450
	defb 035h,054h,048h	; 6453

; ======================================================================
; CODIGO 0x6456..0x6515  (191 bytes)
; ======================================================================


pantalla_09:		; Los goles
	ld a,(0e031h)		;6456   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and 001h		;6459
	ret nz			;645b   ; en el titulo no
	ld de,0e00ch		;645c   ; los goles del 1
	ld hl,03808h		;645f   ; fila 0, columna 8
	call pon_goles		;6462
	ld de,0e00dh		;6465   ; los goles del 2
	ld hl,0380bh		;6468   ; fila 0, columna 11
	ld a,(de)			;646b
	and 0f0h		;646c
	jr nz,goles_de_dos_cifras		;646e   ; de una cifra, pegado al guion
	call pon_direccion_vram		;6470
	call unidades		;6473   ; las unidades
	ex (sp),hl			;6476   ; da tiempo al VDP
	ex (sp),hl			;6477
	ld a,020h		;6478   ; y borra la de al lado
	push bc			;647a
	ld bc,(00006h)		;647b   ; los puertos del VDP, como los da la BIOS
	out (c),a		;647f   ; a la VRAM
	pop bc			;6481
	ret			;6482
goles_de_dos_cifras:		; De dos cifras
	jp pon_goles		;6483
pon_goles:		; DE: el numero; HL: donde
	call pon_direccion_vram		;6486
	ld c,000h		;6489
	ld a,(de)			;648b
	rrca			;648c   ; entre 16
	rrca			;648d
	rrca			;648e
	rrca			;648f
	and 00fh		;6490
	jr nz,decenas		;6492
	ld a,020h		;6494
	jr escribe_decenas		;6496
decenas:		; Las decenas
	add a,030h		;6498
escribe_decenas:		; A la pantalla
	push bc			;649a
	ld bc,(00006h)		;649b   ; los puertos del VDP, como los da la BIOS
	out (c),a		;649f   ; a la VRAM
	pop bc			;64a1
unidades:		; Las unidades
	ld a,(de)			;64a2
	and 00fh		;64a3
	add a,030h		;64a5
	push bc			;64a7
	ld bc,(00006h)		;64a8   ; los puertos del VDP, como los da la BIOS
	out (c),a		;64ac   ; a la VRAM
	pop bc			;64ae
	ret			;64af
pantalla_0A:		; El nivel, del 1 al 3
	ld a,(0e012h)		;64b0   ; el nivel, de 0 a 2
	inc a			;64b3
	and 00fh		;64b4
	or 030h		;64b6
	ld hl,03afah		;64b8   ; fila 23, columna 26
	jp un_caracter		;64bb
pantalla_0B:		; IX: un portero, tres filas de dos caracteres
	ld a,(0e020h)		;64be   ; las marcas de la camara, de lado
	and 080h		;64c1   ; solo si se ha pintado la vista
	ret z			;64c3
	ld a,(ix+007h)		;64c4   ; lo que hay que pintar de el
	bit 7,a		;64c7   ; y si le toca
	ret z			;64c9
	and 07fh		;64ca
	ld (ix+007h),a		;64cc   ; lo que hay que pintar de el
	ld h,(ix+006h)		;64cf   ; byte alto
	ld l,(ix+005h)		;64d2   ; su sitio en la pantalla
	ld d,(ix+004h)		;64d5   ; byte alto
	ld e,(ix+003h)		;64d8   ; sus caracteres
	ld a,(ix+001h)		;64db   ; arriba del todo caben dos filas
	cp 012h		;64de
	ld a,003h		;64e0
	jr nz,filas_del_portero		;64e2
	ld a,002h		;64e4
filas_del_portero:		; Cuantas
	ld (0e027h),a		;64e6   ; las filas que quedan
fila_del_portero:		; Una
	ld a,(de)			;64e9
	call un_caracter		;64ea
	inc de			;64ed
	inc hl			;64ee
	ld a,(ix+007h)		;64ef   ; lo que hay que pintar de el
	cp 001h		;64f2   ; solo media anchura?
	jr z,siguiente_fila		;64f4
	ld a,(de)			;64f6
	call un_caracter		;64f7
siguiente_fila:		; 32 menos lo que ha avanzado
	ld bc,0001fh		;64fa
	add hl,bc			;64fd
	inc de			;64fe
	ld a,(0e027h)		;64ff   ; las filas que quedan
	dec a			;6502
	ld (0e027h),a		;6503   ; las filas que quedan
	jr nz,fila_del_portero		;6506
	ret			;6508
pantalla_0D:		; " ICING "
	ld hl,06515h		;6509   ; " ICING "
	ld de,0398dh		;650c   ; fila 12, columna 13
	ld bc,00007h		;650f   ; 7 bytes
	jp a_vram		;6512

; ----------------------------------------------------------------------
; DATOS texto_ICING: " ICING "
;   0x6515..0x651c  (7 bytes)
DATA_texto_ICING:
	defb 020h,049h,043h,049h,04eh,047h,020h	; 6515

; ======================================================================
; CODIGO 0x651c..0x6554  (56 bytes)
; ======================================================================


pantalla_0E:		; Quien ha ganado
	ld a,(0e00ch)		;651c   ; los goles del 1
	ld c,a			;651f
	ld a,(0e00dh)		;6520   ; los goles del 2
	sub c			;6523
	jr z,empate		;6524
	jp nc,gana_el_segundo		;6526   ; un jugador o el ordenador
	ld hl,06554h		;6529   ; " WINNER PLAYER 1 "
	jp pon_ganador		;652c   ; en la fila 6
gana_el_segundo:		; Un jugador o el ordenador
	ld a,(0e00bh)		;652f   ; cuantos juegan: 0, uno; 2, dos
	bit 1,a		;6532   ; juegan dos?
	jr z,gana_el_ordenador		;6534
	ld hl,06565h		;6536   ; " WINNER PLAYER 2 "
	jp pon_ganador		;6539   ; en la fila 6
gana_el_ordenador:		; " WINNER COMPUTER "
	ld hl,06576h		;653c
pon_ganador:		; En la fila 6
	ld de,038c8h		;653f   ; fila 6, columna 8
	ld bc,00011h		;6542   ; 17 bytes
	jp a_vram		;6545
empate:		; " TIED GAME "
	ld hl,06587h		;6548
	ld de,038cbh		;654b   ; fila 6, columna 11
	ld bc,0000bh		;654e   ; 11 bytes
	jp a_vram		;6551

; ----------------------------------------------------------------------
; DATOS textos_del_final: " WINNER PLAYER 1 ", " WINNER PLAYER 2 ", " WINNER
;   COMPUTER " y " TIED GAME "
;   0x6554..0x6592  (62 bytes)
DATA_textos_del_final:
	defb 020h,057h,049h,04eh,04eh,045h,052h,020h,050h,04ch,041h,059h,045h,052h,020h,031h,020h	; 6554   WINNER PLAYER 1 
	defb 020h,057h,049h,04eh,04eh,045h,052h,020h,050h,04ch,041h,059h,045h,052h,020h,032h,020h	; 6565   WINNER PLAYER 2 
	defb 020h,057h,049h,04eh,04eh,045h,052h,020h,043h,04fh,04dh,050h,055h,054h,045h,052h,020h	; 6576   WINNER COMPUTER 
	defb 020h,054h,049h,045h,044h,020h,047h,041h,04dh,045h,020h	; 6587   TIED GAME 

; ======================================================================
; CODIGO 0x6592..0x65aa  (24 bytes)
; ======================================================================


pantalla_0F:		; "2ND PERIOD" o "3RD PERIOD": no la pide nadie, la pulidora escribe otra copia
	ld a,(0e013h)		;6592   ; el periodo, de 0 a 2
	and a			;6595
	jp z,pantalla_0F_segundo		;6596   ; "2ND PERIOD"
	ld hl,065b4h		;6599
	jr pantalla_0F_pon		;659c
pantalla_0F_segundo:		; "2ND PERIOD"
	ld hl,065aah		;659e   ; "2ND PERIOD" y "3RD PERIOD", los de la pantalla 0F
pantalla_0F_pon:		; En la fila 12
	ld de,0398bh		;65a1   ; fila 12, columna 11
	ld bc,0000ah		;65a4   ; 10 bytes
	jp a_vram		;65a7

; ----------------------------------------------------------------------
; DATOS texto_2ND_PERIOD: "2ND PERIOD" y "3RD PERIOD", los de la pantalla 0F
;   0x65aa..0x65be  (20 bytes)
DATA_texto_2ND_PERIOD:
	defb 032h,04eh,044h,020h,050h,045h,052h,049h,04fh,044h	; 65aa  2ND PERIOD
	defb 033h,052h,044h,020h,050h,045h,052h,049h,04fh,044h	; 65b4  3RD PERIOD

; ======================================================================
; CODIGO 0x65be..0x65ca  (12 bytes)
; ======================================================================


pantalla_10:		; " GAME OVER "
	ld hl,065cah		;65be   ; " GAME OVER "
	ld de,0396bh		;65c1   ; fila 11, columna 11
	ld bc,0000bh		;65c4   ; 11 bytes
	jp a_vram		;65c7

; ----------------------------------------------------------------------
; DATOS texto_GAME_OVER: " GAME OVER "
;   0x65ca..0x65d5  (11 bytes)
DATA_texto_GAME_OVER:
	defb 020h,047h,041h,04dh,045h,020h,04fh,056h,045h,052h,020h	; 65ca   GAME OVER 

; ======================================================================
; CODIGO 0x65d5..0x65e1  (12 bytes)
; ======================================================================


pantalla_11:		; " GOAL "
	ld hl,065e1h		;65d5   ; " GOAL "
	ld de,0398eh		;65d8   ; fila 12, columna 14
	ld bc,00006h		;65db   ; 6 bytes
	jp a_vram		;65de

; ----------------------------------------------------------------------
; DATOS texto_GOAL: " GOAL "
;   0x65e1..0x65e7  (6 bytes)
DATA_texto_GOAL:
	defb 020h,047h,04fh,041h,04ch,020h	; 65e1

; ======================================================================
; CODIGO 0x65e7..0x65fe  (23 bytes)
; ======================================================================


pantalla_12:		; "KOKOWA DEMO DESUYO": no la pide nadie
	ld hl,065feh		;65e7   ; "KOKOWA  DEMO  DESUYO"
	ld de,038c6h		;65ea   ; fila 6, columna 6
	ld bc,00014h		;65ed   ; 20 bytes
	jp a_vram		;65f0
pantalla_13:		; Borra el letrero anterior: tampoco la pide nadie
	ld hl,038c6h		;65f3   ; fila 6, columna 6
	ld a,020h		;65f6
	ld bc,00014h		;65f8   ; 20 bytes
	jp llena_vram		;65fb

; ----------------------------------------------------------------------
; DATOS texto_KOKOWA: "KOKOWA  DEMO  DESUYO": japones en letras latinas, "esto
;   es la demostracion"
;   0x65fe..0x6612  (20 bytes)
DATA_texto_KOKOWA:
	defb 04bh,04fh,04bh,04fh,057h,041h,020h,020h,044h,045h,04dh,04fh,020h,020h,044h,045h,053h,055h,059h,04fh	; 65fe  KOKOWA  DEMO  DESUYO

; ======================================================================
; CODIGO 0x6612..0x66f2  (224 bytes)
; ======================================================================


pantalla_14:		; La vista: 22 filas de 32 columnas de la pista
	ld a,(0e025h)		;6612   ; la fila de la camara
	ld b,a			;6615
	ld de,00044h		;6616   ; 68 columnas por fila
	ld hl,00000h		;6619
	and a			;661c
	jp z,vista_lista		;661d
baja_filas:		; Hasta la fila de la camara
	add hl,de			;6620
	djnz baja_filas		;6621
vista_lista:		; La pista
	ld de,0aa44h		;6623   ; 32 filas de 68 caracteres
	add hl,de			;6626
	ld a,(0e024h)		;6627   ; la columna de la camara
	ld e,a			;662a
	ld d,000h		;662b
	add hl,de			;662d
	ex de,hl			;662e
	ld b,016h		;662f   ; 22 filas
	ld hl,03820h		;6631   ; fila 1, columna 0
	call pon_direccion_vram		;6634
fila_de_la_vista:		; Una fila
	push bc			;6637
	ld bc,00020h		;6638
	call vuelca		;663b   ; BC bytes de DE a la VRAM
	ld hl,00024h		;663e   ; 32 pintadas y 36 mas hasta la siguiente
	add hl,de			;6641
	ex de,hl			;6642
	pop bc			;6643
	djnz fila_de_la_vista		;6644
	ret			;6646
pantalla_15:		; El premio: un dibujo con un bocadillo que dice "NICE"
	call apaga_todo		;6647   ; registro 1 = 82
	ld hl,06739h		;664a   ; sus sprites
	ld de,01800h		;664d   ; sprites
	ld bc,00100h		;6650   ; 256 bytes
	call a_vram		;6653
	ld hl,06839h		;6656   ; sus caracteres, del 92 al A7, en los tres tercios
	ld de,00490h		;6659   ; dibujos del tercio 1, desde el 92
	ld bc,000b0h		;665c
	call copia_y_guarda		;665f   ; a_vram sin perder HL ni BC
	ld de,00c90h		;6662   ; dibujos del tercio 2, desde el 92
	call copia_y_guarda		;6665   ; a_vram sin perder HL ni BC
	ld de,01490h		;6668   ; dibujos del tercio 3, desde el 92
	call copia_y_guarda		;666b   ; a_vram sin perder HL ni BC
	ld hl,068e9h		;666e   ; y sus colores
	ld de,02490h		;6671   ; colores del tercio 1, desde el 92
	call copia_y_guarda		;6674   ; a_vram sin perder HL ni BC
	ld de,02c90h		;6677   ; colores del tercio 2, desde el 92
	call copia_y_guarda		;667a   ; a_vram sin perder HL ni BC
	ld de,03490h		;667d   ; colores del tercio 3, desde el 92
	call copia_y_guarda		;6680   ; a_vram sin perder HL ni BC
	ld hl,066f2h		;6683   ; los ocho sprites
	ld de,0e180h		;6686   ; los sprites del primero
	ld bc,00020h		;6689
	ldir		;668c   ; los copia
	ld hl,06712h		;668e   ; el dibujo, tres columnas por cinco filas
	ld de,039ech		;6691   ; fila 15, columna 12
	ld bc,00003h		;6694   ; 3 bytes
	call a_vram		;6697
	ld hl,06715h		;669a
	ld de,03a0ch		;669d   ; fila 16, columna 12
	ld bc,00003h		;66a0   ; 3 bytes
	call a_vram		;66a3
	ld hl,06718h		;66a6
	ld de,03a2ch		;66a9   ; fila 17, columna 12
	ld bc,00003h		;66ac   ; 3 bytes
	call a_vram		;66af
	ld hl,0671bh		;66b2
	ld de,03a4ch		;66b5   ; fila 18, columna 12
	ld bc,00003h		;66b8   ; 3 bytes
	call a_vram		;66bb
	ld hl,0671eh		;66be
	ld de,03a6ch		;66c1   ; fila 19, columna 12
	ld bc,00003h		;66c4   ; 3 bytes
	call a_vram		;66c7
	ld hl,06721h		;66ca   ; el bocadillo, tres filas de ocho
	ld de,039cfh		;66cd   ; fila 14, columna 15
	ld bc,00008h		;66d0   ; 8 bytes
	call a_vram		;66d3
	ld hl,06729h		;66d6
	ld de,039efh		;66d9   ; fila 15, columna 15
	ld bc,00008h		;66dc   ; 8 bytes
	call a_vram		;66df
	ld hl,06731h		;66e2
	ld de,03a0fh		;66e5   ; fila 16, columna 15
	ld bc,00008h		;66e8   ; 8 bytes
	call a_vram		;66eb
	call enciende		;66ee   ; registro 1 = E2
pantalla_15_fin:		; Ya esta
	ret			;66f1

; ----------------------------------------------------------------------
; DATOS sprites_del_premio: Ocho sprites: Y, X, dibujo y color
;   0x66f2..0x6712  (32 bytes)
DATA_sprites_del_premio:
	defb 077h,068h,000h,008h	; 66f2
	defb 08fh,060h,004h,008h	; 66f6
	defb 07fh,060h,008h,004h	; 66fa
	defb 08fh,060h,00ch,004h	; 66fe
	defb 07fh,060h,010h,00bh	; 6702
	defb 06fh,064h,014h,009h	; 6706
	defb 06fh,068h,018h,001h	; 670a
	defb 077h,070h,01ch,00dh	; 670e

; ----------------------------------------------------------------------
; DATOS caracteres_del_premio: Cinco filas de tres y tres de ocho, con "NICE"
;   0x6712..0x6739  (39 bytes)
DATA_caracteres_del_premio:
	defb 092h,093h,094h	; 6712
	defb 095h,096h,097h	; 6715
	defb 098h,099h,020h	; 6718
	defb 09ah,09bh,020h	; 671b
	defb 09ch,09dh,020h	; 671e
	defb 0b0h,09eh,09fh,09fh,09fh,09fh,09fh,0a0h	; 6721  ........
	defb 0b0h,0a1h,04eh,049h,043h,045h,0a2h,0a3h	; 6729  ..NICE..
	defb 0a4h,0a5h,0a6h,0a6h,0a6h,0a6h,0a6h,0a7h	; 6731  ........

; ----------------------------------------------------------------------
; DATOS dibujos_del_premio: Los ocho dibujos de sprite de 16 x 16
;   0x6739..0x6839  (256 bytes)
DATA_dibujos_del_premio:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,038h,010h,000h,000h,000h,000h,000h	; 6739  .........8......
	defb 000h,000h,000h,001h,003h,000h,000h,080h,080h,004h,008h,010h,060h,000h,000h,000h	; 6749  ............`...
	defb 002h,001h,001h,001h,001h,002h,00ch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6759  ................
	defb 000h,086h,082h,002h,004h,004h,004h,008h,008h,008h,010h,010h,020h,040h,000h,000h	; 6769  ............ @..
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,003h	; 6779  ................
	defb 000h,000h,000h,000h,082h,084h,000h,000h,002h,07ch,006h,003h,003h,043h,063h,0e7h	; 6789  .........|...Cc.
	defb 001h,000h,000h,000h,000h,001h,002h,01eh,01ch,000h,000h,000h,000h,000h,007h,007h	; 6799  ................
	defb 0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,010h,030h,0e0h,0c0h	; 67a9  .............0..
	defb 003h,001h,000h,000h,000h,000h,000h,004h,007h,00fh,00fh,01eh,03ch,078h,0d0h,004h	; 67b9  ............<x..
	defb 0ffh,0c7h,0eeh,038h,038h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67c9  ...88...........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,00fh,01fh,01fh,03bh,031h,020h,000h	; 67d9  ............;1 .
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0f0h,0f8h,0f8h,0f8h,008h,000h	; 67e9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,044h,044h	; 67f9  ..............DD
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6809  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,080h,080h,080h,0c0h,080h,000h	; 6819  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6829  ................

; ----------------------------------------------------------------------
; DATOS patrones_del_premio: Veintidos caracteres
;   0x6839..0x68e9  (176 bytes)
DATA_patrones_del_premio:
	defb 000h,000h,000h,000h,000h,000h,001h,003h	; 6839  ........
	defb 000h,000h,000h,000h,040h,0e0h,088h,088h	; 6841  ....@...
	defb 00ah,00ah,00fh,01eh,00ch,00eh,00eh,01eh	; 6849  ........
	defb 000h,000h,000h,000h,001h,003h,007h,003h	; 6851  ........
	defb 000h,000h,000h,001h,045h,07bh,084h,08ch	; 6859  ....E{..
	defb 03ch,078h,070h,060h,000h,000h,000h,000h	; 6861  <xp`....
	defb 000h,000h,000h,001h,003h,003h,007h,004h	; 6869  ........
	defb 0fch,000h,0f8h,0fch,0fch,0bch,09ch,018h	; 6871  ........
	defb 004h,00eh,00eh,01eh,01eh,01ch,010h,000h	; 6879  ........
	defb 000h,038h,03ch,03ch,038h,038h,038h,030h	; 6881  .8<<8880
	defb 000h,000h,000h,000h,001h,003h,000h,000h	; 6889  ........
	defb 070h,070h,060h,0e0h,0c0h,080h,000h,000h	; 6891  pp`.....
	defb 000h,000h,000h,007h,00fh,01fh,01fh,01fh	; 6899  ........
	defb 000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; 68a1  ........
	defb 000h,000h,000h,0e0h,0f0h,0f8h,0f8h,0f8h	; 68a9  ........
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 68b1  ........
	defb 003h,007h,00eh,01ch,018h,0ffh,0c0h,0c0h	; 68b9  ........
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 68c1  ........
	defb 00fh,00fh,00fh,000h,000h,000h,000h,000h	; 68c9  ........
	defb 0ffh,0ffh,0ffh,00fh,007h,000h,000h,000h	; 68d1  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h,000h,000h	; 68d9  ........
	defb 0f8h,0f8h,0f8h,0f0h,0e0h,000h,000h,000h	; 68e1  ........

; ----------------------------------------------------------------------
; DATOS colores_del_premio: Sus colores
;   0x68e9..0x6999  (176 bytes)
DATA_colores_del_premio:
	defb 000h,000h,000h,000h,000h,000h,0b0h,0b0h	; 68e9  ........
	defb 000h,000h,000h,000h,0b0h,0b0h,07ch,07ch	; 68f1  ......||
	defb 0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h	; 68f9  ........
	defb 000h,000h,000h,000h,0d0h,0d0h,0d0h,0d0h	; 6901  ........
	defb 000h,000h,000h,0d0h,0d0h,0d0h,07dh,07dh	; 6909  ......}}
	defb 0b0h,0b0h,0b0h,0b0h,000h,000h,000h,000h	; 6911  ........
	defb 000h,000h,000h,070h,070h,070h,070h,0b0h	; 6919  ...pppp.
	defb 070h,000h,070h,070h,070h,070h,070h,070h	; 6921  p.pppppp
	defb 0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,000h	; 6929  ........
	defb 000h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h	; 6931  ........
	defb 000h,000h,000h,000h,0b0h,0b0h,000h,000h	; 6939  ........
	defb 0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,000h,000h	; 6941  ........
	defb 007h,007h,007h,017h,017h,017h,017h,017h	; 6949  ........
	defb 007h,007h,007h,011h,011h,011h,011h,011h	; 6951  ........
	defb 007h,007h,007h,017h,017h,017h,017h,017h	; 6959  ........
	defb 017h,017h,017h,017h,017h,017h,017h,017h	; 6961  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,011h,0f1h,0f1h	; 6969  ........
	defb 017h,017h,017h,017h,017h,017h,017h,017h	; 6971  ........
	defb 017h,017h,017h,007h,007h,007h,007h,007h	; 6979  ........
	defb 011h,011h,011h,017h,017h,007h,007h,007h	; 6981  ........
	defb 011h,011h,011h,011h,011h,007h,007h,007h	; 6989  ........
	defb 017h,017h,017h,017h,017h,007h,007h,007h	; 6991  ........

; ======================================================================
; CODIGO 0x6999..0x6a19  (128 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El descanso: una pulidora escribe el periodo que viene  =====
; ----------------------------------------------------------------------
pulidora:		; Cruza la pantalla dejando las letras a su paso y vuelve borrandolas
	call apaga_todo		;6999   ; registro 1 = 82
	ld hl,0b2c4h		;699c   ; sus dibujos ocupan el sitio de los jugadores
	ld de,01800h		;699f   ; sprites
	ld bc,001a0h		;69a2
	di			;69a5   ; que la interrupcion no toque la VRAM a la vez
	call a_vram		;69a6
	ld a,002h		;69a9   ; la pista y el marcador
	call pantalla		;69ab
	ei			;69ae   ; ya puede
	ld ix,0e160h		;69af   ; usa la ficha y los sprites de un jugador
	ld iy,0e188h		;69b3   ; los sprites del segundo
	call fuera_fichas		;69b7   ; las fichas a cero, los sprites fuera y los porteros sin sitio
	ld hl,00602h		;69ba   ; seis pasos, y a la vuelta el texto 2: borra las letras...
	ld a,(0e00ch)		;69bd   ; los goles del 1
	ld c,a			;69c0
	ld a,(0e00dh)		;69c1   ; los goles del 2
	ld b,a			;69c4
	sub c			;69c5   ; la diferencia de goles
	jr nc,diferencia		;69c6
	ld a,c			;69c8
	sub b			;69c9
diferencia:		; Diez o mas?
	daa			;69ca   ; en decimal
	cp 00ah		;69cb
	jr c,prepara_pulidora		;69cd
	ld hl,00903h		;69cf   ; ...o nueve y el texto 3, si alguien gana de diez: se deja la R y tiene que volver por ella
prepara_pulidora:		; Lo coloca
	ld (0e028h),hl		;69d2   ; el texto que escribe al volver
	ld (ix+00eh),040h		;69d5   ; hacia donde mira, y que paso
	ld a,001h		;69d9   ; un punto por cuadro
	ld (ix+004h),a		;69db   ; los puntos por cuadro
	ld (ix+001h),a		;69de   ; los puntos por cuadro
	ld a,008h		;69e1
	ld (ix+007h),a		;69e3   ; hacia la derecha
	ld (ix+006h),a		;69e6   ; hacia donde mira
	ld a,001h		;69e9
	ld (ix+00bh),a		;69eb   ; el ultimo dibujo
	ld (ix+00ch),a		;69ee   ; que sprites tiene
	ld (ix+00dh),002h		;69f1   ; el juego de dibujos de la pulidora
	ld a,080h		;69f5
	ld (ix+008h),a		;69f7   ; animandose
	ld (ix+010h),a		;69fa   ; en pantalla
	call pon_dibujo		;69fd   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira
	call enciende		;6a00   ; registro 1 = E2
paso_de_la_pulidora:		; Cada paso, su rutina
	ld a,(ix+00eh)		;6a03   ; su estado
	and 00fh		;6a06
	add a,a			;6a08   ; por 2
	ld hl,06a19h		;6a09   ; Nueve pasos
	ld e,a			;6a0c
	ld d,000h		;6a0d
	add hl,de			;6a0f
	ld a,(hl)			;6a10
	inc hl			;6a11
	ld h,(hl)			;6a12
	ld l,a			;6a13
	ld de,06a2bh		;6a14
	push de			;6a17   ; la vuelta, en la pila
	jp (hl)			;6a18   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS pasos_de_la_pulidora: Nueve pasos: entra, cruza, asoma, se va...
;   0x6a19..0x6a2b  (18 bytes)
DATA_pasos_de_la_pulidora:
	defw 06b37h,06a5ch,06b5dh,06b7dh,06a5ch,06b9bh,06b37h,06a5ch,06b5dh	; 6a19

; ======================================================================
; CODIGO 0x6a2b..0x6a9c  (113 bytes)
; ======================================================================


vuelta_del_paso:		; El paso siguiente
	ld a,(ix+00eh)		;6a2b   ; su estado
	and 00fh		;6a2e
	inc a			;6a30
	ld b,a			;6a31
	ld a,(0e029h)		;6a32   ; el paso que sigue
	cp b			;6a35
	jr z,acaba_pulidora		;6a36   ; era el ultimo?
	ld (ix+00eh),b		;6a38   ; su estado
	call cambia_de_lado		;6a3b   ; el paso nuevo y hacia donde mira
	jr $-59		;6a3e   ; a por el
acaba_pulidora:		; Una pausa y la pista otra vez
	call pausa_larga		;6a40   ; dos veces 65.535 vueltas
	call volumenes_a_cero		;6a43
	di			;6a46   ; que la interrupcion no toque la VRAM a la vez
	call apaga_todo		;6a47   ; registro 1 = 82
	call fuera_fichas		;6a4a   ; las fichas a cero, los sprites fuera y los porteros sin sitio
	ld hl,0a3c3h		;6a4d   ; otra vez los dibujos de los jugadores
	ld de,01800h		;6a50   ; sprites
	ld bc,001a0h		;6a53
	di			;6a56   ; que la interrupcion no toque la VRAM a la vez
	call despliega		;6a57
	ei			;6a5a   ; ya puede
	ret			;6a5b
cruza:		; Va escribiendo por donde pasa
	call anima_ficha		;6a5c   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;6a5f   ; suma la velocidad a la posicion, con fraccion
	ld a,(0e013h)		;6a62   ; el periodo, de 0 a 2
	and 001h		;6a65   ; a la ida escribe el periodo
	ld d,a			;6a67
	ld a,(ix+00eh)		;6a68   ; su estado
	and 00fh		;6a6b
	ld b,a			;6a6d
	dec a			;6a6e
	jr z,cruza_vuelta		;6a6f   ; el primer cruce
	ld d,002h		;6a71
	ld a,b			;6a73   ; en el 7 vuelve a por la R: el texto 2
	cp 007h		;6a74
	jr z,cruza_vuelta		;6a76
	ld a,(0e028h)		;6a78   ; y si no, segun la diferencia de goles
	ld d,a			;6a7b
cruza_vuelta:		; Un cuadro
	call escribe_letra		;6a7c
	ld a,001h		;6a7f
	ld (0e030h),a		;6a81   ; la cuenta de cuadros
	call espera		;6a84   ; pide el cuadro y espera a que lo sirvan
	ld a,(ix+00eh)		;6a87   ; su estado
	and 0e0h		;6a8a
	ld b,(iy+005h)		;6a8c   ; su X
	ld a,000h		;6a8f
	jr nz,ha_cruzado		;6a91
	ld b,(iy+009h)		;6a93   ; su X
	ld a,0f0h		;6a96
ha_cruzado:		; Hasta el otro borde
	cp b			;6a98   ; hasta el otro borde
	jr nz,cruza		;6a99
	ret			;6a9b

; ----------------------------------------------------------------------
; DATOS resto_pasos: FF FF FF FF 02 FF FF 02 FF: nueve bytes, uno por paso,
;   que no lee nadie
;   0x6a9c..0x6aa5  (9 bytes)
DATA_resto_pasos:
	defb 0ffh,0ffh,0ffh,0ffh,002h,0ffh,0ffh,002h,0ffh	; 6a9c  .........

; ======================================================================
; CODIGO 0x6aa5..0x6ad3  (46 bytes)
; ======================================================================


escribe_letra:		; D: que texto; el caracter que toca en la columna de la pulidora
	ld a,(iy+001h)		;6aa5   ; su X
	cp 058h		;6aa8   ; de la columna 11...
	ret c			;6aaa
	cp 0a8h		;6aab   ; ...a la 20
	ret nc			;6aad
	sub 058h		;6aae
	rrca			;6ab0   ; entre 8
	rrca			;6ab1
	rrca			;6ab2
	and 01fh		;6ab3   ; diez letras
	ld c,a			;6ab5
	ld b,000h		;6ab6
	ld a,d			;6ab8
	and 003h		;6ab9   ; diez por texto
	add a,a			;6abb   ; por 2
	ld d,a			;6abc
	add a,a			;6abd   ; por 4
	add a,a			;6abe
	add a,d			;6abf   ; por diez
	ld l,a			;6ac0
	ld h,000h		;6ac1
	add hl,bc			;6ac3
	ld de,06ad3h		;6ac4   ; "2ND PERIOD", "3RD PERIOD", el hielo que habia debajo
	add hl,de			;6ac7
	ld a,(hl)			;6ac8   ; fila 12, desde la columna 11
	ld hl,0398bh		;6ac9   ; fila 12, columna 11
	add hl,bc			;6acc
	di			;6acd   ; que la interrupcion no toque la VRAM a la vez
	call un_caracter		;6ace
	ei			;6ad1   ; ya puede
	ret			;6ad2

; ----------------------------------------------------------------------
; DATOS textos_de_la_pulidora: "2ND PERIOD", "3RD PERIOD", el hielo que habia
;   debajo (con el que borra las letras) y el mismo hielo con la R de PERIOD,
;   que se deja sin borrar
;   0x6ad3..0x6afb  (40 bytes)
DATA_textos_de_la_pulidora:
	defb 032h,04eh,044h,020h,050h,045h,052h,049h,04fh,044h	; 6ad3  2ND PERIOD
	defb 033h,052h,044h,020h,050h,045h,052h,049h,04fh,044h	; 6add  3RD PERIOD
	defb 0b0h,00dh,0b0h,0b0h,06eh,06fh,0b0h,0b0h,07bh,0b0h	; 6ae7  ....no..{.
	defb 0b0h,00dh,0b0h,0b0h,06eh,06fh,052h,0b0h,07bh,0b0h	; 6af1  ....noR.{.

; ======================================================================
; CODIGO 0x6afb..0x6b2e  (51 bytes)
; ======================================================================


cambia_de_lado:		; El paso nuevo y hacia donde mira
	ld a,(ix+00eh)		;6afb   ; su estado
	and 00fh		;6afe
	ld hl,06b2eh		;6b00   ; Bits 5 a 7 de cada paso
	ld e,a			;6b03
	ld d,000h		;6b04
	add hl,de			;6b06   ; las marcas de ese paso
	or (hl)			;6b07
	ld (ix+00eh),a		;6b08   ; su estado
	ld b,a			;6b0b
	and 00fh		;6b0c
	cp 003h		;6b0e   ; en el 3 y el 6 se da la vuelta
	jr z,da_media_vuelta		;6b10
	cp 006h		;6b12
	ret nz			;6b14
da_media_vuelta:		; El rumbo y el dibujo
	ld a,b			;6b15
	xor 020h		;6b16
	ld (ix+00eh),a		;6b18   ; su estado
	ld a,(ix+007h)		;6b1b   ; su rumbo
	xor 00ch		;6b1e   ; izquierda por derecha
	ld (ix+007h),a		;6b20   ; su rumbo
	ld a,(ix+008h)		;6b23   ; su animacion
	xor 008h		;6b26
	ld (ix+008h),a		;6b28   ; su animacion
	jp pon_dibujo		;6b2b   ; el dibujo que toca, segun el juego, la animacion y hacia donde mira

; ----------------------------------------------------------------------
; DATOS marcas_del_paso: Bits 5 a 7 de cada paso
;   0x6b2e..0x6b37  (9 bytes)
DATA_marcas_del_paso:
	defb 040h,000h,0c0h,060h,020h,0e0h,040h,000h,0e0h	; 6b2e  @..` .@..

; ======================================================================
; CODIGO 0x6b37..0x6be3  (172 bytes)
; ======================================================================


paso_entra:		; La musica; sale de detras de las tapas por la derecha
	ld a,084h		;6b37   ; la musica del descanso
	ld (0e280h),a		;6b39   ; el sonido pedido
	call pose_entrada		;6b3c   ; dos tapas a la derecha y la pulidora detras
	ld b,020h		;6b3f
entra_cuadro:		; Un cuadro
	push bc			;6b41
	call anima_ficha		;6b42   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;6b45   ; suma la velocidad a la posicion, con fraccion
	ld a,001h		;6b48
	ld (0e030h),a		;6b4a   ; la cuenta de cuadros
	call espera		;6b4d   ; pide el cuadro y espera a que lo sirvan
	pop bc			;6b50
	push bc			;6b51
	ld a,b			;6b52
	cp 011h		;6b53   ; a la mitad cambia
	call z,pose_a		;6b55   ; una tapa a la derecha
	pop bc			;6b58
	djnz entra_cuadro		;6b59
	jr pose_b		;6b5b
paso_se_asoma:		; Se mete detras de las tapas de la izquierda
	call pose_c		;6b5d   ; una tapa a la izquierda
	ld b,020h		;6b60
asoma_cuadro:		; Un cuadro
	push bc			;6b62
	call anima_ficha		;6b63   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;6b66   ; suma la velocidad a la posicion, con fraccion
	ld a,001h		;6b69
	ld (0e030h),a		;6b6b   ; la cuenta de cuadros
	call espera		;6b6e   ; pide el cuadro y espera a que lo sirvan
	pop bc			;6b71
	push bc			;6b72
	ld a,b			;6b73
	cp 011h		;6b74   ; a la mitad cambia
	call z,pose_d		;6b76   ; dos tapas a la izquierda
	pop bc			;6b79
	djnz asoma_cuadro		;6b7a
	ret			;6b7c
paso_se_va:		; Vuelve a salir por la izquierda
	ld b,020h		;6b7d
va_cuadro:		; Un cuadro
	push bc			;6b7f
	call anima_ficha		;6b80   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;6b83   ; suma la velocidad a la posicion, con fraccion
	ld a,001h		;6b86
	ld (0e030h),a		;6b88   ; la cuenta de cuadros
	call espera		;6b8b   ; pide el cuadro y espera a que lo sirvan
	pop bc			;6b8e
	push bc			;6b8f
	ld a,b			;6b90
	cp 011h		;6b91   ; a la mitad cambia
	call z,pose_c		;6b93   ; una tapa a la izquierda
	pop bc			;6b96
	djnz va_cuadro		;6b97
	jr pose_b		;6b99
paso_vuelve:		; Se mete detras de las de la derecha
	call pose_a		;6b9b   ; una tapa a la derecha
	ld b,020h		;6b9e
vuelve_cuadro:		; Un cuadro
	push bc			;6ba0
	call anima_ficha		;6ba1   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;6ba4   ; suma la velocidad a la posicion, con fraccion
	ld a,001h		;6ba7
	ld (0e030h),a		;6ba9   ; la cuenta de cuadros
	call espera		;6bac   ; pide el cuadro y espera a que lo sirvan
	pop bc			;6baf
	push bc			;6bb0
	ld a,b			;6bb1
	cp 011h		;6bb2   ; a la mitad cambia
	call z,pose_e		;6bb4   ; dos tapas a la derecha
	pop bc			;6bb7
	djnz vuelve_cuadro		;6bb8
	ret			;6bba
pose_c:		; Una tapa a la izquierda
	ld hl,06c07h		;6bbb
	jr dos_sprites		;6bbe
pose_d:		; Dos tapas a la izquierda
	ld hl,06c0fh		;6bc0
	jr dos_sprites		;6bc3
pose_entrada:		; Dos tapas a la derecha y la pulidora detras
	ld hl,06be3h		;6bc5   ; Sprites ya colocados
	ld bc,00014h		;6bc8
	jr copia_sprites		;6bcb
pose_b:		; Sin tapas
	ld hl,06bffh		;6bcd
	jr dos_sprites		;6bd0
pose_a:		; Una tapa a la derecha
	ld hl,06bf7h		;6bd2
	jr dos_sprites		;6bd5
pose_e:		; Dos tapas a la derecha
	ld hl,06be3h		;6bd7   ; Sprites ya colocados
dos_sprites:		; Ocho bytes
	ld bc,00008h		;6bda
copia_sprites:		; A los sprites
	ld de,0e180h		;6bdd   ; los sprites del primero
	ldir		;6be0   ; los copia
	ret			;6be2

; ----------------------------------------------------------------------
; DATOS poses_de_la_pulidora: Sprites ya colocados: Y, X, dibujo y color. El
;   dibujo 30, del color del hielo, tapa a la pulidora y lo va descubriendo
;   0x6be3..0x6c17  (52 bytes)
DATA_poses_de_la_pulidora:
	defb 05ch,0e0h,030h,007h	; 6be3
	defb 05ch,0f0h,030h,007h	; 6be7
	defb 05ch,0e8h,000h,00bh	; 6beb
	defb 05ch,0e0h,004h,001h	; 6bef
	defb 05ch,0f0h,008h,001h	; 6bf3
	defb 05ch,0f0h,030h,007h	; 6bf7
	defb 0f0h,0f0h,0f0h,0f0h	; 6bfb
	defb 0f0h,0f0h,0f0h,0f0h	; 6bff
	defb 0f0h,0f0h,0f0h,0f0h	; 6c03
	defb 05ch,000h,030h,007h	; 6c07
	defb 0f0h,0f0h,0f0h,0f0h	; 6c0b
	defb 05ch,000h,030h,007h	; 6c0f
	defb 05ch,010h,030h,007h	; 6c13

; ======================================================================
; CODIGO 0x6c17..0x6d5d  (326 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  A quien se lleva, a quien se pasa y a donde se apunta  =====
; ----------------------------------------------------------------------
marcas_de_mando:		; Las flechas de los llevados, la del pase y la de la porteria
	call elige_llevados		;6c17   ; quien se lleva en cada equipo, y la marca de a quien iria el pase
	call apunta_llevados		;6c1a   ; se apuntan
	call manda_la_mira		;6c1d   ; arriba y abajo tambien mueven la mira
	call mira_de_porteria		;6c20   ; la mira en la porteria
	ret			;6c23
el_mas_cerca:		; De los tres de un equipo, el mas cercano al disco: E027; E026, su distancia
	ld a,0ffh		;6c24   ; todavia ninguno
	ld (0e026h),a		;6c26   ; la distancia menor
	ld a,002h		;6c29
	ld (0e027h),a		;6c2b   ; de quien es
	ld b,000h		;6c2e
distancia_de_uno:		; Uno
	bit 7,(ix+010h)		;6c30   ; fuera de la vista: no
	jr z,otro_cercano		;6c34
	bit 7,(ix+00eh)		;6c36   ; el que lleva el disco tampoco
	jr nz,otro_cercano		;6c3a
	ld a,(0e026h)		;6c3c   ; la distancia menor
	cp 0ffh		;6c3f   ; el primero que vale se queda aunque este lejos
	jr nz,alto_al_disco		;6c41
	dec a			;6c43
	ld (0e026h),a		;6c44   ; la distancia menor
	ld a,b			;6c47
	ld (0e027h),a		;6c48   ; de quien es
alto_al_disco:		; De alto
	ld a,(0e1cch)		;6c4b   ; la Y del disco
	sub (iy+000h)		;6c4e   ; la Y del cuerpo
	jr nc,lado_al_disco		;6c51
	neg		;6c53   ; la distancia, siempre positiva
lado_al_disco:		; Ocho puntos por paso
	rlca			;6c55   ; a mas de 127, no
	jr c,otro_cercano		;6c56
	and 0f0h		;6c58   ; la fila de la tabla de distancias
	ld d,a			;6c5a
	ld a,(0e1cdh)		;6c5b   ; la X del disco
	sub (iy+001h)		;6c5e   ; su X
	jr nc,busca_distancia		;6c61
	neg		;6c63   ; la distancia, siempre positiva
busca_distancia:		; Y de lado, la columna
	srl a		;6c65   ; entre 8
	srl a		;6c67
	srl a		;6c69
	cp 010h		;6c6b   ; a mas de 127, no
	jr nc,otro_cercano		;6c6d
	and 00fh		;6c6f
	or d			;6c71
	ld e,a			;6c72
	ld d,000h		;6c73
	ld hl,06fabh		;6c75   ; La distancia
	add hl,de			;6c78
	ld c,(hl)			;6c79
	ld a,(0e026h)		;6c7a   ; la distancia menor
	sub c			;6c7d   ; mas lejos que el que ya hay
	jr c,otro_cercano		;6c7e
	ld a,c			;6c80
	ld (0e026h),a		;6c81   ; la distancia menor
	ld a,b			;6c84
	ld (0e027h),a		;6c85   ; de quien es
	jr otro_cercano		;6c88
otro_cercano:		; El siguiente
	ld de,00020h		;6c8a   ; la ficha siguiente
	add ix,de		;6c8d
	ld de,00008h		;6c8f   ; sus sprites
	add iy,de		;6c92
	inc b			;6c94
	ld a,003h		;6c95
	cp b			;6c97
	jr nz,distancia_de_uno		;6c98
	ret			;6c9a
elige_llevados:		; Con el disco suelto, el mas cercano de cada equipo; si no, el que lo lleva y el mas cercano del otro
	ld a,(0e03bh)		;6c9b   ; de quien es el disco
	bit 0,a		;6c9e   ; lo lleva alguien?
	jr nz,alguien_lo_lleva		;6ca0
	call llevado_uno		;6ca2   ; el del equipo 1
	call llevado_dos		;6ca5   ; el del 2
	jp sin_marca_de_pase		;6ca8   ; y sin marca de pase
alguien_lo_lleva:		; De quien es
	bit 1,a		;6cab
	jr nz,lo_lleva_el_dos_marca		;6cad
	ld a,(0e156h)		;6caf   ; quien lleva el disco
	call marca_llevado_uno		;6cb2   ; el que lo lleva, marcado
	ld ix,0e080h		;6cb5   ; los companeros
	ld iy,0e180h		;6cb9   ; los sprites del primero
	call busca_companero		;6cbd   ; el del pase
	jp llevado_dos		;6cc0   ; y el rival mas cercano
lo_lleva_el_dos_marca:		; Lo mismo con los equipos cambiados
	ld a,(0e156h)		;6cc3   ; quien lleva el disco
	call marca_llevado_dos		;6cc6   ; una flecha azul
	ld ix,0e0e0h		;6cc9   ; la ficha del primero del 2
	ld iy,0e198h		;6ccd   ; los sprites del primero del 2
	call busca_companero		;6cd1   ; el pase va al primero que este en el cuadrante al que mira el que lleva el disco
	jp llevado_uno		;6cd4
llevado_uno:		; Equipo 1
	ld ix,0e080h		;6cd7   ; la ficha del primer jugador
	ld iy,0e180h		;6cdb   ; los sprites del primero
	call el_mas_cerca		;6cdf   ; de los tres de un equipo, el mas cercano al disco
	ld a,(0e026h)		;6ce2   ; la distancia menor
	xor 0ffh		;6ce5   ; FF: ninguno a la vista
	jp z,sin_flecha_uno		;6ce7
	ld a,(0e027h)		;6cea   ; de quien es
	ld (0e028h),a		;6ced   ; el mas cercano del 1
	jp marca_llevado_uno		;6cf0
llevado_dos:		; Equipo 2
	ld ix,0e0e0h		;6cf3   ; la ficha del primero del 2
	ld iy,0e198h		;6cf7   ; los sprites del primero del 2
	call el_mas_cerca		;6cfb   ; de los tres de un equipo, el mas cercano al disco
	ld a,(0e026h)		;6cfe   ; la distancia menor
	xor 0ffh		;6d01   ; FF: ninguno a la vista
	jp z,sin_flecha_dos		;6d03
	ld a,(0e027h)		;6d06   ; de quien es
	add a,003h		;6d09   ; los suyos son del 3 al 5
	jp marca_llevado_dos		;6d0b   ; una flecha azul
sin_marca_de_pase:		; Fuera de la pantalla
	ld hl,0e1d8h		;6d0e   ; la flecha del pase
	jr borra_sprite		;6d11
sin_flecha_uno:		; Fuera
	ld hl,0e1d0h		;6d13   ; la flecha del 1
	jr borra_sprite		;6d16
sin_flecha_dos:		; Fuera
	ld hl,0e1d4h		;6d18   ; la flecha del 2
borra_sprite:		; Los cuatro bytes a F0
	ld a,0f0h		;6d1b
	ld b,004h		;6d1d   ; 4 veces
borra_sprite_byte:		; Uno
	ld (hl),a			;6d1f
	inc hl			;6d20
	djnz borra_sprite_byte		;6d21
	ret			;6d23
busca_companero:		; El pase va al primero que este en el cuadrante al que mira el que lleva el disco
	push ix		;6d24   ; la ficha de ahora, a salvo
	ld a,(0e156h)		;6d26   ; quien lleva el disco
	ld c,a			;6d29
	ld l,a			;6d2a
	ld h,000h		;6d2b
	add hl,hl			;6d2d   ; 32 bytes por ficha
	add hl,hl			;6d2e
	add hl,hl			;6d2f
	add hl,hl			;6d30
	add hl,hl			;6d31
	ex de,hl			;6d32
	ld ix,0e080h		;6d33   ; la ficha del primer jugador
	add ix,de		;6d37
	ld a,(0e03bh)		;6d39   ; de quien es el disco
	bit 1,a		;6d3c   ; el equipo 2?
	jr z,busca_segun_mira		;6d3e
	ld a,c			;6d40
	sub 003h		;6d41   ; de 0 a 2
	ld c,a			;6d43
busca_segun_mira:		; Hacia donde mira
	ld a,(ix+006h)		;6d44   ; hacia donde mira
	ld h,(ix+01bh)		;6d47   ; y donde esta
	ld l,(ix+01ch)		;6d4a   ; su fila en la pista
	pop ix		;6d4d
	push hl			;6d4f
	ld l,a			;6d50
	ld h,000h		;6d51
	add hl,hl			;6d53   ; por 2
	ld de,06d5dh		;6d54   ; Una rutina por mirada
	add hl,de			;6d57
	ld a,(hl)			;6d58
	inc hl			;6d59
	ld h,(hl)			;6d5a
	ld l,a			;6d5b
	jp (hl)			;6d5c   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS cuadrantes: Una rutina por mirada; las que no son diagonales van a la
;   primera
;   0x6d5d..0x6d7d  (32 bytes)
DATA_cuadrantes:
	defw 06d7dh,06d7dh,06d7dh,06d7dh,06d7dh,06d7dh,06dach,06d7dh	; 6d5d
	defw 06d7dh,06ddbh,06e09h,06d7dh,06d7dh,06d7dh,06d7dh,06d7dh	; 6d6d

; ======================================================================
; CODIGO 0x6d7d..0x6f9b  (542 bytes)
; ======================================================================


arriba_izquierda:		; Companeros arriba a la izquierda
	pop hl			;6d7d
	ld b,000h		;6d7e
ai_uno:		; Uno
	bit 7,(ix+010h)		;6d80   ; en pantalla?
	jr z,ai_otro		;6d84
	ld a,c			;6d86
	cp b			;6d87   ; el mismo no
	jr z,ai_otro		;6d88
	ld a,(ix+01bh)		;6d8a   ; su columna en la pista
	dec a			;6d8d   ; mas a la izquierda, o en su columna
	cp h			;6d8e
	jr nc,ai_otro		;6d8f
	ld a,(ix+01ch)		;6d91   ; su fila en la pista
	dec a			;6d94   ; y mas arriba, o en su fila
	cp l			;6d95
	jp c,marca_companero		;6d96   ; encontrado
ai_otro:		; El siguiente
	ld de,00020h		;6d99   ; la ficha siguiente
	add ix,de		;6d9c
	ld de,00008h		;6d9e   ; sus sprites
	add iy,de		;6da1
	inc b			;6da3
	ld a,003h		;6da4
	cp b			;6da6
	jr nz,ai_uno		;6da7
	jp sin_marca_de_pase		;6da9   ; fuera de la pantalla
abajo_izquierda:		; Abajo a la izquierda
	pop hl			;6dac
	ld b,000h		;6dad
bi_uno:		; Uno
	bit 7,(ix+010h)		;6daf   ; en pantalla?
	jr z,ai_otro		;6db3
	ld a,c			;6db5
	cp b			;6db6
	jr z,bi_otro		;6db7
	ld a,(ix+01bh)		;6db9   ; su columna en la pista
	dec a			;6dbc
	cp h			;6dbd
	jr nc,bi_otro		;6dbe
	ld a,(ix+01ch)		;6dc0   ; su fila en la pista
	inc a			;6dc3
	cp l			;6dc4
	jp nc,marca_companero		;6dc5   ; encontrado
bi_otro:		; El siguiente
	ld de,00020h		;6dc8   ; la ficha siguiente
	add ix,de		;6dcb
	ld de,00008h		;6dcd   ; sus sprites
	add iy,de		;6dd0
	inc b			;6dd2
	ld a,003h		;6dd3
	cp b			;6dd5
	jr nz,bi_uno		;6dd6
	jp sin_marca_de_pase		;6dd8   ; fuera de la pantalla
arriba_derecha:		; Arriba a la derecha
	pop hl			;6ddb
	ld b,000h		;6ddc
ad_uno:		; Uno
	bit 7,(ix+010h)		;6dde   ; en pantalla?
	jr z,ai_otro		;6de2
	ld a,c			;6de4
	cp b			;6de5
	jr z,ad_otro		;6de6
	ld a,(ix+01bh)		;6de8   ; su columna en la pista
	inc a			;6deb
	cp h			;6dec
	jr c,ad_otro		;6ded
	ld a,(ix+01ch)		;6def   ; su fila en la pista
	dec a			;6df2
	cp l			;6df3
	jr c,marca_companero		;6df4
ad_otro:		; El siguiente
	ld de,00020h		;6df6   ; la ficha siguiente
	add ix,de		;6df9
	ld de,00008h		;6dfb   ; sus sprites
	add iy,de		;6dfe
	inc b			;6e00
	ld a,003h		;6e01
	cp b			;6e03
	jr nz,ad_uno		;6e04
	jp sin_marca_de_pase		;6e06   ; fuera de la pantalla
abajo_derecha:		; Abajo a la derecha
	pop hl			;6e09
	ld b,000h		;6e0a
bd_uno:		; Uno
	bit 7,(ix+010h)		;6e0c   ; en pantalla?
	jr z,ai_otro		;6e10
	ld a,c			;6e12
	cp b			;6e13
	jr z,bd_otro		;6e14
	ld a,(ix+01bh)		;6e16   ; su columna en la pista
	inc a			;6e19
	cp h			;6e1a
	jr c,bd_otro		;6e1b
	ld a,(ix+01ch)		;6e1d   ; su fila en la pista
	inc a			;6e20
	cp l			;6e21
	jr nc,marca_companero		;6e22
bd_otro:		; El siguiente
	ld de,00020h		;6e24   ; la ficha siguiente
	add ix,de		;6e27
	ld de,00008h		;6e29   ; sus sprites
	add iy,de		;6e2c
	inc b			;6e2e
	ld a,003h		;6e2f
	cp b			;6e31
	jr nz,bd_uno		;6e32
	jp sin_marca_de_pase		;6e34   ; fuera de la pantalla
marca_companero:		; Encontrado: su flecha
	ld a,b			;6e37
	ld (0e03ah),a		;6e38   ; a quien iria el pase
	ld a,0f0h		;6e3b   ; arriba o abajo del jugador
	bit 1,(ix+006h)		;6e3d   ; mira abajo?
	jr nz,pon_marca_pase		;6e41
	add a,a			;6e43   ; por 2
pon_marca_pase:		; Encima o debajo
	ld hl,0e1d8h		;6e44   ; la flecha del pase
	add a,(iy+000h)		;6e47   ; la Y del cuerpo
	ld (hl),a			;6e4a
	inc hl			;6e4b
	ld a,(iy+001h)		;6e4c   ; su X
	ld (hl),a			;6e4f
	inc hl			;6e50
	ld (hl),074h		;6e51
	inc hl			;6e53   ; el dibujo de la flecha
	ld a,(0e03bh)		;6e54   ; de quien es el disco
	bit 1,a		;6e57   ; el equipo 2?
	jr nz,marca_del_dos		;6e59
	ld (hl),00fh		;6e5b   ; blanca para el equipo 1
	ret			;6e5d
marca_del_dos:		; Amarilla para el 2
	ld (hl),00bh		;6e5e
	ret			;6e60
marca_llevado_uno:		; A: cual. Una flecha roja
	ld ix,0e080h		;6e61   ; la ficha del primer jugador
	call el_llevado		;6e65   ; quita la marca a los tres del equipo y se la pone a este
	ld hl,0e1d0h		;6e68   ; la flecha del 1
	add a,(iy+000h)		;6e6b   ; el cuerpo mas menos 16
	ld (hl),a			;6e6e
	inc hl			;6e6f
	ld a,(iy+001h)		;6e70   ; su X
	ld (hl),a			;6e73
	inc hl			;6e74   ; el dibujo de la flecha
	ld (hl),074h		;6e75
	inc hl			;6e77
	ld (hl),009h		;6e78   ; roja
	ret			;6e7a
marca_llevado_dos:		; Una flecha azul
	ld ix,0e0e0h		;6e7b   ; la ficha del primero del 2
	call el_llevado		;6e7f   ; quita la marca a los tres del equipo y se la pone a este
	ld hl,0e1d4h		;6e82   ; la flecha del 2
	add a,(iy+000h)		;6e85   ; debajo o encima
	ld (hl),a			;6e88
	inc hl			;6e89
	ld a,(iy+001h)		;6e8a   ; su X
	ld (hl),a			;6e8d
	inc hl			;6e8e   ; el dibujo de la flecha
	ld (hl),074h		;6e8f
	inc hl			;6e91
	ld (hl),005h		;6e92   ; azul
	ret			;6e94
el_llevado:		; Quita la marca a los tres del equipo y se la pone a este
	ld b,003h		;6e95   ; 3 veces
quita_marca:		; Uno
	res 6,(ix+00eh)		;6e97   ; no: es el que se lleva
	ld de,00020h		;6e9b   ; la ficha siguiente
	add ix,de		;6e9e
	djnz quita_marca		;6ea0
	ld l,a			;6ea2
	ld h,000h		;6ea3
	add hl,hl			;6ea5   ; por 8
	add hl,hl			;6ea6
	add hl,hl			;6ea7
	ex de,hl			;6ea8
	ld iy,0e180h		;6ea9   ; los sprites del primero
	add iy,de		;6ead
	ex de,hl			;6eaf
	add hl,hl			;6eb0   ; por 4
	add hl,hl			;6eb1
	ex de,hl			;6eb2
	ld ix,0e080h		;6eb3   ; la ficha del primer jugador
	add ix,de		;6eb7
	bit 7,(ix+010h)		;6eb9   ; fuera de la vista: no
	ret z			;6ebd
	set 6,(ix+00eh)		;6ebe   ; si: es el que se lleva
	ld a,0f0h		;6ec2   ; abajo si mira hacia arriba, arriba si mira hacia abajo
	bit 1,(ix+006h)		;6ec4   ; mira abajo?
	ret nz			;6ec8
	add a,a			;6ec9   ; por 2
	ret			;6eca
mira_de_porteria:		; Donde ira el tiro: una marca que sube y baja por la boca
	ld iy,0e1dch		;6ecb   ; la Y de la mira
	ld a,(0e024h)		;6ecf   ; la columna de la camara
	cp 01dh		;6ed2   ; se ve la porteria derecha?
	jr c,mira_izquierda		;6ed4
	sub 015h		;6ed6
	ld c,000h		;6ed8
	ld b,a			;6eda
	ld a,(0e013h)		;6edb   ; el periodo, de 0 a 2
	bit 0,a		;6ede   ; el segundo periodo? van con los campos cambiados
	jr nz,mira_derecha_cambiada		;6ee0
	ld hl,07c05h		;6ee2   ; azul o roja: la del equipo que ataca ahi
	jr pon_mira		;6ee5
mira_derecha_cambiada:		; En el segundo periodo
	ld hl,07c09h		;6ee7
	jr pon_mira		;6eea
mira_izquierda:		; Se ve la izquierda?
	cp 008h		;6eec
	jr nc,sin_mira		;6eee
	ld c,0f0h		;6ef0
	ld b,a			;6ef2
	ld a,(0e013h)		;6ef3   ; el periodo, de 0 a 2
	bit 0,a		;6ef6   ; el segundo periodo? van con los campos cambiados
	jr nz,mira_izquierda_cambiada		;6ef8
	ld hl,08009h		;6efa
	jr pon_mira		;6efd
mira_izquierda_cambiada:		; En el segundo periodo
	ld hl,08005h		;6eff   ; Voz 3 del sonido 85
pon_mira:		; El dibujo y su sitio
	ld (iy+002h),h		;6f02   ; su dibujo
	ld (iy+003h),l		;6f05   ; su color
	ld e,b			;6f08
	ld d,000h		;6f09
	ld hl,06f9bh		;6f0b   ; donde esta la porteria, segun la camara
	add hl,de			;6f0e
	ld a,(hl)			;6f0f
	add a,c			;6f10
	ld (iy+001h),a		;6f11   ; su X
	ld a,(0e018h)		;6f14   ; las teclas del que se mira
	bit 0,a		;6f17   ; arriba?
	jr z,baja_mira		;6f19
	ld a,(0e038h)		;6f1b   ; la altura de la mira
	and a			;6f1e   ; tope de arriba
	jr z,alto_de_mira		;6f1f
	dec a			;6f21
	ld (0e038h),a		;6f22   ; la altura de la mira
	jr alto_de_mira		;6f25
baja_mira:		; Con abajo, baja
	bit 1,a		;6f27
	jr z,alto_de_mira		;6f29
	ld a,(0e038h)		;6f2b   ; la altura de la mira
	cp 058h		;6f2e   ; tope de abajo: 88 puntos de recorrido
	jr nc,alto_de_mira		;6f30
	inc a			;6f32
	ld (0e038h),a		;6f33   ; la altura de la mira
alto_de_mira:		; Segun la camara
	ld a,(0e025h)		;6f36   ; la fila de la camara
	add a,a			;6f39   ; por 8
	add a,a			;6f3a
	add a,a			;6f3b
	ld c,a			;6f3c
	sub 054h		;6f3d
	neg		;6f3f   ; la distancia, siempre positiva
	ld c,a			;6f41
	ld a,(0e038h)		;6f42   ; la altura de la mira
	add a,c			;6f45
	ld (iy+000h),a		;6f46   ; la Y de la marca
	ret			;6f49
sin_mira:		; Fuera de la vista y otra vez al centro
	ld a,02ch		;6f4a   ; la mitad del recorrido
	ld (0e038h),a		;6f4c   ; la altura de la mira
	push iy		;6f4f   ; y sus sprites
	pop hl			;6f51
	ld a,0f0h		;6f52
	ld b,004h		;6f54   ; 4 veces
sin_mira_byte:		; Uno
	ld (hl),a			;6f56
	inc hl			;6f57
	djnz sin_mira_byte		;6f58
	ret			;6f5a
apunta_llevados:		; Quien se lleva en cada equipo
	ld a,(0e041h)		;6f5b   ; los de antes
	ld (0e054h),a		;6f5e   ; a quien se llevaba del 1
	ld a,(0e042h)		;6f61   ; a quien se lleva del 2
	ld (0e055h),a		;6f64   ; a quien se llevaba del 2
	ld a,(0e03bh)		;6f67   ; de quien es el disco
	bit 0,a		;6f6a   ; lo lleva alguien?
	jr z,apunta_suelto		;6f6c
	bit 1,a		;6f6e   ; el equipo 2?
	jr nz,apunta_dos		;6f70
	ld a,(0e156h)		;6f72   ; quien lleva el disco
	ld (0e041h),a		;6f75   ; a quien se lleva del 1
	ld a,(0e027h)		;6f78   ; el mas cercano del 2
	ld (0e042h),a		;6f7b   ; a quien se lleva del 2
	ret			;6f7e
apunta_dos:		; El disco es del 2
	ld a,(0e156h)		;6f7f   ; quien lleva el disco
	sub 003h		;6f82
	ld (0e042h),a		;6f84   ; a quien se lleva del 2
	ld a,(0e028h)		;6f87   ; el mas cercano del 1
	ld (0e041h),a		;6f8a   ; a quien se lleva del 1
	ret			;6f8d
apunta_suelto:		; El disco va suelto
	ld a,(0e027h)		;6f8e   ; el mas cercano del 2
	ld (0e042h),a		;6f91   ; a quien se lleva del 2
	ld a,(0e028h)		;6f94   ; el mas cercano del 1
	ld (0e041h),a		;6f97   ; a quien se lleva del 1
	ret			;6f9a

; ----------------------------------------------------------------------
; DATOS x_de_la_mira: La X de la mira para cada columna de la camara: ocho de
;   la porteria izquierda y ocho de la derecha
;   0x6f9b..0x6fab  (16 bytes)
DATA_x_de_la_mira:
	defb 040h,038h,030h,028h,020h,018h,010h,008h	; 6f9b  @80( ...
	defb 0f8h,0f0h,0e8h,0e0h,0d8h,0d0h,0c8h,0c0h	; 6fa3  ........

; ----------------------------------------------------------------------
; DATOS distancias: La distancia (raiz de la suma de cuadrados, por diez) para
;   16 pasos de alto y 16 de ancho de 8 puntos
;   0x6fab..0x70ab  (256 bytes)
DATA_distancias:
	defb 000h,00ah,014h,01eh,028h,032h,03ch,046h,050h,05ah,064h,06eh,078h,082h,08ch,096h	; 6fab  ....(2<FPZdnx...
	defb 00ah,00fh,016h,020h,029h,033h,03dh,047h,051h,05bh,064h,06eh,078h,082h,08ch,096h	; 6fbb  ... )3=GQ[dnx...
	defb 014h,016h,01ch,024h,02dh,036h,03fh,049h,052h,05ch,066h,070h,07ah,084h,08dh,097h	; 6fcb  ...$-6?IR\fpz...
	defb 01eh,020h,024h,02ah,032h,03ah,043h,04ch,055h,05fh,068h,072h,07ch,085h,08fh,099h	; 6fdb  . $*2:CLU_hr|...
	defb 028h,029h,02dh,032h,039h,040h,048h,050h,059h,062h,06bh,075h,07eh,088h,091h,09bh	; 6feb  ()-29@HPYbku~...
	defb 032h,033h,036h,03ah,040h,046h,04eh,056h,05eh,066h,070h,079h,082h,08bh,094h,09eh	; 6ffb  236:@FNV^fpy....
	defb 03ch,03dh,03fh,045h,048h,04eh,055h,05ch,064h,06ch,075h,07dh,086h,08fh,098h,0a1h	; 700b  <=?EHNU\dlu}....
	defb 046h,047h,049h,04ch,050h,056h,05ch,063h,06ah,072h,07ah,082h,08bh,093h,09ch,0a6h	; 701b  FGILPV\cjrz.....
	defb 050h,051h,052h,055h,059h,05eh,064h,06ah,071h,078h,080h,088h,090h,098h,0a1h,0aah	; 702b  PQRUY^djqx......
	defb 05ah,05bh,05ch,05fh,062h,066h,06ch,072h,078h,07fh,087h,08eh,096h,09eh,0a6h,0afh	; 703b  Z[\_bflrx.......
	defb 064h,064h,066h,068h,06bh,070h,075h,07ah,080h,087h,08dh,095h,09ch,0a4h,0ach,0b4h	; 704b  ddfhkpuz........
	defb 06eh,06eh,070h,072h,075h,079h,07dh,082h,088h,08eh,095h,09ch,0a3h,0aah,0b2h,0bah	; 705b  nnpruy}.........
	defb 078h,078h,07ah,07ch,07eh,082h,086h,08bh,090h,096h,09ch,0a3h,0aah,0b1h,0b8h,0c0h	; 706b  xxz|~...........
	defb 082h,082h,084h,085h,088h,08bh,08fh,093h,098h,09eh,0a4h,0aah,0b1h,0b8h,0bfh,0c6h	; 707b  ................
	defb 08ch,08ch,08dh,08fh,091h,094h,098h,09ch,0a1h,0a6h,0ach,0b2h,0b8h,0bfh,0c5h,0cdh	; 708b  ................
	defb 096h,096h,097h,099h,09bh,09eh,0a1h,0a6h,0aah,0afh,0b4h,0bah,0c0h,0c6h,0cdh,0d4h	; 709b  ................

; ======================================================================
; CODIGO 0x70ab..0x70e9  (62 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El programa: lo que hace cada jugador que no se lleva  =====
; ----------------------------------------------------------------------
decide:		; E018: las teclas de este jugador, vengan del mando o del programa
	ld a,(ix+01eh)		;70ab   ; su orden
	and a			;70ae   ; 0: lo lleva una persona
	jr z,del_mando		;70af
	ld a,(0e030h)		;70b1   ; la cuenta de cuadros
	and 007h		;70b4   ; cada uno decide un cuadro de cada ocho
	ld c,a			;70b6
	ld a,(0e014h)		;70b7   ; que ficha se mira, de 0 a 6
	cp c			;70ba
	jr z,cumple_orden		;70bb   ; le toca
	ld a,(ix+01dh)		;70bd   ; y si no, repite la direccion de la ultima vez
	ld (0e018h),a		;70c0   ; las teclas del que se mira
	ret			;70c3
del_mando:		; Las teclas de verdad, con las del cuadro de antes detras
	ld a,(0e014h)		;70c4   ; que ficha se mira, de 0 a 6
	cp 003h		;70c7   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,del_mando_dos		;70c9
	ld hl,(0e016h)		;70cb   ; el mando del 1
	ld (0e018h),hl		;70ce   ; las teclas del que se mira
	ret			;70d1
del_mando_dos:		; Las del equipo 2
	ld hl,(0e01ah)		;70d2   ; el mando del 2
	ld (0e018h),hl		;70d5   ; las teclas del que se mira
	ret			;70d8
cumple_orden:		; Lo que manda su orden
	ld a,(ix+01eh)		;70d9   ; su orden
	ld l,a			;70dc
	ld h,000h		;70dd
	add hl,hl			;70df   ; por 2
	ld de,070e9h		;70e0   ; 48 ordenes
	add hl,de			;70e3
	ld a,(hl)			;70e4
	inc hl			;70e5
	ld h,(hl)			;70e6
	ld l,a			;70e7
	jp (hl)			;70e8   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS ordenes: 48 ordenes: 1 a 8, con el disco; 9 a F, sin repartir a nadie;
;   10 a 27, a un sitio cerca del que se lleva; 28 a 2F, por el disco
;   0x70e9..0x7149  (96 bytes)
DATA_ordenes:
	defw 07149h,0714ah,07159h,07168h,07177h,07186h,07198h,071a7h	; 70e9
	defw 071b9h,071cbh,071dah,071dah,071b9h,071cbh,071dah,071dah	; 70f9
	defw 071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h	; 7109
	defw 071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h	; 7119
	defw 071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h,071e9h	; 7129
	defw 0722ch,07236h,0722ch,07236h,0722ch,07236h,0722ch,07236h	; 7139

; ======================================================================
; CODIGO 0x7149..0x723f  (246 bytes)
; ======================================================================


orden_00:		; Nada
	ret			;7149

; ----------------------------------------------------------------------
; -----  Con el disco  -----
; ----------------------------------------------------------------------
orden_01:		; Avanza, de vez en cuando suelta el disco, tira de cerca y no se pega a la valla
	call suelta_a_ratos		;714a   ; uno de cada ocho turnos
	call tira_de_cerca		;714d   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call huye_de_la_valla		;7150   ; junto a un borde, aprieta al reves
	call avanza		;7153   ; hacia la porteria contraria
	jp pase_prohibido		;7156
orden_02:		; Lo mismo, pero en el fondo pasa siempre y da la vuelta
	call aprieta_pase		;7159
	call tira_de_cerca		;715c   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call vuelve_del_fondo		;715f   ; pasado el fondo, da la vuelta
	call avanza		;7162   ; hacia la porteria contraria
	jp pase_prohibido		;7165
orden_03:		; Un cuadro de cada dos tira
	call tira_a_medias		;7168   ; una vez de cada dos
	call tira_de_cerca		;716b   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call huye_de_la_valla		;716e   ; junto a un borde, aprieta al reves
	call avanza		;7171   ; hacia la porteria contraria
	jp pase_prohibido		;7174
orden_04:		; Un cuadro de cada dos pasa
	call pasa_a_medias		;7177   ; una vez de cada dos
	call tira_de_cerca		;717a   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call pasa_en_el_fondo		;717d   ; pasada la porteria contraria, pasa
	call avanza		;7180   ; hacia la porteria contraria
	jp pase_prohibido		;7183
orden_05:		; Se aparta de los rivales que tiene en su fila
	call esquiva		;7186   ; si un rival esta en su misma fila
	call pasa_en_el_fondo		;7189   ; pasada la porteria contraria, pasa
	call huye_de_la_valla		;718c   ; junto a un borde, aprieta al reves
	call tira_de_cerca		;718f   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call avanza		;7192   ; hacia la porteria contraria
	jp pase_prohibido		;7195
orden_06:		; Se aparta de los rivales despues de decidir el tiro
	call pasa_en_el_fondo		;7198   ; pasada la porteria contraria, pasa
	call tira_de_cerca		;719b   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call esquiva		;719e   ; si un rival esta en su misma fila
	call avanza		;71a1   ; hacia la porteria contraria
	jp pase_prohibido		;71a4
orden_07:		; Avanza, pasa en el fondo y no se pega a la valla
	call suelta_a_ratos		;71a7   ; uno de cada ocho turnos
	call tira_de_cerca		;71aa   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call pasa_en_el_fondo		;71ad   ; pasada la porteria contraria, pasa
	call huye_de_la_valla		;71b0   ; junto a un borde, aprieta al reves
	call avanza		;71b3   ; hacia la porteria contraria
	jp pase_prohibido		;71b6
orden_08:		; Pasa un cuadro de cada dos y pasa en el fondo
	call pasa_a_medias		;71b9   ; una vez de cada dos
	call tira_de_cerca		;71bc   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call pasa_en_el_fondo		;71bf   ; pasada la porteria contraria, pasa
	call huye_de_la_valla		;71c2   ; junto a un borde, aprieta al reves
	call avanza		;71c5   ; hacia la porteria contraria
	jp pase_prohibido		;71c8
orden_09:		; No la reparte ninguna tabla
	call avanza		;71cb   ; hacia la porteria contraria
	call suelta_a_ratos		;71ce   ; uno de cada ocho turnos
	call tira_de_cerca		;71d1   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call huye_de_la_valla		;71d4   ; junto a un borde, aprieta al reves
	jp pase_prohibido		;71d7
orden_0A:		; No la reparte ninguna tabla
	call avanza		;71da   ; hacia la porteria contraria
	call suelta_a_ratos		;71dd   ; uno de cada ocho turnos
	call tira_de_cerca		;71e0   ; tres veces de cada cuatro, si ya esta en su zona de tiro
	call huye_de_la_valla		;71e3   ; junto a un borde, aprieta al reves
	jp pase_prohibido		;71e6

; ----------------------------------------------------------------------
; -----  Sin el disco  -----
; ----------------------------------------------------------------------
orden_10:		; Un sitio a tantas casillas del que se lleva
	ld de,07240h		;71e9   ; 24 distancias
	ld a,(ix+01eh)		;71ec   ; su orden
	sub 010h		;71ef
	add a,a			;71f1   ; por 2
	ld l,a			;71f2
	ld h,000h		;71f3
	add hl,de			;71f5
	ld a,(hl)			;71f6
	ld (0e027h),a		;71f7   ; la fila a la que ir
	inc hl			;71fa
	ld a,(hl)			;71fb
	ld (0e026h),a		;71fc   ; la columna a la que ir
	ld a,(0e014h)		;71ff   ; el que se lleva de su equipo
	cp 003h		;7202   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,orden_10_dos		;7204
	ld a,(0e041h)		;7206   ; a quien se lleva del 1
	jr orden_10_sitio		;7209
orden_10_dos:		; Del equipo 2
	ld a,(0e042h)		;720b   ; a quien se lleva del 2
	add a,003h		;720e
orden_10_sitio:		; Su casilla mas la distancia
	ld l,a			;7210
	ld h,000h		;7211
	add hl,hl			;7213   ; por 32
	add hl,hl			;7214   ; 32 bytes por ficha
	add hl,hl			;7215
	add hl,hl			;7216
	add hl,hl			;7217
	ld de,0e09bh		;7218   ; la columna del primero
	add hl,de			;721b
	ld d,(hl)			;721c
	inc hl			;721d
	ld e,(hl)			;721e
	ld hl,0e026h		;721f   ; la columna a la que ir
	ld a,(hl)			;7222
	add a,d			;7223
	ld (hl),a			;7224
	inc hl			;7225
	ld a,(hl)			;7226
	add a,e			;7227
	ld (hl),a			;7228
	jp hacia_la_casilla		;7229   ; E026 y E027
orden_28:		; Va a la casilla del disco
	call tira_a_medias		;722c   ; una vez de cada dos
	call a_por_el_disco		;722f   ; la casilla del disco
	jp para_si_llega		;7232   ; A menos de tres casillas, se para
resto_orden_28:		; Un ret detras de un jp: no llega nadie
	ret			;7235
orden_29:		; Va derecho al disco
	call tira_a_medias		;7236   ; una vez de cada dos
	call derecho_al_disco		;7239   ; las cuatro direcciones, por la posicion en la pantalla
	jp para_si_llega		;723c   ; A menos de tres casillas, se para

; ----------------------------------------------------------------------
; DATOS resto_orden_29: C9: otro ret detras de un jp
;   0x723f..0x7240  (1 bytes)
DATA_resto_orden_29:
	defb 0c9h	; 723f

; ----------------------------------------------------------------------
; DATOS formaciones: 24 distancias (columnas, filas) para las ordenes 10 a 27.
;   Segun haya disco propio o no, el disco este arriba o abajo y el campo que
;   se ataque
;   0x7240..0x7270  (48 bytes)
DATA_formaciones:
	defb 0fdh,0fah,005h,000h	; 7240
	defb 003h,0fah,0fbh,000h	; 7244
	defb 0fdh,0fah,005h,000h	; 7248
	defb 003h,0fah,0fbh,000h	; 724c
	defb 0fdh,002h,005h,000h	; 7250
	defb 003h,002h,0fbh,000h	; 7254
	defb 0fdh,006h,005h,000h	; 7258
	defb 003h,006h,0fbh,000h	; 725c
	defb 0fdh,006h,005h,000h	; 7260
	defb 003h,006h,0fbh,000h	; 7264
	defb 0fdh,0feh,005h,000h	; 7268
	defb 003h,0feh,0fbh,000h	; 726c

; ======================================================================
; CODIGO 0x7270..0x7511  (673 bytes)
; ======================================================================


a_por_el_disco:		; La casilla del disco
	ld hl,(0e15bh)		;7270   ; la columna del disco
	ld (0e026h),hl		;7273   ; la columna a la que ir
	jp hacia_la_casilla		;7276   ; E026 y E027
suelta_a_ratos:		; Uno de cada ocho turnos: boton A
	ld a,(0e030h)		;7279   ; la cuenta de cuadros
	and 038h		;727c
	ret nz			;727e
	jp aprieta_pase		;727f
avanza:		; Hacia la porteria contraria
	ld a,(0e014h)		;7282   ; que ficha se mira, de 0 a 6
	cp 003h		;7285   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,avanza_dos		;7287
	ld a,(0e013h)		;7289   ; el periodo, de 0 a 2
	bit 0,a		;728c   ; el segundo periodo? van con los campos cambiados
	jr nz,a_la_derecha		;728e
	jr a_la_izquierda		;7290
avanza_dos:		; El equipo 2, al reves
	ld a,(0e013h)		;7292   ; el periodo, de 0 a 2
	bit 0,a		;7295   ; el segundo periodo? van con los campos cambiados
	jr z,a_la_derecha		;7297
a_la_izquierda:		; Aprieta izquierda
	ld a,(0e018h)		;7299   ; las teclas del que se mira
	res 3,a		;729c   ; y suelta derecha
	set 2,a		;729e   ; aprieta izquierda
	ld (0e018h),a		;72a0   ; las teclas del que se mira
	ld (ix+01dh),a		;72a3   ; la direccion de la ultima vez
	ret			;72a6
a_la_derecha:		; Aprieta derecha
	ld a,(0e018h)		;72a7   ; las teclas del que se mira
	res 2,a		;72aa   ; y suelta izquierda
	set 3,a		;72ac   ; aprieta derecha
	ld (0e018h),a		;72ae   ; las teclas del que se mira
	ld (ix+01dh),a		;72b1   ; la direccion de la ultima vez
	ret			;72b4
tira_de_cerca:		; Tres veces de cada cuatro, si ya esta en su zona de tiro
	ld a,r		;72b5   ; el azar
	and 003h		;72b7   ; el registro R es el azar
	ret z			;72b9
	ld a,(0e014h)		;72ba   ; que ficha se mira, de 0 a 6
	cp 003h		;72bd   ; del 0 al 2, el 1
	jr nc,tira_de_cerca_dos		;72bf
	ld a,(0e013h)		;72c1   ; el periodo, de 0 a 2
	bit 0,a		;72c4   ; el segundo periodo? van con los campos cambiados
	jr nz,zona_derecha		;72c6
	jr zona_izquierda		;72c8
tira_de_cerca_dos:		; El equipo 2
	ld a,(0e013h)		;72ca   ; el periodo, de 0 a 2
	bit 0,a		;72cd   ; el segundo periodo? van con los campos cambiados
	jr nz,zona_izquierda		;72cf
zona_derecha:		; De la columna 42 en adelante
	ld a,02ah		;72d1
	cp (ix+01bh)		;72d3   ; su columna en la pista
	ret nc			;72d6
	jr tira_o_pasa		;72d7
zona_izquierda:		; De la 25 hacia atras
	ld a,019h		;72d9
	cp (ix+01bh)		;72db   ; su columna en la pista
	ret c			;72de
	jr tira_o_pasa		;72df
tira_o_pasa:		; Si no ha rebasado la porteria, tira; si la ha rebasado, pasa
	ld a,(0e014h)		;72e1   ; que ficha se mira, de 0 a 6
	cp 003h		;72e4   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,tira_o_pasa_dos		;72e6
	ld a,(0e013h)		;72e8   ; el periodo, de 0 a 2
	bit 0,a		;72eb   ; el segundo periodo? van con los campos cambiados
	jr nz,detras_derecha		;72ed
	jr detras_izquierda		;72ef
tira_o_pasa_dos:		; El equipo 2
	ld a,(0e013h)		;72f1   ; el periodo, de 0 a 2
	bit 0,a		;72f4   ; el segundo periodo? van con los campos cambiados
	jr nz,detras_izquierda		;72f6
detras_derecha:		; Pasada la columna 58
	ld a,(ix+01bh)		;72f8   ; su columna en la pista
	cp 03ah		;72fb   ; la columna 58
	jr nc,aprieta_pase		;72fd
	jr aprieta_tiro		;72ff
detras_izquierda:		; Antes de la 9
	ld a,(ix+01bh)		;7301   ; su columna en la pista
	cp 009h		;7304   ; la columna 9
	jr c,aprieta_pase		;7306
aprieta_tiro:		; Boton B
	ld a,(0e018h)		;7308   ; las teclas del que se mira
	res 4,a		;730b   ; y suelta boton A: pasar
	set 5,a		;730d   ; aprieta boton B: tirar
	ld (0e018h),a		;730f   ; las teclas del que se mira
	ret			;7312
aprieta_pase:		; Boton A
	ld a,(0e018h)		;7313   ; las teclas del que se mira
	res 5,a		;7316   ; y suelta boton B: tirar
	set 4,a		;7318   ; aprieta boton A: pasar
	ld (0e018h),a		;731a   ; las teclas del que se mira
	ret			;731d
tira_a_medias:		; Una vez de cada dos
	ld a,r		;731e   ; el azar
	and 001h		;7320   ; uno de cada 2
	ret nz			;7322
	jr tira_o_pasa		;7323
pasa_a_medias:		; Una vez de cada dos
	ld a,r		;7325   ; el azar
	and 001h		;7327   ; uno de cada 2
	ret nz			;7329
	jr aprieta_pase		;732a
vuelve_del_fondo:		; Pasado el fondo, da la vuelta
	ld a,03ah		;732c
	cp (ix+01bh)		;732e   ; su columna en la pista
	jr nc,vuelve_del_fondo_b		;7331
	jp a_la_izquierda		;7333   ; aprieta izquierda
vuelve_del_fondo_b:		; El otro fondo
	ld a,009h		;7336
	cp (ix+01bh)		;7338   ; su columna en la pista
	ret c			;733b
	jp a_la_derecha		;733c   ; aprieta derecha
pasa_en_el_fondo:		; Pasada la porteria contraria, pasa
	ld a,(0e013h)		;733f   ; el periodo, de 0 a 2
	bit 0,a		;7342   ; el segundo periodo? van con los campos cambiados
	jr nz,pasa_en_el_fondo_cambiado		;7344
	ld a,(0e014h)		;7346   ; que ficha se mira, de 0 a 6
	cp 003h		;7349   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,fondo_derecho		;734b
	jr fondo_izquierdo		;734d
pasa_en_el_fondo_cambiado:		; En el segundo periodo
	ld a,(0e014h)		;734f   ; que ficha se mira, de 0 a 6
	cp 003h		;7352   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,fondo_izquierdo		;7354
fondo_derecho:		; Columna 58
	ld a,03ah		;7356
	cp (ix+01bh)		;7358   ; su columna en la pista
	ret nc			;735b
	jr aprieta_pase		;735c
fondo_izquierdo:		; Columna 9
	ld a,009h		;735e
	cp (ix+01bh)		;7360   ; su columna en la pista
	ret c			;7363
	jr aprieta_pase		;7364
esquiva:		; Si un rival esta en su misma fila
	ld hl,0e09ch		;7366   ; la fila del primero
	ld a,(0e014h)		;7369   ; que ficha se mira, de 0 a 6
	cp 003h		;736c   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr nc,esquiva_a_tres		;736e
	ld hl,0e0fch		;7370   ; los del equipo 1 miran a los del 2
esquiva_a_tres:		; Los tres
	ld b,003h		;7373   ; 3 veces
esquiva_a_uno:		; Uno
	ld a,(hl)			;7375
	cp (ix+01ch)		;7376   ; su fila en la pista
	jr z,se_aparta		;7379
	ld de,00020h		;737b   ; la ficha siguiente
	add hl,de			;737e
	djnz esquiva_a_uno		;737f
	ret			;7381
se_aparta:		; Hacia fuera: arriba si esta en la mitad de arriba
	ld a,(ix+01ch)		;7382   ; su fila en la pista
	cp 010h		;7385   ; la fila 16
	jr nc,se_aparta_abajo		;7387   ; la mitad de la pista
	ld a,(0e018h)		;7389   ; las teclas del que se mira
	res 1,a		;738c   ; y suelta abajo
	set 0,a		;738e   ; aprieta arriba
	ld (0e018h),a		;7390   ; las teclas del que se mira
	ld (ix+01dh),a		;7393   ; la direccion de la ultima vez
	ret			;7396
se_aparta_abajo:		; Y si no, abajo
	ld a,(0e018h)		;7397   ; las teclas del que se mira
	res 0,a		;739a   ; y suelta arriba
	set 1,a		;739c   ; aprieta abajo
	ld (0e018h),a		;739e   ; las teclas del que se mira
	ld (ix+01dh),a		;73a1   ; la direccion de la ultima vez
	ret			;73a4
derecho_al_disco:		; Las cuatro direcciones, por la posicion en la pantalla
	ld c,000h		;73a5
	ld a,(0e1cdh)		;73a7   ; la X del disco
	cp (iy+001h)		;73aa   ; su X
	jr nc,disco_a_la_derecha		;73ad
	set 2,c		;73af
	jr disco_de_alto		;73b1
disco_a_la_derecha:		; A la derecha
	set 3,c		;73b3
disco_de_alto:		; Arriba...
	ld a,(0e1cch)		;73b5   ; la Y del disco
	cp (iy+000h)		;73b8   ; la Y del cuerpo
	jr nc,disco_abajo		;73bb
	set 0,c		;73bd
	jr pon_direccion		;73bf
disco_abajo:		; ...o abajo
	set 1,c		;73c1
pon_direccion:		; Pierde los botones que se hubieran apretado
	ld a,(0e018h)		;73c3   ; las teclas del que se mira
	and 0f0h		;73c6   ; suelta las direcciones
	ld a,c			;73c8
	ld (0e018h),a		;73c9   ; las teclas del que se mira
	ld (ix+01dh),a		;73cc   ; la direccion de la ultima vez
	ret			;73cf
para_si_llega:		; A menos de tres casillas, se para
	ld hl,0e15bh		;73d0   ; la columna del disco
	ld a,(hl)			;73d3
	sub (ix+01bh)		;73d4   ; su columna en la pista
	jr nc,para_de_lado		;73d7
	neg		;73d9   ; la distancia, siempre positiva
para_de_lado:		; Cerca de lado
	cp 003h		;73db
	ret nc			;73dd
	inc hl			;73de
	ld a,(hl)			;73df   ; la fila del disco menos la COLUMNA del jugador: FALLO, tenia que ser su fila
	sub (ix+01bh)		;73e0   ; su columna en la pista
	jr nc,para_de_alto		;73e3
	neg		;73e5   ; la distancia, siempre positiva
para_de_alto:		; Y de alto
	cp 003h		;73e7
	ret nc			;73e9
	ld a,(0e018h)		;73ea   ; las teclas del que se mira
	and 0f0h		;73ed   ; suelta las direcciones
	ld (0e018h),a		;73ef   ; las teclas del que se mira
	ret			;73f2
resto_acercarse:		; Aprieta hacia el disco, solo de lado: no la llama nadie
	ld a,(0e1cdh)		;73f3   ; la X del disco
	cp (iy+001h)		;73f6   ; su X
	jr nc,resto_acercarse_b		;73f9
	ld a,(0e018h)		;73fb   ; las teclas del que se mira
	set 2,a		;73fe   ; aprieta izquierda
	res 3,a		;7400   ; y suelta derecha
	ld (0e018h),a		;7402   ; las teclas del que se mira
	ret			;7405
resto_acercarse_b:		; La otra direccion
	ld a,(0e018h)		;7406   ; las teclas del que se mira
	set 3,a		;7409   ; aprieta derecha
	res 2,a		;740b   ; y suelta izquierda
	ld (0e018h),a		;740d   ; las teclas del que se mira
	ret			;7410
pase_prohibido:		; FALLO: compara E03A, que solo vale de 0 a 2, como si llegara a 5: al equipo 2 le quita siempre el boton A. Solo en este cuadro: 0x7282 ya lo ha guardado en IX+1D y vuelve en los siguientes
	ld a,(0e03ah)		;7411   ; a quien iria el pase
	cp 003h		;7414
	jr nc,pase_prohibido_dos		;7416
	ld a,(0e014h)		;7418   ; que ficha se mira, de 0 a 6
	cp 003h		;741b   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	ret c			;741d
	jr quita_pase		;741e
pase_prohibido_dos:		; No se llega nunca
	ld a,(0e014h)		;7420   ; que ficha se mira, de 0 a 6
	cp 003h		;7423   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	ret nc			;7425
quita_pase:		; Suelta el boton A
	ld a,(0e018h)		;7426   ; las teclas del que se mira
	res 4,a		;7429   ; y suelta boton A: pasar
	ld (0e018h),a		;742b   ; las teclas del que se mira
	ret			;742e
resto_bordes:		; Suelta las direcciones junto a la valla o a la porteria: no la llama nadie
	ld a,(ix+01bh)		;742f   ; su columna en la pista
	cp 006h		;7432   ; la columna 6
	jr c,L_7444		;7434
	cp 03ch		;7436   ; la columna 60
	jr nc,L_7444		;7438
	ld a,(ix+01ch)		;743a   ; su fila en la pista
	cp 003h		;743d   ; la fila 3
	jr c,L_7444		;743f
	cp 01ch		;7441   ; la fila 28
	ret c			;7443
L_7444:
	ld a,(0e018h)		;7444   ; las teclas del que se mira
	and 0f0h		;7447   ; suelta las direcciones
	ld (0e018h),a		;7449   ; las teclas del que se mira
	ret			;744c
huye_de_la_valla:		; Junto a un borde, aprieta al reves
	ld a,(ix+01bh)		;744d   ; su columna en la pista
	cp 006h		;7450   ; la columna 6
	jr c,al_reves_lado		;7452
	cp 03ch		;7454   ; la columna 60
	jr nc,al_reves_lado		;7456
	ld a,(ix+01ch)		;7458   ; su fila en la pista
	cp 003h		;745b   ; la fila 3
	jr c,al_reves_alto		;745d
	cp 01ch		;745f   ; la fila 28
	ret c			;7461
al_reves_alto:		; Arriba por abajo
	ld a,(0e018h)		;7462   ; las teclas del que se mira
	xor 003h		;7465   ; arriba por abajo
	ld (0e018h),a		;7467   ; las teclas del que se mira
	ret			;746a
al_reves_lado:		; Izquierda por derecha
	ld a,(0e018h)		;746b   ; las teclas del que se mira
	xor 00ch		;746e   ; izquierda por derecha
	ld (0e018h),a		;7470   ; las teclas del que se mira
	ret			;7473
resto_al_centro:		; Aprieta hacia la mitad de la pantalla: no la llama nadie
	ld a,(iy+000h)		;7474   ; la Y del cuerpo
	cp 058h		;7477
	jr nc,resto_al_centro_b		;7479
	ld a,(0e018h)		;747b   ; las teclas del que se mira
	set 1,a		;747e   ; aprieta abajo
	res 0,a		;7480   ; y suelta arriba
	ld (0e018h),a		;7482   ; las teclas del que se mira
	ret			;7485
resto_al_centro_b:		; La otra mitad
	ld a,(0e018h)		;7486   ; las teclas del que se mira
	set 0,a		;7489   ; aprieta arriba
	res 1,a		;748b   ; y suelta abajo
	ld (0e018h),a		;748d   ; las teclas del que se mira
	ret			;7490
hacia_la_casilla:		; E026 y E027: la columna y la fila a la que ir
	ld c,000h		;7491
	ld a,(0e026h)		;7493   ; la columna a la que ir
	cp 044h		;7496   ; la pista mide 68 columnas
	jr c,casilla_de_lado		;7498   ; pasada la 68, rebota
	sub 044h		;749a
	ld b,a			;749c
	ld a,044h		;749d
	sub b			;749f
casilla_de_lado:		; De lado
	cp (ix+01bh)		;74a0   ; su columna en la pista
	jr nc,casilla_a_la_derecha		;74a3
	set 2,c		;74a5
	jr casilla_de_alto		;74a7
casilla_a_la_derecha:		; A la derecha
	set 3,c		;74a9
casilla_de_alto:		; De alto
	ld a,(0e027h)		;74ab   ; la fila a la que ir
	cp 020h		;74ae
	jr c,casilla_de_alto_b		;74b0
	sub 020h		;74b2
	ld b,a			;74b4
	ld a,020h		;74b5   ; y 32 filas
	sub b			;74b7
casilla_de_alto_b:		; De alto
	cp (ix+01ch)		;74b8   ; su fila en la pista
	jr nc,casilla_abajo		;74bb
	set 0,c		;74bd
	jr casilla_puesta		;74bf
casilla_abajo:		; Abajo
	set 1,c		;74c1
casilla_puesta:		; Las teclas
	ld a,c			;74c3
	ld (0e018h),a		;74c4   ; las teclas del que se mira
	ld (ix+01dh),a		;74c7   ; la direccion de la ultima vez
	ret			;74ca

; ----------------------------------------------------------------------
; =====  La mira y los porteros: persona o programa  =====
; ----------------------------------------------------------------------
manda_la_mira:		; Quien mueve la marca de la porteria
	ld a,(0e031h)		;74cb   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and a			;74ce
	jr nz,mira_del_programa		;74cf   ; en la demostracion, el programa
	ld a,(0e013h)		;74d1   ; el periodo, de 0 a 2
	bit 0,a		;74d4   ; el segundo periodo? van con los campos cambiados
	jr nz,mira_cambiada		;74d6
	ld a,(0e024h)		;74d8   ; la columna de la camara
	cp 012h		;74db   ; la vista en la mitad izquierda o en la derecha?
	jr nc,mira_del_dos		;74dd   ; la derecha no es la que ataca el 1
	ld a,(0e016h)		;74df   ; el mando del 1
	ld (0e018h),a		;74e2   ; las teclas del que se mira
	ret			;74e5
mira_cambiada:		; En el segundo periodo
	ld a,(0e024h)		;74e6   ; la columna de la camara
	cp 012h		;74e9   ; la vista en la mitad izquierda o en la derecha?
	jr c,mira_del_dos		;74eb
	ld a,(0e016h)		;74ed   ; el mando del 1
	ld (0e018h),a		;74f0   ; las teclas del que se mira
	ret			;74f3
mira_del_dos:		; La del equipo 2
	ld a,(0e00bh)		;74f4   ; cuantos juegan: 0, uno; 2, dos
	and a			;74f7
	jr z,mira_del_programa		;74f8
	ld a,(0e01ah)		;74fa   ; el mando del 2
	ld (0e018h),a		;74fd   ; las teclas del que se mira
	ret			;7500
mira_del_programa:		; Segun el nivel
	ld a,(0e012h)		;7501   ; el nivel, de 0 a 2
	ld l,a			;7504
	ld h,000h		;7505
	add hl,hl			;7507   ; por 2
	ld de,07511h		;7508   ; Una rutina por nivel
	add hl,de			;750b
	ld a,(hl)			;750c
	inc hl			;750d
	ld h,(hl)			;750e
	ld l,a			;750f
	jp (hl)			;7510   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS miras_por_nivel: Una rutina por nivel; la del 2 y la del 3 son iguales
;   0x7511..0x7517  (6 bytes)
DATA_miras_por_nivel:
	defw 07518h,07543h,0757dh	; 7511  -> mira_nivel_1 mira_nivel_2 mira_nivel_3

; ----------------------------------------------------------------------
; DATOS resto_7517: C9: un ret suelto
;   0x7517..0x7518  (1 bytes)
DATA_resto_7517:
	defb 0c9h	; 7517

; ======================================================================
; CODIGO 0x7518..0x75f9  (225 bytes)
; ======================================================================


mira_nivel_1:		; Lejos del disco, tres veces de cada cuatro
	ld a,(0e1cch)		;7518   ; la Y del disco
	ld c,a			;751b
	ld a,058h		;751c
	cp c			;751e
	jr nc,mira_nivel_1_abajo		;751f
	jr mira_nivel_1_arriba		;7521
mira_nivel_1_abajo:		; Aprieta abajo
	ld a,r		;7523   ; el azar
	and 003h		;7525   ; uno de cada 4
	ret z			;7527
	ld a,(0e018h)		;7528   ; las teclas del que se mira
	res 0,a		;752b   ; y suelta arriba
	set 1,a		;752d   ; aprieta abajo
	ld (0e018h),a		;752f   ; las teclas del que se mira
	ret			;7532
mira_nivel_1_arriba:		; Aprieta arriba
	ld a,r		;7533   ; el azar
	and 003h		;7535   ; uno de cada 4
	ret z			;7537
	ld a,(0e018h)		;7538   ; las teclas del que se mira
	res 1,a		;753b   ; y suelta abajo
	set 0,a		;753d   ; aprieta arriba
	ld (0e018h),a		;753f   ; las teclas del que se mira
	ret			;7542
mira_nivel_2:		; Va y viene
	ld a,(0e1cch)		;7543   ; la Y del disco
	ld c,a			;7546
	ld a,(0e1dch)		;7547   ; la Y de la mira
	cp c			;754a
	jr nc,mira_n2_baja		;754b   ; la mira esta mas abajo que el disco?
	ld a,(0e147h)		;754d   ; el rumbo del disco
	bit 1,a		;7550   ; el disco va hacia abajo?
	jr nz,mira_n2_baja		;7552
	jr mira_n2_sube		;7554
resto_7556:		; La otra mitad de la comprobacion: el jr de antes se la salta siempre
	ld a,(0e147h)		;7556   ; el rumbo del disco
	bit 0,a		;7559   ; va hacia arriba?
	jr nz,mira_n2_sube		;755b
mira_n2_baja:		; Baja...
	ld a,(0e038h)		;755d   ; la altura de la mira
	cp 044h		;7560
	jr nc,aprieta_arriba		;7562
aprieta_abajo:		; Abajo
	ld a,(0e018h)		;7564   ; las teclas del que se mira
	set 1,a		;7567   ; aprieta abajo
	ld (0e018h),a		;7569   ; las teclas del que se mira
	ret			;756c
mira_n2_sube:		; Sube...
	ld a,(0e038h)		;756d   ; la altura de la mira
	cp 014h		;7570
	jr c,aprieta_abajo		;7572
aprieta_arriba:		; Arriba
	ld a,(0e018h)		;7574   ; las teclas del que se mira
	set 0,a		;7577   ; aprieta arriba
	ld (0e018h),a		;7579   ; las teclas del que se mira
	ret			;757c
mira_nivel_3:		; Copia de la del nivel 2
	ld a,(0e1cch)		;757d   ; la Y del disco
	ld c,a			;7580
	ld a,(0e1dch)		;7581   ; la Y de la mira
	cp c			;7584
	jr nc,mira_n3_baja		;7585
	ld a,(0e147h)		;7587   ; el rumbo del disco
	bit 1,a		;758a   ; va hacia abajo?
	jr nz,mira_n3_baja		;758c
	jr mira_n3_sube		;758e
resto_7590:		; Saltada tambien
	ld a,(0e147h)		;7590   ; el rumbo del disco
	bit 0,a		;7593   ; va hacia arriba?
	jr nz,mira_n3_sube		;7595
mira_n3_baja:		; Baja
	ld a,(0e038h)		;7597   ; la altura de la mira
	cp 044h		;759a
	jr nc,aprieta_arriba_3		;759c
aprieta_abajo_3:		; Abajo
	ld a,(0e018h)		;759e   ; las teclas del que se mira
	set 1,a		;75a1   ; aprieta abajo
	ld (0e018h),a		;75a3   ; las teclas del que se mira
	ret			;75a6
mira_n3_sube:		; Sube
	ld a,(0e038h)		;75a7   ; la altura de la mira
	cp 014h		;75aa
	jr c,aprieta_abajo_3		;75ac
aprieta_arriba_3:		; Arriba
	ld a,(0e018h)		;75ae   ; las teclas del que se mira
	set 0,a		;75b1   ; aprieta arriba
	ld (0e018h),a		;75b3   ; las teclas del que se mira
	ret			;75b6
teclas_del_portero:		; Las de la persona que defiende esa porteria, o el programa
	ld a,(0e031h)		;75b7   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and a			;75ba
	jr nz,portero_del_programa		;75bb   ; en la demostracion, el programa
	ld a,(0e013h)		;75bd   ; el periodo, de 0 a 2
	bit 0,a		;75c0   ; el segundo periodo? van con los campos cambiados
	jr nz,portero_cambiado		;75c2
	ld a,(0e024h)		;75c4   ; la columna de la camara
	cp 012h		;75c7   ; la vista en la mitad izquierda o en la derecha?
	jr nc,portero_del_uno		;75c9   ; el equipo 1 defiende la derecha
	jr portero_del_dos		;75cb
portero_cambiado:		; En el segundo periodo, la izquierda
	ld a,(0e024h)		;75cd   ; la columna de la camara
	cp 012h		;75d0   ; la vista en la mitad izquierda o en la derecha?
	jr nc,portero_del_dos		;75d2
portero_del_uno:		; Las mismas teclas que mueven al jugador
	ld a,(0e016h)		;75d4   ; el mando del 1
	ld (0e018h),a		;75d7   ; las teclas del que se mira
	ret			;75da
portero_del_dos:		; Si hay segunda persona
	ld a,(0e00bh)		;75db   ; cuantos juegan: 0, uno; 2, dos
	bit 1,a		;75de   ; juegan dos?
	jr z,portero_del_programa		;75e0
	ld a,(0e01ah)		;75e2   ; el mando del 2
	ld (0e018h),a		;75e5   ; las teclas del que se mira
	ret			;75e8
portero_del_programa:		; Segun el nivel
	ld a,(0e012h)		;75e9   ; el nivel, de 0 a 2
	ld l,a			;75ec
	ld h,000h		;75ed
	add hl,hl			;75ef   ; por 2
	ld de,075f9h		;75f0   ; Una rutina por nivel
	add hl,de			;75f3
	ld a,(hl)			;75f4
	inc hl			;75f5
	ld h,(hl)			;75f6
	ld l,a			;75f7
	jp (hl)			;75f8   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS porteros_por_nivel: Una rutina por nivel
;   0x75f9..0x75ff  (6 bytes)
DATA_porteros_por_nivel:
	defw 07600h,0765ah,076b0h	; 75f9  -> portero_nivel_1 portero_nivel_2 portero_nivel_3

; ----------------------------------------------------------------------
; DATOS resto_75FF: C9: un ret suelto
;   0x75ff..0x7600  (1 bytes)
DATA_resto_75FF:
	defb 0c9h	; 75ff

; ======================================================================
; CODIGO 0x7600..0x7884  (644 bytes)
; ======================================================================


portero_nivel_1:		; Sigue al disco cinco de cada ocho veces
	xor a			;7600
	ld (0e018h),a		;7601   ; las teclas del que se mira
	ld a,(0e024h)		;7604   ; la columna de la camara
	cp 00ch		;7607   ; solo si se ve la porteria
	jr c,n1_altura		;7609
	sub 018h		;760b
	ret c			;760d
n1_altura:		; A la altura del portero
	ld a,(0e025h)		;760e   ; la fila de la camara
	add a,a			;7611   ; por 8
	add a,a			;7612
	add a,a			;7613
	ld c,a			;7614   ; menos 2 y por cuatro, menos la camara: su Y en la pantalla
	ld a,(ix+001h)		;7615   ; su altura, en medias filas
	sub 002h		;7618
	add a,a			;761a   ; por 4
	add a,a			;761b
	sub c			;761c
	add a,008h		;761d
	ld c,a			;761f
	ld a,(0e1cch)		;7620   ; la Y del disco
	cp c			;7623
	jr z,n1_boton		;7624
	jr nc,n1_abajo		;7626
	ld a,r		;7628   ; el azar
	and 007h		;762a   ; uno de cada 8
	cp 005h		;762c
	ret nc			;762e
	ld a,(0e018h)		;762f   ; las teclas del que se mira
	set 0,a		;7632   ; aprieta arriba
	res 1,a		;7634   ; y suelta abajo
	ld (0e018h),a		;7636   ; las teclas del que se mira
	jr n1_boton		;7639
n1_abajo:		; El disco esta mas abajo
	ld a,r		;763b   ; el azar
	and 007h		;763d   ; uno de cada 8
	cp 005h		;763f
	ret nc			;7641
	ld a,(0e018h)		;7642   ; las teclas del que se mira
	res 0,a		;7645   ; y suelta arriba
	set 1,a		;7647   ; aprieta abajo
	ld (0e018h),a		;7649   ; las teclas del que se mira
n1_boton:		; Un boton, una vez de cada ocho: no lo mira nadie
	ld a,r		;764c   ; el azar
	and 007h		;764e   ; uno de cada 8
	ret nz			;7650
	ld a,(0e018h)		;7651   ; las teclas del que se mira
	or 010h		;7654
	ld (0e018h),a		;7656   ; las teclas del que se mira
	ret			;7659
portero_nivel_2:		; Hacia arriba, siete de cada ocho; hacia abajo, una de cada dos
	xor a			;765a
	ld (0e018h),a		;765b   ; las teclas del que se mira
	ld a,(0e024h)		;765e   ; la columna de la camara
	cp 00ch		;7661   ; solo si se ve la porteria
	jr c,n2_altura		;7663
	sub 018h		;7665
	ret c			;7667
n2_altura:		; A la altura del portero
	ld a,(0e025h)		;7668   ; la fila de la camara
	add a,a			;766b   ; por 8
	add a,a			;766c
	add a,a			;766d
	ld c,a			;766e
	ld a,(ix+001h)		;766f   ; su altura, en medias filas
	sub 002h		;7672
	add a,a			;7674   ; por 4
	add a,a			;7675
	sub c			;7676
	add a,008h		;7677
	ld c,a			;7679
	ld a,(0e1cch)		;767a   ; la Y del disco
	cp c			;767d
	jr z,n2_boton		;767e
	jr nc,n2_abajo		;7680
	ld a,r		;7682   ; el azar
	and 007h		;7684   ; uno de cada 8
	ret z			;7686
	ld a,(0e018h)		;7687   ; las teclas del que se mira
	set 0,a		;768a   ; aprieta arriba
	res 1,a		;768c   ; y suelta abajo
	ld (0e018h),a		;768e   ; las teclas del que se mira
	jr n2_boton		;7691
n2_abajo:		; El disco esta mas abajo
	ld a,r		;7693   ; el azar
	and 001h		;7695   ; uno de cada 2
	ret z			;7697
	ld a,(0e018h)		;7698   ; las teclas del que se mira
	res 0,a		;769b   ; y suelta arriba
	set 1,a		;769d   ; aprieta abajo
	ld (0e018h),a		;769f   ; las teclas del que se mira
n2_boton:		; Un boton, una vez de cada dos: no lo mira nadie
	ld a,r		;76a2   ; el azar
	and 001h		;76a4   ; uno de cada 2
	ret nz			;76a6
	ld a,(0e018h)		;76a7   ; las teclas del que se mira
	or 010h		;76aa
	ld (0e018h),a		;76ac   ; las teclas del que se mira
	ret			;76af
portero_nivel_3:		; 31 de cada 32 veces
	xor a			;76b0
	ld (0e018h),a		;76b1   ; las teclas del que se mira
	ld a,(0e024h)		;76b4   ; la columna de la camara
	cp 00ch		;76b7   ; solo si se ve la porteria
	jr c,n3_altura		;76b9
	sub 018h		;76bb
	ret c			;76bd
n3_altura:		; A la altura del portero
	ld a,(0e025h)		;76be   ; la fila de la camara
	add a,a			;76c1   ; por 8
	add a,a			;76c2
	add a,a			;76c3
	ld c,a			;76c4
	ld a,(ix+001h)		;76c5   ; su altura, en medias filas
	sub 002h		;76c8
	add a,a			;76ca   ; por 4
	add a,a			;76cb
	sub c			;76cc
	add a,008h		;76cd
	ld c,a			;76cf
	ld a,(0e1cch)		;76d0   ; la Y del disco
	cp c			;76d3
	jr z,n3_boton		;76d4
	jr nc,n3_abajo		;76d6
	ld a,r		;76d8   ; el azar
	and 01fh		;76da   ; uno de cada 32
	ret z			;76dc
	ld a,(0e018h)		;76dd   ; las teclas del que se mira
	set 0,a		;76e0   ; aprieta arriba
	res 1,a		;76e2   ; y suelta abajo
	ld (0e018h),a		;76e4   ; las teclas del que se mira
	jr n3_boton		;76e7
n3_abajo:		; El disco esta mas abajo
	ld a,r		;76e9   ; el azar
	and 01fh		;76eb   ; uno de cada 32
	ret z			;76ed
	ld a,(0e018h)		;76ee   ; las teclas del que se mira
	res 0,a		;76f1   ; y suelta arriba
	set 1,a		;76f3   ; aprieta abajo
	ld (0e018h),a		;76f5   ; las teclas del que se mira
n3_boton:		; Un boton, una vez de cada 32: no lo mira nadie
	ld a,r		;76f8   ; el azar
	and 01fh		;76fa   ; uno de cada 32
	ret nz			;76fc
	ld a,(0e018h)		;76fd   ; las teclas del que se mira
	or 010h		;7700
	ld (0e018h),a		;7702   ; las teclas del que se mira
	ret			;7705

; ----------------------------------------------------------------------
; =====  El reparto de ordenes  =====
; ----------------------------------------------------------------------
reparte_si_cambia:		; Solo si ha cambiado quien se lleva o de quien es el disco
	ld a,(0e041h)		;7706   ; a quien se lleva del 1
	ld c,a			;7709
	ld a,(0e054h)		;770a   ; a quien se llevaba del 1
	cp c			;770d
	jr nz,reparte_ordenes		;770e
	ld a,(0e042h)		;7710   ; a quien se lleva del 2
	ld c,a			;7713
	ld a,(0e055h)		;7714   ; a quien se llevaba del 2
	cp c			;7717
	jr nz,reparte_ordenes		;7718
	ld a,(0e03bh)		;771a   ; de quien es el disco
	ld c,a			;771d
	ld a,(0e03ch)		;771e   ; de quien era
	cp c			;7721
	ret z			;7722
reparte_ordenes:		; A los dos que no se llevan y, si es el programa, al que se lleva
	ld a,(0e03bh)		;7723   ; de quien es el disco
	ld c,a			;7726
	ld b,000h		;7727
	ld a,(0e1cch)		;7729   ; la Y del disco
	cp 058h		;772c   ; 88 puntos
	jr c,que_campo		;772e   ; en que mitad de la pantalla esta el disco
	set 1,b		;7730
que_campo:		; Bit 0: el campo que ataca
	ld a,(0e013h)		;7732   ; el periodo, de 0 a 2
	bit 0,a		;7735   ; el segundo periodo? van con los campos cambiados
	jr nz,que_situacion		;7737
	set 0,b		;7739
que_situacion:		; Nadie, el 1 o el 2
	ld a,b			;773b
	ld (0e027h),a		;773c   ; mitad de la pantalla, campo y equipo
	bit 0,c		;773f
	jr nz,lo_tiene_uno		;7741
	ld a,014h		;7743   ; disco suelto: formacion 14
	ld (0e028h),a		;7745   ; la formacion
	ld de,0e09eh		;7748   ; la ficha del equipo 1
	ld a,(0e041h)		;774b   ; a quien se lleva del 1
	ld (0e026h),a		;774e   ; cual se lleva
	ld hl,078b4h		;7751   ; las ordenes del que va a por el disco
	ld (0e029h),hl		;7754   ; la tabla de ordenes
	call ordena_equipo		;7757   ; los dos companeros a su formacion y la orden del que se lleva
	ld a,(0e027h)		;775a   ; mitad de la pantalla, campo y equipo
	xor 005h		;775d   ; el equipo 2, en el otro campo y con el bit 2
	ld (0e027h),a		;775f   ; mitad de la pantalla, campo y equipo
	ld de,0e0feh		;7762   ; la ficha del equipo 2
	ld a,(0e042h)		;7765   ; a quien se lleva del 2
	ld (0e026h),a		;7768   ; cual se lleva
	ld hl,078b4h		;776b   ; Ocho por nivel
	ld (0e029h),hl		;776e   ; la tabla de ordenes
	call ordena_equipo		;7771   ; los dos companeros a su formacion y la orden del que se lleva
	jp arranque_de_la_muestra		;7774   ; en los tres primeros segundos de la demostracion, el que se lleva del 2 va sin orden
lo_tiene_uno:		; El 1 ataca y el 2 defiende
	bit 1,c		;7777
	jr nz,lo_tiene_dos		;7779
	ld a,010h		;777b   ; formacion 10: atacar
	ld (0e028h),a		;777d   ; la formacion
	ld de,0e09eh		;7780   ; la orden del primero
	ld a,(0e041h)		;7783   ; a quien se lleva del 1
	ld (0e026h),a		;7786   ; cual se lleva
	ld hl,07884h		;7789   ; Ocho por nivel
	ld (0e029h),hl		;778c   ; la tabla de ordenes
	call ordena_equipo		;778f   ; los dos companeros a su formacion y la orden del que se lleva
	ld a,018h		;7792   ; formacion 18: defender
	ld (0e028h),a		;7794   ; la formacion
	ld a,(0e027h)		;7797   ; mitad de la pantalla, campo y equipo
	xor 005h		;779a
	ld (0e027h),a		;779c   ; mitad de la pantalla, campo y equipo
	ld de,0e0feh		;779f   ; la orden del primero del 2
	ld a,(0e042h)		;77a2   ; a quien se lleva del 2
	ld (0e026h),a		;77a5   ; cual se lleva
	ld hl,0789ch		;77a8   ; Ocho por nivel
	ld (0e029h),hl		;77ab   ; la tabla de ordenes
	call ordena_equipo		;77ae   ; los dos companeros a su formacion y la orden del que se lleva
	jp arranque_de_la_muestra		;77b1   ; en los tres primeros segundos de la demostracion, el que se lleva del 2 va sin orden
lo_tiene_dos:		; Al reves
	ld a,018h		;77b4
	ld (0e028h),a		;77b6   ; la formacion
	ld de,0e09eh		;77b9   ; la orden del primero
	ld a,(0e041h)		;77bc   ; a quien se lleva del 1
	ld (0e026h),a		;77bf   ; cual se lleva
	ld hl,0789ch		;77c2   ; Ocho por nivel
	ld (0e029h),hl		;77c5   ; la tabla de ordenes
	call ordena_equipo		;77c8   ; los dos companeros a su formacion y la orden del que se lleva
	ld a,010h		;77cb
	ld (0e028h),a		;77cd   ; la formacion
	ld a,(0e027h)		;77d0   ; mitad de la pantalla, campo y equipo
	xor 005h		;77d3
	ld (0e027h),a		;77d5   ; mitad de la pantalla, campo y equipo
	ld de,0e0feh		;77d8   ; la orden del primero del 2
	ld a,(0e042h)		;77db   ; a quien se lleva del 2
	ld (0e026h),a		;77de   ; cual se lleva
	ld hl,07884h		;77e1   ; Ocho por nivel
	ld (0e029h),hl		;77e4   ; la tabla de ordenes
	call ordena_equipo		;77e7   ; los dos companeros a su formacion y la orden del que se lleva
	jp arranque_de_la_muestra		;77ea   ; en los tres primeros segundos de la demostracion, el que se lleva del 2 va sin orden
ordena_equipo:		; Los dos companeros a su formacion y la orden del que se lleva
	push de			;77ed
	ld a,(0e027h)		;77ee   ; mitad de la pantalla, campo y equipo
	ld b,a			;77f1
	ld a,(0e026h)		;77f2   ; cual se lleva
	and a			;77f5   ; cual de los tres se lleva
	jr nz,ordena_segundo		;77f6
	ld hl,00020h		;77f8
	add hl,de			;77fb
	ex de,hl			;77fc
	jr ordena_resto		;77fd
ordena_segundo:		; El segundo
	cp 001h		;77ff
	jr nz,ordena_resto		;7801
	ld hl,00040h		;7803
	add hl,de			;7806
	jr que_formacion		;7807
ordena_resto:		; Los otros dos
	ld hl,00020h		;7809
	add hl,de			;780c
que_formacion:		; Segun la mitad de la pantalla
	ld a,(0e028h)		;780d   ; la formacion
	bit 1,b		;7810
	jr z,formacion_campo		;7812
	add a,002h		;7814
formacion_campo:		; Y segun el campo
	bit 0,b		;7816
	jr z,reparte_pareja		;7818
	add a,00ch		;781a
reparte_pareja:		; A cual le toca cada sitio: tres de cada cuatro veces, de un modo
	ld c,a			;781c
	ld a,r		;781d   ; el azar
	and 003h		;781f   ; uno de cada 4
	jr nz,reparte_pareja_b		;7821
	ld a,c			;7823
	ld (de),a			;7824
	inc a			;7825
	ld (hl),a			;7826
	jr orden_del_llevado		;7827
reparte_pareja_b:		; El otro modo
	ld a,c			;7829
	ld (hl),a			;782a
	inc a			;782b
	ld (de),a			;782c
orden_del_llevado:		; Una persona o el programa
	ld a,(0e031h)		;782d   ; en la demostracion, el programa
	and a			;7830
	jr nz,programa		;7831
	bit 2,b		;7833
	jr z,persona		;7835
	ld a,(0e00bh)		;7837   ; cuantos juegan: 0, uno; 2, dos
	bit 1,a		;783a   ; juegan dos?
	jr z,programa		;783c
persona:		; Orden 0: el mando
	ld c,000h		;783e
	jr pon_orden		;7840
programa:		; Ocho ordenes por nivel, una al azar
	ld a,(0e012h)		;7842   ; el nivel, de 0 a 2
	add a,a			;7845   ; por 8
	add a,a			;7846
	add a,a			;7847
	ld c,a			;7848
	ld a,r		;7849   ; el azar
	and 007h		;784b   ; uno de cada 8
	add a,c			;784d
	ld c,a			;784e
	ld b,000h		;784f
	ld hl,(0e029h)		;7851   ; la tabla de ordenes
	add hl,bc			;7854
	ld c,(hl)			;7855
pon_orden:		; Se la da
	pop de			;7856
	ld a,(0e026h)		;7857   ; cual se lleva
	and a			;785a
	jr z,pon_orden_primero		;785b
	cp 001h		;785d
	jr nz,pon_orden_tercero		;785f
	ld hl,00020h		;7861
	add hl,de			;7864
	ld (hl),c			;7865
	ret			;7866
pon_orden_tercero:		; Al tercero
	ld hl,00040h		;7867
	add hl,de			;786a
	ld (hl),c			;786b
	ret			;786c
pon_orden_primero:		; Al primero
	ex de,hl			;786d
	ld (hl),c			;786e
	ret			;786f
arranque_de_la_muestra:		; En los tres primeros segundos de la demostracion, el que se lleva del 2 va sin orden
	ld a,(0e031h)		;7870   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and a			;7873
	ret z			;7874
	ld a,(0e00eh)		;7875   ; a las 19:57 o mas
	cp 019h		;7878
	ret nz			;787a
	ld a,(0e00fh)		;787b   ; los segundos
	cp 057h		;787e
	ret c			;7880
	ld (hl),000h		;7881
	ret			;7883

; ----------------------------------------------------------------------
; DATOS ordenes_con_disco: Ocho por nivel: AMATEUR, SEMI-PROFESSIONAL y
;   PROFESSIONAL
;   0x7884..0x789c  (24 bytes)
DATA_ordenes_con_disco:
	defb 002h,003h,002h,003h,004h,005h,004h,005h	; 7884  ........
	defb 001h,002h,001h,002h,003h,001h,001h,002h	; 788c  ........
	defb 006h,007h,008h,007h,006h,006h,008h,008h	; 7894  ........

; ----------------------------------------------------------------------
; DATOS ordenes_en_defensa: Ocho por nivel: AMATEUR va siempre a la casilla
;   del disco; los otros, casi siempre derechos a el
;   0x789c..0x78b4  (24 bytes)
DATA_ordenes_en_defensa:
	defb 028h,028h,028h,028h,028h,028h,028h,028h	; 789c  ((((((((
	defb 028h,028h,029h,029h,029h,029h,029h,029h	; 78a4  (())))))
	defb 029h,029h,029h,029h,029h,029h,029h,029h	; 78ac  ))))))))

; ----------------------------------------------------------------------
; DATOS ordenes_disco_suelto: Ocho por nivel
;   0x78b4..0x78cc  (24 bytes)
DATA_ordenes_disco_suelto:
	defb 028h,028h,028h,028h,028h,028h,028h,028h	; 78b4  ((((((((
	defb 028h,028h,029h,029h,029h,029h,029h,029h	; 78bc  (())))))
	defb 029h,029h,029h,029h,029h,029h,029h,029h	; 78c4  ))))))))

; ======================================================================
; CODIGO 0x78cc..0x790e  (66 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El sonido  =====
; ----------------------------------------------------------------------
sonido:		; En cada cuadro: atiende el pedido y hace andar las cinco voces
	call atiende_pedido		;78cc   ; el numero pedido, de 81 a 8F
	ld ix,0e282h		;78cf   ; tres voces de musica y dos de efectos
	ld b,005h		;78d3
una_voz:		; Si suena
	push bc			;78d5
	bit 7,(ix+000h)		;78d6   ; en marcha?
	call nz,anda_voz		;78da   ; cuenta la nota, pone el tono y pone el volumen
	ld de,0001ch		;78dd
	add ix,de		;78e0
	pop bc			;78e2
	djnz una_voz		;78e3
	ret			;78e5
atiende_pedido:		; El numero pedido, de 81 a 8F
	ld a,(0e280h)		;78e6   ; el sonido pedido
	bit 7,a		;78e9
	jp z,calla_todo		;78eb   ; menos de 80: silencio
	cp 090h		;78ee
	jp nc,calla_todo		;78f0   ; de 90 en adelante, tambien
	sub 081h		;78f3
	ret m			;78f5   ; 80: nada pendiente
	add a,a			;78f6   ; por 2
	ld c,a			;78f7
	ld b,000h		;78f8
	ld hl,0790eh		;78fa   ; Una por sonido, del 81 al 8F
	add hl,bc			;78fd
	ld c,(hl)			;78fe
	inc hl			;78ff
	ld b,(hl)			;7900
	ld de,0001dh		;7901   ; la rutina que le toca esta 30 bytes mas alla
	add hl,de			;7904
	ld a,(hl)			;7905
	inc hl			;7906
	ld h,(hl)			;7907
	ld l,a			;7908
	ld a,(0e281h)		;7909   ; lo que manda el efecto que suena
	ld e,a			;790c
	jp (hl)			;790d   ; a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS fichas_de_sonidos: Una por sonido, del 81 al 8F
;   0x790e..0x792c  (30 bytes)
DATA_fichas_de_sonidos:
	defw 07d9bh,07defh,07e38h,07f3eh,07fcdh	; 790e
	defw 08018h,0803ah,08119h,08150h,08065h	; 7918
	defw 08080h,080c9h,0820fh,080e4h,081d6h	; 7922

; ----------------------------------------------------------------------
; DATOS clases_de_sonido: La rutina de cada uno
;   0x792c..0x794a  (30 bytes)
DATA_clases_de_sonido:
	defw 07954h,07954h,07954h,07954h,07954h	; 792c
	defw 0795ch,0795ch,0794ah,0794ah,0795fh	; 7936
	defw 0795fh,0795fh,0795fh,07963h,07963h	; 7940

; ======================================================================
; CODIGO 0x794a..0x7a8c  (322 bytes)
; ======================================================================


efecto_que_manda:		; 88 y 89: tapan la musica y no los corta otro efecto
	ld a,080h		;794a
	ld (0e281h),a		;794c   ; lo que manda el efecto que suena
	call volumenes_a_cero		;794f
	jr en_las_tres		;7952
musica:		; 81 a 85: la musica
	call calla_todo		;7954   ; las cinco voces y los tres volumenes
en_las_tres:		; Desde la primera voz
	ld de,0e282h		;7957   ; la primera voz
	jr pon_sonido		;795a
efecto_flojo:		; 86 y 87
	xor a			;795c
	jr si_puede		;795d
efecto_medio:		; 8A a 8D
	ld a,004h		;795f
	jr si_puede		;7961
efecto_fuerte:		; 8E y 8F
	ld a,008h		;7963
si_puede:		; Un efecto no corta a otro mas fuerte
	cp e			;7965
	jr c,pedido_atendido		;7966
	ld (0e281h),a		;7968   ; lo que manda el efecto que suena
	ld hl,0e29eh		;796b   ; la musica calla en los dos canales de los efectos
	set 2,(hl)		;796e
	ld hl,0e2bah		;7970   ; la voz de musica del canal C
	set 2,(hl)		;7973
	call volumenes_a_cero		;7975
	ld de,0e2d6h		;7978   ; la primera voz de efectos
pon_sonido:		; HL: cuantas voces y nueve bytes por voz; DE, la primera
	ld h,b			;797b
	ld l,c			;797c
	push de			;797d
	ld e,0b8h		;797e   ; el mezclador: los tres tonos y sin ruido
	ld a,007h		;7980
	call 00093h		;7982   ; BIOS WRTPSG - Writes data to PSG-register
	di			;7985   ; que la interrupcion no toque la VRAM a la vez
	pop de			;7986
	ld b,(hl)			;7987
	inc hl			;7988
pon_voz:		; Nueve bytes de la ROM y 19 de cuentas
	push bc			;7989
	ld bc,00009h		;798a
	ldir		;798d   ; los copia
	ld a,01ch		;798f   ; la cima de la pila de esta voz
	ld (de),a			;7991
	inc de			;7992
	ld a,001h		;7993   ; la primera nota, en el cuadro que viene
	ld (de),a			;7995
	inc de			;7996
	xor a			;7997
	ld b,011h		;7998   ; 17 veces
cero_en_voz:		; Uno
	ld (de),a			;799a
	inc de			;799b
	djnz cero_en_voz		;799c
	pop bc			;799e
	djnz pon_voz		;799f
pedido_atendido:		; 80: nada pendiente
	ld a,080h		;79a1   ; nada pendiente
	ld (0e280h),a		;79a3   ; el sonido pedido
	ret			;79a6
anda_voz:		; Cuenta la nota, pone el tono y pone el volumen
	ld e,(ix+00ch)		;79a7   ; los cuadros que lleva
	ld d,(ix+00dh)		;79aa   ; byte alto
	inc de			;79ad   ; un cuadro mas
	ld (ix+00ch),e		;79ae   ; los cuadros que lleva
	ld (ix+00dh),d		;79b1   ; byte alto
	ld l,(ix+00ah)		;79b4   ; lo que dura la nota
	ld h,(ix+00bh)		;79b7   ; byte alto
	or a			;79ba
	sbc hl,de		;79bb   ; ha llegado a lo que dura la nota?
	call z,lee_partitura		;79bd   ; se ha acabado la nota
	ld e,(ix+010h)		;79c0   ; el periodo de la nota
	ld d,(ix+011h)		;79c3   ; byte alto
	ld a,e			;79c6
	or d			;79c7
	jr nz,pon_periodo		;79c8   ; periodo cero: silencio
	ld (ix+016h),000h		;79ca   ; el volumen que suena
	jp pon_volumen		;79ce   ; el registro del volumen
pon_periodo:		; Seguido, deslizando o con vibrato
	bit 5,(ix+000h)		;79d1   ; deslizando?
	jr nz,desliza		;79d5   ; hacia la nota siguiente, poco a poco
	ld a,(ix+006h)		;79d7   ; el vibrato
	or a			;79da
	jr nz,con_vibrato		;79db   ; oscila
	ld (ix+012h),e		;79dd   ; el periodo que suena
	ld (ix+013h),d		;79e0   ; byte alto
	jp volumen		;79e3   ; fijo o por lista
puntero_uno:		; HL, la palabra A de la tabla, contando desde 1
	dec a			;79e6
	ld c,a			;79e7
	ld b,000h		;79e8   ; dos bytes por entrada
	add hl,bc			;79ea
	add hl,bc			;79eb
	ld a,(hl)			;79ec
	inc hl			;79ed
	ld h,(hl)			;79ee
	ld l,a			;79ef   ; HL, la lista
	ret			;79f0
con_vibrato:		; Una lista de correcciones
	ld hl,08296h		;79f1   ; Una lista
	call puntero_uno		;79f4   ; HL, la palabra A de la tabla, contando desde 1
	call lee_vibrato		;79f7   ; dos valores por byte
	jr volumen		;79fa
desliza:		; Del periodo al siguiente, en proporcion al tiempo
	push de			;79fc   ; el periodo de esta nota
	ld l,(ix+014h)		;79fd   ; el periodo al que se desliza
	ld h,(ix+015h)		;7a00   ; byte alto
	or a			;7a03
	sbc hl,de		;7a04   ; lo que va de una a la otra
	push af			;7a06   ; el signo, para luego
	ld a,l			;7a07
	jp p,proporcion		;7a08   ; lo que lleva por lo que falta, entre lo que dura
	neg		;7a0b   ; la distancia, siempre positiva
proporcion:		; Lo que lleva por lo que falta, entre lo que dura
	ld h,a			;7a0d   ; la distancia...
	ld e,(ix+00ch)		;7a0e   ; ...por los cuadros que lleva...
	call multiplica		;7a11   ; HL = H x E
	ld e,(ix+00ah)		;7a14   ; ...entre los que dura
	call divide_8		;7a17   ; A = HL / E
	ld e,a			;7a1a
	ld d,000h		;7a1b
	pop af			;7a1d   ; otra vez el signo
	ld a,e			;7a1e
	jp p,suma_proporcion		;7a1f   ; el periodo de este cuadro
	neg		;7a22   ; la distancia, siempre positiva
	jr z,suma_proporcion		;7a24
	dec d			;7a26   ; hacia abajo: un numero negativo
	ld e,a			;7a27
suma_proporcion:		; El periodo de este cuadro
	pop hl			;7a28
	add hl,de			;7a29   ; el periodo de la nota mas ese trozo
	ex de,hl			;7a2a
	ld (ix+012h),e		;7a2b   ; el periodo que suena
	ld (ix+013h),d		;7a2e   ; byte alto
	ld a,(ix+006h)		;7a31   ; el vibrato
	or a			;7a34
	jp nz,con_vibrato		;7a35   ; una lista de correcciones
volumen:		; Fijo o por lista
	ld a,(ix+007h)		;7a38   ; la lista de volumen
	or a			;7a3b
	jr nz,volumen_por_lista		;7a3c
	ld a,(ix+008h)		;7a3e   ; el volumen
	and 00fh		;7a41   ; cuatro bits
	ld (ix+016h),a		;7a43   ; el volumen que suena
	jr al_psg		;7a46
volumen_por_lista:		; Las diez listas
	res 7,a		;7a48
	ld hl,0823dh		;7a4a   ; Diez listas
	call puntero_uno		;7a4d   ; HL, la palabra A de la tabla, contando desde 1
	call lee_volumen		;7a50   ; dos valores por byte
al_psg:		; Tapada no escribe
	bit 6,(ix+000h)		;7a53   ; sin periodo?
	jr nz,pon_volumen		;7a57   ; sin tono, solo el volumen
	ld hl,07a8ch		;7a59   ; Registro del PSG por canal
	call registro_de		;7a5c   ; el de este canal
	ld a,(ix+012h)		;7a5f   ; el periodo que suena
	ld e,a			;7a62
	ld a,c			;7a63
	call escribe_psg		;7a64   ; si no la tapa un efecto
	ld hl,07a90h		;7a67   ; Tono, byte alto
	call registro_de		;7a6a   ; el de este canal
	ld a,c			;7a6d
	cp 006h		;7a6e   ; el 6 es el ruido
	jr z,pon_volumen		;7a70   ; el del ruido no tiene byte alto
	ld a,(ix+013h)		;7a72   ; byte alto
	and 00fh		;7a75   ; el PSG usa cuatro bits
	ld e,a			;7a77
	ld a,c			;7a78
	call escribe_psg		;7a79   ; si no la tapa un efecto
pon_volumen:		; El registro del volumen
	ld hl,07a94h		;7a7c   ; Volumen
	call registro_de		;7a7f   ; el de este canal
	ld a,(ix+016h)		;7a82   ; el volumen que suena
	and 01fh		;7a85   ; con sitio para la envolvente, que no se usa
	ld e,a			;7a87
	ld a,c			;7a88
	jp escribe_psg		;7a89   ; si no la tapa un efecto

; ----------------------------------------------------------------------
; DATOS registros_bajo: Registro del PSG por canal: tono, byte bajo; el cuarto
;   es el ruido
;   0x7a8c..0x7a90  (4 bytes)
DATA_registros_bajo:
	defb 000h,002h,004h,006h	; 7a8c

; ----------------------------------------------------------------------
; DATOS registros_alto: Tono, byte alto
;   0x7a90..0x7a94  (4 bytes)
DATA_registros_alto:
	defb 001h,003h,005h,006h	; 7a90

; ----------------------------------------------------------------------
; DATOS registros_volumen: Volumen: el ruido usa el del canal C
;   0x7a94..0x7a98  (4 bytes)
DATA_registros_volumen:
	defb 008h,009h,00ah,00ah	; 7a94

; ======================================================================
; CODIGO 0x7a98..0x7bb3  (283 bytes)
; ======================================================================


lista_desde:		; Vuelve al principio de la lista
	ld (ix+00eh),a		;7a98   ; el paso de la lista de volumen
lee_volumen:		; Dos valores por byte
	push hl			;7a9b
	ld a,(ix+00eh)		;7a9c   ; el paso de la lista de volumen
	srl a		;7a9f   ; dos por byte
	push af			;7aa1
	ld c,a			;7aa2
	ld b,000h		;7aa3
	add hl,bc			;7aa5
	pop af			;7aa6
	ld a,(hl)			;7aa7
	pop hl			;7aa8
	jr c,suma_volumen		;7aa9   ; el segundo, en la mitad de abajo
	rrca			;7aab   ; entre 16
	rrca			;7aac
	rrca			;7aad
	rrca			;7aae
	or a			;7aaf
	jr z,lista_desde		;7ab0   ; 0: otra vez desde el principio
	cp 010h		;7ab2
	jr nz,mira_corte		;7ab4   ; 1: se queda en el ultimo
	dec (ix+00eh)		;7ab6   ; el paso de la lista de volumen
	jr lee_volumen		;7ab9
mira_corte:		; 2: silencio
	cp 020h		;7abb
	jr z,mudo		;7abd
suma_volumen:		; Del 3 al F, contra el de la voz
	inc (ix+00eh)		;7abf   ; el paso de la lista de volumen
	or 0f0h		;7ac2   ; lo que falta hasta 15, en negativo
	add a,(ix+008h)		;7ac4   ; el volumen
	inc a			;7ac7   ; se quedan los dos: volumen de la voz menos lo que falta
	jr c,apunta_volumen		;7ac8
mudo:		; Volumen 0
	xor a			;7aca
apunta_volumen:		; El de este cuadro
	ld (ix+016h),a		;7acb   ; el volumen que suena
	ret			;7ace
vibrato_desde:		; Vuelve al principio de la lista
	ld (ix+00fh),a		;7acf   ; el paso del vibrato
lee_vibrato:		; Dos valores por byte
	push hl			;7ad2
	ld a,(ix+00fh)		;7ad3   ; el paso del vibrato
	srl a		;7ad6   ; entre 2
	push af			;7ad8
	ld c,a			;7ad9
	ld b,000h		;7ada
	add hl,bc			;7adc
	pop af			;7add
	ld a,(hl)			;7ade
	pop hl			;7adf
	jr c,suma_vibrato		;7ae0
	rrca			;7ae2   ; entre 16
	rrca			;7ae3
	rrca			;7ae4
	rrca			;7ae5
	or a			;7ae6
	jp z,vibrato_desde		;7ae7   ; vuelve al principio de la lista
	cp 010h		;7aea
	jr nz,suma_vibrato		;7aec
	dec (ix+00fh)		;7aee   ; el paso del vibrato
	jr lee_vibrato		;7af1
resto_corte:		; Detras de un jr: no llega nadie
	cp 020h		;7af3
	ret z			;7af5
suma_vibrato:		; Lo que falta hasta 15, sumado al periodo
	inc (ix+00fh)		;7af6   ; el paso del vibrato
	cpl			;7af9   ; lo que falta hasta 15
	and 00fh		;7afa
	ld l,a			;7afc
	ld h,000h		;7afd
	ex de,hl			;7aff
	add hl,de			;7b00   ; se suma al periodo: baja un poco el tono
	ld (ix+012h),l		;7b01   ; el periodo que suena
	ld (ix+013h),h		;7b04   ; byte alto
	ret			;7b07
lee_partitura:		; La voz ha acabado la nota
	ld e,(ix+003h)		;7b08   ; por donde va leyendo
	ld d,(ix+004h)		;7b0b   ; byte alto
sigue_leyendo:		; Otro byte
	ld a,(de)			;7b0e
	inc de			;7b0f
	cp 0e0h		;7b10   ; E0 o mas: una orden
	jp nc,orden_de_partitura		;7b12
	bit 3,(ix+000h)		;7b15   ; periodos sueltos?
	jr nz,periodo_suelto		;7b19   ; periodos sueltos: sin tabla
	or a			;7b1b
	jp p,pon_duracion		;7b1c   ; menos de 80: es una duracion, con la nota de antes
	sub 080h		;7b1f   ; 80 es el silencio
	jr z,busca_periodo		;7b21
	add a,(ix+005h)		;7b23   ; el transporte
busca_periodo:		; Dos bytes por nota
	ld hl,07ceah		;7b26   ; Silencio y 72 notas
	ld c,a			;7b29
	ld b,000h		;7b2a
	add hl,bc			;7b2c   ; dos bytes por nota
	add hl,bc			;7b2d
	ld a,(hl)			;7b2e
	ld (ix+010h),a		;7b2f   ; el periodo de la nota
	inc hl			;7b32
	ld a,(hl)			;7b33
	ld (ix+011h),a		;7b34   ; byte alto
	bit 5,(ix+000h)		;7b37   ; deslizando?
	jr z,misma_duracion		;7b3b
	ld a,(de)			;7b3d
	inc de			;7b3e
	sub 080h		;7b3f   ; la nota a la que se desliza
	add a,(ix+005h)		;7b41   ; el transporte
	ld hl,07ceah		;7b44   ; Silencio y 72 notas
	ld c,a			;7b47
	ld b,000h		;7b48
	add hl,bc			;7b4a
	add hl,bc			;7b4b
	ld a,(hl)			;7b4c
	ld (ix+014h),a		;7b4d   ; el periodo al que se desliza
	inc hl			;7b50
	ld a,(hl)			;7b51
	ld (ix+015h),a		;7b52   ; byte alto
lee_duracion:		; Detras de la nota
	ld a,(de)			;7b55
tras_duracion:		; DE, lo siguiente
	inc de			;7b56
pon_duracion:		; Por el compas
	push de			;7b57
	ld h,a			;7b58
	ld e,(ix+002h)		;7b59   ; cuantas veces el compas
	call multiplica		;7b5c   ; HL = H x E
	pop de			;7b5f
	ld (ix+00ah),l		;7b60   ; lo que dura la nota
	ld (ix+00bh),h		;7b63   ; byte alto
nota_nueva:		; Las cuentas a cero
	xor a			;7b66
	ld (ix+00eh),a		;7b67   ; el paso de la lista de volumen
	ld (ix+00fh),a		;7b6a   ; el paso del vibrato
	ld (ix+003h),e		;7b6d   ; por donde va leyendo
	ld (ix+004h),d		;7b70   ; byte alto
	xor a			;7b73
	ld (ix+00ch),a		;7b74   ; los cuadros que lleva
	ld (ix+00dh),a		;7b77   ; byte alto
	ret			;7b7a
periodo_suelto:		; Dos bytes, el alto primero
	ld (ix+011h),a		;7b7b   ; byte alto
	ld a,(de)			;7b7e
	inc de			;7b7f
	ld (ix+010h),a		;7b80   ; el periodo de la nota
	bit 5,(ix+000h)		;7b83   ; deslizando?
	jr z,lee_duracion		;7b87
	ld a,(de)			;7b89
	inc de			;7b8a
	ld (ix+015h),a		;7b8b   ; byte alto
	ld a,(de)			;7b8e
	inc de			;7b8f
	ld (ix+014h),a		;7b90   ; el periodo al que se desliza
	jr lee_duracion		;7b93
misma_duracion:		; Si lo que sigue es otra nota, dura lo mismo
	ld a,(de)			;7b95
	or a			;7b96   ; otra nota detras?
	jp p,tras_duracion		;7b97   ; DE, lo siguiente
	jr nota_nueva		;7b9a
orden_de_partitura:		; E0 a EE
	ld hl,tras_orden		;7b9c
	push hl			;7b9f
	and 01fh		;7ba0   ; E0 es la 0
	ld hl,07bb3h		;7ba2   ; Quince rutinas
	ld c,a			;7ba5
	ld b,000h		;7ba6
	add hl,bc			;7ba8
	add hl,bc			;7ba9
	ld a,(hl)			;7baa
	inc hl			;7bab
	ld h,(hl)			;7bac
	ld l,a			;7bad
	jp (hl)			;7bae   ; a la rutina de la tabla
tras_orden:		; Lo siguiente
	inc de			;7baf
	jp sigue_leyendo		;7bb0   ; otro byte

; ----------------------------------------------------------------------
; DATOS ordenes_de_partitura: Quince rutinas
;   0x7bb3..0x7bd1  (30 bytes)
DATA_ordenes_de_partitura:
	defw 07bd1h,07bd6h,07c15h,07bdbh,07be2h	; 7bb3
	defw 07bech,07bf2h,07bf8h,07bfeh,07c04h	; 7bbd
	defw 07c3eh,07c59h,07c6ch,07be7h,07c0ah	; 7bc7

; ======================================================================
; CODIGO 0x7bd1..0x7ce6  (277 bytes)
; ======================================================================


orden_E0:		; El compas
	ld a,(de)			;7bd1
	ld (ix+002h),a		;7bd2   ; el compas
	ret			;7bd5
orden_E1:		; El volumen
	ld a,(de)			;7bd6
	ld (ix+008h),a		;7bd7   ; el volumen
	ret			;7bda
orden_E3:		; El mezclador, con ruido
	ld c,09ch		;7bdb
	call mezclador		;7bdd   ; C, al registro 7
	dec de			;7be0   ; no lleva numero
	ret			;7be1
orden_E4:		; La lista de volumen
	ld a,(de)			;7be2
	ld (ix+007h),a		;7be3   ; la lista de volumen
	ret			;7be6
orden_ED:		; El vibrato
	ld a,(de)			;7be7
	ld (ix+006h),a		;7be8   ; el vibrato
	ret			;7beb
orden_E5:		; Salta
	ex de,hl			;7bec
	ld e,(hl)			;7bed   ; la direccion que sigue
	inc hl			;7bee
	ld d,(hl)			;7bef
	dec de			;7bf0
	ret			;7bf1
orden_E6:		; Desde aqui, deslizando
	set 5,(ix+000h)		;7bf2   ; si: deslizando
	dec de			;7bf6
	ret			;7bf7
orden_E7:		; Deja de deslizar
	res 5,(ix+000h)		;7bf8   ; no: deslizando
	dec de			;7bfc
	ret			;7bfd
orden_E8:		; Periodos sueltos
	set 3,(ix+000h)		;7bfe   ; si: periodos sueltos
	dec de			;7c02
	ret			;7c03
orden_E9:		; Otra vez notas
	res 3,(ix+000h)		;7c04   ; no: periodos sueltos
	dec de			;7c08
	ret			;7c09
orden_EE:		; Fin, y empieza la musica 83
	call calla_canal		;7c0a   ; volumen 0
	pop hl			;7c0d
	pop hl			;7c0e
	ld bc,07e38h		;7c0f   ; Sonido 83, 3 voces
	jp musica		;7c12
orden_E2:		; Fin de la voz
	call calla_canal		;7c15   ; volumen 0
	xor a			;7c18
	ld (0e281h),a		;7c19   ; lo que manda el efecto que suena
	ld (ix+000h),a		;7c1c   ; las marcas de la voz
	ld a,(ix+001h)		;7c1f   ; la voz, libre
	and 003h		;7c22   ; el canal
	cp 001h		;7c24   ; que canal
	jr nz,voz_del_canal_c		;7c26
	ld hl,0e29eh		;7c28   ; la voz de musica del canal B
	jr destapa_musica		;7c2b
voz_del_canal_c:		; El otro
	ld hl,0e2bah		;7c2d   ; la voz de musica del canal C
destapa_musica:		; La musica de ese canal vuelve a oirse
	res 2,(hl)		;7c30
	cp 003h		;7c32   ; la del ruido deja el mezclador como estaba
	jr nz,fin_de_voz		;7c34
	ld c,0b8h		;7c36
	call mezclador		;7c38   ; C, al registro 7
fin_de_voz:		; Sale tambien de la que la llamo
	pop hl			;7c3b
	pop hl			;7c3c
	ret			;7c3d
orden_EA:		; Llama
	ld a,(de)			;7c3e
	ld c,a			;7c3f
	inc de			;7c40
	ld a,(de)			;7c41
	ld b,a			;7c42
	push bc			;7c43   ; a donde
	push ix		;7c44   ; la ficha de ahora, a salvo
	pop hl			;7c46
	dec (ix+009h)		;7c47   ; la pila de la voz
	ld c,(ix+009h)		;7c4a   ; la pila de la voz
	dec (ix+009h)		;7c4d   ; la pila de la voz
	ld b,000h		;7c50
	add hl,bc			;7c52
	ld (hl),d			;7c53   ; de donde
	dec hl			;7c54
	ld (hl),e			;7c55
	pop de			;7c56
	dec de			;7c57
	ret			;7c58
orden_EB:		; Vuelve
	push ix		;7c59   ; la ficha de ahora, a salvo
	pop hl			;7c5b
	ld c,(ix+009h)		;7c5c   ; la pila de la voz
	ld b,000h		;7c5f
	add hl,bc			;7c61
	ld e,(hl)			;7c62
	inc hl			;7c63
	ld d,(hl)			;7c64
	inc (ix+009h)		;7c65   ; la pila de la voz
	inc (ix+009h)		;7c68   ; la pila de la voz
	ret			;7c6b
orden_EC:		; Repite: cual cuenta, cuantas veces y desde donde
	ld a,(de)			;7c6c
	inc de			;7c6d
	add a,017h		;7c6e   ; sus dos cuentas, en la ficha de la voz
	ld c,a			;7c70
	ld b,000h		;7c71
	push ix		;7c73   ; la ficha de ahora, a salvo
	pop hl			;7c75
	add hl,bc			;7c76
	ld a,(hl)			;7c77
	or a			;7c78
	jr nz,una_menos		;7c79   ; ya estaba contando
	ld a,(de)			;7c7b
	ld (hl),a			;7c7c   ; empieza: cuantas veces
una_menos:		; Hasta cero
	inc de			;7c7d
	dec (hl)			;7c7e
	jp nz,orden_E5		;7c7f
	inc de			;7c82   ; se acabo: sigue adelante
	ret			;7c83
mezclador:		; C, al registro 7
	push de			;7c84
	ld e,c			;7c85   ; el valor
	ld a,007h		;7c86
	call escribe_psg		;7c88   ; si no la tapa un efecto
	pop de			;7c8b
	ret			;7c8c
registro_de:		; El de este canal
	ld a,(ix+001h)		;7c8d   ; el canal
	and 00fh		;7c90
	ld c,a			;7c92
	ld b,000h		;7c93
	add hl,bc			;7c95
	ld c,(hl)			;7c96   ; el registro
	ret			;7c97
calla_canal:		; Volumen 0
	ld hl,07a94h		;7c98   ; Volumen
	call registro_de		;7c9b   ; el de este canal
	ld a,c			;7c9e
	ld e,000h		;7c9f
escribe_psg:		; Si no la tapa un efecto
	bit 2,(ix+000h)		;7ca1   ; tapada?
	ret nz			;7ca5   ; un efecto suena por ese canal
	call 00093h		;7ca6   ; BIOS WRTPSG - Writes data to PSG-register
	di			;7ca9   ; que la interrupcion no toque la VRAM a la vez
	ret			;7caa
calla_todo:		; Las cinco voces y los tres volumenes
	push hl			;7cab
	push de			;7cac
	push bc			;7cad
	ld hl,0e282h		;7cae   ; la primera voz
	ld de,0e283h		;7cb1
	ld bc,00054h		;7cb4   ; las tres voces de la musica; el ultimo byte son las marcas de la primera de efectos
	ld (hl),000h		;7cb7   ; a cero
	ldir		;7cb9   ; todos iguales
	xor a			;7cbb
	ld (0e2f2h),a		;7cbc   ; la segunda voz de efectos
	pop bc			;7cbf
	pop de			;7cc0
	pop hl			;7cc1
volumenes_a_cero:		; Los tres
	push hl			;7cc2
	push bc			;7cc3
	push de			;7cc4
	ld b,003h		;7cc5   ; 3 veces
	ld a,008h		;7cc7
un_volumen:		; Uno
	ld e,000h		;7cc9
	push af			;7ccb   ; del 8 al 10
	call escribe_psg		;7ccc   ; si no la tapa un efecto
	pop af			;7ccf
	inc a			;7cd0
	djnz un_volumen		;7cd1
	pop de			;7cd3
	pop bc			;7cd4
	pop hl			;7cd5
	ret			;7cd6
resto_calla:		; Otra copia de volumenes_a_cero que no llama nadie
	ld b,003h		;7cd7   ; 3 veces
	ld a,008h		;7cd9
resto_calla_b:		; Uno
	ld e,000h		;7cdb
	push af			;7cdd
	call 00093h		;7cde   ; BIOS WRTPSG - Writes data to PSG-register
	pop af			;7ce1
	inc a			;7ce2
	djnz resto_calla_b		;7ce3
	ret			;7ce5

; ----------------------------------------------------------------------
; DATOS resto_sn76489: 9F BF DF FF: las cuatro ordenes que callan el chip de
;   sonido SN76489, que el MSX no lleva. No las lee nadie
;   0x7ce6..0x7cea  (4 bytes)
DATA_resto_sn76489:
	defb 09fh,0bfh,0dfh,0ffh	; 7ce6

; ----------------------------------------------------------------------
; DATOS periodos: Silencio y 72 notas: 1023 a 17
;   0x7cea..0x7d7c  (146 bytes)
DATA_periodos:
	defw 00000h,003ffh,003c7h,00390h,0035dh,0032dh,002ffh,002d4h	; 7cea
	defw 002abh,00285h,00261h,0023fh,0021eh,00200h,001e3h,001c8h	; 7cfa
	defw 001afh,00196h,00180h,0016ah,00156h,00143h,00130h,0011fh	; 7d0a
	defw 0010fh,00100h,000f2h,000e4h,000d7h,000cbh,000c0h,000b5h	; 7d1a
	defw 000abh,000a1h,00098h,00090h,00088h,00080h,00079h,00072h	; 7d2a
	defw 0006ch,00066h,00060h,0005bh,00055h,00051h,0004ch,00048h	; 7d3a
	defw 00044h,00040h,0003ch,00039h,00036h,00033h,00030h,0002dh	; 7d4a
	defw 0002bh,00028h,00026h,00024h,00022h,00020h,0001eh,0001ch	; 7d5a
	defw 0001bh,00019h,00018h,00017h,00015h,00014h,00013h,00012h	; 7d6a
	defw 00011h	; 7d7a

; ======================================================================
; CODIGO 0x7d7c..0x7d9b  (31 bytes)
; ======================================================================


multiplica:		; HL = H x E
	ld d,000h		;7d7c
	ld l,d			;7d7e
	ld b,008h		;7d7f   ; 8 veces
bit_multiplica:		; Uno
	add hl,hl			;7d81   ; por 2
	jr nc,sin_sumar		;7d82
	add hl,de			;7d84
sin_sumar:		; El siguiente
	djnz bit_multiplica		;7d85
	ret			;7d87
divide_8:		; A = HL / E
	ld b,008h		;7d88   ; 8 veces
bit_divide:		; Uno
	adc hl,hl		;7d8a
	ld a,h			;7d8c
	jr c,cabe		;7d8d
	cp e			;7d8f
	jr c,no_cabe		;7d90
cabe:		; Se resta
	sub e			;7d92
	ld h,a			;7d93
	or a			;7d94
no_cabe:		; El siguiente
	djnz bit_divide		;7d95
	ld a,l			;7d97
	rla			;7d98
	cpl			;7d99
	ret			;7d9a

; ----------------------------------------------------------------------
; DATOS ficha_81_titulo: Sonido 81, 3 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen.
;   0x7d9b..0x7db7  (28 bytes)

; ----------------------------------------------------------------------
; =====  Los sonidos: fichas y partituras  =====
; ----------------------------------------------------------------------
DATA_ficha_81_titulo:
	defb 003h	; 7d9b
	defb 080h,020h,004h,0b7h,07dh,000h,000h,001h,00fh	; 7d9c  . ..}....
	defb 080h,021h,004h,0d7h,07dh,000h,000h,001h,00eh	; 7da5  .!..}....
	defb 080h,022h,004h,0e3h,07dh,000h,000h,001h,00eh	; 7dae  ."..}....

; ----------------------------------------------------------------------
; DATOS partitura_81_1: Voz 1 del sonido 81
;   0x7db7..0x7dd7  (32 bytes)
DATA_partitura_81_1:
	defb 0a0h,002h,0a0h,004h,09dh,002h,0a2h,0a0h,09eh,09dh,080h,002h,09eh,004h,09bh,002h	; 7db7  ................
	defb 0a0h,004h,080h,0a0h,002h,0a0h,004h,09dh,002h,0a2h,0a0h,0a2h,0a4h,0a5h,004h,0e2h	; 7dc7  ................

; ----------------------------------------------------------------------
; DATOS partitura_81_2: Voz 2 del sonido 81
;   0x7dd7..0x7de3  (12 bytes)
DATA_partitura_81_2:
	defb 0eah,0deh,07eh,0eah,0e8h,07eh,0eah,0f2h,07eh,0a0h,004h,0e2h	; 7dd7  ..~..~..~...

; ----------------------------------------------------------------------
; DATOS partitura_81_3: Voz 3 del sonido 81
;   0x7de3..0x7def  (12 bytes)
DATA_partitura_81_3:
	defb 0eah,023h,07fh,0eah,02ch,07fh,0eah,035h,07fh,09dh,004h,0e2h	; 7de3  .#..,..5....

; ----------------------------------------------------------------------
; DATOS ficha_82_empieza_periodo_m: Sonido 82, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x7def..0x7e0b  (28 bytes)
DATA_ficha_82_empieza_periodo_m:
	defb 003h	; 7def
	defb 080h,020h,002h,00bh,07eh,000h,000h,008h,00eh	; 7df0  . ..~....
	defb 080h,021h,002h,01ah,07eh,000h,000h,008h,00dh	; 7df9  .!..~....
	defb 080h,022h,002h,029h,07eh,000h,000h,008h,00dh	; 7e02  .".)~....

; ----------------------------------------------------------------------
; DATOS partitura_82_1: Voz 1 del sonido 82
;   0x7e0b..0x7e1a  (15 bytes)
DATA_partitura_82_1:
	defb 099h,004h,09eh,0a0h,0a2h,009h,0a2h,003h,0a2h,004h,0a0h,09eh,0a5h,024h,0e2h	; 7e0b  .............$.

; ----------------------------------------------------------------------
; DATOS partitura_82_2: Voz 2 del sonido 82
;   0x7e1a..0x7e29  (15 bytes)
DATA_partitura_82_2:
	defb 096h,004h,09bh,09dh,09eh,009h,09eh,003h,09eh,004h,09dh,09bh,0a0h,024h,0e2h	; 7e1a  .............$.

; ----------------------------------------------------------------------
; DATOS partitura_82_3: Voz 3 del sonido 82
;   0x7e29..0x7e38  (15 bytes)
DATA_partitura_82_3:
	defb 091h,004h,096h,08dh,092h,009h,092h,003h,08fh,004h,08dh,08bh,08dh,024h,0eeh	; 7e29  .............$.

; ----------------------------------------------------------------------
; DATOS ficha_83_partido: Sonido 83, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x7e38..0x7e54  (28 bytes)
DATA_ficha_83_partido:
	defb 003h	; 7e38
	defb 080h,020h,005h,054h,07eh,000h,000h,001h,00dh	; 7e39  . .T~....
	defb 080h,021h,005h,0b7h,07eh,000h,000h,001h,00dh	; 7e42  .!..~....
	defb 080h,022h,005h,0fch,07eh,000h,000h,001h,00ch	; 7e4b  ."..~....

; ----------------------------------------------------------------------
; DATOS partitura_83_1: Voz 1 del sonido 83
;   0x7e54..0x7eb7  (99 bytes)
DATA_partitura_83_1:
	defb 099h,002h,099h,09dh,0a0h,004h,0a0h,002h,09eh,09dh,0ech,000h,003h,054h,07eh,0a0h	; 7e54  .............T~.
	defb 002h,0a0h,09eh,09eh,09dh,09dh,09bh,09bh,099h,099h,096h,099h,004h,099h,002h,099h	; 7e64  ................
	defb 099h,09bh,09bh,098h,09bh,004h,09bh,002h,09bh,09bh,09dh,09dh,099h,09dh,004h,09dh	; 7e74  ................
	defb 002h,0a0h,09dh,09eh,09dh,09bh,099h,004h,099h,002h,09dh,004h,09bh,008h,080h,002h	; 7e84  ................
	defb 09bh,09eh,0a0h,0a2h,004h,0a2h,002h,0a0h,004h,09eh,002h,0a2h,004h,0a0h,004h,0a0h	; 7e94  ................
	defb 002h,09eh,004h,09dh,002h,0a0h,004h,0a5h,002h,0a5h,0a0h,0a0h,09dh,09dh,0a0h,0a0h	; 7ea4  ................
	defb 0e5h,054h,07eh	; 7eb4

; ----------------------------------------------------------------------
; DATOS partitura_83_2: Voz 2 del sonido 83
;   0x7eb7..0x7efc  (69 bytes)
DATA_partitura_83_2:
	defb 0eah,0deh,07eh,0eah,0deh,07eh,0eah,0deh,07eh,0eah,0deh,07eh,0eah,0e8h,07eh,0eah	; 7eb7  ..~..~..~..~..~.
	defb 0f2h,07eh,0eah,0deh,07eh,0eah,0deh,07eh,0eah,0f2h,07eh,0eah,0e8h,07eh,0eah,0deh	; 7ec7  .~..~..~..~..~..
	defb 07eh,0eah,0deh,07eh,0e5h,0b7h,07eh,081h,004h,09dh,002h,08dh,081h,099h,08dh,09dh	; 7ed7  ~..~..~.........
	defb 0ebh,086h,004h,0a2h,002h,092h,086h,09eh,092h,0a2h,0ebh,088h,004h,0a4h,002h,094h	; 7ee7  ................
	defb 088h,0a0h,094h,0a4h,0ebh	; 7ef7

; ----------------------------------------------------------------------
; DATOS partitura_83_3: Voz 3 del sonido 83
;   0x7efc..0x7f3e  (66 bytes)
DATA_partitura_83_3:
	defb 0eah,023h,07fh,0eah,023h,07fh,0eah,023h,07fh,0eah,023h,07fh,0eah,02ch,07fh,0eah	; 7efc  .#..#..#..#..,..
	defb 035h,07fh,0eah,023h,07fh,0eah,023h,07fh,0eah,035h,07fh,0eah,02ch,07fh,0eah,023h	; 7f0c  5..#..#..5..,..#
	defb 07fh,0eah,023h,07fh,0e5h,0fch,07eh,080h,004h,0a0h,002h,080h,008h,0a0h,002h,0ebh	; 7f1c  ..#...~.........
	defb 080h,004h,0a5h,002h,080h,008h,0a5h,002h,0ebh,080h,004h,0a7h,002h,080h,008h,0a7h	; 7f2c  ................
	defb 002h,0ebh	; 7f3c

; ----------------------------------------------------------------------
; DATOS ficha_84_descanso_m: Sonido 84, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x7f3e..0x7f5a  (28 bytes)
DATA_ficha_84_descanso_m:
	defb 003h	; 7f3e
	defb 080h,020h,005h,05ah,07fh,0f4h,000h,001h,00fh	; 7f3f  . .Z.....
	defb 080h,021h,005h,0b1h,07fh,0f4h,000h,001h,00ah	; 7f48  .!.......
	defb 080h,022h,005h,0b6h,07fh,000h,000h,001h,00eh	; 7f51  .".......

; ----------------------------------------------------------------------
; DATOS partitura_84_1: Voz 1 del sonido 84
;   0x7f5a..0x7fb1  (87 bytes)
DATA_partitura_84_1:
	defb 080h,003h,0a1h,001h,0a3h,003h,0a1h,001h,0a6h,004h,0a6h,003h,0a6h,001h,080h,003h	; 7f5a  ................
	defb 0a1h,001h,0a3h,003h,0a1h,001h,0aah,004h,0aah,003h,0aah,001h,080h,003h,0a1h,001h	; 7f6a  ................
	defb 0a3h,003h,0a1h,001h,0a6h,004h,0a6h,003h,0a6h,001h,0a5h,003h,0a6h,005h,0a8h,008h	; 7f7a  ................
	defb 080h,003h,0a8h,001h,0a6h,003h,0a8h,001h,0aah,004h,0a8h,003h,0aah,001h,080h,003h	; 7f8a  ................
	defb 0a1h,001h,0a3h,003h,0a6h,001h,0aah,004h,0a8h,003h,0aah,001h,080h,003h,0a1h,001h	; 7f9a  ................
	defb 0a3h,003h,0a6h,001h,0a6h,011h,0e2h	; 7faa

; ----------------------------------------------------------------------
; DATOS partitura_84_2: Voz 2 del sonido 84
;   0x7fb1..0x7fb6  (5 bytes)
DATA_partitura_84_2:
	defb 080h,002h,0e5h,05ah,07fh	; 7fb1

; ----------------------------------------------------------------------
; DATOS partitura_84_3: Voz 3 del sonido 84
;   0x7fb6..0x7fcd  (23 bytes)
DATA_partitura_84_3:
	defb 084h,004h,088h,08bh,088h,0ech,000h,005h,0b6h,07fh,082h,004h,086h,089h,086h,089h	; 7fb6  ................
	defb 089h,003h,08bh,001h,08eh,011h,0e2h	; 7fc6

; ----------------------------------------------------------------------
; DATOS ficha_85_final: Sonido 85, 3 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen.
;   0x7fcd..0x7fe9  (28 bytes)
DATA_ficha_85_final:
	defb 003h	; 7fcd
	defb 080h,020h,005h,0e9h,07fh,000h,000h,002h,00fh	; 7fce  . .......
	defb 080h,021h,005h,000h,080h,000h,000h,002h,00ah	; 7fd7  .!.......
	defb 080h,022h,005h,005h,080h,000h,000h,001h,00eh	; 7fe0  .".......

; ----------------------------------------------------------------------
; DATOS partitura_85_1: Voz 1 del sonido 85
;   0x7fe9..0x8000  (23 bytes)
DATA_partitura_85_1:
	defb 080h,003h,0a1h,001h,09eh,003h,0a1h,001h,0a5h,004h,0a3h,003h,0a1h,001h,09ch,003h	; 7fe9  ................
	defb 09eh,001h,0a0h,003h,0a1h,009h,0e2h	; 7ff9

; ----------------------------------------------------------------------
; DATOS partitura_85_2: Voz 2 del sonido 85
;   0x8000..0x8005  (5 bytes)
DATA_partitura_85_2:
	defb 080h,002h,0e5h,0e9h,07fh	; 8000

; ----------------------------------------------------------------------
; DATOS partitura_85_3: Voz 3 del sonido 85
;   0x8005..0x8018  (19 bytes)
DATA_partitura_85_3:
	defb 084h,004h,088h,004h,08bh,004h,088h,003h,08bh,001h,089h,004h,08dh,003h,0e4h,002h	; 8005  ................
	defb 090h,009h,0e2h	; 8015

; ----------------------------------------------------------------------
; DATOS ficha_86_sin_uso_86: Sonido 86, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen. No lo pide
;   nadie
;   0x8018..0x802b  (19 bytes)
DATA_ficha_86_sin_uso_86:
	defb 002h	; 8018
	defb 088h,021h,001h,02bh,080h,003h,000h,004h,00dh	; 8019  .!.+.....
	defb 088h,023h,001h,032h,080h,003h,000h,004h,00eh	; 8022  .#.2.....

; ----------------------------------------------------------------------
; DATOS partitura_86_1: Voz 1 del sonido 86
;   0x802b..0x8032  (7 bytes)
DATA_partitura_86_1:
	defb 000h,040h,004h,000h,020h,020h,0e2h	; 802b

; ----------------------------------------------------------------------
; DATOS partitura_86_2: Voz 2 del sonido 86
;   0x8032..0x803a  (8 bytes)
DATA_partitura_86_2:
	defb 0e3h,000h,010h,004h,000h,004h,020h,0e2h	; 8032  ...... .

; ----------------------------------------------------------------------
; DATOS ficha_87_golpe_de_palo: Sonido 87, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x803a..0x804d  (19 bytes)
DATA_ficha_87_golpe_de_palo:
	defb 002h	; 803a
	defb 080h,021h,001h,04dh,080h,003h,000h,007h,00eh	; 803b  .!.M.....
	defb 088h,023h,001h,054h,080h,000h,000h,006h,00fh	; 8044  .#.T.....

; ----------------------------------------------------------------------
; DATOS partitura_87_1: Voz 1 del sonido 87
;   0x804d..0x8054  (7 bytes)
DATA_partitura_87_1:
	defb 09dh,002h,0e4h,005h,0a4h,01fh,0e2h	; 804d

; ----------------------------------------------------------------------
; DATOS partitura_87_2: Voz 2 del sonido 87
;   0x8054..0x8065  (17 bytes)
DATA_partitura_87_2:
	defb 0e3h,000h,000h,003h,0e6h,000h,028h,000h,008h,006h,0e7h,0e4h,005h,000h,006h,018h	; 8054  ......(.........
	defb 0e2h	; 8064

; ----------------------------------------------------------------------
; DATOS ficha_8A_portero: Sonido 8A, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x8065..0x8078  (19 bytes)
DATA_ficha_8A_portero:
	defb 002h	; 8065
	defb 088h,021h,001h,078h,080h,000h,000h,007h,00eh	; 8066  .!.x.....
	defb 088h,022h,001h,07ch,080h,000h,000h,007h,00fh	; 806f  .".|.....

; ----------------------------------------------------------------------
; DATOS partitura_8A_1: Voz 1 del sonido 8A
;   0x8078..0x807c  (4 bytes)
DATA_partitura_8A_1:
	defb 000h,060h,008h,0e2h	; 8078

; ----------------------------------------------------------------------
; DATOS partitura_8A_2: Voz 2 del sonido 8A
;   0x807c..0x8080  (4 bytes)
DATA_partitura_8A_2:
	defb 000h,0a0h,008h,0e2h	; 807c

; ----------------------------------------------------------------------
; DATOS ficha_8B_choque: Sonido 8B, 2 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen.
;   0x8080..0x8093  (19 bytes)
DATA_ficha_8B_choque:
	defb 002h	; 8080
	defb 0a8h,021h,001h,093h,080h,000h,000h,002h,00fh	; 8081  .!.......
	defb 0a8h,022h,001h,0aeh,080h,000h,000h,002h,00fh	; 808a  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8B_1: Voz 1 del sonido 8B
;   0x8093..0x80ae  (27 bytes)
DATA_partitura_8B_1:
	defb 001h,080h,001h,000h,002h,0e1h,00eh,001h,090h,001h,010h,003h,0e1h,00ch,001h,0a0h	; 8093  ................
	defb 001h,020h,004h,0e1h,009h,001h,0b0h,001h,030h,006h,0e2h	; 80a3  . ......0..

; ----------------------------------------------------------------------
; DATOS partitura_8B_2: Voz 2 del sonido 8B
;   0x80ae..0x80c9  (27 bytes)
DATA_partitura_8B_2:
	defb 001h,060h,000h,0e0h,002h,0e1h,00eh,001h,070h,000h,0f0h,003h,0e1h,00ch,001h,080h	; 80ae  .`......p.......
	defb 001h,000h,004h,0e1h,009h,001h,090h,001h,010h,006h,0e2h	; 80be  ...........

; ----------------------------------------------------------------------
; DATOS ficha_8C_rebote: Sonido 8C, 2 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen.
;   0x80c9..0x80dc  (19 bytes)
DATA_ficha_8C_rebote:
	defb 002h	; 80c9
	defb 080h,021h,001h,0dch,080h,0fdh,000h,004h,00fh	; 80ca  .!.......
	defb 080h,022h,001h,0dfh,080h,0fdh,000h,004h,00fh	; 80d3  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8C_1: Voz 1 del sonido 8C
;   0x80dc..0x80df  (3 bytes)
DATA_partitura_8C_1:
	defb 094h,018h,0e2h	; 80dc

; ----------------------------------------------------------------------
; DATOS partitura_8C_2: Voz 2 del sonido 8C
;   0x80df..0x80e4  (5 bytes)
DATA_partitura_8C_2:
	defb 080h,001h,099h,017h,0e2h	; 80df

; ----------------------------------------------------------------------
; DATOS ficha_8E_bocina: Sonido 8E, 2 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen.
;   0x80e4..0x80f7  (19 bytes)
DATA_ficha_8E_bocina:
	defb 002h	; 80e4
	defb 0a8h,021h,001h,0f7h,080h,0fdh,000h,006h,00eh	; 80e5  .!.......
	defb 0a8h,022h,001h,008h,081h,0fdh,000h,006h,00eh	; 80ee  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8E_1: Voz 1 del sonido 8E
;   0x80f7..0x8108  (17 bytes)
DATA_partitura_8E_1:
	defb 000h,080h,000h,060h,004h,0e7h,0e4h,000h,000h,060h,040h,0e4h,007h,000h,060h,010h	; 80f7  ...`.....`@...`.
	defb 0e2h	; 8107

; ----------------------------------------------------------------------
; DATOS partitura_8E_2: Voz 2 del sonido 8E
;   0x8108..0x8119  (17 bytes)
DATA_partitura_8E_2:
	defb 000h,08dh,000h,06dh,004h,0e7h,0e4h,000h,000h,06dh,040h,0e4h,007h,000h,06dh,010h	; 8108  ...m.....m@...m.
	defb 0e2h	; 8118

; ----------------------------------------------------------------------
; DATOS ficha_88_fin_de_periodo: Sonido 88, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x8119..0x8135  (28 bytes)
DATA_ficha_88_fin_de_periodo:
	defb 003h	; 8119
	defb 088h,020h,001h,035h,081h,000h,000h,006h,00eh	; 811a  . .5.....
	defb 088h,021h,001h,03eh,081h,000h,000h,006h,00eh	; 8123  .!.>.....
	defb 088h,022h,001h,047h,081h,000h,000h,006h,00eh	; 812c  .".G.....

; ----------------------------------------------------------------------
; DATOS partitura_88_1: Voz 1 del sonido 88
;   0x8135..0x813e  (9 bytes)
DATA_partitura_88_1:
	defb 002h,0a0h,040h,0e4h,007h,002h,0a0h,010h,0e2h	; 8135  ..@......

; ----------------------------------------------------------------------
; DATOS partitura_88_2: Voz 2 del sonido 88
;   0x813e..0x8147  (9 bytes)
DATA_partitura_88_2:
	defb 002h,060h,040h,0e4h,007h,002h,060h,010h,0e2h	; 813e  .`@...`..

; ----------------------------------------------------------------------
; DATOS partitura_88_3: Voz 3 del sonido 88
;   0x8147..0x8150  (9 bytes)
DATA_partitura_88_3:
	defb 001h,0e0h,040h,0e4h,007h,001h,0e0h,010h,0e2h	; 8147  ..@......

; ----------------------------------------------------------------------
; DATOS ficha_89_el_publico: Sonido 89, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x8150..0x816c  (28 bytes)
DATA_ficha_89_el_publico:
	defb 003h	; 8150
	defb 0a8h,020h,001h,06ch,081h,000h,000h,009h,00ah	; 8151  . .l.....
	defb 0a8h,021h,001h,08fh,081h,000h,000h,009h,006h	; 815a  .!.......
	defb 0a8h,023h,001h,0b2h,081h,000h,000h,009h,00eh	; 8163  .#.......

; ----------------------------------------------------------------------
; DATOS partitura_89_1: Voz 1 del sonido 89
;   0x816c..0x818f  (35 bytes)
DATA_partitura_89_1:
	defb 002h,040h,001h,090h,010h,0e4h,000h,001h,090h,001h,0c0h,020h,001h,0c0h,001h,090h	; 816c  .@......... ....
	defb 020h,0ech,000h,002h,073h,081h,001h,090h,001h,060h,020h,0e4h,003h,001h,060h,001h	; 817c   ...s....` ...`.
	defb 090h,010h,0e2h	; 818c

; ----------------------------------------------------------------------
; DATOS partitura_89_2: Voz 2 del sonido 89
;   0x818f..0x81b2  (35 bytes)
DATA_partitura_89_2:
	defb 000h,040h,000h,010h,010h,0e4h,000h,000h,010h,000h,020h,020h,000h,020h,000h,010h	; 818f  .@........  . ..
	defb 020h,0ech,000h,002h,096h,081h,000h,010h,000h,020h,020h,0e4h,003h,000h,020h,000h	; 819f   ........  ... .
	defb 080h,010h,0e2h	; 81af

; ----------------------------------------------------------------------
; DATOS partitura_89_3: Voz 3 del sonido 89
;   0x81b2..0x81d6  (36 bytes)
DATA_partitura_89_3:
	defb 0e3h,000h,020h,000h,011h,020h,0e4h,000h,000h,011h,000h,00dh,010h,000h,011h,000h	; 81b2  .. .. ..........
	defb 00dh,010h,0ech,000h,004h,0bah,081h,000h,011h,000h,014h,020h,0e4h,003h,000h,014h	; 81c2  ........... ....
	defb 000h,016h,010h,0e2h	; 81d2

; ----------------------------------------------------------------------
; DATOS ficha_8F_silbato: Sonido 8F, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen.
;   0x81d6..0x81e9  (19 bytes)
DATA_ficha_8F_silbato:
	defb 002h	; 81d6
	defb 0a8h,021h,001h,0e9h,081h,000h,000h,006h,00eh	; 81d7  .!.......
	defb 0a8h,022h,001h,0fch,081h,000h,000h,006h,00eh	; 81e0  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8F_1: Voz 1 del sonido 8F
;   0x81e9..0x81fc  (19 bytes)
DATA_partitura_8F_1:
	defb 000h,040h,000h,030h,006h,0e7h,0edh,001h,0e4h,000h,000h,030h,030h,0e4h,007h,000h	; 81e9  .@.0.......00...
	defb 030h,010h,0e2h	; 81f9

; ----------------------------------------------------------------------
; DATOS partitura_8F_2: Voz 2 del sonido 8F
;   0x81fc..0x820f  (19 bytes)
DATA_partitura_8F_2:
	defb 000h,034h,000h,02dh,006h,0e7h,0edh,001h,0e4h,000h,000h,02dh,030h,0e4h,007h,000h	; 81fc  .4.-.......-0...
	defb 02dh,010h,0e2h	; 820c

; ----------------------------------------------------------------------
; DATOS ficha_8D_sin_uso_8D: Sonido 8D, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen. No lo pide
;   nadie
;   0x820f..0x8222  (19 bytes)
DATA_ficha_8D_sin_uso_8D:
	defb 002h	; 820f
	defb 088h,021h,001h,022h,082h,000h,000h,007h,00eh	; 8210  .!.".....
	defb 088h,023h,001h,02fh,082h,0fdh,000h,007h,00fh	; 8219  .#./.....

; ----------------------------------------------------------------------
; DATOS partitura_8D_1: Voz 1 del sonido 8D
;   0x8222..0x822f  (13 bytes)
DATA_partitura_8D_1:
	defb 003h,0f0h,002h,003h,080h,003h,003h,0f0h,002h,003h,080h,020h,0e2h	; 8222  ........... .

; ----------------------------------------------------------------------
; DATOS partitura_8D_2: Voz 2 del sonido 8D
;   0x822f..0x823d  (14 bytes)
DATA_partitura_8D_2:
	defb 0e3h,000h,008h,002h,000h,030h,003h,000h,020h,002h,000h,090h,020h,0e2h	; 822f  .....0.. ... .

; ----------------------------------------------------------------------
; DATOS donde_listas_de_volumen: Diez listas
;   0x823d..0x8251  (20 bytes)
DATA_donde_listas_de_volumen:
	defw 08251h,08258h,08262h,0826ah,08277h	; 823d
	defw 0827eh,08281h,08286h,0828fh,08294h	; 8247

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_1: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8251..0x8258  (7 bytes)
DATA_lista_de_volumen_1:
	defb 0ffh,0eeh,0dch,0bah,0a9h,088h,001h	; 8251

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_2: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8258..0x8262  (10 bytes)
DATA_lista_de_volumen_2:
	defb 0deh,0ffh,0eeh,0ddh,0cch,0bbh,0bbh,0aah,0aah,001h	; 8258  ..........

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_3: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8262..0x826a  (8 bytes)
DATA_lista_de_volumen_3:
	defb 0ffh,0eeh,0dbh,0a9h,075h,043h,021h,002h	; 8262  ....uC!.

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_4: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x826a..0x8277  (13 bytes)
DATA_lista_de_volumen_4:
	defb 0ffh,0eeh,0dch,0bbh,0a9h,098h,087h,077h,076h,065h,043h,021h,002h	; 826a  .......wveC!.

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_5: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8277..0x827e  (7 bytes)
DATA_lista_de_volumen_5:
	defb 0ffh,0edh,0b9h,075h,043h,021h,002h	; 8277

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_6: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x827e..0x8281  (3 bytes)
DATA_lista_de_volumen_6:
	defb 0ceh,0ffh,001h	; 827e

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_7: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8281..0x8286  (5 bytes)
DATA_lista_de_volumen_7:
	defb 0ffh,0c8h,064h,021h,002h	; 8281

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_8: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8286..0x828f  (9 bytes)
DATA_lista_de_volumen_8:
	defb 0deh,0ffh,0edh,0dch,0bbh,0aah,099h,088h,001h	; 8286  .........

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_9: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x828f..0x8294  (5 bytes)
DATA_lista_de_volumen_9:
	defb 089h,0bch,0efh,0ffh,001h	; 828f

; ----------------------------------------------------------------------
; DATOS lista_de_volumen_10: Dos valores por byte: 0, repite; 1, se queda; 2,
;   silencio; de 3 a F, volumen
;   0x8294..0x8296  (2 bytes)
DATA_lista_de_volumen_10:
	defb 0fch,000h	; 8294

; ----------------------------------------------------------------------
; DATOS donde_vibratos: Una lista
;   0x8296..0x8298  (2 bytes)
DATA_donde_vibratos:
	defw 08298h	; 8296  -> DATA_vibrato_1

; ----------------------------------------------------------------------
; DATOS vibrato_1: Correcciones del periodo, dos por byte: ninguna partitura
;   lo pide
;   0x8298..0x829b  (3 bytes)
DATA_vibrato_1:
	defb 0fdh,000h,0ffh	; 8298

; ======================================================================
; CODIGO 0x829b..0x84ea  (591 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Los graficos y el VDP  =====
; ----------------------------------------------------------------------
prepara_pantalla:		; Los registros, la VRAM a cero y los graficos del titulo
	call pausa_larga		;829b   ; dos veces 65.535 vueltas
	call lee_estado		;829e   ; lee el estado del VDP
	call registros_del_vdp		;82a1   ; los ocho registros
	ld hl,00000h		;82a4
	ld bc,04000h		;82a7   ; los 16 KB
	sub a			;82aa
	call llena_vram		;82ab   ; todo a cero
	call graficos_del_titulo		;82ae   ; letras y rotulo del titulo, en los tres tercios
	ld hl,0a3c3h		;82b1   ; Comprimido
	ld de,01800h		;82b4   ; sprites
	ld bc,00800h		;82b7   ; 2048 bytes
	call despliega		;82ba
	ld hl,03800h		;82bd   ; la tabla de nombres, con espacios
	ld bc,00300h		;82c0
	ld a,020h		;82c3
	call llena_vram		;82c5
	ld hl,03b00h		;82c8   ; los sprites, fuera de la pantalla
	ld bc,00080h		;82cb
	ld a,0f0h		;82ce
	call llena_vram		;82d0
	jp calla_al_vdp		;82d3   ; registro 1 = C2
graficos_del_titulo:		; Letras y rotulo del titulo, en los tres tercios
	ld hl,09200h		;82d6   ; los dibujos, comprimidos
	ld de,00000h		;82d9   ; dibujos del tercio 1, desde el 00
	ld bc,00800h		;82dc   ; 2048 bytes
	call despliega		;82df
	ld hl,09200h		;82e2   ; Comprimido
	ld de,00800h		;82e5   ; dibujos del tercio 2, desde el 00
	ld bc,00800h		;82e8   ; 2048 bytes
	call despliega		;82eb
	ld hl,09200h		;82ee   ; Comprimido
	ld de,01000h		;82f1   ; dibujos del tercio 3, desde el 00
	ld bc,00800h		;82f4   ; 2048 bytes
	call despliega		;82f7
	ld hl,09d61h		;82fa   ; y los colores
	ld de,02000h		;82fd   ; colores del tercio 1, desde el 00
	ld bc,00800h		;8300   ; 2048 bytes
	call despliega		;8303
	ld hl,09d61h		;8306   ; Comprimido
	ld de,02800h		;8309   ; colores del tercio 2, desde el 00
	ld bc,00800h		;830c   ; 2048 bytes
	call despliega		;830f
	ld hl,09d61h		;8312   ; Comprimido
	ld de,03000h		;8315   ; colores del tercio 3, desde el 00
	ld bc,00800h		;8318   ; 2048 bytes
	jp despliega		;831b
graficos_de_la_pista:		; La pista, las letras y el publico, en los tres tercios
	ld hl,09691h		;831e   ; los dibujos, comprimidos
	ld de,00000h		;8321   ; dibujos del tercio 1, desde el 00
	ld bc,00800h		;8324   ; 2048 bytes
	call despliega		;8327
	ld hl,09691h		;832a   ; Comprimido
	ld de,00800h		;832d   ; dibujos del tercio 2, desde el 00
	ld bc,00800h		;8330   ; 2048 bytes
	call despliega		;8333
	ld hl,09691h		;8336   ; Comprimido
	ld de,01000h		;8339   ; dibujos del tercio 3, desde el 00
	ld bc,00800h		;833c   ; 2048 bytes
	call despliega		;833f
	ld hl,09fe3h		;8342   ; y los colores
	ld de,02000h		;8345   ; colores del tercio 1, desde el 00
	ld bc,00800h		;8348   ; 2048 bytes
	call despliega		;834b
	ld hl,09fe3h		;834e   ; Comprimido
	ld de,02800h		;8351   ; colores del tercio 2, desde el 00
	ld bc,00800h		;8354   ; 2048 bytes
	call despliega		;8357
	ld hl,09fe3h		;835a   ; Comprimido
	ld de,03000h		;835d   ; colores del tercio 3, desde el 00
	ld bc,00800h		;8360   ; 2048 bytes
	jp despliega		;8363
sube_sprites:		; Treinta sprites
	ld de,03b00h		;8366   ; los sprites
	ld hl,0e180h		;8369   ; los sprites del primero
	ld bc,00078h		;836c   ; 30 x 4 bytes
	jp a_vram		;836f
sube_sprites_al_reves:		; Los mismos, del ultimo al primero
	ld hl,0e180h		;8372   ; los sprites del primero
	ld de,03b74h		;8375   ; el ultimo sprite
	ld b,01eh		;8378   ; del 29 al 0
sube_un_sprite:		; Cuatro bytes
	push bc			;837a
	ld bc,00004h		;837b   ; 4 bytes
	call a_vram		;837e
	push de			;8381
	ld de,0fffch		;8382
	add hl,de			;8385   ; cuatro mas atras
	pop de			;8386
	pop bc			;8387
	ex de,hl			;8388
	djnz sube_un_sprite		;8389
	ret			;838b
tecla_stop:		; STOP para y reanuda; en el titulo y en la demostracion no hace nada
	ld a,(0e031h)		;838c   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and a			;838f
	jr z,mira_stop		;8390
	xor a			;8392
	ld (0e01dh),a		;8393   ; la pausa
	ld (0e01eh),a		;8396   ; el rebote de STOP
	ret			;8399
mira_stop:		; Solo el cambio cuenta
	ld a,007h		;839a   ; la fila 7 del teclado
	call 00141h		;839c   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;839f
	and 010h		;83a0   ; STOP
	ld c,a			;83a2
	ld a,(0e05ch)		;83a3   ; STOP en el cuadro de antes
	xor c			;83a6   ; ha cambiado?
	ld a,c			;83a7
	ld (0e05ch),a		;83a8   ; STOP en el cuadro de antes
	jr z,stop_estable		;83ab
	ld a,003h		;83ad   ; tres cuadros para que no rebote
	ld (0e01eh),a		;83af   ; el rebote de STOP
	ret			;83b2
stop_estable:		; Se ha quedado asi?
	ld a,(0e01eh)		;83b3   ; el rebote de STOP
	or a			;83b6
	ret z			;83b7
	dec a			;83b8
	ld (0e01eh),a		;83b9   ; el rebote de STOP
	ret nz			;83bc
	ld a,(0e05ch)		;83bd   ; STOP en el cuadro de antes
	or a			;83c0
	ret z			;83c1
	ld a,(0e01dh)		;83c2   ; cambia de parado a en marcha
	cpl			;83c5
	ld (0e01dh),a		;83c6   ; la pausa
	ret			;83c9
pausa:		; Calla y espera
	ld a,(0e01dh)		;83ca   ; la pausa
	and a			;83cd
	ret z			;83ce
	call volumenes_a_cero		;83cf
en_pausa:		; Hasta otra vez STOP
	ei			;83d2   ; ya puede
	ld a,(0e01dh)		;83d3   ; la pausa
	and a			;83d6
	jr nz,en_pausa		;83d7
	di			;83d9   ; que la interrupcion no toque la VRAM a la vez
	ret			;83da
lee_mandos:		; L, el jugador 1; H, el 2. Bits: 0 arriba, 1 abajo, 2 izquierda, 3 derecha, 4 boton A, 5 boton B, 6 tecla 1 o 2
	ld a,00fh		;83db   ; el registro 15 del PSG: que mando se lee
	out (0a0h),a		;83dd
	in a,(0a2h)		;83df
	and 0afh		;83e1
	or 003h		;83e3   ; el mando 1
	out (0a1h),a		;83e5
	ld a,00eh		;83e7
	out (0a0h),a		;83e9
	in a,(0a2h)		;83eb
	cpl			;83ed
	and 03fh		;83ee   ; a 1, apretado
	ld l,a			;83f0
	ld a,00fh		;83f1
	out (0a0h),a		;83f3
	in a,(0a2h)		;83f5
	and 0dfh		;83f7   ; el mando 2
	or 04ch		;83f9
	out (0a1h),a		;83fb
	ld a,00eh		;83fd   ; el registro 14: el mando
	out (0a0h),a		;83ff
	in a,(0a2h)		;8401
	cpl			;8403
	and 03fh		;8404
	ld h,a			;8406
	ld a,008h		;8407   ; la fila 8 del teclado
	call 00141h		;8409   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 0,a		;840c   ; espacio
	jr nz,cursor_derecha		;840e
	set 5,l		;8410   ; es el boton B del 1
cursor_derecha:		; Derecha
	rla			;8412
	jr c,cursor_abajo		;8413
	set 3,l		;8415   ; jugador 1: derecha
cursor_abajo:		; Abajo
	rla			;8417
	jr c,cursor_arriba		;8418
	set 1,l		;841a   ; jugador 1: abajo
cursor_arriba:		; Arriba
	rla			;841c
	jr c,cursor_izquierda		;841d
	set 0,l		;841f   ; jugador 1: arriba
cursor_izquierda:		; Izquierda
	rla			;8421
	jr c,teclas_del_dos		;8422
	set 2,l		;8424   ; jugador 1: izquierda
teclas_del_dos:		; Las del jugador 2
	ld a,007h		;8426
	call 00141h		;8428   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 3,a		;842b   ; TAB: boton B del 2
	jr nz,tecla_ctrl		;842d
	set 5,h		;842f   ; jugador 2: boton B: tirar
tecla_ctrl:		; CTRL: boton A del 2
	ld a,006h		;8431
	call 00141h		;8433   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;8436
	jr nz,tecla_graph		;8438
	set 4,h		;843a   ; jugador 2: boton A: pasar
tecla_graph:		; GRAPH: boton A del 1
	bit 2,a		;843c
	jr nz,tecla_x		;843e
	set 4,l		;8440   ; jugador 1: boton A: pasar
tecla_x:		; X: abajo
	ld a,005h		;8442
	call 00141h		;8444   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 5,a		;8447
	jr nz,tecla_s		;8449
	set 1,h		;844b   ; jugador 2: abajo
tecla_s:		; S: izquierda
	rra			;844d
	jr c,tecla_f		;844e
	set 2,h		;8450   ; jugador 2: izquierda
tecla_f:		; F: derecha
	ld a,003h		;8452
	call 00141h		;8454   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 3,a		;8457
	jr nz,tecla_e		;8459
	set 3,h		;845b   ; jugador 2: derecha
tecla_e:		; E: arriba
	bit 2,a		;845d
	jr nz,teclas_1_y_2		;845f
	set 0,h		;8461   ; jugador 2: arriba
	ret			;8463   ; con la E apretada no se miran el 1 ni el 2
teclas_1_y_2:		; El 1 y el 2
	ld a,000h		;8464
	call 00141h		;8466   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;8469
	jr nz,tecla_2		;846b
	set 6,l		;846d   ; jugador 1: la tecla 1 o 2
tecla_2:		; El 2
	bit 2,a		;846f
	ret nz			;8471
	set 6,h		;8472   ; jugador 2: la tecla 1 o 2
	ret			;8474
pausa_larga:		; Dos veces 65.535 vueltas: algo mas de un segundo
	ld b,002h		;8475   ; 2 veces
pausa_larga_una:		; Una
	ld de,0ffffh		;8477
pausa_vuelta_corta:		; 65.535
	dec de			;847a
	ld a,d			;847b
	or e			;847c
	jr nz,pausa_vuelta_corta		;847d
	djnz pausa_larga_una		;847f
	ret			;8481
espera_cuadro:		; Hasta que la interrupcion diga que ha pasado
	ld hl,0e015h		;8482   ; el aviso de cuadro hecho
	ld (hl),000h		;8485
espera_marca:		; Lo pone 0x4296
	ld a,(hl)			;8487
	or a			;8488
	jr z,espera_marca		;8489
	ret			;848b
calla_al_vdp:		; Registro 1 = C2: pantalla encendida y sin interrupciones
	push af			;848c
	ld a,0c2h		;848d
	push bc			;848f
	ld bc,(00006h)		;8490   ; los puertos del VDP, como los da la BIOS
	inc bc			;8494   ; el de las ordenes
	out (c),a		;8495   ; una orden al VDP
	ld a,081h		;8497
	out (c),a		;8499   ; una orden al VDP
	pop bc			;849b
	pop af			;849c
	ret			;849d
enciende:		; Registro 1 = E2: pantalla encendida y con interrupciones
	push af			;849e
	ld a,0e2h		;849f
	push bc			;84a1
	ld bc,(00006h)		;84a2   ; los puertos del VDP, como los da la BIOS
	inc bc			;84a6   ; el de las ordenes
	out (c),a		;84a7   ; una orden al VDP
	ld a,081h		;84a9
	out (c),a		;84ab   ; una orden al VDP
	pop bc			;84ad
	pop af			;84ae
	ret			;84af
apaga_todo:		; Registro 1 = 82: pantalla apagada y sin interrupciones
	push af			;84b0
	ld a,082h		;84b1
	push bc			;84b3
	ld bc,(00006h)		;84b4   ; los puertos del VDP, como los da la BIOS
	inc bc			;84b8   ; el de las ordenes
	out (c),a		;84b9   ; una orden al VDP
	ld a,081h		;84bb
	out (c),a		;84bd   ; una orden al VDP
	pop bc			;84bf
	pop af			;84c0
	ret			;84c1
llena_vram:		; HL: donde; BC, cuantos; A, con que
	push de			;84c2
	ld d,a			;84c3
	call pon_direccion_vram		;84c4
	ex (sp),hl			;84c7   ; da tiempo al VDP
	ex (sp),hl			;84c8
llena_uno:		; Uno
	ld a,d			;84c9
	push bc			;84ca
	ld bc,(00006h)		;84cb   ; los puertos del VDP, como los da la BIOS
	out (c),a		;84cf   ; a la VRAM
	pop bc			;84d1
	dec bc			;84d2
	ld a,b			;84d3
	or c			;84d4
	jr nz,llena_uno		;84d5
	pop de			;84d7
	ret			;84d8
registros_del_vdp:		; Los ocho
	ld hl,084eah		;84d9   ; SCREEN 2
	ld c,000h		;84dc
	ld e,008h		;84de
un_registro:		; Uno
	ld b,(hl)			;84e0
	call pon_registro		;84e1
	inc hl			;84e4
	inc c			;84e5
	dec e			;84e6
	jr nz,un_registro		;84e7
	ret			;84e9

; ----------------------------------------------------------------------
; DATOS valores_del_vdp: SCREEN 2: nombres en 3800, colores en 2000, dibujos
;   en 0000, sprites en 3B00 y sus dibujos en 1800, de 16 x 16
;   0x84ea..0x84f2  (8 bytes)
DATA_valores_del_vdp:
	defb 002h,080h,00eh,0ffh,003h,076h,003h,0f0h	; 84ea  .....v..

; ======================================================================
; CODIGO 0x84f2..0x8897  (933 bytes)
; ======================================================================


resto_lee_direccion:		; La VRAM, para leer: solo la usa resto_lee_vram
	push bc			;84f2
	ld bc,(00006h)		;84f3   ; los puertos del VDP, como los da la BIOS
	inc bc			;84f7   ; el de las ordenes
	ld a,l			;84f8
	out (c),a		;84f9   ; una orden al VDP
	ld a,h			;84fb
	and 03fh		;84fc
	out (c),a		;84fe   ; una orden al VDP
	pop bc			;8500
	ret			;8501
pon_direccion_vram:		; HL: la VRAM, para escribir
	push af			;8502
	ld a,l			;8503
	push bc			;8504
	ld bc,(00006h)		;8505   ; los puertos del VDP, como los da la BIOS
	inc bc			;8509   ; el de las ordenes
	out (c),a		;850a   ; una orden al VDP
	ld a,h			;850c
	and 03fh		;850d
	or 040h		;850f
	out (c),a		;8511   ; una orden al VDP
	pop bc			;8513
	pop af			;8514
	ret			;8515
pon_registro:		; C: cual; B: con que
	push hl			;8516
	push bc			;8517
	ld a,b			;8518
	push bc			;8519
	ld bc,(00006h)		;851a   ; los puertos del VDP, como los da la BIOS
	inc bc			;851e   ; el de las ordenes
	out (c),a		;851f   ; una orden al VDP
	pop bc			;8521
	ld a,c			;8522
	or 080h		;8523
	push bc			;8525
	ld bc,(00006h)		;8526   ; los puertos del VDP, como los da la BIOS
	inc bc			;852a   ; el de las ordenes
	out (c),a		;852b   ; una orden al VDP
	pop bc			;852d
	pop bc			;852e
	pop hl			;852f
	ret			;8530
lee_estado:		; El estado del VDP
	push bc			;8531
	ld bc,(00006h)		;8532   ; los puertos del VDP, como los da la BIOS
	inc bc			;8536   ; el de las ordenes
	in a,(c)		;8537   ; del VDP
	pop bc			;8539
	ret			;853a
a_vram:		; HL: la ROM; DE: la VRAM; BC, cuantos
	ex de,hl			;853b
	call pon_direccion_vram		;853c
	ex (sp),hl			;853f   ; da tiempo al VDP
	ex (sp),hl			;8540
vuelca:		; BC bytes de DE a la VRAM
	ld a,(de)			;8541
	push bc			;8542
	ld bc,(00006h)		;8543   ; los puertos del VDP, como los da la BIOS
	out (c),a		;8547   ; a la VRAM
	pop bc			;8549
	inc de			;854a
	dec bc			;854b
	ld a,b			;854c
	or c			;854d
	jr nz,vuelca		;854e
	ret			;8550
un_caracter:		; A, a HL
	push af			;8551
	call pon_direccion_vram		;8552
	ex (sp),hl			;8555   ; da tiempo al VDP
	ex (sp),hl			;8556
	pop af			;8557
	push bc			;8558
	ld bc,(00006h)		;8559   ; los puertos del VDP, como los da la BIOS
	out (c),a		;855d   ; a la VRAM
	pop bc			;855f
	ret			;8560
resto_lee_vram:		; Lee un byte de la VRAM: no la llama nadie
	call resto_lee_direccion		;8561   ; la VRAM, para leer
	ex (sp),hl			;8564   ; da tiempo al VDP
	ex (sp),hl			;8565
	push bc			;8566
	ld bc,(00006h)		;8567   ; los puertos del VDP, como los da la BIOS
	in a,(c)		;856b   ; del VDP
	pop bc			;856d
	ret			;856e
fuera_fichas:		; Las fichas a cero, los sprites fuera y los porteros sin sitio
	ld hl,0e080h		;856f   ; la ficha del primer jugador
	ld de,0e081h		;8572
	ld bc,001ffh		;8575
	ld (hl),000h		;8578   ; a cero
	ldir		;857a   ; todos iguales
	ld hl,0e180h		;857c   ; los sprites del primero
	ld de,0e181h		;857f
	ld bc,0007fh		;8582
	ld (hl),0f0h		;8585
	ldir		;8587   ; todos iguales
	ld hl,0e043h		;8589   ; el portero de la izquierda
	ld de,0e044h		;858c   ; la altura del portero de la izquierda
	ld bc,0000fh		;858f
	ld (hl),000h		;8592   ; a cero
	ldir		;8594   ; todos iguales
	ret			;8596

; ----------------------------------------------------------------------
; =====  El logotipo, el titulo, el nivel y la demostracion  =====
; ----------------------------------------------------------------------
portada:		; El logotipo de SEGA, hasta que acabe o se pulse algo
	ld a,001h		;8597
	ld (0e031h),a		;8599   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	di			;859c   ; que la interrupcion no toque la VRAM a la vez
	call anima_logotipo		;859d   ; un paso de la animacion
	call espera		;85a0   ; pide el cuadro y espera a que lo sirvan
	ld a,(0e057h)		;85a3   ; los del cuadro de antes
	and 0c0h		;85a6   ; lo de antes...
	ld c,a			;85a8
	ld a,(0e056h)		;85a9   ; ...y lo de ahora: boton, 1 o 2
	ld e,a			;85ac
	and 0c0h		;85ad   ; boton, 1 o 2 de alguno?
	jr z,logotipo_acabado		;85af
	xor c			;85b1   ; solo recien apretado
	jr z,portada		;85b2
	ld a,e			;85b4
	and 0c0h		;85b5
	jr nz,titulo		;85b7
logotipo_acabado:		; Los bits 0 y 1 puestos: ha acabado
	ld a,(0e02ch)		;85b9   ; las marcas del logotipo
	cp 003h		;85bc
	jr nz,portada		;85be
titulo:		; El titulo
	call apaga_todo		;85c0   ; registro 1 = 82
	di			;85c3   ; que la interrupcion no toque la VRAM a la vez
	ld a,001h		;85c4   ; en blanco
	call pantalla		;85c6
	call graficos_del_titulo		;85c9   ; letras y rotulo del titulo, en los tres tercios
	ld a,003h		;85cc   ; los letreros
	call pantalla		;85ce
	ei			;85d1   ; ya puede
	call enciende		;85d2   ; registro 1 = E2
	ld a,081h		;85d5   ; la musica del titulo
	ld (0e280h),a		;85d7   ; el sonido pedido
	xor a			;85da
	ld (0e032h),a		;85db   ; los cuadros que lleva esta pantalla
	ld (0e033h),a		;85de   ; su byte alto
espera_titulo:		; 255 cuadros sin tocar nada, y la demostracion
	call espera		;85e1   ; pide el cuadro y espera a que lo sirvan
	ld a,(0e057h)		;85e4   ; los del cuadro de antes
	and 0c0h		;85e7
	ld c,a			;85e9
	ld a,(0e056h)		;85ea   ; botones y teclas de los menus
	ld e,a			;85ed
	and 0c0h		;85ee   ; boton, 1 o 2 de alguno?
	jr z,titulo_sin_tecla		;85f0
	xor c			;85f2
	jr z,espera_titulo		;85f3
	ld a,e			;85f5   ; 2 o el boton del mando 2: dos jugadores, sin elegir nivel
	and 080h		;85f6
	ld a,002h		;85f8
	jr nz,a_jugar		;85fa
	ld a,e			;85fc
	and 040h		;85fd   ; 1 o el boton del mando 1
	jr nz,elige_nivel		;85ff
titulo_sin_tecla:		; Cuenta
	ld hl,(0e032h)		;8601   ; los cuadros que lleva esta pantalla
	ld de,000ffh		;8604
	and a			;8607
	sbc hl,de		;8608
	jr c,espera_titulo		;860a
	jr demostracion		;860c
elige_nivel:		; Uno, dos o tres
	call calla_todo		;860e   ; las cinco voces y los tres volumenes
	call apaga_todo		;8611   ; registro 1 = 82
	di			;8614   ; que la interrupcion no toque la VRAM a la vez
	ld a,004h		;8615   ; elegir nivel
	call pantalla		;8617
	ld a,005h		;861a   ; la flecha
	call pantalla		;861c
	ei			;861f   ; ya puede
	xor a			;8620
	ld (0e032h),a		;8621   ; los cuadros que lleva esta pantalla
	ld (0e033h),a		;8624   ; su byte alto
	ld a,008h		;8627   ; ocho cuadros entre un cambio y otro
	ld (0e034h),a		;8629   ; la espera entre cambios de nivel
	call pausa_larga		;862c   ; dos veces 65.535 vueltas
	call enciende		;862f   ; registro 1 = E2
espera_nivel:		; Lo mismo: 255 cuadros sin tocar nada
	call espera		;8632   ; pide el cuadro y espera a que lo sirvan
	call cambia_el_nivel		;8635   ; arriba y abajo, cada ocho cuadros
	ld a,(0e057h)		;8638   ; los del cuadro de antes
	and 0c0h		;863b
	ld c,a			;863d
	ld a,(0e056h)		;863e   ; botones y teclas de los menus
	ld e,a			;8641
	and 0c0h		;8642   ; boton, 1 o 2 de alguno?
	jr z,nivel_sin_tecla		;8644
	xor c			;8646
	jr z,espera_nivel		;8647
	ld a,e			;8649
	and 0c0h		;864a
	jr z,nivel_sin_tecla		;864c
	sub a			;864e   ; un jugador
a_jugar:		; A: 0, uno; 2, dos
	ld (0e00bh),a		;864f   ; cuantos juegan: 0, uno; 2, dos
	call calla_todo		;8652   ; las cinco voces y los tres volumenes
	ld hl,0e031h		;8655   ; ya no es la demostracion
	ld (hl),000h		;8658
	ret			;865a
nivel_sin_tecla:		; Cuenta
	ld hl,(0e032h)		;865b   ; los cuadros que lleva esta pantalla
	ld de,000ffh		;865e
	and a			;8661
	sbc hl,de		;8662
	jr c,espera_nivel		;8664
demostracion:		; El programa juega con los dos equipos
	ld a,002h		;8666
	ld (0e031h),a		;8668   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	call reloj_a_veinte		;866b   ; el reloj a 20:00
	ld hl,00000h		;866e
	ld (0e032h),hl		;8671   ; los cuadros que lleva esta pantalla
	call calla_todo		;8674   ; las cinco voces y los tres volumenes
	ld a,083h		;8677   ; la musica del partido
	ld (0e280h),a		;8679   ; el sonido pedido
	call apaga_todo		;867c   ; registro 1 = 82
	call fuera_fichas		;867f   ; fuera fichas y sprites
	call porteros_a_su_sitio		;8682   ; las dos fichas del principio
	ld a,002h		;8685   ; la pista y el marcador
	call pantalla		;8687
	call coloca_jugadores		;868a   ; columna y fila de los seis, segun donde se saca y el periodo
	ld hl,00000h		;868d
	ld (0e041h),hl		;8690   ; a quien se lleva del 1
	call reparte_ordenes		;8693   ; las ordenes de salida
	ld hl,0e090h		;8696   ; los siete, tambien el disco: no hay ceremonia
	ld b,007h		;8699   ; 7 veces
	ld a,001h		;869b
	ld de,00020h		;869d
numera_en_demo:		; Uno
	ld (hl),a			;86a0
	inc a			;86a1
	add hl,de			;86a2
	djnz numera_en_demo		;86a3
	call enciende		;86a5   ; registro 1 = E2
	ld hl,0e011h		;86a8   ; las marcas del reloj
	set 7,(hl)		;86ab   ; el reloj echa a andar
vuelta_de_la_demo:		; Igual que la del partido
	call entran_en_la_vista		;86ad   ; los que estan fuera y caen dentro de la pantalla
	call reparte_si_cambia		;86b0   ; solo si ha cambiado quien se lleva o de quien es el disco
	ld ix,0e080h		;86b3   ; la ficha del primer jugador
	ld iy,0e180h		;86b7   ; los sprites del primero
	xor a			;86bb
	ld (0e014h),a		;86bc   ; que ficha se mira, de 0 a 6
un_jugador_demo:		; Las siete fichas
	call segun_estado		;86bf
	call anima_ficha		;86c2   ; pasa al dibujo siguiente cuando toca
	call mueve_ficha		;86c5   ; suma la velocidad a la posicion, con fraccion
	ld de,00008h		;86c8   ; sus sprites
	add iy,de		;86cb
	ld de,00020h		;86cd   ; la ficha siguiente
	add ix,de		;86d0
	ld a,(0e014h)		;86d2   ; que ficha se mira, de 0 a 6
	inc a			;86d5
	ld (0e014h),a		;86d6   ; que ficha se mira, de 0 a 6
	cp 007h		;86d9
	jr nz,un_jugador_demo		;86db
	call tropiezos		;86dd   ; cada uno de los seis contra los otros cinco
	call marcas_de_mando		;86e0   ; las flechas de los llevados, la del pase y la de la porteria
	call sigue_al_disco		;86e3   ; salta media pantalla cuando el disco se acerca a un borde
	call porteros		;86e6   ; solo el que se ve
	call vuelven_los_de_fuera		;86e9   ; cada 32 cuadros, una casilla hacia la vista
	call de_quien_es		;86ec
	call pausa		;86ef   ; calla y espera
	call espera		;86f2   ; pide el cuadro y espera a que lo sirvan
	ld a,(0e037h)		;86f5   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ld b,a			;86f8   ; gol, icing o disco parado?
	and a			;86f9
	jr z,sigue_la_demo		;86fa
	ld hl,0e011h		;86fc   ; las marcas del reloj
	res 7,(hl)		;86ff
	xor a			;8701
	ld (0e037h),a		;8702   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	xor a			;8705
	ld (0e020h),a		;8706   ; las marcas de la camara, de lado
	ld a,b			;8709
	and 003h		;870a
	jr nz,gol_en_la_demo		;870c
	bit 7,b		;870e
	jr nz,espera_en_la_demo		;8710
	jp icing_en_la_demo		;8712   ; el silbato
gol_en_la_demo:		; Letrero, bocina y publico
	call calla_todo		;8715   ; las cinco voces y los tres volumenes
	ld a,08eh		;8718   ; la bocina del gol
	ld (0e280h),a		;871a   ; el sonido pedido
	di			;871d   ; que la interrupcion no toque la VRAM a la vez
	ld a,011h		;871e   ; " GOAL "
	call pantalla		;8720
	ei			;8723   ; ya puede
	call pausa_larga		;8724   ; dos veces 65.535 vueltas
	ld a,089h		;8727   ; el publico
	ld (0e280h),a		;8729   ; el sonido pedido
	ld a,081h		;872c
	ld (0e036h),a		;872e   ; el publico: bit 7, salta
	jr espera_en_la_demo		;8731
sigue_la_demo:		; Cualquier boton la corta
	ld a,(0e057h)		;8733   ; los del cuadro de antes
	and 0c0h		;8736
	ld c,a			;8738
	ld a,(0e056h)		;8739   ; botones y teclas de los menus
	ld e,a			;873c
	and 0c0h		;873d   ; boton, 1 o 2 de alguno?
	jr z,demo_sin_tecla		;873f
	xor c			;8741
	jr z,fin_de_la_demo		;8742
	ld a,e			;8744
	and 0c0h		;8745
	jp nz,fin_de_la_demo		;8747   ; otra vez al logotipo
demo_sin_tecla:		; 1023 cuadros
	ld hl,(0e032h)		;874a   ; los cuadros que lleva esta pantalla
	ld de,003ffh		;874d
	and a			;8750   ; 1023
	sbc hl,de		;8751
	jp c,vuelta_de_la_demo		;8753   ; igual que la del partido
	jr fin_de_la_demo		;8756
icing_en_la_demo:		; El silbato
	call calla_todo		;8758   ; las cinco voces y los tres volumenes
	ld a,08fh		;875b   ; el silbato
	ld (0e280h),a		;875d   ; el sonido pedido
	xor a			;8760
	ld (0e058h),a		;8761   ; donde se saca
	di			;8764   ; que la interrupcion no toque la VRAM a la vez
	ld a,00dh		;8765   ; " ICING "
	call pantalla		;8767
espera_en_la_demo:		; 255 cuadros...
	ld hl,00000h		;876a
	ld (0e032h),hl		;876d   ; los cuadros que lleva esta pantalla
publico_en_la_demo:		; ...con el publico saltando
	call espera		;8770   ; pide el cuadro y espera a que lo sirvan
	di			;8773   ; que la interrupcion no toque la VRAM a la vez
	call publico_salta		;8774   ; cada 64 cuadros cambia el dibujo de la grada
	ei			;8777   ; ya puede
	ld hl,(0e032h)		;8778   ; los cuadros que lleva esta pantalla
	ld de,000ffh		;877b
	and a			;877e
	sbc hl,de		;877f
	jr c,publico_en_la_demo		;8781
	sub a			;8783
	ld (0e036h),a		;8784   ; el publico: bit 7, salta
fin_de_la_demo:		; Otra vez al logotipo
	ld hl,0e011h		;8787   ; las marcas del reloj
	res 7,(hl)		;878a
	call calla_todo		;878c   ; las cinco voces y los tres volumenes
	call pausa_larga		;878f   ; dos veces 65.535 vueltas
	call apaga_todo		;8792   ; registro 1 = 82
	di			;8795   ; que la interrupcion no toque la VRAM a la vez
	ld a,001h		;8796   ; en blanco
	call pantalla		;8798
	call fuera_fichas		;879b   ; las fichas a cero, los sprites fuera y los porteros sin sitio
	call enciende		;879e   ; registro 1 = E2
	ei			;87a1   ; ya puede
	sub a			;87a2   ; el logotipo, desde el principio
	ld (0e02ch),a		;87a3   ; las marcas del logotipo
	ld (0e02fh),a		;87a6   ; los cuadros del logotipo
	ld (0e02dh),a		;87a9   ; el paso del brillo
	ld (0e02eh),a		;87ac   ; sin uso
	jp portada		;87af   ; el logotipo de SEGA, hasta que acabe o se pulse algo
cambia_el_nivel:		; Arriba y abajo, cada ocho cuadros
	ld a,(0e034h)		;87b2   ; la espera entre cambios de nivel
	dec a			;87b5
	ld (0e034h),a		;87b6   ; la espera entre cambios de nivel
	ret nz			;87b9
	ld a,008h		;87ba
	ld (0e034h),a		;87bc   ; la espera entre cambios de nivel
	ld a,(0e056h)		;87bf   ; arriba o abajo
	and 003h		;87c2   ; arriba o abajo
	ret z			;87c4
	xor a			;87c5   ; vuelve a contar los 255
	ld (0e032h),a		;87c6   ; los cuadros que lleva esta pantalla
	ld (0e033h),a		;87c9   ; su byte alto
	di			;87cc   ; que la interrupcion no toque la VRAM a la vez
	ld a,006h		;87cd   ; borra la flecha
	call pantalla		;87cf
	ei			;87d2   ; ya puede
	ld a,(0e056h)		;87d3   ; botones y teclas de los menus
	and 001h		;87d6   ; arriba?
	jr z,nivel_abajo		;87d8
	ld a,(0e012h)		;87da   ; el nivel, de 0 a 2
	and a			;87dd
	jr z,del_primero_al_ultimo		;87de
	dec a			;87e0
	jr pon_nivel		;87e1
del_primero_al_ultimo:		; De AMATEUR a PROFESSIONAL
	ld a,002h		;87e3
	jr pon_nivel		;87e5
nivel_abajo:		; El siguiente
	ld a,(0e012h)		;87e7   ; el nivel, de 0 a 2
	cp 002h		;87ea
	jr z,del_ultimo_al_primero		;87ec
	inc a			;87ee
	jr pon_nivel		;87ef
del_ultimo_al_primero:		; Y al reves
	sub a			;87f1
pon_nivel:		; Lo guarda y mueve la flecha
	ld (0e012h),a		;87f2   ; el nivel, de 0 a 2
	di			;87f5   ; que la interrupcion no toque la VRAM a la vez
	ld a,005h		;87f6   ; la flecha
	call pantalla		;87f8
	ei			;87fb   ; ya puede
	ret			;87fc
espera:		; Pide el cuadro y espera a que lo sirvan
	ld a,0ffh		;87fd
	ld (0e01ch),a		;87ff   ; la peticion de cuadro
	ei			;8802   ; ya puede
	jp espera_cuadro		;8803   ; hasta que la interrupcion diga que ha pasado
anima_logotipo:		; Un paso de la animacion del logotipo
	ld hl,0e02ch		;8806   ; las marcas del logotipo
	ld a,(hl)			;8809
	rrca			;880a   ; bit 0: ya esta puesto
	jr nc,pon_logotipo		;880b
	rrca			;880d   ; bit 1: ha acabado
	jr nc,cuenta_logotipo		;880e
	ret			;8810
pon_logotipo:		; Los 24 caracteres
	di			;8811   ; que la interrupcion no toque la VRAM a la vez
	set 0,(hl)		;8812
	sub a			;8814   ; 256 cuadros
	ld (0e02fh),a		;8815   ; los cuadros del logotipo
	ld hl,088dfh		;8818   ; del C8 al DF, en el tercio del medio
	ld bc,000c0h		;881b
	ld de,00e40h		;881e   ; dibujos del tercio 2, desde el C8
	call a_vram		;8821
	ld hl,08897h		;8824   ; Tres filas de ocho
	ld de,0392ch		;8827   ; fila 9, columna 12
	ld bc,00308h		;882a   ; tres filas de ocho
	call caja_de_caracteres		;882d
	jr color_del_logotipo		;8830
cuenta_logotipo:		; Queda?
	ld hl,0e02fh		;8832   ; los cuadros del logotipo
	dec (hl)			;8835
	jr nz,color_del_logotipo		;8836
	ld hl,0e02ch		;8838   ; las marcas del logotipo
	set 1,(hl)		;883b
color_del_logotipo:		; La banda de brillo baja un punto cada cuadro
	ld hl,0e02dh		;883d   ; el paso del brillo
	ld a,(hl)			;8840
	inc (hl)			;8841
	cp 018h		;8842
	jr nz,pinta_brillo		;8844   ; 25 pasos, del 0 al 24
	ld (hl),000h		;8846
pinta_brillo:		; Las tres filas
	ld h,000h		;8848
	ld l,a			;884a
	ld de,088afh		;884b   ; 48 lineas de color
	add hl,de			;884e
	ld de,02e40h		;884f   ; los colores de la fila de arriba
	call ocho_iguales		;8852   ; las ocho columnas, con los mismos ocho colores
	ld de,00008h		;8855   ; sus sprites
	add hl,de			;8858
	ld de,02e80h		;8859
	call ocho_iguales		;885c   ; las ocho columnas, con los mismos ocho colores
	ld de,00008h		;885f   ; sus sprites
	add hl,de			;8862
	ld de,02ec0h		;8863
ocho_iguales:		; Las ocho columnas, con los mismos ocho colores
	ex de,hl			;8866
	call pon_direccion_vram		;8867
	ld b,008h		;886a
un_color:		; Una columna
	push bc			;886c
	ld bc,00008h		;886d
	call vuelca_y_repite		;8870   ; vuelca sin perder DE ni BC
	pop bc			;8873
	djnz un_color		;8874
	ex de,hl			;8876
	ret			;8877
caja_de_caracteres:		; HL: de donde; DE: la VRAM; B filas de C
	push bc			;8878
	push de			;8879
	push hl			;887a
fila_de_caja:		; Una fila
	push bc			;887b
	ld b,000h		;887c
	call a_vram		;887e
	push de			;8881
	ld de,00020h		;8882   ; la ficha siguiente
	add hl,de			;8885
	pop de			;8886
	pop bc			;8887
	ex de,hl			;8888
	djnz fila_de_caja		;8889
	pop hl			;888b
	pop de			;888c
	pop bc			;888d
	ret			;888e
vuelca_y_repite:		; vuelca sin perder DE ni BC
	push de			;888f
	push bc			;8890
	call vuelca		;8891   ; BC bytes de DE a la VRAM
	pop bc			;8894
	pop de			;8895
	ret			;8896

; ----------------------------------------------------------------------
; DATOS caracteres_del_logotipo: Tres filas de ocho: del C8 al DF
;   0x8897..0x88af  (24 bytes)
DATA_caracteres_del_logotipo:
	defb 0c8h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh	; 8897  ........
	defb 0d0h,0d1h,0d2h,0d3h,0d4h,0d5h,0d6h,0d7h	; 889f  ........
	defb 0d8h,0d9h,0dah,0dbh,0dch,0ddh,0deh,0dfh	; 88a7  ........

; ----------------------------------------------------------------------
; DATOS colores_del_logotipo: 48 lineas de color: azules, blanco y azules; se
;   ven 24, desde un sitio distinto en cada cuadro
;   0x88af..0x88df  (48 bytes)
DATA_colores_del_logotipo:
	defb 040h,040h,040h,050h,050h,050h,070h,070h,070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h,070h,070h,050h,050h,050h,040h,040h,040h	; 88af  @@@PPPppp......pppPPP@@@
	defb 040h,040h,040h,050h,050h,050h,070h,070h,070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h,070h,070h,050h,050h,050h,040h,040h,040h	; 88c7  @@@PPPppp......pppPPP@@@

; ----------------------------------------------------------------------
; DATOS dibujos_del_logotipo: Veinticuatro caracteres
;   0x88df..0x899f  (192 bytes)
DATA_dibujos_del_logotipo:
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 88df  ..?.x...
	defb 000h,0feh,0feh,0feh,000h,0feh,0feh,0feh	; 88e7  ........
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 88ef  ..?.x...
	defb 000h,0f8h,0f8h,0f9h,001h,0fbh,0fbh,0fbh	; 88f7  ........
	defb 000h,03fh,0ffh,0ffh,0e0h,0dfh,0bfh,0bfh	; 88ff  .?......
	defb 000h,0f8h,0f8h,0f8h,000h,0f8h,0f8h,0f8h	; 8907  ........
	defb 000h,006h,00fh,01fh,01fh,039h,036h,036h	; 890f  .....966
	defb 01ch,022h,05dh,0d5h,0d9h,0d5h,0e2h,0fch	; 8917  ."].....
	defb 0efh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 891f  ....x.?.
	defb 000h,0e0h,0f8h,0fch,03ch,0deh,0eeh,0eeh	; 8927  ....<...
	defb 0eeh,0efh,0efh,0efh,0e0h,0efh,0efh,0efh	; 892f  ........
	defb 003h,0f3h,0f3h,0f3h,003h,0f3h,0f3h,0f3h	; 8937  ........
	defb 0b8h,0b7h,0b7h,0b7h,0b0h,0b7h,0b7h,0b7h	; 893f  ........
	defb 000h,0f8h,0f8h,0f8h,018h,0d8h,0d9h,0d9h	; 8947  ........
	defb 076h,06fh,06fh,0efh,0d9h,0d9h,0d9h,0b0h	; 894f  voo.....
	defb 0e0h,060h,060h,070h,0b0h,0b0h,0b8h,0d8h	; 8957  .``p....
	defb 000h,0ffh,0ffh,0ffh,000h,0ffh,0ffh,0ffh	; 895f  ........
	defb 0eeh,0eeh,0eeh,0deh,03ch,0fch,0f8h,0e0h	; 8967  ....<...
	defb 0eeh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 896f  ....x.?.
	defb 003h,0fbh,0fbh,0fbh,001h,0f9h,0f8h,0f8h	; 8977  ........
	defb 0b8h,0bfh,0bfh,0dfh,0e0h,0ffh,0ffh,03fh	; 897f  .......?
	defb 0d9h,0dbh,0dbh,0dbh,01fh,0feh,0feh,0feh	; 8987  ........
	defb 0b0h,0bfh,06fh,06fh,060h,0cfh,0cfh,0cfh	; 898f  ..oo`...
	defb 0d8h,0dch,0ech,0ech,00eh,0feh,0feh,0feh	; 8997  ........

; ======================================================================
; CODIGO 0x899f..0x8a6a  (203 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El reloj  =====
; ----------------------------------------------------------------------
reloj_a_veinte:		; 20:00, parado
	ld a,020h		;899f   ; en cifras decimales
	ld (0e00eh),a		;89a1   ; los minutos
	xor a			;89a4
	ld (0e00fh),a		;89a5   ; los segundos
	ld (0e010h),a		;89a8   ; los cuadros del segundo
	ld (0e011h),a		;89ab   ; las marcas del reloj
	ret			;89ae
anda_el_reloj:		; Trece cuadros por segundo
	ld a,(0e011h)		;89af   ; las marcas del reloj
	and 081h		;89b2   ; bit 7: en marcha; bit 0: ya acabado
	ret z			;89b4
	ld a,(0e010h)		;89b5   ; los cuadros del segundo
	dec a			;89b8
	ld (0e010h),a		;89b9   ; los cuadros del segundo
	cp 0ffh		;89bc   ; todavia no
	ret nz			;89be
	ld a,00ch		;89bf   ; 12 y el que pasa a 255: trece
	ld (0e010h),a		;89c1   ; los cuadros del segundo
	ld a,(0e00fh)		;89c4   ; los segundos
	dec a			;89c7
	daa			;89c8   ; en decimal
	ld (0e00fh),a		;89c9   ; los segundos
	cp 099h		;89cc   ; ha pasado de 00
	jr nz,pinta_reloj		;89ce
	ld a,059h		;89d0   ; vuelve a 59
	ld (0e00fh),a		;89d2   ; los segundos
	ld a,(0e00eh)		;89d5   ; los minutos
	dec a			;89d8
	daa			;89d9   ; en decimal
	ld (0e00eh),a		;89da   ; los minutos
	cp 099h		;89dd
	jr nz,pinta_reloj		;89df   ; se acabo
	ld a,001h		;89e1   ; bit 0: fin del periodo
	ld (0e011h),a		;89e3   ; las marcas del reloj
	sub a			;89e6
	ld (0e00eh),a		;89e7   ; los minutos
	ld (0e00fh),a		;89ea   ; los segundos
	ld (0e010h),a		;89ed   ; los cuadros del segundo
	ret			;89f0
pinta_reloj:		; Las cifras
	ld a,007h		;89f1
	jp pantalla		;89f3

; ----------------------------------------------------------------------
; =====  Los dibujos y el movimiento  =====
; ----------------------------------------------------------------------
anima_ficha:		; Pasa al dibujo siguiente cuando toca
	ld c,(ix+008h)		;89f6   ; su animacion
	bit 7,c		;89f9   ; bit 7: animandose
	ret z			;89fb
	ld a,(ix+009h)		;89fc   ; los cuadros que lleva este dibujo
	cp (ix+00ah)		;89ff   ; los que dura
	ret c			;8a02
	ld (ix+009h),000h		;8a03   ; los cuadros que lleva este dibujo
	ld a,c			;8a07   ; el dibujo...
	and 007h		;8a08
	cp (ix+00bh)		;8a0a   ; era el ultimo?
	jr c,dibujo_siguiente		;8a0d
	ld a,c			;8a0f
	and 0f8h		;8a10   ; desde el primero
	ld (ix+008h),a		;8a12   ; su animacion
	jr pon_dibujo		;8a15
dibujo_siguiente:		; Uno mas
	inc (ix+008h)		;8a17   ; su animacion
pon_dibujo:		; El dibujo que toca, segun el juego, la animacion y hacia donde mira
	ld de,08b27h		;8a1a   ; la tabla de juegos: cuatro bytes por juego
	ld a,(ix+00dh)		;8a1d   ; su juego de dibujos
	and 003h		;8a20
	ld l,a			;8a22
	ld h,000h		;8a23
	add hl,hl			;8a25   ; por 4
	add hl,hl			;8a26
	add hl,de			;8a27
	ld a,(ix+008h)		;8a28   ; su animacion
	and 018h		;8a2b   ; bits 3 y 4: que animacion
	rra			;8a2d
	rra			;8a2e
	ld e,a			;8a2f
	ld d,000h		;8a30
	add hl,de			;8a32
	ld e,(hl)			;8a33   ; la animacion
	inc hl			;8a34
	ld d,(hl)			;8a35
	ex de,hl			;8a36
	ld a,(hl)			;8a37
	ld (ix+00ah),a		;8a38   ; lo que dura cada dibujo
	inc hl			;8a3b
	ld a,(hl)			;8a3c
	ld (ix+00bh),a		;8a3d   ; el ultimo
	inc hl			;8a40
	ld a,(hl)			;8a41
	ld (ix+00ch),a		;8a42   ; cuantos sprites
	inc hl			;8a45
	push hl			;8a46
	ld a,(ix+006h)		;8a47   ; hacia donde mira
	and 00fh		;8a4a
	ld l,a			;8a4c
	ld h,000h		;8a4d
	ld de,08a6ah		;8a4f   ; De las cuatro diagonales al 0, 1, 2 y 3
	add hl,de			;8a52
	ld a,(hl)			;8a53
	ld d,a			;8a54
	ld hl,00000h		;8a55
	ld a,(ix+00bh)		;8a58   ; los dibujos de una mirada
	inc a			;8a5b
	add a,a			;8a5c   ; por 8
	add a,a			;8a5d
	add a,a			;8a5e
	ld e,a			;8a5f
	ld a,d			;8a60
	ld d,000h		;8a61
salta_miradas:		; Hasta la suya
	and a			;8a63
	jr z,$+22		;8a64   ; ya esta
	add hl,de			;8a66   ; otra mirada
	dec a			;8a67
	jr salta_miradas		;8a68

; ----------------------------------------------------------------------
; DATOS numero_de_mirada: De las cuatro diagonales al 0, 1, 2 y 3
;   0x8a6a..0x8a7a  (16 bytes)
DATA_numero_de_mirada:
	defb 000h,000h,000h,000h,000h,000h,001h,000h,000h,002h,003h,000h,000h,000h,000h,000h	; 8a6a  ................

; ======================================================================
; CODIGO 0x8a7a..0x8b27  (173 bytes)
; ======================================================================


sprites_del_dibujo:		; Uno, dos y palo, o tres
	ex de,hl			;8a7a
	pop hl			;8a7b
	add hl,de			;8a7c
	ld a,(ix+00ch)		;8a7d   ; que sprites tiene
	and a			;8a80
	jr z,un_sprite		;8a81   ; 0: un sprite
	cp 002h		;8a83   ; 2: un jugador
	jr z,sprites_de_jugador		;8a85
	ld a,(ix+008h)		;8a87   ; tres sprites: la pulidora del descanso
	and 007h		;8a8a   ; que paso de la animacion
	add a,a			;8a8c   ; por 8
	add a,a			;8a8d
	add a,a			;8a8e
	ld e,a			;8a8f
	ld d,000h		;8a90
	add hl,de			;8a92
	ld a,(hl)			;8a93   ; cuerpo
	ld (iy+002h),a		;8a94   ; su dibujo
	inc hl			;8a97
	ld a,(hl)			;8a98
	ld (iy+003h),a		;8a99   ; su color
	inc hl			;8a9c
	ld a,(hl)			;8a9d   ; segundo
	ld (iy+006h),a		;8a9e   ; su dibujo
	inc hl			;8aa1
	ld a,(hl)			;8aa2
	ld (iy+007h),a		;8aa3   ; su color
	inc hl			;8aa6
	ld a,(hl)			;8aa7   ; tercero
	ld (iy+00ah),a		;8aa8   ; su dibujo
	inc hl			;8aab
	ld a,(hl)			;8aac
	ld (iy+00bh),a		;8aad   ; su color
	ret			;8ab0
un_sprite:		; Uno solo
	ld a,(ix+008h)		;8ab1   ; su animacion
	and 007h		;8ab4   ; que paso
	add a,a			;8ab6   ; por 2
	ld e,a			;8ab7
	ld d,000h		;8ab8
	add hl,de			;8aba
	ld a,(hl)			;8abb
	ld (iy+002h),a		;8abc   ; su dibujo
	inc hl			;8abf
	ld a,(hl)			;8ac0
	ld (iy+003h),a		;8ac1   ; su color
	ret			;8ac4
sprites_de_jugador:		; El cuerpo, la cara y el palo
	ld a,(ix+008h)		;8ac5   ; su animacion
	and 007h		;8ac8   ; que paso
	add a,a			;8aca   ; por 8
	add a,a			;8acb
	add a,a			;8acc
	ld e,a			;8acd
	ld d,000h		;8ace
	add hl,de			;8ad0
	ld a,(hl)			;8ad1   ; cuerpo
	ld (iy+002h),a		;8ad2   ; su dibujo
	inc hl			;8ad5
	ld a,(0e014h)		;8ad6   ; que ficha se mira, de 0 a 6
	cp 003h		;8ad9   ; del 0 al 2, el equipo 1; del 3 al 5, el 2
	jr c,rojo		;8adb
	ld a,005h		;8add   ; azul el equipo 2...
	jr color_del_equipo		;8adf
rojo:		; ...y rojo el 1
	ld a,008h		;8ae1
color_del_equipo:		; El cuerpo
	ld (iy+003h),a		;8ae3   ; su color
	inc hl			;8ae6
	ld a,(hl)			;8ae7   ; cara
	ld (iy+006h),a		;8ae8   ; su dibujo
	inc hl			;8aeb
	ld a,(hl)			;8aec
	ld (iy+007h),a		;8aed   ; su color
	ld d,(iy+000h)		;8af0   ; la Y del cuerpo
	ld e,(iy+001h)		;8af3   ; su X
	ld (0e026h),de		;8af6   ; donde esta el cuerpo
	push iy		;8afa   ; y sus sprites
	ld a,(0e014h)		;8afc   ; que ficha se mira, de 0 a 6
	add a,a			;8aff   ; el sprite del palo, aparte
	add a,a			;8b00
	ld e,a			;8b01
	ld d,000h		;8b02
	ld iy,0e1b0h		;8b04   ; el palo del primero
	add iy,de		;8b08
	inc hl			;8b0a
	ld a,(hl)			;8b0b
	ld (iy+002h),a		;8b0c   ; su dibujo
	inc hl			;8b0f
	ld a,(hl)			;8b10
	ld (iy+003h),a		;8b11   ; su color
	inc hl			;8b14
	ld de,(0e026h)		;8b15   ; donde esta el cuerpo
	ld a,(hl)			;8b19   ; cuanto se separa del cuerpo
	add a,d			;8b1a   ; respecto al cuerpo, de alto
	ld (iy+000h),a		;8b1b   ; la Y del palo
	inc hl			;8b1e
	ld a,(hl)			;8b1f
	add a,e			;8b20   ; y de lado
	ld (iy+001h),a		;8b21   ; su X
	pop iy		;8b24
	ret			;8b26

; ----------------------------------------------------------------------
; DATOS juegos_de_dibujos: Dos direcciones por animacion: jugador (patinar,
;   tirar, caido) y pulidora del descanso
;   0x8b27..0x8b37  (16 bytes)
DATA_juegos_de_dibujos:
	defw 08b37h,08b9ah,08c9dh,08ce0h,08ce0h,08cf3h,08d06h,08d06h	; 8b27

; ----------------------------------------------------------------------
; DATOS dibujos_patinar: Cuadros por dibujo, el ultimo, tipo, y cuatro miradas
;   de tres dibujos: (dibujo, color) del cuerpo, de la cara y del palo, y
;   donde va el palo
;   0x8b37..0x8b9a  (99 bytes)
DATA_dibujos_patinar:
	defb 005h,002h,002h	; 8b37
	defb 000h,005h,004h,00bh,060h,009h,0f0h,005h	; 8b3a  ....`...
	defb 0bch,005h,0c0h,00bh,060h,009h,0f0h,005h	; 8b42  ....`...
	defb 000h,004h,004h,00bh,060h,009h,0f0h,005h	; 8b4a  ....`...
	defb 008h,005h,00ch,00bh,064h,009h,010h,005h	; 8b52  ....d...
	defb 0c4h,005h,0c8h,00bh,064h,009h,010h,005h	; 8b5a  ....d...
	defb 008h,005h,00ch,00bh,064h,009h,010h,005h	; 8b62  ....d...
	defb 010h,005h,014h,00bh,068h,009h,0f0h,0fah	; 8b6a  ....h...
	defb 0cch,005h,0d0h,00bh,068h,009h,0f0h,0fah	; 8b72  ....h...
	defb 010h,005h,014h,00bh,068h,009h,0f0h,0fah	; 8b7a  ....h...
	defb 018h,005h,01ch,00bh,06ch,009h,010h,0fah	; 8b82  ....l...
	defb 0d4h,005h,0d8h,00bh,06ch,009h,010h,0fah	; 8b8a  ....l...
	defb 018h,005h,01ch,00bh,06ch,009h,010h,0fah	; 8b92  ....l...

; ----------------------------------------------------------------------
; DATOS dibujos_tirar: Ocho dibujos por mirada
;   0x8b9a..0x8c9d  (259 bytes)
DATA_dibujos_tirar:
	defb 004h,007h,002h	; 8b9a
	defb 000h,005h,004h,00bh,0ech,009h,0f0h,003h	; 8b9d  ........
	defb 000h,005h,004h,00bh,0f0h,009h,0f0h,003h	; 8ba5  ........
	defb 000h,005h,004h,00bh,0f4h,009h,0f0h,003h	; 8bad  ........
	defb 028h,005h,02ch,00bh,0f8h,009h,0f0h,003h	; 8bb5  (.,.....
	defb 028h,005h,02ch,00bh,0f8h,009h,0f0h,003h	; 8bbd  (.,.....
	defb 028h,005h,02ch,00bh,0f8h,009h,0f0h,003h	; 8bc5  (.,.....
	defb 028h,005h,02ch,00bh,0f8h,009h,0f0h,003h	; 8bcd  (.,.....
	defb 000h,005h,004h,00bh,060h,009h,0f0h,005h	; 8bd5  ....`...
	defb 008h,005h,00ch,00bh,030h,009h,010h,003h	; 8bdd  ....0...
	defb 008h,005h,00ch,00bh,034h,009h,010h,003h	; 8be5  ....4...
	defb 008h,005h,00ch,00bh,038h,009h,010h,003h	; 8bed  ....8...
	defb 020h,005h,024h,00bh,03ch,009h,010h,003h	; 8bf5   .$.<...
	defb 020h,005h,024h,00bh,03ch,009h,010h,003h	; 8bfd   .$.<...
	defb 020h,005h,024h,00bh,03ch,009h,010h,003h	; 8c05   .$.<...
	defb 020h,005h,024h,00bh,03ch,009h,010h,003h	; 8c0d   .$.<...
	defb 008h,005h,00ch,00bh,064h,009h,010h,005h	; 8c15  ....d...
	defb 010h,005h,014h,00bh,050h,009h,0f0h,0fch	; 8c1d  ....P...
	defb 010h,005h,014h,00bh,054h,009h,0f1h,0fch	; 8c25  ....T...
	defb 040h,005h,044h,00bh,058h,009h,0f1h,0fch	; 8c2d  @.D.X...
	defb 040h,005h,044h,00bh,05ch,009h,0f1h,0fch	; 8c35  @.D.\...
	defb 040h,005h,044h,00bh,05ch,009h,0f1h,0fch	; 8c3d  @.D.\...
	defb 040h,005h,044h,00bh,05ch,009h,0f1h,0fch	; 8c45  @.D.\...
	defb 040h,005h,044h,00bh,05ch,009h,0f1h,0fch	; 8c4d  @.D.\...
	defb 010h,005h,014h,00bh,068h,009h,0f0h,0fah	; 8c55  ....h...
	defb 018h,005h,01ch,00bh,0dch,009h,010h,0fch	; 8c5d  ........
	defb 018h,005h,01ch,00bh,0e0h,009h,010h,0fch	; 8c65  ........
	defb 048h,005h,04ch,00bh,0e4h,009h,010h,0fch	; 8c6d  H.L.....
	defb 048h,005h,04ch,00bh,0e8h,009h,010h,0fch	; 8c75  H.L.....
	defb 048h,005h,04ch,00bh,0e8h,009h,010h,0fch	; 8c7d  H.L.....
	defb 048h,005h,04ch,00bh,0e8h,009h,010h,0fch	; 8c85  H.L.....
	defb 048h,005h,04ch,00bh,0e8h,009h,010h,0fch	; 8c8d  H.L.....
	defb 018h,005h,01ch,00bh,06ch,009h,010h,0fah	; 8c95  ....l...

; ----------------------------------------------------------------------
; DATOS dibujos_caido: Dos por mirada
;   0x8c9d..0x8ce0  (67 bytes)
DATA_dibujos_caido:
	defb 001h,001h,002h	; 8c9d
	defb 0ach,005h,0b0h,00bh,064h,009h,000h,00ah	; 8ca0  ....d...
	defb 0ach,005h,0b0h,00bh,064h,009h,000h,00ah	; 8ca8  ....d...
	defb 0a4h,005h,0a8h,00bh,060h,009h,000h,00ah	; 8cb0  ....`...
	defb 0a4h,005h,0a8h,00bh,060h,009h,000h,00ah	; 8cb8  ....`...
	defb 0b4h,005h,0b8h,00bh,06ch,009h,000h,0f5h	; 8cc0  ....l...
	defb 0b4h,005h,0b8h,00bh,06ch,009h,000h,0f5h	; 8cc8  ....l...
	defb 09ch,005h,0a0h,00bh,068h,009h,000h,0f5h	; 8cd0  ....h...
	defb 09ch,005h,0a0h,00bh,068h,009h,000h,0f5h	; 8cd8  ....h...

; ----------------------------------------------------------------------
; DATOS dibujos_pulidora_a: Dos dibujos de tres sprites
;   0x8ce0..0x8cf3  (19 bytes)
DATA_dibujos_pulidora_a:
	defb 005h,001h,001h	; 8ce0
	defb 000h,00bh,004h,001h,008h,001h,000h,000h	; 8ce3  ........
	defb 00ch,00bh,010h,001h,014h,001h,000h,000h	; 8ceb  ........

; ----------------------------------------------------------------------
; DATOS dibujos_pulidora_b: Los de vuelta
;   0x8cf3..0x8d06  (19 bytes)
DATA_dibujos_pulidora_b:
	defb 005h,001h,001h	; 8cf3
	defb 018h,00bh,01ch,001h,020h,001h,000h,000h	; 8cf6  .... ...
	defb 024h,00bh,028h,001h,02ch,001h,000h,000h	; 8cfe  $.(.,...

; ======================================================================
; CODIGO 0x8d06..0x8f26  (544 bytes)
; ======================================================================


mueve_ficha:		; Suma la velocidad a la posicion, con fraccion
	ld a,(0e059h)		;8d06   ; quien espera el pase
	ld c,a			;8d09
	ld a,(0e014h)		;8d0a   ; que ficha se mira, de 0 a 6
	cp c			;8d0d   ; el que espera un pase no se mueve
	ret z			;8d0e   ; lo esta esperando
	ld c,(ix+007h)		;8d0f   ; su rumbo
	bit 3,c		;8d12   ; a la derecha
	jr z,mueve_a_la_izquierda		;8d14
	call posicion_y_paso_x		;8d16
	add hl,de			;8d19   ; hacia delante
	jr mira_borde_lado		;8d1a
mueve_a_la_izquierda:		; A la izquierda
	bit 2,c		;8d1c
	jr z,mueve_de_alto		;8d1e
	call posicion_y_paso_x		;8d20
	and a			;8d23
	sbc hl,de		;8d24   ; hacia atras
mira_borde_lado:		; Se sale de la pantalla?
	ld (ix+002h),l		;8d26   ; la fraccion de X
	ld a,h			;8d29
	cp 0f1h		;8d2a   ; 241: el borde derecho, o el izquierdo si ha pasado de cero
	jp nc,sale_de_lado		;8d2c   ; un jugador que se sale queda fuera de la vista
aplica_lado:		; Todos sus sprites, lo mismo
	sub (iy+001h)		;8d2f   ; su X
	ld b,a			;8d32   ; los puntos enteros que ha andado
	ld a,(ix+00ch)		;8d33   ; que sprites tiene
	ld d,a			;8d36
	cp 003h		;8d37
	jr nc,mueve_de_alto		;8d39
	ld (iy+001h),h		;8d3b   ; su X
	and a			;8d3e
	jr z,mueve_de_alto		;8d3f   ; 0: el disco, un solo sprite
	ld a,(iy+005h)		;8d41   ; el segundo sprite
	add a,b			;8d44
	ld (iy+005h),a		;8d45   ; su X
	ld a,d			;8d48
	cp 001h		;8d49   ; 1: la pulidora del descanso
	jr z,tercer_sprite_lado		;8d4b
	push iy		;8d4d   ; y sus sprites
	call sprite_del_palo		;8d4f   ; el palo
	ld a,(iy+001h)		;8d52   ; su X
	add a,b			;8d55
	ld (iy+001h),a		;8d56   ; su X
	pop iy		;8d59
	jr mueve_de_alto		;8d5b
tercer_sprite_lado:		; O el tercer sprite
	ld a,(iy+009h)		;8d5d   ; su X
	add a,b			;8d60
	ld (iy+009h),a		;8d61   ; su X
mueve_de_alto:		; Abajo
	bit 1,c		;8d64
	jr z,mueve_arriba		;8d66
	call posicion_y_paso_y		;8d68   ; lo mismo de arriba abajo
	add hl,de			;8d6b   ; hacia abajo
	jr mira_borde_alto		;8d6c
mueve_arriba:		; Arriba
	bit 0,c		;8d6e
	jr z,acaba_mueve		;8d70
	call posicion_y_paso_y		;8d72   ; lo mismo de arriba abajo
	and a			;8d75
	sbc hl,de		;8d76   ; hacia arriba
mira_borde_alto:		; Se sale?
	ld (ix+005h),l		;8d78   ; la fraccion de Y
	ld a,h			;8d7b
	cp 0a9h		;8d7c   ; por debajo de la fila 21
	jr nc,sale_de_alto		;8d7e
	cp 008h		;8d80   ; por encima de la primera
	jr c,sale_de_alto		;8d82
aplica_alto:		; Todos sus sprites
	sub (iy+000h)		;8d84   ; la Y del cuerpo
	ld b,a			;8d87   ; los puntos enteros que ha andado
	ld a,(ix+00ch)		;8d88   ; que sprites tiene
	ld d,a			;8d8b
	cp 004h		;8d8c
	jr nc,acaba_mueve		;8d8e
	ld (iy+000h),h		;8d90   ; la Y del cuerpo
	and a			;8d93
	jr z,acaba_mueve		;8d94
	ld a,(iy+004h)		;8d96   ; la Y de la cara
	add a,b			;8d99
	ld (iy+004h),a		;8d9a   ; la Y de la cara
	ld a,d			;8d9d
	cp 001h		;8d9e   ; 1: la pulidora del descanso
	jr z,tercer_sprite_alto		;8da0
	push iy		;8da2   ; y sus sprites
	call sprite_del_palo		;8da4
	ld a,(iy+000h)		;8da7   ; la Y del cuerpo
	add a,b			;8daa
	ld (iy+000h),a		;8dab   ; la Y del cuerpo
	pop iy		;8dae
	jr acaba_mueve		;8db0
tercer_sprite_alto:		; O el tercer sprite
	ld a,(iy+008h)		;8db2   ; la Y del tercero
	add a,b			;8db5
	ld (iy+008h),a		;8db6   ; la Y del tercero
acaba_mueve:		; Su casilla
	call su_casilla		;8db9   ; de puntos de la pantalla a casillas de la pista
	ret			;8dbc
sale_de_lado:		; Un jugador que se sale queda fuera de la vista
	call su_casilla		;8dbd   ; de puntos de la pantalla a casillas de la pista
	ld a,(ix+00ch)		;8dc0   ; que sprites tiene
	cp 001h		;8dc3   ; 1: la pulidora da la vuelta a la pantalla
	ld a,h			;8dc5
	jp z,aplica_lado		;8dc6   ; todos sus sprites, lo mismo
	ld e,(ix+007h)		;8dc9   ; su rumbo
	jp fuera_por_lado		;8dcc
sale_de_alto:		; Lo mismo de alto
	ld a,(ix+00ch)		;8dcf   ; que sprites tiene
	cp 001h		;8dd2   ; 1: la pulidora
	ld a,h			;8dd4
	jr z,aplica_alto		;8dd5
	ld e,(ix+007h)		;8dd7   ; su rumbo
	jp fuera_por_alto		;8dda
sprite_del_palo:		; IY: cuatro bytes por jugador
	ld a,(0e014h)		;8ddd   ; que ficha se mira, de 0 a 6
	add a,a			;8de0   ; por 4
	add a,a			;8de1
	ld e,a			;8de2
	ld d,000h		;8de3
	ld iy,0e1b0h		;8de5   ; el palo del primero
	add iy,de		;8de9
	ret			;8deb
fuera_por_alto:		; E: hacia donde
	push hl			;8dec
	ld d,000h		;8ded
	ld a,(ix+007h)		;8def   ; su rumbo
	bit 1,a		;8df2   ; iba hacia abajo?
	jr z,fuera_arriba		;8df4
fuera_abajo:		; Una fila mas abajo
	ld e,001h		;8df6
	jr fuera_de_la_vista		;8df8
fuera_arriba:		; O mas arriba
	bit 0,a		;8dfa   ; iba hacia arriba?
	jr z,fuera_quieto		;8dfc
	ld e,0ffh		;8dfe
	jr fuera_de_la_vista		;8e00
fuera_quieto:		; Sin moverse
	ld a,(ix+01ch)		;8e02   ; su fila en la pista
	cp 01ch		;8e05   ; la fila 28
	jr z,fuera_abajo		;8e07
	ld e,000h		;8e09
	jr fuera_de_la_vista		;8e0b
fuera_por_lado:		; De lado
	push hl			;8e0d
	ld e,000h		;8e0e
	ld a,(ix+007h)		;8e10   ; su rumbo
	bit 3,a		;8e13   ; iba a la derecha?
	jr z,fuera_izquierda		;8e15
fuera_derecha:		; Una columna a la derecha
	ld d,001h		;8e17
	jr fuera_de_la_vista		;8e19
fuera_izquierda:		; O a la izquierda
	bit 2,a		;8e1b   ; iba a la izquierda?
	jr z,fuera_quieto_lado		;8e1d
	ld d,0ffh		;8e1f
	jr fuera_de_la_vista		;8e21
fuera_quieto_lado:		; Sin moverse
	ld a,(ix+01bh)		;8e23   ; su columna en la pista
	cp 03ch		;8e26   ; la columna 60
	jr z,fuera_derecha		;8e28
	ld d,000h		;8e2a
fuera_de_la_vista:		; Se queda en su casilla de la pista, sin sprites
	ld a,(ix+01bh)		;8e2c   ; su columna en la pista
	add a,d			;8e2f   ; la columna nueva
	ld l,a			;8e30
	ld a,(ix+01ch)		;8e31   ; su fila en la pista
	add a,e			;8e34   ; y la fila
	ld h,a			;8e35
	ld a,(ix+010h)		;8e36   ; que rutina le toca
	and 07fh		;8e39
	cp 007h		;8e3b   ; el disco no se borra
	jr z,fuera_ya_esta		;8e3d
	call vacia_ficha		;8e3f   ; A cero, menos la orden
	ld a,l			;8e42
	ld (ix+01bh),a		;8e43   ; su columna en la pista
	ld a,h			;8e46
	ld (ix+01ch),a		;8e47   ; su fila en la pista
fuera_ya_esta:		; Recupera HL
	pop hl			;8e4a
	ret			;8e4b
posicion_y_paso_x:		; HL: donde esta, con fraccion; DE: lo que avanza
	ld h,(iy+001h)		;8e4c   ; su X
	ld l,(ix+002h)		;8e4f   ; la fraccion de X
	ld d,(ix+001h)		;8e52   ; los puntos por cuadro
	ld e,(ix+000h)		;8e55   ; su velocidad de lado, la fraccion
	ret			;8e58
posicion_y_paso_y:		; Lo mismo de arriba abajo
	ld h,(iy+000h)		;8e59   ; la Y del cuerpo
	ld l,(ix+005h)		;8e5c   ; la fraccion de Y
	ld d,(ix+004h)		;8e5f   ; los puntos por cuadro
	ld e,(ix+003h)		;8e62   ; su velocidad de alto, la fraccion
	ret			;8e65
vacia_ficha:		; A cero, menos la orden; y sus sprites fuera
	push hl			;8e66
	ld a,(ix+00ch)		;8e67   ; que sprites tiene
	push af			;8e6a   ; la orden se conserva
	ld a,(ix+01eh)		;8e6b   ; su orden
	push af			;8e6e
	push ix		;8e6f   ; la ficha de ahora, a salvo
	pop hl			;8e71
	ld e,l			;8e72
	ld d,h			;8e73
	inc de			;8e74
	ld (hl),000h		;8e75   ; a cero
	ld bc,0001fh		;8e77   ; 31 bytes
	ldir		;8e7a   ; todos iguales
	pop af			;8e7c
	ld (ix+01eh),a		;8e7d   ; su orden
	pop af			;8e80
	push iy		;8e81   ; y sus sprites
	pop hl			;8e83
	ld e,l			;8e84
	ld d,h			;8e85
	inc de			;8e86
	ld (hl),0f0h		;8e87   ; fuera de la pantalla
	ld bc,00003h		;8e89
	and a			;8e8c
	jr z,sin_palo		;8e8d   ; un solo sprite: no tiene palo
	ld bc,00007h		;8e8f
	ldir		;8e92   ; los copia
	ld hl,0e1b0h		;8e94   ; y el palo
	ld a,(0e014h)		;8e97   ; que ficha se mira, de 0 a 6
	add a,a			;8e9a   ; por 4
	add a,a			;8e9b
	ld e,a			;8e9c
	ld d,000h		;8e9d
	add hl,de			;8e9f
	ld e,l			;8ea0
	ld d,h			;8ea1
	inc de			;8ea2
	ld (hl),0f0h		;8ea3
	ld bc,00003h		;8ea5
	ldir		;8ea8   ; todos iguales
	jr vacia_ya_esta		;8eaa
sin_palo:		; Solo el cuerpo
	ldir		;8eac   ; los copia
vacia_ya_esta:		; Recupera HL
	pop hl			;8eae
	ret			;8eaf
suma_goles:		; C goles al marcador que diga B
	ld a,(0e031h)		;8eb0   ; donde estamos: 0 partido, 1 portada, 2 demostracion
	and a			;8eb3
	ret nz			;8eb4   ; en la demostracion no cuentan
	ld hl,0e00ch		;8eb5   ; los goles del 1
	bit 0,b		;8eb8   ; bit 0 a cero: el 1
	jr z,suma_en_decimal		;8eba
	ld hl,0e00dh		;8ebc   ; los goles del 2
suma_en_decimal:		; El marcador
	ld a,(hl)			;8ebf
	add a,c			;8ec0   ; en decimal, dos cifras
	daa			;8ec1   ; en decimal
	ld (hl),a			;8ec2
	xor a			;8ec3
	ld (0e037h),a		;8ec4   ; lo que ha pasado: bits 0 y 1, gol; 6, icing; 7, disco parado
	ret			;8ec7
su_casilla:		; De puntos de la pantalla a casillas de la pista
	bit 7,(ix+010h)		;8ec8   ; en pantalla?
	ret z			;8ecc   ; fuera de la vista no
	push bc			;8ecd
	ld a,(iy+000h)		;8ece   ; la Y del cuerpo
	rrca			;8ed1   ; entre ocho
	rrca			;8ed2
	rrca			;8ed3
	and 01fh		;8ed4   ; entre ocho: de puntos a casillas
	dec a			;8ed6   ; menos la fila del marcador
	ld c,a			;8ed7
	ld a,(0e025h)		;8ed8   ; la fila de la camara
	add a,c			;8edb   ; mas la de la camara
	ld (ix+01ch),a		;8edc   ; su fila en la pista
	ld a,(iy+001h)		;8edf   ; su X
	rrca			;8ee2   ; entre 8
	rrca			;8ee3
	rrca			;8ee4
	and 01fh		;8ee5   ; entre ocho: de puntos a casillas
	ld c,a			;8ee7
	ld a,(0e024h)		;8ee8   ; la columna de la camara
	add a,c			;8eeb   ; mas la de la camara
	ld (ix+01bh),a		;8eec   ; su columna en la pista
	pop bc			;8eef
	ret			;8ef0
despliega:		; HL: lo comprimido; DE: la VRAM; BC, cuantos bytes salen
	ex de,hl			;8ef1
	call pon_direccion_vram		;8ef2
	ex de,hl			;8ef5
grupo:		; El byte de cuenta
	ld d,(hl)			;8ef6
	bit 7,d		;8ef7   ; bit 7: seguidos; si no, repetido
	jr nz,seguidos		;8ef9
	inc hl			;8efb
	ld a,(hl)			;8efc   ; el que se repite
repite:		; El mismo byte
	push bc			;8efd
	ld bc,(00006h)		;8efe   ; los puertos del VDP, como los da la BIOS
	out (c),a		;8f02   ; a la VRAM
	pop bc			;8f04
	ld e,a			;8f05
	dec bc			;8f06
	ld a,c			;8f07
	or b			;8f08
	ret z			;8f09   ; ya estan todos
	ld a,e			;8f0a
	dec d			;8f0b   ; queda del grupo?
	jr nz,repite		;8f0c
otro_grupo:		; El siguiente
	inc hl			;8f0e
	jr grupo		;8f0f
seguidos:		; Tal cual
	res 7,d		;8f11   ; cuantos seguidos
uno_seguido:		; Uno
	inc hl			;8f13
	ld a,(hl)			;8f14   ; el siguiente
	push bc			;8f15
	ld bc,(00006h)		;8f16   ; los puertos del VDP, como los da la BIOS
	out (c),a		;8f1a   ; a la VRAM
	pop bc			;8f1c
	dec bc			;8f1d
	ld a,c			;8f1e
	or b			;8f1f
	ret z			;8f20   ; ya estan todos
	dec d			;8f21   ; queda del grupo?
	jr nz,uno_seguido		;8f22
	jr otro_grupo		;8f24

; ----------------------------------------------------------------------
; DATOS hueco: 730 bytes a FF
;   0x8f26..0x9200  (730 bytes)
DATA_hueco:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f26  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f36  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f46  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f56  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f66  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f76  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f86  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8f96  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8fa6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8fb6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8fc6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8fd6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8fe6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8ff6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9006  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9016  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9026  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9036  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9046  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9056  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9066  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9076  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9086  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9096  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90a6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90b6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90c6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90d6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90e6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 90f6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9106  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9116  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9126  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9136  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9146  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9156  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9166  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9176  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9186  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9196  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91a6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91b6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91c6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91d6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91e6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 91f6  ..........

; ----------------------------------------------------------------------
; DATOS letras_titulo: Comprimido: 256 dibujos del titulo
;   0x9200..0x9691  (1169 bytes)
DATA_letras_titulo:
	defb 008h,000h,003h,0ffh,082h,0f8h,0f0h,002h,0e0h,002h,080h,085h,081h,00dh,0c7h,0c5h	; 9200  ................
	defb 0c3h,002h,080h,002h,070h,088h,00fh,00ch,00fh,01fh,03fh,07fh,00fh,01fh,002h,080h	; 9210  ....p.....?.....
	defb 08ch,03fh,007h,005h,01fh,0f0h,0c0h,0e5h,0e0h,0e4h,0e1h,080h,0b8h,002h,0ffh,081h	; 9220  .?..............
	defb 0f8h,002h,0e0h,003h,0c0h,002h,0ffh,006h,000h,089h,00dh,01fh,005h,007h,0ffh,081h	; 9230  ................
	defb 0ffh,083h,0e0h,002h,0ffh,002h,0c7h,08fh,0c3h,080h,0ffh,081h,003h,005h,00fh,01dh	; 9240  ................
	defb 003h,081h,080h,005h,077h,0f0h,0b8h,002h,0bch,084h,09ch,0deh,038h,0cfh,002h,00fh	; 9250  ....w.......8...
	defb 084h,03fh,0ffh,006h,01fh,008h,0c0h,081h,005h,002h,00fh,081h,003h,002h,080h,089h	; 9260  .?..............
	defb 0c0h,0e0h,07eh,003h,0c5h,0dfh,0c5h,0c3h,0feh,002h,0c0h,082h,0e0h,0f8h,004h,01fh	; 9270  ..~.............
	defb 081h,03fh,003h,0c0h,088h,005h,007h,005h,007h,081h,00bh,00fh,01bh,004h,01fh,081h	; 9280  .?..............
	defb 03fh,002h,0ffh,002h,0c3h,08ah,0cfh,0f0h,0c0h,08dh,080h,081h,00dh,0c7h,0c5h,0c3h	; 9290  ?...............
	defb 002h,080h,002h,0e0h,082h,00fh,00ch,002h,00fh,002h,01fh,095h,00fh,01fh,0ffh,01fh	; 92a0  ................
	defb 0c3h,006h,01fh,0c6h,0c3h,001h,0f9h,0f2h,0f0h,072h,080h,0b0h,01fh,005h,007h,0ffh	; 92b0  .........r......
	defb 081h,002h,0ffh,082h,083h,0e0h,002h,0ffh,09eh,0f0h,0e0h,0c3h,080h,0ffh,081h,003h	; 92c0  ................
	defb 002h,007h,006h,003h,081h,080h,0c3h,0f7h,00fh,087h,08fh,08eh,09eh,0deh,070h,00fh	; 92d0  ..............p.
	defb 01fh,03fh,031h,071h,0c0h,006h,005h,002h,00fh,08fh,003h,080h,0ffh,080h,0c0h,07eh	; 92e0  .?1q...........~
	defb 003h,0feh,01fh,0feh,0c3h,0feh,0c0h,0c1h,0e1h,002h,0f1h,002h,011h,082h,01fh,03fh	; 92f0  ...............?
	defb 06bh,000h,002h,07eh,007h,000h,002h,030h,00ah,000h,081h,07ch,005h,0ceh,083h,07ch	; 9300  k..~...0...|...|
	defb 000h,078h,005h,038h,083h,07ch,000h,07ch,002h,0ceh,086h,01ch,038h,070h,0feh,000h	; 9310  .x.8.|.|....8p..
	defb 07ch,002h,0ceh,081h,01ch,002h,0ceh,08dh,07ch,000h,00ch,01ch,03ch,06ch,0cch,0feh	; 9320  |.......|...<l..
	defb 00ch,000h,0fch,0c0h,0fch,002h,00eh,086h,0ceh,07ch,000h,07ch,0c0h,0fch,003h,0ceh	; 9330  .........|.|....
	defb 086h,07ch,000h,0feh,0c6h,0ceh,01ch,003h,018h,082h,000h,07ch,002h,0ceh,081h,07ch	; 9340  .|.........|...|
	defb 002h,0ceh,083h,07ch,000h,07ch,003h,0ceh,083h,07eh,00eh,07ch,002h,000h,002h,018h	; 9350  ...|.|...~.|....
	defb 002h,000h,002h,018h,08ch,000h,038h,044h,0bah,0a2h,0bah,044h,038h,000h,008h,00ch	; 9360  ......8D...D8...
	defb 07eh,002h,07fh,083h,07eh,00ch,008h,020h,000h,082h,038h,07ch,002h,0e6h,081h,0feh	; 9370  ~...~.. ..8|....
	defb 002h,0e6h,082h,000h,0fch,002h,0e6h,081h,0fch,002h,0e6h,083h,0fch,000h,07ch,002h	; 9380  ..............|.
	defb 0eeh,081h,0e0h,002h,0eeh,083h,07ch,000h,0fch,005h,0e6h,083h,0fch,000h,0feh,002h	; 9390  ......|.........
	defb 0e0h,081h,0fch,002h,0e0h,083h,0feh,000h,0feh,002h,0e0h,081h,0fch,003h,0e0h,082h	; 93a0  ................
	defb 000h,07ch,002h,0e6h,085h,0e0h,0eeh,0e6h,07ch,000h,003h,0e6h,081h,0feh,003h,0e6h	; 93b0  .|......|.......
	defb 081h,000h,007h,038h,081h,000h,004h,00eh,002h,0ceh,085h,07ch,000h,0e0h,0e6h,0ech	; 93c0  ...8.......|....
	defb 002h,0f8h,083h,0ech,0e6h,000h,006h,0e0h,084h,0feh,000h,06ch,0feh,005h,0d6h,083h	; 93d0  ...........l....
	defb 000h,0fch,0feh,005h,0e6h,082h,000h,07ch,005h,0e6h,083h,07ch,000h,0fch,003h,0e6h	; 93e0  .......|...|....
	defb 081h,0fch,002h,0e0h,082h,000h,07ch,003h,0c6h,085h,0f6h,0ceh,07eh,000h,0fch,003h	; 93f0  ......|.....~...
	defb 0e6h,081h,0fch,002h,0e6h,089h,000h,07ch,0e6h,0e0h,07ch,006h,0e6h,07ch,000h,002h	; 9400  .......|..|..|..
	defb 0feh,005h,038h,081h,000h,006h,0e6h,082h,07ch,000h,004h,0c6h,084h,0eeh,07ch,038h	; 9410  ..8.....|.....|8
	defb 000h,005h,0d6h,08bh,0feh,06ch,000h,0c6h,0eeh,07ch,038h,07ch,0eeh,0c6h,000h,002h	; 9420  .....l...|8|....
	defb 0c6h,082h,0feh,07ch,003h,038h,081h,000h,002h,0feh,083h,01ch,038h,070h,002h,0feh	; 9430  ...|.8......8p..
	defb 02dh,000h,089h,080h,0c0h,0e0h,070h,038h,01ch,00eh,007h,001h,003h,000h,006h,003h	; 9440  -.....p8........
	defb 002h,0ffh,006h,0c0h,004h,0ffh,006h,003h,002h,0ffh,006h,0c0h,002h,000h,006h,003h	; 9450  ................
	defb 002h,000h,006h,0c0h,085h,000h,00fh,07fh,0f0h,080h,003h,000h,002h,0ffh,006h,003h	; 9460  ................
	defb 002h,0ffh,006h,0c0h,085h,000h,0f0h,0feh,00fh,001h,005h,000h,006h,003h,002h,000h	; 9470  ................
	defb 006h,0c0h,006h,003h,002h,000h,006h,0c0h,002h,000h,006h,003h,002h,000h,006h,0c0h	; 9480  ................
	defb 005h,000h,085h,080h,0f0h,07fh,00fh,000h,006h,003h,002h,0ffh,006h,0c0h,002h,0ffh	; 9490  ................
	defb 006h,003h,002h,0ffh,006h,0c0h,002h,0ffh,003h,000h,089h,080h,0e0h,070h,038h,01ch	; 94a0  .............p8.
	defb 00eh,007h,003h,001h,006h,000h,081h,080h,002h,0c0h,002h,060h,002h,030h,003h,018h	; 94b0  ...........`.0..
	defb 004h,00ch,008h,006h,004h,00ch,003h,018h,081h,030h,004h,000h,084h,001h,003h,007h	; 94c0  .........0......
	defb 00eh,002h,030h,084h,060h,0e0h,0c0h,080h,002h,000h,085h,01ch,038h,070h,0e0h,080h	; 94d0  ..0.`.......8p..
	defb 003h,000h,008h,0ffh,085h,000h,007h,01fh,03fh,03ch,002h,078h,002h,070h,002h,078h	; 94e0  ........?<.x.p.x
	defb 084h,03ch,03fh,01fh,007h,002h,000h,084h,0e0h,0f8h,0fch,03ch,002h,01eh,002h,000h	; 94f0  .<?........<....
	defb 002h,01eh,084h,03ch,0fch,0f8h,0e0h,002h,000h,005h,070h,081h,077h,002h,07fh,081h	; 9500  ...<......p.w...
	defb 078h,005h,070h,002h,000h,005h,00eh,081h,0eeh,002h,0feh,081h,01eh,005h,00eh,002h	; 9510  x.p.............
	defb 000h,084h,007h,01fh,03fh,03ch,002h,078h,081h,07bh,002h,07fh,081h,078h,004h,070h	; 9520  ....?<.x.{...x.p
	defb 002h,000h,084h,0e0h,0f8h,0fch,03ch,002h,01eh,081h,0deh,002h,0feh,081h,01eh,004h	; 9530  ......<.........
	defb 00eh,002h,000h,084h,007h,01fh,03fh,033h,00ah,073h,002h,000h,084h,0e0h,0f8h,0fch	; 9540  ......?3.s......
	defb 09ch,00ah,08eh,002h,000h,081h,077h,002h,07fh,081h,078h,004h,070h,081h,078h,002h	; 9550  ......w...x.p.x.
	defb 07fh,081h,077h,002h,070h,002h,000h,084h,0e0h,0f8h,0fch,01ch,004h,00eh,084h,01ch	; 9560  ..w.p...........
	defb 0fch,0f8h,0e0h,004h,000h,002h,0ffh,00ah,03ch,002h,0ffh,002h,000h,084h,0e0h,0f8h	; 9570  ........<.......
	defb 0fch,03ch,002h,01eh,002h,00eh,002h,01eh,084h,03ch,0fch,0f8h,0e0h,002h,000h,081h	; 9580  .<.......<......
	defb 077h,002h,07fh,081h,078h,00ah,070h,081h,000h,007h,00eh,082h,000h,0ffh,005h,07fh	; 9590  w...x.p.........
	defb 082h,0ffh,000h,005h,0ffh,003h,07ch,081h,0feh,005h,0fch,082h,0feh,000h,009h,07ch	; 95a0  ......|........|
	defb 006h,0ffh,082h,000h,0ffh,004h,07fh,003h,07ch,007h,0ffh,082h,000h,0feh,004h,0fch	; 95b0  ........|.......
	defb 006h,07ch,082h,07eh,0ffh,007h,000h,081h,0feh,004h,07ch,005h,0fch,083h,0feh,000h	; 95c0  .|.~......|.....
	defb 07ch,005h,07fh,082h,0ffh,000h,005h,07ch,003h,07fh,004h,000h,004h,0ffh,004h,000h	; 95d0  |......|........
	defb 081h,0feh,003h,0fch,081h,07fh,007h,07ch,003h,0ffh,005h,000h,002h,0fch,081h,0feh	; 95e0  .......|........
	defb 005h,000h,081h,081h,00ch,083h,004h,080h,00dh,083h,081h,001h,005h,000h,007h,0ffh	; 95f0  ................
	defb 005h,000h,005h,083h,004h,003h,007h,083h,005h,080h,00ch,083h,005h,080h,082h,0ffh	; 9600  ................
	defb 000h,007h,0ffh,082h,000h,001h,004h,003h,004h,083h,005h,003h,082h,001h,000h,003h	; 9610  ................
	defb 083h,081h,001h,008h,000h,081h,081h,003h,083h,004h,000h,08eh,001h,007h,01fh,07fh	; 9620  ................
	defb 0ffh,0fch,070h,078h,038h,03ch,01ch,01eh,00eh,00fh,002h,007h,002h,003h,002h,001h	; 9630  ..px8<..........
	defb 002h,000h,082h,01ch,07eh,002h,0feh,082h,0fch,0f0h,003h,000h,002h,080h,002h,0c0h	; 9640  ....~...........
	defb 002h,0e0h,085h,0f0h,070h,078h,038h,030h,002h,000h,081h,001h,005h,003h,081h,001h	; 9650  ....px80........
	defb 005h,000h,081h,001h,005h,003h,081h,001h,005h,000h,007h,083h,081h,081h,002h,080h	; 9660  ................
	defb 002h,0c0h,083h,00fh,07fh,00fh,007h,000h,081h,0c1h,006h,0ffh,081h,07ch,009h,083h	; 9670  .............|..
	defb 003h,003h,002h,007h,084h,0e0h,0feh,0f8h,000h,07fh,0ffh,07fh,0ffh,07fh,0ffh,01bh	; 9680  ................
	defb 0ffh	; 9690

; ----------------------------------------------------------------------
; DATOS letras_pista: Comprimido: 256 dibujos del partido
;   0x9691..0x9d61  (1744 bytes)
DATA_letras_pista:
	defb 003h,000h,085h,001h,00fh,0feh,0f0h,000h,006h,008h,002h,000h,006h,010h,002h,000h	; 9691  ................
	defb 002h,0ffh,006h,003h,002h,0ffh,006h,0c0h,008h,003h,008h,0c0h,005h,000h,081h,03ch	; 96a1  ...............<
	defb 004h,07eh,081h,03ch,008h,000h,085h,001h,007h,00eh,01ch,038h,002h,000h,081h,001h	; 96b1  .~.<.......8....
	defb 002h,003h,002h,006h,085h,00ch,070h,0e0h,0c0h,080h,004h,000h,081h,00ch,003h,018h	; 96c1  ......p.........
	defb 004h,030h,008h,060h,004h,030h,003h,018h,003h,00ch,084h,006h,007h,003h,001h,002h	; 96d1  .0.`.0..........
	defb 000h,003h,003h,002h,007h,081h,01fh,002h,0ffh,002h,007h,087h,077h,0f7h,0f9h,0c1h	; 96e1  ............w...
	defb 0c3h,003h,0f0h,002h,0fch,002h,0feh,081h,0f0h,002h,007h,083h,003h,0c3h,0c1h,002h	; 96f1  ................
	defb 0feh,081h,070h,004h,007h,081h,0f0h,002h,0feh,002h,0fch,081h,0e0h,004h,000h,002h	; 9701  ..p.............
	defb 007h,082h,077h,0f7h,004h,000h,081h,0f0h,002h,0fch,084h,0feh,0f9h,0c1h,0c3h,002h	; 9711  ..w.............
	defb 003h,082h,0c3h,0c1h,002h,0feh,081h,0f0h,004h,007h,081h,0f0h,002h,0feh,081h,070h	; 9721  ...............p
	defb 002h,007h,004h,000h,081h,0feh,002h,0fch,081h,0e0h,008h,000h,002h,0c0h,082h,0f8h	; 9731  ................
	defb 07fh,006h,000h,088h,080h,0c0h,037h,017h,00bh,006h,002h,001h,002h,003h,002h,0c3h	; 9741  ......7.........
	defb 084h,001h,0feh,001h,000h,002h,007h,010h,000h,002h,0c0h,086h,0f8h,07fh,037h,017h	; 9751  ..............7.
	defb 00bh,006h,002h,000h,083h,080h,0c0h,0f0h,002h,0fch,083h,0feh,002h,001h,002h,003h	; 9761  ................
	defb 002h,0c3h,084h,001h,0feh,001h,000h,002h,007h,004h,000h,002h,007h,085h,077h,0f7h	; 9771  ..............w.
	defb 0f9h,0c1h,0c3h,003h,003h,086h,001h,005h,00dh,00fh,01fh,03fh,002h,007h,081h,0f0h	; 9781  ...........?....
	defb 002h,0feh,002h,0bch,081h,078h,002h,0c0h,082h,0fch,0f8h,004h,000h,002h,078h,081h	; 9791  .....x........x.
	defb 060h,005h,000h,083h,0f9h,0c1h,0c3h,003h,003h,086h,001h,005h,00dh,00fh,01fh,03fh	; 97a1  `..............?
	defb 002h,0c0h,083h,0fch,0f8h,0feh,002h,0bch,003h,078h,081h,060h,004h,000h,002h,07eh	; 97b1  .........x.`...~
	defb 007h,000h,002h,030h,002h,000h,081h,01fh,002h,03fh,086h,07fh,0d5h,055h,057h,054h	; 97c1  ...0.....?...UWT
	defb 07ch,005h,0ceh,083h,07ch,000h,078h,005h,038h,083h,07ch,000h,07ch,002h,0ceh,086h	; 97d1  |...|.x.8.|.|...
	defb 01ch,038h,070h,0feh,000h,07ch,002h,0ceh,081h,01ch,002h,0ceh,08dh,07ch,000h,00ch	; 97e1  .8p..|.......|..
	defb 01ch,03ch,06ch,0cch,0feh,00ch,000h,0fch,0c0h,0fch,002h,00eh,086h,0ceh,07ch,000h	; 97f1  .<l...........|.
	defb 07ch,0c0h,0fch,003h,0ceh,086h,07ch,000h,0feh,0c6h,0ceh,01ch,003h,018h,082h,000h	; 9801  |.....|.........
	defb 07ch,002h,0ceh,081h,07ch,002h,0ceh,083h,07ch,000h,07ch,003h,0ceh,083h,07eh,00eh	; 9811  |...|...|.|...~.
	defb 07ch,002h,000h,002h,018h,002h,000h,002h,018h,08ch,000h,038h,044h,0bah,0a2h,0bah	; 9821  |..........8D...
	defb 044h,038h,000h,008h,00ch,07eh,002h,07fh,083h,07eh,00ch,008h,020h,000h,082h,038h	; 9831  D8...~...~.. ..8
	defb 07ch,002h,0e6h,081h,0feh,002h,0e6h,082h,000h,0fch,002h,0e6h,081h,0fch,002h,0e6h	; 9841  |...............
	defb 083h,0fch,000h,07ch,002h,0eeh,081h,0e0h,002h,0eeh,083h,07ch,000h,0fch,005h,0e6h	; 9851  ...|.......|....
	defb 083h,0fch,000h,0feh,002h,0e0h,081h,0fch,002h,0e0h,083h,0feh,000h,0feh,002h,0e0h	; 9861  ................
	defb 081h,0fch,003h,0e0h,082h,000h,07ch,002h,0e6h,085h,0e0h,0eeh,0e6h,07ch,000h,003h	; 9871  ......|......|..
	defb 0e6h,081h,0feh,003h,0e6h,081h,000h,007h,038h,081h,000h,004h,00eh,002h,0ceh,085h	; 9881  ........8.......
	defb 07ch,000h,0e0h,0e6h,0ech,002h,0f8h,083h,0ech,0e6h,000h,006h,0e0h,084h,0feh,000h	; 9891  |...............
	defb 06ch,0feh,005h,0d6h,083h,000h,0fch,0feh,005h,0e6h,082h,000h,07ch,005h,0e6h,083h	; 98a1  l...........|...
	defb 07ch,000h,0fch,003h,0e6h,081h,0fch,002h,0e0h,082h,000h,07ch,003h,0c6h,085h,0f6h	; 98b1  |..........|....
	defb 0ceh,07eh,000h,0fch,003h,0e6h,081h,0fch,002h,0e6h,089h,000h,07ch,0e6h,0e0h,07ch	; 98c1  .~..........|..|
	defb 006h,0e6h,07ch,000h,002h,0feh,005h,038h,081h,000h,006h,0e6h,082h,07ch,000h,004h	; 98d1  ..|....8.....|..
	defb 0c6h,084h,0eeh,07ch,038h,000h,005h,0d6h,08bh,0feh,06ch,000h,0c6h,0eeh,07ch,038h	; 98e1  ...|8.....l...|8
	defb 07ch,0eeh,0c6h,000h,002h,0c6h,082h,0feh,07ch,003h,038h,081h,000h,002h,0feh,083h	; 98f1  |.......|.8.....
	defb 01ch,038h,070h,002h,0feh,082h,000h,0f8h,002h,0fch,081h,0feh,002h,055h,084h,0d5h	; 9901  .8p..........U..
	defb 035h,0d8h,078h,002h,0f7h,082h,063h,040h,002h,000h,082h,015h,01eh,002h,0efh,082h	; 9911  5.x...c@........
	defb 0c6h,002h,002h,000h,081h,0f8h,002h,0fch,08bh,0feh,0abh,0aah,0eah,02ah,0a8h,078h	; 9921  .............*.x
	defb 088h,0a8h,0ach,07ch,002h,03ch,004h,000h,089h,080h,0c0h,0e0h,070h,038h,01ch,00eh	; 9931  ...|.<......p8..
	defb 007h,001h,003h,000h,006h,003h,002h,0ffh,006h,0c0h,004h,0ffh,006h,003h,002h,0ffh	; 9941  ................
	defb 006h,0c0h,002h,000h,006h,003h,002h,000h,006h,0c0h,085h,000h,00fh,07fh,0f0h,080h	; 9951  ................
	defb 003h,000h,002h,0ffh,006h,003h,002h,0ffh,006h,0c0h,085h,000h,0f0h,0feh,00fh,001h	; 9961  ................
	defb 005h,000h,006h,003h,002h,000h,006h,0c0h,006h,003h,002h,000h,006h,0c0h,002h,000h	; 9971  ................
	defb 006h,003h,002h,000h,006h,0c0h,005h,000h,085h,080h,0f0h,07fh,00fh,000h,006h,003h	; 9981  ................
	defb 002h,0ffh,006h,0c0h,002h,0ffh,006h,003h,002h,0ffh,006h,0c0h,002h,0ffh,003h,000h	; 9991  ................
	defb 089h,080h,0e0h,070h,038h,01ch,00eh,007h,003h,001h,006h,000h,081h,080h,002h,0c0h	; 99a1  ...p8...........
	defb 002h,060h,002h,030h,003h,018h,004h,00ch,008h,006h,004h,00ch,003h,018h,081h,030h	; 99b1  .`.0...........0
	defb 004h,000h,084h,001h,003h,007h,00eh,002h,030h,084h,060h,0e0h,0c0h,080h,002h,000h	; 99c1  ........0.`.....
	defb 085h,01ch,038h,070h,0e0h,080h,003h,000h,002h,0ffh,00eh,003h,003h,000h,005h,003h	; 99d1  ..8p............
	defb 003h,000h,002h,0ffh,003h,000h,003h,003h,002h,0ffh,006h,000h,086h,0e0h,030h,0f8h	; 99e1  ..............0.
	defb 024h,018h,0feh,002h,026h,081h,0ffh,002h,025h,081h,0ffh,002h,025h,081h,0ffh,002h	; 99f1  $...&...%...%...
	defb 025h,081h,0ffh,002h,025h,081h,0ffh,002h,026h,085h,0feh,024h,02ch,0f8h,030h,002h	; 9a01  %...%...&..$,.0.
	defb 0e0h,086h,030h,028h,0fch,024h,026h,0feh,002h,025h,081h,0ffh,002h,025h,081h,0ffh	; 9a11  ..0(.$&..%...%..
	defb 002h,025h,081h,0ffh,002h,025h,081h,0ffh,002h,025h,081h,0feh,002h,026h,005h,003h	; 9a21  .%...%...%...&..
	defb 006h,000h,002h,0ffh,003h,003h,085h,0fch,024h,028h,0f0h,0e0h,003h,000h,006h,003h	; 9a31  ........$(......
	defb 004h,0ffh,081h,01fh,002h,007h,00bh,003h,08ah,00fh,003h,0a7h,007h,027h,087h,001h	; 9a41  .............'..
	defb 01dh,0f0h,0f8h,002h,001h,084h,0fch,0e0h,0a0h,0f8h,002h,00eh,08ch,0f0h,030h,0f0h	; 9a51  ..............0.
	defb 0f8h,0fch,0feh,001h,081h,0b0h,0e3h,0a3h,0c3h,002h,001h,003h,0ffh,082h,01fh,00fh	; 9a61  ................
	defb 002h,007h,083h,001h,01ch,0f3h,002h,0f0h,088h,0fch,0ffh,060h,0f8h,0a0h,0eeh,00fh	; 9a71  ...........`....
	defb 01dh,002h,03dh,08bh,039h,07bh,081h,0c0h,0a0h,0f0h,0b8h,0c0h,081h,001h,007h,002h	; 9a81  ..=.9{..........
	defb 0ffh,002h,0e3h,08eh,0c3h,001h,0ffh,0b0h,0f8h,0a0h,0e0h,0ffh,081h,0ffh,0c1h,0d0h	; 9a91  ................
	defb 0f0h,0d8h,004h,0f8h,081h,0fch,003h,003h,088h,0a0h,0e0h,0a0h,0e0h,081h,003h,007h	; 9aa1  ................
	defb 01fh,004h,0f8h,08ah,0fch,07eh,0c0h,0a3h,0fbh,0a3h,0c3h,07fh,003h,0a0h,002h,0f0h	; 9ab1  .....~..........
	defb 081h,0c0h,002h,001h,092h,003h,007h,0c3h,080h,09fh,04fh,00fh,04eh,001h,00dh,0f0h	; 9ac1  ..........O.N...
	defb 0f8h,0ffh,0f8h,0c3h,060h,0f8h,063h,002h,007h,082h,0f0h,030h,002h,0f0h,002h,0f8h	; 9ad1  ....`.c....0....
	defb 086h,001h,081h,0b0h,0e3h,0a3h,0c3h,002h,001h,002h,0ffh,002h,0c3h,09dh,0f3h,00fh	; 9ae1  ................
	defb 003h,0b1h,00eh,0f0h,0f8h,0fch,08ch,08eh,003h,060h,0c3h,0efh,0f0h,0e1h,0f1h,071h	; 9af1  .........`.....q
	defb 079h,07bh,081h,0c0h,040h,0e0h,060h,0c0h,081h,001h,007h,002h,0ffh,08ah,00fh,007h	; 9b01  y{..@.`.........
	defb 0c3h,001h,0ffh,0f8h,0a0h,0e0h,0ffh,081h,002h,0ffh,085h,0c1h,0f0h,0b0h,0f8h,0b8h	; 9b11  ................
	defb 003h,0f8h,081h,0fch,003h,003h,087h,0a0h,0e0h,0a0h,0e0h,081h,083h,087h,002h,08fh	; 9b21  ................
	defb 002h,088h,08bh,0f8h,0fch,07eh,0c0h,07fh,0f8h,07fh,0c3h,07fh,003h,0a0h,002h,0f0h	; 9b31  .....~..........
	defb 085h,0c0h,001h,0ffh,001h,003h,008h,000h,002h,0ffh,081h,0f8h,002h,0e0h,003h,0c0h	; 9b41  ................
	defb 002h,0ffh,006h,000h,008h,0c0h,003h,0ffh,082h,0f8h,0f0h,002h,0e0h,002h,080h,085h	; 9b51  ................
	defb 081h,00dh,0c7h,0c5h,0c3h,002h,080h,002h,070h,088h,00fh,00ch,00fh,01fh,03fh,07fh	; 9b61  ........p.....?.
	defb 00fh,01fh,002h,080h,095h,03fh,007h,005h,01fh,0f0h,0c0h,0e5h,0e0h,0e4h,0e1h,080h	; 9b71  .....?..........
	defb 0b8h,00dh,01fh,005h,007h,0ffh,081h,0ffh,083h,0e0h,002h,0ffh,002h,0c7h,08fh,0c3h	; 9b81  ................
	defb 080h,0ffh,081h,003h,005h,00fh,01dh,003h,081h,080h,005h,077h,0f0h,0b8h,002h,0bch	; 9b91  ...........w....
	defb 084h,09ch,0deh,038h,0cfh,002h,00fh,085h,03fh,0ffh,006h,01fh,005h,002h,00fh,081h	; 9ba1  ...8....?.......
	defb 003h,002h,080h,089h,0c0h,0e0h,07eh,003h,0c5h,0dfh,0c5h,0c3h,0feh,002h,0c0h,082h	; 9bb1  ......~.........
	defb 0e0h,0f8h,004h,01fh,081h,03fh,003h,0c0h,088h,005h,007h,005h,007h,081h,00bh,00fh	; 9bc1  .....?..........
	defb 01bh,004h,01fh,081h,03fh,002h,0ffh,002h,0c3h,08ah,0cfh,0f0h,0c0h,08dh,080h,081h	; 9bd1  ....?...........
	defb 00dh,0c7h,0c5h,0c3h,002h,080h,002h,0e0h,082h,00fh,00ch,002h,00fh,002h,01fh,095h	; 9be1  ................
	defb 00fh,01fh,0ffh,01fh,0c3h,006h,01fh,0c6h,0c3h,001h,0f9h,0f2h,0f0h,072h,080h,0b0h	; 9bf1  .............r..
	defb 01fh,005h,007h,0ffh,081h,002h,0ffh,082h,083h,0e0h,002h,0ffh,09eh,0f0h,0e0h,0c3h	; 9c01  ................
	defb 080h,0ffh,081h,003h,002h,007h,006h,003h,081h,080h,0c3h,0f7h,00fh,087h,08fh,08eh	; 9c11  ................
	defb 09eh,0deh,070h,00fh,01fh,03fh,031h,071h,0c0h,006h,005h,002h,00fh,08fh,003h,080h	; 9c21  ..p..?1q........
	defb 0ffh,080h,0c0h,07eh,003h,0feh,01fh,0feh,0c3h,0feh,0c0h,0c1h,0e1h,002h,0f1h,002h	; 9c31  ...~............
	defb 011h,082h,01fh,03fh,003h,0c0h,089h,005h,007h,005h,007h,081h,00fh,00dh,01fh,01dh	; 9c41  ...?............
	defb 003h,01fh,081h,03fh,006h,000h,002h,0ffh,003h,0c0h,002h,0e0h,081h,0f8h,004h,0ffh	; 9c51  ...?............
	defb 00eh,0c0h,007h,000h,081h,001h,002h,000h,08bh,007h,01fh,03ch,070h,0e0h,0c0h,003h	; 9c61  ...........<p...
	defb 007h,006h,00eh,00ch,003h,018h,081h,080h,007h,000h,004h,030h,008h,060h,004h,030h	; 9c71  ...........0.`.0
	defb 003h,018h,085h,00ch,00eh,006h,007h,003h,007h,000h,082h,080h,001h,007h,000h,086h	; 9c81  ................
	defb 0c0h,0e0h,070h,03ch,01fh,007h,005h,000h,083h,007h,00ch,01fh,002h,024h,003h,0c0h	; 9c91  ..p<.........$..
	defb 002h,0ffh,006h,000h,002h,0ffh,006h,000h,005h,0c0h,081h,07fh,002h,064h,081h,0ffh	; 9ca1  .............d..
	defb 002h,0a4h,081h,0ffh,002h,0a4h,081h,0ffh,002h,0a4h,081h,0ffh,002h,0a4h,081h,0ffh	; 9cb1  ................
	defb 002h,064h,081h,07fh,002h,024h,082h,01fh,00ch,002h,007h,089h,00ch,014h,03fh,024h	; 9cc1  .d...$........?$
	defb 064h,07fh,064h,0a4h,0ffh,002h,0a4h,081h,0ffh,002h,0a4h,081h,0ffh,002h,0a4h,081h	; 9cd1  d.d.............
	defb 0ffh,002h,0a4h,081h,07fh,002h,064h,085h,03fh,024h,014h,00fh,007h,006h,000h,002h	; 9ce1  ......d.?$......
	defb 0ffh,009h,0c0h,002h,0ffh,002h,000h,006h,008h,002h,000h,006h,010h,083h,00fh,0ffh	; 9cf1  ................
	defb 0f0h,005h,000h,083h,0f0h,0ffh,00fh,007h,000h,086h,0e0h,0f8h,03ch,00eh,007h,003h	; 9d01  ............<...
	defb 007h,000h,081h,080h,005h,0c0h,003h,000h,083h,0c0h,0e0h,060h,002h,030h,003h,018h	; 9d11  ...........`.0..
	defb 005h,000h,083h,080h,081h,083h,005h,000h,083h,001h,081h,0c1h,004h,00ch,004h,006h	; 9d21  ................
	defb 083h,083h,081h,080h,005h,000h,083h,0c1h,081h,001h,005h,000h,004h,006h,004h,00ch	; 9d31  ................
	defb 007h,000h,081h,001h,003h,018h,002h,030h,083h,060h,0e0h,0c0h,005h,000h,083h,0f0h	; 9d41  .......0.`......
	defb 0ffh,00fh,005h,000h,089h,00fh,0ffh,0f0h,003h,007h,00eh,03ch,0f8h,0e0h,07fh,000h	; 9d51  ...........<....

; ----------------------------------------------------------------------
; DATOS colores_titulo: Comprimido: sus colores
;   0x9d61..0x9fe3  (642 bytes)
DATA_colores_titulo:
	defb 008h,007h,003h,0eeh,004h,0ech,083h,0e1h,0e9h,094h,004h,0b4h,082h,094h,0e9h,002h	; 9d61  ................
	defb 0b1h,002h,0b9h,081h,0a9h,003h,0d9h,002h,0c9h,002h,0b3h,081h,063h,003h,0b6h,082h	; 9d71  ............c...
	defb 0e4h,0c4h,004h,0cbh,002h,0b4h,002h,011h,006h,017h,002h,011h,006h,007h,003h,0b1h	; 9d81  ................
	defb 086h,0a1h,011h,0c1h,0cch,0c4h,0e9h,002h,0eeh,004h,0e3h,082h,033h,0d1h,005h,0b1h	; 9d91  ............3...
	defb 082h,0d1h,0edh,002h,0b6h,081h,0a6h,005h,043h,082h,0a4h,043h,003h,0d3h,081h,0ddh	; 9da1  ........C..C....
	defb 002h,0b1h,008h,017h,002h,0b4h,002h,0a4h,081h,0e4h,003h,0edh,081h,083h,005h,0b8h	; 9db1  ................
	defb 082h,086h,0e3h,003h,0edh,005h,0e3h,082h,0a4h,0b4h,005h,0b1h,081h,041h,002h,0b1h	; 9dc1  .............A..
	defb 081h,0b4h,004h,0d4h,081h,0e4h,002h,0eeh,003h,0c2h,085h,0ech,0e1h,0b1h,0e9h,094h	; 9dd1  ................
	defb 004h,0b4h,082h,094h,0e9h,002h,0a1h,002h,0b9h,081h,0a9h,003h,0d9h,002h,0c9h,082h	; 9de1  ................
	defb 033h,083h,004h,0b6h,002h,0e4h,004h,0cbh,002h,0b4h,003h,0b1h,082h,011h,0c1h,002h	; 9df1  3...............
	defb 0cch,082h,0c4h,0e9h,002h,0eeh,004h,0e3h,082h,033h,0d1h,005h,0b1h,085h,0d1h,0edh	; 9e01  .........3......
	defb 0b6h,0a6h,0a3h,005h,043h,081h,0a4h,005h,0d3h,082h,0d1h,0b1h,002h,0b4h,002h,0a4h	; 9e11  ....C...........
	defb 082h,0d4h,0ddh,002h,0edh,088h,083h,0b8h,0b6h,0b8h,0b6h,0b8h,086h,0e3h,004h,0edh	; 9e21  ................
	defb 002h,0eah,002h,0e3h,07fh,0f0h,07fh,0f0h,07fh,0f0h,07fh,0f0h,004h,0f0h,004h,007h	; 9e31  ................
	defb 009h,057h,003h,007h,006h,057h,002h,011h,006h,057h,004h,011h,006h,087h,002h,011h	; 9e41  .W...W...W......
	defb 006h,087h,002h,007h,006h,087h,002h,007h,006h,087h,081h,007h,004h,057h,003h,007h	; 9e51  .............W..
	defb 002h,055h,006h,087h,002h,055h,006h,087h,081h,007h,004h,057h,005h,007h,004h,087h	; 9e61  .U...U.....W....
	defb 002h,057h,002h,007h,005h,087h,003h,057h,004h,087h,002h,007h,081h,057h,005h,087h	; 9e71  .W.....W.....W..
	defb 002h,007h,006h,087h,002h,007h,006h,087h,005h,007h,004h,057h,081h,007h,006h,087h	; 9e81  ...........W....
	defb 002h,055h,006h,087h,002h,055h,006h,087h,002h,011h,006h,087h,002h,011h,003h,007h	; 9e91  .U...U..........
	defb 009h,057h,006h,007h,01eh,057h,004h,007h,00ah,057h,002h,007h,005h,057h,003h,007h	; 9ea1  .W...W...W...W..
	defb 008h,0ffh,081h,000h,007h,0d0h,007h,0b0h,002h,000h,006h,0b0h,002h,000h,006h,0d0h	; 9eb1  ................
	defb 002h,000h,007h,0d0h,007h,0b0h,002h,000h,007h,0b0h,007h,0d0h,002h,000h,007h,0d0h	; 9ec1  ................
	defb 007h,0b0h,002h,000h,007h,0b0h,007h,0d0h,002h,000h,007h,0d0h,007h,0b0h,002h,000h	; 9ed1  ................
	defb 007h,0b0h,007h,0d0h,002h,000h,007h,0d0h,007h,0b0h,002h,000h,007h,0b0h,005h,0d0h	; 9ee1  ................
	defb 004h,000h,002h,0ddh,005h,0d0h,005h,0b0h,002h,0bbh,002h,000h,007h,0b0h,007h,0d0h	; 9ef1  ................
	defb 002h,000h,007h,0d0h,007h,0b0h,081h,000h,007h,0d0h,082h,000h,077h,004h,0f5h,084h	; 9f01  ............w...
	defb 075h,077h,000h,077h,004h,0ffh,003h,0f5h,081h,075h,004h,0f5h,002h,075h,081h,000h	; 9f11  uw.w.....u...u..
	defb 009h,0f5h,004h,0ffh,002h,077h,082h,000h,077h,007h,0f5h,081h,077h,004h,0ffh,002h	; 9f21  .....w..w...w...
	defb 077h,082h,000h,075h,00ah,0f5h,082h,075h,077h,007h,000h,081h,075h,008h,0f5h,002h	; 9f31  w..u...uw...u...
	defb 075h,081h,000h,005h,0f5h,083h,075h,077h,000h,008h,0f5h,004h,000h,081h,077h,003h	; 9f41  u.....uw......w.
	defb 0ffh,004h,000h,081h,075h,00bh,0f5h,081h,0ffh,002h,077h,005h,000h,081h,0f5h,002h	; 9f51  ....u.....w.....
	defb 075h,005h,000h,081h,0c3h,01ch,0c9h,002h,0c3h,005h,000h,081h,033h,004h,099h,002h	; 9f61  u...........3...
	defb 033h,005h,000h,010h,0c9h,081h,0c3h,014h,0c9h,084h,0c3h,033h,000h,033h,004h,099h	; 9f71  3..........3.3..
	defb 002h,033h,082h,000h,0c3h,00ch,0c9h,002h,0c3h,081h,000h,002h,0c9h,002h,0c3h,008h	; 9f81  .3..............
	defb 000h,081h,0c3h,003h,0c9h,004h,000h,004h,0b0h,081h,0bbh,00eh,0b0h,081h,040h,002h	; 9f91  ..............@.
	defb 000h,006h,0b0h,003h,000h,002h,0b0h,089h,040h,0b0h,040h,0b0h,040h,0b0h,040h,0b0h	; 9fa1  ........@.@.@.@.
	defb 040h,002h,000h,081h,0c3h,004h,0c9h,002h,0c3h,005h,000h,081h,0c3h,004h,0c9h,002h	; 9fb1  @...............
	defb 0c3h,005h,000h,00ch,0c9h,081h,093h,002h,030h,007h,000h,082h,030h,033h,005h,099h	; 9fc1  ........0...03..
	defb 081h,093h,00eh,0c9h,081h,093h,002h,030h,081h,000h,07fh,0ffh,07fh,0ffh,07fh,0ffh	; 9fd1  .......0........
	defb 01bh,0ffh	; 9fe1

; ----------------------------------------------------------------------
; DATOS colores_pista: Comprimido: sus colores
;   0x9fe3..0xa3c3  (992 bytes)
DATA_colores_pista:
	defb 008h,057h,006h,097h,002h,007h,006h,097h,002h,007h,002h,011h,006h,057h,002h,011h	; 9fe3  .W...........W..
	defb 016h,057h,005h,007h,006h,097h,008h,007h,005h,057h,002h,007h,00ah,057h,004h,007h	; 9ff3  .W.......W...W..
	defb 01eh,057h,002h,007h,006h,017h,002h,011h,003h,0e7h,002h,0e1h,002h,0feh,081h,0f7h	; a003  .W..............
	defb 005h,057h,081h,0f5h,002h,051h,081h,0f7h,002h,0feh,002h,0e5h,003h,0e7h,002h,051h	; a013  .W...Q.........Q
	defb 081h,0f5h,003h,057h,002h,0e7h,004h,007h,003h,0e7h,081h,0e1h,004h,007h,004h,057h	; a023  ...W...........W
	defb 081h,0e1h,002h,0feh,002h,0f7h,002h,0feh,083h,0e5h,057h,0f5h,004h,051h,083h,0f5h	; a033  ..........W..Q..
	defb 057h,0e5h,003h,0e7h,004h,007h,002h,057h,002h,0e7h,008h,007h,002h,0feh,082h,0e1h	; a043  W......W........
	defb 0e7h,006h,007h,005h,0e7h,002h,057h,003h,0f7h,003h,0feh,083h,0e5h,057h,007h,002h	; a053  ......W......W..
	defb 0e7h,008h,007h,008h,0f0h,002h,0feh,081h,0e1h,004h,0e7h,081h,057h,002h,007h,002h	; a063  ............W...
	defb 0e7h,005h,057h,003h,0f7h,003h,0feh,083h,0e5h,057h,007h,002h,0e7h,004h,007h,003h	; a073  ..W......W......
	defb 0e7h,002h,0e1h,002h,0feh,004h,0f7h,002h,057h,003h,0e7h,002h,051h,081h,0f5h,003h	; a083  ........W...Q...
	defb 057h,002h,0e7h,002h,0feh,002h,0e7h,004h,007h,003h,0e7h,005h,007h,081h,0e1h,002h	; a093  W...............
	defb 0feh,004h,0f7h,082h,047h,057h,003h,0e7h,002h,0feh,002h,0e7h,082h,057h,047h,005h	; a0a3  ....GW.......WG.
	defb 0e7h,081h,007h,010h,0f0h,003h,017h,081h,0f7h,004h,0f1h,07fh,0f0h,081h,0f0h,008h	; a0b3  ................
	defb 003h,07fh,0f0h,051h,0f0h,003h,017h,081h,0f7h,006h,0f1h,003h,017h,081h,0f7h,002h	; a0c3  ...Q............
	defb 007h,002h,0f1h,003h,017h,081h,0f7h,002h,007h,003h,017h,081h,0f7h,009h,0f1h,081h	; a0d3  ................
	defb 0f7h,002h,0b7h,004h,007h,009h,057h,003h,007h,006h,057h,002h,011h,006h,057h,004h	; a0e3  ......W...W...W.
	defb 011h,006h,097h,002h,011h,006h,097h,002h,007h,006h,097h,002h,007h,006h,097h,081h	; a0f3  ................
	defb 007h,004h,057h,003h,007h,002h,055h,006h,097h,002h,055h,006h,097h,081h,007h,004h	; a103  ..W...U...U.....
	defb 057h,005h,007h,004h,097h,002h,057h,002h,007h,005h,097h,003h,057h,004h,097h,002h	; a113  W.....W.....W...
	defb 007h,081h,057h,005h,097h,002h,007h,006h,097h,002h,007h,006h,097h,005h,007h,004h	; a123  ..W.............
	defb 057h,081h,007h,006h,097h,002h,055h,006h,097h,002h,055h,006h,097h,002h,011h,006h	; a133  W.....U...U.....
	defb 097h,002h,011h,003h,007h,009h,057h,006h,007h,01eh,057h,004h,007h,00ah,057h,002h	; a143  ......W...W...W.
	defb 007h,005h,057h,003h,007h,002h,011h,026h,097h,038h,017h,010h,097h,008h,017h,006h	; a153  ..W....&.8......
	defb 097h,002h,017h,002h,011h,00eh,017h,082h,0e4h,0c4h,004h,0cbh,002h,0b4h,002h,0c9h	; a163  ................
	defb 002h,0b3h,081h,063h,003h,0b6h,002h,0b1h,002h,0b9h,081h,0a9h,003h,0d9h,082h,0e9h	; a173  ...c............
	defb 094h,004h,0b4h,082h,094h,0e9h,003h,0eeh,004h,0ech,083h,0e1h,0a4h,043h,003h,0d3h	; a183  .............C..
	defb 081h,0ddh,002h,0b1h,002h,0b6h,081h,0a6h,005h,043h,081h,0d1h,005h,0b1h,083h,0d1h	; a193  .........C......
	defb 0edh,0e9h,002h,0eeh,002h,0b3h,002h,0e3h,081h,033h,003h,0b1h,085h,0a1h,011h,0c1h	; a1a3  .........3......
	defb 0cch,0c4h,002h,0b1h,081h,0b4h,004h,0d4h,083h,0e4h,0a4h,0b4h,005h,0b1h,081h,041h	; a1b3  ...............A
	defb 003h,0edh,005h,0e3h,081h,083h,003h,0b8h,002h,0d8h,082h,0d6h,0e3h,002h,0b4h,002h	; a1c3  ................
	defb 0a4h,081h,0e4h,003h,0edh,002h,0e4h,004h,0cbh,002h,0b4h,002h,0c9h,083h,033h,083h	; a1d3  ..............3.
	defb 086h,003h,0b6h,002h,0a1h,002h,0b9h,081h,0a9h,003h,0d9h,082h,0e9h,094h,004h,0b4h	; a1e3  ................
	defb 082h,094h,0e9h,002h,0eeh,002h,0b2h,082h,0a2h,0ech,002h,0e1h,081h,0a4h,005h,0d3h	; a1f3  ................
	defb 085h,0d1h,0b1h,0b6h,0a6h,0a3h,005h,043h,081h,0d1h,005h,0b1h,083h,0d1h,0edh,0e9h	; a203  .......C........
	defb 002h,0eeh,004h,0e3h,081h,033h,003h,0b1h,082h,011h,0c1h,002h,0cch,081h,0c4h,002h	; a213  .....3..........
	defb 0b1h,002h,0b4h,003h,0d4h,083h,0e4h,0a4h,0b4h,005h,0b1h,081h,041h,004h,0edh,002h	; a223  ............A...
	defb 0eah,002h,0e3h,088h,083h,0b8h,086h,0b8h,0b6h,0b8h,0d6h,0e3h,002h,0b4h,002h,0a4h	; a233  ................
	defb 082h,0d4h,0ddh,002h,0edh,008h,007h,002h,011h,006h,017h,002h,011h,006h,007h,008h	; a243  ................
	defb 017h,003h,0eeh,004h,0ech,083h,0e1h,0e9h,094h,004h,0b4h,082h,094h,0e9h,002h,0b1h	; a253  ................
	defb 002h,0b9h,081h,0a9h,003h,0d9h,002h,0c9h,002h,0b3h,081h,063h,003h,0b6h,082h,0e4h	; a263  ...........c....
	defb 0c4h,004h,0cbh,002h,0b4h,003h,0b1h,086h,0a1h,011h,0c1h,0cch,0c4h,0e9h,002h,0eeh	; a273  ................
	defb 004h,0e3h,082h,033h,0d1h,005h,0b1h,082h,0d1h,0edh,002h,0b6h,081h,0a6h,005h,043h	; a283  ...3...........C
	defb 082h,0a4h,043h,003h,0d3h,081h,0ddh,002h,0b1h,002h,0b4h,002h,0a4h,081h,0e4h,003h	; a293  ..C.............
	defb 0edh,081h,083h,005h,0b8h,082h,086h,0e3h,003h,0edh,005h,0e3h,082h,0a4h,0b4h,005h	; a2a3  ................
	defb 0b1h,081h,041h,002h,0b1h,081h,0b4h,004h,0d4h,081h,0e4h,002h,0eeh,003h,0c2h,085h	; a2b3  ..A.............
	defb 0ech,0e1h,0b1h,0e9h,094h,004h,0b4h,082h,094h,0e9h,002h,0a1h,002h,0b9h,081h,0a9h	; a2c3  ................
	defb 003h,0d9h,002h,0c9h,082h,033h,083h,004h,0b6h,002h,0e4h,004h,0cbh,002h,0b4h,003h	; a2d3  .....3..........
	defb 0b1h,082h,011h,0c1h,002h,0cch,082h,0c4h,0e9h,002h,0eeh,004h,0e3h,082h,033h,0d1h	; a2e3  ..............3.
	defb 005h,0b1h,085h,0d1h,0edh,0b6h,0a6h,0a3h,005h,043h,081h,0a4h,005h,0d3h,082h,0d1h	; a2f3  .........C......
	defb 0b1h,002h,0b4h,002h,0a4h,082h,0d4h,0ddh,002h,0edh,088h,083h,0b8h,0b6h,0b8h,0b6h	; a303  ................
	defb 0b8h,086h,0e3h,004h,0edh,002h,0eah,002h,0e3h,082h,0a4h,0b4h,005h,0b1h,081h,041h	; a313  ...............A
	defb 002h,0b1h,002h,0b4h,003h,0d4h,081h,0e4h,006h,007h,002h,011h,006h,017h,004h,011h	; a323  ................
	defb 00eh,097h,007h,007h,081h,097h,002h,007h,00fh,097h,007h,007h,018h,097h,007h,007h	; a333  ................
	defb 002h,097h,007h,007h,006h,097h,002h,007h,008h,017h,003h,097h,002h,099h,003h,097h	; a343  ................
	defb 003h,007h,002h,099h,006h,007h,005h,097h,003h,017h,081h,011h,002h,017h,081h,011h	; a353  ................
	defb 002h,017h,081h,011h,002h,017h,081h,011h,002h,017h,081h,011h,011h,017h,081h,011h	; a363  ................
	defb 002h,017h,081h,011h,002h,017h,081h,011h,002h,017h,081h,011h,00ah,017h,003h,007h	; a373  ................
	defb 00eh,097h,002h,011h,002h,007h,006h,097h,002h,007h,007h,097h,082h,099h,097h,005h	; a383  ................
	defb 007h,083h,097h,099h,097h,007h,007h,006h,097h,007h,007h,011h,097h,005h,007h,003h	; a393  ................
	defb 097h,005h,007h,00eh,097h,005h,007h,003h,097h,005h,007h,008h,097h,007h,007h,009h	; a3a3  ................
	defb 097h,005h,007h,083h,097h,099h,097h,005h,007h,082h,097h,099h,007h,097h,002h,007h	; a3b3  ................

; ----------------------------------------------------------------------
; DATOS dibujos_sprites: Comprimido: 64 sprites de 16 x 16
;   0xa3c3..0xaa44  (1665 bytes)
DATA_dibujos_sprites:
	defb 084h,000h,003h,007h,000h,002h,00fh,08bh,003h,039h,005h,001h,005h,039h,003h,007h	; a3c3  .........9...9..
	defb 004h,003h,0e0h,002h,0f8h,082h,0f0h,078h,002h,0bch,089h,0a4h,0beh,0a6h,0beh,0a4h	; a3d3  .......x........
	defb 0a5h,07bh,0f8h,0e0h,003h,000h,081h,007h,002h,000h,089h,07ch,0c6h,0fah,0feh,0fah	; a3e3  .{.........|....
	defb 0c6h,07ch,000h,003h,005h,000h,081h,084h,003h,042h,003h,041h,083h,043h,042h,084h	; a3f3  .|.......B.A.CB.
	defb 002h,000h,08ah,003h,004h,007h,003h,039h,005h,001h,005h,039h,003h,002h,00fh,08dh	; a403  .......9...9....
	defb 000h,007h,003h,000h,0e0h,0f8h,07bh,0a5h,0a4h,0beh,0a6h,0beh,0a4h,002h,0bch,082h	; a413  ......{.........
	defb 078h,0f0h,002h,0f8h,08bh,0e0h,000h,003h,000h,07ch,0c6h,0fah,0feh,0fah,0c6h,07ch	; a423  x........|.....|
	defb 002h,000h,081h,007h,005h,000h,083h,084h,042h,043h,003h,041h,081h,043h,002h,042h	; a433  ........BC.A.C.B
	defb 081h,084h,004h,000h,081h,007h,002h,01fh,082h,00fh,01eh,002h,03dh,08dh,025h,07dh	; a443  ............=.%}
	defb 065h,07dh,025h,0a5h,0deh,01fh,007h,000h,0c0h,0e0h,000h,002h,0f0h,08ah,0c0h,09ch	; a453  e}%.............
	defb 0a0h,080h,0a0h,09ch,0c0h,0e0h,020h,0c0h,004h,000h,081h,021h,002h,042h,081h,0c2h	; a463  ...... ....!.B..
	defb 003h,082h,083h,0c2h,042h,021h,005h,000h,081h,0e0h,002h,000h,093h,0ceh,063h,05fh	; a473  ....B!........c_
	defb 07eh,05fh,063h,0ceh,000h,0c0h,000h,007h,01fh,0deh,0c5h,045h,07dh,065h,07dh,025h	; a483  ~_c........E}e}%
	defb 002h,03dh,082h,01eh,00fh,002h,01fh,08bh,007h,0c0h,020h,0e0h,0c0h,09ch,0a0h,080h	; a493  .=........ .....
	defb 0a0h,09ch,0c0h,002h,0f0h,083h,000h,0e0h,0c0h,003h,000h,083h,021h,042h,0c2h,003h	; a4a3  ............!B..
	defb 082h,081h,0c2h,002h,042h,081h,021h,005h,000h,089h,0c0h,000h,03eh,063h,05fh,07fh	; a4b3  ....B.!.....>c_.
	defb 05fh,063h,03eh,002h,000h,081h,0e0h,003h,000h,094h,007h,00ch,00bh,000h,00eh,001h	; a4c3  _c>.............
	defb 000h,001h,00eh,020h,03fh,008h,007h,00fh,003h,000h,0c0h,020h,0d8h,0dch,004h,06ch	; a4d3  ... ?...... ...l
	defb 085h,05ch,0dch,0b8h,078h,0e0h,002h,0f0h,093h,0e0h,000h,003h,004h,01fh,031h,03eh	; a4e3  .\..x.........1>
	defb 03fh,03eh,031h,01fh,000h,037h,038h,010h,004h,007h,000h,0c0h,002h,020h,004h,090h	; a4f3  ?>1..78...... ..
	defb 084h,0a0h,020h,040h,080h,004h,000h,081h,007h,002h,00fh,085h,01fh,018h,03fh,030h	; a503  .. @..........?0
	defb 027h,002h,000h,088h,001h,007h,000h,003h,000h,003h,000h,080h,002h,0c0h,08ch,078h	; a513  '..............x
	defb 0b8h,05ch,02ch,0ach,02ch,0ach,02ch,05ch,0d8h,020h,0c0h,004h,000h,084h,007h,000h	; a523  .\,.,.,\. ......
	defb 00fh,018h,002h,01fh,086h,01eh,018h,00fh,004h,00bh,00ch,004h,000h,090h,080h,040h	; a533  ...............@
	defb 0a0h,0d0h,050h,0d0h,050h,0d0h,0a0h,002h,0c0h,000h,002h,007h,003h,001h,00eh,000h	; a543  ..P.P...........
	defb 084h,0c0h,0f0h,07ch,01eh,003h,007h,003h,00eh,002h,01ch,081h,00ch,002h,000h,083h	; a553  ...|............
	defb 00eh,007h,001h,00eh,000h,084h,080h,0e0h,078h,01eh,003h,007h,003h,00eh,002h,01ch	; a563  ........x.......
	defb 087h,00ch,000h,004h,00eh,007h,003h,001h,007h,000h,002h,001h,005h,000h,08dh,080h	; a573  ................
	defb 0c0h,0e0h,070h,031h,01ch,03ch,078h,0f0h,0e0h,0c0h,080h,000h,002h,018h,081h,01ch	; a583  ..p1.<x.........
	defb 002h,00ch,002h,00eh,003h,006h,002h,007h,084h,01fh,07eh,0f8h,060h,010h,000h,081h	; a593  ..........~.`...
	defb 007h,002h,00fh,085h,007h,01eh,01dh,03bh,03ah,004h,036h,094h,03bh,01bh,004h,003h	; a5a3  .......;:.6.;...
	defb 000h,0c0h,0f0h,0e0h,010h,0fch,004h,070h,080h,000h,080h,070h,000h,0d0h,030h,0e0h	; a5b3  .......p...p..0.
	defb 004h,000h,084h,001h,002h,004h,005h,004h,009h,002h,004h,09eh,003h,00ch,0e0h,020h	; a5c3  ............... 
	defb 008h,01ch,0ech,000h,0f8h,08ch,07ch,0fch,07ch,08ch,0f8h,028h,0c0h,000h,003h,004h	; a5d3  ......|.|..(....
	defb 01bh,03ah,034h,036h,034h,036h,034h,03ah,01dh,01eh,002h,003h,088h,001h,000h,0c0h	; a5e3  .:46464:........
	defb 000h,0c0h,000h,0e0h,080h,002h,000h,085h,0e4h,00ch,0fch,018h,0f8h,002h,0f0h,08dh	; a5f3  ................
	defb 0e0h,000h,003h,004h,006h,00bh,00ah,00bh,00ah,00bh,005h,002h,001h,004h,000h,086h	; a603  ................
	defb 030h,0d0h,020h,0f0h,018h,078h,002h,0f8h,084h,018h,0f0h,000h,0e0h,005h,000h,081h	; a613  0. ..x..........
	defb 030h,002h,038h,003h,070h,003h,0e0h,084h,078h,03eh,00fh,003h,00eh,000h,086h,080h	; a623  0.8.p...x>......
	defb 0c0h,0e0h,040h,000h,030h,002h,038h,003h,070h,003h,0e0h,084h,078h,01eh,007h,001h	; a633  ..@.0.8.p...x...
	defb 00eh,000h,083h,080h,0e0h,070h,002h,000h,08ch,001h,003h,007h,00fh,01eh,03ch,038h	; a643  .....p........<8
	defb 01ch,00eh,007h,003h,001h,005h,000h,002h,080h,007h,000h,085h,080h,0c0h,0e0h,070h	; a653  ...............p
	defb 020h,010h,000h,084h,006h,01fh,07eh,0f8h,002h,0e0h,002h,060h,081h,006h,002h,070h	; a663   .....~....`...p
	defb 002h,030h,081h,038h,002h,018h,002h,000h,002h,001h,006h,000h,084h,001h,003h,007h	; a673  .0.8............
	defb 00eh,002h,018h,082h,000h,0c0h,002h,0e0h,088h,0f0h,070h,078h,038h,070h,0e0h,0c0h	; a683  ..........px8p..
	defb 080h,004h,000h,002h,018h,084h,00eh,007h,003h,001h,006h,000h,002h,001h,006h,000h	; a693  ................
	defb 088h,080h,0c0h,0e0h,070h,038h,078h,070h,0f0h,002h,0e0h,081h,0c0h,002h,000h,081h	; a6a3  ....p8xp........
	defb 003h,002h,007h,088h,00fh,00eh,01eh,01ch,00eh,007h,003h,001h,006h,000h,002h,080h	; a6b3  ................
	defb 006h,000h,084h,080h,0c0h,0e0h,070h,002h,018h,004h,000h,088h,001h,003h,007h,00eh	; a6c3  ......p.........
	defb 01ch,01eh,00eh,00fh,002h,007h,082h,003h,000h,002h,018h,084h,070h,0e0h,0c0h,080h	; a6d3  ............p...
	defb 006h,000h,002h,080h,007h,000h,081h,003h,003h,007h,082h,006h,003h,00ah,000h,082h	; a6e3  ................
	defb 0c0h,0e0h,002h,0a0h,082h,060h,0c0h,009h,000h,004h,003h,084h,00fh,007h,003h,001h	; a6f3  .....`..........
	defb 008h,000h,004h,0c0h,084h,0f0h,0e0h,0c0h,080h,008h,000h,084h,001h,003h,007h,00fh	; a703  ................
	defb 004h,003h,008h,000h,084h,080h,0c0h,0e0h,0f0h,004h,0c0h,008h,000h,083h,001h,003h	; a713  ................
	defb 007h,002h,00fh,083h,007h,003h,001h,00ah,000h,004h,0f0h,00ch,000h,004h,00fh,00ah	; a723  ................
	defb 000h,083h,080h,0c0h,0e0h,002h,0f0h,083h,0e0h,0c0h,080h,01bh,000h,084h,030h,03ch	; a733  ..............0<
	defb 01fh,007h,005h,003h,005h,0c0h,084h,0e0h,0f8h,03ch,00ch,028h,000h,086h,020h,070h	; a743  .........<.(.. p
	defb 038h,01ch,00eh,007h,004h,003h,003h,007h,081h,006h,012h,000h,081h,006h,003h,007h	; a753  8...............
	defb 004h,003h,086h,007h,00eh,01ch,038h,070h,020h,002h,000h,086h,004h,00eh,01ch,038h	; a763  ......8p ......8
	defb 070h,0e0h,004h,0c0h,003h,0e0h,081h,060h,012h,000h,081h,060h,003h,0e0h,004h,0c0h	; a773  p......`...`....
	defb 086h,0e0h,070h,038h,01ch,00eh,004h,012h,000h,088h,00eh,00fh,002h,008h,01ch,03ch	; a783  ..p8...........<
	defb 018h,001h,003h,003h,081h,005h,002h,00fh,081h,001h,004h,000h,08ch,006h,02eh,076h	; a793  ...............v
	defb 0ffh,0e7h,089h,085h,004h,040h,0b0h,080h,0e0h,002h,030h,087h,010h,061h,0e3h,043h	; a7a3  .....@....0..a.C
	defb 003h,007h,01eh,002h,000h,083h,030h,038h,030h,004h,000h,08eh,01ch,09ch,0c8h,0c0h	; a7b3  ......080.......
	defb 080h,000h,018h,076h,07ah,0fbh,0bfh,04eh,07eh,018h,004h,000h,095h,060h,074h,07eh	; a7c3  ...vz..N~....`t~
	defb 0ffh,0e7h,091h,0a1h,020h,002h,00dh,001h,007h,000h,070h,0f0h,060h,010h,038h,03ch	; a7d3  .... .....p.`.8<
	defb 018h,080h,003h,0c0h,081h,0a0h,002h,0f0h,081h,080h,002h,000h,08eh,038h,039h,013h	; a7e3  .............89.
	defb 003h,001h,000h,018h,06eh,05eh,0dfh,0fdh,072h,07eh,018h,002h,0c0h,082h,080h,086h	; a7f3  ....n^..r~......
	defb 002h,0c7h,088h,0c0h,0e0h,078h,030h,020h,00ch,01ch,00ch,002h,000h,08ch,007h,001h	; a803  .....x0 ........
	defb 00dh,002h,020h,0a1h,091h,0e7h,0ffh,06eh,074h,060h,004h,000h,081h,080h,002h,0f0h	; a813  .. ....nt`......
	defb 081h,0a0h,003h,0c0h,097h,080h,018h,03ch,038h,010h,040h,0f0h,070h,000h,018h,07eh	; a823  .......<8.@.p..~
	defb 072h,0fdh,0dfh,0aeh,06eh,018h,000h,001h,003h,013h,039h,038h,004h,000h,083h,00ch	; a833  r...n.....98....
	defb 01ch,00ch,002h,000h,087h,078h,0e0h,0c0h,0c2h,0c7h,086h,008h,002h,00ch,081h,001h	; a843  .....x..........
	defb 002h,00fh,081h,005h,003h,003h,095h,001h,018h,03ch,01ch,008h,006h,00fh,00eh,000h	; a853  .........<......
	defb 0e0h,080h,0b0h,040h,004h,085h,089h,0e7h,0ffh,076h,02eh,006h,006h,000h,08ch,030h	; a863  ...@.....v.....0
	defb 038h,030h,004h,00ch,01eh,007h,003h,043h,0e3h,061h,010h,002h,030h,08eh,018h,07eh	; a873  80.....C.a..0..~
	defb 04eh,0bfh,0fbh,07ah,076h,018h,060h,080h,0c0h,0c8h,09ch,01ch,003h,000h,082h,003h	; a883  N..zv.`.........
	defb 000h,002h,00fh,089h,003h,039h,005h,001h,005h,039h,003h,007h,004h,002h,003h,081h	; a893  .....9...9......
	defb 0e0h,002h,0f8h,087h,078h,0bbh,0bdh,0a4h,0beh,0a6h,0beh,002h,0a4h,083h,078h,0f8h	; a8a3  ....x.........x.
	defb 0e0h,003h,000h,081h,007h,002h,000h,089h,07ch,0c6h,0fah,0feh,0fah,0c6h,07ch,000h	; a8b3  ........|.....|.
	defb 003h,006h,000h,084h,080h,044h,042h,043h,002h,041h,084h,043h,042h,086h,004h,003h	; a8c3  .....DBC.A.CB...
	defb 000h,08ah,003h,004h,007h,003h,039h,005h,001h,005h,039h,003h,002h,00fh,082h,000h	; a8d3  ......9...9.....
	defb 003h,002h,000h,083h,0e0h,0f8h,078h,002h,0a4h,087h,0beh,0a6h,0beh,0a4h,0bdh,0bbh	; a8e3  ......x.........
	defb 078h,002h,0f0h,081h,0e0h,002h,000h,089h,003h,000h,07ch,0c6h,0fah,0feh,0fah,0c6h	; a8f3  x.........|.....
	defb 07ch,002h,000h,081h,007h,004h,000h,084h,004h,086h,042h,043h,003h,041h,084h,043h	; a903  |.........BC.A.C
	defb 042h,044h,080h,003h,000h,081h,007h,002h,01fh,090h,0deh,0bdh,03dh,025h,07dh,065h	; a913  BD..........=%}e
	defb 07dh,025h,0a5h,0deh,01fh,007h,000h,0c0h,0e0h,000h,002h,0f0h,08ah,0c0h,09ch,0a0h	; a923  }%..............
	defb 080h,0a0h,09ch,0c0h,0e0h,020h,0c0h,004h,000h,084h,001h,022h,042h,062h,003h,082h	; a933  ..... ....."Bb..
	defb 084h,0c2h,042h,061h,020h,004h,000h,081h,0e0h,002h,000h,087h,0ceh,063h,05fh,07eh	; a943  ..Ba ........c_~
	defb 05fh,063h,0ceh,005h,000h,083h,007h,01fh,01eh,002h,025h,087h,07dh,065h,07dh,025h	; a953  _c........%.}e}%
	defb 0bdh,0ddh,01eh,002h,00fh,08ch,007h,000h,0c0h,020h,0e0h,0c0h,09ch,0a0h,080h,0a0h	; a963  ......... ......
	defb 09ch,0c0h,002h,0f0h,082h,000h,0c0h,003h,000h,084h,020h,061h,042h,062h,003h,082h	; a973  .......... aBb..
	defb 084h,0c2h,042h,022h,001h,005h,000h,089h,0c0h,000h,03eh,063h,05fh,07fh,05fh,063h	; a983  ..B"......>c_._c
	defb 03eh,002h,000h,081h,0e0h,004h,000h,084h,003h,00fh,03eh,078h,003h,0e0h,003h,070h	; a993  >.........>x...p
	defb 002h,038h,086h,030h,000h,040h,0e0h,0c0h,080h,00eh,000h,084h,001h,007h,01eh,078h	; a9a3  .8.0.@.........x
	defb 003h,0e0h,003h,070h,002h,038h,081h,030h,002h,000h,083h,070h,0e0h,080h,00fh,000h	; a9b3  ...p.8.0...p....
	defb 092h,001h,003h,007h,00eh,01ch,038h,03ch,01eh,00fh,007h,003h,001h,000h,020h,070h	; a9c3  ......8<...... p
	defb 0e0h,0c0h,080h,007h,000h,002h,080h,012h,000h,002h,018h,081h,038h,002h,030h,002h	; a9d3  ............8.0.
	defb 070h,003h,060h,002h,0e0h,084h,0f8h,07eh,01fh,006h,00ch,000h,086h,001h,003h,007h	; a9e3  p.`....~........
	defb 002h,000h,00ch,002h,01ch,003h,00eh,003h,007h,084h,01eh,07ch,0f0h,0c0h,00eh,000h	; a9f3  ...........|....
	defb 083h,001h,007h,00eh,002h,000h,081h,00ch,002h,01ch,003h,00eh,003h,007h,084h,01eh	; aa03  ................
	defb 078h,0e0h,080h,004h,000h,002h,001h,007h,000h,092h,001h,003h,007h,00eh,008h,000h	; aa13  x...............
	defb 080h,010h,0ech,0feh,078h,03ch,01ch,038h,070h,0e0h,0c0h,080h,003h,000h,084h,060h	; aa23  ....x<.8p......`
	defb 0f8h,07eh,01fh,002h,007h,003h,006h,002h,00eh,002h,00ch,081h,01ch,002h,018h,032h	; aa33  .~.............2
	defb 000h	; aa43

; ----------------------------------------------------------------------
; DATOS pista: 32 filas de 68 caracteres
;   0xaa44..0xb2c4  (2176 bytes)
DATA_pista:
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h	; aa44  .....@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,0abh,0ach,0adh,0aeh,0afh	; aa66  @@@@@@@@@@@@@@@@@@@@@@@@@@@@@.....
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,0b1h,0b2h,0b2h,0b2h,0d4h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,003h,004h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,064h	; aa88  .................................d
	defb 065h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,003h,004h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,0b2h,080h,0b2h,0b2h,0b2h,090h,092h,093h,094h,095h,096h	; aaaa  e.................................
	defb 0b9h,0bah,0bbh,0bch,0bdh,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; aacc  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,097h,098h,099h,09ah,09bh	; aaee  g.................................
	defb 0beh,0bfh,0c0h,0c1h,0c2h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ab10  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,09ch,09dh,09eh,09fh,0a0h	; ab32  g.................................
	defb 0c3h,0c4h,0c5h,0c6h,0c7h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0edh,0eeh,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ab54  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0edh,0eeh,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a1h,0a2h,0a3h,0a4h,0a5h	; ab76  g.................................
	defb 0c8h,0c9h,0cah,0cbh,0cch,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0d6h,0d7h,0efh,0f0h,0f1h,0f2h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ab98  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0d6h,0d7h,0efh,0f0h,0f1h,0f2h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a6h,0a7h,0a8h,0a9h,0aah	; abba  g.................................
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0d8h,0d9h,0b0h,0b0h,0d6h,0f4h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; abdc  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0d8h,0d9h,0b0h,0b0h,0d6h,0f4h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0abh,0ach,0adh,0aeh,0afh	; abfe  g.................................
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dah,0b0h,0f5h,0f6h,0b0h,0f7h,0b0h,0b0h,0b0h,0b0h,005h,006h,007h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ac20  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,007h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dah,0b0h,0f5h,0f6h,0b0h,0f7h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,092h,093h,094h,095h,096h	; ac42  g.................................
	defb 0b9h,0bah,0bbh,0bch,0bdh,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dbh,0b0h,0f8h,0f9h,0b0h,0fah,0b0h,0b0h,0b0h,0b0h,005h,006h,008h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ac64  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,008h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dbh,0b0h,0f8h,0f9h,0b0h,0fah,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,097h,098h,099h,09ah,09bh	; ac86  g.................................
	defb 0beh,0bfh,0c0h,0c1h,0c2h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dch,0ddh,0b0h,0b0h,0fbh,0fch,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; aca8  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dch,0ddh,0b0h,0b0h,0fbh,0fch,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,09ch,09dh,09eh,09fh,0a0h	; acca  g.................................
	defb 0c3h,0c4h,0c5h,0c6h,0c7h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0deh,0dfh,0fdh,0feh,0ffh,0d9h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; acec  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0deh,0dfh,0fdh,0feh,0ffh,0d9h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a1h,0a2h,0a3h,0a4h,0a5h	; ad0e  g.................................
	defb 0c8h,0c9h,0cah,0cbh,0cch,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,001h,002h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,066h	; ad30  .................................f
	defb 067h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,001h,002h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a6h,0a7h,0a8h,0a9h,0aah	; ad52  g.................................
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,0b3h,0b0h,0b0h,0e0h,0e1h,0e2h,0e3h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,009h,068h,069h	; ad74  ................................hi
	defb 06ah,06bh,077h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0d9h,0b0h,0b0h,082h,083h,084h,085h,0b0h,0b0h,091h,0abh,0ach,0adh,0aeh,0afh	; ad96  jkw...............................
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,0b3h,0b0h,0b0h,0e4h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00ah,00bh,0b0h,066h	; adb8  .................................f
	defb 067h,0b0h,078h,079h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,086h,0b0h,0b0h,091h,092h,093h,094h,095h,096h	; adda  g.xy..............................
	defb 0b9h,0bah,0bbh,0bch,0bdh,0b3h,0b0h,0b0h,0e5h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00ch,0b0h,0b0h,066h	; adfc  .................................f
	defb 067h,0b0h,0b0h,07ah,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,087h,0b0h,0b0h,091h,097h,098h,099h,09ah,09bh	; ae1e  g..z..............................
	defb 0beh,0bfh,0c0h,0c1h,0c2h,0b3h,0b0h,0b0h,0e6h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00dh,0b0h,0b0h,06ch	; ae40  .................................l
	defb 06dh,0b0h,0b0h,07bh,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,088h,0b0h,0b0h,091h,09ch,09dh,09eh,09fh,0a0h	; ae62  m..{..............................
	defb 0c3h,0c4h,0c5h,0c6h,0c7h,0b3h,0b0h,0b0h,0e7h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00dh,0b0h,0b0h,06eh	; ae84  .................................n
	defb 06fh,0b0h,0b0h,07bh,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,089h,0b0h,0b0h,091h,0a1h,0a2h,0a3h,0a4h,0a5h	; aea6  o..{..............................
	defb 0c8h,0c9h,0cah,0cbh,0cch,0b3h,0b0h,0b0h,0e8h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00eh,0b0h,0b0h,070h	; aec8  .................................p
	defb 071h,0b0h,0b0h,07ch,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,08ah,0b0h,0b0h,091h,0a6h,0a7h,0a8h,0a9h,0aah	; aeea  q..|..............................
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,0b3h,0b0h,0b0h,0e9h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,00fh,060h,0b0h,070h	; af0c  ...............................`.p
	defb 071h,0b0h,07dh,07eh,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,08bh,0b0h,0b0h,091h,0abh,0ach,0adh,0aeh,0afh	; af2e  q.}~..............................
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,0b3h,0b0h,0b0h,0eah,0ebh,0e2h,0f3h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,061h,072h,073h	; af50  ...............................ars
	defb 074h,000h,07fh,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,08ch,083h,08dh,08eh,0b0h,0b0h,091h,092h,093h,094h,095h,096h	; af72  t.................................
	defb 0b9h,0bah,0bbh,0bch,0bdh,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0edh,0eeh,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; af94  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0edh,0eeh,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,097h,098h,099h,09ah,09bh	; afb6  q.................................
	defb 0beh,0bfh,0c0h,0c1h,0c2h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0d6h,0d7h,0efh,0f0h,0f1h,0f2h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; afd8  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0d6h,0d7h,0efh,0f0h,0f1h,0f2h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,09ch,09dh,09eh,09fh,0a0h	; affa  q.................................
	defb 0c3h,0c4h,0c5h,0c6h,0c7h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0d8h,0d9h,0b0h,0b0h,0d6h,0f4h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b01c  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0d8h,0d9h,0b0h,0b0h,0d6h,0f4h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a1h,0a2h,0a3h,0a4h,0a5h	; b03e  q.................................
	defb 0c8h,0c9h,0cah,0cbh,0cch,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dah,0b0h,0f5h,0f6h,0b0h,0f7h,0b0h,0b0h,0b0h,0b0h,005h,006h,007h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b060  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,007h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dah,0b0h,0f5h,0f6h,0b0h,0f7h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a6h,0a7h,0a8h,0a9h,0aah	; b082  q.................................
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dbh,0b0h,0f8h,0f9h,0b0h,0fah,0b0h,0b0h,0b0h,0b0h,005h,006h,008h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b0a4  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,008h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dbh,0b0h,0f8h,0f9h,0b0h,0fah,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0abh,0ach,0adh,0aeh,0afh	; b0c6  q.................................
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0dch,0ddh,0b0h,0b0h,0fbh,0fch,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b0e8  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0dch,0ddh,0b0h,0b0h,0fbh,0fch,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,092h,093h,094h,095h,096h	; b10a  q.................................
	defb 0b9h,0bah,0bbh,0bch,0bdh,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0deh,0dfh,0fdh,0feh,0ffh,0d9h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b12c  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0deh,0dfh,0fdh,0feh,0ffh,0d9h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,097h,098h,099h,09ah,09bh	; b14e  q.................................
	defb 0beh,0bfh,0c0h,0c1h,0c2h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,001h,002h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b170  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,001h,002h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,09ch,09dh,09eh,09fh,0a0h	; b192  q.................................
	defb 0c3h,0c4h,0c5h,0c6h,0c7h,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b1b4  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a1h,0a2h,0a3h,0a4h,0a5h	; b1d6  q.................................
	defb 0c8h,0c9h,0cah,0cbh,0cch,0b3h,0b0h,0b0h,0b0h,0d5h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,070h	; b1f8  .................................p
	defb 071h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,005h,006h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,0b0h,081h,0b0h,0b0h,0b0h,091h,0a6h,0a7h,0a8h,0a9h,0aah	; b21a  q.................................
	defb 0cdh,0ceh,0cfh,0d0h,0d1h,0d3h,0d2h,0d2h,0d2h,0ech,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,062h,063h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,075h	; b23c  ........................bc.......u
	defb 076h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,062h,063h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,0d2h,08fh,0d2h,0d2h,0d2h,010h,0abh,0ach,0adh,0aeh,0afh	; b25e  v.......bc........................
	defb 0b4h,0b5h,0b6h,0b7h,0b8h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h	; b280  .....@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,092h,093h,094h,095h,096h	; b2a2  @@@@@@@@@@@@@@@@@@@@@@@@@@@@@.....

; ----------------------------------------------------------------------
; DATOS dibujos_pulidora: Trece sprites de 16 x 16: la pulidora y la tapa
;   0xb2c4..0xb464  (416 bytes)
DATA_dibujos_pulidora:
	defb 000h,000h,000h,000h,001h,001h,001h,001h,01eh,00eh,00eh,002h,000h,000h,000h,000h	; b2c4  ................
	defb 000h,000h,000h,000h,000h,0c0h,0c0h,0e0h,000h,000h,000h,000h,000h,000h,000h,000h	; b2d4  ................
	defb 00fh,00eh,00fh,03fh,00ah,03fh,00ah,03fh,00ah,03fh,00ah,03fh,00ah,03fh,00fh,00fh	; b2e4  ...?.?.?.?.?.?..
	defb 0c0h,040h,0ffh,0ffh,07eh,0feh,07eh,0feh,061h,0f1h,071h,0fdh,07fh,0ffh,020h,0e0h	; b2f4  .@..~.~.a.q... .
	defb 03fh,03ch,0ffh,0ffh,0ffh,038h,038h,018h,0f8h,0f8h,0f8h,0ffh,0ffh,0ffh,03ch,03fh	; b304  ?<...88.......<?
	defb 086h,08ch,088h,008h,0c8h,0c8h,0c8h,0f8h,0f8h,0c8h,0c8h,0c8h,008h,088h,08ch,086h	; b314  ................
	defb 000h,000h,000h,000h,001h,007h,007h,00fh,000h,000h,000h,000h,000h,000h,000h,000h	; b324  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0f0h,0e0h,0e0h,080h,000h,000h,000h,000h	; b334  ................
	defb 007h,004h,007h,007h,01dh,007h,01dh,007h,01dh,007h,01dh,007h,01dh,007h,004h,007h	; b344  ................
	defb 0f0h,0f0h,0ffh,03fh,0feh,038h,0f8h,030h,0ffh,03fh,0ffh,03fh,0ffh,0ffh,0f0h,0f0h	; b354  ...?.8.0.?.?....
	defb 01fh,013h,0ffh,0ffh,0ffh,0fch,0fch,0fch,00ch,01ch,01ch,07fh,0ffh,0ffh,013h,01fh	; b364  ................
	defb 0c3h,0c6h,0c4h,084h,0e4h,064h,064h,07ch,07ch,064h,064h,0e4h,084h,0c4h,0c6h,0c3h	; b374  .....dd||dd.....
	defb 000h,000h,000h,000h,000h,003h,003h,007h,000h,000h,000h,000h,000h,000h,000h,000h	; b384  ................
	defb 000h,000h,000h,000h,080h,080h,080h,080h,078h,070h,070h,040h,000h,000h,000h,000h	; b394  ........xpp@....
	defb 061h,031h,011h,010h,013h,013h,013h,01fh,01fh,013h,013h,013h,010h,011h,031h,061h	; b3a4  a1............1a
	defb 0fch,03ch,0ffh,0ffh,0ffh,01ch,01ch,018h,01fh,01fh,01fh,0ffh,0ffh,0ffh,03ch,0fch	; b3b4  .<............<.
	defb 003h,002h,0ffh,0ffh,07eh,07fh,07eh,07fh,086h,08fh,08eh,0bfh,0feh,0ffh,004h,007h	; b3c4  ....~.~.........
	defb 0f0h,070h,0f0h,0fch,050h,0fch,050h,0fch,050h,0fch,050h,0fch,050h,0fch,0f0h,0f0h	; b3d4  .p..P.P.P.P.P...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00fh,007h,007h,001h,000h,000h,000h,000h	; b3e4  ................
	defb 000h,000h,000h,000h,080h,0e0h,0e0h,0f0h,000h,000h,000h,000h,000h,000h,000h,000h	; b3f4  ................
	defb 0c3h,063h,023h,021h,027h,026h,026h,03eh,03eh,026h,026h,027h,021h,023h,063h,0c3h	; b404  .c#!'&&>>&&'!#c.
	defb 0f8h,0c8h,0ffh,0ffh,0ffh,03fh,03fh,03fh,030h,038h,038h,0feh,0ffh,0ffh,0c8h,0f8h	; b414  .....???088.....
	defb 00fh,00fh,0ffh,0fch,07fh,01ch,01fh,00ch,0ffh,0fch,0ffh,0fch,0ffh,0ffh,00fh,00fh	; b424  ................
	defb 0e0h,020h,0e0h,0e0h,0b8h,0e0h,0b8h,0e0h,0b8h,0e0h,0b8h,0e0h,0b8h,0e0h,020h,0e0h	; b434  . ............ .
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b444  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b454  ................

; ----------------------------------------------------------------------
; DATOS dibujos_portero_izquierdo: 32 caracteres
;   0xb464..0xb564  (256 bytes)
DATA_dibujos_portero_izquierdo:
	defb 003h,003h,003h,007h,007h,01fh,0ffh,0ffh	; b464  ........
	defb 007h,03fh,03fh,07fh,07fh,00fh,0e0h,0e0h	; b46c  .??.....
	defb 0e0h,0e0h,00eh,07fh,07fh,083h,0c3h,0c0h	; b474  ........
	defb 0e0h,0e0h,00fh,07fh,07fh,03fh,03fh,00fh	; b47c  .....??.
	defb 0c0h,0c3h,083h,09fh,0efh,0eeh,0e0h,0e0h	; b484  ........
	defb 000h,000h,000h,000h,007h,03fh,03fh,07fh	; b48c  .....??.
	defb 000h,000h,000h,000h,0e0h,0e0h,00eh,07fh	; b494  ........
	defb 07fh,00fh,0e0h,0e0h,0e0h,0e0h,00fh,07fh	; b49c  ........
	defb 07fh,083h,0c3h,0c0h,0c0h,0c3h,083h,09fh	; b4a4  ........
	defb 07fh,03fh,03fh,00fh,000h,000h,000h,000h	; b4ac  .??.....
	defb 0efh,0eeh,0e0h,0e0h,000h,000h,000h,000h	; b4b4  ........
	defb 0e0h,0e0h,000h,080h,07fh,080h,0c3h,0c3h	; b4bc  ........
	defb 0c0h,0c0h,080h,040h,060h,0d0h,0e8h,0ech	; b4c4  ...@`...
	defb 003h,001h,000h,000h,000h,000h,000h,000h	; b4cc  ........
	defb 0feh,01fh,003h,003h,000h,000h,000h,000h	; b4d4  ........
	defb 0feh,01fh,003h,003h,000h,000h,000h,000h	; b4dc  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b4e4  ........
	defb 000h,000h,000h,000h,0e0h,0e0h,000h,080h	; b4ec  ........
	defb 07fh,080h,0c3h,0c3h,0c0h,0c0h,080h,040h	; b4f4  .......@
	defb 07fh,03fh,03fh,00fh,003h,001h,000h,000h	; b4fc  .??.....
	defb 060h,0d0h,0e8h,0ech,0feh,01fh,003h,003h	; b504  `.......
	defb 000h,000h,000h,000h,000h,006h,01eh,01eh	; b50c  ........
	defb 000h,000h,000h,000h,01fh,03fh,003h,003h	; b514  .....?..
	defb 01eh,03dh,03dh,07fh,07fh,00fh,0e0h,0e0h	; b51c  .==.....
	defb 0fch,0f8h,0f0h,0b0h,0a0h,080h,0c0h,0c0h	; b524  ........
	defb 0c0h,0c3h,083h,09fh,0efh,0eeh,0e0h,0e0h	; b52c  ........
	defb 000h,006h,01eh,01eh,01eh,03dh,03dh,07fh	; b534  .....==.
	defb 01fh,03fh,003h,003h,0fch,0f8h,0f0h,0b0h	; b53c  .?......
	defb 0a0h,080h,0c0h,0c0h,0c0h,0c3h,083h,09fh	; b544  ........
	defb 000h,000h,000h,07eh,07eh,000h,000h,000h	; b54c  ...~~...
	defb 000h,000h,000h,000h,030h,030h,000h,000h	; b554  ....00..
	defb 01fh,03fh,03fh,07fh,0d5h,055h,057h,054h	; b55c  .??..UWT

; ----------------------------------------------------------------------
; DATOS dibujos_portero_derecho: 32 caracteres
;   0xb564..0xb664  (256 bytes)
DATA_dibujos_portero_derecho:
	defb 003h,003h,003h,007h,007h,01fh,0ffh,0ffh	; b564  ........
	defb 007h,007h,077h,0f7h,0f9h,0c1h,0c3h,003h	; b56c  ..w.....
	defb 0f0h,0fch,0fch,0feh,0feh,0f0h,007h,007h	; b574  ........
	defb 003h,0c3h,0c1h,0feh,0feh,070h,007h,007h	; b57c  .....p..
	defb 007h,007h,0f0h,0feh,0feh,0fch,0fch,0e0h	; b584  ........
	defb 000h,000h,000h,000h,007h,007h,077h,0f7h	; b58c  ......w.
	defb 000h,000h,000h,000h,0f0h,0fch,0fch,0feh	; b594  ........
	defb 0f9h,0c1h,0c3h,003h,003h,0c3h,0c1h,0feh	; b59c  ........
	defb 0feh,0f0h,007h,007h,007h,007h,0f0h,0feh	; b5a4  ........
	defb 0feh,070h,007h,007h,000h,000h,000h,000h	; b5ac  .p......
	defb 0feh,0fch,0fch,0e0h,000h,000h,000h,000h	; b5b4  ........
	defb 000h,000h,000h,000h,0c0h,0c0h,0f8h,07fh	; b5bc  ........
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; b5c4  ........
	defb 037h,017h,00bh,006h,002h,001h,003h,003h	; b5cc  7.......
	defb 0c3h,0c3h,001h,0feh,001h,000h,007h,007h	; b5d4  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b5dc  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b5e4  ........
	defb 0c0h,0c0h,0f8h,07fh,037h,017h,00bh,006h	; b5ec  ....7...
	defb 000h,000h,080h,0c0h,0f0h,0fch,0fch,0feh	; b5f4  ........
	defb 002h,001h,003h,003h,0c3h,0c3h,001h,0feh	; b5fc  ........
	defb 001h,000h,007h,007h,000h,000h,000h,000h	; b604  ........
	defb 007h,007h,077h,0f7h,0f9h,0c1h,0c3h,003h	; b60c  ..w.....
	defb 003h,003h,001h,005h,00dh,00fh,01fh,03fh	; b614  .......?
	defb 007h,007h,0f0h,0feh,0feh,0bch,0bch,078h	; b61c  .......x
	defb 0c0h,0c0h,0fch,0f8h,000h,000h,000h,000h	; b624  ........
	defb 078h,078h,060h,000h,000h,000h,000h,000h	; b62c  xx`.....
	defb 0f9h,0c1h,0c3h,003h,003h,003h,001h,005h	; b634  ........
	defb 00dh,00fh,01fh,03fh,0c0h,0c0h,0fch,0f8h	; b63c  ...?....
	defb 0feh,0bch,0bch,078h,078h,078h,060h,000h	; b644  ...xxx`.
	defb 000h,000h,000h,07eh,07eh,000h,000h,000h	; b64c  ...~~...
	defb 000h,000h,000h,000h,030h,030h,000h,000h	; b654  ....00..
	defb 01fh,03fh,03fh,07fh,0d5h,055h,057h,054h	; b65c  .??..UWT

; ----------------------------------------------------------------------
; DATOS colores_portero_izquierdo: Sus colores
;   0xb664..0xb764  (256 bytes)
DATA_colores_portero_izquierdo:
	defb 017h,017h,017h,017h,017h,017h,011h,011h	; b664  ........
	defb 0e7h,0e7h,057h,057h,057h,0f5h,051h,051h	; b66c  ..WWW.QQ
	defb 0e7h,0e7h,0e7h,0e5h,0e5h,0feh,0feh,0f7h	; b674  ........
	defb 051h,051h,0f5h,057h,057h,057h,057h,057h	; b67c  QQ.WWWWW
	defb 0f7h,0feh,0feh,0e1h,0e1h,0e7h,0e7h,0e7h	; b684  ........
	defb 007h,007h,007h,007h,0e7h,0e7h,057h,057h	; b68c  ......WW
	defb 007h,007h,007h,007h,0e7h,0e7h,0e7h,0e5h	; b694  ........
	defb 057h,0f5h,051h,051h,051h,051h,0f5h,057h	; b69c  W.QQQQ.W
	defb 0e5h,0feh,0feh,0f7h,0f7h,0feh,0feh,0e1h	; b6a4  ........
	defb 057h,057h,057h,057h,007h,007h,007h,007h	; b6ac  WWWW....
	defb 0e1h,0e7h,0e7h,0e7h,007h,007h,007h,007h	; b6b4  ........
	defb 0e7h,0e7h,007h,057h,0e5h,0feh,0feh,0feh	; b6bc  ...W....
	defb 0f7h,0f7h,0f7h,057h,057h,0e7h,0e7h,0e7h	; b6c4  ...WW...
	defb 0e7h,0e7h,007h,007h,007h,007h,007h,007h	; b6cc  ........
	defb 0e7h,0e1h,0feh,0feh,007h,007h,007h,007h	; b6d4  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b6dc  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b6e4  ........
	defb 007h,007h,007h,007h,0e7h,0e7h,007h,057h	; b6ec  .......W
	defb 0e5h,0feh,0feh,0feh,0f7h,0f7h,0f7h,057h	; b6f4  .......W
	defb 057h,057h,057h,057h,0e7h,0e7h,007h,007h	; b6fc  WWWW....
	defb 057h,0e7h,0e7h,0e7h,0e7h,0e1h,0feh,0feh	; b704  W.......
	defb 007h,007h,007h,007h,007h,0e7h,0e7h,0e7h	; b70c  ........
	defb 007h,007h,007h,007h,0e7h,0e7h,0feh,0feh	; b714  ........
	defb 0e7h,0e7h,057h,057h,057h,0f5h,051h,051h	; b71c  ..WWW.QQ
	defb 0e7h,0e7h,0e7h,057h,057h,0f7h,0f7h,0f7h	; b724  ...WW...
	defb 0f7h,0feh,0feh,0e1h,0e1h,0e7h,0e7h,0e7h	; b72c  ........
	defb 007h,0e7h,0e7h,0e7h,0e7h,0e7h,057h,057h	; b734  ......WW
	defb 0e7h,0e7h,0feh,0feh,0e7h,0e7h,0e7h,057h	; b73c  .......W
	defb 057h,0f7h,0f7h,0f7h,0f7h,0feh,0feh,0e1h	; b744  W.......
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b74c  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b754  ........
	defb 017h,017h,017h,0f7h,0f1h,0f1h,0f1h,0f1h	; b75c  ........

; ----------------------------------------------------------------------
; DATOS colores_portero_derecho: Sus colores
;   0xb764..0xb864  (256 bytes)
DATA_colores_portero_derecho:
	defb 017h,017h,017h,017h,017h,017h,011h,011h	; b764  ........
	defb 0e7h,0e7h,0e7h,0e1h,0e1h,0feh,0feh,0f7h	; b76c  ........
	defb 057h,057h,057h,057h,057h,0f5h,051h,051h	; b774  WWWWW.QQ
	defb 0f7h,0feh,0feh,0e5h,0e5h,0e7h,0e7h,0e7h	; b77c  ........
	defb 051h,051h,0f5h,057h,057h,057h,0e7h,0e7h	; b784  QQ.WWW..
	defb 007h,007h,007h,007h,0e7h,0e7h,0e7h,0e1h	; b78c  ........
	defb 007h,007h,007h,007h,057h,057h,057h,057h	; b794  ....WWWW
	defb 0e1h,0feh,0feh,0f7h,0f7h,0feh,0feh,0e5h	; b79c  ........
	defb 057h,0f5h,051h,051h,051h,051h,0f5h,057h	; b7a4  W.QQQQ.W
	defb 0e5h,0e7h,0e7h,0e7h,007h,007h,007h,007h	; b7ac  ........
	defb 057h,057h,0e7h,0e7h,007h,007h,007h,007h	; b7b4  WW......
	defb 007h,007h,007h,007h,0feh,0feh,0e1h,0e7h	; b7bc  ........
	defb 007h,007h,007h,007h,007h,007h,0e7h,0e7h	; b7c4  ........
	defb 0e7h,0e7h,0e7h,057h,057h,0f7h,0f7h,0f7h	; b7cc  ...WW...
	defb 0feh,0feh,0feh,0e5h,057h,007h,0e7h,0e7h	; b7d4  ....W...
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b7dc  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b7e4  ........
	defb 0feh,0feh,0e1h,0e7h,0e7h,0e7h,0e7h,057h	; b7ec  .......W
	defb 007h,007h,0e7h,0e7h,057h,057h,057h,057h	; b7f4  ....WWWW
	defb 057h,0f7h,0f7h,0f7h,0feh,0feh,0feh,0e5h	; b7fc  W.......
	defb 057h,007h,0e7h,0e7h,007h,007h,007h,007h	; b804  W.......
	defb 0e7h,0e7h,0e7h,0e1h,0e1h,0feh,0feh,0f7h	; b80c  ........
	defb 0f7h,0f7h,0f7h,057h,057h,0e7h,0e7h,0e7h	; b814  ...WW...
	defb 051h,051h,0f5h,057h,057h,057h,0e7h,0e7h	; b81c  QQ.WWW..
	defb 0feh,0feh,0e7h,0e7h,007h,007h,007h,007h	; b824  ........
	defb 0e7h,0e7h,0e7h,007h,007h,007h,007h,007h	; b82c  ........
	defb 0e1h,0feh,0feh,0f7h,0f7h,0f7h,0f7h,047h	; b834  .......G
	defb 057h,0e7h,0e7h,0e7h,0feh,0feh,0e7h,0e7h	; b83c  W.......
	defb 057h,047h,0e7h,0e7h,0e7h,0e7h,0e7h,007h	; b844  WG......
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b84c  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b854  ........
	defb 017h,017h,017h,0f7h,0f1h,0f1h,0f1h,0f1h	; b85c  ........

; ----------------------------------------------------------------------
; DATOS resto_arbitro: 27 caracteres y sus colores: tres figuras de 3 x 3 de
;   un arbitro de pie, visto de frente (brazos abajo, uno levantado y el
;   otro). No los apunta nadie
;   0xb864..0xba14  (432 bytes)
DATA_resto_arbitro:
	defb 000h,000h,000h,001h,001h,001h,000h,000h	; b864  ........
	defb 07eh,0ffh,020h,07eh,0dbh,0f7h,066h,03ch	; b86c  ~. ~..f<
	defb 000h,000h,000h,080h,080h,080h,000h,000h	; b874  ........
	defb 000h,001h,001h,003h,003h,003h,003h,003h	; b87c  ........
	defb 0e7h,0bah,0aah,0aah,0aah,0aah,0ffh,0ffh	; b884  ........
	defb 000h,080h,080h,0c0h,0c0h,0e0h,0c0h,0c0h	; b88c  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b894  ........
	defb 07eh,066h,066h,066h,066h,066h,066h,0ffh	; b89c  ~ffffff.
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b8a4  ........
	defb 000h,000h,000h,001h,001h,001h,000h,000h	; b8ac  ........
	defb 07eh,0ffh,020h,07eh,0dbh,0f7h,076h,0c3h	; b8b4  ~. ~..v.
	defb 000h,070h,0f0h,070h,070h,070h,0f0h,0f0h	; b8bc  .p.ppp..
	defb 003h,003h,003h,000h,000h,000h,000h,000h	; b8c4  ........
	defb 03ah,0eah,0aah,0aah,0aah,0aah,0ffh,0ffh	; b8cc  :.......
	defb 0e0h,0c0h,000h,000h,000h,000h,000h,000h	; b8d4  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b8dc  ........
	defb 07eh,066h,066h,066h,066h,066h,066h,0ffh	; b8e4  ~ffffff.
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b8ec  ........
	defb 000h,00eh,00fh,00eh,00eh,00eh,00fh,00fh	; b8f4  ........
	defb 07eh,0ffh,020h,07eh,0dbh,0f7h,06eh,0c3h	; b8fc  ~. ~..n.
	defb 000h,000h,000h,080h,080h,080h,000h,000h	; b904  ........
	defb 007h,003h,000h,000h,000h,000h,000h,000h	; b90c  ........
	defb 0bch,0abh,0aah,0aah,0aah,0aah,0ffh,0ffh	; b914  ........
	defb 0c0h,0c0h,0c0h,000h,000h,000h,000h,000h	; b91c  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b924  ........
	defb 07eh,066h,066h,066h,066h,066h,066h,0ffh	; b92c  ~ffffff.
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; b934  ........
	defb 007h,007h,007h,017h,017h,017h,007h,007h	; b93c  ........
	defb 017h,011h,0b1h,0b1h,0b1h,0bah,0b1h,0b7h	; b944  ........
	defb 007h,007h,007h,017h,017h,017h,007h,007h	; b94c  ........
	defb 007h,0f7h,0f7h,0f7h,0f7h,0f7h,0b7h,0b7h	; b954  ........
	defb 0fah,0f1h,0f1h,0f1h,0f1h,0f1h,011h,011h	; b95c  ........
	defb 007h,0f7h,0f7h,0f7h,0f7h,0b7h,0b7h,0b7h	; b964  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b96c  ........
	defb 017h,017h,017h,017h,017h,017h,017h,011h	; b974  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b97c  ........
	defb 007h,007h,007h,017h,017h,017h,007h,007h	; b984  ........
	defb 017h,011h,0b1h,0b1h,0b1h,0bah,0b1h,0fbh	; b98c  ........
	defb 007h,0b7h,0b7h,0b7h,0f7h,0f7h,0f7h,0f7h	; b994  ........
	defb 0f7h,017h,0f7h,007h,007h,007h,007h,007h	; b99c  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,011h,011h	; b9a4  ........
	defb 017h,0f7h,007h,007h,007h,007h,007h,007h	; b9ac  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b9b4  ........
	defb 017h,017h,017h,017h,017h,017h,017h,011h	; b9bc  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b9c4  ........
	defb 007h,0b7h,0b7h,0b7h,0f7h,0f7h,0f7h,0f7h	; b9cc  ........
	defb 017h,011h,0b1h,0b1h,0b1h,0bah,0b1h,0fbh	; b9d4  ........
	defb 007h,007h,007h,017h,017h,017h,007h,007h	; b9dc  ........
	defb 017h,0f7h,007h,007h,007h,007h,007h,007h	; b9e4  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,011h,011h	; b9ec  ........
	defb 0f7h,017h,0f7h,007h,007h,007h,007h,007h	; b9f4  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; b9fc  ........
	defb 017h,017h,017h,017h,017h,017h,017h,011h	; ba04  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; ba0c  ........

; ----------------------------------------------------------------------
; DATOS libre: 1516 bytes a FF: lo que sobra
;   0xba14..0xc000  (1516 bytes)
DATA_libre:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; ba94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; baa4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bab4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bac4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bad4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bae4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; baf4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bb94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bba4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bbb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bbc4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bbd4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bbe4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bbf4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bc94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bca4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bcb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bcc4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bcd4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bce4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bcf4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bd94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bda4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bdb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bdc4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bdd4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bde4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bdf4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bea4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; beb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bec4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bed4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bee4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bef4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfa4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfc4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfd4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfe4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bff4  ............
