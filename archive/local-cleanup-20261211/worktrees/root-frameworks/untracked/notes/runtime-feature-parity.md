# 候选 62：运行环境功能对照

审计基线：上游 `8fe1c1cd804ad763dd357bc1dec4b2cbfdc6f7fa`；候选 `ded0e900996823989fe0fabf80c64df99e2efd70`。只读检查源码与运行时清单；未启动 VM、模拟器或设备。

## 待 probe 的行为差异

`app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/DshRuncClient.kt:45-50,269-299` 把宿主 `/dev` 递归挂载到 guest，并创建私有 `/dev/pts`、`/dev/shm`；没有覆盖 `/dev/random`。原运行时模板 `runtime/lib/rtbuild.py:1328-1330` 把宿主 `/dev/urandom` 映射到 guest `/dev/random`，生成清单 `runtime/out/arm64-v8a/assets/runtime/manifest.json:136-140` 保留了该项。`git blame` 显示此映射随上游初始运行时模板进入；本仓库没有找到说明动机或具体调用方的记录。它是对所有 guest 进程生效的设备别名。

Android common 的 Linux 6.1 与 6.6 `drivers/char/random.c` 显示：`/dev/random` 在 CRNG 未就绪时等待初始化，`/dev/urandom` 读取不等待；CRNG 就绪后的读取都调用相同的随机字节生成路径。候选 62 挂载宿主 `/dev`，保留设备自身 `/dev/random` 的原生行为。原先的 alias 改变了未就绪阶段及相关 poll 语义，但源码证据不能证明它是为规避某次阻塞问题，也不能证明候选 62 在 DSH 实际启动时会发生功能失败。

判断：目前只能记作待 probe 的行为差异，不能据 manifest 不同认定功能回归，也不要求新增 bind。第 63 轮已安排 `nativeentropyread` 与 Node crypto 实测；据其结果再决定是否需要兼容处理。

## 功能路径静态对照

| 原功能路径 | 候选 62 源码证据 | 静态判断 |
|---|---|---|
| 原始 DSH Web argv、用户环境注入、安全恢复 | `DshProcess.kt:239-262` 仍从同一 manifest 组装 argv、替换安全模式入口并注入 caller env；`DshRuncClient.kt:259-267` 写入 OCI argv/env/cwd | 主入口保留；root 运行结果未实测 |
| shell、Node/Python 与 Android 原生命令 | 同一 rootfs 和 DSH argv 交给 runc；`DshRuncClient.kt:45-50,269-290` 提供 `/dev`、`/proc`、`/sys`、`/system`、`/apex` | 执行路径保留；PTY 与各命令可用性需目标环境实测 |
| agent、模型配置、session、MCP、skills、插件 | 运行时发行物与 DSH 补丁清单沿用；升级保留 `/root`，见 `RuntimeInstaller.kt:27-28,167-186`；模型/授权行为仍在 guest DSH | 未发现候选删除这些用户功能的代码；这不是运行验收证据 |
| 手机共享存储 | caller binds 进入 root session，见 `DshProcess.kt:285`、`DshRuncClient.kt:291-299`；开关和授权仍由既有存储流程处理 | 静态保留；挂载效果未实测 |
| 网络与 caller 环境 | `DshProcess.kt:239-248` 保留 caller env 与运行时根路径；manifest 的 guest env 继续沿用 | caller 环境注入保留；DNS 实际解析未实测 |
| 安装、升级、后台服务启停 | `RuntimeController.kt:53,186-207` 选择 root installer 并在安装后授权；升级仍由 `RuntimeInstaller` 激活新 rootfs 并搬回 `/root` | 生命周期入口保留；root 文件属主交由并行 owner 处理 |

Direct/PRoot 选项在 root 构建中不适用，代码明确禁用 Direct 可用性并固定走 root backend；这是运行后端切换，不是 agent 授权模式。PTY、命令集合、MCP/skills 与 ROM 网络行为因本审计不启动运行环境，仍缺实际调用证据。

## 记账

- 范围：指定 upstream 到候选 SHA 的代码差异；聚焦本机运行时和原版 DSH 用户功能。
- 工作区：`root-launch` 有既存未提交文件；未读取或改动它们。
- 验证：只读源码检查；未运行测试、构建、VM、模拟器、ADB 或设备。
- Memory registry：`dsh-Su|dsh-go|SukiSU` 无相关命中。