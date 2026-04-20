import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { PreferencesUtil } from '../common/utils/PreferencesUtil';
import { User, LostItem, ItemType, ItemStatus, Message } from '../model/DataModel';

@Entry
@Component
struct ProfilePage {
  @State userInfo: User | null = null;
  @State myItems: LostItem[] = [];
  @State myMessages: Message[] = [];
  @State selectedTab: number = 0;
  @State isLoading: boolean = true;
  @StorageProp('currentMode') currentMode: number = 0;
  private prefUtil: PreferencesUtil | null = null;
  async aboutToAppear() {
    this.prefUtil = await PreferencesUtil.getInstance(getContext(this));
    if (this.prefUtil) {
      await this.loadUserInfo();
      await this.loadMyItems();
      await this.loadMyMessages();
      this.currentMode = AppStorage.get('currentMode') as number;
    }
    this.isLoading = false;
  }

  async onPageShow() {
    if (this.prefUtil) {
      await this.loadUserInfo();
      await this.loadMyItems();
      await this.loadMyMessages();
    }
  }
  async loadUserInfo() {
    if (!this.prefUtil) return;
    const userInfoStr = await this.prefUtil.getString('userInfo', '');
    if (userInfoStr) {
      const loadedUser: User = JSON.parse(userInfoStr) as User;
      this.userInfo = {
        id: loadedUser.id,
        username: loadedUser.username,
        avatar: loadedUser.avatar,
        phone: loadedUser.phone,
        email: loadedUser.email,
        schoolId: loadedUser.schoolId,
        backgroundColor: loadedUser.backgroundColor || '#FFFFFF'
      };
    } else {
      this.userInfo = {
        id: '1',
        username: '张三',
        avatar: '',
        phone: '13800138000',
        email: 'zhangsan@school.edu',
        schoolId: '20240001',
        backgroundColor: '#FFFFFF'
      };
    }
  }

  async loadMyItems() {
    if (this.prefUtil && this.userInfo) {
      const lostItems = await this.prefUtil.getArray<LostItem>('lostItems', []);
      const foundItems = await this.prefUtil.getArray<LostItem>('foundItems', []);
      const allItems = [...lostItems, ...foundItems];
      this.myItems = allItems.filter((item: LostItem) => item.publisherId === this.userInfo?.id);
    }
  }

  async loadMyMessages() {
    if (this.prefUtil && this.userInfo) {
      const allMessages = await this.prefUtil.getArray<Message>('userMessages', []);
      // 只显示发送给当前用户的消息和系统消息
      this.myMessages = allMessages.filter((message: Message) => 
        message.toUserId === this.userInfo?.id || message.toUserId === 'all'
      );
    }
  }
  async handleLogout() {
    if (!this.prefUtil) return;
    await this.prefUtil.putBoolean('isLogin', false);
    await this.prefUtil.putString('userInfo', '');
    router.replace({ url: 'pages/LoginPage' });
    this.showToast('已退出登录');
  }

  showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  editProfile() {
    router.push({ url: 'pages/EditProfilePage' });
  }

  goToItemDetail(item: LostItem) {
    router.push({
      url: 'pages/DetailPage',
      params: { item: JSON.stringify(item) }
    });
  }

  markMessageRead(message: Message) {
    if (!message.isRead) {
      message.isRead = true;
      this.showToast('已标记为已读');
    }
  }

  async clearAllMessages() {
    if (this.prefUtil) {
      await this.prefUtil.putArray('userMessages', []);
      this.myMessages = [];
      this.showToast('已清除所有消息');
    }
  }

  getStatusText(status: ItemStatus): string {
    switch (status) {
      case ItemStatus.LOST: return '寻找中';
      case ItemStatus.FOUND: return '待认领';
      case ItemStatus.CLAIMED: return '已认领';
      case ItemStatus.RETURNED: return '已归还';
      default: return '未知';
    }
  }

  getStatusColor(status: ItemStatus): string {
    switch (status) {
      case ItemStatus.LOST: return '#FF6B6B';
      case ItemStatus.FOUND: return '#4ECDC4';
      case ItemStatus.CLAIMED: return '#95E77E';
      case ItemStatus.RETURNED: return '#A8E6CF';
      default: return '#999999';
    }
  }

  formatDate(date: Date): string {
    const d = new Date(date);
    const now = new Date();
    const diff = now.getTime() - d.getTime();
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));

    if (days === 0) return '今天';
    if (days === 1) return '昨天';
    if (days < 7) return `${days}天前`;
    return `${d.getMonth() + 1}月${d.getDate()}日`;
  }

  changeAppTheme(mode: number) {
    this.currentMode = mode;
    AppStorage.setOrCreate('currentMode', mode);
    if (this.prefUtil) {
      this.prefUtil.put('currentMode', mode);
    }
  }

  build() {
    Column() {
      Row() {
        Button('←')
          .fontSize(24)
          .backgroundColor('transparent')
          .onClick(() => router.back())

        Text('个人中心')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank()
          .width(40)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 12 })
      .backgroundColor(this.currentMode === 1 ? '#000000' : (this.userInfo?.backgroundColor || '#FFFFFF'))

      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(50)
            .height(50)
            .color('#007AFF')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            Column() {
              Row() {
                if (this.userInfo?.avatar && this.userInfo.avatar.length > 0) {
                  Image(this.userInfo.avatar)
                    .width(100)
                    .height(100)
                    .borderRadius(50)
                    .objectFit(ImageFit.Cover)
                    .margin({ right: 20 })
                } else {
                  Text(this.userInfo?.username?.charAt(0) || '用')
                    .fontSize(40)
                    .fontColor('#FFFFFF')
                    .fontWeight(FontWeight.Bold)
                    .width(100)
                    .height(100)
                    .backgroundColor('#007AFF')
                    .borderRadius(50)
                    .textAlign(TextAlign.Center)
                    .margin({ right: 20 })
                }

                Column() {
                  Text(this.userInfo?.username || '用户名')
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                  Text(this.userInfo?.phone || '手机号')
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                    .margin({ top: 4 })
                  Text(this.userInfo?.email || '邮箱')
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                    .margin({ top: 2 })
                }
                .layoutWeight(1)
              }
              .width('100%')
              .margin({ bottom: 24 })

              Row() {
                Column() {
                  Text('我的发布')
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                  Text(this.myItems.length.toString())
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Center)
                .layoutWeight(1)

                Column() {
                  Text('消息')
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                  Text(this.myMessages.length.toString())
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Center)
                .layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 20, bottom: 20 })
              .backgroundColor(this.currentMode === 1 ? '#2C2C2E' : '#F5F5F7')
              .borderRadius(16)
              .margin({ bottom: 24 })

              Row() {
                Button('编辑资料')
                  .layoutWeight(1)
                  .height(52)
                  .backgroundColor('#007AFF')
                  .fontColor('#FFFFFF')
                  .borderRadius(14)
                  .fontSize(17)
                  .fontWeight(FontWeight.Medium)
                  .margin({ right: 12 })
                  .onClick(() => this.editProfile())

                Button('退出登录')
                  .layoutWeight(1)
                  .height(52)
                  .backgroundColor(this.currentMode === 1 ? '#2C2C2E' : '#F5F5F7')
                  .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                  .borderRadius(14)
                  .fontSize(17)
                  .fontWeight(FontWeight.Medium)
                  .margin({ left: 12 })
                  .onClick(() => this.handleLogout())
              }
              .width('100%')
              .margin({ bottom: 20 })

              // 深浅色模式切换
              Row() {
                Text('深色模式')
                  .fontSize(16)
                  .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                Toggle({ type: ToggleType.Switch, isOn: this.currentMode === 1 })
                  .selectedColor('#007AFF')
                  .onChange((isOn: boolean) => {
                    this.changeAppTheme(isOn ? 1 : 0)
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
            }
            .width('100%')
            .padding(24)
            .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')
            .borderRadius(24)
            .margin({ bottom: 16 })
            .shadow({
              radius: 12,
              color: 'rgba(0, 0, 0, 0.06)',
              offsetX: 0,
              offsetY: 4
            })

            Row() {
              Text('我的发布')
                .fontSize(17)
                .fontWeight(this.selectedTab === 0 ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(this.selectedTab === 0 ? '#007AFF' : (this.currentMode === 1 ? '#999999' : '#86868B'))
                .layoutWeight(1)
                .textAlign(TextAlign.Center)
                .padding(12)
                .onClick(() => this.selectedTab = 0)

              Divider()
                .vertical(true)
                .height(24)
                .color(this.currentMode === 1 ? '#38383A' : '#E5E5EA')

              Text('我的消息')
                .fontSize(17)
                .fontWeight(this.selectedTab === 1 ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(this.selectedTab === 1 ? '#007AFF' : (this.currentMode === 1 ? '#999999' : '#86868B'))
                .layoutWeight(1)
                .textAlign(TextAlign.Center)
                .padding(12)
                .onClick(() => this.selectedTab = 1)
            }
            .width('100%')
            .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')
            .borderRadius(16)
            .margin({ bottom: 16 })

            if (this.selectedTab === 1) {
              Row() {
                Blank()
                Text('清除消息')
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FF3B30')
                  .onClick(() => this.clearAllMessages())
              }
              .width('100%')
              .margin({ bottom: 12 })
            }

            if (this.selectedTab === 0) {
              if (this.myItems.length === 0) {
                Column() {
                  Text('📭')
                    .fontSize(96)
                    .margin({ top: 80 })
                  Text('暂无发布记录')
                    .fontSize(17)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                    .margin({ top: 24 })
                  Button('去发布')
                    .width(140)
                    .height(48)
                    .backgroundColor('#007AFF')
                    .borderRadius(14)
                    .fontSize(17)
                    .fontWeight(FontWeight.Medium)
                    .margin({ top: 24 })
                    .onClick(() => {
                      router.push({ url: 'pages/PublishPage' });
                    })
                }
                .width('100%')
              } else {
                ForEach(this.myItems, (item: LostItem) => {
                  Column() {
                    Row() {
                      Column() {
                        Text(item.type === ItemType.LOST ? '📖 失物' : '🔍 招领')
                          .fontSize(13)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#FFFFFF')
                          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                          .borderRadius(10)
                          .backgroundColor(item.type === ItemType.LOST ? '#FF6B6B' : '#4ECDC4')
                      }

                      Blank()

                      Text(this.getStatusText(item.status))
                        .fontSize(13)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(this.getStatusColor(item.status))
                    }
                    .width('100%')
                    .margin({ bottom: 12 })

                    Text(item.title)
                      .fontSize(17)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
                      .margin({ bottom: 12 })

                    Text(item.description)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')
                  .borderRadius(16)
                  .margin({ bottom: 12 })
                  .onClick(() => this.goToItemDetail(item))
                })
              }
            } else {
              if (this.myMessages.length === 0) {
                Column() {
                  Text('💬')
                    .fontSize(96)
                    .margin({ top: 80 })
                  Text('暂无消息')
                    .fontSize(17)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                    .margin({ top: 24 })
                }
                .width('100%')
              } else {
                ForEach(this.myMessages, (message: Message) => {
                  Column() {
                    Row() {
                      Column() {
                        Text(message.title)
                          .fontSize(17)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')

                          Text(message.content)
                            .fontSize(15)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
                            .margin({ top: 4 })
                            .maxLines(2)
                            .textOverflow({ overflow: TextOverflow.Ellipsis })

                          Text(this.formatDate(message.createdAt))
                            .fontSize(13)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(this.currentMode === 1 ? '#999999' : '#AEAEB2')
                            .margin({ top: 10 })
                      }
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)

                      if (!message.isRead) {
                        Column() {
                          Circle()
                            .width(10)
                            .height(10)
                            .fill('#FF6B6B')
                        }
                        .width(24)
                        .height(24)
                        .justifyContent(FlexAlign.Start)
                      }
                    }
                    .width('100%')
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')
                  .borderRadius(16)
                  .margin({ bottom: 12 })
                  .onClick(() => this.markMessageRead(message))
                })
              }
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20 })
        }
        .scrollBar(BarState.Auto)
        .layoutWeight(1)
        .backgroundColor(this.currentMode === 1 ? '#000000' : '#F5F5F7')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentMode === 1 ? '#000000' : (this.userInfo?.backgroundColor || '#FFFFFF'))
  }
}