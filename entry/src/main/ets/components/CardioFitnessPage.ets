@Component
export default struct CardioFitnessPage {
  build() {
    Column() {
      Text('有氧适能')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
