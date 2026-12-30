import { router, promptAction } from '@kit.ArkUI';
import { User } from '../model/ProductModel';
import { LocationInfo } from './MapSelectPage';

// 地址信息接口
interface AddressInfo {
  id: string;
  name: string; // 收货人姓名
  phone: string; // 收货人电话
  address: string; // 详细地址
  isDefault: boolean; // 是否为默认地址
  latitude?: number; // 纬度（可选）
  longitude?: number; // 经度（可选）
}

@Entry
@Component
struct AddressPage {
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0.0);
  @State addressList: AddressInfo[] = [];
  @State isEditing: boolean = false;
  @State editingAddress: AddressInfo | null = null;
  
  // 编辑表单状态
  @State editName: string = '';
  @State editPhone: string = '';
  @State editAddress: string = '';
  @State editIsDefault: boolean = false;

  aboutToAppear() {
    this.loadAddresses();
    // 检查是否有从地图选择页面返回的位置信息
    const selectedLocation = AppStorage.get('SelectedLocation') as LocationInfo | undefined;
    if (selectedLocation) {
      // 如果有选择的位置，填入地址字段
      if (this.isEditing && selectedLocation.address) {
        this.editAddress = selectedLocation.address;
      } else if (selectedLocation.latitude && selectedLocation.longitude) {
        // 如果没有地址文本，使用坐标作为地址
        this.editAddress = `${selectedLocation.latitude.toFixed(6)}, ${selectedLocation.longitude.toFixed(6)}`;
      }
      // 清除选择的位置信息
      AppStorage.delete('SelectedLocation');
    }
  }

  // 加载地址列表（从本地存储或服务器）
  loadAddresses() {
    // 这里可以从AppStorage或服务器加载地址
    // 暂时使用模拟数据
    const savedAddresses = AppStorage.get('UserAddresses') as string | undefined;
    if (savedAddresses) {
      try {
        this.addressList = JSON.parse(savedAddresses) as AddressInfo[];
      } catch (e) {
        console.error('[AddressPage] 解析地址数据失败:', e);
        this.addressList = [];
      }
    } else {
      // 默认示例地址
      this.addressList = [
        {
          id: '1',
          name: this.currentUser.name || '张三',
          phone: this.currentUser.phone || '18888888888',
          address: '幸福小区 1栋 101',
          isDefault: true
        }
      ];
    }
  }

  // 保存地址列表
  saveAddresses() {
    AppStorage.setOrCreate('UserAddresses', JSON.stringify(this.addressList));
  }

  // 添加新地址
  addNewAddress() {
    this.editingAddress = null;
    this.editName = this.currentUser.name || '';
    this.editPhone = this.currentUser.phone || '';
    this.editAddress = '';
    this.editIsDefault = this.addressList.length === 0; // 如果列表为空，第一个设为默认
    this.isEditing = true;
  }

  // 编辑地址
  startEditAddress(address: AddressInfo) {
    this.editingAddress = address;
    this.editName = address.name;
    this.editPhone = address.phone;
    this.editAddress = address.address;
    this.editIsDefault = address.isDefault;
    this.isEditing = true;
  }

  // 删除地址
  deleteAddress(addressId: string) {
    // 直接删除，简化实现
    this.addressList = this.addressList.filter(addr => addr.id !== addressId);
    // 如果删除的是默认地址，且还有其他地址，将第一个设为默认
    if (this.addressList.length > 0 && !this.addressList.some(addr => addr.isDefault)) {
      this.addressList[0].isDefault = true;
    }
    this.saveAddresses();
    promptAction.showToast({ message: '地址已删除' });
  }

  // 设置默认地址
  setDefaultAddress(addressId: string) {
    this.addressList = this.addressList.map((addr: AddressInfo): AddressInfo => {
      return {
        id: addr.id,
        name: addr.name,
        phone: addr.phone,
        address: addr.address,
        isDefault: addr.id === addressId
      };
    });
    this.saveAddresses();
    promptAction.showToast({ message: '已设置为默认地址' });
  }

  // 保存编辑的地址
  saveEditAddress() {
    // 验证输入
    if (!this.editName || this.editName.trim() === '') {
      promptAction.showToast({ message: '请输入收货人姓名' });
      return;
    }
    if (!this.editPhone || this.editPhone.trim() === '') {
      promptAction.showToast({ message: '请输入收货人电话' });
      return;
    }
    if (!this.editAddress || this.editAddress.trim() === '') {
      promptAction.showToast({ message: '请输入详细地址' });
      return;
    }

    // 如果设置为默认地址，需要将其他地址的默认状态取消
    if (this.editIsDefault) {
      this.addressList = this.addressList.map((addr: AddressInfo): AddressInfo => {
        return {
          id: addr.id,
          name: addr.name,
          phone: addr.phone,
          address: addr.address,
          isDefault: false
        };
      });
    }

    if (this.editingAddress) {
      // 编辑现有地址
      this.addressList = this.addressList.map((addr: AddressInfo): AddressInfo => {
        if (addr.id === this.editingAddress!.id) {
          return {
            id: addr.id,
            name: this.editName.trim(),
            phone: this.editPhone.trim(),
            address: this.editAddress.trim(),
            isDefault: this.editIsDefault
          };
        }
        return {
          id: addr.id,
          name: addr.name,
          phone: addr.phone,
          address: addr.address,
          isDefault: addr.isDefault
        };
      });
      promptAction.showToast({ message: '地址已更新' });
    } else {
      // 添加新地址
      const newAddress: AddressInfo = {
        id: Date.now().toString(),
        name: this.editName.trim(),
        phone: this.editPhone.trim(),
        address: this.editAddress.trim(),
        isDefault: this.editIsDefault
      };
      const newList: AddressInfo[] = [];
      for (let i = 0; i < this.addressList.length; i++) {
        newList.push(this.addressList[i]);
      }
      newList.push(newAddress);
      this.addressList = newList;
      promptAction.showToast({ message: '地址已添加' });
    }

    this.saveAddresses();
    this.isEditing = false;
    this.editingAddress = null;
  }

  // 取消编辑
  cancelEdit() {
    this.isEditing = false;
    this.editingAddress = null;
    this.editName = '';
    this.editPhone = '';
    this.editAddress = '';
    this.editIsDefault = false;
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

        Text('收货地址')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 15 })
          .layoutWeight(1)

        if (!this.isEditing) {
          Text('添加')
            .fontSize(16)
            .fontColor('#C19D65')
            .margin({ right: 16 })
            .onClick(() => this.addNewAddress())
        }
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })
      .padding({ left: 15, right: 15 })
      .alignItems(VerticalAlign.Center)

      if (this.isEditing) {
        // 编辑表单
        this.EditAddressForm()
      } else {
        // 地址列表
        if (this.addressList.length === 0) {
          // 空状态
          Column() {
            Text('📭')
              .fontSize(60)
              .margin({ bottom: 20 })
            Text('暂无收货地址')
              .fontSize(16)
              .fontColor('#999')
            Text('点击右上角"添加"按钮添加地址')
              .fontSize(12)
              .fontColor('#CCC')
              .margin({ top: 10 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List() {
            ForEach(this.addressList, (address: AddressInfo) => {
              ListItem() {
                this.AddressCard(address)
              }
            }, (address: AddressInfo) => address.id)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 15, right: 15, top: 15 })
        }
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }

  @Builder
  EditAddressForm() {
    Scroll() {
      Column({ space: 15 }) {
        // 收货人姓名
        Column() {
          Text('收货人姓名')
            .fontSize(14)
            .fontColor('#666')
            .width('100%')
            .margin({ bottom: 8 })
          TextInput({ placeholder: '请输入收货人姓名', text: this.editName })
            .width('100%')
            .height(44)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .onChange((val) => this.editName = val)
        }
        .width('100%')
        .padding({ left: 15, right: 15, top: 15 })

        // 收货人电话
        Column() {
          Text('收货人电话')
            .fontSize(14)
            .fontColor('#666')
            .width('100%')
            .margin({ bottom: 8 })
          TextInput({ placeholder: '请输入收货人电话', text: this.editPhone })
            .width('100%')
            .height(44)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .type(InputType.PhoneNumber)
            .onChange((val) => this.editPhone = val)
        }
        .width('100%')
        .padding({ left: 15, right: 15 })

        // 详细地址
        Column() {
          Row() {
            Text('详细地址')
              .fontSize(14)
              .fontColor('#666')
              .layoutWeight(1)
            Button() {
              Row() {
                Text('🗺️')
                  .fontSize(14)
                  .margin({ right: 4 })
                Text('地图选择')
                  .fontSize(12)
              }
            }
              .fontColor(Color.White)
              .backgroundColor('#C41E3A')
              .height(32)
              .padding({ left: 14, right: 14 })
              .borderRadius(16)
              .onClick(() => {
                const initLoc: LocationInfo | null = this.editAddress ? null : {
                  latitude: 30.6333,
                  longitude: 118.9833,
                  address: this.editAddress
                };
                router.pushUrl({
                  url: 'pages/MapSelectPage',
                  params: {
                    mode: 'address',
                    initLocation: initLoc
                  }
                }).catch((err: Error) => {
                  console.error('跳转到地图选择页面失败:', JSON.stringify(err));
                });
              })
          }
          .width('100%')
          .margin({ bottom: 8 })
          TextInput({ placeholder: '请输入详细地址（如：XX小区X栋X号）或点击"地图选择"', text: this.editAddress })
            .width('100%')
            .height(80)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .onChange((val) => this.editAddress = val)
        }
        .width('100%')
        .padding({ left: 15, right: 15 })

        // 设为默认地址
        Row() {
          Text('设为默认地址')
            .fontSize(14)
            .fontColor('#333')
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.editIsDefault })
            .selectedColor('#C19D65')
            .onChange((isOn: boolean) => this.editIsDefault = isOn)
        }
        .width('100%')
        .padding({ left: 15, right: 15, top: 10 })

        // 保存和取消按钮
        Row({ space: 15 }) {
          Button('取消')
            .layoutWeight(1)
            .height(44)
            .fontSize(16)
            .backgroundColor('#F5F5F5')
            .fontColor('#666')
            .onClick(() => this.cancelEdit())

          Button('保存')
            .layoutWeight(1)
            .height(44)
            .fontSize(16)
            .backgroundColor('#C19D65')
            .fontColor(Color.White)
            .onClick(() => this.saveEditAddress())
        }
        .width('100%')
        .padding({ left: 15, right: 15, top: 30, bottom: 30 })
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  AddressCard(address: AddressInfo) {
    Column() {
      Row() {
        Column({ space: 8 }) {
          Row() {
            Text(address.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
            if (address.isDefault) {
              Text('默认')
                .fontSize(10)
                .fontColor('#C19D65')
                .border({ width: 1, color: '#C19D65' })
                .borderRadius(2)
                .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                .margin({ left: 8 })
            }
          }

          Text(address.phone)
            .fontSize(14)
            .fontColor('#666')

          Text(address.address)
            .fontSize(14)
            .fontColor('#666')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column({ space: 10 }) {
          if (!address.isDefault) {
            Text('设为默认')
              .fontSize(12)
              .fontColor('#C19D65')
              .onClick(() => this.setDefaultAddress(address.id))
          }

          Row({ space: 15 }) {
            Text('编辑')
              .fontSize(12)
              .fontColor('#666')
              .onClick(() => this.startEditAddress(address))

            Text('删除')
              .fontSize(12)
              .fontColor('#E53E3E')
              .onClick(() => this.deleteAddress(address.id))
          }
        }
        .alignItems(HorizontalAlign.End)
      }

      Divider()
        .color('#F0F0F0')
        .margin({ top: 15 })
    }
    .width('100%')
    .padding(15)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ bottom: 15 })
    .shadow({ radius: 5, color: 'rgba(0,0,0,0.05)' })
  }
}

