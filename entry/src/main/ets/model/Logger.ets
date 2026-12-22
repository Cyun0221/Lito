import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN: number = 0x0000;
const TAG: string = 'Lito';

function errorDetail(err: BusinessError | null): string {
  if (!err) {
    return '';
  }
  try {
    const code = err.code;
    const message = err.message;
    if (code !== undefined && message) {
      return 'code=' + code + ' message=' + message;
    }
    if (message) {
      return message;
    }
    return '' + code;
  } catch (e) {
    return '';
  }
}

/** 记录非预期异常；context 使用固定文案，不传入 URL/标题/历史等隐私信息 */
export function logError(context: string, err: BusinessError | null = null): void {
  try {
    hilog.error(DOMAIN, TAG, '%{public}s: %{public}s', context, errorDetail(err));
  } catch (e) {
    // 日志失败不影响业务
  }
}

export function logWarn(context: string): void {
  try {
    hilog.warn(DOMAIN, TAG, '%{public}s', context);
  } catch (e) {
    // ignore
  }
}
