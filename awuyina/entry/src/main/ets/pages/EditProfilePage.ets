import { router, promptAction } from '@kit.ArkUI';
import { User } from '../model/ProductModel';
import { HttpUtil } from '../utils/HttpUtil';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';

// 更新用户信息的接口
interface UpdateUserData {
  phone: string;
  name: string;
  birthday: string | null;
  gender: string;
  avatar?: string; // 头像URI
}

@Entry
@Component
struct EditProfilePage {
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0.0);
  
  @State editName: string = '';
  @State editBirthday: string = '';
  @State editGender: string = '保密';
  @State isSaving: boolean = false;
  @State showDatePicker: boolean = false;
  @State avatarUri: string = ''; // 头像URI
  
  // 日期选择器的值
  @State selectedYear: number = 2000;
  @State selectedMonth: number = 1;
  @State selectedDay: number = 1;

  aboutToAppear() {
    // 初始化编辑数据
    if (this.currentUser) {
      this.editName = this.currentUser.name || '';
      this.editBirthday = this.currentUser.birthday || '';
      this.editGender = this.currentUser.gender || '保密';
      this.avatarUri = this.currentUser.avatar || '';
      
      // 如果有生日，解析年月日
      if (this.editBirthday) {
        const dateParts = this.editBirthday.split('-');
        if (dateParts.length === 3) {
          this.selectedYear = parseInt(dateParts[0]);
          this.selectedMonth = parseInt(dateParts[1]);
          this.selectedDay = parseInt(dateParts[2]);
        }
      } else {
        // 默认设置为2000年1月1日
        const now = new Date();
        this.selectedYear = now.getFullYear() - 20; // 默认20岁
        this.selectedMonth = 1;
        this.selectedDay = 1;
      }
    }
  }

  // 从相册选择头像
  async selectAvatarFromGallery() {
    try {
      const photoSelectOptions: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      };
      
      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoViewPicker.select(photoSelectOptions);
      
      if (result && result.photoUris && result.photoUris.length > 0) {
        const selectedImageUri = result.photoUris[0];
        console.info('[EditProfilePage] 选择的图片URI:', selectedImageUri);
        this.avatarUri = selectedImageUri;
        promptAction.showToast({ message: '头像已更新' });
      }
    } catch (error) {
      console.error('[EditProfilePage] 打开相册选择器失败:', JSON.stringify(error));
      promptAction.showToast({ message: '选择图片失败，请重试' });
    }
  }

  // 格式化日期为 YYYY-MM-DD
  formatDate(year: number, month: number, day: number): string {
    const monthStr = String(month).padStart(2, '0');
    const dayStr = String(day).padStart(2, '0');
    return `${year}-${monthStr}-${dayStr}`;
  }

  // 确认日期选择
  confirmDateSelection() {
    this.editBirthday = this.formatDate(this.selectedYear, this.selectedMonth, this.selectedDay);
    this.showDatePicker = false;
  }

  // 保存用户信息
  async saveProfile() {
    if (!this.currentUser || !this.currentUser.phone) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }

    // 验证昵称
    if (!this.editName || this.editName.trim() === '') {
      promptAction.showToast({ message: '请输入昵称' });
      return;
    }

    if (this.editName.length > 20) {
      promptAction.showToast({ message: '昵称不能超过20个字符' });
      return;
    }

    this.isSaving = true;

    try {
      // 调用后端API更新用户信息
      const updateData: UpdateUserData = {
        phone: this.currentUser.phone,
        name: this.editName.trim(),
        birthday: this.editBirthday || null,
        gender: this.editGender,
        avatar: this.avatarUri || undefined // 包含头像URI
      };

      const res = await HttpUtil.put('/user', updateData);

      if (res && (res as Record<string, Object>).success) {
        // 更新成功，刷新用户信息
        const resData = res as Record<string, Object>;
        const userData = resData.data as Record<string, Object>;
        
        // 更新全局用户信息
        const updatedUser = new User(
          userData.id ? `${userData.id}` : this.currentUser.id,
          userData.phone ? `${userData.phone}` : this.currentUser.phone,
          userData.name ? `${userData.name}` : this.editName,
          userData.level ? `${userData.level}` : this.currentUser.level,
          typeof userData.points === 'number' ? userData.points : this.currentUser.points,
          typeof userData.balance === 'number' ? userData.balance : this.currentUser.balance,
          userData.birthday ? `${userData.birthday}` : this.editBirthday,
          userData.gender ? `${userData.gender}` : this.editGender,
          userData.avatar ? `${userData.avatar}` : (this.avatarUri || this.currentUser.avatar) // 优先使用本地选择的头像
        );

        AppStorage.setOrCreate('GlobalUser', updatedUser);
        promptAction.showToast({ message: '保存成功' });
        
        // 延迟返回，让用户看到成功提示
        setTimeout(() => {
          router.back();
        }, 500);
      } else {
        const errorMsg = res && (res as Record<string, Object>).error 
          ? String((res as Record<string, Object>).error) 
          : '保存失败，请重试';
        promptAction.showToast({ message: errorMsg });
      }
    } catch (e) {
      console.error('保存用户信息失败:', JSON.stringify(e));
      promptAction.showToast({ message: '网络异常，请检查网络连接' });
    } finally {
      this.isSaving = false;
    }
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

        Text("编辑个人信息")
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 16 })
          .layoutWeight(1)

        Text("保存")
          .fontSize(16)
          .fontColor('#C19D65')
          .margin({ right: 16 })
          .onClick(() => {
            this.saveProfile();
          })
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })

      // 内容区域
      Stack() {
        Scroll() {
          Column() {
          // 头像区域 - 支持从相册选择
          Column() {
            if (this.avatarUri && this.avatarUri !== '') {
              Image(this.avatarUri)
                .width(80)
                .height(80)
                .borderRadius(40)
                .objectFit(ImageFit.Cover)
                .backgroundColor('#F5F5F5')
                .alt($r('app.media.touxiang'))
                .onError(() => {
                  console.error('[EditProfilePage] 头像图片加载失败');
                  this.avatarUri = '';
                })
            } else {
              Image($r('app.media.touxiang'))
                .width(80)
                .height(80)
                .borderRadius(40)
                .backgroundColor('#F5F5F5')
            }
            
            Text("点击更换头像")
              .fontSize(12)
              .fontColor('#999')
              .margin({ top: 8 })
          }
          .width('100%')
          .padding({ top: 30, bottom: 30 })
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.selectAvatarFromGallery();
          })

          // 昵称
          Column() {
            Text("昵称")
              .fontSize(14)
              .fontColor('#666')
              .width('100%')
              .margin({ bottom: 8 })
            
            TextInput({ placeholder: '请输入昵称', text: this.editName })
              .width('100%')
              .height(44)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .onChange((value: string) => {
                this.editName = value;
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .margin({ top: 10 })

          // 手机号（只显示，不可编辑）
          Column() {
            Text("手机号")
              .fontSize(14)
              .fontColor('#666')
              .width('100%')
              .margin({ bottom: 8 })
            
            Text(this.currentUser.phone || '未绑定')
              .fontSize(16)
              .fontColor('#333')
              .width('100%')
              .height(44)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .textAlign(TextAlign.Start)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .margin({ top: 10 })

          // 生日
          Column() {
            Text("生日")
              .fontSize(14)
              .fontColor('#666')
              .width('100%')
              .margin({ bottom: 8 })
            
            Row() {
              Text(this.editBirthday || '请选择生日')
                .fontSize(16)
                .fontColor(this.editBirthday ? '#333' : '#999')
                .layoutWeight(1)
              
              Text('📅')
                .fontSize(18)
                .opacity(0.6)
            }
            .width('100%')
            .height(44)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.showDatePicker = true;
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .margin({ top: 10 })

          // 性别
          Column() {
            Text("性别")
              .fontSize(14)
              .fontColor('#666')
              .width('100%')
              .margin({ bottom: 8 })
            
            Row() {
              this.GenderOption('男', '男')
              this.GenderOption('女', '女')
              this.GenderOption('保密', '保密')
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .margin({ top: 10 })

          // 会员等级（只显示）
          Column() {
            Text("会员等级")
              .fontSize(14)
              .fontColor('#666')
              .width('100%')
              .margin({ bottom: 8 })
            
            Text(this.currentUser.level || '普通会员')
              .fontSize(16)
              .fontColor('#C19D65')
              .width('100%')
              .height(44)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .textAlign(TextAlign.Start)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .margin({ top: 10 })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')

        // 日期选择器弹窗（覆盖层）
        if (this.showDatePicker) {
          this.DatePickerDialog()
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }

  // 计算某年某月的天数
  getDaysInMonth(year: number, month: number): number {
    return new Date(year, month, 0).getDate();
  }

  // 生成年份列表
  getYearsList(): number[] {
    const currentYear = new Date().getFullYear();
    const years: number[] = [];
    for (let i = currentYear; i >= 1900; i--) {
      years.push(i);
    }
    return years;
  }

  // 生成月份列表
  getMonthsList(): number[] {
    const months: number[] = [];
    for (let i = 1; i <= 12; i++) {
      months.push(i);
    }
    return months;
  }

  // 生成日期列表
  getDaysList(): number[] {
    const maxDay = this.getDaysInMonth(this.selectedYear, this.selectedMonth);
    const days: number[] = [];
    for (let i = 1; i <= maxDay; i++) {
      days.push(i);
    }
    // 如果当前选择的日期大于该月的最大天数，调整为最大天数
    if (this.selectedDay > maxDay) {
      this.selectedDay = maxDay;
    }
    return days;
  }

  @Builder
  DatePickerDialog() {
    Stack() {
      // 半透明背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.5)')
        .onClick(() => {
          this.showDatePicker = false;
        })

      // 日期选择器弹窗
      Column() {
        Row() {
          Text("选择生日")
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .layoutWeight(1)
          
          Text("取消")
            .fontSize(16)
            .fontColor('#666')
            .margin({ right: 16 })
            .onClick(() => {
              this.showDatePicker = false;
            })
          
          Text("确定")
            .fontSize(16)
            .fontColor('#C19D65')
            .onClick(() => {
              this.confirmDateSelection();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius({ topLeft: 16, topRight: 16 })

        Row() {
        // 年份选择
        Column() {
          Text("年")
            .fontSize(14)
            .fontColor('#666')
            .margin({ bottom: 8 })
          
          List() {
            ForEach(this.getYearsList(), (year: number) => {
              ListItem() {
                Text(`${year}`)
                  .fontSize(16)
                  .fontColor(this.selectedYear === year ? '#C19D65' : '#333')
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(8)
                  .backgroundColor(this.selectedYear === year ? '#FFF4E6' : Color.Transparent)
              }
              .onClick(() => {
                this.selectedYear = year;
                // 更新日期范围
                const maxDay = this.getDaysInMonth(this.selectedYear, this.selectedMonth);
                if (this.selectedDay > maxDay) {
                  this.selectedDay = maxDay;
                }
              })
            }, (year: number) => year.toString())
          }
          .width('100%')
          .layoutWeight(1)
        }
        .layoutWeight(1)

        // 月份选择
        Column() {
          Text("月")
            .fontSize(14)
            .fontColor('#666')
            .margin({ bottom: 8 })
          
          List() {
            ForEach(this.getMonthsList(), (month: number) => {
              ListItem() {
                Text(`${month}`)
                  .fontSize(16)
                  .fontColor(this.selectedMonth === month ? '#C19D65' : '#333')
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(8)
                  .backgroundColor(this.selectedMonth === month ? '#FFF4E6' : Color.Transparent)
              }
              .onClick(() => {
                this.selectedMonth = month;
                // 更新日期范围
                const maxDay = this.getDaysInMonth(this.selectedYear, this.selectedMonth);
                if (this.selectedDay > maxDay) {
                  this.selectedDay = maxDay;
                }
              })
            }, (month: number) => month.toString())
          }
          .width('100%')
          .layoutWeight(1)
        }
        .layoutWeight(1)

        // 日期选择
        Column() {
          Text("日")
            .fontSize(14)
            .fontColor('#666')
            .margin({ bottom: 8 })
          
          List() {
            ForEach(this.getDaysList(), (day: number) => {
              ListItem() {
                Text(`${day}`)
                  .fontSize(16)
                  .fontColor(this.selectedDay === day ? '#C19D65' : '#333')
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding(8)
                  .backgroundColor(this.selectedDay === day ? '#FFF4E6' : Color.Transparent)
              }
              .onClick(() => {
                this.selectedDay = day;
              })
            }, (day: number) => day.toString())
          }
          .width('100%')
          .layoutWeight(1)
        }
        .layoutWeight(1)
        }
        .width('100%')
        .height(300)
        .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      .backgroundColor(Color.White)
      .shadow({ radius: 20, color: 'rgba(0,0,0,0.3)' })
      .alignSelf(ItemAlign.Center)
      .margin({ top: '30%' })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  GenderOption(label: string, value: string) {
    Button(label)
      .width('30%')
      .height(40)
      .fontSize(14)
      .backgroundColor(this.editGender === value ? '#C19D65' : '#F5F5F5')
      .fontColor(this.editGender === value ? Color.White : '#333')
      .borderRadius(8)
      .onClick(() => {
        this.editGender = value;
      })
  }
}

