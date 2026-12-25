# Secretos y fallos

## Los dos botones

**Mantén apretados espacio y GRAPH todo el partido.** El ordenador no volverá a tirar ni a pasar.

Es un fallo. Para saber si él acaba de apretar un botón, el juego mira **tus teclas** en vez de las suyas (en 0x4E9F y 0x4EB0). Con espacio apretado no tira; con GRAPH, no pasa.

Un partido entero en PROFESSIONAL sin hacer otra cosa acabó **0-1**, y ese gol lo metió entrando con el disco. Sin tocar nada, 0-41.

## El premio

![el premio](../imagenes/final_premio.gif)

![NICE](../imagenes/premio_nice.png)

*Si le ganas al ordenador **de cinco o más**, sale a saludarte (`pantalla_15`, 0x6647). Contra otra persona, no.*

## La máquina que se deja la R

![con diez de diferencia](../imagenes/descanso_diez_goles.gif)

En el descanso, una máquina cruza la pista escribiendo «2ND PERIOD» y vuelve borrándolo. Si alguien gana **de diez o más**, se deja la R, y tiene que volver a por ella.

![la máquina](../imagenes/pulidora.png)

*Suposición nuestra:* es una pulidora de hielo.

## El árbitro que no sale

![el árbitro](../imagenes/figuras_sin_uso.png)

En el cartucho hay tres dibujos de un árbitro **de pie y de frente**, con los brazos abajo y levantados (`DATA_resto_arbitro`, 0xB864). No los usa nadie: el que sale en los saques está dibujado desde arriba.

## El letrero que no sale

![el letrero](../imagenes/letrero_kokowa_sin_uso.png)

*Montaje nuestro.*

«KOKOWA DEMO DESUYO», «esto es la demostración» en japonés. Hay una rutina que lo escribe y otra que lo borra (`pantalla_12`, 0x65E7). Ninguna de las dos se llama.

## Los fallos

- **A los cien goles, cero.** El marcador tiene dos cifras, y con ese número se decide quién gana. *Probado poniendo 99 en la memoria.*
- **Un caído cambia de equipo** por un instante: al chocar, a veces sale con el color del otro.
- **El tercer dibujo de patinar** no se ve nunca.

Y otros que solo hemos visto leyendo el programa:

- Para saber si está cerca del disco, el ordenador compara la fila de uno con la columna del otro.
- Al pasar, los azules se giran mirando **a uno de los rojos**.
- Un disco metido del todo en el portero debería quedarse en sus manos. No se queda.

## Las otras copias

![PROSOFT](../imagenes/otro_volcado_better.png)

*Una reedición de 1987 firmada «PROSOFT», sin el logotipo de Sega.*

![en disquete](../imagenes/otro_volcado_dsk.png)

![en disquete, otra](../imagenes/otro_volcado_dsk_a.png)

*Dos disquetes con la firma «NEMESIS».*

![italiana](../imagenes/otro_volcado_cinta.png)

*Una cinta italiana de 1990, con el rótulo mordido.*

![en castellano](../imagenes/otro_volcado_wave.png)

*Y una traducción al castellano.*
