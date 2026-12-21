import common from '@ohos.app.ability.common'
import { calendarManager } from '@kit.CalendarKit'
import { CreekLogger, CreekManager } from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { LoadingUtil } from '../utils/LoadingUtil'
import { ToastUtil } from '../utils/ToastUtil'

class CalendarEventItem {
  id: number = 0
  title: string = ''
  start: number = 0
  end: number = 0
  allDay: boolean = false
  location: string = ''
  description: string = ''
}

@Component
export default struct CalendarPage {
  @State permissionGranted: boolean = false
  @State permissionText: string = '未检查日历权限'
  @State configText: string = '未配置日历'
  @State statusText: string = ''
  @State events: CalendarEventItem[] = []
  @State newTitle: string = ''
  @State newStart: string = ''
  @State newEnd: string = ''
  @State newLocation: string = ''
  @State newDescription: string = ''
  private readonly dayMillis: number = 24 * 60 * 60 * 1000

  aboutToAppear(): void {
    this.configureCalendar()
    this.checkPermission(true)
    const now: number = Date.now()
    this.newStart = this.formatDateTime(now + 60 * 60 * 1000)
    this.newEnd = this.formatDateTime(now + 2 * 60 * 60 * 1000)
  }

  /** 数字补零 */
  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  /** 时间戳转本地时间 */
  private formatDateTime(timestamp: number): string {
    const date: Date = new Date(timestamp)
    return `${date.getFullYear()}-${this.pad2(date.getMonth() + 1)}-${this.pad2(date.getDate())} `
      + `${this.pad2(date.getHours())}:${this.pad2(date.getMinutes())}`
  }

  /** 解析本地时间输入，格式 yyyy-MM-dd HH:mm */
  private parseDateTime(text: string): number {
    return new Date(text.trim().replace(' ', 'T')).getTime()
  }

  /** 配置 Flutter 日历同步参数，isSupport 传 1 表示该 demo 默认启用日程同步 */
  private configureCalendar(): void {
    CreekManager.instance.calendarConfig(10, 'CREEK', 1)
    this.configText = '已配置：每 10 分钟检查一次，支持状态已开启'
  }

  /** 检查日历权限 */
  private checkPermission(silent: boolean): void {
    LoadingUtil.show(8000, '检查日历权限...')
    CreekManager.instance.checkCalendarPermission((granted: boolean): void => {
      LoadingUtil.hide()
      this.permissionGranted = granted
      this.permissionText = granted ? '日历权限已授予' : '日历权限未授予'
      if (granted) {
        this.loadSystemEvents()
      } else {
        this.events = []
        if (!silent) {
          ToastUtil.show('请先授予日历权限')
        }
      }
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.permissionText = `检查日历权限失败：${code} ${message}`
      if (!silent) {
        ToastUtil.failure('检查日历权限失败')
      }
    })
  }

  /** 请求日历权限 */
  private requestPermission(): void {
    LoadingUtil.show(8000, '请求日历权限...')
    CreekManager.instance.requestCalendarPermission((granted: boolean): void => {
      LoadingUtil.hide()
      this.permissionGranted = granted
      this.permissionText = granted ? '日历权限已授予' : '日历权限未授予'
      if (granted) {
        ToastUtil.success('日历权限已授予')
        this.loadSystemEvents()
      } else {
        this.events = []
        ToastUtil.show('日历权限未授予')
      }
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.permissionText = `请求日历权限失败：${code} ${message}`
      ToastUtil.failure('请求日历权限失败')
    })
  }

  /** 向应用默认日历添加日程，使用 WRITE_CALENDAR 权限 */
  private async addSystemEvent(): Promise<void> {
    if (!this.permissionGranted) {
      ToastUtil.show('请先授予日历权限')
      return
    }

    const title: string = this.newTitle.trim()
    const start: number = this.parseDateTime(this.newStart)
    const end: number = this.parseDateTime(this.newEnd)
    if (title.length === 0) {
      ToastUtil.show('请输入日程标题')
      return
    }
    if (Number.isNaN(start) || Number.isNaN(end)) {
      ToastUtil.show('时间格式应为 yyyy-MM-dd HH:mm')
      return
    }
    if (end <= start) {
      ToastUtil.show('结束时间必须晚于开始时间')
      return
    }

    LoadingUtil.show(8000, '添加日程...')
    try {
      const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext
      const manager: calendarManager.CalendarManager = calendarManager.getCalendarManager(context)
      const calendar: calendarManager.Calendar = await manager.getCalendar()
      const event: calendarManager.Event = {
        type: calendarManager.EventType.NORMAL,
        title: title,
        startTime: start,
        endTime: end,
        isAllDay: false
      }
      if (this.newLocation.trim().length > 0) {
        event.location = { location: this.newLocation.trim() }
      }
      if (this.newDescription.trim().length > 0) {
        event.description = this.newDescription.trim()
      }
      await calendar.addEvent(event)

      LoadingUtil.hide()
      ToastUtil.success('日程已添加')
      this.statusText = `已添加日程：${title}`
      this.newTitle = ''
      await this.loadSystemEvents()
    } catch (error) {
      LoadingUtil.hide()
      this.statusText = `添加日程失败：${error}`
      CreekLogger.error('CalendarPage', `add system calendar event failed: %{public}s`, `${error}`)
      ToastUtil.failure('添加日程失败')
    }
  }

  /** 读取应用可访问的日历中的近期日程，范围对齐 Flutter 侧：过去 30 天到未来 60 天 */
  private async loadSystemEvents(): Promise<void> {
    if (!this.permissionGranted) {
      ToastUtil.show('请先授予日历权限')
      return
    }

    LoadingUtil.show(8000, '读取系统日程...')
    try {
      const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext
      const manager: calendarManager.CalendarManager = calendarManager.getCalendarManager(context)
      const calendars: calendarManager.Calendar[] = await manager.getAllCalendars()
      const now: number = Date.now()
      const filter: calendarManager.EventFilter = calendarManager.EventFilter.filterByTime(
        now - 30 * this.dayMillis,
        now + 60 * this.dayMillis)

      const result: CalendarEventItem[] = []
      const keys: Set<string> = new Set<string>()
      for (const calendar of calendars) {
        let systemEvents: calendarManager.Event[] = []
        try {
          systemEvents = await calendar.getEvents(filter)
        } catch (error) {
          CreekLogger.warn('CalendarPage', `read calendar ${calendar.id} failed: %{public}s`, `${error}`)
          continue
        }
        for (const event of systemEvents) {
          if (event.endTime < now) {
            continue
          }
          const itemTitle: string = event.title ?? '未命名日程'
          const key: string = `${event.startTime}-${event.endTime}-${itemTitle}-${event.isAllDay ?? false}`
          if (keys.has(key)) {
            continue
          }
          keys.add(key)

          const item: CalendarEventItem = new CalendarEventItem()
          item.id = event.id ?? 0
          item.title = itemTitle
          item.start = event.startTime
          item.end = event.endTime
          item.allDay = event.isAllDay ?? false
          item.location = event.location?.location ?? ''
          item.description = event.description ?? ''
          result.push(item)
        }
      }
      result.sort((a: CalendarEventItem, b: CalendarEventItem): number => a.start - b.start)

      this.events = result
      this.statusText = `读取到 ${result.length} 条当前日程`
      LoadingUtil.hide()
    } catch (error) {
      LoadingUtil.hide()
      this.statusText = `读取系统日程失败：${error}`
      CreekLogger.error('CalendarPage', `read system calendar failed: %{public}s`, `${error}`)
      ToastUtil.failure('读取系统日程失败')
    }
  }

  /** 用户点击同步后触发 Flutter 侧系统日历与设备日程同步 */
  private syncToDevice(): void {
    if (!this.permissionGranted) {
      ToastUtil.show('请先授予日历权限')
      return
    }
    this.configureCalendar()
    CreekManager.instance.syncCalendar()
    this.statusText = '已触发系统日历同步，请查看设备日程变化'
    ToastUtil.success('已触发同步')
  }

  @Builder
  CalendarEventCard(item: CalendarEventItem) {
    Column() {
      Text(item.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      Text(`${this.formatDateTime(item.start)} ~ ${this.formatDateTime(item.end)}${item.allDay ? '（全天）' : ''}`)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width('100%')
        .margin({ top: 4 })

      if (item.location.length > 0) {
        Text(`地点：${item.location}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .width('100%')
          .margin({ top: 4 })
      }

      if (item.description.length > 0) {
        Text(`备注：${item.description}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .width('100%')
          .margin({ top: 4 })
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(10)
    .margin({ bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Column() {
        Text('系统日历同步')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
        Text('创建日程、读取应用可访问日程，并同步到手表设备')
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
            Text(this.permissionText)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Text(this.configText)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .margin({ top: 4 })
            Text(this.statusText.length > 0 ? this.statusText : '尚未添加、读取或同步日程')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(12)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(10)
          .alignItems(HorizontalAlign.Start)

          Row() {
            Button('检查权限')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
              .fontColor(ColorUtils.PRIMARY_BLUE)
              .stateEffect(false)
              .onClick((): void => this.checkPermission(false))
            Button('请求权限')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .margin({ left: 8 })
              .backgroundColor(ColorUtils.SURFACE_MUTED)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .stateEffect(false)
              .onClick((): void => this.requestPermission())
          }
          .width('100%')
          .margin({ top: 12 })

          Text('添加日程')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 18, bottom: 8 })

          TextInput({ text: this.newTitle, placeholder: '日程标题' })
            .width('100%')
            .height(42)
            .backgroundColor(ColorUtils.WHITE)
            .onChange((value: string): void => {
              this.newTitle = value
            })

          Row() {
            TextInput({ text: this.newStart, placeholder: '开始 yyyy-MM-dd HH:mm' })
              .fontSize(13)
              .height(42)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.WHITE)
              .onChange((value: string): void => {
                this.newStart = value
              })
            TextInput({ text: this.newEnd, placeholder: '结束 yyyy-MM-dd HH:mm' })
              .fontSize(13)
              .height(42)
              .layoutWeight(1)
              .margin({ left: 8 })
              .backgroundColor(ColorUtils.WHITE)
              .onChange((value: string): void => {
                this.newEnd = value
              })
          }
          .width('100%')
          .margin({ top: 8 })

          TextInput({ text: this.newLocation, placeholder: '地点（可选）' })
            .width('100%')
            .height(42)
            .margin({ top: 8 })
            .backgroundColor(ColorUtils.WHITE)
            .onChange((value: string): void => {
              this.newLocation = value
            })

          TextInput({ text: this.newDescription, placeholder: '备注（可选）' })
            .width('100%')
            .height(42)
            .margin({ top: 8 })
            .backgroundColor(ColorUtils.WHITE)
            .onChange((value: string): void => {
              this.newDescription = value
            })

          Row() {
            Button('添加日程')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => {
                this.addSystemEvent()
              })
            Button('读取当前日程')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .margin({ left: 8 })
              .backgroundColor(ColorUtils.SURFACE_MUTED)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .stateEffect(false)
              .onClick((): void => {
                this.loadSystemEvents()
              })
            Button('同步到设备')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .margin({ left: 8 })
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => this.syncToDevice())
          }
          .width('100%')
          .margin({ top: 10 })

          Text(`当前日程（${this.events.length}）`)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 18, bottom: 8 })

          if (this.events.length === 0) {
            Text('暂无日程，可先添加日程后重新读取')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .width('100%')
              .padding(16)
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
          } else {
            ForEach(this.events, (item: CalendarEventItem): void => {
              this.CalendarEventCard(item)
            }, (item: CalendarEventItem): string => `${item.id}-${item.start}-${item.end}`)
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 20 })
        .justifyContent(FlexAlign.Start)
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
