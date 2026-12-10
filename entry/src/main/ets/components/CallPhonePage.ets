import { CreekManager } from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { ToastUtil } from '../utils/ToastUtil'

@Extend(Text)
function cardTitle() {
  .fontSize(16)
  .fontWeight(FontWeight.Medium)
  .fontColor(ColorUtils.TEXT_PRIMARY)
}

/**页面的这些权限在鸿蒙侧需要向AGC申请受限权限并在 module.json5 中声明 */
@Component
export default struct CallPhonePage {
  private requestPhonePermission(): void {
    ToastUtil.show('ANSWER_CALL / READ_CALL_LOG 是系统级权限，普通应用无法申请')
  }

  private requestContactPermission(): void {
    ToastUtil.show('READ_CONTACTS / WRITE_CONTACTS 属于受限权限，当前应用签名未配置 ACL，无法申请')
  }

  private requestSmsPermission(): void {
    CreekManager.instance.setSmsToWatchState(1)
    ToastUtil.show('已同步短信功能状态；SEND_MESSAGES 是系统级权限，普通应用无法申请')
  }

    @Builder
  ActionCard(title: string, subtitle: string, status: string, statusColor: string,
    actionText: string, action: () => void) {
    Row() {
      Column() {
        Text(title)
          .cardTitle()
        Text(subtitle)
          .fontSize(12)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 6 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column() {
        Text(status)
          .fontSize(12)
          .fontColor(statusColor)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor(ColorUtils.SURFACE_MUTED)
          .borderRadius(4)
          .margin({ bottom: 10 })
        Button(actionText)
          .fontSize(13)
          .height(34)
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .stateEffect(false)
          .onClick(action)
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
    .shadow({ radius: 8, color: '#14000000', offsetX: 0, offsetY: 2 })
    .margin({ bottom: 12 })
  }

  build() {
    Column() {
      Column() {
        Text('电话与权限')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.WHITE)
          .alignSelf(ItemAlign.Start)
        Text('授权后手表才能同步来电、通讯录和短信功能状态')
          .fontSize(12)
          .fontColor('#DCE8FF')
          .alignSelf(ItemAlign.Start)
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 18, bottom: 18 })
      .backgroundColor(ColorUtils.PRIMARY_BLUE)

      Scroll() {
        Column() {
          this.ActionCard(
            '电话权限',
            'ANSWER_CALL / READ_CALL_LOG 为系统级权限，普通应用无法申请',
            '系统受限',
            ColorUtils.ERROR_RED,
            '查看',
            (): void => this.requestPhonePermission()
          )
          this.ActionCard(
            '通讯录权限',
            'READ_CONTACTS / WRITE_CONTACTS 属于受限权限，需要在签名 profile 中配置 ACL',
            '系统受限',
            ColorUtils.ERROR_RED,
            '查看',
            (): void => this.requestContactPermission()
          )
          this.ActionCard(
            'SMS 权限',
            'SEND_MESSAGES 为系统级权限，普通应用无法申请；可同步 App 功能表状态',
            '系统受限',
            ColorUtils.ERROR_RED,
            '同步',
            (): void => this.requestSmsPermission()
          )

          Text('说明')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
            .alignSelf(ItemAlign.Start)
            .margin({ top: 8, bottom: 8 })
          Text('拨号动作由手表端发起；本页面负责在手机侧授予相关权限，并在权限变化后同步 App 功能表到手表。')
            .fontSize(12)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .width('100%')
            .lineHeight(18)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 20 })
        .justifyContent(FlexAlign.Start)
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
