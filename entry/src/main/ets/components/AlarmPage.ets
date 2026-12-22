import util from '@ohos.util'
import { collections } from '@kit.ArkTS'
import {
  AlarmType,
  CreekLogger,
  CreekManager,
  DispStatus,
  OperateType,
  ProtocolAlarmOperate,
  ProtocolSetAlarmItem
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { LoadingUtil } from '../utils/LoadingUtil'
import { ToastUtil } from '../utils/ToastUtil'

const WEEK_LABELS: string[] = ['一', '二', '三', '四', '五', '六', '日']

@Observed
class AlarmItem {
  @Track alarmId: number = 0
  @Track dispStatus: number = DispStatus.DISP_ON
  @Track typeValue: number = AlarmType.GET_UP
  @Track hour: number = 8
  @Track minute: number = 0
  @Track switchFlag: boolean = true
  @Track repeat: boolean[] = [false, false, false, false, false, false, false]
  @Track laterRemindSwitchFlag: boolean = false
  @Track laterRemindRepeatTimes: number = 1
  @Track laterRemindMin: number = 5
  @Track vibrateOnOff: boolean = true
  @Track name: string = ''

  timeText(): string {
    return `${this.hour.toString().padStart(2, '0')}:${this.minute.toString().padStart(2, '0')}`
  }

  typeText(): string {
    return this.typeValue === AlarmType.SLEEP ? '睡眠' : '起床'
  }

  repeatText(): string {
    const values: string[] = []
    for (let i: number = 0; i < WEEK_LABELS.length; i++) {
      if (this.repeat[i]) {
        values.push(WEEK_LABELS[i])
      }
    }
    return values.length === 0 ? '不重复' : `周${values.join('、')}`
  }

  laterText(): string {
    return this.laterRemindSwitchFlag
      ? `稍后提醒 ${this.laterRemindMin} 分钟 / ${this.laterRemindRepeatTimes} 次`
      : '稍后提醒关闭'
  }
}

@Extend(Text)
function sectionTitle() {
  .fontSize(15)
  .fontWeight(FontWeight.Medium)
  .fontColor(ColorUtils.TEXT_PRIMARY)
  .margin({ top: 16, bottom: 10 })
}

@Component
export default struct AlarmPage {
  @State alarms: AlarmItem[] = []
  @State current: AlarmItem = new AlarmItem()
  @State editing: boolean = false
  @State editIndex: number = -1
  @State message: string = ''
  @State messageSuccess: boolean = true

  aboutToAppear(): void {
    this.loadAlarms()
  }

  private loadAlarms(): void {
    LoadingUtil.show(8000, '读取闹钟...')
    CreekManager.instance.getAlarmList((items: ProtocolSetAlarmItem[]): void => {
      const list: AlarmItem[] = []
      for (const item of items) {
        list.push(this.fromProto(item))
      }
      this.alarms = list
      LoadingUtil.hide()
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.showMessage(`读取闹钟失败：${code} ${message}`, false)
    })
  }

  private fromProto(item: ProtocolSetAlarmItem): AlarmItem {
    const result = new AlarmItem()
    result.alarmId = item.alarmId
    result.dispStatus = item.dispStatus
    result.typeValue = item.typeValue
    result.hour = item.hour
    result.minute = item.minute
    result.switchFlag = item.switchFlag
    result.laterRemindSwitchFlag = item.laterRemindSwitchFlag
    result.laterRemindRepeatTimes = item.laterRemindRepeatTimes
    result.laterRemindMin = item.laterRemindMin
    result.vibrateOnOff = item.vibrateOnOff
    result.name = this.bytesToString(item.name)
    const repeat: boolean[] = []
    for (let i: number = 0; i < WEEK_LABELS.length; i++) {
      repeat.push(i < item.repeat.length ? item.repeat[i] : false)
    }
    result.repeat = repeat
    return result
  }

  private bytesToString(bytes: collections.Uint8Array): string {
    const data = new Uint8Array(bytes.length)
    for (let i: number = 0; i < bytes.length; i++) {
      data[i] = bytes[i]
    }
    return new util.TextDecoder().decode(data)
  }

  private stringToBytes(text: string): collections.Uint8Array {
    const source = new util.TextEncoder().encodeInto(text)
    const bytes = new collections.Uint8Array(source.length)
    for (let i: number = 0; i < source.length; i++) {
      bytes[i] = source[i]
    }
    return bytes
  }

  private showMessage(text: string, success: boolean): void {
    this.message = text
    this.messageSuccess = success
    ToastUtil.show(text)
  }

  private newAlarm(): void {
    const next = new AlarmItem()
    let maxId = -1
    for (const item of this.alarms) {
      if (item.alarmId > maxId) {
        maxId = item.alarmId
      }
    }
    next.alarmId = maxId + 1
    this.current = next
    this.editIndex = -1
    this.editing = true
    this.message = ''
  }

  private editAlarm(index: number): void {
    const source = this.alarms[index]
    const item = new AlarmItem()
    item.alarmId = source.alarmId
    item.dispStatus = source.dispStatus
    item.typeValue = source.typeValue
    item.hour = source.hour
    item.minute = source.minute
    item.switchFlag = source.switchFlag
    item.repeat = source.repeat.slice()
    item.laterRemindSwitchFlag = source.laterRemindSwitchFlag
    item.laterRemindRepeatTimes = source.laterRemindRepeatTimes
    item.laterRemindMin = source.laterRemindMin
    item.vibrateOnOff = source.vibrateOnOff
    item.name = source.name
    this.current = item
    this.editIndex = index
    this.editing = true
    this.message = ''
  }

  private deleteAlarm(index: number): void {
    const list = this.alarms.slice()
    if (index < 0 || index >= list.length) {
      return
    }
    // 删除闹钟时只提交保留项，被删除的 alarmItem 不能放进 operate.alarmItem
    list.splice(index, 1)
    this.submitAlarms(list, '闹钟已删除')
  }

  private toggleAlarm(index: number, enabled: boolean): void {
    const list = this.alarms.slice()
    if (index < 0 || index >= list.length) {
      return
    }
    list[index].switchFlag = enabled
    this.submitAlarms(list, enabled ? '闹钟已开启' : '闹钟已关闭')
  }

  private saveAlarm(): void {
    if (this.current.name.trim().length === 0) {
      this.showMessage('请输入闹钟名称', false)
      return
    }
    const list = this.alarms.slice()
    const item = new AlarmItem()
    item.alarmId = this.current.alarmId
    item.dispStatus = this.current.dispStatus
    item.typeValue = this.current.typeValue
    item.hour = this.current.hour
    item.minute = this.current.minute
    item.switchFlag = this.current.switchFlag
    item.repeat = this.current.repeat.slice()
    item.laterRemindSwitchFlag = this.current.laterRemindSwitchFlag
    item.laterRemindRepeatTimes = this.current.laterRemindRepeatTimes
    item.laterRemindMin = this.current.laterRemindMin
    item.vibrateOnOff = this.current.vibrateOnOff
    item.name = this.current.name.trim()
    if (this.editIndex >= 0 && this.editIndex < list.length) {
      list[this.editIndex] = item
    } else {
      list.push(item)
    }
    this.submitAlarms(list, this.editIndex >= 0 ? '闹钟已更新' : '闹钟已创建')
  }

  private submitAlarms(list: AlarmItem[], successMessage: string): void {
    if (list.length > 20) {
      this.showMessage('闹钟最多支持 20 个', false)
      return
    }
    const operate = new ProtocolAlarmOperate()
    operate.operate = OperateType.SET
    operate.num = list.length
    for (const source of list) {
      const item = new ProtocolSetAlarmItem()
      item.alarmId = source.alarmId
      item.dispStatus = source.dispStatus
      item.typeValue = source.typeValue
      item.hour = source.hour
      item.minute = source.minute
      item.switchFlag = source.switchFlag
      for (let i: number = 0; i < WEEK_LABELS.length; i++) {
        item.repeat.push(i < source.repeat.length ? source.repeat[i] : false)
      }
      item.laterRemindSwitchFlag = source.laterRemindSwitchFlag
      item.laterRemindRepeatTimes = source.laterRemindRepeatTimes
      item.laterRemindMin = source.laterRemindMin
      item.vibrateOnOff = source.vibrateOnOff
      item.name = this.stringToBytes(source.name)
      operate.alarmItem.push(item)
    }
    LoadingUtil.show(8000, '保存闹钟...')
    CreekManager.instance.setAlarm(operate, (ok: boolean): void => {
      LoadingUtil.hide()
      if (!ok) {
        this.showMessage('保存闹钟失败', false)
        return
      }
      this.showMessage(successMessage, true)
      this.editing = false
      this.editIndex = -1
      this.loadAlarms()
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.showMessage(`保存闹钟失败：${code} ${message}`, false)
    })
  }

  private updateRepeat(index: number): void {
    const repeat = this.current.repeat.slice()
    repeat[index] = !repeat[index]
    this.current.repeat = repeat
  }

  private showTimePicker(): void {
    const selected = new Date(2026, 0, 1, this.current.hour, this.current.minute, 0)
    TimePickerDialog.show({
      selected: selected,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult): void => {
        this.current.hour = value.hour
        this.current.minute = value.minute
      }
    })
  }

  @Builder
  Header() {
    Row() {
      Column() {
        Text('闹钟管理')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
        Text(`${this.alarms.length} 个闹钟`)
          .fontSize(12)
          .fontColor('#DCE8FF')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      if (this.editing) {
        Button('取消')
          .fontSize(13)
          .backgroundColor('#2BFFFFFF')
          .fontColor(ColorUtils.WHITE)
          .stateEffect(false)
          .onClick((): void => {
            this.editing = false
            this.editIndex = -1
          })
      } else {
        Button('新增')
          .fontSize(13)
          .backgroundColor('#FFFFFF')
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .stateEffect(false)
          .onClick((): void => this.newAlarm())
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 16, bottom: 16 })
    .backgroundColor(ColorUtils.PRIMARY_BLUE)
  }

  @Builder
  AlarmCard(item: AlarmItem, index: number) {
    Column() {
      Row() {
        Column() {
          Text(item.timeText())
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(item.switchFlag ? ColorUtils.TEXT_PRIMARY : ColorUtils.TEXT_TERTIARY)
          Text(item.name)
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: item.switchFlag })
          .selectedColor(ColorUtils.PRIMARY_BLUE)
          .onChange((isOn: boolean): void => {
            this.toggleAlarm(index, isOn)
          })
      }
      .width('100%')

      Row() {
        Text(item.typeText())
          .fontSize(11)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
          .borderRadius(4)
        Text(item.repeatText())
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ left: 8 })
      }
      .width('100%')
      .margin({ top: 10 })

      Text(`${item.laterText()}${item.vibrateOnOff ? ' · 震动' : ''}`)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_TERTIARY)
        .width('100%')
        .margin({ top: 6 })

      Row() {
        Button('编辑')
          .fontSize(12)
          .height(32)
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .stateEffect(false)
          .onClick((): void => this.editAlarm(index))
        Button('删除')
          .fontSize(12)
          .height(32)
          .backgroundColor('#FFEBEE')
          .fontColor(ColorUtils.ERROR_RED)
          .margin({ left: 10 })
          .stateEffect(false)
          .onClick((): void => this.deleteAlarm(index))
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 12 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .shadow({ radius: 8, color: '#1A000000', offsetX: 0, offsetY: 2 })
    .margin({ bottom: 12 })
  }

  @Builder
  TimeRow() {
    Row() {
      Column() {
        Text('时间')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        Text('点击选择，24 小时制')
          .fontSize(11)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Row() {
        Text(this.current.timeText())
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.PRIMARY_BLUE)
        Text('›')
          .fontSize(22)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ left: 8 })
      }
      .padding({ left: 16, right: 12, top: 8, bottom: 8 })
      .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
      .borderRadius(10)
      .onClick((): void => this.showTimePicker())
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(12)
  }

  @Builder
  EditForm() {
    Column() {
      Text(this.editIndex >= 0 ? '编辑闹钟' : '新建闹钟')
        .sectionTitle()

      TextInput({ text: this.current.name, placeholder: '请输入闹钟名称' })
        .width('100%')
        .height(44)
        .backgroundColor(ColorUtils.WHITE)
        .onChange((value: string): void => {
          this.current.name = value
        })

      Row() {
        Text('类型')
          .sectionTitle()
          .layoutWeight(1)
        Button(this.current.typeValue === AlarmType.GET_UP ? '起床' : '睡眠')
          .fontSize(13)
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .onClick((): void => {
            this.current.typeValue = this.current.typeValue === AlarmType.GET_UP
              ? AlarmType.SLEEP
              : AlarmType.GET_UP
          })
      }
      .width('100%')

      this.TimeRow()

      Text('重复周期')
        .sectionTitle()
      Scroll() {
        Row() {
          ForEach(WEEK_LABELS, (label: string, index: number): void => {
            Button(`周${label}`)
              .fontSize(12)
              .width(58)
              .height(34)
              .margin({ right: 8 })
              .backgroundColor(this.current.repeat[index] ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
              .fontColor(this.current.repeat[index] ? ColorUtils.WHITE : ColorUtils.TEXT_SECONDARY)
              .stateEffect(false)
              .onClick((): void => this.updateRepeat(index))
          }, (label: string): string => label)
        }
        .width('auto')
      }
      .width('100%')
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)

      Row() {
        Column() {
          Text('稍后提醒')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Text(`${this.current.laterRemindMin} 分钟 / ${this.current.laterRemindRepeatTimes} 次`)
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.current.laterRemindSwitchFlag })
          .selectedColor(ColorUtils.PRIMARY_BLUE)
          .onChange((isOn: boolean): void => {
            this.current.laterRemindSwitchFlag = isOn
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(ColorUtils.WHITE)
      .borderRadius(12)
      .margin({ top: 14 })

      Row() {
        Text('震动')
          .fontSize(14)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.current.vibrateOnOff })
          .selectedColor(ColorUtils.PRIMARY_BLUE)
          .onChange((isOn: boolean): void => {
            this.current.vibrateOnOff = isOn
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(ColorUtils.WHITE)
      .borderRadius(12)
      .margin({ top: 10 })

      Button(this.editIndex >= 0 ? '更新闹钟' : '创建闹钟')
        .width('100%')
        .height(46)
        .fontSize(15)
        .backgroundColor(ColorUtils.PRIMARY_BLUE)
        .fontColor(ColorUtils.WHITE)
        .margin({ top: 20 })
        .onClick((): void => this.saveAlarm())
    }
    .width('100%')
    .padding({ left: 14, right: 14, bottom: 24 })
  }

  build() {
    Column() {
      this.Header()

      if (this.message.length > 0) {
        Row() {
          Text(this.message)
            .fontSize(12)
            .fontColor(this.messageSuccess ? ColorUtils.SUCCESS_GREEN : ColorUtils.ERROR_RED)
        }
        .width('100%')
        .padding(10)
        .backgroundColor(this.messageSuccess ? '#E8F5E9' : '#FFEBEE')
        .borderRadius(8)
        .margin({ top: 12 })
      }

      Scroll() {
        Column() {
          if (this.editing) {
            this.EditForm()
          } else if (this.alarms.length === 0) {
            Column() {
              Text('暂无闹钟')
                .fontSize(16)
                .fontColor(ColorUtils.TEXT_SECONDARY)
              Text('点击右上角“新增”创建闹钟')
                .fontSize(12)
                .fontColor(ColorUtils.TEXT_TERTIARY)
                .margin({ top: 8 })
            }
            .width('100%')
            .padding(40)
          } else {
            Column() {
              ForEach(this.alarms, (item: AlarmItem, index: number): void => {
                this.AlarmCard(item, index)
              }, (item: AlarmItem): string => `${item.alarmId}_${item.name}_${item.hour}_${item.minute}`)
            }
            .width('100%')
            .padding({ left: 14, right: 14, top: 14 })
          }
        }
        .width('100%')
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
