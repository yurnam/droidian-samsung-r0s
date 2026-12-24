#!/bin/bash
# Create the patched copy of libhybris' bionic linker (/usr/lib/aarch64-linux-gnu/libhybris/linker/q.so)
# used by the GPU (hwcomposer) path on the Galaxy S22.
#
# The patch replaces one instruction: the call to soinfo::increment_ref_count()
# inside do_dlopen() (aarch64 "bl") is replaced by "nop".
# The patched linker is only used through the GPU environment of phoc; the
# system copy of q.so is left untouched.
#
# usage: patch-libhybris-linker.sh <original q.so> <output q.so.patched>
set -euo pipefail
[ $# -eq 2 ] || { echo "usage: $0 <q.so> <q.so.patched>" >&2; exit 2; }
python3 - "$1" "$2" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
d = bytearray(open(src, 'rb').read())
# aarch64: bl soinfo::increment_ref_count@plt ; ldr x19,[sp,#0x58]
pat = bytes.fromhex('75c8ff97') + bytes.fromhex('f32f40f9')
nop = bytes.fromhex('1f2003d5')
i = d.find(pat)
if i < 0 or d.find(pat, i + 1) >= 0:
    sys.exit('pattern not found exactly once; this libhybris linker version is not the tested one')
d[i:i+4] = nop
open(dst, 'wb').write(d)
print('patched at file offset', i)
PY
