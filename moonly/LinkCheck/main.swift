// Proves the drivers link into one binary. With MOONLY_LINKCHECK_PG / _MYSQL / _REDIS set to
// "host port user db", it also connects (password from MOONLY_LINKCHECK_PASSWORD).
import Foundation
import MySQLDriver
import PostgreSQLDriver
import RedisDriver
import TableProPluginKit

func check(_ name: String, _ make: (DriverConnectionConfig) -> any PluginDatabaseDriver) async {
    guard let spec = ProcessInfo.processInfo.environment["MOONLY_LINKCHECK_\(name)"] else {
        _ = make(DriverConnectionConfig(host: "localhost", port: 1, username: "", password: "", database: ""))
        print("\(name): linked")
        return
    }
    let p = spec.split(separator: " ").map(String.init)
    let driver = make(DriverConnectionConfig(host: p[0], port: Int(p[1])!, username: p[2],
                                             password: ProcessInfo.processInfo.environment["MOONLY_LINKCHECK_PASSWORD"] ?? "", database: p[3]))
    do {
        try await driver.connect()
        let r = try await driver.execute(query: "SELECT 1")
        print("\(name): connected, \(r.rows.count) row")
        driver.disconnect()
    } catch {
        print("\(name): \(error)")
    }
}
await check("PG", PostgreSQLDriverFactory.make)
await check("MYSQL", MySQLDriverFactory.make)
await check("REDIS", RedisDriverFactory.make) // "SELECT 1" is a valid Redis command too
import TableProGrammars
print("SQL highlights:", CodeLanguage.sql.queryURL?.lastPathComponent ?? "missing")
