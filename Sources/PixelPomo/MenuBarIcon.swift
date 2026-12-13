import AppKit

/// 메뉴 막대 아이콘 — gpt-image-2로 생성한 앉은 고양이 실루엣(S자 꼬리) 템플릿.
/// 원본: output/imagegen 생성물 → Resources/menu-cat-template(@2x).png (검정 + 알파).
/// 타이머 상태는 옆의 시간과 메뉴 텍스트로 전달하고 아이콘에 장식을 겹치지 않는다.
enum MenuBarIcon {
    private static let baseImage: NSImage = {
        let image = NSImage(size: NSSize(width: 16, height: 16))
        for name in ["menu-cat-template", "menu-cat-template@2x"] {
            // 패키징 앱은 Contents/Resources의 직접 복사본을 우선 사용하고,
            // swift run / 디버그 빌드에서는 SwiftPM 리소스 번들을 사용한다.
            let url = Bundle.main.url(forResource: name, withExtension: "png")
                ?? Bundle.module.url(forResource: name, withExtension: "png")
            if let url, let rep = NSImageRep(contentsOf: url) {
                rep.size = NSSize(width: 16, height: 16) // @2x도 같은 포인트 크기로 등록
                image.addRepresentation(rep)
            }
        }
        // 템플릿 이미지라 메뉴 막대의 다크/라이트 모드 색을 자동으로 따른다.
        image.isTemplate = true
        return image
    }()

    static func image(for state: EngineState) -> NSImage {
        let image = baseImage
        image.accessibilityDescription = accessibilityDescription(for: state)
        return image
    }

    private static func accessibilityDescription(for state: EngineState) -> String {
        switch state {
        case .idle:
            return "모모 대기 중"
        case .running(.work):
            return "모모 작업 중"
        case .running(.rest):
            return "모모 휴식 중"
        case .paused:
            return "모모 일시정지"
        }
    }
}
