@Component
export default struct TrainingLoadPage {
  build() {
    Column() {
      Text('训练负载')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
