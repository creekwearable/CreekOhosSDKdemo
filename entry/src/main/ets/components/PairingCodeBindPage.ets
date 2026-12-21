import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { CreekLogger, CreekManager } from 'mylibrary'

@Component
export default struct PairingCodeBindPage {
  @State private codeText: string = ''
  @State private statusText: string = '请先连接手表，再获取验证码'
  @State private requestingCode: boolean = false
  @State private binding: boolean = false

  /** 页面出现时检查当前连接状态 */
  aboutToAppear(): void {
    if (!CreekManager.instance.isDeviceConnected()) {
      this.statusText = '当前未连接设备，请先连接手表'
    }
  }

  /** 验证码绑定只针对当前已连接设备 */
  private ensureConnected(): boolean {
    if (CreekManager.instance.isDeviceConnected()) {
      return true
    }
    this.statusText = '当前未连接设备，请先连接手表'
    ToastUtil.show('请先连接手表')
    return false
  }

  /** 获取验证码：第一步，code 传空字符串，手表会弹出验证码 */
  private requestPairingCode(): void {
    if (this.requestingCode || this.binding) {
      return
    }
    if (!this.ensureConnected()) {
      return
    }
    this.requestingCode = true
    this.statusText = '正在请求验证码，请查看手表...'
    CreekManager.instance.bindingDeviceWithPairingCode(
      '',
      '',
      (ok: boolean): void => {
        this.requestingCode = false
        const text = ok ? '验证码请求成功，请在手表上查看验证码' : '验证码请求失败'
        this.statusText = text
        ToastUtil.show(text)
      },
      (code: number, message: string): void => {
        this.requestingCode = false
        this.statusText = `验证码请求失败(${code}): ${message}`
        CreekLogger.error('PairingCodeBindPage', `request pairing code failed: ${code}, %{public}s`, message)
        ToastUtil.show('验证码请求失败')
      }
    )
  }

  /** 输入验证码：第二步，使用用户输入的验证码完成绑定 */
  private bindWithPairingCode(): void {
    if (this.requestingCode || this.binding) {
      return
    }
    if (!this.ensureConnected()) {
      return
    }
    const code: string = this.codeText.trim()
    if (code.length < 4) {
      ToastUtil.show('请输入至少 4 位验证码')
      return
    }
    this.binding = true
    this.statusText = '正在提交验证码...'
    CreekManager.instance.bindingDeviceWithPairingCode(
      '',
      code,
      (ok: boolean): void => {
        this.binding = false
        const text = ok ? '验证码绑定成功' : '验证码绑定失败'
        this.statusText = text
        ToastUtil.show(text)
      },
      (errorCode: number, message: string): void => {
        this.binding = false
        this.statusText = `验证码绑定失败(${errorCode}): ${message}`
        CreekLogger.error('PairingCodeBindPage', `bind with pairing code failed: ${errorCode}, %{public}s`, message)
        ToastUtil.show('验证码绑定失败')
      }
    )
  }

  /** 步骤说明卡片 */
  @Builder
  StepCard(index: string, title: string, description: string) {
    Column({ space: 6 }) {
      Text(`步骤${index}`)
        .fontSize(12)
        .fontColor(ColorUtils.PRIMARY_BLUE)
        .alignSelf(ItemAlign.Start)
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .alignSelf(ItemAlign.Start)
      Text(description)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .alignSelf(ItemAlign.Start)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(12)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 14 }) {
          this.StepCard('1', '请求验证码', '保持手表连接，点击下方按钮，手表会弹出验证码。')
          this.StepCard('2', '输入验证码', '在手表上查看验证码，输入后点击绑定完成配对。')

          Button(this.requestingCode ? '正在请求...' : '第一步：获取验证码')
            .width('100%')
            .height(44)
            .enabled(!this.requestingCode && !this.binding)
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .onClick((): void => this.requestPairingCode())

          Column() {
            Text('验证码')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
            TextInput({ text: this.codeText, placeholder: '请输入手表显示的验证码' })
              .width('100%')
              .height(44)
              .padding({ left: 12, right: 12 })
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
              .onChange((value: string): void => {
                this.codeText = value
              })
              .onSubmit((): void => this.bindWithPairingCode())
          }
          .width('100%')

          Button(this.binding ? '正在绑定...' : '第二步：输入验证码并绑定')
            .width('100%')
            .height(44)
            .enabled(!this.requestingCode && !this.binding)
            .backgroundColor(ColorUtils.ACTION_GREEN)
            .onClick((): void => this.bindWithPairingCode())

          Column() {
            Text('状态')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
            Text(this.statusText)
              .width('100%')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .padding(12)
              .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
              .borderRadius(10)
          }
          .width('100%')
          .margin({ top: 8 })
        }
        .width('100%')
        .padding(16)
      }
      .width('100%')
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
