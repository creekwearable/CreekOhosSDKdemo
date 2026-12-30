import {
  CommonErrorCode,
  CreekLogger,
  CreekManager,
  HealthMeasureCountDownType,
  OperateType,
  ProtocolCustomYuwellAfInquireReply,
  ProtocolCustomYuwellAfOperate,
  ProtocolRingClickMeasureOperate,
  RingHealthType,
  SwitchType
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

/** 房颤健康测量测试页：先查询 AF 服务开关，支持则开始测量并展示两阶段倒计时与调试数据，否则打开 AF 开关 */
@Component
export default struct AfHealthMeasurePage {
  @State private afSwitch: number = -1
  @State private switchOn: boolean = false
  @State private serviceText: string = '查询中...'
  @State private statusText: string = '待机'
  @State private phaseText: string = '--'
  @State private countDownText: string = '--'
  @State private resultValue: string = '--'
  @State private debugText: string = '暂无调试数据'
  @State private lastUpdate: string = '--:--:--'
  @State private measuring: boolean = false
  @State private stopRequested: boolean = false
  @State private busy: boolean = false

  aboutToAppear(): void {
    this.queryAfServer()
  }

  aboutToDisappear(): void {
    if (this.measuring) {
      CreekManager.instance.stopAfHealthMeasure()
      this.measuring = false
    }
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private now(): string {
    const date: Date = new Date()
    return `${this.pad2(date.getHours())}:${this.pad2(date.getMinutes())}:${this.pad2(date.getSeconds())}`
  }

  /** 查询 AF 服务是否开启 */
  private queryAfServer(): void {
    this.busy = true
    this.serviceText = '查询中...'
    CreekManager.instance.getAfServer(
      (data: ProtocolCustomYuwellAfInquireReply): void => {
        this.busy = false
        this.afSwitch = data.afSwitch
        this.switchOn = data.afSwitch === SwitchType.SWITCH_ON
        this.serviceText = this.switchOn
          ? 'AF 服务已开启，可开始测量'
          : `AF 服务未开启（afSwitch=${data.afSwitch}），请先打开 AF 开关`
        this.lastUpdate = this.now()
      },
      (code: number, message: string): void => {
        this.busy = false
        this.afSwitch = -1
        this.switchOn = false
        this.serviceText = `查询 AF 服务失败(${code}): ${message}`
        CreekLogger.error('AfHealthMeasurePage', `getAfServer failed: ${code}, %{public}s`, message)
      }
    )
  }

  /** 打开/关闭 AF 服务开关，失败时回滚 Switch 状态 */
  private setAfSwitch(on: boolean): void {
    this.busy = true
    const operate = new ProtocolCustomYuwellAfOperate()
    operate.operate = OperateType.SET
    operate.afSwitch = on ? SwitchType.SWITCH_ON : SwitchType.SWITCH_OFF
    CreekManager.instance.setAfServer(operate, (ok: boolean): void => {
      this.busy = false
      if (ok) {
        this.switchOn = on
        ToastUtil.success(on ? 'AF 开关已打开' : 'AF 开关已关闭')
        this.queryAfServer()
      } else {
        this.switchOn = !on
        ToastUtil.failure('设置 AF 开关失败')
      }
    }, (code: number, message: string): void => {
      this.busy = false
      this.switchOn = !on
      CreekLogger.error('AfHealthMeasurePage', `setAfServer failed: ${code}, %{public}s`, message)
      ToastUtil.failure(`设置 AF 开关失败(${code}): ${message}`)
    })
  }

  private errorName(code: CommonErrorCode): string {
    switch (code) {
      case CommonErrorCode.COMMON_IN_PROGRESS: return '测量进行中'
      case CommonErrorCode.COMMON_CANCELED: return '测量已取消'
      case CommonErrorCode.COMMON_TIMEOUT: return '测量超时'
      case CommonErrorCode.COMMON_NOT_WORN: return '未佩戴'
      case CommonErrorCode.COMMON_FAILED: return '测量失败'
      case CommonErrorCode.COMMON_INTERNAL_ERROR: return '内部错误'
      case CommonErrorCode.COMMON_BLUETOOTH_NOT_CONNECTED: return '蓝牙未连接'
      default: return `错误码 ${code}`
    }
  }

  private phaseName(type: HealthMeasureCountDownType): string {
    switch (type) {
      case HealthMeasureCountDownType.pulseRate: return '脉率阶段 (pulseRate)'
      case HealthMeasureCountDownType.afMeasure: return '房颤阶段 (afMeasure)'
      default: return `阶段 ${type}`
    }
  }

  private resetMeasurementValues(): void {
    this.phaseText = '--'
    this.countDownText = '--'
    this.resultValue = '--'
    this.debugText = '暂无调试数据'
  }

  private applyResult(data: ProtocolRingClickMeasureOperate): void {
    // AF 测量结果的有效值在 pulseRateValue，value 在 AF 测量中通常为 0
    this.resultValue = `${data.pulseRateValue}`
    this.debugText = data.toJson()
    this.lastUpdate = this.now()
  }

  private startMeasurement(): void {
    if (this.measuring) {
      ToastUtil.show('测量中，请先停止当前测量')
      return
    }
    this.measuring = true
    this.stopRequested = false
    this.statusText = '测量中...'
    this.resetMeasurementValues()
    CreekManager.instance.startAfHealthMeasure(
      45, 60, 15,
      (data: ProtocolRingClickMeasureOperate): void => {
        this.applyResult(data)
      },
      (_ok: boolean): void => {
        this.measuring = false
        this.stopRequested = false
        this.statusText = '测量完成 ✅'
        this.lastUpdate = this.now()
        ToastUtil.success('测量完成')
      },
      (code: CommonErrorCode, message: string, _errorType: RingHealthType): void => {
        this.measuring = false
        this.lastUpdate = this.now()
        if (code === CommonErrorCode.COMMON_CANCELED && this.stopRequested) {
          this.statusText = '测量停止'
        } else {
          this.statusText = message.length > 0 ? message : this.errorName(code)
          ToastUtil.failure(this.statusText)
        }
        this.stopRequested = false
      },
      (): void => {
        ToastUtil.show('检测到异常数据')
        this.lastUpdate = this.now()
      },
      (): void => {
        ToastUtil.show('佩戴不规范，请调整后重新测量')
        this.lastUpdate = this.now()
      },
      (data: ProtocolRingClickMeasureOperate): void => {
        this.applyResult(data)
      },
      (type: number, remainSeconds: number): void => {
        this.phaseText = this.phaseName(type)
        this.countDownText = `${remainSeconds} 秒`
        this.lastUpdate = this.now()
      }
    )
  }

  private stopMeasurement(): void {
    if (!this.measuring) {
      ToastUtil.show('当前没有进行中的测量')
      return
    }
    this.stopRequested = true
    this.statusText = '正在停止...'
    CreekManager.instance.stopAfHealthMeasure(
      (): void => {
        this.measuring = false
        this.stopRequested = false
        this.statusText = '测量停止'
        this.lastUpdate = this.now()
      },
      (code: number, message: string): void => {
        this.measuring = false
        this.stopRequested = false
        this.statusText = message.length > 0 ? message : `停止失败：${this.errorName(code)}`
        this.lastUpdate = this.now()
        ToastUtil.failure(this.statusText)
      }
    )
  }

  private statusColor(): string {
    if (this.statusText.includes('完成')) {
      return ColorUtils.SUCCESS_GREEN
    }
    if (this.statusText.includes('失败') || this.statusText.includes('错误') ||
      this.statusText.includes('未连接') || this.statusText.includes('超时')) {
      return ColorUtils.DANGER_RED
    }
    if (this.measuring) {
      return ColorUtils.PRIMARY_BLUE
    }
    return ColorUtils.HEADER_DARK
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 12 }) {
          Column() {
            Row() {
              Text('房颤健康测量')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(ColorUtils.WHITE)
              Blank()
              Text(this.measuring ? '测量中' : '待机')
                .fontSize(12)
                .fontColor(ColorUtils.WHITE)
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .borderRadius(10)
                .backgroundColor(this.measuring ? '#66FFFFFF' : '#33FFFFFF')
            }
            .width('100%')

            Text(this.statusText)
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.WHITE)
              .margin({ top: 16 })

            Row() {
              Text(this.resultValue)
                .fontSize(42)
                .fontWeight(FontWeight.Bold)
                .fontColor(ColorUtils.WHITE)
              Text('bpm')
                .fontSize(14)
                .fontColor(ColorUtils.WHITE)
                .margin({ left: 6, bottom: 6 })
            }
            .margin({ top: 8 })

            Text(`阶段：${this.phaseText}    倒计时：${this.countDownText}`)
              .fontSize(13)
              .fontColor('#D9E8FF')
              .margin({ top: 8 })
            Text(`最近更新：${this.lastUpdate}`)
              .fontSize(12)
              .fontColor('#D9E8FF')
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(18)
          .borderRadius(16)
          .backgroundColor(this.statusColor())

          Column({ space: 10 }) {
            Text('AF 服务状态')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
            Text(this.serviceText)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)

            Row({ space: 10 }) {
              Button('查询 AF 服务')
                .enabled(!this.busy)
                .onClick((): void => {
                  this.queryAfServer()
                })
              Blank()
              Text('AF 开关')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_PRIMARY)
              Toggle({ type: ToggleType.Switch, isOn: $$this.switchOn })
                .enabled(!this.busy)
                .onChange((isOn: boolean): void => {
                  this.setAfSwitch(isOn)
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .borderRadius(12)
          .backgroundColor(ColorUtils.SURFACE_LIGHT)

          Column({ space: 10 }) {
            Text('测量控制')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
            Row({ space: 10 }) {
              Button('开始测量')
                .enabled(!this.measuring && this.afSwitch === SwitchType.SWITCH_ON)
                .backgroundColor(ColorUtils.PRIMARY_BLUE)
                .onClick((): void => {
                  this.startMeasurement()
                })
              Button('停止测量')
                .enabled(this.measuring)
                .backgroundColor(ColorUtils.DANGER_RED)
                .onClick((): void => {
                  this.stopMeasurement()
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .borderRadius(12)
          .backgroundColor(ColorUtils.SURFACE_LIGHT)

          Column() {
            Text('调试数据')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Text(this.debugText)
                .fontSize(12)
                .fontFamily('monospace')
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .textAlign(TextAlign.Start)
                .width('100%')
            }
            .height(180)
            .width('100%')
            .padding(10)
            .borderRadius(8)
            .backgroundColor(ColorUtils.SURFACE_SUNKEN)
          }
          .width('100%')
          .padding(14)
          .borderRadius(12)
          .backgroundColor(ColorUtils.SURFACE_LIGHT)
        }
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
