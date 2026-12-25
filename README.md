# Lito · 玻璃极简的鸿蒙浏览器壳

**简体中文** | [English](README.en.md)

**一块会呼吸的玻璃，和藏起来的手势。**

Lito 是一个用 **ArkUI + ArkWeb** 从零手写的 **HarmonyOS 7（纯血鸿蒙）** 手机浏览器壳：把地址栏、快捷入口、标签管理和设置都收进毛玻璃与手势里，让首页安静到只剩壁纸、一个纯英文字标和一条搜索框。

> A glass-minimal HarmonyOS browser shell built with ArkUI + ArkWeb.
>
> 目标系统：HarmonyOS 7 / API 21 起 · 构建环境：DevEco Studio 6.0.1 · 第一版公开快照 v1.0.0

### 👉 [访问 Lito 官网](https://cyun0221.github.io/lito/) · [在线试用可交互预览](https://cyun0221.github.io/lito/preview/)

不用装手机，浏览器直接打开：**https://cyun0221.github.io/lito/preview/**

---

## 设计理念

**如无必要，勿增实体。**

Lito 用这条原则约束每一个界面元素、手势、权限与依赖：

- **界面**：默认只保留壁纸、字标和一个搜索框；其余入口藏在手势与覆盖层里，不增加常驻按钮、提示文字或装饰。
- **功能**：没有账号、云同步、统计与广告；不增加没有明确场景的开关和设置项，新增前先问「删掉会损失什么」。
- **实现**：优先复用 ArkUI + ArkWeb 现有能力与已有模型 / 组件，不引入不必要的第三方依赖、抽象层或状态；能删的代码优先删掉。
- **不可省略的底线**：安全防护、隐私默认、无障碍可用性、数据兼容与必要的错误处理不因极简而妥协。

---

## 界面预览

以下截图来自仓库里的可交互预览 `preview/index.html`（不是真机实拍）：

<table width="100%">
  <tr>
    <td align="center" width="25%"><img src="preview/shots/home.png" width="100%" alt="静默首页"><br><sub><b>静默首页</b>：壁纸 + LITO 字标 + 唯一搜索框，没有提示文字</sub></td>
    <td align="center" width="25%"><img src="preview/shots/omnibox-empty.png" width="100%" alt="空搜索面板"><br><sub><b>下拉 / 点按搜索</b>：顶部面板出来，首页内容隐藏；空输入只留输入行</sub></td>
    <td align="center" width="25%"><img src="preview/shots/quick.png" width="100%" alt="常去快捷方式"><br><sub><b>上滑空白</b>：只放快捷网站图标的常去面板</sub></td>
    <td align="center" width="25%"><img src="preview/shots/more.png" width="100%" alt="更多"><br><sub><b>长按空白</b>：更多（历史 / 标签页 / 常去管理 / 设置）</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="preview/shots/fan-open.png" width="100%" alt="隐藏式标签扇"><br><sub><b>网页内按住边缘 0.8 秒</b>：隐藏式标签扇，滑到标签松手切换</sub></td>
    <td align="center" width="25%"><img src="preview/shots/page.png" width="100%" alt="网页模式底栏"><br><sub><b>网页模式</b>：紧凑悬浮玻璃底栏</sub></td>
    <td align="center" width="25%"><img src="preview/shots/tabs.png" width="100%" alt="标签页总览"><br><sub><b>标签页总览</b>：毛玻璃双列卡片 + 新建标签页</sub></td>
    <td align="center" width="25%"><img src="preview/shots/settings.png" width="100%" alt="外观与设置"><br><sub><b>外观与设置</b>：主题、壁纸、玻璃质感、强调色、标签扇位置、手势说明</sub></td>
  </tr>
</table>

---

## 特性

### 静默首页

- 屏幕上只有：极光壁纸 + 纯英文 `LITO / ● browser` 字标 + 一个毛玻璃搜索胶囊；没有时钟、快捷方式、最近列表、常驻底栏，**搜索框下方也没有任何提示文字**
- 文字标使用 Playfair Display（大写 `LITO`）配合 Noto Sans SC（小字 `browser`），导出为透明 PNG，运行时只靠图片和 ArkUI 单独绘制的强调色光点，不依赖手机字体
- 所有入口都靠空白处手势唤起：

| 手势 | 动作 |
|---|---|
| 点搜索框 | 打开顶部搜索面板 |
| 空白处**向下滑**（约 52vp） | 呼出顶部搜索面板，直接打字 |
| 空白处**向上滑**（约 52vp） | 从底部升起「常去」快捷方式面板 |
| **长按空白**（约 0.45s） | 打开「更多」：历史记录 / 标签页 / 常去管理 / 外观与设置 |
| **双击空白** | 打开标签页总览 |
| 空白处**左右滑**（约 ±56vp） | 切换上一个 / 下一个标签页（至少 2 个标签时生效） |

**搜索面板**

- 顶部面板弹出时，首页的字标与搜索框整块内容隐藏，下面只剩壁纸，避免出现上下两个搜索框
- **输入为空时**只显示输入行 + 取消，下面什么都不显示；开始打字才展开「搜索 xxx / 直接访问 / 匹配的历史记录」，清空后立刻收回
- 软键盘弹出时不顶走面板，输入框自动聚焦

**上滑「常去」快捷方式面板**

- 底部升起的毛玻璃面板只放快捷网站图标网格；没有标题栏、关闭按钮、历史记录或其它选项
- 点图标直接在当前标签打开；长按图标弹出确认框移除
- 点空白、按返回键或向下滑面板收起；没有快捷方式时显示引导文案
- 在网页菜单里点「添加到常去」添加，默认 8 个，最多 12 个

**更多 / 常去管理**

- 长按空白呼出的「更多」包含四项：历史记录、标签页、常去管理、外观与设置
- 「常去管理」是带标题和完成按钮的快捷方式管理面板，同样支持长按图标移除

### 网页模式与标签扇

- **紧凑悬浮玻璃底栏**（仅网页模式出现）：后退 / 前进 / 地址胶囊（加载时进度环）/ 标签数 / 菜单；高度 58vp，只占自身区域，绝对定位贴底，不挡网页滑动
- **隐藏式标签扇**：仅网页模式且标签页数量 ≥ 2 时可用；平时屏幕上没有任何把手，只在握持手一侧的边缘、底栏上方留一块 64 × 104vp 的透明热区
  - **按住约 0.8 秒**：先淡入半圆玻璃轮廓 + 强调色进度弧 +「按住中」提示，走满后朝屏幕内侧扇形展开；**短按提前松手不触发任何动作**
  - 扇面沿弧线排开最近使用的 **4 个其它标签**（按最近使用时间，显示站点主色首字与短标题）
  - 按住不放滑到某个标签球：标签放大高亮，松手直接切换；原地松手扇面停留、可继续点选；滑到或点「全部 · n」进入标签页总览；点空白 / 再点热区收起
  - 首次进入条件时，在握持侧边缘显示一次约 3 秒的提示「按住这里 0.8 秒 · 切标签」
- **智感握姿**：通过 `@kit.MultimodalAwarenessKit` 的 `motion.on('holdingHandChanged')` 识别握持手——左手握持放左侧、右手握持放右侧；双手握持 / 未握持 / 未知一律放右侧；250ms 防抖后再换边。只在 App 前台订阅，退到后台自动退订
- 设置里可手动选择「跟随握持手 / 左侧 / 右侧」

### 浏览器能力

- 地址栏智能识别：输入网址直接访问，普通文字用搜索引擎搜索（必应 / 百度 / 谷歌 / DuckDuckGo 可切换，默认必应）
- 多标签页：最多 8 个，每个访问过网页的标签保留独立 ArkWeb `Web` 实例，来回切换不丢页面状态
- 后退 / 前进 / 刷新 / 回主页；系统返回键逻辑：先关面板 → 再网页后退 → 没得退就回主页
- `target=_blank` / `window.open` 新窗口链接自动开新标签
- `tel:` / `mailto:` / 其他 App 深链交给系统打开；下载链接交给系统浏览器处理；网页文件选择调用系统相册
- 自绘错误页：断网、域名解析失败、连接被拒、超时等，可重试或回主页；HTTPS 证书问题会先警告并停止加载，可显式选择「继续访问（不推荐）」
- 标签页总览保持毛玻璃双列卡片 + 「新建标签页」卡片；允许多个主页标签

### 外观与设置

- 主题：跟随系统 / 浅色 / 深色
- 6 种强调色：虹蓝、松石、琥珀、莓果、紫藤、墨蓝
- 4 套主页背景：晨雾、潮汐、晚霞、月白（各含浅色 / 深色版本）
- 玻璃强度：通透 / 标准 / 浓郁，以及「毛玻璃模糊」总开关
- 悬浮栏圆角：18–32vp 实时滑块
- 「融合网页色彩」：从网站 favicon 提取主色，用于标签卡片渐变与底栏地址胶囊 / 标签数徽标描边
- 标签扇触发位置：跟随握持手（默认）/ 左侧 / 右侧
- 搜索引擎、手势说明卡片、恢复默认外观
- **清除浏览数据**：一次性清除 Cookie、网页缓存、网站存储数据（DOM Storage / Web SQL）与各标签浏览历史，外观设置与常去快捷方式保留
- **关于与开源许可**：显示应用版本、MIT 许可、字体 OFL 说明与隐私摘要，可复制隐私政策链接或打开仓库
- 所有改动即时生效，并保存到本地 `preferences`

---

## 在线预览（不用装手机）

官网：<https://cyun0221.github.io/lito/> · 在线预览：<https://cyun0221.github.io/lito/preview/> · 隐私政策：<https://cyun0221.github.io/lito/privacy/>（静态页面，不联网后端）

- **首页空白处**：下滑 = 搜索；上滑 = 常去快捷方式；长按 = 更多；双击 = 标签页总览；左右拖动 = 切换标签页
- **网页模式**：在屏幕边缘、底栏上方按住约 0.8 秒呼出隐藏式标签扇（默认右侧；加 `?hand=left` 体验左手侧）
- 直接看几个状态：
  - 常去面板：<https://cyun0221.github.io/lito/preview/?screen=quick>
  - 更多面板：<https://cyun0221.github.io/lito/preview/?screen=more>
  - 空输入搜索：<https://cyun0221.github.io/lito/preview/?screen=omnibox>
  - 标签扇展开：<https://cyun0221.github.io/lito/preview/?screen=page&fan=open&fanhint=0&fanhot=%E5%BE%AE%E5%8D%9A>
- 也可以离线打开仓库里的 **`preview/index.html`**（单文件 + 两张字标 PNG，纯静态；电脑上会以手机画幅居中显示）

预览地址支持参数，例如：

```text
preview/index.html?screen=quick
preview/index.html?screen=manage
preview/index.html?screen=more&theme=dark
preview/index.html?screen=omnibox          # 空输入搜索面板
preview/index.html?screen=omnibox&q=bilibili
preview/index.html?screen=settings&theme=dark&accent=3&wallpaper=2
preview/index.html?screen=page&fan=open&fanhot=%E5%BE%AE%E5%8D%9A
preview/index.html?screen=page&fan=open&fanhot=all&hand=left&theme=dark
```

固定尺寸截图在 `preview/shots/`，可用 Node.js 20+ 与本机 Chrome 重新生成：

```powershell
node tools/shoot.mjs
```

> Chrome 不在默认路径时，先设置环境变量 `CHROME_PATH`。

---

## 构建与运行

### 环境要求

- **DevEco Studio 6.0.1** 或兼容版本，HarmonyOS SDK API 21
- HarmonyOS 7 手机（智感握姿 / `holdingHandChanged` 需要 API 20+ 且设备支持 `SystemCapability.MultimodalAwareness.Motion`）
- 命令行构建需要 DevEco 自带的 JDK 21 与 node（见下方脚本）

### 方式一：DevEco Studio（推荐）

1. `File > Open` 打开本仓库目录
2. 进入 `File > Project Structure > Signing Configs`，勾选 **Automatically generate signature** 并登录华为账号
3. 手机开启开发者模式与 USB / 无线调试，选择设备后点绿色 **Run**

> 仓库里的 `build-profile.json5` **不包含任何签名证书、密码或个人路径**；自动签名后 DevEco 会在本地写入签名配置，请不要把带凭据的配置提交回仓库。

### 方式二：命令行构建

先让 DevEco 完成一次自动签名配置，然后在项目根目录执行（按实际安装路径调整 `DEVECO`）：

```powershell
$DEVECO = 'C:\Program Files\Huawei\DevEco Studio'
$env:DEVECO_SDK_HOME = "$DEVECO\sdk"
$env:NODE_HOME = "$DEVECO\tools\node"
$env:JAVA_HOME = "$DEVECO\jbr"
$env:Path = "$env:JAVA_HOME\bin;$env:NODE_HOME;$env:Path"

& "$DEVECO\tools\hvigor\bin\hvigorw.bat" assembleHap `
  --mode module -p product=default -p module=entry@default -p buildMode=debug --no-daemon
```

> 签名时必须使用 DevEco 自带的 JDK 21（`$DEVECO\jbr`）；系统里旧的 Java 8 可能报 `Init keystore failed: parseAlgParameters failed`。

构建产物：

```text
entry/build/default/outputs/default/entry-default-signed.hap
entry/build/default/outputs/default/entry-default-unsigned.hap
```

### 安装到已连接的手机

```powershell
hdc install -r entry\build\default\outputs\default\entry-default-signed.hap
```

仓库附带一个 Windows 一键脚本 `tools/deploy.ps1`（默认 DevEco 安装路径、debug 构建、使用 `hdc`，构建 → 安装 → 启动 `com.cyun.fuguang`）：

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1
```

可用 `-StudioPath "D:\DevEco Studio"`（或环境变量 `DEVECO_STUDIO`）指定安装路径；加 `-Release` 切换 release 构建（需先配置好 release 签名）。

发布、签名、AppGallery 内测/上架与 GitHub Releases 分发流程见 [docs/RELEASE.md](docs/RELEASE.md)。

### 测试与 CI

需要 Node.js 20+（无需 HarmonyOS SDK）：

```powershell
npm ci
npm test
npm run check:repo
npm run check:scripts
```

GitHub Actions 会在 PR 和 push 到 `main` 时自动运行纯函数单测、仓库配置/大文件检查、`tools/*.mjs` 语法检查与 PR 标题校验；完整 HarmonyOS 构建与真机验证仍需 DevEco Studio / 真机。

---

## 权限与隐私

完整隐私政策见 [PRIVACY.md](PRIVACY.md)（在线版：<https://cyun0221.github.io/lito/privacy/>）。

- **`ohos.permission.INTERNET`**：加载网页
- **`ohos.permission.DETECT_GESTURE`**（「动作识别」，`user_grant`）：
  - 用途：识别左手 / 右手握持，让网页内隐藏式标签扇的触发热区自动出现在握持手一侧
  - 申请时机：只在「跟随握持手 + 网页模式 + 标签 ≥ 2」条件第一次满足时申请；手动选择左 / 右侧时不会申请
  - 拒绝、设备不支持（错误码 801）或被拒绝（201）时自动回退到右侧，不反复弹窗
  - 握持状态只在设备本机处理，只在 App 前台期间订阅，退到后台立即取消；不上传、不持久化原始传感器数据
- 明文 HTTP 通过 `network_config.json` 的 `cleartextTrafficPermitted: true` 放行，方便访问局域网 / `http://` 站点
- 没有账号、没有统计 SDK、没有广告、没有云端同步；历史记录、常去快捷方式与外观设置全部保存在本机 `preferences`（文件名为历史遗留的 `fuguang_store`）

> 应用包名 `com.cyun.fuguang` 与偏好文件名 `fuguang_store` 来自早期版本，为保留已安装应用的签名与本地数据而沿用；应用显示名、图标和 README 均已统一为 **Lito**。

---

## 工程结构

```text
Lito/
├─ AppScope/                         应用级配置（bundleName: com.cyun.fuguang，名称 Lito）
├─ entry/
│  ├─ build-profile.json5
│  └─ src/main/
│     ├─ module.json5                权限 INTERNET / DETECT_GESTURE、明文 HTTP 配置、EntryAbility
│     ├─ ets/
│     │  ├─ entryability/EntryAbility.ets   全屏窗口、透明系统栏、主题同步
│     │  ├─ model/
│     │  │  ├─ Tokens.ets            ★ 设计变量、主题 / 强调色 / 壁纸 / 玻璃质感计算
│     │  │  ├─ Models.ets            数据模型、URL 识别、URL 规范化、存储解析、错误文案、时间格式
│     │  │  └─ Logger.ets            hilog 错误 / 警告日志封装（不记录隐私内容）
│     │  ├─ components/
│     │  │  ├─ Icons.ets             自绘线性图标（Path 按 vp→px 缩放）
│     │  │  ├─ Backdrop.ets          极光壁纸（底色 + 四团径向柔光）
│     │  │  ├─ HomeView.ets          静默首页：LITO 字标 + 搜索框 + 空白手势（无提示文字）
│     │  │  ├─ Dock.ets              网页模式紧凑悬浮玻璃底栏
│     │  │  ├─ TabFan.ets            隐藏式标签扇（按住 0.8s + 拖选 + 首次提示）
│     │  │  ├─ OmniboxPanel.ets      地址 / 搜索面板（空输入只留输入行）
│     │  │  └─ TabsOverlay.ets       标签页总览（双列毛玻璃卡片）
│     │  └─ pages/Index.ets          ★ 浏览器逻辑 + 更多 / 常去 / 常去管理 / 历史 / 设置 / 错误页
│     └─ resources/                  字符串、颜色、图标、启动图、字标 PNG、network_config
├─ preview/
│  ├─ index.html                     可交互设计预览（含手势 / 标签扇 / 常去 / 空搜索面板模拟）
│  ├─ fan-demo.html                  直接跳到网页模式标签扇展开状态
│  ├─ frame.html                     390×844 截图辅助页
│  ├─ shots/                         预览截图（home / quick / manage / fan-* / omnibox-empty 等）
│  └─ mockups/                       设计过程 mockup 与字标字体对比图
├─ tests/
│  ├─ models.test.ts                 Models.ets 纯函数单测
│  └─ tokens.test.ts                 Tokens.ets 纯函数单测
├─ tools/
│  ├─ shoot.mjs                      headless Chrome 截图脚本（Node.js 20+）
│  ├─ check-repo.mjs                 仓库 JSON / 禁用文件 / 大文件检查
│  ├─ check-pr-title.mjs             PR 标题 Conventional Commits 校验
│  ├─ deploy.ps1                     构建 → hdc 安装 → 启动（Windows / DevEco 默认路径）
│  ├─ icon_background.html / icon_foreground.html / icons/   应用图标源文件与导出
├─ .github/workflows/                CI（单测 / 仓库检查 / PR 标题）与 merge bot
├─ vitest.config.mjs                 Vitest .ets 加载与转换配置
├─ CONTRIBUTING.md / AGENTS.md / PRIVACY.md / SECURITY.md / CHANGELOG.md
├─ docs/RELEASE.md                   签名、AppGallery 与 GitHub Releases 指南
└─ README.md / README.en.md          中文 / 英文文档
```

---

## 实现小记

- **设计变量集中管理**：所有组件只读 `model/Tokens.ets`。`buildTokens()` 根据深浅主题、强调色、壁纸、模糊档位、圆角和融合网页色彩生成整套颜色；改风格优先动这里。
- **首页手势绑定**：`GestureGroup(GestureMode.Exclusive, TapGesture count:2, LongPressGesture 450ms, PanGesture Down, PanGesture Up, PanGesture Horizontal)` 直接内联在 `HomeView` 根 `Stack` 的 `.gesture(...)` 上（最初用整屏透明子组件挂手势在真机上完全无响应，改成根 Stack 后搜索框仍走自己的 `onClick`，其余空白区域冒泡到根 Stack）。`PanGesture` 用 `panFired` 保证一次拖动只触发一次动作。
- **首页无提示文字**：搜索框下方不渲染任何手势提示或倒计时；手势说明只在 `长按空白 → 更多 → 外观与设置` 的 `GESTURE_TIPS` 卡片里。
- **搜索面板空状态**：`OmniboxPanel` 在输入为空时只渲染输入行 + 取消，开始打字才展开动作与历史匹配；顶部面板打开时 `HomeView` 传 `hideContent: sheet === OV_OMNIBOX`，首页字标与搜索框整块隐藏。
- **上滑常去 & 常去管理**：`quickSheet()`（只含小把手 + `quickGrid()`）与 `quickManageSheet()`（带标题、说明、完成按钮）共用 4 列 `quickTile()` 网格；长按图标确认移除，点按用当前标签打开；数据为 `quickLinks`（默认 8、最多 12）。
- **隐藏式标签扇**：网页模式且标签 ≥ 2 时挂载；根 `Stack` 设 `HitTestMode.None`，只有透明热区 / 扇面 / 遮罩接收触摸，平时不挡网页。热区 64 × 104vp 贴握持侧边缘、底栏上方 8vp；扇形半径 110vp，其它标签按 `lastUsed` 降序取最多 4 个，左右手镜像。按住进度由 `setInterval` 驱动，满 800ms 展开；提前松手取消；展开后按住拖选用 `windowX / windowY` 计算命中。
- **智感握姿与权限**：`holdingHandChanged` 回调必须用稳定的函数引用，才能在 `onPageHide` / `aboutToDisappear` 正确 `motion.off`；状态映射为 `LEFT_HAND_HELD → 左`，其余（`RIGHT / BOTH / NOT_HELD / UNKNOWN`）→ 右，250ms 防抖后换边。项目 `deviceTypes` 仅声明 `phone` 并锁定竖屏；运行时不支持或订阅失败会 catch 并回退右侧。
- **多标签 Web 保留**：每个访问过网页的标签在 `ForEach` 中保留独立 `Web` 组件与 `WebviewController`，切换只改 `visibility`；非当前标签额外设置 `HitTestMode.None` + 负 `zIndex`，挂载后显式 `setScrollable(true)`，避免旧标签抢触摸或网页无法滚动。
- **状态栏避让**：`EntryAbility` 全屏布局 + 透明系统栏；`Index` 通过 `window.getWindowAvoidArea()` 读取状态栏 / 挖孔 / 导航条高度（`insetTop / insetBottom`），首页与网页层顶部留白，状态栏背后只露壁纸或 App 底色。
- **融合网页色彩**：`onFaviconReceived` → `effectKit.createColorPicker` 取主色 / 最高饱和度色 → `tintPastel / tintDeep`；灰色图标回退到 6 套域名散列备用色之一。用于标签页卡片渐变、菜单图标色、常去图标色，以及开启融合时的底栏描边。
- **图标**：`components/Icons.ets` 全部是 24×24 用户坐标 `Path` 手绘；ArkUI `Path.commands` 坐标单位是 px，所以 `scalePathCommands()` 会按 `vp2px(iconSize) / 24` 缩放路径，并按尺寸等比换算线宽。

---

## 已知限制 / 接下来可以加什么

- **手势自定义**：目前首页映射硬编码在 `HomeView.ets` 根 `Stack` 的 `.gesture(...)` 里，还没有设置界面
- **常去编辑**：目前只支持网页菜单「添加到常去」+ 长按移除；拖动排序、改名、编辑态新增还没做
- **总览样式**：标签页总览目前保持双列卡片（含多个主页标签）；竖向列表 / 只保留一个空白主页是后续可选项
- **无痕模式 / 书签 / 广告拦截 / 密码填充 / 扩展 / 云同步**：未实现
- **下载管理**：下载链接交给系统浏览器处理
- **网页内长按图片 / 链接**：直接交给 ArkWeb 默认行为，没有定制菜单
- **平板 / 折叠屏**：当前仅声明 `phone` 并锁定竖屏，尚未做宽屏布局适配

---

## 贡献

欢迎参与 Lito！提 Issue、提交 PR 之前请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)，里面包含环境准备、Issue 模板要点、分支与提交规范、PR 流程和代码约定。

---

## 致谢

- 字标字体：**Playfair Display**、**Noto Sans SC**（均为 SIL Open Font License 1.1），仅用于导出 `wordmark_light.png` / `wordmark_dark.png`；仓库不包含字体文件
- 内置预览中的网页内容为模拟数据，仅用于展示信息流页面外观
- 界面、图标与交互均为手写，构建于 HarmonyOS **ArkUI + ArkWeb** 之上

---

## 许可证

本项目采用 [MIT License](LICENSE) 开源，Copyright (c) 2026 Cyun (Cyun0221)。
