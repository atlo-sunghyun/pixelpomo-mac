import AppKit

enum CharacterEdge: String, Equatable {
    case left
    case right
}

/// 투명 borderless 플로팅 창 — 캐릭터만 떠 있는 것처럼 보인다.
/// 창 높이 = 스프라이트(정사각) + 상단 남은 시간 배지 영역.
final class CharacterWindow: NSWindow {
    let characterView: CharacterView
    var onTuckedChange: ((Bool) -> Void)?

    private(set) var tuckedEdge: CharacterEdge?

    /// 접힌 창 크기 — 캐릭터 크기 설정을 따라간다 (스프라이트 한 변 + 여백).
    private static func tuckedSize() -> NSSize {
        let side = CGFloat(Sprites.gridSize * Settings.shared.characterScale)
        return NSSize(width: side + 4, height: side + 8)
    }
    /// 앞발 일부가 화면 밖으로 넘어가 실제 엣지를 붙잡은 것처럼 보이게 한다.
    private static let edgeOverlap: CGFloat = 8
    private static let snapDistance: CGFloat = 28

    init() {
        let rect = NSRect(origin: .zero, size: Self.contentSize())
        characterView = CharacterView(frame: rect)
        super.init(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
        isMovableByWindowBackground = false // 드래그는 CharacterView가 직접 처리 (클릭/드래그 구분)
        contentView = characterView
        restorePosition()
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    var isTucked: Bool { tuckedEdge != nil }

    private static func contentSize() -> NSSize {
        let side = CGFloat(Sprites.gridSize * Settings.shared.characterScale)
        return NSSize(width: side, height: side + CharacterView.badgeHeight(forSpriteSide: side))
    }

    /// 크기 설정 변경 적용 — 하단 중앙을 기준점으로 리사이즈 후 화면 안으로 보정.
    func applyScale() {
        // 접힌 상태에서도 새 크기로 즉시 다시 접는다.
        if let edge = tuckedEdge, let screen = Self.bestScreen(for: frame) {
            let persist = Settings.shared.characterEdge != nil
            tuck(to: edge, on: screen, centerY: frame.midY, persist: persist)
            return
        }
        let old = frame
        let size = Self.contentSize()
        let origin = NSPoint(x: old.midX - size.width / 2, y: old.minY)
        let clamped = Self.clampToScreen(NSRect(origin: origin, size: size))
        setFrame(clamped, display: true)
        Settings.shared.characterOrigin = clamped.origin
    }

    /// 드래그가 끝난 위치를 판정해 외곽 엣지에는 접고, 안쪽에서는 일반 캐릭터로 복귀한다.
    func settleAfterDrag() {
        let current = frame
        guard let screen = Self.bestScreen(for: current) else { return }
        let visible = screen.visibleFrame
        let centerY = current.midY

        if current.minX <= visible.minX + Self.snapDistance,
           Self.isOuterEdge(.left, of: screen, at: centerY) {
            tuck(to: .left, on: screen, centerY: centerY, persist: true)
            return
        }
        if current.maxX >= visible.maxX - Self.snapDistance,
           Self.isOuterEdge(.right, of: screen, at: centerY) {
            tuck(to: .right, on: screen, centerY: centerY, persist: true)
            return
        }

        if isTucked {
            reveal(around: current)
        } else {
            let clamped = Self.clamp(current, to: visible)
            setFrame(clamped, display: true)
            Settings.shared.characterOrigin = clamped.origin
            Settings.shared.clearCharacterEdge()
        }
    }

    /// 메뉴의 '잠시 숨기기'. 현재 화면에서 가장 가까운 외곽 엣지에 발바닥으로 접는다.
    /// 임시 숨김은 재실행 시 유지하지 않는다.
    func temporarilyTuck() {
        guard !isTucked, let screen = Self.bestScreen(for: frame) else { return }
        let centerY = frame.midY
        let visible = screen.visibleFrame
        let candidates: [(CharacterEdge, CGFloat)] = [
            (.left, abs(frame.minX - visible.minX)),
            (.right, abs(visible.maxX - frame.maxX)),
        ].filter { Self.isOuterEdge($0.0, of: screen, at: centerY) }
        let edge = candidates.min { $0.1 < $1.1 }?.0 ?? .right
        tuck(to: edge, on: screen, centerY: centerY, persist: false)
    }

    /// 발바닥 클릭 또는 메뉴의 '다시 보이기'. 엣지 바로 안쪽에 전체 캐릭터를 복원한다.
    func revealFromEdge() {
        guard let edge = tuckedEdge, let screen = Self.bestScreen(for: frame) else { return }
        let normalSize = Self.contentSize()
        let visible = screen.visibleFrame
        let x = edge == .left
            ? visible.minX + 8
            : visible.maxX - normalSize.width - 8
        let target = NSRect(
            x: x,
            y: frame.midY - normalSize.height / 2,
            width: normalSize.width,
            height: normalSize.height
        )
        reveal(to: Self.clamp(target, to: visible))
    }

    private func reveal(around pawFrame: NSRect) {
        let size = Self.contentSize()
        let target = NSRect(
            x: pawFrame.midX - size.width / 2,
            y: pawFrame.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
        let visible = Self.bestScreen(for: pawFrame)?.visibleFrame
        reveal(to: visible.map { Self.clamp(target, to: $0) } ?? target)
    }

    private func reveal(to target: NSRect) {
        tuckedEdge = nil
        characterView.setTuckedEdge(nil)
        setFrame(target, display: true, animate: false)
        Settings.shared.characterOrigin = target.origin
        Settings.shared.clearCharacterEdge()
        onTuckedChange?(false)
    }

    private func tuck(
        to edge: CharacterEdge,
        on screen: NSScreen,
        centerY: CGFloat,
        persist: Bool,
        notify: Bool = true
    ) {
        if !isTucked {
            let normal = Self.clamp(frame, to: screen.visibleFrame)
            Settings.shared.characterOrigin = normal.origin
        }

        let visible = screen.visibleFrame
        let size = Self.tuckedSize()
        let x = edge == .left
            ? visible.minX - Self.edgeOverlap
            : visible.maxX - size.width + Self.edgeOverlap
        let y = min(max(centerY - size.height / 2, visible.minY), visible.maxY - size.height)

        tuckedEdge = edge
        characterView.setTuckedEdge(edge)
        setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true, animate: false)

        if persist {
            Settings.shared.characterEdge = edge
            Settings.shared.characterEdgeCenterY = y + size.height / 2
        } else {
            Settings.shared.clearCharacterEdge()
        }
        if notify { onTuckedChange?(true) }
    }

    /// UserDefaults에 저장된 위치 복원. 화면 밖 좌표면 기본 위치로 보정.
    /// 저장 당시보다 창이 커졌을 수 있으므로 항상 화면 안으로 클램프한다.
    private func restorePosition() {
        let origin: NSPoint
        if let saved = Settings.shared.characterOrigin, isVisibleOnAnyScreen(origin: saved) {
            origin = saved
        } else {
            origin = defaultOrigin()
        }
        let normalRect = Self.clampToScreen(NSRect(origin: origin, size: Self.contentSize()))
        setFrame(normalRect, display: false)

        if let edge = Settings.shared.characterEdge,
           let screen = Self.bestScreen(for: normalRect) {
            tuck(
                to: edge,
                on: screen,
                centerY: Settings.shared.characterEdgeCenterY ?? normalRect.midY,
                persist: true,
                notify: false
            )
        }
    }

    private func isVisibleOnAnyScreen(origin: NSPoint) -> Bool {
        let rect = NSRect(origin: origin, size: frame.size)
        return NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
    }

    private func defaultOrigin() -> NSPoint {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else {
            return NSPoint(x: 100, y: 100)
        }
        let visible = screen.visibleFrame
        return NSPoint(x: visible.maxX - frame.width - 24, y: visible.minY + 24)
    }

    private static func clampToScreen(_ rect: NSRect) -> NSRect {
        let screen = bestScreen(for: rect)
        guard let visible = screen?.visibleFrame else { return rect }
        return clamp(rect, to: visible)
    }

    private static func clamp(_ rect: NSRect, to visible: NSRect) -> NSRect {
        var result = rect
        result.origin.x = min(max(result.origin.x, visible.minX), visible.maxX - result.width)
        result.origin.y = min(max(result.origin.y, visible.minY), visible.maxY - result.height)
        return result
    }

    /// 가장 많이 겹치는 화면을 우선하고, 완전히 밖이면 중심점과 가장 가까운 화면을 고른다.
    private static func bestScreen(for rect: NSRect) -> NSScreen? {
        let intersecting = NSScreen.screens
            .map { ($0, $0.visibleFrame.intersection(rect).width * $0.visibleFrame.intersection(rect).height) }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?.0
        if let intersecting { return intersecting }
        let center = NSPoint(x: rect.midX, y: rect.midY)
        return NSScreen.screens.min {
            Self.distanceSquared(from: center, to: $0.visibleFrame) <
            Self.distanceSquared(from: center, to: $1.visibleFrame)
        } ?? NSScreen.main
    }

    private static func distanceSquared(from point: NSPoint, to rect: NSRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return dx * dx + dy * dy
    }

    /// 모니터 사이의 내부 경계에는 접히지 않고 실제 데스크톱 외곽에서만 접힌다.
    private static func isOuterEdge(_ edge: CharacterEdge, of screen: NSScreen, at y: CGFloat) -> Bool {
        let visible = screen.visibleFrame
        return !NSScreen.screens.contains { other in
            guard other !== screen, other.visibleFrame.minY <= y, y <= other.visibleFrame.maxY else {
                return false
            }
            switch edge {
            case .left:
                return other.visibleFrame.minX < visible.minX && other.visibleFrame.maxX >= visible.minX - 2
            case .right:
                return other.visibleFrame.maxX > visible.maxX && other.visibleFrame.minX <= visible.maxX + 2
            }
        }
    }
}
