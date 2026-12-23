param(
    [switch]$FailOnAgentsBudget
)
# AI Tech Lead framework-state guardrail for native Windows PowerShell hosts.
# Exit 0 = pass, 1 = demonstrated finding(s), 2 = required input could not be examined. Use from
# Bamboo/Jenkins on Windows agents, or locally. See README "Running on Bitbucket Data Center".
$ErrorActionPreference = 'Stop'
# Child exit codes are classification inputs; inherited native-error promotion must not abort the
# independent checks before their output and status can be examined.
$PSNativeCommandUseErrorActionPreference = $false

# Anchor to the repo this script lives in (scripts/..), not the caller's cwd — running from
# elsewhere must never silently audit the wrong directory.
Set-Location -LiteralPath (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))

# In the framework template repo the consumer-state checks (bootstrap markers, adoption pending)
# don't apply — but the deterministic framework checks DO. Skipping everything here is how
# version-stamp and mirror drift shipped unnoticed; run template-checks instead of going silent.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $here
$tc = Join-Path $here 'template-checks.ps1'
$wc = Join-Path $here 'wiki-check.ps1'
$hc = Join-Path $here 'hazard-check.ps1'
try { $psExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName } catch { $psExe = $null }
if ([string]::IsNullOrWhiteSpace($psExe) -or -not (Test-Path -LiteralPath $psExe -PathType Leaf)) {
    Write-Output 'CANT-VERIFY: docs-sync-check could not resolve the current PowerShell executable; child checks were not run.'
    exit 2
}

$failed = $false
$cantVerify = $false
function Fail($m) { Write-Output "FAIL: $m"; $script:failed = $true }
function OK($m)   { Write-Output "OK:   $m" }
function UnableToVerify($m) { Write-Output "CANT-VERIFY: $m"; $script:cantVerify = $true }

# A child process is required because the check scripts end with `exit`. Each required checker makes
# one existence decision here: a disappearance before launch becomes a child error, not a skipped
# check and a false pass. A FAIL line is a demonstrated finding; a nonzero exit without one is an
# abnormal/incomplete examination, even when the host uses the same exit code for both outcomes.
function Invoke-RequiredCheck {
    param([string]$Path, [string]$CheckerName, [string[]]$ChildArguments = @(), [string]$Label)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        UnableToVerify "framework install incomplete: required checking script scripts/$CheckerName is missing; the check was not run."
        return
    }
    try {
        $output = & $psExe -NoProfile -ExecutionPolicy Bypass -File $Path @ChildArguments 2>&1
        $status = $LASTEXITCODE
    } catch {
        UnableToVerify "$Label could not be started or examined: $($_.Exception.Message)"
        return
    }
    $text = $output | Out-String
    if ($text) { Write-Output $text }
    if ($text -match '(?m)^FAIL:') { Fail "$Label failed (see above)."; return }
    if ($status -eq 0) { return }
    UnableToVerify "$Label could not be examined (child exit $status without a FAIL finding; see above)."
}

if (Test-Path -LiteralPath (Join-Path $repoRoot '.template-repo')) {
    Write-Output "Framework template repo (.template-repo present) — consumer-state checks don't apply;"
    Write-Output "running the deterministic framework checks (scripts/template-checks.ps1) instead."
    Invoke-RequiredCheck -Path $tc -CheckerName 'template-checks.ps1' -Label 'deterministic framework checks'
    if ($failed) { exit 1 }
    if ($cantVerify) { exit 2 }
    exit 0
}

# 0. Install completeness. The enforcement matrix is load-bearing: AGENTS.md points to it for
# the honest host guarantees. ci-integration.md is advisory and may be intentionally removed.
if (-not (Test-Path -LiteralPath (Join-Path $repoRoot 'docs/enforcement-surfaces.md') -PathType Leaf)) {
    Fail "framework install incomplete: docs/enforcement-surfaces.md missing — reinstall from the template."
} else { OK "framework enforcement matrix present." }
if (-not (Test-Path -LiteralPath (Join-Path $repoRoot 'docs/ci-integration.md') -PathType Leaf)) {
    Write-Output "NOTE: docs/ci-integration.md is missing — restore it from the template if you need the Windows required-build recipe. (advisory — not a failure)"
}

# 1. Adoption-pending marker — the installer detected pre-existing AI tooling that /adopt must consolidate.
if (Test-Path -LiteralPath (Join-Path $repoRoot '.claude/adoption-pending.json')) {
    Fail "adoption pending (.claude/adoption-pending.json present) — the installer detected pre-existing AI tooling. A developer must run /adopt (it cannot be model-invoked) to consolidate it; /adopt removes this marker immediately before its Phase-7 bootstrap."
} else { OK "no adoption-pending marker." }

# 1. AGENTS.md (the project instruction file) present, non-empty, bootstrapped. The bridge
#    (.claude/rules/framework.md) that delivers it is checked by template-checks (6b).
$agentsPath = Join-Path $repoRoot 'AGENTS.md'
if (-not (Test-Path -LiteralPath $agentsPath -PathType Leaf)) {
    Fail "AGENTS.md is missing or empty."
} else {
    $agentsBytes = $null
    $agentsText = $null
    try {
        $agentsBytes = [IO.File]::ReadAllBytes($agentsPath)
        $agentsText = [Text.Encoding]::UTF8.GetString($agentsBytes)
    } catch {
        UnableToVerify "AGENTS.md could not be read: $($_.Exception.Message)"
    }
    if ($null -ne $agentsBytes) {
        if ($agentsBytes.Length -eq 0) {
            Fail "AGENTS.md is missing or empty."
        } elseif ([regex]::IsMatch($agentsText, '(?i)BOOTSTRAP_PENDING')) {
            if (Test-Path -LiteralPath (Join-Path $repoRoot '.claude/adoption-pending.json')) {
                Fail "AGENTS.md still contains the BOOTSTRAP_PENDING marker — populated by /adopt (adoption pending, see check 0); do not run /bootstrap directly."
            } else {
                Fail "AGENTS.md still contains the BOOTSTRAP_PENDING marker — run /bootstrap."
            }
        } else { OK "AGENTS.md present and bootstrapped." }

        # 1b. AGENTS.md size budget (advisory — AGENTS.md loads on nearly every agent turn).
        # Bytes, not lines: long lines are what made a file under 400 lines cost thousands of tokens.
        $clBytes = $agentsBytes.Length
        if ($clBytes -gt 16000) {
            if ($FailOnAgentsBudget) {
                $sectionSizes = @()
                $lines = $agentsText -split "\r?\n"
                $curHeading = '(preamble)'
                $curBuf = New-Object 'System.Collections.Generic.List[string]'
                foreach ($ln in $lines) {
                    if ($ln -match '^##\s+(.+)$') {
                        if ($curBuf.Count -gt 0) {
                            $bytesLen = [Text.Encoding]::UTF8.GetByteCount(($curBuf -join "`n"))
                            $sectionSizes += [pscustomobject]@{ Heading = $curHeading; Bytes = $bytesLen }
                        }
                        $curHeading = $ln.Trim()
                        $curBuf = New-Object 'System.Collections.Generic.List[string]'
                    }
                    $curBuf.Add($ln)
                }
                if ($curBuf.Count -gt 0) {
                    $bytesLen = [Text.Encoding]::UTF8.GetByteCount(($curBuf -join "`n"))
                    $sectionSizes += [pscustomobject]@{ Heading = $curHeading; Bytes = $bytesLen }
                }
                $topSections = (($sectionSizes | Sort-Object Bytes -Descending | Select-Object -First 3) |
                    ForEach-Object { "$($_.Heading) ($($_.Bytes) bytes)" }) -join ', '
                Fail "AGENTS.md is $clBytes bytes (adoption budget 16000); largest sections: $topSections. Trim Repository Structure to directories, keep one line per convention, and move detail to docs/ or skills."
            } else {
                Write-Output "NOTE: AGENTS.md is $clBytes bytes (soft budget 16000). Describe Repository Structure by directory, not by file, keep one line per convention, and push detail into on-demand files (docs/, skills) to cut per-turn token cost. (advisory — not a failure)"
            }
        }
    }
}

# 4. TECH_DEBT.md present.
if (Test-Path -LiteralPath (Join-Path $repoRoot 'TECH_DEBT.md') -PathType Leaf) { OK "TECH_DEBT.md present." } else { Fail "TECH_DEBT.md is missing — run /bootstrap." }

# 4b. FRAMEWORK-CONTEXT.md present and populated.
$fwCtxPath = Join-Path $repoRoot 'FRAMEWORK-CONTEXT.md'
if (-not (Test-Path -LiteralPath $fwCtxPath -PathType Leaf)) {
    Fail "FRAMEWORK-CONTEXT.md is missing — copy it from the template."
} else {
    $fwCtxText = $null
    try {
        $fwCtxText = [IO.File]::ReadAllText($fwCtxPath, [Text.Encoding]::UTF8)
    } catch {
        UnableToVerify "FRAMEWORK-CONTEXT.md could not be read: $($_.Exception.Message)"
    }
    if ($null -ne $fwCtxText) {
        if ([regex]::IsMatch($fwCtxText, '(?i)DETECTED_FRAMEWORK_PACKAGES_PENDING')) {
            Fail "FRAMEWORK-CONTEXT.md still contains DETECTED_FRAMEWORK_PACKAGES_PENDING — run /bootstrap."
        } else { OK "FRAMEWORK-CONTEXT.md present and populated." }
    }
}

# 5. Canonical project-skill location.
# A tree an earlier update emptied (folders only, no file at any depth) holds no skill, so it counts as absent.
# A symbolic link or junction at any depth, the path itself included, counts as a file: Copilot reads skills through one,
# and the walk never follows it. A folder that cannot be read counts as holding a file.
function Test-HoldsFileOrLink([string]$Path) {
    foreach ($child in @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop)) {
        if (-not $child.PSIsContainer -or ($child.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $true }
        if (Test-HoldsFileOrLink $child.FullName) { return $true }
    }
    return $false
}
$githubSkillsHeld = $false
$githubSkillsPath = Join-Path $repoRoot '.github/skills'
if (Test-Path -LiteralPath $githubSkillsPath) {
    try {
        $githubSkillsRoot = Get-Item -LiteralPath $githubSkillsPath -Force -ErrorAction Stop
        $githubSkillsHeld = (-not $githubSkillsRoot.PSIsContainer) -or ($githubSkillsRoot.Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Test-HoldsFileOrLink $githubSkillsRoot.FullName)
    } catch { $githubSkillsHeld = $true }
}
if ($githubSkillsHeld) {
    Fail ".github/skills exists — migrate its contents to .claude/skills, then remove the GitHub path."
} else {
    OK "canonical project skills use .claude/skills (.github/skills absent, or holding no file)."
}

# 6. README mentions each skill and agent (advisory) -- keep the reference tables current.
$readmePath = Join-Path $repoRoot 'README.md'
if (Test-Path -LiteralPath $readmePath -PathType Leaf) {
    $readme = $null
    try {
        $readme = [IO.File]::ReadAllText($readmePath, [Text.Encoding]::UTF8)
    } catch {
        Write-Output "NOTE: README.md could not be read ($($_.Exception.Message)); skill and agent table check skipped. (advisory — not a failure)"
    }
    if ($null -ne $readme) {
        $missingDoc = @()
        Get-ChildItem -Directory -LiteralPath (Join-Path $repoRoot '.claude/skills') -ErrorAction SilentlyContinue | ForEach-Object { if ($readme -notmatch [regex]::Escape($_.Name)) { $missingDoc += "skill:$($_.Name)" } }
        Get-ChildItem -File -LiteralPath (Join-Path $repoRoot '.claude/agents') -Filter *.md -ErrorAction SilentlyContinue | ForEach-Object { $n = [IO.Path]::GetFileNameWithoutExtension($_.Name); if ($readme -notmatch [regex]::Escape($n)) { $missingDoc += "agent:$n" } }
        if ($missingDoc.Count -gt 0) { Write-Output ("NOTE: README.md does not mention: " + ($missingDoc -join ' ') + " — update the What's-in-the-box / subagents tables (they may have drifted). (advisory — not a failure)") }
    }
}

# 6b. Required deterministic framework, team-wiki and hazard-map checks. Every checker gets its own
# existence/launch decision so one missing input cannot hide another checker's demonstrated finding.
Invoke-RequiredCheck -Path $tc -CheckerName 'template-checks.ps1' -Label 'deterministic framework checks'
# Pass the repo root explicitly — the wiki and hazard checks must never read it from stdin here
# (an interactive docs-sync-check run would otherwise block waiting for a stdin line).
Invoke-RequiredCheck -Path $wc -CheckerName 'wiki-check.ps1' -ChildArguments @($repoRoot) -Label 'team wiki checks'
Invoke-RequiredCheck -Path $hc -CheckerName 'hazard-check.ps1' -ChildArguments @($repoRoot) -Label 'hazard map checks'
$wmc = Join-Path $here 'warehouse-map-check.ps1'
if (Test-Path $wmc) {
    try {
        & $psExe -NoProfile -ExecutionPolicy Bypass -File $wmc (Split-Path -Parent $here)
        $warehouseStatus = $LASTEXITCODE
    } catch {
        # The warehouse is advisory: a launch failure gets the same diagnostic as an abnormal exit,
        # never an unhandled error or a change to the required-check verdict.
        $warehouseStatus = 2
    }
    if ($warehouseStatus -eq 1) { Write-Output 'NOTE: warehouse map is missing or stale; refresh it before a warehouse write. (advisory - not a failure)' }
    elseif ($warehouseStatus -ne 0) { Write-Output 'NOTE: warehouse map could not be verified; this is not evidence that the map is missing or stale. (advisory - not a failure)' }
}

if ($failed) {
    Write-Output ""
    Write-Output "One or more AI Tech Lead framework checks failed (see above)."
    if ($cantVerify) { Write-Output "CANT-VERIFY: one or more other required checks could not be examined (see above)." }
    exit 1
}
if ($cantVerify) {
    Write-Output ""
    Write-Output "One or more required AI Tech Lead framework checks could not be examined (see above)."
    exit 2
}

Write-Output ""
Write-Output "All AI Tech Lead framework checks passed."
exit 0
