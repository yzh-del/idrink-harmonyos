import { CATEGORIES, Product, CartItem, Category, StoreInfo, PRODUCTS, User } from '../model/ProductModel'; // [修改] 引入 User
import { ProductDialog } from '../view/ProductDialog';
import { router, PromptAction } from '@kit.ArkUI';
import { HttpUtil } from '../utils/HttpUtil';
import { ImageUtil } from '../utils/ImageUtil';

// 定义后端返回数据的接口
interface RawProduct {
  id: number;
  categoryId: number;
  name: string;
  desc: string;
  price: number;
  image?: string;
  tags?: string[];
}

interface RawCategory {
  id: number;
  name: string;
}

// 初始化全局门店信息默认值
AppStorage.setOrCreate('GlobalStoreInfo', new StoreInfo(0, "吾饮良品 (加载中...)", "正在定位..."));

@Component
export struct MenuPage {
  @State currentCategoryIndex: number = 0;
  @State cartList: CartItem[] = [];
  @State showCartDetail: boolean = false;

  @State productList: Product[] = [];
  @State categoryList: Category[] = [];
  @State selectedProduct: Product | null = null;
  @StorageLink('GlobalStoreInfo') currentStore: StoreInfo = new StoreInfo(0, "", "");

  // [新增] 获取当前登录用户
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  // [新增] 刷新状态控制
  @State isRefreshing: boolean = false;

  aboutToAppear() {
    this.fetchInitData();
    if (!this.currentStore.name || this.currentStore.name.includes("加载中")) {
      this.fetchDefaultStore();
    }
  }

  async fetchInitData() {
    try {
      console.info('正在请求商品数据...');
      const res = await HttpUtil.get('/init');

      if (res && (res as Record<string, Object>).success) {
        const data = (res as Record<string, Object>);
        const rawProducts = data.products as RawProduct[];
        const rawCategories = data.categories as RawCategory[];
        
        // 调试：打印第一个商品的图片路径
        if (rawProducts.length > 0) {
          console.info(`[MenuPage] 第一个商品图片路径示例: ${rawProducts[0].image}`);
          console.info(`[MenuPage] 服务器基础URL: ${HttpUtil.getServerBaseUrl()}`);
        }

        this.productList = rawProducts.map((p: RawProduct) => {
          // 处理图片资源：支持本地资源和网络图片URL
          let imageResource: ResourceStr | string;
          
          if (p.image) {
            const imagePath = p.image as string;
            console.info(`[MenuPage] 处理商品 ${p.id} (${p.name}) 的图片路径: ${imagePath}`);
            
            // 使用ImageUtil判断和处理图片路径
            if (ImageUtil.isNetworkImage(imagePath)) {
              // 网络图片：构建完整URL（确保是完整URL字符串）
              imageResource = ImageUtil.buildImageUrl(imagePath);
              console.info(`[MenuPage] 网络图片URL: ${imageResource}`);
            } else {
              // 本地资源
              imageResource = ImageUtil.getImageByName(imagePath);
              console.info(`[MenuPage] 本地资源: ${imagePath}`);
            }
          } else {
            // 没有图片路径，使用商品ID映射到本地资源
            imageResource = ImageUtil.getProductImage(p.id);
            console.info(`[MenuPage] 使用ID映射本地资源`);
          }
          
          return new Product(
            p.id,
            p.categoryId,
            p.name,
            p.desc,
            p.price,
            imageResource,
            p.tags || []
          );
        });

        this.categoryList = rawCategories.map((c: RawCategory) => new Category(c.id, c.name));

      } else {
        console.warn('接口请求未成功，加载本地兜底数据');
        this.loadFallbackData();
      }
    } catch (e) {
      console.error('网络异常，加载本地兜底数据', JSON.stringify(e));
      this.loadFallbackData();
    } finally {
      this.isRefreshing = false;
    }
  }

  loadFallbackData() {
    this.productList = PRODUCTS;
    this.categoryList = CATEGORIES;
    this.checkSelection();
  }

  checkSelection() {
    if (this.productList.length > 0 && !this.selectedProduct) {
      this.selectedProduct = this.productList[0];
    }
  }

  async fetchDefaultStore() {
    try {
      const res = await HttpUtil.get('/store');
      if (res && (res as Record<string, Object>).success) {
        const data = (res as Record<string, Object>).data as Record<string, Object>;
        this.currentStore =
          new StoreInfo(data.id as number, data.name as string, data.distance as string, data.address as string,
            data.phone as string);
      }
    } catch (e) {
    }
  }

  getFilteredProducts(): Product[] {
    if (!this.categoryList || this.categoryList.length === 0 || this.currentCategoryIndex >= this.categoryList.length) {
      return [];
    }
    const currentCatId = this.categoryList[this.currentCategoryIndex].id;

    if (!this.productList || this.productList.length === 0) {
      return [];
    }
    return this.productList.filter(p => p.categoryId === currentCatId);
  }

  dialogController: CustomDialogController | null = null;

  openProductDialog(product: Product) {
    this.selectedProduct = product;
    if (this.dialogController) {
      this.dialogController = null;
    }
    this.dialogController = new CustomDialogController({
      builder: ProductDialog({
        product: this.selectedProduct,
        addToCart: (item: CartItem) => {
          this.cartList.push(item);
        }
      }),
      alignment: DialogAlignment.Bottom,
      customStyle: true,
      autoCancel: true,
      offset: { dx: 0, dy: 0 }
    });
    this.dialogController.open();
  }

  getCartTotal(): number {
    return this.cartList.reduce((sum, item) => sum + item.totalPrice, 0);
  }

  getCartCount(): number {
    return this.cartList.reduce((sum, item) => sum + item.quantity, 0);
  }

  // 购物车图标组件 - 美观的购物车图标
  @Builder
  CartIcon() {
    Stack({ alignContent: Alignment.Center }) {
      // 购物车图标背景圆形 - 渐变效果
      Circle({ width: 44, height: 44 })
        .fill('#C19D65')
        .opacity(0.12)
      
      // 购物车图标 - 使用大号emoji，更清晰美观
      Text('🛒')
        .fontSize(26)
        .fontWeight(FontWeight.Medium)
        .opacity(0.9)
    }
    .width(44)
    .height(44)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        // 1. 顶部店铺信息
        Row() {
          Column() {
            Row() {
              Text(this.currentStore.name).fontSize(18).fontWeight(FontWeight.Bold)
              Text(" >").fontSize(18).fontWeight(FontWeight.Bold).fontColor('#666')
            }
            .onClick(() => {
              router.pushUrl({ url: 'pages/StoreEditPage' });
            })

            Text(`距离您 ${this.currentStore.distance}`).fontSize(12).fontColor('#999').margin({ top: 4 })
          }.alignItems(HorizontalAlign.Start)

          Blank()
          Image($r('app.media.app_icon')).width(24).height(24)
        }.width('100%').padding(15).backgroundColor(Color.White)

        // 2. 主体内容：左右分栏
        Row() {
          // 左侧分类
          List() {
            ForEach(this.categoryList, (item: Category, index: number) => {
              ListItem() {
                Text(item.name)
                  .fontSize(14)
                  .fontColor(this.currentCategoryIndex === index ? '#C19D65' : '#666')
                  .fontWeight(this.currentCategoryIndex === index ? FontWeight.Bold : FontWeight.Normal)
              }
              .width('100%')
              .height(55)
              .backgroundColor(this.currentCategoryIndex === index ? Color.White : '#FFF8F0')
              .align(Alignment.Center)
              .onClick(() => {
                this.currentCategoryIndex = index;
              })
            })
          }.width('25%').height('100%').linearGradient({
            angle: 90,
            colors: [['#FFF8F0', 0.0], ['#FFE8E8', 1.0]]
          })

          // 右侧商品列表
          Refresh({ refreshing: $$this.isRefreshing, offset: 60, friction: 60 }) {
            List() {
              ListItem() {
                Text(this.categoryList.length > 0 ? this.categoryList[this.currentCategoryIndex].name : "加载中...")
                  .fontSize(12).fontColor('#999').margin({ top: 10, bottom: 10 })
              }

              if (this.getFilteredProducts().length === 0) {
                ListItem() {
                  Column() {
                    if (this.productList.length === 0) {
                      // 数据加载中
                      Image(ImageUtil.getLoadingImage())
                        .width(80)
                        .height(80)
                        .margin({ bottom: 15 })
                      Text("数据加载中...").fontSize(14).fontColor('#999')
                    } else {
                      // 该分类下暂无商品
                      Image(ImageUtil.getLoadingImage())
                        .width(80)
                        .height(80)
                        .opacity(0.5)
                        .margin({ bottom: 15 })
                      Text("该分类下暂无商品").fontSize(14).fontColor('#999')
                    }
                    Text("下拉刷新试试").fontSize(12).fontColor('#C19D65').margin({ top: 20 })
                  }.width('100%').alignItems(HorizontalAlign.Center).padding({ top: 50, bottom: 50 })
                }
              } else {
                ForEach(this.getFilteredProducts(), (product: Product) => {
                  ListItem() {
                    Row() {
                      // Image组件支持ResourceStr和string（网络URL）
                      // 图片URL已在数据准备阶段处理完成
                      Image(product.image)
                        .width(85)
                        .height(85)
                        .borderRadius(8)
                        .backgroundColor('#EEE')
                        .objectFit(ImageFit.Cover)
                        .alt($r('app.media.startIcon'))
                        .onError(() => {
                          console.error(`[MenuPage] 图片加载失败: 商品ID ${product.id}, 图片类型: ${typeof product.image}, 值: ${product.image}`);
                        })
                        .onComplete(() => {
                          if (typeof product.image === 'string') {
                            console.info(`[MenuPage] 网络图片加载成功: 商品ID ${product.id}, URL: ${product.image}`);
                          }
                        })
                      Column() {
                        Text(product.name)
                          .fontSize(16)
                          .fontWeight(FontWeight.Bold)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                        Text(product.desc).fontSize(12).fontColor('#999').maxLines(1).margin({ top: 4 })

                        if (product.tags.length > 0) {
                          Row() {
                            ForEach(product.tags, (tag: string) => {
                              Text(tag)
                                .fontSize(10)
                                .fontColor('#E53E3E')
                                .border({ width: 1, color: '#FFCDD2' })
                                .borderRadius(2)
                                .padding(2)
                                .margin({ right: 4 })
                            })
                          }.margin({ top: 4 })
                        }

                        Row() {
                          Text("￥" + product.price).fontSize(18).fontColor('#E53E3E').fontWeight(FontWeight.Bold)
                          Blank()
                          Button("选规格")
                            .backgroundColor('#C19D65')
                            .fontSize(12)
                            .height(28)
                            .onClick(() => {
                              this.openProductDialog(product);
                            })
                        }.width('100%').margin({ top: 10 })
                      }.layoutWeight(1).padding({ left: 10 }).alignItems(HorizontalAlign.Start)
                    }.width('100%').padding({ bottom: 20 })
                  }
                })
              }
              ListItem().height(80)
            }
            .width('100%')
            .height('100%')
            .padding(10)
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('75%')
          .height('100%')
          .onRefreshing(() => {
            this.fetchInitData();
          })

        }.height('100%').layoutWeight(1)
      }.height('100%')

      if (this.showCartDetail) {
        Rect().width('100%').height('100%').fill('rgba(0,0,0,0.4)')
          .onClick(() => this.showCartDetail = false)
      }

      if (this.showCartDetail) {
        Column() {
          Row() {
            Text("已选商品").fontSize(14).fontColor('#666')
            Blank()
            Text("清空").fontSize(14).fontColor('#666').onClick(() => {
              this.cartList = [];
              this.showCartDetail = false;
            })
          }.width('100%').padding(15).backgroundColor('#F9F9F9')

          List() {
            ForEach(this.cartList, (item: CartItem) => {
              ListItem() {
                Row() {
                  Text(item.product.name).layoutWeight(1)
                  Text("x" + item.quantity).fontColor('#999').margin({ right: 20 })
                  Text("￥" + item.totalPrice).fontWeight(FontWeight.Bold)
                }.padding(15).width('100%')
              }
            })
          }.height(200)
        }
        .width('100%')
        .backgroundColor(Color.White)
        .margin({ bottom: 60 })
        .borderRadius({ topLeft: 16, topRight: 16 })
      }

      if (this.cartList.length > 0) {
        Row() {
          Row() {
            Stack({ alignContent: Alignment.TopEnd }) {
              // 使用自定义购物车图标组件
              this.CartIcon()
              
              // 商品数量徽章 - 优化样式
              if (this.getCartCount() > 0) {
                Row() {
                  Text(this.getCartCount().toString())
                    .fontSize(11)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                }
                .width(this.getCartCount() > 99 ? 28 : (this.getCartCount() > 9 ? 22 : 20))
                .height(20)
                .justifyContent(FlexAlign.Center)
                .backgroundColor('#E53E3E')
                .borderRadius(10)
                .padding({ left: 4, right: 4 })
                .margin({ right: -8, top: -8 })
                .border({ width: 2.5, color: Color.White, style: BorderStyle.Solid })
                .shadow({ radius: 4, color: 'rgba(229, 62, 62, 0.3)', offsetX: 0, offsetY: 2 })
              }
            }
            .padding({ right: 5 })

            Column() {
              Text('合计')
                .fontSize(12)
                .fontColor('#999')
                .margin({ bottom: 2 })
              Text(`￥${this.getCartTotal()}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor('#C19D65')
            }
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 12 })
          }
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            animateTo({ duration: 300 }, () => {
              this.showCartDetail = !this.showCartDetail;
            })
          })

          Button("去结算")
            .backgroundColor('#C19D65')
            .height(44)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .width(100)
            .borderRadius(22)
            .shadow({ radius: 6, color: 'rgba(193, 157, 101, 0.3)', offsetX: 0, offsetY: 3 })
            .onClick(() => {
              // [核心修改] 再次检查登录状态 (防止购物车已有商品但未登录的异常情况)
              if (!this.currentUser || !this.currentUser.phone) {
                router.pushUrl({ url: 'pages/LoginPage' });
                return;
              }
              AppStorage.setOrCreate('GlobalCart', this.cartList);
              router.pushUrl({ url: 'pages/CheckoutPage' });
            })
        }
        .width('92%')
        .height(64)
        .backgroundColor(Color.White)
        .borderRadius(32)
        .shadow({ radius: 12, color: 'rgba(0,0,0,0.15)', offsetX: 0, offsetY: 4 })
        .margin({ bottom: 20 })
        .padding({ left: 20, right: 15 })
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}