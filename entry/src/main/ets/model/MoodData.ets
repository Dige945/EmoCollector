/**
 * 心情数据实体类
 * 用于封装单条心情记录的所有字段
 */
export class MoodData {
  /**
   * 主键 ID（自增）
   */
  id: number = 0;

  /**
   * 心情评分
   * 1 = 低落 😔
   * 2 = 平淡 😐
   * 3 = 开心 😄
   * 4 = 愤怒 😡
   * 5 = 焦虑 😰
   * 6 = 累 😫
   */
  moodScore: number = 2;

  /**
   * 活动类型
   * 例如: "工作", "学习", "运动", "休息", "社交", "娱乐"
   */
  activity: string = '';

  /**
   * 备注内容
   * 用户自定义文字记录
   */
  note: string = '';

  /**
   * 时间戳（毫秒）
   * 记录创建时间，用于排序和查询
   */
  timestamp: number = 0;

  /**
   * 照片路径
   * 存储拍照的图片文件路径（可选）
   */
  photoPath: string = '';

  /**
   * 构造函数
   * @param id 记录 ID
   * @param moodScore 心情分数 (1-6)
   * @param activity 活动类型
   * @param note 备注
   * @param timestamp 时间戳
   * @param photoPath 照片路径
   */
  constructor(id: number = 0, moodScore: number = 2, activity: string = '',
    note: string = '', timestamp: number = 0, photoPath: string = '') {
    this.id = id;
    this.moodScore = moodScore;
    this.activity = activity;
    this.note = note;
    this.timestamp = timestamp;
    this.photoPath = photoPath;
  }
}
