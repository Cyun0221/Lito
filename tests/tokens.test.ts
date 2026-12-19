import { describe, expect, it } from 'vitest';
import {
  ACCENT_DEFS,
  BLUR_NAMES,
  ENGINE_NAMES,
  ENGINE_URLS,
  THEME_NAMES,
  WALLPAPER_DEFS,
  buildTokens,
  clampByte,
  darken,
  defaultTokens,
  forDark,
  hexToRgb,
  lighten,
  rgba,
  toHex
} from '../entry/src/main/ets/model/Tokens.ets';

describe('theme definitions', () => {
  it('keeps the documented option counts', () => {
    expect(ACCENT_DEFS).toHaveLength(6);
    expect(WALLPAPER_DEFS).toHaveLength(4);
    expect(ENGINE_NAMES).toHaveLength(4);
    expect(ENGINE_URLS).toHaveLength(4);
    expect(THEME_NAMES).toEqual(['跟随系统', '浅色', '深色']);
    expect(BLUR_NAMES).toEqual(['通透', '标准', '浓郁']);
  });

  it('wraps every engine template with %s', () => {
    expect(ENGINE_URLS.every((u) => u.includes('%s'))).toBe(true);
  });

  it('provides light and dark palettes for every wallpaper', () => {
    for (const w of WALLPAPER_DEFS) {
      expect(w.lTop).toMatch(/^#[0-9A-F]{6}$/i);
      expect(w.dTop).toMatch(/^#[0-9A-F]{6}$/i);
      expect(w.lG).toHaveLength(4);
      expect(w.dG).toHaveLength(4);
    }
  });
});

describe('color utilities', () => {
  it('clamps bytes', () => {
    expect(clampByte(-5)).toBe(0);
    expect(clampByte(0)).toBe(0);
    expect(clampByte(127.6)).toBe(128);
    expect(clampByte(255)).toBe(255);
    expect(clampByte(300)).toBe(255);
  });

  it('parses 3/6/8-digit hex colors', () => {
    expect(hexToRgb('#000')).toEqual([0, 0, 0]);
    expect(hexToRgb('#abc')).toEqual([170, 187, 204]);
    expect(hexToRgb('#FF8000')).toEqual([255, 128, 0]);
    expect(hexToRgb('#80FF8000')).toEqual([255, 128, 0]);
    expect(hexToRgb('#12')).toEqual([0, 0, 0]);
  });

  it('formats hex and rgba strings', () => {
    expect(toHex(0, 128, 255)).toBe('#0080ff');
    expect(toHex(300, -10, 127.6)).toBe('#ff0080');
    expect(rgba('#FF8000', 0.5)).toBe('rgba(255,128,0,0.5)');
  });

  it('lightens and darkens colors', () => {
    expect(lighten('#000000', 0.5)).toBe('#808080');
    expect(lighten('#000000', 0)).toBe('#000000');
    expect(darken('#FFFFFF', 0.5)).toBe('#808080');
    expect(darken('#FFFFFF', 0)).toBe('#ffffff');
    expect(forDark('#3D5BF0', false)).toBe('#3D5BF0');
    expect(forDark('#3D5BF0', true)).toBe(lighten('#3D5BF0', 0.42));
  });
});

describe('buildTokens', () => {
  it('builds default light tokens', () => {
    const t = buildTokens(false, 0, 0, 1, true, 29);
    expect(t.dark).toBe(false);
    expect(t.accent).toBe('#3D5BF0');
    expect(t.accentText).toBe('#3D5BF0');
    expect(t.blur).toBe(24);
    expect(t.saturation).toBeCloseTo(1.44, 5);
    expect(t.brightness).toBe(1.04);
    expect(t.dockRadius).toBe(29);
    expect(t.wallpaperName).toBe('晨雾');
    expect(t.wTop).toBe('#E3EDFF');
    expect(t.wG1).toBe('rgba(143,188,255,0.82)');
    expect(t.wG1z).toBe('rgba(143,188,255,0)');
    expect(t.tabsScrim).toBe('rgba(236,241,248,0.72)');
  });

  it('builds dark tokens', () => {
    const t = buildTokens(true, 0, 0, 1, true, 29);
    expect(t.dark).toBe(true);
    expect(t.bg).toBe('#080E1C');
    expect(t.ink).toBe('#F2F6FD');
    expect(t.accentText).toBe(lighten('#3D5BF0', 0.42));
    expect(t.glass).toBe('rgba(14,22,38,0.64)');
    expect(t.tabsScrim).toBe('rgba(8,13,24,0.72)');
    expect(t.brightness).toBe(0.94);
    expect(t.wTop).toBe('#070D1A');
    expect(t.wG1).toBe('rgba(44,82,176,0.62)');
  });

  it('uses solid glass when blur is disabled', () => {
    const light = buildTokens(false, 0, 0, 1, false, 29);
    expect(light.blur).toBe(0);
    expect(light.saturation).toBe(1);
    expect(light.glass).toBe('rgba(250,252,255,0.92)');
    expect(light.tabsScrim).toBe('rgba(236,241,248,0.95)');
    const dark = buildTokens(true, 0, 0, 1, false, 29);
    expect(dark.blur).toBe(0);
    expect(dark.saturation).toBe(1);
    expect(dark.glass).toBe('rgba(20,28,46,0.92)');
    expect(dark.tabsScrim).toBe('rgba(8,13,24,0.94)');
  });

  it('clamps blur level and dock radius', () => {
    expect(buildTokens(false, 0, 0, 0, true, 29).blur).toBe(14);
    expect(buildTokens(false, 0, 0, 0, true, 29).saturation).toBeCloseTo(1.28, 5);
    expect(buildTokens(false, 0, 0, 2, true, 29).blur).toBe(38);
    expect(buildTokens(false, 0, 0, 2, true, 29).saturation).toBeCloseTo(1.6, 5);
    expect(buildTokens(false, 0, 0, 99, true, 29).blur).toBe(38);
    expect(buildTokens(false, 0, 0, -3, true, 29).blur).toBe(14);
    expect(buildTokens(false, 0, 0, 1, true, 10).dockRadius).toBe(16);
    expect(buildTokens(false, 0, 0, 1, true, 99).dockRadius).toBe(32);
    expect(buildTokens(false, 0, 0, 1, true, 25).dockRadius).toBe(25);
  });

  it('falls back for out-of-range accent and wallpaper indexes', () => {
    expect(buildTokens(false, 99, 0, 1, true, 29).accent).toBe('#3D5BF0');
    expect(buildTokens(false, 3, 0, 1, true, 29).accent).toBe('#C1356E');
    const sunset = buildTokens(false, 0, 2, 1, true, 29);
    expect(sunset.wallpaperName).toBe('晚霞');
    expect(sunset.wTop).toBe('#F6E8F8');
    expect(buildTokens(true, 0, 2, 1, true, 29).wTop).toBe('#100A1A');
    expect(buildTokens(false, 0, 99, 1, true, 29).wallpaperName).toBe('晨雾');
  });

  it('defaultTokens matches default light build', () => {
    const a = defaultTokens();
    const b = buildTokens(false, 0, 0, 1, true, 29);
    expect(a.dark).toBe(b.dark);
    expect(a.accent).toBe(b.accent);
    expect(a.glass).toBe(b.glass);
    expect(a.dockRadius).toBe(b.dockRadius);
    expect(a.wallpaperName).toBe(b.wallpaperName);
  });
});
