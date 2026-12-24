import common from '@ohos.app.ability.common'
import fileIo from '@ohos.file.fs'
import picker from '@ohos.file.picker'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'
import {
  CreekLogger,
  CreekManager,
  CreekWorkoutModel,
  OperateCourseListType,
  ProtocolExerciseCourseListInquireReply,
  ProtocolExerciseCourseListOperate
} from 'mylibrary'

interface CourseListItemView {
  id: number;
  branchId: number;
  creatorId: number;
}

@Component
export default struct SportCoursePage {
  @State private fileName: string = ''
  @State private progress: number = 0
  @State private uploading: boolean = false
  @State private timeLen: number = 0
  @State private statusText: string = ''
  @State private hasFile: boolean = false
  @State private courseItems: CourseListItemView[] = []
  @State private totalSize: number = 0
  @State private freeSize: number = 0
  private fileBytes: Uint8Array = new Uint8Array(0)
  private startMs: number = 0
  private reloadTimerId: number = -1

  aboutToAppear(): void {
    this.loadCourseList()
  }

  aboutToDisappear(): void {
    this.clearReloadTimer()
  }

  private clearReloadTimer(): void {
    if (this.reloadTimerId >= 0) {
      clearTimeout(this.reloadTimerId)
      this.reloadTimerId = -1
    }
  }

  /** 上传完成后延迟刷新课程列表，避开后台上传任务收尾 */
  private scheduleReloadCourseList(): void {
    this.clearReloadTimer()
    this.reloadTimerId = setTimeout((): void => {
      this.reloadTimerId = -1
      this.loadCourseList()
    }, 1000)
  }

  /** 获取当前已存在的课程列表 */
  private loadCourseList(): void {
    CreekManager.instance.getCourse((reply: ProtocolExerciseCourseListInquireReply): void => {
      const items: CourseListItemView[] = []
      for (let i: number = 0; i < reply.listItems.length; i++) {
        const item = reply.listItems[i]
        items.push({
          id: item.id,
          branchId: item.branchId,
          creatorId: item.creatorId
        })
      }
      this.courseItems = items
      this.totalSize = reply.totalSize
      this.freeSize = reply.freeSize
      CreekLogger.info('SportCoursePage', `getCourse count: %{public}d`, items.length)
    }, (code: number, message: string): void => {
      CreekLogger.error('SportCoursePage', `getCourse failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取课程列表失败')
    })
  }

  /** 删除前先获取当前课程列表，再按 id/branchId/creatorId 匹配对应项删除 */
  private deleteCourse(item: CourseListItemView): void {
    CreekManager.instance.getCourse((reply: ProtocolExerciseCourseListInquireReply): void => {
      let matched: boolean = false
      for (let i: number = 0; i < reply.listItems.length; i++) {
        const candidate = reply.listItems[i]
        if (candidate.id === item.id &&
          candidate.branchId === item.branchId &&
          candidate.creatorId === item.creatorId) {
          matched = true
          const operate = new ProtocolExerciseCourseListOperate()
          operate.operate = OperateCourseListType.COURSE_DELETE
          operate.listItems.push(candidate)
          CreekManager.instance.delCourse(operate, (ok: boolean): void => {
            ToastUtil.show(ok ? '删除课程成功' : '删除课程失败')
            if (ok) {
              this.loadCourseList()
            }
          }, (code: number, message: string): void => {
            CreekLogger.error('SportCoursePage', `delCourse failed: ${code}, %{public}s`, message)
            ToastUtil.show('删除课程失败')
          })
          break
        }
      }
      if (!matched) {
        ToastUtil.show('当前列表中未找到该课程')
        this.loadCourseList()
      }
    }, (code: number, message: string): void => {
      CreekLogger.error('SportCoursePage', `getCourse before delete failed: ${code}, %{public}s`, message)
      ToastUtil.show('获取课程列表失败，无法删除')
    })
  }

  /** 选择本地课程文件 */
  private async selectFile(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext
      const documentPicker = new picker.DocumentViewPicker(context)
      const options = new picker.DocumentSelectOptions()
      options.maxSelectNumber = 1
      const uris = await documentPicker.select(options)
      if (uris.length === 0) {
        return
      }

      const uri = uris[0]
      const stat = await fileIo.stat(uri)
      const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY)
      try {
        const data = new ArrayBuffer(stat.size)
        const full = new Uint8Array(data)
        let total: number = 0
        const chunkSize: number = 64 * 1024
        while (total < stat.size) {
          const chunkBuffer = new ArrayBuffer(Math.min(chunkSize, stat.size - total))
          const bytesRead = await fileIo.read(file.fd, chunkBuffer)
          if (bytesRead <= 0) {
            break
          }
          full.set(new Uint8Array(chunkBuffer, 0, bytesRead), total)
          total += bytesRead
        }
        if (total !== stat.size) {
          throw new Error(`file read incomplete: ${total}/${stat.size}`)
        }
        this.fileBytes = new Uint8Array(data, 0, total)
      } finally {
        fileIo.closeSync(file)
      }

      const segments: string[] = uri.split('/')
      this.fileName = decodeURIComponent(segments[segments.length - 1])
      this.hasFile = true
      this.progress = 0
      this.timeLen = 0
      this.statusText = ''
      CreekLogger.info('SportCoursePage', `selected file: %{public}s`, this.fileName)
    } catch (error) {
      CreekLogger.error('SportCoursePage', `select file failed: %{public}s`, `${error}`)
      ToastUtil.show(`选择文件失败: ${error}`)
    }
  }

  /** 编码并上传课程文件 */
  private startUpload(): void {
    if (this.uploading) {
      return
    }
    if (this.fileBytes.length === 0) {
      ToastUtil.show('File is empty')
      return
    }

    this.uploading = true
    this.progress = 0
    this.timeLen = 0
    this.statusText = '正在上传课程...'
    this.startMs = Date.now()
    const model = CreekWorkoutModel.fromBytes(this.fileBytes, this.fileName)
    CreekLogger.info('SportCoursePage', `upload course, name=%{public}s, size=%{public}d`,
      model.name, model.fileSize)

    CreekManager.instance.sportCourseUpload([model], (ok: boolean): void => {
      this.uploading = false
      if (ok) {
        this.progress = 100
        this.timeLen = Math.floor((Date.now() - this.startMs) / 1000)
        this.statusText = '上传成功'
        ToastUtil.show('上传成功')
        this.scheduleReloadCourseList()
      } else {
        this.statusText = '上传失败'
        ToastUtil.show('上传失败')
      }
    }, (code: number, message: string): void => {
      this.uploading = false
      const detail: string = message.trim().length > 0 ? message : CommonUtils.uploadErrorMessage(code)
      this.statusText = `上传失败(${code}): ${detail}`
      CreekLogger.error('SportCoursePage', `upload course failed: ${code}, %{public}s`, detail)
      ToastUtil.show(`上传失败: ${detail}`)
    })
  }

  build() {
    Scroll() {
      Column() {
        Row() {
          Text('上传进度: ' + this.progress)
            .fontSize(15)
            .fontColor('#ffff3b3b')
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({ top: 12, right: 4, bottom: 16 })

        Text('选择文件')
          .fontSize(15)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .width('100%')
          .onClick(() => this.selectFile())

        Row() {
          Text(this.fileName.length > 0 ? this.fileName : '未选择文件')
            .fontSize(14)
            .fontColor(this.fileName.length > 0 ? ColorUtils.TEXT_PRIMARY : ColorUtils.TEXT_TERTIARY)
            .padding(8)
        }
        .width('100%')
        .height(32)
        .backgroundColor('#ffeeeeee')
        .borderRadius(10)
        .margin({ top: 8 })

        if (this.timeLen > 0) {
          Text(`上传耗时: ${this.timeLen} s`)
            .fontSize(15)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .width('100%')
            .margin({ top: 24 })
        }

        if (this.statusText.length > 0) {
          Text(this.statusText)
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .width('100%')
            .margin({ top: 16 })
        }

        Text(this.uploading ? '上传中...' : '开始上传')
          .fontSize(15)
          .fontColor(this.uploading ? ColorUtils.TEXT_TERTIARY : ColorUtils.PRIMARY_BLUE)
          .width('100%')
          .margin({ top: 24 })
          .onClick(() => this.startUpload())

        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(6)
          .margin({ top: 20 })
          .color(ColorUtils.PRIMARY_BLUE)

        Row() {
          Text('当前课程列表')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(ColorUtils.TEXT_PRIMARY)
          Blank()
          Text('刷新')
            .fontSize(14)
            .fontColor(ColorUtils.PRIMARY_BLUE)
            .onClick(() => this.loadCourseList())
        }
        .width('100%')
        .margin({ top: 28, bottom: 8 })

        if (this.totalSize > 0 || this.freeSize > 0) {
          Text(`总容量: ${CommonUtils.formatBytes(this.totalSize)} · 剩余: ${CommonUtils.formatBytes(this.freeSize)}`)
            .fontSize(11)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .width('100%')
            .margin({ bottom: 8 })
        }

        if (this.courseItems.length === 0) {
          Text('暂无课程')
            .fontSize(13)
            .fontColor(ColorUtils.TEXT_TERTIARY)
            .width('100%')
            .padding(12)
            .backgroundColor('#ffeeeeee')
            .borderRadius(10)
        } else {
          ForEach(this.courseItems, (item: CourseListItemView): void => {
            Row() {
              Column() {
                Text(`课程 id=${item.id}`)
                  .fontSize(14)
                  .fontColor(ColorUtils.TEXT_PRIMARY)
                  .alignSelf(ItemAlign.Start)
                Text(`branchId=${item.branchId} · creatorId=${item.creatorId}`)
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Text('删除')
                .fontSize(13)
                .fontColor(ColorUtils.ERROR_RED)
                .padding({ left: 8, right: 4, top: 6, bottom: 6 })
                .onClick(() => this.deleteCourse(item))
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor('#ffeeeeee')
            .borderRadius(10)
            .margin({ bottom: 8 })
          }, (item: CourseListItemView): string => `${item.id}_${item.branchId}_${item.creatorId}`)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 12 })
      .backgroundColor(ColorUtils.PAGE_BACKGROUND)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Off)
  }
}
