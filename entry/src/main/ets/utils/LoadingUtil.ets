export class LoadingUtil {
  /** 显示全局加载遮罩 */
  static show(timeoutMillis: number = 8000, message: string = '处理中...'): void {
    AppStorage.setOrCreate('creekLoadingMessage', message)
    AppStorage.setOrCreate('creekShowLoading', true)
    if (timeoutMillis > 0) {
      setTimeout((): void => {
        LoadingUtil.hide()
      }, timeoutMillis)
    }
  }

  /** 隐藏全局加载遮罩 */
  static hide(): void {
    AppStorage.setOrCreate('creekShowLoading', false)
  }
}
