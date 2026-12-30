import { router, promptAction } from '@kit.ArkUI';
import webview from '@ohos.web.webview';
import { HttpUtil } from '../utils/HttpUtil';
import { StoreInfo } from '../model/ProductModel';
import { ImageUtil } from '../utils/ImageUtil';

// 门店位置数据（示例坐标，实际应该从后端获取或使用地理编码API）
interface StoreLocation {
  store: StoreInfo;
  latitude: number;
  longitude: number;
}

// 位置信息接口
interface LocationInfo {
  latitude: number;
  longitude: number;
}

@Entry
@Component
struct MapPage {
  @State storeList: StoreInfo[] = [];
  @State storeLocations: StoreLocation[] = [];
  @State currentLocation: LocationInfo | null = null;
  @State isLoading: boolean = true;
  @State mapUrl: string = '';
  @State showMapError: boolean = false;
  private webController: webview.WebviewController = new webview.WebviewController();

  aboutToAppear() {
    this.fetchStores();
    this.getCurrentLocation();
  }

  async fetchStores() {
    try {
      const res = await HttpUtil.get('/stores');
      if (res && (res as Record<string, Object>).success) {
        const data = (res as Record<string, Object>).data;
        if (Array.isArray(data)) {
          this.storeList = (data as Record<string, Object>[]).map((item: Record<string, Object>) => {
            return new StoreInfo(
              typeof item.id === 'number' ? item.id : parseInt(`${item.id || 0}`),
              item.name ? `${item.name}` : '',
              item.distance ? `${item.distance}` : '',
              item.address ? `${item.address}` : '',
              item.phone ? `${item.phone}` : ''
            );
          });
          
          // 为每个门店生成示例坐标（实际应该使用地理编码API）
          this.storeLocations = this.storeList.map((store: StoreInfo, index: number): StoreLocation => {
            // 使用示例坐标，实际应该通过地址解析获取真实坐标
            // 这里使用宁国市的大概坐标范围
            const baseLat = 30.6333; // 宁国市纬度
            const baseLng = 118.9833; // 宁国市经度
            const location: StoreLocation = {
              store: store,
              latitude: baseLat + (index * 0.01), // 每个门店偏移一点
              longitude: baseLng + (index * 0.01)
            };
            return location;
          });
          
          this.generateMapUrl();
        }
      }
    } catch (e) {
      console.error('获取门店列表失败:', JSON.stringify(e));
      promptAction.showToast({ message: '获取门店信息失败' });
    } finally {
      this.isLoading = false;
    }
  }

  getCurrentLocation() {
    // 暂时使用默认位置，避免使用已弃用的geolocation API
    // 实际项目中可以使用新的定位API或通过其他方式获取位置
    try {
      // 使用默认位置（宁国市）
      const defaultLocation: LocationInfo = {
        latitude: 30.6333,
        longitude: 118.9833
      };
      this.currentLocation = defaultLocation;
      this.generateMapUrl();
    } catch (error) {
      console.warn('定位服务异常:', JSON.stringify(error));
      // 使用默认位置（宁国市）
      const defaultLocation: LocationInfo = {
        latitude: 30.6333,
        longitude: 118.9833
      };
      this.currentLocation = defaultLocation;
      this.generateMapUrl();
    }
  }

  selectStore(store: StoreInfo) {
    // 将选择的门店保存到AppStorage，供其他页面使用
    AppStorage.setOrCreate('SelectedStore', store);
    promptAction.showToast({ message: `已选择 ${store.name}` });
    router.back();
  }

  generateMapUrl() {
    if (this.storeLocations.length === 0) {
      this.mapUrl = '';
      return;
    }

    // 计算地图中心点
    let centerLat = this.currentLocation?.latitude || 30.6333;
    let centerLng = this.currentLocation?.longitude || 118.9833;
    
    if (this.storeLocations.length > 0) {
      // 如果有门店，计算所有门店的中心点
      const avgLat = this.storeLocations.reduce((sum, loc) => sum + loc.latitude, 0) / this.storeLocations.length;
      const avgLng = this.storeLocations.reduce((sum, loc) => sum + loc.longitude, 0) / this.storeLocations.length;
      centerLat = avgLat;
      centerLng = avgLng;
    }

    // 转义门店名称和地址中的特殊字符
    const escapeHtml = (text: string): string => {
      return text.replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#039;');
    };

    // 门店标记数据接口
    interface MarkerData {
      lat: number;
      lng: number;
      name: string;
      address: string;
      distance: string;
    }

    // 生成门店标记数据
    const markersData: MarkerData[] = this.storeLocations.map((loc): MarkerData => {
      const marker: MarkerData = {
        lat: loc.latitude,
        lng: loc.longitude,
        name: escapeHtml(loc.store.name),
        address: escapeHtml(loc.store.address),
        distance: escapeHtml(loc.store.distance)
      };
      return marker;
    });

    // 构建HTML内容
    const htmlContent = `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <title>门店地图</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    body, html { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; }
    #mapContainer { width: 100%; height: 100%; }
  </style>
</head>
<body>
  <div id="mapContainer"></div>
  <script>
    try {
      // 初始化地图
      var map = L.map('mapContainer').setView([${centerLat}, ${centerLng}], 13);
      
      // 添加OpenStreetMap图层
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '© OpenStreetMap contributors',
        maxZoom: 19
      }).addTo(map);
      
      // 添加门店标记
      var markers = [];
      var markersData = ${JSON.stringify(markersData)};
      
      markersData.forEach(function(markerData, index) {
        var marker = L.marker([markerData.lat, markerData.lng]).addTo(map);
        var popupContent = '<b>' + markerData.name + '</b><br/>' + markerData.address + '<br/>距离: ' + markerData.distance + 
          '<br/><button onclick="selectStore(' + index + ')" style="margin-top:8px;padding:6px 12px;background:#C41E3A;color:white;border:none;border-radius:4px;cursor:pointer;">选择此门店</button>';
        marker.bindPopup(popupContent);
        
        // 点击标记时也可以选择门店
        marker.on('click', function() {
          // 标记点击事件已经在bindPopup中处理
        });
        
        markers.push(marker);
      });
      
      // 选择门店的函数（供popup中的按钮调用）
      window.selectStore = function(index) {
        var storeData = markersData[index];
        if (window.ohos && window.ohos.postMessage) {
          window.ohos.postMessage(JSON.stringify({
            type: 'selectStore',
            index: index,
            name: storeData.name,
            address: storeData.address
          }));
        }
      };
      
      // 添加当前位置标记
      ${this.currentLocation ? `
      var currentMarker = L.marker([${this.currentLocation.latitude}, ${this.currentLocation.longitude}], {
        icon: L.icon({
          iconUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-red.png',
          iconSize: [25, 41],
          iconAnchor: [12, 41],
          popupAnchor: [1, -34]
        })
      }).addTo(map);
      currentMarker.bindPopup('<b>我的位置</b>');
      markers.push(currentMarker);
      ` : ''}
      
      // 自适应显示所有标记
      if (markers.length > 0) {
        var group = new L.featureGroup(markers);
        map.fitBounds(group.getBounds().pad(0.1));
      }
    } catch (error) {
      document.getElementById('mapContainer').innerHTML = '<div style="padding:20px;text-align:center;color:#666;">地图加载失败: ' + error.message + '</div>';
    }
  </script>
</body>
</html>`;

    // 使用data:协议编码HTML内容
    this.mapUrl = 'data:text/html;charset=utf-8,' + encodeURIComponent(htmlContent);
    this.showMapError = false;
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Row() {
          Text('←')
            .fontSize(24)
            .fontColor('#333')
            .fontWeight(FontWeight.Bold)
            .width(32)
            .height(32)
            .textAlign(TextAlign.Center)
            .onClick(() => router.back())
        }
        .width(40)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .margin({ left: 8 })

        Text("门店地图")
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 16 })
          .layoutWeight(1)

        // 刷新按钮
        Text("刷新")
          .fontSize(14)
          .fontColor('#C19D65')
          .margin({ right: 16 })
          .onClick(() => {
            this.isLoading = true;
            this.fetchStores();
            this.getCurrentLocation();
          })
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })

      // 地图区域
      if (this.isLoading) {
        Column() {
          Image(ImageUtil.getLoadingImage())
            .width(60)
            .height(60)
          Text("加载地图中...")
            .fontSize(14)
            .fontColor('#999')
            .margin({ top: 15 })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.showMapError || this.mapUrl === '') {
        // 地图加载失败或URL为空时显示错误信息
        Column() {
          Image($r('app.media.foreground'))
            .width(80)
            .height(80)
            .opacity(0.3)
          Text('地图加载失败')
            .fontSize(16)
            .fontColor('#999')
            .margin({ top: 20 })
          Text('请检查网络连接')
            .fontSize(14)
            .fontColor('#CCC')
            .margin({ top: 8 })
          Button('重试')
            .backgroundColor('#C19D65')
            .fontColor(Color.White)
            .margin({ top: 20 })
            .onClick(() => {
              this.isLoading = true;
              this.showMapError = false;
              this.fetchStores();
              this.getCurrentLocation();
            })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        // 使用Web组件加载地图
        Web({ controller: this.webController, src: this.mapUrl })
          .layoutWeight(1)
          .width('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .fileAccess(true)
          .onPageEnd((event) => {
            if (event) {
              console.info('地图页面加载完成');
              this.showMapError = false;
            }
          })
          .onErrorReceive((event) => {
            console.error('地图加载错误:', JSON.stringify(event));
            this.showMapError = true;
          })
          .onHttpErrorReceive((event) => {
            console.error('地图HTTP错误:', JSON.stringify(event));
            this.showMapError = true;
          })
      }

      // 门店列表（底部抽屉）
      if (this.storeList.length > 0) {
        Column() {
          Row() {
            Text(`共找到 ${this.storeList.length} 家门店`)
              .fontSize(14)
              .fontColor('#666')
              .fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .backgroundColor('#F5F5F5')

          List({ space: 8 }) {
            ForEach(this.storeList, (store: StoreInfo) => {
              ListItem() {
                Row() {
                  Column() {
                    Text(store.name)
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333')
                    Text(store.address)
                      .fontSize(12)
                      .fontColor('#666')
                      .margin({ top: 4 })
                    Row() {
                      Text(`距离 ${store.distance}`)
                        .fontSize(11)
                        .fontColor('#999')
                      if (store.phone) {
                        Text(` | ${store.phone}`)
                          .fontSize(11)
                          .fontColor('#999')
                      }
                    }
                    .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                }
                .width('100%')
                .padding(12)
                .backgroundColor(Color.White)
                .borderRadius(8)
                .onClick(() => {
                  // 点击门店，可以选择该门店
                  this.selectStore(store);
                })
              }
            }, (store: StoreInfo) => store.id.toString())
          }
          .layoutWeight(1)
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        }
        .height(200)
        .width('100%')
        .backgroundColor(Color.White)
        .borderRadius({ topLeft: 16, topRight: 16 })
        .shadow({ radius: 8, color: 'rgba(0,0,0,0.1)' })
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

