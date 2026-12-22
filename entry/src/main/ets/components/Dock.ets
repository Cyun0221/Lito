import { Tokens } from '../model/Tokens';
import { GlassIcon } from './Icons';

/**
 * 浏览网页时的底部悬浮玻璃栏
 * 后退 / 前进 / 地址胶囊 / 标签页数量 / 菜单。
 * 只占自身 58vp 的高度并用 position 贴底，不覆盖整屏，不会挡住网页滑动。
 * （首页没有底栏，功能靠空白处手势唤起，见 HomeView.ets）
 */
@Component
export struct BrowserDock {
  @Prop tokens: Tokens;
  @Prop canBack: boolean;
  @Prop canForward: boolean;
  @Prop domain: string;
  @Prop secure: boolean;
  @Prop loading: boolean;
  @Prop progress: number;
  @Prop tabCount: number;
  @Prop insetBottom: number;
  /** 地址胶囊 / 标签数徽标描边颜色：开启“融合网页色彩”时带当前网站主色 */
  @Prop tintLine: string;
  onBack: () => void = () => {};
  onForward: () => void = () => {};
  onAddress: () => void = () => {};
  onTabs: () => void = () => {};
  onMenu: () => void = () => {};

  @Styles normalStyle() {
    .opacity(1)
  }

  @Styles pressedStyle() {
    .opacity(0.5)
  }

  @Builder
  pageDock() {
    Row() {
      // 后退
      Row() {
        GlassIcon({ name: 'back', iconSize: 22, color: this.tokens.ink, weight: 1.9, dim: this.canBack ? 1 : 0.26 })
      }
      .width(40)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .accessibilityText('后退')
      .onClick(() => {
        if (this.canBack) {
          this.onBack();
        }
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })

      // 前进
      Row() {
        GlassIcon({ name: 'forward', iconSize: 22, color: this.tokens.ink, weight: 1.9, dim: this.canForward ? 1 : 0.26 })
      }
      .width(40)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .accessibilityText('前进')
      .onClick(() => {
        if (this.canForward) {
          this.onForward();
        }
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })

      // 地址胶囊
      Row() {
        if (this.loading) {
          Progress({ value: this.progress, total: 100, type: ProgressType.Ring })
            .width(15)
            .height(15)
            .color(this.tokens.accent)
            .style({ strokeWidth: 2 })
        } else {
          GlassIcon({
            name: this.secure ? 'lock' : 'globe',
            iconSize: this.secure ? 13 : 15,
            color: this.tokens.ink2,
            weight: 1.9
          })
        }

        Text(this.domain.length > 0 ? this.domain : '搜索或输入网址')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.tokens.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 7 })
      }
      .layoutWeight(1)
      .height(40)
      .padding({ left: 12, right: 12 })
      .borderRadius(20)
      .backgroundColor(this.tokens.glassSoft)
      .border({ width: 1, color: this.tintLine })
      .accessibilityText('地址栏，当前 ' + (this.domain.length > 0 ? this.domain : '空白页'))
      .onClick(() => {
        this.onAddress();
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })

      // 标签页数量
      Row() {
        Stack() {
          Text(this.tabCount > 99 ? '99+' : '' + this.tabCount)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
        }
        .constraintSize({ minWidth: 30 })
        .height(30)
        .padding({ left: 7, right: 7 })
        .borderRadius(11)
        .backgroundColor(this.tokens.glassSoft)
        .border({ width: 1, color: this.tintLine })
      }
      .width(42)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .margin({ left: 2 })
      .accessibilityText('标签页，共 ' + this.tabCount + ' 个')
      .onClick(() => {
        this.onTabs();
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })

      // 菜单
      Row() {
        GlassIcon({ name: 'dots', iconSize: 22, color: this.tokens.ink })
      }
      .width(40)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .accessibilityText('菜单')
      .onClick(() => {
        this.onMenu();
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
    }
    .height(58)
    .padding({ left: 5, right: 5 })
    .borderRadius(this.tokens.dockRadius)
    .backgroundEffect({
      radius: this.tokens.blur,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glass
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 32, color: this.tokens.shadow, offsetX: 0, offsetY: 12 })
  }

  build() {
    Row() {
      this.pageDock()
    }
    .width('100%')
    .height(58)
    .padding({ left: 12, right: 12 })
    .position({ left: 0, bottom: this.insetBottom + 10 })
  }
}
