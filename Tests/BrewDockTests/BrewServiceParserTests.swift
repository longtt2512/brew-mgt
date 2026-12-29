import Foundation
import Testing
@testable import BrewDock

@Test
func parsesServicesListJsonDefensively() throws {
    let json = """
    [
      {
        "name": "redis",
        "status": "started",
        "user": "long",
        "file": "/Users/long/Library/LaunchAgents/homebrew.mxcl.redis.plist",
        "pid": 123,
        "exit_code": 0,
        "started_at": "2026-06-16T01:02:03Z"
      },
      {
        "name": "postgresql@16",
        "status": "warming",
        "user": null,
        "pid": "456"
      }
    ]
    """
    let refreshedAt = Date(timeIntervalSince1970: 42)

    let services = try BrewServiceParser.parseServicesList(Data(json.utf8), refreshedAt: refreshedAt)

    #expect(services.count == 2)
    #expect(services[0].name == "redis")
    #expect(services[0].status == .started)
    #expect(services[0].pid == 123)
    #expect(services[0].exitCode == 0)
    #expect(services[0].lastRefreshedAt == refreshedAt)
    #expect(services[0].startedAt != nil)
    #expect(services[1].status == .unknown("warming"))
    #expect(services[1].pid == 456)
}

@Test
func parsesServicesInfoFromWrappedObject() throws {
    let json = """
    {
      "services": [
        {
          "name": "redis",
          "service_name": "homebrew.mxcl.redis",
          "running": false,
          "loaded": false,
          "command": "redis-server /opt/homebrew/etc/redis.conf",
          "working_dir": "/opt/homebrew",
          "log_path": "/opt/homebrew/var/log/redis.log",
          "error_log_path": "/opt/homebrew/var/log/redis.err.log"
        }
      ]
    }
    """

    let info = try BrewServiceParser.parseServicesInfo(Data(json.utf8))

    #expect(info.count == 1)
    #expect(info[0].name == "redis")
    #expect(info[0].serviceName == "homebrew.mxcl.redis")
    #expect(info[0].status == .stopped)
    #expect(info[0].running == false)
    #expect(info[0].loaded == false)
    #expect(info[0].command == "redis-server /opt/homebrew/etc/redis.conf")
    #expect(info[0].logPath == "/opt/homebrew/var/log/redis.log")
}

@Test
func parserRejectsUnexpectedRootShape() throws {
    let json = #"{"not_services": true}"#

    do {
        _ = try BrewServiceParser.parseServicesList(Data(json.utf8))
        Issue.record("Expected invalid root parse error")
    } catch BrewServiceParser.ParseError.invalidRoot {
        return
    } catch {
        Issue.record("Unexpected error: \(error)")
    }
}
