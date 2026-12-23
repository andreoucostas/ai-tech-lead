# Security-review minimisation contract. Synthetic sentinels are deliberately segmented and fake.
if (-not (Get-Command Reset-Tests -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$register = [IO.File]::ReadAllText((Join-Path $root 'SECURITY_FINDINGS.md'))
$command = [IO.File]::ReadAllText((Join-Path $root '.claude\commands\security-gate.md'))
$auditor = [IO.File]::ReadAllText((Join-Path $root '.claude\agents\security-auditor.md'))
$copilotAgent = [IO.File]::ReadAllText((Join-Path $root '.github\agents\security-auditor.agent.md'))
$copilotSkill = [IO.File]::ReadAllText((Join-Path $root '.agents\skills\security-gate\SKILL.md'))
$checklist = [IO.File]::ReadAllText((Join-Path $root 'docs\upgrade-checklist.md'))
# The commands wrap prose across lines; assert on the flattened text so a re-wrap cannot redden a case.
$flat = $command -replace '\s+', ' '
$flatAgent = $copilotAgent -replace '\s+', ' '
$flatSkill = $copilotSkill -replace '\s+', ' '

function Find-UnsafeHistoricalSentinel([string]$Markdown) {
    return $Markdown -match 'SENTINEL[_-](FAKE[_-])?(ACCOUNT|HOST|HOME|SECRET|TRANSCRIPT|DERIVATIVE)'
}

Reset-Tests

It 'register minimises active, accepted-risk, resolved, and archived history' {
    foreach ($required in @(
        'Affected area (redacted when sensitive)', 'Repository-safe summary',
        'Owner role/team (optional)', 'Internal reference (optional)',
        'Accepted risks', 'same minimisation rules as the active table',
        'Resolved findings', 'docs/security-archive.md', 'never ingest and restate legacy rows automatically'
    )) { Assert ($register.Contains($required)) "register missing: $required" }
    Assert ($register -notmatch '\| File:line \| Description \|') 'legacy findings header remains'
}

It 'historical-table sentinel grader is proven red then green with benign near-matches' {
    $unsafe = $register + "`n| X | High | SENTINEL_FAKE_ACCOUNT | SENTINEL_FAKE_TRANSCRIPT |`n"
    Assert (Find-UnsafeHistoricalSentinel $unsafe) 'planted unsafe historical row did not redden grader'
    $benign = $register + "`n| X | High | src/security/CertificateLoader.cs | Replace expired certificate; checksum verified |`n"
    Assert (-not (Find-UnsafeHistoricalSentinel $benign)) 'benign repository location/checksum was over-redacted'
}

It 'Claude auditor withholds secret material, masked fragments, and secret-derived fingerprints' {
    foreach ($required in @('partial or masked secret fragments', 'secret-derived fingerprints',
        'does not suppress certificate or package checksums', 'Restricted human handling required')) {
        Assert ($auditor.Contains($required)) "auditor missing: $required"
    }
}

It 'Copilot agent and skill carry their own compact no-echo rule' {
    foreach ($required in @('partial or masked', 'secret-derived fingerprints', 'certificate or package')) {
        Assert ($copilotAgent.Contains($required)) "Copilot agent missing: $required"
    }
    Assert ($copilotSkill -match 'do not echo protected incident detail') 'Copilot skill no-echo rule missing'
    Assert ($copilotSkill -match 'restricted human handling') 'Copilot skill restricted-handling response missing'
}

It 'credential response and legacy-register paths are non-durable and fail closed' {
    foreach ($required in @('do not echo protected incident detail', 'minimum immediate action class',
        'do not modify the register', 'human with incident authority', 'Never ingest or restate legacy')) {
        Assert ($command.Contains($required)) "command missing: $required"
    }
    Assert ($command -match 'make no automatic Git mutation') 'credential no-mutation rule missing'
}

It 'every stack appends only minimised, ordinary repository-safe findings, and none says it does not append' {
    foreach ($surface in @(@('command', $command), @('Copilot skill', $copilotSkill), @('Copilot agent', $copilotAgent))) {
        Assert (($surface[1] -replace '\s+', ' ') -notmatch '(?i)\b(?:does|do) not append(?: any)? findings') "$($surface[0]) still says it does not append findings"
    }
    Assert ($flat -match 'Step 6 \S+ Update SECURITY_FINDINGS\.md') 'Step 6 (append to the register) missing'
    Assert ($flat -match 'ordinary repository-safe finding rated `critical` or `high`') 'safe append rule missing'
    Assert ($flat -match 'Never paste auditor/chat/tool output') 'raw-output paste prohibition missing'
}

It 'an ordinary finding gets its repository-relative file:line unless the path or summary would itself name a protected class' {
    Assert ($flat.Contains('the verdict table names the repository-relative `file:line`')) 'locator floor sentence missing'
    Assert (-not $flat.Contains('only when both the locator and target are safe')) 'opt-in locator sentence remains'
    Assert ($flat.Contains('Redact only when that path')) 'redact-only-when rule missing'
    Assert ($flat.Contains('`redacted (<class>)`')) 'redacted (<class>) marker missing'
    Assert ($flat.Contains('stayed in this chat with the person who ran the gate')) 'redacted-detail pointer missing'
}

It 'the register row names the path without a line, the symbol when ambiguous, and one defect-and-fix sentence' {
    foreach ($required in @('the repository-relative path with no line number',
        'the symbol, route or type when the path alone is ambiguous',
        'one sentence saying the defect class and the fix class')) {
        Assert ($flat.Contains($required)) "register row rule missing: $required"
    }
}

It 'row IDs are SF-<n>, one above the highest SF- in the register or its archive, so a resolved ID is never reused' {
    foreach ($required in @('Read `SECURITY_FINDINGS.md` before appending', '`ID` is `SF-<n>`',
        'one above the highest `SF-` number anywhere in that file or in `docs/security-archive.md`',
        'a resolved or archived row keeps its ID', '`SF-1` when neither holds one')) {
        Assert ($flat.Contains($required)) "ID rule missing: $required"
    }
    Assert (-not $flat.Contains('one above the highest `SF-` number in that table')) 'active-table-only ID rule remains'
}

It 'the verdict ends with a Recorded line naming the rows written or the one reason none was' {
    Assert ($flat -match 'Recorded: SF-\d+(?:, SF-\d+)* in SECURITY_FINDINGS\.md') 'Recorded: SF-n line example missing'
    Assert ($flat.Contains('`Recorded: none (<reason>)`')) 'Recorded: none (<reason>) form missing'
    foreach ($reason in @('`APPROVE`', '`severity below high`', '`credential finding`', '`duplicate of SF-<n>`', '`legacy schema`')) {
        Assert ($flat.Contains($reason)) "Recorded reason missing: $reason"
    }
    Assert ($flat.Contains('`; not recorded (<reason>)` per finding without one')) 'mixed-outcome Recorded form missing'
}

It 'a legacy register is refused with a pointer to a migration that gives the register''s own findings header' {
    Assert ($flat.Contains('under "Migrations from older installs" in docs/upgrade-checklist.md')) 'legacy refusal names no migration'
    Assert ($flat.Contains('re-run /security-gate on this change to record the finding')) 'legacy refusal does not say how to record the finding'
    Assert ($checklist.Contains('**`SECURITY_FINDINGS.md` has a `File:line` or `Description` column.**')) 'checklist has no legacy-register migration'
    Assert ($checklist.Contains('`Recorded: none (legacy schema)`')) 'checklist migration does not name the gate line that sends a team to it'
    $registerLines = $register -split '\r?\n'
    $at = [Array]::FindIndex($registerLines, [Predicate[string]]{ param($l) $l.StartsWith('| ID | Severity | Category | Affected area') })
    Assert ($at -ge 0) 'register findings header not found'
    $checklistLines = @($checklist -split '\r?\n' | ForEach-Object { $_.Trim() })
    foreach ($line in $registerLines[$at], $registerLines[$at + 1]) {
        Assert ($checklistLines -contains $line.Trim()) "checklist migration lacks the register's line: $line"
    }
}

It 'the Copilot auditor tells the agent that only /security-gate writes the register, once' {
    Assert ($flatAgent.Contains('may be synthesised into')) 'Copilot agent findings-note missing'
    Assert ($flatAgent.Contains('by `/security-gate`, never by you')) 'Copilot agent findings-note drifted'
    $count = ([regex]::Matches($copilotAgent, 'never by you')).Count
    Assert ($count -eq 1) "Copilot agent findings-note appears $count times (expected exactly one)"
}

It 'every reviewer wrapper declares the same read, search, execute tool list and no reviewer text says read-only' {
    $toolLine = 'tools: ["read", "search", "execute"]'
    $names = 'code-hygiene', 'done-check', 'security-auditor', 'test-critic'
    foreach ($n in $names) {
        $wrapper = [IO.File]::ReadAllText((Join-Path $root ".github\agents\$n.agent.md"))
        $front = ($wrapper -split '\r?\n---\r?\n', 3)[0] -split '\r?\n'
        $hits = @($front | Where-Object { $_ -ceq $toolLine }).Count
        Assert ($hits -eq 1) "$n wrapper frontmatter has $hits lines equal to: $toolLine (expected exactly one)"
        Assert ((@($front | Where-Object { $_ -match '^tools:' }).Count) -eq 1) "$n wrapper declares more than one tools: line"
    }
    $files = @($names | ForEach-Object { Join-Path $root ".github\agents\$_.agent.md" }) +
        @($names | ForEach-Object { Join-Path $root ".claude\agents\$_.md" } | Where-Object { Test-Path $_ })
    foreach ($f in $files) {
        $desc = @([IO.File]::ReadAllText($f) -split '\r?\n' | Where-Object { $_ -match '^description:' })
        foreach ($d in $desc) {
            Assert ($d -notmatch '(?i)read-only|does not modify files') "$([IO.Path]::GetFileName($f)) description still calls the reviewer read-only"
        }
    }
    $review = [IO.File]::ReadAllText((Join-Path $root '.claude\commands\review.md')) -split '\r?\n' | Where-Object { $_ -match '^description:' }
    Assert ("$review" -notmatch '(?i)read-only') 'review command description still says read-only auditors'
    $skill = [IO.File]::ReadAllText((Join-Path $root '.agents\skills\review\SKILL.md')) -split '\r?\n' | Where-Object { $_ -match '^description:' }
    Assert ("$skill" -notmatch '(?i)read-only') 'review skill description still says read-only auditors'
    $slide = Join-Path $root 'presentation\framework-technical.html'
    if (Test-Path $slide) {
        Assert (-not ([IO.File]::ReadAllText($slide) -match 'structured read-only pass')) 'framework-technical slide still calls /review a read-only pass'
    }
}

It 'review dispatches consolidated code-hygiene with repo-root Copilot wrapper and cross-family fast-tier rule' {
    $reviewText = [IO.File]::ReadAllText((Join-Path $root '.claude\commands\review.md'))
    Assert ($reviewText -match '`code-hygiene`') 'review.md does not dispatch consolidated code-hygiene'
    foreach ($retired in 'convention-check', 'solid-check', 'debt-radar', 'bloat-radar') {
        Assert (-not (Test-Path -LiteralPath (Join-Path $root ".claude\agents\$retired.md"))) "retired agent still present: .claude/agents/$retired.md"
        Assert (-not (Test-Path -LiteralPath (Join-Path $root ".github\agents\$retired.agent.md"))) "retired wrapper still present: .github/agents/$retired.agent.md"
        Assert ($reviewText -notmatch "\b$retired\b") "review.md still names retired agent $retired"
    }
    $wrapper = [IO.File]::ReadAllText((Join-Path $root '.github\agents\code-hygiene.agent.md'))
    Assert ($wrapper -match "under this repository's root") 'code-hygiene.agent.md omits repo-root anchor'
    Assert ($reviewText -match '\*flash\*' -and $reviewText -match '\*mini\*') 'review.md omits cross-family fast-tier model guidance'
}

It 'verdict thresholds are exhaustive and accepted risk cannot override critical or high' {
    Assert ($flat.Contains('### Verdict: APPROVE | REQUEST CHANGES | BLOCK | CANNOT EXAMINE')) 'CANNOT EXAMINE is missing from the verdict output'
    foreach ($required in @(
        'apply in this order; accepted risk never overrides `critical` or `high`',
        'any `medium` finding without explicit acceptance from the developer or authorised owner',
        'whether or not it shares the change''s blast radius',
        'only when no finding is `critical`, `high`, or unaccepted `medium`',
        'every remaining finding is `low` or a `medium` with explicit acceptance from the developer or authorised owner and an accepted-risk rationale'
    )) { Assert ($flat.Contains($required)) "exhaustive verdict rule missing: $required" }
}

It 'critical and high verdict thresholds have line-local mutation controls' {
    $block = [regex]::Match($command, '(?m)^- `BLOCK`: (.+)$')
    $request = [regex]::Match($command, '(?m)^- `REQUEST CHANGES`: (.+)$')
    Assert ($block.Success -and $block.Groups[1].Value.Contains('any `critical` finding')) 'BLOCK no longer operatively blocks any critical finding'
    Assert ($request.Success -and $request.Groups[1].Value.Contains('any `high` finding')) 'REQUEST CHANGES no longer operatively covers any high finding'
    $ordered = @('- `CANNOT EXAMINE`:', '- `BLOCK`:', '- `REQUEST CHANGES`:', '- `APPROVE`:') |
        ForEach-Object { $command.IndexOf($_, [StringComparison]::Ordinal) }
    Assert ($ordered[0] -ge 0 -and $ordered[0] -lt $ordered[1] -and $ordered[1] -lt $ordered[2] -and $ordered[2] -lt $ordered[3]) "verdict thresholds are missing or out of order: $ordered"

    $hasOperativeCriticalAndHigh = {
        param([string]$Text)
        $blockLine = [regex]::Match($Text, '(?m)^- `BLOCK`: (.+)$')
        $requestLine = [regex]::Match($Text, '(?m)^- `REQUEST CHANGES`: (.+)$')
        return ($blockLine.Success -and $blockLine.Groups[1].Value.Contains('any `critical` finding') -and
            $requestLine.Success -and $requestLine.Groups[1].Value.Contains('any `high` finding'))
    }
    Assert (& $hasOperativeCriticalAndHigh $command) 'the line-local threshold detector rejected the intact policy'
    $withoutCritical = [regex]::Replace($command, '(?m)^- `BLOCK`: .+$', '- `BLOCK`: no finding is blocked by this gate')
    $withoutHigh = [regex]::Replace($command, '(?m)^(- `REQUEST CHANGES`: )any `high` finding(?: \([^)]*\))?, or ', '$1')
    Assert ($withoutCritical -cne $command) 'the critical-removal control did not mutate the command'
    Assert ($withoutHigh -cne $command) 'the high-removal control did not mutate the command'
    Assert (-not (& $hasOperativeCriticalAndHigh $withoutCritical)) 'removing the operative critical rule was not rejected'
    Assert (-not (& $hasOperativeCriticalAndHigh $withoutHigh)) 'removing the operative high rule was not rejected'
}

It 'auditor failure is terminal CANNOT EXAMINE on the command and Copilot skill' {
    foreach ($required in @(
        'Auditor error, timeout, non-return, or missing, malformed, or unusable output is `CANNOT EXAMINE`, not an approval; stop.',
        'If the verdict is `CANNOT EXAMINE`, do not modify `SECURITY_FINDINGS.md`.',
        '`legacy schema`, `CANNOT EXAMINE`'
    )) { Assert ($flat.Contains($required)) "terminal auditor-failure rule missing: $required" }
    foreach ($required in @(
        'invoke it sequentially if subagents are unavailable',
        'error, timeout, non-return, or unusable output is `CANNOT EXAMINE`',
        'APPROVE / REQUEST CHANGES / BLOCK / CANNOT EXAMINE'
    )) { Assert ($flatSkill.Contains($required)) "Copilot skill terminal-failure rule missing: $required" }
    Assert ($flatSkill -notmatch 'run its applicable checklist directly') 'Copilot skill still substitutes a direct checklist for the required auditor'
}

It 'accepted risk requires the developer or authorised owner, not an auditor or agent rationale' {
    foreach ($required in @(
        'from the developer or authorised owner',
        'An auditor- or agent-authored rationale is a recommendation, not acceptance',
        'the Action column names the authorised owner and the explicit acceptance'
    )) { Assert ($flat.Contains($required)) "owner-acceptance rule missing: $required" }
}

It 'rationale without owner acceptance is unaccepted and requests changes' {
    $request = [regex]::Match($command, '(?m)^- `REQUEST CHANGES`: (.+)$')
    $approve = [regex]::Match($command, '(?m)^- `APPROVE`: (.+)$')
    Assert ($request.Success -and $approve.Success) 'REQUEST CHANGES or APPROVE threshold line is missing'
    Assert ($request.Groups[1].Value.Contains('any `medium` finding without explicit acceptance from the developer or authorised owner')) "REQUEST CHANGES still keys on rationale instead of acceptance: $($request.Groups[1].Value)"
    Assert ($approve.Groups[1].Value.Contains('with explicit acceptance from the developer or authorised owner and an accepted-risk rationale')) "APPROVE does not require both acceptance and rationale: $($approve.Groups[1].Value)"
    Assert ($flat.Contains('without the developer or authorised owner''s explicit acceptance, the finding is unaccepted')) 'rationale without acceptance is not defined as unaccepted'
}

It 'acceptance without rationale also requests changes' {
    $request = [regex]::Match($command, '(?m)^- `REQUEST CHANGES`: (.+)$')
    Assert ($request.Success) 'REQUEST CHANGES threshold line is missing'
    Assert ($request.Groups[1].Value.Contains('or without an accepted-risk rationale')) "REQUEST CHANGES does not cover acceptance without rationale: $($request.Groups[1].Value)"
    Assert ($flat.Contains('Acceptance without an accepted-risk rationale also leaves the finding unaccepted for this gate.')) 'acceptance without rationale is not defined as unaccepted'
}

It 'auditor no-files-in-scope reply remains valid beside the structured findings table rule' {
    Assert ($flat.Contains('Wait for the structured findings table (or `No files in scope.` when no profile files apply)')) 'Step 1 does not allow the documented No files in scope auditor reply'
    Assert ($auditor.Contains('If no files are in scope, reply: `No files in scope.`')) 'auditor No files in scope contract changed'
}

exit (Write-TestSummary 'SecurityReviewContract.Tests')
