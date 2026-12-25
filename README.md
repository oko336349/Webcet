# AflatoonAudio

A new iOS real-time voice project with two selectable transports:
- **WebRTC** (open-source engine; default)
- **Agora RTC** (optional commercial SDK; requires an Agora App ID and, for production, short-lived tokens)

Outputs:
1. A standalone SwiftUI iOS app (`AflatoonAudio.ipa` artifact; unsigned unless signing secrets are configured).
2. A Theos Rootless bridge dylib (`AflatoonAudioBridge.dylib`) for embedding into an app you own/control.

> This is a first implementation foundation, not a magic global audio injector. iOS does not let an ordinary app or embedded dylib capture/replace another app's private audio session. Integrate the SDK into the game's/app's source, or use an authorized plugin interface. Do not inject into third-party apps.

## Features implemented in this baseline

- WebRTC audio peer connection with Opus negotiated by WebRTC, ICE candidate exchange and configurable STUN/TURN.
- Minimal WebSocket signaling server with room-based offer/answer/candidate forwarding.
- Agora RTC engine selection and channel join/leave.
- SwiftUI control panel: engine selector, room, signaling URL, ICE server, join/leave, mute, speaker, connection state, RTT/jitter/loss display where stats are exposed.
- AVAudioSession voice-chat configuration.
- Theos Rootless dylib with a small C ABI for app-owned integration (no process injection or private API hooks).
- GitHub Actions for iOS app and Theos dylib builds.

## Requirements

- Xcode 16+ (GitHub workflow uses a current macOS runner).
- Node.js 20+ for signaling service.
- Theos for the bridge build.
- Agora App ID only if using Agora. Configure token authentication for production.
- A reachable WSS signaling endpoint and TURN service for reliable cross-network connectivity.

## Quick start

### 1. Signaling server

```bash
cd Server
npm install
npm start
```

For local testing, set the app's signaling URL to `ws://YOUR_LAN_IP:8787`.
For internet use, put the server behind TLS and use `wss://your-host`.

The included server is a signaling relay only. It does **not** relay media. Configure TURN (coturn or a managed TURN provider) in the app for networks where direct P2P fails.

### 2. iOS app

Open `project.yml` with XcodeGen:

```bash
brew install xcodegen
xcodegen generate
open AflatoonAudio.xcodeproj
```

Set a unique bundle identifier and signing team in Xcode. Add your Agora App ID in the app's Settings panel when using Agora. Do not put an Agora App Certificate or long-lived token in the client.

### 3. Theos dylib

```bash
export THEOS="$HOME/theos"
make -C Theos package
```

The library is an integration bridge, not a standalone voice stack. The app must link/embed it and call its public API. Rootless package installation is for a device where the user has authorized the required environment; for a no-jailbreak app, embed and sign the dylib inside your own app bundle with Xcode.

## Latency reality

No software can promise zero latency. The project prioritizes:
- direct ICE connectivity first;
- TURN only when required;
- Opus audio;
- adaptive WebRTC jitter handling;
- audio-only media;
- voice-chat audio session mode.

Actual one-way latency depends on physical distance, routing, radio quality, congestion, and TURN placement. For Iraq↔Germany, compare direct ICE and multiple geographically appropriate TURN locations using real device tests.

## Agora / WebRTC distinction

WebRTC is open source. Agora's client SDK is distributed for use under Agora's terms and is not itself an open-source replacement for WebRTC. They are separate selectable engines, not mixed into one media session.

## Security

- Use WSS in production.
- Add authentication/authorization to signaling before public deployment.
- Use short-lived Agora tokens from a trusted token server.
- Use authenticated TURN credentials (prefer time-limited credentials).
- Never commit API secrets, certificates, tokens, or private keys.
