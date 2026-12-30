import { router } from '@kit.ArkUI';
import { CartItem } from '../model/ProductModel';

@Entry
@Component
struct CheckoutPage {
  @StorageLink('GlobalCart') cartList: CartItem[] = [];
  // 1. 配送方式状态：'pickup' (自提) | 'delivery' (外送)
  @State deliveryType: string = 'pickup';

  // 模拟配送费：外送收3元
  getDeliveryFee(): number {
    return this.deliveryType === 'delivery' ? 3 : 0;
  }

  // 计算总价：商品总价 + 配送费
  getCartTotal(): number {
    const goodsTotal = this.cartList.reduce((sum, item) => sum + item.totalPrice, 0);
    return goodsTotal + this.getDeliveryFee();
  }

  getCartCount(): number {
    return this.cartList.reduce((sum, item) => sum + item.quantity, 0);
  }

  // 自定义切换按钮组件
  @Builder
  TypeButton(title: string, type: string) {
    Button(title)
      .type(ButtonType.Normal)
      .borderRadius(8)
      .backgroundColor(this.deliveryType === type ? '#C19D65' : '#FFFFFF') // 选中金色，未选中白色
      .fontColor(this.deliveryType === type ? Color.White : '#666666')
      .border({ width: 1, color: this.deliveryType === type ? '#C19D65' : '#EEEEEE' })
      .fontSize(14)
      .fontWeight(this.deliveryType === type ? FontWeight.Bold : FontWeight.Normal)
      .layoutWeight(1)
      .height(36)
      .onClick(() => {
        animateTo({ duration: 200 }, () => {
          this.deliveryType = type;
        })
      })
  }

  build() {
    Column() {
      // 1. 顶部导航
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
        Text("确认订单").fontSize(18).fontWeight(FontWeight.Bold).layoutWeight(1).textAlign(TextAlign.Center)
        Blank().width(24)
      }.width('100%').padding(15).backgroundColor(Color.White)

      Scroll() {
        Column() {
          // 2. 配送方式切换栏
          Row() {
            this.TypeButton("到店自取", "pickup")
            Blank().width(15)
            this.TypeButton("外卖配送", "delivery")
          }
          .width('92%')
          .margin({ top: 15 })

          // 3. 动态展示：门店信息 或 配送地址
          Column() {
            if (this.deliveryType === 'pickup') {
              // --- 自提模式 ---
              Column() {
                Text("吾饮良品 (安徽宁国店)").fontSize(16).fontWeight(FontWeight.Bold)
                Text("宁国市仙霞路26号").fontSize(12).fontColor('#999').margin({ top: 4 })
                Divider().color('#EEE').margin({ top: 15, bottom: 15 })
                Row() {
                  Text("立即取餐").fontSize(14).fontWeight(FontWeight.Bold)
                  Blank()
                  Text("约 15分钟 可取").fontSize(12).fontColor('#C19D65')
                }.width('100%')
              }.alignItems(HorizontalAlign.Start)
            } else {
              // --- 外送模式 ---
              Column() {
                Row() {
                  Column() {
                    Text("配送至：").fontSize(12).fontColor('#666')
                    Text("幸福小区 1栋 101").fontSize(18).fontWeight(FontWeight.Bold).margin({ top: 4 })
                    Text("张三 18888888888").fontSize(14).fontColor('#999').margin({ top: 4 })
                  }.alignItems(HorizontalAlign.Start)
                  Blank()
                  Text("修改 >").fontColor('#C19D65').fontSize(12)
                }.width('100%')
                Divider().color('#EEE').margin({ top: 15, bottom: 15 })
                Row() {
                  Text("立即配送").fontSize(14).fontWeight(FontWeight.Bold)
                  Blank()
                  Text("预计 30分钟 送达").fontSize(12).fontColor('#C19D65')
                }.width('100%')
              }
            }
          }
          .width('92%').backgroundColor(Color.White).borderRadius(12).padding(15).margin({ top: 10 })

          // 4. 商品列表
          Column() {
            ForEach(this.cartList, (item: CartItem) => {
              Row() {
                Image(item.product.image).width(60).height(60).borderRadius(6).backgroundColor('#F5F5F5')
                Column() {
                  Text(item.product.name).fontSize(14).fontWeight(FontWeight.Bold)
                  Text("x" + item.quantity).fontSize(12).fontColor('#999').margin({ top: 4 })
                }.layoutWeight(1).alignItems(HorizontalAlign.Start).padding({ left: 10 })
                Text("￥" + item.totalPrice).fontSize(16).fontWeight(FontWeight.Bold)
              }.width('100%').margin({ bottom: 15 })
            })
            Divider().color('#EEE').margin({ bottom: 15 })

            // 外送费显示
            if (this.deliveryType === 'delivery') {
              Row() {
                Text("配送费").fontSize(14).fontColor('#333')
                Blank()
                Text("￥3").fontSize(14).fontWeight(FontWeight.Bold)
              }.width('100%').margin({ bottom: 10 })
            }

            Row() {
              Blank()
              Text("合计 ￥").fontSize(12).fontWeight(FontWeight.Bold)
              Text(`${this.getCartTotal()}`).fontSize(20).fontWeight(FontWeight.Bold)
            }
          }
          .width('92%').backgroundColor(Color.White).borderRadius(12).padding(15).margin({ top: 10 })
        }
      }
      .width('100%').layoutWeight(1).linearGradient({
        angle: 180,
        colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
      })

      // 5. 底部支付条
      Row() {
        Text(`共${this.getCartCount()}件 合计 ￥${this.getCartTotal()}`).fontSize(14).fontWeight(FontWeight.Bold)
        Blank()
        Button("提交支付")
          .backgroundColor('#C19D65')
          .width(120)
          .height(44)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .onClick(() => {
            // 跳转到收银台，并传递参数
            router.pushUrl({
              url: 'pages/PaymentPage',
              params: {
                amount: this.getCartTotal(),
                deliveryType: this.deliveryType // 关键：传递类型
              }
            })
          })
      }
      .width('100%').padding({ left: 20, right: 20, top: 10, bottom: 20 }).backgroundColor(Color.White)
    }
    .height('100%').linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}