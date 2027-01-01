# 应用构建指南

适用于 `kidsfit_app/` 的离线优先 Flutter 客户端（`v0.2.0-alpha.2`）。Android 是已构建验证的主力版本；`harmony/` 是独立的 OpenHarmony 原生 ArkTS/ArkUI 工程，已用公开工具链实际编译为未签名 HAP，构建步骤见[鸿蒙原生版说明](../harmony/README.md)。

## 1. 已验证环境

| 工具 | 本次使用版本 | 说明 |
|---|---|---|
| Flutter | 3.50.4 | 客户端使用 `material_ui` / `cupertino_ui` 1.x |
| Dart | 3.14.4 | `pubspec.yaml` SDK 约束为 `^3.10.0`；仅 3.14.4 实跑验证 |
| JDK | 21 | Gradle/Android 构建；本机默认 `JAVA_HOME` 为 JDK 8 时 Gradle 9 会报 `Unrecognized option: --enable-native-access=ALL-UNNAMED`，需切换到 JDK 21 |
| Android SDK | Platform 35/36、Build-Tools 36.0.0 | 实际 APK：`minSdk 24` / `targetSdk 36` |
| Android NDK | 28.2.13676358 | 原生插件构建 |
| CMake | 3.22.1 | 原生插件构建 |
| Node.js | 26.x | 用于鸿蒙静态自检、hvigor 与内容/提示音生成脚本，不是 Android 运行时依赖 |
| OpenHarmony SDK | 5.0.0.71（API 12） | 公开 OpenHarmony SDK，含 ets/js/native/previewer/toolchains；用于原生 HAP 构建 |
| hvigor | 5.16.2 | `@ohos/hvigor` 与 `@ohos/hvigor-ohos-plugin`；命令行构建器未提交到仓库 |
| Go | 1.27.5 | 仅旧后端原型；`go.mod` 指令为 1.26.3 |

需要在 PATH 中有 `flutter`、`dart`、`adb`；Android 构建还需要 `ANDROID_HOME` 或 `ANDROID_SDK_ROOT`、JDK 21 及已接受的 SDK 许可。iOS 构建本次**未验证**，Windows 不能构建 iOS。OpenHarmony 使用公开 API 12 SDK 与 hvigor 命令行构建；没有使用 DevEco Studio、官方 HarmonyOS NEXT 商业 SDK 或 HMS，也没有生成签名材料。公开工具链附带的 hdc 没有发现设备。

## 2. 获取代码与依赖

```powershell
git clone https://github.com/namejlt/kidsfit.git
cd kidsfit\kidsfit_app
flutter pub get
```

仅构建旧 Go 后端时另需安装 Go 及对应依赖；它不是 Flutter 客户端的构建前置。鸿蒙工程在仓库根的 `harmony/`，不需要先构建 Flutter 才能导入 DevEco Studio。

## 3. 检查、测试与构建

```powershell
flutter analyze --no-pub
flutter test --no-pub --reporter compact
dart format --output=none --set-exit-if-changed lib test
flutter build apk --release
```

验证输出（2027-01-01）：

- `flutter analyze --no-pub`：`No issues found!`，退出码 0。
- `flutter test --no-pub --reporter expanded`：`+18: All tests passed!`。
- `dart format --output=none --set-exit-if-changed lib test`：退出码 0。
- APK 位于 `build/app/outputs/flutter-apk/app-release.apk`。

测试包含：原有 SQLite 核心/家庭流和 Smoke 测试 10 项；新增动作库内容与证据边界 5 项、折叠详情 1 项、音效与训练流程 2 项。Windows 测试会使用真实异步 I/O，Widget 测试的准备与收尾需放进 `tester.runAsync`，请参考现有测试。

### Windows 注意事项

- **Java 版本**：本次 `JAVA_HOME` 需指向 `D:\sys\jdk21`；JDK 8 不能运行当前 Gradle 9。
- **Android SDK 路径**：本次 SDK 位于 `D:\tools\kidsfit-sdk\android-sdk`，`flutter doctor` 默认找不到，构建命令前需设置 `ANDROID_HOME` 和 `ANDROID_SDK_ROOT`。
- **Gradle daemon UDP 绑定冲突**：偶尔出现 `Unable to start the Gradle daemon` / UDP 端口绑定错误。可先在当前 PowerShell 会话设置：

  ```powershell
  $env:GRADLE_OPTS = '-Dorg.gradle.daemon=false'
  ```

  然后重试；这不是应用代码错误。
- **测试数据库**：`pubspec.yaml` 的 `hooks` 将 `sqlite3` 指向系统库；Windows 使用 `winsqlite3.dll`，避免测试构建时下载二进制。Android/iOS 则通过 `sqflite` 使用平台数据库。不要把测试用的 `sqflite_common_ffi` 当作移动端运行时数据库。
- **Kotlin 增量缓存**：`android/gradle.properties` 已有 `kotlin.incremental=false`，用于绕过本机 release 插件增量缓存关闭失败；会让原生插件编译更慢，不是通用性能优化。
- 不要把个人路径、keystore、`key.properties`、`local.properties`、日志或真实儿童数据提交到 git。

## 4. 产物、权限与签名

本次 release APK 元数据：

| 项目 | 实测值 |
|---|---|
| 包名 / 应用名 | `com.kidsfit.kidsfit` / **路小动** |
| 版本 | `versionName=0.2.0`、`versionCode=2`（`pubspec` `0.2.0+2`） |
| 大小 | `54,911,912 bytes` |
| SHA256 | `EC9695B06E2D74565763516E9F6C50F0282E4151A45C30A9CBE9DE6FDDC4B34A` |
| SDK / ABI | `minSdk 24`、`targetSdk 36`；`arm64-v8a`、`armeabi-v7a`、`x86_64` |
| 权限与备份 | 无 `INTERNET`、无相机权限；`allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false` |
| 内置音频 | `res/raw/kidsfit_start.wav`、`kidsfit_step.wav`、`kidsfit_finish.wav`、`kidsfit_stop.wav`（编译后资源名在 APK 中可能缩写，已用 `aapt2 dump resources` 核对映射） |
| 签名 | `apksigner verify` 通过 v2；证书是 `CN=Android Debug`，**不是生产签名** |

发布预览副本、清单与 SHA-256 见仓库 `dist/KidsFit-v0.2.0-alpha.2-android.apk`、`dist/KidsFit-v0.2.0-alpha.2-openharmony-unsigned.hap` 与 `dist/SHA256SUMS.txt`。`alpha.2` 的 Android APK 与 `alpha.1` 字节相同。APK 内嵌 `assets/flutter_assets/assets/content/activities.json` 与源文件（以及同步后的 OpenHarmony rawfile）SHA-256 均为 `504C8D8D08C63EDEFAFB3A3CC5453BF4F6332B8DED2C8DD6EBE5C58BB1FB9C68`。

Release 预览包以 `flutter build apk --release` 生成；`android/app/build.gradle.kts` 当前仍使用 `signingConfig = signingConfigs.getByName("debug")`。在正式分发前必须替换为自己控制的私有 keystore；不要把密钥密码写进仓库。Debug 构建带 Flutter 调试模板的 `INTERNET` 权限，只用于开发，不随 Release 提供。

## 5. 安装到设备

```powershell
adb devices -l
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

也可以把 APK 拷贝到设备手动安装。若设备提示“未知来源”或签名冲突，请确认来源可信、先卸载同包名的旧测试包。安装后首次打开需由监护人阅读并同意儿童隐私/监护同意，再设置 4 位家长 PIN。

本次环境没有连接 Android 设备或模拟器，因此安装、触控、原生文件选择器弹窗、音效实际出声与无障碍流程**尚未实测**。自动化测试只证明 Dart 侧流程和失败降级，不替代真机音频播放验证。

## 6. 鸿蒙原生版

工程位于 `harmony/`。离线静态自检：

```powershell
cd harmony
node tools/static-check.mjs
```

本版静态检查为 `43 pass / 1 warning / 0 error`，唯一 warning 为内容未重新做医学/儿童发展学评审。它不替代编译；本版另在公开 **OpenHarmony SDK 5.0.0.71（API 12）+ hvigor 5.16.2** 上实际执行 release 构建：

```powershell
# SDK 根目录为 12/ 的父目录；hvigorw.bat 来自可运行的本机命令行分发
$env:OHOS_BASE_SDK_HOME = 'C:\path\to\ohos-sdk'
$env:NODE_HOME = 'C:\path\to\node'
Remove-Item Env:DEVECO_SDK_HOME -ErrorAction SilentlyContinue
Set-Location harmony
hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default -p buildMode=release --no-daemon
```

实际结果：`CompileArkTS`、`PackageHap`、`BUILD SUCCESSFUL`，退出码 0；产物 `782,868 bytes`，SHA-256 `17F981C0ED561EBC2FD64BCBF237F8BACF6C273A692AD05BEBFA9F2464E8A548`，即 `dist/KidsFit-v0.2.0-alpha.2-openharmony-unsigned.hap`。ZIP 15 个条目、CRC 通过、无 source map；`bundleName=com.kidsfit.harmony`、`versionName=0.2.0`、`versionCode=2000000`、API 12、`deviceTypes=[default, tablet]`；内嵌活动 JSON 和四个 WAV 与源文件逐字节一致。

**该 HAP 未签名**：`signingConfigs` 为空，`hap-sign-tool verify-app` 退出码 1；`hdc list targets` 实际输出 `[Empty]`（没有连接设备）。未安装、未在设备或模拟器运行；未使用 DevEco Studio 或官方 HarmonyOS NEXT/HMS SDK。配置改动、风险与设备验收清单见 [harmony/README.md](../harmony/README.md)。不能把“编译打包通过”表述为“已签名可安装”或“运行时验证通过”。

## 7. 正式签名与分发

1. 生成自己的 keystore，并保存在仓库之外；不要提交 `*.jks` / `*.keystore` 或 `android/key.properties`。
2. 按 [Flutter 官方 Android 签名文档](https://docs.flutter.dev/deployment/android#signing-the-app) 修改 `android/app/build.gradle.kts` 的 release 签名配置，确认 `flutter build apk --release` 或 `flutter build appbundle --release` 使用正式签名。
3. 使用 `apksigner verify --print-certs` 核对证书不再是 `Android Debug`。
4. 确认正式包中的权限、版本号、第三方许可清单与发布说明；把 `LICENSE`、`NOTICE`、`THIRD_PARTY_NOTICES.md` 随分发提供，或在应用内提供完整许可页。
5. OpenHarmony 工程已通过公开 SDK 的 release 编译打包，但产物未签名；需用自己的证书与 profile 完成签名，并在目标官方工具链与设备上测试后，才可作为安装包分发。
6. 上架前完成真机安装/交互/无障碍、儿童内容专业审核与隐私评估；当前项目没有上架任何应用商店。

## 8. 内容与提示音生成脚本

仓库根 `tools/` 保存本次扩充候选：`generate_kidsfit_sounds.py` 合成四段原创 WAV；`_expand_kidsfit_activities.py` 记录新 24 个动作的来源与字段。运行前请先备份/审阅差异，脚本不是日常构建依赖。Flutter 与鸿蒙的活动 JSON 应保持一致；如果更新内容，复制到 `harmony/entry/src/main/resources/rawfile/activities.json` 并重新运行鸿蒙静态检查。活动仍需专业人员独立审核，负责人状态 `owner_approved` 不代表临床审核。

## 9. 旧 Go 后端（原型，不是客户端依赖）

```powershell
cd ..\kidsfit-backend
go test ./...
go vet ./...
go build ./...
```

历史验证中 `go test ./...`、`go vet ./...` 退出 0；多数包没有测试文件，且客户端不调用此服务，因此这不代表完整后端或端到端验证。`internal/infrastructure/ai` 与 `ocr` 中部分实现是固定模拟值，不得作为真实 AI/医疗能力对外。部署与历史环境线索见[旧后端构建指南](SERVER-BUILD-GUIDE.md)，不要把其中的示例密码和密钥用于真实环境。

## 10. 产物与许可

- 当前发布说明：[RELEASE-NOTES-v0.2.0-alpha.2.md](RELEASE-NOTES-v0.2.0-alpha.2.md)
- 上一版基线：[RELEASE-NOTES-v0.2.0-alpha.1.md](RELEASE-NOTES-v0.2.0-alpha.1.md)
- 鸿蒙说明：[harmony/README.md](../harmony/README.md)
- 开源与第三方依赖：[OPEN-SOURCE.md](OPEN-SOURCE.md)、[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)
- 根许可：[LICENSE](../LICENSE)、归属声明 [NOTICE](../NOTICE)

如构建或发布流程有变更，请同步更新本指南和发布说明中的版本、大小、SHA256 与验证边界。
