import util from '@ohos.util'
import { collections } from '@kit.ArkTS'
import {
  CreekManager,
  formatGetResponse,
  OperateType,
  ProtocolEmergencyContactsInquireReply,
  ProtocolEmergencyContactsItem,
  ProtocolEmergencyContactsOperate,
  ProtocolFrequentContactsInquireReply,
  ProtocolFrequentContactsItem,
  ProtocolFrequentContactsOperate
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { LoadingUtil } from '../utils/LoadingUtil'
import { ToastUtil } from '../utils/ToastUtil'

@Observed
class ContactItem {
  @Track id: number = 0
  @Track name: string = ''
  @Track phone: string = ''

  displayName(): string {
    return this.name.length > 0 ? this.name : '未命名联系人'
  }

  displayPhone(): string {
    return this.phone.length > 0 ? this.phone : '未填写号码'
  }
}

@Component
export default struct ContactPage {
  @State modeIndex: number = 0
  @State contacts: ContactItem[] = []
  @State name: string = ''
  @State phone: string = ''
  @State resultText: string = ''
  private nextId: number = 1
  private readonly modes: string[] = ['常用联系人', 'SOS 联系人']

  private utf8ToBytes(text: string): collections.Uint8Array {
    const source = new util.TextEncoder().encodeInto(text)
    const bytes = new collections.Uint8Array(source.length)
    for (let i: number = 0; i < source.length; i++) {
      bytes[i] = source[i]
    }
    return bytes
  }

  private isSos(): boolean {
    return this.modeIndex === 1
  }

  private modeName(): string {
    return this.modes[this.modeIndex]
  }

  private addContact(): void {
    const name = this.name.trim()
    const phone = this.phone.trim()
    if (name.length === 0) {
      ToastUtil.show('请输入联系人姓名')
      return
    }
    if (phone.length === 0) {
      ToastUtil.show('请输入联系人号码')
      return
    }

    const item = new ContactItem()
    item.id = this.nextId++
    item.name = name
    item.phone = phone
    const next = this.contacts.slice()
    next.push(item)
    this.contacts = next
    this.name = ''
    this.phone = ''
  }

  private deleteContact(index: number): void {
    const next = this.contacts.slice()
    if (index >= 0 && index < next.length) {
      next.splice(index, 1)
      this.contacts = next
    }
  }

  private setContacts(): void {
    if (this.contacts.length === 0) {
      ToastUtil.show('请先添加联系人')
      return
    }

    if (this.isSos()) {
      const operate = new ProtocolEmergencyContactsOperate()
      operate.operate = OperateType.SET
      for (const source of this.contacts) {
        const item = new ProtocolEmergencyContactsItem()
        item.contactName = this.utf8ToBytes(source.name)
        item.phoneNumber = this.utf8ToBytes(source.phone)
        operate.contactsItem.push(item)
      }
      LoadingUtil.show(8000, '设置 SOS 联系人...')
      CreekManager.instance.setContactsSos(operate, (ok: boolean): void => {
        LoadingUtil.hide()
        if (ok) {
          ToastUtil.success('SOS 联系人设置成功')
          this.resultText = 'SOS 联系人设置成功'
          this.loadContacts()
        } else {
          ToastUtil.failure('SOS 联系人设置失败')
        }
      }, (code: number, message: string): void => {
        LoadingUtil.hide()
        this.resultText = `SOS 联系人设置失败：${code} ${message}`
        ToastUtil.failure(`SOS 联系人设置失败：${code} ${message}`)
      })
      return
    }

    const operate = new ProtocolFrequentContactsOperate()
    operate.operate = OperateType.SET
    for (const source of this.contacts) {
      const item = new ProtocolFrequentContactsItem()
      item.contactName = this.utf8ToBytes(source.name)
      item.phoneNumber = this.utf8ToBytes(source.phone)
      operate.contactsItem.push(item)
    }
    LoadingUtil.show(8000, '设置联系人...')
    CreekManager.instance.setContacts(operate, (ok: boolean): void => {
      LoadingUtil.hide()
      if (ok) {
        ToastUtil.success('联系人设置成功')
        this.resultText = '联系人设置成功'
        this.loadContacts()
      } else {
        ToastUtil.failure('联系人设置失败')
      }
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      this.resultText = `联系人设置失败：${code} ${message}`
      ToastUtil.failure(`联系人设置失败：${code} ${message}`)
    })
  }

  private loadContacts(): void {
    LoadingUtil.show(8000, `读取${this.modeName()}...`)
    if (this.isSos()) {
      CreekManager.instance.getSOSContacts((data: ProtocolEmergencyContactsInquireReply): void => {
        LoadingUtil.hide()
        this.resultText = formatGetResponse(data)
      }, (code: number, message: string): void => {
        LoadingUtil.hide()
        this.resultText = `读取失败：${code} ${message}`
        ToastUtil.failure('读取 SOS 联系人失败')
      })
    } else {
      CreekManager.instance.getContacts((data: ProtocolFrequentContactsInquireReply): void => {
        LoadingUtil.hide()
        this.resultText = formatGetResponse(data)
      }, (code: number, message: string): void => {
        LoadingUtil.hide()
        this.resultText = `读取失败：${code} ${message}`
        ToastUtil.failure('读取联系人失败')
      })
    }
  }

  private phoneBookInit(): void {
    LoadingUtil.show(8000, '初始化电话本...')
    CreekManager.instance.phoneBookInit((): void => {
      LoadingUtil.hide()
      ToastUtil.success('电话本初始化完成')
    }, (code: number, message: string): void => {
      LoadingUtil.hide()
      ToastUtil.failure(`电话本初始化失败：${code}`)
    })
  }

  @Builder
  ContactCard(item: ContactItem, index: number) {
    Row() {
      Column() {
        Text(item.displayName())
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        Text(item.displayPhone())
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Button('删除')
        .fontSize(12)
        .height(30)
        .backgroundColor('#FFEBEE')
        .fontColor(ColorUtils.ERROR_RED)
        .stateEffect(false)
        .onClick((): void => this.deleteContact(index))
    }
    .width('100%')
    .padding(12)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(10)
    .margin({ bottom: 8 })
  }

  build() {
    Column() {
      Column() {
        Text('联系人测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
        Text('输入姓名和号码后可连续添加，确认后统一设置到当前联系人接口')
          .fontSize(12)
          .fontColor('#DCE8FF')
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 16 })
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column() {
          Row() {
            ForEach(this.modes, (mode: string, index: number): void => {
              Button(mode)
                .fontSize(13)
                .height(34)
                .layoutWeight(1)
                .margin({ right: index === 0 ? 8 : 0 })
                .backgroundColor(this.modeIndex === index ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                .fontColor(this.modeIndex === index ? ColorUtils.WHITE : ColorUtils.TEXT_SECONDARY)
                .stateEffect(false)
                .onClick((): void => {
                  this.modeIndex = index
                  this.resultText = ''
                })
            }, (mode: string): string => mode)
          }
          .width('100%')
          .margin({ top: 14 })

          Row() {
            Button('读取联系人')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
              .fontColor(ColorUtils.PRIMARY_BLUE)
              .stateEffect(false)
              .onClick((): void => this.loadContacts())
            Button('电话本初始化')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .margin({ left: 8 })
              .backgroundColor(ColorUtils.SURFACE_MUTED)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .stateEffect(false)
              .onClick((): void => this.phoneBookInit())
          }
          .width('100%')
          .margin({ top: 10 })

          Text('新增联系人')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 18, bottom: 8 })

          TextInput({ text: this.name, placeholder: '姓名' })
            .width('100%')
            .height(42)
            .backgroundColor(ColorUtils.WHITE)
            .onChange((value: string): void => {
              this.name = value
            })

          TextInput({ text: this.phone, placeholder: '号码' })
            .width('100%')
            .height(42)
            .backgroundColor(ColorUtils.WHITE)
            .margin({ top: 8 })
            .onChange((value: string): void => {
              this.phone = value
            })

          Row() {
            Button('添加联系人')
              .fontSize(13)
              .height(34)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => this.addContact())
          }
          .width('100%')
          .margin({ top: 10 })

          Row() {
            Text(`待添加联系人（${this.contacts.length}）`)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .layoutWeight(1)
            Button('设置联系人')
              .fontSize(13)
              .height(34)
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .onClick((): void => this.setContacts())
          }
          .width('100%')
          .margin({ top: 18, bottom: 8 })

          if (this.contacts.length === 0) {
            Text('暂无待添加联系人')
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .width('100%')
              .padding(16)
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
          } else {
            ForEach(this.contacts, (item: ContactItem, index: number): void => {
              this.ContactCard(item, index)
            }, (item: ContactItem): string => `${item.id}`)
          }

          Text('设备回包')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 18, bottom: 8 })

          Text(this.resultText.length > 0 ? this.resultText : '暂无回包')
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .width('100%')
            .padding(12)
            .backgroundColor(ColorUtils.WHITE)
            .borderRadius(10)
            .lineHeight(17)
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
