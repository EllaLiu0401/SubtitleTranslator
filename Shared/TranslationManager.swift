import Foundation
import SwiftUI
import Translation

/// Manages translation state. The actual TranslationSession is provided by SwiftUI's
/// `.translationTask` modifier, since direct creation requires macOS 26+.
@available(iOS 18.0, macOS 15.0, *)
@MainActor
final class TranslationManager: ObservableObject {
    @Published var configuration: TranslationSession.Configuration

    private var session: TranslationSession?

    init(
        source: Locale.Language = .init(identifier: "en"),
        target: Locale.Language = .init(identifier: "zh-Hans")
    ) {
        self.configuration = .init(source: source, target: target)
    }

    /// Called by `.translationTask` when the session becomes available.
    func setSession(_ session: TranslationSession) {
        self.session = session
    }

    /// Translate a single string. Returns the translated text.
    func translate(_ text: String) async throws -> String {
        guard let session else {
            throw TranslationError.sessionNotReady
        }
        let response = try await session.translate(text)
        return response.targetText
    }

    /// Trigger a new session by bumping the config version.
    func refresh() {
        configuration.invalidate()
    }

    enum TranslationError: Error, LocalizedError {
        case sessionNotReady
        var errorDescription: String? { "翻译会话未就绪，请稍候..." }
    }
}
