import { ColorUtils } from '../utils/ColorUtils';
import { ToastUtil } from '../utils/ToastUtil';
import {
  CreekLogger,
  CreekManager,
  DeviceStatusType,
  formatGetResponse,
  GetFailureCallback,
  GetSuccessCallback,
  HealthMeasureType,
  HealthMonitorMode,
  HealthType,
  OperateType,
  ProtocolDeviceInfo,
  ProtocolHealthMonitorOperate,
  ProtocolIrCalibrationButtonOperate,
  ProtocolRingClickMeasureOperate,
  RingHealthType,
  ScanDevice,
  SwitchType,
  TranDirectionType
} from 'mylibrary';

export interface GetDetailParam {
  title: string
  commandType: string
}

@Component
export default struct GetDetailPage {
  @Prop title: string = ''
  @Prop commandType: string = ''
  @State reply: string = ''
  @State sending: boolean = false

  /** 数字补零 */
  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  /** 当天日期字符串 */
  private today(): string {
    const date: Date = new Date()
    return `${date.getFullYear()}-${this.pad2(date.getMonth() + 1)}-${this.pad2(date.getDate())}`
  }

  /** 规范化点测健康类型，对齐 Flutter firstWhere(orElse: RING_HEART_RATE) */
  private normalizeRingHealthType(healthType: RingHealthType): RingHealthType {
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

  /** 按类型调用 CreekManager 中真正的 getXXX 方法 */
  private executeGetCommand(success: GetSuccessCallback, failure: GetFailureCallback): void {
    const startTime: string = `${this.today()}T00:00:00`
    const endTime: string = `${this.today()}T23:59:59`
    switch (this.commandType) {
      case 'deviceStatus':
        CreekManager.instance.getDeviceStatus(DeviceStatusType.sport_status, success, failure)
        return
      case 'deviceInfo':
        CreekManager.instance.getDeviceInfo(success, failure)
        return
      case 'firmware':
        CreekManager.instance.getFirmware(success, failure)
        return
      case 'userInfo':
        CreekManager.instance.getUserInfo(success, failure)
        return
      case 'time':
        CreekManager.instance.getTime(success, failure)
        return
      case 'language':
        CreekManager.instance.getLanguage(success, failure)
        return
      case 'table':
        CreekManager.instance.getTable(success, failure)
        return
      case 'watchDial':
        CreekManager.instance.getWatchDial(success, failure)
        return
      case 'alarms':
        CreekManager.instance.getAlarm(success, failure)
        return
      case 'disturb':
        CreekManager.instance.getDisturb(success, failure)
        return
      case 'newDisturb':
        CreekManager.instance.getNewDisturb(success, failure)
        return
      case 'contacts':
        CreekManager.instance.getContacts(success, failure)
        return
      case 'contactsSos':
        CreekManager.instance.getSOSContacts(success, failure)
        return
      case 'call':
        CreekManager.instance.getCall(success, failure)
        return
      case 'getHealthyMonitor': {
        const operate = new ProtocolHealthMonitorOperate()
        operate.healthType = HealthType.HEART_RATE
        CreekManager.instance.getHealthyMonitor(operate, success, failure)
        return
      }
      case 'sleepMonitor':
        CreekManager.instance.getSleepMonitor(success, failure)
        return
      case 'worldClock':
        CreekManager.instance.getWorldTime(success, failure)
        return
      case 'stand':
        CreekManager.instance.getStanding(success, failure)
        return
      case 'focus':
        CreekManager.instance.getFocus(success, failure)
        return
      case 'calendar':
        CreekManager.instance.getCalendar(success, failure)
        return
      case 'healthSnapshot':
        CreekManager.instance.getHealthSnapshot(1, 20, success, failure)
        return
      case 'activityData':
        CreekManager.instance.getActivityData(startTime, endTime, success, failure)
        return
      case 'sleepData':
        CreekManager.instance.getSleepData(startTime, endTime, success, failure)
        return
      case 'heartRateData':
        CreekManager.instance.getHeartRateData(startTime, endTime, success, failure)
        return
      case 'stressData':
        CreekManager.instance.getStressData(startTime, endTime, success, failure)
        return
      case 'spoData':
        CreekManager.instance.getSpoData(startTime, endTime, success, failure)
        return
      case 'hrvData':
        CreekManager.instance.getHrvData(startTime, endTime, success, failure)
        return
      case 'noiseData':
        CreekManager.instance.getNoiseData(startTime, endTime, success, failure)
        return
      case 'respiratoryData':
        CreekManager.instance.getRespiratoryData(startTime, endTime, success, failure)
        return
      case 'temperatureData':
        CreekManager.instance.getTemperatureData(startTime, endTime, success, failure)
        return
      case 'afData':
        CreekManager.instance.getAfData(startTime, endTime, success, failure)
        return
      case 'afPpgData':
        CreekManager.instance.getAfPpgData(startTime, endTime, success, failure)
        return
      case 'sportData':
        CreekManager.instance.getSportData(1000, success, failure)
        return
      case 'sportTimeData':
        CreekManager.instance.getSportTimeData(startTime, endTime, 1000, success, failure)
        return
      case 'sportDetails':
        CreekManager.instance.getSportDetails(0, success, failure)
        return
      case 'musicList':
        CreekManager.instance.getMusicList(1, 20, success, failure)
        return
      case 'bloodPressure':
        CreekManager.instance.getBloodPressure(1, 20, success, failure)
        return
      case 'otaUpgradeState':
        CreekManager.instance.getOTAUpgradeState('', [], success, failure)
        return
      case 'previewImage':
        CreekManager.instance.getPreviewImage('default', success, failure)
        return
      case 'snFirmware':
        CreekManager.instance.getSNFirmware(new ProtocolDeviceInfo(), success, failure)
        return
      case 'gpxEncodeUint8List':
        CreekManager.instance.getGPXEncodeUint8List(new Uint8Array(), 0, 0, 0, success, failure)
        return
      case 'clickHealthMeasure': {
        const healthType = this.normalizeRingHealthType(RingHealthType.RING_HEART_RATE)
        CreekManager.instance.getClickHealthMeasure(healthType, success, failure)
        return
      }
      case 'setClickHealthMeasure': {
        const operate = new ProtocolRingClickMeasureOperate()
        operate.tranType = TranDirectionType.APP_TRAN
        operate.healthType = this.normalizeRingHealthType(RingHealthType.RING_HEART_RATE)
        operate.measureType = HealthMeasureType.HEALTH_MEASURE_START
        CreekManager.instance.setClickHealthMeasure(operate, success, failure)
        return
      }
      case 'irCalibrationButton': {
        const operate = new ProtocolIrCalibrationButtonOperate()
        operate.operate = OperateType.INQUIRE
        operate.irCalibrationSwitch = SwitchType.SWITCH_ON
        CreekManager.instance.getIrCalibrationButton(operate, success, failure)
        return
      }
      case 'supportSports':
        CreekManager.instance.getSportType(success, failure)
        return
      case 'courses':
        CreekManager.instance.getCourse(success, failure)
        return
      case 'route':
        CreekManager.instance.getGeo(success, failure)
        return
      case 'screen':
        CreekManager.instance.getScreen(success, failure)
        return
      case 'waterAssistant':
        CreekManager.instance.getAssistantWater(success, failure)
        return
      case 'appList':
        CreekManager.instance.getAppList(success, failure)
        return
      case 'messageOnOff':
        CreekManager.instance.getMessageOnOff(success, failure)
        return
      case 'hotKey':
        CreekManager.instance.getHotKey(success, failure)
        return
      case 'card':
        CreekManager.instance.getCard(success, failure)
        return
      case 'morning':
        CreekManager.instance.getMorning(success, failure)
        return
      case 'bindDevice':
        CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
          success(devices)
        }, failure)
        return
      case 'hrBroadcastSwitch':
        CreekManager.instance.getHrBroadcastSwitch(success, failure)
        return
      case 'getSupportTypeHydrateAssistant':
        CreekManager.instance.getHydrateAssistantSupportType(success, failure)
        return
      case 'medicineRemind':
        CreekManager.instance.getMedicineRemind(success, failure)
        return
      case 'menstrual':
        CreekManager.instance.getMenstrual(success, failure)
        return
      case 'sportAdjust':
        CreekManager.instance.getSportAdjust(success, failure)
        return
      case 'sportIdentification':
        CreekManager.instance.getSportIdentification(success, failure)
        return
      case 'sportSort':
        CreekManager.instance.getSportSort(success, failure)
        return
      case 'sportSub':
        CreekManager.instance.getSportSub(success, failure)
        return
      case 'getDirectionWatch':
        CreekManager.instance.getWatchDirection(success, failure)
        return
      case 'getSensorWatch':
        CreekManager.instance.getWatchSensor(success, failure)
        return
      case 'sportRecord':
        CreekManager.instance.getSportRecord(1000, success, failure)
        return
      case 'hrvUploadStatus':
        CreekManager.instance.getHrvUploadStatus(success, failure)
        return
      case 'sleepUploadDays':
        CreekManager.instance.getSleepUploadDays(success, failure)
        return
      case 'rawQueryDB':
        CreekManager.instance.rawQueryDB(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
          success, failure)
        return
      default:
        CreekLogger.error('GetDetailPage', `unsupported get type: %{public}s`, this.commandType)
        failure(-1, `不支持的查询类型: ${this.commandType}`)
    }
  }

  /** 发送查询指令 */
  private sendCommand(): void {
    this.reply = ''
    this.sending = true
    this.executeGetCommand((data: Object): void => {
      this.sending = false
      const text: string = formatGetResponse(data)
      this.reply = text.length > 0 ? text : '(空回复)'
    }, (code: number, message: string): void => {
      this.sending = false
      this.reply = `查询失败(${code}): ${message}`
      ToastUtil.show('查询失败')
    })
    setTimeout((): void => {
      if (this.sending) {
        this.sending = false
        this.reply = '未收到回复，请确认 Flutter 通道已就绪且该指令已桥接'
      }
    }, 5000)
  }

  /** 页面布局 */
  build() {
    Column() {
      Button(this.sending ? '发送中...' : '发送命令')
        .width(120)
        .height(42)
        .fontSize(16)
        .backgroundColor(ColorUtils.ACCENT_INDIGO_ALT)
        .onClick((): void => {
          this.sendCommand()
        })

      Row() {
        Text('回复:')
          .fontSize(16)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .width(52)
          .margin({ top: 10 })

        Scroll() {
          Column() {
            Text(this.reply.length > 0 ? this.reply : '等待回复...')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .fontFamily('monospace')
              .textAlign(TextAlign.Start)
              .align(Alignment.TopStart)
              .width('100%')
          }
          .width('100%')
          .constraintSize({ minHeight: '100%' })
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
        }
        .height(300)
        .layoutWeight(1)
        .backgroundColor(ColorUtils.SURFACE_SUNKEN)
        .borderRadius(12)
        .padding(12)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
      .margin({ top: 24 })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8 })
    .backgroundColor(ColorUtils.WHITE)
  }
}
