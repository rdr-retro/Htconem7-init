# ASTEROID en el HTC One M7

Arranque, instalador y herramientas para que [ASTEROID](https://github.com/rdr-retro/Asteroid-Rust/tree/m7-boot)
funcione en un HTC One M7 con el núcleo que ya trae el teléfono y sin Android debajo.

**Estado: v1, sin arrancar todavía en el teléfono.** Lo comprobado está abajo.

## El teléfono

| | |
|---|---|
| Procesador | Snapdragon 600 (APQ8064), 4 núcleos Krait, ARMv7 de 32 bits |
| Memoria | 1,8 GB útiles |
| Pantalla | 1080×1920, densidad 3; panel DSI en modo comando |
| Núcleo | 3.4.10 de HTC (Sense, Android 5.0.2), el de la partición `boot` |
| Recovery usado | TWRP 3.7.0_9-0 (`m7`) |
| `boot` / `/system` / `/cache` / `/data` | `mmcblk0p33` / `p35` / `p36` (630 MB) / `p37` |

## Cómo arranca

1. HBOOT carga el núcleo de HTC con nuestro `/init` (`src/supervisor.c`, 7 KB, sin biblioteca de C).
   El `init` original se conserva dentro como `/init.orig`.
2. El supervisor monta `/cache` y lanza `/cache/android2rust/asteroid`.
3. Si ASTEROID cae dos veces seguidas, o falta, enseña el error 20 segundos y pasa solo a TWRP.

`/data` (el Android de HTC y tus archivos) no se monta. `/system` se monta de solo lectura,
para el firmware y la calibración del Wi-Fi.

Lo propio de este modelo: el `boot` de HTC lleva 256 bytes de firma delante, que `bootpatch` quita;
el Wi-Fi BCM4335 va dentro del núcleo y busca su calibración en `/etc`; la tecla de inicio es la 102;
y el procesador usa el gobernador `ondemand`, porque aquí no corre el programa de HTC que vigila la temperatura.

## Instalar

Bootloader desbloqueado y TWRP.

1. Copia de seguridad en TWRP.
2. TWRP → Install → `asteroid-m7-v1.zip`. El instalador guarda antes el arranque en
   `/sdcard/asteroid-backup/boot-m7-original.img`; guárdalo también en el PC.
3. Reinicia **sin borrar cache**: el sistema vive ahí.

## Volver a Sense

TWRP → Install → Install Image → `asteroid-backup/boot-m7-original.img` → Boot.

Si no llega a TWRP: mantén bajar volumen y encendido hasta que salga HBOOT → Recovery.

## Registros

Desde TWRP, en `/cache/android2rust/`: `supervisor.log`, `init.log`, `asteroid-stdout.log`
y `ultimo-nucleo.txt`; el del instalador es `/cache/asteroid-install.log`.

## Comprobado (2026-12-29)

- En el teléfono, desde TWRP y sin escribir en sus particiones: el instalador entero contra copias
  en memoria (otro modelo, ZIP roto, instalación y repetición) y el sistema dibujando sin pantalla
  a 1080×1920 el escritorio y Ajustes. Mover la cortina y el cajón cuesta unos 43 ms por fotograma.
- A mano, desde TWRP: el Wi-Fi enciende con el firmware y la calibración del teléfono.

Sin probar: el arranque real con el núcleo de HTC, la pantalla, el táctil y sus teclas, conectarse
a una red y el puente USB. Sin hacer: GPU, sonido, cámara y teléfono.

## Compilar

El sistema es la rama `m7-boot` de Asteroid-Rust, con `--features tls,sqlite,fastalloc,m7`,
`--no-default-features`, paquete `galaxy-m11-init`, destino `armv7-unknown-linux-musleabihf`.
`tools/make-zip.sh` compila el supervisor (con `zig cc`) y el parcheador, y hace el ZIP.
