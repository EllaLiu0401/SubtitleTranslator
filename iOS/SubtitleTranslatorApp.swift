import SwiftUI
import Translation

@available(iOS 18.0, *)
@main
struct SubtitleTranslatorApp: App {
    var body: some Scene {
        WindowGroup {
            iOSContentView()
                .preferredColorScheme(.dark)
        }
    }
}

@available(iOS 18.0, *)
struct iOSContentView: View {
    @StateObject private var viewModel = SubtitleViewModel()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                VStack {
                    Spacer()

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.system(size: 16))
                            .padding()
                            .multilineTextAlignment(.center)
                    }

                    if viewModel.isListening {
                        SubtitleView(
                            chineseText: viewModel.chineseText,
                            englishText: viewModel.englishText,
                            fontSize: subtitleFontSize(for: geo.size)
                        )
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                    }

                    if !viewModel.isListening && viewModel.permissionGranted {
                        VStack(spacing: 16) {
                            Image(systemName: "captions.bubble")
                                .font(.system(size: 64))
                                .foregroundStyle(.white.opacity(0.3))
                            Text("点击下方按钮开始实时字幕")
                                .foregroundStyle(.white.opacity(0.5))
                                .font(.system(size: 18))
                        }
                    }

                    Spacer()

                    ControlBar(isListening: viewModel.isListening) {
                        if viewModel.isListening {
                            viewModel.stopListening()
                            enableScreenSleep()
                        } else {
                            viewModel.startListening()
                            disableScreenSleep()
                        }
                    }
                    .padding(.bottom, 40)
                }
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
        .statusBarHidden(viewModel.isListening)
    }

    private func subtitleFontSize(for size: CGSize) -> CGFloat {
        size.width > size.height ? 32 : 26
    }

    private func disableScreenSleep() {
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func enableScreenSleep() {
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
