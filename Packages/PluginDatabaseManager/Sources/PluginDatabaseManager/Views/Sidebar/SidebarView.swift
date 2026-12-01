import SwiftUI
import LumiUI

/// Database 侧边栏：可切换的「数据浏览（Tables / Keys）」与「连接管理」面板。
///
/// 由 ``DatabaseManagerPluginSupport`` 注册为 RailView 的 `PanelRailTabItem`，
/// 仅在 database-manager ViewContainer 中可见。
///
/// - 顶部 ``DatabaseSidebarHeaderBar`` 提供标题、Reload、Add 与切换按钮；
/// - ``DatabaseViewModel.sidebarMode`` 控制当前展示的面板；
/// - 两种面板通过 3D 翻转动画（沿 Y 轴 90°）相互切换，类似翻牌效果；
/// - 连接列表中点击某个连接会自动连接并翻牌回数据浏览面板（常见模式：
///   选完连接直接进入数据浏览，避免多一次点击）；
/// - 自动重连逻辑（``DatabaseViewModel.autoConnectIfNeeded``）首次进入 UI 时触发一次。
public struct SidebarView: View {
    @LumiUI.LumiTheme private var theme: any LumiUITheme
    @ObservedObject var viewModel: DatabaseViewModel

    public init(viewModel: DatabaseViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let showingConnections = viewModel.sidebarMode == .connections
        ZStack {
            // 数据浏览面板：Tables（SQLite）或 Keys（Redis）
            // 工作层上浮到 surface，与连接列表（background）形成明度分层，
            // 翻牌切换时能直观看出「入口层 → 工作层」。
            dataBrowser
                .background(theme.surface)
                .opacity(showingConnections ? 0 : 1)
                .rotation3DEffect(
                    .degrees(showingConnections ? -90 : 0),
                    axis: (x: 0, y: 1, z: 0),
                    anchor: .center,
                    perspective: 0.6
                )
                .allowsHitTesting(!showingConnections)
                .accessibilityHidden(showingConnections)

            // 连接管理面板（入口层）：background 再叠主题色淡染，
            // 与数据浏览层的纯 surface 形成色相 + 明度双重区分；
            // 头部由 `usesAccentTint` 同步着色，保证整层是一块「导航层」。
            ConnectionsListView(
                viewModel: viewModel,
                onToggleMode: { toggleMode() }
            )
            .background {
                theme.background.overlay(theme.primary.opacity(0.06))
            }
            .opacity(showingConnections ? 1 : 0)
            .rotation3DEffect(
                .degrees(showingConnections ? 0 : 90),
                axis: (x: 0, y: 1, z: 0),
                anchor: .center,
                perspective: 0.6
            )
            .allowsHitTesting(showingConnections)
            .accessibilityHidden(!showingConnections)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .animation(.easeInOut(duration: 0.32), value: viewModel.sidebarMode)
        .onChange(of: viewModel.isConnected) { isConnected in
            // 连接成功 → 自动翻回数据浏览，让用户直接看表
            if isConnected, viewModel.sidebarMode == .connections {
                withAnimation(.easeInOut(duration: 0.32)) {
                    viewModel.sidebarMode = .browser
                }
            }
        }
        .onAppear {
            viewModel.autoConnectIfNeeded()
        }
    }

    // MARK: - Mode Toggle

    private func toggleMode() {
        withAnimation(.easeInOut(duration: 0.32)) {
            viewModel.sidebarMode = viewModel.sidebarMode == .connections ? .browser : .connections
        }
    }

    // MARK: - Data Browser

    @ViewBuilder
    private var dataBrowser: some View {
        VStack(spacing: 0) {
            switch viewModel.selectedConfig?.type {
            case .redis:
                RedisKeyTreeView(viewModel: viewModel, onToggleMode: { toggleMode() })
            case .sqlite, .mysql, .postgresql:
                DatabaseObjectTreeView(viewModel: viewModel, onToggleMode: { toggleMode() })
            case nil:
                emptyHint
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// 未连接到任何数据库时的占位视图。
    /// 提示用户通过顶部切换按钮进入 Connections 面板添加/选择连接。
    private var emptyHint: some View {
        VStack(spacing: 0) {
            DatabaseSidebarHeaderBar(
                title: pluginLocalization.string("Database"),
                systemImage: "cylinder.split.1x2",
                onToggleMode: { toggleMode() },
                toggleMode: viewModel.sidebarMode,
                accessibilityPrefix: "database.empty"
            )
            AppEmptyState(
                icon: "cylinder.split.1x2",
                title: pluginLocalization.string("No database connected"),
                description: pluginLocalization.string("Switch to Connections above to add or pick a database."),
                size: .compact
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#if DEBUG
#Preview("Sidebar") {
    SidebarView(viewModel: DatabaseViewModel())
        .frame(width: 260, height: 400)
}
#endif