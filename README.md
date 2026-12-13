<p align="center">
  <img src="docs/pixelpomo.ko.png" width="100%" alt="PixelPomo · 픽셀 고양이 모모와 함께 쓰는 Mac용 뽀모도로 타이머">
</p>

<h2 align="center">내가 일하면 모모도 노트북을 펼쳐요.</h2>

<p align="center">
  <b>PixelPomo</b>는 화면 한쪽에 사는 작은 고양이 타이머예요.<br>
  모모를 한 번 누르면 25분 동안 함께 타자를 치고, 시간이 다 되면 만세를 한 뒤 5분간 낮잠을 자요.
</p>

<p align="center">
  <a href="https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest/download/PixelPomo.dmg"><strong>Mac용 무료 다운로드 ↓</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest">릴리스 노트</a>
  &nbsp; · &nbsp; <a href="README.en.md">English</a>
  <br>
  <sub>macOS 13 이상 &nbsp;·&nbsp; Apple Silicon 및 Intel &nbsp;·&nbsp; Apple 공증 완료</sub>
</p>

## 모모와 첫 25분

![모모를 클릭해 작업을 시작하고 화면 오른쪽으로 밀어 숨긴 뒤, 다시 꺼내 작업을 마치고 휴식으로 넘어가는 모습](docs/demo.gif)

<sub>실행 중인 앱에서 캡처한 모모와 메뉴 막대 타이머를 예시 작업 화면에 배치했습니다. 중간 시간을 건너뛰었습니다. 작업 노트와 배경은 데모용입니다.</sub>

**글을 쓸 자리가 더 필요하면** 모모를 화면 왼쪽이나 오른쪽 끝으로 끌어 보세요. 얼굴만 빼꼼 내밀고 기다려요. 남은 시간은 계속 메뉴 막대에 보이고, 얼굴을 한 번 누르면 모모가 다시 나와요.

**잠깐 자리를 비울 땐** 모모를 클릭해 멈추고, 돌아와서 다시 클릭하세요. 그대로 두면 집중과 휴식이 자동으로 반복됩니다.

## 설치

1. [PixelPomo.dmg](https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest/download/PixelPomo.dmg)를 열고 **PixelPomo**를 **응용 프로그램** 폴더로 드래그합니다.
2. 응용 프로그램에서 PixelPomo를 엽니다. Dock 대신 화면 오른쪽 아래와 메뉴 막대에서 모모를 찾을 수 있어요.
3. 모모를 클릭해 시작합니다. 집중과 휴식이 끝날 때 알림을 받고 싶다면 알림을 허용하세요.

## 내 리듬에 맞추기

모모를 **우클릭**하거나 **메뉴 막대의 고양이**를 누르면 설정을 바꿀 수 있어요.

| 메뉴 | 선택할 수 있는 값 |
| --- | --- |
| 작업 시간 | 15 · 20 · **25** · 30 · 45 · 50 · 60분 |
| 휴식 시간 | **5** · 10 · 15 · 20분 |
| 캐릭터 크기 | 작게 · **보통** · 크게 · 아주 크게 |

시간 변경은 다음에 해당 세션이 시작될 때부터 적용되고, 크기는 바로 바뀝니다. 설정과 모모의 위치는 Mac에 저장돼요. 계정이나 인터넷 연결 없이 쓸 수 있습니다.

<details>
<summary><strong>소스에서 빌드하기</strong></summary>

macOS 13 이상과 Swift 5.9 이상이 포함된 Xcode 또는 Command Line Tools가 필요합니다. Swift와 AppKit으로 만들었고, 외부 패키지 의존성은 없습니다.

```bash
git clone https://github.com/atlo-sunghyun/pixelpomo-mac.git
cd pixelpomo-mac
./make-app.sh
open PixelPomo.app
```

`swift build`로 개발용 빌드를 만들 수 있습니다. `./make-app.sh`는 현재 Mac용 앱 번들에 로컬 서명을 합니다. 배포용 빌드와 공증 옵션은 [make-dmg.sh](make-dmg.sh)에 있습니다.

- [TimerEngine.swift](Sources/PixelPomo/TimerEngine.swift)에서 세션 상태와 시간을 관리합니다.
- [CharacterWindow.swift](Sources/PixelPomo/CharacterWindow.swift)에서 드래그와 화면 가장자리 동작을 처리합니다.
- [캐릭터 디자인](DESIGN.md)과 [리소스 제작 과정](tools/README.md)에서 모모의 64×64 픽셀 애니메이션을 살펴볼 수 있습니다.

</details>

<p align="center">
  <img src="docs/hero-states.png" width="650" alt="깜빡이고, 일하고, 자고, 졸고, 만세하고, 빼꼼 내다보는 모모">
</p>
