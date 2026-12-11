# 其他较小改进（P3）

## 诊断

`diagnostics.md` 建议追加：rootfs 关键目录属主检查、tar 兼容层状态、`CONFIG_PID_NS/USER_NS`、容器监听端口、mount 摘要。排障时这些最常用。

## 构建校验

`build-runtime.sh` 输出前校验：`/root`、`/etc` 属主 0:0；可选 SSH 包存在；镜像内 `/usr/bin/tar` 未被覆盖成不兼容版本。

## 包名隐患

tag v1.2.0-dev.1 的 Kotlin 包名是 `io.github.ccch1mneyyy.dsh_app`，但 OCI 模板里 rootfs 路径写死 `io.github.rakanrkk.dsh_su`（`DshRuncClient.kt:44`）。若将来改 applicationId，运行时路径会断，建议从 `applicationId` 派生。

## 文档

- 运行时内 apt 已知问题与临时绕过（见 Issue 02）
- 「为什么不能 systemd / docker / 嵌套容器」（见 Issue 04）
- 远程访问（SSH）配置与安全提示（见 Issue 03）
