if (-not (Get-Command Invoke-Hook -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$hooks = (Resolve-Path (Join-Path $PSScriptRoot '..\..\.claude\hooks')).Path
$subject = Join-Path $hooks 'session-start.ps1'
$distRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

$ordinaryKnowledgeRequirements = @(
    'non-trivial change—including an ordinary feature/fix naming neither a skill nor path',
    'locate task areas',
    'select relevant scoped wiki, map, skill, or example entries',
    'exclude irrelevant/nonapplicable ones',
    'read bodies/references on demand',
    'Investigate conflicting applicable claims',
    'recheck decisive correctness-material evidence.',
    'only correctness-material gaps from unresolved drafts, opposing scopes, or stale, missing, or inaccessible evidence',
    'Name material evidence and run repository-evidenced verification.',
    'Do not preload the wiki',
    'depend on a hook.'
)

function Get-OrdinaryKnowledgeRoutingOmissions([string]$Text) {
    @($ordinaryKnowledgeRequirements | Where-Object {
        $Text.IndexOf($_, [StringComparison]::Ordinal) -lt 0
    })
}

function Invoke-SessionStartAt($root, $json) {
    Push-Location $root
    try { Invoke-Hook (Copy-HookInto $subject $root) $json } finally { Pop-Location }
}

function New-WikiRoot([int]$count) {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('session-wiki-' + [guid]::NewGuid())
    New-Item -ItemType Directory -Force (Join-Path $root 'docs/wiki') | Out-Null
    if ($count -ge 0) {
        $entries = 1..$count | ForEach-Object { "- [gotcha] [entry-$_](./entry-$_.md) — fact $_" }
        [IO.File]::WriteAllText(
            (Join-Path $root 'docs/wiki/INDEX.md'),
            "# Team Wiki Index`n$($entries -join "`n")",
            [Text.UTF8Encoding]::new($false))
    }
    $root
}

$claude = '{"hook_event_name":"SessionStart"}'
$copilot = '{"timestamp":1}'
Reset-Tests

It 'writes a parseable ISO-8601 UTC liveness record' {
    $root = New-WikiRoot -1
    try {
        $result = Invoke-SessionStartAt $root $claude
        $record = Join-Path $root '.claude/.state/last-session-start'
        Assert ($result.Exit -eq 0) 'hook crashed'
        Assert (Test-Path -LiteralPath $record) 'liveness record absent'
        $stamp = [IO.File]::ReadAllText($record)
        $parsed = [datetimeoffset]::MinValue
        $valid = [datetimeoffset]::TryParse($stamp, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$parsed)
        Assert $valid "not parseable ISO-8601: $stamp"
        Assert ($stamp -match '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$') "not ISO-8601 UTC: $stamp"
        Assert ($parsed.Offset -eq [TimeSpan]::Zero) "not UTC: $stamp"
    } finally { Remove-Item -Recurse -Force $root }
}

It 'soft-fails when the liveness path is unwritable' {
    $root = New-WikiRoot -1
    try {
        New-Item -ItemType Directory -Force (Join-Path $root '.claude') | Out-Null
        [IO.File]::WriteAllText((Join-Path $root '.claude/.state'), 'path collision', [Text.UTF8Encoding]::new($false))
        $result = Invoke-SessionStartAt $root $claude
        Assert ($result.Exit -eq 0) "hook failed: $($result.Err)"
        Assert ($result.Out -match '## Session preload') 'normal preload output absent'
    } finally { Remove-Item -Recurse -Force $root }
}

It 'small index is inlined' {
    $root = New-WikiRoot 2
    try { Assert ((Invoke-SessionStartAt $root $claude).Out -match 'entry-2') 'small index absent' }
    finally { Remove-Item -Recurse -Force $root }
}

# Every valid index line holds an em dash and the shipped INDEX.md has no BOM. Windows PowerShell 5.1 reads a BOM-less
# file as ANSI unless told it is UTF-8, so the entry reached the host as "a-circumflex, euro sign, ..." text.
It 'a BOM-less UTF-8 index entry reaches the host as written' {
    $root = New-WikiRoot -1
    try {
        $entry = "- [gotcha] [alpha](./alpha.md) $([char]0x2014) R$([char]0xE9)sum$([char]0xE9)"
        [IO.File]::WriteAllText((Join-Path $root 'docs/wiki/INDEX.md'), "# Team Wiki Index`n$entry`n", [Text.UTF8Encoding]::new($false))
        $result = Invoke-SessionStartAt $root $claude
        Assert ($result.Exit -eq 0) "hook failed: $($result.Err)"
        Assert ($result.Out.Contains($entry)) "the index entry was altered on the way to the host: $($result.Out)"
    } finally { Remove-Item -Recurse -Force $root }
}

It 'index above the inline threshold is summarized' {
    $root = New-WikiRoot 31
    try {
        $result = Invoke-SessionStartAt $root $claude
        Assert ($result.Out -match '31 wiki entries — read docs/wiki/INDEX.md') 'summary absent'
        Assert ($result.Out -notmatch 'entry-31') 'large index leaked'
    } finally { Remove-Item -Recurse -Force $root }
}

It 'ordinary feature/fix knowledge routing remains scoped, on-demand, and hook-independent' {
    # The carrier is the only copy of the routing rules; AGENTS.md no longer mirrors them.
    $carriers = @('.github/instructions/framework-rules.instructions.md')
    foreach ($relative in $carriers) {
        $path = Join-Path $distRoot ($relative -replace '/', [IO.Path]::DirectorySeparatorChar)
        Assert (Test-Path -LiteralPath $path -PathType Leaf) "knowledge carrier missing: $relative"
        $omissions = @(Get-OrdinaryKnowledgeRoutingOmissions ([IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)))
        Assert ($omissions.Count -eq 0) "$relative omits: $($omissions -join '; ')"
    }

    $canonicalPath = Join-Path $distRoot '.github/instructions/framework-rules.instructions.md'
    $canonical = [IO.File]::ReadAllText($canonicalPath, [Text.Encoding]::UTF8)
    foreach ($required in $ordinaryKnowledgeRequirements) {
        $hostile = $canonical.Replace($required, '<removed>')
        Assert ($hostile -cne $canonical) "hostile mutation did not remove '$required'"
        $omissions = @(Get-OrdinaryKnowledgeRoutingOmissions $hostile)
        Assert ($omissions -contains $required) "hostile mutation escaped: $required"
    }
}

It 'missing index is silent' {
    $root = New-WikiRoot -1
    try {
        $missingResult = Invoke-SessionStartAt $root $claude
        Assert ($missingResult.Out -notmatch 'entry-|wiki entries|Team Wiki Index') "wiki output present: [$($missingResult.Out)]"
    }
    finally { Remove-Item -Recurse -Force $root }
}

It 'Copilot JSON contains a small wiki in both additionalContext shapes' {
    $root = New-WikiRoot 2
    try {
        $json = (Invoke-SessionStartAt $root $copilot).Out | ConvertFrom-Json
        Assert ($json.additionalContext -match 'entry-2') 'top-level missing'
        Assert ($json.hookSpecificOutput.additionalContext -match 'entry-2') 'wrapped missing'
    } finally { Remove-Item -Recurse -Force $root }
}

# PowerShell's location need not be the repository: in a sandbox on a host without filesystem enumeration it may
# start at the drive root. The hook finds the repository from its own path, so with the location elsewhere it
# writes both records into the repository and emits, on each surface, the preload it emits from the repository.
function New-FullRoot {
    $root = New-WikiRoot 2
    $files = [ordered]@{
        'AGENTS.md' = "# Fixture`nBOOTSTRAP_PENDING`n"
        'CLAUDE.md' = "@AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n"
        '.github/instructions/framework-rules.instructions.md' = "# Verification Rules`n"
        'framework-ownership.json' = '{"paths":[{"path":"scripts/x.ps1","ownership":"framework-owned/overwritten"}]}'
        'tests/run.ps1' = "'x'`n"
        '.claude/framework-version.json' = '{"version":"9.9.9"}'
        'TECH_DEBT.md' = "- tests/run.ps1 is slow`n"
        'SECURITY_FINDINGS.md' = "| ID | Severity | Status | Found | Due | Issue |`n|---|---|---|---|---|---|`n| SF-1 | High | Open | 2026-01-01 | 2099-01-01 | x |`n"
    }
    foreach ($name in $files.Keys) {
        $path = Join-Path $root $name
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
        [IO.File]::WriteAllText($path, $files[$name], [Text.UTF8Encoding]::new($false))
    }
    git -C $root init -q 2>$null
    git -C $root add -A 2>$null
    git -C $root -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m 'fixture commit' 2>$null
    $root
}

It 'location outside the repository: the full preload and both state records, on both surfaces' {
    $markers = @('## Session preload', '- **Framework version:** v9.9.9 installed', '- **Branch:** `', '- **Recent commits:**', 'fixture commit',
        'AGENTS.md is unbootstrapped', '**Unrecorded test entry points** (no Verification Commands recorded yet): tests/run.ps1.',
        '- **Workflow routing:**', '- **Debt heat:** 1 TECH_DEBT entry', '- **Security:** 1 open finding(s)', 'entry-2')
    foreach ($json in @($claude, $copilot)) {
        $root = New-FullRoot
        $elsewhere = Join-Path ([IO.Path]::GetTempPath()) ('session-elsewhere-' + [guid]::NewGuid())
        New-Item -ItemType Directory -Force -Path $elsewhere | Out-Null
        try {
            $hook = Copy-HookInto $subject $root
            Push-Location $elsewhere
            try { $away = Invoke-Hook $hook $json } finally { Pop-Location }
            Assert ($away.Exit -eq 0) "hook exited $($away.Exit): $($away.Err)"
            foreach ($record in 'last-session-start', 'last-version-awareness') {
                Assert (Test-Path -LiteralPath (Join-Path $root ".claude/.state/$record")) "$record was not written to the repository ($json); output: $($away.Out)"
            }
            Assert (-not (Test-Path -LiteralPath (Join-Path $elsewhere '.claude'))) "the hook wrote under PowerShell's location ($json)"
            Remove-Item -LiteralPath (Join-Path $root '.claude/.state') -Recurse -Force
            $inRepo = Invoke-SessionStartAt $root $json
            # PowerShell 7 orders a hashtable's JSON keys differently per process, so Copilot output is compared parsed.
            $contexts = foreach ($result in $away, $inRepo) {
                if ($json -eq $copilot) { $o = $result.Out | ConvertFrom-Json; "$($o.additionalContext)|$($o.hookSpecificOutput.hookEventName)|$($o.hookSpecificOutput.additionalContext)" } else { $result.Out }
            }
            Assert ($contexts[0] -ceq $contexts[1]) "the preload with the location elsewhere differs from the repository's ($json):`n$($contexts[0])`n--- from the repository ---`n$($contexts[1])"
            foreach ($marker in $markers) { Assert ($contexts[1].Contains($marker)) "the preload lacks '$marker' ($json): $($contexts[1])" }
        } finally {
            Remove-Item -LiteralPath $root, $elsewhere -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

It 'Copilot JSON contains a large summary in both additionalContext shapes' {
    $root = New-WikiRoot 31
    try {
        $json = (Invoke-SessionStartAt $root $copilot).Out | ConvertFrom-Json
        Assert ($json.additionalContext -match '31 wiki entries') 'top-level missing'
        Assert ($json.hookSpecificOutput.additionalContext -match '31 wiki entries') 'wrapped missing'
    } finally { Remove-Item -Recurse -Force $root }
}

It 'records a Copilot-format run apart from a Claude-format one' {
    foreach ($case in @(@{ Json = $copilot; Copilot = $true }, @{ Json = $claude; Copilot = $false })) {
        $root = New-WikiRoot -1
        try {
            $result = Invoke-SessionStartAt $root $case.Json
            Assert ($result.Exit -eq 0) "hook crashed: $($result.Err)"
            Assert (Test-Path -LiteralPath (Join-Path $root '.claude/.state/last-session-start')) 'generic liveness record absent'
            $record = Join-Path $root '.claude/.state/last-session-start-copilot'
            Assert ((Test-Path -LiteralPath $record) -eq $case.Copilot) "Copilot record present=$(Test-Path -LiteralPath $record) for $($case.Json)"
            if ($case.Copilot) {
                $first = ([IO.File]::ReadAllText($record) -split "`n")[0].Trim()
                Assert ($first -match '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$') "first line is not ISO-8601 UTC: $first"
            }
        } finally { Remove-Item -Recurse -Force $root }
    }
}

exit (Write-TestSummary 'SessionStartWiki.Tests')
