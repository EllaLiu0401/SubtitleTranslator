import SwiftUI

/// Displays bilingual subtitles: Chinese (primary, large) and English (secondary, smaller).
@available(iOS 18.0, macOS 15.0, *)
struct SubtitleView: View {
    let chineseText: String
    let englishText: String
    var fontSize: CGFloat = 28

    var body: some View {
        VStack(spacing: 8) {
            if !chineseText.isEmpty {
                Text(chineseText)
                    .font(.system(size: fontSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .shadow(color: .black.opacity(0.8), radius: 4, x: 0, y: 2)
                    .animation(.easeOut(duration: 0.15), value: chineseText)
            }

            if !englishText.isEmpty {
                Text(englishText)
                    .font(.system(size: fontSize * 0.65, weight: .regular))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.6), radius: 3, x: 0, y: 1)
                    .animation(.easeOut(duration: 0.15), value: englishText)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.black.opacity(0.75))
        )
    }
}

/// Control bar with Start/Stop button and status indicator.
@available(iOS 18.0, macOS 15.0, *)
struct ControlBar: View {
    let isListening: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 8) {
                Image(systemName: isListening ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.system(size: 24))
                Text(isListening ? "停止" : "开始听写")
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundStyle(isListening ? .red : .white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isListening ? .red.opacity(0.2) : .blue.opacity(0.8))
            )
        }
        .buttonStyle(.plain)
    }
}
