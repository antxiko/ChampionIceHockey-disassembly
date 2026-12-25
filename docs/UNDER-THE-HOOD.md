# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `icehockey.rom` (32,768 bytes, sha1 `ebb46dd4cf36407ad82d9f50d9bef3e938dc144e`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

The listing, the names and the comments are in Spanish.

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of which, code | 14,449 |
| and data, named | 18,319 |
| unidentified bytes | 0 |
| instructions | 6,704 |
| commented instructions | 3,409 (50.9%) |
| routines and labels | 844 |

## The checks

Painted from the ROM and compared with the cartridge running, 0 pixels of difference:

- the **407 views** the rink can give;
- **five matches** and the demo, from start to finish, looking at one frame every few.

The pace is measured on our emulator, not on an MSX.

## How it follows the puck

The screen does not scroll: **it jumps**. When the puck gets near an edge, it moves 18 squares at once sideways, or 5 up or down.

## More than four on a line

The MSX only paints four sprites per line. Here more pile up, so the game sends them **one frame forwards and the next backwards**: they flicker, but it is not always the same one that disappears.

## The relatives

The sound engine is the same as in Zoom 909, Bank Panic and Doki Doki Penguin Land, also by Sega. It carries four bytes for silencing a chip the MSX does not have.

## The memory

| Zone | What is there |
|---|---|
| 0xE00C | each side's goals |
| 0xE00E | the clock |
| 0xE012 | the level |
| 0xE013 | the period being played |
| 0xE019 | the buttons. Where the bug of the two buttons comes from |
| 0xE024 | the camera |
| 0xE03B | who has the puck |
| 0xE080 | the six players, 32 bytes each |
| 0xE140 | the puck |
