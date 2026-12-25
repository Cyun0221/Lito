import { describe, expect, it } from 'vitest';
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
  buildSearchUrl,
  defaultQuickLinks,
  describeNetError,
  fallbackTint,
  firstLetter,
  formatDateCN,
  formatHistoryTime,
  getDomain,
  getScheme,
  greetingFor,
  historyItemColor,
  historyItemDomain,
  historyItemLetter,
  historyItemTitle,
  isWebUrl,
  looksLikeUrl,
  luminance,
  normalizeUrl,
  pad2,
  pageIdentity,
  parseHistory,
  parseQuickLinks,
  prettyUrl,
  readableColor,
  resolveInput,
  sliceChars,
  tintFromRgb
} from '../entry/src/main/ets/model/Models.ets';

describe('constants and defaults', () => {
  it('keeps stable defaults', () => {
    expect(PREF_NAME).toBe('fuguang_store');
    expect(MAX_TABS).toBe(8);
    expect(MAX_HISTORY).toBe(200);
    expect(MAX_QUICK_LINKS).toBe(12);
    expect(STORE_VERSION).toBe(1);
    expect(DEFAULT_THEME_MODE).toBe(0);
    expect(DEFAULT_ACCENT_IDX).toBe(0);
    expect(DEFAULT_WALLPAPER_IDX).toBe(0);
    expect(DEFAULT_BLUR_LEVEL).toBe(1);
    expect(DEFAULT_BLUR_ON).toBe(true);
    expect(DEFAULT_DOCK_RADIUS).toBe(29);
    expect(DEFAULT_DYNAMIC_TINT).toBe(true);
    expect(DEFAULT_ENGINE_IDX).toBe(0);
  });

  it('provides 8 unique default quick links', () => {
    const links = defaultQuickLinks();
    expect(links).toHaveLength(8);
    expect(new Set(links.map((l) => l.id)).size).toBe(8);
    expect(links[0].label).toBe('哔哩哔哩');
    expect(links[0].url).toBe('https://m.bilibili.com');
    expect(links.every((l) => l instanceof QuickLink && l.label.length > 0 && l.url.startsWith('https://'))).toBe(true);
  });

  it('keeps tab SSL state off by default', () => {
    const tab = new TabItem();
    expect(tab.error).toBe(false);
    expect(tab.sslError).toBe(false);
  });
});

describe('scheme and URL helpers', () => {
  it('extracts schemes case-insensitively', () => {
    expect(getScheme('https://example.com')).toBe('https');
    expect(getScheme('HTTP://example.com')).toBe('http');
    expect(getScheme('mailto:a@b.com')).toBe('mailto');
    expect(getScheme('example.com')).toBe('');
    expect(getScheme(':broken')).toBe('');
  });

  it('classifies web URLs', () => {
    expect(isWebUrl('https://example.com')).toBe(true);
    expect(isWebUrl('http://example.com')).toBe(true);
    expect(isWebUrl('about:blank')).toBe(true);
    expect(isWebUrl('data:text/plain,hi')).toBe(true);
    expect(isWebUrl('blob:https://example.com/id')).toBe(true);
    expect(isWebUrl('file:///tmp/a')).toBe(true);
    expect(isWebUrl('ftp://example.com')).toBe(false);
    expect(isWebUrl('javascript:alert(1)')).toBe(false);
  });

  it('recognizes URL-like input without treating plain words or numbers as URLs', () => {
    expect(looksLikeUrl('example.com')).toBe(true);
    expect(looksLikeUrl('https://example.com/path')).toBe(true);
    expect(looksLikeUrl('http://localhost:8080')).toBe(true);
    expect(looksLikeUrl('localhost')).toBe(true);
    expect(looksLikeUrl('localhost:8080')).toBe(true);
    expect(looksLikeUrl('example.com:8080/path?q=1')).toBe(true);
    expect(looksLikeUrl('127.0.0.1:8080/path')).toBe(true);
    expect(looksLikeUrl('中文.中国')).toBe(true);
    expect(looksLikeUrl('about:blank')).toBe(true);
    expect(looksLikeUrl('hello world')).toBe(false);
    expect(looksLikeUrl('hello')).toBe(false);
    expect(looksLikeUrl('3.14')).toBe(false);
    expect(looksLikeUrl('a.b')).toBe(false);
    expect(looksLikeUrl('javascript:alert(1)')).toBe(false);
    expect(looksLikeUrl('mailto:a@b.com')).toBe(false);
    expect(looksLikeUrl('ftp://example.com')).toBe(false);
    expect(looksLikeUrl('')).toBe(false);
  });

  it('normalizes user input to a loadable URL', () => {
    expect(normalizeUrl('example.com')).toBe('https://example.com');
    expect(normalizeUrl('  example.com/path  ')).toBe('https://example.com/path');
    expect(normalizeUrl('https://example.com/a')).toBe('https://example.com/a');
    expect(normalizeUrl('HTTP://example.com')).toBe('HTTP://example.com');
    expect(normalizeUrl('localhost')).toBe('http://localhost');
    expect(normalizeUrl('localhost:8080')).toBe('http://localhost:8080');
    expect(normalizeUrl('example.com:8080/path')).toBe('https://example.com:8080/path');
    expect(normalizeUrl('192.168.1.10:8080/a')).toBe('http://192.168.1.10:8080/a');
    expect(normalizeUrl('about:blank')).toBe('about:blank');
    expect(normalizeUrl('hello world')).toBe('');
    expect(normalizeUrl('javascript:alert(1)')).toBe('');
    expect(normalizeUrl('mailto:a@b.com')).toBe('');
    expect(normalizeUrl('')).toBe('');
  });

  it('builds search URLs for each engine and falls back to Bing', () => {
    expect(buildSearchUrl(0, 'hello')).toBe('https://cn.bing.com/search?q=hello');
    expect(buildSearchUrl(1, 'hello world')).toBe('https://m.baidu.com/s?wd=hello%20world');
    expect(buildSearchUrl(2, '鸿蒙')).toBe('https://www.google.com/search?q=%E9%B8%BF%E8%92%99');
    expect(buildSearchUrl(3, 'a b')).toBe('https://duckduckgo.com/?q=a%20b');
    expect(buildSearchUrl(-1, 'x')).toBe('https://cn.bing.com/search?q=x');
    expect(buildSearchUrl(99, 'x')).toBe('https://cn.bing.com/search?q=x');
  });

  it('resolves omnibox input to URL or search', () => {
    expect(resolveInput('example.com', 0)).toBe('https://example.com');
    expect(resolveInput('hello', 0)).toBe('https://cn.bing.com/search?q=hello');
    expect(resolveInput('hello world', 1)).toBe('https://m.baidu.com/s?wd=hello%20world');
    expect(resolveInput('  ', 0)).toBe('');
    expect(resolveInput('test', 99)).toBe('https://cn.bing.com/search?q=test');
  });

  it('extracts display domains and pretty URLs', () => {
    expect(getDomain('https://www.example.com/path?q=1')).toBe('example.com');
    expect(getDomain('http://m.baidu.com/s?wd=x')).toBe('m.baidu.com');
    expect(getDomain('https://WWW.Example.com/a')).toBe('Example.com');
    expect(getDomain('https://example.com')).toBe('example.com');
    expect(getDomain('')).toBe('');
    expect(prettyUrl('https://www.example.com/')).toBe('example.com');
    expect(prettyUrl('http://example.com/a/b')).toBe('example.com/a/b');
    expect(prettyUrl('https://www.example.com/path/')).toBe('example.com/path');
    expect(prettyUrl('example.com')).toBe('example.com');
  });
});

describe('labels, colors and identity', () => {
  it('picks the first visible character with fallback', () => {
    expect(firstLetter('bilibili', '')).toBe('B');
    expect(firstLetter('知乎', '')).toBe('知');
    expect(firstLetter('123abc', '')).toBe('1');
    expect(firstLetter('', 'github.com')).toBe('G');
    expect(firstLetter('', '')).toBe('网');
    expect(firstLetter('   ', '   ')).toBe('网');
  });

  it('handles emoji and other surrogate pairs without splitting them', () => {
    expect(firstLetter('😀 快乐', '')).toBe('😀');
    expect(firstLetter('', '🚀.example')).toBe('🚀');
    expect(sliceChars('😀😀😀', 2)).toBe('😀😀');
    expect(sliceChars('😀😀😀', 5)).toBe('😀😀😀');
    expect(sliceChars('ab😀cd', 3)).toBe('ab😀');
  });

  it('computes luminance and readable colors', () => {
    expect(luminance('#000000')).toBe(0);
    expect(luminance('#FFFFFF')).toBeCloseTo(1, 5);
    expect(readableColor('#000000')).toBe('#000000');
    const light = readableColor('#FFFFFF');
    expect(light.startsWith('#')).toBe(true);
    expect(luminance(light)).toBeLessThanOrEqual(0.2);
  });

  it('derives tints from rgb and rejects gray/dark colors', () => {
    const gray = tintFromRgb(128, 128, 128);
    expect(gray.pastel).toBe('');
    expect(gray.deep).toBe('');
    const dark = tintFromRgb(10, 20, 30);
    expect(dark.pastel).toBe('');
    expect(dark.deep).toBe('');
    const colorful = tintFromRgb(61, 91, 240);
    expect(colorful.pastel.startsWith('#')).toBe(true);
    expect(colorful.deep.startsWith('#')).toBe(true);
    expect(luminance(colorful.deep)).toBeLessThanOrEqual(0.2);
  });

  it('falls back to stable domain tints', () => {
    const a = fallbackTint('github.com');
    const b = fallbackTint('github.com');
    expect(a.pastel).toBe(b.pastel);
    expect(a.deep).toBe(b.deep);
    expect(a.pastel).toMatch(/^#[0-9A-F]{6}$/i);
    expect(a.deep).toMatch(/^#[0-9A-F]{6}$/i);
    const identity = pageIdentity('', '', '', '');
    expect(identity.pastel).toBe(fallbackTint('').pastel);
    expect(identity.deep).toBe(fallbackTint('').deep);
  });
});

describe('time and greeting helpers', () => {
  it('pads numbers', () => {
    expect(pad2(0)).toBe('00');
    expect(pad2(9)).toBe('09');
    expect(pad2(10)).toBe('10');
    expect(pad2(99)).toBe('99');
  });

  it('formats Chinese dates and history times', () => {
    const date = new Date(2026, 11, 19, 12, 0, 0).getTime();
    expect(formatDateCN(date)).toBe('12月19日 周六');
    const now = new Date(2026, 11, 19, 12, 0, 0).getTime();
    expect(formatHistoryTime(0, now)).toBe('');
    expect(formatHistoryTime(new Date(2026, 11, 19, 9, 5).getTime(), now)).toBe('09:05');
    expect(formatHistoryTime(new Date(2026, 11, 18, 23, 0).getTime(), now)).toBe('昨天');
    expect(formatHistoryTime(new Date(2026, 10, 5, 10, 0).getTime(), now)).toBe('11月5日');
    expect(formatHistoryTime(new Date(2025, 10, 5, 10, 0).getTime(), now)).toBe('2025/11/5');
  });

  it('returns time-of-day greetings', () => {
    const at = (hour: number): string => greetingFor(new Date(2026, 0, 1, hour, 0, 0).getTime());
    expect(at(3)).toBe('夜深了');
    expect(at(7)).toBe('早上好');
    expect(at(10)).toBe('上午好');
    expect(at(13)).toBe('中午好');
    expect(at(15)).toBe('下午好');
    expect(at(20)).toBe('晚上好');
    expect(at(23)).toBe('晚上好');
  });
});

describe('persisted quick links and history parsing', () => {
  it('rejects corrupted or non-array quick links', () => {
    expect(parseQuickLinks('')).toBeNull();
    expect(parseQuickLinks('not json')).toBeNull();
    expect(parseQuickLinks('{}')).toBeNull();
    expect(parseQuickLinks('null')).toBeNull();
    expect(parseQuickLinks('42')).toBeNull();
  });

  it('accepts empty quick links so clearing all persists', () => {
    expect(parseQuickLinks('[]')).toEqual([]);
  });

  it('filters invalid quick links and sanitizes missing fields', () => {
    const parsed = parseQuickLinks(JSON.stringify([
      { id: 1, label: '知乎', url: 'https://www.zhihu.com', letter: '知', color: '#1D5FD6' },
      null,
      { id: -1, url: 'https://bad.example' },
      { id: 2, url: 'https://example.com/a', letter: '', color: 'red' },
      { id: 3, label: '', url: '', letter: 'x', color: '#fff' }
    ]));
    expect(parsed).not.toBeNull();
    expect(parsed).toHaveLength(2);
    expect(parsed![0]).toMatchObject({
      id: 1, label: '知乎', url: 'https://www.zhihu.com', letter: '知', color: '#1D5FD6'
    });
    expect(parsed![1]).toMatchObject({
      id: 2, label: 'example.com', url: 'https://example.com/a', letter: 'E'
    });
    expect(parsed![1].color).toBe(fallbackTint('example.com').deep);
  });

  it('returns null when all non-empty quick link entries are invalid', () => {
    expect(parseQuickLinks(JSON.stringify([{ id: 0, url: 'x' }, { foo: 'bar' }]))).toBeNull();
  });

  it('clamps quick links to MAX_QUICK_LINKS', () => {
    const many = Array.from({ length: 20 }, (_, i) => ({
      id: i + 1, label: `L${i}`, url: `https://e${i}.com`, letter: 'E', color: '#123456'
    }));
    const parsed = parseQuickLinks(JSON.stringify(many));
    expect(parsed).toHaveLength(MAX_QUICK_LINKS);
    expect(parsed![0].id).toBe(1);
    expect(parsed![MAX_QUICK_LINKS - 1].id).toBe(MAX_QUICK_LINKS);
  });

  it('rejects corrupted or non-array history', () => {
    expect(parseHistory('')).toBeNull();
    expect(parseHistory('{oops')).toBeNull();
    expect(parseHistory('{"url":"https://x.com"}')).toBeNull();
    expect(parseHistory('[]')).toEqual([]);
  });

  it('filters invalid history entries and fills safe defaults', () => {
    const parsed = parseHistory(JSON.stringify([
      { title: '首页', url: 'https://example.com', time: 1700000000000, tintPastel: '#DAE3FF', tintDeep: '#3D5BF0' },
      null,
      { title: 'bad time', url: 'https://example.com', time: -1 },
      { title: '', url: 'https://github.com/a', time: 1700000001000, tintPastel: 'red', tintDeep: 123 },
      { title: 'missing url', time: 1700000002000 }
    ]));
    expect(parsed).not.toBeNull();
    expect(parsed).toHaveLength(2);
    expect(parsed![0]).toMatchObject({
      title: '首页', url: 'https://example.com', time: 1700000000000, tintPastel: '#DAE3FF', tintDeep: '#3D5BF0'
    });
    expect(parsed![1]).toMatchObject({
      title: 'github.com', url: 'https://github.com/a', time: 1700000001000, tintPastel: '', tintDeep: ''
    });
  });

  it('clamps history to MAX_HISTORY', () => {
    const many = Array.from({ length: MAX_HISTORY + 5 }, (_, i) => ({
      title: `t${i}`, url: `https://example.com/${i}`, time: i + 1
    }));
    const parsed = parseHistory(JSON.stringify(many));
    expect(parsed).toHaveLength(MAX_HISTORY);
  });

  it('returns null when all non-empty history entries are invalid', () => {
    expect(parseHistory(JSON.stringify([{ url: '' }, { time: 1 }]))).toBeNull();
  });
});

describe('shared history display helpers', () => {
  const makeItem = (title: string, url: string, tintDeep: string = ''): HistoryItem => {
    const item = new HistoryItem();
    item.title = title;
    item.url = url;
    item.tintDeep = tintDeep;
    return item;
  };

  it('derives letter, title and domain with domain fallbacks', () => {
    const untitled = makeItem('', 'https://www.example.com/path');
    expect(historyItemLetter(untitled)).toBe('E');
    expect(historyItemTitle(untitled)).toBe('example.com');
    expect(historyItemDomain(untitled)).toBe('example.com');

    const titled = makeItem('知乎', 'https://www.zhihu.com/question/1');
    expect(historyItemLetter(titled)).toBe('知');
    expect(historyItemTitle(titled)).toBe('知乎');
    expect(historyItemDomain(titled)).toBe('zhihu.com');
  });

  it('uses stored tint or falls back to domain tint for light and dark', () => {
    const stored = makeItem('GitHub', 'https://github.com', '#24292F');
    expect(historyItemColor(stored, false)).toBe('#24292F');
    expect(historyItemColor(stored, true)).not.toBe('#24292F');

    const fallback = makeItem('Example', 'https://example.com');
    expect(historyItemColor(fallback, false)).toBe(fallbackTint('example.com').deep);
  });
});

describe('network error descriptions', () => {
  it('maps known error codes and info strings', () => {
    expect(describeNetError(-106, '')).toBe('网络似乎断开了，检查网络后再试');
    expect(describeNetError(0, 'ERR_INTERNET_DISCONNECTED')).toBe('网络似乎断开了，检查网络后再试');
    expect(describeNetError(-105, '')).toBe('找不到这个网站，检查一下地址是否拼错');
    expect(describeNetError(-102, '')).toBe('网站拒绝了连接，服务可能暂时不可用');
    expect(describeNetError(-118, '')).toBe('连接超时了，请稍后重试');
    expect(describeNetError(-7, '')).toBe('连接超时了，请稍后重试');
    expect(describeNetError(-109, '')).toBe('当前网络无法访问这个地址');
    expect(describeNetError(-250, '')).toBe('网站的安全证书有问题，已停止访问');
    expect(describeNetError(0, 'SSL handshake failed')).toBe('网站的安全证书有问题，已停止访问');
    expect(describeNetError(0, '')).toBe('页面没能加载出来，请稍后重试');
  });
});
