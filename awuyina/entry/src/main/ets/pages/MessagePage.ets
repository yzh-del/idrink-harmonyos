import { router, promptAction } from '@kit.ArkUI';
import { User } from '../model/ProductModel';

// 消息接口定义
interface Message {
  id: string;
  title: string;
  content: string;
  time: string;
  type: 'order' | 'promotion' | 'system'; // 订单消息、促销消息、系统消息
  read: boolean;
}

@Entry
@Component
struct MessagePage {
  @State messageList: Message[] = [];
  @StorageLink('GlobalUser') currentUser: User = new User('', '', '游客', '普通会员', 0, 0);

  aboutToAppear() {
    this.loadMessages();
  }

  loadMessages() {
    // 模拟消息数据，实际应该从后端获取
    this.messageList = [
      {
        id: '1',
        title: '订单配送通知',
        content: '您的订单 #1234567890 已开始配送，预计30分钟送达',
        time: '2024-12-23 14:30',
        type: 'order',
        read: false
      },
      {
        id: '2',
        title: '会员日双倍积分',
        content: '每周三会员日，消费可享双倍积分，快来参与吧！',
        time: '2024-12-23 10:00',
        type: 'promotion',
        read: false
      },
      {
        id: '3',
        title: '新品尝鲜',
        content: '云南·米布豆乳酪新品上市，第二杯半价优惠！',
        time: '2024-12-22 09:00',
        type: 'promotion',
        read: true
      },
      {
        id: '4',
        title: '系统通知',
        content: '系统维护已完成，所有功能已恢复正常使用',
        time: '2024-12-21 18:00',
        type: 'system',
        read: true
      }
    ];
  }

  getMessageIcon(type: string): string {
    switch (type) {
      case 'order':
        return '📦';
      case 'promotion':
        return '🎁';
      case 'system':
        return '📢';
      default:
        return '📨';
    }
  }

  getMessageIconColor(type: string): string {
    switch (type) {
      case 'order':
        return '#4A90E2';
      case 'promotion':
        return '#FF6B6B';
      case 'system':
        return '#52C41A';
      default:
        return '#999';
    }
  }

  markAsRead(messageId: string) {
    this.messageList = this.messageList.map((msg: Message): Message => {
      if (msg.id === messageId) {
        return {
          id: msg.id,
          title: msg.title,
          content: msg.content,
          time: msg.time,
          type: msg.type,
          read: true
        } as Message;
      } else {
        return msg;
      }
    });
  }

  // 一键已读所有消息
  markAllAsRead() {
    const unreadCount = this.messageList.filter(m => !m.read).length;
    if (unreadCount === 0) {
      promptAction.showToast({ message: '所有消息已读' });
      return;
    }

    this.messageList = this.messageList.map((msg: Message): Message => {
      return {
        id: msg.id,
        title: msg.title,
        content: msg.content,
        time: msg.time,
        type: msg.type,
        read: true
      } as Message;
    });
    
    promptAction.showToast({ message: `已标记 ${unreadCount} 条消息为已读` });
  }

  // 获取未读消息数量
  getUnreadCount(): number {
    return this.messageList.filter(m => !m.read).length;
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#333')
          .fontWeight(FontWeight.Bold)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())
        
        Text('消息中心')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 15 })
        
        Blank()
        
        // 未读数量显示
        if (this.getUnreadCount() > 0) {
          Text(`未读 ${this.getUnreadCount()}`)
            .fontSize(12)
            .fontColor('#FF6B6B')
            .margin({ right: 15 })
        }
        
        // 全部已读按钮（仅当有未读消息时显示）
        if (this.getUnreadCount() > 0) {
          Text('全部已读')
            .fontSize(14)
            .fontColor('#C19D65')
            .fontWeight(FontWeight.Medium)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(4)
            .backgroundColor('#FFF4E6')
            .onClick(() => {
              this.markAllAsRead();
            })
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 15, right: 15 })
      .backgroundColor(Color.White)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })

      if (this.messageList.length === 0) {
        Column() {
          Text('📭')
            .fontSize(60)
            .margin({ bottom: 20 })
          Text('暂无消息')
            .fontSize(16)
            .fontColor('#999')
          Text('您还没有收到任何消息')
            .fontSize(12)
            .fontColor('#CCC')
            .margin({ top: 8 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List() {
          ForEach(this.messageList, (message: Message) => {
            ListItem() {
              Row() {
                // 消息图标
                Stack({ alignContent: Alignment.Center }) {
                  Circle({ width: 48, height: 48 })
                    .fill(this.getMessageIconColor(message.type))
                    .opacity(0.15)
                  
                  Text(this.getMessageIcon(message.type))
                    .fontSize(24)
                }
                .width(48)
                .height(48)
                .margin({ right: 15 })

                // 消息内容
                Column() {
                  Row() {
                    Text(message.title)
                      .fontSize(16)
                      .fontWeight(message.read ? FontWeight.Normal : FontWeight.Bold)
                      .fontColor('#333')
                      .layoutWeight(1)
                    
                    if (!message.read) {
                      Circle({ width: 8, height: 8 })
                        .fill('#FF6B6B')
                        .margin({ left: 8 })
                    }
                    
                    Text(message.time)
                      .fontSize(12)
                      .fontColor('#999')
                      .margin({ left: 8 })
                  }
                  .width('100%')

                  Text(message.content)
                    .fontSize(14)
                    .fontColor('#666')
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ top: 6 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(15)
              .backgroundColor(Color.White)
              .onClick(() => {
                this.markAsRead(message.id);
                promptAction.showToast({ message: message.title });
              })
            }
          }, (message: Message) => message.id)
        }
        .width('100%')
        .layoutWeight(1)
        .divider({ strokeWidth: 1, color: '#F0F0F0', startMargin: 15, endMargin: 15 })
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

