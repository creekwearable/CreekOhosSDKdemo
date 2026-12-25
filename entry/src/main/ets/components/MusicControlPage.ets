import util from '@ohos.util'
import { collections } from '@kit.ArkTS'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CommandTypes,
  CreekLogger,
  CreekManager,
  EventIdType,
  MusicStatus,
  NoticeUpdateEventModel,
  ProtocolMusicControlOperate,
  ProtocolMusicFileInquireReply,
  ProtocolMusicFileItem,
  SdkEvent,
  SdkEventListener
} from 'mylibrary'

interface MusicItemView {
  trackKey: number;
  songName: string;
  singer: string;
}

@Component
export default struct MusicControlPage {
  @State private musicItems: MusicItemView[] = []
  @State private selectedTrackKey: number = -1
  @State private isPlaying: boolean = false
  @State private curTime: number = 0
  @State private totalTime: number = 180
  @State private volume: number = 5
  @State private statusText: string = ''
  @State private noticeEventText: string = ''

  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method !== CommandTypes.SDK_EVENT_NOTICE_UPDATE) {
      return
    }
    const model = event.model as NoticeUpdateEventModel | null
    if (model === null || model.eventIdType !== EventIdType.EVENT_ID_MUSIC_CONTROL) {
      return
    }
    this.applyNoticeMusicControl(model.eventKey, model.eventValue)
  }

  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
    this.loadMusicList()
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
  }

  /** 处理固件通知的音乐控制事件（EVENT_ID_MUSIC_CONTROL） */
  private applyNoticeMusicControl(eventKey: number, eventValue: number): void {
    if (this.musicItems.length === 0) {
      this.noticeEventText = `收到音乐控制事件 key=${eventKey}, value=${eventValue}，但音乐列表为空`
      return
    }
    let index: number = this.musicItems.findIndex(
      (item: MusicItemView): boolean => item.trackKey === this.selectedTrackKey)
    if (index < 0) {
      index = 0
      this.selectedTrackKey = this.musicItems[0].trackKey
    }
    let action: string = ''
    let shouldApply: boolean = true
    switch (eventKey) {
      case 0: // 播放
        this.isPlaying = true
        action = '播放'
        break
      case 1: // 暂停
        this.isPlaying = false
        action = '暂停'
        break
      case 2: // 上一首
        index = (index - 1 + this.musicItems.length) % this.musicItems.length
        this.selectedTrackKey = this.musicItems[index].trackKey
        this.curTime = 0
        this.isPlaying = true
        action = `上一首(${this.musicItems[index].songName})`
        break
      case 3: // 下一首
        index = (index + 1) % this.musicItems.length
        this.selectedTrackKey = this.musicItems[index].trackKey
        this.curTime = 0
        this.isPlaying = true
        action = `下一首(${this.musicItems[index].songName})`
        break
      case 4: // 音量增大
        this.volume = Math.min(10, this.volume + 1)
        action = `音量增大(${this.volume})`
        break
      case 5: // 音量减少
        this.volume = Math.max(0, this.volume - 1)
        action = `音量减少(${this.volume})`
        break
      case 6: // 音量调节，eventValue 为 0~100 百分比
        this.volume = Math.round(Math.min(100, Math.max(0, eventValue)) * 10 / 100)
        action = `音量调节(${eventValue}% -> ${this.volume})`
        break
      default:
        action = `未知事件(${eventKey})`
        shouldApply = false
        break
    }
    this.noticeEventText = `固件音乐控制: ${action} (eventKey=${eventKey}, eventValue=${eventValue})`
    CreekLogger.info('MusicControlPage', `noticeUpdate music control: %{public}s`, this.noticeEventText)
    if (shouldApply) {
      this.applyMusicControl(this.isPlaying ? MusicStatus.MUSIC_STATUS_PLAY : MusicStatus.MUSIC_STATUS_PAUSE)
    }
  }

  /** 将 UTF-8 字符串转换为协议字节数组，与 CommonUtils.protoBytesToString 对应 */
  private stringToProtoBytes(text: string): collections.Uint8Array {
    const encoded: Uint8Array = new util.TextEncoder().encode(text)
    const result = new collections.Uint8Array(encoded.length)
    for (let i: number = 0; i < encoded.length; i++) {
      result[i] = encoded[i]
    }
    return result
  }

  /** 获取当前设备音乐列表 */
  private loadMusicList(): void {
    CreekManager.instance.getMusicList(1, 50, (reply: ProtocolMusicFileInquireReply): void => {
      const items: MusicItemView[] = []
      for (let i: number = 0; i < reply.fileItems.length; i++) {
        const item: ProtocolMusicFileItem = reply.fileItems[i]
        items.push({
          trackKey: item.trackKey,
          songName: CommonUtils.protoBytesToString(item.songName),
          singer: CommonUtils.protoBytesToString(item.singer)
        })
      }
      this.musicItems = items
      CreekLogger.info('MusicControlPage', `getMusicList count: %{public}d`, items.length)
    }, (code: number, message: string): void => {
      CreekLogger.error('MusicControlPage', `getMusicList failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取音乐列表失败')
    })
  }

  /** 选中音乐并开始播放 */
  private selectMusic(item: MusicItemView): void {
    this.selectedTrackKey = item.trackKey
    this.curTime = 0
    this.isPlaying = true
    this.applyMusicControl(MusicStatus.MUSIC_STATUS_PLAY)
  }

  /** 切换播放 / 暂停 */
  private togglePlay(): void {
    if (this.selectedTrackKey < 0) {
      ToastUtil.show('请先选择一首音乐')
      return
    }
    this.isPlaying = !this.isPlaying
    this.applyMusicControl(this.isPlaying ? MusicStatus.MUSIC_STATUS_PLAY : MusicStatus.MUSIC_STATUS_PAUSE)
  }

  /** 进度条拖动结束下发当前进度 */
  private onProgressChange(value: number, mode: SliderChangeMode): void {
    this.curTime = Math.round(value)
    if ((mode === SliderChangeMode.End || mode === SliderChangeMode.Click) && this.selectedTrackKey >= 0) {
      this.applyMusicControl(this.isPlaying ? MusicStatus.MUSIC_STATUS_PLAY : MusicStatus.MUSIC_STATUS_PAUSE)
    }
  }

  /** 音量调整结束下发音量 */
  private onVolumeChange(value: number, mode: SliderChangeMode): void {
    this.volume = Math.round(value)
    if ((mode === SliderChangeMode.End || mode === SliderChangeMode.Click) && this.selectedTrackKey >= 0) {
      this.applyMusicControl(this.isPlaying ? MusicStatus.MUSIC_STATUS_PLAY : MusicStatus.MUSIC_STATUS_PAUSE)
    }
  }

  /** 下发音乐控制指令 */
  private applyMusicControl(status: number): void {
    const selected: MusicItemView | undefined = this.musicItems.find(
      (item: MusicItemView): boolean => item.trackKey === this.selectedTrackKey)
    if (selected === undefined) {
      ToastUtil.show('请先选择一首音乐')
      return
    }
    const operate = new ProtocolMusicControlOperate()
    operate.switchFlag = true
    operate.status = status
    operate.curTime = this.curTime
    operate.totalTime = this.totalTime
    operate.volume = this.volume
    operate.musicName = this.stringToProtoBytes(selected.songName)
    operate.singerName = this.stringToProtoBytes(selected.singer)
    CreekManager.instance.setMusic(operate, (ok: boolean): void => {
      CreekLogger.info('MusicControlPage', `setMusic success: %{public}s`, `${ok}`)
      this.statusText = ok ? '设置成功' : '设置失败'
      ToastUtil.show(ok ? '设置音乐成功' : '设置音乐失败')
    }, (code: number, message: string): void => {
      CreekLogger.error('MusicControlPage', `setMusic failed: ${code}, %{public}s`, message)
      this.statusText = `设置失败(${code}): ${message}`
      ToastUtil.show('设置音乐失败')
    })
  }

  build() {
    Scroll() {
      Column() {
        Row() {
          Text('设备音乐列表')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Blank()
          Text('刷新')
            .fontSize(14)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .onClick(() => this.loadMusicList())
        }
        .width('100%')
        .padding({ top: 12, bottom: 8 })

        if (this.noticeEventText.length > 0) {
          Text(this.noticeEventText)
            .fontSize(12)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .alignSelf(ItemAlign.Start)
            .width('100%')
            .padding(10)
            .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
            .borderRadius(8)
            .margin({ bottom: 8 })
        }

        if (this.musicItems.length === 0) {
          Text('暂无音乐，请先在音乐上传页面添加')
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .width('100%')
            .padding(12)
            .backgroundColor('#ffeeeeee')
            .borderRadius(10)
        } else {
          ForEach(this.musicItems, (item: MusicItemView): void => {
            Row() {
              Column() {
                Text(item.songName.length > 0 ? item.songName : `音乐 ${item.trackKey}`)
                  .fontSize(14)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .alignSelf(ItemAlign.Start)
                Text(`${item.singer.length > 0 ? item.singer : '未知演唱者'} · trackKey=${item.trackKey}`)
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              if (this.selectedTrackKey === item.trackKey) {
                Text('已选')
                  .fontSize(12)
                  .fontColor(ColorUtils.PRIMARY_BLUE)
              }
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(this.selectedTrackKey === item.trackKey
              ? ColorUtils.SURFACE_TINT_BLUE : '#ffeeeeee')
            .borderRadius(10)
            .margin({ bottom: 8 })
            .onClick(() => this.selectMusic(item))
          }, (item: MusicItemView): string => `${item.trackKey}_${item.songName}_${item.singer}`)
        }

        if (this.selectedTrackKey >= 0) {
          Column() {
            Text('当前播放控制')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 20, bottom: 12 })

            Row() {
              Text(this.isPlaying ? '暂停' : '播放')
                .fontSize(15)
                .fontColor(ColorUtils.WHITE)
                .padding({ left: 24, right: 24, top: 10, bottom: 10 })
                .backgroundColor(ColorUtils.PRIMARY_BLUE)
                .borderRadius(8)
                .onClick(() => this.togglePlay())
              Blank()
              Text(`总时长(秒)`)
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_SECONDARY)
              TextInput({ text: `${this.totalTime}` })
                .width(70)
                .height(36)
                .type(InputType.Number)
                .onChange((value: string): void => {
                  const parsed: number = Number(value)
                  if (!Number.isNaN(parsed) && parsed > 0) {
                    this.totalTime = Math.round(parsed)
                    if (this.curTime > this.totalTime) {
                      this.curTime = this.totalTime
                    }
                  }
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Text(`播放进度: ${this.curTime} / ${this.totalTime} 秒`)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 18, bottom: 6 })
            Slider({
              value: this.curTime,
              min: 0,
              max: this.totalTime,
              step: 1,
              style: SliderStyle.OutSet
            })
              .width('100%')
              .onChange((value: number, mode: SliderChangeMode): void => {
                this.onProgressChange(value, mode)
              })

            Text(`音量: ${this.volume}`)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 18, bottom: 6 })
            Slider({ value: this.volume, min: 0, max: 10, step: 1, style: SliderStyle.OutSet })
              .width('100%')
              .onChange((value: number, mode: SliderChangeMode): void => {
                this.onVolumeChange(value, mode)
              })

            if (this.statusText.length > 0) {
              Text(this.statusText)
                .fontSize(12)
                .fontColor(ColorUtils.TEXT_TERTIARY)
                .alignSelf(ItemAlign.Start)
                .margin({ top: 14 })
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(10)
          .margin({ top: 8 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Off)
  }
}
