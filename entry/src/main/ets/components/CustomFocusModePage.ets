import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { CreekLogger, CreekManager, ProtocolCustomFocusModeItem } from 'mylibrary'
import { CustomFocusStore } from './CustomFocusModeEditPage'

@Component
export default struct CustomFocusModePage {
  @Link pathStack: NavPathStack
  @State private modes: ProtocolCustomFocusModeItem[] = []
  private defaultId: bigint = 0n
  @State private loading: boolean = false
  @State private statusText: string = ''

  /** 页面出现时查询设备中的自定义专注模式 */
  aboutToAppear(): void {
    this.refreshModes()
  }

  /** 查询自定义专注模式 */
  private refreshModes(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.statusText = '正在查询自定义专注模式...'
    CreekManager.instance.getCustomFocusMode((data: Object): void => {
      const reply = data as ProtocolCustomFocusModeInquireReplyCompat
      this.defaultId = reply.defaultFocusModeId
      CustomFocusStore.defaultFocusModeId = reply.defaultFocusModeId
      const items: ProtocolCustomFocusModeItem[] = []
      for (let i: number = 0; i < reply.items.length; i++) {
        items.push(reply.items[i])
      }
      this.modes = items
      this.loading = false
      this.statusText = items.length > 0
        ? `共 ${items.length} 个自定义专注模式`
        : '设备中暂无自定义专注模式'
    }, (code: number, message: string): void => {
      this.loading = false
      this.statusText = `查询失败(${code}): ${message}`
      CreekLogger.error('CustomFocusModePage', `getCustomFocusMode failed: ${code}, %{public}s`, message)
      ToastUtil.show('查询失败')
    })
  }

  /** 获取模式名称 */
  private modeName(item: ProtocolCustomFocusModeItem): string {
    const name: string = CommonUtils.protoBytesToString(item.name)
    return name.length > 0 ? name : `专注模式 ${item.id}`
  }

  /** 时间段摘要 */
  private slotSummary(item: ProtocolCustomFocusModeItem): string {
    if (item.slots.length === 0) {
      return '无时间段'
    }
    if (item.slots.length > 1) {
      return `${item.slots.length} 个时间段`
    }
    const slot = item.slots[0]
    const startHour: string = `${slot.startHour}`.padStart(2, '0')
    const startMinute: string = `${slot.startMinute}`.padStart(2, '0')
    const endHour: string = `${slot.endHour}`.padStart(2, '0')
    const endMinute: string = `${slot.endMinute}`.padStart(2, '0')
    return `${startHour}:${startMinute}-${endHour}:${endMinute}`
  }

  /** 模式类型文本 */
  private modeTypeName(value: number): string {
    const names: string[] = ['睡眠', '勿扰', '会议', '影院', '自定义']
    return value >= 0 && value < names.length ? names[value] : `类型${value}`
  }

  /** 打开新增页面 */
  private openCreate(): void {
    CustomFocusStore.isCreating = true
    CustomFocusStore.editingItem = undefined
    CustomFocusStore.revision++
    this.pathStack.pushPath({ name: 'CustomFocusModeEditPage' })
  }

  /** 打开编辑页面 */
  private openEdit(item: ProtocolCustomFocusModeItem): void {
    CustomFocusStore.isCreating = false
    CustomFocusStore.editingItem = item
    CustomFocusStore.revision++
    this.pathStack.pushPath({ name: 'CustomFocusModeEditPage' })
  }

  /** 模式卡片 */
  @Builder
  ModeCard(item: ProtocolCustomFocusModeItem) {
    Row({ space: 12 }) {
      Column() {
        Text(`${item.icon}`)
          .fontSize(16)
          .fontColor(ColorUtils.WHITE)
          .fontWeight(FontWeight.Bold)
      }
      .width(44)
      .height(44)
      .borderRadius(22)
      .backgroundColor(item.color)
      .justifyContent(FlexAlign.Center)

      Column() {
        Row({ space: 8 }) {
          Text(this.modeName(item))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          if (item.id === this.defaultId) {
            Text('默认')
              .fontSize(10)
              .fontColor(ColorUtils.PRIMARY_BLUE)
              .borderWidth(1)
              .borderColor(ColorUtils.PRIMARY_BLUE)
              .borderRadius(6)
              .padding({ left: 4, right: 4 })
          }
        }
        Text(`ID：${item.id}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 4 })
        Text(`${this.modeTypeName(item.modeType)} · ${this.slotSummary(item)} · 优先级 ${item.priority}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('›')
        .fontSize(20)
        .fontColor(ColorUtils.TEXT_TERTIARY)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .onClick(() => this.openEdit(item))
  }

  /** 构建页面 */
  build() {
    Column() {
      Row() {
        Text(this.statusText)
          .fontSize(13)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .layoutWeight(1)
        Button('刷新')
          .fontSize(13)
          .enabled(!this.loading)
          .onClick(() => this.refreshModes())
      }
      .width('100%')
      .padding({ top: 12, bottom: 12 })

      if (this.loading && this.modes.length === 0) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.modes, (item: ProtocolCustomFocusModeItem): void => {
              this.ModeCard(item)
            }, (item: ProtocolCustomFocusModeItem): string => `${item.id}`)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }

      Button('新增自定义专注模式')
        .fontSize(16)
        .width('100%')
        .height(44)
        .backgroundColor(ColorUtils.PRIMARY_BLUE)
        .fontColor(ColorUtils.WHITE)
        .onClick(() => this.openCreate())
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}

interface ProtocolCustomFocusModeInquireReplyCompat {
  defaultFocusModeId: bigint
  items: ProtocolCustomFocusModeItem[]
}
