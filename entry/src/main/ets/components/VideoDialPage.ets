@Component
export default struct VideoDialPage {
  build() {
    Column() {
      Text('视频表盘')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      Text('页面占位，功能开发中')
        .fontSize(14)
        .margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
