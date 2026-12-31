# ADR-0015：Mac App Store 归档/校验复用 EasyRelease

- 状态：已接受
- 日期：2026-12-31
- 依据：issue #44 要求将 Mac App Store 归档、校验、导出与上传流程下沉为 EasyRelease 可复用 workflow；#19 的商店流程仍保留人工闸门。

## 背景

本仓库原先通过 `Scripts/archive-mas.sh` 与 `Scripts/validate-mas.sh` 实现 MAS 归档/校验，脚本内包含 Bundle ID、最低系统、内置规则文件和 entitlements 等本产品常量，也包含通用能力（Apple Distribution 签名、Profile 校验、sandbox 检查、pkg 校验、`get-task-allow`、架构检查）。其他 EasyIndie 仓库已有独立的 App Store 上传/Profile 能力，但缺少通用的 MAS 归档与本地校验链路，容易复制粘贴或各自实现。

## 决策

通用能力下沉到 `EasyIndie/EasyRelease`，业务仓库只保留产品配置：

- EasyRelease 新增：
  - `apple-mas-archive`：导入 Apple Distribution / Mac Installer Distribution 证书，归档、导出 `.pkg`，并调用本地校验；自动 provisioning 或 manual profile 均支持。
  - `apple-mas-validate`：本地校验 `.app` / `.xcarchive` / `.pkg`，参数化 Bundle ID、版本、build、最低 macOS、架构、必需 entitlements、必需包内文件、profile 要求。
  - `.github/workflows/mas-release.yml`：独立于 `apple-release.yml` 的 reusable workflow；默认只归档/校验，`upload=false`，`submit=false`。
  - 复用并加强已有能力：`apple-mas-pkg` 支持直接注入证书；`apple-upload` 输出 Delivery/Request UUID；`apple-store` 支持按版本/build 过滤并输出 build id；新增受控 `asc-submit`（默认关闭）。
- 本仓库保留/调整：
  - `Scripts/easyrelease.sh`：按固定 commit 获取 EasyRelease。
  - `Scripts/archive-mas.sh` / `Scripts/validate-mas.sh`：只做本仓库参数映射的薄封装，不再包含通用校验/归档逻辑。
  - `.github/workflows/mas-release.yml`：手动触发调用 EasyRelease reusable workflow，固定 commit；`upload` 默认 false；使用仓库 secrets 注入 MAS 证书、Apple Development 证书与 `APPLE_MAS_PROFILE_BASE64`，以 `signing_style: automatic` 归档。
  - 不再保留 `release/apple-bundles.json` 与 `apple-profiles` 现场创建 profile 流程：当前 Team API Key 无 Admin 权限，`POST /profiles` 返回 403；profile 由维护者提前生成并以 secret 注入。
- `submit` 必须同时满足 `submit=true` 与 `mac-app-store` Environment 审批；App Privacy、合规问卷、价格/地区仍为人工步骤，不由 workflow 自动填写。

## 不在范围

- 不把 MAS 与 Developer ID 公证流程合并在同一个 workflow。
- 不保存证书、私钥、API Key 到仓库；CI 使用组织/仓库 secrets。
- 不默认上传或自动提交审核。
- 不承诺全自动上架；中国大陆 ICP 等区域合规保持人工确认。

## 后果

- 其他仓库可通过 `EasyIndie/EasyRelease/.github/workflows/mas-release.yml` 复用归档/校验/上传，无需复制脚本；产品差异只在 scheme、entitlements、profile 配置和校验参数。
- EasyRelease 不包含 `com.easyindie.easyapiclock`、`Rules/manifest.json` 等产品常量。
- `make mas-archive` / `make mas-validate` 仍可用，但实际逻辑来自固定的 EasyRelease commit；升级需更新 `Scripts/easyrelease.sh` 与 workflow 的固定 SHA。
- CI 真实归档/上传需要仓库或组织的 Apple Distribution、Mac Installer Distribution 与 ASC 凭据；`asc-submit` 尚未在真实 ASC 上验证，默认保持关闭。

## 验证

- 本地用 EasyRelease action 对 EasyAPIClock 1.0.0 完成 Archive → 导出 `.pkg` → Archive/pkg 双阶段校验（未上传）；`make test-mas-scripts` 检查脚本语法。
- EasyRelease 本地 selftest 30 项通过，含新 action dry-run 与失败路径。
- 2026-12-31 CI 手动 workflow 验收（[run 52934635683](https://github.com/EasyIndie/EasyAPIClock/actions/runs/52934635683)，`upload=false`、`submit=false`、`build_number=6`）：归档、Archive/pkg 本地校验、`altool --validate-app` 全部通过。
- 2026-12-31 真实上传（[run 52941922413](https://github.com/EasyIndie/EasyAPIClock/actions/runs/52941922413)，`upload=true`、`submit=false`、`build_number=6）：上传成功，Delivery/ASC build `875b0193-5085-4fa8-bdb4-4f8dfd8bc201`，ASC `VALID`、内部 `IN_BETA_TESTING`；本机 TestFlight 已安装 `/Applications/谷蹬.app` 1.0.0 (6)，含 `_MASReceipt`、TestFlight 签名与预期包内容。未提交审核。
- `asc-submit` 只读 dry-run 对当前 `WAITING_FOR_REVIEW` 版本返回 `already-active` 且无写入；真实创建新 submission 仍待下一版本/审核结果验证。`mac-app-store` Environment 已配置 Required reviewers。
