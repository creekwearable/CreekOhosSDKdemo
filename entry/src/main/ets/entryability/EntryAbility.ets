import UIAbility from '@ohos.app.ability.UIAbility';
import Want from '@ohos.app.ability.Want';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import window from '@ohos.window';
import bundleManager from '@ohos.bundle.bundleManager';
import buffer from '@ohos.buffer';
import {
  AzureRegionType, CreekLogger,
  CreekManager,
  HarmonyAutoConnectManager,
  SdkEvent,
  SdkEventListener
} from 'mylibrary'

export default class EntryAbility extends UIAbility {
  /** 示例-全局配置 keyId，上线前请联系小澈更换正式ID */
  private static readonly KEY_ID: string = ''
  /** 示例-全局配置 publicKey，上线前请联系小澈更换正式key */
  private static readonly PUBLIC_KEY: string = ''
  /** 示例-AI 语音区域密钥，上线前请联系小澈更换正式key */
  private static readonly SPEECH_KEY_MAP: string = '{}'
  /** 默认 AI 语音区域 eastasia 的 rawValue */
  private static readonly DEFAULT_REGION: number = AzureRegionType.EASTASIA
  /** 控制台日志开关，接入方可按需关闭；文件日志不受影响 */
  private static readonly LOG_ENABLED: boolean = true
  /** SDK 事件监听回调 */
  private sdkListener: SdkEventListener = (event: SdkEvent): void => {
    if (event.model !== null) {
      CreekLogger.info('CreekHost', 'sdk event: %{public}s', event.model.toString())
    } else {
      CreekLogger.info('CreekHost', 'sdk event: %{public}s', event.text)
    }
  }

  /** 打印 Demo 与 mylibrary 版本 */
  private logVersions(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)
      const rawBytes: Uint8Array = this.context.resourceManager.getRawFileContentSync('build_version.json')
      const rawText: string = buffer.from(rawBytes).toString('utf8')
      const config = JSON.parse(rawText) as Record<string, Object>
      const libraryVersion: string = config['mylibrary'] as string
      CreekLogger.info('CreekHost',
        `demoVersion=${info.versionName}, versionCode=${info.versionCode}, libraryVersion=${libraryVersion}`)
    } catch (error) {
      CreekLogger.warn('CreekHost', `read version failed: ${error}`)
    }
  }

  /** 通道就绪后初始化 SDK 与业务配置 */
  private initSdkAfterChannelReady(): void {
    CreekLogger.info('CreekHost', 'channel ready')
    // 先注册 MAC 兜底监听，再让 Flutter SDK 使用缓存 deviceId 自动连接。
    HarmonyAutoConnectManager.instance.start(this.context)
    CreekManager.instance.initSDK()
    CreekManager.instance.phoneBookInit((ok: boolean): void => {
      CreekLogger.info('CreekHost', `phoneBookInit ${ok}`)
    }, (code: number, message: string): void => {
      CreekLogger.error('CreekHost', `phoneBookInit failed: ${code}, %{public}s`, message)
    })
    CreekManager.instance.initGlobalConfig(EntryAbility.KEY_ID, EntryAbility.PUBLIC_KEY, 1, 1)
    CreekManager.instance.aiVoiceConfig(EntryAbility.KEY_ID, EntryAbility.PUBLIC_KEY, EntryAbility.SPEECH_KEY_MAP,
      EntryAbility.DEFAULT_REGION)
    CreekManager.instance.setAiVoiceCountry('CN')
    CreekManager.instance.setAiVoiceCity('Shanghai')
    CreekManager.instance.calendarConfig(10, 'CREEK', 0)
    CreekManager.instance.registerPhoneState((ok: boolean): void => {
      CreekLogger.info('CreekHost', `registerPhoneState ${ok}`)
    }, (code: number, message: string): void => {
      CreekLogger.error('CreekHost', `registerPhoneState failed: ${code}, %{public}s`, message)
    })
    CreekManager.instance.checkLogFile()
  }

  /** Ability 创建 */
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    CreekManager.instance.setLogEnabled(EntryAbility.LOG_ENABLED)
    this.logVersions()
    CreekLogger.info('CreekHost', 'EntryAbility onCreate')
    CreekManager.instance.onSdkEvent(this.sdkListener)
    CreekManager.instance.creekRegister(this, (): void => {
      this.initSdkAfterChannelReady()
    })
  }

  /** 窗口创建 */
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err): void => {
      if (err.code) {
        CreekLogger.error('CreekHost', 'loadContent failed: %{public}s', `${err.code}`)
        return
      }
      CreekLogger.info('CreekHost', 'loadContent success')
    })
  }

  /** 窗口销毁 */
  onWindowStageDestroy(): void {
    CreekLogger.info('CreekHost', 'EntryAbility onWindowStageDestroy')
  }

  /** 应用回到前台 */
  onForeground(): void {
    CreekManager.instance.onAppForeground()
    HarmonyAutoConnectManager.instance.resume()
  }

  /** 应用退到后台 */
  onBackground(): void {
    CreekManager.instance.onAppBackground()
  }

  /** Ability 销毁 */
  onDestroy(): void {
    HarmonyAutoConnectManager.instance.stop()
    CreekManager.instance.offSdkEvent(this.sdkListener)
    CreekManager.instance.onAppDestroy()
    CreekLogger.info('CreekHost', 'EntryAbility onDestroy')
  }
}
