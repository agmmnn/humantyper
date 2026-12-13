import Darwin
import Foundation
import Network

private struct SendRequestPayload: Decodable {
    let text: String
    let profile: String?
    let layout: String?
    let wpm: Double?
    let typoRate: Double?
    let rolloverRate: Double?
    let thinkFactor: Double?
    let delay: Double?
    let safetyGuard: Bool?
}

private struct CalibrateRequestPayload: Decodable {
    let name: String?
    let description: String?
    let save: Bool?
    let samples: [CalibrationKeyEvent]
}

private struct StatusPayload: Encodable {
    let typing: Bool
    let paused: Bool
    let accessibility: Bool
    let completed: Int
    let total: Int
    let lastError: String?
    let detectedLayout: String
    let activeProfile: String
}

private struct SendResponsePayload: Encodable {
    let ok: Bool
    let totalEvents: Int
    let totalKeystrokes: Int
    let estimatedSeconds: Double
    let stats: ScheduleStats
}

public final class HumanTyperServer {
    private let port: UInt16
    private let defaultLayout: KeyboardLayoutKind?
    private let showQR: Bool
    private let webRootURL: URL?
    private let listener: NWListener
    private let networkQueue = DispatchQueue(label: "humantyper.server.network", qos: .userInitiated)
    private let typingQueue = DispatchQueue(label: "humantyper.server.typing", qos: .userInteractive)

    private let stateLock = NSLock()
    private var isTyping = false
    private var completedEvents = 0
    private var totalEvents = 0
    private var lastError: String? = nil
    private var activeControl: DispatchControl? = nil
    private var activeProfileName: String

    public static var defaultWebRootDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("humantyper", isDirectory: true)
            .appendingPathComponent("www", isDirectory: true)
    }

    public static func resolveWebRoot(_ url: URL) -> URL? {
        let resolved = url.resolvingSymlinksInPath().standardizedFileURL
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDir), isDir.boolValue else {
            return nil
        }
        return resolved
    }

    public init(
        port: UInt16 = 8765,
        defaultLayout: KeyboardLayoutKind? = nil,
        defaultProfile: TypingProfile? = nil,
        showQR: Bool = true,
        webRoot: URL? = nil,
        autoDiscoverWebRoot: Bool = true
    ) throws {
        self.port = port
        self.defaultLayout = defaultLayout
        self.showQR = showQR
        self.activeProfileName = defaultProfile?.name ?? ProfileStore.loadDefaultProfile().name
        if let explicit = webRoot {
            self.webRootURL = Self.resolveWebRoot(explicit)
        } else if autoDiscoverWebRoot {
            self.webRootURL = Self.resolveWebRoot(Self.defaultWebRootDirectory)
        } else {
            self.webRootURL = nil
        }

        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            throw NSError(
                domain: "HumanTyperServer",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Invalid port: \(port)"]
            )
        }
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        self.listener = try NWListener(using: params, on: nwPort)
    }

    public func start() {
        startBackground(printBanner: true)
        dispatchMain()
    }

    public func startBackground(printBanner: Bool = false, onReady: (() -> Void)? = nil) {
        listener.stateUpdateHandler = { [weak self] state in
            guard let self = self else { return }
            switch state {
            case .ready:
                if printBanner {
                    self.printStartupBanner()
                }
                onReady?()
            case .failed(let err):
                fputs("Server error: \(err)\n", stderr)
                if printBanner {
                    exit(1)
                }
            default:
                break
            }
        }

        listener.newConnectionHandler = { [weak self] conn in
            self?.handleConnection(conn)
        }

        listener.start(queue: networkQueue)
    }

    public func stop() {
        stateLock.lock()
        activeControl?.cancel(reason: "Server stopped")
        stateLock.unlock()
        listener.cancel()
    }

    private func printStartupBanner() {
        let hostName = ProcessInfo.processInfo.hostName
        let ips = Self.localIPv4Addresses()
        let trusted = EventDispatcher.checkAccessibilityPermission(prompt: false)
        let detected = defaultLayout ?? InputSourceDetector.detectLayout()

        print("HumanTyper Studio running on port \(port)")
        print("  Local    : http://localhost:\(port)")
        for ip in ips {
            print("  LAN      : http://\(ip):\(port)")
        }
        print("  Bonjour  : http://\(hostName):\(port)")
        print("  Layout   : \(detected.rawValue)\(defaultLayout == nil ? " (auto-detected)" : "")")
        print("  Profile  : \(activeProfileName)")
        if let root = webRootURL {
            print("  Web Root : \(root.path)")
        }
        print("  Access   : \(trusted ? "Granted" : "Missing — run `humantyper --open-settings`")")

        if showQR && isatty(STDOUT_FILENO) != 0, let lanIP = ips.first {
            let url = "http://\(lanIP):\(port)"
            if let qr = QRCode.renderTerminal(for: url) {
                print("\nScan from your phone (same Wi-Fi):\n\(qr)\n")
            }
        }
        print("Press Ctrl+C to stop.")
        fflush(stdout)
    }

    private func handleConnection(_ conn: NWConnection) {
        conn.start(queue: networkQueue)
        receiveHTTPRequest(on: conn, buffer: Data())
    }

    private func receiveHTTPRequest(on conn: NWConnection, buffer: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self = self else { return }
            if error != nil {
                conn.cancel()
                return
            }

            var acc = buffer
            if let data = data {
                acc.append(data)
            }

            let delimiter = Data("\r\n\r\n".utf8)
            if let headerRange = acc.range(of: delimiter) {
                let headerData = acc[..<headerRange.lowerBound]
                let bodyStart = headerRange.upperBound
                let headerText = String(data: headerData, encoding: .utf8) ?? ""
                let contentLength = Self.parseContentLength(from: headerText)
                let currentBodyCount = acc.endIndex - bodyStart

                if currentBodyCount >= contentLength {
                    let bodyData = acc[bodyStart..<(bodyStart + contentLength)]
                    self.routeRequest(headerText: headerText, body: Data(bodyData), on: conn)
                    return
                }
            }

            if isComplete || acc.count > 4_000_000 {
                conn.cancel()
                return
            }

            self.receiveHTTPRequest(on: conn, buffer: acc)
        }
    }

    private static func parseContentLength(from headerText: String) -> Int {
        for line in headerText.split(separator: "\r\n") {
            let lower = line.lowercased()
            if lower.hasPrefix("content-length:") {
                let val = line.dropFirst("content-length:".count).trimmingCharacters(in: .whitespaces)
                return Int(val) ?? 0
            }
        }
        return 0
    }

    private func routeRequest(headerText: String, body: Data, on conn: NWConnection) {
        let firstLine = headerText.split(separator: "\r\n").first.map(String.init) ?? ""
        let parts = firstLine.split(separator: " ")
        guard parts.count >= 2 else {
            sendError(on: conn, status: "400 Bad Request", message: "Bad Request")
            return
        }

        let method = String(parts[0])
        let rawPath = String(parts[1])
        let path = rawPath.split(separator: "?").first.map(String.init) ?? rawPath

        if method == "OPTIONS" {
            sendResponse(on: conn, status: "204 No Content", contentType: "text/plain", body: Data())
            return
        }

        if method == "DELETE", path.hasPrefix("/api/profiles/") {
            let name = String(path.dropFirst("/api/profiles/".count)).removingPercentEncoding ?? ""
            handleDeleteProfile(name: name, on: conn)
            return
        }

        switch (method, path) {
        case ("GET", "/"), ("GET", "/index.html"):
            sendResponse(on: conn, status: "200 OK", contentType: "text/html; charset=utf-8", body: Data(StudioUI.html.utf8))

        case ("GET", "/manifest.json"):
            sendResponse(on: conn, status: "200 OK", contentType: "application/manifest+json; charset=utf-8", body: Data(StudioUI.manifestJSON.utf8))

        case ("GET", "/icon.svg"):
            sendResponse(on: conn, status: "200 OK", contentType: "image/svg+xml", body: Data(StudioUI.iconSVG.utf8))

        case ("GET", "/icon.png"), ("GET", "/apple-touch-icon.png"), ("GET", "/favicon.ico"):
            sendResponse(on: conn, status: "200 OK", contentType: "image/png", body: LogoData.pngData)

        case ("GET", "/api/status"):
            sendJSON(on: conn, status: "200 OK", value: currentStatus())

        case ("GET", "/api/profiles"):
            sendJSON(on: conn, status: "200 OK", value: ProfileStore.listAll())

        case ("POST", "/api/preview"):
            handlePreviewRequest(body: body, on: conn)

        case ("POST", "/api/send"):
            handleSendRequest(body: body, on: conn)

        case ("POST", "/api/pause"):
            stateLock.lock()
            activeControl?.pause()
            stateLock.unlock()
            sendResponse(on: conn, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))

        case ("POST", "/api/resume"):
            stateLock.lock()
            activeControl?.resume()
            stateLock.unlock()
            sendResponse(on: conn, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))

        case ("POST", "/api/stop"):
            stateLock.lock()
            activeControl?.cancel(reason: "Stopped by user")
            stateLock.unlock()
            sendResponse(on: conn, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))

        case ("POST", "/api/calibrate"):
            handleCalibrateRequest(body: body, on: conn)

        case ("POST", "/api/profiles/import"):
            handleImportProfile(body: body, on: conn)

        default:
            if (method == "GET" || method == "HEAD"),
               !path.hasPrefix("/api/"),
               webRootURL != nil {
                handleStaticFile(rawPath: rawPath, headOnly: method == "HEAD", on: conn)
            } else {
                sendError(on: conn, status: "404 Not Found", message: "Not Found")
            }
        }
    }

    private func handleStaticFile(rawPath: String, headOnly: Bool, on conn: NWConnection) {
        guard let rootURL = webRootURL else {
            sendError(on: conn, status: "404 Not Found", message: "Not Found")
            return
        }

        let pathPart: String
        let queryPart: String?
        if let qIdx = rawPath.firstIndex(of: "?") {
            pathPart = String(rawPath[..<qIdx])
            queryPart = String(rawPath[rawPath.index(after: qIdx)...])
        } else {
            pathPart = rawPath
            queryPart = nil
        }

        guard let decoded = pathPart.removingPercentEncoding,
              !decoded.contains("\0") else {
            sendError(on: conn, status: "400 Bad Request", message: "Invalid path")
            return
        }

        let trimmed = decoded.hasPrefix("/") ? String(decoded.dropFirst()) : decoded
        guard !trimmed.isEmpty else {
            sendError(on: conn, status: "404 Not Found", message: "Not Found")
            return
        }

        // Block dotfiles/hidden segments (e.g. .git, .env, .DS_Store) and raw traversal segments
        let segments = trimmed.split(separator: "/", omittingEmptySubsequences: true)
        for seg in segments {
            if seg == ".." || seg == "." || seg.hasPrefix(".") {
                sendError(on: conn, status: "403 Forbidden", message: "Forbidden")
                return
            }
        }

        let rootPrefix = rootURL.path.hasSuffix("/") ? rootURL.path : rootURL.path + "/"
        var targetURL = rootURL.appendingPathComponent(trimmed).resolvingSymlinksInPath().standardizedFileURL

        guard targetURL.path == rootURL.path || targetURL.path.hasPrefix(rootPrefix) else {
            sendError(on: conn, status: "403 Forbidden", message: "Forbidden")
            return
        }

        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: targetURL.path, isDirectory: &isDir) else {
            sendError(on: conn, status: "404 Not Found", message: "Not Found")
            return
        }

        if isDir.boolValue {
            if !pathPart.hasSuffix("/") {
                let location = pathPart + "/" + (queryPart.map { "?\($0)" } ?? "")
                sendRedirect(on: conn, location: location)
                return
            }
            targetURL = targetURL.appendingPathComponent("index.html").resolvingSymlinksInPath().standardizedFileURL
            guard targetURL.path.hasPrefix(rootPrefix),
                  FileManager.default.fileExists(atPath: targetURL.path, isDirectory: &isDir),
                  !isDir.boolValue else {
                sendError(on: conn, status: "404 Not Found", message: "Not Found")
                return
            }
        }

        let maxStaticBytes = 50 * 1024 * 1024
        if let attrs = try? FileManager.default.attributesOfItem(atPath: targetURL.path),
           let fileSize = attrs[.size] as? Int,
           fileSize > maxStaticBytes {
            sendError(on: conn, status: "413 Payload Too Large", message: "File exceeds 50 MB limit")
            return
        }

        guard let data = try? Data(contentsOf: targetURL) else {
            sendError(on: conn, status: "500 Internal Server Error", message: "Failed to read file")
            return
        }

        let mime = Self.mimeType(forPathExtension: targetURL.pathExtension)
        sendResponse(on: conn, status: "200 OK", contentType: mime, body: data, headOnly: headOnly)
    }

    private static func mimeType(forPathExtension ext: String) -> String {
        switch ext.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "json", "map": return "application/json; charset=utf-8"
        case "js", "mjs":   return "application/javascript; charset=utf-8"
        case "css":         return "text/css; charset=utf-8"
        case "svg":         return "image/svg+xml"
        case "png":         return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "webp":        return "image/webp"
        case "gif":         return "image/gif"
        case "ico":         return "image/x-icon"
        case "woff2":       return "font/woff2"
        case "woff":        return "font/woff"
        case "txt", "md":   return "text/plain; charset=utf-8"
        case "csv":         return "text/csv; charset=utf-8"
        case "xml":         return "application/xml; charset=utf-8"
        case "wasm":        return "application/wasm"
        default:            return "application/octet-stream"
        }
    }

    private func currentStatus() -> StatusPayload {
        stateLock.lock()
        let typing = isTyping
        let paused = activeControl?.isPaused ?? false
        let done = completedEvents
        let total = totalEvents
        let err = lastError
        let prof = activeProfileName
        stateLock.unlock()

        let detected = defaultLayout ?? InputSourceDetector.detectLayout()
        return StatusPayload(
            typing: typing,
            paused: paused,
            accessibility: EventDispatcher.checkAccessibilityPermission(prompt: false),
            completed: done,
            total: total,
            lastError: err,
            detectedLayout: detected.rawValue,
            activeProfile: prof
        )
    }

    private func buildConfig(from req: SendRequestPayload) -> TypingConfig {
        let resolvedLayout: KeyboardLayoutKind
        if let raw = req.layout?.lowercased(), raw != "auto", let explicit = KeyboardLayoutKind(rawValue: raw) {
            resolvedLayout = explicit
        } else {
            resolvedLayout = defaultLayout ?? InputSourceDetector.detectLayout()
        }

        let resolvedProfile: TypingProfile
        if let requestedName = req.profile, !requestedName.isEmpty,
           let loaded = try? ProfileStore.load(namedOrPath: requestedName) {
            resolvedProfile = loaded
        } else {
            resolvedProfile = ProfileStore.loadDefaultProfile()
        }

        return TypingConfig(
            targetWPM: req.wpm.map { max(15, min(200, $0)) },
            rolloverRate: req.rolloverRate.map { max(0, min(1, $0)) },
            typoRate: req.typoRate.map { max(0, min(0.25, $0)) },
            layout: resolvedLayout,
            thinkFactor: req.thinkFactor.map { max(0, min(3, $0)) },
            profile: resolvedProfile,
            seed: nil
        )
    }

    private func handlePreviewRequest(body: Data, on conn: NWConnection) {
        guard let req = try? JSONDecoder().decode(SendRequestPayload.self, from: body) else {
            sendError(on: conn, status: "400 Bad Request", message: "Invalid JSON payload")
            return
        }
        guard !req.text.isEmpty else {
            sendError(on: conn, status: "400 Bad Request", message: "Text cannot be empty")
            return
        }
        let config = buildConfig(from: req)
        let schedule = TypingScheduler(config: config).generate(for: req.text)
        sendJSON(on: conn, status: "200 OK", value: schedule.stats)
    }

    private func handleSendRequest(body: Data, on conn: NWConnection) {
        guard let req = try? JSONDecoder().decode(SendRequestPayload.self, from: body) else {
            sendError(on: conn, status: "400 Bad Request", message: "Invalid JSON payload")
            return
        }
        guard !req.text.isEmpty else {
            sendError(on: conn, status: "400 Bad Request", message: "Text cannot be empty")
            return
        }

        let control = DispatchControl()
        stateLock.lock()
        if isTyping {
            stateLock.unlock()
            sendError(on: conn, status: "409 Conflict", message: "A typing job is already in progress")
            return
        }
        isTyping = true
        completedEvents = 0
        totalEvents = 0
        lastError = nil
        activeControl = control
        stateLock.unlock()

        let config = buildConfig(from: req)
        let schedule = TypingScheduler(config: config).generate(for: req.text)
        let delaySec = max(0, min(15, req.delay ?? 0.0))
        let useSafety = req.safetyGuard ?? true

        stateLock.lock()
        totalEvents = schedule.stats.totalEvents
        if let profName = config.profile?.name {
            activeProfileName = profName
        }
        let cancelledDuringSetup = control.isCancelled
        if cancelledDuringSetup {
            isTyping = false
            activeControl = nil
        }
        stateLock.unlock()

        if !cancelledDuringSetup {
            typingQueue.async { [weak self] in
                guard let self = self else { return }
                if delaySec > 0 {
                    let targetNs = DispatchTime.now().uptimeNanoseconds &+ UInt64(delaySec * 1_000_000_000.0)
                    while DispatchTime.now().uptimeNanoseconds < targetNs {
                        if control.isCancelled { break }
                        usleep(20_000)
                    }
                }

                if !control.isCancelled {
                    let dispatcher = EventDispatcher()
                    let guardObj = useSafety ? SafetyGuard(stopOnEscape: true, stopOnAppSwitch: true) : nil
                    do {
                        try dispatcher.dispatch(schedule, control: control, safetyGuard: guardObj) { done, total in
                            self.stateLock.lock()
                            self.completedEvents = done
                            self.totalEvents = total
                            self.stateLock.unlock()
                        }
                    } catch DispatchError.cancelled(let reason) {
                        if reason != "Stopped by user" {
                            self.stateLock.lock()
                            self.lastError = reason
                            self.stateLock.unlock()
                        }
                    } catch {
                        self.stateLock.lock()
                        self.lastError = "\(error)"
                        self.stateLock.unlock()
                    }
                }

                self.stateLock.lock()
                self.isTyping = false
                self.activeControl = nil
                self.stateLock.unlock()
            }
        }

        let resp = SendResponsePayload(
            ok: true,
            totalEvents: schedule.stats.totalEvents,
            totalKeystrokes: schedule.stats.totalKeystrokes,
            estimatedSeconds: (schedule.stats.durationMs / 1000.0) + delaySec,
            stats: schedule.stats
        )
        sendJSON(on: conn, status: "200 OK", value: resp)
    }

    private func handleCalibrateRequest(body: Data, on conn: NWConnection) {
        guard let req = try? JSONDecoder().decode(CalibrateRequestPayload.self, from: body) else {
            sendError(on: conn, status: "400 Bad Request", message: "Invalid calibration payload")
            return
        }
        guard req.samples.count >= 20 else {
            sendError(on: conn, status: "400 Bad Request", message: "Need at least 20 keystroke events to calibrate")
            return
        }

        let profile = ProfileCalibrator.extract(
            fromWebSamples: req.samples,
            name: req.name ?? "personal",
            description: req.description
        )
        if req.save ?? true {
            do {
                _ = try ProfileStore.save(profile)
                stateLock.lock()
                activeProfileName = profile.name
                stateLock.unlock()
            } catch {
                sendError(on: conn, status: "500 Internal Server Error", message: "Failed to save profile: \(error)")
                return
            }
        }
        sendJSON(on: conn, status: "200 OK", value: profile)
    }

    private func handleImportProfile(body: Data, on conn: NWConnection) {
        guard let profile = try? JSONDecoder().decode(TypingProfile.self, from: body) else {
            sendError(on: conn, status: "400 Bad Request", message: "Invalid TypingProfile JSON")
            return
        }
        do {
            _ = try ProfileStore.save(profile)
            sendJSON(on: conn, status: "200 OK", value: profile)
        } catch {
            sendError(on: conn, status: "500 Internal Server Error", message: "Could not save profile: \(error)")
        }
    }

    private func handleDeleteProfile(name: String, on conn: NWConnection) {
        do {
            try ProfileStore.delete(named: name)
            sendResponse(on: conn, status: "200 OK", contentType: "application/json", body: Data("{\"ok\":true}".utf8))
        } catch {
            sendError(on: conn, status: "404 Not Found", message: error.localizedDescription)
        }
    }

    private func sendError(on conn: NWConnection, status: String, message: String) {
        let payload = ["error": message]
        sendJSON(on: conn, status: status, value: payload)
    }

    private func sendJSON<T: Encodable>(on conn: NWConnection, status: String, value: T) {
        let data = (try? JSONEncoder().encode(value)) ?? Data("{}".utf8)
        sendResponse(on: conn, status: status, contentType: "application/json; charset=utf-8", body: data)
    }

    private func sendRedirect(on conn: NWConnection, location: String) {
        let header = """
        HTTP/1.1 302 Found\r
        Location: \(location)\r
        Content-Length: 0\r
        Cache-Control: no-store\r
        Connection: close\r
        \r\n
        """
        conn.send(content: Data(header.utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in
            conn.cancel()
        })
    }

    private func sendResponse(on conn: NWConnection, status: String, contentType: String, body: Data, headOnly: Bool = false) {
        let header = """
        HTTP/1.1 \(status)\r
        Content-Type: \(contentType)\r
        Content-Length: \(body.count)\r
        Access-Control-Allow-Origin: *\r
        Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS\r
        Access-Control-Allow-Headers: Content-Type\r
        Cache-Control: no-store\r
        Connection: close\r
        \r\n
        """
        var responseData = Data(header.utf8)
        if !headOnly {
            responseData.append(body)
        }
        conn.send(content: responseData, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in
            conn.cancel()
        })
    }

    public static func localIPv4Addresses() -> [String] {
        var result: [String] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return result }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0
            if isUp && !isLoopback, let addr = current.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST) == 0 {
                    let ip = String(cString: hostname)
                    if !result.contains(ip) {
                        result.append(ip)
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return result
    }
}
