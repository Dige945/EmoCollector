import { MoodData } from '../model/MoodData';
import { DBManager, MoodStats } from '../model/DBManager';
import { MoodInputComponent } from '../view/MoodInputComponent';
import { HistoryListComponent } from '../view/HistoryListComponent';
import { StatChartComponent } from '../view/StatChartComponent';
import { AIService } from '../service/AIService';
import promptAction from '@ohos.promptAction';

/**
 * 主页面 - MoodTracker 极简心情手札
 * 使用 Tabs 组件实现底部导航栏（记录、历史、统计）
 */
@Entry
@Component
struct Index {
  // 数据库管理器实例
  private dbManager: DBManager = DBManager.getInstance();

  // AI 服务实例
  private aiService: AIService = new AIService();

  // 当前选中的 Tab 索引
  @State currentTabIndex: number = 0;

  // 心情记录列表
  @State moodList: MoodData[] = [];

  // 今日是否有记录
  @State hasTodayRecords: boolean = false;

  /**
   * 页面即将显示时的生命周期回调
   * 初始化数据库并加载数据
   */
  async aboutToAppear() {
    try {
      // 获取 UIAbility 上下文
      const context = this.getUIContext().getHostContext()!;

      // 初始化数据库
      await this.dbManager.initDB(context);
      console.info('[Index] 数据库初始化成功');

      // 加载所有记录
      await this.loadMoodList();

    } catch (error) {
      console.error('[Index] 初始化失败 - 详细信息:', error);
      console.error('[Index] 错误消息:', (error as Error).message);
      console.error('[Index] 错误堆栈:', (error as Error).stack);
      promptAction.showToast({
        message: '数据库初始化失败，请重启应用',
        duration: 3000
      });
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('MoodTracker')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Text(' 🌈')
          .fontSize(20)
      }
      .width('100%')
      .height(56)
      .padding({ left: 20, right: 20 })
      .backgroundColor('#FFFFFF')
      .justifyContent(FlexAlign.Start)
      .shadow({
        radius: 4,
        color: '#00000010',
        offsetX: 0,
        offsetY: 2
      })

      // 主内容区 - Tabs 导航
      Tabs({
        index: this.currentTabIndex,
        barPosition: BarPosition.End // 底部导航栏
      }) {
        // Tab 1: 记录页面
        TabContent() {
          MoodInputComponent({
            hasTodayRecords: this.hasTodayRecords,
            onSave: (mood: MoodData) => {
              this.handleSaveMood(mood);
            },
            onAIAnalysis: () => {
              this.handleAIAnalysis();
            }
          })
        }
        .tabBar(this.tabBuilder('记录', 0, '✏️'))

        // Tab 2: 历史页面
        TabContent() {
          HistoryListComponent({
            moodList: $moodList,
            onDelete: (id: number) => {
              this.handleDeleteMood(id);
            }
          })
        }
        .tabBar(this.tabBuilder('历史', 1, '📖'))

        // Tab 3: 统计页面
        TabContent() {
          StatChartComponent({
            moodList: $moodList,
            onDateClick: (year: number, month: number, day: number, records: MoodData[]) => {
              this.showDayRecordsDialog(year, month, day, records);
            }
          })
        }
        .tabBar(this.tabBuilder('统计', 2, '📊'))
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor('#FAFAFA')
      .barMode(BarMode.Fixed)
      .onChange((index: number) => {
        this.currentTabIndex = index;
      })
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 自定义 Tab 标签构建器
   * @param title 标签文字
   * @param index Tab 索引
   * @param icon 图标（使用 emoji）
   */
  @Builder
  tabBuilder(title: string, index: number, icon: string) {
    Column({ space: 4 }) {
      Text(icon)
        .fontSize(24)
      Text(title)
        .fontSize(12)
        .fontColor(this.currentTabIndex === index ? '#FF6B6B' : '#999999')
    }
    .width('100%')
    .height(56)
    .justifyContent(FlexAlign.Center)
  }

  /**
   * 处理保存心情逻辑
   * @param mood 心情数据对象
   */
  private async handleSaveMood(mood: MoodData) {
    try {
      // 插入数据库
      const rowId = await this.dbManager.insert(mood);

      if (rowId > 0) {
        // 显示成功提示
        promptAction.showToast({
          message: '保存成功 ✅',
          duration: 2000
        });

        // 重新加载列表
        await this.loadMoodList();

        // 跳转到历史页面
        this.currentTabIndex = 1;

      } else {
        promptAction.showToast({
          message: '保存失败，请重试',
          duration: 2000
        });
      }
    } catch (error) {
      console.error('[Index] 保存失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '保存失败',
        duration: 2000
      });
    }
  }

  /**
   * 处理删除心情逻辑
   * @param id 记录 ID
   */
  private async handleDeleteMood(id: number) {
    try {
      // 从数据库删除
      const rows = await this.dbManager.delete(id);

      if (rows > 0) {
        // 显示成功提示
        promptAction.showToast({
          message: '删除成功',
          duration: 2000
        });

        // 重新加载列表
        await this.loadMoodList();

      } else {
        promptAction.showToast({
          message: '删除失败',
          duration: 2000
        });
      }
    } catch (error) {
      console.error('[Index] 删除失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除失败',
        duration: 2000
      });
    }
  }

  /**
   * 加载所有心情记录
   */
  private async loadMoodList() {
    try {
      this.moodList = await this.dbManager.queryAll();
      console.info(`[Index] 加载 ${this.moodList.length} 条记录`);
      
      // 检查今日是否有记录
      this.checkTodayRecords();
    } catch (error) {
      console.error('[Index] 加载记录失败:', JSON.stringify(error));
    }
  }

  /**
   * 检查今日是否有记录
   */
  private checkTodayRecords() {
    const today = new Date();
    const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate()).getTime();
    const todayEnd = todayStart + 24 * 60 * 60 * 1000;

    const todayRecords = this.moodList.filter((mood: MoodData) => {
      return mood.timestamp >= todayStart && mood.timestamp < todayEnd;
    });

    this.hasTodayRecords = todayRecords.length > 0;
  }

  /**
   * 获取今日记录
   */
  private getTodayRecords(): MoodData[] {
    const today = new Date();
    const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate()).getTime();
    const todayEnd = todayStart + 24 * 60 * 60 * 1000;

    return this.moodList.filter((mood: MoodData) => {
      return mood.timestamp >= todayStart && mood.timestamp < todayEnd;
    });
  }

  /**
   * 处理 AI 分析
   */
  private async handleAIAnalysis() {
    try {
      // 显示加载提示
      promptAction.showToast({
        message: '正在分析中...',
        duration: 2000
      });

      const todayRecords = this.getTodayRecords();
      const suggestion = await this.aiService.analyzeMood(todayRecords);

      // 显示 AI 建议
      this.getUIContext().showAlertDialog({
        title: '🤖 AI 心情分析',
        message: suggestion,
        buttons: [
          {
            value: '知道了',
            fontColor: '#2196F3',
            action: () => {}
          }
        ]
      });

    } catch (error) {
      console.error('[Index] AI 分析失败:', error);
      promptAction.showToast({
        message: '分析失败，请检查网络连接',
        duration: 2000
      });
    }
  }



  /**
   * 显示某天的记录详情对话框
   */
  private showDayRecordsDialog(year: number, month: number, day: number, records: MoodData[]) {
    // 构建记录列表文本
    let message = '';
    records.forEach((record: MoodData, index: number) => {
      const time = this.formatTime(record.timestamp);
      const moodLabel = this.getMoodLabel(record.moodScore);
      message += `${index + 1}. ${moodLabel} | ${record.activity}\n`;
      if (record.note) {
        message += `   备注: ${record.note}\n`;
      }
      message += `   时间: ${time}\n\n`;
    });

    this.getUIContext().showAlertDialog({
      title: `${month}月${day}日的记录 (${records.length}条)`,
      message: message,
      buttons: [
        {
          value: '关闭',
          fontColor: '#007DFF',
          action: () => {}
        }
      ]
    });
  }

  /**
   * 格式化时间戳
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return `${hour}:${minute}`;
  }

  /**
   * 获取心情标签
   */
  private getMoodLabel(score: number): string {
    switch (score) {
      case 1:
        return '😔 低落';
      case 2:
        return '😐 平淡';
      case 3:
        return '😄 开心';
      case 4:
        return '😡 愤怒';
      case 5:
        return '😰 焦虑';
      case 6:
        return '😫 累';
      default:
        return '😐 平淡';
    }
  }
}