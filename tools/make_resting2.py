"""momo-resting1.png에서 숨쉬기 프레임(momo-resting2.png) 파생.

사용: python3 tools/make_resting2.py

- 몸 상단 40%를 1px 아래로 내려앉힘 (숨 내쉬기)
- 우상단에 하늘색 Zzz 픽셀 글자 추가
- 생성 모델 재생성과 달리 픽셀 단위 정합이 보장되어 교차 시 자글거림이 없다.
"""
import numpy as np
from PIL import Image

RES = 'Sources/PixelPomo/Resources'

src = np.array(Image.open(f'{RES}/momo-resting1.png').convert('RGBA'))
alpha = src[:, :, 3] > 0
ys, _ = np.nonzero(alpha)
y_top, y_bot = ys.min(), ys.max()
y_mid = y_top + (y_bot - y_top) * 2 // 5  # 상단 40%만 내려앉음

out = src.copy()
out[y_top:y_mid + 1] = 0
out[y_top + 1:y_mid + 1] = src[y_top:y_mid]

BLUE = (140, 218, 247, 255)
def draw_z(canvas, x0, y0, size):
    rows = ['###', '.#.', '###'] if size == 3 else ['####', '..#.', '.#..', '####']
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch == '#':
                canvas[y0 + dy, x0 + dx] = BLUE

draw_z(out, 50, 6, 3)
draw_z(out, 55, 1, 4)
Image.fromarray(out).save(f'{RES}/momo-resting2.png')
print('saved momo-resting2.png')
