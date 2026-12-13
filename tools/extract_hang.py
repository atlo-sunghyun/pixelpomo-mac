"""개별 생성한 매달림(빼꼼) 아트 → hanging-left/right.png (64×64).

사용: python3 tools/extract_hang.py [생성원본.png]
      (기본: output/imagegen/momo-hidetail-hang-v1.png)

- 흰 배경은 4개 코너 flood fill로만 제거해 내부 크림색을 보존
- 이미지 자체에서 24색 적응형 팔레트 → 최빈값(mode) 풀링
- hanging-left: 엣지 라인이 캔버스 왼쪽에 오도록 플러시, hanging-right는 좌우 반전
"""
import sys
from collections import Counter, deque

import numpy as np
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else 'output/imagegen/momo-hidetail-hang-v1.png'
OUT = 'Sources/PixelPomo/Resources'
GRID, BOX = 64, 60

img = Image.open(SRC).convert('RGB')
arr = np.array(img)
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
mask = ~bg
ys, xs = np.nonzero(mask)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()

crop = arr[y0:y1 + 1, x0:x1 + 1]
cmask = mask[y0:y1 + 1, x0:x1 + 1]
uh, uw = crop.shape[:2]

opq = crop[cmask][::7]
im = Image.new('RGB', (len(opq), 1)); im.putdata([tuple(p) for p in opq])
qz = im.quantize(colors=24)
pal = np.array(qz.getpalette()[:72]).reshape(-1, 3)

idx = np.full((uh, uw), -1, dtype=np.int16)
pts = np.nonzero(cmask)
rgb = crop[pts].astype(np.int32)
d = ((rgb[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)
idx[pts] = d.argmin(axis=1)

s = BOX / max(uw, uh)
tw, th = max(1, round(uw * s)), max(1, round(uh * s))
out = np.full((th, tw), -1, dtype=np.int16)
yb = [round(i * uh / th) for i in range(th + 1)]
xb = [round(i * uw / tw) for i in range(tw + 1)]
for ty in range(th):
    for tx in range(tw):
        block = idx[yb[ty]:yb[ty + 1], xb[tx]:xb[tx + 1]].ravel()
        op = block[block >= 0]
        if len(op) * 2 >= len(block):
            out[ty, tx] = Counter(op.tolist()).most_common(1)[0][0]

canvas = np.full((GRID, GRID), -1, dtype=np.int16)
py0 = (GRID - th) // 2
canvas[py0:py0 + th, 0:tw] = out  # 왼쪽 플러시
rgba = np.zeros((GRID, GRID, 4), dtype=np.uint8)
m = canvas >= 0
rgba[m, :3] = pal[canvas[m]]
rgba[m, 3] = 255
left = Image.fromarray(rgba)
left.save(f'{OUT}/hanging-left.png')
left.transpose(Image.FLIP_LEFT_RIGHT).save(f'{OUT}/hanging-right.png')
print(f'saved hanging-left/right.png ({tw}x{th} content)')
