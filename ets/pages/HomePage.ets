import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LostItem, ItemType, ItemStatus, User, Message, FollowedItem } from '../model/DataModel';
import { PreferencesUtil } from '../common/utils/PreferencesUtil';
import { LostItemCard } from '../components/LostItemCard';

interface BannerItem {
  id: number;
  image: Resource;
  title: string;
}

@Entry
@Component
struct HomePage {
  @State currentTab: number = 0;
  @State lostItems: LostItem[] = [];
  @State foundItems: LostItem[] = [];
  @State completedItems: LostItem[] = [];
  @StorageProp('currentMode') currentMode: number = 0;
  @State isLoading: boolean = true;
  @State currentBannerIndex: number = 0;
  private tabsController: TabsController = new TabsController();
  private prefUtil: PreferencesUtil | null = null;
  
  private bannerData: Array<BannerItem> = [
    { id: 1, image: $r('app.media.image1'), title: '校园失物招领' },
    { id: 2, image: $r('app.media.image2'), title: '共建和谐校园' },
    { id: 3, image: $r('app.media.image3'), title: '失物信息早知道' }
  ];

  async aboutToAppear() {
    if (!HomePage.prefUtil) {
      HomePage.prefUtil = await PreferencesUtil.getInstance(getContext(this));
    }
    this.prefUtil = HomePage.prefUtil;
    this.currentMode = AppStorage.get('currentMode') as number;
    this.loadData();
  }

  static prefUtil: PreferencesUtil | null = null;

  async clearCompletedItems() {
    if (this.prefUtil) {
      await this.prefUtil.putArray('completedItems', []);
      this.loadData();
      promptAction.showToast({ message: '已清理所有已完成记录' });
    }
  }

  async loadData() {
    console.info('HomePage: loadData called');
    this.isLoading = true;

    if (this.prefUtil) {
      const savedLostItems = await this.prefUtil.getArray<LostItem>('lostItems', []);
      const savedFoundItems = await this.prefUtil.getArray<LostItem>('foundItems', []);
      const savedCompletedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
      console.info('HomePage: Loaded lostItems count: ' + savedLostItems.length);
      console.info('HomePage: Loaded foundItems count: ' + savedFoundItems.length);

      this.lostItems = savedLostItems;
      this.foundItems = savedFoundItems;
      this.completedItems = savedCompletedItems;
    } else {
      console.warn('HomePage: prefUtil is null');
      this.lostItems = [];
      this.foundItems = [];
      this.completedItems = [];
    }

    this.isLoading = false;
  }

  goToPublish() {
    router.push({ url: 'pages/PublishPage' });
  }

  goToSearch() {
    router.push({ url: 'pages/SearchPage' });
  }

  goToProfile() {
    router.push({ url: 'pages/ProfilePage' });
  }

  goToDetail(item: LostItem) {
    router.push({
      url: 'pages/DetailPage',
      params: { item: JSON.stringify(item) }
    });
  }

  async addMessageToUser(userId: string, item: LostItem, messageType: string) {
    if (this.prefUtil) {
      const messages = await this.prefUtil.getArray<Message>('userMessages', []);
      let title = '';
      let content = '';
      if (messageType === 'returned') {
        if (item.type === ItemType.LOST) {
          title = '失主已找回物品';
          content = `您发布的"${item.title}"已被标记为已找回，失主已找回物品。`;
        } else {
          title = '物品已归还失主';
          content = `您发布的"${item.title}"已被标记为已认领，物品已归还失主。`;
        }
      } else if (messageType === 'claimed') {
        if (item.type === ItemType.LOST) {
          title = '失主已找回物品';
          content = `您发布的"${item.title}"已被标记为已找回，失主已找回物品。`;
        } else {
          title = '物品已归还失主';
          content = `您发布的"${item.title}"已被标记为已认领，物品已归还失主。`;
        }
      }
      const newMessage: Message = {
        id: Date.now().toString(),
        title: title,
        content: content,
        itemId: item.id,
        fromUserId: 'system',
        toUserId: item.publisherId,
        type: messageType,
        isRead: false,
        createdAt: new Date()
      };
      messages.unshift(newMessage);
      await this.prefUtil.putArray('userMessages', messages);
    }
  }
  async addMessageToFollowers(item: LostItem, messageType: string, title: string, content: string): Promise<void> {
    if (!this.prefUtil) return;
    const followedItems = await this.prefUtil.getArray<FollowedItem>('followedItems', []);
    const followers = followedItems.filter((f: FollowedItem) => f.itemId === item.id);
    
    const messages = await this.prefUtil.getArray<Message>('userMessages', []);
    
    for (const follower of followers) {
      const newMessage: Message = {
        id: Date.now().toString() + Math.random().toString(36).substr(2, 9),
        title: title,
        content: content,
        itemId: item.id,
        fromUserId: item.publisherId,
        toUserId: follower.publisherId,
        type: messageType,
        isRead: false,
        createdAt: new Date()
      };
      messages.unshift(newMessage);
    }
    
    // 对于当前用户，显示弹窗提醒（只显示一次）
    if (followers.length > 0) {
      // 简化弹窗逻辑，只显示确定按钮
      promptAction.showDialog({
        title: title,
        message: content,
        buttons: [
          {
            text: '确定',
            color: '#007AFF'
          }
        ]
      });
    }
    
    // 同时添加一条系统消息到消息中心，供所有用户查看
    const systemMessage: Message = {
      id: Date.now().toString() + Math.random().toString(36).substr(2, 9),
      title: title,
      content: content,
      itemId: item.id,
      fromUserId: 'system',
      toUserId: 'all',
      type: messageType,
      isRead: false,
      createdAt: new Date()
    };
    messages.unshift(systemMessage);
    
    await this.prefUtil.putArray('userMessages', messages);
  }

  async markAsReturned(item: LostItem) {
    if (this.prefUtil) {
      const itemListKey = item.type === ItemType.LOST ? 'lostItems' : 'foundItems';
      const items = await this.prefUtil.getArray<LostItem>(itemListKey, []);
      const index = items.findIndex((i: LostItem) => i.id === item.id);
      if (index !== -1) {
        items.splice(index, 1);
        await this.prefUtil.putArray(itemListKey, items);
      }
      const oldStatus = item.status;
      item.status = ItemStatus.RETURNED;
      const completedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
      completedItems.unshift(item);
      if (completedItems.length > 15) {
        completedItems.splice(15);
      }
      await this.prefUtil.putArray('completedItems', completedItems);
      await this.addMessageToUser(item.publisherId, item, 'returned');
      
      if (item.type === ItemType.LOST && oldStatus === ItemStatus.LOST) {
        await this.addMessageToFollowers(
          item,
          'found',
          '🔔 有人找到了失物',
          `您关注的"${item.title}"已被找到，失主已找回物品！`
        );
      }
      
      this.loadData();
      promptAction.showToast({ message: '失主已找回物品' });
    }
  }

  async markAsClaimed(item: LostItem) {
    if (this.prefUtil) {
      const itemListKey = item.type === ItemType.LOST ? 'lostItems' : 'foundItems';
      const items = await this.prefUtil.getArray<LostItem>(itemListKey, []);
      const index = items.findIndex((i: LostItem) => i.id === item.id);
      if (index !== -1) {
        items.splice(index, 1);
        await this.prefUtil.putArray(itemListKey, items);
      }
      const oldStatus = item.status;
      item.status = ItemStatus.CLAIMED;
      const completedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
      completedItems.unshift(item);
      if (completedItems.length > 15) {
        completedItems.splice(15);
      }
      await this.prefUtil.putArray('completedItems', completedItems);
      await this.addMessageToUser(item.publisherId, item, 'claimed');
      
      if (item.type === ItemType.FOUND && oldStatus === ItemStatus.FOUND) {
        await this.addMessageToFollowers(
          item,
          'claimed',
          '🔔 物品已被认领',
          `您关注的"${item.title}"已被认领，物品已归还失主！`
        );
      }
      
      this.loadData();
      promptAction.showToast({ message: '物品已归还失主' });
    }
  }

  async syncToCompleted() {
    if (this.prefUtil) {
      let lostItems = await this.prefUtil.getArray<LostItem>('lostItems', []);
      let foundItems = await this.prefUtil.getArray<LostItem>('foundItems', []);
      let completedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
      const existingIds = new Set(completedItems.map((item: LostItem) => item.id));

      const newCompleted: LostItem[] = [];

      lostItems = lostItems.filter((item: LostItem) => {
        if (existingIds.has(item.id)) {
          return false;
        }
        if (item.status === ItemStatus.RETURNED) {
          newCompleted.push(item);
          return false;
        }
        return true;
      });

      foundItems = foundItems.filter((item: LostItem) => {
        if (existingIds.has(item.id)) {
          return false;
        }
        if (item.status === ItemStatus.CLAIMED) {
          newCompleted.push(item);
          return false;
        }
        return true;
      });

      completedItems = [...newCompleted, ...completedItems].slice(0, 15);

      await this.prefUtil.putArray('lostItems', lostItems);
      await this.prefUtil.putArray('foundItems', foundItems);
      await this.prefUtil.putArray('completedItems', completedItems);
      this.loadData();
      promptAction.showToast({ message: '同步完成，已移动' + newCompleted.length + '条记录' });
    }
  }
  // @Builder
  // TabBarBuilder(title: string, index: number) {
  //   Column() {
  //     Text(title)
  //       .fontSize(16)
  //       .fontColor(this.currentTab === index ? '#007AFF' : '#666666')
  //       .fontWeight(this.currentTab === index ? FontWeight.Medium : FontWeight.Normal)
  //       .margin({ bottom: 8 })
  //     Divider()
  //       .height(2)
  //       .width('100%')
  //       .backgroundColor(this.currentTab === index ? '#007AFF' : 'transparent')
  //       .margin({ top: 0 })
  //   }
  //   .width('100%')
  //   .height('100%')
  //   .justifyContent(FlexAlign.Center)
  // }

  build() {
    Column() {
      Row() {
        Column() {
          Text('校园失物招领')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Row() {
          Column() {
            Text('🔍')
              .fontSize(22)
          }
          .width(40)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.goToSearch())

          Column() {
            Text('🔄')
              .fontSize(22)
          }
          .width(40)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.syncToCompleted())

          Column() {
            Text('➕')
              .fontSize(22)
          }
          .width(40)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.goToPublish())

          Column() {
            Text('👤')
              .fontSize(22)
          }
          .width(40)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => this.goToProfile())
        }
      }
      .width('100%')
      .padding({ left: 20, right: 16, top: 16, bottom: 12 })
      .backgroundColor(this.currentMode === 1 ? '#000000' : '#FFFFFF')

      // 轮播图
      Swiper()
      {
        ForEach(this.bannerData, (item: BannerItem) => {
          Image(item.image)
            .width('100%')
            .height(180)
            .objectFit(3)
            .borderRadius(16)
        }, (item: BannerItem) => item.id.toString())
      }
      .width('100%')
      .height(180)
      .padding({ left: 20, right: 20, top: 12, bottom: 12 })
      .index(this.currentBannerIndex)
      .autoPlay(true)
      .interval(3000)
      .indicator(true)

      Row() {
        Column() {
          Text('失物信息')
            .fontSize(16)
            .fontColor(this.currentTab === 0 ? '#007AFF' : (this.currentMode === 1 ? '#999999' : '#86868B'))
            .fontWeight(this.currentTab === 0 ? FontWeight.Bold : FontWeight.Medium)
            .margin({ bottom: 10 })
          Divider()
            .height(3)
            .width('100%')
            .backgroundColor(this.currentTab === 0 ? '#007AFF' : 'transparent')
            .margin({ top: 0 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .onClick(() => {
          this.currentTab = 0;
          this.tabsController.changeIndex(0);
        })

        Column() {
          Text('招领信息')
            .fontSize(16)
            .fontColor(this.currentTab === 1 ? '#007AFF' : (this.currentMode === 1 ? '#999999' : '#86868B'))
            .fontWeight(this.currentTab === 1 ? FontWeight.Bold : FontWeight.Medium)
            .margin({ bottom: 10 })
          Divider()
            .height(3)
            .width('100%')
            .backgroundColor(this.currentTab === 1 ? '#007AFF' : 'transparent')
            .margin({ top: 0 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .onClick(() => {
          this.currentTab = 1;
          this.tabsController.changeIndex(1);
        })

        Column() {
          Text('已完成')
            .fontSize(16)
            .fontColor(this.currentTab === 2 ? '#007AFF' : (this.currentMode === 1 ? '#999999' : '#86868B'))
            .fontWeight(this.currentTab === 2 ? FontWeight.Bold : FontWeight.Medium)
            .margin({ bottom: 10 })
          Divider()
            .height(3)
            .width('100%')
            .backgroundColor(this.currentTab === 2 ? '#007AFF' : 'transparent')
            .margin({ top: 0 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .onClick(() => {
          this.currentTab = 2;
          this.tabsController.changeIndex(2);
        })
      }
      .width('100%')
      .height(48)
      .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')

      Tabs({
        barPosition: BarPosition.Start,
        index: this.currentTab,
        controller: this.tabsController
      }) {
        TabContent() {
          if (this.isLoading) {
            LoadingProgress()
              .width(50)
              .height(50)
              .color('#007AFF')
              .margin({ top: 100 })
          } else if (this.lostItems.length === 0) {
            Column() {
              Text('📭')
                .fontSize(96)
                .margin({ top: 120 })
              Text('暂无失物信息')
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                .margin({ top: 16 })
            }
            .width('100%')
          } else {
            List() {
              ForEach(this.lostItems, (item: LostItem) => {
                ListItem() {
                  LostItemCard({ item: item })
                }
                .onClick(() => this.goToDetail(item))
              }, (item: LostItem) => item.id)
            }
            .width('100%')
            .height('100%')
            .padding({ left: 20, right: 20, top: 16 })
          }
        }
        .backgroundColor(this.currentMode === 1 ? '#000000' : '#F5F5F7')

        TabContent() {
          if (this.isLoading) {
            LoadingProgress()
              .width(50)
              .height(50)
              .color('#007AFF')
              .margin({ top: 100 })
          } else if (this.foundItems.length === 0) {
            Column() {
              Text('📭')
                .fontSize(96)
                .margin({ top: 120 })
              Text('暂无招领信息')
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                .margin({ top: 16 })
            }
            .width('100%')
          } else {
            List() {
              ForEach(this.foundItems, (item: LostItem) => {
                ListItem() {
                  LostItemCard({ item: item })
                }
                .onClick(() => this.goToDetail(item))
              }, (item: LostItem) => item.id)
            }
            .width('100%')
            .height('100%')
            .padding({ left: 20, right: 20, top: 16 })
          }
        }
        .backgroundColor(this.currentMode === 1 ? '#000000' : '#F5F5F7')

        TabContent() {
          if (this.isLoading) {
            LoadingProgress()
              .width(50)
              .height(50)
              .color('#007AFF')
              .margin({ top: 100 })
          } else if (this.completedItems.length === 0) {
            Column() {
              Text('📭')
                .fontSize(96)
                .margin({ top: 120 })
              Text('暂无已完成信息')
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                .margin({ top: 16 })
            }
            .width('100%')
          } else {
            Column() {
              Row() {
                Text('共' + this.completedItems.length + '条记录')
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                  .layoutWeight(1)
                Text('清理数据')
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FF3B30')
                  .onClick(() => this.clearCompletedItems())
              }
              .width('100%')
              .padding({ left: 20, right: 20, top: 12, bottom: 12 })

              List() {
              ForEach(this.completedItems, (item: LostItem) => {
                ListItem() {
                  LostItemCard({ item: item })
                }
                .onClick(() => this.goToDetail(item))
              }, (item: LostItem) => item.id)
            }
              .width('100%')
              .layoutWeight(1)
              .padding({ left: 20, right: 20 })
            }
            .width('100%')
            .height('100%')
          }
        }
        .backgroundColor(this.currentMode === 1 ? '#000000' : '#F5F5F7')
      }
      .width('100%')
      .layoutWeight(1)
      .barHeight(0)
      .onChange((index: number) => {
        this.currentTab = index;
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentMode === 1 ? '#000000' : '#FFFFFF')
  }
}