@Component
export default struct MusicPage {
  build() {
    Column() {
      Text('音乐上传')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
