import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import {
  CreekHeartRateModel,
  CreekLogger,
  CreekManager,
  HeartRateDataResult,
  HeartRateZoneMode,
  OperateType,
  ProtocolExerciseHeartRateZone,
  ProtocolExerciseHeartRateZoneInquireReply
} from 'mylibrary';

const ZONE_INTENSITIES: number[] = [0.59, 0.74, 0.84, 0.88, 0.95, 1.00]
const ZONE_TYPES: string[] = [
  '热身区间下限 59%',
  '热身区间上限 74%',
  '低强度区间上限 84%',
  '有氧区间上限 88%',
  '无氧区间上限 95%',
  '最大心率区间上限 100%'
]
const ZONE_PERCENT_LABELS: string[] = [
  '低于热身下限(<59%)',
  '热身区间 59%~74%',
  '低强度区间 74%~84%',
  '有氧区间 84%~88%',
  '无氧区间 88%~95%',
  '最大心率区间 95%~100%'
]
const ZONE_PERCENT_COLORS: string[] = [
  '#BDBDBD',
  '#4CAF50',
  '#8BC34A',
  '#FFC107',
  '#FF9800',
  '#F44336'
]
const ZONE_MIN: number = 40
const ZONE_MAX: number = 220
const PIE_SIZE: number = 140

@Component
export default struct HeartRateZonePage {
  @State private ageText: string = '30'
  @State private restHrText: string = '60'
  @State private zones: number[] = [0, 0, 0, 0, 0, 0]
  @State private modeText: string = ''

  @State private selectedDateText: string = ''
  @State private sampleCount: number = 0
  @State private dayAvgHr: number = 0
  @State private dayMinHr: number = 0
  @State private dayMaxHr: number = 0
  @State private zonePercents: number[] = [0, 0, 0, 0, 0, 0]

  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private pieContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  /** 最大心率 = 220 - 年龄 */
  private maxHr(): number | null {
    const age: number = Number(this.ageText.trim())
    if (!Number.isInteger(age) || age <= 0 || age > 120) {
      return null
    }
    return 220 - age
  }

  /** 储备心率 HRR = 最大心率 - 静息心率 */
  private reserveHrValue(): number | null {
    const max: number | null = this.maxHr()
    const rest: number = Number(this.restHrText.trim())
    if (max === null || !Number.isInteger(rest) || rest < 30 || rest > 120) {
      return null
    }
    if (max <= rest) {
      return null
    }
    return max - rest
  }

  /** 储备心率展示文案 */
  private reserveHrText(): string {
    const max: number | null = this.maxHr()
    const hrr: number | null = this.reserveHrValue()
    return (max === null || hrr === null)
      ? '输入年龄和静息心率后自动计算储备心率'
      : `最大心率: ${max}   静息心率: ${this.restHrText}   储备心率(HRR): ${hrr}`
  }

  /** 按储备心率计算当前区间对应的百分比 */
  private zonePercent(index: number): string {
    const zone: number = this.zones[index]
    const hrr: number | null = this.reserveHrValue()
    const rest: number = Number(this.restHrText.trim())
    if (hrr === null || hrr <= 0 || zone < rest) {
      return '-'
    }
    const percent: number = Math.round((zone - rest) / hrr * 100)
    return `${percent}%`
  }

  /** 按储备心率(Karvonen)公式生成区间：静息心率 + 强度% × HRR */
  private generateZones(): void {
    const max: number | null = this.maxHr()
    const hrr: number | null = this.reserveHrValue()
    const rest: number = Number(this.restHrText.trim())
    if (max === null) {
      ToastUtil.show('请输入有效年龄(1~120)')
      return
    }
    if (hrr === null) {
      ToastUtil.show(`请输入有效静息心率(30~120)，且需小于最大心率(${max})`)
      return
    }
    const next: number[] = []
    for (let i: number = 0; i < ZONE_INTENSITIES.length; i++) {
      next.push(Math.round(rest + hrr * ZONE_INTENSITIES[i]))
    }
    this.zones = next
    this.modeText = `本地生成(最大 ${max} / 静息 ${rest} / 储备心率 ${hrr})`
  }

  /** 查询设备心率区间 */
  private getZones(): void {
    LoadingUtil.show(8000, '查询心率区间...')
    CreekManager.instance.getSportHeartRate((reply: ProtocolExerciseHeartRateZoneInquireReply): void => {
      LoadingUtil.hide()
      this.zones = [reply.zone1, reply.zone2, reply.zone3, reply.zone4, reply.zone5, reply.zone6]
      this.modeText = `设备返回: ${reply.hrMode}`
      ToastUtil.success('查询成功')
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      CreekLogger.error('HeartRateZonePage', `getSportHeartRate failed: ${code}, %{public}s`, message)
      ToastUtil.failure(`查询失败 - ${message.length > 0 ? message : code}`)
    })
  }

  /** 设置设备心率区间 */
  private setZones(): void {
    const hrr: number | null = this.reserveHrValue()
    if (hrr === null) {
      ToastUtil.show('请先输入有效年龄和静息心率以计算储备心率')
      return
    }
    const operate = new ProtocolExerciseHeartRateZone()
    operate.operate = OperateType.SET
    operate.zone1 = this.zones[0]
    operate.zone2 = this.zones[1]
    operate.zone3 = this.zones[2]
    operate.zone4 = this.zones[3]
    operate.zone5 = this.zones[4]
    operate.zone6 = this.zones[5]
    operate.reserveHr = hrr
    operate.hrMode = HeartRateZoneMode.RESERVE_HR_MODE

    LoadingUtil.show(8000, '设置心率区间...')
    CreekManager.instance.setSportHeartRate(operate, (ok: boolean): void => {
      LoadingUtil.hide()
      if (ok) {
        ToastUtil.success(`设置成功(储备心率 ${hrr})`)
      } else {
        ToastUtil.failure('设置失败')
      }
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      CreekLogger.error('HeartRateZonePage', `setSportHeartRate failed: ${code}, %{public}s`, message)
      ToastUtil.failure(`设置失败 - ${message.length > 0 ? message : code}`)
    })
  }

  /** 选择日期并统计当天心率区间占比 */
  private selectDayAndCalc(): void {
    const now: Date = new Date()
    DatePickerDialog.show({
      start: new Date(now.getFullYear() - 5, now.getMonth(), now.getDate()),
      end: now,
      selected: now,
      onDateAccept: (value: Date): void => {
        this.queryDayAndCalc(value)
      }
    })
  }

  private queryDayAndCalc(date: Date): void {
    if (this.zones[0] <= 0 || this.zones[5] <= 0) {
      ToastUtil.show('请先生成或从设备查询心率区间')
      return
    }
    const year: number = date.getFullYear()
    const month: string = this.pad2(date.getMonth() + 1)
    const day: string = this.pad2(date.getDate())
    const dayText: string = `${year}-${month}-${day}`
    this.selectedDateText = dayText

    LoadingUtil.show(8000, '查询心率数据...')
    CreekManager.instance.getHeartRateData(dayText, dayText, (result: HeartRateDataResult): void => {
      LoadingUtil.hide()
      this.calcZonePercent(result.data)
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      CreekLogger.error('HeartRateZonePage', `getHeartRateData failed: ${code}, %{public}s`, message)
      ToastUtil.failure(`查询失败 - ${message.length > 0 ? message : code}`)
    })
  }

  /** 按当前区间统计当天心率占比 */
  private calcZonePercent(models: CreekHeartRateModel[]): void {
    if (models.length === 0 || models[0].values.length === 0) {
      this.resetZonePercent()
      ToastUtil.show('该日期暂无心率数据')
      return
    }
    const counts: number[] = [0, 0, 0, 0, 0, 0]
    let sum: number = 0
    let minHr: number = 0
    let maxHr: number = 0
    let total: number = 0
    for (const item of models[0].values) {
      const hr: number = item.value ?? 0
      if (hr <= 0) {
        continue
      }
      total++
      sum += hr
      minHr = minHr === 0 || hr < minHr ? hr : minHr
      maxHr = hr > maxHr ? hr : maxHr
      if (hr < this.zones[0]) {
        counts[0]++
      } else if (hr < this.zones[1]) {
        counts[1]++
      } else if (hr < this.zones[2]) {
        counts[2]++
      } else if (hr < this.zones[3]) {
        counts[3]++
      } else if (hr < this.zones[4]) {
        counts[4]++
      } else {
        counts[5]++
      }
    }
    if (total === 0) {
      this.resetZonePercent()
      ToastUtil.show('该日期暂无有效心率数据')
      return
    }
    this.sampleCount = total
    this.dayAvgHr = Math.round(sum / total)
    this.dayMinHr = minHr
    this.dayMaxHr = maxHr
    const percents: number[] = []
    for (let i: number = 0; i < counts.length; i++) {
      percents.push(counts[i] / total * 100)
    }
    this.zonePercents = percents
    this.drawPie()
  }

  private resetZonePercent(): void {
    this.sampleCount = 0
    this.zonePercents = [0, 0, 0, 0, 0, 0]
    this.dayAvgHr = 0
    this.dayMinHr = 0
    this.dayMaxHr = 0
    this.drawPie()
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private drawPie(): void {
    const ctx: CanvasRenderingContext2D = this.pieContext
    ctx.clearRect(0, 0, PIE_SIZE, PIE_SIZE)
    const cx: number = PIE_SIZE / 2
    const cy: number = PIE_SIZE / 2
    const radius: number = PIE_SIZE / 2 - 4
    let total: number = 0
    for (const percent of this.zonePercents) {
      total += percent
    }
    if (total <= 0) {
      ctx.fillStyle = '#E5E5E5'
      ctx.beginPath()
      ctx.arc(cx, cy, radius, 0, Math.PI * 2)
      ctx.closePath()
      ctx.fill()
      return
    }
    let start: number = -Math.PI / 2
    for (let i: number = 0; i < this.zonePercents.length && i < ZONE_PERCENT_COLORS.length; i++) {
      const sweep: number = this.zonePercents[i] / total * Math.PI * 2
      if (sweep <= 0) {
        continue
      }
      ctx.fillStyle = ZONE_PERCENT_COLORS[i]
      ctx.beginPath()
      ctx.moveTo(cx, cy)
      ctx.arc(cx, cy, radius, start, start + sweep)
      ctx.closePath()
      ctx.fill()
      start += sweep
    }
  }

  private showZonePicker(index: number): void {
    const old: number = this.zones[index]
    const range: string[] = []
    for (let value: number = ZONE_MIN; value <= ZONE_MAX; value++) {
      range.push(`${value}`)
    }
    TextPickerDialog.show({
      range: range,
      selected: Math.min(Math.max(old - ZONE_MIN, 0), ZONE_MAX - ZONE_MIN),
      onAccept: (result: TextPickerResult): void => {
        const selectedIndex: number = result.index as number
        this.zones[index] = ZONE_MIN + selectedIndex
      }
    })
  }

  @Builder
  ZoneRow(index: number) {
    Row() {
      Column({ space: 3 }) {
        Row() {
          Text(`zone${index + 1}:`)
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Text(`(${this.zonePercent(index)})`)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(ColorUtils.SUCCESS_GREEN)
            .margin({ left: 5 })
        }
        Text(ZONE_TYPES[index])
          .fontSize(13)
          .fontColor(ColorUtils.TEXT_PRIMARY)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(`${this.zones[index]}`)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .margin({ right: 6 })
      Text('›')
        .fontSize(20)
        .fontColor(ColorUtils.TEXT_TERTIARY)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
    .onClick((): void => this.showZonePicker(index))
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        Row({ space: 10 }) {
          Column() {
            Text('年龄')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
            TextInput({ text: this.ageText, placeholder: '1~120' })
              .type(InputType.Number)
              .width('100%')
              .height(40)
              .onChange((value: string): void => {
                this.ageText = value
              })
          }
          .layoutWeight(1)

          Column() {
            Text('静息心率')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
            TextInput({ text: this.restHrText, placeholder: '30~120' })
              .type(InputType.Number)
              .width('100%')
              .height(40)
              .onChange((value: string): void => {
                this.restHrText = value
              })
          }
          .layoutWeight(1)
        }
        .width('100%')

        Button('按百分比生成心率区间')
          .width('100%')
          .height(40)
          .backgroundColor('#009688')
          .fontColor(ColorUtils.WHITE)
          .onClick((): void => this.generateZones())

        Column() {
          Text(this.reserveHrText())
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
        }
        .width('100%')
        .padding(12)
        .borderRadius(8)
        .backgroundColor(ColorUtils.SURFACE_LIGHT)

        Column({ space: 4 }) {
          Text('心率区间(zone1~zone6 为区间边界，百分比自动计算)')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
          if (this.modeText.length > 0) {
            Text(this.modeText)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .alignSelf(ItemAlign.Start)
          }
          ForEach([0, 1, 2, 3, 4, 5], (index: number): void => {
            this.ZoneRow(index)
          }, (index: number): string => `zone${index}`)
        }
        .width('100%')
        .padding(12)
        .borderRadius(10)
        .backgroundColor(ColorUtils.WHITE)

        Button('查询设备心率区间')
          .width('100%')
          .height(40)
          .backgroundColor(ColorUtils.ACTION_GREEN)
          .fontColor(ColorUtils.WHITE)
          .onClick((): void => this.getZones())

        Button('设置设备心率区间')
          .width('100%')
          .height(40)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .fontColor(ColorUtils.WHITE)
          .onClick((): void => this.setZones())

        Divider().margin({ top: 12, bottom: 4 })

        Text('心率区间占比统计')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .alignSelf(ItemAlign.Start)

        Button('选择日期并统计区间占比')
          .width('100%')
          .height(40)
          .backgroundColor('#673AB7')
          .fontColor(ColorUtils.WHITE)
          .onClick((): void => this.selectDayAndCalc())

        Text(this.selectedDateText.length === 0
          ? '尚未选择日期'
          : `日期: ${this.selectedDateText}   样本数: ${this.sampleCount}   平均: ${this.dayAvgHr}   最小: ${this.dayMinHr}   最大: ${this.dayMaxHr}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .alignSelf(ItemAlign.Start)

        if (this.sampleCount > 0) {
          Row({ space: 14 }) {
            Canvas(this.pieContext)
              .width(PIE_SIZE)
              .height(PIE_SIZE)
              .onReady((): void => this.drawPie())

            Column({ space: 3 }) {
              ForEach(ZONE_PERCENT_LABELS, (label: string, index: number): void => {
                Row() {
                  Row()
                    .width(12)
                    .height(12)
                    .backgroundColor(ZONE_PERCENT_COLORS[index])
                  Text(label)
                    .fontSize(12)
                    .fontColor(ColorUtils.TEXT_PRIMARY)
                    .layoutWeight(1)
                    .margin({ left: 6 })
                  Text(`${this.zonePercents[index].toFixed(1)}%`)
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(ColorUtils.TEXT_PRIMARY)
                }
                .width('100%')
              }, (label: string): string => label)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        } else {
          Text('选择日期后按上方区间(储备心率)自动统计各区间占比')
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .alignSelf(ItemAlign.Start)
        }
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
