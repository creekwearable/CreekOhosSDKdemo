import { CreekManager, SyncType } from 'mylibrary';
import { ColorUtils } from '../utils/ColorUtils';

interface SyncOption {
  label: string
  type: SyncType | null
}

@Component
export default struct SyncPage {
  @State private selectedIndex: number = 0
  @State private syncing: boolean = false
  @State private progress: number = 0
  @State private statusText: string = '空闲'
  @State private currentTask: string = '未开始'
  @State private logs: string[] = []
  private scroller: Scroller = new Scroller()
  private options: SyncOption[] = [
    { label: '全部健康数据', type: null },
    { label: '心率', type: SyncType.SYNC_HEART_RATE },
    { label: '压力', type: SyncType.SYNC_STRESS },
    { label: '血氧', type: SyncType.SYNC_SPO2 },
    { label: '睡眠', type: SyncType.SYNC_SLEEP },
    { label: '运动', type: SyncType.SYNC_WORKOUT },
    { label: '活动', type: SyncType.SYNC_ACTIVITY },
    { label: '游泳', type: SyncType.SYNC_SWIMMING },
    { label: 'HRV', type: SyncType.SYNC_HRV },
    { label: '噪音', type: SyncType.SYNC_NOISE },
    { label: '身体能量', type: SyncType.SYNC_BODY_ENERGY },
    { label: '呼吸率', type: SyncType.SYNC_RESPIRATORY_RATE },
    { label: '体温', type: SyncType.SYNC_BODY_TEMPERATURE },
    { label: 'PSP 睡眠', type: SyncType.SYNC_PSP_SLEEP },
    { label: 'AF', type: SyncType.SYNC_af },
    { label: 'PPG AF', type: SyncType.SYNC_ppg_af },
    { label: '核心体温', type: SyncType.SYNC_CORE_TEMPERATURE },
    { label: 'SECOND_SPO2', type: SyncType.SYNC_SECOND_SPO2 },
    { label: '活动等级', type: SyncType.SYNC_ACTIVITY_LEVEL },
    { label: 'EDA', type: SyncType.SYNC_EDA_STRESS },
    { label: 'THERMAL_STRESS', type: SyncType.SYNC_THERMAL_STRESS },
    { label: 'Effort', type: SyncType.SYNC_EFFORT },
    { label: 'Recover', type: SyncType.SYNC_RECOVER_RAWDATA },
    { label: '自定义训练', type: SyncType.SYNC_CUSTOMER_TRAINING }
  ]

  private selectOptions(): SelectOption[] {
    return this.options.map((item: SyncOption): SelectOption => {
      return { value: item.label }
    })
  }

  private selectedLabel(): string {
    return this.options[this.selectedIndex].label
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private now(): string {
    const date: Date = new Date()
    return `${this.pad2(date.getHours())}:${this.pad2(date.getMinutes())}:${this.pad2(date.getSeconds())}`
  }

  private appendLog(message: string): void {
    const next = this.logs.slice()
    next.push(`[${this.now()}] ${message}`)
    if (next.length > 200) {
      next.splice(0, next.length - 200)
    }
    this.logs = next
    setTimeout((): void => {
      this.scroller.scrollEdge(Edge.Bottom)
    }, 30)
  }

  private finishSuccess(): void {
    this.syncing = false
    this.progress = 100
    this.statusText = '同步完成'
    this.appendLog(`${this.currentTask} 同步完成`)
  }

  private finishFailure(code: number, message: string): void {
    this.syncing = false
    this.statusText = '同步失败'
    this.appendLog(`同步失败，code=${code}，message=${message}`)
  }

  private handleProgress(value: number): void {
    if (!this.syncing) {
      return
    }
    const current: number = Math.max(0, Math.min(100, Math.round(value)))
    if (current === this.progress) {
      return
    }
    this.progress = current
    this.appendLog(`${this.currentTask} 同步进度 ${current}%`)
  }

  private startSync(): void {
    if (this.syncing) {
      return
    }
    const option = this.options[this.selectedIndex]
    this.syncing = true
    this.progress = 0
    this.statusText = '同步中'
    this.currentTask = option.label
    this.logs = []
    this.appendLog(`开始同步：${option.label}`)

    const success: (ok: boolean) => void = (ok: boolean): void => {
      if (ok) {
        this.finishSuccess()
      }
    }
    const failure: (code: number, message: string) => void = (code: number, message: string): void => {
      this.finishFailure(code, message)
    }
    const progress: (value: number) => void = (value: number): void => {
      this.handleProgress(value)
    }

    if (option.type === null) {
      CreekManager.instance.sync(success, failure, progress)
    } else {
      CreekManager.instance.syncHealthType(option.type, success, failure, progress)
    }
  }

  private clearLogs(): void {
    this.logs = []
    this.appendLog('日志已清空')
  }

  private statusColor(): string {
    if (this.statusText === '同步完成') {
      return ColorUtils.SUCCESS_GREEN
    }
    if (this.statusText === '同步失败') {
      return ColorUtils.ERROR_RED
    }
    if (this.statusText === '同步中') {
      return ColorUtils.PRIMARY_BLUE
    }
    return ColorUtils.TEXT_SECONDARY
  }

  build() {
    Column() {
      Column() {

        Column() {
          Text('同步类型')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .width('100%')
            .margin({ bottom: 10 })
          Select(this.selectOptions())
            .selected(this.selectedIndex)
            .value(this.selectedLabel())
            .enabled(!this.syncing)

            .width('100%')
            .height(42)
            .onSelect((index: number): void => {
              this.selectedIndex = index
            })
          Row() {
            Button(this.syncing ? '同步中...' : '开始同步')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .enabled(!this.syncing)
              .onClick((): void => this.startSync())
            Button('清空日志')
              .fontSize(14)
              .width(100)
              .height(40)
              .margin({ left: 12 })
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .onClick((): void => this.clearLogs())
          }
          .width('100%')
          .margin({ top: 16 })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(14)
        .margin({ bottom: 12 })

        Column() {
          Row() {
            Row() {
              Circle()
                .width(8)
                .height(8)
                .fill(this.statusColor())
              Text(this.statusText)
                .fontSize(13)
                .fontColor(this.statusColor())
                .margin({ left: 8 })
            }

            Text(`${this.progress}%`)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_PRIMARY)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)

          Text(this.currentTask)
            .fontSize(12)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .width('100%')
            .margin({ top: 8, bottom: 10 })

          Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
            .width('100%')
            .height(8)
            .color(ColorUtils.PRIMARY_BLUE)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(14)
        .margin({ bottom: 12 })

        Column() {
          Row() {
            Text('同步日志')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Text(`${this.logs.length} 条`)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .margin({ bottom: 10 })

          Scroll(this.scroller) {
            Column() {
              ForEach(this.logs, (line: string): void => {
                Text(line)
                  .fontSize(12)
                  .fontColor(ColorUtils.TEXT_ON_DARK_SECONDARY)
                  .fontFamily('monospace')
                  .width('100%')
                  .padding({ bottom: 6 })
                  .textAlign(TextAlign.Start)
              }, (line: string): string => line)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Start)
            .padding(4)
          }
          .width('100%')
          .align(Alignment.TopStart)
          .layoutWeight(1)
          .backgroundColor(ColorUtils.HEADER_DARK)
          .borderRadius(12)
          .padding(12)
        }
        .width('100%')
        .layoutWeight(1)
        .padding(16)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(14)
      }
      .width('100%')
      .height('100%')
      .padding(16)
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
    }
  }
}
