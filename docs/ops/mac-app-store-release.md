# Mac App Store 发布手册

跟踪 issue #19。核对：2026-12-10。本文是**仓库侧可执行部分**的说明；商店侧动作（创建应用记录、上传构建、提交审核）必须由维护者用有权限的 Apple 账号手动完成。

范围约束：

- 保留现有 GitHub Release（Developer ID + 公证 + ZIP/DMG）流程，不改 GudengCore / GudengRuntime / GudengKit 的分层。
- 不新增与上架无关的产品功能；不为了审核增加常驻主窗口。
- **没有维护者明确授权时，不上传构建、不提交审核、不创建 App Store Connect 记录、不修改 Apple 账号配置。** 本仓库脚本本身不联网上传。

## 1. 现状（2026-12-10）

| 项目 | 状态 | 证据 / 待办 |
|---|---|---|
| 菜单栏产品形态 | 可保留 | `MenuBarExtra` + `LSUIElement=true`；审核备注说明无常驻主窗口 |
| App Sandbox | 已启用 | `Apps/Mac/GudengMac.entitlements`；归档脚本与校验脚本会断言 |
| 网络客户端权限 | 已启用 | 仅规则包 HTTPS 请求 |
| 本地通知 | 已实现 | `UserNotificationScheduler`；沙盒签名构建的通知矩阵仍待实测 |
| 登录时启动 | 已实现 | `SMAppService.mainApp`，仅用户主动开启后注册 |
| 规则更新内容 | 声明式数据 | 有限 JSON + manifest + SHA-256；无脚本、无远程代码 |
| 商店构建流程 | 本机 + EasyRelease | 2026-12-10 本机归档/导出通过；2026-12-31 起本地脚本改为委托 EasyRelease `apple-mas-archive` / `apple-mas-validate`，并新增手动复用 workflow `mas-release.yml` |
| 商店实际归档 / Validate | 已完成（维护者） | 2026-12-10 维护者在本机 Xcode Organizer 对 1.0.0 (4) 完成 Validate App 并 Distribute App 上传到 App Store Connect；未附 Apple 原始输出，警告需后续补记 |
| 送审 | 已提交 | 2026-12-10 16:36 提交 1.0.0 (4)；因安装名显示 `GudengMac`，21:39 撤回 build 4 并重新提交 build 5（`3308dcb8-d986-40cc-b24d-60fa6b6b118b`），状态 `WAITING_FOR_REVIEW`。截图、元数据、价格（基准 CHN ¥1）与地区通过官方 API/网页完成；销售范围仅中国大陆（1 个地区；先只上架中国区），DSA 非交易商；中国大陆 ICP 备案号待取得后填入 |
| 后续构建 | 已上传 / TestFlight | 2026-12-31 通过复用 workflow 上传 1.0.0 build 6（Delivery/ASC build `875b0193-5085-4fa8-bdb4-4f8dfd8bc201`），`VALID`、内部 `IN_BETA_TESTING`；本机 TestFlight 已安装 `/Applications/谷蹬.app` 1.0.0 (6)，未关联到当前审核版本 |
| 隐私政策 | 本轮新增 | `site/privacy.html`（公开页面）+ 应用内「通用 → 隐私政策」入口 |
| PrivacyInfo.xcprivacy | 本轮新增 | 无跟踪、无数据收集声明；macOS 当前不强制 required-reason 清单 |
| App Privacy 问卷 | 草稿 | 见 `docs/ops/privacy-data-flow.md`，需按真实数据流复核后填写 |
| 商店素材 / 元数据 | 草稿 | 见 `docs/ops/mac-app-store-metadata.md`；截图仍需真实设备制作 |
| 沙盒运行时矩阵 | 已完成（除标注项） | TestFlight 构建已验证规则缓存/更新成功与失败、预览与立即停止、14:00 强提醒、勿扰、通知拒绝、睡眠/唤醒、退出重启、登录项注册/注销与重新登录自动启动；macOS 13–15、Intel 真机与坏包回退待执行 |

## 2. 阶段 0：前置条件（人工）

- [ ] 确认 Apple Developer Program 团队可用，并有 App Store Connect 的 App Manager 权限。
- [ ] 在开发者账号中确认/注册 `com.easyindie.easyapiclock`，上传首个构建后不得再改。
- [ ] 确认应用名称「谷蹬」、SKU、主语言（简体中文）、销售地区与版权信息。
- [ ] 确认提交用 Mac 与 Xcode 版本；记录可用的 Apple silicon / Intel 验证设备。

Bundle ID 上传后不可更改。若需换团队或换 ID，必须在**首次上传前**完成，并同步 `project.yml`、文档与本手册。

## 3. 阶段 1：归档与导出

### 3.1 前置

```bash
make doctor
make check                      # 规则 + 测试 + 格式 + 双端构建
security find-identity -v -p codesigning   # 需要 Apple Distribution 证书
```

在 Xcode 中打开 `GudengClock.xcodeproj`，为 `GudengMac` 选择团队并确认 **Automatically manage signing**；或者在命令行提供团队：

```bash
DEVELOPMENT_TEAM=ABCDE12345 make mas-archive
```

`Scripts/archive-mas.sh` 会把本仓库的 scheme、entitlements、Bundle ID 与校验参数传给固定 commit 的 EasyRelease `apple-mas-archive`；它只做本仓库参数映射，不再包含通用归档/校验逻辑。流程会：

1. 校验项目、Xcode 与 Apple Distribution 证书存在（缺证书直接失败，不降级为 ad-hoc）。
2. 以 Release、`generic/platform=macOS`、`arm64 + x86_64`、自动签名归档到 `.build/MAS/谷蹬.xcarchive`。
3. 调用 `Scripts/validate-mas.sh` 做本地校验（见 3.3）。
4. 生成 `ExportOptions-app-store.plist`（`method=app-store-connect`、自动签名、团队 ID），导出到 `.build/MAS/export/谷蹬.pkg`。
5. 再次校验导出的 pkg。

只归档、不导出：`MAS_SKIP_EXPORT=1 DEVELOPMENT_TEAM=... make mas-archive`。
复用已有 Archive 只做导出与复验：`DEVELOPMENT_TEAM=... Scripts/archive-mas.sh --export-only`。
旧版 Xcode 导出方法名不同：`MAS_EXPORT_METHOD=app-store DEVELOPMENT_TEAM=... make mas-archive`。

自动签名的签名阶段差异（2026-12-10 实测）：Archive 用 **Apple Development** 证书与开发描述文件签名，`-exportArchive` 时才重签为 **Apple Distribution** 并嵌入商店描述文件。校验脚本按阶段判断：Archive 允许开发签名 + `get-task-allow`（仅警告），导出的 app/pkg 必须无 `get-task-allow` 且为分发签名。

脚本**不会**上传、提交审核或创建 App Store Connect 记录。

### 3.2 与站外发布渠道隔离

| 渠道 | 签名 | 产物 | 入口 |
|---|---|---|---|
| 站外 | Developer ID Application + 公证 | zip / dmg | `make package-mac` / `make package-mac-notarized` |
| 商店 | Apple Distribution + 商店描述文件 | `.xcarchive` / `.pkg` | `make mas-archive` |

两者不共用产物、不共用导出配置。商店版本不包含任何应用自更新机制；规则包是内容数据更新，客户端程序更新只通过商店。

### 3.3 本地校验

```bash
make mas-validate MAS_ARTIFACT=.build/MAS/export/谷蹬.pkg
Scripts/validate-mas.sh .build/MAS/谷蹬.xcarchive
```

校验项：Bundle ID、版本 / 纯数字构建号、最低系统 13.0、`LSUIElement`、类别、出口合规声明、arm64 + x86_64、内置 `Rules/manifest.json`、`PrivacyInfo.xcprivacy`、`codesign --verify --deep --strict`、分发签名身份、App Sandbox、网络客户端权限、无 `get-task-allow`、描述文件团队 / application-identifier / 到期时间、pkg 不是 Developer ID Installer 签名。

本脚本只做本地静态检查：不联网、不访问 App Store Connect，也不能替代 Apple 的 Validate。TestFlight 安装的构建由 Apple 重签为 `TestFlight Beta Distribution`，脚本与正式商店构建一样接受该身份；正式 App Store 构建为 `Apple Distribution`。

2026-12-10 首次本机实测（未上传、未 Validate）：`make mas-archive` 归档成功；Archive 校验通过（Apple Development、通用二进制、Sandbox、网络权限、无 `get-task-allow`）；`--export-only` 导出 `.build/MAS/export/谷蹬.pkg` 并通过分发签名、描述文件与 pkg 签名校验。导出时 Xcode 自动创建了 `Mac Team Store Provisioning Profile: com.easyindie.easyapiclock`，到期 2027-10-22。

### 3.4 商店侧 Validate（人工，需授权）

- 方式 A：Xcode → Window → Organizer → 选中 Archive → **Validate App**（需要账号已登录）。
- 方式 B：Transporter.app 拖入 `.pkg` 并点击 **Verify**。
- 处理全部阻断错误；警告需逐条记录判断理由。

## 3.5 手动 CI workflow（EasyRelease 复用）

`.github/workflows/mas-release.yml` 是 `workflow_dispatch` 手动入口，调用固定 commit 的
`EasyIndie/EasyRelease/.github/workflows/mas-release.yml`（独立于 Developer ID 发布 workflow）。

- `upload` 默认 `false`：仍然执行归档、导出 pkg、本地校验与 `altool --validate-app`；勾选 `true` 才会 `--upload-app`。
- `submit` 默认 `false`：只有勾选且 `mac-app-store` GitHub Environment 的 Required reviewers 批准后，才会运行
  `asc-submit`；不会自动提交审核。
- 归档使用仓库 secret 注入的 Apple Distribution / Mac Installer Distribution / Apple Development 证书，
  以及 `APPLE_MAS_PROFILE_BASE64`（`MAC_APP_STORE` `.provisionprofile`）；`signing_style: automatic`
  让 Xcode 用 Apple Development + 本机 profile 归档，导出阶段再用 Apple Distribution + Mac Installer
  Distribution 重签 pkg。`apple-profiles` 不能在当前 Team API Key（无 Admin 权限，`POST /profiles` 返回 403）
  下现场创建 profile，因此不使用 `profile_config`。
- 校验参数集中在本仓库 workflow/脚本：Bundle ID、`com.apple.security.app-sandbox` 与
  `com.apple.security.network.client`、内置 `Rules/manifest.json`、`PrivacyInfo.xcprivacy`、最低 macOS 13.0、
  `arm64 + x86_64`、导出 pkg 必须带 embedded profile。
- 需要的 secrets：仓库级 `APPLE_DISTRIBUTION_P12_BASE64` / `APPLE_DISTRIBUTION_P12_PASSWORD`、
  `APPLE_MAC_INSTALLER_P12_BASE64` / `APPLE_MAC_INSTALLER_P12_PASSWORD`、
  `APPLE_DEVELOPMENT_P12_BASE64` / `APPLE_DEVELOPMENT_P12_PASSWORD`、`APPLE_MAS_PROFILE_BASE64`；
  组织级 `APPLE_ASC_API_KEY_ID` / `APPLE_ASC_ISSUER_ID` / `APPLE_ASC_API_KEY`、`APPLE_TEAM_ID`。
- 本地仍可用 `DEVELOPMENT_TEAM=... make mas-archive` / `make mas-validate MAS_ARTIFACT=...`；脚本只是
  EasyRelease 的薄封装（`Scripts/easyrelease.sh` 固定 commit）。
- 上传前把 `CURRENT_PROJECT_VERSION` 增加到尚未上传的构建号；当前 `project.yml` 已准备为 `7`（build 5、6 已上传）；workflow 也支持 dispatch 时临时覆盖 `version` / `build_number`，但发布前必须回写 `project.yml` 与文档保持一致。

**验收记录（2026-12-31）：** 手动触发 `mas-release.yml` 运行
[52934635683](https://github.com/EasyIndie/EasyAPIClock/actions/runs/52934635683)（`upload=false`、
`submit=false`、`build_number=6`）：EasyRelease 归档成功，Archive 本地校验通过，导出 `谷蹬.pkg`
并通过 pkg 内 app 校验；`altool --validate-app` 返回 `No errors validating archive`；`mas / submit`
按预期跳过。本次未上传构建、未提交审核。清理 `apple-bundles.json` / 未使用 entitlements 参数后，
再次运行 [52935575267](https://github.com/EasyIndie/EasyAPIClock/actions/runs/52935575267) 复验通过
（仍为 `upload=false`、`submit=false`）。

**真实上传验收（2026-12-31）：** 手动触发 [52941922413](https://github.com/EasyIndie/EasyAPIClock/actions/runs/52941922413)
（`upload=true`、`submit=false`、`version=1.0.0`、`build_number=6`）：
- Archive、pkg 校验与 `altool --validate-app` 通过后，`altool --upload-app` 成功（`No errors uploading`），
  Delivery UUID `875b0193-5085-4fa8-bdb4-4f8dfd8bc201`。
- App Store Connect 查询：build 6（`875b0193-5085-4fa8-bdb4-4f8dfd8bc201`）状态 `VALID`，
  `internalBuildState=IN_BETA_TESTING`、`externalBuildState=READY_FOR_BETA_SUBMISSION`；
  `mas / submit` 按预期跳过，未提交审核。
- 上传后立即查询 builds 会因处理延迟为空，因此 EasyRelease `asc_build_id` 输出改为直接使用
  altool Delivery UUID（实测与 ASC build id 一致）。
- TestFlight 实际安装：2026-12-31 本机 `/Applications/谷蹬.app` 已确认为 1.0.0 (6)，`TestFlight Beta Distribution` 签名、含 `_MASReceipt`、进程运行中；包内 `Rules/manifest.json`（bundle 2026.11.30）与 `PrivacyInfo.xcprivacy` 存在，entitlements 含 app-sandbox/network.client。

仓库 Environment `mac-app-store` 已配置 Required reviewers（`wangzhizhou`）；`submit=true` 需要该 Environment 审批后才会执行 `submit` job。App Privacy、年龄分级、出口合规、价格/地区仍按第 2/4 节人工确认。`asc-submit` 已通过当前 `WAITING_FOR_REVIEW` 版本的只读 dry-run 与不重复提交检查（返回 `already-active`，无写入）；真实创建新 submission 仍待下一版本/审核结果验证，保持默认关闭。

## 4. 阶段 2：隐私与审核边界

- 数据流与 App Privacy 答案：`docs/ops/privacy-data-flow.md`。
- 公开政策页：`site/privacy.html` → `https://easyindie.github.io/EasyAPIClock/privacy.html`（Pages workflow 部署）。
- 应用内入口：设置 →「通用」→「隐私政策」，URL 来自 Info.plist 的 `GudengPrivacyPolicyURL`（只接受 HTTPS，未配置时显示「隐私政策地址未配置」，不静默隐藏）。
- 规则更新说明（供审核备注使用）：更新内容仅为价格、日期与提醒策略三类声明式 JSON；客户端校验 manifest、SHA-256 与字段语义后才替换，失败回退旧版本；不接受远程脚本、表达式或可执行代码；不通过更新增加新功能或绕过审核。

## 5. 阶段 3：沙盒签名构建的运行时验收（待执行）

必须在**商店签名**构建上逐项记录（通过 / 受限 / 失败 + 证据），不能用 ad-hoc 或 Developer ID 构建替代：

- [ ] 沙盒容器内规则缓存、偏好与规则下载的读写。
- [ ] 规则更新成功 / 失败 / 超时 / 校验失败回退。
- [ ] 通知授权允许与拒绝、真实切换提醒、强提醒停止、关闭面板、退出应用、重启不补发。
- [ ] 专注模式、静音、睡眠 / 唤醒行为（不承诺穿透系统策略）。
- [ ] 登录时启动仅用户开启后注册、关闭后注销、重新登录生效。
- [ ] macOS 13 及当前支持的 macOS 版本；Apple silicon 与 Intel（若继续通用二进制）。
- [ ] 崩溃、日志、网络失败提示与权限拒绝后的降级体验。

未完成的项继续如实标注，不写成已通过。记录位置：`docs/ops/platform-validation.md`。

## 6. 阶段 4：素材与元数据

清单与可直接粘贴的文案：`docs/ops/mac-app-store-metadata.md`。要点：

- 截图 16:10，1280×800 / 1440×900 / 2560×1600 / 2880×1800，PNG 无 alpha，至少 1 张、至多 10 张；必须展示真实菜单栏与面板，不伪造功能。
- 334×322pt 面板截图不能直接当商店截图，需要放在合规画布中并保留真实菜单栏。
- 支持 URL、营销 URL、版权、类别、年龄分级、出口合规问答与审核备注全部填齐。

## 7. 阶段 5：上传、TestFlight 与送审（人工，需授权）

1. ~~Xcode Organizer 上传，或 Transporter 上传 `.pkg`。~~ 2026-12-10 维护者已通过 Organizer 上传 1.0.0 (4)。
2. 在 App Store Connect 等待处理完成，处理所有错误与重要警告（待记录）。
3. 通过 TestFlight 安装商店构建，按阶段 3 清单验收。
4. 复核隐私信息、截图、描述、审核备注、定价与销售地区。
5. 确认发布方式（审核通过后手动发布或自动发布）。
6. **由维护者明确确认后**提交 App Review。

首个商店构建记录（2026-12-10，维护者操作）：

| 项目 | 值 |
|---|---|
| 版本 / 构建号 | 1.0.0 (4) → 1.0.0 (5) |
| 改名说明 | build 4 的 `PRODUCT_NAME=GudengMac`，安装为 `GudengMac.app`；build 5 改为 `谷蹬.app`，并撤回 build 4 重新提交 |
| Archive | `.build/MAS/谷蹬.xcarchive`（Apple Development，Team 2N62934Y28，universal） |
| 导出包 | build 4：`.build/MAS/export/GudengMac.pkg`，SHA-256 `1f62d099…`（已撤回）；build 5：`.build/MAS/export/谷蹬.pkg`，SHA-256 `0f25a74804546bbbd6323c741d889bd732b3b98d550789941b71924a1549c51c` |
| 提交 | build 5 submission `3308dcb8-d986-40cc-b24d-60fa6b6b118b`，`WAITING_FOR_REVIEW` |
| 签名 | `3rd Party Mac Developer Installer: Zhizhou Wang (2N62934Y28)`；app 为 Apple Distribution |
| 描述文件 | `Mac Team Store Provisioning Profile: com.easyindie.easyapiclock`（2027-10-22 到期） |
| 商店侧 | Organizer Validate + Distribute App 上传完成；处理结果与警告待补记 |

后续每次上传必须递增 `CURRENT_PROJECT_VERSION`（build 5 与 build 6 已上传，下一个至少为 `7`），且不得覆盖已上传构建。

本仓库现在提供手动 `mas-release.yml`（默认 `upload=false`、`submit=false`，提交需 Environment 审批），不再是自动上传或自动送审；正式发布与区域合规仍由维护者确认。

维护者已明确授权 App Privacy 填写、商店截图上传、元数据复核与提交审核；实际操作仍需 App Store Connect 登录或 API 凭据。

## 8. 回滚

- 商店版本：在 App Store Connect 停止分发当前版本并提交修复构建；版本号必须递增，不能覆盖已上传的构建。
- 规则包：按 `docs/ops/rule-update-runbook.md` 发布修正版本；商店更新不能用于紧急修正规则，规则仍由规则包渠道处理。

## 9. 参考

- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)
- [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [App privacy details](https://developer.apple.com/app-store/app-privacy-details/)
- [Privacy manifest files](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)
- [Distribute an app through the App Store](https://help.apple.com/xcode/mac/current/en.lproj/dev31de635e5.html)
