import { ColorUtils } from '../utils/ColorUtils'
import { GpxUtils, TrackPoint } from '../utils/GpxUtils'

const TRACK_WIDTH: number = 320
const TRACK_HEIGHT: number = 220
const TRACK_PADDING: number = 18

/** 嵌入式轨迹预览使用的 GPX 字节缓存，避免用 ArkUI 状态传递 Uint8Array */
export class GeoTrackStore {
  static gpxBytes: Uint8Array = new Uint8Array(0)

  static setBytes(bytes: Uint8Array): void {
    GeoTrackStore.gpxBytes = bytes
  }
}

interface CanvasPoint {
  x: number
  y: number
}

interface AnimationPosition {
  point: CanvasPoint
  index: number
}

@Component
export default struct GeoTrackPreviewPage {
  @Prop fileName: string = ''
  @Prop @Watch('onFileChanged') revision: number = 0
  @State private playing: boolean = false
  @State private trackProgressText: string = ''
  @State private speedText: string = '1x'
  @State private statusText: string = ''
  private trackPoints: TrackPoint[] = []
  private animatedCount: number = 0
  private animatedDistance: number = 0
  private animationStep: number = 0
  private animationFrameIndex: number = 0
  private animationTimer: number = -1
  private mappedPoints: CanvasPoint[] = []
  private cumulativeDistances: number[] = []
  private totalTrackDistance: number = 0
  private speed: number = 1
  private readonly speedValues: number[] = [0.5, 1, 2, 4, 8, 16, 32, 64]
  private readonly speedLabels: string[] = ['0.5x', '1x', '2x', '4x', '8x', '16x', '32x', '64x']
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings)

  /** 组件出现时解析轨迹并开始播放 */
  aboutToAppear(): void {
    this.loadTrack()
  }

  /** 组件销毁时停止动画 */
  aboutToDisappear(): void {
    this.stopTimer()
  }

  /** 文件刷新序号变化时重新加载 */
  onFileChanged(): void {
    this.loadTrack()
  }

  /** 解析当前 GPX 并开始预览动画 */
  private loadTrack(): void {
    this.stopTimer()
    this.trackPoints = GpxUtils.parseTrackPoints(GeoTrackStore.gpxBytes)
    if (this.trackPoints.length === 0) {
      this.statusText = '未解析到轨迹点'
      this.playing = false
      this.trackProgressText = ''
      this.drawTrack()
      return
    }
    this.statusText = ''
    this.prepareTrackMetrics()
    this.resetTrack(true)
  }

  /** 将经纬度转换为画布坐标 */
  private mapPoint(point: TrackPoint, minLon: number, maxLon: number,
    minLat: number, maxLat: number, scale: number, offsetX: number, offsetY: number): CanvasPoint {
    return {
      x: offsetX + (point.lon - minLon) * scale,
      y: TRACK_HEIGHT - offsetY - (point.lat - minLat) * scale
    }
  }

  /** 预计算轨迹点坐标和累计长度 */
  private prepareTrackMetrics(): void {
    this.mappedPoints = []
    this.cumulativeDistances = []
    this.totalTrackDistance = 0
    const points: TrackPoint[] = this.trackPoints
    if (points.length === 0) {
      return
    }

    let minLon: number = points[0].lon
    let maxLon: number = points[0].lon
    let minLat: number = points[0].lat
    let maxLat: number = points[0].lat
    for (const point of points) {
      minLon = Math.min(minLon, point.lon)
      maxLon = Math.max(maxLon, point.lon)
      minLat = Math.min(minLat, point.lat)
      maxLat = Math.max(maxLat, point.lat)
    }
    const lonRange: number = maxLon - minLon
    const latRange: number = maxLat - minLat
    const scale: number = Math.min(
      (TRACK_WIDTH - 2 * TRACK_PADDING) / Math.max(lonRange, 1e-9),
      (TRACK_HEIGHT - 2 * TRACK_PADDING) / Math.max(latRange, 1e-9)
    )
    const offsetX: number = (TRACK_WIDTH - lonRange * scale) / 2
    const offsetY: number = (TRACK_HEIGHT - latRange * scale) / 2

    for (const point of points) {
      this.mappedPoints.push(this.mapPoint(point, minLon, maxLon,
        minLat, maxLat, scale, offsetX, offsetY))
    }

    const distances: number[] = [0]
    for (let i: number = 1; i < this.mappedPoints.length; i++) {
      const prev: CanvasPoint = this.mappedPoints[i - 1]
      const current: CanvasPoint = this.mappedPoints[i]
      const dx: number = current.x - prev.x
      const dy: number = current.y - prev.y
      distances.push(distances[i - 1] + Math.sqrt(dx * dx + dy * dy))
    }
    this.cumulativeDistances = distances
    this.totalTrackDistance = distances.length > 0 ? distances[distances.length - 1] : 0
  }

  /** 按累计长度获取轨迹当前位置 */
  private currentPositionAtDistance(distance: number): AnimationPosition {
    if (this.mappedPoints.length === 0) {
      return { point: { x: 0, y: 0 }, index: 0 }
    }
    if (this.mappedPoints.length === 1 || distance <= 0) {
      return { point: this.mappedPoints[0], index: 0 }
    }

    const target: number = Math.min(distance, this.totalTrackDistance)
    let low: number = 1
    let high: number = this.mappedPoints.length - 1
    while (low < high) {
      const mid: number = Math.floor((low + high) / 2)
      if (this.cumulativeDistances[mid] < target) {
        low = mid + 1
      } else {
        high = mid
      }
    }

    const prev: CanvasPoint = this.mappedPoints[low - 1]
    const next: CanvasPoint = this.mappedPoints[low]
    const segmentDistance: number = this.cumulativeDistances[low] - this.cumulativeDistances[low - 1]
    const fraction: number = segmentDistance > 0
      ? (target - this.cumulativeDistances[low - 1]) / segmentDistance : 0
    return {
      point: {
        x: prev.x + (next.x - prev.x) * fraction,
        y: prev.y + (next.y - prev.y) * fraction
      },
      index: low
    }
  }

  /** 绘制完整灰色路线和已走蓝色路线 */
  private drawTrack(): void {
    const ctx: CanvasRenderingContext2D = this.canvasContext
    ctx.clearRect(0, 0, TRACK_WIDTH, TRACK_HEIGHT)
    if (this.mappedPoints.length === 0) {
      return
    }

    ctx.lineWidth = 2
    ctx.strokeStyle = '#ffd0d0d0'
    ctx.beginPath()
    ctx.moveTo(this.mappedPoints[0].x, this.mappedPoints[0].y)
    for (let i: number = 1; i < this.mappedPoints.length; i++) {
      ctx.lineTo(this.mappedPoints[i].x, this.mappedPoints[i].y)
    }
    ctx.stroke()

    const position = this.currentPositionAtDistance(this.animatedDistance)
    ctx.lineWidth = 4
    ctx.strokeStyle = '#ff2f54eb'
    ctx.beginPath()
    ctx.moveTo(this.mappedPoints[0].x, this.mappedPoints[0].y)
    for (let i: number = 1; i <= position.index; i++) {
      ctx.lineTo(this.mappedPoints[i].x, this.mappedPoints[i].y)
    }
    ctx.lineTo(position.point.x, position.point.y)
    ctx.stroke()

    const start: CanvasPoint = this.mappedPoints[0]
    ctx.beginPath()
    ctx.arc(start.x, start.y, 4, 0, Math.PI * 2)
    ctx.fillStyle = '#ff52c41a'
    ctx.fill()

    ctx.beginPath()
    ctx.arc(position.point.x, position.point.y, 11, 0, Math.PI * 2)
    ctx.fillStyle = '#332f54eb'
    ctx.fill()
    ctx.beginPath()
    ctx.arc(position.point.x, position.point.y, 5, 0, Math.PI * 2)
    ctx.fillStyle = '#ff2f54eb'
    ctx.fill()
  }

  /** 停止动画定时器 */
  private stopTimer(): void {
    if (this.animationTimer >= 0) {
      clearTimeout(this.animationTimer)
      this.animationTimer = -1
    }
  }

  /** 更新进度文本 */
  private updateTrackProgressText(): void {
    this.trackProgressText = `${this.animatedCount}/${this.trackPoints.length}`
  }

  /** 计算当前速度下的每帧步长 */
  private refreshAnimationStep(): void {
    const duration: number = Math.min(90000, Math.max(25000, this.totalTrackDistance * 45))
    const frameCount: number = Math.max(1, Math.floor(duration / 16))
    this.animationStep = this.totalTrackDistance / frameCount * this.speed
  }

  /** 从当前位置继续播放 */
  private playTrack(): void {
    if (this.trackPoints.length === 0 || this.totalTrackDistance <= 0) {
      return
    }
    this.stopTimer()
    if (this.animatedDistance >= this.totalTrackDistance) {
      this.animatedDistance = 0
      this.animatedCount = 1
    }
    this.refreshAnimationStep()
    this.playing = true

    const nextFrame = (): void => {
      this.animatedDistance = Math.min(this.totalTrackDistance,
        this.animatedDistance + this.animationStep)
      const position = this.currentPositionAtDistance(this.animatedDistance)
      this.animatedCount = Math.max(1, Math.min(this.trackPoints.length, position.index + 1))
      this.animationFrameIndex++
      if (this.animationFrameIndex % 8 === 0) {
        this.updateTrackProgressText()
      }
      this.drawTrack()
      if (this.animatedDistance >= this.totalTrackDistance) {
        this.animatedDistance = this.totalTrackDistance
        this.animatedCount = this.trackPoints.length
        this.updateTrackProgressText()
        this.drawTrack()
        this.stopTimer()
        this.playing = false
        return
      }
      this.animationTimer = setTimeout(nextFrame, 16)
    }
    this.animationTimer = setTimeout(nextFrame, 16)
  }

  /** 暂停播放 */
  private pauseTrack(): void {
    this.stopTimer()
    this.playing = false
  }

  /** 重置播放 */
  private resetTrack(autoPlay: boolean): void {
    this.stopTimer()
    this.animatedDistance = 0
    this.animatedCount = this.trackPoints.length > 0 ? 1 : 0
    this.animationFrameIndex = 0
    this.playing = false
    this.updateTrackProgressText()
    this.drawTrack()
    if (autoPlay && this.trackPoints.length > 0) {
      this.playTrack()
    }
  }

  /** 选择播放速度 */
  private showSpeedPicker(): void {
    const selected: number = this.speedValues.indexOf(this.speed)
    TextPickerDialog.show({
      range: this.speedLabels,
      selected: selected >= 0 ? selected : 1,
      onAccept: (result: TextPickerResult): void => {
        const index: number = result.index as number
        if (index >= 0 && index < this.speedValues.length) {
          this.speed = this.speedValues[index]
          this.speedText = this.speedLabels[index]
          if (this.playing) {
            this.playTrack()
          }
        }
      }
    })
  }

  /** 构建轨迹预览组件 */
  build() {
    Column() {
      Row() {
        Text(this.fileName.length > 0 ? this.fileName : '轨迹预览')
          .fontSize(15)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.speedText)
          .fontSize(13)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .onClick(() => this.showSpeedPicker())
      }
      .width('100%')

      Canvas(this.canvasContext)
        .width(TRACK_WIDTH)
        .height(TRACK_HEIGHT)
        .backgroundColor(ColorUtils.WHITE)
        .borderRadius(10)
        .margin({ top: 10 })
        .onReady(() => {
          this.drawTrack()
        })

      Row() {
        Text(this.trackProgressText)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .layoutWeight(1)
        Text(this.playing ? '播放中' : '已暂停')
          .fontSize(12)
          .fontColor(this.playing ? ColorUtils.PRIMARY_BLUE : ColorUtils.TEXT_TERTIARY)
      }
      .width('100%')
      .margin({ top: 10 })

      Row({ space: 10 }) {
        Button('暂停')
          .fontSize(14)
          .layoutWeight(1)
          .enabled(this.playing)
          .onClick(() => this.pauseTrack())

        Button('恢复')
          .fontSize(14)
          .layoutWeight(1)
          .enabled(!this.playing && this.trackPoints.length > 0)
          .onClick(() => this.playTrack())

        Button('重置')
          .fontSize(14)
          .layoutWeight(1)
          .onClick(() => this.resetTrack(true))

        Button('速度')
          .fontSize(14)
          .layoutWeight(1)
          .onClick(() => this.showSpeedPicker())
      }
      .width('100%')
      .margin({ top: 16 })

      if (this.statusText.length > 0) {
        Text(this.statusText)
          .fontSize(13)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .width('100%')
          .margin({ top: 16 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
  }
}
