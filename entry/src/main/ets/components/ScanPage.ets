import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import common from '@ohos.app.ability.common';
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { CreekLogger, CreekManager, HarmonyAutoConnectManager, ScanDevice } from 'mylibrary';

export class ScanPageController {
  refresh: (() => void) | null = null
}

@Component
export default struct ScanPage {
  @State devices: ScanDevice[] = []
  @State connectedDevice: ScanDevice | null = null
  @State keyword: string = ''
  @State connecting: boolean = false
  private scanId: string = ''
  private scanning: boolean = false
  private scanTimer: number = -1
  private previousConnectedDevice: ScanDevice | null = null
  private previousConnectedState: boolean = false
  @Link controller: ScanPageController
  private connectedListener: ((device: ScanDevice | null) => void) | null = null

  /** 页面出现时初始化 */
  aboutToAppear(): void {
    // 扫描页期间暂停鸿蒙端自连，避免两套扫描互相取消。
    HarmonyAutoConnectManager.instance.suspend()
    this.scanning = true
    this.connectedDevice = CreekManager.instance.getConnectedDevice()
    this.connectedListener = (device: ScanDevice | null): void => {
      this.connectedDevice = device
    }
    CreekManager.instance.onConnectedDeviceChanged(this.connectedListener)
    this.controller.refresh = (): void => {
      this.startScan(true)
    }
    this.requestBlePermissions().then((granted: boolean): void => {
      if (granted && this.scanning) {
        this.startScan(true)
      }
    })
  }

  /** 申请蓝牙权限 */
  private async requestBlePermissions(): Promise<boolean> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const atManager = abilityAccessCtrl.createAtManager()
      const permissions: Array<Permissions> = [
        'ohos.permission.ACCESS_BLUETOOTH',
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ]
      const result = await atManager.requestPermissionsFromUser(context, permissions)
      let granted = true
      for (const item of result.authResults) {
        if (item !== 0) {
          granted = false
        }
      }
      CreekLogger.info('CreekHost', 'ble permissions granted: %{public}s', `${granted}`)
      return granted
    } catch (error) {
      CreekLogger.error('CreekHost', 'request ble permissions failed: %{public}s', `${error}`)
      return false
    }
  }

  /** 页面消失时清理 */
  aboutToDisappear(): void {
    this.scanning = false
    HarmonyAutoConnectManager.instance.resume()
    if (this.scanTimer >= 0) {
      clearTimeout(this.scanTimer)
      this.scanTimer = -1
    }
    this.controller.refresh = null
    if (this.connectedListener !== null) {
      CreekManager.instance.offConnectedDeviceChanged(this.connectedListener)
      this.connectedListener = null
    }
    CreekManager.instance.stopScan()
  }

  /** 发起扫描 */
  private startScan(clearDevices: boolean = true): void {
    if (!this.scanning) {
      return
    }
    CreekManager.instance.stopScan()
    if (clearDevices) {
      this.devices = []
    }
    this.scanId = CreekManager.instance.scan(20,
      (list: ScanDevice[]): void => {
        this.devices = list
      },
      (): void => {
        CreekLogger.info('CreekHost', 'scan end')
        if (this.scanning && this.scanTimer < 0) {
          this.scanTimer = setTimeout((): void => {
            this.scanTimer = -1
            if (this.scanning) {
              this.startScan(false)
            }
          }, 300)
        }
      }
    )
  }

  /** 获取设备 ID */
  private deviceId(item: ScanDevice): string {
    return item.device?.id ?? item.macAddress ?? ''
  }

  /** 获取设备名称 */
  private deviceName(item: ScanDevice): string {
    return item.device?.name ?? item.macAddress ?? '未知设备'
  }

  /** 规范化 MAC 地址 */
  private normalizeMac(value: string): string {
    return value.trim()
      .split(':')
      .join('')
      .split('-')
      .join('')
      .toLowerCase()
  }

  /** 设备去重键 */
  private deviceKey(item: ScanDevice): string {
    return this.normalizeMac(item.macAddress ?? this.deviceId(item))
  }

  /** 设备可能拥有的全部匹配键 */
  private deviceKeys(item: ScanDevice): string[] {
    const keys: string[] = []
    const macKey = this.normalizeMac(item.macAddress ?? '')
    if (macKey.length > 0) {
      keys.push(macKey)
    }
    const idKey = this.normalizeMac(this.deviceId(item))
    if (idKey.length > 0 && !keys.includes(idKey)) {
      keys.push(idKey)
    }
    return keys
  }

  /** 是否为当前已连接设备 */
  private isConnectedDevice(item: ScanDevice): boolean {
    if (this.connectedDevice === null) {
      return false
    }
    const connectedKeys = this.deviceKeys(this.connectedDevice)
    for (const key of this.deviceKeys(item)) {
      if (connectedKeys.includes(key)) {
        return true
      }
    }
    return false
  }

  private setConnecting(value: boolean, reason: string): void {
    CreekLogger.info('ScanPage', 'connecting: %{public}s',
      `${this.connecting} -> ${value}, reason=${reason}`)
    this.connecting = value
  }

  /** 连接成功：清除回滚快照，再异步刷新绑定库并同步到首页 */
  private finishConnectSuccess(item: ScanDevice): void {
    this.previousConnectedDevice = null
    this.previousConnectedState = false
    this.connectedDevice = item
    this.setConnecting(false, 'connect success')
    LoadingUtil.hide()
    ToastUtil.show('连接成功')
    CreekManager.instance.getBindDevice((): void => {
      CreekManager.instance.saveConnectedDevice(item)
      this.connectedDevice = item
    }, (code: number, message: string): void => {
      CreekLogger.error('ScanPage', `getBindDevice failed: ${code}, %{public}s`, message)
      CreekManager.instance.saveConnectedDevice(item)
      this.connectedDevice = item
    })
  }

  /** 连接或绑定失败：回滚到发起连接前的设备/连接状态 */
  private finishConnectFailure(needDisconnect: boolean, code: number, message: string): void {
    if (needDisconnect) {
      CreekManager.instance.disconnect()
    }
    CreekManager.instance.restoreConnection(
      this.previousConnectedDevice,
      this.previousConnectedState
    )
    this.connectedDevice = this.previousConnectedDevice
    this.previousConnectedDevice = null
    this.previousConnectedState = false
    this.setConnecting(false, 'connect failure')
    LoadingUtil.hide()
    if (code !== 0 || message.length > 0) {
      CreekLogger.error('ScanPage', `connect failed: ${code}, %{public}s`, message)
    }
    ToastUtil.show(message.length > 0 ? `${message}` : '连接失败')
  }

  /** 按关键字过滤设备 */
  private filteredDevices(): ScanDevice[] {
    const keyword = this.keyword.trim().toLowerCase()
    const key = this.normalizeMac(this.keyword)
    const cached = this.connectedDevice

    let merged: ScanDevice[] = []
    const keys: string[] = []
    const all = cached === null ? this.devices : [cached].concat(this.devices)
    for (const item of all) {
      const itemKey = this.deviceKey(item)
      if (itemKey.length > 0 && keys.includes(itemKey)) {
        continue
      }
      if (itemKey.length > 0) {
        keys.push(itemKey)
      }
      merged.push(item)
    }

    let pinned: ScanDevice | null = null
    for (const item of merged) {
      if (this.isConnectedDevice(item)) {
        pinned = item
        break
      }
    }

    const rest = merged.filter((item: ScanDevice): boolean => {
      if (item === pinned) {
        return false
      }
      if (keyword.length === 0) {
        return true
      }
      const nameMatch = this.deviceName(item).toLowerCase().includes(keyword)
      const macMatch = key.length > 0 && this.deviceKey(item).includes(key)
      return nameMatch || macMatch
    }).sort((a: ScanDevice, b: ScanDevice): number => {
      return (b.rssi ?? -999) - (a.rssi ?? -999)
    })

    return pinned === null ? rest : [pinned].concat(rest)
  }

  /** 页面布局 */
  build() {
    Column() {
      TextInput({ placeholder: '搜索设备名称或 MAC' })
        .width('100%')
        .margin({ bottom: 12 })
        .onChange((value: string): void => {
          this.keyword = value
        })

      List() {
        ForEach(this.filteredDevices(), (item: ScanDevice): void => {
          ListItem() {
            Row() {
              Column() {
                Text(this.deviceName(item))
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                Text(`设备MAC: ${item.macAddress ?? ''}`)
                  .fontSize(13)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .margin({ top: 4 })
                Text(`设备ID: ${item.device?.id ?? ''}`)
                  .fontSize(10)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Column() {
                Text(`${item.rssi ?? 0} dBm`)
                  .fontSize(13)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .margin({ bottom: 6 })

                Button(this.isConnectedDevice(item) ? '断开连接' : '连接')
                  .fontSize(14)
                  .backgroundColor(this.isConnectedDevice(item) ? ColorUtils.DANGER_RED : ColorUtils.ACCENT_INDIGO)
                  .enabled(!this.connecting)
                  .onClick(() => {
                    const id = this.deviceId(item)
                    if (id.length === 0 || this.connecting) {
                      return
                    }
                    if (this.isConnectedDevice(item)) {
                      this.setConnecting(true, 'disconnect click')
                      LoadingUtil.show()
                      CreekManager.instance.disconnect()
                      this.connectedDevice = null
                      this.setConnecting(false, 'disconnect done')
                      LoadingUtil.hide()
                      ToastUtil.show('断开连接成功')
                      return
                    }

                    this.previousConnectedDevice = CreekManager.instance.getConnectedDevice()
                    this.previousConnectedState = CreekManager.instance.isDeviceConnected()
                    this.setConnecting(true, 'connect click')
                    LoadingUtil.show()
                    CreekLogger.info('ScanPage', 'before CreekManager.connect')
                    CreekManager.instance.connect(item, (ok: boolean): void => {
                      if (!ok) {
                        this.finishConnectFailure(false, 0, '')
                        return
                      } else {
                        CreekManager.instance.bindingDevice(item, (bindOk: boolean): void => {
                          if (!bindOk) {
                            this.finishConnectFailure(true, 0, '')
                            return
                          } else {
                            this.finishConnectSuccess(item)
                          }
                        }, (code: number, message: string): void => {
                          this.finishConnectFailure(true, code, message)
                        }, "")
                      }
                    }, (code: number, message: string): void => {
                      this.finishConnectFailure(true, code, message)
                    })

                  })
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .padding(10)
            .justifyContent(FlexAlign.SpaceBetween)
            .backgroundColor(ColorUtils.WHITE)
            .borderRadius(12)
            .margin({ bottom: 5 })
          }
        }, (item: ScanDevice): string => this.deviceId(item))
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({
      left: 16,
      right: 16,
      top: 8,
      bottom: 24
    })
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
