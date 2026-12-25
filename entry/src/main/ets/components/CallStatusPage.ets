import { collections } from '@kit.ArkTS'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CallStatus,
  CallStatusUpdateEventModel,
  CommandTypes,
  CreekLogger,
  CreekManager,
  ProtocolCallRemind,
  ProtocolCallRemindStatus,
  SdkEvent,
  SdkEventListener
} from 'mylibrary'

/** 将字符串转成 protobuf bytes */
function stringToBytes(text: string): collections.Uint8Array {
  const bytes = new collections.Uint8Array(text.length)
  for (let i: number = 0; i < text.length; i++) {
    bytes[i] = text.charCodeAt(i) & 0xff
  }
  return bytes
}

function callStatusName(status: number): string {
  if (status === CallStatus.RECEIVED_CALL) {
    return 'RECEIVED_CALL(0)'
  }
  if (status === CallStatus.REJECT_CALL) {
    return 'REJECT_CALL(1)'
  }
  return `未知(${status})`
}

@Component
export default struct CallStatusPage {
  @State private contactName: string = 'bean'
  @State private phoneNumber: string = '12345678912'
  @State private autoReject: boolean = true
  @State private lastStatus: string = '未收到'
  @State private logText: string = ''

  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method !== CommandTypes.SDK_EVENT_CALL_STATUS_UPDATE) {
      return
    }
    const model = event.model as CallStatusUpdateEventModel
    const status = model !== null ? model.data.status : 0
    const tranType = model !== null ? model.data.tranType : 0
    this.lastStatus = callStatusName(status)
    this.appendLog(`收到来电状态: status=${callStatusName(status)}, tranType=${tranType}`)
    if (this.autoReject && status === CallStatus.RECEIVED_CALL) {
      this.appendLog('自动拒接来电（下发 REJECT_CALL）')
      this.setCallState(CallStatus.REJECT_CALL)
    }
  }

  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
  }

  private appendLog(line: string): void {
    const now = new Date()
    const time: string = `${this.pad2(now.getHours())}:${this.pad2(now.getMinutes())}:${this.pad2(now.getSeconds())}`
    this.logText = `[${time}] ${line}\n${this.logText}`
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  /** 模拟手表来电提醒（对应 Android setCallReminder） */
  private sendCallReminder(): void {
    const operate = new ProtocolCallRemind()
    operate.contactName = stringToBytes(this.contactName)
    operate.phoneNumber = stringToBytes(this.phoneNumber)
    CreekManager.instance.setReminderCall(operate, (ok: boolean): void => {
      this.appendLog(`setReminderCall 回调: ${ok ? 'success' : '失败'}`)
      ToastUtil.show(ok ? '来电提醒下发成功' : '来电提醒下发失败')
    }, (code: number, message: string): void => {
      CreekLogger.error('CallStatusPage', `setReminderCall failed: ${code}, %{public}s`, message)
      this.appendLog(`setReminderCall 失败(${code}): ${message}`)
      ToastUtil.show('来电提醒下发失败')
    })
  }

  /** 设置手表通话状态（对应 Android setCallState） */
  private setCallState(status: number): void {
    const operate = new ProtocolCallRemindStatus()
    operate.status = status
    CreekManager.instance.setStateCall(operate, (ok: boolean): void => {
      this.appendLog(`setStateCall(${callStatusName(status)}) 回调: ${ok ? 'success' : '失败'}`)
      ToastUtil.show(ok ? '通话状态设置成功' : '通话状态设置失败')
    }, (code: number, message: string): void => {
      CreekLogger.error('CallStatusPage', `setStateCall failed: ${code}, %{public}s`, message)
      this.appendLog(`setStateCall 失败(${code}): ${message}`)
      ToastUtil.show('通话状态设置失败')
    })
  }

  build() {
    Scroll() {
      Column() {
        Text('手表来电与状态')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)
          .margin({ top: 12, bottom: 8 })

        Text('流程：下发来电提醒 → 监听 callStatusUpdate（RECEIVED_CALL）→ 下发通话状态（REJECT_CALL）')
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12 })

        Column() {
          Text('模拟来电提醒 (setReminderCall)')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 10 })

          TextInput({ text: this.contactName, placeholder: '联系人姓名' })
            .width('100%')
            .onChange((value: string): void => {
              this.contactName = value
            })
          TextInput({ text: this.phoneNumber, placeholder: '电话号码' })
            .width('100%')
            .margin({ top: 8 })
            .onChange((value: string): void => {
              this.phoneNumber = value
            })

          Text('下发来电提醒')
            .fontSize(14)
            .fontColor(ColorUtils.WHITE)
            .padding({ left: 18, right: 18, top: 8, bottom: 8 })
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .borderRadius(8)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 12 })
            .onClick(() => this.sendCallReminder())
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)

        Column() {
          Row() {
            Text('收到 RECEIVED_CALL 自动拒接')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.autoReject })
              .onChange((isOn: boolean): void => {
                this.autoReject = isOn
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text(`最新来电状态: ${this.lastStatus}`)
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 10 })

          Row() {
            Text('设置 REJECT_CALL')
              .fontSize(13)
              .fontColor(ColorUtils.WHITE)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(ColorUtils.ERROR_RED)
              .borderRadius(8)
              .onClick(() => this.setCallState(CallStatus.REJECT_CALL))
            Text('设置 RECEIVED_CALL')
              .fontSize(13)
              .fontColor(ColorUtils.WHITE)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .borderRadius(8)
              .margin({ left: 8 })
              .onClick(() => this.setCallState(CallStatus.RECEIVED_CALL))
          }
          .width('100%')
          .margin({ top: 12 })
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8 })

        Column() {
          Text('事件日志')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })
          Text(this.logText.length > 0 ? this.logText : '等待事件...')
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8, bottom: 16 })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Off)
  }
}
