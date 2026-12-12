import Foundation
import XCTest
@testable import HumanTyperCore

final class ServerTests: XCTestCase {
    private func request(
        port: UInt16,
        method: String,
        path: String,
        body: Data? = nil
    ) throws -> (statusCode: Int, data: Data) {
        let url = URL(string: "http://127.0.0.1:\(port)\(path)")!
        var req = URLRequest(url: url, timeoutInterval: 3.0)
        req.httpMethod = method
        if let body = body {
            req.httpBody = body
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let sem = DispatchSemaphore(value: 0)
        var outStatus = 0
        var outData = Data()
        var outError: Error?

        let task = URLSession.shared.dataTask(with: req) { data, response, error in
            outError = error
            outStatus = (response as? HTTPURLResponse)?.statusCode ?? 0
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
        return (outStatus, outData)
    }

    func testSendWithProfileDoesNotDeadlockAndSupportsPauseStop() throws {
        let port: UInt16 = 18791
        let server = try HumanTyperServer(port: port, defaultLayout: .us, showQR: false)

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
}
