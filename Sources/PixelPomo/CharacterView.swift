import AppKit

/// 캐릭터가 표현하는 시각 상태 (엔진 상태 + cheer 연출).
enum VisualState: Equatable {
    case idle
    case working
    case resting
    case paused
    case cheer
}

/// 스프라이트 프레임을 직접 그리는 뷰.
/// - 2fps(500ms) 애니메이션, 프레임이 실제로 바뀔 때만 needsDisplay.
/// - paused(1프레임)이거나 창이 가려져 있으면 애니메이션 타이머 완전 정지 → CPU 0%.
final class CharacterView: NSView {
    var onClick: (() -> Void)?
    var onMoved: ((NSPoint) -> Void)?
    var onEdgeClick: (() -> Void)?
    var contextMenu: NSMenu?

    /// 캐릭터 머리 위 배지에 표시할 남은 시간 (nil이면 배지 숨김).
    var timeText: String? {
        didSet {
            if timeText != oldValue { needsDisplay = true }
        }
    }

    /// 스프라이트 한 변 길이에 비례하는 배지 영역 높이.
    static func badgeHeight(forSpriteSide side: CGFloat) -> CGFloat {
        max(20, side * 0.15)
    }

    private var visualState: VisualState = .idle
    private var frameIndex = 0
    private var currentFrame: SpriteFrame = .idle1
    private var animationTimer: Timer?
    private var occlusionObserver: NSObjectProtocol?
    private(set) var tuckedEdge: CharacterEdge?

    private var dragStartMouse: NSPoint?
    private var dragStartOrigin: NSPoint?
    private var didDrag = false

    private static let hangingImages: [CharacterEdge: NSImage] = {
        var images: [CharacterEdge: NSImage] = [:]
        for (edge, name) in [(CharacterEdge.left, "hanging-left"), (.right, "hanging-right")] {
            // 패키징 앱은 Contents/Resources의 직접 복사본을 우선 사용하고,
            // swift run / 디버그 빌드에서는 SwiftPM 리소스 번들을 사용한다.
            let url = Bundle.main.url(forResource: name, withExtension: "png")
                ?? Bundle.module.url(forResource: name, withExtension: "png")
            if let url, let image = NSImage(contentsOf: url) {
                images[edge] = image
            }
        }
        return images
    }()

    private static let frameInterval: TimeInterval = 0.5
    private static let dragThreshold: CGFloat = 3

    deinit {
        if let observer = occlusionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        animationTimer?.invalidate()
    }

    // MARK: - 애니메이션 시퀀스 (DESIGN.md 애니메이션 노트 기준)

    private var sequence: [SpriteFrame] {
        switch visualState {
        case .idle:
            // idle_1 길게(4틱) → idle_2(1틱) 깜빡임
            return [.idle1, .idle1, .idle1, .idle1, .idle2]
        case .working:
            return [.working1, .working2, .working3]
        case .resting:
            return [.resting1, .resting2]
        case .paused:
            // 나른하게 있다가 잠깐 눈을 감는 꾸벅꾸벅 리듬 (2.5초 : 1초)
            return [.paused1, .paused1, .paused1, .paused1, .paused1, .paused2, .paused2]
        case .cheer:
            return [.cheer1, .cheer2]
        }
    }

    func setVisualState(_ state: VisualState) {
        guard state != visualState else { return }
        visualState = state
        frameIndex = 0
        setFrame(sequence[0])
        updateAnimationTimer()
    }

    func setTuckedEdge(_ edge: CharacterEdge?) {
        guard edge != tuckedEdge else { return }
        tuckedEdge = edge
        needsDisplay = true
        updateAnimationTimer()
    }

    private func setFrame(_ frame: SpriteFrame) {
        guard frame != currentFrame else { return }
        currentFrame = frame
        needsDisplay = true
    }

    private func advanceFrame() {
        frameIndex = (frameIndex + 1) % sequence.count
        setFrame(sequence[frameIndex])
    }

    private func updateAnimationTimer() {
        let windowVisible = window?.occlusionState.contains(.visible) ?? false
        let shouldAnimate = tuckedEdge == nil && sequence.count > 1 && windowVisible
        if shouldAnimate {
            guard animationTimer == nil else { return }
            let timer = Timer(timeInterval: Self.frameInterval, repeats: true) { [weak self] _ in
                self?.advanceFrame()
            }
            timer.tolerance = 0.1
            RunLoop.main.add(timer, forMode: .common)
            animationTimer = timer
        } else {
            animationTimer?.invalidate()
            animationTimer = nil
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let observer = occlusionObserver {
            NotificationCenter.default.removeObserver(observer)
            occlusionObserver = nil
        }
        if let window {
            // 창이 가려지거나 다시 보일 때 애니메이션을 멈추고/재개한다.
            occlusionObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.updateAnimationTimer()
            }
        }
        updateAnimationTimer()
    }

    // MARK: - 그리기

    override func draw(_ dirtyRect: NSRect) {
        if let tuckedEdge {
            drawHangingMomo(edge: tuckedEdge)
            return
        }
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        // 스프라이트: 창 하단 정사각 영역에 정수 스케일, 보간 없이 선명하게.
        let side = bounds.width
        context.saveGState()
        context.interpolationQuality = .none
        context.setShouldAntialias(false)
        context.draw(Sprites.image(for: currentFrame),
                     in: NSRect(x: 0, y: 0, width: side, height: side))
        context.restoreGState()
        drawBadge()
    }

    /// 화면 엣지를 붙잡고 빼꼼 내다보는 엣지별 전용 매달림 스프라이트.
    private func drawHangingMomo(edge: CharacterEdge) {
        guard let image = Self.hangingImages[edge],
              let context = NSGraphicsContext.current?.cgContext else { return }
        let scale = max(1, floor(min(bounds.width, bounds.height) / CGFloat(Sprites.gridSize)))
        let side = CGFloat(Sprites.gridSize) * scale
        let target = NSRect(
            x: floor((bounds.width - side) / 2),
            y: floor((bounds.height - side) / 2),
            width: side,
            height: side
        )
        context.saveGState()
        context.interpolationQuality = .none
        context.setShouldAntialias(false)
        image.draw(
            in: target,
            from: .zero,
            operation: .sourceOver,
            fraction: 1,
            respectFlipped: true,
            hints: [.interpolation: NSImageInterpolation.none]
        )
        context.restoreGState()
    }

    /// 머리 위 남은 시간 배지 — 다크 라운드 캡슐 + 크림색 숫자.
    private func drawBadge() {
        guard let text = timeText else { return }
        let side = bounds.width
        let badgeH = Self.badgeHeight(forSpriteSide: side)
        let font = NSFont.monospacedDigitSystemFont(ofSize: badgeH * 0.6, weight: .bold)
        let string = NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: NSColor(srgbRed: 1.0, green: 0.945, blue: 0.863, alpha: 1.0),
        ])
        let textSize = string.size()
        let padX = badgeH * 0.45
        let badgeRect = NSRect(
            x: (bounds.width - textSize.width - padX * 2) / 2,
            y: bounds.height - badgeH,
            width: textSize.width + padX * 2,
            height: badgeH
        )
        let capsule = NSBezierPath(roundedRect: badgeRect, xRadius: badgeH / 2, yRadius: badgeH / 2)
        NSColor(srgbRed: 26 / 255, green: 26 / 255, blue: 46 / 255, alpha: 0.85).setFill()
        capsule.fill()
        string.draw(at: NSPoint(
            x: badgeRect.minX + padX,
            y: badgeRect.minY + (badgeH - textSize.height) / 2
        ))
    }

    // MARK: - 마우스 입력 (클릭 = 토글, 드래그 = 이동, 우클릭 = 메뉴)

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            showContextMenu(with: event)
            return
        }
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = window?.frame.origin
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStartMouse, let origin = dragStartOrigin, let window else { return }
        let now = NSEvent.mouseLocation
        let dx = now.x - start.x
        let dy = now.y - start.y
        if !didDrag, abs(dx) < Self.dragThreshold, abs(dy) < Self.dragThreshold {
            return // 몇 px 이하 이동은 아직 클릭 후보
        }
        didDrag = true
        window.setFrameOrigin(NSPoint(x: origin.x + dx, y: origin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            dragStartMouse = nil
            dragStartOrigin = nil
            didDrag = false
        }
        if didDrag {
            if let origin = window?.frame.origin {
                onMoved?(origin) // 위치 저장 또는 엣지 스냅
            }
        } else if dragStartMouse != nil {
            if tuckedEdge != nil {
                onEdgeClick?() // 발바닥 클릭은 타이머 토글이 아니라 모모 복귀
            } else {
                onClick?() // 시작/일시정지 토글
            }
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        showContextMenu(with: event)
    }

    private func showContextMenu(with event: NSEvent) {
        guard let menu = contextMenu else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
}
