import {
  CommandTypes,
  CreekLogger,
  CreekManager,
  formatGetResponse,
  HealthMonitorMode,
  HealthType,
  MotionRecognitionListenEventModel,
  OperateType,
  ProtocolHealthMonitorInquireReply,
  ProtocolHealthMonitorOperate,
  ProtocolIrCalibrationButtonInquireReply,
  ProtocolIrCalibrationButtonOperate,
  ProtocolRemindMarkSwitchOperate,
  ProtocolRemindSwitchInquireReply,
  ProtocolRingRemindMarkOperate,
  RingAlarmVibrateListenEventModel,
  RingGoalStatus,
  RingRemindEventType,
  RingReminderListenEventModel,
  RingRemindType,
  SdkEvent,
  SdkEventListener,
  SwitchType
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Component
struct ReminderSwitchRow {
  @Prop title: string = ''
  @Prop subtitle: string = ''
  @Prop checked: boolean = false
  @Prop switchEnabled: boolean = true
  private onChanged: (value: boolean) => void = (): void => {}

  build() {
    Row() {
      Column() {
        Text(this.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 2 })
        }
      }
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.checked })
        .width(46)
        .height(26)
        .enabled(this.switchEnabled)
        .onChange((isOn: boolean): void => {
          this.onChanged(isOn)
        })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(12)
  }
}

@Component
export default struct RingReminderPage {
  @State private goalAchievedOn: boolean = false
  @State private lowPowerOn: boolean = false
  @State private chargerFullOn: boolean = false
  @State private findRingLedOn: boolean = false
  @State private ntcTemperatureHighOn: boolean = false
  @State private heartRateHighOn: boolean = false
  @State private heartRateLowOn: boolean = false
  @State private sedentaryRemindOn: boolean = false
  @State private highStressOn: boolean = false
  @State private lowSpo2On: boolean = false
  @State private afAbnormalOn: boolean = false
  @State private edaHighStressOn: boolean = false
  @State private afMonitorOn: boolean = false
  @State private irCalibrationSwitchOn: boolean = false
  @State private querying: boolean = false
  @State private sending: boolean = false
  @State private statusText: string = '等待查询设备开关状态'
  @State private replyText: string = '暂无查询数据'
  @State private ringReminderText: string = ''
  @State private motionRecognitionText: string = ''
  @State private ringAlarmText: string = ''

  private readonly sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.method === CommandTypes.SDK_EVENT_RING_REMINDER_LISTEN) {
      const model = event.model as RingReminderListenEventModel | null
      if (model !== null) {
        this.ringReminderText = this.formatRingReminder(model.data)
        ToastUtil.show(this.ringReminderText, 3000)
      } else {
        this.ringReminderText = event.text
      }
      return
    }
    if (event.method === CommandTypes.SDK_EVENT_MOTION_RECOGNITION_LISTEN) {
      const model = event.model as MotionRecognitionListenEventModel | null
      this.motionRecognitionText = model !== null ? model.toString() : event.text
      return
    }
    if (event.method === CommandTypes.SDK_EVENT_RING_ALARM_VIBRATE_LISTEN) {
      const model = event.model as RingAlarmVibrateListenEventModel | null
      this.ringAlarmText = model !== null ? model.toString() : event.text
    }
  }

  aboutToAppear(): void {
    CreekManager.instance.onSdkEvent(this.sdkListener)
    this.queryAll()
  }

  aboutToDisappear(): void {
    CreekManager.instance.offSdkEvent(this.sdkListener)
  }

  private toSwitchType(value: boolean): number {
    return value ? SwitchType.SWITCH_ON : SwitchType.SWITCH_OFF
  }

  private fieldValue(text: string, field: string): string {
    const prefix = `${field}: `
    const lines = text.split('\n')
    for (const line of lines) {
      const trimmed = line.trim()
      if (trimmed.startsWith(prefix)) {
        return trimmed.substring(prefix.length).trim()
      }
    }
    return ''
  }

  private switchOn(text: string, field: string): boolean {
    return this.fieldValue(text, field) === 'SWITCH_ON'
  }

  private pad2(value: number): string {
    return value < 10 ? `0${value}` : `${value}`
  }

  private ringRemindEventName(value: number): string {
    switch (value) {
      case RingRemindEventType.STEP_GOAL: return '步数目标达成状态'
      case RingRemindEventType.KCAL_GOAL: return '卡路里目标达成状态'
      case RingRemindEventType.ACTIVE_TIME: return '活跃时长目标达成状态'
      case RingRemindEventType.STAND_TIME: return '站立时长目标达成状态'
      case RingRemindEventType.DIS_TIME: return '距离目标达成状态'
      case RingRemindEventType.EXERCISE_TIME: return '锻炼时长目标达成状态'
      case RingRemindEventType.HIGH_HEART_RATE: return '高心率提醒'
      case RingRemindEventType.LOW_HEART_RATE: return '低心率提醒'
      case RingRemindEventType.LOW_POWER: return '低电量提醒'
      case RingRemindEventType.NTC_HIGH_TEMPERATURE: return 'NTC温度过高提醒'
      case RingRemindEventType.NTC_LOW_TEMPERATURE: return 'NTC温度过低提醒'
      case RingRemindEventType.HRV_MEASURE_FAILED: return 'HRV测量失败提醒'
      case RingRemindEventType.STRESS_MEASURE_FAILED: return '压力测量失败提醒'
      case RingRemindEventType.RESPIRATORY_MEASURE_FAILED: return '呼吸率测量失败提醒'
      case RingRemindEventType.CHARGE_FULL: return '充电满提醒'
      case RingRemindEventType.SYS_POWEROFF: return '关机提醒标记'
      case RingRemindEventType.IS_AF: return '疑似房颤提醒标记'
      case RingRemindEventType.SEDENTARY_REMIND: return '久坐提醒'
      case RingRemindEventType.HIGH_STRESS: return '压力过高提醒'
      case RingRemindEventType.LOW_SPO2: return '血氧过低提醒'
      case RingRemindEventType.CORE_HIGH_TEMPERATURE: return '核心体温过高提醒'
      case RingRemindEventType.CORE_LOW_TEMPERATURE: return '核心体温过低提醒'
      case RingRemindEventType.EDA_HIGH_STRESS: return 'EDA压力过高提醒'
      case RingRemindEventType.WEAR_REMIND: return '未佩戴第一次提醒(15分钟)'
      case RingRemindEventType.SMART_ALARM: return '智能闹钟'
      default: return `${value}`
    }
  }

  private ringRemindTypeName(value: number): string {
    switch (value) {
      case RingRemindType.RING_REMIND_TYPE_ALERT: return '弹窗通知'
      case RingRemindType.RING_REMIND_TYPE_SILENT: return '静默执行'
      default: return `${value}`
    }
  }

  private ringGoalStatusName(value: number): string {
    switch (value) {
      case RingGoalStatus.GOAL_NOT_ACHIEVED: return '未达成'
      case RingGoalStatus.GOAL_ACHIEVED: return '已达成'
      case RingGoalStatus.EVENT_INVAlID: return '事件无效'
      default: return `${value}`
    }
  }

  private isGoalEvent(value: number): boolean {
    switch (value) {
      case RingRemindEventType.STEP_GOAL:
      case RingRemindEventType.KCAL_GOAL:
      case RingRemindEventType.ACTIVE_TIME:
      case RingRemindEventType.STAND_TIME:
      case RingRemindEventType.DIS_TIME:
      case RingRemindEventType.LOW_POWER:
      case RingRemindEventType.HIGH_HEART_RATE:
      case RingRemindEventType.LOW_HEART_RATE:
      case RingRemindEventType.EXERCISE_TIME:
      case RingRemindEventType.WEAR_REMIND:
      case RingRemindEventType.SMART_ALARM:
        return true
      default:
        return false
    }
  }

  private formatRingReminder(data: ProtocolRingRemindMarkOperate): string {
    const eventName = this.ringRemindEventName(data.eventId)
    const remindTypeName = this.ringRemindTypeName(data.remindType)
    const time = data.eventTime
    let timeText = '-'
    if (time !== undefined && (time.year !== 0 || time.month !== 0 || time.day !== 0)) {
      timeText = `${time.year}-${this.pad2(time.month)}-${this.pad2(time.day)} ` +
        `${this.pad2(time.hour)}:${this.pad2(time.minute)}:${this.pad2(time.second)}`
    }
    const currentValueText = data.currentValue === 0 ? '-' : `${data.currentValue}`
    const rangeText = data.eventValueMin !== 0 && data.eventValueMax !== 0
      ? `${data.eventValueMin}~${data.eventValueMax}`
      : '-'
    const goalStatusText = data.eventValue === 0 ? '-' : this.ringGoalStatusName(data.eventValue)
    if (this.isGoalEvent(data.eventId)) {
      return `触发：${eventName}\n方式：${remindTypeName}\n状态：${goalStatusText}\n时间：${timeText}`
    }
    return `触发：${eventName}\n方式：${remindTypeName}\n当前值：${currentValueText}\n范围：${rangeText}\n时间：${timeText}`
  }

  /** 页面加载时同时查询三类开关 */
  private queryAll(): void {
    this.queryReminderSwitch()
    this.queryAfMonitor()
    this.queryIrCalibration()
  }

  /** 查询房颤自动测量开关 */
  private queryAfMonitor(): void {
    const operate = new ProtocolHealthMonitorOperate()
    operate.operate = OperateType.INQUIRE
    operate.healthType = HealthType.ATRIAL_FIBRILLATION
    operate.defaultMode = HealthMonitorMode.AUTO
    CreekManager.instance.getHealthyMonitor(operate, (data: ProtocolHealthMonitorInquireReply): void => {
      const text: string = formatGetResponse(data)
      this.afMonitorOn = this.fieldValue(text, 'defaultMode') === 'AUTO'
    }, (code: number, message: string): void => {
      CreekLogger.error('RingReminderPage', `getHealthyMonitor failed: ${code}, %{public}s`, message)
    })
  }

  /** 查询红外校准按钮开关 */
  private queryIrCalibration(): void {
    const operate = new ProtocolIrCalibrationButtonOperate()
    operate.operate = OperateType.INQUIRE
    CreekManager.instance.getIrCalibrationButton(operate, (data: ProtocolIrCalibrationButtonInquireReply): void => {
      const text: string = formatGetResponse(data)
      this.irCalibrationSwitchOn = this.switchOn(text, 'irCalibrationSwitch')
    }, (code: number, message: string): void => {
      CreekLogger.error('RingReminderPage', `getIrCalibrationButton failed: ${code}, %{public}s`, message)
    })
  }

  /** 只查询戒指提醒开关协议 */
  private queryReminderSwitch(): void {
    this.querying = true
    this.statusText = '正在查询设备开关状态...'
    CreekManager.instance.getWatchReminderWitch((data: ProtocolRemindSwitchInquireReply): void => {
      const text: string = formatGetResponse(data)
      this.querying = false
      this.replyText = text
      this.goalAchievedOn = this.switchOn(text, 'goalAchievedSwitch')
      this.lowPowerOn = this.switchOn(text, 'lowPowerSwitch')
      this.chargerFullOn = this.switchOn(text, 'chargerFullSwitch')
      this.findRingLedOn = this.switchOn(text, 'findRingLedSwitch')
      this.ntcTemperatureHighOn = this.switchOn(text, 'ntctemperatureHighSwitch')
      this.heartRateHighOn = this.switchOn(text, 'heartRateHighSwitch')
      this.heartRateLowOn = this.switchOn(text, 'heartRateLowSwitch')
      this.sedentaryRemindOn = this.switchOn(text, 'sedentaryRemindSwitch')
      this.highStressOn = this.switchOn(text, 'highStressSwitch')
      this.lowSpo2On = this.switchOn(text, 'lowSpo2Switch')
      this.afAbnormalOn = this.switchOn(text, 'afAbnormalSwitch')
      this.edaHighStressOn = this.switchOn(text, 'edaHighStressSwitch')
      this.statusText = '查询成功'
      ToastUtil.success('查询戒指提醒开关成功')
    }, (code: number, message: string): void => {
      this.querying = false
      this.statusText = `查询失败(${code}): ${message}`
      CreekLogger.error('RingReminderPage', `getWatchReminderWitch failed: ${code}, %{public}s`, message)
      ToastUtil.failure('查询戒指提醒开关失败')
    })
  }

  /** 同步设置全部 12 个戒指提醒开关 */
  private applyReminderSwitch(): void {
    if (this.sending) {
      return
    }
    this.sending = true
    this.statusText = '正在设置设备开关状态...'
    const operate = new ProtocolRemindMarkSwitchOperate()
    operate.operate = OperateType.SET
    operate.goalAchievedSwitch = this.toSwitchType(this.goalAchievedOn)
    operate.lowPowerSwitch = this.toSwitchType(this.lowPowerOn)
    operate.chargerFullSwitch = this.toSwitchType(this.chargerFullOn)
    operate.findRingLedSwitch = this.toSwitchType(this.findRingLedOn)
    operate.ntctemperatureHighSwitch = this.toSwitchType(this.ntcTemperatureHighOn)
    operate.heartRateHighSwitch = this.toSwitchType(this.heartRateHighOn)
    operate.heartRateLowSwitch = this.toSwitchType(this.heartRateLowOn)
    operate.sedentaryRemindSwitch = this.toSwitchType(this.sedentaryRemindOn)
    operate.highStressSwitch = this.toSwitchType(this.highStressOn)
    operate.lowSpo2Switch = this.toSwitchType(this.lowSpo2On)
    operate.afAbnormalSwitch = this.toSwitchType(this.afAbnormalOn)
    operate.edaHighStressSwitch = this.toSwitchType(this.edaHighStressOn)
    CreekManager.instance.setWatchReminderWitch(operate, (ok: boolean): void => {
      this.sending = false
      this.statusText = ok ? '设置成功' : '设置失败'
      if (ok) {
        ToastUtil.success('设置戒指提醒开关成功')
      } else {
        ToastUtil.failure('设置戒指提醒开关失败')
      }
    }, (code: number, message: string): void => {
      this.sending = false
      this.statusText = `设置失败(${code}): ${message}`
      CreekLogger.error('RingReminderPage', `setWatchReminderWitch failed: ${code}, %{public}s`, message)
      ToastUtil.failure('设置戒指提醒开关失败')
    })
  }

  /** 设置房颤自动测量开关 */
  private applyAfMonitor(value: boolean): void {
    this.afMonitorOn = value
    const operate = new ProtocolHealthMonitorOperate()
    operate.operate = OperateType.SET
    operate.healthType = HealthType.ATRIAL_FIBRILLATION
    operate.defaultMode = value ? HealthMonitorMode.AUTO : HealthMonitorMode.MANUAL
    CreekManager.instance.setHealthyMonitor(operate, (ok: boolean): void => {
      this.statusText = ok ? '房颤自动测量设置成功' : '房颤自动测量设置失败'
      ToastUtil.show(this.statusText)
    }, (code: number, message: string): void => {
      this.afMonitorOn = !value
      this.statusText = `房颤自动测量设置失败(${code}): ${message}`
      CreekLogger.error('RingReminderPage', `setHealthyMonitor failed: ${code}, %{public}s`, message)
      ToastUtil.failure(this.statusText)
    })
  }

  /** 设置红外校准按钮开关 */
  private applyIrCalibration(value: boolean): void {
    this.irCalibrationSwitchOn = value
    const operate = new ProtocolIrCalibrationButtonOperate()
    operate.operate = OperateType.SET
    operate.irCalibrationSwitch = this.toSwitchType(value)
    CreekManager.instance.setIrCalibrationButton(operate, (ok: boolean): void => {
      this.statusText = ok ? '红外校准按钮设置成功' : '红外校准按钮设置失败'
      ToastUtil.show(this.statusText)
    }, (code: number, message: string): void => {
      this.irCalibrationSwitchOn = !value
      this.statusText = `红外校准按钮设置失败(${code}): ${message}`
      CreekLogger.error('RingReminderPage', `setIrCalibrationButton failed: ${code}, %{public}s`, message)
      ToastUtil.failure(this.statusText)
    })
  }

  private updateSwitch(setter: (value: boolean) => void, value: boolean): void {
    setter(value)
    this.applyReminderSwitch()
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('戒指提醒开关')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(ColorUtils.WHITE)
          Text(this.statusText)
            .fontSize(12)
            .fontColor('#D9E8FF')
            .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('刷新')
          .fontSize(13)
          .height(34)
          .enabled(!this.querying && !this.sending)
          .backgroundColor('#66FFFFFF')
          .fontColor(ColorUtils.WHITE)
          .onClick((): void => this.queryAll())
      }
      .width('100%')
      .padding(16)
      .borderRadius(14)
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column({ space: 12 }) {
          Column() {
            Text('设备功能开关')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })
            Column({ space: 8 }) {
              ReminderSwitchRow({
                title: '房颤自动测量开关',
                subtitle: '自动检测房颤并上报异常提醒',
                checked: this.afMonitorOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.applyAfMonitor(value)
              })
              ReminderSwitchRow({
                title: '红外校准的校准按钮',
                subtitle: '开启设备红外校准按钮',
                checked: this.irCalibrationSwitchOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.applyIrCalibration(value)
              })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('目标与状态提醒')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })
            Column({ space: 8 }) {
              ReminderSwitchRow({
                title: '目标达成提醒',
                subtitle: '达成运动目标后提醒',
                checked: this.goalAchievedOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.goalAchievedOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '低电量提醒',
                subtitle: '戒指电量不足时提醒',
                checked: this.lowPowerOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.lowPowerOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '充电满提醒',
                subtitle: '戒指充电完成时提醒',
                checked: this.chargerFullOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.chargerFullOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '寻找戒指闪灯',
                subtitle: '寻找戒指时通过闪灯提示',
                checked: this.findRingLedOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.findRingLedOn = v
                }, value)
              })
            }
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('健康异常提醒')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })
            Column({ space: 8 }) {
              ReminderSwitchRow({
                title: 'NTC 温度过高提醒',
                checked: this.ntcTemperatureHighOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.ntcTemperatureHighOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '心率过高提醒',
                checked: this.heartRateHighOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.heartRateHighOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '心率过低提醒',
                checked: this.heartRateLowOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.heartRateLowOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '久坐提醒',
                checked: this.sedentaryRemindOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.sedentaryRemindOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '压力过高提醒',
                checked: this.highStressOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.highStressOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: '血氧过低提醒',
                checked: this.lowSpo2On,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.lowSpo2On = v
                }, value)
              })
              ReminderSwitchRow({
                title: '房颤异常提醒',
                checked: this.afAbnormalOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.afAbnormalOn = v
                }, value)
              })
              ReminderSwitchRow({
                title: 'EDA 压力过高提醒',
                checked: this.edaHighStressOn,
                switchEnabled: !this.querying,
                onChanged: (value: boolean): void => this.updateSwitch((v: boolean): void => {
                  this.edaHighStressOn = v
                }, value)
              })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('查询原始回包')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Text(this.replyText)
                .fontSize(12)
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .fontFamily('monospace')
                .width('100%')
                .textAlign(TextAlign.Start)
                .copyOption(CopyOptions.LocalDevice)
            }
            .height(140)
            .scrollBar(BarState.Auto)
            .align(Alignment.TopStart)
            .width('100%')
            .padding(12)
            .borderRadius(8)
            .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('戒指提醒监听')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.DANGER_RED)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Text(this.ringReminderText.length > 0 ? this.ringReminderText : '暂无戒指提醒事件')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .width('100%')
                .textAlign(TextAlign.Start)
                .copyOption(CopyOptions.LocalDevice)
            }
            .height(130)
            .scrollBar(BarState.Auto)
            .align(Alignment.TopStart)
            .width('100%')
            .padding(12)
            .borderRadius(8)
            .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('运动识别通知')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ColorUtils.PRIMARY_BLUE)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Text(this.motionRecognitionText.length > 0 ? this.motionRecognitionText : '暂无运动识别通知')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .width('100%')
                .textAlign(TextAlign.Start)
                .copyOption(CopyOptions.LocalDevice)
            }
            .height(110)
            .scrollBar(BarState.Auto)
            .align(Alignment.TopStart)
            .width('100%')
            .padding(12)
            .borderRadius(8)
            .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)

          Column() {
            Text('闹钟提醒通知')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#7B1FA2')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Scroll() {
              Text(this.ringAlarmText.length > 0 ? this.ringAlarmText : '暂无闹钟提醒通知')
                .fontSize(13)
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .width('100%')
                .textAlign(TextAlign.Start)
                .copyOption(CopyOptions.LocalDevice)
            }
            .height(110)
            .scrollBar(BarState.Auto)
            .align(Alignment.TopStart)
            .width('100%')
            .padding(12)
            .borderRadius(8)
            .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
      .margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .padding(12)
    .padding({ bottom: 24 })
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
