import AVFoundation
import Foundation

enum VoiceActivityEvent {
    case silence(level: Double)
    case speechCandidate(level: Double)
    case speechStarted(level: Double)
    case speechContinued(level: Double)
    case speechEnded
    case forcedEnd
}

final class VoiceActivityDetector {
    private var settings: VoiceDetectionSettings
    private var noiseFloor: Double = 0.012
    private var calibrationFrames = 0
    private var speechCandidateDuration: TimeInterval = 0
    private var silenceDuration: TimeInterval = 0
    private var speechDuration: TimeInterval = 0
    private var isRecordingSpeech = false

    init(settings: VoiceDetectionSettings) {
        self.settings = settings
    }

    func update(settings: VoiceDetectionSettings) {
        self.settings = settings
    }

    func reset() {
        noiseFloor = 0.012
        calibrationFrames = 0
        speechCandidateDuration = 0
        silenceDuration = 0
        speechDuration = 0
        isRecordingSpeech = false
    }

    func softReset() {
        speechCandidateDuration = 0
        silenceDuration = 0
        speechDuration = 0
        isRecordingSpeech = false
    }

    func process(buffer: AVAudioPCMBuffer) -> VoiceActivityEvent {
        let level = Self.rmsLevel(buffer: buffer)
        let duration = Double(buffer.frameLength) / buffer.format.sampleRate
        updateNoiseFloor(with: level)

        let threshold = max(0.018, noiseFloor * thresholdMultiplier)
        let hasVoice = level > threshold

        if isRecordingSpeech {
            speechDuration += duration

            if hasVoice {
                silenceDuration = 0
                if speechDuration >= settings.maximumSpeechDuration {
                    isRecordingSpeech = false
                    speechDuration = 0
                    silenceDuration = 0
                    speechCandidateDuration = 0
                    return .forcedEnd
                }
                return .speechContinued(level: level)
            }

            silenceDuration += duration
            if silenceDuration >= settings.silenceDuration {
                let shouldEmit = speechDuration >= settings.minimumSpeechDuration
                isRecordingSpeech = false
                speechDuration = 0
                silenceDuration = 0
                speechCandidateDuration = 0
                return shouldEmit ? .speechEnded : .silence(level: level)
            }

            return .speechContinued(level: level)
        }

        if hasVoice {
            speechCandidateDuration += duration
            if speechCandidateDuration >= settings.triggerDuration {
                isRecordingSpeech = true
                speechDuration = speechCandidateDuration
                silenceDuration = 0
                speechCandidateDuration = 0
                return .speechStarted(level: level)
            }
            return .speechCandidate(level: level)
        }

        speechCandidateDuration = 0
        return .silence(level: level)
    }

    private var thresholdMultiplier: Double {
        let invertedSensitivity = 1.0 - settings.sensitivity
        return 2.2 + invertedSensitivity * 4.2
    }

    private func updateNoiseFloor(with level: Double) {
        if calibrationFrames < 50 {
            noiseFloor = noiseFloor * 0.88 + level * 0.12
            calibrationFrames += 1
        } else if level < noiseFloor * 1.5 {
            noiseFloor = noiseFloor * 0.96 + level * 0.04
        }
    }

    static func rmsLevel(buffer: AVAudioPCMBuffer) -> Double {
        guard let channels = buffer.floatChannelData else {
            return 0
        }

        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else {
            return 0
        }

        var total: Double = 0
        let channelCount = Int(buffer.format.channelCount)
        for channelIndex in 0..<channelCount {
            let samples = channels[channelIndex]
            var channelTotal: Double = 0
            for frame in 0..<frameLength {
                let sample = Double(samples[frame])
                channelTotal += sample * sample
            }
            total += channelTotal / Double(frameLength)
        }

        return sqrt(total / Double(max(channelCount, 1)))
    }
}
