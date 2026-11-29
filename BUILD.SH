#!/bin/sh
# Rebuild DESKPOP.EXE and DPSETUP.EXE from the assembly source.
# Needs only NASM (2.14+) and Python 3 - no Windows compiler.
set -e
cd "$(dirname "$0")"
for p in DESKPOP DPSETUP; do
    nasm -f bin -o $p.BIN $p.ASM
done
python3 ARGCHECK.PY DESKPOP.ASM DPSETUP.ASM || true
python3 MKNE.PY DESKPOP DPSETUP
python3 NEDUMP.PY DESKPOP.EXE DPSETUP.EXE | grep RESULT
