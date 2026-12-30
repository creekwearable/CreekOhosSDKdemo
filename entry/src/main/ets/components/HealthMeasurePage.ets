import {
  CommonErrorCode,
  CreekManager,
  ProtocolRingClickMeasureOperate,
  RingHealthType
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Component
struct HealthInfoLine {
  @Prop label: string = ''
  @Prop value: string = ''

  build() {
    Row() {
      Text(this.label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
      Text(this.value)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }
}

@Component
struct HealthSmallMetric {
  @Prop label: string = ''
  @Prop value: string = ''
  @Prop unit: string = ''
  @Prop accent: string = ColorUtils.PRIMARY_BLUE

  build() {
    Column() {
      Text(this.label)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .alignSelf(ItemAlign.Start)
      Row() {
        Text(this.value)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.accent)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.unit)
          .fontSize(11)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ left: 3, bottom: 1 })
      }
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 4 })
    }
    .width('100%')
    .padding(10)
    .borderRadius(10)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
export default struct HealthMeasurePage {
  private readonly typeLabels: string[] = ['心率', '压力', '血氧', 'HRV', '呼吸频率', '房颤']
  private readonly healthTypes: RingHealthType[] = [
    RingHealthType.RING_HEART_RATE,
    RingHealthType.RING_STRESS,
    RingHealthType.RING_SPO2,
    RingHealthType.RING_HRV,
    RingHealthType.RING_RESPIRATORY_RATE,
    RingHealthType.AF
  ]
  private readonly durationLabels: string[] = ['10 秒', '20 秒', '30 秒', '60 秒']
  private readonly durationValues: number[] = [10, 20, 30, 60]
  private readonly timeoutLabels: string[] = ['30 秒', '60 秒', '90 秒', '120 秒']
  private readonly timeoutValues: number[] = [30, 60, 90, 120]

  @State private selectedTypeIndex: number = 0
  @State private selectedDurationIndex: number = 2
  @State private selectedTimeoutIndex: number = 1
  @State private statusText: string = '待机'
  @State private measuring: boolean = false
  @State private stopRequested: boolean = false
  @State private measuredValue: string = '--'
  @State private measuredUnit: string = 'bpm'
  @State private resultType: string = '--'
  @State private resultMeasureStatus: string = '--'
  @State private resultAbnormalStatus: string = '--'
  @State private resultPulseRate: string = '--'
  @State private resultMeasureTime: string = '--'
  @State private resultDataLength: string = '--'
  @State private errorText: string = ''
  @State private abnormalText: string = ''
  @State private wearingText: string = ''
  @State private processText: string = '暂无过程数据'
  @State private debugText: string = '暂无调试数据'
  @State private lastUpdate: string = '--:--:--'

  private typeOptions(): SelectOption[] {
    return this.typeLabels.map((label: string): SelectOption => {
      return { value: label }
    })
  }

  private durationOptions(): SelectOption[] {
    return this.durationLabels.map((label: string): SelectOption => {
      return { value: label }
    })
  }

  private timeoutOptions(): SelectOption[] {
    return this.timeoutLabels.map((label: string): SelectOption => {
      return { value: label }
    })
  }

  private selectedType(): RingHealthType {
    if (this.selectedTypeIndex < 0 || this.selectedTypeIndex >= this.healthTypes.length) {
      return RingHealthType.RING_HEART_RATE
    }
    return this.healthTypes[this.selectedTypeIndex]
  }

  private typeName(value: number): string {
    switch (value) {
      case RingHealthType.RING_HEART_RATE: return '心率'
      case RingHealthType.RING_STRESS: return '压力'
      case RingHealthType.RING_SPO2: return '血氧'
      case RingHealthType.RING_HRV: return 'HRV'
      case RingHealthType.RING_RESPIRATORY_RATE: return '呼吸频率'
      case RingHealthType.AF: return '房颤'
      default: return `${value}`
    }
  }

  private unitFor(value: number): string {
    switch (value) {
      case RingHealthType.RING_HEART_RATE: return 'bpm'
      case RingHealthType.RING_STRESS: return '分'
      case RingHealthType.RING_SPO2: return '%'
      case RingHealthType.RING_HRV: return 'ms'
      case RingHealthType.RING_RESPIRATORY_RATE: return '次每分钟'
      case RingHealthType.AF: return 'bpm'
      default: return ''
    }
  }

  private measureStatusName(value: number): string {
    switch (value) {
      case 0: return '测量中'
      case 1: return '未佩戴'
      case 2: return '已出值'
      case 3: return '测量失败'
      default: return `${value}`
    }
  }

  private abnormalStatusName(value: number): string {
    switch (value) {
      case 0: return '无异常'
      case 1: return '存在异常'
      case 2: return '佩戴不规范'
      default: return `${value}`
    }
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
    return ColorUtils.TEXT_SECONDARY
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private now(): string {
    const date: Date = new Date()
    return `${this.pad2(date.getHours())}:${this.pad2(date.getMinutes())}:${this.pad2(date.getSeconds())}`
  }

  private resetMeasurementValues(): void {
    this.measuredValue = '--'
    this.measuredUnit = this.unitFor(this.selectedType())
    this.resultType = '--'
    this.resultMeasureStatus = '--'
    this.resultAbnormalStatus = '--'
    this.resultPulseRate = '--'
    this.resultMeasureTime = '--'
    this.resultDataLength = '--'
    this.errorText = ''
    this.abnormalText = ''
    this.wearingText = ''
    this.processText = '暂无过程数据'
    this.debugText = '暂无调试数据'
    this.lastUpdate = '--:--:--'
  }

  private applyResult(data: ProtocolRingClickMeasureOperate): void {
    this.measuredValue = `${data.value}`
    this.measuredUnit = this.unitFor(data.healthType)
    this.resultType = this.typeName(data.healthType)
    this.resultMeasureStatus = this.measureStatusName(data.measureStatus)
    this.resultAbnormalStatus = this.abnormalStatusName(data.abnormalStatus)
    this.resultPulseRate = `${data.pulseRateValue}`
    this.resultMeasureTime = `${data.measureTime}`
    this.resultDataLength = `${data.dataList.length}`
    this.debugText = data.toJson()
    this.lastUpdate = this.now()
  }

  private startMeasurement(): void {
    if (this.measuring) {
      ToastUtil.show('测量中，请先停止当前测量')
      return
    }
    const type: RingHealthType = this.selectedType()
    const duration: number = this.durationValues[this.selectedDurationIndex]
    const timeout: number = this.timeoutValues[this.selectedTimeoutIndex]
    this.measuring = true
    this.stopRequested = false
    this.statusText = '测量中...'
    this.resetMeasurementValues()
    CreekManager.instance.startMeasure(
      type,
      duration,
      timeout,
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
      (code: CommonErrorCode, message: string, errorType: RingHealthType): void => {
        this.measuring = false
        this.lastUpdate = this.now()
        if (code === CommonErrorCode.COMMON_CANCELED && this.stopRequested) {
          this.statusText = '测量停止'
          this.errorText = '测量已取消'
        } else {
          this.statusText = message.length > 0 ? message : this.errorName(code)
          this.errorText = `${this.errorName(code)} · 类型 ${this.typeName(errorType)}`
          ToastUtil.failure(this.statusText)
        }
        this.stopRequested = false
      },
      (): void => {
        this.abnormalText = '检测到异常数据'
        this.lastUpdate = this.now()
      },
      (): void => {
        this.wearingText = '佩戴不规范，请调整后重新测量'
        this.lastUpdate = this.now()
      },
      (data: ProtocolRingClickMeasureOperate): void => {
        this.processText = `状态 ${this.measureStatusName(data.measureStatus)} · 值 ${data.value}`
        this.abnormalText = data.abnormalStatus === 1 ? '检测到异常数据' : ''
        if (data.abnormalStatus === 2) {
          this.wearingText = '佩戴不规范，请调整后重新测量'
        }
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
    CreekManager.instance.stopMeasure(
      this.selectedType(),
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

  build() {
    Column() {
      Scroll() {
        Column({ space: 12 }) {
          Column() {
            Row() {
              Text('健康测量')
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
              Text(this.measuredValue)
                .fontSize(42)
                .fontWeight(FontWeight.Bold)
                .fontColor(ColorUtils.WHITE)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.measuredUnit)
                .fontSize(14)
                .fontColor(ColorUtils.WHITE)
                .margin({ left: 6, bottom: 6 })
            }
            .margin({ top: 8 })

            Text(`结果类型：${this.resultType}    最近更新：${this.lastUpdate}`)
              .fontSize(12)
              .fontColor('#D9E8FF')
              .margin({ top: 8 })
          }
          .width('100%')
          .padding(18)
          .borderRadius(16)
          .backgroundColor(this.statusColor())

          Column() {
            Text('测量设置')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 12 })

            Text('测量项目')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
            Select(this.typeOptions())
              .selected(this.selectedTypeIndex)
              .value(this.typeLabels[this.selectedTypeIndex])
              .width('100%')
              .height(40)
              .enabled(!this.measuring)
              .onSelect((index: number): void => {
                this.selectedTypeIndex = index
                if (this.resultType === '--') {
                  this.measuredUnit = this.unitFor(this.selectedType())
                }
              })

            Text(`当前选择：${this.typeLabels[this.selectedTypeIndex]}`)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.PRIMARY_BLUE)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 8 })

            Row({ space: 10 }) {
              Column() {
                Text('测量时长')
                  .fontSize(12)
                  .fontColor(ColorUtils.TEXT_SECONDARY)
                  .alignSelf(ItemAlign.Start)
                Select(this.durationOptions())
                  .selected(this.selectedDurationIndex)
                  .value(this.durationLabels[this.selectedDurationIndex])
                  .width('100%')
                  .height(38)
                  .enabled(!this.measuring)
                  .onSelect((index: number): void => {
                    this.selectedDurationIndex = index
                  })
              }
              .layoutWeight(1)

              Column() {
                Text('超时时间')
                  .fontSize(12)
                  .fontColor(ColorUtils.TEXT_SECONDARY)
                  .alignSelf(ItemAlign.Start)
                Select(this.timeoutOptions())
                  .selected(this.selectedTimeoutIndex)
                  .value(this.timeoutLabels[this.selectedTimeoutIndex])
                  .width('100%')
                  .height(38)
                  .enabled(!this.measuring)
                  .onSelect((index: number): void => {
                    this.selectedTimeoutIndex = index
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: 12 })

            Row({ space: 10 }) {
              Button('开始测量')
                .fontSize(15)
                .layoutWeight(1)
                .height(42)
                .enabled(!this.measuring)
                .backgroundColor(ColorUtils.ACTION_GREEN)
                .onClick((): void => this.startMeasurement())
              Button('停止测量')
                .fontSize(15)
                .layoutWeight(1)
                .height(42)
                .enabled(this.measuring)
                .backgroundColor(ColorUtils.DANGER_RED)
                .onClick((): void => this.stopMeasurement())
            }
            .width('100%')
            .margin({ top: 14 })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          if (this.errorText.length > 0 || this.abnormalText.length > 0 || this.wearingText.length > 0) {
            Column() {
              if (this.errorText.length > 0) {
                HealthInfoLine({ label: '失败原因', value: this.errorText })
              }
              if (this.abnormalText.length > 0) {
                HealthInfoLine({ label: '异常提醒', value: this.abnormalText })
              }
              if (this.wearingText.length > 0) {
                HealthInfoLine({ label: '佩戴提醒', value: this.wearingText })
              }
            }
            .width('100%')
            .padding(14)
            .borderRadius(14)
            .backgroundColor('#FFF4E5')
          }

          Column() {
            Text('测量结果详情')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 12 })

            Grid() {
              GridItem() {
                HealthSmallMetric({ label: '测量值', value: this.measuredValue, unit: this.measuredUnit })
              }
              GridItem() {
                HealthSmallMetric({ label: '测量状态', value: this.resultMeasureStatus, accent: ColorUtils.SUCCESS_GREEN })
              }
              GridItem() {
                HealthSmallMetric({ label: '脉搏率', value: this.resultPulseRate, unit: 'bpm', accent: ColorUtils.DANGER_RED })
              }
              GridItem() {
                HealthSmallMetric({ label: '异常状态', value: this.resultAbnormalStatus, accent: '#F5A524' })
              }
              GridItem() {
                HealthSmallMetric({ label: '测量时长', value: this.resultMeasureTime, unit: 's' })
              }
              GridItem() {
                HealthSmallMetric({ label: '数据长度', value: this.resultDataLength, unit: '字节' })
              }
            }
            .columnsTemplate('1fr 1fr')
            .columnsGap(10)
            .rowsGap(10)
            .width('100%')

            HealthInfoLine({ label: '过程状态', value: this.processText })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('调试数据')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Column() {
                Text(this.debugText)
                  .fontSize(12)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .fontFamily('monospace')
                  .width('100%')
                  .textAlign(TextAlign.Start)
                  .copyOption(CopyOptions.LocalDevice)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(12)
              .borderRadius(8)
              .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
            }
            .height(150)
            .scrollBar(BarState.Auto)
            .align(Alignment.TopStart)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }
        .width('100%')
        .padding(12)
        .padding({ bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
