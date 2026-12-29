#!/bin/bash
# Uso: make-ota.sh FUENTE_ASTEROID VERSION MIN_ARRANQUE SISTEMA NOTAS.txt CLAVE_PRIVADA SALIDA
# Firma y comprueba una actualización del HTC One M7. No la publica.
set -euo pipefail
[ "$#" -eq 7 ] || { sed -n 2,3p "$0"; exit 2; }
src=$(realpath "$1") version=$2 min=$3 init=$(realpath "$4") notes=$(realpath "$5") key=$(realpath "$6") out=$(realpath -m "$7")
root=$(cd "$(dirname "$0")/.." && pwd)
for p in "$key" "$out"; do case "$p" in "$root"/*|"$src"/*) echo "$p: fuera de los repositorios" >&2; exit 1 ;; esac; done
strings -n 12 "$init" | grep -F "ASTEROID_M7_VERSION=$version" >/dev/null || { echo "no declara la versión $version" >&2; exit 1; }
ota() { cargo run --offline -q --manifest-path "$src/Cargo.toml" -p asteroid-ota --features m7 -- "$@"; }
public=$(ota publica "$key")
[ "$public" = 296fc1dbf244f407e11fd529177edec419e0a5df00abc9535d88c3bc496618ad ] || { echo 'la clave no es la del M7' >&2; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cp "$init" "$work/init"
ota crear "$key" "$version" "$min" "$notes" "$work" "$out"
ota comprobar "$public" "$out"
echo "etiqueta: asteroid-ota-htc-m7-v$version"
