import { ColorUtils } from '../utils/ColorUtils';
import { ToastUtil } from '../utils/ToastUtil';
import { collections } from '@kit.ArkTS';
import util from '@ohos.util';
import {
  CreekLogger,
  CreekManager,
  formatGetResponse,
  CalendarItem,
  GetCommandItem,
  CommandTypes,
  AodMode,
  GeobinOperateType,
  HealthType,
  OperateType,
  OperateCourseListType,
  Language,
  Long2sPressType,
  MessageRemindType,
  NotifyOsPlatform,
  NotifyType,
  QuickCardType,
  ProtocolButtonCrownOperate,
  ProtocolCalendarOperate,
  ProtocolCustomYuwellAfOperate,
  ProtocolCallSwitch,
  ProtocolConnectStatusInquireReply,
  ProtocolConnectStatusOperate,
  ProtocolDisturbOperate,
  ProtocolDisturbSwitchOperate,
  ProtocolDrinkWaterOperate,
  ProtocolEmergencyContactsItem,
  ProtocolEmergencyContactsOperate,
  ProtocolExerciseCourseListOperate,
  ProtocolFindPhoneWatchOperate,
  ProtocolFrequentContactsItem,
  ProtocolFrequentContactsOperate,
  ProtocolGoodMorningOperate,
  ProtocolFocusModeOperate,
  ProtocolFocusSleepMode,
  ProtocolGeobinOperate,
  ProtocolHealthMonitorAutoAdjust,
  ProtocolHealthMonitorOperate,
  ProtocolLanguageOperate,
  ProtocolMessageNotifyData,
  ProtocolMessageNotifySwitch,
  ProtocolMessageReplyListOperate,
  ProtocolMedicineRemindOperate,
  ProtocolMenstrualPeriodSet,
  ProtocolMenstrualRecord,
  ProtocolMenstruationOperate,
  ProtocolQuickCardInquireReply,
  ProtocolQuickCardOperate,
  ProtocolScreenAodTimeSetting,
  ProtocolScreenBrightnessInquireReply,
  ProtocolScreenBrightnessOperate,
  ProtocolVolumeAdjustOperate,
  ProtocolWatchSensorsOperate,
  ProtocolWeatherDetailDataItem,
  ProtocolWeatherOperate,
  ProtocolStandingRemindOperate,
  ProtocolStandingRemindSet,
  ProtocolWorldTimeItem,
  ProtocolWorldTimeOperate,
  RepeatCalendarDate,
  RepeatCalendarTime,
  ScanDevice,
  SwitchType,
  SyncServerType,
  ProtocolRingClickMeasureOperate,
  TranDirectionType,
  RingHealthType,
  HealthMeasureType
} from 'mylibrary';
import { GetDetailParam } from './GetDetailPage';
import { CommonUtils } from '../utils/CommonUtils';

interface PageNavParam {
  title: string
}

/** 将字符串转成 protobuf bytes */
function stringToBytes(text: string): collections.Uint8Array {
  const bytes = new collections.Uint8Array(text.length)
  for (let i: number = 0; i < text.length; i++) {
    bytes[i] = text.charCodeAt(i) & 0xff
  }
  return bytes
}

/**不需要跳转到二级页面，直接调用方法，调用结果查看日志或者toast */
const DIRECT_COMMAND_TYPES: string[] = [
  'setTime', CommandTypes.BIND_DEVICE, 'unbind', 'setWatchDial', 'delWatchDial', 'setLanguage',
  'setDisturb', 'setNewDisturb', 'setContacts', 'setContactsSos', 'setCall', 'setHealthyMonitor', 'setWorldTime',
  'setStanding', 'setFocus', 'setScreen', 'setCalendar', 'setDBUser', 'updateDBUploadStatus', 'delCourse', 'delGeo',
  'findPhoneWatch', 'setClickHealthMeasure', 'setMenstrual', 'setHotKey', 'setCard', 'setWeather', 'setMessageOnOff',
  'setMessageApp', 'setMessageReply', 'setSensorWatch', 'setWater', 'setMorning', 'setMedicineRemind',
  'setVolumeAdjust', 'externalConnect', 'setAfServer',
  CommandTypes.BLUETOOTH_STATUS,
  CommandTypes.FIRMWARE_RECONNECT
]

@Component
export default struct HomeContent {
  @Prop isConnected: boolean = false
  @Link boundDevice: ScanDevice | null
  @Link keyword: string
  @Link pathStack: NavPathStack
  @State private showExternalConnectDialog: boolean = false
  @State private externalConnectId: string = ''
  private commands: GetCommandItem[] = [
    { title: '手势控制', type: 'GestureControlPage' },
    { title: '小澈后台管理OTA文件', type: 'OtaUpdateServicePage' },
    { title: '获取设备状态', type: CommandTypes.DEVICE_STATUS },
    { title: 'command', type: 'CommandPage' },
    { title: '获取设备信息', type: CommandTypes.DEVICE_INFO },
    { title: '获取固件SN', type: CommandTypes.SN_FIRMWARE },
    { title: '获取用户信息', type: CommandTypes.USER_INFO },
    { title: '设置用户信息', type: 'UserInfoDataPage' },
    { title: '查询时间', type: CommandTypes.TIME },
    { title: '设置时间', type: 'setTime' },
    { title: '上传OTA', type: 'OtaPage' },
    { title: '超级通知', type: 'SuperNotifiPage' },
    { title: '训练负载', type: 'TrainingLoadPage' },
    { title: '获取喝水助手', type: CommandTypes.WATER_ASSISTANT },
    { title: '查询喝水提醒', type: CommandTypes.WATER },
    { title: '设置喝水提醒', type: 'setWater' },
    { title: '设置早安问候', type: 'setMorning' },
    { title: '获取早安问候', type: CommandTypes.MORNING },
    { title: '设置用药提醒', type: 'setMedicineRemind' },
    { title: '设置音量', type: 'setVolumeAdjust' },
    { title: '系统操作', type: 'SystemPage' },
    { title: '删除运动记录', type: 'DelSportRecordPage' },
    { title: '表盘目录解析示例', type: 'DialPathParsePage' },
    { title: '查询智能补水', type: CommandTypes.HYDRATE_ASSISTANT },
    { title: '查询智能补水配置', type: CommandTypes.HYDRATE_ASSISTANT_CONFIG },
    { title: '设置闹钟', type: 'AlarmPage' },
    { title: '有氧适能', type: 'CardioFitnessPage' },
    { title: '绑定设备', type: CommandTypes.BIND_DEVICE },
    { title: '验证码绑定', type: 'PairingCodeBindPage' },
    { title: '解绑', type: 'unbind' },
    { title: '同步健康数据', type: 'SyncPage' },
    { title: '获取表盘', type: CommandTypes.WATCH_DIAL },
    { title: '表盘设置', type: 'DialSettingPage' },
    { title: '获取功能表', type: CommandTypes.TABLE },
    { title: '获取语言', type: CommandTypes.LANGUAGE },
    { title: '设置语言', type: 'setLanguage' },
    { title: '获取闹钟', type: CommandTypes.ALARMS },
    { title: '获取勿扰模式', type: CommandTypes.DISTURB },
    { title: '设置勿扰模式', type: 'setDisturb' },
    { title: '获取新勿扰模式', type: CommandTypes.NEW_DISTURB },
    { title: '设置新勿扰模式', type: 'setNewDisturb' },
    { title: '联系人测试页', type: 'ContactPage' },
    { title: '获取联系人', type: CommandTypes.CONTACTS },
    { title: '设置联系人', type: 'setContacts' },
    { title: '获取 SOS 联系人', type: CommandTypes.CONTACTS_SOS },
    { title: '设置 SOS 联系人', type: 'setContactsSos' },
    { title: '设置消息', type: 'MessagePage' },
    { title: '查询 App 消息提醒', type: CommandTypes.MESSAGE_APP },
    { title: '查询快捷回复列表', type: CommandTypes.MESSAGE_REPLY },
    { title: '查询支持的消息类型', type: CommandTypes.MESSAGE_TYPE },
    { title: '获取来电提醒配置', type: CommandTypes.CALL },
    { title: '设置来电提醒配置', type: 'setCall' },
    { title: '获取健康监测', type: CommandTypes.HEALTHY_MONITOR },
    { title: '设置健康监测', type: 'setHealthyMonitor' },
    { title: '获取世界时钟', type: CommandTypes.WORLD_CLOCK },
    { title: '查询戒指提醒开关', type: CommandTypes.WATCH_REMINDER_WITCH },
    { title: '设置世界时钟', type: 'setWorldTime' },
    { title: '获取久坐提醒', type: CommandTypes.STAND },
    { title: '设置久坐提醒', type: 'setStanding' },
    { title: '获取专注模式', type: CommandTypes.FOCUS },
    { title: '查询手势开关', type: CommandTypes.GESTURE },
    { title: '设置专注模式', type: 'setFocus' },
    { title: '获取屏幕设置', type: CommandTypes.SCREEN },
    { title: '设置屏幕', type: 'setScreen' },
    { title: '获取日程', type: CommandTypes.CALENDAR },
    { title: '获取快捷卡片', type: CommandTypes.CARD },
    { title: '获取应用列表', type: CommandTypes.APP_LIST },
    { title: '设置快捷卡片', type: 'setCard' },
    { title: '设置天气', type: 'setWeather' },
    { title: '获取消息开关', type: CommandTypes.MESSAGE_ON_OFF },
    { title: '设置消息开关', type: 'setMessageOnOff' },
    { title: '消息内容发送', type: 'setMessageApp' },
    { title: '设置快捷回复', type: 'setMessageReply' },
    { title: '心率区间设置', type: 'HeartRateZonePage' },
    { title: '获取心率区间', type: CommandTypes.GET_SPORT_HEART_RATE },
    { title: '获取血压数据', type: CommandTypes.BLOOD_PRESSURE },
    { title: '设置日程', type: 'setCalendar' },
    { title: '音乐控制', type: 'MusicControlPage' },
    { title: '获取健康快照', type: CommandTypes.HEALTH_SNAPSHOT },
    { title: '设置数据库用户ID', type: 'setDBUser' },
    { title: '获取活动数据', type: CommandTypes.ACTIVITY_DATA },
    { title: '获取睡眠数据', type: CommandTypes.SLEEP_DATA },
    { title: '获取心率数据', type: CommandTypes.HEART_RATE_DATA },
    { title: '获取压力数据', type: CommandTypes.STRESS_DATA },
    { title: '获取血氧数据', type: CommandTypes.SPO_DATA },
    { title: '获取 HRV 数据', type: CommandTypes.HRV_DATA },
    { title: '获取运动数据', type: CommandTypes.SPORT_DATA },
    { title: '更新上传状态', type: 'updateDBUploadStatus' },
    { title: '拨打电话', type: 'CallPhonePage' },
    { title: '手表来电与状态', type: 'CallStatusPage' },
    { title: '音乐上传', type: 'MusicPage' },
    { title: '音乐列表', type: CommandTypes.MUSIC_LIST },
    { title: '运动课程', type: 'SportCoursePage' },
    { title: 'GPX路线', type: 'GeoPage' },
    { title: '运动实况', type: 'SportControlPage' },
    { title: '健康测量', type: 'HealthMeasurePage' },
    { title: '房颤健康测量', type: 'AfHealthMeasurePage' },
    { title: '获取点测健康数据', type: CommandTypes.CLICK_HEALTH_MEASURE },
    { title: '设置点测健康数据', type: 'setClickHealthMeasure' },
    { title: '查询支持的运动类型', type: CommandTypes.SUPPORT_SPORTS },
    { title: '获取课程', type: CommandTypes.COURSES },
    { title: '删除课程', type: 'delCourse' },
    { title: '获取路线', type: CommandTypes.ROUTE },
    { title: '删除路线', type: 'delGeo' },
    { title: '戒指提醒', type: 'RingReminderPage' },
    { title: 'AI聊天', type: 'AiChatPage' },
    { title: 'AI表盘', type: 'AiDialPage' },
    { title: '表盘列表', type: 'DialListPage' },
    { title: '照片表盘', type: 'PhotoDialPage' },
    { title: '视频表盘', type: 'VideoDialPage' },
    { title: '寻找手表', type: 'findPhoneWatch' },
    { title: '实时心率监听', type: 'HealthRealtimePage' },
    { title: '日程测试', type: 'CalendarPage' },
    { title: '铃声上传', type: 'RingtonePage' },
    { title: '自定义专注模式', type: 'CustomFocusModePage' },
    { title: '动态调整运动', type: 'SportAdjustPage' },
    { title: 'AI功能配置', type: 'AiFeatureConfigPage' },
    { title: '健康监测获取和设置', type: 'HealthMonitorOperatePage' },
    { title: '获取用药提醒', type: CommandTypes.MEDICINE_REMIND },
    { title: '获取经期设置', type: CommandTypes.MENSTRUAL },
    { title: '设置经期', type: 'setMenstrual' },
    { title: '设置快捷键', type: 'setHotKey' },
    { title: '获取运动调整配置', type: CommandTypes.SPORT_ADJUST },
    { title: '获取运动智能识别', type: CommandTypes.SPORT_IDENTIFICATION },
    { title: '获取运动排序', type: CommandTypes.SPORT_SORT },
    { title: '获取运动子项排序', type: CommandTypes.SPORT_SUB },
    { title: '获取手表方向', type: CommandTypes.GET_DIRECTION_WATCH },
    { title: '获取手表传感器', type: CommandTypes.GET_SENSOR_WATCH },
    { title: '设置手表传感器', type: 'setSensorWatch' },
    { title: '获取运动记录', type: CommandTypes.SPORT_RECORD },
    { title: '查询运动详情', type: CommandTypes.SPORT_DETAILS },
    { title: '获取HRV上传状态', type: CommandTypes.HRV_UPLOAD_STATUS },
    { title: '获取血氧上传状态', type: CommandTypes.SPO_UPLOAD_STATUS },
    { title: '获取运动上传状态', type: CommandTypes.SPORT_UPLOAD_STATUS },
    { title: '获取活动上传状态', type: CommandTypes.ACTIVITY_UPLOAD_STATUS },
    { title: '获取心率上传状态', type: CommandTypes.HEART_RATE_UPLOAD_STATUS },
    { title: '获取噪音上传状态', type: CommandTypes.NOISE_UPLOAD_STATUS },
    { title: '获取压力上传状态', type: CommandTypes.STRESS_UPLOAD_STATUS },
    { title: '获取房颤PPG上传状态', type: CommandTypes.AF_PPG_UPLOAD_STATUS },
    { title: '获取房颤上传状态', type: CommandTypes.AF_UPLOAD_STATUS },
    { title: '设置房颤服务', type: 'setAfServer' },
    { title: '查询房颤服务', type: CommandTypes.AF_SERVER },
    { title: '按设备获取房颤数据', type: CommandTypes.AF_DATA_BY_DEVICE },
    { title: '按设备获取房颤PPG数据', type: CommandTypes.AF_PPG_DATA_BY_DEVICE },
    { title: '获取呼吸率上传状态', type: CommandTypes.RESPIRATORY_UPLOAD_STATUS },
    { title: '获取体温上传状态', type: CommandTypes.TEMPERATURE_UPLOAD_STATUS },
    { title: '获取授权码', type: CommandTypes.GET_AUTHORIZATION_CODE },
    { title: '获取日程V2列表', type: CommandTypes.GET_CALENDAR_LIST_V2 },
    { title: '获取当前连接设备本地信息', type: CommandTypes.GET_CURRENT_LOCATION_FIRMWARE },
    { title: '获取星历更新时间', type: CommandTypes.GET_EPHEMERIS_UPDATE_TIME },
    { title: '获取埋点信息', type: CommandTypes.GET_EVENT_TRACKING },
    { title: '查找手机/手表支持状态', type: CommandTypes.GET_FIND_PHONE_WATCH },
    { title: '获取OTA版本号', type: CommandTypes.GET_OTA_UPGRADE_VERSION },
    { title: '获取超级消息开关', type: CommandTypes.GET_ON_OFF_SUPER_MESSAGE },
    { title: '获取二维码列表', type: CommandTypes.GET_QR_CODE_LIST },
    { title: '获取铃声列表', type: CommandTypes.GET_RINGTONE_LIST },
    { title: '获取补水支持类型', type: CommandTypes.GET_SUPPORT_TYPE_HYDRATE_ASSISTANT },
    { title: '获取训练负荷', type: CommandTypes.GET_TRAINING_LOAD },
    { title: '获取语音助手信息', type: CommandTypes.GET_VOICE },
    { title: '获取音量调节信息', type: CommandTypes.GET_VOLUME_ADJUST },
    { title: '获取睡眠上传天数', type: CommandTypes.SLEEP_UPLOAD_DAYS },
    { title: '原始数据库查询', type: CommandTypes.RAW_QUERY_DB },
    { title: 'bluetoothStatus', type: CommandTypes.BLUETOOTH_STATUS },
    { title: 'firmwareReconnect', type: CommandTypes.FIRMWARE_RECONNECT },
    { title: 'externalConnect', type: 'externalConnect' }
  ]

  /** 打开扫描页 */
  private goScan(): void {
    CreekLogger.info('CreekHost', 'device card clicked')
    this.pathStack.pushPath({ name: 'ScanPage' })
  }

  /** 根据类型打开详情页或空页面 */
  private openGetDetail(item: GetCommandItem): void {
    if (item.type.length === 0) {
      CreekLogger.info('CreekHost', 'function clicked: %{public}s', item.title)
      return
    }
    if (DIRECT_COMMAND_TYPES.includes(item.type)) {
      this.handleDirectCommand(item.type)
      return
    }
    if (item.type.endsWith('Page')) {
      const pageParam: PageNavParam = { title: item.title }
      this.pathStack.pushPath({ name: item.type, param: pageParam })
      return
    }
    const param: GetDetailParam = { title: item.title, commandType: item.type }
    this.pathStack.pushPath({ name: 'GetDetailPage', param: param })
  }

  /** 简单下发指令方法 */
  private handleDirectCommand(type: string): void {
    switch (type) {
      case 'setTime':
        CreekManager.instance.setTime((ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置时间成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setTime failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置时间失败')
        })
        break
      case CommandTypes.BIND_DEVICE:
        CreekManager.instance.bindDevice((ok: boolean): void => {
          if (ok) {
            ToastUtil.show('绑定设备成功')
            CreekManager.instance.getBindDevice((): void => {
            }, (code: number, message: string): void => {
              CreekLogger.error('CreekHost', `getBindDevice failed: ${code}, %{public}s`, message)
            })
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `bindDevice failed: ${code}, %{public}s`, message)
          ToastUtil.show('绑定设备失败')
        })
        break
      case 'unbind':
        CreekManager.instance.unbind((ok: boolean): void => {
          if (ok) {
            this.boundDevice = null
            ToastUtil.show('解绑成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `unbind failed: ${code}, %{public}s`, message)
          ToastUtil.show('解绑失败')
        })
        break
      case 'setLanguage': {
        const operate = new ProtocolLanguageOperate()
        operate.curLanguage = Language.ENGLISH
        CreekManager.instance.setLanguage(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置语言成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setLanguage failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置语言失败')
        })
        break
      }
      case 'setDisturb': {
        const operate = new ProtocolDisturbOperate()
        operate.disturbOnOff = true
        CreekManager.instance.setDisturb(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置勿扰模式成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setDisturb failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置勿扰模式失败')
        })
        break
      }
      case 'setNewDisturb': {
        const operate = new ProtocolDisturbSwitchOperate()
        operate.operate = OperateType.SET
        operate.disturbSwitch = SwitchType.SWITCH_OFF
        CreekManager.instance.setNewDisturb(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置新勿扰模式成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setNewDisturb failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置新勿扰模式失败')
        })
        break
      }
      case 'setContacts': {
        const operate = new ProtocolFrequentContactsOperate()
        const item = new ProtocolFrequentContactsItem()
        item.phoneNumber = stringToBytes('18300000001')
        item.contactName = stringToBytes('Haha1')
        operate.contactsItem.push(item)
        CreekManager.instance.setContacts(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置联系人成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setContacts failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置联系人失败')
        })
        break
      }
      case 'setContactsSos': {
        const operate = new ProtocolEmergencyContactsOperate()
        const item = new ProtocolEmergencyContactsItem()
        item.phoneNumber = stringToBytes('18300000000')
        item.contactName = stringToBytes('Haha')
        operate.contactsItem.push(item)
        CreekManager.instance.setContactsSos(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置 SOS 联系人成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setContactsSos failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置 SOS 联系人失败')
        })
        break
      }
      case 'setCall': {
        const operate = new ProtocolCallSwitch()
        operate.callSwitch = true
        operate.callDelay = 2
        CreekManager.instance.setCall(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置来电配置成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setCall failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置来电配置失败')
        })
        break
      }
      case 'setHealthyMonitor': {
        const operate = new ProtocolHealthMonitorOperate()
        operate.healthType = HealthType.HEART_RATE
        const adjust = new ProtocolHealthMonitorAutoAdjust()
        adjust.switchFlag = true
        operate.modeAutoAdjust = adjust
        CreekManager.instance.setHealthyMonitor(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置健康监测成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setHealthyMonitor failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置健康监测失败')
        })
        break
      }
      case 'setWorldTime': {
        const operate = new ProtocolWorldTimeOperate()
        const item = new ProtocolWorldTimeItem()
        item.cityName = stringToBytes('shenzhen')
        item.offestMin = 180
        operate.worldTimeItem.push(item)
        CreekManager.instance.setWorldTime(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置世界时钟成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setWorldTime failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置世界时钟失败')
        })
        break
      }
      case 'setStanding': {
        const operate = new ProtocolStandingRemindOperate()
        const set = new ProtocolStandingRemindSet()
        set.switchFlag = true
        operate.standingRemind = set
        CreekManager.instance.setStanding(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置久坐提醒成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setStanding failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置久坐提醒失败')
        })
        break
      }
      case 'setScreen': {
        CreekManager.instance.getScreen((reply: ProtocolScreenBrightnessInquireReply): void => {
          const operate = new ProtocolScreenBrightnessOperate()
          operate.operate = OperateType.SET
          // funcTable bit1(steady)：支持常亮模式选择用 aodTimeSetting，否则用 aodSwitchFlag
          const steady: boolean = (reply.funcTable & 0x02) !== 0
          if (steady) {
            const aod = new ProtocolScreenAodTimeSetting()
            aod.mode = AodMode.INTELLIGENT_MODE
            aod.startHour = 8
            aod.startMinute = 0
            aod.endHour = 10
            aod.endMinute = 0
            operate.aodTimeSetting = aod
          } else {
            operate.aodSwitchFlag = true
          }
          operate.level = 100
          operate.showInterval = 5
          operate.levelFlag = true
          CreekManager.instance.setScreen(operate, (ok: boolean): void => {
            CreekLogger.info('CreekHost', `setScreen success: %{public}s`, `${ok}`)
            ToastUtil.show(ok ? '设置屏幕亮度成功' : '设置屏幕亮度失败')
          }, (code: number, message: string): void => {
            CreekLogger.error('CreekHost', `setScreen failed: ${code}, %{public}s`, message)
            ToastUtil.show('设置屏幕亮度失败')
          })
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `getScreen failed: ${code}, %{public}s`, message)
          ToastUtil.show('获取屏幕设置失败')
        })
        break
      }
      case 'setCalendar': {
        const operate = new ProtocolCalendarOperate()
        operate.operate = OperateType.SET
        const item = new CalendarItem()
        item.id = 1
        item.startYear = 2026
        item.startMonth = 12
        item.startDay = 23
        item.startHour = 9
        item.startMinute = 0
        item.endYear = 2026
        item.endMonth = 12
        item.endDay = 23
        item.endHour = 18
        item.endMinute = 0
        item.repeatDate = RepeatCalendarDate.REPEAT_NULL
        item.repeatTime = RepeatCalendarTime.REPEAT_TIME_NULL
        item.content = stringToBytes('test calendar')
        operate.calendarItem.push(item)
        CreekManager.instance.setCalendar(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置日程成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setCalendar failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置日程失败')
        })
        break
      }
      case 'setFocus': {
        const operate = new ProtocolFocusModeOperate()
        const mode = new ProtocolFocusSleepMode()
        mode.switchFlag = true
        mode.startHour = 8
        mode.startMinute = 0
        mode.endHour = 18
        mode.endMinute = 0
        operate.sleepMode = mode
        CreekManager.instance.setFocus(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置专注模式成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setFocus failed: ${code}, %{public}s`, message)
          ToastUtil.show(`设置专注模式失败(${code}): ${message}`)
        })
        break
      }
      case 'setDBUser':
        CreekManager.instance.setDBUser(1)
        ToastUtil.show('已设置数据库用户ID')
        break
      case 'updateDBUploadStatus':
        CreekManager.instance.updateDBUploadStatus(SyncServerType.activity, (ok: boolean): void => {
          ToastUtil.show(ok ? '更新上传状态成功' : '更新上传状态失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `updateDBUploadStatus failed: ${code}, %{public}s`, message)
          ToastUtil.show('更新上传状态失败')
        })
        break
      case 'delCourse': {
        const operate = new ProtocolExerciseCourseListOperate()
        operate.operate = OperateCourseListType.COURSE_DELETE
        CreekManager.instance.delCourse(operate, (ok: boolean): void => {
          ToastUtil.show(ok ? '删除课程成功' : '删除课程失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `delCourse failed: ${code}, %{public}s`, message)
          ToastUtil.show('删除课程失败')
        })
        break
      }
      case 'delGeo': {
        const operate = new ProtocolGeobinOperate()
        operate.operate = GeobinOperateType.GEOBIN_OPERATE_TYPE_DELETE
        CreekManager.instance.delGeo(operate, (ok: boolean): void => {
          ToastUtil.show(ok ? '删除路线成功' : '删除路线失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `delGeo failed: ${code}, %{public}s`, message)
          ToastUtil.show('删除路线失败')
        })
        break
      }
      case 'findPhoneWatch': {
        const operate = new ProtocolFindPhoneWatchOperate()
        operate.operate = OperateType.SET
        operate.findWatchSwitch = true
        operate.findWatchFlag = true
        CreekManager.instance.findPhoneWatch(operate, (ok: boolean): void => {
          ToastUtil.show(ok ? '寻找手表成功' : '寻找手表失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `findPhoneWatch failed: ${code}, %{public}s`, message)
          ToastUtil.show('寻找手表失败')
        })
        break
      }
      case 'setClickHealthMeasure': {
        const operate = new ProtocolRingClickMeasureOperate()
        operate.tranType = TranDirectionType.APP_TRAN
        operate.healthType = CommonUtils.normalizeRingHealthType(RingHealthType.RING_HEART_RATE)
        operate.measureType = HealthMeasureType.HEALTH_MEASURE_START
        CreekManager.instance.setClickHealthMeasure(operate,
          (result: ProtocolRingClickMeasureOperate): void => {
            CreekLogger.info('CreekHost', `setClickHealthMeasure success: %{public}s`, result.toJson())
            ToastUtil.show('点测健康数据成功')
          }, (code: number, message: string): void => {
            CreekLogger.error('CreekHost', `setClickHealthMeasure failed: ${code}, %{public}s`, message)
            ToastUtil.show('点测健康数据失败')
          })
        return
      }
      case 'setMenstrual': {
        const operate = new ProtocolMenstruationOperate()
        operate.operate = OperateType.SET
        operate.reminderSwitch = true

        const periodSet = new ProtocolMenstrualPeriodSet()
        periodSet.switchFlag = true
        periodSet.periodLength = 7
        periodSet.cycleLength = 28
        periodSet.lastYear = 2026
        periodSet.lastMonth = 12
        periodSet.lastDay = 22
        operate.periodSet = periodSet

        const record = new ProtocolMenstrualRecord()
        record.year = 2026
        record.month = 12
        record.day = 22
        record.log = 2
        record.operateUtcTime = Math.floor(Date.now() / 1000)
        operate.record.push(record)

        operate.setUtcTime = Math.floor(Date.now() / 1000)
        CreekManager.instance.setMenstrual(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMenstrual success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置经期成功' : '设置经期失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMenstrual failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置经期失败')
        })
        return
      }
      case 'setHotKey': {
        const operate = new ProtocolButtonCrownOperate()
        operate.operate = OperateType.SET
        operate.longType = Long2sPressType.PRESS_TYPE_WORKOUT
        operate.pauseWorkout = true
        CreekManager.instance.setHotKey(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setHotKey success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置快捷键成功' : '设置快捷键失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setHotKey failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置快捷键失败')
        })
        return
      }
      case 'setCard':
        CreekManager.instance.getCard((model: ProtocolQuickCardInquireReply): void => {
          const operate = new ProtocolQuickCardOperate()
          operate.operate = OperateType.SET
          for (let i: number = 0; i < model.cardType.length; i++) {
            const type: number = model.cardType[i]
            if (type === QuickCardType.CARD_TYPE_DIAL) {
              if (model.cardTypeDialSupport !== undefined && !model.cardTypeDialSupport.isDelete) {
                operate.cardType.push(type)
              }
            } else if (type === QuickCardType.CARD_TYPE_ACTIVITY) {
              // Swift 示例中移除 Activity 卡片
            } else {
              operate.cardType.push(type)
            }
          }
          CreekManager.instance.setCard(operate, (ok: boolean): void => {
            CreekLogger.info('CreekHost', `setCard success: %{public}s`, `${ok}`)
            ToastUtil.show(ok ? '设置快捷卡片成功' : '设置快捷卡片失败')
          }, (code: number, message: string): void => {
            CreekLogger.error('CreekHost', `setCard failed: ${code}, %{public}s`, message)
            ToastUtil.show('设置快捷卡片失败')
          })
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `getCard failed: ${code}, %{public}s`, message)
          ToastUtil.show('查询快捷卡片失败')
        })
        return
      case 'setWeather': {
        const operate = new ProtocolWeatherOperate()
        operate.switchFlag = true

        const item = new ProtocolWeatherDetailDataItem()
        item.hour = 14
        item.curTemp = 30
        item.curMaxTemp = 33
        item.curMinTemp = 26
        item.cityName = stringToBytes('上海')
        operate.detailDataItem.push(item)

        CreekManager.instance.setWeather(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setWeather success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置天气成功' : '设置天气失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setWeather failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置天气失败')
        })
        return
      }
      case 'setMessageOnOff': {
        const operate = new ProtocolMessageNotifySwitch()
        operate.operate = OperateType.SET
        operate.notifySwitch = true
        CreekManager.instance.setMessageOnOff(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMessageOnOff success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置消息开关成功' : '设置消息开关失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMessageOnOff failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置消息开关失败')
        })
        return
      }
      case 'setMessageApp': {
        const operate = new ProtocolMessageNotifyData()
        operate.operate = OperateType.SET
        operate.osPlatform = NotifyOsPlatform.ANDROID_NOTIFY
        operate.notifyFlag = NotifyType.ALLOW
        operate.remindType = MessageRemindType.Wechat
        operate.contactText = stringToBytes('Zhangsan')
        operate.msgContent = stringToBytes(`nihao ${Date.now()}`)
        CreekManager.instance.setMessageApp(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMessageApp success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '消息内容发送成功' : '消息内容发送失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMessageApp failed: ${code}, %{public}s`, message)
          ToastUtil.show('消息内容发送失败')
        })
        return
      }
      case 'setMessageReply': {
        const model = new ProtocolMessageReplyListOperate()
        model.operate = OperateType.SET
        model.callingReplyItems.push(stringToBytes('hello11111'))
        model.msgReplyItems.push(stringToBytes('hello22222'))
        CreekManager.instance.setMessageReply(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMessageReply success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置快捷回复成功' : '设置快捷回复失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMessageReply failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置快捷回复失败')
        })
        return
      }
      case 'setSensorWatch': {
        const model = new ProtocolWatchSensorsOperate()
        model.heartRateAllSwitch = SwitchType.SWITCH_ON
        model.bloodOxygenAllSwitch = SwitchType.SWITCH_ON
        CreekManager.instance.setSensorWatch(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setSensorWatch success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置手表传感器成功' : '设置手表传感器失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setSensorWatch failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置手表传感器失败')
        })
        return
      }
      case 'setWater': {
        const model = new ProtocolDrinkWaterOperate()
        model.switchFlag = true
        model.startHour = 8
        model.startMinute = 0
        model.endHour = 18
        model.endMinute = 0
        CreekManager.instance.setWater(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setWater success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置喝水提醒成功' : '设置喝水提醒失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setWater failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置喝水提醒失败')
        })
        return
      }
      case 'setMorning': {
        const model = new ProtocolGoodMorningOperate()
        model.switchFlag = true
        model.startHour = 8
        model.startMinute = 0
        model.endHour = 9
        model.endMinute = 0
        model.repeat.push(true, true, true, true, true, true, true)
        const encoded = new util.TextEncoder().encodeInto('早上好')
        const content = new collections.Uint8Array(encoded.length)
        for (let i: number = 0; i < encoded.length; i++) {
          content[i] = encoded[i]
        }
        model.content.push(content)
        CreekManager.instance.setMorning(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMorning success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置早安问候成功' : '设置早安问候失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMorning failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置早安问候失败')
        })
        return
      }
      case 'setMedicineRemind': {
        const model = new ProtocolMedicineRemindOperate()
        model.operate = OperateType.SET
        model.switchFlag = true
        model.startHour = 8
        model.startMinute = 0
        model.endHour = 20
        model.endMinute = 0
        model.repeat.push(true, true, true, true, true, true, true)
        model.interval = 5
        CreekManager.instance.setMedicineRemind(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setMedicineRemind success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置用药提醒成功' : '设置用药提醒失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMedicineRemind failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置用药提醒失败')
        })
        return
      }
      case 'setVolumeAdjust': {
        const model = new ProtocolVolumeAdjustOperate()
        model.operate = OperateType.SET
        model.ringtoneVolume = 60
        CreekManager.instance.setVolumeAdjust(model, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setVolumeAdjust success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置音量成功' : '设置音量失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setVolumeAdjust failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置音量失败')
        })
        return
      }
      case CommandTypes.BLUETOOTH_STATUS:
        CreekManager.instance.bluetoothStatus((data: ProtocolConnectStatusInquireReply): void => {
          CreekLogger.info('CreekHost', `bluetoothStatus success: %{public}s`, formatGetResponse(data))
          ToastUtil.show('bluetoothStatus 成功')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `bluetoothStatus failed: ${code}, %{public}s`, message)
          ToastUtil.show('bluetoothStatus 失败')
        })
        return
      case CommandTypes.FIRMWARE_RECONNECT: {
        const operate = new ProtocolConnectStatusOperate()
        operate.reconnectOperate = true
        CreekManager.instance.firmwareReconnect(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `firmwareReconnect success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? 'firmwareReconnect 成功' : 'firmwareReconnect 失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `firmwareReconnect failed: ${code}, %{public}s`, message)
          ToastUtil.show('firmwareReconnect 失败')
        })
        return
      }
      case 'externalConnect':
        this.externalConnectId = this.boundDevice?.device?.id ?? this.boundDevice?.macAddress ?? ''
        this.showExternalConnectDialog = true
        return
      case 'setAfServer': {
        const operate = new ProtocolCustomYuwellAfOperate()
        operate.operate = OperateType.SET
        operate.afSwitch = SwitchType.SWITCH_ON
        CreekManager.instance.setAfServer(operate, (ok: boolean): void => {
          CreekLogger.info('CreekHost', `setAfServer success: %{public}s`, `${ok}`)
          ToastUtil.show(ok ? '设置房颤服务成功' : '设置房颤服务失败')
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setAfServer failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置房颤服务失败')
        })
        return
      }
      default:
        CreekLogger.info('CreekHost', 'unknown direct command: %{public}s', type)
    }
  }

  /** 按关键字过滤命令 */
  private filteredCommands(): GetCommandItem[] {
    const key = this.keyword.trim().toLowerCase()
    if (key.length === 0) {
      return this.commands
    }
    return this.commands.filter((item: GetCommandItem): boolean => {
      return item.title.toLowerCase().includes(key)
    })
  }

  /** 命令项点击拦截：未连接时只提示，externalConnect 用于建立连接故放行 */
  private onCommandItemClick(item: GetCommandItem): void {
    if (!this.isConnected && item.type !== 'externalConnect') {
      ToastUtil.show('先连接设备再试')
      return
    }
    this.openGetDetail(item)
  }

  @Builder
  CommandListItem(item: GetCommandItem) {
    Text(item.title)
      .fontSize(18)
      .padding(16)
      .width('100%')
      .backgroundColor(ColorUtils.WHITE)
      .borderRadius(12)
      .onClick(() => this.onCommandItemClick(item))
  }

  @Builder
  CommandListMask() {
    if (!this.isConnected) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(ColorUtils.MASK_WHITE_AA)
        .hitTestBehavior(HitTestMode.None)
    }
  }

  /** 外部连接设备 ID 输入弹窗 */
  @Builder
  ExternalConnectDialog() {
    Column() {
      Column() {
        Text('外部连接设备')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)
        Text('输入设备 ID 或 MAC，连接状态通过回调返回')
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .alignSelf(ItemAlign.Start)
          .margin({ top: 6 })
        TextInput({ text: this.externalConnectId, placeholder: '设备 ID / MAC' })
          .width('100%')
          .margin({ top: 14 })
          .onChange((value: string): void => {
            this.externalConnectId = value
          })
        Row() {
          Button('取消')
            .layoutWeight(1)
            .onClick(() => {
              this.showExternalConnectDialog = false
            })
          Button('连接')
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              const id: string = this.externalConnectId.trim()
              this.showExternalConnectDialog = false
              if (id.length === 0) {
                ToastUtil.show('请输入设备 ID')
                return
              }
              CreekLogger.info('CreekHost', `externalConnect id: %{public}s`, id)
              CreekManager.instance.externalConnect(id, (connected: boolean): void => {
                CreekLogger.info('CreekHost', `externalConnect state: %{public}s`, `${connected}`)
                ToastUtil.show(connected ? '外部连接成功' : '外部连接断开')
              })
            })
        }
        .width('100%')
        .margin({ top: 18 })
      }
      .width('86%')
      .padding(20)
      .backgroundColor(ColorUtils.WHITE)
      .borderRadius(16)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(ColorUtils.OVERLAY_MASK)
    .onClick(() => {
      this.showExternalConnectDialog = false
    })
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Text('Creek Tool')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .layoutWeight(1)
            .padding({ left: 4, bottom: 16 })
          Stack() {
            SymbolGlyph($r('sys.symbol.device_2'))
              .fontSize(22)
              .fontColor([ColorUtils.BLACK])
          }
          .width(34)
          .height(34)
          .margin({ bottom: 16, right: 4 })
          .onClick((): void => {
            this.pathStack.pushPath({ name: 'DeviceManagementPage' })
          })
        }
        .width('100%')

        Row() {
          Text(' Devices').fontSize(20).fontColor(ColorUtils.WHITE).layoutWeight(1)
          Circle()
            .width(10)
            .height(10)
            .fill(this.isConnected ? ColorUtils.STATE_CONNECTED : ColorUtils.STATE_DISCONNECTED)
            .margin({ right: 10 })
          Column() {
            Text(this.boundDevice === null
              ? '未连接设备'
              : (this.boundDevice.device?.name ?? this.boundDevice.macAddress ?? '已绑定设备'))
              .fontSize(18)
              .fontColor(ColorUtils.WHITE)
            Text(this.boundDevice === null ? '' : (this.boundDevice.macAddress ?? ''))
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_ON_DARK_SECONDARY)
              .margin({ top: 4 })
            Text(this.boundDevice === null ? '' : (this.boundDevice.device?.id ?? ''))
              .fontSize(10)
              .fontColor(ColorUtils.TEXT_ON_DARK_SECONDARY)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%')
        .padding(10)
        .backgroundColor(ColorUtils.HEADER_DARK)
        .borderRadius(10)
        .hitTestBehavior(HitTestMode.Block)
        .onClick(() => this.goScan())

        TextInput({ placeholder: '搜索功能名称' })
          .width('100%')
          .margin({ top: 10, bottom: 5 })
          .onChange((value: string): void => {
            this.keyword = value
          })

        Stack() {
          List() {
            ForEach(this.filteredCommands(), (item: GetCommandItem): void => {
              ListItem() {
                this.CommandListItem(item)
              }.margin({ bottom: 5 })
            }, (item: GetCommandItem): string => item.title)
          }
          .width('100%')
          .height('100%')

          this.CommandListMask()
        }
        .width('100%')
        .layoutWeight(1)
        .margin({ top: 10 })
      }
      .width('100%')
      .height('100%')
      .padding({
        left: 16,
        right: 16,
        top: 8,
        bottom: 8
      })

      if (this.showExternalConnectDialog) {
        this.ExternalConnectDialog()
      }
    }
    .width('100%')
    .height('100%')
  }
}
