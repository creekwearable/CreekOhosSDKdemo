import { CreekManager, FirmwareUpdateResponse, formatGetResponse } from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Component
export default struct OtaUpdateServicePage {
  @State checking: boolean = false
  @State upgrading: boolean = false
  @State statusText: string = '空闲'
  @State queryResult: string = '尚未检查固件更新'
  @State firmwareVersion: string = ''
  @State firmwareUrl: string = ''
  @State upgradeIntroduce: string = ''
  @State hasUpdate: boolean = false
  @State downloadProgress: number = 0
  @State uploadProgress: number = 0

  private queryFirmwareUpdate(): void {
    if (this.checking || this.upgrading) {
      return
    }
    this.checking = true
    this.statusText = '检查更新中...'
    this.queryResult = '正在检查固件更新...'
    CreekManager.instance.queryFirmwareUpdate('en', (data: Object): void => {
      this.checking = false
      this.queryResult = formatGetResponse(data)
      try {
        const reply = data as FirmwareUpdateResponse
        const updateData = reply.data
        if (reply.code === 200 && updateData !== undefined && updateData.firmwareUrl.length > 0) {
          this.hasUpdate = true
          this.firmwareVersion = updateData.firmwareVersion
          this.firmwareUrl = updateData.firmwareUrl
          this.upgradeIntroduce = updateData.upgradeIntroduce
          this.statusText = '发现新版本'
          ToastUtil.success('发现新版本')
        } else {
          this.hasUpdate = false
          this.firmwareVersion = ''
          this.firmwareUrl = ''
          this.upgradeIntroduce = ''
          this.statusText = '当前已是最新版本'
          ToastUtil.show('当前已是最新版本')
        }
      } catch (error) {
        this.hasUpdate = false
        this.statusText = '解析查询结果失败'
        ToastUtil.failure('解析查询结果失败')
      }
    }, (code: number, message: string): void => {
      this.checking = false
      this.statusText = '检查失败'
      this.queryResult = `检查失败(${code})：${message}`
      ToastUtil.failure(`检查失败：${code} ${message}`)
    })
  }

  private startFirmwareUpdate(): void {
    if (this.upgrading || this.checking) {
      return
    }
    if (!this.hasUpdate || this.firmwareUrl.length === 0) {
      ToastUtil.show('请先检查更新，确认存在可用固件')
      return
    }

    this.upgrading = true
    this.downloadProgress = 0
    this.uploadProgress = 0
    this.statusText = '准备升级...'
    CreekManager.instance.startFirmwareUpdate(
      this.firmwareUrl,
      (ok: boolean): void => {
        this.upgrading = false
        this.statusText = ok ? '固件升级完成' : '固件升级失败'
        if (ok) {
          this.downloadProgress = 100
          this.uploadProgress = 100
          ToastUtil.success('固件升级完成')
        } else {
          ToastUtil.failure('固件升级失败')
        }
      },
      (code: number, message: string): void => {
        this.upgrading = false
        this.statusText = '固件升级失败'
        this.queryResult = `升级失败(${code})：${message}`
        ToastUtil.failure(`升级失败：${code} ${message}`)
      },
      (progress: number): void => {
        this.downloadProgress = progress
        this.statusText = '固件下载中...'
      },
      (): void => {
        this.downloadProgress = 100
        this.statusText = '下载完成，准备上传'
      },
      (progress: number): void => {
        this.uploadProgress = progress
        this.statusText = '固件上传中...'
      }
    )
  }

  @Builder
  InfoRow(label: string, value: string): void {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width(92)
      Text(value.length > 0 ? value : '--')
        .fontSize(13)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
  }

  build() {
    Column() {
      Column() {
        Text('小澈后台管理OTA文件')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
        Text('检查固件版本并升级设备')
          .fontSize(12)
          .fontColor('#DCE8FF')
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 16 })
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column() {
          Row({ space: 10 }) {
            Button('检查固件是否有更新')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .height(44)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.ACTION_GREEN)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .enabled(!this.checking && !this.upgrading)
              .onClick((): void => this.queryFirmwareUpdate())
            Button('开始固件升级')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .height(44)
              .layoutWeight(1)
              .backgroundColor(ColorUtils.PRIMARY_BLUE)
              .fontColor(ColorUtils.WHITE)
              .stateEffect(false)
              .enabled(!this.checking && !this.upgrading && this.hasUpdate)
              .onClick((): void => this.startFirmwareUpdate())
          }
          .width('100%')
          .margin({ top: 14, bottom: 12 })

          Column() {
            Row() {
              Text('升级状态')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(ColorUtils.TEXT_PRIMARY)
                .layoutWeight(1)
              Text(this.statusText)
                .fontSize(12)
                .fontColor(this.hasUpdate ? ColorUtils.ACTION_GREEN : ColorUtils.TEXT_SECONDARY)
            }
            .width('100%')
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .borderRadius(8)
            .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)

            this.InfoRow('固件版本', this.firmwareVersion)
            this.InfoRow('下载地址', this.firmwareUrl)
            this.InfoRow('更新说明', this.upgradeIntroduce)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            Text('下载进度')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Progress({ value: this.downloadProgress, total: 100, type: ProgressType.Linear })
              .width('100%')
              .height(8)
            Text(`${this.downloadProgress}%`)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .alignSelf(ItemAlign.End)
              .margin({ top: 4 })

            Text('上传进度')
              .fontSize(14)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ top: 16, bottom: 8 })
            Progress({ value: this.uploadProgress, total: 100, type: ProgressType.Linear })
              .width('100%')
              .height(8)
            Text(`${this.uploadProgress}%`)
              .fontSize(12)
              .fontColor(ColorUtils.TEXT_TERTIARY)
              .alignSelf(ItemAlign.End)
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
          .margin({ bottom: 12 })

          Column() {
            Text('后台回包')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(ColorUtils.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })
            Text(this.queryResult)
              .fontSize(11)
              .fontColor(ColorUtils.TEXT_SECONDARY)
              .lineHeight(17)
              .width('100%')
              .padding(12)
              .backgroundColor(ColorUtils.WHITE)
              .borderRadius(10)
          }
          .width('100%')
          .padding(16)
          .borderRadius(14)
          .backgroundColor(ColorUtils.WHITE)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 20 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_COOL)
  }
}
