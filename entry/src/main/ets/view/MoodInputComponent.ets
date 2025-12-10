import { MoodData } from '../model/MoodData';
import cameraPicker from '@ohos.multimedia.cameraPicker';
import camera from '@ohos.multimedia.camera';

/**
 * 心情录入组件
 * 包含心情选择、活动标签、备注输入和保存按钮
 */
@Component
export struct MoodInputComponent {
  // 选中的心情分数（1=低落, 2=平淡, 3=开心, 4=愤怒, 5=焦虑, 6=累）
  @State selectedMood: number = 2;

  // 选中的活动类型
  @State selectedActivity: string = '';

  // 备注内容
  @State noteText: string = '';

  // 照片路径
  @State photoPath: string = '';

  // 活动标签列表
  private activityList: string[] = ['工作', '学习', '运动', '睡觉', '社交', '娱乐', '阅读', '美食'];

  // 保存回调函数（由父组件传入）
  onSave?: (mood: MoodData) => void;

  // AI 分析回调
  onAIAnalysis?: () => void;

  // 今日是否有记录
  @Prop hasTodayRecords: boolean = false;

  build() {
    Scroll() {
      Column({ space: 10 }) {
        // 标题
        Text('记录此刻心情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 10, bottom: 5 })

      // 心情选择区域
      Column({ space: 6 }) {
        Text('现在感觉如何？')
          .fontSize(14)
          .fontColor('#666666')

        Grid() {
          GridItem() {
            this.moodButton('😄', '开心', 3, '#F4D03F')
          }
          GridItem() {
            this.moodButton('😐', '平淡', 2, '#95A5A6')
          }
          GridItem() {
            this.moodButton('😰', '焦虑', 5, '#FF9800')
          }
          GridItem() {
            this.moodButton('😔', '低落', 1, '#5DADE2')
          }
          GridItem() {
            this.moodButton('😡', '愤怒', 4, '#E74C3C')
          }
          GridItem() {
            this.moodButton('😫', '累', 6, '#9C27B0')
          }
        }
        .columnsTemplate('1fr 1fr 1fr')
        .rowsTemplate('1fr 1fr')
        .rowsGap(8)
        .columnsGap(8)
        .width('100%')
        .height(160)
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F5F5')
      .borderRadius(10)

      // 活动标签选择区域
      Column({ space: 6 }) {
        Text('在做什么？')
          .fontSize(14)
          .fontColor('#666666')

        Grid() {
          ForEach(this.activityList, (activity: string) => {
            GridItem() {
              this.activityTag(activity)
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr 1fr')
        .rowsGap(8)
        .columnsGap(8)
        .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F5F5')
      .borderRadius(10)

      // 备注输入区域
      Column({ space: 6 }) {
        Row() {
          Text('备注 (可选)')
            .fontSize(14)
            .fontColor('#666666')

          Blank()

          // 相机按钮
          Button() {
            Row({ space: 5 }) {
              Text('📷')
                .fontSize(16)
              Text(this.photoPath ? '已拍照' : '拍照')
                .fontSize(12)
                .fontColor(this.photoPath ? '#4CAF50' : '#666666')
            }
          }
          .height(28)
          .backgroundColor(this.photoPath ? '#E8F5E9' : '#F0F0F0')
          .onClick(() => {
            this.takePhoto();
          })
        }
        .width('100%')

        // 显示照片预览
        if (this.photoPath) {
          Image(this.photoPath)
            .width('100%')
            .height(80)
            .borderRadius(6)
            .objectFit(ImageFit.Cover)
        }

        TextArea({ placeholder: '记录更多细节...' })
          .width('100%')
          .height(this.photoPath ? 50 : 70)
          .borderRadius(6)
          .backgroundColor(Color.White)
          .onChange((value: string) => {
            this.noteText = value;
          })
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F5F5')
      .borderRadius(10)

        // 按钮区域
        Row({ space: 10 }) {
          // AI 分析按钮
          Button() {
            Row({ space: 5 }) {
              Text('🤖')
                .fontSize(18)
              Text('AI 分析')
                .fontSize(14)
            }
          }
          .layoutWeight(1)
          .height(44)
          .backgroundColor(this.hasTodayRecords ? '#2196F3' : '#E0E0E0')
          .fontColor(Color.White)
          .borderRadius(24)
          .enabled(this.hasTodayRecords)
          .onClick(() => {
            if (this.onAIAnalysis) {
              this.onAIAnalysis();
            }
          })

          // 保存按钮
          Button('保存心情')
            .layoutWeight(1)
            .height(44)
            .fontSize(16)
            .fontColor(Color.White)
            .backgroundColor('#4CAF50')
            .borderRadius(24)
            .onClick(() => {
              this.handleSave();
            })
        }
        .width('85%')
        .margin({ bottom: 20 })
      }
      .width('100%')
      .padding(15)
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 心情按钮构建器
   * @param emoji 表情符号
   * @param label 标签文字
   * @param score 心情分数
   * @param color 选中颜色
   */
  @Builder
  moodButton(emoji: string, label: string, score: number, color: string) {
    Column({ space: 3 }) {
      Text(emoji)
        .fontSize(36)

      Text(label)
        .fontSize(12)
        .fontColor(this.selectedMood === score ? color : '#999999')
    }
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.selectedMood === score ? color + '33' : Color.White)
    .borderRadius(10)
    .border({
      width: 2,
      color: this.selectedMood === score ? color : '#E0E0E0'
    })
    .onClick(() => {
      this.selectedMood = score;
    })
  }

  /**
   * 活动标签构建器
   * @param activity 活动名称
   */
  @Builder
  activityTag(activity: string) {
    Text(activity)
      .fontSize(13)
      .fontColor(this.selectedActivity === activity ? Color.White : '#333333')
      .textAlign(TextAlign.Center)
      .width('100%')
      .height(36)
      .backgroundColor(this.selectedActivity === activity ? '#FF6B6B' : Color.White)
      .borderRadius(8)
      .border({
        width: 1,
        color: this.selectedActivity === activity ? '#FF6B6B' : '#E0E0E0'
      })
      .onClick(() => {
        this.selectedActivity = activity;
      })
  }

  /**
   * 拍照功能
   */
  private async takePhoto() {
    try {
      console.info('[MoodInput] 开始拍照...');
      // 使用相机选择器拍照
      const context = this.getUIContext().getHostContext();
      if (!context) {
        console.error('[MoodInput] 无法获取上下文');
        return;
      }
      
      const pickerProfile: cameraPicker.PickerProfile = {
        cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK
      };
      const pickerResult: cameraPicker.PickerResult = await cameraPicker.pick(
        context,
        [cameraPicker.PickerMediaType.PHOTO],
        pickerProfile
      );

      // 获取拍摄的照片 URI
      if (pickerResult && pickerResult.resultUri) {
        this.photoPath = pickerResult.resultUri;
        console.info('[MoodInput] 拍照成功:', this.photoPath);
      } else {
        console.warn('[MoodInput] 拍照取消或无结果');
      }
    } catch (error) {
      console.error('[MoodInput] 拍照失败:', JSON.stringify(error));
      this.getUIContext().showAlertDialog({
        title: '拍照失败',
        message: '无法打开相机，请检查权限',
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
   * 处理保存逻辑
   */
  private handleSave() {
    // 校验活动是否选择
    if (!this.selectedActivity) {
      // 使用 AlertDialog 提示用户
      this.getUIContext().showAlertDialog({
        title: '提示',
        message: '请选择一个活动标签',
        buttons: [
          {
            value: '确定',
            fontColor: '#007DFF',
            action: () => {}
          }
        ]
      });
      return;
    }

    // 构造心情数据对象
    const mood = new MoodData(
      0, // ID 由数据库自增，此处传 0
      this.selectedMood,
      this.selectedActivity,
      this.noteText,
      Date.now(), // 当前时间戳
      this.photoPath // 照片路径
    );

    // 调用父组件传入的保存回调
    if (this.onSave) {
      this.onSave(mood);
    }

    // 重置表单
    this.resetForm();
  }

  /**
   * 重置表单到初始状态
   */
  private resetForm() {
    this.selectedMood = 2;
    this.selectedActivity = '';
    this.noteText = '';
    this.photoPath = '';
  }
}
