import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import { CommandTypes, CreekLogger, CreekManager, ScanDevice, SdkEvent, SdkEventListener } from 'mylibrary';
import { CreekLoadingOverlay } from '../components/CreekLoadingOverlay';
import ScanPage, { ScanPageController } from '../components/ScanPage';
import DeviceManagementPage, { DeviceManagementController } from '../components/DeviceManagementPage';
import GetDetailPage, { GetDetailParam } from '../components/GetDetailPage';
import CommandPage from '../components/CommandPage';
import UserInfoDataPage from '../components/UserInfoDataPage';
import OtaPage from '../components/OtaPage';
import SuperNotifiPage from '../components/SuperNotifiPage';
import TrainingLoadPage from '../components/TrainingLoadPage';
import AlarmPage from '../components/AlarmPage';
import CardioFitnessPage from '../components/CardioFitnessPage';
import SyncPage from '../components/SyncPage';
import ContactPage from '../components/ContactPage';
import MessagePage from '../components/MessagePage';
import CallPhonePage from '../components/CallPhonePage';
import CallStatusPage from '../components/CallStatusPage';
import MusicPage from '../components/MusicPage';
import MusicControlPage from '../components/MusicControlPage';
import SystemPage from '../components/SystemPage';
import DelSportRecordPage from '../components/DelSportRecordPage';
import DialPathParsePage from '../components/DialPathParsePage';
import SportCoursePage from '../components/SportCoursePage';
import GeoPage from '../components/GeoPage';
import SportControlPage from '../components/SportControlPage';
import HealthMeasurePage from '../components/HealthMeasurePage';
import AfHealthMeasurePage from '../components/AfHealthMeasurePage';
import RingReminderPage from '../components/RingReminderPage';
import AiChatPage from '../components/AiChatPage';
import AiDialPage from '../components/AiDialPage';
import PhotoDialPage from '../components/PhotoDialPage';
import PhotoCropPage, { PhotoCropParam } from '../components/PhotoCropPage';
import VideoDialPage from '../components/VideoDialPage';
import OtaUpdateServicePage from '../components/OtaUpdateServicePage';
import HealthRealtimePage from '../components/HealthRealtimePage';
import CalendarPage from '../components/CalendarPage';
import RingtonePage from '../components/RingtonePage';
import CustomFocusModePage from '../components/CustomFocusModePage';
import CustomFocusModeEditPage from '../components/CustomFocusModeEditPage';
import SportAdjustPage from '../components/SportAdjustPage';
import HeartRateZonePage from '../components/HeartRateZonePage';
import AiFeatureConfigPage from '../components/AiFeatureConfigPage';
import HealthMonitorOperatePage from '../components/HealthMonitorOperatePage';
import DialListPage from '../components/DialListPage';
import DialSettingPage from '../components/DialSettingPage';
import DialCustomerPage, { DialCustomerParam } from '../components/DialCustomerPage';
import deviceInfo from '@ohos.deviceInfo';
import GestureControlPage from '../components/GestureControlPage';
import PairingCodeBindPage from '../components/PairingCodeBindPage';
import HomeContent from '../components/HomeContent';
import SettingsContent from '../components/SettingsContent';

interface PageNavParam {
  title: string
}

/** 标题 */
function navTitle(name: string, param: Object): string {
  if (name === 'GetDetailPage') {
    return (param as GetDetailParam).title
  }
  if (name === 'ScanPage') {
    return '蓝牙设备'
  }
  if (name === 'DeviceManagementPage') {
    return '设备管理'
  }
  if (name === 'DialSettingPage') {
    return '表盘设置'
  }
  if (name === 'CustomFocusModePage') {
    return '自定义专注模式'
  }
  if (name === 'CustomFocusModeEditPage'){
    return '新增自定义专注模式'
  }
  const pageParam = param as PageNavParam
  if (pageParam !== undefined && pageParam !== null && typeof pageParam.title === 'string' &&
    pageParam.title.length > 0) {
    return pageParam.title
  }
  return name
}

@Entry
@Component
struct Index {
  @State boundDevice: ScanDevice | null = null
  @State keyword: string = ''
  @State isConnected: boolean = false
  @State currentTab: number = 0
  @StorageLink('creekShowLoading') showLoading: boolean = false
  @StorageLink('creekLoadingMessage') loadingMessage: string = '处理中...'
  @State pathStack: NavPathStack = new NavPathStack()
  private tabsController: TabsController = new TabsController()
  private homeConnectionSeq: number = 0
  @State scanController: ScanPageController = new ScanPageController()
  @State deviceManagementController: DeviceManagementController = new DeviceManagementController()

  /** SDK 主动删除绑定设备（如授权码匹配失败）时同步首页缓存，避免仍显示数据库已不存在的设备 */
  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method !== CommandTypes.SDK_EVENT_DEL_DEVICE_NOTICE) {
      return
    }
    CreekLogger.info('CreekHost', 'delDeviceNotice received, sync home boundDevice')
    CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
      const lastBind = this.lastBindDevice(devices)
      this.boundDevice = lastBind
      this.refreshHomeConnectionState(lastBind)
      // 同步 SDK 全局"当前连接设备"缓存：无绑定设备时清空，否则刷新为 lastBind，避免残留被删设备
      if (lastBind === null) {
        CreekManager.instance.clearConnectedDevice()
      } else {
        CreekManager.instance.saveConnectedDevice(lastBind)
      }
    }, (): void => {
      this.boundDevice = null
      this.isConnected = false
    })
  }

  /** loading 期间返回键只取消遮罩 */
  onBackPress(): boolean {
    if (this.showLoading) {
      LoadingUtil.hide()
      return true
    }
    return false
  }

  /** 查询首页当前设备的真实连接状态 */
  private refreshHomeConnectionState(device: ScanDevice | null): void {
    if (device === null) {
      this.isConnected = false
      return
    }
    const id = device.device?.id ?? device.macAddress ?? ''
    if (id.length === 0) {
      this.isConnected = false
      return
    }
    const seq = ++this.homeConnectionSeq
    CreekManager.instance.queryBlueDeviceState(id, (connected: boolean): void => {
      if (seq === this.homeConnectionSeq) {
        this.isConnected = connected
      }
    })
  }

  /** 页面出现时初始化 */
  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
    CreekManager.instance.onConnectedDeviceChanged((device: ScanDevice | null): void => {
      if (device !== null) {
        this.boundDevice = device
      }
    })
    CreekManager.instance.onConnectionStateChanged((connected: boolean): void => {
      this.isConnected = connected
    })
    this.isConnected = CreekManager.instance.isDeviceConnected()
    CreekManager.instance.onReady((): void => {
      CreekLogger.info('CreekHost', 'home channel ready, check bound devices for auto reconnect')
      CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
        CreekLogger.info('CreekHost', `home bound devices count=${devices.length}`)
        const lastBind = this.lastBindDevice(devices)
        this.boundDevice = lastBind
        CreekManager.instance.refreshConnectedDeviceFrom(devices, (device: ScanDevice | null): void => {
          if (device !== null) {
            CreekLogger.info('CreekHost', `home auto reconnect synced: id=${device.device?.id ?? device.macAddress ?? ''}`)
            this.boundDevice = device
            this.isConnected = true
          } else {
            CreekLogger.info('CreekHost', 'home auto reconnect: no connected device')
            this.isConnected = false
          }
        })
      }, (code: number, message: string): void => {
        CreekLogger.error('CreekHost', `getBindDevice failed: ${code}, %{public}s`, message)
        ToastUtil.show('获取绑定设备失败')
      })
    })
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
  }

  /** 从绑定设备列表中取最后绑定设备 */
  private lastBindDevice(devices: ScanDevice[]): ScanDevice | null {
    for (const device of devices) {
      if (device.lastBind === true) {
        return device
      }
    }
    return null
  }

  /** 页面刷新菜单 */
  @Builder
  ScanRefreshMenu(name: string): void {
    if (name === 'ScanPage') {
      Text('刷新')
        .fontSize(16)
        .fontColor(ColorUtils.PRIMARY_BLUE)
        .height('100%')
        .align(Alignment.Center)
        .padding({
          left: 8,
          right: 0,
          top: 0,
          bottom: 0
        })
        .margin({ right: 16 })
        .onClick(() => {
          const refresh = this.scanController.refresh
          if (refresh !== null) {
            refresh()
          }
        })
    }
    if (name === 'DeviceManagementPage') {
      Text('刷新')
        .fontSize(16)
        .fontColor(ColorUtils.PRIMARY_BLUE)
        .height('100%')
        .align(Alignment.Center)
        .padding({
          left: 8,
          right: 0,
          top: 0,
          bottom: 0
        })
        .margin({ right: 16 })
        .onClick(() => {
          const refresh = this.deviceManagementController.refresh
          if (refresh !== null) {
            refresh()
          }
        })
    }
    if (name === 'DialListPage') {
      SymbolGlyph($r('sys.symbol.gearshape'))
        .fontSize(22)
        .fontColor([ColorUtils.PRIMARY_BLUE])
        .height('100%')
        .align(Alignment.Center)
        .margin({ right: 16 })
        .onClick(() => {
          this.pathStack.pushPath({ name: 'DialSettingPage' })
        })
    }
  }

  /** 导航目标组件 */
  @Builder
  AppDestination(name: string, param: Object): void {
    NavDestination() {
      if (name === 'GetDetailPage') {
        GetDetailPage({
          title: (param as GetDetailParam).title,
          commandType: (param as GetDetailParam).commandType
        })
      } else if (name === 'GestureControlPage') {
        GestureControlPage()
      } else if (name === 'PairingCodeBindPage') {
        PairingCodeBindPage()
      } else if (name === 'ScanPage') {
        ScanPage({ controller: $scanController })
      } else if (name === 'DeviceManagementPage') {
        DeviceManagementPage({ controller: $deviceManagementController })
      } else if (name === 'CommandPage') {
        CommandPage()
      } else if (name === 'UserInfoDataPage') {
        UserInfoDataPage()
      } else if (name === 'OtaPage') {
        OtaPage()
      } else if (name === 'SuperNotifiPage') {
        SuperNotifiPage()
      } else if (name === 'TrainingLoadPage') {
        TrainingLoadPage()
      } else if (name === 'AlarmPage') {
        AlarmPage()
      } else if (name === 'CardioFitnessPage') {
        CardioFitnessPage()
      } else if (name === 'SyncPage') {
        SyncPage()
      } else if (name === 'ContactPage') {
        ContactPage()
      } else if (name === 'MessagePage') {
        MessagePage()
      } else if (name === 'CallPhonePage') {
        CallPhonePage()
      } else if (name === 'CallStatusPage') {
        CallStatusPage()
      } else if (name === 'MusicPage') {
        MusicPage()
      } else if (name === 'SystemPage') {
        SystemPage()
      } else if (name === 'DelSportRecordPage') {
        DelSportRecordPage()
      } else if (name === 'DialPathParsePage') {
        DialPathParsePage()
      } else if (name === 'SportCoursePage') {
        SportCoursePage()
      } else if (name === 'GeoPage') {
        GeoPage()
      } else if (name === 'MusicControlPage') {
        MusicControlPage()
      } else if (name === 'SportControlPage') {
        SportControlPage()
      } else if (name === 'HealthMeasurePage') {
        HealthMeasurePage()
      } else if (name === 'AfHealthMeasurePage') {
        AfHealthMeasurePage()
      } else if (name === 'RingReminderPage') {
        RingReminderPage()
      } else if (name === 'AiChatPage') {
        AiChatPage()
      } else if (name === 'AiDialPage') {
        AiDialPage()
      } else if (name === 'PhotoDialPage') {
        PhotoDialPage({ pathStack: $pathStack })
      } else if (name === 'VideoDialPage') {
        VideoDialPage()
      } else if (name === 'OtaUpdateServicePage') {
        OtaUpdateServicePage()
      } else if (name === 'HealthRealtimePage') {
        HealthRealtimePage()
      } else if (name === 'CalendarPage') {
        CalendarPage()
      } else if (name === 'RingtonePage') {
        RingtonePage()
      } else if (name === 'CustomFocusModePage') {
        CustomFocusModePage({ pathStack: $pathStack })
      } else if (name === 'CustomFocusModeEditPage') {
        CustomFocusModeEditPage({ pathStack: $pathStack })
      } else if (name === 'SportAdjustPage') {
        SportAdjustPage()
      } else if (name === 'HeartRateZonePage') {
        HeartRateZonePage()
      } else if (name === 'AiFeatureConfigPage') {
        AiFeatureConfigPage()
      } else if (name === 'HealthMonitorOperatePage') {
        HealthMonitorOperatePage()
      } else if (name === 'DialCustomerPage') {
        DialCustomerPage({
          title: (param as DialCustomerParam).title,
          image: (param as DialCustomerParam).image,
          zip: (param as DialCustomerParam).zip,
          shape: (param as DialCustomerParam).shape,
          deviceInfo: (param as DialCustomerParam).deviceInfo
        })
      } else if (name === 'PhotoCropPage') {
        PhotoCropPage({
          pathStack: $pathStack,
          photoUri: (param as PhotoCropParam).photoUri,
          cacheDir: (param as PhotoCropParam).cacheDir,
          shape: (param as PhotoCropParam).shape,
          dialWidth: (param as PhotoCropParam).dialWidth,
          dialHeight: (param as PhotoCropParam).dialHeight,
          dialAngle: (param as PhotoCropParam).dialAngle
        })
      } else if (name === 'DialSettingPage') {
        DialSettingPage()
      } else if (name === 'DialListPage') {
        DialListPage({ pathStack: $pathStack })
      } else {
        Text(name)
          .fontSize(20)
      }
    }
    .title(navTitle(name, param))
    .menus(this.ScanRefreshMenu(name))
    .onBackPressed((): boolean => {
      if (this.showLoading) {
        LoadingUtil.hide()
        return true
      }
      return false
    })
  }

  @Builder
  BottomTabBuilder(index: number, icon: Resource, text: string): void {
    Column() {
      SymbolGlyph(icon)
        .fontSize(24)
        .fontColor([this.currentTab === index ? ColorUtils.SYSTEM_BLUE : ColorUtils.TAB_INACTIVE])
      Text(text)
        .fontSize(12)
        .fontColor(this.currentTab === index ? ColorUtils.SYSTEM_BLUE : ColorUtils.TAB_INACTIVE)
        .margin({ top: 2 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Navigation(this.pathStack) {
        Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
          TabContent() {
            HomeContent({
              isConnected: this.isConnected,
              boundDevice: $boundDevice,
              keyword: $keyword,
              pathStack: $pathStack
            })
          }.tabBar(this.BottomTabBuilder(0, $r('sys.symbol.bluetooth'), '蓝牙'))

          TabContent() {
            SettingsContent()
          }.tabBar(this.BottomTabBuilder(1, $r('sys.symbol.gearshape'), '设置'))
        }
        .width('100%')
        .height('100%')
        .scrollable(true)
        .onChange((index: number): void => {
          this.currentTab = index
        })
      }
      .mode(NavigationMode.Stack)
      .hideTitleBar(true)
      .navDestination(this.AppDestination)
      .width('100%')
      .height('100%')
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)

      CreekLoadingOverlay({
        visible: $showLoading,
        message: $loadingMessage
      })
    }
    .width('100%')
    .height('100%')
  }
}
