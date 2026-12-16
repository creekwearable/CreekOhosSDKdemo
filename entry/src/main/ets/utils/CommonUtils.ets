import util from '@ohos.util'
import { collections } from '@kit.ArkTS'
import { RingHealthType } from 'mylibrary'

export class CommonUtils {
  /** 将字节数格式化为 B/KB/MB/GB/TB */
  static formatBytes(size: number): string {
    if (!Number.isFinite(size) || size <= 0) {
      return '0 B'
    }
    const units: string[] = ['B', 'KB', 'MB', 'GB', 'TB']
    let value: number = size
    let unitIndex: number = 0
    while (value >= 1024 && unitIndex < units.length - 1) {
      value = value / 1024
      unitIndex++
    }
    if (unitIndex === 0) {
      return `${Math.round(value)} B`
    }
    return `${value.toFixed(1)} ${units[unitIndex]}`
  }

  /** 将协议字节数组转换为字符串，并清除结尾 0 字节 */
  static protoBytesToString(bytes: collections.Uint8Array): string {
    const data = new Uint8Array(bytes.length)
    for (let i: number = 0; i < bytes.length; i++) {
      data[i] = bytes[i]
    }
    const decoded: string = new util.TextDecoder().decode(data)
    const zeroIndex: number = decoded.indexOf('\0')
    return (zeroIndex >= 0 ? decoded.substring(0, zeroIndex) : decoded).trim()
  }

  /** 规范化点测健康类型，对齐 Flutter firstWhere(orElse: RING_HEART_RATE) */
  static normalizeRingHealthType(healthType: RingHealthType): RingHealthType {
    switch (healthType) {
      case RingHealthType.RING_HEART_RATE:
      case RingHealthType.RING_STRESS:
      case RingHealthType.RING_SPO2:
      case RingHealthType.RING_HRV:
      case RingHealthType.RING_RESPIRATORY_RATE:
      case RingHealthType.AF:
        return healthType
      default:
        return RingHealthType.RING_HEART_RATE
    }
  }
}
