import Foundation
import Testing
@testable import BrewDock

@Test
func buildsServiceActionArguments() {
    #expect(BrewServiceAction.start.arguments(serviceName: "redis") == ["services", "start", "redis"])
    #expect(BrewServiceAction.stop.arguments(serviceName: "redis") == ["services", "stop", "redis"])
    #expect(BrewServiceAction.stopKeep.arguments(serviceName: "redis") == ["services", "stop", "--keep", "redis"])
    #expect(BrewServiceAction.restart.arguments(serviceName: "redis") == ["services", "restart", "redis"])
    #expect(BrewServiceAction.kill.arguments(serviceName: "redis") == ["services", "kill", "redis"])
    #expect(BrewServiceAction.cleanup.arguments() == ["services", "cleanup"])
}

@Test
@MainActor
func buildsSudoBrewInvocationWithoutShellString() {
    let executable = BrewExecutable(
        executableURL: URL(filePath: "/opt/homebrew/bin/brew"),
        prefixArguments: [],
        displayPath: "/opt/homebrew/bin/brew"
    )

    let invocation = BrewCommandRunner.invocation(
        for: BrewServiceAction.start.arguments(serviceName: "cloudflared"),
        executable: executable,
        mode: .sudo
    )

    #expect(invocation.executableURL.path == "/usr/bin/sudo")
    #expect(invocation.displayPath == "/usr/bin/sudo")
    #expect(invocation.arguments == ["-n", "/opt/homebrew/bin/brew", "services", "start", "cloudflared"])
}

@Test
@MainActor
func buildsSudoInvocationForEnvResolvedBrew() {
    let executable = BrewExecutable(
        executableURL: URL(filePath: "/usr/bin/env"),
        prefixArguments: ["brew"],
        displayPath: "/usr/bin/env brew"
    )

    let invocation = BrewCommandRunner.invocation(
        for: BrewServiceAction.restart.arguments(serviceName: "redis"),
        executable: executable,
        mode: .sudo
    )

    #expect(invocation.arguments == ["-n", "/usr/bin/env", "brew", "services", "restart", "redis"])
}

@Test
func identifiesDestructiveConfirmationActions() {
    #expect(BrewServiceAction.kill.requiresConfirmation)
    #expect(!BrewServiceAction.stop.requiresConfirmation)
    #expect(!BrewServiceAction.cleanup.requiresServiceName)
}
