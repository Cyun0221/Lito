import { Tokens, darken, forDark, lighten, rgba } from '../model/Tokens';
import { MAX_TABS, TabItem, firstLetter } from '../model/Models';
import { GlassIcon } from './Icons';

/**
 * 标签页总览
 * 整屏毛玻璃盖在网页上方，双列卡片 + 新建标签页卡片。
 */
@Component
export struct TabsOverlay {
  @Prop tokens: Tokens;
  @Prop tabs: TabItem[];
  @Prop activeId: number;
  @Prop insetTop: number;
  @Prop insetBottom: number;
  onSwitch: (id: number) => void = (id: number) => {
  };
  onCloseTab: (id: number) => void = (id: number) => {
  };
  onNewTab: () => void = () => {
  };
  onDone: () => void = () => {
  };

  @Styles normalStyle() {
    .opacity(1)
  }

  @Styles pressedStyle() {
    .opacity(0.6)
  }

  private cardTop(tab: TabItem): string {
    if (tab.isHome) {
      return this.tokens.dark ? lighten(this.tokens.wTop, 0.12) : lighten(this.tokens.wTop, 0.1);
    }
    const t = tab.tintPastel.length > 0 ? tab.tintPastel : '#DAE3FF';
    return this.tokens.dark ? darken(t, 0.74) : t;
  }

  private cardBottom(tab: TabItem): string {
    if (tab.isHome) {
      return this.tokens.dark ? this.tokens.wBottom : lighten(this.tokens.wBottom, 0.2);
    }
    const t = tab.tintPastel.length > 0 ? tab.tintPastel : '#DAE3FF';
    return this.tokens.dark ? darken(t, 0.88) : lighten(t, 0.55);
  }

  private letterOf(tab: TabItem): string {
    if (tab.isHome) {
      return 'L';
    }
    return firstLetter(tab.title, tab.domain.length > 0 ? tab.domain : tab.url);
  }

  private letterColor(tab: TabItem): string {
    if (tab.isHome) {
      return this.tokens.accentText;
    }
    if (tab.tintDeep.length > 0) {
      return forDark(tab.tintDeep, this.tokens.dark);
    }
    return forDark('#3D5BF0', this.tokens.dark);
  }

  private titleOf(tab: TabItem): string {
    if (tab.isHome) {
      return '主页';
    }
    if (tab.title.length > 0) {
      return tab.title;
    }
    return tab.domain.length > 0 ? tab.domain : '新标签页';
  }

  private domainOf(tab: TabItem): string {
    if (tab.isHome) {
      return 'Lito';
    }
    return tab.domain.length > 0 ? tab.domain : '加载中…';
  }

  private cardKey(tab: TabItem): string {
    return tab.id + '|' + (tab.id === this.activeId ? '1' : '0') + '|' + tab.title + '|' + tab.domain + '|'
      + tab.tintDeep + '|' + tab.tintPastel + '|' + (tab.isHome ? 'h' : 'w');
  }

  @Builder
  tabCard(tab: TabItem) {
    Stack({ alignContent: Alignment.TopEnd }) {
      // 卡片内容（整块可点，切到该标签页）
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width('100%')
          .height('100%')
          .borderRadius(26)
          .linearGradient({
            angle: 155,
            colors: [[this.cardTop(tab), 0.0], [this.cardBottom(tab), 1.0]]
          })

        Column()
          .width('100%')
          .height('100%')
          .borderRadius(26)
          .radialGradient({
            center: ['96%', '0%'],
            radius: 240,
            colors: [[rgba('#FFFFFF', this.tokens.dark ? 0.08 : 0.5), 0.0], [rgba('#FFFFFF', 0), 1.0]]
          })

        Column() {
          Stack() {
            Text(this.letterOf(tab))
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.letterColor(tab))
          }
          .width(40)
          .height(40)
          .borderRadius(14)
          .backgroundColor(this.tokens.dark ? rgba('#FFFFFF', 0.10) : rgba('#FFFFFF', 0.56))
          .border({ width: 1, color: this.tokens.glassBorderSoft })

          Blank()

          Text(this.titleOf(tab))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          Text(this.domainOf(tab))
            .fontSize(12)
            .fontColor(this.tokens.ink2)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 3 })
        }
        .width('100%')
        .height('100%')
        .padding(14)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .accessibilityText('切换到 ' + this.titleOf(tab))
      .onClick(() => {
        this.onSwitch(tab.id);
      })

      // 关闭按钮（与内容平级，避免点关闭时误切换）
      Row() {
        Row() {
          GlassIcon({ name: 'close', iconSize: 12, color: this.tokens.ink2, weight: 2.2 })
        }
        .width(32)
        .height(32)
        .borderRadius(16)
        .backgroundColor(this.tokens.dark ? rgba('#FFFFFF', 0.10) : rgba('#FFFFFF', 0.58))
        .border({ width: 1, color: this.tokens.glassBorderSoft })
        .justifyContent(FlexAlign.Center)
      }
      .width(44)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .margin({ top: 4, right: 4 })
      .accessibilityText('关闭标签页：' + this.titleOf(tab))
      .onClick(() => {
        this.onCloseTab(tab.id);
      })
      .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
    }
    .width('100%')
    .height(158)
    .borderRadius(26)
    .border({
      width: tab.id === this.activeId ? 1.5 : 1,
      color: tab.id === this.activeId ? this.tokens.accent : this.tokens.glassBorderSoft
    })
    .shadow({
      radius: tab.id === this.activeId ? 24 : 14,
      color: tab.id === this.activeId ? this.tokens.accentLine : this.tokens.shadowSoft,
      offsetX: 0,
      offsetY: 8
    })
  }

  @Builder
  newTabCard() {
    Column({ space: 10 }) {
      Stack() {
        GlassIcon({ name: 'plus', iconSize: 22, color: this.tokens.accentText, weight: 2 })
      }
      .width(46)
      .height(46)
      .borderRadius(23)
      .backgroundColor(this.tokens.accentSoft)
      .border({ width: 1, color: this.tokens.accentLine })

      Text('新建标签页')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.tokens.ink)
    }
    .width('100%')
    .height(158)
    .justifyContent(FlexAlign.Center)
    .borderRadius(26)
    .backgroundColor(this.tokens.glass)
    .border({ width: 1, color: this.tokens.glassBorderSoft })
    .shadow({ radius: 14, color: this.tokens.shadowSoft, offsetX: 0, offsetY: 8 })
    .accessibilityText('新建标签页')
    .onClick(() => {
      this.onNewTab();
    })
    .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
  }

  build() {
    Stack() {
      // 整屏毛玻璃：把身后的网页糊成柔和的底
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.tokens.tabsScrim)
        .backgroundEffect({
          radius: 34,
          saturation: 1.2,
          brightness: this.tokens.brightness,
          color: this.tokens.tabsScrim
        })

      Column() {
        // 标题栏
        Row() {
          Column({ space: 3 }) {
            Text('标签页')
              .fontSize(26)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.ink)
            Text('共 ' + this.tabs.length + ' 个，最多同时打开 ' + MAX_TABS + ' 个')
              .fontSize(13)
              .fontColor(this.tokens.ink2)
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Row() {
            Text('完成')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.tokens.ink)
          }
          .height(38)
          .padding({ left: 18, right: 18 })
          .borderRadius(19)
          .backgroundEffect({
            radius: this.tokens.blur,
            saturation: this.tokens.saturation,
            brightness: this.tokens.brightness,
            color: this.tokens.glass
          })
          .border({ width: 1, color: this.tokens.glassBorder })
          .shadow({ radius: 14, color: this.tokens.shadowSoft, offsetX: 0, offsetY: 6 })
          .onClick(() => {
            this.onDone();
          })
          .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
        }
        .width('100%')
        .padding({ left: 20, right: 16, top: this.insetTop + 18 })

        // 卡片网格
        Grid() {
          GridItem() {
            this.newTabCard()
          }

          ForEach(this.tabs, (tab: TabItem) => {
            GridItem() {
              this.tabCard(tab)
            }
          }, (tab: TabItem) => this.cardKey(tab))
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 20, bottom: this.insetBottom + 16 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .cachedCount(2)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}
