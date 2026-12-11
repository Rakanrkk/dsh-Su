# WSL 开发环境

2026-11-03，Ubuntu-24.04，用户 rakan。

## 目录与入口

- 源码：`/home/rakan/projects/dsh-Go`，分支 `root-runtime`。
- origin：`https://github.com/Rakanrkk/dsh-Go.git`。
- upstream：`https://github.com/ccch1mneyyy/dsh-Go.git`。
- 工具：`/home/rakan/dev`。
- 环境加载：在项目根目录执行 `source tooling/env.sh`。
- 检查入口：`bash tooling/check-dev-env.sh`。
- 验证日志：`/home/rakan/.cache/dsh-go`。

## 已安装并核对

| 工具 | 版本 |
|---|---|
| Flutter | 3.47.7 |
| Dart | 3.13.5 |
| OpenJDK / javac | 17.0.20.1 |
| Node.js | 24.22.1 |
| Android SDK / Build Tools | 36 / 36.0.0 |
| Android NDK | 28.2.13676358 |
| CMake（Android SDK） | 3.22.1 |
| Android platform-tools | 37.0.1 |
| Gradle（项目 wrapper） | 9.3.1 |

JDK 和基础构建依赖通过 Ubuntu apt 安装；Flutter、Node 与 Android 工具放在用户 dev 目录。Flutter 下载使用上游脚本指定版本和 SHA-256；Node 下载使用官方 SHA256SUMS。Flutter 资产使用 flutter-io 镜像，Dart 包使用 pub.dev，保留仓库锁文件。

## 验证结果

- Flutter doctor：Flutter、Android toolchain、Android 许可证、网络资源通过。
- `flutter pub get --enforce-lockfile`：通过，`app/pubspec.lock` 无差异。
- `app/android/gradlew --no-daemon help`：BUILD SUCCESSFUL，首次加载 5m 42s。
- 运行时构建所需宿主工具齐全；完整 arm64 运行时构建另行进行。
- 未安装模拟器、Linux 桌面 GTK 开发环境和 WSL Chrome；Android 开发不依赖它们。
- 尚未完成 APK 构建和 root App 真机加载。

## 首次环境检查发现的问题

已用登录和非登录 Shell 脚本核对，rakan 的 PATH 正常，无需修改 profile。Windows 到 WSL 的多层命令参数可能重解释引号和变量；复杂步骤使用 UTF-8 LF 脚本文件后运行，不依据受损的内联命令判断工具缺失。

Flutter 包镜像切换会重新解析 hosted 依赖；本项目使用 pub.dev 与 `--enforce-lockfile`，避免环境准备顺带升级依赖。

仓库未跟踪 gradlew 和 wrapper jar；本地从 Flutter 自带 gradle_wrapper 资产生成，保留仓库的 Gradle 版本配置。
