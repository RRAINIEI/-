import { LostItem, ItemType, ItemStatus } from '../model/DataModel';

@Component
export struct LostItemCard {
  @Prop item: LostItem;
  @StorageProp('currentMode') currentMode: number = 0;
  onAction?: (item: LostItem) => void;

  getTypeIcon(): string {
    if (this.item.category) {
      switch (this.item.category) {
        case '证件': return '📄';
        case '电子产品': return '📱';
        case '包包': return '👜';
        case '衣物': return '👔';
        case '雨具': return '☂️';
        case '学习用品': return '📚';
        case '生活用品': return '🏠';
        case '其他': return this.item.type === ItemType.LOST ? '📖' : '🔍';
        default: return this.item.type === ItemType.LOST ? '📖' : '🔍';
      }
    }
    return this.item.type === ItemType.LOST ? '📖' : '🔍';
  }

  getTypeColor(): string {
    if (this.item.category) {
      switch (this.item.category) {
        case '证件': return '#3498db';
        case '电子产品': return '#e74c3c';
        case '包包': return '#9b59b6';
        case '衣物': return '#f39c12';
        case '雨具': return '#1abc9c';
        case '学习用品': return '#2ecc71';
        case '生活用品': return '#d35400';
        case '其他': return this.item.type === ItemType.LOST ? '#FF6B6B' : '#4ECDC4';
        default: return this.item.type === ItemType.LOST ? '#FF6B6B' : '#4ECDC4';
      }
    }
    return this.item.type === ItemType.LOST ? '#FF6B6B' : '#4ECDC4';
  }

  getStatusColor(): string {
    switch (this.item.status) {
      case ItemStatus.LOST:
        return '#FF9800';
      case ItemStatus.FOUND:
        return '#4CAF50';
      case ItemStatus.CLAIMED:
        return '#9E9E9E';
      case ItemStatus.RETURNED:
        return '#2196F3';
      default:
        return '#999999';
    }
  }

  getStatusText(): string {
    switch (this.item.status) {
      case ItemStatus.LOST:
        return '寻找中';
      case ItemStatus.FOUND:
        return '待认领';
      case ItemStatus.CLAIMED:
        return '已认领';
      case ItemStatus.RETURNED:
        return '已归还';
      default:
        return '未知';
    }
  }

  getTimeAgo(date: Date): string {
    const now = new Date();
    const diff = now.getTime() - new Date(date).getTime();
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    if (days === 0) return '今天';
    if (days === 1) return '昨天';
    if (days < 7) return `${days}天前`;
    if (days < 30) return `${Math.floor(days / 7)}周前`;
    return `${Math.floor(days / 30)}月前`;
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text(this.getTypeIcon())
            .fontSize(28)
        }
        .width(56)
        .height(56)
        .backgroundColor(`${this.getTypeColor()}15`)
        .borderRadius(14)
        .justifyContent(FlexAlign.Center)

        Column() {
          Text(this.item.title)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentMode === 1 ? '#E5E5E5' : '#1D1D1F')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(this.item.description)
            .fontSize(15)
            .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 4 })

          Row() {
            Text('📍')
              .fontSize(13)
            Text(this.item.location)
              .fontSize(13)
              .fontColor(this.currentMode === 1 ? '#999999' : '#86868B')
              .margin({ left: 2 })
          }
          .margin({ top: 6 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })

        Column() {
          Text(this.getStatusText())
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.getStatusColor())
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .borderRadius(14)
            .backgroundColor(`${this.getStatusColor()}15`)

          Text(this.getTimeAgo(this.item.createdAt))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.currentMode === 1 ? '#999999' : '#AEAEB2')
            .margin({ top: 10 })
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .padding(16)
      .backgroundColor(this.currentMode === 1 ? '#1C1C1E' : '#FFFFFF')
      .borderRadius(16)

    }
    .width('100%')
    .margin({ bottom: 12 })
    .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.04)', offsetX: 0, offsetY: 2 })
  }
}