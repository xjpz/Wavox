import Foundation

enum VoiceChangerState: Equatable {
    case idle
    case requestingPermission
    case listening
    case speechCandidate
    case recordingSpeech
    case processing
    case playing
    case permissionDenied
    case failed(String)

    var title: String {
        switch self {
        case .idle:
            return "未开始"
        case .requestingPermission:
            return "请求麦克风权限"
        case .listening:
            return "正在监听"
        case .speechCandidate:
            return "检测到声音"
        case .recordingSpeech:
            return "正在收音"
        case .processing:
            return "正在变声"
        case .playing:
            return "正在播放"
        case .permissionDenied:
            return "麦克风权限未开启"
        case .failed:
            return "音频异常"
        }
    }

    var detail: String {
        switch self {
        case .idle:
            return "点击开始后，说完一句会自动播放变声结果。"
        case .requestingPermission:
            return "请允许哇声使用麦克风。"
        case .listening:
            return "请开始说话，播放期间会暂时忽略输入。"
        case .speechCandidate:
            return "正在确认是否为语音。"
        case .recordingSpeech:
            return "说完后停顿片刻即可自动播放。"
        case .processing:
            return "正在应用当前音色。"
        case .playing:
            return "播放结束后会继续监听。"
        case .permissionDenied:
            return "请在系统设置中开启麦克风权限。"
        case .failed(let message):
            return message
        }
    }

    var isRunning: Bool {
        switch self {
        case .idle, .permissionDenied, .failed:
            return false
        default:
            return true
        }
    }
}
