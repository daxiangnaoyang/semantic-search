# search-memory.ps1
# 单agent语义搜索脚本
# Semantic Search Skill v1.0.0

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$AgentId,

    [Parameter(Mandatory=$true)]
    [string]$Query,

    [int]$MaxResults = 10,
    [double]$MinScore = 0.5,
    [string]$After,
    [string]$Before,
    [string]$Pattern,
    [switch]$UseJson,
    [switch]$Verbose
)

$ErrorActionPreference = "Stop"

# 构建openclaw memory search命令
$args = @('memory', 'search', '--agent', $AgentId, '--query', $Query, '--max-results', $MaxResults, '--min-score', $MinScore)

if ($UseJson) {
    $args += '--json'
}

# 执行搜索
try {
    $output = & openclaw @args 2>&1

    if ($LASTEXITCODE -eq 0) {
        if ($UseJson) {
            $data = $output | ConvertFrom-Json
            return $data
        } else {
            return $output
        }
    } else {
        Write-Error "搜索失败: $output"
        return $null
    }
} catch {
    Write-Error "执行错误: $_"
    return $null
}
