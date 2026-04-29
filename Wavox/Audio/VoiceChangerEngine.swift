import AVFoundation
import Foundation
import UIKit

@MainActor
final class VoiceChangerEngine: ObservableObject {
    @Published var state: VoiceChangerState = .idle
    @Published var selectedPreset: VoicePreset = .squirrel
    @Published var settings = VoiceDetectionSettings()
    @Published var audioLevel: Double = 0

    private let sessionManager = AudioSessionManager()
    private let effectProcessor = VoiceEffectProcessor()
    private var captureEngine: AVAudioEngine?
    private var playbackEngine: AVAudioEngine?
    private var detector: VoiceActivityDetector
    private var segmentBuffer: SpeechSegmentBuffer
    private var isIgnoringInput = false

    init() {
        let defaultSettings = VoiceDetectionSettings()
        detector = VoiceActivityDetector(settings: defaultSettings)
        segmentBuffer = SpeechSegmentBuffer(settings: defaultSettings)
        observeAudioInterruptions()
    }

    func start() {
        guard !state.isRunning else {
            return
        }

        state = .requestingPermission
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                if granted {
                    self.startAfterPermission()
                } else {
                    self.state = .permissionDenied
                }
            }
        }
    }

    func stop() {
        stopCapture()
        stopPlayback()
        sessionManager.deactivate()
        detector.reset()
        segmentBuffer.reset()
        audioLevel = 0
        isIgnoringInput = false
        UIApplication.shared.isIdleTimerDisabled = false
        state = .idle
    }

    func applySettingsChange() {
        detector.update(settings: settings)
        segmentBuffer.update(settings: settings)
    }

    private func startAfterPermission() {
        do {
            try sessionManager.configureForVoiceChanger()
            try startCapture()
            UIApplication.shared.isIdleTimerDisabled = true
            state = .listening
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    private func startCapture() throws {
        stopCapture()

        detector.reset()
        segmentBuffer.reset()
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let hardwareFormat = input.outputFormat(forBus: 0)
        let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: hardwareFormat.sampleRate,
            channels: min(max(hardwareFormat.channelCount, 1), 2),
            interleaved: false
        ) ?? hardwareFormat

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            Task { @MainActor in
                self?.handleInput(buffer)
            }
        }

        engine.prepare()
        try engine.start()
        captureEngine = engine
    }

    private func stopCapture() {
        captureEngine?.inputNode.removeTap(onBus: 0)
        captureEngine?.stop()
        captureEngine = nil
    }

    private func stopPlayback() {
        playbackEngine?.stop()
        playbackEngine = nil
    }

    private func handleInput(_ buffer: AVAudioPCMBuffer) {
        guard state.isRunning else { return }

        if isIgnoringInput {
            let level = VoiceActivityDetector.rmsLevel(buffer: buffer)
            audioLevel = normalizedLevel(level)
            segmentBuffer.appendPreRoll(buffer)
            return
        }

        let event = detector.process(buffer: buffer)

        switch event {
        case .silence(let level):
            audioLevel = normalizedLevel(level)
            segmentBuffer.appendPreRoll(buffer)
            if state != .listening {
                state = .listening
            }
        case .speechCandidate(let level):
            audioLevel = normalizedLevel(level)
            segmentBuffer.appendPreRoll(buffer)
            state = .speechCandidate
        case .speechStarted(let level):
            audioLevel = normalizedLevel(level)
            segmentBuffer.startSpeech(with: buffer)
            state = .recordingSpeech
        case .speechContinued(let level):
            audioLevel = normalizedLevel(level)
            segmentBuffer.appendSpeech(buffer)
            state = .recordingSpeech
        case .speechEnded, .forcedEnd:
            segmentBuffer.appendSpeech(buffer)
            playCurrentSegment()
        }
    }

    private func playCurrentSegment() {
        guard let buffer = segmentBuffer.makeSegmentBuffer() else {
            state = .listening
            return
        }

        state = .processing
        isIgnoringInput = true
        let preset = selectedPreset

        do {
            stopPlayback()
            let playback = try effectProcessor.play(buffer: buffer, preset: preset) { [weak self] in
                Task { @MainActor in
                    self?.finishPlayback()
                }
            }
            playbackEngine = playback
            state = .playing
        } catch {
            isIgnoringInput = false
            UIApplication.shared.isIdleTimerDisabled = false
            state = .failed(error.localizedDescription)
        }
    }

    private func finishPlayback() {
        stopPlayback()
        detector.softReset()
        segmentBuffer.resetSpeechOnly()
        isIgnoringInput = false
        if state.isRunning {
            state = .listening
        }
    }

    private func normalizedLevel(_ rms: Double) -> Double {
        min(1, max(0, rms * 18))
    }

    private func observeAudioInterruptions() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                self?.handleInterruption(notification)
            }
        }
    }

    private func handleInterruption(_ notification: Notification) {
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
            return
        }

        switch type {
        case .began:
            stopCapture()
            stopPlayback()
            UIApplication.shared.isIdleTimerDisabled = false
            state = .failed("系统音频被中断，请重新点击开始。")
        case .ended:
            sessionManager.deactivate()
        @unknown default:
            break
        }
    }
}
