# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `icehockey.rom` (32.768 bytes, sha1 `ebb46dd4cf36407ad82d9f50d9bef3e938dc144e`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 14.449 |
| y datos, con nombre | 18.319 |
| bytes sin identificar | 0 |
| instrucciones | 6.704 |
| instrucciones comentadas | 3.409 (50,9 %) |
| rutinas y etiquetas | 844 |

## Las comprobaciones

Pintado desde la ROM y comparado con el cartucho ejecutado, 0 puntos distintos:

- las **407 vistas** que puede dar la pista;
- **cinco partidos** y la demostración, de principio a fin, mirando uno de cada pocos cuadros.

El ritmo está medido en nuestro emulador, no en un MSX.

## Cómo sigue al disco

La pantalla no se desplaza: **salta**. Cuando el disco se acerca a un borde, avanza 18 casillas de golpe a los lados, o 5 hacia arriba o abajo.

## Más de cuatro en una línea

El MSX solo pinta cuatro sprites por línea. Aquí se amontonan más, así que el juego los manda **un cuadro del derecho y otro del revés**: parpadean, pero no desaparece siempre el mismo.

## Los parientes

El motor de sonido es el mismo que en Zoom 909, Bank Panic y Doki Doki Penguin Land, también de Sega. Lleva dentro cuatro bytes para callar un chip que el MSX no tiene.

## La memoria

| Zona | Qué hay |
|---|---|
| 0xE00C | los goles de cada uno |
| 0xE00E | el reloj |
| 0xE012 | el nivel |
| 0xE013 | el tiempo que se juega |
| 0xE019 | los botones. El origen del fallo de los dos botones |
| 0xE024 | la cámara |
| 0xE03B | quién lleva el disco |
| 0xE080 | los seis jugadores, 32 bytes cada uno |
| 0xE140 | el disco |
