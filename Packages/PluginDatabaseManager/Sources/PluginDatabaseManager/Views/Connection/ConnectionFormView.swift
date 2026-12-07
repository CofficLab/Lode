import LumiUI
import SwiftUI

/// 连接表单：同时支持「新建」与「编辑」。
///
/// - 新建：收集字段 → `viewModel.addConfig`。
/// - 编辑：从现有配置回填 → `viewModel.updateConfig`（保留 id；密码留空时沿用旧密码）。
///
/// 编辑模式下的密码处理：表单里始终留空（不回显明文），保存时空值表示「不改密码」。
/// 用户可手动输入新密码来覆盖。
struct ConnectionFormView: View {
    @LumiUI.LumiTheme private var theme: any LumiUITheme

    @ObservedObject var viewModel: DatabaseViewModel
    @Binding var isPresented: Bool

    /// 编辑模式下的原配置；nil 表示新建。
    let editing: DatabaseConfig?

    @State private var name = ""
    @State private var type: DatabaseType = .sqlite
    @State private var host = ""
    @State private var portText = ""
    @State private var database = ""
    @State private var username = ""
    @State private var password = ""
    @State private var sqlitePath = ""
    @State private var sslOption: ConnectionSSLOption = .require
    @State private var safeMode: ConnectionSafeMode = .off
    @State private var group = ""
    @State private var color: ConnectionColor = .none
    @State private var environment: ConnectionEnvironment?
    @State private var passwordSourceKind: PasswordSourceKind = .keychain
    @State private var passwordFilePath = ""
    @State private var passwordVariableName = ""
    @State private var passwordCommand = ""
    @State private var sshEnabled = false
    @State private var sshHost = ""
    @State private var sshPortText = ""
    @State private var sshUsername = ""
    @State private var sshAuthMethod: SSHAuthMethod = .password
    @State private var sshPassword = ""
    @State private var sshPrivateKeyPath = ""
    @State private var sshPassphrase = ""
    @State private var caCertPath = ""
    @State private var clientCertPath = ""
    @State private var clientKeyPath = ""
    @State private var isTesting = false
    @State private var testMessage: String?
    @State private var testSuccess = false
    @State private var agentAccessEnabled = true

    init(viewModel: DatabaseViewModel, isPresented: Binding<Bool>, editing: DatabaseConfig? = nil) {
        self.viewModel = viewModel
        self._isPresented = isPresented
        self.editing = editing
        self._safeMode = State(initialValue: editing?.safeMode ?? viewModel.defaultSafeMode)
        self._agentAccessEnabled = State(initialValue: editing.map { viewModel.isAgentAccessAllowed($0.id) } ?? true)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            AppDivider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    connectionSection
                    if type != .sqlite {
                        securitySection
                    }
                    optionsSection
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            if let msg = testMessage {
                statusRow(msg)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
            AppDivider()
            footer
        }
        // 固定面板高度：字段区 ScrollView 吸收剩余空间，标题与操作按钮始终可见。
        .frame(width: 460, height: 680)
        .appSurface(style: .toolbar)
        .onAppear {
            prefill()
            viewModel.isConnectionFormPresented = true
        }
        .onDisappear { viewModel.isConnectionFormPresented = false }
        .modifier(PasswordSourceGates(viewModel: viewModel, isActive: true))
    }

    // MARK: - Chrome

    private var header: some View {
        AppSheetHeader(
            title,
            systemImage: "cylinder.split.1x2",
            height: 48,
            horizontalPadding: 16
        ) {
            AppButton(pluginLocalization.string("Close"), style: .ghost, size: .small) { isPresented = false }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            // 按钮禁用时把第一条校验错误显示出来，避免用户面对灰掉的按钮不知缺什么。
            if let hint = validationMessage() {
                Text(hint)
                    .font(.appCaption)
                    .foregroundColor(theme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(hint)
            }
            Spacer(minLength: 8)
            AppButton(pluginLocalization.string("Cancel"), style: .secondary, size: .small) { isPresented = false }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("database.connection.cancel")
            AppButton(
                isTesting ? pluginLocalization.string("Testing…") : pluginLocalization.string("Test Connection"),
                style: .secondary,
                size: .small,
                action: testConnection
            )
            .disabled(!canTestConnection() || isTesting)
            .accessibilityIdentifier("database.connection.test")
            AppButton(saveLabel, style: .primary, size: .small, action: save)
                .disabled(!isValid())
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("database.connection.save")
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }

    private func statusRow(_ message: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: testSuccess ? "checkmark.circle" : "xmark.octagon")
                .foregroundColor(testSuccess ? theme.success : theme.error)
            Text(message)
                .font(.appCaption)
                .foregroundColor(testSuccess ? theme.success : theme.error)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Sections

    private var connectionSection: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(pluginLocalization.string("Connection"), systemImage: "server.rack")
                GlassTextField(title: pluginLocalization.string("Connection Name"), text: $name, placeholder: pluginLocalization.string("My Database"))
                    .accessibilityIdentifier("database.connection.name")
                HStack {
                    Text(pluginLocalization.string("Database Type"))
                        .font(.appCaption)
                        .foregroundColor(theme.textSecondary)
                    Spacer()
                    Picker("", selection: $type) {
                        ForEach(DatabaseType.allCases, id: \.self) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 160)
                    .disabled(editing != nil)  // 编辑模式下不切换类型，避免配置语义错乱
                }

                if type == .sqlite {
                    GlassTextField(title: pluginLocalization.string("Database Path"), text: $sqlitePath, placeholder: "/path/to/db.sqlite")
                        .accessibilityIdentifier("database.connection.sqlite-path")
                } else {
                    HStack(alignment: .top, spacing: 10) {
                        GlassTextField(title: pluginLocalization.string("Host"), text: $host, placeholder: "127.0.0.1")
                            .frame(maxWidth: .infinity)
                        GlassTextField(title: pluginLocalization.string("Port"), text: $portText, placeholder: "\(type.defaultPort ?? 0)")
                            .frame(width: 96)
                    }
                    GlassTextField(title: pluginLocalization.string("Database"), text: $database, placeholder: databasePlaceholder)
                    GlassTextField(title: pluginLocalization.string("Username"), text: $username, placeholder: type == .redis ? "default" : "user")
                    passwordSourceSection
                }
            }
        }
    }

    private var securitySection: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(pluginLocalization.string("Security"), systemImage: "lock.shield")
                if type.capabilities.supportsSSL {
                    sslPicker
                    if sslOption != .disable {
                        tlsCertFields
                    }
                }
                if type.capabilities.supportsSSH {
                    sshSection
                }
            }
        }
    }

    private var optionsSection: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(pluginLocalization.string("Options"), systemImage: "slider.horizontal.3")
                environmentPicker
                safeModePicker
                agentAccessRow
                organizationSection
            }
        }
    }

    private func sectionHeader(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(theme.primary)
            Text(title)
                .font(.appBodyEmphasized)
                .foregroundColor(theme.textPrimary)
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var sslPicker: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(pluginLocalization.string("SSL / TLS"))
                    .font(.appCaption)
                    .foregroundColor(theme.textSecondary)
                Text(pluginLocalization.string(sslOption.helpText))
                    .font(.appMicro)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Picker("", selection: $sslOption) {
                ForEach(ConnectionSSLOption.allCases, id: \.self) { mode in
                    Text(pluginLocalization.string(mode.displayTitle)).tag(mode)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 160)
        }
    }

    /// TLS 证书材料：自定义 CA（自签服务器 verify-ca/verify-full 所需）。
    /// 客户端证书/私钥用于双向 TLS，仅 MySQL/PostgreSQL（NIOSSL）支持；
    /// Redis 走 Network.framework，仅做服务端认证。
    @ViewBuilder
    private var tlsCertFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            GlassTextField(title: pluginLocalization.string("CA Certificate Path"), text: $caCertPath, placeholder: pluginLocalization.string("Optional, for self-signed servers"))
            if type != .redis {
                GlassTextField(title: pluginLocalization.string("Client Certificate Path"), text: $clientCertPath, placeholder: pluginLocalization.string("Optional, for mutual TLS"))
                GlassTextField(title: pluginLocalization.string("Client Key Path"), text: $clientKeyPath, placeholder: pluginLocalization.string("Optional, for mutual TLS"))
            }
        }
    }

    /// SSH 跳板隧道：开关 + 折叠字段。仅对支持 SSH 的网络引擎显示。
    /// 编辑模式下密码/passphrase 不回显，留空保存表示沿用已存值。
    @ViewBuilder
    private var sshSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $sshEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pluginLocalization.string("SSH Tunnel"))
                        .font(.appCaption)
                        .foregroundColor(theme.textSecondary)
                    Text(pluginLocalization.string("Connect through an SSH jump host"))
                        .font(.appMicro)
                        .foregroundColor(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .toggleStyle(.switch)
            .tint(theme.primary)

            if sshEnabled {
                GlassTextField(title: pluginLocalization.string("SSH Host"), text: $sshHost, placeholder: "bastion.example.com")
                GlassTextField(title: pluginLocalization.string("SSH Port"), text: $sshPortText, placeholder: "22")
                GlassTextField(title: pluginLocalization.string("SSH Username"), text: $sshUsername, placeholder: "user")

                HStack {
                    Text(pluginLocalization.string("Authentication"))
                        .font(.appCaption)
                        .foregroundColor(theme.textSecondary)
                    Spacer()
                    Picker("", selection: $sshAuthMethod) {
                        ForEach(SSHAuthMethod.allCases, id: \.self) { method in
                            Text(method.displayTitle).tag(method)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 160)
                }

                switch sshAuthMethod {
                case .password:
                    GlassTextField(title: pluginLocalization.string("SSH Password"), text: $sshPassword, placeholder: sshPasswordPlaceholder, isSecure: true, allowsReveal: true)
                case .privateKey:
                    GlassTextField(title: pluginLocalization.string("Private Key Path"), text: $sshPrivateKeyPath, placeholder: "~/.ssh/id_ed25519")
                    GlassTextField(title: pluginLocalization.string("Passphrase"), text: $sshPassphrase, placeholder: pluginLocalization.string("Optional"), isSecure: true, allowsReveal: true)
                case .agent:
                    Text(pluginLocalization.string("Uses identities from your SSH agent (SSH_AUTH_SOCK)."))
                        .font(.appMicro)
                        .foregroundColor(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// 安全模式选择：off / confirmWrites / readOnly，适用于所有引擎（含 SQLite）。
    @ViewBuilder
    private var agentAccessRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(pluginLocalization.string("Agent Access"))
                    .font(.appCaption)
                    .foregroundColor(theme.textSecondary)
                Text(pluginLocalization.string("Allow AI agent tools to list and query this connection. Cross-connection access and sensitive table samples ask for approval."))
                    .font(.appMicro)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: $agentAccessEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }

    /// 环境级别：连接成功后由工具栏徽章与色条提示，区分生产/预发/测试/开发/本地。适用于所有引擎。
    private var environmentPicker: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(pluginLocalization.string("Environment"))
                    .font(.appCaption)
                    .foregroundColor(theme.textSecondary)
                Text(pluginLocalization.string("Shown in the toolbar after connecting so you can tell which database you are on."))
                    .font(.appMicro)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Picker("", selection: $environment) {
                Text(pluginLocalization.string("None")).tag(ConnectionEnvironment?.none)
                ForEach(ConnectionEnvironment.allCases, id: \.self) { option in
                    Text(pluginLocalization.string(option.displayTitle)).tag(ConnectionEnvironment?.some(option))
                }
            }
            .pickerStyle(.menu)
            .frame(width: 160)
        }
    }

    private var safeModePicker: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(pluginLocalization.string("Safe Mode"))
                    .font(.appCaption)
                    .foregroundColor(theme.textSecondary)
                Text(pluginLocalization.string(safeMode.helpText))
                    .font(.appMicro)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Picker("", selection: $safeMode) {
                ForEach(ConnectionSafeMode.allCases, id: \.self) { mode in
                    Text(pluginLocalization.string(mode.displayTitle)).tag(mode)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 160)
        }
    }

    /// 密码来源：Keychain（默认，内联密码）/文件/环境变量/命令/每次询问。
    /// 仅对需要密码的网络引擎显示；SQLite 本地文件无密码，退回内联字段（实际不可达）。
    @ViewBuilder
    private var passwordSourceSection: some View {
        if type.capabilities.supportsPasswordSources {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pluginLocalization.string("Password Source"))
                        .font(.appCaption)
                        .foregroundColor(theme.textSecondary)
                    Text(pluginLocalization.string(passwordSourceKind.helpText))
                        .font(.appMicro)
                        .foregroundColor(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Picker("", selection: $passwordSourceKind) {
                    ForEach(PasswordSourceKind.allCases, id: \.self) { kind in
                        Text(pluginLocalization.string(kind.displayTitle)).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 160)
            }
            switch passwordSourceKind {
            case .keychain:
                GlassTextField(title: pluginLocalization.string("Password"), text: $password, placeholder: passwordPlaceholder, isSecure: true, allowsReveal: true)
            case .file:
                GlassTextField(title: pluginLocalization.string("Password File Path"), text: $passwordFilePath, placeholder: "/run/secrets/db_password")
            case .environment:
                GlassTextField(title: pluginLocalization.string("Environment Variable Name"), text: $passwordVariableName, placeholder: "DB_PASSWORD")
            case .command:
                GlassTextField(title: pluginLocalization.string("Password Command"), text: $passwordCommand, placeholder: "op read op://vault/db/password")
            case .askEveryTime:
                EmptyView()
            }
        } else {
            GlassTextField(title: pluginLocalization.string("Password"), text: $password, placeholder: passwordPlaceholder, isSecure: true, allowsReveal: true)
        }
    }

    /// 组织：分组名（侧边栏分区）+ 颜色标签（连接行彩色圆点）。适用于所有引擎。
    @ViewBuilder
    private var organizationSection: some View {
        GlassTextField(title: pluginLocalization.string("Group"), text: $group, placeholder: pluginLocalization.string("Optional, e.g. Production"))
        HStack {
            Text(pluginLocalization.string("Color"))
                .font(.appCaption)
                .foregroundColor(theme.textSecondary)
            Spacer()
            Picker("", selection: $color) {
                ForEach(ConnectionColor.allCases, id: \.self) { option in
                    HStack(spacing: 6) {
                        if let swatch = themeColor(for: option) {
                            Circle().fill(swatch).frame(width: 8, height: 8)
                        } else {
                            Circle().stroke(theme.appSubtleBorder, lineWidth: 1).frame(width: 8, height: 8)
                        }
                        Text(pluginLocalization.string(option.displayTitle))
                    }
                    .tag(option)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 160)
        }
    }

    /// 颜色标签 → LumiUI 主题语义色（与侧边栏连接行圆点一致）。
    private func themeColor(for color: ConnectionColor) -> Color? {
        switch color {
        case .none: return nil
        case .blue: return theme.primary
        case .green: return theme.success
        case .orange: return theme.warning
        case .red: return theme.error
        case .purple: return theme.primarySecondary
        case .cyan: return theme.info
        }
    }

    // MARK: - Derived

    private var title: String {
        editing == nil
            ? pluginLocalization.string("Add Connection")
            : pluginLocalization.string("Edit Connection")
    }

    private var saveLabel: String {
        pluginLocalization.string(editing == nil ? "Add" : "Save")
    }

    private var passwordPlaceholder: String {
        editing == nil ? "••••••••" : pluginLocalization.string("Leave blank to keep current")
    }

    private var databasePlaceholder: String {
        switch type {
        case .redis: return "0"
        case .postgresql: return "postgres"
        case .mysql: return "testdb"
        case .sqlite: return ""
        }
    }

    private var sshPasswordPlaceholder: String {
        editing == nil ? "••••••••" : pluginLocalization.string("Leave blank to keep current")
    }

    /// 编辑模式下 SSH 密码留空表示沿用已存值；新建时留空即为空（校验会拦截）。
    private var effectiveSSHPassword: String? {
        if !sshPassword.isEmpty { return sshPassword }
        return editing?.sshConfig?.password
    }

    private var effectiveSSHPassphrase: String? {
        if !sshPassphrase.isEmpty { return sshPassphrase }
        return editing?.sshConfig?.passphrase
    }

    // MARK: - Lifecycle

    private func prefill() {
        guard let editing else { return }
        name = editing.name
        type = editing.type
        host = editing.host ?? ""
        portText = editing.port.map(String.init) ?? ""
        database = editing.database
        username = editing.username ?? ""
        sqlitePath = editing.type == .sqlite ? editing.database : ""
        if let ssl = editing.sslOption {
            sslOption = ssl
        }
        if let tls = editing.tlsConfig {
            caCertPath = tls.caCertPath ?? ""
            clientCertPath = tls.clientCertPath ?? ""
            clientKeyPath = tls.clientKeyPath ?? ""
        }
        safeMode = editing.safeMode
        group = editing.group ?? ""
        color = editing.connectionColor
        environment = editing.environment
        if let source = editing.passwordSource {
            passwordSourceKind = source.kind
            passwordFilePath = source.filePath ?? ""
            passwordVariableName = source.variableName ?? ""
            passwordCommand = source.command ?? ""
        } else {
            passwordSourceKind = .keychain
        }
        if let ssh = editing.sshConfig {
            sshEnabled = true
            sshHost = ssh.host
            sshPortText = String(ssh.port)
            sshUsername = ssh.username
            sshAuthMethod = ssh.authMethod
            sshPrivateKeyPath = ssh.privateKeyPath ?? ""
            // 密码与 passphrase 不回显；留空保存时沿用已存值。
        }
    }

    // MARK: - Actions

    private func isValid() -> Bool {
        (try? makeConnectionConfig()) != nil
    }

    private func canTestConnection() -> Bool {
        (try? makeConnectionConfig(defaultName: "Test")) != nil
    }

    private func validationMessage() -> String? {
        do {
            _ = try makeConnectionConfig()
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    private func testConnection() {
        let config: DatabaseConfig
        do {
            config = try makeConnectionConfig(defaultName: "Test")
        } catch {
            testMessage = error.localizedDescription
            testSuccess = false
            return
        }

        isTesting = true
        testMessage = nil
        testSuccess = false
        Task {
            do {
                try await viewModel.testConnection(config: config)
                testMessage = pluginLocalization.string("Connection succeeded")
                testSuccess = true
            } catch {
                testMessage = error.localizedDescription
                testSuccess = false
            }
            isTesting = false
        }
    }

    private func save() {
        do {
            let config = try makeConnectionConfig()
            if editing != nil {
                // 编辑：保留原 id，把新字段（含 SSL）合并回去
                viewModel.updateConfig(config)
            } else {
                viewModel.addConfig(config)
            }
            viewModel.setAgentAccessAllowed(agentAccessEnabled, for: config.id)
            isPresented = false
        } catch {
            testMessage = error.localizedDescription
            testSuccess = false
        }
    }

    private func makeConnectionConfig(defaultName: String? = nil) throws -> DatabaseConfig {
        let draft = try DatabaseConnectionDraft(
            name: name,
            type: type,
            host: host,
            portText: portText,
            database: database,
            username: username,
            password: password,
            sqlitePath: sqlitePath
        ).makeConfig(defaultName: defaultName)

        // 编辑模式：保留原 id（makeConfig 会生成新 UUID）
        var config = draft
        if let editing {
            config.id = editing.id
        }
        // SSL 仅对支持 TLS 的网络库有意义
        if type.capabilities.supportsSSL {
            config = config.withSSLOption(sslOption)
            // TLS 证书材料：Redis 走 Network.framework，仅服务端认证，忽略客户端证书/密钥。
            let tls = ConnectionTLSConfig(
                caCertPath: caCertPath.isEmpty ? nil : caCertPath,
                clientCertPath: type == .redis ? nil : (clientCertPath.isEmpty ? nil : clientCertPath),
                clientKeyPath: type == .redis ? nil : (clientKeyPath.isEmpty ? nil : clientKeyPath)
            )
            config = config.withTLSConfig(try tls.validated())
        } else {
            config = config.withSSLOption(nil)
            config = config.withTLSConfig(nil)
        }
        // SSH 隧道仅对支持的网络引擎有意义；启用时校验字段，关闭时移除该键。
        if type.capabilities.supportsSSH, sshEnabled {
            let trimmedPort = sshPortText.trimmingCharacters(in: .whitespaces)
            let sshPort: Int
            if trimmedPort.isEmpty {
                sshPort = 22
            } else if let parsed = Int(trimmedPort) {
                sshPort = parsed
            } else {
                throw ConnectionSSHConfigError.invalidPort
            }
            let ssh = ConnectionSSHConfig(
                host: sshHost,
                port: sshPort,
                username: sshUsername,
                authMethod: sshAuthMethod,
                password: effectiveSSHPassword,
                privateKeyPath: sshPrivateKeyPath.isEmpty ? nil : sshPrivateKeyPath,
                passphrase: effectiveSSHPassphrase
            )
            config = config.withSSHConfig(try ssh.validated())
        } else {
            config = config.withSSHConfig(nil)
        }
        // 安全模式适用于所有引擎（off 档移除该键，回退默认）。
        config = config.withSafeMode(safeMode)
        // 组织选项（分组/颜色）适用于所有引擎；空值移除对应键。
        config = config.withGroup(group)
        config = config.withConnectionColor(color)
        // 环境级别仅用于连接后的视觉提示；未选择时移除该键，工具栏不显示徽章与色条。
        config = config.withEnvironment(environment)
        // 密码来源仅对网络引擎有意义；按来源校验必填字段，默认 Keychain 移除该键。
        if type.capabilities.supportsPasswordSources {
            let source = ConnectionPasswordSource(
                kind: passwordSourceKind,
                filePath: passwordFilePath.isEmpty ? nil : passwordFilePath,
                variableName: passwordVariableName.isEmpty ? nil : passwordVariableName,
                command: passwordCommand.isEmpty ? nil : passwordCommand
            )
            config = config.withPasswordSource(try source.validated())
        } else {
            config = config.withPasswordSource(nil)
        }
        return config
    }
}
