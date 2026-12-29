<div align="center">

# KidsFit · 小勇士（路小动）

**把屏幕时间，变成起身动一动的机会。**

面向 3–12 岁儿童家庭的离线优先运动习惯与协调性训练开源应用。

[![Release](https://img.shields.io/github/v/release/namejlt/kidsfit?include_prereleases&label=release)](https://github.com/namejlt/kidsfit/releases)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter)](https://flutter.dev)
[![Stage](https://img.shields.io/badge/stage-P0%20preview-orange.svg)](#项目状态)

[下载 Android 预览包](https://github.com/namejlt/kidsfit/releases) · [产品需求](docs/PRD-v2.md) · [协调性活动库](docs/COORDINATION-ACTIVITY-LIBRARY.md) · [开源说明](docs/OPEN-SOURCE.md) · [参与贡献](CONTRIBUTING.md)

</div>

## 为什么做 KidsFit

儿童需要的不只是一次“完成训练”，而是能反复玩、愿意每天动一动的身体经验：平衡、移动、跳跃与落地、投掷与接物，以及在节奏、反应、空间感知和动作计划中的协调。KidsFit 把这些目标做成**短时、分龄、可降阶的亲子游戏**，让家长知道今天怎么陪，让孩子不被排名、断签或能力分数评价。

同时，产品把**护眼落实到行为和家庭安排**：提醒休息、记录户外机会、鼓励离屏活动，而不是延长屏幕时间，也不宣称治疗或预防近视。

| KidsFit 是什么 | KidsFit 不是什么 |
|---|---|
| 3–12 岁儿童的家庭运动游戏与协调性练习工具 | 医疗、康复或视力诊断产品 |
| 无摄像头也能完整使用的离线 Android P0 应用 | AI 姿态评分、验光 OCR 或“视力预警” |
| 家长轻协同：分龄计划、约定、记录与本地备份 | 公开排名、强制打卡、儿童社交或广告平台 |
| 开源、可审计、数据留在家庭的本地优先项目 | 已接入云账号、跨设备同步或 Serverpod 的应用 |

## 项目状态

- **当前版本**：`v0.1.0-alpha.1`（P0 预览版，应用版本 `0.1.0+1`）。
- **已验证范围**：Flutter 静态检查、10 项自动化测试、Android debug/release 构建，以及 Go 旧后端原型的单元测试与 `go vet`。
- **未验证范围**：真机安装/触控、原生文件选择器弹窗、无障碍、iOS、生产签名与应用商店发布。当前 release APK 仍使用 **Android Debug 证书签名**，只适合本地安装验证。
- **明确边界**：相机姿态评分、验光单 OCR、云端同步和 Serverpod 后端均未实现；旧 Go 后端不参与客户端运行路径。

完整构建与权限事实见[发布说明 v0.1.0-alpha.1](docs/RELEASE-NOTES-v0.1.0-alpha.1.md)和[应用构建指南](docs/APP-BUILD-GUIDE.md)。

## P0 已实现的功能

| 模块 | 能力 |
|---|---|
| 监护同意与建档 | 阅读儿童隐私/监护同意 v1 后才能建档；支持 3–12 岁、昵称、出生年月和 4 位家长 PIN |
| 今日计划 | 按 3–5、6–8、9–12 岁从内置活动中生成每日建议；可换一项、重新安排或选择今天先休息 |
| 家庭小约定 | 单次时长、每天最多推荐 1–3 项、是否允许跳跃、是否只安排坐姿/低重心、是否需成人近身、安静/小空间优先、练习中休息提醒和可选户外时长约定 |
| 协调性活动库 | 30 个原创分龄游戏，每个年龄组 10 个；覆盖平衡、移动、跳跃落地、投掷接物以及双侧/交叉、手眼/脚眼、节奏、反应转换、空间与身体感知等目标；含步骤、渐进、降阶、器材替代与停止条件 |
| 练习闭环 | 查看步骤与安全提示后开始；支持暂停/继续、跳过、降低难度、结束、记录心情与本地保存；不开启摄像头 |
| 报告与记录 | 7/28 天练习报告、户外机会日志、家长填写的就诊摘要和本地附件；只呈现过程数据，不计算能力总分 |
| 家庭与数据权利 | 多孩子档案、切换、编辑、逐个删除或清空家庭；家长页重新打开后默认锁定，PIN 连续错误会暂时锁定 |
| 本地备份与恢复 | 导出/导入 `.kidsfit` 家庭备份，包含记录和附件；恢复前确认并校验，校验失败保留原数据 |

> `.kidsfit` 备份是可读 JSON，附件以 Base64 保存，**未加密也不包含家长 PIN 值**。本机 PIN 是界面门禁，不是数据库加密。请像保管家庭照片一样保管备份文件。

### 当前不包含

- **没有相机姿态评分/AI 动作识别**：旧实验代码和旧后端模拟 AI 不在客户端运行路径上。
- **没有验光单 OCR、视力测量或眼轴分析**：护眼功能仅支持休息与户外习惯。
- **没有账号、云同步或跨设备恢复**：Flutter + Serverpod 只是未来方案设计，尚未安装或集成。
- **没有生产签名、iOS 验证或应用商店上架**。

## 下载与体验

前往 [GitHub Releases](https://github.com/namejlt/kidsfit/releases) 下载 `v0.1.0-alpha.1` 的 Android 预览包。

- 应用包名：`com.kidsfit.kidsfit`；应用名：**路小动**。
- `minSdk 24` / `targetSdk 36`；支持 `arm64-v8a`、`armeabi-v7a`、`x86_64`。
- Release 预览包大小 `54,610,916 bytes`，SHA256：`CDA58BA6E7ED17FA6E931860B7D811C5A999F2EEF217022E8048E90B56EF505F`。
- 清单不含 `INTERNET` 和相机权限；`allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false`。
- **签名说明**：构建类型为 release，但证书是 `CN=Android Debug`，不是正式发布签名。
- **调试包说明**：`flutter build apk --debug` 产物会带有 Flutter 调试模板的 `INTERNET` 权限，不要把它当作无网络分发包。

当前包尚未完成真机验收。如需在生产环境分发，请先完成下方“正式发布前仍需完成”，并使用自己的私有 keystore 重新签名构建。

## 快速开始

已验证环境：Flutter `3.50.4` / Dart `3.14.4`、JDK 21、Android SDK Platform 35/36、NDK `28.2.13676358`、CMake `3.22.1`。

```powershell
git clone https://github.com/namejlt/kidsfit.git
cd kidsfit\kidsfit_app
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --timeout 90s
flutter build apk --release --no-pub
```

PowerShell 中若遇到 Gradle daemon UDP 端口绑定冲突，可先设置：

```powershell
$env:GRADLE_OPTS = '-Dorg.gradle.daemon=false'
```

Windows 测试使用 `sqflite_common_ffi` 的系统 SQLite 钩子（`winsqlite3.dll`）；Android/iOS 正式端走 `sqflite` 平台数据库。详见[应用构建指南](docs/APP-BUILD-GUIDE.md)。

旧 Go 后端原型可以独立验证，但不是客户端依赖：

```powershell
cd ..\kidsfit-backend
go test ./...
go vet ./...
```

## 验证结果（2026-12-29）

| 验证项 | 实测结果 |
|---|---|
| `flutter analyze --no-pub` | `No issues found!`，退出码 0 |
| `flutter test --no-pub --timeout 90s` | `+10: All tests passed!` |
| `dart format --output=none --set-exit-if-changed lib test` | 28 个文件，0 个需要修改 |
| `flutter build apk --release --no-pub` | 构建成功，`54,610,916 bytes`，SHA256 `CDA58BA6E7ED17FA6E931860B7D811C5A999F2EEF217022E8048E90B56EF505F` |
| `flutter build apk --debug --no-pub` | 构建成功，`192,984,521 bytes`，SHA256 `04D40AF6ED0D4311F9C8AA247B419706FDC380572D9E549CB69FC72ED4CF6D3A` |
| `go test ./...` / `go vet ./...` | 均退出 0；多数服务端包没有测试文件，不代表完整后端验证 |
| 真机安装与交互 | **未执行**：本机没有连接设备或模拟器 |

自动化测试覆盖监护同意、建档校验、练习记录、报告聚合、户外日志、就诊与附件归档、家长 PIN 与暂时锁定、多孩子管理、备份完整性/校验失败保护、撤回同意限制、删除本地档案与空态页面。

## 架构与代码地图

```text
kidsfit/
├── kidsfit_app/                 # Flutter Android/iOS 工程（P0 主体）
│   ├── lib/domain/              # 儿童档案、同意、活动、练习、户外、就诊与报告规则
│   ├── lib/data/                # SQLite 存储、家庭快照、活动内容解析
│   ├── lib/services/            # 附件归档、PIN 校验、备份恢复、文件选择/保存网关
│   ├── lib/presentation/        # 今日、玩法库、练习、报告、家人、家长锁与表单
│   ├── assets/content/          # 30 个分龄协调性活动
│   └── test/                    # SQLite 核心流与 Widget 测试
├── kidsfit-backend/             # 旧 Go 微服务原型：保留研究，不在客户端运行路径
├── tool/                        # 活动内容构建与校验脚本
├── docs/                        # 产品、证据、技术、构建与发布文档
├── NOTICE                       # 版权与项目归属声明
├── THIRD_PARTY_NOTICES.md       # 直接依赖许可清点
└── CONTRIBUTING.md / SECURITY.md
```

数据路径：监护人同意 → 儿童档案 → 分龄计划/游戏 → 单次练习或家庭记录 → SQLite 本地存储 → 报告/备份。P0 不连接云服务。

## 开源与许可

从 2026-12-29 起，项目按 **Apache License 2.0** 开源：

- **代码、文档与原创活动文案**：除非文件另有说明，均按 Apache-2.0 提供。
- **版权归属**：Copyright 2026 贾龙天（`namejlt`），详见 [NOTICE](NOTICE)；完整许可文本见 [LICENSE](LICENSE)。
- **第三方依赖**：继续适用各自许可证，直接依赖和精确锁版本见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- **名称与标识**：`KidsFit`、`小勇士`、`路小动` 等名称和标识不随 Apache-2.0 授予商标权，仅可用于合理描述项目来源。
- **内容边界**：活动文案是项目原创候选，仍须独立儿童运动/儿科/眼科/特教专业人员审核；仓库不包含第三方字体、图片、音频、模型权重或儿童影像。

更完整的许可范围、分发注意事项与依赖审计流程见[开源说明](docs/OPEN-SOURCE.md)。

## 文档导航

| 文档 | 内容 |
|---|---|
| [产品与功能需求 v2.1](docs/PRD-v2.md) | 分龄需求、P0/P1/P2、协调性子目标、儿童安全、验收与待决问题 |
| [协调性专项活动库 v0.1](docs/COORDINATION-ACTIVITY-LIBRARY.md) | 30 个分龄活动、七类协调目标、渐进/降阶、安全与证据标签 |
| [市面与开源技术分析](docs/MARKET-AND-OSS-ANALYSIS.md) | 商业产品类型、开源组件/许可评估、证据转功能、移动全栈选型 |
| [技术架构与移动全栈选型 v2.0](docs/TECH-DESIGN-v2.md) | 离线边界、Flutter + Serverpod/Go 权衡、模块与数据规则、回退门槛 |
| [应用构建指南](docs/APP-BUILD-GUIDE.md) | 当前工具链、构建/测试命令、SQLite 钩子、APK 签名与安装 |
| [开源说明](docs/OPEN-SOURCE.md) | 许可范围、第三方依赖、分发合规与新增依赖流程 |
| [第三方依赖声明](THIRD_PARTY_NOTICES.md) | Dart/Flutter 与 Go 直接依赖的版本、用途、许可 |
| [发布说明 v0.1.0-alpha.1](docs/RELEASE-NOTES-v0.1.0-alpha.1.md) / [CHANGELOG](CHANGELOG.md) | 本版交付、验证、产物校验与已知限制 |
| [实施路线与审计](docs/IMPLEMENTATION-ROADMAP.md) / [P0 计划](docs/P0-IMPLEMENTATION-PLAN.md) | 历史审计基线、阶段出口与实施过程记录 |
| [旧版 PRD](docs/PRD.md) / [旧版技术设计](docs/TECH-DESIGN.md) / [旧后端指南](docs/SERVER-BUILD-GUIDE.md) | 历史稿或旧原型资料，不代表当前客户端实现或承诺 |

## 安全、隐私与儿童使用

- **不替代医生或教练**：活动是一般儿童的游戏化运动建议，不诊断发育、视力或疾病，不保证协调性提升或近视防控效果。
- **活动前先看环境与停止条件**：需要成人陪同与看护，保证空间、防滑、器材稳固；出现疼痛、头晕、胸闷或抗拒时立即停止。
- **默认最少数据**：P0 只在本机保存，不开账号、不上传记录；原始儿童照片/视频不会进入应用流程。
- **PIN 不等于加密**：家长 PIN 用于防止孩子误改设置或误删档案；本地数据库、附件与备份未加密。
- **备份可读**：`.kidsfit` 包含可读家庭资料，请勿上传到公共网盘、issue 或群聊。
- **待独立审核**：活动与措辞需要儿童运动、儿科、眼科及特教专业人员审核，真实家庭可用性与无障碍测试仍未开展。

安全或隐私问题请按 [SECURITY.md](SECURITY.md) 私下联系维护者，**不要在公开 issue 中粘贴儿童信息、备份文件或密钥**。

## 参与贡献

欢迎代码、文档、无障碍、测试、证据核验和活动内容贡献。开始前请阅读：

- [CONTRIBUTING.md](CONTRIBUTING.md)：开发环境、提交范围、活动内容与安全审核要求。
- [SECURITY.md](SECURITY.md)：漏洞报告方式和不支持公开披露的内容。
- 提交 Pull Request 即表示你同意按 Apache-2.0 授权该贡献（Apache-2.0 第 5 条）；如贡献第三方素材，请同时标明来源与许可。

## 正式发布前仍需完成

1. 独立儿童运动/儿科/眼科/特教专业人员审核活动与措辞，并记录审核者和版本。
2. Android/iOS 真机验收、不同屏幕/字体缩放、无障碍与文件选择器原生交互测试。
3. 使用私有发布密钥和正式签名流程；将第三方许可清单嵌入应用或安装包。
4. 真实家庭受监督可用性研究与儿童数据保护评审。
5. 相机姿态只作为后续可选 PoC：默认关闭、设备端处理、可温和失败；眼轴/OCR/诊断性功能不在 P0 承诺内。

详见[实施路线与审计](docs/IMPLEMENTATION-ROADMAP.md)。

## English overview

**KidsFit** is an open-source, offline-first Flutter app for families with children aged 3–12. It turns short daily exercise into age-appropriate play that supports fundamental movement skills, coordination, and healthy screen-break habits. The P0 preview stores everything locally, requires no account, and includes 30 original activities, parent settings, progress logs, backups, and data-rights controls.

This is an early preview, not a medical device. Camera pose estimation, OCR, cloud sync, production signing, and iOS/device validation are not part of the current release. Licensed under [Apache-2.0](LICENSE); third-party notices are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
