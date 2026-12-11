# dsh-Su 真机改进建议（issue 草稿）

实测环境：OnePlus PLK110 · Android 17 (SDK 37) · KernelSU · 内核 6.12.69-android16 · dsh-Su 1.2.0-dev.1 · 运行时 r17-dsh0.2.2-rc.1-node24.22.1-ubuntu24.04.5 · 手机 LAN IP <lan-device-ip>

| # | 标题 | 类型 | 优先级 | 估算 |
|---|------|------|--------|------|
| 01 | 运行时 rootfs 属主为 App uid，破坏 sshd 等 StrictModes 服务 | bug | P1 | 0.5 天 |
| 02 | 容器内 `mkdir(".")` 返回 EINVAL，导致 tar/dpkg/apt 全部失败 | bug/兼容 | P1 | 0.5–1 天 |
| 03 | 内置 SSH 入站服务（远程访问运行时） | feature | P1 | 2–4 天 |
| 04 | 用 supervisord/s6 替代 systemd，并文档化内核限制 | feature/docs | P2 | 2–3 天 |
| 05 | 可选安全档位与容器资源限额 | feature | P2 | 2–3 天 |

其他小改进见 06-notes.md。

所有结论都来自本机实测（复现命令随文附上），代码位置引用自源码 tag v1.2.0-dev.1。
