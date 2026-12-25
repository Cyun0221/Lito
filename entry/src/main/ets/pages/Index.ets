import { webview } from '@kit.ArkWeb';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { abilityAccessCtrl, bundleManager, Permissions } from '@kit.AbilityKit';
import { motion } from '@kit.MultimodalAwarenessKit';
import { pasteboard, BusinessError } from '@kit.BasicServicesKit';
import { effectKit } from '@kit.ArkGraphics2D';
import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { KeyboardAvoidMode, window } from '@kit.ArkUI';
import {
  ACCENT_DEFS,
  AccentDef,
  BLUR_NAMES,
  ENGINE_NAMES,
  THEME_NAMES,
  Tokens,
  WALLPAPER_DEFS,
  WallpaperDef,
  buildTokens,
  defaultTokens,
  forDark,
  lighten,
  rgba
} from '../model/Tokens';
import {
  DEFAULT_ACCENT_IDX,
  DEFAULT_BLUR_LEVEL,
  DEFAULT_BLUR_ON,
  DEFAULT_DOCK_RADIUS,
  DEFAULT_DYNAMIC_TINT,
  DEFAULT_ENGINE_IDX,
  DEFAULT_THEME_MODE,
  DEFAULT_WALLPAPER_IDX,
  HistoryItem,
  MAX_HISTORY,
  MAX_QUICK_LINKS,
  MAX_TABS,
  PREF_NAME,
  QuickLink,
  STORE_VERSION,
  TabItem,
  TintDef,
  defaultQuickLinks,
  describeNetError,
  fallbackTint,
  firstLetter,
  formatHistoryTime,
  getDomain,
  getScheme,
  historyItemColor,
  historyItemDomain,
  historyItemLetter,
  historyItemTitle,
  isWebUrl,
  pageIdentity,
  parseHistory,
  parseQuickLinks,
  sliceChars,
  tintFromRgb
} from '../model/Models';
import { logError, logWarn } from '../model/Logger';
import { WallpaperBackdrop } from '../components/Backdrop';
import { HomeView } from '../components/HomeView';
import { BrowserDock } from '../components/Dock';
import { OmniboxPanel } from '../components/OmniboxPanel';
import { TabsOverlay } from '../components/TabsOverlay';
import { TabFan } from '../components/TabFan';
import { GlassIcon } from '../components/Icons';

/** 允许交给系统打开的外部 scheme 白名单 */
const EXTERNAL_SCHEMES: string[] = ['tel', 'mailto', 'sms'];

const OV_NONE: string = 'none';
const OV_OMNIBOX: string = 'omnibox';
const OV_TABS: string = 'tabs';
const OV_MENU: string = 'menu';
const OV_HISTORY: string = 'history';
const OV_SETTINGS: string = 'settings';
const OV_MORE: string = 'more';
const OV_QUICK: string = 'quick';
const OV_MANAGE: string = 'manage';
const OV_ABOUT: string = 'about';

/** 与 AppScope/app.json5 的 versionName 保持一致 */
const APP_VERSION: string = '1.0.0';

/** 标签扇触发侧设置：跟随握持手 / 左侧 / 右侧 */
const FAN_SIDE_FOLLOW: number = 0;
const FAN_SIDE_LEFT: number = 1;
const FAN_SIDE_RIGHT: number = 2;
const FAN_SIDE_NAMES: string[] = ['跟随握持手', '左侧', '右侧'];

/** 设置页「首页手势」说明表中的一行 */
class GestureTip {
  gesture: string = '';
  action: string = '';

  constructor(gesture: string, action: string) {
    this.gesture = gesture;
    this.action = action;
  }
}

const GESTURE_TIPS: GestureTip[] = [
  new GestureTip('点搜索框', '搜索或输入网址'),
  new GestureTip('空白处下滑', '呼出搜索面板，空输入只留输入框'),
  new GestureTip('空白处上滑', '打开常去快捷方式'),
  new GestureTip('长按空白', '历史、标签页、常去管理、设置'),
  new GestureTip('双击空白', '打开标签页总览'),
  new GestureTip('空白处左右滑', '切换上一个 / 下一个标签页'),
  new GestureTip('网页内按住边缘', '0.8 秒呼出标签扇，滑到标签松手切换')
];

/**
 * Lito · 浏览器主页面
 * ------------------------------------------------------------
 * 结构：
 *   1. 主页（自绘 ArkUI 界面）或网页（每标签一个 ArkWeb Web 组件）
 *   2. 悬浮毛玻璃底栏
 *   3. 覆盖层：地址/搜索面板、标签页总览、菜单、历史、设置
 *
 * 想大改视觉：优先改 model/Tokens.ets 与 components/ 下的文件；
 * 这个文件主要负责浏览器逻辑和各类面板的内容。
 */
@Entry
@Component
struct Index {
  // ---- 主题 / 设计变量 ----
  @State tokens: Tokens = defaultTokens();
  @State wallpaperPreviews: Tokens[] = [];
  private previewCacheKey: string = '';
  @StorageProp('systemDark') @Watch('onSystemDarkChange') systemDark: boolean = false;

  // ---- 外观设置（持久化到 preferences）----
  @State themeMode: number = DEFAULT_THEME_MODE;
  @State accentIdx: number = DEFAULT_ACCENT_IDX;
  @State wallpaperIdx: number = DEFAULT_WALLPAPER_IDX;
  @State blurLevel: number = DEFAULT_BLUR_LEVEL;
  @State blurOn: boolean = DEFAULT_BLUR_ON;
  @State dockRadius: number = DEFAULT_DOCK_RADIUS;
  @State dynamicTint: boolean = DEFAULT_DYNAMIC_TINT;
  @State engineIdx: number = DEFAULT_ENGINE_IDX;
  @State fanSide: number = FAN_SIDE_FOLLOW;
  @State handSideRight: boolean = true;
  @State fanHintShown: boolean = false;

  // ---- 数据 ----
  @State quickLinks: QuickLink[] = defaultQuickLinks();
  @State history: HistoryItem[] = [];

  // ---- 标签页 ----
  @State tabs: TabItem[] = [];
  @State activeId: number = -1;

  // ---- 当前标签的镜像状态（底栏 / 覆盖层读取，避免进度回调反复重排标签数组）----
  @State isHomeTab: boolean = true;
  @State curDomain: string = '';
  @State curUrl: string = '';
  @State curSecure: boolean = false;
  @State curLoading: boolean = false;
  @State curProgress: number = 0;
  @State curCanBack: boolean = false;
  @State curCanForward: boolean = false;
  @State curError: boolean = false;
  @State curErrorText: string = '';
  @State curSslError: boolean = false;
  @State curErrorDomain: string = '';

  // ---- 覆盖层 ----
  @State sheet: string = OV_NONE;
  @State omniboxText: string = '';

  // ---- 窗口安全区 ----
  @State insetTop: number = 38;
  @State insetBottom: number = 18;

  // ---- 时间 ----
  @State nowMs: number = Date.now();

  private controllers: Map<number, webview.WebviewController> = new Map();
  private retryTimers: Map<number, number> = new Map();
  /** 一次性 SSL 放行标记：仅用于「继续访问」触发的下一次 SSL 回调 */
  private sslBypassTabs: Set<number> = new Set();
  private nextTabId: number = 1;
  private nextLinkId: number = 100;
  private pref: preferences.Preferences | null = null;
  private historyTimer: number = -1;
  private mainWin: window.Window | null = null;
  private barDark: boolean = false;
  private barsApplied: boolean = false;
  private flushTimer: number = -1;
  private historyDirty: boolean = false;
  private handDebounceTimer: number = -1;
  private handSubscribed: boolean = false;
  private permRequesting: boolean = false;
  private permDenied: boolean = false;
  /** 握持手感知回调：必须保持同一个函数引用，退前台时才能正确取消订阅 */
  private readonly handCallback: (status: motion.HoldingHandStatus) => void =
    (status: motion.HoldingHandStatus): void => {
      this.onHoldingHand(status);
    };
  private avoidAreaWin: window.Window | null = null;
  private pageAlive: boolean = true;
  /** 窗口避让区变化回调：保持稳定引用，页面销毁时可正确 off */
  private readonly avoidAreaCallback: (data: window.AvoidAreaOptions) => void =
    (data: window.AvoidAreaOptions): void => {
      const win = this.avoidAreaWin;
      if (!win) {
        return;
      }
      if (data.type === window.AvoidAreaType.TYPE_SYSTEM ||
        data.type === window.AvoidAreaType.TYPE_CUTOUT ||
        data.type === window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR) {
        this.applyAvoidAreas(win);
      }
    };

  // =========================================================================
  // 生命周期
  // =========================================================================

  aboutToAppear(): void {
    try {
      this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.NONE);
    } catch (e) {
      // 旧版本不支持时退回默认避让
    }
    this.loadStore();
    this.refreshTokens();
    this.initInsets();
    this.openInitialTab();
  }

  aboutToDisappear(): void {
    this.stopHistoryClock();
    if (this.handDebounceTimer >= 0) {
      clearTimeout(this.handDebounceTimer);
      this.handDebounceTimer = -1;
    }
    this.clearAllRetryTimers();
    this.sslBypassTabs.clear();
    this.pageAlive = false;
    if (this.avoidAreaWin) {
      try {
        this.avoidAreaWin.off('avoidAreaChange', this.avoidAreaCallback);
      } catch (e) {
        // ignore
      }
      this.avoidAreaWin = null;
    }
    this.flushNow();
    this.unsubscribeHand();
  }

  onBackPress(): boolean {
    if (this.sheet !== OV_NONE) {
      this.closeOverlay();
      return true;
    }
    const tab = this.activeTab();
    if (!tab) {
      return false;
    }
    if (!tab.isHome) {
      if (tab.canGoBack) {
        this.goBack();
        return true;
      }
      // 没有可后退的网页历史时回到主页（没有主页标签就把当前标签变成主页）
      this.goHome();
      return true;
    }
    return false;
  }

  /** 回到前台：如果条件满足，恢复握持手订阅（权限已授予时不会再次弹窗） */
  onPageShow(): void {
    this.maybeStartHandAwareness();
  }

  /** 退到后台：停止握持手订阅，不在后台占用传感器 */
  onPageHide(): void {
    if (this.handDebounceTimer >= 0) {
      clearTimeout(this.handDebounceTimer);
      this.handDebounceTimer = -1;
    }
    this.flushNow();
    this.unsubscribeHand();
  }

  onSystemDarkChange(): void {
    this.refreshTokens();
  }

  // =========================================================================
  // 存储
  // =========================================================================

  private prefNumber(key: string, fallback: number): number {
    const p = this.pref;
    if (!p) {
      return fallback;
    }
    try {
      const v = p.getSync(key, fallback);
      if (typeof v === 'number' && Number.isFinite(v)) {
        return v;
      }
    } catch (e) {
      logError('read preference failed: ' + key, e as BusinessError);
    }
    return fallback;
  }

  private prefBoolean(key: string, fallback: boolean): boolean {
    const p = this.pref;
    if (!p) {
      return fallback;
    }
    try {
      const v = p.getSync(key, fallback);
      if (typeof v === 'boolean') {
        return v;
      }
    } catch (e) {
      logError('read preference failed: ' + key, e as BusinessError);
    }
    return fallback;
  }

  private prefString(key: string, fallback: string): string {
    const p = this.pref;
    if (!p) {
      return fallback;
    }
    try {
      const v = p.getSync(key, fallback);
      if (typeof v === 'string') {
        return v;
      }
    } catch (e) {
      logError('read preference failed: ' + key, e as BusinessError);
    }
    return fallback;
  }

  private loadStore(): void {
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      this.pref = preferences.getPreferencesSync(ctx, { name: PREF_NAME });
    } catch (e) {
      logError('open preferences failed', e as BusinessError);
      this.pref = null;
      return;
    }
    if (!this.pref) {
      return;
    }

    // 每项独立读取：单个 key 类型不符或读取失败时只回退该 key 的默认值
    this.themeMode = this.prefNumber('themeMode', DEFAULT_THEME_MODE);
    this.accentIdx = this.prefNumber('accentIdx', DEFAULT_ACCENT_IDX);
    this.wallpaperIdx = this.prefNumber('wallpaperIdx', DEFAULT_WALLPAPER_IDX);
    this.blurLevel = this.prefNumber('blurLevel', DEFAULT_BLUR_LEVEL);
    this.blurOn = this.prefBoolean('blurOn', DEFAULT_BLUR_ON);
    this.dockRadius = this.prefNumber('dockRadius', DEFAULT_DOCK_RADIUS);
    this.dynamicTint = this.prefBoolean('dynamicTint', DEFAULT_DYNAMIC_TINT);
    this.engineIdx = this.prefNumber('engineIdx', DEFAULT_ENGINE_IDX);
    this.fanSide = this.prefNumber('fanSide', FAN_SIDE_FOLLOW);
    this.fanHintShown = this.prefBoolean('fanHintShown', false);

    const ql = this.prefString('quickLinks', '');
    if (ql.length > 0) {
      try {
        const parsed = parseQuickLinks(ql);
        if (parsed !== null) {
          this.quickLinks = parsed;
        }
      } catch (e) {
        logError('parse quickLinks failed', e as BusinessError);
      }
    }
    const hs = this.prefString('history', '');
    if (hs.length > 0) {
      try {
        const parsedH = parseHistory(hs);
        if (parsedH !== null) {
          this.history = parsedH;
        }
      } catch (e) {
        logError('parse history failed', e as BusinessError);
      }
    }

    const version = this.prefNumber('storeVersion', 0);
    if (version < STORE_VERSION) {
      this.savePref('storeVersion', STORE_VERSION);
    }

    // 兜底修正越界值
    if (this.accentIdx < 0 || this.accentIdx >= ACCENT_DEFS.length) {
      this.accentIdx = 0;
    }
    if (this.wallpaperIdx < 0 || this.wallpaperIdx >= WALLPAPER_DEFS.length) {
      this.wallpaperIdx = 0;
    }
    if (this.themeMode < 0 || this.themeMode > 2) {
      this.themeMode = 0;
    }
    if (this.blurLevel < 0 || this.blurLevel > 2) {
      this.blurLevel = 1;
    }
    if (this.engineIdx < 0 || this.engineIdx >= ENGINE_NAMES.length) {
      this.engineIdx = 0;
    }
    if (this.fanSide < 0 || this.fanSide > 2) {
      this.fanSide = FAN_SIDE_FOLLOW;
    }
    if (this.dockRadius < 18 || this.dockRadius > 32) {
      this.dockRadius = DEFAULT_DOCK_RADIUS;
    }
    for (let i = 0; i < this.quickLinks.length; i++) {
      if (this.quickLinks[i].id >= this.nextLinkId) {
        this.nextLinkId = this.quickLinks[i].id + 1;
      }
    }
  }

  private scheduleFlush(): void {
    if (this.flushTimer >= 0) {
      return;
    }
    this.flushTimer = setTimeout(() => {
      this.flushTimer = -1;
      this.flushNow();
    }, 500);
  }

  private flushNow(): void {
    if (this.flushTimer >= 0) {
      clearTimeout(this.flushTimer);
      this.flushTimer = -1;
    }
    const p = this.pref;
    if (!p) {
      return;
    }
    try {
      if (this.historyDirty) {
        p.putSync('history', JSON.stringify(this.history));
        this.historyDirty = false;
      }
      p.flush().catch((_e: BusinessError) => {
        logError('flush preferences failed', _e);
      });
    } catch (e) {
      logError('flush preferences failed', e as BusinessError);
    }
  }

  private savePref(key: string, value: preferences.ValueType): void {
    const p = this.pref;
    if (!p) {
      return;
    }
    try {
      p.putSync(key, value);
      this.scheduleFlush();
    } catch (e) {
      logError('save preference failed: ' + key, e as BusinessError);
    }
  }

  private saveQuickLinks(): void {
    try {
      this.savePref('quickLinks', JSON.stringify(this.quickLinks));
    } catch (e) {
      logError('save quickLinks failed', e as BusinessError);
    }
  }

  private saveHistory(): void {
    this.historyDirty = true;
    this.scheduleFlush();
  }

  // =========================================================================
  // 主题 / 设计变量
  // =========================================================================

  private isDarkNow(): boolean {
    return this.themeMode === 2 || (this.themeMode === 0 && this.systemDark);
  }

  private refreshTokens(): void {
    const dark = this.isDarkNow();
    const tk = buildTokens(dark, this.accentIdx, this.wallpaperIdx, this.blurLevel, this.blurOn, this.dockRadius);
    const tab = this.activeTab();
    tk.dockTintLine = tk.glassBorderSoft;
    if (tab && !tab.isHome && this.dynamicTint) {
      // 融合网页色彩：从 favicon 取出的主色给底栏地址胶囊描一圈同色细边
      const deep = tab.tintDeep.length > 0 ? tab.tintDeep : fallbackTint(tab.domain).deep;
      const lineHex = dark ? lighten(deep, 0.18) : deep;
      tk.dockTintLine = rgba(lineHex, dark ? 0.62 : 0.42);
    }
    tk.pageGlow = 'rgba(0,0,0,0)';
    tk.pageGlowSoft = 'rgba(0,0,0,0)';
    this.tokens = tk;
    this.refreshWallpaperPreviews();
    this.applySystemBars();
  }

  private previewTokens(wallpaperIdx: number): Tokens {
    return buildTokens(this.isDarkNow(), this.accentIdx, wallpaperIdx, this.blurLevel, this.blurOn, this.dockRadius);
  }

  /** 设置页壁纸缩略图只依赖明暗、强调色与玻璃设置；按这些输入缓存 4 套 Tokens */
  private refreshWallpaperPreviews(): void {
    const key = (this.isDarkNow() ? 'd' : 'l') + '|' + this.accentIdx + '|' + this.blurLevel + '|' +
      (this.blurOn ? '1' : '0');
    if (key === this.previewCacheKey && this.wallpaperPreviews.length === WALLPAPER_DEFS.length) {
      return;
    }
    this.previewCacheKey = key;
    const previews: Tokens[] = [];
    for (let i = 0; i < WALLPAPER_DEFS.length; i++) {
      previews.push(this.previewTokens(i));
    }
    this.wallpaperPreviews = previews;
  }

  private wallpaperPreview(wallpaperIdx: number): Tokens {
    if (wallpaperIdx >= 0 && wallpaperIdx < this.wallpaperPreviews.length) {
      return this.wallpaperPreviews[wallpaperIdx];
    }
    return this.previewTokens(wallpaperIdx);
  }

  private setThemeMode(mode: number): void {
    this.themeMode = mode;
    this.savePref('themeMode', mode);
    this.refreshTokens();
  }

  private setAccent(idx: number): void {
    this.accentIdx = idx;
    this.savePref('accentIdx', idx);
    this.refreshTokens();
  }

  private setWallpaper(idx: number): void {
    this.wallpaperIdx = idx;
    this.savePref('wallpaperIdx', idx);
    this.refreshTokens();
  }

  private setBlurLevel(level: number): void {
    this.blurLevel = level;
    this.savePref('blurLevel', level);
    this.refreshTokens();
  }

  private setBlurOn(on: boolean): void {
    if (this.blurOn === on) {
      return;
    }
    this.blurOn = on;
    this.savePref('blurOn', on);
    this.refreshTokens();
  }

  private setDockRadius(v: number, persist: boolean): void {
    const clamped = v < 18 ? 18 : (v > 32 ? 32 : v);
    if (this.dockRadius === clamped && !persist) {
      return;
    }
    this.dockRadius = clamped;
    if (persist) {
      this.savePref('dockRadius', clamped);
    }
    this.refreshTokens();
  }

  private setDynamicTint(on: boolean): void {
    if (this.dynamicTint === on) {
      return;
    }
    this.dynamicTint = on;
    this.savePref('dynamicTint', on);
    this.refreshTokens();
  }

  private setEngine(idx: number): void {
    this.engineIdx = idx;
    this.savePref('engineIdx', idx);
  }

  // -------------------------------------------------------------------------
  // 标签扇：触发侧设置 + 智感握姿（握持手感知）
  // -------------------------------------------------------------------------

  private fanSideRight(): boolean {
    if (this.fanSide === FAN_SIDE_LEFT) {
      return false;
    }
    if (this.fanSide === FAN_SIDE_RIGHT) {
      return true;
    }
    return this.handSideRight;
  }

  private setFanSide(idx: number): void {
    const v = idx < 0 || idx > 2 ? FAN_SIDE_FOLLOW : idx;
    if (this.fanSide === v) {
      if (v === FAN_SIDE_FOLLOW) {
        // 再次点「跟随握持手」时允许重新申请一次权限
        this.permDenied = false;
        this.maybeStartHandAwareness(true);
      }
      return;
    }
    this.fanSide = v;
    this.savePref('fanSide', v);
    if (v === FAN_SIDE_FOLLOW) {
      this.permDenied = false;
      this.maybeStartHandAwareness(true);
    } else {
      if (this.handDebounceTimer >= 0) {
        clearTimeout(this.handDebounceTimer);
        this.handDebounceTimer = -1;
      }
      this.unsubscribeHand();
    }
  }

  private hasGesturePermission(): boolean {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
      const manager = abilityAccessCtrl.createAtManager();
      const status = manager.checkAccessTokenSync(info.appInfo.accessTokenId, 'ohos.permission.DETECT_GESTURE');
      return status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch (e) {
      logError('check gesture permission failed', e as BusinessError);
      return false;
    }
  }

  /**
   * 只在「网页模式 + 标签 ≥ 2 + 跟随握持手」时申请权限并订阅握持手。
   * 被拒绝或设备不支持时停在右侧，不反复弹窗。
   */
  private maybeStartHandAwareness(allowRetry: boolean = false): void {
    if (this.fanSide !== FAN_SIDE_FOLLOW) {
      return;
    }
    if (this.isHomeTab || this.tabs.length < 2) {
      return;
    }
    if (this.handSubscribed || this.permRequesting) {
      return;
    }
    if (this.permDenied && !allowRetry) {
      return;
    }
    if (this.hasGesturePermission()) {
      this.subscribeHand();
      return;
    }
    if (this.permDenied) {
      return;
    }
    this.permRequesting = true;
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      const manager = abilityAccessCtrl.createAtManager();
      const perms: Permissions[] = ['ohos.permission.DETECT_GESTURE'];
      manager.requestPermissionsFromUser(ctx, perms).then((result) => {
        this.permRequesting = false;
        if (result.authResults.length > 0 && result.authResults[0] === 0) {
          this.permDenied = false;
          if (this.fanSide === FAN_SIDE_FOLLOW) {
            this.subscribeHand();
          }
        } else {
          this.permDenied = true;
          this.handSideRight = true;
        }
      }).catch((_e: BusinessError) => {
        logError('request gesture permission failed', _e);
        this.permRequesting = false;
        this.permDenied = true;
        this.handSideRight = true;
      });
    } catch (e) {
      logError('request gesture permission threw', e as BusinessError);
      this.permRequesting = false;
      this.permDenied = true;
      this.handSideRight = true;
    }
  }

  private subscribeHand(): void {
    if (this.handSubscribed) {
      return;
    }
    try {
      motion.on('holdingHandChanged', this.handCallback);
      this.handSubscribed = true;
    } catch (e) {
      // 801 设备不支持 / 201 权限被拒：停在右侧，不反复重试
      logWarn('motion holdingHandChanged subscribe failed');
      this.handSubscribed = false;
      this.permDenied = true;
      this.handSideRight = true;
    }
  }

  private unsubscribeHand(): void {
    if (!this.handSubscribed) {
      return;
    }
    try {
      motion.off('holdingHandChanged', this.handCallback);
    } catch (e) {
      logError('motion unsubscribe failed', e as BusinessError);
    }
    this.handSubscribed = false;
  }

  /**
   * 握持手规则：左手 → 左侧；右手 / 双手 / 未握持 / 未知 → 右侧。
   * 250ms 防抖后再切边，避免握持变化时把手左右抖动。
   */
  private onHoldingHand(status: motion.HoldingHandStatus): void {
    if (this.fanSide !== FAN_SIDE_FOLLOW) {
      return;
    }
    const right = status !== motion.HoldingHandStatus.LEFT_HAND_HELD;
    if (this.handDebounceTimer >= 0) {
      clearTimeout(this.handDebounceTimer);
    }
    this.handDebounceTimer = setTimeout(() => {
      this.handDebounceTimer = -1;
      if (this.fanSide !== FAN_SIDE_FOLLOW) {
        return;
      }
      if (this.handSideRight !== right) {
        this.handSideRight = right;
      }
    }, 250);
  }

  private finishFanHint(): void {
    if (this.fanHintShown) {
      return;
    }
    this.fanHintShown = true;
    this.savePref('fanHintShown', true);
  }

  private resetAppearance(): void {
    this.themeMode = DEFAULT_THEME_MODE;
    this.accentIdx = DEFAULT_ACCENT_IDX;
    this.wallpaperIdx = DEFAULT_WALLPAPER_IDX;
    this.blurLevel = DEFAULT_BLUR_LEVEL;
    this.blurOn = DEFAULT_BLUR_ON;
    this.dockRadius = DEFAULT_DOCK_RADIUS;
    this.dynamicTint = DEFAULT_DYNAMIC_TINT;
    this.savePref('themeMode', this.themeMode);
    this.savePref('accentIdx', this.accentIdx);
    this.savePref('wallpaperIdx', this.wallpaperIdx);
    this.savePref('blurLevel', this.blurLevel);
    this.savePref('blurOn', this.blurOn);
    this.savePref('dockRadius', this.dockRadius);
    this.savePref('dynamicTint', this.dynamicTint);
    this.refreshTokens();
    this.toast('已恢复默认外观');
  }

  private onSegmentPick(group: number, idx: number): void {
    if (group === 0) {
      this.setThemeMode(idx);
    } else if (group === 1) {
      this.setBlurLevel(idx);
    } else if (group === 2) {
      this.setFanSide(idx);
    }
  }

  private onToggle(kind: number, on: boolean): void {
    if (kind === 0) {
      this.setBlurOn(on);
    } else if (kind === 1) {
      this.setDynamicTint(on);
    }
  }

  // =========================================================================
  // 窗口：安全区 + 状态栏
  // =========================================================================

  private initInsets(): void {
    this.pageAlive = true;
    try {
      window.getLastWindow(getContext(this) as common.UIAbilityContext).then((win: window.Window) => {
        if (!this.pageAlive) {
          return;
        }
        this.avoidAreaWin = win;
        if (!this.mainWin) {
          this.mainWin = win;
        }
        this.applyAvoidAreas(win);
        try {
          win.on('avoidAreaChange', this.avoidAreaCallback);
        } catch (e) {
          logError('avoidAreaChange listen failed', e as BusinessError);
        }
      }).catch((_e: BusinessError) => {
        logError('getLastWindow for insets failed', _e);
        this.insetTop = 38;
        this.insetBottom = 16;
      });
    } catch (e) {
      logError('initInsets failed', e as BusinessError);
      this.insetTop = 38;
      this.insetBottom = 16;
    }
  }

  private applyAvoidAreas(win: window.Window): void {
    try {
      const sys = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const cut = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
      const nav = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      const ui = this.getUIContext();
      const top = Math.max(ui.px2vp(sys.topRect.height), ui.px2vp(cut.topRect.height));
      const bottom = ui.px2vp(nav.bottomRect.height);
      this.insetTop = top > 0 ? top : 38;
      this.insetBottom = bottom > 0 ? bottom : 16;
    } catch (e) {
      logError('applyAvoidAreas failed', e as BusinessError);
      this.insetTop = 38;
      this.insetBottom = 16;
    }
  }


  private applySystemBars(): void {
    const dark = this.isDarkNow();
    if (this.barsApplied && this.barDark === dark) {
      return;
    }
    const cached = this.mainWin;
    if (cached) {
      this.applySystemBarProps(cached, dark);
      return;
    }
    try {
      window.getLastWindow(getContext(this) as common.UIAbilityContext).then((win: window.Window) => {
        const target = this.mainWin ? this.mainWin : win;
        this.mainWin = target;
        this.applySystemBarProps(target, this.isDarkNow());
      }).catch((_e: BusinessError) => {
        logError('getLastWindow for system bars failed', _e);
      });
    } catch (e) {
      logError('applySystemBars failed', e as BusinessError);
    }
  }

  private applySystemBarProps(win: window.Window, dark: boolean): void {
    const color = dark ? '#F2F6FD' : '#0D1626';
    try {
      win.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        statusBarContentColor: color,
        navigationBarColor: '#00000000',
        navigationBarContentColor: color
      }).catch((_e: BusinessError) => {
        logError('setWindowSystemBarProperties failed', _e);
      });
      this.barDark = dark;
      this.barsApplied = true;
    } catch (e) {
      logError('applySystemBarProps failed', e as BusinessError);
    }
  }

  // =========================================================================
  // 提示
  // =========================================================================

  private toast(msg: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 1800 });
    } catch (e) {
      // ignore
    }
  }

  // =========================================================================
  // 标签页管理
  // =========================================================================

  private findTab(id: number): TabItem | undefined {
    for (let i = 0; i < this.tabs.length; i++) {
      if (this.tabs[i].id === id) {
        return this.tabs[i];
      }
    }
    return undefined;
  }

  private activeTab(): TabItem | undefined {
    return this.findTab(this.activeId);
  }

  private touchTabs(): void {
    this.tabs = this.tabs.slice();
  }

  private getController(tabId: number): webview.WebviewController {
    const existing = this.controllers.get(tabId);
    if (existing) {
      return existing;
    }
    const created = new webview.WebviewController();
    this.controllers.set(tabId, created);
    return created;
  }

  private clearRetryTimer(tabId: number): void {
    const timer = this.retryTimers.get(tabId);
    if (timer !== undefined) {
      clearTimeout(timer);
      this.retryTimers.delete(tabId);
    }
  }

  private clearAllRetryTimers(): void {
    this.retryTimers.forEach((timer: number) => {
      clearTimeout(timer);
    });
    this.retryTimers.clear();
  }

  private clearSslBypass(tabId: number): void {
    this.sslBypassTabs.delete(tabId);
  }

  /** 控制器刚创建、Web 还没挂载时延迟重试；标签关闭 / 回主页 / 销毁时清理定时器，避免重建 controller */
  private scheduleLoadRetry(tabId: number, url: string): void {
    this.clearRetryTimer(tabId);
    const timer = setTimeout(() => {
      this.retryTimers.delete(tabId);
      const tab = this.findTab(tabId);
      if (!tab || tab.isHome || !tab.hasWeb) {
        return;
      }
      try {
        this.getController(tabId).loadUrl(url);
      } catch (e) {
        // ignore
      }
    }, 220);
    this.retryTimers.set(tabId, timer);
  }

  private openInitialTab(): void {
    if (this.tabs.length === 0) {
      const t = new TabItem();
      t.id = this.nextTabId;
      this.nextTabId += 1;
      t.isHome = true;
      t.title = '主页';
      t.createdAt = Date.now();
      t.lastUsed = t.createdAt;
      this.tabs.push(t);
      this.activeId = t.id;
      this.touchTabs();
      this.syncChrome(t);
      this.refreshTokens();
    }
  }

  private createHomeTab(activate: boolean): TabItem | undefined {
    if (this.tabs.length >= MAX_TABS) {
      this.toast('最多同时打开 ' + MAX_TABS + ' 个标签页');
      return undefined;
    }
    const t = new TabItem();
    t.id = this.nextTabId;
    this.nextTabId += 1;
    t.isHome = true;
    t.title = '主页';
    t.createdAt = Date.now();
    t.lastUsed = t.createdAt;
    this.tabs.push(t);
    if (activate) {
      this.activeId = t.id;
    }
    this.touchTabs();
    if (activate) {
      this.syncChrome(t);
      this.refreshTokens();
    }
    return t;
  }

  private syncChrome(tab: TabItem | undefined): void {
    if (!tab) {
      this.isHomeTab = true;
      this.curDomain = '';
      this.curUrl = '';
      this.curSecure = false;
      this.curLoading = false;
      this.curProgress = 0;
      this.curCanBack = false;
      this.curCanForward = false;
      this.curError = false;
      this.curErrorText = '';
      this.curSslError = false;
      this.curErrorDomain = '';
      return;
    }
    this.isHomeTab = tab.isHome;
    this.curDomain = tab.domain.length > 0 ? tab.domain : getDomain(tab.url);
    this.curUrl = tab.url;
    this.curSecure = getScheme(tab.url) === 'https';
    this.curLoading = tab.loading;
    this.curProgress = tab.progress;
    this.curCanBack = tab.canGoBack;
    this.curCanForward = tab.canGoForward;
    this.curError = tab.error;
    this.curErrorText = tab.errorText;
    this.curSslError = tab.sslError;
    this.curErrorDomain = tab.domain;
    this.maybeStartHandAwareness();
  }

  private switchTab(id: number): void {
    const tab = this.findTab(id);
    if (!tab) {
      return;
    }
    tab.lastUsed = Date.now();
    this.activeId = id;
    this.closeOverlay();
    this.syncChrome(tab);
    this.refreshTokens();
    this.touchTabs();
  }

  private closeTab(id: number): void {
    const idx = this.tabs.findIndex((t: TabItem) => t.id === id);
    if (idx < 0) {
      return;
    }
    const wasActive = this.activeId === id;
    this.clearRetryTimer(id);
    this.clearSslBypass(id);
    this.controllers.delete(id);
    this.tabs.splice(idx, 1);
    if (this.tabs.length === 0) {
      const t = new TabItem();
      t.id = this.nextTabId;
      this.nextTabId += 1;
      t.isHome = true;
      t.title = '主页';
      t.createdAt = Date.now();
      t.lastUsed = t.createdAt;
      this.tabs.push(t);
      this.activeId = t.id;
    } else if (wasActive) {
      const nextIdx = idx < this.tabs.length ? idx : idx - 1;
      this.activeId = this.tabs[nextIdx].id;
      this.tabs[nextIdx].lastUsed = Date.now();
    }
    this.touchTabs();
    this.syncChrome(this.activeTab());
    this.refreshTokens();
  }

  /**
   * 新建网页标签。
   * blankSource 为 true 时 Web 的 src 留空，由 ArkWeb 内核通过 onWindowNew 绑定的控制器加载目标页，
   * 避免与内核的导航请求重复加载。
   */
  private openNewTab(url: string, blankSource: boolean = false): TabItem | undefined {
    if (this.tabs.length >= MAX_TABS) {
      this.toast('最多同时打开 ' + MAX_TABS + ' 个标签页');
      return undefined;
    }
    const t = new TabItem();
    t.id = this.nextTabId;
    this.nextTabId += 1;
    t.isHome = false;
    t.hasWeb = true;
    t.initialUrl = blankSource ? '' : url;
    t.url = url;
    t.domain = getDomain(url);
    t.loading = true;
    t.progress = 8;
    t.createdAt = Date.now();
    t.lastUsed = t.createdAt;
    const tint = fallbackTint(t.domain);
    t.tintPastel = tint.pastel;
    t.tintDeep = tint.deep;
    this.tabs.push(t);
    this.activeId = t.id;
    this.closeOverlay();
    this.touchTabs();
    this.syncChrome(t);
    this.refreshTokens();
    return t;
  }

  /**
   * 导航到已经解析好的绝对地址。
   * 主页标签第一次导航时创建 Web 组件；已有网页的标签直接 loadUrl。
   */
  private navigate(url: string, tabId?: number): void {
    const target = url.trim();
    if (target.length === 0) {
      return;
    }
    const targetId = tabId !== undefined ? tabId : this.activeId;
    const tab = this.findTab(targetId);
    if (!tab) {
      return;
    }
    this.clearRetryTimer(tab.id);
    this.clearSslBypass(tab.id);
    tab.lastUsed = Date.now();
    this.closeOverlay();
    if (!tab.hasWeb) {
      tab.isHome = false;
      tab.hasWeb = true;
      tab.initialUrl = target;
      tab.url = target;
      tab.domain = getDomain(target);
      tab.title = '';
      tab.loading = true;
      tab.progress = 8;
      tab.error = false;
      tab.errorText = '';
      tab.sslError = false;
      tab.canGoBack = false;
      tab.canGoForward = false;
      tab.attached = false;
      const tint = fallbackTint(tab.domain);
      tab.tintPastel = tint.pastel;
      tab.tintDeep = tint.deep;
      this.activeId = tab.id;
      this.touchTabs();
      this.syncChrome(tab);
      this.refreshTokens();
      return;
    }

    this.activeId = tab.id;
    if (tab.error || tab.sslError) {
      tab.error = false;
      tab.errorText = '';
      tab.sslError = false;
      tab.loading = true;
      tab.progress = 10;
    }
    try {
      this.getController(tab.id).loadUrl(target);
    } catch (e) {
      logWarn('loadUrl before Web attach; scheduling retry');
      logError('navigate loadUrl failed', e as BusinessError);
      // 控制器刚创建、Web 还没挂载时，稍后重试
      this.scheduleLoadRetry(tab.id, target);
    }
    this.syncChrome(tab);
    this.touchTabs();
    this.refreshTokens();
  }

  private goBack(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome) {
      return;
    }
    try {
      this.getController(tab.id).backward();
    } catch (e) {
      logError('goBack failed', e as BusinessError);
    }
  }

  private goForward(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome) {
      return;
    }
    try {
      this.getController(tab.id).forward();
    } catch (e) {
      logError('goForward failed', e as BusinessError);
    }
  }

  private reloadActive(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome) {
      return;
    }
    tab.error = false;
    tab.errorText = '';
    tab.sslError = false;
    tab.loading = true;
    tab.progress = 10;
    this.curError = false;
    this.curErrorText = '';
    this.curSslError = false;
    this.curLoading = true;
    this.curProgress = 10;
    this.clearRetryTimer(tab.id);
    this.clearSslBypass(tab.id);
    try {
      this.getController(tab.id).refresh();
    } catch (e) {
      logError('reloadActive refresh failed', e as BusinessError);
      this.scheduleLoadRetry(tab.id, tab.url);
    }
  }

  /** 回到主页：有主页标签就切过去，没有就把当前标签改回主页 */
  private goHome(): void {
    const home = this.tabs.find((t: TabItem) => t.isHome);
    if (home) {
      home.lastUsed = Date.now();
      this.activeId = home.id;
      this.closeOverlay();
      this.syncChrome(home);
      this.refreshTokens();
      this.touchTabs();
      return;
    }
    const tab = this.activeTab();
    if (!tab) {
      return;
    }
    tab.lastUsed = Date.now();
    this.clearRetryTimer(tab.id);
    this.clearSslBypass(tab.id);
    this.controllers.delete(tab.id);
    tab.isHome = true;
    tab.hasWeb = false;
    tab.initialUrl = '';
    tab.url = '';
    tab.title = '主页';
    tab.domain = '';
    tab.loading = false;
    tab.progress = 0;
    tab.canGoBack = false;
    tab.canGoForward = false;
    tab.error = false;
    tab.errorText = '';
    tab.sslError = false;
    tab.attached = false;
    tab.tintPastel = '';
    tab.tintDeep = '';
    this.closeOverlay();
    this.touchTabs();
    this.syncChrome(tab);
    this.refreshTokens();
  }

  // =========================================================================
  // Web 事件
  // =========================================================================

  private handleAttached(tabId: number): void {
    const tab = this.findTab(tabId);
    if (tab) {
      tab.attached = true;
    }
    // 明确允许网页所有方向的滚动（触摸滑动、滚动条、代码滚动）
    try {
      this.getController(tabId).setScrollable(true);
    } catch (e) {
      logWarn('setScrollable failed after attach');
    }
  }

  private applyHostTintIfChanged(tab: TabItem, newDomain: string): boolean {
    if (newDomain === tab.domain) {
      return false;
    }
    const tint = fallbackTint(newDomain);
    tab.tintPastel = tint.pastel;
    tab.tintDeep = tint.deep;
    return true;
  }

  private handlePageBegin(tabId: number, url: string): void {
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    const finalUrl = url.length > 0 ? url : tab.url;
    const newDomain = getDomain(finalUrl);
    const hostChanged = this.applyHostTintIfChanged(tab, newDomain);
    tab.url = finalUrl;
    tab.domain = newDomain;
    tab.loading = true;
    tab.progress = tab.progress > 6 ? tab.progress : 6;
    tab.error = false;
    tab.errorText = '';
    tab.sslError = false;
    if (this.activeId === tabId) {
      this.isHomeTab = false;
      this.curDomain = newDomain;
      this.curUrl = finalUrl;
      this.curSecure = getScheme(finalUrl) === 'https';
      this.curLoading = true;
      this.curProgress = tab.progress;
      this.curError = false;
      this.curErrorText = '';
      this.curSslError = false;
      this.curErrorDomain = newDomain;
      if (hostChanged) {
        this.refreshTokens();
      } else {
        this.applySystemBars();
      }
    }
  }

  private handlePageEnd(tabId: number, url: string): void {
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    this.clearSslBypass(tabId);
    const ctrl = this.getController(tabId);
    tab.attached = true;
    let finalUrl = url;
    try {
      const current = ctrl.getUrl();
      if (current && current.length > 0) {
        finalUrl = current;
      }
    } catch (e) {
      // ignore
    }
    if (finalUrl.length === 0) {
      finalUrl = tab.url;
    }
    tab.url = finalUrl;
    tab.domain = getDomain(finalUrl);
    let title = '';
    try {
      title = ctrl.getTitle();
    } catch (e) {
      title = '';
    }
    if (title && title.length > 0) {
      tab.title = title;
    } else if (tab.title.length === 0) {
      tab.title = tab.domain.length > 0 ? tab.domain : finalUrl;
    }
    tab.loading = false;
    tab.progress = 100;
    try {
      tab.canGoBack = ctrl.accessBackward();
      tab.canGoForward = ctrl.accessForward();
    } catch (e) {
      // ignore
    }
    if (!tab.error) {
      this.addHistory(tab);
    }
    this.touchTabs();
    if (this.activeId === tabId) {
      this.syncChrome(tab);
    }
  }

  private handleProgress(tabId: number, progress: number): void {
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    tab.progress = progress;
    if (this.activeId === tabId) {
      this.curProgress = progress;
      this.curLoading = progress < 100;
    }
  }

  private handleTitle(tabId: number, title: string): void {
    if (!title || title.length === 0) {
      return;
    }
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    if (tab.title !== title) {
      tab.title = title;
      this.touchTabs();
    }
  }

  private handleFavicon(tabId: number, pixelMap: image.PixelMap): void {
    try {
      effectKit.createColorPicker(pixelMap).then((picker: effectKit.ColorPicker) => {
        let tint = new TintDef('', '');
        try {
          const high = picker.getHighestSaturationColor();
          tint = tintFromRgb(high.red, high.green, high.blue);
          if (tint.pastel.length === 0) {
            const main = picker.getMainColorSync();
            tint = tintFromRgb(main.red, main.green, main.blue);
          }
        } catch (e) {
          logWarn('favicon color picker failed');
          tint = new TintDef('', '');
        }
        if (tint.pastel.length === 0) {
          return;
        }
        const tab = this.findTab(tabId);
        if (!tab) {
          return;
        }
        tab.tintPastel = tint.pastel;
        tab.tintDeep = tint.deep;
        if (this.activeId === tabId) {
          this.refreshTokens();
        }
        this.touchTabs();
      }).catch((_e: BusinessError) => {
        logError('favicon color picker failed', _e);
      });
    } catch (e) {
      logError('favicon color picker threw', e as BusinessError);
    }
  }

  private handleError(tabId: number, event: OnErrorReceiveEvent): void {
    let mainFrame = true;
    let code = 0;
    let info = '';
    try {
      mainFrame = event.request.isMainFrame();
      code = event.error.getErrorCode();
      info = event.error.getErrorInfo();
    } catch (e) {
      // ignore
    }
    if (!mainFrame) {
      return;
    }
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    tab.error = true;
    tab.errorText = tab.sslError
      ? '网站的安全证书未通过验证，继续访问可能泄露你的信息'
      : describeNetError(code, info);
    tab.loading = false;
    tab.progress = 0;
    if (tab.title.length === 0) {
      tab.title = tab.domain.length > 0 ? tab.domain : tab.url;
    }
    this.touchTabs();
    if (this.activeId === tabId) {
      this.syncChrome(tab);
      this.applySystemBars();
    }
  }

  /** 证书校验失败时的错误页状态：保留「继续访问」入口所需的 sslError 标记 */
  private markSslError(tab: TabItem): void {
    tab.error = true;
    tab.sslError = true;
    tab.errorText = '网站的安全证书未通过验证，继续访问可能泄露你的信息';
    tab.loading = false;
    tab.progress = 0;
    if (tab.title.length === 0) {
      tab.title = tab.domain.length > 0 ? tab.domain : tab.url;
    }
  }

  /**
   * 用户明确点击「继续访问」后的单次放行：
   * 记录一次性标记并重新加载，下一次 SSL 回调调用 handleConfirm 后立即消费标记。
   */
  private continueInsecure(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome || !tab.error || !tab.sslError) {
      return;
    }
    this.clearRetryTimer(tab.id);
    this.sslBypassTabs.add(tab.id);
    tab.error = false;
    tab.errorText = '';
    tab.sslError = false;
    tab.loading = true;
    tab.progress = 10;
    this.syncChrome(tab);
    this.touchTabs();
    try {
      this.getController(tab.id).refresh();
    } catch (e) {
      this.clearSslBypass(tab.id);
      logError('ssl continue refresh failed', e as BusinessError);
      this.markSslError(tab);
      this.syncChrome(tab);
      this.touchTabs();
    }
  }

  private handleSslError(tabId: number, event: OnSslErrorEventReceiveEvent): void {
    const tab = this.findTab(tabId);
    if (!tab) {
      try {
        event.handler.handleCancel();
      } catch (e) {
        logError('ssl handleCancel failed', e as BusinessError);
      }
      return;
    }
    if (this.sslBypassTabs.has(tabId)) {
      this.clearSslBypass(tabId);
      try {
        event.handler.handleConfirm();
      } catch (e) {
        logError('ssl handleConfirm failed', e as BusinessError);
        this.markSslError(tab);
        this.touchTabs();
        if (this.activeId === tabId) {
          this.syncChrome(tab);
        }
        this.toast('无法继续访问该网站');
        return;
      }
      tab.error = false;
      tab.errorText = '';
      tab.sslError = false;
      tab.loading = true;
      tab.progress = 10;
      if (this.activeId === tabId) {
        this.syncChrome(tab);
      }
      this.touchTabs();
      this.toast('已忽略证书警告，继续访问');
      return;
    }
    try {
      // 默认停止加载，仅在用户明确点击「继续访问」后放行一次
      event.handler.handleCancel();
    } catch (e) {
      logError('ssl handleCancel failed', e as BusinessError);
    }
    this.markSslError(tab);
    this.touchTabs();
    if (this.activeId === tabId) {
      this.syncChrome(tab);
    }
  }

  private handleHistoryAccessed(tabId: number, event: OnRefreshAccessedHistoryEvent): void {
    const tab = this.findTab(tabId);
    if (!tab) {
      return;
    }
    if (event.url && event.url.length > 0 && event.url !== tab.url) {
      const newDomain = getDomain(event.url);
      const hostChanged = this.applyHostTintIfChanged(tab, newDomain);
      tab.url = event.url;
      tab.domain = newDomain;
      if (this.activeId === tabId) {
        this.curUrl = tab.url;
        this.curDomain = newDomain;
        this.curSecure = getScheme(tab.url) === 'https';
        if (hostChanged) {
          this.refreshTokens();
        }
      }
    }
    try {
      const ctrl = this.getController(tabId);
      tab.canGoBack = ctrl.accessBackward();
      tab.canGoForward = ctrl.accessForward();
      if (this.activeId === tabId) {
        this.curCanBack = tab.canGoBack;
        this.curCanForward = tab.canGoForward;
      }
    } catch (e) {
      // ignore
    }
    this.touchTabs();
  }

  private releaseWindowHandler(event: OnWindowNewEvent): void {
    try {
      // 通知 Web 内核不创建子窗口，避免渲染进程一直等待而阻塞
      event.handler.setWebController(null);
    } catch (e) {
      // ignore
    }
  }

  private handleWindowNew(event: OnWindowNewEvent): void {
    let url = '';
    try {
      url = event.targetUrl;
    } catch (e) {
      url = '';
    }
    const target = url.trim();
    if (target.length === 0) {
      this.releaseWindowHandler(event);
      return;
    }
    const tab = this.openNewTab(target, true);
    if (!tab) {
      this.releaseWindowHandler(event);
      return;
    }
    try {
      event.handler.setWebController(this.getController(tab.id));
    } catch (e) {
      // 绑定失败时通知内核放弃新窗口，并清理刚创建的标签
      this.releaseWindowHandler(event);
      this.closeTab(tab.id);
    }
  }

  private handlePermissionRequest(event: OnPermissionRequestEvent): void {
    try {
      if (event && event.request) {
        event.request.deny();
      }
    } catch (e) {
      logError('deny permission request failed', e as BusinessError);
    }
    this.toast('当前版本不支持网页摄像头 / 麦克风等权限请求');
  }

  private handleGeolocationShow(event: OnGeolocationShowEvent): void {
    try {
      if (event && event.geolocation) {
        event.geolocation.invoke(event.origin, false, false);
      }
    } catch (e) {
      logError('deny geolocation request failed', e as BusinessError);
    }
    this.toast('当前版本不支持网页定位请求');
  }

  private handleDownload(event: OnDownloadStartEvent): void {
    let url = '';
    try {
      url = event.url;
    } catch (e) {
      url = '';
    }
    if (url.length > 0 && (url.startsWith('http://') || url.startsWith('https://'))) {
      this.toast('下载链接已交给系统浏览器处理');
      this.openExternal(url);
    } else {
      this.toast('暂不支持这种下载链接');
    }
  }

  private handleLoadIntercept(event: OnLoadInterceptEvent): boolean {
    let url = '';
    let mainFrame = false;
    try {
      url = event.data.getRequestUrl();
      mainFrame = event.data.isMainFrame();
    } catch (e) {
      return false;
    }
    if (!mainFrame) {
      return false;
    }
    const scheme = getScheme(url);
    if (scheme.length === 0 || isWebUrl(url)) {
      return false;
    }
    if (EXTERNAL_SCHEMES.indexOf(scheme) < 0) {
      this.toast('暂不支持打开此链接');
      return true;
    }
    // tel: / mailto: / sms: 交给系统能力处理
    this.openExternal(url);
    return true;
  }

  private async chooseFiles(event: OnShowFileSelectorEvent): Promise<void> {
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 9;
      const result = await picker.select(options);
      event.result.handleFileList(result.photoUris);
    } catch (e) {
      logError('chooseFiles failed', e as BusinessError);
      event.result.handleFileList([]);
    }
  }

  private openExternal(url: string): void {
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      ctx.startAbility({ action: 'ohos.want.action.viewData', uri: url }).catch((_e: BusinessError) => {
        logError('openExternal startAbility failed', _e);
        this.toast('没有找到可以打开该链接的应用');
      });
    } catch (e) {
      logError('openExternal failed', e as BusinessError);
      this.toast('无法打开这个链接');
    }
  }

  private addHistory(tab: TabItem): void {
    if (tab.isHome || tab.error) {
      return;
    }
    const scheme = getScheme(tab.url);
    if (scheme !== 'http' && scheme !== 'https') {
      return;
    }
    const item = new HistoryItem();
    item.title = tab.title.length > 0 ? tab.title : tab.domain;
    item.url = tab.url;
    item.time = Date.now();
    item.tintPastel = tab.tintPastel;
    item.tintDeep = tab.tintDeep;
    const rest = this.history.filter((h: HistoryItem) => h.url !== item.url);
    rest.unshift(item);
    this.history = rest.slice(0, MAX_HISTORY);
    this.saveHistory();
  }

  // =========================================================================
  // 主页快捷方式 / 历史 / 菜单动作
  // =========================================================================

  private removeQuickLink(id: number): void {
    this.quickLinks = this.quickLinks.filter((l: QuickLink) => l.id !== id);
    this.saveQuickLinks();
    this.toast('已从常去移除');
  }

  private confirmRemoveQuick(link: QuickLink): void {
    AlertDialog.show({
      title: '移除快捷方式',
      message: '不再在「常去」显示「' + link.label + '」？可以在网页菜单里点「添加到常去」重新添加。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '移除',
        fontColor: this.tokens.danger,
        action: () => {
          this.removeQuickLink(link.id);
        }
      }
    });
  }

  private addToHome(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome || tab.url.length === 0) {
      return;
    }
    for (let i = 0; i < this.quickLinks.length; i++) {
      if (this.quickLinks[i].url === tab.url) {
        this.toast('这个网页已经在「常去」里了');
        this.closeOverlay();
        return;
      }
    }
    if (this.quickLinks.length >= MAX_QUICK_LINKS) {
      this.toast('「常去」最多 ' + MAX_QUICK_LINKS + ' 个，长按可移除不需要的');
      return;
    }
    const rawLabel = tab.title.length > 0 ? tab.title : tab.domain;
    const label = sliceChars(rawLabel.trim(), 6).trim();
    const letter = firstLetter(label, tab.domain);
    const color = tab.tintDeep.length > 0 ? tab.tintDeep : fallbackTint(tab.domain).deep;
    const link = new QuickLink(this.nextLinkId, label, tab.url, letter, color);
    this.nextLinkId += 1;
    const next = this.quickLinks.slice();
    next.push(link);
    this.quickLinks = next;
    this.saveQuickLinks();
    this.closeOverlay();
    this.toast('已添加到常去');
  }

  private copyPlainText(text: string, successMsg: string): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.toast(successMsg);
      }).catch((_e: BusinessError) => {
        logError('copy to clipboard failed', _e);
        this.toast('复制失败');
      });
    } catch (e) {
      logError('copy to clipboard failed', e as BusinessError);
      this.toast('复制失败');
    }
  }

  private copyUrl(): void {
    const tab = this.activeTab();
    if (!tab || tab.url.length === 0) {
      return;
    }
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, tab.url);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.toast('链接已复制');
      }).catch((_e: BusinessError) => {
        logError('copy url failed', _e);
        this.toast('复制失败');
      });
    } catch (e) {
      logError('copy url failed', e as BusinessError);
      this.toast('复制失败');
    }
  }

  private openCurrentExternal(): void {
    const tab = this.activeTab();
    if (!tab || tab.isHome || tab.url.length === 0) {
      return;
    }
    this.closeOverlay();
    this.openExternal(tab.url);
  }

  private confirmClearHistory(): void {
    AlertDialog.show({
      title: '清空历史记录',
      message: '将删除全部 ' + this.history.length + ' 条浏览记录，且无法恢复。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空',
        fontColor: this.tokens.danger,
        action: () => {
          this.history = [];
          this.saveHistory();
          this.flushNow();
          this.toast('历史记录已清空');
        }
      }
    });
  }

  private confirmClearBrowsingData(): void {
    AlertDialog.show({
      title: '清除浏览数据',
      message: '将清除所有 Cookie、网页缓存、网站存储数据和浏览历史，且无法恢复。外观与常去快捷方式会保留。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清除',
        fontColor: this.tokens.danger,
        action: () => {
          this.clearBrowsingData();
        }
      }
    });
  }

  private clearBrowsingData(): void {
    let failed = false;
    try {
      webview.WebCookieManager.clearAllCookiesSync();
    } catch (e) {
      failed = true;
    }
    try {
      webview.WebStorage.deleteAllData();
    } catch (e) {
      failed = true;
    }
    try {
      webview.WebviewController.removeAllCache(true);
    } catch (e) {
      failed = true;
    }
    this.controllers.forEach((controller: webview.WebviewController) => {
      try {
        controller.clearHistory();
      } catch (e) {
        // 尚未挂载到 Web 组件的 controller 会抛错，忽略即可
      }
    });
    this.history = [];
    this.saveHistory();
    this.flushNow();
    if (failed) {
      this.toast('部分浏览数据清除失败，请重试');
    } else {
      this.toast('浏览数据已清除');
    }
  }

  private menuAction(kind: number): void {
    if (kind === 0) {
      this.closeOverlay();
      this.reloadActive();
    } else if (kind === 1) {
      this.copyUrl();
      this.closeOverlay();
    } else if (kind === 2) {
      this.addToHome();
    } else if (kind === 3) {
      this.openCurrentExternal();
    } else if (kind === 4) {
      this.openHistory();
    } else if (kind === 5) {
      this.sheet = OV_SETTINGS;
      this.applySystemBars();
    } else if (kind === 6) {
      this.sheet = OV_MANAGE;
      this.applySystemBars();
    } else if (kind === 7) {
      this.sheet = OV_TABS;
      this.applySystemBars();
    }
  }

  // =========================================================================
  // 覆盖层开关
  // =========================================================================

  private startHistoryClock(): void {
    this.stopHistoryClock();
    this.nowMs = Date.now();
    this.historyTimer = setInterval(() => {
      this.nowMs = Date.now();
    }, 60000);
  }

  private stopHistoryClock(): void {
    if (this.historyTimer >= 0) {
      clearInterval(this.historyTimer);
      this.historyTimer = -1;
    }
  }

  private closeOverlay(): void {
    if (this.sheet === OV_OMNIBOX) {
      // 先让输入框失焦，软键盘会跟着收起
      try {
        this.getUIContext().getFocusController().clearFocus();
      } catch (e) {
        // ignore
      }
    }
    this.stopHistoryClock();
    this.sheet = OV_NONE;
    this.applySystemBars();
  }

  private openOmnibox(prefillCurrent: boolean): void {
    const tab = this.activeTab();
    this.omniboxText = prefillCurrent && tab && !tab.isHome ? tab.url : '';
    this.sheet = OV_OMNIBOX;
    this.applySystemBars();
  }

  private openTabsOverlay(): void {
    this.sheet = OV_TABS;
    this.applySystemBars();
  }

  private openMenu(): void {
    this.sheet = OV_MENU;
    this.applySystemBars();
  }

  private openHistory(): void {
    this.startHistoryClock();
    this.sheet = OV_HISTORY;
    this.applySystemBars();
  }

  private openSettings(): void {
    this.sheet = OV_SETTINGS;
    this.applySystemBars();
  }

  private openMore(): void {
    this.sheet = OV_MORE;
    this.applySystemBars();
  }

  private openQuick(): void {
    this.sheet = OV_QUICK;
    this.applySystemBars();
  }

  private openAbout(): void {
    this.sheet = OV_ABOUT;
    this.applySystemBars();
  }

  private submitOmnibox(url: string): void {
    this.navigate(url);
  }

  /** 首页左右滑：按标签创建顺序切到上一个 / 下一个（循环） */
  private cycleTab(direction: number): void {
    const n = this.tabs.length;
    if (n <= 1) {
      return;
    }
    let idx = -1;
    for (let i = 0; i < n; i++) {
      if (this.tabs[i].id === this.activeId) {
        idx = i;
        break;
      }
    }
    if (idx < 0) {
      return;
    }
    const next = (idx + direction + n) % n;
    this.switchTab(this.tabs[next].id);
  }

  // =========================================================================
  // 覆盖层 UI（@Builder）
  // =========================================================================

  @Builder
  sheetHandle() {
    Row()
      .width(36)
      .height(4)
      .borderRadius(2)
      .backgroundColor(this.tokens.ink3)
      .opacity(0.5)
      .margin({ top: 10, bottom: 12 })
  }

  @Builder
  menuTile(icon: string, label: string, kind: number) {
    Column({ space: 7 }) {
      Stack() {
        GlassIcon({ name: icon, iconSize: 21, color: this.tokens.ink, weight: 1.8 })
      }
      .width(50)
      .height(50)
      .borderRadius(17)
      .backgroundColor(this.tokens.glassSoft)
      .border({ width: 1, color: this.tokens.glassBorderSoft })

      Text(label)
        .fontSize(12)
        .fontColor(this.tokens.ink2)
        .maxLines(1)
    }
    .layoutWeight(1)
    .onClick(() => {
      this.menuAction(kind);
    })
  }

  @Builder
  menuRow(icon: string, label: string, kind: number) {
    Row({ space: 13 }) {
      GlassIcon({ name: icon, iconSize: 20, color: this.tokens.ink2, weight: 1.8 })
      Text(label)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.tokens.ink)
        .layoutWeight(1)
      GlassIcon({ name: 'chevron', iconSize: 15, color: this.tokens.ink3, weight: 1.8, dim: 0.7 })
    }
    .width('100%')
    .height(52)
    .padding({ left: 8, right: 8 })
    .borderRadius(16)
    .onClick(() => {
      this.menuAction(kind);
    })
  }

  @Builder
  menuSheet() {
    Column() {
      this.sheetHandle()

      // 当前网页身份
      Row({ space: 12 }) {
        Stack() {
          Text(this.menuLetter())
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.menuLetterColor())
        }
        .width(40)
        .height(40)
        .borderRadius(14)
        .backgroundColor(this.tokens.glassSoft)
        .border({ width: 1, color: this.tokens.glassBorderSoft })

        Column({ space: 2 }) {
          Text(this.menuTitle())
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.curDomain)
            .fontSize(12.5)
            .fontColor(this.tokens.ink2)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 8, right: 8, bottom: 16 })

      // 四个快捷动作
      Row() {
        this.menuTile('refresh', '刷新', 0)
        this.menuTile('copy', '复制链接', 1)
        this.menuTile('star', '添加到常去', 2)
        this.menuTile('external', '系统浏览器', 3)
      }
      .width('100%')
      .padding({ bottom: 12 })

      Divider().color(this.tokens.divider).strokeWidth(1).margin({ bottom: 6 })

      this.menuRow('history', '历史记录', 4)
      this.menuRow('settings', '外观与设置', 5)
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: this.insetBottom + 14 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  private menuLetter(): string {
    const tab = this.activeTab();
    if (!tab) {
      return '网';
    }
    return firstLetter(tab.title, tab.domain);
  }

  private menuLetterColor(): string {
    const tab = this.activeTab();
    if (!tab) {
      return this.tokens.accentText;
    }
    const tint = pageIdentity(tab.title, tab.domain, tab.tintPastel, tab.tintDeep);
    return forDark(tint.deep, this.tokens.dark);
  }

  private menuTitle(): string {
    const tab = this.activeTab();
    if (!tab) {
      return '';
    }
    if (tab.title.length > 0) {
      return tab.title;
    }
    return tab.domain.length > 0 ? tab.domain : '网页';
  }

  // ------------------------- 首页长按「更多」面板 -------------------------

  @Builder
  moreSheet() {
    Column() {
      this.sheetHandle()

      Row() {
        Column({ space: 3 }) {
          Text('更多')
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
          Text('历史、标签页、常去和设置都在这里')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Text('完成')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .height(36)
        .padding({ left: 16, right: 16 })
        .borderRadius(18)
        .backgroundColor(this.tokens.accentSoft)
        .border({ width: 1, color: this.tokens.accentLine })
        .onClick(() => {
          this.closeOverlay();
        })
      }
      .width('100%')
      .padding({ left: 8, right: 4, bottom: 12 })

      this.menuRow('history', '历史记录', 4)
      this.menuRow('tabs', '标签页', 7)
      this.menuRow('star', '常去管理', 6)
      this.menuRow('settings', '外观与设置', 5)
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: this.insetBottom + 14 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  // ------------------------- 首页上滑「常去」快捷面板 -------------------------

  /** 常去里的一格（4 列网格中的一个） */
  @Builder
  quickTile(link: QuickLink) {
    Column() {
      Column({ space: 8 }) {
        Stack() {
          Text(link.letter)
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(forDark(link.color, this.tokens.dark))
        }
        .width(58)
        .height(58)
        .borderRadius(20)
        .backgroundColor(this.tokens.card)
        .border({ width: 1, color: this.tokens.glassBorderSoft })
        .shadow({ radius: 16, color: this.tokens.shadowSoft, offsetX: 0, offsetY: 6 })

        Text(link.label)
          .fontSize(12)
          .fontColor(this.tokens.ink2)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 4, right: 4 })
      }
      .width('100%')
      .padding({ top: 4, bottom: 4 })
      .borderRadius(22)
      .accessibilityText('打开 ' + link.label)
      .onClick(() => {
        this.navigate(link.url);
      })
      .gesture(LongPressGesture({ repeat: false, duration: 420 }).onAction(() => {
        this.confirmRemoveQuick(link);
      }))
    }
    .width('25%')
    .padding({ left: 4, right: 4, top: 4, bottom: 6 })
  }

  @Builder
  quickGrid() {
    if (this.quickLinks.length > 0) {
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.quickLinks, (link: QuickLink) => {
          this.quickTile(link)
        }, (link: QuickLink) => link.id + '|' + (this.tokens.dark ? 'd' : 'l') + '|'
          + this.tokens.card + '|' + this.tokens.ink2 + '|' + this.tokens.glassBorderSoft)
      }
      .width('100%')
    } else {
      Text('还没有常去快捷方式\n在网页菜单里点「添加到常去」就会出现在这里')
        .fontSize(13)
        .fontColor(this.tokens.ink2)
        .width('100%')
        .textAlign(TextAlign.Center)
        .lineHeight(21)
        .padding({ left: 16, right: 16, top: 16, bottom: 16 })
    }
  }

  /** 首页空白处上滑：只放常去图标，没有标题栏/关闭按钮/历史 */
  @Builder
  quickSheet() {
    Column() {
      this.sheetHandle()
      this.quickGrid()
    }
    .width('100%')
    .padding({ left: 12, right: 12, bottom: this.insetBottom + 14 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.Down, distance: 24 })
        .onActionUpdate((event: GestureEvent) => {
          if (event.offsetY > 64) {
            this.closeOverlay();
          }
        })
    )
  }

  /** 更多 → 常去管理：带标题和完成按钮的快捷方式管理面板 */
  @Builder
  quickManageSheet() {
    Column() {
      this.sheetHandle()

      Row() {
        Column({ space: 3 }) {
          Text('常去管理')
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
          Text('长按图标移除；在网页菜单里点「添加到常去」添加')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Text('完成')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .height(36)
        .padding({ left: 16, right: 16 })
        .borderRadius(18)
        .backgroundColor(this.tokens.accentSoft)
        .border({ width: 1, color: this.tokens.accentLine })
        .onClick(() => {
          this.closeOverlay();
        })
      }
      .width('100%')
      .padding({ left: 8, right: 4, bottom: 10 })

      this.quickGrid()
    }
    .width('100%')
    .padding({ left: 12, right: 12, bottom: this.insetBottom + 14 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  @Builder
  historySheet() {
    Column() {
      this.sheetHandle()

      Row() {
        Column({ space: 3 }) {
          Text('历史记录')
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
          Text(this.history.length > 0 ? '共 ' + this.history.length + ' 条，点按可重新打开' : '浏览过的网页会出现在这里')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.history.length > 0) {
          Row({ space: 5 }) {
            GlassIcon({ name: 'trash', iconSize: 16, color: this.tokens.danger, weight: 1.8 })
            Text('清空')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.danger)
          }
          .height(36)
          .padding({ left: 12, right: 14 })
          .borderRadius(18)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })
          .onClick(() => {
            this.confirmClearHistory();
          })
        }
      }
      .width('100%')
      .padding({ left: 8, right: 4, bottom: 10 })

      if (this.history.length === 0) {
        Column({ space: 8 }) {
          Stack() {
            GlassIcon({ name: 'history', iconSize: 28, color: this.tokens.ink2, weight: 1.7 })
          }
          .width(68)
          .height(68)
          .borderRadius(34)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })

          Text('还没有浏览记录')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
            .margin({ top: 8 })
          Text('随意逛逛，这里会记住你打开过的网页')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 2 }) {
          ForEach(this.history, (item: HistoryItem) => {
            ListItem() {
              Row({ space: 12 }) {
                Stack() {
                  Text(historyItemLetter(item))
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(historyItemColor(item, this.tokens.dark))
                }
                .width(38)
                .height(38)
                .borderRadius(13)
                .backgroundColor(this.tokens.glassSoft)
                .border({ width: 1, color: this.tokens.glassBorderSoft })

                Column({ space: 2 }) {
                  Text(historyItemTitle(item))
                    .fontSize(14.5)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.tokens.ink)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(historyItemDomain(item))
                    .fontSize(12)
                    .fontColor(this.tokens.ink3)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text(formatHistoryTime(item.time, this.nowMs))
                  .fontSize(12)
                  .fontColor(this.tokens.ink3)
              }
              .width('100%')
              .height(58)
              .padding({ left: 10, right: 12 })
              .borderRadius(18)
              .onClick(() => {
                this.closeOverlay();
                this.navigate(item.url);
              })
            }
          }, (item: HistoryItem, index: number) => 'h-' + item.url + '-' + item.time + '-' + index)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .padding({ bottom: 6 })
      }
    }
    .width('100%')
    .height('74%')
    .padding({ left: 16, right: 16, bottom: this.insetBottom + 10 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.tokens.ink2)
      .width('100%')
      .margin({ top: 18, bottom: 8 })
  }

  @Builder
  segmented(options: string[], selected: number, group: number) {
    Row() {
      ForEach(options, (opt: string, idx: number) => {
        Row() {
          Text(opt)
            .fontSize(14)
            .fontWeight(selected === idx ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(selected === idx ? this.tokens.onAccent : this.tokens.ink2)
            .maxLines(1)
        }
        .layoutWeight(1)
        .height(36)
        .borderRadius(18)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(selected === idx ? this.tokens.accent : Color.Transparent)
        .onClick(() => {
          this.onSegmentPick(group, idx);
        })
      }, (opt: string, idx: number) => group + '-' + opt + '-' + selected)
    }
    .width('100%')
    .padding(3)
    .borderRadius(21)
    .backgroundColor(this.tokens.glassSoft)
    .border({ width: 1, color: this.tokens.glassBorderSoft })
  }

  @Builder
  wallpaperThumb(tk: Tokens, selected: boolean) {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 160,
          colors: [[tk.wTop, 0.0], [tk.wMid, 0.5], [tk.wBottom, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['6%', '0%'],
          radius: 150,
          colors: [[tk.wG1, 0.0], [tk.wG1z, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['100%', '18%'],
          radius: 130,
          colors: [[tk.wG2, 0.0], [tk.wG2z, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['86%', '100%'],
          radius: 140,
          colors: [[tk.wG3, 0.0], [tk.wG3z, 1.0]]
        })
      // 迷你玻璃胶囊，预览质感
      Row()
        .width('58%')
        .height(12)
        .borderRadius(6)
        .backgroundColor(tk.glass)
        .border({ width: 1, color: tk.glassBorder })
        .shadow({ radius: 8, color: tk.shadowSoft, offsetX: 0, offsetY: 3 })
    }
    .width('100%')
    .height(88)
    .borderRadius(20)
    .border({
      width: selected ? 2 : 1,
      color: selected ? this.tokens.accent : this.tokens.glassBorderSoft
    })
    .shadow({
      radius: selected ? 16 : 8,
      color: selected ? this.tokens.accentLine : this.tokens.shadowSoft,
      offsetX: 0,
      offsetY: 5
    })
  }

  @Builder
  toggleRow(title: string, subtitle: string, on: boolean, kind: number) {
    Row() {
      Column({ space: 3 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.tokens.ink)
        Text(subtitle)
          .fontSize(12.5)
          .fontColor(this.tokens.ink2)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding({ right: 12 })

      Toggle({ type: ToggleType.Switch, isOn: on })
        .selectedColor(this.tokens.accent)
        .switchPointColor('#FFFFFF')
        .onChange((isOn: boolean) => {
          this.onToggle(kind, isOn);
        })
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
  }

  @Builder
  appearanceSheet() {
    Column() {
      this.sheetHandle()

      Row() {
        Column({ space: 3 }) {
          Text('外观与设置')
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
          Text('改动即时生效，并自动保存')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Text('完成')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .height(36)
        .padding({ left: 16, right: 16 })
        .borderRadius(18)
        .backgroundColor(this.tokens.accentSoft)
        .border({ width: 1, color: this.tokens.accentLine })
        .onClick(() => {
          this.closeOverlay();
        })
      }
      .width('100%')
      .padding({ left: 8, right: 4, bottom: 4 })

      Scroll() {
        Column() {
          // 主题
          this.sectionTitle('主题')
          this.segmented(THEME_NAMES, this.themeMode, 0)

          // 强调色
          this.sectionTitle('强调色：' + ACCENT_DEFS[this.accentIdx >= 0 && this.accentIdx < ACCENT_DEFS.length ? this.accentIdx : 0].name)
          Row() {
            ForEach(ACCENT_DEFS, (a: AccentDef, idx: number) => {
              Stack({ alignContent: Alignment.Center }) {
                Circle()
                  .width(28)
                  .height(28)
                  .fill(a.value)
                if (this.accentIdx === idx) {
                  GlassIcon({ name: 'check', iconSize: 14, color: '#FFFFFF', weight: 2.6 })
                }
              }
              .width(42)
              .height(42)
              .borderRadius(21)
              .border({
                width: this.accentIdx === idx ? 2 : 0,
                color: this.accentIdx === idx ? this.tokens.ink : Color.Transparent
              })
              .accessibilityText(a.name + ' 强调色')
              .onClick(() => {
                this.setAccent(idx);
              })
            }, (a: AccentDef, idx: number) => a.value + '-' + idx + (this.accentIdx === idx ? '-on' : '-off'))
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .padding({ left: 2, right: 2 })

          // 主页背景
          this.sectionTitle('主页背景：' + WALLPAPER_DEFS[this.wallpaperIdx >= 0 && this.wallpaperIdx < WALLPAPER_DEFS.length ? this.wallpaperIdx : 0].name)
          Row({ space: 10 }) {
            ForEach(WALLPAPER_DEFS, (w: WallpaperDef, idx: number) => {
              Column({ space: 6 }) {
                this.wallpaperThumb(this.wallpaperPreview(idx), this.wallpaperIdx === idx)
                Text(w.name)
                  .fontSize(12)
                  .fontWeight(this.wallpaperIdx === idx ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.wallpaperIdx === idx ? this.tokens.ink : this.tokens.ink2)
              }
              .layoutWeight(1)
              .onClick(() => {
                this.setWallpaper(idx);
              })
            }, (w: WallpaperDef, idx: number) => w.name + '-' + idx + (this.wallpaperIdx === idx ? '-on' : '-off')
              + (this.isDarkNow() ? '-d' : '-l') + '-' + this.accentIdx + '-' + this.blurLevel
              + (this.blurOn ? '-b1' : '-b0') + '-' + this.dockRadius)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          // 玻璃质感
          this.sectionTitle('玻璃质感')
          this.segmented(BLUR_NAMES, this.blurLevel, 1)

          Row({ space: 10 }) {
            Text('悬浮栏圆角')
              .fontSize(14)
              .fontColor(this.tokens.ink)
              .width(88)
            Slider({
              value: this.dockRadius,
              min: 18,
              max: 32,
              step: 1,
              style: SliderStyle.InSet
            })
              .layoutWeight(1)
              .trackColor(this.tokens.dark ? 'rgba(255,255,255,0.18)' : 'rgba(13,22,38,0.12)')
              .selectedColor(this.tokens.accent)
              .blockColor('#FFFFFF')
              .blockSize({ width: 22, height: 22 })
              .onChange((value: number, mode: SliderChangeMode) => {
                this.setDockRadius(Math.round(value), mode !== SliderChangeMode.Moving);
              })
            Text('' + this.dockRadius)
              .fontSize(12)
              .fontColor(this.tokens.ink3)
              .width(26)
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .height(46)

          this.toggleRow('毛玻璃模糊', '关闭后悬浮栏改用更实的底色，更省电', this.blurOn, 0)
          this.toggleRow('融合网页色彩', '从网站图标取色，给底栏地址胶囊描一圈同色细边', this.dynamicTint, 1)

          // 搜索引擎
          this.sectionTitle('搜索引擎：' + ENGINE_NAMES[this.engineIdx >= 0 && this.engineIdx < ENGINE_NAMES.length ? this.engineIdx : 0])
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(ENGINE_NAMES, (name: string, idx: number) => {
              Row() {
                Text(name)
                  .fontSize(14)
                  .fontWeight(this.engineIdx === idx ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.engineIdx === idx ? this.tokens.onAccent : this.tokens.ink2)
              }
              .height(36)
              .padding({ left: 16, right: 16 })
              .margin({ right: 8, bottom: 8 })
              .borderRadius(18)
              .backgroundColor(this.engineIdx === idx ? this.tokens.accent : this.tokens.glassSoft)
              .border({
                width: 1,
                color: this.engineIdx === idx ? this.tokens.accent : this.tokens.glassBorderSoft
              })
              .onClick(() => {
                this.setEngine(idx);
              })
            }, (name: string, idx: number) => name + '-' + idx + (this.engineIdx === idx ? '-on' : '-off'))
          }
          .width('100%')

          // 标签扇触发侧
          this.sectionTitle('标签扇触发位置')
          this.segmented(FAN_SIDE_NAMES, this.fanSide, 2)
          Text('仅网页模式且标签页不少于 2 个时生效：在触发侧边缘按住 0.8 秒呼出标签扇，滑到标签松手切换。跟随握持手需要「动作识别」权限，被拒绝或不支持时固定在右侧。')
            .fontSize(12)
            .fontColor(this.tokens.ink2)
            .lineHeight(18)
            .width('100%')
            .margin({ top: 8 })

          // 手势说明（忘了可以回来查）
          this.sectionTitle('手势说明')
          Column() {
            ForEach(GESTURE_TIPS, (tip: GestureTip, idx: number) => {
              Column() {
                Row() {
                  Text(tip.gesture)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.tokens.ink)
                    .width(96)
                  Text(tip.action)
                    .fontSize(13)
                    .fontColor(this.tokens.ink2)
                    .layoutWeight(1)
                }
                .width('100%')
                .height(40)

                if (idx < GESTURE_TIPS.length - 1) {
                  Divider().color(this.tokens.divider).strokeWidth(1)
                }
              }
            }, (tip: GestureTip, idx: number) => tip.gesture + '-' + idx + '-' + (this.tokens.dark ? 'd' : 'l'))
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 2, bottom: 2 })
          .borderRadius(20)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })

          // 底部
          Row() {
            Text('关于与开源许可')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.accentText)
          }
          .height(42)
          .padding({ left: 16, right: 16 })
          .borderRadius(21)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })
          .margin({ top: 14 })
          .onClick(() => {
            this.openAbout();
          })

          Row() {
            Text('清除浏览数据')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.danger)
          }
          .height(42)
          .padding({ left: 16, right: 16 })
          .borderRadius(21)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })
          .margin({ top: 10 })
          .onClick(() => {
            this.confirmClearBrowsingData();
          })

          Row() {
            Text('恢复默认外观')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.accentText)
          }
          .height(42)
          .padding({ left: 16, right: 16 })
          .borderRadius(21)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })
          .margin({ top: 10 })
          .onClick(() => {
            this.resetAppearance();
          })

          Text('Lito ' + APP_VERSION + '  基于 HarmonyOS ArkWeb')
            .fontSize(12)
            .fontColor(this.tokens.ink3)
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 18, bottom: 16 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 4, right: 4 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('86%')
    .padding({ left: 16, right: 16, bottom: this.insetBottom + 8 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  @Builder
  aboutSheet() {
    Column() {
      this.sheetHandle()

      Row() {
        Column({ space: 3 }) {
          Text('关于 Lito')
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
          Text('Lito ' + APP_VERSION + ' · 基于 HarmonyOS ArkWeb')
            .fontSize(13)
            .fontColor(this.tokens.ink2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Text('完成')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .height(36)
        .padding({ left: 16, right: 16 })
        .borderRadius(18)
        .backgroundColor(this.tokens.accentSoft)
        .border({ width: 1, color: this.tokens.accentLine })
        .onClick(() => {
          this.closeOverlay();
        })
      }
      .width('100%')
      .padding({ left: 8, right: 4, bottom: 12 })

      Column({ space: 12 }) {
        Text('一块会呼吸的玻璃，和藏起来的手势。')
          .fontSize(14)
          .fontColor(this.tokens.ink)
          .width('100%')
        Text('MIT License · Copyright (c) 2026 Cyun (Cyun0221)')
          .fontSize(13)
          .fontColor(this.tokens.ink2)
          .width('100%')
        Text('第三方字体：Playfair Display、Noto Sans SC（SIL Open Font License 1.1），仅用于导出字标 PNG。')
          .fontSize(13)
          .fontColor(this.tokens.ink2)
          .lineHeight(19)
          .width('100%')
        Text('隐私：无账号、无统计 SDK、无广告、无上传；浏览历史、常去快捷方式与外观设置仅保存在本机。')
          .fontSize(13)
          .fontColor(this.tokens.ink2)
          .lineHeight(19)
          .width('100%')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 12, bottom: 12 })
      .borderRadius(20)
      .backgroundColor(this.tokens.glassSoft)
      .border({ width: 1, color: this.tokens.glassBorderSoft })

      Row({ space: 10 }) {
        Row() {
          Text('复制隐私政策链接')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .layoutWeight(1)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .borderRadius(20)
        .backgroundColor(this.tokens.glassSoft)
        .border({ width: 1, color: this.tokens.glassBorderSoft })
        .onClick(() => {
          this.copyPlainText('https://github.com/Cyun0221/Lito/blob/main/PRIVACY.md', '隐私政策链接已复制');
        })

        Row() {
          Text('打开项目仓库')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.accentText)
        }
        .layoutWeight(1)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .borderRadius(20)
        .backgroundColor(this.tokens.glassSoft)
        .border({ width: 1, color: this.tokens.glassBorderSoft })
        .onClick(() => {
          this.openExternal('https://github.com/Cyun0221/Lito');
        })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: this.insetBottom + 14 })
    .borderRadius({ topLeft: 32, topRight: 32 })
    .backgroundEffect({
      radius: this.tokens.blur + 10,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 40, color: this.tokens.shadow, offsetX: 0, offsetY: -4 })
  }

  // =========================================================================
  // 网页错误页
  // =========================================================================

  @Builder
  errorLayer() {
    Stack() {
      WallpaperBackdrop({ tokens: this.tokens })

      Column() {
        Column() {
          Stack() {
            GlassIcon({ name: 'alert', iconSize: 30, color: this.tokens.ink2, weight: 1.7 })
          }
          .width(66)
          .height(66)
          .borderRadius(33)
          .backgroundColor(this.tokens.glassSoft)
          .border({ width: 1, color: this.tokens.glassBorderSoft })

          Text(this.curSslError ? '网站证书有问题' : '无法打开这个页面')
            .fontSize(19)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
            .margin({ top: 18 })

          Text(this.curErrorText)
            .fontSize(14)
            .fontColor(this.tokens.ink2)
            .textAlign(TextAlign.Center)
            .lineHeight(22)
            .margin({ top: 8 })
            .maxLines(4)

          if (this.curErrorDomain.length > 0) {
            Text(this.curErrorDomain)
              .fontSize(12)
              .fontColor(this.tokens.ink2)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor(this.tokens.glassSoft)
              .border({ width: 1, color: this.tokens.glassBorderSoft })
              .margin({ top: 12 })
          }

          Row({ space: 10 }) {
            Button('重新加载')
              .type(ButtonType.Capsule)
              .height(46)
              .layoutWeight(1)
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.onAccent)
              .backgroundColor(this.tokens.accent)
              .onClick(() => {
                this.reloadActive();
              })

            Button('返回主页')
              .type(ButtonType.Capsule)
              .height(46)
              .layoutWeight(1)
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.ink)
              .backgroundColor(this.tokens.glassSoft)
              .border({ width: 1, color: this.tokens.glassBorderSoft })
              .onClick(() => {
                this.goHome();
              })
          }
          .width('100%')
          .margin({ top: 22 })

          if (this.curSslError) {
            Button('继续访问（不推荐）')
              .type(ButtonType.Capsule)
              .height(44)
              .width('100%')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.danger)
              .backgroundColor(this.tokens.glassSoft)
              .border({ width: 1, color: this.tokens.danger })
              .margin({ top: 12 })
              .onClick(() => {
                this.continueInsecure();
              })

            Text('继续访问不会验证网站身份，可能泄露你的登录信息或数据')
              .fontSize(12)
              .fontColor(this.tokens.ink2)
              .textAlign(TextAlign.Center)
              .lineHeight(18)
              .margin({ top: 8 })
              .maxLines(2)
          }
        }
        .width('88%')
        .padding({ left: 20, right: 20, top: 28, bottom: 20 })
        .borderRadius(32)
        .backgroundEffect({
          radius: this.tokens.blur + 8,
          saturation: this.tokens.saturation,
          brightness: this.tokens.brightness,
          color: this.tokens.glassStrong
        })
        .border({ width: 1, color: this.tokens.glassBorder })
        .shadow({ radius: 36, color: this.tokens.shadow, offsetX: 0, offsetY: 14 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: this.insetTop, bottom: this.insetBottom + 86 })
    }
    .width('100%')
    .height('100%')
  }

  // =========================================================================
  // 构建
  // =========================================================================

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 1. 主页背景
      if (this.isHomeTab) {
        WallpaperBackdrop({ tokens: this.tokens })
      } else {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.dark ? '#080E1C' : '#EEF2F8')
      }

      // 2. 网页层：每个访问过网页的标签保留一个 Web 组件，切换标签只是显隐。
      //    Column 顶部留出状态栏高度，网页从电池栏下方开始，内容不会钻到状态栏/挖孔后面。
      ForEach(this.tabs, (tab: TabItem) => {
        if (tab.hasWeb) {
          Column() {
            Web({ src: tab.initialUrl, controller: this.getController(tab.id) })
            .width('100%')
            .layoutWeight(1)
            .javaScriptAccess(true)
            .domStorageAccess(true)
            .databaseAccess(false)
            .fileAccess(false)
            .zoomAccess(false)
            .verticalScrollBarAccess(false)
            .horizontalScrollBarAccess(false)
            .multiWindowAccess(true)
            .allowWindowOpenMethod(false)
            .mixedMode(MixedMode.Compatible)
            .darkMode(this.tokens.dark ? WebDarkMode.On : WebDarkMode.Off)
            .onWindowExit(() => {
              this.closeTab(tab.id);
            })
            .onActivateContent(() => {
              if (this.activeId !== tab.id) {
                this.switchTab(tab.id);
              }
            })
            .onControllerAttached(() => {
              this.handleAttached(tab.id);
            })
            .onPageBegin((event: OnPageBeginEvent) => {
              this.handlePageBegin(tab.id, event.url);
            })
            .onPageEnd((event: OnPageEndEvent) => {
              this.handlePageEnd(tab.id, event.url);
            })
            .onProgressChange((event: OnProgressChangeEvent) => {
              this.handleProgress(tab.id, event.newProgress);
            })
            .onTitleReceive((event: OnTitleReceiveEvent) => {
              this.handleTitle(tab.id, event.title);
            })
            .onFaviconReceived((event: OnFaviconReceivedEvent) => {
              this.handleFavicon(tab.id, event.favicon);
            })
            .onErrorReceive((event: OnErrorReceiveEvent) => {
              this.handleError(tab.id, event);
            })
            .onSslErrorEventReceive((event: OnSslErrorEventReceiveEvent) => {
              this.handleSslError(tab.id, event);
            })
            .onPermissionRequest((event: OnPermissionRequestEvent) => {
              this.handlePermissionRequest(event);
            })
            .geolocationAccess(true)
            .onGeolocationShow((event: OnGeolocationShowEvent) => {
              this.handleGeolocationShow(event);
            })
            .onDownloadStart((event: OnDownloadStartEvent) => {
              this.handleDownload(event);
            })
            .onWindowNew((event: OnWindowNewEvent) => {
              this.handleWindowNew(event);
            })
            .onLoadIntercept((event: OnLoadInterceptEvent) => {
              return this.handleLoadIntercept(event);
            })
            .onRefreshAccessedHistory((event: OnRefreshAccessedHistoryEvent) => {
              this.handleHistoryAccessed(tab.id, event);
            })
            .onShowFileSelector((event: OnShowFileSelectorEvent) => {
              this.chooseFiles(event);
              return true;
            })
            .visibility(this.activeId === tab.id ? Visibility.Visible : Visibility.Hidden)
          }
          .width('100%')
          .height('100%')
          .padding({ top: this.insetTop })
          // 非当前标签的 Web 彻底不参与触摸测试，且压在当前标签下方，避免抢走滑动手势
          .visibility(this.activeId === tab.id ? Visibility.Visible : Visibility.Hidden)
          .hitTestBehavior(this.activeId === tab.id ? HitTestMode.Default : HitTestMode.None)
          // 非当前标签压到最下面；当前标签保持默认层级（与覆盖层同层，按声明顺序仍在覆盖层之下）
          .zIndex(this.activeId === tab.id ? 0 : -1)
        }
      }, (tab: TabItem) => tab.id + '-' + (tab.hasWeb ? 'w' : 'h'))

      // 3. 静默首页：只有一个搜索框 + 空白处手势（下滑搜索 / 上滑常去 / 长按更多 / 双击标签页 / 左右滑切标签）
      if (this.isHomeTab) {
        Column() {
          HomeView({
            tokens: this.tokens,
            hideContent: this.sheet === OV_OMNIBOX,
            onOpenSearch: () => {
              this.openOmnibox(false);
            },
            onOpenTabs: () => {
              this.openTabsOverlay();
            },
            onOpenMore: () => {
              this.openMore();
            },
            onOpenQuick: () => {
              this.openQuick();
            },
            onSwitchTab: (direction: number) => {
              this.cycleTab(direction);
            }
          })
        }
        .width('100%')
        .height('100%')
        .padding({ top: this.insetTop })
      }

      // 4. 网页错误页
      if (!this.isHomeTab && this.curError) {
        this.errorLayer()
      }

      // 5. 底部悬浮玻璃栏：只在浏览网页（含错误页）时出现；首页没有底栏
      //    注意：网页上方只保留这一个紧凑的底栏，不再放任何整屏装饰层/进度层，
      //    避免任何东西挡在 Web 前面影响滑动手势（加载进度看底栏地址前的进度环即可）。
      if (!this.isHomeTab) {
        BrowserDock({
          tokens: this.tokens,
          canBack: this.curCanBack,
          canForward: this.curCanForward,
          domain: this.curDomain,
          secure: this.curSecure,
          loading: this.curLoading,
          progress: this.curProgress,
          tabCount: this.tabs.length,
          insetBottom: this.insetBottom,
          tintLine: this.tokens.dockTintLine,
          onBack: () => {
            this.goBack();
          },
          onForward: () => {
            this.goForward();
          },
          onAddress: () => {
            this.openOmnibox(true);
          },
          onTabs: () => {
            this.openTabsOverlay();
          },
          onMenu: () => {
            this.openMenu();
          }
        })
      }

      // 5.5 隐藏式标签扇：仅网页模式出现，平时只有一块透明热区
      if (!this.isHomeTab) {
        TabFan({
          tokens: this.tokens,
          tabs: this.tabs,
          activeId: this.activeId,
          insetBottom: this.insetBottom,
          active: this.tabs.length >= 2 && this.sheet === OV_NONE,
          sideRight: this.fanSideRight(),
          showFirstHint: !this.fanHintShown,
          onSwitch: (id: number) => {
            this.switchTab(id);
          },
          onOpenAll: () => {
            this.openTabsOverlay();
          },
          onHintShown: () => {
            this.finishFanHint();
          }
        })
      }

      // 6. 覆盖层 ——— 地址 / 搜索
      if (this.sheet === OV_OMNIBOX) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 200, curve: Curve.EaseOut }))

        Column() {
          OmniboxPanel({
            tokens: this.tokens,
            initialText: this.omniboxText,
            history: this.history,
            engineIdx: this.engineIdx,
            insetTop: this.insetTop,
            onSubmit: (url: string) => {
              this.submitOmnibox(url);
            },
            onClose: () => {
              this.closeOverlay();
            }
          })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: this.insetTop + 8 })
        .transition(
          TransitionEffect.move(TransitionEdge.TOP)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 300, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 标签页总览
      if (this.sheet === OV_TABS) {
        Column() {
          TabsOverlay({
            tokens: this.tokens,
            tabs: this.tabs,
            activeId: this.activeId,
            insetTop: this.insetTop,
            insetBottom: this.insetBottom,
            onSwitch: (id: number) => {
              this.switchTab(id);
            },
            onCloseTab: (id: number) => {
              this.closeTab(id);
            },
            onNewTab: () => {
              this.closeOverlay();
              this.createHomeTab(true);
            },
            onDone: () => {
              this.closeOverlay();
            }
          })
        }
        .width('100%')
        .height('100%')
        .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))
      }

      // 6. 覆盖层 ——— 页面菜单
      if (this.sheet === OV_MENU) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.menuSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 历史记录
      if (this.sheet === OV_HISTORY) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.historySheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 外观与设置
      if (this.sheet === OV_SETTINGS) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrimLight)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.appearanceSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 首页长按「更多」面板
      if (this.sheet === OV_MORE) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.moreSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 关于与开源许可
      if (this.sheet === OV_ABOUT) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.aboutSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 首页上滑「常去」快捷方式面板（只放图标，从底部升起）
      if (this.sheet === OV_QUICK) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.quickSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }

      // 6. 覆盖层 ——— 更多 → 常去管理
      if (this.sheet === OV_MANAGE) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.tokens.scrim)
          .onClick(() => {
            this.closeOverlay();
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))

        Stack({ alignContent: Alignment.Bottom }) {
          this.quickManageSheet()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
        .transition(
          TransitionEffect.move(TransitionEdge.BOTTOM)
            .combine(TransitionEffect.OPACITY)
            .animation({ duration: 340, curve: Curve.Friction })
        )
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.tokens.dark ? '#080E1C' : '#EEF2F8')
  }
}
