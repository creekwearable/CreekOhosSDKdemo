import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { CreekLogger, CreekManager } from 'mylibrary'

interface SystemAction {
  type: number;
  label: string;
}

const SYSTEM_ACTIONS: SystemAction[] = [
  { type: 1, label: '重启' },
  { type: 2, label: '关机' },
  { type: 3, label: '恢复出厂设置' },
  { type: 4, label: '清除 BT 配对' },
  { type: 5, label: '飞行模式' }
]

@Component
export default struct SystemPage {
  @State private statusText: string = ''
  @State private sending: boolean = false

  /**
   * type 没有对应的枚举类型，Flutter 侧 creek_foundation_command.dart 的 setSystem
   * 用 if/else 将数字映射为 protocol_system_operate 的 5 个 bool 字段：
   * 1=restart, 2=powerOff, 3=factoryReset, 4=btInfoClean, 5=airplaneMode
   */
  private setSystemType(type: number, label: string): void {
    if (this.sending) {
      return
    }
    this.sending = true
    this.statusText = `正在执行: ${label}...`
    CreekManager.instance.setSystem(type, (ok: boolean): void => {
      this.sending = false
      this.statusText = `${label}: ${ok ? '成功' : '失败'}`
      CreekLogger.info('SystemPage', `setSystem type=${type} success: %{public}s`, `${ok}`)
      ToastUtil.show(ok ? `${label}成功` : `${label}失败`)
    }, (code: number, message: string): void => {
      this.sending = false
      this.statusText = `${label}失败(${code}): ${message}`
      CreekLogger.error('SystemPage', `setSystem type=${type} failed: ${code}, %{public}s`, message)
      ToastUtil.show(`${label}失败`)
    })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          ForEach(SYSTEM_ACTIONS, (action: SystemAction): void => {
            Row() {
              Text(`${action.type}. ${action.label}`)
                .fontSize(15)
                .fontColor(ColorUtils.TEXT_PRIMARY)
              Blank()
              Text('执行')
                .fontSize(14)
                .fontColor(ColorUtils.PRIMARY_BLUE)
            }
            .width('100%')
            .padding({ left: 14, right: 14, top: 14, bottom: 14 })
            .backgroundColor(ColorUtils.SURFACE_LIGHT)
            .borderRadius(10)
            .margin({ bottom: 8 })
            .onClick(() => this.setSystemType(action.type, action.label))
          }, (action: SystemAction): string => `${action.type}`)

          if (this.statusText.length > 0) {
            Text(this.statusText)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .width('100%')
              .margin({ top: 16 })
          }
        }
        .width('100%')
        .padding(16)
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Start)
      }
      .width('100%')
      .height('100%')
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.WHITE)
  }
}
