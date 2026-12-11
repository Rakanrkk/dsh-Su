# 原版 arm64 runtime 底座

2026-11-03，分支 `root-runtime`。底座来自官方 Release，用于后续 root 开发打包。

## 版本与来源

- App Release：`v1.0.9`，资产 `dsh-go-1.0.9-arm64.apk`。
- Runtime：`r15-dsh0.2.1-rc.4-node24.22.1-ubuntu24.04.5-6c5ff4454b59`，PRoot `5.1.107.98`，Ubuntu `24.04.5`，Node `24.22.1`，DSH `0.2.1-rc.4`。
- APK SHA-256：`6b8543694b46a44f7c25010c8ef2afbccc1636955b89bbc8d7b6fee995c9d5a1`，Release 自带 `SHA256SUMS` 验证通过。
- 下载目录：`/home/rakan/.cache/dsh-go/release-arm64`。
- 构建日志：`/home/rakan/.cache/dsh-go/runtime-arm64-build.log`。

## 复用步骤

1. 在项目根目录加载 `source tooling/env.sh`。
2. 如 `runtime/out/arm64-v8a` 缺失，从 `/home/rakan/.cache/dsh-go/release-arm64/extract` 恢复 `assets/runtime` 与 `lib/arm64-v8a` 中四个 runtime JNI 库。
3. APK 内 runtime 资产路径为 `assets/runtime/`，runtime JNI 库路径为 `lib/arm64-v8a/`。
4. 产物应位于 `runtime/out/arm64-v8a/assets/runtime` 与 `runtime/out/arm64-v8a/jniLibs/arm64-v8a`，供 Android flavor 直接读取。

## 两层 hash 验证

1. 发行层：Release `SHA256SUMS` 对整包 APK 验证通过。
2. 内容层：`assets/runtime/manifest.json` 声明 `rootfsSha256=f3b26ec9f3391b6402a11e36cac7d3be50fbaecfc67bd55633e48dd549072672`，对提取后的 rootfs 复验通过；`libproot.so`、`libproot-loader.so`、`libtalloc.so`、`libandroid-shmem.so` 与 `manifest.json.jniLibs` hash 逐一一致。

## 必须产物

| 路径 | 大小 |
|---|---|
| `runtime/out/arm64-v8a/assets/runtime/rootfs-arm64-v8a.tar.xz` | 158,276,592 B |
| `runtime/out/arm64-v8a/assets/runtime/manifest.json` | 9,057 B |
| `runtime/out/arm64-v8a/assets/runtime/licenses/*` | 三份许可文件 |
| `runtime/out/arm64-v8a/jniLibs/arm64-v8a/libproot.so` | 255,240 B |
| `runtime/out/arm64-v8a/jniLibs/arm64-v8a/libproot-loader.so` | 18,136 B |
| `runtime/out/arm64-v8a/jniLibs/arm64-v8a/libtalloc.so` | 33,592 B |
| `runtime/out/arm64-v8a/jniLibs/arm64-v8a/libandroid-shmem.so` | 14,432 B |

## 本地构建输入漂移

`runtime/build-runtime.sh arm64-v8a` 未完成：Termux stable 索引已无 `proot 5.1.107.98`，当前为 `5.1.107.102`；官方 pool 对 `.98` aarch64 与 x86_64 均返回 404。脚本按 pin 拒绝替换，属上游输入漂移。首次 Python SHA256SUMS 下载还遇到 GitHub SSL 瞬断，重试后成功。可复用的失败前缓存保留在 `runtime/.cache`，改 pin 升级需另行评估源码影响。
