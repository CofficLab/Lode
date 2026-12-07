import Foundation
import Testing
@testable import DatabaseManagerPlugin

/// 连接环境级别：options 往返、未设置时无提示、与其他选项共存，以及连接后才对外可见。
@MainActor
struct ConnectionEnvironmentTests {
    private func baseConfig() -> DatabaseConfig {
        DatabaseConfig(name: "db", type: .postgresql, host: "db.internal", port: 5432, database: "testdb", username: "u")
    }

    @Test("未设置时 environment 为 nil")
    func absentIsNil() {
        #expect(baseConfig().environment == nil)
    }

    @Test("环境级别往返；nil 移除键并归 nil options")
    func roundTripAndClear() {
        let config = baseConfig().withEnvironment(.production)
        #expect(config.environment == .production)
        let removed = config.withEnvironment(nil)
        #expect(removed.environment == nil)
        #expect(removed.options == nil)
    }

    @Test("无法识别的 rawValue 回退 nil（不显示任何提示）")
    func unknownRawValueFallsBack() {
        var config = baseConfig()
        config.options = ["env": "preprod"]
        #expect(config.environment == nil)
    }

    @Test("与环境无关的选项共存")
    func coexistsWithOtherOptions() {
        let config = baseConfig()
            .withEnvironment(.staging)
            .withGroup("Staging")
            .withConnectionColor(.orange)
            .withSafeMode(.confirmWrites)
        #expect(config.environment == .staging)
        #expect(config.group == "Staging")
        #expect(config.connectionColor == .orange)
        #expect(config.safeMode == .confirmWrites)
    }

    @Test("全部 case 有 displayTitle 且往返一致")
    func allCasesRoundTrip() {
        for environment in ConnectionEnvironment.allCases {
            #expect(!environment.displayTitle.isEmpty)
            #expect(baseConfig().withEnvironment(environment).environment == environment)
        }
    }

    @Test("未连接时不给出环境级别；连接后按选中配置给出")
    func connectedEnvironmentRequiresConnection() {
        let viewModel = DatabaseViewModel(loadSavedConfigs: false)
        viewModel.selectedConfig = baseConfig().withEnvironment(.production)
        #expect(viewModel.connectedEnvironment == nil)

        viewModel.isConnected = true
        #expect(viewModel.connectedEnvironment == .production)
    }

    @Test("已连接但配置未设置级别时不给出环境级别")
    func connectedWithoutEnvironmentIsNil() {
        let viewModel = DatabaseViewModel(loadSavedConfigs: false)
        viewModel.selectedConfig = baseConfig()
        viewModel.isConnected = true
        #expect(viewModel.connectedEnvironment == nil)
    }
}
