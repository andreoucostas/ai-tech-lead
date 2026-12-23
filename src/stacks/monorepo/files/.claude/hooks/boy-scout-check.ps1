# Stop hook -- flag Boy Scout opportunities in modified .cs and .ts files (monorepo variant:
# each file gets its own stack's checks).
# Boy-scout hook for the supported native Windows PowerShell topology.
# CLAUDE scans and shows the candidates to the developer as a Stop systemMessage only; SCAN queues
# findings and emits a Copilot-shaped response; DELIVER emits and deletes that queued response without
# scanning. These are script outputs: host firing and consumption are capability-specific. Nothing
# here blocks or continues a turn.
#
# Advisory patterns related to AGENTS.md > Boy Scout Rule:
#   .cs -- missing CancellationToken on async methods (best-effort)
#       -- string-interpolated logger calls
#       -- missing .AsNoTracking() near .ToListAsync/.FirstOrDefaultAsync
#       -- missing null guards at public boundaries (heuristic)
#   .ts -- manual ngOnDestroy subscription cleanup
#       -- nested .subscribe()
#       -- explicit `any` / `as any`
# OnPush is intentionally NOT scanned: switching a component to OnPush is a
# semantic change, not a drive-by cleanup -- see AGENTS.md > Boy Scout Rule.

param(
    [ValidateSet('scan', 'deliver')]
    [string]$Mode
)

$ErrorActionPreference = 'SilentlyContinue'
$inputJson = [Console]::In.ReadToEnd()

$resolvedMode = if ($Mode) {
    $Mode.ToLowerInvariant()
} elseif ($inputJson -match 'hook_event_name') {
    'claude'
} elseif ($inputJson -match '(?i):\s*\x22(agentStop|Stop)\x22') {
    'scan'
} else {
    'deliver'
}

$candidateRoot = [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\..'))
$repoRoot = (& git -C $candidateRoot rev-parse --show-toplevel 2>$null | Select-Object -First 1)
if (-not $repoRoot) { exit 0 }
# Git only gates the scan: state and scan root are the install itself, which may sit below the git root.
$repoRoot = $candidateRoot

$stateDir = Join-Path $repoRoot '.claude\.state'
$queueFile = Join-Path $stateDir 'boy-scout-queue'
if ($resolvedMode -eq 'deliver') {
    if (Test-Path -LiteralPath $queueFile) {
        $queuedText = [string](Get-Content -LiteralPath $queueFile -Raw)
        if (-not [string]::IsNullOrWhiteSpace($queuedText)) {
            @{ additionalContext = $queuedText; hookSpecificOutput = @{ hookEventName = 'UserPromptSubmit'; additionalContext = $queuedText } } | ConvertTo-Json -Compress
        }
        Remove-Item -LiteralPath $queueFile -Force
    }
    exit 0
}

$changed = @()
$changed += & git -C $repoRoot diff --name-only --relative -- '*.cs' '*.ts'
$changed += & git -C $repoRoot diff --cached --name-only --relative -- '*.cs' '*.ts'
$changed += & git -C $repoRoot ls-files --others --exclude-standard -- '*.cs' '*.ts'

$files = $changed |
    Where-Object { $_ -and $_.Trim() } |
    Sort-Object -Unique |
    Select-Object -First 30

if (-not $files) { exit 0 }

$findings = New-Object System.Collections.Generic.List[string]
$checked = 0

foreach ($f in $files) {
    if ([string]::IsNullOrWhiteSpace($f)) { continue }
    $fullPath = Join-Path $repoRoot $f
    if (-not (Test-Path -LiteralPath $fullPath)) { continue }

    # Skip test files, generated files, obj/bin trees, type declarations (per stack)
    if ($f -match '(?i)(Tests\.cs|Test\.cs|\.g\.cs|\.Designer\.cs)$') { continue }
    if ($f -match '(?i)(^|/)(obj|bin)/') { continue }
    if ($f -match '\.(spec|test)\.ts$' -or $f -match '\.d\.ts$') { continue }

    $checked++

    $lines = Get-Content -LiteralPath $fullPath
    if (-not $lines) { continue }
    $content = $lines -join "`n"

    if ($f -match '\.cs$') {
        # 1. async Task signatures without CancellationToken in the parameter list
        $asyncNoCt = ($lines | Where-Object {
            $_ -match 'async\s+(Task|ValueTask)' -and
            $_ -match '\([^)]*\)' -and
            $_ -notmatch 'CancellationToken' -and
            $_ -notmatch '^\s*//'
        }).Count
        if ($asyncNoCt -gt 0) {
            $findings.Add("${f}: $asyncNoCt async method signature(s) without CancellationToken -- advisory: change only when requested behaviour or existing caller/extension compatibility requires it")
        }

        # 2. String-interpolated logger calls (anti-pattern)
        $interpLog = ($lines | Where-Object {
            $_ -match '\b_?[Ll]ogger\.(Log|LogTrace|LogDebug|LogInformation|LogWarning|LogError|LogCritical)\(\s*\$"'
        }).Count
        if ($interpLog -gt 0) {
            $findings.Add("${f}: $interpLog interpolated logger call(s) -- advisory: change only when it serves the requested outcome or verification")
        }

        # 3. Read-style EF Core query without AsNoTracking in the same file (heuristic)
        if ($content -match '(using\s+Microsoft\.EntityFrameworkCore|DbContext|DbSet<)' -and
            $content -match '\.(ToListAsync|FirstOrDefaultAsync|SingleOrDefaultAsync|AnyAsync|CountAsync)\(' -and
            $content -notmatch 'AsNoTracking') {
            $findings.Add("${f}: read-style EF Core query without any AsNoTracking() in file -- review for read-only opportunities")
        }

        # 4. Null-suppression `!` without an adjacent comment -- weak proxy for missing null guards.
        # Require `!` to be in postfix-operator position so `x!=y` (no spaces) doesn't false-positive.
        $bangHits = ($lines | Where-Object {
            $_ -match '[a-zA-Z_)\]]+!([.;,)\] ]|$)' -and
            $_ -notmatch '^\s*//'
        }).Count
        if ($bangHits -ge 5) {
            $findings.Add("${f}: $bangHits null-forgiving (``!``) usage(s) -- confirm each is justified or add guard clauses")
        }
    }
    else {
        # 1. ngOnDestroy + manual .subscribe -- likely a candidate for takeUntilDestroyed
        if ($content -match 'ngOnDestroy' -and $content -match '\.subscribe\(') {
            $findings.Add("${f}: manual ngOnDestroy with .subscribe -- advisory: consider takeUntilDestroyed() only when it serves the requested outcome or verification")
        }

        # 2. Multiple .subscribe( calls -- possible nested subscribe
        $subMatches = [regex]::Matches($content, '\.subscribe\(')
        if ($subMatches.Count -ge 3) {
            $findings.Add("${f}: $($subMatches.Count) .subscribe() calls -- advisory: review for nested subscribes only when it serves the requested outcome or verification")
        }

        # 3. Explicit `any` (not in comments)
        $anyHits = ($lines | Where-Object {
            ($_ -match ':\s*any\b' -or $_ -match '\bas\s+any\b') -and
            $_ -notmatch '^\s*//'
        }).Count
        if ($anyHits -gt 0) {
            $findings.Add("${f}: $anyHits explicit ``any`` annotation(s) -- deferred candidate (do not edit in a functional PR): replace with proper types or unknown+narrowing in /refactor or a stacked cleanup branch")
        }
    }

    # Commented-out code blocks -- runs of 2+ contiguous code-like // lines (both stacks)
    $maxRun = 0
    $run = 0
    foreach ($line in $lines) {
        if ($line -match '^\s*//\s*(.*)$') {
            $stripped = $Matches[1]
            if ($stripped -match '[;{}=]' -or $stripped -match '[a-zA-Z_]+\(') {
                $run++
                if ($run -gt $maxRun) { $maxRun = $run }
            } else { $run = 0 }
        } else { $run = 0 }
    }
    if ($maxRun -ge 2) {
        $findings.Add("${f}: commented-out code block ($maxRun+ contiguous lines) -- deferred candidate (do not edit in a functional PR): delete in /refactor or a stacked cleanup branch (AGENTS.md > Boy Scout > Subtract)")
    }
}

if ($findings.Count -eq 0) { exit 0 }

# Dedup: skip output when this finding set matches the last fire's output.
[void][IO.Directory]::CreateDirectory($stateDir)
$hashFile = Join-Path $stateDir 'last-boy-scout-hash'
$joined = ($findings | Sort-Object) -join "`n"
$sha1 = [System.Security.Cryptography.SHA1]::Create()
$bytes = [System.Text.Encoding]::UTF8.GetBytes($joined)
$currentHash = -join ($sha1.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') })
if (Test-Path -LiteralPath $hashFile) {
    $prev = (Get-Content -LiteralPath $hashFile -Raw)
    if ($prev) { $prev = $prev.Trim() }
    if ($prev -eq $currentHash) { exit 0 }
}
Set-Content -LiteralPath $hashFile -Value $currentHash -Encoding ASCII

$outLines = @("## Boy Scout candidates ($checked file(s) scanned)", '')
foreach ($finding in $findings) { $outLines += "- $finding" }
$outLines += ''
$outLines += "_These are advisory candidates. In feature, bug-fix, or targeted debt work, keep the base PR scoped to the requested change (act inline only when requested behaviour, caller/extension compatibility, or meaningful verification requires it, or during /refactor); report worthwhile candidates at wrap-up for a stacked cleanup branch after the base commit, and do not add a TODO for unrelated deferred cleanup._"
$text = $outLines -join "`n"

if ($resolvedMode -eq 'scan') {
    Set-Content -LiteralPath $queueFile -Value $text -Encoding UTF8
}

# Claude mode gives the agent nothing: on Claude Code a Stop hook's additionalContext, decision or exit 2
# makes the agent take another turn, and under `claude -p` that reply replaced the agent's own last
# message (a /review report) as the run's result. systemMessage reaches only the developer.
if ($resolvedMode -eq 'claude') {
    @{ systemMessage = $text } | ConvertTo-Json -Compress
} else {
    @{ additionalContext = $text; hookSpecificOutput = @{ hookEventName = 'UserPromptSubmit'; additionalContext = $text } } | ConvertTo-Json -Compress
}

exit 0
