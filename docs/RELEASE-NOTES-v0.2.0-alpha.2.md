# KidsFit 小勇士 v0.2.0-alpha.2

发布日期：2027-01-01

本版不改变 Android 功能与 APK，补齐原生 OpenHarmony 工程的可复现编译、实际 HAP 产物和发布证据。用户此前要求“精简界面、儿童友好音效、更多分类与动作、Android 与鸿蒙版本、测试并开源发布”；`alpha.1` 已完成应用功能与 Android 预览包，本版把鸿蒙工程从“只有源码和静态扫描”推进到“真实编译并产出未签名 HAP”，但**不把未签名包描述成可安装成品**。

## 本版交付

| 产物 | 路径 | 状态 |
|---|---|---|
| Android release 预览 APK | `dist/KidsFit-v0.2.0-alpha.2-android.apk` | 与 `alpha.1` 的 APK 字节相同；Debug 证书；未真机验收 |
| OpenHarmony release 未签名 HAP | `dist/KidsFit-v0.2.0-alpha.2-openharmony-unsigned.hap` | 公开工具链真实编译打包；未签名、未安装、未设备运行 |
| 校验和 | `dist/SHA256SUMS.txt` | 包含旧 APK、新 APK 与 HAP 的 SHA-256 |

### 1. 让原生工程在公开工具链真正可编译

- `harmony/build-profile.json5` 的 product 切为 `runtimeOS: "OpenHarmony"`、数字 `compileSdkVersion: 12` 与 `compatibleSdkVersion: 12`。这是公开 OpenHarmony SDK 的配置方式，不等同于 HarmonyOS NEXT 商业 SDK 或 HMS 验证。
- `harmony/entry/src/main/module.json5` 的 `deviceTypes` 从不受公开 SDK syscap 组合支持的 `phone` 改为 `default`，保留 `tablet`。
- 修复唯一实际 ArkTS 编译失败：`harmony/entry/src/main/ets/service/KidsFitStore.ets` 中受限 `throw`，改为 `throw error as Error;`。
- 同步应用版本元数据为 `versionName=0.2.0`、`versionCode=2000000`，并更新静态检查对 OpenHarmony 配置的校验。

### 2. 构建结果

环境：Windows、Node.js 26.x、OpenJDK 21、公开 OpenHarmony SDK `5.0.0.71`（API 12，组件含 ets/js/native/previewer/toolchains）与 hvigor `5.16.2`。构建时设置 `OHOS_BASE_SDK_HOME` 与 `NODE_HOME`，并清除可能覆盖解析的 `DEVECO_SDK_HOME`，无需提交本机 SDK 或凭据。

```powershell
hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default -p buildMode=release --no-daemon
```

实际结果：

- `CompileArkTS`、`PackageHap`、`:entry:assembleHap` 均完成，`BUILD SUCCESSFUL in 8 s 99 ms`，退出码 0。
- 产物 `entry-default-unsigned.hap`：`782,868 bytes`，复制到 `dist/KidsFit-v0.2.0-alpha.2-openharmony-unsigned.hap`。
- SHA-256：`17F981C0ED561EBC2FD64BCBF237F8BACF6C273A692AD05BEBFA9F2464E8A548`。
- 15 个 ZIP 条目，CRC 检查通过，无 source map；`ets/modules.abc` 为 306,804 bytes。
- `module.json`：`module.name=entry`、`bundleName=com.kidsfit.harmony`、`versionName=0.2.0`、`versionCode=2000000`、`minAPIVersion=12`、`targetAPIVersion=12`、`deviceTypes=[default, tablet]`。
- 内嵌 `resources/rawfile/activities.json`（155,127 bytes）与 Flutter 源文件逐字节一致；4 个 WAV 与 Android `res/raw` 源文件逐字节一致。
- 构建警告包括：未配置签名；release 未启用混淆；OpenJDK CPU 统计解析提示。未把警告隐去或假称为生产优化完成。

### 3. 校验证据与边界

- `node tools/static-check.mjs`：`43 pass / 1 warning / 0 error`；warning 仍是同步内容未经再次医学/儿童发展学评审。静态扫描不替代编译器，本版另有真实编译结果。
- `hap-sign-tool.jar verify-app` 对该 HAP 返回 `verify-app failed`、退出码 1；ZIP 内也没有签名文件，`signingConfigs` 为空。**该 HAP 是未签名构建产物，不能当作已配置有效签名的安装包。**
- `hdc list targets` 输出 `[Empty]`；未执行安装、启动、触控、Preferences 恢复或 AVPlayer 播放。编译打包成功只证明 SDK 能接受并打包当前 ArkTS/资源，不证明运行时 UI、持久化、音效或无障碍正确。
- 未使用 DevEco Studio 或官方 HarmonyOS NEXT/HMS SDK；公开 OpenHarmony 工具链的通过结果不应外推为后者也通过。
- Android APK 与 `alpha.1` 字节相同：`54,911,912 bytes`，SHA-256 `EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A`，仍是 Debug 证书，18 项 Flutter 测试与 `flutter analyze` 结果沿用上一版。

## 升级与安装提示

- Android：`alpha.2` 的 APK 内容与 `alpha.1` 相同；已经装过预览包的用户不必仅为版本号重装。
- OpenHarmony：按 `harmony/README.md` 配置你自己的签名后构建/安装；仓库不包含密钥、签名证书或可分发 profile。设备兼容性、API 行为与运行时验收仍待验证。
- 数据与儿童安全边界不变：无账号/云同步，本地数据未加密，PIN 只是界面门禁；活动为项目负责人确认，不冒充具名专业团队或临床逐项签核。

## 已知限制

1. OpenHarmony HAP 未签名、未在模拟器/真机运行；使用公开 OpenHarmony SDK，未验证官方 HarmonyOS NEXT/HMS。
2. Android 无真机、无障碍或原生文件选择器验收；Debug 证书不是生产签名。
3. UI 布局溢出、生命周期计时器、后台恢复、Preferences/AVPlayer 状态机和设备横向滚动等仍需运行时测试。
4. 活动内容和证据边界仍需独立儿童运动/儿科/眼科/特教专业人员审核；本项目不治疗或诊断任何疾病，也不保证近视防控或运动表现效果。
