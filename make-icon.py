#!/usr/bin/env python3
"""픽셀 리디자인(hi-detail) 앱 아이콘으로 AppIcon.icns 생성.

output/imagegen/momo-hidetail-app-icon-master.png (1024px, 투명 배경 마스터)를 읽어
iconset 크기들로 박스 평균(프리멀티플라이드 알파) 다운스케일한 뒤 iconutil로
icns를 만든다. 외부 의존성 없음.
사용: python3 make-icon.py  →  ./AppIcon.icns
"""
import pathlib
import struct
import subprocess
import tempfile
import zlib

ROOT = pathlib.Path(__file__).resolve().parent
SOURCE = ROOT / "output" / "imagegen" / "momo-hidetail-app-icon-master.png"
SIZE = 1024


def read_png_rgba(path):
    """비인터레이스 8비트 RGBA PNG 디코더 (필터 0~4 지원)."""
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', "PNG 아님"
    pos, idat = 8, b''
    width = height = None
    while pos < len(data):
        (length,), ctype = struct.unpack('>I', data[pos:pos + 4]), data[pos + 4:pos + 8]
        body = data[pos + 8:pos + 8 + length]
        if ctype == b'IHDR':
            width, height, depth, color, _, _, interlace = struct.unpack('>IIBBBBB', body)
            assert (depth, color, interlace) == (8, 6, 0), "8비트 RGBA 비인터레이스만 지원"
        elif ctype == b'IDAT':
            idat += body
        elif ctype == b'IEND':
            break
        pos += 12 + length
    raw = zlib.decompress(idat)
    stride = width * 4
    rows = []
    prev = bytearray(stride)
    for y in range(height):
        offset = y * (stride + 1)
        filt = raw[offset]
        line = bytearray(raw[offset + 1:offset + 1 + stride])
        for i in range(stride):
            a = line[i - 4] if i >= 4 else 0
            b = prev[i]
            c = prev[i - 4] if i >= 4 else 0
            if filt == 1:
                line[i] = (line[i] + a) & 0xFF
            elif filt == 2:
                line[i] = (line[i] + b) & 0xFF
            elif filt == 3:
                line[i] = (line[i] + (a + b) // 2) & 0xFF
            elif filt == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 0xFF
        prev = line
        rows.append([tuple(line[x * 4:x * 4 + 4]) for x in range(width)])
    return rows


def scale(img, size):
    """박스 평균 다운스케일 — 색은 알파 가중 평균으로 프린지 방지."""
    if size == SIZE:
        return img
    block = SIZE // size
    out = []
    for ty in range(size):
        row = []
        for tx in range(size):
            sr = sg = sb = sa = 0
            for sy in range(ty * block, (ty + 1) * block):
                line = img[sy]
                for sx in range(tx * block, (tx + 1) * block):
                    r, g, b, a = line[sx]
                    sr += r * a; sg += g * a; sb += b * a; sa += a
            n = block * block
            if sa == 0:
                row.append((0, 0, 0, 0))
            else:
                row.append((round(sr / sa), round(sg / sa), round(sb / sa), round(sa / n)))
        out.append(row)
    return out


def write_png(path, rows):
    h, w = len(rows), len(rows[0])
    raw = b''.join(b'\x00' + bytes(c for px in row for c in px) for row in rows)
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
           + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
    pathlib.Path(path).write_bytes(png)


def main():
    art = read_png_rgba(SOURCE)
    assert len(art) == SIZE and len(art[0]) == SIZE, f"{SOURCE} 크기가 {SIZE}×{SIZE}가 아님"
    entries = [
        ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
    ]
    with tempfile.TemporaryDirectory() as tmp:
        iconset = pathlib.Path(tmp) / "AppIcon.iconset"
        iconset.mkdir()
        cache = {}
        for name, size in entries:
            if size not in cache:
                cache[size] = scale(art, size)
            write_png(iconset / name, cache[size])
        subprocess.run(
            ["iconutil", "-c", "icns", str(iconset), "-o", str(ROOT / "AppIcon.icns")],
            check=True,
        )
    print(f"OK: {ROOT / 'AppIcon.icns'}")


if __name__ == "__main__":
    main()
