# Root 版验收注意

2026-11-03 验收 `tooling/emu.sh` 时发现：前一轮只支持 `DSH_SERIAL`，但 Root 包（dsh-Su）会和原版并存，`launch` 和 `stop` 仍写死原版包名，会操作错误安装。现在同步支持 `DSH_PACKAGE`；Root 测试用 `DSH_PACKAGE=io.github.rakanrkk.dsh_su`。

测试脚本固定目标时要同时固定设备和安装包，不只固定 serial。serial 只隔离设备，包名才隔离同一设备上的原版和 Root 版；真实多设备、多安装环境两项都要替身验证。
