# v0.1.0-alpha.1 — KidsFit 本地优先 P0 预览版

发布日期：2026-12-29
状态：**Pre-release / 测试签名预览包，不是生产发布或医疗产品**

## 本版亮点

- 首个离线优先的 Android P0 闭环：监护人同意 → 儿童档案 → 分龄每日计划 → 练习/记录 → 本地报告与备份。
- 内置 30 个分龄协调性游戏（3–5、6–8、9–12 岁各 10 个），含步骤、渐进/降阶、器材替代、安全与停止条件。
- 家长 PIN、多孩子管理、家庭小约定、户外机会、就诊摘要与本地附件、逐孩删除/家庭清空、撤回同意限制。
- `.kidsfit` 家庭备份导出与恢复：包含记录与附件原文件，恢复前校验并二次确认，失败保留原数据。
- 从旧网络/相机/AI 骨架切换到本地 SQLite 应用；P0 无账号、无云依赖、无摄像头分析。

## 发布产物

GitHub Release 附件中的 Android 包：

- 文件名：`kidsfit-v0.1.0-alpha.1-android-preview-debug-signed.apk`
- 来源：`flutter build apk --release --no-pub`（2026-12-29）
- 大小：`54,610,916 bytes`
- SHA256：`CDA58BA6E7ED17FA6E931860B7D811C5A999F2EEF217022E8048E90B56EF505F`
- 应用版本：`0.1.0+1`；包名：`com.kidsfit.kidsfit`；标签：**路小动**
- SDK：`minSdk 24` / `targetSdk 36`；ABI：`arm64-v8a`、`armeabi-v7a`、`x86_64`
- 清单：不含 `INTERNET` 与相机权限；`allowBackup=false`、`fullBackupContent=false`、`usesCleartextTraffic=false`
- 签名：`CN=Android Debug`（Android Debug 证书），`apksigner verify` 通过，但**不是生产签名**

另附 `SHA256SUMS.txt` 便于校验。Debug 开发包 `app-debug.apk` 仍带 Flutter 调试模板的 `INTERNET` 权限，不随本 Release 提供。

## 验证

- Flutter 3.50.4 / Dart 3.14.4：`flutter analyze --no-pub` → `No issues found!`
- `flutter test --no-pub --timeout 90s` → `+10: All tests passed!`
- `dart format --output=none --set-exit-if-changed lib test` → 28 个文件，0 个需修改
- `flutter build apk --release --no-pub` 与 `flutter build apk --debug --no-pub` 均成功
- Go 旧后端原型：`go test ./...` 与 `go vet ./...` 退出 0；多数包无测试文件

## 尚未验证 / 已知限制

- 没有连接 Android 真机或模拟器：未验证安装、触控流程、文件选择器原生弹窗、无障碍与性能。
- 未验证 iOS、正式 keystore、应用商店上架、云同步；这些功能也不在 P0 范围内。
- 相机姿态评分、AI 动作识别、验光单 OCR、视力测量尚未实现；旧服务端的固定模拟值不构成真实能力。
- 本机 PIN 仅是界面门禁；SQLite、附件与 `.kidsfit` 备份未加密，备份包含可读 JSON 与 Base64 附件。
- 活动内容和护眼文案仍待儿童运动/儿科/眼科/特教专业人员审核；本项目不是医疗器械或治疗方案。

## 安装

1. 从 Release 下载 APK 与 `SHA256SUMS.txt`，核对 SHA256。
2. Android 设备允许从可信来源安装测试应用（不同厂商入口名称不同）；本包未上架应用商店。
3. 首次打开需阅读并同意儿童隐私/监护同意，再建立儿童档案和家长 PIN。
4. 当前包为预览测试用途，请使用合成/体验数据，不要把它作为真实儿童健康档案的唯一副本。

## 许可

Apache-2.0。版权与归属见 [NOTICE](../NOTICE)，第三方依赖见 [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)，完整说明见 [开源说明](OPEN-SOURCE.md)。
