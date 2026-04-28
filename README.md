# 实时字幕翻译 (SubtitleTranslator)

在 iPhone 和 Mac 上实时将英语语音翻译为中文字幕。所有处理在设备本地完成，无需联网，无需付费。

## 功能

- 实时英语语音识别（Apple Speech 框架，本地）
- 英文 → 中文实时翻译（Apple Translation 框架，本地）
- 双语字幕显示（中文大字 + 英文小字）
- iOS: 全屏字幕浮层，屏幕常亮，横竖屏自适应
- macOS: 悬浮置顶窗口 + 菜单栏快捷控制

## 系统要求

- iOS 18.0+ / macOS 15.0+ (Sequoia)
- Xcode 16+
- 首次使用需在系统设置中下载英语→中文翻译语言包

## 快速开始

### 方法一: 用 XcodeGen 生成项目（推荐）

```bash
# 安装 XcodeGen（如果没有）
brew install xcodegen

# 生成 Xcode 项目
cd SubtitleTranslator
xcodegen generate

# 打开项目
open SubtitleTranslator.xcodeproj
```

### 方法二: 手动创建 Xcode 项目

1. 打开 Xcode → File → New → Project
2. 选 "Multiplatform" → "App"
3. 项目名: SubtitleTranslator
4. 把 `Shared/`、`iOS/`、`macOS/` 文件夹拖进项目
5. iOS target 添加 Shared/ 和 iOS/ 下的 .swift 文件
6. macOS target 添加 Shared/ 和 macOS/ 下的 .swift 文件
7. 两个 target 都设置对应的 Info.plist
8. macOS target 设置 entitlements 文件

### 运行

1. 选择 iOS target → 连接 iPhone 或用模拟器 → Run
2. 选择 macOS target → Run
3. 首次运行会弹出麦克风和语音识别权限请求，点允许
4. 点击"开始听写"按钮

## 下载翻译语言包

首次使用前需要下载离线翻译语言包：

- **iPhone**: 设置 → 通用 → 语言与地区 → 翻译语言 → 下载"英语"和"中文（简体）"
- **Mac**: 系统设置 → 通用 → 语言与地区 → 翻译语言 → 下载

## 电影院使用建议

1. 用有线耳机的麦克风拾音，比手机自带麦克风清晰
2. 手机放手机支架上，字幕可见又不挡银幕
3. 开启"勿扰模式"
4. App 会自动保持屏幕常亮

## 项目结构

```
SubtitleTranslator/
├── Shared/                          # iOS 和 macOS 共享代码
│   ├── AudioCaptureManager.swift    # 麦克风音频采集
│   ├── SpeechRecognizer.swift       # 语音识别封装
│   ├── TranslationManager.swift     # 翻译封装
│   ├── SubtitleViewModel.swift      # 主逻辑（串联所有模块）
│   └── SubtitleView.swift           # 字幕 UI 组件
├── iOS/
│   ├── SubtitleTranslatorApp.swift  # iOS 入口和主界面
│   └── Info.plist
├── macOS/
│   ├── SubtitleTranslatorApp_macOS.swift  # macOS 入口（窗口+菜单栏）
│   ├── Info.plist
│   └── SubtitleTranslator.entitlements
├── project.yml                      # XcodeGen 配置
└── README.md
```

## 技术架构

```
麦克风 → AVAudioEngine → SFSpeechRecognizer(英语,本地) → Apple Translation(英→中) → SwiftUI 字幕
```

延迟约 300-800ms，与专业字幕延迟相当。
