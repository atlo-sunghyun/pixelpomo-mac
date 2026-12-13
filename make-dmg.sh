#!/bin/bash
# 로컬 테스트용 유니버설 DMG를 생성합니다.
# 배포용 서명과 공증은 아래 두 환경 변수를 지정하세요.
# IDENTITY='Developer ID Application: …' NOTARY_PROFILE='…' ./make-dmg.sh
set -euo pipefail
cd "$(dirname "$0")"

IDENTITY="${IDENTITY:-}"
APP="PixelPomo.app"
DMG="PixelPomo.dmg"
HAS_DEVELOPER_ID=0

echo "==> 유니버설 빌드"
UNIVERSAL=1 ./make-app.sh

if [ -n "$IDENTITY" ]; then
  HAS_DEVELOPER_ID=1
  echo "==> Developer ID 서명 (hardened runtime)"
  codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
  codesign --verify --strict --verbose=2 "$APP"
else
  echo "==> IDENTITY 미지정 — ad-hoc 서명 유지"
  codesign --verify --strict --verbose=2 "$APP"
fi

echo "==> ${DMG} 생성"
STAGE="$(mktemp -d)"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "PixelPomo" -srcfolder "$STAGE" -ov -format UDZO "$DMG" -quiet
rm -rf "$STAGE"
if [ "$HAS_DEVELOPER_ID" = "1" ]; then
  codesign --force --timestamp --sign "$IDENTITY" "$DMG"
else
  codesign --force --sign - "$DMG"
fi

if [ -n "${NOTARY_PROFILE:-}" ]; then
  if [ "$HAS_DEVELOPER_ID" != "1" ]; then
    echo "오류: 공증에는 유효한 Developer ID Application 인증서가 필요합니다." >&2
    exit 1
  fi
  echo "==> 공증 제출 (프로필: $NOTARY_PROFILE) — 수 분 걸릴 수 있음"
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "==> 스테이플"
  xcrun stapler staple "$DMG"
  echo "==> 완료: 공증된 $(pwd)/$DMG — 공증 티켓 첨부됨"
else
  if [ "$HAS_DEVELOPER_ID" = "1" ]; then
    echo "==> 완료: $(pwd)/$DMG (Developer ID 서명됨, 공증 생략)"
    echo "    공증까지 하려면: NOTARY_PROFILE=<프로필명> ./make-dmg.sh"
  else
    echo "==> 완료: $(pwd)/$DMG (ad-hoc 서명됨)"
    echo "    로컬 테스트용 빌드입니다."
  fi
fi
