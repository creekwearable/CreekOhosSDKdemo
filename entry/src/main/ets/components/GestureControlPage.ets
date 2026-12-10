import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import {
  CreekLogger,
  CreekManager,
  formatGetResponse,
  GestureSwitch,
  GestureSwitchHidType,
  GestureType,
  OperateType,
  ProtocolGestureControlInquireReply,
  ProtocolGestureControlOperate,
  SwitchType,
} from 'mylibrary';

@Component
export default struct GestureControlPage {
  @State gestureSwitchFlag: boolean = false
  @State controlCloseAlarm: boolean = false
  @State controlCall: boolean = false
  @State controlSport: boolean = false
  @State controlAlarmLaterRemind: boolean = false
  @State hidControlType: number = GestureSwitchHidType.SWITCH_HID_NULL
  @State queryResult: string = ''
  @State setResult: string = ''

  aboutToAppear(): void {
    this.queryGesture()
  }

  /** 将 bool 转成 Flutter switch_type */
  private toSwitchType(value: boolean): number {
    return value ? SwitchType.SWITCH_ON : SwitchType.SWITCH_OFF
  }

  /** 查询手势控制配置 */
  private queryGesture(): void {
    LoadingUtil.show(8000, '查询手势配置...')
    CreekManager.instance.getGesture((data: Object): void => {
      LoadingUtil.hide()
      this.queryResult = formatGetResponse(data)
      try {
        const reply = data as ProtocolGestureControlInquireReply
        if (reply.gestureSwitch.length > 0) {
          const item = reply.gestureSwitch[0]
          this.gestureSwitchFlag = item.switchFlag === SwitchType.SWITCH_ON
          this.controlCloseAlarm = item.controlCloseAlarm === SwitchType.SWITCH_ON
          this.controlCall = item.controlCall === SwitchType.SWITCH_ON
          this.controlSport = item.controlSport === SwitchType.SWITCH_ON
          this.controlAlarmLaterRemind = item.controlAlarmLaterRemind === SwitchType.SWITCH_ON
          this.hidControlType = item.controlSwitchType
        }
      } catch (error) {
        CreekLogger.error('GestureControlPage', `parse gesture reply failed: %{public}s`, `${error}`)
      }
      ToastUtil.show('查询手势配置成功')
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.queryResult = `查询失败(${code}): ${message}`
      CreekLogger.error('GestureControlPage', `getGesture failed: ${code}, %{public}s`, message)
      ToastUtil.show('查询手势配置失败')
    })
  }

  /** 设置手势控制配置 */
  private setGesture(): void {
    const operate = new ProtocolGestureControlOperate()
    operate.operate = OperateType.SET
    const item = new GestureSwitch()
    item.gestureType = GestureType.GESTURE_TYPE_DOUBLECLICK
    item.controlSwitchType = this.hidControlType
    item.switchFlag = this.toSwitchType(this.gestureSwitchFlag)
    item.controlCloseAlarm = this.toSwitchType(this.controlCloseAlarm)
    item.controlCall = this.toSwitchType(this.controlCall)
    item.controlSport = this.toSwitchType(this.controlSport)
    item.controlAlarmLaterRemind = this.toSwitchType(this.controlAlarmLaterRemind)
    operate.gestureSwitch.push(item)
    this.setResult = operate.toJson()

    LoadingUtil.show(8000, '设置手势配置...')
    CreekManager.instance.setGesture(operate, (ok: boolean): void => {
      LoadingUtil.hide()
      this.setResult = ok ? '设置结果: 成功' : '设置结果: 失败'
      ToastUtil.show(ok ? '设置手势配置成功' : '设置手势配置失败')
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.setResult = `设置失败(${code}): ${message}`
      CreekLogger.error('GestureControlPage', `setGesture failed: ${code}, %{public}s`, message)
      ToastUtil.show('设置手势配置失败')
    })
  }

  /** 开关行 */
  @Builder
  SwitchRow(title: string, checked: boolean, changed: (value: boolean) => void): void {
    Row() {
      Text(title)
        .fontSize(15)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: checked })
        .onChange((isOn: boolean): void => {
          changed(isOn)
        })
    }
    .width('100%')
    .height(48)
    .padding({ left: 12, right: 12 })
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(10)
    .margin({ bottom: 8 })
  }

  /** 单选项 */
  @Builder
  RadioRow(title: string, value: number): void {
    Row() {
      Text(title)
        .fontSize(15)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
      Circle()
        .width(18)
        .height(18)
        .stroke(ColorUtils.PRIMARY_BLUE)
        .strokeWidth(2)
        .fill(this.hidControlType === value ? ColorUtils.PRIMARY_BLUE : ColorUtils.STATE_TRANSPARENT)
    }
    .width('100%')
    .height(46)
    .padding({ left: 12, right: 12 })
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(10)
    .margin({ bottom: 8 })
    .onClick((): void => {
      this.hidControlType = value
    })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          this.SwitchRow('手势总开关', this.gestureSwitchFlag, (value: boolean): void => {
            this.gestureSwitchFlag = value
          })
          this.SwitchRow('控制关闭闹钟', this.controlCloseAlarm, (value: boolean): void => {
            this.controlCloseAlarm = value
          })
          this.SwitchRow('控制接听电话', this.controlCall, (value: boolean): void => {
            this.controlCall = value
          })
          this.SwitchRow('控制运动', this.controlSport, (value: boolean): void => {
            this.controlSport = value
          })
          this.SwitchRow('控制闹钟延迟提醒', this.controlAlarmLaterRemind, (value: boolean): void => {
            this.controlAlarmLaterRemind = value
          })

          Text('gesture_switch_hid_type:')
            .fontSize(14)
            .fontColor(ColorUtils.DANGER_RED)
            .width('100%')
            .margin({ top: 8, bottom: 8 })

          this.RadioRow('关闭', GestureSwitchHidType.SWITCH_HID_NULL)
          this.RadioRow('翻页', GestureSwitchHidType.SWITCH_HID_TURNPAGE)
          this.RadioRow('音量键', GestureSwitchHidType.SWITCH_HID_BUTTON)

          Row() {
            Button('查询')
              .fontSize(16)
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .layoutWeight(1)
              .height(44)
              .onClick((): void => {
                this.queryGesture()
              })
            Blank().width(12)
            Button('设置')
              .fontSize(16)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .layoutWeight(1)
              .height(44)
              .onClick((): void => {
                this.setGesture()
              })
          }
          .width('100%')
          .margin({ top: 12, bottom: 12 })

          Text('查询结果:')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .width('100%')
            .margin({ top: 8, bottom: 6 })
          Text(this.queryResult.length > 0 ? this.queryResult : '暂无')
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(ColorUtils.TEXT_SECONDARY_DARK)
            .width('100%')
            .padding(10)
            .backgroundColor(ColorUtils.SURFACE_LIGHT)
            .borderRadius(8)
            .copyOption(CopyOptions.InApp)

          Text('设置参数:')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .width('100%')
            .margin({ top: 12, bottom: 6 })
          Text(this.setResult.length > 0 ? this.setResult : '暂无')
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(ColorUtils.TEXT_SECONDARY_DARK)
            .width('100%')
            .padding(10)
            .backgroundColor(ColorUtils.SURFACE_LIGHT)
            .borderRadius(8)
            .copyOption(CopyOptions.InApp)
        }
        .width('100%')
        .padding(16)
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
  }
}
