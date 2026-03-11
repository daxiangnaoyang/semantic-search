# semantic-search.ps1
# 语义检索主入口脚本
# OpenClaw Semantic Search Skill v1.0.0

[CmdletBinding(DefaultParameterSetName='Search')]
param(
    [Parameter(ParameterSetName='Search', Position=0)]
    [string]$Query,

    [Parameter(ParameterSetName='Search')]
    [string]$Agents,

    [Parameter(ParameterSetName='Search')]
    [switch]$AllAgents,

    [Parameter(ParameterSetName='Search')]
    [int]$MaxResults = 10,

    [Parameter(ParameterSetName='Search')]
    [double]$MinScore = 0.5,

    [Parameter(ParameterSetName='Search')]
    [string]$After,

    [Parameter(ParameterSetName='Search')]
    [string]$Before,

    [Parameter(ParameterSetName='Search')]
    [string]$Pattern,

    [Parameter(ParameterSetName='Search')]
    [ValidateSet('text', 'json', 'markdown')]
    [string]$Format = 'text',

    [Parameter(ParameterSetName='Search')]
    [switch]$Highlight,

    [Parameter(ParameterSetName='Search')]
    [int]$ContextLines = 3,

    [Parameter(ParameterSetName='Index')]
    [switch]$Index,

    [Parameter(ParameterSetName='Status')]
    [switch]$Status,

    [Parameter(ParameterSetName='Index')]
    [Parameter(ParameterSetName='Status')]
    [string]$Agent,

    [Parameter(ParameterSetName='Index')]
    [switch]$Force,

    [Parameter(ParameterSetName='Search')]
    [switch]$CrossAgent,

    [Parameter(ParameterSetName='Search')]
    [switch]$Dedupe,

    [Parameter(ParameterSetName='Search')]
    [switch]$GroupByAgent
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$SkillDir = Split-Path -Parent $PSScriptRoot
$ConfigFile = Join-Path $SkillDir "config.json"

$DefaultConfig = @{
    defaultAgents  = @('dajia', 'manager', 'creator')
    maxResults     = 10
    minScore       = 0.6
    enableHighlight = $true
    contextLength  = 200
    cacheEnabled   = $true
    cacheTTL       = 3600
}

if (Test-Path $ConfigFile) {
    try {
        $UserConfig = Get-Content $ConfigFile -Raw | ConvertFrom-Json
        foreach ($prop in $UserConfig.PSObject.Properties) {
            $DefaultConfig[$prop.Name] = $prop.Value
        }
    } catch {
        Write-Warning "Config file load failed, using defaults"
    }
}

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

function Format-Result {
    param(
        [object]$Result,
        [string]$Format,
        [switch]$Highlight,
        [int]$Index
    )

    switch ($Format) {
        'json' {
            return $Result | ConvertTo-Json -Depth 10
        }
        'markdown' {
            $output = @()
            $output += "## [$Index] $($Result.file)"
            $output += ""
            $output += "**Relevance**: $($Result.score | Round -DecimalPlaces 2) | **Agent**: $($Result.agent)"
            $output += ""
            if ($Result.snippet) {
                $output += "### Summary"
                $output += ""
                $output += $Result.snippet
                $output += ""
            }
            if ($Result.context) {
                $output += "### Context"
                $output += ""
                $output += "````text"
                $output += $Result.context
                $output += "````"
                $output += ""
            }
            if ($Result.url) {
                $output += "**Link**: [$($Result.file)]($($Result.url))"
            }
            return $output -join "`n"
        }
        default {
            $output = "[$Index] Relevance: $($Result.score | Round -DecimalPlaces 2) - $($Result.agent)/$($Result.file)"
            if ($Result.snippet) {
                $snippetLines = $Result.snippet -split "`n"
                $previewLines = $snippetLines[0..([Math]::Min(2, $snippetLines.Count - 1))]
                $output += "`n   " + ($previewLines -join "`n   ")
            }
            return $output
        }
    }
}

function Search-SingleAgent {
    param(
        [string]$AgentId,
        [string]$Query,
        [int]$MaxResults,
        [double]$MinScore
    )

    try {
        $result = openclaw memory search --agent $AgentId --query $Query --max-results $MaxResults --min-score $MinScore --json 2>&1
        if ($LASTEXITCODE -eq 0) {
            $data = $result | ConvertFrom-Json
            if ($data.results -and $data.results.Count -gt 0) {
                return $data.results | ForEach-Object {
                    @{
                        agent   = $AgentId
                        file    = $_.file
                        score   = $_.score
                        snippet = $_.snippet
                        context = $_.context
                    }
                }
            }
        }
    } catch {
        Write-Warning "Search agent $AgentId failed: $_"
    }

    return @()
}

function Search-CrossAgents {
    param(
        [string[]]$AgentList,
        [string]$Query,
        [int]$MaxResults,
        [double]$MinScore,
        [switch]$Dedupe,
        [switch]$GroupByAgent
    )

    $allResults = @()
    $agentResults = @{}

    foreach ($agentId in $AgentList) {
        Write-ColorOutput "Searching $agentId..." "Cyan"
        $results = Search-SingleAgent -AgentId $agentId -Query $Query -MaxResults $MaxResults -MinScore $MinScore

        if ($results.Count -gt 0) {
            $agentResults[$agentId] = $results
            $allResults += $results
            Write-ColorOutput "   Found $($results.Count) results" "Green"
        }
    }

    if ($Dedupe) {
        $uniqueResults = @()
        $seen = @{}

        foreach ($result in $allResults | Sort-Object -Property score -Descending) {
            $key = "$($result.file)-$($result.snippet)"
            if (-not $seen.ContainsKey($key)) {
                $seen[$key] = $true
                $uniqueResults += $result
            }
        }
        $allResults = $uniqueResults
    }

    if ($GroupByAgent) {
        return $agentResults
    }

    return $allResults | Sort-Object -Property score -Descending | Select-Object -First $MaxResults
}

function Main {
    if ($Status) {
        Write-ColorOutput "Memory Search Index Status" "Cyan"
        Write-Host ""

        $agentsToCheck = if ($Agent) { @($Agent) } else { $DefaultConfig.defaultAgents }

        foreach ($agentId in $agentsToCheck) {
            Write-ColorOutput "Agent: $agentId" "Yellow"
            $statusResult = openclaw memory status --agent $agentId 2>&1
            $statusResult | Select-String -Pattern "Provider|Model|Indexed|Vector|FTS" | ForEach-Object {
                Write-Host "  $_" -ForegroundColor White
            }
            Write-Host ""
        }
        return
    }

    if ($Index) {
        Write-ColorOutput "Rebuilding Memory Index" "Cyan"
        Write-Host ""

        $agentsToIndex = if ($Agent) { @($Agent) } elseif ($AllAgents) {
            @('dajia', 'manager', 'creator', 'coder', 'writer', 'engineer', 'danao')
        } else {
            $DefaultConfig.defaultAgents
        }

        foreach ($agentId in $agentsToIndex) {
            Write-ColorOutput "Indexing $agentId..." "Yellow"
            $indexArgs = @('memory', 'index', '--agent', $agentId)
            if ($Force) { $indexArgs += '--force' }
            & openclaw @indexArgs 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-ColorOutput "Done" "Green"
            } else {
                Write-ColorOutput "Failed" "Red"
            }
        }
        return
    }

    if (-not $Query) {
        Write-ColorOutput "Please provide a search query" "Red"
        Write-Host ""
        Write-Host "Usage: semantic-search <query> [options]"
        Write-Host ""
        Write-Host "Examples:"
        Write-Host "  semantic-search 'OpenClaw config'"
        Write-Host "  semantic-search 'DeepSeek' --all-agents"
        Write-Host "  semantic-search 'Gateway issue' --agents dajia,manager"
        return
    }

    Write-ColorOutput "Semantic Search: $Query" "Cyan"
    Write-Host ""

    $agentList = if ($AllAgents) {
        @('dajia', 'manager', 'creator', 'coder', 'writer', 'engineer', 'danao')
    } elseif ($Agents) {
        $Agents -split ','
    } else {
        $DefaultConfig.defaultAgents
    }

    if ($CrossAgent -or $AllAgents -or ($agentList.Count -gt 1)) {
        $results = Search-CrossAgents -AgentList $agentList -Query $Query -MaxResults $MaxResults -MinScore $MinScore -Dedupe:$Dedupe -GroupByAgent:$GroupByAgent

        if ($GroupByAgent -and $results -is [hashtable]) {
            $idx = 1
            foreach ($agentId in $results.Keys) {
                Write-ColorOutput "`n$agentId ($($results[$agentId].Count) results)" "Yellow"
                foreach ($result in $results[$agentId]) {
                    Write-Host (Format-Result -Result $result -Format $Format -Highlight:$Highlight -Index $idx)
                    Write-Host ""
                    $idx++
                }
            }
        } else {
            Write-ColorOutput "Found $($results.Count) relevant results`n" "Green"
            $idx = 1
            foreach ($result in $results) {
                Write-Host (Format-Result -Result $result -Format $Format -Highlight:$Highlight -Index $idx)
                Write-Host ""
                $idx++
            }
        }
    } else {
        $targetAgent = if ($Agent) { $Agent } else { $agentList[0] }
        Write-ColorOutput "Searching $targetAgent..." "Yellow"

        $results = Search-SingleAgent -AgentId $targetAgent -Query $Query -MaxResults $MaxResults -MinScore $MinScore

        if ($results.Count -gt 0) {
            Write-ColorOutput "Found $($results.Count) relevant results`n" "Green"
            $idx = 1
            foreach ($result in $results) {
                Write-Host (Format-Result -Result $result -Format $Format -Highlight:$Highlight -Index $idx)
                Write-Host ""
                $idx++
            }
        } else {
            Write-ColorOutput "No results found" "Yellow"
            Write-Host ""
            Write-Host "Tips:"
            Write-Host "  • Try different keywords"
            Write-Host "  • Use --all-agents to search all agents"
            Write-Host "  • Run 'semantic-search --index' to rebuild index"
        }
    }
}

Main
