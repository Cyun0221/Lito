# Repository Guidelines

本文件面向在 Lito 仓库中工作的 AI 代理（如 Codex）与协作者，补充 [CONTRIBUTING.md](CONTRIBUTING.md) 中的约定。完整贡献流程、Issue 规范与代码约定以 `CONTRIBUTING.md` 为准。

## 项目定位与结构

Lito 是一个用 ArkUI + ArkWeb 手写的 HarmonyOS（API 21 / HarmonyOS 7）手机浏览器壳，强调玻璃极简视觉与手势交互。

- `AppScope/`：应用级配置（bundleName、版本、名称与图标）。
- `entry/src/main/ets/entryability/`：EntryAbility，负责全屏窗口、系统栏与主题同步。
- `entry/src/main/ets/model/`：设计变量（`Tokens.ets`）、数据模型、URL 识别、错误文案与时间格式（`Models.ets`）。
- `entry/src/main/ets/components/`：自绘图标、壁纸背景、首页、底栏、地址/搜索面板、标签页总览、隐藏式标签扇。
- `entry/src/main/ets/pages/Index.ets`：浏览器主逻辑与覆盖层面板（较大，改动时优先抽组件，避免继续膨胀）。
- `entry/src/main/resources/`：字符串、颜色、图标、字标、网络配置。
- `preview/`：可交互 HTML 预览、预览截图与设计过程稿；`tools/`：截图、部署脚本与图标源文件。
- `CONTRIBUTING.md`：贡献指南；`README.md`：用户与开发文档。

## 构建、运行与验证

- 需要 DevEco Studio 6.0.1+、HarmonyOS SDK API 21；命令行构建需 DevEco 自带 JDK 21 与 Node，步骤见 `README.md` 的「构建与运行」。
- 预览截图：Node.js 20+ 与本机 Chrome，运行 `node tools/shoot.mjs`（必要时设置 `CHROME_PATH`）。
- **没有真机 / DevEco 构建环境时不要声称已完成真机验证**。涉及 ArkWeb、系统栏、手势、权限、标签扇等改动，应开 Draft PR 并写明已做的静态/离线检查与待真机验证的步骤，由维护者验证后再合并。
- 除非维护者明确要求，AI 代理不要直接合并 PR，也不要直接推送 `main`（仓库规则要求通过 PR）。
- AI 代理不得评论 `/merge`、添加 `merge-bot` 标签或通过其他方式触发 merge bot；合并决定必须由维护者在审阅/真机验证后亲自做出。

## 代码与设计约定

- **设计理念：如无必要，勿增实体。** 新增页面入口、组件、依赖、权限、状态或文案前先判断必要性；能复用或删除就不要新增。安全、隐私、无障碍与数据兼容属于必须保留的底线。
- 沿用现有目录与命名风格；ArkTS 保持显式类型，避免 `any` 等不兼容写法。
- 颜色、模糊、圆角等视觉变量统一走 `model/Tokens.ets`，不要新增硬编码颜色。
- 新增界面文案优先放入 `resources/*/element/string.json`。
- 不要新增静默 `catch`；非预期错误用 `hilog` 记录必要上下文，日志不包含完整 URL、标题或历史等隐私信息。
- 定时器、监听器、`motion` 订阅、`WebviewController` 等必须在 `onPageHide` / `aboutToDisappear` / `closeTab` 等路径清理。
- 不要随意放宽 `mixedMode`、`fileAccess`、`javaScriptAccess`、多窗口等 Web 安全配置；新增权限必须同步 `module.json5` 的 reason 与 README 的隐私说明。
- 保持本地优先：不引入账号、统计 SDK、广告、云同步或静默上传数据；修改 `preferences`（`fuguang_store`）数据结构时需兼容旧数据。
- 保持静默首页与玻璃极简风格；交互或视觉变更同步 `preview/index.html`，并重新生成截图。

## 提交与 Pull Request 规范

- 提交标题使用 `type(scope): description`（Conventional Commits），描述为简短英文祈使句；一次提交聚焦一个主题，重构与行为变更分开。
- PR 描述需说明改了什么、为什么改、验证方式与结果、未验证项、关联 Issue（如 `Closes #12`），UI 改动附浅色/深色截图。
- 分支保护要求所有改动通过 PR 合入 `main`；推送前从最新 `main` 切分支。
- 测试：优先为 `Models.ets` / `Tokens.ets` 中纯函数补单元测试；没有测试时在 PR 中写明手工验证步骤。

## AI 协助署名

由 Codex 等 AI 协助完成的提交，请保留人类提交者作为主要作者，并在提交信息末尾空一行后添加：

```text
Co-authored-by: Codex <noreply@openai.com>
```

- PR 描述中说明 AI 参与情况，以及已做检查和待真机验证的部分。
- 不重写已有历史提交；Squash merge 时确认合并提交保留该尾注。
