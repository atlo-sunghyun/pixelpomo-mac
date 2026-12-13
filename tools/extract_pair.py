"""독립 생성된 두 프레임을 몸통 기준 정렬로 함께 64×64 추출 (애니메이션 쌍).

사용: python3 tools/extract_pair.py <frame1.png> <frame2.png> <출력이름1> <출력이름2>
예:   python3 tools/extract_pair.py output/imagegen/momo-hidetail-paused1.png \
          output/imagegen/momo-hidetail-paused2.png momo-paused1 momo-paused2

- 흰 배경 flood fill 제거, 두 프레임 합산 24색 공유 팔레트
- 각 프레임의 최대 연결 성분(몸통) bbox 하단중심을 앵커로 정렬 → 전환 시 흔들림 방지
- union bbox 공통 스케일, 하단 2px 여백, 가로 중앙 배치
"""
import sys
from collections import Counter, deque

import numpy as np
from PIL import Image

GRID, BOX = 64, 60
OUT = 'Sources/PixelPomo/Resources'

def load(path):
    arr = np.array(Image.open(path).convert('RGB'))
    H, W = arr.shape[:2]
    bg_like = arr.min(axis=2) >= 235
    bg = np.zeros((H, W), dtype=bool)
    q = deque()
    for sy, sx in [(0, 0), (0, W - 1), (H - 1, 0), (H - 1, W - 1)]:
        if bg_like[sy, sx]:
            bg[sy, sx] = True; q.append((sy, sx))
    while q:
        y, x = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < H and 0 <= nx < W and bg_like[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True; q.append((ny, nx))
    return arr, ~bg

def largest_comp_anchor(mask):
    """최대 연결 성분(몸통)의 (bottom_y, center_x)."""
    H, W = mask.shape
    labels = np.zeros((H, W), dtype=np.int32)
    best = (0, None)
    nl = 0
    for sy in range(H):
        for sx in np.nonzero(mask[sy] & (labels[sy] == 0))[0]:
            nl += 1
            q = deque([(sy, int(sx))]); labels[sy, sx] = nl
            n = 0; minx = 10**9; maxx = -1; maxy = -1
            while q:
                y, x = q.popleft(); n += 1
                minx = min(minx, x); maxx = max(maxx, x); maxy = max(maxy, y)
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and not labels[ny, nx]:
                            labels[ny, nx] = nl; q.append((ny, nx))
            if n > best[0]:
                best = (n, (maxy, (minx + maxx) / 2))
    return best[1]

paths = sys.argv[1:3]
names = sys.argv[3:5]
frames = {}
for name, path in zip(names, paths):
    arr, mask = load(path)
    frames[name] = (arr, mask, largest_comp_anchor(mask))

allpx = np.vstack([arr[mask][::9] for arr, mask, _ in frames.values()])
im = Image.new('RGB', (len(allpx), 1)); im.putdata([tuple(p) for p in allpx])
qz = im.quantize(colors=24)
pal = np.array(qz.getpalette()[:72]).reshape(-1, 3)

ref = frames[names[0]][2]
rel = {}
for name, (arr, mask, anchor) in frames.items():
    ys, xs = np.nonzero(mask)
    dx, dy = round(ref[1] - anchor[1]), round(ref[0] - anchor[0])
    rgb = arr[ys, xs].astype(np.int32)
    d = ((rgb[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)
    rel[name] = (xs + dx, ys + dy, d.argmin(axis=1))

ux0 = min(v[0].min() for v in rel.values()); ux1 = max(v[0].max() for v in rel.values())
uy0 = min(v[1].min() for v in rel.values()); uy1 = max(v[1].max() for v in rel.values())
uw, uh = ux1 - ux0 + 1, uy1 - uy0 + 1
s = BOX / max(uw, uh)
tw, th = round(uw * s), round(uh * s)
print(f'union {uw}x{uh} -> {tw}x{th}')

for name in names:
    rx, ry, vals = rel[name]
    g = np.full((uh, uw), -1, dtype=np.int16)
    g[ry - uy0, rx - ux0] = vals
    out = np.full((th, tw), -1, dtype=np.int16)
    yb = [round(k * uh / th) for k in range(th + 1)]
    xb = [round(k * uw / tw) for k in range(tw + 1)]
    for ty in range(th):
        for tx in range(tw):
            block = g[yb[ty]:yb[ty + 1], xb[tx]:xb[tx + 1]].ravel()
            op = block[block >= 0]
            if len(op) * 2 >= len(block):
                out[ty, tx] = Counter(op.tolist()).most_common(1)[0][0]
    canvas = np.full((GRID, GRID), -1, dtype=np.int16)
    px0, py0 = (GRID - tw) // 2, GRID - 2 - th
    canvas[py0:py0 + th, px0:px0 + tw] = out
    rgba = np.zeros((GRID, GRID, 4), dtype=np.uint8)
    m = canvas >= 0
    rgba[m, :3] = pal[canvas[m]]
    rgba[m, 3] = 255
    Image.fromarray(rgba).save(f'{OUT}/{name}.png')
    print(f'saved {name}.png')
