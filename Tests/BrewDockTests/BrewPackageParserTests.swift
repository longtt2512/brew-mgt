import Foundation
import Testing
@testable import BrewDock

@Test
func parsesInstalledFormulaeJson() throws {
    let json = """
    {
      "formulae": [
        {
          "name": "git",
          "versions": { "stable": "2.47.0" },
          "installed": [ { "version": "2.44.0", "installed_as_dependency": false } ],
          "pinned": false,
          "outdated": true,
          "dependencies": ["gettext", "pcre2"]
        },
        {
          "name": "gettext",
          "versions": { "stable": "0.22" },
          "installed": [ { "version": "0.21", "installed_as_dependency": true } ],
          "pinned": false,
          "outdated": false,
          "dependencies": []
        }
      ],
      "casks": []
    }
    """
    let packages = try BrewPackageParser.parseInstalledFormulae(Data(json.utf8))

    #expect(packages.count == 2)

    let git = packages.first { $0.name == "git" }
    #expect(git?.kind == .formula)
    #expect(git?.installedVersion == "2.44.0")
    #expect(git?.latestVersion == "2.47.0")
    #expect(git?.isOutdated == true)
    #expect(git?.isPinned == false)
    #expect(git?.installedAsDependency == false)
    #expect(git?.dependencies == ["gettext", "pcre2"])

    let gettext = packages.first { $0.name == "gettext" }
    #expect(gettext?.installedVersion == "0.21")
    #expect(gettext?.installedAsDependency == true)
    #expect(gettext?.isOutdated == false)
}

@Test
func mergesOutdatedInfoIntoFormulae() throws {
    let json = """
    { "formulae": [ { "name": "wget", "versions": { "stable": "1.24" },
        "installed": [ { "version": "1.23", "installed_as_dependency": false } ],
        "pinned": false, "outdated": false, "dependencies": [] } ] }
    """
    let outdatedJSON = """
    { "formulae": [ { "name": "wget", "installed_versions": ["1.23"], "current_version": "1.24" } ],
      "casks": [] }
    """
    let outdatedInfo = try BrewPackageParser.parseOutdated(Data(outdatedJSON.utf8))
    #expect(outdatedInfo.outdatedNames == ["wget"])
    #expect(outdatedInfo.latestVersionByName["wget"] == "1.24")

    let packages = try BrewPackageParser.parseInstalledFormulae(Data(json.utf8), outdatedInfo: outdatedInfo)
    let wget = packages.first
    #expect(wget?.isOutdated == true)
    #expect(wget?.latestVersion == "1.24")
}

@Test
func parsesCaskVersionsText() {
    let text = """
    google-chrome 131.0.6778.85
    firefox 133.0,132.0
    signal

    """
    let packages = BrewPackageParser.parseCaskList(text)

    #expect(packages.count == 3)
    #expect(packages[0].name == "google-chrome")
    #expect(packages[0].kind == .cask)
    #expect(packages[0].installedVersion == "131.0.6778.85")
    #expect(packages[1].name == "firefox")
    #expect(packages[1].installedVersion == "132.0")
    #expect(packages[2].installedVersion == "")
    #expect(packages.allSatisfy { !$0.isOutdated })
}

@Test
func parsesOutdatedCasksAndFormulae() throws {
    let json = """
    { "formulae": [ { "name": "node", "installed_versions": ["20.1.0"], "current_version": "22.0.0" } ],
      "casks": [ { "name": "firefox", "installed_versions": ["133.0"], "current_version": "134.0" } ] }
    """
    let info = try BrewPackageParser.parseOutdated(Data(json.utf8))

    #expect(info.outdatedNames.contains("node"))
    #expect(info.outdatedNames.contains("firefox"))
    #expect(info.latestVersionByName["node"] == "22.0.0")
    #expect(info.latestVersionByName["firefox"] == "134.0")
}

@Test
func parsesDependentsLines() {
    let text = """
    mysql-client
    mycli

    """
    let deps = BrewPackageParser.parseDependents(text)
    #expect(deps == ["mysql-client", "mycli"])
}

@Test
func parsesOrphanAutoremoveDryRun() {
    let text = """
    ==> This operation would remove the following unneeded formulae:
    openssl@1.1
    libevent
    readline
    """
    let orphans = BrewPackageParser.parseOrphans(text)
    #expect(orphans == ["openssl@1.1", "libevent", "readline"])
}

@Test
func parsesOrphansEmptyCases() {
    #expect(BrewPackageParser.parseOrphans("") == [])
    #expect(BrewPackageParser.parseOrphans("Nothing to autoremove.") == [])
}

@Test
func buildsPackageActionArguments() {
    let formula = BrewPackage(
        name: "wget", kind: .formula, installedVersion: "1.23", latestVersion: nil,
        isOutdated: false, isPinned: false, isInstalled: true, installedAsDependency: false,
        dependents: [], dependencies: [], installedPath: nil, installedSizeBytes: nil
    )
    let cask = BrewPackage(
        name: "firefox", kind: .cask, installedVersion: "133.0", latestVersion: "134.0",
        isOutdated: true, isPinned: false, isInstalled: true, installedAsDependency: false,
        dependents: [], dependencies: [], installedPath: nil, installedSizeBytes: nil
    )

    #expect(PackageAction.upgrade.arguments(for: formula) == ["upgrade", "wget"])
    #expect(PackageAction.upgrade.arguments(for: cask) == ["upgrade", "--cask", "firefox"])
    #expect(PackageAction.uninstall.arguments(for: formula) == ["uninstall", "wget"])
    #expect(PackageAction.uninstall.arguments(for: cask) == ["uninstall", "--cask", "firefox"])
    #expect(PackageAction.pin.arguments(for: formula) == ["pin", "wget"])
    #expect(PackageAction.unpin.arguments(for: formula) == ["unpin", "wget"])
    #expect(PackageAction.uninstall.requiresConfirmation == true)
    #expect(PackageAction.pin.requiresConfirmation == false)
}

@Test
func packageDerivedFlagsAreComputed() {
    var pkg = BrewPackage(
        name: "x", kind: .formula, installedVersion: "", latestVersion: nil,
        isOutdated: true, isPinned: true, isInstalled: true, installedAsDependency: false,
        dependents: ["a", "b"], dependencies: [], installedPath: nil, installedSizeBytes: nil
    )
    #expect(pkg.displayVersion == "unknown")
    #expect(pkg.latestVersionText == "-")
    #expect(pkg.sizeText == "-")
    #expect(pkg.canSafelyUninstall == false)

    pkg.installedSizeBytes = 5 * 1_048_576
    #expect(pkg.sizeText == "5.0 MB")
    pkg.dependents = []
    #expect(pkg.canSafelyUninstall == true)
}
