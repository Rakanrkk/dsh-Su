# root-compat 验收记录

## 提交

- 分支 feat/root-compat，commit d57755ce3c8171e33c9c62b0eee1afde72f57f3e
- 范围：GuestSetup / PhoneStorage / RuntimeController / RuntimeInstaller + GuestAgentsModeTest / RuntimeDurabilityTest / RuntimeMountGuardTest（新）/ RuntimeResetMountGuardTest（新）；notes 不入库
- 署名 Rakanrkk + GitHub noreply，无 AI 标记，未 push

## 普通构建定向（-Pdsh.rootRuntime 未设）

命令：source tooling/env.sh; cd app/android; flock ~/.cache/dsh-go/gradle.lock ./gradlew :app:testX64DebugUnitTest --tests <见下>
EXIT=0，61/61 PASS：GuestAgentsMode 8 + RuntimeMountGuard 14 + RuntimeResetMountGuard 6 + RuntimeDurability 3 + DirectUpgradeAlias 7 + RuntimeHomeSwap 2 + RuntimeResetKeep 19 + DirectAliasMarkerBoundary 2

## root 构建定向（-Pdsh.rootRuntime=true，实际 BuildConfig.ROOT_RUNTIME=true 编译）

同上 8 个测试类，EXIT=0，61/61 PASS。root/normal 两分支均编译通过。

## 关键行为修正

- activateRootfs 增加 rootRuntime 参数并从 RuntimeInstaller.rootRuntime 传入：root 构建跳过 DirectLaunch.preservePhysicalAlias，不再把 staging/retired 的 direct config 当作迁移依据，home 不会被 direct alias 逻辑触碰
- activateRootfs 挂载守卫：final retired 清理在 version marker 之后，被拒时 marker 已写入且 rootfs.old 留给下次 settle（下次 install 前置 settleReset 复查）
- GuestSetup 修复常量回归：默认 AGENTS.md 恢复上游原文，root 变体独立生成

## Pending（明确未完成）

- RootMaintenance 统一文件操作接口未接入：strict 删除遇 root 属主残留仍抛 IllegalStateException（"could not delete ... completely"），需要 root 侧文件接口消费；DshProcess 不在本切片范围
- isCleanupConfirmed 已由切片 A 在 c600fff 交付（root-launch 树 RootLaunch.kt：exit <status> clean + 实际退出码一致即确认，不要求 0；incomplete/not-started/mismatch 拒绝）；compat 侧消费在 DshProcess，由 C 切片接入
- 顾问 v1 契约：最终 status 为 supervisor 实际退出码；引擎退出且清理无额外错时沿用 engine code


## 稳定 core 依赖 API（切片 A 已提交，供 B/C/集成读取）

- 来源：feat/root-launch @ 2f9dc66，文件 app/src/main/kotlin/.../runtime/RootLaunch.kt（197 行）+ RootLaunchTest（12/12 PASS）
- RootLaunch.Spec(scriptPath, packageName, appUid, instance, rootfs: File, loader, libraryPath, cwd, binds: List<Bind>, guestArgv: List<String>, suExecutable = DEFAULT_SU, invocation = SuInvocation.COMMAND)
- RootLaunch.Bind(host, guest)：均须绝对路径；host/guest 禁 "/"，guest 另有保留名单（/dev /proc /sys /system /apex 等，validate 阶段拒绝）
- RootLaunch.SuInvocation：COMMAND 形如 su -c "exec <quoted flags>"；ROOT_POSITIONAL 形如 su 0 <flags>（SukiSU/KSU 位置式）
- RootLaunch.launch(spec): List<String>；shellQuote(value)；frame(guestArgv): ByteArray = "argv N" 换行 + 各参数 UTF-8 + NUL（首参数无前导 NUL）
- RootLaunch.parseEvent(line, expectedInstance): Event?：仅接受事件前缀 + 本 instance；exit 事件校验 status 0..255 且 cleanup 属于 clean / incomplete / not-started
- Event(instance, event, fields, raw)；isFinal = event 为 exit 且 fields.size == 2
- isCleanStop(event)：仅 status 0 且 clean（正常成功，不是维护许可）
- isCleanupConfirmed(event, actualExitCode)：final + status 等于实际退出码 + clean；exit 37 clean 合法确认停止；mismatch / incomplete / not-started / 非 final 一律 false
- parseMountInfo(text): List<MountEntry(mountPoint, optionalFields, fsType)>，字段级解析 + 八进制转义；hasPropagationMarks(text)；mountsUnder(text, tree)
- C 接入 DshProcess 时：停止确认用 isCleanupConfirmed（不许用 isCleanStop 当许可）；维护许可另需 supervisor 实际退出码一致 + 锁内复核无活实例/无目标挂载
- validate(spec) 补充：appUid > 0；instance 须为规范 UUID；rootfs 须为存在目录；loader/cwd 绝对路径；guestArgv 非空且首参数必须为 /usr/bin/env；bind guest 不重复且不得落在保留 guest 前缀内；bind host 不得为 / 或 /dev 前缀

## 启动中取消回归

- 之前的生命周期验收覆盖了启动失败与运行后停止，没有覆盖本地 OCI 配置已写、但 `IRootProbe.start` 尚未调用时收到 Stop 的窗口。
- 原判断把进入 `Session.start` 当成已尝试提交；此时 kill 实际可在提交锁内取消，并保证之后不会调用远端 start，但 `notBound` 被误留为未知清理，导致 pending owner 阻止后续 Start/Reset。
- 现在由生产提交门在 `IRootProbe.start` 调用前记录 `submissionAttempted`。门取消发生在该点之前会返回 `notSubmitted`；调用已尝试后抛错仍保持未知。
- 新回归覆盖：本地准备后、IPC 前取消会阻止提交并确认无需容器清理；IPC 调用抛错后不能按未提交确认。
