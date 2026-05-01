import AVFoundation
import Combine
import Foundation
import Speech
import SwiftUI
import Translation

@available(iOS 18.0, macOS 15.0, *)
@MainActor
final class SubtitleViewModel: ObservableObject {
    @Published var englishText: String = ""
    @Published var chineseText: String = ""
    @Published var isListening: Bool = false
    @Published var errorMessage: String?
    @Published var permissionGranted: Bool = false
    @Published var theme: AppTheme = .cinema

    /// 0.0 – 1.0 multiplier applied to cinema-mode text opacity (1.0 = full brightness).
    @Published var cinemaBrightness: Double = 1.0

    /// History of completed subtitle lines (for cinema lyrics mode).
    @Published var subtitleHistory: [SubtitleLine] = []

    let translationManager = TranslationManager()

    private let audioManager = AudioCaptureManager()
    private let speechRecognizer = SpeechRecognizer()

    private var translationTask: Task<Void, Never>?
    private var lastTranslatedText: String = ""
    private var debounceWorkItem: DispatchWorkItem?

    private var lastFinalChinese: String = ""
    private var lastFinalEnglish: String = ""

    private let maxHistoryLines = 30

    func requestPermissions() async {
        let speechStatus = await SpeechRecognizer.requestAuthorization()
        guard speechStatus == .authorized else {
            errorMessage = "需要语音识别权限才能使用。请在设置中开启。"
            return
        }

        #if os(iOS)
        let audioGranted = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard audioGranted else {
            errorMessage = "需要麦克风权限才能使用。请在设置中开启。"
            return
        }
        #endif

        permissionGranted = true
    }

    func startListening() {
        guard !isListening else { return }
        errorMessage = nil
        englishText = ""
        chineseText = ""
        lastTranslatedText = ""
        lastFinalChinese = ""
        lastFinalEnglish = ""

        speechRecognizer.onResult = { [weak self] text, isFinal in
            Task { @MainActor in
                self?.handleRecognitionResult(text: text, isFinal: isFinal)
            }
        }
        speechRecognizer.onError = { [weak self] error in
            Task { @MainActor in
                self?.handleRecognitionError(error)
            }
        }

        audioManager.onBuffer = { [weak self] buffer in
            self?.speechRecognizer.appendBuffer(buffer)
        }

        speechRecognizer.startStreaming()

        do {
            try audioManager.start()
            isListening = true
        } catch {
            errorMessage = "无法启动麦克风: \(error.localizedDescription)"
        }
    }

    func stopListening() {
        audioManager.stop()
        speechRecognizer.stopStreaming()
        debounceWorkItem?.cancel()
        debounceWorkItem = nil
        translationTask?.cancel()
        isListening = false
    }

    func clearHistory() {
        subtitleHistory.removeAll()
    }

    private func archiveCurrentLine() {
        let cn = lastFinalChinese.isEmpty ? chineseText : lastFinalChinese
        let en = lastFinalEnglish.isEmpty ? englishText : lastFinalEnglish
        guard !cn.isEmpty || !en.isEmpty else { return }

        let line = SubtitleLine(chinese: cn, english: en, timestamp: Date())
        withAnimation(.easeOut(duration: 0.3)) {
            subtitleHistory.append(line)
            if subtitleHistory.count > maxHistoryLines {
                subtitleHistory.removeFirst()
            }
        }
    }

    private func restartRecognition() {
        archiveCurrentLine()
        speechRecognizer.stopStreaming()
        englishText = ""
        chineseText = ""
        lastTranslatedText = ""
        lastFinalChinese = ""
        lastFinalEnglish = ""
        speechRecognizer.startStreaming()
    }

    private func handleRecognitionResult(text: String, isFinal: Bool) {
        englishText = text
        scheduleTranslation(for: text)

        if isFinal {
            lastFinalEnglish = text
            restartRecognition()
        }
    }

    private func handleRecognitionError(_ error: Error) {
        let nsError = error as NSError
        if nsError.domain == "kAFAssistantErrorDomain" &&
            (nsError.code == 216 || nsError.code == 1110) {
            restartRecognition()
            return
        }
        errorMessage = "识别错误: \(error.localizedDescription)"
    }

    private func scheduleTranslation(for text: String) {
        debounceWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                await self?.performTranslation(text)
            }
        }
        debounceWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: workItem)
    }

    private func performTranslation(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != lastTranslatedText else { return }
        lastTranslatedText = trimmed

        translationTask?.cancel()
        translationTask = Task {
            do {
                let translated = try await translationManager.translate(trimmed)
                if !Task.isCancelled {
                    chineseText = translated
                    lastFinalChinese = translated
                }
            } catch is TranslationManager.TranslationError {
                if !Task.isCancelled {
                    chineseText = "等待翻译就绪..."
                }
            } catch {
                if !Task.isCancelled {
                    chineseText = "翻译失败"
                }
            }
        }
    }
}
