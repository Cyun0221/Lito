import { Tokens } from '../model/Tokens';

/**
 * 主页背景：一层线性底色 + 四团柔光。
 * 每个壁纸的配色都在 model/Tokens.ets 的 WALLPAPER_DEFS 里。
 */
@Component
export struct WallpaperBackdrop {
  @Prop tokens: Tokens;

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 165,
          colors: [[this.tokens.wTop, 0.0], [this.tokens.wMid, 0.5], [this.tokens.wBottom, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['2%', '0%'],
          radius: 640,
          colors: [[this.tokens.wG1, 0.0], [this.tokens.wG1z, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['100%', '8%'],
          radius: 520,
          colors: [[this.tokens.wG2, 0.0], [this.tokens.wG2z, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['88%', '82%'],
          radius: 560,
          colors: [[this.tokens.wG3, 0.0], [this.tokens.wG3z, 1.0]]
        })
      Column()
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['0%', '96%'],
          radius: 500,
          colors: [[this.tokens.wG4, 0.0], [this.tokens.wG4z, 1.0]]
        })
    }
    .width('100%')
    .height('100%')
  }
}
