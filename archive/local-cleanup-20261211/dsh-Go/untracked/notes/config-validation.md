# 构建配置层验收（root-runtime 独立基础层）

2026-11-03，分支 `root-runtime`（HEAD `8fe1c1c`，root 配置块为工作树未提交改动）。本次验收只覆盖已完成的独立基础层：构建入口参数、更新源 dart-define override、Gradle 身份切换。不含完整 APK、不含编译中的 root 后端、不跑全量测试、不碰模拟器/设备；未 commit/push。

## 环境与工具链

WSL Ubuntu-24.04 · Flutter 3.47.7（Dart 3.13.5）· OpenJDK 17.0.20.1 · Gradle wrapper 9.3.1（AGP 9 系）· `tooling/env.sh` 加载。验收期间为本会话唯一 Gradle owner，无锁冲突；结束后 daemon 已 `--stop`。

## 结果

| # | 验收项 | 入口 | 结果 |
|---|---|---|---|
| 1 | `build-root-apk.sh` dry-run 参数保留 + dart-define override | `tooling/test_build_root_apk.sh` | **PASS** |
| 2 | override 真实性负对照 | `root_update_config_sources_test.dart` 不带 define | **PASS**（失败点正确） |
| 3 | 原版 defaults 更新源 | `mirror_config_test.dart`（无 defines） | **PASS**（17/17） |
| 4 | Gradle `generateArm64DebugBuildConfig` + `processArm64DebugMainManifest` 两侧 | `-Pdsh.rootRuntime=true` vs 缺省 | **PASS** |

CI workflow：`ci.yml`、`upstream-sync.yml` PyYAML 解析通过（parser 级；actionlint 深检未装，留给另 reviewer）。

## 证据摘录

**1. tooling 测试**（`01-test_build_root_apk.log`）：末行 `root build identity checks passed`。含两部分：带 `--dart-define DSH_UPDATE_REPO=Rakanrkk/dsh-Su` 的 sources 测试通过；`build-root-apk.sh --dry-run -f arm64 -n 10261100 --build-name 1.0.0` 输出含 `dsh.rootRuntime=true`、四个 dart-define、无 `DSH_BETA_CHANNEL_TOKEN`。

**2. 负对照**（`02-negative-control-no-define.log`）：同一用例不带 define 时失败，失败点是值断言而非环境问题：

```
Expected: 'Rakanrkk/dsh-Su'
  Actual: 'ccch1mneyyy/dsh-go'
```

证明 override 由 `--dart-define` 编译期真实生效，默认值是 upstream；`root_update_config_test.dart` 本身只是指向 tooling 入口的桩，单独跑它不构成 override 验证。

**3. mirror defaults**（`03-mirror-config-defaults.log`）：defaults 组断言原版 `ccch1mneyyy/dsh-go` 全链（dl.dshtui.com feed、GitHub、加速器、API 最后）不变，`All tests passed!`。

**4. Gradle 两侧**（`04a/04b/04d/04e` 日志，快照 `05-gradle-snapshots.log`、`20261103-041109/`）：

| 生成物 | 缺省 | `-Pdsh.rootRuntime=true` |
|---|---|---|
| `BuildConfig.ROOT_RUNTIME`（arm64/debug） | `false` | `true` |
| merged manifest `package`（applicationId） | `io.github.ccch1mneyyy.dsh_app` | `io.github.rakanrkk.dsh_su` |
| application `android:label` | `DSH Go` | `DSH SU` |
| provider authorities | `io.github.ccch1mneyyy.dsh_app.*` | `io.github.rakanrkk.dsh_su.*` |

生成物路径：`app/build/app/generated/source/buildConfig/arm64/debug/io/github/ccch1mneyyy/dsh_app/BuildConfig.java`（BuildConfig 包名跟随 namespace，applicationId 切换体现在 manifest `package` 与 `${applicationId}` authorities 替换）；`app/build/app/intermediates/merged_manifest/arm64Debug/processArm64DebugMainManifest/AndroidManifest.xml`。两侧任务均从 UP-TO-DATE 翻转为重执行，属性开关真实生效。BuildConfig/manifest 任务只验证身份层，不构成 APK 构建验证。

## 输入哈希

本次结果对应以下输入（完整 16 位组合 key `c1617eeaf82dc052`，逐文件 sha256 见 probe 记录；输入未变不重跑）：

```
02fdf9573b383bd7…  tooling/build-root-apk.sh
3637af6d21437e68…  tooling/test_build_root_apk.sh
f1cf85567c0ed0c0…  tooling/build-apk.sh
8a3fd96c45c66a8b…  tooling/env.sh
eed756ef3f6ca21d…  app/test/update/root_update_config_sources_test.dart
2c59a781a248550c…  app/test/update/root_update_config_test.dart
6760a7ba85be08d8…  app/test/update/mirror_config_test.dart
3055e0f37c94374a…  app/lib/update/update_config.dart
78e9faabdb2ff535…  app/android/app/build.gradle.kts
6d08d62f03b579bc…  app/android/app/src/main/AndroidManifest.xml
```

## 测试入口的环境要求

App 的 `flutter_test_config.dart` 强制加载 CJK 测试字体，缺省路径 `/usr/share/fonts/noto-cjk` 在本机不存在；本机有效路径是 `DSH_TEST_FONT_DIR=/usr/share/fonts/opentype/noto`（`tooling/test_build_root_apk.sh` 已设置）。不带该变量直接跑任何 app 测试会在加载阶段失败，属于环境缺字体，不是被测配置的问题。

## 观察（非阻断）

- **label 约定**：当前工作树自洽采用 `DSH SU`（`build.gradle.kts` ↔ manifest 产物 ↔ `docs/dsh-su.md`、README 中英文一致）；`dsh-Su` 是仓库名。`app/build/app/intermediates/merged_manifest/arm64Release/` 下 03:34 的 release 中间产物仍是旧值 `dsh-Su`（label 改名前遗留），下次 release 构建会自然重生成；判定构建产物时不能拿它当现值。
- Gradle 配置期警告（与本次验收的层无关、上游/工具链级）：`android.builtInKotlin=false`/`android.newDsl=false` 将在 AGP 10 移除；`flutter_webrtc` 应用 KGP，Flutter 未来版本将拒绝；`extractNativeLibs` 建议移到 packaging DSL；debug manifest 的 `READ_PHONE_STATE` remove 标签已无对象可删。均不阻塞基础层验收，留待统一升级时处理。
- `.github/workflows/pr-gate.yml`、`.github/scripts/pr-intake/`、`.github/APPROVED_CONTRIBUTORS` 在工作树中删除（fork 关闭外部 PR 门禁的改动方向），本次只做了存在文件的语法检查，未评审该删除。

## 未运行

- 完整 APK 构建、root 后端编译（尚在写）。
- 全量 `flutter test`、dsh_client/dsh_remote/plugin-kit 测试（不在本层验收范围）。
- 模拟器/真机、安装启动（按硬规则另行真机验证）。
- CI 的 actionlint 深检（本机无该工具，避免装工具扩张范围）。

## 重跑

```bash
bash tooling/lab/check-config.sh        # 输入未变时直接复用 results.tsv 记录
bash tooling/lab/check-config.sh --force
```

退出码 0=PASS、1=FAIL、2=Gradle 被占用（只报告不杀）。日志目录 `notes/config-validation-logs/`：
`01-test_build_root_apk.log`、`02-negative-control-no-define.log`、`03-mirror-config-defaults.log`、`04a-gradle-default.log`、`04b-gradle-root.log`、`04d/04e-gradle-{a2,b2}.log`、`04c-gradle-both-sides.log`、`05-gradle-snapshots.log`、`06-ci-yaml-check.log`、`20261103-041109/`（check-config.sh 首次全量运行）、`results.tsv`（hash→结果台账）。
