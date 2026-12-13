import Foundation
import XCTest
@testable import HumanTyperCore

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

final class ServerTests: XCTestCase {
    private func request(
        port: UInt16,
        method: String,
        path: String,
        body: Data? = nil,
        followRedirects: Bool = true
    ) throws -> (statusCode: Int, headers: [AnyHashable: Any], data: Data) {
        let url = URL(string: "http://127.0.0.1:\(port)\(path)")!
        var req = URLRequest(url: url, timeoutInterval: 3.0)
        req.httpMethod = method
        if let body = body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let sem = DispatchSemaphore(value: 0)
        var outStatus = 0
        var outHeaders: [AnyHashable: Any] = [:]
        var outData = Data()
        var outError: Error?

        let session: URLSession
        if followRedirects {
            session = URLSession.shared
        } else {
            session = URLSession(configuration: .ephemeral, delegate: NoRedirectDelegate(), delegateQueue: nil)
        }
        defer {
            if !followRedirects {
                session.invalidateAndCancel()
            }
        }

        let task = session.dataTask(with: req) { data, response, error in
            outError = error
            if let http = response as? HTTPURLResponse {
                outStatus = http.statusCode
                outHeaders = http.allHeaderFields
            }
            outData = data ?? Data()
            sem.signal()
        }
        task.resume()

        let waitResult = sem.wait(timeout: .now() + 4.0)
        if waitResult == .timedOut {
            task.cancel()
            throw NSError(domain: "ServerTests", code: -1, userInfo: [NSLocalizedDescriptionKey: "HTTP request \(method) \(path) timed out (possible server deadlock)"])
        }
        if let err = outError {
            throw err
        }
        return (outStatus, outHeaders, outData)
    }

    func testSendWithProfileDoesNotDeadlockAndSupportsPauseStop() throws {
        let port: UInt16 = 18791
        let server = try HumanTyperServer(port: port, defaultLayout: .us, showQR: false, autoDiscoverWebRoot: false)

        let readyExp = expectation(description: "server ready")
        server.startBackground(printBanner: false) {
            readyExp.fulfill()
        }
        wait(for: [readyExp], timeout: 3.0)
        defer { server.stop() }

        // 1. POST /api/send with an explicit profile name (previously caused re-entrant stateLock deadlock)
        // Use a 5s delay so we cancel cleanly without posting any CGEvent to the host OS.
        let sendPayload = """
        {"text":"hello world","profile":"relaxed-dev","layout":"us","delay":5.0}
        """.data(using: .utf8)!

        let sendRes = try request(port: port, method: "POST", path: "/api/send", body: sendPayload)
        XCTAssertEqual(sendRes.statusCode, 200)
        let sendJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: sendRes.data) as? [String: Any])
        XCTAssertEqual(sendJSON["ok"] as? Bool, true)
        XCTAssertGreaterThan(sendJSON["totalKeystrokes"] as? Int ?? 0, 0)

        // 2. Subsequent GET /api/status must respond immediately and show active typing + updated profile
        let statusRes = try request(port: port, method: "GET", path: "/api/status")
        XCTAssertEqual(statusRes.statusCode, 200)
        let statusJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: statusRes.data) as? [String: Any])
        XCTAssertEqual(statusJSON["typing"] as? Bool, true)
        XCTAssertEqual(statusJSON["activeProfile"] as? String, "relaxed-dev")

        // 3. Second concurrent POST /api/send must return 409 Conflict instead of deadlocking
        let conflictRes = try request(port: port, method: "POST", path: "/api/send", body: sendPayload)
        XCTAssertEqual(conflictRes.statusCode, 409)

        // 4. Pause & Stop must respond immediately
        let pauseRes = try request(port: port, method: "POST", path: "/api/pause")
        XCTAssertEqual(pauseRes.statusCode, 200)

        let stopRes = try request(port: port, method: "POST", path: "/api/stop")
        XCTAssertEqual(stopRes.statusCode, 200)

        // Wait briefly for typingQueue worker to observe cancellation during delay loop
        usleep(120_000)
        let afterStopRes = try request(port: port, method: "GET", path: "/api/status")
        XCTAssertEqual(afterStopRes.statusCode, 200)
        let afterStopJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: afterStopRes.data) as? [String: Any])
        XCTAssertEqual(afterStopJSON["typing"] as? Bool, false)
    }

    func testStaticWebRootServesSymlinkedAppsAndBlocksTraversal() throws {
        let fm = FileManager.default
        let tempBase = fm.temporaryDirectory.appendingPathComponent("humantyper-webroot-\(UUID().uuidString)", isDirectory: true)
        let siteDir = tempBase.appendingPathComponent("site", isDirectory: true)
        let appDir = siteDir.appendingPathComponent("tools/companion", isDirectory: true)
        let dataDir = siteDir.appendingPathComponent("data", isDirectory: true)
        let outsideDir = tempBase.appendingPathComponent("outside", isDirectory: true)
        let symlinkRoot = tempBase.appendingPathComponent("www-link")

        try fm.createDirectory(at: appDir, withIntermediateDirectories: true)
        try fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
        try fm.createDirectory(at: outsideDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempBase) }

        try "<h1>Companion App</h1>".write(to: appDir.appendingPathComponent("index.html"), atomically: true, encoding: .utf8)
        try "{\"items\":[\"a\"]}".write(to: appDir.appendingPathComponent("index.json"), atomically: true, encoding: .utf8)
        try "{\"ok\":true}".write(to: dataDir.appendingPathComponent("item.json"), atomically: true, encoding: .utf8)
        try "SECRET=1".write(to: siteDir.appendingPathComponent(".env"), atomically: true, encoding: .utf8)
        try "OUTSIDE_SECRET".write(to: outsideDir.appendingPathComponent("secret.txt"), atomically: true, encoding: .utf8)
        try fm.createSymbolicLink(at: siteDir.appendingPathComponent("escape.txt"), withDestinationURL: outsideDir.appendingPathComponent("secret.txt"))
        try fm.createSymbolicLink(at: symlinkRoot, withDestinationURL: siteDir)

        let port: UInt16 = 18792
        let server = try HumanTyperServer(
            port: port,
            defaultLayout: .us,
            showQR: false,
            webRoot: symlinkRoot,
            autoDiscoverWebRoot: false
        )

        let readyExp = expectation(description: "static server ready")
        server.startBackground(printBanner: false) {
            readyExp.fulfill()
        }
        wait(for: [readyExp], timeout: 3.0)
        defer { server.stop() }

        // Reserved Studio root still wins
        let studioRes = try request(port: port, method: "GET", path: "/")
        XCTAssertEqual(studioRes.statusCode, 200)
        XCTAssertTrue(String(data: studioRes.data, encoding: .utf8)?.contains("HumanTyper") == true)

        // Directory without trailing slash redirects cleanly while preserving query string
        let redirectRes = try request(port: port, method: "GET", path: "/tools/companion?demo=1", followRedirects: false)
        XCTAssertEqual(redirectRes.statusCode, 302)
        XCTAssertEqual(redirectRes.headers["Location"] as? String, "/tools/companion/?demo=1")

        // Directory with trailing slash serves index.html
        let appRes = try request(port: port, method: "GET", path: "/tools/companion/")
        XCTAssertEqual(appRes.statusCode, 200)
        XCTAssertEqual(appRes.headers["Content-Type"] as? String, "text/html; charset=utf-8")
        XCTAssertEqual(String(data: appRes.data, encoding: .utf8), "<h1>Companion App</h1>")

        // Relative JSON assets & HEAD support
        let headRes = try request(port: port, method: "HEAD", path: "/tools/companion/index.json")
        XCTAssertEqual(headRes.statusCode, 200)
        XCTAssertEqual(headRes.headers["Content-Type"] as? String, "application/json; charset=utf-8")
        XCTAssertTrue(headRes.data.isEmpty)

        let dataRes = try request(port: port, method: "GET", path: "/data/item.json")
        XCTAssertEqual(dataRes.statusCode, 200)
        XCTAssertEqual(String(data: dataRes.data, encoding: .utf8), "{\"ok\":true}")

        // Hidden files, symlink escapes, and percent-encoded path traversal must be blocked
        let hiddenRes = try request(port: port, method: "GET", path: "/.env")
        XCTAssertEqual(hiddenRes.statusCode, 403)

        let escapeRes = try request(port: port, method: "GET", path: "/escape.txt")
        XCTAssertEqual(escapeRes.statusCode, 403)

        let traversalRes = try request(port: port, method: "GET", path: "/%2e%2e/outside/secret.txt")
        XCTAssertEqual(traversalRes.statusCode, 403)

        // Unknown /api/* routes still return 404
        let api404 = try request(port: port, method: "GET", path: "/api/nonexistent")
        XCTAssertEqual(api404.statusCode, 404)
    }
}
