# 可选安全档位与容器资源限额

**类型** feature · **优先级** P2 · **估算** 2–3 天

## 现状

- runc 模板无 seccomp、无 capabilities 限制、`noNewPrivileges:false`（`DshRuncClient.kt:33-58`）——这是「最高权限」定位的有意设计，但缺少收紧选项
- `/system`（只读 erofs）与 `/sdcard`（rw）以 bind 挂入；`/data`、`/vendor` 未挂
- 无容器内存 cgroup 限额：实测系统 14.9G 总内存已用 10.8G，zram 12G 已用 6.4G，逼近 OOM
- 端口可绑 0.0.0.0（实测 SSH 可 LAN 访问），无统一暴露提示

## 建议

1. 三档权限模式：**完全权限**（现状，默认）/**受限**（去掉 CAP_SYS_MODULE、CAP_SYS_RAWIO 等 + seccomp 白名单）/**只读**（`/sdcard` ro）
2. 容器内存上限（如 4G），避免系统级 OOM 把用户 App 杀掉
3. `/data`、`/vendor` 提供可选挂载开关，默认关，开启需确认
4. 局域网端口暴露统一提示（说明手机在 LAN 上开了什么端口）

## 背景

用户明确表示「最高权限操作手机」是核心需求，所以这些是**可选档位**而非默认收紧；默认行为保持不变。
