# 容器内 `mkdir(".")` 返回 EINVAL，导致 tar / dpkg / apt 全部失败

**类型** bug（环境兼容） · **优先级** P1 · **环境** kernel 6.12.69-android16, KernelSU, Seccomp=0

## 复现

```
$ python3 -c "import os; os.mkdir('.')"
OSError: [Errno 22] Invalid argument: '.'

# 裸 syscall 同样复现（ctypes → mkdirat），且 f2fs、tmpfs 都复现
# Seccomp: 0 / Seccomp_filters: 0，不是 App 沙箱或 seccomp 造成
```

普通 Linux 上 `mkdir(".")` 应返回 `EEXIST`，这里返回 `EINVAL`。后果：

```
$ tar -xf foo.tar            # 任何含 "./" 条目的包
tar: .: Cannot mkdir: Invalid argument

$ dpkg-deb -e pkg.deb /tmp/x
dpkg-deb: error: tar subprocess returned error exit status 2

$ apt install -y 任意包        # 全部失败
```

所有 Debian 包都带 `./` 条目，因此运行时内 **apt 完全不可用**。

## 已验证的临时绕过

把 `/usr/bin/tar` 换成包装脚本，解包时加 `--strip-components=1`（Debian 包成员均以 `./` 开头，等价路径）：

```sh
#!/bin/sh
for a in "$@"; do
  case "$a" in
    -x|--extract) exec /usr/bin/tar.real --strip-components=1 "$@";;
  esac
done
exec /usr/bin/tar.real "$@"
```

绕过之后 `apt install openssh-server` 成功。

## 建议

1. 镜像构建层内置这个兼容层（不要依赖用户手动改；rootfs 更新会覆盖）
2. 预装常用包（openssh-server、curl、jq、htop…），减少运行时 apt 依赖
3. `docs/` 增加 known-issue 与复现命令
4. 该行为在裸 syscall 复现，疑似 ROM/内核补丁或 root 相关内核模块（本机装了 susfs_guard_lkm 等），建议向 ROM/内核侧反馈；App 侧先兜住

## 参考

- `runtime/build-runtime.sh:47-74`（版本与附加包钉死处，预装/兼容层放这里）
