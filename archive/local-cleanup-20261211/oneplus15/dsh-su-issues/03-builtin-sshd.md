# 功能建议：内置 SSH 入站服务（远程访问运行时）

**类型** feature · **优先级** P1 · **估算** 2–4 天

## 现状

- 只有**出站** SSH 客户端：`app/lib/remote/ssh/ssh_link.dart:52-58`（连远端、校验 host key、复用远端 dsh web、本地转发）、`local_forward.dart:1-14`
- `phone-adb` 是自 ADB 无线调试拿 shell（`AdbStarter.kt:1-4,33`），不是 SSH/端口转发
- 容器内无 sshd，无入站端口能力

## 实测可行性（已在本机验证）

手工 `apt install openssh-server`，配置 `Port 2222` + 仅公钥 + root 登录，绑 `0.0.0.0`：

```
$ ssh -p 2222 root@<lan-device-ip>
Linux 6.12.69-android16-6-g242e1a07f878-ab15865446-4k
```

网络命名空间与宿主共享，绑 0.0.0.0 即 LAN 可达；`/dev/pts` 已是 `newinstance`，pty 正常；无 PID namespace 不影响 sshd。

## 建议实现

1. `build-runtime.sh` 预装 openssh-server（见 Issue 02，不能依赖运行时 apt）
2. 入口脚本（`/bin/sh -c ...`）按开关启动 sshd：建 `/run/sshd`、首次生成 host key
3. App UI：开关 / 端口 / 监听地址（127.0.0.1 | LAN）/ 显示 IP+主机指纹 / 导入公钥
4. 安全默认：仅公钥、默认关闭、LAN 暴露需二次确认
5. 处理 Issue 01 的 `/root` 属主问题（chown 或 StrictModes no）

## 价值

用户在 PC 上直接操作运行时（编辑器、git、构建），比手机小屏强得多；也给「远程运行时」提供本地入口。
