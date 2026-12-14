<img src="PinCalc.png" width="96" alt="PinCalc 图标">

# PinCalc

一款可以置顶的原生 macOS 计算器。按 Windows 计算器的习惯输入算式，把窗口钉在表格或编辑器旁边，随时核对结果。

## 安装

适用于搭载 Apple 芯片、运行 macOS 14 或更高版本的 Mac。可以在苹果菜单  →「关于本机」查看芯片和系统版本。安装全程可用鼠标完成。

1. 打开 [PinCalc 发布页](https://github.com/stevqin/PinCalc/releases/latest)，展开 **Assets**，下载文件名以 `macos-arm64.zip` 结尾的安装包。`Source code` 是给开发者用的源码。
2. 在访达的「下载」中双击 ZIP 解压，将 **PinCalc.app** 拖到「应用程序」，再从「应用程序」双击打开。

### 首次打开时提示「无法验证开发者」怎么办？

v0.1.0 采用本地签名，尚未经过 Apple 公证。如果你确认安装包来自上面的项目发布页，可按以下步骤单独允许 PinCalc 运行。

1. 先从「应用程序」双击一次 **PinCalc**。如果 macOS 拦截启动，关闭提示并保留 App。
2. 打开苹果菜单  →「系统设置」→「隐私与安全性」，向下滚动到「安全性」，找到提到 **PinCalc** 的提示，点「仍要打开」。
3. 按系统提示验证身份，在确认框中点「打开」。之后双击 PinCalc 即可启动。

**找不到「仍要打开」？** 这个按钮通常只在尝试打开后的一小时内显示。再双击一次 PinCalc，然后回到「隐私与安全性」查看。公司管理的 Mac 可能需要联系 IT。若提示「将损坏你的电脑」或文件已损坏，请停止打开并重新核对下载来源。[Apple 官方说明（附设置截图）](https://support.apple.com/zh-cn/102445)

## 模式截图

点击窗口左上角的模式名称即可切换。点击下方图片可查看原图。

| 标准 · 宽窗口并排查看历史 | 科学 · 函数与角度单位 |
| --- | --- |
| [![标准计算及右侧历史记录](docs/screenshots/standard.png)](docs/screenshots/standard.png) | [![科学计算键盘](docs/screenshots/science.png)](docs/screenshots/science.png) |
| **进制转换 · 四种进制联动** | **IP 地址转换 · IPv4 与子网计算** |
| [![进制转换和位运算键盘](docs/screenshots/radix.png)](docs/screenshots/radix.png) | [![IPv4 二进制地址、掩码和广播地址](docs/screenshots/ipv4.png)](docs/screenshots/ipv4.png) |

## 功能

- **标准与科学计算**。支持连续运算、函数、内存和历史记录。拉宽窗口可并排查看历史。
- **进制转换**。联动显示十六进制、十进制、八进制和二进制，支持位运算和 8、16、32、64 位字长。
- **IPv4 转换**。在点分十进制、二进制、十六进制和整数之间转换，按 CIDR 前缀计算子网。
- **窗口置顶**。点击图钉或按 `⌘⇧T` 切换，跨模式保留置顶状态。
- **键盘反馈**。实体数字键会点亮对应按键。标准和科学模式下，连续按两次 Esc 可清空当前计算。按键音支持四种音色和五档音量，在 `⌘,` 设置中调整。

## 从源码构建

项目使用 SwiftUI、AppKit 和 Swift Package Manager。完整打包需要支持 Icon Composer 资源的 Xcode 26 或更高版本，命令行工具应指向该 Xcode。

```sh
git clone https://github.com/stevqin/PinCalc.git
cd PinCalc
make test
make app
open PinCalc.app
```

计算与换算逻辑位于 `Sources/Core`，窗口和界面代码位于 `Sources/PinCalc`。

## 许可证

[MIT License](LICENSE)
