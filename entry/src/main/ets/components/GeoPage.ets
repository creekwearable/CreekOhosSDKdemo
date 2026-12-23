import common from '@ohos.app.ability.common'
import fileIo from '@ohos.file.fs'
import picker from '@ohos.file.picker'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'
import GeoTrackPreviewPage, { GeoTrackStore } from './GeoTrackPreviewPage'
import {
  CreekLogger,
  CreekManager,
  GeobinOperateType,
  ProtocolGeobinInquireReply,
  ProtocolGeobinOperate
} from 'mylibrary'

interface GeoListItemView {
  geobinId: bigint;
  geobinName: string;
  geobinSize: number;
}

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
  @State private geoItems: GeoListItemView[] = []
  private gpxBytes: Uint8Array = new Uint8Array(0)
  private startMs: number = 0
  private reloadTimerId: number = -1

  aboutToAppear(): void {
    this.loadGeoList()
  }

  aboutToDisappear(): void {
    this.clearReloadTimer()
  }

  private clearReloadTimer(): void {
    if (this.reloadTimerId >= 0) {
      clearTimeout(this.reloadTimerId)
      this.reloadTimerId = -1
    }
  }

  /** 上传完成后延迟刷新路线列表，避开后台上传任务收尾 */
  private scheduleReloadGeoList(): void {
    this.clearReloadTimer()
    this.reloadTimerId = setTimeout((): void => {
      this.reloadTimerId = -1
      this.loadGeoList()
    }, 1000)
  }

  /** 获取当前已存在的路线列表 */
  private loadGeoList(): void {
    CreekManager.instance.getGeo((reply: ProtocolGeobinInquireReply): void => {
      const items: GeoListItemView[] = []
      for (let i: number = 0; i < reply.listItem.length; i++) {
        const item = reply.listItem[i]
        items.push({
          geobinId: item.geobinId,
          geobinName: CommonUtils.protoBytesToString(item.geobinName),
          geobinSize: item.geobinSize
        })
      }
      this.geoItems = items
      CreekLogger.info('GeoPage', `getGeo count: %{public}d`, items.length)
    }, (code: number, message: string): void => {
      CreekLogger.error('GeoPage', `getGeo failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取路线列表失败')
    })
  }

  /** 删除前先获取当前路线列表，再按名称+id 匹配对应项删除 */
  private deleteGeo(item: GeoListItemView): void {
    CreekManager.instance.getGeo((reply: ProtocolGeobinInquireReply): void => {
      let matched: boolean = false
      for (let i: number = 0; i < reply.listItem.length; i++) {
        const candidate = reply.listItem[i]
        if (candidate.geobinId === item.geobinId &&
          CommonUtils.protoBytesToString(candidate.geobinName) === item.geobinName) {
          matched = true
          const operate = new ProtocolGeobinOperate()
          operate.operate = GeobinOperateType.GEOBIN_OPERATE_TYPE_DELETE
          operate.geobinItems.push(candidate)
          CreekManager.instance.delGeo(operate, (ok: boolean): void => {
            ToastUtil.show(ok ? '删除路线成功' : '删除路线失败')
            if (ok) {
              this.loadGeoList()
            }
          }, (code: number, message: string): void => {
            CreekLogger.error('GeoPage', `delGeo failed: ${code}, %{public}s`, message)
            ToastUtil.show('删除路线失败')
          })
          break
        }
      }
      if (!matched) {
        ToastUtil.show('当前列表中未找到该路线')
        this.loadGeoList()
      }
    }, (code: number, message: string): void => {
      CreekLogger.error('GeoPage', `getGeo before delete failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取路线列表失败，无法删除')
    })
  }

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

  /** 生成大于 32 位的 geoId：毫秒时间戳约 41 位且高 32 位非 0，保证地图包 high32 有效且每次上传唯一 */
  private nextGeoId(): number {
    return Date.now()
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
    const geoId: number = this.nextGeoId()
    CreekLogger.info('GeoPage', `upload geoId: %{public}d`, geoId)

    CreekManager.instance.getGPXEncodeUint8List(this.gpxBytes, geoId, SPORT_TYPE, DISTANCE,
      (encoded: Uint8Array): void => {
        if (encoded.length === 0) {
          this.uploading = false
          this.statusText = 'GPX 编码失败'
          ToastUtil.show('GPX 编码失败')
          return
        }
        this.statusText = '正在上传路线...'
        this.startMs = Date.now()
        CreekManager.instance.uploadGeo(encoded, geoId,
          (ok: boolean): void => {
            this.uploading = false
            if (ok) {
              this.progress = 100
              this.timeLen = Math.floor((Date.now() - this.startMs) / 1000)
              this.statusText = '上传成功'
              ToastUtil.show('上传成功')
              this.scheduleReloadGeoList()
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

        Row() {
          Text('当前路线列表')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Blank()
          Text('刷新')
            .fontSize(14)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .onClick(() => this.loadGeoList())
        }
        .width('100%')
        .margin({ top: 28, bottom: 8 })

        if (this.geoItems.length === 0) {
          Text('暂无路线')
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .width('100%')
            .padding(12)
            .backgroundColor('#ffeeeeee')
            .borderRadius(10)
        } else {
          ForEach(this.geoItems, (item: GeoListItemView): void => {
            Row() {
              Column() {
                Text(item.geobinName.length > 0 ? item.geobinName : `路线 ${item.geobinId}`)
                  .fontSize(14)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .alignSelf(ItemAlign.Start)
                Text(`id=${item.geobinId} · ${CommonUtils.formatBytes(item.geobinSize)}`)
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Text('删除')
                .fontSize(13)
                .fontColor(ColorUtils.ERROR_RED)
                .padding({ left: 8, right: 4, top: 6, bottom: 6 })
                .onClick(() => this.deleteGeo(item))
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor('#ffeeeeee')
            .borderRadius(10)
            .margin({ bottom: 8 })
          }, (item: GeoListItemView): string => `${item.geobinId}_${item.geobinName}_${item.geobinSize}`)
        }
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
