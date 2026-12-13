import AppKit
import UserNotifications

/// 세션 종료 알림 (UNUserNotificationCenter + 사운드).
/// 번들 없이 실행되면(Bundle.main.bundleIdentifier == nil) UN API가 크래시하므로
/// 반드시 가드하고 NSSound.beep()으로 폴백한다.
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private let canUseNotificationCenter = Bundle.main.bundleIdentifier != nil

    /// 앱 시작 시 1회 호출. 권한은 시스템이 최초 1회만 실제로 묻는다.
    func setUp() {
        guard canUseNotificationCenter else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func notifySessionEnd(finished: Phase, next: Phase) {
        guard canUseNotificationCenter else {
            NSSound.beep() // swift run 등 번들 없는 실행 폴백
            return
        }
        let content = UNMutableNotificationContent()
        switch finished {
        case .work:
            content.title = "작업 세션 완료"
            content.body = "수고했어요! 모모랑 잠깐 쉬어 가요."
        case .rest:
            content.title = "휴식 끝"
            content.body = "다시 집중할 시간이에요. 모모가 함께해요."
        }
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    /// 앱이 활성 상태여도 배너 + 사운드를 그대로 표시.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
