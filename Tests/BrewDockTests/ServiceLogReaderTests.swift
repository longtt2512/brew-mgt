import Foundation
import Testing
@testable import BrewDock

@Test
func readsTailOfLogAndDetectsHints() async throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let logURL = directory.appendingPathComponent("service.log")
    let lines = (1...120).map { "line \($0)" } + [
        "Permission denied while opening tunnel socket",
        "Address already in use"
    ]
    try lines.joined(separator: "\n").write(to: logURL, atomically: true, encoding: .utf8)

    let snapshot = try await ServiceLogReader.readSnapshot(
        serviceName: "cloudflared",
        path: logURL.path,
        maxLines: 100,
        maxBytes: 64_000
    )

    #expect(snapshot.serviceName == "cloudflared")
    #expect(snapshot.path == logURL.path)
    let returnedLines = snapshot.content.components(separatedBy: .newlines)
    #expect(snapshot.lineCount == 100)
    #expect(returnedLines.first == "line 23")
    #expect(!returnedLines.contains("line 1"))
    #expect(snapshot.hints.map(\.kind).contains(.permissionDenied))
    #expect(snapshot.hints.map(\.kind).contains(.addressInUse))
}

@Test
func rejectsRelativeLogPath() async throws {
    do {
        _ = try await ServiceLogReader.readSnapshot(serviceName: "redis", path: "relative.log")
        Issue.record("Expected invalid path error")
    } catch ServiceLogReaderError.invalidPath(let path) {
        #expect(path == "relative.log")
    } catch {
        Issue.record("Unexpected error: \(error)")
    }
}
