#!/bin/bash
# Uso: make-zip.sh VERSION ASTEROID SALIDA.zip FUENTE_ASTEROID nombre.apk=ruta ...
# Compila el supervisor (zig cc en $ZCC) y el parcheador, y hace el ZIP de TWRP.
set -euo pipefail
[ "$#" -ge 5 ] || { sed -n 2,3p "$0"; exit 2; }
version=$1 asteroid=$(realpath "$2") out=$(realpath -m "$3") src=$(realpath "$4"); shift 4
root=$(cd "$(dirname "$0")/.." && pwd); ZCC=${ZCC:-zig cc -target arm-linux-musleabihf -mcpu=krait}
file -b "$asteroid" | grep 'ELF 32-bit.*ARM.*statically linked' >/dev/null || { echo "$asteroid no es ARM32 estático" >&2; exit 1; }
strings -n 12 "$asteroid" | grep -F "ASTEROID_M7_VERSION=$version" >/dev/null || { echo "no declara la versión $version" >&2; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
meta=$work/META-INF/com/google/android; mkdir -p "$meta" "$work/asteroid/apps"
$ZCC -Os -s -static -nostdlib -ffreestanding -fno-stack-protector -fno-sanitize=all -fno-builtin -o "$work/asteroid/init" "$root/src/supervisor.c"
rustc -O -C strip=symbols -C linker=rust-lld --target armv7-unknown-linux-musleabihf -o "$work/asteroid/bootpatch" "$root/tools/bootpatch.rs"
cp "$asteroid" "$work/asteroid/asteroid"; cp "$src/LICENSE" "$src/NOTICE" "$work/asteroid/"
printf 'ASTEROID: https://github.com/rdr-retro/Asteroid-Rust/tree/%s\nArranque e instalador: https://github.com/rdr-retro/Htconem7-init\n' "$(git -C "$src" rev-parse HEAD)" > "$work/asteroid/SOURCE.txt"
for a in "$@"; do cp "${a#*=}" "$work/asteroid/apps/${a%%=*}"; done
[ -s "$work/asteroid/apps/launcher.apk" ] || { echo 'falta launcher.apk' >&2; exit 1; }
(cd "$work/asteroid" && find . -type f -printf '%s %P\n' | sort -k2 > "$work/t" && mv "$work/t" tamanos.txt)
need=$(( $(du -sk "$work/asteroid" | cut -f1) + 32768 ))
sed "s/@VERSION@/v$version/g; s/@NEED_KB@/$need/g" "$root/installer/update-binary" > "$meta/update-binary"
: > "$meta/updater-script"; chmod 755 "$meta/update-binary"
rm -f "$out"; (cd "$work" && zip -qr -X "$out" META-INF asteroid); unzip -tq "$out" >/dev/null
printf '%s  %s bytes  sha256 %s\n' "$out" "$(stat -c %s "$out")" "$(sha256sum "$out" | cut -d' ' -f1)"
