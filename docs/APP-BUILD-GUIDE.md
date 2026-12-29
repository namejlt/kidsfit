# 应用构建指南

适用于 `kidsfit_app/` 的 P0 本地优先客户端（`v0.1.0-alpha.1`）。本指南替换了早期网络/AI 原型的构建说明；当前客户端不依赖旧 Go 后端、ML Kit、摄像头或 `google-services.json`。

## 1. 已验证环境

| 工具 | 本次验证版本 | 说明 |
|---|---|---|
| Flutter | 3.50.4 | 客户端使用 `material_ui` / `cupertino_ui` 1.x |
| Dart | 3.14.4 | `pubspec.yaml` SDK 约束为 `^3.10.0`；仅 3.14.4 实跑验证 |
| JDK | 21（Temurin） | Gradle/Android 构建 |
| Android SDK | Platform 35/36 | 实际 APK：`minSdk 24` / `targetSdk 36` |
| Android NDK | 28.2.13676358 | 原生插件构建 |
| CMake | 3.22.1 | 原生插件构建 |
| Go | 1.27.5 | 仅旧后端原型；`go.mod` 指令为 1.26.3 |

需要在 PATH 中有 `flutter`、`dart`、`adb`；Android 构建还需要 `ANDROID_HOME` 或 `ANDROID_SDK_ROOT` 及已接受的 SDK 许可。iOS 构建本次**未验证**，Windows 不能构建 iOS。

## 2. 获取代码与依赖

```powershell
git clone https://github.com/namejlt/kidsfit.git
cd kidsfit\kidsfit_app
flutter pub get
```

仅构建旧 Go 后端时另需安装 Go 及对应依赖；它不是 Flutter 客户端的构建前置。

## 3. 检查、测试与构建

```powershell
flutter analyze --no-pub
flutter test --no-pub --timeout 90s
dart format --output=none --set-exit-if-changed lib test
flutter build apk --debug --no-pub
flutter build apk --release --no-pub
```

验证输出（2026-12-29）：

- `flutter analyze --no-pub`：`No issues found!`，退出码 0。
- `flutter test --no-pub --timeout 90s`：`+10: All tests passed!`。
- `dart format --output=none --set-exit-if-changed lib test`：28 个文件，0 个需要修改。
- APK 位于 `build/app/outputs/flutter-apk/`。

### Windows 注意事项

- **Gradle daemon UDP 绑定冲突**：本机偶尔出现 `Unable to start the Gradle daemon` / UDP 端口绑定错误。可先在本 PowerShell 会话设置：

  ```powershell
  $env:GRADLE_OPTS = '-Dorg.gradle.daemon=false'
  ```

  然后重试；这不是 DSH 沙箱或应用代码错误。
- **测试数据库**：`pubspec.yaml` 的 `hooks` 将 `sqlite3` 指向系统库；Windows 使用 `winsqlite3.dll`，避免测试构建时下载二进制。Android/iOS 则通过 `sqflite` 使用平台数据库。不要把测试用的 `sqflite_common_ffi` 当作移动端运行时数据库。
- **Kotlin 增量缓存**：`android/gradle.properties` 已有 `kotlin.incremental=false`，用于绕过本机 release 插件增量缓存关闭失败；会让原生插件编译更慢，不是通用性能优化。
- 不要把个人路径、keystore、`key.properties`、`local.properties`、日志或真实儿童数据提交到 git。

## 4. 两种 APK 的区别

| 构建 | 大小（本次实测） | 签名 | 权限与用途 |
|---|---:|---|---|
| `app-release.apk` | 54,610,916 bytes | `CN=Android Debug` | 清单无 `INTERNET`/相机权限；用于本地预览验证，不能当作生产签名包 |
| `app-debug.apk` | 192,984,521 bytes | Android Debug | Flutter 调试模板带 `INTERNET` 权限，仅用于开发调试 |

本次 release 预览包 SHA256：

```text
CDA58BA6E7ED17FA6E931860B7D811C5A999F2EEF217022E8048E90B56EF505F
```

应用元数据：包名 `com.kidsfit.kidsfit`，版本 `0.1.0+1`，标签“路小动”，ABI 为 `arm64-v8a` / `armeabi-v7a` / `x86_64`。清单包含 `allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false`。

> 当前 `android/app/build.gradle.kts` 的 release 构建使用 `signingConfig = signingConfigs.getByName("debug")`。在正式分发前必须替换为自己控制的私有 keystore；不要把密钥密码写进仓库。

## 5. 安装到设备

```powershell
adb devices -l
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

也可以把 APK 拷贝到设备手动安装。若设备提示“未知来源”或签名冲突，请确认来源可信、先卸载同包名的旧测试包。安装后首次打开需由监护人阅读并同意儿童隐私/监护同意，再设置 4 位家长 PIN。

本次环境没有连接设备或模拟器，因此安装、触控、文件选择器原生弹窗与无障碍流程**尚未实测**。

## 6. 正式签名与分发

1. 生成自己的 keystore，并保存在仓库之外；不要提交 `*.jks` / `*.keystore` 或 `android/key.properties`。
2. 按 [Flutter 官方 Android 签名文档](https://docs.flutter.dev/deployment/android#signing-the-app) 修改 `android/app/build.gradle.kts` 的 release 签名配置，确认 `flutter build apk --release` 或 `flutter build appbundle --release` 使用正式签名。
3. 使用 `apksigner verify --print-certs` 核对证书不再是 `Android Debug`。
4. 确认正式包中的权限、版本号、第三方许可清单与发布说明；把 `LICENSE`、`NOTICE`、`THIRD_PARTY_NOTICES.md` 随分发提供，或在应用内提供完整许可页。
5. 上架前完成真机安装/交互/无障碍、儿童内容专业审核与隐私评估；当前项目没有上架任何应用商店。

## 7. 旧 Go 后端（原型，不是客户端依赖）

```powershell
cd ..\kidsfit-backend
go test ./...
go vet ./...
go build ./...
```

本机 `go test ./...`、`go vet ./...` 退出 0；多数包没有测试文件，且客户端不调用此服务，因此这不代表完整后端或端到端验证。`internal/infrastructure/ai` 与 `ocr` 中部分实现是固定模拟值，不得作为真实 AI/医疗能力对外。部署与历史环境线索见[旧后端构建指南](SERVER-BUILD-GUIDE.md)，不要把其中的示例密码和密钥用于真实环境。

## 8. 产物与许可

- 预览发布说明：[RELEASE-NOTES-v0.1.0-alpha.1.md](RELEASE-NOTES-v0.1.0-alpha.1.md)
- 开源与第三方依赖：[OPEN-SOURCE.md](OPEN-SOURCE.md)、[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)
- 根许可：[LICENSE](../LICENSE)、归属声明 [NOTICE](../NOTICE)

如构建或发布流程有变更，请同步更新本指南和发布说明中的版本、大小、SHA256 与验证边界。
