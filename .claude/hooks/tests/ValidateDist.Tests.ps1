# B-92 executable red-tests. These use real composed dists: synthetic JSON fixtures hid the prior
# false greens. Every child is bound explicitly to THIS PowerShell host so a native Windows
# PowerShell 5.1 run cannot silently upgrade its evidence to pwsh.
#
# -Only runs a SINGLE case by name. It exists so this file can dispatch itself: with no -Only the
# script becomes a driver that runs one child process per case, several at a time, and aggregates.
# Every case already builds its own temp dist copy and cleans it up, so the cases were independent
# long before they were run that way. A child process rather than a runspace is deliberate: each
# case invokes the validator and mutates its own tree, so process isolation makes "independent"
# true rather than hoped-for.
# Set VALIDATE_DIST_TESTS_THROTTLE=1 to force the old sequential behaviour when diagnosing.
param(
    [string]$Only,
    [switch]$DriverProbe,
    [int]$ProbeChildExit = 0,
    [ValidateSet('valid','missing','zero','ambiguous')][string]$ProbeSummary = 'valid'
)
. (Join-Path $PSScriptRoot '_HookHarness.ps1')
. (Join-Path $PSScriptRoot '_MutationHelper.ps1')
Reset-Tests
$hostProcess = Get-Process -Id $PID -ErrorAction Stop
Write-Host ("HOST executable={0}; version={1}" -f $hostProcess.Path, $PSVersionTable.PSVersion)
$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$validator = Join-Path $repo 'scripts\validate-dist.ps1'
$scratch = @()
Remove-StaleTestScratchTrees

function New-DistCopy {
    param([string]$Prefix = 'validate-dist-', [switch]$PowerShellOnly)
    $root = Join-Path ([IO.Path]::GetTempPath()) ($Prefix + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'dist\dotnet') -Destination $root -Recurse
    $script:scratch += $root
    $dist = Join-Path $root 'dotnet'

    # dist/ is deliberately not rebuilt by this source-only test change. Overlay the two current
    # registration sources so focused check-8 fixtures exercise the current 12-handler contract rather
    # than a previous released schema. The final release rebuild proves normal composition.
    Copy-Item -LiteralPath (Join-Path $repo 'src\stacks\dotnet\files\.claude\settings.json') -Destination (Join-Path $dist '.claude\settings.json') -Force
    Copy-Item -LiteralPath (Join-Path $repo 'src\core\.github\hooks\hooks.json') -Destination (Join-Path $dist '.github\hooks\hooks.json') -Force

    if ($PowerShellOnly) {
        # Build the post-retirement topology in scratch without mutating generated dist/. The
        # released dist remains the input for every check that does not depend on shell retirement.
        Get-ChildItem -LiteralPath $dist -Recurse -Force -File -Filter *.sh | Remove-Item -Force
        foreach ($workflow in @('docs-sync-check.yml','template-ci.yml')) {
            Copy-Item -LiteralPath (Join-Path $repo "src\core\.github\workflows\$workflow") -Destination (Join-Path $dist ".github\workflows\$workflow") -Force
        }
    }
    return $root
}
function New-ValidatorRepoCopy {
    # Marker inventory derives from authoring src/, so its red fixture needs an isolated source tree
    # as well as an isolated dist. Never mutate the live shared snippets during a test run.
    # -Infix goes into the folder name (a checkout path holding brackets, say).
    param([string]$Infix = '')
    $root = Join-Path ([IO.Path]::GetTempPath()) ('validate-dist-repo-' + $Infix + [guid]::NewGuid().ToString('N'))
    foreach ($dir in @('scripts','src','dist','meta')) { New-Item -ItemType Directory -Path (Join-Path $root $dir) -Force | Out-Null }
    Copy-Item -LiteralPath (Join-Path $repo 'meta\rail-sync.json') -Destination (Join-Path $root 'meta') -ErrorAction SilentlyContinue
    Copy-Item -LiteralPath (Join-Path $repo 'scripts\validate-dist.ps1') -Destination (Join-Path $root 'scripts')
    Copy-Item -LiteralPath (Join-Path $repo 'scripts\meta-denylist.txt') -Destination (Join-Path $root 'scripts')
    Copy-Item -LiteralPath (Join-Path $repo 'src\core') -Destination (Join-Path $root 'src') -Recurse
    foreach ($stack in @('dotnet','angular','monorepo')) {
        $target = Join-Path $root "src\stacks\$stack"
        New-Item -ItemType Directory -Path $target -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $repo "src\stacks\$stack\snippets") -Destination $target -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $repo 'dist\dotnet') -Destination (Join-Path $root 'dist') -Recurse
    $script:scratch += $root
    return $root
}
function Invoke-Validator {
    param(
        [string]$Root,
        [string]$Check,
        [switch]$CombineSelectors
    )
    # Each focused case names the check that owns its planted defect.
    # Passed as an ARGUMENT, never an environment variable: an inherited ambient switch could
    # silently downgrade a run that asked for full validation (sol's review of this change).
    $argv = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$validator,'dotnet',$Root)
    if ($CombineSelectors) { $argv += '--content-only' }
    if ($Check) { $argv += @('-Check',$Check) }
    $out = & (Get-Process -Id $PID).Path @argv 2>&1; $code = $LASTEXITCODE
    return [pscustomobject]@{ Exit=$code; Out=($out -join "`n") }
}
function Assert-Case {
    param([string]$Name, [scriptblock]$Mutate, [string]$Finding, [string]$Check, [switch]$Green, [switch]$PowerShellOnly, [string[]]$AlsoPattern=@())
    $root = New-DistCopy -PowerShellOnly:$PowerShellOnly
    & $Mutate (Join-Path $root 'dotnet')
    $r = Invoke-Validator -Root $root -Check $Check
    Write-Host "[ValidateDist powershell $Name] EXIT=$($r.Exit)"; Write-Host $r.Out
    Assert ($r.Out -match '(?m)^(OK|FAIL):') "$Name did not reach a validator check: $($r.Out)"
    Assert ($r.Out -match [regex]::Escape($Finding)) "$Name did not emit its target finding '$Finding': $($r.Out)"
    foreach($pattern in $AlsoPattern){ Assert ($r.Out -match $pattern) "$Name did not match additional evidence '$pattern': $($r.Out)" }
    if ($Green) { Assert ($r.Exit -eq 0) "$Name should be green, got EXIT=$($r.Exit)" }
    else { Assert ($r.Exit -ne 0) "$Name should be red, got EXIT=0" }
}
function Replace-Text { param($Path,$Find,$Replace) $t=[IO.File]::ReadAllText($Path); [IO.File]::WriteAllText($Path,$t.Replace($Find,$Replace)) }

# Build the dispatch list from PowerShell's own AST, not a line-shaped regex. A case registration
# may sit after a conditional on the same line, and the old `^\s*It` regex silently omitted it from
# the driver. Every registration must have a literal name, and two It blocks may not share a name.
# Those constraints make "every registered case was dispatched once" a checked property rather
# than an assumption about source formatting.
function Get-RegisteredCaseNames {
    $tokens = $null; $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $PSCommandPath, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) {
        throw "dispatcher cannot parse its own suite: $($parseErrors[0].Message)"
    }
    $calls = @($ast.FindAll({
        param($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
            $node.GetCommandName() -eq 'It'
    }, $true))
    $itNames = @()
    foreach ($call in $calls) {
        if ($call.CommandElements.Count -lt 2 -or
            $call.CommandElements[1] -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) {
            throw "dispatcher found a non-literal $($call.GetCommandName()) registration at line $($call.Extent.StartLineNumber)"
        }
        $name = $call.CommandElements[1].Value
        $itNames += $name
    }
    $duplicateIts = @($itNames | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name)
    if ($duplicateIts.Count -gt 0) {
        throw "dispatcher found duplicate It registration(s): $($duplicateIts -join ', ')"
    }
    return @($itNames | Select-Object -Unique)
}

function Start-ValidateDistChild {
    param([string]$Executable, [string[]]$Arguments)
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $Executable
    # ProcessStartInfo has no ArgumentList on Windows PowerShell 5.1. These arguments are all
    # generated by this driver and contain no embedded quotes; quoting each one preserves case
    # names and self paths with spaces on both native PowerShell hosts.
    $startInfo.Arguments = (($Arguments | ForEach-Object {
        $argument = [string]$_
        if ($argument -match '[\s"]') { '"' + $argument.Replace('"','\"') + '"' } else { $argument }
    }) -join ' ')
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    [void]$process.Start()
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    return [pscustomobject]@{ Proc=$process; StdOutTask=$stdoutTask; StdErrTask=$stderrTask }
}

# Child-process startup and dist copying dominate the remaining cost. Cap concurrency at eight and
# scale to the host so a small Windows runner is not over-subscribed into slower-than-sequential work.
$throttle = if ($env:VALIDATE_DIST_TESTS_THROTTLE) { [int]$env:VALIDATE_DIST_TESTS_THROTTLE }
            else { [Math]::Max(2, [Math]::Min(8, [Environment]::ProcessorCount)) }
if (-not $Only) {
    # ---- driver: one child per case, $throttle at a time -------------------------------------
    # Case names are read back out of the AST rather than kept in a second list, so a case can
    # never be added and silently not dispatched -- including registrations that are not the first
    # token on their source line.
    $self = $PSCommandPath
    $exe  = (Get-Process -Id $PID).Path

    if (-not $DriverProbe) {
        # Exercise the real parent/child boundary before the normal case queue. The synthetic child
        # emits one coherent success summary twice: once with exit 0 (green control), then with exit
        # 7 (the planted process-result defect). This is deliberately a process probe, not copied
        # classification logic, so removing the child-exit authority below turns the second probe
        # green and fails this suite.
        $probes = @(
            [pscustomobject]@{ Summary='valid'; Exit=0; Expected=0 },
            [pscustomobject]@{ Summary='valid'; Exit=7; Expected=1 },
            [pscustomobject]@{ Summary='missing'; Exit=0; Expected=1 },
            [pscustomobject]@{ Summary='zero'; Exit=0; Expected=1 },
            [pscustomobject]@{ Summary='ambiguous'; Exit=0; Expected=1 }
        )
        foreach ($probe in $probes) {
            $probeOutput = & $exe -NoProfile -ExecutionPolicy Bypass -File $self -DriverProbe `
                -ProbeChildExit $probe.Exit -ProbeSummary $probe.Summary 2>&1
            $probeStatus = [int]$LASTEXITCODE
            $probeText = ($probeOutput -join "`n")
            if ($probe.Expected -eq 0) {
                Assert ($probeStatus -eq 0) "driver boundary exit-0 control was not green: EXIT=$probeStatus; $probeText"
            } else {
                Assert ($probeStatus -ne 0) "driver boundary $($probe.Summary)/exit-$($probe.Exit) was accepted as green: EXIT=$probeStatus; $probeText"
                Assert ($probeText -match ("DRIVER_BOUNDARY summary={0} classified=FAIL" -f $probe.Summary)) `
                    "driver boundary did not classify $($probe.Summary)/exit-$($probe.Exit) as one failed case: $probeText"
            }
        }
    }

    if ($DriverProbe) {
        $caseNames = @('__driver-boundary-probe__')
    } else {
        try { $caseNames = @(Get-RegisteredCaseNames) }
        catch { [Console]::Error.WriteLine("ValidateDist.Tests: $($_.Exception.Message)"); exit 1 }
    }
    if ($caseNames.Count -eq 0) { Write-Host 'ValidateDist.Tests: dispatcher found ZERO cases -- the suite is broken, not clean.'; exit 1 }
    $queue = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    $caseNames | ForEach-Object { $queue.Enqueue($_) }
    $running = @(); $results = @{}
    while ($queue.Count -gt 0 -or $running.Count -gt 0) {
        while ($queue.Count -gt 0 -and $running.Count -lt $throttle) {
            $name = $queue.Dequeue()
            # Every case name contains spaces and colons, so quote it while building the native
            # ProcessStartInfo command line; otherwise -Only binds to only its first word.
            $childArgs = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$self,'-Only',$name)
            if ($DriverProbe) { $childArgs += @('-ProbeChildExit', [string]$ProbeChildExit, '-ProbeSummary', $ProbeSummary) }
            $p = Start-ValidateDistChild -Executable $exe -Arguments $childArgs
            $running += [pscustomobject]@{ Name=$name; Child=$p }
        }
        Start-Sleep -Milliseconds 200
        foreach ($r in @($running | Where-Object { $_.Child.Proc.HasExited })) {
            $results[$r.Name] = $r; $running = @($running | Where-Object { $_ -ne $r })
        }
    }
    # Replay in declaration order so output is deterministic regardless of completion order.
    $pass=0; $fail=0; $skip=0
    foreach ($name in $caseNames) {
        $r = $results[$name]
        try {
            $r.Child.Proc.WaitForExit()
            $text = $r.Child.StdOutTask.GetAwaiter().GetResult()
            $err  = $r.Child.StdErrTask.GetAwaiter().GetResult()
            # Strip the child's own summary line; this driver prints one aggregate summary instead.
            $lines = @($text -split "`r?`n" | Where-Object { $_ -notmatch '^ValidateDist\.Tests \(B-92\):' })
            $lines | Where-Object { $_ -ne '' } | ForEach-Object { Write-Host $_ }
            $summaryMatches = [regex]::Matches($text, '(?m)^ValidateDist\.Tests \(B-92\): (\d+) passed, (\d+) failed, (\d+) skipped\s*$')
            $r.Child.Proc.Refresh()
            $childExit = [int]$r.Child.Proc.ExitCode
            if ($summaryMatches.Count -ne 1) {
                # Missing or ambiguous summaries cannot establish a verdict. Count one failed case and
                # retain stderr so a parser/child-start failure remains distinguishable from bad content.
                Write-Host ("[FAIL] {0} -- child summary count was {1}, expected exactly one (exit {2}). stderr: {3}" -f $name, $summaryMatches.Count, $childExit, $err.Trim())
                if ($DriverProbe) { Write-Host ("DRIVER_BOUNDARY summary={0} classified=FAIL" -f $ProbeSummary) }
                $fail++
            } else {
                $match = $summaryMatches[0]
                $cp = [int]$match.Groups[1].Value; $cf = [int]$match.Groups[2].Value; $cs = [int]$match.Groups[3].Value
                $verdictCount = $cp + $cf + $cs
                if ($verdictCount -ne 1) {
                    # Each child is handed exactly one case. A zero or multi-verdict summary is therefore
                    # ambiguous and must not inflate aggregate pass/fail/skip counts.
                    Write-Host ("[FAIL] {0} -- child reported {1} verdicts, expected exactly one (exit {2}). stderr: {3}" -f $name, $verdictCount, $childExit, $err.Trim())
                    if ($DriverProbe) { Write-Host ("DRIVER_BOUNDARY summary={0} classified=FAIL" -f $ProbeSummary) }
                    $fail++
                } elseif ($childExit -ne 0) {
                    # Process status is authoritative at this boundary. Replace the child's claimed
                    # verdict with one failure rather than adding a second failure to its counters.
                    Write-Host ("[FAIL] {0} -- child exited {1}; its summary was not accepted" -f $name, $childExit)
                    if ($DriverProbe) { Write-Host ("DRIVER_BOUNDARY summary={0} classified=FAIL" -f $ProbeSummary) }
                    $fail++
                } else {
                    $pass += $cp; $fail += $cf; $skip += $cs
                    if ($DriverProbe) { Write-Host ("DRIVER_BOUNDARY summary={0} classified=PASS" -f $ProbeSummary) }
                }
            }
        } finally {
            $r.Child.Proc.Dispose()
        }
    }
    if ($global:AtlEmitCaseCount) { Write-Host ("CASE_COUNT {0}" -f ($pass + $fail)) }
    Write-Host ("ValidateDist.Tests (B-92): {0} passed, {1} failed, {2} skipped" -f $pass, $fail, $skip)
    exit $fail
}
# ---- child: run exactly the one case named by -Only ------------------------------------------
$__origIt = ${function:It}
function It { param([string]$Name, [scriptblock]$Body) if ($Name -ne $Only) { return }; & $__origIt $Name $Body }

if ($Only -eq '__driver-boundary-probe__') {
    switch ($ProbeSummary) {
        'missing' { }
        'zero' { Write-Host 'ValidateDist.Tests (B-92): 0 passed, 0 failed, 0 skipped' }
        'ambiguous' {
            Write-Host 'ValidateDist.Tests (B-92): 1 passed, 0 failed, 0 skipped'
            Write-Host 'ValidateDist.Tests (B-92): 1 passed, 0 failed, 0 skipped'
        }
        default { Write-Host 'ValidateDist.Tests (B-92): 1 passed, 0 failed, 0 skipped' }
    }
    exit $ProbeChildExit
}

try {
    It 'case 1: settings.json with zero handlers fails check 8' { Assert-Case 'zero-settings' { param($d) $p=Join-Path $d '.claude\settings.json'; $t=[IO.File]::ReadAllText($p); [IO.File]::WriteAllText($p,[regex]::Replace($t,'"command"','"commandX"',6)) } 'settings.json : registration file yields zero handlers' 'hook-registration' }
    It 'case 3: an absolute registration fails check 8' { Assert-Case 'absolute' { param($d) Replace-Text (Join-Path $d '.claude\settings.json') '.claude/hooks/session-start.ps1' 'C:/definitely-missing/session-start.ps1' } 'is an absolute path' 'hook-registration' }
    It 'case 4: a quoted missing -File target fails check 8' { Assert-Case 'quoted-missing' { param($d) Replace-Text (Join-Path $d '.claude\settings.json') '.claude/hooks/session-start.ps1' '\".claude/hooks/definitely missing.ps1\"' } 'does not exist in this dist' 'hook-registration' }
    It 'case 5: a quoted real -File target stays green' { Assert-Case 'quoted-real' { param($d) Replace-Text (Join-Path $d '.claude\settings.json') '.claude/hooks/session-start.ps1' '\".claude/hooks/session-start.ps1\"' } 'exactly 10 PowerShell hook registrations resolve' 'hook-registration' -Green }
    It 'case 6: a Copilot entry without its PowerShell command fails check 8' { Assert-Case 'missing-copilot-powershell' { param($d) $p=Join-Path $d '.github\hooks\hooks.json'; $t=[IO.File]::ReadAllText($p); $t=(New-Object regex('\s*"powershell":\s*"[^"]+",?')).Replace($t,'',1); [IO.File]::WriteAllText($p,$t) } 'hook entry must have one non-empty powershell command' 'hook-registration' -AlsoPattern @('expected exactly 5 PowerShell entries, found 4','expected exactly 10 PowerShell handlers, found 9') }
    It 'case 7: an unrelated command object does not change registration scoping' { Assert-Case 'unrelated-command' { param($d) $p=Join-Path $d '.claude\settings.json'; $t=[IO.File]::ReadAllText($p); [IO.File]::WriteAllText($p,$t.Replace('"hooks": {','"unrelated": { "type": "command" },' + [Environment]::NewLine + '  "hooks": {')) } 'exactly 10 PowerShell hook registrations resolve' 'hook-registration' -Green }
    It 'case 8: a Bash key in a Copilot hook fails check 8' {
        Assert-Case 'copilot-bash-key' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            @($doc.hooks.sessionStart)[0] | Add-Member -NotePropertyName bash -NotePropertyValue 'bash .claude/hooks/session-start.sh'
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'Bash hook key remains in PowerShell-only configuration' 'hook-registration'
    }
    It 'case 8b: an extra Copilot PowerShell entry fails exact cardinality' {
        Assert-Case 'extra-copilot-entry' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $entry = @($doc.hooks.sessionStart)[0]
            $doc.hooks.sessionStart = @($entry, $entry)
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'expected exactly 5 PowerShell entries, found 6' 'hook-registration' -AlsoPattern 'expected exactly 10 PowerShell handlers, found 11'
    }
    It 'case 8c: removing Claude defaultShell fails the PowerShell contract' {
        Assert-Case 'missing-default-shell' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $doc.PSObject.Properties.Remove('defaultShell')
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } "defaultShell must be exactly 'powershell'" 'hook-registration'
    }
    It 'case 8d: removing a Claude command hook shell fails the PowerShell contract' {
        Assert-Case 'missing-command-shell' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $firstEvent = @($doc.hooks.PSObject.Properties)[0]
            $firstEvent.Value[0].hooks[0].PSObject.Properties.Remove('shell')
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } "command hook shell must be exactly 'powershell'" 'hook-registration'
    }
    # B-381: a Copilot host that starts a hook outside the repository root (CLI before 1.0.88, VS Code
    # 1.139.1's bundled runtime from a subfolder) fails the relative -File path, and preToolUse then
    # denies every tool. Each hooks.json entry pins "cwd": ".", which those hosts resolve to the root.
    It 'case 8e: a Copilot entry without a repo-root cwd fails check 8' {
        Assert-Case 'copilot-missing-cwd' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            @($doc.hooks.preToolUse)[0].PSObject.Properties.Remove('cwd')
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'Copilot entry must set "cwd": "."' 'hook-registration'
    }
    # B-437: Copilot CLI and VS Code 1.139.1's bundled runtime also run .claude/settings.json; from a
    # subfolder workspace that runtime started a cwd-less entry there and denied every Write/Edit.
    It 'case 8f: a Claude-format entry without a repo-root cwd fails check 8' {
        Assert-Case 'claude-missing-cwd' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            @($doc.hooks.PreToolUse)[0].hooks[0].PSObject.Properties.Remove('cwd')
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'Claude-format entry must set "cwd": "."' 'hook-registration'
    }
    # Claude Code 2.1.312 started no relative -File hook after the agent's Set-Location into a subfolder,
    # with or without "cwd": ".", and wrote the file: the shipped guard was green here and dead there.
    It 'case 8i: a Claude-format entry without the session-root prefix fails check 8' {
        Assert-Case 'claude-missing-root-prefix' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $entry = @($doc.hooks.SessionStart)[0].hooks[0]
            $entry.command = ([string]$entry.command) -replace '^if \(\$env:CLAUDE_PROJECT_DIR\) \{[^}]*\} ; ', ''
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'Claude-format entry must start with the session-root prefix' 'hook-registration'
    }
    # A guard that cannot start must refuse the write: Claude Code carries a write out when a hook fails
    # to start or times out, and an interpreter that is not found exits 0 through a bare `exit $LASTEXITCODE`.
    It 'case 8j: a guard entry without onFailure block fails check 8' {
        Assert-Case 'claude-guard-fails-open' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            @($doc.hooks.PreToolUse)[0].hooks[0].PSObject.Properties.Remove('onFailure')
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'the guard entry must set "onFailure": "block"' 'hook-registration'
    }
    It 'case 8k: a guard command without the missing-interpreter exit fails check 8' {
        Assert-Case 'claude-guard-bare-exit' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $entry = @($doc.hooks.PreToolUse)[0].hooks[0]
            $entry.command = ([string]$entry.command) -replace ' ; if \(\$null -eq \$LASTEXITCODE\) \{.*\} ; exit \$LASTEXITCODE$', ' ; exit $LASTEXITCODE'
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
        } 'the guard command must end with the missing-interpreter exit' 'hook-registration'
    }
    # B-464 D1: check 8 counted handlers and validated each one's interpreter and target, but never which
    # script sits on which event, the matcher or the timeout. Every mutant below stayed green on the unfixed
    # validator while its hook silently never ran (or ran on the wrong event, or was killed early).
    # Claude Code fires a 'Write|Edit' group on neither a NotebookEdit nor any tool it does not list, so the
    # guard never read a notebook cell's source (Claude Code 2.1.312, 2026-11-04).
    It 'case 8g: a guard group whose matcher leaves out NotebookEdit fails check 8' {
        Assert-Case 'guard-matcher-without-notebook-edit' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $t = [IO.File]::ReadAllText($path)
            $m = [regex]::Replace($t, '(?s)("matcher":\s*)"Write\|Edit\|NotebookEdit"(,\s*"hooks":\s*\[\s*\{\s*"type":\s*"command",\s*"command":\s*"[^"]*guard\.ps1)', '$1"Write|Edit"$2')
            Assert ($m -ne $t) 'fixture did not find the guard group matcher'
            [IO.File]::WriteAllText($path, $m)
        } "PreToolUse matcher must be exactly 'Write|Edit|NotebookEdit', found 'Write|Edit'" 'hook-registration'
    }
    It 'case 8h: a misspelt Claude event name fails check 8' {
        Assert-Case 'claude-event-sessionstartt' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"SessionStart": [')) 'fixture has no SessionStart event'
            Replace-Text $path '"SessionStart": [' '"SessionStartt": ['
        } "unexpected hook event 'SessionStartt'" 'hook-registration' -AlsoPattern "hook event 'SessionStart' is not registered"
    }
    It 'case 8i: the guard and session-start commands swapped between Copilot events fail check 8' {
        Assert-Case 'copilot-guard-session-start-swapped' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            $t = [IO.File]::ReadAllText($path)
            Assert ($t.Contains('session-start.ps1') -and $t.Contains('guard.ps1')) 'fixture lacks the session-start or guard command'
            [IO.File]::WriteAllText($path, $t.Replace('session-start.ps1', '@@SWAP@@').Replace('guard.ps1', 'session-start.ps1').Replace('@@SWAP@@', 'guard.ps1'))
        } 'event ''preToolUse'' handler 1 must run .claude/hooks/guard.ps1' 'hook-registration' -AlsoPattern 'event ''sessionStart'' handler 1 must run .claude/hooks/session-start.ps1'
    }
    It 'case 8j: a Copilot prompt event renamed to userPromptSubmit fails checks 8 and 13' {
        Assert-Case 'copilot-user-prompt-submit' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"userPromptSubmitted"')) 'fixture has no userPromptSubmitted event'
            Replace-Text $path '"userPromptSubmitted"' '"userPromptSubmit"'
        } "unexpected hook event 'userPromptSubmit'" 'hook-registration,prompt-hook-cardinality' -AlsoPattern @("hook event 'userPromptSubmitted' is not registered", 'hooks\.json : no userPromptSubmitted event')
    }
    It 'case 8k: a post-write timeout below the floor fails check 8 in both formats' {
        Assert-Case 'claude-post-write-timeout-below-floor' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"timeout": 90')) 'fixture lacks the 90 s post-write timeout'
            Replace-Text $path '"timeout": 90' '"timeout": 30'
        } 'post-write timeout must be at least 85 s, found 30' 'hook-registration'
        Assert-Case 'copilot-post-write-timeout-below-floor' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"timeoutSec": 120')) 'fixture lacks the 120 s post-write timeout'
            Replace-Text $path '"timeoutSec": 120' '"timeoutSec": 20'
        } 'post-write timeout must be at least 85 s, found 20' 'hook-registration'
    }
    It 'case 8l: a guard timeout below its floor fails check 8' {
        Assert-Case 'copilot-guard-timeout-below-floor' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            $t = [IO.File]::ReadAllText($path)
            $m = [regex]::Replace($t, '(guard\.ps1",\s*"timeoutSec":\s*)10', '${1}2')
            Assert ($m -ne $t) 'fixture did not find the guard timeout'
            [IO.File]::WriteAllText($path, $m)
        } 'guard timeout must be at least 10 s, found 2' 'hook-registration'
    }
    It 'case 8m: a registration without -ExecutionPolicy Bypass fails check 8' {
        Assert-Case 'registration-without-execution-policy' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            $find = '-NoProfile -ExecutionPolicy Bypass -File .claude/hooks/session-start.ps1'
            Assert ([IO.File]::ReadAllText($path).Contains($find)) 'fixture lacks the session-start registration'
            Replace-Text $path $find '-NoProfile -File .claude/hooks/session-start.ps1'
        } 'command omits exact -ExecutionPolicy Bypass' 'hook-registration'
    }
    It 'case 9: a dead documented command fails check 7' { Assert-Case 'dead-doc' { param($d) Replace-Text (Join-Path $d 'README.md') 'scripts/install.ps1' 'scripts/definitely-missing.ps1' } 'dead instructions in shipped docs' 'no-dead-instruction' }
    # -Force is load-bearing: most shipped Markdown lives below dot-directories.
    It 'case 10: no markdown files fails check 7' { Assert-Case 'no-docs' { param($d) Get-ChildItem -LiteralPath $d -Recurse -Filter *.md -Force | Remove-Item -Force } 'no-dead-instruction scanned zero documentation files' 'no-dead-instruction' }
    It 'case 11: an empty tree fails check 6' { Assert-Case 'empty-tree' { param($d) Get-ChildItem -LiteralPath $d -Force | Remove-Item -Recurse -Force } 'no-meta-leak scanned zero files' 'no-meta-leak' }
    It 'case 21: machine-local user paths fail check 6' {
        $fixtures = @(
            @{ Text=('C:' + '\Users\' + 'ExamplePerson\private.txt'); Pattern='[A-Za-z]:[\\/]Users[\\/]' },
            @{ Text=('/ho' + 'me/example-person/private.txt'); Pattern='/home/[^/ \t]+/' },
            @{ Text=('/Us' + 'ers/ExamplePerson/private.txt'); Pattern='/Users/[^/ \t]+/' }
        )
        foreach ($fixture in $fixtures) {
            Assert-Case ('machine-path-' + ($fixture.Text -replace '[^A-Za-z]','-')) {
                param($d) [IO.File]::AppendAllText((Join-Path $d 'README.md'), "`nB109 path fixture: $($fixture.Text)`n")
            } $fixture.Pattern 'no-meta-leak'
        }
    }
    It 'case 38: tracking ids wider than two digits fail check 6' {
        # The denied range was \bB-[0-9]{2}[a-z]?\b, which stops at 99. Ids passed 99 long ago, so a
        # three-digit id shipped inside dist/*/scripts/template-checks.ps1 with no-meta-leak green on
        # it. The range is open-ended now; these fixtures pin three, four and five digits. The
        # assertion names the finding's path prefix, not the pattern text, so a later legitimate
        # change to the pattern does not fail this case with a spurious "target finding" message.
        foreach ($suffix in '152', '1521', '15210') {
            Assert-Case ('tracking-id-' + $suffix) {
                param($d) [IO.File]::AppendAllText((Join-Path $d 'README.md'), "`nTracking id fixture: " + 'B-' + $suffix + "`n")
            } '[no-meta-leak] README.md' 'no-meta-leak'
        }
    }
    It 'case 12: clean PowerShell topology and registrations stay green together' {
        Assert-Case 'clean-powershell-contract' { param($d) } 'exactly 10 PowerShell hook registrations resolve' 'powershell-topology,hook-registration' -Green -PowerShellOnly -AlsoPattern 'PowerShell-only topology: \d+ files scanned'
    }
    It 'case 13: an event whose value is not an array fails check 8' { Assert-Case 'bad-event-shape' { param($d) $p=Join-Path $d '.github\hooks\hooks.json'; $t=[IO.File]::ReadAllText($p); [IO.File]::WriteAllText($p,$t.Replace('"sessionStart": [','"sessionStart": {"invalid":"not-an-array"}, "sessionStartX": [')) } "hook event 'sessionStart' must be an array" 'hook-registration' }
    It 'case 14: an unparseable registration file fails check 8 rather than yielding zero handlers' { Assert-Case 'unparseable' { param($d) [IO.File]::WriteAllText((Join-Path $d '.claude\settings.json'), '{"hooks": {"SessionStart": [ THIS IS NOT JSON') } 'unparseable' 'hook-registration' -AlsoPattern '(?m)^FAIL:' }
    # Windows resolves `.PS1` case-insensitively. The validator deliberately compares every path
    # segment ordinally so a wrong-case registration cannot pass locally and fail after checkout.
    It 'case 16: a registration whose casing differs from the shipped file fails check 8' { Assert-Case 'case-mismatch' { param($d) Replace-Text (Join-Path $d '.claude\settings.json') '.claude/hooks/session-start.ps1' '.claude/hooks/session-start.PS1' } 'does not exist in this dist' 'hook-registration' }

    It 'case 17: a CLAUDE.md that ships fails the full validator' {
        foreach ($shipped in 'CLAUDE.md', 'claude.md', 'CLAUDE.local.md', 'docs/CLAUDE.md') {
            Assert-Case ('shipped-' + $shipped) { param($d) [IO.File]::WriteAllText((Join-Path $d $shipped), "@AGENTS.md`n") } "($shipped); AGENTS.md is the only instruction file" 'carrier-import'
        }
    }
    It 'case 17b: a missing or altered bridge fails the full validator' {
        Assert-Case 'bridge-missing' { param($d) Remove-Item -Force -LiteralPath (Join-Path $d '.claude\rules\framework.md') } '.claude/rules/framework.md is missing from' 'carrier-import'
        Assert-Case 'bridge-one-import' { param($d) [IO.File]::WriteAllText((Join-Path $d '.claude\rules\framework.md'), "@../../AGENTS.md`n") } '.claude/rules/framework.md must hold exactly the two lines' 'carrier-import'
        Assert-Case 'bridge-wrong-path' { param($d) [IO.File]::WriteAllText((Join-Path $d '.claude\rules\framework.md'), "@AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n") } '.claude/rules/framework.md must hold exactly the two lines' 'carrier-import'
        Assert-Case 'bridge-extra-line' { param($d) [IO.File]::AppendAllText((Join-Path $d '.claude\rules\framework.md'), "Always be nice.`n") } '.claude/rules/framework.md must hold exactly the two lines' 'carrier-import'
        Assert-Case 'bridge-carrier-missing' { param($d) Remove-Item -Force -LiteralPath (Join-Path $d '.github\instructions\framework-rules.instructions.md') } 'imports the framework-rules carrier but it is missing' 'carrier-import'
        # The bridge with Windows line endings is the same file to Claude Code.
        Assert-Case 'bridge-crlf' { param($d) [IO.File]::WriteAllText((Join-Path $d '.claude\rules\framework.md'), "@../../AGENTS.md`r`n@../../.github/instructions/framework-rules.instructions.md`r`n") } 'AGENTS.md is the one instruction file; .claude/rules/framework.md imports it' 'carrier-import' -Green
    }
    It 'case 18: a citation to a moved CLAUDE.md section fails the full validator' { Assert-Case 'moved-section-citation' { param($d) $p=Join-Path $d 'README.md'; [IO.File]::AppendAllText($p,"`nPlant: ``CLAUDE.md > SOLID```n") } 'cites CLAUDE.md > SOLID, but CLAUDE.md is missing' 'section-path' }
    It 'case 19: prose after valid finite-registry citations does not become a heading' { Assert-Case 'citation-prose' { param($d) $p=Join-Path $d 'README.md'; [IO.File]::AppendAllText($p,"`nAGENTS.md > Conventions wins on any conflict.`nAGENTS.md > Boy Scout Rule before considering the work complete.`n[AGENTS.md](./AGENTS.md) > Conventions.`n") } 'all registered section-path references resolve' 'section-path' -Green }
    It 'case 20: a missing stack snippet fails marker expansion without touching the live source tree' {
        $isolated = New-ValidatorRepoCopy
        $snippet = Join-Path $isolated 'src\stacks\dotnet\snippets\.github\instructions\framework-rules.instructions.md\lean-test'
        Remove-Item -LiteralPath $snippet -Force
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet (Join-Path $isolated 'dist') -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell missing-marker-expansion] EXIT=$code"; Write-Host $text
        Assert ($code -ne 0) 'missing-marker-expansion should be red'
        Assert ($text.Contains('dotnet : .github/instructions/framework-rules.instructions.md @stack:lean-test resolves to an empty expansion')) "missing-marker-expansion did not name relpath, marker and stack: $text"
    }

    It 'case 20b: a core marker no stack supplies fails single-stack marker expansion; one only another stack supplies passes' {
        $isolated = New-ValidatorRepoCopy
        $agents = Join-Path $isolated 'src\core\AGENTS.md'
        [IO.File]::AppendAllText($agents, "`n<!-- @stack:zz-supplied-by-angular-only -->`n")
        $angularSnippet = Join-Path $isolated 'src\stacks\angular\snippets\AGENTS.md\zz-supplied-by-angular-only'
        [IO.File]::WriteAllText($angularSnippet, "angular only`n")
        $hostExe = (Get-Process -Id $PID).Path
        $validator = Join-Path $isolated 'scripts\validate-dist.ps1'
        $dist = Join-Path $isolated 'dist'
        $out = & $hostExe -NoProfile -ExecutionPolicy Bypass -File $validator dotnet $dist -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        Write-Host "[ValidateDist powershell angular-only-marker] EXIT=$code"
        Assert ($code -eq 0) "a marker supplied by angular only should pass dotnet: $($out -join "`n")"
        [IO.File]::AppendAllText($agents, "`n<!-- @stack:zz-typo-no-supplier -->`n")
        $out = & $hostExe -NoProfile -ExecutionPolicy Bypass -File $validator dotnet $dist -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell unsupplied-marker] EXIT=$code"; Write-Host $text
        Assert ($code -ne 0) 'an unsupplied core marker should be red in single-stack mode'
        Assert ($text.Contains('dotnet : AGENTS.md @stack:zz-typo-no-supplier is supplied by no stack')) "unsupplied marker not named with file, marker and dist: $text"
        Assert (-not $text.Contains('zz-supplied-by-angular-only')) "the angular-only marker was wrongly reported: $text"
    }

    It 'case 20c: a snippet no core marker consumes fails marker expansion' {
        $isolated = New-ValidatorRepoCopy
        [IO.File]::WriteAllText((Join-Path $isolated 'src\stacks\dotnet\snippets\AGENTS.md\zz-orphan-snippet'), "orphan`n")
        $noCore = Join-Path $isolated 'src\stacks\angular\snippets\no-such-core-file.md'
        [void][IO.Directory]::CreateDirectory($noCore)
        [IO.File]::WriteAllText((Join-Path $noCore 'zz-orphan-too'), "orphan`n")
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet (Join-Path $isolated 'dist') -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell orphan-snippet] EXIT=$code"; Write-Host $text
        Assert ($code -ne 0) 'an orphan snippet should be red'
        Assert ($text.Contains('[marker-expansion] dotnet : src/stacks/dotnet/snippets/AGENTS.md/zz-orphan-snippet no core marker consumes')) "orphan snippet not named with its stack and path: $text"
        Assert ($text.Contains('[marker-expansion] angular : src/stacks/angular/snippets/no-such-core-file.md/zz-orphan-too no core marker consumes')) "snippet of a core file that does not exist not named: $text"
    }
    It 'case 20d: a monorepo marker missing its snippet in a file with other monorepo snippets fails; a fallback-only file passes' {
        $isolated = New-ValidatorRepoCopy
        Copy-Item -LiteralPath (Join-Path $repo 'dist\monorepo') -Destination (Join-Path $isolated 'dist') -Recurse
        $dist = Join-Path $isolated 'dist'
        $put = { param($rel, $text) $p = Join-Path $isolated $rel; [void][IO.Directory]::CreateDirectory((Split-Path -Parent $p)); [IO.File]::WriteAllText($p, $text) }
        # Guard: no monorepo snippet at all, so the dotnet+angular concatenation is the intended text.
        & $put 'src\core\zz-fallback.md' "# F`n<!-- @stack:zz-c -->`n"
        & $put 'src\stacks\dotnet\snippets\zz-fallback.md\zz-c' "dotnet c`n"
        & $put 'src\stacks\angular\snippets\zz-fallback.md\zz-c' "angular c`n"
        & $put 'dist\monorepo\zz-fallback.md' "# F`ndotnet c`nangular c`n"
        # Defect: monorepo authors zz-a but its zz-b snippet is missing, so zz-b concatenates both stacks.
        & $put 'src\core\zz-opted.md' "# O`n<!-- @stack:zz-a -->`n<!-- @stack:zz-b -->`n"
        foreach ($s in 'dotnet','angular','monorepo') { & $put "src\stacks\$s\snippets\zz-opted.md\zz-a" "$s a`n" }
        foreach ($s in 'dotnet','angular') { & $put "src\stacks\$s\snippets\zz-opted.md\zz-b" "$s b`n" }
        & $put 'dist\monorepo\zz-opted.md' "# O`nmonorepo a`ndotnet b`nangular b`n"
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') monorepo $dist -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell missing-monorepo-snippet] EXIT=$code"; Write-Host $text
        Assert ($code -ne 0) 'a monorepo marker missing its snippet in an opted-in file should be red'
        Assert ($text.Contains('[marker-expansion] monorepo : zz-opted.md @stack:zz-b has no src/stacks/monorepo/snippets/zz-opted.md/zz-b')) "missing monorepo snippet not named with file and marker: $text"
        Assert (-not $text.Contains('zz-fallback.md')) "the fallback-only file was wrongly reported: $text"
        Assert (-not $text.Contains('@stack:zz-a ')) "the authored monorepo marker was wrongly reported: $text"
        & $put 'src\stacks\monorepo\snippets\zz-opted.md\zz-b' "dotnet b`nangular b`n"
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') monorepo $dist -Check marker-expansion 2>&1
        $code = $LASTEXITCODE
        Write-Host "[ValidateDist powershell monorepo-snippets-complete] EXIT=$code"
        Assert ($code -eq 0) "with every monorepo snippet authored and a fallback-only file, marker expansion should pass: $($out -join "`n")"
    }
    It 'case 48: a shipped file whose name holds brackets is scanned by no-meta-leak' {
        Assert-Case 'bracket-name-leak' {
            param($d)
            [void][IO.Directory]::CreateDirectory((Join-Path $d 'docs'))
            [IO.File]::WriteAllText((Join-Path $d 'docs\notes[1].md'), ('Tracked as B' + "-463; see WSD-106.`n"))
        } '[no-meta-leak] docs/notes[1].md' 'no-meta-leak'
    }
    It 'case 48b: a shipped document whose name holds brackets is readable by the dead-instruction check' {
        $root = New-DistCopy
        [void][IO.Directory]::CreateDirectory((Join-Path $root 'dotnet\docs'))
        [IO.File]::WriteAllText((Join-Path $root 'dotnet\docs\notes[1].md'), "Nothing to run here.`n")
        $r = Invoke-Validator -Root $root -Check 'no-dead-instruction'
        Write-Host "[ValidateDist powershell bracket-name-doc] EXIT=$($r.Exit)"; Write-Host $r.Out
        Assert ($r.Out -notmatch 'CANT-EXAMINE') "a document named notes[1].md could not be examined: $($r.Out)"
        Assert ($r.Exit -eq 0) "a clean document named notes[1].md should leave check 7 green, got EXIT=$($r.Exit): $($r.Out)"
    }
    It 'case 49: a checkout whose path holds brackets validates like any other' {
        $isolated = New-ValidatorRepoCopy -Infix '[1]-'
        $dist = Join-Path $isolated 'dist'
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet $dist -Check 'markers,json,marker-expansion,section-path,no-meta-leak,no-dead-instruction,hook-registration,carrier-import' 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell bracket-checkout] EXIT=$code"; Write-Host $text
        Assert ($code -eq 0) "a clean dist in a folder holding brackets should be green, got EXIT=$code"
        Assert ($text -notmatch '(?m)^(FAIL|CANT-EXAMINE):') "a clean dist in a folder holding brackets was given a bad verdict: $text"
        Assert ($text -match 'all \d+ core @stack markers expand') "marker expansion did not run over the bracketed checkout: $text"
        # No dist-root argument: the default 'dist' is relative to the checkout.
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet -Check 'markers,json,marker-expansion,section-path' 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell bracket-checkout-default-dist] EXIT=$code"; Write-Host $text
        Assert ($code -eq 0) "a clean default dist in a folder holding brackets should be green, got EXIT=$code"
        Assert ($text -notmatch '(?m)^(FAIL|CANT-EXAMINE):') "a clean default dist in a folder holding brackets was given a bad verdict: $text"
    }

    It 'case 22: an empty dist fails the marker scan instead of reporting a vacuous pass' { Assert-Case 'zero-marker-files' { param($d) Get-ChildItem -LiteralPath $d -Force | Remove-Item -Recurse -Force } 'marker scan found zero files' 'markers' }
    It 'case 23: a dist with zero JSON files fails the JSON check' { Assert-Case 'zero-json' { param($d) Get-ChildItem -LiteralPath $d -Recurse -Force -File -Filter *.json | Remove-Item -Force } 'JSON scan found zero files' 'json' }
    It 'case 24: a dist with zero files fails the PowerShell topology scan' { Assert-Case 'zero-topology-files' { param($d) Get-ChildItem -LiteralPath $d -Force | Remove-Item -Recurse -Force } 'PowerShell topology scan found zero files' 'powershell-topology' }
    It 'case 25: a dist with zero PowerShell files fails the PowerShell syntax check' { Assert-Case 'zero-powershell' { param($d) Get-ChildItem -LiteralPath $d -Recurse -Force -File -Filter *.ps1 | Remove-Item -Force } 'PowerShell scan found zero files' 'ps-syntax' }
    It 'case 25a: an active .sh file fails the PowerShell topology check' {
        Assert-Case 'active-sh' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'scripts\planted-active.sh'), "#!/bin/sh`nexit 0`n")
        } 'scripts/planted-active.sh : active .sh implementation' 'powershell-topology' -PowerShellOnly
    }
    It 'case 25b: a shell shebang in an extensionless file fails the PowerShell topology check' {
        Assert-Case 'shell-shebang' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'scripts\planted-shell'), "#!/usr/bin/env bash`nexit 0`n")
        } 'scripts/planted-shell : active shell shebang' 'powershell-topology' -PowerShellOnly
    }
    It 'case 25c: a Linux GitHub runner fails the PowerShell topology check' {
        Assert-Case 'linux-runner' {
            param($d)
            $path = Join-Path $d '.github\workflows\template-ci.yml'
            $text = [IO.File]::ReadAllText($path)
            [IO.File]::WriteAllText($path, [regex]::Replace($text, 'runs-on:\s*windows-latest', 'runs-on: ubuntu-latest', 1))
        } '.github/workflows/template-ci.yml : unsupported non-Windows runner' 'powershell-topology' -PowerShellOnly
    }
    It 'case 25d: a matrix-selected Linux runner fails the PowerShell topology check' {
        Assert-Case 'matrix-linux-runner' {
            param($d)
            $path = Join-Path $d '.github\workflows\template-ci.yml'
            $text = [IO.File]::ReadAllText($path)
            $text = "# ubuntu-latest in this comment is inert`n" + $text
            $replacement = "strategy:`n      matrix:`n        os: [windows-latest, ubuntu-latest]`n    runs-on: `${{ matrix.os }}"
            [IO.File]::WriteAllText($path, [regex]::Replace($text, 'runs-on:\s*windows-latest', $replacement, 1))
        } '.github/workflows/template-ci.yml : unsupported non-Windows runner' 'powershell-topology' -PowerShellOnly
    }
    It 'case 25e: a container job fails the PowerShell topology check' {
        Assert-Case 'container-job' {
            param($d)
            $path = Join-Path $d '.github\workflows\template-ci.yml'
            $text = [IO.File]::ReadAllText($path)
            [IO.File]::WriteAllText($path, [regex]::Replace($text, '(runs-on:\s*windows-latest)', "`$1`n    container: example/image:latest", 1))
        } '.github/workflows/template-ci.yml : unsupported container job' 'powershell-topology' -PowerShellOnly
    }
    It 'case 26: unreadable inputs in checks 1 through 4 are named distinctly from content defects' {
        $fixtures = @(
            @{ Check='markers';     Relative='README.md';                       Finding='marker scan could not read:' },
            @{ Check='json';        Relative='.claude/settings.json';           Finding='JSON scan could not read:' },
            @{ Check='powershell-topology'; Relative='README.md';                Finding='PowerShell topology scan could not read' },
            @{ Check='ps-syntax';   Relative='.claude/hooks/audit-trail.ps1';    Finding='PowerShell scan could not read:' },
            # B-464 B7: the same lock used to make these checks re-read the previous file and report OK
            # (section-path, step-references, skill-frontmatter), or to report a wrong artifact for a
            # file that could not be examined (hook-registration, template-checks).
            @{ Check='section-path'; Relative='README.md';                       Finding='section-path scan could not read:' },
            @{ Check='step-references'; Relative='.claude/skills/create-adr/SKILL.md'; Finding='step-reference scan could not read:' },
            @{ Check='skill-frontmatter'; Relative='.claude/skills/create-adr/SKILL.md'; Finding='skill frontmatter scan could not read:' },
            @{ Check='skill-frontmatter'; Relative='.claude/commands/fix.md';    Finding='skill frontmatter scan could not read:' },
            @{ Check='hook-registration'; Relative='.claude/settings.json';      Finding='hook registration scan could not read:' },
            @{ Check='template-checks'; Relative='CHANGELOG.md';                 Finding='could not examine its input' }
        )
        foreach ($fixture in $fixtures) {
            $root = New-DistCopy -PowerShellOnly:($fixture.Check -eq 'powershell-topology')
            $target = Join-Path (Join-Path $root 'dotnet') $fixture.Relative
            $handle = [IO.File]::Open($target,[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
            try { $r = Invoke-Validator -Root $root -Check $fixture.Check }
            finally { $handle.Dispose() }
            Write-Host "[ValidateDist powershell unreadable-$($fixture.Check)] EXIT=$($r.Exit)"; Write-Host $r.Out
            Assert ($r.Exit -eq 2) "unreadable-$($fixture.Check) is 'could not examine' and must exit exactly 2, got EXIT=$($r.Exit)"
            Assert ($r.Out -match '(?m)^CANT-EXAMINE:') "unreadable-$($fixture.Check) did not print a CANT-EXAMINE line: $($r.Out)"
            Assert ($r.Out -notmatch '(?m)^FAIL:') "unreadable-$($fixture.Check) reported a wrong artifact for an input it could not read: $($r.Out)"
            Assert ($r.Out -match [regex]::Escape($fixture.Finding)) "unreadable-$($fixture.Check) did not identify a read failure: $($r.Out)"
            Assert ($r.Out -match [regex]::Escape((Split-Path $fixture.Relative -Leaf))) "unreadable-$($fixture.Check) did not name the unreadable file: $($r.Out)"
        }
        # A planted leak is a wrong artifact and still exits exactly 1.
        $leakRoot = New-DistCopy
        Add-Content -LiteralPath (Join-Path (Join-Path $leakRoot 'dotnet') 'README.md') -Value "`n@stack:planted-exit-mutant`n"
        $leak = Invoke-Validator -Root $leakRoot -Check 'markers'
        Write-Host "[ValidateDist powershell planted-leak] EXIT=$($leak.Exit)"; Write-Host $leak.Out
        Assert ($leak.Exit -eq 1) "a planted leak must exit exactly 1, got EXIT=$($leak.Exit)"
        Assert ($leak.Out -notmatch '(?m)^CANT-EXAMINE:') "a planted leak was reported as could-not-examine: $($leak.Out)"
    }

    It 'case 27: clean checks 1 through 4 report exact independently counted populations' {
        foreach ($check in @('markers','json','powershell-topology','ps-syntax')) {
            $root = New-DistCopy -PowerShellOnly:($check -eq 'powershell-topology')
            $dist = Join-Path $root 'dotnet'
            $expected = switch ($check) {
                'markers'     { @(Get-ChildItem -LiteralPath $dist -Recurse -Force -File).Count }
                'json'        { @(Get-ChildItem -LiteralPath $dist -Recurse -Force -File -Filter *.json).Count }
                'powershell-topology' { @(Get-ChildItem -LiteralPath $dist -Recurse -Force -File).Count }
                'ps-syntax'   { @(Get-ChildItem -LiteralPath $dist -Recurse -Force -File -Filter *.ps1).Count }
            }
            Assert ($expected -gt 0) "independent $check inventory is empty; the clean control would be vacuous"
            $r = Invoke-Validator -Root $root -Check $check
            Write-Host "[ValidateDist powershell exact-count-$check] EXIT=$($r.Exit)"; Write-Host $r.Out
            Assert ($r.Exit -eq 0) "exact-count-$check should be green"
            $countText = switch ($check) {
                'markers' { "($expected files scanned)" }
                'json' { "all $expected *.json files" }
                'powershell-topology' { "PowerShell-only topology: $expected files scanned" }
                'ps-syntax' { "all $expected *.ps1 files" }
            }
            Assert ($r.Out.Contains($countText)) "exact-count-$check did not report independent count ${expected}: $($r.Out)"
        }
    }

    It 'case 28: content-only and named-check selectors are rejected together' {
        $root = New-DistCopy
        $r = Invoke-Validator -Root $root -Check markers -CombineSelectors
        Write-Host "[ValidateDist powershell conflicting-selectors] EXIT=$($r.Exit)"; Write-Host $r.Out
        Assert ($r.Exit -eq 2) 'conflicting-selectors should be a usage error (EXIT=2)'
        Assert ($r.Out -match '--content-only and -Check cannot be combined') "conflicting-selectors did not explain the conflict: $($r.Out)"
        Assert ($r.Out -notmatch '(?m)^(OK|FAIL):') 'conflicting-selectors ran a check before rejecting its scope'
    }

    It 'case 29: a dist root containing spaces is preserved' {
        $root = New-DistCopy -Prefix 'validate dist spaced root '
        $expected = @(Get-ChildItem -LiteralPath (Join-Path $root 'dotnet') -Recurse -Force -File).Count
        $r = Invoke-Validator -Root $root -Check markers
        Write-Host "[ValidateDist powershell spaced-root] EXIT=$($r.Exit)"; Write-Host $r.Out
        Assert ($r.Exit -eq 0) 'spaced-root should be green'
        Assert ($r.Out.Contains("($expected files scanned)")) "spaced-root lost or split the dist-root argument: $($r.Out)"
    }

    It 'case 30: syntax mutants in content and PowerShell checks fail for their intended reason' {
        $fixtures = @(
            @{ Check='markers'; Relative='README.md';                    Text="`n@stack:planted-review-mutant`n"; Finding='unresolved @stack markers in:' },
            @{ Check='json'; Relative='.claude/settings.json';           Text="`nTHIS IS NOT JSON`n"; Finding='invalid JSON' },
            @{ Check='ps-syntax'; Relative='.claude/hooks/guard.ps1';     Text="`nfunction ReviewMutant {`n"; Finding='PS syntax errors' }
        )
        foreach ($fixture in $fixtures) {
            $root = New-DistCopy
            $target = Join-Path (Join-Path $root 'dotnet') $fixture.Relative
            [IO.File]::AppendAllText($target, $fixture.Text)
            $r = Invoke-Validator -Root $root -Check $fixture.Check
            Write-Host "[ValidateDist powershell syntax-mutant-$($fixture.Check)] EXIT=$($r.Exit)"; Write-Host $r.Out
            Assert ($r.Exit -ne 0) "syntax-mutant-$($fixture.Check) should be red"
            Assert ($r.Out -match [regex]::Escape($fixture.Finding)) "syntax-mutant-$($fixture.Check) failed for the wrong reason: $($r.Out)"
            Assert ($r.Out -match [regex]::Escape((Split-Path $fixture.Relative -Leaf))) "syntax-mutant-$($fixture.Check) did not name its mutant: $($r.Out)"
        }
    }
    It 'case 32: a dangling rendered markdown link fails while code examples stay out of scope' {
        Assert-Case 'dangling-markdown-link' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'), "`n[B67 planted](./docs/definitely-missing-b67.md)`n")
        } 'dangling markdown links in shipped docs' 'no-dead-instruction' -AlsoPattern @('README\.md:\d+:','definitely-missing-b67\.md')

        Assert-Case 'markdown-code-examples' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'docs/link target.md'),'# valid spaced target')
            [IO.File]::AppendAllText((Join-Path $d 'README.md'), "`n[angle target](<./docs/link target.md>)`n``````markdown`n[example](./does-not-exist.md)`n```````nLiteral ``[placeholder](./also-missing.md)``.`n")
        } 'relative inline Markdown links and' 'no-dead-instruction' -Green
    }
    It 'case 33: zero rendered local links fails instead of making a broken extractor look clean' {
        Assert-Case 'zero-markdown-links' {
            param($d)
            foreach ($f in (Get-ChildItem -LiteralPath $d -Recurse -Force -File -Filter *.md)) {
                $text=[IO.File]::ReadAllText($f.FullName)
                $text=[regex]::Replace($text,'(?<!!)\[([^\]]+)\]\((?!https?:|mailto:|#)([^\)]+)\)','`$1`')
                [IO.File]::WriteAllText($f.FullName,$text)
            }
        } 'extracted zero relative inline Markdown links' 'no-dead-instruction'
    }
    It 'case 34: link edge grammar and stale Bash command diagnostics remain intact' {
        Assert-Case 'fenced-dead-command' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`n``````bash`nbash scripts/definitely-missing-b67.sh`n```````n")
        } 'dead instructions in shipped docs' 'no-dead-instruction' -AlsoPattern 'definitely-missing-b67\.sh'

        Assert-Case 'malformed-percent-link' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'docs/foo%ZZ.md'),'literal percent filename')
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`n[bad percent](./docs/foo%ZZ.md)`n")
        } 'is not a valid relative link target' 'no-dead-instruction' -AlsoPattern 'foo%ZZ\.md'

        Assert-Case 'nul-percent-link' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`n[nul](%00)`n")
        } 'is not a valid relative link target' 'no-dead-instruction' -AlsoPattern '%00'

        Assert-Case 'newline-percent-link' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`n[newline](%0A)`n")
        } 'is not a valid relative link target' 'no-dead-instruction' -AlsoPattern '%0A'

        Assert-Case 'encoded-link-escape' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'docs/playbook.md'),"`n[escape](%2e%2e/%2e%2e/outside.md)`n")
        } 'escapes this dist' 'no-dead-instruction' -AlsoPattern '%2e%2e'

        Assert-Case 'root-directory-links' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`n[root](./)`n")
            [IO.File]::AppendAllText((Join-Path $d 'docs/playbook.md'),"`n[root](../)`n")
        } 'relative inline Markdown links and' 'no-dead-instruction' -Green

        Assert-Case 'command-source-lines' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`nbash scripts/definitely-missing-with-line-b67.sh`n")
        } 'dead instructions in shipped docs' 'no-dead-instruction' -AlsoPattern @('README\.md:\d+:','definitely-missing-with-line-b67\.sh')
    }

    It 'case 34a: a powershell.exe -File command naming a missing script fails check 7 with file:line' {
        Assert-Case 'powershell-exe-dead-command' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`npowershell.exe -NoProfile -File scripts/missing-b34a.ps1`n")
        } 'dead instructions in shipped docs' 'no-dead-instruction' -AlsoPattern @('README\.md:\d+:','missing-b34a\.ps1')
    }

    It 'case 34b: a backslash script path is checked after normalisation, missing fails and existing stays green' {
        Assert-Case 'backslash-dead-command' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`npowershell.exe -NoProfile -File .\scripts\missing-b34b.ps1`n")
        } 'dead instructions in shipped docs' 'no-dead-instruction' -AlsoPattern @('README\.md:\d+:','missing-b34b\.ps1')

        Assert-Case 'backslash-live-command' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'),"`npowershell.exe -NoProfile -File .\scripts\docs-sync-check.ps1`n")
        } 'resolvable documented script references resolve' 'no-dead-instruction' -Green
    }

    It 'case 35: step-reference grammar, vacuity guards and allowances remain intact' {
        $fixtures = @(
            @{ Name='zero-files'; Text=$null; Green=$false; Finding='step-reference scan found zero Markdown files' },
            @{ Name='zero-references'; Text="# fixture`n1. one`n2. two`n"; Green=$false; Finding='step-reference scan found zero prose references' },
            @{ Name='heading-not-reference'; Text="# fixture`n### Step 7 — definition`n"; Green=$false; Finding='step-reference scan found zero prose references' },
            @{ Name='broken-run'; Text="# fixture`n1. one`n3. three`nSee step 1.`n"; Green=$false; Finding='ordered-list run starts at 3 (expected 0 or 1)' },
            @{ Name='dead-reference'; Text="# fixture`n1. one`nSee step **9**.`n"; Green=$false; Finding='prose step 9 has no ordered-list label or Step 9 heading' },
            @{ Name='fenced-labels'; Text="# fixture`n``````text`n1. example`n3. example`n```````n1. real`nSee step 1.`n"; Green=$true; Finding='ordered-list runs are contiguous and prose step references resolve' },
            @{ Name='heading-definition'; Text="# fixture`n### Step 7 — definition`nUse Step 7 here.`n"; Green=$true; Finding='ordered-list runs are contiguous and prose step references resolve' },
            @{ Name='multiple-lists'; Text="# fixture`n1. first`n2. second`n`nText between procedures.`n`n1. another`n2. finish`nSee step 2 above.`n"; Green=$true; Finding='ordered-list runs are contiguous and prose step references resolve' }
        )
        $root = New-DistCopy
        $dist = Join-Path $root 'dotnet'
        foreach ($scope in '.claude/skills','.claude/commands','.claude/agents') {
            Get-ChildItem -LiteralPath (Join-Path $dist $scope) -Recurse -Force -File -Filter *.md -ErrorAction SilentlyContinue | Remove-Item -Force
        }
        $fixturePath = Join-Path $dist '.claude/skills/step-fixture/SKILL.md'
        New-Item -ItemType Directory -Path (Split-Path $fixturePath -Parent) -Force | Out-Null
        foreach ($fixture in $fixtures) {
            if ($null -eq $fixture.Text) { Remove-Item -LiteralPath $fixturePath -Force -ErrorAction SilentlyContinue }
            else { [IO.File]::WriteAllText($fixturePath,$fixture.Text) }
            $r = Invoke-Validator -Root $root -Check step-references
            Write-Host "[ValidateDist powershell step-$($fixture.Name)] EXIT=$($r.Exit)"; Write-Host $r.Out
            Assert ($r.Out.Contains($fixture.Finding)) "step-$($fixture.Name) missed '$($fixture.Finding)': $($r.Out)"
            if ($fixture.Green) { Assert ($r.Exit -eq 0) "step-$($fixture.Name) should be green" }
            else { Assert ($r.Exit -ne 0) "step-$($fixture.Name) should be red" }
        }
    }

    It 'case 36: a second userPromptSubmitted entry fails its delivery cardinality check' {
        Assert-Case 'duplicate-user-prompt-hook' {
            param($d)
            $path = Join-Path $d '.github/hooks/hooks.json'
            $doc = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            $entries = @($doc.hooks.userPromptSubmitted)
            Assert ($entries.Count -eq 1) "fixture expected exactly one userPromptSubmitted entry, found $($entries.Count)"
            $doc.hooks.userPromptSubmitted = @($entries[0], $entries[0])
            [IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
            $mutated = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
            Assert (@($mutated.hooks.userPromptSubmitted).Count -eq 2) 'mutation did not create a second userPromptSubmitted entry'
        } 'Only the last userPromptSubmitted entry is delivered by Copilot CLI 1.0.80' 'prompt-hook-cardinality' -AlsoPattern 'compose into one hook instead'
    }

    It 'case 37: changelog-head grammar applies only to marked template repos' {
        $badHead = "## Unreleased`n`n## 0.60.0 — 2026-08-18`n"
        Assert-Case 'marked-template-bad-changelog-head' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'CHANGELOG.md'),$badHead,(New-Object Text.UTF8Encoding($false)))
        } "marked template repo CHANGELOG.md literal first '## ' line" 'template-checks'
        Assert-Case 'consumer-bad-changelog-head-ignored' {
            param($d)
            Remove-Item -LiteralPath (Join-Path $d '.template-repo') -Force
            [IO.File]::WriteAllText((Join-Path $d 'CHANGELOG.md'),$badHead,(New-Object Text.UTF8Encoding($false)))
            # ASCII-only substring on purpose: the real OK line contains an em dash, and the child
            # process's stdout does not round-trip it under every console code page, so asserting on
            # the dash tests the typography rather than the behaviour and fails on a correct run.
        } 'CHANGELOG.md ignored, pair-check only' 'template-checks' -Green
    }

    It 'case 38: a canonical workflow bullet changed without its route-prompt rail being reviewed fails rail-sync' {
        # v0.77.0 added two clauses to the Feature and Test bullets and no rail followed; nothing noticed.
        Assert-Case 'rail-sync-bullet-drift' {
            param($d)
            $rules = Join-Path $d '.github\instructions\framework-rules.instructions.md'
            $before = [IO.File]::ReadAllText($rules)
            Replace-Text $rules 'report delivery and validation.' 'report delivery and validation, and a new non-negotiable.'
            Assert ([IO.File]::ReadAllText($rules) -cne $before) 'mutation did not change the Feature bullet'
        } '$railsFeature' 'rail-sync' -AlsoPattern 'src/core/\.claude/hooks/route-prompt\.ps1:[1-9]\d*', 'the bullet changed', '--update-rail-sync'
        # A bullet's continuation lines are part of it, and a new workflow bullet needs a rail of its own.
        Assert-Case 'rail-sync-continuation-drift' {
            param($d)
            Replace-Text (Join-Path $d '.github\instructions\framework-rules.instructions.md') 'report delivery and validation.' "report delivery and validation.`n  Also confirm the new clause."
        } '$railsFeature' 'rail-sync' -AlsoPattern 'the bullet changed'
        # Markdown also folds an unindented line straight after a list item into it (a lazy continuation).
        Assert-Case 'rail-sync-lazy-continuation-drift' {
            param($d)
            $rules = Join-Path $d '.github\instructions\framework-rules.instructions.md'
            $lines = [IO.File]::ReadAllLines($rules)
            $at = [Array]::FindIndex($lines, [Predicate[string]]{ param($l) $l.StartsWith('- **Feature** — ') })
            Assert ($at -ge 0) 'calibration: no Feature bullet to extend'
            $edited = [Collections.Generic.List[string]]::new([string[]]$lines); $edited.Insert($at + 1, 'Also confirm the lazily continued clause.')
            [IO.File]::WriteAllText($rules, (($edited -join "`n") + "`n"))
        } '$railsFeature' 'rail-sync' -AlsoPattern 'the bullet changed'
        Assert-Case 'rail-sync-colon-bullet' {
            param($d)
            Replace-Text (Join-Path $d '.github\instructions\framework-rules.instructions.md') '- **Debt cleanup** — ' "- **Review**: *review this change*: check it against the conventions.`n- **Debt cleanup** — "
        } "'Review': a workflow bullet in" 'rail-sync' -AlsoPattern 'has no route-prompt rail'
        Assert-Case 'rail-sync-unpaired-workflow' {
            param($d)
            Replace-Text (Join-Path $d '.github\instructions\framework-rules.instructions.md') '- **Debt cleanup** — ' "- **Review** — *review this change*: check it against the conventions.`n- **Debt cleanup** — "
        } "'Review': a workflow bullet in" 'rail-sync' -AlsoPattern 'has no route-prompt rail'
        Assert-Case 'rail-sync-reviewed' { param($d) } 'route-prompt rails match the reviewed canonical workflow bullets' 'rail-sync' -Green
    }

    It 'case 39: the rail-sync update names the dist it validated in its closing line' {
        # B-323: the record loop's $dist overwrote $Dist (names are case-insensitive), so this path ended
        # "passed for System.Management.Automation.PSCustomObject ...". An isolated copy keeps meta/rail-sync.json untouched.
        $isolated = New-ValidatorRepoCopy
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet -Check rail-sync --update-rail-sync 2>&1
        $code = $LASTEXITCODE
        $text = $out -join "`n"
        Write-Host "[ValidateDist powershell rail-sync-update-closing-line] EXIT=$code"; Write-Host $text
        Assert ($code -eq 0) "rail-sync-update-closing-line should be green, got EXIT=${code}: $text"
        Assert ($text -match 'rail-sync recorded \d+ reviewed bullet/rail pair\(s\) for dotnet') "rail-sync-update-closing-line did not reach the update path: $text"
        Assert ($text.Contains("All dist validation checks passed for $(Join-Path 'dist' 'dotnet').")) "rail-sync-update-closing-line did not name the dist it validated: $text"
    }

    It 'case 40: a skill description over 1024 characters fails the Copilot skill-load check' {
        # Escaped in v0.77.0 to v0.91.0: monorepo add-tests carried a 1,078-character description, and Copilot
        # CLI 1.0.89 refuses to load such a skill ("Skill description must be at most 1024 characters").
        Assert-Case 'skill-description-over-limit' {
            param($d)
            $path = Join-Path $d '.claude\skills\add-tests\SKILL.md'
            $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
            Assert ($text.Contains("description: >`n")) 'fixture add-tests no longer uses a folded description'
            $padding = '  ' + ((1..120 | ForEach-Object { 'padding' }) -join ' ') + "`n"
            [IO.File]::WriteAllText($path, $text.Replace("description: >`n", "description: >`n$padding"), (New-Object Text.UTF8Encoding($false)))
        } 'refuses to load a skill whose description exceeds 1024' 'skill-frontmatter' -AlsoPattern '\.claude/skills/add-tests/SKILL\.md : description is \d+ characters'
        Assert-Case 'skill-description-within-limit' { param($d) } 'every shipped skill description loads on Copilot CLI' 'skill-frontmatter' -Green
    }

    It 'case 41: a workflow skill wrapper that drifts from its command, or is missing, fails the skill check' {
        # Copilot CLI 1.0.92 lists .agents/skills/<name> in place of .claude/commands/<name>.md, so the
        # wrapper's frontmatter is what Copilot uses; VS Code reads no .claude/commands at all.
        Assert-Case 'skill-wrapper-description-drift' {
            param($d)
            $path = Join-Path $d '.agents\skills\fix\SKILL.md'
            Assert ([IO.File]::ReadAllText($path).Contains('description: "Bug-fix workflow:')) 'fixture fix wrapper no longer carries the command description'
            Replace-Text $path 'description: "Bug-fix workflow:' 'description: "Bug-fix flow:'
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : frontmatter after its name line differs from \.claude/commands/fix\.md'
        Assert-Case 'skill-wrapper-missing' {
            param($d)
            Remove-Item -LiteralPath (Join-Path $d '.agents\skills\test') -Recurse -Force
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern '\.claude/commands/test\.md : no \.agents/skills/test/SKILL\.md wrapper'
        # A name line inside the frontmatter's body can fall inside a folded value, where Copilot reads it as text.
        Assert-Case 'skill-wrapper-name-not-first' {
            param($d)
            $path = Join-Path $d '.agents\skills\fix\SKILL.md'
            $lines = [Collections.Generic.List[string]]::new([string[]][IO.File]::ReadAllLines($path))
            Assert ($lines[1] -ceq 'name: fix') 'fixture fix wrapper no longer opens with its name'
            $lines.RemoveAt(1); $lines.Insert(2, 'name: fix')
            [IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"))
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/fix/SKILL\.md : its frontmatter does not open with 'name: fix'"
        Assert-Case 'skill-wrapper-runs-another-command' {
            param($d)
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') '`.claude/commands/fix.md` is the single source of truth' '`.claude/commands/feature.md` is the single source of truth'
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : its body does not name \.claude/commands/fix\.md'
        # Copilot CLI 1.0.92 refuses ' ---' as malformed frontmatter and falls back to the command.
        Assert-Case 'skill-wrapper-indented-delimiter' {
            param($d)
            $path = Join-Path $d '.agents\skills\fix\SKILL.md'
            [IO.File]::WriteAllText($path, ' ' + [IO.File]::ReadAllText($path))
        } 'shipped skills Copilot CLI cannot load' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : no terminated YAML frontmatter'
        # -ceq reads '---' plus U+FEFF as '---'; Copilot CLI 1.0.92 refuses it as malformed frontmatter.
        Assert-Case 'skill-wrapper-zero-width-delimiter' {
            param($d)
            $path = Join-Path $d '.agents\skills\fix\SKILL.md'
            [IO.File]::WriteAllText($path, ('---' + [char]0xFEFF + [IO.File]::ReadAllText($path).Substring(3)), (New-Object Text.UTF8Encoding($false)))
        } 'shipped skills Copilot CLI cannot load' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : no terminated YAML frontmatter'
        Assert-Case 'skill-wrapper-zero-width-closing-delimiter' {
            param($d)
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') "`n---`n" ("`n---" + [char]0xFEFF + "`n")
        } 'shipped skills Copilot CLI cannot load' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : no terminated YAML frontmatter'
        # -ceq treats a zero-width space as nothing; Copilot CLI 1.0.92 refuses such a name ("Skill name must start with an ASCII letter").
        Assert-Case 'skill-wrapper-zero-width-name' {
            param($d)
            Replace-Text (Join-Path $d '.agents\skills\test\SKILL.md') 'name: test' ('name: te' + [char]0x200B + 'st')
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/test/SKILL\.md : its frontmatter does not open with 'name: test'"
        # The same holds for a zero-width space in a copied value: Copilot would show the wrapper's, not the command's.
        Assert-Case 'skill-wrapper-zero-width-description' {
            param($d)
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') 'description: "Bug-fix workflow:' ('description: "Bug-fix' + [char]0x200B + ' workflow:')
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix/SKILL\.md : frontmatter after its name line differs from \.claude/commands/fix\.md'
        # A name key in the command as well makes the copied frontmatter a duplicate key, which Copilot cannot parse.
        Assert-Case 'skill-wrapper-duplicate-name-key' {
            param($d)
            Replace-Text (Join-Path $d '.claude\commands\fix.md') "---`ndescription:" "---`nname: fix`ndescription:"
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') "name: fix`ndescription:" "name: fix`nname: fix`ndescription:"
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/fix/SKILL\.md : its frontmatter, the name line plus \.claude/commands/fix\.md's, repeats the key\(s\) name, which Copilot refuses"
        # Quoting the key changes nothing for Copilot CLI 1.0.92: '"name": fix' beside 'name: fix' is still "duplicate entry with key".
        Assert-Case 'skill-wrapper-quoted-duplicate-key' {
            param($d)
            Replace-Text (Join-Path $d '.claude\commands\fix.md') "---`ndescription:" "---`n`"name`": fix`ndescription:"
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') "name: fix`ndescription:" "name: fix`n`"name`": fix`ndescription:"
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/fix/SKILL\.md : its frontmatter, the name line plus \.claude/commands/fix\.md's, repeats the key\(s\) name, which Copilot refuses"
        # So does an explicit key, comment and all, and any other repeated key, which Copilot refuses in the command as well.
        Assert-Case 'skill-wrapper-explicit-duplicate-key' {
            param($d)
            Replace-Text (Join-Path $d '.claude\commands\fix.md') "---`ndescription:" "---`n? name # again`n: fix`ndescription:"
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') "name: fix`ndescription:" "name: fix`n? name # again`n: fix`ndescription:"
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/fix/SKILL\.md : its frontmatter, the name line plus \.claude/commands/fix\.md's, repeats the key\(s\) name, which Copilot refuses"
        Assert-Case 'skill-wrapper-repeated-other-key' {
            param($d)
            foreach ($path in (Join-Path $d '.claude\commands\fix.md'), (Join-Path $d '.agents\skills\fix\SKILL.md')) {
                $text = [IO.File]::ReadAllText($path)
                $hint = [regex]::Match($text, '(?m)^argument-hint: .*$').Value
                Assert ($hint -ne '') 'fixture fix command no longer has an argument-hint'
                [IO.File]::WriteAllText($path, $text.Replace($hint, "$hint`n$hint"))
            }
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern "\.agents/skills/fix/SKILL\.md : its frontmatter, the name line plus \.claude/commands/fix\.md's, repeats the key\(s\) argument-hint, which Copilot refuses"
        # YAML keys are case-sensitive: Copilot CLI 1.0.92 loads 'Name' beside 'name'.
        Assert-Case 'skill-wrapper-case-distinct-keys' {
            param($d)
            Replace-Text (Join-Path $d '.claude\commands\fix.md') "---`ndescription:" "---`nName: fix`ndescription:"
            Replace-Text (Join-Path $d '.agents\skills\fix\SKILL.md') "name: fix`ndescription:" "name: fix`nName: fix`ndescription:"
        } '13 workflow wrapper(s) carry their command''s frontmatter' 'skill-frontmatter' -Green
        # install.ps1 protects a team's file only at a wrapper path named in lowercase letters, digits and hyphens.
        Assert-Case 'skill-wrapper-folder-name-outside-installer-grammar' {
            param($d)
            Copy-Item -LiteralPath (Join-Path $d '.claude\commands\fix.md') -Destination (Join-Path $d '.claude\commands\fix_it.md')
            New-Item -ItemType Directory -Force -Path (Join-Path $d '.agents\skills\fix_it') | Out-Null
            $wrapper = [IO.File]::ReadAllText((Join-Path $d '.agents\skills\fix\SKILL.md'))
            $wrapper = $wrapper.Replace("name: fix`n", "name: fix_it`n").Replace('`.claude/commands/fix.md` is the single source of truth', '`.claude/commands/fix_it.md` is the single source of truth')
            [IO.File]::WriteAllText((Join-Path $d '.agents\skills\fix_it\SKILL.md'), $wrapper)
        } 'workflow skill wrappers drift from their commands' 'skill-frontmatter' -AlsoPattern '\.agents/skills/fix_it/SKILL\.md : its folder name is not lowercase letters, digits and hyphens'
        Assert-Case 'skill-scan-blind-without-claude-skills' {
            param($d)
            Remove-Item -LiteralPath (Join-Path $d '.claude\skills') -Recurse -Force
        } 'skill frontmatter scan found no .claude/skills/*/SKILL.md' 'skill-frontmatter' -AlsoPattern 'the scan is blind'
        Assert-Case 'skill-wrappers-match-commands' { param($d) } '13 workflow wrapper(s) carry their command''s frontmatter' 'skill-frontmatter' -Green
    }

    # B-359: Copilot CLI 1.0.92 refuses these values, and a wrapper copies its command's, so the
    # planted value goes into both and /name loads nowhere. Each case was green before the fix.
    It 'case 42: an unquoted argument-hint list fails the skill check' {
        Assert-Case 'frontmatter-unquoted-argument-hint' {
            param($d)
            foreach ($path in (Join-Path $d '.claude\commands\fix.md'), (Join-Path $d '.agents\skills\fix\SKILL.md')) {
                Assert ([IO.File]::ReadAllText($path).Contains('argument-hint: "[bug description or failing test]"')) 'fixture fix no longer quotes its argument-hint'
                Replace-Text $path 'argument-hint: "[bug description or failing test]"' 'argument-hint: [bug description or failing test]'
            }
        } 'shipped frontmatter values Copilot CLI refuses' 'skill-frontmatter' -AlsoPattern @('\.claude/commands/fix\.md : argument-hint is an unquoted', '\.agents/skills/fix/SKILL\.md : argument-hint is an unquoted')
    }
    It 'case 43: a non-boolean disable-model-invocation fails the skill check' {
        Assert-Case 'frontmatter-string-disable-model-invocation' {
            param($d)
            foreach ($path in (Join-Path $d '.claude\commands\adopt.md'), (Join-Path $d '.agents\skills\adopt\SKILL.md')) {
                Assert ([IO.File]::ReadAllText($path).Contains("`ndisable-model-invocation: true`n")) 'fixture adopt no longer disables model invocation'
                Replace-Text $path "`ndisable-model-invocation: true`n" "`ndisable-model-invocation: `"true`"`n"
            }
        } 'shipped frontmatter values Copilot CLI refuses' 'skill-frontmatter' -AlsoPattern @('\.claude/commands/adopt\.md : disable-model-invocation is', '\.agents/skills/adopt/SKILL\.md : disable-model-invocation is')
    }
    It 'case 44: an unquoted value holding a colon and a space fails the skill check' {
        Assert-Case 'frontmatter-unquoted-colon-value' {
            param($d)
            foreach ($path in (Join-Path $d '.claude\commands\fix.md'), (Join-Path $d '.agents\skills\fix\SKILL.md')) {
                $text = [IO.File]::ReadAllText($path)
                Assert ($text -cmatch '(?m)^description: "Bug-fix workflow: [^"]*"$') 'fixture fix no longer quotes a description holding ": "'
                [IO.File]::WriteAllText($path, [regex]::Replace($text, '(?m)^description: "(Bug-fix workflow: [^"]*)"$', 'description: $1'))
            }
        } 'shipped frontmatter values Copilot CLI refuses' 'skill-frontmatter' -AlsoPattern @("\.claude/commands/fix\.md : description has an unquoted value holding ': '", "\.agents/skills/fix/SKILL\.md : description has an unquoted value holding ': '")
    }

    # B-464 B1: ConvertFrom-Json accepts single quotes, bare keys and NaN on both hosts, and trailing
    # commas and comments on pwsh; both agent hosts read these files with a strict parser, so a dist
    # carrying one has no hooks at all. Each mutant printed OK on the unfixed check 2.
    It 'case 45: a single-quoted key in hooks.json fails the JSON check' {
        Assert-Case 'json-single-quoted-key-hooks' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"timeoutSec": 10')) 'fixture lacks a timeoutSec'
            Replace-Text $path '"timeoutSec": 10' "'timeoutSec': 10"
        } 'invalid JSON (strict grammar):' 'json' -AlsoPattern 'hooks\.json'
    }
    It 'case 46: a single-quoted value in settings.json fails the JSON check' {
        Assert-Case 'json-single-quoted-value-settings' {
            param($d)
            $path = Join-Path $d '.claude\settings.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"defaultShell": "powershell"')) 'fixture lacks defaultShell'
            Replace-Text $path '"defaultShell": "powershell"' "`"defaultShell`": 'powershell'"
        } 'invalid JSON (strict grammar):' 'json' -AlsoPattern 'settings\.json'
    }
    It 'case 47: a trailing comma in hooks.json fails the JSON check on both hosts' {
        Assert-Case 'json-trailing-comma-hooks' {
            param($d)
            $path = Join-Path $d '.github\hooks\hooks.json'
            Assert ([IO.File]::ReadAllText($path).Contains('"timeoutSec": 15')) 'fixture lacks the sessionStart timeoutSec'
            Replace-Text $path '"timeoutSec": 15' '"timeoutSec": 15,'
        } 'invalid JSON (strict grammar):' 'json' -AlsoPattern 'hooks\.json'
    }

    # B-464 B3: invariant 2 says the shipped AGENTS.md is the one instruction file, but check 11 only
    # required CLAUDE.md's two imports. A second always-loaded file or an extra import loads on every
    # prompt while the context ceiling, which counts three fixed files, stays green.
    It 'case 50: an always-loaded instruction file outside the expected set fails the carrier-import check' {
        foreach ($relative in '.claude/rules/team.md', '.github/copilot-instructions.md', '.github/instructions/extra.instructions.md', 'GEMINI.md', 'src/AGENTS.md') {
            Assert-Case ('extra-instruction-file-' + ($relative -replace '[^A-Za-z]','-')) {
                param($d)
                $target = Join-Path $d ($relative -replace '/', '\')
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent $target))
                [IO.File]::WriteAllText($target, "Always follow the team rules.`n")
            } ('[carrier-import] ' + $relative) 'carrier-import'
        }
        # The framework-rules carrier itself, the two root files and an ordinary doc stay green.
        Assert-Case 'expected-instruction-files' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'docs\team-notes.md'), "Notes.`n")
        } 'AGENTS.md is the one instruction file; .claude/rules/framework.md imports it' 'carrier-import' -Green
    }
    It 'case 50b: the bridge is the one rules file; a second one fails the carrier-import check' {
        Assert-Case 'second-rules-file' { param($d) [IO.File]::WriteAllText((Join-Path $d '.claude\rules\team.md'), "Always follow the team rules.`n") } '[carrier-import] .claude/rules/team.md' 'carrier-import'
    }

    # B-464 B4: nothing in this validator read the ownership manifest or the retirement ledger, so a
    # dist the installer refuses (or one whose manifest lists a file that is gone or omits one that
    # ships) was reported green.
    It 'case 51: a dist without its ownership manifest or retirement ledger fails the ownership check' {
        Assert-Case 'ownership-manifest-deleted' {
            param($d) Remove-Item -LiteralPath (Join-Path $d 'framework-ownership.json') -Force
        } '[ownership] framework-ownership.json is missing' 'ownership'
        Assert-Case 'ownership-ledger-deleted' {
            param($d) Remove-Item -LiteralPath (Join-Path $d 'framework-retirements.json') -Force
        } '[ownership] framework-retirements.json is missing' 'ownership'
        Assert-Case 'ownership-clean' { param($d) } 'framework-ownership.json lists exactly the' 'ownership' -Green
    }
    It 'case 51b: a shipped file the manifest does not list fails the ownership check' {
        Assert-Case 'ownership-unlisted-file' {
            param($d) [IO.File]::WriteAllText((Join-Path $d 'docs\new-guide.md'), "A new guide.`n")
        } '[ownership] docs/new-guide.md ships but is not listed' 'ownership'
        # Only the root README.md is outside the manifest by the installer's rule, not any file of that name.
        Assert-Case 'ownership-unlisted-nested-readme' {
            param($d) [IO.File]::WriteAllText((Join-Path $d 'docs\README.md'), "Nested.`n")
        } '[ownership] docs/README.md ships but is not listed' 'ownership'
        # tests/hooks/** and presentation/** ship but are never installed, so they are never listed.
        Assert-Case 'ownership-uninstalled-trees' {
            param($d)
            [IO.File]::WriteAllText((Join-Path $d 'tests\hooks\zz-new.Tests.ps1'), "# t`n")
            [IO.File]::WriteAllText((Join-Path $d 'presentation\zz-new.md'), "slide`n")
        } 'framework-ownership.json lists exactly the' 'ownership' -Green
    }
    It 'case 51c: a manifest path whose file is not shipped fails the ownership check' {
        Assert-Case 'ownership-listed-missing' {
            param($d) Remove-Item -LiteralPath (Join-Path $d 'TECH_DEBT.md') -Force
        } '[ownership] TECH_DEBT.md is listed in framework-ownership.json but is not a shipped file' 'ownership'
    }
    It 'case 51d: a manifest the installer would refuse fails the ownership check' {
        $mutants = @(
            @{ Name='duplicate-path'; Find='{ "path": "AGENTS.md", "ownership": "consumer-owned/protected" }'; Replace='{ "path": "AGENTS.md", "ownership": "consumer-owned/protected" },
    { "path": "AGENTS.md", "ownership": "consumer-owned/protected" }'; Finding="duplicate path 'AGENTS.md'" },
            @{ Name='bad-ownership'; Find='{ "path": "AGENTS.md", "ownership": "consumer-owned/protected" }'; Replace='{ "path": "AGENTS.md", "ownership": "everyone" }'; Finding="unsupported ownership 'everyone' for 'AGENTS.md'" },
            @{ Name='backslash-path'; Find='{ "path": "AGENTS.md", "ownership": "consumer-owned/protected" }'; Replace='{ "path": "docs\\x.md", "ownership": "framework-owned/overwritten" }'; Finding="unsafe or non-normalized path 'docs\x.md'" }
        )
        foreach ($m in $mutants) {
            Assert-Case ('ownership-' + $m.Name) {
                param($d)
                $p = Join-Path $d 'framework-ownership.json'
                Assert ([IO.File]::ReadAllText($p).Contains($m.Find)) 'fixture lacks the AGENTS.md manifest entry'
                Replace-Text $p $m.Find $m.Replace
            } $m.Finding 'ownership'
        }
    }
    It 'case 51e: a retired path still listed, or a ledger out of step with the maintainer baseline, fails the ownership check' {
        Assert-Case 'ownership-retired-still-listed' {
            param($d)
            $p = Join-Path $d 'framework-ownership.json'
            Replace-Text $p '{ "path": "AGENTS.md",' '{ "path": ".claude/hooks/guard.sh", "ownership": "framework-owned/overwritten" },
    { "path": "AGENTS.md",'
        } "[ownership] retirement '.claude/hooks/guard.sh' is still present in the ownership manifest" 'ownership'
        Assert-Case 'ownership-ledger-entry-dropped' {
            param($d)
            $p = Join-Path $d 'framework-retirements.json'
            $lines = @([IO.File]::ReadAllLines($p))
            Assert ($lines[3].TrimStart().StartsWith('{"path"')) 'fixture: line 4 of the ledger is not an entry'
            [IO.File]::WriteAllText($p, ((@($lines[0..2]) + @($lines[4..($lines.Count - 1)])) -join "`n") + "`n")
        } '[ownership] framework-retirements.json differs from meta/framework-retirements-baseline.json' 'ownership'
        Assert-Case 'ownership-ledger-version-changed' {
            param($d)
            $p = Join-Path $d 'framework-retirements.json'
            Replace-Text $p '"retired-in":"0.95.0"' '"retired-in":"0.95.9"'
        } '[ownership] framework-retirements.json differs from meta/framework-retirements-baseline.json' 'ownership'
    }

    # B-464 B7 (marker-expansion): a throwing read left the variable holding the PREVIOUS file's text, so a
    # locked composed file, core file or snippet was compared against another file's content, or not at all.
    It 'case 53: a locked composed file, core file or snippet is could-not-examine for marker-expansion' {
        $fixtures = @(
            @{ Name='dist';    Relative='dist\dotnet\AGENTS.md' },
            @{ Name='core';    Relative='src\core\AGENTS.md' },
            @{ Name='snippet'; Relative='src\stacks\dotnet\snippets\AGENTS.md' }
        )
        foreach ($fixture in $fixtures) {
            $isolated = New-ValidatorRepoCopy
            $target = Join-Path $isolated $fixture.Relative
            if ($fixture.Name -eq 'snippet') { $target = (Get-ChildItem -LiteralPath $target -File | Select-Object -First 1).FullName }
            $handle = [IO.File]::Open($target,[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
            try {
                $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $isolated 'scripts\validate-dist.ps1') dotnet (Join-Path $isolated 'dist') -Check 'markers,marker-expansion' 2>&1
                $code = $LASTEXITCODE
            } finally { $handle.Dispose() }
            $text = $out -join "`n"
            Write-Host "[ValidateDist powershell unreadable-marker-expansion-$($fixture.Name)] EXIT=$code"; Write-Host $text
            Assert ($code -eq 2) "unreadable-marker-expansion-$($fixture.Name) is 'could not examine' and must exit exactly 2, got EXIT=$code"
            Assert ($text -match '(?m)^CANT-EXAMINE: marker-expansion could not read') "unreadable-marker-expansion-$($fixture.Name) did not print a marker-expansion CANT-EXAMINE line: $text"
            Assert ($text -notmatch '(?m)^FAIL:') "unreadable-marker-expansion-$($fixture.Name) reported a wrong artifact for an input it could not read: $text"
            Assert ($text -match [regex]::Escape((Split-Path $target -Leaf))) "unreadable-marker-expansion-$($fixture.Name) did not name the unreadable file: $text"
        }
    }

    # B-464 B9: the denylist named `.claude/plans/` with a forward slash only and no maintainer record
    # path, the contributor guide or the maintainer gates at all.
    It 'case 52: Windows plan paths, meta record paths, the contributor guide and the maintainer gates fail check 6' {
        Assert-Case 'maintainer-records-and-gates' {
            param($d)
            [IO.File]::AppendAllText((Join-Path $d 'README.md'), "`nSee .claude\plans\2026-10-23-x.md, meta/BACKLOG.md, meta/LEARNINGS.md, DEVELOPING.md and scripts/validate-dist.ps1.`n")
        } '\.claude[\\/]plans[\\/]' 'no-meta-leak' -AlsoPattern @(
            [regex]::Escape('\bmeta/(BACKLOG|LEARNINGS|rail-sync|review-ledger|decisions-index|context-footprint)'),
            [regex]::Escape('\bDEVELOPING\.md\b'),
            [regex]::Escape('\b(validate-dist|context-footprint)\.ps1\b'))
    }

} finally { foreach($p in $scratch) { if(Test-Path $p){ Remove-Item -LiteralPath $p -Recurse -Force } } }
exit (Write-TestSummary 'ValidateDist.Tests (B-92)')
