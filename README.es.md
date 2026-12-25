# Champion Ice Hockey - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Champion Ice Hockey** (Sega / Pony Canyon, 1986) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 14.449 bytes de código y 18.319 de datos con nombre; ni un byte sin asignar.
- **50,9 %** de las instrucciones comentadas, 844 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- La pista entera, los mandos y las reglas que aplica: [EL JUEGO](docs/es/EL-JUEGO.md). Desde dónde entra un tiro: [EL GOL](docs/es/EL-GOL.md).
- Las dos teclas que anulan al ordenador y otros hallazgos: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/ChampionIceHockey-disassembly/es/>
(en inglés: <https://antxiko.github.io/ChampionIceHockey-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `icehockey.rom` (sha1 `ebb46dd4...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
