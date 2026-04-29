import AVFoundation
import Foundation

final class SpeechSegmentBuffer {
    private var settings: VoiceDetectionSettings
    private var preRollBuffers: [AVAudioPCMBuffer] = []
    private var speechBuffers: [AVAudioPCMBuffer] = []
    private var format: AVAudioFormat?
    private var preRollFrameLimit: AVAudioFrameCount = 0
    private var preRollFrameCount: AVAudioFrameCount = 0

    init(settings: VoiceDetectionSettings) {
        self.settings = settings
    }

    func update(settings: VoiceDetectionSettings) {
        self.settings = settings
        refreshPreRollLimit()
    }

    func reset() {
        preRollBuffers.removeAll()
        speechBuffers.removeAll()
        format = nil
        preRollFrameCount = 0
        preRollFrameLimit = 0
    }

    func appendPreRoll(_ buffer: AVAudioPCMBuffer) {
        guard let copy = buffer.deepCopy() else {
            return
        }
        ensureFormat(copy.format)
        preRollBuffers.append(copy)
        preRollFrameCount += copy.frameLength
        trimPreRoll()
    }

    func startSpeech(with buffer: AVAudioPCMBuffer) {
        speechBuffers = preRollBuffers
        preRollBuffers.removeAll()
        preRollFrameCount = 0
        appendSpeech(buffer)
    }

    func appendSpeech(_ buffer: AVAudioPCMBuffer) {
        guard let copy = buffer.deepCopy() else {
            return
        }
        ensureFormat(copy.format)
        speechBuffers.append(copy)
    }

    func makeSegmentBuffer() -> AVAudioPCMBuffer? {
        guard let format, !speechBuffers.isEmpty else {
            clearSpeech()
            return nil
        }

        let frameCount = speechBuffers.reduce(AVAudioFrameCount(0)) { $0 + $1.frameLength }
        guard frameCount > 0, let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            clearSpeech()
            return nil
        }

        output.frameLength = frameCount
        guard let outputChannels = output.floatChannelData else {
            clearSpeech()
            return nil
        }

        let channelCount = Int(format.channelCount)
        var offset = 0
        for buffer in speechBuffers {
            guard let inputChannels = buffer.floatChannelData else {
                continue
            }
            let frames = Int(buffer.frameLength)
            for channel in 0..<channelCount {
                outputChannels[channel].advanced(by: offset).update(from: inputChannels[channel], count: frames)
            }
            offset += frames
        }

        clearSpeech()
        return output
    }

    private func ensureFormat(_ newFormat: AVAudioFormat) {
        if format == nil {
            format = newFormat
            refreshPreRollLimit()
        }
    }

    private func refreshPreRollLimit() {
        guard let format else {
            return
        }
        preRollFrameLimit = AVAudioFrameCount(settings.preRollDuration * format.sampleRate)
        trimPreRoll()
    }

    private func trimPreRoll() {
        while preRollFrameCount > preRollFrameLimit, !preRollBuffers.isEmpty {
            let removed = preRollBuffers.removeFirst()
            preRollFrameCount -= min(preRollFrameCount, removed.frameLength)
        }
    }

    func resetSpeechOnly() {
        speechBuffers.removeAll()
    }

    private func clearSpeech() {
        speechBuffers.removeAll()
    }
}

extension AVAudioPCMBuffer {
    func deepCopy() -> AVAudioPCMBuffer? {
        guard format.commonFormat == .pcmFormatFloat32,
              let copy = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameLength),
              let sourceChannels = floatChannelData,
              let targetChannels = copy.floatChannelData else {
            return nil
        }

        copy.frameLength = frameLength
        let channelCount = Int(format.channelCount)
        let frameCount = Int(frameLength)
        for channel in 0..<channelCount {
            targetChannels[channel].update(from: sourceChannels[channel], count: frameCount)
        }
        return copy
    }
}
