# IQOS-Next (iOS)

扁平二次元风的 IQOS 本地蓝牙伴侣应用（Author: **Cc** · [github.com/alsupladt394-netizen](https://github.com/alsupladt394-netizen)），纯本地 BLE 通信、免登录、无广告，支持底层诊断读取、全量硬件调教、本地元气日记图表与主屏幕 WidgetKit 小组件。

> **开源致谢与协议说明**
> 本项目 BLE/SCP 协议参考开源社区项目 [hauntedfail/iqos](https://github.com/hauntedfail/iqos)（GPL-3.0）与 [jonas7414/iqos_tool_ios_app](https://github.com/jonas7414/iqos_tool_ios_app)，与 Philip Morris International (PMI) 无任何隶属、授权或赞助关系。

---

## 核心功能

* **蓝牙直连与自动重连**：基于 CoreBluetooth 扫描附近 IQOS 设备，支持记忆上次设备自动重连，内置**模拟设备模式**方便在 Xcode 模拟器或无硬件时预览全部界面。
* **底层诊断面板**：实时读取电量、原始电芯电压（V）、芯片累计总次数、累计使用天数、主杆/充电盒固件版本与产品号。
* **完整硬件控制**（按识别型号自动适配支持项）：
  * LED 指示灯亮度（高 / 低）
  * FlexBattery 电池模式（性能 / 节能）与暂停模式（Pause Mode）
  * FlexPuff 自适应口数、自动加热（Auto Start）、智能手势（Smart Gesture）
  * 震动提醒项（加热开始、预热完成、即将结束、手动中止、开始充电）
  * 查找设备（触发/停止震动）、设备锁定 / 解锁
* **本地使用统计**：基于 Swift Charts 展示近 7/14 天趋势柱状图、月度总计/日均/最少记录与每日明细。
* **桌面小组件（WidgetKit）**：支持小号与中号主屏幕小组件，显示设备电量与今日用量。
* **蓝牙通信日志**：内置 TX/RX 十六进制报文日志，支持一键复制排查问题。

---

## 在 macOS 上使用 Xcode 编译

项目使用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 管理工程配置（`project.yml`），保持目录整洁且易于版本控制：

```bash
# 1. 安装 XcodeGen（如未安装）
brew install xcodegen

# 2. 在项目根目录生成 .xcodeproj
xcodegen generate

# 3. 用 Xcode 打开工程
open IQOSCompanion.xcodeproj
```

在 Xcode 中：
1. 选中 `IQOSCompanion` 和 `IQOSCompanionWidget` 两个 Target。
2. 在 **Signing & Capabilities** 中选择你的 Apple ID（Team），并将 Bundle Identifier（及可选的 App Group）改为你的唯一标识。
3. 连接 iPhone 或选择模拟器，按 `Cmd + R` 运行。

---

## 通过 GitHub Actions 自动打包无签名 IPA

将本仓库推送到 GitHub 后：
* 每次 push 到 `main` 或手动触发 **Actions -> Build Unsigned IPA**，都会自动在 `macos-15` 运行协议单元测试并打包 `IQOSCompanion-unsigned.ipa`。
* 推送 `v*` 标签（如 `git tag v1.0.0 && git push --tags`）会自动创建 GitHub Release 并附带 IPA，可直接导入 **SideStore / AltStore / TrollStore** 安装。
