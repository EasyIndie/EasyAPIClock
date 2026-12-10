# 隐私数据流与 App Privacy 申报

核对：2026-12-10。范围：macOS 版谷蹬（`com.easyindie.easyapiclock`）。本文记录真实数据流，作为隐私政策、App Store Connect「App Privacy」问卷与审核备注的依据。任何实现变化（新增网络请求、统计、账号、SDK）都必须先更新本文再改问卷。

## 1. 结论

- 无账号、无 API Key、无分析 / 广告 / 崩溃统计 SDK、无自有服务器。
- 唯一的业务网络请求是规则包更新（GitHub 托管的静态文件）。
- 应用不读取用户的 DeepSeek 请求内容、不代理 API、不统计 Token 用量。
- 通知是 macOS 本地通知，不经过项目服务器。

## 2. 网络请求清单

| 触发 | 目标 | 内容 | 频率 / 控制 | 第三方 |
|---|---|---|---|---|
| 自动检查规则更新（默认开启） | `GudengRuleSourceBaseURL`，默认 `https://raw.githubusercontent.com/EasyIndie/EasyAPIClock/rules` | `manifest.json` 与其中列出的三个文件（`pricing.json`、`calendar-cn.json`、`reminder-policy.json`）；仅常规 HTTP 头 | 每 6 小时最多一次，可关闭 | GitHub（Microsoft）记录基础设施日志 |
| 手动「检查规则更新」 | 同上 | 同上 | 用户点击 | 同上 |
| 点击来源 / 隐私政策链接 | 浏览器打开外部页面 | 由浏览器发起，应用不附加数据 | 用户点击 | 对应站点 |

不存在的请求：无遥测、无心跳、无账号登录、无价格查询代理、无通知回传。应用不请求设备标识、通讯录、位置、剪贴板、屏幕内容或键击。

## 3. 本地数据

| 数据 | 位置 | 用途 | 删除方式 |
|---|---|---|---|
| 偏好（强度、提前提醒、外观、动效、自动更新、登录启动） | 沙盒容器 UserDefaults | 保持用户选择 | 删除容器或重置偏好 |
| 规则缓存与 pending 规则 | 容器内 `Application Support/Gudeng/Rules` | 离线可用、未来生效 | 删除容器 |
| 通知排程与送达记录 | 系统通知中心 | 提醒与「停止提醒」 | 系统通知设置 / 关闭提醒 |
| 日志 | 系统统一日志（`os.Logger`） | 诊断通知与更新失败 | 系统日志策略 |

沙盒容器通常在 `~/Library/Containers/com.easyindie.easyapiclock`。应用不把以上数据上传到任何服务器。

## 4. App Store Connect「App Privacy」建议答案

按 Apple 的定义判断（数据离开设备并由开发者或第三方收集用于分析、广告、功能等）：

- **Data Collection：No, we do not collect data from this app.**
  - 规则包请求是获取静态内容，不是把用户数据发送给开发者；请求日志由 GitHub 作为托管方按自身政策处理，应用不附加任何用户数据。
- **Tracking：No**（`PrivacyInfo.xcprivacy` 中 `NSPrivacyTracking=false`，无跟踪域名）。
- **Third-Party SDKs：无**（没有接入任何第三方 SDK，因此不需要第三方隐私清单）。
- **Data linked to the user：无**；**Data used for tracking：无**。

填写前需维护者按最终构建再核对一次；如果未来加入崩溃收集、统计或账号，本答案必须改变，不得沿用「无账号所以无数据」的推断。

2026-12-10 维护者已在 App Store Connect 新版「App 隐私」页面发布：隐私政策 URL 已填，「产品页面预览」显示「未收集数据」，数据类型为「未从此 App 中收集数据」；「用户隐私选择网址」留空（应用无账号、无用户数据选择）。新版界面把旧版的数据类型/跟踪/SDK 问卷合并为数据类型选择；选择「未收集数据」即不涉及跟踪，也没有第三方 SDK 需要申报。`PrivacyInfo.xcprivacy` 仍随包声明无跟踪、无收集。

## 5. PrivacyInfo.xcprivacy

本轮新增 `Apps/Mac/PrivacyInfo.xcprivacy`，随应用包分发：

- `NSPrivacyTracking=false`，`NSPrivacyTrackingDomains` 为空。
- `NSPrivacyCollectedDataTypes` 为空（不收集）。
- `NSPrivacyAccessedAPITypes` 声明 `UserDefaults`（原因 `CA92.1`：应用读取自身偏好）。

说明：Apple 的 required-reason API 强制平台列表不包含 macOS；该文件的作用是明确声明无跟踪、无收集，并让 iOS 目标未来上架时有统一来源。若后续使用文件时间戳、磁盘空间等 API，需按实际用途补充原因代码。运行时没有加入统计、A/B 或实验框架。

## 6. 审核备注用说明

- 应用是菜单栏工具（`LSUIElement=true`），没有常驻主窗口；点击菜单栏图标展开面板，右下角齿轮进入设置，power 图标退出。
- 规则更新只下载经过 manifest、SHA-256 与语义校验的声明式 JSON（价格、节假日、提醒策略），不下载脚本或可执行代码，不改变应用功能；客户端程序更新由商店分发。
- 通知授权被拒绝时，价格状态与面板仍可用；强提醒为有界重复通知，可停止。
- 登录时启动默认不注册，只有用户主动开启后才通过 `SMAppService.mainApp` 注册。
- 隐私政策：`https://easyindie.github.io/EasyAPIClock/privacy.html`；应用内设置「通用 → 隐私政策」打开同一页面。

## 7. 变更检查表

- [ ] 新增任何网络请求：更新第 2 节、隐私政策页与 `docs/ops/mac-app-store-metadata.md` 的审核备注。
- [ ] 新增任何 SDK / 统计：重新填写 App Privacy，评估 required-reason 清单与第三方隐私清单。
- [ ] 修改本地数据位置或格式：更新第 3 节与隐私政策的删除说明。
- [ ] 发布前重跑 `make mas-validate`，确认 `PrivacyInfo.xcprivacy` 在包内且格式有效。
