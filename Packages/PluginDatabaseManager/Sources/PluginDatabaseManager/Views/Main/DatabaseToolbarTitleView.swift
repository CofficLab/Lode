import LumiUI
import SwiftUI

/// 顶部工具栏标题：未选中连接时显示插件名，选中连接后显示该连接的名字，
/// 并在连接成功后追加环境级别徽章（生产/预发/测试/开发/本地）；
/// 表数据浏览时标题扩展为「连接 / 表名」并追加行数，
/// 内容区因此不再重复显示这行信息。
@MainActor
struct DatabaseToolbarTitleView: View {
    @LumiUI.LumiTheme private var theme: any LumiUITheme
    @ObservedObject var viewModel: DatabaseViewModel
    /// 未选中连接时回退到的标题（插件名）。
    let fallbackTitle: String

    var body: some View {
        AppToolbarTitleLabel(title: title) {
            if let environment = viewModel.connectedEnvironment {
                AppTag(
                    pluginLocalization.string(environment.displayTitle),
                    systemImage: environment.badgeSystemImage,
                    style: environment.tagStyle
                )
                .accessibilityIdentifier("database.toolbar.environment")
            }
            if viewModel.openTableObject != nil {
                if let count = viewModel.tableRowCount {
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text("\(viewModel.tableRowCountIsApproximate ? "~" : "")\(count.formatted()) \(pluginLocalization.string("rows"))")
                        .font(.appCaption)
                        .foregroundStyle(theme.textSecondary)
                        .help(viewModel.tableRowCountIsApproximate
                              ? pluginLocalization.string("Approximate row count")
                              : pluginLocalization.string("Exact row count"))
                } else if viewModel.isLoading {
                    ProgressView().scaleEffect(0.6)
                }
            }
        }
        .accessibilityIdentifier("database.toolbar.title")
    }

    private var title: String {
        let connection = viewModel.selectedConfig?.name ?? fallbackTitle
        guard let table = viewModel.openTableObject?.name else { return connection }
        return "\(connection) / \(table)"
    }
}
