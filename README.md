<img src="PinCalc.png" width="96" alt="PinCalc 图标">

# PinCalc

一款可以置顶的原生 macOS 计算器。按 Windows 计算器的习惯输入算式，把窗口钉在表格或编辑器旁边，随时核对结果。

## 安装

从 [GitHub Releases](https://github.com/stevqin/PinCalc/releases/latest) 下载 Apple Silicon 版 ZIP，解压后将 PinCalc.app 拖入「应用程序」。适用于搭载 Apple 芯片且运行 macOS 14 或更高版本的 Mac。

v0.1.0 使用本地签名，尚未经过 Apple 公证。如果首次打开时提示无法验证开发者，请先确认下载来源，再参阅[苹果的首次打开说明](https://support.apple.com/zh-cn/102445)。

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
