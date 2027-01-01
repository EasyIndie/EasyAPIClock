# Changelog

本项目遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [Unreleased]

### 新增

- 2026-12-31 TestFlight build 6 本机安装确认：`/Applications/谷蹬.app` 1.0.0 (6)、`TestFlight Beta Distribution`、含 `_MASReceipt`，包内 `Rules/manifest.json`（2026.11.30）与 `PrivacyInfo.xcprivacy` 存在；ASC 状态 `VALID` / 内部 `IN_BETA_TESTING`。
- `CURRENT_PROJECT_VERSION` 准备为 `7`（build 5、6 已上传）；同步更新 MAS 手册、元数据与平台验证记录。`mac-app-store` Environment 已配置 Required reviewers；`asc-submit` 增加写入前 active 检查并通过当前版本只读 dry-run（`already-active`，无写入）。

- 2026-12-31 真实上传验收（run 52941922413，`upload=true`、`submit=false`、1.0.0 build 6）：`altool --upload-app` 成功，Delivery UUID `875b0193-5085-4fa8-bdb4-4f8dfd8bc201`；ASC build 6 `VALID`、`internalBuildState=IN_BETA_TESTING`；`asc_build_id` 改为直接输出 Delivery UUID。未提交审核。
- Mac App Store 流程改为复用 EasyRelease 固定 commit（ADR-0015）：本仓库 `Scripts/archive-mas.sh` / `Scripts/validate-mas.sh` 只保留项目参数映射，通用归档/校验下沉到 EasyRelease `apple-mas-archive` / `apple-mas-validate`；新增手动 `.github/workflows/mas-release.yml`（固定 commit，默认 `upload=false`、`submit=false`，提交需 `mac-app-store` Environment 审批）。2026-12-31 手动 workflow 验收（run 52934635683，`build_number=6`、`upload=false`）通过归档、Archive/pkg 本地校验与 `altool --validate-app`；清理后复验 run 52935575267 也通过；未上传、未送审。清理掉不再使用的 `release/apple-bundles.json` 与 `apple-profiles` 现场创建 profile 流程（Team API Key 无 Admin 权限，`POST /profiles` 403），改用仓库 secrets 注入证书与 `APPLE_MAS_PROFILE_BASE64` + automatic signing；CI 真实上传与 `asc-submit` 仍待授权/测试应用验证。
- Mac App Store 发布准备：新增 `Scripts/archive-mas.sh`（App Store 分发签名归档 + 导出 pkg）与 `Scripts/validate-mas.sh`（本地校验 Bundle ID、版本、架构、最低系统、Sandbox、签名身份、描述文件与 pkg 签名），以及 `make mas-archive` / `make mas-validate`。脚本不联网上传、不提交审核；商店侧 Validate 与上传仍需维护者授权。
- 公开隐私政策页 `site/privacy.html`，并在应用「设置 → 通用」增加隐私政策入口（Info.plist `GudengPrivacyPolicyURL`，只接受 HTTPS）。
- 新增 `Apps/Mac/PrivacyInfo.xcprivacy`：声明无跟踪、无数据收集，仅读取自身 UserDefaults；`ITSAppUsesNonExemptEncryption=false`。
- 新增 Mac App Store 运维文档：`docs/ops/mac-app-store-release.md`、`docs/ops/privacy-data-flow.md`、`docs/ops/mac-app-store-metadata.md`。

### 变更

- 2026-12-10 完成首个 Mac App Store 构建流程：本机归档、导出 pkg、维护者 Organizer Validate 与 Distribute App 上传（1.0.0 build 4，Bundle ID `com.easyindie.easyapiclock`）。TestFlight 构建已验证商店签名、规则缓存与更新成功、预览及立即停止、登录项注册注销、退出重启持久化；未提交审核，真实切换/Focus/睡眠/旧系统矩阵与商店截图待完成。
- 记录 macOS 27.2 上 AX 遍历触发的 SwiftUI 可访问性递归崩溃（`platform-validation.md`），作为 1.1.0 可访问性审计的待复核风险，不宣称可访问性通过。
- 商店构建完成 14:00 真实切换（强提醒）验证：14:00:00 首次投递，随后 10 次 30 秒重复至 14:05:00 停止；锁屏投递 `shouldPresent=true`、`hasSound=true`。设计文档同步改为「首次提醒 + 最多 10 次重复」。
- 商店构建完成勿扰、通知拒绝与睡眠/唤醒验证：勿扰下无横幅无声音（系统 delay delivery）；拒绝授权时预览不发送且提示未授权；睡眠 5 分钟后唤醒，进程未重启、无通知重放、规则保留。
- 商店构建完成重新登录验证：注销并重新登录后谷蹬由 launchd 自动启动（pid 76352、ppid=1、15:38:48），登录项注册生效；维护者决定保留「登录时启动」开启。
- 维护者授权完成 App Privacy、商店截图上传、元数据复核与提交审核；执行清单见 `docs/ops/mac-app-store-metadata.md`。
- 2026-12-10 补充 App Store 推广文本（80 字符）并通过官方 API 写入；可在不重新提审的情况下更新。
- 2026-12-10 销售范围移除欧盟/EEA 29 个地区（175→146），避免 DSA 交易商公开信息；中国大陆 ICP 备案号待取得后补充，不需要重新提审。
- 2026-12-10 修复安装名：`PRODUCT_NAME`/`CFBundleName` 改为「谷蹬」，build 5 安装为 `谷蹬.app` 并已通过 TestFlight 安装确认；撤回 build 4 并重新提交 build 5（`WAITING_FOR_REVIEW`）。
- 2026-12-10 因当前仅中文界面，销售范围收窄为仅中国大陆；后续支持多语言再扩展。AX 遍历可稳定复现 SwiftUI 可访问性崩溃，已记录为风险。
- 2026-12-10 16:36（北京时间）通过 App Store Connect 官方 API 提交 1.0.0 (4) 审核（`WAITING_FOR_REVIEW`）：元数据、4+、工具类别、审核联系人、2 张 2880×1800 截图、构建关联、CHN ¥1 与 175 个地区；发布方式为审核通过后手动发布。

### 修复

- 清理 GitHub Actions 可处理的告警：`Official pricing` 将 `actions/cache` 从 v4 升级到 v6，消除 Node.js 20 弃用注解；`CI gate` 在 workflow 被并发取消时跳过，避免旧运行因 canceled job 误报失败；同步更新 CI 文档。上游 EasyRelease 已发布 `apple-v0.11.4`（`65457ee7a33b5d50bf38d35cb7fa9a6b7c2334c3`），升级 `actions/checkout@v7`、`actions/upload-artifact@v7`、`actions/setup-java@v6`，修复无效 action icon，并将 Archive 缺失 profile 的预期提示降为普通输出；本仓库相关 workflow 与 `Scripts/easyrelease.sh` 固定提交已同步。

- Notarize preview workflow 改为从 `project.yml` 读取版本与构建号，不再硬编码 `1.0.0 (4)`；文档区分 EasyRelease workflow 固定提交与 kit_ref。

- 产品页截图更新为 TestFlight build 5（谷蹬.app）的真实主面板与设置面板；主导航移除重复的「隐私」入口；页脚改为单行三栏：品牌、居中说明、链接；移动端纵向排列并保持可换行，同时修正移动端 `.wrap` 的 `min()` 写法。

- 产品页导航移除重复的「隐私」锚点，只保留「隐私政策」页面入口；首页隐私段落与页脚链接不变。

- `validate-mas.sh` 按阶段校验签名：自动签名的 Archive 使用 Apple Development 与开发描述文件属正常，导出的 app/pkg 才强制 Apple Distribution 且无 `get-task-allow`；修正 entitlement 名称含点号时被 `plutil` keypath 误解析、可能静默读到空值的问题。
- `archive-mas.sh` 增加 `--export-only`，可复用已有 Archive 只做导出与复验。

### 规则

- 新增 2027 年法定节假日安排（国办发明电〔2026〕10号），日历文件统一为 `Rules/calendar-cn.json`，覆盖 2026-01-01 至 2027-12-31；规则包版本 `2026.11.30`。已安装用户在检查规则更新后自动获取，无需重装应用。
- 补充跨年、2027 春节连续谷期、单日假期、调休周末与覆盖终点测试；2028 年安排发布前覆盖外仍显示「规则待更新」。

## [1.0.0] - 2026-10-28

首个公开 MVP（仅 macOS）。iOS 交互设计与英文界面不在 MVP 范围，后续单独排期。

### 范围与平台

- 支持 macOS 13.0+，通用二进制（arm64 + x86_64）。
- 已验证设备：macOS 27.0.1 arm64、macOS 13.7.8 Intel；macOS 14/15 与 macOS 13 arm64 未实测，发布说明需如实标注。
- 通知能力受系统权限、专注模式、静音与睡眠策略限制；强提醒为有界重复通知，不保证穿透。
- 2026-10-28 发布正式 `v1.0.0`：Developer ID 签名、公证、staple、Gatekeeper 与 SHA-256/manifest 校验通过；正式包已安装到本机与 pro。

### 修复

- 修复 Release 构建在通知设置回调中触发 Swift 6 主线程隔离断言、导致启动崩溃的问题；改用 `UNUserNotificationCenter` 的 async 设置/请求 API，不再从后台回调读取。

### 变更

- 设置底部显示应用版本与构建号（如「谷蹬 1.0.0 (4)」），可选中复制，便于定位问题与确认包变化。
- 规则信息折叠行显示来源与规则包版本，展开后增加可复制的规则包版本行，便于确认当前使用内置还是已下载规则。
- 官方价格观察改为 ETag/Last-Modified 条件请求，并同时监测官方更新日志与 sitemap 新公告；首次运行建立基线，生效时间仍由维护者确认。

### Removed

- 删除旧的公开 Release `v0.1.0` 及其 tag；1.0.0 作为首个公开 MVP 发布，不提供旧数据迁移。

### Changed

- 工程标识从 LiangWen 统一为 Gudeng：SwiftPM 包/模块、Xcode 工程与 target、`gudeng-rules` CLI 全部改名。1.0.0 是首个公开 MVP，不保留旧键/旧目录迁移；Bundle ID 与 `lw.` 通知协议 ID 保持不变（ADR-0014）。
- 切换提醒文案精简为一眼可读：标题只保留「进入高峰 / 进入低价」，正文合并为「价格基准 · 持续时长」一行；中等提醒不再带副标题，强提醒只显示「持续提醒 · 可停止」。价格单位仍来自规则，不写死倍率。
- macOS 27 arm64 真机完成真实切换通知验收：中等横幅、强提醒 30 秒重复、「停止提醒」、退出后仍送达、重启不补发；声音实际听感、Focus/静音、睡眠唤醒与 macOS 13 arm64 仍待验证。
- 完成 EasyAPIClock 迁入 EasyIndie，配置规则源和 GitHub Pages 产品页；v0.1.0 曾通过 EasyRelease 发布 ad-hoc DMG，该 Release 与 tag 已删除。

- 修正提醒预览说明：中等强度显示一次、强提醒显示最多三次，关闭强度时提示先开启提醒；设置页提示与悬停说明使用同一份强度文案。
- Build2：原创时间环/谷口图标，主界面明确DeepSeek API峰谷价格提醒；蓝靛品牌、青绿/珊瑚状态色及可关闭的入场/数字/折叠/交互反馈，规则详情分层对齐。
- 新增官方HTTPS价格观察CI与10项离线测试：差异去重复核、维护者确认摘要/生效依据后生成完整单价候选，不自动合并或直接改价。

- 根据安装版截图增大菜单栏图标与状态文字间距；设置分组折叠改用短时淡入淡出，避免纵向位移动画与相邻内容叠影；自动更新最近尝试记录移至底部规则检查区域。
- 设置页底部最近自动检查时间改为左对齐，与检查更新按钮的起始边界统一。
- 调整按钮与最近自动检查时间的垂直留白，并缩小辅助文字字号，固定面板尺寸不变。
- 固定规则更新按钮行高度，使检查结果出现时不再增加折叠设置内容高度或触发滚动。
- 压缩设置页分隔线间距并增加底部内边距，让默认折叠内容完整落在固定滚动视口内。

- 设置分组标题改为整行热区、统一32pt折叠行；更新按钮和短结果同行，完整信息可查看详情。退出移到主面板齿轮旁的电源图标，统一分区间距并保持默认首屏完整。

- 修正主应用登录服务首次notFound被误判不可用，允许用户主动注册并保留真实错误；补充自动检查最近尝试时间、页面切换动效说明及通知呈现诊断。本地安装入口为应用程序中的谷蹬。

- 精确对齐补验：菜单栏圆形图标针对中文字形中心校正1pt；提醒强度和外观使用系统NSSegmentedControl薄适配器，以稳定实际边界实现右对齐，消除SwiftUI桥接布局框与绘制范围不一致。

- 设置收紧为核心提醒三行常驻、外观/通用/规则默认折叠，更新与退出入口并排；保留异常提示与展开滚动。

- 主面板以显式小时/分单位替代HH:mm，区分剩余时长与真实时刻；菜单栏保留原生SF Symbol排版信息并按文字基线对齐。

- 2026-10-26兼容验收：通用Release已在macOS13.7.8 Intel真机原生启动，菜单栏/设置基础AX路径可用；保留旧系统arm64、登录启动、通知与截图视觉限制。

- macOS部署目标降至13.0，界面观察桥接改为ObservableObject/@Published并独立订阅登录项；iOS保持17.0。新增73项测试中的观察回归及Release双架构/最低系统元数据校验，旧系统运行验收仍待完成。

- 抽出独立LiangWenRuntime与ClockSession，共享规则/提醒/偏好/更新业务流程；ClockModel仅做界面观察与文案适配。Core的网络获取改为显式注入，新增模块依赖边界校验。

- 菜单栏峰谷状态采用用户选定的SF Symbols实心圆上／下箭头，使用Semibold、橙／绿色，保持原占位宽度与峰／谷文字。

- 自动更新关闭或重新开启后，旧请求的失败反馈也会被丢弃，避免过时错误覆盖当前设置状态。

- 主面板辅助功能朗读统一使用可见倒计时的分钟向上取整与“即将切换”语义。

- 品牌更名为「谷蹬」，副标题为「DeepSeek API 峰谷钟点提醒」；峰谷状态改用「高峰 / 低价」等功能性称呼，不再使用人名式别称。

### Planned

- 真实设备通知矩阵补验（声音、Focus、静音、睡眠/唤醒、登录项与真人停止）
- 2027 年节假日日历（官方安排公布后）
- 英文界面
- iOS 交互设计与正式实现

### 2026-10-26 设计迭代

- 按 gudeng-design 重排主面板为固定 334×322pt，大号峰谷状态与倒计时，跨日切换显示日期。
- 设置原位切换，固定标题与内部滚动；新增持久化亮暗外观和动效偏好，尊重系统减少动态效果与减少透明度。
- 菜单栏峰谷图形与分钟精度更新，不足一分钟显示「即将切换」。
- 菜单栏图标、提醒预览、登录启动与自动更新规则开关已实现；实测范围与剩余平台验证见验收记录。

### 截图反馈优化

- 对齐设置页标签、分段控件与开关，消除显示模式标签挤压。
- 统一菜单栏与面板的分钟取整和临近切换提示。
- 将菜单栏峰谷图形改为原生图像，并细化主面板亮暗状态色。

### 验收问题修复

- 修复菜单栏面板中浅色 / 深色选项只改变选中值、未改变实际外观的问题；系统模式清除本地窗口覆盖。
- 本地 run-mac 在构建后重启相同路径的旧实例，防止旧进程造成验收结论失真。

### 设置能力补齐

- 新增独立提醒预览，明确测试文案、有界次数、立即停止与自动清理；权限不足如实反馈。
- Mac设置新增登录时启动，使用系统主应用登录项及真实审批/错误状态。
- 新增默认开启的自动规则更新开关，6小时尝试节流，关闭后忽略在途自动结果；手动更新保持可用。

### 设置详情页UI优化

- 统一分组、行高和控件对齐，压缩常驻说明，预览运行态明确显示立即停止。
- 规则信息可原位展开，版本保留在摘要中，异常和待启用提示始终可见。
- 明确固定标题与滚动内容的尺寸/裁切边界；实测确认标题几何固定，部分旧截图存在合成差异。

### 通知验收观测

- 增加仅Debug且显式开启时的预览通知诊断，记录系统实际pending/delivered与清理结果；Release不包含该观测代码。
- 当前Mac强提醒预览已实测三条投递上限、手动停止与收起面板清理，正式提醒待发送数量保持不变。

- 补充本机预览实测：中等单条、关闭禁用、正常退出与待发送时退出清理；测试后恢复原偏好。键盘复核受当前自动化焦点条件限制，未判通过。

- 补充自动更新长周期集成测试：七天固定时间模拟、关闭两天、跨实例重建、离线节流与坏清单回退；不访问真实网络。

## [0.1.1] - 2026-10-28

### Changed

- macOS 打包流程改为 Developer ID 签名、Apple 公证并 staple；0.1.1 尚未发布公开 Release。
- 将应用版本与 build 号传入 manifest，记录为 0.1.1 / 3。
- 将 Bundle ID 从 `app.liangwen.*` 更换为 `com.easyindie.easyapiclock` 系列，移除旧品牌标识。

## [Unreleased]

## [0.1.0] - 2026-10-23

首个开源工程脚手架。

### Added

- 纯 Swift `LiangWenCore`：价格规则、日期覆盖、北京时间价格引擎、下次真实切换计算、价格倍率推导。
- 2026 价格快照与 2026 年法定节假日日历（来源与核对日期见 `Rules/` 与文档）。
- 结构化规则包：`manifest.json` + 价格/日历/提醒策略，SHA-256 校验、语义校验、原子安装、未来生效的 pending 区。
- 提醒计划：关闭/中等/强，提前 5 分钟选项，确定性事件 ID，不补发历史通知，强提醒有界重复与停止操作。
- macOS 菜单栏应用：`MenuBarExtra` 状态栏、304pt 面板、内嵌设置、本地偏好、规则来源/版本/覆盖展示、检查更新入口。
- iOS 最小只读外壳，复用共享引擎；明确标注交互设计未确认。
- `liangwen-rules` CLI：规则包校验与 manifest 校验和重算。
- 56 个 Swift Testing 单元测试，覆盖时段边界、周末/节假日、跨日、覆盖过期、规则完整性、提醒计划与文案。
- XcodeGen 工程定义、Makefile、GitHub Actions CI、issue/PR 模板、安全与贡献文档。
- 固定 XcodeGen 2.46.0 的安装脚本（官方 release + SHA-256 校验）与 `make doctor` 工具链检查。
- GitHub `Rules` workflow：PR/主分支校验规则与测试，主分支通过后自动发布到 `rules` 分支；应用默认从该分支读取规则。
- `make rules-publish` / `make rules-publish-dry-run` 与合作式 `Scripts/publish-rules.sh`。
- `make package-mac`：Release 通用二进制、签名/公证校验、zip/dmg 与 SHA-256；默认 ad-hoc。
- `make serve-test-rules`：生成近期峰谷切换的临时规则包并启动 localhost 规则源，辅助真机通知验证。
- 手动 `Release` workflow：只产出 workflow artifact，不创建公开 Release。
- 规则/通知/刷新路径加入 OSLog 诊断（`subsystem:app.liangwen`），便于真机 A15 取证。
- `serve-test-rules --install-only`：任意一天验证规则安装/重复检查/离线回退，不影响价格时段。
- ad-hoc 构建使用独立 DerivedData，避免与未签名 Debug 产物混用导致签名失效。
- 公证支持 `NOTARY_KEYCHAIN_PROFILE`，凭据可存放在钥匙串而不写入仓库或日志。
- `package-mac` 改为先构建未签名产物、再手动 Developer ID 签名并加安全时间戳；修复 Xcode 默认 `--timestamp=none` 与 `pipefail` 下签名检查误判。
- 已生成 Developer ID 签名、带时间戳、通用二进制的 zip/dmg；`spctl` 仅因未公证拒绝。
- 新增 macOS AppIcon：深色圆角底、左橙右绿（峰/谷）、指针 09:00；10 个尺寸，`make icon` 可重建。
- README 加入真实主面板与设置页截图（截图机通知未授权，已如实说明）。
- 补充设置切换、提醒强度选择器与检查更新的显式 VoiceOver 标签。
- 面向 AI 代理的 `AGENTS.md` 与分主题架构文档。

### Known limitations

- 未公证；应用图标与 README 截图已完成。`make package-mac` 默认生成 ad-hoc 产物，仅用于本地验证。
- 规则源默认指向仓库 `rules` 分支；fork 需要同时修改 `project.yml` 与发布远端。只有 SHA-256 完整性校验，没有数字签名。
- 2026-10-24 在 macOS 27 完成界面、周末状态、规则更新/离线回退、退出、偏好持久化与通知授权拒绝路径；通知投递、强提醒、Focus/静音、睡眠唤醒、权限允许路径与 macOS 14/15 尚未验证。
- Developer ID 签名后通知授权仍为 denied；在 /Applications 启动也未出现权限弹窗。需公证/重启或清理系统通知状态后复测；不能据此判定通知实现失败。
- 公证凭据尚未配置；当前签名包 `spctl` 报 `Unnotarized Developer ID`。
- 强提醒使用重复通知，不是独立浮层，无法覆盖专注模式或静音。
- iOS 未设计，只有验证用外壳。
- 界面仅中文。
