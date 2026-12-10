import AppKit
import LumiUI
import SwiftUI

/// 工具栏右侧的「更多」菜单：「表浏览操作 / 新建标签 / 重开标签 / 建表 / 导入 /
/// 导出 / ER 图 / Inspector 开关」全部收进这个菜单，不占用内容区。
///
/// 与 Query 菜单的门控一致：标签操作只在查询编辑器可见时可用。
struct DatabaseMoreMenuView: View {
    @ObservedObject var viewModel: DatabaseViewModel

    var body: some View {
        AppIconMenuButton(systemImage: "ellipsis") {
            if viewModel.isConnected, viewModel.openTableObject != nil {
                tableActions
                Divider()
            }

            Button {
                viewModel.newQueryTab()
            } label: {
                Label(pluginLocalization.string("New Tab"), systemImage: "plus")
            }
            .disabled(!isEditorContextActive)

            Button {
                viewModel.reopenLastClosedTab()
            } label: {
                Label(pluginLocalization.string("Reopen Closed Tab"), systemImage: "arrow.uturn.backward")
            }
            .disabled(!isEditorContextActive || viewModel.workspace.recentlyClosed.isEmpty)

            if viewModel.isConnected, viewModel.selectedConfig?.type != .redis {
                Divider()

                if viewModel.selectedConfig?.type.capabilities.supportsSchemaEditing == true {
                    Button {
                        viewModel.presentCreateTable()
                    } label: {
                        Label(pluginLocalization.string("New Table"), systemImage: "tablecells.badge.ellipsis")
                    }
                }
                Button {
                    viewModel.presentImportData()
                } label: {
                    Label(pluginLocalization.string("Import Data"), systemImage: "square.and.arrow.down")
                }
                if viewModel.queryResult != nil || viewModel.openTableObject != nil {
                    Button {
                        viewModel.presentExport()
                    } label: {
                        Label(pluginLocalization.string("Export Data"), systemImage: "square.and.arrow.up")
                    }
                }
                if viewModel.selectedConfig?.type.capabilities.supportsForeignKeys == true {
                    Button {
                        viewModel.isERDiagramPresented = true
                    } label: {
                        Label(pluginLocalization.string("ER Diagram"), systemImage: "rectangle.3.group")
                    }
                }
            }

            Divider()

            Button {
                viewModel.toggleInspector()
            } label: {
                Label(pluginLocalization.string("Toggle Inspector"), systemImage: "sidebar.trailing")
            }
        }
        .help(pluginLocalization.string("More"))
        .accessibilityLabel(pluginLocalization.string("More"))
        .accessibilityIdentifier("database.workspace.more")
    }

    private var isEditorContextActive: Bool {
        viewModel.isConnected && viewModel.openTableObject == nil && viewModel.selectedRedisKey == nil
    }

    /// 表数据浏览的行/页操作与显示选项，收进同一个「更多」菜单。
    @ViewBuilder
    private var tableActions: some View {
        if viewModel.changeManager?.isEditable == true {
            Button {
                viewModel.addRow()
            } label: {
                Label(pluginLocalization.string("Add Row"), systemImage: "plus")
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
            Button {
                pasteRowsFromPasteboard()
            } label: {
                Label(pluginLocalization.string("Paste Rows"), systemImage: "doc.on.clipboard")
            }
            .help(pluginLocalization.string("Paste CSV or JSON rows as new rows"))
        }
        Button {
            Task { await viewModel.loadTablePage() }
        } label: {
            Label(pluginLocalization.string("Refresh"), systemImage: "arrow.clockwise")
        }
        Toggle(isOn: $viewModel.showFilterPanel) {
            Label(pluginLocalization.string("Filter"), systemImage: "line.3.horizontal.decrease.circle")
        }
        Button {
            viewModel.inspectorVisible = true
        } label: {
            Label(pluginLocalization.string("Structure"), systemImage: "list.bullet.rectangle")
        }
        Button {
            viewModel.switchToQueryEditor()
        } label: {
            Label(pluginLocalization.string("SQL"), systemImage: "curlybraces")
        }

        Divider()

        Toggle(isOn: $viewModel.useNullSymbol) {
            Text(pluginLocalization.string("Show NULL as ⟨NULL⟩"))
        }
        if viewModel.tableRowCountIsApproximate {
            Button(pluginLocalization.string("Exact Count")) {
                Task { await viewModel.refreshExactRowCount() }
            }
        }
        if viewModel.gridHasRowKey {
            Toggle(isOn: keysetBinding) {
                Text(pluginLocalization.string("Keyset Pagination"))
            }
            .help(pluginLocalization.string("Fast deep paging by primary key"))
        }
    }

    private var keysetBinding: Binding<Bool> {
        Binding(
            get: { viewModel.useKeysetPagination },
            set: { enabled in Task { await viewModel.setUseKeysetPagination(enabled) } }
        )
    }

    private func pasteRowsFromPasteboard() {
        guard let text = NSPasteboard.general.string(forType: .string) else { return }
        viewModel.gridPasteRows(from: text)
    }
}
