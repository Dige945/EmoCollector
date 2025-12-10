# EmoCollector (MoodTracker)

面向 HarmonyOS Stage Model 的心情记录应用，支持本地离线存储、拍照、日历/趋势统计和 Kimi AI 分析，默认中文界面。

## 功能特性
- 心情记录：6 种心情 (低落/平淡/开心/愤怒/焦虑/累) + 活动标签 + 备注 + 拍照。
- 历史视图：按日期分组的卡片，显示每日主导心情，支持展开详情与侧滑删除。
- 日历视图：当月日历标记每天的主导心情颜色/emoji，点击可查看当日记录。
- 统计视图：近 7 日心情趋势折线图（分值：开心100、平淡70、累40、其余20），含图例。
- AI 分析：调用 Kimi `moonshot-v1-8k` 接口分析「今日记录」，无网/失败自动切换本地模拟建议；若今天没有记录则禁用入口。
- 数据持久化：`@ohos.data.relationalStore` RdbStore，自动建表并升级 `photo_path` 列。

## 技术栈
- ArkTS + ArkUI (Stage Model / EntryAbility)
- 数据库：`@ohos.data.relationalStore`
- 相机：`@ohos.multimedia.cameraPicker` + `@ohos.multimedia.camera`
- 网络：`@ohos.net.http`
- 架构：轻量 MVVM（数据 `model`，服务 `service`，页面与组件在 `view/pages`）

## 目录速览
```
entry/src/main/ets/
  pages/Index.ets              // Tab 主页面 (记录/历史/统计)
  view/MoodInputComponent.ets  // 记录入口：心情按钮、活动标签、备注、拍照、AI 按钮
  view/HistoryListComponent.ets// 按日分组的历史卡片，支持侧滑删除
  view/CalendarComponent.ets   // 日历视图，主导心情标记与点击查看
  view/StatChartComponent.ets  // 近7日折线图 + 图例
  model/MoodData.ets           // 心情实体 (id/moodScore/activity/note/timestamp/photoPath)
  model/DBManager.ets          // RdbStore 初始化、建表、CRUD、按日/统计查询
  service/AIService.ets        // Kimi API 调用 + 本地离线建议
module.json5                   // 权限 (CAMERA, INTERNET) 与入口声明
```

## 数据模型与评分
- `moodScore`: 1=低落, 2=平淡, 3=开心, 4=愤怒, 5=焦虑, 6=累
- 7 日趋势分值映射：开心100，平淡70，累40，其余 (低落/愤怒/焦虑) 20
- 表结构 `mood_records`：`id (pk)` | `mood_score` | `activity` | `note` | `timestamp` | `photo_path`
- 升级：启动时尝试 `ALTER TABLE ... ADD COLUMN photo_path`（重复报错会忽略）

## AI 分析配置 (Kimi)
文件：`entry/src/main/ets/service/AIService.ets`
1) 将 `API_KEY` 替换为你自己的 Kimi 密钥。
2) 按需调整 `BASE_URL`/`model`/`temperature`。
3) 隐私建议：不要将真实密钥提交到版本库，可改为读取本地配置或环境变量。
4) 离线兜底：网络失败时自动返回基于主导心情的本地模拟文案。

## 构建与运行
- 环境：DevEco Studio (HarmonyOS Next / ArkTS)，确保 SDK、签名配置可用。
- 依赖由 `oh-package.json5` / `oh-package-lock.json5` 管理，无需手动安装。
- 运行：在 DevEco Studio 选择 `entry` 模块，连接模拟器/真机，点击 Run 即可。
- 命令行 (可选)：`hvigorw assembleDebug`。

## 权限
在 `module.json5` 已声明：
- `ohos.permission.CAMERA`（拍照）；`when: inuse`
- `ohos.permission.INTERNET`（AI 调用）
首次运行请允许相关权限，否则拍照/联网会失败。

## 使用指引
1) 打开“记录”页，选择心情与活动，可填写备注，必要时点击“拍照”补充图片，点击“保存心情”。
2) “AI 分析”按钮仅在当日已有记录时可用；点击后调用 Kimi，失败则回退本地建议。
3) “历史”页查看按日分组记录，点击卡片展开详情，侧滑可删除单条记录。
4) “统计”页查看日历标记及近 7 日趋势；点击日历日期可弹窗查看当天记录。

## 测试
- 示例用例位于 `entry/ohosTest` 与 `entry/test`；需按需补充并在 DevEco Studio 中运行。

## 已知限制
- API Key 需手动配置；未做环境变量读取。
- 本地模拟建议基于主导心情的预设文本，未做个性化学习。
- 照片仅保存路径，未做文件持久化/清理策略；请确保相机权限与存储可写。
