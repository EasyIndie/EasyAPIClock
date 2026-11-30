# 规则与数据

规则是 **声明式 JSON**，不是远程代码。应用把「价格」「日期」「提醒策略」分成三个文件，用 `manifest.json` 绑成一套完整规则包。

## 目录

```
Rules/
  manifest.json          清单：文件、校验和、版本、发布/生效时间
  pricing.json           峰期窗口、模型、计费项、来源
  calendar-cn.json       日期覆盖、法定节假日、调休上班日
  reminder-policy.json   默认强度、提前偏移、强提醒参数、声音
```

同一套文件会以 folder reference 原样复制进 macOS/iOS app bundle；运行时从 `Bundle.main/Rules/` 读取。

## manifest.json

```json
{
  "schemaVersion": 1,
  "bundleVersion": "2026.11.30",
  "publishedAt": "2026-11-30T17:00:00+08:00",
  "effectiveFrom": "2026-11-30T00:00:00+08:00",
  "files": {
    "pricing": "pricing.json",
    "calendar": "calendar-cn.json",
    "reminderPolicy": "reminder-policy.json"
  },
  "sha256": {
    "pricing": "…",
    "calendar": "…",
    "reminderPolicy": "…"
  },
  "notes": "维护者备注，可选"
}
```

| 字段 | 约束 |
|---|---|
| `schemaVersion` | 当前只支持 `1` |
| `bundleVersion` | 非空；建议日期式，便于排序与展示 |
| `publishedAt` | 发布时间；更新服务仅在它 **严格晚于** 当前版本时安装 |
| `effectiveFrom` | 生效时间；晚于当前时刻则进入 pending，不提前启用 |
| `files` | 恰好三个文件名；不得包含路径、`..`、隐藏文件或非 `[A-Za-z0-9._-]` 字符 |
| `sha256` | 三个文件的十六进制 SHA-256；大小写不敏感 |

## pricing.json

```json
{
  "schemaVersion": 1,
  "version": "2026.10.23",
  "effectiveFrom": "2026-10-23T00:00:00+08:00",
  "source": {
    "name": "DeepSeek API Docs · 模型 & 价格",
    "url": "https://api-docs.deepseek.com/zh-cn/quick_start/pricing/",
    "checkedAt": "2026-10-23T10:00:00+08:00"
  },
  "timeZone": "Asia/Shanghai",
  "currency": "CNY",
  "unit": "perMillionTokens",
  "weeklyPeakWindows": [
    { "weekday": 1, "start": "09:00", "end": "12:00" },
    { "weekday": 1, "start": "14:00", "end": "18:00" }
  ],
  "models": [
    {
      "id": "deepseek-flash",
      "displayName": "deepseek-flash",
      "tiers": [
        { "id": "inputCacheHit", "label": "输入（缓存命中）", "valley": "0.02", "peak": "0.04" }
      ]
    }
  ],
  "notes": ["Search / Fetch 独立计费，不包含在内。"]
}
```

- `weekday` 使用 ISO 编号：周一 = 1 … 周日 = 7。当前校验只允许 **1–5**；周末固定为谷。
- `start` / `end` 是左闭右开区间；`"24:00"` 只能作为结束时间。
- 金额使用 **字符串**，避免二进制浮点改变发布价格；解码也接受 JSON 数字（手工 fixture 用）。
- `models` 至少一项；`tiers` 至少一项；至少一个 `valley > 0` 才能推导倍率。
- `timeZone` 必须为 `Asia/Shanghai`。

## calendar-cn.json

```json
{
  "schemaVersion": 1,
  "version": "2027.1",
  "timeZone": "Asia/Shanghai",
  "source": {
    "name": "国务院办公厅关于2027年部分节假日安排的通知（国办发明电〔2026〕10号）",
    "url": "https://www.gov.cn/zhengce/content/202611/content_7085101.htm",
    "checkedAt": "2026-11-30T17:00:00+08:00"
  },
  "coverage": { "from": "2026-01-01", "through": "2027-12-31" },
  "holidays": [
    { "name": "国庆节", "from": "2026-10-01", "through": "2026-10-07" },
    { "name": "春节", "from": "2027-02-05", "through": "2027-02-13" }
  ],
  "makeupWorkdays": ["2026-10-10", "2027-02-14"],
  "notes": ["调休上班的周末仍视为谷期。"]
}
```

- `coverage` 含首尾。超出范围的 **工作日** 无法确认；周末仍可确认为谷。
- `holidays` 必须落在 coverage 内、互不重叠、单项不超过 62 天。
- `makeupWorkdays` 仅作记录。DeepSeek 官方文字把「周末」整体定义为谷，因此补班周末 **不改为峰**；这是有意的产品决策，见 [ADR-0003](../adr/0003-holiday-calendar.md)。
- 一个日历文件可以包含多个年度（当前 `calendar-cn.json` 覆盖 2026–2027）。新增年度时扩展 `coverage.through` 并追加该年 `holidays` / `makeupWorkdays`，同时更新 `source` 与 `source.checkedAt`；不要用未发布的安排延长覆盖。
- 覆盖终点之后的工作日显示「规则待更新」，不要为了“看起来完整”而继续延长 coverage。

## reminder-policy.json

```json
{
  "schemaVersion": 1,
  "version": "2026.1",
  "defaultIntensity": "medium",
  "advanceOptionsSeconds": [300],
  "strongRepeatIntervalSeconds": 30,
  "strongMaxRepeats": 10,
  "soundEnabled": true,
  "notes": ["强提醒受系统通知权限、专注模式与静音影响。"]
}
```

- `advanceOptionsSeconds`：升序、去重、每项 60–7200 秒；首版只取第一项作为提前提醒偏移。
- `strongRepeatIntervalSeconds`：10–600 秒。
- `strongMaxRepeats`：1–60 次，且总时长不得超过 30 分钟。
- `soundEnabled`：中等与强提醒是否使用系统默认声音。

## 校验清单

`RuleValidator` 与 `RuleBundleLoader` 会拒绝：

- 不支持的 `schemaVersion`；空版本号。
- 时区不是 `Asia/Shanghai`，或价格/日历时区不一致。
- 峰期窗口 `weekday` 不在 1–5、`start >= end`、重叠、开始时间为 24:00。
- 模型/计费项为空、id 重复、单价为负、全部谷期单价为 0。
- 覆盖范围颠倒、早于 2000 年。
- 节假日为空名、起止颠倒、超出覆盖、相互重叠、超过 62 天。
- 调休上班日重复或超出覆盖。
- 提前偏移越界/重复/未升序；强提醒参数越界或总时长超过 30 分钟。
- 缺少文件、包含未声明文件、文件名不安全、SHA-256 不匹配、JSON 解析失败。

错误会聚合成 `RuleValidationError`，不会部分安装。

## 生命周期

```
内置 Rules/（app bundle）
        │ 仅当没有有效已安装版本
        ▼
Application Support/Gudeng/Rules/active/     ← 已安装、当前有效
Application Support/Gudeng/Rules/pending/    ← 已校验、尚未到 effectiveFrom
```

- `RuleRepository.active(at:)`：
  1. 若 pending 到期，先提升为 active；
  2. 尝试加载 active；成功则使用；
  3. 失败则加载内置；记录 `installedError` 供设置展示；
  4. 内置也失败属于打包缺陷，触发 `preconditionFailure`（CI 会拦截）。
- `install`：
  1. 在 `staging-<UUID>/` 写入 manifest 与三个文件；
  2. 用完整 loader 复验 staging；
  3. 删除旧目标目录并移入 staging；
  4. 安装 active 时清掉 pending。
- 这是 **暂存后替换**，不是数据库级事务。删除与移动之间有一个极短窗口；崩溃时最多回退到内置规则，不会使用半套数据。

## 远程更新流程

```
GET <base>/manifest.json
  ├─ 解析失败 / schema 不支持 ──> 失败，保留旧规则
  ├─ publishedAt <= 当前 ──────> 无更新
  └─ 更新
       ├─ 对每个 files.* 检查安全文件名
       ├─ GET <base>/<file>
       ├─ SHA-256 + 语义校验（RuleBundleLoader）
       ├─ effectiveFrom <= now ? active : pending
       └─ 重新计算并替换提醒计划
```

- 客户端只按 manifest 中的文件名下载，不硬编码日历文件名；已安装的 1.0.0 可直接获取包含 2027 日历的 `2026.11.30` 规则包，无需重装应用。
- 只允许 HTTPS；仅 `localhost` / `127.0.0.1` 允许 HTTP 开发。
- 默认 base URL：`https://raw.githubusercontent.com/EasyIndie/EasyAPIClock/rules`。
- `URLSession` 使用 `reloadIgnoringLocalCacheData` 并发送 `Cache-Control: no-cache`。
- 无数字签名。SHA-256 只能防止传输损坏/意外编辑，不能防止控制更新源的人发布恶意规则。见 [ADR-0004](../adr/0004-rule-bundles.md)。
- 不跟随任何远程脚本；JSON 只被解码为有限结构。

## 失败模式

| 情况 | 结果 |
|---|---|
| 更新源未配置（fork 未改 URL） | 使用内置/已安装规则；设置显示「未配置更新源」 |
| `rules` 分支未发布 / manifest 404 | 保留旧规则；显示失败原因 |
| raw CDN 仍缓存旧 manifest | 可能暂时看不到新版本；稍后重试 |
| manifest 404/超时/坏 JSON | 保留旧规则；显示失败原因 |
| 校验和不匹配 | 整包拒绝；保留旧规则 |
| 文件名含路径 | 整包拒绝，不发起文件下载 |
| 未来 `effectiveFrom` | 安装到 pending；设置显示待启用版本 |
| 已安装规则损坏 | 回退内置；设置显示错误 |
| 日期覆盖过期 | 状态未知/切换未确认；暂停价格提醒 |
| 规则倍率不一致 | 不显示统一倍率，只显示峰/谷 |

## 维护与回滚

更新流程见 [`../ops/rule-update-runbook.md`](../ops/rule-update-runbook.md)。

本地回滚：

```bash
# 沙盒应用
rm -rf ~/Library/Containers/com.easyindie.easyapiclock/Data/Library/Application\ Support/Gudeng/Rules/active
# 非沙盒开发构建
rm -rf ~/Library/Application\ Support/Gudeng/Rules/active
```

删除后应用会回退到内置规则（可能是旧版本）。远程回滚的正确方式是发布一个 `publishedAt` 更新、内容修正的规则包，而不是让旧包“降级”。

## 托管与发布（当前实现）

本项目不依赖额外托管，直接使用仓库：

```
main/Rules/                 唯一数据源（可评审的规则改动）
        │  PR / push 触发 Rules workflow
        │  validate + tests
        ▼
rules 分支（生成物）         规则文件位于分支根目录
        │
        ▼
https://raw.githubusercontent.com/EasyIndie/EasyAPIClock/rules
```

- `.github/workflows/rules.yml`：
  - PR / 主分支涉及 `Rules/**`、`GudengCore` 或发布脚本时，先跑 `make validate-rules` 与 `make test`。
  - 只有主分支校验通过后，`publish` job 才运行 `Scripts/publish-rules.sh`。
- `Scripts/publish-rules.sh`：
  - 再次校验规则包；
  - 要求新的 `publishedAt` **严格晚于** `rules` 分支当前值；完全相同视为已发布，更旧直接失败；
  - 用 orphan 快照把 `Rules/` 内容放到分支根目录，强制推送；
  - 推送后回读 `manifest.json` 校验版本。
- `rules` 分支是生成物，**不要手工编辑**；主分支保留规则变更历史。
- 应用默认 base URL 写在 `project.yml` 的 `GudengRuleSourceBaseURL`；fork 时必须同时改这里和 workflow 的发布远端。
- 公开仓库的标准 GitHub Actions 免费；仓库转私有后 raw 需要认证，当前客户端不支持。
- raw CDN 可能缓存数分钟；不要假设合并后客户端立即看到新版本。

本地发布（仅维护者）：

```bash
make rules-publish-dry-run   # 校验 + 检查 publishedAt，不推送
make rules-publish           # 校验 + 推送到 rules 分支
```

回滚：

- 正确的回滚是**发布一个内容修正、`publishedAt` 更新的新包**；客户端不会降级安装更旧的包。
- 本地可删除 active 目录回退到内置规则（见上节）。
- 不要手工修改或回退 `rules` 分支；force-push 会被下一次发布覆盖。

发布前在测试设备上走一次「成功更新 + 坏包回退 + 未来生效」三条路径。

自动更新的请求结果与开关代次绑定：请求期间关闭或重新开启自动更新后，旧请求无论成功或失败都不再写入规则或失败反馈；请求尝试时间仍保留，避免反复切换绕过节流。手动检查失败仍正常展示。

## 已安装规则的存储位置

下载并校验后的规则保存在 `Application Support/Gudeng/Rules/active`（待生效在 `pending`）。MVP 未发布，首版直接使用该目录，不保留旧目录迁移；内置规则始终作为回退。详见 [ADR-0014](../adr/0014-engineering-identity-gudeng.md)。
