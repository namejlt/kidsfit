# KidsFit 市面与开源技术分析

> 调研/核验日期：2026-12-29　适用范围：产品定位、开源选型与需求决策  
> 配套文档：[产品与功能需求 v2.1](./PRD-v2.md)、[技术架构与移动全栈选型 v2.0](./TECH-DESIGN-v2.md)、[现状审计与实施路线](./IMPLEMENTATION-ROADMAP.md)
> 状态说明：技术候选与开源项目调研保留为后续研究依据；**当前 P0 客户端已切换为纯本地、无摄像头方案，不包含 ML Kit 或相机姿态分析**。项目当前许可与发布状态见 [开源说明](./OPEN-SOURCE.md)。

## 1. 摘要

1. **市场空位不在“又一个 AI 健身 App”，而在“儿童愿意每天玩、家长容易陪、默认不采集影像、开源可审计”的运动游戏。** 商业产品已经很会做内容与游戏化；开源生态已有成熟的姿态估计和训练框架；把两者拼成儿童产品不是难点，难的是年龄适配、儿童安全、隐私和可持续激励。
2. **最值得做的首发能力是无摄像头的快乐运动闭环。** 摄像头姿态估计只作为设备端、可关闭、低置信度会停的增强。它既降低门槛，也避免重蹈当前项目“UI 很多、真实 AI 链路没有跑通”的覆辙。
3. **护眼定位是行为支持，不是医疗。** 增加户外机会可能降低儿童近视发生（Cochrane 2024 低到中等确定性）；对已近视的进展和视力本身效果证据不足。20-20-20 规则顶多是舒适休息口令，不是已证实的治疗方法。
4. **开源选型：** 产品层和内容层应开放；底层优先 OSI 许可。MediaPipe、LiteRT、MMPose 仓库为 Apache-2.0，适合作为设备端/研发主线候选；Ultralytics 为 AGPL-3.0，不适合在未评估合规成本时直接纳入闭源发行核心；OpenPose 没有 GitHub 标准 SPDX 标识，商业使用条款须另核。早期原型使用的 ML Kit 封装方便，但底层 SDK 并非开源项目，不能称为完整开源方案。
5. **不要用一代产品声称改善近视、提升协调性、替代体测或医疗诊断。** 这些目标可以写进长期研究议程，不能写成当前功能承诺或营销指标。
6. **移动端全栈的结论：** 首发保持离线优先；若团队自建云后端，优先验证 **Flutter + Serverpod（Dart 服务端）+ PostgreSQL 的模块化单体**，因为它最贴合现有 Flutter 资产和小团队单一语言。现有 Go 五服务先冻结、不扩编；以一个有边界的试验决定迁移或退回 Go 单进程单体。完整权重、数据边界与迁移门槛见[技术架构 v2](./TECH-DESIGN-v2.md)。

## 2. 调研范围与限制

- 做了公开资料桌面研究、两个权威证据渠道的直接抓取（WHO、Europe PMC 摘要）、开源仓库元数据/页面核验和现有仓库代码盘点。
- **没有做**付费行业数据库查询、市场规模测算、用户访谈、儿童可用性实验、临床效果验证，也不把竞品宣传语当作已证实效果。本文不引用无法核实的融资、用户数、市场份额或增长数字。
- 商业产品只用于识别**常见价值主张与体验模式**；不代表对每项功能、订阅价格、地区可用的完整核实。市场会变化，表中观察需在立项时复查。
- 本会话搜索服务不可用，改用直接 HTTPS 抓取/官方 API。个别站点拒绝抓取或超时；未成功核实的内容不作为事实引用。

## 3. 需求侧：到底在买什么

### 3.1 三个用户任务（Jobs to be Done）

| 用户 | 情境 | 想完成的事 | 现有方案常见缺口 |
|---|---|---|---|
| 家长 | 下班后只有 10–20 分钟、不知怎么带娃动 | 马上能开始、不用备课或大空间、孩子愿意参与、自己知道怎样鼓励 | 视频要跟着盯屏幕；成人健身不适合儿童；需要器材/大空间；要打开多个页面或装设备 |
| 儿童 | 想玩、想被看见、怕做错 | 有选择、被鼓励、有可见的小进步；不需要先比赛 | 百分制评分、排行榜、“你错了”纠正；镜头识别不稳定时把责任推给孩子 |
| 家长（护眼） | 孩子长时间近距离用屏幕/作业，户外少 | 容易记住休息和出门；不增加焦虑 | 恐吓式近视推送、不可信的自动户外识别、把普通验光单当诊断 |

### 3.2 需求不是“更多功能”，而是闭环质量

家长愿意留下，取决于：**打开即玩、孩子愿意回来、每次都安全可结束、没有隐私和医疗风险**。  
儿童愿意回来，取决于：**自主选择、低挫败、家长/伙伴参与、内容有新鲜感**。  
因此，产品应优先打磨“每日一张卡”和“家长周报”，而不是继续堆排行榜、OCR、GPS 打卡、10 种成人训练动作。

## 4. 市面产品类型扫描

| 类型与代表 | 已验证的公开定位/模式 | 可借鉴 | 对 KidsFit 的启示与不可照搬处 |
|---|---|---|---|
| 主机体感游戏（如 Ring Fit Adventure、Just Dance） | Nintendo 官方页面销售 Ring Fit Adventure；Ubisoft 官方页面展示 Just Dance 2025 Edition（2026-12-29 可访问） | 动作即玩法、强反馈、家庭一起玩 | 硬件/TV/付费门槛高、动作与内容偏娱乐/成人化；不可把游戏成绩当儿童动作能力；开源产品不能依赖专有硬件 |
| 儿童跟练视频/内容（如 Cosmic Kids Yoga 官网定位 “Positive Screen Time”） | 官网以“积极的屏幕时间”为卖点；还有其他儿童律动/课堂运动内容平台 | 故事化、短片段、低门槛、家长可同看 | 主要是跟着看的线性视频，不是根据儿童动作适配；**不能以屏幕时间对抗屏幕时间**，需提供听口令/离屏玩法与时长边界 |
| 成人健身/家庭健身 App 与设备 | 内容库、计划、打卡、社区、订阅成熟 | 计划编排、轻量提醒、数据回顾 | 成人减脂/热量/增肌目标和排行榜不适合儿童；成人动作库不可直接下放；儿童不是缩小版成人 |
| 通用 AI 姿态/健身应用 | “实时反馈、动作识别”是常见宣传方向；开源模型与 SDK 也可提供一般人体关键点 | 相机体验、动作可视化、设备端延迟优化 | 成人模型/阈值不能证明对儿童有效；帧级分数和“纠正”易造成误反馈；儿童体型、比例、跳跃/遮挡更难，必须单独验证 |
| 儿童手表/学校体测平台 | 计步、活动分钟、校园体测/家校报告；通常绑定硬件或机构 | 客观活动行为、家校协作的潜力 | 隐私/生态绑定、以测量和排名为主；App 不应做全球儿童排行，学校项目需额外儿童数据保护影响评估 |
| 开源健身管理（如 wger，AGPL-3.0） | GitHub 描述为自托管 FLOSS 健身/锻炼/营养与体重追踪 | 可自托管、社区贡献、数据开放意识 | 主要面向成人体能/体重管理，不是儿童 FMS；AGPL 在闭源/应用商店分发场景需评估；可借鉴数据开放理念，不应直接当下游儿童内容库 |

### 4.1 竞品与相邻产品补充（线索，不是完整市场核实）

以下来自公开商店搜索 API 与产品公开说明的线索（本章节由补充检索整理，未逐项做付费数据库/用户量审计）；只用于识别定位，不用于宣称对方效果、市场份额或融资：

| 产品 | 目标与模式线索 | 对 KidsFit 的含义 |
|---|---|---|
| 天天跳绳（中国区 App Store） | 跳绳等运动跟练、校园/体测相关玩法的商业产品 | 功能与知晓度强；KidsFit 不应只比拼计数，而要补低龄启蒙、无摄像头可玩、安全与透明 |
| 洪恩爱动／洪恩爱运动（中国区） | 摄像头动作纠错、AI 跳绳/运动跟练的定位线索 | 与“AI 实时指导”最直接相邻；也提醒相机体验是重投入赛道，儿童误反馈与隐私风险更高，不宜作为 MVP 的核心卖点 |
| 小树苗运动（中国区） | 分龄运动成长、评估、真人教练/训练内容等定位线索 | “家长成长报告/专业内容”值得借鉴；但若无专业人员与证据，不能把自研分数包装成评估 |
| Keep（中国区） | 成人健身内容、计划与社区成熟 | 可借鉴计划、提醒与回顾体验；成人目标、身材评价与排行不能直接下放儿童 |
| GoNoodle（美国） | 儿童课堂/家庭律动、短内容与角色 IP 的公开定位；年龄范围以官方说明为准 | “短、好笑、可跟做”能降低参与门槛；不能以屏幕时长代替户外或活动总量，也需应对版权/内容成本 |
| Cosmic Kids Yoga（美国） | 儿童瑜伽/正念故事视频与家庭一起做 | 故事化与亲子共同参与可借鉴；线性视频不是动作适配；需有离屏音频/不增屏幕的等价路径 |
| Pokémon Smile（美国） | 游戏化习惯与角色奖励的相邻案例（刷牙，不是运动） | 角色/即时奖励能帮助低龄建立习惯；不能照搬 IP，也不能把游戏化做成强迫打卡、连续签到惩罚 |

未核实的商业化信息（订阅价格、下载量、MAU、融资、具体覆盖年龄）不列入决策依据。可直接复查的线索见 §9。

**结论：** 市面强项是“让孩子当下觉得好玩”，弱项是“透明、开源、儿童安全与家庭可持续”。KidsFit 不应在内容量、硬件、游戏美术上硬拼，而应把**年龄适配的运动教育、无摄像头可用、家长协同、开源可审计、证据诚实**做成组合优势。

## 5. 开源技术选型（按本轮实际核验）

核验方法：GitHub REST API 的仓库 license 字段 + 官方仓库页面可访问性（2026-12-29）；许可证以发布时仓库 `LICENSE` 和具体模型/权重/插件条款复核为准。仓库整体许可证不等于每个预训练模型、数据集和素材的许可证。

| 项目/组件 | 仓库/入口 | 许可证（核验） | 可做什么 | 适配评估/风险 |
|---|---|---|---|---|
| MediaPipe | [google-ai-edge/mediapipe](https://github.com/google-ai-edge/mediapipe) | Apache-2.0 | 设备端姿态关键点、跨平台媒体/AI 任务；可作为开源优先的动作提示主候选 | 需要 Flutter 插件/平台通道工程；不同平台实现与最新姿态 API 须查官方文档；不作为诊断/评分证据 |
| Google 组织 Flutter MediaPipe 任务插件（PoC 候选） | [pub.dev: mediapipe_vision](https://pub.dev/packages/mediapipe_vision)（仓库链至 [google/flutter-mediapipe](https://github.com/google/flutter-mediapipe)） | 0.7.0 发布包内 `LICENSE` 为 Apache-2.0，并含 `NOTICE` 第三方条款（2026-12-29 直接核对） | 若真实可接入，可用 MediaPipe 姿势任务减少自写平台通道；仅列为 PoC 选型，不直接替换当前 ML Kit | 发布包含大量原生/第三方代码，`NOTICE` 体量不小；`CHANGELOG.md` 说明部分模型从 LiteRT Hugging Face 社区下载，运行时模型/本机库分发布置需工程验证。具体前置模型/权重、自托管、离线、遥测与目标地区获取方式未完整审计，上线前必须另核 |
| LiteRT（TensorFlow Lite 后续） | [google-ai-edge/LiteRT](https://github.com/google-ai-edge/LiteRT) | Apache-2.0 | 设备端推理运行时，适合自训/定制模型 | 选模型、训练/量化、安卓/iOS 端集成成本高于开箱即用；模型数据许可另核 |
| TensorFlow.js pose-detection（MoveNet 等） | [tensorflow/tfjs-models/pose-detection](https://github.com/tensorflow/tfjs-models/tree/master/pose-detection) | 仓库 Apache-2.0 | Web 原型、通用人体姿态 | 浏览器/JS 更适合原型或 Web；移动端低延迟产品需实测；具体模型/权重卡单独核对 |
| MMPose / OpenMMLab | [open-mmlab/mmpose](https://github.com/open-mmlab/mmpose) | Apache-2.0 | 姿态模型研发、评测、基准与训练 | 是工具箱/研究平台，不是完整儿童 App；其依赖和模型库需逐项核许可；用儿童数据验证才谈适配 |
| Ultralytics（YOLO pose 等） | [ultralytics/ultralytics](https://github.com/ultralytics/ultralytics) | AGPL-3.0 | 通用多任务视觉与姿态模型 | AGPL 有源代码回馈/分发义务；若考虑闭源或应用商店许可，需要法务评估商业授权，勿作默认“免费随便用” |
| OpenPose | [CMU-Perceptual-Computing-Lab/openpose](https://github.com/CMU-Perceptual-Computing-Lab/openpose) | GitHub 未给标准 SPDX（NOASSERTION） | 研究原型、多人关键点 | 使用条件需从原仓库/作者确认，尤其商业分发；计算/部署成本视平台而定，不建议作为 P0 依赖 |
| Google ML Kit Pose Detection 及当前 Flutter 封装 | [pub.dev 包](https://pub.dev/packages/google_mlkit_pose_detection) | 封装包有自身开源许可；底层 ML Kit SDK 不是开源项目 | 当前仓库已引入，作为 Android/iOS 快速桥接/临时验证可行 | **不等于开源优先终态**；需遵守 Google 条款/可用性/模型分发要求；必须与开源适配器隔离，且在儿童数据上验证 |
| 项目自有 Flutter/Go 代码与内容 | 本仓库 | **2026-12-29 已统一**：根 `LICENSE` 为 Apache License 2.0（Copyright 2026 贾龙天/namejlt），`NOTICE`、README、CHANGELOG、贡献指南与第三方声明已补齐；项目原创活动文案同许可，名称/标识不随许可授予商标权 | 产品规则、FMS 内容、家长报告等 | 已完成开源整理并用于 `v0.1.0-alpha.1` 预览发布。后续新增依赖、素材或模型时继续更新 [第三方依赖声明](../THIRD_PARTY_NOTICES.md)；正式分发前仍需复核传递依赖并补应用内许可页 |

### 5.1 推荐的技术路线（不是现在就全面换引擎）

```text
Flutter UI / 本地内容与规则（开源）
        │
        ├─ 无摄像头引擎：计时、口令、示范、亲子合作、家长记录
        │
        └─ PoseHintAdapter（可关闭、接口隔离）
              ├─ UnavailableAdapter：权限拒绝/低端设备/过热 → 温和回退
              ├─ MediaPipeTasksAdapter（建议的设备端主线验证）
              └─ MLKitAdapter（若保留，仅过渡/对照，不影响核心流程）

默认：原始帧只在内存；不上传服务器。  
服务器（可选账号/云备份）：目标为 Dart/Serverpod 模块化单体，Go 单进程单体是备选；不是动作推理依赖，当前 ocr/ai mock 不作为能力宣传。
```

**为什么先做无摄像头闭环？** 当前仓库中 AI 链路存在状态机与摄像头实现问题（详见实施路线），相机优先会阻塞首发；离线/听口令版也更符合护眼和低龄可用性。**为什么仍保留动作提示路线？** 若通过儿童可用性验证，它能提供独特互动；但必须先证明“能温和失败”，再谈“多聪明”。**官方 Flutter 插件候选**：本轮补充检索发现 `google/flutter-mediapipe` 提供 Flutter 任务插件（pub 包 `mediapipe_vision` 0.7.0 的仓库字段指向该组织；子代理报告 Apache-2.0 及可能的运行时/模型下载，未全部独立复核），可作为实施路线 R2 的 PoC 对比，而不是在此阶段替换现有依赖；使用前先核许可、遥测披露、自托管/离线可行性与目标地区获取方式。

### 5.2 开源合规清单（立项即可做）

- 生成第三方依赖/模型/字体/图片/音频清单，记录名称、版本、用途、许可证、来源与署名要求；CI 中做许可证扫描仅作辅助，不替代法务判断。
- 区分“代码许可”“内容许可”“商标/名称使用”。不要用项目名暗示官方认证；若引用研究，不暗示研究者背书。
- 新引入 AGPL/自定义条款组件前做分发模式评估；对模型权重、预训练数据、ML Kit SDK 的条款单列，不用 GitHub 仓库主许可证一行带过。
- 所有活动、图片、语音、音效均有来源与可再分发授权；不把网络图片/儿歌/教材直接打包。
- 开源贡献流程包含儿童安全/隐私评审与利益冲突披露；安全漏洞有私下报告渠道，不公开儿童敏感数据。

### 5.3 移动端全栈方案比较（2026-12-29 追加）

这里的“移动端全栈”是客户端、认证/家庭权限、业务 API、数据库迁移、同步、备份部署由同一小团队负责，不是让手机充当服务器。对儿童运动产品，离线与隐私是**门槛**而不是加分项：P0 必须无账号、无网络、无摄像头可用，云端只承载用户明确开启的备份/同步。

| 候选 | 主要优势 | 主要代价/风险 | 对本项目的适配 |
|---|---|---|---|
| **Flutter + Serverpod** | Dart 同语言、共享模型、迁移与生成客户端；可自托管；官方有离线同步模块可评估 | 生态和人才池小于 Go/TS；仍需自行运维数据库、备份与升级；离线插件和认证能力需 spike 验证 | **推荐目标**：保留全部 Flutter 资产，减少小团队跨语言成本；不立即迁移现有 Go |
| Flutter + Go 单进程模块化单体 | 可复用现有 Go 领域代码；部署仍简单；Go 生态成熟 | 客户端/服务端两套语言与模型；代码生成与类型同步需自建；现有微服务要先做减法 | **稳妥备选**：团队 Go 更强、或 T2 Serverpod 试验不通过时采用 |
| Flutter + Supabase（托管或自托管） | Postgres/Auth/Storage/Realtime 与 Flutter SDK 起步快；SQL 与导出直观 | 业务逻辑多在 SQL/Edge Functions/TS，非单一语言；托管需审数据区域、费用、条款；自托管组件多 | **速度优先候选**：若准备较快上线并接受托管约束，可重新加权比较 |
| Flutter + Firebase | Auth/数据库/推送成熟、托管运维最省事 | 强绑定、非关系查询、安全规则与账单复杂、儿童画像/追踪风险、中国大陆网络可用性需单独确认 | **不推荐做主记录后端**；仅可在明确可用的地区做外围能力，不能默认可用 |
| React Native/Expo + TypeScript 后端 | TS 生态大、招聘面广、Expo 工具链成熟 | 要丢弃现有 Flutter UI/状态层；Expo 只是客户端框架，数据库/业务后端仍要另选 | 仅适合 TS 团队重开项目；本轮不换客户端 |

按“隐私/离线 20%、Flutter 契合 20%、模型/API 效率 15%、生态 15%、运维 15%、迁移/复用友好度 15%”的主观权重，五者得分依次为 **4.25、3.70、3.60、2.90、2.80**（1–5，不是性能测评；迁移/复用越容易分越高）。如果以 Go 代码复用为最高优先，Go 方案会胜出；因此最终决定应署名记录，而不是把权重当客观真理。

**已核实的上游信息（2026-12-29）：** pub.dev 最新 `serverpod`/`serverpod_flutter` 4.2.0（2026-12-05 发布）、`supabase_flutter` 2.18.6（2026-12-22 发布）；GitHub API `serverpod/serverpod` 为 BSD-3-Clause、未归档，`supabase/supabase` 为 Apache-2.0；Serverpod 仓库确有 `modules/serverpod_offline_sync`，模块 README 自述以 CRDT 同步并标注 BSD-3-Clause。以上只证明项目/模块存在与声明许可，不证明 Serverpod 已满足本项目的离线、删除、安全或性能验收。

**调整后的技术口径：**

1. P0 仍用现有 Flutter 客户端做本地闭环；本轮不增加服务端依赖、不重写 Go、不改删除/同步之外的代码。
2. `kidsfit-backend` 现有 `gateway/user-svc/training-svc/vision-svc/reward-svc` 作为早期原型冻结，不再按旧稿扩 gRPC、Kafka、Elasticsearch、Kong 或更多服务。
3. P0 验证后，以约 5 个工作日的时间盒做 Serverpod 单模块试验（监护人测试账号、1 个儿童档案、1 类会话摘要、导出/删除）。通过才迁移；否则回到 Go 单进程单体。云端接入前不得并行长期维护两套可写后端。

## 6. 证据如何转成产品功能（不是营销）

| 证据 | 产品可做 | 产品不应做 |
|---|---|---|
| WHO：活动有益骨骼/肌肉/心肺/认知/发展；5–17 岁每日平均 60 分钟中高强度、含每周 3 天强化活动；3–4 岁每日 180 分钟各种活动、其中至少 60 分钟活力活动 | 把“愿意每天动一动”做小、做可达成；鼓励多种活动和户外自由玩；把家长记录的户外/自由玩与 App 课程分开 | 说“每天完成 App 15 分钟就达标”；给 3 岁安排 60 分钟高强度；以绝对数值考核儿童 |
| Cochrane 2024：5 项 RCT，10733 名小学生；增加户外时间可能减少近视发生，但对进展/视力证据不足，总体低至中等确定性 | 记录家庭可做到的户外机会，鼓励从现状逐步增加；清楚说明是行为支持，不能保证预防近视 | “户外 120 分钟就能防近视”；“用了 App 视力改善”；用验光单自动算储备并警告 |
| JAMA 2015：广州约 1900 名一年级学生的学校整群试验，每天加 40 分钟户外 + 课后鼓励，3 年发生近视低于对照 | 作为“长期、可及、学校/家庭共同参与”的背景证据 | 把学校的一个特定试验结果当 App 家庭场景的直接疗效；用“降低 9.1%”做广告 |
| 20-20-20 试验：规则广泛流传但高质量支持少；小样本实验未支持其作为数字眼疲劳治疗 | 可选休息口令，帮助暂停；家长自行安排屏幕边界 | 把 20-20-20 写成“医学护眼训练”或近视预防证据；用完成率当治疗效果 |
| AAP：媒体影响儿童，家庭媒体计划和共同执行有价值 | 每项活动鼓励家长共同设定时间/下线；不延长屏幕使用 | 把手机变成儿童的“健康监管员”，无休止推送；用 AI 屏幕监控排名 |
| Logan 等（2012）儿童动作技能干预 meta 分析 | 有计划的动作游戏可给儿童结构化动作经验，效果大于纯自由玩；可做分龄、成人引导的协调游戏 | 把综述效应量当 App 的预期疗效，或认为每个具体游戏都独立有效 |
| Morgan 等（2013）青少年 FMS 干预系统综述/meta 分析 | 支持发展适宜、由受训成人带领、覆盖多领域的动作项目；可做 FMS 至少 3 领域的内容覆盖 | 纳入研究多为小学专业教师场景，不能直接套用到家庭 App 或某项球类成绩 |
| Wick 等（2017）托幼 FMS 干预综述 | 3–5 岁可做短小、成人主导、游戏化的尝试；符合低龄活动“少量多轮”的方向 | 作者按 GRADE 判为证据确定性很低，多为即时效果、缺长期随访；不能宣称长期改变发育 |
| Gebel 等（2018）儿童青少年平衡训练 meta 分析 | 平衡干预对静态/动态平衡有中到大效应信号，可设计渐进平衡游戏 | 剂量-反应关系尚不清，且纳入年龄范围较广；不能推出统一的“每天几组几秒”处方 |
| Engel 等（2018）FMS 干预与身体活动综述 | 高频、教师带领的学前干预与 FMS 改善相关；可鼓励家庭用短活动积累练习机会 | 同时测量 FMS 与身体活动的研究有限；App 时长不等于全天活动量，也不能替代户外自由玩 |
| Yu 等（2018）发育性协调障碍（DCD）儿童运动干预综述 | DCD 儿童在专业指导下做较高训练量/频率的短期动作干预有中等效应信号，专业人员可参考 | 不能拿 DCD 临床证据宣传普通儿童产品效果，也不能用本 App 筛查、诊断或替代治疗 |

证据的动态更新：运动/眼科指南可能更新，产品文案和内容证据标签需至少半年复审；新证据出现时先改文案/下架高风险宣称，再迭代算法。

## 7. 机会排序

### 先做（高价值、低/可控风险、能验证）

1. **无摄像头每日运动游戏闭环**：短、好玩、能跳过、家长知道如何陪。
2. **FMS 内容卡与分龄调整**：少量经过审核的好活动，比几十个不安全的“挑战”更重要。
3. **家长记录的户外机会 + 舒适的休息口令**：分开指标、无恐吓、无定位也能用。
4. **本地优先与家长同意/删除**：隐私不是附加页，是可用路径设计。
5. **开源规则引擎/内容格式**：让社区可以贡献并安全审核，不用每个人重写一套儿童运动 App。

### 有条件再做

1. **设备端开源姿态提示**：先 1–2 个动作、儿童多背景测试、低置信度回退；不达标就不发布。
2. **多种家长协同方式**：家庭合作的“一起动”，非亲子胜负或让分操控。
3. **本地报告归档与就诊问题清单**：经眼科审核，不是自动判读。
4. **OCR 表单辅助**：人工确认、不上传、不输出诊断；没有可靠隐私路径就不做。

### 暂不做

- 儿童公开排行/学校排名、陌生人社区、聊天、直播、广告；
- 自动 GPS/光照户外判定、全天位置追踪、自动“视力风险分”；
- 用摄像头诊断近视、斜视、体态、眼疲劳；近视治疗/配镜建议；
- “AI 教练纠正每个动作”或直接发布生成式健康建议；
- 体重/BMI 评价、热量缺口、减脂挑战。

## 8. 建议的开放资产

如果希望“开源为主”成为产品本身，而不只是用了几个开源库，建议后续开放：

- **可复用的纯逻辑规则**：年龄适配、活动选择规则、FMS 标签、休息/户外指标分开计算；
- **版本化内容 schema**：领域、年龄、空间/器材、降级动作、安全卡、证据标签、审核状态；默认不包含任何儿童个人数据；
- **安全与隐私模板**：家长同意、内容审核、数据流、删除与事故响应；
- **可替换推理适配器**：开源模型优先，低置信度回退；模型/阈值卡公开，但不声称临床有效性；
- **可自托管后端**：若保留 Go 服务，支持本地/家庭自托管；mock AI/OCR 不得以“智能服务”命名上线。

## 9. 核验来源

**指南与证据**

- WHO. [Physical activity fact sheet](https://www.who.int/news-room/fact-sheets/detail/physical-activity). 抓取于 2026-12-29；支持活动对儿童骨骼、肌肉、认知发展的总体论述。
- WHO. [WHO guidelines on physical activity and sedentary behaviour](https://www.who.int/publications/i/item/9789240015128), 2020-11-25. 官方页面为指南全文入口；本文推荐量为该指南的年龄组分项。
- Kido A, Miyake M, Watanabe N. [Interventions to increase time spent outdoors for preventing incidence and progression of myopia in children](https://doi.org/10.1002/14651858.CD013549.pub2). *Cochrane Database of Systematic Reviews*, 2024. 通过 Europe PMC（PMID 38864362）读取摘要：5 项 RCT/整群 RCT，10733 名小学生，GRADE 低至中等确定性。
- He M et al. [Effect of Time Spent Outdoors at School on the Development of Myopia Among Children in China: A Randomized Clinical Trial](https://doi.org/10.1001/jama.2015.10803). *JAMA*, 2015. PMID 26372583；摘要：6 所干预学校 952 人、6 所对照 951 人，平均年龄 6.6 岁。
- Johnson S, Rosenfield M. [20-20-20 Rule: Are These Numbers Justified?](https://doi.org/10.1097/OPX.0000000000001971). *Optometry and Vision Science*, 2023. PMID 36473088；摘要：小样本短时阅读实验，不支持将 20 秒休息作为数字眼疲劳治疗。
- AAP. [Media and Children](https://www.aap.org/en/patient-care/media-and-children/). 抓取标题与内容于 2026-12-29；提到家庭媒体计划及媒体对儿童健康、学习的影响。

**基本动作、平衡与协调性证据（Europe PMC 摘要核验，2026-12-29）**

- Logan SW, Robinson LE, Wilson AE, Lucas WA. [Getting the fundamentals of movement: a meta-analysis of the effectiveness of motor skill interventions in children](https://doi.org/10.1111/j.1365-2214.2011.01307.x). *Child: Care, Health and Development*, 2012. PMID 21880055；摘要报告整体效应 d=0.39（P<0.001），对象控制 d=0.41、移动 d=0.45，纯自由玩对照组 d=0.06（P=0.33）；研究间存在异质性。
- Morgan PJ, et al. [Fundamental movement skill interventions in youth: a systematic review and meta-analysis](https://doi.org/10.1542/peds.2013-1167). *Pediatrics*, 2013. PMID 24167179；22 篇文献、19 项干预，几乎都在小学并由专业教师带领；整体粗大动作 SMD=1.42（95%CI 0.68–2.16），移动 1.42、对象控制 0.63，偏倚风险较高。
- Wick K, et al. [Interventions to Promote Fundamental Movement Skills in Childcare and Kindergarten: A Systematic Review and Meta-Analysis](https://doi.org/10.1007/s40279-017-0723-1). *Sports Medicine*, 2017. PMID 28386652；30 项试验、6,126 名 3.3–5.5 岁儿童，多为即时效果且缺长期随访；作者按 GRADE 评为证据确定性很低。
- Gebel A, Lesinski M, Behm DG, Granacher U. [Effects and Dose-Response Relationship of Balance Training on Balance Performance in Youth: A Systematic Review and Meta-Analysis](https://doi.org/10.1007/s40279-018-0926-0). *Sports Medicine*, 2018. PMID 29736728；17 项研究，静态平衡 SMD=0.71、动态平衡 SMD=1.03；多变量剂量模型 R²=0.00，作者提示剂量分析有方法学限制。
- Engel AC, Broderick CR, van Doorn N, Hardy LL, Parmenter BJ. [Exploring the Relationship Between Fundamental Motor Skill Interventions and Physical Activity Levels in Children: A Systematic Review and Meta-analysis](https://doi.org/10.1007/s40279-018-0923-3). *Sports Medicine*, 2018. PMID 29687278；18 项研究，教师带领且每周至少 3 次的学前干预与 FMS 改善相关（SMD=0.23，95%CI 0.11–0.36，P=0.0002）；同时测量 FMS 与身体活动的研究有限。
- Yu JJ, et al. [Motor Skill Interventions in Children with Developmental Coordination Disorder: A Systematic Review and Meta-Analysis](https://doi.org/10.1016/j.apmr.2017.12.009). *Archives of Physical Medicine and Rehabilitation*, 2018. PMID 29329670；DCD 儿童运动表现合并 Hedges g=0.63（95%CI 0.31–0.94），短期中等效应，较高训练量/频率更强；不能外推到普通儿童或用于诊断。

**产品公开页面（仅作定位观察）**

- [Cosmic Kids Yoga 官网](https://www.cosmickids.com/)，页面标题“Cosmic Kids Yoga | The Home of Positive Screen Time”，2026-12-29 访问。
- [Nintendo Ring Fit Adventure 官方页面](https://www.nintendo.com/us/store/products/ring-fit-adventure-switch/)，2026-12-29 访问。
- [Ubisoft Just Dance 2025 Edition 官方页面](https://www.ubisoft.com/en-us/game/just-dance/2025)，2026-12-29 访问。
- 其他类型作模式归纳，不对具体未核实产品功能、价格或市场数据作断言。

**开源项目**

- [MediaPipe](https://github.com/google-ai-edge/mediapipe)：GitHub API license `Apache-2.0`。
- [LiteRT](https://github.com/google-ai-edge/LiteRT)：`Apache-2.0`。
- [tfjs-models pose-detection](https://github.com/tensorflow/tfjs-models/tree/master/pose-detection)：仓库 `Apache-2.0`（具体模型卡和权重另核）。
- [MMPose](https://github.com/open-mmlab/mmpose)：`Apache-2.0`。
- [Ultralytics](https://github.com/ultralytics/ultralytics)：`AGPL-3.0`。
- [OpenPose](https://github.com/CMU-Perceptual-Computing-Lab/openpose)：GitHub license API 为 `NOASSERTION`，需另核使用条款。
- [Google ML Kit Pose Detection Flutter 包](https://pub.dev/packages/google_mlkit_pose_detection)：当前项目依赖；SDK 本身不是开源仓库。
- [wger](https://github.com/wger-project/wger)：`AGPL-3.0`，自托管健身/营养/体重追踪。
- [mediapipe_vision on pub.dev](https://pub.dev/packages/mediapipe_vision)：2026-12-29 从 pub API 核到 latest `0.7.0`、repository 指向 [google/flutter-mediapipe 的 vision 包目录](https://github.com/google/flutter-mediapipe/tree/main/packages/mediapipe-task-vision)，并下载 pub 归档直接看到 `LICENSE`（Apache-2.0）、`NOTICE` 及 README/CHANGELOG 的下载/模型说明。具体模型/权重的许可、运行时遥测与地区获取方式仍需上线前逐项复核；GitHub 仓库 API 本轮为 403。
- [Serverpod 仓库](https://github.com/serverpod/serverpod)：2026-12-29 GitHub API 核到 BSD-3-Clause、未归档；pub.dev `serverpod` latest 4.2.0。 [离线同步模块](https://github.com/serverpod/serverpod/tree/main/modules/serverpod_offline_sync) README 自述为 CRDT 同步插件、BSD-3-Clause（未做集成测试）。
- [Supabase 仓库](https://github.com/supabase/supabase)：GitHub API 为 Apache-2.0；pub.dev `supabase_flutter` latest 2.18.6。托管服务条款、可用地区与成本是另一层问题，仓库许可不等于托管服务合同。

**竞品线索（商店 API/公开说明，类型归纳，不是推荐背书）**

- 中国区 App Store 搜索 API（2026-12-29 查询）返回：天天跳绳、洪恩爱动/洪恩爱运动、小树苗运动、Keep；用于识别跟练/校园体测、AI 动作纠错、分龄评估与成人健身等定位。
- 美国区 App Store 搜索 API：GoNoodle、Cosmic Kids Yoga、Pokémon Smile。App 名称/版本/年龄分级随时间变化，未在此断言全部适用年龄、价格或效果；IP 角色与内容不可照搬。

> 许可证与产品页面为调研时状态，不构成法律意见；正式发布前请维护者/法务按实际分发方式复核。
