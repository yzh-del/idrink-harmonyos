import { Product, CartItem, User } from '../model/ProductModel';
import { router } from '@kit.ArkUI';

@CustomDialog
export struct ProductDialog {
  controller: CustomDialogController;
  @Prop product: Product;
  @State quantity: number = 1;
  addToCart: (item: CartItem) => void = () => {};

  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  // --- 规格选择状态 ---
  @State selectedSize: string = '大杯';
  @State selectedTemp: string = '标准冰';
  @State selectedSugar: string = '七分糖';
  @State selectedToppings: string[] = []; // 支持多选

  // --- 规格数据源 ---
  private readonly sizes: string[] = ['中杯', '大杯'];
  private readonly temps: string[] = ['标准冰', '少冰', '去冰', '温', '热'];
  private readonly sugars: string[] = ['标准糖', '七分糖', '三分糖', '不另加糖'];
  private readonly toppingsList: string[] = ['珍珠', '椰果', '布丁', '红豆', '芋圆'];

  // 计算单品总价（基础价 + 加料费）
  getUnitPrice(): number {
    // 假设每份加料 +1 元
    return this.product.price + (this.selectedToppings.length * 1);
  }

  // 计算最终总价
  getTotalPrice(): number {
    return this.getUnitPrice() * this.quantity;
  }

  // 切换加料选中状态
  toggleTopping(item: string) {
    const index = this.selectedToppings.indexOf(item);
    if (index !== -1) {
      // 如果已存在，则移除（创建新数组触发更新）
      this.selectedToppings = this.selectedToppings.filter(t => t !== item);
    } else {
      // 如果不存在，则添加（创建新数组触发更新）
      this.selectedToppings = [...this.selectedToppings, item];
    }
  }

  // 获取所有选中的规格描述
  getAllOptions(): string[] {
    const options = [this.selectedSize, this.selectedTemp, this.selectedSugar];
    return options.concat(this.selectedToppings);
  }

  build() {
    Column() {
      // 1. 顶部关闭栏
      Row() {
        Blank()
        Text("×")
          .fontSize(28)
          .fontColor('#999')
          .onClick(() => this.controller.close())
      }
      .width('100%')
      .padding({ top: 15, right: 15, bottom: 5 })

      if (this.product) {
        // 2. 商品基础信息
        Row() {
          Image(this.product.image)
            .width(80)
            .height(80)
            .borderRadius(8)
            .objectFit(ImageFit.Cover)
            .backgroundColor('#F5F5F5')
            .alt($r('app.media.startIcon'))
            .onError(() => {
              console.error(`[ProductDialog] 图片加载失败: 商品ID ${this.product.id}, 图片资源: ${this.product.image}`);
            })

          Column() {
            Text(this.product.name)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
            Text(this.product.desc)
              .fontSize(12)
              .fontColor('#999')
              .maxLines(2)
              .margin({ top: 5 })
          }
          .layoutWeight(1)
          .padding({ left: 12 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
        .alignItems(VerticalAlign.Top)

        Divider().color('#F5F5F5').margin({ top: 15, bottom: 10 })

        // 3. 规格选择区域 (可滚动)
        Scroll() {
          Column() {
            // --- 杯型 ---
            Text("杯型").fontSize(14).fontWeight(FontWeight.Bold).width('100%').margin({ bottom: 8 })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.sizes, (item: string) => {
                Text(item)
                  .fontSize(12)
                  .fontColor(this.selectedSize === item ? '#FFFFFF' : '#333333') // 直接绑定状态
                  .backgroundColor(this.selectedSize === item ? '#C19D65' : '#F5F5F5') // 直接绑定状态
                  .padding({ top: 8, bottom: 8, left: 16, right: 16 })
                  .borderRadius(6)
                  .margin({ right: 10, bottom: 10 })
                  .onClick(() => {
                    this.selectedSize = item; // 修改状态，立即刷新
                  })
              }, (item: string) => item)
            }.width('100%').margin({ bottom: 15 })

            // --- 温度 ---
            Text("温度").fontSize(14).fontWeight(FontWeight.Bold).width('100%').margin({ bottom: 8 })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.temps, (item: string) => {
                Text(item)
                  .fontSize(12)
                  .fontColor(this.selectedTemp === item ? '#FFFFFF' : '#333333')
                  .backgroundColor(this.selectedTemp === item ? '#C19D65' : '#F5F5F5')
                  .padding({ top: 8, bottom: 8, left: 16, right: 16 })
                  .borderRadius(6)
                  .margin({ right: 10, bottom: 10 })
                  .onClick(() => {
                    this.selectedTemp = item;
                  })
              }, (item: string) => item)
            }.width('100%').margin({ bottom: 15 })

            // --- 糖度 ---
            Text("糖度").fontSize(14).fontWeight(FontWeight.Bold).width('100%').margin({ bottom: 8 })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.sugars, (item: string) => {
                Text(item)
                  .fontSize(12)
                  .fontColor(this.selectedSugar === item ? '#FFFFFF' : '#333333')
                  .backgroundColor(this.selectedSugar === item ? '#C19D65' : '#F5F5F5')
                  .padding({ top: 8, bottom: 8, left: 16, right: 16 })
                  .borderRadius(6)
                  .margin({ right: 10, bottom: 10 })
                  .onClick(() => {
                    this.selectedSugar = item;
                  })
              }, (item: string) => item)
            }.width('100%').margin({ bottom: 15 })

            // --- 加料 ---
            Text("加料 (￥1/份)").fontSize(14).fontWeight(FontWeight.Bold).width('100%').margin({ bottom: 8 })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.toppingsList, (item: string) => {
                Text(item)
                  .fontSize(12)
                  .fontColor(this.selectedToppings.includes(item) ? '#FFFFFF' : '#333333')
                  .backgroundColor(this.selectedToppings.includes(item) ? '#C19D65' : '#F5F5F5')
                  .padding({ top: 8, bottom: 8, left: 16, right: 16 })
                  .borderRadius(6)
                  .margin({ right: 10, bottom: 10 })
                  .onClick(() => {
                    this.toggleTopping(item);
                  })
              }, (item: string) => item)
            }.width('100%')
          }
          .padding({ left: 20, right: 20 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)

        Divider().color('#F5F5F5').margin({ top: 10 })

        // 4. 底部操作栏
        Column() {
          // 价格与数量
          Row() {
            Column() {
              Row() {
                Text("￥").fontSize(14).fontColor('#E53E3E').baselineOffset(-2)
                Text(`${this.getTotalPrice()}`).fontSize(24).fontColor('#E53E3E').fontWeight(FontWeight.Bold)
              }
              Text(this.getAllOptions().join('/')).fontSize(10).fontColor('#999').maxLines(1).textOverflow({overflow: TextOverflow.Ellipsis}).width(200)
            }.alignItems(HorizontalAlign.Start)

            Blank()

            Row() {
              Button("-").backgroundColor('#F5F5F5').fontColor('#333').width(32).height(32).borderRadius(8)
                .onClick(() => { if (this.quantity > 1) this.quantity-- })
              Text(this.quantity.toString()).fontSize(16).fontWeight(FontWeight.Medium).margin({ left: 15, right: 15 })
              Button("+").backgroundColor('#C19D65').fontColor(Color.White).width(32).height(32).borderRadius(8)
                .onClick(() => this.quantity++)
            }
          }
          .width('100%')
          .padding({ top: 10, bottom: 15 })

          // 加入购物车按钮
          Button("加入购物车")
            .backgroundColor('#C19D65')
            .width('100%')
            .height(48)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .onClick(() => {
              // 登录拦截
              if (!this.currentUser || !this.currentUser.phone) {
                this.controller.close();
                router.pushUrl({ url: 'pages/LoginPage' });
                return;
              }
              // 添加到购物车
              const item = new CartItem(
                this.product,
                this.quantity,
                this.getTotalPrice(),
                this.getAllOptions()
              );
              this.addToCart(item);
              this.controller.close();
            })
        }
        .padding({ left: 20, right: 20, bottom: 20 })
        .backgroundColor(Color.White)
      }
    }
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 16, topRight: 16 })
    .width('100%')
    .height('85%')
  }
}