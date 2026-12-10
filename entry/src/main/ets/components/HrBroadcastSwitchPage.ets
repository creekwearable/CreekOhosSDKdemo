@Component
export default struct HrBroadcastSwitchPage {
  build() {
    Column() {
      Text('心率广播开关')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
