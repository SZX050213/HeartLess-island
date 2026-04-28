# 心愈 (Heartless)

> 轻量化情绪捕捉 + AI个性化治愈 + 全周期成长复盘

心愈是一款 iOS 情绪陪伴 App，帮助你记录每日情绪状态、获得个性化安抚内容，并通过每周复盘了解自己的情绪变化趋势。

---

## 技术栈

| 层级 | 技术方案 |
|---|---|
| UI 框架 | SwiftUI |
| 数据持久化 | Core Data |
| 最低支持 | iOS 16.0 |
| 开发语言 | Swift 5.0 |
| 包管理 | 无第三方依赖（纯原生实现） |
| 本地化 | 简体中文 |

## 项目结构

```
Heartless/
├── Heartless.xcodeproj/          # Xcode 工程文件（XcodeGen 生成）
├── project.yml                   # XcodeGen 项目配置
└── Heartless/
    ├── HeartlessApp.swift        # App 入口
    ├── Info.plist                # 应用配置
    ├── Extensions/
    │   ├── ColorHex.swift        # 十六进制颜色扩展
    │   └── PersistenceControllerCoreDataStack.swift  # Core Data 协议实现
    ├── Models/                   # 数据模型（Core Data 自动生成）
    ├── Resources/
    │   ├── Assets.xcassets/      # 资源文件（图标、强调色）
    │   └── Heartless.xcdatamodeld/  # Core Data 模型定义
    ├── Services/
    │   ├── PersistenceController.swift  # Core Data 栈 + CRUD + 种子数据
    │   ├── ComfortEngine.swift          # CBT 安抚内容匹配引擎
    │   └── EmotionAnalyzer.swift        # 周情绪趋势分析
    └── Views/
        ├── ContentView.swift      # 主页（TabView + 浮动打卡按钮）
        ├── CheckInView.swift      # 三步情绪打卡（强度→标签→触发事件）
        ├── ComfortView.swift      # 个性化安抚展示（文字/呼吸/行动/接地）
        ├── EmergencyView.swift    # 情绪急救箱（呼吸/接地/放松/热线）
        ├── HistoryView.swift      # 历史记录（月历 + 统计 + 列表）
        └── WeeklyReportView.swift # 周情绪复盘报告
```

## Core Data 模型

| 实体 | 用途 | 关键字段 |
|---|---|---|
| `MoodEntry` | 情绪打卡记录 | intensity, tags, triggerEvent, isEmergency, feedback, comfortContent |
| `ComfortTemplate` | 安抚内容模板 | emotionTag, intensityRange, comfortType, content(JSON), priority |
| `EmergencyResource` | 紧急救援资源 | title, type, content(JSON), sortOrder, durationSeconds |

## 核心数据流

```
用户 → CheckInView → PersistenceController.createMoodEntry() → Core Data
                   → ComfortEngine.matchComfort()              → ComfortView（展示安抚）
                   → EmergencyView（intensity ≤ 3 时触发急救）

HomeView    ← @FetchRequest（今日记录）+ 最近安抚
HistoryView ← @FetchRequest（全部记录，按月筛选/分组）
WeeklyReportView ← PersistenceController.fetchEntries() → EmotionAnalyzer.analyzeWeek()
```

## 安抚类型

| 类型 | 说明 | 示例 |
|---|---|---|
| `text` | 文字安抚 | CBT 正向重构引导语 |
| `breathing` | 呼吸引导 | 4-7-8 呼吸法、方块呼吸法 |
| `action` | 微行动任务 | 5分钟宣泄法、写一封不寄出的信 |
| `grounding` | 接地技巧 | 5-4-3-2-1 感官接地法 |

## 设计原则

- **零压力设计**：无社交功能、无排行榜、无连续打卡天数统计
- **本地优先**：所有敏感数据仅存储在设备本地（Core Data），不上传云端
- **紧急兜底**：情绪强度 ≤ 3 时自动触发急救模式，并可直接跳转心理援助热线
- **全周期视角**：提供周趋势分析而非单点记录，帮助用户理解情绪变化规律

## 构建命令

```bash
cd Heartless
xcodebuild -project Heartless.xcodeproj -scheme Heartless \
  -destination 'platform=iOS Simulator,name=iPhone 14' build
```

如需重新生成 Xcode 工程文件：

```bash
cd Heartless
xcodegen generate
```

## 关键配置

| 配置项 | 值 |
|---|---|
| Bundle ID | com.heartless.app |
| 显示名称 | 心愈 |
| 部署目标 | iOS 16.0 |
| 最低 Xcode | 14.0.1 |
| 支持方向 | iPhone 竖屏 / iPad 全方向 |
| 颜色模式 | 仅浅色模式 |

## 心理援助热线

全国心理援助热线：**400-161-9995**（24小时 · 免费 · 保密）

---

> 你的情绪，总有归处。
