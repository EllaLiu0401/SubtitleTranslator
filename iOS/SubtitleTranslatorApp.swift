import SwiftUI
import Translation

@available(iOS 18.0, *)
@main
struct SubtitleTranslatorApp: App {
    var body: some Scene {
        WindowGroup {
            iOSContentView()
        }
    }
}

@available(iOS 18.0, *)
struct iOSContentView: View {
    @StateObject private var viewModel = SubtitleViewModel()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundColor.ignoresSafeArea()

                VStack(spacing: 0) {
                    topBar
                    errorView.padding(.horizontal, 16)

                    if viewModel.isListening {
                        if viewModel.chineseText.isEmpty && viewModel.englishText.isEmpty {
                            Spacer()
                            SubtitleSkeleton(theme: viewModel.theme)
                                .padding(.horizontal, 16)
                            Spacer()
                        } else {
                            LyricsSubtitleView(
                                lines: viewModel.subtitleHistory,
                                currentChinese: viewModel.chineseText,
                                currentEnglish: viewModel.englishText,
                                theme: viewModel.theme,
                                fontSize: subtitleFontSize(for: geo.size)
                            )
                        }
                    }

                    if !viewModel.isListening && viewModel.permissionGranted {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: viewModel.theme == .cinema ? "film" : "waveform.circle")
                                .font(.system(size: 72))
                                .foregroundStyle(viewModel.theme == .cinema
                                                 ? CinemaTheme.dimText : MacaronTheme.softPink)
                            Text("点击下方按钮开始实时字幕")
                                .foregroundStyle(viewModel.theme == .cinema
                                                 ? CinemaTheme.dimText : MacaronTheme.mutedText)
                                .font(.system(size: 17, design: .rounded))
                        }
                        Spacer()
                    }

                    if !viewModel.isListening {
                        ControlBar(isListening: false, theme: viewModel.theme) {
                            viewModel.startListening()
                            disableScreenSleep()
                        }
                        .padding(.bottom, 40)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: viewModel.isListening)
            }
        }
        .translationTask(viewModel.translationManager.configuration) { session in
            viewModel.translationManager.setSession(session)
        }
        .task {
            await viewModel.requestPermissions()
        }
        .onDisappear {
            viewModel.stopListening()
            enableScreenSleep()
        }
        .animation(.easeInOut(duration: 0.35), value: viewModel.theme)
    }

    private var backgroundColor: Color {
        viewModel.theme == .cinema ? CinemaTheme.background : MacaronTheme.background
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "captions.bubble.fill")
                .font(.system(size: 20))
                .foregroundStyle(viewModel.theme == .cinema ? CinemaTheme.barIcon : MacaronTheme.accent)
            Text("实时字幕")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(viewModel.theme == .cinema ? .white.opacity(0.8) : MacaronTheme.primaryText)
            Spacer()
            if viewModel.isListening {
                WaveformIndicator(
                    isAnimating: true,
                    color: viewModel.theme == .cinema ? .white.opacity(0.4) : MacaronTheme.accent
                )
                Button(action: {
                    viewModel.stopListening()
                    enableScreenSleep()
                }) {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(viewModel.theme == .cinema ? .white.opacity(0.5) : MacaronTheme.accent)
                }
                .buttonStyle(.plain)
            }
            ThemeToggle(theme: $viewModel.theme)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var errorView: some View {
        if let error = viewModel.errorMessage {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(viewModel.theme == .cinema ? .white.opacity(0.5) : MacaronTheme.accent)
                Text(error)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(viewModel.theme == .cinema ? .white.opacity(0.7) : MacaronTheme.primaryText)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(viewModel.theme == .cinema
                      ? Color.white.opacity(0.08)
                      : MacaronTheme.peach.opacity(0.5)))
        }
    }

    private func subtitleFontSize(for size: CGSize) -> CGFloat {
        size.width > size.height ? 30 : 24
    }

    private func disableScreenSleep() {
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func enableScreenSleep() {
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
