@Component
export default struct SuperNotifiPage {
  build() {
    Column() {
      Text('超级通知')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
