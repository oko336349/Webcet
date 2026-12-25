import SwiftUI

struct ContentView: View {
    @State private var engineChoice: VoiceEngineChoice = .webRTC
    @State private var room = "aflatoon-room"
    @State private var signalingURL = "ws://127.0.0.1:8787"
    @State private var iceURL = "stun:stun.l.google.com:19302"
    @State private var turnUser = ""
    @State private var turnPassword = ""
    @State private var agoraAppID = ""
    @State private var agoraToken = ""
    @State private var uid = "1001"
    @State private var muted = false
    @State private var speaker = true
    @State private var state: VoiceConnectionState = .idle
    @State private var metrics = VoiceMetrics()
    @State private var message = "Ready"
    @State private var webRTC = WebRTCAudioEngine()
    @State private var agora = AgoraAudioEngine()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    GroupBox("Engine") {
                        Picker("Audio engine", selection: $engineChoice) {
                            ForEach(VoiceEngineChoice.allCases) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }.pickerStyle(.segmented)
                    }
                    GroupBox("Live session") {
                        VStack(alignment: .leading, spacing: 12) {
                            field("Room / Channel", text: $room)
                            if engineChoice == .webRTC {
                                field("Signaling WebSocket URL", text: $signalingURL)
                                field("STUN / TURN URL", text: $iceURL)
                                field("TURN username", text: $turnUser)
                                SecureField("TURN password", text: $turnPassword)
                            } else {
                                field("Agora App ID", text: $agoraAppID)
                                field("Agora token (short-lived)", text: $agoraToken)
                                field("UID", text: $uid).keyboardType(.numberPad)
                            }
                            HStack {
                                Button(state == .connected ? "Leave" : "Join") {
                                    state == .connected ? leave() : join()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(state == .connected ? .red : .blue)
                                Button(muted ? "Unmute" : "Mute") {
                                    muted.toggle()
                                    if engineChoice == .webRTC { webRTC.setMuted(muted) }
                                    else { agora.setMuted(muted) }
                                }.buttonStyle(.bordered)
                                Button(speaker ? "Speaker on" : "Speaker off") {
                                    speaker.toggle()
                                    try? AudioSessionSetup.setSpeaker(speaker)
                                    agora.setSpeaker(speaker)
                                }.buttonStyle(.bordered)
                            }
                        }
                    }
                    GroupBox("Network telemetry") {
                        VStack(alignment: .leading, spacing: 8) {
                            metric("Connection", state.rawValue)
                            metric("RTT", String(format: "%.1f ms", metrics.rttMs))
                            metric("Jitter", String(format: "%.1f ms", metrics.jitterMs))
                            metric("Packet loss", String(format: "%.1f%%", metrics.packetLossPercent))
                            Text(message).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    Text("No zero-latency guarantee. Use WSS + authenticated TURN for production.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle("AflatoonAudio")
            .onAppear { wireCallbacks() }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "waveform.circle.fill").font(.system(size: 56)).foregroundStyle(.cyan)
            Text("ULTRA REAL-TIME VOICE").font(.headline)
            Text("WebRTC • Agora • Adaptive network").font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 10)
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            TextField(title, text: text).textInputAutocapitalization(.never).autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
        }
    }

    private func metric(_ name: String, _ value: String) -> some View {
        HStack { Text(name); Spacer(); Text(value).monospacedDigit().foregroundStyle(.cyan) }
    }

    private func wireCallbacks() {
        webRTC.onState = { state = $0 }
        webRTC.onError = { message = $0 }
        webRTC.onMetrics = { metrics = $0 }
        agora.onState = { state = $0 }
        agora.onError = { message = $0 }
    }

    private func join() {
        message = "Starting…"
        if engineChoice == .webRTC {
            guard let url = URL(string: signalingURL), !room.isEmpty else {
                message = "Invalid signaling URL or room"; return
            }
            webRTC.join(signalingURL: url, room: room, iceURL: iceURL,
                        turnUsername: turnUser, turnPassword: turnPassword)
        } else {
            agora.join(appID: agoraAppID, token: agoraToken, channel: room,
                       uid: UInt(uid) ?? 1001)
        }
    }

    private func leave() {
        webRTC.leave()
        agora.leave()
        state = .idle
        message = "Disconnected"
    }
}
