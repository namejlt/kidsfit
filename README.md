# KidsFit 小勇士（路小动）

面向儿童的运动习惯与基础动作发展项目：希望孩子愿意每天动一动，在游戏中练习平衡、移动、协调和身体控制，并把屏幕时间变成起身活动的机会。护眼目标是**支持户外与休息习惯**，不是治疗或近视预测。

> 状态（2026-12-29）：需求、开源与市场分析、技术选型和协调性活动库已更新；`kidsfit_app/` 已按本地优先 P0 范围落地为一个可测试的 Flutter 应用（无账号、无摄像头，业务功能不发起网络请求），包含家长 PIN、多孩子管理、附件归档与家庭备份恢复。**相机姿态评分、验光 OCR、云端同步和 Serverpod 后端尚未实现**；护眼仅支持户外与休息行为，不宣称治疗或改善近视。本机构建的 **release APK 清单不含 `INTERNET`/相机权限，但仍用 Android Debug 证书签名，只用于本地验证，不能作为商店发布包**；**debug APK 还带有 Flutter 调试模板的 `INTERNET` 权限**，不能当作“无网络包”。详见[构建记录](#构建记录2026-12-29)。

## 从哪份文档开始

| 文档 | 适合谁 | 内容 |
|---|---|---|
| [产品与功能需求 v2.1](docs/PRD-v2.md) | 产品、设计、家长共创与开发 | 以开源为主的市面分析、3–12 岁分龄需求、P0/P0.5/P1/P2 功能、协调性子目标、儿童安全与数据边界、验收与待决问题 |
| [协调性专项活动库 v0.1](docs/COORDINATION-ACTIVITY-LIBRARY.md) | 产品、儿童运动/儿科/特教顾问、内容与设计 | 30 个分龄协调性游戏（3–5、6–8、9–12 岁各 10 个），含七类协调目标、渐进与降阶、安全与证据标签；已录入客户端内容包，`reviewed` 仅代表项目内部检查，仍待独立专业审核 |
| [市面与开源技术分析](docs/MARKET-AND-OSS-ANALYSIS.md) | 产品、技术选型、法务与贡献者 | 商业产品类型、开源组件许可/适配评估、证据如何转成功能、协调性需求与移动全栈方案比较、开源合规清单 |
| [技术架构与移动全栈选型 v2.0](docs/TECH-DESIGN-v2.md) | 技术负责人、架构与开发 | 离线优先边界、Flutter + Serverpod/Go 单进程等方案权衡、目标模块与数据规则、分阶段试验和回退门槛；本地 P0 已实现，云后端仍是建议稿 |
| [现状审计与实施路线 v2.1](docs/IMPLEMENTATION-ROADMAP.md) | 维护者、开发与测试 | 实施前代码的逐项可定位发现、阶段与出口门槛；前半保留为审计基线，当前落地范围以本 README 为准 |
| [P0 离线版实施计划](docs/P0-IMPLEMENTATION-PLAN.md) | 开发与测试 | 验收主线与工程、数据、算法、界面、验证任务的拆分；属于实施过程记录，最终结果和未验证边界以本 README 为准 |
| [旧版 PRD（历史稿）](docs/PRD.md) | 追溯早期设想 | v1.0 原始设想，保留供对照；其中实时纠错、自动户外时长、视力预警等不等于现状或承诺 |

## 建议的产品优先级

1. **无摄像头也能完整使用**：打开即玩、短时活动、可选择暂停/跳过/结束，完成后留下本机记录。
2. **基础动作（FMS）+ 协调性游戏，而不是成人减脂**：平衡、移动、跳跃与落地控制、投掷/接物为底，加入双侧/交叉、手眼/脚眼、动态平衡、空间与身体感知、节奏、反应转换和动作计划七类协调性游戏；按 3–5、6–8、9–12 岁、空间/器材/声音环境给降级与无器材替代，并由专业人员审核。
3. **家长轻协同**：知道今天怎么陪、哪些是 App 引导时长、哪些只是家长记录的户外机会；不公开排名、不惩罚断签。
4. **护眼作为行为支持**：不延长屏幕时间，用离屏口令/游戏鼓励起身与休息；不宣称预防或改善近视。
5. **相机只在验证后作为可选增强**：设备端、默认保守、权限拒绝/低置信度/过热可温和回退；不保存或上传原始儿童影像，不给儿童贴能力分。

## 当前能核实什么（2026-12-29）

以下结果来自本机实际执行，不使用“应该能跑”替代验证：

- **Flutter 静态检查**：Flutter 3.50.4 / Dart 3.14.4 下迁移到 `material_ui` 1.14.0 与 `cupertino_ui` 1.1.8 后，`flutter analyze --no-pub` 输出 **`No issues found!`**，退出码 0。
- **自动化测试**：`flutter test --no-pub --timeout 90s` 通过 **10 项测试**，覆盖监护同意、建档校验、练习记录、报告聚合、户外日志、就诊摘要与附件归档、家长 PIN 错误次数与暂时锁定、多孩子切换/编辑/删除、家庭备份完整性/校验失败保护/撤回同意限制、删除本地档案和空态页面。
- **Android 构建**：本机使用 JDK 21、Android SDK 与 Flutter 3.50.4 完成了 `assembleDebug`，产出 debug APK（160,177,896 bytes）；实际构建记录、权限检查与限制见下方[构建记录](#构建记录2026-12-29)。这仅验证 Android debug 构建，**未验证 iOS、真机安装/交互或 release 构建**。
- **旧 Go 后端**：`go test ./...`、`go vet ./...`、`go build ./...` 在本环境通过，仅说明 Go packages 可编译/测试；本轮 Flutter 客户端**不调用**它，未验证 API、数据库或端到端链路。

### 本地 P0 已实现的功能

- **首次使用与监护人同意**：阅读儿童隐私/监护同意 v1，明确同意后才能建档；支持 3–12 岁、昵称与出生年月。首次建档同时设置 4 位家长 PIN（拒绝常见弱 PIN，使用随机盐与多次迭代的 HMAC-SHA256 校验值存储，不保存明文）。撤回同意后停止新练习、新增记录和导出，已有记录留在本机；可重新同意或彻底删除档案。
- **今日计划与推荐**：按年龄段（3–5、6–8、9–12 岁）从 30 个内置协调性游戏中生成计划；可换掉单个推荐、选择今天先休息或重新安排，也可以从玩法库自选。计划受家长在“家人”页设定的小约定影响。
- **家庭小约定**：可设一次愿意玩的时长（5、8、10、15、20、25、30 分钟）、每天最多推荐 1–3 项、是否允许跳跃、是否只安排坐姿/低重心、是否需要成人近身协助、安静优先、小空间优先、练习中每 10/20/30 分钟提醒休息，以及不设目标或 30/60/90/120 分钟的户外时间约定。它们是家庭安排，不是医疗处方、训练任务或达标指标。
- **协调性玩法库**：30 个活动（每个年龄组 10 个，覆盖平衡、移动、跳跃落地、投掷接物及双侧/交叉、手眼脚眼、节奏、反应转换、空间感知等专项目标）；支持搜索、“我家年龄”、“可以自己试试”与七类协调领域筛选；每个活动有分步说明、目标、器材替代、渐进/降阶、安全与停止提示。
- **单次练习闭环**：查看步骤与安全提示后开始；支持暂停/继续、跳过、降低难度、结束、记录心情和本机保存；不开启摄像头，不要求穿脱设备或上传照片。
- **记录与趋势**：7/28 天本地报告，展示练习次数、接触的动作领域等过程指标；**不计算能力总分、不排名、不把出勤当达标或疗效**。户外时间单独作为行为日志，支持场景、分钟、日期、备注和删除。
- **就诊摘要与附件**：把家长填写的内容整理为本机摘要，并可附加本地文件；就诊摘要不是诊断，附件不会被上传或自动识别为验光结果。
- **家庭与数据权利**：可建立多个孩子档案、切换与编辑资料、逐个删除或清空家庭；家人页由家长 PIN 保护，重新打开应用后默认锁定，连续 5 次输错 PIN 暂时锁定 1 分钟。
- **家庭备份与恢复**：可导出 `.kidsfit` 备份，内含全部孩子、练习/户外/就诊记录和附件原文件；文件是可读 JSON，附件以 Base64 保存，**没有加密也不含家长 PIN**，需要家长自行妥善保管。恢复前二次确认，会校验格式、附件哈希与大小并覆盖本机当前家庭；校验失败时保留原数据。当前只在本机手动导入导出，没有云同步或自动备份。

### 明确没有实现或需要外审

- **没有相机姿态评分或 AI 动作识别**：旧实验代码未接入本次本地原型；旧后端的 AI/OCR 固定模拟值没有被当作真实能力。
- **没有云账号、云同步、Serverpod 后端、跨设备恢复**：移动全栈方案只是设计建议。
- **没有验光单 OCR、视力测量或眼轴分析**：护眼模块仅是户外与休息行为支持，不能替代眼科检查。
- **没有把家长 PIN 当作加密**：它只是本机界面门禁，用于防止孩子误改设置或误删档案；本地 SQLite、附件与导出的备份均未加密。PIN 校验值使用随机盐和迭代 HMAC-SHA256，不等于数据库加密或设备级安全边界。
- **不是医疗或康复产品**：活动是面向一般儿童的游戏化运动建议，不诊断发育迟缓、不治疗疾病、不保证近视防控效果；独立儿童运动/儿科/眼科与特教顾问审核、真实儿童可用性研究和安全测试仍是发布前门槛。

### 代码地图（高层）

- `kidsfit_app/lib/domain/`：儿童档案/同意、活动与步骤模型、练习/户外/就诊记录、报告聚合规则。
- `kidsfit_app/lib/data/`：SQLite 本地存储与事务、家庭数据快照/替换、活动内容解析。儿童年龄规则与同意门禁在应用层校验。
- `kidsfit_app/lib/services/`：本地附件归档、家长 PIN 校验与重试保护、家庭备份校验及原子恢复、文档选择/保存网关。
- `kidsfit_app/lib/presentation/`：应用状态控制器、首次使用、今日、玩法库、练习过程、报告、就医记录、家人与数据权利页面，以及家长锁和多孩子表单。
- `kidsfit_app/assets/content/activities.json`：30 个已内置的分龄协调性游戏，含 7 类动作领域标签、渐进/降阶、安全说明和来源备注。
- `kidsfit_app/test/`：SQLite FFI 核心流测试（含家长 PIN、多孩子、备份恢复）与 Widget 同意门禁/四栏主页测试。
- `kidsfit-backend/`：Go 分层服务（HTTP handler、application/usecase、domain、infrastructure、AI/OCR 适配器与数据库仓储）。
- 旧版客户端的登录、云同步、相机/姿态识别与模拟 AI 界面已从工作树移除，可在 Git 历史中追溯；`kidsfit-backend` 的 Go API 与 AI/OCR 模拟实现保留但不在客户端运行路径上。
- `docs/`：产品需求、市场/开源分析、实施审计。
- `docker-compose.yml` 与部署配置：旧后端依赖环境线索；本轮未启动完整服务栈验证。

### 移动端全栈方向（建议，尚未实现）

若团队准备承担认证、家庭/儿童档案、业务 API、数据库迁移、同步与部署的完整移动端后端，[技术架构 v2](docs/TECH-DESIGN-v2.md) 推荐 **Flutter + Serverpod（Dart 服务端）+ PostgreSQL 的模块化单体**，以保留现有 Flutter 工程、减少小团队跨语言成本。前提是团队确实需要云端；**P0 仍应纯本地离线、无账号、无网络可用**。现有 Go 微服务是原型，在决策前冻结，不再扩微服务；P0 验证后以时间盒 spike 检查账号/档案/同步/删除，通过才单写迁移，失败则退回 Flutter + Go 单进程模块化单体。Serverpod/Supabase 的版本与许可已核实，但本轮**未安装 Serverpod、未集成、未做性能测试**；加权分数只用于架构讨论。

## 本地验证命令（如实记录结果）

客户端（Flutter 3.50.4，本机命令）：

```powershell
cd kidsfit_app
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --timeout 90s
flutter build apk --debug --no-pub
flutter build apk --release --no-pub
```

本机结果：`flutter test` 通过 `10: All tests passed!`；`flutter analyze --no-pub` 输出 `No issues found!` 且退出码 0；debug 与 release APK 均构建成功。**产物、权限、签名与未验证边界**：见下方“构建记录”；不把 Gradle 下载或 JDK/SDK 存在当作 APK 成功。

Windows 上单元/Widget 测试使用 `sqflite_common_ffi` 的系统 SQLite 钩子（`hooks.user_defines.sqlite3.source: system` / `winsqlite3.dll`），避免测试构建时下载二进制；Android/iOS 正式端仍通过 `sqflite` 插件使用平台数据库。若更换平台或移除该钩子，需要重新验证数据库打开与构建。

旧 Go 后端（仅作独立验证，不是客户端依赖）：

```powershell
cd kidsfit-backend
go test ./...
go vet ./...
```

本机结果：`go test ./...` 与 `go vet ./...` 均退出 0；多数服务端包没有测试文件，这不等于完整后端或集成验证。

### 构建记录（2026-12-29）

- 环境：Flutter 3.50.4 / Dart 3.14.4，JDK 21（Temurin），Android SDK Platform 35/36、NDK 28.2.13676358、CMake 3.22.1。
- 依赖适配：界面迁移到 `material_ui` / `cupertino_ui`；`file_picker` 升到 13.6.3，就诊附件选择改用 `FilePicker.pickFile`（v13 移除了 `FilePicker.platform` 旧 API）；移除未使用的 `integration_test` 开发依赖，避免 release 登记不存在的测试插件。`android/gradle.properties` 设 `kotlin.incremental=false`，绕过本机 release 插件 Kotlin 增量缓存关闭失败，代价是插件编译更慢。
- 实际命令：`flutter build apk --release --no-pub` 与 `flutter build apk --debug --no-pub`，均设 `GRADLE_OPTS=-Dorg.gradle.daemon=false`；本机 Gradle daemon 偶发 UDP 端口绑定地址冲突，遇到时重试即可，不是应用代码错误。
- 结果：release `Running Gradle task 'assembleRelease'... 184.9s` → `√ Built build\app\outputs\flutter-apk\app-release.apk (52.1MB)`；debug `Running Gradle task 'assembleDebug'... 145.0s` → `√ Built build\app\outputs\flutter-apk\app-debug.apk`；两次 Flutter 退出码均为 0，升级后构建日志未再出现 KGP 兼容性警告。
- release 产物：`D:\code\github\kidsfit\kidsfit_app\build\app\outputs\flutter-apk\app-release.apk`；大小 54,610,916 bytes；SHA256 `CDA58BA6E7ED17FA6E931860B7D811C5A999F2EEF217022E8048E90B56EF505F`；包名 `com.kidsfit.kidsfit`，versionName 0.1.0 / versionCode 1，label“路小动”，启动 Activity `com.kidsfit.kidsfit.MainActivity`，minSdk 24 / targetSdk 36，ABI arm64-v8a / armeabi-v7a / x86_64。
- **release 权限与签名事实**：`aapt dump badging` 仅检出 `com.kidsfit.kidsfit.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`，**无 `INTERNET`、无相机权限**；合并清单为 `allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false`。`apksigner verify` 通过，但签名证书是 `CN=Android Debug`（`android/app/build.gradle.kts` 的 release 使用 debug signingConfig），因此这是可本地验证的测试包，**不是生产签名或商店发布包**。
- debug 产物：`D:\code\github\kidsfit\kidsfit_app\build\app\outputs\flutter-apk\app-debug.apk`；大小 192,984,521 bytes；SHA256 `04D40AF6ED0D4311F9C8AA247B419706FDC380572D9E549CB69FC72ED4CF6D3A`；同样 minSdk 24 / targetSdk 36 与三 ABI。`aapt dump badging` 检出 `android.permission.INTERNET` 和上述动态接收器权限、**无相机权限**；INTERNET 来自 Flutter 默认调试清单（热重载/调试通信），业务功能离线可用并不等于调试产物没有网络权限。
- 未验证边界：`adb devices -l` 没有连接设备，未做真机安装、触控交互、文件选择器原生弹窗、无障碍或性能测试；未测试 iOS、正式 keystore 签名、应用商店上架或云同步（未实现）。release 是“编译/打包成功”，不是“发布验收通过”。

## 参与与下一步

- 原始阶段安排见 [实施路线](docs/IMPLEMENTATION-ROADMAP.md)（R0 口径/工程基线、R1 无摄像头 P0、R2 相机单动作 PoC、R3 家长体验与开放内容工具、R4 可选云同步/发布；与 PRD 的 Phase 0–3 是两套编号）。本轮已补齐本地工程基线与无摄像头 P0 主流程，**不表示这些阶段已全部完成**。
- 下一步优先：独立儿童运动/儿科/眼科/特教专业人员审阅活动与措辞、真实家庭可用性与无障碍测试、补 Android/iOS 真机运行证据、完善年度年龄复核与数据迁移测试、评估儿童友好的离线语音/动画示范和内容本地化。相机评分、OCR 只能在独立安全与有效性验证通过后进入可选实验范围。
- 儿童运动/儿科/眼科专业审核、监护人同意、内容素材来源与许可，是儿童产品发布前的必需项，不应只靠开发者判断。
- 当前旧服务端模拟 AI/OCR 不得作为真实服务对外；儿童照片、验光单和原始视频不得进入测试/演示仓库。
- 贡献前请先读路线图与本 README 的验收及安全边界；提交内容时附来源、许可、适龄与安全说明。安全或隐私问题请私下联系维护者，不要在公开 issue 中贴儿童数据。

## 许可证与名称

根目录已有 [Apache License 2.0](LICENSE) 全文，但版权人与年份未填写；活动文本、界面图片、字体、音频、模型与“KidsFit / 小勇士 / 路小动”等名称的许可或归属尚未逐项确认。**是否按 Apache-2.0 对外开源、内容采用何许可，需由版权权利人确认后再统一；在此之前不应称为已完成合规的开源发行。** 本 README 不代表法律意见。第三方组件与证据来源见 [市场与开源分析](docs/MARKET-AND-OSS-ANALYSIS.md)。
