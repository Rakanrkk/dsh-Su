# 1.0.9-internal.4 Release 记录

## 拟定 Release 正文

正文文件：[release-body-1.0.9-internal.4.md](release-body-1.0.9-internal.4.md)。SukiSU 验收使用 versionCode `11031062` 的 x64 debug APK；arm64 release 包由相同源码提交生成并完成静态核验。

## 资产计划

- Tag `v1.0.9-internal.4` 指向 `ded0e900996823989fe0fabf80c64df99e2efd70`。APK metadata 的真实 `sourceCommit` 与 tag 一致。
- 上传资产：仅 arm64 release APK，命名为 `dsh-go-1.0.9-internal.4-arm64.apk`；x86_64 release APK、x64 debug APK、构建元数据、sidecar、实验日志和本机记录不上传。
- 构建号沿用候选 x64 debug APK 的 `11031062`。arm64 APK 已核对 versionName、versionCode、包名和 ABI。
- arm64 APK SHA-256：`6964950b0fd5b3c8e5b402d303e097a2654e9a24a7566aaf4abf86fcaa58776f`。
- 签名 v1、v2、v3 均通过；签名证书 SHA-256 与 internal.3 arm64 APK 一致：`d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4`。
- `root-runtime` 与 `ded0e900` 的 `app/` 差异仅为 `PhoneBridge.kt`、`DshRuncClient.kt`；`app/lib`、pubspec/lock、Android 资源与 Gradle 配置、`runtime` tracked 输入均相同。两个工作树的 arm64 `runtime/out` 有 11 个打包文件、170139019 字节，逐文件 SHA-256 相同。
- 候选 APK metadata 的 `sourceCommit` 与两份 Kotlin SHA 均匹配 `ded0e900`；rootfs 与 runc hash 匹配打包输入。
- 资产生成使用 `tooling/release_assets.py --version 1.0.9-internal.4 --delta-from 0`，并提供 Release 正文文件；不生成跨版本增量补丁。
- `update.json` 与 `SHA256SUMS` 从最终 arm64 APK 生成；manifest 的版本、tag、资产名、大小和哈希已核对。

## 发布门槛

- SukiSU Ultra v4.3.0 x86_64 模拟器上的 internal.4 x64 debug 构建已完成主路径验收；arm64 release APK 未在设备运行。
- Argon DOCS62_READY 后再将 `feat/root-launch` 汇入现有 `root-runtime`，核对源码 SHA 后快进 `main`。
- root 私有文件导出、reset/upgrade 与退出清理增强属于后续 63 工作，不纳入此版兼容声明。
- GitHub Actions 当前 API 尚未注册 workflow/run；main push 后核实 CI 注册和结果。`ci.yml` 的 `workflow_dispatch` 无输入，手动触发会运行全量检查。
- 正式全框架兼容声明等待 APatch 与其余 root 框架复核。
- GitHub prerelease 已发布，地址为 `https://github.com/Rakanrkk/dsh-Su/releases/tag/v1.0.9-internal.4`。`main` 尚未整合。

## 可见性与隐私检查

- `Rakanrkk/dsh-Su` 是公开仓库；GitHub prerelease 和其 APK 资产可被任何人查看和下载，“internal”标签不提供访问控制。若要求仅限受邀者下载，应改用有访问控制的分发位置。
- 2026-11-03 核对：仓库权限为 `ADMIN`；internal.4 是当前创建的首个 Release。
- GitHub 说明公开仓库对所有互联网用户开放，具备仓库读取权限的人可查看 releases：[仓库可见性](https://docs.github.com/en/repositories/creating-and-managing-repositories/about-repositories)、[About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)。
- 本次审阅 arm64 release、x86_64 release 与 x64 debug 三个 APK 的 `.metadata.json`，未发现本机 Linux 路径、Windows 用户路径、设备序列号或 token/key 模式；三个 metadata 与 x86_64/debug APK 均不列入发布资产。
- Release 正文不包含设备序列号、本机路径、用户数据、日志、密钥或访问令牌。

## 资产脚本预检

- `release_assets.py` 的版本格式接受 `1.0.9-internal.4`。
- 用实际 `.4` arm64 APK 在 `app/build/release-preflight-internal-4/` 生成 `update.json`、`SHA256SUMS` 和发布 APK；`publishedAt` 对应 2026-11-03 14:57:20 UTC。`--delta-from 0` 不读取既有 Release。
- GitHub 返回的 Release asset digest 与本地资产匹配：APK `6964950b0fd5b3c8e5b402d303e097a2654e9a24a7566aaf4abf86fcaa58776f`、`SHA256SUMS` `2fdc26d44c4c4ffa455a70ff823c43373e330ddde8e364a5d80b16ce86e62394`、`update.json` `6ca08472d3397e2a017ac5ab0279a63bc5b09622d9e2e46921868e7fb639639f`。
- `.4` x64 debug APK 的清单为包名 `io.github.rakanrkk.dsh_su`、versionCode `11031062`、versionName `1.0.9-internal.4`；它和 metadata 不列入 Release。另有同构建号的 x86_64 release APK，也不列入 Release。
- Release 标记为 prerelease、非 draft，tag target 为 `ded0e900996823989fe0fabf80c64df99e2efd70`，正文与本地 Release 正文一致，资产共 3 个 arm64-only 文件。
