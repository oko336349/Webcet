import Foundation

enum VoiceEngineChoice: String, CaseIterable, Identifiable {
    case webRTC = "WebRTC"
    case agora = "Agora"

    var id: String { rawValue }
}

enum VoiceConnectionState: String {
    case idle = "Idle"
    case connecting = "Connecting"
    case connected = "Connected"
    case reconnecting = "Reconnecting"
    case failed = "Failed"
}

struct VoiceMetrics {
    var rttMs: Double = 0
    var jitterMs: Double = 0
    var packetLossPercent: Double = 0
    var bitrateKbps: Double = 0
}
