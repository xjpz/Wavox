import AVFoundation
import Foundation

final class VoiceEffectProcessor {
    func play(buffer: AVAudioPCMBuffer, preset: VoicePreset, completion: @escaping () -> Void) throws -> AVAudioEngine {
        let playbackBuffer = normalizedBuffer(from: buffer, preset: preset) ?? buffer
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let timePitch = AVAudioUnitTimePitch()
        timePitch.pitch = preset.pitch
        timePitch.rate = preset.rate

        engine.attach(player)
        engine.attach(timePitch)
        engine.connect(player, to: timePitch, format: buffer.format)

        var lastNode: AVAudioNode = timePitch

        if !preset.eqBands.isEmpty {
            let eq = AVAudioUnitEQ(numberOfBands: preset.eqBands.count)
            for (index, bandConfig) in preset.eqBands.enumerated() {
                let band = eq.bands[index]
                band.filterType = .parametric
                band.frequency = bandConfig.frequency
                band.bandwidth = 0.8
                band.gain = bandConfig.gain
                band.bypass = false
            }
            engine.attach(eq)
            engine.connect(lastNode, to: eq, format: buffer.format)
            lastNode = eq
        }

        if let distortionPreset = preset.distortionPreset {
            let distortion = AVAudioUnitDistortion()
            distortion.loadFactoryPreset(distortionPreset)
            distortion.wetDryMix = preset.distortionWetDryMix
            engine.attach(distortion)
            engine.connect(lastNode, to: distortion, format: buffer.format)
            lastNode = distortion
        }

        if preset.reverbWetDryMix > 0 {
            let reverb = AVAudioUnitReverb()
            reverb.loadFactoryPreset(.largeRoom)
            reverb.wetDryMix = preset.reverbWetDryMix
            engine.attach(reverb)
            engine.connect(lastNode, to: reverb, format: buffer.format)
            lastNode = reverb
        }

        if preset.delayWetDryMix > 0 {
            let delay = AVAudioUnitDelay()
            delay.delayTime = preset.delayTime
            delay.feedback = preset.delayFeedback
            delay.wetDryMix = preset.delayWetDryMix
            engine.attach(delay)
            engine.connect(lastNode, to: delay, format: buffer.format)
            lastNode = delay
        }

        engine.connect(lastNode, to: engine.mainMixerNode, format: playbackBuffer.format)
        engine.prepare()
        try engine.start()

        player.scheduleBuffer(playbackBuffer, completionCallbackType: .dataPlayedBack) { _ in
            completion()
        }
        player.play()

        return engine
    }

    private func normalizedBuffer(from buffer: AVAudioPCMBuffer, preset: VoicePreset) -> AVAudioPCMBuffer? {
        guard let copy = buffer.deepCopy(),
              let channels = copy.floatChannelData else {
            return nil
        }

        let frameCount = Int(copy.frameLength)
        let channelCount = Int(copy.format.channelCount)
        guard frameCount > 0, channelCount > 0 else {
            return copy
        }

        var peak: Float = 0
        for channel in 0..<channelCount {
            let samples = channels[channel]
            for frame in 0..<frameCount {
                peak = max(peak, abs(samples[frame]))
            }
        }

        let targetPeak: Float = 0.72
        let automaticGain = peak > 0 ? min(targetPeak / peak, 4.0) : 1.0
        let gain = min(automaticGain * preset.outputGain, 5.0)

        guard gain > 1.01 else {
            return copy
        }

        for channel in 0..<channelCount {
            let samples = channels[channel]
            for frame in 0..<frameCount {
                samples[frame] = max(-0.98, min(0.98, samples[frame] * gain))
            }
        }

        return copy
    }
}
