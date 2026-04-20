// widget/LostWidgetPage.ets
import formBindingData from '@ohos.app.form.formBindingData';

interface RecentItem {
  title: string;
  location: string;
  time: string;
}

interface FormData {
  title?: string;
  lostCount?: number;
  foundCount?: number;
  recentItems?: RecentItem[];
}
@Component
struct LostWidgetPage {
  @LocalStorageProp('textPrimary') textPrimaryColor: string = '#1D1D1F';
  @LocalStorageProp('textSecondary') textSecondaryColor: string = '#86868B';
  @LocalStorageProp('widgetBackground') widgetBackgroundColor: string = '#FFFFFF';
  @LocalStorageProp('dividerColor') dividerColor: string = '#E5E5EA';
  @LocalStorageProp('primaryColor') primaryColor: string = '#007AFF';
  @LocalStorageProp('lostColor') lostColor: string = '#FF6B6B';
  @LocalStorageProp('foundColor') foundColor: string = '#4ECDC4';

  @State title: string = '校园失物招领';
  @State lostCount: number = 3;
  @State foundCount: number = 2;
  @State recentItems: RecentItem[] = [
    { title: '蓝色书包', location: '图书馆', time: '2小时前' },
    { title: '校园卡', location: '食堂', time: '昨天' }
  ];

  aboutToAppear() {
    // 小组件数据由 FormExtensionAbility 管理
    // 这里使用默认值，后续会由 onUpdateForm 方法更新
  }

  build() {
    Column() {
      Column() {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.textPrimaryColor)
          .margin({ top: 8, left: 12 })

        Row() {
          Column() {
            Text('📖')
              .fontSize(20)
            Text(`失物 ${this.lostCount}`)
              .fontSize(12)
              .fontColor(this.textSecondaryColor)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)

          Column() {
            Text('🔍')
              .fontSize(20)
            Text(`招领 ${this.foundCount}`)
              .fontSize(12)
              .fontColor(this.textSecondaryColor)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .margin({ top: 12, bottom: 12 })

        Divider()
          .height(1)
          .color(this.dividerColor)

        Text('快速发布')
          .fontSize(14)
          .fontColor(this.primaryColor)
          .margin({ top: 8, bottom: 8 })
          .onClick(() => {
            // 跳转到发布页面
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: {
                targetPage: 'pages/PublishPage'
              }
            });
          })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.widgetBackgroundColor)
      .borderRadius(16)
    }
  }
}

@Entry
@Component
struct LostWidgetCard {
  @LocalStorageProp('textPrimary') textPrimaryColor: string = '#1D1D1F';
  @LocalStorageProp('textSecondary') textSecondaryColor: string = '#86868B';
  @LocalStorageProp('widgetBackground') widgetBackgroundColor: string = '#FFFFFF';
  @LocalStorageProp('dividerColor') dividerColor: string = '#E5E5EA';
  @LocalStorageProp('primaryColor') primaryColor: string = '#007AFF';
  @LocalStorageProp('lostColor') lostColor: string = '#FF6B6B';
  @LocalStorageProp('foundColor') foundColor: string = '#4ECDC4';

  @State title: string = '校园失物招领';
  @State lostCount: number = 3;
  @State foundCount: number = 2;
  @State recentItems: RecentItem[] = [
    { title: '蓝色书包', location: '图书馆', time: '2小时前' },
    { title: '校园卡', location: '食堂', time: '昨天' }
  ];

  aboutToAppear() {
    // 小组件数据由 FormExtensionAbility 管理
    // 这里使用默认值，后续会由 onUpdateForm 方法更新
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.textPrimaryColor)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      // 统计数据
      Row() {
        Column() {
          Text(this.lostCount.toString())
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.lostColor)
          Text('失物')
            .fontSize(12)
            .fontColor(this.textSecondaryColor)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)

        Divider()
          .vertical(true)
          .height(40)
          .color(this.dividerColor)

        Column() {
          Text(this.foundCount.toString())
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.foundColor)
          Text('招领')
            .fontSize(12)
            .fontColor(this.textSecondaryColor)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      Divider()
        .height(1)
        .color(this.dividerColor)
        .margin({ left: 16, right: 16 })

      // 最近记录
      Column() {
        Row() {
          Text('最近记录')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.textSecondaryColor)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 8 })

        ForEach(this.recentItems, (item: RecentItem) => {
          Row() {
            Column() {
              Text(item.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.textPrimaryColor)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })

              Text(`${item.location} · ${item.time}`)
                .fontSize(12)
                .fontColor(this.textSecondaryColor)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onClick(() => {
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: {
                targetPage: 'pages/HomePage'
              }
            });
          })
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Blank()

      // 底部按钮
      Row() {
        Button('快速发布')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryColor)
          .backgroundColor('transparent')
          .layoutWeight(1)
          .onClick(() => {
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: {
                targetPage: 'pages/PublishPage'
              }
            });
          })

        Divider()
          .vertical(true)
          .height(24)
          .color(this.dividerColor)

        Button('查看全部')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryColor)
          .backgroundColor('transparent')
          .layoutWeight(1)
          .onClick(() => {
            postCardAction(this, {
              action: 'router',
              abilityName: 'EntryAbility',
              params: {
                targetPage: 'pages/HomePage'
              }
            });
          })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.widgetBackgroundColor)
    .borderRadius(16)
  }
}