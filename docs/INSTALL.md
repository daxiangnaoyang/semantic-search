# Semantic Search Skill - 快速安装指南

## 安装步骤

### 步骤1: 验证安装
```bash
# 检查skill文件是否存在
ls -la ~/.openclaw/skills/semantic-search/

# 应该看到以下文件：
# - SKILL.md
# - skill.json
# - README.md
# - scripts/semantic-search.ps1
# - semantic-search.bat
```

### 步骤2: 测试基本功能
```bash
cd ~/.openclaw/skills/semantic-search

# 查看索引状态
powershell -ExecutionPolicy Bypass -File scripts/semantic-search.ps1 --status

# 重建索引
powershell -ExecutionPolicy Bypass -File scripts/semantic-search.ps1 --index --force
```

### 步骤3: 测试搜索
```bash
# 基本搜索
powershell -ExecutionPolicy Bypass -File scripts/semantic-search.ps1 "查询关键词"

# 跨agent搜索
powershell -ExecutionPolicy Bypass -File scripts/semantic-search.ps1 "查询关键词" --all-agents
```

## 可选配置

### 1. 创建全局别名（可选）
将以下内容添加到PowerShell profile：

```powershell
# 添加到 $PROFILE
function Invoke-SemanticSearch {
    param([string]$Query, [hashtable]$Options)
    $scriptPath = "$env:USERPROFILE\.openclaw\skills\semantic-search\scripts\semantic-search.ps1"
    & powershell -ExecutionPolicy Bypass -File $scriptPath $Query @Options
}

Set-Alias -Name ssearch -Value Invoke-SemanticSearch
```

然后可以使用：
```bash
ssearch "查询关键词"
```

### 2. 配置默认参数
编辑 `~/.openclaw/skills/semantic-search/config.json`：

```json
{
  "defaultAgents": ["dajia", "manager", "creator"],
  "maxResults": 20,
  "minScore": 0.7,
  "enableHighlight": true
}
```

## 集成到OpenClaw

### 方法1: 通过ClawHub安装（推荐）
```bash
npx clawhub install semantic-search
```

### 方法2: 手动注册
编辑 `~/.openclaw/openclaw.json`，添加skill引用（如果需要）

## 使用示例

### 日常使用
```bash
# 查找配置信息
semantic-search "DeepSeek配置"

# 查找历史讨论
semantic-search "Gateway超时问题" --all-agents

# 查找文档
semantic-search "AI新闻日报" --pattern "ai-news-daily"

# JSON输出供程序处理
semantic-search "重要决策" --format json > results.json
```

### 定时任务
创建定时搜索任务：

```bash
# 添加到cron或任务计划程序
# 每小时搜索最新内容
semantic-search "紧急问题" --after -1h --format json | process-results
```

### 与其他工具集成
```bash
# 发送到飞书
semantic-search "重要通知" --format json | send-to-feishu

# 生成报告
semantic-search "本周工作" --after -7d --format markdown > weekly-report.md
```

## 故障排除

### 问题1: 命令未找到
**错误**: `semantic-search: command not found`

**解决**:
```bash
# 使用完整路径
powershell -ExecutionPolicy Bypass -File ~/.openclaw/skills/semantic-search/scripts/semantic-search.ps1

# 或添加到PATH
export PATH="$PATH:$HOME/.openclaw/skills/semantic-search"
```

### 问题2: PowerShell执行策略错误
**错误**: `无法加载文件，因为在此系统上禁止运行脚本`

**解决**:
```bash
# 临时允许
powershell -ExecutionPolicy Bypass -File script.ps1

# 或永久允许（需要管理员权限）
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### 问题3: 搜索无结果
**原因**: 索引未建立或embedding模型未配置

**解决**:
```bash
# 1. 重建索引
semantic-search --index --force

# 2. 检查索引状态
semantic-search --status

# 3. 如果显示"Vector: unknown"，需要配置embedding模型
```

## 卸载

```bash
# 删除skill目录
rm -rf ~/.openclaw/skills/semantic-search

# 如果创建了别名，从profile中删除
# 编辑 $PROFILE 并删除相关行
```

## 更新

```bash
# 如果通过ClawHub安装
npx clawhub update semantic-search

# 手动安装：重新下载或git pull
cd ~/.openclaw/skills/semantic-search
git pull origin main
```

## 支持

- 文档: 查看 SKILL.md 和 README.md
- 问题反馈: 提交issue到项目仓库
- 测试状态: 查看 docs/TESTING.md
