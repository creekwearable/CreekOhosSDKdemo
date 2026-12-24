import common from '@ohos.app.ability.common'
import fileIo from '@ohos.file.fs'
import zlib from '@ohos.zlib'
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
  CreekPhotoDialParseModel,
  dialPlatformFromValue
} from 'mylibrary'

interface DialZipOption {
  name: string;
  kind: string;
}

const DIAL_ZIPS: DialZipOption[] = [
  { name: 'acti06_2.zip', kind: '' },
  { name: '06_ai.zip', kind: '' },
  { name: 'fun061101_03.zip', kind: '' },
  { name: 'photo.zip', kind: '' },
  { name: 'squarePhoto.zip', kind: '' },
  { name: 'circlePhoto.zip', kind: '' }
]

@Component
export default struct DialPathParsePage {
  @State private selectedZip: string = DIAL_ZIPS[0].name
  @State private statusText: string = ''
  @State private resultText: string = ''
  @State private filePath: string = ''
  @State private parsing: boolean = false
  @State private previewImage: image.PixelMap | null = null

  /** 将 base64 预览图数据转换为 PixelMap */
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
      CreekLogger.error('DialPathParsePage', `decode image failed: %{public}s`, `${error}`)
      return null
    }
  }

  /** 展示解析结果：预览图转 PixelMap，JSON 文本中把超长 base64 替换为简短说明 */
  private showResult(raw: Object): void {
    this.resultText = JSON.stringify(raw, (key: string, value: Object): Object => {
      if (key === 'previewImageBytes' && typeof value === 'string') {
        const base64: string = value as string
        this.previewImage = this.base64PixelMap(base64)
        return `<base64 图片，共 ${base64.length} 字符，见上方预览图>`
      }
      return value
    }, 2)
  }

  /** 构造表盘尺寸与平台参数 */
  private buildDialModel(): CreekDialModel {
    const device = CreekGlobal.deviceModel
    const sizeInfo = device?.sizeInfo
    return {
      width: sizeInfo?.width ?? 454,
      height: sizeInfo?.height ?? 454,
      radius: sizeInfo?.angle ?? 180,
      platform: dialPlatformFromValue(device?.platform ?? 0)
    }
  }

  /** 解压 rawfile/dial 下的 zip 到沙箱，返回包含 app/app.json 的目录路径 */
  private async extractDialDir(context: common.UIAbilityContext, zipName: string): Promise<string> {
    try {
      const title: string = zipName.substring(0, zipName.length - 4)
      const root: string = `${context.filesDir}/creek_dial_demo`

      if (!fileIo.accessSync(root)) {
        fileIo.mkdirSync(root, true)
      }

      const zipBytes: Uint8Array = context.resourceManager.getRawFileContentSync(`dial/${zipName}`)
      const zipPath: string = `${root}/${zipName}`
      const file = fileIo.openSync(zipPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC | fileIo.OpenMode.WRITE_ONLY)
      try {
        const data: ArrayBuffer = zipBytes.buffer.slice(zipBytes.byteOffset,
          zipBytes.byteOffset + zipBytes.length) as ArrayBuffer
        fileIo.writeSync(file.fd, data)
      } finally {
        fileIo.closeSync(file.fd)
      }

      const dest: string = `${root}/${title}`
      if (fileIo.accessSync(dest)) {
        this.removePath(dest)
      }
      if (!fileIo.accessSync(dest)) {
        fileIo.mkdirSync(dest, true)
      }
      await zlib.decompressFile(zipPath, dest)
      this.removeMacMeta(dest)

      // 部分 zip 顶层带同名目录，需定位到真正包含 app/app.json 的目录
      if (fileIo.accessSync(`${dest}/app/app.json`)) {
        return dest
      }
      const nested: string = `${dest}/${title}`
      if (fileIo.accessSync(`${nested}/app/app.json`)) {
        return nested
      }
      throw new Error('解压后未找到 app/app.json')
    } catch (error) {
      CreekLogger.error('DialPathParsePage', `extractDialDir failed: %{public}s`, `${error}`)
      throw new Error(`解压失败: ${error}`)
    }
  }

  /** 递归清理 macOS 压缩包元数据 */
  private removeMacMeta(path: string): void {
    if (!fileIo.accessSync(path)) {
      return
    }
    const stat = fileIo.statSync(path)
    if (!stat.isDirectory()) {
      return
    }
    for (const name of fileIo.listFileSync(path)) {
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
    for (const name of fileIo.listFileSync(path)) {
      this.removePath(`${path}/${name}`)
    }
    fileIo.rmdirSync(path)
  }

  /** 解压后调用 parseDial 解析自定义表盘 */
  private async parseCustomDial(): Promise<void> {
    await this.runParse('parseDial', (path: string, model: CreekDialModel): void => {
      CreekManager.instance.parseDial(path, model,
        (result: CreekCustomDialParseModel): void => {
          this.showResult(result)
        }, (code: number, message: string): void => {
          this.resultText = `parseDial 失败(${code}): ${message}`
        })
    })
  }

  /** 解压后调用 parsePhotoDial 解析照片表盘 */
  private async parsePhotoDial(): Promise<void> {
    await this.runParse('parsePhotoDial', (path: string, model: CreekDialModel): void => {
      CreekManager.instance.parsePhotoDial(path, model,
        (result: CreekPhotoDialParseModel): void => {
          this.showResult(result)
        }, (code: number, message: string): void => {
          this.resultText = `parsePhotoDial 失败(${code}): ${message}`
        })
    })
  }

  /** 公共流程：解压 -> 构造 filePath -> 调用解析方法 */
  private async runParse(method: string,
    invoke: (path: string, dialModel: CreekDialModel) => void): Promise<void> {
    if (this.parsing) {
      return
    }
    this.parsing = true
    this.statusText = `正在解压 ${this.selectedZip}...`
    this.resultText = ''
    this.filePath = ''
    this.previewImage = null
    try {
      const context = getContext(this) as common.UIAbilityContext
      const filePath: string = await this.extractDialDir(context, this.selectedZip)
      this.filePath = filePath
      this.statusText = `${method} 解析中...`
      CreekLogger.info('DialPathParsePage', `${method} filePath: %{public}s`, filePath)
      invoke(filePath, this.buildDialModel())
    } catch (error) {
      this.statusText = `解压失败: ${error}`
      ToastUtil.show('解压表盘包失败')
    } finally {
      this.parsing = false
    }
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Text('选择 rawfile/dial 下的 zip')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .alignSelf(ItemAlign.Start)

          ForEach(DIAL_ZIPS, (option: DialZipOption): void => {
            Row() {
              Text(`${option.name}`)
                .fontSize(13)
                .fontColor(this.selectedZip === option.name ? ColorUtils.PRIMARY_BLUE : ColorUtils.TEXT_PRIMARY)
              Blank()
              if (this.selectedZip === option.name) {
                Text('已选')
                  .fontSize(12)
                  .fontColor(ColorUtils.PRIMARY_BLUE)
              }
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor(this.selectedZip === option.name
              ? ColorUtils.SURFACE_TINT_BLUE : ColorUtils.SURFACE_LIGHT)
            .borderRadius(8)
            .margin({ top: 6 })
            .onClick(() => {
              if (!this.parsing) {
                this.selectedZip = option.name
                this.resultText = ''
                this.filePath = ''
                this.statusText = ''
                this.previewImage = null
              }
            })
          }, (option: DialZipOption): string => option.name)

          Row() {
            Button('parseDial 解析')
              .layoutWeight(1)
              .enabled(!this.parsing)
              .onClick(() => this.parseCustomDial())
            Button('parsePhotoDial 解析')
              .layoutWeight(1)
              .margin({ left: 12 })
              .enabled(!this.parsing)
              .onClick(() => this.parsePhotoDial())
          }
          .width('100%')
          .margin({ top: 20 })

          if (this.statusText.length > 0) {
            Text(this.statusText)
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 14 })
          }

          if (this.filePath.length > 0) {
            Text(`filePath: ${this.filePath}`)
              .fontSize(11)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 8 })
          }

          if (this.previewImage !== null) {
            Text('预览图 (previewImageBytes)')
              .fontSize(13)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 16 })
            Image(this.previewImage as image.PixelMap)
              .width(200)
              .height(200)
              .objectFit(ImageFit.Contain)
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(12)
              .margin({ top: 8 })
          }

          if (this.resultText.length > 0) {
            Text(this.resultText)
              .fontSize(11)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 10 })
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
