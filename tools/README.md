# 자산 파이프라인 도구

hi-detail 픽셀(64×64) 자산을 생성 원본에서 앱 리소스로 변환하는 스크립트 모음.
모든 스크립트는 **저장소 루트에서** 실행한다.

## 리소스 다시 만들기

앱을 빌드할 때는 이 과정이 필요 없습니다. 원본과 변환된 PNG를 모두 저장소에 포함했습니다.
모모의 원본은 `gpt-image-2`로 만들었고, 흰 배경을 제거한 뒤 픽셀 단위로 정리했습니다.
아래 명령은 로컬에서 앱 리소스를 덮어씁니다.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install Pillow numpy

python3 tools/extract_sheet.py
python3 tools/extract_pair.py output/imagegen/momo-hidetail-paused{1,2}.png momo-paused1 momo-paused2
python3 tools/extract_hang.py
python3 tools/make_resting2.py
python3 tools/make_menu_template.py
python3 make-icon.py
```

## 생성 원본 (output/imagegen/)

| 파일 | 용도 |
|---|---|
| `momo-hidetail-style-seed.png` | 캐릭터 스타일 시드 (edits 레퍼런스용) |
| `momo-hidetail-sheet-v1.png` | 10프레임 시트 (2행×5열, idle/working/resting/paused/cheer) |
| `momo-hidetail-paused1.png` / `paused2.png` | paused 조는 애니메이션 쌍 |
| `momo-hidetail-hang-v1.png` | 엣지 매달림 (왼쪽 기준) |
| `menu-cat-silhouette-v1.png` | 메뉴바 실루엣 |
| `app-icon-hidetail-v1.png` | 앱 아이콘 (네이비 타일 + 얼굴) |

## 변환 스크립트

| 스크립트 | 입력 → 출력 |
|---|---|
| `extract_sheet.py` | 10프레임 시트 → `Resources/momo-*.png` 10종 |
| `extract_pair.py` | 독립 생성 2프레임 → 몸통 정렬된 애니메이션 쌍 (paused1/2에 사용) |
| `extract_hang.py` | 매달림 원본 → `hanging-left.png` + 반전 `hanging-right.png` |
| `make_resting2.py` | `momo-resting1.png` → 상단 1px 압축 + Zzz 숨쉬기 프레임 |
| `make_menu_template.py` | 실루엣 원본 → `menu-cat-template(@2x).png` 템플릿 |
| `../make-icon.py` | `output/imagegen/momo-hidetail-app-icon-master.png` → `AppIcon.icns` (stdlib만 사용) |

## 변환 방식 요약

- 배경 제거: 순수 흰색 근방(min(RGB) ≥ 235)을 코너에서 flood fill — 외곽선으로
  둘러싸인 내부 크림/흰색은 보존된다.
- 다운스케일: 이미지별 적응형 팔레트(24~29색)로 스냅 후 블록 최빈값(mode) 풀링 —
  보간 없이 또렷한 픽셀 아트 유지.
- 애니메이션 정합: 같은 그룹은 union bbox + 공통 스케일. 프레임 간 드리프트는
  몸통(최대 연결 성분) bbox 하단중심 앵커로 보정.
- 미세 애니메이션(숨쉬기 등)은 생성 모델로 재현이 안 되므로(`make_resting2.py`처럼)
  기존 프레임에서 프로그램적으로 파생한다.
