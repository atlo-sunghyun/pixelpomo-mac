import AppKit

/// UserDefaults 래퍼 — 작업/휴식 분, 캐릭터 창 위치 저장.
final class Settings {
    static let shared = Settings()

    static let defaultWorkMinutes = 25
    static let defaultRestMinutes = 5
    /// 캐릭터 크기 = 64px 스프라이트 × 정수 스케일 (픽셀 선명도 유지).
    static let allowedScales = [1, 2, 3, 4]
    /// 첫 실행 기본은 "보통"(128pt) — 개별 크기는 메뉴에서 바꾸는 즉시 저장된다.
    static let defaultScale = 2

    private let defaults = UserDefaults.standard

    private enum Key {
        static let workMinutes = "workMinutes"
        static let restMinutes = "restMinutes"
        static let windowX = "characterWindowX"
        static let windowY = "characterWindowY"
        // 32px 시절 저장값(2/4/6/8)과 의미가 달라져 새 키를 사용한다.
        static let characterScale = "characterScale64"
        static let characterEdge = "characterEdge"
        static let characterEdgeCenterY = "characterEdgeCenterY"
    }

    private init() {}

    /// 작업 세션 길이(분). 기본 25분.
    var workMinutes: Int {
        get {
            let value = defaults.integer(forKey: Key.workMinutes)
            return value > 0 ? value : Self.defaultWorkMinutes
        }
        set { defaults.set(newValue, forKey: Key.workMinutes) }
    }

    /// 휴식 세션 길이(분). 기본 5분.
    var restMinutes: Int {
        get {
            let value = defaults.integer(forKey: Key.restMinutes)
            return value > 0 ? value : Self.defaultRestMinutes
        }
        set { defaults.set(newValue, forKey: Key.restMinutes) }
    }

    /// 캐릭터 스케일 (64px × N). 기본 2 (128pt, "보통").
    var characterScale: Int {
        get {
            let value = defaults.integer(forKey: Key.characterScale)
            return Self.allowedScales.contains(value) ? value : Self.defaultScale
        }
        set { defaults.set(newValue, forKey: Key.characterScale) }
    }

    /// 캐릭터 창 좌하단 원점 (화면 좌표). 저장된 적 없으면 nil.
    var characterOrigin: NSPoint? {
        get {
            guard defaults.object(forKey: Key.windowX) != nil,
                  defaults.object(forKey: Key.windowY) != nil else { return nil }
            return NSPoint(x: defaults.double(forKey: Key.windowX),
                           y: defaults.double(forKey: Key.windowY))
        }
        set {
            guard let origin = newValue else {
                defaults.removeObject(forKey: Key.windowX)
                defaults.removeObject(forKey: Key.windowY)
                return
            }
            defaults.set(Double(origin.x), forKey: Key.windowX)
            defaults.set(Double(origin.y), forKey: Key.windowY)
        }
    }

    /// 사용자가 드래그해 고정한 화면 엣지. 메뉴의 임시 숨김은 재실행 시 복원하지 않는다.
    var characterEdge: CharacterEdge? {
        get {
            guard let rawValue = defaults.string(forKey: Key.characterEdge) else { return nil }
            return CharacterEdge(rawValue: rawValue)
        }
        set {
            if let newValue {
                defaults.set(newValue.rawValue, forKey: Key.characterEdge)
            } else {
                defaults.removeObject(forKey: Key.characterEdge)
            }
        }
    }

    /// 엣지 발바닥의 세로 중심 화면 좌표.
    var characterEdgeCenterY: CGFloat? {
        get {
            guard defaults.object(forKey: Key.characterEdgeCenterY) != nil else { return nil }
            return CGFloat(defaults.double(forKey: Key.characterEdgeCenterY))
        }
        set {
            if let newValue {
                defaults.set(Double(newValue), forKey: Key.characterEdgeCenterY)
            } else {
                defaults.removeObject(forKey: Key.characterEdgeCenterY)
            }
        }
    }

    func clearCharacterEdge() {
        characterEdge = nil
        characterEdgeCenterY = nil
    }
}
