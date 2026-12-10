import common from '@ohos.app.ability.common';
import window from '@ohos.window';
import { ColorUtils } from '../utils/ColorUtils';

/** 全局 Loading 遮罩组件 */
@Component
export struct CreekLoadingOverlay {
  @Link @Watch('onVisibleChanged') visible: boolean
  @Link message: string

  /** loading 显示时同步把状态栏改成深色，隐藏时恢复 */
  private updateStatusBar(active: boolean): void {
    try {
      const context = getContext(this) as common.UIAbilityContext
      window.getLastWindow(context, (err, win): void => {
        if (err.code || win === undefined) {
          return
        }
        win.setWindowSystemBarProperties({
          statusBarColor: active ? ColorUtils.TRANSPARENT : ColorUtils.WHITE,
          statusBarContentColor: active ? ColorUtils.WHITE : ColorUtils.BLACK,
          navigationBarColor: active ? ColorUtils.TRANSPARENT : ColorUtils.WHITE,
          navigationBarContentColor: active ? ColorUtils.WHITE : ColorUtils.BLACK
        }, (): void => {})
      })
    } catch (error) {
      return
    }
  }

  aboutToAppear(): void {
    this.updateStatusBar(this.visible)
  }

  aboutToDisappear(): void {
    this.updateStatusBar(false)
  }

  onVisibleChanged(): void {
    this.updateStatusBar(this.visible)
  }

  build() {
    if (this.visible) {
      Column() {
        Column() {
          LoadingProgress()
            .width(56)
            .height(56)
            .color(ColorUtils.WHITE)
          Text(this.message)
            .fontSize(14)
            .fontColor(ColorUtils.WHITE)
            .margin({ top: 12 })
            .width('100%')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
        }
        .width(150)
        .height(150)
        .padding({ left: 15, right: 15, top: 15, bottom: 15 })
        .backgroundColor(ColorUtils.OVERLAY_DIALOG_BG)
        .borderRadius(16)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ColorUtils.OVERLAY_MASK)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .hitTestBehavior(HitTestMode.Block)
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      .zIndex(10)
    }
  }
}
