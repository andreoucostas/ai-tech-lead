# Update-delivery cases for B-573/B-595 old seed lines, stale-reference scan, .github/skills, kept count, B-572 S3,
# package-version table retirement, and always-loaded slimming.
# Split across UpdateDelivery.Tests.ps1..UpdateDelivery7.Tests.ps1 so CI shards run in parallel (B-510, B-612);
# each dot-sources _UpdateDelivery.ps1 for shared fixtures and helpers. Does NOT ship.
. (Join-Path $PSScriptRoot '_UpdateDelivery.ps1')

Reset-Tests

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
$oslSecTeam = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/SECURITY_FINDINGS.md')).Replace($oslPlaceholder, $oslTeamRow)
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
    $fcText = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/FRAMEWORK-CONTEXT.md')).Replace("$fcOld`n", "$fcOld`n$fcTeamLine`n")
    $fcNewLines = [IO.File]::ReadAllText((Join-Path $repoRoot 'dist/dotnet/FRAMEWORK-CONTEXT.md'), $copilotUtf8).Split([char]10)
    $fcOldMaint = (@($fcText.Split([char]10) | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $fcNewMaint = (@($fcNewLines | Where-Object { $_ -cmatch '^> \*\*Maintenance\*\*: ' })[0]).TrimEnd([char]13)
    $fcOldVer = (@($fcText.Split([char]10) | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $fcNewVer = (@($fcNewLines | Where-Object { $_ -cmatch '^> \*\*Versioning caveat\*\*: ' })[0]).TrimEnd([char]13)
    $adText = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/docs/architecture-decisions.md')).Replace("$adOld`n", "$adOld`n$adTeamLine`n")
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
    $text = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.1:dist/dotnet/docs/wiki/INDEX.md')) + "`n$wikiEntry`n"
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
    $text = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/SECURITY_FINDINGS.md')).Replace("$oslPlaceholder`n", "$oslPlaceholder`n$oslTeamRow`n")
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
$oslAdTeam = $copilotUtf8.GetBytes($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/docs/architecture-decisions.md')) + "`n## ADR-001: Team decision`n`nWe keep one ADR log.`n")
$oslV085Stamp = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/.claude/framework-version.json'))
& {
    $files = @{ 'FRAMEWORK-CONTEXT.md' = $oslFcTeam; 'docs/architecture-decisions.md' = $oslAdTeam; 'SECURITY_FINDINGS.md' = $copilotUtf8.GetBytes($oslSecTeam) }
    $t = New-ScanConsumer -Agents $copilotUtf8.GetBytes("# Acme`n`n## Conventions`n`nTeam text.`n") -Claude (Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/CLAUDE.md') -Stamp $oslV085Stamp -Files $files -Git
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
        $claude = $copilotUtf8.GetBytes($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/CLAUDE.md')) + "`n$($oslMention.Line)`n")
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
        $claudeText = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/CLAUDE.md')) + "`n$($oslSplit.Line)`n"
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
    $t = New-ScanConsumer -Agents (Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/AGENTS.md') -Claude (Get-GitBlobBytes -Spec 'v0.85.0:dist/dotnet/CLAUDE.md') -Stamp $oslV085Stamp -Files $files -Git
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
$cdOldDefaults = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.26.0:dist/dotnet/docs/defaults.md')) -split '\r?\n'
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
    $claude = $copilotUtf8.GetString((Get-GitBlobBytes -Spec "${Tag}:dist/angular/CLAUDE.md"))
    if ($Edit) { $claude = & $Edit $claude }
    $t = New-StampConsumer -Agents (Get-GitBlobBytes -Spec "${Tag}:dist/angular/AGENTS.md") -Claude $copilotUtf8.GetBytes($claude) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec "${Tag}:dist/angular/.claude/framework-version.json"))) -Git
    try {
        $o = Invoke-Installer -Dist 'angular' -Target $t
        return [pscustomobject]@{ Exit = $LASTEXITCODE; Out = $o; Claude = $claude; Agents = $copilotUtf8.GetString([IO.File]::ReadAllBytes((Join-Path $t 'AGENTS.md'))) }
    } finally { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
}
& {
    $approve = '`/bootstrap` drafts a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times; add its line here once the team approves the draft.'
    $t = New-StampConsumer -Agents (Get-GitBlobBytes -Spec 'v0.99.2:dist/angular/AGENTS.md') -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v0.99.2:dist/angular/.claude/framework-version.json'))) -Git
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
    $claude = $copilotUtf8.GetString((Get-GitBlobBytes -Spec "${Tag}:dist/angular/CLAUDE.md")) + $Append
    $t = New-ScanConsumer -Agents (Get-GitBlobBytes -Spec "${Tag}:dist/angular/AGENTS.md") -Claude $copilotUtf8.GetBytes($claude) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec "${Tag}:dist/angular/.claude/framework-version.json"))) -Files $Files -Git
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
    $released = Get-GitBlobBytes -Spec 'v0.76.0:dist/dotnet/.github/copilot-instructions.md'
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
    $released = Get-GitBlobBytes -Spec 'v0.76.0:dist/dotnet/.github/copilot-instructions.md'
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
    $v110Text = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.1.0:dist/dotnet/FRAMEWORK-CONTEXT.md'))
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
    $v110Agents = $copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $teamRule = '- Use explicit UTC timestamps for all audit records (team convention).'
    $seeded = $v110Agents.Replace('_Not yet populated.', "$teamRule`n`n_Not yet populated.")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($seeded) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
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
    $v104Agents = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.4:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($v104Agents) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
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
    $v110Agents = $copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $oldBoot = '`/bootstrap` writes a project skill under `.claude/skills/`, the shared canonical location for Claude Code and supported GitHub Copilot skill surfaces, for an operation this repository repeats at least three times, and adds its line here. Asked to remove one, delete its folder and its line here and add `## Declined recipe: <skill name>` to `LEARNINGS.md`, so it is not written again.'
    $teamHang = 'Our team stores skill drafts in docs/skill-notes before enabling them.'
    $seeded = $v110Agents.Replace("$oldBoot`n", "$oldBoot`n$teamHang`n")
    $t = New-StampConsumer -Agents $copilotUtf8.GetBytes($seeded) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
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
    $v104Agents = $copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.4:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $l1 = 'Skills are a delivery-profile superset, not evidence that they apply. Use only when repository'
    $l2 = 'evidence satisfies the gate:'
    $teamBelow = 'Our team requires tech-lead sign-off before enabling any new skill gate.'
    $seededBelow = $v104Agents.Replace("$l1`n$l2`n", "$l1`n$l2`n$teamBelow`n")
    $t1 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededBelow) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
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
    $t2 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededAbove) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec 'v1.0.4:dist/dotnet/.claude/framework-version.json'))) -Git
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

    $v110Agents = $copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/AGENTS.md')).Replace("`r`n", "`n")
    $oldReg = '**Registers**: [TECH_DEBT.md](./TECH_DEBT.md) tracks delivery debt. [SECURITY_FINDINGS.md](./SECURITY_FINDINGS.md) tracks security findings separately with remediation SLAs (Critical = 7 days, High = 30 days). Do not merge them — audit teams treat these differently. AI-assisted file changes are appended to [.claude/ai-audit.log](./.claude/ai-audit.log) automatically by the PostToolUse hook.'
    $oldPerDev = '> **Per-developer working preferences** (e.g. "skip trailing summaries", "prefer named functions") belong in **Claude Code''s persistent memory**, not in this file. Use phrasings like "remember to do X" during sessions; AGENTS.md is for repo-shared conventions only.'
    $regHang = 'Medium findings carry a 90-day SLA alongside Critical/High above.'
    $perDevHang = '> Exception: team-wide formatting preferences DO belong in this file.'
    $seededC = $v110Agents.Replace("$oldReg`n", "$oldReg`n$regHang`n").Replace("$oldPerDev`n", "$oldPerDev`n$perDevHang`n")
    $t3 = New-StampConsumer -Agents $copilotUtf8.GetBytes($seededC) -Stamp ($copilotUtf8.GetString((Get-GitBlobBytes -Spec '6358c1d2:dist/dotnet/.claude/framework-version.json'))) -Git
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


exit (Write-TestSummary 'UpdateDelivery7.Tests')
