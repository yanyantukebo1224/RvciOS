import AVFoundation
import Combine
import Foundation

private final class AudioFileWriter: @unchecked Sendable {
    private let lock = NSLock()
    private var file: AVAudioFile?
    private var storedError: String?

    init(url: URL, format: AVAudioFormat) throws {
        file = try AVAudioFile(forWriting: url, settings: format.settings)
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        do {
            try file?.write(from: buffer)
        } catch {
            storedError = error.localizedDescription
        }
    }

    func finish() -> String? {
        lock.lock()
        defer { lock.unlock() }
        file = nil
        return storedError
    }
}

@MainActor
final class AudioCapture: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var lastRecordingURL: URL?
    @Published var errorMessage: String?

    private let engine = AVAudioEngine()
    private var writer: AudioFileWriter?

    func startRecording() async {
        guard !isRecording else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.channelCount > 0, format.sampleRate > 0 else {
                throw AudioCaptureError.invalidInputFormat
            }

            let filename = "RvciOS_\(Int(Date().timeIntervalSince1970)).caf"
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(filename)
            let newWriter = try AudioFileWriter(url: url, format: format)
            writer = newWriter

            input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
                newWriter.append(buffer)
            }

            engine.prepare()
            try engine.start()
            lastRecordingURL = url
            isRecording = true
            errorMessage = nil
        } catch {
            engine.inputNode.removeTap(onBus: 0)
            writer = nil
            errorMessage = "録音を開始できませんでした: \(error.localizedDescription)"
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        let writeError = writer?.finish()
        writer = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        if let writeError {
            errorMessage = "録音ファイルへの書き込みに失敗しました: \(writeError)"
        }
    }
}

enum AudioCaptureError: Error {
    case invalidInputFormat
}
