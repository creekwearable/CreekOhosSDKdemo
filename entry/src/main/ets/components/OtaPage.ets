import { ColorUtils } from '../utils/ColorUtils';
import { CommonUtils } from '../utils/CommonUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import common from '@ohos.app.ability.common';
import picker from '@ohos.file.picker';
import fileIo from '@ohos.file.fs';
import { CreekLogger, CreekManager } from 'mylibrary';

@Component
export default struct OtaPage {
  @State fileName: string = ''
  @State progress: number = 0
  @State uploading: boolean = false
  @State elapsedSeconds: number = 0
  private fileUri: string = ''
  private fileData: Uint8Array = new Uint8Array(0)
  private startMs: number = 0
  private timerId: number = -1
  private firstProgressReceived: boolean = false

  aboutToDisappear(): void {
    this.clearTimer()
  }

  /** 选择本地文件 */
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
        CreekLogger.info('OtaPage', `read file bytes: ${total}/${stat.size}`)
      } finally {
        fileIo.closeSync(file)
      }
      this.fileUri = uri
      const segments = uri.split('/')
      this.fileName = decodeURIComponent(segments[segments.length - 1])
      this.progress = 0
      this.elapsedSeconds = 0
      CreekLogger.info('OtaPage', `selected file: %{public}s`, this.fileName)
    } catch (error) {
      CreekLogger.error('OtaPage', `select file failed: %{public}s`, `${error}`)
      ToastUtil.show('选择文件失败')
    }
  }

  /** 开始上传 */
  private startUpload(): void {
    if (this.uploading) {
      return
    }
    if (this.fileData.length === 0) {
      ToastUtil.show('请先选择文件')
      return
    }
    this.uploading = true
    this.progress = 0
    this.elapsedSeconds = 0
    this.firstProgressReceived = false
    this.startMs = Date.now()
    this.startTimer()
    LoadingUtil.show()

    CreekManager.instance.cancelUploadTask()
    CreekManager.instance.uploadFile(this.fileName, this.fileData, (ok: boolean): void => {
      if (!ok) {
        return
      }
      this.finishUpload()
      this.progress = 100
      ToastUtil.show('上传成功')
    }, (code: number, message: string): void => {
      this.finishUpload()
      const detail: string = message.trim().length > 0 ? message : CommonUtils.uploadErrorMessage(code)
      CreekLogger.error('OtaPage', `upload failed: ${code}, %{public}s`, detail)
      const text = code === 17
        ? '上传失败: 设备忙，请稍后重试或重启设备'
        : `上传失败: ${detail}`
      ToastUtil.show(text)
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

  /** 上传结束处理 */
  private finishUpload(): void {
    if (!this.firstProgressReceived) {
      LoadingUtil.hide()
    }
    this.uploading = false
    this.clearTimer()
  }

  /** 启动耗时计时 */
  private startTimer(): void {
    this.clearTimer()
    this.timerId = setInterval((): void => {
      this.elapsedSeconds = Math.floor((Date.now() - this.startMs) / 1000)
    }, 1000)
  }

  /** 清理耗时计时 */
  private clearTimer(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId)
      this.timerId = -1
    }
  }

  build() {
    Column() {
      Text('File upload')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding({ left: 16, right: 16, top: 16 })

      Column() {
        Text('选择文件')
          .fontSize(16)
          .fontColor(ColorUtils.SYSTEM_BLUE)
          .padding({ bottom: 10 })
          .width('100%')
          .onClick(() => this.selectFile())

        Text(this.fileName.length === 0 ? '未选择文件' : this.fileName)
          .fontSize(12)
          .fontColor(this.fileName.length === 0 ? ColorUtils.TEXT_PLACEHOLDER : ColorUtils.TEXT_PRIMARY)
          .width('100%')
          .padding(12)
          .backgroundColor(ColorUtils.SURFACE_MUTED)
          .borderRadius(10)

        Text(`Upload progress: ${this.progress}%`)
          .fontSize(14)
          .fontColor(ColorUtils.ERROR_RED)
          .margin({ top: 16, bottom: 8 })

        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(8)

        Text(`Upload time: ${this.elapsedSeconds} s`)
          .fontSize(14)
          .fontColor(ColorUtils.SUCCESS_GREEN)
          .margin({ top: 12 })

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
      }
      .width('100%')
      .padding(16)
      .margin({ left: 15, right: 15, bottom: 15 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.WHITE)
  }
}
