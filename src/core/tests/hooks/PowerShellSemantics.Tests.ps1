# PowerShell behavioral coverage formerly mixed into the cross-shell parity suite.
if (-not (Get-Command Invoke-Hook -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$hooks = (Resolve-Path (Join-Path $PSScriptRoot '..\..\.claude\hooks')).Path

function Invoke-BoyScoutHook {
    param([string]$Path, [string]$Json, [string]$Mode = '')
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Path)
    if ($Mode) { $arguments += @('-Mode', $Mode) }
    Invoke-RawProcess -FileName (Get-PsExe) -Arguments $arguments -Stdin $Json
}

function New-BoyScoutFixture([string]$PowerShellHook) {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('boymode-' + [guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'repo'
    $installedHooks = Join-Path $repo '.claude\hooks'
    New-Item -ItemType Directory -Path $installedHooks -Force | Out-Null
    Copy-Item -LiteralPath $PowerShellHook -Destination (Join-Path $installedHooks 'boy-scout-check.ps1')
    git -C $repo init --quiet
    [IO.File]::WriteAllText(
        (Join-Path $repo 'EfQuery.cs'),
        "using Microsoft.EntityFrameworkCore;`nclass EfQuery { async Task Run(DbSet<string> rows) => await rows.ToListAsync(); }")
    [pscustomobject]@{ Dir = $dir; Repo = $repo; Hooks = $installedHooks }
}

Reset-Tests

# Every shipped PowerShell hook must degrade safely on empty and malformed input. Each runs as a copy in
# a throwaway directory, so no write it makes lands in the framework source tree.
$subjects = @(Get-ChildItem -LiteralPath $hooks -Filter *.ps1 -File | Sort-Object Name)
if ($subjects.Count -eq 0) { throw 'PowerShell hook discovery returned zero subjects' }
$cwd = Join-Path ([IO.Path]::GetTempPath()) ('pshookcwd-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $cwd -Force | Out-Null
Push-Location $cwd
try {
    foreach ($subject in $subjects) {
        It "$($subject.Name) degrades safely on empty and malformed stdin" {
            foreach ($inputText in @('', 'not json {')) {
                $result = Invoke-Hook (Copy-HookInto $subject.FullName $cwd) $inputText
                Assert ($result.Exit -eq 0) "input '$inputText': $($subject.Name) exited $($result.Exit): $($result.Err)"
            }
        }
    }
} finally {
    Pop-Location
    Remove-Item -LiteralPath $cwd -Recurse -Force -ErrorAction SilentlyContinue
}

$boyScout = Join-Path $hooks 'boy-scout-check.ps1'
# The dedup record is named literally: to a non-literal Test-Path a folder name such as 'Dev [App]' is a
# wildcard pattern, the record is never found, and every Stop repeats the same candidates.
It 'boy-scout repeats no unchanged finding set in a repository folder named with brackets' {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('boybracket-' + [guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'Dev [App]'
    try {
        $hook = Copy-HookInto $boyScout $repo
        git -C $repo init --quiet
        [void][IO.Directory]::CreateDirectory((Join-Path $repo 'src\app'))
        foreach ($file in 'Commented.cs', 'src\app\commented.ts') {
            [IO.File]::WriteAllText((Join-Path $repo $file), "// first();`n// second();`nclass Probe {}`n")
        }
        # Started from the folder above: Windows PowerShell 5.1's Start-Process cannot launch from a bracketed location.
        Push-Location -LiteralPath $dir
        try {
            $first = Invoke-BoyScoutHook $hook '{"hook_event_name":"Stop"}'
            $second = Invoke-BoyScoutHook $hook '{"hook_event_name":"Stop"}'
        } finally { Pop-Location }
        Assert ($first.Exit -eq 0 -and $first.Out -match 'commented-out code block') "the first Stop reported no candidate: exit $($first.Exit), stdout '$($first.Out)', stderr '$($first.Err)'"
        Assert ($second.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($second.Out)) "the second Stop repeated an unchanged finding set: '$($second.Out)'"
    } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

It 'boy-scout-check defers cleanup candidates out of functional PRs without imperative inline delete' {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('boydefer-' + [guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'repo'
    try {
        $hook = Copy-HookInto $boyScout $repo
        git -C $repo init --quiet
        foreach ($file in 'Commented.cs', 'commented.ts') {
            [IO.File]::WriteAllText((Join-Path $repo $file), "// var legacyFlag = true;`n// if (legacyFlag) { var c = 0; }`nclass Probe {}`n")
        }
        Push-Location -LiteralPath $dir
        try {
            $scan = Invoke-BoyScoutHook $hook '{}' 'scan'
        } finally { Pop-Location }
        Assert ($scan.Exit -eq 0) "scan exited $($scan.Exit): $($scan.Err)"
        $json = $scan.Out | ConvertFrom-Json
        Assert ($json.additionalContext -match 'deferred candidate') "finding did not label itself deferred candidate: $($json.additionalContext)"
        Assert ($json.additionalContext -match 'stacked cleanup branch') "footer did not route to stacked cleanup branch: $($json.additionalContext)"
        Assert ($json.additionalContext -notmatch '-- delete;') "finding still carries imperative '-- delete;' command: $($json.additionalContext)"
    } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

# On Claude Code a Stop hook's additionalContext, decision or exit 2 makes the agent take another turn, and under
# `claude -p` its reply to the note replaced its own last message (a /review report) as the run's result. The
# candidates go to the developer as systemMessage, the one field here that adds no turn.
It 'boy-scout Claude Stop shows the candidates to the developer and does not continue the turn' {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('boystop-' + [guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'repo'
    try {
        $hook = Copy-HookInto $boyScout $repo
        git -C $repo init --quiet
        foreach ($file in 'Commented.cs', 'commented.ts') {
            [IO.File]::WriteAllText((Join-Path $repo $file), "// first();`n// second();`nclass Probe {}`n")
        }
        Push-Location -LiteralPath $dir
        try {
            $first = Invoke-BoyScoutHook $hook '{"hook_event_name":"Stop","stop_hook_active":false}'
            $second = Invoke-BoyScoutHook $hook '{"hook_event_name":"Stop","stop_hook_active":false}'
        } finally { Pop-Location }
        Assert ($first.Exit -eq 0) "the Stop exited $($first.Exit): $($first.Err)"
        $json = $first.Out | ConvertFrom-Json
        $names = @($json.PSObject.Properties.Name)
        Assert ($names.Count -eq 1 -and $names[0] -ceq 'systemMessage') "the Stop output must hold systemMessage alone, got [$($names -join ', ')]: '$($first.Out)'"
        Assert ($json.systemMessage -match 'commented-out code block') "the developer is not shown the candidate: '$($first.Out)'"
        Assert ($second.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($second.Out)) "the second Stop repeated an unchanged finding set: '$($second.Out)'"
    } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

# A subfolder install (framework in app\ below the git root) keeps its state and queue in its own .claude\.state
# and scans only its own folder; writer and reader agree on the queue path. The outer root's .claude\.state is
# unignored, so a write there leaves the tree dirty and the next installer update refuses it.
It 'boy-scout in a subfolder install keeps state and queue in the install and scans only its folder' {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('boysub-' + [guid]::NewGuid().ToString('N'))
    $outer = Join-Path $dir 'outer'
    $app = Join-Path $outer 'app'
    try {
        $hook = Copy-HookInto $boyScout $app
        git -C $outer init --quiet
        foreach ($file in 'app\src\Commented.cs', 'app\src\commented.ts', 'other\Other.cs', 'other\other.ts') {
            $path = Join-Path $outer $file
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $path))
            [IO.File]::WriteAllText($path, "// first();`n// second();`nclass Probe {}`n")
        }
        Push-Location -LiteralPath $dir
        try {
            $scan = Invoke-BoyScoutHook $hook '{}' 'scan'
            $status = @(git -C $outer status --porcelain --untracked-files=all)
            $deliver = Invoke-BoyScoutHook $hook '{}' 'deliver'
        } finally { Pop-Location }
        Assert ($scan.Exit -eq 0 -and $scan.Out -match 'commented-out code block') "the scan reported no candidate: exit $($scan.Exit), stdout '$($scan.Out)', stderr '$($scan.Err)'"
        Assert (-not (Test-Path -LiteralPath (Join-Path $outer '.claude'))) "state was written at the outer repository root: $(@($status | Where-Object { $_ -match '\.claude/' }) -join '; ')"
        Assert (Test-Path -LiteralPath (Join-Path $app '.claude\.state\last-boy-scout-hash')) 'the dedup record is not in the install''s .claude\.state'
        Assert ($scan.Out -notmatch '(?i)other') "the scan reached another team's folder: '$($scan.Out)'"
        Assert ($deliver.Exit -eq 0 -and $deliver.Out -match 'commented-out code block') "deliver did not find the queue the scan wrote: exit $($deliver.Exit), stdout '$($deliver.Out)'"
        Assert (-not (Test-Path -LiteralPath (Join-Path $app '.claude\.state\boy-scout-queue'))) 'deliver did not consume the queue'
    } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

if (-not (Test-Path -LiteralPath $boyScout) -or -not ((Get-Content -Raw -LiteralPath $boyScout) -match 'read-style EF Core query')) {
    Skip 'boy-scout EF evidence gate' 'distribution does not carry the .NET boy-scout heuristic'
} else {
    $boyCases = @(
        @{ Name = 'Mongo ToListAsync has zero findings'; File = 'MongoQuery.cs'; Content = "using MongoDB.Driver;`nclass MongoQuery { async Task Run(IMongoCollection<string> c) => await c.Find(Builders<string>.Filter.Empty).ToListAsync(); }"; Expected = $false },
        @{ Name = 'EF ToListAsync without AsNoTracking flags'; File = 'EfQuery.cs'; Content = "using Microsoft.EntityFrameworkCore;`nclass EfQuery { async Task Run(DbSet<string> rows) => await rows.ToListAsync(); }"; Expected = $true }
    )
    if ($boyCases.Count -eq 0) { throw 'boy-scout case table is empty' }
    foreach ($case in $boyCases) {
        It "boy-scout scan: $($case.Name)" {
            $dir = Join-Path ([IO.Path]::GetTempPath()) ('boyfix-' + [guid]::NewGuid().ToString('N'))
            $repo = Join-Path $dir 'repo'
            $installedHooks = Join-Path $repo '.claude\hooks'
            New-Item -ItemType Directory -Path $installedHooks -Force | Out-Null
            Copy-Item -LiteralPath $boyScout -Destination (Join-Path $installedHooks 'boy-scout-check.ps1')
            git -C $repo init --quiet
            [IO.File]::WriteAllText((Join-Path $repo $case.File), $case.Content)
            Push-Location $dir
            try {
                $queue = Join-Path $repo '.claude\.state\boy-scout-queue'
                $result = Invoke-BoyScoutHook (Join-Path $installedHooks 'boy-scout-check.ps1') '{}' 'scan'
                $queueExists = Test-Path -LiteralPath $queue
                $deduplicated = Invoke-BoyScoutHook (Join-Path $installedHooks 'boy-scout-check.ps1') '{}' 'scan'
                $hasFinding = $result.Out -match 'read-style EF Core query'
                $emitted = -not [string]::IsNullOrWhiteSpace($result.Out)
                Assert ($result.Exit -eq 0) "scan failed: $($result.Err)"
                Assert ($hasFinding -eq $case.Expected) "finding expected=$($case.Expected), actual=$hasFinding, output='$($result.Out)'"
                Assert ($queueExists -eq $emitted) "queue presence must match emission: emitted=$emitted queue=$queueExists"
                Assert ($result.Out -notmatch 'decision') 'scan output contained forbidden decision property'
                if ($case.Expected) {
                    $json = $result.Out | ConvertFrom-Json
                    Assert ($json.additionalContext -match 'Boy Scout candidates') 'Copilot top-level additionalContext missing'
                    Assert ($json.hookSpecificOutput.hookEventName -eq 'UserPromptSubmit') 'Copilot hook event shape wrong'
                    Assert ([string]::IsNullOrWhiteSpace($deduplicated.Out)) "unchanged finding set was not deduplicated: '$($deduplicated.Out)'"
                }
            } finally { Pop-Location; Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'boy-scout deliver emits queued Copilot context and consumes the queue' {
        $fixture = New-BoyScoutFixture $boyScout
        $queue = Join-Path $fixture.Repo '.claude\.state\boy-scout-queue'
        New-Item -ItemType Directory -Path (Split-Path -Parent $queue) -Force | Out-Null
        Push-Location $fixture.Dir
        try {
            [IO.File]::WriteAllText($queue, 'queued Boy Scout candidates')
            $result = Invoke-BoyScoutHook (Join-Path $fixture.Hooks 'boy-scout-check.ps1') '{}' 'deliver'
            $json = $result.Out | ConvertFrom-Json
            Assert ($result.Exit -eq 0) "deliver failed: $($result.Err)"
            Assert ($json.additionalContext -eq 'queued Boy Scout candidates') 'deliver additionalContext differs'
            Assert ($json.hookSpecificOutput.hookEventName -eq 'UserPromptSubmit') 'deliver event shape wrong'
            Assert (-not (Test-Path -LiteralPath $queue)) 'deliver did not consume the queue'
            Assert ($result.Out -notmatch 'decision') 'deliver output contained forbidden decision property'
        } finally { Pop-Location; Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'boy-scout deliver with no queue never scans or speaks' {
        $fixture = New-BoyScoutFixture $boyScout
        Push-Location $fixture.Dir
        try {
            $result = Invoke-BoyScoutHook (Join-Path $fixture.Hooks 'boy-scout-check.ps1') '{}' 'deliver'
            Assert ($result.Exit -eq 0) "queue-less deliver exited $($result.Exit)"
            Assert ([string]::IsNullOrEmpty($result.Out)) "queue-less deliver scanned or spoke: '$($result.Out)'"
        } finally { Pop-Location; Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

$sessionStart = Join-Path $hooks 'session-start.ps1'
$securityHeader = "| ID | Severity | Status | Found | Due | Issue |`n|---|---|---|---|---|---|"
$securityOpenLine = '- **Security:** 1 open finding(s) in SECURITY_FINDINGS.md.'
$securityOverdueLine = '- 🔴 **Security:** 1 overdue finding(s) in SECURITY_FINDINGS.md. Remediation SLA breached — review before starting new work.'
$securityCases = @(
    @{ Name = 'no open findings'; Rows = ''; Eof = $false; Line = $null },
    @{ Name = 'one open finding'; Rows = "`n| SF-1 | High | Open | 2026-01-01 | 2099-01-01 | x |"; Eof = $false; Line = $securityOpenLine },
    @{ Name = 'one overdue finding at EOF'; Rows = "`n| SF-EOF | High | Open | 2000-01-01 | 2000-01-02 | x |"; Eof = $true; Line = $securityOverdueLine }
)
if ($securityCases.Count -eq 0) { throw 'security-preload case table is empty' }
foreach ($case in $securityCases) {
    It "session-start security preload: $($case.Name), clean stderr" {
        $dir = Join-Path ([IO.Path]::GetTempPath()) ('ssfix-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Push-Location $dir
        try {
            $securityPath = Join-Path $dir 'SECURITY_FINDINGS.md'
            $suffix = if ($case.Eof) { '' } else { "`n" }
            [IO.File]::WriteAllText($securityPath, ($securityHeader + $case.Rows + $suffix), [Text.UTF8Encoding]::new($false))
            $bytes = [IO.File]::ReadAllBytes($securityPath)
            $result = Invoke-Hook (Copy-HookInto $sessionStart $dir) '{"hook_event_name":"SessionStart"}'
            if ($case.Eof) { Assert ($bytes.Length -gt 0 -and $bytes[-1] -eq 124) 'overdue fixture did not end exactly at byte 0x7C' }
            Assert ($result.Exit -eq 0) "session-start exited $($result.Exit)"
            Assert ([string]::IsNullOrWhiteSpace($result.Err)) "stderr not clean: '$($result.Err)'"
            $lines = @(($result.Out -split "`n") | Where-Object { $_ -match '^- (?:🔴 )?\*\*Security:\*\*' })
            $expectedCount = if ($null -eq $case.Line) { 0 } else { 1 }
            Assert ($lines.Count -eq $expectedCount) "security line count mismatch: expected=$expectedCount actual=$($lines.Count)"
            if ($case.Line) { Assert ($lines[0] -eq $case.Line) "security class/text drift: $($lines[0])" }
        } finally { Pop-Location; Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

# Under ar-SA the calendar is Umm al-Qura, where 2026 is 1448, so a "today" formatted in it sorts before every
# Gregorian due date. The hook runs inside a wrapper that sets ar-SA first; exit 3 means the culture did not take.
It 'session-start under ar-SA (Umm al-Qura calendar) still reports an overdue finding on both surfaces' {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('ssfix-ar-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    try {
        [IO.File]::WriteAllText((Join-Path $dir 'SECURITY_FINDINGS.md'), ($securityHeader + "`n| SF-1 | High | Open | 2000-01-01 | 2000-01-02 | x |`n"), [Text.UTF8Encoding]::new($false))
        $hook = Copy-HookInto $sessionStart $dir
        $wrapper = Join-Path $dir 'ar-sa.ps1'
        $text = "[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::new('ar-SA')`n" +
            "if ([Globalization.CultureInfo]::CurrentCulture.Calendar -is [Globalization.GregorianCalendar]) { exit 3 }`n& '" + $hook.Replace("'", "''") + "'`nexit `$LASTEXITCODE`n"
        [IO.File]::WriteAllText($wrapper, $text, (New-Object System.Text.UTF8Encoding($true)))
        $claude = Invoke-Hook $wrapper '{"hook_event_name":"SessionStart"}'
        Assert ($claude.Exit -ne 3) 'ar-SA did not take in the hook''s process (its calendar is Gregorian), so nothing was examined'
        Assert ($claude.Exit -eq 0) "session-start exited $($claude.Exit): $($claude.Err)"
        $lines = @(($claude.Out -split "`n") | Where-Object { $_ -match '^- (?:🔴 )?\*\*Security:\*\*' })
        Assert ($lines.Count -eq 1 -and $lines[0] -eq $securityOverdueLine) "ar-SA, Claude: expected the overdue line, got: $($lines -join ' | ')"
        $copilot = Invoke-Hook $wrapper '{"timestamp":1}'
        Assert ($copilot.Exit -eq 0) "Copilot: session-start exited $($copilot.Exit): $($copilot.Err)"
        $json = $copilot.Out | ConvertFrom-Json
        foreach ($context in $json.additionalContext, $json.hookSpecificOutput.additionalContext) {
            Assert ("$context".Contains($securityOverdueLine)) 'ar-SA, Copilot: an additionalContext shape lacks the overdue line'
        }
    } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

exit (Write-TestSummary 'PowerShellSemantics.Tests')
