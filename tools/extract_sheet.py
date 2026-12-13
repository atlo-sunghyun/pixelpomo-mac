"""hi-detail 시트(2행×5열, 흰 배경) → 64×64 리소스 10종.

사용: python3 tools/extract_sheet.py [시트.png]
      (기본: output/imagegen/momo-hidetail-sheet-v1.png)

- 코너 flood fill로 배경 제거 (셀 내부 크림/흰색 보존)
- 연결 성분 → 셀 할당, 외톨이 회색 그림자 제거
- 전체 시트 적응형 팔레트(28색) + 액센트 보강 → mode 풀링
- 그룹 union bbox + 공통 스케일, idle/resting은 몸통 하단중심 정합
"""
import sys
from collections import Counter, deque

import numpy as np
from PIL import Image

SHEET = sys.argv[1] if len(sys.argv) > 1 else 'output/imagegen/momo-hidetail-sheet-v1.png'
OUT = 'Sources/PixelPomo/Resources'
GRID = 64          # 목표 캔버스
BOX = 60           # 콘텐츠 최대 크기
COLS, ROWS = 5, 2

NAMES = [
    ['idle1', 'idle2', 'working1', 'working2', 'working3'],
    ['resting1', 'resting2', 'paused1', 'cheer1', 'cheer2'],
]
GROUPS = {
    'idle': ['idle1', 'idle2'],
    'working': ['working1', 'working2', 'working3'],
    'resting': ['resting1', 'resting2'],
    'paused': ['paused1'],
    'cheer': ['cheer1', 'cheer2'],
}
ALIGN_BY_BODY = {'idle', 'resting'}

img = Image.open(SHEET).convert('RGB')
arr = np.array(img)
H, W = arr.shape[:2]
xs = [round(i * W / COLS) for i in range(COLS + 1)]
ys = [round(j * H / ROWS) for j in range(ROWS + 1)]

# 1) 배경 flood fill (밝은 픽셀만 통과)
bg_like = arr.min(axis=2) >= 235
bg = np.zeros((H, W), dtype=bool)
q = deque()
for sy, sx in [(0, 0), (0, W - 1), (H - 1, 0), (H - 1, W - 1)]:
    if bg_like[sy, sx] and not bg[sy, sx]:
        bg[sy, sx] = True
        q.append((sy, sx))
while q:
    y, x = q.popleft()
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ny, nx = y + dy, x + dx
        if 0 <= ny < H and 0 <= nx < W and bg_like[ny, nx] and not bg[ny, nx]:
            bg[ny, nx] = True
            q.append((ny, nx))
mask = ~bg

# 2) 성분 라벨링
labels = np.zeros((H, W), dtype=np.int32)
comps = {}
next_label = 0
neigh = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
for sy in range(H):
    for sx in np.nonzero(mask[sy] & (labels[sy] == 0))[0]:
        next_label += 1
        q = deque([(sy, int(sx))])
        labels[sy, sx] = next_label
        n = 0; minx = miny = 10**9; maxx = maxy = -1; sumx = sumy = 0
        while q:
            y, x = q.popleft()
            n += 1; sumx += x; sumy += y
            minx = min(minx, x); maxx = max(maxx, x)
            miny = min(miny, y); maxy = max(maxy, y)
            for dy, dx in neigh:
                ny, nx = y + dy, x + dx
                if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and not labels[ny, nx]:
                    labels[ny, nx] = next_label
                    q.append((ny, nx))
        comps[next_label] = dict(n=n, bbox=(minx, miny, maxx, maxy), cx=sumx / n, cy=sumy / n)

# 3) 셀 할당 + 노이즈/그림자 제거
frame_comps = {}
for label, c in comps.items():
    if c['n'] < 40:
        continue
    px = arr[labels == label]
    mean = px.mean(axis=0)
    v = mean.max(); s = (mean.max() - mean.min())
    # 외톨이 밝은 회색(그림자) 제거: 저채도 + 밝음 + 작음
    if c['n'] < 6000 and s < 25 and v > 150:
        print(f"drop shadow-ish comp {label} n={c['n']} mean={mean.astype(int)}")
        continue
    r = min(int(c['cy'] * ROWS / H), ROWS - 1)
    col = min(int(c['cx'] * COLS / W), COLS - 1)
    frame_comps.setdefault(NAMES[r][col], []).append(label)

# 4) 적응형 팔레트 (28색) + 액센트 보강
opq = arr[mask][::11]
im = Image.new('RGB', (len(opq), 1)); im.putdata([tuple(p) for p in opq])
qz = im.quantize(colors=28)
palette = np.array(qz.getpalette()[:84]).reshape(-1, 3)
def ensure_color(rgb):
    global palette
    d = ((palette - rgb) ** 2).sum(axis=1)
    if d.min() > 1600:  # 거리 40 이상이면 추가
        palette = np.vstack([palette, rgb])
for name, labs in frame_comps.items():
    for l in labs:
        if comps[l]['n'] < 4000:  # Zzz/반짝이/수염 등 소형 요소 색 보존
            med = np.median(arr[labels == l], axis=0).astype(int)
            ensure_color(med)
print('palette size:', len(palette))

# 5) 프레임 레이어 (셀 상대 좌표, 팔레트 인덱스)
def frame_layer(name):
    labs = frame_comps[name]
    own = np.isin(labels, labs)
    pts_y, pts_x = np.nonzero(own)
    rgb = arr[pts_y, pts_x].astype(np.int32)
    d = ((rgb[:, None, :] - palette[None, :, :]) ** 2).sum(axis=2)
    return pts_x, pts_y, d.argmin(axis=1)

def body_anchor(name):
    labs = frame_comps[name]
    biggest = max(labs, key=lambda l: comps[l]['n'])
    mx, my, Mx, My = comps[biggest]['bbox']
    return (My, (mx + Mx) / 2)

frames_rel = {}
for group, members in GROUPS.items():
    ref = body_anchor(members[0]) if group in ALIGN_BY_BODY else None
    for name in members:
        r = [(rr, cc) for rr in range(ROWS) for cc in range(COLS) if NAMES[rr][cc] == name][0]
        cx0, cy0 = xs[r[1]], ys[r[0]]
        px, py, vals = frame_layer(name)
        rx, ry = px - cx0, py - cy0
        if ref is not None:
            b, cx = body_anchor(name)
            rx = rx + round((ref[1] - xs[[c for rr in range(ROWS) for c in range(COLS) if NAMES[rr][c] == members[0]][0]]) - (cx - cx0))
            ry = ry + round((ref[0] - ys[0 if members[0] in NAMES[0] else 1]) - (b - cy0))
        frames_rel[name] = (rx, ry, vals)

def mode_pool(grid_arr, uw, uh, tw, th):
    out = np.full((th, tw), -1, dtype=np.int16)
    yb = [round(i * uh / th) for i in range(th + 1)]
    xb = [round(i * uw / tw) for i in range(tw + 1)]
    for ty in range(th):
        for tx in range(tw):
            block = grid_arr[yb[ty]:yb[ty + 1], xb[tx]:xb[tx + 1]].ravel()
            op = block[block >= 0]
            if len(op) * 2 >= len(block):
                out[ty, tx] = Counter(op.tolist()).most_common(1)[0][0]
    return out

results = {}
for group, members in GROUPS.items():
    ux0 = min(frames_rel[n][0].min() for n in members)
    ux1 = max(frames_rel[n][0].max() for n in members)
    uy0 = min(frames_rel[n][1].min() for n in members)
    uy1 = max(frames_rel[n][1].max() for n in members)
    uw, uh = ux1 - ux0 + 1, uy1 - uy0 + 1
    s = BOX / max(uw, uh)
    tw, th = max(1, round(uw * s)), max(1, round(uh * s))
    print(f"{group:8s} union {uw}x{uh} -> {tw}x{th}")
    for name in members:
        rx, ry, vals = frames_rel[name]
        g = np.full((uh, uw), -1, dtype=np.int16)
        g[ry - uy0, rx - ux0] = vals
        small = mode_pool(g, uw, uh, tw, th)
        canvas = np.full((GRID, GRID), -1, dtype=np.int16)
        px0, py0 = (GRID - tw) // 2, GRID - 2 - th
        canvas[py0:py0 + th, px0:px0 + tw] = small
        results[name] = canvas

strip = Image.new('RGBA', (10 * 266 + 10, 290), (58, 58, 70, 255))
for i, name in enumerate([n for row in NAMES for n in row]):
    canvas = results[name]
    out = np.zeros((GRID, GRID, 4), dtype=np.uint8)
    m = canvas >= 0
    out[m, :3] = palette[canvas[m]]
    out[m, 3] = 255
    pimg = Image.fromarray(out)
    pimg.save(f'{OUT}/momo-{name}.png')
    strip.paste(pimg.resize((256, 256), Image.NEAREST), (10 + i * 266, 20))
strip.save('output/hidetail-sprites-preview.png')
print('saved 10 sprites + output/hidetail-sprites-preview.png')
