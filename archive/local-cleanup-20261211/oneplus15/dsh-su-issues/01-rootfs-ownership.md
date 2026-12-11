# 运行时 rootfs 文件属主为 App uid，破坏依赖属主校验的服务

**类型** bug · **优先级** P1 · **环境** dsh-Su 1.2.0-dev.1 / Android 17 / 运行时 r17-dsh0.2.2-rc.1-node24.22.1-ubuntu24.04.5

## 现象

rootfs 顶层目录属主是 App 的 uid（10682），不是 root：

```
$ stat -c '%u:%g %n' / /etc /usr /var /opt
10682:10682 /
10682:10682 /etc
10682:10682 /usr
10682:10682 /var
10682:10682 /opt
```

由此导致 openssh-server 启动后无法登录：

```
Authentication refused: bad ownership or modes for directory /root
Failed publickey for root ...
```

执行 `chown root:root /root` 后立即恢复，可正常登录。

## 影响

- sshd、cron、部分包的 postinst 等按 POSIX 惯例校验 home/rootfs 属主的程序会失败，且报错信息不指向真实原因，用户很难自查
- 任何"root 下应属 0:0"的假设都不成立

## 建议

1. `RuntimeInstaller` 解包/原子换入后执行 `chown -R 0:0 <rootfs>`（或解包时用 `tar --owner=0 --group=0 --numeric-owner`）
2. 安装完成后校验 `/`、`/root`、`/etc` 属主，异常时写诊断
3. 增量升级路径同样处理，避免换回来又变回 App uid

## 参考

- `app/.../runtime/RuntimeInstaller.kt:208-231`（staging 解包 + 原子换入）
