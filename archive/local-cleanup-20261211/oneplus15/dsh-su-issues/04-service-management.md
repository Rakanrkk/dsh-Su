# 服务管理：用 supervisord/s6 替代 systemd，并文档化内核限制

**类型** feature + docs · **优先级** P2 · **估算** 2–3 天

## 事实

- 宿主内核 `CONFIG_PID_NS` 与 `CONFIG_USER_NS` **均未开启**（`/proc/config.gz` 实测）；`unshare --pid` 返回 EINVAL
- runc 模板只有 mount namespace（`DshRuncClient.kt:54`）
- systemd 需要 PID1 + 专用 PID ns + cgroup 委派 + dbus，四者全缺；源码里加 `{"type":"pid"}` 会让 runc 直接失败
- 结论：**systemd 不可行且不值得**（除非自编译 GKI）

## 建议

1. 入口脚本可选启动 supervisord（或 s6/runit），提供 `supervisord.conf` 模板与示例服务
2. App 侧提供「服务」页：列出服务、启停、看日志（复用 `DshService.kt:135` 前台服务与 `RuntimeController.kt:1021,1068-1076` 自愈逻辑）
3. `docs/design/root-runtime.md` 增加「不支持 systemd / docker / 嵌套容器」及替代方案说明
4. 开机自启走 KSU 模块 `service.sh` 或 App 自启开关

## 收益

用户要的「开机自启 + 崩溃重启 + 日志」三件事覆盖，避免用户反复折腾 systemd 后失败。
