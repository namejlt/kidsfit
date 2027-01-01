# 路小动 KidsFit · HarmonyOS NEXT 原生版

基于 **ArkTS / ArkUI / Stage 模型** 的独立鸿蒙工程，源码位于仓库的 `harmony/` 子目录。它复用 KidsFit 现有的内容目录、绿色 / 奶油 / 橙色视觉和儿童友好交互，不修改 Flutter 工程或仓库根目录文件。

> **交付状态：源码已写完，只通过离线静态自检；未编译、未签名、未安装、未在模拟器或真机运行。**
> 构建机没有可用的 DevEco Studio、HarmonyOS SDK、hvigor、ohpm、API 12 设备或模拟器。因此“可导入 DevEco Studio”是工程结构目标，**不是已验证结论**；“已实现”在下文均指源码路径已写好，不等同于行为已验证。

## 1. 范围与设计原则

- **平台**：HarmonyOS NEXT，`compatibleSdkVersion: "5.0.0(12)"`，Stage 模型，ArkTS / ArkUI 声明式界面。
- **只读参考**：仓库根 README、Flutter 版的配色、页面结构、训练流程、内容与状态模型。
- **只写目录**：本任务所有新增文件都在 `harmony/` 下；没有改 `kidsfit_app/` 或根目录文件。
- **离线、隐私友好**：零 `requestPermissions`，不引入网络 / 统计 / 广告 / 云同步 SDK，不收集账号、位置、通讯录、健康数据；记录仅写入应用沙箱内的 Preferences。
- **儿童友好且精简**：大圆角、明显的主操作、短句、柔和的分区颜色；训练入场页默认只展示核心信息，安全、步骤、证据边界放在默认折叠的区域里。

## 2. 功能对照

| 能力 | 原生版源码实现 | 验证状态 |
| --- | --- | --- |
| 首页今日概览 | 问候语、日期、当前年龄段、绿色目标卡、今日运动分钟 / 目标分钟、进度条、今日约定完成数 | 未运行 |
| 开始 / 继续训练 | 首页显示进行中的训练卡（暂停时显示“继续”）；回到训练页恢复计时与步骤；同一时间只允许一个进行中的训练 | 未运行 |
| 3 个今日约定 | 按年龄段从 54 个内容中确定性选 3 个，兼顾移动 / 稳定 / 操控；可“换一个”（记录今日替换）、可“今天先休息”、可重新安排；完成的约定保留在今日结果里 | 未运行 |
| 动作库筛选 | 年龄：我的年龄 / 全部 / 3–5 / 6–8 / 9–12；运动类别：全部 / 移动 / 稳定 / 操控；**内容分类：全部 + 8 类**（平衡与稳定、移动与协调、操控与手眼、节奏与律动、反应与变向、力量与耐力、柔韧与放松、亲子合作），独立单行横向滑动 chips，与年龄 / 运动类别 / 搜索可叠加；无结果和清空筛选状态 | 未运行；分类与搜索接线通过静态文本抽检 |
| 动作详情 | 适合年龄、类别、时长、能否自己玩、器材、玩法、难度与口令模式、适龄安全提示、停止条件、证据标签与证据边界 | 未运行 |
| 训练入场页 | **默认精简**。安全须知全部、步骤、证据边界各自独立折叠，初始全部收起；支持难度（降低一步 / 基础 / 挑战）与口令模式（听口令 / 看动作卡） | 未运行 |
| 训练进行页 | 计时、步骤进度、当前步骤、上一步 / 下一步、暂停 / 继续、听口令与看动作卡切换、调整口令、提前结束 | 未运行 |
| 完成流程 | 做完后选择“开心 / 一般 / 今天先不做 / 跳过”；记录时长、实际难度、口令模式、情绪、是否和家长一起；结果页显示本次用时与鼓励文字 | 未运行 |
| 音效 | 使用 `@kit.MediaKit` 的 `media.AVPlayer` 从 rawfile 读取 4 个项目合成原创 WAV：新开始 → `start`；暂停后继续 / 切换步骤 → `step`；完成（开心或还不错）→ `finish`；提前结束（今天先不想再玩或先到这里）→ `stop`。暂停、退回只保存不播音；换音效先释放上一个 AVPlayer，失败静默降级 | 未运行；AVPlayer 状态机、4 个 rawfile descriptor 与真实听感需在 API 12 工具链验证 |
| 本地数据 | `@kit.ArkData` 的 Preferences：儿童设置、最多 120 条训练记录、进行中的训练、今日约定替换状态 | 未运行 |
| 设置与清除 | 昵称（最多 12 字）、年龄段、目标分钟、声音开关（保存后练习时静音）、4 个提示音分别试听、保存、清除本机全部记录 | 未运行；四音试听 / 静音接线通过静态文本抽检 |
| 隐私说明 | 设置页与训练结果页均说明只在本机保存；manifest 无权限；源码无网络 API | 静态扫描；运行时未验证 |

### 有意保留或简化之处

- 原生版目前是**单儿童、单机**体验：默认昵称“小勇士”、年龄段 6–8、目标 15 分钟、声音开启；首次打开不强制走引导。设置页可改昵称与年龄段。
- 没有移植监护同意流程、家长中心 / PIN、多孩子档案、云同步、数据导出、账号体系或广告；这些不应被理解为已经在鸿蒙版可用。
- 活动插画用**本地 emoji 图形 + 分类软色圆形底**替代 Flutter 的 Material 图标字体；图标映射在 `ActivityBadge.ets`。启动图标是脚本绘制的原创 PNG。
- 内容目录的 `categoryId` / `categoryLabel`（8 个内容分类）已做成玩法库里的独立筛选项，但只做**单选**（全部或某一类）；它和 Flutter 里的 8 类筛选含义一致，界面改为单行横向滑动，避免把筛选区堆得过高。搜索覆盖标题、玩法、运动标签、器材、分类 id 与分类名称；三个维度与搜索可同时生效。
- 提示音在 Harmony 工程内只保留 4 个已复制的 rawfile WAV，不附带生成脚本；原始生成脚本与合成说明位于 Flutter 仓库的 `tools/generate_kidsfit_sounds.py`。设置页试听不受上方开关影响，练习时是否播放由**已保存的**声音开关决定。
- 由于没有 SDK，偏好键、存储迁移、版本兼容和异常分支都未做运行时测试。

## 3. 界面与视觉

主题常量在 `entry/src/main/ets/common/Theme.ets`，与 Flutter 版现有设计保持一致：

| 用途 | 颜色 |
| --- | --- |
| 主绿色 | `#147C67` |
| 奶油背景 | `#FFF9EF` |
| 强调橙 | `#FF8A45` |
| 正文深绿灰 | `#24352F` |
| 薄荷浅绿 | `#DFF5EA` |
| 蜜桃浅橙 | `#FFEADB` |
| 卡片白 | `#FFFFFF` |
| 卡片描边 | `#F0E8D9` |

主流程是单窗口内的多页面路由，均列在 `main_pages.json`：

1. `pages/Index`：今日 / 玩法双标签主页、加载与错误重试。
2. `pages/ActivityDetail`：入场页，默认精简 + 三个折叠区域。
3. `pages/Training`：计时训练、暂停、步骤、音效、心情选择与完成结果。
4. `pages/Settings`：本机设置、试听、清除数据与隐私说明。

带计时器的训练页面在 `onPageHide` 时暂停并保存；系统返回会先暂停并保存再离开。所有设置、训练记录、进行中训练与今日约定替换均仅存本机。

## 4. 工程结构

```text
harmony/
├─ AppScope/
│  ├─ app.json5                         # bundleName=com.kidsfit.harmony, 0.1.0
│  └─ resources/base/
│     ├─ element/string.json            # 应用名与描述
│     └─ media/app_icon.png             # 192×192 原创启动图标
├─ entry/
│  ├─ build-profile.json5               # Stage 模块构建配置
│  ├─ hvigorfile.ts
│  ├─ oh-package.json5
│  ├─ obfuscation-rules.txt
│  └─ src/main/
│     ├─ module.json5                   # 入口 Ability、页面配置、零权限
│     ├─ ets/
│     │  ├─ entryability/EntryAbility.ets
│     │  ├─ pages/
│     │  │  ├─ Index.ets                # 主页、加载、标签栏
│     │  │  ├─ ActivityDetail.ets       # 精简入场页与折叠区域
│     │  │  ├─ Training.ets             # 计时训练、暂停、步骤、完成
│     │  │  └─ Settings.ets             # 设置、试听、清除记录
│     │  ├─ components/
│     │  │  ├─ HomeView.ets             # 首页概览、约定、休息卡
│     │  │  ├─ LibraryView.ets          # 动作库筛选、搜索、列表
│     │  │  ├─ PlanCard.ets             # 今日约定卡片
│     │  │  ├─ ResumeCard.ets           # 继续训练卡
│     │  │  ├─ ActivityBadge.ets        # 活动图标映射与徽章
│     │  │  ├─ CollapsibleHeader.ets    # 可折叠区域标题
│     │  │  └─ MoodSheet.ets            # 完成后的心情选择
│     │  ├─ model/Models.ets            # 年龄段、活动、设置、训练、快照
│     │  ├─ common/
│     │  │  ├─ Theme.ets                # 配色与字号常量
│     │  │  └─ DateUtils.ets            # 本地日期键、格式化、稳定哈希
│     │  └─ service/
│     │     ├─ KidsFitStore.ets         # 状态、业务规则、Preferences 持久化
│     │     ├─ Planner.ets              # 每日 3 个约定的确定性规划
│     │     └─ SoundService.ets         # AVPlayer 本地短音，失败时安全降级
│     └─ resources/
│        ├─ base/element/string.json    # 模块、Ability、应用标签
│        ├─ base/element/color.json     # 启动背景与主题色
│        ├─ base/media/icon.png         # 192×192 应用图标
│        ├─ base/media/startIcon.png    # 192×192 启动图标
│        ├─ base/profile/main_pages.json
│        └─ rawfile/
│           ├─ activities.json          # 54 个活动内容，来源与同步规则见第 6 节
│           ├─ kidsfit_start.wav        # 开始提示音，项目合成原创
│           ├─ kidsfit_step.wav         # 换一步 / 继续提示音，项目合成原创
│           ├─ kidsfit_finish.wav       # 完成提示音，项目合成原创
│           └─ kidsfit_stop.wav         # 提前结束提示音，项目合成原创
├─ hvigor/hvigor-config.json5
├─ hvigorfile.ts
├─ build-profile.json5                  # API 12、HarmonyOS、default 产品
├─ oh-package.json5                     # 无第三方依赖
├─ .gitignore
├─ README.md
└─ tools/
   ├─ static-check.mjs                   # 离线静态自检（不是编译器）
   └─ generate_icons.ps1                 # 用 System.Drawing 重绘三个 PNG
```

配置类 `.json5` 文件全部采用 **严格 JSON 子集**（无注释、无尾逗号、无未加引号键），便于普通 JSON 解析器与静态检查；DevEco / hvigor 可按 `.json5` 正常读取。

## 5. 如何构建（待在装有工具链的机器上验证）

### 前置

- DevEco Studio 5.x，已安装支持 HarmonyOS NEXT API 12 的 HarmonyOS SDK（本工程声明 `5.0.0(12)`）。
- 能运行 `ohpm`、hvigor 的本机工具链（DevEco 自带）。
- 运行目标：API 12+ 的 HarmonyOS NEXT 真机或模拟器；真机运行需要签名。

### DevEco Studio 方式（推荐）

1. 用 DevEco Studio **打开 `harmony/` 目录本身**（不是仓库根目录）。若从仓库根打开，需要把 `harmony/` 作为 Harmony 工程导入。
2. 等待首次同步；如提示缺少依赖或 hvigor wrapper，使用 IDE 自带工具链补齐本地生成物后再同步。仓库未提交本机生成的 `oh_modules/`、`.hvigor/`、`local.properties`、`hvigorw` wrapper 或签名材料。
3. 在 Project Structure → Signing Configs 配置调试签名（自动签名或自有 profile）。`build-profile.json5` 的 `signingConfigs` 目前为空，这是有意留给本机配置的；未签名构建不能直接装到真机。
4. 选择 `entry` 模块与 API 12 设备 / 模拟器，执行 Run。第一次建议先执行 Build 以收集 ArkTS 编译错误，再运行。
5. 如 IDE 要求同步依赖：本工程运行时 `dependencies` 和 `devDependencies` 均为空，不需要第三方 npm / ohpm 包；`ohpm install --all` 只会建立本工程依赖元数据。

### 命令行示例（未在本机执行，仅作排查参考）

```powershell
cd harmony
ohpm install --all
hvigorw assembleHap --mode module -p product=default -p module=entry@default -p buildMode=debug --no-daemon
```

本目录没有放 `hvigorw` / `hvigorw.bat` / `hvigor/hvigor-wrapper.js`（通常由 IDE 生成或随官方模板提供）。若要直接用命令行，先使用 DevEco 生成的 wrapper，或从同版本官方 API 12 空工程补齐再运行；具体参数以本机 hvigor 版本为准。

## 6. 资源来源与内容边界

- `rawfile/activities.json`：从仓库内 Flutter 版 `kidsfit_app/assets/content/activities.json` 同步而来，不在 Harmony 另写一份内容。当前 54 个活动，覆盖 3–5 / 6–8 / 9–12 三个年龄段和全部 8 个内容分类；每个活动带 `categoryId` / `categoryLabel`，玩法库据此筛选。`tools/static-check.mjs` 会比对源文件与副本的 SHA-256，若有漂移直接失败；具体当前哈希、各年龄段与各分类数量以该命令输出为准。内容包的 `reviewStatus=owner_approved`、每项 `status=owner_approved`、`reviewer=项目负责人（用户确认，非临床审查）`、`reviewDate=2027-01-01`、`validUntil=2027-12-31` 是 Flutter 内容侧的评审状态，**不代表本原生版完成了新的医学、儿童发展学或临床审查**。内容包 note 明示“不能替代医疗评估或治疗”“不代表单项疗效验证”；入场页的证据边界与停止条件只按内容展示，不构成医疗建议。若 Flutter 内容再次变更，先在 Flutter 侧定稿，再同步此副本并重跑静态检查。
- `AppScope/resources/base/media/app_icon.png`、`entry/.../media/icon.png`、`startIcon.png`：原创启动图标，由 `tools/generate_icons.ps1` 以 System.Drawing 绘制并缩放到 192×192，未使用外部图标素材。
- `rawfile/kidsfit_start.wav`、`kidsfit_step.wav`、`kidsfit_finish.wav`、`kidsfit_stop.wav`：**项目合成原创提示音**，无录音、无采样、无第三方音乐或旋律。它们与 Flutter 版使用的四个 Android raw 提示音逐文件相同，原始生成脚本为 Flutter 仓库的 `tools/generate_kidsfit_sounds.py`（纯正弦音叠加、短包络与淡出，PCM 单声道 44.1 kHz 16-bit）；本轮只复制到 Harmony 的 rawfile，**没有修改 Flutter 仓库**，Harmony 内也不附生成脚本。旧版单文件 `cue_chime.wav` 与 `tools/generate_sound.py` 已移除。

| Harmony rawfile | 播放时机 | 时长 | 字节 | SHA-256 |
| --- | --- | --- | --- | --- |
| `kidsfit_start.wav` | 开始新训练 | 0.60 s | 52964 | `635fe26182360b67d106f82b611e0bcb9b5fb615bdd4c73acc4e159aca4784a5` |
| `kidsfit_step.wav` | 暂停后继续、切换到上一步 / 下一步 | 0.31 s | 27386 | `3ca6caee9d5b2cf91e1de69f6d365b997e818b76bd1976710b91f25e05672ca1` |
| `kidsfit_finish.wav` | 完成本次练习（选择开心 / 还不错） | 0.90 s | 79424 | `04ffdbed5bf2a01c7924314c5fb7d8ac35202677ee427ea86f1120efeaf731e4` |
| `kidsfit_stop.wav` | 提前结束（今天先不想再玩 / 先到这里） | 0.68 s | 60020 | `1534c6481dc505d1a2e77a3b39d805aff91b84bf5f2ded8f42905bffee8abf8f` |

这些只是界面提示音，不是医疗或训练效果音。暂停、保存并返回、切后台不播音；设置页四个“试听”按钮直接播放对应 cue，不受静音开关影响，练习时是否出声以已保存的 `soundEnabled` 为准。
- `tools/static-check.mjs`、`generate_icons.ps1` 为本项目新写的工具脚本；静态检查不调用网络。内容与音频的原始生成脚本位于 Flutter 工程，不在本目录。

## 7. 数据与隐私

- 存储位置：应用沙箱内 Preferences 文件 `kidsfit_preferences`（由 `@kit.ArkData` 管理）。
- 存储内容类别：儿童昵称与年龄段、目标分钟、声音开关；最近最多 **120 条**训练记录（活动、难度、口令模式、计划/实际秒数、心情、是否完成、是否和家长一起）；一条进行中的训练快照；今日被替换的活动 id。**不存账号、位置、联系人、相机、麦克风、传感器或健康平台数据。**
- 退出/切后台：`Training.ets` 在页面隐藏时暂停并保存；应用重启后，`KidsFitStore.init` 会把恢复出的进行中训练强制置为暂停，等孩子点“继续”。计时进度约每 5 秒落盘一次，进程被强杀时可能只恢复到上一个保存点。
- 默认档案：昵称“小勇士”、6–8 岁、每日目标 15 分钟、声音开。年龄段目标分钟：3–5 为 10 分钟、6–8 为 15 分钟、9–12 为 20 分钟。
- 清除：设置页“清除本机记录”通过确认弹窗后删除上述本机键并重置为默认档案；同时清空内存状态与历史。该操作不可恢复。
- `entry/src/main/module.json5` 没有 `requestPermissions`，也没有后台 service / extensionAbility；源码没有 `@kit.NetworkKit`、`fetch`、`http`、`WebSocket` 等网络调用。此结论来自离线静态扫描，不代表 SDK 编译器或系统权限审查已完成。

## 8. 静态验证：已验证什么、没有验证什么

### 已执行

在 Windows 上、`D:\code\github\kidsfit\harmony` 目录，使用 Node.js v26.15.1 运行：

```powershell
node tools/static-check.mjs
```

本机 Node.js 执行结果（最终以该命令本次输出为准）：

- **43 pass / 1 warning / 0 error**，退出码 0；这是 2027-01-01 对最终同步内容的最后一次运行结果。
- 结构：43 个必需文件齐全（AppScope 配置、manifest、4 个页面、组件、model、service、资源、内容、音频、工具与 README）；`harmony/` 共 44 个文件、18 个 `.ets`（4674 行）。
- 解析：12 个 JSON / 作为严格 JSON 的 JSON5 文件全部解析成功。
- 身份：`com.kidsfit.harmony`，版本名 `0.1.0`，`entry/entry/EntryAbility`，`compatibleSdkVersion=5.0.0(12)`，`runtimeOS=HarmonyOS`。
- 权限与依赖：manifest 未声明 `requestPermissions`，无扩展 Ability，无第三方运行时依赖。
- 页面：`main_pages.json` 的 4 个页面都存在、带 `@Entry`，且 `pages/` 下没有漏列页面。
- 资源引用：检查 9 处 `$string/$media/$color/$profile/$r` 等引用，未发现未定义资源。
- ArkTS 源码：18 个 `.ets` 的字符串 / 注释屏蔽后括号配平；相对导入目标存在且符号有导出；未用 `any` / `unknown` / `object` 等受限类型；未见网络 API、日志输出或未 await 可疑模式告警。**这不是 ArkTS 类型检查或语法编译。**
- 资源二进制：3 个 PNG 均为 192×192、13012 bytes、有有效 PNG 签名；4 个 WAV 均为 PCM 单声道 44100 Hz 16-bit，时长与哈希见第 6 节；4 个音频与 Flutter `res/raw` 逐文件 SHA-256 相同。
- 内容：`activities.json` 最终版本 `2027-01-01.1`，54 个活动、3–5 / 6–8 / 9–12 各 18 个；重复 id、空必填字段（含 `categoryId` / `categoryLabel`）、步骤为空、类别、时长、canSolo / canWithFamily 组合、30 种图标映射、8 个内容分类齐全均通过检查。分类计数：操控与手眼 13，平衡与稳定 / 移动与协调 / 节奏与律动 / 反应与变向各 7，力量与耐力 / 亲子合作各 5，柔韧与放松 3。
- 内容同步：Harmony 副本与 Flutter `kidsfit_app/assets/content/activities.json` SHA-256 相同，为 `504c8d8d08c63edefafb3a3cc5453bf4f6332b8ded2c8dd6ebe5c58bb1fb9c68`（155127 bytes）；54 项 `status=owner_approved`，内容 note 含“不能替代医疗评估或治疗”“不代表单项疗效验证”。评审字段只说明内容侧状态，不是本机重新评审。
- 证据标签：检查脚本**不硬编码标签名单**，对最终内容原样汇总。当前分布为“综述支持（存在异质性与局限）”23 项、“经验性设计（直接证据不足）”13 项、“指南/教学标准间接支持（非单项疗效验证）”10 项、“有限证据/研究阶段”6 项、“专业指南支持（非单项疗效验证）”2 项。这是内容标签统计，不是本原生版对疗效的判定；检查脚本也不会把新增或不再出现的标签当成旧文案硬性要求。
- 功能接线：18 项文本抽检覆盖玩法库 8 分类（独立状态、过滤、横向 chips、标准标签、搜索、保留年龄段 / 运动类别）与音效（4 文件映射、开始 / 继续 / 换步 / 完成 / 提前结束、静音、可选不阻塞、设置四音试听与持久化）。**只证明源码包含这些接线文本，不证明 UI 行为或音效已经运行。**
- 唯一 warning：活动内容与评审状态为从 Flutter 仓库同步的内容，本次未重新做医学或儿童发展学评审。

### 尚未验证（必须由拥有工具链的机器完成）

| 项目 | 为什么未验证 / 需要在哪验证 |
| --- | --- |
| DevEco Studio 导入与 ohpm / hvigor 同步 | 本机没有 DevEco Studio / HarmonyOS SDK；工程布局、`hvigorfile.ts` 和配置文件未经 IDE 实际识别 |
| **ArkTS 编译、类型检查、ArkUI DSL 编译** | 没有 SDK 编译器；装饰器、成员 `@Builder`、`ForEach` 键、`@Prop` 对象、资源类型、媒体 API 签名均可能暴露真实编译错误 |
| HAP 构建、签名、安装 | 没有 hvigor / 签名配置 / 设备；`signingConfigs` 为空，wrapper 未随工程提交 |
| 界面与交互 | 未在预览器 / 模拟器 / 真机渲染；布局溢出、横屏 / 平板 / 小屏、字号放大、点击与滚动行为未验证 |
| 首页三约定、继续训练、换一个、休息 | 仅由静态代码路径推导，未执行 `KidsFitStore` / `Planner` |
| 计时器、后台与进程恢复 | 未验证 `setInterval`、`onPageHide` / `onPageShow`、系统返回、进程杀死的真实时序 |
| Preferences 读写、清除、多日切换 | 未运行；API 12 `getPreferences` / `get` / `put` / `flush` 的类型与行为需工具链验证 |
| AVPlayer 四提示音 | 未验证 `media.createAVPlayer`、四个 `getRawFd('kidsfit_*.wav')`、`fdSrc`、状态机与真实播放；`playToken` 防旧回调 / 连点竞态、失败静默降级与升级再试听都只是源码设计，需在 API 12 工具链确认 |
| 路由与返回 | `@kit.ArkUI` 的 `router.pushUrl` / `replaceUrl` / `back`、页面参数未运行；`router` 为兼容性 API，后续可迁移到 Navigation |
| 无障碍与儿童可用性 | 未做 TalkBack / 色彩对比 / 大字体 / 家长实测 |
| 真实内容与安全审查 | 未做新的医学、儿童发展学、安全审查；静态内容只能作为产品原型内容 |

### 已知实现风险（优先在 SDK 上检查）

1. **API 12 兼容细节**：`getRawFileContentSync` + `util.TextDecoder.create('utf-8', { ignoreBOM: true }).decodeToString`、`getRawFd` / `AVFileDescriptor`、`@kit.ArkUI` 的 `router`、Preferences 异步 API、`getContext(this)` 类型断言都是按 API 12 系列文档常见写法编写的，未经本机 SDK 声明校验。若编译报错，以 SDK 的 `.d.ts` 为准调整。
2. **ArkUI V1 响应式**：页面使用 `@State` / `@Prop`；组件内的 `@Builder` 直接读取 `this` 状态来刷新计时器与折叠区。需要预览器确认 `@Builder` 参数按值传入（如活动对象）不会阻止局部状态刷新；若出现不刷新，优先把动态区域抽成自定义组件并用 `@Prop`。
3. **路由 API**：`router` 在较新版本可能提示兼容性告警；本项目目标锁定 API 12，暂未迁移到 `Navigation`。
4. **音效（4 个 cue）**：训练页在原生路径可用时播放；如设备拒播或状态机异常，`SoundService` 捕获后返回 `false`，不阻塞训练。设置页四个“试听·…”按钮直接试听所选 cue，并以 toast 提示成功或降级。
   - 并发与状态机尚未运行：`SoundService.playCue` 每次创建新的 `media.AVPlayer`，用 `playToken` 忽略旧播放器的迟到回调，播放完成后 release；切换 cue 或退出时释放当前播放器。API 12 的 `AVPlayerState` / `StateChangeReason` 回调签名、对 `prepared` 后自动播放、`completed` 后释放的真实时序都需 SDK 验证。
   - 新增内容已同步到 54 项 / 8 类，证据标签分布见第 8 节；本工程只展示这些标签，不评价其疗效。若 Flutter 内容再改，需同步 JSON、复跑静态检查并更新本 README 的分布。
5. **数据键兼容**：Preferences 仅使用本工程自己的键；若以后改字段或键名，应增加版本化迁移，不能假定旧原型数据可直接读取。

## 9. 建议的下一步

1. 在装有 DevEco Studio 和 API 12 SDK 的机器上打开 `harmony/`，完成同步与编译；把编译器报错逐项修正，再补充“已编译”证据。
2. 生成 / 补齐 hvigor wrapper，配置调试签名；先构建 HAP，再在 API 12 模拟器或真机安装运行。
3. 按以下清单做真实交互验证：首次打开默认档案 → 首页 3 个约定 → 换一个 → 今天先休息 → 重新安排 → 动作库年龄段 / 8 个内容分类（含横向滑动）/ 运动类别筛选与搜索 → 详情三个折叠区默认收起 → 自己开始 / 和家长一起 → 计时 / 暂停 / 继续 / 上下步骤 / 切换口令 → 做完了心情选择 → 结果页 → 首页记录与继续训练 → 训练中切后台 → 重启后恢复为暂停 → 设置改昵称 / 年龄段 / 目标分钟 / 声音 → 分别试听四个提示音 → 保存静音后开始训练确认真静音 → 清除本机记录 → 再次打开。音效验收还需在真机 / 模拟器听四个本地 WAV，并核对新开始、暂停后继续、换步、完成、提前结束各自只响对应的一声。
4. 检查小屏、大字号、深色环境、横竖屏或平板适配；补齐无障碍标签与可点击区域验证。
5. 为 `Planner`、`KidsFitStore` 补 ArkTS 单元测试（Hypium 等，当前没有添加依赖）；为首页、动作库、训练页补 UI 测试或 DevEco 预览截图。
6. 上线前重新做儿童发展 / 医学内容评审与隐私合规检查；在具有相应权限与资质前，不宣称治疗效果。

## 10. 结论

原生版源码与资源、配置、静态检查脚本均已落地，静态结构检查通过；但**没有编译成功记录、没有安装包、没有运行截图**。在完成第 8 节列出的工具链验证之前，请把本项目当作“可供 DevEco Studio 尝试导入并继续开发的未验证原型工程”，而不是“构建通过 / 可发布”的应用。
