import AppKit

/// 생성형 모델로 만든 상태 프레임 식별자 (64×64).
enum SpriteFrame: String, CaseIterable {
    case idle1
    case idle2
    case working1
    case working2
    case working3
    case resting1
    case resting2
    case paused1
    case paused2
    case cheer1
    case cheer2

    var resourceName: String { "momo-\(rawValue)" }
}

enum Sprites {
    static let gridSize = 64

    /// PNG를 시작 시 한 번만 읽어 CGImage로 캐시한다.
    static let images: [SpriteFrame: CGImage] = {
        Dictionary(uniqueKeysWithValues: SpriteFrame.allCases.map { frame in
            (frame, loadImage(named: frame.resourceName))
        })
    }()

    static func image(for frame: SpriteFrame) -> CGImage {
        guard let image = images[frame] else {
            fatalError("스프라이트 프레임 없음: \(frame.rawValue)")
        }
        return image
    }

    private static func loadImage(named name: String) -> CGImage {
        let url = Bundle.main.url(forResource: name, withExtension: "png")
            ?? Bundle.module.url(forResource: name, withExtension: "png")
        guard let url,
              let source = NSImage(contentsOf: url),
              let image = source.cgImage(forProposedRect: nil, context: nil, hints: [
                .interpolation: NSImageInterpolation.none,
              ]) else {
            fatalError("스프라이트 리소스를 읽을 수 없음: \(name).png")
        }
        precondition(image.width == gridSize && image.height == gridSize,
                     "\(name).png 크기 \(image.width)x\(image.height) != \(gridSize)x\(gridSize)")
        return image
    }
}
