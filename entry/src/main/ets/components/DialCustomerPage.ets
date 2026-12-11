import common from '@ohos.app.ability.common'
import buffer from '@ohos.buffer'
import image from '@ohos.multimedia.image'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CreekCustomDialParseModel,
  CreekDialModel,
  CreekGlobal,
  CreekLogger,
  CreekManager,
  DialFunctionModel,
  DialTypeModel,
  ProtocolDeviceInfo,
  dialPlatformFromValue,
  parseCreekCustomDialParseModel
} from 'mylibrary'

const SHAPE_SQUARE: number = 0
const SHAPE_ROUND: number = 1
const FUNCTION_PLACEHOLDER_COLOR: number = 0xff9e9e9e

export interface DialCustomerParam {
  title: string
  image: string
  zip: string
  shape: number
  deviceInfo: ProtocolDeviceInfo
}

@Component
export default struct DialCustomerPage {
  @Prop title: string = ''
  @Prop image: string = ''
  @Prop zip: string = ''
  @Prop shape: number = SHAPE_ROUND
  @Prop deviceInfo: ProtocolDeviceInfo | null = null
  @State dialModel: CreekCustomDialParseModel | null = null
  @State selectedFunctionIndex: number = 0
  @State showFunctionSheet: boolean = false
  @State statusText: string = '准备解析表盘...'
  @State installing: boolean = false

  aboutToAppear(): void {
    if (this.deviceInfo === null) {
      this.deviceInfo = CreekGlobal.deviceModel
    }
    this.parseDial()
  }

  private colorValue(value: string): number {
    if (value.startsWith('#') && value.length >= 7) {
      return parseInt('ff' + value.substring(1), 16)
    }
    return 0xff999999
  }

  private filePath(path: string): string {
    return path.startsWith('file://') ? path : `file://${path}`
  }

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
      CreekLogger.error('DialCustomerPage', `decode image failed: %{public}s`, `${error}`)
      return null
    }
  }

  private previewPixelMap(): image.PixelMap | null {
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model === null) {
      return null
    }
    return this.base64PixelMap((model as CreekCustomDialParseModel).previewImageBytes)
  }

  private refreshModel(): void {
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model !== null) {
      this.dialModel = {
        backgroundImagePaths: model.backgroundImagePaths,
        backgroundSelectIndex: model.backgroundSelectIndex,
        emjSelectIndex: model.emjSelectIndex,
        snSelectIndex: model.snSelectIndex,
        appColors: model.appColors,
        colorSelectIndex: model.colorSelectIndex,
        previewImageBytes: model.previewImageBytes,
        previewVideoPath: model.previewVideoPath,
        functions: model.functions,
        fileList: model.fileList,
        snPicPaths: model.snPicPaths,
        videoPaths: model.videoPaths,
        skinColors: model.skinColors,
        skinColorIndex: model.skinColorIndex,
        hairPngList: model.hairPngList,
        hairPngIndex: model.hairPngIndex,
        emjKindsList: model.emjKindsList,
        emjKindsIndex: model.emjKindsIndex
      }
    }
  }

  private parseDial(): void {
    if (this.deviceInfo === null) {
      this.statusText = '缺少设备信息，无法解析表盘'
      return
    }
    try {
      const context = getContext(this) as common.UIAbilityContext
      const zipBytes: Uint8Array = context.resourceManager.getRawFileContentSync(this.zip)
      const sizeInfo = this.deviceInfo.sizeInfo
      const dialModel: CreekDialModel = {
        width: sizeInfo?.width ?? 454,
        height: sizeInfo?.height ?? 454,
        radius: sizeInfo?.angle ?? 180,
        platform: dialPlatformFromValue(this.deviceInfo.platform)
      }
      const cacheDir: string = `${context.filesDir}/creek_dial/${this.title}`

      this.statusText = '正在解析表盘...'
      CreekManager.instance.parseDialZip(zipBytes, dialModel, cacheDir,
        (data: Object): void => {
          this.applyModel(data)
          this.statusText = '解析成功'
          ToastUtil.show('表盘解析成功')
        }, (code: number, message: string): void => {
          this.statusText = `解析失败(${code}): ${message}`
          CreekLogger.error('DialCustomerPage', `parseDialZip failed: ${code}, %{public}s`, message)
          ToastUtil.show('表盘解析失败')
        })
    } catch (error) {
      this.statusText = `读取表盘资源失败: ${error}`
      CreekLogger.error('DialCustomerPage', `read dial zip failed: %{public}s`, `${error}`)
    }
  }

  private applyModel(data: Object): void {
    try {
      const json: string = data as string
      const model: CreekCustomDialParseModel = parseCreekCustomDialParseModel(json)
      this.dialModel = model
      if (this.selectedFunctionIndex >= model.functions.length) {
        this.selectedFunctionIndex = 0
      }
    } catch (error) {
      this.statusText = `解析表盘模型失败: ${error}`
      CreekLogger.error('DialCustomerPage', `parse model failed: %{public}s`, `${error}`)
    }
  }

  private selectBackground(index: number): void {
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model !== null) {
      model.backgroundSelectIndex = index
      this.refreshModel()
    }
    CreekManager.instance.setDialBackground(index, (data: Object): void => {
      this.applyModel(data)
      ToastUtil.show('已切换背景')
    }, (code: number, message: string): void => {
      CreekLogger.error('DialCustomerPage', `set background failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换背景失败')
    })
  }

  private selectColor(index: number): void {
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model !== null) {
      model.colorSelectIndex = index
      this.refreshModel()
    }
    CreekManager.instance.setDialColor(index, (data: Object): void => {
      this.applyModel(data)
      ToastUtil.show('已切换颜色')
    }, (code: number, message: string): void => {
      CreekLogger.error('DialCustomerPage', `set color failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换颜色失败')
    })
  }

  private selectedFunctionIndexes(): number[] {
    const result: number[] = []
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model !== null) {
      for (const item of model.functions) {
        result.push(item.selectedIndex)
      }
    }
    return result
  }

  private selectFunctionType(index: number): void {
    const model: CreekCustomDialParseModel | null = this.dialModel
    if (model === null || model.functions.length === 0) {
      return
    }
    const functionItem: DialFunctionModel = model.functions[this.selectedFunctionIndex]
    if (functionItem === undefined || functionItem.typeModels.length === 0) {
      return
    }
    functionItem.selectedIndex = index
    this.refreshModel()
    CreekManager.instance.setDialFunctions(this.selectedFunctionIndexes(), (data: Object): void => {
      this.applyModel(data)
      ToastUtil.show('已切换功能')
    }, (code: number, message: string): void => {
      CreekLogger.error('DialCustomerPage', `set functions failed: ${code}, %{public}s`, message)
      ToastUtil.show('切换功能失败')
    })
  }

  private installDial(): void {
    if (this.installing) {
      return
    }
    this.installing = true
    this.statusText = '正在编码表盘...'
    CreekManager.instance.encodeDial((data: Object): void => {
      const bytes: Uint8Array = data as Uint8Array
      this.statusText = `编码完成，共 ${bytes.length} 字节，开始上传`
      CreekManager.instance.uploadFile(`${this.title}.bin`, bytes,
        (ok: boolean): void => {
          this.installing = false
          this.statusText = ok ? '表盘安装成功' : '表盘安装失败'
          ToastUtil.show(ok ? '表盘安装成功' : '表盘安装失败')
        }, (code: number, message: string): void => {
          this.installing = false
          this.statusText = `上传失败(${code}): ${message}`
          CreekLogger.error('DialCustomerPage', `upload dial failed: ${code}, %{public}s`, message)
          ToastUtil.show('表盘安装失败')
        }, (progress: number): void => {
          this.statusText = `上传进度: ${progress}%`
        })
    }, (code: number, message: string): void => {
      this.installing = false
      this.statusText = `编码失败(${code}): ${message}`
      CreekLogger.error('DialCustomerPage', `encode dial failed: ${code}, %{public}s`, message)
      ToastUtil.show('表盘编码失败')
    })
  }

  @Builder
  PreviewImage() {
    Stack() {
      if (this.previewPixelMap() === null) {
        Image($rawfile(this.image))
          .width(180)
          .height(180)
          .objectFit(ImageFit.Cover)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(this.shape === SHAPE_ROUND ? 90 : 24)
          .clip(true)
      } else {
        Image(this.previewPixelMap() as image.PixelMap)
          .width(180)
          .height(180)
          .objectFit(ImageFit.Cover)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(this.shape === SHAPE_ROUND ? 90 : 24)
          .clip(true)
      }
    }
    .width(180)
    .height(180)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(this.shape === SHAPE_ROUND ? 90 : 24)
    .clip(true)
    .margin({ top: 12 })
  }

  @Builder
  BackgroundSection() {
    Column() {
      Text('背景')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      Scroll() {
        Row({ space: 10 }) {
          ForEach((this.dialModel as CreekCustomDialParseModel).backgroundImagePaths,
            (path: string, index: number): void => {
              Column() {
                Image(this.filePath(path))
                  .width(72)
                  .height(72)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(36)
                  .borderWidth((this.dialModel as CreekCustomDialParseModel).backgroundSelectIndex === index ? 3 : 1)
                  .borderColor((this.dialModel as CreekCustomDialParseModel).backgroundSelectIndex === index
                    ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
                Text(`${index + 1}`)
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .onClick(() => this.selectBackground(index))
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
          ForEach((this.dialModel as CreekCustomDialParseModel).appColors,
            (color: string, index: number): void => {
              Column() {
                Column()
                  .width(48)
                  .height(48)
                  .borderRadius(24)
                  .backgroundColor(this.colorValue(color))
                  .borderWidth((this.dialModel as CreekCustomDialParseModel).colorSelectIndex === index ? 3 : 1)
                  .borderColor((this.dialModel as CreekCustomDialParseModel).colorSelectIndex === index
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

  @Builder
  FunctionEntry() {
    Column() {
      Text('自定义功能')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')
      Text('点击配置功能位')
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_TERTIARY)
        .width('100%')
        .margin({ top: 4 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 12 })
    .onClick(() => {
      this.showFunctionSheet = true
    })
  }

  @Builder
  FunctionPositionImage(item: DialFunctionModel) {
    if (item.positionImage === undefined || item.positionImage.length === 0 ||
      this.base64PixelMap(item.positionImage) === null) {
      Stack() {
        Text('功')
          .fontSize(16)
          .fontColor(ColorUtils.WHITE)
      }
      .width(100)
      .height(100)
      .backgroundColor(FUNCTION_PLACEHOLDER_COLOR)
      .borderRadius(this.shape === SHAPE_ROUND ? 50 : 24)
      .clip(true)
    } else {
      Stack() {
        Image(this.base64PixelMap(item.positionImage) as image.PixelMap)
          .width(100)
          .height(100)
          .objectFit(ImageFit.Fill)
      }
      .width(100)
      .height(100)
      .backgroundColor(FUNCTION_PLACEHOLDER_COLOR)
      .borderRadius(this.shape === SHAPE_ROUND ? 50 : 24)
      .clip(true)
    }
  }

  @Builder
  FunctionTypeIcon(item: DialTypeModel) {
    if (item.image !== undefined && item.image.length > 0) {
      Image(this.filePath(item.image as string))
        .width(36)
        .height(36)
        .objectFit(ImageFit.Contain)
        .backgroundColor(ColorUtils.SURFACE_LIGHT)
        .borderRadius(8)
    } else if (item.picture !== undefined && item.picture.length > 0) {
      Image(this.filePath(item.picture as string))
        .width(36)
        .height(36)
        .objectFit(ImageFit.Contain)
        .backgroundColor(ColorUtils.SURFACE_LIGHT)
        .borderRadius(8)
    } else {
      Text('功')
        .fontSize(14)
        .fontColor(ColorUtils.WHITE)
        .width(36)
        .height(36)
        .textAlign(TextAlign.Center)
        .backgroundColor(ColorUtils.SURFACE_MUTED)
        .borderRadius(8)
    }
  }

  @Builder
  FunctionSheet() {
    Column() {
      if (this.dialModel === null || (this.dialModel as CreekCustomDialParseModel).functions.length === 0) {
        Text('暂无可配置功能')
          .fontSize(14)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .width('100%')
          .textAlign(TextAlign.Center)
          .margin({ top: 40 })
      } else {
        Text('自定义功能')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .width('100%')

        Scroll() {
          Row({ space: 12 }) {
            ForEach((this.dialModel as CreekCustomDialParseModel).functions,
              (item: DialFunctionModel, index: number): void => {
                Column() {
                  Stack() {
                    this.FunctionPositionImage(item)
                  }
                  .width(100)
                  .height(100)
                  .borderWidth(this.selectedFunctionIndex === index ? 3 : 0)
                  .borderColor(ColorUtils.PRIMARY_BLUE)
                  .borderRadius(this.shape === SHAPE_ROUND ? 50 : 24)
                  .backgroundColor(Color.Transparent)
                  .clip(true)

                  Text(`功能位 ${index + 1}`)
                    .fontSize(11)
                    .fontColor(this.selectedFunctionIndex === index
                      ? ColorUtils.PRIMARY_BLUE : ColorUtils.TEXT_SECONDARY)
                    .margin({ top: 6 })
                }
                .onClick(() => {
                  this.selectedFunctionIndex = index
                })
              }, (item: DialFunctionModel, index: number): string =>
                `${index}-${item.selectedIndex}-${item.positionImage?.length ?? 0}`)
          }
          .padding({ top: 12, bottom: 12 })
        }
        .height(140)
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)

        Divider()
          .width('100%')

        List() {
          ForEach((this.dialModel as CreekCustomDialParseModel).functions[this.selectedFunctionIndex].typeModels,
            (item: DialTypeModel, index: number): void => {
              ListItem() {
                Row({ space: 10 }) {
                  this.FunctionTypeIcon(item)
                  Text(item.type)
                    .fontSize(14)
                    .fontColor(ColorUtils.TEXT_PRIMARY)
                    .layoutWeight(1)
                  if ((this.dialModel as CreekCustomDialParseModel).functions[this.selectedFunctionIndex].selectedIndex === index) {
                    Text('✓')
                      .fontSize(18)
                      .fontColor(ColorUtils.PRIMARY_BLUE)
                  }
                }
                .width('100%')
                .padding({ top: 10, bottom: 10 })
                .onClick(() => this.selectFunctionType(index))
              }
            }, (item: DialTypeModel, index: number): string =>
              `${this.selectedFunctionIndex}-${index}-${item.type}-${(this.dialModel as CreekCustomDialParseModel).functions[this.selectedFunctionIndex].selectedIndex}`)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }

  build() {
    Column() {
      Row() {
        this.PreviewImage()
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Text(this.statusText)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width('100%')
        .margin({ top: 8, bottom: 12 })
        .textAlign(TextAlign.Center)


      if (this.dialModel !== null) {
        Scroll() {
          Column() {
            if ((this.dialModel as CreekCustomDialParseModel).backgroundImagePaths.length > 0) {
              this.BackgroundSection()
            }
            if ((this.dialModel as CreekCustomDialParseModel).appColors.length > 0) {
              this.ColorSection()
            }
            if ((this.dialModel as CreekCustomDialParseModel).functions.length > 0) {
              this.FunctionEntry()
            }
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)

        Button(this.installing ? '安装中...' : '安装表盘')
          .fontSize(16)
          .width('100%')
          .height(44)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .fontColor(ColorUtils.WHITE)
          .stateEffect(false)
          .onClick(() => this.installDial())
      } else {
        Column() {
          Text('正在准备表盘配置...')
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
    .bindSheet(this.showFunctionSheet, this.FunctionSheet(), {
      height: 460,
      dragBar: true,
      onDisappear: (): void => {
        this.showFunctionSheet = false
      }
    })
  }
}
