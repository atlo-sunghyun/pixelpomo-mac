import Foundation

/// 뽀모도로 사이클의 단계.
enum Phase: Equatable {
    case work
    case rest
}

/// 타이머 상태 머신의 상태.
enum EngineState: Equatable {
    case idle
    case running(Phase)
    case paused(Phase)
}

/// UI와 무관한 순수 타이머 상태 머신.
/// 잔여 시간은 종료 시각(Date) 비교로 계산 — 드리프트 없고 잠자기 복귀에도 정확.
final class TimerEngine {
    private(set) var state: EngineState = .idle

    /// 세션 시작 시점에 호출해 길이를 얻는다 — 설정 변경은 다음 세션부터 자동 반영.
    private let workDuration: () -> TimeInterval
    private let restDuration: () -> TimeInterval

    private var endDate: Date?
    private var pausedRemaining: TimeInterval?
    private var timer: Timer?

    /// 매초 호출 (잔여 초).
    var onTick: ((TimeInterval) -> Void)?
    /// 상태 전이 시 호출.
    var onStateChange: ((EngineState) -> Void)?
    /// 세션 종료 시 호출 (끝난 단계, 다음 단계). 이후 자동으로 다음 세션 시작.
    var onSessionEnd: ((_ finished: Phase, _ next: Phase) -> Void)?

    init(workDuration: @escaping () -> TimeInterval,
         restDuration: @escaping () -> TimeInterval) {
        self.workDuration = workDuration
        self.restDuration = restDuration
    }

    /// 현재 잔여 시간(초). idle이면 다음 작업 세션 길이.
    var remaining: TimeInterval {
        switch state {
        case .idle:
            return workDuration()
        case .running:
            return max(0, endDate?.timeIntervalSinceNow ?? 0)
        case .paused:
            return pausedRemaining ?? 0
        }
    }

    /// 시작 / 일시정지 / 재개 토글.
    func toggle() {
        switch state {
        case .idle:
            start(phase: .work)
        case .running(let phase):
            pausedRemaining = max(1, endDate?.timeIntervalSinceNow ?? 1)
            endDate = nil
            stopTimer()
            state = .paused(phase)
            onStateChange?(state)
        case .paused(let phase):
            endDate = Date().addingTimeInterval(pausedRemaining ?? 1)
            pausedRemaining = nil
            state = .running(phase)
            startTimer()
            onStateChange?(state)
        }
    }

    /// 대기 상태로 리셋. 타이머 완전 정지.
    func reset() {
        stopTimer()
        endDate = nil
        pausedRemaining = nil
        state = .idle
        onStateChange?(state)
    }

    private func start(phase: Phase) {
        let duration = (phase == .work) ? workDuration() : restDuration()
        endDate = Date().addingTimeInterval(duration)
        pausedRemaining = nil
        state = .running(phase)
        startTimer()
        onStateChange?(state)
    }

    private func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
        timer.tolerance = 0.1
        // 메뉴 열림(이벤트 트래킹) 중에도 갱신되도록 .common 모드에 등록.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard case .running(let phase) = state, let end = endDate else { return }
        let remainingNow = end.timeIntervalSinceNow
        if remainingNow <= 0 {
            let next: Phase = (phase == .work) ? .rest : .work
            onSessionEnd?(phase, next)
            start(phase: next) // 작업 ↔ 휴식 자동 전환
        } else {
            onTick?(remainingNow)
        }
    }
}
