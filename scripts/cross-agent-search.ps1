# cross-agent-search.ps1
# 跨Agent语义搜索脚本
# Semantic Search Skill v1.0.0

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Query,

    [string[]]$AgentList = @('dajia', 'manager', 'creator', 'coder', 'writer', 'engineer', 'danao'),
    [int]$MaxResults = 10,
    [double]$MinScore = 0.5,
    [switch]$Dedupe,
    [switch]$GroupByAgent,
    [switch]$Verbose
)

$ErrorActionPreference = "Stop"

function Get-AvailableAgents {
    # 获取所有可用的agent
    $agentDirs = Get-ChildItem -Path "$env:USERPROFILE\.openclaw\agents" -Directory
    return $agentDirs.Name
}

function Search-Agent {
    param(
        [string]$AgentId,
        [string]$Query,
        [int]$MaxResults,
        [double]$MinScore
    )

    try {
        $result = & openclaw memory search --agent $AgentId --query $Query --max-results $MaxResults --min-score $MinScore --json 2>&1

        if ($LASTEXITCODE -eq 0) {
            $data = $result | ConvertFrom-Json
            if ($data.results -and $data.results.Count -gt 0) {
                return @{
                    Agent   = $AgentId
                    Results = $data.results
                }
            }
        }
    } catch {
        if ($Verbose) {
            Write-Warning "搜索 $AgentId 失败: $_"
        }
    }

    return $null
}

function Remove-DuplicateResults {
    param([array]$AllResults)

    $unique = @()
    $seen = @{}

    foreach ($result in $AllResults | Sort-Object -Property score -Descending) {
        # 使用文件名和snippet创建唯一键
        $key = "$($result.file)-$($result.snippet.Substring(0, [Math]::Min(50, $result.snippet.Length)))"

        if (-not $seen.ContainsKey($key)) {
            $seen[$key] = $true
            $unique += $result
        }
    }

    return $unique
}

function Merge-Results {
    param(
        [hashtable[]]$AgentResults,
        [int]$MaxResults,
        [switch]$Dedupe,
        [switch]$GroupByAgent
    )

    $allResults = @()

    foreach ($agentResult in $AgentResults) {
        if ($agentResult -and $agentResult.Results) {
            foreach ($result in $agentResult.Results) {
                $allResults += @{
                    Agent   = $agentResult.Agent
                    File    = $result.file
                    Score   = $result.score
                    Snippet = $result.snippet
                    Context = $result.context
                }
            }
        }
    }

    if ($Dedupe) {
        $allResults = Remove-DuplicateResults -AllResults $allResults
    }

    # 按score排序并限制数量
    return $allResults | Sort-Object -Property score -Descending | Select-Object -First $MaxResults
}

# 主逻辑
Write-Host "🔍 跨Agent语义搜索" -ForegroundColor Cyan
Write-Host "查询: $Query" -ForegroundColor White
Write-Host ""

# 获取可用的agents
$availableAgents = Get-AvailableAgents
$targetAgents = $AgentList | Where-Object { $_ -in $availableAgents }

if ($targetAgents.Count -eq 0) {
    Write-Host "❌ 未找到可用的agent" -ForegroundColor Red
    return
}

Write-Host "搜索 $($targetAgents.Count) 个agent..." -ForegroundColor Yellow
Write-Host ""

$agentResults = @()
$totalResults = 0

foreach ($agentId in $targetAgents) {
    Write-Host "  📁 $agentId..." -ForegroundColor Cyan -NoNewline

    $result = Search-Agent -AgentId $agentId -Query $Query -MaxResults $MaxResults -MinScore $MinScore

    if ($result -and $result.Results.Count -gt 0) {
        Write-Host " 找到 $($result.Results.Count) 个结果" -ForegroundColor Green
        $agentResults += $result
        $totalResults += $result.Results.Count
    } else {
        Write-Host " 无结果" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "总计: $totalResults 个结果" -ForegroundColor White
Write-Host ""

if ($totalResults -eq 0) {
    Write-Host "💡 提示:" -ForegroundColor Yellow
    Write-Host "  • 尝试使用不同的关键词"
    Write-Host "  • 降低 --min-score 阈值"
    Write-Host "  • 检查agent的memory目录是否有文件"
    return
}

# 合并结果
$finalResults = Merge-Results -AgentResults $agentResults -MaxResults $MaxResults -Dedupe:$Dedupe -GroupByAgent:$GroupByAgent

if ($GroupByAgent) {
    # 按agent分组显示
    foreach ($agentResult in $agentResults) {
        Write-Host "`n=== $($agentResult.Agent) ===" -ForegroundColor Yellow
        foreach ($result in $agentResult.Results | Select-Object -First $MaxResults) {
            Write-Host "`n[$($result.score)] $($result.file)" -ForegroundColor White
            Write-Host "$($result.snippet)" -ForegroundColor Gray
        }
    }
} else {
    # 聚合显示
    Write-Host "=== 最相关结果 ===" -ForegroundColor Yellow
    $idx = 1
    foreach ($result in $finalResults) {
        Write-Host "`n[$idx] $($result.Agent)/$($result.File)" -ForegroundColor White
        Write-Host "    相关性: $($result.score)" -ForegroundColor Cyan
        Write-Host "    $($result.Snippet)" -ForegroundColor Gray
        $idx++
    }
}
