import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CardioFitnessLevel,
  CardioFitnessVo2maxData,
  CreekLogger,
  CreekManager,
  OperateType,
  ProtocolCardioFitnessInquireReply,
  ProtocolCardioFitnessOperate
} from 'mylibrary'

@Component
export default struct CardioFitnessPage {
  @State private level: number = CardioFitnessLevel.CF_LEVEL_EXCELLENT
  @State private vo2maxValueText: string = '100'
  @State private fiveKmText: string = '20'
  @State private tenKmText: string = '40'
  @State private halfMarathonText: string = '90'
  @State private marathonText: string = '180'
  @State private loading: boolean = false
  @State private hasData: boolean = false
  @State private deviceLevel: number = CardioFitnessLevel.CF_LEVEL_NULL
  @State private deviceVo2maxValue: number = 0
  @State private deviceTimestamp: number = 0
  @State private deviceFiveKm: number = 0
  @State private deviceTenKm: number = 0
  @State private deviceHalfMarathon: number = 0
  @State private deviceMarathon: number = 0
  @State private funcTable: number = 0
  @State private history: CardioFitnessVo2maxData[] = []
  private readonly levelValues: number[] = [
    CardioFitnessLevel.CF_LEVEL_LOW,
    CardioFitnessLevel.CF_LEVEL_LOW_MID,
    CardioFitnessLevel.CF_LEVEL_MEDUIM,
    CardioFitnessLevel.CF_LEVEL_GOOD,
    CardioFitnessLevel.CF_LEVEL_EXCELLENT
  ]
  private readonly levelNames: string[] = ['低', '偏低', '中等', '良好', '优秀']

  /** 页面出现时自动获取设备数据 */
  aboutToAppear(): void {
    this.getCardioFitness()
  }

  /** 等级数值转换为名称 */
  private levelName(level: number): string {
    const index: number = this.levelValues.indexOf(level)
    return index >= 0 && index < this.levelNames.length ? this.levelNames[index] : '未知'
  }

  /** 时间戳转换为本地时间字符串 */
  private formatTimestamp(timestamp: number): string {
    if (timestamp === 0) {
      return '无'
    }
    const date = new Date(timestamp * 1000)
    const year: number = date.getFullYear()
    const month: string = `${date.getMonth() + 1}`.padStart(2, '0')
    const day: string = `${date.getDate()}`.padStart(2, '0')
    const hour: string = `${date.getHours()}`.padStart(2, '0')
    const minute: string = `${date.getMinutes()}`.padStart(2, '0')
    return `${year}-${month}-${day} ${hour}:${minute}`
  }

  /** 解析并校验整数输入 */
  private parseValue(text: string, min: number, max: number): number | null {
    const value: number = parseInt(text, 10)
    if (!Number.isFinite(value) || value < min || value > max) {
      return null
    }
    return value
  }

  /** 弹出有氧适能等级选择器 */
  private showLevelPicker(): void {
    const selected: number = Math.max(0, this.levelValues.indexOf(this.level))
    TextPickerDialog.show({
      range: this.levelNames,
      selected: selected,
      onAccept: (result: TextPickerResult): void => {
        const index: number = result.index as number
        if (index >= 0 && index < this.levelValues.length) {
          this.level = this.levelValues[index]
        }
      }
    })
  }

  /** 获取有氧适能数据 */
  private getCardioFitness(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    CreekManager.instance.getCardioFitness((data: Object): void => {
      const reply = data as ProtocolCardioFitnessInquireReply
      this.loading = false
      this.hasData = true

      if (reply.vo2maxBest !== undefined) {
        this.deviceLevel = reply.vo2maxBest.level
        this.deviceVo2maxValue = reply.vo2maxBest.vo2maxValue
        this.deviceTimestamp = reply.vo2maxBest.unixTime
      }
      if (reply.scorePredict !== undefined) {
        this.deviceFiveKm = reply.scorePredict.fiveKm
        this.deviceTenKm = reply.scorePredict.tenKm
        this.deviceHalfMarathon = reply.scorePredict.halfMarathon
        this.deviceMarathon = reply.scorePredict.marathon
      }
      this.funcTable = reply.funcTable

      const nextHistory: CardioFitnessVo2maxData[] = []
      for (let i: number = 0; i < reply.vo2maxHistory.length; i++) {
        nextHistory.push(reply.vo2maxHistory[i])
      }
      this.history = nextHistory

      ToastUtil.show('获取有氧适能数据成功')
      CreekLogger.info('CardioFitnessPage', 'getCardioFitness success')
    }, (code: number, message: string): void => {
      this.loading = false
      this.hasData = false
      this.history = []
      this.statusFailure('获取有氧适能数据失败', code, message)
    })
  }

  /** 设置有氧适能数据 */
  private setCardioFitness(): void {
    if (this.loading) {
      return
    }
    const vo2max: number | null = this.parseValue(this.vo2maxValueText, 10, 1000)
    const fiveKm: number | null = this.parseValue(this.fiveKmText, 10, 60)
    const tenKm: number | null = this.parseValue(this.tenKmText, 20, 120)
    const halfMarathon: number | null = this.parseValue(this.halfMarathonText, 60, 240)
    const marathon: number | null = this.parseValue(this.marathonText, 120, 480)
    if (vo2max === null || fiveKm === null || tenKm === null ||
      halfMarathon === null || marathon === null) {
      ToastUtil.show('请输入有效数值')
      return
    }

    this.loading = true
    const operate = new ProtocolCardioFitnessOperate()
    operate.operate = OperateType.SET
    const best = new CardioFitnessVo2maxData()
    best.level = this.level
    best.vo2maxValue = vo2max as number
    best.unixTime = Math.floor(Date.now() / 1000)
    operate.vo2maxBest = best

    CreekManager.instance.setCardioFitness(operate, (): void => {
      this.loading = false
      this.statusText = '设置有氧适能成功'
      ToastUtil.show('设置有氧适能成功')
    }, (code: number, message: string): void => {
      this.loading = false
      this.statusFailure('设置有氧适能失败', code, message)
    })
  }

  /** 状态提示文本 */
  @State private statusText: string = ''

  /** 统一失败提示 */
  private statusFailure(prefix: string, code: number, message: string): void {
    this.statusText = `${prefix}(${code}): ${message}`
    CreekLogger.error('CardioFitnessPage', `${prefix}: %{public}s`, message)
    ToastUtil.show(this.statusText)
  }

  /** 可点击数据行 */
  @Builder
  ActionRow(label: string, value: string, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .layoutWeight(1)
      Text(value)
        .fontSize(14)
        .fontColor(ColorUtils.PRIMARY_BLUE)
        .margin({ right: 6 })
      Text('›')
        .fontSize(18)
        .fontColor(ColorUtils.TEXT_TERTIARY)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
    .onClick(onClick)
  }

  /** 只读数据行 */
  @Builder
  DataRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .layoutWeight(1)
      Text(value)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.PRIMARY_BLUE)
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  /** 数字输入行 */
  @Builder
  InputRow(label: string, value: string, changed: (value: string) => void) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width(130)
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

  /** VO2Max 设置区域 */
  @Builder
  Vo2MaxSection() {
    Column() {
      Text('VO2Max 设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      this.ActionRow('有氧适能等级', this.levelName(this.level), (): void => {
        this.showLevelPicker()
      })
      this.InputRow('VO2Max值 (×10)', this.vo2maxValueText, (value: string): void => {
        this.vo2maxValueText = value
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 16 })
  }

  /** 运动成绩设置区域 */
  @Builder
  SportScoreSection() {
    Column() {
      Text('运动成绩设置 (分钟)')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')
        .margin({ bottom: 12 })

      this.InputRow('5公里成绩', this.fiveKmText, (value: string): void => {
        this.fiveKmText = value
      })
      this.InputRow('10公里成绩', this.tenKmText, (value: string): void => {
        this.tenKmText = value
      })
      this.InputRow('半程马拉松成绩', this.halfMarathonText, (value: string): void => {
        this.halfMarathonText = value
      })
      this.InputRow('全程马拉松成绩', this.marathonText, (value: string): void => {
        this.marathonText = value
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 16 })
  }

  /** 设备数据显示区域 */
  @Builder
  DataSection() {
    Column() {
      Text(this.hasData ? '获取到设备的数据' : '设备数据')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')
        .margin({ bottom: 12 })

      if (!this.hasData) {
        Text('暂无数据，请点击“获取有氧适能数据”按钮')
          .fontSize(13)
          .fontColor(ColorUtils.TEXT_TERTIARY)
      } else {
        this.DataRow('最佳VO2Max等级', this.levelName(this.deviceLevel))
        this.DataRow('最佳VO2Max值', `${this.deviceVo2maxValue}`)
        this.DataRow('记录时间', this.formatTimestamp(this.deviceTimestamp))
        this.DataRow('预测5公里成绩', `${this.deviceFiveKm} 分钟`)
        this.DataRow('预测10公里成绩', `${this.deviceTenKm} 分钟`)
        this.DataRow('预测半马成绩', `${this.deviceHalfMarathon} 分钟`)
        this.DataRow('预测全马成绩', `${this.deviceMarathon} 分钟`)
        this.DataRow('历史记录数量', `${this.history.length} 条`)
        this.DataRow('功能表', `${this.funcTable}`)

        if (this.history.length > 0) {
          Text('历史记录')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .width('100%')
            .margin({ top: 12, bottom: 6 })

          ForEach(this.history, (item: CardioFitnessVo2maxData, index: number): void => {
            this.DataRow(`${index + 1}. ${item.vo2maxValue} · ${this.levelName(item.level)}`,
              this.formatTimestamp(item.unixTime))
          }, (item: CardioFitnessVo2maxData, index: number): string => `${index}-${item.unixTime}`)
        }
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 16 })
  }

  /** 操作按钮区域 */
  @Builder
  ActionSection() {
    Column() {
      Button('设置有氧适能')
        .fontSize(16)
        .width('100%')
        .height(44)
        .backgroundColor(ColorUtils.PRIMARY_BLUE)
        .fontColor(ColorUtils.WHITE)
        .stateEffect(false)
        .enabled(!this.loading)
        .onClick(() => this.setCardioFitness())

      Button('获取有氧适能数据')
        .fontSize(16)
        .width('100%')
        .height(44)
        .backgroundColor('#ff2e9e5b')
        .fontColor(ColorUtils.WHITE)
        .stateEffect(false)
        .margin({ top: 12 })
        .enabled(!this.loading)
        .onClick(() => this.getCardioFitness())

      if (this.statusText.length > 0) {
        Text(this.statusText)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .margin({ bottom: 32 })
  }

  /** 构建有氧适能页面 */
  build() {
    Column() {
      if (this.loading) {
        Column() {
          LoadingProgress()
            .width(42)
            .height(42)
            .color(ColorUtils.PRIMARY_BLUE)
          Text('处理中...')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            this.Vo2MaxSection()
            this.SportScoreSection()
            this.DataSection()
            this.ActionSection()
          }
          .width('100%')
          .padding(16)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
