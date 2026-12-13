import AppKit

/// 컴포넌트 조립 및 수명 관리.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var engine: TimerEngine!
    private var menuBar: MenuBarController!
    private var window: CharacterWindow!
    private let notifier = Notifier()

    /// 세션 전환 cheer 연출 관리 (2.5초간 만세 후 실제 상태로 복귀).
    private var cheerUntil: Date?
    private var cheerRevertItem: DispatchWorkItem?
    private static let cheerDuration: TimeInterval = 2.5

    func applicationDidFinishLaunching(_ notification: Notification) {
        notifier.setUp()

        engine = TimerEngine(
            workDuration: { TimeInterval(Settings.shared.workMinutes * 60) },
            restDuration: { TimeInterval(Settings.shared.restMinutes * 60) }
        )
        menuBar = MenuBarController()
        window = CharacterWindow()

        // 메뉴바 → 엔진/창
        menuBar.onToggle = { [weak self] in self?.userToggle() }
        menuBar.onReset = { [weak self] in self?.userReset() }
        menuBar.onScaleChange = { [weak self] in self?.window.applyScale() }
        menuBar.onCharacterVisibilityToggle = { [weak self] in
            guard let self else { return }
            if self.window.isTucked {
                self.window.revealFromEdge()
            } else {
                self.window.temporarilyTuck()
            }
        }

        // 캐릭터 창 → 엔진/설정 (컨텍스트 메뉴는 메뉴바와 공유)
        let view = window.characterView
        view.contextMenu = menuBar.menu
        view.onClick = { [weak self] in self?.userToggle() }
        view.onMoved = { [weak self] _ in self?.window.settleAfterDrag() }
        view.onEdgeClick = { [weak self] in self?.window.revealFromEdge() }
        window.onTuckedChange = { [weak self] isTucked in
            self?.menuBar.updateCharacterVisibility(isTucked: isTucked)
        }
        menuBar.updateCharacterVisibility(isTucked: window.isTucked)

        // 엔진 → UI
        engine.onTick = { [weak self] remaining in
            guard let self else { return }
            self.menuBar.update(state: self.engine.state, remaining: remaining)
            self.updateBadge()
        }
        engine.onStateChange = { [weak self] state in
            guard let self else { return }
            self.menuBar.update(state: state, remaining: self.engine.remaining)
            self.updateBadge()
            // cheer 연출 중에는 캐릭터 상태 전환을 잠시 미룬다.
            if let until = self.cheerUntil, Date() < until { return }
            self.window.characterView.setVisualState(Self.visualState(for: state))
        }
        engine.onSessionEnd = { [weak self] finished, next in
            self?.handleSessionEnd(finished: finished, next: next)
        }

        menuBar.update(state: engine.state, remaining: engine.remaining)
        updateBadge()
        window.characterView.setVisualState(.idle)
        window.orderFrontRegardless()
    }

    // MARK: - 사용자 액션 (명시적 조작은 cheer 연출을 즉시 중단)

    private func userToggle() {
        cancelCheer(applyEngineState: false)
        engine.toggle()
    }

    private func userReset() {
        cancelCheer(applyEngineState: false)
        engine.reset()
    }

    // MARK: - 세션 종료 → 알림 + cheer

    private func handleSessionEnd(finished: Phase, next: Phase) {
        notifier.notifySessionEnd(finished: finished, next: next)

        cancelCheer(applyEngineState: false)
        cheerUntil = Date().addingTimeInterval(Self.cheerDuration)
        window.characterView.setVisualState(.cheer)

        let item = DispatchWorkItem { [weak self] in
            self?.cancelCheer(applyEngineState: true)
        }
        cheerRevertItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.cheerDuration, execute: item)
    }

    private func cancelCheer(applyEngineState: Bool) {
        cheerUntil = nil
        cheerRevertItem?.cancel()
        cheerRevertItem = nil
        if applyEngineState {
            window.characterView.setVisualState(Self.visualState(for: engine.state))
        }
    }

    /// 캐릭터 머리 위 배지 — 진행/일시정지 중에만 남은 시간 표시.
    private func updateBadge() {
        switch engine.state {
        case .idle:
            window.characterView.timeText = nil
        case .running, .paused:
            window.characterView.timeText = MenuBarController.mmss(engine.remaining)
        }
    }

    private static func visualState(for state: EngineState) -> VisualState {
        switch state {
        case .idle:
            return .idle
        case .running(.work):
            return .working
        case .running(.rest):
            return .resting
        case .paused:
            return .paused
        }
    }
}
