import { MoodData } from '../model/MoodData';

/**
 * 每日汇总数据接口
 */
interface DaySummary {
  dateKey: string; // 日期键，格式 "YYYY-MM-DD"
  displayDate: string; // 显示用日期，格式 "MM月DD日"
  recordCount: number; // 总记录次数
  dominantMood: number; // 占比最大的心情（1-4）
  records: MoodData[]; // 该日所有记录
}

/**
 * 历史记录列表组件
 * 按日期分组展示心情记录，显示每日汇总和占比最大的心情
 */
@Component
export struct HistoryListComponent {
  // 心情记录列表（从父组件传入）
  @Link moodList: MoodData[];

  // 删除回调函数
  onDelete?: (id: number) => void;

  // 当前展开的日期（用于显示详细记录）
  @State expandedDate: string = '';

  build() {
    Column() {
      // 标题
      Text('心情历史')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })

      // 列表为空时的提示
      if (this.moodList.length === 0) {
        Column({ space: 20 }) {
          Text('📝')
            .fontSize(64)
          Text('还没有记录哦')
            .fontSize(16)
            .fontColor('#999999')
          Text('快去"记录"页面添加你的第一条心情吧！')
            .fontSize(14)
            .fontColor('#CCCCCC')
        }
        .width('100%')
        .height('70%')
        .justifyContent(FlexAlign.Center)
      } else {
        // 按日期分组的列表
        List({ space: 10 }) {
          ForEach(this.getDaySummaries(), (daySummary: DaySummary) => {
            // 日期汇总卡片（不可侧滑）
            ListItem() {
              this.daySummaryCard(daySummary)
            }

            // 展开后显示详细记录
            if (this.expandedDate === daySummary.dateKey) {
              ForEach(daySummary.records, (mood: MoodData) => {
                ListItem() {
                  this.moodCard(mood)
                }
                .swipeAction({ end: this.deleteBuilder(mood.id) })
              })
            }
          })
        }
        .width('100%')
        .height('85%')
        .padding({ left: 10, right: 10 })
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }

  /**
   * 日期汇总卡片构建器
   * @param daySummary 每日汇总数据
   */
  @Builder
  daySummaryCard(daySummary: DaySummary) {
    Row() {
      // 左侧：占比最大的心情
      Column({ space: 5 }) {
        Text(this.getMoodEmoji(daySummary.dominantMood))
          .fontSize(48)
        Text(this.getMoodLabel(daySummary.dominantMood))
          .fontSize(14)
          .fontColor('#666666')
          .fontWeight(FontWeight.Medium)
      }
      .width(90)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.getMoodColor(daySummary.dominantMood) + '20')
      .borderRadius({
        topLeft: 12,
        bottomLeft: 12
      })

      // 右侧：日期和记录次数
      Column({ space: 8 }) {
        Text(daySummary.displayDate)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')

        Row({ space: 5 }) {
          Text('📊')
            .fontSize(14)
          Text(`共${daySummary.recordCount}条记录`)
            .fontSize(14)
            .fontColor('#666666')
        }

        Text(this.expandedDate === daySummary.dateKey ? '点击收起 ▲' : '点击查看详情 ▼')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ top: 5 })
      }
      .layoutWeight(1)
      .padding({ left: 20, right: 20 })
      .alignItems(HorizontalAlign.Start)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height(110)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 8,
      color: '#00000015',
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      // 切换展开/收起状态
      if (this.expandedDate === daySummary.dateKey) {
        this.expandedDate = '';
      } else {
        this.expandedDate = daySummary.dateKey;
      }
    })
  }

  /**
   * 心情卡片构建器（详细记录）
   * @param mood 心情数据对象
   */
  @Builder
  moodCard(mood: MoodData) {
    Row() {
      // 左侧心情颜色条和表情
      Column({ space: 5 }) {
        Text(this.getMoodEmoji(mood.moodScore))
          .fontSize(28)
        Text(this.getMoodLabel(mood.moodScore))
          .fontSize(11)
          .fontColor('#666666')
      }
      .width(60)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.getMoodColor(mood.moodScore) + '25')
      .borderRadius(8)

      // 右侧内容区
      Column({ space: 8 }) {
        // 活动和时间
        Row() {
          Text(`📌 ${mood.activity}`)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')

          Blank()

          Text(this.formatTime(mood.timestamp))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')

        // 备注
        if (mood.note) {
          Text(mood.note)
            .fontSize(14)
            .fontColor('#666666')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }

        // 照片预览
        if (mood.photoPath) {
          Image(mood.photoPath)
            .width(60)
            .height(60)
            .borderRadius(6)
            .objectFit(ImageFit.Cover)
        }
      }
      .layoutWeight(1)
      .padding({ left: 12, right: 12 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height(95)
    .backgroundColor('#F8F9FA')
    .borderRadius(10)
    .border({
      width: 1,
      color: '#E0E0E0'
    })
    .margin({ left: 10 })
  }

  /**
   * 侧滑删除按钮构建器
   * @param id 记录 ID
   */
  @Builder
  deleteBuilder(id: number) {
    Button('删除')
      .width(80)
      .height('100%')
      .fontSize(16)
      .fontColor(Color.White)
      .backgroundColor('#FF4444')
      .borderRadius(12)
      .onClick(() => {
        // 弹出确认对话框
        this.getUIContext().showAlertDialog({
          title: '确认删除',
          message: '确定要删除这条记录吗？',
          buttons: [
            {
              value: '取消',
              fontColor: '#666666',
              action: () => {}
            },
            {
              value: '删除',
              fontColor: '#FF4444',
              action: () => {
                if (this.onDelete) {
                  this.onDelete(id);
                }
              }
            }
          ]
        });
      })
  }

  /**
   * 根据心情分数获取表情
   * @param score 心情分数
   * @returns 表情符号
   */
  private getMoodEmoji(score: number): string {
    switch (score) {
      case 1:
        return '😔';
      case 2:
        return '😐';
      case 3:
        return '😄';
      case 4:
        return '😡';
      case 5:
        return '😰';
      case 6:
        return '😫';
      default:
        return '😐';
    }
  }

  /**
   * 根据心情分数获取标签
   * @param score 心情分数
   * @returns 标签文字
   */
  private getMoodLabel(score: number): string {
    switch (score) {
      case 1:
        return '低落';
      case 2:
        return '平淡';
      case 3:
        return '开心';
      case 4:
        return '愤怒';
      case 5:
        return '焦虑';
      case 6:
        return '累';
      default:
        return '平淡';
    }
  }

  /**
   * 根据心情分数获取颜色
   * @param score 心情分数
   * @returns 十六进制颜色值
   */
  private getMoodColor(score: number): string {
    switch (score) {
      case 1:
        return '#5DADE2'; // 蓝色
      case 2:
        return '#95A5A6'; // 灰色
      case 3:
        return '#F4D03F'; // 黄色
      case 4:
        return '#E74C3C'; // 红色
      case 5:
        return '#FF9800'; // 橙色
      case 6:
        return '#9C27B0'; // 紫色
      default:
        return '#95A5A6';
    }
  }

  /**
   * 格式化时间戳为可读字符串
   * @param timestamp 时间戳（毫秒）
   * @returns 格式化后的时间字符串，例如 "11-19 14:30"
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return `${month}-${day} ${hour}:${minute}`;
  }

  /**
   * 按日期分组并统计心情记录
   * @returns 每日汇总数据数组，按日期倒序排列
   */
  private getDaySummaries(): DaySummary[] {
    // 按日期分组的 Map
    const groupByDate = new Map<string, MoodData[]>();

    // 遍历所有记录进行分组
    this.moodList.forEach((mood: MoodData) => {
      const date = new Date(mood.timestamp);
      const dateKey = `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate().toString().padStart(2, '0')}`;

      if (!groupByDate.has(dateKey)) {
        groupByDate.set(dateKey, []);
      }
      groupByDate.get(dateKey)!.push(mood);
    });

    // 转换为汇总数据数组
    const summaries: DaySummary[] = [];
    groupByDate.forEach((records: MoodData[], dateKey: string) => {
      // 统计各种心情的次数
      const moodCounts = new Map<number, number>();
      records.forEach((mood: MoodData) => {
        moodCounts.set(mood.moodScore, (moodCounts.get(mood.moodScore) || 0) + 1);
      });

      // 找出占比最大的心情
      let dominantMood = 2; // 默认平淡
      let maxCount = 0;
      moodCounts.forEach((count: number, moodScore: number) => {
        if (count > maxCount) {
          maxCount = count;
          dominantMood = moodScore;
        }
      });

      // 格式化显示日期
      const dateParts = dateKey.split('-');
      const displayDate = `${dateParts[1]}月${dateParts[2]}日`;

      summaries.push({
        dateKey: dateKey,
        displayDate: displayDate,
        recordCount: records.length,
        dominantMood: dominantMood,
        records: records.sort((a, b) => b.timestamp - a.timestamp) // 按时间倒序
      });
    });

    // 按日期倒序排列（最新的在前面）
    return summaries.sort((a, b) => b.dateKey.localeCompare(a.dateKey));
  }
}
