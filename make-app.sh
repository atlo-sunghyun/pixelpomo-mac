#!/bin/bash
# PixelPomo.app 번들 생성 스크립트
# 사용: ./make-app.sh              →  현재 아키텍처용 (ad-hoc 서명 포함)
#       UNIVERSAL=1 ./make-app.sh  →  배포용 유니버설 바이너리 (arm64 + x86_64)
set -euo pipefail
cd "$(dirname "$0")"

APP="PixelPomo.app"
if [ "${UNIVERSAL:-0}" = "1" ]; then
  echo "==> swift build -c release (universal: arm64 + x86_64)"
  swift build -c release --arch arm64 --arch x86_64
  BIN=".build/apple/Products/Release/PixelPomo"
else
  echo "==> swift build -c release"
  swift build -c release
  BIN=".build/release/PixelPomo"
fi

echo "==> ${APP} 번들 생성"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/PixelPomo"
cp Info.plist "$APP/Contents/Info.plist"

if [ ! -f AppIcon.icns ]; then
  echo "==> AppIcon.icns 생성 (make-icon.py)"
  python3 make-icon.py
fi
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Sources/PixelPomo/Resources/*.png "$APP/Contents/Resources/"

echo "==> ad-hoc 코드 서명"
codesign --force --sign - "$APP"
codesign --verify --verbose=2 "$APP"

echo "==> 완료: $(pwd)/$APP"
echo "    설치: cp -R $APP /Applications/"
