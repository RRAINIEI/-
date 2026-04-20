import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LostItem, ItemType, ItemStatus, User, Message, FollowedItem } from '../model/DataModel';
import { PreferencesUtil } from '../common/utils/PreferencesUtil';

@Entry
@Component
struct DetailPage {
  @State private item: LostItem | null = null;
  @State private currentUser: User | null = null;
  @State private isLoading: boolean = true;
  @State private isFollowing: boolean = false;
  @State private followersCount: number = 0;
  @State private loadingText: string = '加载中...';
  private prefUtil: PreferencesUtil | null = null;

  async aboutToAppear() {
    try {
      this.loadingText = '加载详情...';
      
      const params = router.getParams() as Record<string, string>;
      
      if (params) {
        if (params.item) {
          // 旧格式：完整的 item 对象
          const itemString = params.item;
          this.item = JSON.parse(itemString) as LostItem;
        } else if (params.itemId) {
          // 新格式：只传递 itemId，需要从本地存储中加载
          const itemId = params.itemId;
          this.loadingText = '根据ID加载详情...';
          
          // 从本地存储中加载物品信息
          this.prefUtil = await PreferencesUtil.getInstance(getContext(this));
          if (this.prefUtil) {
            // 检查所有可能的物品列表
            const lostItems = await this.prefUtil.getArray<LostItem>('lostItems', []);
            const foundItems = await this.prefUtil.getArray<LostItem>('foundItems', []);
            const completedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
            
            // 查找对应的物品
            let foundItem: LostItem | undefined;
            foundItem = lostItems.find(item => item.id === itemId);
            if (!foundItem) {
              foundItem = foundItems.find(item => item.id === itemId);
            }
            if (!foundItem) {
              foundItem = completedItems.find(item => item.id === itemId);
            }
            
            if (foundItem) {
              this.item = foundItem;
            } else {
              throw new Error('未找到物品信息');
            }
          }
        } else {
          throw new Error('未找到详情信息');
        }
        
        this.loadingText = '检查关注状态...';
      } else {
        throw new Error('未找到详情信息');
      }
      
      // 确保 prefUtil 已初始化
      if (!this.prefUtil) {
        this.prefUtil = await PreferencesUtil.getInstance(getContext(this));
      }
      
      if (this.prefUtil) {
        const userInfoStr = await this.prefUtil.getString('userInfo', '');
        if (userInfoStr) {
          this.currentUser = JSON.parse(userInfoStr) as User;
        }
        await this.checkFollowStatus();
      }
    } catch (error) {
      console.error('详情页加载失败:', error);
      promptAction.showToast({ message: '加载失败，请返回重试', duration: 2000 });
    } finally {
      this.isLoading = false;
    }
  }

  onPageHide() {
    // 页面隐藏时清理资源
    this.item = null;
    this.currentUser = null;
  }

  async checkFollowStatus() {
    if (!this.prefUtil || !this.item || !this.currentUser) return;
    
    try {
      const followedItems = await this.prefUtil.getArray<FollowedItem>('followedItems', []);
      const existingFollow = followedItems.find((f: FollowedItem) => f.itemId === this.item?.id);
      this.isFollowing = !!existingFollow;
      const followersList = followedItems.filter((f: FollowedItem) => f.itemId === this.item?.id);
      this.followersCount = followersList.length;
    } catch (error) {
      console.error('检查关注状态失败:', error);
    }
  }

  async toggleFollow() {
    if (!this.prefUtil || !this.item || !this.currentUser) {
      promptAction.showToast({ message: '请先登录', duration: 2000 });
      return;
    }
    
    try {
      const followedItems = await this.prefUtil.getArray<FollowedItem>('followedItems', []);
      
      if (this.isFollowing) {
        const index = followedItems.findIndex((f: FollowedItem) => 
          f.itemId === this.item?.id && f.publisherId === this.currentUser?.id);
        if (index !== -1) {
          followedItems.splice(index, 1);
          await this.prefUtil.putArray('followedItems', followedItems);
          this.isFollowing = false;
          this.followersCount--;
          promptAction.showDialog({
            title: '取消关注',
            message: '您已取消关注此信息，后续将不再收到相关提醒',
            buttons: [
              {
                text: '确定',
                color: '#007AFF'
              }
            ]
          });
        }
      } else {
        const newFollow: FollowedItem = {
          itemId: this.item.id,
          publisherId: this.currentUser.id,
          publisherName: this.currentUser.username,
          title: this.item.title,
          type: this.item.type,
          followedAt: new Date()
        };
        followedItems.push(newFollow);
        await this.prefUtil.putArray('followedItems', followedItems);
        this.isFollowing = true;
        this.followersCount++;
        promptAction.showDialog({
          title: '关注成功',
          message: '您已关注此信息，有动态会通过弹窗通知您',
          buttons: [
            {
              text: '确定',
              color: '#007AFF'
            }
          ]
        });
      }
    } catch (error) {
      console.error('关注操作失败:', error);
      promptAction.showToast({ message: '操作失败，请稍后重试', duration: 2000 });
    }
  }

  async addMessageToFollowers(item: LostItem, messageType: string, title: string, content: string): Promise<void> {
    if (!this.prefUtil) return;
    
    try {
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
    } catch (error) {
      console.error('添加消息失败:', error);
    }
  }

  private getTypeText(): string {
    if (!this.item) return '';
    return this.item.type === ItemType.LOST ? '失物' : '招领';
  }

  private getTypeColor(): string {
    if (!this.item) return '#999999';
    return this.item.type === ItemType.LOST ? '#FF6B6B' : '#4ECDC4';
  }

  private getStatusText(): string {
    if (!this.item) return '';
    switch (this.item.status) {
      case ItemStatus.LOST: return '寻找中';
      case ItemStatus.FOUND: return '待认领';
      case ItemStatus.CLAIMED: return '已认领';
      case ItemStatus.RETURNED: return '已归还';
      default: return '未知';
    }
  }

  private getStatusColor(): string {
    switch (this.item?.status) {
      case ItemStatus.LOST: return '#FF9800';
      case ItemStatus.FOUND: return '#4CAF50';
      case ItemStatus.CLAIMED: return '#9E9E9E';
      case ItemStatus.RETURNED: return '#2196F3';
      default: return '#999999';
    }
  }

  private contactPublisher() {
    if (!this.item) return;
    promptAction.showToast({
      message: `联系方式: ${this.item.contact}`,
      duration: 3000
    });
  }

  private canMarkAsComplete(): boolean {
    if (!this.item || !this.currentUser) return false;
    // 检查是否是发布者
    return this.item.publisherId === this.currentUser.id;
  }

  async markAsComplete() {
    if (!this.item || !this.prefUtil) return;
    
    try {
      const itemListKey = this.item.type === ItemType.LOST ? 'lostItems' : 'foundItems';
      const items = await this.prefUtil.getArray<LostItem>(itemListKey, []);
      const index = items.findIndex((i: LostItem) => i.id === this.item?.id);
      if (index !== -1) {
        items.splice(index, 1);
        await this.prefUtil.putArray(itemListKey, items);
      }
      
      const oldStatus = this.item.status;
      this.item.status = this.item.type === ItemType.LOST ? ItemStatus.RETURNED : ItemStatus.CLAIMED;
      const completedItems = await this.prefUtil.getArray<LostItem>('completedItems', []);
      completedItems.unshift(this.item);
      if (completedItems.length > 15) {
        completedItems.splice(15);
      }
      await this.prefUtil.putArray('completedItems', completedItems);
      
      if (this.item.type === ItemType.LOST && oldStatus === ItemStatus.LOST) {
        await this.addMessageToFollowers(
          this.item,
          'found',
          '🔔 有人找到了失物',
          `您关注的"${this.item.title}"已被找到，失主已找回物品！`
        );
      } else if (this.item.type === ItemType.FOUND && oldStatus === ItemStatus.FOUND) {
        await this.addMessageToFollowers(
          this.item,
          'claimed',
          '🔔 物品已被认领',
          `您关注的"${this.item.title}"已被认领，物品已归还失主！`
        );
      }
      
      promptAction.showToast({ message: '已标记为完成' });
      setTimeout(() => {
        router.replace({ url: 'pages/HomePage' });
      }, 1000);
    } catch (error) {
      console.error('标记完成失败:', error);
      promptAction.showToast({ message: '操作失败，请稍后重试' });
    }
  }

  private formatDate(date: Date): string {
    const d = new Date(date);
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')} ${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
  }

  build() {
    Column() {
      if (this.isLoading) {
        this.buildLoadingView()
      } else if (!this.item) {
        this.buildErrorPage()
      } else {
        this.buildDetailPage()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private buildLoadingView() {
    Column() {
      LoadingProgress()
        .width(50)
        .height(50)
        .color('#007AFF')

      Text(this.loadingText)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor('#86868B')
        .margin({ top: 16 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private buildErrorPage() {
    Column() {
      Text('❌')
        .fontSize(96)

      Text('加载失败')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#86868B')
        .margin({ top: 24 })

      Text('无法加载详情信息，请返回重试')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#AEAEB2')
        .margin({ top: 12 })

      Button('返回')
        .height(52)
        .backgroundColor('#007AFF')
        .borderRadius(14)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 32 })
        .onClick(() => router.back())
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private buildDetailPage() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      Scroll() {
        Column() {
          // 类型和状态标签
          this.buildTypeStatusRow()

          // 标题
          this.buildTitle()

          // 发布者信息
          this.buildPublisherInfo()

          // 详细信息
          this.buildDetailInfo()

          // 描述
          this.buildDescription()

          // 操作按钮
          this.buildActionButtons()
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 20 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  @Builder
  private buildHeader() {
    Row() {
      Button('←')
        .fontSize(24)
        .backgroundColor('transparent')
        .onClick(() => router.back())

      Text('详情')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1D1D1F')
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      Blank()
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 12 })
    .backgroundColor('#FFFFFF')
  }

  @Builder
  private buildTypeStatusRow() {
    Row() {
      Text(this.getTypeText())
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .padding({ left: 12, right: 12, top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor(this.getTypeColor())

      Text(this.getStatusText())
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .padding({ left: 12, right: 12, top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor(this.getStatusColor())
        .margin({ left: 12 })
    }
    .width('100%')
    .margin({ top: 20 })
  }

  @Builder
  private buildTitle() {
    Text(this.item ? this.item.title : '')
      .fontSize(28)
      .fontWeight(FontWeight.Bold)
      .fontColor('#1D1D1F')
      .width('100%')
      .margin({ top: 24 })
  }

  @Builder
  private buildPublisherInfo() {
    Row() {
      Column() {
        Text('发布者')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#86868B')
        Text(this.item ? this.item.publisherName : '')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1D1D1F')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Column() {
        Text('发布时间')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#86868B')
        Text(this.item ? this.formatDate(this.item.createdAt) : '')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1D1D1F')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .margin({ top: 24 })
    .padding(16)
    .backgroundColor('#F5F5F7')
    .borderRadius(16)
  }

  @Builder
  private buildDetailInfo() {
    if (this.item) {
      this.infoRow('📍 地点', this.item.location)
      this.infoRow('📞 联系方式', this.item.contact)
      if (this.item.category) {
        this.infoRow('📂 分类', this.item.category)
      }
    }
  }

  @Builder
  private buildDescription() {
    Column() {
      Text('📝 详细描述')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1D1D1F')
        .margin({ bottom: 12 })
      Text(this.item ? this.item.description : '')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#86868B')
        .lineHeight(22)
    }
    .width('100%')
    .margin({ top: 24 })
    .padding(16)
    .backgroundColor('#F5F5F7')
    .borderRadius(16)
  }

  @Builder
  private buildActionButtons() {
    Column() {
      Button('📱 联系发布者')
        .width('100%')
        .height(52)
        .backgroundColor('#007AFF')
        .borderRadius(14)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 32, bottom: 12 })
        .onClick(() => this.contactPublisher())

      Button(this.isFollowing ? `✅ 已关注 (${this.followersCount})` : '🔔 关注此信息')
        .width('100%')
        .height(52)
        .backgroundColor(this.isFollowing ? '#4CAF50' : '#FF9800')
        .borderRadius(14)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 12 })
        .onClick(() => this.toggleFollow())

      // 标记完成按钮，只对发布者显示
      if (this.canMarkAsComplete() && this.item && (this.item.status === ItemStatus.LOST || this.item.status === ItemStatus.FOUND)) {
        Button(this.item.type === ItemType.LOST ? '✅ 失主已找回物品' : '✅ 物品已归还失主')
          .width('100%')
          .height(52)
          .backgroundColor('#4CAF50')
          .borderRadius(14)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 32 })
          .onClick(() => this.markAsComplete())
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  private infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#86868B')
        .width(100)

      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1D1D1F')
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .border({
      width: { bottom: 1 },
      color: '#E5E5EA'
    })
  }
}