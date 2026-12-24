# PowerShell behavioral coverage formerly mixed into the cross-shell parity suite.
if (-not (Get-Command Invoke-Hook -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$hooks = (Resolve-Path (Join-Path $PSScriptRoot '..\..\.claude\hooks')).Path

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
