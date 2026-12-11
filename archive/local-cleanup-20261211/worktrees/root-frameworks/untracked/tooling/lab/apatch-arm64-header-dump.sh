#!/usr/bin/env bash
# 用法：apatch-arm64-header-dump.sh <Image 路径> ...
# 打印 ARM64 Image 头部字段（text_offset/image_size/flags），用于对照内核头。
set -euo pipefail
python3 - "$@" <<'PYEOF'
import struct, sys
for p in sys.argv[1:]:
    with open(p, "rb") as f:
        d = f.read(64)
    code0 = struct.unpack("<I", d[0:4])[0]
    text_offset = struct.unpack("<Q", d[8:16])[0]
    image_size = struct.unpack("<Q", d[16:24])[0]
    flags = struct.unpack("<Q", d[24:32])[0]
    print(p)
    print("  code0       ", hex(code0))
    print("  text_offset ", hex(text_offset))
    print("  image_size  ", hex(image_size))
    print("  flags       ", hex(flags))
PYEOF
