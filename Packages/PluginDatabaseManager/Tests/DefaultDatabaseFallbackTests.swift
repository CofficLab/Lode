import Foundation
import Testing
@testable import DatabaseManagerPlugin

// 库名留空也能连接：PG 默认库候选与草稿校验放宽（纯逻辑单测，不触网）。

@Suite(.serialized)
struct DefaultDatabaseFallbackTests {
    private func config(database: String, username: String?) -> DatabaseConfig {
        DatabaseConfig(
            name: "Jenius",
            type: .postgresql,
            host: "10.0.49.55",
            port: 5432,
            database: database,
            username: username
        )
    }

    @Test func emptyDatabaseUsesPostgresOnlyForPostgresUser() {
        #expect(PostgreSQLDriver.databaseCandidates(for: config(database: "", username: "postgres")) == ["postgres"])
    }

    @Test func emptyDatabaseFallsBackToUsername() {
        #expect(PostgreSQLDriver.databaseCandidates(for: config(database: "", username: "alice")) == ["postgres", "alice"])
    }

    @Test func explicitDatabaseIsUsedAsIs() {
        #expect(PostgreSQLDriver.databaseCandidates(for: config(database: "app", username: "alice")) == ["app"])
    }

    private func draft(type: DatabaseType, database: String) -> DatabaseConnectionDraft {
        DatabaseConnectionDraft(
            name: "Jenius",
            type: type,
            host: "10.0.49.55",
            portText: "5432",
            database: database,
            username: "postgres",
            password: "",
            sqlitePath: ""
        )
    }

    @Test func postgresDraftAllowsEmptyDatabase() throws {
        let config = try draft(type: .postgresql, database: "").makeConfig()
        #expect(config.database.isEmpty)
    }

    @Test func mysqlDraftAllowsEmptyDatabase() throws {
        let config = try draft(type: .mysql, database: "").makeConfig()
        #expect(config.database.isEmpty)
    }

    @Test func usernameStillRequired() {
        let invalid = DatabaseConnectionDraft(
            name: "Jenius",
            type: .postgresql,
            host: "10.0.49.55",
            portText: "5432",
            database: "",
            username: "",
            password: "",
            sqlitePath: ""
        )
        #expect(throws: DatabaseConnectionDraftError.missingUsername) {
            _ = try invalid.makeConfig()
        }
    }
}
