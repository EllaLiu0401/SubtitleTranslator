import SwiftUI
import Translation

@available(macOS 15.0, *)
@main
struct SubtitleTranslatorApp: App {
    @StateObject private var viewModel = SubtitleViewModel()

    var body: some Scene {
        Window("实时字幕翻译", id: "main") {
            macOSContentView(viewModel: viewModel)
                .frame(minWidth: 600, minHeight: 200)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 700, height: 250)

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
            Color.black.ignoresSafeArea()

            VStack(spacing: 12) {
                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.system(size: 14))
                }

                if viewModel.isListening {
                    SubtitleView(
                        chineseText: viewModel.chineseText,
                        englishText: viewModel.englishText,
                        fontSize: 30
                    )
                } else if viewModel.permissionGranted {
                    VStack(spacing: 12) {
                        Image(systemName: "captions.bubble")
                            .font(.system(size: 48))
                            .foregroundStyle(.white.opacity(0.3))
                        Text("点击开始，或使用菜单栏图标控制")
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                ControlBar(isListening: viewModel.isListening) {
                    if viewModel.isListening {
                        viewModel.stopListening()
                    } else {
                        viewModel.startListening()
                    }
                }
                .padding(.top, 8)
            }
            .padding(20)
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
    }
}

@available(macOS 15.0, *)
struct MenuBarView: View {
    @ObservedObject var viewModel: SubtitleViewModel

    var body: some View {
        Group {
            if viewModel.isListening {
                Text("正在听写...")
                    .font(.headline)
                if !viewModel.chineseText.isEmpty {
                    Divider()
                    Text(viewModel.chineseText)
                        .lineLimit(3)
                    Text(viewModel.englishText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Divider()
                Button("停止") { viewModel.stopListening() }
            } else {
                Button("开始听写") { viewModel.startListening() }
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
