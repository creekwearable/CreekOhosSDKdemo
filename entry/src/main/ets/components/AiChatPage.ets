import { CreekLogger, CreekManager } from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Observed
class ChatMessage {
  @Track id: number = 0
  @Track text: string = ''
  @Track role: 'user' | 'assistant' = 'user'
  @Track time: string = ''
  @Track loading: boolean = false
}

@Component
export default struct AiChatPage {
  @State messages: ChatMessage[] = []
  @State inputText: string = ''
  @State sending: boolean = false
  private scroller: Scroller = new Scroller()
  private replyTextById: Map<number, string> = new Map()
  private nextId: number = 1
  private threadId: string = ''
  private readonly userId: string = 'harmony_demo_user'

  aboutToAppear(): void {
    const welcome = new ChatMessage()
    welcome.id = this.nextId++
    welcome.role = 'assistant'
    welcome.text = '你好，我是 AI 助手。你可以直接输入问题，我会在这里回复。'
    welcome.time = this.now()
    this.messages = [welcome]
  }

  private now(): string {
    const date: Date = new Date()
    const hour: string = date.getHours() < 10 ? `0${date.getHours()}` : `${date.getHours()}`
    const minute: string = date.getMinutes() < 10 ? `0${date.getMinutes()}` : `${date.getMinutes()}`
    return `${hour}:${minute}`
  }

  private scrollToBottom(): void {
    setTimeout((): void => {
      this.scroller.scrollEdge(Edge.Bottom)
    }, 30)
  }

  private appendMessage(message: ChatMessage): void {
    const next = this.messages.slice()
    next.push(message)
    this.messages = next
    this.scrollToBottom()
  }

  private updateMessage(id: number, text: string, loading: boolean): void {
    const next = this.messages.slice()
    for (let i: number = 0; i < next.length; i++) {
      if (next[i].id === id) {
        const updated = new ChatMessage()
        updated.id = next[i].id
        updated.role = next[i].role
        updated.time = next[i].time
        updated.text = text
        updated.loading = loading
        next[i] = updated
        break
      }
    }
    this.messages = next
    this.scrollToBottom()
  }

  private send(): void {
    const content = this.inputText.trim()
    if (content.length === 0) {
      ToastUtil.show('请输入消息')
      return
    }
    if (this.sending) {
      ToastUtil.show('正在等待上一条回复')
      return
    }

    const userMessage = new ChatMessage()
    userMessage.id = this.nextId++
    userMessage.role = 'user'
    userMessage.text = content
    userMessage.time = this.now()
    this.appendMessage(userMessage)

    const assistantMessage = new ChatMessage()
    assistantMessage.id = this.nextId++
    assistantMessage.role = 'assistant'
    assistantMessage.text = '正在思考...'
    assistantMessage.time = this.now()
    assistantMessage.loading = true
    this.appendMessage(assistantMessage)

    this.inputText = ''
    this.sending = true

    const replyId: number = assistantMessage.id
    this.replyTextById.set(replyId, '')
    CreekManager.instance.aiChat(
      content,
      this.threadId,
      this.userId,
      (text: string): void => {
        CreekLogger.info('AiChatPage', `收到 AI 回复: %{public}s`, text)
        const streamed = this.replyTextById.get(replyId) ?? ''
        const finalText = text.length > 0 ? text : streamed
        this.replyTextById.delete(replyId)
        this.updateMessage(replyId, finalText.length > 0 ? finalText : '未收到回复', false)
        setTimeout((): void => {
          this.sending = false
        }, 0)
      },
      (json: string): void => {
        CreekLogger.info('AiChatPage', `course: %{public}s`, json)
      },
      (code: number, message: string): void => {
        CreekLogger.error('AiChatPage',
          `AI 回复失败: code=${code}, %{public}s`, message)
        this.replyTextById.delete(replyId)
        this.updateMessage(replyId, `发送失败：${message}`, false)
        setTimeout((): void => {
          this.sending = false
        }, 0)
        ToastUtil.failure(`AI 回复失败：${code}`)
      },
      (threadId: string): void => {
        if (threadId.length > 0) {
          this.threadId = threadId
          CreekLogger.info('AiChatPage', `收到 threadId: %{public}s`, threadId)
        }
      },
      (text: string): void => {
        if (text.length > 0) {
          const streamed = (this.replyTextById.get(replyId) ?? '') + text
          this.replyTextById.set(replyId, streamed)
          CreekLogger.info('AiChatPage', `正文增量: %{public}s`, text)
          this.updateMessage(replyId, streamed, true)
        }
      },
      (text: string): void => {
        if (text.length > 0) {
          CreekLogger.info('AiChatPage', `思考进度: %{public}s`, text)
        }
      },
      (json: string): void => {
        CreekLogger.info('AiChatPage', `token: %{public}s`, json)
      },
      (json: string): void => {
        CreekLogger.info('AiChatPage', `plan: %{public}s`, json)
      }
    )
  }

  @Builder
  MessageItem(message: ChatMessage) {
    Row() {
      if (message.role === 'assistant') {
        Column() {
          Row() {
            Text('AI')
              .fontSize(11)
              .fontColor(ColorUtils.WHITE)
              .padding({
                left: 6,
                right: 6,
                top: 2,
                bottom: 2
              })
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .borderRadius(4)
            Text(message.time)
              .fontSize(10)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .margin({ left: 8 })
          }

          Row() {
            if (message.loading) {
              LoadingProgress()
                .width(14)
                .height(14)
                .color(ColorUtils.PRIMARY_BLUE)
                .margin({ right: 6 })
            }
            Text(message.text)
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .lineHeight(20)
          }
          .padding({
            left: 12,
            right: 12,
            top: 10,
            bottom: 10
          })
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(12)
          .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding({ right: 48 })
      } else {
        Column() {
          Row() {
            Text(message.time)
              .fontSize(10)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .margin({ right: 8 })
            Text('我')
              .fontSize(11)
              .fontColor(ColorUtils.WHITE)
              .padding({
                left: 6,
                right: 6,
                top: 2,
                bottom: 2
              })
              .backgroundColor(ColorUtils.SUCCESS_GREEN)
              .borderRadius(4)
          }
          .width('100%')
          .justifyContent(FlexAlign.End)

          Text(message.text)
            .fontSize(14)
            .fontColor(ColorUtils.WHITE)
            .lineHeight(20)
            .padding({
              left: 12,
              right: 12,
              top: 10,
              bottom: 10
            })
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .borderRadius(12)
            .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.End)
        .layoutWeight(1)
        .padding({ left: 48 })
      }
    }
    .width('100%')
    .margin({ bottom: 14 })
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('AI 聊天')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Text(this.sending ? '正在回复中...' : '输入问题后点击发送')
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(`${this.messages.length} 条消息`)
          .fontSize(11)
          .fontColor(ColorUtils.TEXT_TERTIARY)
      }
      .width('100%')
      .padding({
        left: 16,
        right: 16,
        top: 14,
        bottom: 14
      })
      .backgroundColor(ColorUtils.WHITE)

      Scroll(this.scroller) {
        Column() {
          ForEach(this.messages, (message: ChatMessage): void => {
            this.MessageItem(message)
          }, (message: ChatMessage): string =>
          `${message.id}_${message.text}_${message.loading ? 'loading' : 'done'}`)
        }
        .width('100%')
        .padding({
          left: 14,
          right: 14,
          top: 14,
          bottom: 8
        })
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)

      Row() {
        TextInput({ text: this.inputText, placeholder: '请输入消息...' })
          .layoutWeight(1)
          .height(42)
          .fontSize(14)
          .backgroundColor(ColorUtils.WHITE)
          .onChange((value: string): void => {
            this.inputText = value
          })
          .onSubmit((): void => this.send())

        Button('发送')
          .fontSize(14)
          .height(42)
          .width(72)
          .margin({ left: 10 })
          .backgroundColor(this.sending ? ColorUtils.SURFACE_MUTED : ColorUtils.PRIMARY_BLUE)
          .fontColor(this.sending ? ColorUtils.TEXT_TERTIARY : ColorUtils.WHITE)
          .stateEffect(false)
          .enabled(!this.sending)
          .onClick((): void => this.send())
      }
      .width('100%')
      .padding({
        left: 12,
        right: 12,
        top: 10,
        bottom: 12
      })
      .backgroundColor(ColorUtils.WHITE)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
  }
}
