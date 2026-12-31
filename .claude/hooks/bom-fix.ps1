# PostToolUse hook (Write|Edit on Claude Code; write_file|edit_file on Antigravity) -- meta-invariant #4:
# every .ps1 must have a UTF-8 BOM so Windows PowerShell 5.1 parses it correctly. This invariant is binary
# and auto-fixable, so we DON'T warn -- we fix it: if a just-written .ps1 under this repo lacks a BOM,
# prepend one in place. Deterministic, zero friction, can't be ignored. Scoped to the repository root its
# own copy lives in so it never rewrites unrelated files. Soft-fails on any error (never blocks the write).
#
# Stdin handling mirrors the sibling hooks: [Console]::In.ReadToEnd(), guard empty, try/catch JSON.
$ErrorActionPreference = 'SilentlyContinue'
$isAntigravity = $false
function Exit-Hook {
    if ($isAntigravity) { [Console]::Out.WriteLine('{}') }
    exit 0
}

$raw = [Console]::In.ReadToEnd()
if (-not $raw) { Exit-Hook }
try { $obj = $raw | ConvertFrom-Json } catch { Exit-Hook }

$isAntigravity = ($null -ne $obj.PSObject.Properties['toolCall']) -or (-not [string]::IsNullOrEmpty([string]$obj.hookEventName))
if ($isAntigravity -and $null -ne $obj.PSObject.Properties['error'] -and -not [string]::IsNullOrEmpty([string]$obj.error)) {
    Exit-Hook
}

$filePath = ''
if ($obj.tool_input) {
    if     ($obj.tool_input.file_path) { $filePath = [string]$obj.tool_input.file_path }
    elseif ($obj.tool_input.filePath)  { $filePath = [string]$obj.tool_input.filePath }
} elseif ($obj.toolCall -and $obj.toolCall.args) {
    if     ($obj.toolCall.args.Path)      { $filePath = [string]$obj.toolCall.args.Path }
    elseif ($obj.toolCall.args.file_path) { $filePath = [string]$obj.toolCall.args.file_path }
    elseif ($obj.toolCall.args.filePath)  { $filePath = [string]$obj.toolCall.args.filePath }
}
if ([string]::IsNullOrEmpty($filePath)) { Exit-Hook }

if (-not [System.IO.Path]::IsPathRooted($filePath) -and -not [string]::IsNullOrEmpty([string]$obj.cwd)) {
    try { $filePath = Join-Path ([string]$obj.cwd) $filePath } catch { Exit-Hook }
}

# Only .ps1 files, only inside the repository this hook copy belongs to (.claude\hooks\..\..; a
# worktree has its own copy, so its root is the worktree). A path that merely contains
# "ai-tech-lead\" -- a session scratchpad, another clone -- is not this repo and keeps its bytes,
# so a BOM-less repro there still fails on 5.1 as it would for a consumer.
if ($filePath -notmatch '\.ps1$') { Exit-Hook }
try {
    $root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\', '/')
    $full = [System.IO.Path]::GetFullPath($filePath)
} catch { Exit-Hook }
if (-not $full.StartsWith($root + '\', [System.StringComparison]::OrdinalIgnoreCase)) { Exit-Hook }
$filePath = $full
if (-not (Test-Path -LiteralPath $filePath)) { Exit-Hook }

try {
    $bytes = [System.IO.File]::ReadAllBytes($filePath)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        Exit-Hook  # already has a BOM
    }
    # Re-read as UTF-8 (no-BOM UTF-8 decodes cleanly) and rewrite with a BOM, content unchanged.
    $text = [System.IO.File]::ReadAllText($filePath, (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::WriteAllText($filePath, $text, (New-Object System.Text.UTF8Encoding($true)))
} catch { Exit-Hook }
Exit-Hook
