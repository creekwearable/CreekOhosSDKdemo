@Component
export default struct AiDialPage {
  build() {
    Column() {
      Text('AI表盘')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
