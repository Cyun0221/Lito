# 贡献指南 · Contributing to Lito

感谢你对 Lito 感兴趣！无论是修 Bug、做优化、补文档还是改进预览，都欢迎参与。

参与本项目即表示你同意：你的贡献将以 [MIT License](LICENSE) 授权给项目，并遵守下方的行为准则。提交前请先花几分钟读完本指南。

---

## 目录

- [先聊再做](#先聊再做)
- [环境准备](#环境准备)
- [如何提 Issue](#如何提-issue)
- [开发流程与分支](#开发流程与分支)
- [提交信息规范](#提交信息规范)
- [如何提 PR](#如何提-pr)
- [代码与设计约定](#代码与设计约定)
- [测试与验证](#测试与验证)
- [文档、预览与资源](#文档预览与资源)
- [安全与隐私](#安全与隐私)
- [行为准则](#行为准则)

---

## 先聊再做

- **先搜索**：提 Issue 或写代码前，先搜索现有 Issue（含已关闭）和 PR，避免重复。
- **小改动直接 PR**：拼写修正、文档补充、局部性能优化可以直接提 PR。
- **大改动先开 Issue**：新功能、交互/视觉改动、较大重构，建议先开 Issue 对齐范围和方案，避免做完后方向不一致。
- **一个 Issue / PR 只做一件事**：便于评审、回滚和回溯。如果发现多个问题，请拆成多个 Issue / PR。

---

## 环境准备

### 应用构建与运行

- **DevEco Studio 6.0.1** 或兼容版本
- **HarmonyOS SDK API 21**（HarmonyOS 7），`targetSdkVersion / compatibleSdkVersion` 见 `build-profile.json5`
- 真机调试建议使用 HarmonyOS 7 手机；「智感握姿」需要 API 20+ 且设备支持 `SystemCapability.MultimodalAwareness.Motion`
- 命令行构建使用 DevEco 自带的 **JDK 21**（`$DEVECO/jbr`）和 Node，完整命令见 [README 的「构建与运行」](README.md#构建与运行)

> 不要提交签名证书、密码、`local.properties`、个人路径等本地信息。

### 预览与截图

- Node.js 20+
- 本机 Chrome（非默认路径时设置 `CHROME_PATH`）
- 重新生成预览截图：

```powershell
node tools/shoot.mjs
```

---

## 如何提 Issue

在 GitHub 新建 Issue 时，优先选择仓库提供的 **Bug 报告** 或 **功能建议 / 任务** 模板；模板字段与下方要求一致。

### 提之前

1. 搜索是否已有相同或相近的 Issue。
2. 确认问题在当前 `main` 分支仍然存在。
3. 选择正确的类型（Bug / Task / Feature）与标签（如 `bug`、`enhancement`、`accessibility`、`documentation`、`good first issue`）。

### 优先级说明

标题建议以优先级前缀开头，例如 `[P1] xxx`：

| 优先级 | 适用情况 |
|---|---|
| **P0** | 崩溃、安全问题、数据损坏/丢失、核心功能完全不可用 |
| **P1** | 明显体验问题、性能问题、重要能力缺失、较严重的兼容问题 |
| **P2** | 一般优化、重构、可访问性、国际化、文档与工程化 |

### Bug Issue 需要包含

- **环境**：设备型号、HarmonyOS 版本 / API、DevEco Studio 版本、debug 还是 release
- **复现步骤**：1、2、3……尽量最小化
- **期望结果 / 实际结果**
- **复现频率**：必现 / 偶现（约几次）
- **证据**：日志（`hdc hilog`，请脱敏）、截图或录屏
- **相关位置**（如果知道）：文件路径与大致行号

### Task / Feature Issue 需要包含

- **背景 / 现状**：现在是什么行为，为什么不合理
- **目标**：希望达到什么效果
- **建议方案**（可选）：实现思路、涉及文件、可能的取舍
- **验收标准**：怎样算完成（可勾选的清单最好）
- 涉及 UI 的可以附 mockup、参考截图或预览参数

### 注意

- 一个 Issue 只描述一个独立问题。
- 不要贴出签名文件、账号信息、完整隐私 URL、历史记录等敏感内容。
- 维护者可能会调整优先级、合并重复项或关闭与项目方向不符的 Issue。

---

## 开发流程与分支

### 1. 同步主分支

```bash
git clone https://github.com/Cyun0221/Lito.git
cd Lito
git checkout main
git pull --ff-only origin main
```

如果你没有仓库写权限，请先 Fork 再在 Fork 上开发；有写权限的协作者也建议通过新分支 + PR 合并。

### 2. 创建分支

从最新的 `main` 切出功能分支，不要直接在 `main` 上开发：

```bash
git checkout -b fix/12-new-window
```

分支命名建议使用 `类型/简短描述`（英文、kebab-case，可带 Issue 编号）：

- `feat/` 新功能
- `fix/` Bug 修复
- `perf/` 性能优化
- `refactor/` 重构
- `docs/` 文档
- `test/` 测试
- `chore/` 构建、脚本、配置等

### 3. 开发与提交

- 保持改动聚焦，不要混入无关格式化或顺手重构。
- 提交前本地构建并验证（见[测试与验证](#测试与验证)）。
- 经常同步 `main`，减少冲突：

```bash
git fetch origin
git rebase origin/main
```

### 4. 推送与发起 PR

```bash
git push -u origin fix/12-new-window
```

然后在 GitHub 上向 `main` 分支发起 Pull Request。

---

## 提交信息规范

推荐使用 [Conventional Commits](https://www.conventionalcommits.org/)：

```text
<type>(<scope>): <subject>
```

- `type` 常用：`feat`、`fix`、`docs`、`style`、`refactor`、`perf`、`test`、`build`、`chore`、`revert`
- `scope` 可选，例如：`web`、`tabs`、`tab-fan`、`ui`、`tokens`、`models`、`preview`、`tools`、`docs`
- `subject` 简洁描述做了什么，推荐英文祈使句，句末不加句号
- 需要时在正文说明「为什么改」和「怎么验证」，破坏性变更写 `BREAKING CHANGE:`

示例：

```text
docs: add MIT license and live preview link
fix(web): handle onWindowNew via setWebController
perf(tab-fan): cache fan spots during touch move
refactor(index): extract shared sheet container
```

> 一个提交尽量只做一件事；重构与行为变更尽量分开提交，方便评审与回溯。

### AI 协助与共同作者署名

由 AI（如 Codex）协助完成的提交，请保留人类提交者作为主要作者，并在提交信息末尾空一行后添加共同作者尾注：

```text
Co-authored-by: Codex <noreply@openai.com>
```

示例：

```text
docs: add contribution guide

Co-authored-by: Codex <noreply@openai.com>
```

- AI 协助提交的 PR 请在描述中写清已完成的检查和尚未验证的部分，方便评审与真机验证；在本仓库工作的 AI 代理也请先阅读根目录的 [AGENTS.md](AGENTS.md)。
- 不需要重写已有历史提交来补署名，只对新增提交生效。
- 使用 Squash merge 时请确认合并提交中保留该尾注。

---

## 如何提 PR

创建 PR 时请使用仓库的 PR 模板填写描述（改动内容、验证方式、未验证项、数据影响与 AI 协助说明）。

### PR 标题与描述

- 标题遵循提交信息规范，例如 `fix(tabs): clean up retry timers on close`。
- 描述中说明：
  - **改了什么 / 为什么改**（关联 Issue：`Closes #12` 或 `Refs #12`）
  - **怎么验证的**：设备 / API 版本、构建方式、测试结果；没验证的部分请明确说明
  - **UI 改动**：附改动前后截图或录屏，涉及主题的请覆盖浅色 / 深色
  - **数据或行为变更**：是否影响已有 `preferences` 数据、是否需要迁移
- 工作未完成时可以先提 Draft PR，完成后转正式并请求评审。

### 提交前检查清单

- [ ] 只包含本次主题相关的改动，没有无关文件/格式化
- [ ] 本地构建通过（DevEco 或 README 中的 `assembleHap` 命令）
- [ ] 在真机 / 模拟器 / 预览中验证了改动，并在 PR 中写明范围
- [ ] 涉及 UI 时检查了浅色 / 深色、强调色、壁纸、模糊开关等组合
- [ ] 没有提交签名证书、密码、`local.properties`、个人路径或敏感日志
- [ ] 没有新增未说明的权限、统计、广告或数据上传
- [ ] 新增/修改文案、资源、预览截图已同步（如适用）
- [ ] 如修改了 `preview/`，已运行 `node tools/shoot.mjs` 更新截图
- [ ] 由 AI 协助的提交已在提交信息末尾添加 `Co-authored-by: Codex <noreply@openai.com>`

### 评审与合并

- 维护者会进行评审，请耐心回应评论，必要时补充说明或修改代码。
- 评审通过后通常以 **Squash merge** 合并到 `main`，并删除已合并分支。
- 合并后如果需要，可以继续在 Issue 中反馈后续问题。

### Merge bot（维护者可选）

维护者在本地完成审阅和真机验证后，可以用下面任意一种方式触发 merge bot：

- 在 PR 评论中发送 `/merge`（需完全匹配）
- 给 PR 添加 `merge-bot` 标签（首次使用需先在仓库 Labels 中创建该标签）

merge bot 会再次校验：操作者是仓库 owner、PR 为 OPEN 且非 Draft、目标分支为 `main`、无 `do-not-merge` 标签、无冲突、PR 标题符合 Conventional Commits、必需 CI 检查（`Unit tests & repo checks`、`PR title`）全部通过。校验通过后以 Squash merge 合并、保留 PR/提交中的关闭关键词与 `Co-authored-by` 尾注、删除分支，并触发一次 `main` 的 CI；失败时只在 PR 评论说明原因，不会合并。

> 非 owner 的评论/标签会被忽略；AI 代理不得触发 `/merge`、添加 `merge-bot` 标签或自行合并 PR。

---

## 代码与设计约定

整体遵循 **如无必要，勿增实体**：新增入口、组件、依赖、权限、状态或文案前先判断是否必要，优先复用或删除而不是叠加；安全、隐私、无障碍与数据兼容不因极简而妥协。

### ArkTS / ArkUI

- 沿用现有目录结构：`entry/src/main/ets/{entryability,model,components,pages}`；新增文件前先看是否已有可复用的模块。
- 遵循 ArkTS 类型要求：显式类型、避免 `any` / 动态属性访问等不兼容写法，保持与现有代码风格一致。
- 保持 `Index.ets` 现有分层逐步演进；新增独立面板/组件优先新建组件文件，而不是继续堆进主页面（见 Issue #9）。
- 视觉变量统一走 `model/Tokens.ets`：
  - 颜色、模糊、圆角、玻璃透明度等都从 `Tokens` 读取，**不要新增硬编码颜色**（见 Issue #31）。
  - 改整体风格优先改 `buildTokens()` / `WALLPAPER_DEFS` / `ACCENT_DEFS`。
- 文案：新增界面文案优先放入 `resources/*/element/string.json`，避免继续硬编码中文（见 Issue #14）。
- 异常处理：不要新增静默 `catch`；非预期错误用 `hilog` 记录必要上下文（见 Issue #11）。日志中不要输出完整 URL、标题、历史记录等隐私信息。
- 生命周期：新增的定时器、监听器、`motion` 订阅、`WebviewController` 等必须在 `onPageHide` / `aboutToDisappear` / `closeTab` 等路径清理，避免泄漏。
- 状态与渲染：避免在 `build()` 中做重计算或副作用；`ForEach` 使用稳定 key；大数组/热点触摸路径避免重复排序和临时对象分配。
- 图标：`components/Icons.ets` 为 24×24 用户坐标手绘 `Path`，保持 `vp2px` 缩放逻辑；纯图标按钮请补充无障碍文本。

### Web 能力与隐私

- 不要随意放宽 Web 安全配置（`mixedMode`、`fileAccess`、`javaScriptAccess`、多窗口等）；如确实需要，请在 PR 说明原因与风险。
- 新增权限必须在 `module.json5` 写明 `reason`，并同步更新 README 的「权限与隐私」说明。
- 项目坚持本地优先：不引入账号系统、统计 SDK、广告、云同步或静默上传用户数据。
- 偏好数据存储在 `preferences` 的 `fuguang_store` 中。修改字段/序列化方式时请保持对旧数据的兼容，必要时增加版本号与迁移逻辑（见 Issue #4、#39）。

### UI / 交互

- 保持 Lito 的玻璃极简风格：静默首页、搜索框下方无提示文字、不增加常驻装饰元素。
- 涉及交互的改动请同时验证：
  - 首页手势（下滑搜索、上滑常去、长按更多、双击标签页、左右滑切标签）
  - 标签扇（左右手、按住 0.8s、短按取消、拖选、点击「全部」、首次提示）
  - 覆盖层面板的打开 / 返回键 / 点空白关闭 / 转场
  - 主题、强调色、壁纸、模糊强度、圆角滑块等外观设置
- `preview/index.html` 是可交互设计预览，交互或视觉变更应与应用实现保持一致，并更新对应截图。

---

## 测试与验证

仓库已有基于 Vitest 的纯函数单测与 GitHub Actions CI；提交代码前至少完成以下验证：

### 应用侧

1. 使用 DevEco Studio 构建运行，或按 README 的命令行方式执行 `assembleHap`。
   - 签名相关报错请确认使用 DevEco 自带的 JDK 21（`$DEVECO/jbr`）。
2. 在真机或模拟器上走一遍受影响流程与核心流程：首页、搜索、常去、标签页、标签扇、菜单、历史、设置持久化、错误页、系统返回键等。
3. 如果只验证了预览页或模拟器，请在 PR 中明确说明，以及哪些场景尚未在真机验证（尤其是手势、智感握姿、ArkWeb 新窗口、权限等）。

### 预览侧

修改 `preview/index.html` 或视觉资源后运行：

```powershell
node tools/shoot.mjs
```

确认 `preview/shots/` 截图更新正确，并避免引入过大的未压缩 PNG。

### 单元测试与 CI 检查

需要 Node.js 20+（不依赖 HarmonyOS SDK），在仓库根目录运行：

```powershell
npm ci
npm test
npm run check:repo
npm run check:scripts
```

- `tests/` 下为 `model/Models.ets`、`model/Tokens.ets` 的纯函数单测（URL 识别与规范化、颜色/对比度计算、时间格式、错误码文案等）；新增行为请补充对应测试。
- `npm run check:repo` 会校验所有 `.json` / `.json5` 配置可解析、没有误提交证书/构建产物/大文件。
- `npm run check:scripts` 会校验 `tools/*.mjs` 语法。
- GitHub Actions 会在 PR 和 push 到 `main` 时自动运行上述检查，并校验 PR 标题符合 Conventional Commits。
- 完整 HarmonyOS 构建与真机验证仍需 DevEco Studio / 真机，CI 不替代真机验证。

---

## 文档、预览与资源

- README、CONTRIBUTING 等文档请保持与代码一致；修改构建命令、权限、行为或目录结构时请同步更新。
- 预览截图由 `tools/shoot.mjs` 生成；新增/修改截图请保持尺寸统一（390×844 @2x），并尽量压缩体积。
- 不要提交构建产物（`build/`、`*.hap`）、`local.properties`、Chrome 临时 profile 等。
- 引入第三方字体、图片、代码或素材前，请确认许可证兼容并注明来源。

---

## 安全与隐私

- **不要公开披露安全漏洞细节**：如果发现可能被利用的安全问题（例如任意页面权限绕过、恶意深链、证书校验、外部链接处理等），请先通过 GitHub 私下联系维护者 [@Cyun0221](https://github.com/Cyun0221)，不要在公开 Issue 中贴出利用细节；报告范围与流程见 [SECURITY.md](SECURITY.md)。
- 不要在 Issue / PR / 日志中暴露签名凭据、设备敏感信息或他人隐私数据。

---

## 行为准则

- 尊重每一位参与者，围绕代码和问题讨论，不对人进行人身攻击、骚扰或歧视。
- 接受建设性的评审意见；评审者对事不对人，贡献者也可礼貌地提出不同看法。
- 不发垃圾信息、广告或与项目无关的内容。
- 维护者可能会关闭重复、跑题或不符项目方向的 Issue / PR，并尽量说明原因。

---

## 许可证

Lito 使用 [MIT License](LICENSE)。提交贡献即表示你同意你的贡献以相同许可证发布。
