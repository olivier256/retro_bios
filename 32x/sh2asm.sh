#!/bin/sh
# usage : sh2asm.sh source.s [sortie.bin]
set -e
BIN="$HOME/opt/cross/sh-elf/bin"
src="$1"
out="${2:-${src%.*}.bin}"
tmp="$(mktemp -t sh2asm)"
trap 'rm -f "$tmp" "$tmp.elf"' EXIT
"$BIN/as" -big -isa=sh2 -I "$(dirname "$src")" -I . -o "$tmp" "$src"
"$BIN/ld" -Ttext=0 -e 0 -o "$tmp.elf" "$tmp"
"$BIN/objcopy" -O binary -j .text "$tmp.elf" "$out"