# 手机工具对上游功能审计

审计对象：`dsh-Su-worktrees/root-launch`，HEAD `ded0e900996823989fe0fabf80c64df99e2efd70`；对照原版基线 `8fe1c1cd804ad763dd357bc1dec4b2cbfdc6f7fa`。只读核对源码差异和现有实验笔记；未运行设备或服务操作。

## 结论

没有发现 root 分支丢失原版手机工具或遗漏已注册工具的 Android 权限声明。`PhoneToolCatalog`、`PhoneCore` 分发及 `SystemApi` 与对照基线无差异；root 改动集中在桥接接受 guest UID 0、特权通道和自授权。手机工具仍由同一固定目录注册和分发。

| 功能 | 源码中的实际入口 | root 分支与授权对应 |
|---|---|---|
| 应用列表、打开应用/链接 | `apps`、`open` | 工具和系统 Intent 路径沿用原版；未发现新权限依赖。 |
| 系统操作、设置页 | `intent`：闹钟、计时器、日历草稿、拨号盘、短信草稿、分享、导航、14 个 allowlist 设置页 | 全部走受限系统 Intent；日历/短信/拨号由用户在目标界面确认。开发者选项、无障碍和权限页不在设置页 allowlist。 |
| 通知、剪贴板 | `notify`、`clipboard` | Android 13+ 的通知权限在 `RootSelfGrants` 固定清单中；剪贴板读取仍受 Android 前台限制，root 分支没有绕过这项行为。 |
| 屏幕观察与操作 | `screen`、`collect`、`tap`、`type`、`scroll`、`key`、`tap_xy`、`handoff` | `screen` 等共用原版 `PhoneCore`；后台屏走 root 特权显示通道。无障碍服务仍须用户在系统设置启用；自授权清单中的 `WRITE_SECURE_SETTINGS` 用于自动恢复，不代替用户开启无障碍。 |
| 手机文件 | 固定 MCP 工具目录没有文件读写工具；手机共享存储是引擎 guest 的可选挂载 | 自授权清单覆盖 `READ/WRITE_EXTERNAL_STORAGE` 和 Android 11+ `MANAGE_EXTERNAL_STORAGE`；安装/启动流程先授权再规划存储绑定。 |
| 相机、录音 | 固定 MCP 工具目录没有相机或录音工具；Manifest 的 `RECORD_AUDIO` 对应 App 内语音输入 | 自授权清单包含 `RECORD_AUDIO`。未发现需要相机权限的 agent 手机 API。 |

原版完整工具名为 `apps/open/intent/notify/clipboard/screen/collect/tap/type/scroll/key/tap_xy/handoff`。目录也明确写有：当前不可用时工具返回可行动说明，不按权限状态隐藏工具。root 分支没有增加或删减这些入口。

## 需要补齐的证据

这是**验收证据缺口，不是已证实故障**。`RootSelfGrants` 在代码中逐项请求固定权限，特殊权限调用 `cmd appops`，并把失败权限回传；App 侧还会逐项检查 grant 状态，因此并非只凭 RPC 成功判断全成功。若目标 ROM 拒绝某项授权，运行时目前只记录自授权未完成并继续启动；对应表现可能是通知不可用、共享存储绑定缺失，或无障碍无法自动恢复。当前实验笔记 `lab-magisk-candidate61.md` 记录的是 Magisk 下的 root-ready 和常规 `apps/screen` 操作，没有记录每项自授权的系统返回，也没有给出 KSU、APatch、KernelSU Next、SukiSU 的逐项授权结果。源码与 root 身份本身不能证明各 ROM 都接受这些 API。

最小验收：在各 owner 正在测的同一候选 APK 上记录 `RootSelfGrants` 固定清单每项的系统实际 grant 状态；对通知、前台剪贴板、文件挂载和 `WRITE_SECURE_SETTINGS`/无障碍恢复分别走一次真实用户路径。验收以系统回读为准；若失败，只修具体权限调用或对应入口，保持原有 UI/工具目录；无需新增服务。

## 入口与用户可见行为

- root 构建隐藏 Direct Engine 设置，因为 root 运行时固定走 root backend；这不是仍可用的手机功能入口，隐藏与启动约束一致。
- Onboarding 仅在系统读数已显示共享存储授权时省略存储步骤。授权失败时步骤仍保留；未见把可用手机工具随 root 分支一并隐藏的条件。
- 功能矩阵来自 `PhoneToolCatalog`、`PhoneCore`、`SystemApi` 和 Manifest 的调用路径；没有把未注册的相机/录音/文件功能推断为隐含能力。

## 代码位置

- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneToolCatalog.kt:11`：固定 13 个工具及各 Intent/settings 子类型。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:80`：未知工具拒绝；152–161 行对应工具分发。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/SystemApi.kt:17`：应用、Intent、通知和剪贴板接口边界。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/PrivilegedProtocol.kt:103`：RootSelfGrants 清单。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/PrivilegedDisplayCore.kt:734`：运行时权限授予、特殊 AppOp 设置与逐项失败回传。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/BackgroundControl.kt:273`：root 自授权及 App 侧状态复核；`:279` 起按 Android API 读回权限。
- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:242`：安装/启动期间 root 自授权；`:331` 先授权再决定是否绑定共享存储。
- `app/lib/ui/settings/direct_engine_settings.dart:26`：不适用于 root runtime 时隐藏 Direct Engine 设置。
- `app/lib/ui/onboarding/access_step.dart:88`：仅授权已读回时隐藏手机存储步骤。

## App APK 更新入口与 internal4 契约

### 更新源与预发布行为

`tooling/build-root-apk.sh` 为 root APK 固定注入 fork 的 `DSH_UPDATE_REPO`，并把下载镜像、feed、公用加速器设为空；同时拒绝 `--beta`。因此 App APK 的内置更新源是该 fork 的 GitHub Release，不会回到默认 `ccch1mneyyy/dsh-go`，也没有 beta channel。`app/test/update/root_update_config_sources_test.dart` 固定检查 API、release 页面和资产 URL 均使用 fork。

更新检查请求 `/repos/<fork>/releases/latest`。GitHub 的 `latest` 不返回 prerelease；文档也明确带 `-` 的测试版本会发成 prerelease，跳过自动更新和公开 latest manifest。若 internal4 作为 prerelease 发布，App 内自动更新不可达，用户从发布页手动下载符合当前产品约定。只读 GitHub API 在 **2026-11-03** 返回该 fork release 列表为空、`releases/latest` 为 404；本轮没有已发布 internal4 资产可供实物比对。

### 资产字段契约

- root release 预检读取 APK 的 `versionName/versionCode`：所有输入必须匹配发布版本名、具有相同且大于 1 的 `versionCode`；版本号来自 `app/pubspec.yaml` 或显式 `--version`，构建号从 APK 读取。预期 tag 是 `v<versionName>`。
- 资产名为 `dsh-go-<versionName>-<flavor>.apk`；`arm64` 对应 `arm64-v8a`，`x64` 对应 `x86_64`。`update.json` 为 schema 1，含 `version: "<versionName>+<versionCode>"`、`tag`、`title`、`publishedAt`、`notes`、`page` 和 `assets`；每个 flavor 条目含 `name/size/sha256`，可选 `url`；增量包可放在 `patches.arm64`。
- 生成器默认只收 arm64；目标 DSH-Su applicationId 为 `io.github.rakanrkk.dsh_su`。APK 资产虽然保留 `dsh-go-` 名称，但 APK 包名与编译进 `libapp.so` 的更新仓库才决定安装身份和更新来源。

### 有条件可达的预检缺口

当调用者显式给 `tooling/release_assets.py` 同时传入 root arm64 与普通 DSH Go x64 时，脚本会检查两者的版本名、versionCode 和 ABI，却只对 arm64 执行 `check_root_runtime`。于是普通 DSH Go x64 可被命名成 `dsh-go-<version>-x64.apk` 并写入 `assets.x64`；x64 设备上的 DSH-Su updater 若选中它，会因 applicationId 不同而安装失败，或把资产引向错误的编译更新仓库。默认 arm64 发版不触发此路径；文档也规定 x64 只用于本地模拟器，不上传。

最小修法是对每个输入 flavor 都验证其 applicationId，并从相应 ABI 路径读取 `libapp.so` 检查编译仓库。验收：普通 DSH Go x64 与 root arm64 混传时，资产生成前失败；root arm64（以及若决定发布时的 root x64）通过身份、versionCode、ABI 检查。

### 证据位置

- `tooling/build-root-apk.sh:20`：拒绝 beta；`:37`–`:45`：fork 更新仓库及空 feed/镜像配置。
- `app/lib/update/update_config.dart:25`–`:41`：更新仓库构造 GitHub latest 和 tag 资产 URL。
- `app/lib/update/update_config.dart:246`–`:265`：feed / latest manifest / latest API 的查询顺序。
- `app/lib/update/release.dart:4`–`:29`：`arm64/x64` flavor 与资产命名；`:160`–`:180`：release `update.json` 字段；`:192`–`:232`、`:238`–`:284`：GitHub 和 manifest 资产解析。
- `tooling/release_assets.py:39`–`:45`：flavor、ABI、仓库和 package id；`:55`–`:71`：ABI 与 root APK 身份检查；`:112`–`:127`：版本及 versionCode 一致性；`:237`–`:258`：只校验 arm64 root 身份后生成各 flavor 资产；`:277`–`:289`：update.json 输出。
- `app/android/app/build.gradle.kts:44`–`:55`：root applicationId 与 versionCode 构造。
- `docs/release.md:13`–`:49`：发布 tag、文件名、manifest schema 示例及 semver 规则；`:80`–`:107`：正式包只发 arm64，带连字符版本按 prerelease 发布并跳过 latest。
- `app/test/update/root_update_config_sources_test.dart:7`–`:19`：更新 URL 指向 fork 的源码测试。

