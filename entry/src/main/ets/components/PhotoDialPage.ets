import common from '@ohos.app.ability.common'
import buffer from '@ohos.buffer'
import image from '@ohos.multimedia.image'
import photoAccessHelper from '@ohos.file.photoAccessHelper'
import fileIo from '@ohos.file.fs'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { PhotoCropParam, PhotoCropResult } from './PhotoCropPage'
import {
  CreekDialModel,
  CreekGlobal,
  CreekLogger,
  CreekManager,
  CreekPhotoDialParseModel,
  ProtocolDeviceInfo,
  dialPlatformFromValue,
  parseCreekPhotoDialParseModel
} from 'mylibrary'

const SHAPE_SQUARE: number = 0
const SHAPE_ROUND: number = 1
const DEV_TYPE_RING: number = 2

@Component
export default struct PhotoDialPage {
  @Link pathStack: NavPathStack
  @State deviceInfo: ProtocolDeviceInfo | null = null
  @State model: CreekPhotoDialParseModel | null = null
  @State shape: number = SHAPE_ROUND
  @State statusText: string = '准备解析照片表盘...'
  @State installing: boolean = false
  private cacheDir: string = ''
  private dialWidth: number = 454
  private dialHeight: number = 454
  private dialAngle: number = 180

  /** 页面出现时加载设备信息并解析模板 */
  aboutToAppear(): void {
    this.loadDeviceInfo()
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
      CreekLogger.error('PhotoDialPage', `decode preview failed: %{public}s`, `${error}`)
      return null
    }
  }

  /** 获取表盘预览图 PixelMap */
  private previewPixelMap(): image.PixelMap | null {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null) {
      return null
    }
    return this.base64PixelMap((model as CreekPhotoDialParseModel).previewImageBytes)
  }

  /** 根据设备尺寸选择照片表盘模板名 */
  private templateName(width: number, height: number, angle: number): string {
    const radius: number = angle > 0 ? angle : 180
    if (Math.floor(width / radius) === Math.floor(height / radius)) {
      return width === 480 && height === 480 ? '06_photo' : 'circlePhoto'
    }
    return width === 390 && height === 450 ? 'squarePhoto2' : 'squarePhoto'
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

  /** 根据设备类型判断是否支持照片表盘 */
  private applyDeviceInfo(info: ProtocolDeviceInfo): void {
    this.deviceInfo = info
    this.shape = info.shape
    if (info.devType === DEV_TYPE_RING) {
      this.statusText = '当前设备不支持表盘'
      return
    }
    this.parseTemplate(info)
  }

  /** 解压并解析照片表盘模板 */
  private parseTemplate(info: ProtocolDeviceInfo): void {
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
      this.cacheDir = `${context.filesDir}/creek/${this.deviceDirName()}/${name}`
      if (!fileIo.accessSync(this.cacheDir)) {
        fileIo.mkdirSync(this.cacheDir, true)
      }
      const zipBytes: Uint8Array =
        context.resourceManager.getRawFileContentSync(`photo_dial/${name}.zip`)

      this.statusText = `正在解析 ${name} 模板...`
      CreekManager.instance.parsePhotoDialZip(zipBytes, dialModel, this.cacheDir,
        (data: Object): void => {
          this.applyModel(data)
          this.statusText = '照片表盘解析成功'
        }, (code: number, message: string): void => {
          this.statusText = `解析失败(${code}): ${message}`
          CreekLogger.error('PhotoDialPage', `parsePhotoDialZip failed: ${code}, %{public}s`, message)
          ToastUtil.show('照片表盘解析失败')
        })
    } catch (error) {
      this.statusText = `读取模板失败: ${error}`
      CreekLogger.error('PhotoDialPage', `read photo template failed: %{public}s`, `${error}`)
    }
  }

  /** 解析桥接返回的照片表盘模型 */
  private applyModel(data: Object): void {
    try {
      const json: string = data as string
      const model: CreekPhotoDialParseModel = parseCreekPhotoDialParseModel(json)
      this.model = model
    } catch (error) {
      this.statusText = `解析表盘模型失败: ${error}`
      CreekLogger.error('PhotoDialPage', `parse model failed: %{public}s`, `${error}`)
    }
  }

  /** 复制模型数组以触发 ArkUI 状态刷新 */
  private refreshModel(): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model !== null) {
      this.model = {
        photoImagePaths: [...model.photoImagePaths],
        appColors: [...model.appColors],
        clockPositionImagePaths: [...model.clockPositionImagePaths],
        photoSelectIndex: model.photoSelectIndex,
        colorSelectIndexList: [...model.colorSelectIndexList],
        clockPositionSelectIndexList: [...model.clockPositionSelectIndexList],
        previewImageBytes: model.previewImageBytes
      }
    }
  }

  /** 切换当前背景照片 */
  private selectBackground(index: number): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null || model.photoSelectIndex === index) {
      return
    }
    model.photoSelectIndex = index
    this.refreshModel()
    CreekManager.instance.setPhotoBackground(model.photoImagePaths, index, (data: Object): void => {
      this.applyModel(data)
    }, (code: number, message: string): void => {
      CreekLogger.error('PhotoDialPage', `set background failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换照片失败')
    })
  }

  /** 切换当前照片表盘颜色 */
  private selectColor(index: number): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null || model.colorSelectIndexList.length <= model.photoSelectIndex ||
      model.colorSelectIndexList[model.photoSelectIndex] === index) {
      return
    }
    model.colorSelectIndexList[model.photoSelectIndex] = index
    this.refreshModel()
    CreekManager.instance.setPhotoColor(model.photoSelectIndex, index, (data: Object): void => {
      this.applyModel(data)
    }, (code: number, message: string): void => {
      CreekLogger.error('PhotoDialPage', `set color failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换颜色失败')
    })
  }

  /** 切换当前照片的时钟位置 */
  private selectPosition(index: number): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null || model.clockPositionSelectIndexList.length <= model.photoSelectIndex ||
      model.clockPositionSelectIndexList[model.photoSelectIndex] === index) {
      return
    }
    model.clockPositionSelectIndexList[model.photoSelectIndex] = index
    this.refreshModel()
    CreekManager.instance.setPhotoClockPosition(model.photoSelectIndex, index, (data: Object): void => {
      this.applyModel(data)
    }, (code: number, message: string): void => {
      CreekLogger.error('PhotoDialPage', `set clock position failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换时钟位置失败')
    })
  }

  /** 选择照片并跳转全屏裁剪页 */
  private async addPhoto(): Promise<void> {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null || this.cacheDir.length === 0) {
      ToastUtil.show('模板尚未解析完成')
      return
    }
    if (model.photoImagePaths.length >= 3) {
      ToastUtil.show('最多支持三张照片')
      return
    }
    try {
      const options = new photoAccessHelper.PhotoSelectOptions()
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE
      options.maxSelectNumber = 1
      const picker = new photoAccessHelper.PhotoViewPicker()
      const result = await picker.select(options)
      if (result.photoUris.length === 0) {
        return
      }

      const param: PhotoCropParam = {
        photoUri: result.photoUris[0],
        cacheDir: this.cacheDir,
        shape: this.shape,
        dialWidth: this.dialWidth,
        dialHeight: this.dialHeight,
        dialAngle: this.dialAngle
      }
      const info = new NavPathInfo('PhotoCropPage', param, (popInfo: PopInfo): void => {
        if (popInfo.result !== undefined) {
          const cropResult = popInfo.result as PhotoCropResult
          if (cropResult.path.length > 0) {
            this.addCroppedPhoto(cropResult.path)
          }
        }
      })
      this.pathStack.pushPath(info)
    } catch (error) {
      CreekLogger.error('PhotoDialPage', `pick/crop photo failed: %{public}s`, `${error}`)
      ToastUtil.show(`选择照片失败: ${error}`)
    }
  }

  /** 添加裁剪后的照片并刷新表盘模型 */
  private addCroppedPhoto(path: string): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null) {
      return
    }
    model.photoImagePaths.push(path)
    const newIndex: number = model.photoImagePaths.length - 1
    model.photoSelectIndex = newIndex
    this.refreshModel()
    CreekManager.instance.setPhotoBackground(model.photoImagePaths, newIndex,
      (data: Object): void => {
        this.applyModel(data)
        ToastUtil.show('照片已添加')
      }, (code: number, message: string): void => {
        CreekLogger.error('PhotoDialPage', `add photo failed: ${code}, %{public}s`, message)
        ToastUtil.show('照片添加失败')
      })
  }

  /** 删除指定位置的背景照片 */
  private deletePhoto(index: number): void {
    const model: CreekPhotoDialParseModel | null = this.model
    if (model === null) {
      return
    }
    if (model.photoImagePaths.length <= 1) {
      ToastUtil.show('至少需要保留一张照片')
      return
    }
    model.photoImagePaths.splice(index, 1)
    model.photoSelectIndex = Math.max(0, model.photoImagePaths.length - 1)
    this.refreshModel()
    CreekManager.instance.setPhotoBackground(model.photoImagePaths, model.photoSelectIndex,
      (data: Object): void => {
        this.applyModel(data)
        ToastUtil.show('照片已删除')
      }, (code: number, message: string): void => {
        CreekLogger.error('PhotoDialPage', `delete photo failed: ${code}, %{public}s`, message)
        ToastUtil.show('照片删除失败')
      })
  }

  /** 编码并上传照片表盘 */
  private install(): void {
    if (this.installing) {
      return
    }
    this.installing = true
    this.statusText = '正在编码照片表盘...'
    CreekManager.instance.encodePhotoDial((data: Object): void => {
      const bytes: Uint8Array = data as Uint8Array
      this.statusText = `编码完成，共 ${bytes.length} 字节，开始上传`
      CreekManager.instance.uploadFile('photo.bin', bytes,
        (ok: boolean): void => {
          this.installing = false
          this.statusText = ok ? '照片表盘安装成功' : '照片表盘安装失败'
          ToastUtil.show(ok ? '照片表盘安装成功' : '照片表盘安装失败')
        }, (code: number, message: string): void => {
          this.installing = false
          this.statusText = `上传失败(${code}): ${message}`
          CreekLogger.error('PhotoDialPage', `upload failed: ${code}, %{public}s`, message)
          ToastUtil.show('照片表盘安装失败')
        }, (progress: number): void => {
          this.statusText = `上传进度: ${progress}%`
        })
    }, (code: number, message: string): void => {
      this.installing = false
      this.statusText = `编码失败(${code}): ${message}`
      CreekLogger.error('PhotoDialPage', `encode failed: ${code}, %{public}s`, message)
      ToastUtil.show('照片表盘编码失败')
    })
  }

  /** 表盘预览组件 */
  @Builder
  Preview() {
    Stack() {
      if (this.previewPixelMap() === null) {
        Text('照片')
          .fontSize(18)
          .fontColor(ColorUtils.TEXT_TERTIARY)
      } else {
        Image(this.previewPixelMap() as image.PixelMap)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
      }
    }
    .width(180)
    .height(180)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(this.shape === SHAPE_ROUND ? 90 : 24)
    .clip(true)
    .margin({ top: 12 })
  }

  /** 背景照片选择组件 */
  @Builder
  PhotoSection() {
    Column() {
      Text('背景照片')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      Scroll() {
        Row({ space: 10 }) {
          ForEach((this.model as CreekPhotoDialParseModel).photoImagePaths,
            (path: string, index: number): void => {
              Stack() {
                Image(this.filePath(path))
                  .width(72)
                  .height(72)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(this.shape === SHAPE_ROUND ? 36 : 12)
                  .borderWidth((this.model as CreekPhotoDialParseModel).photoSelectIndex === index ? 3 : 1)
                  .borderColor((this.model as CreekPhotoDialParseModel).photoSelectIndex === index
                    ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                  .onClick(() => this.selectBackground(index))

                Text('×')
                  .fontSize(16)
                  .fontColor(ColorUtils.WHITE)
                  .backgroundColor(ColorUtils.PRIMARY_BLUE)
                  .borderRadius(10)
                  .width(20)
                  .height(20)
                  .textAlign(TextAlign.Center)
                  .align(Alignment.TopEnd)
                  .margin({ top: 2, right: 2 })
                  .onClick(() => this.deletePhoto(index))
              }
              .width(74)
              .height(74)
            }, (path: string, index: number): string => `${index}-${path}`)

          Column() {
            Text('+')
              .fontSize(28)
              .fontColor(ColorUtils.PRIMARY_BLUE)
          }
          .width(72)
          .height(72)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderWidth(1)
          .borderColor(ColorUtils.SURFACE_MUTED)
          .borderRadius(12)
          .onClick(() => this.addPhoto())
        }
        .padding({ top: 10, bottom: 6 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 12 })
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

      Scroll() {
        Row({ space: 10 }) {
          ForEach((this.model as CreekPhotoDialParseModel).appColors,
            (color: string, index: number): void => {
              Column() {
                Column()
                  .width(48)
                  .height(48)
                  .borderRadius(24)
                  .backgroundColor(this.colorValue(color))
                  .borderWidth((this.model as CreekPhotoDialParseModel).colorSelectIndexList[
                    (this.model as CreekPhotoDialParseModel).photoSelectIndex] === index ? 3 : 1)
                  .borderColor((this.model as CreekPhotoDialParseModel).colorSelectIndexList[
                    (this.model as CreekPhotoDialParseModel).photoSelectIndex] === index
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

      Scroll() {
        Row({ space: 10 }) {
          ForEach((this.model as CreekPhotoDialParseModel).clockPositionImagePaths,
            (path: string, index: number): void => {
              Column() {
                Image(this.filePath(path))
                  .width(72)
                  .height(72)
                  .objectFit(ImageFit.Contain)
                  .backgroundColor(ColorUtils.SURFACE_LIGHT)
                  .borderRadius(12)
                  .borderWidth((this.model as CreekPhotoDialParseModel).clockPositionSelectIndexList[
                    (this.model as CreekPhotoDialParseModel).photoSelectIndex] === index ? 3 : 1)
                  .borderColor((this.model as CreekPhotoDialParseModel).clockPositionSelectIndexList[
                    (this.model as CreekPhotoDialParseModel).photoSelectIndex] === index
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
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 12 })
  }

  /** 构建照片表盘页面 */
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
          .width(180)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 4, bottom: 8 })

      if (this.model !== null) {
        Scroll() {
          Column() {
            this.PhotoSection()
            if ((this.model as CreekPhotoDialParseModel).appColors.length > 0) {
              this.ColorSection()
            }
            if ((this.model as CreekPhotoDialParseModel).clockPositionImagePaths.length > 0) {
              this.PositionSection()
            }
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)

        Button(this.installing ? '安装中...' : '安装照片表盘')
          .fontSize(16)
          .width('100%')
          .height(44)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .fontColor(ColorUtils.WHITE)
          .stateEffect(false)
          .onClick(() => this.install())
      } else {
        Column() {
          Text('正在准备照片表盘...')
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
