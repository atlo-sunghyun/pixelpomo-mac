<p align="center">
  <img src="docs/pixelpomo.png" width="100%" alt="PixelPomo · A Pomodoro timer for Mac">
</p>

<h2 align="center">When you get to work, Momo opens a laptop too.</h2>

<p align="center">
  <b>PixelPomo</b> is a tiny desktop cat with a Pomodoro timer.<br>
  Click Momo to start. You get a typing buddy for 25 minutes, a little victory dance, then a five-minute catnap.
</p>

<p align="center">
  <a href="https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest/download/PixelPomo.dmg"><strong>Download free for Mac ↓</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest">Release notes</a>
  &nbsp; · &nbsp; <a href="README.md">한국어</a>
  <br>
  <sub>macOS 13+ &nbsp;·&nbsp; Apple Silicon and Intel &nbsp;·&nbsp; Notarized by Apple &nbsp;·&nbsp; Korean menus</sub>
</p>

## Your first 25 minutes

![Click to start, tuck Momo against the right edge, bring the cat back, then watch the timer switch to a break.](docs/demo.en.gif)

<sub>Momo and the menu bar timer were captured from the running app and placed on a sample desktop. The demo skips ahead. The task list and wallpaper are for illustration.</sub>

**Need more space?** Drag Momo to either side of the screen. A little face peeks around the edge while the countdown continues in the menu bar. Click the face to bring Momo back.

**Stepping away?** Click Momo once to pause and again to resume. Otherwise, focus sessions and breaks alternate automatically.

## Install

1. Open [PixelPomo.dmg](https://github.com/atlo-sunghyun/pixelpomo-mac/releases/latest/download/PixelPomo.dmg) and drag **PixelPomo** into **Applications**.
2. Launch PixelPomo from Applications. Look for Momo near the bottom right of your screen and a cat in the menu bar. There’s no Dock icon.
3. Click Momo to start. Allow notifications if you’d like an alert at each transition.

## Find your rhythm

Right-click Momo or click the menu bar cat. The app’s menus are in Korean.

| Menu | What it does |
| --- | --- |
| 시작 / 일시정지 / 재개 | Start, pause or resume |
| 모모 잠시 숨기기 / 모모 다시 보이기 | Tuck Momo away or bring the cat back |
| 리셋 | Reset the timer |
| 작업 시간 | Focus for 15, 20, **25**, 30, 45, 50 or 60 minutes |
| 휴식 시간 | Rest for **5**, 10, 15 or 20 minutes |
| 캐릭터 크기 | Small, **medium**, large or extra large |
| 종료 | Quit PixelPomo |

Duration changes apply the next time that type of session starts. Size changes are immediate. Momo remembers your preferences and position on your Mac. No account or internet connection required.

<details>
<summary><strong>Build from source</strong></summary>

Use macOS 13 or later and Xcode or Command Line Tools with Swift 5.9 or later. The app uses AppKit and has no external package dependencies.

```bash
git clone https://github.com/atlo-sunghyun/pixelpomo-mac.git
cd pixelpomo-mac
./make-app.sh
open PixelPomo.app
```

Run `swift build` for a debug build. The script above builds an ad hoc signed app for your Mac. See [make-dmg.sh](make-dmg.sh) for distribution options.

- [TimerEngine.swift](Sources/PixelPomo/TimerEngine.swift) manages sessions and the countdown.
- [CharacterWindow.swift](Sources/PixelPomo/CharacterWindow.swift) handles dragging and screen edges.
- [Character design](DESIGN.md) and [asset tools](tools/README.md) cover Momo’s 64×64 pixel animation in Korean.

</details>

<p align="center"><img src="docs/hero-states.png" width="650" alt="Momo waiting, typing, resting, pausing, cheering and peeking"></p>
