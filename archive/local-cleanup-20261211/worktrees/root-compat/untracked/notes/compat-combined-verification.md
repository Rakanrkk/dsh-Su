# root-compat 七文件组合验证（2026-11-03）

## 基线

- 仓库：`/home/rakan/projects/dsh-Su-worktrees/root-compat`
- 分支 `feat/root-permission-ux`，HEAD `d0d6854b3c9b72b94bc87acf4be9e51ce63656da`
- 冻结集核实：7 个 tracked 文件均 modified；`notes/root-compat-test-results.md`、`notes/root-self-grant-core.diff` 未跟踪，验证过程未触碰

## 本任务唯一改动

- `app/test/access/access_flow_test.dart:71` 首屏标题断言 `想让 DSH Go 帮你做哪些事` → `想让 dsh-Su 帮你做哪些事`，对齐 `app/lib/l10n/app_zh.arb:19` 当前品牌文案；1 行替换，未批量改其他断言

## 文件 SHA256 与改动 stat

| 文件 | SHA256 | +/- |
|---|---|---|
| `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/BackgroundControl.kt` | `8e421bc5331301ffee505da7cd64dc8ccd770907c3426dcdd2202cc4f738291d` | +12 -0 |
| `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/background/RootStarter.kt` | `892218d060f2051bbed1ee363c4bc31eea0b931c0821ad620d8c6be8ecc38c02` | +14 -0 |
| `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt` | `aed0f60058c5dd9335cfada868f805b3b4df0937b8c3367f8a0eea504bfb1d78` | +5 -0 |
| `app/lib/ui/onboarding/access_step.dart` | `7a12c50777b38cc185722c97b6d89a18ee8d758842e8da6cc6f18c07d252685c` | +2 -26 |
| `app/test/access/access_step_root_storage_test.dart` | `40b30d0e9a1a7b9378faaa6ebb3c1ab38258644c1c61b5f8d5b4597bc5828b01` | +14 -2 |
| `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/DshProcess.kt` | `34a32e1556b8cbc9f536426ceca2ed55ac69d365826c899923849abc5ae3cb23`（与要求一致） | +2 -3 |
| `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/DshRuncClient.kt` | `6a52c6e959e41a4952128441f1df4e4e797ad8eb8001e0b9d7533b3061ff91f9`（与要求一致） | +13 -1 |
| `app/test/access/access_flow_test.dart` | `8fb819cfc51e05106cae269bc4e3e788c9028adf78aa2631cc574d7e377e5c1b` | +1 -1 |

## 验证命令与结果

环境：`source tooling/env.sh`（JAVA_HOME=17，ANDROID_HOME，FLUTTER_ROOT）。Gradle 均通过 `flock ~/.cache/dsh-go/gradle.lock` 持久共享锁执行，未冷构建、未清缓存。

1. Kotlin root debug main + unit-test sourcecompile
   - `./gradlew --console=plain -Pdsh.rootRuntime=true :app:compileX64DebugKotlin :app:compileX64DebugUnitTestKotlin`
   - BUILD SUCCESSFUL 18s，206 actionable tasks（25 executed / 181 up-to-date），EXIT=0
2. Kotlin root release main sourcecompile
   - `./gradlew --console=plain -Pdsh.rootRuntime=true :app:compileX64ReleaseKotlin`
   - BUILD SUCCESSFUL 1m22s，131 actionable tasks（12 executed / 119 up-to-date），EXIT=0
3. Dart root 定向测试
   - `flutter test test/access/access_step_root_storage_test.dart test/access/access_flow_test.dart --dart-define=DSH_ROOT_RUNTIME=true`，`DSH_TEST_FONT_DIR=/usr/share/fonts/opentype/noto`
   - All tests passed，16/16 PASS，EXIT=0
4. Kotlin 定向单测（self 权限协议 / DshProcess binds/session / 运行时生命周期）
   - `./gradlew --console=plain -Pdsh.rootRuntime=true :app:testX64DebugUnitTest --tests ...SelfGrantsTest --tests ...DshProcessRootSessionTest --tests ...RuntimeProcessOwnershipTest`
   - BUILD SUCCESSFUL 3s，230 actionable tasks（18 executed / 212 up-to-date），EXIT=0
   - SelfGrantsTest 4/4，DshProcessRootSessionTest 3/3，RuntimeProcessOwnershipTest 9/9，合计 16/16 PASS，0 failures / 0 errors

`flutter analyze` 未重跑：输入与既有结果一致（本任务仅改 1 行测试断言字符串，不改 lib 源码）。

## 未覆盖与剩余问题

- 未运行设备端验证、未构建整 APK、未 commit：任务边界不允许
- Kotlin 编译输出含既有 deprecation warnings（BackgroundControl allNetworks 等），与本次改动无关，未处理
- 无功能失败；`DSH Go` 品牌字样在测试注释与 app 内其他 ARB 文案中仍有多处（如权限路径提示），不属于本任务授权范围
