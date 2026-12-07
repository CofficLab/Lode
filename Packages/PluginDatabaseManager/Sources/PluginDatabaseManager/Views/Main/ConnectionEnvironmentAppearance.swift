import LumiUI
import SwiftUI

/// 环境级别的视图层外观：工具栏徽章样式与工作区顶部色条颜色。
///
/// 模型层（``ConnectionEnvironment``）不依赖 UI，颜色与语义色档位都在这里映射到 LumiUI 主题。
extension ConnectionEnvironment {
    /// 徽章语义色：按危险程度递减，生产用 error、本地退回中性。
    var tagStyle: AppTag.Style {
        switch self {
        case .production: return .error
        case .staging: return .warning
        case .test: return .info
        case .development: return .success
        case .local: return .subtle
        }
    }

    /// 仅生产库带警示图标，其余级别靠文字与颜色区分。
    var badgeSystemImage: String? {
        self == .production ? "exclamationmark.triangle.fill" : nil
    }

    /// 工具栏下方色条的颜色，与徽章语义色保持一致。
    func stripColor(_ theme: any LumiUITheme) -> Color {
        switch self {
        case .production: return theme.error
        case .staging: return theme.warning
        case .test: return theme.info
        case .development: return theme.success
        case .local: return theme.textTertiary
        }
    }
}
