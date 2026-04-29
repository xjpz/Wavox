import Foundation

struct VoiceDetectionSettings: Equatable {
    var silenceDuration: TimeInterval = 0.8
    var triggerDuration: TimeInterval = 0.18
    var minimumSpeechDuration: TimeInterval = 0.35
    var maximumSpeechDuration: TimeInterval = 10.0
    var preRollDuration: TimeInterval = 0.25
    var sensitivity: Double = 0.62
}
