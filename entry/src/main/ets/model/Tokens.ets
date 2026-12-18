/**
 * Lito · 设计变量
 * ------------------------------------------------------------
 * 想改 UI 风格，大多数时候只需要动这个文件：
 *  - ACCENT_DEFS    强调色
 *  - WALLPAPER_DEFS 主页背景
 *  - buildTokens()  玻璃透明度 / 模糊强度 / 颜色映射
 */

export class AccentDef {
  name: string = '';
  value: string = '';

  constructor(name: string, value: string) {
    this.name = name;
    this.value = value;
  }
}

export const ACCENT_DEFS: AccentDef[] = [
  new AccentDef('虹蓝', '#3D5BF0'),
  new AccentDef('松石', '#0E7C6D'),
  new AccentDef('琥珀', '#9A5B00'),
  new AccentDef('莓果', '#C1356E'),
  new AccentDef('紫藤', '#6A4BE0'),
  new AccentDef('墨蓝', '#44546B')
];

export const THEME_NAMES: string[] = ['跟随系统', '浅色', '深色'];
export const BLUR_NAMES: string[] = ['通透', '标准', '浓郁'];
export const ENGINE_NAMES: string[] = ['必应', '百度', '谷歌', 'DuckDuckGo'];

/** 搜索引擎地址模板，%s 会被替换为编码后的关键词 */
export const ENGINE_URLS: string[] = [
  'https://cn.bing.com/search?q=%s',
  'https://m.baidu.com/s?wd=%s',
  'https://www.google.com/search?q=%s',
  'https://duckduckgo.com/?q=%s'
];

export class WallpaperDef {
  name: string = '';
  // 浅色
  lTop: string = '';
  lMid: string = '';
  lBottom: string = '';
  lG: string[] = [];
  // 深色
  dTop: string = '';
  dMid: string = '';
  dBottom: string = '';
  dG: string[] = [];
}

export const WALLPAPER_DEFS: WallpaperDef[] = [
  {
    name: '晨雾',
    lTop: '#E3EDFF', lMid: '#EEF2F9', lBottom: '#FBEDF4',
    lG: ['#8FBCFF', '#FFB2D8', '#8FE7DB', '#FFE0A8'],
    dTop: '#070D1A', dMid: '#0A1224', dBottom: '#0D1021',
    dG: ['#2C52B0', '#7E3D86', '#1C6E70', '#5E4A22']
  },
  {
    name: '潮汐',
    lTop: '#DDF1F6', lMid: '#ECF3F8', lBottom: '#E5ECFC',
    lG: ['#77D4E8', '#86A6FF', '#A9EFD3', '#D3C4FF'],
    dTop: '#050F19', dMid: '#071421', dBottom: '#091120',
    dG: ['#0E6282', '#294FA8', '#0F6E60', '#43338A']
  },
  {
    name: '晚霞',
    lTop: '#F6E8F8', lMid: '#F5EDF5', lBottom: '#FDF0E6',
    lG: ['#FF9FC8', '#BFA0FF', '#FFCE85', '#FFB196'],
    dTop: '#100A1A', dMid: '#140C20', dBottom: '#190E19',
    dG: ['#8C3068', '#5638A6', '#9A5326', '#7A2E46']
  },
  {
    name: '月白',
    lTop: '#EEF1F6', lMid: '#F4F5F8', lBottom: '#E9ECF4',
    lG: ['#BFD0EC', '#D7DFEF', '#B5C4DF', '#FFFFFF'],
    dTop: '#090C12', dMid: '#0C1018', dBottom: '#090C13',
    dG: ['#2E3A52', '#1F2B40', '#3C4862', '#161F33']
  }
];

/** 8 位背景光晕的透明端点（与起始色同色相，避免渐变发灰） */
const GLOW_ALPHA_LIGHT: number[] = [0.82, 0.7, 0.68, 0.55];
const GLOW_ALPHA_DARK: number[] = [0.62, 0.52, 0.5, 0.42];

export function clampByte(v: number): number {
  const n = Math.round(v);
  return n < 0 ? 0 : (n > 255 ? 255 : n);
}

export function hexToRgb(hex: string): number[] {
  let h = hex.replace('#', '');
  if (h.length === 8) {
    h = h.substring(2);
  }
  if (h.length === 3) {
    h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
  }
  if (h.length !== 6) {
    return [0, 0, 0];
  }
  return [parseInt(h.substring(0, 2), 16), parseInt(h.substring(2, 4), 16), parseInt(h.substring(4, 6), 16)];
}

export function toHex(r: number, g: number, b: number): string {
  const h = (n: number): string => {
    const s = clampByte(n).toString(16);
    return s.length < 2 ? '0' + s : s;
  };
  return '#' + h(r) + h(g) + h(b);
}

export function rgba(hex: string, alpha: number): string {
  const c = hexToRgb(hex);
  return 'rgba(' + c[0] + ',' + c[1] + ',' + c[2] + ',' + alpha + ')';
}

/** 与白色混合，t 越大越浅 */
export function lighten(hex: string, t: number): string {
  const c = hexToRgb(hex);
  return toHex(c[0] + (255 - c[0]) * t, c[1] + (255 - c[1]) * t, c[2] + (255 - c[2]) * t);
}

/** 与黑色混合，t 越大越深 */
export function darken(hex: string, t: number): string {
  const c = hexToRgb(hex);
  return toHex(c[0] * (1 - t), c[1] * (1 - t), c[2] * (1 - t));
}

/** 深色主题下把偏暗的品牌色提亮，保证字母图标可读 */
export function forDark(hex: string, dark: boolean): string {
  return dark ? lighten(hex, 0.42) : hex;
}

export class Tokens {
  dark: boolean = false;

  // 基础色
  bg: string = '#EEF2F8';
  ink: string = '#0D1626';
  ink2: string = '#46536B';
  ink3: string = '#5E6B83';
  accent: string = '#3D5BF0';
  accentText: string = '#3D5BF0';
  onAccent: string = '#FFFFFF';
  accentSoft: string = 'rgba(61,91,240,0.10)';
  accentLine: string = 'rgba(61,91,240,0.34)';
  danger: string = '#C9343B';
  ok: string = '#1B7F5C';

  // 玻璃
  glass: string = 'rgba(255,255,255,0.55)';
  glassStrong: string = 'rgba(250,252,255,0.80)';
  glassSoft: string = 'rgba(255,255,255,0.34)';
  glassThin: string = 'rgba(255,255,255,0.20)';
  glassBorder: string = 'rgba(255,255,255,0.80)';
  glassBorderSoft: string = 'rgba(255,255,255,0.52)';
  scrim: string = 'rgba(10,18,36,0.28)';
  scrimLight: string = 'rgba(10,18,36,0.10)';
  shadow: string = 'rgba(26,45,98,0.18)';
  shadowSoft: string = 'rgba(26,45,98,0.10)';
  divider: string = 'rgba(13,22,38,0.08)';
  card: string = 'rgba(255,255,255,0.46)';
  /** 标签页总览整屏磨砂底 */
  tabsScrim: string = 'rgba(236,241,248,0.72)';

  // 模糊
  blur: number = 24;
  saturation: number = 1.4;
  brightness: number = 1.04;
  dockRadius: number = 29;

  // 主页背景
  wallpaperName: string = '晨雾';
  wTop: string = '#E3EDFF';
  wMid: string = '#EEF2F9';
  wBottom: string = '#FBEDF4';
  wG1: string = 'rgba(143,188,255,0.82)';
  wG1z: string = 'rgba(143,188,255,0)';
  wG2: string = 'rgba(255,178,216,0.70)';
  wG2z: string = 'rgba(255,178,216,0)';
  wG3: string = 'rgba(143,231,219,0.68)';
  wG3z: string = 'rgba(143,231,219,0)';
  wG4: string = 'rgba(255,224,168,0.55)';
  wG4z: string = 'rgba(255,224,168,0)';

  // 当前网页主色（动态取色：给网页模式的底栏描边用）
  pageGlow: string = 'rgba(61,91,240,0.22)';
  pageGlowSoft: string = 'rgba(61,91,240,0)';
  dockTintLine: string = 'rgba(255,255,255,0.52)';
}

/**
 * 根据设置计算整套设计变量。
 * 所有组件只读 Tokens，不直接写死颜色，改这里就能换肤。
 */
export function buildTokens(dark: boolean, accentIdx: number, wallpaperIdx: number, blurLevel: number,
  blurOn: boolean, dockRadius: number): Tokens {
  const t = new Tokens();
  t.dark = dark;
  const safeAccent = accentIdx >= 0 && accentIdx < ACCENT_DEFS.length ? accentIdx : 0;
  const accentHex = ACCENT_DEFS[safeAccent].value;
  t.accent = accentHex;
  t.accentText = dark ? lighten(accentHex, 0.42) : accentHex;
  t.onAccent = '#FFFFFF';
  t.accentSoft = dark ? rgba(lighten(accentHex, 0.25), 0.18) : rgba(accentHex, 0.10);
  t.accentLine = dark ? rgba(lighten(accentHex, 0.3), 0.5) : rgba(accentHex, 0.32);
  t.dockRadius = dockRadius < 16 ? 16 : (dockRadius > 32 ? 32 : dockRadius);

  const level = blurLevel < 0 ? 0 : (blurLevel > 2 ? 2 : blurLevel);
  if (blurOn) {
    t.blur = level === 0 ? 14 : (level === 1 ? 24 : 38);
    t.saturation = 1.28 + level * 0.16;
  } else {
    t.blur = 0;
    t.saturation = 1;
  }
  t.brightness = dark ? 0.94 : 1.04;

  if (dark) {
    t.bg = '#080E1C';
    t.ink = '#F2F6FD';
    t.ink2 = '#A6B3C8';
    t.ink3 = '#93A1B8';
    t.danger = '#FF8A8E';
    t.ok = '#5BD3A6';
    t.divider = 'rgba(255,255,255,0.09)';
    t.shadow = 'rgba(0,0,0,0.42)';
    t.shadowSoft = 'rgba(0,0,0,0.26)';
    t.scrim = 'rgba(2,5,12,0.58)';
    t.scrimLight = 'rgba(2,5,12,0.22)';
    t.tabsScrim = blurOn ? 'rgba(8,13,24,0.72)' : 'rgba(8,13,24,0.94)';
    if (blurOn) {
      // 深色玻璃用深蓝墨色做底，而不是白色薄纱：这样浅色网页上文字依然清晰
      t.glass = 'rgba(14,22,38,' + (0.60 + level * 0.04).toFixed(2) + ')';
      t.glassStrong = 'rgba(16,24,40,' + (0.82 + level * 0.025).toFixed(3) + ')';
      t.glassSoft = 'rgba(255,255,255,' + (0.065 + level * 0.012).toFixed(3) + ')';
      t.glassThin = 'rgba(255,255,255,0.05)';
      t.glassBorder = 'rgba(255,255,255,0.16)';
      t.glassBorderSoft = 'rgba(255,255,255,0.10)';
      t.card = 'rgba(255,255,255,0.075)';
    } else {
      t.glass = 'rgba(20,28,46,0.92)';
      t.glassStrong = 'rgba(18,26,43,0.96)';
      t.glassSoft = 'rgba(28,38,60,0.88)';
      t.glassThin = 'rgba(255,255,255,0.07)';
      t.glassBorder = 'rgba(255,255,255,0.14)';
      t.glassBorderSoft = 'rgba(255,255,255,0.08)';
      t.card = 'rgba(28,38,60,0.82)';
    }
  } else {
    t.bg = '#EEF2F8';
    t.ink = '#0D1626';
    t.ink2 = '#46536B';
    t.ink3 = '#5E6B83';
    t.danger = '#C9343B';
    t.ok = '#1B7F5C';
    t.divider = 'rgba(13,22,38,0.08)';
    t.shadow = 'rgba(26,45,98,0.18)';
    t.shadowSoft = 'rgba(26,45,98,0.10)';
    t.scrim = 'rgba(10,18,36,0.28)';
    t.scrimLight = 'rgba(10,18,36,0.10)';
    t.tabsScrim = blurOn ? 'rgba(236,241,248,0.72)' : 'rgba(236,241,248,0.95)';
    if (blurOn) {
      t.glass = 'rgba(255,255,255,' + (0.54 + level * 0.04).toFixed(2) + ')';
      t.glassStrong = 'rgba(250,252,255,' + (0.74 + level * 0.04).toFixed(2) + ')';
      t.glassSoft = 'rgba(255,255,255,' + (0.28 + level * 0.04).toFixed(2) + ')';
      t.glassThin = 'rgba(255,255,255,0.18)';
      t.glassBorder = 'rgba(255,255,255,0.82)';
      t.glassBorderSoft = 'rgba(255,255,255,0.52)';
      t.card = 'rgba(255,255,255,0.42)';
    } else {
      t.glass = 'rgba(250,252,255,0.92)';
      t.glassStrong = 'rgba(250,252,255,0.97)';
      t.glassSoft = 'rgba(255,255,255,0.76)';
      t.glassThin = 'rgba(255,255,255,0.5)';
      t.glassBorder = 'rgba(255,255,255,0.9)';
      t.glassBorderSoft = 'rgba(255,255,255,0.6)';
      t.card = 'rgba(255,255,255,0.82)';
    }
  }

  const wIdx = wallpaperIdx >= 0 && wallpaperIdx < WALLPAPER_DEFS.length ? wallpaperIdx : 0;
  const w = WALLPAPER_DEFS[wIdx];
  t.wallpaperName = w.name;
  t.wTop = dark ? w.dTop : w.lTop;
  t.wMid = dark ? w.dMid : w.lMid;
  t.wBottom = dark ? w.dBottom : w.lBottom;
  const g = dark ? w.dG : w.lG;
  const ga = dark ? GLOW_ALPHA_DARK : GLOW_ALPHA_LIGHT;
  t.wG1 = rgba(g[0], ga[0]);
  t.wG1z = rgba(g[0], 0);
  t.wG2 = rgba(g[1], ga[1]);
  t.wG2z = rgba(g[1], 0);
  t.wG3 = rgba(g[2], ga[2]);
  t.wG3z = rgba(g[2], 0);
  t.wG4 = rgba(g[3], ga[3]);
  t.wG4z = rgba(g[3], 0);

  return t;
}

export function defaultTokens(): Tokens {
  return buildTokens(false, 0, 0, 1, true, 29);
}
