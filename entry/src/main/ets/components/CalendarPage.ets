@Component
export default struct CalendarPage {
  build() {
    Column() {
      Text('日程V2')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
