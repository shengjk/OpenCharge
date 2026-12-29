# OpenCharge

本地运行的 macOS 开源电池管理器，提供原生仪表盘、菜单栏、命令行和快捷指令。

[下载开发预览版编译包](https://github.com/shengjk/OpenCharge/releases) · [编译包使用说明](docs/DOWNLOADS.md)
[English](README.md) · [文档](docs/README.md) · [功能状态](docs/STATUS.md) · [参与贡献](CONTRIBUTING.md)

## 主要功能

- 长按菜单栏弹窗中的组件，添加「适配器与功耗」，即可查看名称、制造商、额定功率、实际输入、电压、电流上限和输入占额定功率的百分比。
- 充电上限、航行保持、温控窗口、临时充满、放电与可恢复的校准策略。
- 区分空闲与系统睡眠，主动放电与校准时自动选择必要保护；提供恢复日志和可选合盖锁屏。
- 重复任务、出行充电估算、预设、决策历史和 JSON 配置备份。
- 仪表盘与弹窗组件独立配置，实测功率流和可选高耗能应用卡片。
- 在外观中可隐藏菜单栏图标或 Dock 图标。隐藏最后一个图标时会自动显示另一个。仅保留 Dock 图标时，按 ⌘3 可打开独立弹窗，按 ⌘4 可编辑组件。
- 在「电池规格」或「适配器与功耗」中点击「显示序列号」，可查看并选中对应设备的序列号。30 秒后、窗口失焦或检测到设备更换时会自动隐藏。系统缺少读数时显示不可用。历史记录、诊断导出和命令行输出均排除序列号。
- 16 个原生 App Intents、10 个 App Shortcuts、CLI 和 URL 操作。
- 仅提供简体中文和英文界面，跟随 macOS 语言偏好。
- 历史与诊断保存在本机，无账户、遥测或云服务。

## 从源码运行

当前预览包声明最低系统版本为 macOS 11，macOS 11 和 12 的实际运行仍待验证。原生快捷指令要求 macOS 13 或更新版本。从源码构建需要兼容的构建环境、Swift 5.9 或更新版本以及 Apple 命令行开发工具。打包原生快捷指令还需要 Apple 的 App Intents 元数据处理器，通常由 Xcode 提供。

```sh
git clone https://github.com/shengjk/OpenCharge.git
cd OpenCharge
bash Scripts/build-app.sh
open dist/OpenCharge.app
./dist/bin/chargectl status --json
```

首次启动为监测模式。硬件控制需要单独安装服务并明确启用，详见[安装指南](docs/HELPER-SETUP.md)。启用前退出其他充电管理器。

在「硬件服务」中点击「检查放电保护」，可以只读查询当前运行的服务。0.3.107 及更早版本没有能力标记，会显示无法确认。更新后台服务后可再次检查。确认标记只表示服务支持这项保护，实机放电效果仍需单独验证。

## 当前状态

已在一台 Apple 芯片 Mac 上限时验证暂停和恢复充电、持续主动放电，以及达到指定系统电量后自动停止。完整校准循环、MagSafe 灯光效果和睡眠恢复仍待实机验证。兼容性取决于具体机型和固件。详见[功能状态](docs/STATUS.md)和[实机测试记录](docs/HARDWARE.md)。

```sh
bash Scripts/check.sh
bash Scripts/build-universal.sh
```

原生包位于 `dist/`，通用包位于 `dist-universal/`；本地包采用 ad-hoc 签名，尚未公证。源码、测试、脚本和文档分开维护，目录说明见英文 README。

## 文档与贡献

[软件更新](docs/UPDATES.md) · [使用指南](docs/USAGE.md) · [架构](docs/ARCHITECTURE.md) · [验证](docs/TESTING.md) · [更新记录](CHANGELOG.md)

数据目录为 `~/Library/Application Support/OpenCharge/`。导出由用户主动选择，不自动上传。[安全与隐私](SECURITY.md)。MIT 许可；第三方声明保留在 `docs/licenses/`。

更新检查与校验下载见[软件更新说明](docs/UPDATES.md)。自动检查默认关闭；检查会连接 GitHub，不发送电池数据或本机标识，下载需明确点击。

长期统计支持查询最近 360 天的容量健康比例、满充容量与循环次数。沿用本地历史记录开关；下次启用记录时一次性导入已有近期数据，不补造过去的数据。原始统计保留至“清空记录”，清空会同时删除近期记录与长期统计。另有独立的 macOS 最大容量与电池状况读数，来自本机低频系统查询，不参与充电控制。

功耗卡片支持保存“平均／即时”估算方式及 5／15／30 分钟窗口。平均模式每 10 秒、即时模式每 2 秒独立读取显示数据；遵循仪表盘聚焦与后台更新设置，不改变充电控制周期，也不额外写入历史记录。
