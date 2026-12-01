import SwiftUI

/// 顶部工具栏标题：未选中连接时显示插件名，选中连接后显示该连接的名字。
@MainActor
struct DatabaseToolbarTitleView: View {
    @ObservedObject var viewModel: DatabaseViewModel
    /// 未选中连接时回退到的标题（插件名）。
    let fallbackTitle: String

    var body: some View {
        Text(viewModel.selectedConfig?.name ?? fallbackTitle)
            .font(.headline)
            .lineLimit(1)
            .truncationMode(.tail)
            .accessibilityIdentifier("database.toolbar.title")
    }
}
