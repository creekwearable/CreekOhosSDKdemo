import { ColorUtils } from '../utils/ColorUtils';
import { CommonUtils } from '../utils/CommonUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import common from '@ohos.app.ability.common';
import picker from '@ohos.file.picker';
import fileIo from '@ohos.file.fs';
import {
  CreekLogger,
  CreekManager,
  CreekMusicModel,
  OperateMusicFileType,
  ProtocolMusicFileInquireReply,
  ProtocolMusicFileItem,
  ProtocolMusicFileOperate
} from 'mylibrary';

interface MusicItemView {
  trackKey: number;
  songName: string;
  singer: string;
}

@Component
export default struct MusicPage {
  @State fileName: string = ''
  @State songName: string = ''
  @State singer: string = 'default'
  @State progress: number = 0
  @State uploading: boolean = false
  @State musicItems: MusicItemView[] = []
  private fileData: Uint8Array = new Uint8Array(0)
  private firstProgressReceived: boolean = false
  private reloadTimerId: number = -1

  aboutToAppear(): void {
    this.loadMusicList()
  }

  aboutToDisappear(): void {
    this.clearReloadTimer()
    CreekManager.instance.cancelUploadTask()
  }

  private clearReloadTimer(): void {
    if (this.reloadTimerId >= 0) {
      clearTimeout(this.reloadTimerId)
      this.reloadTimerId = -1
    }
  }

  /** 上传完成后延迟刷新音乐列表，避开 Flutter 后台上传任务收尾与导入确认轮询 */
  private scheduleReloadMusicList(): void {
    this.clearReloadTimer()
    this.reloadTimerId = setTimeout((): void => {
      this.reloadTimerId = -1
      this.loadMusicList()
    }, 1000)
  }

  /** 选择本地音频文件 */
  private async selectFile(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const documentPicker = new picker.DocumentViewPicker(context)
      const options = new picker.DocumentSelectOptions()
      options.maxSelectNumber = 1
      const uris = await documentPicker.select(options)
      if (uris.length === 0) {
        return
      }
      const uri = uris[0]
      const stat = await fileIo.stat(uri)
      const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY)
      try {
        const buffer = new ArrayBuffer(stat.size)
        const full = new Uint8Array(buffer)
        let total = 0
        const chunkSize = 64 * 1024
        while (total < stat.size) {
          const readSize = Math.min(chunkSize, stat.size - total)
          const chunkBuffer = new ArrayBuffer(readSize)
          const bytesRead = await fileIo.read(file.fd, chunkBuffer)
          if (bytesRead <= 0) {
            break
          }
          full.set(new Uint8Array(chunkBuffer, 0, bytesRead), total)
          total += bytesRead
        }
        if (total !== stat.size) {
          throw new Error(`file read incomplete: ${total}/${stat.size}`)
        }
        this.fileData = new Uint8Array(buffer, 0, total)
      } finally {
        fileIo.closeSync(file)
      }
      const segments = uri.split('/')
      this.fileName = decodeURIComponent(segments[segments.length - 1])
      const dotIndex = this.fileName.lastIndexOf('.')
      this.songName = dotIndex > 0 ? this.fileName.substring(0, dotIndex) : this.fileName
      this.progress = 0
      CreekLogger.info('MusicPage', `selected file: %{public}s, bytes: %{public}d`, this.fileName, this.fileData.length)
    } catch (error) {
      CreekLogger.error('MusicPage', `select file failed: %{public}s`, `${error}`)
      ToastUtil.show('选择文件失败')
    }
  }

  /** 上传音乐 */
  private startUpload(): void {
    if (this.uploading) {
      return
    }
    if (this.fileData.length === 0) {
      ToastUtil.show('请先选择音乐文件')
      return
    }
    this.uploading = true
    this.progress = 0
    this.firstProgressReceived = false
    LoadingUtil.show()
    const music = new CreekMusicModel(this.songName.trim(), this.singer.trim())
    CreekManager.instance.musicUpload(music, this.fileData, (ok: boolean): void => {
      this.finishUpload()
      if (ok) {
        this.progress = 100
        ToastUtil.show('上传成功')
        this.scheduleReloadMusicList()
      }
    }, (code: number, message: string): void => {
      this.finishUpload()
      const detail: string = message.trim().length > 0 ? message : CommonUtils.uploadErrorMessage(code)
      CreekLogger.error('MusicPage', `musicUpload failed: ${code}, %{public}s`, detail)
      ToastUtil.show(`上传失败: ${detail}`)
    }, (value: number): void => {
      if (!this.firstProgressReceived) {
        this.firstProgressReceived = true
        LoadingUtil.hide()
      }
      if (value >= 0) {
        this.progress = value > 100 ? 100 : value
      }
    })
  }

  /** 取消上传 */
  private cancelUpload(): void {
    CreekManager.instance.cancelUploadTask()
    this.finishUpload()
    ToastUtil.show('已取消上传')
  }

  private finishUpload(): void {
    if (!this.firstProgressReceived) {
      LoadingUtil.hide()
    }
    this.uploading = false
  }

  /** 获取音乐列表并刷新展示 */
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
      CreekLogger.info('MusicPage', `getMusicList count: %{public}d`, items.length)
    }, (code: number, message: string): void => {
      CreekLogger.error('MusicPage', `getMusicList failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取音乐列表失败')
    })
  }

  /** 删除前先获取当前音乐列表，再按歌名+演唱者匹配对应曲目 */
  private deleteMusic(item: MusicItemView): void {
    CreekManager.instance.getMusicList(1, 50, (reply: ProtocolMusicFileInquireReply): void => {
      let target: ProtocolMusicFileItem | undefined = undefined
      for (let i: number = 0; i < reply.fileItems.length; i++) {
        const candidate: ProtocolMusicFileItem = reply.fileItems[i]
        if (CommonUtils.protoBytesToString(candidate.songName) === item.songName &&
          CommonUtils.protoBytesToString(candidate.singer) === item.singer) {
          target = candidate
          break
        }
      }
      if (target === undefined) {
        ToastUtil.show('当前列表中未找到该音乐')
        this.loadMusicList()
        return
      }
      const operate = new ProtocolMusicFileOperate()
      operate.operate = OperateMusicFileType.MUSIC_DELETE
      operate.trackItem.push(target)
      CreekManager.instance.delMusicList(operate, (ok: boolean): void => {
        ToastUtil.show(ok ? '删除成功' : '删除失败')
        this.loadMusicList()
      }, (code: number, message: string): void => {
        const detail: string = message.trim().length > 0 ? message : CommonUtils.uploadErrorMessage(code)
        CreekLogger.error('MusicPage', `delMusicList failed: ${code}, %{public}s`, detail)
        ToastUtil.show(`删除失败: ${detail}`)
      })
    }, (code: number, message: string): void => {
      CreekLogger.error('MusicPage', `getMusicList before delete failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取音乐列表失败，无法删除')
    })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Text('选择音频文件')
            .fontSize(16)
            .fontColor(ColorUtils.SYSTEM_BLUE)
            .padding({ bottom: 10 })
            .width('100%')
            .alignSelf(ItemAlign.Start)
            .onClick(() => this.selectFile())

          Text(this.fileName.length === 0 ? '未选择文件' : this.fileName)
            .fontSize(12)
            .fontColor(this.fileName.length === 0 ? ColorUtils.TEXT_PLACEHOLDER : ColorUtils.TEXT_PRIMARY)
            .width('100%')
            .padding(12)
            .backgroundColor(ColorUtils.SURFACE_MUTED)
            .borderRadius(10)

          TextInput({ placeholder: '歌名', text: this.songName })
            .width('100%')
            .margin({ top: 12 })
            .onChange((value: string): void => { this.songName = value })

          TextInput({ placeholder: '演唱者', text: this.singer })
            .width('100%')
            .margin({ top: 8 })
            .onChange((value: string): void => { this.singer = value })

          Text(`上传进度: ${this.progress}%`)
            .fontSize(14)
            .fontColor(ColorUtils.ERROR_RED)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 16, bottom: 8 })

          Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
            .width('100%')
            .height(8)

          Row() {
            Button('开始上传')
              .layoutWeight(1)
              .enabled(!this.uploading)
              .onClick(() => this.startUpload())
            Button('取消上传')
              .layoutWeight(1)
              .margin({ left: 12 })
              .enabled(this.uploading)
              .onClick(() => this.cancelUpload())
          }
          .width('100%')
          .margin({ top: 20 })

          Row() {
            Text('设备音乐列表')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
            Blank()
            Text('刷新列表')
              .fontSize(14)
              .fontColor(ColorUtils.SYSTEM_BLUE)
              .onClick(() => this.loadMusicList())
          }
          .width('100%')
          .margin({ top: 24, bottom: 8 })

          if (this.musicItems.length === 0) {
            Text('暂无音乐')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_PLACEHOLDER)
              .width('100%')
              .padding(12)
              .backgroundColor(ColorUtils.SURFACE_MUTED)
              .borderRadius(10)
          } else {
            ForEach(this.musicItems, (item: MusicItemView): void => {
              Row() {
                Column() {
                  Text(item.songName)
                    .fontSize(14)
                    .fontColor(ColorUtils.TEXT_PRIMARY)
                    .alignSelf(ItemAlign.Start)
                  Text(`${item.singer}  ·  trackKey=${item.trackKey}`)
                    .fontSize(11)
                    .fontColor(ColorUtils.TEXT_TERTIARY)
                    .alignSelf(ItemAlign.Start)
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Button('删除')
                  .fontSize(12)
                  .backgroundColor(ColorUtils.DANGER_RED)
                  .onClick(() => this.deleteMusic(item))
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 10, bottom: 10 })
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(10)
              .margin({ bottom: 8 })
            }, (item: MusicItemView): string => `${item.trackKey}_${item.songName}_${item.singer}`)
          }
        }
        .width('100%')
        .padding(16)
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Start)
      }
      .width('100%')
      .height('100%')
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.WHITE)
  }
}
