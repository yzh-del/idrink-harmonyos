import { router } from '@kit.ArkUI';
import { HttpUtil } from '../utils/HttpUtil';
import { StoreInfo } from '../model/ProductModel';
import { ImageUtil } from '../utils/ImageUtil';

@Entry
@Component
struct StoreEditPage {
  @StorageLink('GlobalStoreInfo') currentStore: StoreInfo = new StoreInfo(0, "", "");
  @State storeList: StoreInfo[] = [];
  @State isLoading: boolean = false;

  aboutToAppear() {
    this.fetchStores();
    // 检查是否有从地图页面选择的门店
    const selectedStore = AppStorage.get('SelectedStore') as StoreInfo | undefined;
    if (selectedStore) {
      this.selectStore(selectedStore);
      AppStorage.delete('SelectedStore');
    }
  }

  async fetchStores() {
    this.isLoading = true;
    try {
      // 请求后端获取所有门店
      const res = await HttpUtil.get('/stores');
      if (res && (res as Record<string, Object>).success) {
        const data = (res as Record<string, Object>).data;
        // 确保返回的是数组
        if (Array.isArray(data)) {
          // 转换数据
          this.storeList = (data as Record<string, Object>[]).map((item: Record<string, Object>) => {
            return new StoreInfo(
              typeof item.id === 'number' ? item.id : parseInt(`${item.id || 0}`),
              item.name ? `${item.name}` : '',
              item.distance ? `${item.distance}` : '',
              item.address ? `${item.address}` : '',
              item.phone ? `${item.phone}` : ''
            );
          });
        } else {
          this.storeList = [];
        }
      } else {
        this.storeList = [];
      }
    } catch (e) {
      console.error('获取门店列表失败:', JSON.stringify(e));
      this.storeList = [];
    } finally {
      this.isLoading = false;
    }
  }

  selectStore(store: StoreInfo) {
    // 更新全局门店信息
    this.currentStore = store;
    // 返回上一页
    router.back();
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())
        Text("选择门店").fontSize(18).fontWeight(FontWeight.Bold).margin({ left: 16 }).layoutWeight(1)
        // 地图按钮
        Row() {
          Text('🗺️')
            .fontSize(18)
          Text("地图").fontSize(14).fontColor('#C41E3A').margin({ left: 6 }).fontWeight(FontWeight.Medium)
        }
        .padding({ left: 14, right: 14, top: 8, bottom: 8 })
        .borderRadius(20)
        .backgroundColor('#FFF4E6')
        .border({ width: 1, color: '#FFE4E1', style: BorderStyle.Solid })
        .onClick(() => {
          router.pushUrl({ url: 'pages/MapPage' }).catch((err: Error) => {
            console.error('跳转到地图页面失败:', JSON.stringify(err));
          });
        })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Color.White)
      .shadow({ radius: 4, color: 'rgba(0,0,0,0.05)' })

      if (this.isLoading) {
        Column() {
          Image(ImageUtil.getLoadingImage()).width(60).height(60)
          Text("加载门店中...").fontSize(14).fontColor('#999').margin({ top: 15 })
        }.margin({ top: 100 }).width('100%').alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(this.storeList, (store: StoreInfo) => {
            ListItem() {
              Row() {
                Column() {
                  Row() {
                    Text(store.name)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.currentStore.name === store.name ? '#C19D65' : '#333')

                    if (this.currentStore.name === store.name) {
                      Text("当前选择")
                        .fontSize(10)
                        .fontColor(Color.White)
                        .backgroundColor('#C19D65')
                        .borderRadius(4)
                        .padding({ left: 4, right: 4 })
                        .margin({ left: 8 })
                    }
                  }

                  Text(store.address).fontSize(12).fontColor('#666').margin({ top: 6 })
                  Text(`距离 ${store.distance}`).fontSize(12).fontColor('#999').margin({ top: 4 })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)

                Button("去点单")
                  .backgroundColor(this.currentStore.name === store.name ? '#f0f0f0' : '#C19D65')
                  .fontColor(this.currentStore.name === store.name ? '#999' : Color.White)
                  .fontSize(12)
                  .height(28)
                  .onClick(() => this.selectStore(store))
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .margin({ bottom: 12 })
            }
          })
        }
        .width('100%')
        .padding(16)
        .layoutWeight(1)
      }
    }
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }
}