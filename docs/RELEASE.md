# 发布与分发指南

本文说明如何为 Lito 打发布包、提交 AppGallery Connect（AGC）内测/公开上架，以及通过 GitHub Releases 向开发者分发签名 HAP。具体平台要求会变化，操作时请以 DevEco Studio 与 AppGallery Connect 当前页面提示为准。

---

## 1. 发布前检查清单

- [ ] 合入 P0/P1 修复（新窗口处理、系统栏、preferences 校验、安全配置、SSL/权限/深链等）
- [ ] 真机回归：首页手势、搜索/地址栏、常去、标签页、标签扇、历史、设置持久化、错误页、系统返回键
- [ ] 更新版本：`AppScope/app.json5` 的 `versionCode` 与 `versionName` 同步递增
- [ ] 更新 `CHANGELOG.md` / Release Notes（功能、修复、已知限制）
- [ ] `PRIVACY.md` 与实际行为一致；清除 Cookie / 缓存 / 网页数据的说明同步
- [ ] 检查 `build-profile.json5` 中的 `targetSdkVersion` / `compatibleSdkVersion` 与声明支持设备一致
- [ ] 检查 `module.json5` 权限与 `reason` 文案；不新增未说明权限
- [ ] 确认没有提交任何签名材料、密码、`local.properties`、构建产物

---

## 2. 签名配置

1. 在 DevEco Studio 中生成密钥与 CSR（`Build > Generate Key and CSR`），妥善备份 `.p12` 与密码。
2. 在 AppGallery Connect 创建/进入应用，申请**发布证书**与 **Release Profile**，上传 CSR 得到 `.cer` 与 `.p7b`。
3. 在 DevEco `File > Project Structure > Signing Configs` 配置 release 签名（或手动配置 `build-profile.json5` 的本地签名，注意不要提交含个人路径/密码的配置）。
4. 确认 `.gitignore` 已忽略 `*.p12`、`*.p7b`、`*.cer`、`*.csr`、`*.key`、`*.keystore`、`*.jks`。

> 不要在 Issue、PR、聊天或 Release 附件中上传私钥、签名密码或带凭据的 Profile。

---

## 3. 构建发布产物

### 本地安装用 HAP（调试/尝鲜）

在 DevEco Studio 中构建，或使用 README 的 `assembleHap` 命令行：

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1
```

安装到已连接设备：

```powershell
hdc install -r entry\build\default\outputs\default\entry-default-signed.hap
```

### 应用市场提交用 `.app`

AppGallery Connect 提交使用 DevEco 构建的 `.app` 包：

- DevEco Studio：`Build > Build Hap(s)/APP(s) > Build APP(s)`（选择 release 构建）
- 产物为包含 HAP 的 `.app` 包，具体输出路径以 DevEco 构建输出为准
- 上传前确认已使用发布证书/Release Profile 签名，且版本号高于上一版

---

## 4. 发布到 AppGallery Connect

### 4.1 创建应用

- 应用名称：Lito（如名称被占用需调整）
- 包名（bundleName）：`com.cyun.fuguang`（沿用现有包名以保留升级签名与本地数据兼容）
- 类别按 AGC 实际可选项选择；浏览器/工具类目如要求额外资质，以 AGC 页面提示为准

### 4.2 内测（推荐先做）

1. 在 AGC 应用下进入测试/内测相关页面，创建内测版本并上传 release `.app`
2. 填写测试说明：首页手势（下滑搜索、上滑常去、长按更多、双击标签、左右滑切标签）、网页边缘按住 0.8s 标签扇、设置持久化
3. 添加测试用户/生成邀请链接，收集真机兼容、崩溃与权限反馈
4. 修复问题后逐步扩大测试范围

### 4.3 公开上架前确认

以 AGC 当前要求为准，通常需要关注：

- 隐私政策链接（在线版：<https://cyun0221.github.io/lito/privacy/>，与仓库根目录 `PRIVACY.md` 保持同步）与数据收集声明
- App 备案、软著/电子版权等合规材料
- 权限使用说明（尤其 `DETECT_GESTURE` 动作识别；README 与隐私政策已有说明）
- 明文 HTTP、搜索源（Google/DuckDuckGo 等）与浏览器类目审核要求
- 审核测试步骤与测试账号（本项目无账号，写清无需登录即可测试核心功能）

---

## 5. 通过 GitHub Releases 向开发者分发（可选）

- **不要把 HAP 提交进 git**：仓库 `tools/check-repo.mjs` 会拒绝已跟踪的 `*.hap` 及超过 2 MB 的已跟踪文件。
- 在 GitHub 创建与版本号一致的 Tag（如 `v1.0.0`），发布 Release，附件包含：
  - 已签名的 `lito-v1.0.0-harmonyos7.hap`（仅在确认签名允许公开分发/侧载时提供）
  - `SHA256SUMS.txt`（对安装包计算 SHA-256）
  - 源码自动生成 zip/tar.gz
- Release 说明写清：
  - 支持系统版本（如 HarmonyOS 7 / API 21，当前兼容范围见 `build-profile.json5`）
  - 安装方式：`hdc install -r xxx.hap`，以及是否需要开发者模式/设备白名单
  - 兼容性、已知问题、校验值
- 国内访问 GitHub 较慢时，可在 Gitee / GitCode 的 Release 同步上传相同附件；不要把网盘作为唯一分发渠道。
- 调试证书/设备白名单 Profile 生成的包只适合已登记设备，不适合公开发布。

---

## 6. 发布后

- 更新 README 的下载、在线预览与常见问题链接
- 在 GitHub Release / 应用市场同步更新说明
- 记录反馈 Issue 并在下一版本修复；不要将用户本地数据或签名凭据附在公开 Issue 中
