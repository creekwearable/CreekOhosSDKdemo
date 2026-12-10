@Component
export default struct SportAdjustPage {
  build() {
    Column() {
      Text('动态调整运动')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
