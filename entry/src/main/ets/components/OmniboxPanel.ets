import { ENGINE_NAMES, Tokens, forDark } from '../model/Tokens';
import {
  HistoryItem,
  buildSearchUrl,
  fallbackTint,
  firstLetter,
  formatHistoryTime,
  getDomain,
  looksLikeUrl,
  normalizeUrl,
  prettyUrl,
  resolveInput
} from '../model/Models';
import { GlassIcon } from './Icons';

/**
 * 地址 / 搜索面板
 * 从主页搜索胶囊、空白处下滑或底部地址胶囊唤出，固定在屏幕上方，不受键盘弹出影响。
 * 输入为空时只显示输入框 + 取消一行，下面不显示任何内容；开始打字才展开建议。
 */
@Component
export struct OmniboxPanel {
  @Prop tokens: Tokens;
  @Prop initialText: string;
  @Prop history: HistoryItem[];
  @Prop engineIdx: number;
  @Prop insetTop: number;
  onSubmit: (url: string) => void = (url: string) => {
  };
  onClose: () => void = () => {
  };
  @State text: string = '';
  @State matchedItems: HistoryItem[] = [];

  @Styles normalStyle() {
    .opacity(1)
  }

  @Styles pressedStyle() {
    .opacity(0.55)
  }

  aboutToAppear(): void {
    this.text = this.initialText;
    this.refreshMatches();
    this.focusInput();
  }

  private focusInput(): void {
    setTimeout(() => {
      try {
        this.getUIContext().getFocusController().requestFocus('omnibox-input');
      } catch (e) {
        // 键盘没弹出来也不影响输入
      }
    }, 120);
  }

  private trimmed(): string {
    return this.text.trim();
  }

  private isUrlLike(): boolean {
    return looksLikeUrl(this.trimmed());
  }

  private refreshMatches(): void {
    const q = this.trimmed().toLowerCase();
    const limit = 3;
    const out: HistoryItem[] = [];
    if (q.length > 0) {
      for (let i = 0; i < this.history.length && out.length < limit; i++) {
        const h = this.history[i];
        if (h.title.toLowerCase().indexOf(q) >= 0 || h.url.toLowerCase().indexOf(q) >= 0) {
          out.push(h);
        }
      }
    }
    this.matchedItems = out;
  }

  private submitText(): void {
    const s = this.trimmed();
    if (s.length === 0) {
      return;
    }
    this.onSubmit(resolveInput(s, this.engineIdx));
  }

  private submitSearch(): void {
    const s = this.trimmed();
    if (s.length === 0) {
      return;
    }
    this.onSubmit(buildSearchUrl(this.engineIdx, s));
  }

  private submitUrl(): void {
    const s = this.trimmed();
    if (s.length === 0) {
      return;
    }
    const u = normalizeUrl(s);
    if (u.length > 0) {
      this.onSubmit(u);
    }
  }

  private itemLetter(item: HistoryItem): string {
    return firstLetter(item.title, getDomain(item.url));
  }

  private itemColor(item: HistoryItem): string {
    const d = getDomain(item.url);
    if (item.tintDeep.length > 0) {
      return forDark(item.tintDeep, this.tokens.dark);
    }
    return forDark(fallbackTint(d).deep, this.tokens.dark);
  }

  private itemTitle(item: HistoryItem): string {
    if (item.title.length > 0) {
      return item.title;
    }
    const d = getDomain(item.url);
    return d.length > 0 ? d : item.url;
  }

  private itemDomain(item: HistoryItem): string {
    const d = getDomain(item.url);
    return d.length > 0 ? d : item.url;
  }

  private engineLabel(): string {
    const idx = this.engineIdx >= 0 && this.engineIdx < ENGINE_NAMES.length ? this.engineIdx : 0;
    return ENGINE_NAMES[idx];
  }

  @Builder
  searchAction() {
    Row({ space: 12 }) {
      Stack() {
        GlassIcon({ name: 'search', iconSize: 18, color: this.tokens.accentText, weight: 1.9 })
      }
      .width(38)
      .height(38)
      .borderRadius(13)
      .backgroundColor(this.tokens.accentSoft)

      Column({ space: 2 }) {
        Text('搜索 「' + this.trimmed() + '」')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.tokens.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('使用 ' + this.engineLabel() + ' 搜索')
          .fontSize(12)
          .fontColor(this.tokens.ink3)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      GlassIcon({ name: 'arrowup', iconSize: 17, color: this.tokens.ink3, weight: 1.9 })
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 14 })
    .borderRadius(18)
    .onClick(() => {
      this.submitSearch();
    })
    .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
  }

  @Builder
  visitAction() {
    Row({ space: 12 }) {
      Stack() {
        GlassIcon({ name: 'globe', iconSize: 18, color: this.tokens.ink2, weight: 1.8 })
      }
      .width(38)
      .height(38)
      .borderRadius(13)
      .backgroundColor(this.tokens.glassSoft)

      Column({ space: 2 }) {
        Text('访问 ' + prettyUrl(normalizeUrl(this.trimmed())))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.tokens.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('直接打开网页')
          .fontSize(12)
          .fontColor(this.tokens.ink3)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      GlassIcon({ name: 'chevron', iconSize: 15, color: this.tokens.ink3, weight: 1.8, dim: 0.7 })
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 14 })
    .borderRadius(18)
    .onClick(() => {
      this.submitUrl();
    })
    .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
  }

  @Builder
  panelBody() {
    Column() {
      // 输入行
      Row({ space: 4 }) {
        GlassIcon({ name: this.isUrlLike() ? 'globe' : 'search', iconSize: 19, color: this.tokens.ink2, weight: 1.9 })
        TextInput({ text: this.text, placeholder: '搜索或输入网址' })
          .key('omnibox-input')
          .layoutWeight(1)
          .height(48)
          .fontSize(16)
          .fontColor(this.tokens.ink)
          .placeholderColor(this.tokens.ink3)
          .placeholderFont({ size: 16, weight: FontWeight.Regular })
          .backgroundColor(Color.Transparent)
          .padding({ left: 6, right: 6 })
          .caretColor(this.tokens.accent)
          .enterKeyType(EnterKeyType.Go)
          .maxLength(2048)
          .onChange((value: string) => {
            this.text = value;
            this.refreshMatches();
          })
          .onSubmit(() => {
            this.submitText();
          })

        if (this.text.length > 0) {
          Row() {
            GlassIcon({ name: 'close', iconSize: 12, color: this.tokens.ink2, weight: 2.2 })
          }
          .width(28)
          .height(28)
          .borderRadius(14)
          .backgroundColor(this.tokens.glassSoft)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.text = '';
            this.refreshMatches();
            this.focusInput();
          })
          .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
        }

        Text('取消')
          .fontSize(15)
          .fontColor(this.tokens.ink2)
          .height(40)
          .padding({ left: 8, right: 8 })
          .onClick(() => {
            this.onClose();
          })
          .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
      }
      .width('100%')
      .height(62)
      .padding({ left: 15, right: 8 })

      if (this.trimmed().length > 0) {
        Divider().color(this.tokens.divider).strokeWidth(1).margin({ left: 16, right: 16 })

        Column() {
          this.searchAction()
          if (this.isUrlLike()) {
            this.visitAction()
          }
        }
        .width('100%')
        .padding({ left: 6, right: 6, bottom: 6 })

        if (this.matchedItems.length > 0) {
          Text('历史记录')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tokens.ink3)
            .width('100%')
            .padding({ left: 18, top: 4, bottom: 4 })

          Column() {
            ForEach(this.matchedItems, (item: HistoryItem) => {
              Row({ space: 12 }) {
                Stack() {
                  Text(this.itemLetter(item))
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.itemColor(item))
                }
                .width(36)
                .height(36)
                .borderRadius(12)
                .backgroundColor(this.tokens.glassSoft)
                .border({ width: 1, color: this.tokens.glassBorderSoft })

                Column({ space: 2 }) {
                  Text(this.itemTitle(item))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.tokens.ink)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(this.itemDomain(item))
                    .fontSize(12)
                    .fontColor(this.tokens.ink3)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text(formatHistoryTime(item.time, Date.now()))
                  .fontSize(12)
                  .fontColor(this.tokens.ink3)
              }
              .width('100%')
              .height(52)
              .padding({ left: 12, right: 14 })
              .borderRadius(16)
              .onClick(() => {
                this.onSubmit(item.url);
              })
              .stateStyles({ normal: this.normalStyle, pressed: this.pressedStyle })
            }, (item: HistoryItem, index: number) => item.url + item.time + index)
          }
          .width('100%')
          .padding({ left: 6, right: 6, bottom: 8 })
        }
      }
    }
    .width('100%')
    .borderRadius(28)
    .backgroundEffect({
      radius: this.tokens.blur + 8,
      saturation: this.tokens.saturation,
      brightness: this.tokens.brightness,
      color: this.tokens.glassStrong
    })
    .border({ width: 1, color: this.tokens.glassBorder })
    .shadow({ radius: 38, color: this.tokens.shadow, offsetX: 0, offsetY: 14 })
  }

  build() {
    Column() {
      this.panelBody()
    }
    .width('100%')
  }
}
