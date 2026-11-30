import Foundation
import Testing
@testable import DatabaseManagerPlugin

// 连接分享：复制文本的字段完整性、密码隔离与 options 无损（合成夹具，不含真实凭据）。

@Suite(.serialized)
struct ConnectionSharingTests {
    private func makeConfig() -> DatabaseConfig {
        DatabaseConfig(
            name: "Prod PG",
            type: .postgresql,
            host: "db.example.com",
            port: 5433,
            database: "app",
            username: "alice",
            password: "s3cret",
            options: [
                "group": "production",
                "color": "red",
                "startupSQL": "SET search_path TO app",
                "safeMode": "readOnly",
            ]
        )
    }

    private func decode(_ json: String) throws -> DatabaseConfig {
        let data = try #require(json.data(using: .utf8))
        return try JSONDecoder().decode(DatabaseConfig.self, from: data)
    }

    @Test func withoutPasswordKeepsEverythingElse() throws {
        let config = makeConfig()
        let json = try #require(ConnectionSharing.jsonString(for: config, includePassword: false))
        let decoded = try decode(json)
        #expect(decoded.id == config.id)
        #expect(decoded.name == "Prod PG")
        #expect(decoded.type == .postgresql)
        #expect(decoded.host == "db.example.com")
        #expect(decoded.port == 5433)
        #expect(decoded.database == "app")
        #expect(decoded.username == "alice")
        #expect(decoded.password == nil)
        #expect(decoded.options == config.options)
        #expect(decoded.group == "production")
        #expect(decoded.connectionColor == .red)
        #expect(decoded.startupSQL == "SET search_path TO app")
        #expect(decoded.safeMode == .readOnly)
    }

    @Test func withPasswordKeepsPassword() throws {
        let json = try #require(ConnectionSharing.jsonString(for: makeConfig(), includePassword: true))
        let decoded = try decode(json)
        #expect(decoded.password == "s3cret")
    }

    @Test func withPasswordOmitsAbsentPassword() throws {
        var config = makeConfig()
        config.password = nil
        let json = try #require(ConnectionSharing.jsonString(for: config, includePassword: true))
        #expect(!json.contains("s3cret"))
        #expect(try decode(json).password == nil)
    }

    @Test func withoutPasswordNeverLeaksSecretInText() throws {
        let json = try #require(ConnectionSharing.jsonString(for: makeConfig(), includePassword: false))
        #expect(!json.contains("s3cret"))
    }

    @Test func sshAndTLSConfigsRoundTrip() throws {
        let ssh = ConnectionSSHConfig(
            host: "bastion.example.com",
            port: 2222,
            username: "jump",
            authMethod: .privateKey,
            privateKeyPath: "/keys/id_ed25519"
        )
        let tls = ConnectionTLSConfig(caCertPath: "/certs/ca.pem")
        let config = makeConfig().withSSHConfig(ssh).withTLSConfig(tls)
        let json = try #require(ConnectionSharing.jsonString(for: config, includePassword: false))
        let decoded = try decode(json)
        #expect(decoded.sshConfig == ssh)
        #expect(decoded.tlsConfig == tls)
    }
}
