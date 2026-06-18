import Foundation

enum SilenceDurationLevel: String, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low:
            return "低"
        case .medium:
            return "中"
        case .high:
            return "高"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .low:
            return 0.55
        case .medium:
            return 0.8
        case .high:
            return 1.2
        }
    }
}

enum SensitivityLevel: String, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low:
            return "低"
        case .medium:
            return "中"
        case .high:
            return "高"
        }
    }

    var value: Double {
        switch self {
        case .low:
            return 0.38
        case .medium:
            return 0.62
        case .high:
            return 0.82
        }
    }
}

struct VoiceDetectionSettings: Equatable {
    var silenceDurationLevel: SilenceDurationLevel = .medium
    var sensitivityLevel: SensitivityLevel = .medium
    var triggerDuration: TimeInterval = 0.18
    var minimumSpeechDuration: TimeInterval = 0.35
    var maximumSpeechDuration: TimeInterval = 10.0
    var preRollDuration: TimeInterval = 0.25

    var silenceDuration: TimeInterval {
        silenceDurationLevel.duration
    }

    var sensitivity: Double {
        sensitivityLevel.value
    }
}
