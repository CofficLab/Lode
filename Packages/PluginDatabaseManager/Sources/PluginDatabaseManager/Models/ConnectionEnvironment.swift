import Foundation

/// 连接的环境级别。值存进 ``DatabaseConfig/options`` 的 `"env"` 键，
/// 连接成功后由工具栏以徽章 + 色条提示当前连的是哪一级数据库。
///
/// 未设置时 ``DatabaseConfig/environment`` 返回 nil：工具栏不显示徽章与色条，行为与设置前一致。
public enum ConnectionEnvironment: String, CaseIterable, Sendable {
    case production
    case staging
    case test
    case development
    case local

    public var displayTitle: String {
        switch self {
        case .production: return "Production"
        case .staging: return "Staging"
        case .test: return "Test"
        case .development: return "Development"
        case .local: return "Local"
        }
    }
}

public extension DatabaseConfig {
    private static let environmentKey = "env"

    /// 当前配置的环境级别。未设置或无法识别时返回 nil（不显示任何环境提示）。
    var environment: ConnectionEnvironment? {
        guard let raw = options?[Self.environmentKey] else { return nil }
        return ConnectionEnvironment(rawValue: raw)
    }

    /// 返回一份应用了新环境级别的副本（nil 移除该键，回退无提示）。
    func withEnvironment(_ environment: ConnectionEnvironment?) -> DatabaseConfig {
        var copy = self
        var opts = copy.options ?? [:]
        if let environment {
            opts[Self.environmentKey] = environment.rawValue
        } else {
            opts.removeValue(forKey: Self.environmentKey)
        }
        copy.options = opts.isEmpty ? nil : opts
        return copy
    }
}
