#!/bin/sh
# usage : m68kasm.sh source.s [sortie.bin]
set -e

CROSS="${CROSS:-$HOME/opt/cross/bin}"
TEXT_ADDRESS="${TEXT_ADDRESS:-0}"
src="${1:-}"

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "usage : sh m68kasm.sh source.s [sortie.bin]" >&2
  exit 2
fi
if [ ! -f "$src" ]; then
  echo "Fichier source introuvable : $src" >&2
  exit 1
fi

for tool in as ld objcopy; do
  if [ ! -x "$CROSS/m68k-elf-$tool" ]; then
    echo "Outil manquant : $CROSS/m68k-elf-$tool (lancez kit32x/build-cross.sh)" >&2
    exit 1
  fi
done

dir=$(dirname "$src")
base=$(basename "$src")
case "$base" in
  *.*) default_out="$dir/${base%.*}.bin" ;;
  *)   default_out="$dir/$base.bin" ;;
esac
out="${2:-$default_out}"

tmp="$(mktemp -t m68kasm)"
trap 'rm -f "$tmp" "$tmp.elf"' EXIT

"$CROSS/m68k-elf-as" -m68000 -I "$dir" -I . -o "$tmp" "$src"
"$CROSS/m68k-elf-ld" -Ttext="$TEXT_ADDRESS" -e 0 -o "$tmp.elf" "$tmp"
"$CROSS/m68k-elf-objcopy" -O binary -j .text "$tmp.elf" "$out"
