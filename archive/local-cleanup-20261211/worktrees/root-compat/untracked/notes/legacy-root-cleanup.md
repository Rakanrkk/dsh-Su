# legacy-root-cleanup

## 基线

- worktree `/home/rakan/projects/dsh-Su-worktrees/root-compat`，分支 `feat/root-permission-ux`，起始 HEAD `37448cef32ae4af9cd71410ab8a6ff1129a27ee8`（已核）。
- owner 范围：runtime 五源文件、root-runtime 资产、两个对应测试；未触碰 RuntimeController / BackgroundControl / RootStarter / PrivCore / Protocol / Dart。
- 未运行 Gradle 编译或测试；按主代理指令等待冻结后由独立 verifier 组合验证。

## 删除与保留

- 删除生产死链：`DshProcessRoot.plan` / `stageScript`、`DshProcessRootIntegration.kt`（`DshProcessRootSession`）、`app/android/app/src/main/assets/root-runtime/supervisor.sh` 与 `runtime.lock`。
- `RootLaunch.kt` 只保留 `RootLaunch.Bind` 及其绝对路径、非根路径校验；`DshRuncClient.Session.start` 继续消费该类型。
- `DshProcessRoot.kt` 只保留 `bind("host:guest")` 归一化；所有 caller 指定 host/guest 都交给 `RootLaunch.Bind` 校验，未重建任何无条件 PhoneStorage binds。
- `DshProcess.startRoot` 删除 plan/stage，直接传 caller `guestArgv`、`effectiveGuestEnv`、`binds.map(DshProcessRoot::bind)` 给现有 `DshRuncClient.Session.start`；删除重复的 `[dsh-app] launch method: root-chroot` 行。
- 原有 `runcSession`、`engineAlive`、stop / await / reportRootExit 生命周期、`RuntimeProcessOwnership`、runc / cgroup / RootService 逻辑未改。

## 验证

- 已核 HEAD；tracked 变更共 8 文件，diffstat `30 insertions(+), 1231 deletions(-)`。
- tracked 死链引用扫描 0 命中；生产保留引用只有 `RootLaunch.Bind`、`DshProcessRoot.bind` 与 runc `session.start`。
- Kotlin 大括号数（字符级，非编译证明）：`DshProcess.kt 161/161`，`DshProcessRoot.kt 3/3`，`RootLaunch.kt 5/5`，`RootLaunchTest.kt 8/8`。
- 未删除 tracked `tooling/test_root_supervisor.sh`、`tooling/dbg.sh`：当前 HEAD 均不存在，git grep 无旧 supervisor 引用。
- 未运行旧 supervisor / unshare 脚本；未触碰 notes / patch / log；未 Git commit、push、设备或整 APK 验证。

## SHA256

- 删除前 HEAD blob：
  - `supervisor.sh` `be798bc50d1c68e36e463f7529059550bcf2d225b66f475633907677ed98ed9f`
  - `runtime.lock` `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`
  - `DshProcessRootIntegration.kt` `58f131405afa3033a239e911f54c9f93154356f5d2b4800cf2df3fd3c46a917c`
  - `DshProcessRootSessionTest.kt` `7aadc093693d7bdccf6cf928639d47f25c1862be09a15fcd9a8a303f529ab64e`
- 修改后工作树：
  - `DshProcess.kt` `e4e2590e9543b778a5b626d219cfe37e2178fb8694afa371772aba0aa892c24f`
  - `DshProcessRoot.kt` `df47474d101089ccd1567631bb54d53e595d02e0e37b12707b48f6054ffbe91c`
  - `RootLaunch.kt` `cefa863731af77021fe71075a7850870adf201409324d11bc0678497005a4103`
  - `RootLaunchTest.kt` `9622fe6f5b7c14fbbe1ea04d9c3a0d4f53775810f9c60cfe7c6604fdd288d327`

## 白名单复核

- 来源证据：`DshProcessRoot.bind` 首次出现在 commit `912273b`，与旧 supervisor plan 同批；当时注释明确 `Manifest alias noise is dropped`。
- 当前 caller 证据：`RuntimeController.kt:319` 以共享开关 + 权限 + `PhoneStorage.binds()` 非空做 gate，`:362` 只传 `PhoneStorage.binds()` 或空表；`DshProcessRoot` 不掌握策略。
- runc 路径证据：`DshRuncClient.Session.start` 直接把每个 `RootLaunch.Bind` 写为 OCI `rbind,rprivate` mounts，没有 `/sdcard`、`/storage` 以外的领域约束。
- 结论：白名单是旧 supervisor 遗留，不是成熟 runc 路径的真实约束；已删除，并保留 `RootLaunch.Bind` 的绝对/非根校验。

## 冻结后测试建议

- `RootLaunchTest` 只保留 `bindRequiresAbsolutePaths`、`bindKeepsCallerSpecifiedGuest` 和 `bindRejectsRootAndRelativePaths`。
- `DshProcessRootSessionTest.kt` 已随 `DshProcessRootSession` 删除。
- 建议冻结后先组合构建 `-Pdsh.rootRuntime=true`，再 targeted：`RootLaunchTest`、`DshRuncClient` / startRoot 相关现有测试；结果只能由 verifier 声明 runtime pass。

## 未解决问题

- `docs/design/root-runtime.md` 第 37-38、139 行仍描述旧 supervisor / runtime.lock；按分工未改文档，建议 Argon 统一改写。
