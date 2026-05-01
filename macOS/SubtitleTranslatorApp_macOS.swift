import SwiftUI
import Translation

@available(macOS 15.0, *)
@main
struct SubtitleTranslatorApp: App {
    @StateObject private var viewModel = SubtitleViewModel()

    var body: some Scene {
        Window("实时字幕翻译", id: "main") {
            macOSContentView(viewModel: viewModel)
                .frame(minWidth: 600, minHeight: 340)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 720, height: 440)

        MenuBarExtra("字幕翻译", systemImage: "captions.bubble.fill") {
            MenuBarView(viewModel: viewModel)
        }
    }
}

@available(macOS 15.0, *)
struct macOSContentView: View {
    @ObservedObject var viewModel: SubtitleViewModel

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                errorBanner.padding(.horizontal, 20)

                if viewModel.isListening {
                    if viewModel.chineseText.isEmpty && viewModel.englishText.isEmpty {
                        Spacer()
                        SubtitleSkeleton(theme: viewModel.theme)
                            .padding(.horizontal, 20)
                        Spacer()
                    } else {
                        LyricsSubtitleView(
                            lines: viewModel.subtitleHistory,
                            currentChinese: viewModel.chineseText,
                            currentEnglish: viewModel.englishText,
                            theme: viewModel.theme,
                            fontSize: 28,
                            cinemaBrightness: viewModel.cinemaBrightness
                        )
                    }
                } else if viewModel.permissionGranted {
                    Spacer()
                    idlePlaceholder
                    Spacer()
                }

                Spacer(minLength: 0)

                if viewModel.theme == .cinema {
                    CinemaDimmerSlider(brightness: $viewModel.cinemaBrightness)
                        .padding(.bottom, 8)
                }

                if !viewModel.isListening {
                    ControlBar(isListening: viewModel.isListening, theme: viewModel.theme) {
                        viewModel.startListening()
                    }
                    .padding(.bottom, 20)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: viewModel.isListening)
        }
        .translationTask(viewModel.translationManager.configuration) { session in
            viewModel.translationManager.setSession(session)
        }
        .task {
            await viewModel.requestPermissions()
        }
        .onDisappear {
            viewModel.stopListening()
        }
        .animation(.easeInOut(duration: 0.35), value: viewModel.theme)
    }

    private var backgroundColor: Color {
        viewModel.theme == .cinema ? CinemaTheme.background : MacaronTheme.background
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "captions.bubble.fill")
                .font(.system(size: 18))
                .foregroundStyle(viewModel.theme == .cinema ? CinemaTheme.barIcon : MacaronTheme.accent)
            Text("实时字幕翻译")
                .font(SubtitleFont.chinese(size: 18, weight: .bold))
                .foregroundStyle(viewModel.theme == .cinema
                                 ? Color(hex: "CA8A04").opacity(0.8)
                                 : MacaronTheme.primaryText)
            Spacer()
            if viewModel.isListening {
                WaveformIndicator(
                    isAnimating: true,
                    color: viewModel.theme == .cinema
                        ? Color(hex: "CA8A04").opacity(0.4)
                        : MacaronTheme.accent
                )
                Button(action: { viewModel.stopListening() }) {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(viewModel.theme == .cinema
                                         ? Color(hex: "CA8A04").opacity(0.5)
                                         : MacaronTheme.accent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("停止听写")
            }
            ThemeToggle(theme: $viewModel.theme)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let error = viewModel.errorMessage {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(viewModel.theme == .cinema
                                     ? Color(hex: "CA8A04").opacity(0.5)
                                     : MacaronTheme.accent)
                Text(error)
                    .font(SubtitleFont.chinese(size: 13))
                    .foregroundStyle(viewModel.theme == .cinema
                                     ? Color(hex: "E8C87A").opacity(0.7)
                                     : MacaronTheme.primaryText)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(viewModel.theme == .cinema
                          ? Color(hex: "CA8A04").opacity(0.08)
                          : MacaronTheme.peach.opacity(0.5))
            )
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    private var idlePlaceholder: some View {
        VStack(spacing: 14) {
            Image(systemName: viewModel.theme == .cinema ? "film" : "waveform.circle")
                .font(.system(size: 48))
                .foregroundStyle(viewModel.theme == .cinema ? CinemaTheme.dimText : MacaronTheme.softPink)
            Text(viewModel.theme == .cinema ? "电影院模式 · 点击开始" : "点击开始，或使用菜单栏图标控制")
                .foregroundStyle(viewModel.theme == .cinema ? CinemaTheme.dimText : MacaronTheme.mutedText)
                .font(SubtitleFont.chinese(size: 15))
        }
    }
}

// MARK: - Menu Bar

@available(macOS 15.0, *)
struct MenuBarView: View {
    @ObservedObject var viewModel: SubtitleViewModel

    var body: some View {
        Group {
            if viewModel.isListening {
                Text("正在听写...").font(.headline)
                if !viewModel.chineseText.isEmpty {
                    Divider()
                    Text(viewModel.chineseText).lineLimit(3)
                    Text(viewModel.englishText)
                        .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                Divider()
                Button("停止") { viewModel.stopListening() }
            } else {
                Button("开始听写") { viewModel.startListening() }
            }
            Divider()
            Picker("主题", selection: $viewModel.theme) {
                ForEach(AppTheme.allCases, id: \.self) { t in
                    Text(t.rawValue).tag(t)
                }
            }
            Divider()
            Button("退出") {
                viewModel.stopListening()
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
