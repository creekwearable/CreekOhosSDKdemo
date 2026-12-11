import buffer from '@ohos.buffer'
import common from '@ohos.app.ability.common'
import fileIo from '@ohos.file.fs'
import image from '@ohos.multimedia.image'
import media from '@ohos.multimedia.media'
import photoAccessHelper from '@ohos.file.photoAccessHelper'
import zlib from '@ohos.zlib'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CreekDialModel,
  CreekGlobal,
  CreekLogger,
  CreekManager,
  ProtocolDeviceInfo,
  dialPlatformFromValue
} from 'mylibrary'

const SHAPE_SQUARE: number = 0
const SHAPE_ROUND: number = 1
const DEV_TYPE_RING: number = 2

interface CreekVideoDialParseModelCompat {
  videoImagePaths: string[]
  appColors: string[]
  clockPositionImagePaths: string[]
  videoSelectIndex: number
  colorSelectIndexList: number[]
  clockPositionSelectIndexList: number[]
  previewImageBytes: string
  videoPath: string
}

interface VideoManagerCompat {
  parseVideoDial(path: string, dialModel: CreekDialModel,
    success: (data: Object) => void, failure?: (code: number, message: string) => void): void
  setVideoDial(videoPath: string, startSecond: number, endSecond: number,
    cropW: number, cropH: number, cropX: number, cropY: number,
    success: (data: Object) => void, failure?: (code: number, message: string) => void): void
  setCurrentVideoColor(videoSelectIndex: number, colorSelectIndex: number,
    success: (data: Object) => void, failure?: (code: number, message: string) => void): void
  setCurrentVideoClockPosition(videoSelectIndex: number, clockPositionSelectIndex: number,
    success: (data: Object) => void, failure?: (code: number, message: string) => void): void
  encodeVideoDial(success: (data: Object) => void,
    failure?: (code: number, message: string) => void): void
}

function asStringCompat(value: Object | undefined, fallback: string = ''): string {
  return typeof value === 'string' ? value as string : fallback
}

function asNumberCompat(value: Object | undefined, fallback: number = 0): number {
  return typeof value === 'number' ? value as number : fallback
}

function asStringArrayCompat(value: Object | undefined): string[] {
  const result: string[] = []
  if (value !== undefined && Array.isArray(value)) {
    const items: Object[] = value as Object[]
    for (const item of items) {
      result.push(asStringCompat(item))
    }
  }
  return result
}

function asNumberArrayCompat(value: Object | undefined): number[] {
  const result: number[] = []
  if (value !== undefined && Array.isArray(value)) {
    const items: Object[] = value as Object[]
    for (const item of items) {
      result.push(asNumberCompat(item))
    }
  }
  return result
}

function parseCreekVideoDialParseModelCompat(text: string): CreekVideoDialParseModelCompat {
  const root: Record<string, Object> = JSON.parse(text) as Record<string, Object>
  return {
    videoImagePaths: asStringArrayCompat(root['videoImagePaths']),
    appColors: asStringArrayCompat(root['appColors']),
    clockPositionImagePaths: asStringArrayCompat(root['clockPositionImagePaths']),
    videoSelectIndex: asNumberCompat(root['videoSelectIndex']),
    colorSelectIndexList: asNumberArrayCompat(root['colorSelectIndexList']),
    clockPositionSelectIndexList: asNumberArrayCompat(root['clockPositionSelectIndexList']),
    previewImageBytes: asStringCompat(root['previewImageBytes']),
    videoPath: asStringCompat(root['videoPath'])
  }
}

interface VideoProbeResult {
  width: number
  height: number
  duration: number
}

interface VideoCropRect {
  width: number
  height: number
  x: number
  y: number
}

@Component
export default struct VideoDialPage {
  @State private model: CreekVideoDialParseModelCompat | null = null
  @State private statusText: string = '准备解析视频表盘...'
  @State private processing: boolean = false
  @State private installing: boolean = false
  @State private videoSrc: string = ''
  @State private shape: number = SHAPE_ROUND
  private videoController: VideoController = new VideoController()
  private cacheDir: string = ''
  private dialWidth: number = 454
  private dialHeight: number = 454
  private dialAngle: number = 180

  /** 页面出现时加载设备信息并解析模板 */
  aboutToAppear(): void {
    this.loadDeviceInfo()
  }

  /** 页面退出时停止视频播放 */
  aboutToDisappear(): void {
    this.videoController.stop()
  }

  /** 兼容公开版 SDK 中尚未声明的视频接口 */
  private videoManager(): VideoManagerCompat {
    return CreekManager.instance as Object as VideoManagerCompat
  }

  /** 将 #RRGGBB 字符串转换为 ArkTS 颜色值 */
  private colorValue(value: string): number {
    if (value.startsWith('#') && value.length >= 7) {
      return parseInt('ff' + value.substring(1), 16)
    }
    return 0xff999999
  }

  /** 为本地路径补充 file:// 前缀 */
  private filePath(path: string): string {
    return path.startsWith('file://') ? path : `file://${path}`
  }

  /** 将 base64 图片数据转换为 PixelMap */
  private base64PixelMap(base64: string | undefined): image.PixelMap | null {
    if (base64 === undefined || base64.length === 0) {
      return null
    }
    try {
      const bytes = buffer.from(base64 as string, 'base64')
      const data: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset,
        bytes.byteOffset + bytes.length) as ArrayBuffer
      return image.createImageSource(data).createPixelMapSync()
    } catch (error) {
      CreekLogger.error('VideoDialPage', `decode preview failed: %{public}s`, `${error}`)
      return null
    }
  }

  /** 获取表盘预览图 PixelMap */
  private previewPixelMap(): image.PixelMap | null {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null) {
      return null
    }
    return this.base64PixelMap((model as CreekVideoDialParseModelCompat).previewImageBytes)
  }

  /** 根据设备尺寸选择视频表盘模板名 */
  private templateName(width: number, height: number, angle: number): string {
    const radius: number = angle > 0 ? angle : 180
    if (Math.floor(width / radius) === Math.floor(height / radius)) {
      return 'video_circle'
    }
    return 'video_square'
  }

  /** 获取用于隔离缓存目录的设备 MAC 标识 */
  private deviceDirName(): string {
    const raw: string =
      CreekGlobal.blueDeviceInfo?.macAddress ?? CreekGlobal.blueDeviceInfo?.device?.id ?? 'default'
    const normalized: string = raw.replace(/[^0-9a-f]/gi, '').toLowerCase()
    return normalized.length > 0 ? normalized : 'default'
  }

  /** 优先使用全局设备信息，否则重新查询 */
  private loadDeviceInfo(): void {
    const cached: ProtocolDeviceInfo | null = CreekGlobal.deviceModel
    if (cached !== null) {
      this.applyDeviceInfo(cached)
      return
    }
    CreekManager.instance.getDeviceInfo((data: Object): void => {
      this.applyDeviceInfo(data as ProtocolDeviceInfo)
    }, (code: number, message: string): void => {
      this.statusText = `获取设备信息失败(${code}): ${message}`
      ToastUtil.show('获取设备信息失败')
    })
  }

  /** 根据设备类型判断是否支持表盘 */
  private applyDeviceInfo(info: ProtocolDeviceInfo): void {
    this.shape = info.shape
    if (info.devType === DEV_TYPE_RING) {
      this.statusText = '当前设备不支持表盘'
      return
    }
    this.parseTemplate(info)
  }

  /** 解压并解析视频表盘模板 */
  private async parseTemplate(info: ProtocolDeviceInfo): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const sizeInfo = info.sizeInfo
      const width: number = sizeInfo?.width ?? 454
      const height: number = sizeInfo?.height ?? 454
      const angle: number = sizeInfo?.angle ?? 180
      this.dialWidth = width
      this.dialHeight = height
      this.dialAngle = angle
      const dialModel: CreekDialModel = {
        width: width,
        height: height,
        radius: angle,
        platform: dialPlatformFromValue(info.platform)
      }
      const name: string = this.templateName(width, height, angle)
      this.statusText = `正在解压 ${name} 模板...`
      this.cacheDir = await this.extractTemplate(context, name)

      this.statusText = `正在解析 ${name} 模板...`
      this.videoManager().parseVideoDial(this.cacheDir, dialModel,
        (data: Object): void => {
          this.applyModel(data)
          this.statusText = '视频表盘已就绪，点击表盘选择视频'
        }, (code: number, message: string): void => {
          this.statusText = `模板解析失败(${code}): ${message}`
          CreekLogger.error('VideoDialPage', `parseVideoDial failed: ${code}, %{public}s`, message)
          ToastUtil.show('视频表盘解析失败')
        })
    } catch (error) {
      this.statusText = `读取模板失败: ${error}`
      CreekLogger.error('VideoDialPage', `read video template failed: %{public}s`, `${error}`)
    }
  }

  /** 解压视频模板到应用沙箱，返回模板目录 */
  private async extractTemplate(context: common.UIAbilityContext, name: string): Promise<string> {
    const root: string = `${context.filesDir}/creek/${this.deviceDirName()}`
    const destination: string = `${root}/${name}`
    const dialJson: string = `${destination}/firmware/dial.json`
    if (!fileIo.accessSync(root)) {
      fileIo.mkdirSync(root, true)
    }
    if (fileIo.accessSync(dialJson)) {
      this.removeMacMeta(root)
      return destination
    }
    if (fileIo.accessSync(destination)) {
      this.removePath(destination)
    }
    const zipBytes: Uint8Array = context.resourceManager.getRawFileContentSync(`dial/${name}.zip`)
    const zipPath: string = `${context.filesDir}/creek/${name}.zip`
    this.writeBytes(zipPath, zipBytes)
    await zlib.decompressFile(zipPath, root)
    this.removeMacMeta(root)
    if (!fileIo.accessSync(dialJson)) {
      throw new Error('解压后未找到 firmware/dial.json')
    }
    return destination
  }

  /** 将字节写入文件 */
  private writeBytes(path: string, bytes: Uint8Array): void {
    const file = fileIo.openSync(path,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC | fileIo.OpenMode.WRITE_ONLY)
    try {
      const data: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset,
        bytes.byteOffset + bytes.length) as ArrayBuffer
      fileIo.writeSync(file.fd, data)
    } finally {
      fileIo.closeSync(file.fd)
    }
  }

  /** 递归删除 macOS 压缩包元数据 */
  private removeMacMeta(path: string): void {
    if (!fileIo.accessSync(path)) {
      return
    }
    const stat = fileIo.statSync(path)
    if (!stat.isDirectory()) {
      return
    }
    const names: string[] = fileIo.listFileSync(path)
    for (const name of names) {
      const child: string = `${path}/${name}`
      if (name === '__MACOSX' || name === '.DS_Store' || name.startsWith('._')) {
        this.removePath(child)
      } else {
        this.removeMacMeta(child)
      }
    }
  }

  /** 删除文件或目录 */
  private removePath(path: string): void {
    if (!fileIo.accessSync(path)) {
      return
    }
    const stat = fileIo.statSync(path)
    if (!stat.isDirectory()) {
      fileIo.unlinkSync(path)
      return
    }
    const names: string[] = fileIo.listFileSync(path)
    for (const name of names) {
      this.removePath(`${path}/${name}`)
    }
    fileIo.rmdirSync(path)
  }

  /** 解析桥接返回的视频表盘模型 */
  private applyModel(data: Object): void {
    try {
      const model: CreekVideoDialParseModelCompat = parseCreekVideoDialParseModelCompat(data as string)
      this.model = model
      if (model.videoPath.length > 0) {
        this.videoSrc = this.filePath(model.videoPath)
      }
    } catch (error) {
      this.statusText = `解析表盘模型失败: ${error}`
      CreekLogger.error('VideoDialPage', `parse model failed: %{public}s`, `${error}`)
    }
  }

  /** 复制模型数组以触发 ArkUI 状态刷新 */
  private refreshModel(): void {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model !== null) {
      this.model = {
        videoImagePaths: [...model.videoImagePaths],
        appColors: [...model.appColors],
        clockPositionImagePaths: [...model.clockPositionImagePaths],
        videoSelectIndex: model.videoSelectIndex,
        colorSelectIndexList: [...model.colorSelectIndexList],
        clockPositionSelectIndexList: [...model.clockPositionSelectIndexList],
        previewImageBytes: model.previewImageBytes,
        videoPath: model.videoPath
      }
    }
  }

  /** 从相册 URI 复制视频到应用沙箱 */
  private copyVideo(uri: string, destination: string): void {
    const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY)
    const target = fileIo.openSync(destination,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC | fileIo.OpenMode.WRITE_ONLY)
    try {
      const chunk: ArrayBuffer = new ArrayBuffer(1024 * 1024)
      while (true) {
        const size: number = fileIo.readSync(source.fd, chunk)
        if (size <= 0) {
          break
        }
        fileIo.writeSync(target.fd, chunk.slice(0, size))
      }
    } finally {
      fileIo.closeSync(source.fd)
      fileIo.closeSync(target.fd)
    }
  }

  /** 读取视频宽高和时长 */
  private async probeVideo(path: string): Promise<VideoProbeResult> {
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY)
    try {
      const extractor = await media.createAVMetadataExtractor()
      try {
        extractor.fdSrc = { fd: file.fd }
        const metadata = await extractor.fetchMetadata()
        return {
          width: Number(metadata.videoWidth ?? '0'),
          height: Number(metadata.videoHeight ?? '0'),
          duration: Math.floor(Number(metadata.duration ?? '0') / 1000)
        }
      } finally {
        await extractor.release()
      }
    } finally {
      fileIo.closeSync(file.fd)
    }
  }

  /** 获取视频扩展名 */
  private videoExtension(uri: string): string {
    const clean: string = uri.split('?')[0]
    const slashIndex: number = clean.lastIndexOf('/')
    const name: string = slashIndex >= 0 ? clean.substring(slashIndex + 1) : clean
    const dotIndex: number = name.lastIndexOf('.')
    if (dotIndex > 0 && dotIndex < name.length - 1) {
      const extension: string = name.substring(dotIndex + 1).toLowerCase()
      if (/^[a-z0-9]+$/.test(extension)) {
        return extension
      }
    }
    return 'mp4'
  }

  /** 按表盘比例计算居中裁剪区域 */
  private centerCrop(width: number, height: number): VideoCropRect {
    const targetWidth: number = this.dialWidth > 0 ? this.dialWidth : 1
    const targetHeight: number = this.dialHeight > 0 ? this.dialHeight : 1
    const targetRatio: number = targetWidth / targetHeight
    const sourceRatio: number = width / height
    if (sourceRatio > targetRatio) {
      const cropWidth: number = height * targetRatio
      return { width: cropWidth, height: height, x: (width - cropWidth) / 2, y: 0 }
    }
    const cropHeight: number = width / targetRatio
    return { width: width, height: cropHeight, x: 0, y: (height - cropHeight) / 2 }
  }

  /** 选择视频，复制到沙箱后裁剪抽帧 */
  private async selectVideo(): Promise<void> {
    if (this.processing) {
      return
    }
    try {
      const options = new photoAccessHelper.PhotoSelectOptions()
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.VIDEO_TYPE
      options.maxSelectNumber = 1
      const picker = new photoAccessHelper.PhotoViewPicker()
      const result = await picker.select(options)
      if (result.photoUris.length === 0) {
        return
      }

      this.processing = true
      this.statusText = '正在处理视频...'
      const context = getContext(this) as common.UIAbilityContext
      const root: string = `${context.filesDir}/creek`
      if (!fileIo.accessSync(root)) {
        fileIo.mkdirSync(root, true)
      }
      const sourcePath: string = `${root}/video_source.${this.videoExtension(result.photoUris[0])}`
      this.copyVideo(result.photoUris[0], sourcePath)

      const probe = await this.probeVideo(sourcePath)
      if (probe.width <= 0 || probe.height <= 0) {
        throw new Error('视频尺寸无效')
      }
      const crop: VideoCropRect = this.centerCrop(probe.width, probe.height)
      const seconds: number = Math.max(1, Math.min(5, probe.duration))

      this.videoManager().setVideoDial(sourcePath, 0, seconds,
        crop.width, crop.height, crop.x, crop.y,
        (data: Object): void => {
          const videoPath: string = data as string
          const model: CreekVideoDialParseModelCompat | null = this.model
          if (model !== null) {
            model.videoPath = videoPath
            this.refreshModel()
          }
          if (videoPath.length > 0) {
            this.videoSrc = this.filePath(videoPath)
          }
          this.processing = false
          this.statusText = '视频已设置'
          this.refreshSelectedSettings()
        }, (code: number, message: string): void => {
          this.processing = false
          this.statusText = `视频处理失败(${code}): ${message}`
          CreekLogger.error('VideoDialPage', `setVideoDial failed: ${code}, %{public}s`, message)
          ToastUtil.show('视频处理失败')
        })
    } catch (error) {
      this.processing = false
      this.statusText = `视频处理失败: ${error}`
      CreekLogger.error('VideoDialPage', `select video failed: %{public}s`, `${error}`)
      ToastUtil.show(`视频处理失败: ${error}`)
    }
  }

  /** 按当前模型状态重新应用颜色和时钟位置 */
  private refreshSelectedSettings(): void {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null) {
      return
    }
    const selected: number = model.videoSelectIndex
    if (selected < model.appColors.length && selected < model.colorSelectIndexList.length) {
      this.videoManager().setCurrentVideoColor(selected, model.colorSelectIndexList[selected],
        (data: Object): void => {
          this.applyModel(data)
          this.refreshClockPosition()
        }, (code: number, message: string): void => {
          CreekLogger.error('VideoDialPage', `refresh color failed: ${code}, %{public}s`, message)
          this.refreshClockPosition()
        })
      return
    }
    this.refreshClockPosition()
  }

  /** 重新应用当前时钟位置 */
  private refreshClockPosition(): void {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null) {
      return
    }
    const selected: number = model.videoSelectIndex
    if (selected >= model.clockPositionSelectIndexList.length) {
      return
    }
    this.videoManager().setCurrentVideoClockPosition(selected,
      model.clockPositionSelectIndexList[selected],
      (data: Object): void => {
        this.applyModel(data)
      }, (code: number, message: string): void => {
        CreekLogger.error('VideoDialPage', `refresh position failed: ${code}, %{public}s`, message)
      })
  }

  /** 切换当前视频表盘颜色 */
  private selectColor(index: number): void {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null || model.colorSelectIndexList.length <= model.videoSelectIndex ||
      model.colorSelectIndexList[model.videoSelectIndex] === index) {
      return
    }
    model.colorSelectIndexList[model.videoSelectIndex] = index
    this.refreshModel()
    this.videoManager().setCurrentVideoColor(model.videoSelectIndex, index,
      (data: Object): void => {
        this.applyModel(data)
      }, (code: number, message: string): void => {
        CreekLogger.error('VideoDialPage', `set color failed: ${code}, %{public}s`, message)
        ToastUtil.show('切换颜色失败')
      })
  }

  /** 切换当前视频表盘时钟位置 */
  private selectPosition(index: number): void {
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null || model.clockPositionSelectIndexList.length <= model.videoSelectIndex ||
      model.clockPositionSelectIndexList[model.videoSelectIndex] === index) {
      return
    }
    model.clockPositionSelectIndexList[model.videoSelectIndex] = index
    this.refreshModel()
    this.videoManager().setCurrentVideoClockPosition(model.videoSelectIndex, index,
      (data: Object): void => {
        this.applyModel(data)
      }, (code: number, message: string): void => {
        CreekLogger.error('VideoDialPage', `set clock position failed: ${code}, %{public}s`, message)
        ToastUtil.show('切换时钟位置失败')
      })
  }

  /** 编码并上传视频表盘 */
  private install(): void {
    if (this.installing) {
      return
    }
    const model: CreekVideoDialParseModelCompat | null = this.model
    if (model === null || model.videoPath.length === 0) {
      ToastUtil.show('请先选择视频')
      return
    }
    this.installing = true
    this.statusText = '正在编码视频表盘...'
    this.videoManager().encodeVideoDial((data: Object): void => {
      const bytes: Uint8Array = data as Uint8Array
      this.statusText = `编码完成，共 ${bytes.length} 字节，开始上传`
      CreekManager.instance.uploadFile('video.bin', bytes,
        (ok: boolean): void => {
          this.installing = false
          this.statusText = ok ? '视频表盘安装成功' : '视频表盘安装失败'
          ToastUtil.show(this.statusText)
        }, (code: number, message: string): void => {
          this.installing = false
          this.statusText = `上传失败(${code}): ${message}`
          CreekLogger.error('VideoDialPage', `upload failed: ${code}, %{public}s`, message)
          ToastUtil.show('视频表盘安装失败')
        }, (progress: number): void => {
          this.statusText = `上传进度: ${progress}%`
        })
    }, (code: number, message: string): void => {
      this.installing = false
      this.statusText = `编码失败(${code}): ${message}`
      CreekLogger.error('VideoDialPage', `encode failed: ${code}, %{public}s`, message)
      ToastUtil.show('视频表盘编码失败')
    })
  }

  /** 视频预览组件 */
  @Builder
  Preview() {
    Stack() {
      if (this.videoSrc.length > 0) {
        Video({
          src: this.videoSrc,
          controller: this.videoController
        })
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .autoPlay(true)
          .loop(true)
          .muted(true)
          .controls(false)
          .onPrepared((info: PreparedInfo): void => {
            this.videoController.start()
          })
      } else {
        Text('+')
          .fontSize(42)
          .fontColor(ColorUtils.WHITE)
      }

      if (this.previewPixelMap() !== null) {
        Image(this.previewPixelMap() as image.PixelMap)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Fill)
      }
    }
    .width(180)
    .height(180)
    .backgroundColor(0xff000000)
    .borderRadius(this.shape === SHAPE_ROUND ? 90 : 24)
    .clip(true)
    .margin({ top: 12 })
    .onClick(() => this.selectVideo())
  }

  /** 颜色选择组件 */
  @Builder
  ColorSection() {
    Column() {
      Text('颜色')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      if ((this.model as CreekVideoDialParseModelCompat).appColors.length === 0) {
        Text('暂无颜色可选项')
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 10 })
      } else {
        Scroll() {
          Row({ space: 10 }) {
            ForEach((this.model as CreekVideoDialParseModelCompat).appColors,
              (color: string, index: number): void => {
                Column() {
                  Column()
                    .width(48)
                    .height(48)
                    .borderRadius(24)
                    .backgroundColor(this.colorValue(color))
                    .borderWidth((this.model as CreekVideoDialParseModelCompat).colorSelectIndexList[
                      (this.model as CreekVideoDialParseModelCompat).videoSelectIndex] === index ? 3 : 1)
                    .borderColor((this.model as CreekVideoDialParseModelCompat).colorSelectIndexList[
                      (this.model as CreekVideoDialParseModelCompat).videoSelectIndex] === index
                      ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                  Text(`${index + 1}`)
                    .fontSize(11)
                    .fontColor(ColorUtils.TEXT_SECONDARY)
                    .margin({ top: 4 })
                }
                .onClick(() => this.selectColor(index))
              }, (color: string, index: number): string => `${index}-${color}`)
          }
          .padding({ top: 10, bottom: 6 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 12 })
  }

  /** 时钟位置选择组件 */
  @Builder
  PositionSection() {
    Column() {
      Text('时钟位置')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      if ((this.model as CreekVideoDialParseModelCompat).clockPositionImagePaths.length === 0) {
        Text('暂无时钟位置可选项')
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 10 })
      } else {
        Scroll() {
          Row({ space: 10 }) {
            ForEach((this.model as CreekVideoDialParseModelCompat).clockPositionImagePaths,
              (path: string, index: number): void => {
                Column() {
                  Image(this.filePath(path))
                    .width(72)
                    .height(72)
                    .objectFit(ImageFit.Contain)
                    .backgroundColor(ColorUtils.SURFACE_LIGHT)
                    .borderRadius(12)
                    .borderWidth((this.model as CreekVideoDialParseModelCompat).clockPositionSelectIndexList[
                      (this.model as CreekVideoDialParseModelCompat).videoSelectIndex] === index ? 3 : 1)
                    .borderColor((this.model as CreekVideoDialParseModelCompat).clockPositionSelectIndexList[
                      (this.model as CreekVideoDialParseModelCompat).videoSelectIndex] === index
                      ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                  Text(`${index + 1}`)
                    .fontSize(11)
                    .fontColor(ColorUtils.TEXT_SECONDARY)
                    .margin({ top: 4 })
                }
                .onClick(() => this.selectPosition(index))
              }, (path: string, index: number): string => `${index}-${path}`)
          }
          .padding({ top: 10, bottom: 6 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 12 })
  }

  /** 构建视频表盘页面 */
  build() {
    Column() {
      Row() {
        this.Preview()
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Text(this.statusText)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .textAlign(TextAlign.Center)
          .width('90%')
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 4, bottom: 8 })

      if (this.model !== null) {
        Scroll() {
          Column() {
            this.ColorSection()
            this.PositionSection()
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .margin({ top: 12 })

        Button(this.installing ? '安装中...' : '安装视频表盘')
          .fontSize(16)
          .width('100%')
          .height(44)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .fontColor(ColorUtils.WHITE)
          .stateEffect(false)
          .onClick(() => this.install())
      } else {
        Column() {
          Text('正在准备视频表盘...')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_TERTIARY)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
    .alignItems(HorizontalAlign.Start)
  }
}
