# 路小动 KidsFit · OpenHarmony 原生版

基于 **ArkTS / ArkUI / Stage 模型** 的独立原生工程，源码位于仓库 `harmony/`。它复用 KidsFit 的内容目录、绿色 / 奶油 / 橙色视觉与儿童友好交互，不依赖 Flutter 运行时。

## 1. 当前状态

截至 2027-01-01，本工程已在 Windows 上用**公开 OpenHarmony 工具链实际编译并打包**：

- 工具链：OpenHarmony SDK `5.0.0.71`（API 12，含 ets、js、native、previewer、toolchains）与 hvigor `5.16.2`。
- 构建：`assembleHap --mode module -p product=default -p module=entry@default -p buildMode=release --no-daemon` 成功，退出码 0；`CompileArkTS`、`PackageHap`、`BUILD SUCCESSFUL` 均有实际输出。
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`，`782,868 bytes`；发布副本为仓库 `dist/KidsFit-v0.2.0-alpha.2-openharmony-unsigned.hap`。
- SHA-256：`17F981C0ED561EBC2FD64BCBF237F8BACF6C273A692AD05BEBFA9F2464E8A548`。
- 元数据：`bundleName=com.kidsfit.harmony`、`versionName=0.2.0`、`versionCode=2000000`、`minAPIVersion=12`、`targetAPIVersion=12`、`deviceTypes=[default, tablet]`。
- 离线静态检查：`43 pass / 1 warning / 0 error`。

> **边界：已编译打包，未签名、未安装、未运行。** HAP 不含签名文件，`signingConfigs` 为空；`hap-sign-tool verify-app` 返回失败（退出码 1），`hdc list targets` 为空。未使用 DevEco Studio、官方 HarmonyOS NEXT 商业 SDK 或 HMS 服务；公开 OpenHarmony SDK 的编译结果不能外推为这些商业工具链或服务通过。未做设备 / 模拟器、ArkUI 布局、Preferences、AVPlayer、无障碍或真实家庭测试。

## 2. 功能范围

| 能力 | 原生实现 |
| --- | --- |
| 首页 | 问候语、当前年龄段、目标卡、今日分钟与进度、3 个今日约定、继续训练卡、加载与错误重试 |
| 分龄计划 | 按年龄从 54 个活动确定性选 3 项；支持换一个、今天先休息、重新安排；完成结果保留至当天 |
| 动作库 | 年龄、运动类别、8 个内容分类与搜索叠加；内容分类使用独立单行横向滚动 chips；含无结果与清空筛选 |
| 折叠详情 | 入场页默认精简，安全须知、步骤、证据边界分别折叠且初始收起；保留难度与口令模式选择 |
| 训练闭环 | 计时、步骤进度、暂停 / 继续、上一步 / 下一步、口令切换、提前结束、心情选择与结果；页面隐藏或系统返回时暂停并保存 |
| 音效 | 四个本地提示音：开始 → start；暂停后继续 / 切换步骤 → step；完成 → finish；提前结束 → stop。AVPlayer 播放失败静默降级，不阻断训练 |
| 设置与本地数据 | 昵称、年龄段、目标分钟、声音开关、四音试听、清除记录；Preferences 保存设置、最多 120 条记录、进行中训练与今日替换；设置和结果页说明数据仅存本机 |
| 隐私边界 | manifest 不声明 `requestPermissions`；无网络 / 统计 / 广告 / 云同步代码，无账号、位置、相机、麦克风或传感器数据 |

**有意保留的差别**：原生版是单儿童、单机、无首次监护同意引导；默认昵称“小勇士”、6–8 岁、目标 15 分钟、声音开启。不含 Flutter 版的家长 PIN、多孩子、报告、备份 / 恢复、就诊或户外日志。图标采用本地 emoji 徽章与脚本绘制的原创 PNG。

## 3. 工程结构

```text
harmony/
├─ AppScope/app.json5                    # bundleName=com.kidsfit.harmony，0.2.0 / 2000000
├─ build-profile.json5                   # OpenHarmony，compileSdkVersion=12，compatibleSdkVersion=12
├─ entry/
│  ├─ build-profile.json5
│  └─ src/main/
│     ├─ module.json5                    # entry / EntryAbility，deviceTypes=[default, tablet]，零权限
│     ├─ ets/
│     │  ├─ entryability/EntryAbility.ets
│     │  ├─ pages/                       # Index、ActivityDetail、Training、Settings
│     │  ├─ components/                  # 首页、动作库、计划卡、继续卡、徽章、折叠标题、心情
│     │  ├─ model/Models.ets
│     │  ├─ common/                      # Theme、DateUtils
│     │  └─ service/                     # KidsFitStore、Planner、SoundService
│     └─ resources/
│        ├─ base/                        # 字符串、颜色、图标与 main_pages.json
│        └─ rawfile/                     # activities.json + 4 个原创 WAV
├─ tools/static-check.mjs                # 离线静态检查
└─ tools/generate_icons.ps1
```

主题：主绿 `#147C67`、奶油背景 `#FFF9EF`、强调橙 `#FF8A45`、正文 `#24352F`、薄荷 `#DFF5EA`、蜜桃 `#FFEADB`、白卡 `#FFFFFF`、描边 `#F0E8D9`。四个页面均列在 `main_pages.json`，训练用计时器在离开页面时暂停保存。

## 4. 实测构建方法

### 前置

- Windows PowerShell 与 Node.js（本次 26.x）、OpenJDK 21。
- 从公开渠道取得 OpenHarmony API 12 SDK，将组件解压到同一目录：`<sdk-root>/12/{ets,js,native,previewer,toolchains}`，每个组件带 `oh-uni-package.json`。本次组件版本 `5.0.0.71`。
- 可运行 `.bat` 的 hvigor 命令行分发（本次 `@ohos/hvigor 5.16.2` 与 `@ohos/hvigor-ohos-plugin 5.16.2`）。仓库不提交 SDK、hvigor、`oh_modules/`、`.hvigor/`、本机 `hvigorw` wrapper 或签名材料。
- 不需要第三方运行时 ohpm/npm 依赖；本次没有运行 `ohpm install`。

### 命令

```powershell
# 设为 SDK 根目录（12/ 的上一级）；按你的解压位置修改
$env:OHOS_BASE_SDK_HOME = 'C:\path\to\ohos-sdk'
$env:NODE_HOME = 'C:\path\to\node'
# 若当前会话设置了指向 HarmonyOS 商业 SDK 的变量，先清除，避免覆盖解析
Remove-Item Env:DEVECO_SDK_HOME -ErrorAction SilentlyContinue

Set-Location harmony
hvigorw.bat assembleHap --mode module `
  -p product=default -p module=entry@default -p buildMode=release --no-daemon
```

本次输出 `BUILD SUCCESSFUL in 8 s 99 ms`，产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。警告包括未配置签名、release 未启用混淆和 OpenJDK CPU 统计提示。debug 模式也实际构建通过，但包内含 `ets/sourceMaps.map`；发布预览改用不含 source map 的 release 产物。因为未签名，所以两个模式都不是可安装的签名成品。

### 为什么切到 OpenHarmony 配置

- `build-profile.json5`：`runtimeOS=OpenHarmony`，并显式设置数字 `compileSdkVersion=12` 与 `compatibleSdkVersion=12`。公开 OpenHarmony 工具链读取 `oh-uni-package.json`，面向 HarmonyOS 商业 SDK 的字符串版本 / 私有布局无法直接用该分发解析。
- `module.json5`：公开 SDK 的 syscap 交集不接受原 `phone` 值，因此改用 OpenHarmony 默认设备类型 `default` 并保留 `tablet`。这是编译配置适配，未在手机、平板或模拟器验证界面。
- `KidsFitStore.ets`：修复实际报错 `"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)`，写成 `throw error as Error;`。
- `AppScope/app.json5`：版本同步为 `0.2.0` / `2000000`，静态检查同步校验 OpenHarmony 数字版本与 `default` 类型。

## 5. 已校验与未校验

### 已执行

- hvigor release 构建成功，`CompileArkTS` 与 `PackageHap` 均完成。
- HAP ZIP：15 个条目，CRC 检查无坏项，无 source map；`ets/modules.abc` 306,804 bytes。
- `module.json`：`entry`、`com.kidsfit.harmony`、`0.2.0` / `2000000`、API 12、`default`/`tablet`。
- `resources/rawfile/activities.json`（155,127 bytes）与 `kidsfit_app/assets/content/activities.json` 逐字节一致；四个 WAV 与 Android `res/raw` 源文件逐字节一致。
- `node tools/static-check.mjs`：`43 pass / 1 warning / 0 error`，退出码 0。内容包括工程结构、JSON/JSON5-as-JSON、资源引用、导入/括号文本扫描、PNG/WAV 参数与哈希、内容数量与字段、证据标签分布、功能接线文本抽检。唯一 warning 是同步内容本次未重新做医学/儿童发展学评审。
- `hap-sign-tool.jar verify-app` 对该 HAP 退出 1，确认不能把它当作已签名包；ZIP 中也无签名文件。

### 尚未验证

- 签名、HAP 安装、启动、ArkUI 实际渲染、横竖屏/小屏/大字号、触控与横向滚动。
- 计时器、前后台、系统返回、`onPageHide`/`onPageShow`、进程重启后的暂停恢复。
- Preferences 的真实 API 行为、升级兼容与清除；当前只验证编译，未运行 ArkTS 单元或 UI 测试。
- AVPlayer 四音播放、状态机、旧回调 token 防竞态、真实听感与静音；失败静默降级仅基于源码设计。
- router/Navigation、无障碍、儿童与家长真实可用性。
- DevEco Studio 导入、官方 HarmonyOS NEXT SDK / HMS 兼容性。本版没有这些实测证据。

## 6. 数据、内容与儿童边界

- Preferences 键 `kidsfit_preferences` 保存昵称、年龄段、目标分钟、声音开关；最多 120 条训练记录；一条进行中的训练快照；今日替换活动 id。不存账号、位置、联系人、相机、麦克风、传感器或健康平台数据。
- 默认档案：昵称“小勇士”、6–8 岁、目标 15 分钟、声音开。年龄段目标：3–5 岁 10 分钟、6–8 岁 15 分钟、9–12 岁 20 分钟。
- 清除记录需确认，删除本机键并重置；不可恢复。存储未加密；应用沙箱之外没有云备份。
- 内容从 Flutter 版同步，当前 54 个活动、8 个内容分类，3–5/6–8/9–12 各 18 个。`reviewStatus=owner_approved`、每项 `status=owner_approved`、`reviewer=项目负责人（用户确认，非临床审查）`、`reviewDate=2027-01-01` 是内容侧状态，不代表新的专业团队或临床签核。
- `activities.json` SHA-256：`504C8D8D08C63EDEFAFB3A3CC5453BF4F6332B8DED2C8DD6EBE5C58BB1FB9C68`。证据标签分布：综述支持（存在异质性与局限）23、经验性设计（直接证据不足）13、指南/教学标准间接支持（非单项疗效验证）10、有限证据/研究阶段 6、专业指南支持（非单项疗效验证）2。
- 四段原创合成 WAV 与 Flutter `res/raw` 相同，是开始/继续/完成/结束提示音，不是治疗或效果音。来源与生成脚本位于 Flutter 侧 `tools/generate_kidsfit_sounds.py`。

## 7. 发布前仍需完成

1. 在仓库外安全保存密钥、证书与发布 profile，为 HAP 配置有效签名；不要提交密钥或密码。
2. 在目标设备支持的 OpenHarmony / HarmonyOS 环境安装并做完整冒烟：首次启动 → 3 约定 → 换一个/休息/重排 → 筛选与搜索 → 三折叠区 → 开始 → 暂停/继续/换步/口令 → 结束 → 心情结果 → 首页恢复 → 切后台与进程重启 → 设置与四音 → 清除记录。
3. 用 DevEco Studio 与目标官方工具链复核兼容性；补充 ArkTS 单元/UI 测试、无障碍与大字体检查。
4. 上线前完成独立儿童运动/儿科/眼科/特教内容审核与隐私评估。不得把未签名预览 HAP 或当前编译结果宣传为已上架、已真机认证或临床验证的产品。
