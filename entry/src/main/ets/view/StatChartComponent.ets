import { MoodData } from '../model/MoodData';
import { CalendarComponent } from './CalendarComponent';

/**
 * 每日心情均分数据接口
 */
interface DayAverage {
  dateKey: string; // 日期键 "YYYY-MM-DD"
  displayDate: string; // 显示日期 "MM/DD"
  average: number; // 当日心情均分 (0-100)
}

/**
 * 心情统计图表组件
 * 展示心情趋势折线图
 */
@Component
export struct StatChartComponent {
  // 心情记录列表（用于计算和日历显示）
  @Link moodList: MoodData[];

  // 点击日期回调
  onDateClick?: (year: number, month: number, day: number, records: MoodData[]) => void;

  // Canvas上下文
  private chartContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  // 缓存的7天数据
  @State dayAverages: DayAverage[] = [];

  build() {
    Scroll() {
      Column({ space: 20 }) {
        // 标题
        Text('心情统计')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        // 日历组件
        CalendarComponent({
          moodList: $moodList,
          onDateClick: (year: number, month: number, day: number, records: MoodData[]) => {
            if (this.onDateClick) {
              this.onDateClick(year, month, day, records);
            }
          }
        })

        // 心情趋势折线图
        this.trendChart()

        // 提示文字
        Text('💡 提示：坚持记录，了解自己的心情变化趋势')
          .fontSize(14)
          .fontColor('#999999')
          .textAlign(TextAlign.Center)
          .margin({ top: 20, bottom: 20 })
      }
      .width('100%')
      .padding(20)
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 心情趋势折线图
   */
  @Builder
  trendChart() {
    Column({ space: 15 }) {
      // 图表标题
      Text('📈 近7日心情趋势')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')

      // 图表区域
      this.chartArea()

      // 评分说明
      Row({ space: 10 }) {
        this.legendItem('😄', '100', '#F4D03F')
        this.legendItem('😐', '70', '#95A5A6')
        this.legendItem('😫', '40', '#9C27B0')
        this.legendItem('😰😔😡', '20', '#E74C3C')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
    }
    .width('100%')
  }

  /**
   * 图表区域
   */
  @Builder
  chartArea() {
    Column() {
      if (this.moodList.length === 0) {
        // 无数据提示
        Column({ space: 10 }) {
          Text('📊')
            .fontSize(48)
          Text('暂无数据')
            .fontSize(14)
            .fontColor('#999999')
        }
        .width('100%')
        .height(250)
        .justifyContent(FlexAlign.Center)
      } else {
        // 绘制折线图
        Column({ space: 10 }) {
          // 图表画布
          Canvas(this.chartContext)
            .width('100%')
            .height(200)
            .backgroundColor('#FFFFFF')
            .onReady(() => {
              this.dayAverages = this.getLast7DaysAverage();
              this.drawLineChart(this.dayAverages);
            })

          // X轴日期标签
          this.xAxisLabels()
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor('#F8F9FA')
    .borderRadius(12)
  }

  /**
   * X轴日期标签
   */
  @Builder
  xAxisLabels() {
    Row({ space: 0 }) {
      ForEach(this.dayAverages, (day: DayAverage) => {
        Text(day.displayDate)
          .fontSize(11)
          .fontColor('#999999')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      })
    }
    .width('100%')
    .padding({ left: 30, right: 30 })
  }

  /**
   * 图例项
   */
  @Builder
  legendItem(emoji: string, score: string, color: string) {
    Row({ space: 5 }) {
      Text(emoji)
        .fontSize(14)
      Text(score)
        .fontSize(12)
        .fontColor(color)
        .fontWeight(FontWeight.Medium)
    }
    .padding({ left: 10, right: 10, top: 5, bottom: 5 })
    .backgroundColor(color + '20')
    .borderRadius(8)
  }

  /**
   * 绘制折线图
   */
  private drawLineChart(dayAverages: DayAverage[]) {
    const ctx = this.chartContext;
    const width = 320; // 画布宽度
    const height = 200; // 画布高度
    const padding = 40; // 内边距
    const chartWidth = width - padding * 2;
    const chartHeight = height - padding * 2;

    // 清空画布
    ctx.clearRect(0, 0, width, height);

    // 绘制Y轴参考线和标签
    ctx.strokeStyle = '#E0E0E0';
    ctx.lineWidth = 1;
    ctx.font = '12px sans-serif';
    ctx.fillStyle = '#999999';

    const yLabels = [100, 70, 20, 0];
    yLabels.forEach((value: number) => {
      const y = padding + chartHeight - (value / 100) * chartHeight;
      ctx.beginPath();
      ctx.moveTo(padding, y);
      ctx.lineTo(width - padding, y);
      ctx.stroke();
      ctx.fillText(value.toString(), 5, y + 5);
    });

    // 绘制折线和数据点
    if (dayAverages.length > 0) {
      const xStep = chartWidth / (dayAverages.length - 1 || 1);

      // 绘制折线
      ctx.strokeStyle = '#4CAF50';
      ctx.lineWidth = 3;
      ctx.beginPath();

      dayAverages.forEach((day: DayAverage, index: number) => {
        const x = padding + index * xStep;
        const y = padding + chartHeight - (day.average / 100) * chartHeight;

        if (index === 0) {
          ctx.moveTo(x, y);
        } else {
          ctx.lineTo(x, y);
        }
      });
      ctx.stroke();

      // 绘制数据点
      dayAverages.forEach((day: DayAverage, index: number) => {
        const x = padding + index * xStep;
        const y = padding + chartHeight - (day.average / 100) * chartHeight;

        // 数据点圆圈
        ctx.fillStyle = '#4CAF50';
        ctx.beginPath();
        ctx.arc(x, y, 5, 0, 2 * Math.PI);
        ctx.fill();

        // 数值标签
        ctx.fillStyle = '#333333';
        ctx.font = 'bold 12px sans-serif';
        ctx.fillText(Math.round(day.average).toString(), x - 10, y - 10);
      });
    }
  }

  /**
   * 获取最近7天的心情均分数据
   */
  private getLast7DaysAverage(): DayAverage[] {
    // 按日期分组
    const groupByDate = new Map<string, number[]>();

    this.moodList.forEach((mood: MoodData) => {
      const date = new Date(mood.timestamp);
      const dateKey = `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate().toString().padStart(2, '0')}`;

      if (!groupByDate.has(dateKey)) {
        groupByDate.set(dateKey, []);
      }
      groupByDate.get(dateKey)!.push(this.moodScoreToPoints(mood.moodScore));
    });

    // 计算每日均分
    const dayAverages: DayAverage[] = [];
    groupByDate.forEach((scores: number[], dateKey: string) => {
      const sum = scores.reduce((a, b) => a + b, 0);
      const average = sum / scores.length;

      const dateParts = dateKey.split('-');
      const displayDate = `${dateParts[1]}/${dateParts[2]}`;

      dayAverages.push({
        dateKey: dateKey,
        displayDate: displayDate,
        average: average
      });
    });

    // 按日期排序，取最近7天
    dayAverages.sort((a, b) => a.dateKey.localeCompare(b.dateKey));
    return dayAverages.slice(-7);
  }

  /**
   * 将心情分数转换为分值
   * 1(低落)=20, 2(平淡)=70, 3(开心)=100, 4(愤怒)=20, 5(焦虑)=20, 6(累)=40
   */
  private moodScoreToPoints(moodScore: number): number {
    switch (moodScore) {
      case 3: // 开心
        return 100;
      case 2: // 平淡
        return 70;
      case 6: // 累
        return 40;
      case 1: // 低落
      case 4: // 愤怒
      case 5: // 焦虑
        return 20;
      default:
        return 70;
    }
  }
}
