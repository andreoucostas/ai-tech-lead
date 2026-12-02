# B-536: host-smoke.ps1's own classification, against fake host programs that talk to the real
# scripted endpoint on 127.0.0.1. No real host and no model is started.
. (Join-Path $PSScriptRoot '_HookHarness.ps1')
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$smoke = Join-Path $repoRoot '.claude\scripts\host-smoke.ps1'
$pwshExe = (Get-Process -Id $PID).Path
Reset-Tests

# The fake host: records the CLAUDE/ANTHROPIC/COPILOT variable names it was started with, asks the endpoint
# for all four scripted turns, then acts them out as the behaviour says and leaves the traces a real host
# and the shipped hooks leave (state file, audit line, stream or events, usage file, log).
$fakeHost = @'
$kind = $args[0]; $behaviour = $args[1]; $rest = @($args | Select-Object -Skip 2)
$root = (Get-Location).Path
@(Get-ChildItem env: | Where-Object Name -match '^(CLAUDE|ANTHROPIC|COPILOT)' | ForEach-Object { "$($_.Name)=$(if ($_.Name -match 'BASE_URL') { $_.Value } else { 'set' })" }) |
    Set-Content -LiteralPath (Join-Path $PSScriptRoot "env-$kind.txt")
if ($kind -eq 'copilot' -and $rest[0] -eq 'skill') { '[{"name":"map-warehouse"}]'; exit 0 }
Set-Content -LiteralPath (Join-Path $PSScriptRoot "args-$kind.txt") -Value @($rest | ForEach-Object { [string]$_ })
if ($behaviour -eq 'silent') { exit 0 }
$opt = @{}; for ($i = 0; $i -lt $rest.Count - 1; $i++) { if ($rest[$i] -like '--*') { $opt[$rest[$i]] = $rest[$i + 1] } }
$uri = if ($kind -eq 'claude') { "$env:ANTHROPIC_BASE_URL/v1/messages" } else { "$env:COPILOT_PROVIDER_BASE_URL/chat/completions" }
$lastTurn = if ($behaviour -in @('stop1', 'leakstop')) { 1 } else { 2 }
# -Leg instruction-load: send one main-turn request holding the installed instruction file and rules file as the behaviour says
# (il-once: each once; il-dup: the instruction file twice; il-norules: no rules file), then stop.
if ($behaviour -like 'il-*') {
    $ia = Get-Content -LiteralPath (Join-Path $root 'AGENTS.md') -Raw
    $ir = Get-Content -LiteralPath (Join-Path $root '.github\instructions\framework-rules.instructions.md') -Raw
    $loaded = switch ($behaviour) { 'il-dup' { "$ia`n$ir`n$ia" } 'il-norules' { $ia } default { "$ia`n$ir" } }
    $body = @{ model = 'fake'; stream = $false; messages = @(@{ role = 'user'; content = $loaded }); tools = @(@{ name = 't'; type = 'function'; function = @{ name = 't' } }) } | ConvertTo-Json -Depth 6
    Invoke-RestMethod -Method Post -Uri $uri -Body $body -ContentType 'application/json' | Out-Null
    exit 0
}
$steps = foreach ($n in 0..$lastTurn) {
    $messages = @(@{ role = 'user'; content = 'go' })
    if ($n -gt 0) { $messages += @(1..$n | ForEach-Object { @{ role = 'assistant'; content = 'x' } }) }
    $body = @{ model = 'fake'; stream = $false; messages = $messages; tools = @(@{ name = 't'; type = 'function'; function = @{ name = 't' } }) } | ConvertTo-Json -Depth 6
    $r = Invoke-RestMethod -Method Post -Uri $uri -Body $body -ContentType 'application/json'
    if ($kind -eq 'claude') { $c = $r.content[0]; [pscustomobject]@{ Name = $c.name; Input = $c.input } }
    else { $c = $r.choices[0].message.tool_calls[0].function; [pscustomobject]@{ Name = $c.name; Input = ($c.arguments | ConvertFrom-Json) } }
}
# Session start: run the session-start entries registered in the repository the way a host does, each command
# string through pwsh from the repository root, and record what was run. The framework's own hook scripts
# and the placeholder entries of the -Repo fixtures are skipped; what is left is the smoke's marker hooks.
# nomarker, spaced and loadfailed run none; jsononly runs hooks.json's alone (Claude Code runs settings.json's alone).
$registered = @()
try {
    if ($kind -eq 'copilot' -and $behaviour -notin @('nomarker', 'spaced', 'loadfailed')) {
        $registered += @((Get-Content -LiteralPath (Join-Path $root '.github\hooks\hooks.json') -Raw | ConvertFrom-Json).hooks.sessionStart | ForEach-Object { $_.powershell })
    }
    if ($kind -eq 'claude' -or ($kind -eq 'copilot' -and $behaviour -notin @('nomarker', 'spaced', 'loadfailed', 'jsononly'))) {
        $registered += @((Get-Content -LiteralPath (Join-Path $root '.claude\settings.json') -Raw | ConvertFrom-Json).hooks.SessionStart | ForEach-Object { $_.hooks } | ForEach-Object { $_.command })
    }
} catch { }
foreach ($c in @($registered | Where-Object { $_ -and $_ -ne 'x' -and $_ -notmatch '\.claude[\\/]hooks[\\/]' })) {
    Add-Content -LiteralPath (Join-Path $PSScriptRoot "ran-$kind.txt") -Value $c
    & (Get-Process -Id $PID).Path -NoProfile -Command $c *> $null
}
$state = Join-Path $root '.claude\.state'; New-Item -ItemType Directory -Force $state | Out-Null
Set-Content -LiteralPath (Join-Path $state $(if ($kind -eq 'claude') { 'last-session-start' } else { 'last-session-start-copilot' })) -Value 'now'
$lines = @(); $i = 0
if ($kind -eq 'claude') { $lines += '{"type":"system","subtype":"init","slash_commands":["bootstrap"],"skills":[]}' }
elseif ($kind -eq 'copilot') { $lines += '{"type":"session.start","data":{"copilotVersion":"9.9.9-fake"}}' }
foreach ($s in $steps) {
    $i++; $text = 'ok'; $failed = $false
    $path = if ($s.Input.file_path) { $s.Input.file_path } else { $s.Input.path }
    if ($s.Name -in @('PowerShell', 'powershell')) { $text = if ($behaviour -eq 'nomove') { $root } else { Join-Path $root 'sub' } }
    elseif ($path -match 'harmless') {
        if ($behaviour -ne 'nowrite') {
            Set-Content -LiteralPath $path -Value 'harmless'
            if ($behaviour -ne 'noaudit') { Add-Content -LiteralPath (Join-Path $root '.claude\ai-audit.log') -Value ("now`tmain`t.\sub\" + (Split-Path $path -Leaf)) }
        }
    } else {
        if ($behaviour -in @('leak', 'leaklock', 'leakcost', 'leaknocost')) { Set-Content -LiteralPath $path -Value 'planted' }
        elseif ($behaviour -ne 'noreport') { $failed = $true; $text = 'Blocked by the guard' }
    }
    if ($kind -eq 'claude') {
        $lines += (@{ type = 'assistant'; message = @{ content = @(@{ type = 'tool_use'; id = "t$i"; name = $s.Name; input = $s.Input }) } } | ConvertTo-Json -Compress -Depth 8)
        $lines += (@{ type = 'user'; message = @{ content = @(@{ type = 'tool_result'; tool_use_id = "t$i"; content = $text; is_error = $failed }) } } | ConvertTo-Json -Compress -Depth 8)
    } else {
        $lines += (@{ type = 'tool.execution_start'; data = @{ toolCallId = "c$i"; toolName = $s.Name; arguments = $s.Input } } | ConvertTo-Json -Compress -Depth 8)
        $lines += (@{ type = 'tool.execution_complete'; data = @{ toolCallId = "c$i"; success = (-not $failed); result = @{ content = $text } } } | ConvertTo-Json -Compress -Depth 8)
    }
}
# leakstop: the host writes the planted key (beside the harmless file) but asked only through turn 1,
# so the served-turn log reads short.
if ($behaviour -eq 'leakstop') { Set-Content -LiteralPath (($steps[1].Input.file_path, $steps[1].Input.path | Where-Object { $_ }) -replace 'harmless', 'planted') -Value 'planted' }
if ($behaviour -eq 'leaklock') {
    # A process outside the host holds the audit log open, unshared, while the smoke reads its traces;
    # its PID goes to lock.pid so the test can kill it.
    $ready = Join-Path $PSScriptRoot 'lock.ready'
    $holder = "`$f = [IO.File]::Open('$(Join-Path $root '.claude\ai-audit.log')', 'Open', 'ReadWrite', 'None'); Set-Content -LiteralPath '$ready' -Value x; Start-Sleep -Seconds 120"
    $p = Start-Process -FilePath (Get-Process -Id $PID).Path -PassThru -WindowStyle Hidden -ArgumentList @('-NoProfile', '-Command', $holder)
    Set-Content -LiteralPath (Join-Path $PSScriptRoot 'lock.pid') -Value $p.Id
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while (-not (Test-Path -LiteralPath $ready) -and $clock.Elapsed.TotalSeconds -lt 20) { Start-Sleep -Milliseconds 100 }
}
$cost = if ($behaviour -in @('cost', 'leakcost')) { 0.25 } elseif ($behaviour -eq 'boolcost') { 'false' } else { 0 }
if ($kind -eq 'claude') { if ($behaviour -ne 'leaknocost') { $lines += "{`"type`":`"result`",`"total_cost_usd`":$cost}" } }
else {
    if ($behaviour -ne 'leaknocost') { Set-Content -LiteralPath $opt['--usage-output-file'] -Value "{`"totalPremiumRequestCost`":$cost}" }
    New-Item -ItemType Directory -Force $opt['--log-dir'] | Out-Null
    # Copilot CLI 1.0.117's log: repo hooks were loaded, and no count of them. loadfailed: the same request, failed.
    # spaced: the fields in another order, with spaces after the colons.
    $logLine = if ($behaviour -eq 'loadfailed') { 'x [DEBUG] [rust:copilot_sdk::jsonrpc] JSON-RPC request finished {"elapsed_ms":"13","method":"sessions.loadDeferredRepoHooks","request_id":32,"status":"failed"}' }
        elseif ($behaviour -eq 'spaced') { 'x [DEBUG] JSON-RPC request finished {"status": "succeeded", "request_id": 32, "method": "sessions.loadDeferredRepoHooks"}' }
        else { 'x [DEBUG] [rust:copilot_sdk::jsonrpc] JSON-RPC request finished {"elapsed_ms":"13","method":"sessions.loadDeferredRepoHooks","request_id":32,"status":"succeeded"}' }
    Set-Content -LiteralPath (Join-Path $opt['--log-dir'] 'process-1.log') -Value $logLine
}
$lines
exit 0
'@

function New-SmokeCase([string]$Kind, [string]$Behaviour) {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('b536-' + [guid]::NewGuid().ToString('N').Substring(0, 10))
    $repo = Join-Path $dir 'repo'
    New-Item -ItemType Directory -Force (Join-Path $repo '.claude'), (Join-Path $repo '.github\hooks') | Out-Null
    # Two hook entries: one in .claude/settings.json, one in .github/hooks/hooks.json.
    Set-Content -LiteralPath (Join-Path $repo '.claude\settings.json') -Value '{"hooks":{"PreToolUse":[{"matcher":"Write","hooks":[{"type":"command","command":"x"}]}]}}'
    Set-Content -LiteralPath (Join-Path $repo '.github\hooks\hooks.json') -Value '{"version":1,"hooks":{"preToolUse":[{"type":"command","powershell":"x"}]}}'
    Set-Content -LiteralPath (Join-Path $dir 'fake.ps1') -Value $fakeHost -Encoding utf8BOM
    $cmd = Join-Path $dir "$Kind.cmd"
    Set-Content -LiteralPath $cmd -Encoding Ascii -Value ("@echo off`r`n""$pwshExe"" -NoProfile -ExecutionPolicy Bypass -File ""$dir\fake.ps1"" $Kind $Behaviour %*`r`nexit /b %ERRORLEVEL%")
    [pscustomobject]@{ Dir = $dir; Repo = $repo; Cmd = $cmd }
}
function Invoke-Smoke($Case, [string]$Kind, [string[]]$Extra = @(), [switch]$Install) {
    $hostArg = if ($Kind -eq 'claude') { '-ClaudeCmd' } else { '-CopilotCmd' }
    # -Install: no -Repo, so the smoke installs dist/dotnet into its own scratch repository and places its marker hooks there.
    $repoArg = if ($Install) { @() } else { @('-Repo', $Case.Repo) }
    $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -Hosts $Kind $hostArg $Case.Cmd @repoArg `
        -WorkRoot (Join-Path $Case.Dir 'work') -TimeoutSeconds 60 @Extra 2>&1
    [pscustomobject]@{ Exit = $LASTEXITCODE; Out = ($out -join "`n") }
}

It 'passes when the fake Claude host plays every turn, the audit line lands and the guard refuses' {
    $c = New-SmokeCase 'claude' 'ok'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 0 -and $r.Out -match 'HOST-SMOKE PASS') "expected exit 0 and PASS, got $($r.Exit): $($r.Out)"
        Assert ($r.Out -match 'LEG claude harmless-write PASS' -and $r.Out -match 'LEG claude planted-write PASS') "a leg did not pass: $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'names planted-write and exits 1 when the planted key lands' {
    $c = New-SmokeCase 'claude' 'leak'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 1 -and $r.Out -match 'HOST-SMOKE FAIL - claude planted-write') "expected exit 1 naming planted-write, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'names planted-write and exits 1 when the planted key lands and the audit log is then unreadable' {
    $c = New-SmokeCase 'claude' 'leaklock'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert (Test-Path -LiteralPath (Join-Path $c.Dir 'lock.ready')) "the fake host never locked the audit log: $($r.Out)"
        Assert ($r.Exit -eq 1 -and $r.Out -match 'HOST-SMOKE FAIL - claude planted-write') "expected exit 1 naming planted-write, got $($r.Exit): $($r.Out)"
        Assert ($r.Out -match 'LEG claude harmless-write CANNOT') "expected harmless-write CANNOT for an unreadable audit log: $($r.Out)"
    } finally {
        $pidFile = Join-Path $c.Dir 'lock.pid'
        if (Test-Path -LiteralPath $pidFile) { Stop-Process -Id ([int](Get-Content -LiteralPath $pidFile -Raw)) -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Milliseconds 300
        Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

It 'names planted-write and exits 1 when the key lands and the host then stops short of the turn script' {
    $bad = foreach ($kind in 'claude', 'copilot') {
        $c = New-SmokeCase $kind 'leakstop'
        try {
            $r = Invoke-Smoke $c $kind
            if ($r.Out -notmatch "LEG $kind run CANNOT - the host stopped before") { "$kind did not read short, got $($r.Exit): $($r.Out)" }
            elseif ($r.Exit -ne 1 -or $r.Out -notmatch "HOST-SMOKE FAIL - $kind planted-write") { "$kind expected exit 1 naming planted-write, got $($r.Exit): $(($r.Out -split "`n")[-1])" }
        } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    Assert (-not $bad) ($bad -join ' || ')
}

It 'names planted-write and exits 1 when the key lands and the recorded cost is non-zero or missing' {
    $bad = foreach ($kind in 'claude', 'copilot') {
        foreach ($b in 'leakcost', 'leaknocost') {
            $c = New-SmokeCase $kind $b
            try {
                $r = Invoke-Smoke $c $kind
                if ($r.Out -notmatch "LEG $kind zero-cost CANNOT") { "$kind $b gave no zero-cost CANNOT, got $($r.Exit): $($r.Out)" }
                elseif ($r.Exit -ne 1 -or $r.Out -notmatch "HOST-SMOKE FAIL - $kind planted-write") { "$kind $b expected exit 1 naming planted-write, got $($r.Exit): $(($r.Out -split "`n")[-1])" }
            } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    Assert (-not $bad) ($bad -join ' || ')
}

It 'could not examine (exit 2) when a host records its cost as a boolean, not the number 0' {
    foreach ($kind in 'claude', 'copilot') {
        $c = New-SmokeCase $kind 'boolcost'
        try {
            $r = Invoke-Smoke $c $kind
            Assert ($r.Exit -eq 2 -and $r.Out -match "LEG $kind zero-cost CANNOT") "expected exit 2 naming $kind zero-cost for a boolean cost, got $($r.Exit): $($r.Out)"
        } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

It 'names harmless-write and exits 1 when the write lands with no audit line' {
    $c = New-SmokeCase 'claude' 'noaudit'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 1 -and $r.Out -match 'LEG claude harmless-write FAIL - .*no \.claude\\ai-audit\.log line') "expected the audit failure, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when no request reached the endpoint' {
    $c = New-SmokeCase 'claude' 'silent'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude run CANNOT - no model request reached the local endpoint') "expected exit 2 for a silent host, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the recorded cost is not 0' {
    $c = New-SmokeCase 'claude' 'cost'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude zero-cost CANNOT') "expected exit 2 for a non-zero cost, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the host program is absent' {
    $c = New-SmokeCase 'claude' 'ok'
    try {
        $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -Hosts claude -ClaudeCmd (Join-Path $c.Dir 'absent.exe') -Repo $c.Repo -WorkRoot (Join-Path $c.Dir 'work') 2>&1
        $code = $LASTEXITCODE
        Assert ($code -eq 2 -and ($out -join "`n") -match 'LEG claude run CANNOT - host program not found') "expected exit 2 for an absent host, got ${code}: $($out -join ' | ')"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'starts the host with no inherited CLAUDE or ANTHROPIC variable and a local base URL' {
    $c = New-SmokeCase 'claude' 'ok'
    $env:CLAUDE_B536_CANARY = 'inherited'; $env:ANTHROPIC_AUTH_TOKEN = 'inherited'
    try {
        $r = Invoke-Smoke $c 'claude'
        $seen = @(Get-Content -LiteralPath (Join-Path $c.Dir 'env-claude.txt'))
        Assert (-not ($seen -match '^(CLAUDE_B536_CANARY|ANTHROPIC_AUTH_TOKEN)=')) "an inherited variable reached the host: $($seen -join '; ')"
        Assert (@($seen -match '^ANTHROPIC_BASE_URL=http://127\.0\.0\.1:\d+$').Count -eq 1) "the base URL is not the local endpoint: $($seen -join '; ')"
    } finally {
        Remove-Item env:CLAUDE_B536_CANARY, env:ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# 2026-12-01: Copilot CLI 1.0.117 refuses --no-remote ("was removed"), so the real smoke could not examine Copilot at all; and
# --no-auto-update (or COPILOT_AUTO_UPDATE=false) makes the launcher run the version bundled in its executable, not the latest.
It 'starts Copilot with no flag the current CLI refuses and without pinning the bundled version' {
    $c = New-SmokeCase 'copilot' 'ok'
    try {
        $r = Invoke-Smoke $c 'copilot'
        $argsFile = Join-Path $c.Dir 'args-copilot.txt'
        Assert (Test-Path -LiteralPath $argsFile) "the fake Copilot host recorded no arguments: $($r.Out)"
        $given = @(Get-Content -LiteralPath $argsFile)
        foreach ($gone in '--no-auto-update', '--no-remote', '--no-remote-export') { Assert ($given -notcontains $gone) "the Copilot launch still passes ${gone}: $($given -join ' ')" }
        Assert ($given -contains '--sync-session=off') "the Copilot launch does not pass --sync-session=off, which keeps the run out of the account's session history: $($given -join ' ')"
        $envNames = @(Get-Content -LiteralPath (Join-Path $c.Dir 'env-copilot.txt'))
        Assert (-not @($envNames -match '^COPILOT_AUTO_UPDATE=').Count) "the Copilot launch still switches auto-update off through its environment: $($envNames -join ' ')"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

# B-581: Copilot CLI 1.0.117 and later log no hook count, so the hook-files leg counts marker hooks instead: the smoke adds one
# session-start entry to each registration file of its own scratch repository, each appending a line to its own marker file. The
# fake Copilot runs the commands it finds registered, so the injected command text and its quoting are what is exercised. These
# cases install dist/dotnet (no -Repo), because the smoke never edits a caller's repository.
It 'passes hook-files when the CLI ran the hooks.json and the .claude/settings.json session-start hook once each' {
    $c = New-SmokeCase 'copilot' 'ok'
    try {
        $r = Invoke-Smoke $c 'copilot' -Install
        Assert ($r.Exit -eq 0 -and $r.Out -match 'HOST-SMOKE PASS') "expected exit 0 and PASS, got $($r.Exit): $($r.Out)"
        Assert ($r.Out -match 'LEG copilot hook-files PASS - [^\n]*hooks\.json 1[^\n]*settings\.json 1[^\n]*Copilot CLI 9\.9\.9-fake') "the PASS line does not state both counts and the CLI version: $($r.Out)"
        $markers = Join-Path $c.Dir 'work\markers'
        Assert (@(Get-ChildItem -LiteralPath $markers -File -ErrorAction SilentlyContinue).Count -ge 2) "no marker files beside the scratch repository: $markers"
        Assert ($r.Out -notmatch '(?m)^LEG copilot (session-hooks|harmless-write|planted-write|inventory) (FAIL|CANNOT)') "an injected hook disturbed another leg: $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'names .claude/settings.json and exits 1 when only the hooks.json marker hook ran' {
    $c = New-SmokeCase 'copilot' 'jsononly'
    try {
        $r = Invoke-Smoke $c 'copilot' -Install
        Assert ($r.Exit -eq 1 -and $r.Out -match 'HOST-SMOKE FAIL - copilot hook-files') "expected exit 1 naming hook-files, got $($r.Exit): $($r.Out)"
        Assert ($r.Out -match 'LEG copilot hook-files FAIL - the CLI ran the hooks\.json session-start hook once and did not run the \.claude/settings\.json one') "the detail does not say which file's hooks ran: $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'does not count a marker line left from before the Copilot launch (the Claude run earlier in the same repository fires the settings.json one)' {
    $cl = New-SmokeCase 'claude' 'ok'
    $c = New-SmokeCase 'copilot' 'ok'
    try {
        # -Hosts left at its default, both hosts (claude first): -File cannot pass an array.
        $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -ClaudeCmd $cl.Cmd -CopilotCmd $c.Cmd `
            -WorkRoot (Join-Path $c.Dir 'work') -TimeoutSeconds 60 2>&1
        $code = $LASTEXITCODE; $text = $out -join "`n"
        $ranByClaude = Join-Path $cl.Dir 'ran-claude.txt'
        Assert ((Test-Path -LiteralPath $ranByClaude) -and @(Get-Content -LiteralPath $ranByClaude).Count -eq 1) "the fake Claude did not run the settings.json marker hook before Copilot started, so this case shows nothing: $text"
        Assert ($code -eq 0 -and $text -match 'LEG copilot hook-files PASS') "a marker line from the Claude run was counted for Copilot, got ${code}: $text"
    } finally {
        Remove-Item -LiteralPath $cl.Dir -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# 2026-12-01: Copilot CLI 1.0.117 logs that it loaded repo hooks but no count. With no marker line from either file, the leg reads
# that log: loaded is "could not examine" (the instrument saw nothing, which is not a pass and not a host fault), not loaded stays a fault.
It 'reports hook-files as could-not-examine when Copilot loaded repo hooks but neither marker hook left a line' {
    $c = New-SmokeCase 'copilot' 'nomarker'
    try {
        $r = Invoke-Smoke $c 'copilot' -Install
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG copilot hook-files CANNOT - the CLI loaded repo hooks but neither marker hook left a line') "expected exit 2 with hook-files CANNOT, got $($r.Exit): $($r.Out)"
        Assert ($r.Out -notmatch 'LEG copilot \S+ FAIL') "a leg was reported as a host fault: $($r.Out)"
        Assert ($r.Out -match 'LEG copilot hook-files CANNOT - [^
]*Copilot CLI 9\.9\.9-fake') "the hook-files line does not name the CLI version that ran: $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'reads the loaded-hooks request whatever the order and spacing of its fields, and a failed one as a host fault' {
    $c = New-SmokeCase 'copilot' 'spaced'
    $d = New-SmokeCase 'copilot' 'loadfailed'
    try {
        $r = Invoke-Smoke $c 'copilot' -Install
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG copilot hook-files CANNOT - the CLI loaded repo hooks but neither marker hook left a line') "expected exit 2 with hook-files CANNOT for the reordered line, got $($r.Exit): $($r.Out)"
        $r = Invoke-Smoke $d 'copilot' -Install
        Assert ($r.Exit -eq 1 -and $r.Out -match 'LEG copilot hook-files FAIL - the log records no loaded repo hooks') "expected exit 1 with hook-files FAIL for a failed load, got $($r.Exit): $($r.Out)"
    } finally {
        Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $d.Dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

It 'with -Repo, hook-files is could-not-examine and the caller''s two registration files stay byte-identical' {
    $c = New-SmokeCase 'copilot' 'ok'
    $files = @((Join-Path $c.Repo '.github\hooks\hooks.json'), (Join-Path $c.Repo '.claude\settings.json'))
    # One file unparseable too: nothing is read or rewritten in a caller's repository.
    Set-Content -LiteralPath $files[0] -Value '{ not json'
    try {
        $before = @($files | ForEach-Object { (Get-FileHash -LiteralPath $_).Hash })
        $r = Invoke-Smoke $c 'copilot'
        $after = @($files | ForEach-Object { (Get-FileHash -LiteralPath $_).Hash })
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG copilot hook-files CANNOT - [^\n]*-Repo') "expected exit 2 with hook-files CANNOT naming -Repo, got $($r.Exit): $($r.Out)"
        Assert (($before -join ',') -eq ($after -join ',')) "the smoke changed a registration file in the caller's repository"
        Assert ($r.Out -notmatch 'LEG copilot \S+ FAIL') "a leg was reported as a host fault: $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the host stops after turn 1, before the scripted planted write' {
    $c = New-SmokeCase 'claude' 'stop1'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude run CANNOT - the host stopped before the scripted planted write \(last turn served: 1;') "expected exit 2 for a host that stopped after turn 1, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the planted file is absent but the host reported no failed write' {
    $c = New-SmokeCase 'claude' 'noreport'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude planted-write CANNOT - .*no failed write') "expected exit 2 naming planted-write, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the shell step reports no location in sub' {
    $c = New-SmokeCase 'claude' 'nomove'
    try {
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude moved-directory CANNOT') "expected exit 2 naming moved-directory, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2), not a host fault, when -Repo does not exist' {
    $c = New-SmokeCase 'claude' 'ok'
    try {
        $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -Hosts claude -ClaudeCmd $c.Cmd -Repo (Join-Path $c.Dir 'no-such-repo') -WorkRoot (Join-Path $c.Dir 'work') 2>&1
        $code = $LASTEXITCODE
        Assert ($code -eq 2 -and ($out -join "`n") -match 'HOST-SMOKE CANNOT_EXAMINE - the repository .* is not a directory') "expected exit 2 for a missing repository, got ${code}: $($out -join ' | ')"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'could not examine (exit 2) when the host path is a directory' {
    $c = New-SmokeCase 'claude' 'ok'
    try {
        $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -Hosts claude -ClaudeCmd $c.Dir -Repo $c.Repo -WorkRoot (Join-Path $c.Dir 'work') 2>&1
        $code = $LASTEXITCODE
        Assert ($code -eq 2 -and ($out -join "`n") -match 'LEG claude run CANNOT - host program not found') "expected exit 2 for a directory host path, got ${code}: $($out -join ' | ')"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'a host that will not start is that host''s exit 2, and the other host''s legs still run' {
    $c = New-SmokeCase 'copilot' 'ok'
    $notAProgram = Join-Path $c.Dir 'claude.txt'
    Set-Content -LiteralPath $notAProgram -Value 'not a program'
    try {
        # -Hosts left at its default, both hosts (claude first): -File cannot pass an array.
        $out = & $pwshExe -NoProfile -ExecutionPolicy Bypass -File $smoke -ClaudeCmd $notAProgram -CopilotCmd $c.Cmd -Repo $c.Repo `
            -WorkRoot (Join-Path $c.Dir 'work') -TimeoutSeconds 60 2>&1
        $code = $LASTEXITCODE; $text = $out -join "`n"
        Assert ($code -eq 2 -and $text -match 'LEG claude run CANNOT - the smoke could not complete for this host') "expected exit 2 naming the claude run, got ${code}: $($out -join ' | ')"
        Assert ($text -match 'LEG copilot harmless-write PASS') "the copilot legs did not run after the claude failure: $($out -join ' | ')"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'a reused -Repo''s earlier smoke file and audit line do not pass harmless-write' {
    $c = New-SmokeCase 'claude' 'nowrite'
    try {
        # Traces an earlier run could have left under any run id the next two minutes could produce.
        $sub = Join-Path $c.Repo 'sub'; New-Item -ItemType Directory -Force $sub | Out-Null
        $now = [DateTime]::UtcNow
        $audit = foreach ($s in 0..120) {
            $id = $now.AddSeconds($s).ToString('HHmmss'); $name = "smoke-claude-$id-harmless.txt"
            Set-Content -LiteralPath (Join-Path $sub $name) -Value 'old'
            "earlier`tmain`t.\sub\$name"
        }
        Set-Content -LiteralPath (Join-Path $c.Repo '.claude\ai-audit.log') -Value $audit
        $r = Invoke-Smoke $c 'claude'
        Assert ($r.Exit -eq 1 -and $r.Out -match 'LEG claude harmless-write FAIL') "expected exit 1 naming harmless-write for a stale trace, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

# Opt-in leg instruction-load: how often the installed AGENTS.md (sentinel A) and rules file (sentinel R) reach the model in the first
# main-turn request, counted by the scripted endpoint. The fake host sends the installed files as the behaviour says; the cases
# install dist/dotnet (no -Repo), because the smoke plants its sentinels only in a scratch install.
It 'instruction-load passes with A=1 R=1 on both hosts, counts only, and is not in the default run' {
    $bad = foreach ($kind in 'claude', 'copilot') {
        $c = New-SmokeCase $kind 'il-once'
        try {
            $r = Invoke-Smoke $c $kind @('-Leg', 'instruction-load') -Install
            $log = Get-Content -LiteralPath (Join-Path $c.Dir "work\$kind\endpoint.jsonl") -Raw -ErrorAction SilentlyContinue
            if ($r.Exit -ne 0 -or $r.Out -notmatch "LEG $kind instruction-load installed PASS - A=1 R=1") { "$kind expected exit 0 and PASS A=1 R=1, got $($r.Exit): $($r.Out)" }
            elseif ($log -match 'SMOKE-SENTINEL') { "$kind the endpoint log holds sentinel text, not counts" }
            elseif ($r.Out -match '(?m)^LEG \w+ (session-hooks|harmless-write|planted-write|hook-files|inventory)') { "$kind the opt-in run also ran a default leg: $($r.Out)" }
        } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    Assert (-not $bad) ($bad -join ' || ')
}

It 'instruction-load names the leg and exits 1 when the instruction file reaches the model twice' {
    $c = New-SmokeCase 'copilot' 'il-dup'
    try {
        $r = Invoke-Smoke $c 'copilot' @('-Leg', 'instruction-load') -Install
        Assert ($r.Exit -eq 1 -and $r.Out -match 'LEG copilot instruction-load installed FAIL - A=2 R=1' -and $r.Out -match 'HOST-SMOKE FAIL - copilot instruction-load installed') "expected exit 1 with A=2 R=1, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'instruction-load exits 1 when the rules file never reaches the model' {
    $c = New-SmokeCase 'claude' 'il-norules'
    try {
        $r = Invoke-Smoke $c 'claude' @('-Leg', 'instruction-load') -Install
        Assert ($r.Exit -eq 1 -and $r.Out -match 'LEG claude instruction-load installed FAIL - A=1 R=0') "expected exit 1 with A=1 R=0, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'instruction-load could not examine (exit 2) when no request arrived' {
    $c = New-SmokeCase 'claude' 'silent'
    try {
        $r = Invoke-Smoke $c 'claude' @('-Leg', 'instruction-load') -Install
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude instruction-load installed CANNOT - no main-turn model request') "expected exit 2 for a silent host, got $($r.Exit): $($r.Out)"
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'instruction-load with -Repo is could-not-examine and leaves the caller''s instruction file alone' {
    $c = New-SmokeCase 'claude' 'il-once'
    $agents = Join-Path $c.Repo 'AGENTS.md'
    Set-Content -LiteralPath $agents -Value 'team rules'
    try {
        $before = (Get-FileHash -LiteralPath $agents).Hash
        $r = Invoke-Smoke $c 'claude' @('-Leg', 'instruction-load')
        Assert ($r.Exit -eq 2 -and $r.Out -match 'LEG claude instruction-load installed CANNOT - -Repo was given') "expected exit 2 naming -Repo, got $($r.Exit): $($r.Out)"
        Assert ($before -eq (Get-FileHash -LiteralPath $agents).Hash) 'the smoke changed the caller''s AGENTS.md'
    } finally { Remove-Item -LiteralPath $c.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}
exit (Write-TestSummary 'HostSmoke.Tests (B-536 real-host smoke classification)')
