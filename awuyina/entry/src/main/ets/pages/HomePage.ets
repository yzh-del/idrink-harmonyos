import { promptAction, router } from '@kit.ArkUI';
import { User } from '../model/ProductModel'; // [新增] 引入 User
import { ImageUtil } from '../utils/ImageUtil';

@Component
export struct HomePage {
  // 与 Index 页面双向同步 Tab 索引
  @StorageLink('CurrentTabIndex') currentIndex: number = 0;
  // [新增] 获取用户状态
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  private scroller: Scroller = new Scroller();

  build() {
    Scroll(this.scroller) {
      Column() {
        // 顶部广告Banner区域
        Stack({ alignContent: Alignment.Top }) {
          Image($r('app.media.advt'))
            .width('100%')
            .height(260)
            .objectFit(ImageFit.Cover)

          Column() {
            Row() {
              Row() {
                Image($r('app.media.foreground')).width(18).height(18)
                Text("搜索商品、品牌").fontSize(14).fontColor('#999').margin({ left: 10 })
              }
              .height(36)
              .backgroundColor(Color.White)
              .borderRadius(18)
              .layoutWeight(1)
              .padding({ left: 15 })
              .onClick(() => {
                router.pushUrl({ url: 'pages/SearchPage' }).catch((err: Error) => {
                  console.error('跳转到搜索页面失败:', JSON.stringify(err));
                  promptAction.showToast({ message: '跳转失败，请重试' });
                });
              })

              // 消息图标
              Stack({ alignContent: Alignment.Center }) {
                Circle({ width: 36, height: 36 })
                  .fill('#FF6B6B')
                  .opacity(0.15)
                
                Text('🔔')
                  .fontSize(20)
                  .fontWeight(FontWeight.Medium)
              }
              .width(36)
              .height(36)
              .margin({ left: 15 })
              .onClick(() => {
                router.pushUrl({ url: 'pages/MessagePage' }).catch((err: Error) => {
                  console.error('跳转到消息页面失败:', JSON.stringify(err));
                  promptAction.showToast({ message: '跳转失败，请重试' });
                });
              })
            }
            .width('100%')
            .padding({ left: 15, right: 15, top: 40 })

            Row() {
              Text("距离最近的门店: 吾饮良品(宁国店) 2.5km").fontSize(12).fontColor(Color.White)
              Blank()
              Row() {
                Text('🗺️')
                  .fontSize(14)
                  .margin({ right: 4 })
                Text("地图").fontSize(12).fontColor(Color.White).fontWeight(FontWeight.Medium)
                Text(" >").fontSize(12).fontColor(Color.White).margin({ left: 2 })
              }
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor('rgba(255, 255, 255, 0.2)')
              .onClick(() => {
                router.pushUrl({ url: 'pages/MapPage' }).catch((err: Error) => {
                  console.error('跳转到地图页面失败:', JSON.stringify(err));
                  promptAction.showToast({ message: '跳转失败，请重试' });
                });
              })
            }
            .width('100%')
            .padding({ left: 15, right: 15, top: 150 })
          }
        }
        .width('100%')
        .height(260)

        // 会员卡片 - 添加圣诞主题装饰
        Stack({ alignContent: Alignment.TopEnd }) {
          Column() {
            Row() {
              Text("吾饮良品").fontSize(16).fontWeight(FontWeight.Bold).fontColor(Color.White)
              Blank()
            }.width('100%').padding(15)

            Row() {
              Column() {
                Text("黄金会员").fontSize(24).fontColor('#FFD700').fontWeight(FontWeight.Bold)
                Text("成长值 150/500").fontSize(12).fontColor(Color.White).margin({ top: 5 })
              }.alignItems(HorizontalAlign.Start)

              Blank()
              Button("立即续费")
                .backgroundColor('#FFD700')
                .fontColor('#8B0000')
                .fontSize(12)
                .height(28)
                .borderRadius(14)
                .onClick(() => {
                  // [修改] 立即续费也跳去充值
                  if (!this.currentUser || !this.currentUser.phone) {
                    router.pushUrl({ url: 'pages/LoginPage' });
                  } else {
                    router.pushUrl({ url: 'pages/RechargePage' });
                  }
                })
            }
            .width('100%')
            .padding({ left: 15, right: 15, top: 15, bottom: 15 })

            Row() {
              this.VipBenefitItem("满减券", "icon_coupon", () => promptAction.showToast({ message: '您有3张满减券待使用' }))
              this.VipBenefitItem("折扣券", "icon_discount", () => promptAction.showToast({ message: '暂无可用折扣券' }))
              this.VipBenefitItem("生日礼", "icon_gift", () => promptAction.showToast({ message: '生日当月可领取好礼' }))
              this.VipBenefitItem("会员日", "icon_vip_day", () => promptAction.showToast({ message: '每周三会员日双倍积分' }))
            }.width('100%').justifyContent(FlexAlign.SpaceAround).padding({ bottom: 15 })
          }
          .width('100%')
          
          // 右上角圣诞装饰
          Text('❄️')
            .fontSize(20)
            .opacity(0.6)
            .margin({ top: 10, right: 10 })
          
          Text('✨')
            .fontSize(16)
            .opacity(0.5)
            .margin({ top: 35, right: 30 })
        }
        .width('92%')
        .backgroundColor('#C41E3A')  // 圣诞红色背景
        .borderRadius(16)
        .border({ width: 2, color: '#FFD700', style: BorderStyle.Solid })  // 金色边框
        .margin({ top: -40 })
        .shadow({ radius: 15, color: 'rgba(196, 30, 58, 0.3)', offsetX: 0, offsetY: 5 })

        // 3. 功能金刚区 (Grid布局) - 添加圣诞装饰
        Stack({ alignContent: Alignment.TopStart }) {
          Grid() {
            GridItem() {
              this.FunctionItem("自取点单", "icon_order", "预约点 到店取", () => {
                AppStorage.setOrCreate('CurrentTabIndex', 1);
              })
            }

            GridItem() {
              this.FunctionItem("外卖点单", "icon_takeout", "送货上门", () => {
                AppStorage.setOrCreate('CurrentTabIndex', 1);
                promptAction.showToast({ message: '已为您切换至外卖模式' });
              })
            }

            GridItem() {
              // [核心修改] 充值有礼 -> 跳转充值页
              this.FunctionItem("充值有礼", "icon_recharge", "最高赠50", () => {
                if (!this.currentUser || !this.currentUser.phone) {
                  router.pushUrl({ url: 'pages/LoginPage' });
                } else {
                  router.pushUrl({ url: 'pages/RechargePage' });
                }
              })
            }

            GridItem() {
              this.FunctionItem("积分商城", "icon_mall", "好礼兑换", () => {
                promptAction.showToast({ message: '积分商城正在补货中' });
              })
            }
          }
          .columnsTemplate('1fr 1fr')
          .rowsTemplate('1fr 1fr')
          .rowsGap(10)
          .columnsGap(10)
          .width('100%')
          .height('100%')
          
          // 左上角雪花装饰
          Text('❄️')
            .fontSize(18)
            .opacity(0.4)
            .margin({ top: -5, left: -5 })
          
          // 右下角星星装饰
          Text('✨')
            .fontSize(14)
            .opacity(0.3)
            .margin({ top: 160, left: 155 })
        }
        .width('92%')
        .height(180)
        .margin({ top: 20 })

        // 热门活动 - 添加圣诞装饰标题
        Row() {
          Text('❄️')
            .fontSize(16)
            .opacity(0.6)
            .margin({ right: 8 })
          Text("热门活动").fontSize(18).fontWeight(FontWeight.Bold).fontColor('#C41E3A')  // 圣诞红色
          Text('✨')
            .fontSize(16)
            .opacity(0.6)
            .margin({ left: 8 })
          Blank()
        }
        .width('92%')
        .margin({ top: 25, bottom: 15 })
        
        List({ space: 10 }) {
          ListItem() {
            this.ActivityCard("第二杯半价", "指定饮品限时优惠", "icon_activity1")
          }
          ListItem() {
            this.ActivityCard("新品尝鲜", "限时特惠，赶紧来尝", "icon_activity2")
          }
          ListItem() {
            this.ActivityCard("会员日双倍积分", "每周三会员日", "icon_activity3")
          }
        }
        .listDirection(Axis.Horizontal)
        .width('100%')
        .height(130)
        .scrollBar(BarState.Off)
        .padding({ left: 15, right: 15 })

        // 新品首发 - 优化标题和布局
        Row() {
          Row() {
            Text('🎄')
              .fontSize(18)
              .opacity(0.8)
              .margin({ right: 8 })
            Text("新品首发")
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#C41E3A')  // 圣诞红色
            Text('🎁')
              .fontSize(18)
              .opacity(0.8)
              .margin({ left: 8 })
          }
          .alignItems(VerticalAlign.Center)
          
          Blank()
          
          // 添加"查看更多"按钮
          Row() {
            Text('查看更多')
              .fontSize(13)
              .fontColor('#C41E3A')
            Text(' >')
              .fontSize(13)
              .fontColor('#C41E3A')
          }
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .borderRadius(12)
          .backgroundColor('#FFF4E6')
          .onClick(() => {
            AppStorage.setOrCreate('CurrentTabIndex', 1);
            promptAction.showToast({ message: '跳转到菜单页面' });
          })
        }
        .width('92%')
        .margin({ top: 25, bottom: 15 })
        .alignItems(VerticalAlign.Center)
        
        Grid() {
          GridItem() {
            this.NewProductCard("云南·米布豆乳酪", "￥12", "新品", 101)
          }
          GridItem() {
            this.NewProductCard("多肉葡萄冻冻", "￥18", "热销", 201)
          }
          GridItem() {
            this.NewProductCard("厚芋泥芋圆奶绿", "￥16", "推荐", 203)
          }
          GridItem() {
            this.NewProductCard("芝士莓莓", "￥19", "人气", 501)
          }
        }
        .columnsTemplate('1fr 1fr')
        .rowsGap(18)
        .columnsGap(18)
        .width('92%')
        .margin({ bottom: 20 })
      }
      .width('100%')
    }
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]  // 圣诞暖色渐变背景
    })
    .height('100%')
    .align(Alignment.Top)
  }

  @Builder
  FunctionItem(title: string, icon: string, desc: string, action: () => void) {
    Row() {
      Column() {
        Text(title).fontSize(16).fontWeight(FontWeight.Bold)
        Text(desc).fontSize(12).fontColor('#666').margin({ top: 4 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)

      // 优化后的图标显示
      Stack({ alignContent: Alignment.Center }) {
        // 图标背景圆形 - 使用圣诞主题色
        Circle({ width: 40, height: 40 })
          .fill(this.getFunctionIconBgColor(icon))
          .opacity(0.2)
        
        // 图标符号
        Text(this.getFunctionIconSymbol(icon))
          .fontSize(22)
          .fontColor(this.getFunctionIconColor(icon))
          .fontWeight(FontWeight.Bold)
      }
      .width(40)
      .height(40)
    }
    .width('100%')
    .height(80)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .border({ width: 1, color: '#FFE4E1', style: BorderStyle.Solid })  // 淡红色边框
    .padding(15)
    .shadow({ radius: 8, color: 'rgba(196, 30, 58, 0.15)', offsetX: 0, offsetY: 2 })
    .onClick(action)
    .stateStyles({
      pressed: { .backgroundColor('#FFF5F5') },
      normal: { .backgroundColor('#FFFFFF') }
    })
  }

  // 根据功能图标类型返回对应的图标符号
  getFunctionIconSymbol(icon: string): string {
    switch (icon) {
      case 'icon_order':
        return '📋';  // 自取点单 - 订单/清单图标
      case 'icon_takeout':
        return '🛵';  // 外卖点单 - 外卖配送图标
      case 'icon_recharge':
        return '💳';  // 充值有礼 - 卡片充值图标
      case 'icon_mall':
        return '🎁';  // 积分商城 - 礼品/商城图标
      default:
        return '⭐';
    }
  }

  // 根据功能图标类型返回对应的图标颜色
  getFunctionIconColor(icon: string): ResourceColor | string {
    switch (icon) {
      case 'icon_order':
        return '#4A90E2';  // 自取点单 - 蓝色
      case 'icon_takeout':
        return '#52C41A';  // 外卖点单 - 绿色
      case 'icon_recharge':
        return '#FAD961';  // 充值有礼 - 金黄色
      case 'icon_mall':
        return '#FF6B6B';  // 积分商城 - 红色
      default:
        return '#C19D65';
    }
  }

  // 根据功能图标类型返回对应的背景色
  getFunctionIconBgColor(icon: string): ResourceColor | string {
    switch (icon) {
      case 'icon_order':
        return '#4A90E2';  // 自取点单 - 蓝色
      case 'icon_takeout':
        return '#52C41A';  // 外卖点单 - 绿色
      case 'icon_recharge':
        return '#FAD961';  // 充值有礼 - 金黄色
      case 'icon_mall':
        return '#FF6B6B';  // 积分商城 - 红色
      default:
        return '#C19D65';
    }
  }

  @Builder
  VipBenefitItem(title: string, icon: string, action: () => void) {
    Column() {
      // 使用精美的图标容器，根据不同类型显示不同图标
      Stack({ alignContent: Alignment.Center }) {
        // 背景圆形，带有半透明效果
        Circle({ width: 48, height: 48 })
          .fill(this.getIconBgColor(icon))
          .opacity(0.2)
        
        // 显示精美的图标符号
        Text(this.getIconSymbol(icon))
          .fontSize(24)
          .fontColor(this.getIconColor(icon))
          .fontWeight(FontWeight.Bold)
      }
      .width(48)
      .height(48)
      
      Text(title).fontSize(12).fontColor(Color.White).margin({ top: 8 })
    }
    .onClick(action)
    .padding(5)
    .width(70)
    .alignItems(HorizontalAlign.Center)
  }

  // 根据图标类型返回对应的图标符号
  getIconSymbol(icon: string): string {
    switch (icon) {
      case 'icon_coupon':
        return '🎫';  // 满减券 - 票券图标
      case 'icon_discount':
        return '🏷️';  // 折扣券 - 标签图标
      case 'icon_gift':
        return '🎁';  // 生日礼 - 礼品盒图标
      case 'icon_vip_day':
        return '⭐';  // 会员日 - 星星图标
      default:
        return '🎁';
    }
  }

  // 根据图标类型返回对应的图标颜色
  getIconColor(icon: string): ResourceColor | string {
    switch (icon) {
      case 'icon_coupon':
        return '#FAD961';  // 金黄色
      case 'icon_discount':
        return '#FF6B6B';  // 红色
      case 'icon_gift':
        return '#FFA07A';  // 橙色
      case 'icon_vip_day':
        return '#9370DB';  // 紫色
      default:
        return '#C19D65';
    }
  }

  // 根据图标类型返回对应的背景色
  getIconBgColor(icon: string): ResourceColor | string {
    switch (icon) {
      case 'icon_coupon':
        return '#FAD961';  // 金黄色
      case 'icon_discount':
        return '#FF6B6B';  // 红色
      case 'icon_gift':
        return '#FFA07A';  // 橙色
      case 'icon_vip_day':
        return '#9370DB';  // 紫色
      default:
        return '#C19D65';
    }
  }

  @Builder
  ActivityCard(title: string, desc: string, image: string) {
    Stack({ alignContent: Alignment.BottomStart }) {
      // 根据活动标题选择对应的图片
      Image(this.getActivityImage(title))
        .width(280)
        .height(130)
        .borderRadius(12)
        .objectFit(ImageFit.Cover)
        .backgroundColor('#EEE')
        .alt(ImageUtil.getLoadingImage())
        .onError(() => {
          console.error(`[HomePage] 活动图片加载失败: ${title}`);
        })
      
      // 添加渐变遮罩，使文字更清晰 - 新品尝鲜使用特殊渐变
      if (title.includes('新品尝鲜') || title.includes('新品')) {
        Column()
          .width(280)
          .height(130)
          .borderRadius(12)
          .linearGradient({
            angle: 180,
            colors: [['rgba(196, 30, 58, 0.3)', 0.0], ['rgba(0,0,0,0.5)', 1.0]]  // 添加红色调突出新品
          })
      } else {
        Column()
          .width(280)
          .height(130)
          .borderRadius(12)
          .linearGradient({
            angle: 180,
            colors: [[Color.Transparent, 0.0], ['rgba(0,0,0,0.4)', 1.0]]
          })
      }
      
      Column() {
        Text(title).fontSize(16).fontWeight(FontWeight.Bold).fontColor(Color.White)
        Text(desc).fontSize(12).fontColor('#FFF8DC').margin({ top: 4 })  // 使用更柔和的白色
      }.padding(15)
      
      // 右上角小装饰 - 根据活动类型显示不同图标
      if (title.includes('新品尝鲜') || title.includes('新品')) {
        Text('🆕')
          .fontSize(18)
          .opacity(0.95)
          .margin({ top: 8, right: 8 })
      } else {
        Text('✨')
          .fontSize(14)
          .opacity(0.8)
          .margin({ top: 8, right: 8 })
      }
    }
    .margin({ right: 10 })
    .borderRadius(12)
    .shadow({ radius: 6, color: (title.includes('新品尝鲜') || title.includes('新品')) ? 'rgba(196, 30, 58, 0.3)' : 'rgba(196, 30, 58, 0.2)', offsetX: 0, offsetY: 3 })
    .onClick(() => {
      if (title.includes('新品尝鲜') || title.includes('新品')) {
        // 点击新品尝鲜，跳转到菜单页并筛选新品
        AppStorage.setOrCreate('CurrentTabIndex', 1);
        promptAction.showToast({ message: '查看新品' });
      } else {
        promptAction.showToast({ message: `参加 ${title} 活动` });
      }
    })
  }

  // 根据活动标题返回对应的图片资源
  getActivityImage(title: string): ResourceStr {
    if (title.includes('半价') || title.includes('第二杯')) {
      return $r('app.media.banjia');  // 半价位
    } else if (title.includes('双倍积分') || title.includes('会员日')) {
      return $r('app.media.jifen');  // 双倍积分位
    } else if (title.includes('新品尝鲜') || title.includes('新品')) {
      return $r('app.media.advt');  // 使用广告图，更有吸引力
    } else {
      return $r('app.media.background');  // 默认背景图
    }
  }

  @Builder
  NewProductCard(name: string, price: string, tag: string, productId: number) {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        // 图片区域 - 添加渐变遮罩
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(ImageUtil.getProductImage(productId))
            .width('100%')
            .height(160)
            .borderRadius({ topLeft: 16, topRight: 16 })
            .objectFit(ImageFit.Cover)
            .backgroundColor('#EEE')
            .alt(ImageUtil.getLoadingImage())
            .onError(() => {
              console.error(`[HomePage] 新品首发图片加载失败: 商品ID ${productId}, 商品名称: ${name}`);
            })
          
          // 标签徽章 - 优化样式
          Row() {
            Text(tag)
              .fontSize(10)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Bold)
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor('#C41E3A')  // 圣诞红色
          .borderRadius({ topLeft: 0, topRight: 16, bottomLeft: 12, bottomRight: 0 })
          .margin({ top: 8, right: 8 })
        }
        .width('100%')
        .height(160)

        // 内容区域
        Column() {
          Text(name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .lineHeight(22)
            .margin({ bottom: 10 })
          
          Row() {
            // 价格 - 优化显示
            Column() {
              Text(price)
                .fontSize(20)
                .fontColor('#E53E3E')
                .fontWeight(FontWeight.Bold)
            }
            .alignItems(HorizontalAlign.Start)
            
            Blank()
            
            // 购买按钮 - 优化样式
            Row() {
              Text('立即购买')
                .fontSize(13)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Medium)
            }
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('#C41E3A')  // 圣诞红色
            .borderRadius(16)
            .onClick(() => {
              AppStorage.setOrCreate('CurrentTabIndex', 1);
              promptAction.showToast({ message: `已将${name}加入购物车` });
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 12, bottom: 14 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
    }
    .backgroundColor(Color.White)
    .borderRadius(16)
    .border({ width: 2, color: '#FFE4E1', style: BorderStyle.Solid })  // 优化边框
    .shadow({ radius: 10, color: 'rgba(196, 30, 58, 0.2)', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      AppStorage.setOrCreate('CurrentTabIndex', 1);
      promptAction.showToast({ message: `查看 ${name} 详情` });
    })
  }
}