@Component
export default struct RingtonePage {
  build() {
    Column() {
      Text('铃声上传')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
