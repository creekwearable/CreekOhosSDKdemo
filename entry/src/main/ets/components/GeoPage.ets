import common from '@ohos.app.ability.common'
import fileIo from '@ohos.file.fs'
import picker from '@ohos.file.picker'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'
import GeoTrackPreviewPage, { GeoTrackStore } from './GeoTrackPreviewPage'
import { CreekLogger, CreekManager } from 'mylibrary'

const GEO_ID: number = 3
const SPORT_TYPE: number = 0
const DISTANCE: number = 0

@Component
export default struct GeoPage {
  @State private fileName: string = ''
  @State private progress: number = 0
  @State private uploading: boolean = false
  @State private timeLen: number = 0
  @State private statusText: string = ''
  @State private hasFile: boolean = false
  @State private revision: number = 0
  private gpxBytes: Uint8Array = new Uint8Array(0)
  private startMs: number = 0

  /** 选择本地 GPX 文件 */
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
        const data = new ArrayBuffer(stat.size)
        const full = new Uint8Array(data)
        let total: number = 0
        const chunkSize: number = 64 * 1024
        while (total < stat.size) {
          const chunkBuffer = new ArrayBuffer(Math.min(chunkSize, stat.size - total))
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
        this.gpxBytes = new Uint8Array(data, 0, total)
      } finally {
        fileIo.closeSync(file)
      }

      const segments: string[] = uri.split('/')
      this.fileName = decodeURIComponent(segments[segments.length - 1])
      GeoTrackStore.setBytes(this.gpxBytes)
      this.hasFile = true
      this.revision++
      this.progress = 0
      this.timeLen = 0
      this.statusText = ''
      CreekLogger.info('GeoPage', `selected file: %{public}s`, this.fileName)
    } catch (error) {
      CreekLogger.error('GeoPage', `select file failed: %{public}s`, `${error}`)
      ToastUtil.show(`选择文件失败: ${error}`)
    }
  }

  /** 编码 GPX 并上传到手表 */
  private startUpload(): void {
    if (this.uploading) {
      return
    }
    if (this.gpxBytes.length === 0) {
      ToastUtil.show('File is empty')
      return
    }

    this.uploading = true
    this.progress = 0
    this.timeLen = 0
    this.statusText = '正在编码路线...'

    CreekManager.instance.getGPXEncodeUint8List(this.gpxBytes, GEO_ID, SPORT_TYPE, DISTANCE,
      (encoded: Uint8Array): void => {
        if (encoded.length === 0) {
          this.uploading = false
          this.statusText = 'GPX 编码失败'
          ToastUtil.show('GPX 编码失败')
          return
        }
        this.statusText = '正在上传路线...'
        this.startMs = Date.now()
        CreekManager.instance.uploadGeo(encoded, GEO_ID,
          (ok: boolean): void => {
            this.uploading = false
            if (ok) {
              this.progress = 100
              this.timeLen = Math.floor((Date.now() - this.startMs) / 1000)
              this.statusText = '上传成功'
              ToastUtil.show('上传成功')
            } else {
              this.statusText = '上传失败'
              ToastUtil.show('上传失败')
            }
          }, (code: number, message: string): void => {
            this.uploading = false
            const detail: string = message.trim().length > 0 ? message : CommonUtils.uploadErrorMessage(code)
            this.statusText = `上传失败(${code}): ${detail}`
            CreekLogger.error('GeoPage', `upload geo failed: ${code}, %{public}s`, detail)
            ToastUtil.show(`上传失败: ${detail}`)
          }, (progress: number): void => {
            this.progress = progress
          })
      }, (code: number, message: string): void => {
        this.uploading = false
        this.statusText = `GPX 编码失败(${code}): ${message}`
        CreekLogger.error('GeoPage', `gpx encode failed: ${code}, %{public}s`, message)
        ToastUtil.show('GPX 编码失败')
      })
  }

  /** 构建 GPX 页面 */
  build() {
    Scroll() {
      Column() {
        Row() {
          Text('上传进度: ' + this.progress)
            .fontSize(15)
            .fontColor('#ffff3b3b')
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({ top: 12, right: 4, bottom: 16 })

        Text('选择文件')
          .fontSize(15)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .width('100%')
          .onClick(() => this.selectFile())

        Row() {
          Text(this.fileName.length > 0 ? this.fileName : '未选择文件')
            .fontSize(14)
            .fontColor(this.fileName.length > 0 ? ColorUtils.TEXT_PRIMARY : ColorUtils.TEXT_TERTIARY)
            .padding(8)
        }
        .width('100%')
        .height(32)
        .backgroundColor('#ffeeeeee')
        .borderRadius(10)
        .margin({ top: 8 })

        if (this.hasFile) {
          GeoTrackPreviewPage({
            fileName: this.fileName,
            revision: this.revision
          })
            .width('100%')
            .margin({ top: 20 })
        }

        if (this.timeLen > 0) {
          Text(`上传耗时: ${this.timeLen} s`)
            .fontSize(15)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .width('100%')
            .margin({ top: 24 })
        }

        if (this.statusText.length > 0) {
          Text(this.statusText)
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .width('100%')
            .margin({ top: 16 })
        }

        Text(this.uploading ? '上传中...' : '开始上传')
          .fontSize(15)
          .fontColor(this.uploading ? ColorUtils.TEXT_TERTIARY : ColorUtils.PRIMARY_BLUE)
          .width('100%')
          .margin({ top: 24 })
          .onClick(() => this.startUpload())

        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(6)
          .margin({ top: 20 })
          .color(ColorUtils.PRIMARY_BLUE)
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 12 })
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Off)
  }
}
