# KidsFit 路小动 v0.2.0-alpha.1 发布说明

发布日期：2027-01-01　标签：`v0.2.0-alpha.1`　状态：**开发者预览 / 公开测试，不是生产签名或临床认证版本**

本次是界面精简、儿童友好音效、运动内容扩充与鸿蒙源码并行的功能预览。Android 已有可安装的 release APK；鸿蒙版只提供源码并完成离线静态自检，尚未生成 HAP，也未在真机/模拟器运行。

## 交付物

| 交付物 | 位置 | 状态 |
|---|---|---|
| Android 预览 APK | `dist/KidsFit-v0.2.0-alpha.1-android.apk`，GitHub Release 附件 | 已构建、v2 校验通过；Debug 证书，未真机验收 |
| APK 校验值 | `dist/SHA256SUMS.txt` | `EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A` |
| Flutter 源码 | `kidsfit_app/` | `3.50.4` / Dart `3.14.4`；分析、格式、18 项测试通过 |
| 鸿蒙源码 | `harmony/` | 44 文件；DevEco Studio 5.x + API 12 工程的未编译源码 |
| 证据核查报告 | `docs/research/EVIDENCE-RESEARCH-2027-01.md` | 实际访问官方来源，仅审计新增 24 项，非系统综述/临床签核 |

Android 包名 `com.kidsfit.kidsfit`，应用名“路小动”，`versionName=0.2.0`、`versionCode=2`、`minSdk 24`、`targetSdk 36`，包含 `arm64-v8a`、`armeabi-v7a`、`x86_64`。大小 `54,911,912 bytes`。无 `INTERNET` 或相机权限，`allowBackup=false`、`usesCleartextTraffic=false`。四个 WAV 是项目脚本合成的原创提示音；训练内容与数据在本地，不依赖旧 Go 后端。

## 本版变化

### 1. 精简、可折叠的界面

- 玩法库首屏只保留搜索、年龄、运动类别/内容分类等选择区与紧凑动作卡；说明、步骤、安全边界与证据收进折叠详情，点击“展开详情”查看，再点可收起。
- 首页优先显示今日约定、开始/继续入口与推荐；训练页突出倒计时/进度、当前步骤和暂停/结束时的主要操作。家长设置与记录继续放在次级入口。
- 保留原有同意门禁、多孩子资料、家长 PIN、备份恢复和删除能力，不把精简界面当成减少隐私控制的理由。

### 2. 让孩子听懂流程的声音

- 四个原创 WAV：`kidsfit_start.wav`（开始）、`kidsfit_step.wav`（下一步/继续）、`kidsfit_finish.wav`（完成）、`kidsfit_stop.wav`（提前结束）。使用固定音色动机形成“开始—进行—完成/结束”的可辨识反馈，不依赖外部下载或商业音效。
- 开始、继续和完成均有明确提示；暂停不额外打扰。设置里可试听并关闭音效，开关持久化；播放失败不会阻断训练流程。Android 走原生 `MediaPlayer`，鸿蒙源码走 `AVPlayer` 并有旧回调 token 防护。

### 3. 更多运行分类与专业动作参考

- 动作库从 30 项扩展到 **54 项**，分类扩展到 **8 类**：平衡与稳定、移动与协调、操控与手眼、节奏与律动、反应与变向、力量与耐力、柔韧与放松、亲子合作。
- 三个年龄段（3–5、6–8、9–12）各有 **18 项**，每个年龄段都覆盖全部 8 类；搜索可以同时叠加年龄、类别、内容分类和关键词。
- 新增 24 项包含步骤、降阶/进阶、器材替代、安全停止条件和来源。引用了 WHO、美国 HHS、英国 NHS、CSEP、SHAPE America 与美国儿科学会健康科普等公开指南/教学标准。
- **证据边界：** 独立核查访问了官方页面，删除了 10 条没有可核实综述书目的“综述支持”标签，改为指南/教学标准间接支持；把 3–5 岁推墙游戏改为经验性设计，修正 3 个失效 NHS 链接并为相应幼儿动作补上 WHO 2019 依据，区分 WHO 5–17 岁与 HHS 6–17 岁的肌骨强化范围。详见[独立证据核查报告](research/EVIDENCE-RESEARCH-2027-01.md)。
- **这些指南团队没有审过、也没有逐项验证我们自编的游戏。** 不承诺提高成绩、治疗疾病或预防近视；项目负责人确认不等于专业团队或临床审查。旧 30 项保留原有定义和引用，本次没有对旧 30 项做同等深度的逐条重新检索。

### 4. 鸿蒙源码（未编译预览）

`harmony/` 是独立 ArkTS/ArkUI 工程源码，不是把 Web 包套壳：含单孩子的首页、玩法库、详情入场、训练计时、本地记录、设置、8 类筛选、四提示音和离线偏好存储；不含 Flutter 版的家长 PIN、多孩子、报告或备份。配置目标为 HarmonyOS API 12（`2.0.0(12)`）。验证仅为 `node tools/static-check.mjs` 的离线文本级检查：**43 pass / 1 warning / 0 error**；warning 是内容沿用 Flutter 数据、未经二次医学评审。没有使用 DevEco Studio、hvigor/ohpm、HAP 构建、签名工具或 hdc，不能把静态检查当作可编译或可运行证明。导入与验收步骤见 `harmony/README.md`。

## 验证摘要

- `flutter analyze --no-pub`：`No issues found!`，退出码 0。
- `dart format --output=none --set-exit-if-changed lib test`：退出码 0。
- `flutter test --no-pub --reporter expanded`：`+18: All tests passed!`。包含内容/证据回归测试 5 项、折叠交互 1 项、音效与训练映射 2 项，以及原有 SQLite/家庭流/Smoke 10 项。
- `flutter build apk --release --no-pub`：成功。`apksigner verify`：v2 为 true，v1/v3 为 false；证书 `CN=Android Debug`，SHA-256 `813572e6ae455b5fcbd5e1f4cbd709af465bec31a958e28978f7a8779fd80377`。这**不是**生产发布签名。
- APK 内嵌 `assets/flutter_assets/assets/content/activities.json` 与 Flutter 源文件、鸿蒙 rawfile 的 SHA-256 均为 `504C8D8D08C63EDEFAFB3A3CC5453BF4F6332B8DED2C8DD6EBE5C58BB1FB9C68`。
- 鸿蒙 `node tools/static-check.mjs`：43 pass / 1 warning / 0 error；项目结构、JSON、资源引用、括号/字符串扫描与 WAV 参数只作静态检查。

## 已知限制与升级前须知

1. **未做 Android 真机/模拟器安装、触摸、语音听感、小屏/大字体与无障碍人工验收。** 自动化测试使用 Flutter 测试环境与真实异步文件 I/O，不能替代设备验收。
2. **未生产签名、未上架应用商店。** `dist` APK 是可安装的预览包，使用调试证书；正式分发前必须用发布者控制的私有 keystore 重签，且不要把密钥或密码提交仓库。
3. **鸿蒙只到源码/文本自检。** ArkTS 类型检查、hvigor 编译、HAP 签名、ArkUI 布局、Preferences/router/AVPlayer 的实际行为、横向 chips 触摸滚动均待 DevEco Studio 5.x + API 12 设备验证。
4. **证据不是专业团队签核。** 独立核查是公开网页的桌面研究，只覆盖新增 24 项，未逐项检索 RCT、未做正式系统综述、未做临床或法律审查；无法保证页面长期可达。特殊健康状况先咨询专业人员，孩子出现疼痛、头晕、胸闷或明显不适应停止。
5. **无 iOS 构建，也不把旧 Go 后端当作客户端依赖。** 旧后端保留为独立原型，本次未新增后端部署。
6. **无真实儿童数据用于发布。** 示例/测试数据不包含真实身份或健康信息；备份不含 PIN，但用户仍应妥善保管导出的家庭数据。

## 校验与安装

```powershell
# 应输出 EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A
(Get-FileHash dist\KidsFit-v0.2.0-alpha.1-android.apk -Algorithm SHA256).Hash

adb install -r dist\KidsFit-v0.2.0-alpha.1-android.apk
```

升级/重装前请先导出家庭备份。`alpha.1` 带来的内容/数据格式变化不应被默认为稳定迁移承诺；恢复或重装前保留备份文件。公开测试反馈请提供设备型号、Android/鸿蒙版本、操作步骤与脱敏日志，勿上传儿童姓名、就诊记录或原始家庭备份。
