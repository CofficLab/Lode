import Foundation

/// 连接分享：把 ``DatabaseConfig`` 序列化为可粘贴分享的 JSON 文本。
///
/// 无损保留名称/引擎/主机/端口/库/用户等字段，以及 `options` 中的分组、颜色、
/// startup SQL、SSH 隧道、TLS、安全模式与密码来源。密码默认不导出——
/// 剪贴板内容可被任意应用读取，仅在用户显式确认后才以明文写入。
enum ConnectionSharing {
    /// 导出用于分享的 JSON 文本；`includePassword == false` 时剔除密码，其余字段原样保留。
    static func jsonString(for config: DatabaseConfig, includePassword: Bool) -> String? {
        var shared = config
        if !includePassword {
            shared.password = nil
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(shared) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
