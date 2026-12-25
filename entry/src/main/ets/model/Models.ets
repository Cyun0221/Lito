import { ENGINE_URLS, darken, forDark, hexToRgb, lighten, toHex } from './Tokens';

export const PREF_NAME: string = 'fuguang_store';

export const DEFAULT_THEME_MODE: number = 0;
export const DEFAULT_ACCENT_IDX: number = 0;
export const DEFAULT_WALLPAPER_IDX: number = 0;
export const DEFAULT_BLUR_LEVEL: number = 1;
export const DEFAULT_BLUR_ON: boolean = true;
export const DEFAULT_DOCK_RADIUS: number = 29;
export const DEFAULT_DYNAMIC_TINT: boolean = true;
export const DEFAULT_ENGINE_IDX: number = 0;
export const MAX_TABS: number = 8;
export const MAX_HISTORY: number = 200;
export const MAX_QUICK_LINKS: number = 12;
export const STORE_VERSION: number = 1;

/** 主页快捷方式 */
export class QuickLink {
  id: number = 0;
  label: string = '';
  url: string = '';
  letter: string = '';
  color: string = '';

  constructor(id: number, label: string, url: string, letter: string, color: string) {
    this.id = id;
    this.label = label;
    this.url = url;
    this.letter = letter;
    this.color = color;
  }
}

export function defaultQuickLinks(): QuickLink[] {
  return [
    new QuickLink(1, '哔哩哔哩', 'https://m.bilibili.com', 'B', '#D23B72'),
    new QuickLink(2, '知乎', 'https://www.zhihu.com', '知', '#1D5FD6'),
    new QuickLink(3, '微博', 'https://m.weibo.cn', '微', '#D8283E'),
    new QuickLink(4, '小红书', 'https://www.xiaohongshu.com', '书', '#DE2C48'),
    new QuickLink(5, '豆瓣', 'https://m.douban.com', '豆', '#2B8545'),
    new QuickLink(6, 'GitHub', 'https://github.com', 'G', '#24292F'),
    new QuickLink(7, '百度', 'https://m.baidu.com', '百', '#2A3BD9'),
    new QuickLink(8, '淘宝', 'https://m.taobao.com', '淘', '#DD5408')
  ];
}

/** 一条浏览记录 */
export class HistoryItem {
  title: string = '';
  url: string = '';
  time: number = 0;
  tintPastel: string = '';
  tintDeep: string = '';
}

/** 标签页（包含主页标签） */
export class TabItem {
  id: number = 0;
  isHome: boolean = true;
  hasWeb: boolean = false;
  initialUrl: string = '';
  url: string = '';
  title: string = '';
  domain: string = '';
  loading: boolean = false;
  progress: number = 0;
  canGoBack: boolean = false;
  canGoForward: boolean = false;
  error: boolean = false;
  errorText: string = '';
  /** 当前错误是否为 SSL 证书校验失败：错误页据此展示「继续访问」入口 */
  sslError: boolean = false;
  tintPastel: string = '';
  tintDeep: string = '';
  createdAt: number = 0;
  /** 最近一次成为当前标签页的时间：标签扇按它排出最近的其它标签 */
  lastUsed: number = 0;
  attached: boolean = false;
}

export class TintDef {
  pastel: string = '';
  deep: string = '';

  constructor(pastel: string, deep: string) {
    this.pastel = pastel;
    this.deep = deep;
  }
}

class TintSeed {
  pastel: string = '';
  deep: string = '';

  constructor(pastel: string, deep: string) {
    this.pastel = pastel;
    this.deep = deep;
  }
}

const FALLBACK_TINTS: TintSeed[] = [
  new TintSeed('#DAE3FF', '#3D5BF0'),
  new TintSeed('#FFDCEA', '#C1356E'),
  new TintSeed('#D2F1E8', '#0E7C6D'),
  new TintSeed('#FFE7C7', '#9A5B00'),
  new TintSeed('#E5DBFF', '#6A4BE0'),
  new TintSeed('#D6EDF6', '#1B6E8C')
];

/** 根据域名散列出一个稳定的备用主色 */
export function fallbackTint(seed: string): TintDef {
  let h = 0;
  for (let i = 0; i < seed.length; i++) {
    h = (h * 31 + seed.charCodeAt(i)) % 100000;
  }
  const s = FALLBACK_TINTS[h % FALLBACK_TINTS.length];
  return new TintDef(s.pastel, s.deep);
}

export function luminance(hex: string): number {
  const c = hexToRgb(hex);
  const f = (v: number): number => {
    const s = v / 255;
    return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
  };
  return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2]);
}

/** 压暗到在浅色玻璃上可读（大号粗体字至少 3:1） */
export function readableColor(hex: string): string {
  let c = hex;
  let guard = 0;
  while (luminance(c) > 0.2 && guard < 12) {
    c = darken(c, 0.12);
    guard++;
  }
  return c;
}

/**
 * 从网站图标的主色生成一组 tint。
 * 颜色太灰或太暗时返回空字符串，由调用方决定是否使用备用色。
 */
export function tintFromRgb(r: number, g: number, b: number): TintDef {
  const mx = Math.max(r, Math.max(g, b));
  const mn = Math.min(r, Math.min(g, b));
  const sat = mx === 0 ? 0 : (mx - mn) / mx;
  if (mx < 48 || sat < 0.16) {
    return new TintDef('', '');
  }
  const deep = readableColor(toHex(r, g, b));
  const pastel = toHex(r + (255 - r) * 0.72, g + (255 - g) * 0.72, b + (255 - b) * 0.72);
  return new TintDef(pastel, deep);
}

// ---------------------------------------------------------------------------
// URL / 输入处理
// ---------------------------------------------------------------------------

export function getScheme(url: string): string {
  const i = url.indexOf(':');
  if (i <= 0) {
    return '';
  }
  return url.substring(0, i).toLowerCase();
}

export function isWebUrl(url: string): boolean {
  const s = getScheme(url);
  return s === 'http' || s === 'https' || s === 'about' || s === 'data' || s === 'blob' || s === 'file';
}

export function looksLikeUrl(raw: string): boolean {
  const s = raw.trim();
  if (s.length === 0 || /\s/.test(s)) {
    return false;
  }
  if (/^https?:\/\//i.test(s)) {
    return true;
  }
  if (/^about:blank$/i.test(s)) {
    return true;
  }
  // 先识别带可选端口的主机名（localhost / IP / 域名），避免 host:port 被误当成自定义 scheme
  if (/^localhost(:\d+)?([\/?#].*)?$/i.test(s)) {
    return true;
  }
  if (/^\d{1,3}(\.\d{1,3}){3}(:\d+)?([\/?#].*)?$/.test(s)) {
    return true;
  }
  if (/^[a-zA-Z0-9\u4e00-\u9fa5-]+(\.[a-zA-Z0-9\u4e00-\u9fa5-]+)+(:\d+)?([\/?#].*)?$/.test(s)) {
    let hostPart = s;
    const slash = hostPart.indexOf('/');
    if (slash >= 0) {
      hostPart = hostPart.substring(0, slash);
    }
    const q = hostPart.indexOf('?');
    if (q >= 0) {
      hostPart = hostPart.substring(0, q);
    }
    const hashPos = hostPart.indexOf('#');
    if (hashPos >= 0) {
      hostPart = hostPart.substring(0, hashPos);
    }
    const colon = hostPart.indexOf(':');
    if (colon >= 0) {
      hostPart = hostPart.substring(0, colon);
    }
    const labels = hostPart.split('.');
    const tld = labels[labels.length - 1];
    // 顶级域至少两个字母/汉字，避免把 3.14 当成网址
    return /^[a-zA-Z\u4e00-\u9fa5]{2,}$/.test(tld);
  }
  // 其它 scheme（如 ftp:、mailto:、javascript:）不当作普通网址
  return false;
}

/** 只把明确的网址转成可加载的 URL，普通文字返回空串 */
export function normalizeUrl(raw: string): string {
  const s = raw.trim();
  if (s.length === 0) {
    return '';
  }
  if (/^https?:\/\//i.test(s)) {
    return s;
  }
  if (/^about:blank$/i.test(s)) {
    return 'about:blank';
  }
  // 本机地址与局域网 IP 多数只支持 http，直接按 http 打开（带端口的主机名优先于 scheme 判断）
  if (/^localhost(:\d+)?([\/?#].*)?$/i.test(s) || /^\d{1,3}(\.\d{1,3}){3}(:\d+)?([\/?#].*)?$/.test(s)) {
    return 'http://' + s;
  }
  if (looksLikeUrl(s)) {
    return 'https://' + s;
  }
  return '';
}

export function buildSearchUrl(engineIdx: number, query: string): string {
  const idx = engineIdx >= 0 && engineIdx < ENGINE_URLS.length ? engineIdx : 0;
  return ENGINE_URLS[idx].replace('%s', encodeURIComponent(query));
}

/** 地址栏回车 / 搜索建议最终加载的地址 */
export function resolveInput(raw: string, engineIdx: number): string {
  const s = raw.trim();
  if (s.length === 0) {
    return '';
  }
  const u = normalizeUrl(s);
  if (u.length > 0) {
    return u;
  }
  return buildSearchUrl(engineIdx, s);
}

/** 从 URL 提取用于展示的域名 */
export function getDomain(url: string): string {
  let s = url.trim();
  const scheme = getScheme(s);
  if (scheme.length > 0) {
    s = s.substring(scheme.length + 1);
    if (s.startsWith('//')) {
      s = s.substring(2);
    }
  }
  let end = s.length;
  const chars = ['/', '?', '#'];
  for (let i = 0; i < chars.length; i++) {
    const p = s.indexOf(chars[i]);
    if (p >= 0 && p < end) {
      end = p;
    }
  }
  let host = s.substring(0, end);
  if (host.toLowerCase().startsWith('www.')) {
    host = host.substring(4);
  }
  return host;
}

/** 展示用：去掉协议、www 和末尾斜杠的简短地址 */
export function prettyUrl(url: string): string {
  let s = url.trim();
  const scheme = getScheme(s);
  if (scheme === 'http' || scheme === 'https') {
    s = s.substring(scheme.length + 3);
  }
  if (s.toLowerCase().startsWith('www.')) {
    s = s.substring(4);
  }
  if (s.endsWith('/')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

export function firstLetter(text: string, fallback: string): string {
  const s = text.trim();
  const chars = Array.from(s);
  if (chars.length > 0) {
    const first = chars[0];
    if (/[a-zA-Z]/.test(first)) {
      return first.toUpperCase();
    }
    if (/[\u4e00-\u9fa5A-Za-z0-9]/.test(first)) {
      return first;
    }
    // emoji 等增补平面字符（长度为 2 的代理对）完整返回，不截断成半个字符
    if (first.length > 1) {
      return first;
    }
  }
  const fchars = Array.from(fallback.trim());
  if (fchars.length > 0) {
    const ch = fchars[0];
    return /[a-zA-Z]/.test(ch) ? ch.toUpperCase() : ch;
  }
  return '网';
}

/** 按 Unicode 码点截断，避免把 emoji 等代理对截成半个字符 */
export function sliceChars(text: string, max: number): string {
  const chars = Array.from(text);
  if (chars.length <= max) {
    return text;
  }
  return chars.slice(0, max).join('');
}

/** 根据网页标题/域名生成 favicon 字母与颜色 */
export function pageIdentity(title: string, domain: string, tintPastel: string, tintDeep: string): TintDef {
  const letter = firstLetter(title, domain);
  const useFallback = tintPastel.length === 0 || tintDeep.length === 0;
  const t = useFallback ? fallbackTint(domain.length > 0 ? domain : title) : new TintDef(tintPastel, tintDeep);
  return t;
}

/** 历史记录的图标首字母、标题、域名与颜色（Index 历史面板与 OmniboxPanel 共用） */
export function historyItemLetter(item: HistoryItem): string {
  return firstLetter(item.title, getDomain(item.url));
}

export function historyItemColor(item: HistoryItem, dark: boolean): string {
  const domain = getDomain(item.url);
  const deep = item.tintDeep.length > 0 ? item.tintDeep : fallbackTint(domain).deep;
  return forDark(deep, dark);
}

export function historyItemTitle(item: HistoryItem): string {
  if (item.title.length > 0) {
    return item.title;
  }
  return historyItemDomain(item);
}

export function historyItemDomain(item: HistoryItem): string {
  const domain = getDomain(item.url);
  return domain.length > 0 ? domain : item.url;
}

function isHexColor(value: string): boolean {
  return /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value);
}

/**
 * 解析并校验本地保存的常去快捷方式。
 * 返回 null 表示整体数据损坏（调用方保留默认值）；返回 [] 表示用户确实清空了列表。
 */
export function parseQuickLinks(raw: string): QuickLink[] | null {
  if (raw.trim().length === 0) {
    return null;
  }
  let arr: QuickLink[] = [];
  try {
    arr = JSON.parse(raw) as QuickLink[];
  } catch (e) {
    return null;
  }
  if (!Array.isArray(arr)) {
    return null;
  }
  const out: QuickLink[] = [];
  for (let i = 0; i < arr.length && out.length < MAX_QUICK_LINKS; i++) {
    const item = arr[i];
    if (item === null || item === undefined) {
      continue;
    }
    try {
      const id = item.id;
      const rawUrl = item.url;
      if (typeof id !== 'number' || !Number.isFinite(id) || id <= 0 || Math.floor(id) !== id) {
        continue;
      }
      if (typeof rawUrl !== 'string' || rawUrl.trim().length === 0) {
        continue;
      }
      const url = rawUrl.trim();
      const domain = getDomain(url);
      const rawLabel = item.label;
      const label = typeof rawLabel === 'string' && rawLabel.trim().length > 0
        ? rawLabel.trim()
        : (domain.length > 0 ? domain : url);
      const rawLetter = item.letter;
      const letter = typeof rawLetter === 'string' && rawLetter.length > 0
        ? rawLetter
        : firstLetter(label, domain);
      const rawColor = item.color;
      const color = typeof rawColor === 'string' && isHexColor(rawColor)
        ? rawColor
        : fallbackTint(domain).deep;
      out.push(new QuickLink(id, label, url, letter, color));
    } catch (e) {
      continue;
    }
  }
  if (arr.length > 0 && out.length === 0) {
    return null;
  }
  return out;
}

/**
 * 解析并校验本地保存的浏览历史。
 * 返回 null 表示整体数据损坏（调用方保留默认值）；返回 [] 表示没有有效记录。
 */
export function parseHistory(raw: string): HistoryItem[] | null {
  if (raw.trim().length === 0) {
    return null;
  }
  let arr: HistoryItem[] = [];
  try {
    arr = JSON.parse(raw) as HistoryItem[];
  } catch (e) {
    return null;
  }
  if (!Array.isArray(arr)) {
    return null;
  }
  const out: HistoryItem[] = [];
  for (let i = 0; i < arr.length && out.length < MAX_HISTORY; i++) {
    const item = arr[i];
    if (item === null || item === undefined) {
      continue;
    }
    try {
      const rawUrl = item.url;
      const time = item.time;
      if (typeof rawUrl !== 'string' || rawUrl.trim().length === 0) {
        continue;
      }
      if (typeof time !== 'number' || !Number.isFinite(time) || time <= 0) {
        continue;
      }
      const url = rawUrl.trim();
      const domain = getDomain(url);
      const rawTitle = item.title;
      const title = typeof rawTitle === 'string' && rawTitle.trim().length > 0
        ? rawTitle.trim()
        : (domain.length > 0 ? domain : url);
      const rawPastel = item.tintPastel;
      const rawDeep = item.tintDeep;
      const record = new HistoryItem();
      record.title = title;
      record.url = url;
      record.time = time;
      record.tintPastel = typeof rawPastel === 'string' && isHexColor(rawPastel) ? rawPastel : '';
      record.tintDeep = typeof rawDeep === 'string' && isHexColor(rawDeep) ? rawDeep : '';
      out.push(record);
    } catch (e) {
      continue;
    }
  }
  if (arr.length > 0 && out.length === 0) {
    return null;
  }
  return out;
}

// ---------------------------------------------------------------------------
// 时间 / 问候语
// ---------------------------------------------------------------------------

export function pad2(n: number): string {
  return n < 10 ? '0' + n : '' + n;
}

export function formatClock(ms: number): string {
  const d = new Date(ms);
  return pad2(d.getHours()) + ':' + pad2(d.getMinutes());
}

const WEEK_NAMES: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

export function formatDateCN(ms: number): string {
  const d = new Date(ms);
  return (d.getMonth() + 1) + '月' + d.getDate() + '日 ' + WEEK_NAMES[d.getDay()];
}

export function greetingFor(ms: number): string {
  const h = new Date(ms).getHours();
  if (h < 5) {
    return '夜深了';
  }
  if (h < 9) {
    return '早上好';
  }
  if (h < 12) {
    return '上午好';
  }
  if (h < 14) {
    return '中午好';
  }
  if (h < 18) {
    return '下午好';
  }
  return '晚上好';
}

function isSameDay(a: Date, b: Date): boolean {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

export function formatHistoryTime(ts: number, nowMs: number): string {
  if (ts <= 0) {
    return '';
  }
  const d = new Date(ts);
  const now = new Date(nowMs);
  if (isSameDay(d, now)) {
    return pad2(d.getHours()) + ':' + pad2(d.getMinutes());
  }
  const y = new Date(nowMs - 86400000);
  if (isSameDay(d, y)) {
    return '昨天';
  }
  if (d.getFullYear() === now.getFullYear()) {
    return (d.getMonth() + 1) + '月' + d.getDate() + '日';
  }
  return d.getFullYear() + '/' + (d.getMonth() + 1) + '/' + d.getDate();
}

// ---------------------------------------------------------------------------
// 网络错误文案
// ---------------------------------------------------------------------------

export function describeNetError(code: number, info: string): string {
  const raw = info.toLowerCase();
  if (code === -106 || raw.indexOf('internet_disconnected') >= 0) {
    return '网络似乎断开了，检查网络后再试';
  }
  if (code === -105 || raw.indexOf('name_not_resolved') >= 0) {
    return '找不到这个网站，检查一下地址是否拼错';
  }
  if (code === -102 || raw.indexOf('connection_refused') >= 0) {
    return '网站拒绝了连接，服务可能暂时不可用';
  }
  if (code === -118 || code === -7 || raw.indexOf('timed_out') >= 0) {
    return '连接超时了，请稍后重试';
  }
  if (code === -109 || raw.indexOf('address_unreachable') >= 0) {
    return '当前网络无法访问这个地址';
  }
  if (code <= -200 && code > -300) {
    return '网站的安全证书有问题，已停止访问';
  }
  if (raw.indexOf('ssl') >= 0 || raw.indexOf('cert') >= 0) {
    return '网站的安全证书有问题，已停止访问';
  }
  return '页面没能加载出来，请稍后重试';
}
