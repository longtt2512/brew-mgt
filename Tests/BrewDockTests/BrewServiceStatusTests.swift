import Testing
@testable import BrewDock

@Test
func mapsKnownStatuses() {
    #expect(BrewServiceStatus(rawValue: "started") == .started)
    #expect(BrewServiceStatus(rawValue: "running") == .started)
    #expect(BrewServiceStatus(rawValue: "stopped") == .stopped)
    #expect(BrewServiceStatus(rawValue: "none") == .stopped)
    #expect(BrewServiceStatus(rawValue: "error") == .error)
    #expect(BrewServiceStatus(rawValue: "failed") == .error)
}

@Test
func preservesUnknownStatusRawValue() {
    let status = BrewServiceStatus(rawValue: "launching")

    #expect(status == .unknown("launching"))
    #expect(status.rawValue == "launching")
}
