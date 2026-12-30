import { router, promptAction } from '@kit.ArkUI';
import webview from '@ohos.web.webview';

// 位置信息接口
export interface LocationInfo {
  latitude: number;
  longitude: number;
  address?: string; // 地址名称
}

// 坐标信息接口（用于JSON解析）
interface LocationCoords {
  lat: number;
  lng: number;
}

@Entry
@Component
export struct MapSelectPage {
  @State currentLocation: LocationInfo | null = null;
  @State selectedLocation: LocationInfo | null = null;
  @State mapUrl: string = '';
  @State isLoading: boolean = true;
  @State showMapError: boolean = false;
  @State mode: 'address' | 'store' = 'address'; // 选择模式：地址或门店
  private webController: webview.WebviewController = new webview.WebviewController();
  private locationCallback: ((location: LocationInfo) => void) | null = null;

  aboutToAppear() {
    // 从路由参数获取模式
    const params = router.getParams() as Record<string, Object> | undefined;
    if (params && params['mode']) {
      this.mode = params['mode'] as 'address' | 'store';
    }
    if (params && params['callback']) {
      // 注意：实际实现中，回调函数无法直接传递，需要使用AppStorage或事件总线
      // 这里我们使用AppStorage来传递回调标识
    }
    
    // 获取初始位置
    const initLocation = params?.['initLocation'] as LocationInfo | undefined;
    if (initLocation) {
      this.currentLocation = initLocation;
      this.selectedLocation = initLocation;
    } else {
      this.getCurrentLocation();
    }
  }

  getCurrentLocation() {
    // 使用默认位置（宁国市）
    const defaultLocation: LocationInfo = {
      latitude: 30.6333,
      longitude: 118.9833,
      address: '宁国市'
    };
    this.currentLocation = defaultLocation;
    this.selectedLocation = defaultLocation;
    this.generateMapUrl();
  }

  generateMapUrl() {
    if (!this.currentLocation) {
      this.mapUrl = '';
      return;
    }

    const centerLat = this.selectedLocation?.latitude || this.currentLocation.latitude;
    const centerLng = this.selectedLocation?.longitude || this.currentLocation.longitude;

    // 构建HTML内容，支持点击地图选择位置
    const htmlContent = `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <title>选择位置</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    body, html { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; }
    #mapContainer { width: 100%; height: 100%; }
    .leaflet-container { cursor: crosshair; }
  </style>
</head>
<body>
  <div id="mapContainer"></div>
  <script>
    try {
      var selectedMarker = null;
      var selectedLat = ${centerLat};
      var selectedLng = ${centerLng};
      
      // 初始化地图
      var map = L.map('mapContainer').setView([${centerLat}, ${centerLng}], 15);
      
      // 添加OpenStreetMap图层
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '© OpenStreetMap contributors',
        maxZoom: 19
      }).addTo(map);
      
      // 添加初始标记
      selectedMarker = L.marker([${centerLat}, ${centerLng}], {
        draggable: true,
        icon: L.icon({
          iconUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-red.png',
          iconSize: [25, 41],
          iconAnchor: [12, 41],
          popupAnchor: [1, -34]
        })
      }).addTo(map);
      
      selectedMarker.bindPopup('已选择的位置<br/>拖拽标记移动位置').openPopup();
      
      // 点击地图选择位置
      map.on('click', function(e) {
        var lat = e.latlng.lat;
        var lng = e.latlng.lng;
        
        // 移除旧标记
        if (selectedMarker) {
          map.removeLayer(selectedMarker);
        }
        
        // 添加新标记
        selectedMarker = L.marker([lat, lng], {
          draggable: true,
          icon: L.icon({
            iconUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-red.png',
            iconSize: [25, 41],
            iconAnchor: [12, 41],
            popupAnchor: [1, -34]
          })
        }).addTo(map);
        
        selectedMarker.bindPopup('已选择的位置<br/>拖拽标记移动位置').openPopup();
        
        // 保存选择的位置
        selectedLat = lat;
        selectedLng = lng;
      });
      
      // 拖拽标记时更新位置
      selectedMarker.on('dragend', function(e) {
        var lat = e.target.getLatLng().lat;
        var lng = e.target.getLatLng().lng;
        selectedLat = lat;
        selectedLng = lng;
      });
      
      // 添加当前位置标记（如果存在）
      ${this.currentLocation && this.currentLocation.latitude !== centerLat ? `
      var currentMarker = L.marker([${this.currentLocation.latitude}, ${this.currentLocation.longitude}], {
        icon: L.icon({
          iconUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-blue.png',
          iconSize: [25, 41],
          iconAnchor: [12, 41],
          popupAnchor: [1, -34]
        })
      }).addTo(map);
      currentMarker.bindPopup('<b>当前位置</b>');
      ` : ''}
    } catch (error) {
      document.getElementById('mapContainer').innerHTML = '<div style="padding:20px;text-align:center;color:#666;">地图加载失败: ' + error.message + '</div>';
    }
  </script>
</body>
</html>`;

    this.mapUrl = 'data:text/html;charset=utf-8,' + encodeURIComponent(htmlContent);
    this.showMapError = false;
  }

  // 确认选择位置
  confirmSelection() {
    // 通过runJavaScript获取当前选择的坐标
    this.webController.runJavaScript("(function() { return JSON.stringify({lat: selectedLat, lng: selectedLng}); })();")
      .then((result: string | null) => {
        try {
          if (result) {
            const location = JSON.parse(result) as LocationCoords;
            const locationInfo: LocationInfo = {
              latitude: location.lat,
              longitude: location.lng,
              address: `${location.lat.toFixed(6)}, ${location.lng.toFixed(6)}`
            };
            
            // 使用AppStorage传递选择的位置
            AppStorage.setOrCreate('SelectedLocation', locationInfo);
            promptAction.showToast({ message: '位置已选择' });
            router.back();
          } else {
            // 如果获取失败，使用当前存储的位置
            if (this.selectedLocation) {
              AppStorage.setOrCreate('SelectedLocation', this.selectedLocation);
              promptAction.showToast({ message: '位置已选择' });
              router.back();
            } else {
              promptAction.showToast({ message: '请先在地图上选择位置' });
            }
          }
        } catch (e) {
          const errorMsg = e instanceof Error ? e.message : String(e);
          console.error('解析位置信息失败:', errorMsg);
          // 使用当前存储的位置作为后备
          if (this.selectedLocation) {
            AppStorage.setOrCreate('SelectedLocation', this.selectedLocation);
            promptAction.showToast({ message: '位置已选择' });
            router.back();
          } else {
            promptAction.showToast({ message: '请先在地图上选择位置' });
          }
        }
      })
      .catch((error: Error) => {
        console.error('获取位置失败:', error.message);
        // 使用当前存储的位置作为后备
        if (this.selectedLocation) {
          AppStorage.setOrCreate('SelectedLocation', this.selectedLocation);
          promptAction.showToast({ message: '位置已选择' });
          router.back();
        } else {
          promptAction.showToast({ message: '请先在地图上选择位置' });
        }
      });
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

        Text(this.mode === 'address' ? "选择收货地址" : "选择门店位置")
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 16 })
          .layoutWeight(1)

        Button("确认")
          .fontSize(14)
          .backgroundColor('#C41E3A')
          .fontColor(Color.White)
          .height(32)
          .padding({ left: 16, right: 16 })
          .borderRadius(16)
          .margin({ right: 16 })
          .onClick(() => this.confirmSelection())
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })

      // 提示信息
      Row() {
        Text(this.mode === 'address' ? '📍 点击地图选择收货地址，可拖拽标记调整位置' : '📍 点击地图选择门店位置，可拖拽标记调整位置')
          .fontSize(13)
          .fontColor('#666')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      }
      .width('100%')
      .backgroundColor('#FFF8F0')

      // 地图区域
      if (this.isLoading) {
        Column() {
          Text("加载地图中...")
            .fontSize(14)
            .fontColor('#999')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .onAppear(() => {
          // 延迟加载，确保地图初始化完成
          setTimeout(() => {
            this.isLoading = false;
          }, 500);
        })
      } else if (this.showMapError || this.mapUrl === '') {
        Column() {
          Text('地图加载失败')
            .fontSize(16)
            .fontColor('#999')
            .margin({ top: 20 })
          Text('请检查网络连接')
            .fontSize(14)
            .fontColor('#CCC')
            .margin({ top: 8 })
          Button('重试')
            .backgroundColor('#C41E3A')
            .fontColor(Color.White)
            .margin({ top: 20 })
            .onClick(() => {
              this.isLoading = true;
              this.showMapError = false;
              this.getCurrentLocation();
              setTimeout(() => {
                this.isLoading = false;
              }, 500);
            })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Web({ controller: this.webController, src: this.mapUrl })
          .layoutWeight(1)
          .width('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .fileAccess(true)
          .onPageEnd(() => {
            this.isLoading = false;
            this.showMapError = false;
          })
          .onErrorReceive((event) => {
            console.error('地图加载错误:', JSON.stringify(event));
            this.showMapError = true;
          })
      }

      // 显示选择的位置信息
      if (this.selectedLocation) {
        Column() {
          Row() {
            Text(`纬度: ${this.selectedLocation.latitude.toFixed(6)}`)
              .fontSize(12)
              .fontColor('#666')
            Text(`经度: ${this.selectedLocation.longitude.toFixed(6)}`)
              .fontSize(12)
              .fontColor('#666')
              .margin({ left: 16 })
          }
          if (this.selectedLocation.address) {
            Text(`地址: ${this.selectedLocation.address}`)
              .fontSize(12)
              .fontColor('#666')
              .margin({ top: 4 })
          }
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#F5F5F5')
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

