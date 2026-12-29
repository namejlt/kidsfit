# 第三方依赖许可声明

清点日期：2026-12-29。适用范围：本仓库源码与 `v0.1.0-alpha.1` 预览包。

本项目不把第三方源码复制进 `lib/` 或 `kidsfit-backend/` 之外的目录；依赖由 `kidsfit_app/pubspec.lock` 与 `kidsfit-backend/go.sum` 锁定。下表列出**直接依赖**及其在本仓库中的用途；传递依赖保留在上游包中，其许可证全文随对应包分发。许可证名称根据包内 `LICENSE` 文件核对，本表是工程清点，不替代针对具体分发方式的法律意见。

## Flutter / Dart 客户端

| 依赖 | 锁定版本 | 许可证 | 用途 |
|---|---:|---|---|
| Flutter SDK / Dart SDK | 3.50.4 / 3.14.4 | BSD-3-Clause | 应用框架与工具链 |
| `flutter_localizations` | SDK | BSD-3-Clause（Flutter SDK） | 中文本地化 |
| `material_ui` | 1.14.0 | BSD-3-Clause | Material 风格界面组件 |
| `cupertino_ui` | 1.1.8 | BSD-3-Clause | iOS 风格界面组件 |
| `sqflite` | 2.4.8 | BSD-2-Clause | Android/iOS 本地 SQLite |
| `path_provider` | 2.1.7 | BSD-3-Clause | 平台目录定位 |
| `path` | 1.9.1 | BSD-3-Clause | 本地路径处理 |
| `crypto` | 3.0.8 | BSD-3-Clause | 家长 PIN 的 HMAC-SHA256 校验 |
| `file_picker` | 13.6.3 | MIT | 附件选择与备份文件导入/导出 |
| `archive` | 4.8.3 | MIT | `.kidsfit` ZIP 容器读取与写入 |
| `intl` | 0.20.3 | BSD-3-Clause | 日期与本地化格式 |
| Material Icons | 随 Flutter | Apache-2.0 | Material 图标字体 |
| SQLite | 平台库/系统库 | Public Domain | 嵌入式关系数据库 |

仅开发与测试使用：

| 依赖 | 锁定版本 | 许可证 | 用途 |
|---|---:|---|---|
| `flutter_test` / `flutter_lints` | SDK / 6.0.0 | BSD-3-Clause | Widget 测试与静态规范 |
| `sqflite_common_ffi` | 2.4.8 | BSD-2-Clause | Windows 测试时复用系统 SQLite |
| `sqlite3` | 3.9.4 | MIT | FFI 测试路径的 SQLite 绑定 |

完整传递依赖以 `kidsfit_app/pubspec.lock` 为准，包括 `file_picker`、`path_provider`、`sqflite` 的平台实现包及 Dart/Flutter 工具包；每个 pub 包均随包提供其 `LICENSE` 文件，发布时从 pub.dev 获取。

## Go 旧后端原型

`kidsfit-backend/` 是保留的开源原型，**不包含在当前 Android 应用中，也不参与 P0 运行路径**。直接依赖如下：

| 模块 | 版本 | 许可证 | 用途 |
|---|---:|---|---|
| `github.com/gin-gonic/gin` | v1.12.0 | MIT | HTTP 路由与中间件 |
| `github.com/go-playground/validator/v10` | v10.30.1 | MIT | 请求校验 |
| `github.com/golang-jwt/jwt/v5` | v5.3.1 | MIT | JWT 签发与校验 |
| `github.com/google/uuid` | v1.6.0 | BSD-3-Clause | 标识符生成 |
| `github.com/lib/pq` | v1.12.3 | MIT | PostgreSQL 驱动 |
| `github.com/rabbitmq/amqp091-go` | v1.11.0 | BSD-2-Clause | RabbitMQ 客户端 |
| `github.com/redis/go-redis/v9` | v9.19.0 | BSD-2-Clause | Redis 客户端 |
| `github.com/spf13/viper` | v1.21.0 | MIT | 配置加载 |
| `go.uber.org/zap` | v1.28.0 | MIT | 结构化日志 |
| `golang.org/x/crypto` | v0.51.0 | BSD-3-Clause | 密码学辅助 |

Go 传递依赖的精确版本以 `kidsfit-backend/go.sum` 为准，其 `LICENSE` / `COPYING` 文件位于各模块的 Go 模块缓存或上游仓库。

## 素材与数据

- `kidsfit_app/assets/content/activities.json` 是项目原创的活动文案与参数，不含从竞品或第三方课程搬运的图片、音频、视频或教材正文。
- 仓库当前不包含第三方字体文件、图片素材、音效、预训练模型权重或儿童影像。
- 产品研究文档中的文献、机构网页和开源项目仅以引用、链接和摘要形式出现；其原文、数据和模型仍受各自许可约束。
- `tool/` 中的内容构建与校验脚本属于本项目源码，适用 Apache-2.0。

## 分发注意事项

1. 本文件随 GitHub Release 的 Android 预览包一起提供；如单独再分发 APK，请同时提供 `LICENSE`、`NOTICE` 与本文件。
2. 正式应用商店或商业分发前，应将直接/传递依赖的许可声明嵌入应用（例如“关于 → 开源许可”页面）或随安装包提供，并再次核对实际依赖树。
3. 新增依赖前，请在 Pull Request 中记录包名、版本、用途、许可证和是否有原生/模型/遥测组件。
4. 如果未来引入相机、MediaPipe/LiteRT、ML Kit、模型权重、字体、音频或第三方活动内容，必须单独记录来源、许可和分发条件；仓库主许可证不能替代这些组件的许可。
