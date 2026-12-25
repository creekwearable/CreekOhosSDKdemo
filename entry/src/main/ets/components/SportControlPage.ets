import { LengthMetrics } from '@kit.ArkUI';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { geoLocationManager } from '@kit.LocationKit';
import { ColorUtils } from '../utils/ColorUtils';
import { ToastUtil } from '../utils/ToastUtil';
import {
  ActionType,
  CommandTypes,
  CreekLogger,
  CreekManager,
  ExerciseControlType,
  GpsOperateType,
  LiveSportControlListenEventModel,
  LiveSportDataListenEventModel,
  ProtocolExerciseControlOperate,
  ProtocolExerciseGpsInfo,
  ProtocolExerciseSyncRealtimeInfo,
  SdkEvent,
  SdkEventListener,
  SportGpsListenEventModel,
  SportType,
  TranDirectionType
} from 'mylibrary';

@Observed
class SportLiveViewState {
  tranType: number = 0
  sportType: number = 0
  controlType: number = 0
  totalDurations: number = 0
  kmPace: number = 0
  avgKmPace: number = 0
  miPace: number = 0
  avgMiPace: number = 0
  kmSpeed: number = 0
  avgKmSpeed: number = 0
  miSpeed: number = 0
  avgMiSpeed: number = 0
  totalDistance: number = 0
  latitude: number = 0
  longitude: number = 0
  elevation: number = 0
  stepStride: number = 0
  stepFrequency: number = 0
  totalClimbHeight: number = 0
  hrValue: number = 0
  maxHrValue: number = 0
  minHrValue: number = 0
  totalCalories: number = 0
  lapCount: number = 0
  lapDuration: number = 0
  lapDistance: number = 0
  lapKmPaceSpeed: number = 0
  lapMiPaceSpeed: number = 0
  avgHrValue: number = 0
  hrZone1Sec: number = 0
  hrZone2Sec: number = 0
  hrZone3Sec: number = 0
  hrZone4Sec: number = 0
  hrZone5Sec: number = 0
  elevationSupport: boolean = false
  lapSupport: boolean = false
  gpsRssi: number = 0
  gpsRssiSupport: boolean = false
  stepSupport: boolean = false
  totalStep: number = 0
  verticalJumpSupport: boolean = false
  repId: number = 0
  repTimestampStart: number = 0
  repTimestampEnd: number = 0
  jumpTimestampStart: number = 0
  jumpTimestampEnd: number = 0
  repDurations: number = 0
  jumpDurations: number = 0
  jumpHeight: number = 0
  peakSpeed: number = 0
  repCount: number = 0
  skipRopeSupport: boolean = false
  totalJumps: number = 0
  jumpsPerMin: number = 0
  racketDataSupport: boolean = false
  maxRacketSpeed: number = 0
  longestRally: number = 0
  forehandsStroke: number = 0
  backhandsStroke: number = 0
  overhandsStroke: number = 0
  underhandsStroke: number = 0
  otherStroke: number = 0
  numRacketTotal: number = 0
  curRacketSpeed: number = 0

  static from(data: ProtocolExerciseSyncRealtimeInfo): SportLiveViewState {
    const state = new SportLiveViewState()
    state.apply(data)
    return state
  }

  apply(data: ProtocolExerciseSyncRealtimeInfo): void {
    this.tranType = data.tranType
    this.sportType = data.sportType
    this.controlType = data.controlType
    this.totalDurations = data.totalDurations
    this.kmPace = data.kmPace
    this.avgKmPace = data.avgKmPace
    this.miPace = data.miPace
    this.avgMiPace = data.avgMiPace
    this.kmSpeed = data.kmSpeed
    this.avgKmSpeed = data.avgKmSpeed
    this.miSpeed = data.miSpeed
    this.avgMiSpeed = data.avgMiSpeed
    this.totalDistance = data.totalDistance
    this.latitude = data.latitude
    this.longitude = data.longitude
    this.elevation = data.elevation
    this.stepStride = data.stepStride
    this.stepFrequency = data.stepFrequency
    this.totalClimbHeight = data.totalClimbHeight
    this.hrValue = data.hrValue
    this.maxHrValue = data.maxHrValue
    this.minHrValue = data.minHrValue
    this.totalCalories = data.totalCalories
    this.lapCount = data.lapCount
    this.lapDuration = data.lapDuration
    this.lapDistance = data.lapDistance
    this.lapKmPaceSpeed = data.lapKmPaceSpeed
    this.lapMiPaceSpeed = data.lapMiPaceSpeed
    this.avgHrValue = data.avgHrValue
    this.hrZone1Sec = data.hrZone1Sec
    this.hrZone2Sec = data.hrZone2Sec
    this.hrZone3Sec = data.hrZone3Sec
    this.hrZone4Sec = data.hrZone4Sec
    this.hrZone5Sec = data.hrZone5Sec
    this.elevationSupport = data.elevationSupport
    this.lapSupport = data.lapSupport
    this.gpsRssi = data.gpsRssi
    this.gpsRssiSupport = data.gpsRssiSupport
    this.stepSupport = data.stepSupport
    this.totalStep = data.totalStep
    this.verticalJumpSupport = data.verticalJumpSupport
    this.repId = data.repId
    this.repTimestampStart = data.repTimestampStart
    this.repTimestampEnd = data.repTimestampEnd
    this.jumpTimestampStart = data.jumpTimestampStart
    this.jumpTimestampEnd = data.jumpTimestampEnd
    this.repDurations = data.repDurations
    this.jumpDurations = data.jumpDurations
    this.jumpHeight = data.jumpHeight
    this.peakSpeed = data.peakSpeed
    this.repCount = data.repCount
    this.skipRopeSupport = data.skipRopeSupport
    this.totalJumps = data.totalJumps
    this.jumpsPerMin = data.jumpsPerMin
    this.racketDataSupport = data.racketDataSupport
    this.maxRacketSpeed = data.maxRacketSpeed
    this.longestRally = data.longestRally
    this.forehandsStroke = data.forehandsStroke
    this.backhandsStroke = data.backhandsStroke
    this.overhandsStroke = data.overhandsStroke
    this.underhandsStroke = data.underhandsStroke
    this.otherStroke = data.otherStroke
    this.numRacketTotal = data.numRacketTotal
    this.curRacketSpeed = data.curRacketSpeed
  }
}

@Component
struct StatusPillView {
  @Prop text: string = ''
  @Prop color: string = ColorUtils.TEXT_PRIMARY

  build() {
    Text(this.text)
      .fontSize(12)
      .fontColor(this.color)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .borderRadius(12)
      .backgroundColor(ColorUtils.WHITE)
  }
}

@Component
struct MetricView {
  @Prop label: string = ''
  @Prop value: string = ''
  @Prop unit: string = ''
  @Prop accent: string = ColorUtils.PRIMARY_BLUE

  build() {
    Column() {
      Text(this.label)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .alignSelf(ItemAlign.Start)
      Row() {
        Text(this.value)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.accent)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.unit)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ left: 4, bottom: 2 })
      }
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 5 })
    }
    .width('100%')
    .padding(12)
    .borderRadius(12)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
struct SmallMetricView {
  @Prop label: string = ''
  @Prop value: string = ''
  @Prop unit: string = ''

  build() {
    Column() {
      Text(this.label)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .alignSelf(ItemAlign.Start)
      Row() {
        Text(this.value)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        Text(this.unit)
          .fontSize(11)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ left: 3, bottom: 1 })
      }
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 4 })
    }
    .width('100%')
    .padding(10)
    .borderRadius(10)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
struct InfoLineView {
  @Prop label: string = ''
  @Prop value: string = ''

  build() {
    Row() {
      Text(this.label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
      Text(this.value)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
  }
}

@Component
export default struct SportControlPage {
  @State private sportTypes: SportType[] = []
  @State private selectedSportType: SportType = SportType.ORUN
  @State private selectedActionType: number = ActionType.ACTION_NULL
  @State private control: ProtocolExerciseControlOperate | null = null
  @State private controlSportType: SportType = SportType.ORUN
  @State private controlType: number = 0
  @State private controlActionType: number = 0
  @State private controlTranType: number = 0
  @State private controlVersion: number = 0
  @State private liveData: ProtocolExerciseSyncRealtimeInfo = new ProtocolExerciseSyncRealtimeInfo()
  @State private live: SportLiveViewState = new SportLiveViewState()
  @State private liveVersion: number = 0
  @State private rawText: string = '等待设备推送实况数据...'
  @State private lastUpdate: string = '--:--:--'
  @State private sending: boolean = false
  /** 持续定位缓存的最新位置 */
  private latestLocation: geoLocationManager.Location | null = null
  private gpsTracking: boolean = false
  private readonly gpsLocationCallback: (location: geoLocationManager.Location) => void =
    (location: geoLocationManager.Location): void => {
      this.latestLocation = location
    }

  private readonly actionTypes: number[] = [
    ActionType.ACTION_NULL,
    ActionType.ACTION_LEFT_HAND,
    ActionType.ACTION_RIGHT_HAND
  ]

  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method === CommandTypes.SDK_EVENT_LIVE_SPORT_DATA_LISTEN) {
      this.applyLiveDataEvent(event)
      return
    }
    if (event.method === CommandTypes.SDK_EVENT_LIVE_SPORT_CONTROL_LISTEN) {
      this.applyControlEvent(event)
      return
    }
    if (event.method === CommandTypes.SDK_EVENT_SPORT_GPS_LISTEN) {
      this.applyGpsEvent(event)
    }
  }

  private eventBytes(event: SdkEvent): Uint8Array {
    if (event.bytes !== undefined && event.bytes.length > 0) {
      return event.bytes
    }
    const value = event.args
    if (value instanceof Uint8Array) {
      return value as Uint8Array
    }
    if (value instanceof ArrayBuffer) {
      return new Uint8Array(value as ArrayBuffer)
    }
    if (Array.isArray(value)) {
      const list = value as number[]
      const bytes = new Uint8Array(list.length)
      for (let i: number = 0; i < list.length; i++) {
        bytes[i] = typeof list[i] === 'number' ? list[i] & 0xff : 0
      }
      return bytes
    }
    if (typeof value === 'string') {
      const text = value as string
      const bytes = new Uint8Array(text.length)
      for (let i: number = 0; i < text.length; i++) {
        bytes[i] = text.charCodeAt(i) & 0xff
      }
      return bytes
    }
    return new Uint8Array(0)
  }

  private applyLiveDataEvent(event: SdkEvent): void {
    const model = event.model as LiveSportDataListenEventModel | null
    let data: ProtocolExerciseSyncRealtimeInfo | null = null
    if (model !== null && model.data !== undefined) {
      data = model.data
    } else {
      const bytes = this.eventBytes(event)
      if (bytes.length > 0) {
        try {
          data = ProtocolExerciseSyncRealtimeInfo.decode(bytes)
        } catch (error) {
          CreekLogger.error('SportControlPage', `decode live data failed: %{public}s`, `${error}`)
        }
      }
    }
    if (data !== null) {
      CreekLogger.info('SportControlPage',
        `live data sport=${data.sportType}, state=${data.controlType}, tran=${data.tranType}`)
      this.liveData = data
      this.restoreControlFromLive(data)
      const next = SportLiveViewState.from(data)
      next.controlType = this.effectiveControlType()
      this.live = next
      this.liveVersion++
      this.rawText = model !== null ? model.toString() : `raw bytes=${this.eventBytes(event).length}`
      this.lastUpdate = this.now()
    }
  }

  private applyControlEvent(event: SdkEvent): void {
    const model = event.model as LiveSportControlListenEventModel | null
    let data: ProtocolExerciseControlOperate | null = null
    if (model !== null && model.data !== undefined) {
      data = model.data
    } else {
      const bytes = this.eventBytes(event)
      if (bytes.length > 0) {
        try {
          data = ProtocolExerciseControlOperate.decode(bytes)
        } catch (error) {
          CreekLogger.error('SportControlPage', `decode control failed: %{public}s`, `${error}`)
        }
      }
    }
    if (data !== null) {
      CreekLogger.info('SportControlPage',
        `live control sport=${data.sportType}, state=${data.controlType}, tran=${data.tranType}`)
      this.applyControl(data)
      this.lastUpdate = this.now()
    }
  }

  private selectSportType(value: SportType): void {
    if (this.sportTypes.indexOf(value) < 0) {
      return
    }
    this.selectedSportType = value
  }

  private restoreControlFromLive(data: ProtocolExerciseSyncRealtimeInfo): void {
    const liveState = data.controlType
    if (liveState === ExerciseControlType.CONTROL_NULL) {
      return
    }
    if (this.controlVersion > 0 && this.controlType === ExerciseControlType.CONTROL_END &&
      liveState === ExerciseControlType.CONTROL_START) {
      return
    }
    this.controlSportType = data.sportType as SportType
    this.controlType = liveState
    this.controlTranType = data.tranType
    this.controlVersion++
  }

  private applyControl(data: ProtocolExerciseControlOperate): void {
    this.control = data
    this.controlSportType = data.sportType as SportType
    this.controlType = data.controlType
    this.controlActionType = data.actionType
    this.controlTranType = data.tranType
    this.controlVersion++
    CreekLogger.info('SportControlPage',
      `control sport=${this.controlSportType}, state=${this.controlType}, action=${this.controlActionType}`)
  }

  private applyGpsEvent(event: SdkEvent): void {
    const model = event.model as SportGpsListenEventModel | null
    if (model !== null && model.data !== undefined) {
      this.handleGpsOperate(model.data.gpsOperate)
      return
    }
    const bytes = this.eventBytes(event)
    if (bytes.length === 0) {
      return
    }
    try {
      const data = ProtocolExerciseGpsInfo.decode(bytes)
      this.handleGpsOperate(data.gpsOperate)
    } catch (error) {
      CreekLogger.error('SportControlPage', `decode gps event failed: %{public}s`, `${error}`)
    }
  }

  /** 按 gpsOperate 分发，对应 Swift sportGpsListenCallback 的三个分支 */
  private handleGpsOperate(gpsOperate: number): void {
    switch (gpsOperate) {
      case GpsOperateType.GPS_INFO_INQUIRE:
        this.replyGpsPermission()
        break
      case GpsOperateType.GPS_INFO_REQUEST:
        this.replyGpsLocation()
        break
      case GpsOperateType.GPS_INFO_END:
        this.stopGpsTracking()
        break
      default:
        break
    }
  }

  /** 检查并申请定位权限 */
  private async ensureLocationPermission(): Promise<boolean> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const atManager = abilityAccessCtrl.createAtManager()
      const permissions: Array<Permissions> = [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ]
      const result = await atManager.requestPermissionsFromUser(context, permissions)
      let granted: boolean = true
      for (const item of result.authResults) {
        if (item !== 0) {
          granted = false
        }
      }
      return granted
    } catch (error) {
      CreekLogger.error('SportControlPage', `request location permission failed: %{public}s`, `${error}`)
      return false
    }
  }

  /** GPS_INFO_INQUIRE：仅回报定位权限状态（0 未开启 / 1 已开启），不带坐标 */
  private async replyGpsPermission(): Promise<void> {
    const granted = await this.ensureLocationPermission()
    CreekLogger.info('SportControlPage', `GPS_INFO_INQUIRE gpsPermission=${granted}`)
    CreekManager.instance.setSportGps(granted)
  }

  /** 开启持续定位，缓存最新位置供 GPS_INFO_REQUEST 使用 */
  private startGpsTracking(): void {
    if (this.gpsTracking) {
      return
    }
    try {
      const request: geoLocationManager.LocationRequest = {
        priority: geoLocationManager.LocationRequestPriority.ACCURACY,
        timeInterval: 1000
      }
      geoLocationManager.on('locationChange', request, this.gpsLocationCallback)
      this.gpsTracking = true
      CreekLogger.info('SportControlPage', 'start continuous location tracking')
    } catch (error) {
      CreekLogger.error('SportControlPage', `start location tracking failed: %{public}s`, `${error}`)
    }
  }

  /** GPS_INFO_END：关闭持续定位 */
  private stopGpsTracking(): void {
    if (this.gpsTracking) {
      try {
        geoLocationManager.off('locationChange', this.gpsLocationCallback)
      } catch (error) {
        CreekLogger.error('SportControlPage', `stop location tracking failed: %{public}s`, `${error}`)
      }
      this.gpsTracking = false
    }
    this.latestLocation = null
    CreekLogger.info('SportControlPage', 'GPS_INFO_END, stop continuous location tracking')
  }

  /**
   * GPS_INFO_REQUEST：开启持续定位并回传最新坐标（固件每秒请求一次）。
   * 经纬度 ×1000000，精度 ×100（米×100），与 Swift/Flutter GPSModel 一致；
   * 定位不可用时回退到 Swift 示例坐标。
   */
  private async replyGpsLocation(): Promise<void> {
    const granted = await this.ensureLocationPermission()
    if (granted) {
      this.startGpsTracking()
    }
    let latitude: number = 0
    let longitude: number = 0
    let accuracy: number = 0
    let gotLocation: boolean = false
    try {
      const location = this.latestLocation ?? await geoLocationManager.getCurrentLocation()
      latitude = Math.round(location.latitude * 1000000)
      longitude = Math.round(location.longitude * 1000000)
      accuracy = Math.round(location.accuracy * 100)
      gotLocation = true
    } catch (error) {
      CreekLogger.error('SportControlPage', `get phone gps failed: %{public}s`, `${error}`)
    }
    if (!gotLocation) {
      latitude = Math.round(22.312653 * 1000000)
      longitude = Math.round(114.027986 * 1000000)
      accuracy = Math.round(8.00 * 100)
      CreekLogger.info('SportControlPage', 'gps fallback to sample coordinate')
    }
    CreekLogger.info('SportControlPage',
      `GPS_INFO_REQUEST: lat=${latitude}, lon=${longitude}, acc=${accuracy}, real=${gotLocation}`)
    CreekManager.instance.setSportGps(true, latitude, longitude, accuracy)
  }

  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
    CreekManager.instance.getSupportSportTypes((types: number[]): void => {
      if (types.length > 0) {
        this.sportTypes = types.map((value: number): SportType => value as SportType)
        const current: SportType = this.controlVersion > 0 ? this.controlSportType : this.selectedSportType
        if (this.sportTypes.indexOf(current) >= 0) {
          this.selectSportType(current)
        } else if (this.sportTypes.indexOf(this.selectedSportType) < 0) {
          this.selectedSportType = this.sportTypes[0]
        }
      }
    }, (code: number, message: string): void => {
      CreekLogger.error('SportControlPage', `getSupportSportTypes failed: ${code}, %{public}s`, message)
    })
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
    this.stopGpsTracking()
  }

  private now(): string {
    const date: Date = new Date()
    return `${this.pad2(date.getHours())}:${this.pad2(date.getMinutes())}:${this.pad2(date.getSeconds())}`
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private formatDuration(value: number): string {
    const seconds: number = Math.max(0, Math.floor(value))
    const hours: number = Math.floor(seconds / 3600)
    const minutes: number = Math.floor((seconds % 3600) / 60)
    const rest: number = seconds % 60
    return hours > 0
      ? `${hours}:${this.pad2(minutes)}:${this.pad2(rest)}`
      : `${this.pad2(minutes)}:${this.pad2(rest)}`
  }

  private formatDistance(meters: number): string {
    return (Math.max(0, meters) / 1000).toFixed(2)
  }

  private formatCoordinate(value: number): string {
    return (value / 1000000).toFixed(6)
  }

  private formatSpeed(value: number): string {
    return (value / 100).toFixed(2)
  }

  private formatPeakSpeed(value: number): string {
    return (value / 10).toFixed(1)
  }

  private gpsText(level: number): string {
    switch (level) {
      case 0: return '无信号'
      case 1: return '弱'
      case 2: return '中'
      case 3: return '强'
      default: return `${level}`
    }
  }

  private sportTypeName(value: SportType): string {
    switch (value) {
      case SportType.ORUN: return 'ORUN 户外跑'
      case SportType.IRUN: return 'IRUN 室内跑'
      case SportType.OWALK: return 'OWALK 户外走'
      case SportType.IWALK: return 'IWALK 室内走'
      case SportType.HIKING: return 'HIKING 徒步'
      case SportType.OCYCLE: return 'OCYCLE 户外骑行'
      case SportType.ICYCLE: return 'ICYCLE 室内骑行'
      case SportType.CRICKET: return 'CRICKET 板球'
      case SportType.FOOTBALL: return 'FOOTBALL 足球'
      case SportType.PSWIM: return 'PSWIM 泳池游泳'
      case SportType.OSWIM: return 'OSWIM 公开水域'
      case SportType.YOGA: return 'YOGA 瑜伽'
      case SportType.PILATES: return 'PILATES 普拉提'
      case SportType.DANCE: return 'DANCE 舞蹈'
      case SportType.ZUMBA: return 'ZUMBA 尊巴'
      case SportType.ROWER: return 'ROWER 划船'
      case SportType.ELLIPTICAL: return 'ELLIPTICAL 椭圆机'
      case SportType.CTRAINING: return 'CTRAINING 力量训练'
      case SportType.TSTRAINING: return 'TSTRAINING 综合训练'
      case SportType.FSTRAINING: return 'FSTRAINING 功能训练'
      case SportType.HIIT: return 'HIIT 高强度间歇'
      case SportType.COOLDOWN: return 'COOLDOWN 放松'
      case SportType.WORKOUT: return 'WORKOUT 锻炼'
      case SportType.FITNESS: return 'FITNESS 健身'
      case SportType.TRAIL_RUNNING: return 'TRAIL_RUNNING 越野跑'
      case SportType.TREADMILL: return 'TREADMILL 跑步机'
      case SportType.AEROBICS: return 'AEROBICS 有氧运动'
      case SportType.SIT_UP: return 'SIT_UP 仰卧起坐'
      case SportType.PLANK: return 'PLANK 平板支撑'
      case SportType.JUMPING_JACK: return 'JUMPING_JACK 开合跳'
      case SportType.CHIN_UP: return 'CHIN_UP 引体向上'
      case SportType.PUSH_UP: return 'PUSH_UP 俯卧撑'
      case SportType.DEEP_SQUAT: return 'DEEP_SQUAT 深蹲'
      case SportType.HIGH_KNEE_LIFT: return 'HIGH_KNEE_LIFT 高抬腿'
      case SportType.DUMBBELL: return 'DUMBBELL 哑铃'
      case SportType.BARBELL: return 'BARBELL 杠铃'
      case SportType.BOXING: return 'BOXING 拳击'
      case SportType.KICKBOXING: return 'KICKBOXING 踢拳'
      case SportType.HORIZONTAL_BAR: return 'HORIZONTAL_BAR 单杠'
      case SportType.PARALLEL_BARS: return 'PARALLEL_BARS 双杠'
      case SportType.WALKING_MACHINE: return 'WALKING_MACHINE 健走机'
      case SportType.SUMMIT_TRAINERS: return 'SUMMIT_TRAINERS 登山机'
      case SportType.BOWLING: return 'BOWLING 保龄球'
      case SportType.TENNIS: return 'TENNIS 网球'
      case SportType.TABLE_TENNIS: return 'TABLE_TENNIS 乒乓球'
      case SportType.GOLF: return 'GOLF 高尔夫'
      case SportType.BASKETBALL: return 'BASKETBALL 篮球'
      case SportType.BADMINTON: return 'BADMINTON 羽毛球'
      case SportType.HOCKEY: return 'HOCKEY 曲棍球'
      case SportType.AMERICAN_FOOTBALL: return 'AMERICAN_FOOTBALL 美式橄榄球'
      case SportType.HANDBALL: return 'HANDBALL 手球'
      case SportType.SQUASH: return 'SQUASH 壁球'
      case SportType.BASEBALL: return 'BASEBALL 棒球'
      case SportType.SOFTBALL: return 'SOFTBALL 垒球'
      case SportType.SHUTTLECOCK: return 'SHUTTLECOCK 毽球'
      case SportType.SEPAKTAKRAW: return 'SEPAKTAKRAW 藤球'
      case SportType.STREET_DANCE: return 'STREET_DANCE 街舞'
      case SportType.MOUNTAIN_CLINBING: return 'MOUNTAIN_CLINBING 登山'
      case SportType.ROPE_SKIPPING: return 'ROPE_SKIPPING 跳绳'
      case SportType.CLIMB_STAIRS: return 'CLIMB_STAIRS 爬楼梯'
      case SportType.BALLET: return 'BALLET 芭蕾'
      case SportType.SOCIAL_DANCE: return 'SOCIAL_DANCE 交谊舞'
      case SportType.DARTS: return 'DARTS 飞镖'
      case SportType.HORSEBACK_RIDING: return 'HORSEBACK_RIDING 马术'
      case SportType.ROLLER_SKATING: return 'ROLLER_SKATING 轮滑'
      case SportType.TAI_CHI: return 'TAI_CHI 太极'
      case SportType.FRISBEE: return 'FRISBEE 飞盘'
      case SportType.HULA_HOOP: return 'HULA_HOOP 呼啦圈'
      case SportType.SLEIGH: return 'SLEIGH 雪橇'
      case SportType.SKATING: return 'SKATING 滑冰'
      case SportType.BOBSLEIGH_AND_TOBOGGANING: return 'BOBSLEIGH_AND_TOBOGGANING 雪车'
      case SportType.CURLING: return 'CURLING 冰壶'
      case SportType.ICE_HOCKEY: return 'ICE_HOCKEY 冰球'
      case SportType.SURFING: return 'SURFING 冲浪'
      case SportType.SAILBOAT: return 'SAILBOAT 帆船'
      case SportType.SAILBOARD: return 'SAILBOARD 帆板'
      case SportType.FOLDBOATING: return 'FOLDBOATING 皮划艇'
      case SportType.CANOEING: return 'CANOEING 独木舟'
      case SportType.BOAT_RACE: return 'BOAT_RACE 赛艇'
      case SportType.MOTORBOAT: return 'MOTORBOAT 摩托艇'
      case SportType.WATER_POLO: return 'WATER_POLO 水球'
      case SportType.SLIDING_PLATE: return 'SLIDING_PLATE 滑板'
      case SportType.ROCK_CLIMBING: return 'ROCK_CLIMBING 攀岩'
      case SportType.BUNGEE_JUMPING: return 'BUNGEE_JUMPING 蹦极'
      case SportType.PARKOUR: return 'PARKOUR 跑酷'
      case SportType.OTHER: return 'OTHER 其他'
      case SportType.SPINNING: return 'SPINNING 动感单车'
      case SportType.MARTIAL_ARTS: return 'MARTIAL_ARTS 武术'
      case SportType.TAEKWONDO: return 'TAEKWONDO 跆拳道'
      case SportType.KARATE: return 'KARATE 空手道'
      case SportType.GYMNASTICS: return 'GYMNASTICS 体操'
      case SportType.PADEL: return 'PADEL 板式网球'
      case SportType.PICKLEBALL: return 'PICKLEBALL 匹克球'
      case SportType.SNOWBOARDING: return 'SNOWBOARDING 单板滑雪'
      case SportType.ALPINE_SKIING: return 'ALPINE_SKIING 高山滑雪'
      case SportType.PADDLING: return 'PADDLING 划水'
      case SportType.BMX: return 'BMX 小轮车'
      case SportType.FENCING: return 'FENCING 击剑'
      case SportType.BILLIARDS: return 'BILLIARDS 台球'
      case SportType.BEACH_SOCCER: return 'BEACH_SOCCER 沙滩足球'
      case SportType.BEACH_VOLLEYBALL: return 'BEACH_VOLLEYBALL 沙滩排球'
      case SportType.DODGEBALL: return 'DODGEBALL 躲避球'
      case SportType.JAZZ: return 'JAZZ 爵士舞'
      case SportType.LATIN: return 'LATIN 拉丁舞'
      case SportType.SQUARE_DANCE: return 'SQUARE_DANCE 广场舞'
      case SportType.VOLLEYBALL: return 'VOLLEYBALL 排球'
      case SportType.KITE_FLYING: return 'KITE_FLYING 放风筝'
      case SportType.FISHING: return 'FISHING 钓鱼'
      case SportType.ARCHERY: return 'ARCHERY 射箭'
      case SportType.SHOOTING: return 'SHOOTING 射击'
      case SportType.WHITE_WATER_RAFTING: return 'WHITE_WATER_RAFTING 激流漂流'
      case SportType.DOWNHILL_SKIING: return 'DOWNHILL_SKIING 高山滑雪'
      case SportType.CROSS_COUNTRY_SKIING: return 'CROSS_COUNTRY_SKIING 越野滑雪'
      case SportType.BIATHON: return 'BIATHON 冬季两项'
      case SportType.DRAGON_BOAT_RACING: return 'DRAGON_BOAT_RACING 赛龙舟'
      case SportType.RACING: return 'RACING 竞速'
      case SportType.AUSTRALIAN_RULES_FOOTBALL: return 'AUSTRALIAN_RULES_FOOTBALL 澳式橄榄球'
      case SportType.BOULDERING: return 'BOULDERING 抱石'
      case SportType.TRACK_RUNNING: return 'TRACK_RUNNING 田径跑'
      case SportType.STANDUP_PADDLEBOARDING: return 'STANDUP_PADDLEBOARDING 桨板'
      case SportType.RACQUETBALL: return 'RACQUETBALL 壁球'
      case SportType.DISC_OLF: return 'DISC_OLF 飞盘高尔夫'
      case SportType.SKIING: return 'SKIING 滑雪'
      case SportType.INLINE_SKATING: return 'INLINE_SKATING 轮滑'
      case SportType.OUTDOOR_FITNESS: return 'OUTDOOR_FITNESS 户外健身'
      case SportType.SNOW_SKATEBOARDING: return 'SNOW_SKATEBOARDING 雪地滑板'
      case SportType.CANOE: return 'CANOE 独木舟'
      case SportType.MIXED_AEROBICS: return 'MIXED_AEROBICS 混合有氧'
      case SportType.WEIGHTLIFTING: return 'WEIGHTLIFTING 举重'
      case SportType.ULTIMATE_FRISBEE: return 'ULTIMATE_FRISBEE 极限飞盘'
      case SportType.CROSS_TRAINING: return 'CROSS_TRAINING 交叉训练'
      case SportType.INTERVAL_TRAINING: return 'INTERVAL_TRAINING 间歇训练'
      case SportType.EQUESTRIAN_SPORTS: return 'EQUESTRIAN_SPORTS 马术运动'
      case SportType.KAYAKING: return 'KAYAKING 皮划艇'
      case SportType.WRESTLING: return 'WRESTLING 摔跤'
      case SportType.INDOOR_CLIMBING: return 'INDOOR_CLIMBING 室内攀岩'
      case SportType.ATHLETICS: return 'ATHLETICS 田径'
      case SportType.STEP_AEROBICS: return 'STEP_AEROBICS 踏板操'
      case SportType.PHYSICAL_CONDITIONING: return 'PHYSICAL_CONDITIONING 体能训练'
      case SportType.RECREATIONAL_SPORTS: return 'RECREATIONAL_SPORTS 休闲运动'
      case SportType.CIRCUIT_TRAINING: return 'CIRCUIT_TRAINING 循环训练'
      case SportType.SNOW_SPORTS: return 'SNOW_SPORTS 雪上运动'
      case SportType.AEROBIC_EXERCISE: return 'AEROBIC_EXERCISE 有氧锻炼'
      case SportType.RUGBY: return 'RUGBY 橄榄球'
      case SportType.REHEALTHY_TRAINING: return 'REHEALTHY_TRAINING 康复训练'
      case SportType.MULTISPORT: return 'MULTISPORT 多项运动'
      case SportType.WALKING_BRISK: return 'WALKING_BRISK 快走'
      case SportType.JOGGING: return 'JOGGING 慢跑'
      case SportType.TRAMPOLINING: return 'TRAMPOLINING 蹦床'
      case SportType.HIGH_JUMP: return 'HIGH_JUMP 跳高'
      case SportType.TRIATHLON: return 'TRIATHLON 铁人三项'
      case SportType.MARATHON: return 'MARATHON 马拉松'
      case SportType.RACE_WALKING: return 'RACE_WALKING 竞走'
      case SportType.TUG_OF_WAR: return 'TUG_OF_WAR 拔河'
      case SportType.KENDO: return 'KENDO 剑道'
      case SportType.CARDIO_BOXING: return 'CARDIO_BOXING 有氧拳击'
      case SportType.MUAY_THAI: return 'MUAY_THAI 泰拳'
      case SportType.KETTLEBELL: return 'KETTLEBELL 壶铃'
      case SportType.SKATEBOARDING: return 'SKATEBOARDING 滑板'
      case SportType.STEEPLECHASE: return 'STEEPLECHASE 障碍赛'
      case SportType.KITESURFING: return 'KITESURFING 风筝冲浪'
      case SportType.WINDSURFING: return 'WINDSURFING 帆板冲浪'
      case SportType.HANDCYCLING: return 'HANDCYCLING 手摇车'
      case SportType.GROUP_CALISTHENICS: return 'GROUP_CALISTHENICS 团体操'
      case SportType.PARACHUTING: return 'PARACHUTING 跳伞'
      case SportType.HORSE_RACE: return 'HORSE_RACE 赛马'
      default: return SportType[value] ?? `${value}`
    }
  }

  private actionTypeName(value: number): string {
    switch (value) {
      case ActionType.ACTION_NULL: return '默认/未指定'
      case ActionType.ACTION_LEFT_HAND: return '左手'
      case ActionType.ACTION_RIGHT_HAND: return '右手'
      default: return `${value}`
    }
  }

  private controlTypeName(value: number): string {
    switch (value) {
      case ExerciseControlType.CONTROL_NULL: return '未开始'
      case ExerciseControlType.CONTROL_START: return '运动中'
      case ExerciseControlType.CONTROL_PAUSE: return '已暂停'
      case ExerciseControlType.CONTROL_RESUME: return '已继续'
      case ExerciseControlType.CONTROL_END: return '已结束'
      default: return `${value}`
    }
  }

  private effectiveControlType(): number {
    if (this.controlVersion === 0) {
      return this.live.controlType
    }
    return this.controlType
  }

  private canStart(): boolean {
    if (this.sending) {
      return false
    }
    const state = this.effectiveControlType()
    return state === ExerciseControlType.CONTROL_NULL ||
      state === ExerciseControlType.CONTROL_END
  }

  private canPause(): boolean {
    if (this.sending) {
      return false
    }
    const state = this.effectiveControlType()
    return state === ExerciseControlType.CONTROL_START ||
      state === ExerciseControlType.CONTROL_RESUME
  }

  private canResume(): boolean {
    return !this.sending && this.effectiveControlType() === ExerciseControlType.CONTROL_PAUSE
  }

  private canEnd(): boolean {
    if (this.sending) {
      return false
    }
    const state = this.effectiveControlType()
    return state === ExerciseControlType.CONTROL_START ||
      state === ExerciseControlType.CONTROL_PAUSE ||
      state === ExerciseControlType.CONTROL_RESUME
  }

  private tranTypeName(value: number): string {
    return value === TranDirectionType.APP_TRAN ? 'APP 发起' : '设备发起'
  }

  private sportTypeOptions(): SelectOption[] {
    return this.sportTypes.map((value: SportType): SelectOption => {
      return { value: this.sportTypeName(value) }
    })
  }

  private actionTypeOptions(): SelectOption[] {
    return this.actionTypes.map((value: number): SelectOption => {
      return { value: this.actionTypeName(value) }
    })
  }

  private selectedSportIndex(): number {
    const index: number = this.sportTypes.indexOf(this.selectedSportType)
    return index >= 0 ? index : 0
  }

  private selectedSportLabel(): string {
    if (this.sportTypes.length === 0) {
      return '暂无支持运动类型'
    }
    return this.sportTypeName(this.selectedSportType)
  }

  private selectedActionIndex(): number {
    const index: number = this.actionTypes.indexOf(this.selectedActionType)
    return index >= 0 ? index : 0
  }

  private sendControl(type: ExerciseControlType): void {
    if (this.sending) {
      return
    }
    this.sending = true
    const operate = new ProtocolExerciseControlOperate()
    operate.tranType = TranDirectionType.APP_TRAN
    if (type === ExerciseControlType.CONTROL_START) {
      operate.sportType = this.selectedSportType
    } else {
      operate.sportType = this.controlVersion > 0 ? this.controlSportType : this.selectedSportType
    }
    operate.controlType = type
    operate.actionType = this.selectedActionType
    const encodedBytes: Uint8Array = new Uint8Array(operate.encodeBuffer())
    CreekLogger.info('SportControlPage',
      `send control selected=${this.selectedSportType}, operateSport=${operate.sportType}, control=${type}, bytes=%{public}s`,
      Array.from(encodedBytes).map((value: number): string => value.toString(16).padStart(2, '0')).join(' '))
    this.applyControl(operate)
    CreekManager.instance.setSportControl(operate, (): void => {
      this.sending = false
      ToastUtil.success('运动控制已下发')
    }, (code: number, message: string): void => {
      this.sending = false
      CreekLogger.error('SportControlPage', `setSportControl failed: ${code}, %{public}s`, message)
      ToastUtil.failure('运动控制失败')
    })
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Column() {
          Row() {
            Text('运动实况')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.WHITE)
            Blank()
            Text(this.lastUpdate)
              .fontSize(12)
              .fontColor('#DCE8FF')
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text('设备实时推送的运动数据与控制状态')
            .fontSize(13)
            .fontColor('#DCE8FF')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 6 })

          Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
            StatusPillView({ text: this.controlTypeName(this.effectiveControlType()), color: ColorUtils.PRIMARY_BLUE })
            StatusPillView({ text: this.sportTypeName(this.controlVersion === 0 ? this.selectedSportType : this.controlSportType), color: ColorUtils.TEXT_PRIMARY })
            StatusPillView({ text: this.actionTypeName(this.controlVersion === 0 ? this.selectedActionType : this.controlActionType), color: ColorUtils.TEXT_SECONDARY })
          }
          .width('100%')
          .margin({ top: 12 })
        }
        .width('100%')
        .padding(18)
        .borderRadius(16)
        .linearGradient({
          angle: 135,
          colors: [['#2F6FED', 0], ['#3B4A9B', 1]]
        })

        Column() {
          Text('运动控制')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })

          Row({ space: 10 }) {
            Column() {
              Text('运动类型')
                .fontSize(12)
                .fontColor(ColorUtils.TEXT_SECONDARY)
                .alignSelf(ItemAlign.Start)
              Select(this.sportTypeOptions())
                .selected(this.selectedSportIndex())
                .value(this.selectedSportLabel())
                .width('100%')
                .height(40)
                .onSelect((index: number): void => {
                  this.selectedSportType = this.sportTypes[index]
                })
            }
            .layoutWeight(1)

            Column() {
              Text('动作类型')
                .fontSize(12)
                .fontColor(ColorUtils.TEXT_SECONDARY)
                .alignSelf(ItemAlign.Start)
              Select(this.actionTypeOptions())
                .selected(this.selectedActionIndex())
                .value(this.actionTypeName(this.selectedActionType))
                .width('100%')
                .height(40)
                .onSelect((index: number): void => {
                  this.selectedActionType = this.actionTypes[index]
                })
            }
            .layoutWeight(1)
          }
          .width('100%')

          Row({ space: 8 }) {
            Button('开始')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .enabled(this.canStart())
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .onClick((): void => this.sendControl(ExerciseControlType.CONTROL_START))
            Button('暂停')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .enabled(this.canPause())
              .backgroundColor('#F5A524')
              .onClick((): void => this.sendControl(ExerciseControlType.CONTROL_PAUSE))
            Button('继续')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .enabled(this.canResume())
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .onClick((): void => this.sendControl(ExerciseControlType.CONTROL_RESUME))
            Button('结束')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .enabled(this.canEnd())
              .backgroundColor(ColorUtils.DANGER_RED)
              .onClick((): void => this.sendControl(ExerciseControlType.CONTROL_END))
          }
          .width('100%')
          .margin({ top: 14 })
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('当前控制状态')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })
          InfoLineView({ label: '运动类型', value: this.sportTypeName(this.controlVersion === 0 ? this.selectedSportType : this.controlSportType) })
          InfoLineView({ label: '控制状态', value: this.controlTypeName(this.effectiveControlType()) })
          InfoLineView({ label: '当前动作类型', value: this.actionTypeName(this.controlVersion === 0 ? this.selectedActionType : this.controlActionType) })
          InfoLineView({ label: '下发动作类型', value: this.actionTypeName(this.selectedActionType) })
          InfoLineView({ label: '传输方向', value: this.tranTypeName(this.controlTranType) })
          }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('核心指标')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          Grid() {
            GridItem() { MetricView({ label: '运动时长', value: this.formatDuration(this.live.totalDurations), unit: '', accent: ColorUtils.PRIMARY_BLUE }) }
            GridItem() { MetricView({ label: '距离', value: this.formatDistance(this.live.totalDistance), unit: 'km', accent: ColorUtils.PRIMARY_BLUE }) }
            GridItem() { MetricView({ label: '卡路里', value: `${this.live.totalCalories}`, unit: 'kcal', accent: '#F5A524' }) }
            GridItem() { MetricView({ label: '当前心率', value: `${this.live.hrValue}`, unit: 'bpm', accent: ColorUtils.DANGER_RED }) }
            GridItem() { MetricView({ label: '平均心率', value: `${this.live.avgHrValue}`, unit: 'bpm', accent: ColorUtils.DANGER_RED }) }
            GridItem() { MetricView({ label: '心率区间', value: `${this.live.minHrValue} ~ ${this.live.maxHrValue}`, unit: 'bpm', accent: ColorUtils.DANGER_RED }) }
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('配速与速度')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          Grid() {
            GridItem() { SmallMetricView({ label: '公里配速', value: `${this.live.kmPace}`, unit: 's/km' }) }
            GridItem() { SmallMetricView({ label: '平均公里配速', value: `${this.live.avgKmPace}`, unit: 's/km' }) }
            GridItem() { SmallMetricView({ label: '英里配速', value: `${this.live.miPace}`, unit: 's/mi' }) }
            GridItem() { SmallMetricView({ label: '平均英里配速', value: `${this.live.avgMiPace}`, unit: 's/mi' }) }
            GridItem() { SmallMetricView({ label: '公里速度', value: this.formatSpeed(this.live.kmSpeed), unit: 'km/h' }) }
            GridItem() { SmallMetricView({ label: '平均公里速度', value: this.formatSpeed(this.live.avgKmSpeed), unit: 'km/h' }) }
            GridItem() { SmallMetricView({ label: '英里速度', value: this.formatSpeed(this.live.miSpeed), unit: 'mi/h' }) }
            GridItem() { SmallMetricView({ label: '平均英里速度', value: this.formatSpeed(this.live.avgMiSpeed), unit: 'mi/h' }) }
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('定位与步数')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          Grid() {
            GridItem() { SmallMetricView({ label: 'GPS 信号', value: this.gpsText(this.live.gpsRssi), unit: this.live.gpsRssiSupport ? '' : '不支持' }) }
            GridItem() { SmallMetricView({ label: '海拔', value: `${this.live.elevation}`, unit: 'm' }) }
            GridItem() { SmallMetricView({ label: '累计爬升', value: `${this.live.totalClimbHeight}`, unit: 'm' }) }
            GridItem() { SmallMetricView({ label: '步数', value: `${this.live.totalStep}`, unit: this.live.stepSupport ? '步' : '不支持' }) }
            GridItem() { SmallMetricView({ label: '步幅', value: `${this.live.stepStride}`, unit: 'cm' }) }
            GridItem() { SmallMetricView({ label: '步频', value: `${this.live.stepFrequency}`, unit: '步/min' }) }
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
          InfoLineView({ label: '纬度', value: this.formatCoordinate(this.live.latitude) })
          InfoLineView({ label: '经度', value: this.formatCoordinate(this.live.longitude) })
          InfoLineView({ label: '海拔数据有效', value: this.live.elevationSupport ? '是' : '否' })
          InfoLineView({ label: '步数数据有效', value: this.live.stepSupport ? '是' : '否' })
          }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('Lap 分段')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          Grid() {
            GridItem() { SmallMetricView({ label: 'Lap 次数', value: `${this.live.lapCount}`, unit: this.live.lapSupport ? '' : '不支持' }) }
            GridItem() { SmallMetricView({ label: 'Lap 时长', value: `${this.live.lapDuration}`, unit: 's' }) }
            GridItem() { SmallMetricView({ label: 'Lap 距离', value: `${this.live.lapDistance}`, unit: 'm' }) }
            GridItem() { SmallMetricView({ label: '公里配速/速度', value: `${this.live.lapKmPaceSpeed}`, unit: '' }) }
            GridItem() { SmallMetricView({ label: '英里配速/速度', value: `${this.live.lapMiPaceSpeed}`, unit: '' }) }
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        Column() {
          Text('心率区间累计')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })
          Grid() {
            GridItem() { SmallMetricView({ label: '区间 1', value: `${this.live.hrZone1Sec}`, unit: 's' }) }
            GridItem() { SmallMetricView({ label: '区间 2', value: `${this.live.hrZone2Sec}`, unit: 's' }) }
            GridItem() { SmallMetricView({ label: '区间 3', value: `${this.live.hrZone3Sec}`, unit: 's' }) }
            GridItem() { SmallMetricView({ label: '区间 4', value: `${this.live.hrZone4Sec}`, unit: 's' }) }
            GridItem() { SmallMetricView({ label: '区间 5', value: `${this.live.hrZone5Sec}`, unit: 's' }) }
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)

        if (this.live.verticalJumpSupport) {
          Column() {
            Text('纵跳 / 力量训练')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            InfoLineView({ label: '分组编号', value: `${this.live.repId}` })
          InfoLineView({ label: '次数', value: `${this.live.repCount}` })
          InfoLineView({ label: '跳跃高度', value: `${this.live.jumpHeight}` })
          InfoLineView({ label: '峰值速度', value: `${this.formatPeakSpeed(this.live.peakSpeed)} m/s` })
          InfoLineView({ label: 'Rep 开始时间戳', value: `${this.live.repTimestampStart}` })
          InfoLineView({ label: 'Rep 结束时间戳', value: `${this.live.repTimestampEnd}` })
          InfoLineView({ label: '腾空开始时间戳', value: `${this.live.jumpTimestampStart}` })
          InfoLineView({ label: '腾空结束时间戳', value: `${this.live.jumpTimestampEnd}` })
          InfoLineView({ label: 'Rep 单次时长', value: `${this.live.repDurations} ms` })
          InfoLineView({ label: '腾空时长', value: `${this.live.jumpDurations} ms` })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }

        if (this.live.skipRopeSupport) {
          Column() {
            Text('跳绳')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            InfoLineView({ label: '总次数', value: `${this.live.totalJumps}` })
          InfoLineView({ label: '速度', value: `${this.live.jumpsPerMin} 次/min` })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }

        if (this.live.racketDataSupport) {
          Column() {
            Text('挥拍数据')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            InfoLineView({ label: '当前挥拍速度', value: `${this.live.curRacketSpeed} km/h` })
          InfoLineView({ label: '最大挥拍速度', value: `${this.live.maxRacketSpeed} km/h` })
          InfoLineView({ label: '最长连拍', value: `${this.live.longestRally} 次` })
          InfoLineView({ label: '正/反/上/下/其他', value: `${this.live.forehandsStroke}/${this.live.backhandsStroke}/${this.live.overhandsStroke}/${this.live.underhandsStroke}/${this.live.otherStroke}` })
          InfoLineView({ label: '挥拍总数', value: `${this.live.numRacketTotal} 次` })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }

        Column() {
          Text('原始数据')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 10 })
          Scroll() {
            Text(this.rawText)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .lineHeight(18)
              .width('100%')
          }
          .height(220)
          .width('100%')
          .padding(12)
          .borderRadius(10)
          .backgroundColor(ColorUtils.SURFACE_MUTED)
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(ColorUtils.WHITE)
      }
      .width('100%')
      .padding(12)
      .padding({ bottom: 24 })
      .id(`sport-control-${this.liveVersion}-${this.controlVersion}`)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_ALT)
    .scrollBar(BarState.Auto)
  }
}
