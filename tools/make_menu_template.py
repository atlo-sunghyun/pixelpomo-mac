"""메뉴바 실루엣 생성 원본 → 템플릿 리소스(menu-cat-template.png / @2x).

사용: python3 tools/make_menu_template.py [실루엣원본.png]
      (기본: output/imagegen/menu-cat-silhouette-v1.png)

- 검정 실루엣(밝기 <128)을 알파 마스크로 변환
- 캔버스 16/32px, 콘텐츠 14/28px (상하 여백) — isTemplate이라 색은 시스템이 입힘
"""
import sys

import numpy as np
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else 'output/imagegen/menu-cat-silhouette-v1.png'
RES = 'Sources/PixelPomo/Resources'

img = np.array(Image.open(SRC).convert('L'))
mask = (img < 128).astype(np.uint8) * 255
ys, xs = np.nonzero(mask)
m = Image.fromarray(mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
w, h = m.size
for canvas_px, content_px, name in [(16, 14, 'menu-cat-template'), (32, 28, 'menu-cat-template@2x')]:
    s = content_px / max(w, h)
    tw, th = max(1, round(w * s)), max(1, round(h * s))
    alpha = m.resize((tw, th), Image.BOX)
    cv = Image.new('L', (canvas_px, canvas_px), 0)
    cv.paste(alpha, ((canvas_px - tw) // 2, (canvas_px - th) // 2))
    rgba = Image.merge('RGBA', [Image.new('L', (canvas_px, canvas_px), 0)] * 3 + [cv])
    rgba.save(f'{RES}/{name}.png')
    print(f'saved {name}.png ({tw}x{th} content)')
