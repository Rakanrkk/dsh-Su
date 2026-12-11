# Root 兼容组 JVM 单测定向验证结果（Gradle）

日期：2026-11-03 · 执行者：Gradle 定向验证代理 · 脚本：`tooling/lab/check-root-compat.sh`

## 结论

**未获得通过的组合加载结果：两次 Gradle 调用（默认构建与 `-Pdsh.rootRuntime=true`）均在 `:app:compileX64DebugKotlin` 编译阶段失败，exitcode 均为 1，0 个测试被执行。** 三份目标测试（`RuntimeMountGuardTest.kt`、`RuntimeResetMountGuardTest.kt`、`GuestAgentsModeTest.kt`）本身从未进入运行阶段。

## 实际执行

- 环境：`tooling/env.sh`（JDK 17、SDK 36、Flutter 3.47.7），仓库 Gradle wrapper（Gradle 9.3.1），`flock ~/.cache/dsh-go/gradle.lock` 串行，持久缓存。
- 任务名确认：`:app:tasks --all` 过滤确认存在 `testX64DebugUnitTest` / `testArm64DebugUnitTest`。
- 调用 1（default）：`./gradlew :app:testX64DebugUnitTest :app:testArm64DebugUnitTest --tests '*RuntimeMountGuardTest' --tests '*RuntimeResetMountGuardTest' --tests '*GuestAgentsModeTest'` → exitcode **1**（编译失败，1m 28s）。
- 调用 2（root）：同一命令加 `-Pdsh.rootRuntime=true` → exitcode **1**（同一编译失败，12s）。
- 日志：`tooling/lab/logs/check-root-compat-*.log`；输入 hash：`compat-hashes-before.txt` / `compat-hashes-after.txt`，运行前后 **无变化**（含 `RuntimeInstaller.kt` = `965c039e…`、`RuntimeController.kt` = `02cac60a…`），无需复验。

## 失败原因（最小根因，单一来源）

`RuntimeInstaller.kt` 的 KDoc 嵌套注释不平衡导致整个文件尾部被吞进注释：

- `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeInstaller.kt:139` 和 `:142`：文档注释正文中写了 `/proc/*/mountinfo`，其中的 `/*` 在 Kotlin 里开启**嵌套**块注释（Kotlin 的 `/* */` 可嵌套），每个额外 `/*` 需要自己的 `*/`；行尾的单个 `*/` 不够，注释深度到文件末尾（488 行）仍为 2。
- 级联效应：自 139 行起 `MountEntry`、`MountGuard`、`deleteRecursivelySafely`、`activateRootfs`、`ResetKeep`、`retireRuntime`、`settleReset` 的定义全部落入注释，于是编译器报出：
  - `RuntimeInstaller.kt:488:1 Syntax error: Unclosed comment;`
  - `RuntimeInstaller.kt:56/57/60/84/104/129` 等处 `Unresolved reference 'MountGuard' / 'settleReset' / 'activateRootfs' / 'retireRuntime' / 'deleteRecursivelySafely'`；
  - `RuntimeController.kt:431/444/448` 与 `RuntimePlugin.kt:123` 的 `Unresolved reference 'ResetKeep'` 及其类型推断级联错误。

这些符号实际都在该文件中（MountEntry:140、MountGuard:219、deleteRecursivelySafely:266、activateRootfs:311、ResetKeep:358、retireRuntime:387、settleReset:410），只是被注释吞掉。

## 最小修复建议（不代改，属兼容组文件）

把 139/142 行注释里的 `/proc/*/mountinfo` 改写为不出现 `/*` 的形式，例如 `[proc]/*/mountinfo`、`/proc/<pid>/mountinfo` 或加反引号转义说明；两处各改一个字符序列即可。

## 覆盖与限制

- 未跑全量；只定向三个测试类。
- 未运行 ADB / 模拟器 / 真机；纯 JVM 单测。
- `-Pdsh.rootRuntime=true` 未能验证：编译在 BuildConfig 生成后的 Kotlin 编译阶段失败，root 分支（`ROOT_RUNTIME=true`，applicationId `io.github.rakanrkk.dsh_su`）未实际编译通过，**不得据此次结果宣称 root 构建通过**。
- 未改任何生产/测试源码；`RuntimeMountGuardTest.kt` 等 hash 记录见 logs 目录，供后续修复后复验比对。
