import LumiUI
import SwiftUI

/// 顶部工具栏标题：未选中连接时显示插件名，选中连接后显示该连接的名字，
/// 并在连接成功后追加环境级别徽章（生产/预发/测试/开发/本地）。
@MainActor
struct DatabaseToolbarTitleView: View {
    @ObservedObject var viewModel: DatabaseViewModel
    /// 未选中连接时回退到的标题（插件名）。
    let fallbackTitle: String

    var body: some View {
        AppToolbarTitleLabel(
            title: viewModel.selectedConfig?.name ?? fallbackTitle
        ) {
            if let environment = viewModel.connectedEnvironment {
                AppTag(
                    pluginLocalization.string(environment.displayTitle),
                    systemImage: environment.badgeSystemImage,
                    style: environment.tagStyle
                )
                .accessibilityIdentifier("database.toolbar.environment")
            }
        }
        .accessibilityIdentifier("database.toolbar.title")
    }
}
