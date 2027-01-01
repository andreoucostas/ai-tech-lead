# Asserts B-97's delivery contract by BEHAVIOR: run the shipped installer in UPDATE mode over a
# fixture shaped like a real pre-B-97 consumer, then observe what the consumer actually gets.
# Does NOT ship.
#
# Why this exists: B-97 found that no change to CLAUDE.md -- or any protected file -- had reached an
# already-bootstrapped consumer for 24 releases, because the installer restores the consumer's own
# copy over the new one. That protection is CORRECT and must not regress; the fix routes the
# framework-owned rules to an UNPROTECTED carrier instead. Both halves of that are behavioral, and
# InstallerContract.Tests.ps1 covers only greenfield and brownfield -- update mode, the mode every
# existing consumer actually runs, had no test at all.
#
# The two properties that must never silently swap places:
#   PROTECTED  (CLAUDE.md and the append-only ADR log) -> update leaves consumer bytes identical.
#   UNPROTECTED (carrier)                              -> update overwrites it, even if edited.
# A regression in either direction is invisible in a diff and catastrophic in the field, which is
# why this is asserted by running the installer rather than by reading its source.
#
# Split in four for CI wall time (B-510): this file holds the first quarter of the cases, up to B-308;
# UpdateDelivery3.Tests.ps1 the second, from B-320; UpdateDelivery2.Tests.ps1 the third, from B-471 (c);
# UpdateDelivery4.Tests.ps1 the fourth; and _UpdateDelivery.ps1 the fixtures and helpers they share.
. (Join-Path $PSScriptRoot '_UpdateDelivery.ps1')

Reset-Tests

$powerShellExtension = 'ps1'
& {
    $dist = 'dotnet'
    $target = New-LegacyConsumer -Stack $dist
    $claudePath = Join-Path $target 'CLAUDE.md'
    $legacySkillPath = Join-Path $target '.claude/skills/add-warehouse-load/SKILL.md'
    $legacySkillBefore = [IO.File]::ReadAllBytes($legacySkillPath)
    $carrierPath = Join-Path $target $carrierRel
    $adrPath = Join-Path $target 'docs/architecture-decisions.md'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $adrPath) | Out-Null
    [IO.File]::WriteAllText($adrPath, "# Architecture Decisions`n`n## ADR-042: Consumer sentinel`n- **Decision**: preserve these bytes.`n", [Text.UTF8Encoding]::new($false))

    $before = Get-Hash $claudePath
    $agentsPath = Join-Path $target 'AGENTS.md'
    $agentsBefore = [IO.File]::ReadAllBytes($agentsPath)
    $copilotPath = Join-Path $target '.github/copilot-instructions.md'
    $copilotBefore = [IO.File]::ReadAllBytes($copilotPath)
    $adrBefore = [IO.File]::ReadAllBytes($adrPath)
    $learningsPath = Join-Path $target 'LEARNINGS.md'
    $learningsBefore = [IO.File]::ReadAllBytes($learningsPath)
    $patternPath = Join-Path $target '.claude/skills/add-warehouse-load/references/project-pattern.md'
    $patternBefore = [IO.File]::ReadAllBytes($patternPath)
    $out = Invoke-Installer -Dist $dist -Target $target
    $installExit = $LASTEXITCODE

    It "update completes and reports success ($powerShellExtension)" {
        Assert ($installExit -eq 0) "update exited ${installExit}: $out"
        Assert ($out -match 'Done \(update\)') "update did not print its completion banner: $out"
    }

    It "update mode is detected ($powerShellExtension)" {
        Assert ($out -match 'mode: update') "installer did not enter update mode. stdout:`n$out"
    }

    It "update disclosure precedes the first target mutation ($powerShellExtension)" {
        $preflightAt = $out.IndexOf('UPDATE PREFLIGHT: This update replaces framework-owned files, including .claude/settings.json.')
        $backupAt = $out.IndexOf('saved pre-update settings: .claude/.state/settings.json.pre-update')
        Assert ($preflightAt -ge 0) "update preflight disclosure was absent. stdout:`n$out"
        Assert ($out -match 'committed, stashed, or copied') 'update preflight omitted the preservation action'
        Assert ($out -match 'Review the resulting diff before committing') 'update preflight omitted diff review'
        Assert ($backupAt -gt $preflightAt) "settings backup (the first target mutation) was reported before the disclosure. stdout:`n$out"
    }

    It "settings backup is named and round-trips the consumer edit before refresh ($powerShellExtension)" {
        $backup = Join-Path $target '.claude/.state/settings.json.pre-update'
        Assert (Test-Path -LiteralPath $backup -PathType Leaf) 'rolling settings backup was not created'
        Assert ((Get-Content -LiteralPath $backup -Raw) -match 'recover me') 'consumer settings edit was not recoverable from the backup'
        # consumerEdit is a top-level key the release does not define, so the refresh carries it (B-486); what proves the
        # refresh is that the release's own hook registrations are in the file beside it.
        $refreshed = Get-Content -LiteralPath (Join-Path $target '.claude/settings.json') -Raw
        Assert ($refreshed -match 'hooks/session-start\.ps1') 'framework settings were not refreshed after backup'
        Assert ($refreshed -match '"consumerEdit": "recover me"') 'the consumer key the release does not define was not carried into the refreshed settings'
    }

    # THE assertions. If either fails, the framework is destroying consumer content.
    It "update leaves protected consumer documents byte-identical ($powerShellExtension)" {
        Assert ((Get-Hash $claudePath) -eq $before) 'update mode modified CLAUDE.md -- the v0.20.0 protection has regressed'
        Assert-BytesEqual -Expected $agentsBefore -Actual ([IO.File]::ReadAllBytes($agentsPath)) -Message 'update mode modified protected AGENTS.md'
        Assert-BytesEqual -Expected $copilotBefore -Actual ([IO.File]::ReadAllBytes($copilotPath)) -Message 'update mode modified protected copilot instructions'
        Assert-BytesEqual -Expected $adrBefore -Actual ([IO.File]::ReadAllBytes($adrPath)) -Message 'update mode replaced the consumer append-only ADR log'
        Assert-BytesEqual -Expected $learningsExpectedBytes -Actual $learningsBefore -Message 'disabled-skill fixture was not exact BOM + HT + CRLF input'
        Assert-BytesEqual -Expected $learningsBefore -Actual ([IO.File]::ReadAllBytes($learningsPath)) -Message 'update mode modified the protected disabled-skill ledger'
        Assert ($out -match '(?m)^PLAN preserve docs/architecture-decisions\.md\r?$') "update operation plan did not classify the consumer ADR log as preserved. Output:`n$out"
        Assert ($out -match 'AGENTS\.md is not the retired generated mirror') "a declined layout migration was not reported. Output:`n$out"
        Assert-BytesEqual -Expected $patternBefore -Actual ([IO.File]::ReadAllBytes($patternPath)) -Message 'ordinary update modified consumer-owned project-pattern sidecar'
    }

    It "update delivers the unprotected carrier ($powerShellExtension)" {
        Assert (Test-Path -LiteralPath $carrierPath) "carrier $carrierRel was not installed"
        $shipped = Get-Hash (Join-Path $repoRoot "dist/$dist/$carrierRel")
        Assert ((Get-Hash $carrierPath) -eq $shipped) 'installed carrier does not match the shipped one'
        Assert ((Get-Content -LiteralPath $carrierPath -Raw).Contains('Every bug-fix edit must be necessary')) 'installed framework-owned carrier omitted the B-231 scope'
    }

    It "update refreshes framework skills while preserving consumer ownership ($powerShellExtension)" {
        $warehousePath = Join-Path $target '.claude/skills/add-warehouse-load/SKILL.md'
        $warehouse = [IO.File]::ReadAllText($warehousePath, [Text.UTF8Encoding]::new($false))
        $shippedWarehouse = [IO.File]::ReadAllText((Join-Path $repoRoot "dist/$dist/.claude/skills/add-warehouse-load/SKILL.md"))
        $consumerExemplar = 'For a concrete current instance in this repo, see `warehouse/LoadSales.sql` — reproduce its **conventions and structure**, not its contents; CLAUDE.md > Conventions wins on any conflict.'
        $legacyHasBom = $legacySkillBefore.Length -ge 3 -and $legacySkillBefore[0] -eq 0xEF -and $legacySkillBefore[1] -eq 0xBB -and $legacySkillBefore[2] -eq 0xBF
        $legacySkillText = [Text.UTF8Encoding]::new($false, $true).GetString($legacySkillBefore)
        Assert (-not $legacyHasBom) 'consumer exemplar fixture unexpectedly has a UTF-8 BOM'
        Assert ($legacySkillText.Contains([string][char]0x2014)) 'consumer exemplar fixture lost its non-ASCII em dash'
        $withoutConsumerExemplar = [regex]::Replace($warehouse, '(?m)^' + [regex]::Escape($consumerExemplar) + '\r?\n?', '')
        Assert ((Normalize-SkillText $withoutConsumerExemplar) -ceq (Normalize-SkillText $shippedWarehouse)) 'installed framework skill body does not exactly match the shipped framework body after removing only the preserved consumer exemplar'
        Assert ($warehouse.Contains($consumerExemplar)) 'the exact non-ASCII consumer exemplar was not preserved'
        Assert ($warehouse -match 'warehouse/LoadSales.sql') 'the consumer exemplar was lost'
        Assert ((Get-Content (Join-Path $target '.claude/skills/local-release/SKILL.md') -Raw) -match 'Consumer recipe') 'origin: discovered skill was overwritten'
        Assert (-not (Test-Path (Join-Path $target '.claude/skills/perf'))) 'disabled framework skill was reactivated'
        Assert (Test-Path (Join-Path $target '.claude/disabled-skills/perf/SKILL.md')) 'disabled framework skill was not refreshed in its inactive location'
        Assert (Test-Path (Join-Path $target '.claude/framework-update-backup/skills')) 'one-time pre-update skill archive was not created'
    }

    # The re-append rewrites a framework-owned file, so its bytes must not depend on the host: Windows
    # PowerShell 5.1's Set-Content -Encoding UTF8 added a BOM and a CRLF after the text's own newline.
    It "a skill whose exemplar is re-appended has no BOM and ends in exactly one newline ($powerShellExtension)" {
        $bytes = [IO.File]::ReadAllBytes((Join-Path $target '.claude/skills/add-warehouse-load/SKILL.md'))
        Assert (-not ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)) 'the rewritten SKILL.md starts with a UTF-8 BOM'
        $n = $bytes.Length
        Assert ($n -ge 2 -and $bytes[$n - 1] -eq 0x0A -and $bytes[$n - 2] -ne 0x0A -and $bytes[$n - 2] -ne 0x0D) "the rewritten SKILL.md does not end in exactly one LF (last bytes: $($bytes[($n - 3)..($n - 1)] -join ','))"
    }

    # The un-migrated consumer must be TOLD, on both surfaces (meta-invariant #5).
    It "session-start emits the migration pointer on both surfaces ($powerShellExtension)" {
        $hook = Join-Path $target ".claude/hooks/session-start.$powerShellExtension"
        Assert (Test-Path -LiteralPath $hook) "session-start.$powerShellExtension missing from the installed repo"
        Push-Location $target
        try {
            $claude = Invoke-Hook -Path $hook -Json '{"hook_event_name":"SessionStart"}'
            $copilot = Invoke-Hook -Path $hook -Json '{"event":"sessionStart"}'
        } finally { Pop-Location }
        # From 1.0.0 the bridge delivers the rules, so the pointer says the CLAUDE.md that stays is still here (B-572).
        Assert ($claude.Out -match 'CLAUDE\.md is still here') "Claude surface: no pointer. stdout:`n$($claude.Out)"
        Assert ($copilot.Out -match 'additionalContext') 'Copilot surface: output was not the JSON additionalContext shape'
        Assert ($copilot.Out -match 'CLAUDE\.md is still here') 'Copilot surface: pointer absent from additionalContext'
    }

    It "doctor reports MISSING delivery and defers protected-file sync ($powerShellExtension)" {
        $doc = Join-Path $target "scripts/framework-doctor.$powerShellExtension"
        Push-Location $target
        try {
            $d = & (Get-PsExe) -NoProfile -File $doc 2>&1 | Out-String
        } finally { Pop-Location }
        # The bridge the update wrote delivers the rules, so the delivery row is OK; the CLAUDE.md that stays is named (B-572).
        Assert ($d -match '\[OK\][^\r\n]*Framework rules delivery') "the delivery row is not OK after the bridge was written. output:`n$d"
        Assert ($d -match '\[PENDING\][^\r\n]*Leftover Claude instruction files[^\r\n]*CLAUDE\.md') "no row names the CLAUDE.md that stays. output:`n$d"
        # The sync row used to say DIVERGED here, from a version-stamp comparison that could not
        # see migration state at all. An un-migrated consumer's stale stamp is expected, not a
        # finding, and the delivery row above already states the problem and its fix -- so this row
        # defers rather than double-reporting.
        Assert ($d -match '\[PENDING\][^\r\n]*Protected-file sync[^\r\n]*Verification Rules \(CLAUDE\.md\)') "sync row did not name the stale inline sections. output:`n$d"
        Assert ($d -notmatch 'DIVERGED') 'the version-proxy DIVERGED verdict is back'
        Assert ($d -notmatch 'you are behind') 'doctor claimed "you are behind" -- it cannot know that'
    }

    # The half-migrated consumer: import added, stale inline sections left in place. This is the
    # state the shipped pointer's "and delete them" exists to prevent, and nothing verified it.
    It "doctor names the sections a half-migrated consumer must still delete ($powerShellExtension)" {
        $doc = Join-Path $target "scripts/framework-doctor.$powerShellExtension"
        $before = Get-Content $claudePath -Raw
        try {
            Set-Content $claudePath ($importLine + "`n`n" + $before) -Encoding utf8
            Push-Location $target
            try {
                $d = & (Get-PsExe) -NoProfile -File $doc 2>&1 | Out-String
            } finally { Pop-Location }
            Assert ($d -match '\[PENDING\][^\r\n]*Protected-file sync') "half-migrated consumer not reported PENDING. output:`n$d"
            Assert ($d -match 'Verification Rules') 'the row did not name the sections still inline'
            Assert ($d -notmatch 'Boy Scout') 'Boy Scout Rule was flagged -- it stays in CLAUDE.md by design'
        } finally { Set-Content $claudePath $before -Encoding utf8 }
    }

    # Perform the one-time migration the pointer asks for, then prove the noise stops.
    It "migrating silences the pointer and clears the doctor rows ($powerShellExtension)" {
        $migrated = (Get-Content $claudePath -Raw) -replace '(?ms)^## Verification Rules.*?(?=^## Conventions)', "$importLine`n`n"
        $migrated = $migrated -replace '(?ms)^## Agentic Workflow.*$', ''
        $current = (Get-Content (Join-Path $repoRoot "dist/$dist/.claude/framework-version.json") -Raw)
        if ($current -match '"version"\s*:\s*"([^"]+)"') { $migrated = $migrated -replace "version: $staleVersion", "version: $($matches[1])" }
        Set-Content $claudePath $migrated -Encoding utf8
        $hook = Join-Path $target ".claude/hooks/session-start.$powerShellExtension"
        $doc = Join-Path $target "scripts/framework-doctor.$powerShellExtension"
        Push-Location $target
        try {
            $s = Invoke-Hook -Path $hook -Json '{"hook_event_name":"SessionStart"}'
            $d = & (Get-PsExe) -NoProfile -File $doc 2>&1 | Out-String
        } finally { Pop-Location }
        Assert ($s.Out -notmatch 'Framework rules migration') "pointer still fires after migration:`n$($s.Out)"
        Assert ($d -match '\[OK\][^\r\n]*Framework rules delivery') "delivery row not OK after migration. output:`n$d"
        Assert ($d -notmatch 'DIVERGED') 'sync row still DIVERGED after the stamp was bumped'
    }

    # The carrier is framework-owned. Overwriting a consumer edit is DELIBERATE -- assert it, so the
    # behaviour is disclosed and cannot drift into "sometimes preserved".
    It "a consumer-edited carrier is overwritten on the next update ($powerShellExtension)" {
        Add-Content -LiteralPath $carrierPath -Value "`nCONSUMER EDIT THAT MUST NOT SURVIVE`n"
        Invoke-Installer -Dist $dist -Target $target | Out-Null
        $after = Get-Content -LiteralPath $carrierPath -Raw
        Assert ($after -notmatch 'CONSUMER EDIT THAT MUST NOT SURVIVE') 'the carrier is framework-owned but a consumer edit survived update'
    }

    Remove-Item -Recurse -Force $target -ErrorAction SilentlyContinue
}

# B-272: the older layout (instructions in CLAUDE.md, AGENTS.md a generated mirror) moves once.
# Consumer text survives byte-for-byte in the backups and line-for-line in AGENTS.md; only the
# template lines that describe the old layout, and the import that moves to the stub, change.
$powerShellExtension = 'ps1'
& {
    $dist = 'dotnet'
    $t = Join-Path ([IO.Path]::GetTempPath()) "b272layout-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
    $bomUtf8 = [Text.UTF8Encoding]::new($true)
    $stampAndTitle = @('<!--', 'ai-tech-lead-framework', '  template: dotnet', '  version: 0.89.2', '  applied: 2026-09-01', '-->', '# Acme Billing', '')
    $body = @('## Conventions', '', 'Money is decimal(19,4); never float. B272 CONSUMER SENTINEL — DO NOT CLOBBER.', '',
        '> Our Codex bot mirrors this: never in AGENTS.md edits, and CLAUDE.md wins on any conflict with README.md.', '',
        '```md', '<!-- FRAMEWORK-OWNED: example -->', '@.github/instructions/framework-rules.instructions.md', '```', '',
        '## Boy Scout Rule', '', 'Delete commented-out code.')
    $bodyText = (@($body) -join "`n") + "`n"
    $claudeText = ((@($stampAndTitle) + @(
        '> This file is the repo-specific source of truth for AI-assisted development in this repository and imports the framework rules below.'
        '> Claude Code and supported GitHub Copilot agent surfaces load this file directly. **[AGENTS.md](./AGENTS.md)** is the generated portable mirror for Codex and GitHub code review; Cursor loads both. Gemini defaults to `GEMINI.md`, and Aider requires explicit read configuration. Edit conventions here, never in AGENTS.md.'
        '> **Companion file**: FRAMEWORK-CONTEXT.md. CLAUDE.md wins on any conflict — but flag the contradiction.'
        ''
        '---'
        ''
        '<!-- FRAMEWORK-OWNED: carries Verification Rules, Leanness, SOLID, and Agentic Workflow.'
        '     Deleting this import disables all four rule sets for Claude Code. -->'
        '@.github/instructions/framework-rules.instructions.md'
        ''
    )) -join "`r`n") + "`r`n" + $bodyText
    # The same write brings the header's version and applied in step with this release's stamp (B-573).
    $releaseStamp = Get-Content -Raw -LiteralPath (Join-Path $repoRoot "dist/$dist/.claude/framework-version.json") | ConvertFrom-Json
    $expectedStampAndTitle = @($stampAndTitle | ForEach-Object { $_ -creplace '^  version: .*$', "  version: $($releaseStamp.version)" -creplace '^  applied: .*$', "  applied: $($releaseStamp.applied)" })
    $expectedAgents = ((@($expectedStampAndTitle) + @(
        '> This file is the repo-specific source of truth for AI-assisted development in this repository. Edit it here; Claude Code loads it through `.claude/rules/framework.md`.'
        '> **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.'
        '> **Companion file**: FRAMEWORK-CONTEXT.md. AGENTS.md wins on any conflict — but flag the contradiction.'
        ''
        '---'
    )) -join "`r`n") + "`r`n`r`n" + $bodyText
    [IO.File]::WriteAllText((Join-Path $t 'CLAUDE.md'), $claudeText, $bomUtf8)
    [IO.File]::WriteAllText((Join-Path $t 'AGENTS.md'), "<!-- GENERATED FILE — do not edit by hand. -->`n# Agent Instructions`n`n## Conventions`n`nstale mirror copy`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), "{`"version`": `"0.89.2`"}`n", [Text.UTF8Encoding]::new($false))
    $claudeBefore = [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))
    $agentsBefore = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
    $backupRoot = Join-Path $t '.claude/framework-update-backup/instruction-files'
    $out = Invoke-Installer -Dist $dist -Target $t
    $installExit = $LASTEXITCODE
    $agentsAfter = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
    $claudeAfter = if (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md')) { , [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md')) } else { $null }
    $rerun = Invoke-Installer -Dist $dist -Target $t
    $rerunExit = $LASTEXITCODE

    It "update moves the older instruction layout into AGENTS.md and backs up both originals ($powerShellExtension)" {
        # Consumer body lines, their fenced example and their LF endings pass through unchanged.
        Assert ($installExit -eq 0) "update exited ${installExit}: $out"
        Assert ($out -match '(?m)^PLAN delete CLAUDE\.md\r?$' -and $out -match '(?m)^PLAN replace AGENTS\.md\r?$') "the plan did not disclose the layout move. Output:`n$out"
        Assert-BytesEqual -Expected ([byte[]]($bomUtf8.GetPreamble() + $bomUtf8.GetBytes($expectedAgents))) -Actual $agentsAfter -Message "AGENTS.md is not CLAUDE.md's text with only the layout lines rewritten and the header's version and applied set to this release's (BOM and CRLF kept). Got:`n$([Text.Encoding]::UTF8.GetString($agentsAfter))"
        # From 1.0.0 no CLAUDE.md ships: its text moved into AGENTS.md and the bridge loads it for Claude Code (B-572).
        Assert ($null -eq $claudeAfter) 'CLAUDE.md was not removed after its text moved into AGENTS.md'
        Assert (Test-Path -LiteralPath (Join-Path $t '.claude/rules/framework.md') -PathType Leaf) 'the bridge was not written'
        Assert-BytesEqual -Expected $claudeBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $backupRoot 'CLAUDE.md'))) -Message 'the original CLAUDE.md was not backed up byte-for-byte'
        Assert-BytesEqual -Expected $agentsBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $backupRoot 'AGENTS.md'))) -Message 'the generated AGENTS.md was not backed up byte-for-byte'
    }

    It "a second update leaves the migrated layout and its backups alone ($powerShellExtension)" {
        Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
        Assert-BytesEqual -Expected $agentsAfter -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message 'a second update changed the migrated AGENTS.md'
        Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) 'a second update brought CLAUDE.md back'
        Assert-BytesEqual -Expected $claudeBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $backupRoot 'CLAUDE.md'))) -Message 'a second update overwrote the original CLAUDE.md backup'
        Assert ($rerun -match '(?m)^PLAN preserve AGENTS\.md\r?$') "the migrated AGENTS.md was not preserved on the second update. Output:`n$rerun"
    }

    Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
}

# The move must never fire on a consumer that is already on the new layout, even when it imports
# with `@./AGENTS.md` and its own AGENTS.md mentions "GENERATED FILE" in prose.
$powerShellExtension = 'ps1'
& {
    $dist = 'dotnet'
    $t = Join-Path ([IO.Path]::GetTempPath()) "b272done-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
    [IO.File]::WriteAllText((Join-Path $t 'CLAUDE.md'), "@./AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $t 'AGENTS.md'), "# Acme`n`n## Conventions`n`n- Never edit a file marked // GENERATED FILE - DO NOT EDIT.`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), "{`"version`": `"0.89.2`"}`n", [Text.UTF8Encoding]::new($false))
    $claudeBefore = [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))
    $agentsBefore = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
    $out = Invoke-Installer -Dist $dist -Target $t
    $installExit = $LASTEXITCODE

    It "update leaves an already-migrated layout alone even when AGENTS.md mentions GENERATED FILE ($powerShellExtension)" {
        Assert ($installExit -eq 0) "update exited ${installExit}: $out"
        # Only the framework's own import lines are in it, so it is removed (B-572), with a copy saved: this target is not a Git repository.
        Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) "an import-only CLAUDE.md was kept. Output:`n$out"
        Assert-BytesEqual -Expected $claudeBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/framework-update-backup/instruction-files/CLAUDE.md'))) -Message "the removed CLAUDE.md was not saved byte for byte. Output:`n$out"
        Assert-BytesEqual -Expected $agentsBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "a hand-written AGENTS.md was replaced. Output:`n$out"
        Assert ($out -notmatch 'LAYOUT:') "an already-migrated layout produced a LAYOUT line. Output:`n$out"
    }

    # Claude Code honours an inline import too; a stale banner left at the top of a hand-migrated
    # AGENTS.md must not make the installer replace it.
    Remove-Item -Recurse -Force (Join-Path $t '.claude/framework-update-backup') -ErrorAction SilentlyContinue   # the copy the run above saved holds another CLAUDE.md
    [IO.File]::WriteAllText((Join-Path $t 'CLAUDE.md'), "Project instructions: see @AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $t 'AGENTS.md'), "<!-- GENERATED FILE — do not edit by hand. -->`n# Acme`n`n## Conventions`n`n- Hand-written rules.`n", [Text.UTF8Encoding]::new($false))
    $inlineClaude = [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))
    $inlineAgents = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
    $inlineOut = Invoke-Installer -Dist $dist -Target $t
    $inlineExit = $LASTEXITCODE

    It "update treats an inline @AGENTS.md import as already migrated ($powerShellExtension)" {
        Assert ($inlineExit -eq 0) "update exited ${inlineExit}: $inlineOut"
        # The team's own line stays byte for byte; only the framework's own import line is dropped from it (B-572).
        Assert-BytesEqual -Expected ([Text.UTF8Encoding]::new($false).GetBytes("Project instructions: see @AGENTS.md`n")) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))) -Message "the team's inline-import line was changed, or the import line stayed. Output:`n$inlineOut"
        Assert-BytesEqual -Expected $inlineAgents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md was replaced although CLAUDE.md already imports it. Output:`n$inlineOut"
    }

    Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
}

# B-561: releases through v0.85.0 shipped the framework rules as sections of the team's own instruction file, which no update
# touched, so a team from then reads them beside the rules the framework now ships in its own file. An update removes a
# Verification Rules, Leanness, SOLID or Agentic Workflow section only when its text equals one a release shipped, and
# replaces the old Boy Scout interface item on the same test; every other byte stays. The fixture is the .NET template's
# CLAUDE.md at v0.25.5 (git show 218acac2^:legacy/dotnet/CLAUDE.md), stored as .txt so no agent loads it.
$b561Fixture = [Text.UTF8Encoding]::new($false).GetString([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'fixtures/legacy-dotnet-instructions-v0.25.5.txt')))
$b561Rules = @('Verification Rules', 'Leanness', 'SOLID', 'Agentic Workflow')
# One section as it shipped: its heading line through the line before the next level-2 heading (it ends "---", blank).
function Get-B561Section {
    param([string]$Name)
    $start = $b561Fixture.IndexOf("`n## $Name`n", [StringComparison]::Ordinal) + 1
    $next = $b561Fixture.IndexOf("`n## ", $start, [StringComparison]::Ordinal)
    if ($start -le 0 -or $next -lt 0) { throw "calibration: the fixture has no section $Name" }
    return $b561Fixture.Substring($start, $next + 1 - $start)
}
$b561OldItem = @($b561Fixture.Split([char]10) | Where-Object { $_.StartsWith('10. Inline single-consumer', [StringComparison]::Ordinal) })[0]
$b561OldItemText = $b561OldItem.Substring(4)
$b561NewItemText = @([IO.File]::ReadAllText((Join-Path $repoRoot 'dist/dotnet/AGENTS.md')).Split([char]10) | Where-Object { $_.StartsWith('10. Inline single-consumer', [StringComparison]::Ordinal) })[0].TrimEnd([char]13).Substring(4)
# A team's AGENTS.md with the four old sections among its own; -Replace swaps a section's text ('' drops it).
function New-B561TeamText {
    param([hashtable]$Replace = @{}, [string]$BoyScout = "1. Delete commented-out code.`n")
    $s = @{}
    foreach ($name in $b561Rules) { $s[$name] = if ($Replace.ContainsKey($name)) { $Replace[$name] } else { Get-B561Section $name } }
    return "# Acme Billing`n`n> Team intro B561-SENTINEL-HEAD.`n`n---`n`n" + $s['Verification Rules'] +
        "## Conventions`n`nMoney is decimal(19,4). B561-SENTINEL-CONVENTIONS.`n`n---`n`n" + $s['Leanness'] + $s['SOLID'] +
        "## Boy Scout Rule`n`n$BoyScout`n---`n`n" + $s['Agentic Workflow'] +
        "## What We've Learned`n`n- B561-SENTINEL-LEARNED: the ledger import is slow.`n"
}
$b561None = @{ 'Verification Rules' = ''; 'Leanness' = ''; 'SOLID' = ''; 'Agentic Workflow' = '' }
$b561Utf8 = [Text.UTF8Encoding]::new($false)
# A consumer on the current layout (CLAUDE.md the shipped stub unless given), optionally committed to Git.
function New-B561Consumer {
    param([byte[]]$Agents, [byte[]]$Claude, [switch]$Git)
    $t = Join-Path ([IO.Path]::GetTempPath()) "b561-$(Get-Random)"
    New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
    if ($null -eq $Claude) { $Claude = (Get-ReleasedStubBytes) }
    [IO.File]::WriteAllBytes((Join-Path $t 'CLAUDE.md'), $Claude)
    [IO.File]::WriteAllBytes((Join-Path $t 'AGENTS.md'), $Agents)
    [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), "{`"version`": `"0.89.2`"}`n", $b561Utf8)
    if ($Git) {
        & git -C $t init -q 2>&1 | Out-Null
        & git -C $t config user.email 'fixture@example.test'
        & git -C $t config user.name 'Fixture'
        & git -C $t config core.autocrlf false
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'team instructions' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'calibration: could not commit the B-561 consumer' }
    }
    return $t
}
function Get-B561Lines { param([string]$Output, [string]$Pattern) return , @($Output -split '\r?\n' | Where-Object { $_ -match $Pattern }) }

# An already-migrated consumer: CLAUDE.md is the stub, AGENTS.md holds the four exact old sections among the team's own.
& {
    $agents = $b561Utf8.GetBytes((New-B561TeamText))
    $expected = $b561Utf8.GetBytes((New-B561TeamText -Replace $b561None))
    $t = New-B561Consumer -Agents $agents -Git
    try {
        $head = (& git -C $t rev-parse HEAD).Trim()
        $claudeBefore = [IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'update' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE

        It 'B-561 an update removes the four exact old rule sections from AGENTS.md and keeps every other byte' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $expected -Actual $after -Message "AGENTS.md is not the team's text with exactly the four old sections removed. Got:`n$($b561Utf8.GetString($after))`nOutput:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) "the CLAUDE.md stub was not removed (no release ships one from 1.0.0). Output:`n$out"
            Assert ($out -match '(?m)^PLAN replace AGENTS\.md\r?$') "the plan does not name AGENTS.md as replaced. Output:`n$out"
        }

        It 'B-561 the removal notice names the sections and the commit that holds the original' {
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop'
            Assert ($notice.Count -eq 1) "expected one removal NOTICE for AGENTS.md, got $($notice.Count). Output:`n$out"
            foreach ($name in $b561Rules) { Assert ($notice[0].Contains($name)) "the NOTICE does not name $name. Line: $($notice[0])" }
            Assert ($notice[0].Contains('.github/instructions/framework-rules.instructions.md')) "the NOTICE does not say where the rules now ship. Line: $($notice[0])"
            Assert ($notice[0].Contains($head)) "the NOTICE does not name commit $head, which holds the original. Line: $($notice[0])"
            Assert ((Get-B561Lines $out "recover from Git: [^\r\n]*$head").Count -eq 1) "no recover-from-Git line names commit $head. Output:`n$out"
            Assert ((Get-B561Lines $out '^\s*cleaned: AGENTS\.md').Count -eq 1) "no confirmation line after the write. Output:`n$out"
            Assert ((Get-B561Lines $out 'consumer-owned content files left untouched [^\r\n]*AGENTS\.md').Count -eq 0) "AGENTS.md is still listed as left untouched. Output:`n$out"
        }

        # B-573: the stale-reference scan reads the text the update leaves, so nothing asks about the removed sections.
        It 'B-561 no MIGRATION line asks about /security-review in the sections the update removes, and the removal notice needs no caveat' {
            Assert ($b561Utf8.GetString($agents).Contains('/security-review') -and -not $b561Utf8.GetString($after).Contains('/security-review')) "calibration: /security-review is not only in the removed sections. Output:`n$out"
            Assert ((Get-B561Lines $out "MIGRATION: [^\r\n]*'AGENTS\.md'[^\r\n]*'/security-review'").Count -eq 0) "a MIGRATION line asks about text this update removed. Output:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop'
            Assert ($notice.Count -eq 1 -and -not $notice[0].Contains('may refer to the removed text')) "the removal NOTICE still carries the MIGRATION caveat. Output:`n$out"
        }

        It 'B-561 a second update changes nothing and prints no removal notice' {
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert-BytesEqual -Expected $expected -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "a second update changed AGENTS.md. Output:`n$rerun"
            Assert ((Get-B561Lines $rerun 'exact cop|cleaned:|differs from every').Count -eq 0) "a second update printed a clean-up line. Output:`n$rerun"
            Assert ($rerun -match '(?m)^PLAN preserve AGENTS\.md\r?$') "the second update does not preserve AGENTS.md. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# An old-layout consumer: CLAUDE.md is the v0.25.5 text, AGENTS.md the generated mirror. One update moves and cleans.
& {
    $claude = $b561Utf8.GetBytes($b561Fixture)
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes("<!-- GENERATED FILE - do not edit by hand. -->`n# Agent Instructions`n`n## Conventions`n`nstale mirror copy`n")) -Claude $claude
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $agentsText = $b561Utf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        $expectedBody = $b561Fixture
        foreach ($name in $b561Rules) { $expectedBody = $expectedBody.Replace((Get-B561Section $name), '') }
        $expectedBody = $expectedBody.Replace($b561OldItem, "10. $b561NewItemText")
        # The other old Boy Scout lines, and retired skills' Common Tasks lines, an exact copy of which an update rewrites or drops (UpdateDelivery3).
        foreach ($swap in @(
            @('When touching any file, leave it cleaner than you found it. The rule is symmetric: improvements *add* missing pieces and *remove* dead weight. Deletion is a contribution.', '**Functional-PR scope.** Keep feature, fix, and debt PRs free of unrelated cleanup; see the framework-owned workflow scope.'),
            @('### Always apply (low-effort, low-risk — do these on every touched file):', '### Low-effort candidates (for a stacked cleanup PR or `/refactor` — subject to Functional-PR scope above):'),
            @('1. Missing `CancellationToken` propagation', '1. `CancellationToken` only when outcome/compatibility requires it'),
            @('2. Replace string-interpolated log messages with structured logging', '2. Structured logging only when outcome/verification requires it'),
            @('8. Split fat methods (>30 lines) into focused private methods', '8. Split mixed-responsibility methods; never use a line-count threshold'),
            @('9. Missing unit tests for public methods you''re modifying', '9. Add risk-relevant tests only, and only with a harness'),
            # The Common Tasks lines of three skills 0.92.0 retired, none of which is installed here.
            @("- ``add-endpoint`` — add a new HTTP API endpoint end-to-end (domain → service → DTO → validator → controller → integration test)`n", ''),
            @("- ``add-entity`` — add a new EF Core entity with configuration and migration review`n", ''),
            @("- ``register-service`` — register a new service in DI with the right lifetime`n", ''),
            # The old placeholder and skill lines of the seed, which an update gives this release's wording (B-595).
            @('What this application does, who uses it, key domain concepts, and critical user journeys.', 'What this repository delivers, who uses its outputs, key domain concepts, and critical journeys.'),
            @('Project layout, layering strategy, dependency direction between projects, entry points, and where to put new code.', 'Evidence-backed layout, boundaries, entry points, change locations.'),
            @('Include a text or mermaid diagram showing project dependencies.', 'Evidence-backed dependency/data-flow diagram, when applicable.'),
            @('<!-- Until /bootstrap runs, defer to docs/defaults.md for greenfield .NET conventions. -->', '_Until `/bootstrap`, use applicable `docs/defaults.md` blocks only; the profile proves nothing._'),
            @('<!-- Each convention: the rule, then 1-2 sentence rationale. -->', '<!-- Each convention: one line, the rule and its reason. -->'),
            @('- `add-tests` — add unit/integration tests following project patterns (xUnit + `WebApplicationFactory`)', '- `add-tests` — add unit/integration tests following the repo''s existing test framework, fixtures, and naming'),
            @('- `dependency-audit` — scan for vulnerable/deprecated/outdated NuGet packages and set up automated dependency scanning (Dependabot or Renovate)', '- `dependency-audit` — scan for vulnerable/deprecated/outdated NuGet packages, set up automated scanning, or upgrade .NET to a newer major'),
            # The old seed lines a release from 0.76.0 still shipped there, which an update gives this release's wording (B-573).
            @('     added by the create-adr skill. Rationale: CLAUDE.md loads on nearly every agent turn and', '     added by the create-adr skill. Rationale: AGENTS.md loads on nearly every agent turn and'),
            @('Recipes live as **skills**, auto-discovered by both Claude Code (`.claude/skills/`) and GitHub Copilot (`.github/skills/`) — the model triggers the relevant one when you describe that kind of task. Current skills:', 'Invoke a matching skill below (read-only — no code, doc, or wiki writes until approval per framework rules) only when repository evidence satisfies its gate:'),
            @('`/bootstrap` adds project-specific skills under `.claude/skills/`, grounding instance-shaped recipes in a real repo exemplar. Skills are mirrored to `.github/skills/` by `/generate-copilot` (and `scripts/sync-agent-files`) so Copilot CLI/agent see them too.', 'To retire a `/bootstrap`-generated project skill under `.claude/skills/`, delete its folder and line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`.'),
            @('**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.', '**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt; [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately via `/security-gate` — never merge them.'),
            @("`n`nItems 8–12 can significantly expand or reshape a diff. Only apply them when the file is what the task is specifically about, not when it's incidentally touched. This keeps PRs focused and reviewable.`n", "`n"),
            @("`n`n**When to skip**: hotfixes, time-sensitive production incidents, and proof-of-concept branches. If skipping, add a comment ``// TODO: Boy Scout skipped — [reason]`` so it's picked up on the next pass. Use ``/debt`` to clean up later.`n", "`n"))) {
            if (-not $expectedBody.Contains($swap[0])) { throw "calibration: the fixture has no line '$($swap[0])'" }
            $expectedBody = $expectedBody.Replace($swap[0], $swap[1])
        }
        $expectedBody = $expectedBody.Substring($expectedBody.IndexOf("`n## ", [StringComparison]::Ordinal))

        It 'B-561 an old-layout consumer is moved and cleaned in one update and its original stays recoverable' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($agentsText -cnotmatch '(?m)^## (Verification Rules|Leanness|SOLID|Agentic Workflow)\s*$') "AGENTS.md still holds an old rule section. Got:`n$agentsText"
            Assert ($agentsText.EndsWith($expectedBody, [StringComparison]::Ordinal)) "below its header, AGENTS.md is not the old text without the four sections and with the current Boy Scout item. Got:`n$agentsText"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) 'CLAUDE.md was not removed after its text moved into AGENTS.md'
            Assert-BytesEqual -Expected $claude -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/framework-update-backup/instruction-files/CLAUDE.md'))) -Message "the original CLAUDE.md was not saved byte for byte. Output:`n$out"
            Assert ((Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop[^\r\n]*CLAUDE\.md').Count -eq 1) "the removal NOTICE does not point at the original CLAUDE.md. Output:`n$out"
        }

        # B-573: the scan reads the moved, cleaned AGENTS.md, so nothing asks about the text the update removed from it.
        It 'B-561 an old-layout update prints no MIGRATION line about /security-review in the moved text it removes' {
            Assert ($b561Fixture.Contains('/security-review') -and -not $agentsText.Contains('/security-review')) "calibration: the moved AGENTS.md text still names /security-review, or the old CLAUDE.md never did. Got:`n$agentsText"
            Assert ((Get-B561Lines $out "MIGRATION: [^\r\n]*'(CLAUDE|AGENTS)\.md'[^\r\n]*'/security-review'").Count -eq 0) "a MIGRATION line asks about text this update removed. Output:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop'
            Assert ($notice.Count -eq 1 -and -not $notice[0].Contains('may refer to the removed text')) "the removal NOTICE still carries the MIGRATION caveat. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# One edited old section stays and is named; the three exact ones go. The Boy Scout section's old interface item is replaced
# after its own number, renumbered too; an edited item, and the same item outside the Boy Scout section, stay.
& {
    $solid = Get-B561Section 'SOLID'
    $edited = $solid.Replace('SOLID is **mandatory**', 'SOLID is **preferred**')
    if ($edited -ceq $solid) { throw 'calibration: the SOLID edit did not apply' }
    $boyScout = "1. Delete commented-out code.`n$b561OldItem`n12. $b561OldItemText`n13. $b561OldItemText Team note.`n"
    $team = New-B561TeamText -Replace @{ 'SOLID' = $edited } -BoyScout $boyScout
    $team = $team.Replace('B561-SENTINEL-CONVENTIONS.', "B561-SENTINEL-CONVENTIONS.`n$b561OldItem")
    $expected = New-B561TeamText -Replace @{ 'Verification Rules' = ''; 'Leanness' = ''; 'SOLID' = $edited; 'Agentic Workflow' = '' } -BoyScout "1. Delete commented-out code.`n10. $b561NewItemText`n12. $b561NewItemText`n13. $b561OldItemText Team note.`n"
    $expected = $expected.Replace('B561-SENTINEL-CONVENTIONS.', "B561-SENTINEL-CONVENTIONS.`n$b561OldItem")
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes($team))
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))

        It 'B-561 an edited old section stays and is named while the exact ones are removed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($expected)) -Actual $after -Message "AGENTS.md is not the expected text. Got:`n$($b561Utf8.GetString($after))`nOutput:`n$out"
            $named = Get-B561Lines $out 'CANT-VERIFY: [^\r\n]*AGENTS\.md[^\r\n]*SOLID[^\r\n]*differs from every'
            Assert ($named.Count -eq 1) "the edited SOLID section is not named in one CANT-VERIFY line. Output:`n$out"
            Assert ($named[0].Contains('docs/upgrade-checklist.md')) "the CANT-VERIFY line does not point at the hand step. Line: $($named[0])"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop'
            Assert ($notice.Count -eq 1 -and -not $notice[0].Contains('SOLID')) "the removal NOTICE names SOLID or is missing. Output:`n$out"
        }

        It 'B-561 the old Boy Scout interface item is replaced after its own number, also when renumbered, and an edited one stays' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($expected)) -Actual $after -Message "the Boy Scout items are not as expected. Got:`n$($b561Utf8.GetString($after))"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*Boy Scout Rule item'
            Assert ($notice.Count -eq 1) "expected one NOTICE for the replaced Boy Scout items. Output:`n$out"
            Assert ($notice[0] -match '\b10\b' -and $notice[0] -match '\b12\b' -and $notice[0] -notmatch '\b13\b') "the NOTICE does not name items 10 and 12 only. Line: $($notice[0])"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# The old interface item with a team sub-bullet right under it stays and is named, as an old Boy Scout line does; the NOTICE for
# one replaced says how to keep it (an exact copy put back is replaced again), and a copy put back reworded stays.
& {
    $boyScout = "$b561OldItem`n   - Acme: our payment gateways keep their interfaces.`n12. $b561OldItemText`n"
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes((New-B561TeamText -Replace $b561None -BoyScout $boyScout))) -Git
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = $b561Utf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))
        # Put item 12 back with one word changed, commit, update again.
        $reworded = "12. $($b561OldItemText.Replace('Inline', 'Merge'))"
        [IO.File]::WriteAllText((Join-Path $t 'AGENTS.md'), $after.Replace("12. $b561NewItemText`n", "$reworded`n"), $b561Utf8)
        & git -C $t add -A 2>&1 | Out-Null
        & git -C $t commit -qm 'keep our item 12' 2>&1 | Out-Null
        $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
        $rerunExit = $LASTEXITCODE
        $final = $b561Utf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md')))

        It 'B-561 an old interface item a team line hangs on stays and is named, and the replaced one says how to keep it' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ($after.Contains("$b561OldItem`n   - Acme: our payment gateways keep their interfaces.`n12. $b561NewItemText`n")) "item 10 with the team line under it changed, or item 12 was not replaced. Got:`n$after`nOutput:`n$out"
            $kept = Get-B561Lines $out 'NOTICE: kept old Boy Scout Rule text in AGENTS\.md as it is: item 10 \(under it'
            Assert ($kept.Count -eq 1) "item 10 is not named as kept. Output:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: replacing Boy Scout Rule item 12 in AGENTS\.md'
            Assert ($notice.Count -eq 1 -and $notice[0].Contains('put the old line back with any change of wording') -and $notice[0].Contains('a line put back word for word is rewritten again by the next update')) "the replacement NOTICE still says to put the exact line back. Output:`n$out"
        }

        It 'B-561 an old interface item put back with one word changed survives the next update' {
            Assert ($rerunExit -eq 0) "second update exited ${rerunExit}: $rerun"
            Assert ($final.Contains("$reworded`n")) "the reworded item was changed. Got:`n$final`nOutput:`n$rerun"
            Assert ((Get-B561Lines $rerun 'replacing Boy Scout Rule').Count -eq 0) "the second update announced a Boy Scout replacement. Output:`n$rerun"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A team section that only shares a heading name stays and is named; an old section inside a code fence is not a section.
& {
    $team = "# Acme`n`n## Conventions`n`nTeam text.`n`n``````md`n" + (Get-B561Section 'Leanness') + "```````n`n---`n`n## SOLID`n`nOur own SOLID notes: keep services small.`n`n---`n`n## What We've Learned`n`n- x`n"
    $agents = $b561Utf8.GetBytes($team)
    $t = New-B561Consumer -Agents $agents
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))

        It 'B-561 a team section that only shares a heading name stays and is named' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual $after -Message "AGENTS.md changed. Output:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: [^\r\n]*AGENTS\.md[^\r\n]*SOLID[^\r\n]*differs from every').Count -eq 1) "the team's SOLID section is not named. Output:`n$out"
        }

        It 'B-561 an old section heading inside a code fence is neither removed nor named' {
            Assert-BytesEqual -Expected $agents -Actual $after -Message "AGENTS.md changed. Output:`n$out"
            Assert ((Get-B561Lines $out 'Leanness').Count -eq 0) "a fenced Leanness heading was named. Output:`n$out"
            Assert ((Get-B561Lines $out 'NOTICE: [^\r\n]*exact cop').Count -eq 0) "a removal NOTICE was printed. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A code fence that never closes: no section boundary can be trusted, so nothing is removed and the file is named once.
& {
    $agents = $b561Utf8.GetBytes("# Acme`n`n" + (Get-B561Section 'Verification Rules') + "## Conventions`n`n``````md`nunclosed example`n")
    $t = New-B561Consumer -Agents $agents
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 a file whose code fence never closes is left as it is with one CANT-VERIFY line' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md changed. Output:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: [^\r\n]*AGENTS\.md').Count -eq 1) "expected exactly one CANT-VERIFY line for AGENTS.md. Output:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: AGENTS\.md has a Verification Rules heading[^\r\n]*code block').Count -eq 1) "the CANT-VERIFY line does not name the old heading it could not place. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A file with a BOM and CRLF endings: the remaining bytes, BOM and every CR included, are the team's.
& {
    $crlf = { param([string]$Text) $Text.Replace("`n", "`r`n") }
    $bom = [byte[]](0xEF, 0xBB, 0xBF)
    $agents = [byte[]]($bom + $b561Utf8.GetBytes((& $crlf (New-B561TeamText))))
    $expected = [byte[]]($bom + $b561Utf8.GetBytes((& $crlf (New-B561TeamText -Replace $b561None))))
    $t = New-B561Consumer -Agents $agents
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 BOM and CRLF line endings survive the removal byte for byte' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $expected -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md lost its BOM, a CR or a team byte. Output:`n$out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/framework-update-backup/instruction-files/AGENTS.md'))) -Message "without Git, the original AGENTS.md was not saved byte for byte. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -WhatIf shows the same decision and writes nothing.
& {
    $agents = $b561Utf8.GetBytes((New-B561TeamText))
    $t = New-B561Consumer -Agents $agents
    try {
        $out = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        $exit = $LASTEXITCODE

        It 'B-561 -WhatIf shows the plan and the notice and changes nothing' {
            Assert ($exit -eq 0) "-WhatIf exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "-WhatIf changed AGENTS.md. Output:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t '.claude/framework-update-backup'))) "-WhatIf wrote a backup. Output:`n$out"
            Assert ($out -match '(?m)^PLAN replace AGENTS\.md\r?$') "-WhatIf does not plan AGENTS.md as replaced. Output:`n$out"
            Assert ((Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop').Count -eq 1) "-WhatIf does not show the removal NOTICE. Output:`n$out"
            Assert ((Get-B561Lines $out '^\s*cleaned:').Count -eq 0) "-WhatIf printed a confirmation line. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# -Reinstall decides the instruction files itself (it moves AGENTS.md to docs/pre-adoption/ for /adopt): no clean-up runs.
& {
    $agents = $b561Utf8.GetBytes((New-B561TeamText))
    $t = New-B561Consumer -Agents $agents -Git
    try {
        $out = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -Reinstall 2>&1 | Out-String
        $exit = $LASTEXITCODE

        It 'B-561 -Reinstall does not run the clean-up' {
            Assert ($exit -eq 0) "-Reinstall exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'docs/pre-adoption/AGENTS.md'))) -Message "-Reinstall did not move AGENTS.md aside unchanged. Output:`n$out"
            Assert ((Get-B561Lines $out 'exact cop|cleaned:|differs from every').Count -eq 0) "-Reinstall printed a clean-up line. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A removed section that is last leaves no dangling separator, and the file keeps its ending: AGENTS.md with a final line
# break, a CLAUDE.md that imports the rules without one. Without Git, both originals are saved below the backup folder.
& {
    $aw = Get-B561Section 'Agentic Workflow'
    $agents = $b561Utf8.GetBytes("# Team`n`n## Conventions`n`nTeam text.`n`n---`n`n" + $aw)
    $claudeHead = "@AGENTS.md`n@.github/instructions/framework-rules.instructions.md"
    $claude = $b561Utf8.GetBytes($claudeHead + "`n`n---`n`n" + $aw.TrimEnd([char]10))
    $t = New-B561Consumer -Agents $agents -Claude $claude
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 a removed last section leaves no dangling separator and keeps the file ending' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes("# Team`n`n## Conventions`n`nTeam text.`n")) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md does not end with the team's last line and one line break. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'AGENTS.md')))"
            # The framework's import lines are dropped from the kept file (B-572); the removed last section takes no separator the team's own lines still need.
            Assert (([IO.File]::ReadAllText((Join-Path $t 'CLAUDE.md'))).TrimEnd() -ceq '---') "CLAUDE.md is not what is left once the import lines and the old section are gone. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'CLAUDE.md')))"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/framework-update-backup/instruction-files/AGENTS.md'))) -Message "the original AGENTS.md was not saved. Output:`n$out"
            Assert-BytesEqual -Expected $claude -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/framework-update-backup/instruction-files/CLAUDE.md'))) -Message "the original CLAUDE.md was not saved. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# While Claude Code has no route to the framework rules (the bridge cannot be written and CLAUDE.md does not import them), the old sections are the only rules it reads: they stay.
& {
    $agents = $b561Utf8.GetBytes((New-B561TeamText))
    $t = New-B561Consumer -Agents $agents -Claude ($b561Utf8.GetBytes("@AGENTS.md`n"))
    # The bridge cannot be written here (a team file holds its path), so CLAUDE.md stays Claude Code's only route to the rules.
    [void][IO.Directory]::CreateDirectory((Join-Path $t '.claude/rules'))
    [IO.File]::WriteAllText((Join-Path $t '.claude/rules/framework.md'), "# The team's own rule file`n", $b561Utf8)
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 old sections stay while CLAUDE.md does not import the framework rules' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md changed although CLAUDE.md does not import the rules. Output:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: [^\r\n]*AGENTS\.md[^\r\n]*does not import').Count -eq 1) "no CANT-VERIFY line says why the old sections stayed. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A removed last section takes only its own lines and the one separator a blank line sets apart above it: the team's front
# matter keeps its closing '---', and a heading underlined with '---' keeps its underline.
& {
    $agentsKept = "---`ntitle: Acme agents`n---`n"
    $claudeKept = "@AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n`n# Acme`n`nintro`n`nOur Team Rules`n---`n"
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes($agentsKept + "`n" + (Get-B561Section 'SOLID'))) -Claude ($b561Utf8.GetBytes($claudeKept + "`n" + (Get-B561Section 'Leanness')))
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It "B-561 a removed last section keeps the team's front matter and heading underline above it" {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($agentsKept)) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md lost its front matter's closing line. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'AGENTS.md')))`nOutput:`n$out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($claudeKept.Substring($claudeKept.IndexOf('# Acme')))) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))) -Message "CLAUDE.md lost its heading underline, or kept an import line. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'CLAUDE.md')))`nOutput:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A fence closes only on a line of its own character, at least as long, with nothing after it; a backtick line that holds
# more backticks opens none. So valid Markdown in AGENTS.md is never taken for a fence that never closes and its exact old
# section outside any fence is removed; an exact old copy shown inside a four-backtick example in CLAUDE.md stays inside it.
& {
    $tricky = "## How to write docs`n`n````````markdown`nOpen a block with:`n``````csharp`n`````````n`nUse tildes too:`n`n``````text`n~~~`n```````n`n``````dotnet test`````` is how we run tests.`n`n"
    $agentsKept = "# Acme`n`n" + $tricky
    $agentsTail = "## Conventions`n`ntext`n"
    $example = "## History`n`n````````markdown`n```````n" + (Get-B561Section 'SOLID') + "## Example heading`n```````n`````````n`n"
    $claude = $b561Utf8.GetBytes([Text.UTF8Encoding]::new($false).GetString((Get-ReleasedStubBytes)) + "`n" + $example + $agentsTail)
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes($agentsKept + (Get-B561Section 'Leanness') + $agentsTail)) -Claude $claude
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $after = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))

        It 'B-561 a closed fence that holds another fence marker, and an inline code span, are not taken for a fence that never closes' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert ((Get-B561Lines $out 'never closes').Count -eq 0) "a closed fence was reported as never closing. Output:`n$out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($agentsKept + $agentsTail)) -Actual $after -Message "AGENTS.md is not the team's text without the old Leanness section. Got:`n$($b561Utf8.GetString($after))`nOutput:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*AGENTS\.md[^\r\n]*exact cop'
            Assert ($notice.Count -eq 1 -and $notice[0].Contains('Leanness')) "the removal NOTICE does not name Leanness. Output:`n$out"
        }

        It "B-561 an exact old copy inside a team's four-backtick code example stays inside it" {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            # Only the stub's own lines (its imports and comment) are dropped; the example, with the old SOLID text inside it, is byte for byte (B-572).
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($example + $agentsTail)) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))) -Message "CLAUDE.md, whose old SOLID text lies inside a code example, changed beyond the stub's lines. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'CLAUDE.md')))`nOutput:`n$out"
            Assert ((Get-B561Lines $out 'NOTICE: [^\r\n]*exact cop[^\r\n]*(from|in) CLAUDE\.md|CANT-VERIFY: CLAUDE\.md').Count -eq 0) "a clean-up line names CLAUDE.md. Output:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: [^\r\n]*exact cop'
            Assert ($notice.Count -eq 1 -and $notice[0].Contains('from AGENTS.md') -and -not $notice[0].Contains('SOLID')) "the clean-up did not run on AGENTS.md alone, or named the SOLID example. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# The messages read as a team would want them: two copies of one old section named once, team sections under two old names
# listed with single spaces, and no step asked of the team that this run takes itself (it creates CLAUDE.md with the import).
& {
    $team = "# Acme`n`nintro`n`n---`n`n"
    $own = "## Verification Rules`n`nOur own checks.`n`n---`n`n## Leanness`n`nOur own leanness notes.`n"
    $solid = Get-B561Section 'SOLID'
    $t = New-B561Consumer -Agents ($b561Utf8.GetBytes($team + $solid + $solid + $own))
    try {
        Remove-Item -Force -LiteralPath (Join-Path $t 'CLAUDE.md')
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 the clean-up messages name a repeated section once, read with single spaces and ask no step the run takes' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($team + $own)) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md is not the team's text without the two old SOLID copies. Got:`n$([IO.File]::ReadAllText((Join-Path $t 'AGENTS.md')))`nOutput:`n$out"
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'CLAUDE.md'))) 'a CLAUDE.md was created (no release ships one from 1.0.0)'
            Assert (Test-Path -LiteralPath (Join-Path $t '.claude/rules/framework.md')) 'the bridge was not written'
            $lines = Get-B561Lines $out '(NOTICE|CANT-VERIFY): [^\r\n]*(AGENTS|CLAUDE)\.md'
            Assert ((@($lines | Where-Object { $_ -match 'SOLID and SOLID|\S  +\S|does not import' })).Count -eq 0) "a message repeats a name, holds a double space or asks for the import this run writes. Output:`n$out"
            Assert ((Get-B561Lines $out 'NOTICE: removing the old SOLID sections from AGENTS\.md').Count -eq 1) "the NOTICE does not name the SOLID sections once. Output:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: AGENTS\.md has Verification Rules and Leanness sections that differ').Count -eq 1) "the team's two sections are not named in one line. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

# A file the update may not write is named with a plain reason, not the .NET exception text, and left as it is.
& {
    $agents = $b561Utf8.GetBytes((New-B561TeamText))
    $t = New-B561Consumer -Agents $agents
    $agentsPath = Join-Path $t 'AGENTS.md'
    try {
        (Get-Item -LiteralPath $agentsPath).IsReadOnly = $true
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 a read-only instruction file is named with a plain reason and left as it is' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes($agentsPath)) -Message "a read-only AGENTS.md changed. Output:`n$out"
            $named = Get-B561Lines $out 'CANT-VERIFY: AGENTS\.md could not be opened for writing'
            Assert ($named.Count -eq 1) "the read-only AGENTS.md is not named in one CANT-VERIFY line. Output:`n$out"
            Assert ($named[0] -cnotmatch 'Exception|argument\(s\)|"Open"') "the CANT-VERIFY line carries the raw exception text. Line: $($named[0])"
            Assert ($named[0].Contains('read-only')) "the CANT-VERIFY line does not give the reason. Line: $($named[0])"
        }
    } finally {
        if (Test-Path -LiteralPath $agentsPath) { (Get-Item -LiteralPath $agentsPath).IsReadOnly = $false }
        Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
    }
}

# A fence opens only on a line indented by at most three spaces and no tab, so a marker in an indented code block opens
# none and the exact old sections beside it go. A marker in an HTML comment still reads as a fence that never closes; in a
# CLAUDE.md with no old heading it gets no line, and the file's lines are those of one without the marker (a control run).
& {
    $agentsKept = "# Acme`n`n## Conventions`n`nRun the tests:`n`n    ``````bash`n    dotnet test`n`nOr:`n`n`t~~~`n`tdotnet build`n`n"
    $agentsTail = "## Tail`n`ntext`n"
    $agents = $b561Utf8.GetBytes($agentsKept + (Get-B561Section 'Leanness') + (Get-B561Section 'SOLID') + $agentsTail)
    $stub = [Text.UTF8Encoding]::new($false).GetString((Get-ReleasedStubBytes))
    $claude = $b561Utf8.GetBytes($stub + "`n<!-- To show code, open a block with:`n```````n-->`n")
    $t = New-B561Consumer -Agents $agents -Claude $claude
    $c = New-B561Consumer -Agents $agents -Claude ($b561Utf8.GetBytes($stub + "`n<!-- To show code, open a block. -->`n"))
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $control = Invoke-Installer -Dist 'dotnet' -Target $c
        $after = [IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))
        $claudeLines = { param([string]$Output, [string]$Target) , @(Get-B561Lines $Output 'CLAUDE\.md' | ForEach-Object { $_.Replace($Target, '<t>').Replace($Target.Replace('\', '/'), '<t>') }) }

        It 'B-561 a fence marker in a code block indented by four spaces or a tab is no fence, so the exact old sections beside it go' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes($agentsKept + $agentsTail)) -Actual $after -Message "AGENTS.md is not the team's text without the old Leanness and SOLID sections. Got:`n$($b561Utf8.GetString($after))`nOutput:`n$out"
            Assert ((Get-B561Lines $out 'CANT-VERIFY: AGENTS\.md').Count -eq 0) "AGENTS.md was named in a CANT-VERIFY line. Output:`n$out"
            $notice = Get-B561Lines $out 'NOTICE: removing the old Leanness and SOLID sections from AGENTS\.md'
            Assert ($notice.Count -eq 1 -and -not $notice[0].Contains('MIGRATION')) "the removal NOTICE is missing, or speaks of a MIGRATION line no line printed. Output:`n$out"
        }

        It 'B-561 a fence marker in an HTML comment, in a file with no old heading, gets no line and no change while the clean-up runs beside it' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            # The stub's own lines are dropped; the team's comment with the fence marker in it is byte for byte (B-572).
            Assert-BytesEqual -Expected ($b561Utf8.GetBytes("<!-- To show code, open a block with:`n```````n-->`n")) -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'CLAUDE.md'))) -Message "CLAUDE.md changed beyond the stub's lines. Output:`n$out"
            $got = (& $claudeLines $out $t) -join "`n"
            $want = (& $claudeLines $control $c) -join "`n"
            Assert ($got -ceq $want) "the lines naming CLAUDE.md differ from those for one without the fence marker.`nGot:`n$got`nControl:`n$want"
            Assert ((Get-B561Lines $out 'NOTICE: removing the old [^\r\n]*AGENTS\.md').Count -eq 1) "the clean-up did not run on AGENTS.md. Output:`n$out"
        }
    } finally {
        Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
        Remove-Item -Recurse -Force $c -ErrorAction SilentlyContinue
    }
}

# A fence marker in an HTML comment above an exact old section: the update cannot tell whether the section sits in a code
# block, so it leaves the file and says so once, without asking the team to close a fence that is not there.
& {
    $agents = $b561Utf8.GetBytes("# Acme`n`n<!-- Open a code block with:`n```````n-->`n`n" + (Get-B561Section 'SOLID') + "## Tail`n`ntext`n")
    $t = New-B561Consumer -Agents $agents
    try {
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE

        It 'B-561 a fence marker in an HTML comment beside an exact old section leaves the file with one CANT-VERIFY line that asks no fence closed' {
            Assert ($exit -eq 0) "update exited ${exit}: $out"
            Assert-BytesEqual -Expected $agents -Actual ([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) -Message "AGENTS.md changed. Output:`n$out"
            $named = Get-B561Lines $out 'CANT-VERIFY: [^\r\n]*AGENTS\.md'
            Assert ($named.Count -eq 1) "expected exactly one CANT-VERIFY line for AGENTS.md. Output:`n$out"
            Assert ($named[0].Contains("AGENTS.md has a SOLID heading, but this update could not tell whether the old framework section under it sits inside a code block, so it left the file as it is. You can remove the framework's old sections by hand (docs/upgrade-checklist.md).")) "the CANT-VERIFY line is not the expected wording. Line: $($named[0])"
            Assert ($named[0] -notmatch '(?i)close the fence|never closes') "the CANT-VERIFY line asks the team to close a fence. Line: $($named[0])"
            Assert ((Get-B561Lines $out 'NOTICE: removing the old').Count -eq 0) "a removal NOTICE was printed. Output:`n$out"
        }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}

$powerShellExtension = 'ps1'
& {
    It "brownfield leaves the copy-if-absent wiki index active and unarchived ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-wiki-' + [guid]::NewGuid())
        New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs/wiki') | Out-Null
        Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
        Set-Content -LiteralPath (Join-Path $t 'docs/wiki/INDEX.md') -Value 'CONSUMER WIKI INDEX SENTINEL' -Encoding utf8
        try {
            Invoke-Installer -Dist 'dotnet' -Target $t | Out-Null
            $wiki = Join-Path $t 'docs/wiki/INDEX.md'
            $archiveRel = 'docs/pre-adoption/docs/wiki/INDEX.md'
            Assert ([IO.File]::ReadAllText($wiki).Contains('CONSUMER WIKI INDEX SENTINEL')) 'brownfield replaced a copy-if-absent wiki index'
            Assert (-not (Test-Path -LiteralPath (Join-Path $t $archiveRel))) 'brownfield unnecessarily archived a copy-if-absent wiki index'
            $marker = Get-Content -LiteralPath (Join-Path $t '.claude/adoption-pending.json') -Raw | ConvertFrom-Json
            Assert (-not ($marker.archivedOriginals -contains $archiveRel)) 'adoption marker listed a copy-if-absent wiki index as archived'
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}

$powerShellExtension = 'ps1'
& {
    It "install creates the team's guard allowlist once and an update keeps the team's edit ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('guard-allowlist-' + [guid]::NewGuid())
        [void][IO.Directory]::CreateDirectory($t)
        $list = Join-Path $t '.claude/guard-allowlist.txt'
        try {
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $code = $LASTEXITCODE
            Assert ($code -eq 0) "greenfield install exited ${code}: $out"
            Assert (Test-Path -LiteralPath $list -PathType Leaf) "greenfield install did not create .claude/guard-allowlist.txt. Output:`n$out"
            Assert-BytesEqual -Expected ([IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/.claude/guard-allowlist.txt'))) -Actual ([IO.File]::ReadAllBytes($list)) -Message 'the created allowlist is not the shipped template'
            $entries = @([IO.File]::ReadAllLines($list) | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') })
            Assert ($entries.Count -eq 0) "the shipped template lists a path: $($entries -join ', ')"
            $manifest = Get-Content -LiteralPath (Join-Path $t 'framework-ownership.json') -Raw | ConvertFrom-Json
            $entry = @($manifest.paths | Where-Object { $_.path -ceq '.claude/guard-allowlist.txt' })
            Assert ($entry.Count -eq 1 -and $entry[0].ownership -ceq 'consumer-owned/protected') "the ownership manifest does not mark the allowlist consumer-owned: $($entry | ConvertTo-Json -Compress)"

            $edited = [Text.UTF8Encoding]::new($false).GetBytes("# reviewed in PR 42`r`nsrc/assets/i18n/*.json`r`n")
            [IO.File]::WriteAllBytes($list, $edited)
            $updateOut = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
            $updateCode = $LASTEXITCODE
            Assert ($updateCode -eq 0) "update exited ${updateCode}: $updateOut"
            Assert-BytesEqual -Expected $edited -Actual ([IO.File]::ReadAllBytes($list)) -Message "an update replaced the team's edited allowlist. Output:`n$updateOut"
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}

$powerShellExtension = 'ps1'
& {
    It "brownfield leaves mature architecture and ADRs active and unarchived for in-place screening ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-architecture-' + [guid]::NewGuid())
        New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs') | Out-Null
        Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
        $documents = @(
            @{ Relative = 'docs/ARCHITECTURE.md'; Text = "# Consumer architecture`n`n[ADR](./adr/0001.md)`n" },
            @{ Relative = 'docs/architecture-decisions.md'; Text = "# Architecture Decisions`n`n## ADR-042: Consumer sentinel`n- **Decision**: preserve these bytes.`n" }
        )
        $before = @{}
        foreach ($document in $documents) {
            $path = Join-Path $t $document.Relative
            [IO.File]::WriteAllText($path, $document.Text, [Text.UTF8Encoding]::new($false))
            $before[$document.Relative] = [IO.File]::ReadAllBytes($path)
        }
        try {
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $marker = Get-Content -LiteralPath (Join-Path $t '.claude/adoption-pending.json') -Raw | ConvertFrom-Json
            foreach ($document in $documents) {
                $path = Join-Path $t $document.Relative
                $archiveRel = "docs/pre-adoption/$($document.Relative)"
                Assert-BytesEqual -Expected $before[$document.Relative] -Actual ([IO.File]::ReadAllBytes($path)) -Message "brownfield replaced $($document.Relative) before adoption could screen it in place"
                Assert (-not (Test-Path -LiteralPath (Join-Path $t $archiveRel))) "brownfield archived $($document.Relative) instead of preserving its project-owned path"
                Assert (-not ($marker.archivedOriginals -contains $archiveRel)) "adoption marker listed screen-in-place document as archived: $($document.Relative)"
                Assert ($out -match "(?m)^PLAN preserve $([regex]::Escape($document.Relative))\r?$") "brownfield operation plan did not classify $($document.Relative) as preserved. Output:`n$out"
            }
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}

# Recovery increment 1: these fixtures are deliberately run against the composed, unfixed dist
# first. Each sentinel is a consumer byte that v0.72.0 loses: settings/hooks/commands on
# brownfield, audit state on both modes, and GitHub-only skills on update. B-217 extends the same
# fixture across unknown, byte-identical historical-path, and conflicting historical-path inputs.
function New-NoLossBrownfieldConsumer {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-brown-' + [guid]::NewGuid())
    foreach ($rel in @('.claude/commands', '.claude/skills/add-warehouse-load/references', '.github/hooks', '.github/skills/local-only', '.github/skills/perf', '.github/skills/add-tests')) {
        New-Item -ItemType Directory -Force -Path (Join-Path $t $rel) | Out-Null
    }
    Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
    Set-Content -LiteralPath (Join-Path $t '.claude/settings.json') -Value 'SETTINGS SENTINEL' -Encoding utf8
    Set-Content -LiteralPath (Join-Path $t '.github/hooks/hooks.json') -Value 'HOOKS SENTINEL' -Encoding utf8
    Set-Content -LiteralPath (Join-Path $t '.claude/commands/feature.md') -Value 'COMMAND SENTINEL' -Encoding utf8
    [IO.File]::WriteAllText((Join-Path $t '.claude/skills/add-warehouse-load/SKILL.md'), 'BROWNFIELD FRAMEWORK SKILL COLLISION', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllBytes((Join-Path $t '.claude/skills/add-warehouse-load/references/project-pattern.md'), [Text.UTF8Encoding]::new($false).GetBytes("# Brownfield project pattern`r`ncomposition-root: Angular`r`nlifetime: singleton`r`n"))
    Set-Content -LiteralPath (Join-Path $t '.github/skills/local-only/SKILL.md') -Value 'GITHUB-ONLY SKILL SENTINEL' -Encoding utf8
    Set-Content -LiteralPath (Join-Path $t '.github/skills/local-only/reference.md') -Value 'GITHUB-ONLY RESOURCE SENTINEL' -Encoding utf8
    [IO.File]::WriteAllBytes((Join-Path $t '.github/skills/perf/SKILL.md'), [IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/.claude/skills/perf/SKILL.md')))
    Set-Content -LiteralPath (Join-Path $t '.github/skills/add-tests/SKILL.md') -Value 'CONFLICTING GITHUB SKILL SENTINEL' -Encoding utf8
    [IO.File]::WriteAllBytes((Join-Path $t '.claude/ai-audit.log'), [byte[]](0, 1, 2, 255, 10, 13, 0))
    return $t
}

function New-ArchiveEscapeLink {
    param([Parameter(Mandatory)][string]$Link, [Parameter(Mandatory)][string]$Target)
    New-Item -ItemType Directory -Force -Path $Target | Out-Null
    New-Item -ItemType Junction -Path $Link -Target $Target | Out-Null
}

# Both directions matter. A destination link leaks archived originals outside the repository;
# a source-side link lets the installer mutate a collision that was never inside it. These run
# against the composed dotnet installer because path semantics are runtime behavior, not prose.
$powerShellExtension = 'ps1'
& {
    It "brownfield refuses a reparse/symlink archive destination before moving originals ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-dest-link-' + [guid]::NewGuid())
        $outside = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-outside-' + [guid]::NewGuid())
        $collision = '.github/instructions/framework-rules.instructions.md'
        try {
            New-Item -ItemType Directory -Force -Path (Join-Path $t 'docs') | Out-Null
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $t $collision)) | Out-Null
            New-ArchiveEscapeLink -Link (Join-Path $t 'docs/pre-adoption') -Target $outside
            Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
            Set-Content -LiteralPath (Join-Path $t $collision) -Value 'DESTINATION ESCAPE SENTINEL' -Encoding utf8
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -ne 0) "archive destination reparse/symlink did not refuse. Output:`n$out"
            Assert ($out -match 'reparse/symlink') "archive destination refusal did not identify the reparse/symlink. Output:`n$out"
            Assert ([IO.File]::ReadAllText((Join-Path $t $collision)).Contains('DESTINATION ESCAPE SENTINEL')) 'archive destination preflight moved the original before refusing'
            Assert (@(Get-ChildItem -LiteralPath $outside -Recurse -Force -ErrorAction SilentlyContinue).Count -eq 0) 'archive destination escape wrote outside the target'
        } finally { Remove-Item -Recurse -Force $t,$outside -ErrorAction SilentlyContinue }
    }

    It "brownfield refuses a reparse/symlink collision source before moving originals ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-source-link-' + [guid]::NewGuid())
        $outside = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-source-outside-' + [guid]::NewGuid())
        $collision = '.github/instructions/framework-rules.instructions.md'
        try {
            New-Item -ItemType Directory -Force -Path $t | Out-Null
            New-ArchiveEscapeLink -Link (Join-Path $t '.github') -Target $outside
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $t $collision)) | Out-Null
            Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
            Set-Content -LiteralPath (Join-Path $t $collision) -Value 'SOURCE ESCAPE SENTINEL' -Encoding utf8
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -ne 0) "collision source reparse/symlink did not refuse. Output:`n$out"
            Assert ($out -match 'reparse/symlink') "collision source refusal did not identify the reparse/symlink. Output:`n$out"
            Assert ([IO.File]::ReadAllText((Join-Path $t $collision)).Contains('SOURCE ESCAPE SENTINEL')) 'source reparse/symlink preflight moved the outside original'
            Assert (-not (Test-Path -LiteralPath (Join-Path $t 'docs/pre-adoption'))) 'source reparse/symlink preflight mutated the target before refusing'
        } finally { Remove-Item -Recurse -Force $t,$outside -ErrorAction SilentlyContinue }
    }
}

$powerShellExtension = 'ps1'
& {
    It "brownfield archives every incoming collision and preserves audit state ($powerShellExtension)" {
        $t = New-NoLossBrownfieldConsumer
        $auditBefore = [IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log'))
        $patternPath = Join-Path $t '.claude/skills/add-warehouse-load/references/project-pattern.md'
        $patternBefore = [IO.File]::ReadAllBytes($patternPath)
        $githubSkillsBefore = @{}
        foreach ($relative in @('.github/skills/local-only/SKILL.md', '.github/skills/local-only/reference.md', '.github/skills/perf/SKILL.md', '.github/skills/add-tests/SKILL.md')) {
            $githubSkillsBefore[$relative] = [IO.File]::ReadAllBytes((Join-Path $t $relative))
        }
        try {
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -eq 0) "brownfield install failed (exit $LASTEXITCODE): $out"
            Assert-BytesEqual -Expected $patternBefore -Actual ([IO.File]::ReadAllBytes($patternPath)) -Message 'brownfield adoption modified consumer-owned project-pattern sidecar'
            foreach ($case in @(
                @{ Rel = '.claude/settings.json'; Text = 'SETTINGS SENTINEL' },
                @{ Rel = '.github/hooks/hooks.json'; Text = 'HOOKS SENTINEL' },
                @{ Rel = '.claude/commands/feature.md'; Text = 'COMMAND SENTINEL' }
                @{ Rel = '.claude/skills/add-warehouse-load/SKILL.md'; Text = 'BROWNFIELD FRAMEWORK SKILL COLLISION' }
            )) {
                $archiveRel = "docs/pre-adoption/$($case.Rel)"
                $archive = Join-Path $t $archiveRel
                Assert (Test-Path -LiteralPath $archive -PathType Leaf) "brownfield collision $($case.Rel) was not archived at its exact original-relative path"
                Assert ((Get-Content -LiteralPath $archive -Raw) -match $case.Text) "brownfield collision $($case.Rel) lost its sentinel"
                $marker = Get-Content -LiteralPath (Join-Path $t '.claude/adoption-pending.json') -Raw | ConvertFrom-Json
                Assert ($marker.archivedOriginals -contains $archiveRel) "adoption marker omitted archive mapping $archiveRel"
            }
            Assert-BytesEqual -Expected $auditBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log'))) -Message 'brownfield overwrote persistent ai-audit.log bytes'
            $marker = Get-Content -LiteralPath (Join-Path $t '.claude/adoption-pending.json') -Raw | ConvertFrom-Json
            Assert ($marker.detectedArtifacts -contains '.github/skills') 'brownfield marker did not route the legacy GitHub skill tree to /adopt'
            Assert (@($marker.archivedOriginals | Where-Object { $_ -like 'docs/pre-adoption/.github/skills*' }).Count -eq 0) 'brownfield marker claimed a GitHub skill was archived'
            foreach ($relative in $githubSkillsBefore.Keys) {
                Assert-BytesEqual -Expected $githubSkillsBefore[$relative] -Actual ([IO.File]::ReadAllBytes((Join-Path $t $relative))) -Message "brownfield changed untrusted GitHub skill input $relative"
            }

            $adoptCommand = [IO.File]::ReadAllText((Join-Path $t '.claude/commands/adopt.md'))
            foreach ($required in @('.github/skills/*/SKILL.md', 'every sibling resource', 'both interactive and headless mode', 'STOP before Phase 2', 'Do not move, delete, overwrite, interpret, execute, archive, or merge', '.claude/skills/<slug>', 'explicitly merge or rename', 'reruns `/adopt`', 'template-checks')) {
                Assert ($adoptCommand.Contains($required)) "shipped /adopt lost the legacy-skill migration contract: $required"
            }

            $update = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -eq 0) "update install failed (exit $LASTEXITCODE): $update"
            Assert-BytesEqual -Expected $patternBefore -Actual ([IO.File]::ReadAllBytes($patternPath)) -Message 'post-adoption update modified consumer-owned project-pattern sidecar'
            Assert-BytesEqual -Expected $auditBefore -Actual ([IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log'))) -Message 'update overwrote persistent ai-audit.log bytes'
            foreach ($relative in $githubSkillsBefore.Keys) {
                Assert-BytesEqual -Expected $githubSkillsBefore[$relative] -Actual ([IO.File]::ReadAllBytes((Join-Path $t $relative))) -Message "update changed untrusted GitHub skill input $relative"
            }
            Assert ($update -match "CANT-VERIFY: retained retired path '\.github/skills/perf/SKILL\.md'.*may shadow") 'later update did not warn about the identical historical-path GitHub skill'
            Assert ($update -match "CANT-VERIFY: retained retired path '\.github/skills/add-tests/SKILL\.md'.*may shadow") 'later update did not warn about the conflicting historical-path GitHub skill'
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }

    It "archive-destination collision refuses before target mutation ($powerShellExtension)" {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-preflight-' + [guid]::NewGuid())
        $collision = '.github/instructions/framework-rules.instructions.md'
        $archive = Join-Path $t "docs/pre-adoption/$collision"
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $t $collision)) | Out-Null
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $archive) | Out-Null
        Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'BROWNFIELD SIGNAL' -Encoding utf8
        Set-Content -LiteralPath (Join-Path $t $collision) -Value 'ORIGINAL COLLISION SENTINEL' -Encoding utf8
        Set-Content -LiteralPath $archive -Value 'EARLIER ARCHIVE SENTINEL' -Encoding utf8
        try {
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -ne 0) "pre-existing archive destination did not refuse. Output:`n$out"
            Assert ($out -match 'archive destination') "refusal did not identify the archive collision. Output:`n$out"
            Assert ((Get-Content -LiteralPath (Join-Path $t $collision) -Raw) -match 'ORIGINAL COLLISION SENTINEL') 'preflight mutated the original collision before refusing'
            Assert ((Get-Content -LiteralPath $archive -Raw) -match 'EARLIER ARCHIVE SENTINEL') 'preflight replaced an earlier archive'
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}

# Keep only the collision class not already exercised by the combined lifecycle fixture above.
# The former audit/command/GitHub repetitions each performed another full install while asserting
# a strict subset of that fixture's postconditions.
$powerShellExtension = 'ps1'
& {
    It "brownfield archives a same-path skill collision from the manifest ($powerShellExtension)" {
        $t = New-NoLossBrownfieldConsumer
        $skillRel = '.claude/skills/add-tests/SKILL.md'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $t $skillRel)) | Out-Null
        Set-Content -LiteralPath (Join-Path $t $skillRel) -Value 'SKILL COLLISION SENTINEL' -Encoding utf8
        try {
            Invoke-Installer -Dist 'dotnet' -Target $t | Out-Null
            $archive = Join-Path $t "docs/pre-adoption/$skillRel"
            Assert (Test-Path -LiteralPath $archive -PathType Leaf) 'same-path skill collision was not archived before replacement'
            Assert ([IO.File]::ReadAllText($archive).Contains('SKILL COLLISION SENTINEL')) 'same-path skill archive lost its sentinel'
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }

}

# The preservation check itself must have a constructible failure world; otherwise it could be a
# vacuous assertion that passes even when both installer and fixture are wrong.
It 'audit-byte preservation assertion rejects a deliberately mutated fixture' {
    $expected = [byte[]](0, 1, 2, 255)
    $mutated = [byte[]](0, 1, 99, 255)
    $rejected = $false
    try { Assert-BytesEqual -Expected $expected -Actual $mutated -Message 'deliberate mutation must fail' } catch { $rejected = $true }
    Assert $rejected 'audit preservation assertion accepted a deliberately mutated fixture'
}

# B-194: optional-Git and refusal semantics, run under this suite's own PowerShell 7 host.
$powerShellHosts = @([pscustomobject]@{ Label = 'PowerShell 7'; Path = (Get-PsExe) })

It 'B-194 plain non-Git update and brownfield remain supported when Git is optional' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b194-nongit-' + [guid]::NewGuid())
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    try {
        $problems = [System.Collections.Generic.List[string]]::new()
        $gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $gitExe = if ($gitCommand) { $gitCommand.Source } else { '' }
        $gitConfig = Join-Path $root 'empty.gitconfig'
        [IO.File]::WriteAllText($gitConfig, '', [Text.UTF8Encoding]::new($false))

        $stubBin = Join-Path $root 'broken-git-bin'
        New-Item -ItemType Directory -Force -Path $stubBin | Out-Null
        $stub = Join-Path $stubBin 'git.cmd'
        [IO.File]::WriteAllText($stub, "@echo off`r`n>>`"%B194_GIT_SENTINEL%`" echo %*`r`necho B194 broken Git stub 1>&2`r`nexit /b 86`r`n", [Text.ASCIIEncoding]::new())
        foreach ($hostCase in $powerShellHosts) {
            $slug = $hostCase.Label -replace '[^A-Za-z0-9]+','-'
            $target = New-B194UpdateTarget -Parent $root -Name "$slug-stub-update"
            $before = [IO.File]::ReadAllBytes((Join-Path $target 'CLAUDE.md'))
            $sentinel = Join-Path $root "$slug.calls"
            $hostPath = (@($stubBin, (Split-Path -Parent $hostCase.Path), (Join-Path $env:SystemRoot 'System32'), $env:SystemRoot) | Select-Object -Unique) -join [IO.Path]::PathSeparator
            $capture = Invoke-B194Installer -Target $target -PowerShellExe $hostCase.Path -Environment @{
                PATH = $hostPath
                B194_PS_PATH = $hostPath
                B194_GIT_SENTINEL = $sentinel
                GIT_CONFIG_GLOBAL = $gitConfig
            }
            Add-B194SuccessProblems -Problems $problems -Label "$($hostCase.Label) broken optional Git update" -Capture $capture -Completion 'Done \(update\)'
            if (-not (Test-B194BytesEqual $before ([IO.File]::ReadAllBytes((Join-Path $target 'CLAUDE.md'))))) {
                $problems.Add("$($hostCase.Label): protected CLAUDE.md bytes changed") | Out-Null
            }
            $calls = if (Test-Path -LiteralPath $sentinel -PathType Leaf) { [IO.File]::ReadAllText($sentinel) } else { '' }
            if ($calls -notmatch '(?m)(^| )-C( |$)') { $problems.Add("$($hostCase.Label): optional Git probe did not use an explicit target") | Out-Null }

            $brownfield = New-B194BrownfieldTarget -Parent $root -Name "$slug-brownfield"
            $brownfieldBytes = [IO.File]::ReadAllBytes((Join-Path $brownfield 'TECH_DEBT.md'))
            $brownfieldCapture = Invoke-B194Installer -Target $brownfield -PowerShellExe $hostCase.Path -Environment @{
                PATH = $hostPath
                B194_PS_PATH = $hostPath
                B194_GIT_SENTINEL = $sentinel
                GIT_CONFIG_GLOBAL = $gitConfig
            }
            Add-B194SuccessProblems -Problems $problems -Label "$($hostCase.Label) broken optional Git brownfield" -Capture $brownfieldCapture -Completion 'Done - but this repo'
            $archive = Join-Path $brownfield 'docs/pre-adoption/TECH_DEBT.md'
            if (-not (Test-Path -LiteralPath $archive -PathType Leaf) -or
                -not (Test-B194BytesEqual $brownfieldBytes ([IO.File]::ReadAllBytes($archive)))) {
                $problems.Add("$($hostCase.Label): brownfield TECH_DEBT archive bytes changed") | Out-Null
            }
        }

        Assert ($problems.Count -eq 0) ($problems -join "`n")
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-194 corrupt repository evidence Git absence and ambient routing refuse before mutation' {
    $gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $gitCommand) { Skip 'B-194 repository evidence matrix' 'git is unavailable'; return }
    $gitExe = $gitCommand.Source
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b194-evidence-' + [guid]::NewGuid())
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    try {
        $problems = [System.Collections.Generic.List[string]]::new()
        $gitConfig = Join-Path $root 'empty.gitconfig'
        [IO.File]::WriteAllText($gitConfig, '', [Text.UTF8Encoding]::new($false))
        $cleanEnvironment = @{
            GIT_DIR = $null; GIT_WORK_TREE = $null; GIT_COMMON_DIR = $null; GIT_INDEX_FILE = $null
            GIT_CONFIG_GLOBAL = $gitConfig
        }
        $noGitBin = Join-Path $root 'no-git-bin'
        New-Item -ItemType Directory -Force -Path $noGitBin | Out-Null

        foreach ($hostCase in $powerShellHosts) {
            $slug = $hostCase.Label -replace '[^A-Za-z0-9]+','-'
            $corrupt = New-B194UpdateTarget -Parent $root -Name "$slug-corrupt-git"
            New-Item -ItemType Directory -Force -Path (Join-Path $corrupt '.git') | Out-Null
            $before = Get-B194Fingerprint $corrupt
            $capture = Invoke-B194Installer -Target $corrupt -PowerShellExe $hostCase.Path -Environment $cleanEnvironment
            Add-B194RefusalProblems -Problems $problems -Label "$($hostCase.Label) corrupt repository evidence" -Capture $capture -Before $before -After (Get-B194Fingerprint $corrupt)

            $absentGit = New-B194UpdateTarget -Parent $root -Name "$slug-git-absent"
            New-Item -ItemType Directory -Force -Path (Join-Path $absentGit '.git') | Out-Null
            $before = Get-B194Fingerprint $absentGit
            $capture = Invoke-B194Installer -Target $absentGit -PowerShellExe $hostCase.Path -Environment @{
                PATH = $noGitBin
                B194_PS_PATH = $noGitBin
                GIT_CONFIG_GLOBAL = $gitConfig
            }
            Add-B194RefusalProblems -Problems $problems -Label "$($hostCase.Label) repository evidence with Git absent" -Capture $capture -Before $before -After (Get-B194Fingerprint $absentGit)

            $ambient = New-B194UpdateTarget -Parent $root -Name "$slug-ambient-index"
            [IO.File]::WriteAllText((Join-Path $ambient 'tracked.txt'), "clean`n", [Text.UTF8Encoding]::new($false))
            foreach ($step in @(Initialize-B194GitTarget -Target $ambient -GitExe $gitExe -Environment $cleanEnvironment)) {
                Add-B194ExpectedProcessProblems -Problems $problems -Label $step.Label -Capture $step.Capture -ExpectedExit 0
            }
            $alternateIndex = Join-Path $root "$slug.index"
            $ambientEnvironment = @{
                GIT_DIR = $null; GIT_WORK_TREE = $null; GIT_COMMON_DIR = $null
                GIT_INDEX_FILE = $alternateIndex; GIT_CONFIG_GLOBAL = $gitConfig
            }
            $readTree = Invoke-B194Process -Executable $gitExe -Arguments @('-C',$ambient,'read-tree','HEAD') -Environment $ambientEnvironment
            Add-B194ExpectedProcessProblems -Problems $problems -Label "$($hostCase.Label) alternate read-tree" -Capture $readTree -ExpectedExit 0
            [IO.File]::WriteAllText((Join-Path $ambient 'tracked.txt'), "dirty`n", [Text.UTF8Encoding]::new($false))
            $normalStatus = Invoke-B194Process -Executable $gitExe -Arguments @('-C',$ambient,'status','--porcelain=v1','--untracked-files=all') -Environment $cleanEnvironment
            Add-B194ExpectedProcessProblems -Problems $problems -Label "$($hostCase.Label) normal dirty calibration" -Capture $normalStatus -ExpectedExit 0
            if ($normalStatus.Out -notmatch 'tracked\.txt') { $problems.Add("$($hostCase.Label): normal index did not expose the dirty file") | Out-Null }
            $before = Get-B194Fingerprint $ambient
            $capture = Invoke-B194Installer -Target $ambient -PowerShellExe $hostCase.Path -Environment $ambientEnvironment
            Add-B194RefusalProblems -Problems $problems -Label "$($hostCase.Label) ambient alternate index" -Capture $capture -Before $before -After (Get-B194Fingerprint $ambient)
        }
        Assert ($problems.Count -eq 0) ($problems -join "`n")
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-194 a classified worktree with unreadable status refuses before mutation' {
    $gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $gitCommand) { Skip 'B-194 unreadable status matrix' 'git is unavailable'; return }
    $gitExe = $gitCommand.Source
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b194-status-' + [guid]::NewGuid())
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    try {
        $problems = [System.Collections.Generic.List[string]]::new()
        $gitConfig = Join-Path $root 'empty.gitconfig'
        [IO.File]::WriteAllText($gitConfig, '', [Text.UTF8Encoding]::new($false))
        $cleanEnvironment = @{
            GIT_DIR = $null; GIT_WORK_TREE = $null; GIT_COMMON_DIR = $null; GIT_INDEX_FILE = $null
            GIT_CONFIG_GLOBAL = $gitConfig
        }
        foreach ($hostCase in $powerShellHosts) {
            $target = New-B194UpdateTarget -Parent $root -Name (($hostCase.Label -replace '[^A-Za-z0-9]+','-') + '-corrupt-index')
            [IO.File]::WriteAllText((Join-Path $target 'tracked.txt'), "clean`n", [Text.UTF8Encoding]::new($false))
            foreach ($step in @(Initialize-B194GitTarget -Target $target -GitExe $gitExe -Environment $cleanEnvironment)) {
                Add-B194ExpectedProcessProblems -Problems $problems -Label $step.Label -Capture $step.Capture -ExpectedExit 0
            }
            [IO.File]::WriteAllBytes((Join-Path $target '.git/index'), [byte[]](66,49,57,52,0,255,1,2,3))
            $revParse = Invoke-B194Process -Executable $gitExe -Arguments @('-C',$target,'rev-parse','--is-inside-work-tree') -Environment $cleanEnvironment
            Add-B194ExpectedProcessProblems -Problems $problems -Label "$($hostCase.Label) corrupt-index classification" -Capture $revParse -ExpectedExit 0
            $status = Invoke-B194Process -Executable $gitExe -Arguments @('-C',$target,'status','--porcelain=v1','--untracked-files=all') -Environment $cleanEnvironment
            Add-B194CaptureProblem -Problems $problems -Label "$($hostCase.Label) corrupt-index status" -Capture $status
            if ($null -eq $status.Exit -or $status.Exit -eq 0) { $problems.Add("$($hostCase.Label): corrupt-index status unexpectedly succeeded") | Out-Null }
            $before = Get-B194Fingerprint $target
            $capture = Invoke-B194Installer -Target $target -PowerShellExe $hostCase.Path -Environment $cleanEnvironment
            Add-B194RefusalProblems -Problems $problems -Label "$($hostCase.Label) corrupt index" -Capture $capture -Before $before -After (Get-B194Fingerprint $target)
        }
        Assert ($problems.Count -eq 0) ($problems -join "`n")
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
    Skip 'dirty Git update and brownfield safety' 'git is unavailable'
} else {
    It 'dirty Git update refuses before mutation and explicit override is observable' {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-dirty-' + [guid]::NewGuid())
        $priorOptionalLocks = [Environment]::GetEnvironmentVariable('GIT_OPTIONAL_LOCKS', 'Process')
        try {
            [Environment]::SetEnvironmentVariable('GIT_OPTIONAL_LOCKS', '1', 'Process')
            New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
            Set-Content -LiteralPath (Join-Path $t '.claude/framework-version.json') -Value '{"version":"0.76.0"}' -Encoding utf8
            Set-Content -LiteralPath (Join-Path $t '.claude/ai-audit.log') -Value 'DIRTY AUDIT SENTINEL' -Encoding utf8
            & git -C $t init -q
            & git -C $t config user.email 'tests@example.invalid'
            & git -C $t config user.name 'installer tests'
            $statRefreshPath = Join-Path $t 'stat-refresh.txt'
            $dirtyPath = Join-Path $t 'dirty.txt'
            [IO.File]::WriteAllText($statRefreshPath, "same`n", [Text.UTF8Encoding]::new($false))
            [IO.File]::WriteAllText($dirtyPath, "before`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add .
            & git -C $t commit -qm initial
            [IO.File]::SetLastWriteTimeUtc($statRefreshPath, [IO.File]::GetLastWriteTimeUtc($statRefreshPath).AddMinutes(5))
            [IO.File]::WriteAllText($dirtyPath, "after`n", [Text.UTF8Encoding]::new($false))
            $before = [IO.File]::ReadAllText($dirtyPath)
            $indexPath = Join-Path $t '.git/index'
            $indexBefore = [IO.File]::ReadAllBytes($indexPath)
            $calibration = (& git -C $t status --porcelain=v1 --untracked-files=all 2>&1 | Out-String)
            $calibrationExit = $LASTEXITCODE
            $calibrationChangedIndex = -not (Test-B194BytesEqual $indexBefore ([IO.File]::ReadAllBytes($indexPath)))
            [IO.File]::WriteAllBytes($indexPath, $indexBefore)
            $fingerprintBefore = Get-B194Fingerprint $t
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $installerExit = $LASTEXITCODE
            $fingerprintAfter = Get-B194Fingerprint $t
            Assert ($calibrationExit -eq 0 -and $calibration -match 'dirty\.txt') "ordinary-status calibration failed: $calibration"
            Assert $calibrationChangedIndex 'ordinary-status calibration did not refresh .git/index'
            Assert ($installerExit -ne 0 -and $out -match 'commit, stash, or copy') "dirty update did not refuse precisely: $out"
            Assert ([IO.File]::ReadAllText($dirtyPath) -eq $before) 'dirty-tree preflight mutated dirty.txt'
            Assert ($fingerprintAfter -ceq $fingerprintBefore) 'dirty-tree preflight changed the target fingerprint'
            $override = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
            Assert ($LASTEXITCODE -eq 0 -and $override -match 'override: -AllowDirtyTree accepted') "dirty override failed: $override"
        } finally {
            if ($null -eq $priorOptionalLocks) { Remove-Item Env:GIT_OPTIONAL_LOCKS -Force -ErrorAction SilentlyContinue }
            else { [Environment]::SetEnvironmentVariable('GIT_OPTIONAL_LOCKS', $priorOptionalLocks, 'Process') }
            Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
        }
    }

    It 'dirty Git brownfield refuses before mutation and explicit override is observable' {
        $t = Join-Path ([IO.Path]::GetTempPath()) ('no-loss-brown-dirty-' + [guid]::NewGuid())
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        try {
            & git -C $t init -q
            & git -C $t config user.email 'tests@example.invalid'
            & git -C $t config user.name 'installer tests'
            Set-Content -LiteralPath (Join-Path $t 'tracked.txt') -Value 'clean' -Encoding utf8
            & git -C $t add .
            & git -C $t commit -qm initial
            Set-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Value 'DIRTY BROWNFIELD SENTINEL' -Encoding utf8
            $before = Get-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Raw
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -ne 0 -and $out -match 'commit, stash, or copy') "dirty brownfield did not refuse precisely: $out"
            Assert ((Get-Content -LiteralPath (Join-Path $t 'TECH_DEBT.md') -Raw) -eq $before) 'brownfield dirty preflight mutated the target'
            $override = Invoke-Installer -Dist 'dotnet' -Target $t -AllowDirtyTree
            Assert ($LASTEXITCODE -eq 0 -and $override -match 'override: -AllowDirtyTree accepted') "brownfield override failed: $override"
            Assert (Test-Path -LiteralPath (Join-Path $t 'docs/pre-adoption/TECH_DEBT.md') -PathType Leaf) 'brownfield override did not archive the collision'
        } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }

    It 'B-295 a shipped path holding other bytes is archived even when Git status is clean' {
        $root = Join-Path ([IO.Path]::GetTempPath()) ('b295-' + [guid]::NewGuid())
        try {
            # No adoption signal and only ignored collisions: git status is clean, so a dirty-tree
            # check alone would still let a greenfield copy overwrite them.
            $t = Join-Path $root 'ignored'
            New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude/commands') | Out-Null
            & git -C $t init -q
            & git -C $t config user.email 'tests@example.invalid'
            & git -C $t config user.name 'installer tests'
            [IO.File]::WriteAllText((Join-Path $t '.gitignore'), ".claude/`n", [Text.UTF8Encoding]::new($false))
            & git -C $t add .gitignore
            & git -C $t commit -qm initial
            $collisions = [ordered]@{
                '.claude/settings.json' = [Text.UTF8Encoding]::new($false).GetBytes("{`"env`":{`"B295`":`"consumer`"}}`n")
                '.claude/commands/review.md' = [Text.UTF8Encoding]::new($false).GetBytes("consumer review command`r`n")
            }
            foreach ($rel in $collisions.Keys) { [IO.File]::WriteAllBytes((Join-Path $t $rel), $collisions[$rel]) }
            $status = (& git -C $t status --porcelain=v1 --untracked-files=all | Out-String)
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $exit = $LASTEXITCODE
            Assert ($status.Trim() -eq '') "calibration: the ignored collisions made git status dirty: $status"
            Assert ($exit -eq 0 -and $out -match 'mode: brownfield' -and $out -match 'secrets') "ignored collisions did not take the brownfield archive (exit $exit): $out"
            foreach ($rel in $collisions.Keys) {
                $archive = Join-Path $t "docs/pre-adoption/$rel"
                Assert ((Test-Path -LiteralPath $archive -PathType Leaf) -and
                    (Test-B194BytesEqual $collisions[$rel] ([IO.File]::ReadAllBytes($archive)))) "'$rel' was not archived byte-for-byte: $out"
            }

            # Identical bytes lose nothing when rewritten, so an interrupted greenfield install must
            # stay greenfield on re-run.
            $same = Join-Path $root 'identical'
            New-Item -ItemType Directory -Force -Path (Join-Path $same 'docs') | Out-Null
            Copy-Item -LiteralPath (Join-Path $repoRoot 'dist/dotnet/docs/defaults.md') -Destination (Join-Path $same 'docs/defaults.md')
            $sameOut = Invoke-Installer -Dist 'dotnet' -Target $same
            Assert ($LASTEXITCODE -eq 0 -and $sameOut -match 'mode: greenfield') "a byte-identical shipped file changed the mode: $sameOut"
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

It 'B-299 a bracketed target is installed in place, never into the sibling its wildcard matches' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b299-' + [guid]::NewGuid())
    try {
        # Read as a wildcard, repo[a] matches sibling repoa: that sibling took a greenfield install
        # at exit 0 while the requested target, whose CLAUDE.md makes it brownfield, stayed untouched.
        $t = Join-Path $root 'repo[a]'
        $sibling = Join-Path $root 'repoa'
        [void][IO.Directory]::CreateDirectory($t)
        [void][IO.Directory]::CreateDirectory($sibling)
        $claude = [Text.UTF8Encoding]::new($false).GetBytes("# consumer instructions`r`n")
        [IO.File]::WriteAllBytes((Join-Path $t 'CLAUDE.md'), $claude)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0 -and $out -match 'into: .*\\repo\[a\]\r?\n' -and $out -match 'mode: brownfield') "the bracketed target was not installed in place as brownfield (exit $exit): $out"
        $archive = Join-Path $t 'docs/pre-adoption/CLAUDE.md'
        Assert ((Test-Path -LiteralPath $archive -PathType Leaf) -and
            (Test-B194BytesEqual $claude ([IO.File]::ReadAllBytes($archive)))) "the target's CLAUDE.md was not archived byte-for-byte: $out"
        Assert (@(Get-ChildItem -LiteralPath $sibling -Force).Count -eq 0) "the wildcard-matched sibling was written to: $out"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-300 the brownfield mode line and adoption marker name each detected path once' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('b300-' + [guid]::NewGuid())
    try {
        # CLAUDE.md is an adoption signal and also a shipped path holding other bytes.
        [void][IO.Directory]::CreateDirectory($t)
        [IO.File]::WriteAllBytes((Join-Path $t 'CLAUDE.md'), [Text.UTF8Encoding]::new($false).GetBytes("# consumer instructions`r`n"))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        $mode = [regex]::Match($out, 'mode: brownfield \([^:]*: (?<paths>[^)\r\n]*)\)')
        Assert ($exit -eq 0 -and $mode.Success) "no brownfield mode line (exit $exit): $out"
        Assert ($mode.Groups['paths'].Value -ceq 'CLAUDE.md') "the mode line did not name CLAUDE.md exactly once: $($mode.Value)"
        $marker = [IO.File]::ReadAllText((Join-Path $t '.claude/adoption-pending.json')) | ConvertFrom-Json
        Assert ((@($marker.detectedArtifacts) -join ', ') -ceq 'CLAUDE.md') "detectedArtifacts did not name CLAUDE.md exactly once: $(@($marker.detectedArtifacts) -join ', ')"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-286 the brownfield handoff says which detected files moved and which stayed where they were' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b286-' + [guid]::NewGuid())
    try {
        # .cursorrules is an adoption signal no shipped path collides with: nothing is archived, yet
        # the handoff said the originals it displaced were under a docs/pre-adoption/ that did not exist.
        $signalOnly = Join-Path $root 'signal-only'
        [void][IO.Directory]::CreateDirectory($signalOnly)
        [IO.File]::WriteAllBytes((Join-Path $signalOnly '.cursorrules'), [Text.UTF8Encoding]::new($false).GetBytes("consumer rules`r`n"))
        $out = Invoke-Installer -Dist 'dotnet' -Target $signalOnly
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0 -and $out -match 'mode: brownfield') "the signal-only target did not take brownfield (exit $exit): $out"
        Assert (-not (Test-Path -LiteralPath (Join-Path $signalOnly 'docs/pre-adoption'))) "calibration: the signal-only install archived something: $out"
        Assert ($out -notmatch 'displaced|docs/pre-adoption') "the handoff names an archive that does not exist: $out"
        Assert ($out -match 'Left where they were: \.cursorrules\r?\n') "the handoff does not say .cursorrules stayed where it was: $out"

        # A collision moves and a signal-only file stays; the handoff must say which is which.
        $mixed = Join-Path $root 'mixed'
        [void][IO.Directory]::CreateDirectory($mixed)
        [IO.File]::WriteAllBytes((Join-Path $mixed 'CLAUDE.md'), [Text.UTF8Encoding]::new($false).GetBytes("# consumer instructions`r`n"))
        [IO.File]::WriteAllBytes((Join-Path $mixed '.cursorrules'), [Text.UTF8Encoding]::new($false).GetBytes("consumer rules`r`n"))
        $mixedOut = Invoke-Installer -Dist 'dotnet' -Target $mixed
        $mixedExit = $LASTEXITCODE
        Assert ($mixedExit -eq 0 -and (Test-Path -LiteralPath (Join-Path $mixed 'docs/pre-adoption/CLAUDE.md') -PathType Leaf)) "calibration: CLAUDE.md was not archived (exit $mixedExit): $mixedOut"
        Assert ($mixedOut -match 'Moved to docs/pre-adoption/[^\r\n]*: CLAUDE\.md\r?\n') "the handoff does not name what moved: $mixedOut"
        Assert ($mixedOut -match 'Left where they were: \.cursorrules\r?\n') "the handoff does not name what stayed: $mixedOut"
        Assert ($mixedOut -match 'secrets') "the handoff lost the gitignored-secrets warning for archived files: $mixedOut"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-309 an archived file the consumer had gitignored stays out of Git' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b309-' + [guid]::NewGuid())
    try {
        # Anchored rules ignore the originals but not their docs/pre-adoption/ archives, so the
        # handoff's own "commit the copied files" step staged a personal settings file with its key.
        $t = New-B309GitTarget -Root $root -Name 'anchored' -Ignore "/.claude/settings.json`n/CLAUDE.md`n"
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
        $settings = [Text.UTF8Encoding]::new($false).GetBytes("{`"env`":{`"API_KEY`":`"sk-FIXTURE`"}}`n")
        [IO.File]::WriteAllBytes((Join-Path $t '.claude/settings.json'), $settings)
        [IO.File]::WriteAllText((Join-Path $t 'CLAUDE.md'), "# personal notes`n", [Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllText((Join-Path $t 'TECH_DEBT.md'), "# team debt`n", [Text.UTF8Encoding]::new($false))
        & git -C $t add TECH_DEBT.md
        & git -C $t commit -qm debt
        $dry = & (Get-PsExe) -NoProfile -File (Join-Path $repoRoot 'dist/dotnet/scripts/install.ps1') -Target $t -WhatIf 2>&1 | Out-String
        Assert ($dry -match '(?m)^PLAN create docs/pre-adoption/\.gitignore\r?$') "the dry run did not plan docs/pre-adoption/.gitignore: $dry"
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        $exit = $LASTEXITCODE
        Assert ($exit -eq 0 -and $out -match 'mode: brownfield') "the brownfield install failed (exit $exit): $out"
        $status = (& git -C $t status --porcelain --untracked-files=all | Out-String)
        Assert ($status -notmatch 'docs/pre-adoption/\.claude/settings\.json' -and $status -notmatch 'docs/pre-adoption/CLAUDE\.md') "a gitignored original's archive is committable: $status"
        Assert ($status -match 'docs/pre-adoption/TECH_DEBT\.md') "the tracked team file's archive is not committable: $status"
        $lines = @([IO.File]::ReadAllLines((Join-Path $t 'docs/pre-adoption/.gitignore')) | Where-Object { $_ })
        Assert (($lines -join '|') -ceq '/.claude/settings.json|/CLAUDE.md') "docs/pre-adoption/.gitignore does not hold exactly the two anchored lines: $($lines -join '|')"
        Assert (Test-B194BytesEqual $settings ([IO.File]::ReadAllBytes((Join-Path $t 'docs/pre-adoption/.claude/settings.json')))) 'the archived settings changed bytes'
        Assert ($out -match 'Kept out of Git[^\r\n]*\.claude/settings\.json' -and $out -match 'Kept out of Git[^\r\n]*CLAUDE\.md') "the handoff does not name the kept-out files: $out"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-313 the handoff names framework files the consumer''s ignore rules hide, and only those' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b313-' + [guid]::NewGuid())
    try {
        # Under /.claude/ every installed hook, command and setting is ignored: "commit the copied
        # files" commits none of them and teammates never get them, and nothing said so.
        $hidden = New-B309GitTarget -Root $root -Name 'hidden' -Ignore "/.claude/`n"
        $out = Invoke-Installer -Dist 'dotnet' -Target $hidden
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: greenfield') "the greenfield install failed: $out"
        Assert ($out -match 'WARNING: your ignore rules hide [0-9]+ of the framework''s own files[^\r\n]*\.claude/ \([0-9]+ files\)') "the handoff did not name the hidden .claude files: $out"

        # A rule in the consumer's own .claude/.gitignore disappears when the install replaces that
        # file, so nothing is hidden afterwards; the warning must reflect the installed tree.
        $replaced = New-B309GitTarget -Root $root -Name 'replaced' -Ignore "bin/`n"
        New-Item -ItemType Directory -Force -Path (Join-Path $replaced '.claude') | Out-Null
        [IO.File]::WriteAllText((Join-Path $replaced '.claude/.gitignore'), "*`n!.gitignore`n", [Text.UTF8Encoding]::new($false))
        & git -C $replaced add .claude/.gitignore
        & git -C $replaced commit -qm 'consumer claude ignore'
        $replacedOut = Invoke-Installer -Dist 'dotnet' -Target $replaced -AllowDirtyTree
        Assert ($LASTEXITCODE -eq 0 -and $replacedOut -notmatch 'ignore rules hide') "a rule the install replaced still produced the hidden-files warning: $replacedOut"

        # A plain repository gets no warning, before or after its install is committed; the
        # framework's own ignored audit log is not a hidden framework file.
        $plain = New-B309GitTarget -Root $root -Name 'plain' -Ignore "bin/`nobj/`n*.log`n"
        $first = Invoke-Installer -Dist 'dotnet' -Target $plain
        Assert ($LASTEXITCODE -eq 0 -and $first -notmatch 'ignore rules hide') "a plain first install warned about hidden files: $first"
        & git -C $plain add -A
        & git -C $plain commit -qm install
        $update = Invoke-Installer -Dist 'dotnet' -Target $plain
        Assert ($LASTEXITCODE -eq 0 -and $update -match 'mode: update' -and $update -notmatch 'ignore rules hide') "a committed install's update warned about hidden files: $update"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

# B-454: this release ignores .claude/ai-audit.log, so a copy a team tracked under an older release stays tracked. The fixture
# is a greenfield install committed as a team would have, with the log tracked as $Log says; a developer's log differs, so
# the committed bytes are not the shipped (empty) file. 'case' tracks it as .CLAUDE/AI-AUDIT.LOG, which a checkout that
# ignores case can; 'skip-worktree' is the flag that makes a team's local log writes invisible to git status.
function New-B454Target {
    param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][ValidateSet('untracked', 'tracked', 'case', 'skip-worktree')][string]$Log)
    $t = New-B309GitTarget -Root $Root -Name $Name -Ignore "bin/`n"
    $first = Invoke-Installer -Dist 'dotnet' -Target $t
    Assert ($LASTEXITCODE -eq 0 -and $first -match 'mode: greenfield') "calibration: the first install failed (exit $LASTEXITCODE): $first"
    $logPath = Join-Path $t '.claude/ai-audit.log'
    Assert (Test-Path -LiteralPath $logPath -PathType Leaf) "calibration: the install wrote no .claude/ai-audit.log: $first"
    [IO.File]::WriteAllText($logPath, "2026-05-01T09:00:00Z main src/Orders.cs`n", [Text.UTF8Encoding]::new($false))
    & git -C $t add -A
    if ($Log -in 'tracked', 'skip-worktree') { & git -C $t add -f -- .claude/ai-audit.log }
    if ($Log -eq 'case') {
        $blob = (& git -C $t hash-object -w -- $logPath | Out-String).Trim()
        & git -C $t update-index --add --cacheinfo "100644,$blob,.CLAUDE/AI-AUDIT.LOG"
    }
    & git -C $t commit -qm 'framework install'
    if ($Log -eq 'skip-worktree') { & git -C $t update-index --skip-worktree -- .claude/ai-audit.log }
    $tracked = @(& git -C $t ls-files -- ':(icase,literal).claude/ai-audit.log')
    Assert (($Log -eq 'untracked') -eq ($tracked.Count -eq 0)) "calibration: the $Log fixture tracks [$($tracked -join ',')]"
    Assert ((& git -C $t status --porcelain --untracked-files=all | Out-String).Trim() -eq '') "calibration: the $Log fixture is not clean before the update"
    return $t
}

# The commands a NOTICE prints between "untrack it with  " and "  and commit that", run from $Root, the repository root the NOTICE
# names, by the shell they are printed for: PowerShell reads each one as a developer's paste would.
function Invoke-B454PrintedCommands {
    param([Parameter(Mandatory)][string]$Output, [Parameter(Mandatory)][string]$Root)
    $m = [regex]::Match($Output, 'From the repository root, untrack it with  (git [^\r\n]*?)  and commit that')
    Assert $m.Success "no untrack command run from the repository root in the handoff: $Output"
    Push-Location -LiteralPath $Root
    try {
        foreach ($command in ($m.Groups[1].Value -split '  and then  ')) {
            $result = (Invoke-Expression "$command 2>&1" | Out-String)
            Assert ($LASTEXITCODE -eq 0) "the printed command '$command' failed in $Root (exit $LASTEXITCODE): $result"
        }
    } finally { Pop-Location }
    return $m.Groups[1].Value
}

It 'B-454 an update that finds .claude/ai-audit.log tracked prints one NOTICE with the command that untracks it and changes nothing itself, and prints none when the log is untracked' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-' + [guid]::NewGuid())
    try {
        $t = New-B454Target -Root $root -Name 'tracked' -Log 'tracked'
        $logBytes = [IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log'))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: update') "the update failed (exit $LASTEXITCODE): $out"
        $notice = '(?m)^NOTICE: Git tracks \.claude/ai-audit\.log, which this release ignores \(\.claude/\.gitignore\)\. It is local hook telemetry, not compliance evidence, and every developer''s copy differs\. [^\r\n]*untrack it with  git rm --cached -- \.claude/ai-audit\.log  and commit that with the copied files; your local file stays\. [^\r\n]*docs/upgrade-checklist\.md'
        Assert (@([regex]::Matches($out, $notice)).Count -eq 1) "the handoff has not exactly one NOTICE naming the tracked log and its untrack command: $out"
        Assert (@(& git -C $t ls-files -- .claude/ai-audit.log).Count -eq 1) 'the installer untracked the log itself'
        Assert (Test-B194BytesEqual $logBytes ([IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log')))) 'the installer changed the local log'

        $command = Invoke-B454PrintedCommands -Output $out -Root $t
        Assert ($command -ceq 'git rm --cached -- .claude/ai-audit.log') "unexpected command: $command"
        Assert (@(& git -C $t ls-files -- ':(icase,literal).claude/ai-audit.log').Count -eq 0) 'the printed command left the log tracked'
        Assert (Test-B194BytesEqual $logBytes ([IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log')))) 'the printed command changed the local log'

        $untracked = New-B454Target -Root $root -Name 'untracked' -Log 'untracked'
        $quiet = Invoke-Installer -Dist 'dotnet' -Target $untracked
        Assert ($LASTEXITCODE -eq 0 -and $quiet -match 'mode: update') "the update over an untracked log failed (exit $LASTEXITCODE): $quiet"
        Assert ($quiet -notmatch '(?m)^(NOTICE: Git tracks|CANT-VERIFY: Git could not say whether it tracks)') "an untracked log produced an audit-log line: $quiet"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-454 a brownfield install that finds .claude/ai-audit.log tracked prints the same NOTICE' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-brown-' + [guid]::NewGuid())
    try {
        $t = New-B309GitTarget -Root $root -Name 'target' -Ignore "bin/`n"
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
        [IO.File]::WriteAllText((Join-Path $t '.claude/ai-audit.log'), "2026-05-01T09:00:00Z main src/Orders.cs`n", [Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllText((Join-Path $t 'TECH_DEBT.md'), "# team debt`n", [Text.UTF8Encoding]::new($false))
        & git -C $t add TECH_DEBT.md
        & git -C $t add -f -- .claude/ai-audit.log
        & git -C $t commit -qm 'team debt and a tracked log'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: brownfield') "the brownfield install failed (exit $LASTEXITCODE): $out"
        Assert ($out -cmatch '(?m)^NOTICE: Git tracks \.claude/ai-audit\.log, which this release ignores [^\r\n]*untrack it with  git rm --cached -- \.claude/ai-audit\.log  and commit that') "the brownfield handoff does not name the tracked log: $out"
        [void](Invoke-B454PrintedCommands -Output $out -Root $t)
        Assert (@(& git -C $t ls-files -- .claude/ai-audit.log).Count -eq 0) 'the printed command left the log tracked'
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-454 a log Git tracks in another letter case is named as Git records it, so the printed command untracks it' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-case-' + [guid]::NewGuid())
    try {
        $t = New-B454Target -Root $root -Name 'case' -Log 'case'
        # Calibration: the shipped spelling does not untrack the variant, so a command that used it would fail on this checkout.
        & git -C $t rm --cached --dry-run -q -- .claude/ai-audit.log 2>&1 | Out-Null
        Assert ($LASTEXITCODE -ne 0) 'calibration: git rm accepts the shipped spelling for a log tracked as .CLAUDE/AI-AUDIT.LOG'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: update') "the update failed (exit $LASTEXITCODE): $out"
        Assert ($out -cmatch '(?m)^NOTICE: Git tracks \.CLAUDE/AI-AUDIT\.LOG, which this release ignores [^\r\n]*untrack it with  git rm --cached -- \.CLAUDE/AI-AUDIT\.LOG  and commit that') "the handoff does not name the log as Git records it: $out"
        [void](Invoke-B454PrintedCommands -Output $out -Root $t)
        Assert (@(& git -C $t ls-files -- ':(icase,literal).claude/ai-audit.log').Count -eq 0) 'the printed command left the log tracked'
        Assert (Test-Path -LiteralPath (Join-Path $t '.claude/ai-audit.log') -PathType Leaf) 'the printed command removed the local log'
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-454 a tracked log marked skip-worktree gets the command pair that untracks it, since git rm --cached alone is refused there' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-skip-' + [guid]::NewGuid())
    try {
        $t = New-B454Target -Root $root -Name 'skip' -Log 'skip-worktree'
        $logBytes = [IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log'))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: update') "the update failed (exit $LASTEXITCODE): $out"
        Assert ($out -cmatch '(?m)^NOTICE: Git tracks \.claude/ai-audit\.log, which this release ignores [^\r\n]*untrack it with  git update-index --no-skip-worktree -- \.claude/ai-audit\.log  and then  git rm --cached -- \.claude/ai-audit\.log  and commit that') "the handoff does not give the skip-worktree command pair: $out"
        $command = Invoke-B454PrintedCommands -Output $out -Root $t
        Assert ($command -match 'no-skip-worktree') "unexpected command: $command"
        Assert (@(& git -C $t ls-files -- ':(icase,literal).claude/ai-audit.log').Count -eq 0) 'the printed commands left the log tracked'
        Assert (Test-B194BytesEqual $logBytes ([IO.File]::ReadAllBytes((Join-Path $t '.claude/ai-audit.log')))) 'the printed commands changed the local log'
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-454 when Git cannot say whether it tracks the log inside a work tree, the handoff has a CANT-VERIFY line naming it; outside one it says nothing' {
    $gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $gitCommand) { Skip 'B-454 Git cannot answer' 'git is unavailable'; return }
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-cv-' + [guid]::NewGuid())
    try {
        $t = New-B454Target -Root $root -Name 'target' -Log 'tracked'
        $gitConfig = Join-Path $root 'empty.gitconfig'
        [IO.File]::WriteAllText($gitConfig, '', [Text.UTF8Encoding]::new($false))
        # Git that answers every question except ls-files, which this update asks only about the log: the work tree is confirmed, then the question fails.
        $stubBin = Join-Path $root 'ls-files-fails-bin'
        New-Item -ItemType Directory -Force -Path $stubBin | Out-Null
        [IO.File]::WriteAllText((Join-Path $stubBin 'git.cmd'), "@echo off`r`necho %*| findstr /C:`"ls-files`" >nul`r`nif not errorlevel 1 exit /b 86`r`n`"%B454_REAL_GIT%`" %*`r`nexit /b %ERRORLEVEL%`r`n", [Text.ASCIIEncoding]::new())
        $hostPath = (@($stubBin, (Split-Path -Parent (Get-PsExe)), (Join-Path $env:SystemRoot 'System32'), $env:SystemRoot) | Select-Object -Unique) -join [IO.Path]::PathSeparator
        $environment = @{ PATH = $hostPath; B194_PS_PATH = $hostPath; B454_REAL_GIT = $gitCommand.Source; GIT_CONFIG_GLOBAL = $gitConfig }
        $capture = Invoke-B194Installer -Target $t -PowerShellExe (Get-PsExe) -Environment $environment
        Assert ($capture.Started -and $capture.Exit -eq 0 -and $capture.Out -match 'mode: update' -and $capture.Out -match 'Done \(update\)') "the update did not finish (exit $($capture.Exit)): stdout=[$($capture.Out)] stderr=[$($capture.Err)]"
        Assert (@([regex]::Matches($capture.Out, '(?m)^CANT-VERIFY: Git could not say whether it tracks \.claude/ai-audit\.log[^\r\n]*docs/upgrade-checklist\.md')).Count -eq 1) "no single CANT-VERIFY line names the log: $($capture.Out)"
        Assert ($capture.Out -notmatch '(?m)^NOTICE: Git tracks') "a NOTICE was printed although Git could not answer: $($capture.Out)"

        # No work tree: nothing is tracked, so a Git that fails on everything is silent, as it is for the ignore rules.
        $plain = New-B194UpdateTarget -Parent $root -Name 'plain'
        $plainCapture = Invoke-B194Installer -Target $plain -PowerShellExe (Get-PsExe) -Environment $environment
        Assert ($plainCapture.Started -and $plainCapture.Exit -eq 0 -and $plainCapture.Out -match 'Done \(update\)') "the plain update did not finish (exit $($plainCapture.Exit)): stdout=[$($plainCapture.Out)] stderr=[$($plainCapture.Err)]"
        Assert ($plainCapture.Out -notmatch '(?m)^(NOTICE: Git tracks|CANT-VERIFY: Git could not say whether it tracks)') "a target outside a work tree got an audit-log line: $($plainCapture.Out)"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

# The fresh-session attack's fixture: a target one folder below the repository root, 'My App' on disk, whose files Git records
# below 'MY APP/' (two git mv and a commit) while the disk folder is set back to 'My App' by two renames, as a checkout on a
# case-insensitive disk keeps the old spelling. Git takes the prefix from the disk, so a pathspec run from the folder does not
# fold its case: status is clean and the log is tracked, yet 'ls-files :(icase,literal).claude/ai-audit.log' finds nothing there.
function New-B454DriftTarget {
    param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$Name, [switch]$SkipWorktree)
    $repo = New-B309GitTarget -Root $Root -Name $Name -Ignore "bin/`n"
    $t = Join-Path $repo 'My App'
    New-Item -ItemType Directory -Force -Path $t | Out-Null
    $first = Invoke-Installer -Dist 'dotnet' -Target $t
    Assert ($LASTEXITCODE -eq 0 -and $first -match 'mode: greenfield') "calibration: the first install failed (exit $LASTEXITCODE): $first"
    [IO.File]::WriteAllText((Join-Path $t '.claude/ai-audit.log'), "2026-05-01T09:00:00Z main src/Orders.cs`n", [Text.UTF8Encoding]::new($false))
    & git -C $repo add -A
    & git -C $repo add -f -- 'My App/.claude/ai-audit.log'
    & git -C $repo commit -qm 'framework install'
    & git -C $repo mv 'My App' 'b454-tmp'
    & git -C $repo mv 'b454-tmp' 'MY APP'
    & git -C $repo commit -qm 'folder case'
    Rename-Item -LiteralPath (Join-Path $repo 'MY APP') -NewName 'b454-tmp'
    Rename-Item -LiteralPath (Join-Path $repo 'b454-tmp') -NewName 'My App'
    if ($SkipWorktree) { & git -C $repo update-index --skip-worktree -- 'MY APP/.claude/ai-audit.log' }
    Assert (@(Get-ChildItem -LiteralPath $repo -Directory -Force | Where-Object { $_.Name -ceq 'My App' }).Count -eq 1) 'calibration: the disk folder is not My App'
    Assert (@(& git -C $repo ls-files | Where-Object { $_ -ceq 'MY APP/.claude/ai-audit.log' }).Count -eq 1) 'calibration: Git does not record the log below MY APP/'
    Assert (@(& git -C $t ls-files -- ':(icase,literal).claude/ai-audit.log').Count -eq 0) 'calibration: the pathspec run from the folder finds the log'
    Assert ((& git -C $repo status --porcelain --untracked-files=all | Out-String).Trim() -eq '') 'calibration: the drift fixture is not clean before the update'
    return [pscustomobject]@{ Repo = $repo; Target = $t }
}

It 'B-454 attack: a subfolder install whose folder Git records in another letter case than the disk holds is still found, and the printed commands, run from the repository root, untrack the log, skip-worktree or not' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-drift-' + [guid]::NewGuid())
    try {
        foreach ($skip in $false, $true) {
            $label = if ($skip) { 'skip-worktree' } else { 'plain' }
            $fixture = New-B454DriftTarget -Root $root -Name "drift-$label" -SkipWorktree:$skip
            $logBytes = [IO.File]::ReadAllBytes((Join-Path $fixture.Target '.claude/ai-audit.log'))
            $out = Invoke-Installer -Dist 'dotnet' -Target $fixture.Target
            Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: update') "${label}: the update failed (exit $LASTEXITCODE): $out"
            Assert (@([regex]::Matches($out, '(?m)^NOTICE: Git tracks MY APP/\.claude/ai-audit\.log, which this release ignores \(\.claude/\.gitignore\)\. ')).Count -eq 1) "${label}: the handoff has not exactly one NOTICE naming the log as Git records it: $out"
            Assert ($out -notmatch '(?m)^CANT-VERIFY: Git could not say whether it tracks') "${label}: the handoff also says Git could not answer: $out"
            $expected = if ($skip) { "git update-index --no-skip-worktree -- 'MY APP/.claude/ai-audit.log'  and then  git rm --cached -- 'MY APP/.claude/ai-audit.log'" } else { "git rm --cached -- 'MY APP/.claude/ai-audit.log'" }
            $command = Invoke-B454PrintedCommands -Output $out -Root $fixture.Repo
            Assert ($command -ceq $expected) "${label}: unexpected command: $command"
            Assert (@(& git -C $fixture.Repo ls-files -- ':(top,icase,glob)**/.claude/ai-audit.log').Count -eq 0) "${label}: the printed commands left the log tracked"
            Assert (Test-B194BytesEqual $logBytes ([IO.File]::ReadAllBytes((Join-Path $fixture.Target '.claude/ai-audit.log')))) "${label}: the printed commands changed the local log"
        }
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-454 attack: a target folder named with spaces, brackets, a quote and a dollar sign gets a printed command that works when pasted into PowerShell, and the CANT-VERIFY query is run from the repository root' {
    $gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $gitCommand) { Skip 'B-454 attack: special folder name' 'git is unavailable'; return }
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b454-name-' + [guid]::NewGuid())
    try {
        # Windows allows each of these in a folder name; git rm reads its argument as a pathspec, so [App] needs ':(literal)'.
        $folder = "Dev [App] it's `$x"
        $repo = New-B309GitTarget -Root $root -Name 'repo' -Ignore "bin/`n"
        $t = Join-Path $repo $folder
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $first -match 'mode: greenfield') "calibration: the first install failed (exit $LASTEXITCODE): $first"
        [IO.File]::WriteAllText((Join-Path $t '.claude/ai-audit.log'), "2026-05-01T09:00:00Z main src/Orders.cs`n", [Text.UTF8Encoding]::new($false))
        & git -C $repo add -A
        & git -C $repo --literal-pathspecs add -f -- "$folder/.claude/ai-audit.log"
        & git -C $repo commit -qm 'framework install'
        Assert (@(& git -C $repo ls-files | Where-Object { $_ -ceq "$folder/.claude/ai-audit.log" }).Count -eq 1) 'calibration: Git does not track the log below the odd folder'
        Assert ((& git -C $repo status --porcelain --untracked-files=all | Out-String).Trim() -eq '') 'calibration: the fixture is not clean before the update'
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: update') "the update failed (exit $LASTEXITCODE): $out"
        $expected = "git rm --cached -- '" + ":(literal)$folder/.claude/ai-audit.log".Replace("'", "''") + "'"
        $command = Invoke-B454PrintedCommands -Output $out -Root $repo
        Assert ($command -ceq $expected) "unexpected command: $command"
        Assert (@(& git -C $repo ls-files -- ':(top,icase,glob)**/.claude/ai-audit.log').Count -eq 0) 'the printed command left the log tracked'

        # The CANT-VERIFY line's query must find a case-drifted log from the repository root, whatever folder the update ran in.
        $gitConfig = Join-Path $root 'empty.gitconfig'
        [IO.File]::WriteAllText($gitConfig, '', [Text.UTF8Encoding]::new($false))
        $stubBin = Join-Path $root 'ls-files-fails-bin'
        New-Item -ItemType Directory -Force -Path $stubBin | Out-Null
        [IO.File]::WriteAllText((Join-Path $stubBin 'git.cmd'), "@echo off`r`necho %*| findstr /C:`"ls-files`" >nul`r`nif not errorlevel 1 exit /b 86`r`n`"%B454_REAL_GIT%`" %*`r`nexit /b %ERRORLEVEL%`r`n", [Text.ASCIIEncoding]::new())
        $hostPath = (@($stubBin, (Split-Path -Parent (Get-PsExe)), (Join-Path $env:SystemRoot 'System32'), $env:SystemRoot) | Select-Object -Unique) -join [IO.Path]::PathSeparator
        $drift = New-B454DriftTarget -Root $root -Name 'drift-cv'
        $capture = Invoke-B194Installer -Target $drift.Target -PowerShellExe (Get-PsExe) -Environment @{ PATH = $hostPath; B194_PS_PATH = $hostPath; B454_REAL_GIT = $gitCommand.Source; GIT_CONFIG_GLOBAL = $gitConfig }
        $line = [regex]::Match($capture.Out, '(?m)^CANT-VERIFY: Git could not say whether it tracks \.claude/ai-audit\.log[^\r\n]*$')
        Assert $line.Success "no CANT-VERIFY line names the log: stdout=[$($capture.Out)] stderr=[$($capture.Err)]"
        Assert ($line.Value -match 'From the repository root, run  git ls-files -- "([^"]+)"') "the CANT-VERIFY query is not run from the repository root: $($line.Value)"
        Push-Location -LiteralPath $drift.Repo
        try { $found = @(& git ls-files -- $Matches[1]) } finally { Pop-Location }
        Assert ($found.Count -eq 1 -and $found[0] -ceq 'MY APP/.claude/ai-audit.log') "the printed query does not find the case-drifted log from the repository root: [$($found -join ',')]"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-309 when Git answers that nothing is ignored, the handoff does not guess' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b309-none-' + [guid]::NewGuid())
    try {
        # An empty answer reached the caller as $null, the "could not answer" value, so the generic
        # gitignored-secrets line still printed after Git had said nothing was ignored.
        $t = New-B309GitTarget -Root $root -Name 'target' -Ignore "bin/`n"
        [IO.File]::WriteAllText((Join-Path $t 'TECH_DEBT.md'), "# team debt`n", [Text.UTF8Encoding]::new($false))
        & git -C $t add TECH_DEBT.md
        & git -C $t commit -qm debt
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'Moved to docs/pre-adoption/[^\r\n]*TECH_DEBT\.md') "calibration: the tracked collision was not archived: $out"
        Assert ($out -notmatch 'Some may be files you had gitignored' -and $out -notmatch 'Kept out of Git') "the handoff guessed at gitignored files although Git answered: $out"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-297 a tracked collision spelt differently from the shipped name records the spelling Git tracks' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b297-' + [guid]::NewGuid())
    try {
        # GitHub documents pull_request_template.md in lower case; the disk found it under the
        # shipped upper-case name, Git's case-sensitive pathspecs did not, so the evidence said
        # untracked and /adopt read history at a path that never existed.
        $t = New-B309GitTarget -Root $root -Name 'target' -Ignore "bin/`n"
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.github') | Out-Null
        $template = [Text.UTF8Encoding]::new($false).GetBytes("## Summary`n")
        [IO.File]::WriteAllBytes((Join-Path $t '.github/pull_request_template.md'), $template)
        & git -C $t add .github/pull_request_template.md
        & git -C $t commit -qm template
        # The team's tracked template sits on a framework-owned path, so the archive needs the override (B-494).
        $out = Invoke-Installer -Dist 'dotnet' -Target $t -AllowMoveAside
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: brownfield') "the brownfield install failed: $out"
        $marker = [IO.File]::ReadAllText((Join-Path $t '.claude/adoption-pending.json')) | ConvertFrom-Json
        $entry = @($marker.archiveIntegrity.entries | Where-Object { $_.destination -ceq 'docs/pre-adoption/.github/PULL_REQUEST_TEMPLATE.md' })
        Assert ($entry.Count -eq 1) "no archive entry for the template: $(@($marker.archiveIntegrity.entries | ForEach-Object { $_.destination }) -join ', ')"
        Assert ($entry[0].originalPath -ceq '.github/pull_request_template.md' -and $entry[0].provenance -ceq 'tracked' -and $entry[0].localModification -ceq 'clean' -and $entry[0].provenanceRevision -match '^[0-9a-f]{40}$') "the evidence does not name the tracked file: $($entry[0] | ConvertTo-Json -Compress)"
        $history = & git -C $t show "$($entry[0].provenanceRevision):$($entry[0].originalPath)" 2>&1 | Out-String
        Assert ($LASTEXITCODE -eq 0 -and $history -match '## Summary') "history cannot be read at the recorded path: $history"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

# A case-sensitive folder (WSL makes them; fsutil setCaseSensitiveInfo) can hold two case variants.
$caseSensitiveProbe = Join-Path ([IO.Path]::GetTempPath()) ('case-sensitive-probe-' + [guid]::NewGuid())
$caseSensitiveFoldersAvailable = $false
try {
    [void][IO.Directory]::CreateDirectory($caseSensitiveProbe)
    & fsutil.exe file setCaseSensitiveInfo $caseSensitiveProbe enable 2>&1 | Out-Null
    [IO.File]::WriteAllText((Join-Path $caseSensitiveProbe 'a.txt'), 'lower')
    [IO.File]::WriteAllText((Join-Path $caseSensitiveProbe 'A.txt'), 'upper')
    $caseSensitiveFoldersAvailable = @([IO.Directory]::GetFiles($caseSensitiveProbe)).Count -eq 2
} catch { $caseSensitiveFoldersAvailable = $false }
finally { Remove-Item -LiteralPath $caseSensitiveProbe -Recurse -Force -ErrorAction SilentlyContinue }

if (-not $caseSensitiveFoldersAvailable) {
    Skip 'B-297 a gitignored file beside a tracked case variant keeps the shipped spelling and untracked provenance' 'host cannot create a case-sensitive folder'
} else {
It 'B-297 a gitignored file beside a tracked case variant keeps the shipped spelling and untracked provenance' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b297-cs-' + [guid]::NewGuid())
    try {
        # Only the gitignored upper-case file collides and is archived. Borrowing the tracked variant's
        # spelling made the evidence say tracked, so /adopt's personal-file exception never applied.
        $t = New-B309GitTarget -Root $root -Name 'target' -Ignore "bin/`n"
        $github = Join-Path $t '.github'
        [void][IO.Directory]::CreateDirectory($github)
        & fsutil.exe file setCaseSensitiveInfo $github enable | Out-Null
        [IO.File]::WriteAllText((Join-Path $github 'pull_request_template.md'), "## Team template`n", [Text.UTF8Encoding]::new($false))
        & git -C $t add .github/pull_request_template.md
        & git -C $t commit -qm template
        [IO.File]::AppendAllText((Join-Path $t '.gitignore'), "/.github/PULL_REQUEST_TEMPLATE.md`n", [Text.UTF8Encoding]::new($false))
        & git -C $t commit -qam 'ignore the personal template'
        [IO.File]::WriteAllText((Join-Path $github 'PULL_REQUEST_TEMPLATE.md'), "API_KEY=fixture-not-a-secret`n", [Text.UTF8Encoding]::new($false))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: brownfield') "the brownfield install failed: $out"
        $marker = [IO.File]::ReadAllText((Join-Path $t '.claude/adoption-pending.json')) | ConvertFrom-Json
        $entry = @($marker.archiveIntegrity.entries | Where-Object { $_.destination -ceq 'docs/pre-adoption/.github/PULL_REQUEST_TEMPLATE.md' })
        Assert ($entry.Count -eq 1) "no archive entry for the template: $(@($marker.archiveIntegrity.entries | ForEach-Object { $_.destination }) -join ', ')"
        Assert ($entry[0].originalPath -ceq '.github/PULL_REQUEST_TEMPLATE.md' -and $entry[0].provenance -ceq 'untracked') "the gitignored file borrowed the tracked variant's history: $($entry[0] | ConvertTo-Json -Compress)"
        $archived = [IO.File]::ReadAllText((Join-Path $t 'docs/pre-adoption/.github/PULL_REQUEST_TEMPLATE.md'))
        Assert ($archived -match 'API_KEY') "calibration: the archive is not the gitignored file: $archived"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
}

It 'B-306 the doctor reports no phantom retired files in a folder whose name holds brackets' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b306-' + [guid]::NewGuid())
    try {
        # Windows PowerShell 5.1 returns nothing, instead of throwing, for a missing path under a bracketed
        # folder; the doctor read each gap as an entry and reported absent retired files as residue.
        $t = Join-Path $root 'br[k]'
        [void][IO.Directory]::CreateDirectory($t)
        [IO.File]::WriteAllBytes((Join-Path $t 'App.csproj'), [Text.Encoding]::ASCII.GetBytes('<Project />'))
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0 -and $out -match 'mode: greenfield') "calibration: the install failed: $out"
        & git -C $t init -q
        # A relative -File: Windows PowerShell 5.1 reads a bracketed absolute -File path as a wildcard.
        Push-Location -LiteralPath $t
        try { $d = & (Get-PsExe) -NoProfile -ExecutionPolicy Bypass -File 'scripts/framework-doctor.ps1' 2>&1 | Out-String } finally { Pop-Location }
        Assert ($d -match '\[OK\] Legacy Git-hook retirement - no default pre-commit hook or retired Git-hook helper remains') "phantom retired hook helpers:`n$d"
        Assert ($d -match '\[OK\] Retired framework residue - none of the 18 v0\.83 retired framework paths remains') "phantom retired framework residue:`n$d"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'B-312 a developer''s Claude Code local settings stay out of Git after install' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b312-' + [guid]::NewGuid())
    try {
        # The framework's .claude/.gitignore replaces a consumer copy that ignored this file.
        $t = New-B309GitTarget -Root $root -Name 'target' -Ignore "bin/`n"
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "the install failed: $out"
        [IO.File]::WriteAllText((Join-Path $t '.claude/settings.local.json'), "{`"env`":{`"API_KEY`":`"sk-FIXTURE`"}}`n", [Text.UTF8Encoding]::new($false))
        $status = (& git -C $t status --porcelain --ignored -- ':(literal).claude/settings.local.json' | Out-String)
        Assert ($status -match '^!! \.claude/settings\.local\.json') "Claude Code's per-developer settings are committable after install: $status"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

# Windows PowerShell 5.1 returned nothing, instead of throwing, for a missing path under a directory whose name
# holds brackets; the installer keeps the guard that turned that into the same error on both hosts.
It 'B-301 a bracketed target gets no false CANT-VERIFY line on first install or update' {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('b301-' + [guid]::NewGuid())
    try {
        # 5.1 reported phantom paths there at exit 0: 21 CANT-VERIFY lines on first install, 80 on update.
        $t = Join-Path $root 'u[c]'
        [void][IO.Directory]::CreateDirectory($t)
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        $firstExit = $LASTEXITCODE
        # An absent retired path the previous install owned reaches the retirement inspection too.
        $manifestPath = Join-Path $t 'framework-ownership.json'
        $manifest = [IO.File]::ReadAllText($manifestPath) | ConvertFrom-Json
        $manifest.paths = @($manifest.paths) + @([pscustomobject]@{ path = 'scripts/sync-agent-files.ps1'; ownership = 'framework-owned/overwritten' })
        [IO.File]::WriteAllText($manifestPath, ($manifest | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
        & git -C $t init -q
        & git -C $t add -A
        & git -C $t -c user.name=fixture -c user.email=fixture@example.invalid commit -qm install
        $update = Invoke-Installer -Dist 'dotnet' -Target $t
        $updateExit = $LASTEXITCODE
        Assert ($firstExit -eq 0 -and $first -match 'mode: greenfield') "the first install failed (exit $firstExit): $first"
        Assert ($first -notmatch 'CANT-VERIFY') "the first install reported CANT-VERIFY for a bracketed target: $first"
        Assert ($updateExit -eq 0 -and $update -match 'mode: update') "the update failed (exit $updateExit): $update"
        Assert ($update -notmatch 'CANT-VERIFY|sync-agent-files') "the update reported CANT-VERIFY or the absent retired path for a bracketed target: $update"
    } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}

$legacyV083RetiredPaths = @(
    '.claude/hooks/audit-trail.sh',
    '.claude/hooks/boy-scout-check.sh',
    '.claude/hooks/guard.sh',
    '.claude/hooks/post-write.sh',
    '.claude/hooks/route-prompt.sh',
    '.claude/hooks/session-start.sh',
    'scripts/build-architecture-html.sh',
    'scripts/ci/bitbucket-pipelines.example.yml',
    'scripts/docs-sync-check.sh',
    'scripts/framework-doctor.sh',
    'scripts/hazard-check.sh',
    'scripts/metrics.sh',
    'scripts/setup-git-hooks.ps1',
    'scripts/setup-git-hooks.sh',
    'scripts/template-checks.sh',
    'scripts/test-weakening-scan.sh',
    'scripts/warehouse-map-check.sh',
    'scripts/wiki-check.sh'
)
It 'later updates report and preserve every v0.83 retired executable or sample residue' {
    Assert ($legacyV083RetiredPaths.Count -eq 18) 'retired residue fixture cardinality changed'
    $t = Join-Path ([IO.Path]::GetTempPath()) ('retired-residue-' + [guid]::NewGuid())
    try {
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "greenfield calibration failed: $first"
        $sentinels = @{}
        foreach ($relative in $legacyV083RetiredPaths) {
            $path = Join-Path $t $relative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
            $bytes = [Text.UTF8Encoding]::new($false).GetBytes("RETIRED RESIDUE $relative`n")
            [IO.File]::WriteAllBytes($path, $bytes)
            $sentinels[$relative] = $bytes
        }
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "later update failed: $out"
        foreach ($relative in $legacyV083RetiredPaths) {
            $path = Join-Path $t $relative
            Assert (Test-B194BytesEqual $sentinels[$relative] ([IO.File]::ReadAllBytes($path))) "later update changed retired residue $relative"
            Assert ($out -match [regex]::Escape("'$relative'")) "later update made retired residue invisible: $relative"
        }
        # 'generator' joined this set when the architecture viewer retired: build-architecture-html.sh
        # is one of the 18 planted paths and now gets a message naming its canonical Markdown
        # replacement instead of the generic one. The >= 18 floor is unchanged -- every planted
        # residue must still be diagnosed.
        Assert (@([regex]::Matches($out, "CANT-VERIFY: retained retired (?:framework path|sample|Git-hook helper|generator) '")).Count -ge 18) 'retired residue diagnostics were unexpectedly empty or incomplete'
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'wrong-case previous ownership cannot authorize canonical retirement deletion' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('retired-wrong-case-' + [guid]::NewGuid())
    try {
        New-Item -ItemType Directory -Force -Path (Join-Path $t '.claude') | Out-Null
        New-Item -ItemType Directory -Force -Path (Join-Path $t 'scripts') | Out-Null
        [IO.File]::WriteAllText((Join-Path $t '.claude/framework-version.json'), '{"version":"0.82.0"}', [Text.UTF8Encoding]::new($false))
        $manifestBytes = Get-GitBlobBytes -Spec 'v0.82.0:dist/dotnet/framework-ownership.json'
        Assert ($manifestBytes.Count -gt 0) 'the v0.82.0 ownership manifest fixture is empty'
        $manifest = [Text.UTF8Encoding]::new($false, $true).GetString($manifestBytes)
        $anchor = '"path": "scripts/wiki-check.sh"'
        Assert ([regex]::Matches($manifest, [regex]::Escape($anchor)).Count -eq 1) 'historical manifest lacks the one canonical retirement entry'
        $manifest = $manifest.Replace($anchor, '"path": "Scripts/Wiki-Check.sh"')
        [IO.File]::WriteAllText((Join-Path $t 'framework-ownership.json'), $manifest, [Text.UTF8Encoding]::new($false))
        $canonical = Join-Path $t 'scripts/wiki-check.sh'
        $historicalBytes = Get-GitBlobBytes -Spec 'v0.82.0:dist/dotnet/scripts/wiki-check.sh'
        Assert ($historicalBytes.Count -gt 0) 'historical retirement blob fixture is empty'
        [IO.File]::WriteAllBytes($canonical, $historicalBytes)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "wrong-case retirement update failed: $out"
        Assert (Test-Path -LiteralPath $canonical -PathType Leaf) 'wrong-case previous manifest authorized canonical deletion'
        Assert (Test-B194BytesEqual $historicalBytes ([IO.File]::ReadAllBytes($canonical))) 'wrong-case retirement changed canonical bytes'
        Assert ($out -notmatch '(?m)^PLAN delete scripts/wiki-check\.sh\r?$') "wrong-case entry entered the retirement delete plan: $out"
        Assert ($out -match "CANT-VERIFY: retained retired framework path 'scripts/wiki-check\.sh'") "preserved canonical residue was not diagnosed: $out"
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

# --- B-239: architecture viewer retirement -------------------------------------------------------
# Two different mechanisms, deliberately: docs/architecture.html is an ORDINARY overwrite (ledger
# deletion is hash-gated and would preserve exactly the consumer-regenerated pages that carry the
# exposure), while the generator is a LEDGER retirement. These are kept separate from the v0.83
# residue fixture above, whose 18-path cardinality contract is about a different release.

It 'update replaces the retired architecture view and preserves the protected Markdown' {
    $t = Join-Path ([IO.Path]::GetTempPath()) ('arch-retire-replace-' + [guid]::NewGuid())
    try {
        New-Item -ItemType Directory -Force -Path $t | Out-Null
        $first = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "greenfield calibration failed: $first"
        $legacyPage = Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/docs/architecture.html'
        Assert ($legacyPage.Count -gt 0) 'legacy architecture page fixture is empty'
        [IO.File]::WriteAllBytes((Join-Path $t 'docs/architecture.html'), $legacyPage)
        $markdownPath = Join-Path $t 'docs/ARCHITECTURE.md'
        [IO.File]::WriteAllText($markdownPath, "# Consumer architecture`n`nlocally edited`n", [Text.UTF8Encoding]::new($false))
        $markdownBefore = [IO.File]::ReadAllBytes($markdownPath)
        $out = Invoke-Installer -Dist 'dotnet' -Target $t
        Assert ($LASTEXITCODE -eq 0) "retirement update failed: $out"
        Assert ($out -match '(?m)^PLAN replace docs/architecture\.html\r?$') "the retired view was not classified as an ordinary replacement: $out"
        $shipped = [IO.File]::ReadAllBytes((Join-Path $repoRoot 'dist/dotnet/docs/architecture.html'))
        Assert (Test-B194BytesEqual $shipped ([IO.File]::ReadAllBytes((Join-Path $t 'docs/architecture.html')))) 'installed architecture page is not the shipped inert page'
        Assert (Test-B194BytesEqual $markdownBefore ([IO.File]::ReadAllBytes($markdownPath))) 'update modified the protected architecture Markdown'
    } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'a known retired generator is deleted and a consumer-modified one is preserved and diagnosed' {
    foreach ($modified in @($false, $true)) {
        $label = if ($modified) { 'modified' } else { 'known' }
        $t = Join-Path ([IO.Path]::GetTempPath()) ("arch-retire-gen-$label-" + [guid]::NewGuid())
        try {
            New-ArchGeneratorTarget -Target $t
            $manifestBytes = Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/framework-ownership.json'
            Assert ($manifestBytes.Count -gt 0) 'the v0.86.7 ownership manifest fixture is empty'
            [IO.File]::WriteAllBytes((Join-Path $t 'framework-ownership.json'), $manifestBytes)
            $generator = Join-Path $t 'scripts/build-architecture-html.ps1'
            $bytes = Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/scripts/build-architecture-html.ps1'
            Assert ($bytes.Count -gt 0) 'historical generator fixture is empty'
            if ($modified) { $bytes = $bytes + [Text.UTF8Encoding]::new($false).GetBytes("# locally edited`n") }
            [IO.File]::WriteAllBytes($generator, $bytes)
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -eq 0) "$label generator update failed: $out"
            if ($modified) {
                Assert (Test-Path -LiteralPath $generator -PathType Leaf) 'a consumer-modified generator was deleted'
                Assert (Test-B194BytesEqual $bytes ([IO.File]::ReadAllBytes($generator))) 'a preserved generator changed bytes'
                Assert ($out -match "CANT-VERIFY: retired path 'scripts/build-architecture-html\.ps1' has consumer-modified or unknown content") "modified generator was not diagnosed: $out"
            } else {
                Assert (-not (Test-Path -LiteralPath $generator)) 'a known retired generator survived the update'
                Assert ($out -match '(?m)^PLAN delete scripts/build-architecture-html\.ps1\r?$') "known generator deletion was not planned: $out"
            }
        } finally { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

It 'B-308 a retired file another program holds open stops the update unchanged, and a plain re-run finishes it' {
    foreach ($useGit in @($false, $true)) {
        $label = if ($useGit) { 'git' } else { 'plain' }
        $t = Join-Path ([IO.Path]::GetTempPath()) ("b308-$label-" + [guid]::NewGuid())
        $handle = $null
        try {
            # The unguarded delete threw a raw error (exit 1). The held file sorts second, so the first is
            # already deleted when the stop comes; putting it back keeps a Git target clean, which a plain
            # re-run needs, and the old ownership manifest keeps the authority to delete.
            New-ArchGeneratorTarget -Target $t
            [IO.File]::WriteAllBytes((Join-Path $t 'framework-ownership.json'), (Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/framework-ownership.json'))
            $first = Join-Path $t '.claude/commands/impact.md'
            $held = Join-Path $t 'scripts/build-architecture-html.ps1'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $first) | Out-Null
            $firstBytes = Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/.claude/commands/impact.md'
            [IO.File]::WriteAllBytes($first, $firstBytes)
            [IO.File]::WriteAllBytes($held, (Get-GitBlobBytes -Spec 'v0.86.7:dist/dotnet/scripts/build-architecture-html.ps1'))
            if ($useGit) {
                & git -C $t init -q
                & git -C $t add -A
                & git -C $t -c user.name=tests -c user.email=tests@example.invalid commit -qm 'v0.86.7 install'
            }
            $manifestBefore = [IO.File]::ReadAllBytes((Join-Path $t 'framework-ownership.json'))
            # Another program reading the file without sharing delete, as an editor or a scanner does.
            $handle = [IO.File]::Open($held, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            $out = Invoke-Installer -Dist 'dotnet' -Target $t
            $flat = $out -replace '\s+', ' '
            Assert ($LASTEXITCODE -eq 3) "${label}: a held retired file did not stop the update with exit 3 (exit $LASTEXITCODE): $out"
            Assert ($flat -match "Could not delete retired framework file 'scripts/build-architecture-html\.ps1'") "${label}: the stop did not name the held file: $out"
            Assert ($flat -match 'was put back with its original content') "${label}: the stop did not say the deleted file was put back: $out"
            Assert ($flat -notmatch 'retired: \.claude/commands/impact\.md') "${label}: the stop reported a put-back file as retired: $out"
            Assert ((Test-Path -LiteralPath $first) -and (Test-B194BytesEqual $firstBytes ([IO.File]::ReadAllBytes($first)))) "${label}: the retired file deleted before the stop was not put back: $out"
            Assert ([IO.File]::ReadAllText((Join-Path $t '.claude/framework-version.json')) -match '0\.86\.7') "${label}: the stamp was replaced before the update finished: $out"
            Assert (Test-B194BytesEqual $manifestBefore ([IO.File]::ReadAllBytes((Join-Path $t 'framework-ownership.json')))) "${label}: the ownership manifest was replaced before the update finished: $out"
            if ($useGit) {
                $status = @(& git -C $t status --porcelain)
                Assert ($status.Count -eq 0) "git: the stop left the tree dirty, so a plain re-run would refuse: $($status -join '; ')"
            }
            $handle.Dispose(); $handle = $null
            $rerun = Invoke-Installer -Dist 'dotnet' -Target $t
            Assert ($LASTEXITCODE -eq 0 -and -not (Test-Path -LiteralPath $held) -and -not (Test-Path -LiteralPath $first)) "${label}: a plain re-run did not finish the update (exit $LASTEXITCODE): $rerun"
        } finally {
            if ($handle) { $handle.Dispose() }
            Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

exit (Write-TestSummary 'UpdateDelivery.Tests')
