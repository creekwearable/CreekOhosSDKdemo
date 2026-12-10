import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import { CreekLogger, CreekManager, ScanDevice } from 'mylibrary';

export class DeviceManagementController {
  refresh: (() => void) | null = null
}

@Component
export default struct DeviceManagementPage {
  @State devices: ScanDevice[] = []
  @State isLoading: boolean = true
  @State switchingDeviceId: string = ''
  /** bondList重新获取后不一定会刷新页面，防止这种情况的发生，每次重新获取绑定设备列表的时候更新该状态值，就可以出触发刷新*/
  @State listVersion: number = 0
  @Link controller: DeviceManagementController
  private connectedListener: ((device: ScanDevice | null) => void) | null = null

  /** 页面出现时加载绑定设备 */
  aboutToAppear(): void {
    this.connectedListener = (): void => {
      this.listVersion++
    }
    CreekManager.instance.onConnectedDeviceChanged(this.connectedListener)
    this.controller.refresh = (): void => {
      this.loadDevices()
    }
    this.loadDevices()
  }

  /** 页面消失时取消监听 */
  aboutToDisappear(): void {
    if (this.connectedListener !== null) {
      CreekManager.instance.offConnectedDeviceChanged(this.connectedListener)
      this.connectedListener = null
    }
  }

  /** 设备系统标识，连接/查询/切换必须使用 device.id */
  private deviceId(item: ScanDevice): string {
    return item.device?.id ?? item.macAddress ?? ''
  }

  /** 设备显示名称 */
  private deviceName(item: ScanDevice): string {
    const name = item.device?.name ?? ''
    return name.length > 0 ? name : '未命名设备'
  }

  /** 展示地址：优先显示广播 MAC，与 Flutter 设备管理页一致 */
  private displayAddress(item: ScanDevice): string {
    const mac = item.macAddress ?? ''
    return mac.length > 0 ? mac : this.deviceId(item)
  }

  /** 按最近绑定排序 */
  private sortDevices(devices: ScanDevice[]): ScanDevice[] {
    return devices.slice().sort((a: ScanDevice, b: ScanDevice): number => {
      if (a.lastBind === b.lastBind) {
        return 0
      }
      return a.lastBind === true ? -1 : 1
    })
  }

  /** 加载绑定设备并刷新连接状态 */
  private loadDevices(): void {
    if (this.switchingDeviceId.length > 0) {
      return
    }
    this.isLoading = true
    this.devices = []
    CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
      const sorted = this.sortDevices(devices)
      this.devices = sorted
      this.isLoading = false
      CreekManager.instance.refreshConnectedDeviceFrom(sorted, (): void => {
        this.listVersion++
      })
    }, (code: number, message: string): void => {
      this.isLoading = false
      CreekLogger.error('DeviceManagementPage', `getBindDevice failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取设备列表失败')
    })
  }

  /** 规范化设备标识 */
  private normalizeKey(value: string): string {
    return value.trim()
      .split(':')
      .join('')
      .split('-')
      .join('')
      .toLowerCase()
  }

  /** 设备可用于比较的标识 */
  private deviceKeys(item: ScanDevice): string[] {
    const keys: string[] = []
    const id = this.normalizeKey(this.deviceId(item))
    const mac = this.normalizeKey(item.macAddress ?? '')
    if (id.length > 0 && !keys.includes(id)) {
      keys.push(id)
    }
    if (mac.length > 0 && !keys.includes(mac)) {
      keys.push(mac)
    }
    return keys
  }

  /** 是否为当前连接设备：只与全局已连接设备信息比对 */
  private isConnected(item: ScanDevice): boolean {
    const connected = CreekManager.instance.getConnectedDevice()
    if (connected === null) {
      return false
    }
    const connectedKeys = this.deviceKeys(connected)
    if (connectedKeys.length === 0) {
      return false
    }
    for (const key of this.deviceKeys(item)) {
      if (connectedKeys.includes(key)) {
        return true
      }
    }
    return false
  }

  /** 切换到指定设备 */
  private switchDevice(item: ScanDevice): void {
    const deviceId = this.deviceId(item)
    if (deviceId.length === 0 || this.switchingDeviceId.length > 0) {
      return
    }
    if (this.isConnected(item)) {
      ToastUtil.show('当前设备已经连接')
      return
    }
    this.switchingDeviceId = deviceId
    LoadingUtil.show(30000, '设备切换中...')
    setTimeout((): void => {
      if (this.switchingDeviceId.length > 0) {
        this.switchingDeviceId = ''
        LoadingUtil.hide()
      }
    }, 30000)
    CreekLogger.info('DeviceManagementPage', `switch device: ${deviceId}`)
    CreekManager.instance.inTransitionDevice(item, (ok: boolean): void => {
      if (!ok) {
        this.switchingDeviceId = ''
        LoadingUtil.hide()
        ToastUtil.show('设备切换失败')
        return
      }
      CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
        const sorted = this.sortDevices(devices)
        this.devices = sorted
        CreekManager.instance.saveConnectedDevice(item)
        this.listVersion++
        this.switchingDeviceId = ''
        LoadingUtil.hide()
        ToastUtil.show('设备切换成功')
      }, (code: number, message: string): void => {
        this.switchingDeviceId = ''
        LoadingUtil.hide()
        CreekLogger.error('DeviceManagementPage', `getBindDevice failed: ${code}, %{public}s`, message)
        CreekManager.instance.saveConnectedDevice(item)
        this.listVersion++
        ToastUtil.show('设备切换成功')
      })
    }, (code: number, message: string): void => {
      this.switchingDeviceId = ''
      LoadingUtil.hide()
      CreekLogger.error('DeviceManagementPage',
        `inTransitionDevice failed: ${code}, %{public}s`, message)
      ToastUtil.show('设备切换失败')
    })
  }

  /** 设备卡片 */
  @Builder
  DeviceCard(item: ScanDevice, address: string, connected: boolean, switching: boolean,
    anotherSwitching: boolean): void {
    Row() {
      SymbolGlyph($r('sys.symbol.watch'))
        .fontSize(22)
        .fontColor([ColorUtils.PRIMARY_BLUE])
        .margin({ right: 12 })

      Column() {
        Text(this.deviceName(item))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .alignSelf(ItemAlign.Start)
        Text(address)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .margin({ top: 4 })
          .alignSelf(ItemAlign.Start)
        Text(`${this.deviceId(item)}`)
          .fontSize(10)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .margin({ top: 4 })
          .alignSelf(ItemAlign.Start)
        if (item.lastBind === true || connected) {
          Text('最近连接')
            .fontSize(12)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .padding({
              left: 8,
              right: 8,
              top: 3,
              bottom: 3
            })
            .borderRadius(10)
            .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
            .margin({ top: 4 })
            .alignSelf(ItemAlign.Start)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (switching) {
        LoadingProgress()
          .width(24)
          .height(24)
          .color(ColorUtils.PRIMARY_BLUE)
      } else if (connected) {
        Text('已连接')
          .fontSize(13)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .padding({
            left: 10,
            right: 10,
            top: 6,
            bottom: 6
          })
          .borderRadius(12)
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
      } else {
        Button('切换连接')
          .fontSize(13)
          .height(34)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .enabled(!anotherSwitching)
          .onClick((): void => {
            this.switchDevice(item)
          })
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(12)
    .backgroundColor(ColorUtils.WHITE)
    .border({ width: connected ? 1 : 0, color: ColorUtils.PRIMARY_BLUE })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column() {
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color(ColorUtils.PRIMARY_BLUE)
          Text('加载中...')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.devices.length === 0) {
        Column() {
          Text('暂无已绑定设备')
            .fontSize(16)
            .fontColor(ColorUtils.TEXT_PLACEHOLDER)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 8 }) {
          ForEach(this.devices, (item: ScanDevice): void => {
            ListItem() {
              this.DeviceCard(
                item,
                this.displayAddress(item),
                this.isConnected(item),
                this.switchingDeviceId.length > 0 && this.switchingDeviceId === this.deviceId(item),
                this.switchingDeviceId.length > 0 && this.switchingDeviceId !== this.deviceId(item)
              )
            }
          }, (item: ScanDevice): string => {
            const id = this.deviceId(item)
            const connected = this.isConnected(item) ? '1' : '0'
            const lastBind = item.lastBind === true ? '1' : '0'
            const switching = this.switchingDeviceId === id ? '1' : '0'
            return `${id}_${connected}_${lastBind}_${switching}_${this.listVersion}`
          })
        }
        .width('100%')
        .height('100%')
        .padding({
          left: 12,
          right: 12,
          top: 12,
          bottom: 12
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
