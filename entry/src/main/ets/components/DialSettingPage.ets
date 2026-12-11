import image from '@ohos.multimedia.image'
import { collections } from '@kit.ArkTS'
import {
  BoolCallback, CommonFailureCallback, CreekLogger, CreekManager
} from 'mylibrary'
import { ColorUtils } from '../utils/ColorUtils'
import { CommonUtils } from '../utils/CommonUtils'
import { ToastUtil } from '../utils/ToastUtil'

interface WatchDialListItemCompat {
  dialType: number
  version: number
  dialSize: number
  dialName: collections.Uint8Array
}

interface WatchDialInquireReplyCompat {
  nowShowPlateName: collections.Uint8Array
  listItem: WatchDialListItemCompat[]
}

interface WatchDialManagerCompat {
  setWatchDial(dialNames: string[], callback?: BoolCallback,
    failure?: CommonFailureCallback): void
  delWatchDial(dialNames: string[], callback?: BoolCallback,
    failure?: CommonFailureCallback): void
}

class DialSettingItem {
  name: string = ''
  dialType: number = 0
  version: number = 0
  dialSize: number = 0
  current: boolean = false
  thumbnail: image.PixelMap | null = null
}

@Component
export default struct DialSettingPage {
  @State private dials: DialSettingItem[] = []
  @State private selectedIndexes: number[] = []
  @State private statusText: string = '正在获取表盘列表...'
  @State private operating: boolean = false

  /** 页面出现时加载手表内表盘 */
  aboutToAppear(): void {
    this.loadDials()
  }

  /** 从本地 rawfile 尝试多种文件名加载表盘缩略图 */
  private loadThumbnail(name: string): image.PixelMap | null {
    if (name.length === 0) {
      return null
    }
    const slashIndex: number = name.lastIndexOf('/')
    const baseName: string = slashIndex >= 0 ? name.substring(slashIndex + 1) : name
    const dotIndex: number = baseName.lastIndexOf('.')
    const nameWithoutExt: string = dotIndex > 0 ? baseName.substring(0, dotIndex) : baseName
    const candidates: string[] = [
      `dial_png/${baseName}`,
      `dial_png/${nameWithoutExt}.png`,
      `dial_png/${nameWithoutExt}.jpeg`,
      `dial_png/${baseName}.png`,
      `dial_png/${name}.png`
    ]
    for (const path of candidates) {
      try {
        const bytes: Uint8Array = getContext(this).resourceManager.getRawFileContentSync(path)
        const data: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset,
          bytes.byteOffset + bytes.length) as ArrayBuffer
        CreekLogger.info('DialSettingPage', `thumbnail loaded: ${name} -> ${path}`)
        return image.createImageSource(data).createPixelMapSync()
      } catch (error) {
        continue
      }
    }
    CreekLogger.warn('DialSettingPage',
      `thumbnail not found: ${name}, tried=${candidates.join(',')}`)
    return null
  }

  /** 查询手表中的表盘列表 */
  private loadDials(): void {
    CreekManager.instance.getWatchDial((data: Object): void => {
      const reply = data as WatchDialInquireReplyCompat
      const currentName: string = CommonUtils.protoBytesToString(reply.nowShowPlateName)
      const items: DialSettingItem[] = []
      for (let i: number = 0; i < reply.listItem.length; i++) {
        const source = reply.listItem[i]
        const item = new DialSettingItem()
        item.name = CommonUtils.protoBytesToString(source.dialName)
        CreekLogger.info('DialSettingPage',
          `watch dial: name=${item.name}, type=${source.dialType}, size=${source.dialSize}`)
        item.dialType = source.dialType
        item.version = source.version
        item.dialSize = source.dialSize
        item.current = item.name === currentName
        item.thumbnail = this.loadThumbnail(item.name)
        items.push(item)
      }
      this.dials = items
      const currentIndex: number = items.findIndex((item: DialSettingItem): boolean => item.current)
      this.selectedIndexes = []
      if (currentIndex >= 0) {
        this.selectedIndexes.push(currentIndex)
      }
      this.statusText = items.length > 0
        ? `共 ${items.length} 个表盘，当前表盘：${currentName || '未知'}`
        : '当前手表没有表盘'
    }, (code: number, message: string): void => {
      CreekLogger.error('DialSettingPage', `getWatchDial failed: ${code}, %{public}s`, message)
      this.statusText = `获取表盘失败(${code}): ${message}`
      ToastUtil.show('获取表盘失败')
    })
  }

  /** 获取全部选中的表盘名 */
  private selectedDialNames(): string[] {
    const names: string[] = []
    for (const index of this.selectedIndexes) {
      if (index >= 0 && index < this.dials.length) {
        names.push(this.dials[index].name)
      }
    }
    return names
  }

  /** 立即更新当前表盘标记 */
  private markCurrent(name: string): void {
    const items: DialSettingItem[] = []
    let currentIndex: number = -1
    for (let i: number = 0; i < this.dials.length; i++) {
      const source = this.dials[i]
      const item = new DialSettingItem()
      item.name = source.name
      item.dialType = source.dialType
      item.version = source.version
      item.dialSize = source.dialSize
      item.thumbnail = source.thumbnail
      item.current = source.name === name
      if (item.current) {
        currentIndex = i
      }
      items.push(item)
    }
    this.dials = items
    this.selectedIndexes = currentIndex >= 0 ? [currentIndex] : []
  }

  /** 设置表盘，一次只能设置一个 */
  private setDial(): void {
    const names: string[] = this.selectedDialNames()
    if (names.length === 0 || this.operating) {
      return
    }
    if (names.length > 1) {
      ToastUtil.show('一次只能设置一个表盘')
      return
    }
    const name: string = names[0]
    this.operating = true
    this.statusText = `正在设置表盘：${name}`
    const manager: WatchDialManagerCompat = CreekManager.instance as WatchDialManagerCompat
    manager.setWatchDial([name], (ok: boolean): void => {
      this.operating = false
      this.statusText = ok ? `设置成功：${name}` : `设置失败：${name}`
      ToastUtil.show(ok ? '设置成功' : '设置失败')
      if (ok) {
        this.markCurrent(name)
      }
    }, (code: number, message: string): void => {
      this.operating = false
      this.statusText = `设置失败(${code}): ${message}`
      CreekLogger.error('DialSettingPage', `setWatchDial failed: ${code}, %{public}s`, message)
      ToastUtil.show('设置失败')
    })
  }

  /** 批量删除选中的表盘 */
  private deleteDial(): void {
    const names: string[] = this.selectedDialNames()
    if (names.length === 0 || this.operating) {
      return
    }
    this.operating = true
    this.statusText = `正在删除表盘：${names.join(', ')}`
    const manager: WatchDialManagerCompat = CreekManager.instance as WatchDialManagerCompat
    manager.delWatchDial(names, (ok: boolean): void => {
      this.operating = false
      this.statusText = ok ? `删除成功：${names.join(', ')}` : `删除失败：${names.join(', ')}`
      ToastUtil.show(ok ? '删除成功' : '删除失败')
      if (ok) {
        this.loadDials()
      }
    }, (code: number, message: string): void => {
      this.operating = false
      this.statusText = `删除失败(${code}): ${message}`
      CreekLogger.error('DialSettingPage', `delWatchDial failed: ${code}, %{public}s`, message)
      ToastUtil.show('删除失败')
    })
  }

  /** 将表盘类型转换为展示文本 */
  private dialTypeName(dialType: number): string {
    if (dialType === 1) {
      return '普通云表盘'
    }
    if (dialType === 2) {
      return '照片表盘'
    }
    if (dialType === 3) {
      return '壁纸表盘'
    }
    if (dialType === 4) {
      return '自定义表盘'
    }
    if (dialType === 5) {
      return '普通+息屏'
    }
    if (dialType === 6) {
      return '常规息屏'
    }
    return `类型${dialType}`
  }

  /** 切换表盘选中状态 */
  private toggleSelect(index: number): void {
    const position: number = this.selectedIndexes.indexOf(index)
    if (position >= 0) {
      this.selectedIndexes.splice(position, 1)
    } else {
      this.selectedIndexes.push(index)
    }
  }

  /** 表盘列表组件 */
  @Builder
  DialList() {
    Column() {
      Text('手表表盘')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ColorUtils.TEXT_PRIMARY)
        .width('100%')

      if (this.dials.length === 0) {
        Text('暂无表盘')
          .fontSize(13)
          .fontColor(ColorUtils.TEXT_TERTIARY)
          .margin({ top: 16 })
      } else {
        ForEach(this.dials, (item: DialSettingItem, index: number): void => {
          Row({ space: 10 }) {
            if (item.thumbnail !== null) {
              Image(item.thumbnail as image.PixelMap)
                .width(50)
                .height(50)
                .borderRadius(8)
            } else {
              Column() {
                Text('表盘')
                  .fontSize(11)
                  .fontColor(ColorUtils.TEXT_TERTIARY)
              }
              .width(50)
              .height(50)
              .backgroundColor(ColorUtils.SURFACE_LIGHT)
              .borderRadius(8)
              .justifyContent(FlexAlign.Center)
            }

            Column() {
              Text(item.name.length > 0 ? item.name : '未命名表盘')
                .fontSize(14)
                .fontColor(ColorUtils.TEXT_PRIMARY)
              Text(`${this.dialTypeName(item.dialType)} · v${item.version} · ${CommonUtils.formatBytes(item.dialSize)}`)
                .fontSize(11)
                .fontColor(ColorUtils.TEXT_TERTIARY)
                .margin({ top: 3 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            if (item.current) {
              Text('当前')
                .fontSize(11)
                .fontColor(ColorUtils.PRIMARY_BLUE)
                .margin({ right: 8 })
            }
          }
          .width('100%')
          .padding(12)
          .margin({ top: 8 })
          .backgroundColor(this.selectedIndexes.indexOf(index) >= 0
            ? ColorUtils.SURFACE_TINT_BLUE : ColorUtils.WHITE)
          .borderWidth(this.selectedIndexes.indexOf(index) >= 0 ? 2 : 1)
          .borderColor(this.selectedIndexes.indexOf(index) >= 0
            ? ColorUtils.PRIMARY_BLUE : ColorUtils.SURFACE_MUTED)
          .borderRadius(10)
          .onClick(() => this.toggleSelect(index))
        }, (item: DialSettingItem, index: number): string =>
        `${index}-${item.name}-${item.current ? 1 : 0}`)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(ColorUtils.WHITE)
    .borderRadius(14)
  }

  /** 构建表盘设置页面 */
  build() {
    Column() {
      Row({ space: 12 }) {
        Button('设置表盘')
          .layoutWeight(1)
          .height(42)
          .backgroundColor(ColorUtils.PRIMARY_BLUE)
          .fontColor(ColorUtils.WHITE)
          .enabled(!this.operating && this.selectedIndexes.length > 0)
          .onClick(() => this.setDial())

        Button('删除表盘')
          .layoutWeight(1)
          .height(42)
          .backgroundColor(ColorUtils.SURFACE_TINT_BLUE)
          .fontColor(ColorUtils.PRIMARY_BLUE)
          .enabled(!this.operating && this.selectedIndexes.length > 0)
          .onClick(() => this.deleteDial())
      }
      .width('100%')
      .margin({ bottom: 12 })

      Text(this.statusText)
        .fontSize(12)
        .fontColor(ColorUtils.TEXT_SECONDARY)
        .width('100%')
        .margin({ bottom: 12 })

      Scroll() {
        this.DialList()
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(ColorUtils.PAGE_BACKGROUND)
  }
}
