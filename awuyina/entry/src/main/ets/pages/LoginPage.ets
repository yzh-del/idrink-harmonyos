import { router, promptAction } from '@kit.ArkUI';
import { HttpUtil } from '../utils/HttpUtil';
import { User } from '../model/ProductModel';

@Entry
@Component
struct LoginPage {
  // true: 登录模式, false: 注册模式
  @State isLoginMode: boolean = true;

  @State phone: string = '';
  @State password: string = '';
  @State nickname: string = ''; // 仅注册时使用

  @State isLoading: boolean = false;
  @State errorMsg: string = '';
  
  // 标记组件是否已销毁，防止在组件销毁后执行操作
  private isDestroyed: boolean = false;

  // 组件即将销毁时调用
  aboutToDisappear() {
    this.isDestroyed = true;
  }

  // 跳转到首页的独立方法，使用最安全的方式
  navigateToIndex() {
    try {
      // 先清除页面栈，然后跳转到首页（参考 PaymentPage 的实现）
      router.clear();
      router.replaceUrl({ url: 'pages/Index' });
    } catch (routeError) {
      console.error('路由跳转失败:', JSON.stringify(routeError));
      // 如果失败，重置状态，让用户重试
      this.isLoading = false;
      this.errorMsg = "跳转失败，请重试";
    }
  }

  build() {
    Column() {
      // 1. 顶部导航
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold)
          .width(44)
          .height(44)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())
        Blank()
      }.width('100%').padding({ top: 10 })

      // 2. Logo与标题
      Column() {
        Image($r('app.media.logo'))
          .width(70).height(70).borderRadius(35).margin({ bottom: 20 })
          .objectFit(ImageFit.Contain)

        Text(this.isLoginMode ? "账号登录" : "注册新账号")
          .fontSize(24).fontWeight(FontWeight.Bold).fontColor('#333')

        Text(this.isLoginMode ? "欢迎回到吾饮良品" : "加入吾饮良品，开启美味之旅")
          .fontSize(14).fontColor('#999').margin({ top: 8, bottom: 40 })
      }.width('100%').alignItems(HorizontalAlign.Center).margin({ top: 20 })

      // 3. 表单区域
      Column({ space: 15 }) {
        // 手机号
        TextInput({ placeholder: '请输入手机号', text: this.phone })
          .width('100%').height(50).backgroundColor('#F5F5F7').borderRadius(8)
          .type(InputType.PhoneNumber)
          .onChange((val) => this.phone = val)

        // 密码
        TextInput({ placeholder: this.isLoginMode ? '请输入密码' : '设置登录密码', text: this.password })
          .width('100%').height(50).backgroundColor('#F5F5F7').borderRadius(8)
          .type(InputType.Password)
          .onChange((val) => this.password = val)

        // 昵称 (注册模式显示)
        if (!this.isLoginMode) {
          TextInput({ placeholder: '请输入昵称 (可选)', text: this.nickname })
            .width('100%').height(50).backgroundColor('#F5F5F7').borderRadius(8)
            .onChange((val) => this.nickname = val)
        }

        // 错误提示
        if (this.errorMsg) {
          Text(this.errorMsg).fontSize(12).fontColor('#E53E3E').width('100%')
        }

        // 提交按钮
        Button(this.isLoading ? "处理中..." : (this.isLoginMode ? "登 录" : "注 册"))
          .width('100%')
          .height(50)
          .backgroundColor('#C19D65')
          .fontColor(Color.White)
          .fontSize(16)
          .margin({ top: 10 })
          .enabled(!this.isLoading)
          .onClick(() => {
            this.handleSubmit();
          })

        // 切换模式
        Row() {
          Text(this.isLoginMode ? "还没有账号？" : "已有账号？")
            .fontSize(14).fontColor('#666')
          Text(this.isLoginMode ? "去注册" : "去登录")
            .fontSize(14).fontColor('#C19D65').fontWeight(FontWeight.Bold)
            .onClick(() => {
              this.isLoginMode = !this.isLoginMode;
              this.errorMsg = '';
            })
        }.margin({ top: 20 })

      }.width('85%')

    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }

  async handleSubmit() {
    this.errorMsg = '';

    if (this.phone.length === 0 || this.password.length === 0) {
      this.errorMsg = "手机号和密码不能为空";
      return;
    }

    this.isLoading = true;

    try {
      // 明确定义返回类型，避免 ArkTS 编译器报错
      let result: Record<string, Object> | null = null;

      if (this.isLoginMode) {
        // 登录请求
        let loginParams: Record<string, Object> = {
          'phone': this.phone,
          'password': this.password
        };
        result = await HttpUtil.post('/login', loginParams) as Record<string, Object>;
      } else {
        // 注册请求
        let registerParams: Record<string, Object> = {
          'phone': this.phone,
          'password': this.password,
          'name': this.nickname
        };
        result = await HttpUtil.post('/register', registerParams) as Record<string, Object>;
      }

      // 处理结果
      if (result && result['success']) {
        try {
          const userDataRaw = result['data'] as Record<string, Object>;
          
          // 严格验证userDataRaw是否存在且为对象
          if (!userDataRaw || typeof userDataRaw !== 'object' || Array.isArray(userDataRaw)) {
            throw new Error('用户数据格式错误：数据不是有效对象');
          }
          
          // 安全创建User对象，确保所有字段都有值
          const userId = String(userDataRaw['id'] || '');
          const userPhone = String(userDataRaw['phone'] || this.phone);
          const userName = String(userDataRaw['name'] || '用户');
          const userLevel = String(userDataRaw['level'] || '普通会员');
          
          // 安全转换数字类型
          let userPoints = 0;
          if (userDataRaw['points'] !== undefined && userDataRaw['points'] !== null) {
            userPoints = typeof userDataRaw['points'] === 'number' 
              ? userDataRaw['points'] 
              : parseInt(String(userDataRaw['points'])) || 0;
          }
          
          let userBalance = 0.0;
          if (userDataRaw['balance'] !== undefined && userDataRaw['balance'] !== null) {
            userBalance = typeof userDataRaw['balance'] === 'number' 
              ? userDataRaw['balance'] 
              : parseFloat(String(userDataRaw['balance'])) || 0.0;
          }
          
          // 验证必要字段
          if (!userId || userId.trim() === '' || !userPhone || userPhone.trim() === '') {
            throw new Error('用户ID或手机号缺失');
          }
          
          const userData = new User(userId, userPhone, userName, userLevel, userPoints, userBalance);

          // 1. 先保存登录状态（确保在路由跳转前完成）
          try {
            AppStorage.setOrCreate('isLoggedIn', true);
            AppStorage.setOrCreate('GlobalUser', userData);
            AppStorage.setOrCreate('userName', userData.name);
          } catch (storageError) {
            console.error('保存用户状态失败:', JSON.stringify(storageError));
            throw new Error('保存登录状态失败');
          }

          // 2. 显示成功提示（短暂显示后立即跳转）
          try {
            promptAction.showToast({
              message: this.isLoginMode ? '登录成功' : '注册成功',
              duration: 1000
            });
          } catch (toastError) {
            console.warn('Toast显示失败:', JSON.stringify(toastError));
            // Toast失败不影响跳转
          }

          // 3. 延迟跳转到首页（缩短延迟时间，确保在组件生命周期内）
          // 使用更短的延迟，避免组件销毁导致的问题
          setTimeout(() => {
            // 检查组件是否已销毁
            if (this.isDestroyed) {
              console.warn('组件已销毁，取消路由跳转');
              return;
            }
            try {
              this.navigateToIndex();
            } catch (navError) {
              console.error('路由跳转异常:', JSON.stringify(navError));
              if (!this.isDestroyed) {
                this.isLoading = false;
                this.errorMsg = "跳转失败，请手动返回";
              }
            }
          }, 800);

        } catch (dataError) {
          console.error('数据处理失败:', JSON.stringify(dataError));
          this.isLoading = false;
          const errorMessage = dataError instanceof Error ? dataError.message : '数据解析失败';
          this.errorMsg = errorMessage + "，请重试";
        }
      } else {
        // 显示后端返回的错误信息
        this.isLoading = false;
        if (result) {
          // 有返回结果，显示后端错误信息
          this.errorMsg = String(result['error'] || '操作失败');
        } else {
          // result 为 null，说明网络请求失败
          this.errorMsg = `请求失败，请检查：\n1. 后端服务器是否运行（http://10.205.67.225:3000）\n2. 手机/模拟器与电脑是否在同一WiFi\n3. HttpUtil中的IP地址是否正确`;
          console.error('[LoginPage] 网络请求返回 null，可能原因：');
          console.error('  - 后端服务器未启动');
          console.error('  - IP地址配置错误（当前IP: 10.205.67.225）');
          console.error('  - 网络连接问题');
        }
      }
    } catch (e) {
      this.isLoading = false;
      const errorMessage = e instanceof Error ? e.message : '未知错误';
      this.errorMsg = `网络异常: ${errorMessage}\n请检查：\n1. 后端服务器是否运行\n2. HttpUtil中的IP地址（当前: 10.205.67.225）\n3. 网络连接`;
      console.error('[LoginPage] 登录/注册异常:', JSON.stringify(e));
      console.error('[LoginPage] 错误详情:', errorMessage);
      // 确保错误信息被显示
      try {
        promptAction.showToast({
          message: '网络请求失败，请查看错误提示',
          duration: 2000
        });
      } catch (toastError) {
        console.warn('错误提示显示失败:', JSON.stringify(toastError));
      }
    }
  }
}