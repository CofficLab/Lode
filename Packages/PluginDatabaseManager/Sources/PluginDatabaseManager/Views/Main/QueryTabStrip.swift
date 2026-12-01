import SwiftUI
import LumiUI

/// 查询编辑器顶部的多标签条。
///
/// 沿用内容区工具条风格（Material 背景 + 语义色）：每个标签显示标题、脏标记
/// （未保存改动）或运行进度，选中态高亮。新建与「重开最近关闭」收在工作区右上角的
/// 「更多」菜单（``DatabaseWorkspaceView``），标签条只保留标签本身。
/// 双击或右键菜单可重命名；关闭脏标签由 ``DatabaseViewModel/pendingCloseTabID``
/// 触发确认弹窗（在 ``MainView`` 挂载）。
struct QueryTabStrip: View {
    @LumiUI.LumiTheme private var theme: any LumiUITheme

    @ObservedObject var viewModel: DatabaseViewModel
    @ObservedObject private var workspace: QueryWorkspaceStore

    @State private var renameRequest: RenameRequest?

    private struct RenameRequest: Identifiable {
        let id: UUID
        var title: String
    }

    init(viewModel: DatabaseViewModel) {
        self.viewModel = viewModel
        self.workspace = viewModel.workspace
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(workspace.tabs) { tab in
                        tabButton(tab)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
            Spacer(minLength: 4)
        }
        .padding(.trailing, 8 + viewModel.workspaceOverlayTrailingInset)
        .frame(height: 36)
        .appSurface(style: .toolbar, cornerRadius: 0)
        .sheet(item: $renameRequest) { request in
            renameSheet(request)
        }
    }

    // MARK: - Tab button

    private func tabButton(_ tab: QueryTab) -> some View {
        let isSelected = workspace.activeTabID == tab.id
        let isRunning = viewModel.runningTabID == tab.id
        return AppTabItem(
            title: tab.title,
            systemImage: tab.isFileBacked ? "doc.text" : nil,
            isSelected: isSelected,
            isDirty: tab.isDirty,
            isBusy: isRunning,
            titleMaxWidth: 140,
            closeButtonVisibility: .selectedOrHovered,
            accessibilityValue: tab.isDirty
                ? pluginLocalization.string("Unsaved changes")
                : (isRunning ? pluginLocalization.string("Running") : ""),
            onSelect: { viewModel.selectQueryTab(id: tab.id) },
            onClose: { viewModel.closeQueryTab(id: tab.id) },
            onRename: { renameRequest = RenameRequest(id: tab.id, title: tab.title) }
        )
        .contextMenu {
            Button(pluginLocalization.string("Rename…")) {
                renameRequest = RenameRequest(id: tab.id, title: tab.title)
            }
            Button(pluginLocalization.string("Close")) {
                viewModel.closeQueryTab(id: tab.id)
            }
        }
    }

    // MARK: - Rename sheet

    private func renameSheet(_ request: RenameRequest) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(pluginLocalization.string("Rename Tab"))
                .font(.appTitle)
                .foregroundStyle(theme.textPrimary)
            GlassTextField(
                title: pluginLocalization.string("Title"),
                text: Binding(
                    get: { renameRequest?.title ?? request.title },
                    set: { renameRequest?.title = $0 }
                ),
                placeholder: pluginLocalization.string("Query")
            )
            HStack {
                Spacer()
                AppButton(pluginLocalization.string("Cancel"), style: .secondary, size: .small) {
                    renameRequest = nil
                }
                AppButton(pluginLocalization.string("Save"), style: .primary, size: .small) {
                    if let current = renameRequest {
                        viewModel.renameQueryTab(id: current.id, title: current.title)
                    }
                    renameRequest = nil
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
        .appSurface()
    }
}