import http from '@ohos.net.http';
import { MoodData } from '../model/MoodData';

/**
 * API 消息接口
 */
interface APIMessage {
  role: string;
  content: string;
}

/**
 * API 请求体接口
 */
interface APIRequestBody {
  model: string;
  messages: APIMessage[];
  temperature: number;
}

/**
 * API 响应接口
 */
interface APIResponse {
  choices: APIChoice[];
}

/**
 * API 选择项接口
 */
interface APIChoice {
  message: APIMessage;
}

/**
 * AI 分析服务
 * 调用 Kimi API 分析今日心情并给出建议
 */
export class AIService {
  // Kimi API 配置
  private readonly API_KEY = ''; // 需要替换为真实的 API Key
  private readonly BASE_URL = 'https://api.moonshot.cn/v1/chat/completions';

  /**
   * 分析今日心情记录并返回建议
   * @param todayRecords 今日的心情记录列表
   * @returns AI 生成的建议文本
   */
  public async analyzeMood(todayRecords: MoodData[]): Promise<string> {
    if (todayRecords.length === 0) {
      return '今天还没有记录，无法进行分析';
    }

    // 构建提示词
    const prompt = this.buildPrompt(todayRecords);

    try {
      // 调用 Kimi API
      const response = await this.callKimiAPI(prompt);
      return response;
    } catch (error) {
      console.error('[AIService] 调用 AI 失败，使用本地模拟:', error);
      // 网络失败时返回本地模拟内容
      return this.getLocalMockResponse(todayRecords);
    }
  }

  /**
   * 生成本地模拟的 AI 分析建议
   */
  private getLocalMockResponse(records: MoodData[]): string {
    // 统计今日主要心情
    const moodCounts = new Map<number, number>();
    records.forEach((record: MoodData) => {
      const count = moodCounts.get(record.moodScore) || 0;
      moodCounts.set(record.moodScore, count + 1);
    });

    let dominantMood = 2;
    let maxCount = 0;
    moodCounts.forEach((count: number, mood: number) => {
      if (count > maxCount) {
        maxCount = count;
        dominantMood = mood;
      }
    });

    // 根据主要心情返回不同的建议
    let response = '📊 今日心情分析\n\n';
    
    if (dominantMood === 3) {
      // 开心
      response += '🌟 太好了！今天你的心情状态非常积极，保持这种状态很重要。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 🎯 记录快乐时刻：把今天让你开心的事情详细记录下来，这些都是你的能量源泉。\n\n';
      response += '2. 🤝 分享正能量：和身边的朋友、家人分享你的好心情，快乐会加倍。\n\n';
      response += '3. 🎨 尝试新事物：心情好的时候是学习新技能、培养新爱好的最佳时机。\n\n';
      response += '4. 💪 保持运动：继续保持运动习惯，让身心都保持在最佳状态。\n\n';
      response += '5. 🌈 感恩练习：睡前写下三件让你感恩的事，巩固积极心态。';
    } else if (dominantMood === 2) {
      // 平淡
      response += '😌 今天的你处于平稳状态，这也是一种很好的心情哦。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 🎵 音乐疗愈：听一些轻松愉快的音乐，让平淡的一天多一些色彩。\n\n';
      response += '2. 🚶 户外散步：到附近公园走走，呼吸新鲜空气，感受自然的美好。\n\n';
      response += '3. 📚 阅读充电：读几页喜欢的书，或者看一部温馨的电影。\n\n';
      response += '4. 🎯 设定小目标：给自己设置一个小小的挑战，完成后会很有成就感。\n\n';
      response += '5. 👥 联系朋友：主动联系一位好友聊聊天，社交能带来意想不到的快乐。';
    } else if (dominantMood === 1) {
      // 低落
      response += '🫂 感受到你今天有些低落，这种情绪是正常的，给自己一些时间和空间。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 💙 接纳情绪：允许自己有低落的时候，这不代表你软弱，而是你很真实。\n\n';
      response += '2. 🌿 深呼吸练习：尝试做5分钟的深呼吸冥想，帮助身心放松。\n\n';
      response += '3. 🎨 创意表达：画画、写日记或做手工，把情绪转化为创作。\n\n';
      response += '4. 🌅 晒晒太阳：阳光能促进身体产生血清素，改善心情。\n\n';
      response += '5. 🤗 寻求支持：如果持续感到低落，不要犹豫向信任的人倾诉。';
    } else if (dominantMood === 4) {
      // 愤怒
      response += '😤 注意到你今天有些愤怒，这种情绪需要被正视和疏导。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 🥊 运动发泄：去跑步、打球或做其他剧烈运动，让身体释放负面能量。\n\n';
      response += '2. 📝 情绪日记：写下让你生气的事情和感受，帮助理清思绪。\n\n';
      response += '3. 🧘 冷静技巧：感到愤怒时，数到10再做反应，给情绪一个缓冲。\n\n';
      response += '4. 🎧 放松音乐：听一些舒缓的音乐，让心情慢慢平静下来。\n\n';
      response += '5. 💬 理性沟通：等情绪平复后，再去理性地解决引发愤怒的问题。';
    } else if (dominantMood === 5) {
      // 焦虑
      response += '😰 感觉到你今天有些焦虑，让我们一起来缓解这种不安的感觉。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 📋 列出担忧：把让你焦虑的事情写下来，具象化后就不那么可怕了。\n\n';
      response += '2. 🎯 分解任务：把大任务分解成小步骤，一次只专注完成一件事。\n\n';
      response += '3. 🧘 正念冥想：下载冥想APP，尝试10分钟的正念练习。\n\n';
      response += '4. 🚫 减少刺激：适当减少咖啡因摄入，避免睡前看手机。\n\n';
      response += '5. 💆 放松身体：做一些拉伸运动或泡个热水澡，身体放松了心也会放松。';
    } else {
      // 累
      response += '😫 看到你今天很累，身体和心灵都需要好好休息了。\n\n';
      response += '💡 给你的建议：\n\n';
      response += '1. 💤 优质睡眠：今晚早点休息，确保7-8小时的充足睡眠。\n\n';
      response += '2. 🛁 温水浴：睡前泡个热水澡，加几滴薰衣草精油，帮助放松。\n\n';
      response += '3. 🍎 营养补充：吃一些富含维生素B的食物，如香蕉、坚果。\n\n';
      response += '4. ⏸️ 学会拒绝：适当推掉不必要的社交和任务，给自己留白时间。\n\n';
      response += '5. 🧘 轻度运动：做一些温和的瑜伽或散步，不要完全不动。';
    }

    response += '\n\n✨ 记住：每一天的心情都在变化，明天又是崭新的一天！';
    
    return response;
  }

  /**
   * 构建分析提示词
   */
  private buildPrompt(records: MoodData[]): string {
    let prompt = '我今天记录了以下心情：\n\n';

    records.forEach((record: MoodData, index: number) => {
      const moodLabel = this.getMoodLabel(record.moodScore);
      const time = this.formatTime(record.timestamp);
      
      prompt += `${index + 1}. ${time} - ${moodLabel}\n`;
      prompt += `   活动：${record.activity}\n`;
      if (record.note) {
        prompt += `   备注：${record.note}\n`;
      }
      prompt += '\n';
    });

    prompt += '请作为一位专业的心理健康顾问，分析我今天的心情状态，并给出3-5条具体的、可操作的建议来改善我的心情。建议要温暖、积极、实用。';

    return prompt;
  }

  /**
   * 调用 Kimi API
   */
  private async callKimiAPI(userMessage: string): Promise<string> {
    return new Promise((resolve, reject) => {
      const httpRequest = http.createHttp();

      const systemMessage: APIMessage = {
        role: 'system',
        content: '你是一位温暖、专业的心理健康顾问，擅长分析情绪状态并给出积极实用的建议。你的回答要简洁、温暖、有针对性。'
      };

      const userMsg: APIMessage = {
        role: 'user',
        content: userMessage
      };

      const messages: APIMessage[] = [systemMessage, userMsg];

      const requestBody: APIRequestBody = {
        model: 'moonshot-v1-8k',
        messages: messages,
        temperature: 0.7
      };

      httpRequest.request(
        this.BASE_URL,
        {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${this.API_KEY}`
          },
          extraData: JSON.stringify(requestBody),
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 60000,
          readTimeout: 60000
        },
        (err, data) => {
          if (!err) {
            if (data.responseCode === 200) {
              try {
                const result = JSON.parse(data.result as string) as APIResponse;
                const content: string = result.choices[0].message.content;
                resolve(content);
              } catch (parseError) {
                console.error('[AIService] 解析响应失败:', parseError);
                reject(new Error('解析 AI 响应失败'));
              }
            } else {
              console.error('[AIService] API 返回错误:', data.responseCode);
              reject(new Error(`API 请求失败: ${data.responseCode}`));
            }
          } else {
            console.error('[AIService] 请求失败:', err);
            reject(new Error('网络请求失败'));
          }
          httpRequest.destroy();
        }
      );
    });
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

  /**
   * 格式化时间
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return `${hour}:${minute}`;
  }
}
