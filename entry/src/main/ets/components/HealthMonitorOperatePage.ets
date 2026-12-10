import {
  CreekManager,
  formatGetResponse,
  HealthMonitorMode,
  HealthType,
  NotifyType,
  OperateType,
  ProtocolHealthMonitorAutoAdjust,
  ProtocolHealthMonitorOperate,
  ProtocolHeartMonitorNotify
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { LoadingUtil } from '../utils/LoadingUtil'
import { ToastUtil } from '../utils/ToastUtil'

@Component
export default struct HealthMonitorOperatePage {
  @State selectedHealthType: number = HealthType.HEART_RATE
  @State selectedMode: number = HealthMonitorMode.AUTO
  @State measurementInterval: string = '0'

  @State autoAdjustEnabled: boolean = false
  @State autoAdjustMode: number = HealthMonitorMode.CONTINUOUS
  @State autoAdjustStart: string = '08:00'
  @State autoAdjustEnd: string = '22:00'

  @State notifyFlag: number = NotifyType.ALLOW
  @State highRemindEnabled: boolean = false
  @State lowRemindEnabled: boolean = false
  @State highThreshold: string = '0'
  @State lowThreshold: string = '0'
  @State remindIntervalEnabled: boolean = false
  @State remindInterval: string = '0'
  @State repeatDays: boolean[] = [false, false, false, false, false, false, false]
  @State notifyStart: string = '08:00'
  @State notifyEnd: string = '22:00'

  @State configLines: string[] = []
  @State rawReply: string = ''
  @State funcTable: number = 0

  private readonly healthTypeLabels: string[] = [
    '心率', '压力', '血氧', '噪音', '身体电量', '呼吸率', '皮肤温度', '房颤', '睡眠呼吸暂停', 'EDA 压力'
  ]
  private readonly modeLabels: string[] = ['手动', '自动', '连续监测', '智能监测']
  private readonly notifyLabels: string[] = ['允许通知', '静默通知', '关闭通知']
  private readonly weekLabels: string[] = ['一', '二', '三', '四', '五', '六', '日']

  private options(labels: string[]): SelectOption[] {
    return labels.map((label: string): SelectOption => {
      return { value: label }
    })
  }

  private toInt(value: string, fallback: number): number {
    const parsed = Number(value)
    return Number.isFinite(parsed) ? Math.trunc(parsed) : fallback
  }

  private pad2(value: number): number | string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private formatTime(hour: number, minute: number): string {
    return `${this.pad2(hour)}:${this.pad2(minute)}`
  }

  private timeHour(value: string, fallback: number): number {
    const parts = value.split(':')
    const hour = parts.length > 0 ? this.toInt(parts[0], fallback) : fallback
    return Math.min(23, Math.max(0, hour))
  }

  private timeMinute(value: string, fallback: number): number {
    const parts = value.split(':')
    const minute = parts.length > 1 ? this.toInt(parts[1], fallback) : fallback
    return Math.min(59, Math.max(0, minute))
  }

  private healthTypeFrom(text: string, fallback: number): number {
    switch (text) {
      case 'HEART_RATE': return HealthType.HEART_RATE
      case 'STRESS': return HealthType.STRESS
      case 'SPO2': return HealthType.SPO2
      case 'NOISE': return HealthType.NOISE
      case 'BODY_ENERGY': return HealthType.BODY_ENERGY
      case 'RESPIRATORY_RATE': return HealthType.RESPIRATORY_RATE
      case 'SKIN_TEMPERATURE': return HealthType.SKIN_TEMPERATURE
      case 'ATRIAL_FIBRILLATION': return HealthType.ATRIAL_FIBRILLATION
      case 'OSA': return HealthType.OSA
      case 'EDA_STRESS': return 9
      default: {
        const value = this.toInt(text, -1)
        return value >= 0 && value < this.healthTypeLabels.length ? value : fallback
      }
    }
  }

  private modeFrom(text: string, fallback: number): number {
    switch (text) {
      case 'MANUAL': return HealthMonitorMode.MANUAL
      case 'AUTO': return HealthMonitorMode.AUTO
      case 'CONTINUOUS': return HealthMonitorMode.CONTINUOUS
      case 'INTELLIHENT': return HealthMonitorMode.INTELLIHENT
      default: {
        const value = this.toInt(text, -1)
        return value >= 0 && value < this.modeLabels.length ? value : fallback
      }
    }
  }

  private notifyFrom(text: string, fallback: number): number {
    switch (text) {
      case 'ALLOW': return NotifyType.ALLOW
      case 'SILENT': return NotifyType.SILENT
      case 'CLOSE': return NotifyType.CLOSE
      default: {
        const value = this.toInt(text, -1)
        return value >= 0 && value < this.notifyLabels.length ? value : fallback
      }
    }
  }

  private parseRepeat(value: string): boolean[] {
    const result: boolean[] = [false, false, false, false, false, false, false]
    const inner = value.replace('[', '').replace(']', '')
    const parts = inner.split(',')
    for (let i: number = 0; i < parts.length && i < result.length; i++) {
      result[i] = parts[i].trim() === 'true'
    }
    return result
  }

  private applyQueryResult(text: string): void {
    let section: string = ''
    let autoStartHour: number = 8
    let autoStartMinute: number = 0
    let autoEndHour: number = 22
    let autoEndMinute: number = 0
    let notifyStartHour: number = 8
    let notifyStartMinute: number = 0
    let notifyEndHour: number = 22
    let notifyEndMinute: number = 0

    this.measurementInterval = '0'
    this.autoAdjustEnabled = false
    this.autoAdjustMode = HealthMonitorMode.CONTINUOUS
    this.notifyFlag = NotifyType.ALLOW
    this.highRemindEnabled = false
    this.lowRemindEnabled = false
    this.highThreshold = '0'
    this.lowThreshold = '0'
    this.remindIntervalEnabled = false
    this.remindInterval = '0'
    this.repeatDays = [false, false, false, false, false, false, false]
    this.funcTable = 0

    const lines = text.split('\n')
    for (const rawLine of lines) {
      const line = rawLine.trim()
      if (line.length === 0) {
        continue
      }
      if (line.endsWith('{')) {
        const mark = line.indexOf(':')
        section = mark >= 0 ? line.substring(0, mark).trim() : ''
        continue
      }
      if (line === '}') {
        section = ''
        continue
      }
      const mark = line.indexOf(':')
      if (mark < 0) {
        continue
      }
      const key = line.substring(0, mark).trim()
      const value = line.substring(mark + 1).trim()

      if (section.length === 0) {
        if (key === 'healthType') {
          this.selectedHealthType = this.healthTypeFrom(value, this.selectedHealthType)
        } else if (key === 'defaultMode') {
          this.selectedMode = this.modeFrom(value, this.selectedMode)
        } else if (key === 'measurementInterval') {
          this.measurementInterval = `${this.toInt(value, 0)}`
        } else if (key === 'funcTable') {
          this.funcTable = this.toInt(value, 0)
        }
        continue
      }

      if (section === 'modeAutoAdjust') {
        if (key === 'switchFlag') {
          this.autoAdjustEnabled = value === 'true'
        } else if (key === 'adjustMode') {
          this.autoAdjustMode = this.modeFrom(value, HealthMonitorMode.CONTINUOUS)
        } else if (key === 'startHour') {
          autoStartHour = this.toInt(value, autoStartHour)
        } else if (key === 'startMinute') {
          autoStartMinute = this.toInt(value, autoStartMinute)
        } else if (key === 'endHour') {
          autoEndHour = this.toInt(value, autoEndHour)
        } else if (key === 'endMinute') {
          autoEndMinute = this.toInt(value, autoEndMinute)
        }
        continue
      }

      if (section === 'notifySetting') {
        if (key === 'notifyFlag') {
          this.notifyFlag = this.notifyFrom(value, NotifyType.ALLOW)
        } else if (key === 'highRemindSwitch') {
          this.highRemindEnabled = value === 'true'
        } else if (key === 'lowRemindSwitch') {
          this.lowRemindEnabled = value === 'true'
        } else if (key === 'highThresholdValue') {
          this.highThreshold = `${this.toInt(value, 0)}`
        } else if (key === 'lowThresholdValue') {
          this.lowThreshold = `${this.toInt(value, 0)}`
        } else if (key === 'interval') {
          const interval = this.toInt(value, 0)
          this.remindIntervalEnabled = interval > 0
          this.remindInterval = `${interval}`
        } else if (key === 'repeat') {
          this.repeatDays = this.parseRepeat(value)
        } else if (key === 'startHour') {
          notifyStartHour = this.toInt(value, notifyStartHour)
        } else if (key === 'startMinute') {
          notifyStartMinute = this.toInt(value, notifyStartMinute)
        } else if (key === 'endHour') {
          notifyEndHour = this.toInt(value, notifyEndHour)
        } else if (key === 'endMinute') {
          notifyEndMinute = this.toInt(value, notifyEndMinute)
        }
      }
    }

    this.autoAdjustStart = this.formatTime(autoStartHour, autoStartMinute)
    this.autoAdjustEnd = this.formatTime(autoEndHour, autoEndMinute)
    this.notifyStart = this.formatTime(notifyStartHour, notifyStartMinute)
    this.notifyEnd = this.formatTime(notifyEndHour, notifyEndMinute)
    this.refreshConfigSummary()
  }

  private formatRepeatDays(): string {
    let text: string = ''
    for (let i: number = 0; i < this.repeatDays.length; i++) {
      if (this.repeatDays[i]) {
        text += text.length > 0 ? ` ${this.weekLabels[i]}` : this.weekLabels[i]
      }
    }
    return text.length > 0 ? text : '未设置'
  }

  private funcTableText(): string {
    const flags: string[] = []
    if ((this.funcTable & 0x01) !== 0) {
      flags.push('支持间隔修改')
    }
    if ((this.funcTable & 0x02) !== 0) {
      flags.push('支持连续监测')
    }
    if ((this.funcTable & 0x04) !== 0) {
      flags.push('支持智能监测')
    }
    if ((this.funcTable & 0x08) !== 0) {
      flags.push('支持高低提醒')
    }
    if ((this.funcTable & 0x10) !== 0) {
      flags.push('不支持自动模式')
    }
    if ((this.funcTable & 0x20) !== 0) {
      flags.push('不支持血氧自动模式')
    }
    return flags.length > 0 ? flags.join('、') : (this.funcTable > 0 ? `0x${this.funcTable.toString(16)}` : '未返回')
  }

  private refreshConfigSummary(): void {
    const lines: string[] = []
    lines.push(`健康类型：${this.healthTypeLabels[this.selectedHealthType]}`)
    lines.push(`监测模式：${this.modeLabels[this.selectedMode]}`)
    lines.push(`测量间隔：${this.toInt(this.measurementInterval, 0)} 秒`)
    lines.push(`自动调整：${this.autoAdjustEnabled ? `开启 / ${this.modeLabels[this.autoAdjustMode]} / ${this.autoAdjustStart}-${this.autoAdjustEnd}` : '关闭'}`)
    lines.push(`通知类型：${this.notifyLabels[this.notifyFlag]}`)
    lines.push(`过高提醒：${this.highRemindEnabled ? `${this.toInt(this.highThreshold, 0)}` : '关闭'}`)
    lines.push(`过低提醒：${this.lowRemindEnabled ? `${this.toInt(this.lowThreshold, 0)}` : '关闭'}`)
    lines.push(`提醒间隔：${this.remindIntervalEnabled ? `${this.toInt(this.remindInterval, 0)} 分钟` : '关闭'}`)
    lines.push(`重复周期：${this.formatRepeatDays()}`)
    lines.push(`提醒时段：${this.notifyStart}-${this.notifyEnd}`)
    lines.push(`功能表：${this.funcTableText()}`)
    this.configLines = lines
  }

  private queryConfig(): void {
    const operate = new ProtocolHealthMonitorOperate()
    operate.operate = OperateType.INQUIRE
    operate.healthType = this.selectedHealthType
    LoadingUtil.show(8000, '查询健康监测配置...')
    CreekManager.instance.getHealthyMonitor(operate, (data: Object): void => {
      LoadingUtil.hide()
      const text: string = formatGetResponse(data)
      this.rawReply = text
      this.applyQueryResult(text)
      ToastUtil.success('查询成功')
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.rawReply = `查询失败(${code}): ${message}`
      ToastUtil.failure(`查询失败：${code} ${message}`)
    })
  }

  private saveConfig(): void {
    const operate = new ProtocolHealthMonitorOperate()
    operate.operate = OperateType.SET
    operate.healthType = this.selectedHealthType
    operate.defaultMode = this.selectedMode
    operate.measurementInterval = this.toInt(this.measurementInterval, 0)

    const adjust = new ProtocolHealthMonitorAutoAdjust()
    adjust.switchFlag = this.autoAdjustEnabled
    adjust.adjustMode = this.autoAdjustMode
    adjust.startHour = this.timeHour(this.autoAdjustStart, 8)
    adjust.startMinute = this.timeMinute(this.autoAdjustStart, 0)
    adjust.endHour = this.timeHour(this.autoAdjustEnd, 22)
    adjust.endMinute = this.timeMinute(this.autoAdjustEnd, 0)
    operate.modeAutoAdjust = adjust

    const notify = new ProtocolHeartMonitorNotify()
    notify.notifyFlag = this.notifyFlag
    notify.highRemindSwitch = this.highRemindEnabled
    notify.lowRemindSwitch = this.lowRemindEnabled
    notify.highThresholdValue = this.toInt(this.highThreshold, 0)
    notify.lowThresholdValue = this.toInt(this.lowThreshold, 0)
    notify.interval = this.remindIntervalEnabled ? this.toInt(this.remindInterval, 0) : 0
    for (let i: number = 0; i < this.repeatDays.length; i++) {
      notify.repeat.push(this.repeatDays[i])
    }
    notify.startHour = this.timeHour(this.notifyStart, 8)
    notify.startMinute = this.timeMinute(this.notifyStart, 0)
    notify.endHour = this.timeHour(this.notifyEnd, 22)
    notify.endMinute = this.timeMinute(this.notifyEnd, 0)
    operate.notifySetting = notify

    LoadingUtil.show(8000, '保存健康监测配置...')
    CreekManager.instance.setHealthyMonitor(operate, (ok: boolean): void => {
      LoadingUtil.hide()
      if (ok) {
        this.rawReply = '保存配置成功'
        this.refreshConfigSummary()
        ToastUtil.success('保存成功')
      } else {
        this.rawReply = '保存配置失败'
        ToastUtil.failure('保存失败')
      }
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.rawReply = `保存失败(${code}): ${message}`
      ToastUtil.failure(`保存失败：${code} ${message}`)
    })
  }

  @Builder
  SectionTitle(title: string): void {
    Text(title)
      .fontSize(15)
      .fontWeight(FontWeight.Bold)
      .fontColor(ColorUtils.TEXT_PRIMARY)
      .alignSelf(ItemAlign.Start)
      .margin({ bottom: 12 })
  }

  @Builder
  InfoRow(label: string, value: string): void {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width(86)
      Text(value)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  NumberRow(label: string, value: string, changed: (value: string) => void): void {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width(100)
      TextInput({ text: value, placeholder: '0' })
        .type(InputType.Number)
        .height(38)
        .layoutWeight(1)
        .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
        .onChange((next: string): void => {
          changed(next)
        })
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  @Builder
  TimeInputRow(label: string, value: string, changed: (value: string) => void): void {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width(50)
      TextInput({ text: value, placeholder: '08:00' })
        .height(38)
        .layoutWeight(1)
        .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
        .onChange((next: string): void => {
          changed(next)
        })
    }
    .layoutWeight(1)
  }

  @Builder
  SwitchRow(title: string, checked: boolean, changed: (value: boolean) => void): void {
    Row() {
      Text(title)
        .fontSize(14)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: checked })
        .onChange((isOn: boolean): void => {
          changed(isOn)
        })
    }
    .width('100%')
    .height(44)
  }

  build() {
    Column() {
      Column() {
        Text('健康监测获取和设置')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
        Text('查询设备配置，调整后一键保存')
          .fontSize(12)
          .fontColor('#DCE8FF')
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 16 })
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column() {
          Column() {
            this.SectionTitle('健康监测类型')
            Row() {
              Text('类型')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_SECONDARY)
                .width(56)
              Select(this.options(this.healthTypeLabels))
                .selected(this.selectedHealthType)
                .value(this.healthTypeLabels[this.selectedHealthType])
                .layoutWeight(1)
                .height(40)
                .onSelect((index: number): void => {
                  this.selectedHealthType = index
                  this.configLines = []
                  this.rawReply = ''
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ top: 14, bottom: 12 })

          Row({ space: 10 }) {
            Button('查询配置')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .height(42)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => this.queryConfig())
            Button('保存配置')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .height(42)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => this.saveConfig())
          }
          .width('100%')
          .margin({ bottom: 12 })

          Column() {
            this.SectionTitle('当前配置')
            if (this.configLines.length === 0) {
              Text('点击“查询配置”获取当前配置')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_TERTIARY)
                .padding(12)
                .width('100%')
                .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
                .borderRadius(10)
            } else {
              ForEach(this.configLines, (line: string, index: number): void => {
                this.InfoRow(line.split('：')[0], line.split('：')[1])
              }, (line: string, index: number): string => `${index}_${line}`)
            }
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            this.SectionTitle('基础配置')
            Row() {
              Text('监测模式')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_SECONDARY)
                .width(86)
              Select(this.options(this.modeLabels))
                .selected(this.selectedMode)
                .value(this.modeLabels[this.selectedMode])
                .layoutWeight(1)
                .height(40)
                .onSelect((index: number): void => {
                  this.selectedMode = index
                })
            }
            .width('100%')
            .margin({ bottom: 8 })

            this.NumberRow('测量间隔(秒)', this.measurementInterval, (value: string): void => {
              this.measurementInterval = value
            })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            this.SectionTitle('模式自动调整')
            this.SwitchRow('开启自动调整', this.autoAdjustEnabled, (value: boolean): void => {
              this.autoAdjustEnabled = value
            })
            if (this.autoAdjustEnabled) {
              Column() {
                Row() {
                  Text('调整模式')
                    .fontSize(13)
                    .fontColor(ColorUtils.TEXT_SECONDARY)
                    .width(70)
                  Select(this.options(this.modeLabels))
                    .selected(this.autoAdjustMode)
                    .value(this.modeLabels[this.autoAdjustMode])
                    .layoutWeight(1)
                    .height(40)
                    .onSelect((index: number): void => {
                      this.autoAdjustMode = index
                    })
                }
                .width('100%')
                .margin({ top: 8, bottom: 10 })

                Row({ space: 10 }) {
                  this.TimeInputRow('开始', this.autoAdjustStart, (value: string): void => {
                    this.autoAdjustStart = value
                  })
                  this.TimeInputRow('结束', this.autoAdjustEnd, (value: string): void => {
                    this.autoAdjustEnd = value
                  })
                }
                .width('100%')
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })
            }
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            this.SectionTitle('提醒通知配置')
            Row() {
              Text('通知类型')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_SECONDARY)
                .width(70)
              Select(this.options(this.notifyLabels))
                .selected(this.notifyFlag)
                .value(this.notifyLabels[this.notifyFlag])
                .layoutWeight(1)
                .height(40)
                .onSelect((index: number): void => {
                  this.notifyFlag = index
                })
            }
            .width('100%')
            .margin({ bottom: 8 })

            this.SwitchRow('过高阈值提醒', this.highRemindEnabled, (value: boolean): void => {
              this.highRemindEnabled = value
            })
            if (this.highRemindEnabled) {
              this.NumberRow('过高阈值', this.highThreshold, (value: string): void => {
                this.highThreshold = value
              })
            }

            this.SwitchRow('过低阈值提醒', this.lowRemindEnabled, (value: boolean): void => {
              this.lowRemindEnabled = value
            })
            if (this.lowRemindEnabled) {
              this.NumberRow('过低阈值', this.lowThreshold, (value: string): void => {
                this.lowThreshold = value
              })
            }

            this.SwitchRow('提醒间隔', this.remindIntervalEnabled, (value: boolean): void => {
              this.remindIntervalEnabled = value
            })
            if (this.remindIntervalEnabled) {
              this.NumberRow('间隔(分钟)', this.remindInterval, (value: string): void => {
                this.remindInterval = value
              })
            }

            Text('重复周期')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 8, bottom: 8 })
            Scroll() {
              Row({ space: 8 }) {
                ForEach(this.repeatDays, (value: boolean, index: number): void => {
                  Row() {
                    Text(this.weekLabels[index])
                      .fontSize(12)
                      .fontColor(this.repeatDays[index] ? ColorUtils.WHITE : ColorUtils.TEXT_SECONDARY)
                  }
                  .width(54)
                  .height(34)
                  .justifyContent(FlexAlign.Center)
                  .backgroundColor(this.repeatDays[index] ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                  .borderRadius(8)
                  .borderWidth(1)
                  .borderColor(this.repeatDays[index] ? ColorUtils.PRIMARY_BLUE : '#DDDDDD')
                  .onClick((): void => {
                    const next = this.repeatDays.slice()
                    next[index] = !next[index]
                    this.repeatDays = next
                  })
                }, (value: boolean, index: number): string => `${index}`)
              }
              .height(40)
              .padding({ right: 4 })
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)

            Row({ space: 10 }) {
              this.TimeInputRow('开始', this.notifyStart, (value: string): void => {
                this.notifyStart = value
              })
              this.TimeInputRow('结束', this.notifyEnd, (value: string): void => {
                this.notifyEnd = value
              })
            }
            .width('100%')
            .margin({ top: 12 })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            Text('设备回包')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Text(this.rawReply.length > 0 ? this.rawReply : '暂无回包')
              .fontSize(11)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .lineHeight(17)
              .width('100%')
              .padding(12)
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 20 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
  }
}
