import image from '@ohos.multimedia.image'
import common from '@ohos.app.ability.common'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CommandTypes,
  CreekLogger,
  CreekManager,
  SdkEvent,
  SdkEventListener,
  VoiceDialType
} from 'mylibrary'

interface DialTypeOption {
  label: string
  value: number
}

const DIAL_TYPE_OPTIONS: DialTypeOption[] = [
  { label: '正常', value: VoiceDialType.normal },
  { label: '识别错误', value: VoiceDialType.error },
  { label: '违规内容', value: VoiceDialType.violation },
  { label: '网络错误', value: VoiceDialType.networkError },
  { label: '无积分', value: VoiceDialType.noPoints }
]

const SAMPLE_IMAGE_PATH: string = 'dial_png/act06_1201_03.png'

@Component
export default struct AiDialPage {
  @State private configStatus: string = '未配置'
  @State private logText: string = ''
  @State private autoReply: boolean = true
  @State private recognizeText: string = '我想生成一个小狗'
  @State private selectedType: number = VoiceDialType.normal
  @State private previewImage: image.PixelMap | null = null
  private imageBytes: Uint8Array = new Uint8Array(0)

  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method === CommandTypes.SDK_EVENT_AI_DIAL_PCM) {
      // 手表录音结束回传 PCM 音频数据，App 做语音转文本后下发识别结果
      this.appendLog(`收到 PCM 音频数据: ${event.bytes.length} 字节`)
      if (this.autoReply) {
        this.sendText(this.recognizeText, VoiceDialType.normal)
      }
      return
    }
    if (event.method === CommandTypes.SDK_EVENT_AI_DIAL_TEXT) {
      // 手表确认文本，App 生成 AI 图片后下发图片数据
      this.appendLog(`收到手表确认文本: ${event.text}`)
      if (this.autoReply) {
        this.sendImage()
      }
    }
  }

  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
    this.loadSampleImage()
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
  }

  private appendLog(line: string): void {
    const now = new Date()
    const time: string = `${this.pad2(now.getHours())}:${this.pad2(now.getMinutes())}:${this.pad2(now.getSeconds())}`
    this.logText = `[${time}] ${line}\n${this.logText}`
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  /** 将 Uint8Array 转为准确的 ArrayBuffer，供 createImageSource 使用 */
  private toArrayBuffer(bytes: Uint8Array): ArrayBuffer {
    return bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.length) as ArrayBuffer
  }

  /** 读取内置示例图（对应 iOS Act06_1201_03），作为 AI 生成图片下发 */
  private loadSampleImage(): void {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const bytes: Uint8Array = context.resourceManager.getRawFileContentSync(SAMPLE_IMAGE_PATH)
      this.imageBytes = bytes
      this.previewImage = image.createImageSource(this.toArrayBuffer(bytes)).createPixelMapSync()
    } catch (error) {
      CreekLogger.error('AiDialPage', `load sample image failed: %{public}s`, `${error}`)
    }
  }

  /** 配置 AI 表盘，进入语音对话流程 */
  private configAiDial(): void {
    this.configStatus = '配置中...'
    CreekManager.instance.aiDialConfig((ok: boolean): void => {
      this.configStatus = ok ? '配置成功' : '配置失败'
      this.appendLog(`aiDialConfig 回调: ${ok ? 'success' : '失败'}`)
      ToastUtil.show(ok ? 'AI 表盘配置成功' : 'AI 表盘配置失败')
    }, (code: number, message: string): void => {
      this.configStatus = `配置失败(${code})`
      this.appendLog(`aiDialConfig 失败(${code}): ${message}`)
      ToastUtil.show('AI 表盘配置失败')
    })
  }

  /** 下发语音转文本结果 */
  private sendText(text: string, type: number): void {
    CreekManager.instance.aiDialSendText(text, type)
    this.appendLog(`下发文本: "${text}", type=${type}`)
  }

  /** 下发 AI 图片数据 */
  private sendImage(): void {
    if (this.imageBytes.length === 0) {
      ToastUtil.show('示例图片未加载')
      return
    }
    CreekManager.instance.aiDialSendImages([this.imageBytes], this.selectedType)
    this.appendLog(`下发图片: ${SAMPLE_IMAGE_PATH}, ${this.imageBytes.length} 字节, type=${this.selectedType}`)
  }

  build() {
    Scroll() {
      Column() {
        Text('AI 表盘')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)
          .margin({ top: 12, bottom: 8 })

        Text('流程：配置 AI 表盘 → 收到 PCM 音频转文本下发 → 收到手表确认文本后下发 AI 图片')
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12 })

        Row() {
          Text('配置 AI 表盘')
            .fontSize(15)
            .fontColor(ColorUtils.WHITE)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .borderRadius(8)
            .onClick(() => this.configAiDial())
          Blank()
          Text(`状态: ${this.configStatus}`)
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)

        Row() {
          Text('自动回复（收到事件后自动下发）')
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.autoReply })
            .onChange((isOn: boolean): void => {
              this.autoReply = isOn
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8 })

        Column() {
          Text('语音转文本下发 (aiDialSendText)')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 10 })

          TextInput({ text: this.recognizeText, placeholder: '输入识别后的文本' })
            .width('100%')
            .onChange((value: string): void => {
              this.recognizeText = value
            })

          Text('下发类型 (VoiceDialType)')
            .fontSize(12)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 12, bottom: 6 })
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(DIAL_TYPE_OPTIONS, (option: DialTypeOption): void => {
              Text(option.label)
                .fontSize(12)
                .fontColor(this.selectedType === option.value ? ColorUtils.WHITE : ColorUtils.TEXT_PRIMARY)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.selectedType === option.value
                  ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_LIGHT)
                .borderRadius(6)
                .margin({ right: 6, bottom: 6 })
                .onClick(() => {
                  this.selectedType = option.value
                })
            }, (option: DialTypeOption): string => `${option.value}`)
          }
          .width('100%')

          Row() {
            Text('下发文本')
              .fontSize(14)
              .fontColor(ColorUtils.WHITE)
              .padding({ left: 18, right: 18, top: 8, bottom: 8 })
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .borderRadius(8)
              .onClick(() => this.sendText(this.recognizeText, this.selectedType))
            Blank()
            Text('模拟识别错误')
              .fontSize(13)
              .fontColor(ColorUtils.ERROR_RED)
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(8)
              .onClick(() => this.sendText('', VoiceDialType.error))
            Text('模拟网络错误')
              .fontSize(13)
              .fontColor(ColorUtils.ERROR_RED)
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(8)
              .margin({ left: 6 })
              .onClick(() => this.sendText('', VoiceDialType.networkError))
          }
          .width('100%')
          .margin({ top: 8 })
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8 })

        Column() {
          Text('AI 图片下发 (aiDialSendImages)')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 10 })

          if (this.previewImage !== null) {
            Image(this.previewImage as image.PixelMap)
              .width(120)
              .height(120)
              .objectFit(ImageFit.Contain)
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(12)
          }
          Text(`示例图: ${SAMPLE_IMAGE_PATH}`)
            .fontSize(12)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 8, bottom: 10 })

          Text('下发图片')
            .fontSize(14)
            .fontColor(ColorUtils.WHITE)
            .padding({ left: 18, right: 18, top: 8, bottom: 8 })
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .borderRadius(8)
            .alignSelf(ItemAlign.Start)
            .onClick(() => this.sendImage())
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8 })

        Column() {
          Text('事件日志')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })
          Text(this.logText.length > 0 ? this.logText : '等待事件...')
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
        }
        .width('100%')
        .padding(12)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 8, bottom: 16 })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Off)
  }
}
