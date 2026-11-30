import SwiftUI
import LumiUI

/// ``MainView`` 的连接失败详情视图。
///
/// 已选定连接但连接失败时取代通用「选择数据库」空态：展示错误分类标题、
/// 排查建议、目标连接参数与原始错误细节，并提供重试/编辑连接恢复动作。
struct ConnectionFailureStateView: View {
    @LumiUI.LumiTheme private var theme: any LumiUITheme

    /// 父视图注入的视图模型，用于读取连接参数与触发恢复动作。
    @ObservedObject var viewModel: DatabaseViewModel

    /// 分类后的连接错误。
    let classified: ClassifiedDatabaseError

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.appLargeTitle)
                        .foregroundStyle(theme.error)
                    Text(pluginLocalization.string(classified.category.localizationKey))
                        .font(.appTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text(pluginLocalization.string(classified.category.hintLocalizationKey))
                        .font(.appCaption)
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 440)
                }
                .padding(.top, 16)

                connectionDetailsCard

                if !classified.detail.isEmpty {
                    errorDetailCard
                }

                HStack(spacing: 12) {
                    AppButton(
                        pluginLocalization.string("Retry"),
                        systemImage: "arrow.clockwise",
                        style: .primary,
                        fillsWidth: false
                    ) {
                        Task { await viewModel.retryLastAction() }
                    }
                    .disabled(viewModel.isLoading)

                    AppButton(
                        pluginLocalization.string("Edit Connection"),
                        systemImage: "pencil",
                        style: .secondary,
                        fillsWidth: false
                    ) {
                        viewModel.requestEditConnection()
                    }
                    .disabled(viewModel.isLoading)
                }
                .padding(.bottom, 16)
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 连接参数卡片

    @ViewBuilder
    private var connectionDetailsCard: some View {
        if let config = viewModel.selectedConfig {
            VStack(alignment: .leading, spacing: 10) {
                Text(pluginLocalization.string("Connection Details"))
                    .font(.appMicroEmphasized)
                    .foregroundStyle(theme.textTertiary)

                infoRow(label: pluginLocalization.string("Name"), value: config.name)
                infoRow(label: pluginLocalization.string("Type"), value: config.type.rawValue)
                if let host = config.host {
                    let port = config.port.map { ":\($0)" } ?? ""
                    infoRow(label: pluginLocalization.string("Host"), value: host + port)
                }
                infoRow(label: pluginLocalization.string("Database"), value: config.database)
                if let username = config.username, !username.isEmpty {
                    infoRow(label: pluginLocalization.string("Username"), value: username)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.appSubtleBorder, lineWidth: 1))
        }
    }

    // MARK: - 错误详情卡片

    private var errorDetailCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(pluginLocalization.string("Error Details"))
                .font(.appMicroEmphasized)
                .foregroundStyle(theme.textTertiary)

            Text(classified.detail)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(theme.textSecondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.appSubtleBorder, lineWidth: 1))
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(.appCaption)
                .foregroundStyle(theme.textTertiary)
                .frame(width: 76, alignment: .trailing)
            Text(value)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(theme.textPrimary)
                .textSelection(.enabled)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - 预览

#if DEBUG
#Preview("Connection Failure") {
    ConnectionFailureStateView(
        viewModel: DatabaseViewModel(),
        classified: ClassifiedDatabaseError(
            category: .networkUnreachable,
            detail: "NIOCore.IOError 错误 1。"
        )
    )
    .frame(width: 640, height: 480)
}
#endif
