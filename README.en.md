# Lito · A Glass-Minimal HarmonyOS Browser Shell

[简体中文](README.md) | **English**

**A piece of breathing glass, with hidden gestures.**

Lito is a **HarmonyOS 7** mobile browser shell written from scratch with **ArkUI + ArkWeb**: the address bar, quick links, tab management, and settings all live inside frosted glass and gestures, leaving the home screen quiet with only a wallpaper, an English wordmark, and a single search field.

> A glass-minimal HarmonyOS browser shell built with ArkUI + ArkWeb.
>
> Target: HarmonyOS 7 / API 21+ · Build environment: DevEco Studio 6.0.1 · First public snapshot v1.0.0

### 👉 [Visit the Lito website](https://cyun0221.github.io/lito/) · [Try the interactive preview online](https://cyun0221.github.io/lito/preview/)

No phone required — open **https://cyun0221.github.io/lito/preview/** in a browser.

---

## Design Philosophy

**Do not multiply entities beyond necessity.**

Lito applies this principle to every UI element, gesture, permission, and dependency:

- **Interface**: by default only the wallpaper, wordmark, and one search field remain; every other entry lives in gestures and overlays, with no persistent buttons, hint text, or decoration.
- **Features**: no accounts, cloud sync, analytics, or ads; no toggles or settings without a clear use case — before adding one, ask "what would we lose by deleting it?"
- **Implementation**: reuse ArkUI + ArkWeb capabilities and existing models / components first; avoid unnecessary third-party dependencies, abstraction layers, or state; delete code whenever possible.
- **Non-negotiable baselines**: security protections, privacy-by-default, accessibility, data compatibility, and necessary error handling are never compromised for minimalism.

---

## Screenshots

The screenshots below come from the repository's interactive preview `preview/index.html` (not real-device captures):

<table width="100%">
  <tr>
    <td align="center" width="25%"><img src="preview/shots/home.png" width="100%" alt="Quiet home"><br><sub><b>Quiet home</b>: wallpaper + LITO wordmark + the only search field, no hint text</sub></td>
    <td align="center" width="25%"><img src="preview/shots/omnibox-empty.png" width="100%" alt="Empty search panel"><br><sub><b>Swipe down / tap search</b>: the top panel appears and home content hides; empty input shows only the input row</sub></td>
    <td align="center" width="25%"><img src="preview/shots/quick.png" width="100%" alt="Quick links"><br><sub><b>Swipe up on empty space</b>: a quick links sheet with only shortcut icons</sub></td>
    <td align="center" width="25%"><img src="preview/shots/more.png" width="100%" alt="More"><br><sub><b>Long-press empty space</b>: More (History / Tabs / Manage Quick Links / Settings)</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="preview/shots/fan-open.png" width="100%" alt="Hidden tab fan"><br><sub><b>Hold the screen edge for 0.8s in page mode</b>: hidden tab fan; slide to a tab and release to switch</sub></td>
    <td align="center" width="25%"><img src="preview/shots/page.png" width="100%" alt="Page mode dock"><br><sub><b>Page mode</b>: compact floating glass dock</sub></td>
    <td align="center" width="25%"><img src="preview/shots/tabs.png" width="100%" alt="Tab overview"><br><sub><b>Tab overview</b>: frosted two-column cards + New Tab card</sub></td>
    <td align="center" width="25%"><img src="preview/shots/settings.png" width="100%" alt="Appearance and settings"><br><sub><b>Appearance &amp; Settings</b>: theme, wallpaper, glass strength, accent color, tab fan position, gesture guide</sub></td>
  </tr>
</table>

---

## Features

### Quiet Home

- On screen there is only: aurora wallpaper + English `LITO / ● browser` wordmark + one frosted-glass search capsule; no clock, shortcuts, recents list, or persistent bottom bar, and **no hint text under the search field**
- The wordmark combines Playfair Display (uppercase `LITO`) with Noto Sans SC (small `browser`), exported as transparent PNGs; at runtime it relies only on the images and an accent dot drawn separately by ArkUI, with no dependency on phone fonts
- All entries are invoked by gestures on empty space:

| Gesture | Action |
|---|---|
| Tap the search field | Open the top search panel |
| **Swipe down** on empty space (~52vp) | Open the top search panel and type immediately |
| **Swipe up** on empty space (~52vp) | Raise the Quick Links sheet from the bottom |
| **Long-press empty space** (~0.45s) | Open "More": History / Tabs / Manage Quick Links / Appearance & Settings |
| **Double-tap empty space** | Open the tab overview |
| **Swipe left / right** on empty space (~±56vp) | Switch to previous / next tab (when at least 2 tabs exist) |

**Search panel**

- When the top panel opens, the home wordmark and search field hide as a block, leaving only the wallpaper so two search boxes never appear at once
- **With empty input** only the input row + Cancel are shown, with nothing below; typing expands "Search xxx / Visit directly / Matching history", and clearing the input collapses them immediately
- The soft keyboard does not push the panel away; the input focuses automatically

**Quick Links sheet (swipe up)**

- The frosted sheet rising from the bottom holds only a grid of website shortcut icons; no title bar, close button, history, or other options
- Tap an icon to open it in the current tab; long-press an icon to confirm removal
- Tap empty space, press Back, or swipe the sheet down to dismiss; a hint appears when there are no shortcuts
- Add links via "Add to Quick Links" in the page menu; 8 defaults, up to 12

**More / Manage Quick Links**

- Long-pressing empty space opens "More" with four items: History, Tabs, Manage Quick Links, Appearance & Settings
- "Manage Quick Links" is a shortcut management sheet with a title and Done button; long-press an icon to remove it as well

### Page Mode & Tab Fan

- **Compact floating glass dock** (page mode only): Back / Forward / address capsule (progress ring while loading) / tab count / menu; 58vp tall, occupies only its own area, absolutely positioned at the bottom without blocking page scrolling
- **Hidden tab fan**: available only in page mode with ≥ 2 tabs; normally there is no handle on screen — only a 64 × 104vp transparent hotspot at the holding-hand edge above the dock
  - **Hold for ~0.8s**: a semi-circular glass outline, accent progress arc, and "Holding" hint fade in, then the fan expands inward; **releasing early triggers nothing**
  - The fan lays out the **4 most recently used other tabs** along an arc (site-tint initial and short title)
  - Keep holding and slide to a tab orb to highlight it, then release to switch; release in place to keep the fan open and tap to select; slide to or tap "All · n" to enter the tab overview; tap empty space / the hotspot again to close
  - The first time the conditions are met, a one-time ~3s hint "Hold here 0.8s · Switch tabs" appears at the holding-hand edge
- **Smart grip sensing**: `motion.on('holdingHandChanged')` from `@kit.MultimodalAwarenessKit` detects the holding hand — left hand places the fan on the left, right hand on the right; both hands / not held / unknown default to the right; side changes are debounced by 250ms. Subscribed only while the app is in the foreground and automatically unsubscribed in the background
- Can be manually set to "Follow holding hand / Left / Right" in Settings

### Browser Capabilities

- Smart address input: URLs open directly; plain text searches via the selected engine (Bing / Baidu / Google / DuckDuckGo, default Bing)
- Multiple tabs: up to 8; each tab that has visited a page keeps its own ArkWeb `Web` instance so switching preserves page state
- Back / Forward / Reload / Home; system Back behavior: close panel → page back → return home when there is no history
- `target=_blank` / `window.open` links open in a new tab automatically
- `tel:` / `mailto:` / other app deep links are handed to the system; download links are handed to the system browser; web file pickers use the system photo picker
- Custom error page: offline, DNS resolution failure, connection refused, timeout, etc., with Retry or Home; HTTPS certificate errors warn and stop loading by default, with an explicit "Continue anyway (not recommended)" option
- Tab overview keeps frosted two-column cards + a "New Tab" card; multiple home tabs are allowed

### Appearance & Settings

- Theme: Follow system / Light / Dark
- 6 accent colors: Rainbow Blue, Turquoise, Amber, Berry, Wisteria, Ink Blue
- 4 home wallpapers: Morning Mist, Tide, Sunset, Moon White (each with light / dark variants)
- Glass strength: Clear / Standard / Rich, plus a "Frosted blur" master switch
- Floating bar corner radius: 18–32vp live slider
- "Blend web colors": extract the dominant color from a site's favicon for tab card gradients and the dock address capsule / tab count badge outline
- Tab fan trigger position: Follow holding hand (default) / Left / Right
- Search engine, gesture guide card, reset appearance
- **Clear browsing data**: clears all cookies, web cache, site storage (DOM Storage / Web SQL), and per-tab browsing history in one action; appearance settings and quick links are kept
- **About & Open-Source Licenses**: shows app version, MIT license, font OFL notes, and privacy summary; copy the privacy policy link or open the repository
- All changes apply immediately and are saved to local `preferences`

---

## Online Preview (No Phone Required)

Website: <https://cyun0221.github.io/lito/> · Online preview: <https://cyun0221.github.io/lito/preview/> · Privacy policy: <https://cyun0221.github.io/lito/privacy/> (static pages, no backend)

- **Home empty space**: swipe down = search; swipe up = quick links; long-press = More; double-tap = tab overview; drag left / right = switch tabs
- **Page mode**: hold near the screen edge above the dock for ~0.8s to open the hidden tab fan (right side by default; add `?hand=left` for the left side)
- Jump to specific states:
  - Quick Links sheet: <https://cyun0221.github.io/lito/preview/?screen=quick>
  - More sheet: <https://cyun0221.github.io/lito/preview/?screen=more>
  - Empty search: <https://cyun0221.github.io/lito/preview/?screen=omnibox>
  - Tab fan open: <https://cyun0221.github.io/lito/preview/?screen=page&fan=open&fanhint=0&fanhot=%E5%BE%AE%E5%8D%9A>
- Or open **`preview/index.html`** in this repository offline (single file + two wordmark PNGs, fully static; centered in phone proportions on desktop)

Preview URLs accept parameters, for example:

```text
preview/index.html?screen=quick
preview/index.html?screen=manage
preview/index.html?screen=more&theme=dark
preview/index.html?screen=omnibox          # empty search panel
preview/index.html?screen=omnibox&q=bilibili
preview/index.html?screen=settings&theme=dark&accent=3&wallpaper=2
preview/index.html?screen=page&fan=open&fanhot=%E5%BE%AE%E5%8D%9A
preview/index.html?screen=page&fan=open&fanhot=all&hand=left&theme=dark
```

Fixed-size screenshots live in `preview/shots/` and can be regenerated with Node.js 20+ and local Chrome:

```powershell
node tools/shoot.mjs
```

> If Chrome is not in the default path, set the `CHROME_PATH` environment variable first.

---

## Build & Run

### Requirements

- **DevEco Studio 6.0.1** or compatible version, HarmonyOS SDK API 21
- A HarmonyOS 7 phone (smart grip / `holdingHandChanged` requires API 20+ and device support for `SystemCapability.MultimodalAwareness.Motion`)
- Command-line builds need the JDK 21 and Node bundled with DevEco (see the script below)

### Option 1: DevEco Studio (Recommended)

1. Open this repository directory via `File > Open`
2. Go to `File > Project Structure > Signing Configs`, enable **Automatically generate signature**, and sign in with your Huawei account
3. Enable developer mode and USB / wireless debugging on the phone, select the device, and click the green **Run** button

> `build-profile.json5` in this repository **contains no signing certificates, passwords, or personal paths**; after automatic signing, DevEco writes signing config locally — please do not commit credentials back to the repository.

### Option 2: Command-Line Build

Complete automatic signing in DevEco once, then run in the project root (adjust `DEVECO` to your installation path):

```powershell
$DEVECO = 'C:\Program Files\Huawei\DevEco Studio'
$env:DEVECO_SDK_HOME = "$DEVECO\sdk"
$env:NODE_HOME = "$DEVECO\tools\node"
$env:JAVA_HOME = "$DEVECO\jbr"
$env:Path = "$env:JAVA_HOME\bin;$env:NODE_HOME;$env:Path"

& "$DEVECO\tools\hvigor\bin\hvigorw.bat" assembleHap `
  --mode module -p product=default -p module=entry@default -p buildMode=debug --no-daemon
```

> Signing requires the JDK 21 bundled with DevEco (`$DEVECO\jbr`); an older system Java 8 may fail with `Init keystore failed: parseAlgParameters failed`.

Build outputs:

```text
entry/build/default/outputs/default/entry-default-signed.hap
entry/build/default/outputs/default/entry-default-unsigned.hap
```

### Install to a Connected Phone

```powershell
hdc install -r entry\build\default\outputs\default\entry-default-signed.hap
```

This repository includes a Windows one-click script `tools/deploy.ps1` (default DevEco install path, debug build, uses `hdc`; build → install → launch `com.cyun.fuguang`):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1
```

Use `-StudioPath "D:\DevEco Studio"` (or the `DEVECO_STUDIO` environment variable) to specify the install path; add `-Release` to switch to a release build (release signing must be configured first).

See [docs/RELEASE.md](docs/RELEASE.md) (in Chinese) for signing, AppGallery internal testing / release, and GitHub Releases distribution.

### Tests & CI

Requires Node.js 20+ (no HarmonyOS SDK needed):

```powershell
npm ci
npm test
npm run check:repo
npm run check:scripts
```

GitHub Actions automatically runs pure-function unit tests, repository config / large-file checks, `tools/*.mjs` syntax checks, and PR title validation on PRs and pushes to `main`; full HarmonyOS builds and real-device verification still require DevEco Studio / a real device.

---

## Permissions & Privacy

See [PRIVACY.md](PRIVACY.md) (in Chinese) for the full privacy policy; an online version is available at <https://cyun0221.github.io/lito/privacy/>.

- **`ohos.permission.INTERNET`**: load web pages
- **`ohos.permission.DETECT_GESTURE`** ("Gesture detection", `user_grant`):
  - Purpose: detect left / right hand grip so the hidden tab fan hotspot appears on the holding-hand side in page mode
  - When requested: only the first time "follow holding hand + page mode + ≥ 2 tabs" is satisfied; not requested when Left / Right is selected manually
  - If denied, unsupported (error 801), or rejected (201), it automatically falls back to the right side without repeated prompts
  - Grip state is processed only on-device, subscribed only while the app is in the foreground, and unsubscribed immediately in the background; raw sensor data is never uploaded or persisted
- Cleartext HTTP is allowed via `cleartextTrafficPermitted: true` in `network_config.json` for convenient LAN / `http://` access
- No accounts, analytics SDKs, ads, or cloud sync; history, quick links, and appearance settings are all stored in local `preferences` (legacy file name `fuguang_store`)

> The bundle name `com.cyun.fuguang` and preference file name `fuguang_store` are carried over from early versions to preserve signatures and local data of installed apps; the display name, icon, and README all use **Lito**.

---

## Project Structure

```text
Lito/
├─ AppScope/                         App-level config (bundleName: com.cyun.fuguang, name: Lito)
├─ entry/
│  ├─ build-profile.json5
│  └─ src/main/
│     ├─ module.json5                PERMISSIONS INTERNET / DETECT_GESTURE, cleartext HTTP config, EntryAbility
│     ├─ ets/
│     │  ├─ entryability/EntryAbility.ets   Full-screen window, transparent system bars, theme sync
│     │  ├─ model/
│     │  │  ├─ Tokens.ets            ★ Design tokens, theme / accent / wallpaper / glass computation
│     │  │  ├─ Models.ets            Data models, URL detection, URL normalization, storage parsing, error copy, time formats
│     │  │  └─ Logger.ets            hilog error / warning wrapper (no private content logged)
│     │  ├─ components/
│     │  │  ├─ Icons.ets             Hand-drawn line icons (Path scaled from vp to px)
│     │  │  ├─ Backdrop.ets          Aurora wallpaper (base color + four radial glows)
│     │  │  ├─ HomeView.ets          Quiet home: LITO wordmark + search field + empty-space gestures (no hint text)
│     │  │  ├─ Dock.ets              Compact floating glass dock for page mode
│     │  │  ├─ TabFan.ets            Hidden tab fan (hold 0.8s + drag select + first-run hint)
│     │  │  ├─ OmniboxPanel.ets      Address / search panel (empty input shows only the input row)
│     │  │  └─ TabsOverlay.ets       Tab overview (two-column frosted cards)
│     │  └─ pages/Index.ets          ★ Browser logic + More / Quick Links / Manage / History / Settings / Error pages
│     └─ resources/                  Strings, colors, icons, start icon, wordmark PNGs, network_config
├─ preview/
│  ├─ index.html                     Interactive design preview (gestures / tab fan / quick links / empty search simulation)
│  ├─ fan-demo.html                  Directly opens page mode with the tab fan expanded
│  ├─ frame.html                     390×844 screenshot helper page
│  ├─ shots/                         Preview screenshots (home / quick / manage / fan-* / omnibox-empty, etc.)
│  └─ mockups/                       Design process mockups and wordmark font comparisons
├─ tests/
│  ├─ models.test.ts                 Unit tests for Models.ets pure functions
│  └─ tokens.test.ts                 Unit tests for Tokens.ets pure functions
├─ tools/
│  ├─ shoot.mjs                      headless Chrome screenshot script (Node.js 20+)
│  ├─ check-repo.mjs                 Repo JSON / forbidden file / large file checks
│  ├─ check-pr-title.mjs             PR title Conventional Commits validation
│  ├─ deploy.ps1                     build → hdc install → launch (Windows / default DevEco path)
│  ├─ icon_background.html / icon_foreground.html / icons/   App icon sources and exports
├─ .github/workflows/                CI (unit tests / repo checks / PR title) and merge bot
├─ vitest.config.mjs                 Vitest .ets loader and transform config
├─ CONTRIBUTING.md / AGENTS.md / PRIVACY.md / SECURITY.md / CHANGELOG.md
├─ docs/RELEASE.md                   Signing, AppGallery and GitHub Releases guide
└─ README.md / README.en.md          Chinese / English documentation
```

---

## Implementation Notes

- **Centralized design tokens**: all components read only `model/Tokens.ets`. `buildTokens()` generates the full color set from light / dark theme, accent color, wallpaper, blur level, corner radius, and blended web color; change the style here first.
- **Home gesture binding**: `GestureGroup(GestureMode.Exclusive, TapGesture count:2, LongPressGesture 450ms, PanGesture Down, PanGesture Up, PanGesture Horizontal)` is inlined on the root `Stack` of `HomeView` via `.gesture(...)` (originally a full-screen transparent child component received no gestures on a real device; after moving gestures to the root Stack, the search capsule still uses its own `onClick` while the remaining empty area bubbles to the root Stack). `PanGesture` uses `panFired` so one drag triggers only one action.
- **No hint text on home**: no gesture hints or countdowns are rendered below the search field; gesture instructions live only in the `GESTURE_TIPS` card under "Long-press empty space → More → Appearance & Settings".
- **Empty search panel state**: `OmniboxPanel` renders only the input row + Cancel when the input is empty, expanding actions and history matches only when typing; when the top panel opens, `HomeView` receives `hideContent: sheet === OV_OMNIBOX`, hiding the wordmark and search box as a block.
- **Quick Links & management**: `quickSheet()` (small handle + `quickGrid()`) and `quickManageSheet()` (title, description, Done button) share the 4-column `quickTile()` grid; long-press an icon to confirm removal, tap to open in the current tab; data is `quickLinks` (8 defaults, max 12).
- **Hidden tab fan**: mounted in page mode with ≥ 2 tabs; the root `Stack` sets `HitTestMode.None`, so only the transparent hotspot / fan / mask receive touches and it never blocks the web page. Hotspot 64 × 104vp at the holding-hand edge, 8vp above the dock; fan radius 110vp; other tabs sorted by `lastUsed` descending, up to 4, mirrored for left / right hand. Hold progress is driven by `setInterval` and expands at 800ms; early release cancels; once open, hold-and-drag uses `windowX / windowY` for hit testing.
- **Smart grip & permission**: the `holdingHandChanged` callback must keep a stable function reference so `motion.off` works correctly in `onPageHide` / `aboutToDisappear`; states map `LEFT_HAND_HELD → left`, everything else (`RIGHT / BOTH / NOT_HELD / UNKNOWN`) → right, switching after a 250ms debounce. The project declares only `phone` in `deviceTypes` and locks portrait orientation; runtime unsupported or subscription failures are caught and fall back to the right.
- **Multi-tab Web retention**: each tab that has visited a page keeps its own `Web` component and `WebviewController` inside `ForEach`; switching only changes `visibility`; non-active tabs also set `HitTestMode.None` + negative `zIndex`, and call `setScrollable(true)` explicitly after mount so old tabs do not steal touches or block scrolling.
- **Status bar avoidance**: `EntryAbility` uses full-screen layout + transparent system bars; `Index` reads status bar / cutout / navigation bar heights via `window.getWindowAvoidArea()` (`insetTop / insetBottom`) and pads the top of home and page layers, leaving only wallpaper or app background behind the status bar.
- **Blending web colors**: `onFaviconReceived` → `effectKit.createColorPicker` picks the dominant / most saturated color → `tintPastel / tintDeep`; gray icons fall back to one of 6 domain-hashed fallback colors. Used for tab card gradients, menu icon colors, quick-link icon colors, and the dock outline when blending is enabled.
- **Icons**: `components/Icons.ets` are hand-drawn 24×24 user-coordinate `Path`s; since ArkUI `Path.commands` coordinates are in px, `scalePathCommands()` scales paths by `vp2px(iconSize) / 24` and scales stroke width proportionally.

---

## Known Limitations / Possible Next Steps

- **Gesture customization**: the home gesture mapping is currently hardcoded in `.gesture(...)` on the root `Stack` of `HomeView.ets`; no settings UI yet
- **Quick Links editing**: currently only "Add to Quick Links" from the page menu + long-press removal; drag reorder, rename, and adding in edit mode are not implemented yet
- **Overview style**: the tab overview currently keeps two-column cards (including multiple home tabs); a vertical list / keeping only one blank home tab are possible future options
- **Incognito / bookmarks / ad blocking / password fill / extensions / cloud sync**: not implemented
- **Download management**: download links are handed to the system browser
- **Long-pressing images / links in pages**: uses ArkWeb default behavior; no custom menu
- **Tablets / foldables**: currently declares `phone` only and locks portrait orientation; no wide-screen layout yet

---

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) (in Chinese) before opening an Issue or PR; it covers environment setup, Issue template essentials, branch and commit conventions, PR process, and code guidelines.

---

## Credits

- Wordmark fonts: **Playfair Display**, **Noto Sans SC** (both SIL Open Font License 1.1), used only to export `wordmark_light.png` / `wordmark_dark.png`; the repository does not include font files
- Web content in the bundled preview is mock data for showcasing the feed page appearance
- UI, icons, and interactions are hand-written on top of HarmonyOS **ArkUI + ArkWeb**

---

## License

This project is open source under the [MIT License](LICENSE), Copyright (c) 2026 Cyun (Cyun0221).
