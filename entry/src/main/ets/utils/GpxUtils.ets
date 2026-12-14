import buffer from '@ohos.buffer'
import { CreekLogger } from 'mylibrary'

/** GPX 轨迹点 */
export interface TrackPoint {
  lat: number
  lon: number
}

/** GPX 解析工具类 */
export class GpxUtils {
  /** 从 GPX 文件字节中解析轨迹点 */
  static parseTrackPoints(bytes: Uint8Array): TrackPoint[] {
    if (bytes.length === 0) {
      return []
    }
    try {
      const data: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset,
        bytes.byteOffset + bytes.length) as ArrayBuffer
      return GpxUtils.parseTrackPointsFromText(buffer.from(data).toString('utf8'))
    } catch (error) {
      CreekLogger.error('GpxUtils', `parse gpx failed: %{public}s`, `${error}`)
      return []
    }
  }

  /** 从 GPX 文本中解析轨迹点，支持 trkpt / rtept / wpt */
  static parseTrackPointsFromText(text: string): TrackPoint[] {
    const points: TrackPoint[] = []
    const pointRegex: RegExp = /<(trkpt|rtept|wpt)[^>]*>/gi
    let match: RegExpExecArray | null = pointRegex.exec(text)
    while (match !== null) {
      const latMatch: RegExpExecArray | null = /lat=["']([-0-9.]+)["']/i.exec(match[0])
      const lonMatch: RegExpExecArray | null = /lon=["']([-0-9.]+)["']/i.exec(match[0])
      if (latMatch !== null && lonMatch !== null) {
        const lat: number = parseFloat(latMatch[1])
        const lon: number = parseFloat(lonMatch[1])
        if (Number.isFinite(lat) && Number.isFinite(lon)) {
          points.push({ lat: lat, lon: lon })
        }
      }
      match = pointRegex.exec(text)
    }
    return points
  }
}
