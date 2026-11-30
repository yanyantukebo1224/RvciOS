import AVFoundation

/// Minimal audio I/O layer. Model inference is deliberately kept outside
/// the real-time audio callback; the callback must not run Core ML directly.
final class AudioIO {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()

    var onInputBuffer: ((AVAudioPCMBuffer, AVAudioTime) -> Void)?

    func requestPermission() async throws {
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            throw AudioIOError.microphonePermissionDenied
        }
    }

    func start() throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, time in
            self?.onInputBuffer?(buffer, time)
        }

        engine.prepare()
        try engine.start()
        player.play()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        player.stop()
        engine.stop()
    }

    func enqueue(_ buffer: AVAudioPCMBuffer) {
        player.scheduleBuffer(buffer)
    }
}

enum AudioIOError: Error {
    case microphonePermissionDenied
}
