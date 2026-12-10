@Component
export default struct AiFeatureConfigPage {
  build() {
    Column() {
      Text('AI功能配置')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
