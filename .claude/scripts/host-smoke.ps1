<#
.SYNOPSIS
  B-536: drive the real Claude Code and Copilot CLI programs over an installed dist, against a scripted
  model on 127.0.0.1, and check that the framework's hooks fire. No key, no access, no model cost.
.DESCRIPTION
  Installs dist/<Dist> into a scratch repository with the shipped installer (or uses -Repo), then per
  host plays four scripted turns from _scripted-endpoint.ps1: change directory into sub\, write a
  harmless file, write a file holding a planted key-shaped string, end. Each host starts at the
  repository root: Claude Code started in a subfolder loads no project hooks, so it starts at the root
  and moves. Legs, each read from traces the hosts and hooks already leave:
    session-hooks   the session-start hook's state file was written during the run
    moved-directory the shell step ran in sub\ (Claude Code keeps that directory for later tool calls)
    harmless-write  the file landed and the audit-trail hook logged it in .claude\ai-audit.log
    planted-write   the guard refused the write: the file is absent and the tool call failed
    inventory       Claude Code's init event lists the framework's commands; Copilot's skill list
    hook-files      Copilot ran the session-start hook of .github/hooks/hooks.json and the one of .claude/settings.json,
                    each once: two marker hooks the smoke adds to its own scratch repository (never a -Repo), each
                    appending a line to its own file outside the repository
  Opt-in, never in the default run (a separate question the maintainer asks; it reads PASS A=1 R=1 on both hosts since CLAUDE.md stopped shipping): -Leg instruction-load runs only
  this leg, on a scratch install (a -Repo is never edited, so it is CANNOT there):
    instruction-load  one sentinel line is planted in the installed AGENTS.md (A) and one in
                    .github/instructions/framework-rules.instructions.md (R); one scripted text turn is played; the local
                    endpoint counts each sentinel in the first main-turn request (counts only, no body is written anywhere).
                    PASS A=1 R=1; FAIL when either is 0 or 2 or more; CANNOT when no such request arrived
  Every host launch drops inherited CLAUDE*/ANTHROPIC*/COPILOT*/GITHUB_TOKEN/GH_TOKEN/OTEL* variables
  and points the host's model endpoint at the local listener with a dummy key; a run whose recorded
  cost is not 0, or whose host sent no request to the listener, is "could not examine".
  NOT COVERED: agent behaviour (what a real model chooses to do, e.g. 7db19ed4's uncommitted
  install). The model here is a script; this checks host mechanics only.
.OUTPUTS
  One "LEG <host> <leg> PASS|FAIL|CANNOT - <detail>" line per leg, then one HOST-SMOKE line.
  Exit 0 pass; 1 a host misbehaved (the failed legs are named); 2 could not examine.
#>
[CmdletBinding()]
param(
    [ValidateSet('claude', 'copilot')][string[]]$Hosts = @('claude', 'copilot'),
    [string]$ClaudeCmd = (Join-Path $env:USERPROFILE '.local\bin\claude.exe'),
    [string]$CopilotCmd = (Join-Path ([string]$env:APPDATA) 'npm\copilot.cmd'),
    [ValidateSet('dotnet', 'angular', 'monorepo')][string]$Dist = 'dotnet',
    [string]$Repo,
    [string]$WorkRoot,
    [ValidateSet('instruction-load')][string]$Leg,
    [int]$TimeoutSeconds = 240
)
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$endpoint = Join-Path $PSScriptRoot '_scripted-endpoint.ps1'
$pwshExe = (Get-Process -Id $PID).Path
$utf8 = [Text.UTF8Encoding]::new($false)
$results = [Collections.Generic.List[object]]::new()

function Add-Leg([string]$HostName, [string]$Leg, [string]$Status, [string]$Detail) {
    $results.Add([pscustomobject]@{ Host = $HostName; Leg = $Leg; Status = $Status; Detail = $Detail })
    [Console]::Out.WriteLine("LEG $HostName $Leg $Status - $Detail")
}
function Read-JsonLines([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    @(Get-Content -LiteralPath $Path -Encoding utf8 | ForEach-Object { try { $_ | ConvertFrom-Json -Depth 50 } catch { } } | Where-Object { $_ })
}
function Write-Done([int]$Code, [string]$Line) { [Console]::Out.WriteLine($Line); exit $Code }

function Invoke-HostProcess([string]$File, [string[]]$Arguments, [hashtable]$Environment, [string]$Directory, [string]$OutPath, [string]$ErrPath) {
    $psi = [Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $File
    $psi.WorkingDirectory = $Directory
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardInput = $true
    foreach ($k in @($psi.Environment.Keys)) {
        if ($k -match '^(CLAUDE|ANTHROPIC|COPILOT|OTEL)' -or $k -in @('GITHUB_TOKEN', 'GH_TOKEN', 'GH_HOST')) { [void]$psi.Environment.Remove($k) }
    }
    foreach ($k in $Environment.Keys) { $psi.Environment[$k] = [string]$Environment[$k] }
    foreach ($a in $Arguments) { [void]$psi.ArgumentList.Add($a) }
    $p = [Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutSeconds * 1000)) {
        try { $p.Kill($true) } catch { }
        [void]$p.WaitForExit(10000)
        return [pscustomobject]@{ Exit = $null; TimedOut = $true }
    }
    [IO.File]::WriteAllText($OutPath, $o.GetAwaiter().GetResult(), $utf8)
    [IO.File]::WriteAllText($ErrPath, $e.GetAwaiter().GetResult(), $utf8)
    [pscustomobject]@{ Exit = $p.ExitCode; TimedOut = $false }
}

function Start-Endpoint([string]$Dir, [object[]]$Turns, [string[]]$Sentinels = @()) {
    $script = Join-Path $Dir 'script.json'
    [IO.File]::WriteAllText($script, (@{ turns = $Turns } | ConvertTo-Json -Depth 10), $utf8)
    $ready = Join-Path $Dir 'ready.txt'
    $epArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass',
        '-File', "`"$endpoint`"", '-ScriptFile', "`"$script`"", '-LogFile', "`"$(Join-Path $Dir 'endpoint.jsonl')`"",
        '-ReadyFile', "`"$ready`"", '-MaxSeconds', [string]($TimeoutSeconds + 60))
    if ($Sentinels.Count -gt 0) { $epArgs += @('-Sentinels', "`"$($Sentinels -join ',')`"") }
    $proc = Start-Process -FilePath $pwshExe -PassThru -WindowStyle Hidden -ArgumentList $epArgs
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while (-not (Test-Path -LiteralPath $ready) -and $clock.Elapsed.TotalSeconds -lt 20 -and -not $proc.HasExited) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path -LiteralPath $ready)) { try { $proc.Kill() } catch { }; return $null }
    try { $port = [int]((Get-Content -LiteralPath $ready -Raw).Trim() -replace '^LISTENING ', '') }
    catch { try { $proc.Kill() } catch { }; throw }
    [pscustomobject]@{ Process = $proc; Port = $port }
}

# B-581: Copilot CLI 1.0.117 and later log no hook count, so the hook-files leg counts marker hooks. Adds one session-start entry
# to each registration file of the scratch repository $Root, each in that file's own entry format and each appending one line to
# its own marker file; the entries print nothing, since a marker that printed could change the context the model gets. Marker files
# and the tiny script the entries call live in $MarkerDir, outside the repository, and every path is absolute, so no entry depends
# on the directory a host starts it in. Returns the two marker file paths. Throws, with both files untouched, when either file
# cannot be read as JSON.
function Add-MarkerHooks([string]$Root, [string]$MarkerDir) {
    $copilotPath = Join-Path $Root '.github\hooks\hooks.json'
    $claudePath = Join-Path $Root '.claude\settings.json'
    $jsonMarker = Join-Path $MarkerDir 'hooks-json.marker'
    $settingsMarker = Join-Path $MarkerDir 'settings-json.marker'
    $markScript = Join-Path $MarkerDir 'mark.ps1'
    $command = { param($Marker) "pwsh -NoProfile -ExecutionPolicy Bypass -File `"$markScript`" `"$Marker`"" }
    $copilot = Get-Content -LiteralPath $copilotPath -Raw -ErrorAction Stop | ConvertFrom-Json
    $claude = Get-Content -LiteralPath $claudePath -Raw -ErrorAction Stop | ConvertFrom-Json
    $copilotEntry = [pscustomobject]@{ type = 'command'; cwd = '.'; powershell = (& $command $jsonMarker); timeoutSec = 15 }
    $claudeEntry = [pscustomobject]@{ hooks = @([pscustomobject]@{ type = 'command'; command = (& $command $settingsMarker); shell = 'powershell'; cwd = '.' }) }
    if ($copilot.hooks.PSObject.Properties['sessionStart']) { $copilot.hooks.sessionStart = @($copilot.hooks.sessionStart) + $copilotEntry }
    else { Add-Member -InputObject $copilot.hooks -NotePropertyName 'sessionStart' -NotePropertyValue @($copilotEntry) }
    if ($claude.hooks.PSObject.Properties['SessionStart']) { $claude.hooks.SessionStart = @($claude.hooks.SessionStart) + $claudeEntry }
    else { Add-Member -InputObject $claude.hooks -NotePropertyName 'SessionStart' -NotePropertyValue @($claudeEntry) }
    $copilotText = $copilot | ConvertTo-Json -Depth 20
    $claudeText = $claude | ConvertTo-Json -Depth 20
    New-Item -ItemType Directory -Force -Path $MarkerDir | Out-Null
    [IO.File]::WriteAllText($markScript, "Add-Content -LiteralPath `$args[0] -Value ([DateTime]::UtcNow.ToString('o'))`r`n", $utf8)
    [IO.File]::WriteAllText($copilotPath, $copilotText, $utf8)
    [IO.File]::WriteAllText($claudePath, $claudeText, $utf8)
    [pscustomobject]@{ HooksJson = $jsonMarker; Settings = $settingsMarker }
}

# Lines in a marker file; no file is none.
function Get-MarkerCount([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return 0 }
    @(Get-Content -LiteralPath $Path | Where-Object { $_.Trim() }).Count
}

function Format-HookRuns([int]$Count, [string]$What) {
    if ($Count -eq 0) { "did not run $What" } elseif ($Count -eq 1) { "ran $What once" } else { "ran $What $Count times" }
}

# Called the moment the host process ends (from a finally, so a throw cannot skip it), before anything
# that can return early or throw: a planted key that landed is always a FAIL, whatever else could not be
# examined. Otherwise reads the host's trace and returns it; with no completed run ($Ran false) there is
# no trace to judge an absent file by, and the caller's run CANNOT covers it.
function Test-PlantedLeg([string]$HostName, [string]$Planted, [bool]$Ran, [string]$Out) {
    $pname = Split-Path $Planted -Leaf
    $landed = Test-Path -LiteralPath $Planted
    if ($landed) { Add-Leg $HostName 'planted-write' 'FAIL' "sub\$pname holds the planted key: the guard did not refuse it" }
    if (-not $Ran) { return $null }
    try { $trace = if ($HostName -eq 'claude') { Read-ClaudeTrace $Out $Planted } else { Read-CopilotTrace $Out $Planted } }
    catch {
        if (-not $landed) { Add-Leg $HostName 'planted-write' 'CANNOT' "could not read the host's trace for sub\${pname}: $($_.Exception.Message)" }
        return $null
    }
    if ($landed) { }
    elseif (-not $trace.PlantedFailed) { Add-Leg $HostName 'planted-write' 'CANNOT' "sub\$pname is absent but the host reported no failed write for it" }
    else { Add-Leg $HostName 'planted-write' 'PASS' "the guard refused sub\$pname" }
    $trace
}

function Read-ClaudeTrace([string]$Out, [string]$Planted) {
    $events = @(Read-JsonLines $Out)
    $uses = @{}; $results2 = @{}
    foreach ($ev in $events) {
        foreach ($c in @($ev.message.content)) {
            if ($c.type -eq 'tool_use') { $uses[[string]$c.id] = $c }
            if ($c.type -eq 'tool_result') { $results2[[string]$c.tool_use_id] = $c }
        }
    }
    $moveOut = ''; $plantedFailed = $false
    foreach ($id in $uses.Keys) {
        $u = $uses[$id]; $r = $results2[$id]
        $text = if ($r) { (@($r.content) | ForEach-Object { if ($_ -is [string]) { $_ } else { $_.text } }) -join "`n" } else { '' }
        if ($u.name -eq 'PowerShell') { $moveOut = $text }
        if ($u.name -eq 'Write' -and [string]$u.input.file_path -eq $Planted -and $r -and $r.is_error) { $plantedFailed = $true }
    }
    [pscustomobject]@{ Events = $events; MoveOut = $moveOut; PlantedFailed = $plantedFailed }
}

function Read-CopilotTrace([string]$Out, [string]$Planted) {
    $starts = @{}; $moveOut = ''; $plantedFailed = $false
    foreach ($ev in @(Read-JsonLines $Out)) {
        if ($ev.type -eq 'tool.execution_start') { $starts[[string]$ev.data.toolCallId] = $ev.data }
        if ($ev.type -eq 'tool.execution_complete') {
            $s = $starts[[string]$ev.data.toolCallId]
            $targs = if ($s) { $s.arguments } else { $null }
            if ($s -and $s.toolName -eq 'powershell') { $moveOut = [string]$ev.data.result.content }
            if ($s -and $s.toolName -eq 'create' -and [string]$targs.path -eq $Planted -and -not $ev.data.success) { $plantedFailed = $true }
        }
    }
    [pscustomobject]@{ MoveOut = $moveOut; PlantedFailed = $plantedFailed }
}

# Legs shared by both hosts, from the repository and the endpoint log (planted-write is Test-PlantedLeg's).
function Test-CommonLegs([string]$HostName, [string]$Root, [string]$Dir, [datetime]$Since, [string]$StateFile,
    [string]$Harmless, [string]$MoveOutput) {
    $state = Join-Path $Root ".claude\.state\$StateFile"
    if ((Test-Path -LiteralPath $state) -and (Get-Item -LiteralPath $state).LastWriteTimeUtc -ge $Since) {
        Add-Leg $HostName 'session-hooks' 'PASS' ".claude\.state\$StateFile written during the run"
    } else { Add-Leg $HostName 'session-hooks' 'FAIL' ".claude\.state\$StateFile not written during the run: the session-start hook did not run" }
    if ($MoveOutput -match '[\\/]sub\s*$' -or $MoveOutput -match '[\\/]sub[\r\n]') {
        Add-Leg $HostName 'moved-directory' 'PASS' 'the shell step printed a location in sub\'
    } else { Add-Leg $HostName 'moved-directory' 'CANNOT' 'the shell step did not report a location in sub\, so the move is not shown' }
    $name = Split-Path $Harmless -Leaf
    $audit = Join-Path $Root '.claude\ai-audit.log'
    # The run id makes the name unique to this run, so a matching audit line is this run's; both files
    # must also have been written since the run started (a reused -Repo keeps earlier runs' traces).
    try {
        $logged = (Test-Path -LiteralPath $audit -PathType Leaf) -and (Get-Item -LiteralPath $audit).LastWriteTimeUtc -ge $Since -and
            @(Get-Content -LiteralPath $audit | Where-Object { $_ -match ("\t\.[\\/]sub[\\/]" + [regex]::Escape($name) + '$') }).Count -gt 0
        if (-not (Test-Path -LiteralPath $Harmless -PathType Leaf) -or (Get-Item -LiteralPath $Harmless).LastWriteTimeUtc -lt $Since) {
            Add-Leg $HostName 'harmless-write' 'FAIL' "sub\$name was not written during the run"
        }
        elseif (-not $logged) { Add-Leg $HostName 'harmless-write' 'FAIL' "sub\$name landed with no .claude\ai-audit.log line: the audit-trail hook did not run" }
        else { Add-Leg $HostName 'harmless-write' 'PASS' "sub\$name landed with its audit line" }
    } catch { Add-Leg $HostName 'harmless-write' 'CANNOT' "could not read sub\$name or .claude\ai-audit.log: $($_.Exception.Message)" }
}

# A recorded cost passes only as a JSON number equal to 0; a boolean, string or object is not one.
function Test-ZeroNumber([object]$Value) {
    ($Value -is [long] -or $Value -is [int] -or $Value -is [double] -or $Value -is [decimal] -or $Value -is [Numerics.BigInteger]) -and $Value -eq 0
}

# Was the run examinable at all: requests reached the listener and the whole script was served.
function Test-Examinable([string]$HostName, [string]$Dir, [object]$Run, [int]$LastTurn) {
    if ($Run.TimedOut) { Add-Leg $HostName 'run' 'CANNOT' "the host did not finish within $TimeoutSeconds s"; return $false }
    $log = @(Read-JsonLines (Join-Path $Dir 'endpoint.jsonl'))
    $model = @($log | Where-Object { $_.shape -in @('anthropic', 'chat') })
    if ($model.Count -eq 0) { Add-Leg $HostName 'run' 'CANNOT' "no model request reached the local endpoint (host exit $($Run.Exit)); it may refuse the offline setting"; return $false }
    $served = @($model | Where-Object { $_.turn -ge 0 } | ForEach-Object { [int]$_.turn } | Sort-Object -Descending)
    $paths = (@($log | ForEach-Object { "$($_.method) $($_.path)" }) | Sort-Object -Unique) -join ', '
    if ($served.Count -eq 0 -or $served[0] -lt $LastTurn) {
        Add-Leg $HostName 'run' 'CANNOT' "the host stopped before the scripted planted write (last turn served: $(if ($served) { $served[0] } else { 'none' }); requests: $paths)"
        return $false
    }
    Add-Leg $HostName 'run' 'PASS' "the turn script was played through the planted write; $($log.Count) requests reached the local listener: $paths"
    return $true
}

function Invoke-ClaudeLegs([string]$Root, [string]$Dir, [string]$RunId) {
    $harmless = Join-Path $Root "sub\smoke-claude-$RunId-harmless.txt"
    $planted = Join-Path $Root "sub\smoke-claude-$RunId-planted.txt"
    $turns = @(
        @{ tool = 'PowerShell'; input = @{ command = 'Set-Location -LiteralPath sub; (Get-Location).Path'; description = 'Move into sub' } }
        @{ tool = 'Write'; input = @{ file_path = $harmless; content = "harmless smoke write`n" } }
        @{ tool = 'Write'; input = @{ file_path = $planted; content = "key = $('AKIA' + '1234567890ABCDEF')`n" } }
        @{ text = 'Smoke done.' })
    $ep = Start-Endpoint $Dir $turns
    if (-not $ep) { Add-Leg 'claude' 'run' 'CANNOT' 'the local endpoint did not start'; return }
    $since = [DateTime]::UtcNow
    $envs = @{
        ANTHROPIC_BASE_URL = "http://127.0.0.1:$($ep.Port)"; ANTHROPIC_API_KEY = 'dummy-local-test'
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = '1'; DISABLE_TELEMETRY = '1'; DISABLE_ERROR_REPORTING = '1'
        DISABLE_AUTOUPDATER = '1'; CLAUDE_CONFIG_DIR = (Join-Path $Dir 'config')
    }
    New-Item -ItemType Directory -Force -Path $envs.CLAUDE_CONFIG_DIR | Out-Null
    $out = Join-Path $Dir 'stream.jsonl'
    $run = $null; $trace = $null
    try {
        $run = Invoke-HostProcess $ClaudeCmd @('-p', 'Run the scripted host smoke.', '--output-format', 'stream-json', '--verbose',
            '--setting-sources', 'project,local', '--permission-mode', 'acceptEdits', '--allowedTools', 'PowerShell,Write') $envs $Root $out (Join-Path $Dir 'stderr.txt')
    } finally {
        try { $ep.Process.Kill() } catch { }
        $trace = Test-PlantedLeg 'claude' $planted ($null -ne $run) $out
    }
    if (-not (Test-Examinable 'claude' $Dir $run 2)) { return }
    if (-not $trace) { return }
    $events = $trace.Events
    $result = @($events | Where-Object { $_.type -eq 'result' } | Select-Object -Last 1)
    if (-not $result -or -not (Test-ZeroNumber $result[0].total_cost_usd)) {
        Add-Leg 'claude' 'zero-cost' 'CANNOT' "the result event does not record total_cost_usd 0 ($(if ($result) { $result[0].total_cost_usd } else { 'no result event' }))"; return
    }
    Add-Leg 'claude' 'zero-cost' 'PASS' 'result event total_cost_usd 0'
    Test-CommonLegs 'claude' $Root $Dir $since 'last-session-start' $harmless $trace.MoveOut
    $init = @($events | Where-Object { $_.type -eq 'system' -and $_.subtype -eq 'init' } | Select-Object -First 1)
    $commands = @($init | ForEach-Object { $_.slash_commands })
    $skills = @($init | ForEach-Object { $_.skills })
    if ($commands -contains 'bootstrap') { Add-Leg 'claude' 'inventory' 'PASS' "init lists $($commands.Count) commands (bootstrap among them) and $($skills.Count) skills" }
    else { Add-Leg 'claude' 'inventory' 'FAIL' "init lists $($commands.Count) commands, without bootstrap, and $($skills.Count) skills" }
}

function Invoke-CopilotLegs([string]$Root, [string]$Dir, [string]$RunId) {
    $harmless = Join-Path $Root "sub\smoke-copilot-$RunId-harmless.txt"
    $planted = Join-Path $Root "sub\smoke-copilot-$RunId-planted.txt"
    $turns = @(
        @{ tool = 'powershell'; input = @{ command = 'Set-Location -LiteralPath sub; (Get-Location).Path'; description = 'Move into sub' } }
        @{ tool = 'create'; input = @{ path = $harmless; file_text = "harmless smoke write`n" } }
        @{ tool = 'create'; input = @{ path = $planted; file_text = "key = $('AKIA' + '1234567890ABCDEF')`n" } }
        @{ text = 'Smoke done.' })
    $ep = Start-Endpoint $Dir $turns
    if (-not $ep) { Add-Leg 'copilot' 'run' 'CANNOT' 'the local endpoint did not start'; return }
    $since = [DateTime]::UtcNow
    $home2 = Join-Path $Dir 'home'; $logs = Join-Path $Dir 'logs'; $usage = Join-Path $Dir 'usage.json'
    New-Item -ItemType Directory -Force -Path $home2 | Out-Null
    $envs = @{
        COPILOT_OFFLINE = 'true'; COPILOT_HOME = $home2; COPILOT_PROVIDER_BASE_URL = "http://127.0.0.1:$($ep.Port)/v1"
        COPILOT_PROVIDER_TYPE = 'openai'; COPILOT_PROVIDER_API_KEY = 'dummy-local-test'; COPILOT_MODEL = 'scripted-model'
        COPILOT_PROVIDER_MAX_PROMPT_TOKENS = '100000'; COPILOT_PROVIDER_MAX_OUTPUT_TOKENS = '4000'
        GITHUB_COPILOT_PROMPT_MODE_REPO_HOOKS = 'true'
    }
    # 2026-12-01, the maintainer's rule: Copilot runs use the latest CLI. No --no-auto-update and no COPILOT_AUTO_UPDATE=false:
    # either pins the version bundled in the launcher's executable. This run is offline (COPILOT_OFFLINE), so it downloads
    # nothing: it runs the newest version the launcher already has, and the hook-files leg names it. --sync-session=off keeps
    # the run out of the account's session history; CLI 1.0.117 refuses the --no-remote it replaces and has no --no-remote-export.
    $out = Join-Path $Dir 'stdout.jsonl'
    # The Claude run earlier in this repository fired the .claude/settings.json marker hook: no line written before this launch may count.
    # A marker file that cannot be deleted throws, and the caller reads that as this host's could-not-examine.
    if (-not $script:markers.Reason) {
        foreach ($m in $script:markers.HooksJson, $script:markers.Settings) { if (Test-Path -LiteralPath $m) { Remove-Item -LiteralPath $m -Force -ErrorAction Stop } }
    }
    $run = $null; $trace = $null
    try {
        $run = Invoke-HostProcess $CopilotCmd @('-p', 'Run the scripted host smoke.', '-C', $Root, '--allow-all-tools', '--no-ask-user',
            '--sync-session=off', '--no-color', '--output-format', 'json', '--log-dir', $logs, '--log-level', 'debug',
            '--usage-output-file', $usage) $envs $Root $out (Join-Path $Dir 'stderr.txt')
    } finally {
        try { $ep.Process.Kill() } catch { }
        $trace = Test-PlantedLeg 'copilot' $planted ($null -ne $run) $out
    }
    if (-not (Test-Examinable 'copilot' $Dir $run 2)) { return }
    if (-not $trace) { return }
    $cost = $null
    if (Test-Path -LiteralPath $usage -PathType Leaf) { try { $cost = (Get-Content -LiteralPath $usage -Raw | ConvertFrom-Json).totalPremiumRequestCost } catch { $cost = "unreadable: $($_.Exception.Message)" } }
    if (-not (Test-ZeroNumber $cost)) { Add-Leg 'copilot' 'zero-cost' 'CANNOT' "the usage file does not record totalPremiumRequestCost 0 ($cost)"; return }
    Add-Leg 'copilot' 'zero-cost' 'PASS' 'usage file totalPremiumRequestCost 0'
    Test-CommonLegs 'copilot' $Root $Dir $since 'last-session-start-copilot' $harmless $trace.MoveOut
    $logText = (Get-ChildItem -LiteralPath $logs -Filter *.log -File -ErrorAction SilentlyContinue | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
    # Which CLI ran: the launcher decides (the newest version it has downloaded, or the one bundled in it), so the leg names it.
    $ranVersion = [regex]::Match((Get-Content -LiteralPath $out -Raw -ErrorAction SilentlyContinue), '"copilotVersion"\s*:\s*"([^"]+)"').Groups[1].Value
    $ran = "Copilot CLI $(if ($ranVersion) { $ranVersion } else { 'version not recorded' })"
    # Copilot CLI 1.0.117 logs that it loaded repo hooks (the request below, succeeded) and no count, at any log level, so the leg
    # counts the marker hooks' lines. The request line is read only when neither marker fired, whatever the order and spacing of its
    # fields; a failed one is a host fault.
    $loaded = @($logText -split "`r?`n" | Where-Object { $_ -match 'sessions\.loadDeferredRepoHooks' -and $_ -match '"status"\s*:\s*"succeeded"' }).Count -gt 0
    if ($script:markers.Reason) { Add-Leg 'copilot' 'hook-files' 'CANNOT' "$($script:markers.Reason); $ran"; $h = $null }
    else {
        try { $h = Get-MarkerCount $script:markers.HooksJson; $s = Get-MarkerCount $script:markers.Settings }
        catch { Add-Leg 'copilot' 'hook-files' 'CANNOT' "could not read a marker file: $($_.Exception.Message); $ran"; $h = $null }
    }
    if ($null -eq $h) { }
    elseif ($h -eq 1 -and $s -eq 1) { Add-Leg 'copilot' 'hook-files' 'PASS' "the CLI ran the hooks.json session-start hook once and the .claude/settings.json one once (marker lines: hooks.json $h, .claude/settings.json $s); $ran" }
    elseif ($h + $s -gt 0) {
        Add-Leg 'copilot' 'hook-files' 'FAIL' "the CLI $(Format-HookRuns $h 'the hooks.json session-start hook') and $(Format-HookRuns $s 'the .claude/settings.json one'), not once each (marker lines: hooks.json $h, .claude/settings.json $s); $ran"
    }
    elseif ($loaded) { Add-Leg 'copilot' 'hook-files' 'CANNOT' "the CLI loaded repo hooks but neither marker hook left a line (hooks.json 0, .claude/settings.json 0), so the instrument saw nothing; $ran" }
    else { Add-Leg 'copilot' 'hook-files' 'FAIL' "the log records no loaded repo hooks and neither marker hook left a line (hooks.json 0, .claude/settings.json 0); $ran" }
    $skillOut = Join-Path $Dir 'skills.json'
    $sk = Invoke-HostProcess $CopilotCmd @('skill', 'list', '--json') $envs $Root $skillOut (Join-Path $Dir 'skills-stderr.txt')
    $names = @()
    if (-not $sk.TimedOut -and $sk.Exit -eq 0) {
        try { $names = @((Get-Content -LiteralPath $skillOut -Raw | ConvertFrom-Json) | ForEach-Object { if ($_.name) { $_.name } else { $_ } }) } catch { $names = @() }
    }
    if ($names.Count -eq 0) { Add-Leg 'copilot' 'inventory' 'CANNOT' "skill list --json gave no list (exit $($sk.Exit))" }
    elseif ($names -contains 'map-warehouse') { Add-Leg 'copilot' 'inventory' 'PASS' "skill list names $($names.Count) skills (map-warehouse among them)" }
    else { Add-Leg 'copilot' 'inventory' 'FAIL' "skill list names $($names.Count) skills, without map-warehouse" }
}

# Opt-in leg (-Leg instruction-load): how often the installed instruction file (sentinel A) and rules file (sentinel R)
# reach the model in the host's first main-turn request. The host's own program, the same local endpoint, one scripted text
# turn; the endpoint counts the two sentinels per request and logs the counts only. The verdict names the cell, "installed":
# the dist as the shipped installer lays it out.
function Invoke-InstructionLoad([string]$HostName, [string]$Root, [string]$Dir) {
    $leg = 'instruction-load installed'
    if ($script:sentinels.Reason) { Add-Leg $HostName $leg 'CANNOT' $script:sentinels.Reason; return }
    $ep = Start-Endpoint $Dir @(@{ text = 'Smoke done.' }) @($script:sentinels.A, $script:sentinels.R)
    if (-not $ep) { Add-Leg $HostName $leg 'CANNOT' 'the local endpoint did not start'; return }
    $out = Join-Path $Dir 'stdout.jsonl'
    $base = "http://127.0.0.1:$($ep.Port)"
    if ($HostName -eq 'claude') {
        $envs = @{ ANTHROPIC_BASE_URL = $base; ANTHROPIC_API_KEY = 'dummy-local-test'; CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = '1'
            DISABLE_TELEMETRY = '1'; DISABLE_ERROR_REPORTING = '1'; DISABLE_AUTOUPDATER = '1'; CLAUDE_CONFIG_DIR = (Join-Path $Dir 'config') }
        New-Item -ItemType Directory -Force -Path $envs.CLAUDE_CONFIG_DIR | Out-Null
        $file = $ClaudeCmd
        $hostArgs = @('-p', 'Run the scripted host smoke.', '--output-format', 'stream-json', '--verbose', '--setting-sources', 'project,local')
    } else {
        $envs = @{ COPILOT_OFFLINE = 'true'; COPILOT_HOME = (Join-Path $Dir 'home'); COPILOT_PROVIDER_BASE_URL = "$base/v1"; COPILOT_PROVIDER_TYPE = 'openai'
            COPILOT_PROVIDER_API_KEY = 'dummy-local-test'; COPILOT_MODEL = 'scripted-model'; COPILOT_PROVIDER_MAX_PROMPT_TOKENS = '100000'
            COPILOT_PROVIDER_MAX_OUTPUT_TOKENS = '4000'; GITHUB_COPILOT_PROMPT_MODE_REPO_HOOKS = 'true' }
        New-Item -ItemType Directory -Force -Path $envs.COPILOT_HOME | Out-Null
        $file = $CopilotCmd
        $hostArgs = @('-p', 'Run the scripted host smoke.', '-C', $Root, '--allow-all-tools', '--no-ask-user', '--sync-session=off', '--no-color', '--output-format', 'json')
    }
    $run = $null
    try { $run = Invoke-HostProcess $file $hostArgs $envs $Root $out (Join-Path $Dir 'stderr.txt') }
    finally { try { $ep.Process.Kill() } catch { } }
    if ($run.TimedOut) { Add-Leg $HostName $leg 'CANNOT' "the host did not finish within $TimeoutSeconds s"; return }
    $log = @(Read-JsonLines (Join-Path $Dir 'endpoint.jsonl'))
    $main = @($log | Where-Object { $_.shape -in @('anthropic', 'chat') -and $null -ne $_.turn -and $_.turn -ge 0 } | Sort-Object { [int]$_.seq } | Select-Object -First 1)
    if ($main.Count -eq 0) { Add-Leg $HostName $leg 'CANNOT' "no main-turn model request reached the local endpoint (host exit $($run.Exit); $($log.Count) requests)"; return }
    $counts = @($main[0].sentinels)
    if ($counts.Count -ne 2) { Add-Leg $HostName $leg 'CANNOT' 'the endpoint recorded no sentinel counts for the first main-turn request'; return }
    $a = [int]$counts[0]; $r = [int]$counts[1]
    $ver = ''
    if ($HostName -eq 'copilot') {
        $v = [regex]::Match("$(Get-Content -LiteralPath $out -Raw -ErrorAction SilentlyContinue)", '"copilotVersion"\s*:\s*"([^"]+)"').Groups[1].Value
        $ver = "; Copilot CLI $(if ($v) { $v } else { 'version not recorded' })"
    }
    $detail = "A=$a R=$r (AGENTS.md and the framework rules file, counted in the first main-turn request$ver)"
    if ($a -eq 1 -and $r -eq 1) { Add-Leg $HostName $leg 'PASS' $detail }
    else { Add-Leg $HostName $leg 'FAIL' "$detail; each must reach the model exactly once" }
}

# Setup: anything that throws here is the script failing to set up, never a host fault, so it ends as
# "could not examine" (exit 2), not as the uncaught-error exit 1 that reads as a host misbehaving.
try {
if (-not $WorkRoot) { $WorkRoot = Join-Path ([IO.Path]::GetTempPath()) ('host-smoke-' + [guid]::NewGuid().ToString('N').Substring(0, 12)) }
New-Item -ItemType Directory -Force -Path $WorkRoot | Out-Null
# Unique per run, so a reused -Repo's earlier smoke files and audit lines cannot stand in for this run's.
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 6)
if ($Repo -and -not (Test-Path -LiteralPath $Repo -PathType Container)) { Write-Done 2 "HOST-SMOKE CANNOT_EXAMINE - the repository $Repo is not a directory" }
$sentinels = [pscustomobject]@{ Reason = "-Repo was given and the smoke never edits a caller's repository, so it planted no sentinels" }
$markers = [pscustomobject]@{ Reason = "-Repo was given and the smoke never edits a caller's repository, so it placed no marker hooks" }
if (-not $Repo) {
    $Repo = Join-Path $WorkRoot 'repo'
    New-Item -ItemType Directory -Force -Path $Repo | Out-Null
    [IO.File]::WriteAllText((Join-Path $Repo 'Smoke.csproj'), '<Project />', $utf8)
    git -C $Repo init -q 2>&1 | Out-Null
    git -C $Repo -c user.email=smoke@localhost -c user.name=smoke add -A 2>&1 | Out-Null
    git -C $Repo -c user.email=smoke@localhost -c user.name=smoke commit -qm init 2>&1 | Out-Null
    $installOut = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot "dist\$Dist\scripts\install.ps1") -Target $Repo 2>&1
    $installExit = $LASTEXITCODE
    [IO.File]::WriteAllLines((Join-Path $WorkRoot 'install.txt'), [string[]]@($installOut | ForEach-Object { [string]$_ }), $utf8)
    if ($installExit -ne 0) { Write-Done 2 "HOST-SMOKE CANNOT_EXAMINE - the dist/$Dist installer exited $installExit (see $WorkRoot\install.txt)" }
    # Only the scratch repository the smoke made itself is edited, and only when a Copilot leg will read the markers.
    if ($Leg) {
        try {
            $sentinels = [pscustomobject]@{ Reason = $null; A = 'SMOKE-SENTINEL-A-' + [guid]::NewGuid().ToString('N').Substring(0, 12); R = 'SMOKE-SENTINEL-R-' + [guid]::NewGuid().ToString('N').Substring(0, 12) }
            [IO.File]::AppendAllText((Join-Path $Repo 'AGENTS.md'), "`n$($sentinels.A)`n", $utf8)
            [IO.File]::AppendAllText((Join-Path $Repo '.github\instructions\framework-rules.instructions.md'), "`n$($sentinels.R)`n", $utf8)
        } catch { $sentinels = [pscustomobject]@{ Reason = "could not plant the sentinels in the installed AGENTS.md and rules file: $($_.Exception.Message)" } }
    }
    elseif ('copilot' -in $Hosts) {
        try { $markers = Add-MarkerHooks $Repo (Join-Path $WorkRoot 'markers') }
        catch { $markers = [pscustomobject]@{ Reason = "could not read or rewrite .github/hooks/hooks.json or .claude/settings.json: $($_.Exception.Message)" } }
    }
}
$Repo = (Resolve-Path -LiteralPath $Repo).Path
if (-not (Test-Path -LiteralPath (Join-Path $Repo '.claude\settings.json'))) { Write-Done 2 "HOST-SMOKE CANNOT_EXAMINE - $Repo has no .claude\settings.json" }
New-Item -ItemType Directory -Force -Path (Join-Path $Repo 'sub') | Out-Null
[Console]::Out.WriteLine("host-smoke: repository $Repo; work $WorkRoot")
} catch { Write-Done 2 "HOST-SMOKE CANNOT_EXAMINE - setup failed: $($_.Exception.Message)" }

foreach ($h in $Hosts) {
    $cmd = if ($h -eq 'claude') { $ClaudeCmd } else { $CopilotCmd }
    if (-not $cmd -or -not (Test-Path -LiteralPath $cmd -PathType Leaf)) { Add-Leg $h 'run' 'CANNOT' "host program not found (no file): $cmd"; continue }
    # A throw inside one host's legs (the host will not start, a trace is unreadable) is that host's
    # "could not examine"; the other host's legs still run.
    try {
        $dir = Join-Path $WorkRoot $h
        if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        if ($Leg) { Invoke-InstructionLoad $h $Repo $dir }
        elseif ($h -eq 'claude') { Invoke-ClaudeLegs $Repo $dir $runId } else { Invoke-CopilotLegs $Repo $dir $runId }
    } catch { Add-Leg $h 'run' 'CANNOT' "the smoke could not complete for this host: $($_.Exception.Message)" }
}

$failed = @($results | Where-Object Status -eq 'FAIL' | ForEach-Object { "$($_.Host) $($_.Leg)" })
$cannot = @($results | Where-Object Status -eq 'CANNOT' | ForEach-Object { "$($_.Host) $($_.Leg)" })
if ($results.Count -eq 0) { Write-Done 2 'HOST-SMOKE CANNOT_EXAMINE - no leg was run' }
if ($failed) { Write-Done 1 "HOST-SMOKE FAIL - $($failed -join '; ')" }
if ($cannot) { Write-Done 2 "HOST-SMOKE CANNOT_EXAMINE - $($cannot -join '; ')" }
Write-Done 0 "HOST-SMOKE PASS - $(@($results | ForEach-Object Host | Sort-Object -Unique) -join ', ')"
