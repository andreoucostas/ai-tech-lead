# Tests for the repo meta-dev hooks and the maintainer Claude Code wiring. Only bom-fix remains as a
# hook (the review-on-stop / mark-changed / reset-marker apparatus was retired as a mis-cadenced
# blocking Stop hook). Since B-241 this file also guards .claude/settings.json (every hook -File
# target resolves, plansDirectory exists, auto-memory is off) and the maintainer skills under
# .claude/skills/meta-*/ (frontmatter name == directory, non-empty description) -- the maintainer
# analogue of validate-dist check 8. These do NOT ship.
# Side effects (file rewrites) are isolated to a throwaway temp dir; the real repo is never touched.
. (Join-Path $PSScriptRoot '_HookHarness.ps1')
$meta     = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path   # the repo .claude\hooks dir
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$bomfix   = Join-Path $meta 'bom-fix.ps1'
$agydeny  = Join-Path $meta 'agy-deny.ps1'

# Pure: settings JSON text in, violations out. "could not examine" (unparseable, empty) and "is
# wrong" (dead target, missing directory, memory on) are distinct messages (Maintenance model #7),
# and a hookless or empty document is a violation, never a vacuous pass.
function Get-SettingsWiringViolations {
    param(
        [AllowEmptyString()][string]$Json,
        [Parameter(Mandatory)][scriptblock]$PathExists
    )
    $bad = @()
    if ([string]::IsNullOrWhiteSpace($Json)) { $bad += 'could not examine settings.json: file is empty'; return $bad }
    try { $settings = $Json | ConvertFrom-Json } catch { $bad += "could not examine settings.json: not valid JSON ($($_.Exception.Message))"; return $bad }
    $commands = 0
    if ($settings.hooks) {
        foreach ($eventProp in $settings.hooks.PSObject.Properties) {
            foreach ($registration in @($eventProp.Value)) {
                foreach ($hook in @($registration.hooks)) {
                    if ($hook.type -ne 'command') { continue }
                    $commands++
                    if ($hook.command -notmatch '-File\s+(\S+)') { $bad += "$($eventProp.Name) hook has no -File target: $($hook.command)"; continue }
                    $target = $Matches[1]
                    if (-not (& $PathExists $target)) { $bad += "$($eventProp.Name) hook names a missing script: $target -- a registration that does not resolve is a hook that silently never runs" }
                }
            }
        }
    }
    if ($commands -eq 0) { $bad += 'settings.json registers zero command hooks -- the bom-fix registration is gone or the shape changed' }
    if ($settings.plansDirectory) {
        if (-not (& $PathExists $settings.plansDirectory)) { $bad += "plansDirectory does not exist in the repo: $($settings.plansDirectory)" }
    } else { $bad += 'settings.json has no plansDirectory -- plan-mode drafts would land outside the repo' }
    # A JSON string "false" or a 0 would compare equal to $false under PowerShell coercion; only the
    # boolean is the setting the host honours.
    if (-not ($settings.autoMemoryEnabled -is [bool]) -or $settings.autoMemoryEnabled) { $bad += 'autoMemoryEnabled is not the boolean false -- private memory contradicts the root instruction file standing on its own' }
    # Deny rules: the host matches file edits with Edit(...) rules only and reports a Write(...) deny
    # rule as unmatched at session start (observed 2026-09-16) -- that shape is inert and refused here.
    $deny = @()
    if ($settings.permissions -and $settings.permissions.deny) { $deny = @($settings.permissions.deny) }
    if ($deny.Count -eq 0) {
        $bad += 'permissions.deny is missing or empty -- the dist/ and git push speed bumps are gone'
    } else {
        foreach ($rule in $deny) {
            if ($rule -match '^Write\(') { $bad += "inert deny rule $rule -- the host matches file edits with Edit(...) rules only; a Write(...) rule never fires" }
        }
        if (-not ($deny -match '^Edit\(/dist/\*\*\)$')) { $bad += 'permissions.deny lacks Edit(/dist/**) -- the invariant #1 speed bump is missing' }
        foreach ($tool in 'Bash', 'PowerShell') {
            if (-not ($deny -match ('^' + $tool + '\(git push \*\)$'))) { $bad += "permissions.deny lacks $tool(git push *) -- the push-wrapper speed bump is missing for that tool" }
        }
    }
    return $bad
}

# Pure: skill records (@{ Dir; Text }) in, violations out. Maintainer skills carry the meta- prefix
# because shipped skills under src/core are discovered in the same session when a file there is read.
function Get-SkillFileViolations {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Skills)
    $bad = @()
    if (@($Skills).Count -eq 0) { $bad += 'zero maintainer skills found under .claude/skills -- refusing to pass on an empty scan'; return $bad }
    foreach ($s in $Skills) {
        if ($null -eq $s.Text) { $bad += "$($s.Dir): could not examine SKILL.md: file is missing"; continue }
        if ($s.Text -notmatch '(?s)\A---\r?\n(.*?)\r?\n---') { $bad += "$($s.Dir): SKILL.md has no YAML frontmatter"; continue }
        $front = $Matches[1]
        if ($front -notmatch '(?m)^name:\s*(\S+)\s*$') { $bad += "$($s.Dir): frontmatter has no name"; continue }
        if ($Matches[1] -cne $s.Dir) { $bad += "$($s.Dir): frontmatter name '$($Matches[1])' differs from its directory" }
        if ($front -notmatch '(?m)^description:\s*\S') { $bad += "$($s.Dir): frontmatter has no description" }
        if ($s.Dir -notlike 'meta-*') { $bad += "$($s.Dir): maintainer skills carry the meta- prefix so they are not confused with shipped skills discovered in the same session" }
    }
    return $bad
}

# Pure: Antigravity .agents/hooks.json + .agents/skills.json text in, violations out. Separates
# "could not examine" (missing/empty/invalid JSON) from wrong wiring. Command hook -File targets
# are resolved from .agents/ because Antigravity executes hooks.json commands with CWD = .agents/.
function Get-AntigravityWiringViolations {
    param(
        [AllowEmptyString()][string]$HooksJson,
        [AllowEmptyString()][string]$SkillsJson,
        [Parameter(Mandatory)][scriptblock]$HooksDirPathExists,
        [Parameter(Mandatory)][scriptblock]$RepoPathExists
    )
    $bad = @()
    if ([string]::IsNullOrWhiteSpace($HooksJson)) {
        $bad += 'could not examine .agents/hooks.json: file is missing or empty'
    } else {
        try {
            $hooks = $HooksJson | ConvertFrom-Json -ErrorAction Stop
        } catch {
            $bad += "could not examine .agents/hooks.json: not valid JSON ($($_.Exception.Message))"
            $hooks = $null
        }
        if ($null -ne $hooks) {
            $postBom = @{}
            $preDeny = @{}
            $commands = 0
            foreach ($specProp in $hooks.PSObject.Properties) {
                $spec = $specProp.Value
                if ($null -eq $spec) { continue }
                foreach ($eventName in @('PostToolUse', 'PreToolUse')) {
                    if ($null -eq $spec.PSObject.Properties[$eventName]) { continue }
                    foreach ($group in @($spec.$eventName)) {
                        $matcher = [string]$group.matcher
                        foreach ($hook in @($group.hooks)) {
                            $hType = if ($hook.PSObject.Properties['type']) { [string]$hook.type } else { 'command' }
                            if ($hType -ne 'command') { continue }
                            $commands++
                            $cmd = [string]$hook.command
                            if ($cmd -notmatch '-File\s+(\S+)') {
                                $bad += "$($specProp.Name).$eventName hook has no -File target: $cmd"
                                continue
                            }
                            $target = $Matches[1]
                            if (-not (& $HooksDirPathExists $target)) {
                                $bad += "$($specProp.Name).$eventName hook names a missing script relative to .agents/: $target"
                            }
                            if ($eventName -eq 'PostToolUse' -and $target -match '(?i)(?:^|[\\/])bom-fix\.ps1$') {
                                foreach ($tool in @('write_file', 'edit_file')) {
                                    if ($matcher -and $tool -match $matcher) { $postBom[$tool] = $true }
                                }
                            }
                            if ($eventName -eq 'PreToolUse' -and $target -match '(?i)(?:^|[\\/])agy-deny\.ps1$') {
                                foreach ($tool in @('write_file', 'edit_file', 'run_command')) {
                                    if ($matcher -and $tool -match $matcher) { $preDeny[$tool] = $true }
                                }
                            }
                        }
                    }
                }
            }
            if ($commands -eq 0) {
                $bad += '.agents/hooks.json registers zero command hooks'
            }
            foreach ($tool in @('write_file', 'edit_file')) {
                if (-not $postBom[$tool]) {
                    $bad += ".agents/hooks.json lacks PostToolUse bom-fix.ps1 matcher covering $tool"
                }
            }
            foreach ($tool in @('write_file', 'edit_file', 'run_command')) {
                if (-not $preDeny[$tool]) {
                    $bad += ".agents/hooks.json lacks PreToolUse agy-deny.ps1 matcher covering $tool"
                }
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($SkillsJson)) {
        $bad += 'could not examine .agents/skills.json: file is missing or empty'
    } else {
        try {
            $skills = $SkillsJson | ConvertFrom-Json -ErrorAction Stop
        } catch {
            $bad += "could not examine .agents/skills.json: not valid JSON ($($_.Exception.Message))"
            $skills = $null
        }
        if ($null -ne $skills) {
            $entries = @()
            if ($null -ne $skills.PSObject.Properties['entries'] -and $null -ne $skills.entries) {
                $entries = @($skills.entries)
            }
            if ($entries.Count -eq 0) {
                $bad += '.agents/skills.json has no entries'
            } else {
                $hasClaudeSkills = $false
                foreach ($entry in $entries) {
                    $p = [string]$entry.path
                    if ([string]::IsNullOrWhiteSpace($p)) {
                        $bad += '.agents/skills.json entry has an empty path'
                        continue
                    }
                    if (-not (& $RepoPathExists $p)) {
                        $bad += ".agents/skills.json entry path does not exist: $p"
                    }
                    if ($p.Replace('\', '/').TrimEnd('/') -ceq '.claude/skills') {
                        $hasClaudeSkills = $true
                    }
                }
                if (-not $hasClaudeSkills) {
                    $bad += '.agents/skills.json does not include .claude/skills'
                }
            }
        }
    }
    return $bad
}

function Test-Bom { param($p) $b=[IO.File]::ReadAllBytes($p); ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) }
function Write-NoBom { param($p,$txt) [IO.File]::WriteAllText($p, $txt, (New-Object System.Text.UTF8Encoding($false))) }

function Invoke-CardinalityFixture {
    param([string]$Root, [string]$Body, [string]$ManifestName)
    $fixture = Join-Path $Root 'Probe.Tests.ps1'
    [IO.File]::WriteAllText($fixture, $Body, (New-Object Text.UTF8Encoding($true)))
    $manifest = Join-Path $Root $ManifestName
    if (Test-Path -LiteralPath $manifest) { Remove-Item -LiteralPath $manifest -Force }
    $savedErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File `
            (Join-Path $Root 'Invoke-HookTests.ps1') -FixtureDiscovery -CaseCountPath $manifest 2>&1
        $exit = [int]$LASTEXITCODE
    } finally {
        $ErrorActionPreference = $savedErrorActionPreference
    }
    [pscustomobject]@{ Exit=$exit; Out=(@($out) -join "`n"); Manifest=$manifest }
}

Reset-Tests
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("metahooks-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
    # bom-fix: scoped to the repository root the running hook copy lives in ($PSScriptRoot\..\..), not to
    # any path that merely contains "ai-tech-lead\"; idempotent, content-preserving, .ps1-only. The
    # in-root cases run a fixture copy of the hook so the fixture tree is the root; the tree sits under an
    # ai-tech-lead\ folder so the in-root case also holds on the old name-based rule.
    $fx = Join-Path $tmp 'ai-tech-lead\fx'
    New-Item -ItemType Directory -Path (Join-Path $fx '.claude\hooks') -Force | Out-Null
    $repoish = Join-Path $fx 'scripts'; New-Item -ItemType Directory -Path $repoish -Force | Out-Null
    $fxHook  = Join-Path $fx '.claude\hooks\bom-fix.ps1'
    Copy-Item -LiteralPath $bomfix -Destination $fxHook
    $other   = Join-Path $tmp 'other'; New-Item -ItemType Directory -Path $other -Force | Out-Null

    It 'bom-fix adds a BOM to a bomless .ps1 inside the repository root its hook copy lives in, content intact' {
        $f = Join-Path $repoish 'x.ps1'; Write-NoBom $f "exit 0`n"
        $r = Invoke-Hook $fxHook (@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert (Test-Bom $f) 'BOM was not added'
        Assert (([IO.File]::ReadAllText($f)).Trim() -eq 'exit 0') 'content changed'
    }
    It 'bom-fix leaves a bomless .ps1 under a shop-ai-tech-lead folder outside its repository root untouched' {
        $shop = Join-Path $tmp 'shop-ai-tech-lead'; New-Item -ItemType Directory -Path $shop -Force | Out-Null
        $f = Join-Path $shop 'x.ps1'; Write-NoBom $f "exit 0`n"
        $r = Invoke-Hook $fxHook (@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert (-not (Test-Bom $f)) 'a path that only contains ai-tech-lead\ is not this repository; a BOM added there hides a BOM-less 5.1 mis-parse in a scratch repro'
    }
    It 'bom-fix is idempotent (already-BOM .ps1 unchanged)' {
        $f = Join-Path $repoish 'y.ps1'; [IO.File]::WriteAllText($f, "exit 0`n", (New-Object System.Text.UTF8Encoding($true)))
        $before = [IO.File]::ReadAllBytes($f).Length
        $r = Invoke-Hook $fxHook (@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert ([IO.File]::ReadAllBytes($f).Length -eq $before) 'idempotent run changed the file'
    }
    It 'bom-fix leaves a .ps1 outside its repository root untouched (scope guard)' {
        $f = Join-Path $other 'z.ps1'; Write-NoBom $f "exit 0`n"
        $r = Invoke-Hook $fxHook(@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert (-not (Test-Bom $f)) 'should not have touched a file outside the repo'
    }
    It 'bom-fix does not fire on the LEGACY repo names (ai-tech-lead-dotnet is out of scope now)' {
        $legacy = Join-Path $tmp 'ai-tech-lead-dotnet'; New-Item -ItemType Directory -Path $legacy -Force | Out-Null
        $f = Join-Path $legacy 'l.ps1'; Write-NoBom $f "exit 0`n"
        $r = Invoke-Hook $fxHook(@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert (-not (Test-Bom $f)) 'legacy repos are frozen — the hook must not rewrite them'
    }
    It 'bom-fix ignores non-.ps1 files' {
        $f = Join-Path $repoish 'note.txt'; Write-NoBom $f 'hi'
        $r = Invoke-Hook $fxHook(@{tool_name='Write';tool_input=@{file_path=$f}} | ConvertTo-Json -Compress)
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit}) -- a hook that fails is not a hook that declined"
        Assert (-not (Test-Bom $f)) 'should not have rewritten a .txt'
    }
    It 'bom-fix adds a BOM to a bomless .ps1 on an Antigravity PostToolUse payload and emits empty JSON' {
        $f = Join-Path $repoish 'agy-bom.ps1'; Write-NoBom $f "exit 0`n"
        $payload = @{ hookEventName = 'PostToolUse'; cwd = $fx; toolCall = @{ id = 't1'; name = 'write_file'; args = @{ Path = $f } } } | ConvertTo-Json -Compress -Depth 5
        $r = Invoke-Hook $fxHook $payload
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
        Assert ($r.Out -ceq '{}') "Antigravity PostToolUse must emit '{}', got '$($r.Out)'"
        Assert (Test-Bom $f) 'BOM was not added for Antigravity payload'
        Assert (([IO.File]::ReadAllText($f)).Trim() -eq 'exit 0') 'content changed'
        $claudeRes = Invoke-Hook $fxHook (@{ tool_name = 'Write'; tool_input = @{ file_path = $f } } | ConvertTo-Json -Compress)
        Assert ($null -ne $claudeRes -and $claudeRes.Exit -eq 0 -and $claudeRes.Out -ceq '') "Claude payload stdout must remain empty, got '$($claudeRes.Out)'"
    }
    It 'bom-fix skips a failed Antigravity PostToolUse call and still emits empty JSON' {
        $f = Join-Path $repoish 'agy-failed.ps1'; Write-NoBom $f "exit 0`n"
        $payload = @{ hookEventName = 'PostToolUse'; error = 'exit status 1'; toolCall = @{ id = 't2'; name = 'write_file'; args = @{ Path = $f } } } | ConvertTo-Json -Compress -Depth 5
        $r = Invoke-Hook $fxHook $payload
        Assert ($null -ne $r -and $r.Exit -eq 0) "bom-fix exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
        Assert ($r.Out -ceq '{}') "Antigravity failed PostToolUse must emit '{}', got '$($r.Out)'"
        Assert (-not (Test-Bom $f)) 'failed Antigravity call must not rewrite the file'
    }
    It 'agy-deny blocks write_file and edit_file under dist/ and allows src/, scripts/, and external paths' {
        Assert (Test-Path -LiteralPath $agydeny) 'agy-deny.ps1 is missing'
        $fxDeny = Join-Path $fx '.claude\hooks\agy-deny.ps1'
        Copy-Item -LiteralPath $agydeny -Destination $fxDeny -Force
        $denyCases = @(
            @{ Name = 'write_file backslash dist'; Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'd1'; name = 'write_file'; args = @{ Path = (Join-Path $fx 'dist\dotnet\README.md') } } } },
            @{ Name = 'edit_file slash dist';      Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'd2'; name = 'edit_file';  args = @{ Path = (Join-Path $fx 'dist/angular/AGENTS.md').Replace('\', '/') } } } },
            @{ Name = 'edit_file relative dist';   Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'd3'; name = 'edit_file';  args = @{ Path = 'dist/monorepo/README.md' } } } }
        )
        foreach ($c in $denyCases) {
            $r = Invoke-Hook $fxDeny ($c.Payload | ConvertTo-Json -Compress -Depth 5)
            Assert ($null -ne $r -and $r.Exit -eq 0) "$($c.Name): exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
            $parsed = $r.Out | ConvertFrom-Json
            Assert ($parsed.decision -ceq 'deny') "$($c.Name): expected deny, got '$($r.Out)'"
        }
        $allowCases = @(
            @{ Name = 'edit_file src';        Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'a1'; name = 'edit_file';  args = @{ Path = (Join-Path $fx 'src\core\AGENTS.md') } } } },
            @{ Name = 'write_file scripts';   Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'a2'; name = 'write_file'; args = @{ Path = (Join-Path $fx 'scripts\validate-dist.ps1') } } } },
            @{ Name = 'write_file external';  Payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'a3'; name = 'write_file'; args = @{ Path = (Join-Path $other 'dist\dotnet\README.md') } } } }
        )
        foreach ($c in $allowCases) {
            $r = Invoke-Hook $fxDeny ($c.Payload | ConvertTo-Json -Compress -Depth 5)
            Assert ($null -ne $r -and $r.Exit -eq 0) "$($c.Name): exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
            $parsed = $r.Out | ConvertFrom-Json
            Assert ($parsed.decision -ceq 'allow') "$($c.Name): expected allow, got '$($r.Out)'"
        }
    }
    It 'agy-deny blocks git push in run_command and allows push-and-check.ps1, git stash push, and quoted mentions' {
        Assert (Test-Path -LiteralPath $agydeny) 'agy-deny.ps1 is missing'
        $fxDeny = Join-Path $fx '.claude\hooks\agy-deny.ps1'
        Copy-Item -LiteralPath $agydeny -Destination $fxDeny -Force
        foreach ($cmd in @('git push', 'git push origin master', '& git push', 'git -C . push', 'git status; git push')) {
            $payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'p1'; name = 'run_command'; args = @{ CommandLine = $cmd } } } | ConvertTo-Json -Compress -Depth 5
            $r = Invoke-Hook $fxDeny $payload
            Assert ($null -ne $r -and $r.Exit -eq 0) "deny '$cmd': exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
            $parsed = $r.Out | ConvertFrom-Json
            Assert ($parsed.decision -ceq 'deny') "deny '$cmd': expected deny, got '$($r.Out)'"
        }
        foreach ($cmd in @(
            'pwsh -NoProfile -File .claude/scripts/push-and-check.ps1',
            'git stash push -u -m slug -- file.txt',
            'git commit -m "guarded: block bare git push"',
            'Select-String -Pattern "git push" .claude/settings.json'
        )) {
            $payload = @{ hookEventName = 'PreToolUse'; cwd = $fx; toolCall = @{ id = 'a1'; name = 'run_command'; args = @{ CommandLine = $cmd } } } | ConvertTo-Json -Compress -Depth 5
            $r = Invoke-Hook $fxDeny $payload
            Assert ($null -ne $r -and $r.Exit -eq 0) "allow '$cmd': exited $(if($null -eq $r){'SKIP'}else{$r.Exit})"
            $parsed = $r.Out | ConvertFrom-Json
            Assert ($parsed.decision -ceq 'allow') "allow '$cmd': expected allow, got '$($r.Out)'"
        }
    }
    It 'Antigravity .agents wiring: hooks.json targets resolve from .agents and skills.json points at .claude/skills' {
        $hooksPath = Join-Path $repoRoot '.agents/hooks.json'
        $skillsPath = Join-Path $repoRoot '.agents/skills.json'
        $hooksJson = if (Test-Path -LiteralPath $hooksPath) { Get-Content -Raw -LiteralPath $hooksPath } else { '' }
        $skillsJson = if (Test-Path -LiteralPath $skillsPath) { Get-Content -Raw -LiteralPath $skillsPath } else { '' }
        $agentsDir = Join-Path $repoRoot '.agents'
        $bad = @(Get-AntigravityWiringViolations -HooksJson $hooksJson -SkillsJson $skillsJson `
            -HooksDirPathExists { param($p) Test-Path -LiteralPath (Join-Path $agentsDir $p) } `
            -RepoPathExists { param($p) Test-Path -LiteralPath (Join-Path $repoRoot $p) })
        Assert ($bad.Count -eq 0) ($bad -join '; ')
    }
    It 'Antigravity wiring helper separates unparseable JSON from wrong wiring and refuses dead targets' {
        $goodHooks = '{"bom-fix":{"PostToolUse":[{"matcher":"write_file","hooks":[{"type":"command","command":"pwsh -NoProfile -File ../.claude/hooks/bom-fix.ps1"}]},{"matcher":"edit_file","hooks":[{"type":"command","command":"pwsh -NoProfile -File ../.claude/hooks/bom-fix.ps1"}]}]},"maintainer-speed-bumps":{"PreToolUse":[{"matcher":"write_file","hooks":[{"type":"command","command":"pwsh -NoProfile -File ../.claude/hooks/agy-deny.ps1"}]},{"matcher":"edit_file","hooks":[{"type":"command","command":"pwsh -NoProfile -File ../.claude/hooks/agy-deny.ps1"}]},{"matcher":"run_command","hooks":[{"type":"command","command":"pwsh -NoProfile -File ../.claude/hooks/agy-deny.ps1"}]}]}}'
        $goodSkills = '{"entries":[{"path":".claude/skills"}]}'
        $hooksExists = { param($p) @('../.claude/hooks/bom-fix.ps1', '../.claude/hooks/agy-deny.ps1') -contains $p }
        $repoExists = { param($p) @('.claude/skills') -contains $p }
        Assert (@(Get-AntigravityWiringViolations -HooksJson $goodHooks -SkillsJson $goodSkills -HooksDirPathExists $hooksExists -RepoPathExists $repoExists).Count -eq 0) 'clean fixture was rejected'
        $bad = @(Get-AntigravityWiringViolations -HooksJson '' -SkillsJson '{ bad' -HooksDirPathExists $hooksExists -RepoPathExists $repoExists)
        Assert ($bad.Count -eq 2 -and $bad[0] -match 'could not examine \.agents/hooks\.json' -and $bad[1] -match 'could not examine \.agents/skills\.json') "missing/invalid JSON must be reported as unexaminable: $($bad -join '; ')"
        $bad = @(Get-AntigravityWiringViolations -HooksJson ($goodHooks.Replace('../.claude/hooks/bom-fix.ps1', '.claude/hooks/bom-fix.ps1')) -SkillsJson $goodSkills -HooksDirPathExists $hooksExists -RepoPathExists $repoExists)
        Assert (@($bad | Where-Object { $_ -match 'missing script relative to \.agents/' }).Count -ge 1) "a target missing '../' from .agents/ must be refused: $($bad -join '; ')"
        $bad = @(Get-AntigravityWiringViolations -HooksJson ($goodHooks.Replace('"run_command"', '"noop"')) -SkillsJson $goodSkills -HooksDirPathExists $hooksExists -RepoPathExists $repoExists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'covering run_command') "a missing run_command matcher must be named: $($bad -join '; ')"
        $bad = @(Get-AntigravityWiringViolations -HooksJson $goodHooks -SkillsJson '{"entries":[{"path":".claude/other"}]}' -HooksDirPathExists $hooksExists -RepoPathExists { param($p) $true })
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'does not include \.claude/skills') "a skills.json omitting .claude/skills must be named: $($bad -join '; ')"
    }

    # This manifest is CI's case-count evidence for each suite leg. Refuse every vacuous or ambiguous
    # child shape, and pin its bytes so host encoding cannot forge it.
    $cardinalityRoot = Join-Path $tmp 'aggregate-cardinality'
    New-Item -ItemType Directory -Path $cardinalityRoot -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Invoke-HookTests.ps1') -Destination $cardinalityRoot
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot '_HookHarness.ps1') -Destination $cardinalityRoot

    It 'aggregate rejects a child with no semantic case marker' {
        $r = Invoke-CardinalityFixture $cardinalityRoot "exit 0`n" 'missing.txt'
        Assert ($r.Exit -ne 0) "missing marker stayed green: $($r.Out)"
        Assert ($r.Out -match 'emitted 0 CASE_COUNT markers') "missing marker was not diagnosed: $($r.Out)"
        Assert (-not (Test-Path -LiteralPath $r.Manifest)) 'missing marker produced a manifest'
    }
    It 'aggregate rejects a zero semantic case marker' {
        $r = Invoke-CardinalityFixture $cardinalityRoot "Write-Host 'CASE_COUNT 0'`nexit 0`n" 'zero.txt'
        Assert ($r.Exit -ne 0) "zero marker stayed green: $($r.Out)"
        Assert ($r.Out -match 'non-positive CASE_COUNT') "zero marker was not diagnosed: $($r.Out)"
        Assert (-not (Test-Path -LiteralPath $r.Manifest)) 'zero marker produced a manifest'
    }
    It 'aggregate rejects a suite whose only semantic case was skipped' {
        $body = @'
. (Join-Path $PSScriptRoot '_HookHarness.ps1')
Reset-Tests
Skip 'Windows case' 'fixture deliberately did not execute'
exit (Write-TestSummary 'skip-only fixture')
'@
        $r = Invoke-CardinalityFixture $cardinalityRoot $body 'skip-only.txt'
        Assert ($r.Exit -ne 0) "skip-only suite stayed green: $($r.Out)"
        Assert ($r.Out -match 'CASE_COUNT 0' -and $r.Out -match 'non-positive CASE_COUNT') `
            "skip-only suite was not classified as zero executed cases: $($r.Out)"
        Assert (-not (Test-Path -LiteralPath $r.Manifest)) 'skip-only suite produced a manifest'
    }
    It 'aggregate rejects duplicate semantic case markers' {
        $r = Invoke-CardinalityFixture $cardinalityRoot "Write-Host 'CASE_COUNT 1'`nWrite-Host 'CASE_COUNT 2'`nexit 0`n" 'duplicate.txt'
        Assert ($r.Exit -ne 0) "duplicate markers stayed green: $($r.Out)"
        Assert ($r.Out -match 'emitted 2 CASE_COUNT markers') "duplicate markers were not diagnosed: $($r.Out)"
        Assert (-not (Test-Path -LiteralPath $r.Manifest)) 'duplicate markers produced a manifest'
    }
    It 'aggregate semantic case manifest is deterministic UTF-8 without BOM' {
        $body = "Write-Host 'CASE_COUNT 3'`nexit 0`n"
        $first = Invoke-CardinalityFixture $cardinalityRoot $body 'first.txt'
        $second = Invoke-CardinalityFixture $cardinalityRoot $body 'second.txt'
        Assert ($first.Exit -eq 0 -and $second.Exit -eq 0) "valid marker failed: $($first.Out)`n$($second.Out)"
        $a = [IO.File]::ReadAllBytes($first.Manifest)
        $b = [IO.File]::ReadAllBytes($second.Manifest)
        Assert ($a.Length -gt 0 -and $b.Length -gt 0) 'valid marker produced an empty manifest'
        Assert (-not ($a.Length -ge 3 -and $a[0] -eq 0xEF -and $a[1] -eq 0xBB -and $a[2] -eq 0xBF)) 'manifest unexpectedly has a UTF-8 BOM'
        Assert ([Convert]::ToBase64String($a) -ceq [Convert]::ToBase64String($b)) 'identical runs produced different manifest bytes'
        Assert ([Text.Encoding]::UTF8.GetString($a) -ceq "Probe.Tests.ps1`t3`nTOTAL`t3`n") 'manifest format/content differs from its canonical form'
    }

    # CI runs the suite as -ShardCount bins, one job each (B-510): a file in no bin runs nowhere.
    $shardRoot = Join-Path $tmp 'shards'
    New-Item -ItemType Directory -Path $shardRoot -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Invoke-HookTests.ps1') -Destination $shardRoot
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot '_HookHarness.ps1') -Destination $shardRoot
    $shardNames = @('Alpha.Tests.ps1', 'Beta.Tests.ps1', 'Gamma.Tests.ps1', 'UpdateDelivery.Tests.ps1', 'ValidateDist.Tests.ps1')
    foreach ($name in $shardNames) { [IO.File]::WriteAllText((Join-Path $shardRoot $name), "exit 0`n", (New-Object Text.UTF8Encoding($true))) }
    function Invoke-ShardFixture {
        param([string[]]$ShardArgs)
        $savedErrorActionPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $out = & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $shardRoot 'Invoke-HookTests.ps1') -FixtureDiscovery @ShardArgs 2>&1
            [pscustomobject]@{ Exit = [int]$LASTEXITCODE; Out = (@($out) -join "`n") }
        } finally { $ErrorActionPreference = $savedErrorActionPreference }
    }

    It 'the runner puts every discovered file in exactly one of its shards' {
        $ran = @()
        foreach ($i in 1..3) {
            $r = Invoke-ShardFixture @('-ShardCount', '3', '-ShardIndex', "$i")
            Assert ($r.Exit -eq 0) "shard $i of 3 exited $($r.Exit): $($r.Out)"
            $names = @([regex]::Matches($r.Out, '(?m)^RESULT (\S+) 0\r?$') | ForEach-Object { $_.Groups[1].Value })
            Assert ($names.Count -gt 0) "shard $i of 3 ran no file: $($r.Out)"
            $ran += $names
        }
        Assert ((@($ran | Sort-Object) -join ',') -ceq ($shardNames -join ',')) "the shards ran [$(@($ran | Sort-Object) -join ', ')], not each discovered file once"
    }

    It 'the runner refuses a shard outside 1..ShardCount and a shard combined with -File' {
        foreach ($shardArgs in @(@('-ShardCount', '3', '-ShardIndex', '4'), @('-ShardCount', '3', '-ShardIndex', '0'), @('-ShardCount', '0'), @('-ShardCount', '2', '-File', 'Alpha.Tests.ps1'))) {
            $r = Invoke-ShardFixture $shardArgs
            Assert ($r.Exit -eq 2) "$($shardArgs -join ' ') exited $($r.Exit), not the usage refusal: $($r.Out)"
            Assert ($r.Out -match 'Invalid shard') "$($shardArgs -join ' ') was not refused as an invalid shard: $($r.Out)"
        }
    }

    # --- maintainer Claude Code wiring (B-241) ---------------------------------------------------
    It 'settings.json: hook -File targets resolve, plansDirectory exists, auto-memory is boolean false, deny rules present and none inert' {
        $json = Get-Content -Raw (Join-Path $repoRoot '.claude/settings.json')
        $bad = @(Get-SettingsWiringViolations -Json $json -PathExists { param($p) Test-Path -LiteralPath (Join-Path $repoRoot $p) })
        Assert ($bad.Count -eq 0) ($bad -join '; ')
    }
    It 'settings wiring helper separates unparseable JSON from wrong wiring and refuses vacuous shapes' {
        $denyJson = '"permissions":{"deny":["Edit(/dist/**)","Bash(git push *)","PowerShell(git push *)"]}'
        $hooksJson = '"hooks":{"PostToolUse":[{"matcher":"Write|Edit","hooks":[{"type":"command","command":"pwsh -NoProfile -File .claude/hooks/bom-fix.ps1"}]}]}'
        $good = '{"plansDirectory":".claude/plans/inbox","autoMemoryEnabled":false,' + $denyJson + ',' + $hooksJson + '}'
        $exists = { param($p) @('.claude/plans/inbox', '.claude/hooks/bom-fix.ps1') -contains $p }
        Assert (@(Get-SettingsWiringViolations -Json $good -PathExists $exists).Count -eq 0) 'clean fixture was rejected'
        $bad = @(Get-SettingsWiringViolations -Json '{ not json' -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'could not examine') "unparseable JSON must be reported as unexaminable, not as wrong wiring: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('bom-fix.ps1', 'nope.ps1')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'missing script.*nope\.ps1') "a dead -File target must be named: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('.claude/plans/inbox', '.claude/nowhere')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'plansDirectory does not exist') "a missing plans directory must be named: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('"autoMemoryEnabled":false,', '')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'autoMemoryEnabled') "a missing autoMemoryEnabled must be reported: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('"autoMemoryEnabled":false,', '"autoMemoryEnabled":"false",')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'boolean false') "a string ""false"" must not pass as the boolean: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ('{"plansDirectory":".claude/plans/inbox","autoMemoryEnabled":false,' + $denyJson + ',"hooks":{}}') -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'zero command hooks') "a hookless settings file must not pass vacuously: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('"Edit(/dist/**)",', '"Write(/dist/**)","Edit(/dist/**)",')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'inert deny rule Write') "a Write(...) deny rule must be refused as inert: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace($denyJson + ',', '')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'missing or empty') "an absent deny list must be reported once, not as four gaps: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json ($good.Replace('"PowerShell(git push *)"', '"PowerShell(Remove-Item *)"')) -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'lacks PowerShell\(git push') "a dropped push speed bump must be named per tool: $($bad -join '; ')"
        $bad = @(Get-SettingsWiringViolations -Json '' -PathExists $exists)
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'could not examine') 'empty input must be unexaminable, not clean'
    }
    It 'maintainer skills: frontmatter name matches the directory, description present, meta- prefix' {
        $skillsRoot = Join-Path $repoRoot '.claude/skills'
        $skills = @()
        foreach ($dir in @(Get-ChildItem -LiteralPath $skillsRoot -Directory)) {
            $file = Join-Path $dir.FullName 'SKILL.md'
            $text = if (Test-Path -LiteralPath $file) { Get-Content -Raw -LiteralPath $file } else { $null }
            $skills += @{ Dir = $dir.Name; Text = $text }
        }
        $bad = @(Get-SkillFileViolations -Skills $skills)
        Assert ($bad.Count -eq 0) ($bad -join '; ')
    }
    It 'skill helper rejects a renamed, undescribed, unprefixed, or missing SKILL.md and an empty scan' {
        $good = "---`nname: meta-probe`ndescription: does a thing`n---`n# body"
        Assert (@(Get-SkillFileViolations -Skills @(@{ Dir = 'meta-probe'; Text = $good })).Count -eq 0) 'clean fixture was rejected'
        $bad = @(Get-SkillFileViolations -Skills @(@{ Dir = 'meta-probe'; Text = $good.Replace('name: meta-probe', 'name: other') }))
        Assert ($bad.Count -eq 1 -and $bad[0] -match "differs from its directory") "a name/directory mismatch must be named: $($bad -join '; ')"
        $bad = @(Get-SkillFileViolations -Skills @(@{ Dir = 'meta-probe'; Text = $good.Replace("description: does a thing`n", '') }))
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'no description') "a missing description must be named: $($bad -join '; ')"
        $bad = @(Get-SkillFileViolations -Skills @(@{ Dir = 'probe'; Text = $good.Replace('meta-probe', 'probe') }))
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'meta- prefix') "an unprefixed maintainer skill must be named: $($bad -join '; ')"
        $bad = @(Get-SkillFileViolations -Skills @(@{ Dir = 'meta-probe'; Text = $null }))
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'could not examine.*missing') "a missing file must be unexaminable, not wrong: $($bad -join '; ')"
        $bad = @(Get-SkillFileViolations -Skills @())
        Assert ($bad.Count -eq 1 -and $bad[0] -match 'zero maintainer skills') 'an empty scan must not pass vacuously'
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Write-TestSummary 'MetaHooks.Tests (bom-fix + maintainer wiring)')
