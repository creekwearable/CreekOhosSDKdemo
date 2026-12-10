@Component
export default struct CustomFocusModePage {
  build() {
    Column() {
      Text('自定义专注模式')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
