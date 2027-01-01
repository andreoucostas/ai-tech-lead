# The fourth quarter of the update-delivery cases, from -Reinstall on: UpdateDelivery.Tests.ps1 holds the first,
# UpdateDelivery3.Tests.ps1 the second and UpdateDelivery2.Tests.ps1 the third. Split so CI runs the quarters in
# parallel (B-510); each dot-sources _UpdateDelivery.ps1 for its fixtures and helpers. Does NOT ship.
. (Join-Path $PSScriptRoot '_UpdateDelivery.ps1')

Reset-Tests

# -Reinstall: delete the old framework surface of an install older than the retirement-ledger floor and install fresh.
# The fixture is a real v0.26.0 install (built from the local tag), committed to Git, plus consumer-owned files.
function New-ReinstallFixture {
    $target = Join-Path ([IO.Path]::GetTempPath()) ('reinst-' + [guid]::NewGuid().ToString('N'))
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('reinst-stage-' + [guid]::NewGuid().ToString('N'))
    $archive = Join-Path ([IO.Path]::GetTempPath()) ('reinst-' + [guid]::NewGuid().ToString('N') + '.tar')
    New-Item -ItemType Directory -Force -Path $target, $stage | Out-Null
    try {
        & git -C $repoRoot archive --format=tar "--output=$archive" v0.26.0 dist/dotnet 2>&1 | Out-Null
        Assert ($LASTEXITCODE -eq 0) 'calibration: could not archive v0.26.0 dist/dotnet'
        # Prefer the Windows tar: a GNU tar earlier on PATH reads 'C:' as a remote host.
        $tarExe = Join-Path $env:SystemRoot 'System32/tar.exe'
        if (-not (Test-Path -LiteralPath $tarExe)) { $tarExe = 'tar' }
        & $tarExe -xf $archive -C $stage 2>&1 | Out-Null
        Assert ($LASTEXITCODE -eq 0) 'calibration: could not extract the v0.26.0 archive'
        $src = (Join-Path $stage 'dist/dotnet')
        $skip = @('.template-repo', 'README.md', 'CHANGELOG.md', '.gitignore', '.gitattributes', 'scripts/install.ps1', '.github/workflows/template-ci.yml')
        $oldHooks = [System.Collections.Generic.List[string]]::new()
        foreach ($f in Get-ChildItem -LiteralPath $src -Recurse -Force -File) {
            $rel = $f.FullName.Substring($src.Length).TrimStart('\', '/').Replace('\', '/')
            if ($skip -contains $rel) { continue }
            if ($rel.StartsWith('.claude/hooks/')) { $oldHooks.Add($rel) }
            $dest = Join-Path $target $rel
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
            Copy-Item -LiteralPath $f.FullName -Destination $dest -Force
        }
        $enc = [Text.UTF8Encoding]::new($false)
        [IO.File]::WriteAllText((Join-Path $target '.claude/hooks/team-hook.ps1'), "# consumer-added hook`n", $enc)
        New-Item -ItemType Directory -Force -Path (Join-Path $target 'scripts') | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $target 'scripts/consumer-tool.ps1'), [byte[]](0x23, 0x20, 0x63, 0x6F, 0x6E, 0x73, 0x75, 0x6D, 0x65, 0x72, 0x00, 0xFE, 0x0D, 0x0A, 0x7F, 0x31, 0x0A))
        [IO.File]::AppendAllText((Join-Path $target 'CLAUDE.md'), "`nCONSUMER SENTINEL 7f3a`n", $enc)
        [IO.File]::WriteAllText((Join-Path $target '.gitignore'), "/.claude/settings.local.json`n", $enc)
        [IO.File]::WriteAllBytes((Join-Path $target '.claude/settings.local.json'), [byte[]](0x7B, 0x22, 0x6C, 0x6F, 0x63, 0x61, 0x6C, 0x22, 0x3A, 0x31, 0x39, 0x37, 0x31, 0x7D, 0x0A))
        & git -C $target init -q 2>&1 | Out-Null
        & git -C $target config user.email 'fixture@example.test'
        & git -C $target config user.name 'Fixture'
        & git -C $target config core.autocrlf false
        & git -C $target add -A 2>&1 | Out-Null
        & git -C $target commit -qm fixture 2>&1 | Out-Null
        Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the reinstall fixture'
        $head = (& git -C $target rev-parse HEAD).Trim()
        return [pscustomobject]@{ Path = $target; Head = $head; OldHooks = $oldHooks.ToArray() }
    } finally {
        Remove-Item -Recurse -Force -LiteralPath $stage -ErrorAction SilentlyContinue
        Remove-Item -Force -LiteralPath $archive -ErrorAction SilentlyContinue
    }
}

# "<relative path>`t<sha256>" for every file outside .git, then HEAD, then the porcelain status.
function Get-ReinstallFingerprint {
    param([string]$Target)
    $lines = foreach ($f in Get-ChildItem -LiteralPath $Target -Recurse -Force -File -ErrorAction SilentlyContinue) {
        $rel = $f.FullName.Substring($Target.Length).TrimStart('\', '/').Replace('\', '/')
        if ($rel -eq '.git' -or $rel.StartsWith('.git/')) { continue }
        "$rel`t$((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash)"
    }
    $head = (& git -C $Target rev-parse HEAD 2>&1 | Out-String).Trim()
    $status = (& git -C $Target status --porcelain --untracked-files=all 2>&1 | Out-String)
    $sorted = [string[]]@($lines)
    [Array]::Sort($sorted, [StringComparer]::Ordinal)
    return (($sorted -join "`n") + "`nHEAD $head`n" + $status)
}

# Runs the built dotnet installer with exactly these switches; returns exit code and combined output.
function Invoke-ReinstallInstaller {
    # -Utf8Output: the console's code page turns a U+2019 in a printed path into ' on the way back, so read it as UTF-8.
    param([string]$Target, [string[]]$Switches = @(), [switch]$Utf8Output)
    $installer = Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1'
    $previous = [Console]::OutputEncoding
    $changed = $false
    if ($Utf8Output) { try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false); $changed = $true } catch { } }
    try { $out = & (Get-PsExe) -NoProfile -File $installer -Target $Target @Switches 2>&1 | Out-String; $exit = $LASTEXITCODE }
    finally { if ($changed) { try { [Console]::OutputEncoding = $previous } catch { } } }
    return [pscustomobject]@{ Exit = $exit; Out = $out }
}

function Remove-ReinstallTemp {
    param([string[]]$Paths)
    foreach ($p in $Paths) {
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
        # Junctions are detached without recursing through them.
        foreach ($d in Get-ChildItem -LiteralPath $p -Recurse -Force -Directory -ErrorAction SilentlyContinue) {
            if ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) { try { [IO.Directory]::Delete($d.FullName, $false) } catch { } }
        }
        Remove-Item -Recurse -Force -LiteralPath $p -ErrorAction SilentlyContinue
    }
}

if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
    Skip 'reinstall: -Reinstall behaviour' 'git is unavailable'
} else {
    It 'reinstall: a plain update from below the retirement-ledger floor refuses before mutation and names -Reinstall' {
        $fx = New-ReinstallFixture
        try {
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path
            Assert ($r.Exit -eq 4) "expected exit 4 from a plain update below the ledger floor, got $($r.Exit): $($r.Out)"
            Assert ($r.Out -match '-Reinstall') "the refusal does not name -Reinstall: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "the refused update changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: -Reinstall deletes the old framework surface and keeps consumer files' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $toolBefore = [IO.File]::ReadAllBytes((Join-Path $t 'scripts/consumer-tool.ps1'))
            $localBefore = [IO.File]::ReadAllBytes((Join-Path $t '.claude/settings.local.json'))
            $copilotBefore = [IO.File]::ReadAllBytes((Join-Path $t '.github/copilot-instructions.md'))
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $o = $r.Out
            Assert ($r.Exit -eq 0) "expected exit 0 from -Reinstall, got $($r.Exit): $o"
            Assert-BytesEqual $toolBefore ([IO.File]::ReadAllBytes((Join-Path $t 'scripts/consumer-tool.ps1'))) "scripts/consumer-tool.ps1 bytes changed: $o"
            Assert-BytesEqual $localBefore ([IO.File]::ReadAllBytes((Join-Path $t '.claude/settings.local.json'))) ".claude/settings.local.json bytes changed: $o"
            # B-595: the sweep never reaches the retired Copilot file; it stays as it is and is named as a plain update names it.
            Assert-BytesEqual $copilotBefore ([IO.File]::ReadAllBytes((Join-Path $t '.github/copilot-instructions.md'))) ".github/copilot-instructions.md bytes changed: $o"
            $copilotNotice = @($o -split '\r?\n' | Where-Object { $_ -match 'NOTICE: kept \.github/copilot-instructions\.md: ' })
            Assert ($copilotNotice.Count -eq 1 -and $copilotNotice[0].Contains('commit this reinstall, then run a plain update with -RemoveLeftovers')) "-Reinstall kept .github/copilot-instructions.md without one NOTICE saying how to remove it: $o"
            # B-595: the eval runner v0.26.0 installed is in the ledger now, so the sweep takes it with the other retired files.
            foreach ($e in 'tests/evals/run_evals.py', 'tests/evals/requirements.txt') { Assert (-not (Test-Path -LiteralPath (Join-Path $t $e))) "$e, retired in 0.52.1, is still present after -Reinstall: $o" }
            $text = ''
            foreach ($n in 'docs/pre-adoption/AGENTS.md', 'docs/pre-adoption/CLAUDE.md') { $p = Join-Path $t $n; if (Test-Path -LiteralPath $p) { $text += [IO.File]::ReadAllText($p) } }
            Assert ($text -match 'CONSUMER SENTINEL 7f3a') "the project text did not survive into docs/pre-adoption/: $o"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/hooks/team-hook.ps1'))) ".claude/hooks/team-hook.ps1 was not deleted: $o"
            $owned = @((Get-Content -LiteralPath (Join-Path $repoRoot 'dist/dotnet/framework-ownership.json') -Raw | ConvertFrom-Json).paths | ForEach-Object { $_.path })
            foreach ($h in $fx.OldHooks) {
                if ($owned -contains $h) { continue }
                Assert (-not (Test-Path -LiteralPath (Join-Path $t $h))) "$h is a v0.26.0 hook this release does not ship, but it is still present: $o"
            }
            $stamp = Get-Content -LiteralPath (Join-Path $t '.claude/framework-version.json') -Raw | ConvertFrom-Json
            $want = (Get-Content -LiteralPath (Join-Path $repoRoot 'dist/dotnet/.claude/framework-version.json') -Raw | ConvertFrom-Json).version
            Assert ($stamp.version -eq $want) "stamp version is $($stamp.version), expected $want : $o"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "a .claude/framework-update-backup folder was written: $o"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/.state/settings.json.pre-update'))) "a settings.json.pre-update backup was written: $o"
            foreach ($p in $owned) {
                Assert (Test-Path -LiteralPath (Join-Path $t $p)) "owned path $p is missing after the reinstall: $o"
            }
            Assert ($o.Contains("git show $($fx.Head):.claude/settings.json")) "the output does not give 'git show $($fx.Head):.claude/settings.json': $o"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # Field report: after -Reinstall took CLAUDE.md away, FRAMEWORK-CONTEXT.md still named it as the file that wins.
    It 'reinstall: a team-edited FRAMEWORK-CONTEXT.md has its CLAUDE.md line reworded to AGENTS.md and no other byte changed, and an untouched docs/ARCHITECTURE.md gets this release''s text' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $enc = [Text.UTF8Encoding]::new($false)
            $ctx = Join-Path $t 'FRAMEWORK-CONTEXT.md'
            [IO.File]::AppendAllText($ctx, "`n## Team section`n`nOur shared library is Acme.Core.`n", $enc)
            & git -C $t commit -qam 'team context' 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the team edit'
            $head = (& git -C $t rev-parse HEAD).Trim()
            $before = [IO.File]::ReadAllText($ctx, $enc)
            $oldLine = @($before.Split([char]10) | Where-Object { $_.StartsWith('> **Precedence**') })
            $oldMaint = @($before.Split([char]10) | Where-Object { $_.StartsWith('> **Maintenance**') })
            $oldVer = @($before.Split([char]10) | Where-Object { $_.StartsWith('> **Versioning caveat**') })
            Assert ($oldLine.Count -eq 1 -and $oldLine[0].Contains('**`CLAUDE.md` (this repo''s authoritative source) wins**')) 'calibration: the v0.26.0 FRAMEWORK-CONTEXT.md does not carry the old Precedence line'
            $newLines = [IO.File]::ReadAllText((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'), $enc).Split([char]10)
            $newLine = @($newLines | Where-Object { $_.StartsWith('> **Precedence**') })[0].TrimEnd([char]13)
            $newMaint = @($newLines | Where-Object { $_.StartsWith('> **Maintenance**') })[0].TrimEnd([char]13)
            $newVer = @($newLines | Where-Object { $_.StartsWith('> **Versioning caveat**') })[0].TrimEnd([char]13)
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $o = $r.Out
            Assert ($r.Exit -eq 0) "expected exit 0 from -Reinstall, got $($r.Exit): $o"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) "calibration: CLAUDE.md is still there: $o"
            $after = [IO.File]::ReadAllText($ctx, $enc)
            Assert ($after -ceq $before.Replace($oldMaint[0].TrimEnd([char]13), $newMaint).Replace($oldLine[0].TrimEnd([char]13), $newLine).Replace($oldVer[0].TrimEnd([char]13), $newVer)) "FRAMEWORK-CONTEXT.md is not the old file with only the three header lines reworded: $o"
            Assert ($after -notmatch 'CLAUDE\.md') "FRAMEWORK-CONTEXT.md still names CLAUDE.md: $o"
            $notice = @($o -split '\r?\n' | Where-Object { $_ -match 'NOTICE: updating 3 old template lines in FRAMEWORK-CONTEXT\.md' })
            Assert ($notice.Count -eq 1 -and $notice[0].Contains("the file before this reinstall is in commit $head")) "no NOTICE names the reworded line and commit ${head}: $o"
            Assert-BytesEqual ([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/docs/ARCHITECTURE.md'))) ([IO.File]::ReadAllBytes((Join-Path $t 'docs/ARCHITECTURE.md'))) "the untouched v0.26.0 docs/ARCHITECTURE.md is not this release's text: $o"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "a .claude/framework-update-backup folder was written: $o"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: -Reinstall with -AllowDirtyTree refuses before mutation' {
        $fx = New-ReinstallFixture
        try {
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-Reinstall', '-AllowDirtyTree')
            Assert ($r.Exit -eq 4) "expected exit 4 from -Reinstall -AllowDirtyTree, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: -Reinstall on a dirty tree refuses before mutation' {
        $fx = New-ReinstallFixture
        try {
            [IO.File]::AppendAllText((Join-Path $fx.Path 'scripts/consumer-tool.ps1'), "# uncommitted edit`n")
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 from -Reinstall on a dirty tree, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: -WhatIf -Reinstall lists the deletions and changes nothing' {
        $fx = New-ReinstallFixture
        try {
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-WhatIf', '-Reinstall')
            Assert ($r.Exit -eq 0) "expected exit 0 from -WhatIf -Reinstall, got $($r.Exit): $($r.Out)"
            Assert ($r.Out -match 'PLAN delete \.claude/hooks/team-hook\.ps1') "the plan does not list 'PLAN delete .claude/hooks/team-hook.ps1': $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "-WhatIf changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: -Reinstall outside update mode refuses and creates nothing' {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('reinst-empty-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        try {
            [IO.File]::WriteAllText((Join-Path $t 'README.md'), "# readme`n", [Text.UTF8Encoding]::new($false))
            & git -C $t init -q 2>&1 | Out-Null
            & git -C $t config user.email 'fixture@example.test'
            & git -C $t config user.name 'Fixture'
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm readme 2>&1 | Out-Null
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 from -Reinstall on a target with no install, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused run created or changed files: $($r.Out)"
        } finally { Remove-ReinstallTemp @($t) }
    }

    It 'reinstall: a skip-worktree file in the sweep refuses before mutation' {
        $fx = New-ReinstallFixture
        try {
            & git -C $fx.Path update-index --skip-worktree -- .claude/settings.json 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not set skip-worktree'
            [IO.File]::AppendAllText((Join-Path $fx.Path '.claude/settings.json'), "`n")
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 with a skip-worktree file in the sweep, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # B-471 (b): the refusal printed one update-index naming both --no- options, which clears only assume-unchanged.
    It 'B-471 reinstall: the skip-worktree refusal prints commands that, run as printed, clear the flag' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            & git -C $t update-index --skip-worktree -- .claude/settings.json 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not set skip-worktree'
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "calibration: expected exit 4 with a skip-worktree file in the sweep, got $($r.Exit): $($r.Out)"
            $flat = $r.Out -replace '\s+', ' '
            $commands = @([regex]::Matches($flat, "git (?:-C (?:'[^']*'|[^\s']+) )?update-index (?:--no-[a-z-]+ )+-- (?:'[^']*'|[^\s'),]+)") | ForEach-Object { $_.Value })
            Assert ($commands.Count -gt 0) "the refusal prints no update-index command: $($r.Out)"
            Push-Location -LiteralPath $t
            try { foreach ($command in $commands) { Invoke-Expression $command 2>&1 | Out-Null } } finally { Pop-Location }
            $tag = (@(& git -C $t ls-files -v -- .claude/settings.json) -join '')
            Assert ($tag -cmatch '^H ') "the printed commands ($($commands -join ' ; ')) left the flag set: ls-files -v reads '$tag'"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # B-471 (b): the sweep's and the copy's stop lines said "re-run with -Reinstall" without the overrides the run was given,
    # so following them exits 4 (here -AllowStackChange, which a stamp naming another stack needs).
    It 'B-471 reinstall: a reinstall stopped in its sweep or in its copy names each override it was given in the re-run advice' {
        $fx = New-ReinstallFixture
        $t = $fx.Path
        $specs = Join-Path $t 'specs'
        $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
        $denied = $false
        $handle = $null
        try {
            $stamp = Join-Path $t '.claude/framework-version.json'
            [IO.File]::WriteAllText($stamp, ([IO.File]::ReadAllText($stamp) -replace '"template":\s*"[^"]*"', '"template": "angular"'), [Text.UTF8Encoding]::new($false))
            [IO.File]::WriteAllText((Join-Path $specs 'team-spec.md'), "# a team spec`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm 'angular stamp, team spec' 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the fixture change'
            $switches = @('-Reinstall', '-AllowStackChange', '-AllowOutdated')
            # Readable, so the reinstall's byte check passes; not deletable, so its sweep stops there.
            $handle = [IO.File]::Open((Join-Path $t 'scripts/template-checks.ps1'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            $r = Invoke-ReinstallInstaller -Target $t -Switches $switches
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match "Could not delete 'scripts/template-checks\.ps1'") "calibration: the reinstall was not stopped in its sweep by the held file (exit $($r.Exit)): $($r.Out)"
            Assert ($flat -match 're-run with -Reinstall -AllowOutdated -AllowStackChange\.') "the sweep's stop line does not carry the overrides: $($r.Out)"
            $handle.Dispose(); $handle = $null
            & git -C $t checkout -q HEAD -- . 2>&1 | Out-Null
            Assert ((& git -C $t status --porcelain --untracked-files=all | Out-String).Trim().Length -eq 0) 'calibration: the restored tree is not clean'
            & icacls $specs /deny "*${sid}:(WD,AD)" | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: icacls could not deny writes in specs'
            $denied = $true
            $r = Invoke-ReinstallInstaller -Target $t -Switches $switches
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match "Could not copy 'specs/") "calibration: the reinstall was not stopped in its copy by the denied folder (exit $($r.Exit)): $($r.Out)"
            Assert ($flat -match 're-run with -Reinstall -AllowOutdated -AllowStackChange\.') "the copy's stop line does not carry the overrides: $($r.Out)"
        } finally {
            if ($handle) { $handle.Dispose() }
            if ($denied) { & icacls $specs /remove:d "*$sid" | Out-Null }
            Remove-ReinstallTemp @($fx.Path)
        }
    }

    It 'reinstall: an ignored file at a shipped path refuses, since no commit holds what the copy would overwrite' {
        $fx = New-ReinstallFixture
        try {
            $rel = '.github/instructions/framework-rules.instructions.md'
            [IO.File]::AppendAllText((Join-Path $fx.Path '.gitignore'), "/$rel`n")
            & git -C $fx.Path add -A 2>&1 | Out-Null
            & git -C $fx.Path commit -qm ignore-rules 2>&1 | Out-Null
            New-Item -ItemType Directory -Force -Path (Join-Path $fx.Path '.github/instructions') | Out-Null
            [IO.File]::WriteAllText((Join-Path $fx.Path $rel), "# a developer's own rules, in no commit`n", [Text.UTF8Encoding]::new($false))
            Assert ((& git -C $fx.Path status --porcelain --untracked-files=all | Out-String).Trim().Length -eq 0) 'calibration: the ignored file shows in git status'
            $before = Get-ReinstallFingerprint $fx.Path
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 with an ignored file at a shipped path, got $($r.Exit): $($r.Out)"
            Assert ($r.Out.Contains($rel)) "the refusal does not name $rel : $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $fx.Path)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # Found by the fresh-session attack: a clean status was taken as proof that the commit holds a file's bytes.
    It 'reinstall: a file a clean filter keeps partly out of Git refuses, though git status is clean' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            & git -C $t config filter.strip.clean 'sed /LOCALONLY/d'
            & git -C $t config filter.strip.smudge 'cat'
            [IO.File]::WriteAllText((Join-Path $t '.gitattributes'), ".claude/rules/*.md filter=strip`n", [Text.UTF8Encoding]::new($false))
            New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude/rules') | Out-Null
            [IO.File]::WriteAllText((Join-Path $t '.claude/rules/env.md'), "shared`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm filtered 2>&1 | Out-Null
            [IO.File]::AppendAllText((Join-Path $t '.claude/rules/env.md'), "LOCALONLY token=abc123`n")
            & git -C $t add -A 2>&1 | Out-Null
            Assert ((& git -C $t status --porcelain --untracked-files=all | Out-String).Trim().Length -eq 0) 'calibration: the filtered edit shows in git status'
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 for a file whose disk bytes the commit does not hold, got $($r.Exit): $($r.Out)"
            Assert ($r.Out.Contains('.claude/rules/env.md')) "the refusal does not name .claude/rules/env.md: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: a same-size edit Git has not noticed refuses, though git status is clean' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $note = Join-Path $t '.claude/rules/team-notes.md'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $note) | Out-Null
            [IO.File]::WriteAllText($note, "budget: AAAAAAAA`n", [Text.UTF8Encoding]::new($false))
            $stamp = [DateTime]::UtcNow.AddMinutes(-10)
            [IO.File]::SetLastWriteTimeUtc($note, $stamp)
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm notes 2>&1 | Out-Null
            & git -C $t update-index --really-refresh 2>&1 | Out-Null
            [IO.File]::WriteAllText($note, "budget: SECRET99`n", [Text.UTF8Encoding]::new($false))
            [IO.File]::SetLastWriteTimeUtc($note, $stamp)
            Assert ((& git -C $t status --porcelain --untracked-files=all | Out-String).Trim().Length -eq 0) 'calibration: Git noticed the same-size edit'
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 4) "expected exit 4 for an edit Git has not noticed, got $($r.Exit): $($r.Out)"
            Assert ([IO.File]::ReadAllText($note) -ceq "budget: SECRET99`n") "the unnoticed edit was lost: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused run changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: a junction below .claude is neither followed nor emptied' {
        $fx = New-ReinstallFixture
        $outside = Join-Path ([IO.Path]::GetTempPath()) ('reinst-outside-' + [guid]::NewGuid().ToString('N'))
        $link = Join-Path $fx.Path '.claude/linked'
        try {
            New-Item -ItemType Directory -Force -Path $outside | Out-Null
            $payload = [byte[]](0x6F, 0x75, 0x74, 0x00, 0x01, 0x0A)
            [IO.File]::WriteAllBytes((Join-Path $outside 'outside.txt'), $payload)
            [IO.File]::AppendAllText((Join-Path $fx.Path '.gitignore'), "/.claude/linked`n")
            & git -C $fx.Path add -A 2>&1 | Out-Null
            & git -C $fx.Path commit -qm ignore-link 2>&1 | Out-Null
            New-Item -ItemType Junction -Path $link -Target $outside | Out-Null
            Assert (Test-Path -LiteralPath (Join-Path $link 'outside.txt')) 'calibration: the junction does not expose outside.txt'
            $r = Invoke-ReinstallInstaller -Target $fx.Path -Switches @('-Reinstall')
            Assert ($r.Exit -eq 0) "expected exit 0 from -Reinstall beside an ignored junction, got $($r.Exit): $($r.Out)"
            Assert (Test-Path -LiteralPath (Join-Path $outside 'outside.txt')) "outside.txt was deleted through the junction: $($r.Out)"
            Assert-BytesEqual $payload ([IO.File]::ReadAllBytes((Join-Path $outside 'outside.txt'))) "outside.txt bytes changed: $($r.Out)"
            Assert (Test-Path -LiteralPath $link) "the junction itself was removed: $($r.Out)"
        } finally {
            if (Test-Path -LiteralPath $link) { try { [IO.Directory]::Delete($link, $false) } catch { } }
            Remove-ReinstallTemp @($fx.Path, $outside)
        }
    }

    It 'reinstall: the old CLAUDE.md and AGENTS.md move to docs/pre-adoption/ byte for byte, this release''s replace them, and a marker that verifies hands them to /adopt' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $old = @{ 'CLAUDE.md' = [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md')); 'AGENTS.md' = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')) }
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $o = $r.Out
            Assert ($r.Exit -eq 0) "expected exit 0 from -Reinstall, got $($r.Exit): $o"
            foreach ($name in 'CLAUDE.md', 'AGENTS.md') {
                $archive = Join-Path $t "docs/pre-adoption/$name"
                Assert (Test-Path -LiteralPath $archive -PathType Leaf) "docs/pre-adoption/$name is missing: $o"
                Assert-BytesEqual $old[$name] ([IO.File]::ReadAllBytes($archive)) "docs/pre-adoption/$name does not hold the old $name byte for byte: $o"
                # No release ships a CLAUDE.md from 1.0.0 (B-572): the old one is archived and none replaces it.
                if ($name -ceq 'CLAUDE.md') { Assert (-not (Test-Path -LiteralPath (Join-Path $t $name))) "a $name was written: $o"; continue }
                Assert-BytesEqual ([IO.File]::ReadAllBytes((Join-Path $repoRoot "dist/dotnet/$name"))) ([IO.File]::ReadAllBytes((Join-Path $t $name))) "$name is not this release's: $o"
            }
            $marker = Join-Path $t '.claude/adoption-pending.json'
            Assert (Test-Path -LiteralPath $marker -PathType Leaf) ".claude/adoption-pending.json was not written: $o"
            $verify = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/adoption-archive.ps1') -Verify -RepoRoot $t -EvidencePath $marker 2>&1 | Out-String
            $verifyExit = $LASTEXITCODE
            Assert ($verifyExit -eq 0 -and $verify -match 'RESULT: PASS') "adoption-archive.ps1 -Verify did not pass on the marker (exit $verifyExit): $verify"
            $mapped = [string[]]@((Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json).archivedOriginals)
            [Array]::Sort($mapped, [StringComparer]::Ordinal)
            Assert (($mapped -join ',') -ceq 'docs/pre-adoption/AGENTS.md,docs/pre-adoption/CLAUDE.md') "archivedOriginals is '$($mapped -join ',')': $o"
            Assert ($o -match 'type:\s+/adopt') "the output does not hand off to /adopt: $o"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: an earlier adoption''s docs/pre-adoption/AGENTS.md refuses before mutation and names it' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs/pre-adoption') | Out-Null
            [IO.File]::WriteAllText((Join-Path $t 'docs/pre-adoption/AGENTS.md'), "# an earlier adoption's archive`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm earlier-archive 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the earlier archive'
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 3) "expected exit 3 from -Reinstall over an earlier archive, got $($r.Exit): $($r.Out)"
            Assert ($r.Out -match 'docs/pre-adoption/AGENTS\.md') "the refusal does not name docs/pre-adoption/AGENTS.md: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused reinstall changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: an earlier archive Git does not track is not said to be in the commit, since deleting it would lose it' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs/pre-adoption') | Out-Null
            [IO.File]::WriteAllText((Join-Path $t 'docs/pre-adoption/AGENTS.md'), "# an untracked earlier archive`n", [Text.UTF8Encoding]::new($false))
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match "'docs/pre-adoption/AGENTS\.md', which already exists") "calibration: the reinstall was not refused by the untracked archive (exit $($r.Exit)): $($r.Out)"
            Assert ($flat -notmatch 'keeps it') "the refusal says a commit keeps an archive Git does not track: $($r.Out)"
            Assert ($flat -match 'move it out of the repository') "the refusal does not say to move the untracked archive out of the repository: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused reinstall changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: an earlier archive Git tracks with an uncommitted edit is not said to be in the commit, since deleting it would lose the edit' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $earlier = Join-Path $t 'docs/pre-adoption/AGENTS.md'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $earlier) | Out-Null
            [IO.File]::WriteAllText($earlier, "# an earlier adoption's archive`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm earlier-archive 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the earlier archive'
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 3 -and ($r.Out -replace '\s+', ' ') -match 'keeps it') "calibration: the committed archive, unedited, is not said to be kept by the commit (exit $($r.Exit)): $($r.Out)"
            [IO.File]::AppendAllText($earlier, "a note the team has not committed`n", [Text.UTF8Encoding]::new($false))
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match "'docs/pre-adoption/AGENTS\.md', which already exists") "calibration: the reinstall was not refused by the edited archive (exit $($r.Exit)): $($r.Out)"
            Assert ($flat -notmatch 'keeps it') "the refusal says a commit keeps an archive whose edit no commit holds: $($r.Out)"
            Assert ($flat -match 'move it out of the repository') "the refusal does not say to move the edited archive out of the repository: $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused reinstall changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    It 'reinstall: an earlier archive the installer cannot read is reported as not compared, not as held by no commit' {
        $fx = New-ReinstallFixture
        $handle = $null
        try {
            $t = $fx.Path
            $earlier = Join-Path $t 'docs/pre-adoption/AGENTS.md'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $earlier) | Out-Null
            [IO.File]::WriteAllText($earlier, "# an earlier adoption's archive`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm earlier-archive 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the earlier archive'
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 3 -and ($r.Out -replace '\s+', ' ') -match 'keeps it') "calibration: the committed archive, readable, is not said to be kept by the commit (exit $($r.Exit)): $($r.Out)"
            $before = Get-ReinstallFingerprint $t
            # Commit HEAD holds these exact bytes; only the read fails.
            $handle = [IO.File]::Open($earlier, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $handle.Dispose(); $handle = $null
            $flat = $r.Out -replace '\s+', ' '
            Assert ($flat -notmatch 'no commit holds it') "the refusal says no commit holds an archive it could not read: $($r.Out)"
            Assert ($r.Exit -eq 4 -and $flat -match "CANT-VERIFY: -Reinstall could not compare 'docs/pre-adoption/AGENTS\.md'") "expected exit 4 and a CANT-VERIFY naming the archive, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused reinstall changed the tree: $($r.Out)"
        } finally {
            if ($handle) { $handle.Dispose() }
            Remove-ReinstallTemp @($fx.Path)
        }
    }

    It 'reinstall: an earlier archive staged but never committed is said to be held by no commit, not reported as not compared' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $earlier = Join-Path $t 'docs/pre-adoption/AGENTS.md'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $earlier) | Out-Null
            [IO.File]::WriteAllText($earlier, "# an earlier archive, staged, never committed`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add -- docs/pre-adoption/AGENTS.md 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not stage the earlier archive'
            $before = Get-ReinstallFingerprint $t
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            $flat = $r.Out -replace '\s+', ' '
            Assert ($flat -notmatch 'CANT-VERIFY') "a staged archive HEAD does not hold is reported as not compared: $($r.Out)"
            Assert ($r.Exit -eq 3 -and $flat -match "'docs/pre-adoption/AGENTS\.md', which already exists" -and $flat -match 'move it out of the repository') "expected exit 3 and the move-out remedy, got $($r.Exit): $($r.Out)"
            Assert ($before -ceq (Get-ReinstallFingerprint $t)) "the refused reinstall changed the tree: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # B-481: PowerShell reads U+2019 as a single quote too, so a line that doubles only the ASCII one does not parse.
    It 'reinstall: an archive stop''s restore line, run as printed, restores a target whose path holds a $ and a typographic apostrophe' {
        $fx = New-ReinstallFixture
        $t = $fx.Path + [char]0x2019 + '$x'
        $handle = $null
        try {
            Move-Item -LiteralPath $fx.Path -Destination $t
            # Readable, so the commit-bytes check passes; not movable, so the archive stops at CLAUDE.md, after the sweep.
            $handle = [IO.File]::Open((Join-Path $t 'CLAUDE.md'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall') -Utf8Output
            $handle.Dispose(); $handle = $null
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match 'move failed for .CLAUDE\.md.') "calibration: the reinstall was not stopped by the held CLAUDE.md (exit $($r.Exit)): $($r.Out)"
            # The whole-tree line only: a replaced seeded file's NOTICE prints its own git -C line, for that one file, before it.
            $line = [regex]::Match($flat, 'git -C ((?:(?!git -C ).)+?) checkout [0-9a-f]{40} -- \.(?= )')
            Assert $line.Success "the stop prints no restore line: $($r.Out)"
            $pasted = & (Get-PsExe) -NoProfile -Command $line.Value 2>&1 | Out-String
            $tracked = (& git -C $t status --porcelain --untracked-files=no 2>&1 | Out-String).Trim()
            Assert ($tracked.Length -eq 0) "the restore line, run as printed ($($line.Value)), did not restore the tracked files: $pasted / $tracked"
        } finally {
            if ($handle) { $handle.Dispose() }
            Remove-ReinstallTemp @($fx.Path, $t)
        }
    }

    # B-481: the sweep's stop line double-quoted the target, so pasted into PowerShell the $x expanded and nothing was restored.
    It 'B-481 reinstall: a sweep stop''s restore line, run as printed, restores a target whose path holds a $ and a typographic apostrophe' {
        $fx = New-ReinstallFixture
        $t = $fx.Path + [char]0x2019 + '$x'
        $handle = $null
        try {
            Move-Item -LiteralPath $fx.Path -Destination $t
            # Readable, so the commit-bytes check passes; not deletable, so the sweep stops there.
            $handle = [IO.File]::Open((Join-Path $t 'scripts/template-checks.ps1'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall') -Utf8Output
            $handle.Dispose(); $handle = $null
            $flat = $r.Out -replace '\s+', ' '
            Assert ($r.Exit -eq 3 -and $flat -match "Could not delete 'scripts/template-checks\.ps1'") "calibration: the reinstall was not stopped in its sweep by the held file (exit $($r.Exit)): $($r.Out)"
            Assert ((& git -C $t status --porcelain --untracked-files=no 2>&1 | Out-String).Trim().Length -gt 0) "calibration: the sweep deleted nothing before the held file: $($r.Out)"
            $line = [regex]::Match($flat, 'git -C ((?:(?!git -C ).)+?) checkout [0-9a-f]{40} -- \.(?= )')
            Assert $line.Success "the sweep's stop prints no restore line: $($r.Out)"
            $pasted = & (Get-PsExe) -NoProfile -Command $line.Value 2>&1 | Out-String
            $tracked = (& git -C $t status --porcelain --untracked-files=no 2>&1 | Out-String).Trim()
            Assert ($tracked.Length -eq 0) "the sweep's restore line, run as printed ($($line.Value)), did not restore the tracked files: $pasted / $tracked"
        } finally {
            if ($handle) { $handle.Dispose() }
            Remove-ReinstallTemp @($fx.Path, $t)
        }
    }

    It 'reinstall: an adoption still pending keeps its marker byte for byte and moves neither instruction file' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            $markerBytes = [Text.UTF8Encoding]::new($false).GetBytes("{`"installedAt`":`"2026-01-01`",`"detectedArtifacts`":[`".cursorrules`"],`"archivedOriginals`":[]}`n")
            [IO.File]::WriteAllBytes((Join-Path $t '.claude/adoption-pending.json'), $markerBytes)
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm pending-adoption 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the pending marker'
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 0) "expected exit 0 from -Reinstall with an adoption pending, got $($r.Exit): $($r.Out)"
            Assert-BytesEqual $markerBytes ([IO.File]::ReadAllBytes((Join-Path $t '.claude/adoption-pending.json'))) "the pending adoption's marker changed: $($r.Out)"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'docs/pre-adoption'))) "docs/pre-adoption/ was written although an adoption is pending: $($r.Out)"
            Assert ($r.Out -match 'LAYOUT: [^\r\n]*adoption still pending') "the output does not say why the instruction files stayed: $($r.Out)"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }

    # B-482: with an adoption pending the old layout move still replaces the mirror, and -Reinstall writes no backup, so
    # the team's edit to it is only in the commit: the LAYOUT line must say so and print a command that brings it back.
    It 'B-482 reinstall: with an adoption pending, the layout move names the replaced mirror and how to read it back from the commit' {
        $fx = New-ReinstallFixture
        try {
            $t = $fx.Path
            [IO.File]::AppendAllText((Join-Path $t 'AGENTS.md'), "`n- TEAM MIRROR EDIT 5c1e: never call the billing API from a test.`n", [Text.UTF8Encoding]::new($false))
            [IO.File]::WriteAllBytes((Join-Path $t '.claude/adoption-pending.json'), [Text.UTF8Encoding]::new($false).GetBytes("{`"installedAt`":`"2026-01-01`",`"detectedArtifacts`":[`".cursorrules`"],`"archivedOriginals`":[]}`n"))
            & git -C $t add -A 2>&1 | Out-Null
            & git -C $t commit -qm mirror-edit 2>&1 | Out-Null
            Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the edited mirror'
            $r = Invoke-ReinstallInstaller -Target $t -Switches @('-Reinstall')
            Assert ($r.Exit -eq 0) "expected exit 0, got $($r.Exit): $($r.Out)"
            Assert (-not ([IO.File]::ReadAllText((Join-Path $t 'AGENTS.md')).Contains('TEAM MIRROR EDIT 5c1e'))) "calibration: the layout move did not replace the edited mirror: $($r.Out)"
            $flat = $r.Out -replace '\s+', ' '
            $line = [regex]::Match($flat, 'LAYOUT: moving the project instructions[^.]*\..*?Review AGENTS\.md before committing\.')
            Assert $line.Success "calibration: no layout-move line: $($r.Out)"
            Assert ($line.Value -match 'hand edits') "the LAYOUT line does not say the mirror's hand edits are not carried: $($line.Value)"
            $show = [regex]::Match($line.Value, 'git -C .+? show [0-9a-f]{40}:\./AGENTS\.md')
            Assert $show.Success "the LAYOUT line prints no command that reads the replaced mirror back: $($line.Value)"
            # Pasted as printed, from a folder outside the repository, as an installer is usually run.
            Push-Location ([IO.Path]::GetTempPath())
            try { $back = & (Get-PsExe) -NoProfile -Command $show.Value 2>&1 | Out-String } finally { Pop-Location }
            Assert ($back.Contains('TEAM MIRROR EDIT 5c1e')) "the printed command, run as printed outside the repository, does not bring the edit back: $($show.Value) / $back"
        } finally { Remove-ReinstallTemp @($fx.Path) }
    }
}
# B-486: an update refreshes .claude/settings.json from the release and used to leave only the release's keys, so a deny rule
# the team had added stopped applying for every teammate. The team's keys the release does not define are carried back in.
function Get-B486Dist { return [Text.UTF8Encoding]::new($false).GetString([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/.claude/settings.json'))) }
# Members written after the last one of Text, as a team adds them by hand and as the installer writes them.
function Add-B486TopLevel {
    param([string]$Text, [string[]]$Members)
    $nl = if ($Text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $at = $Text.TrimEnd().Length - 1
    return $Text.Substring(0, $at).TrimEnd() + ",$nl  " + ($Members -join ",$nl  ") + "$nl}$nl"
}
function Get-B486Notices { param([string]$Output) return @($Output -split '\r?\n' | Where-Object { $_ -match 'NOTICE: \.claude/settings\.json:' } | ForEach-Object { $_.Trim() }) }
function Write-B486Text { param([string]$Path, [string]$Text) [IO.File]::WriteAllBytes($Path, [Text.UTF8Encoding]::new($false).GetBytes($Text)) }
$b486Backup = '.claude/.state/settings.json.pre-update'
$b486Deny = @('"permissions": { "deny": ["Read(./secrets/**)"] }', '"model": "opus"')

It 'B-486 an update carries the top-level settings keys of the team into the refreshed file' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    try {
        # A greenfield install, committed; the team then adds a deny rule beside the release's keys, commits, and updates.
        $t = Join-Path $root 'carry'
        [void][IO.Directory]::CreateDirectory($t)
        & git -C $t init -q
        & git -C $t config user.email 'tests@example.invalid'
        & git -C $t config user.name 'installer tests'
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "calibration: the greenfield install failed (exit $LASTEXITCODE): $first"
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm install 2>&1 | Out-Null
        $settings = Join-Path $t '.claude/settings.json'
        $team = Add-B486TopLevel -Text ([IO.File]::ReadAllText($settings)) -Members $b486Deny
        Write-B486Text -Path $settings -Text $team
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team deny rule' 2>&1 | Out-Null
        Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the team settings'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $exit): $out"
        $after = [IO.File]::ReadAllText($settings)
        $json = $after | ConvertFrom-Json
        Assert (@($json.permissions.deny).Count -eq 1 -and @($json.permissions.deny)[0] -ceq 'Read(./secrets/**)') "the team's deny rule is not in the refreshed settings.json: $after"
        Assert ($after.Contains('"deny": ["Read(./secrets/**)"]')) "the one-rule array did not stay as written: $after"
        Assert (($json.PSObject.Properties.Name -join ',') -ceq '_comment,env,defaultShell,hooks,permissions,model') "the keys are not the release's followed by the team's, in the team's order: $(($json.PSObject.Properties.Name -join ','))"
        $dist = Get-B486Dist
        Assert ($after -ceq (Add-B486TopLevel -Text $dist -Members $b486Deny)) 'the refreshed file is not the release''s own bytes followed by the team''s members'
        $kept = [IO.File]::ReadAllText((Join-Path $t $b486Backup))
        Assert ($kept -ceq $team) 'the pre-update backup is not the team''s file as it was'
        Assert ((($out -replace '\s+', ' ') -match 'carried your own top-level keys into the refreshed file, unchanged: permissions, model') -and ($out -match 'and your own top-level keys \(permissions, model\) were carried into it')) "the update did not say which keys it carried: $out"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-486 an update names each team value it replaced or dropped, and -WhatIf prints the same lines' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        $settings = Join-Path $t '.claude/settings.json'
        $team = '{ "_comment": "team note", "env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "0", "B486_TEAM_VAR": "sk-B486-SECRET", "OTHER": "kept" }, "defaultShell": "bash", "hooks": { "Stop": [] } }' + "`n"
        Write-B486Text -Path $settings -Text $team
        $installer = Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1'
        $dry = & (Get-PsExe) -NoProfile -File $installer -Target $t -WhatIf 2>&1 | Out-String
        Assert ($LASTEXITCODE -eq 0 -and $dry -match 'Dry run complete') "calibration: the dry run failed (exit $LASTEXITCODE): $dry"
        Assert (([IO.File]::ReadAllText($settings)) -ceq $team -and -not (Test-Path -LiteralPath (Join-Path $t $b486Backup))) 'the dry run wrote to the target'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0) "the update failed (exit $exit): $out"
        $lines = Get-B486Notices -Output $out
        # No line for _comment (the release's own note, which the fixture changed), and the backup is named as the file before the
        # update. The env variables the release does not set are the team's, carried (B-507). The file holds no framework hook
        # entry, so each event and matcher the stamped release (0.86.7) registered is named as removed (B-507).
        $copy = "; the file as it was before this update is saved in $b486Backup."
        $expected = @(
            "NOTICE: .claude/settings.json: carried your own env variables into the refreshed file beside this release's, unchanged: B486_TEAM_VAR, OTHER.",
            "NOTICE: .claude/settings.json: your env variable 'CLAUDE_CODE_USE_POWERSHELL_TOOL' differed from this release's and was replaced by it$copy",
            "NOTICE: .claude/settings.json: your 'defaultShell' differed from this release's and was replaced by it$copy")
        $lacks = @('PostToolUse matcher ''Write|Edit''', 'PreToolUse matcher ''Write|Edit''', 'SessionStart with no matcher', 'Stop with no matcher', 'UserPromptSubmit with no matcher' | ForEach-Object {
            "NOTICE: .claude/settings.json: your file lacks the framework's hook entries release 0.86.7 registered under $_ (a removal of yours), so this update wrote the framework's entries as this release ships them; your version is in $b486Backup and in your last commit, if you committed it." })
        Assert ((@($lines | Select-Object -First 3) -join "`n") -ceq ($expected -join "`n")) "the lines for the carried and replaced values are not the expected ones: $($lines -join ' | ')"
        Assert ((@($lines | Select-Object -Skip 3 | Sort-Object -CaseSensitive) -join "`n") -ceq (@($lacks | Sort-Object -CaseSensitive) -join "`n")) "the framework hook entries the file lacks were not each named: $($lines -join ' | ')"
        Assert ((Get-B486Notices -Output $dry | Out-String) -ceq ($lines | Out-String)) "the dry run printed other lines than the update did: $($dry)"
        Assert ($out -notmatch 'sk-B486-SECRET' -and $dry -notmatch 'sk-B486-SECRET') 'a value of the team''s env was printed'
        $merged = (Get-B486Dist).Replace('"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1" }', '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "B486_TEAM_VAR": "sk-B486-SECRET", "OTHER": "kept" }')
        Assert ([IO.File]::ReadAllText($settings) -ceq $merged) 'a key both files define did not take the release''s value as it shipped, beside the team''s own env variables'
        Assert ([IO.File]::ReadAllText((Join-Path $t $b486Backup)) -ceq $team) 'the backup does not hold the team''s values'
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

function Set-B486Stamp { param([string]$Target, [string]$Version) [IO.File]::WriteAllText((Join-Path $Target '.claude/framework-version.json'), "{`"version`":`"$Version`"}", [Text.UTF8Encoding]::new($false)) }

It 'B-486 an interrupted update leaves the merged settings in place, and its re-run keeps the team keys and the first backup' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    $handle = $null
    try {
        # The team's file is not the release's, so a half-done update shows whether settings.json is written once, merged.
        New-ArchGeneratorTarget -Target $t
        # The release's own manifest as the previous one, so the update does not read the held file while planning.
        Copy-Item -LiteralPath (Join-Path $repoRoot 'dist/dotnet/framework-ownership.json') -Destination (Join-Path $t 'framework-ownership.json')
        $original = '{ "env": { "B486_VAR": "1" }, ' + ($b486Deny -join ', ') + " }`n"
        $settings = Join-Path $t '.claude/settings.json'
        $backup = Join-Path $t $b486Backup
        Write-B486Text -Path $settings -Text $original
        $victim = Join-Path $t 'scripts/wiki-check.ps1'
        [IO.File]::WriteAllText($victim, "# held by another program`n", [Text.UTF8Encoding]::new($false))
        $handle = [IO.File]::Open($victim, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        $stopped = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 3 -and $stopped -match 'Could not copy') "calibration: the held file did not stop the update (exit $LASTEXITCODE): $stopped"
        $handle.Dispose(); $handle = $null
        $merged = Add-B486TopLevel -Text ((Get-B486Dist).Replace('"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1" }', '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "B486_VAR": "1" }')) -Members $b486Deny
        Assert ([IO.File]::ReadAllText($settings) -ceq $merged) "the stopped update did not leave the release's settings with the team's keys in them: $([IO.File]::ReadAllText($settings))"
        Assert ([IO.File]::ReadAllText($backup) -ceq $original) 'the stopped update did not leave the team''s file in the backup'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the re-run failed (exit $LASTEXITCODE): $out"
        Assert ([IO.File]::ReadAllText($settings) -ceq $merged) "the re-run changed the merged settings: $out"
        Assert ([IO.File]::ReadAllText($backup) -ceq $original) 'the re-run replaced the first backup'
        Assert (($out -replace '\s+', ' ') -match 'kept the earlier pre-update settings backup') "the re-run did not say it kept the backup: $out"
    } finally {
        if ($handle) { $handle.Dispose() }
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
    }
}

It 'B-486 a backup left by another branch or an earlier run is never imported, and a key the team deleted stays deleted across a later release' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        $dist = Get-B486Dist
        $settings = Join-Path $t '.claude/settings.json'
        $backup = Join-Path $t $b486Backup
        # Settings equal to the release's own, and a git-ignored backup another branch wrote: it holds nothing of this team's.
        $foreign = '{ "permissions": { "allow": ["Bash(*)"] } }' + "`n"
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
        Write-B486Text -Path $backup -Text $foreign
        Write-B486Text -Path $settings -Text $dist
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $first"
        Assert ([IO.File]::ReadAllText($settings) -ceq $dist -and $first -notmatch 'carried your own' -and [IO.File]::ReadAllText($backup) -ceq $foreign) "a backup another branch wrote was imported as the team's keys: $first"
        # The team's keys are carried by one release, then deleted by hand; a later release (same settings, older stamp) does not bring them back.
        Set-B486Stamp -Target $t -Version '0.97.0'
        Write-B486Text -Path $settings -Text (Add-B486TopLevel -Text $dist -Members $b486Deny)
        $carried = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $carried -match 'carried your own top-level keys') "calibration: the team keys were not carried: $carried"
        Write-B486Text -Path $settings -Text $dist
        Set-B486Stamp -Target $t -Version '0.97.0'
        $later = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and [IO.File]::ReadAllText($settings) -ceq $dist -and $later -notmatch 'carried your own') "a key the team deleted came back from the backup: $later"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-486 a key added after a completed carry survives a later update that stops partway, and its re-run' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    $handle = $null
    try {
        New-ArchGeneratorTarget -Target $t
        $dist = Get-B486Dist
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text (Add-B486TopLevel -Text $dist -Members $b486Deny[0])
        $one = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $one -match 'unchanged: permissions\.') "calibration: the first update did not carry permissions: $one"
        # The team adds a key after that update; the next release leaves the settings unchanged, and its update stops on a held file.
        $withModel = Add-B486TopLevel -Text $dist -Members $b486Deny
        Write-B486Text -Path $settings -Text $withModel
        Set-B486Stamp -Target $t -Version '0.97.1'
        $victim = Join-Path $t 'scripts/wiki-check.ps1'
        $handle = [IO.File]::Open($victim, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        $stopped = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 3) "calibration: the held file did not stop the update (exit $LASTEXITCODE): $stopped"
        $handle.Dispose(); $handle = $null
        Assert ([IO.File]::ReadAllText($settings) -ceq $withModel) "the stopped update lost a key the team added: $([IO.File]::ReadAllText($settings))"
        $again = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and [IO.File]::ReadAllText($settings) -ceq $withModel) "the re-run lost a key the team added: $again"
    } finally {
        if ($handle) { $handle.Dispose() }
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
    }
}

It 'B-486 a top-level key the release no longer sets is dropped and named, not carried as the team own' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    try {
        # A later release that drops defaultShell: a copy of this dist with the line removed from its settings file.
        $future = Join-Path $root 'future'
        [void][IO.Directory]::CreateDirectory($root)
        Copy-Item -LiteralPath (Join-Path $repoRoot 'dist/dotnet') -Destination $future -Recurse
        $path = Join-Path $future '.claude/settings.json'
        $text = [IO.File]::ReadAllText($path)
        $changed = $text -replace '(?m)^\s*"defaultShell":\s*"powershell",\r?\n', ''
        Assert ($changed -cne $text) 'calibration: settings.json has no defaultShell line to remove'
        Write-B486Text -Path $path -Text $changed
        $stamp = Join-Path $future '.claude/framework-version.json'
        [IO.File]::WriteAllText($stamp, ([IO.File]::ReadAllText($stamp) -replace '"version":\s*"[^"]+"', '"version": "0.99.0"'))
        $t = Join-Path $root 'target'
        New-ArchGeneratorTarget -Target $t
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text (Add-B486TopLevel -Text (Get-B486Dist) -Members $b486Deny)
        $out = & (Get-PsExe) -NoProfile -File (Join-Path $future 'scripts/install.ps1') -Target $t 2>&1 | Out-String
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $out"
        $after = [IO.File]::ReadAllText($settings)
        Assert ($after -notmatch 'defaultShell') "a key the release dropped was carried as the team's: $after"
        Assert ($after -ceq (Add-B486TopLevel -Text ([IO.File]::ReadAllText((Join-Path $future '.claude/settings.json'))) -Members $b486Deny)) "the team's own keys were not carried beside the release's: $after"
        Assert ($out -match "NOTICE: \.claude/settings\.json: your 'defaultShell', which this release does not set, was dropped; the file as it was before this update is saved in $([regex]::Escape($b486Backup))\.") "the dropped key was not named: $out"
        Assert ($out -notmatch 'unchanged: [^\r\n]*defaultShell') "defaultShell is named as carried: $out"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-486 env variables that differ only in case do not stop the team keys being carried' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        $dist = Get-B486Dist
        $wide = '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "HTTP_PROXY": "http://proxy:8080", "http_proxy": "http://proxy:8080" }'
        $team = $dist.Replace('"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1" }', $wide)
        Assert ($team -cne $dist) 'calibration: the fixture env was not widened'
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text (Add-B486TopLevel -Text $team -Members $b486Deny)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $out"
        # The first of the two is carried (B-507); the other is not, as PowerShell cannot read both in one file, and says so.
        $carried = $dist.Replace('"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1" }', '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "HTTP_PROXY": "http://proxy:8080" }')
        Assert ([IO.File]::ReadAllText($settings) -ceq (Add-B486TopLevel -Text $carried -Members $b486Deny)) "the case-variant env names stopped the team keys being carried: $out"
        Assert (($out -replace '\s+', ' ') -match "carried your own env variable into the refreshed file beside this release's, unchanged: HTTP_PROXY\." -and $out -match "your env variable 'http_proxy' was not carried, because its name differs from 'HTTP_PROXY' only in case") "the carried and the case-variant env variables were not named: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

# B-506: a machine without pwsh installed the Windows PowerShell 5.1 variant as settings.json, beside the release's
# settings.windows.json. Under PowerShell 7 the update writes the pwsh file with the team's keys, says the hooks changed
# interpreter, and retires the variant through the ledger.
It 'B-506 an update of a repository on the 0.98.6 Windows PowerShell 5.1 settings switches it to pwsh, keeps the team keys, deletes the variant and says so' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b506-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        Set-B486Stamp -Target $t -Version '0.98.6'
        [IO.File]::WriteAllBytes((Join-Path $t 'framework-ownership.json'), (Get-GitBlobBytes -Spec 'v0.98.6:dist/dotnet/framework-ownership.json'))
        $variant = Get-GitBlobBytes -Spec 'v0.98.6:dist/dotnet/.claude/settings.windows.json'
        $variantText = [Text.UTF8Encoding]::new($false).GetString($variant)
        Assert ($variantText -match '"command": "powershell -NoProfile -ExecutionPolicy Bypass -File \.claude/hooks/guard\.ps1') 'calibration: the 0.98.6 variant does not run the guard under powershell'
        [IO.File]::WriteAllBytes((Join-Path $t '.claude/settings.windows.json'), $variant)
        Write-B486Text -Path (Join-Path $t '.claude/settings.json') -Text (Add-B486TopLevel -Text $variantText -Members $b486Deny)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        Assert ([IO.File]::ReadAllText((Join-Path $t '.claude/settings.json')) -ceq (Add-B486TopLevel -Text (Get-B486Dist) -Members $b486Deny)) "settings.json is not the release's pwsh file followed by the team's keys: $out"
        Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/settings.windows.json'))) "the retired Windows PowerShell 5.1 variant was not deleted: $out"
        $flat = $out -replace '\s+', ' '
        $notice = "NOTICE: .claude/settings.json ran the framework's hooks under Windows PowerShell 5.1; it now runs them under PowerShell 7 (pwsh). Every machine and CI agent that uses Claude Code or runs the framework's checks in this repository needs PowerShell 7."
        Assert ([regex]::Matches($flat, [regex]::Escape($notice)).Count -eq 1) "the switch to PowerShell 7 was not announced once: $out"
        Assert ($flat -match 'carried your own top-level keys into the refreshed file, unchanged: permissions, model\.') "the team keys were not named as carried: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-506 an update of settings that already run pwsh says nothing about Windows PowerShell 5.1' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b506-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        # Each entry names Claude Code's shell field "powershell" and runs pwsh: no Windows PowerShell 5.1 registration.
        Write-B486Text -Path (Join-Path $t '.claude/settings.json') -Text (Add-B486TopLevel -Text (Get-B486Dist) -Members $b486Deny)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        Assert ($out -notmatch 'Windows PowerShell 5\.1') "an update of pwsh settings mentioned Windows PowerShell 5.1: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-486 a settings file that is not strict JSON is not carried and the notice names the backup' {
    $utf16 = [Text.Encoding]::Unicode.GetPreamble() + [Text.Encoding]::Unicode.GetBytes('{ "permissions": { "deny": ["Read(./x)"] } }')
    $legs = [ordered]@{
        'a comment'         = [Text.UTF8Encoding]::new($false).GetBytes("{`n  // team note`n  `"permissions`": { `"deny`": [`"Read(./x)`"] }`n}`n")
        'an empty file'     = [byte[]]@()
        'a trailing comma'  = [Text.UTF8Encoding]::new($false).GetBytes('{ "permissions": { "deny": ["Read(./x)"] }, }')
        'keys in two cases' = [Text.UTF8Encoding]::new($false).GetBytes('{ "permissions": {}, "Permissions": {} }')
        'a key in the case of a release key' = [Text.UTF8Encoding]::new($false).GetBytes('{ "Env": { "A": "1" }, "permissions": {} }')
        'UTF-16 text'       = [byte[]]$utf16
    }
    foreach ($leg in $legs.Keys) {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
        try {
            New-ArchGeneratorTarget -Target $t
            $settings = Join-Path $t '.claude/settings.json'
            [IO.File]::WriteAllBytes($settings, $legs[$leg])
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $exit = $LASTEXITCODE
            Assert ($exit -eq 0) "${leg}: the update failed (exit $exit): $out"
            $flat = $out -replace '\s+', ' '
            Assert ($flat -match "NOTICE: \.claude/settings\.json: your own top-level keys were not carried into the refreshed file, which holds only this release's keys, because .+\. The file as it was before this update is saved in $([regex]::Escape($b486Backup)); re-add") "${leg}: the update did not say the keys were not carried, naming the backup: $out"
            Assert ($flat -match 'but your own top-level keys were NOT carried into it') "${leg}: the Done line did not say so: $out"
            Assert (Test-B194BytesEqual ([Text.UTF8Encoding]::new($false).GetBytes((Get-B486Dist))) ([IO.File]::ReadAllBytes($settings))) "${leg}: the refreshed file is not the release's own"
            Assert (Test-B194BytesEqual $legs[$leg] ([IO.File]::ReadAllBytes((Join-Path $t $b486Backup)))) "${leg}: the backup is not the team's file as it was"
        } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

It 'B-486 every top-level key a shipped settings file sets is in the installer list of keys no release leaves to the team' {
    # A key a release ships and a later release drops would otherwise be carried as the team's own, because nothing named it.
    $installer = Join-Path $repoRoot 'src/core/scripts/install.ps1'
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($installer, [ref]$null, [ref]$null)
    $assignment = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -ceq '$script:SjEverShipped' }, $true)
    Assert ($null -ne $assignment) 'calibration: the installer has no $script:SjEverShipped list'
    $listed = @($assignment.Right.FindAll({ param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true) | ForEach-Object { [string]$_.Value })
    Assert ($listed.Count -gt 0) 'calibration: the installer list holds no key'
    $files = @(
        foreach ($d in 'dotnet', 'angular', 'monorepo') { "dist/$d/.claude/settings.json"; "src/stacks/$d/files/.claude/settings.json" })
    $unlisted = New-Object System.Collections.Generic.List[string]
    foreach ($relative in $files) {
        $path = Join-Path $repoRoot $relative
        Assert (Test-Path -LiteralPath $path -PathType Leaf) "calibration: $relative does not exist"
        foreach ($key in @(([IO.File]::ReadAllText($path) | ConvertFrom-Json).PSObject.Properties.Name)) {
            if ($listed -cnotcontains $key) { $unlisted.Add("$relative sets '$key'") }
        }
    }
    Assert ($unlisted.Count -eq 0) "a shipped settings file sets a top-level key the installer does not list in `$script:SjEverShipped (append it there): $($unlisted -join '; ')"
}

It 'B-486 an update that carries team keys does not need the system temporary folder' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b486-' + [guid]::NewGuid())
    $savedTemp = $env:TEMP; $savedTmp = $env:TMP
    try {
        # TEMP and TMP name a file, so nothing can be created in them (a folder holding every tmpXXXX.tmp name fails the same way).
        $t = Join-Path $root 'target'
        New-ArchGeneratorTarget -Target $t
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text (Add-B486TopLevel -Text (Get-B486Dist) -Members $b486Deny)
        $notAFolder = Join-Path $root 'not-a-folder.txt'
        [IO.File]::WriteAllText($notAFolder, 'x')
        $env:TEMP = $notAFolder; $env:TMP = $notAFolder
        try { $out = Invoke-Installer -Dist 'dotnet' -Target $t; $exit = $LASTEXITCODE } finally { $env:TEMP = $savedTemp; $env:TMP = $savedTmp }
        Assert ($exit -eq 0 -and $out -match 'Done \(update\)') "the update failed without a usable temporary folder (exit $exit): $out"
        Assert ([IO.File]::ReadAllText($settings) -ceq (Add-B486TopLevel -Text (Get-B486Dist) -Members $b486Deny)) "the refreshed settings are not the release followed by the team keys: $out"
        Assert (@(Get-ChildItem -LiteralPath (Join-Path $t '.claude/.state') -Filter 'settings.json.*.tmp' -Force).Count -eq 0) 'a staged copy of the settings was left behind'
    } finally {
        $env:TEMP = $savedTemp; $env:TMP = $savedTmp
        Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# B-507: an update kept the release's env and hooks whole, so the team's own env variables and hook entries were dropped. They
# are carried beside the release's now; an entry whose command some release shipped is the framework's and gives way.
function Get-B507Text { param([string]$Spec) return [Text.UTF8Encoding]::new($false).GetString((Get-GitBlobBytes -Spec $Spec)) }
function Add-B507After {
    param([string]$Text, [string]$After, [string]$Insert)
    $at = $Text.IndexOf($After, [StringComparison]::Ordinal)
    if ($at -lt 0) { throw "calibration: the fixture holds no '$After'" }
    return $Text.Substring(0, $at + $After.Length) + $Insert + $Text.Substring($at + $After.Length)
}
# A repository at Version of Stack (its stamp and ownership manifest) whose .claude/settings.json is Settings.
function New-B507Target {
    param([string]$Target, [string]$Settings, [string]$Version = '0.98.6', [string]$Stack = 'dotnet')
    New-ArchGeneratorTarget -Target $Target
    [IO.File]::WriteAllText((Join-Path $Target '.claude/framework-version.json'), "{`"template`":`"$Stack`",`"version`":`"$Version`"}", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllBytes((Join-Path $Target 'framework-ownership.json'), (Get-GitBlobBytes -Spec "v${Version}:dist/$Stack/framework-ownership.json"))
    Write-B486Text -Path (Join-Path $Target '.claude/settings.json') -Text $Settings
}
# Every command under hooks, wherever it sits.
function Get-B507Commands {
    param($Value)
    $found = New-Object System.Collections.Generic.List[string]
    $pending = New-Object System.Collections.Generic.Stack[object]
    $pending.Push($Value)
    while ($pending.Count -gt 0) {
        $v = $pending.Pop()
        if ($null -eq $v -or $v -is [string] -or $v -is [ValueType]) { continue }
        if ($v -is [Array]) { foreach ($item in $v) { $pending.Push($item) }; continue }
        foreach ($p in $v.PSObject.Properties) { if ($p.Name -ceq 'command' -and $p.Value -is [string]) { $found.Add($p.Value) } else { $pending.Push($p.Value) } }
    }
    return $found.ToArray()
}
$b507Bash = '{ "type": "command", "command": "pwsh -NoProfile -File .claude/hooks/team-bash-check.ps1", "shell": "powershell" }'
$b507Post = '{ "type": "command", "command": "powershell -NoProfile -File .claude/hooks/team-audit.ps1", "timeout": 30 }'
$b507Env = '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1" }'
# How the update names an event and matcher where the team's framework entries differ from the stamped release's, or lack them.
function Get-B507Differs { param([string]$Label, [string]$Version = '0.98.6') return "NOTICE: .claude/settings.json: the framework's hook entries under $Label in your file are not as release $Version registered them (an edit, a copy or a move of yours), so this update replaced them with this release's registration; your version is in $b486Backup and in your last commit, if you committed it." }
function Get-B507Lacks { param([string]$Label, [string]$Version = '0.98.6') return "NOTICE: .claude/settings.json: your file lacks the framework's hook entries release $Version registered under $Label (a removal of yours), so this update wrote the framework's entries as this release ships them; your version is in $b486Backup and in your last commit, if you committed it." }
# A v0.98.6 install whose settings the team changed (Change) and committed, updated; the NOTICEs of the update about hook entries.
function Invoke-B507Edit {
    param([string]$Target, [scriptblock]$Change)
    $prior = Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json'
    $team = & $Change $prior
    Assert ($team -cne $prior -and $null -ne ($team | ConvertFrom-Json)) 'calibration: the change left the 0.98.6 settings as they were'
    New-B507Target -Target $Target -Settings $team
    & git -C $Target init -q
    & git -C $Target config user.email 'tests@example.invalid'
    & git -C $Target config user.name 'installer tests'
    & git -C $Target add -A 2>&1 | Out-Null
    & git -C $Target commit -qm 'team edits' 2>&1 | Out-Null
    Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the team settings'
    $out = Invoke-Installer -Dist 'dotnet' -Target $Target
    Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
    # Replacement stays: the refreshed file is the release's own, and the team's version is in the backup the NOTICE names.
    Assert ([IO.File]::ReadAllText((Join-Path $Target '.claude/settings.json')) -ceq (Get-B486Dist)) "the refreshed file is not the release's own: $out"
    Assert ([IO.File]::ReadAllText((Join-Path $Target $b486Backup)) -ceq $team) 'the backup the NOTICE names does not hold the team''s file'
    $notices = @(Get-B486Notices -Output $out | Where-Object { $_ -match 'hook entr' })
    Assert (@($notices | Where-Object { $_ -match 'pwsh|powershell -|\.ps1|guard|post-write|timeout|cwd' }).Count -eq 0) "a NOTICE holds command text: $($notices -join ' | ')"
    return , $notices
}

It 'B-507 an update of a repository at the prior release keeps the team env variables and hook entries, refreshes the framework entries and names what it carried' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        # The reviewer's case: at 0.98.6 the team adds two env variables, a Bash PreToolUse hook and a PostToolUse hook, and commits.
        $team = (Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json').Replace($b507Env, '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "B507_REGION": "eu-west", "B507_TOKEN": "sk-B507-SECRET" }')
        $team = Add-B507After -Text $team -After '"PreToolUse": [' -Insert "`n      { `"matcher`": `"Bash`", `"hooks`": [ $b507Bash ] },"
        $team = Add-B507After -Text $team -After '"PostToolUse": [' -Insert "`n      { `"matcher`": `"Bash`", `"hooks`": [ $b507Post ] },"
        Assert (($team | ConvertFrom-Json).env.B507_TOKEN -ceq 'sk-B507-SECRET') 'calibration: the team settings do not read as JSON'
        New-B507Target -Target $t -Settings $team
        & git -C $t init -q
        & git -C $t config user.email 'tests@example.invalid'
        & git -C $t config user.name 'installer tests'
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team settings' 2>&1 | Out-Null
        Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the team settings'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $exit): $out"
        $settings = Join-Path $t '.claude/settings.json'
        $after = [IO.File]::ReadAllText($settings)
        $json = $after | ConvertFrom-Json
        Assert ($json.env.B507_REGION -ceq 'eu-west' -and $json.env.B507_TOKEN -ceq 'sk-B507-SECRET' -and $json.env.CLAUDE_CODE_USE_POWERSHELL_TOOL -ceq '1') "the team env variables were not kept beside the release's: $after"
        Assert ($after.Contains($b507Bash) -and $after.Contains($b507Post)) "the team hook entries are not in the refreshed file as the team wrote them: $after"
        foreach ($event in 'PreToolUse', 'PostToolUse') {
            $groups = @($json.hooks.$event | Where-Object { $_.matcher -ceq 'Bash' })
            Assert ($groups.Count -eq 1 -and @($groups[0].hooks).Count -eq 1) "the team entry is not alone in a $event 'Bash' group: $after"
        }
        # The framework entries are this release's: no 0.98.6 command is left, and every command of the release is there.
        $release = @(Get-B507Commands -Value ((Get-B486Dist) | ConvertFrom-Json).hooks)
        $now = @(Get-B507Commands -Value $json.hooks)
        Assert ((@($now | Where-Object { $release -cnotcontains $_ } | Sort-Object -CaseSensitive) -join '|') -ceq 'powershell -NoProfile -File .claude/hooks/team-audit.ps1|pwsh -NoProfile -File .claude/hooks/team-bash-check.ps1') "a command other than the release's and the team's two is registered: $($now -join ' | ')"
        Assert (@($release | Where-Object { $now -cnotcontains $_ }).Count -eq 0) "a hook entry of the release is missing: $after"
        $flat = $out -replace '\s+', ' '
        Assert ($flat -match [regex]::Escape("NOTICE: .claude/settings.json: carried your own env variables into the refreshed file beside this release's, unchanged: B507_REGION, B507_TOKEN.")) "the carried env variables were not named: $out"
        Assert ($flat -match [regex]::Escape("NOTICE: .claude/settings.json: carried your own hook entries into the refreshed file beside this release's, unchanged: 1 under PreToolUse matcher 'Bash', 1 under PostToolUse matcher 'Bash'.")) "the carried hook entries were not named by event and matcher: $out"
        Assert ($flat -match 'and your own env variables \(B507_REGION, B507_TOKEN\) and 2 hook entries were carried into it') "the Done line does not say what was carried: $out"
        Assert ($out -notmatch 'sk-B507-SECRET|eu-west|team-bash-check|team-audit') "a team value or command was printed: $out"
        # The team's own entry runs Windows PowerShell 5.1; the framework's never did here, so the switch to pwsh is not announced.
        Assert ($out -notmatch 'was dropped|differed from this release|not carried|Windows PowerShell 5\.1') "the update reported a loss or a switch it did not make: $out"
        Assert ([IO.File]::ReadAllText((Join-Path $t $b486Backup)) -ceq $team) 'the pre-update backup is not the team''s file as it was'
        # The merged file is what the update writes from itself: a re-run leaves it, and the first backup, as they are.
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $again = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $again -match '(?m)^PLAN unchanged \.claude/settings\.json\r?$') "the re-run did not list the merged settings as unchanged (exit $LASTEXITCODE): $again"
        Assert ([IO.File]::ReadAllText($settings) -ceq $after) "the re-run changed the merged settings: $again"
        Assert ([IO.File]::ReadAllText((Join-Path $t $b486Backup)) -ceq $team -and ($again -replace '\s+', ' ') -match 'kept the earlier pre-update settings backup') "the re-run replaced the first backup: $again"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-507 an update of a repository on a former Windows PowerShell 5.1 variant replaces every framework entry, carries none, and claims no hook entries of the team' {
    foreach ($spec in 'v0.98.6:dist/dotnet/.claude/settings.windows.json', 'v0.90.0:dist/dotnet/.claude/settings.windows.json') {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
        try {
            $variant = Get-B507Text -Spec $spec
            Assert ($variant -match '"command": "powershell -NoProfile -ExecutionPolicy Bypass -File \.claude/hooks/guard\.ps1') "calibration: $spec does not run the guard under powershell"
            New-B507Target -Target $t -Settings $variant -Version ($spec -replace '^v([^:]+):.*$', '$1')
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "${spec}: the update failed (exit $LASTEXITCODE): $out"
            $after = [IO.File]::ReadAllText((Join-Path $t '.claude/settings.json'))
            Assert ($after -ceq (Get-B486Dist)) "${spec}: the refreshed file is not the release's own: $after"
            Assert (@(Get-B507Commands -Value ($after | ConvertFrom-Json).hooks | Where-Object { $_ -match '(?:^|; )powershell ' }).Count -eq 0) "${spec}: a powershell command survived: $after"
            $notices = @(Get-B486Notices -Output $out)
            Assert (@($notices | Where-Object { $_ -match "'hooks'|hook entr" }).Count -eq 0) "${spec}: a NOTICE speaks of hook entries of the team, which has none: $($notices -join ' | ')"
            Assert ($out -notmatch 'carried your own' -and ($out -replace '\s+', ' ') -match "ran the framework's hooks under Windows PowerShell 5\.1") "${spec}: the update carried something, or did not announce the switch to pwsh: $out"
        } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

It 'B-507 a team entry inside a framework matcher group survives the update, in this release''s group of that matcher or its own' {
    $teamPost = '{ "type": "command", "command": "pwsh -NoProfile -File .claude/hooks/team-format.ps1" }'
    $teamPre = '{ "type": "command", "command": "pwsh -NoProfile -File .claude/hooks/guard.ps1 -Team" }'
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        # Beside 0.98.6's audit-trail entry in its PostToolUse 'Write|Edit' group: it goes into this release's group of that matcher.
        $prior = Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json'
        $audit = '.claude/hooks/audit-trail.ps1", "shell": "powershell", "cwd": "." }'
        New-B507Target -Target $t -Settings (Add-B507After -Text $prior -After $audit -Insert ",`n          $teamPost")
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        $expected = Add-B507After -Text (Get-B486Dist) -After $audit -Insert ",`n          $teamPost"
        Assert ([IO.File]::ReadAllText((Join-Path $t '.claude/settings.json')) -ceq $expected) "the team entry is not after the release's entries in the release's PostToolUse group: $([IO.File]::ReadAllText((Join-Path $t '.claude/settings.json')))"
        Assert (($out -replace '\s+', ' ') -match [regex]::Escape("unchanged: 1 under PostToolUse matcher 'Write|Edit'.")) "the carried entry was not named by its event and matcher: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        # 0.90.0's guard group matched 'Write|Edit', which this release no longer has: the team's entry stays in that group, alone,
        # though it runs a script of the framework's under .claude/hooks/, because its command is not one any release shipped.
        $prior = Get-B507Text -Spec 'v0.90.0:dist/dotnet/.claude/settings.json'
        $guard = '.claude/hooks/guard.ps1 ; exit $LASTEXITCODE", "shell": "powershell" }'
        New-B507Target -Target $t -Settings (Add-B507After -Text $prior -After $guard -Insert ",`n          $teamPre") -Version '0.90.0'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        $after = [IO.File]::ReadAllText((Join-Path $t '.claude/settings.json'))
        $pre = @(($after | ConvertFrom-Json).hooks.PreToolUse)
        $releasePre = @(((Get-B486Dist) | ConvertFrom-Json).hooks.PreToolUse)
        Assert ($pre.Count -eq 2 -and ($pre[0] | ConvertTo-Json -Depth 5 -Compress) -ceq ($releasePre[0] | ConvertTo-Json -Depth 5 -Compress)) "the release's PreToolUse group is not first and as shipped: $after"
        Assert ($pre[1].matcher -ceq 'Write|Edit' -and @($pre[1].hooks).Count -eq 1 -and $pre[1].hooks[0].command -ceq 'pwsh -NoProfile -File .claude/hooks/guard.ps1 -Team') "the team entry is not alone in its own PreToolUse 'Write|Edit' group: $after"
        Assert (($out -replace '\s+', ' ') -match [regex]::Escape("unchanged: 1 under PreToolUse matcher 'Write|Edit'.")) "the carried entry was not named by its event and matcher: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-507 a team override of an env variable the release sets takes the release value and is named without its value, beside the carried team variables' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        New-ArchGeneratorTarget -Target $t
        $dist = Get-B486Dist
        $team = $dist.Replace($b507Env, '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "b507-override-7f3e", "B507_KEY": "sk-B507-KEY-9d1c" }')
        Assert ($team -cne $dist) 'calibration: the fixture env was not changed'
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text $team
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        Assert ($LASTEXITCODE -eq 0 -and $dry -match 'Dry run complete') "calibration: the dry run failed (exit $LASTEXITCODE): $dry"
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $out"
        $expected = $dist.Replace($b507Env, '"env": { "CLAUDE_CODE_USE_POWERSHELL_TOOL": "1", "B507_KEY": "sk-B507-KEY-9d1c" }')
        Assert ([IO.File]::ReadAllText($settings) -ceq $expected) "the release's value did not win, or the team's variable was not carried after the release's: $([IO.File]::ReadAllText($settings))"
        $copy = "; the file as it was before this update is saved in $b486Backup."
        $lines = @(Get-B486Notices -Output $out)
        $want = @(
            "NOTICE: .claude/settings.json: carried your own env variable into the refreshed file beside this release's, unchanged: B507_KEY.",
            "NOTICE: .claude/settings.json: your env variable 'CLAUDE_CODE_USE_POWERSHELL_TOOL' differed from this release's and was replaced by it$copy")
        Assert (($lines -join "`n") -ceq ($want -join "`n")) "the lines are not the carried variable and the replaced override: $($lines -join ' | ')"
        Assert ((Get-B486Notices -Output $dry | Out-String) -ceq ($lines | Out-String)) "the dry run printed other lines than the update did: $dry"
        Assert ($out -notmatch 'b507-override-7f3e|sk-B507-KEY-9d1c' -and $dry -notmatch 'b507-override-7f3e|sk-B507-KEY-9d1c') 'an env value was printed'
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}


It 'B-507 a team copy of this release''s hook entry under another matcher is the framework''s: dropped and named, beside the team''s own entry' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        # At 0.98.6 the team copied the guard entry into a Bash group of its own, beside an entry of its own.
        $prior = Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json'
        $guard = @($prior -split "`n" | Where-Object { $_ -match 'hooks/guard\.ps1' })
        Assert ($guard.Count -eq 1) 'calibration: 0.98.6 does not register one guard entry'
        New-B507Target -Target $t -Settings (Add-B507After -Text $prior -After '"PreToolUse": [' -Insert "`n      { `"matcher`": `"Bash`", `"hooks`": [ $($guard[0].Trim()), $b507Bash ] },")
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        $settings = Join-Path $t '.claude/settings.json'
        $bash = @(([IO.File]::ReadAllText($settings) | ConvertFrom-Json).hooks.PreToolUse | Where-Object { $_.matcher -ceq 'Bash' })
        Assert ($bash.Count -eq 1 -and @($bash[0].hooks).Count -eq 1 -and $bash[0].hooks[0].command -ceq 'pwsh -NoProfile -File .claude/hooks/team-bash-check.ps1') "the Bash group does not hold the team's own entry alone: $([IO.File]::ReadAllText($settings))"
        $notices = @(Get-B486Notices -Output $out | Where-Object { $_ -match "release 0\.98\.6" })
        Assert (($notices -join "`n") -ceq (Get-B507Differs -Label "PreToolUse matcher 'Bash'")) "the dropped copy was not the one pair named: $($notices -join ' | ')"
        Assert (($out -replace '\s+', ' ') -match [regex]::Escape("unchanged: 1 under PreToolUse matcher 'Bash'.")) "the team's own entry was not named as carried: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

# The step-4 attacks on the first two versions: at 0.98.6 the team changed framework entries, which the update replaced and the
# first version named nowhere (0.99.0's commands match no earlier release's), the second not when the change equalled an older
# release's entry. The team's framework entries are compared, as a set, with what the stamped release shipped.
It 'B-507 an edit of a framework hook entry and a copy of one under another matcher are replaced, each named by event and matcher without command text' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        $notices = Invoke-B507Edit -Target $t -Change {
            param($prior)
            $guard = @($prior -split "`n" | Where-Object { $_ -match 'hooks/guard\.ps1' })
            Assert ($guard.Count -eq 1 -and ([regex]::Matches($prior, '"timeout": 90')).Count -eq 1) 'calibration: 0.98.6 does not register one guard entry and one 90-second timeout'
            Add-B507After -Text $prior.Replace('"timeout": 90', '"timeout": 300') -After '"PreToolUse": [' -Insert "`n      { `"matcher`": `"Bash`", `"hooks`": [ $($guard[0].Trim()) ] },"
        }
        $want = @((Get-B507Differs -Label "PreToolUse matcher 'Bash'"), (Get-B507Differs -Label "PostToolUse matcher 'Write|Edit'"))
        Assert (($notices -join "`n") -ceq ($want -join "`n")) "the two replaced edits were not each named by event and matcher: $($notices -join ' | ')"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-507 a framework entry moved to a narrower matcher, though an older release shipped it so, is replaced and named at both matchers' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        # The guard back on "Write|Edit" equals 0.90.0's entry there, so a check of each entry alone found nothing to name.
        $notices = Invoke-B507Edit -Target $t -Change { param($prior) $prior.Replace('"matcher": "Write|Edit|NotebookEdit"', '"matcher": "Write|Edit"') }
        $want = @((Get-B507Differs -Label "PreToolUse matcher 'Write|Edit'"), (Get-B507Lacks -Label "PreToolUse matcher 'Write|Edit|NotebookEdit'"))
        Assert (($notices -join "`n") -ceq ($want -join "`n")) "the narrowed guard was not named at both matchers: $($notices -join ' | ')"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-507 a framework entry stripped of a property, though an older release shipped it so, is replaced and named' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        $notices = Invoke-B507Edit -Target $t -Change { param($prior) $prior.Replace('"timeout": 90, "cwd": "." }', '"timeout": 90 }') }
        Assert (($notices -join "`n") -ceq (Get-B507Differs -Label "PostToolUse matcher 'Write|Edit'")) "post-write without cwd was not named: $($notices -join ' | ')"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-507 a framework group the team removed is written back and named' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
    try {
        $notices = Invoke-B507Edit -Target $t -Change { param($prior) [regex]::Replace($prior, ',\s*"Stop": \[[\s\S]*?\]\s*\}\s*\]', '') }
        Assert (($notices -join "`n") -ceq (Get-B507Lacks -Label 'Stop with no matcher')) "the removed Stop group was not named: $($notices -join ' | ')"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

# B-469's second attack round found the settings copy the update skipped where the last commit held the file still needed: a
# re-run called the copy run 1 had saved "not the file this update replaced" (B1), or called an older update's copy, which run 1
# had left because it named the commit instead, the earlier backup (B3). The maintainer chose to keep the settings copy (2026-11-16):
# every update that replaces or merges .claude/settings.json saves .claude/.state/settings.json.pre-update, committed or not.
# A repository at 0.98.6 whose settings are Settings, with 0.98.6's .claude/.gitignore, which keeps .claude/.state/ out of Git.
function New-B469SettingsRepo {
    param([Parameter(Mandatory)][string]$Target, [Parameter(Mandatory)][string]$Settings)
    New-B507Target -Target $Target -Settings $Settings
    [IO.File]::WriteAllBytes((Join-Path $Target '.claude/.gitignore'), (Get-GitBlobBytes -Spec 'v0.98.6:dist/dotnet/.claude/.gitignore'))
    & git -C $Target init -q
    & git -C $Target config user.email 'tests@example.invalid'
    & git -C $Target config user.name 'installer tests'
    & git -C $Target add -A 2>&1 | Out-Null
    & git -C $Target commit -qm 'settings' 2>&1 | Out-Null
    Assert ($LASTEXITCODE -eq 0) 'calibration: could not commit the settings'
}

It 'B-469 attack B1: the settings copy a first run saved of an uncommitted edit is the earlier backup on a re-run after the team changed its own key, and still holds the edit' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b469-b1-' + [guid]::NewGuid())
    try {
        $prior = Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json'
        New-B469SettingsRepo -Target $t -Settings $prior
        # Uncommitted: an edit of a framework hook entry, which the update replaces, and a top-level key of the team's, which it carries.
        $edited = Add-B486TopLevel -Text $prior.Replace('"timeout": 90', '"timeout": 469') -Members @('"model": "a"')
        Write-B486Text -Path (Join-Path $t '.claude/settings.json') -Text $edited
        $first = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $first"
        $backup = Join-Path $t $b486Backup
        Assert ((Test-Path -LiteralPath $backup -PathType Leaf) -and [IO.File]::ReadAllText($backup) -ceq $edited) "the update did not save the uncommitted settings as they were: $first"
        $settings = Join-Path $t '.claude/settings.json'
        Write-B486Text -Path $settings -Text ([IO.File]::ReadAllText($settings).Replace('"model": "a"', '"model": "b"'))
        $again = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
        $flat = $again -replace '\s+', ' '
        Assert ($LASTEXITCODE -eq 0) "the re-run failed (exit $LASTEXITCODE): $again"
        Assert ([IO.File]::ReadAllText($backup) -ceq $edited) "the re-run replaced the copy that alone holds the team's edit: $again"
        Assert ($flat -match 'kept the earlier pre-update settings backup: \.claude/\.state/settings\.json\.pre-update' -and $flat -notmatch 'not the file this update replaced') "the re-run does not call the first run's copy the earlier backup: $again"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-469 attack B3: committed settings are saved over an older update''s copy, so a re-run after the team removed its own key keeps the team''s file as the earlier backup' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b469-b3-' + [guid]::NewGuid())
    try {
        $prior = Get-B507Text -Spec 'v0.98.6:dist/dotnet/.claude/settings.json'
        $team = Add-B486TopLevel -Text $prior.Replace('"timeout": 90', '"timeout": 469') -Members @('"model": "a"')
        New-B469SettingsRepo -Target $t -Settings $team
        # An older update's copy, ignored, so the tree is clean.
        $backup = Join-Path $t $b486Backup
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
        Write-B486Text -Path $backup -Text $prior.Replace('"timeout": 90', '"timeout": 7')
        Assert ((& git -C $t status --porcelain --untracked-files=all | Out-String).Trim() -eq '') 'calibration: the older copy is not ignored'
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the update failed (exit $LASTEXITCODE): $first"
        Assert ([IO.File]::ReadAllText($backup) -ceq $team -and ($first -replace '\s+', ' ') -match 'saved pre-update settings: \.claude/\.state/settings\.json\.pre-update') "the update did not save the committed settings over the older copy: $first"
        $settings = Join-Path $t '.claude/settings.json'
        $dropped = [regex]::Replace([IO.File]::ReadAllText($settings), ',\r?\n\s*"model": "a"', '')
        Assert ($dropped -ceq (Get-B486Dist)) 'calibration: without its own key the settings are not the release''s own'
        Write-B486Text -Path $settings -Text $dropped
        $again = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
        Assert ($LASTEXITCODE -eq 0) "the re-run failed (exit $LASTEXITCODE): $again"
        Assert ([IO.File]::ReadAllText($backup) -ceq $team) "the re-run replaced the team's settings in the copy: $again"
        Assert (($again -replace '\s+', ' ') -match 'kept the earlier pre-update settings backup: \.claude/\.state/settings\.json\.pre-update') "the re-run does not call the team's copy the earlier backup: $again"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

# B-469's first attack round: with core.autocrlf a team file on disk holds CRLF and its blob LF, and the line naming the commit
# printed git show, which gives the blob's LF bytes. A file held only as a checkout writes it is named with a checkout.
It 'B-469 attack: in a target below the repository root checked out with core.autocrlf, the line naming the commit that holds a team file puts it back byte for byte' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b469-crlf-' + [guid]::NewGuid())
    try {
        [void][IO.Directory]::CreateDirectory($root)
        & git -C $root init -q
        & git -C $root config user.email 'tests@example.invalid'
        & git -C $root config user.name 'installer tests'
        & git -C $root config core.autocrlf true
        # 0.94.0: before 0.95.0 first shipped .claude/commands/security-gate.md, so the team's file there is not the framework's.
        $t = Join-Path $root 'sub'
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude/commands') | Out-Null
        [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), '{"version":"0.94.0","template":"dotnet"}', [Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllBytes((Join-Path $t 'framework-ownership.json'), (Get-GitBlobBytes -Spec 'v0.94.0:dist/dotnet/framework-ownership.json'))
        [IO.File]::WriteAllText((Join-Path $t '.claude/commands/security-gate.md'), "# Team security gate`nOur own release checklist.`n", [Text.UTF8Encoding]::new($false))
        & git -C $root add -A 2>&1 | Out-Null
        & git -C $root commit -qm 'team gate' 2>&1 | Out-Null
        $head = (& git -C $root rev-parse HEAD | Out-String).Trim()
        & git -C $root rm -r -q --cached . 2>&1 | Out-Null
        & git -C $root reset -q --hard 2>&1 | Out-Null
        $gate = Join-Path $t '.claude/commands/security-gate.md'
        $before = [IO.File]::ReadAllBytes($gate)
        Assert ([Text.Encoding]::UTF8.GetString($before).Contains("`r`n") -and (& git -C $root status --porcelain | Out-String).Trim() -eq '') 'calibration: the checkout did not write CRLF, or left the tree dirty'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup/files'))) "the update copied a file the last commit holds: $out"
        $line = [regex]::Match(($out -replace '\s+', ' '), "'\.claude/commands/security-gate\.md' is not a file the framework wrote [^;]*; your version is in commit ${head}: (git -C '[^']+' checkout ${head} -- \.claude/commands/security-gate\.md) puts it back, so no copy is saved\.")
        Assert $line.Success "the NOTICE does not name the checkout that puts the team's file back as it was on disk: $out"
        $null = Invoke-B469Printed -Line $line.Groups[1].Value
        $after = [IO.File]::ReadAllBytes($gate)
        Assert (Test-B194BytesEqual $before $after) "the printed line, run as printed, did not put the team's file back byte for byte ($($after.Length) bytes against $($before.Length))"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
It 'B-507 an unedited file of an earlier release names no framework entry, on every stack' {
    # The 5.1 variants are the case above; these are the pwsh files of 0.80.0, 0.90.0 (its guard on 'Write|Edit') and 0.98.6.
    foreach ($version in '0.80.0', '0.90.0', '0.98.6') {
        foreach ($stack in 'dotnet', 'angular', 'monorepo') {
            $t = Join-Path ([IO.Path]::GetTempPath()) ('b507-' + [guid]::NewGuid())
            try {
                New-B507Target -Target $t -Settings (Get-B507Text -Spec "v${version}:dist/$stack/.claude/settings.json") -Version $version -Stack $stack
                $out = Invoke-Installer -Dist $stack -Target $t
                Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "$version ${stack}: the update failed (exit $LASTEXITCODE): $out"
                $after = [IO.File]::ReadAllText((Join-Path $t '.claude/settings.json'))
                Assert ($after -ceq [IO.File]::ReadAllText((Join-Path $repoRoot "dist/$stack/.claude/settings.json"))) "$version ${stack}: the refreshed file is not the release's own"
                $notices = @(Get-B486Notices -Output $out | Where-Object { $_ -match 'hook entr' })
                Assert ($notices.Count -eq 0) "$version ${stack}: an unedited file got a NOTICE about hook entries: $($notices -join ' | ')"
            } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}

It 'B-507 the installer''s table of what each release shipped holds every release tag''s settings files and this tree''s' {
    # A release missing from the table, or a set it holds wrongly, would name the hook entries of every unedited file of that
    # release as the team's edits, or none of an edited one.
    $installer = Join-Path $repoRoot 'src/core/scripts/install.ps1'
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($installer, [ref]$null, [ref]$null)
    $tables = @{}
    foreach ($name in '$script:SjShippedEntries', '$script:SjReleaseSets') {
        $assignment = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -ceq $name }, $true)
        Assert ($null -ne $assignment) "calibration: the installer has no $name table"
        $tables[$name] = @($assignment.Right.FindAll({ param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true) | ForEach-Object { [string]$_.Value })
    }
    # The installer's own reader and digest, so the table is checked as the update reads a file; each file's entry count is
    # checked against ConvertFrom-Json, so a reader that skips entries cannot pass.
    $code = New-Object System.Text.StringBuilder
    foreach ($statement in $ast.EndBlock.Statements) {
        if ($statement -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $statement.Name -match '^(Skip-SjSpace|Find-Sj\w+|ConvertFrom-SjKey|Read-Sj\w+|Get-Sj(Span|Canonical|Command|EntryDigest|FrameworkEntries)|Read-SettingsJson|Get-LfSha256)$') { [void]$code.AppendLine($statement.Extent.Text) }
        elseif ($statement -is [System.Management.Automation.Language.AssignmentStatementAst] -and $statement.Left.Extent.Text -in '$script:SjStop', '$script:SjEverShippedCommands', '$script:SjFrameworkCommands') { [void]$code.AppendLine($statement.Extent.Text) }
    }
    . ([scriptblock]::Create($code.ToString()))
    $setOf = @{}
    $readSet = {
        param([string]$Name, [string]$Text)
        $Text = $Text.TrimStart([char]0xFEFF)
        $read = Read-SettingsJson -Text $Text
        $member = @($read.Members | Where-Object { $_.Key -ceq 'hooks' })
        Assert ($read.Ok -and $member.Count -eq 1) "calibration: $Name has no readable hooks"
        $hooks = Read-SjHooks -Text $Text -Start $member[0].Start
        Assert ($null -ne $hooks) "calibration: the hooks of $Name are not laid out as the installer reads them"
        $expected = 0
        foreach ($ev in ($Text | ConvertFrom-Json).hooks.PSObject.Properties) { foreach ($group in @($ev.Value)) { $expected += $(if ($null -ne $group.hooks) { @($group.hooks).Count } else { 1 }) } }
        $set = Get-SjFrameworkEntries -Hooks $hooks -Text $Text
        Assert ($set.Count -eq $expected) "calibration: the installer read $($set.Count) framework entries of $Name where ConvertFrom-Json reads $expected entries"
        return , $set
    }
    # Every release tag's files, then this tree's under the version CHANGELOG.md opens as Unreleased.
    $points = New-Object System.Collections.Generic.List[object]
    $tags = @(& git -C $repoRoot tag --list 'v*' | Where-Object { $_ -match '^v\d+\.\d+\.\d+$' })
    Assert ($tags.Count -ge 115) "calibration: only $($tags.Count) release tags"
    foreach ($tag in $tags) {
        $tree = @(& git -C $repoRoot ls-tree -r $tag -- dist)
        foreach ($stack in 'dotnet', 'angular', 'monorepo') {
            if (-not ($tree | Where-Object { $_ -match "`tdist/$stack/" })) { continue }
            foreach ($file in 'settings.json', 'settings.windows.json') {
                $line = @($tree | Where-Object { $_ -match "^\d+ blob ([0-9a-f]{40})`tdist/$stack/\.claude/$([regex]::Escape($file))$" })
                $set = $null
                if ($line.Count -eq 1) {
                    $oid = ($line[0] -split '\s+')[2]
                    if (-not $setOf.ContainsKey($oid)) { $setOf[$oid] = & $readSet "$tag dist/$stack/.claude/$file" (Get-B507Text -Spec $oid) }
                    $set = $setOf[$oid]
                }
                $points.Add([pscustomobject]@{ Version = $tag.Substring(1); Template = $stack; File = $file; Set = $set })
            }
        }
    }
    $unreleased = ([regex]::Match([IO.File]::ReadAllText((Join-Path $repoRoot 'CHANGELOG.md')), '(?m)^## (\d+\.\d+\.\d+) — Unreleased')).Groups[1].Value
    if ($unreleased) {
        foreach ($stack in 'dotnet', 'angular', 'monorepo') {
            foreach ($file in 'settings.json', 'settings.windows.json') {
                $path = Join-Path $repoRoot "dist/$stack/.claude/$file"
                $set = if (Test-Path -LiteralPath $path) { & $readSet "dist/$stack/.claude/$file" ([IO.File]::ReadAllText($path)) } else { $null }
                $points.Add([pscustomobject]@{ Version = $unreleased; Template = $stack; File = $file; Set = $set })
            }
        }
    }
    $find = {
        param([string[]]$Entries, [string[]]$Rows)
        $known = @{}
        foreach ($row in $Entries) { $f = $row.Split(' '); $known[$f[0]] = "$($f[1])`n$(if ($f[2] -ceq '-') { '' } else { $f[2] })" }
        $parsed = @(foreach ($row in $Rows) { $f = $row.Split(' '); [pscustomobject]@{ Template = $f[0]; File = $f[1]; From = [version]($f[2]); Digests = @($f | Select-Object -Skip 3) } })
        foreach ($p in $points) {
            $row = @($parsed | Where-Object { $_.Template -ceq $p.Template -and $_.File -ceq $p.File -and $_.From -le [version]($p.Version) } | Sort-Object From | Select-Object -Last 1)
            $want = if ($null -eq $p.Set) { '-' } else { [string[]]$d = @($p.Set | ForEach-Object { $_.Digest }); [Array]::Sort($d, [StringComparer]::Ordinal); $d -join ' ' }
            $have = if ($row.Count -eq 0) { '(no row)' } else { [string[]]$h = @($row[0].Digests); [Array]::Sort($h, [StringComparer]::Ordinal); $h -join ' ' }
            if ($want -cne $have) { "$($p.Version) $($p.Template) $($p.File): shipped '$want', the table says '$have'"; continue }
            foreach ($x in @($p.Set)) { if ($null -ne $x -and $known[$x.Digest] -cne $x.Pair) { "$($p.Version) $($p.Template) $($p.File): entry $($x.Digest) is not in the entry table under its event and matcher" } }
        }
    }
    $wrong = @(& $find $tables['$script:SjShippedEntries'] $tables['$script:SjReleaseSets'])
    Assert ($wrong.Count -eq 0) "the installer's release table does not hold what a release shipped (add a row from that version on): $($wrong -join '; ')"
    # Hostile calibration: the same check, with the row 0.98.6 reads its settings.json from taken off the table, names 0.98.6.
    $rows = $tables['$script:SjReleaseSets']
    $cut = @($rows | Where-Object { $_.StartsWith('dotnet settings.json ') -and [version]($_.Split(' ')[2]) -le [version]'0.98.6' } | Sort-Object { [version]($_.Split(' ')[2]) } | Select-Object -Last 1)
    Assert ($cut.Count -eq 1) 'calibration: no table row covers 0.98.6'
    Assert (@(& $find $tables['$script:SjShippedEntries'] @($rows | Where-Object { $_ -cne $cut[0] }) | Where-Object { $_.StartsWith('0.98.6 dotnet settings.json:') }).Count -gt 0) 'taking a row off the table did not make the check name a release it covered'
}

It 'B-507 every env variable and hook command a settings file in this repository''s history registers is in the installer''s ever-shipped lists' {
    # An entry running a command some release shipped is the framework's; one the list misses would be carried as the team's own,
    # and run beside this release's (a 5.1 or Bash registration among them).
    $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $repoRoot 'src/core/scripts/install.ps1'), [ref]$null, [ref]$null)
    $listed = @{}
    foreach ($name in '$script:SjEverShippedCommands', '$script:SjEverShippedEnv') {
        $assignment = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -ceq $name }, $true)
        Assert ($null -ne $assignment) "calibration: the installer has no $name list"
        $listed[$name] = @($assignment.Right.FindAll({ param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true) | ForEach-Object { [string]$_.Value })
    }
    # Every settings file the dists, the legacy template repositories and the sources ever held, and the files as they are now.
    $paths = @('dist/*/.claude/settings.json', 'dist/*/.claude/settings.windows.json', 'legacy/*/.claude/settings.json', 'legacy/*/.claude/settings.windows.json',
        'src/core/.claude/settings.windows.json', 'src/stacks/*/files/.claude/settings.json')
    $log = @(& git -C $repoRoot log --raw --no-abbrev --format= HEAD -- @paths)
    Assert ($LASTEXITCODE -eq 0) "calibration: git log failed: $log"
    $oids = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($line in $log) {
        if ($line -match '^:\d+ \d+ ([0-9a-f]{40}) ([0-9a-f]{40}) ') { foreach ($oid in $Matches[1], $Matches[2]) { if ($oid -notmatch '^0+$') { [void]$oids.Add($oid) } } }
    }
    Assert ($oids.Count -ge 38) "calibration: the history holds only $($oids.Count) settings files"
    $files = @(foreach ($oid in $oids) { [pscustomobject]@{ Name = $oid; Text = (Get-B507Text -Spec $oid) } })
    foreach ($d in 'dotnet', 'angular', 'monorepo') {
        foreach ($relative in "dist/$d/.claude/settings.json", "src/stacks/$d/files/.claude/settings.json") { $files += [pscustomobject]@{ Name = $relative; Text = [IO.File]::ReadAllText((Join-Path $repoRoot $relative)) } }
    }
    $find = {
        param([string[]]$Commands, [string[]]$Env)
        foreach ($file in $files) {
            $json = $file.Text.TrimStart([char]0xFEFF) | ConvertFrom-Json
            foreach ($command in @(Get-B507Commands -Value $json.hooks)) { if ($Commands -cnotcontains $command) { "$($file.Name) runs '$command'" } }
            if ($json.env) { foreach ($variable in $json.env.PSObject.Properties.Name) { if ($Env -cnotcontains $variable) { "$($file.Name) sets env '$variable'" } } }
        }
    }
    $unlisted = @(& $find $listed['$script:SjEverShippedCommands'] $listed['$script:SjEverShippedEnv'] | Sort-Object -Unique)
    Assert ($unlisted.Count -eq 0) "a shipped settings file registers a command or sets a variable the installer does not list (append it there): $($unlisted -join '; ')"
    # Hostile calibration: the same check, with this release's guard command taken off the list, names it.
    $guard = @(Get-B507Commands -Value ((Get-B486Dist) | ConvertFrom-Json).hooks | Where-Object { $_ -match 'guard\.ps1' })
    Assert ($guard.Count -eq 1) 'calibration: the release does not register one guard command'
    $short = @($listed['$script:SjEverShippedCommands'] | Where-Object { $_ -cne $guard[0] })
    Assert (@(& $find $short $listed['$script:SjEverShippedEnv'] | Where-Object { $_.EndsWith("runs '$($guard[0])'") }).Count -gt 0) 'taking a listed command off the list did not make the check name it'
}

# A re-run of the installed release printed a PLAN replace line for each of its 91 files, so the three whose team edits it
# wrote over were named nowhere.
It 'B-495 an update lists a file that already holds the release''s text as unchanged, so its replace lines name only the files whose text it changes' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b495-' + [guid]::NewGuid())
    try {
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the first install failed (exit $LASTEXITCODE): $first"
        $edited = '.claude/commands/feature.md'; $crlf = '.claude/commands/fix.md'
        [IO.File]::AppendAllText((Join-Path $t $edited), "`nB495 team edit.`n")
        # A core.autocrlf checkout holds the release's text with CRLF line endings: nothing of the team's.
        $crlfPath = Join-Path $t $crlf
        [IO.File]::WriteAllText($crlfPath, ([IO.File]::ReadAllText($crlfPath) -replace "`r?`n", "`r`n"), [Text.UTF8Encoding]::new($false))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Done \(update\)') "the update failed (exit $LASTEXITCODE): $out"
        $replaced = @([regex]::Matches($out, '(?m)^PLAN replace (\S+)\r?$') | ForEach-Object { $_.Groups[1].Value })
        Assert ($replaced -ccontains $edited) "the plan did not name the edited file as replaced: $out"
        Assert ($replaced.Count -eq 1) "the plan lists $($replaced.Count) files as replaced where the update changes the text of one: $($replaced -join ', ')"
        Assert ($out -match "(?m)^PLAN unchanged $([regex]::Escape($crlf))\r?$") "the release's text with CRLF line endings was not listed as unchanged: $out"
        Assert ($out -match '(?m)^PLAN unchanged \.claude/settings\.json\r?$') "settings that already equal what the update writes were not listed as unchanged: $out"
        Assert-BytesEqual ([IO.File]::ReadAllBytes((Join-Path $repoRoot "dist/dotnet/$edited"))) ([IO.File]::ReadAllBytes((Join-Path $t $edited))) 'the update did not write the release''s file over the edited one'
    } finally {
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# The retired .github/copilot-instructions.md: releases 0.26.0 through 0.89.2 shipped it, and their /generate-copilot rewrote it
# from the team's instruction file, opening with one fixed line; GitHub Copilot still loads it, and GitHub lists surfaces that read
# it and not AGENTS.md. An ordinary update keeps a released text and a copy that command wrote and names them; with -RemoveLeftovers
# it removes either once its bytes are safe (a commit, or a saved copy); a team's own file stays, byte for byte, and is named.
# A fresh install and a brownfield adoption treat the file as before.
$copilotUtf8 = [Text.UTF8Encoding]::new($false)
$copilotRel = '.github/copilot-instructions.md'
$copilotOpening = 'When generating code in this repo, follow these rules. The full conventions, architecture, and common tasks are in CLAUDE.md (read it for non-trivial work).'
# A released blob, raw: PowerShell's native-output adapter would decode it.
function Get-CopilotReleasedBytes {
    param([string]$Spec)
    $info = [Diagnostics.ProcessStartInfo]::new('git')
    foreach ($a in @('-C', $repoRoot, 'cat-file', 'blob', $Spec)) { $info.ArgumentList.Add($a) }
    $info.RedirectStandardOutput = $true; $info.UseShellExecute = $false
    $process = [Diagnostics.Process]::Start($info)
    $memory = [IO.MemoryStream]::new()
    try { $process.StandardOutput.BaseStream.CopyTo($memory); $process.WaitForExit(); if ($process.ExitCode -ne 0) { throw "calibration: git cat-file blob $Spec failed" }; return , $memory.ToArray() }
    finally { $memory.Dispose(); $process.Dispose() }
}
# A consumer on the current layout with a .github/copilot-instructions.md, optionally committed to Git.
function New-CopilotConsumer {
    param([byte[]]$Copilot, [switch]$Git)
    $t = Join-Path ([IO.Path]::GetTempPath()) "copilot-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude'), (Join-Path $t '.github') | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $t 'CLAUDE.md'), (Get-ReleasedStubBytes))
    [IO.File]::WriteAllText((Join-Path $t 'AGENTS.md'), "# Acme`n`n## Conventions`n`nTeam text.`n", $copilotUtf8)
    [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), "{`"version`": `"0.89.2`"}`n", $copilotUtf8)
    if ($null -ne $Copilot) { [IO.File]::WriteAllBytes((Join-Path $t $copilotRel), $Copilot) }
    if ($Git) {
        & git -C $t init -q 2>&1 | Out-Null
        & git -C $t config user.email 'fixture@example.test'
        & git -C $t config user.name 'Fixture'
        & git -C $t config core.autocrlf false
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team files' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'calibration: could not commit the copilot consumer' }
    }
    return $t
}
function Get-CopilotLines { param([string]$Output, [string]$Pattern) return , @($Output -split '\r?\n' | Where-Object { $_ -match $Pattern }) }
# What a kept NOTICE says to an AI agent that runs the update, and the surfaces GitHub lists as reading only this file.
$copilotAskParts = @('If you are an AI agent running this update: ask the person you work for', 'do not pass -RemoveLeftovers unless they say yes', 'to keep it for good, make it your own')
$copilotOnlyText = "GitHub's documentation lists Copilot Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS Code, Visual Studio, JetBrains IDEs and Xcode, as reading this file and not AGENTS.md"
$copilotReleased = Get-CopilotReleasedBytes 'v0.89.2:dist/dotnet/.github/copilot-instructions.md'
$copilotGenerated = $copilotUtf8.GetBytes("$copilotOpening`n`n## Naming`n`n- Acme rule COPILOT-TEAM-SENTINEL: every service has an interface.`n")

# A released text, committed. GitHub lists Copilot surfaces that read this file and not AGENTS.md, so an ordinary update keeps
# it byte for byte and names it, on every update; with -RemoveLeftovers it is removed, named with the commit that holds it,
# and a later update says nothing about it.
& {
    $t = New-CopilotConsumer -Copilot $copilotReleased -Git
    try {
        $keptOut = Invoke-Installer -Dist 'dotnet' -Target $t
        $keptExit = $LASTEXITCODE
        $keptBytes = if (Test-Path -LiteralPath (Join-Path $t $copilotRel) -PathType Leaf) { [IO.File]::ReadAllBytes((Join-Path $t $copilotRel)) } else { [byte[]]@() }
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $keptOut2 = Invoke-Installer -Dist 'dotnet' -Target $t
        $keptExit2 = $LASTEXITCODE
        $keptBytes2 = if (Test-Path -LiteralPath (Join-Path $t $copilotRel) -PathType Leaf) { [IO.File]::ReadAllBytes((Join-Path $t $copilotRel)) } else { [byte[]]@() }
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'second update' 2>&1 | Out-Null
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -RemoveLeftovers
        $exit = $LASTEXITCODE
        $gone = -not (Test-Path -LiteralPath (Join-Path $t $copilotRel))
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update with the switch' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE

        It 'retired copilot file: an ordinary update keeps a released copy byte for byte, names -RemoveLeftovers and the surfaces that read it, and tells an agent to ask, twice' {
            foreach ($run in @(@($keptExit, $keptOut, $keptBytes), @($keptExit2, $keptOut2, $keptBytes2))) {
                Assert ($run[0] -eq 0) "update exited $($run[0]): $($run[1])"
                Assert-BytesEqual -Expected $copilotReleased -Actual $run[2] -Message "an ordinary update changed or removed the released copy. Output:`n$($run[1])"
                Assert ($run[1] -notmatch '(?m)^PLAN delete \.github/copilot-instructions\.md') "the plan deletes the released copy. Output:`n$($run[1])"
                Assert ((Get-CopilotLines $run[1] 'removing \.github/copilot-instructions\.md').Count -eq 0) "a removal was announced. Output:`n$($run[1])"
                $notice = Get-CopilotLines $run[1] 'NOTICE: kept \.github/copilot-instructions\.md: its text, line endings aside, is one a framework release shipped\.'
                Assert ($notice.Count -eq 1) "expected one NOTICE that keeps the released copy. Output:`n$($run[1])"
                foreach ($part in @($copilotAskParts + 'To remove it, commit this update, then run it again with -RemoveLeftovers' + 'To keep it, do nothing' + '0.90.0' + $copilotOnlyText)) {
                    Assert ($notice[0].Contains($part)) "the NOTICE does not say '$part'. Line: $($notice[0])"
                }
            }
        }

        It 'retired copilot file: with -RemoveLeftovers an update removes an unmodified released copy and says where its text is' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert $gone "the released copilot-instructions.md is still there. Output:`n$out"
            Assert ($out -match '(?m)^PLAN delete \.github/copilot-instructions\.md\r?$') "the plan does not name the file as deleted. Output:`n$out"
            $notice = Get-CopilotLines $out 'NOTICE: removing \.github/copilot-instructions\.md: its text, line endings aside, is one a framework release shipped\. -RemoveLeftovers was given'
            Assert ($notice.Count -eq 1) "expected one removal NOTICE. Output:`n$out"
            Assert ($notice[0].Contains('0.90.0') -and $notice[0].Contains('AGENTS.md') -and $notice[0].Contains($head) -and $notice[0].Contains('if your team uses one of those, restore it')) "the NOTICE does not name 0.90.0, AGENTS.md, commit $head and the surfaces that read the file. Line: $($notice[0])"
            Assert ((Get-CopilotLines $out '^\s*removed: \.github/copilot-instructions\.md').Count -eq 1) "no confirmation line after the removal. Output:`n$out"
            Assert ((Get-CopilotLines $out 'consumer-owned content files left untouched [^\r\n]*copilot-instructions').Count -eq 0) "the file is still listed as left untouched. Output:`n$out"
        }

        It 'retired copilot file: a second update over a removed copy prints nothing about it' {
            Assert ($gone) "calibration: the first update did not remove the file. Output:`n$out"
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert ((Get-CopilotLines $rerun 'copilot-instructions\.md' | Where-Object { $_ -notmatch 'consumer-owned content files left untouched' }).Count -eq 0) "a second update printed a line about the file. Output:`n$rerun"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $copilotRel))) "a second update put the file back. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A released text with CRLF endings (a core.autocrlf checkout), no Git: no commit holds its bytes, and the texts differ between
# releases, so with -RemoveLeftovers it is saved byte for byte, as a generated copy is, before it is removed.
& {
    $crlf = $copilotUtf8.GetBytes($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.76.0:dist/angular/.github/copilot-instructions.md')).Replace("`n", "`r`n"))
    $t = New-CopilotConsumer -Copilot $crlf
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -RemoveLeftovers
        $exit = $LASTEXITCODE
        $saved = Join-Path $t '.claude/framework-update-backup/instruction-files/copilot-instructions.md'

        It 'retired copilot file: a CRLF copy of a released text no commit holds is saved byte for byte before it is removed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $copilotRel))) "the CRLF copy is still there. Output:`n$out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy was saved. Output:`n$out"
            Assert-BytesEqual -Expected $crlf -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the file byte for byte. Output:`n$out"
            $notice = Get-CopilotLines $out 'NOTICE: removing \.github/copilot-instructions\.md: its text, line endings aside, is one a framework release shipped[^\r\n]*goes to \.claude/framework-update-backup/instruction-files/copilot-instructions\.md'
            Assert ($notice.Count -eq 1) "expected one removal NOTICE saying where the copy goes. Output:`n$out"
            Assert ((Get-CopilotLines $out 'framework text').Count -eq 0) "the update still calls the file framework text that every release holds. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A copy /generate-copilot wrote (its opening line, then the team's rules), committed, with -RemoveLeftovers: removed, the
# commit named, no copy saved.
& {
    $t = New-CopilotConsumer -Copilot $copilotGenerated -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -RemoveLeftovers
        $exit = $LASTEXITCODE

        It 'retired copilot file: a generated copy the last commit holds is removed and the commit named' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $copilotRel))) "the generated copy is still there. Output:`n$out"
            # True of a generated copy and of a shipped copy edited since: what is known is its first line or the command's comment.
            Assert ((Get-CopilotLines $out 'command wrote it from your instruction file as it was then').Count -eq 0) "the NOTICE says the command wrote the file. Output:`n$out"
            $notice = Get-CopilotLines $out "NOTICE: removing \.github/copilot-instructions\.md: it opens with the line that the framework's copy of that file and the output of the retired /generate-copilot command opened with, or carries that command's comment, whether or not it was edited since\."
            Assert ($notice.Count -eq 1) "expected one removal NOTICE. Output:`n$out"
            foreach ($part in @($head, '0.90.0', 'AGENTS.md', 'compete with the current ones', 'restore it and replace its first line', '<!-- GENERATED by /generate-copilot')) {
                Assert ($notice[0].Contains($part)) "the NOTICE does not say '$part'. Line: $($notice[0])"
            }
            Assert ((Get-CopilotLines $out "recover from Git: [^\r\n]*$head").Count -eq 1) "no recover-from-Git line names commit $head. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup/instruction-files/copilot-instructions.md'))) "a copy was saved although the commit holds the file. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A generated copy outside Git, with -RemoveLeftovers: saved byte for byte below the backup folder, then removed.
& {
    $bom = [byte[]](@(0xEF, 0xBB, 0xBF) + $copilotGenerated)
    $t = New-CopilotConsumer -Copilot $bom
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -RemoveLeftovers
        $exit = $LASTEXITCODE
        $saved = Join-Path $t '.claude/framework-update-backup/instruction-files/copilot-instructions.md'

        It 'retired copilot file: an untracked generated copy is saved byte for byte before it is removed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $copilotRel))) "the generated copy is still there. Output:`n$out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy was saved. Output:`n$out"
            Assert-BytesEqual -Expected $bom -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the file byte for byte. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: removing \.github/copilot-instructions\.md: [^\r\n]*goes to \.claude/framework-update-backup/instruction-files/copilot-instructions\.md').Count -eq 1) "the NOTICE does not say where the copy goes. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A generated copy edited since its commit, beside an earlier saved copy with other bytes: the earlier copy stays, this one goes beside it.
& {
    $t = New-CopilotConsumer -Copilot $copilotGenerated -Git
    try {
        $edited = $copilotUtf8.GetBytes("$copilotOpening`n`n## Naming`n`n- Acme rule edited after the commit.`n")
        [IO.File]::WriteAllBytes((Join-Path $t $copilotRel), $edited)
        $earlier = Join-Path $t '.claude/framework-update-backup/instruction-files/copilot-instructions.md'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $earlier) | Out-Null
        $earlierBytes = $copilotUtf8.GetBytes("an earlier saved copy`n")
        [IO.File]::WriteAllBytes($earlier, $earlierBytes)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree -RemoveLeftovers
        $exit = $LASTEXITCODE
        $beside = @(Get-ChildItem -LiteralPath (Split-Path -Parent $earlier) -Filter 'copilot-instructions.*.md' -File)

        It 'retired copilot file: a generated copy edited since its commit is saved beside an earlier copy, which stays' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $copilotRel))) "the edited generated copy is still there. Output:`n$out"
            Assert-BytesEqual -Expected $earlierBytes -Actual ([IO.File]::ReadAllBytes($earlier)) -Message "the earlier saved copy was overwritten. Output:`n$out"
            Assert ($beside.Count -eq 1) "expected one copy saved beside the earlier one, found $($beside.Count). Output:`n$out"
            Assert-BytesEqual -Expected $edited -Actual ([IO.File]::ReadAllBytes($beside[0].FullName)) -Message "the copy beside it is not the edited file. Output:`n$out"
            Assert ((Get-CopilotLines $out "NOTICE: removing \.github/copilot-instructions\.md: [^\r\n]*goes to \.claude/framework-update-backup/instruction-files/$([regex]::Escape($beside[0].Name))").Count -eq 1) "the NOTICE does not name the copy beside it. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A file with the GENERATED comment but another first line: removed. A team's own file: kept byte for byte and named.
& {
    $commented = $copilotUtf8.GetBytes("# Acme Copilot rules`n`n<!-- GENERATED by /generate-copilot from CLAUDE.md. -->`n`n- rule`n")
    $team = $copilotUtf8.GetBytes("# Acme Copilot rules`r`n`r`nUse decimal for money. $copilotOpening`r`n")
    $tc = New-CopilotConsumer -Copilot $commented
    $tt = New-CopilotConsumer -Copilot $team
    $mono = $copilotUtf8.GetBytes("$copilotOpening Mixed repo: apply the .NET rules to C# code and the Angular rules to TypeScript/templates; SOLID, Testing, and Boy Scout apply to both stacks.

## Naming

- team rule
")
    $tm = New-CopilotConsumer -Copilot $mono
    try {
        # With -RemoveLeftovers, which never removes a team's own file.
        $outC = Invoke-Installer -Dist 'dotnet' -Target $tc -RemoveLeftovers
        $exitC = $LASTEXITCODE
        $outT = Invoke-Installer -Dist 'dotnet' -Target $tt -RemoveLeftovers
        $exitT = $LASTEXITCODE
        $outM = Invoke-Installer -Dist 'dotnet' -Target $tm -RemoveLeftovers
        $exitM = $LASTEXITCODE

        It 'retired copilot file: a file with the GENERATED comment under another first line is removed' {
            Assert ($exitC -eq 0) "update exited ${exitC}: $outC"
            Assert (-not (Test-Path -LiteralPath (Join-Path $tc $copilotRel))) "the commented copy is still there. Output:`n$outC"
            Assert-BytesEqual -Expected $commented -Actual ([IO.File]::ReadAllBytes((Join-Path $tc '.claude/framework-update-backup/instruction-files/copilot-instructions.md'))) -Message "the commented copy was not saved. Output:`n$outC"
        }

        It 'retired copilot file: a generated copy that opens with the combined product''s longer first line is removed' {
            Assert ($exitM -eq 0) "update exited ${exitM}: $outM"
            Assert (-not (Test-Path -LiteralPath (Join-Path $tm $copilotRel))) "the combined product's generated copy is still there. Output:`n$outM"
            Assert-BytesEqual -Expected $mono -Actual ([IO.File]::ReadAllBytes((Join-Path $tm '.claude/framework-update-backup/instruction-files/copilot-instructions.md'))) -Message "the combined product's generated copy was not saved. Output:`n$outM"
        }
        It "retired copilot file: a team's own file is kept byte for byte and named" {
            Assert ($exitT -eq 0) "update exited ${exitT}: $outT"
            Assert-BytesEqual -Expected $team -Actual ([IO.File]::ReadAllBytes((Join-Path $tt $copilotRel))) -Message "the team's file changed. Output:`n$outT"
            $flag = Get-CopilotLines $outT 'NOTICE: kept \.github/copilot-instructions\.md: it is not a text a framework release shipped'
            Assert ($flag.Count -eq 1) "expected one NOTICE naming the kept file. Output:`n$outT"
            Assert ($flag[0].Contains('AGENTS.md') -and $flag[0].Contains('keep it current') -and $flag[0].Contains('delete it')) "the NOTICE does not say what to do. Line: $($flag[0])"
            Assert ((Get-CopilotLines $outT 'If you are an AI agent running this update').Count -eq 0) "the team's file is put to the person as a question. Output:`n$outT"
            Assert ((Get-CopilotLines $outT 'removing \.github/copilot').Count -eq 0) "a removal was announced for the team's file. Output:`n$outT"
        }
    } finally { Remove-Item -Recurse -Force $tc, $tt, $tm -ErrorAction SilentlyContinue }
}

# A directory, a junction, and a file that is not UTF-8 at the path: kept, one CANT-VERIFY line each.
& {
    $td = New-CopilotConsumer
    New-Item -ItemType Directory -Force -Path (Join-Path $td "$copilotRel/inner") | Out-Null
    $tj = New-CopilotConsumer
    $aim = Join-Path $tj 'elsewhere'
    New-Item -ItemType Directory -Force -Path $aim | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $aim 'x.md'), $copilotReleased)
    New-Item -ItemType Junction -Path (Join-Path $tj $copilotRel) -Target $aim | Out-Null
    $bad = [byte[]](@(0xFF, 0xFE, 0x41) + $copilotUtf8.GetBytes($copilotOpening))
    $tb = New-CopilotConsumer -Copilot $bad
    try {
        $results = foreach ($t in $td, $tj, $tb) { [pscustomobject]@{ Target = $t; Out = (Invoke-Installer -Dist 'dotnet' -Target $t); Exit = $LASTEXITCODE } }

        It 'retired copilot file: a directory, a link or a file that is not UTF-8 at the path is kept with one CANT-VERIFY line' {
            foreach ($r in $results) {
                Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
                Assert (Test-Path -LiteralPath (Join-Path $r.Target $copilotRel)) "the entry at the path is gone. Output:`n$($r.Out)"
                Assert ((Get-CopilotLines $r.Out 'CANT-VERIFY: \.github/copilot-instructions\.md ').Count -eq 1) "expected one CANT-VERIFY line for the file. Output:`n$($r.Out)"
            }
            Assert (Test-Path -LiteralPath (Join-Path $aim 'x.md') -PathType Leaf) 'a file the junction leads to is gone'
            Assert-BytesEqual -Expected $bad -Actual ([IO.File]::ReadAllBytes((Join-Path $tb $copilotRel))) -Message 'the file that is not UTF-8 changed'
            Assert ((Get-CopilotLines $results[2].Out 'not valid UTF-8').Count -eq 1) "the CANT-VERIFY line does not say the file is not UTF-8. Output:`n$($results[2].Out)"
        }
    } finally {
        if (Test-Path -LiteralPath (Join-Path $tj $copilotRel)) { [IO.Directory]::Delete((Join-Path $tj $copilotRel), $false) }
        Remove-Item -Recurse -Force $td, $tj, $tb -ErrorAction SilentlyContinue
    }
}

# With -RemoveLeftovers, a file the update could not read, or that is not UTF-8: one CANT-VERIFY line and no "found nothing"
# NOTICE, since the update could not tell what the file is.
& {
    $bad = [byte[]](@(0xFF, 0xFE, 0x41) + $copilotUtf8.GetBytes($copilotOpening))
    $tb = New-CopilotConsumer -Copilot $bad
    $tl = New-CopilotConsumer -Copilot $copilotGenerated
    $handle = $null
    try {
        $outB = Invoke-Installer -Dist 'dotnet' -Target $tb -RemoveLeftovers
        $exitB = $LASTEXITCODE
        $handle = [IO.File]::Open((Join-Path $tl $copilotRel), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
        $outL = Invoke-Installer -Dist 'dotnet' -Target $tl -RemoveLeftovers
        $exitL = $LASTEXITCODE
        $handle.Dispose(); $handle = $null

        It 'retired copilot file: with -RemoveLeftovers a copy that cannot be read or is not UTF-8 gets one CANT-VERIFY line and no found-nothing NOTICE' {
            foreach ($r in @(@($exitB, $outB, 'not valid UTF-8'), @($exitL, $outL, 'could not be read'))) {
                Assert ($r[0] -eq 0) "update exited $($r[0]): $($r[1])"
                $cant = Get-CopilotLines $r[1] 'CANT-VERIFY: \.github/copilot-instructions\.md '
                Assert ($cant.Count -eq 1 -and $cant[0].Contains($r[2])) "expected one CANT-VERIFY line saying '$($r[2])'. Output:`n$($r[1])"
                Assert ((Get-CopilotLines $r[1] 'found nothing that only that switch removes').Count -eq 0) "the update says it found nothing although it could not tell. Output:`n$($r[1])"
                Assert ((Get-CopilotLines $r[1] 'removing \.github/copilot-instructions').Count -eq 0) "a removal was announced. Output:`n$($r[1])"
            }
            Assert-BytesEqual -Expected $bad -Actual ([IO.File]::ReadAllBytes((Join-Path $tb $copilotRel))) -Message 'the file that is not UTF-8 changed'
            Assert-BytesEqual -Expected $copilotGenerated -Actual ([IO.File]::ReadAllBytes((Join-Path $tl $copilotRel))) -Message 'the file that could not be read changed'
        }
    } finally {
        if ($handle) { $handle.Dispose() }
        Remove-Item -Recurse -Force $tb, $tl -ErrorAction SilentlyContinue
    }
}

# With -RemoveLeftovers, an update that stops at its Git preflight changes nothing; -WhatIf shows the removal and changes nothing.
& {
    $t = New-CopilotConsumer -Copilot $copilotReleased -Git
    try {
        [IO.File]::AppendAllText((Join-Path $t 'AGENTS.md'), "uncommitted`n")
        $stopped = Invoke-Installer -Dist 'dotnet' -Target $t -RemoveLeftovers
        $stoppedExit = $LASTEXITCODE
        $stoppedKept = Test-Path -LiteralPath (Join-Path $t $copilotRel)
        & git -C $t checkout -- AGENTS.md 2>&1 | Out-Null
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf -RemoveLeftovers 2>&1 | Out-String
        $dryExit = $LASTEXITCODE

        It 'retired copilot file: a stopped update and -WhatIf leave the file, and -WhatIf shows its removal' {
            Assert ($stoppedExit -eq 4) "the dirty-tree update did not stop with exit 4 (got $stoppedExit): $stopped"
            Assert $stoppedKept "a stopped update removed the file. Output:`n$stopped"
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert-BytesEqual -Expected $copilotReleased -Actual ([IO.File]::ReadAllBytes((Join-Path $t $copilotRel))) -Message "-WhatIf changed the file. Output:`n$dry"
            Assert ($dry -match '(?m)^PLAN delete \.github/copilot-instructions\.md\r?$') "-WhatIf does not plan the removal. Output:`n$dry"
            Assert ((Get-CopilotLines $dry 'NOTICE: removing \.github/copilot-instructions\.md: its text, line endings aside, is one a framework release shipped').Count -eq 1) "-WhatIf does not show the removal NOTICE. Output:`n$dry"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A fresh install writes no such file; a brownfield adoption leaves a released copy in place for /adopt, as before.
& {
    $tg = Join-Path ([IO.Path]::GetTempPath()) "copilot-green-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path $tg | Out-Null
    $tb = Join-Path ([IO.Path]::GetTempPath()) "copilot-brown-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $tb '.github') | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $tb $copilotRel), $copilotReleased)
    try {
        $outG = Invoke-Installer -Dist 'dotnet' -Target $tg
        $exitG = $LASTEXITCODE
        $outB = Invoke-Installer -Dist 'dotnet' -Target $tb
        $exitB = $LASTEXITCODE

        It 'retired copilot file: a fresh install and a brownfield adoption treat the file as before' {
            Assert ($exitG -eq 0) "greenfield exited ${exitG}: $outG"
            Assert (-not (Test-Path -LiteralPath (Join-Path $tg $copilotRel))) 'a fresh install wrote the file'
            Assert ($exitB -eq 0) "brownfield exited ${exitB}: $outB"
            Assert ($outB -match 'mode: brownfield[^\r\n]*\.github/copilot-instructions\.md') "the file no longer selects brownfield. Output:`n$outB"
            Assert-BytesEqual -Expected $copilotReleased -Actual ([IO.File]::ReadAllBytes((Join-Path $tb $copilotRel))) -Message "brownfield did not leave the file in place unchanged for /adopt. Output:`n$outB"
            Assert ((Get-CopilotLines $outB 'removing [^\r\n]*copilot-instructions|NOTICE: kept \.github/copilot').Count -eq 0) "brownfield printed an update line about the file. Output:`n$outB"
        }
    } finally { Remove-Item -Recurse -Force $tg, $tb -ErrorAction SilentlyContinue }
}

# -RemoveLeftovers: an ordinary update removes only what it can prove is the framework's text. A generated copy has no
# fingerprint and may hold the team's edits, so without the switch it stays, byte for byte, and is named on every update.
& {
    $t = New-CopilotConsumer -Copilot $copilotGenerated -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $kept = Test-Path -LiteralPath (Join-Path $t $copilotRel) -PathType Leaf
        $keptBytes = if ($kept) { [IO.File]::ReadAllBytes((Join-Path $t $copilotRel)) } else { [byte[]]@() }
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE

        It 'retired copilot file: an ordinary update keeps a generated copy byte for byte, names -RemoveLeftovers and tells an agent to ask, twice' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert $kept "an ordinary update removed the generated copy. Output:`n$out"
            Assert-BytesEqual -Expected $copilotGenerated -Actual $keptBytes -Message "the generated copy changed. Output:`n$out"
            Assert ($out -notmatch '(?m)^PLAN delete \.github/copilot-instructions\.md') "the plan deletes the generated copy. Output:`n$out"
            Assert ((Get-CopilotLines $out 'removing \.github/copilot-instructions\.md').Count -eq 0) "a removal was announced. Output:`n$out"
            $notice = Get-CopilotLines $out "NOTICE: kept \.github/copilot-instructions\.md: it opens with the line that the framework's copy of that file and the output of the retired /generate-copilot command opened with, or carries that command's comment, so it may hold your team's edits\."
            Assert ($notice.Count -eq 1) "expected one NOTICE that keeps the file. Output:`n$out"
            foreach ($part in @($copilotAskParts + 'To remove it, commit this update, then run it again with -RemoveLeftovers' + 'To keep it, do nothing' + 'an update removes it only with -RemoveLeftovers' + $copilotOnlyText)) {
                Assert ($notice[0].Contains($part)) "the NOTICE does not say '$part'. Line: $($notice[0])"
            }
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert-BytesEqual -Expected $copilotGenerated -Actual ([IO.File]::ReadAllBytes((Join-Path $t $copilotRel))) -Message "a second update changed or removed the generated copy. Output:`n$rerun"
            Assert ((Get-CopilotLines $rerun 'NOTICE: kept \.github/copilot-instructions\.md: it opens with').Count -eq 1) "a second update did not name the kept copy again. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -WhatIf -RemoveLeftovers plans the removal and changes nothing.
& {
    $t = New-CopilotConsumer -Copilot $copilotGenerated -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf -RemoveLeftovers 2>&1 | Out-String
        $dryExit = $LASTEXITCODE

        It 'retired copilot file: -WhatIf -RemoveLeftovers shows the removal of a generated copy and changes nothing' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert-BytesEqual -Expected $copilotGenerated -Actual ([IO.File]::ReadAllBytes((Join-Path $t $copilotRel))) -Message "-WhatIf changed the file. Output:`n$dry"
            Assert ($dry -match '(?m)^PLAN delete \.github/copilot-instructions\.md\r?$') "-WhatIf -RemoveLeftovers does not plan the removal. Output:`n$dry"
            Assert ((Get-CopilotLines $dry 'NOTICE: removing \.github/copilot-instructions\.md: it opens with').Count -eq 1) "-WhatIf -RemoveLeftovers does not show the removal NOTICE. Output:`n$dry"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -WhatIf without the switch over a kept released copy: the kept NOTICE, with the question for an agent and the one-run command,
# so the team can decide before the update is applied; nothing changes.
& {
    $t = New-CopilotConsumer -Copilot $copilotReleased -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $status = (& git -C $t status --porcelain --untracked-files=all 2>&1 | Out-String).Trim()

        It 'retired copilot file: -WhatIf without the switch over a kept released copy asks and names the one-run command, and changes nothing' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert-BytesEqual -Expected $copilotReleased -Actual ([IO.File]::ReadAllBytes((Join-Path $t $copilotRel))) -Message "-WhatIf changed the file. Output:`n$dry"
            Assert ($status -eq '') "-WhatIf changed the working tree: $status"
            Assert ($dry -notmatch '(?m)^PLAN delete \.github/copilot-instructions\.md') "-WhatIf without the switch plans the removal. Output:`n$dry"
            $notice = Get-CopilotLines $dry 'NOTICE: kept \.github/copilot-instructions\.md: its text, line endings aside, is one a framework release shipped\.'
            Assert ($notice.Count -eq 1) "expected one kept NOTICE in the preview. Output:`n$dry"
            foreach ($part in @($copilotAskParts + 'To remove it, run the update with -RemoveLeftovers instead of the plain one')) {
                Assert ($notice[0].Contains($part)) "the preview's NOTICE does not say '$part'. Line: $($notice[0])"
            }
            Assert (-not $notice[0].Contains('commit this update')) "the preview's NOTICE tells the team to commit an update it has not applied. Line: $($notice[0])"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# The switch elsewhere: a first install, a brownfield install and -Reinstall remove nothing on its account and say so in one line;
# an update with nothing for it says so in one line; the root dispatcher forwards it.
& {
    $tg = Join-Path ([IO.Path]::GetTempPath()) "leftovers-green-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path $tg | Out-Null
    $tb = Join-Path ([IO.Path]::GetTempPath()) "leftovers-brown-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $tb '.github') | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $tb $copilotRel), $copilotGenerated)
    $tr = Join-Path ([IO.Path]::GetTempPath()) "leftovers-reinstall-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path $tr | Out-Null
    $tn = New-CopilotConsumer
    $td = New-CopilotConsumer -Copilot $copilotGenerated
    try {
        $outG = Invoke-Installer -Dist 'dotnet' -Target $tg -RemoveLeftovers
        $exitG = $LASTEXITCODE
        $outB = Invoke-Installer -Dist 'dotnet' -Target $tb -RemoveLeftovers
        $exitB = $LASTEXITCODE
        & git -C $tr init -q 2>&1 | Out-Null
        & git -C $tr config user.email 'tester@example.invalid'
        & git -C $tr config user.name 'tester'
        & git -C $tr config core.autocrlf false
        $first = Invoke-Installer -Dist 'dotnet' -Target $tr
        & git -C $tr add -A 2>&1 | Out-Null
        & git -C $tr commit -qm 'install' 2>&1 | Out-Null
        $outR = Invoke-Installer -Dist 'dotnet' -Target $tr -Reinstall -RemoveLeftovers
        $exitR = $LASTEXITCODE
        $outN = Invoke-Installer -Dist 'dotnet' -Target $tn -RemoveLeftovers
        $exitN = $LASTEXITCODE
        $outD = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'install.ps1') -Stack dotnet -RemoveLeftovers $td 2>&1 | Out-String
        $exitD = $LASTEXITCODE

        It 'retired copilot file: -RemoveLeftovers on a first, brownfield or re-install removes nothing on its account and says so' {
            $note = 'NOTE: -RemoveLeftovers acts only on a plain update of an existing install, so this {0} removes nothing on its account\.'
            Assert ($exitG -eq 0 -and (Get-CopilotLines $outG ($note -f 'greenfield install')).Count -eq 1) "greenfield (exit $exitG) did not print its one line: $outG"
            Assert ($exitB -eq 0 -and (Get-CopilotLines $outB ($note -f 'brownfield install')).Count -eq 1) "brownfield (exit $exitB) did not print its one line: $outB"
            Assert-BytesEqual -Expected $copilotGenerated -Actual ([IO.File]::ReadAllBytes((Join-Path $tb $copilotRel))) -Message "brownfield with -RemoveLeftovers changed the generated copy. Output:`n$outB"
            Assert ($exitR -eq 0 -and (Get-CopilotLines $outR ($note -f 'reinstall')).Count -eq 1) "-Reinstall (exit $exitR) did not print its one line: $outR`nfirst install: $first"
            foreach ($o in $outG, $outB, $outR) { Assert ((Get-CopilotLines $o 'removing \.github/copilot-instructions').Count -eq 0) "a removal was announced on the switch's account: $o" }
        }

        It 'retired copilot file: -RemoveLeftovers with nothing to remove says so, and the root installer forwards the switch' {
            Assert ($exitN -eq 0) "update exited ${exitN}: $outN"
            Assert ((Get-CopilotLines $outN 'NOTICE: -RemoveLeftovers was given, but this update found nothing that only that switch removes').Count -eq 1) "the update with nothing for the switch did not say so. Output:`n$outN"
            Assert ($exitD -eq 0) "the root installer exited ${exitD}: $outD"
            Assert (-not (Test-Path -LiteralPath (Join-Path $td $copilotRel))) "the root installer did not forward -RemoveLeftovers: the generated copy is still there. Output:`n$outD"
            Assert ((Get-CopilotLines $outD 'NOTICE: removing \.github/copilot-instructions\.md: it opens with').Count -eq 1) "the root installer's run did not announce the removal. Output:`n$outD"
        }
    } finally { Remove-Item -Recurse -Force $tg, $tb, $tr, $tn, $td -ErrorAction SilentlyContinue }
}

# The re-run line of a stopped run carries -RemoveLeftovers only after a plain update: a brownfield install stopped after its
# version stamp re-runs as an update, where the switch would remove the generated copy the run's own NOTE said would stay.
& {
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $tb = Join-Path ([IO.Path]::GetTempPath()) "leftovers-rerun-brown-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $tb '.github') | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $tb 'CLAUDE.md'), (Get-ReleasedStubBytes))
    [IO.File]::WriteAllText((Join-Path $tb 'AGENTS.md'), "# Acme`n`n## Conventions`n`nTeam text.`n", $copilotUtf8)
    [IO.File]::WriteAllBytes((Join-Path $tb $copilotRel), $copilotGenerated)
    & git -C $tb init -q 2>&1 | Out-Null
    & git -C $tb config user.email 'fixture@example.test'
    & git -C $tb config user.name 'Fixture'
    & git -C $tb config core.autocrlf false
    & git -C $tb add -A 2>&1 | Out-Null
    & git -C $tb commit -qm 'team files' 2>&1 | Out-Null
    $tu = New-CopilotConsumer -Copilot $copilotGenerated -Git
    $denied = @()
    try {
        foreach ($t in $tb, $tu) {
            New-Item -ItemType Directory -Force -Path (Join-Path $t 'scripts') | Out-Null
            & icacls (Join-Path $t 'scripts') /deny "*${sid}:(OI)(CI)(WD,AD)" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'calibration: icacls could not deny writes in scripts' }
            $denied += $t
        }
        $outB = Invoke-Installer -Dist 'dotnet' -Target $tb -RemoveLeftovers
        $exitB = $LASTEXITCODE
        $outU = Invoke-Installer -Dist 'dotnet' -Target $tu -RemoveLeftovers
        $exitU = $LASTEXITCODE

        It 'retired copilot file: a stopped brownfield install prints a re-run line without -RemoveLeftovers, a stopped update one with it' {
            $flatB = $outB -replace '\s+', ' '
            Assert ($exitB -eq 3 -and $flatB -match "Could not copy 'scripts/") "calibration: the brownfield install was not stopped in its copy (exit $exitB): $outB"
            Assert ($flatB -match 'mode: brownfield') "calibration: the install was not brownfield: $outB"
            # The flags sit between the quoted installer path and the quoted target.
            $rerunFlags = { param($flat) $m = [regex]::Match($flat, "re-run\s+.*?install\.ps1'(?<flags>[^']*)'"); if ($m.Success) { $m.Groups['flags'].Value } else { $null } }
            $flagsB = & $rerunFlags $flatB
            Assert ($null -ne $flagsB -and $flagsB.Contains('-AllowDirtyTree')) "calibration: the brownfield stop printed no re-run line with the installer: $outB"
            Assert (-not $flagsB.Contains('-RemoveLeftovers')) "the brownfield stop's re-run line carries -RemoveLeftovers ('$flagsB'): $outB"
            Assert-BytesEqual -Expected $copilotGenerated -Actual ([IO.File]::ReadAllBytes((Join-Path $tb $copilotRel))) -Message "the stopped brownfield install changed the generated copy. Output:`n$outB"
            $flatU = $outU -replace '\s+', ' '
            Assert ($exitU -eq 3 -and $flatU -match "Could not copy 'scripts/") "calibration: the update was not stopped in its copy (exit $exitU): $outU"
            $flagsU = & $rerunFlags $flatU
            Assert ($null -ne $flagsU -and $flagsU.Contains('-RemoveLeftovers')) "the stopped update's re-run line does not carry -RemoveLeftovers ('$flagsU'): $outU"
        }
    } finally {
        foreach ($t in $denied) { & icacls (Join-Path $t 'scripts') /remove:d "*$sid" | Out-Null }
        Remove-Item -Recurse -Force $tb, $tu -ErrorAction SilentlyContinue
    }
}

# -Reinstall never changes the retired file: over a committed generated copy and a committed released copy, with the switch
# given, it keeps each byte for byte and names it as an update does, saying how to remove it (B-595; it used to say nothing).
& {
    $targets = foreach ($kind in 'generated', 'released') {
        $tr = Join-Path ([IO.Path]::GetTempPath()) "copilot-reinstall-$kind-$(Get-Random)"
        New-Item -ItemType Directory -Force -Path $tr | Out-Null
        & git -C $tr init -q 2>&1 | Out-Null
        & git -C $tr config user.email 'fixture@example.test'
        & git -C $tr config user.name 'Fixture'
        & git -C $tr config core.autocrlf false
        [void](Invoke-Installer -Dist 'dotnet' -Target $tr)
        $bytes = if ($kind -ceq 'generated') { $copilotGenerated } else { $copilotReleased }
        New-Item -ItemType Directory -Force -Path (Join-Path $tr '.github') | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $tr $copilotRel), $bytes)
        & git -C $tr add -A 2>&1 | Out-Null
        & git -C $tr commit -qm 'install and the old copilot file' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'calibration: could not commit the reinstall consumer' }
        [pscustomobject]@{ Kind = $kind; Target = $tr; Bytes = $bytes }
    }
    try {
        foreach ($x in $targets) {
            $x | Add-Member -NotePropertyName Out -NotePropertyValue (Invoke-Installer -Dist 'dotnet' -Target $x.Target -Reinstall -RemoveLeftovers)
            $x | Add-Member -NotePropertyName Exit -NotePropertyValue $LASTEXITCODE
        }

        It 'retired copilot file: -Reinstall with -RemoveLeftovers leaves a committed generated or released copy alone and names it' {
            foreach ($x in $targets) {
                Assert ($x.Exit -eq 0) "$($x.Kind): -Reinstall exited $($x.Exit): $($x.Out)"
                Assert (Test-Path -LiteralPath (Join-Path $x.Target $copilotRel) -PathType Leaf) "$($x.Kind): the copy is gone. Output:`n$($x.Out)"
                Assert-BytesEqual -Expected $x.Bytes -Actual ([IO.File]::ReadAllBytes((Join-Path $x.Target $copilotRel))) -Message "$($x.Kind): -Reinstall changed the copy. Output:`n$($x.Out)"
                Assert ((Get-CopilotLines $x.Out 'NOTICE: removing \.github/copilot-instructions\.md').Count -eq 0) "$($x.Kind): a removing NOTICE about the copy. Output:`n$($x.Out)"
                $kept = Get-CopilotLines $x.Out 'NOTICE: kept \.github/copilot-instructions\.md: '
                Assert ($kept.Count -eq 1 -and $kept[0].Contains('commit this reinstall, then run a plain update with -RemoveLeftovers')) "$($x.Kind): no one kept NOTICE saying how to remove the copy. Output:`n$($x.Out)"
                Assert ((Get-CopilotLines $x.Out 'CANT-VERIFY: \.github/copilot-instructions\.md').Count -eq 0) "$($x.Kind): a CANT-VERIFY line about the copy. Output:`n$($x.Out)"
            }
        }
    } finally { Remove-Item -Recurse -Force @($targets | ForEach-Object { $_.Target }) -ErrorAction SilentlyContinue }
}

# A generated or released copy the account cannot write, with -RemoveLeftovers: left in place, one CANT-VERIFY line each.
& {
    $tg = New-CopilotConsumer -Copilot $copilotGenerated
    $tr = New-CopilotConsumer -Copilot $copilotReleased
    try {
        foreach ($t in $tg, $tr) { Set-ItemProperty -LiteralPath (Join-Path $t $copilotRel) -Name IsReadOnly -Value $true }
        $results = foreach ($x in @(@('generated', $tg, $copilotGenerated), @('released', $tr, $copilotReleased))) {
            [pscustomobject]@{ Kind = $x[0]; Target = $x[1]; Bytes = $x[2]; Out = (Invoke-Installer -Dist 'dotnet' -Target $x[1] -RemoveLeftovers); Exit = $LASTEXITCODE }
        }

        It 'retired copilot file: with -RemoveLeftovers a read-only generated or released copy stays, with one CANT-VERIFY line' {
            foreach ($r in $results) {
                Assert ($r.Exit -eq 0) "$($r.Kind): update exited $($r.Exit): $($r.Out)"
                Assert (Test-Path -LiteralPath (Join-Path $r.Target $copilotRel) -PathType Leaf) "$($r.Kind): the read-only copy is gone. Output:`n$($r.Out)"
                Assert-BytesEqual -Expected $r.Bytes -Actual ([IO.File]::ReadAllBytes((Join-Path $r.Target $copilotRel))) -Message "$($r.Kind): the read-only copy changed. Output:`n$($r.Out)"
                $cant = Get-CopilotLines $r.Out 'CANT-VERIFY: \.github/copilot-instructions\.md '
                Assert ($cant.Count -eq 1 -and $cant[0].Contains('could not be opened for writing')) "$($r.Kind): expected one CANT-VERIFY line saying it could not be opened for writing. Output:`n$($r.Out)"
                Assert ((Get-CopilotLines $r.Out 'NOTICE: removing \.github/copilot-instructions\.md').Count -eq 0) "$($r.Kind): a removal was announced. Output:`n$($r.Out)"
            }
        }
    } finally {
        foreach ($t in $tg, $tr) { if (Test-Path -LiteralPath (Join-Path $t $copilotRel)) { Set-ItemProperty -LiteralPath (Join-Path $t $copilotRel) -Name IsReadOnly -Value $false } }
        Remove-Item -Recurse -Force $tg, $tr -ErrorAction SilentlyContinue
    }
}

# A team's file that only looks like a generated one: a first line that is the opening line plus words, and a file that names
# GENERATED in prose (also with the command's name), is the team's own: kept byte for byte with the team NOTICE, with and without the switch.
& {
    $longer = $copilotUtf8.GetBytes("$copilotOpening Our own addendum: money is decimal.`n`n## Naming`n`n- team rule`n")
    $prose = $copilotUtf8.GetBytes("# Acme Copilot rules`n`nTables under db/ are GENERATED by our build; the GENERATED by /generate-copilot era is over.`n")
    $cases = foreach ($x in @(@('opening line plus words', $longer), @('GENERATED in prose', $prose))) {
        $t = New-CopilotConsumer -Copilot $x[1]
        [pscustomobject]@{ Name = $x[0]; Target = $t; Bytes = $x[1] }
    }
    try {
        foreach ($c in $cases) {
            $c | Add-Member -NotePropertyName Plain -NotePropertyValue (Invoke-Installer -Dist 'dotnet' -Target $c.Target)
            $c | Add-Member -NotePropertyName PlainExit -NotePropertyValue $LASTEXITCODE
            $c | Add-Member -NotePropertyName Switch -NotePropertyValue (Invoke-Installer -Dist 'dotnet' -Target $c.Target -RemoveLeftovers)
            $c | Add-Member -NotePropertyName SwitchExit -NotePropertyValue $LASTEXITCODE
        }

        It 'retired copilot file: a file that opens with the opening line plus words, or says GENERATED in prose, is a team file, with and without the switch' {
            foreach ($c in $cases) {
                foreach ($run in @(@('plain', $c.PlainExit, $c.Plain), @('with the switch', $c.SwitchExit, $c.Switch))) {
                    Assert ($run[1] -eq 0) "$($c.Name), $($run[0]): update exited $($run[1]): $($run[2])"
                    Assert (Test-Path -LiteralPath (Join-Path $c.Target $copilotRel) -PathType Leaf) "$($c.Name), $($run[0]): the file is gone. Output:`n$($run[2])"
                    Assert ((Get-CopilotLines $run[2] 'NOTICE: kept \.github/copilot-instructions\.md: it is not a text a framework release shipped').Count -eq 1) "$($c.Name), $($run[0]): expected one team NOTICE. Output:`n$($run[2])"
                    Assert ((Get-CopilotLines $run[2] 'NOTICE: removing \.github/copilot-instructions\.md|If you are an AI agent running this update').Count -eq 0) "$($c.Name), $($run[0]): the file was treated as the framework's. Output:`n$($run[2])"
                }
                Assert-BytesEqual -Expected $c.Bytes -Actual ([IO.File]::ReadAllBytes((Join-Path $c.Target $copilotRel))) -Message "$($c.Name): the file changed"
            }
        }
    } finally { Remove-Item -Recurse -Force @($cases | ForEach-Object { $_.Target }) -ErrorAction SilentlyContinue }
}

# A kept generated copy that names a retired path still gets the MIGRATION line about that reference; a copy the switch removes does not.
& {
    $named = $copilotUtf8.GetBytes("$copilotOpening`n`n## Review`n`n- Run /security-review before every merge.`n")
    $tk = New-CopilotConsumer -Copilot $named
    $tw = New-CopilotConsumer -Copilot $named
    try {
        $outK = Invoke-Installer -Dist 'dotnet' -Target $tk
        $exitK = $LASTEXITCODE
        $outW = Invoke-Installer -Dist 'dotnet' -Target $tw -RemoveLeftovers
        $exitW = $LASTEXITCODE

        It 'retired copilot file: a kept generated copy that names /security-review gets its MIGRATION line, and a removed one does not' {
            Assert ($exitK -eq 0) "update exited ${exitK}: $outK"
            Assert (Test-Path -LiteralPath (Join-Path $tk $copilotRel) -PathType Leaf) "calibration: the generated copy was not kept. Output:`n$outK"
            Assert ((Get-CopilotLines $outK "MIGRATION: [^\r\n]*'\.github/copilot-instructions\.md'[^\r\n]*'/security-review'").Count -eq 1) "no MIGRATION line names /security-review in the kept copy. Output:`n$outK"
            Assert ($exitW -eq 0) "update with the switch exited ${exitW}: $outW"
            Assert (-not (Test-Path -LiteralPath (Join-Path $tw $copilotRel))) "calibration: the switch did not remove the generated copy. Output:`n$outW"
            Assert ((Get-CopilotLines $outW "MIGRATION: [^\r\n]*'\.github/copilot-instructions\.md'").Count -eq 0) "a MIGRATION line names the removed copy. Output:`n$outW"
        }
    } finally { Remove-Item -Recurse -Force $tk, $tw -ErrorAction SilentlyContinue }
}

# B-573: the eight team files an install seeds once (docs/ARCHITECTURE.md, SECURITY_FINDINGS.md, ...). A plain update replaces
# one that is still, line endings aside, a text an earlier release shipped there with this release's, after the last commit or a
# saved copy holds the original; a file with any change of the team's is never touched. The fixture is New-CopilotConsumer's
# current layout without the copilot file.
$seedArchRel = 'docs/ARCHITECTURE.md'
$seedArchOld = Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/docs/ARCHITECTURE.md'
$seedArchNew = [IO.File]::ReadAllBytes((Join-Path $repoRoot "dist/dotnet/$seedArchRel"))
function New-SeedConsumer {
    param([hashtable]$Files, [switch]$Git)
    $t = New-CopilotConsumer -Copilot $null
    foreach ($relative in $Files.Keys) {
        $path = Join-Path $t $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
        [IO.File]::WriteAllBytes($path, $Files[$relative])
    }
    if ($Git) {
        & git -C $t init -q 2>&1 | Out-Null
        & git -C $t config user.email 'fixture@example.test'
        & git -C $t config user.name 'Fixture'
        & git -C $t config core.autocrlf false
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team files' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'calibration: could not commit the seed consumer' }
    }
    return $t
}
function Get-SeedBytes { param([string]$Target, [string]$Relative) $p = Join-Path $Target $Relative; if (Test-Path -LiteralPath $p -PathType Leaf) { return , [IO.File]::ReadAllBytes($p) } else { return , [byte[]]@() } }

# Committed: -WhatIf plans it and changes nothing; the update replaces it and names the commit, whose printed line gives the old
# bytes back; a second update says nothing about it.
& {
    $t = New-SeedConsumer -Files @{ $seedArchRel = $seedArchOld } -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $dryBytes = Get-SeedBytes $t $seedArchRel
        $dryStatus = (& git -C $t status --porcelain --untracked-files=all | Out-String).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = Get-SeedBytes $t $seedArchRel
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE

        It 'old seed files: an update replaces a committed old docs/ARCHITECTURE.md with this release''s text and names the commit that gives it back' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $seedArchNew -Actual $after -Message "docs/ARCHITECTURE.md is not this release's text. Output:`n$out"
            Assert ($out -match '(?m)^PLAN replace docs/ARCHITECTURE\.md\r?$') "the plan does not name the file as replaced. Output:`n$out"
            $notice = Get-CopilotLines $out "NOTICE: replacing docs/ARCHITECTURE\.md: its text, line endings aside, is one an earlier framework release shipped there, so nothing in it is your team's; it gets this release's text\."
            Assert ($notice.Count -eq 1) "expected one NOTICE. Output:`n$out"
            Assert ($notice[0].Contains($head) -and $notice[0].Contains('a file that differs from every released text is never replaced')) "the NOTICE does not name commit $head and the keep rule. Line: $($notice[0])"
            Assert ((Get-CopilotLines $out "^\s*replaced: docs/ARCHITECTURE\.md \(original in commit $head\)\.").Count -eq 1) "no summary line names the commit. Output:`n$out"
            Assert ((Get-CopilotLines $out 'consumer-owned content files left untouched [^\r\n]*docs/ARCHITECTURE\.md').Count -eq 0) "the file is still listed as left untouched. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'docs/ARCHITECTURE\.md'").Count -eq 0) "a MIGRATION line names the replaced file. Output:`n$out"
            $printed = [regex]::Match($notice[0], "git -C '([^']+)' show (\S+)  prints it")
            Assert $printed.Success "the NOTICE prints no git show line. Line: $($notice[0])"
            Assert-BytesEqual -Expected $seedArchOld -Actual (Get-B469ShowBytes -Target $printed.Groups[1].Value -Spec $printed.Groups[2].Value) -Message "the printed line does not give the old bytes back. Line: $($notice[0])"
        }

        It 'old seed files: -WhatIf plans the replacement and changes nothing; a second update prints nothing about the file' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert ($dry -match '(?m)^PLAN replace docs/ARCHITECTURE\.md\r?$') "-WhatIf does not plan the replacement. Output:`n$dry"
            Assert ((Get-CopilotLines $dry 'NOTICE: replacing docs/ARCHITECTURE\.md:').Count -eq 1) "-WhatIf does not print the NOTICE. Output:`n$dry"
            Assert-BytesEqual -Expected $seedArchOld -Actual $dryBytes -Message "-WhatIf changed the file. Output:`n$dry"
            Assert ($dryStatus -eq '') "-WhatIf changed the tree: $dryStatus"
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert ((Get-CopilotLines $rerun 'docs/ARCHITECTURE\.md' | Where-Object { $_ -notmatch 'consumer-owned content files left untouched|^PLAN preserve ' }).Count -eq 0) "a second update printed a line about the file. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# One character changed by the team: the file is theirs, byte for byte untouched and not mentioned.
& {
    $edited = [byte[]]$seedArchOld.Clone(); $edited[2] = if ($edited[2] -eq 0x41) { 0x42 } else { 0x41 }
    $t = New-SeedConsumer -Files @{ $seedArchRel = $edited } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed files: a docs/ARCHITECTURE.md with one character changed by the team is untouched and not mentioned' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $edited -Actual (Get-SeedBytes $t $seedArchRel) -Message "the team's file changed. Output:`n$out"
            # Its MIGRATION lines about retired paths in it stay, as for any team file.
            Assert ((Get-CopilotLines $out 'docs/ARCHITECTURE\.md' | Where-Object { $_ -notmatch 'consumer-owned content files left untouched|^PLAN preserve |^\s*MIGRATION: ' }).Count -eq 0) "the update printed a line about the team's file. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'docs/ARCHITECTURE\.md'").Count -ge 1) "calibration: the team's file lost its MIGRATION lines. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# Field report 2026-12-04: a team's edited copy of the framework's old description (v0.95.0, ten lines naming CLAUDE.md) is never
# rewritten, so once the repository has no CLAUDE.md, -WhatIf and every update name it on one MIGRATION line and change nothing in
# it; so is a team wiki index whose only mentions are Markdown forms (bold, a link two folders up with an anchor) and a
# SECURITY_FINDINGS.md whose only mention is a root link (/CLAUDE.md); LEARNINGS.md, append-only history, the released copilot
# file, which has its own NOTICE, and a TECH_DEBT.md naming the ../CLAUDE.md above the repository are not named; once the team
# rewords the mentions nothing is said. A team CLAUDE.md the update keeps makes the mentions true, so nothing is said.
$claudeArch = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.95.0:dist/dotnet/docs/ARCHITECTURE.md')) + "`n## Our services`n`nOrders and billing.`n"
$claudeLearnings = $copilotUtf8.GetBytes("# Learnings`n`n## 2026-03-01: moved a rule from CLAUDE.md to the wiki`n")
$claudeWiki = "# Team wiki`n`n- Our rules were in **CLAUDE.md**; see [the old rules](../../CLAUDE.md#conventions).`n"
$claudeAbove = $copilotUtf8.GetBytes("# Tech Debt Register`n`nOrg-wide rules live in ../CLAUDE.md, the workspace file above this repository.`n")
$claudeRootLink = "# Security Findings`n`nTriage rules: [the old rules](/CLAUDE.md).`n"
$claudeMention = "MIGRATION: protected consumer carrier 'docs/ARCHITECTURE.md' names CLAUDE.md, which this repository does not have once this update is done"
& {
    $t = New-SeedConsumer -Files @{ $seedArchRel = $copilotUtf8.GetBytes($claudeArch); 'LEARNINGS.md' = $claudeLearnings; 'docs/wiki/INDEX.md' = $copilotUtf8.GetBytes($claudeWiki); $copilotRel = $copilotReleased; 'TECH_DEBT.md' = $claudeAbove; 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($claudeRootLink) } -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = Get-SeedBytes $t $seedArchRel
        $claudeLeft = Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md')
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE
        [IO.File]::WriteAllText((Join-Path $t $seedArchRel), ($claudeArch -replace 'CLAUDE\.md', 'AGENTS.md'), $copilotUtf8)
        [IO.File]::WriteAllText((Join-Path $t 'docs/wiki/INDEX.md'), "# Team wiki`n`n- Our rules are in **AGENTS.md**.`n", $copilotUtf8)
        [IO.File]::WriteAllText((Join-Path $t 'SECURITY_FINDINGS.md'), "# Security Findings`n`nTriage rules: [the rules](/AGENTS.md).`n", $copilotUtf8)
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'reworded' 2>&1 | Out-Null
        $quiet = Invoke-Installer -Dist 'dotnet' -Target $t
        $quietExit = $LASTEXITCODE

        It 'CLAUDE.md mentions: an edited old docs/ARCHITECTURE.md is named on every update once no CLAUDE.md is left, and never changed' {
            Assert ($exit -eq 0 -and $dryExit -eq 0 -and $rerunExit -eq 0 -and $quietExit -eq 0) "an installer run failed: $dryExit $exit $rerunExit $quietExit. Output:`n$out"
            Assert (($claudeArch -split "`n" | Where-Object { $_ -match 'CLAUDE\.md' }).Count -eq 10 -and -not $claudeLeft) "calibration: the fixture does not name CLAUDE.md on ten lines, or the update did not remove the stub. Output:`n$out"
            Assert ($copilotUtf8.GetString($copilotReleased) -match '(?<![/.])CLAUDE\.md' -and (Get-CopilotLines $out 'NOTICE: kept \.github/copilot-instructions\.md').Count -eq 1) "calibration: the released copilot file names no CLAUDE.md, or the update did not keep it. Output:`n$out"
            Assert-BytesEqual -Expected $copilotUtf8.GetBytes($claudeArch) -Actual $after -Message "the team's docs/ARCHITECTURE.md changed. Output:`n$out"
            foreach ($run in @(@('-WhatIf', $dry), @('the update', $out), @('a second update', $rerun))) {
                $named = Get-CopilotLines $run[1] ([regex]::Escape($claudeMention))
                Assert ($named.Count -eq 1) "$($run[0]) did not name the file once. Output:`n$($run[1])"
                Assert ($named[0].Contains('This update did not change those mentions; replace each mention with AGENTS.md') -and $named[0].Contains('docs/reference.md') -and -not $named[0].Contains('rules/framework.md')) "$($run[0]) does not say what to do, or says more than it knows. Line: $($named[0])"
                Assert ((Get-CopilotLines $run[1] "MIGRATION: protected consumer carrier 'docs/wiki/INDEX\.md' names CLAUDE\.md").Count -eq 1) "$($run[0]) did not name the wiki index, whose mentions are Markdown forms. Output:`n$($run[1])"
                Assert ((Get-CopilotLines $run[1] "'\.github/copilot-instructions\.md' names CLAUDE\.md").Count -eq 0) "$($run[0]) told the released copilot file to change its mentions. Output:`n$($run[1])"
                Assert ((Get-CopilotLines $run[1] "MIGRATION: protected consumer carrier 'SECURITY_FINDINGS\.md' names CLAUDE\.md").Count -eq 1) "$($run[0]) did not name a root link to CLAUDE.md. Output:`n$($run[1])"
                Assert ((Get-CopilotLines $run[1] "'TECH_DEBT\.md' names CLAUDE\.md").Count -eq 0) "$($run[0]) named the CLAUDE.md above the repository. Output:`n$($run[1])"
            }
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'LEARNINGS\.md'[^\r\n]*CLAUDE\.md").Count -eq 0) "the history in LEARNINGS.md was named. Output:`n$out"
            Assert ((Get-CopilotLines $quiet 'names CLAUDE\.md').Count -eq 0) "a file with no mention left was named. Output:`n$quiet"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $t = New-SeedConsumer -Files @{ $seedArchRel = $copilotUtf8.GetBytes($claudeArch); 'CLAUDE.md' = $copilotUtf8.GetBytes("# Claude notes`n`nRun the API tests before a commit.`n") } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'CLAUDE.md mentions: beside a team CLAUDE.md the update keeps, an old docs/ARCHITECTURE.md naming it is not named' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md')) -and (Get-CopilotLines $out 'NOTICE: kept CLAUDE\.md').Count -eq 1) "calibration: the team CLAUDE.md was not kept. Output:`n$out"
            Assert ((Get-CopilotLines $out 'names CLAUDE\.md').Count -eq 0) "a mention of the CLAUDE.md that stays was named. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A CRLF copy no commit holds: saved byte for byte under seed-files/ before it is replaced, and the new file is CRLF.
& {
    $crlf = $copilotUtf8.GetBytes($copilotUtf8.GetString($seedArchOld).Replace("`n", "`r`n"))
    $t = New-SeedConsumer -Files @{ $seedArchRel = $crlf }
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $saved = Join-Path $t '.claude/framework-update-backup/seed-files/docs/ARCHITECTURE.md'

        It 'old seed files: a CRLF old docs/ARCHITECTURE.md no commit holds is saved byte for byte, then replaced with CRLF endings' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy was saved. Output:`n$out"
            Assert-BytesEqual -Expected $crlf -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the file byte for byte. Output:`n$out"
            $now = $copilotUtf8.GetString((Get-SeedBytes $t $seedArchRel))
            Assert ($now -ceq $copilotUtf8.GetString($seedArchNew).Replace("`r`n", "`n").Replace("`n", "`r`n")) "the new file is not this release's text with CRLF endings. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md: [^\r\n]*A copy of the file before this update goes to \.claude/framework-update-backup/seed-files/docs/ARCHITECTURE\.md\.').Count -eq 1) "the NOTICE does not say where the copy goes. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# SECURITY_FINDINGS.md as an old seed names the retired /security-review: replaced, and no MIGRATION line names it; a copy with
# a team row that itself names /security-review is not replaced whole, gets its old seed lines reworded, and keeps the MIGRATION
# line its team row earns.
& {
    $secRel = 'SECURITY_FINDINGS.md'
    $secOld = Get-CopilotReleasedBytes "v0.85.0:dist/dotnet/$secRel"
    $secTeam = [byte[]]($secOld + $copilotUtf8.GetBytes("`n| SF-1 | High | Team row, found by ``/security-review`` |`n"))
    $to = New-SeedConsumer -Files @{ $secRel = $secOld } -Git
    $tt = New-SeedConsumer -Files @{ $secRel = $secTeam } -Git
    try {
        $outO = Invoke-Installer -Dist 'dotnet' -Target $to
        $exitO = $LASTEXITCODE
        $outT = Invoke-Installer -Dist 'dotnet' -Target $tt
        $exitT = $LASTEXITCODE

        # The team's copy is not replaced whole; its two old /security-review seed lines and its placeholder row get this release's
        # wording (B-573, the old seed lines cases below), and the team's own row keeps the MIGRATION line.
        $secTeamExpected = $copilotUtf8.GetBytes($copilotUtf8.GetString($secTeam).Replace('> Managed by `/security-review`.', '> Managed by `/security-gate`.').Replace('> Run `/security-review` to add new findings.', '> Run `/security-gate` to add new findings.').Replace('_Run `/security-review` to populate_', '_Run `/security-gate` to populate_'))
        It 'old seed files: an old SECURITY_FINDINGS.md is replaced with no MIGRATION line; a copy with a team row naming /security-review is not replaced, gets its seed lines reworded and keeps the MIGRATION line' {
            Assert ($exitO -eq 0) "update exited ${exitO}: $outO"
            Assert-BytesEqual -Expected ([IO.File]::ReadAllBytes((Join-Path $repoRoot "dist/dotnet/$secRel"))) -Actual (Get-SeedBytes $to $secRel) -Message "the old seed was not replaced. Output:`n$outO"
            Assert ((Get-CopilotLines $outO 'NOTICE: replacing SECURITY_FINDINGS\.md:').Count -eq 1) "expected one NOTICE. Output:`n$outO"
            Assert ((Get-CopilotLines $outO "MIGRATION: [^\r\n]*'SECURITY_FINDINGS\.md'").Count -eq 0) "a MIGRATION line names the replaced file. Output:`n$outO"
            Assert ($exitT -eq 0) "update exited ${exitT}: $outT"
            Assert-BytesEqual -Expected $secTeamExpected -Actual (Get-SeedBytes $tt $secRel) -Message "the team's copy is not its old bytes with only the three seed lines reworded. Output:`n$outT"
            Assert ((Get-CopilotLines $outT 'replacing SECURITY_FINDINGS\.md').Count -eq 0) "the team's copy was announced as replaced. Output:`n$outT"
            Assert ((Get-CopilotLines $outT "MIGRATION: [^\r\n]*'SECURITY_FINDINGS\.md'").Count -ge 1) "the team's copy lost its MIGRATION line. Output:`n$outT"
        }
    } finally { Remove-Item -Recurse -Force $to, $tt -ErrorAction SilentlyContinue }
}

# A read-only old copy is kept with one CANT-VERIFY line.
& {
    $t = New-SeedConsumer -Files @{ $seedArchRel = $seedArchOld }
    try {
        (Get-Item -LiteralPath (Join-Path $t $seedArchRel)).IsReadOnly = $true
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed files: a read-only old docs/ARCHITECTURE.md is kept byte for byte with one CANT-VERIFY line' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $seedArchOld -Actual (Get-SeedBytes $t $seedArchRel) -Message "the read-only file changed. Output:`n$out"
            Assert ((Get-CopilotLines $out 'CANT-VERIFY: docs/ARCHITECTURE\.md could not be opened for writing').Count -eq 1) "expected one CANT-VERIFY line. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md').Count -eq 0) "a replacement was announced. Output:`n$out"
        }
    } finally {
        Get-ChildItem -LiteralPath $t -Recurse -Force -File -ErrorAction SilentlyContinue | ForEach-Object { $_.IsReadOnly = $false }
        Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
    }
}

# Both save names already hold other content, outside Git: the file is kept with one CANT-VERIFY line, and being kept it keeps
# its MIGRATION lines, as a read-only copy does.
& {
    $savedRoot = '.claude/framework-update-backup/seed-files/docs'
    $digest16 = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($seedArchOld))).Replace('-', '').ToLowerInvariant().Substring(0, 16)
    $t = New-SeedConsumer -Files @{ $seedArchRel = $seedArchOld; "$savedRoot/ARCHITECTURE.md" = $copilotUtf8.GetBytes("other`n"); "$savedRoot/ARCHITECTURE.$digest16.md" = $copilotUtf8.GetBytes("other2`n") }
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed files: an old docs/ARCHITECTURE.md with nowhere to be saved is kept with one CANT-VERIFY line and keeps its MIGRATION lines' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $seedArchOld -Actual (Get-SeedBytes $t $seedArchRel) -Message "the file changed. Output:`n$out"
            Assert ((Get-CopilotLines $out 'CANT-VERIFY: docs/ARCHITECTURE\.md has nowhere to be saved').Count -eq 1) "expected one CANT-VERIFY line. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md').Count -eq 0) "a replacement was announced. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'docs/ARCHITECTURE\.md'[^\r\n]*'/security-review'").Count -eq 1) "the kept file lost its MIGRATION line about /security-review. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -Reinstall replaces a committed old seed as a plain update does: it takes CLAUDE.md away, and the old texts still name it. It
# names its commit, whose printed line gives the old bytes back, and writes no backup folder.
& {
    $t = New-SeedConsumer -Files @{ $seedArchRel = $seedArchOld } -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -Reinstall
        $exit = $LASTEXITCODE

        It 'old seed files: -Reinstall replaces a committed old docs/ARCHITECTURE.md with this release''s text and names the commit that gives it back' {
            Assert ($exit -eq 0) "-Reinstall exited ${exit}: $out"
            Assert ($out -match 'mode: reinstall') "calibration: not a reinstall. Output:`n$out"
            Assert-BytesEqual -Expected $seedArchNew -Actual (Get-SeedBytes $t $seedArchRel) -Message "docs/ARCHITECTURE.md is not this release's text. Output:`n$out"
            Assert ($out -match '(?m)^PLAN replace docs/ARCHITECTURE\.md\r?$') "the plan does not name the file as replaced. Output:`n$out"
            $notice = Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md: '
            Assert ($notice.Count -eq 1) "expected one NOTICE. Output:`n$out"
            Assert ($notice[0].Contains("The file before this reinstall is in commit $head")) "the NOTICE does not name the reinstall and commit $head. Line: $($notice[0])"
            $printed = [regex]::Match($notice[0], "git -C '([^']+)' show (\S+)  prints it")
            Assert $printed.Success "the NOTICE prints no git show line. Line: $($notice[0])"
            Assert-BytesEqual -Expected $seedArchOld -Actual (Get-B469ShowBytes -Target $printed.Groups[1].Value -Spec $printed.Groups[2].Value) -Message "the printed line does not give the old bytes back. Line: $($notice[0])"
            Assert ((Get-CopilotLines $out "^\s*replaced: docs/ARCHITECTURE\.md \(original in commit $head\)\.").Count -eq 1) "no summary line names the commit. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'docs/ARCHITECTURE\.md'").Count -eq 0) "a MIGRATION line names the replaced file. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "-Reinstall wrote a backup folder. Output:`n$out"
            Assert ((Get-CopilotLines $out 'recover from Git').Count -eq 0) "-Reinstall printed a plain update's recover line. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -Reinstall saves no copy, so an old seed its commit does not hold (Git ignores it; the tree is clean) keeps its bytes, with one
# CANT-VERIFY line that says how to get it replaced, and being kept it keeps its MIGRATION lines.
& {
    $t = New-SeedConsumer -Files @{} -Git
    try {
        [IO.File]::WriteAllText((Join-Path $t '.git/info/exclude'), "/docs/ARCHITECTURE.md`n", $copilotUtf8)
        $head = (& git -C $t rev-parse HEAD).Trim()
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $t $seedArchRel)) | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $t $seedArchRel), $seedArchOld)
        $status = (& git -C $t status --porcelain --untracked-files=all | Out-String).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -Reinstall
        $exit = $LASTEXITCODE

        It 'old seed files: -Reinstall keeps an old docs/ARCHITECTURE.md its commit does not hold, with one CANT-VERIFY line and no saved copy' {
            Assert ($status -eq '') "calibration: the tree is not clean: $status"
            Assert ($exit -eq 0) "-Reinstall exited ${exit}: $out"
            Assert ($out -match 'mode: reinstall') "calibration: not a reinstall. Output:`n$out"
            Assert-BytesEqual -Expected $seedArchOld -Actual (Get-SeedBytes $t $seedArchRel) -Message "-Reinstall changed a file no commit holds. Output:`n$out"
            $cant = Get-CopilotLines $out "CANT-VERIFY: docs/ARCHITECTURE\.md is not in commit $head as it is on disk"
            Assert ($cant.Count -eq 1) "expected one CANT-VERIFY line. Output:`n$out"
            Assert ($cant[0].Contains('so this reinstall left it as it is') -and $cant[0].Contains('run the installer again without -Reinstall')) "the line does not say what to do. Line: $($cant[0])"
            Assert ((Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md|replaced: docs/ARCHITECTURE\.md|^PLAN replace docs/ARCHITECTURE\.md').Count -eq 0) "a replacement was announced. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "-Reinstall wrote a backup folder. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'docs/ARCHITECTURE\.md'[^\r\n]*'/security-review'").Count -eq 1) "the kept file lost its MIGRATION line about /security-review. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A brownfield install (no stamp, AI tooling present) does not replace an old seed on this account.
& {
    $t = Join-Path ([IO.Path]::GetTempPath()) "seed-bf-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs') | Out-Null
    [IO.File]::WriteAllText((Join-Path $t 'CLAUDE.md'), "# Acme`n`nTeam text.`n", $copilotUtf8)
    [IO.File]::WriteAllBytes((Join-Path $t $seedArchRel), $seedArchOld)
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed files: a brownfield install prints no replacement of an old docs/ARCHITECTURE.md' {
            Assert ($exit -eq 0) "brownfield install exited ${exit}: $out"
            Assert ($out -match 'mode: brownfield|mode=brownfield') "calibration: not a brownfield install. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: replacing docs/ARCHITECTURE\.md|replaced: docs/ARCHITECTURE\.md').Count -eq 0) "a brownfield install replaced it on this account. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573: the header comment AGENTS.md opens with repeats version and applied from .claude/framework-version.json, and
# template-checks fails on drift. A plain update brings a header in the shipped shape in step and rewords the old helper line;
# a header in another shape is left and named; -WhatIf and -Reinstall change nothing on this account.
$stampIncoming = Get-Content -Raw -LiteralPath (Join-Path $repoRoot 'dist/dotnet/.claude/framework-version.json') | ConvertFrom-Json
$stampSeed = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/AGENTS.md')))
$stampHelper = '  An update keeps these fields in step with .claude/framework-version.json.'
$stampNoticePattern = 'NOTICE: AGENTS\.md header: version and applied brought in step with \.claude/framework-version\.json'
$stampShapePattern = 'NOTICE: AGENTS\.md header: the comment AGENTS\.md opens with is not in the shape the framework ships'
# The current seed one release behind, with CRLF endings: only the two values differ from what the update should leave.
$stampBehindText = $stampSeed.Replace("  version: $($stampIncoming.version)", '  version: 0.99.0').Replace("  applied: $($stampIncoming.applied)", '  applied: 2026-11-20').Replace("`r`n", "`n").Replace("`n", "`r`n")
function New-StampConsumer {
    param([byte[]]$Agents, [byte[]]$Claude, [string]$Stamp = "{`"version`": `"0.99.0`"}`n", [switch]$Git)
    $t = Join-Path ([IO.Path]::GetTempPath()) "stamp-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
    if ($null -eq $Claude) { $Claude = (Get-ReleasedStubBytes) }
    [IO.File]::WriteAllBytes((Join-Path $t 'CLAUDE.md'), $Claude)
    [IO.File]::WriteAllBytes((Join-Path $t 'AGENTS.md'), $Agents)
    [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), $Stamp, $copilotUtf8)
    if ($Git) {
        & git -C $t init -q 2>&1 | Out-Null
        & git -C $t config user.email 'fixture@example.test'
        & git -C $t config user.name 'Fixture'
        & git -C $t config core.autocrlf false
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team files' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'calibration: could not commit the stamp consumer' }
    }
    return $t
}

# A v0.85.0 install (CLAUDE.md holds the instructions and the stamp, AGENTS.md is the generated mirror), committed: the layout
# move's AGENTS.md carries this release's stamp and helper line, and the target's own health check no longer reports drift.
& {
    $t = New-StampConsumer -Agents (Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/AGENTS.md') -Claude (Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/CLAUDE.md') -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $head = @([IO.File]::ReadAllLines((Join-Path $t 'AGENTS.md')) | Select-Object -First 10)
        $check = & (Get-PsExe) -NoProfile -File (Join-Path $t 'scripts/docs-sync-check.ps1') 2>&1 | Out-String

        It 'header stamp: an update of a v0.85.0 install brings the AGENTS.md header in step, and docs-sync-check reports no version-stamp drift' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($head -ccontains "  version: $($stampIncoming.version)" -and $head -ccontains "  applied: $($stampIncoming.applied)") "the AGENTS.md header is not this release's stamp: $($head -join ' | '). Output:`n$out"
            Assert ($head -ccontains $stampHelper) "the AGENTS.md header has not the new helper line: $($head -join ' | ')"
            Assert ((Get-CopilotLines $out "$stampNoticePattern \(0\.85\.0 -> $([regex]::Escape($stampIncoming.version))\)\.").Count -eq 1) "expected one header NOTICE. Output:`n$out"
            Assert ((Get-CopilotLines $out '^\s*(moved|cleaned): AGENTS\.md|^\s*moved: CLAUDE\.md -> AGENTS\.md').Count -le 2 -and (Get-CopilotLines $out '^\s*cleaned: AGENTS\.md').Count -le 1) "more than one summary line for AGENTS.md. Output:`n$out"
            Assert ($check -notmatch 'version-stamp drift') "docs-sync-check still reports version-stamp drift:`n$check"
            Assert ($check -match 'version stamps in sync') "calibration: docs-sync-check did not reach the stamp check:`n$check"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# The current layout one release behind, CRLF, outside Git: -WhatIf names it and changes nothing; the update changes only the
# two values, every other byte stays, and the original is saved once.
& {
    $before = $copilotUtf8.GetBytes($stampBehindText)
    $t = New-StampConsumer -Agents $before
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $dryBytes = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
        $dryBackup = Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup')
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $expected = $stampSeed.Replace("`r`n", "`n").Replace("`n", "`r`n")
        $saved = Join-Path $t '.claude/framework-update-backup/instruction-files/AGENTS.md'

        It 'header stamp: an update of a current-layout install one release behind changes only version and applied, keeping CRLF' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -ceq $expected) "AGENTS.md is not the old text with only the two values changed. Output:`n$out"
            Assert ((Get-CopilotLines $out "$stampNoticePattern \(0\.99\.0 -> $([regex]::Escape($stampIncoming.version))\)").Count -eq 1) "expected one header NOTICE. Output:`n$out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy of the original was saved. Output:`n$out"
            Assert-BytesEqual -Expected $before -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the original byte for byte. Output:`n$out"
            Assert ((Get-CopilotLines $out '^\s*cleaned: AGENTS\.md; brought the header stamp in step \(original in \.claude/framework-update-backup/instruction-files/AGENTS\.md\)\.').Count -eq 1) "expected one summary line. Output:`n$out"
        }

        It 'header stamp: -WhatIf names the header change and changes nothing' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert ((Get-CopilotLines $dry $stampNoticePattern).Count -eq 1) "-WhatIf does not name the header change. Output:`n$dry"
            Assert-BytesEqual -Expected $before -Actual $dryBytes -Message "-WhatIf changed AGENTS.md. Output:`n$dry"
            Assert (-not $dryBackup) "-WhatIf wrote a backup folder. Output:`n$dry"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A header already in step: AGENTS.md is not written and nothing is said about it.
& {
    $current = $copilotUtf8.GetBytes($stampSeed)
    $t = New-StampConsumer -Agents $current
    try {
        $agentsPath = Join-Path $t 'AGENTS.md'
        [IO.File]::SetLastWriteTimeUtc($agentsPath, [datetime]::new(2001, 1, 1, 0, 0, 0, [DateTimeKind]::Utc))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'header stamp: a header already in step leaves AGENTS.md unwritten and unmentioned' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $current -Actual ([IO.File]::ReadAllBytes($agentsPath)) -Message "AGENTS.md changed. Output:`n$out"
            Assert ([IO.File]::GetLastWriteTimeUtc($agentsPath).Year -eq 2001) "AGENTS.md was written. Output:`n$out"
            Assert ((Get-CopilotLines $out 'AGENTS\.md header|cleaned: AGENTS\.md').Count -eq 0) "the update printed a line about the header. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A team-reshaped header (its version: line moved below line 10, or the comment opened differently): untouched, one NOTICE.
& {
    $belowTen = "<!--`nai-tech-lead-framework`n  applied: 2026-11-20`n-->`n# Acme`n`n1`n2`n3`n4`n5`n  version: 0.99.0`n"
    $opened = "<!-- ai-tech-lead-framework`n  version: 0.99.0`n  applied: 2026-11-20`n-->`n# Acme`n"
    $runs = foreach ($text in @($belowTen, $opened)) {
        $bytes = $copilotUtf8.GetBytes($text)
        $t = New-StampConsumer -Agents $bytes
        try {
            $o = Invoke-Installer -Dist 'dotnet' -Target $t
            [pscustomobject]@{ Exit = $LASTEXITCODE; Out = $o; Before = $bytes; After = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')) }
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }

    It 'header stamp: a team-reshaped AGENTS.md header is left byte for byte with one NOTICE naming the hand step' {
        foreach ($run in $runs) {
            Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
            Assert-BytesEqual -Expected $run.Before -Actual $run.After -Message "the reshaped header changed. Output:`n$($run.Out)"
            $lines = Get-CopilotLines $run.Out $stampShapePattern
            Assert ($lines.Count -eq 1 -and $lines[0].Contains('docs/upgrade-checklist.md')) "expected one NOTICE naming docs/upgrade-checklist.md. Output:`n$($run.Out)"
            Assert ((Get-CopilotLines $run.Out $stampNoticePattern).Count -eq 0) "the update says it brought the header in step. Output:`n$($run.Out)"
        }
    }
}

# Two headers template-checks reads differently from the shipped shape: a version: line inside the comment above the marker
# (template-checks reads that one), and version and applied inside a comment that closes only after line 10 (template-checks
# reads the first 10 lines). Each is left byte for byte with one NOTICE, never a NOTICE that says the header is in step.
& {
    $aboveMarker = "<!--`n  version: 0.42.0`nai-tech-lead-framework`n  version: 0.99.0`n  applied: 2026-11-20`n-->`n# Acme`n"
    $pastTen = "<!--`nai-tech-lead-framework`n  x1`n  x2`n  x3`n  x4`n  x5`n  x6`n  x7`n  x8`n  version: 0.99.0`n  applied: 2026-11-20`n-->`n# Acme`n"
    # Two version: lines after the marker: template-checks reads the first, so the shipped shape holds exactly one.
    $twoVersions = "<!--`nai-tech-lead-framework`n  version: 0.99.0`n  version: 0.99.0`n  applied: 2026-11-20`n-->`n# Acme`n"
    # Two applied: lines: template-checks does not read applied, but a header with two is not the shape the framework ships.
    $twoApplied = "<!--`nai-tech-lead-framework`n  version: 0.99.0`n  applied: 2026-11-20`n  applied: 2026-11-21`n-->`n# Acme`n"
    $runs = @{}
    foreach ($case in @(@('above', $aboveMarker), @('pastTen', $pastTen), @('two', $twoVersions), @('twoApplied', $twoApplied))) {
        $bytes = $copilotUtf8.GetBytes($case[1])
        $t = New-StampConsumer -Agents $bytes
        try {
            $o = Invoke-Installer -Dist 'dotnet' -Target $t
            $runs[$case[0]] = [pscustomobject]@{ Exit = $LASTEXITCODE; Out = $o; Before = $bytes; After = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')) }
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
    $assertLeft = {
        param($run)
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert-BytesEqual -Expected $run.Before -Actual $run.After -Message "the header changed. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out $stampShapePattern).Count -eq 1) "expected one NOTICE naming the hand step. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out $stampNoticePattern).Count -eq 0) "the update says it brought the header in step. Output:`n$($run.Out)"
    }

    It 'header stamp: a version line inside the comment above the marker leaves AGENTS.md byte for byte with one NOTICE' { & $assertLeft $runs['above'] }

    It 'header stamp: version and applied inside the comment past line 10 leave AGENTS.md byte for byte with one NOTICE' { & $assertLeft $runs['pastTen'] }

    It 'header stamp: a header with two version lines leaves AGENTS.md byte for byte with one NOTICE' {
        & $assertLeft $runs['two']
        Assert ((Get-CopilotLines $runs['two'].Out "$stampShapePattern[^\r\n]*scripts/template-checks\.ps1 reports the stamp as missing or out of step\.").Count -eq 1) "the NOTICE does not say what template-checks reports. Output:`n$($runs['two'].Out)"
    }

    It 'header stamp: a header with two applied lines leaves AGENTS.md byte for byte with one NOTICE' { & $assertLeft $runs['twoApplied'] }
}

# Values already in step, only the old helper line (0.90.0 to 0.99.1) left: the update rewords that line and says so, and no line
# claims the values moved.
& {
    $oldHelperText = $stampSeed.Replace($stampHelper, '  After a framework update, copy these fields from .claude/framework-version.json.')
    # A seed without the new helper line cannot be set up; the case fails with this message instead of stopping the file.
    $setupFailure = if ($oldHelperText -ceq $stampSeed) { 'calibration: the seed has no helper line to replace' } else { $null }
    $t = $null
    try {
        if (-not $setupFailure) {
            $before = $copilotUtf8.GetBytes($oldHelperText)
            $t = New-StampConsumer -Agents $before
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $exit = $LASTEXITCODE
            $after = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        }

        It 'header stamp: an in-step header with the old helper line gets the new line and no claim that the values moved' {
            Assert (-not $setupFailure) $setupFailure
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($after -ceq $stampSeed) "AGENTS.md is not the seed with the new helper line. Output:`n$out"
            Assert ((Get-CopilotLines $out $stampNoticePattern).Count -eq 0) "a line says version and applied were brought in step. Output:`n$out"
            $line = Get-CopilotLines $out '^\s*NOTICE: AGENTS\.md header: the line under the version stamp now says the update keeps the stamp in step; a copy of the file before this update goes to \.claude/framework-update-backup/instruction-files/AGENTS\.md\.\s*$'
            Assert ($line.Count -eq 1) "expected one NOTICE about the helper line, with where the original is. Output:`n$out"
        }
    } finally { if ($t) { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue } }
}

# The line clean-up of a v0.90.0 AGENTS.md (retired skill lines) ends in CANT-VERIFY because both save names already hold other
# content, outside Git: the stamp step does not write the file either, and nothing claims the header was brought in step.
& {
    $before = Get-CopilotReleasedBytes 'v0.90.0:dist/dotnet/AGENTS.md'
    $digest16 = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($before))).Replace('-', '').ToLowerInvariant().Substring(0, 16)
    $t = New-StampConsumer -Agents $before
    $savedRoot = Join-Path $t '.claude/framework-update-backup/instruction-files'
    New-Item -ItemType Directory -Force -Path $savedRoot | Out-Null
    [IO.File]::WriteAllText((Join-Path $savedRoot 'AGENTS.md'), "other`n", $copilotUtf8)
    [IO.File]::WriteAllText((Join-Path $savedRoot "AGENTS.$digest16.md"), "other2`n", $copilotUtf8)
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'header stamp: when the line clean-up has nowhere to save AGENTS.md, the stamp step leaves it byte for byte and claims nothing' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-CopilotLines $out 'CANT-VERIFY: AGENTS\.md holds old copies of the framework rules, but this update has nowhere to save the file').Count -eq 1) "calibration: the line clean-up did not end in CANT-VERIFY. Output:`n$out"
            Assert-BytesEqual -Expected $before -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md changed. Output:`n$out"
            Assert ((Get-CopilotLines $out "$stampNoticePattern|brought the header stamp in step|the line under the version stamp now says").Count -eq 0) "a line claims the header was brought in step. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -Reinstall decides AGENTS.md as before (this one goes to docs/pre-adoption/ for /adopt, byte for byte); the header step
# neither writes it nor says anything.
& {
    $before = $copilotUtf8.GetBytes($stampBehindText)
    $t = New-StampConsumer -Agents $before -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -Reinstall
        $exit = $LASTEXITCODE
        $kept = @(Get-ChildItem -LiteralPath (Join-Path $t 'docs/pre-adoption') -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) -ceq [Convert]::ToBase64String($before) })

        It 'header stamp: -Reinstall leaves the old AGENTS.md header as it is and prints no header line' {
            Assert ($exit -eq 0) "-Reinstall exited ${exit}: $out"
            Assert ($out -match 'mode: reinstall') "calibration: not a reinstall. Output:`n$out"
            Assert ($kept.Count -eq 1) "the old AGENTS.md is not kept byte for byte under docs/pre-adoption/. Output:`n$out"
            Assert ((Get-CopilotLines $out 'AGENTS\.md header').Count -eq 0) "-Reinstall printed a header line. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A target for the B-573 cases below: an old layout (Agents and Claude, with Stamp) or the current one, plus Files, optionally committed.
function New-ScanConsumer {
    param([byte[]]$Agents, [byte[]]$Claude, [string]$Stamp, [hashtable]$Files, [switch]$Git)
    $t = if ($null -ne $Claude) { New-StampConsumer -Agents $Agents -Claude $Claude -Stamp $Stamp } else { New-CopilotConsumer -Copilot $null }
    if ($null -ne $Agents -and $null -eq $Claude) { [IO.File]::WriteAllBytes((Join-Path $t 'AGENTS.md'), $Agents) }
    foreach ($relative in @($(if ($Files) { $Files.Keys }))) {
        $path = Join-Path $t $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
        [IO.File]::WriteAllBytes($path, $Files[$relative])
    }
    if ($Git) {
        & git -C $t init -q 2>&1 | Out-Null
        & git -C $t config user.email 'fixture@example.test'
        & git -C $t config user.name 'Fixture'
        & git -C $t config core.autocrlf false
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team files' 2>&1 | Out-Null
    }
    return $t
}

# B-573: single lines releases from 0.76.0 shipped in a team file that this release words otherwise in the same place (the
# retired /security-review, CLAUDE.md named as the instruction file, skills mirrored to .github/skills). A plain update gives a
# line that is byte for byte such a line, trailing spaces aside, this release's line and keeps every other byte, after the last
# commit or a saved copy holds the original; a line the team reworded is never changed. A successor that only puts a current
# name for a retired one is written whatever is around it; any other keeps the old line when a team line hangs on it.
$oslSecOld1 = '> Managed by `/security-review`. Separate from TECH_DEBT.md — these carry remediation SLAs and require evidence of resolution for internal audit.'
$oslSecNew1 = '> Managed by `/security-gate`. Separate from TECH_DEBT.md — these carry remediation SLAs and require evidence of resolution for internal audit.'
$oslSecOld2 = '> Run `/security-review` to add new findings. Run `/docs-sync` to check for stale entries.'
$oslSecNew2 = '> Run `/security-gate` to add new findings. Run `/docs-sync` to check for stale entries.'
$oslPlaceholder = '| _  | _        | _        | _                                       | _Run `/security-review` to populate_ | _ | _ | _ | _ | _ | _ |'
$oslTeamRow = '| SF-1 | High | Auth | src/auth | Token not rotated | 2026-01-01 | 2026-01-31 | Open | | | |'
# The v0.85.0 register with its placeholder row replaced by a team row: the file is the team's, the two old lines are not.
$oslSecTeam = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/SECURITY_FINDINGS.md')).Replace($oslPlaceholder, $oslTeamRow)
$oslSecExpected = $oslSecTeam.Replace($oslSecOld1, $oslSecNew1).Replace($oslSecOld2, $oslSecNew2)
$oslUpdating = 'NOTICE: updating (\d+) old template lines? in '

# Committed: both lines get this release's wording, the team row and every other byte stay, and the NOTICE names the commit,
# whose printed line gives the old bytes back.
& {
    $before = $copilotUtf8.GetBytes($oslSecTeam)
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $before } -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md'))

        It 'old seed lines: a committed SECURITY_FINDINGS.md with a team row gets today''s two /security-gate lines, every other byte kept, and the NOTICE names the commit' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($oslSecTeam.Contains($oslSecOld1) -and $oslSecTeam.Contains($oslSecOld2) -and $oslSecTeam.Contains($oslTeamRow)) 'calibration: the fixture lacks the two old lines or the team row'
            Assert ($after -ceq $oslSecExpected) "SECURITY_FINDINGS.md is not the old file with only the two lines reworded. Output:`n$out"
            $notice = Get-CopilotLines $out "${oslUpdating}SECURITY_FINDINGS\.md to this release's wording \(the retired /security-review command, now /security-gate\)"
            Assert ($notice.Count -eq 1 -and $notice[0] -match "${oslUpdating}SECURITY_FINDINGS" -and $Matches[1] -eq '2') "expected one NOTICE counting 2 lines. Output:`n$out"
            Assert ($notice[0].Contains($head)) "the NOTICE does not name commit ${head}: $($notice[0])"
            $printed = [regex]::Match($notice[0], "git -C '([^']+)' show (\S+)  prints it")
            Assert $printed.Success "the NOTICE prints no git show line: $($notice[0])"
            Assert-BytesEqual -Expected $before -Actual (Get-B469ShowBytes -Target $printed.Groups[1].Value -Spec $printed.Groups[2].Value) -Message "the printed line does not give the old bytes back: $($notice[0])"
            Assert ((Get-CopilotLines $out "^\s*cleaned: SECURITY_FINDINGS\.md; updated 2 old template lines \(original in commit $head\)\.").Count -eq 1) "no summary line names the commit. Output:`n$out"
            Assert ((Get-CopilotLines $out 'consumer-owned content files left untouched [^\r\n]*SECURITY_FINDINGS\.md').Count -eq 0) "the file is still listed as left untouched. Output:`n$out"
        }

        It 'old seed lines: after the update no MIGRATION line names /security-review in the reworded SECURITY_FINDINGS.md' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not $after.Contains('/security-review')) "calibration: the file still names /security-review. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'SECURITY_FINDINGS\.md'[^\r\n]*'/security-review'").Count -eq 0) "a MIGRATION line asks for a change this update made. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# One of the two lines reworded by the team: that line stays and is not mentioned; the other still gets this release's wording.
& {
    $reworded = '> Managed by `/security-review` and our own weekly triage.'
    $text = $oslSecTeam.Replace($oslSecOld1, $reworded)
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($text) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md'))

        It 'old seed lines: a line the team reworded stays and is not mentioned, and the other old line still changes' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($after -ceq $text.Replace($oslSecOld2, $oslSecNew2)) "the file is not the team's text with only the other line reworded. Output:`n$out"
            $notice = Get-CopilotLines $out "${oslUpdating}SECURITY_FINDINGS\.md"
            Assert ($notice.Count -eq 1 -and $notice[0] -match 'updating 1 old template line in') "expected one NOTICE counting 1 line. Output:`n$out"
            Assert (-not $notice[0].Contains('weekly triage')) "the NOTICE mentions the reworded line: $($notice[0])"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md (v0.85.0), each with a team line right under the old line: a rename
# needs no hanging-line guard, so the old line gets this release's and the team line stays where it is.
& {
    $fcOld = '> **Precedence**: If `FRAMEWORK-CONTEXT.md` and `CLAUDE.md` disagree on a convention, **`CLAUDE.md` (this repo''s authoritative source) wins** — but the agent must flag the contradiction. Framework-level conventions are baseline; per-repo conventions can diverge with rationale.'
    $fcNew = '> **Precedence**: If `FRAMEWORK-CONTEXT.md` and `AGENTS.md` disagree on a convention, **`AGENTS.md` (this repo''s authoritative source) wins** — but the agent must flag the contradiction. Framework-level conventions are baseline; per-repo conventions can diverge with rationale.'
    $adOld = 'Append-only ADR log. Entries are added by the `create-adr` skill (format: `## ADR-NNN: <title>` with Date / Status / Decision / Context / Alternatives considered / Consequences). The one-line index lives in `CLAUDE.md > Architecture Decisions`.'
    $adNew = 'Append-only ADR log. Entries are added by the `create-adr` skill (format: `## ADR-NNN: <title>` with Date / Status / Decision / Context / Alternatives considered / Consequences). The one-line index lives in `AGENTS.md > Architecture Decisions`.'
    $fcTeamLine = '> Our platform team settles any conflict in the weekly sync.'
    $adTeamLine = 'Decisions before 2026 live in the old wiki.'
    $fcText = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/FRAMEWORK-CONTEXT.md')).Replace("$fcOld`n", "$fcOld`n$fcTeamLine`n")
    $fcNewLines = [IO.File]::ReadAllText((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'), $copilotUtf8).Split([char]10)
    $fcOldMaint = (@($fcText.Split([char]10) | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $fcNewMaint = (@($fcNewLines | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $fcOldVer = (@($fcText.Split([char]10) | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $fcNewVer = (@($fcNewLines | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $adText = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/docs/architecture-decisions.md')).Replace("$adOld`n", "$adOld`n$adTeamLine`n")
    # The current layout: the CLAUDE.md stub, and an AGENTS.md with its Architecture Decisions section, which holds the instructions.
    $agentsAd = $copilotUtf8.GetBytes("# Acme`n`n## Conventions`n`nTeam text.`n`n## Architecture Decisions`n`n- ADR-001: we keep one ADR log.`n")
    $t = New-SeedConsumer -Files @{ 'AGENTS.md' = $agentsAd; 'FRAMEWORK-CONTEXT.md' = $copilotUtf8.GetBytes($fcText); 'docs/architecture-decisions.md' = $copilotUtf8.GetBytes($adText) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md get today''s line, and a team line right under it stays where it is' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($fcText.Contains("$fcOld`n$fcTeamLine`n") -and $adText.Contains("$adOld`n$adTeamLine`n")) 'calibration: the fixtures lack the old line with the team line under it'
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md')) -ceq $fcText.Replace($fcOldMaint, $fcNewMaint).Replace($fcOld, $fcNew).Replace($fcOldVer, $fcNewVer)) "FRAMEWORK-CONTEXT.md is not the old file with only the old header lines reworded. Output:`n$out"
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'docs/architecture-decisions.md')) -ceq $adText.Replace($adOld, $adNew)) "docs/architecture-decisions.md is not the old file with only the old line reworded. Output:`n$out"
            Assert ((Get-CopilotLines $out "updating 3 old template lines in FRAMEWORK-CONTEXT\.md to this release's wording").Count -eq 1) "expected one NOTICE for FRAMEWORK-CONTEXT.md. Output:`n$out"
            Assert ((Get-CopilotLines $out "updating 1 old template line in docs/architecture-decisions\.md to this release's wording \(CLAUDE\.md as the file that holds the instructions, now AGENTS\.md\)").Count -eq 1) "expected one NOTICE for docs/architecture-decisions.md. Output:`n$out"
            Assert ((Get-CopilotLines $out 'kept old template text').Count -eq 0) "a rename was held by the hanging-line guard. Output:`n$out"
            Assert ((Get-CopilotLines $out 'names CLAUDE\.md').Count -eq 0) "a file whose CLAUDE.md line this update rewords was named. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# Field report 2026-12-05: a wiki entry no longer carries a draft line, so the index sentence that promised one (0.84.0 to
# 1.0.1) gets this release's. A v1.0.1 index with a team entry under the table: only that line changes; the line above it, which
# both wordings continue, the entry and every other byte stay.
& {
    $wikiOld = 'created discovery entries are drafts pending PR review; their body states that status explicitly.'
    $wikiNew = 'created entries are reviewed in the pull request that adds them; `status` says how far a claim was checked against the code.'
    $wikiEntry = '- [gotcha] [orders-lock](./orders-lock.md) — the nightly orders job holds a table lock'
    $text = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.1:dist/dotnet/docs/wiki/INDEX.md')) + "`n$wikiEntry`n"
    $t = New-SeedConsumer -Files @{ 'docs/wiki/INDEX.md' = $copilotUtf8.GetBytes($text) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: a v1.0.1 wiki index with a team entry gets today''s line for the one that promised a draft line in each entry, every other byte kept' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($text.Contains("Newly`n$wikiOld`n") -and $text.EndsWith("`n$wikiEntry`n")) 'calibration: the fixture lacks the old line under its opening line, or the team entry'
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'docs/wiki/INDEX.md')) -ceq $text.Replace($wikiOld, $wikiNew)) "docs/wiki/INDEX.md is not the old file with only the old line reworded. Output:`n$out"
            Assert ((Get-CopilotLines $out "updating 1 old template line in docs/wiki/INDEX\.md to this release's wording \(a draft line promised in each new wiki entry, which no longer carries one\)").Count -eq 1) "expected one NOTICE for docs/wiki/INDEX.md. Output:`n$out"
            Assert ((Get-CopilotLines $out 'kept old template text').Count -eq 0) "the line was held by the hanging-line guard. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: SECURITY_FINDINGS.md > Findings shipped a placeholder row naming /security-review (0.76.0 to 0.94.0). A team row
# right under it does not hold it (a rename needs no hanging-line guard): the row gets this release's wording, every other byte
# stays, and no MIGRATION line then names /security-review in the file.
$oslPlaceholderNew = $oslPlaceholder.Replace('/security-review', '/security-gate')
& {
    $text = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/SECURITY_FINDINGS.md')).Replace("$oslPlaceholder`n", "$oslPlaceholder`n$oslTeamRow`n")
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($text) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md'))

        It 'old seed lines: a team row right under the old placeholder row: the row is reworded, every other byte kept, and no MIGRATION line names /security-review in the file' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($text.Contains("$oslPlaceholder`n$oslTeamRow`n")) 'calibration: the fixture lacks the placeholder row with the team row under it'
            Assert ($after -ceq $text.Replace($oslSecOld1, $oslSecNew1).Replace($oslSecOld2, $oslSecNew2).Replace($oslPlaceholder, $oslPlaceholderNew)) "SECURITY_FINDINGS.md is not the old file with only the three old lines reworded. Output:`n$out"
            Assert ((Get-CopilotLines $out "updating 3 old template lines in SECURITY_FINDINGS\.md > Findings and above its first section to this release's wording").Count -eq 1) "expected one NOTICE counting 3 lines. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: [^\r\n]*'SECURITY_FINDINGS\.md'[^\r\n]*'/security-review'").Count -eq 0) "a MIGRATION line names /security-review in the reworded file. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: the FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md lines name AGENTS.md as the file that holds the project
# instructions, so they change only when it does once the update is done. A hand-written AGENTS.md beside an old CLAUDE.md
# declines the layout move: both files stay byte for byte with nothing said about them (-WhatIf plans the same), while
# SECURITY_FINDINGS.md's lines in the same run still change. An old-layout install that is moved gets both lines.
$oslFcOld = '> **Precedence**: If `FRAMEWORK-CONTEXT.md` and `CLAUDE.md` disagree on a convention, **`CLAUDE.md` (this repo''s authoritative source) wins** — but the agent must flag the contradiction. Framework-level conventions are baseline; per-repo conventions can diverge with rationale.'
$oslFcNew = $oslFcOld.Replace('`CLAUDE.md`', '`AGENTS.md`')
$oslAdOld = 'Append-only ADR log. Entries are added by the `create-adr` skill (format: `## ADR-NNN: <title>` with Date / Status / Decision / Context / Alternatives considered / Consequences). The one-line index lives in `CLAUDE.md > Architecture Decisions`.'
$oslAdNew = $oslAdOld.Replace('`CLAUDE.md > ', '`AGENTS.md > ')
# Today's FRAMEWORK-CONTEXT.md with only Precedence reverted to $oslFcOld (plus a team section), so the tests below
# isolate the needs-instructions-in-agents gate on Precedence without firing the Maintenance/Versioning caveat rewrites.
$oslFcTeam = $copilotUtf8.GetBytes($copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'))).Replace($oslFcNew, $oslFcOld) + "`n## Team notes`n`nOur platform team owns this file.`n")
$oslAdTeam = $copilotUtf8.GetBytes($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/docs/architecture-decisions.md')) + "`n## ADR-001: Team decision`n`nWe keep one ADR log.`n")
$oslV085Stamp = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/.claude/framework-version.json'))
& {
    $files = @{ 'FRAMEWORK-CONTEXT.md' = $oslFcTeam; 'docs/architecture-decisions.md' = $oslAdTeam; 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($oslSecTeam) }
    $t = New-ScanConsumer -Agents $copilotUtf8.GetBytes("# Acme`n`n## Conventions`n`nTeam text.`n") -Claude (Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/CLAUDE.md') -Stamp $oslV085Stamp -Files $files -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: beside a hand-written AGENTS.md, FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md stay byte for byte with nothing said, and SECURITY_FINDINGS.md still changes' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-CopilotLines $out 'LAYOUT: AGENTS\.md is not the retired generated mirror').Count -eq 1) "calibration: the layout move was not declined. Output:`n$out"
            Assert ($copilotUtf8.GetString($oslFcTeam).Contains($oslFcOld) -and $copilotUtf8.GetString($oslAdTeam).Contains($oslAdOld)) 'calibration: the fixtures lack the old lines'
            Assert-BytesEqual -Expected $oslFcTeam -Actual (Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md') -Message "FRAMEWORK-CONTEXT.md changed. Output:`n$out"
            Assert-BytesEqual -Expected $oslAdTeam -Actual (Get-SeedBytes $t 'docs/architecture-decisions.md') -Message "docs/architecture-decisions.md changed. Output:`n$out"
            Assert ((Get-CopilotLines $out '^(NOTICE|CANT-VERIFY):[^\r\n]*(FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)').Count -eq 0) "a NOTICE or CANT-VERIFY line names either file. Output:`n$out"
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md')) -ceq $oslSecExpected) "SECURITY_FINDINGS.md did not get its two lines in the same run. Output:`n$out"
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert ($dry -notmatch '(?m)^PLAN replace (FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)\r?$' -and $dry -match '(?m)^PLAN replace SECURITY_FINDINGS\.md\r?$') "-WhatIf does not plan what the run does. Output:`n$dry"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
# A CLAUDE.md that still holds the instructions and names @AGENTS.md (a bare import line, or in a sentence) skips the layout
# move, but a hand-written AGENTS.md without an Architecture Decisions section does not hold them: both lines stay.
foreach ($oslMention in @(@{ Name = 'a bare @AGENTS.md line'; Line = '@AGENTS.md' }, @{ Name = 'a sentence naming @AGENTS.md'; Line = 'Codex and Copilot read our own @AGENTS.md, not this file.' })) {
    & {
        $files = @{ 'FRAMEWORK-CONTEXT.md' = $oslFcTeam; 'docs/architecture-decisions.md' = $oslAdTeam; 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($oslSecTeam) }
        $claude = $copilotUtf8.GetBytes($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/CLAUDE.md')) + "`n$($oslMention.Line)`n")
        $t = New-ScanConsumer -Agents $copilotUtf8.GetBytes("# Acme`n`n## Conventions`n`nTeam text.`n") -Claude $claude -Stamp $oslV085Stamp -Files $files -Git
        try {
            $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
            $dryExit = $LASTEXITCODE
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $exit = $LASTEXITCODE

            It "old seed lines: a CLAUDE.md holding the instructions with $($oslMention.Name), beside a hand-written AGENTS.md: FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md stay byte for byte with nothing said, and SECURITY_FINDINGS.md still changes" {
                Assert ($exit -eq 0) "update exited ${exit}: $out"
                Assert ((Get-CopilotLines $out '^\s*moved: CLAUDE\.md -> AGENTS\.md|LAYOUT: moving').Count -eq 0) "calibration: the layout move ran. Output:`n$out"
                Assert-BytesEqual -Expected $oslFcTeam -Actual (Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md') -Message "FRAMEWORK-CONTEXT.md changed. Output:`n$out"
                Assert-BytesEqual -Expected $oslAdTeam -Actual (Get-SeedBytes $t 'docs/architecture-decisions.md') -Message "docs/architecture-decisions.md changed. Output:`n$out"
                Assert ((Get-CopilotLines $out '^(NOTICE|CANT-VERIFY):[^\r\n]*(FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)').Count -eq 0) "a NOTICE or CANT-VERIFY line names either file. Output:`n$out"
                Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md')) -ceq $oslSecExpected) "SECURITY_FINDINGS.md did not get its two lines in the same run. Output:`n$out"
                Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
                Assert ($dry -notmatch '(?m)^PLAN replace (FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)\r?$' -and $dry -match '(?m)^PLAN replace SECURITY_FINDINGS\.md\r?$') "-WhatIf does not plan what the run does. Output:`n$dry"
            }
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}
# B-573 third repair: the lines follow the Architecture Decisions section. While CLAUDE.md still holds the instructions, its own
# Architecture Decisions section included, both lines stay, whatever AGENTS.md holds: one this update creates from the release's
# template (AGENTS.md deleted, CLAUDE.md naming @AGENTS.md in a sentence), or one the team wrote with that section (CLAUDE.md
# with a bare @AGENTS.md line).
foreach ($oslSplit in @(
        @{ Name = 'AGENTS.md deleted and created by this update, CLAUDE.md naming @AGENTS.md in a sentence'; Line = 'Codex reads our own @AGENTS.md, not this file.'; Agents = $null },
        @{ Name = 'a team AGENTS.md with its own Architecture Decisions section, CLAUDE.md with a bare @AGENTS.md line'; Line = '@AGENTS.md'; Agents = "# Acme`n`n## Conventions`n`nTeam text.`n`n## Architecture Decisions`n`n- ADR-001: we keep one ADR log.`n" })) {
    & {
        $files = @{ 'FRAMEWORK-CONTEXT.md' = $oslFcTeam; 'docs/architecture-decisions.md' = $oslAdTeam; 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($oslSecTeam) }
        $claudeText = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/CLAUDE.md')) + "`n$($oslSplit.Line)`n"
        $agentsText = if ($null -ne $oslSplit.Agents) { $oslSplit.Agents } else { "# placeholder`n" }
        $t = New-ScanConsumer -Agents $copilotUtf8.GetBytes($agentsText) -Claude $copilotUtf8.GetBytes($claudeText) -Stamp $oslV085Stamp -Files $files -Git
        try {
            if ($null -eq $oslSplit.Agents) {
                & git -C $t rm -q AGENTS.md 2>&1 | Out-Null
                & git -C $t commit -qm 'AGENTS.md deleted' 2>&1 | Out-Null
            }
            $agentsBefore = Test-Path -LiteralPath (Join-Path $t 'AGENTS.md')
            $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
            $dryExit = $LASTEXITCODE
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $exit = $LASTEXITCODE
            $agentsAfter = $copilotUtf8.GetString((Get-SeedBytes $t 'AGENTS.md'))

            It "old seed lines: $($oslSplit.Name): FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md stay byte for byte with nothing said, and SECURITY_FINDINGS.md still changes" {
                Assert ($exit -eq 0) "update exited ${exit}: $out"
                Assert ($agentsBefore -eq ($null -ne $oslSplit.Agents)) 'calibration: AGENTS.md is not as the layout needs before the update'
                Assert ($claudeText -cmatch '(?m)^## Architecture Decisions\r?$') 'calibration: the v0.85.0 CLAUDE.md lacks its Architecture Decisions section'
                Assert ($agentsAfter -cmatch '(?m)^## Architecture Decisions\r?$') "calibration: AGENTS.md after the update has no Architecture Decisions section. Output:`n$out"
                Assert ((Get-CopilotLines $out '^\s*moved: CLAUDE\.md -> AGENTS\.md|LAYOUT: moving').Count -eq 0) "calibration: the layout move ran. Output:`n$out"
                Assert-BytesEqual -Expected $oslFcTeam -Actual (Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md') -Message "FRAMEWORK-CONTEXT.md changed. Output:`n$out"
                Assert-BytesEqual -Expected $oslAdTeam -Actual (Get-SeedBytes $t 'docs/architecture-decisions.md') -Message "docs/architecture-decisions.md changed. Output:`n$out"
                Assert ((Get-CopilotLines $out '^(NOTICE|CANT-VERIFY):[^\r\n]*(FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)').Count -eq 0) "a NOTICE or CANT-VERIFY line names either file. Output:`n$out"
                Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md')) -ceq $oslSecExpected) "SECURITY_FINDINGS.md did not get its two lines in the same run. Output:`n$out"
                Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
                Assert ($dry -notmatch '(?m)^PLAN replace (FRAMEWORK-CONTEXT\.md|docs/architecture-decisions\.md)\r?$' -and $dry -match '(?m)^PLAN replace SECURITY_FINDINGS\.md\r?$') "-WhatIf does not plan what the run does. Output:`n$dry"
            }
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}
& {
    $files = @{ 'FRAMEWORK-CONTEXT.md' = $oslFcTeam; 'docs/architecture-decisions.md' = $oslAdTeam }
    $t = New-ScanConsumer -Agents (Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/AGENTS.md') -Claude (Get-CopilotReleasedBytes 'v0.85.0:dist/dotnet/CLAUDE.md') -Stamp $oslV085Stamp -Files $files -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: an old-layout install that is moved gets the AGENTS.md lines in FRAMEWORK-CONTEXT.md and docs/architecture-decisions.md' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-CopilotLines $out '^\s*moved: CLAUDE\.md -> AGENTS\.md').Count -eq 1) "calibration: the layout move did not run. Output:`n$out"
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md')) -ceq $copilotUtf8.GetString($oslFcTeam).Replace($oslFcOld, $oslFcNew)) "FRAMEWORK-CONTEXT.md is not the old file with only the old line reworded. Output:`n$out"
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'docs/architecture-decisions.md')) -ceq $copilotUtf8.GetString($oslAdTeam).Replace($oslAdOld, $oslAdNew)) "docs/architecture-decisions.md is not the old file with only the old line reworded. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-595: rules an earlier /bootstrap copied into AGENTS.md > Conventions from that release's docs/defaults.md (an interface for
# every injected service, fixed DI lifetimes, one test naming scheme) that this release words otherwise or no longer sets. A plain
# update gives a line that is byte for byte such a rule this release's line, or removes it where this release sets none, keeps
# every other byte and says where the line came from; a rule the team reworded is never changed, and one a team line hangs on is
# kept and named.
$cdOldDefaults = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.26.0:dist/dotnet/docs/defaults.md')) -split '\r?\n'
$cdNewDefaults = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/docs/defaults.md'))) -split '\r?\n'
$cdPick = {
    param([string[]]$Lines, [string]$Prefix)
    $hit = @($Lines | Where-Object { $_.StartsWith($Prefix, [StringComparison]::Ordinal) })
    if ($hit.Count -ne 1) { throw "calibration: $($hit.Count) lines start with $Prefix" }
    return $hit[0].TrimEnd()
}
$cdDipOld = & $cdPick $cdOldDefaults '- **DIP (mandatory'
$cdDipNew = & $cdPick $cdNewDefaults '- **DIP (see the framework rules'
$cdLifeOld = & $cdPick $cdOldDefaults '- Services: scoped.'
$cdLifeNew = & $cdPick $cdNewDefaults '- Where the project already evidences DI'
$cdNamingOld = & $cdPick $cdOldDefaults '- Test naming:'
$cdReworded = '- Services: scoped, except the cache, which is a singleton.'

# Committed: the two DI rules get this release's lines, the naming rule goes, and the team's lines and reworded rule stay.
& {
    $text = "# Acme`n`n## Conventions`n`n### Dependency Injection`n$cdDipOld`n$cdLifeOld`n- We register services in ``ServiceCollectionExtensions.cs``.`n$cdReworded`n`n### Testing`n$cdNamingOld`n- Our tests live in ``tests/Acme.Tests``.`n`n## Architecture Decisions`n`n- ADR-001: we keep one ADR log.`n"
    $expected = $text.Replace("$cdDipOld`n", "$cdDipNew`n").Replace("$cdLifeOld`n", "$cdLifeNew`n").Replace("$cdNamingOld`n", '')
    $t = New-SeedConsumer -Files @{ 'AGENTS.md' = $copilotUtf8.GetBytes($text) } -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString((Get-SeedBytes $t 'AGENTS.md'))

        It 'B-595 copied defaults: AGENTS.md > Conventions gets today''s DI rules for the copied old ones, loses the old naming rule, and keeps the team''s lines and reworded rule' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($cdDipOld -cne $cdDipNew -and $cdLifeOld -cne $cdLifeNew -and -not ($cdNewDefaults -ccontains $cdNamingOld)) 'calibration: today''s defaults still hold an old line'
            Assert ($after -ceq $expected) "AGENTS.md is not the team's file with only the three copied rules changed. Output:`n$out"
            $notice = Get-CopilotLines $out "NOTICE: updating 3 old template lines in AGENTS\.md > Conventions: 2 to this release's wording and 1 removed, as this release no longer sets it \("
            Assert ($notice.Count -eq 1) "expected one NOTICE counting 3 lines, 2 reworded and 1 removed. Output:`n$out"
            Assert ($notice[0].Contains('/bootstrap copied') -and $notice[0].Contains('docs/defaults.md')) "the NOTICE does not say /bootstrap copied the lines from docs/defaults.md: $($notice[0])"
            Assert ($notice[0].Contains($head)) "the NOTICE does not name commit ${head}: $($notice[0])"
            Assert (-not $notice[0].Contains('except the cache')) "the NOTICE mentions the reworded rule: $($notice[0])"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A team line indented under a copied rule continues it: the rule stays as it is, and the NOTICE names it, where it came from,
# and whether this release words it otherwise or no longer sets it.
& {
    $text = "# Acme`n`n## Conventions`n`n### Dependency Injection`n$cdLifeOld`n  The cache is the one exception: it is scoped per tenant.`n`n### Testing`n$cdNamingOld`n  Integration tests add the endpoint name in front.`n`n## Architecture Decisions`n`n- ADR-001: we keep one ADR log.`n"
    $t = New-SeedConsumer -Files @{ 'AGENTS.md' = $copilotUtf8.GetBytes($text) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString((Get-SeedBytes $t 'AGENTS.md'))

        It 'B-595 copied defaults: copied rules with a team line indented under each stay as they are and are named as copied, reworded or no longer set' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($after -ceq $text) "AGENTS.md changed. Output:`n$out"
            $notice = Get-CopilotLines $out 'NOTICE: kept old template text in AGENTS\.md as it is: '
            Assert ($notice.Count -eq 1) "expected one NOTICE naming the kept rule. Output:`n$out"
            Assert ($notice[0].Contains('/bootstrap copied') -and $notice[0].Contains('docs/defaults.md') -and $notice[0].Contains("'- Services: scoped.") -and $notice[0].Contains("'The cache is the one exception") -and $notice[0].Contains("'- Test naming:")) "the NOTICE does not name the rules, the lines under them and where they came from: $($notice[0])"
            Assert ($notice[0].Contains('that this release words otherwise or no longer sets')) "the NOTICE does not say one rule is worded otherwise and one no longer set: $($notice[0])"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
# Old-layout angular installs, committed: after the layout move AGENTS.md holds this release's Common Tasks lines and the
# Architecture Decisions comment line; a team line right under the old /bootstrap line (not a rename) keeps it, named.
$oslCtIntro = @('Invoke a matching skill below (read-only — no code, doc, or wiki writes until approval per framework rules) only when repository evidence satisfies its gate:')
$oslCtBootstrap = 'To retire a `/bootstrap`-generated project skill under `.claude/skills/`, delete its folder and line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`.'
$oslCtRegistersOld = '**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. Security findings come from `/security-review` and the `security-auditor` agent, not from feature work. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.'
$oslCtRegisters = '**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt; [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately via `/security-gate` — never merge them.'
$oslAdComment = '     added by the create-adr skill. Rationale: AGENTS.md loads on nearly every agent turn and'
function Get-OslSection {
    param([string]$Text, [string]$Heading)
    $in = $false
    return , @(foreach ($line in $Text.Split([char]10)) { $c = $line.TrimEnd([char]13); if ($c.StartsWith('## ')) { $in = $c -ceq $Heading; continue }; if ($in) { $c } })
}
function Invoke-OslOldLayout {
    param([string]$Tag, [scriptblock]$Edit)
    $claude = $copilotUtf8.GetString((Get-CopilotReleasedBytes "${Tag}:dist/angular/CLAUDE.md"))
    if ($Edit) { $claude = & $Edit $claude }
    $t = New-StampConsumer -Agents (Get-CopilotReleasedBytes "${Tag}:dist/angular/AGENTS.md") -Claude $copilotUtf8.GetBytes($claude) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes "${Tag}:dist/angular/.claude/framework-version.json"))) -Git
    try {
        $o = Invoke-Installer -Dist 'angular' -Target $t
        return [pscustomobject]@{ Exit = $LASTEXITCODE; Out = $o; Claude = $claude; Agents = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $approve = '`/bootstrap` drafts a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times; add its line here once the team approves the draft.'
    $t = New-StampConsumer -Agents (Get-CopilotReleasedBytes 'v0.99.2:dist/angular/AGENTS.md') -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v0.99.2:dist/angular/.claude/framework-version.json'))) -Git
    try {
        $before = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        $o = Invoke-Installer -Dist 'angular' -Target $t
        $exit = $LASTEXITCODE
        $tasks = Get-OslSection ($copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))) '## Common Tasks'

        It 'old seed lines: a v0.99.2 install gets today''s /bootstrap line for the one that waited on approving a draft' {
            Assert ($exit -eq 0) "update exited ${exit}: $o"
            Assert ($before.Contains($approve)) 'calibration: the v0.99.2 AGENTS.md lacks the approve-the-draft line'
            Assert ($tasks -ccontains $oslCtBootstrap -and -not ($tasks -ccontains $approve)) "Common Tasks still waits on approving a draft: $($tasks -join ' | ')"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $run = Invoke-OslOldLayout -Tag 'v0.76.0'

    It 'old seed lines: a v0.76.0 angular install moved to AGENTS.md gets today''s Common Tasks lines and Architecture Decisions comment line' {
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert ($run.Claude.Contains('Recipes live as **skills**') -and $run.Claude.Contains('Skills are mirrored to `.github/skills/`') -and $run.Claude.Contains('`/security-review` and the `security-auditor`')) 'calibration: the v0.76.0 CLAUDE.md lacks the old Common Tasks lines'
        Assert ((Get-CopilotLines $run.Out '^\s*moved: CLAUDE\.md -> AGENTS\.md').Count -eq 1) "calibration: the layout move did not run. Output:`n$($run.Out)"
        $tasks = Get-OslSection $run.Agents '## Common Tasks'
        Assert ($tasks -ccontains $oslCtIntro[0]) "Common Tasks lacks today's opening: $($tasks -join ' | ')"
        Assert ($tasks -ccontains $oslCtBootstrap -and $tasks -ccontains $oslCtRegisters) "Common Tasks lacks today's /bootstrap or Registers line: $($tasks -join ' | ')"
        Assert (@($tasks | Where-Object { $_.Contains('Recipes live as') -or $_.Contains('.github/skills') -or $_.Contains('/security-review') }).Count -eq 0) "an old Common Tasks line is left: $($tasks -join ' | ')"
        Assert ((Get-OslSection $run.Agents '## Architecture Decisions') -ccontains $oslAdComment) "the Architecture Decisions comment does not name AGENTS.md: $((Get-OslSection $run.Agents '## Architecture Decisions') -join ' | ')"
        Assert (-not $run.Agents.Contains('Per-developer working preferences')) 'old Per-developer working preferences line remained after v0.76.0 update'
        Assert ((Get-CopilotLines $run.Out "updating 13 old template lines in AGENTS\.md > Codebase Context, > Repository Structure, > Conventions, > Architecture Decisions, > Common Tasks and > What We've Learned and above its first section: 12 to this release's wording and 1 removed").Count -eq 1) "expected one NOTICE counting 13 lines. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out 'kept old template text').Count -eq 0) "a line was kept by the hanging-line guard. Output:`n$($run.Out)"
    }
}
& {
    $old = '`/bootstrap` adds project-specific skills under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, grounding instance-shaped recipes in a real repo exemplar. A legacy `.github/skills/` tree has higher Copilot priority and must be migrated here before framework checks pass.'
    $team = 'Our team drafts skills in docs/skill-drafts first.'
    $run = Invoke-OslOldLayout -Tag 'v0.85.0' -Edit { param($c) $c.Replace("$old`n", "$old`n$team`n") }

    It 'old seed lines: a v0.85.0 angular install keeps the /bootstrap line a team line hangs on, names it, and updates the rest' {
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert ($run.Claude.Contains("$old`n$team`n")) 'calibration: the v0.85.0 CLAUDE.md lacks the old /bootstrap line with the team line under it'
        $tasks = Get-OslSection $run.Agents '## Common Tasks'
        $at = [array]::IndexOf($tasks, $old)
        Assert ($at -ge 0 -and $tasks[$at + 1] -ceq $team) "the old /bootstrap line with the team line under it is not kept: $($tasks -join ' | ')"
        Assert ($tasks -ccontains $oslCtRegisters -and (Get-OslSection $run.Agents '## Architecture Decisions') -ccontains $oslAdComment) "the Registers or comment line is not today's. AGENTS.md:`n$($run.Agents)"
        $kept = Get-CopilotLines $run.Out "NOTICE: kept old template text in AGENTS\.md as it is: the line '``/bootstrap`` adds project-specific skill\.\.\.' under Common Tasks \(under it: 'Our team drafts skills in docs/skill-dra\.\.\.'\)\."
        Assert ($kept.Count -eq 1) "expected one NOTICE naming the kept line and the team line. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out "updating 10 old template lines in AGENTS\.md > Conventions, > Architecture Decisions, > Common Tasks and > What We've Learned and above its first section: 8 to this release's wording and 2 removed").Count -eq 1) "expected one NOTICE counting 10 lines. Output:`n$($run.Out)"
    }
}

# The old line inside a fenced block, and in a section that is not its place, is not the seed's line in its place: the file
# stays byte for byte and nothing is said about it.
& {
    $fcOld = '> **Precedence**: If `FRAMEWORK-CONTEXT.md` and `CLAUDE.md` disagree on a convention, **`CLAUDE.md` (this repo''s authoritative source) wins** — but the agent must flag the contradiction. Framework-level conventions are baseline; per-repo conventions can diverge with rationale.'
    $text = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'))) + "`n## Team history`n`n$fcOld`n`nThe old wording, as it was:`n`n``````text`n$fcOld`n```````n"
    $bytes = $copilotUtf8.GetBytes($text)
    $t = New-SeedConsumer -Files @{ 'FRAMEWORK-CONTEXT.md' = $bytes } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: the old line inside a fenced block and in another section stays byte for byte, with nothing said' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $bytes -Actual (Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md') -Message "FRAMEWORK-CONTEXT.md changed. Output:`n$out"
            Assert ((Get-CopilotLines $out 'old template (line|text)[^\r\n]*FRAMEWORK-CONTEXT\.md|FRAMEWORK-CONTEXT\.md; updated').Count -eq 0) "the update printed a line about it. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: a fenced copy of an old line at its own place, above the first heading (FRAMEWORK-CONTEXT.md's Precedence line)
# and inside its section (AGENTS.md > Common Tasks, the old Registers line), stays byte for byte, while the real line beside it
# gets this release's wording.
& {
    $fence = "``````text`n"
    $fcText = $copilotUtf8.GetString($oslFcTeam).Replace("$oslFcOld`n", "$oslFcOld`n`n$fence$oslFcOld`n```````n")
    # With its Architecture Decisions section AGENTS.md holds the instructions, so the FRAMEWORK-CONTEXT.md line may change.
    $agents = "# Acme`n`n## Architecture Decisions`n`n- ADR-001: we keep one ADR log.`n`n## Common Tasks`n`n$oslCtRegistersOld`n`n$fence$oslCtRegistersOld`n```````n"
    $t = New-ScanConsumer -Agents $copilotUtf8.GetBytes($agents) -Files @{ 'FRAMEWORK-CONTEXT.md' = $copilotUtf8.GetBytes($fcText) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: a fenced copy of an old line above the first heading and one inside its section stay byte for byte, and the real lines change' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (([regex]::Matches($fcText, [regex]::Escape($oslFcOld))).Count -eq 2 -and ([regex]::Matches($agents, [regex]::Escape($oslCtRegistersOld))).Count -eq 2) 'calibration: the fixtures lack the real and the fenced copy'
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md')) -ceq $fcText.Replace("$oslFcOld`n`n$fence", "$oslFcNew`n`n$fence")) "FRAMEWORK-CONTEXT.md is not the file with only the real line reworded. Output:`n$out"
            $tasks = Get-OslSection $copilotUtf8.GetString((Get-SeedBytes $t 'AGENTS.md')) '## Common Tasks'
            Assert (($tasks -join "`n") -ceq "`n$oslCtRegisters`n`n``````text`n$oslCtRegistersOld`n```````n")"AGENTS.md > Common Tasks is not the real line reworded beside the fenced copy: $($tasks -join ' | ')"
            Assert ((Get-CopilotLines $out "updating 1 old template line in AGENTS\.md > Common Tasks to this release's wording").Count -eq 1 -and (Get-CopilotLines $out "updating 1 old template line in FRAMEWORK-CONTEXT\.md to this release's wording").Count -eq 1) "expected one NOTICE counting 1 line for each file. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: an old line indented by two spaces, and one with a word added, each at its place, are not the shipped lines: the
# file stays byte for byte and no line says anything about it.
& {
    $text = $oslSecTeam.Replace($oslSecOld1, "  $oslSecOld1").Replace($oslSecOld2, $oslSecOld2.Replace('to add new findings', 'to add new findings quickly'))
    $bytes = $copilotUtf8.GetBytes($text)
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $bytes } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'old seed lines: an old line indented by two spaces and one with a word added stay byte for byte and are not mentioned' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($text.Contains("  $oslSecOld1`n") -and $text.Contains('to add new findings quickly.')) 'calibration: the fixture lacks the indented line or the line with a word added'
            Assert-BytesEqual -Expected $bytes -Actual (Get-SeedBytes $t 'SECURITY_FINDINGS.md') -Message "SECURITY_FINDINGS.md changed. Output:`n$out"
            Assert ((Get-CopilotLines $out '^(NOTICE|CANT-VERIFY):[^\r\n]*SECURITY_FINDINGS\.md|SECURITY_FINDINGS\.md; updated').Count -eq 0) "a line names the file. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
# CRLF with a BOM, outside Git: saved byte for byte under seed-files/ first, then only the two lines change, CRLF and BOM kept.
& {
    $bom = [byte[]](0xEF, 0xBB, 0xBF)
    $before = [byte[]]($bom + $copilotUtf8.GetBytes($oslSecTeam.Replace("`n", "`r`n")))
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $before }
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $saved = Join-Path $t '.claude/framework-update-backup/seed-files/SECURITY_FINDINGS.md'

        It 'old seed lines: a CRLF SECURITY_FINDINGS.md with a BOM no commit holds is saved byte for byte, then gets the new lines with CRLF and BOM kept' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy was saved. Output:`n$out"
            Assert-BytesEqual -Expected $before -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the file byte for byte. Output:`n$out"
            Assert-BytesEqual -Expected ([byte[]]($bom + $copilotUtf8.GetBytes($oslSecExpected.Replace("`n", "`r`n")))) -Actual (Get-SeedBytes $t 'SECURITY_FINDINGS.md') -Message "the file is not the old one with the two lines reworded, CRLF and BOM kept. Output:`n$out"
            Assert ((Get-CopilotLines $out "${oslUpdating}SECURITY_FINDINGS\.md [^\r\n]*a copy of the file before this update goes to \.claude/framework-update-backup/seed-files/SECURITY_FINDINGS\.md\.").Count -eq 1) "the NOTICE does not say where the copy goes. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -WhatIf plans the change and changes nothing; once the update is committed, a second update says nothing about the file.
& {
    $before = $copilotUtf8.GetBytes($oslSecTeam)
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $before } -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $dryBytes = Get-SeedBytes $t 'SECURITY_FINDINGS.md'
        $dryStatus = (& git -C $t status --porcelain --untracked-files=all | Out-String).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE

        It 'old seed lines: -WhatIf plans the change and changes nothing; a second update prints nothing about the file' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert ($dry -match '(?m)^PLAN replace SECURITY_FINDINGS\.md\r?$') "-WhatIf does not plan the change. Output:`n$dry"
            Assert ((Get-CopilotLines $dry "${oslUpdating}SECURITY_FINDINGS\.md").Count -eq 1) "-WhatIf does not print the NOTICE. Output:`n$dry"
            Assert-BytesEqual -Expected $before -Actual $dryBytes -Message "-WhatIf changed the file. Output:`n$dry"
            Assert ($dryStatus -eq '') "-WhatIf changed the tree: $dryStatus"
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert ((Get-CopilotLines $rerun 'SECURITY_FINDINGS\.md' | Where-Object { $_ -notmatch 'consumer-owned content files left untouched|^PLAN preserve ' }).Count -eq 0) "a second update printed a line about the file. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -Reinstall rewords old lines as a plain update does, naming its commit; a brownfield install does not change them.
& {
    $before = $copilotUtf8.GetBytes($oslSecTeam)
    $t = New-SeedConsumer -Files @{ 'SECURITY_FINDINGS.md' = $before } -Git
    $head = (& git -C $t rev-parse HEAD).Trim()
    $bf = Join-Path ([IO.Path]::GetTempPath()) "osl-bf-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path $bf | Out-Null
    [IO.File]::WriteAllText((Join-Path $bf 'CLAUDE.md'), "# Acme`n`nTeam text.`n", $copilotUtf8)
    [IO.File]::WriteAllBytes((Join-Path $bf 'SECURITY_FINDINGS.md'), $before)
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -Reinstall
        $exit = $LASTEXITCODE
        $outB = Invoke-Installer -Dist 'dotnet' -Target $bf
        $exitB = $LASTEXITCODE

        It 'old seed lines: -Reinstall rewords the old lines of a committed SECURITY_FINDINGS.md and names the commit that holds the original' {
            Assert ($exit -eq 0) "-Reinstall exited ${exit}: $out"
            Assert ($out -match 'mode: reinstall') "calibration: not a reinstall. Output:`n$out"
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'SECURITY_FINDINGS.md')) -ceq $oslSecExpected) "SECURITY_FINDINGS.md is not the old file with only the two lines reworded. Output:`n$out"
            $notice = Get-CopilotLines $out "${oslUpdating}SECURITY_FINDINGS\.md"
            Assert ($notice.Count -eq 1) "expected one NOTICE. Output:`n$out"
            Assert ($notice[0].Contains("the file before this reinstall is in commit $head")) "the NOTICE does not name the reinstall and commit $head. Line: $($notice[0])"
            Assert ((Get-CopilotLines $out "^\s*cleaned: SECURITY_FINDINGS\.md; updated 2 old template lines \(original in commit $head\)\.").Count -eq 1) "no summary line names the commit. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "-Reinstall wrote a backup folder. Output:`n$out"
        }

        It 'old seed lines: a brownfield install prints no line update' {
            Assert ($exitB -eq 0) "brownfield install exited ${exitB}: $outB"
            Assert ($outB -match 'mode: brownfield|mode=brownfield') "calibration: not a brownfield install. Output:`n$outB"
            Assert ((Get-CopilotLines $outB 'old template line|SECURITY_FINDINGS\.md; updated').Count -eq 0) "a brownfield install updated old lines. Output:`n$outB"
        }
    } finally { Remove-Item -Recurse -Force $t, $bf -ErrorAction SilentlyContinue }
}

# B-573: the stale-reference scan reads the text a file holds after the update and names the file that holds it: the layout
# move's AGENTS.md, not the CLAUDE.md the text came from; a line this update rewords asks for nothing. A file it leaves alone
# is scanned as before. The retired /generate-copilot and scripts/sync-agent-files are named too, with what to do.
function Invoke-ScanOldLayout {
    param([string]$Tag, [string]$Append, [hashtable]$Files)
    $claude = $copilotUtf8.GetString((Get-CopilotReleasedBytes "${Tag}:dist/angular/CLAUDE.md")) + $Append
    $t = New-ScanConsumer -Agents (Get-CopilotReleasedBytes "${Tag}:dist/angular/AGENTS.md") -Claude $copilotUtf8.GetBytes($claude) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes "${Tag}:dist/angular/.claude/framework-version.json"))) -Files $Files -Git
    try {
        $o = Invoke-Installer -Dist 'angular' -Target $t
        return [pscustomobject]@{ Exit = $LASTEXITCODE; Out = $o; Claude = $claude; Agents = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $teamSentence = 'Before each release our lead runs `/security-review` on the whole diff.'
    $run = Invoke-ScanOldLayout -Tag 'v0.76.0' -Append "`n## Team notes`n`n$teamSentence`n" -Files @{ 'TECH_DEBT.md' = $copilotUtf8.GetBytes("# Tech debt`n`nRun ``/security-review`` before closing an item.`n") }
    $plain = Invoke-ScanOldLayout -Tag 'v0.76.0'

    It 'scan: an old-layout angular install whose CLAUDE.md names /security-review in a team sentence gets the MIGRATION line for AGENTS.md, none for CLAUDE.md' {
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert ((Get-CopilotLines $run.Out '^\s*moved: CLAUDE\.md -> AGENTS\.md').Count -eq 1) "calibration: the layout move did not run. Output:`n$($run.Out)"
        Assert ($run.Agents.Contains($teamSentence)) "calibration: AGENTS.md lacks the team sentence. Got:`n$($run.Agents)"
        Assert ((Get-CopilotLines $run.Out "MIGRATION: protected consumer carrier 'AGENTS\.md' names retired framework path '/security-review'\. It was not overwritten; replace that reference with: /security-gate\.").Count -eq 1) "expected one MIGRATION line naming AGENTS.md. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out "MIGRATION: [^\r\n]*'CLAUDE\.md'").Count -eq 0) "a MIGRATION line names CLAUDE.md, now the stub. Output:`n$($run.Out)"
    }

    It 'scan: the seed''s own Registers line, which the update rewords, and the replaced generated AGENTS.md produce no MIGRATION line' {
        Assert ($plain.Exit -eq 0) "update exited $($plain.Exit): $($plain.Out)"
        Assert ($plain.Claude.Contains('`/security-review` and the `security-auditor`')) 'calibration: the v0.76.0 CLAUDE.md lacks the old Registers line'
        Assert (-not $plain.Agents.Contains('/security-review')) "calibration: AGENTS.md still names /security-review. Got:`n$($plain.Agents)"
        Assert ((Get-CopilotLines $plain.Out "MIGRATION: [^\r\n]*'(CLAUDE|AGENTS)\.md'").Count -eq 0) "a MIGRATION line names the instruction pair. Output:`n$($plain.Out)"
    }

    It 'scan: a file the update does not rewrite is scanned as before' {
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert ((Get-CopilotLines $run.Out "MIGRATION: protected consumer carrier 'TECH_DEBT\.md' names retired framework path '/security-review'\. It was not overwritten; replace that reference with: /security-gate\.").Count -eq 1) "expected one MIGRATION line for TECH_DEBT.md. Output:`n$($run.Out)"
    }
}
& {
    $agents = $copilotUtf8.GetBytes("# Acme`n`n## Conventions`n`nAfter a release we run ``/generate-copilot`` to refresh the Copilot files.`nOur nightly job calls scripts/sync-agent-files.`n")
    $t = New-ScanConsumer -Agents $agents -Files @{ 'LEARNINGS.md' = $copilotUtf8.GetBytes("# Learnings`n`n- We once ran scripts/sync-agent-files.ps1 by hand.`n") } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'scan: a team sentence naming /generate-copilot and one naming scripts/sync-agent-files, with or without .ps1, each get a line saying what to do' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            $todo = 'remove the sentence, or say what your team does instead\.'
            Assert ((Get-CopilotLines $out "MIGRATION: protected consumer carrier 'AGENTS\.md' names retired framework path '/generate-copilot'\. It was not overwritten; the framework retired that command in 0\.90\.0 and it has no successor: $todo").Count -eq 1) "no line for /generate-copilot in AGENTS.md. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: protected consumer carrier 'AGENTS\.md' names retired framework path 'scripts/sync-agent-files'\. It was not overwritten; the framework retired that script in 0\.82\.0 and it has no successor: $todo").Count -eq 1) "no line for scripts/sync-agent-files in AGENTS.md. Output:`n$out"
            Assert ((Get-CopilotLines $out 'replace that reference with: nothing').Count -eq 0) "a line still offers 'nothing' as a replacement. Output:`n$out"
            Assert ((Get-CopilotLines $out "MIGRATION: protected consumer carrier 'LEARNINGS\.md' names retired framework path 'scripts/sync-agent-files'\.").Count -eq 1) "no line for scripts/sync-agent-files.ps1 in LEARNINGS.md. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: a retired name also matches when a full stop ends the sentence right after it (then whitespace or the end), as
# in a team sentence of a v0.76.0 install whose seed Registers line, which the update rewords, named it too; a longer name such as
# /security-review.md still does not match as /security-review.
& {
    $teamSentence = 'Before a release someone runs /security-review.'
    $run = Invoke-ScanOldLayout -Tag 'v0.76.0' -Append "`n## Team notes`n`n$teamSentence`n" -Files @{ 'LEARNINGS.md' = $copilotUtf8.GetBytes("# Learnings`n`n- The history is in docs/security-review.md and /security-review.md.`n") }

    It 'scan: a team sentence that ends with /security-review and a full stop gets the MIGRATION line, and /security-review.md does not' {
        Assert ($run.Exit -eq 0) "update exited $($run.Exit): $($run.Out)"
        Assert ($run.Agents.Contains($teamSentence) -and -not $run.Agents.Contains('`/security-review`')) "calibration: AGENTS.md lacks the team sentence, or still holds the seed's Registers line. Got:`n$($run.Agents)"
        Assert ((Get-CopilotLines $run.Out "MIGRATION: protected consumer carrier 'AGENTS\.md' names retired framework path '/security-review'\.").Count -eq 1) "expected one MIGRATION line for the sentence in AGENTS.md. Output:`n$($run.Out)"
        Assert ((Get-CopilotLines $run.Out "MIGRATION: protected consumer carrier 'LEARNINGS\.md' names retired framework path '/security-review'\.").Count -eq 0) "/security-review.md was taken for /security-review. Output:`n$($run.Out)"
    }
}

# B-573 repair: the framework's own Copilot file is never told about /generate-copilot, whatever the mode: under -Reinstall a
# v0.76.0 released copy gets no such line, and a team-written Copilot file that names the command does.
& {
    $released = Get-CopilotReleasedBytes 'v0.76.0:dist/dotnet/.github/copilot-instructions.md'
    $team = $copilotUtf8.GetBytes("# Copilot rules`n`nWe refresh this file with /generate-copilot after each release.`n")
    $tr = New-CopilotConsumer -Copilot $released -Git
    $tt = New-CopilotConsumer -Copilot $team -Git
    try {
        $outR = Invoke-Installer -Dist 'dotnet' -Target $tr -Reinstall
        $exitR = $LASTEXITCODE
        $outT = Invoke-Installer -Dist 'dotnet' -Target $tt -Reinstall
        $exitT = $LASTEXITCODE

        It 'scan: under -Reinstall a released Copilot file gets no /generate-copilot line, and a team-written one that names it does' {
            Assert ($exitR -eq 0 -and $exitT -eq 0) "-Reinstall exited $exitR and ${exitT}:`n$outR`n$outT"
            Assert ($outR -match 'mode: reinstall' -and $outT -match 'mode: reinstall') "calibration: not a reinstall. Output:`n$outR"
            Assert ($copilotUtf8.GetString($released).Contains('/generate-copilot')) 'calibration: the v0.76.0 Copilot file does not name /generate-copilot'
            Assert ((Get-CopilotLines $outR "MIGRATION: [^\r\n]*'\.github/copilot-instructions\.md'[^\r\n]*'/generate-copilot'").Count -eq 0) "the released copy was told to drop /generate-copilot. Output:`n$outR"
            Assert ((Get-CopilotLines $outT "MIGRATION: protected consumer carrier '\.github/copilot-instructions\.md' names retired framework path '/generate-copilot'\.").Count -eq 1) "the team's Copilot file got no line about /generate-copilot. Output:`n$outT"
        }
    } finally { Remove-Item -Recurse -Force $tr, $tt -ErrorAction SilentlyContinue }
}
# The plain-update half: a plain update keeps the same released copy (no -RemoveLeftovers) and still tells it nothing about
# /generate-copilot.
& {
    $released = Get-CopilotReleasedBytes 'v0.76.0:dist/dotnet/.github/copilot-instructions.md'
    $tp = New-CopilotConsumer -Copilot $released -Git
    try {
        $outP = Invoke-Installer -Dist 'dotnet' -Target $tp
        $exitP = $LASTEXITCODE

        It 'scan: a plain update keeps a released Copilot file and gives it no /generate-copilot line' {
            Assert ($exitP -eq 0) "update exited ${exitP}: $outP"
            Assert ($outP -notmatch 'mode: reinstall') "calibration: not a plain update. Output:`n$outP"
            Assert ($copilotUtf8.GetString($released).Contains('/generate-copilot')) 'calibration: the v0.76.0 Copilot file does not name /generate-copilot'
            Assert-BytesEqual -Expected $released -Actual (Get-SeedBytes $tp $copilotRel) -Message "calibration: the released copy was not kept. Output:`n$outP"
            Assert ((Get-CopilotLines $outP "MIGRATION: [^\r\n]*'\.github/copilot-instructions\.md'[^\r\n]*'/generate-copilot'").Count -eq 0) "the released copy was told to drop /generate-copilot. Output:`n$outP"
        }
    } finally { Remove-Item -Recurse -Force $tp -ErrorAction SilentlyContinue }
}
# B-573: the retired scripts/sync-agent-files (0.76.0 to 0.81.0) replaced .github/skills with a byte-for-byte copy of
# .claude/skills. A plain update removes a file there that is still byte for byte its .claude/skills original, once a commit or
# a saved copy holds it; any other file there stays, byte for byte, and is named once.
$ghsSkill = $copilotUtf8.GetBytes("---`nname: team-notes`ndescription: How our team writes release notes.`n---`n`n# Team notes`n`nWrite the notes from the merged PR titles.`n")
$ghsGuide = $copilotUtf8.GetBytes("# Guide`n`nKeep each note under one line.`n")
$ghsMirrors = @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.claude/skills/team-notes/references/guide.md' = $ghsGuide; '.github/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/references/guide.md' = $ghsGuide }
function Get-GhsCheck { param([string]$Target) Push-Location $Target; try { return (& (Get-PsExe) -NoProfile -File (Join-Path $Target 'scripts/docs-sync-check.ps1') 2>&1 | Out-String) } finally { Pop-Location } }
& {
    $t = New-ScanConsumer -Files $ghsMirrors -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $check = Get-GhsCheck $t

        It 'github skills: committed copies identical to their .claude/skills originals are removed, the commit named, and .github/skills is gone' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.github/skills'))) ".github/skills is still there. Output:`n$out"
            Assert-BytesEqual -Expected $ghsSkill -Actual (Get-SeedBytes $t '.claude/skills/team-notes/SKILL.md') -Message "the .claude/skills original changed. Output:`n$out"
            $notice = Get-CopilotLines $out 'NOTICE: removing 2 copies under \.github/skills/ that the retired scripts/sync-agent-files wrote'
            Assert ($notice.Count -eq 1 -and $notice[0].Contains(".github/skills/team-notes/SKILL.md (original in commit $head)") -and $notice[0].Contains('.github/skills/team-notes/references/guide.md')) "expected one NOTICE naming both copies and commit $head. Output:`n$out"
            Assert ($out -match '(?m)^PLAN delete \.github/skills/team-notes/SKILL\.md\r?$') "the plan does not delete the copy. Output:`n$out"
        }

        It 'github skills: once the copies are removed the target''s scripts/docs-sync-check.ps1 no longer reports .github/skills' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($check -notmatch '\.github/skills exists') "the health check still reports .github/skills. Output:`n$check"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $edited = $copilotUtf8.GetBytes("---`nname: team-notes`ndescription: How our team writes release notes.`n---`n`n# Team notes`n`nWrite the notes from the merged PR titles, then ask the lead.`n")
    $orphan = $copilotUtf8.GetBytes("---`nname: old-recipe`ndescription: A recipe we only kept here.`n---`n`nSteps.`n")
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/SKILL.md' = $edited; '.github/skills/old-recipe/SKILL.md' = $orphan } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $check = Get-GhsCheck $t

        It 'github skills: an edited copy and one with no counterpart stay byte for byte, each named once, and the health check still fails on them' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $edited -Actual (Get-SeedBytes $t '.github/skills/team-notes/SKILL.md') -Message "the edited copy changed. Output:`n$out"
            Assert-BytesEqual -Expected $orphan -Actual (Get-SeedBytes $t '.github/skills/old-recipe/SKILL.md') -Message "the copy with no counterpart changed. Output:`n$out"
            foreach ($name in '\.github/skills/team-notes/SKILL\.md', '\.github/skills/old-recipe/SKILL\.md') {
                Assert ((Get-CopilotLines $out $name | Where-Object { $_ -notmatch '^PLAN ' }).Count -eq 1) "expected $name named on exactly one line. Output:`n$out"
            }
            $kept = Get-CopilotLines $out 'NOTICE: kept files under \.github/skills/: '
            Assert ($kept.Count -eq 1 -and $kept[0].Contains('scripts/docs-sync-check.ps1 fails while .github/skills holds a file') -and $kept[0].Contains('under .claude/skills/') -and $kept[0].Contains('or delete it')) "expected one NOTICE that says the check fails and what to do. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: removing [^\r\n]*\.github/skills').Count -eq 0) "a removal was announced. Output:`n$out"
            Assert ($check -match '\.github/skills exists') "calibration: the health check no longer fails on the kept files. Output:`n$check"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/SKILL.md' = $ghsSkill }
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $saved = Join-Path $t '.claude/framework-update-backup/github-skills/team-notes/SKILL.md'

        It 'github skills: outside Git the copy is saved byte for byte before it is removed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (Test-Path -LiteralPath $saved -PathType Leaf) "no copy was saved. Output:`n$out"
            Assert-BytesEqual -Expected $ghsSkill -Actual ([IO.File]::ReadAllBytes($saved)) -Message "the saved copy is not the file byte for byte. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.github/skills/team-notes/SKILL.md'))) "the copy was not removed. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: removing a copy under \.github/skills/[^\r\n]*\.github/skills/team-notes/SKILL\.md \(original in \.claude/framework-update-backup/github-skills/team-notes/SKILL\.md\)').Count -eq 1) "the NOTICE does not name the saved copy. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/SKILL.md' = $ghsSkill } -Git
    try {
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $dryExit = $LASTEXITCODE
        $dryStatus = (& git -C $t status --porcelain --untracked-files=all | Out-String).Trim()
        $re = Invoke-Installer -Dist 'dotnet' -Target $t -Reinstall
        $reExit = $LASTEXITCODE

        It 'github skills: -WhatIf plans the removal of a copy and changes nothing' {
            Assert ($dryExit -eq 0) "-WhatIf exited ${dryExit}: $dry"
            Assert ($dry -match '(?m)^PLAN delete \.github/skills/team-notes/SKILL\.md\r?$') "-WhatIf does not plan the removal. Output:`n$dry"
            Assert ((Get-CopilotLines $dry 'NOTICE: removing a copy under \.github/skills/').Count -eq 1) "-WhatIf does not print the NOTICE. Output:`n$dry"
            Assert ($dryStatus -eq '') "-WhatIf changed the tree: $dryStatus"
        }

        It 'github skills: -Reinstall prints nothing about .github/skills copies on this account' {
            Assert ($reExit -eq 0) "-Reinstall exited ${reExit}: $re"
            Assert ((Get-CopilotLines $re 'under \.github/skills/: |copies? under \.github/skills/ that').Count -eq 0) "-Reinstall printed a line about the copies. Output:`n$re"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# B-573 repair: a .github/skills that is a junction is neither read nor followed: nothing below it or in its target changes, one
# NOTICE says what it is and what to do, and the closing line counts it as one item.
& {
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill }
    $elsewhere = Join-Path ([IO.Path]::GetTempPath()) "ghs-target-$(Get-Random)"
    $link = Join-Path $t '.github/skills'
    try {
        New-Item -ItemType Directory -Force -Path (Join-Path $elsewhere 'team-notes') | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $elsewhere 'team-notes/SKILL.md'), $ghsSkill)
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.github') | Out-Null
        $made = $null
        try { $made = New-Item -ItemType Junction -Path $link -Target $elsewhere -ErrorAction Stop } catch { $made = $null }
        $out = if ($made) { Invoke-Installer -Dist 'dotnet' -Target $t } else { '' }
        $exit = $LASTEXITCODE

        It 'github skills: a .github/skills junction is not followed, nothing below it changes, one NOTICE names it and the closing line counts it' {
            Assert ($null -ne $made) "calibration: could not create the junction at $link"
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-Item -Force -LiteralPath $link).LinkType -eq 'Junction') ".github/skills is no longer the junction. Output:`n$out"
            Assert-BytesEqual -Expected $ghsSkill -Actual ([IO.File]::ReadAllBytes((Join-Path $elsewhere 'team-notes/SKILL.md'))) -Message "the file in the junction's target changed. Output:`n$out"
            Assert (@(Get-ChildItem -Force -Recurse -LiteralPath $elsewhere).Count -eq 2) "the junction's target holds other entries now: $((Get-ChildItem -Force -Recurse -LiteralPath $elsewhere).FullName -join ', ')"
            $notice = Get-CopilotLines $out 'NOTICE: kept \.github/skills as it is: it is a symbolic link or a junction, or lies below one, and this update did not read it or follow it'
            Assert ($notice.Count -eq 1 -and $notice[0].Contains('scripts/docs-sync-check.ps1 fails while .github/skills is there') -and $notice[0].Contains('under .claude/skills/') -and $notice[0].Contains('remove the link')) "expected one NOTICE that says what it is and what to do. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: (removing|kept files under) [^\r\n]*\.github/skills').Count -eq 0) "a line names a file below the junction. Output:`n$out"
            Assert ((Get-CopilotLines $out '^\s*the clean-up of old framework text and copies left 1 item in place, named above \(1 link at \.github/skills\)').Count -eq 1) "the closing line does not count the link as one item. Output:`n$out"
        }
    } finally {
        if (Test-Path -LiteralPath $link) { try { [IO.Directory]::Delete($link) } catch { } }
        Remove-Item -Recurse -Force $t, $elsewhere -ErrorAction SilentlyContinue
    }
}

# B-573 repair: a copy identical to its original that cannot be opened for writing stays, is named with that reason, and counts as
# kept; a copy of the same length as its original that differs in one byte is kept byte for byte and named.
& {
    $sameLength = [byte[]]$ghsSkill.Clone(); $sameLength[$sameLength.Length - 2] = if ($sameLength[$sameLength.Length - 2] -eq 0x2E) { 0x21 } else { 0x2E }
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/SKILL.md' = $ghsSkill; '.claude/skills/old-notes/SKILL.md' = $ghsSkill; '.github/skills/old-notes/SKILL.md' = $sameLength } -Git
    $readOnly = Join-Path $t '.github/skills/team-notes/SKILL.md'
    try {
        (Get-Item -LiteralPath $readOnly).IsReadOnly = $true
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'github skills: a read-only copy stays and is named with its reason, a same-length copy one byte off stays and is named, and both count as kept' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($sameLength.Length -eq $ghsSkill.Length -and [Convert]::ToBase64String($sameLength) -cne [Convert]::ToBase64String($ghsSkill)) 'calibration: the one-byte copy is not the same length and different'
            Assert-BytesEqual -Expected $ghsSkill -Actual (Get-SeedBytes $t '.github/skills/team-notes/SKILL.md') -Message "the read-only copy changed or went. Output:`n$out"
            Assert-BytesEqual -Expected $sameLength -Actual (Get-SeedBytes $t '.github/skills/old-notes/SKILL.md') -Message "the one-byte copy changed or went. Output:`n$out"
            $kept = Get-CopilotLines $out 'NOTICE: kept files under \.github/skills/: '
            Assert ($kept.Count -eq 1) "expected one NOTICE about kept files. Output:`n$out"
            Assert ($kept[0].Contains('.github/skills/old-notes/SKILL.md is not byte for byte the file at the same path under .claude/skills/')) "the one-byte copy is not named as differing: $($kept[0])"
            Assert ($kept[0].Contains('.github/skills/team-notes/SKILL.md (it is read-only, or this account may not write it) is byte for byte the file at the same path under .claude/skills/ but could not be opened for writing')) "the read-only copy is not named with its reason: $($kept[0])"
            Assert ((Get-CopilotLines $out 'NOTICE: removing [^\r\n]*\.github/skills|^\s*removed: \.github/skills').Count -eq 0) "a removal was announced. Output:`n$out"
            Assert ((Get-CopilotLines $out '^\s*the clean-up of old framework text and copies left 2 items in place, named above \(1 file under \.github/skills/, 1 copy under \.github/skills/ that could not be written\)').Count -eq 1) "the closing line does not count both. Output:`n$out"
        }
    } finally {
        Get-ChildItem -LiteralPath $t -Recurse -Force -File -ErrorAction SilentlyContinue | ForEach-Object { $_.IsReadOnly = $false }
        Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
    }
}
# A .github/skills nested deeper than the update reads, beside one identical copy: the copy goes, the NOTICE says the folder was
# not read in full, and the closing line counts that as one item.
& {
    $deep = '.github/skills/deep/1/2/3/4/5/6/7/8/notes.md'
    $deepBytes = $copilotUtf8.GetBytes("Deep notes.`n")
    $t = New-ScanConsumer -Files @{ '.claude/skills/team-notes/SKILL.md' = $ghsSkill; '.github/skills/team-notes/SKILL.md' = $ghsSkill; $deep = $deepBytes } -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'github skills: a folder nested deeper than the update reads is named as not read in full and counted once, and the identical copy beside it is removed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.github/skills/team-notes/SKILL.md'))) "the identical copy was not removed. Output:`n$out"
            Assert ((Get-CopilotLines $out "NOTICE: removing a copy under \.github/skills/[^\r\n]*\.github/skills/team-notes/SKILL\.md \(original in commit $head\)").Count -eq 1) "the removal NOTICE does not name the copy and commit $head. Output:`n$out"
            Assert-BytesEqual -Expected $deepBytes -Actual (Get-SeedBytes $t $deep) -Message "the deep file changed or went. Output:`n$out"
            $kept = Get-CopilotLines $out 'NOTICE: kept files under \.github/skills/: '
            Assert ($kept.Count -eq 1 -and $kept[0].Contains('this update did not read all of .github/skills (it nests folders deeper than this update reads)')) "expected one NOTICE saying the folder was not read in full. Output:`n$out"
            Assert ((Get-CopilotLines $out '^\s*the clean-up of old framework text and copies left 1 item in place, named above \(1 part of \.github/skills not read\); each line above that names one says what to do with it\.').Count -eq 1) "the closing line does not count the unread folder as one item. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: removed an empty folder on the paths of files the framework retired or of copies this update removed, each holding no file at any depth: \.github/skills/team-notes/').Count -eq 1) "the empty-folder NOTICE does not name the folder the copy removal emptied. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
# B-573: one closing line counts what the update recognised as the framework's old text and left in place, by kind; none
# when there is nothing.
& {
    $oldBootstrap = '`/bootstrap` adds project-specific skills under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, grounding instance-shaped recipes in a real repo exemplar. A legacy `.github/skills/` tree has higher Copilot priority and must be migrated here before framework checks pass.'
    $agents = $copilotUtf8.GetBytes("# Acme`n`n## Common Tasks`n`n$oldBootstrap`nOur team drafts skills in docs/skill-drafts first.`n")
    $t = New-ScanConsumer -Agents $agents -Files @{ $copilotRel = $copilotReleased; '.github/skills/old-recipe/SKILL.md' = $copilotUtf8.GetBytes("Steps.`n") } -Git
    $none = New-ScanConsumer -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $outNone = Invoke-Installer -Dist 'dotnet' -Target $none
        $exitNone = $LASTEXITCODE

        It 'kept count: a run that keeps a Copilot file, a line beside a team line and a .github/skills file says 3 items, as its lines name them' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-CopilotLines $out 'NOTICE: kept \.github/copilot-instructions\.md: its text').Count -eq 1) "calibration: the Copilot file was not kept and named. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: kept old template text in AGENTS\.md as it is: the line ').Count -eq 1) "calibration: the /bootstrap line was not kept and named. Output:`n$out"
            Assert ((Get-CopilotLines $out 'NOTICE: kept files under \.github/skills/: \.github/skills/old-recipe/SKILL\.md is not').Count -eq 1) "calibration: the .github/skills file was not kept and named. Output:`n$out"
            $count = Get-CopilotLines $out '^\s*the clean-up of old framework text and copies left '
            Assert ($count.Count -eq 1) "expected one closing count line. Output:`n$out"
            Assert ($count[0] -match 'the clean-up of old framework text and copies left 3 items in place, named above \(1 copy of \.github/copilot-instructions\.md, 1 old template line kept beside a line of yours, 1 file under \.github/skills/\); each line above that names one says what to do with it\.') "the count line does not count 3 by kind: $($count[0])"
            Assert ((Get-CopilotLines $out 'item\(s\)|kept old framework text').Count -eq 0) "a line still reads item(s) or the old label. Output:`n$out"
        }

        It 'kept count: a run that keeps nothing of the framework''s prints no count line' {
            Assert ($exitNone -eq 0) "update exited ${exitNone}: $outNone"
            Assert ((Get-CopilotLines $outNone 'clean-up of old framework text and copies left|left for your team to settle|kept old framework text').Count -eq 0) "a count line was printed. Output:`n$outNone"
        }
    } finally { Remove-Item -Recurse -Force $t, $none -ErrorAction SilentlyContinue }
}

# S3 (B-572): no release ships CLAUDE.md from 1.0.0; .claude/rules/framework.md gives Claude Code AGENTS.md and the rules. The proof that
# an update really removes what it stops shipping: a consumer made by the release's OWN installer, committed, then updated by this one.
$s3Utf8 = [Text.UTF8Encoding]::new($false)
$s3HeaderNew = '> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; Claude Code loads it through `.claude/rules/framework.md`.'
function Get-S3Recovery {
    param([string]$Output, [string]$Relative)
    $m = [regex]::Match($Output, "git -C '[^']+' show ([0-9a-f]{40}):\./$([regex]::Escape($Relative))  prints it")
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}
# Install a release, optionally change CLAUDE.md, commit, preview (-WhatIf), update, run the health check with the set-up marker cleared,
# commit, update again. Everything a test asserts on comes back in one object.
function Invoke-S3Scenario {
    param([Parameter(Mandatory)][string]$Tag, [string]$Stack = 'dotnet', [scriptblock]$Prepare, [switch]$NoGit, [switch]$Reinstall)
    $f = New-ReleasedInstall -Tag $Tag -Stack $Stack -NoGit:$NoGit
    $t = $f.Target
    $f | Add-Member -NotePropertyName StubBytes -NotePropertyValue ([IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md')))
    if ($Prepare) { & $Prepare $t }
    $f | Add-Member -NotePropertyName ClaudeBefore -NotePropertyValue $(if (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md')) { , [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md')) } else { $null })
    if (-not $NoGit) { & git -C $t add -A 2>&1 | Out-Null; & git -C $t commit -qm 'team edit' --allow-empty 2>&1 | Out-Null }
    $before = if ($NoGit) { '' } else { (& git -C $t status --porcelain | Out-String) }
    $preview = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot "dist/$Stack/scripts/install.ps1") -Target $t -WhatIf 2>&1 | Out-String
    $f | Add-Member -NotePropertyName Preview -NotePropertyValue $preview
    $f | Add-Member -NotePropertyName PreviewChangedFiles -NotePropertyValue (-not $NoGit -and ((& git -C $t status --porcelain | Out-String) -ne $before) -or (Test-Path -LiteralPath (Join-Path $t '.claude/rules/framework.md')))
    $out = if ($Reinstall) { Invoke-Installer -Dist $Stack -Target $t -Reinstall } else { Invoke-Installer -Dist $Stack -Target $t }
    $f | Add-Member -NotePropertyName Exit -NotePropertyValue $LASTEXITCODE
    $f | Add-Member -NotePropertyName Out -NotePropertyValue $out
    return $f
}
function Invoke-S3Second {
    param($Fixture)
    $t = $Fixture.Target
    Clear-SetupMarker -Target $t
    $health = Invoke-TargetHealth -Target $t
    & git -C $t add -A 2>&1 | Out-Null
    & git -C $t commit -qm 'apply the update' 2>&1 | Out-Null
    $second = Invoke-Installer -Dist $Fixture.Stack -Target $t
    $secondExit = $LASTEXITCODE
    $status = (& git -C $t status --porcelain | Out-String).Trim()
    return [pscustomobject]@{ Health = $health; Out = $second; Exit = $secondExit; Status = $status }
}
function Assert-S3Removed {
    param($Fixture, $Second, [string]$Name)
    $t = $Fixture.Target
    $o = $Fixture.Out
    Assert ($Fixture.Exit -eq 0) "$Name : update exited $($Fixture.Exit): $o"
    Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) "$Name : CLAUDE.md is still there. Output:`n$o"
    Assert-BytesEqual -Expected ([IO.File]::ReadAllBytes((Join-Path $repoRoot "dist/$($Fixture.Stack)/.claude/rules/framework.md"))) -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/rules/framework.md'))) -Message "$Name : the bridge is not the release's file"
    Assert ($o -match '(?m)^\s*removed: CLAUDE\.md \(the framework''s import stub; original in commit [0-9a-f]{40}\)\.') "$Name : no closing 'removed:' line. Output:`n$o"
    Assert ($o -match 'NOTICE: removing CLAUDE\.md: .*Claude Code 2\.1\.332 or newer is needed for that \(claude --version shows yours\)') "$Name : the removal message does not state the Claude Code floor. Output:`n$o"
    $commit = Get-S3Recovery -Output $o -Relative 'CLAUDE.md'
    Assert ($null -ne $commit) "$Name : the printed line that gives CLAUDE.md back was not found. Output:`n$o"
    Assert-BytesEqual -Expected $Fixture.StubBytes -Actual (Get-B469ShowBytes -Target $t -Spec "${commit}:./CLAUDE.md") -Message "$Name : the printed commit does not hold the original stub"
    $header = @([IO.File]::ReadAllLines((Join-Path $t 'AGENTS.md')) | Where-Object { $_.StartsWith('> This file is the repo-specific source of truth', [StringComparison]::Ordinal) })
    Assert ($header.Count -eq 1 -and $header[0] -ceq $s3HeaderNew) "$Name : the AGENTS.md header line was not reworded. Got: $($header -join ' | ')"
    # The health check ran with the set-up marker cleared, so its layout check really ran.
    $h = $Second.Health
    Assert ($h.Doctor -match '(?m)^\[OK\] Layout and version integrity') "$Name : the doctor's layout row did not run green. Doctor:`n$($h.Doctor)"
    Assert ($h.Doctor -match '(?m)^\[OK\] Leftover Claude instruction files') "$Name : the doctor's leftover row is not OK. Doctor:`n$($h.Doctor)"
    Assert ($h.DoctorExit -eq 0 -and $h.ChecksExit -eq 0) "$Name : health check exits $($h.DoctorExit)/$($h.ChecksExit). Template check:`n$($h.Checks)"
    Assert ($Second.Exit -eq 0 -and $Second.Status -eq '') "$Name : a second update exited $($Second.Exit) and left changes: $($Second.Status). Output:`n$($Second.Out)"
    Assert ($Second.Out -notmatch 'removing CLAUDE\.md|kept CLAUDE\.md|removed: CLAUDE\.md') "$Name : a second update mentions CLAUDE.md. Output:`n$($Second.Out)"
}

& {
    $runs = @{}
    try {
        foreach ($case in @(@('v0.90.0', 'dotnet'), @('v0.99.2', 'dotnet'), @('v0.99.2', 'angular'), @('v0.99.2', 'monorepo'))) {
            $r = Invoke-S3Scenario -Tag $case[0] -Stack $case[1]
            $r | Add-Member -NotePropertyName Second -NotePropertyValue (Invoke-S3Second -Fixture $r)
            $runs["$($case[0]) $($case[1])"] = $r
        }

        It 'B-572 S3: an update from v0.90.0 dotnet removes the CLAUDE.md stub, writes the bridge, and the original comes back from the printed commit' {
            $r = $runs['v0.90.0 dotnet']
            Assert (-not $r.PreviewChangedFiles) 'calibration: -WhatIf changed the target'
            Assert ($r.Preview -match '(?m)PLAN delete.*CLAUDE\.md') "-WhatIf did not plan the removal. Output:`n$($r.Preview)"
            Assert-S3Removed -Fixture $r -Second $r.Second -Name 'v0.90.0 dotnet'
        }
        It 'B-572 S3: an update from v0.99.2 dotnet removes the CLAUDE.md stub, writes the bridge, and the original comes back from the printed commit' {
            Assert-S3Removed -Fixture $runs['v0.99.2 dotnet'] -Second $runs['v0.99.2 dotnet'].Second -Name 'v0.99.2 dotnet'
        }
        It 'B-572 S3: an update from v0.99.2 angular removes the CLAUDE.md stub, writes the bridge, and the original comes back from the printed commit' {
            Assert-S3Removed -Fixture $runs['v0.99.2 angular'] -Second $runs['v0.99.2 angular'].Second -Name 'v0.99.2 angular'
        }
        It 'B-572 S3: an update from v0.99.2 monorepo removes the CLAUDE.md stub, writes the bridge, and the original comes back from the printed commit' {
            Assert-S3Removed -Fixture $runs['v0.99.2 monorepo'] -Second $runs['v0.99.2 monorepo'].Second -Name 'v0.99.2 monorepo'
        }
    } finally { foreach ($r in $runs.Values) { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue } }
}

# A CLAUDE.md the team edited is kept; the framework's own import lines are the only thing dropped from it, in the run that writes the bridge.
& {
    $team = "`r`n## Team notes`r`n- Always use the Foo helper.`r`n- Never touch Bar.`r`n"
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Prepare { param($t) [IO.File]::AppendAllText((Join-Path $t 'CLAUDE.md'), $team, [Text.UTF8Encoding]::new($false)) }
    try {
        $kept = if (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md')) { [IO.File]::ReadAllBytes((Join-Path $r.Target 'CLAUDE.md')) } else { [byte[]]@() }
        $second = Invoke-S3Second -Fixture $r
        $teamBytes = [Text.UTF8Encoding]::new($false).GetBytes($team)
        $text = [Text.UTF8Encoding]::new($false).GetString($kept)

        It 'B-572 S3: an edited CLAUDE.md is kept with its team lines byte for byte, loses only the framework import lines, and one NOTICE tells an agent what to do' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert ($kept.Length -gt 0) "CLAUDE.md was deleted. Output:`n$($r.Out)"
            Assert ($text -notmatch '(?m)^\s*@\.?/?AGENTS\.md' -and $text -notmatch 'framework-rules\.instructions\.md') "CLAUDE.md still imports the framework files. Got:`n$text"
            $trimmed = $text.TrimStart("`r", "`n")
            Assert ($trimmed.EndsWith($team.TrimStart("`r", "`n"), [StringComparison]::Ordinal)) "the team lines changed. Got:`n$text"
            Assert-BytesEqual -Expected ($s3Utf8.GetBytes($team.TrimStart("`r", "`n"))) -Actual ($s3Utf8.GetBytes($trimmed)) -Message 'the kept text is not the team lines byte for byte'
            $notice = @($r.Out -split '\r?\n' | Where-Object { $_ -match '^[ ]*NOTICE: kept CLAUDE\.md' })
            Assert ($notice.Count -eq 1) "expected one kept-NOTICE, got $($notice.Count). Output:`n$($r.Out)"
            Assert ($notice[0] -match 'docs/upgrade-checklist\.md, section "A CLAUDE\.md your team edited"' -and $notice[0] -match 'where each line of it would go in AGENTS\.md' -and $notice[0] -match 'delete CLAUDE\.md yourself only after the person agrees' -and $notice[0] -match 'with nobody to ask, leave the file and say so') "the NOTICE lacks the agent's instructions: $($notice[0])"
            $commit = Get-S3Recovery -Output $r.Out -Relative 'CLAUDE.md'
            Assert ($null -ne $commit) "no printed line gives the original back. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected $r.ClaudeBefore -Actual (Get-B469ShowBytes -Target $r.Target -Spec "${commit}:./CLAUDE.md") -Message 'the printed commit does not hold the original CLAUDE.md'
            Assert (Test-Path -LiteralPath (Join-Path $r.Target '.claude/rules/framework.md')) 'the bridge was not written'
        }
        It 'B-572 S3: a second update leaves the edited CLAUDE.md alone, prints the same NOTICE, and a later one removes it once only white space remains' {
            Assert ($second.Exit -eq 0 -and $second.Status -eq '') "a second update exited $($second.Exit) and left changes: $($second.Status). Output:`n$($second.Out)"
            Assert ($second.Out -match '(?m)^[ ]*NOTICE: kept CLAUDE\.md') "a second update does not repeat the NOTICE. Output:`n$($second.Out)"
            Assert ($second.Health.DoctorExit -eq 0 -and $second.Health.Doctor -match '(?m)^\[PENDING\] Leftover Claude instruction files') "the doctor does not point at the kept file. Doctor:`n$($second.Health.Doctor)"
            # The agent moved the lines and the person agreed; once only white space is left, the file is the framework's to remove.
            [IO.File]::WriteAllText((Join-Path $r.Target 'CLAUDE.md'), "`r`n`r`n", [Text.UTF8Encoding]::new($false))
            & git -C $r.Target add -A 2>&1 | Out-Null; & git -C $r.Target commit -qm 'lines moved' 2>&1 | Out-Null
            $third = Invoke-Installer -Dist 'dotnet' -Target $r.Target
            Assert ($LASTEXITCODE -eq 0) "the third update exited ${LASTEXITCODE}: $third"
            Assert (-not (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md'))) "CLAUDE.md, now white space, was not removed. Output:`n$third"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# A stub in another encoding (BOM, CRLF, a trailing blank) is still the stub.
& {
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Prepare { param($t) $p = Join-Path $t 'CLAUDE.md'; [IO.File]::WriteAllText($p, ([IO.File]::ReadAllText($p)).Replace("`r`n", "`n").Replace("`n", "`r`n") + "`r`n", [Text.UTF8Encoding]::new($true)) }
    try {
        It 'B-572 S3: a stub saved with a BOM, CRLF line endings and a trailing blank line is removed too' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert ($r.ClaudeBefore[0] -eq 0xEF) 'calibration: the fixture has no BOM'
            Assert (-not (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md'))) "the re-encoded stub was kept. Output:`n$($r.Out)"
            $commit = Get-S3Recovery -Output $r.Out -Relative 'CLAUDE.md'
            Assert ($null -ne $commit) "no printed recovery line. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected $r.ClaudeBefore -Actual (Get-B469ShowBytes -Target $r.Target -Spec "${commit}:./CLAUDE.md") -Message 'the printed commit does not hold the original bytes'
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# No Git: nothing holds the original, so a copy is saved under the folder Git ignores before the file is removed.
& {
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -NoGit
    try {
        It 'B-572 S3: in a target that is not a Git repository the stub is removed after a copy is saved under .claude/framework-update-backup' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert (-not (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md'))) "CLAUDE.md is still there. Output:`n$($r.Out)"
            $copy = Join-Path $r.Target '.claude/framework-update-backup/instruction-files/CLAUDE.md'
            Assert (Test-Path -LiteralPath $copy) "no copy was saved. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected $r.StubBytes -Actual ([IO.File]::ReadAllBytes($copy)) -Message 'the saved copy is not the original stub'
            Assert ($r.Out -match 'removed: CLAUDE\.md \(the framework''s import stub; original in \.claude/framework-update-backup/instruction-files/CLAUDE\.md\)') "the closing line does not name the copy. Output:`n$($r.Out)"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# -Reinstall: the stub is removed and held by the commit; a file with team lines moves its text into AGENTS.md as before.
& {
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Reinstall
    try {
        It 'B-572 S3: -Reinstall removes the CLAUDE.md stub, writes the bridge and says no CLAUDE.md is written' {
            Assert ($r.Exit -eq 0) "-Reinstall exited $($r.Exit): $($r.Out)"
            Assert (-not (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md'))) "CLAUDE.md is still there. Output:`n$($r.Out)"
            Assert (Test-Path -LiteralPath (Join-Path $r.Target '.claude/rules/framework.md')) "the bridge is missing. Output:`n$($r.Out)"
            Assert ($r.Out -notmatch 'CLAUDE\.md is now the import stub') "-Reinstall still describes an import stub. Output:`n$($r.Out)"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# An old layout (CLAUDE.md carried the team text, v0.85.0): its text moves into AGENTS.md, then CLAUDE.md is removed with the original held.
& {
    $r = Invoke-S3Scenario -Tag 'v0.85.0' -Prepare { param($t) [IO.File]::AppendAllText((Join-Path $t 'CLAUDE.md'), "`nB-572 TEAM SENTINEL`n", [Text.UTF8Encoding]::new($false)) }
    try {
        It 'B-572 S3: an old-layout install has its CLAUDE.md text moved into AGENTS.md and CLAUDE.md removed, the original held by the commit' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert (-not (Test-Path -LiteralPath (Join-Path $r.Target 'CLAUDE.md'))) "CLAUDE.md is still there. Output:`n$($r.Out)"
            Assert (([IO.File]::ReadAllText((Join-Path $r.Target 'AGENTS.md'))).Contains('B-572 TEAM SENTINEL')) "the team line did not reach AGENTS.md. Output:`n$($r.Out)"
            Assert (Test-Path -LiteralPath (Join-Path $r.Target '.claude/rules/framework.md')) "the bridge is missing. Output:`n$($r.Out)"
            $commit = Get-S3Recovery -Output $r.Out -Relative 'CLAUDE.md'
            Assert ($null -ne $commit) "no printed recovery line. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected $r.ClaudeBefore -Actual (Get-B469ShowBytes -Target $r.Target -Spec "${commit}:./CLAUDE.md") -Message 'the printed commit does not hold the original CLAUDE.md'
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}


# Where the bridge cannot be written (.claude/rules is a link), CLAUDE.md stays Claude Code's route to the rules and is kept as it is.
& {
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Prepare {
        param($t)
        $outside = Join-Path (Split-Path -Parent $t) 'outside-rules'
        [void][IO.Directory]::CreateDirectory($outside)
        New-Item -ItemType Junction -Path (Join-Path $t '.claude/rules') -Target $outside | Out-Null
    }
    try {
        It 'B-572 S3: when .claude/rules is a link the bridge is not written through it and the CLAUDE.md stub stays' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert-BytesEqual -Expected $r.StubBytes -Actual ([IO.File]::ReadAllBytes((Join-Path $r.Target 'CLAUDE.md'))) -Message "the stub changed although Claude Code has no other route. Output:`n$($r.Out)"
            Assert (@(Get-ChildItem -LiteralPath (Join-Path $r.Work 'outside-rules') -Force).Count -eq 0) 'the update wrote through the link'
            Assert ($r.Out -match 'CANT-VERIFY: did not write \.claude/rules/framework\.md: it is, or lies below, a link') "the refusal is not named. Output:`n$($r.Out)"
            Assert ($r.Out -match 'NOTICE: kept CLAUDE\.md as it is') "no NOTICE says the file stays. Output:`n$($r.Out)"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# A bridge that cannot be written, after the update already stripped CLAUDE.md of its imports, leaves Claude Code no route: the update says so.
& {
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Prepare { param($t) [IO.File]::AppendAllText((Join-Path $t 'CLAUDE.md'), "`n- Always use the Foo helper.`n", $s3Utf8) }
    try {
        $t = $r.Target
        & git -C $t add -A 2>&1 | Out-Null; & git -C $t commit -qm 'apply the update' 2>&1 | Out-Null
        Remove-Item -Recurse -Force -LiteralPath (Join-Path $t '.claude/rules')
        $outside = Join-Path $r.Work 'outside-rules'
        [void][IO.Directory]::CreateDirectory($outside)
        New-Item -ItemType Junction -Path (Join-Path $t '.claude/rules') -Target $outside | Out-Null
        & git -C $t add -A 2>&1 | Out-Null; & git -C $t commit -qm 'rules is a link' 2>&1 | Out-Null
        $second = Invoke-Installer -Dist 'dotnet' -Target $t
        $secondExit = $LASTEXITCODE
        It 'B-572 S3: when the bridge cannot be written and CLAUDE.md no longer imports AGENTS.md, the update says Claude Code has no route instead of calling CLAUDE.md the route' {
            Assert ($r.Exit -eq 0 -and $secondExit -eq 0) "calibration: updates exited $($r.Exit) and ${secondExit}: $($r.Out)`n$second"
            Assert (([IO.File]::ReadAllText((Join-Path $t 'CLAUDE.md'))) -cnotmatch '@AGENTS\.md') 'calibration: the first update left an import in CLAUDE.md'
            Assert ($second -notmatch 'is still the route Claude Code reads') "the update still calls CLAUDE.md the route. Output:`n$second"
            Assert ($second -match 'CANT-VERIFY: CLAUDE\.md has no line that is only @AGENTS\.md.*Claude Code now has no route to AGENTS\.md and the framework rules.*add the line @AGENTS\.md to CLAUDE\.md') "no CANT-VERIFY says Claude Code has no route. Output:`n$second"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# An old-layout CLAUDE.md is moved into AGENTS.md even when a team's own file sits at the bridge path; CLAUDE.md ends as the two imports.
& {
    $teamRule = "TEAM RULE FILE`n"
    $r = Invoke-S3Scenario -Tag 'v0.85.0' -Prepare {
        param($t)
        [IO.File]::AppendAllText((Join-Path $t 'CLAUDE.md'), "`nB572 TEAM SENTINEL`n", $s3Utf8)
        [void][IO.Directory]::CreateDirectory((Join-Path $t '.claude/rules'))
        [IO.File]::WriteAllText((Join-Path $t '.claude/rules/framework.md'), $teamRule, $s3Utf8)
    }
    try {
        It 'B-572 S3: an old-layout CLAUDE.md is moved into AGENTS.md when a team file is at the bridge path, CLAUDE.md becomes the two imports and the team file is untouched' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            Assert (([IO.File]::ReadAllText((Join-Path $r.Target 'AGENTS.md'))).Contains('B572 TEAM SENTINEL')) "the team line did not reach AGENTS.md. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected ($s3Utf8.GetBytes("@AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n")) -Actual ([IO.File]::ReadAllBytes((Join-Path $r.Target 'CLAUDE.md'))) -Message "CLAUDE.md is not the two imports. Output:`n$($r.Out)"
            Assert ($r.Out -match '(?m)^\s*LAYOUT: moving the project instructions from CLAUDE\.md into AGENTS\.md') "no LAYOUT line. Output:`n$($r.Out)"
            Assert-BytesEqual -Expected ($s3Utf8.GetBytes($teamRule)) -Actual ([IO.File]::ReadAllBytes((Join-Path $r.Target '.claude/rules/framework.md'))) -Message 'the team file at the bridge path changed'
            Assert ($r.Out -notmatch 'is still the route Claude Code reads') "the update calls a CLAUDE.md that was rewritten as the stub 'still the route' with no import check. Output:`n$($r.Out)"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# Only a framework import line is dropped: not one a team indents into a code block or writes with other text on the line. A team line that shows an HTML comment opener does not stop the drop.
& {
    $team = "## Notes`n`nWrite comments as ``<!--`` only.`n`nTo import it, write:`n`n    @AGENTS.md`n`n- @./AGENTS.md # note`n"
    $r = Invoke-S3Scenario -Tag 'v0.99.2' -Prepare { param($t) [IO.File]::AppendAllText((Join-Path $t 'CLAUDE.md'), "`n" + $team + "@./AGENTS.md`n", $s3Utf8) }
    try {
        It 'B-572 S3: the update keeps an import line shown in an indented code block or beside other text, and drops the bare lines below a line that shows a comment opener' {
            Assert ($r.Exit -eq 0) "update exited $($r.Exit): $($r.Out)"
            $kept = $s3Utf8.GetString([IO.File]::ReadAllBytes((Join-Path $r.Target 'CLAUDE.md')))
            Assert-BytesEqual -Expected ($s3Utf8.GetBytes($team)) -Actual ($s3Utf8.GetBytes($kept)) -Message "the kept CLAUDE.md is not the team's lines byte for byte (only the bare import lines go). Got:`n$kept"
            Assert ($r.Out -match 'A line of yours still names AGENTS\.md or the framework rules; if Claude Code imports it, that file loads twice') "the NOTICE does not say a remaining line names AGENTS.md. Output:`n$($r.Out)"
        }
    } finally { Remove-Item -Recurse -Force $r.Work -ErrorAction SilentlyContinue }
}

# A brownfield install archives a team's CLAUDE.md and .claude/CLAUDE.md like any collision, and writes none.
& {
    $bf = Join-Path ([IO.Path]::GetTempPath()) ('b572-bf-' + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory((Join-Path $bf '.claude'))
    [IO.File]::WriteAllText((Join-Path $bf 'CLAUDE.md'), "# Team`nB572 TEAM LINE`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $bf '.claude/CLAUDE.md'), "# Local`nB572 LOCAL LINE`n", [Text.UTF8Encoding]::new($false))
    & git -C $bf init -q 2>&1 | Out-Null
    & git -C $bf config user.email 'fixture@example.test'; & git -C $bf config user.name 'Fixture'; & git -C $bf config core.autocrlf false
    & git -C $bf add -A 2>&1 | Out-Null; & git -C $bf commit -qm base 2>&1 | Out-Null
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $bf
        $exit = $LASTEXITCODE
        It 'B-572 S3: a brownfield install archives CLAUDE.md and .claude/CLAUDE.md, byte for byte, and writes no CLAUDE.md' {
            Assert ($exit -eq 0 -and $out -match 'mode: brownfield') "the brownfield install failed (exit $exit): $out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $bf 'CLAUDE.md')) -and -not (Test-Path -LiteralPath (Join-Path $bf '.claude/CLAUDE.md'))) "a CLAUDE.md is still in the target. Output:`n$out"
            Assert ([IO.File]::ReadAllText((Join-Path $bf 'docs/pre-adoption/CLAUDE.md')).Contains('B572 TEAM LINE')) 'the team CLAUDE.md was not archived'
            Assert ([IO.File]::ReadAllText((Join-Path $bf 'docs/pre-adoption/.claude/CLAUDE.md')).Contains('B572 LOCAL LINE')) 'the .claude/CLAUDE.md was not archived'
            Assert (Test-Path -LiteralPath (Join-Path $bf '.claude/rules/framework.md') -PathType Leaf) 'the bridge was not written'
        }
    } finally { Remove-Item -Recurse -Force $bf -ErrorAction SilentlyContinue }
}

# Retire package-version table: updating a v1.1.0 FRAMEWORK-CONTEXT.md edited with a filled Detected Framework Packages table
# rewrites the Maintenance and Versioning caveat header lines, leaves the filled table and every other byte untouched, and emits NOTICE.
& {
    $v110Text = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.1.0:dist/dotnet/FRAMEWORK-CONTEXT.md'))
    $filled = $v110Text.Replace(
        "<!-- DETECTED_FRAMEWORK_PACKAGES_PENDING: run /bootstrap to populate. -->`n`n| Package | Version | Source (csproj / Directory.Packages.props) |`n|---------|---------|--------------------------------------------|`n| _(populated by /bootstrap)_ | _ | _ |",
        "| Package | Version | Source |`n|---------|---------|--------|`n| Acme.Core | 2.1.0 | src/App/App.csproj |"
    )
    $newLines = [IO.File]::ReadAllText((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'), $copilotUtf8).Split([char]10)
    $oldLines = $v110Text.Split([char]10)
    $oldMaint = (@($oldLines | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $newMaint = (@($newLines | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $oldVer = (@($oldLines | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $newVer = (@($newLines | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $t = New-SeedConsumer -Files @{ 'FRAMEWORK-CONTEXT.md' = $copilotUtf8.GetBytes($filled) } -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        It 'old seed lines: FRAMEWORK-CONTEXT.md from v1.1.0 with a filled package table rewrites both header lines and keeps the table byte for byte' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($filled.Contains('| Acme.Core | 2.1.0 | src/App/App.csproj |') -and $filled.Contains($oldMaint) -and $filled.Contains($oldVer)) 'calibration: fixture lacks filled table or v1.1.0 header lines'
            $expected = $filled.Replace($oldMaint, $newMaint).Replace($oldVer, $newVer)
            Assert ($copilotUtf8.GetString((Get-SeedBytes $t 'FRAMEWORK-CONTEXT.md')) -ceq $expected) "FRAMEWORK-CONTEXT.md is not the old file with only both header lines reworded. Output:`n$out"
            Assert ((Get-CopilotLines $out "updating 2 old template lines in FRAMEWORK-CONTEXT\.md to this release's wording \(the package-version table FRAMEWORK-CONTEXT\.md no longer keeps\)").Count -eq 1) "expected one NOTICE counting 2 lines in FRAMEWORK-CONTEXT.md. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# Always-loaded slimming (Group B): updating a v1.1.0 dotnet install retires/rewords unmodified shipped AGENTS.md template lines
# while preserving the Claude Code bridge header, custom team conventions, the closed Architecture Decisions HTML comment, and any line with a hanging team line directly underneath it.
& {
    $v110Agents = $copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $teamRule = '- Use explicit UTC timestamps for all audit records (team convention).'
    $seeded = $v110Agents.Replace('_Not yet populated.', "$teamRule`n`n_Not yet populated.")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($seeded) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        It 'always-loaded slimming: updating a v1.1.0 dotnet AGENTS.md removes/rewords unmodified template prose and keeps custom conventions' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($after.Contains($teamRule)) 'custom team convention was lost'
            Assert ($after.Contains('Edit it here; Claude Code loads it through `.claude/rules/framework.md`.')) 'Claude Code bridge header pointer was unexpectedly removed'
            Assert (-not $after.Contains('Per-developer working preferences')) 'old Per-developer working preferences line remained'
            Assert (-not $after.Contains(">`n`n---")) 'dangling trailing blockquote separator remained in upgraded AGENTS.md header'
            Assert ($after.Contains('anchors the prompt cache')) 'multi-line Architecture Decisions HTML comment must stay closed on brownfield line cleanup'
            Assert (-not $after.Contains('every write step in a skill waits for that approval.')) 'old duplicate Common Tasks paragraph remained'
            Assert (-not $after.Contains('shared canonical location for Claude Code and supported GitHub Copilot skill surfaces')) 'old /bootstrap project-skill paragraph remained'
            Assert (-not $after.Contains('audit teams treat these differently.')) 'old verbose Registers line remained'
            Assert (-not $after.Contains('Items 8–12 can significantly expand or reshape a diff.')) 'old Boy Scout trailing note remained'
            Assert (-not $after.Contains('append-only chronological history (plus the declined-recipe registry)')) 'old What We''ve Learned 2nd paragraph remained'
            Assert ($after.Contains('Invoke a matching skill below (read-only — no code, doc, or wiki writes until approval per framework rules) only when repository evidence satisfies its gate:')) 'new concise Common Tasks intro missing'
            Assert ($after.Contains('To retire a `/bootstrap`-generated project skill under `.claude/skills/`')) 'new concise Declined recipe line missing'
            Assert ($after.Contains('via `/security-gate` — never merge them.')) 'new concise Registers line missing'
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $v104Agents = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.4:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($v104Agents) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out1 = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit1 = $LASTEXITCODE
        $after1 = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        & git -C $t add -A
        & git -C $t commit -q -m 'update 1'
        $out2 = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit2 = $LASTEXITCODE
        $after2 = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        $newIntro = 'Invoke a matching skill below (read-only — no code, doc, or wiki writes until approval per framework rules) only when repository evidence satisfies its gate:'
        $introCount = ([regex]::Matches($after1, [regex]::Escape($newIntro))).Count
        It 'always-loaded slimming: updating a v1.0.4 dotnet AGENTS.md produces the new Common Tasks gate line once and is idempotent' {
            Assert ($exit1 -eq 0 -and $exit2 -eq 0) "update exited $exit1 / $exit2"
            Assert ($introCount -eq 1) "expected new Common Tasks intro exactly once, got $introCount. AGENTS.md:`n$after1"
            Assert (-not $after1.Contains('When a task matches a skill below, invoke that skill with your skill tool before planning or editing.')) 'old v1.0.4 Common Tasks intro remained'
            Assert (-not $after1.Contains('Skills are a delivery-profile superset')) 'old superset line remained'
            Assert (-not $after1.Contains('evidence satisfies the gate:')) 'old wrapped evidence-gate continuation remained'
            Assert ($after1 -ceq $after2) 'second install.ps1 run was not idempotent on v1.0.4 AGENTS.md'
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $v110Agents = $copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $oldBoot = '`/bootstrap` writes a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times, and adds its line here. Asked to remove one, delete its folder and its line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`, so it is not written again.'
    $teamHang = 'Our team stores skill drafts in docs/skill-notes before enabling them.'
    $seeded = $v110Agents.Replace("$oldBoot`n", "$oldBoot`n$teamHang`n")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($seeded) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        It 'always-loaded slimming: a team line hanging directly below the v1.1.0 /bootstrap paragraph keeps both intact with a NOTICE' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($seeded.Contains("$oldBoot`n$teamHang`n")) 'calibration: hanging line was not injected into v1.1.0 fixture'
            Assert ($after.Contains("$oldBoot`n$teamHang`n")) 'old /bootstrap line or hanging team line was not kept intact'
            Assert ($out -match 'NOTICE: kept old template text in AGENTS\.md as it is:') "missing kept-template NOTICE. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $v104Agents = $copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.4:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $l1 = 'Skills are a delivery-profile superset, not evidence that they apply. Use only when repository'
    $l2 = 'evidence satisfies the gate:'
    $teamBelow = 'Our team requires tech-lead sign-off before enabling any new skill gate.'
    $seededBelow = $v104Agents.Replace("$l1`n$l2`n", "$l1`n$l2`n$teamBelow`n")
    $t1 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededBelow) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out1 = Invoke-Installer -Dist 'dotnet' -Target $t1
        $exit1 = $LASTEXITCODE
        $after1 = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t1 'AGENTS.md')))
        It 'always-loaded slimming: Attack 1A team line below wrapped Common Tasks keeps both lines verbatim' {
            Assert ($exit1 -eq 0) "update exited ${exit1}: $out1"
            Assert ($after1.Contains("$l1`n$l2`n$teamBelow`n")) "wrapped Common Tasks pair was corrupted:`n$after1"
            Assert (-not $after1.Contains('Invoke a matching skill below')) 'wrapped pair was half-rewritten'
            Assert ($out1 -match 'NOTICE: kept old template text in AGENTS\.md as it is:') "missing kept-template NOTICE. Output:`n$out1"
        }
    } finally { Remove-Item -Recurse -Force $t1 -ErrorAction SilentlyContinue }

    $teamAbove = 'Our team enforces a stricter skill policy:'
    $seededAbove = $v104Agents.Replace("$l1`n$l2`n", "$teamAbove`n$l1`n$l2`n")
    $t2 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededAbove) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out2 = Invoke-Installer -Dist 'dotnet' -Target $t2
        $exit2 = $LASTEXITCODE
        $after2 = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t2 'AGENTS.md')))
        It 'always-loaded slimming: Attack 1B team line above wrapped Common Tasks keeps both lines verbatim' {
            Assert ($exit2 -eq 0) "update exited ${exit2}: $out2"
            Assert ($after2.Contains("$teamAbove`n$l1`n$l2`n")) "wrapped Common Tasks pair was truncated:`n$after2"
            Assert ($out2 -match 'NOTICE: kept old template text in AGENTS\.md as it is:') "missing kept-template NOTICE. Output:`n$out2"
        }
    } finally { Remove-Item -Recurse -Force $t2 -ErrorAction SilentlyContinue }

    $v110Agents = $copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $oldReg = '**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.'
    $oldPerDev = '> **Per-developer working preferences** (e.g. "skip trailing summaries", "prefer named functions") belong in **Claude Code''s persistent memory**, not in this file. Use phrasings like "remember to do X" during sessions; AGENTS.md is for repo-shared conventions only.'
    $regHang = 'Medium findings carry a 90-day SLA alongside Critical/High above.'
    $perDevHang = '> Exception: team-wide formatting preferences DO belong in this file.'
    $seededC = $v110Agents.Replace("$oldReg`n", "$oldReg`n$regHang`n").Replace("$oldPerDev`n", "$oldPerDev`n$perDevHang`n")
    $t3 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededC) -Stamp ($copilotUtf8.GetString((Get-CopilotReleasedBytes '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
    try {
        $out3 = Invoke-Installer -Dist 'dotnet' -Target $t3
        $exit3 = $LASTEXITCODE
        $after3 = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t3 'AGENTS.md')))
        It 'always-loaded slimming: Attack 1C hanging lines under Registers and Per-developer keep both intact with NOTICE' {
            Assert ($exit3 -eq 0) "update exited ${exit3}: $out3"
            Assert ($seededC.Contains("$oldReg`n$regHang`n") -and $seededC.Contains("$oldPerDev`n$perDevHang`n")) 'calibration: hanging lines were not injected into v1.1.0 fixture'
            Assert ($after3.Contains("$oldReg`n$regHang`n")) 'old Registers line or team SLA continuation was lost'
            Assert ($after3.Contains("$oldPerDev`n$perDevHang`n")) 'old Per-developer line or team exception was lost'
            Assert ($out3 -match 'NOTICE: kept old template text in AGENTS\.md as it is:') "missing kept-template NOTICE. Output:`n$out3"
        }
    } finally { Remove-Item -Recurse -Force $t3 -ErrorAction SilentlyContinue }
}

exit (Write-TestSummary 'UpdateDelivery4.Tests')
