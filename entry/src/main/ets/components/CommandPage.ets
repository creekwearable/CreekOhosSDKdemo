import { CreekManager } from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Component
export default struct CommandPage {
  @State hexText: string = ''
  @State sending: boolean = false
  @State resultText: string = '输入 Hex 指令后点击发送'

  private sendCommand(): void {
    const hex = this.hexText.trim()
    if (hex.length === 0) {
      this.resultText = '请先输入 Hex 指令'
      ToastUtil.show('请先输入 Hex 指令')
      return
    }
    if (this.sending) {
      return
    }

    this.sending = true
    this.resultText = '发送中...'
    CreekManager.instance.sendCommand(hex, (ok: boolean): void => {
      this.sending = false
      if (ok) {
        this.resultText = `发送成功：${hex}`
        ToastUtil.success('指令发送成功')
      } else {
        this.resultText = '发送失败'
        ToastUtil.failure('指令发送失败')
      }
    }, (code: number, message: string): void => {
      this.sending = false
      this.resultText = `发送失败(${code})：${message}`
      ToastUtil.failure(`指令发送失败：${code} ${message}`)
    })
  }

  build() {
    Column() {
      Column() {
        Row() {
          Column() {
            Text('指令下发')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.WHITE)
            Text('向设备发送原始 Hex 指令')
              .fontSize(12)
              .fontColor('#DCE8FF')
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Row() {
            Circle()
              .width(8)
              .height(8)
              .fill(this.sending ? ColorUtils.ERROR_RED : ColorUtils.ACTION_GREEN)
            Text(this.sending ? '发送中...' : '空闲')
              .fontSize(12)
              .fontColor(ColorUtils.WHITE)
              .margin({ left: 6 })
          }
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#33FFFFFF')
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 16 })
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column() {
          Column() {
            Text('Hex Command')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })

            TextInput({ text: this.hexText, placeholder: '例如：A1 B2 C3 D4' })
              .width('100%')
              .height(48)
              .padding({ left: 12, right: 12 })
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
              .onChange((value: string): void => {
                this.hexText = value
              })

            Text('支持空格、逗号或无分隔符，例如 A1 B2 C3 / A1,B2,C3 / A1B2C3')
              .fontSize(11)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 8 })

            Button('发送指令')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .height(46)
              .margin({ top: 20 })
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .enabled(!this.sending)
              .onClick((): void => this.sendCommand())
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ top: 14, bottom: 12 })

          Column() {
            Text('发送结果')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })

            Text(this.resultText)
              .fontSize(13)
              .fontColor(this.sending ? ColorUtils.TEXT_TERTIARY : ColorUtils.PRIMARY_BLUE)
              .lineHeight(20)
              .width('100%')
              .padding(14)
              .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
              .borderRadius(10)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 20 })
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
