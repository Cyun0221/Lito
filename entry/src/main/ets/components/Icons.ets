/**
 * Lito · 线性图标
 * 全部用 24×24 用户坐标的 Path 手绘，颜色 / 尺寸跟随主题，不依赖系统符号库。
 *
 * 注意：ArkUI 的 Path.commands 坐标单位是 px（不是 vp），所以这里先把 24 单位
 * 路径按 vp2px(iconSize) / 24 等比放大，保证在任何屏幕密度下都铺满图标区域。
 */

function fmtNum(n: number): string {
  const r = Math.round(n * 100) / 100;
  return r === 0 ? '0' : '' + r;
}

/**
 * 把 24 单位路径按比例 k 缩放成像素坐标。
 * 只支持本文件里用到的绝对命令：M / L / H / V / C / A / Z。
 * A 命令里的旋转角与两个 flag 不参与缩放。
 */
export function scalePathCommands(d: string, k: number): string {
  const matched = d.match(/[a-zA-Z]|-?\d*\.?\d+/g);
  const tokens: string[] = matched ? matched : [];
  let out = '';
  let i = 0;
  let cmd = '';
  while (i < tokens.length) {
    const tk = tokens[i];
    if (tk.length === 1 && /[a-zA-Z]/.test(tk)) {
      cmd = tk;
      i++;
      out += (out.length > 0 ? ' ' : '') + cmd;
      continue;
    }
    const nums: number[] = [];
    if (cmd === 'M' || cmd === 'L') {
      nums.push(parseFloat(tokens[i]) * k, parseFloat(tokens[i + 1]) * k);
      i += 2;
    } else if (cmd === 'H' || cmd === 'V') {
      nums.push(parseFloat(tokens[i]) * k);
      i += 1;
    } else if (cmd === 'C') {
      for (let j = 0; j < 6; j++) {
        nums.push(parseFloat(tokens[i + j]) * k);
      }
      i += 6;
    } else if (cmd === 'A') {
      nums.push(
        parseFloat(tokens[i]) * k,
        parseFloat(tokens[i + 1]) * k,
        parseFloat(tokens[i + 2]),
        parseFloat(tokens[i + 3]),
        parseFloat(tokens[i + 4]),
        parseFloat(tokens[i + 5]) * k,
        parseFloat(tokens[i + 6]) * k
      );
      i += 7;
    } else {
      i++;
      continue;
    }
    let part = '';
    for (let j = 0; j < nums.length; j++) {
      part += (j === 0 ? ' ' : ' ') + fmtNum(nums[j]);
    }
    out += part;
  }
  return out;
}

const iconCommandCache: Map<string, string> = new Map();

@Component
export struct GlassIcon {
  @Prop name: string = 'search';
  @Prop iconSize: number = 22;
  @Prop color: string = '#0D1626';
  @Prop weight: number = 1.8;
  @Prop dim: number = 1;

  private isFill(): boolean {
    return this.name === 'dots';
  }

  private cmds(): string {
    switch (this.name) {
      case 'back':
        return 'M14.8 5 L7.8 12 L14.8 19';
      case 'forward':
        return 'M9.2 5 L16.2 12 L9.2 19';
      case 'search':
        return 'M4.5 11 A6.5 6.5 0 1 0 17.5 11 A6.5 6.5 0 1 0 4.5 11 M15.8 15.8 L20.6 20.6';
      case 'tabs':
        return 'M8 5.5 H16 A3 3 0 0 1 19 8.5 V16 M7 8.5 H13 A3 3 0 0 1 16 11.5 V16.5 A3 3 0 0 1 13 19.5 H7 A3 3 0 0 1 4 16.5 V11.5 A3 3 0 0 1 7 8.5 Z';
      case 'dots':
        return 'M3.8 12 A1.7 1.7 0 1 0 7.2 12 A1.7 1.7 0 1 0 3.8 12 Z M10.3 12 A1.7 1.7 0 1 0 13.7 12 A1.7 1.7 0 1 0 10.3 12 Z M16.8 12 A1.7 1.7 0 1 0 20.2 12 A1.7 1.7 0 1 0 16.8 12 Z';
      case 'close':
        return 'M6.2 6.2 L17.8 17.8 M17.8 6.2 L6.2 17.8';
      case 'plus':
        return 'M12 5 V19 M5 12 H19';
      case 'lock':
        return 'M8 10.5 H16 A2.5 2.5 0 0 1 18.5 13 V17.5 A2.5 2.5 0 0 1 16 20 H8 A2.5 2.5 0 0 1 5.5 17.5 V13 A2.5 2.5 0 0 1 8 10.5 Z M8.5 10.5 V8 A3.5 3.5 0 0 1 15.5 8 V10.5';
      case 'globe':
        return 'M4 12 A8 8 0 1 0 20 12 A8 8 0 1 0 4 12 M4 12 H20 M12 4 C8.6 7.2 8.6 16.8 12 20 M12 4 C15.4 7.2 15.4 16.8 12 20';
      case 'refresh':
        return 'M20.49 15 A9 9 0 1 1 18.37 5.64 L23 10 M23 4 V10 H17';
      case 'home':
        return 'M4 11.5 L12 4.5 L20 11.5 M6.5 10 V19.5 H17.5 V10 M10 19.5 V14 H14 V19.5';
      case 'history':
        return 'M4 12 A8 8 0 1 0 20 12 A8 8 0 1 0 4 12 M12 7.5 V12 L15.5 14';
      case 'settings':
        return 'M4 7 H6.8 M11.2 7 H20 M4 12 H12.8 M17.2 12 H20 M4 17 H4.8 M9.2 17 H20 M9 4.8 A2.2 2.2 0 1 1 9 9.2 A2.2 2.2 0 1 1 9 4.8 Z M15 9.8 A2.2 2.2 0 1 1 15 14.2 A2.2 2.2 0 1 1 15 9.8 Z M7 14.8 A2.2 2.2 0 1 1 7 19.2 A2.2 2.2 0 1 1 7 14.8 Z';
      case 'external':
        return 'M13 5 H19 V11 M19 5 L10 14 M17 13.5 V17 A2 2 0 0 1 15 19 H7 A2 2 0 0 1 5 17 V9 A2 2 0 0 1 7 7 H10.5';
      case 'copy':
        return 'M9 8 H17 A2.5 2.5 0 0 1 19.5 10.5 V18 A2.5 2.5 0 0 1 17 20.5 H9 A2.5 2.5 0 0 1 6.5 18 V10.5 A2.5 2.5 0 0 1 9 8 Z M4.5 15.5 V6.5 A2.5 2.5 0 0 1 7 4 H15';
      case 'bookmark':
        return 'M6.5 4.5 H17.5 V20 L12 16 L6.5 20 Z';
      case 'trash':
        return 'M5 7 H19 M9 7 V5 H15 V7 M7 7 L8 20 H16 L17 7 M10.5 11 V16.5 M13.5 11 V16.5';
      case 'check':
        return 'M5 12.5 L10 17.5 L19 7';
      case 'chevron':
        return 'M9.2 5.5 L15.8 12 L9.2 18.5';
      case 'arrowup':
        return 'M12 19 V5 M6 11 L12 5 L18 11';
      case 'alert':
        return 'M4 12 A8 8 0 1 0 20 12 A8 8 0 1 0 4 12 M12 7.5 V13 M12 16.4 V16.6';
      case 'wifi':
        return 'M3.5 9.5 C8.2 5.4 15.8 5.4 20.5 9.5 M6.5 13 C9.6 10.2 14.4 10.2 17.5 13 M9.5 16.4 C10.9 15.2 13.1 15.2 14.5 16.4 M12 19.4 V19.6';
      case 'star':
        return 'M12 4 L14.4 9.2 L20 9.9 L15.9 13.8 L17 19.4 L12 16.6 L7 19.4 L8.1 13.8 L4 9.9 L9.6 9.2 Z';
      default:
        return 'M4 12 A8 8 0 1 0 20 12 A8 8 0 1 0 4 12';
    }
  }

  /** 24 用户单位 → 物理像素的缩放系数 */
  private pixelScale(): number {
    return vp2px(this.iconSize) / 24;
  }

  private scaledCommands(): string {
    const scale = this.pixelScale();
    const key = this.name + '|' + this.iconSize + '|' + scale;
    const cached = iconCommandCache.get(key);
    if (cached !== undefined) {
      return cached;
    }
    const computed = scalePathCommands(this.cmds(), scale);
    if (iconCommandCache.size > 256) {
      iconCommandCache.clear();
    }
    iconCommandCache.set(key, computed);
    return computed;
  }

  /** 线宽按图标尺寸等比缩放，保持同一套视觉粗细 */
  private strokeWidthVp(): number {
    return this.weight * this.iconSize / 24;
  }

  build() {
    Shape() {
      Path()
        .commands(this.scaledCommands())
        .fill(this.isFill() ? this.color : Color.Transparent)
        .stroke(this.isFill() ? Color.Transparent : this.color)
        .strokeWidth(this.strokeWidthVp())
        .strokeLineCap(LineCapStyle.Round)
        .strokeLineJoin(LineJoinStyle.Round)
    }
    .width(this.iconSize)
    .height(this.iconSize)
    .opacity(this.dim)
  }
}
