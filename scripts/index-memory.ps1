# index-memory.ps1
# 索引管理脚本
# Semantic Search Skill v1.0.0

[CmdletBinding()]
param(
    [string]$AgentId,
    [switch]$Force,
    [switch]$Verbose,
    [switch]$Status
)

$ErrorActionPreference = "Stop"

function Show-IndexStatus {
    param([string]$AgentId)

    if ($AgentId) {
        $status = & openclaw memory status --agent $AgentId 2>&1
    } else {
        $status = & openclaw memory status 2>&1
    }

    # 解析并美化输出
    Write-Host "📊 索引状态" -ForegroundColor Cyan
    Write-Host ""

    $status | Select-String -Pattern "Agent|Provider|Model|Indexed|Vector|FTS|Dirty|Store|Workspace|Issues" | ForEach-Object {
        $line = $_.ToString()
        if ($line -match 'Agent:\s+(\S+)') {
            Write-Host "`n🤖 $($matches[1])" -ForegroundColor Yellow
        } elseif ($line -match 'Indexed:\s+(\d+)/(\d+)') {
            $indexed = $matches[1]
            $total = $matches[2]
            $percent = if ([int]$total -gt 0) { [math]::Round(([int]$indexed / [int]$total) * 100) } else { 0 }
            Write-Host "  索引: $indexed / $total ($percent%)" -ForegroundColor White
        } elseif ($line -match 'Vector:\s+(\S+)') {
            $vectorStatus = $matches[1]
            $color = if ($vectorStatus -eq 'unknown') { 'Red' } elseif ($vectorStatus -eq 'ready') { 'Green' } else { 'Yellow' }
            Write-Host "  向量: $vectorStatus" -ForegroundColor $color
        } elseif ($line -match 'FTS:\s+(\S+)') {
            $ftsStatus = $matches[1]
            $color = if ($ftsStatus -eq 'ready') { 'Green' } else { 'Red' }
            Write-Host "  全文搜索: $ftsStatus" -ForegroundColor $color
        } elseif ($line -match 'Provider:\s+(.+?)\s+\(requested') {
            Write-Host "  提供者: $($matches[1])" -ForegroundColor White
        } elseif ($line -match 'Model:\s+(\S+)') {
            Write-Host "  模型: $($matches[1])" -ForegroundColor White
        }
    }
}

function Update-Index {
    param(
        [string]$AgentId,
        [switch]$Force
    )

    $args = @('memory', 'index')
    if ($AgentId) {
        $args += '--agent', $AgentId
    }
    if ($Force) {
        $args += '--force'
    }

    Write-Host "🔄 重建索引..." -ForegroundColor Cyan
    if ($Force) {
        Write-Host "   模式: 强制重建" -ForegroundColor Yellow
    }

    $result = & openclaw @args 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ 索引更新成功" -ForegroundColor Green

        # 显示更新后的状态
        if ($AgentId) {
            Show-IndexStatus -AgentId $AgentId
        }
    } else {
        Write-Host "❌ 索引更新失败" -ForegroundColor Red
        Write-Host $result -ForegroundColor DarkRed
    }
}

# 主逻辑
if ($Status) {
    Show-IndexStatus -AgentId $AgentId
} else {
    Update-Index -AgentId $AgentId -Force:$Force
}
