# 任务清单

给人类与 AI 代理共用的 backlog。开始任务前先读 `AGENTS.md`。完成一项时提交 PR，并同步 `CHANGELOG.md` 与相关文档。

标记：`P0` 阻塞发布，`P1` 首版应有，`P2` 后续。

## MVP（1.0.0）范围

- 平台：仅 macOS 13.0+；iOS 交互设计与英文界面明确不在 MVP，后续单独排期。
- 设备：本机 macOS 27.0.1 arm64；`pro` macOS 13.7.8 Intel（SSH 可登录）。
- 未覆盖风险：macOS 14/15 与 macOS 13 arm64 无设备实测，发布说明必须如实标注。
- 发布形态：Developer ID 签名 + Apple 公证 + GitHub Release；首版不做旧数据迁移。

## 下一阶段

下一阶段按 `docs/roadmap.md` 的 **1.1.0 草案**推进；2027 日历已随规则包提供，后续优先级是平台/生命周期证据 → 通知点击与可访问性。当前远端只保留 `main` 与规则发布用 `rules`，不新建长期开发分支。

## 已完成

- [x] 价格规则、日期覆盖与北京时间引擎
- [x] 下次真实切换、连续谷期合并、覆盖不足降级
- [x] 提醒计划、提前提醒、强提醒有界重复、不补发历史
- [x] 规则包 manifest、SHA-256、原子安装、未来生效、失败回退
- [x] macOS 菜单栏面板、设置、偏好、规则状态
- [x] 2026 价格与节假日内置数据
- [x] 单元测试、规则 CLI、CI、工程脚手架
- [x] 产品/架构/ADR/运维文档与交接包归档

- [x] **工程标识统一为 Gudeng**：包/模块/target/工程/CLI 改名；MVP 未发布，不做旧数据迁移；历史 ADR、归档交接与验证证据保留旧名（ADR-0014）。

## P0 · 发布前

- [x] **2026-10-24 macOS 27 真机初验**：完成界面、周末状态、设置、规则更新/失败回退、退出、偏好持久化与通知授权拒绝路径；记录见 `docs/ops/platform-validation.md`。
- [ ] **真实设备通知验证**：在 macOS 14/15 与当前系统上记录权限允许、通知投递、Focus、静音、睡眠唤醒、退出应用、强提醒停止的结果。
  - 现状：2026-10-28 在 macOS 27.0.1 arm64 与 Pro macOS 13.7.8 Intel 用 1.0.0 公证包验证：中等/强提醒、提前提醒、关闭、退出后送达、重启不重放、Gatekeeper 启动通过；停止最终生效但 AX 自动点击响应延迟约 50 秒，真人点击待复核。声音听感、Focus/静音、睡眠唤醒、登录项重登录、macOS 14/15 与 macOS 13 arm64 仍待验。
  - 验收：每个场景有“通过/失败/受限”与证据；失败项有 issue 或产品降级说明。
  - 2026-10-28 发布决策：用户接受 macOS 14/15 与 macOS 13 arm64 未实测并授权发布；发布说明已如实标注。声音听感、Focus/静音、睡眠唤醒、登录项重登录、真人点击停止与可访问性仍作为发布后补验项，不阻塞 1.0.0。
- [x] **Developer ID 签名**：`package-mac` 现在先构建未签名产物，再手动 Developer ID 签名并加安全时间戳；生成通用二进制 zip/dmg。
  - 验收：`codesign --verify` 通过；`Authority=Developer ID Application`、`TeamIdentifier=2N62934Y28`、`Timestamp` 存在。
  - 注意：必须从 GUI 会话运行；SSH 会话访问 login keychain 会返回 `errSecInternalComponent`。
- [x] **公证与发布验证**：CI 用组织共享凭据完成签名、公证、staple；本地 profile 仅用于 `make package-mac-notarized`。
  - 现状：`Notarize preview` 已跑通；2026-10-28 `Publish macOS Release`（run 40646031872）创建 `v1.0.0`，ZIP SHA-256、manifest、Developer ID、公证、staple、Gatekeeper 均通过，并已安装复核。`release-notes` job 首次因 Release API 404 失败，已手动补齐说明并在 workflow 中加入重试。
  - 发布说明已标注：已验证 macOS 27.0.1 arm64 与 macOS 13.7.8 Intel；macOS 14/15 与 macOS 13 arm64 未实测。
- [x] **应用图标**：提供 1024pt 峰谷分色时钟图标，AppIcon 10 个尺寸完整，`make icon` 可重复生成。
  - 验收：Asset Catalog 编译通过；不暗示自动切换模型。
- [x] **README 截图**：已在 macOS 27 通过 GUI 会话截取真实主面板与设置页；截图机器未授权通知，README 已说明。
  - 验收：使用真实截图，不使用设计稿冒充成品。
- [x] **更新源部署**：`Rules` workflow 校验后发布到仓库 `rules` 分支；`GudengRuleSourceBaseURL` 默认指向该 raw 地址。
  - 验收：raw manifest 与三个文件 checksum 一致；一次成功更新与一次坏包回退待真机记录。
- [x] **Release 打包骨架**：`make package-mac` 生成通用二进制 zip/dmg；CI 增加 Release 通用构建；手动 Release workflow 只产出 artifact。
- [x] **A15 测试工具**：`make serve-test-rules` 生成近期切换规则包并本地提供，支持提前提醒场景。

## P1 · 首版应有

- [ ] **最低系统版本降至 macOS 13**（2026-10-26代码适配、73测试、双端及Release通用构建完成；macOS13.7.8 Intel已启动，完整平台矩阵待验）：`project.yml` 与 SwiftPM 已调整至 13.0；以 ADR-0010 替代原观察方案，保持 iOS 最低版本不变。
  - 准备：临时副本13目标编译确认Observation阻塞，移除宏后的共享包编译通过；见 `docs/ops/macos-13-compatibility.md` 与已接受ADR-0010。
  - 范围：审核 macOS 13 API 可用性；处理 `ClockModel`、`LoginItemController` 的 `@Observable` 依赖（优先评估系统自带 `ObservableObject` 方案）；更新部署目标、ADR 与用户文档。
  - 验收：macOS 13 上构建并实测核心菜单栏、设置、登录启动与通知路径；Release 仍同时包含 `arm64` 与 `x86_64`，通过架构断言并验证两种架构可启动。现有 Release 已配置通用二进制，需确认不回归；Debug 按当前架构构建策略维持单架构。
  - 已实施：ClockModel/登录项改用Combine发布，全部消费视图显式订阅，嵌套登录行单独观察；project.yml与SwiftPM均为13.0，iOS17保持不变。
  - 不在范围：不改 iOS 最低版本、不改当前界面设计；macOS13 arm64、登录启动与通知等矩阵未完成前不关闭本项。
  - 2026-10-28：本机 macOS 27 arm64 已用 13.0 目标构建并通过真实通知验收；0.1.1 本地包在 `pro`（13.7.8 Intel）解压启动、菜单栏正常，但控制台锁屏未做面板/通知操作；`pro` 无法代替 arm64 旧系统真机证据。
- [x] **2027 节假日日历**：依据国办发明电〔2026〕10号把 2027 年安排并入 `calendar-cn.json`，coverage 扩至 2027-12-31，更新 manifest 与跨年/春节/覆盖终点测试；客户端经规则包更新自动适配。
- [ ] **规则包数字签名**：Ed25519（CryptoKit）签名 + 公钥内置，解决 SHA-256 无法防篡改源的问题；写 ADR 并更新 runbook。
- [ ] **可访问性审计**：已补充设置按钮/强度选择器/检查更新的显式标签；VoiceOver 朗读、对比度、动态字体、键盘操作仍需真机记录。
- [ ] **多语言**：把 `ClockText` / `ReminderCopy` 迁移到 String Catalog，至少提供英文。
- [ ] **倒计时刷新边界**：验证跨分钟、跨日、系统时间跳变时无重复/漏排通知；补测试或手动记录。
- [ ] **通知点击行为**：评估点击通知打开面板/设置的原生方案；无法实现时在文档中明确。
- [ ] **进程退出语义**：验证退出应用后已排定通知的可达性，并把结论写入产品文档与设置说明。
- [ ] **App Store 上架准备**：仓库侧已完成 MAS 归档/校验脚本（`make mas-archive` / `make mas-validate`，2026-12-31 起委托 EasyRelease 固定 commit）、公开隐私政策与应用内入口、`PrivacyInfo.xcprivacy`、数据流与元数据草稿；新增手动复用 workflow `.github/workflows/mas-release.yml`（ADR-0015）；2026-12-31 CI 验收（run 52934635683，`upload=false`、`build_number=6`）通过归档、pkg 校验与 `altool --validate-app`；真实上传验收（run 52941922413，`upload=true`）成功上传 build 6，ASC `VALID`、TestFlight 内部 `IN_BETA_TESTING`，未提交审核。
  - 现状：2026-12-10 完成归档、导出、Organizer Validate、1.0.0 (4) 上传与 TestFlight 安装；沙盒矩阵已覆盖规则缓存/更新成功与失败、预览与立即停止、14:00 强提醒、勿扰、通知拒绝、睡眠/唤醒、退出重启、登录项注册/注销与重新登录自动启动。登录项按维护者决定保留开启。
  - 2026-12-10 已通过官方 API 完成元数据、年龄分级、类别、审核联系人、截图上传、构建关联与审核提交（1.0.0 (4)，`WAITING_FOR_REVIEW`）；随后发现安装名显示 `GudengMac`，已把 `PRODUCT_NAME` 改为「谷蹬」、构建号升至 5，撤回 build 4 并重新提交 build 5（`3308dcb8-d986-40cc-b24d-60fa6b6b118b`）。价格基准 CHN ¥1、146 个地区；App Privacy 与合规问卷由维护者网页完成。
  - build 5 已安装并确认 `/Applications/谷蹬.app`，旧 `GudengMac.app` 已被替换；过期登录项 `GudengMac` 已删除，新路径需在应用内重新开启「登录时启动」。销售范围已收窄为仅中国大陆。2026-12-31 复用 workflow 上传 build 6（ASC `VALID`、内部 `IN_BETA_TESTING`）并在本机 TestFlight 安装确认 1.0.0 (6)；`CURRENT_PROJECT_VERSION` 准备为 7，当前审核版本仍为 build 5 `WAITING_FOR_REVIEW`。
  - 风险：AX 遍历两次触发 SwiftUI 可访问性崩溃（build 4/5），不要用 AX 自动化；VoiceOver 真机复核仍待做。
  - 待办：等待审核结果；macOS 13–15、Intel 真机、商店构建坏包回退仍未测。
  - 验收：按 `docs/ops/mac-app-store-release.md` 阶段 1–5 留证；未授权不上传、不送审。
- [ ] **验证 raw CDN 传播与发布回滚**：记录合并到 `rules` 分支后客户端看到新版本的时延；验证 `publishedAt` 递增、相同包幂等、坏包不发布。
- [ ] **规则源可用性**：为 `rules` 分支/manifest 增加维护者侧监控（仅告警，不自动改数据）。

## P2 · 后续

- [ ] iOS 交互设计与正式实现（需产品确认；当前外壳不代表设计）。
- [ ] 强提醒独立浮层（若平台验证表明通知不足；需设计确认）。
- [x] 价格页面变更监测及已确认单价候选（ADR-0012，仅维护者工具，不进入运行时）。
  - 2026-10-28：workflow 已随 `2e79744` 进入 `main`；手动 `workflow_dispatch observe` 成功（`unchanged`，digest `cad344f7…`）。GitHub 调度延迟后，2026-10-27 20:05Z / 23:46Z（北京 04:05 / 07:46）两次 schedule 均成功且结果 `unchanged`；未改 workflow 或权限。
- [ ] 规则包 CDN 与灰度发布策略。
- [ ] 西班牙语/日语等更多语言（社区驱动）。

## 明确不做

- 账号、API Key、Token 用量、消费分析
- 番茄钟、任务管理、Agent 集成
- 自动切换模型或自动暂停任务
- 硬件配网/设备管理（ESP 仅作为未来语义复用方向）
- 在 UI 中展示完整价格表或复杂日历

## 任务模板

新增任务时请写清：

```
### 目标
### 不在范围
### 验收标准（可测试）
### 涉及文件/模块
### 需要同步的文档
```

## 2026-10-26 gudeng-design 后续验收

- [x] 原生亮暗截图及设置滚动操作，确认334×322pt固定外框与底部可达。
- [ ] 补充设置滚动录屏。
- [x] 验证外观和动效偏好重启持久化。
- [ ] 验证系统减少动态效果与减少透明度。
- [x] 补齐提醒预览需求、独立排程、立即停止与自动结束。
- [x] 当前Mac强提醒预览允许路径：三条系统送达记录、手动停止与收起面板清理，正式pending数量不变。
- [x] 本机ad-hoc Debug中等/关闭预览与退出清理实测，测试后恢复原强提醒。
- [ ] 补验声音/Focus/静音与其他系统版本。
- [x] 登录启动与自动更新规则开关：实现真实系统状态、开关持久化及节流，补充ADR-0009。
- [ ] 登录启动实际重新登录验证。
- [x] 自动更新长期节流固定时间集成测试：七天一分钟步进、关闭两天、跨实例、离线与坏清单回退。
- [ ] 真机长期运行及睡眠/唤醒下的自动更新节流验证。
- [ ] 确认独立应用图标概念，制作矢量源及小尺寸预览。

- [x] 修复 MenuBarExtra 内浅色外观覆盖无效：2026-10-26 最新实例实测，设置选中浅色但主面板仍白字/薄荷色；证据见 docs/design/verification-2026-10-26/08-light-settings.jpg 与 09-light-main.jpg。修复后验证浅色、深色、系统三态。

- [x] 2026-10-26 自动复测浅色/深色/系统恢复与外观、动效跨重启持久化；证据见 verification-2026-10-26/14–20 截图。

- [x] 复核设置截图29标题缺失：滚动前后实时AX几何一致，固定区域正常，个别截图存在合成差异；已显式设置滚动边界。

- [x] 设置详情页UI优化：统一行高与分组、规则原位折叠、状态异常独立显示，首屏通用标题露出；截图33–37记录。

- [x] 中断恢复后核对最终按钮点击框：返回28×32pt、预览28×28pt、设置32×36pt；返回框边缘实点成功，窗口尺寸不变。

- [x] 主面板辅助功能倒计时文案与画面统一：分钟向上取整、不足一分钟“即将切换”、未知状态不报精确时间；固定时间测试覆盖。VoiceOver真机朗读仍待验。

- [x] 共享业务与界面适配拆层：Core → Runtime（ClockSession／值状态／协议）→ Kit（观察／文案／系统实现）；无界面测试与模块边界检查。SDK通用化与macOS13界面适配仍按后续任务执行。

- [x] 2026-10-26 时长与紧凑设置：显式小时/分取代HH:mm，原生符号保留排版信息；提醒三行常驻，外观/通用/规则默认折叠，更新/退出首屏可见。真实截图见duration-alignment目录。

- [x] 2026-10-27 精确对齐补验：菜单圆形与中文字形中心由差2px修正为0px（2×截图）；提醒强度可见右缘与内容边界对齐。保留区域截图合成异常与窗口级复核说明，见precision-alignment记录。

- [x] 2026-10-27 本机安装到应用程序、修复首次登录注册notFound误判并完成注册/取消回调；自动检查尝试收据与页面切换动效说明，76项测试通过。实际重新登录、声音和横幅可见性仍按平台矩阵保留。

- [x] 2026-10-27 整行折叠热区与32pt节奏、更新结果同行详情、主面板power退出及Finder重开验收。
- [x] 2026-10-27 Build2品牌识别/原创图标/配色与可控反馈，详情对齐按内容分类；真实截图与限制见visual-refresh记录。
