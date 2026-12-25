import Foundation
import WebRTC

final class WebRTCAudioEngine: NSObject {
    var onState: ((VoiceConnectionState) -> Void)?
    var onMetrics: ((VoiceMetrics) -> Void)?
    var onError: ((String) -> Void)?

    private let signaling = SignalingClient()
    private let factory: RTCPeerConnectionFactory
    private var peer: RTCPeerConnection?
    private var audioTrack: RTCAudioTrack?
    private var room = ""
    private var isMakingOffer = false

    override init() {
        RTCInitializeSSL()
        let encoder = RTCDefaultVideoEncoderFactory()
        let decoder = RTCDefaultVideoDecoderFactory()
        factory = RTCPeerConnectionFactory(encoderFactory: encoder, decoderFactory: decoder)
        super.init()
        signaling.onEvent = { [weak self] event in self?.handle(event) }
    }

    func join(signalingURL: URL, room: String, iceURL: String, turnUsername: String, turnPassword: String) {
        self.room = room
        onState?(.connecting)
        do {
            try AudioSessionSetup.configure()
            let ice = RTCIceServer(urlStrings: [iceURL],
                                   username: turnUsername,
                                   credential: turnPassword)
            let config = RTCConfiguration()
            config.iceServers = [ice]
            config.sdpSemantics = .unifiedPlan
            config.continualGatheringPolicy = .gatherContinually
            let constraints = RTCMediaConstraints(mandatoryConstraints: nil,
                                                  optionalConstraints: ["DtlsSrtpKeyAgreement": "true"])
            peer = factory.peerConnection(with: config, constraints: constraints, delegate: self)
            let source = factory.audioSource(with: RTCMediaConstraints(mandatoryConstraints: nil,
                                                                       optionalConstraints: nil))
            let track = factory.audioTrack(with: source, trackId: "aflatoon-audio0")
            audioTrack = track
            _ = peer?.add(track, streamIds: ["aflatoon-stream"])
            signaling.connect(url: signalingURL, room: room)
            makeOffer()
        } catch {
            onError?(error.localizedDescription)
            onState?(.failed)
        }
    }

    func leave() {
        signaling.disconnect()
        peer?.close()
        peer = nil
        audioTrack = nil
        onState?(.idle)
    }

    func setMuted(_ muted: Bool) { audioTrack?.isEnabled = !muted }

    private func makeOffer() {
        guard let peer, !isMakingOffer else { return }
        isMakingOffer = true
        peer.offer(for: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)) { [weak self] sdp, error in
            guard let self else { return }
            self.isMakingOffer = false
            if let error { self.onError?(error.localizedDescription); return }
            guard let sdp else { return }
            self.peer?.setLocalDescription(sdp) { error in
                if let error { self.onError?(error.localizedDescription); return }
                self.signaling.send(["type": "offer", "room": self.room,
                                     "sdp": sdp.sdp, "sdpType": "offer"])
            }
        }
    }

    private func handle(_ event: SignalingClient.Event) {
        switch event {
        case .state(let open):
            if !open { onState?(.reconnecting) }
        case .error(let message):
            onError?(message)
        case .message(let message):
            guard let type = message["type"] as? String else { return }
            if type == "offer", let sdpText = message["sdp"] as? String {
                let remote = RTCSessionDescription(type: .offer, sdp: sdpText)
                peer?.setRemoteDescription(remote) { [weak self] error in
                    guard let self else { return }
                    if let error { self.onError?(error.localizedDescription); return }
                    self.makeAnswer()
                }
            } else if type == "answer", let sdpText = message["sdp"] as? String {
                let remote = RTCSessionDescription(type: .answer, sdp: sdpText)
                peer?.setRemoteDescription(remote) { [weak self] error in
                    if let error { self?.onError?(error.localizedDescription) }
                }
            } else if type == "candidate",
                      let candidate = message["candidate"] as? String,
                      let mid = message["sdpMid"] as? String {
                let c = RTCIceCandidate(sdp: candidate,
                                        sdpMLineIndex: Int32(message["sdpMLineIndex"] as? Int ?? 0),
                                        sdpMid: mid)
                peer?.add(c)
            }
        }
    }

    private func makeAnswer() {
        peer?.answer(for: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)) { [weak self] sdp, error in
            guard let self else { return }
            if let error { self.onError?(error.localizedDescription); return }
            guard let sdp else { return }
            self.peer?.setLocalDescription(sdp) { error in
                if let error { self.onError?(error.localizedDescription); return }
                self.signaling.send(["type": "answer", "room": self.room,
                                     "sdp": sdp.sdp, "sdpType": "answer"])
            }
        }
    }

    func refreshStats() {
        peer?.statistics { [weak self] report in
            var metrics = VoiceMetrics()
            for stat in report.statistics.values {
                if stat.type == "candidate-pair",
                   let state = stat.values["state"] as? String, state == "succeeded" {
                    metrics.rttMs = (stat.values["currentRoundTripTime"] as? Double ?? 0) * 1000
                }
                if stat.type == "inbound-rtp" {
                    metrics.jitterMs = (stat.values["jitter"] as? Double ?? 0) * 1000
                    metrics.packetLossPercent = Double(stat.values["packetsLost"] as? Int ?? 0)
                }
            }
            self?.onMetrics?(metrics)
        }
    }
}

extension WebRTCAudioEngine: RTCPeerConnectionDelegate {
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {
        switch newState {
        case .connected, .completed: onState?(.connected)
        case .checking: onState?(.connecting)
        case .disconnected: onState?(.reconnecting)
        case .failed, .closed: onState?(.failed)
        default: break
        }
    }
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        signaling.send(["type": "candidate", "room": room,
                        "candidate": candidate.sdp,
                        "sdpMid": candidate.sdpMid ?? "0",
                        "sdpMLineIndex": candidate.sdpMLineIndex])
    }
    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
}
