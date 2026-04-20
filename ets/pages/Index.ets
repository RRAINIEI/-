import router from '@ohos.router';
import { PreferencesUtil } from '../common/utils/PreferencesUtil';

@Entry
@Component
struct Index {
  @State progress: number = 0;
  private prefUtil: PreferencesUtil | null = null;

  async aboutToAppear() {
    this.prefUtil = await PreferencesUtil.getInstance(getContext(this));

    let interval = setInterval(() => {
      if (this.progress >= 100) {
        clearInterval(interval);
        this.checkLoginStatus();
      } else {
        this.progress += 2;
      }
    }, 20);
  }
  async checkLoginStatus() {
    if (this.prefUtil) {
      const isLogin = await this.prefUtil.getBoolean('isLogin', false);
      if (isLogin) {
        router.replace({ url: 'pages/HomePage' });
      } else {
        router.replace({ url: 'pages/LoginPage' });
      }
    }
  }

  build() {
    Column() {
      Column() {
        Text('🏫')
          .fontSize(120)
          .margin({ top: 80, bottom: 40 })

        Text('校园失物招领')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1D1D1F')
          .letterSpacing(1)

        Text('Lost & Found Office')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#86868B')
          .letterSpacing(0.5)
          .margin({ top: 8 })
      }
      .alignItems(HorizontalAlign.Center)

      Column() {
        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .width(240)
          .height(6)
          .color('#007AFF')
          .backgroundColor('#E5E5EA')
          .style({ strokeWidth: 6 })
          .margin({ bottom: 12 })

        Text(`${this.progress}%`)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#86868B')
      }
      .alignItems(HorizontalAlign.Center)
      .margin({ top: 80 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .padding({ bottom: 100 })
    .backgroundColor('#FFFFFF')
  }
}