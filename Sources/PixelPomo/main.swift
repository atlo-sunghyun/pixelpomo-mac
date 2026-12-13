import AppKit

// NSApplication 수동 부트스트랩 — 스토리보드/닙 없이 실행.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // Dock 아이콘 없음 (LSUIElement와 동일 효과)
app.run()
