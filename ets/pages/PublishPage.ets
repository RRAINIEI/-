import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LostItem, ItemType, ItemStatus, User } from '../model/DataModel';
import { PreferencesUtil } from '../common/utils/PreferencesUtil';

const categories: string[] = ['证件', '电子产品', '包包', '衣物', '雨具', '学习用品', '生活用品', '其他'];

@CustomDialog
struct CategoryPickerDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: '' });
  @Link selectedCategory: string;

  build() {
    Column() {
      Text('选择分类')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1D1D1F')
        .padding({ left: 20, right: 20, top: 20, bottom: 16 })

      Divider().color('#E5E5EA')

      List() {
        ForEach(categories, (cat: string) => {
          ListItem() {
            Row() {
              Text(cat)
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.selectedCategory === cat ? '#007AFF' : '#1D1D1F')
                .layoutWeight(1)

              if (this.selectedCategory === cat) {
                Text('✓')
                  .fontSize(17)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#007AFF')
              }
            }
            .width('100%')
            .padding({ left: 20, right: 20, top: 16, bottom: 16 })
            .onClick(() => {
              this.selectedCategory = cat;
              this.controller.close();
            })
          }
        }, (cat: string) => cat)
      }
      .width('100%')
      .height(320)
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius({ topLeft: 20, topRight: 20 })
  }
}

@Entry
@Component
struct PublishPage {
  @State title: string = '';
  @State description: string = '';
  @State location: string = '';
  @State contact: string = '';
  @State selectedType: number = 0;
  @State category: string = '';
  @State isLoading: boolean = false;
  private prefUtil: PreferencesUtil | null = null;
  private categoryDialogController: CustomDialogController = new CustomDialogController({
    builder: CategoryPickerDialog({ selectedCategory: $category }),
    alignment: DialogAlignment.Bottom
  });

  async aboutToAppear() {
    this.prefUtil = await PreferencesUtil.getInstance(getContext(this));
  }

  async handlePublish() {
    if (!this.title || !this.description || !this.location || !this.contact) {
      this.showToast('请填写完整信息');
      return;
    }

    if (!this.contact.match(/^1[3-9]\d{9}$/) && !this.contact.includes('@')) {
      this.showToast('请输入正确的手机号或邮箱');
      return;
    }
    this.isLoading = true;
    if (this.prefUtil) {
      const userInfoStr = await this.prefUtil.getString('userInfo', '{}');
      const userInfo: User = JSON.parse(userInfoStr);
      const newItem: LostItem = {
        id: Date.now().toString(),
        title: this.title,
        description: this.description,
        type: this.selectedType === 0 ? ItemType.LOST : ItemType.FOUND,
        status: this.selectedType === 0 ? ItemStatus.LOST : ItemStatus.FOUND,
        location: this.location,
        time: new Date(),
        contact: this.contact,
        images: [],
        publisherId: userInfo.id || '1',
        publisherName: userInfo.username || '匿名',
        category: this.category || '其他',
        tags: [],
        createdAt: new Date()
      };
      
      const itemListKey = this.selectedType === 0 ? 'lostItems' : 'foundItems';
      const existingItems = await this.prefUtil.getArray<LostItem>(itemListKey, []);
      existingItems.unshift(newItem);
      await this.prefUtil.putArray(itemListKey, existingItems);
      const verifyItems = await this.prefUtil.getArray<LostItem>(itemListKey, []);
      console.info('PublishPage: Saved items count: ' + verifyItems.length);
      
      setTimeout(() => {
        this.showToast('发布成功');
        this.isLoading = false;
        router.replace({ url: 'pages/HomePage' });
      }, 500);
    }
  }

  showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  build() {
    Column() {
      Row() {
        Button('取消')
          .backgroundColor('transparent')
          .fontColor('#86868B')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .onClick(() => router.back())

        Text('发布信息')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1D1D1F')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Button(this.isLoading ? '发布中' : '发布')
          .backgroundColor('transparent')
          .fontColor(this.isLoading ? '#86868B' : '#007AFF')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .enabled(!this.isLoading)
          .onClick(() => this.handlePublish())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 12 })
      .backgroundColor('#FFFFFF')

      Row() {
        Button('📖 失物')
          .width('48%')
          .height(44)
          .backgroundColor(this.selectedType === 0 ? '#007AFF' : '#F5F5F7')
          .fontColor(this.selectedType === 0 ? '#FFFFFF' : '#1D1D1F')
          .fontWeight(FontWeight.Medium)
          .fontSize(16)
          .borderRadius(12)
          .onClick(() => this.selectedType = 0)

        Button('🔍 招领')
          .width('48%')
          .height(44)
          .backgroundColor(this.selectedType === 1 ? '#007AFF' : '#F5F5F7')
          .fontColor(this.selectedType === 1 ? '#FFFFFF' : '#1D1D1F')
          .fontWeight(FontWeight.Medium)
          .fontSize(16)
          .borderRadius(12)
          .onClick(() => this.selectedType = 1)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 20, right: 20, bottom: 16 })

      Scroll() {
        Column() {
          TextInput({ placeholder: '标题（必填）', text: this.title })
            .width('100%')
            .height(52)
            .margin({ bottom: 16 })
            .backgroundColor('#F5F5F7')
            .borderRadius(12)
            .padding({ left: 16, right: 16 })
            .fontColor('#1D1D1F')
            .placeholderColor('#86868B')
            .placeholderFont({ size: 15 })
            .onChange((value: string) => this.title = value)

          TextArea({ placeholder: '详细描述（必填）', text: this.description })
            .width('100%')
            .height(120)
            .margin({ bottom: 16 })
            .backgroundColor('#F5F5F7')
            .borderRadius(12)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .fontColor('#1D1D1F')
            .placeholderColor('#86868B')
            .placeholderFont({ size: 15 })
            .onChange((value: string) => this.description = value)

          TextInput({ placeholder: '地点（必填）', text: this.location })
            .width('100%')
            .height(52)
            .margin({ bottom: 16 })
            .backgroundColor('#F5F5F7')
            .borderRadius(12)
            .padding({ left: 16, right: 16 })
            .fontColor('#1D1D1F')
            .placeholderColor('#86868B')
            .placeholderFont({ size: 15 })
            .onChange((value: string) => this.location = value)

          TextInput({ placeholder: '联系方式（必填）', text: this.contact })
            .width('100%')
            .height(52)
            .margin({ bottom: 16 })
            .backgroundColor('#F5F5F7')
            .borderRadius(12)
            .padding({ left: 16, right: 16 })
            .fontColor('#1D1D1F')
            .placeholderColor('#86868B')
            .placeholderFont({ size: 15 })
            .onChange((value: string) => this.contact = value)

          Row() {
             Text('分类')
               .fontSize(16)
               .fontWeight(FontWeight.Medium)
               .fontColor('#1D1D1F')
             Blank()
             Text(this.category || '请选择')
               .fontSize(16)
               .fontWeight(FontWeight.Medium)
               .fontColor(this.category ? '#1D1D1F' : '#86868B')
             Text(' >')
               .fontSize(16)
               .fontColor('#86868B')
               .margin({ left: 4 })
           }
           .width('100%')
           .height(52)
           .padding({ left: 16, right: 16 })
           .backgroundColor('#F5F5F7')
           .borderRadius(12)
           .margin({ bottom: 16 })
           .onClick(() => {
             this.categoryDialogController.open();
           })
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}