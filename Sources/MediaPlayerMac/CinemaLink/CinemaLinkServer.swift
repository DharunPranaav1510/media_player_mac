import Foundation
import Network
import CryptoKit
import PlayerKit

/// LAN-only HTTP + WebSocket control server for CinemaLink Phase 1.
/// Binds to all interfaces on the configured port; auth is pairing-token based.
/// Does not stream video — commands and status only.
final class CinemaLinkServer {
    typealias CommandHandler = (CinemaLinkCommand) -> Void
    typealias StatusProvider = () -> CinemaLinkStatus

    private let queue = DispatchQueue(label: "cinemalink.server", qos: .userInitiated)
    private var listener: NWListener?
    private var connections: [ObjectIdentifier: Connection] = [:]
    private var statusTimer: DispatchSourceTimer?

    var onCommand: CommandHandler?
    var statusProvider: StatusProvider?
    private(set) var port: UInt16 = CinemaLinkAuth.defaultPort
    private(set) var isRunning = false

    /// Best-effort LAN URLs for the Settings UI (IPv4 private addresses).
    var lanURLs: [String] {
        Self.lanIPv4Addresses().map { "http://\($0):\(port)/" }
    }

    func start(port: UInt16 = CinemaLinkAuth.port) throws {
        stop()
        self.port = port
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
        self.listener = listener
        listener.newConnectionHandler = { [weak self] conn in
            self?.accept(conn)
        }
        listener.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                self?.isRunning = true
            case .failed(let error):
                NSLog("CinemaLink listener failed: \(error)")
                self?.isRunning = false
            case .cancelled:
                self?.isRunning = false
            default:
                break
            }
        }
        listener.start(queue: queue)
        startStatusBroadcast()
        isRunning = true
    }

    func stop() {
        statusTimer?.cancel(); statusTimer = nil
        for (_, c) in connections { c.close() }
        connections.removeAll()
        listener?.cancel(); listener = nil
        isRunning = false
    }

    /// Push current status to all authenticated WebSocket clients (call from main after state changes).
    func broadcastStatus() {
        queue.async { [weak self] in self?.pushStatus() }
    }

    // MARK: - Accept / route

    private func accept(_ nw: NWConnection) {
        // Always hop onto the server queue before mutating `connections`.
        queue.async { [weak self] in
            guard let self else { return }
            let conn = Connection(nw: nw, server: self, queue: self.queue)
            self.connections[ObjectIdentifier(conn)] = conn
            conn.start()
        }
    }

    fileprivate func remove(_ conn: Connection) {
        queue.async { [weak self] in
            self?.connections.removeValue(forKey: ObjectIdentifier(conn))
        }
    }

    fileprivate func handleHTTP(_ conn: Connection, request: HTTPRequest) {
        let path = request.pathOnly
        let query = request.query
        let token = CinemaLinkAuth.extractToken(authorization: request.header("authorization"), query: query)

        // WebSocket upgrade
        if path == "/ws", request.isWebSocketUpgrade {
            guard CinemaLinkAuth.tokenMatches(token) else {
                conn.respond(status: 401, body: "unauthorized", contentType: "text/plain")
                return
            }
            guard let key = request.header("sec-websocket-key") else {
                conn.respond(status: 400, body: "missing key", contentType: "text/plain")
                return
            }
            conn.upgradeToWebSocket(acceptKey: Self.webSocketAccept(key))
            if let status = statusProvider?() {
                conn.sendWebSocketJSON(status)
            }
            return
        }

        switch (request.method, path) {
        case ("GET", "/"), ("GET", "/index.html"):
            conn.respond(status: 200, body: CinemaLinkRemotePage.html, contentType: "text/html; charset=utf-8")

        case ("GET", "/tokens.css"):
            conn.respond(status: 200, body: CinemaLinkRemoteAssets.tokensCSS, contentType: "text/css; charset=utf-8")
        case ("GET", "/base.css"):
            conn.respond(status: 200, body: CinemaLinkRemoteAssets.baseCSS, contentType: "text/css; charset=utf-8")
        case ("GET", "/components.css"):
            conn.respond(status: 200, body: CinemaLinkRemoteAssets.componentsCSS, contentType: "text/css; charset=utf-8")
        case ("GET", "/apple-touch-icon.png"):
            conn.respondData(status: 200, data: CinemaLinkRemoteAssets.appleTouchIconPNG, contentType: "image/png")
        case ("GET", "/manifest.webmanifest"):
            conn.respond(status: 200, body: CinemaLinkRemoteAssets.webManifest, contentType: "application/manifest+json")

        case ("GET", "/api/health"):
            let body = #"{"ok":true,"service":"cinemalink","lanOnly":true}"#
            conn.respond(status: 200, body: body, contentType: "application/json")

        case ("POST", "/api/pair"):
            // Body: {"token":"..."} — validates the pairing token shown on the Mac.
            let bodyToken = Self.jsonString(request.body, key: "token") ?? token
            if CinemaLinkAuth.tokenMatches(bodyToken) {
                let out = #"{"ok":true,"accessToken":"\#(CinemaLinkAuth.ensureToken())","wsPath":"/ws"}"#
                conn.respond(status: 200, body: out, contentType: "application/json")
            } else {
                conn.respond(status: 401, body: #"{"ok":false,"error":"invalid token"}"#, contentType: "application/json")
            }

        case ("GET", "/api/status"):
            guard CinemaLinkAuth.tokenMatches(token) else {
                conn.respond(status: 401, body: #"{"error":"unauthorized"}"#, contentType: "application/json")
                return
            }
            if let status = statusProvider?(), let data = try? status.jsonData(),
               let s = String(data: data, encoding: .utf8) {
                conn.respond(status: 200, body: s, contentType: "application/json")
            } else {
                conn.respond(status: 500, body: #"{"error":"no status"}"#, contentType: "application/json")
            }

        case ("POST", "/api/command"):
            guard CinemaLinkAuth.tokenMatches(token) else {
                conn.respond(status: 401, body: #"{"error":"unauthorized"}"#, contentType: "application/json")
                return
            }
            switch CinemaLinkCommand.parse(json: request.body) {
            case .success(let cmd):
                DispatchQueue.main.async { [weak self] in self?.onCommand?(cmd) }
                conn.respond(status: 200, body: #"{"ok":true}"#, contentType: "application/json")
            case .failure(let err):
                conn.respond(status: 400, body: #"{"error":"\#(String(describing: err))"}"#, contentType: "application/json")
            }

        default:
            conn.respond(status: 404, body: "not found", contentType: "text/plain")
        }
    }

    fileprivate func handleWebSocketMessage(_ data: Data) {
        switch CinemaLinkCommand.parse(json: data) {
        case .success(let cmd):
            DispatchQueue.main.async { [weak self] in self?.onCommand?(cmd) }
        case .failure:
            break
        }
    }

    private func startStatusBroadcast() {
        let t = DispatchSource.makeTimerSource(queue: queue)
        // Position ticks ~2 Hz so remotes stay in sync without flooding.
        t.schedule(deadline: .now() + 0.5, repeating: 0.5)
        t.setEventHandler { [weak self] in self?.pushStatus() }
        t.resume()
        statusTimer = t
    }

    private func pushStatus() {
        guard let status = statusProvider?() else { return }
        for (_, c) in connections where c.isWebSocket {
            c.sendWebSocketJSON(status)
        }
    }

    // MARK: - Helpers

    private static func webSocketAccept(_ key: String) -> String {
        let magic = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        let digest = Insecure.SHA1.hash(data: Data((key + magic).utf8))
        return Data(digest).base64EncodedString()
    }

    private static func jsonString(_ data: Data, key: String) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return obj[key] as? String
    }

    static func lanIPv4Addresses() -> [String] {
        var addresses: [String] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return addresses }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let iface = ptr.pointee
            guard iface.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: iface.ifa_name)
            if name.hasPrefix("lo") { continue }
            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let addrLen = socklen_t(iface.ifa_addr.pointee.sa_len)
            guard getnameinfo(iface.ifa_addr, addrLen, &hostname, socklen_t(hostname.count),
                              nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let ip = String(cString: hostname)
            if isPrivateIPv4(ip) { addresses.append(ip) }
        }
        return Array(Set(addresses)).sorted()
    }

    static func isPrivateIPv4(_ ip: String) -> Bool {
        let parts = ip.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 4 else { return false }
        if parts[0] == 10 { return true }
        if parts[0] == 172, (16...31).contains(parts[1]) { return true }
        if parts[0] == 192, parts[1] == 168 { return true }
        return false
    }
}

// MARK: - Connection

private final class Connection: @unchecked Sendable {
    private let nw: NWConnection
    private weak var server: CinemaLinkServer?
    private let queue: DispatchQueue
    private var buffer = Data()
    private(set) var isWebSocket = false
    private var closed = false

    init(nw: NWConnection, server: CinemaLinkServer, queue: DispatchQueue) {
        self.nw = nw
        self.server = server
        self.queue = queue
    }

    func start() {
        nw.stateUpdateHandler = { [weak self] state in
            if case .failed = state { self?.close() }
            if case .cancelled = state { self?.close() }
        }
        nw.start(queue: queue)
        receiveMore()
    }

    func close() {
        guard !closed else { return }
        closed = true
        nw.cancel()
        server?.remove(self)
    }

    private func receiveMore() {
        nw.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self, !self.closed else { return }
            if let data, !data.isEmpty {
                if self.isWebSocket {
                    self.handleWebSocketFrames(data)
                } else {
                    self.buffer.append(data)
                    self.tryParseHTTP()
                }
            }
            if isComplete || error != nil {
                self.close()
                return
            }
            self.receiveMore()
        }
    }

    private func tryParseHTTP() {
        guard let range = buffer.range(of: Data("\r\n\r\n".utf8)) else { return }
        let headerData = buffer.subdata(in: buffer.startIndex..<range.lowerBound)
        guard let headerText = String(data: headerData, encoding: .utf8) else { close(); return }
        let lines = headerText.split(whereSeparator: \.isNewline).map(String.init)
        guard let requestLine = lines.first else { close(); return }
        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else { close(); return }
        let method = String(parts[0]).uppercased()
        let target = String(parts[1])
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            if let colon = line.firstIndex(of: ":") {
                let name = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
                let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                headers[name] = value
            }
        }
        let contentLength = Int(headers["content-length"] ?? "0") ?? 0
        let bodyStart = range.upperBound
        let available = buffer.count - buffer.distance(from: buffer.startIndex, to: bodyStart)
        guard available >= contentLength else { return }
        let body = buffer.subdata(in: bodyStart..<(buffer.index(bodyStart, offsetBy: contentLength)))
        buffer.removeSubrange(buffer.startIndex..<buffer.index(bodyStart, offsetBy: contentLength))

        let req = HTTPRequest(method: method, target: target, headers: headers, body: body)
        server?.handleHTTP(self, request: req)
    }

    func respond(status: Int, body: String, contentType: String) {
        respondData(status: status, data: Data(body.utf8), contentType: contentType)
    }

    func respondData(status: Int, data: Data, contentType: String) {
        let reason: String
        switch status {
        case 200: reason = "OK"
        case 400: reason = "Bad Request"
        case 401: reason = "Unauthorized"
        case 404: reason = "Not Found"
        default: reason = "Error"
        }
        var response = "HTTP/1.1 \(status) \(reason)\r\n"
        response += "Content-Type: \(contentType)\r\n"
        response += "Content-Length: \(data.count)\r\n"
        response += "Connection: close\r\n"
        response += "Access-Control-Allow-Origin: *\r\n"
        response += "Cache-Control: no-store\r\n"
        response += "\r\n"
        var payload = Data(response.utf8)
        payload.append(data)
        nw.send(content: payload, completion: .contentProcessed { [weak self] _ in self?.close() })
    }

    func upgradeToWebSocket(acceptKey: String) {
        var response = "HTTP/1.1 101 Switching Protocols\r\n"
        response += "Upgrade: websocket\r\n"
        response += "Connection: Upgrade\r\n"
        response += "Sec-WebSocket-Accept: \(acceptKey)\r\n"
        response += "\r\n"
        isWebSocket = true
        nw.send(content: Data(response.utf8), completion: .contentProcessed { _ in })
    }

    func sendWebSocketJSON(_ status: CinemaLinkStatus) {
        guard isWebSocket, !closed, let data = try? status.jsonData() else { return }
        nw.send(content: Self.encodeTextFrame(data), completion: .contentProcessed { _ in })
    }

    private func handleWebSocketFrames(_ data: Data) {
        buffer.append(data)
        while let frame = Self.decodeFrame(&buffer) {
            switch frame.opcode {
            case 0x1: // text
                server?.handleWebSocketMessage(frame.payload)
            case 0x8: // close
                close()
                return
            case 0x9: // ping → pong
                nw.send(content: Self.encodeFrame(opcode: 0xA, payload: frame.payload),
                        completion: .contentProcessed { _ in })
            default:
                break
            }
        }
    }

    // MARK: WebSocket framing (text / close / ping / pong)

    private struct WSFrame {
        var opcode: UInt8
        var payload: Data
    }

    private static func encodeTextFrame(_ payload: Data) -> Data {
        encodeFrame(opcode: 0x1, payload: payload)
    }

    private static func encodeFrame(opcode: UInt8, payload: Data) -> Data {
        var out = Data()
        out.append(0x80 | (opcode & 0x0F)) // FIN + opcode
        let len = payload.count
        if len < 126 {
            out.append(UInt8(len))
        } else if len <= Int(UInt16.max) {
            out.append(126)
            out.append(UInt8((len >> 8) & 0xFF))
            out.append(UInt8(len & 0xFF))
        } else {
            out.append(127)
            var n = UInt64(len).bigEndian
            withUnsafeBytes(of: &n) { out.append(contentsOf: $0) }
        }
        out.append(payload)
        return out
    }

    private static func decodeFrame(_ buffer: inout Data) -> WSFrame? {
        guard buffer.count >= 2 else { return nil }
        let b0 = buffer[buffer.startIndex]
        let b1 = buffer[buffer.index(after: buffer.startIndex)]
        let opcode = b0 & 0x0F
        let masked = (b1 & 0x80) != 0
        var len = Int(b1 & 0x7F)
        var offset = 2
        if len == 126 {
            guard buffer.count >= 4 else { return nil }
            len = (Int(buffer[buffer.startIndex + 2]) << 8) | Int(buffer[buffer.startIndex + 3])
            offset = 4
        } else if len == 127 {
            guard buffer.count >= 10 else { return nil }
            len = 0
            for i in 0..<8 { len = (len << 8) | Int(buffer[buffer.startIndex + 2 + i]) }
            offset = 10
        }
        let maskLen = masked ? 4 : 0
        guard buffer.count >= offset + maskLen + len else { return nil }
        var payload = Data(buffer[(buffer.startIndex + offset + maskLen)..<(buffer.startIndex + offset + maskLen + len)])
        if masked {
            let mask = Array(buffer[(buffer.startIndex + offset)..<(buffer.startIndex + offset + 4)])
            for i in 0..<payload.count { payload[i] ^= mask[i % 4] }
        }
        buffer.removeSubrange(buffer.startIndex..<(buffer.startIndex + offset + maskLen + len))
        return WSFrame(opcode: opcode, payload: payload)
    }
}

// MARK: - HTTP request

private struct HTTPRequest {
    var method: String
    var target: String
    var headers: [String: String]
    var body: Data

    var pathOnly: String {
        if let q = target.firstIndex(of: "?") { return String(target[..<q]) }
        return target
    }

    var query: [String: String] {
        guard let q = target.firstIndex(of: "?") else { return [:] }
        let qs = String(target[target.index(after: q)...])
        var out: [String: String] = [:]
        for pair in qs.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard let k = kv.first else { continue }
            let v = kv.count > 1 ? kv[1].removingPercentEncoding ?? kv[1] : ""
            out[k] = v
        }
        return out
    }

    func header(_ name: String) -> String? { headers[name.lowercased()] }

    var isWebSocketUpgrade: Bool {
        headers["upgrade"]?.lowercased() == "websocket"
            && (headers["connection"]?.lowercased().contains("upgrade") ?? false)
    }
}
