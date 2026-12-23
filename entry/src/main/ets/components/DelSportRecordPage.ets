import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { CreekLogger, CreekManager, CreekSportModel, SportRecordResult } from 'mylibrary'

interface SportRecordItem {
  id: number;
  creatTime: string;
  startTime: string;
  sportType: number;
  durations: number;
}

const ALL_SPORT_TYPE: number = 1000

@Component
export default struct DelSportRecordPage {
  @State private startDate: string = ''
  @State private endDate: string = ''
  @State private records: SportRecordItem[] = []
  @State private statusText: string = ''

  aboutToAppear(): void {
    const today: string = this.formatDate(new Date())
    this.startDate = today
    this.endDate = today
    this.loadRecords()
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private formatDate(date: Date): string {
    return `${date.getFullYear()}-${this.pad2(date.getMonth() + 1)}-${this.pad2(date.getDate())}`
  }

  private selectDate(isStart: boolean): void {
    const now: Date = new Date()
    const current: string = isStart ? this.startDate : this.endDate
    const selected: Date = current.length > 0 ? new Date(current.replace(/-/g, '/')) : now
    DatePickerDialog.show({
      start: new Date(now.getFullYear() - 5, now.getMonth(), now.getDate()),
      end: now,
      selected: selected,
      onDateAccept: (value: Date): void => {
        const text: string = this.formatDate(value)
        if (isStart) {
          this.startDate = text
        } else {
          this.endDate = text
        }
      }
    })
  }

  /** 按起止日期查询运动记录（删除前必须先获取） */
  private loadRecords(): void {
    if (this.startDate.length === 0 || this.endDate.length === 0) {
      ToastUtil.show('请选择开始和结束日期')
      return
    }
    if (this.startDate > this.endDate) {
      ToastUtil.show('开始日期不能晚于结束日期')
      return
    }
    this.statusText = '正在查询运动记录...'
    const startTime: string = `${this.startDate}T00:00:00`
    const endTime: string = `${this.endDate}T23:59:59`
    CreekManager.instance.getSportTimeData(startTime, endTime, ALL_SPORT_TYPE,
      (result: SportRecordResult): void => {
        const items: SportRecordItem[] = []
        for (let i: number = 0; i < result.data.length; i++) {
          const item: CreekSportModel = result.data[i]
          items.push({
            id: item.id ?? 0,
            creatTime: item.creatTime ?? '',
            startTime: item.startTime ?? '',
            sportType: item.sportType ?? 0,
            durations: item.durations ?? 0
          })
        }
        this.records = items
        this.statusText = `共 ${items.length} 条运动记录`
        CreekLogger.info('DelSportRecordPage', `getSportTimeData count: %{public}d`, items.length)
      }, (code: number, message: string): void => {
        this.statusText = `查询失败(${code}): ${message}`
        CreekLogger.error('DelSportRecordPage', `getSportTimeData failed: ${code}, %{public}s`, message)
        ToastUtil.show('查询运动记录失败')
      })
  }

  /** 按 id 单独删除一条运动记录，成功后刷新列表 */
  private deleteRecord(id: number): void {
    CreekManager.instance.delSportRecord(id, (result): void => {
      const ok: boolean = result.code === 0
      CreekLogger.info('DelSportRecordPage', `delSportRecord id=${id} code=${result.code}`)
      ToastUtil.show(ok ? '删除成功' : '删除失败')
      if (ok) {
        this.loadRecords()
      }
    }, (code: number, message: string): void => {
      CreekLogger.error('DelSportRecordPage', `delSportRecord id=${id} failed: ${code}, %{public}s`, message)
      ToastUtil.show('删除失败')
    })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Row() {
            Text('开始日期')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Blank()
            Text(this.startDate.length > 0 ? this.startDate : '请选择')
              .fontSize(14)
              .fontColor(ColorUtils.PRIMARY_BLUE)
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .backgroundColor(ColorUtils.SURFACE_LIGHT)
          .borderRadius(10)
          .onClick(() => this.selectDate(true))

          Row() {
            Text('结束日期')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Blank()
            Text(this.endDate.length > 0 ? this.endDate : '请选择')
              .fontSize(14)
              .fontColor(ColorUtils.PRIMARY_BLUE)
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .backgroundColor(ColorUtils.SURFACE_LIGHT)
          .borderRadius(10)
          .margin({ top: 8 })
          .onClick(() => this.selectDate(false))

          Text('查询记录')
            .fontSize(15)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .width('100%')
            .margin({ top: 20 })
            .onClick(() => this.loadRecords())

          if (this.statusText.length > 0) {
            Text(this.statusText)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .width('100%')
              .margin({ top: 12 })
          }

          ForEach(this.records, (item: SportRecordItem): void => {
            Row() {
              Column() {
                Text(`id=${item.id} · ${item.creatTime}`)
                  .fontSize(14)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .alignSelf(ItemAlign.Start)
                Text(`开始: ${item.startTime} · 类型=${item.sportType} · ${item.durations}s`)
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Text('删除')
                .fontSize(13)
                .fontColor(ColorUtils.ERROR_RED)
                .padding({ left: 8, right: 4, top: 6, bottom: 6 })
                .onClick(() => this.deleteRecord(item.id))
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(ColorUtils.SURFACE_MUTED)
            .borderRadius(10)
            .margin({ top: 8 })
          }, (item: SportRecordItem): string =>
            `${item.id}_${item.creatTime}_${item.startTime}_${item.sportType}_${item.durations}`)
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
