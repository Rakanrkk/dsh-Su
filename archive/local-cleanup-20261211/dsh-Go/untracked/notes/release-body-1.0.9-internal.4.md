此内部版本的 x64 debug 构建已在 SukiSU Ultra v4.3.0 x86_64 模拟器完成 Main、PTY/MCP、主机访问与启停恢复验证。随附 arm64 release APK 使用相同的应用源码和运行时输入构建，并通过包名、版本、ABI、更新源、运行时资产及签名检查。

- Root Main 与 Node 以 UID 0 运行；PTY 与 13 项手机操控 MCP 工具可用。
- `/dev`、`/sys`、`/system`、`/apex` 和 binder 访问正常，UI Stop/Start 与 App 重启回收、恢复通过。
- 其它 root 框架仍在验证中。
