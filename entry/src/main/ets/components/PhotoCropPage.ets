import fileIo from '@ohos.file.fs'
import image from '@ohos.multimedia.image'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

const SHAPE_ROUND: number = 1

export interface PhotoCropParam {
  photoUri: string
  cacheDir: string
  shape: number
  dialWidth: number
  dialHeight: number
  dialAngle: number
}

export interface PhotoCropResult {
  path: string
}

@Component
export default struct PhotoCropPage {
  @Link pathStack: NavPathStack
  @Prop photoUri: string = ''
  @Prop cacheDir: string = ''
  @Prop shape: number = SHAPE_ROUND
  @Prop dialWidth: number = 454
  @Prop dialHeight: number = 454
  @Prop dialAngle: number = 180
  @State private imagePixelMap: image.PixelMap | null = null
  @State private cropScale: number = 1
  @State private cropOffsetX: number = 0
  @State private cropOffsetY: number = 0
  @State private sourceWidth: number = 0
  @State private sourceHeight: number = 0
  @State private previewWidth: number = 360
  @State private previewHeight: number = 500
  private panStartX: number = 0
  private panStartY: number = 0
  private scaleStart: number = 1
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  /** 页面出现时加载待裁剪照片 */
  aboutToAppear(): void {
    this.loadImage()
  }

  /** 根据表盘形状返回裁剪比例 */
  private targetRatio(): number {
    return this.shape === SHAPE_ROUND ? 1 : this.dialWidth / this.dialHeight
  }

  /** 计算居中裁剪框宽度 */
  private frameWidth(): number {
    const maxWidth: number = this.previewWidth * 0.86
    const maxHeight: number = this.previewHeight * 0.86
    const ratio: number = this.targetRatio()
    let width: number = maxWidth
    let height: number = width / ratio
    if (height > maxHeight) {
      height = maxHeight
      width = height * ratio
    }
    return width
  }

  /** 计算居中裁剪框高度 */
  private frameHeight(): number {
    return this.frameWidth() / this.targetRatio()
  }

  /** 计算裁剪框 X 坐标 */
  private frameX(): number {
    return (this.previewWidth - this.frameWidth()) / 2
  }

  /** 计算裁剪框 Y 坐标 */
  private frameY(): number {
    return (this.previewHeight - this.frameHeight()) / 2
  }

  /** 根据表盘圆角计算裁剪框圆角 */
  private previewRadius(): number {
    const denominator: number = this.dialHeight > 0 ? this.dialHeight : this.previewHeight
    const ratioRadius: number = this.dialAngle / denominator * this.frameHeight()
    return Math.max(0, Math.min(this.frameHeight() / 2, ratioRadius))
  }

  /** 计算图片覆盖裁剪框所需的基础缩放 */
  private baseScale(): number {
    if (this.sourceWidth <= 0 || this.sourceHeight <= 0) {
      return 0
    }
    return Math.max(this.frameWidth() / this.sourceWidth,
      this.frameHeight() / this.sourceHeight)
  }

  /** 计算图片当前显示宽度 */
  private displayWidth(scale: number = this.cropScale): number {
    return this.sourceWidth * this.baseScale() * scale
  }

  /** 计算图片当前显示高度 */
  private displayHeight(scale: number = this.cropScale): number {
    return this.sourceHeight * this.baseScale() * scale
  }

  /** 限制图片位移，避免裁剪框出现空白 */
  private clampOffset(): void {
    const displayWidth: number = this.displayWidth()
    const displayHeight: number = this.displayHeight()
    const minX: number = this.frameX() + this.frameWidth() - displayWidth
    const maxX: number = this.frameX()
    const minY: number = this.frameY() + this.frameHeight() - displayHeight
    const maxY: number = this.frameY()
    this.cropOffsetX = Math.max(minX, Math.min(maxX, this.cropOffsetX))
    this.cropOffsetY = Math.max(minY, Math.min(maxY, this.cropOffsetY))
  }

  /** 从相册 URI 加载图片并初始化裁剪状态 */
  private loadImage(): void {
    try {
      const file = fileIo.openSync(this.photoUri, fileIo.OpenMode.READ_ONLY)
      try {
        const source: image.ImageSource = image.createImageSource(file.fd)
        const pixelMap: image.PixelMap = source.createPixelMapSync()
        const info: image.ImageInfo = pixelMap.getImageInfoSync()
        this.imagePixelMap = pixelMap
        this.sourceWidth = info.size.width
        this.sourceHeight = info.size.height
        this.cropScale = 1
        this.cropOffsetX = 0
        this.cropOffsetY = 0
        this.clampOffset()
        this.drawMask()
      } finally {
        fileIo.closeSync(file.fd)
      }
    } catch (error) {
      ToastUtil.show(`读取照片失败: ${error}`)
    }
  }

  /** 绘制表盘形状裁剪遮罩 */
  private drawMask(): void {
    const ctx: CanvasRenderingContext2D = this.context
    ctx.clearRect(0, 0, this.previewWidth, this.previewHeight)
    ctx.globalCompositeOperation = 'source-over'
    ctx.fillStyle = '#aa000000'
    ctx.fillRect(this.cropOffsetX, this.cropOffsetY, this.displayWidth(), this.displayHeight())
    ctx.globalCompositeOperation = 'destination-out'
    ctx.fillStyle = '#FFFFFFFF'
    ctx.beginPath()
    ctx.roundRect(this.frameX(), this.frameY(), this.frameWidth(), this.frameHeight(), this.previewRadius())
    ctx.fill()
    ctx.globalCompositeOperation = 'source-over'
    ctx.strokeStyle = '#FFFFFF'
    ctx.lineWidth = 2
    ctx.beginPath()
    ctx.roundRect(this.frameX(), this.frameY(), this.frameWidth(), this.frameHeight(), this.previewRadius())
    ctx.stroke()
  }

  /** 按裁剪框生成图片并返回结果 */
  private async confirmCrop(): Promise<void> {
    if (this.imagePixelMap === null || this.sourceWidth <= 0 || this.sourceHeight <= 0) {
      ToastUtil.show('照片尚未加载完成')
      return
    }
    const displayScale: number = this.displayWidth() / this.sourceWidth
    if (displayScale <= 0) {
      ToastUtil.show('裁剪比例无效')
      return
    }
    let x: number = Math.floor((this.frameX() - this.cropOffsetX) / displayScale)
    let y: number = Math.floor((this.frameY() - this.cropOffsetY) / displayScale)
    let width: number = Math.floor(this.frameWidth() / displayScale)
    let height: number = Math.floor(this.frameHeight() / displayScale)
    x = Math.max(0, Math.min(x, this.sourceWidth - 1))
    y = Math.max(0, Math.min(y, this.sourceHeight - 1))
    width = Math.max(1, Math.min(width, this.sourceWidth - x))
    height = Math.max(1, Math.min(height, this.sourceHeight - y))

    try {
      const region: image.Region = {
        size: { width: width, height: height },
        x: x,
        y: y
      }
      await this.imagePixelMap.crop(region)
      const packer: image.ImagePacker = image.createImagePacker()
      const option: image.PackingOption = { format: 'image/jpeg', quality: 100 }
      const cropped: ArrayBuffer = await packer.packing(this.imagePixelMap, option)
      const targetPath: string = `${this.cacheDir}/photo_${Date.now()}.jpeg`
      const file = fileIo.openSync(targetPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC | fileIo.OpenMode.WRITE_ONLY)
      try {
        fileIo.writeSync(file.fd, cropped)
      } finally {
        fileIo.closeSync(file.fd)
      }
      const result: PhotoCropResult = { path: targetPath }
      this.pathStack.pop(result as Object)
    } catch (error) {
      ToastUtil.show(`裁剪失败: ${error}`)
    }
  }

  /** 取消裁剪并返回上一页 */
  private cancelCrop(): void {
    this.pathStack.pop()
  }

  /** 构建全屏裁剪页面 */
  build() {
    NavDestination() {
      Column() {
        Stack() {
          Stack() {
            if (this.imagePixelMap !== null) {
              Image(this.imagePixelMap as image.PixelMap)
                .width(this.displayWidth())
                .height(this.displayHeight())
                .position({ x: this.cropOffsetX, y: this.cropOffsetY })
            } else {
              Text('暂无预览')
                .fontSize(14)
                .fontColor(ColorUtils.TEXT_TERTIARY)
            }
          }
          .width('100%')
          .height('100%')
          .clip(true)
          .gesture(PanGesture()
            .onActionStart((): void => {
              this.panStartX = this.cropOffsetX
              this.panStartY = this.cropOffsetY
            })
            .onActionUpdate((event: GestureEvent): void => {
              this.cropOffsetX = this.panStartX + event.offsetX
              this.cropOffsetY = this.panStartY + event.offsetY
              this.clampOffset()
              this.drawMask()
            }))
          .gesture(PinchGesture()
            .onActionStart((): void => {
              this.scaleStart = this.cropScale
            })
            .onActionUpdate((event: GestureEvent): void => {
              const oldScale: number = this.cropScale
              const nextScale: number = Math.max(1, Math.min(4, this.scaleStart * event.scale))
              const centerX: number = this.frameX() + this.frameWidth() / 2
              const centerY: number = this.frameY() + this.frameHeight() / 2
              const oldWidth: number = this.displayWidth(oldScale)
              const newWidth: number = this.displayWidth(nextScale)
              if (oldWidth > 0) {
                const ratio: number = newWidth / oldWidth
                this.cropOffsetX = centerX - (centerX - this.cropOffsetX) * ratio
                this.cropOffsetY = centerY - (centerY - this.cropOffsetY) * ratio
              }
              this.cropScale = nextScale
              this.clampOffset()
              this.drawMask()
            }))

          Canvas(this.context)
            .width('100%')
            .height('100%')
            .hitTestBehavior(HitTestMode.None)
            .onReady(() => this.drawMask())
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor(ColorUtils.SURFACE_LIGHT)
        .clip(true)
        .onAreaChange((oldValue: Area, newValue: Area): void => {
          this.previewWidth = newValue.width as number
          this.previewHeight = newValue.height as number
          this.clampOffset()
          this.drawMask()
        })

        Row({ space: 12 }) {
          Button('取消')
            .layoutWeight(1)
            .height(44)
            .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .onClick(() => this.cancelCrop())
          Button('确认裁剪')
            .layoutWeight(1)
            .height(44)
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .fontColor(ColorUtils.WHITE)
            .onClick(() => this.confirmCrop())
        }
        .width('100%')
        .margin({ top: 16, left: 10, right: 10 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .margin({ bottom: 10 })
    }
    .width('100%')
    .height('100%')
  }
}
