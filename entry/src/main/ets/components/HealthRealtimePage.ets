@Component
export default struct HealthRealtimePage {
  build() {
    Column() {
      Text('实时心率监听')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
