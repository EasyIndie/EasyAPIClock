# Mac App Store 商店素材与元数据

核对：2026-12-10。配合 `docs/ops/mac-app-store-release.md` 使用。所有文案与截图必须与**已实现功能**一致；不得展示设计稿、模拟数据或未实现能力。

## 1. App Store Connect 应用记录

| 字段 | 建议值 | 说明 |
|---|---|---|
| 名称（Name） | 谷蹬 | 30 字符内；无需与 Bundle ID 相同 |
| 副标题（Subtitle） | DeepSeek API 峰谷钟点提醒 | 30 字符内；与关于面板、README 一致 |
| Bundle ID | `com.easyindie.easyapiclock` | 首次上传后不可更改 |
| SKU | `GUDENG-MAC-001` | 内部标识，可自定，不公开 |
| 主语言 | 简体中文（zh-Hans） | 当前没有英文界面，不得宣称支持英文 |
| 类别 | 工具（Utilities） | 与 `LSApplicationCategoryType` 一致 |
| 版权 | Copyright © 2026 Gudeng contributors | 与 Info.plist 一致 |
| 支持 URL | `https://github.com/EasyIndie/EasyAPIClock/issues` | 必须可公开访问 |
| 营销 URL（可选） | `https://easyindie.github.io/EasyAPIClock/` | 产品页 |
| 隐私政策 URL | `https://easyindie.github.io/EasyAPIClock/privacy.html` | 应用内同地址 |
| 定价 | 免费 | 不做订阅、广告或内购 |
| 销售地区 | 由维护者确认 | 规则与文案为简体中文 |

## 2. 描述（可直接粘贴，按实际上架功能复核）

```text
谷蹬常驻 macOS 菜单栏，帮你看清 DeepSeek API 的峰谷计价时段。

现在处于高峰还是低价？距离下一次真实切换还有多久？打开菜单栏面板就能看到当前状态、价格基准与倒计时，不需要常驻主窗口。

主要功能
• 菜单栏实时状态：峰 / 谷与剩余时间，按分钟更新，不跳秒
• 主面板：当前状态、价格基准、下一次真实切换（合并周末与连续假期，不在午夜制造伪切换）
• 提醒偏好：关闭 / 中等 / 强提醒，可提前 5 分钟提醒；强提醒可随时停止
• 北京时间规则：按 Asia/Shanghai 计算，与设备时区无关
• 规则包更新：价格与节假日数据经完整性校验后更新，失败保留本地有效版本
• 离线可用：没有网络时仍显示已确认的价格状态

边界说明
• 谷蹬是社区工具，与 DeepSeek 官方无隶属关系
• 提醒使用 macOS 系统通知，受通知权限、专注模式与静音设置影响
• 规则覆盖不足或无法确认时显示「规则待更新」，不猜测精确倒计时
• 应用不读取 API Key、不代理请求、不统计 Token 用量
• 需要 macOS 13 或更新版本；提供 Apple silicon 与 Intel 通用版本
```

## 2.1 推广文本（可选，170 字符内，可随时更新）

```text
峰期还是谷期，菜单栏一眼就知道。谷蹬显示下次真实切换倒计时，并按你的偏好提醒；价格与节假日规则可更新，失败保留旧版。无需账号与 API Key，按北京时间计算。
```

2026-12-10 已通过官方 API 写入 `promotionalText`（80 字符）；可在不重新提审的情况下更新。

## 3. 关键词（100 字符内）

```text
DeepSeek,API,价格,峰谷,时段,提醒,菜单栏,倒计时,Token,开发者工具
```

## 4. 截图

规格（Mac）：16:10，接受 1280×800、1440×900、2560×1600、2880×1800；PNG，无 alpha；至少 1 张、最多 10 张。

制作要求：

1. 使用**商店签名构建**在真实 macOS 上截图，不使用设计稿、模拟数据或补绘 UI。
2. 保留真实菜单栏，面板放在合规画布中；334×322pt 面板原图不能直接上传。
3. 只展示已实现功能：状态、价格基准、倒计时、切换时刻、提醒设置、规则信息。
4. 不展示未实测承诺（例如「穿透专注模式」「全部费用减半」）。

建议 3–4 张：

| # | 内容 | 画面要点 |
|---|---|---|
| 1 | 菜单栏 + 主面板（峰期） | 菜单栏图标、大号「峰期」、倒计时、价格基准 |
| 2 | 主面板（谷期 / 周末） | 低价状态与真实的下一次切换时刻 |
| 3 | 设置（提醒） | 三档强度、提前提醒、预览按钮 |
| 4 | 设置（通用 / 规则信息） | 登录启动、自动更新、规则版本与来源 |

截图目录：`docs/design/`（已有真实面板截图可作参考），商店专用文件另存，不覆盖设计验收证据。

2026-12-10 候选素材（维护者已接受，未上传）：`dist/store-screenshots/`，2 张 2880×1800（16:10，无 alpha），由 TestFlight 构建 1.0.0 (4) 的真实窗口截图与品牌背景合成；窗口材质背景取自当时桌面壁纸。该目录在 `.gitignore` 的 `dist/` 下，不随仓库分发。

## 5. 审核备注（提交时粘贴）

```text
谷蹬是 macOS 菜单栏工具，没有常驻主窗口。
1) 启动后应用只出现在菜单栏；点击菜单栏图标展开 334×322pt 面板。
2) 面板右下角：齿轮进入设置，电源图标退出应用；设置页右上角「完成」返回。
3) 价格状态按北京时间（Asia/Shanghai）计算，与设备时区无关。周末与法定节假日全天为低价时段；调休上班的周末仍为低价。
4) 提醒使用系统本地通知，权限被拒绝时价格状态仍可用。设置中可预览提醒、切换强度或关闭提醒。
5) 登录时启动默认不注册，只有用户在「通用」中主动开启后才通过 SMAppService 注册；可用同一开关注销。
6) 规则更新只下载 manifest 与三个声明式 JSON（价格、节假日、提醒策略），整包校验 SHA-256 与字段语义后原子替换，失败回退旧版本。不下载脚本或可执行代码，不改变应用功能；客户端程序更新仅通过 App Store。
7) 应用无账号、无 API Key、无分析 SDK；网络仅用于规则包更新。隐私政策：https://easyindie.github.io/EasyAPIClock/privacy.html （应用内「设置 → 通用 → 隐私政策」打开同一页面）。
8) 已知限制：规则覆盖不足时显示「规则待更新」，不显示精确倒计时；强提醒为有界重复通知，无法绕过专注模式或静音。
```

若审核员需要英文说明，可另附同内容的英文版，但不要声称应用支持英文界面。

## 6. 问卷与合规

| 项目 | 建议答案 | 依据 |
|---|---|---|
| 年龄分级 | 4+ | 无用户生成内容、无广告、无暴力/成人内容 |
| 出口合规（加密） | 仅使用系统 TLS / HTTPS，`ITSAppUsesNonExemptEncryption=false` | Info.plist 声明 |
| 内容权利 | 不包含第三方受版权保护的素材；图标与截图自制 | `LICENSE`、`Scripts/generate-icon.sh` |
| App Privacy | 不收集数据、不跟踪 | `docs/ops/privacy-data-flow.md` |
| 登录时启动 | 用户主动开启后注册，符合审核指南 2.4.5 | `LoginItemController` |
| 下载内容 | 仅声明式规则数据 | `docs/architecture/rules-and-data.md` |

## 7. App Store Connect 执行清单（已授权，2026-12-10）

维护者已授权完成 App Privacy、截图上传、元数据复核与送审。仍需在 App Store Connect 中执行：

- [x] App Privacy：维护者按 `docs/ops/privacy-data-flow.md` 在网页填写（不收集数据、不跟踪、无第三方 SDK）。
- [x] 截图：`01-panel-2880x1800.png`、`02-settings-2880x1800.png` 已通过官方 API 上传，`assetDeliveryState=COMPLETE`。
- [x] 元数据：副标题、描述、关键词、推广文本、支持/营销/隐私政策 URL、类别 UTILITIES、版权、4+、出口合规（`usesNonExemptEncryption=false`）已通过 API 写入。
- [x] 构建：已关联 `1.0.0 (4)`（build `29afd414-8db3-46e5-bed7-8b2ec7dfb30c`）。
- [x] 定价与地区：基准地区 CHN、¥1；销售范围 175 个地区（维护者设置）。
- [x] 发布方式：审核通过后手动发布（`AFTER_APPROVAL`）。
- [x] 提交审核：2026-12-10 16:36（北京时间）提交，状态 `WAITING_FOR_REVIEW`；review submission `93d52f14-8af7-490b-a8aa-55593b3a0bc5`。
- [x] 合规问卷：维护者在网页完成 `SECURITYASF395E` 与 `AIGENERATEFD1DE`，否则提交会被 409 阻止。

若后续修改应用代码，需递增 `CURRENT_PROJECT_VERSION`（至少 5）并重新上传、Validate 与 TestFlight 验收。

## 8. 提交前检查

- [ ] 应用记录字段与第 1 节一致，Bundle ID 与归档一致。
- [ ] 截图来自商店签名构建，规格与透明通道符合要求。
- [ ] 描述、关键词、审核备注与已实现能力一致；没有「全部费用减半」等夸大。
- [ ] 隐私政策 URL 可匿名访问，应用内入口可打开。
- [ ] App Privacy 与 `docs/ops/privacy-data-flow.md` 一致。
- [ ] `make check` 与 `make mas-validate` 通过；构建号大于上一上传版本。
- [ ] 维护者明确授权后才上传、提交审核与发布。
