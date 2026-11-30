import Foundation
import Testing
@testable import DatabaseManagerPlugin

/// ``MainEmptyStateView`` 失败详情分支的状态前提：
/// 连接失败后 `selectedConfig` 保留且 `classifiedError` 有值 → 展示失败详情；
/// 手动断开后 `selectedConfig` 置空 → 回到通用空态。
@MainActor
struct ConnectionFailureStateTests {
    private func makeSUT() async -> DatabaseViewModel {
        let manager = DatabaseManagerCore()
        await DatabaseDriverBootstrap.registerBuiltinsIfNeeded(on: manager)
        return DatabaseViewModel(loadSavedConfigs: false, manager: manager)
    }

    @Test func failedConnectKeepsSelectedConfigAndClassifiedError() async {
        let viewModel = await makeSUT()
        let config = DatabaseConfig(
            name: "fail-fast",
            type: .mysql,
            host: "127.0.0.1",
            port: 1,
            database: "testdb",
            username: "root",
            password: "secret"
        )
        await viewModel.connect(config: config)
        #expect(!viewModel.isConnected)
        #expect(viewModel.selectedConfig?.id == config.id)
        #expect(viewModel.classifiedError != nil)
        #expect(!viewModel.classifiedError!.detail.isEmpty)
    }

    @Test func manualDisconnectClearsFailureState() async {
        let viewModel = await makeSUT()
        let config = DatabaseConfig(
            name: "fail-fast",
            type: .mysql,
            host: "127.0.0.1",
            port: 1,
            database: "testdb",
            username: "root",
            password: "secret"
        )
        await viewModel.connect(config: config)
        await viewModel.disconnect()
        #expect(viewModel.selectedConfig == nil)
    }
}
