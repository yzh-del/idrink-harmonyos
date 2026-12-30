import { HomePage } from './HomePage';
import { MenuPage } from './MenuPage';
import { MinePage } from './MinePage';
import { OrdersPage } from './OrdersPage';
import { User } from '../model/ProductModel';

// 初始化全局状态
AppStorage.setOrCreate('CurrentTabIndex', 0);
// 初始化用户状态（如果不存在）
if (!AppStorage.has('GlobalUser')) {
  AppStorage.setOrCreate('GlobalUser', new User('', '', '游客', '普通会员', 0, 0.0));
}

@Entry
@Component
struct Index {
  // 双向绑定全局状态，当子组件修改值时，这里会自动更新，从而切换 Tab
  @StorageLink('CurrentTabIndex') currentIndex: number = 0;
  private controller: TabsController = new TabsController();

  // 监听 currentIndex 变化，同步控制器
  onPageShow() {
    // 简单的同步逻辑，实际 Tabs 组件绑定 currentIndex 后会自动切换
  }

  @Builder
  TabBuilder(title: string, index: number, iconStr: string) {
    Column() {
      // 选中态颜色变化
      Text("●") // 这里应替换为 Image($r('app.media.xxx'))
        .fontSize(22)
        .fontColor(this.currentIndex === index ? '#C19D65' : '#CCC')
        .margin({ bottom: 4 })

      Text(title)
        .fontColor(this.currentIndex === index ? '#C19D65' : '#999')
        .fontSize(10)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  build() {
    // index 参数绑定到 currentIndex，实现双向控制
    Tabs({ barPosition: BarPosition.End, controller: this.controller, index: this.currentIndex }) {
      TabContent() {
        HomePage()
      }
      .tabBar(this.TabBuilder("首页", 0, "icon_home"))

      TabContent() {
        MenuPage()
      }
      .tabBar(this.TabBuilder("点单", 1, "icon_menu"))

      TabContent() {
        OrdersPage()
      }
      .tabBar(this.TabBuilder("订单", 2, "icon_order"))

      TabContent() {
        MinePage()
      }
      .tabBar(this.TabBuilder("我的", 3, "icon_mine"))
    }
    .barWidth('100%')
    .barHeight(60)
    .vertical(false)
    .scrollable(false)
    .onChange((index: number) => {
      this.currentIndex = index;
    })
  }
}