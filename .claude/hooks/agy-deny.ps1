# Maintainer-only Antigravity PreToolUse speed-bump hook -- does NOT ship.
# Mirrors .claude/settings.json permissions.deny:
#   - Block write_file / edit_file targeting <repoRoot>\dist\ (AGENTS.md invariant #1).
#   - Block run_command invoking direct `git push` (AGENTS.md > Ship: use push-and-check.ps1).
# Antigravity parses hook stdout strictly as protojson and treats non-zero exit codes as fail-open,
# so every path exits 0 with {"decision":"allow"} or {"decision":"deny","reason":"..."}.
$ErrorActionPreference = 'SilentlyContinue'

function Exit-Allow {
    [Console]::Out.WriteLine('{"decision":"allow"}')
    exit 0
}
function Exit-Deny {
    param([Parameter(Mandatory)][string]$Reason)
    [Console]::Out.WriteLine((@{ decision = 'deny'; reason = $Reason } | ConvertTo-Json -Compress))
    exit 0
}

$raw = [Console]::In.ReadToEnd()
if ([string]::IsNullOrWhiteSpace($raw)) { Exit-Allow }
try { $obj = $raw | ConvertFrom-Json } catch { Exit-Allow }
if ($null -eq $obj -or $null -eq $obj.toolCall) { Exit-Allow }

try {
    $root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\', '/')
} catch { Exit-Allow }

$toolName = [string]$obj.toolCall.name
$toolArgs = $obj.toolCall.args
if ($null -eq $toolArgs) { Exit-Allow }

if ($toolName -in @('write_file', 'edit_file')) {
    $rawPath = [string]$toolArgs.Path
    if ([string]::IsNullOrWhiteSpace($rawPath)) { Exit-Allow }
    try {
        if (-not [System.IO.Path]::IsPathRooted($rawPath)) {
            $base = if (-not [string]::IsNullOrWhiteSpace([string]$obj.cwd)) { [string]$obj.cwd } else { $root }
            $rawPath = Join-Path $base $rawPath
        }
        $full = [System.IO.Path]::GetFullPath($rawPath).TrimEnd('\', '/')
    } catch { Exit-Allow }

    if ($full.Equals($root + '\dist', [System.StringComparison]::OrdinalIgnoreCase) -or
        $full.StartsWith($root + '\dist\', [System.StringComparison]::OrdinalIgnoreCase)) {
        Exit-Deny 'dist/ is generated output (AGENTS.md invariant #1). Edit under src/ and rebuild with scripts/build.ps1.'
    }
    Exit-Allow
}

if ($toolName -eq 'run_command') {
    $cmd = [string]$toolArgs.CommandLine
    if ([string]::IsNullOrWhiteSpace($cmd)) { Exit-Allow }

    $pushReason = 'Direct git push is blocked in maintainer sessions (AGENTS.md > Ship). Push with: pwsh -NoProfile -File .claude/scripts/push-and-check.ps1'
    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($cmd, [ref]$tokens, [ref]$parseErrors)
    $valueFlags = @('-C', '-c', '--git-dir', '--work-tree', '--namespace', '--super-prefix', '--config-env')

    foreach ($cmdAst in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)) {
        $elems = @($cmdAst.CommandElements | ForEach-Object { $_.Extent.Text.Trim('"', "'") })
        if ($elems.Count -lt 2) { continue }
        if ($elems[0] -notmatch '(?i)^(?:.*[\\/])?git(?:\.exe)?$') { continue }
        $i = 1
        while ($i -lt $elems.Count) {
            $tok = $elems[$i]
            if ($valueFlags -contains $tok) { $i += 2; continue }
            if ($tok -match '^-[Cc].+' -or $tok -match '^--[A-Za-z0-9-]+=' -or $tok.StartsWith('-')) {
                $i++
                continue
            }
            if ($tok -ieq 'push') {
                Exit-Deny $pushReason
            }
            break
        }
    }

    if ($null -ne $parseErrors -and $parseErrors.Count -gt 0 -and
        $cmd -match '(?im)(?:^|[;&|(\r\n])\s*(?:&\s*)?git(?:\.exe)?\s+(?:-[Cc]\s+\S+\s+)*push(?:\s|$)') {
        Exit-Deny $pushReason
    }
    Exit-Allow
}

Exit-Allow
