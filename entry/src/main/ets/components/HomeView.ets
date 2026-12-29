import { Tokens } from '../model/Tokens';
import { GlassIcon } from './Icons';

/**
 * Lito · 静默首页
 * ------------------------------------------------------------
 * 屏幕上只留 LITO 字标 + 一个毛玻璃搜索框，没有任何提示文字或常驻入口。
 * 其余入口全部靠空白处的手势唤起：
 *   下滑空白   → 呼出搜索面板（空输入时只有输入框）
 *   上滑空白   → 常去快捷方式面板（只放快捷网站图标）
 *   长按空白   → 「更多」功能面板（历史记录 / 标签页 / 常去管理 / 外观与设置）
 *   双击空白   → 标签页总览
 *   左右滑空白 → 切换上一个 / 下一个标签页
 *
 * 手势直接绑定在 HomeView 的根 Stack 上（内联写法，和官方示例一致），
 * 整块首页都是手势响应区；搜索框是子组件，单击仍由它自己的 onClick 处理。
 */
@Component
export struct HomeView {
  @Prop tokens: Tokens;
  /** 顶部搜索面板弹出时隐藏整个首页内容（字标 + 搜索框），只留壁纸与顶部输入框 */
  @Prop hideContent: boolean = false;
  onOpenSearch: () => void = () => {};
  onOpenTabs: () => void = () => {};
  onOpenMore: () => void = () => {};
  onOpenQuick: () => void = () => {};
  onSwitchTab: (direction: number) => void = (direction: number) => {};

  private panFired: boolean = false;

  @Builder
  searchCapsule() {
    Row() {
      GlassIcon({ name: 'search', iconSize: 20, color: this.tokens.ink2, weight: 1.9 })
      Text('搜索或输入网址')
        .fontSize(15)
        .fontColor(this.tokens.ink3)
        .layoutWeight(1)
        .margin({ left: 10 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row() {
        GlassIcon({ name: 'arrowup', iconSize: 17, color: this.tokens.onAccent, weight: 2 })
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .backgroundColor(this.tokens.accent)
      .justifyContent(FlexAlign.Center)
      .shadow({ radius: 12, color: this.tokens.accentLine, offsetX: 0, offsetY: 5 })
    }
    .width('100%')
    .height(58)
    .padding({ left: 17, right: 11 })
    .borderRadius(29)
    .backgroundEffect({
      radius: this.tokens.blur > 0 ? this.tokens.blur + 2 : 0,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glass
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 26, color: this.tokens.shadow, offsetX: 0, offsetY: 10 })
    .accessibilityGroup(true)
    .accessibilityText('搜索或输入网址')
    .onClick(() => {
      this.onOpenSearch();
    })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // LITO / browser 字标 + 可变强调色光点 + 搜索框，占屏幕中上部一小块；
      // 手势绑在根 Stack 上，整块首页都能接。顶部搜索面板打开时整块内容隐藏。
      if (!this.hideContent) {
        Column() {
          Stack({ alignContent: Alignment.TopStart }) {
            Image(this.tokens.dark ? $r('app.media.wordmark_dark') : $r('app.media.wordmark_light'))
              .width(133)
              .height(57)
              .objectFit(ImageFit.Contain)
              .hitTestBehavior(HitTestMode.None)
              .accessibilityLevel('no')
            Circle()
              .width(6)
              .height(6)
              .fill(this.tokens.accentText)
              .position({ x: 25.125, y: 49.375 })
              .hitTestBehavior(HitTestMode.None)
          }
          .width(133)
          .height(57)
          .margin({ bottom: 22 })

          this.searchCapsule()
        }
        .width('100%')
        .padding({ left: 26, right: 26 })
        .alignItems(HorizontalAlign.Center)
        .position({ left: 0, top: 180 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
    .gesture(
      GestureGroup(
        GestureMode.Exclusive,
        TapGesture({ count: 2, fingers: 1 })
          .onAction(() => {
            this.onOpenTabs();
          }),
        LongPressGesture({ repeat: false, duration: 450, fingers: 1 })
          .onAction(() => {
            this.onOpenMore();
          }),
        // 下滑空白 → 搜索（空输入时面板只有输入框）
        PanGesture({ fingers: 1, direction: PanDirection.Down, distance: 40 })
          .onActionUpdate((event: GestureEvent) => {
            if (!this.panFired && event.offsetY > 52) {
              this.panFired = true;
              this.onOpenSearch();
            }
          })
          .onActionEnd(() => {
            this.panFired = false;
          })
          .onActionCancel(() => {
            this.panFired = false;
          }),
        // 上滑空白 → 常去快捷网站
        PanGesture({ fingers: 1, direction: PanDirection.Up, distance: 40 })
          .onActionUpdate((event: GestureEvent) => {
            if (!this.panFired && event.offsetY < -52) {
              this.panFired = true;
              this.onOpenQuick();
            }
          })
          .onActionEnd(() => {
            this.panFired = false;
          })
          .onActionCancel(() => {
            this.panFired = false;
          }),
        PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 40 })
          .onActionUpdate((event: GestureEvent) => {
            if (this.panFired) {
              return;
            }
            if (event.offsetX <= -56) {
              this.panFired = true;
              this.onSwitchTab(1);
            } else if (event.offsetX >= 56) {
              this.panFired = true;
              this.onSwitchTab(-1);
            }
          })
          .onActionEnd(() => {
            this.panFired = false;
          })
          .onActionCancel(() => {
            this.panFired = false;
          })
      )
    )
  }
}
