import AVFoundation
import Foundation
import Speech

/// Wraps SFSpeechRecognizer for streaming, on-device English recognition.
final class SpeechRecognizer {
    private let recognizer: SFSpeechRecognizer
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    /// Called with (transcript, isFinal) on every partial/final result.
    var onResult: ((String, Bool) -> Void)?
    var onError: ((Error) -> Void)?

    init(locale: Locale = Locale(identifier: "en-US")) {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else {
            fatalError("SFSpeechRecognizer not available for locale: \(locale)")
        }
        self.recognizer = recognizer
        self.recognizer.defaultTaskHint = .dictation
    }

    static func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    func startStreaming() {
        stopStreaming()

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        if #available(iOS 16, macOS 13, *) {
            request.addsPunctuation = true
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            if let result {
                let text = result.bestTranscription.formattedString
                self?.onResult?(text, result.isFinal)
            }
            if let error {
                self?.onError?(error)
            }
        }

        recognitionRequest = request
    }

    /// Feed an audio buffer from AVAudioEngine into the recognizer.
    func appendBuffer(_ buffer: AVAudioPCMBuffer) {
        recognitionRequest?.append(buffer)
    }

    func stopStreaming() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
    }
}
