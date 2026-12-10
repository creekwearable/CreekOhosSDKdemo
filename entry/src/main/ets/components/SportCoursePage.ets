@Component
export default struct SportCoursePage {
  build() {
    Column() {
      Text('运动课程')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
