import SwiftUI

// MARK: - Theme Mode

@available(iOS 18.0, macOS 15.0, *)
enum AppTheme: String, CaseIterable {
    case macaron = "粉色模式"
    case cinema = "电影院模式"
}

// MARK: - Macaron Pink Theme Colors

@available(iOS 18.0, macOS 15.0, *)
enum MacaronTheme {
    static let background = Color(hex: "fff6f4")
    static let cardBackground = Color(hex: "fce8e4")
    static let primaryText = Color(hex: "5d2a42")
    static let accent = Color(hex: "fb6376")
    static let softPink = Color(hex: "ff99c8")
    static let peach = Color(hex: "fbd0c7")
    static let purple = Color(hex: "9b5bd2")
    static let lightText = Color(hex: "8c5670")
    static let mutedText = Color(hex: "b88ca5")
}

// MARK: - Cinema Dark Theme Colors
// Warm amber/gold palette — reduces perceived brightness vs pure white,
// preserves dark-adaptation in theater environments (same principle as
// astronomy apps / car night dashboards). OLED pure-black background
// means pixels are physically off → zero light bleed.

@available(iOS 18.0, macOS 15.0, *)
enum CinemaTheme {
    static let background = Color(hex: "000000")
    static let currentChinese = Color(hex: "E8C87A")
    static let currentEnglish = Color(hex: "C9A96E").opacity(0.65)
    static let fadedChinese = Color(hex: "8B7355").opacity(0.35)
    static let fadedEnglish = Color(hex: "8B7355").opacity(0.2)
    static let accent = Color(hex: "CA8A04").opacity(0.6)
    static let dimText = Color(hex: "8B7355").opacity(0.3)
    static let barIcon = Color(hex: "CA8A04").opacity(0.4)
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}

// MARK: - Subtitle Fonts
// English: Cormorant — cinematic serif with editorial elegance.
// Chinese: LXGW WenKai (霞鹜文楷) — calligraphic, artistic, highly readable.
// Falls back to system serif if custom fonts aren't bundled.

@available(iOS 18.0, macOS 15.0, *)
enum SubtitleFont {
    static func chinese(size: CGFloat, weight: FontWeight = .regular) -> Font {
        switch weight {
        case .bold, .medium:
            return .custom("LXGWWenKai-Medium", size: size)
        default:
            return .custom("LXGWWenKai-Regular", size: size)
        }
    }

    static func english(size: CGFloat, weight: FontWeight = .regular) -> Font {
        switch weight {
        case .bold:
            return .custom("Cormorant-Bold", size: size)
        case .medium:
            return .custom("Cormorant-Medium", size: size)
        default:
            return .custom("Cormorant-Regular", size: size)
        }
    }

    enum FontWeight {
        case regular, medium, bold
    }
}

// MARK: - Subtitle Line Model

@available(iOS 18.0, macOS 15.0, *)
struct SubtitleLine: Identifiable, Equatable {
    let id = UUID()
    let chinese: String
    let english: String
    let timestamp: Date
}

// MARK: - Waveform Indicator

@available(iOS 18.0, macOS 15.0, *)
struct WaveformIndicator: View {
    let isAnimating: Bool
    var color: Color = MacaronTheme.accent

    private let barCount = 5
    @State private var phases: [Bool] = Array(repeating: false, count: 5)

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<barCount, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
                    .frame(width: 3, height: phases[i] ? 20 : 6)
                    .animation(
                        isAnimating
                            ? .easeInOut(duration: 0.4 + Double(i) * 0.1)
                              .repeatForever(autoreverses: true)
                            : .easeOut(duration: 0.2),
                        value: phases[i]
                    )
            }
        }
        .frame(height: 24)
        .onChange(of: isAnimating) { _, active in
            updatePhases(active: active)
        }
        .onAppear {
            if isAnimating { updatePhases(active: true) }
        }
    }

    private func updatePhases(active: Bool) {
        for i in 0..<barCount {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.08) {
                phases[i] = active
            }
        }
    }
}

// MARK: - Lyrics-Style Scrolling Subtitle View (shared by both themes)

@available(iOS 18.0, macOS 15.0, *)
struct LyricsSubtitleView: View {
    let lines: [SubtitleLine]
    let currentChinese: String
    let currentEnglish: String
    let theme: AppTheme
    var fontSize: CGFloat = 30
    var cinemaBrightness: Double = 1.0

    private var isLandscape: Bool { fontSize > 30 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: fontSize * 0.6) {
                    Spacer(minLength: 80)

                    ForEach(lines) { line in
                        VStack(spacing: 4) {
                            Text(line.english)
                                .font(SubtitleFont.english(size: fontSize * 0.35))
                                .foregroundStyle(fadedEnglishColor)
                                .multilineTextAlignment(.center)
                            Text(line.chinese)
                                .font(SubtitleFont.chinese(size: fontSize * 0.55, weight: .regular))
                                .foregroundStyle(fadedChineseColor)
                                .multilineTextAlignment(.center)
                        }
                        .id(line.id)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    VStack(spacing: 8) {
                        if !currentEnglish.isEmpty {
                            Text(currentEnglish)
                                .font(SubtitleFont.english(size: fontSize * 0.5, weight: .medium))
                                .foregroundStyle(currentEnglishColor)
                                .multilineTextAlignment(.center)
                        }
                        if !currentChinese.isEmpty {
                            Text(currentChinese)
                                .font(SubtitleFont.chinese(size: fontSize, weight: .bold))
                                .foregroundStyle(currentChineseColor)
                                .multilineTextAlignment(.center)
                                .shadow(color: currentGlow, radius: 8, x: 0, y: 0)
                        }
                    }
                    .id("current")
                    .padding(.vertical, 8)

                    Spacer(minLength: 80)
                }
                .frame(maxWidth: isLandscape ? 600 : .infinity)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, isLandscape ? 32 : 24)
            }
            .onChange(of: currentChinese) { _, _ in
                withAnimation(.easeOut(duration: 0.4)) {
                    proxy.scrollTo("current", anchor: .center)
                }
            }
            .onChange(of: lines.count) { _, _ in
                withAnimation(.easeOut(duration: 0.4)) {
                    proxy.scrollTo("current", anchor: .center)
                }
            }
        }
        .mask(
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: 60)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 60)
            }
        )
    }

    // MARK: - Theme-dependent colors

    private var dim: Double { theme == .cinema ? cinemaBrightness : 1.0 }

    private var currentChineseColor: Color {
        theme == .cinema ? CinemaTheme.currentChinese.opacity(dim) : MacaronTheme.primaryText
    }

    private var currentEnglishColor: Color {
        theme == .cinema ? CinemaTheme.currentEnglish.opacity(dim) : MacaronTheme.lightText
    }

    private var fadedChineseColor: Color {
        theme == .cinema ? CinemaTheme.fadedChinese.opacity(dim) : MacaronTheme.mutedText.opacity(0.7)
    }

    private var fadedEnglishColor: Color {
        theme == .cinema ? CinemaTheme.fadedEnglish.opacity(dim) : MacaronTheme.mutedText.opacity(0.4)
    }

    private var currentGlow: Color {
        theme == .cinema ? Color(hex: "E8C87A").opacity(0.15 * dim) : MacaronTheme.accent.opacity(0.2)
    }
}


// MARK: - Skeleton (pink mode)

@available(iOS 18.0, macOS 15.0, *)
struct SubtitleSkeleton: View {
    let theme: AppTheme
    @State private var shimmer = false

    var body: some View {
        let fillColor = theme == .macaron
            ? MacaronTheme.peach
            : Color(hex: "CA8A04")

        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .fill(fillColor.opacity(shimmer ? 0.5 : 0.15))
                .frame(height: 24)
                .frame(maxWidth: 280)
            RoundedRectangle(cornerRadius: 4)
                .fill(fillColor.opacity(shimmer ? 0.3 : 0.08))
                .frame(height: 16)
                .frame(maxWidth: 200)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }
}

// MARK: - Theme Toggle Button

@available(iOS 18.0, macOS 15.0, *)
struct ThemeToggle: View {
    @Binding var theme: AppTheme

    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.35)) {
                theme = theme == .macaron ? .cinema : .macaron
            }
        }) {
            Image(systemName: theme == .macaron ? "moon.fill" : "sparkles")
                .font(.system(size: 16))
                .foregroundStyle(theme == .macaron ? MacaronTheme.purple : Color(hex: "CA8A04").opacity(0.5))
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(theme == .macaron
                              ? MacaronTheme.peach.opacity(0.6)
                              : Color(hex: "CA8A04").opacity(0.08))
                )
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme == .macaron ? "切换到电影院模式" : "切换到粉色模式")
    }
}

// MARK: - Control Bar

@available(iOS 18.0, macOS 15.0, *)
struct ControlBar: View {
    let isListening: Bool
    let theme: AppTheme
    let onToggle: () -> Void

    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.25)) {
                onToggle()
            }
        }) {
            HStack(spacing: 8) {
                Image(systemName: isListening ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.system(size: 24))
                    .contentTransition(.symbolEffect(.replace))
                Text(isListening ? "停止" : "开始听写")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
            }
            .foregroundStyle(buttonForeground)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(buttonBackground)
                    .shadow(color: buttonShadow, radius: 8, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isListening ? "停止听写" : "开始听写")
    }

    private var buttonForeground: Color {
        if theme == .cinema {
            return isListening
                ? Color(hex: "CA8A04").opacity(0.7)
                : Color(hex: "E8C87A")
        }
        return isListening ? MacaronTheme.accent : .white
    }

    private var buttonBackground: Color {
        if theme == .cinema {
            return isListening
                ? Color(hex: "CA8A04").opacity(0.1)
                : Color(hex: "CA8A04").opacity(0.15)
        }
        return isListening ? MacaronTheme.peach : MacaronTheme.accent
    }

    private var buttonShadow: Color {
        if theme == .cinema {
            return .clear
        }
        return (isListening ? MacaronTheme.peach : MacaronTheme.accent).opacity(0.4)
    }
}

// MARK: - Cinema Brightness Slider

@available(iOS 18.0, macOS 15.0, *)
struct CinemaDimmerSlider: View {
    @Binding var brightness: Double

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "moon.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: "CA8A04").opacity(0.4))
            Slider(value: $brightness, in: 0.15...1.0)
                .tint(Color(hex: "CA8A04").opacity(0.5))
                .frame(maxWidth: 140)
            Image(systemName: "sun.max.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: "CA8A04").opacity(0.6))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            Capsule().fill(Color.white.opacity(0.05))
        )
        .accessibilityLabel("字幕亮度")
    }
}
