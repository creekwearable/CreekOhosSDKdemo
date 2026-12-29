import { ColorUtils } from '../utils/ColorUtils';
import { ToastUtil } from '../utils/ToastUtil';
import {
  CreekLogger,
  CreekManager,
  DeviceStatusType,
  formatGetResponse,
  CommandTypes,
  GetFailureCallback,
  GetSuccessCallback,
  HealthMeasureType,
  HealthMonitorMode,
  HealthType,
  OperateType,
  ProtocolDeviceInfo,
  ProtocolHealthMonitorOperate,
  ProtocolIrCalibrationButtonOperate,
  RingHealthType,
  ScanDevice,
  SwitchType,
  ProtocolDeviceTimeInquireReply,
  ProtocolExerciseHeartRateZoneInquireReply,
  ProtocolMessageNotifySwitchInquireReply,
  ProtocolMessageReplyListInquireReply,
} from 'mylibrary';
import { CommonUtils } from '../utils/CommonUtils';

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


  /** 按类型调用 CreekManager 中真正的 getXXX 方法 */
  private executeGetCommand(success: GetSuccessCallback<Object>, failure: GetFailureCallback): void {
    const startTime: string = `${this.today()}T00:00:00`
    const endTime: string = `${this.today()}T23:59:59`
    switch (this.commandType) {
      case CommandTypes.DEVICE_STATUS:
        CreekManager.instance.getDeviceStatus(DeviceStatusType.sport_status, success, failure)
        return
      case CommandTypes.DEVICE_INFO:
        CreekManager.instance.getDeviceInfo(success, failure)
        return
      case CommandTypes.FIRMWARE:
        CreekManager.instance.getFirmware(success, failure)
        return
      case CommandTypes.USER_INFO:
        CreekManager.instance.getUserInfo(success, failure)
        return
      case CommandTypes.TIME:
        CreekManager.instance.getTime(success, failure)
        return
      case CommandTypes.LANGUAGE:
        CreekManager.instance.getLanguage(success, failure)
        return
      case CommandTypes.TABLE:
        CreekManager.instance.getTable(success, failure)
        return
      case CommandTypes.WATCH_DIAL:
        CreekManager.instance.getWatchDial(success, failure)
        return
      case CommandTypes.ALARMS:
        CreekManager.instance.getAlarm(success, failure)
        return
      case CommandTypes.DISTURB:
        CreekManager.instance.getDisturb(success, failure)
        return
      case CommandTypes.NEW_DISTURB:
        CreekManager.instance.getNewDisturb(success, failure)
        return
      case CommandTypes.CONTACTS:
        CreekManager.instance.getContacts(success, failure)
        return
      case CommandTypes.CONTACTS_SOS:
        CreekManager.instance.getSOSContacts(success, failure)
        return
      case CommandTypes.CALL:
        CreekManager.instance.getCall(success, failure)
        return
      case CommandTypes.HEALTHY_MONITOR: {
        const operate = new ProtocolHealthMonitorOperate()
        operate.healthType = HealthType.HEART_RATE
        CreekManager.instance.getHealthyMonitor(operate, success, failure)
        return
      }
      case CommandTypes.SLEEP_MONITOR:
        CreekManager.instance.getSleepMonitor(success, failure)
        return
      case CommandTypes.WORLD_CLOCK:
        CreekManager.instance.getWorldTime(success, failure)
        return
      case CommandTypes.STAND:
        CreekManager.instance.getStanding(success, failure)
        return
      case CommandTypes.FOCUS:
        CreekManager.instance.getFocus(success, failure)
        return
      case CommandTypes.GESTURE:
        CreekManager.instance.getGesture(success, failure)
        return
      case CommandTypes.CALENDAR:
        CreekManager.instance.getCalendar(success, failure)
        return
      case CommandTypes.HEALTH_SNAPSHOT:
        CreekManager.instance.getHealthSnapshot(1, 20, success, failure)
        return
      case CommandTypes.ACTIVITY_DATA:
        CreekManager.instance.getActivityTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.SLEEP_DATA:
        CreekManager.instance.getSleepTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.HEART_RATE_DATA:
        CreekManager.instance.getHeartRateTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.GET_SPORT_HEART_RATE:
        CreekManager.instance.getSportHeartRate((data: ProtocolExerciseHeartRateZoneInquireReply): void => {
          success(data as Object)
        }, failure)
        return
      case CommandTypes.STRESS_DATA:
        CreekManager.instance.getStressTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.SPO_DATA:
        CreekManager.instance.getSpoTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.HRV_DATA:
        CreekManager.instance.getHrvTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.NOISE_DATA:
        CreekManager.instance.getNoiseTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.RESPIRATORY_DATA:
        CreekManager.instance.getRespiratoryTimeData(startTime, endTime, success, failure)
        return
      case CommandTypes.TEMPERATURE_DATA:
        CreekManager.instance.getTemperatureData(startTime, endTime, success, failure)
        return
      case CommandTypes.AF_DATA:
        CreekManager.instance.getAfData(startTime, endTime, success, failure)
        return
      case CommandTypes.AF_PPG_DATA:
        CreekManager.instance.getAfPpgData(startTime, endTime, success, failure)
        return
      case CommandTypes.AF_SERVER:
        CreekManager.instance.getAfServer(success, failure)
        return
      case CommandTypes.AF_DATA_BY_DEVICE:
        CreekManager.instance.getAfDataByDevice(startTime, endTime, success, failure)
        return
      case CommandTypes.AF_PPG_DATA_BY_DEVICE:
        CreekManager.instance.getAfPpgDataByDevice(startTime, endTime, success, failure)
        return
      case CommandTypes.SPORT_DATA:
        CreekManager.instance.getSportData(1000, success, failure)
        return
      case CommandTypes.SPORT_TIME_DATA:
        CreekManager.instance.getSportTimeData(startTime, endTime, 1000, success, failure)
        return
      case CommandTypes.SPORT_DETAILS:
        CreekManager.instance.getSportDetails(0, success, failure)
        return
      case CommandTypes.MUSIC_LIST:
        CreekManager.instance.getMusicList(1, 20, success, failure)
        return
      case CommandTypes.BLOOD_PRESSURE:
        CreekManager.instance.getBloodPressure(1, 20, success, failure)
        return
      case CommandTypes.OTA_UPGRADE_STATE:
        CreekManager.instance.getOTAUpgradeState('', [], success, failure)
        return
      case CommandTypes.PREVIEW_IMAGE:
        CreekManager.instance.getPreviewImage('default', success, failure)
        return
      case CommandTypes.SN_FIRMWARE:
        CreekManager.instance.getFirmware((deviceInfo: ProtocolDeviceInfo): void => {
          CreekManager.instance.getSNFirmware(deviceInfo, success, failure)
        }, failure)
        return
      case CommandTypes.GPX_ENCODE_UINT8_LIST:
        CreekManager.instance.getGPXEncodeUint8List(new Uint8Array(), 0, 0, 0, success, failure)
        return
      case CommandTypes.CLICK_HEALTH_MEASURE: {
        const healthType = CommonUtils.normalizeRingHealthType(RingHealthType.RING_HEART_RATE)
        CreekManager.instance.getClickHealthMeasure(healthType, success, failure)
        return
      }
      case CommandTypes.IR_CALIBRATION_BUTTON: {
        const operate = new ProtocolIrCalibrationButtonOperate()
        operate.operate = OperateType.INQUIRE
        operate.irCalibrationSwitch = SwitchType.SWITCH_ON
        CreekManager.instance.getIrCalibrationButton(operate, success, failure)
        return
      }
      case CommandTypes.SUPPORT_SPORTS:
        CreekManager.instance.getSportType(success, failure)
        return
      case CommandTypes.COURSES:
        CreekManager.instance.getCourse(success, failure)
        return
      case CommandTypes.ROUTE:
        CreekManager.instance.getGeo(success, failure)
        return
      case CommandTypes.SCREEN:
        CreekManager.instance.getScreen(success, failure)
        return
      case CommandTypes.WATER:
        CreekManager.instance.getWater(success, failure)
        return
      case CommandTypes.WATER_ASSISTANT:
        CreekManager.instance.getWaterAssistant(success, failure)
        return
      case CommandTypes.HYDRATE_ASSISTANT:
        CreekManager.instance.getHydrateAssistant(success, failure)
        return
      case CommandTypes.HYDRATE_ASSISTANT_CONFIG:
        CreekManager.instance.getHydrateAssistantConfig(success, failure)
        return
      case CommandTypes.WATCH_REMINDER_WITCH:
        CreekManager.instance.getWatchReminderWitch(success, failure)
        return
      case CommandTypes.APP_LIST:
        CreekManager.instance.getAppList(success, failure)
        return
      case CommandTypes.MESSAGE_ON_OFF:
        CreekManager.instance.getMessageOnOff(success, failure)
        return
      case CommandTypes.MESSAGE_APP:
        CreekManager.instance.getMessageApp(success, failure)
        return
      case CommandTypes.MESSAGE_REPLY:
        CreekManager.instance.getMessageReply(success, failure)
        return
      case CommandTypes.MESSAGE_TYPE:
        CreekManager.instance.getMessageType(success, failure)
        return
      case CommandTypes.HOT_KEY:
        CreekManager.instance.getHotKey(success, failure)
        return
      case CommandTypes.CARD:
        CreekManager.instance.getCard(success, failure)
        return
      case CommandTypes.MORNING:
        CreekManager.instance.getMorning(success, failure)
        return
      case CommandTypes.BIND_DEVICE:
        CreekManager.instance.getBindDevice((devices: ScanDevice[]): void => {
          success(devices)
        }, failure)
        return
      case CommandTypes.MEDICINE_REMIND:
        CreekManager.instance.getMedicineRemind(success, failure)
        return
      case CommandTypes.MENSTRUAL:
        CreekManager.instance.getMenstrual(success, failure)
        return
      case CommandTypes.SPORT_ADJUST:
        CreekManager.instance.getSportAdjust(success, failure)
        return
      case CommandTypes.SPORT_IDENTIFICATION:
        CreekManager.instance.getSportIdentification(success, failure)
        return
      case CommandTypes.SPORT_SORT:
        CreekManager.instance.getSportSort(success, failure)
        return
      case CommandTypes.SPORT_SUB:
        CreekManager.instance.getSportSub(success, failure)
        return
      case CommandTypes.GET_DIRECTION_WATCH:
        CreekManager.instance.getWatchDirection(success, failure)
        return
      case CommandTypes.GET_SENSOR_WATCH:
        CreekManager.instance.getWatchSensor(success, failure)
        return
      case CommandTypes.SPORT_RECORD:
        CreekManager.instance.getSportRecord(1000, success, failure)
        return
      case CommandTypes.HRV_UPLOAD_STATUS:
        CreekManager.instance.getHrvUploadStatus(success, failure)
        return
      case CommandTypes.SPO_UPLOAD_STATUS:
        CreekManager.instance.getSpoUploadStatus(success, failure)
        return
      case CommandTypes.SPORT_UPLOAD_STATUS:
        CreekManager.instance.getSportUploadStatus(success, failure)
        return
      case CommandTypes.ACTIVITY_UPLOAD_STATUS:
        CreekManager.instance.getActivityUploadStatus(success, failure)
        return
      case CommandTypes.HEART_RATE_UPLOAD_STATUS:
        CreekManager.instance.getHeartRateUploadStatus(success, failure)
        return
      case CommandTypes.NOISE_UPLOAD_STATUS:
        CreekManager.instance.getNoiseUploadStatus(success, failure)
        return
      case CommandTypes.STRESS_UPLOAD_STATUS:
        CreekManager.instance.getStressUploadStatus(success, failure)
        return
      case CommandTypes.AF_PPG_UPLOAD_STATUS:
        CreekManager.instance.getAfPpgUploadStatus(success, failure)
        return
      case CommandTypes.AF_UPLOAD_STATUS:
        CreekManager.instance.getAfUploadStatus(success, failure)
        return
      case CommandTypes.RESPIRATORY_UPLOAD_STATUS:
        CreekManager.instance.getRespiratoryUploadStatus(success, failure)
        return
      case CommandTypes.TEMPERATURE_UPLOAD_STATUS:
        CreekManager.instance.getTemperatureUploadStatus(success, failure)
        return
      case CommandTypes.GET_AUTHORIZATION_CODE:
        CreekManager.instance.getAuthorizationCode(success, failure)
        return
      case CommandTypes.GET_CALENDAR_LIST_V2:
        CreekManager.instance.getCalendarListV2(success, failure)
        return
      case CommandTypes.GET_CURRENT_LOCATION_FIRMWARE:
        CreekManager.instance.getCurrentLocationFirmware(success, failure)
        return
      case CommandTypes.GET_EPHEMERIS_UPDATE_TIME:
        CreekManager.instance.getEphemerisUpdateTime(success, failure)
        return
      case CommandTypes.GET_EVENT_TRACKING:
        CreekManager.instance.getEventTracking(success, failure)
        return
      case CommandTypes.GET_FIND_PHONE_WATCH:
        CreekManager.instance.getFindPhoneWatch(success, failure)
        return
      case CommandTypes.GET_OTA_UPGRADE_VERSION:
        CreekManager.instance.getOTAUpgradeVersion(success, failure)
        return
      case CommandTypes.GET_ON_OFF_SUPER_MESSAGE:
        CreekManager.instance.getOnOffSuperMessage(success, failure)
        return
      case CommandTypes.GET_QR_CODE_LIST:
        CreekManager.instance.getQrCodeList(success, failure)
        return
      case CommandTypes.GET_RINGTONE_LIST:
        CreekManager.instance.getRingtoneList(success, failure)
        return
      case CommandTypes.GET_SUPPORT_TYPE_HYDRATE_ASSISTANT:
        CreekManager.instance.getSupportTypeHydrateAssistant(success, failure)
        return
      case CommandTypes.GET_TRAINING_LOAD:
        CreekManager.instance.getTrainingLoad(success, failure)
        return
      case CommandTypes.GET_VOICE:
        CreekManager.instance.getVoice(success, failure)
        return
      case CommandTypes.GET_VOLUME_ADJUST:
        CreekManager.instance.getVolumeAdjust(success, failure)
        return
      case CommandTypes.SLEEP_UPLOAD_DAYS:
        CreekManager.instance.getSleepUploadDays(success, failure)
        return
      case CommandTypes.RAW_QUERY_DB:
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
