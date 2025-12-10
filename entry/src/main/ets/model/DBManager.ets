import relationalStore from '@ohos.data.relationalStore';
import { MoodData } from './MoodData';
import common from '@ohos.app.ability.common';

/**
 * 统计数据接口
 */
export interface MoodStats {
  happy: number;
  neutral: number;
  sad: number;
  angry: number;
}

/**
 * 数据库管理单例类
 * 负责初始化数据库、增删改查操作
 * 使用 RdbStore (关系型数据库)
 */
export class DBManager {
  // 单例实例
  private static instance: DBManager;

  // 数据库存储对象
  private rdbStore: relationalStore.RdbStore | null = null;

  // 数据库配置
  private readonly DB_NAME: string = 'MoodTrackerDB.db';
  private readonly TABLE_NAME: string = 'mood_records';
  private readonly DB_VERSION: number = 2;

  // 表字段常量
  private readonly COLUMN_ID: string = 'id';
  private readonly COLUMN_MOOD_SCORE: string = 'mood_score';
  private readonly COLUMN_ACTIVITY: string = 'activity';
  private readonly COLUMN_NOTE: string = 'note';
  private readonly COLUMN_TIMESTAMP: string = 'timestamp';
  private readonly COLUMN_PHOTO_PATH: string = 'photo_path';

  // 建表 SQL 语句
  private readonly CREATE_TABLE_SQL: string = `
    CREATE TABLE IF NOT EXISTS ${this.TABLE_NAME} (
      ${this.COLUMN_ID} INTEGER PRIMARY KEY AUTOINCREMENT,
      ${this.COLUMN_MOOD_SCORE} INTEGER NOT NULL,
      ${this.COLUMN_ACTIVITY} TEXT NOT NULL,
      ${this.COLUMN_NOTE} TEXT,
      ${this.COLUMN_TIMESTAMP} INTEGER NOT NULL,
      ${this.COLUMN_PHOTO_PATH} TEXT
    )
  `;

  /**
   * 私有构造函数，防止外部实例化
   */
  private constructor() {
  }

  /**
   * 获取数据库管理器单例
   * @returns DBManager 实例
   */
  public static getInstance(): DBManager {
    if (!DBManager.instance) {
      DBManager.instance = new DBManager();
    }
    return DBManager.instance;
  }

  /**
   * 初始化数据库
   * 创建数据库文件并建表
   * @param context 应用上下文（用于获取数据库路径）
   */
  public async initDB(context: common.Context): Promise<void> {
    try {
      // 配置数据库参数
      const config: relationalStore.StoreConfig = {
        name: this.DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1 // S1 为公开级别
      };

      // 创建或打开数据库
      this.rdbStore = await relationalStore.getRdbStore(context, config);
      console.info('[DBManager] 数据库初始化成功');

      // 执行建表语句
      await this.rdbStore.executeSql(this.CREATE_TABLE_SQL);
      console.info('[DBManager] 数据表创建成功');

      // 检查表结构并升级（添加 photo_path 列）
      await this.checkAndUpgradeTable();

    } catch (error) {
      console.error('[DBManager] 数据库初始化失败:', JSON.stringify(error));
      throw new Error('数据库初始化失败');
    }
  }

  /**
   * 检查并升级表结构（添加 photo_path 列）
   */
  private async checkAndUpgradeTable(): Promise<void> {
    if (!this.rdbStore) {
      return;
    }

    try {
      // 尝试直接添加 photo_path 列
      // 如果列已存在，ALTER TABLE 会失败但不影响使用
      const alterTableSql = `ALTER TABLE ${this.TABLE_NAME} ADD COLUMN ${this.COLUMN_PHOTO_PATH} TEXT`;
      await this.rdbStore.executeSql(alterTableSql);
      console.info('[DBManager] 表结构升级成功，已添加 photo_path 列');
    } catch (error) {
      // 如果列已存在，会报错 "duplicate column name"，这是正常的
      const errorMsg = (error as Error).message || '';
      if (errorMsg.includes('duplicate column') || errorMsg.includes('已存在')) {
        console.info('[DBManager] photo_path 列已存在，无需升级');
      } else {
        console.error('[DBManager] 表结构升级失败:', error);
      }
    }
  }

  /**
   * 插入一条心情记录
   * @param mood 心情数据对象
   * @returns 插入成功返回新记录的 ID，失败返回 -1
   */
  public async insert(mood: MoodData): Promise<number> {
    if (!this.rdbStore) {
      console.error('[DBManager] 数据库未初始化');
      return -1;
    }

    try {
      console.info('[DBManager] 准备插入数据:', JSON.stringify(mood));
      
      // 构造插入数据的键值对
      const valueBucket: relationalStore.ValuesBucket = {};
      valueBucket['mood_score'] = mood.moodScore;
      valueBucket['activity'] = mood.activity;
      valueBucket['note'] = mood.note;
      valueBucket['timestamp'] = mood.timestamp;
      valueBucket['photo_path'] = mood.photoPath || '';

      console.info('[DBManager] ValueBucket:', JSON.stringify(valueBucket));

      // 执行插入操作
      const rowId = await this.rdbStore.insert(this.TABLE_NAME, valueBucket);
      console.info(`[DBManager] 插入成功，新记录 ID: ${rowId}`);
      return rowId;

    } catch (error) {
      console.error('[DBManager] 插入数据失败 - 错误详情:', error);
      console.error('[DBManager] 错误消息:', (error as Error).message);
      console.error('[DBManager] 错误堆栈:', (error as Error).stack);
      return -1;
    }
  }

  /**
   * 删除指定 ID 的记录
   * @param id 记录 ID
   * @returns 删除成功返回受影响的行数，失败返回 0
   */
  public async delete(id: number): Promise<number> {
    if (!this.rdbStore) {
      console.error('[DBManager] 数据库未初始化');
      return 0;
    }

    try {
      // 构造删除条件：WHERE id = ?
      const predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.equalTo(this.COLUMN_ID, id);

      // 执行删除操作
      const rows = await this.rdbStore.delete(predicates);
      console.info(`[DBManager] 删除成功，影响行数: ${rows}`);
      return rows;

    } catch (error) {
      console.error('[DBManager] 删除数据失败:', JSON.stringify(error));
      return 0;
    }
  }

  /**
   * 查询所有记录（按时间倒序）
   * @returns 返回 MoodData 数组
   */
  public async queryAll(): Promise<MoodData[]> {
    if (!this.rdbStore) {
      console.error('[DBManager] 数据库未初始化');
      return [];
    }

    try {
      // 构造查询条件：按时间戳降序排列
      const predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.orderByDesc(this.COLUMN_TIMESTAMP);

      // 执行查询
      const resultSet = await this.rdbStore.query(predicates);
      const moodList: MoodData[] = [];

      // 遍历结果集
      while (resultSet.goToNextRow()) {
        const photoPathIndex = resultSet.getColumnIndex(this.COLUMN_PHOTO_PATH);
        const photoPath = photoPathIndex >= 0 ? (resultSet.getString(photoPathIndex) || '') : '';
        
        const mood = new MoodData(
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_ID)),
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_MOOD_SCORE)),
          resultSet.getString(resultSet.getColumnIndex(this.COLUMN_ACTIVITY)),
          resultSet.getString(resultSet.getColumnIndex(this.COLUMN_NOTE)),
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_TIMESTAMP)),
          photoPath
        );
        moodList.push(mood);
      }

      // 关闭结果集，释放资源
      resultSet.close();
      console.info(`[DBManager] 查询成功，共 ${moodList.length} 条记录`);
      return moodList;

    } catch (error) {
      console.error('[DBManager] 查询数据失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 查询指定日期的所有记录
   * @param year 年份
   * @param month 月份（1-12）
   * @param day 日期（1-31）
   * @returns 返回该日期的所有 MoodData 数组
   */
  public async queryByDate(year: number, month: number, day: number): Promise<MoodData[]> {
    if (!this.rdbStore) {
      console.error('[DBManager] 数据库未初始化');
      return [];
    }

    try {
      // 计算当天的开始时间戳（00:00:00）
      const startTime = new Date(year, month - 1, day, 0, 0, 0).getTime();
      // 计算当天的结束时间戳（23:59:59）
      const endTime = new Date(year, month - 1, day, 23, 59, 59).getTime();

      // 构造查询条件：timestamp BETWEEN startTime AND endTime
      const predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.between(this.COLUMN_TIMESTAMP, startTime, endTime);
      predicates.orderByDesc(this.COLUMN_TIMESTAMP);

      // 执行查询
      const resultSet = await this.rdbStore.query(predicates);
      const moodList: MoodData[] = [];

      // 遍历结果集
      while (resultSet.goToNextRow()) {
        const photoPathIndex = resultSet.getColumnIndex(this.COLUMN_PHOTO_PATH);
        const photoPath = photoPathIndex >= 0 ? (resultSet.getString(photoPathIndex) || '') : '';
        
        const mood = new MoodData(
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_ID)),
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_MOOD_SCORE)),
          resultSet.getString(resultSet.getColumnIndex(this.COLUMN_ACTIVITY)),
          resultSet.getString(resultSet.getColumnIndex(this.COLUMN_NOTE)),
          resultSet.getLong(resultSet.getColumnIndex(this.COLUMN_TIMESTAMP)),
          photoPath
        );
        moodList.push(mood);
      }

      // 关闭结果集
      resultSet.close();
      console.info(`[DBManager] 查询 ${year}-${month}-${day} 成功，共 ${moodList.length} 条记录`);
      return moodList;

    } catch (error) {
      console.error('[DBManager] 按日期查询失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 统计各类心情的数量
   * @returns 返回 MoodStats 统计对象
   */
  public async queryStats(): Promise<MoodStats> {
    if (!this.rdbStore) {
      console.error('[DBManager] 数据库未初始化');
      const emptyStats: MoodStats = { happy: 0, neutral: 0, sad: 0, angry: 0 };
      return emptyStats;
    }

    try {
      const stats: MoodStats = { happy: 0, neutral: 0, sad: 0, angry: 0 };

      // 查询开心（moodScore = 3）
      let predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.equalTo(this.COLUMN_MOOD_SCORE, 3);
      let resultSet = await this.rdbStore.query(predicates);
      stats.happy = resultSet.rowCount;
      resultSet.close();

      // 查询平淡（moodScore = 2）
      predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.equalTo(this.COLUMN_MOOD_SCORE, 2);
      resultSet = await this.rdbStore.query(predicates);
      stats.neutral = resultSet.rowCount;
      resultSet.close();

      // 查询低落（moodScore = 1）
      predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.equalTo(this.COLUMN_MOOD_SCORE, 1);
      resultSet = await this.rdbStore.query(predicates);
      stats.sad = resultSet.rowCount;
      resultSet.close();

      // 查询愤怒（moodScore = 4）
      predicates = new relationalStore.RdbPredicates(this.TABLE_NAME);
      predicates.equalTo(this.COLUMN_MOOD_SCORE, 4);
      resultSet = await this.rdbStore.query(predicates);
      stats.angry = resultSet.rowCount;
      resultSet.close();

      console.info(`[DBManager] 统计成功: 开心=${stats.happy}, 平淡=${stats.neutral}, 低落=${stats.sad}, 愤怒=${stats.angry}`);
      return stats;

    } catch (error) {
      console.error('[DBManager] 统计数据失败:', JSON.stringify(error));
      const emptyStats: MoodStats = { happy: 0, neutral: 0, sad: 0, angry: 0 };
      return emptyStats;
    }
  }

  /**
   * 关闭数据库连接（可选，通常由系统自动管理）
   */
  public async closeDB(): Promise<void> {
    if (this.rdbStore) {
      // RdbStore 没有显式的 close 方法，由系统管理生命周期
      this.rdbStore = null;
      console.info('[DBManager] 数据库连接已释放');
    }
  }
}
