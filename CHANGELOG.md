# Changelog

本文件记录 KidsFit 面向用户的公开版本变化。日期均为本地项目日期。

## [0.2.0-alpha.2] - 2027-01-01

OpenHarmony 工程实测编译与未签名 HAP 预览，详见 [发布说明](docs/RELEASE-NOTES-v0.2.0-alpha.2.md)。Android APK 内容不变。

### Added

- 发布原生 OpenHarmony release 未签名 HAP：`782,868 bytes`，`versionName=0.2.0`、`versionCode=2000000`、API 12，设备类型 `default`/`tablet`。
- 记录公开 OpenHarmony SDK `5.0.0.71` + hvigor `5.16.2` 的实际 `assembleHap` 构建日志级结果、SHA-256、ZIP/内容校验与未签名边界。

### Changed

- 将仓库内 `harmony/` 工程配置由 HarmonyOS 商业 SDK 形状改为公开 OpenHarmony 可编译配置，显式设置 `compileSdkVersion: 12` 并使用数字兼容版本。
- 修复 `KidsFitStore.ets` 中受限 `throw` 的 ArkTS 编译错误；静态检查规则同步为 OpenHarmony `default` 设备类型与数字 SDK 版本。
- README、构建指南和鸿蒙说明移除了“未编译、无 HAP”的过期表述，保留未签名、未安装、未设备验证以及未使用官方 DevEco/HarmonyOS NEXT 工具链的限制。

### Known limitations

- HAP 未签名（`hap-sign-tool verify-app` 失败），未在模拟器或真机安装运行；`hdc list targets` 为空。
- Android APK 与 `alpha.1` 相同，仍为 Debug 证书；无 Android 真机验收。

## [0.2.0-alpha.1] - 2027-01-01

体验升级与双端源码预览，详见 [发布说明](docs/RELEASE-NOTES-v0.2.0-alpha.1.md)。

### Added

- **鸿蒙原生 ArkTS 源码版**：新增 `harmony/`，含今日约定、动作库、折叠详情、训练计时、本地 Preferences、设置与提示音；因环境无 DevEco/HarmonyOS SDK，未编译 HAP，未用真机验证。
- **儿童友好音效**：Android 版新增 4 段原创合成提示音（开始、继续/下一步、完成、提前结束），可静音并本地记忆，播放失败不阻断训练。
- **分类与动作扩充**：从 30 个七类协调目标扩充到 **54 个动作、8 大分类、每个年龄段 18 个**；新增平衡、移动、操控、节奏、反应、力量、柔韧、亲子合作分类筛选。
- 每个新动作补充降阶/进阶、器材替代、明确停止条件、可追溯来源链接、证据标签与边界说明。
- 新增折叠详情组件 `FoldCard`、音效开关、内容完整性/折叠/音效自动化测试。

### Changed

- **界面默认更精简**：今日页与练习入场页只保留必要信息和主操作；完整步骤、安全提示、依据与进阶选项默认折叠，一点即开。
- 活动库卡片只显示动作名、分类/年龄/时长和必要的成人协助标记；搜索和筛选收进按钮。
- 内容状态统一为项目负责人确认 `owner_approved`，不冒充专业团队或临床审核；独立证据核查后，将没有可核实综述书目的 10 条新增动作降为“指南/教学标准间接支持（非单项疗效验证）”，3–5 岁推墙游戏改为经验性设计，并修正 3 个失效 NHS 链接、补上 WHO 2019 幼儿依据及 WHO/HHS 肌骨强化年龄范围。
- Android 应用版本升至 `0.2.0+2`；验证记录更新为静态检查、18 项测试、Release APK 与 APK 资源/签名核对。

### Known limitations

- 鸿蒙版仅交付源码与静态自检结果，未构建/安装；不含家长同意、PIN、多孩子、报告和备份，需在真实工具链中编译与验收。
- Android 预览 APK 仍使用 Android Debug 证书签名；无 Android 真机/模拟器测试、无 iOS/商店上架。
- 活动是参考公开指南的原创改编，不是专业团队对本应用逐项动作的签核或疗效验证；本地数据和备份未加密。

## [0.1.0-alpha.1] - 2026-12-29

首个开源 P0 预览发布，详见 [发布说明](docs/RELEASE-NOTES-v0.1.0-alpha.1.md)。

### Added

- Flutter 离线优先应用：监护同意、3–12 岁儿童档案、家长 PIN、多孩子管理。
- 分龄每日计划、家庭小约定、30 个内置协调性活动与练习闭环。
- 本地 SQLite 记录、7/28 天报告、户外日志、就诊摘要与附件归档。
- 家庭 `.kidsfit` 备份导出/校验/恢复、逐孩删除、清空家庭与撤回同意限制。
- Apache-2.0 项目许可、`NOTICE`、第三方依赖声明、贡献与安全报告文档。

### Changed

- 从旧网络/相机/AI 原型切换为纯本地 P0 运行路径；旧 Go 后端保留为独立原型。
- 项目从审计阶段进入公开预览发布，补齐 README、构建指南、发布说明与许可流程。

### Known limitations

- 没有相机姿态评分、验光 OCR、云同步或 Serverpod 集成。
- 预览 APK 使用 Debug 证书签名；未做真机、无障碍、iOS 或生产签名验证。
- 本地数据和备份未加密；活动与护眼内容需独立专业审核。
