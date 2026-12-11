# WSL ADB 服务

2026-11-03，WSL mirrored networking 将 `127.0.0.1/8` 的 TCP/UDP 按优先级 1 路由到 `loopback0` 和 host gateway。5037 无监听时，ADB 客户端的 `host:version` 连接等待超时，`adb-service ensure` 在默认 15 秒及 60 秒超时下均以 code 124 失败；没有残留 adb 进程或监听。

本机工作绕行使用 ADB 原生 `localfilesystem:` 服务 socket `/tmp/dsh-su-adb.sock`。专用 `adb-dsh` 包装脚本设置 `ADB_SERVER_SOCKET=localfilesystem:/tmp/dsh-su-adb.sock`、`ADB_MDNS_AUTO_CONNECT=0`，然后调用 SDK 内 adb；每条设备命令须指定自己的 `-s SERIAL`。不要对空缺的 5037 重复运行 `ensure`。包装脚本已用 `devices -l` 验证。

Cuttlefish APatch 的 ADB listener 为 6520，fastboot 为 7520；WSL 到 6520 的 TCP 探测成功。随后只读 `devices -l` 已列出 `127.0.0.1:6520`，状态为 `device`。本次工作没有对设备运行 shell、安装或其他设备命令；guest 验收由 APatch 负责人执行。四台 Android 模拟器当时未运行；`cf-apatch-boot1.service` 仍 active。

一次诊断误运行完整环境变量查询，结果未写入文件或外发；以后只查询所需的单个变量，不输出完整环境。