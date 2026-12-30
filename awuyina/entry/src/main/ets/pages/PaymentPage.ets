import { router, promptAction } from '@kit.ArkUI';
import { HttpUtil } from '../utils/HttpUtil';
import { CartItem, User } from '../model/ProductModel';

@Entry
@Component
struct PaymentPage {
  @State amount: number = 0;
  @State deliveryType: string = '自提';

  // [新增] 支付方式状态 'balance' | 'wechat'
  @State payMethod: string = 'balance';

  @StorageLink('GlobalCart') cartList: CartItem[] = [];
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.amount = params['amount'] as number || 0;
      const typeParam = params['deliveryType'] as string;
      this.deliveryType = typeParam === 'delivery' ? '外送' : '自提';
    }

    // [核心] 进入收银台时，刷新一下用户的最新余额
    this.refreshUserBalance();
  }

  async refreshUserBalance() {
    if (this.currentUser && this.currentUser.phone) {
      try {
        const res = await HttpUtil.get(`/user?phone=${this.currentUser.phone}`);
        if (res && (res as Record<string, Object>).success) {
          const userDataRaw = (res as Record<string, Object>).data as Record<string, Object>;
          
          // 验证数据有效性
          if (!userDataRaw || typeof userDataRaw !== 'object' || Array.isArray(userDataRaw)) {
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
          
          const userData = new User(userId, userPhone, userName, userLevel, userPoints, userBalance);
          
          // 更新全局状态，让余额显示为最新
          AppStorage.setOrCreate('GlobalUser', userData);
        }
      } catch (e) {
        console.error('刷新用户余额失败:', JSON.stringify(e));
      }
    }
  }

  // 安全获取余额数字
  getBalanceNumber(): number {
    if (this.currentUser && this.currentUser.balance !== undefined && this.currentUser.balance !== null) {
      const balance = typeof this.currentUser.balance === 'number' ? this.currentUser.balance : parseFloat(String(this.currentUser.balance));
      if (!isNaN(balance)) {
        return balance;
      }
    }
    return 0;
  }

  // 安全获取余额文本
  getBalanceText(): string {
    const balance = this.getBalanceNumber();
    return balance.toFixed(2);
  }

  async handlePay() {
    if (this.cartList.length === 0) {
      promptAction.showToast({ message: '购物车为空' });
      return;
    }

    // [新增] 余额不足检查
    if (this.payMethod === 'balance') {
      const balance = this.getBalanceNumber();
      if (balance < this.amount) {
        promptAction.showToast({ message: '余额不足，请充值或选择其他方式' });
        return;
      }
    }

    const orderData: Record<string, Object> = {
      'items': this.cartList,
      'total': this.amount,
      'userId': (this.currentUser && this.currentUser.phone) ? this.currentUser.phone : 'guest',
      'type': this.deliveryType,
      'address': this.deliveryType === '外送' ? '默认收货地址(模拟)' : '',
      // [新增] 传递支付方式
      'paymentMethod': this.payMethod
    };

    const result = await HttpUtil.post('/orders', orderData) as Record<string, Object>;

    if (result && result['success']) {
      promptAction.showToast({ message: '支付成功，正在制作中...' });

      // 如果是余额支付，这里应该手动扣除本地的余额显示，或者再次刷新用户信息
      if (this.payMethod === 'balance') {
        this.refreshUserBalance();
      }

      this.cartList = [];
      setTimeout(() => {
        AppStorage.setOrCreate('CurrentTabIndex', 2);
        router.clear();
        router.replaceUrl({ url: 'pages/Index' });
      }, 1000);

    } else {
      // 显示具体错误 (例如: 余额不足)
      const errorMsg = result ? (result['error'] as string) : '支付失败';
      promptAction.showToast({ message: errorMsg });
    }
  }

  build() {
    Column() {
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .margin({ right: 10 })
          .onClick(() => router.back())
        Text("收银台").fontSize(18).fontWeight(FontWeight.Bold)
      }.width('100%').padding(15).backgroundColor(Color.White)

      Column() {
        Text("支付金额").fontSize(14).fontColor('#666').margin({top: 30})
        Row() {
          Text("¥").fontSize(20).fontWeight(FontWeight.Bold).baselineOffset(-4)
          Text(this.amount.toFixed(1)).fontSize(40).fontWeight(FontWeight.Bold)
        }.margin({top: 10})
      }.width('100%').alignItems(HorizontalAlign.Center)

      // 支付方式列表
      List() {
        ListItem() {
          Row() {
            Column() {
              Text("余额支付").fontSize(16)
              // [新增] 显示剩余金额
              Text(`可用余额: ¥${this.getBalanceText()}`)
                .fontSize(12).fontColor('#999').margin({ top: 4 })
            }.alignItems(HorizontalAlign.Start).layoutWeight(1)

            Radio({ value: 'balance', group: 'pay' })
              .checked(this.payMethod === 'balance')
              .onChange((isChecked) => {
                if(isChecked) this.payMethod = 'balance';
              })
          }
          .width('100%').padding(15).backgroundColor(Color.White).borderRadius(8)
          .onClick(() => this.payMethod = 'balance')
        }.margin({top: 20})

        ListItem() {
          Row() {
            Text("微信支付").fontSize(16).layoutWeight(1)
            Radio({ value: 'wechat', group: 'pay' })
              .checked(this.payMethod === 'wechat')
              .onChange((isChecked) => {
                if(isChecked) this.payMethod = 'wechat';
              })
          }
          .width('100%').padding(15).backgroundColor(Color.White).borderRadius(8).margin({top: 10})
          .onClick(() => this.payMethod = 'wechat')
        }
      }.padding(15)

      Blank()

      Button(`立即支付 ¥${this.amount.toFixed(1)}`)
        .width('90%')
        .height(50)
        .backgroundColor('#C19D65')
        .fontColor(Color.White)
        .fontSize(18)
        .margin({bottom: 30})
        .onClick(() => {
          this.handlePay();
        })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}