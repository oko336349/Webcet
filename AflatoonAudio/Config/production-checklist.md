# Production checklist

- [ ] Deploy signaling server behind HTTPS/WSS.
- [ ] Add authenticated room membership and rate limiting.
- [ ] Deploy at least one TURN server with time-limited credentials.
- [ ] Configure TURN/TLS fallback for restrictive networks.
- [ ] Create Agora App ID and token server; never ship App Certificate.
- [ ] Add push notifications + CallKit if incoming/background calls are required.
- [ ] Test two physical iPhones on unrelated networks.
- [ ] Measure one-way latency with synchronized clocks or loopback methodology; RTT alone is not one-way latency.
- [ ] Validate packet-loss, jitter, reconnect and Bluetooth route behavior.
- [ ] Embed/sign the bridge only in an app you own or are authorized to modify.
