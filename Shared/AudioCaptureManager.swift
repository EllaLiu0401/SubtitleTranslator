import AVFoundation
import Foundation

/// Captures microphone audio and delivers PCM buffers for speech recognition.
final class AudioCaptureManager: ObservableObject {
    private let audioEngine = AVAudioEngine()
    private(set) var isRunning = false

    /// Called on every audio buffer captured from the mic.
    var onBuffer: ((AVAudioPCMBuffer) -> Void)?

    #if os(iOS)
    func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setPreferredSampleRate(16_000)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }
    #endif

    func start() throws {
        guard !isRunning else { return }

        #if os(iOS)
        try configureAudioSession()
        #endif

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.onBuffer?(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRunning = true
    }

    func stop() {
        guard isRunning else { return }
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        isRunning = false

        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
