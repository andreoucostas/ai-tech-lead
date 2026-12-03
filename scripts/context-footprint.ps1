# ai-tech-lead context-footprint gate (schema-v2 PowerShell engine).
# Measures deterministic framework context across all composed dists, renders the supported
# PowerShell hooks, and compares the canonical result with meta/context-footprint.json.
# Usage: context-footprint.ps1 [-Check|-Update] [-AllowCeilingBreach] [-DistRoot <dir>]
# -DistRoot measures the dotnet/angular/monorepo dists under <dir> instead of dist/ (for a test on a
# scratch copy); it is refused with -Update so a copy can never rewrite the committed baseline.
# Default/-Check: exit 1 for a missing or changed baseline or hook-render mismatch.
# -Update: rewrite the BOM-less, LF-only canonical baseline.
# Either mode: exit 1 when a declared ceiling is exceeded (B-110). -AllowCeilingBreach waives that
# for one run and is named for what it risks: shipping static context past a budget nobody re-decided.
# Exit 2: usage error (an unknown parameter included), missing dist/tool, a file that cannot be read,
# malformed frontmatter, or fixture execution failure.
param(
    [switch]$Check,
    [switch]$Update,
    [switch]$AllowCeilingBreach,
    [string]$DistRoot = ''
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$baseline = Join-Path $repo 'meta/context-footprint.json'
$distBase = if ($DistRoot) { [IO.Path]::GetFullPath($DistRoot) } else { Join-Path $repo 'dist' }
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$lf = [string][char]10

# No [CmdletBinding()]: an unknown switch (-Chek) would then end the run with exit 1, which reads as
# a drift FAIL. Left in $args it is refused here with the documented usage exit.
if (@($args).Count -gt 0) {
    [Console]::Error.WriteLine("usage: context-footprint.ps1 [-Check|-Update] [-AllowCeilingBreach] [-DistRoot <dir>] (unknown argument: $($args -join ' '))")
    exit 2
}
if ($Check -and $Update) {
    [Console]::Error.WriteLine('usage: context-footprint.ps1 [-Check|-Update]')
    exit 2
}
if ($Update -and $DistRoot) {
    [Console]::Error.WriteLine('usage: -DistRoot is for -Check only; -Update rewrites the committed baseline from dist/.')
    exit 2
}
if (-not $Update -and -not (Test-Path -LiteralPath $baseline)) {
    [Console]::Error.WriteLine("FAIL: context-footprint baseline missing: $baseline. Run with -Update and review the generated diff.")
    exit 1
}
try {
    $psHost = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
} catch {
    $psHost = $null
}
if ([string]::IsNullOrWhiteSpace($psHost) -or -not (Test-Path -LiteralPath $psHost -PathType Leaf)) {
    [Console]::Error.WriteLine('FATAL: the current PowerShell executable could not be resolved.')
    exit 2
}

# --- D1: LF-normalized UTF-8 byte counting -----------------------------------------------------
function Get-NormalizedText([string]$Path) {
    # A file that cannot be read is "could not examine" (FATAL, exit 2), never a footprint verdict.
    try {
        $bytes = [IO.File]::ReadAllBytes($Path)
    } catch [System.IO.IOException], [System.UnauthorizedAccessException] {
        throw "FATAL: could not read ${Path}: $($_.Exception.Message)"
    }
    $text = $utf8.GetString($bytes)
    return $text.Replace(([char]13 + [char]10), $lf)
}

# A directory that is missing or cannot be listed is "could not examine" (FATAL, exit 2).
function Get-DirItems([string]$Dir, [hashtable]$Params) {
    try {
        return @(Get-ChildItem -LiteralPath $Dir -ErrorAction Stop @Params)
    } catch {
        throw "FATAL: could not enumerate ${Dir}: $($_.Exception.Message)"
    }
}

function Get-ByteCount([string]$Path) {
    return $utf8.GetByteCount((Get-NormalizedText $Path))
}

function New-ItemRecord([string]$Path, [int]$Chars) {
    return [ordered]@{
        path  = $Path.Replace('\', '/')
        chars = $Chars
        tok   = [int][Math]::Round($Chars / 4.0, 0, [MidpointRounding]::ToEven)
    }
}

function Sort-ItemRecords($Items) {
    $array = [object[]]@($Items)
    [Array]::Sort($array, [Comparison[object]]{
        param($left, $right)
        return [StringComparer]::Ordinal.Compare([string]$left.path, [string]$right.path)
    })
    return ,$array
}

# Measure-Object's -Property binder does not resolve keys on [ordered] hashtables (unlike
# Where-Object/Sort-Object, which have dictionary-aware property access) -- it silently returns
# $null/0 rather than erroring. Sum/max manually instead of trusting Measure-Object here.
function Get-CharsSum($Items) {
    $total = 0
    foreach ($item in $Items) { $total += [int]$item.chars }
    return $total
}

function Get-CharsMax($Items) {
    $max = 0
    foreach ($item in $Items) { if ([int]$item.chars -gt $max) { $max = [int]$item.chars } }
    return $max
}

# --- D2: manifest extraction and byte-safe hook fixtures ---------------------------------------
function Split-Frontmatter([string]$Path) {
    $text = Get-NormalizedText $Path
    if (-not $text.EndsWith($lf)) {
        throw "FATAL: manifest file does not end with a trailing newline: $Path"
    }
    $lines = $text.Split([char]10)
    if ($lines.Count -eq 0 -or $lines[0] -ne '---') {
        throw "FATAL: manifest file has no opening frontmatter delimiter: $Path"
    }
    $end = -1
    for ($i = 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -eq '---') {
            $end = $i
            break
        }
    }
    if ($end -lt 0) {
        throw "FATAL: manifest file has no closing frontmatter delimiter: $Path"
    }
    $frontmatter = ($lines[0..$end] -join $lf) + $lf
    $body = ''
    if ($end + 1 -lt $lines.Count) {
        $body = $lines[($end + 1)..($lines.Count - 1)] -join $lf
    }
    return @($utf8.GetByteCount($frontmatter), $utf8.GetByteCount($body))
}

function Invoke-HookFixture(
    [string]$Dist,
    [string]$Hook,
    [string]$Fixture,
    [string]$Event,
    [string]$TempRoot
) {
    $work = Join-Path $TempRoot ("$Dist-$Hook-" + $Fixture.Replace('/', '-'))
    [void][IO.Directory]::CreateDirectory($work)
    if ($Hook -eq 'session-start') {
        [IO.File]::WriteAllText(
            (Join-Path $work 'AGENTS.md'),
            '# Fixture' + $lf + 'BOOTSTRAP_PENDING' + $lf,
            $utf8
        )
        # The workflow-routing reminder is gated on the carrier file it cites, so the fixture holds one; no CLAUDE.md is written, and the framework bridge is there so that no delivery pointer joins the measured preload.
        [void][IO.Directory]::CreateDirectory((Join-Path $work '.github/instructions'))
        [IO.File]::WriteAllText((Join-Path $work '.github/instructions/framework-rules.instructions.md'), '# Fixture' + $lf, $utf8)
        [void][IO.Directory]::CreateDirectory((Join-Path $work '.claude/rules'))
        [IO.File]::WriteAllText((Join-Path $work '.claude/rules/framework.md'), '@../../AGENTS.md' + $lf + '@../../.github/instructions/framework-rules.instructions.md' + $lf, $utf8)
        [IO.File]::WriteAllText(
            (Join-Path $work 'SECURITY_FINDINGS.md'),
            '| ID | Severity | Status | Found | Due |' + $lf +
            '| CF-1 | High | Open | 2000-01-01 | 2000-01-02 |' + $lf,
            $utf8
        )
    }
    $psOutput = Join-Path $work 'ps.out'
    # A hook finds its repository from its own path, so the fixture runs a copy installed in it.
    $psHook = Join-Path $work ".claude/hooks/$Hook.ps1"
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $psHook))
    [IO.File]::Copy((Join-Path $distBase "$Dist/.claude/hooks/$Hook.ps1"), $psHook, $true)
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $psHost
    $psi.Arguments = '-NoProfile -File "' + $psHook.Replace('"', '\"') + '"'
    $psi.WorkingDirectory = $work
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $psi
    try {
        if (-not $process.Start()) { throw "FATAL: PowerShell hook did not start: $Dist/$Hook/$Fixture" }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        $process.StandardInput.Write($Event)
        $process.StandardInput.Close()
        $process.WaitForExit()
        $stdout = $stdoutTask.Result
        $stderr = $stderrTask.Result
        if ($process.ExitCode -ne 0) {
            throw "FATAL: PowerShell hook failed: $Dist/$Hook/$Fixture"
        }
    } finally {
        $process.Dispose()
    }
    [IO.File]::WriteAllText($psOutput, ($stdout + $stderr), $utf8)

    $psText = Get-NormalizedText $psOutput
    if ($psText.TrimStart().StartsWith('{')) {
        throw "FATAL: fixture took JSON output branch: $Dist/$Hook/$Fixture"
    }
    return $utf8.GetByteCount($psText)
}

$prompts = [ordered]@{
    'intent/debt'       = 'Review the technical debt in this area'
    'intent/design'     = 'Design the best approach for this component'
    'intent/feature'    = 'Implement a new component'
    'intent/fix'        = 'Fix the broken component'
    'intent/refactor'   = 'Refactor this component'
    'intent/review'     = 'Review this code'
    'intent/test'       = 'Write tests for this component'
    'security-only'     = 'Explain password auth'
    'worst/fix-security'= 'Fix the broken password auth'
}

# --- D3: canonical hand-rolled JSON -------------------------------------------------------------
function ConvertTo-JsonString([string]$Value) {
    $builder = New-Object Text.StringBuilder
    foreach ($character in $Value.ToCharArray()) {
        switch ([int]$character) {
            8  { [void]$builder.Append('\b') }
            9  { [void]$builder.Append('\t') }
            10 { [void]$builder.Append('\n') }
            12 { [void]$builder.Append('\f') }
            13 { [void]$builder.Append('\r') }
            34 { [void]$builder.Append('\"') }
            92 { [void]$builder.Append('\\') }
            default {
                if ([int]$character -lt 32) {
                    [void]$builder.AppendFormat('\u{0:x4}', [int]$character)
                } else {
                    [void]$builder.Append($character)
                }
            }
        }
    }
    return '"' + $builder.ToString() + '"'
}

function ConvertTo-CanonicalJson($Value, [int]$Level = 0) {
    $pad = '  ' * $Level
    $childPad = '  ' * ($Level + 1)
    if ($null -eq $Value) { return 'null' }
    if ($Value -is [string]) { return ConvertTo-JsonString $Value }
    if ($Value -is [int] -or $Value -is [long]) {
        return $Value.ToString([Globalization.CultureInfo]::InvariantCulture)
    }
    if ($Value -is [Collections.IDictionary]) {
        $lines = @()
        foreach ($key in $Value.Keys) {
            $lines += $childPad + (ConvertTo-JsonString ([string]$key)) + ': ' +
                (ConvertTo-CanonicalJson $Value[$key] ($Level + 1))
        }
        if ($lines.Count -eq 0) { return '{}' }
        return '{' + $lf + ($lines -join (',' + $lf)) + $lf + $pad + '}'
    }
    if ($Value -is [Collections.IEnumerable]) {
        $lines = @()
        foreach ($entry in $Value) {
            $lines += $childPad + (ConvertTo-CanonicalJson $entry ($Level + 1))
        }
        if ($lines.Count -eq 0) { return '[]' }
        return '[' + $lf + ($lines -join (',' + $lf)) + $lf + $pad + ']'
    }
    throw "FATAL: unsupported JSON value type: $($Value.GetType().FullName)"
}

# --- B3: files a dist loads without being named in a fixed list ------------------------------------
# Claude Code follows `@path` tokens in CLAUDE.md and in every file it imports (relative to the
# importing file), and loads .claude/rules/**/*.md on every session. Copilot applies .github/
# copilot-instructions.md and any .github/instructions file whose applyTo covers everything. A dist
# that grows through one of these must show in the footprint, not be absorbed by -Update.
function Get-ImportTargets([string]$Text) {
    $targets = New-Object Collections.ArrayList
    $inFence = $false
    foreach ($line in $Text.Split([char]10)) {
        if ($line -match '^\s*(```|~~~)') { $inFence = -not $inFence; continue }
        if ($inFence) { continue }
        $plain = [regex]::Replace($line, '`[^`]*`', '')
        foreach ($m in [regex]::Matches($plain, '(?<![\w@./~-])@([^\s<>"''`]+)')) { [void]$targets.Add($m.Groups[1].Value) }
    }
    return ,$targets.ToArray()
}

# The file an import token names inside $Root, or $null (missing, a directory, outside the dist).
function Resolve-ImportPath([string]$FromFile, [string]$Target, [string]$Root) {
    if ($Target -match '^([~/\\]|[A-Za-z]:)') { return $null }
    $candidates = @($Target)
    $trimmed = $Target.TrimEnd('.', ',', ';', ':', '!', '?', ')')
    if ($trimmed -ne $Target -and $trimmed) { $candidates += $trimmed }
    foreach ($candidate in $candidates) {
        try {
            $full = [IO.Path]::GetFullPath([IO.Path]::Combine([IO.Path]::GetDirectoryName($FromFile), $candidate.Replace('/', '\')))
        } catch { continue }
        if ($full.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase) -and [IO.File]::Exists($full)) { return $full }
    }
    return $null
}

function Get-RelativePath([string]$Root, [string]$Full) {
    return $Full.Substring($Root.Length).TrimStart('\', '/').Replace('\', '/')
}

# --- D2/D4: measure all dists, derive totals, and issue advisory warnings -----------------------
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('context-footprint-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($tempRoot)
try {
    $distData = [ordered]@{}
    $derived = [ordered]@{}
    foreach ($dist in @('dotnet', 'angular', 'monorepo')) {
        $root = [IO.Path]::GetFullPath((Join-Path $distBase $dist)).TrimEnd('\', '/')
        if (-not (Test-Path -LiteralPath $root)) { throw "FATAL: missing dist/$dist -- rebuild first." }
        $groups = [ordered]@{
            'static.claude'  = [Collections.ArrayList]@()
            'static.copilot' = [Collections.ArrayList]@()
            'instructed'     = [Collections.ArrayList]@()
            'session'        = [Collections.ArrayList]@()
            'prompt'         = [Collections.ArrayList]@()
            'ondemand-info'  = [Collections.ArrayList]@()
        }

        # Claude Code loads the framework bridge (.claude/rules/framework.md) and the two files it imports. Copilot CLI loads the
        # bridge natively as literal text, beside AGENTS.md and the carrier (measured on 1.0.118); no CLAUDE.md ships.
        $frameworkRules = '.github/instructions/framework-rules.instructions.md'
        $bridge = '.claude/rules/framework.md'
        foreach ($relative in @($bridge, 'AGENTS.md', $frameworkRules)) {
            [void]$groups['static.claude'].Add((New-ItemRecord $relative (Get-ByteCount (Join-Path $root $relative))))
        }
        foreach ($relative in @($bridge, 'AGENTS.md')) {
            [void]$groups['static.copilot'].Add((New-ItemRecord $relative (Get-ByteCount (Join-Path $root $relative))))
        }
        [void]$groups['static.copilot'].Add((New-ItemRecord $frameworkRules (Get-ByteCount (Join-Path $root $frameworkRules))))

        # B3: whatever the bridge imports (recursively, each file once), plus the always-loaded files.
        $counted = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($relative in @($bridge, 'AGENTS.md', $frameworkRules)) { [void]$counted.Add((Join-Path $root $relative).Replace('/', '\')) }
        $visited = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        $queue = New-Object Collections.Queue
        $queue.Enqueue((Join-Path $root $bridge).Replace('/', '\'))
        while ($queue.Count -gt 0) {
            $current = [string]$queue.Dequeue()
            if (-not $visited.Add($current)) { continue }
            foreach ($target in (Get-ImportTargets (Get-NormalizedText $current))) {
                $imported = Resolve-ImportPath $current $target $root
                if (-not $imported) { continue }
                if ($counted.Add($imported)) {
                    [void]$groups['static.claude'].Add((New-ItemRecord (Get-RelativePath $root $imported) (Get-ByteCount $imported)))
                }
                $queue.Enqueue($imported)
            }
        }
        $rulesDir = Join-Path $root '.claude/rules'
        if (Test-Path -LiteralPath $rulesDir -PathType Container) {
            foreach ($file in (Get-DirItems $rulesDir @{ Filter = '*.md'; File = $true; Recurse = $true; Force = $true })) {
                if ($counted.Add($file.FullName)) {
                    [void]$groups['static.claude'].Add((New-ItemRecord (Get-RelativePath $root $file.FullName) (Get-ByteCount $file.FullName)))
                }
            }
        }
        $copilotCounted = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($relative in @($bridge, 'AGENTS.md', $frameworkRules)) { [void]$copilotCounted.Add((Join-Path $root $relative).Replace('/', '\')) }
        $copilotFiles = @()
        $copilotRepoFile = Join-Path $root '.github/copilot-instructions.md'
        if ([IO.File]::Exists($copilotRepoFile)) { $copilotFiles += $copilotRepoFile }
        $instructionsDir = Join-Path $root '.github/instructions'
        if (Test-Path -LiteralPath $instructionsDir -PathType Container) {
            foreach ($file in (Get-DirItems $instructionsDir @{ Filter = '*.instructions.md'; File = $true; Force = $true })) {
                $text = Get-NormalizedText $file.FullName
                if ($text -match '(?s)\A---\n(.*?)\n---\n') {
                    $frontmatter = $Matches[1]
                    if ($frontmatter -match '(?m)^applyTo:\s*(.+?)\s*$') {
                        $globs = @($Matches[1] -split '\s*,\s*' | ForEach-Object { $_.Trim('"', "'", ' ') })
                        if ($globs -contains '**' -or $globs -contains '**/*') { $copilotFiles += $file.FullName }
                    }
                }
            }
        }
        foreach ($full in $copilotFiles) {
            $full = $full.Replace('/', '\')
            if ($copilotCounted.Add($full)) {
                [void]$groups['static.copilot'].Add((New-ItemRecord (Get-RelativePath $root $full) (Get-ByteCount $full)))
            }
        }
        $instructedFiles = @((Get-Item -LiteralPath (Join-Path $root 'FRAMEWORK-CONTEXT.md') -Force -ErrorAction SilentlyContinue))
        $instructedFiles += @(Get-DirItems (Join-Path $root 'docs') @{ Filter = '*.md'; File = $true; Recurse = $true; Force = $true })
        foreach ($file in $instructedFiles) {
            $relative = $file.FullName.Substring($root.Length).TrimStart('\', '/').Replace('\', '/')
            $path = Join-Path $root $relative
            if (Test-Path -LiteralPath $path) {
                [void]$groups['instructed'].Add((New-ItemRecord $relative (Get-ByteCount $path)))
            }
        }

        $manifestFiles = @()
        foreach ($skillDir in (Get-DirItems (Join-Path $root '.claude/skills') @{ Directory = $true })) {
            $manifestFiles += Get-DirItems $skillDir.FullName @{ Filter = 'SKILL.md'; File = $true }
        }
        foreach ($sub in @('.claude/commands', '.claude/agents')) {
            $manifestFiles += Get-DirItems (Join-Path $root $sub) @{ Filter = '*.md'; File = $true }
        }
        $manifestRecords = @()
        foreach ($file in $manifestFiles) {
            $relative = $file.FullName.Substring($root.Length).TrimStart('\', '/').Replace('\', '/')
            $manifestRecords += [ordered]@{ path = $relative; file = $file }
        }
        foreach ($record in (Sort-ItemRecords $manifestRecords)) {
            $parts = Split-Frontmatter $record.file.FullName
            [void]$groups['static.claude'].Add((New-ItemRecord ($record.path + '#frontmatter') $parts[0]))
            [void]$groups['ondemand-info'].Add((New-ItemRecord ($record.path + '#body') $parts[1]))
        }

        $sessionChars = Invoke-HookFixture $dist 'session-start' 'bootstrap-overdue' '{"hook_event_name":"SessionStart"}' $tempRoot
        [void]$groups['session'].Add((New-ItemRecord 'fixture/session-start' $sessionChars))
        foreach ($name in $prompts.Keys) {
            $event = '{"hook_event_name":"UserPromptSubmit","prompt":"' + $prompts[$name] + '"}'
            $chars = Invoke-HookFixture $dist 'route-prompt' $name $event $tempRoot
            [void]$groups['prompt'].Add((New-ItemRecord ("fixture/route-prompt/$name") $chars))
        }
        foreach ($group in @($groups.Keys)) {
            $groups[$group] = Sort-ItemRecords $groups[$group]
        }

        $distData[$dist] = $groups
        $claudeTotal = Get-CharsSum $groups['static.claude']
        $copilotTotal = Get-CharsSum $groups['static.copilot']
        $promptMaximum = Get-CharsMax $groups['prompt']
        $derived[$dist] = [ordered]@{
            'static.claude.chars'  = [int]$claudeTotal
            'static.claude.tok'    = [int][Math]::Round($claudeTotal / 4.0)
            'static.copilot.chars' = [int]$copilotTotal
            'static.copilot.tok'   = [int][Math]::Round($copilotTotal / 4.0)
            'prompt.max.chars'     = [int]$promptMaximum
            'prompt.max.tok'       = [int][Math]::Round($promptMaximum / 4.0)
        }
    }

    $dotnetClaude = Get-CharsSum $distData.dotnet['static.claude']
    $angularClaude = Get-CharsSum $distData.angular['static.claude']
    $monorepoClaude = Get-CharsSum $distData.monorepo['static.claude']
    $largestSingle = [Math]::Max($dotnetClaude, $angularClaude)
    $derived['monorepo-claude-ratio-permille'] = [int][Math]::Round(1000 * $monorepoClaude / $largestSingle)

    $document = [ordered]@{
        'schema-version' = 2
        'engine' = 'powershell'
        'generated-by' = 'scripts/context-footprint.ps1'
        'counting-rule' = 'LF-normalized UTF-8 bytes; ~tok = round(chars/4)'
        'ceilings' = [ordered]@{
            'static.claude.single-stack.chars' = 40000
            'static.claude.monorepo.chars' = 48000
            'monorepo-claude-ratio-permille' = 1500
        }
        'dists' = $distData
        'derived' = $derived
        '_notes' = @(
            'Claude frontmatter is a stable over-approximation of harness injection.',
            'Copilot skill frontmatter and .agent.md wrapper consumption are unverified; B-17 instructions join static.copilot when added.',
            'ondemand-info is reported but never policy-gated.',
            'Token values are chars÷4 approximations.'
        )
    }
    $json = (ConvertTo-CanonicalJson $document) + $lf

    # B-110: the ceilings are LIMITS, not advice. Before this they emitted WARN and never set a
    # non-zero exit, so the only failing condition was baseline drift -- and the documented remedy
    # for drift is -Update, which accepts whatever the new numbers are. "Change, -Update, commit"
    # therefore absorbed a breach silently while printing a clean run. Checked BEFORE the -Update
    # write so a breach never leaves a rewritten baseline behind.
    $breaches = @()
    foreach ($dist in @('dotnet', 'angular')) {
        $n = $derived[$dist]['static.claude.chars']
        if ($n -gt 40000) { $breaches += "$dist static.claude is $n chars, ceiling 40000 (over by $($n - 40000))." }
    }
    $n = $derived.monorepo['static.claude.chars']
    if ($n -gt 48000) { $breaches += "monorepo static.claude is $n chars, ceiling 48000 (over by $($n - 48000))." }
    $r = $derived['monorepo-claude-ratio-permille']
    if ($r -gt 1500) { $breaches += "monorepo always-loaded instructions are ${r} permille of the larger single-stack, ceiling 1500." }

    # B-158: state the remaining headroom on every run, not only the overshoot on a failing one.
    # The ceilings are hard failures (B-110), which is right, but the only signal they ever gave was
    # a release stopping -- discovery-by-refusal. Measured 2026-08-21: dotnet had 499 chars of
    # headroom (1.2%) and monorepo 83 (0.17%), while the mean shipped skill frontmatter is 689 chars.
    # Anyone adding a paragraph to CLAUDE.md, a rule to the carrier, or a skill was already
    # near-blocked and had no way to know until the gate fired.
    foreach ($dist in @('dotnet', 'angular', 'monorepo')) {
        $limit = if ($dist -eq 'monorepo') { 48000 } else { 40000 }
        $used = $derived[$dist]['static.claude.chars']
        $left = $limit - $used
        # Decimal arithmetic avoids the PS5/.NET Framework versus PS7/.NET binary midpoint split
        # (3.735 rendered as 3.74 versus 3.73). F2 retains the two-digit public output contract.
        $pctValue = ([decimal]100 * [decimal]$left) / [decimal]$limit
        $pct = $pctValue.ToString('F2', [Globalization.CultureInfo]::InvariantCulture)
        Write-Output ("HEADROOM {0,-9} static.claude {1} / {2} chars, {3} left ({4}%)" -f $dist, $used, $limit, $left, $pct)
    }

    # @(...) guard: under Windows PowerShell 5.1 a bare .Count on a single-element pipeline result
    # returns $null (the v0.41.0 RCA).
    if (@($breaches).Count -gt 0) {
        foreach ($b in $breaches) {
            Write-Output $(if ($AllowCeilingBreach) { "WARN (CEILING WAIVED): $b" } else { "FAIL: $b" })
        }
        if (-not $AllowCeilingBreach) {
            Write-Output 'FAIL: context footprint exceeds a declared ceiling. Raising a ceiling is a deliberate decision -- edit it here and record why -- or pass -AllowCeilingBreach to waive this run.'
            exit 1
        }
    }

    if ($Update) {
        try {
            [IO.File]::WriteAllText($baseline, $json, $utf8)
        } catch [System.IO.IOException], [System.UnauthorizedAccessException] {
            throw "FATAL: could not write ${baseline}: $($_.Exception.Message)"
        }
        Write-Output 'UPDATED: meta/context-footprint.json'
        exit 0
    }
    $expected = Get-NormalizedText $baseline
    if ($expected -cne $json) {
        Write-Output 'FAIL: context footprint differs from meta/context-footprint.json. Review the change, then run -Update.'
        exit 1
    }
    Write-Output 'OK: context footprint matches meta/context-footprint.json.'
    exit 0
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    if ($_.Exception.Message.StartsWith('FATAL:')) { exit 2 }
    exit 1
} finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}
