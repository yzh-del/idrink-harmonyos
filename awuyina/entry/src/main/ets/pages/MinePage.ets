import { router, promptAction } from '@kit.ArkUI';
import { User } from '../model/ProductModel';
import { HttpUtil } from '../utils/HttpUtil';

@Component
export struct MinePage {
  // 获取全局用户状态
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '请点击登录', '普通会员', 0, 0.0);

  // 监听 Tab 切换，实现"每次进入我的页面都刷新数据"
  @StorageLink('CurrentTabIndex') currentTabIndex: number = 0;

  // 使用@State存储显示文本，避免getter在响应式系统中的问题
  @State balanceText: string = "0.0";
  @State pointsText: string = "0";

  // 刷新用户信息的方法
  async fetchUserInfo() {
    // 安全检查 currentUser 是否存在
    try {
      if (!this.currentUser) {
        return;
      }
      // 只有已登录才刷新
      if (this.currentUser.phone && this.currentUser.phone.length > 0) {
        try {
          // 请求后端获取最新信息
          const res = await HttpUtil.get(`/user?phone=${this.currentUser.phone}`);
          if (res && (res as Record<string, Object>).success) {
            const userDataRaw = (res as Record<string, Object>).data as Record<string, Object>;
            
            // 验证数据有效性
            if (!userDataRaw || typeof userDataRaw !== 'object') {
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
            const userBirthday = userDataRaw['birthday'] ? `${userDataRaw['birthday']}` : undefined;
            const userGender = userDataRaw['gender'] ? `${userDataRaw['gender']}` : undefined;
            const userAvatar = userDataRaw['avatar'] ? `${userDataRaw['avatar']}` : undefined;
            
            const userData = new User(
              userId, 
              userPhone, 
              userName, 
              userLevel, 
              userPoints, 
              userBalance,
              userBirthday,
              userGender,
              userAvatar
            );
            
            // 更新全局状态，界面会自动刷新
            AppStorage.setOrCreate('GlobalUser', userData);
            // 更新显示文本
            this.updateDisplayTexts();
          }
        } catch (e) {
          console.error('刷新用户信息失败', JSON.stringify(e));
        }
      }
    } catch (e) {
      console.error('fetchUserInfo 异常:', JSON.stringify(e));
    }
  }

  aboutToAppear() {
    console.info('[MinePage] aboutToAppear called');
    this.updateDisplayTexts();
    // 延迟执行，确保状态已初始化
    setTimeout(() => {
      this.fetchUserInfo();
    }, 100);
  }

  // 更新显示文本（当currentUser变化时调用）
  updateDisplayTexts() {
    try {
      console.info('[MinePage] updateDisplayTexts called');
      const user = this.currentUser;
      
      // 更新余额显示
      if (!user || user.balance === undefined || user.balance === null) {
        this.balanceText = "0.0";
      } else {
        const b = typeof user.balance === 'number' ? user.balance : parseFloat(`${user.balance}`);
        this.balanceText = (isNaN(b) || !isFinite(b)) ? "0.0" : b.toFixed(1);
      }
      
      // 更新积分显示
      if (!user || user.points === undefined || user.points === null) {
        this.pointsText = "0";
      } else {
        const p = typeof user.points === 'number' ? user.points : parseInt(`${user.points}`);
        this.pointsText = (isNaN(p) || !isFinite(p)) ? "0" : `${p}`;
      }
    } catch (e) {
      console.error('[MinePage] updateDisplayTexts error:', JSON.stringify(e));
      this.balanceText = "0.0";
      this.pointsText = "0";
    }
  }

  // 使用计算属性在build中安全获取余额文本
  getBalanceText(): string {
    try {
      const user = this.currentUser;
      if (!user || user.balance === undefined || user.balance === null) {
        return "0.0";
      }
      const b = typeof user.balance === 'number' ? user.balance : parseFloat(`${user.balance}`);
      return (isNaN(b) || !isFinite(b)) ? "0.0" : b.toFixed(1);
    } catch {
      return "0.0";
    }
  }

  // 使用计算属性在build中安全获取积分文本
  getPointsText(): string {
    try {
      const user = this.currentUser;
      if (!user || user.points === undefined || user.points === null) {
        return "0";
      }
      const p = typeof user.points === 'number' ? user.points : parseInt(`${user.points}`);
      return (isNaN(p) || !isFinite(p)) ? "0" : `${p}`;
    } catch {
      return "0";
    }
  }

  handleLogout() {
    console.info('[MinePage] handleLogout called');
    // 清空用户信息
    const guestUser = new User('', '', '请点击登录', '普通会员', 0, 0.0);
    AppStorage.setOrCreate('GlobalUser', guestUser);
    AppStorage.setOrCreate('isLoggedIn', false); // 如果有这个状态的话
    // 更新显示文本
    this.updateDisplayTexts();
    promptAction.showToast({ message: '已退出登录' });
  }

  build() {
    // 注意：build方法中不应该直接调用函数，这会导致响应式系统错误
    // 使用计算属性或@State变量来显示数据
    
    Column() {
      // 1. 顶部用户信息卡片 - 优化背景
      Stack({ alignContent: Alignment.Bottom }) {
        // 优化后的背景 - 使用渐变背景
        Column()
          .width('100%')
          .height(220)
          .linearGradient({
            angle: 180,
            colors: [['#C41E3A', 0.0], ['#E63950', 0.5], ['#FF6B7A', 1.0]]  // 圣诞红色渐变
          })
        
        // 装饰性圆圈元素
        Stack({ alignContent: Alignment.TopStart }) {
          Circle({ width: 150, height: 150 })
            .fill('#FFFFFF')
            .opacity(0.1)
            .margin({ top: -50, left: -50 })
          
          Circle({ width: 100, height: 100 })
            .fill('#FFFFFF')
            .opacity(0.08)
            .margin({ top: 80, left: 200 })
          
          Circle({ width: 80, height: 80 })
            .fill('#FFFFFF')
            .opacity(0.06)
            .margin({ top: 140, left: 100 })
        }
        .width('100%')
        .height('100%')

        // 用户信息区
        Row() {
          // 头像 - 支持显示用户选择的头像
          if (this.currentUser && this.currentUser.avatar && this.currentUser.avatar !== '') {
            Image(this.currentUser.avatar)
              .width(60)
              .height(60)
              .borderRadius(30)
              .objectFit(ImageFit.Cover)
              .backgroundColor(Color.White)
              .alt($r('app.media.touxiang'))
              .margin({ right: 15 })
              .onError(() => {
                console.error('[MinePage] 头像图片加载失败');
              })
          } else {
            Image($r('app.media.touxiang'))
              .width(60)
              .height(60)
              .borderRadius(30)
              .backgroundColor(Color.White)
              .margin({ right: 15 })
          }

          // 昵称与等级
          Column() {
            Text((this.currentUser && this.currentUser.phone) ? (this.currentUser.name || "用户") : "点击登录/注册")
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .margin({ bottom: 5 })

            if (this.currentUser && this.currentUser.phone) {
              Text(this.currentUser.level || "普通会员")
                .fontSize(12)
                .fontColor('#333')
                .backgroundColor('#FAD961')
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(10)
            }
          }
          .alignItems(HorizontalAlign.Start)
          .onClick(() => {
            if (!this.currentUser || !this.currentUser.phone) {
              router.pushUrl({ url: 'pages/LoginPage' });
            } else {
              // 已登录用户点击进入编辑页面
              router.pushUrl({ url: 'pages/EditProfilePage' });
            }
          })

          Blank()

          // 设置图标
          if (this.currentUser && this.currentUser.phone) {
            Text("退出")
              .fontSize(14)
              .fontColor(Color.White)
              .onClick(() => this.handleLogout())
          }
        }
        .width('100%')
        .padding({ left: 25, right: 25, bottom: 40 })
      }
      .width('100%')
      .height(220)

      // 2. 资产数据栏 (余额/积分/券)
      Row() {
        // 余额 (点击跳转充值)
        Column() {
          Text(this.getBalanceText())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
          Text("余额")
            .fontSize(12)
            .fontColor('#666')
            .margin({ top: 5 })
        }
        .layoutWeight(1)
        .onClick(() => {
          console.info('[MinePage] 余额点击事件');
          if (this.currentUser && this.currentUser.phone) {
            router.pushUrl({ url: 'pages/RechargePage' });
          } else {
            router.pushUrl({ url: 'pages/LoginPage' });
          }
        })

        // 积分
        Column() {
          Text(this.getPointsText())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
          Text("积分")
            .fontSize(12)
            .fontColor('#666')
            .margin({ top: 5 })
        }
        .layoutWeight(1)

        // 优惠券
        Column() {
          Text("3") // 暂时写死，后续可扩展
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
          Text("优惠券")
            .fontSize(12)
            .fontColor('#666')
            .margin({ top: 5 })
        }
        .layoutWeight(1)
      }
      .width('92%')
      .height(80)
      .backgroundColor(Color.White)
      .borderRadius(12)
      .margin({ top: -20 }) // 向上浮动覆盖背景
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)' })
      .justifyContent(FlexAlign.SpaceAround)
      .alignItems(VerticalAlign.Center)

      // 3. 常用功能列表
      List() {
        ListItem() {
          this.MenuCell("个人信息", "编辑昵称、生日等", () => {
            if (this.currentUser && this.currentUser.phone) {
              router.pushUrl({ url: 'pages/EditProfilePage' });
            } else {
              router.pushUrl({ url: 'pages/LoginPage' });
            }
          })
        }
        ListItem() {
          this.MenuCell("我的订单", "查看全部订单", () => {
            // 切换到订单Tab (index 2)
            AppStorage.setOrCreate('CurrentTabIndex', 2);
          })
        }
        ListItem() {
          this.MenuCell("收货地址", "管理地址", () => {
            router.pushUrl({ url: 'pages/AddressPage' }).catch((err: Error) => {
              console.error('跳转到地址管理页面失败:', JSON.stringify(err));
              promptAction.showToast({ message: '跳转失败，请重试' });
            });
          })
        }
        ListItem() {
          this.MenuCell("联系客服", "在线沟通", () => promptAction.showToast({ message: '客服电话: 0563-1234567' }))
        }
        ListItem() {
          this.MenuCell("关于我们", "版本 1.0.0", () => {})
        }
      }
      .width('92%')
      .backgroundColor(Color.White)
      .borderRadius(12)
      .margin({ top: 15 })
      .padding({ top: 10, bottom: 10 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }

  @Builder
  MenuCell(title: string, desc: string, action: () => void) {
    Row() {
      Text(title).fontSize(16).fontColor('#333')
      Blank()
      Text(desc).fontSize(12).fontColor('#999').margin({ right: 5 })
      Text(">").fontSize(14).fontColor('#CCC')
    }
    .width('100%')
    .height(50)
    .padding({ left: 15, right: 15 })
    .onClick(action)
  }
}