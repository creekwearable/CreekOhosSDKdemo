import { ColorUtils } from '../utils/ColorUtils';
import { ToastUtil } from '../utils/ToastUtil';
import { collections } from '@kit.ArkTS';
import {
  CreekLogger,
  CreekManager,
  CalendarItem,
  GetCommandItem,
  GeobinOperateType,
  HealthType,
  OperateType,
  OperateCourseListType,
  Language,
  MusicStatus,
  ProtocolCalendarOperate,
  ProtocolCallSwitch,
  ProtocolDisturbOperate,
  ProtocolDisturbSwitchOperate,
  ProtocolEmergencyContactsItem,
  ProtocolEmergencyContactsOperate,
  ProtocolExerciseCourseListOperate,
  ProtocolFindPhoneWatchOperate,
  ProtocolFrequentContactsItem,
  ProtocolFrequentContactsOperate,
  ProtocolFocusModeOperate,
  ProtocolFocusSleepMode,
  ProtocolGeobinOperate,
  ProtocolHealthMonitorAutoAdjust,
  ProtocolHealthMonitorOperate,
  ProtocolLanguageOperate,
  ProtocolMusicControlOperate,
  ProtocolScreenBrightnessOperate,
  ProtocolStandingRemindOperate,
  ProtocolStandingRemindSet,
  ProtocolWorldTimeItem,
  ProtocolWorldTimeOperate,
  RepeatCalendarDate,
  RepeatCalendarTime,
  ScanDevice,
  SwitchType,
  SyncServerType
} from 'mylibrary';
import { GetDetailParam } from './GetDetailPage';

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
  'setTime', 'bindDevice', 'unbind', 'setWatchDial', 'delWatchDial', 'setLanguage',
  'setDisturb', 'setNewDisturb', 'setContacts', 'setContactsSos', 'setCall', 'setHealthyMonitor', 'setWorldTime',
  'setStanding',
  'setFocus', 'setScreen', 'setCalendar', 'setMusic', 'setDBUser', 'updateDBUploadStatus', 'delCourse', 'delGeo',
  'findPhoneWatch'
]

@Component
export default struct HomeContent {
  @Prop isConnected: boolean = false
  @Link boundDevice: ScanDevice | null
  @Link keyword: string
  @Link pathStack: NavPathStack
  private commands: GetCommandItem[] = [
    { title: '手势控制', type: 'GestureControlPage' },
    { title: '小澈后台管理OTA文件', type: 'OtaUpdateServicePage' },
    { title: '获取设备状态', type: 'deviceStatus' },
    { title: 'command', type: 'CommandPage' },
    { title: '获取设备信息', type: 'deviceInfo' },
    { title: '获取用户信息', type: 'userInfo' },
    { title: '设置用户信息', type: 'UserInfoDataPage' },
    { title: '查询时间', type: 'time' },
    { title: '设置时间', type: 'setTime' },
    { title: '上传OTA', type: 'OtaPage' },
    { title: '超级通知', type: 'SuperNotifiPage' },
    { title: '训练负载', type: 'TrainingLoadPage' },
    { title: '获取喝水助手', type: 'waterAssistant' },
    { title: '设置闹钟', type: 'AlarmPage' },
    { title: '有氧适能', type: 'CardioFitnessPage' },
    { title: '绑定设备', type: 'bindDevice' },
    { title: '解绑', type: 'unbind' },
    { title: '同步健康数据', type: 'SyncPage' },
    { title: '获取表盘', type: 'watchDial' },
    { title: '表盘设置', type: 'DialSettingPage' },
    { title: '获取功能表', type: 'table' },
    { title: '获取语言', type: 'language' },
    { title: '设置语言', type: 'setLanguage' },
    { title: '获取闹钟', type: 'alarms' },
    { title: '获取勿扰模式', type: 'disturb' },
    { title: '设置勿扰模式', type: 'setDisturb' },
    { title: '获取新勿扰模式', type: 'newDisturb' },
    { title: '设置新勿扰模式', type: 'setNewDisturb' },
    { title: '联系人测试页', type: 'ContactPage' },
    { title: '获取联系人', type: 'contacts' },
    { title: '设置联系人', type: 'setContacts' },
    { title: '获取 SOS 联系人', type: 'contactsSos' },
    { title: '设置 SOS 联系人', type: 'setContactsSos' },
    { title: '设置消息', type: 'MessagePage' },
    { title: '获取通话', type: 'call' },
    { title: '设置通话', type: 'setCall' },
    { title: '获取健康监测', type: 'getHealthyMonitor' },
    { title: '设置健康监测', type: 'setHealthyMonitor' },
    { title: '获取世界时钟', type: 'worldClock' },
    { title: '设置世界时钟', type: 'setWorldTime' },
    { title: '获取久坐提醒', type: 'stand' },
    { title: '设置久坐提醒', type: 'setStanding' },
    { title: '获取专注模式', type: 'focus' },
    { title: '设置专注模式', type: 'setFocus' },
    { title: '获取屏幕设置', type: 'screen' },
    { title: '设置屏幕', type: 'setScreen' },
    { title: '获取日程', type: 'calendar' },
    { title: '设置日程', type: 'setCalendar' },
    { title: '设置音乐', type: 'setMusic' },
    { title: '获取健康快照', type: 'healthSnapshot' },
    { title: '设置数据库用户ID', type: 'setDBUser' },
    { title: '获取活动数据', type: 'activityData' },
    { title: '获取睡眠数据', type: 'sleepData' },
    { title: '获取心率数据', type: 'heartRateData' },
    { title: '获取压力数据', type: 'stressData' },
    { title: '获取血氧数据', type: 'spoData' },
    { title: '获取 HRV 数据', type: 'hrvData' },
    { title: '获取运动数据', type: 'sportData' },
    { title: '更新上传状态', type: 'updateDBUploadStatus' },
    { title: '拨打电话', type: 'CallPhonePage' },
    { title: '音乐上传', type: 'MusicPage' },
    { title: '运动课程', type: 'SportCoursePage' },
    { title: 'GPX路线', type: 'GeoPage' },
    { title: '运动实况', type: 'SportControlPage' },
    { title: '健康测量', type: 'HealthMeasurePage' },
    { title: '获取点测健康数据', type: 'clickHealthMeasure' },
    { title: '设置点测健康数据', type: 'setClickHealthMeasure' },
    { title: '查询支持的运动类型', type: 'supportSports' },
    { title: '获取课程', type: 'courses' },
    { title: '删除课程', type: 'delCourse' },
    { title: '获取路线', type: 'route' },
    { title: '删除路线', type: 'delGeo' },
    { title: '戒指提醒', type: 'RingReminderPage' },
    { title: 'AI聊天', type: 'AiChatPage' },
    { title: 'AI表盘', type: 'AiDialPage' },
    { title: '表盘列表', type: 'DialListPage' },
    { title: '照片表盘', type: 'PhotoDialPage' },
    { title: '视频表盘', type: 'VideoDialPage' },
    { title: '寻找手表', type: 'findPhoneWatch' },
    { title: '心率广播开关', type: 'HrBroadcastSwitchPage' },
    { title: '实时心率监听', type: 'HealthRealtimePage' },
    { title: '日程V2', type: 'CalendarPage' },
    { title: '铃声上传', type: 'RingtonePage' },
    { title: '自定义专注模式', type: 'CustomFocusModePage' },
    { title: '动态调整运动', type: 'SportAdjustPage' },
    { title: 'AI功能配置', type: 'AiFeatureConfigPage' },
    { title: '健康监测获取和设置', type: 'HealthMonitorOperatePage' },
    { title: '获取心率广播开关', type: 'hrBroadcastSwitch' },
    { title: '获取补水助手支持类型', type: 'getSupportTypeHydrateAssistant' },
    { title: '获取用药提醒', type: 'medicineRemind' },
    { title: '获取经期设置', type: 'menstrual' },
    { title: '获取运动调整配置', type: 'sportAdjust' },
    { title: '获取运动智能识别', type: 'sportIdentification' },
    { title: '获取运动排序', type: 'sportSort' },
    { title: '获取运动子项排序', type: 'sportSub' },
    { title: '获取手表方向', type: 'getDirectionWatch' },
    { title: '获取手表传感器', type: 'getSensorWatch' },
    { title: '获取运动记录', type: 'sportRecord' },
    { title: '查询运动详情', type: 'sportDetails' },
    { title: '获取HRV上传状态', type: 'hrvUploadStatus' },
    { title: '获取睡眠上传天数', type: 'sleepUploadDays' },
    { title: '原始数据库查询', type: 'rawQueryDB' }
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
      case 'bindDevice':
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
        item.cityName = stringToBytes('shenzheng')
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
        const operate = new ProtocolScreenBrightnessOperate()
        operate.operate = OperateType.SET
        operate.level = 5
        operate.levelFlag = true
        CreekManager.instance.setScreen(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置屏幕亮度成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setScreen failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置屏幕亮度失败')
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
        item.startDay = 3
        item.startHour = 9
        item.startMinute = 0
        item.endYear = 2026
        item.endMonth = 12
        item.endDay = 3
        item.endHour = 10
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
      case 'setMusic': {
        const operate = new ProtocolMusicControlOperate()
        operate.switchFlag = true
        operate.status = MusicStatus.MUSIC_STATUS_PLAY
        operate.curTime = 0
        operate.totalTime = 60
        operate.volume = 5
        operate.musicName = stringToBytes('hello')
        operate.singerName = stringToBytes('Haha')
        CreekManager.instance.setMusic(operate, (ok: boolean): void => {
          if (ok) {
            ToastUtil.show('设置音乐成功')
          }
        }, (code: number, message: string): void => {
          CreekLogger.error('CreekHost', `setMusic failed: ${code}, %{public}s`, message)
          ToastUtil.show('设置音乐失败')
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

  /** 命令项点击拦截：未连接时只提示，不进入具体功能 */
  private onCommandItemClick(item: GetCommandItem): void {
    if (!this.isConnected) {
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

  build() {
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
  }
}
