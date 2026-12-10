import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import {
  CreekLogger,
  CreekManager,
  formatGetResponse,
  OperateType,
  ProtocolGoalSetting,
  ProtocolPerferences,
  ProtocolPersonalInfo,
  ProtocolUserInfoInquireReply,
  ProtocolUserInfoOperate,
} from 'mylibrary';

@Component
export default struct UserInfoDataPage {
  @State heightText: string = '170'
  @State weightText: string = '65'
  @State gender: number = 0
  @State yearText: string = '1990'
  @State monthText: string = '1'
  @State dayText: string = '1'
  @State unitValues: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  @State unitRows: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
  @State goalValues: number[] = [30, 8, 2000, 10000, 5000, 5]
  @State notifySwitch: boolean = true
  @State notifyType: number = 0
  @State reply: string = ''
  @State saving: boolean = false

  private genderOptions: SelectOption[] = [
    { value: 'Male' }, { value: 'Female' }, { value: 'Other' }
  ]
  private unitLabels: string[] = [
    'Distance', 'Weight', 'Temperature', 'Skin Temperature', 'Time Format', 'Week Start',
    'Calorie', 'Swimming Pool', 'Cycling', 'Walking/Running', 'Stride', 'Height',
    'Altitude', 'Wind Speed', 'Visibility', 'Blood Pressure'
  ]
  private unitOptions: SelectOption[][] = [
    [{ value: 'Invalid' }, { value: 'km' }, { value: 'mi' }],
    [{ value: 'Invalid' }, { value: 'kg' }, { value: 'lb' }, { value: 'stone' }],
    [{ value: 'Invalid' }, { value: '℃' }, { value: '℉' }],
    [{ value: 'Invalid' }, { value: '℃' }, { value: '℉' }],
    [{ value: 'Invalid' }, { value: '24h' }, { value: '12h' }],
    [{ value: 'Monday' }, { value: 'Sunday' }, { value: 'Saturday' }],
    [{ value: 'Invalid' }, { value: 'kcal' }, { value: 'cal' }, { value: 'kJ' }],
    [{ value: 'Invalid' }, { value: 'm' }, { value: 'yd' }],
    [{ value: 'Invalid' }, { value: 'km' }, { value: 'mi' }],
    [{ value: 'Invalid' }, { value: 'km' }, { value: 'mi' }],
    [{ value: 'Invalid' }, { value: 'cm' }, { value: 'inch' }],
    [{ value: 'Invalid' }, { value: 'cm' }, { value: 'ft' }],
    [{ value: 'Invalid' }, { value: 'm' }, { value: 'ft' }],
    [{ value: 'Invalid' }, { value: 'm/s' }, { value: 'km/h' }],
    [{ value: 'Invalid' }, { value: 'm' }, { value: 'km' }, { value: 'mi' }],
    [{ value: 'Invalid' }, { value: 'mmHg' }, { value: 'kPa' }]
  ]
  private goalLabels: string[] = [
    'Exercise Minutes', 'Standing Hours', 'Calorie Goal', 'Steps Goal', 'Distance Goal', 'Workout Days'
  ]
  private goalUnits: string[] = ['min', 'hours', 'kcal', 'steps', 'm', 'days']
  private notifyOptions: SelectOption[] = [
    { value: 'Allow' }, { value: 'Silent' }, { value: 'Close' }
  ]

  private toast(message: string): void {
    ToastUtil.show(message)
  }

  private toInt(value: string, fallback: number): number {
    const parsed = Number(value)
    return Number.isFinite(parsed) ? Math.trunc(parsed) : fallback
  }

  private toDouble(value: string, fallback: number): number {
    const parsed = Number(value)
    return Number.isFinite(parsed) ? parsed : fallback
  }

  private setUnitValue(index: number, value: number): void {
    const next = this.unitValues.slice()
    next[index] = value
    this.unitValues = next
    this.unitRows = this.unitRows.slice()
  }

  /** 当前单位显示的文本 */
  private unitOptionText(index: number): string {
    const options = this.unitOptions[index]
    const value = this.unitValues[index]
    if (value >= 0 && value < options.length) {
      return `${options[value].value}`
    }
    return 'Invalid'
  }

  /** 弹出单位选择器 */
  private showUnitPicker(index: number): void {
    const options: string[] = []
    for (const option of this.unitOptions[index]) {
      options.push(`${option.value}`)
    }
    const selected = this.unitValues[index] >= 0 && this.unitValues[index] < options.length
      ? this.unitValues[index]
      : 0
    TextPickerDialog.show({
      range: options,
      selected: selected,
      onAccept: (result: TextPickerResult): void => {
        const value = result.index as number
        this.setUnitValue(index, value)
      }
    })
  }

  private setGoalValue(index: number, value: number): void {
    const next = this.goalValues.slice()
    next[index] = value
    this.goalValues = next
  }

  /** 保存用户信息 */
  private saveUserInfo(): void {
    if (this.saving) {
      return
    }
    this.saving = true
    LoadingUtil.show()
    try {
      const personal = new ProtocolPersonalInfo()
      personal.height = this.toInt(this.heightText, 170)
      personal.weight = Math.round(this.toDouble(this.weightText, 65) * 100)
      personal.gender = this.gender
      personal.year = this.toInt(this.yearText, 1990)
      personal.month = this.toInt(this.monthText, 1)
      personal.day = this.toInt(this.dayText, 1)

      const preferences = new ProtocolPerferences()
      preferences.distUnit = this.unitValues[0]
      preferences.weightUnit = this.unitValues[1]
      preferences.airTempUnit = this.unitValues[2]
      preferences.skinTempUnit = this.unitValues[3]
      preferences.is12hourFormat = this.unitValues[4]
      preferences.weekStartDay = this.unitValues[5]
      preferences.calorieUnit = this.unitValues[6]
      preferences.swimPoolUnit = this.unitValues[7]
      preferences.cyclingUnit = this.unitValues[8]
      preferences.walkingRunningUnit = this.unitValues[9]
      preferences.strideUnit = this.unitValues[10]
      preferences.heightUnit = this.unitValues[11]
      preferences.altitudeUnit = this.unitValues[12]
      preferences.windSpeedUnit = this.unitValues[13]
      preferences.visibilityUnit = this.unitValues[14]
      preferences.bloodPressureUnit = this.unitValues[15] <= 2 ? this.unitValues[15] : 0

      const goal = new ProtocolGoalSetting()
      goal.exerciseMin = this.goalValues[0]
      goal.standingHour = this.goalValues[1]
      goal.kcal = this.goalValues[2]
      goal.steps = this.goalValues[3]
      goal.distance = this.goalValues[4]
      goal.workoutDay = this.goalValues[5]
      goal.notifySwitchFlag = this.notifySwitch
      goal.notifyFlag = this.notifyType

      const model = new ProtocolUserInfoInquireReply()
      model.operate = OperateType.SET
      model.personalInfo = personal
      model.perferences = preferences
      model.goalSetting = goal

      CreekManager.instance.setUserInfo(new Uint8Array(model.encodeBuffer()), (ok: boolean): void => {
        this.saving = false
        LoadingUtil.hide()
        this.toast(ok ? '用户信息设置成功' : '用户信息设置失败')
      }, (code: number, message: string): void => {
        this.saving = false
        LoadingUtil.hide()
        CreekLogger.error('UserInfoDataPage', `set failed: ${code}, %{public}s`, message)
        this.toast(`用户信息设置失败: ${message}`)
      })
    } catch (error) {
      this.saving = false
      LoadingUtil.hide()
      CreekLogger.error('UserInfoDataPage', `save failed: %{public}s`, `${error}`)
      this.toast('用户信息设置失败')
    }
  }

  /** 获取用户信息 */
  private getUserInfo(): void {
    LoadingUtil.show()
    let finished = false
    const timer = setTimeout((): void => {
      if (!finished) {
        finished = true
        LoadingUtil.hide()
        this.toast('获取用户信息超时')
      }
    }, 5000)
    CreekManager.instance.getUserInfo((data: Object): void => {
      if (finished) {
        return
      }
      finished = true
      clearTimeout(timer)
      LoadingUtil.hide()
      this.reply = formatGetResponse(data)
      try {
        this.applyModel(data as ProtocolUserInfoOperate)
      } catch (error) {
        CreekLogger.error('UserInfoDataPage', `apply reply failed: %{public}s`, `${error}`)
        this.toast('用户信息回显失败')
      }
    }, (code: number, message: string): void => {
      if (finished) {
        return
      }
      finished = true
      clearTimeout(timer)
      LoadingUtil.hide()
      CreekLogger.error('UserInfoDataPage', `get failed: ${code}, %{public}s`, message)
      this.toast(`获取用户信息失败: ${message}`)
    })
  }

  /** 用查询结果回显表单 */
  private applyModel(model: ProtocolUserInfoOperate): void {
    const personal = model.personalInfo
    if (personal !== undefined) {
      this.heightText = `${personal.height}`
      this.weightText = `${personal.weight / 100}`
      this.gender = personal.gender
      this.yearText = `${personal.year}`
      this.monthText = `${personal.month}`
      this.dayText = `${personal.day}`
    }
    const preferences = model.perferences
    if (preferences !== undefined) {
      this.unitValues = [
        preferences.distUnit,
        preferences.weightUnit,
        preferences.airTempUnit,
        preferences.skinTempUnit,
        preferences.is12hourFormat,
        preferences.weekStartDay,
        preferences.calorieUnit,
        preferences.swimPoolUnit,
        preferences.cyclingUnit,
        preferences.walkingRunningUnit,
        preferences.strideUnit,
        preferences.heightUnit,
        preferences.altitudeUnit,
        preferences.windSpeedUnit,
        preferences.visibilityUnit,
        preferences.bloodPressureUnit
      ]
    } else {
      this.unitValues = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    }
    this.unitRows = this.unitRows.slice()
    const goal = model.goalSetting
    if (goal !== undefined) {
      this.goalValues = [
        goal.exerciseMin,
        goal.standingHour,
        goal.kcal,
        goal.steps,
        goal.distance,
        goal.workoutDay
      ]
      this.notifySwitch = goal.notifySwitchFlag
      this.notifyType = goal.notifyFlag
    }
  }

  /** 卡片标题 */
  @Builder
  sectionTitle(title: string): void {
    Row() {
      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(ColorUtils.ACCENT_INDIGO)
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  build() {
    Column() {
      Row() {
        Button('获取设置')
          .layoutWeight(1)
          .onClick(() => this.getUserInfo())
        Button('执行设置')
          .layoutWeight(1)
          .margin({ left: 12 })
          .backgroundColor(ColorUtils.ACCENT_INDIGO)
          .onClick(() => this.saveUserInfo())
      }
      .width('100%')
      .padding(16)

      Scroll() {
        Column() {
          Column() {
            this.sectionTitle('Personal Information')
            Row() {
              Text('Height').fontSize(14).width(120)
              TextInput({ text: this.heightText })
                .type(InputType.Number)
                .layoutWeight(1)
                .onChange((value: string): void => { this.heightText = value })
            }
            .width('100%')
            .margin({ bottom: 10 })
            Row() {
              Text('Weight').fontSize(14).width(120)
              TextInput({ text: this.weightText })
                .type(InputType.Number)
                .layoutWeight(1)
                .onChange((value: string): void => { this.weightText = value })
            }
            .width('100%')
            .margin({ bottom: 10 })
            ForEach([this.gender], (_value: number): void => {
              Row() {
                Text('Gender').fontSize(14).width(120)
                Select(this.genderOptions)
                  .selected(this.gender)
                  .layoutWeight(1)
                  .onSelect((index: number): void => { this.gender = index })
              }
              .width('100%')
              .margin({ bottom: 10 })
            }, (): string => `gender_${this.gender}`)
            Row() {
              Text('Year').fontSize(14).width(120)
              TextInput({ text: this.yearText })
                .type(InputType.Number)
                .layoutWeight(1)
                .onChange((value: string): void => { this.yearText = value })
            }
            .width('100%')
            .margin({ bottom: 10 })
            Row() {
              Text('Month').fontSize(14).width(120)
              TextInput({ text: this.monthText })
                .type(InputType.Number)
                .layoutWeight(1)
                .onChange((value: string): void => { this.monthText = value })
            }
            .width('100%')
            .margin({ bottom: 10 })
            Row() {
              Text('Day').fontSize(14).width(120)
              TextInput({ text: this.dayText })
                .type(InputType.Number)
                .layoutWeight(1)
                .onChange((value: string): void => { this.dayText = value })
            }
            .width('100%')
            .margin({ bottom: 10 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(12)
          .margin({ bottom: 16 })

          Column() {
            this.sectionTitle('Unit Preferences')
            ForEach(this.unitRows, (index: number): void => {
              Row() {
                Text(this.unitLabels[index]).fontSize(13).width(130)
                Row() {
                  Text(this.unitOptionText(index))
                    .fontSize(14)
                    .layoutWeight(1)
                }
                .layoutWeight(1)
                .padding({ left: 10, right: 10, top: 8, bottom: 8 })
                .backgroundColor(ColorUtils.PAGE_BACKGROUND_ALT)
                .borderRadius(6)
                .onClick(() => this.showUnitPicker(index))
              }
              .width('100%')
              .margin({ bottom: 8 })
            }, (index: number): string => `${index}_${this.unitValues[index]}`)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(12)
          .margin({ bottom: 16 })

          Column() {
            this.sectionTitle('Goal Settings')
            ForEach(this.goalLabels, (label: string, index: number): void => {
              Row() {
                Text(label).fontSize(14).width(150)
                TextInput({ text: `${this.goalValues[index]}` })
                  .type(InputType.Number)
                  .layoutWeight(1)
                  .onChange((value: string): void => { this.setGoalValue(index, this.toInt(value, 0)) })
                Text(this.goalUnits[index]).fontSize(13).fontColor(ColorUtils.TEXT_TERTIARY).margin({ left: 8 })
              }
              .width('100%')
              .margin({ bottom: 10 })
            }, (label: string, index: number): string => `${label}_${index}`)

            Row() {
              Text('Enable Notifications').fontSize(14).layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.notifySwitch })
                .onChange((isOn: boolean): void => { this.notifySwitch = isOn })
            }
            .width('100%')
            .margin({ bottom: 10 })

            ForEach([this.notifyType], (_value: number): void => {
              Row() {
                Text('Notification Type').fontSize(14).width(150)
                Select(this.notifyOptions)
                  .selected(this.notifyType)
                  .layoutWeight(1)
                  .onSelect((index: number): void => { this.notifyType = index })
              }
              .width('100%')
            }, (): string => `notify_${this.notifyType}`)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(12)
          .margin({ bottom: 16 })

          Column() {
            this.sectionTitle('Reply')
            Text(this.reply.length === 0 ? '暂无查询结果' : this.reply)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor(ColorUtils.WHITE)
          .borderRadius(12)
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_ALT)
  }
}
