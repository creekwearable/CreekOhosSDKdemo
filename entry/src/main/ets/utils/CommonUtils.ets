import util from '@ohos.util'
import { collections } from '@kit.ArkTS'
import { RingHealthType } from 'mylibrary'

export class CommonUtils {
  /** 文件上传通用错误码转错误信息，code 20 无对应错误码 */
  static uploadErrorMessage(code: number): string {
    switch (code) {
      case 0:
        return '成功'
      case 1:
        return 'SVC handler is missing'
      case 2:
        return 'SoftDevice has not been enabled'
      case 3:
        return 'Internal Error'
      case 4:
        return 'No Memory for operation'
      case 5:
        return 'Not found'
      case 6:
        return 'Not supported'
      case 7:
        return 'Invalid Parameter'
      case 8:
        return 'Invalid state'
      case 9:
        return 'Invalid Length'
      case 10:
        return 'Invalid Flags'
      case 11:
        return 'Invalid Data'
      case 12:
        return 'Invalid Data size'
      case 13:
        return 'Operation timed out'
      case 14:
        return 'Null Pointer'
      case 15:
        return 'Forbidden Operation'
      case 16:
        return 'Bad Memory Address'
      case 17:
        return 'Busy'
      case 18:
        return 'Maximum connection count exceeded'
      case 19:
        return 'Not enough resources for operation'
      case 21:
        return 'Not enough space for operation'
      default:
        return `未知错误(${code})`
    }
  }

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
