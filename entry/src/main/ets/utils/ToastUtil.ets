import { promptAction } from '@kit.ArkUI';

/** 全局 Toast 工具 */
export class ToastUtil {
  /** 显示 Toast */
  static show(message: string, durationMillis: number = 2000): void {
    promptAction.showToast({
      message: message,
      duration: durationMillis
    })
  }

  /** 显示成功 Toast */
  static success(message: string): void {
    ToastUtil.show(message)
  }

  /** 显示失败 Toast */
  static failure(message: string): void {
    ToastUtil.show(message)
  }
}
