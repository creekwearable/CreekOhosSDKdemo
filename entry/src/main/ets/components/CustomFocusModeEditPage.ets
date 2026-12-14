import { collections } from '@kit.ArkTS'
import util from '@ohos.util'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { LoadingUtil } from '../utils/LoadingUtil'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CustomFocusAppScopeType,
  CustomFocusConflictPolicyType,
  CustomFocusContact,
  CustomFocusContactScopeType,
  CustomFocusModeFlags,
  CustomFocusOperateType,
  CustomFocusTimeSlot,
  CreekLogger,
  CreekManager,
  FocusModeType,
  MessageRemindType,
  ProtocolCustomFocusModeItem,
  ProtocolCustomFocusModeOperate
} from 'mylibrary'

/** 编辑页共享数据，避免通过导航参数传递 protobuf 对象 */
export class CustomFocusStore {
  static editingItem: ProtocolCustomFocusModeItem | undefined = undefined
  static isCreating: boolean = true
  static defaultFocusModeId: bigint = 0n
  static revision: number = 0
}

interface SlotDraft {
  enabled: boolean
  startHour: number
  startMinute: number
  endHour: number
  endMinute: number
  repeat: number
  repeatDays: boolean[]
}

interface ContactDraft {
  name: string
  phone: string
}

interface MessageOption {
  name: string
  value: number
}

@Component
export default struct CustomFocusModeEditPage {
  @Link pathStack: NavPathStack
  @Prop @Watch('onRevisionChanged') revision: number = 0
  @State private statusText: string = ''
  @State private isCreating: boolean = true
  @State private modeIdText: string = ''
  private modeId: bigint = 0n
  @State private nameText: string = '工作'
  @State private icon: number = 1
  @State private color: number = 0xff4a90e2
  @State private priority: number = 1
  @State private modeType: number = FocusModeType.FOUS_CUSTOM
  @State private setAsDefault: boolean = false
  @State private slots: SlotDraft[] = []
  @State private brightnessPercent: number = 60
  @State private timeout: number = 15
  @State private conflictPolicy: number = CustomFocusConflictPolicyType.CONFLICT_POLICY_DISCARD
  @State private contactScope: number = CustomFocusContactScopeType.CONTACT_SCOPE_EVERYONE
  @State private appScope: number = CustomFocusAppScopeType.APP_SCOPE_ALL
  @State private contacts: ContactDraft[] = []
  @State private allowedApps: number[] = [MessageRemindType.SMS, MessageRemindType.Email]
  @State private silentMode: boolean = false
  @State private aod: boolean = false
  @State private wifi: boolean = true
  @State private btCalling: boolean = true
  @State private powerSaving: boolean = false
  @State private raiseToWake: boolean = true
  @State private contactName: string = ''
  @State private contactPhone: string = ''
  @State private showMessagePicker: boolean = false
  @State private messageQuery: string = ''
  @State private confirmDelete: boolean = false
  private readonly iconOptions: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
  private readonly colorOptions: number[] = [
    0xff4a90e2, 0xff50e3c2, 0xff7ed321, 0xfff8e71c, 0xfff5a623,
    0xffd0021b, 0xffbd10e0, 0xff9013fe, 0xff8b572a, 0xff4a4a4a
  ]
  private readonly timeoutOptions: number[] = [5, 10, 15, 30, 60]
  private readonly priorityOptions: number[] = [0, 1, 2, 3, 4, 5]
  private readonly weekdays: string[] = ['一', '二', '三', '四', '五', '六', '日']
  private readonly repeatLabels: string[] = ['不重复', '每天', '工作日（周一至周五）', '休息日（周六至周日）', '自定义']
  private readonly messageOptions: MessageOption[] = [
    { name: 'SMS', value: MessageRemindType.SMS },
    { name: 'Email', value: MessageRemindType.Email },
    { name: 'Calendar', value: MessageRemindType.Calendar },
    { name: 'Missed_Call', value: MessageRemindType.Missed_Call },
    { name: 'Facebook', value: MessageRemindType.Facebook },
    { name: 'Twitter', value: MessageRemindType.Twitter },
    { name: 'Instagram', value: MessageRemindType.Instagram },
    { name: 'Snapchat', value: MessageRemindType.Snapchat },
    { name: 'Whatsapp', value: MessageRemindType.Whatsapp },
    { name: 'Line', value: MessageRemindType.Line },
    { name: 'Tiktok', value: MessageRemindType.Tiktok },
    { name: 'Skype', value: MessageRemindType.Skype },
    { name: 'Wechat', value: MessageRemindType.Wechat },
    { name: 'Microsoft_Teams', value: MessageRemindType.Microsoft_Teams },
    { name: 'Telegram_Messenger', value: MessageRemindType.Telegram_Messenger },
    { name: 'Messenger', value: MessageRemindType.Messenger },
    { name: 'LinkedIn', value: MessageRemindType.LinkedIn },
    { name: 'Gmail', value: MessageRemindType.Gmail },
    { name: 'Microsoft_Outlook', value: MessageRemindType.Microsoft_Outlook },
    { name: 'Google_Chat', value: MessageRemindType.Google_Chat },
    { name: 'QQ', value: MessageRemindType.QQ },
    { name: 'Youtube', value: MessageRemindType.Youtube }
  ]

  /** 页面出现时加载草稿 */
  aboutToAppear(): void {
    this.loadDraft()
  }

  /** 共享数据变化时重新加载草稿 */
  onRevisionChanged(): void {
    this.loadDraft()
  }

  /** UTF-8 字符串转协议字节 */
  private utf8ToBytes(text: string): collections.Uint8Array {
    const source = new util.TextEncoder().encodeInto(text)
    const bytes = new collections.Uint8Array(source.length)
    for (let i: number = 0; i < source.length; i++) {
      bytes[i] = source[i]
    }
    return bytes
  }

  /** 协议字节转 UTF-8 字符串 */
  private bytesToText(bytes: collections.Uint8Array): string {
    const data = new Uint8Array(bytes.length)
    for (let i: number = 0; i < bytes.length; i++) {
      data[i] = bytes[i]
    }
    return new util.TextDecoder().decode(data)
  }

  /** 生成 64 位 ID */
  private generateId(): bigint {
    const timestamp: bigint = BigInt(Date.now()) & 0x1ffffffffffn
    const random: bigint = BigInt(Math.floor(Math.random() * 0x400000))
    return (timestamp << 22n) | random
  }

  /** 设置模式 ID 及展示文本 */
  private setModeId(id: bigint): void {
    this.modeId = id
    this.modeIdText = `${id}`
  }

  /** 创建默认时间段 */
  private defaultSlot(): SlotDraft {
    return {
      enabled: true,
      startHour: 9,
      startMinute: 0,
      endHour: 18,
      endMinute: 0,
      repeat: 2,
      repeatDays: [false, false, false, false, false, false, false]
    }
  }

  /** 应用预设重复日期 */
  private applyRepeatDays(repeat: number): boolean[] {
    const days: boolean[] = []
    for (let i: number = 0; i < 7; i++) {
      if (repeat === 1) {
        days.push(true)
      } else if (repeat === 2) {
        days.push(i < 5)
      } else if (repeat === 3) {
        days.push(i >= 5)
      } else {
        days.push(false)
      }
    }
    return days
  }

  /** 加载新增/编辑草稿 */
  private loadDraft(): void {
    const item = CustomFocusStore.editingItem
    this.isCreating = CustomFocusStore.isCreating
    this.statusText = ''
    this.confirmDelete = false
    this.showMessagePicker = false
    if (item === undefined) {
      this.setModeId(this.generateId())
      this.nameText = '工作'
      this.icon = 1
      this.color = this.colorOptions[0]
      this.priority = 1
      this.modeType = FocusModeType.FOUS_CUSTOM
      this.setAsDefault = false
      this.slots = [this.defaultSlot()]
      this.applySlotRepeat(0, 2)
      this.brightnessPercent = 60
      this.timeout = 15
      this.conflictPolicy = CustomFocusConflictPolicyType.CONFLICT_POLICY_DISCARD
      this.contactScope = CustomFocusContactScopeType.CONTACT_SCOPE_EVERYONE
      this.appScope = CustomFocusAppScopeType.APP_SCOPE_ALL
      this.contacts = []
      this.allowedApps = [MessageRemindType.SMS, MessageRemindType.Email]
      this.silentMode = false
      this.aod = false
      this.wifi = true
      this.btCalling = true
      this.powerSaving = false
      this.raiseToWake = true
      return
    }

    this.setModeId(item.id)
    this.nameText = this.bytesToText(item.name)
    this.icon = this.iconOptions.indexOf(item.icon) >= 0 ? item.icon : 1
    this.color = this.colorOptions.indexOf(item.color) >= 0 ? item.color : this.colorOptions[0]
    this.priority = item.priority >= 0 && item.priority <= 5 ? item.priority : 1
    this.modeType = item.modeType
    this.setAsDefault = item.id === CustomFocusStore.defaultFocusModeId
    const slots: SlotDraft[] = []
    for (let i: number = 0; i < item.slots.length; i++) {
      const source = item.slots[i]
      const days: boolean[] = []
      for (let d: number = 0; d < 7; d++) {
        days.push(d < source.repeatDays.length ? source.repeatDays[d] : false)
      }
      slots.push({
        enabled: source.switchFlag,
        startHour: source.startHour,
        startMinute: source.startMinute,
        endHour: source.endHour,
        endMinute: source.endMinute,
        repeat: source.repeat >= 0 && source.repeat <= 4 ? source.repeat : 4,
        repeatDays: days
      })
    }
    this.slots = slots.length > 0 ? slots : [this.defaultSlot()]
    this.brightnessPercent = Math.max(0, Math.min(100, item.brightnessPercent))
    this.timeout = this.timeoutOptions.indexOf(item.screenTimeoutSec) >= 0
      ? item.screenTimeoutSec : 15
    this.conflictPolicy = item.conflictPolicy
    this.contactScope = item.contactScope
    this.appScope = item.appScope
    const contacts: ContactDraft[] = []
    for (let i: number = 0; i < item.contacts.length; i++) {
      contacts.push({
        name: this.bytesToText(item.contacts[i].contactName),
        phone: this.bytesToText(item.contacts[i].phoneNumber)
      })
    }
    this.contacts = contacts
    const apps: number[] = []
    for (let i: number = 0; i < item.allowedApps.length; i++) {
      if (item.allowedApps[i] !== MessageRemindType.NULL) {
        apps.push(item.allowedApps[i])
      }
    }
    this.allowedApps = apps
    if (item.modeFlags !== undefined) {
      this.silentMode = item.modeFlags.silentModeFlag
      this.aod = item.modeFlags.aodFlag
      this.wifi = item.modeFlags.wifiFlag
      this.btCalling = item.modeFlags.btCallingFlag
      this.powerSaving = item.modeFlags.powerSavingFlag
      this.raiseToWake = item.modeFlags.raiseToWakeFlag
    }
  }

  /** 通用选择器 */
  private showPicker(title: string, labels: string[], selected: number,
    onAccept: (index: number) => void): void {
    TextPickerDialog.show({
      range: labels,
      selected: Math.max(0, selected),
      onAccept: (result: TextPickerResult): void => {
        const index: number = result.index as number
        if (index >= 0 && index < labels.length) {
          onAccept(index)
        }
      }
    })
  }

  /** 修改时间段 */
  private updateSlot(index: number, updater: (slot: SlotDraft) => void): void {
    const next: SlotDraft[] = this.slots.slice()
    const slot: SlotDraft = {
      enabled: next[index].enabled,
      startHour: next[index].startHour,
      startMinute: next[index].startMinute,
      endHour: next[index].endHour,
      endMinute: next[index].endMinute,
      repeat: next[index].repeat,
      repeatDays: next[index].repeatDays.slice()
    }
    updater(slot)
    next[index] = slot
    this.slots = next
  }

  /** 设置重复规则 */
  private applySlotRepeat(index: number, repeat: number): void {
    this.updateSlot(index, (slot: SlotDraft): void => {
      slot.repeat = repeat
      slot.repeatDays = this.applyRepeatDays(repeat)
    })
  }

  /** 选择时间 */
  private selectSlotTime(index: number, isStart: boolean): void {
    const slot: SlotDraft = this.slots[index]
    const hour: number = isStart ? slot.startHour : slot.endHour
    const minute: number = isStart ? slot.startMinute : slot.endMinute
    TimePickerDialog.show({
      selected: new Date(2026, 0, 1, hour, minute, 0),
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult): void => {
        this.updateSlot(index, (target: SlotDraft): void => {
          if (isStart) {
            target.startHour = value.hour
            target.startMinute = value.minute
          } else {
            target.endHour = value.hour
            target.endMinute = value.minute
          }
        })
      }
    })
  }

  /** 添加联系人 */
  private addContact(): void {
    const name: string = this.contactName.trim()
    const phone: string = this.contactPhone.trim()
    if (name.length === 0 || phone.length === 0) {
      ToastUtil.show('请输入联系人姓名和号码')
      return
    }
    const next: ContactDraft[] = this.contacts.slice()
    next.push({ name: name, phone: phone })
    this.contacts = next
    this.contactName = ''
    this.contactPhone = ''
  }

  /** 过滤消息类型 */
  private filteredMessageOptions(): MessageOption[] {
    const query: string = this.messageQuery.trim().toLowerCase()
    if (query.length === 0) {
      return this.messageOptions
    }
    return this.messageOptions.filter((option: MessageOption): boolean =>
      option.name.toLowerCase().includes(query))
  }

  /** 切换消息类型 */
  private toggleApp(value: number): void {
    const next: number[] = this.allowedApps.slice()
    const index: number = next.indexOf(value)
    if (index >= 0) {
      next.splice(index, 1)
    } else {
      next.push(value)
    }
    this.allowedApps = next
  }

  /** 保存模式 */
  private saveMode(): void {
    if (this.nameText.trim().length === 0) {
      ToastUtil.show('请输入模式名称')
      return
    }
    if (this.contactScope === CustomFocusContactScopeType.CONTACT_SCOPE_CUSTOM &&
      this.contacts.length === 0) {
      ToastUtil.show('自定义联系人范围下请至少选择一个联系人')
      return
    }
    if (this.appScope === CustomFocusAppScopeType.FOCUS_APP_SCOPE_CUSTOM &&
      this.allowedApps.length === 0) {
      ToastUtil.show('自定义应用范围下请至少选择一种消息类型')
      return
    }

    LoadingUtil.show(0, '正在保存...')
    const item = new ProtocolCustomFocusModeItem()
    item.id = this.modeId
    item.name = this.utf8ToBytes(this.nameText.trim())
    item.icon = this.icon
    item.color = this.color
    item.contactScope = this.contactScope
    item.appScope = this.appScope
    item.brightnessPercent = this.brightnessPercent
    item.screenTimeoutSec = this.timeout
    item.conflictPolicy = this.conflictPolicy
    item.modeType = this.modeType
    item.priority = this.priority

    for (const draft of this.slots) {
      const slot = new CustomFocusTimeSlot()
      slot.switchFlag = draft.enabled
      slot.startHour = draft.startHour
      slot.startMinute = draft.startMinute
      slot.endHour = draft.endHour
      slot.endMinute = draft.endMinute
      slot.repeat = draft.repeat
      for (const day of draft.repeatDays) {
        slot.repeatDays.push(day)
      }
      item.slots.push(slot)
    }

    if (this.contactScope === CustomFocusContactScopeType.CONTACT_SCOPE_CUSTOM) {
      for (const draft of this.contacts) {
        const contact = new CustomFocusContact()
        contact.contactName = this.utf8ToBytes(draft.name)
        contact.phoneNumber = this.utf8ToBytes(draft.phone)
        item.contacts.push(contact)
      }
    }
    if (this.appScope === CustomFocusAppScopeType.FOCUS_APP_SCOPE_CUSTOM) {
      for (const app of this.allowedApps) {
        item.allowedApps.push(app)
      }
    }

    const flags = new CustomFocusModeFlags()
    flags.silentModeFlag = this.silentMode
    flags.aodFlag = this.aod
    flags.wifiFlag = this.wifi
    flags.btCallingFlag = this.btCalling
    flags.powerSavingFlag = this.powerSaving
    flags.raiseToWakeFlag = this.raiseToWake
    item.modeFlags = flags

    const operate = new ProtocolCustomFocusModeOperate()
    operate.operate = CustomFocusOperateType.CUSTOM_FOCUS_OPERATE_UPSERT
    if (this.setAsDefault) {
      operate.defaultFocusModeId = this.modeId
    }
    operate.items.push(item)

    CreekManager.instance.upsertCustomFocusMode(operate, (): void => {
      LoadingUtil.hide()
      CustomFocusStore.editingItem = item
      CustomFocusStore.defaultFocusModeId = this.setAsDefault
        ? this.modeId : CustomFocusStore.defaultFocusModeId
      CustomFocusStore.revision++
      ToastUtil.show('保存成功')
      this.pathStack.pop()
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.statusText = `保存失败(${code}): ${message}`
      CreekLogger.error('CustomFocusModeEditPage', `upsert failed: ${code}, %{public}s`, message)
      ToastUtil.show('保存失败')
    })
  }

  /** 删除模式 */
  private deleteMode(): void {
    if (!this.confirmDelete) {
      this.confirmDelete = true
      this.statusText = '再次点击“删除此专注模式”确认删除'
      return
    }
    LoadingUtil.show(0, '正在删除...')
    CreekManager.instance.deleteCustomFocusMode([this.modeId], (): void => {
      LoadingUtil.hide()
      CustomFocusStore.editingItem = undefined
      CustomFocusStore.revision++
      ToastUtil.show('删除成功')
      this.pathStack.pop()
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.statusText = `删除失败(${code}): ${message}`
      CreekLogger.error('CustomFocusModeEditPage', `delete failed: ${code}, %{public}s`, message)
      ToastUtil.show('删除失败')
    })
  }

  /** 分区标题 */
  @Builder
  SectionTitle(title: string) {
    Text(title)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .fontColor(ColorUtils.TEXT_PRIMARY)
      .width('100%')
      .margin({ top: 16, bottom: 8 })
  }

  /** 选择行 */
  @Builder
  PickerRow(label: string, value: string, onClick: () => void) {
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
    .padding({ top: 12, bottom: 12 })
    .onClick(onClick)
  }

  /** 开关行 */
  @Builder
  SwitchRow(label: string, checked: boolean, changed: (value: boolean) => void) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: checked })
        .onChange((value: boolean): void => {
          changed(value)
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  /** 构建编辑页面 */
  build() {
    Column() {
      Scroll() {
        Column() {
          this.SectionTitle('基础信息')

          Row() {
            Text(`64 位模式 ID：${this.modeIdText}`)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .layoutWeight(1)
            if (this.isCreating) {
              Button('重新生成')
                .fontSize(12)
                .onClick(() => {
                  this.setModeId(this.generateId())
                })
            }
          }
          .width('100%')
          .padding({ top: 8, bottom: 8 })

          TextInput({ text: this.nameText, placeholder: '模式名称' })
            .width('100%')
            .height(42)
            .backgroundColor(ColorUtils.WHITE)
            .onChange((value: string): void => {
              this.nameText = value
            })

          this.PickerRow('图标编号', `图标 ${this.icon}`, (): void => {
            this.showPicker('图标编号', this.iconOptions.map((v: number): string => `${v}`),
              this.iconOptions.indexOf(this.icon), (index: number): void => {
                this.icon = this.iconOptions[index]
              })
          })
          this.PickerRow('优先级', `${this.priority}`, (): void => {
            this.showPicker('优先级', this.priorityOptions.map((v: number): string => `${v}`),
              this.priorityOptions.indexOf(this.priority), (index: number): void => {
                this.priority = this.priorityOptions[index]
              })
          })
          this.PickerRow('模式类型', this.modeTypeName(this.modeType), (): void => {
            this.showPicker('模式类型', this.modeTypeLabels, this.modeType, (index: number): void => {
              this.modeType = index
            })
          })

          this.SectionTitle('主题颜色')
          Row({ space: 10 }) {
            ForEach(this.colorOptions, (color: number): void => {
              Column()
                .width(36)
                .height(36)
                .borderRadius(18)
                .backgroundColor(color)
                .borderWidth(color === this.color ? 3 : 1)
                .borderColor(color === this.color ? ColorUtils.TEXT_PRIMARY : ColorUtils.WHITE)
                .onClick(() => {
                  this.color = color
                })
            }, (color: number): string => `${color}`)
          }
          .width('100%')
          this.SwitchRow('保存时设为默认专注模式', this.setAsDefault, (value: boolean): void => {
            this.setAsDefault = value
          })

          this.SectionTitle('时间段')
          ForEach(this.slots, (slot: SlotDraft, index: number): void => {
            Column() {
              Row() {
                Text(`时间段 ${index + 1}`)
                  .fontSize(14)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: slot.enabled })
                  .onChange((value: boolean): void => {
                    this.updateSlot(index, (target: SlotDraft): void => {
                      target.enabled = value
                    })
                  })
                Text('删除')
                  .fontSize(13)
                  .fontColor('#ffff3b3b')
                  .margin({ left: 10 })
                  .onClick(() => {
                    const next: SlotDraft[] = this.slots.slice()
                    next.splice(index, 1)
                    this.slots = next
                  })
              }
              .width('100%')

              Row({ space: 8 }) {
                Button(`开始 ${this.two(slot.startHour)}:${this.two(slot.startMinute)}`)
                  .fontSize(12)
                  .layoutWeight(1)
                  .onClick(() => this.selectSlotTime(index, true))
                Button(`结束 ${this.two(slot.endHour)}:${this.two(slot.endMinute)}`)
                  .fontSize(12)
                  .layoutWeight(1)
                  .onClick(() => this.selectSlotTime(index, false))
              }
              .width('100%')
              .margin({ top: 8 })

              this.PickerRow('重复规则', this.repeatLabels[slot.repeat], (): void => {
                this.showPicker('重复规则', this.repeatLabels, slot.repeat, (selected: number): void => {
                  this.applySlotRepeat(index, selected)
                })
              })

              Row({ space: 6 }) {
                ForEach(this.weekdays, (day: string, dayIndex: number): void => {
                  Text(day)
                    .fontSize(12)
                    .fontColor(slot.repeatDays[dayIndex] ? ColorUtils.WHITE : ColorUtils.TEXT_SECONDARY)
                    .backgroundColor(slot.repeatDays[dayIndex] ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_LIGHT)
                    .borderRadius(6)
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .onClick(() => {
                      if (slot.repeat === 4) {
                        this.updateSlot(index, (target: SlotDraft): void => {
                          target.repeatDays[dayIndex] = !target.repeatDays[dayIndex]
                        })
                      }
                    })
                }, (day: string, dayIndex: number): string =>
                  `${dayIndex}-${day}-${slot.repeatDays[dayIndex] ? 1 : 0}`)
              }
              .width('100%')
              .margin({ top: 6 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor(ColorUtils.WHITE)
            .borderRadius(12)
            .margin({ bottom: 10 })
          }, (slot: SlotDraft, index: number): string =>
            `${index}-${slot.repeat}-${slot.repeatDays.join(',')}`)

          Button('添加时间段')
            .fontSize(14)
            .width('100%')
            .onClick(() => {
              const next: SlotDraft[] = this.slots.slice()
              next.push(this.defaultSlot())
              this.slots = next
            })

          this.SectionTitle('显示设置')
          Text(`亮度：${this.brightnessPercent}%`)
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Slider({ value: this.brightnessPercent, min: 0, max: 100, step: 5 })
            .width('100%')
            .onChange((value: number): void => {
              this.brightnessPercent = Math.round(value)
            })

          Text('息屏时间')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .margin({ top: 8 })
          Row({ space: 8 }) {
            ForEach(this.timeoutOptions, (value: number): void => {
              Text(`${value} 秒`)
                .fontSize(12)
                .fontColor(value === this.timeout ? ColorUtils.WHITE : ColorUtils.TEXT_SECONDARY)
                .backgroundColor(value === this.timeout ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_LIGHT)
                .borderRadius(6)
                .padding({ left: 6, right: 6, top: 4, bottom: 4 })
                .onClick(() => {
                  this.timeout = value
                })
            }, (value: number): string => `${value}`)
          }
          .width('100%')

          this.PickerRow('冲突策略', this.conflictPolicyName(this.conflictPolicy), (): void => {
            this.showPicker('冲突策略', this.conflictPolicyLabels, this.conflictPolicy,
              (index: number): void => {
                this.conflictPolicy = index
              })
          })

          this.SectionTitle('联系人')
          this.PickerRow('联系人范围', this.contactScopeName(this.contactScope), (): void => {
            this.showPicker('联系人范围', this.contactScopeLabels, this.contactScope,
              (index: number): void => {
                this.contactScope = index
              })
          })
          if (this.contactScope === CustomFocusContactScopeType.CONTACT_SCOPE_CUSTOM) {
            TextInput({ text: this.contactName, placeholder: '联系人姓名' })
              .width('100%')
              .height(40)
              .onChange((value: string): void => {
                this.contactName = value
              })
            TextInput({ text: this.contactPhone, placeholder: '联系人号码' })
              .width('100%')
              .height(40)
              .margin({ top: 8 })
              .onChange((value: string): void => {
                this.contactPhone = value
              })
            Button('添加联系人')
              .fontSize(13)
              .width('100%')
              .margin({ top: 8 })
              .onClick(() => this.addContact())
            ForEach(this.contacts, (contact: ContactDraft, index: number): void => {
              Row() {
                Text(`${contact.name}  ${contact.phone}`)
                  .fontSize(13)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .layoutWeight(1)
                Text('删除')
                  .fontSize(12)
                  .fontColor('#ffff3b3b')
                  .onClick(() => {
                    const next: ContactDraft[] = this.contacts.slice()
                    next.splice(index, 1)
                    this.contacts = next
                  })
              }
              .width('100%')
              .padding({ top: 6, bottom: 6 })
            }, (contact: ContactDraft, index: number): string => `${index}-${contact.phone}`)
          }

          this.SectionTitle('应用消息')
          this.PickerRow('应用范围', this.appScopeName(this.appScope), (): void => {
            this.showPicker('应用范围', this.appScopeLabels, this.appScope, (index: number): void => {
              this.appScope = index
            })
          })
          if (this.appScope === CustomFocusAppScopeType.FOCUS_APP_SCOPE_CUSTOM) {
            Button(this.showMessagePicker ? '收起消息类型' : '选择允许提醒的消息类型')
              .fontSize(13)
              .width('100%')
              .onClick(() => {
                this.showMessagePicker = !this.showMessagePicker
              })
            if (this.showMessagePicker) {
              TextInput({ text: this.messageQuery, placeholder: '搜索消息类型' })
                .width('100%')
                .height(40)
                .margin({ top: 8 })
                .onChange((value: string): void => {
                  this.messageQuery = value
                })
              Column() {
                ForEach(this.filteredMessageOptions(), (option: MessageOption): void => {
                  Row() {
                    Text(`${this.allowedApps.indexOf(option.value) >= 0 ? '[x]' : '[ ]'} ${option.name}`)
                      .fontSize(13)
                      .fontColor(ColorUtils.TEXT_PRIMARY)
                      .layoutWeight(1)
                    Text(`${option.value}`)
                      .fontSize(12)
                      .fontColor(ColorUtils.TEXT_TERTIARY)
                  }
                  .width('100%')
                  .padding({ top: 6, bottom: 6 })
                  .onClick(() => this.toggleApp(option.value))
                }, (option: MessageOption): string => `${option.value}`)
              }
              .width('100%')
              .height(220)
            }
            Row({ space: 6 }) {
              ForEach(this.allowedApps, (value: number): void => {
                Text(this.messageName(value))
                  .fontSize(12)
                  .fontColor(ColorUtils.WHITE)
                  .backgroundColor(ColorUtils.PRIMARY_BLUE)
                  .borderRadius(6)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .onClick(() => this.toggleApp(value))
              }, (value: number): string => `${value}`)
            }
            .width('100%')
            .margin({ top: 8 })
          }

          this.SectionTitle('模式开关')
          this.SwitchRow('静音模式', this.silentMode, (value: boolean): void => {
            this.silentMode = value
          })
          this.SwitchRow('息屏显示（AOD）', this.aod, (value: boolean): void => {
            this.aod = value
          })
          this.SwitchRow('Wi-Fi', this.wifi, (value: boolean): void => {
            this.wifi = value
          })
          this.SwitchRow('蓝牙通话', this.btCalling, (value: boolean): void => {
            this.btCalling = value
          })
          this.SwitchRow('省电模式', this.powerSaving, (value: boolean): void => {
            this.powerSaving = value
          })
          this.SwitchRow('抬腕亮屏', this.raiseToWake, (value: boolean): void => {
            this.raiseToWake = value
          })

          if (this.statusText.length > 0) {
            Text(this.statusText)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .width('100%')
              .margin({ top: 12 })
          }

          Button('保存')
            .fontSize(16)
            .width('100%')
            .height(44)
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .fontColor(ColorUtils.WHITE)
            .margin({ top: 20 })
            .onClick(() => this.saveMode())

          if (!this.isCreating) {
            Button(this.confirmDelete ? '再次点击确认删除' : '删除此专注模式')
              .fontSize(16)
              .width('100%')
              .height(44)
              .backgroundColor('#ffff3b3b')
              .fontColor(ColorUtils.WHITE)
              .margin({ top: 12 })
              .onClick(() => this.deleteMode())
          }
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }

  private readonly modeTypeLabels: string[] = ['睡眠', '勿扰', '会议', '影院', '自定义']
  private readonly conflictPolicyLabels: string[] = ['丢弃', '优先级', '延迟']
  private readonly contactScopeLabels: string[] = ['所有人', '所有联系人', '收藏联系人', '自定义', '无']
  private readonly appScopeLabels: string[] = ['全部应用', '自定义', '无']

  private two(value: number): string {
    return `${value}`.padStart(2, '0')
  }

  private modeTypeName(value: number): string {
    return value >= 0 && value < this.modeTypeLabels.length ? this.modeTypeLabels[value] : `类型${value}`
  }

  private conflictPolicyName(value: number): string {
    return value >= 0 && value < this.conflictPolicyLabels.length
      ? this.conflictPolicyLabels[value] : `策略${value}`
  }

  private contactScopeName(value: number): string {
    return value >= 0 && value < this.contactScopeLabels.length
      ? this.contactScopeLabels[value] : `范围${value}`
  }

  private appScopeName(value: number): string {
    return value >= 0 && value < this.appScopeLabels.length
      ? this.appScopeLabels[value] : `范围${value}`
  }

  private messageName(value: number): string {
    const option = this.messageOptions.find((item: MessageOption): boolean => item.value === value)
    return option !== undefined ? option.name : `${value}`
  }
}
