import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'
import { CreekGlobal, CreekLogger, CreekManager, ProtocolDeviceInfo } from 'mylibrary'
import { DialCustomerParam } from './DialCustomerPage'

const SHAPE_SQUARE: number = 0
const SHAPE_ROUND: number = 1
const DEV_TYPE_RING: number = 2

class DialItem {
  name: string = ''
  image: string = ''
  zip: string = ''
  square: boolean = false

  constructor(name: string, image: string, zip: string, square: boolean = false) {
    this.name = name
    this.image = `dial_png/${image}.png`
    this.zip = `dial/${zip}.zip`
    this.square = square
  }
}

@Component
export default struct DialListPage {
  @Link pathStack: NavPathStack
  @State deviceInfo: ProtocolDeviceInfo | null = null
  @State deviceInfoLoaded: boolean = false
  @State isRingDevice: boolean = false
  @State dialShape: number = -1
  @State loadFailed: boolean = false
  private circleDials: DialItem[] = [
    new DialItem('fun061101_03', 'fun061101_03', 'fun061101_03'),
    new DialItem('fun_061211_05_2', 'fun_061211_05_2', 'fun_061211_05_2'),
    new DialItem('act06_1201_03', 'act06_1201_03', 'act06_1201_03'),
    new DialItem('1A00286TITN25@LC', '1A00286TITN25@LC', '1A00286TITN25@LC'),
    new DialItem('photo', 'photo', 'photo')
  ]
  private squareDials: DialItem[] = [
    new DialItem('acti06_2', 'acti06_2', 'acti06_2', true),
    new DialItem('func6_pink', 'func6_pink', 'func6_pink', true),
    new DialItem('casi001_01', 'casi001_01', 'casi001_01', true)
  ]

  aboutToAppear(): void {
    this.loadDeviceInfo()
  }

  private loadDeviceInfo(): void {
    this.deviceInfoLoaded = false
    this.isRingDevice = false
    this.dialShape = -1
    this.loadFailed = false

    const cached: ProtocolDeviceInfo | null = CreekGlobal.deviceModel
    if (cached !== null) {
      this.parseDeviceInfo(cached)
      this.deviceInfoLoaded = true
      return
    }

    CreekManager.instance.getDeviceInfo((data: ProtocolDeviceInfo): void => {
      this.parseDeviceInfo(data)
      this.deviceInfoLoaded = true
    }, (code: number, message: string): void => {
      CreekLogger.error('DialListPage', `getDeviceInfo failed: ${code}, %{public}s`, message)
      this.loadFailed = true
      this.deviceInfoLoaded = true
      ToastUtil.show('获取设备信息失败')
    })
  }

  private parseDeviceInfo(info: ProtocolDeviceInfo): void {
    try {
      this.deviceInfo = info
      if (info.devType === DEV_TYPE_RING) {
        this.isRingDevice = true
        return
      }
      if (info.shape === SHAPE_ROUND || info.shape === SHAPE_SQUARE) {
        this.dialShape = info.shape
        return
      }
      this.loadFailed = true
    } catch (error) {
      CreekLogger.error('DialListPage', `parse device info failed: %{public}s`, String(error))
      this.loadFailed = true
    }
  }

  private isReady(): boolean {
    if (!CreekManager.instance.isDeviceConnected()) {
      ToastUtil.show('请先连接蓝牙设备')
      return false
    }
    return true
  }

  private openDialCustomer(item: DialItem): void {
    if (!this.isReady()) {
      return
    }
    if (this.deviceInfo === null) {
      ToastUtil.show('设备信息未就绪，请稍后再试')
      return
    }
    const dialParam: DialCustomerParam = {
      title: item.name,
      image: item.image,
      zip: item.zip,
      shape: this.dialShape,
      deviceInfo: this.deviceInfo
    }
    this.pathStack.pushPath({ name: 'DialCustomerPage', param: dialParam })
  }

  @Builder
  DialCard(item: DialItem) {
    Column() {
      Stack() {
        Image($rawfile(item.image))
          .width(item.square ? 92 : 104)
          .height(item.square ? 92 : 104)
          .objectFit(ImageFit.Cover)
          .borderRadius(item.square ? 12 : 52)
          .borderWidth(1)
          .borderColor(ColorUtils.SURFACE_MUTED)
          .backgroundColor(ColorUtils.SURFACE_LIGHT)
      }
      .width(item.square ? 96 : 108)
      .height(item.square ? 96 : 108)
      .alignContent(Alignment.Center)

      Text(item.name)
        .fontSize(11)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width(item.square ? 96 : 108)
        .textAlign(TextAlign.Center)
        .margin({ top: 6 })
    }
    .padding({ left: 4, right: 4, bottom: 4 })
    .onClick(() => this.openDialCustomer(item))
  }

  @Builder
  DialSection(title: string, items: DialItem[]) {
    Column() {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      Scroll() {
        Row({ space: 14 }) {
          ForEach(items, (item: DialItem): void => {
            this.DialCard(item)
          }, (item: DialItem): string => item.name)
        }
        .padding({ left: 4, right: 4, top: 12, bottom: 8 })
      }
      .width('100%')
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .margin({ bottom: 14 })
  }

  @Builder
  TipsCard(message: string) {
    Column() {
      Text(message)
        .fontSize(16)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding(24)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
  }

  build() {
    Column() {
      if (!this.deviceInfoLoaded) {
        this.TipsCard('正在获取设备信息...')
      } else if (this.isRingDevice) {
        this.TipsCard('当前设备不支持表盘')
      } else if (this.loadFailed || (this.dialShape !== SHAPE_ROUND && this.dialShape !== SHAPE_SQUARE)) {
        Column() {
          this.TipsCard('获取设备信息失败')
          Button('重新获取')
            .fontSize(14)
            .height(38)
            .width(120)
            .margin({ top: 12 })
            .backgroundColor(ColorUtils.PRIMARY_BLUE)
            .fontColor(ColorUtils.WHITE)
            .stateEffect(false)
            .onClick(() => this.loadDeviceInfo())
        }
        .width('100%')
      } else {
        if (this.dialShape === SHAPE_ROUND) {
          this.DialSection('圆形表盘', this.circleDials)
        }
        if (this.dialShape === SHAPE_SQUARE) {
          this.DialSection('方形表盘', this.squareDials)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
    .alignItems(HorizontalAlign.Start)
  }
}
