import AppKit

/// NSStatusItem — 상태 글리프 + mm:ss 표시, 메뉴(시작/일시정지·리셋·시간 설정·종료).
/// 같은 NSMenu를 캐릭터 창의 컨텍스트 메뉴로도 공유한다.
final class MenuBarController: NSObject, NSMenuDelegate {
    let menu = NSMenu()

    var onToggle: (() -> Void)?
    var onReset: (() -> Void)?
    var onScaleChange: (() -> Void)?
    var onCharacterVisibilityToggle: (() -> Void)?

    private let statusItem: NSStatusItem
    private var startPauseItem: NSMenuItem!
    private var characterVisibilityItem: NSMenuItem!
    private var resetItem: NSMenuItem!
    private var workSubmenu: NSMenu!
    private var restSubmenu: NSMenu!
    private var scaleSubmenu: NSMenu!
    private var currentState: EngineState = .idle
    private var currentRemaining: TimeInterval = 0
    private var characterIsTucked = false

    private static let workPresets = [15, 20, 25, 30, 45, 50, 60]
    private static let restPresets = [5, 10, 15, 20]
    private static let scalePresets: [(title: String, scale: Int)] = [
        ("작게", 1), ("보통", 2), ("크게", 3), ("아주 크게", 4),
    ]

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        buildMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        if let button = statusItem.button {
            button.imagePosition = .imageLeading
            button.imageScaling = .scaleProportionallyDown
            button.imageHugsTitle = true
        }
        update(state: .idle, remaining: 0)
    }

    // MARK: - 상태 표시

    /// 발바닥 아이콘과 남은 시간을 별도 영역으로 표시한다.
    /// 텍스트 글리프를 쓰지 않아 아이콘이 구분선처럼 보이거나 숫자에 붙는 문제를 피한다.
    func update(state: EngineState, remaining: TimeInterval) {
        currentState = state
        currentRemaining = remaining
        let text: String
        switch state {
        case .idle:
            text = ""
        case .running:
            text = Self.mmss(remaining)
        case .paused:
            text = Self.mmss(remaining)
        }
        guard let button = statusItem.button else { return }
        button.image = MenuBarIcon.image(for: state)
        button.toolTip = toolTip(for: state, remaining: remaining)
        // monospacedDigit 폰트로 폭 고정 — 초가 바뀌어도 메뉴바가 흔들리지 않는다.
        button.attributedTitle = NSAttributedString(
            string: text,
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)]
        )
    }

    func updateCharacterVisibility(isTucked: Bool) {
        characterIsTucked = isTucked
        characterVisibilityItem.title = isTucked ? "모모 다시 보이기" : "모모 잠시 숨기기"
        characterVisibilityItem.image = MenuBarIcon.image(for: .idle)
        statusItem.button?.toolTip = toolTip(for: currentState, remaining: currentRemaining)
    }

    private func toolTip(for state: EngineState, remaining: TimeInterval) -> String {
        if characterIsTucked {
            return "모모가 숨어 있어요 · 클릭해서 다시 보기"
        }
        switch state {
        case .idle:
            return "모모 · 시작할 준비가 됐어요"
        case .running(.work):
            return "모모 · 작업 중 · \(Self.mmss(remaining)) 남음"
        case .running(.rest):
            return "모모 · 휴식 중 · \(Self.mmss(remaining)) 남음"
        case .paused:
            return "모모 · 일시정지 · \(Self.mmss(remaining)) 남음"
        }
    }

    /// 캐릭터 배지에서도 같은 포맷을 쓴다.
    static func mmss(_ remaining: TimeInterval) -> String {
        let total = max(0, Int(remaining.rounded(.up)))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    // MARK: - 메뉴 구성

    private func buildMenu() {
        startPauseItem = NSMenuItem(title: "시작", action: #selector(toggleAction(_:)), keyEquivalent: "")
        startPauseItem.target = self
        menu.addItem(startPauseItem)

        characterVisibilityItem = NSMenuItem(
            title: "모모 잠시 숨기기",
            action: #selector(toggleCharacterVisibility(_:)),
            keyEquivalent: ""
        )
        characterVisibilityItem.target = self
        characterVisibilityItem.image = MenuBarIcon.image(for: .idle)
        menu.addItem(characterVisibilityItem)

        resetItem = NSMenuItem(title: "리셋", action: #selector(resetAction(_:)), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let workItem = NSMenuItem(title: "작업 시간", action: nil, keyEquivalent: "")
        workSubmenu = NSMenu(title: "작업 시간")
        workSubmenu.autoenablesItems = false
        for minutes in Self.workPresets {
            let item = NSMenuItem(title: "\(minutes)분", action: #selector(selectWorkMinutes(_:)), keyEquivalent: "")
            item.target = self
            item.tag = minutes
            workSubmenu.addItem(item)
        }
        workItem.submenu = workSubmenu
        menu.addItem(workItem)

        let restItem = NSMenuItem(title: "휴식 시간", action: nil, keyEquivalent: "")
        restSubmenu = NSMenu(title: "휴식 시간")
        restSubmenu.autoenablesItems = false
        for minutes in Self.restPresets {
            let item = NSMenuItem(title: "\(minutes)분", action: #selector(selectRestMinutes(_:)), keyEquivalent: "")
            item.target = self
            item.tag = minutes
            restSubmenu.addItem(item)
        }
        restItem.submenu = restSubmenu
        menu.addItem(restItem)

        let scaleItem = NSMenuItem(title: "캐릭터 크기", action: nil, keyEquivalent: "")
        scaleSubmenu = NSMenu(title: "캐릭터 크기")
        scaleSubmenu.autoenablesItems = false
        for preset in Self.scalePresets {
            let item = NSMenuItem(title: preset.title, action: #selector(selectScale(_:)), keyEquivalent: "")
            item.target = self
            item.tag = preset.scale
            scaleSubmenu.addItem(item)
        }
        scaleItem.submenu = scaleSubmenu
        menu.addItem(scaleItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "종료", action: #selector(quitAction(_:)), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    /// 메뉴가 열리기 직전 — 상태별 제목·활성화·체크 표시 갱신.
    func menuNeedsUpdate(_ menu: NSMenu) {
        switch currentState {
        case .idle:
            startPauseItem.title = "시작"
        case .running:
            startPauseItem.title = "일시정지"
        case .paused:
            startPauseItem.title = "재개"
        }
        resetItem.isEnabled = (currentState != .idle)
        for item in workSubmenu.items {
            item.state = (item.tag == Settings.shared.workMinutes) ? .on : .off
        }
        for item in restSubmenu.items {
            item.state = (item.tag == Settings.shared.restMinutes) ? .on : .off
        }
        for item in scaleSubmenu.items {
            item.state = (item.tag == Settings.shared.characterScale) ? .on : .off
        }
    }

    // MARK: - 액션

    @objc private func toggleAction(_ sender: Any?) { onToggle?() }
    @objc private func toggleCharacterVisibility(_ sender: Any?) { onCharacterVisibilityToggle?() }
    @objc private func resetAction(_ sender: Any?) { onReset?() }

    /// 시간 변경은 다음 세션부터 적용 (엔진이 세션 시작 시점에 Settings를 읽음).
    @objc private func selectWorkMinutes(_ sender: NSMenuItem) {
        Settings.shared.workMinutes = sender.tag
    }

    @objc private func selectRestMinutes(_ sender: NSMenuItem) {
        Settings.shared.restMinutes = sender.tag
    }

    /// 캐릭터 크기 변경은 즉시 적용.
    @objc private func selectScale(_ sender: NSMenuItem) {
        Settings.shared.characterScale = sender.tag
        onScaleChange?()
    }

    @objc private func quitAction(_ sender: Any?) {
        NSApp.terminate(nil)
    }
}
