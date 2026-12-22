import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { logError } from '../model/Logger';

/**
 * Lito · 入口 Ability
 * 负责：全屏窗口 + 状态栏/导航条透明 + 系统深浅色同步到 AppStorage；
 * 系统栏图标颜色由 Index 按 App 实际主题统一设置，避免多处写入互相覆盖。
 */
export default class EntryAbility extends UIAbility {
  private win: window.Window | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (e) {
      logError('setColorMode failed', e as BusinessError);
    }
    AppStorage.setOrCreate('systemDark', false);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    try {
      windowStage.loadContent('pages/Index').catch((err: BusinessError) => {
        logError('loadContent rejected', err);
      });
    } catch (e) {
      logError('loadContent threw', e as BusinessError);
    }
    try {
      this.win = windowStage.getMainWindowSync();
    } catch (e) {
      logError('getMainWindowSync failed', e as BusinessError);
      this.win = null;
    }
    this.applyBars();
  }

  onConfigurationUpdate(config: Configuration): void {
    try {
      AppStorage.setOrCreate('systemDark', config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (e) {
      logError('onConfigurationUpdate failed', e as BusinessError);
    }
  }

  /** 初始化沉浸式窗口与系统栏透明；系统栏内容颜色交给 Index 按实际主题设置 */
  private applyBars(): void {
    const win = this.win;
    if (!win) {
      return;
    }
    let dark = false;
    try {
      dark = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } catch (e) {
      dark = false;
    }
    AppStorage.setOrCreate('systemDark', dark);

    // 全屏沉浸：内容延伸到状态栏与底部手势条后方；状态栏、导航条保持显示但背景透明
    win.setWindowLayoutFullScreen(true).catch((_e: BusinessError) => {
      logError('setWindowLayoutFullScreen failed', _e);
    });
    try {
      win.setWindowSystemBarEnable(['status', 'navigation']).catch((_e: BusinessError) => {
        logError('setWindowSystemBarEnable failed', _e);
      });
    } catch (e) {
      logError('setWindowSystemBarEnable threw', e as BusinessError);
    }
  }
}
