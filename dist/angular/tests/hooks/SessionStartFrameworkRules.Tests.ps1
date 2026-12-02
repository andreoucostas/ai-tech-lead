# session-start framework-rules migration discovery matrix.
if (-not (Get-Command Invoke-Hook -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$hooks=(Resolve-Path (Join-Path $PSScriptRoot '..\..\.claude\hooks')).Path
$sessionStart=Join-Path $hooks 'session-start.ps1'
$pointer='Framework rules migration:'
function Root([bool]$Claude=$true,[bool]$Carrier=$true,[bool]$Import=$false){
    $r=Join-Path([IO.Path]::GetTempPath())('session-rules-'+[guid]::NewGuid());New-Item -ItemType Directory -Force $r|Out-Null
    if($Claude){$text="# Fixture`n";if($Import){$text+="@.github/instructions/framework-rules.instructions.md`n"};[IO.File]::WriteAllText((Join-Path $r 'CLAUDE.md'),$text,[Text.UTF8Encoding]::new($false))}
    if($Carrier){New-Item -ItemType Directory -Force (Join-Path $r '.github/instructions')|Out-Null;[IO.File]::WriteAllText((Join-Path $r '.github/instructions/framework-rules.instructions.md'),'# Verification Rules',[Text.UTF8Encoding]::new($false))}
    $r
}
function RunAt($root,$json){Push-Location $root;try{Invoke-Hook (Copy-HookInto $sessionStart $root) $json}finally{Pop-Location}}
$claude='{"hook_event_name":"SessionStart"}';$copilot='{"timestamp":1}';Reset-Tests
It 'import absent emits migration pointer' {$r=Root $true $true $false;try{$o=RunAt $r $claude;Assert($o.Exit-eq0)"hook failed: $($o.Err)";Assert($o.Out-match[regex]::Escape($pointer))"pointer absent: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'import present is silent' {$r=Root $true $true $true;try{$o=RunAt $r $claude;Assert($o.Out-notmatch[regex]::Escape($pointer))"unexpected pointer: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'CLAUDE.md absent is silent' {$r=Root $false $true $false;try{$o=RunAt $r $claude;Assert($o.Out-notmatch[regex]::Escape($pointer))"unexpected pointer: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'carrier absent is silent' {$r=Root $true $false $false;try{$o=RunAt $r $claude;Assert($o.Out-notmatch[regex]::Escape($pointer))"unexpected pointer: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'Copilot JSON carries the pointer in both shapes' {$r=Root $true $true $false;try{$o=RunAt $r $copilot|Select-Object -ExpandProperty Out|ConvertFrom-Json;Assert($o.additionalContext-match[regex]::Escape($pointer))'top-level missing';Assert($o.hookSpecificOutput.additionalContext-match[regex]::Escape($pointer))'wrapped missing'}finally{Remove-Item -Recurse -Force $r}}
# session-start reads its event only to tell the surfaces apart (a leading `{`, no hook_event_name), which no non-ASCII byte changes
# on any code page. A leading UTF-8 byte-order mark does: on code page 437 (850, 1252) [Console]::In decoded it as three
# characters, so the event no longer opened with `{`. Red on a console whose code page is not 65001, green on one that is.
It 'a Copilot event that opens with a UTF-8 byte-order mark still gets the JSON shapes' {$r=Root $true $true $false;try{$o=RunAt $r ([string][char]0xFEFF+$copilot);Assert($o.Exit-eq0)"hook failed: $($o.Err)";Assert($o.Out.TrimStart().StartsWith('{'))"plain output for a Copilot event: $($o.Out)";$j=$o.Out|ConvertFrom-Json;Assert($j.additionalContext-match[regex]::Escape($pointer))'top-level missing';Assert($j.hookSpecificOutput.additionalContext-match[regex]::Escape($pointer))'wrapped missing'}finally{Remove-Item -Recurse -Force $r}}
It 'a migrated stub with CRLF or ./ imports raises no layout pointer' {foreach($stub in @("@AGENTS.md`r`n@.github/instructions/framework-rules.instructions.md`r`n","@./AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n","Project instructions: see @AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n")){$r=Root $false $true $false;try{[IO.File]::WriteAllText((Join-Path $r 'CLAUDE.md'),$stub,[Text.UTF8Encoding]::new($false));$o=RunAt $r $claude;Assert($o.Exit-eq0)"hook failed: $($o.Err)";Assert($o.Out-notmatch'Instruction layout migration')"false layout pointer for $($stub.Replace("`r",'\r').Replace("`n",'\n')): $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}}
It 'an older-layout CLAUDE.md raises the layout pointer' {$r=Root $true $true $true;try{$o=RunAt $r $claude;Assert($o.Out-match'Instruction layout migration')"layout pointer absent: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
# The routing reminder cites the framework rules carrier, so the carrier gates it; CLAUDE.md (the stub) or the bridge delivers it to Claude Code.
$routing='Workflow routing:'
function Add-Bridge($r){New-Item -ItemType Directory -Force (Join-Path $r '.claude/rules')|Out-Null;[IO.File]::WriteAllText((Join-Path $r '.claude/rules/framework.md'),"@../../AGENTS.md`n@../../.github/instructions/framework-rules.instructions.md`n",[Text.UTF8Encoding]::new($false))}
It 'routing pointer prints with no CLAUDE.md' {foreach($json in @($claude,$copilot)){$r=Root $false $true $false;try{$o=RunAt $r $json;Assert($o.Exit-eq0)"hook failed: $($o.Err)";Assert($o.Out-match[regex]::Escape($routing))"routing line absent: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}}
It 'no CLAUDE.md and a correct bridge print only the routing line' {$r=Root $false $true $false;try{Add-Bridge $r;$o=RunAt $r $claude;Assert($o.Exit-eq0)"hook failed: $($o.Err)";Assert($o.Out-match[regex]::Escape($routing))"routing line absent: $($o.Out)";Assert($o.Out-notmatch'migration|Framework rules delivery')"unexpected pointer: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'routing pointer still prints beside a CLAUDE.md stub' {$r=Root $true $true $true;try{$o=RunAt $r $claude;Assert($o.Out-match[regex]::Escape($routing))"routing line absent: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
It 'routing pointer is silent when the carrier it cites is absent' {$r=Root $true $false $false;try{$o=RunAt $r $claude;Assert($o.Out-notmatch[regex]::Escape($routing))"routing line without its carrier: $($o.Out)"}finally{Remove-Item -Recurse -Force $r}}
exit(Write-TestSummary 'SessionStartFrameworkRules.Tests')
