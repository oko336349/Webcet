import Foundation

final class SignalingClient: NSObject, URLSessionWebSocketDelegate {
    enum Event {
        case message([String: Any])
        case state(Bool)
        case error(String)
    }

    private var socket: URLSessionWebSocketTask?
    private var session: URLSession!
    var onEvent: ((Event) -> Void)?

    override init() {
        super.init()
        session = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
    }

    func connect(url: URL, room: String) {
        disconnect()
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        let task = session.webSocketTask(with: request)
        socket = task
        task.resume()
        send(["type": "join", "room": room])
        receiveNext()
    }

    func send(_ object: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: object),
              let text = String(data: data, encoding: .utf8) else { return }
        socket?.send(.string(text)) { [weak self] error in
            if let error { DispatchQueue.main.async { self?.onEvent?(.error(error.localizedDescription)) } }
        }
    }

    func disconnect() {
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
    }

    private func receiveNext() {
        socket?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(.string(let text)):
                if let data = text.data(using: .utf8),
                   let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                    self.onEvent?(.message(object))
                }
                self.receiveNext()
            case .success(.data(let data)):
                if let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                    self.onEvent?(.message(object))
                }
                self.receiveNext()
            case .failure(let error):
                self.onEvent?(.error(error.localizedDescription))
            @unknown default:
                self.onEvent?(.error("Unknown signaling event"))
            }
        }
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask,
                    didOpenWithProtocol protocol: String?) {
        onEvent?(.state(true))
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask,
                    didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        onEvent?(.state(false))
    }
}
