import AVFoundation
import Foundation

enum VoicePreset: String, CaseIterable, Identifiable {
    case original
    case squirrel
    case duck
    case child
    case monster
    case kitten
    case puppy
    case calf

    var id: String { rawValue }

    var name: String {
        switch self {
        case .original:
            return "原声"
        case .squirrel:
            return "松鼠"
        case .duck:
            return "鸭子"
        case .child:
            return "小孩"
        case .monster:
            return "小怪兽"
        case .kitten:
            return "小猫"
        case .puppy:
            return "小狗"
        case .calf:
            return "小牛"
        }
    }

    var symbolName: String {
        switch self {
        case .original:
            return "mic"
        case .squirrel:
            return "hare"
        case .duck:
            return "bird"
        case .child:
            return "figure.child"
        case .monster:
            return "theatermasks"
        case .kitten:
            return "cat"
        case .puppy:
            return "dog"
        case .calf:
            return "bell"
        }
    }

    var colorName: String {
        switch self {
        case .original:
            return "gray"
        case .squirrel:
            return "mint"
        case .duck:
            return "yellow"
        case .child:
            return "cyan"
        case .monster:
            return "red"
        case .kitten:
            return "pink"
        case .puppy:
            return "orange"
        case .calf:
            return "brown"
        }
    }

    var pitch: Float {
        switch self {
        case .original:
            return 0
        case .squirrel:
            return 1550
        case .duck:
            return 900
        case .child:
            return 1150
        case .monster:
            return -650
        case .kitten:
            return 1450
        case .puppy:
            return 520
        case .calf:
            return -420
        }
    }

    var rate: Float {
        switch self {
        case .original:
            return 1
        case .squirrel:
            return 1.24
        case .duck:
            return 1.02
        case .child:
            return 1.12
        case .monster:
            return 0.82
        case .kitten:
            return 1.2
        case .puppy:
            return 0.96
        case .calf:
            return 0.88
        }
    }

    var distortionPreset: AVAudioUnitDistortionPreset? {
        switch self {
        case .duck:
            return .speechRadioTower
        case .monster:
            return .speechWaves
        case .puppy:
            return .speechWaves
        case .calf:
            return .speechRadioTower
        default:
            return nil
        }
    }

    var distortionWetDryMix: Float {
        switch self {
        case .duck:
            return 18
        case .monster:
            return 16
        case .puppy:
            return 10
        case .calf:
            return 12
        default:
            return 0
        }
    }

    var reverbWetDryMix: Float {
        switch self {
        case .monster:
            return 12
        case .calf:
            return 10
        case .duck:
            return 6
        case .kitten, .squirrel:
            return 5
        default:
            return 0
        }
    }

    var delayWetDryMix: Float {
        switch self {
        case .squirrel:
            return 10
        case .duck:
            return 12
        case .monster:
            return 16
        case .kitten:
            return 12
        case .puppy:
            return 14
        case .calf:
            return 12
        default:
            return 0
        }
    }

    var delayTime: TimeInterval {
        switch self {
        case .squirrel:
            return 0.038
        case .duck:
            return 0.048
        case .monster:
            return 0.075
        case .kitten:
            return 0.035
        case .puppy:
            return 0.06
        case .calf:
            return 0.085
        default:
            return 0
        }
    }

    var delayFeedback: Float {
        switch self {
        case .squirrel:
            return 5
        case .duck:
            return 4
        case .monster:
            return 8
        case .kitten:
            return 4
        case .puppy:
            return 7
        case .calf:
            return 6
        default:
            return 0
        }
    }

    var outputGain: Float {
        switch self {
        case .original:
            return 1.28
        case .squirrel, .child:
            return 1.5
        case .duck:
            return 1.45
        case .monster:
            return 1.55
        case .kitten:
            return 1.5
        case .puppy:
            return 1.45
        case .calf:
            return 1.5
        }
    }

    var eqBands: [(frequency: Float, gain: Float)] {
        switch self {
        case .squirrel:
            return [(450, -4), (2500, 5), (5200, 7), (8500, 3)]
        case .duck:
            return [(380, -5), (900, 9), (1800, 6), (5200, 1)]
        case .child:
            return [(320, -4), (2200, 6), (5200, 5), (7600, 2)]
        case .monster:
            return [(120, 6), (300, 6), (900, 3), (3600, -4)]
        case .kitten:
            return [(520, -5), (2100, 7), (5600, 8), (9200, 3)]
        case .puppy:
            return [(240, 3), (760, 7), (1600, 4), (3600, 1)]
        case .calf:
            return [(110, 6), (260, 7), (620, 5), (2400, -3)]
        case .original:
            return []
        }
    }
}
