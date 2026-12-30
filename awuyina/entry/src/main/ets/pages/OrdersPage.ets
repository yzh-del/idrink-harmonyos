import { HttpUtil } from '../utils/HttpUtil';
import { Order, OrderItem, User } from '../model/ProductModel';
import { router } from '@kit.ArkUI';
import { ImageUtil } from '../utils/ImageUtil';

@Component
export struct OrdersPage {
  @State orderList: Order[] = [];
  @State filterType: string = '全部';
  @State isLoading: boolean = false;

  // [修改] 修复 Error: 10605038。使用构造函数初始化，解决 "Object literal must correspond to class" 错误
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  aboutToAppear() {
    this.fetchOrders();
  }

  async fetchOrders() {
    this.isLoading = true;

    try {
      // [关键点] 获取当前用户的 ID (手机号)
      // 只有当用户已登录(有phone)时才传参，否则后端可能返回所有公共订单或空
      const userId = (this.currentUser && this.currentUser.phone) ? this.currentUser.phone : '';

      // 发起 GET 请求，带上 userId 参数（如果 userId 为空，则不传参数）
      const url = userId ? `/orders?userId=${userId}` : '/orders';
      const res = await HttpUtil.get(url);

      if (res && (res as Record<string, Object>).success) {
        const orderData = (res as Record<string, Object>).data;
        // 确保返回的是数组
        if (Array.isArray(orderData)) {
          this.orderList = orderData as Order[];
        } else {
          this.orderList = [];
        }
      } else {
        this.orderList = [];
      }
    } catch (e) {
      console.error('获取订单列表失败:', JSON.stringify(e));
      this.orderList = [];
    } finally {
      this.isLoading = false;
    }
  }

  getFilteredOrders(): Order[] {
    if (this.filterType === '全部') {
      return this.orderList;
    }
    return this.orderList.filter(item => item.type === this.filterType);
  }

  getStatusColor(status: string): string {
    if (status === '制作中') return '#FF9800';
    if (status === '已出餐') return '#07C160';
    return '#333333';
  }

  @Builder
  OrderCard(order: Order) {
    Column() {
      // 头部
      Row() {
        Text(order.type)
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor(order.type === '外送' ? '#FF9800' : '#C19D65')
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(4)
          .margin({ right: 8 })

        Text(order.date).fontSize(12).fontColor('#999')

        Blank()

        Text(order.status)
          .fontSize(14)
          .fontColor(this.getStatusColor(order.status))
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .padding({ bottom: 12 })
      .border({ width: { bottom: 1 }, color: '#F5F5F7' })

      // 商品
      Column() {
        ForEach(order.items, (item: OrderItem) => {
          Row() {
            Text(item.product.name).fontSize(14).fontColor('#333').layoutWeight(1)
            Text(`x${item.quantity}`).fontSize(14).fontColor('#666')
          }.width('100%').margin({ top: 8 })
        })
      }.padding({ top: 8, bottom: 8 })

      // 地址信息
      if (order.type === '外送' && order.address) {
        Row() {
          Image($r('app.media.startIcon')).width(12).height(12).fillColor('#999')
          Text(order.address).fontSize(12).fontColor('#666').margin({ left: 4 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.width('100%').padding({ top: 4, bottom: 8 }).backgroundColor('#F9F9F9').borderRadius(4).margin({ top: 4 })
      }

      // 底部
      Row() {
        Text(`共 ${order.items.reduce((sum, i) => sum + i.quantity, 0)} 件商品`).fontSize(12).fontColor('#999').margin({ right: 10 })
        Text('实付 ￥').fontSize(12).fontColor('#333').baselineOffset(-2)
        Text(order.total.toString()).fontSize(18).fontWeight(FontWeight.Bold).fontColor('#333')

        Blank()

        if (order.status === '已完成' || order.status === '已出餐') {
          Button('再来一单')
            .backgroundColor(Color.White)
            .fontColor('#333')
            .fontSize(12)
            .height(28)
            .border({ width: 1, color: '#DDD' })
        } else {
          Button('联系门店')
            .backgroundColor(Color.White)
            .fontColor('#C19D65')
            .fontSize(12)
            .height(28)
            .border({ width: 1, color: '#C19D65' })
        }
      }
      .width('100%').padding({ top: 12 }).alignItems(VerticalAlign.Bottom)
    }
    .width('100%').backgroundColor(Color.White).borderRadius(12).padding(15).margin({ bottom: 15 }).shadow({ radius: 5, color: 'rgba(0,0,0,0.05)' })
  }

  @Builder
  FilterTab(text: string) {
    Column() {
      Text(text)
        .fontSize(14)
        .fontWeight(this.filterType === text ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.filterType === text ? '#333' : '#999')
        .margin({ bottom: 8 })
      if (this.filterType === text) {
        Row().width(20).height(3).backgroundColor('#C19D65').borderRadius(2)
      }
    }.height(40).justifyContent(FlexAlign.End).onClick(() => { this.filterType = text; })
  }

  build() {
    Column() {
      Text("我的订单").fontSize(18).fontWeight(FontWeight.Bold).width('100%').padding({ top: 15, bottom: 5, left: 15 }).backgroundColor(Color.White)
      Row() {
        Row() {
          this.FilterTab('全部')
          Blank().width(30)
          this.FilterTab('自提')
          Blank().width(30)
          this.FilterTab('外送')
        }.padding({ left: 15 })
      }.width('100%').backgroundColor(Color.White).padding({ bottom: 5 })

      Refresh({ refreshing: $$this.isLoading }) {
        List() {
          ForEach(this.getFilteredOrders(), (order: Order) => {
            ListItem() { this.OrderCard(order) }
          })
          if (this.getFilteredOrders().length === 0 && !this.isLoading) {
            ListItem() {
              Column() {
                Image(ImageUtil.getLoadingImage()).width(80).height(80).opacity(0.5).margin({ bottom: 10 })
                Text("暂无相关订单").fontSize(14).fontColor('#999')
              }.width('100%').margin({ top: 100 }).alignItems(HorizontalAlign.Center)
            }
          }
          ListItem().height(80)
        }
        .width('100%').layoutWeight(1).padding(15).linearGradient({
          angle: 180,
          colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
        })
      }
      .onRefreshing(() => {
        this.fetchOrders();
      })
    }
    .height('100%').linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}