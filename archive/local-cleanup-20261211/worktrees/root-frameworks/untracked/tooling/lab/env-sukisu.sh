#!/usr/bin/env bash
# 用法：source 本文件进入 SukiSU 5586 实验环境；不要在 magisk 5580 使用。
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=/home/rakan/dev/android-sdk
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export DSH_LAB_PORT=5586
export DSH_LAB_SERIAL=emulator-5586
export DSH_LAB_NAME=dsh-su-sukisu-api36
export DSH_LAB_HOME=/home/rakan/dev/avd/profiles/sukisu
export PUB_HOSTED_URL=https://pub.dev
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
