import { router, promptAction } from '@kit.ArkUI';
import { HttpUtil } from '../utils/HttpUtil';
import { User } from '../model/ProductModel';

@Entry
@Component
struct RechargePage {
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);
  @State selectedAmount: number = 50;
  @State isLoading: boolean = false;

  private amounts: number[] = [50, 100, 200, 500];

  // 安全获取余额文本
  getBalanceText(): string {
    if (this.currentUser && this.currentUser.balance !== undefined && this.currentUser.balance !== null) {
      const balance = typeof this.currentUser.balance === 'number' ? this.currentUser.balance : parseFloat(String(this.currentUser.balance));
      if (!isNaN(balance)) {
        return balance.toFixed(2);
      }
    }
    return "0.00";
  }

  async handleRecharge() {
    if (!this.currentUser || !this.currentUser.phone) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }

    this.isLoading = true;
    try {
      // [修复核心] 显式定义参数类型为 Record<string, Object>
      // 解决 Error: Object literal must correspond to some explicitly declared class
      let params: Record<string, Object> = {
        'phone': this.currentUser.phone,
        'amount': this.selectedAmount
      };

      const res = await HttpUtil.post('/recharge', params);

      if (res && (res as Record<string, Object>).success) {
        const userDataRaw = (res as Record<string, Object>).data as Record<string, Object>;
        
        // 验证数据有效性
        if (!userDataRaw || typeof userDataRaw !== 'object' || Array.isArray(userDataRaw)) {
          promptAction.showToast({ message: '数据格式错误' });
          return;
        }
        
        // 安全创建User对象
        const userId = userDataRaw['id'] ? `${userDataRaw['id']}` : '';
        const userPhone = userDataRaw['phone'] ? `${userDataRaw['phone']}` : '';
        const userName = userDataRaw['name'] ? `${userDataRaw['name']}` : '用户';
        const userLevel = userDataRaw['level'] ? `${userDataRaw['level']}` : '普通会员';
        const userPoints = typeof userDataRaw['points'] === 'number' 
          ? userDataRaw['points'] 
          : parseInt(`${userDataRaw['points'] || 0}`);
        const userBalance = typeof userDataRaw['balance'] === 'number' 
          ? userDataRaw['balance'] 
          : parseFloat(`${userDataRaw['balance'] || 0}`);
        
        const newUser = new User(userId, userPhone, userName, userLevel, userPoints, userBalance);
        AppStorage.setOrCreate('GlobalUser', newUser);
        promptAction.showToast({ message: '充值成功！' });
        setTimeout(() => {
          router.back();
        }, 1000);
      } else {
        const errorMsg = res ? (String((res as Record<string, Object>)['error'] || '充值失败')) : '充值失败';
        promptAction.showToast({ message: errorMsg });
      }
    } catch (e) {
      promptAction.showToast({ message: '网络异常' });
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 导航栏
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())
        Text("余额充值").fontSize(18).fontWeight(FontWeight.Bold).margin({ left: 10 })
      }.width('100%').padding(15).backgroundColor(Color.White)

      // 当前余额卡片
      Column() {
        Text("当前余额").fontSize(14).fontColor('rgba(255,255,255,0.8)')
        Row() {
          Text("¥").fontSize(24).fontColor(Color.White).baselineOffset(-4)
          Text(this.getBalanceText())
            .fontSize(40).fontWeight(FontWeight.Bold).fontColor(Color.White)
        }.margin({ top: 10 })
      }
      .width('92%').height(120).backgroundColor('#333').borderRadius(16).margin({ top: 20 })
      .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Start).padding({ left: 30 })

      // 充值金额选择
      Text("选择充值金额").fontSize(16).fontWeight(FontWeight.Bold).width('92%').margin({ top: 30, bottom: 15 })

      Grid() {
        ForEach(this.amounts, (item: number) => {
          GridItem() {
            Column() {
              Text(`¥${item}`).fontSize(20).fontWeight(FontWeight.Bold)
                .fontColor(this.selectedAmount === item ? '#C19D65' : '#333')
              Text(`售价 ¥${item}`).fontSize(12).fontColor('#999').margin({ top: 4 })
            }
            .width('100%').height(80).backgroundColor(Color.White).borderRadius(8)
            .border({ width: 2, color: this.selectedAmount === item ? '#C19D65' : 'transparent' })
            .justifyContent(FlexAlign.Center)
            .onClick(() => this.selectedAmount = item)
          }
        })
      }
      .columnsTemplate('1fr 1fr').columnsGap(15).rowsGap(15).width('92%').height(180)

      Blank()

      // 充值按钮
      Button(this.isLoading ? "充值中..." : "立即充值")
        .width('92%').height(50).backgroundColor('#C19D65').fontColor(Color.White).fontSize(16).margin({ bottom: 30 })
        .enabled(!this.isLoading)
        .onClick(() => this.handleRecharge())
    }
    .width('100%').height('100%').linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}