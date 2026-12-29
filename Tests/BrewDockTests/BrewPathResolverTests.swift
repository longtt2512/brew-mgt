import Foundation
import Testing
@testable import BrewDock

@MainActor
@Test
func resolvesAppleSiliconBrewBeforeIntelPath() async throws {
    let resolver = BrewPathResolver(
        isExecutableFile: { path in
            path == "/opt/homebrew/bin/brew" || path == "/usr/local/bin/brew"
        },
        envProbe: { false }
    )

    let executable = try await resolver.resolve()

    #expect(executable.executableURL.path == "/opt/homebrew/bin/brew")
    #expect(executable.prefixArguments.isEmpty)
}

@MainActor
@Test
func resolvesIntelBrewWhenAppleSiliconPathIsMissing() async throws {
    let resolver = BrewPathResolver(
        isExecutableFile: { path in
            path == "/usr/local/bin/brew"
        },
        envProbe: { false }
    )

    let executable = try await resolver.resolve()

    #expect(executable.executableURL.path == "/usr/local/bin/brew")
    #expect(executable.prefixArguments.isEmpty)
}

@MainActor
@Test
func fallsBackToUsrBinEnvBrew() async throws {
    let resolver = BrewPathResolver(
        isExecutableFile: { path in
            path == "/usr/bin/env"
        },
        envProbe: { true }
    )

    let executable = try await resolver.resolve()

    #expect(executable.executableURL.path == "/usr/bin/env")
    #expect(executable.prefixArguments == ["brew"])
    #expect(executable.displayPath == "/usr/bin/env brew")
}

@MainActor
@Test
func throwsTypedErrorWhenBrewIsMissing() async {
    let resolver = BrewPathResolver(
        isExecutableFile: { _ in false },
        envProbe: { false }
    )

    do {
        _ = try await resolver.resolve()
        Issue.record("Expected brewNotFound")
    } catch BrewCommandError.brewNotFound(let checkedPaths) {
        #expect(checkedPaths == ["/opt/homebrew/bin/brew", "/usr/local/bin/brew", "/usr/bin/env brew"])
    } catch {
        Issue.record("Unexpected error: \(error)")
    }
}
