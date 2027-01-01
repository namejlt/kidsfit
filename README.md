<div align="center">

# KidsFit · 小勇士（路小动）

**把屏幕时间，变成起身动一动的机会。**

面向 3–12 岁儿童家庭的离线优先运动习惯与协调性训练开源应用。

[![Release](https://img.shields.io/github/v/release/namejlt/kidsfit?include_prereleases&label=release)](https://github.com/namejlt/kidsfit/releases)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter)](https://flutter.dev)
[![Stage](https://img.shields.io/badge/stage-v0.2%20preview-orange.svg)](#项目状态)

[下载 Android / OpenHarmony 预览包](https://github.com/namejlt/kidsfit/releases) · [产品需求](docs/PRD-v2.md) · [协调性活动库](docs/COORDINATION-ACTIVITY-LIBRARY.md) · [鸿蒙原生版说明](harmony/README.md) · [开源说明](docs/OPEN-SOURCE.md) · [参与贡献](CONTRIBUTING.md)

</div>

## 为什么做 KidsFit

儿童需要的不只是一次“完成训练”，而是能反复玩、愿意每天动一动的身体经验：平衡、移动、跳跃与落地、投掷与接物，以及在节奏、反应、空间感知和动作计划中的协调。KidsFit 把这些目标做成**短时、分龄、可降阶的亲子游戏**，让家长知道今天怎么陪，让孩子不被排名、断签或能力分数评价。

同时，产品把**护眼落实到行为和家庭安排**：提醒休息、记录户外机会、鼓励离屏活动，而不是延长屏幕时间，也不宣称治疗或预防近视。

| KidsFit 是什么 | KidsFit 不是什么 |
|---|---|
| 3–12 岁儿童的家庭运动游戏与协调性练习工具 | 医疗、康复或视力诊断产品 |
| 无摄像头也能完整使用的离线 Android 应用，并附可编译的 OpenHarmony 原生 ArkTS 版 | AI 姿态评分、验光 OCR 或“视力预警” |
| 家长轻协同：分龄计划、约定、记录与本地备份 | 公开排名、强制打卡、儿童社交或广告平台 |
| 开源、可审计、数据留在家庭的本地优先项目 | 已接入云账号、跨设备同步或 Serverpod 的应用 |

## 项目状态

- **当前版本**：`v0.2.0-alpha.2`（体验升级预览版，Android 应用版本 `0.2.0+2`，OpenHarmony 应用版本 `0.2.0`）。
- **Android 已验证**：Flutter 静态检查、18 项自动化测试、release APK 构建、APK v2 签名校验、清单与内置音效资源检查。
- **OpenHarmony 已实测编译打包**：原生 ArkTS/ArkUI 工程位于 [`harmony/`](harmony/README.md)。在 Windows 上用公开 **OpenHarmony SDK 5.0.0.71（API 12）** 和 **hvigor 5.16.2** 对仓库内工程执行 release 模式编译，`CompileArkTS`、`PackageHap` 与 `BUILD SUCCESSFUL` 均通过，产出 **782,868 字节的未签名 release HAP**；ZIP 完整性、模块元数据、内嵌活动内容与四段提示音已核对，静态检查为 43 pass / 1 warning / 0 error。
- **未验证范围**：未使用 DevEco Studio、官方 HarmonyOS NEXT 商业 SDK 或 HMS 服务，也未用 `hap-sign-tool` 签名成功；**HAP 仍未签名、未安装、未做设备/模拟器或运行时验收**。Android 真机安装/触控、原生文件选择器弹窗、无障碍、iOS、应用商店发布也未验证；当前 Android release APK 仍使用 **Android Debug 证书签名**，只适合本地预览验证。
- **明确边界**：相机姿态评分、验光单 OCR、云端同步和 Serverpod 后端均未实现；旧 Go 后端不参与客户端运行路径。活动由项目负责人确认内容和安全边界，**没有具名专业团队或临床人员逐项签核**。

完整构建与限制见[发布说明 v0.2.0-alpha.2](docs/RELEASE-NOTES-v0.2.0-alpha.2.md)、[应用构建指南](docs/APP-BUILD-GUIDE.md)和[鸿蒙构建说明](harmony/README.md)。

## 已实现的功能

| 模块 | 能力 |
|---|---|
| 精简界面 | 默认只保留今日概览、约定和主操作；玩法步骤、安全提示、证据边界与选项收进“详情”或折叠卡，需要时再展开；不把全部说明同时堆在首屏 |
| 音效反馈 | 4 段项目原创合成提示音，区分开始、继续/下一步、完成和提前结束；可在今日页和设置中静音，偏好本地保存，播放失败不阻断练习 |
| 监护同意与建档 | 阅读儿童隐私/监护同意 v1 后才能建档；支持 3–12 岁、昵称、出生年月和 4 位家长 PIN |
| 今日计划 | 按 3–5、6–8、9–12 岁从内置活动中生成每日建议；可换一项、重新安排或选择今天先休息 |
| 家庭小约定 | 单次时长、每天最多推荐 1–3 项、是否允许跳跃、是否只安排坐姿/低重心、是否需成人近身、安静/小空间优先、练习中休息提醒和可选户外时长约定 |
| 运动分类与动作库 | **54 个分龄动作、8 大分类**：平衡与稳定、移动与协调、操控与手眼、节奏与律动、反应与变向、力量与耐力、柔韧与放松、亲子合作；每个年龄段各 **18 个**动作且 8 类均有覆盖；每个动作含步骤、降阶/进阶、器材替代、安全停止条件、来源链接与证据边界；新增动作已按独立证据核查修正年龄引用、失效链接与证据标签 |
| 练习闭环 | 查看精简入场页、展开完整玩法与安全提示后开始；支持暂停/继续、跳过、降低难度、换口令/示范、提前结束、记录心情与本地保存；不开启摄像头 |
| 报告与记录 | 7/28 天练习报告、户外机会日志、家长填写的就诊摘要和本地附件；只呈现过程数据，不计算能力总分 |
| 家庭与数据权利 | 多孩子档案、切换、编辑、逐个删除或清空家庭；家长页重新打开后默认锁定，PIN 连续错误会暂时锁定 |
| 本地备份与恢复 | 导出/导入 `.kidsfit` 家庭备份，包含记录和附件；恢复前确认并校验，校验失败保留原数据 |
| OpenHarmony 原生版 | ArkTS/ArkUI 单孩子精简流程：今日约定、8 类筛选与搜索、折叠详情、逐步训练计时、本地 Preferences、设置与四类提示音；公开 SDK API 12 已实际编译并产出未签名 HAP，运行行为与真机交互尚未验证；不含 Flutter 版的家长 PIN、多孩子、报告和备份 |

> `.kidsfit` 备份是可读 JSON，附件以 Base64 保存，**未加密也不包含家长 PIN 值**。本机 PIN 是界面门禁，不是数据库加密。请像保管家庭照片一样保管备份文件。

### 循证内容怎么理解

新增动作参考 WHO、美国 HHS、英国 NHS、SHAPE America 与美国儿科学会 HealthyChildren.org 的公开指南、教学标准或科普资料，并在动作详情中保留来源。**指南支持的是儿童每天多样化身体活动、减少久坐和练习基本动作技能这一大方向，不等于这些团队审过、或专门验证过我们自编的每个游戏。** 动作卡区分“专业指南支持（非单项疗效验证）”“指南/教学标准间接支持（非单项疗效验证）”“有限证据/研究阶段”“经验性设计（直接证据不足）”等标签，不承诺提高成绩、治疗疾病或预防近视。项目负责人确认不等于临床审查；有特殊健康状况请先咨询专业人员。

2027-01-01 的独立证据核查实际访问了 WHO、HHS、NHS、CSEP、SHAPE America 与 AAP 的官方页面，逐项检查新增 24 个动作。核查后删除了没有可核实综述书目的“综述支持”标签，修正了 3 个失效 NHS 链接、为 3–5 岁动作补上 WHO 2019 依据，并把 WHO/HHS 每周肌骨强化的年龄范围分别写明（WHO 5–17 岁、HHS 6–17 岁）。这不是专业团队对产品逐项签核，也没有为每个动作检索或开展 RCT；方法与限制见[独立证据核查报告](docs/research/EVIDENCE-RESEARCH-2027-01.md)。

### 当前不包含

- **没有相机姿态评分/AI 动作识别**：旧实验代码和旧后端模拟 AI 不在客户端运行路径上。
- **没有验光单 OCR、视力测量或眼轴分析**：护眼功能仅支持休息与户外习惯。
- **没有账号、云同步或跨设备恢复**：Flutter + Serverpod 只是未来方案设计，尚未安装或集成。
- **没有生产签名、iOS 验证、应用商店上架或已签名/已安装的鸿蒙 HAP**；已打包的 OpenHarmony HAP 是未签名构建产物。

## 下载与体验

前往 [GitHub Releases](https://github.com/namejlt/kidsfit/releases) 下载 `v0.2.0-alpha.2` 的 Android 预览 APK 与 OpenHarmony 未签名 release HAP；两者都是预览构建产物。OpenHarmony 包需先配置有效签名，才能安装到受支持的设备。

- 应用包名：`com.kidsfit.kidsfit`；应用名：**路小动**；版本：`0.2.0+2`。
- Android：`minSdk 24` / `targetSdk 36`；支持 `arm64-v8a`、`armeabi-v7a`、`x86_64`。
- Release 预览包大小：`54,911,912 bytes`，SHA256：`EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A`（`dist/SHA256SUMS.txt` 可校验；[v0.2.0-alpha.2 发布说明](docs/RELEASE-NOTES-v0.2.0-alpha.2.md)）。
- OpenHarmony：`com.kidsfit.harmony`，`versionName=0.2.0`、`versionCode=2000000`，`minAPIVersion/targetAPIVersion=12`，设备类型 `default`、`tablet`；release HAP 为 `782,868 bytes`，SHA256：`17F981C0ED561EBC2FD64BCBF237F8BACF6C273A692AD05BEBFA9F2464E8A548`（[v0.2.0-alpha.2 发布说明](docs/RELEASE-NOTES-v0.2.0-alpha.2.md)）。
- OpenHarmony HAP 使用公开 OpenHarmony API 12 工具链构建，**未签名**；`hap-sign-tool verify-app` 退出码 1，`signingConfigs` 为空。`hdc list targets` 为空，未安装或运行。它不等同于 HarmonyOS NEXT 商业 SDK、HMS 集成或正式签名包。
- 清单不含 `INTERNET` 和相机权限；`allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false`。
- APK 内已核对 4 个 `raw/kidsfit_*` 音效资源，`apksigner verify` 通过；但证书仍是 `CN=Android Debug`，不是正式发布签名。
- **调试包说明**：`flutter build apk --debug` 产物会带有 Flutter 调试模板的 `INTERNET` 权限，不要把它当作无网络分发包。

当前 Android 包尚未完成真机验收。如需在生产环境分发，请先完成下方“正式发布前仍需完成”，并使用自己的私有 keystore 重新签名构建。OpenHarmony 包已生成但尚未签名和安装验证，构建与校验证据以 [harmony/README.md](harmony/README.md) 为准。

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

OpenHarmony 工程的离线静态自检（独立于下方真实编译）：

```powershell
cd harmony
node tools/static-check.mjs
```

OpenHarmony 实测编译命令、环境要求、签名和真机验证步骤见 [harmony/README.md](harmony/README.md)。

旧 Go 后端原型可以独立验证，但不是客户端依赖：

```powershell
cd ..\kidsfit-backend
go test ./...
go vet ./...
```

## 验证结果（2027-01-01）

| 验证项 | 实测结果 |
|---|---|
| `flutter analyze --no-pub` | `No issues found!`，退出码 0 |
| `flutter test --no-pub --reporter expanded` | `+18: All tests passed!` |
| `dart format --output=none --set-exit-if-changed lib test` | 退出码 0 |
| `flutter build apk --release` | 构建成功，`54,911,912 bytes`，SHA256 `EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A` |
| APK 元数据与内容 | `versionName=0.2.0`、`versionCode=2`、`targetSdk=36`；含 4 个原始音效资源；APK 内嵌 `activities.json` 与修正后的源文件 SHA256 一致（`504C8D8D…FB9C68`）；无 `INTERNET` 权限；v2 签名校验通过（Debug 证书） |
| OpenHarmony `node tools/static-check.mjs` | `43 pass / 1 warning / 0 error`；项目结构、JSON、资源引用、括号/字符串扫描与原创 WAV 参数自检通过，唯一 warning 为内容未重新做医学评审；仅作静态辅助 |
| OpenHarmony `assembleHap`（release 模式） | `CompileArkTS`、`PackageHap`、`BUILD SUCCESSFUL`，退出码 0；hvigor `5.16.2` + 公开 OpenHarmony SDK `5.0.0.71`（API 12） |
| OpenHarmony HAP 内容与哈希 | `782,868 bytes`，SHA256 `17F981C0ED561EBC2FD64BCBF237F8BACF6C273A692AD05BEBFA9F2464E8A548`；ZIP 15 个条目、CRC 检查通过；`versionName=0.2.0`、`versionCode=2000000`、API 12、`default`/`tablet`；内嵌 `activities.json` 与 4 个 WAV 与仓库源文件逐字节一致；不含 source map |
| OpenHarmony HAP 签名、安装与运行 | **未通过/未执行**：`signingConfigs` 为空，`hap-sign-tool verify-app` 退出码 1；`hdc list targets` 为空，未签名、未安装、未在设备或模拟器运行 |
| Android 真机安装与交互 | **未执行**：本机没有连接设备或模拟器 |

自动化测试覆盖：监护同意与建档校验、练习记录、报告聚合、户外日志、就诊与附件归档、家长 PIN 与暂时锁定、多孩子管理、备份完整性/校验失败保护、撤回同意限制、删除本地档案与空态页面；本版新增 54 动作/8 分类/每年龄 18 个的内容完整性与证据边界、折叠详情展开/收起、音效开关持久化与失败降级，以及开始/继续/完成提示音映射。

## 架构与代码地图

```text
kidsfit/
├── kidsfit_app/                 # Flutter Android/iOS 工程（主力实现）
│   ├── lib/domain/              # 儿童档案、同意、活动分类、练习、户外、就诊与报告规则
│   ├── lib/data/                # SQLite 存储、家庭快照、活动内容解析
│   ├── lib/services/            # 音效、附件归档、PIN 校验、备份恢复、文件选择/保存网关
│   ├── lib/presentation/        # 今日、玩法库、练习、报告、家人、家长锁与表单
│   ├── android/.../res/raw/     # 4 个项目原创合成提示音
│   ├── assets/content/          # 54 个分龄动作（8 类）
│   └── test/                    # SQLite 核心流、内容、音效、折叠 Widget 测试
├── harmony/                     # OpenHarmony 原生 ArkTS/ArkUI；已编译未签名 HAP
├── kidsfit-backend/             # 旧 Go 微服务原型：保留研究，不在客户端运行路径
├── tools/                       # 内容扩充与原创音效生成脚本
├── docs/                        # 产品、证据、技术、构建与发布文档
├── NOTICE                       # 版权与项目归属声明
├── THIRD_PARTY_NOTICES.md       # 直接依赖许可清点
└── CONTRIBUTING.md / SECURITY.md
```

数据路径：监护人同意 → 儿童档案 → 分龄计划/游戏 → 单次练习或家庭记录 → SQLite 本地存储 → 报告/备份。Android 版不连接云服务；OpenHarmony 版使用 Preferences 本地存储。

## 开源与许可

从 2026-12-29 起，项目按 **Apache License 2.0** 开源：

- **代码、文档与原创活动文案**：除非文件另有说明，均按 Apache-2.0 提供。
- **版权归属**：Copyright 2026 贾龙天（`namejlt`），详见 [NOTICE](NOTICE)；完整许可文本见 [LICENSE](LICENSE)。
- **第三方依赖**：继续适用各自许可证，直接依赖和精确锁版本见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- **名称与标识**：`KidsFit`、`小勇士`、`路小动` 等名称和标识不随 Apache-2.0 授予商标权，仅可用于合理描述项目来源。
- **内容与素材边界**：活动文案参考公开指南后由项目原创改编，仍须独立儿童运动/儿科/眼科/特教专业人员审核；提示音由仓库脚本合成，未采样第三方音频；运行时不依赖第三方字体、图片、模型权重或儿童影像。

更完整的许可范围、分发注意事项与依赖审计流程见[开源说明](docs/OPEN-SOURCE.md)。

## 文档导航

| 文档 | 内容 |
|---|---|
| [发布说明 v0.2.0-alpha.2](docs/RELEASE-NOTES-v0.2.0-alpha.2.md) / [CHANGELOG](CHANGELOG.md) | 当前精简界面、音效、54 动作/8 分类、双端构建产物、验证与限制 |
| [鸿蒙原生版说明](harmony/README.md) | ArkTS 工程结构、功能范围、公开 OpenHarmony SDK 实测编译步骤、HAP 校验与未验证边界 |
| [产品与功能需求 v2.1](docs/PRD-v2.md) | 分龄需求、P0/P1/P2、协调性子目标、儿童安全、验收与待决问题 |
| [协调性专项活动库 v0.1](docs/COORDINATION-ACTIVITY-LIBRARY.md) | 协调目标、渐进/降阶、安全与证据标签（历史基线 30 个；当前应用已扩至 54 个） |
| [市面与开源技术分析](docs/MARKET-AND-OSS-ANALYSIS.md) | 商业产品类型、开源组件/许可评估、证据转功能、移动全栈选型 |
| [技术架构与移动全栈选型 v2.0](docs/TECH-DESIGN-v2.md) | 离线边界、Flutter + Serverpod/Go 权衡、模块与数据规则、回退门槛 |
| [应用构建指南](docs/APP-BUILD-GUIDE.md) | 当前工具链、构建/测试命令、SQLite 钩子、APK 签名与安装 |
| [开源说明](docs/OPEN-SOURCE.md) / [第三方依赖声明](THIRD_PARTY_NOTICES.md) | 许可范围、第三方依赖、分发合规与新增依赖流程 |
| [发布说明 v0.1.0-alpha.1](docs/RELEASE-NOTES-v0.1.0-alpha.1.md) / [实施路线](docs/IMPLEMENTATION-ROADMAP.md) | 历史发布与审计基线 |
| [旧版 PRD](docs/PRD.md) / [旧版技术设计](docs/TECH-DESIGN.md) / [旧后端指南](docs/SERVER-BUILD-GUIDE.md) | 历史稿或旧原型资料，不代表当前客户端实现或承诺 |

## 安全、隐私与儿童使用

- **不替代医生或教练**：活动是一般儿童的游戏化运动建议，不诊断发育、视力或疾病，不保证协调性提升或近视防控效果。
- **活动前先看环境与停止条件**：需要成人陪同与看护，保证空间、防滑、器材稳固；出现疼痛、头晕、胸闷或抗拒时立即停止。
- **默认最少数据**：只在本机保存，不开账号、不上传记录；原始儿童照片/视频不会进入应用流程。
- **PIN 不等于加密**：家长 PIN 用于防止孩子误改设置或误删档案；本地数据库、附件与备份未加密。
- **备份可读**：`.kidsfit` 包含可读家庭资料，请勿上传到公共网盘、issue 或群聊。
- **待独立审核**：活动与措辞需要儿童运动、儿科、眼科及特教专业人员审核，真实家庭可用性与无障碍测试仍未开展；鸿蒙版虽已实测编译打包，仍需签名、安装与设备验证。

安全或隐私问题请按 [SECURITY.md](SECURITY.md) 私下联系维护者，**不要在公开 issue 中粘贴儿童信息、备份文件或密钥**。

## 参与贡献

欢迎代码、文档、无障碍、测试、证据核验和活动内容贡献。开始前请阅读：

- [CONTRIBUTING.md](CONTRIBUTING.md)：开发环境、提交范围、活动内容与安全审核要求。
- [SECURITY.md](SECURITY.md)：漏洞报告方式和不支持公开披露的内容。
- 提交 Pull Request 即表示你同意按 Apache-2.0 授权该贡献（Apache-2.0 第 5 条）；如贡献第三方素材，请同时标明来源与许可。

## 正式发布前仍需完成

1. 独立儿童运动/儿科/眼科/特教专业人员审核活动与措辞，并记录审核者和版本。
2. 配置有效的 OpenHarmony/HarmonyOS 签名与发布 profile，在 DevEco Studio、目标官方工具链和设备/模拟器上验证 HAP 安装、运行时存储、训练、进程重启恢复、音效和设置流程；当前只验证到公开 OpenHarmony SDK 的 release 编译打包。
3. Android 真机验收、不同屏幕/字体缩放、无障碍与文件选择器原生交互测试。
4. 使用私有发布密钥和正式签名流程；将第三方许可清单嵌入应用或安装包。
5. 真实家庭受监督可用性研究与儿童数据保护评审。
6. 相机姿态只作为后续可选 PoC：默认关闭、设备端处理、可温和失败；眼轴/OCR/诊断性功能不在当前承诺内。

详见[实施路线与审计](docs/IMPLEMENTATION-ROADMAP.md)。

## English overview

**KidsFit** is an open-source, offline-first family fitness app for children aged 3–12. It turns short daily exercise into age-appropriate play supporting fundamental movement skills, coordination, and healthy screen-break habits. The v0.2 Android preview stores everything locally, requires no account, and includes a quieter progressive-disclosure UI, four original cue sounds, 54 activities across 8 categories, parent settings, progress logs, backups, and data-rights controls. A native OpenHarmony ArkTS/ArkUI edition is also included. It has been compiled and packaged in release mode with the public OpenHarmony SDK 5.0.0.71 (API 12) and hvigor 5.16.2 into an **unsigned HAP**; signing, installation, and device/runtime testing have not been completed, and it has not been validated with DevEco Studio or the proprietary HarmonyOS NEXT SDK/HMS services.

This is an early preview, not a medical device or a clinically reviewed treatment program. Activity sourcing and boundaries are explained in the app and release notes. Camera pose estimation, OCR, cloud sync, production signing, and iOS/device validation are not part of the current release. Licensed under [Apache-2.0](LICENSE); third-party notices are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
