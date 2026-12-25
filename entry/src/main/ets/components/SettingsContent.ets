import { ColorUtils } from '../utils/ColorUtils';
import { LoadingUtil } from '../utils/LoadingUtil';
import { ToastUtil } from '../utils/ToastUtil';
import common from '@ohos.app.ability.common';
import Want from '@ohos.app.ability.Want';
import wantConstant from '@ohos.ability.wantConstant';
import fileUri from '@ohos.file.fileuri';
import fileIo from '@ohos.file.fs';
import buffer from '@ohos.buffer';
import bundleManager from '@ohos.bundle.bundleManager';
import { CreekLogger, CreekManager } from 'mylibrary';

@Component
export default struct SettingsContent {
  @State logPath: string = ''
  @State firmwareLogPath: string = ''
  @State busy: boolean = false
  @State demoVersion: string = ''
  @State libraryVersion: string = ''

  aboutToAppear(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)
      this.demoVersion = `${info.versionName} (${info.versionCode})`
    } catch (error) {
      CreekLogger.warn('SettingsContent', `read demo version failed: %{public}s`, `${error}`)
    }
    try {
      const context = getContext(this) as common.UIAbilityContext
      const rawBytes: Uint8Array = context.resourceManager.getRawFileContentSync('build_version.json')
      const rawText: string = buffer.from(rawBytes).toString('utf8')
      const config = JSON.parse(rawText) as Record<string, Object>
      this.libraryVersion = config['mylibrary'] as string
    } catch (error) {
      CreekLogger.warn('SettingsContent', `read library version failed: %{public}s`, `${error}`)
    }
  }

  /** 分享 App 日志 */
  private shareLog(): void {
    if (this.busy) {
      return
    }
    this.busy = true
    LoadingUtil.show(0, '准备分享文件...')
    CreekManager.instance.getLogPath((path: string): void => {
      this.logPath = path
      this.shareFile(path)
    }, (code: number, message: string): void => {
      this.busy = false
      LoadingUtil.hide()
      CreekLogger.error('SettingsContent', `getLogPath failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取日志路径失败')
    })
  }

  /** 分享固件日志 */
  private shareFirmwareLog(): void {
    if (this.busy) {
      return
    }
    this.busy = true
    LoadingUtil.show(0, '准备分享文件...')
    CreekManager.instance.getFirmwareLogPath((path: string): void => {
      this.firmwareLogPath = path
      this.shareFile(path)
    }, (code: number, message: string): void => {
      this.busy = false
      LoadingUtil.hide()
      CreekLogger.error('SettingsContent', `getFirmwareLogPath failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取固件日志路径失败')
    })
  }

  /** 清理过期日志 */
  private checkLogFile(): void {
    CreekManager.instance.checkLogFile((): void => {
      ToastUtil.show('日志清理完成')
    })
  }

  /** 通过 Want 拉起系统应用选择器分享文件 */
  private async shareFile(path: string): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const uri = fileUri.getUriFromPath(path)
      const fileName = path.substring(path.lastIndexOf('/') + 1)
      let fileSize: number = 0
      try {
        fileSize = fileIo.statSync(path).size
      } catch (error) {
        CreekLogger.error('SettingsContent', `stat share file failed: %{public}s`, `${error}`)
      }

      const shareParameters: Record<string, Object> = {}
      shareParameters['ohos.ability.params.showDefaultPicker'] = true

      const shareWant: Want = {
        action: wantConstant.Action.ACTION_SEND_DATA,
        type: 'application/zip',
        uri: uri,
        flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION,
        parameters: shareParameters
      }
      CreekLogger.info('SettingsContent', `share file by want: ${path}, name=${fileName}, size=${fileSize}`)
      await context.startAbility(shareWant)
    } catch (error) {
      CreekLogger.error('SettingsContent', `share file failed: %{public}s`, `${error}`)
      ToastUtil.show('打开分享面板失败')
    } finally {
      this.busy = false
      LoadingUtil.hide()
    }
  }

  @Builder
  versionRow(): void {
    Column() {
      Row() {
        Text('Demo 版本号')
          .fontSize(16)
          .layoutWeight(1)
        Text(this.demoVersion)
          .fontSize(14)
          .fontColor(ColorUtils.TEXT_SECONDARY)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        Text('Library 版本号')
          .fontSize(16)
          .layoutWeight(1)
        Text(this.libraryVersion)
          .fontSize(14)
          .fontColor(ColorUtils.TEXT_SECONDARY)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 10 })
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(12)
  }

  @Builder
  actionRow(title: string, onClick: () => void): void {
    Row() {
      Text(title)
        .fontSize(16)
        .layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(18)
        .fontColor([ColorUtils.TEXT_PLACEHOLDER])
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 10 })
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(12)
    .onClick(onClick)
  }

  build() {
    Column() {
      Text('设置')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding(16)

      Column() {
        this.actionRow('分享日志', (): void => {
          this.shareLog()
        })
        this.actionRow('分享固件日志', (): void => {
          this.shareFirmwareLog()
        })
        this.versionRow()
      }
      .width('100%')
      .padding({ left: 16, right: 16 })

      if (this.logPath.length > 0) {
        Text(`日志路径: ${this.logPath}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .width('100%')
          .padding({ left: 16, right: 16, top: 12 })
      }

      if (this.firmwareLogPath.length > 0) {
        Text(`固件日志路径: ${this.firmwareLogPath}`)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .width('100%')
          .padding({ left: 16, right: 16, top: 8 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ColorUtils.PAGE_BACKGROUND_ALT)
  }
}
