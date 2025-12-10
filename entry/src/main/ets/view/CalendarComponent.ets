import { MoodData } from '../model/MoodData';

/**
 * 日历组件
 * 显示当前月份的日历，并标记每天的心情
 */
@Component
export struct CalendarComponent {
  // 所有心情记录（从父组件传入）
  @Link moodList: MoodData[];

  // 当前年月
  @State currentYear: number = new Date().getFullYear();
  @State currentMonth: number = new Date().getMonth() + 1; // 1-12

  // 点击日期回调
  onDateClick?: (year: number, month: number, day: number, records: MoodData[]) => void;

  // 星期标题
  private weekDays: string[] = ['日', '一', '二', '三', '四', '五', '六'];

  build() {
    Column({ space: 10 }) {
      // 月份切换栏
      Row() {
        Button('<')
          .width(40)
          .height(40)
          .fontSize(18)
          .backgroundColor('#F0F0F0')
          .fontColor('#333333')
          .onClick(() => {
            this.previousMonth();
          })

        Text(`${this.currentYear}年${this.currentMonth}月`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Button('>')
          .width(40)
          .height(40)
          .fontSize(18)
          .backgroundColor('#F0F0F0')
          .fontColor('#333333')
          .onClick(() => {
            this.nextMonth();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      // 星期标题行
      Row() {
        ForEach(this.weekDays, (day: string) => {
          Text(day)
            .width(`${100 / 7}%`)
            .fontSize(14)
            .fontColor('#666666')
            .textAlign(TextAlign.Center)
        })
      }
      .width('100%')

      // 日历网格
      Grid() {
        ForEach(this.getCalendarDays(), (dayInfo: DayInfo) => {
          GridItem() {
            this.dayCell(dayInfo)
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .rowsGap(5)
      .columnsGap(5)
      .width('100%')
      .height(280)
    }
    .width('100%')
    .padding(15)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  /**
   * 日期单元格
   */
  @Builder
  dayCell(dayInfo: DayInfo) {
    Stack() {
      // 日期数字
      Text(dayInfo.day > 0 ? dayInfo.day.toString() : '')
        .fontSize(16)
        .fontColor(dayInfo.isCurrentMonth ? '#333333' : '#CCCCCC')
        .fontWeight(dayInfo.isToday ? FontWeight.Bold : FontWeight.Normal)

      // 心情标记（显示在右上角）
      if (dayInfo.moodEmoji) {
        Text(dayInfo.moodEmoji)
          .fontSize(12)
          .position({ x: '60%', y: '5%' })
      }
    }
    .width('100%')
    .height(40)
    .backgroundColor(dayInfo.backgroundColor)
    .borderRadius(8)
    .border({
      width: dayInfo.isToday ? 2 : 1,
      color: dayInfo.isToday ? '#FF6B6B' : '#E0E0E0'
    })
    .shadow(dayInfo.isToday ? {
      radius: 8,
      color: '#00000030',
      offsetX: 0,
      offsetY: 4
    } : undefined)
    .onClick(() => {
      if (dayInfo.day > 0 && dayInfo.isCurrentMonth) {
        this.handleDayClick(dayInfo.day);
      }
    })
  }

  /**
   * 处理日期点击
   */
  private handleDayClick(day: number) {
    const records = this.getRecordsByDay(day);
    
    if (records.length > 0 && this.onDateClick) {
      this.onDateClick(this.currentYear, this.currentMonth, day, records);
    } else {
      // 如果没有记录，显示提示
      this.getUIContext().showAlertDialog({
        title: `${this.currentMonth}月${day}日`,
        message: '这一天还没有记录哦',
        buttons: [
          {
            value: '确定',
            fontColor: '#007DFF',
            action: () => {}
          }
        ]
      });
    }
  }

  /**
   * 获取指定日期的所有记录
   */
  private getRecordsByDay(day: number): MoodData[] {
    const startTime = new Date(this.currentYear, this.currentMonth - 1, day, 0, 0, 0).getTime();
    const endTime = new Date(this.currentYear, this.currentMonth - 1, day, 23, 59, 59).getTime();

    return this.moodList.filter((mood: MoodData) => {
      return mood.timestamp >= startTime && mood.timestamp <= endTime;
    });
  }

  /**
   * 获取日历显示的所有日期信息
   */
  private getCalendarDays(): DayInfo[] {
    const days: DayInfo[] = [];
    
    // 获取本月第一天是星期几（0=周日）
    const firstDay = new Date(this.currentYear, this.currentMonth - 1, 1).getDay();
    
    // 获取本月有多少天
    const daysInMonth = new Date(this.currentYear, this.currentMonth, 0).getDate();
    
    // 获取上个月有多少天
    const prevMonthDays = new Date(this.currentYear, this.currentMonth - 1, 0).getDate();

    // 填充上个月的尾部日期
    for (let i = firstDay - 1; i >= 0; i--) {
      days.push({
        day: prevMonthDays - i,
        isCurrentMonth: false,
        isToday: false,
        hasRecord: false,
        moodEmoji: '',
        backgroundColor: Color.White.toString()
      });
    }

    // 填充本月日期
    const today = new Date();
    const isCurrentYearMonth = (today.getFullYear() === this.currentYear && 
                                 today.getMonth() + 1 === this.currentMonth);

    for (let day = 1; day <= daysInMonth; day++) {
      const records = this.getRecordsByDay(day);
      const isToday = isCurrentYearMonth && today.getDate() === day;

      days.push({
        day: day,
        isCurrentMonth: true,
        isToday: isToday,
        hasRecord: records.length > 0,
        moodEmoji: this.getDayMoodEmoji(records),
        backgroundColor: this.getDayBackgroundColor(records, isToday)
      });
    }

    // 填充下个月的开头日期（补齐到 42 个格子 = 6 周）
    const remainingDays = 42 - days.length;
    for (let day = 1; day <= remainingDays; day++) {
      days.push({
        day: day,
        isCurrentMonth: false,
        isToday: false,
        hasRecord: false,
        moodEmoji: '',
        backgroundColor: Color.White.toString()
      });
    }

    return days;
  }

  /**
   * 获取某天的主要心情 emoji（取记录最多的心情）
   */
  private getDayMoodEmoji(records: MoodData[]): string {
    if (records.length === 0) {
      return '';
    }

    // 统计各种心情的数量
    const moodCounts = new Map<number, number>();
    records.forEach((record: MoodData) => {
      const count = moodCounts.get(record.moodScore) || 0;
      moodCounts.set(record.moodScore, count + 1);
    });

    // 找出数量最多的心情
    let maxCount = 0;
    let dominantMood = 2;
    moodCounts.forEach((count: number, mood: number) => {
      if (count > maxCount) {
        maxCount = count;
        dominantMood = mood;
      }
    });
    
    switch (dominantMood) {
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
        return '';
    }
  }

  /**
   * 获取某天的背景颜色（根据记录最多的心情）
   */
  private getDayBackgroundColor(records: MoodData[], isToday: boolean): string {
    if (records.length === 0) {
      return isToday ? '#FFE4E1' : Color.White.toString();
    }

    // 统计各种心情的数量
    const moodCounts = new Map<number, number>();
    records.forEach((record: MoodData) => {
      const count = moodCounts.get(record.moodScore) || 0;
      moodCounts.set(record.moodScore, count + 1);
    });

    // 找出数量最多的心情
    let maxCount = 0;
    let dominantMood = 2;
    moodCounts.forEach((count: number, mood: number) => {
      if (count > maxCount) {
        maxCount = count;
        dominantMood = mood;
      }
    });
    
    // 返回对应的浅色背景
    switch (dominantMood) {
      case 1:
        return '#D6EAF8'; // 蓝色浅色
      case 2:
        return '#E8EAEA'; // 灰色浅色
      case 3:
        return '#FCF3CF'; // 黄色浅色
      case 4:
        return '#FADBD8'; // 红色浅色
      case 5:
        return '#FFE0B2'; // 橙色浅色
      case 6:
        return '#E1BEE7'; // 紫色浅色
      default:
        return Color.White.toString();
    }
  }

  /**
   * 切换到上个月
   */
  private previousMonth() {
    if (this.currentMonth === 1) {
      this.currentYear--;
      this.currentMonth = 12;
    } else {
      this.currentMonth--;
    }
  }

  /**
   * 切换到下个月
   */
  private nextMonth() {
    if (this.currentMonth === 12) {
      this.currentYear++;
      this.currentMonth = 1;
    } else {
      this.currentMonth++;
    }
  }
}

/**
 * 日期信息接口
 */
interface DayInfo {
  day: number;              // 日期数字
  isCurrentMonth: boolean;  // 是否当前月
  isToday: boolean;         // 是否今天
  hasRecord: boolean;       // 是否有记录
  moodEmoji: string;        // 心情 emoji
  backgroundColor: string;  // 背景颜色
}
