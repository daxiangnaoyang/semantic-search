---
name: semantic-search
description: 语义检索skill，提供跨agent的智能记忆搜索功能。支持语义向量搜索、关键词搜索、跨agent聚合搜索、结果相关性排序、智能过滤和结果摘要。适用于查找历史对话、文档记忆、知识库内容等场景。
version: 1.0.0
tags:
  - search
  - memory
  - semantic
  - retrieval
  - knowledge-base
  - cross-agent
author: OpenClaw Community
license: MIT
---

# Semantic Search Skill

为OpenClaw提供强大的语义检索能力，支持跨多个agent的智能记忆搜索。

## 核心功能

### 1. 语义向量搜索
- 基于embedding模型的语义相似度搜索
- 自动识别查询意图，返回相关内容
- 支持中英文混合查询

### 2. 关键词全文搜索
- 快速关键词匹配
- 正则表达式支持
- 大小写敏感/不敏感选项

### 3. 跨Agent搜索
- 同时搜索多个agent的记忆
- 结果按相关性聚合排序
- 去重和冲突解决

### 4. 智能过滤
- 按日期范围过滤
- 按文件类型过滤
- 按agent过滤
- 按相关性分数过滤

### 5. 结果增强
- 相关性高亮显示
- 上下文片段预览
- 自动生成摘要
- 来源追踪

---

## 使用场景

### 场景1: 查找历史讨论
```bash
# 查找关于"OpenClaw配置"的所有讨论
semantic-search "OpenClaw配置"

# 查找特定日期范围的内容
semantic-search "Gateway超时" --after "2026-03-01" --before "2026-03-10"
```

### 场景2: 跨Agent知识检索
```bash
# 在所有agent中搜索"DeepSeek配置"
semantic-search "DeepSeek配置" --all-agents

# 在特定agent中搜索
semantic-search "飞书集成" --agents dajia,manager
```

### 场景3: 文档和报告查找
```bash
# 查找AI新闻日报
semantic-search "AI新闻" --pattern "ai-news-daily"

# 查找安全报告
semantic-search "ClawSec" --pattern "clawsec.*report"
```

### 场景4: 问题解决方案检索
```bash
# 查找之前的解决方案
semantic-search "如何解决Gateway重启超时"

# 查找错误处理经验
semantic-search "No session found" --all-agents
```

---

## 安装

### 通过ClawHub安装（推荐）
```bash
npx clawhub install semantic-search
```

### 手动安装
```bash
# 1. 克隆或下载skill到本地
git clone https://github.com/your-repo/semantic-search.git ~/.openclaw/skills/semantic-search

# 2. 验证安装
openclaw skills list | grep semantic-search
```

---

## 配置

### 基本配置
skill会自动读取以下配置：
- `~/.openclaw/openclaw.json` - OpenClaw主配置
- `~/.openclaw/agents/*/memory/` - 各agent的记忆目录

### 可选配置
在`~/.openclaw/skills/semantic-search/config.json`中自定义：

```json
{
  "defaultAgents": ["dajia", "manager", "creator"],
  "maxResults": 10,
  "minScore": 0.6,
  "enableHighlight": true,
  "contextLength": 200
}
```

---

## 命令参考

### 语义搜索
```bash
semantic-search <query> [options]

选项:
  --query <text>          搜索查询（也可以直接作为位置参数）
  --agents <list>         指定agent列表，逗号分隔
  --all-agents            搜索所有agent
  --max-results <n>       最大返回结果数（默认: 10）
  --min-score <n>         最小相关性分数（0-1，默认: 0.5）
  --after <date>          开始日期（YYYY-MM-DD）
  --before <date>         结束日期（YYYY-MM-DD）
  --pattern <regex>       文件名模式过滤
  --format <format>       输出格式：text, json, markdown（默认: text）
  --highlight             高亮匹配内容
  --context <n>           显示上下文行数（默认: 3）
  --verbose               显示详细输出
```

### 索引管理
```bash
# 重建索引
semantic-search index [--agent <id>] [--force]

# 查看索引状态
semantic-search status [--agent <id>] [--json]
```

### 跨Agent搜索
```bash
# 搜索所有agent并聚合结果
semantic-search cross-agent <query> [options]

# 自动去重
semantic-search cross-agent <query> --dedupe

# 按agent分组显示
semantic-search cross-agent <query> --group-by-agent
```

---

## 示例用法

### 示例1: 查找配置问题
```bash
semantic-search "DeepSeek API配置" --all-agents --max-results 5
```

输出：
```
🔍 语义检索结果 (5个匹配)

[1] 相关性: 0.92 - dajia/memory/2026-03-11.md
   DeepSeek作为备用LLM提供商，配置在openclaw.json中：
   "deepseek": {
     "baseUrl": "https://api.deepseek.com",
     "apiKey": "YOUR_API_KEY_HERE",
     "models": [{"id": "deepseek-chat", "name": "DeepSeek-V3"}]
   }

[2] 相关性: 0.85 - manager/memory/2026-03-10.md
   Gateway成功切换到DeepSeek-V3作为备用模型...
```

### 示例2: 查找错误解决方案
```bash
semantic-search "No session found" --all-agents --highlight
```

### 示例3: 日期范围搜索
```bash
semantic-search "AI新闻日报" --after "2026-03-01" --before "2026-03-11"
```

### 示例4: JSON输出供程序处理
```bash
semantic-search "Gateway配置" --format json --max-results 20 > results.json
```

---

## 技术实现

### 核心脚本
- `scripts/search-memory.ps1` - 主要搜索逻辑
- `scripts/index-memory.ps1` - 索引管理
- `scripts/cross-agent-search.ps1` - 跨agent搜索

### 搜索流程
1. **查询分析**: 提取关键词和语义
2. **索引查询**: 调用OpenClaw memory search API
3. **结果处理**: 过滤、排序、去重
4. **格式化输出**: 按指定格式返回

### 性能优化
- 缓存常用查询
- 并行搜索多个agent
- 增量索引更新
- 结果分页

---

## 高级功能

### 1. 查询优化
自动优化查询语句：
- 同义词扩展
- 拼写纠正
- 语义重写

### 2. 结果聚合
跨agent搜索时：
- 自动去重（相似内容合并）
- 冲突解决（时间戳优先）
- 来源标记

### 3. 摘要生成
为搜索结果自动生成摘要：
- 提取关键信息
- 保持上下文完整性
- 多级摘要（简短/详细）

### 4. 相关性反馈
学习用户偏好：
- 记录点击行为
- 调整排序权重
- 个性化推荐

---

## 故障排除

### 问题1: 搜索无结果
```bash
# 检查索引状态
semantic-search status

# 重建索引
semantic-search index --force
```

### 问题2: 向量搜索不可用
```
Provider: none (requested: auto)
Model: none
Vector: unknown
```

**解决方案**: 配置embedding模型
```bash
# 编辑 ~/.openclaw/openclaw.json
# 添加memorySearch配置
```

### 问题3: 性能慢
- 减少搜索的agent数量
- 使用日期范围过滤
- 降低max-results数量
- 启用缓存

---

## 集成其他工具

### 与Feishu集成
发送搜索结果到飞书：
```bash
semantic-search "重要决策" --format json | \
  send-to-feishu --channel main
```

### 与定时任务集成
定期搜索并通知：
```bash
# 添加到cron
0 */4 * * * semantic-search "紧急问题" --all-agents --after -4h | notify-if-results
```

---

## 路线图

### v1.1 (计划中)
- [ ] 支持更多文件格式（PDF, DOCX）
- [ ] 图像内容OCR搜索
- [ ] 语音转文字搜索
- [ ] 多语言支持扩展

### v2.0 (未来)
- [ ] 机器学习排序优化
- [ ] 用户行为分析
- [ ] 自动标签生成
- [ ] 知识图谱构建

---

## 贡献

欢迎贡献！请查看 [CONTRIBUTING.md](docs/CONTRIBUTING.md) 了解详情。

## 许可证

MIT License - 详见 [LICENSE](LICENSE)

---

**让记忆触手可及！** 🧠✨
