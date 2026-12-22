import { Tokens, forDark } from '../model/Tokens';
import { TabItem, fallbackTint, firstLetter, sliceChars } from '../model/Models';
import { GlassIcon } from './Icons';

const FAN_HOLD_MS: number = 800;
const FAN_HOT_W: number = 64;
const FAN_HOT_H: number = 104;
const FAN_HOT_TOP_EXTRA: number = 180;
const FAN_RADIUS: number = 110;
const FAN_ITEM_BOX: number = 52;
const FAN_ITEM_SIZE: number = 46;
const FAN_ALL_W: number = 92;
const FAN_ALL_H: number = 32;
const FAN_ALL_DIST: number = 176;
const FAN_ALL_KEY: number = 100;

class FanSpot {
  tab: TabItem = new TabItem();
  x: number = 0;
  y: number = 0;

  constructor(tab: TabItem, x: number, y: number) {
    this.tab = tab;
    this.x = x;
    this.y = y;
  }
}

/**
 * Lito · 隐藏式标签扇
 * ------------------------------------------------------------
 * 仅网页模式且标签 ≥ 2 时可用，平时完全不可见：
 *   · 在握持手一侧的边缘、底栏上方留一块 64×104vp 的透明热区
 *   · 按住约 0.8 秒：淡入半圆轮廓 + 强调色进度弧，走满后扇形展开
 *   · 短按松手：什么都不触发
 *   · 按住不放滑到标签球松手：直接切换；滑到「全部」：打开标签页总览
 *   · 展开后原地松手：扇面停留，可继续点选；点空白 / 再点边缘收起
 *   · 首次进入条件时，只在握持侧提示一次约 3 秒（由设置记住已展示）
 */
@Component
export struct TabFan {
  @Prop tokens: Tokens;
  @Prop tabs: TabItem[];
  @Prop activeId: number;
  @Prop insetBottom: number;
  @Prop @Watch('onActiveChanged') active: boolean = false;
  @Prop @Watch('onSideChanged') sideRight: boolean = true;
  @Prop showFirstHint: boolean = false;
  onSwitch: (id: number) => void = (id: number) => {
  };
  onOpenAll: () => void = () => {
  };
  onHintShown: () => void = () => {
  };

  @State rootW: number = 360;
  @State rootH: number = 800;
  @State pressing: boolean = false;
  @State holdProgress: number = 0;
  @State fanOpen: boolean = false;
  @State hotTabId: number = -1;
  @State hotAll: boolean = false;
  @State hintOpacity: number = 0;

  private holdTimer: number = -1;
  private pressStartMs: number = 0;
  private touchActive: boolean = false;
  private openedThisTouch: boolean = false;
  private lastX: number = 0;
  private lastY: number = 0;
  private hintTimers: number[] = [];
  private hintStarted: boolean = false;
  private hintMarked: boolean = false;
  private spotsCacheKey: string = '';
  private cachedSpots: FanSpot[] = [];
  private cachedOthers: TabItem[] = [];

  aboutToAppear(): void {
    if (this.active) {
      this.maybeShowHint();
    }
  }

  aboutToDisappear(): void {
    this.stopHoldTimer();
    this.clearHintTimers();
  }

  private onActiveChanged(): void {
    if (!this.active) {
      this.stopHoldTimer();
      this.cancelPress();
      if (this.fanOpen) {
        this.closeFan();
      }
      this.clearHintTimers();
      this.hintOpacity = 0;
      if (!this.hintMarked) {
        this.hintStarted = false;
      }
      return;
    }
    this.maybeShowHint();
  }

  private onSideChanged(): void {
    this.stopHoldTimer();
    this.cancelPress();
    if (this.fanOpen) {
      this.closeFan();
    }
  }

  // -------------------------------------------------------------------------
  // 几何
  // -------------------------------------------------------------------------

  private hubX(): number {
    return this.sideRight ? this.rootW : 0;
  }

  /** 热区中心（距底 insetBottom + 76 + 52 = insetBottom + 128） */
  private hubY(): number {
    return this.rootH - this.insetBottom - 128;
  }

  private allX(): number {
    return this.sideRight ? this.hubX() - FAN_ALL_DIST : this.hubX() + FAN_ALL_DIST;
  }

  private allY(): number {
    return this.hubY() + 3;
  }

  private ensureSpotsCache(): void {
    let key = this.activeId + '|' + (this.sideRight ? 'r' : 'l') + '|' + Math.round(this.rootW) + 'x' +
      Math.round(this.rootH) + '|' + this.insetBottom;
    for (let i = 0; i < this.tabs.length; i++) {
      const t = this.tabs[i];
      key += '|' + t.id + ':' + t.lastUsed + ':' + t.createdAt + ':' + t.title + ':' + t.domain + ':' +
        t.tintDeep + ':' + (t.isHome ? 'h' : 'w');
    }
    if (key === this.spotsCacheKey) {
      return;
    }
    this.spotsCacheKey = key;

    const others: TabItem[] = [];
    for (let i = 0; i < this.tabs.length; i++) {
      if (this.tabs[i].id !== this.activeId) {
        others.push(this.tabs[i]);
      }
    }
    others.sort((a: TabItem, b: TabItem) => {
      const la = a.lastUsed > 0 ? a.lastUsed : a.createdAt;
      const lb = b.lastUsed > 0 ? b.lastUsed : b.createdAt;
      if (lb !== la) {
        return lb - la;
      }
      return b.id - a.id;
    });
    this.cachedOthers = others.slice(0, 4);

    const spots: FanSpot[] = [];
    const n = this.cachedOthers.length;
    const hubX = this.hubX();
    const hubY = this.hubY();
    for (let i = 0; i < n; i++) {
      let angle = 133;
      if (n === 2) {
        angle = i === 0 ? 113 : 152;
      } else if (n === 3) {
        angle = 104 + i * 30;
      } else if (n >= 4) {
        angle = 103 + i * 21.67;
      }
      const rad = angle * Math.PI / 180;
      const dx = Math.cos(rad) * FAN_RADIUS;
      const dy = Math.sin(rad) * FAN_RADIUS;
      const x = this.sideRight ? hubX + dx : hubX - dx;
      const y = hubY - dy;
      spots.push(new FanSpot(this.cachedOthers[i], x, y));
    }
    this.cachedSpots = spots;
  }

  private otherTabs(): TabItem[] {
    this.ensureSpotsCache();
    return this.cachedOthers;
  }

  private fanSpots(): FanSpot[] {
    this.ensureSpotsCache();
    return this.cachedSpots;
  }

  private hitTest(x: number, y: number): number {
    const ax = this.allX();
    const ay = this.allY();
    if (Math.abs(x - ax) <= 48 && Math.abs(y - ay) <= 23) {
      return FAN_ALL_KEY;
    }
    const spots = this.fanSpots();
    for (let i = spots.length - 1; i >= 0; i--) {
      const dx = x - spots[i].x;
      const dy = y - spots[i].y;
      if (dx * dx + dy * dy <= 32 * 32) {
        return i;
      }
    }
    return -1;
  }

  private applyHotTest(x: number, y: number): void {
    const target = this.hitTest(x, y);
    if (target === FAN_ALL_KEY) {
      this.hotAll = true;
      this.hotTabId = -1;
    } else if (target >= 0) {
      const spots = this.fanSpots();
      if (target < spots.length) {
        this.hotTabId = spots[target].tab.id;
        this.hotAll = false;
      } else {
        this.hotTabId = -1;
        this.hotAll = false;
      }
    } else {
      this.hotTabId = -1;
      this.hotAll = false;
    }
  }

  // -------------------------------------------------------------------------
  // 按住计时 / 触摸
  // -------------------------------------------------------------------------

  private stopHoldTimer(): void {
    if (this.holdTimer >= 0) {
      clearInterval(this.holdTimer);
      this.holdTimer = -1;
    }
  }

  private cancelPress(): void {
    this.pressing = false;
    this.holdProgress = 0;
    this.touchActive = false;
    this.openedThisTouch = false;
  }

  private startHold(): void {
    this.stopHoldTimer();
    this.pressStartMs = Date.now();
    this.holdProgress = 0;
    this.holdTimer = setInterval(() => {
      if (!this.pressing) {
        this.stopHoldTimer();
        return;
      }
      const elapsed = Date.now() - this.pressStartMs;
      const p = elapsed * 100 / FAN_HOLD_MS;
      if (p >= 100) {
        this.holdProgress = 100;
        this.stopHoldTimer();
        this.openFan();
      } else {
        this.holdProgress = p > 0 ? p : 0;
      }
    }, 24);
  }

  private openFan(): void {
    this.fanOpen = true;
    this.pressing = false;
    this.holdProgress = 0;
    this.hotTabId = -1;
    this.hotAll = false;
    this.openedThisTouch = this.touchActive;
    this.hideHintNow();
    if (this.touchActive) {
      this.applyHotTest(this.lastX, this.lastY);
    }
  }

  private closeFan(): void {
    this.fanOpen = false;
    this.hotTabId = -1;
    this.hotAll = false;
    this.pressing = false;
    this.holdProgress = 0;
    this.touchActive = false;
    this.openedThisTouch = false;
  }

  private pointOf(event: TouchEvent, useChanged: boolean): void {
    let list: TouchObject[] = event.touches;
    if (useChanged && event.changedTouches && event.changedTouches.length > 0) {
      list = event.changedTouches;
    }
    if (list && list.length > 0) {
      this.lastX = list[0].windowX;
      this.lastY = list[0].windowY;
    }
  }

  private pickTarget(target: number): void {
    if (target === FAN_ALL_KEY) {
      this.closeFan();
      this.onOpenAll();
      return;
    }
    const spots = this.fanSpots();
    if (target >= 0 && target < spots.length) {
      const id = spots[target].tab.id;
      this.closeFan();
      this.onSwitch(id);
    }
  }

  private pickTab(id: number): void {
    if (!this.fanOpen) {
      return;
    }
    this.closeFan();
    this.onSwitch(id);
  }

  private pickAll(): void {
    if (!this.fanOpen) {
      return;
    }
    this.closeFan();
    this.onOpenAll();
  }

  private handleTouch(event: TouchEvent): void {
    if (!this.active) {
      return;
    }
    if (event.type === TouchType.Down) {
      this.pointOf(event, false);
      if (this.fanOpen) {
        this.touchActive = true;
        this.openedThisTouch = false;
        return;
      }
      this.touchActive = true;
      this.pressing = true;
      this.openedThisTouch = false;
      if (this.hintOpacity > 0.01) {
        this.hideHintNow();
      }
      this.startHold();
      return;
    }
    if (event.type === TouchType.Move) {
      this.pointOf(event, false);
      if (this.fanOpen && this.touchActive) {
        this.applyHotTest(this.lastX, this.lastY);
      }
      return;
    }
    if (event.type === TouchType.Up) {
      this.pointOf(event, true);
      this.stopHoldTimer();
      if (this.fanOpen) {
        if (this.touchActive) {
          const target = this.hitTest(this.lastX, this.lastY);
          const openedNow = this.openedThisTouch;
          this.touchActive = false;
          this.openedThisTouch = false;
          if (target >= 0) {
            this.pickTarget(target);
          } else if (!openedNow) {
            this.closeFan();
          }
        }
        return;
      }
      this.cancelPress();
      return;
    }
    if (event.type === TouchType.Cancel) {
      this.stopHoldTimer();
      if (this.fanOpen) {
        this.touchActive = false;
        this.openedThisTouch = false;
        this.hotTabId = -1;
        this.hotAll = false;
      } else {
        this.cancelPress();
      }
    }
  }

  // -------------------------------------------------------------------------
  // 首次提示
  // -------------------------------------------------------------------------

  private clearHintTimers(): void {
    for (let i = 0; i < this.hintTimers.length; i++) {
      clearTimeout(this.hintTimers[i]);
    }
    this.hintTimers = [];
  }

  private hideHintNow(): void {
    this.clearHintTimers();
    this.hintOpacity = 0;
  }

  private maybeShowHint(): void {
    if (this.hintStarted || !this.active || !this.showFirstHint) {
      return;
    }
    this.hintStarted = true;
    this.hintTimers.push(setTimeout(() => {
      if (!this.active) {
        return;
      }
      this.hintMarked = true;
      this.onHintShown();
      if (this.fanOpen) {
        return;
      }
      this.getUIContext().animateTo({ duration: 350, curve: Curve.EaseOut }, () => {
        this.hintOpacity = 1;
      });
    }, 350));
    this.hintTimers.push(setTimeout(() => {
      if (this.hintOpacity <= 0.01) {
        return;
      }
      this.getUIContext().animateTo({ duration: 500, curve: Curve.EaseInOut }, () => {
        this.hintOpacity = 0;
      });
    }, 3700));
  }

  // -------------------------------------------------------------------------
  // 标签外观辅助
  // -------------------------------------------------------------------------

  private fanLetter(tab: TabItem): string {
    if (tab.isHome) {
      return 'L';
    }
    return firstLetter(tab.title, tab.domain.length > 0 ? tab.domain : tab.url);
  }

  private fanLetterColor(tab: TabItem): string {
    if (tab.isHome) {
      return this.tokens.accentText;
    }
    if (tab.tintDeep.length > 0) {
      return forDark(tab.tintDeep, this.tokens.dark);
    }
    return forDark(fallbackTint(tab.domain).deep, this.tokens.dark);
  }

  private fanLabel(tab: TabItem): string {
    if (tab.isHome) {
      return '主页';
    }
    let s = tab.title.trim();
    if (s.length === 0) {
      s = tab.domain.length > 0 ? tab.domain : '网页';
    }
    if (s.length > 6) {
      return sliceChars(s, 6) + '…';
    }
    return s;
  }

  private isHot(tab: TabItem): boolean {
    return this.fanOpen && this.hotTabId === tab.id;
  }

  /** 标签名往屏幕边缘侧错开，避开弧线上更靠内的下一个标签球；左手侧镜像 */
  private labelShift(index: number): number {
    const n = this.otherTabs().length;
    let s = 6;
    if (index === 1 && n > 2) {
      s = 13;
    } else if (index === 2 && n > 3) {
      s = 26;
    }
    return this.sideRight ? s : -s;
  }

  private spotKey(spot: FanSpot, index: number): string {
    return spot.tab.id + '|' + index + '|' + spot.tab.title + '|' + spot.tab.domain + '|' + spot.tab.tintDeep
      + '|' + (this.sideRight ? 'r' : 'l') + '|' + this.tabs.length + '|' + (this.tokens.dark ? 'd' : 'l')
      + '|' + this.insetBottom + '|' + Math.round(this.rootW) + '|' + Math.round(this.rootH);
  }

  // -------------------------------------------------------------------------
  // 视图
  // -------------------------------------------------------------------------

  @Builder
  fanSpot(spot: FanSpot, index: number) {
    Column() {
      Stack() {
        Text(this.fanLetter(spot.tab))
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.fanLetterColor(spot.tab))
      }
      .width(FAN_ITEM_SIZE)
      .height(FAN_ITEM_SIZE)
      .borderRadius(FAN_ITEM_SIZE / 2)
      .backgroundEffect({
        radius: this.tokens.blur,
        saturation: this.tokens.saturation,
        brightness: this.tokens.brightness,
        color: this.tokens.glassStrong
      })
      .border({
        width: this.isHot(spot.tab) ? 2 : 1,
        color: this.isHot(spot.tab) ? this.tokens.accent : this.tokens.glassBorder
      })
      .shadow({
        radius: this.isHot(spot.tab) ? 26 : 16,
        color: this.isHot(spot.tab) ? this.tokens.accentLine : this.tokens.shadow,
        offsetX: 0,
        offsetY: 8
      })
      .scale({ x: this.isHot(spot.tab) ? 1.12 : 1, y: this.isHot(spot.tab) ? 1.12 : 1 })
      .animation({ duration: 140, curve: Curve.FastOutSlowIn })
      .accessibilityText('切换到 ' + this.fanLabel(spot.tab))
      .onClick(() => {
        this.pickTab(spot.tab.id);
      })

      Text(this.fanLabel(spot.tab))
        .height(20)
        .lineHeight(20)
        .padding({ left: 8, right: 8 })
        .textAlign(TextAlign.Center)
        .fontSize(this.isHot(spot.tab) ? 11 : 10.5)
        .fontWeight(this.isHot(spot.tab) ? FontWeight.Bold : FontWeight.Medium)
        .fontColor('#FFFFFF')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ maxWidth: 96 })
        .textShadow({ radius: 4, color: 'rgba(0,0,0,0.65)', offsetX: 0, offsetY: 1 })
        .backgroundColor(this.isHot(spot.tab) ? this.tokens.accent : Color.Transparent)
        .borderRadius(10)
        .margin({ top: 3 })
        .animation({ duration: 140, curve: Curve.FastOutSlowIn })
        .accessibilityText('切换到 ' + this.fanLabel(spot.tab))
        .onClick(() => {
          this.pickTab(spot.tab.id);
        })
    }
    .width(100)
    .alignItems(HorizontalAlign.Center)
    .position({ x: spot.x - 50 + this.labelShift(index), y: spot.y - 23 })
    .zIndex(this.isHot(spot.tab) ? 3 : 0)
    .transition(
      TransitionEffect.OPACITY
        .combine(TransitionEffect.scale({ x: 0.45, y: 0.45 }))
        .animation({ duration: 200, curve: Curve.FastOutSlowIn })
    )
  }

  @Builder
  allPill() {
    Row({ space: 5 }) {
      Circle()
        .width(5)
        .height(5)
        .fill(this.tokens.accentText)
      Text('全部 · ' + this.tabs.length)
        .fontSize(11.5)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.hotAll ? '#FFFFFF' : this.tokens.ink)
        .maxLines(1)
    }
    .width(FAN_ALL_W)
    .height(FAN_ALL_H)
    .justifyContent(FlexAlign.Center)
    .borderRadius(FAN_ALL_H / 2)
    .backgroundEffect({
      radius: this.tokens.blur,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .backgroundColor(this.hotAll ? this.tokens.accent : Color.Transparent)
    .border({ width: 1, color: this.hotAll ? this.tokens.accent : this.tokens.glassBorder })
    .shadow({
      radius: this.hotAll ? 24 : 16,
      color: this.hotAll ? this.tokens.accentLine : this.tokens.shadow,
      offsetX: 0,
      offsetY: 8
    })
    .scale({ x: this.hotAll ? 1.06 : 1, y: this.hotAll ? 1.06 : 1 })
    .animation({ duration: 140, curve: Curve.FastOutSlowIn })
    .position({ x: this.allX() - FAN_ALL_W / 2, y: this.allY() - FAN_ALL_H / 2 })
    .onClick(() => {
      this.pickAll();
    })
    .transition(
      TransitionEffect.OPACITY
        .combine(TransitionEffect.scale({ x: 0.6, y: 0.6 }))
        .animation({ duration: 200, curve: Curve.FastOutSlowIn })
    )
  }

  @Builder
  hintChip() {
    Row({ space: 7 }) {
      Circle()
        .width(5)
        .height(5)
        .fill('#8FA6FF')
      GlassIcon({ name: 'tabs', iconSize: 14, color: '#EEF3FC', weight: 1.8 })
      Text('按住这里 0.8 秒 · 切标签')
        .fontSize(11.5)
        .fontWeight(FontWeight.Medium)
        .fontColor('#EEF3FC')
        .maxLines(1)
    }
    .width(198)
    .height(34)
    .justifyContent(FlexAlign.Center)
    .borderRadius(17)
    .backgroundColor('rgba(22,32,52,0.84)')
    .border({ width: 1, color: 'rgba(255,255,255,0.16)' })
    .shadow({ radius: 18, color: 'rgba(0,0,0,0.32)', offsetX: 0, offsetY: 8 })
    .opacity(this.hintOpacity)
    .position({ x: this.sideRight ? this.rootW - 20 - 198 : 20, y: this.hubY() - 50 })
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  pressVisuals() {
    // 进度环：圆心在屏幕边缘的热区中心，一半在屏幕外
    Progress({ value: this.holdProgress, total: 100, type: ProgressType.Ring })
      .width(72)
      .height(72)
      .color(this.tokens.accent)
      .backgroundColor(this.tokens.dark ? 'rgba(255,255,255,0.18)' : 'rgba(13,22,38,0.12)')
      .style({ strokeWidth: 3.2 })
      .position({ x: this.hubX() - 36, y: this.hubY() - 36 })
      .opacity(this.pressing ? 1 : 0)
      .animation({ duration: 130, curve: Curve.EaseOut })
      .hitTestBehavior(HitTestMode.None)

    // 按下才淡入的半圆玻璃轮廓
    Stack()
      .width(24)
      .height(48)
      .borderRadius({
        topLeft: this.sideRight ? 24 : 0,
        bottomLeft: this.sideRight ? 24 : 0,
        topRight: this.sideRight ? 0 : 24,
        bottomRight: this.sideRight ? 0 : 24
      })
      .backgroundColor(this.tokens.dark ? 'rgba(255,255,255,0.12)' : 'rgba(255,255,255,0.36)')
      .border({ width: 1, color: this.tokens.dark ? 'rgba(255,255,255,0.24)' : 'rgba(255,255,255,0.72)' })
      .shadow({ radius: 16, color: this.tokens.shadow, offsetX: 0, offsetY: 6 })
      .position({ x: this.sideRight ? this.rootW - 24 : 0, y: this.hubY() - 24 })
      .opacity(this.pressing ? 1 : 0)
      .animation({ duration: 130, curve: Curve.EaseOut })
      .hitTestBehavior(HitTestMode.None)

    Row() {
      Text('按住中 · 走满 0.8 秒展开')
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor('#F0F5FD')
        .maxLines(1)
    }
    .width(196)
    .height(30)
    .justifyContent(FlexAlign.Center)
    .borderRadius(10)
    .backgroundColor('rgba(22,32,52,0.84)')
    .border({ width: 1, color: 'rgba(255,255,255,0.16)' })
    .shadow({ radius: 16, color: 'rgba(0,0,0,0.30)', offsetX: 0, offsetY: 8 })
    .position({
      x: this.sideRight ? this.rootW - 48 - 196 : 48,
      y: this.hubY() - 86
    })
    .opacity(this.pressing ? 1 : 0)
    .animation({ duration: 130, curve: Curve.EaseOut })
    .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.active) {
        if (this.fanOpen) {
          // 遮罩：点空白收起
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(this.tokens.dark ? 'rgba(2,6,15,0.52)' : 'rgba(8,15,30,0.28)')
            .onClick(() => {
              this.closeFan();
            })
            .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.EaseOut }))

          ForEach(this.fanSpots(), (spot: FanSpot, index: number) => {
            this.fanSpot(spot, index)
          }, (spot: FanSpot, index: number) => this.spotKey(spot, index))

          this.allPill()
        }

        this.pressVisuals()

        if (this.hintOpacity > 0.01 && !this.fanOpen && !this.pressing) {
          this.hintChip()
        }

        // 透明热区：平时不可见，按住 0.8 秒生效
        Row()
          .width(FAN_HOT_W)
          .height(FAN_HOT_H)
          .position({
            x: this.sideRight ? this.rootW - FAN_HOT_W : 0,
            y: this.rootH - this.insetBottom - FAN_HOT_TOP_EXTRA
          })
          .backgroundColor(Color.Transparent)
          .onTouch((event: TouchEvent) => {
            this.handleTouch(event);
          })
          .zIndex(5)
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
    .onAreaChange((_oldArea: Area, newArea: Area) => {
      const w = Number(newArea.width);
      const h = Number(newArea.height);
      if (w > 0) {
        this.rootW = w;
      }
      if (h > 0) {
        this.rootH = h;
      }
    })
  }
}
