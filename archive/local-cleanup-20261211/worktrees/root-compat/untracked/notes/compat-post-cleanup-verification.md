# root-compat 37448ce + legacy cleanup + permissions 组合验证（2026-11-03 14:30 前后）

## 基线

- 分支 `feat/root-permission-ux`，HEAD `37448cef32ae4af9cd71410ab8a6ff1129a27ee8`
- 两 writer 已 source freeze；本任务不改源码，失败如实报告

## 冻结集 diff stat（git diff HEAD）

15 files changed, +148 −1242

| 文件 | +/- | SHA256 |
|---|---|---|
| `BackgroundControl.kt` | +20 −8 | `319d9b9b7a830f746438de266296e2ba09c0a2363f4c3307f06db7e6a4b02dd7` |
| `PrivilegedDisplayCore.kt` | +37 −5 | `1e46e44a118bd842613327e6a089e978e58c6f2a58309e2b1d8e7dcb348abc78` |
| `PrivilegedProtocol.kt` | +10 | `04ca8a260e562b9599ea3e65c1f3b7c20f2d4fda5ed8c0061e113fbd7099c60f` |
| `RootStarter.kt` | +13 −5 | `eb2208d61cdf9539e4ddfed814124913687c7e4a0ca29fb8b4b1304fb5f8f0c3` |
| `RuntimeController.kt` | +15 | `47aafdd9bba60de2adabe53cf51384d11d2d022c8ac045b946f4f2c3b2139076` |
| `DshProcess.kt` | +16 −8 | `e4e2590e9543b778a5b626d219cfe37e2178fb8694afa371772aba0aa892c24f` |
| `DshProcessRoot.kt` | +5 −76 | `433a761dd50db8ef5efe5a393e933225d6632a8170a15fc7da819326a6c58d46` |
| `RootLaunch.kt` | −194 | `cefa863731af77021fe71075a7850870adf201409324d11bc0678497005a4103` |
| `DshProcessRootIntegration.kt` | 删除(−170) | — |
| `supervisor.sh` | 删除(−476) | — |
| `runtime.lock` | 删除(空) | — |
| `SelfGrantsTest.kt` | +11 −2 | `49713778fde3b7782342183da2e4f49eeff6ad6b866a39334187f604d431b57f` |
| `SelfGrantsResultTest.kt`（新增） | +26 | `e665e963dcda1f050b92af6ea685e3dc82c3cf58d472982458b0880fbd6f7eb8` |
| `RootLaunchTest.kt` | −211 | `9622fe6f5b7c14fbbe1ea04d9c3a0d4f53775810f9c60cfe7c6604fdd288d327` |
| `DshProcessRootSessionTest.kt` | 删除(−118) | — |
| `access_step_root_storage_test.dart` | +23 | `f1b68aab7c2d499733aff7e76475d123c9ab7bda599cb2a3c3b2ad121f5a919e` |

RootLaunchTest 保留 3 个真实 bind 用例：bindRequiresAbsolutePaths / bindKeepsCallerSpecifiedGuest / bindRejectsRootAndRelativePaths，无 whitelist。

`RootSupervisor` 全仓引用 0（rg 全文，排除 lock/log/notes）。

## 编译与测试结果

环境：`source tooling/env.sh`（JDK 17），`flock ~/.cache/dsh-go/gradle.lock`，`-Pdsh.rootRuntime=true`。

1. 组合 sourcecompile（一条命令三任务：compileX64DebugKotlin + compileX64DebugUnitTestKotlin + compileX64ReleaseKotlin）
   - 命令：`./gradlew --console=plain -q -Pdsh.rootRuntime=true :app:compileX64DebugKotlin :app:compileX64DebugUnitTestKotlin :app:compileX64ReleaseKotlin`
   - **EXIT=1，BUILD FAILED in 14s**
   - 失败任务：`:app:compileX64DebugKotlin`（release/test sourcecompile 因主源码同一批错误不可能通过；首次长输出确认 debug compile 失败后 release 任务启动但输出被截断，故用 -q 重跑确认）
2. 定向单测（SelfGrantsTest / SelfGrantsResultTest / RootLaunchTest / RuntimeProcessOwnershipTest）
   - 命令：`./gradlew --console=plain -q -Pdsh.rootRuntime=true :app:testX64DebugUnitTest --tests ...SelfGrantsTest --tests ...SelfGrantsResultTest --tests ...RootLaunchTest --tests ...RuntimeProcessOwnershipTest`
   - **EXIT=1**，被同一批 compileX64DebugKotlin 编译错误拦截，测试未执行

## 编译错误清单（与当前源码逐行核实一致）

1. `BackgroundControl.kt:283:58` — `Environment.isExternalStorageManager(app)`：SDK 无 Context 参数重载（公开 API 是 `isExternalStorageManager()` 无参或 `isExternalStorageManager(File)`），传 `app: Context` 类型不匹配
2. `PrivilegedDisplayCore.kt` 多处：
   - `Manifest` 未解析（缺 `import android.Manifest`），行 742×2 / 764 / 765
   - `getPackageUidAsUser` 未解析（行 757，需 API 24+ 且 compileSdk 支持范围内）
   - `OPSTR_MANAGE_EXTERNAL_STORAGE` 未解析（行 765，API 30+；当前 compileSdk 可能低于 30）
   - `setUidMode` 未解析（行 770，API 29+）
   - `setMode` 未解析（行 777，AppOpsManager.setMode 是 hidden `@RequiresPermission` API？需核对 compileSdk）
   - 行 778 参数类型 Int vs String 不匹配
3. `RootStarter.kt:109` — `Build` 未解析（缺 `import android.os.Build`）
4. `DshProcessRoot.kt:7-8` — `trimEnd("/")` 无匹配重载：trimEnd 接受 CharArray 或 predicate，不接受 String；应为 `trimEnd('/')` 或 `trimEnd { it == '/' }`

## selfGrantComplete 语义疑点（编译修复后单测预计失败）

`PrivilegedProtocol.kt` 的 `selfGrantComplete` 实现：`failedPermissions` 是 `permissions` 的非空子集时仍返回 true，只拒绝 ok=false / unknown failure / size 超集。
`SelfGrantsResultTest.partialFailuresAreNotACompleteGrant` 预期 `failed=[POST_NOTIFICATIONS]` 时 false。
当前实现对该输入返回 true → 编译修复后该测试预计失败，需 owner 决定实现或测试意图。

## Dart 测试状态

- writer 已跑 rootstorage 3 + flow 14 = 17 pass；当前 `access_step_root_storage_test.dart` SHA `f1b68…` 含新增 overlay 用例，输入未再变，复用 writer 结果
- 本任务未重跑 Dart 测试、未跑 flutter analyze（无 Dart prod 改动）

## 未覆盖与边界

- 未跑 full APK / lint（root-compat 尚未包含 root-launch f960 manifest 修正，已知后续 merge 需要，不 suppress）
- 未跑 guide_sync（本任务无 guide 改动；已知品牌基线失败非本次 root bug）
- `app/android/9`（untracked 0B）保留不删
- 本任务不修源码、不 commit；以上编译失败与语义疑点交 owner
