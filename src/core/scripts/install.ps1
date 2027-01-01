# Install the AI Tech Lead Framework into a target repository.
# Usage: pwsh -NoProfile -File scripts/install.ps1 [-AllowDirtyTree] [-WhatIf] [-AllowDowngrade] [-AllowOutdated] [-AllowStackChange] [-Reinstall] [-AllowMoveAside] [-RemoveLeftovers] C:\path\to\target-repo
#
# Before it changes anything, it asks the remote of the framework clone it runs from whether that
# clone is out of date: a newer vX.Y.Z release tag than this copy's version, or an upstream branch this
# checkout is behind, stops the install (exit 4) unless -AllowOutdated is passed. A copy that cannot be
# checked (no Git, not a tracked clone, no answer within 10 seconds) installs with a NOTE saying so;
# ATL_SOURCE_CHECK=off skips the check and says that instead.
#
# Copies the template's framework files into the target, EXCLUDING the .git directory, the
# .template-repo marker (which would disable the consumer's CI guardrail), the template repo's own
# meta files (README.md, CHANGELOG.md, .gitignore, .gitattributes), and the installer itself.
#
# Three modes, detected automatically:
#   greenfield — target has no AI tooling and no shipped path holding other bytes: plain copy;
#                next step is /bootstrap.
#   brownfield — target already has AI tooling (CLAUDE.md, .cursorrules, Copilot instructions,
#                ADRs, ...) or a shipped path holding other bytes (tracked, untracked, ignored or
#                outside Git): the originals this copy would overwrite are moved to docs/pre-adoption/
#                first, and .claude/adoption-pending.json is written so every later session (and CI)
#                steers to /adopt. Next step is /adopt. It stops before any change (exit 4) when Git
#                tracks such a file on a framework-owned path outside the agent folders (.claude/,
#                .agents/, .github/agents|hooks|instructions|chatmodes|skills|prompts/): every update
#                replaces that path, so the team's file could not come back. -AllowMoveAside moves it.
#   update     — target already carries .claude/framework-version.json. Consumer-owned protected
#                paths are restored; framework-owned machinery is overwritten; mixed-ownership
#                .claude/settings.json is backed up and refreshed, and the
#                team's own top-level keys (permissions, ...) are carried back into it. An older
#                instruction layout (project text in CLAUDE.md) is moved once into AGENTS.md, and CLAUDE.md
#                removed. No release ships CLAUDE.md from 1.0.0: AGENTS.md is the one instruction file and
#                .claude/rules/framework.md gives Claude Code AGENTS.md and the framework rules. A CLAUDE.md that holds only
#                the framework's import lines is removed; one a team wrote in is kept, stripped of those lines, and named. A deleted
#                .github/workflows/docs-sync-check.yml stays deleted.
#
# -Reinstall (an existing install only; it needs a clean Git tree and refuses -AllowDirtyTree): an update from
# a release older than the retirement ledger's oldest entry deletes nothing, so the old framework files stay
# beside the new ones. -Reinstall instead deletes the framework files Git tracks under .claude/, .github/
# instructions|chatmodes|skills, .agents/skills and tests/hooks, plus every other file this release or its
# ledger names, then installs this release fresh. No backup is written: the last commit holds what it deletes.
# CLAUDE.md and AGENTS.md, written in the old release's format, move to docs/pre-adoption/ as a brownfield
# install's would, this release's take their place, and .claude/adoption-pending.json hands the old ones to /adopt.
# The other seeded team files get what a plain update gives them: one still exactly an earlier release's text is replaced, and
# old seed lines are reworded, when that commit holds the file as it is on disk; otherwise it is kept and named.
#
# -RemoveLeftovers (a plain update only; elsewhere it removes nothing and says so): in what is the team's, an update changes
# on its own only text inside AGENTS.md or CLAUDE.md that is byte for byte what a release shipped there, and removes empty
# retired folders; the exceptions are the first update to the current layout, which moves CLAUDE.md's text into an
# AGENTS.md that is still the generated copy and removes CLAUDE.md (its LAYOUT: line says so), and the removal of a CLAUDE.md
# that holds only the framework's import lines, or their removal from one a team wrote in. A whole file the framework no longer uses but a team's tool may still read it keeps and names, and removes
# only with this switch, after the last commit or a saved copy holds it. Today that is one file: a
# .github/copilot-instructions.md whose text a release shipped, or that opens with the retired /generate-copilot command's
# first line or carries its comment.
#
# PowerShell 7 only. Windows PowerShell 5.1 parses a whole script before it runs any of it, so this file must stay
# parseable by 5.1 for the version check below to refuse there with its one line: no ??, ?:, && or || chains, or other
# PowerShell 7-only syntax anywhere in it.
param(
    [Parameter(Mandatory = $true)][string]$Target,
    [switch]$AllowDirtyTree,
    [switch]$WhatIf,
    [switch]$AllowDowngrade,
    [switch]$AllowOutdated,
    [switch]$AllowStackChange,
    [switch]$Reinstall,
    [switch]$AllowMoveAside,
    [switch]$RemoveLeftovers
)
$ErrorActionPreference = 'Stop'
# First, before any Git or file check. The line names no path, so nothing in it can be pasted back as a command.
if ($PSVersionTable.PSVersion.Major -lt 7) {
    [Console]::Error.WriteLine('This release needs PowerShell 7. Install it (winget install --id Microsoft.PowerShell) and run the same command with pwsh in place of powershell.exe.')
    exit 4
}
$followUpPowerShell = 'pwsh -NoProfile -File'

# A path Test-Path cannot evaluate (cmd turns `"C:\x\"` into `C:\x"`; 5.1 throws "Illegal characters") is the same usage error.
$targetIsDirectory = try { Test-Path -LiteralPath $Target -PathType Container } catch [System.ArgumentException] { $false }
if (-not $targetIsDirectory) { [Console]::Error.WriteLine("Target '$Target' is not a directory."); exit 2 }

# -LiteralPath: read as a wildcard, 'repo[a]' resolves a sibling 'repoa' and the install lands there.
$src = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$tgt = (Resolve-Path -LiteralPath $Target).Path
# A target given with a trailing separator ('..\My Repo\', as tab completion writes it) keeps it. Windows
# PowerShell 5.1 then hands Git '-C "C:\x\My Repo\"', which Git reads as an escaped quote, so every Git
# question fails; the reparse-point walk never meets '$tgt' and runs on to the drive root; and the
# self-install check misses. Trim once, here. A root stays whole: 'C:\' and a UNC share root ('\\server\share\')
# are only valid with their final separator ('C:' alone means the drive's current directory, '\\server\share'
# is not a folder path every API accepts), and GetPathRoot says where that root ends.
$tgtRoot = [IO.Path]::GetPathRoot($tgt)
if ($tgt.Length -gt $tgtRoot.Length) { $tgt = $tgt.TrimEnd('\', '/'); if ($tgt.Length -lt $tgtRoot.Length) { $tgt = $tgtRoot } }
$src = $src.TrimEnd('\', '/')
if ($tgt -eq $src) { [Console]::Error.WriteLine("Target is the template repo itself — choose a different target."); exit 2 }
# An entry is a link only when it is a reparse point whose LinkType is SymbolicLink or Junction, or that
# reports a Target. Cloud-files folders (OneDrive) are reparse points with neither and are not links.
# Never reduce this to the attribute alone, and never accept a link by anything looser than this test.
function Test-IsLinkEntry {
    param($Entry)
    if (-not $Entry -or ($Entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) { return $false }
    if ([string]$Entry.LinkType -in 'SymbolicLink', 'Junction') { return $true }
    return ([string]($Entry.Target -join '')).Length -gt 0
}
# Brownfield archive paths must never traverse a reparse point. Resolving a target path is not
# enough: a junction/symlink below it can redirect either the collision source or the archive
# destination outside the consumer repository before Move-Item gets a chance to report anything.
function Get-ReparsePointAncestor {
    param([Parameter(Mandatory = $true)][string]$Path)
    $current = $Path
    while ($true) {
        # Get-Item -Force sees a dangling link where Test-Path reports false. Do not replace this
        # with a Test-Path guard: that was the route by which a broken link escaped preflight.
        $item = Get-Item -Force -LiteralPath $current -ErrorAction SilentlyContinue
        if ($item -and (Test-IsLinkEntry $item)) { return $current }
        if ($current -eq $tgt) { return $null }
        $parent = Split-Path -Parent $current
        if (-not $parent -or $parent -eq $current) { return $null }
        $current = $parent
    }
}

# Windows PowerShell 5.1 returns nothing, instead of throwing ItemNotFound, for a missing path under a
# directory whose name holds brackets; each absence check below then read the gap as an entry and
# reported a phantom path. Throw the same error on both hosts; any other failure still escapes.
function Get-LiteralItem {
    param([Parameter(Mandatory = $true)][string]$Path)
    $item = Get-Item -Force -LiteralPath $Path -ErrorAction Stop
    if ($null -eq $item) { throw [Management.Automation.ItemNotFoundException]::new("Cannot find path '$Path' because it does not exist.") }
    return $item
}

# SHA-256 of the raw bytes with every CR LF pair turned into LF. Git for Windows checks text out with
# CRLF (core.autocrlf=true) while the retirement ledger records released LF blobs, so a retired file
# differing only in line endings holds no consumer content. Mixed endings pass for the same reason; a
# BOM, an edited line or a lone CR does not. Latin-1 maps every byte to one char and back unchanged.
function Get-LfSha256 {
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes)
    $latin1 = [Text.Encoding]::GetEncoding(28591)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($latin1.GetBytes($latin1.GetString($Bytes).Replace("`r`n", "`n"))))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-ContainedTargetPath {
    param([Parameter(Mandatory = $true)][string]$Relative)
    if ([string]::IsNullOrWhiteSpace($Relative) -or $Relative.Contains('\') -or $Relative.Contains([char]0) -or
        $Relative.StartsWith('/') -or $Relative.StartsWith('//') -or $Relative -match '^[A-Za-z]:' ) {
        throw "unsafe or non-normalized path '$Relative'"
    }
    foreach ($segment in $Relative.Split('/')) {
        if ([string]::IsNullOrEmpty($segment) -or $segment -eq '.' -or $segment -eq '..') {
            throw "unsafe or non-normalized path '$Relative'"
        }
    }
    $full = [IO.Path]::GetFullPath((Join-Path $tgt ($Relative -replace '/', [IO.Path]::DirectorySeparatorChar)))
    $prefix = $tgt.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw "path escapes the target: '$Relative'" }
    return $full
}

function Assert-SafeTargetMutation {
    param([Parameter(Mandatory = $true)][string]$Relative, [switch]$AllowTree)
    $destination = Get-ContainedTargetPath -Relative $Relative
    $reparse = Get-ReparsePointAncestor -Path $destination
    if ($reparse) {
        [Console]::Error.WriteLine("ERROR: Refusing install mutation '$Relative': target path traverses reparse/symlink '$reparse'. Remove the link, then re-run.")
        exit 3
    }
    $item = Get-Item -Force -LiteralPath $destination -ErrorAction SilentlyContinue
    if ($item -and -not $AllowTree -and -not (Test-Path -LiteralPath $destination -PathType Leaf)) {
        [Console]::Error.WriteLine("ERROR: Refusing install mutation '$Relative': existing target is not a regular file.")
        exit 3
    }
    $parent = Split-Path -Parent $destination
    while ($parent -and $parent.StartsWith($tgt, [StringComparison]::OrdinalIgnoreCase)) {
        $parentItem = Get-Item -Force -LiteralPath $parent -ErrorAction SilentlyContinue
        if ($parentItem -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
            [Console]::Error.WriteLine("ERROR: Refusing install mutation '$Relative': parent '$parent' is not a directory.")
            exit 3
        }
        if ($parent -eq $tgt) { break }
        $parent = Split-Path -Parent $parent
    }
    return $destination
}

function Read-OwnershipManifest {
    param([Parameter(Mandatory = $true)][string]$Path, [Parameter(Mandatory = $true)][string]$Label)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if ([int]$document.'schema-version' -ne 1 -or $null -eq $document.paths) { throw "$Label has an unsupported or missing schema" }
    $entries = @($document.paths)
    if ($entries.Count -eq 0) { throw "$Label contains no paths" }
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    # Previous ownership is untrusted deletion authority. Keep duplicate rejection
    # case-insensitive, but key lookups ordinal: `Scripts/X` must never authorize deleting
    # canonical `scripts/x` on Windows' case-insensitive filesystem.
    $byPath = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($entry in $entries) {
        $relative = [string]$entry.path
        $ownership = [string]$entry.ownership
        [void](Get-ContainedTargetPath -Relative $relative)
        if (-not $seen.Add($relative)) { throw "$Label contains duplicate path '$relative'" }
        if ($ownership -notin @('framework-owned/overwritten', 'consumer-owned/protected', 'mixed')) {
            throw "$Label has unsupported ownership '$ownership' for '$relative'"
        }
        $byPath[$relative] = $ownership
    }
    return [pscustomobject]@{ Entries = $entries; ByPath = $byPath }
}

function Read-RetirementLedger {
    param([Parameter(Mandatory = $true)][string]$Path)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if ([int]$document.'schema-version' -ne 1 -or $null -eq $document.retirements) { throw 'retirement ledger has an unsupported or missing schema' }
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $byPath = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($entry in @($document.retirements)) {
        $relative = [string]$entry.path
        $version = [string]$entry.'retired-in'
        $hashes = @($entry.'known-content-sha256' | ForEach-Object { [string]$_ })
        [void](Get-ContainedTargetPath -Relative $relative)
        if (-not $seen.Add($relative)) { throw "retirement ledger contains duplicate path '$relative'" }
        if ($version -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$') { throw "retirement ledger has invalid retired-in version '$version' for '$relative'" }
        if ($hashes.Count -eq 0 -or @($hashes | Where-Object { $_ -cnotmatch '^[0-9a-f]{64}$' }).Count -gt 0 -or @($hashes | Select-Object -Unique).Count -ne $hashes.Count) {
            throw "retirement ledger has invalid or duplicate known-content-sha256 values for '$relative'"
        }
        $byPath[$relative] = [pscustomobject]@{ Version = $version; Hashes = $hashes }
    }
    return $byPath
}

# Text releases through v0.85.0 shipped inside a team's own instruction file (AGENTS.md, CLAUDE.md before that) and no release
# ships there now: whole sections under four rule headings, and single Boy Scout Rule items. Each is known by the SHA-256 of
# its text as Get-InstructionSections reads it, so only an exact copy of a released text matches. $null when the ledger has no
# such key; a key in any other shape is refused as the ledger's other errors are. Sections maps each of the four headings,
# and only those, to its digests; Lines maps an item's digest, its list number left out, to the text that replaces it.
function Read-SupersededInstructionText {
    param([Parameter(Mandatory = $true)][string]$Path)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if (-not ($document.PSObject.Properties.Name -ccontains 'superseded-instruction-text')) { return $null }
    $data = $document.'superseded-instruction-text'
    $malformed = 'retirement ledger has a malformed superseded-instruction-text'
    if ($data -isnot [Management.Automation.PSCustomObject] -or $data.sections -isnot [array] -or $data.lines -isnot [array]) { throw $malformed }
    $sections = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($heading in @('Verification Rules', 'Leanness', 'SOLID', 'Agentic Workflow')) { $sections[$heading] = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal) }
    $listed = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($entry in $data.sections) {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.heading -isnot [string] -or -not $sections.ContainsKey($entry.heading) -or
            -not $listed.Add($entry.heading) -or $entry.'known-content-sha256' -isnot [array] -or @($entry.'known-content-sha256').Count -eq 0) { throw "$malformed (sections)" }
        foreach ($hash in $entry.'known-content-sha256') {
            if ($hash -isnot [string] -or $hash -cnotmatch '^[0-9a-f]{64}$' -or -not $sections[$entry.heading].Add($hash)) { throw "$malformed (a section digest under '$($entry.heading)')" }
        }
    }
    $lines = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($entry in $data.lines) {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.'known-line-sha256' -isnot [string] -or $entry.'known-line-sha256' -cnotmatch '^[0-9a-f]{64}$' -or
            $lines.ContainsKey($entry.'known-line-sha256') -or $entry.replacement -isnot [string] -or $entry.replacement.Trim().Length -eq 0 -or $entry.replacement -match '[\r\n]') { throw "$malformed (lines)" }
        $lines[$entry.'known-line-sha256'] = $entry.replacement
    }
    # The other Boy Scout Rule lines releases from 0.76.0 shipped and today's template words otherwise, each mapped only where
    # the template reworded it in its own place (the same item number, heading or opening line): BoyScoutItems by an item's
    # text, its number left out, to its successor; BoyScoutLines by a whole line to its successor, or to $null where nothing
    # took its place and the line goes. RetiredSkillLines maps a retired skill's slug to the Common Tasks lines that named it.
    if ($data.'boy-scout-items' -isnot [array] -or $data.'boy-scout-lines' -isnot [array] -or $data.'retired-skill-lines' -isnot [array]) { throw $malformed }
    $items = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($entry in $data.'boy-scout-items') {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.'known-line-sha256' -isnot [string] -or $entry.'known-line-sha256' -cnotmatch '^[0-9a-f]{64}$' -or
            $lines.ContainsKey($entry.'known-line-sha256') -or $items.ContainsKey($entry.'known-line-sha256') -or $entry.replacement -isnot [string] -or $entry.replacement.Trim().Length -eq 0 -or $entry.replacement -match '[\r\n]') { throw "$malformed (boy-scout-items)" }
        $items[$entry.'known-line-sha256'] = $entry.replacement
    }
    # Object values: a [string] slot would turn a removal's $null into an empty line.
    $wholeLines = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($entry in $data.'boy-scout-lines') {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.'known-line-sha256' -isnot [string] -or $entry.'known-line-sha256' -cnotmatch '^[0-9a-f]{64}$' -or
            $wholeLines.ContainsKey($entry.'known-line-sha256') -or -not ($entry.PSObject.Properties.Name -ccontains 'replacement') -or
            ($null -ne $entry.replacement -and ($entry.replacement -isnot [string] -or $entry.replacement.Trim().Length -eq 0 -or $entry.replacement -match '[\r\n]'))) { throw "$malformed (boy-scout-lines)" }
        $wholeLines[$entry.'known-line-sha256'] = $entry.replacement
    }
    $skillLines = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($entry in $data.'retired-skill-lines') {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.skill -isnot [string] -or $entry.skill -cnotmatch '^[a-z0-9-]+$' -or $skillLines.ContainsKey($entry.skill) -or
            $entry.'known-line-sha256' -isnot [array] -or @($entry.'known-line-sha256').Count -eq 0) { throw "$malformed (retired-skill-lines)" }
        $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
        foreach ($hash in $entry.'known-line-sha256') { if ($hash -isnot [string] -or $hash -cnotmatch '^[0-9a-f]{64}$' -or -not $set.Add($hash)) { throw "$malformed (a retired-skill-lines digest under '$($entry.skill)')" } }
        $skillLines[$entry.skill] = $set
    }
    return [pscustomobject]@{ Sections = $sections; Lines = $lines; BoyScoutItems = $items; BoyScoutLines = $wholeLines; RetiredSkillLines = $skillLines }
}
# Releases 0.26.0 through 0.89.2 shipped .github/copilot-instructions.md, and their /generate-copilot command rewrote it from
# the team's instruction file; 0.90.0 retired both, and GitHub Copilot still loads the file on every request. The ledger
# names it by the LF digests of every released text, the opening lines that command wrote first, and the comment the
# releases carried. $null when the ledger has no such key; a key in any other shape is refused as the ledger's other errors are.
function Read-RetiredCopilotInstructions {
    param([Parameter(Mandatory = $true)][string]$Path)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if (-not ($document.PSObject.Properties.Name -ccontains 'retired-copilot-instructions')) { return $null }
    $data = $document.'retired-copilot-instructions'
    $malformed = 'retirement ledger has a malformed retired-copilot-instructions'
    if ($data -isnot [Management.Automation.PSCustomObject] -or $data.path -cne '.github/copilot-instructions.md' -or
        $data.'retired-in' -isnot [string] -or $data.'retired-in' -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$' -or
        $data.'opening-lines' -isnot [array] -or @($data.'opening-lines').Count -eq 0 -or
        $data.'generated-marker' -isnot [string] -or $data.'generated-marker'.Trim().Length -eq 0 -or $data.'generated-marker' -match '[\r\n]' -or
        $data.'known-content-sha256' -isnot [array] -or @($data.'known-content-sha256').Count -eq 0) { throw $malformed }
    $hashes = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($hash in $data.'known-content-sha256') {
        if ($hash -isnot [string] -or $hash -cnotmatch '^[0-9a-f]{64}$' -or -not $hashes.Add($hash)) { throw "$malformed (a digest)" }
    }
    $openings = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($line in $data.'opening-lines') {
        if ($line -isnot [string] -or $line.Trim().Length -eq 0 -or $line -match '[\r\n]' -or $line -cne $line.TrimEnd() -or -not $openings.Add($line)) { throw "$malformed (an opening line)" }
    }
    return [pscustomobject]@{ Path = $data.path; Version = $data.'retired-in'; OpeningLines = $openings; Marker = $data.'generated-marker'; Hashes = $hashes }
}
# The eight team files an install seeds once and an update leaves (TECH_DEBT.md, docs/ARCHITECTURE.md, ...): the ledger names
# each by the LF digests of every text a release shipped there. A file still exactly one of them holds nothing of the team's.
# $null when the ledger has no such key; a key in any other shape is refused as the ledger's other errors are.
function Read-SupersededSeedFiles {
    param([Parameter(Mandatory = $true)][string]$Path, [Parameter(Mandatory = $true)][string[]]$Allowed)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if (-not ($document.PSObject.Properties.Name -ccontains 'superseded-seed-files')) { return $null }
    $data = $document.'superseded-seed-files'
    $malformed = 'retirement ledger has a malformed superseded-seed-files'
    if ($data -isnot [array] -or @($data).Count -eq 0) { throw $malformed }
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $entries = New-Object System.Collections.Generic.List[object]
    foreach ($entry in $data) {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.path -isnot [string] -or $Allowed -cnotcontains $entry.path -or -not $seen.Add($entry.path) -or
            $entry.'known-content-sha256' -isnot [array] -or @($entry.'known-content-sha256').Count -eq 0) { throw "$malformed (an entry)" }
        $hashes = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
        foreach ($hash in $entry.'known-content-sha256') {
            if ($hash -isnot [string] -or $hash -cnotmatch '^[0-9a-f]{64}$' -or -not $hashes.Add($hash)) { throw "$malformed (a digest under '$($entry.path)')" }
        }
        $entries.Add([pscustomobject]@{ Path = $entry.path; Hashes = $hashes })
    }
    return , $entries.ToArray()
}
# Single lines releases from 0.76.0 shipped in a seeded team file, or in the team's instruction file, that today's seed words
# otherwise in the same place. Each names its file (AGENTS.md for the instruction pair), its place ('' for the lines
# above the first '## ' heading, else that heading), the digest of the old line as Get-InstructionLineCore reads it, its
# successor (one line, or several joined with LF; $null where the sentence is gone), whether the hanging-line guard applies (a
# successor that only puts a current name for a retired one does not need it), whether the line is changed only when AGENTS.md
# holds the project instructions once the run is done (needs-instructions-in-agents: a line that names AGENTS.md as that file)
# and what the line was about. An entry with copied-from 'docs/defaults.md' is a rule an earlier release's /bootstrap copied
# from that file into AGENTS.md (never a line the release shipped there), and the messages say so. Returns the
# entries by file; $null when the ledger has no such key; a key in any other shape is refused as the ledger's other errors are.
function Read-SupersededSeedLines {
    param([Parameter(Mandatory = $true)][string]$Path, [Parameter(Mandatory = $true)][string[]]$Allowed)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if (-not ($document.PSObject.Properties.Name -ccontains 'superseded-seed-lines')) { return $null }
    $data = $document.'superseded-seed-lines'
    $malformed = 'retirement ledger has a malformed superseded-seed-lines'
    if ($data -isnot [array] -or @($data).Count -eq 0) { throw $malformed }
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $byFile = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($entry in $data) {
        if ($entry -isnot [Management.Automation.PSCustomObject] -or $entry.file -isnot [string] -or $Allowed -cnotcontains $entry.file -or
            $entry.place -isnot [string] -or ($entry.place.Length -gt 0 -and ($entry.place -cnotmatch '^## \S' -or $entry.place -match '[\r\n]' -or $entry.place -cne $entry.place.TrimEnd())) -or
            $entry.'known-line-sha256' -isnot [string] -or $entry.'known-line-sha256' -cnotmatch '^[0-9a-f]{64}$' -or -not $seen.Add("$($entry.file)`n$($entry.place)`n$($entry.'known-line-sha256')") -or
            -not ($entry.PSObject.Properties.Name -ccontains 'replacement') -or
            ($null -ne $entry.replacement -and ($entry.replacement -isnot [string] -or $entry.replacement.Contains([string][char]13) -or
                @($entry.replacement.Split([char]10) | Where-Object { $_.Trim().Length -eq 0 -or $_ -cne $_.TrimEnd() }).Count -gt 0)) -or
            $entry.'hanging-line-guard' -isnot [bool] -or $entry.'needs-instructions-in-agents' -isnot [bool] -or
            $entry.about -isnot [string] -or $entry.about.Trim().Length -eq 0 -or $entry.about -match '[\r\n]' -or
            ($entry.PSObject.Properties.Name -ccontains 'copied-from' -and ($entry.'copied-from' -isnot [string] -or $entry.'copied-from' -cne 'docs/defaults.md' -or $entry.file -cne 'AGENTS.md'))) { throw "$malformed (an entry)" }
        if (-not $byFile.ContainsKey($entry.file)) { $byFile[$entry.file] = New-Object System.Collections.Generic.List[object] }
        $byFile[$entry.file].Add([pscustomobject]@{ Place = $entry.place; Digest = $entry.'known-line-sha256'; Replacement = $entry.replacement; Guard = $entry.'hanging-line-guard'; NeedsAgents = $entry.'needs-instructions-in-agents'; About = $entry.about; Copied = ($entry.PSObject.Properties.Name -ccontains 'copied-from') })
    }
    # A successor line that is itself listed in its place would be rewritten again by every update.
    foreach ($file in $byFile.Keys) {
        foreach ($entry in $byFile[$file]) {
            if ($null -eq $entry.Replacement) { continue }
            foreach ($line in $entry.Replacement.Split([char]10)) {
                if ($seen.Contains("$file`n$($entry.Place)`n$(Get-InstructionDigest -Text $line)")) { throw "$malformed (a successor that is itself listed under '$file')" }
            }
        }
    }
    return $byFile
}
# Which of the three a copilot-instructions text is: 'released' (its LF digest is a released text's), 'generated' (its first
# non-blank line, a BOM and trailing whitespace left out, is one of the opening lines, or it holds the comment), else 'team'.
function Get-RetiredCopilotKind {
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes, [AllowEmptyString()][string]$Text, [Parameter(Mandatory = $true)]$Retired)
    if ($Retired.Hashes.Contains((Get-LfSha256 -Bytes $Bytes))) { return 'released' }
    $first = @($Text.TrimStart([char]0xFEFF).Split([char]10) | Where-Object { $_.Trim().Length -gt 0 } | Select-Object -First 1)
    if (($first.Count -eq 1 -and $Retired.OpeningLines.Contains($first[0].TrimEnd())) -or $Text.Contains($Retired.Marker)) { return 'generated' }
    return 'team'
}
# One line as a digest reads it: a final CR, then trailing spaces and tabs, left out.
function Get-InstructionLineCore {
    param([AllowEmptyString()][string]$Line)
    if ($Line.EndsWith([string][char]13, [StringComparison]::Ordinal)) { $Line = $Line.Substring(0, $Line.Length - 1) }
    return $Line.TrimEnd([char]32, [char]9)
}
# SHA-256 of the text's UTF-8 bytes, lower-case hex.
function Get-InstructionDigest {
    param([AllowEmptyString()][string]$Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash([Text.UTF8Encoding]::new($false).GetBytes($Text)))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
# Which lines lie in a fenced code block, its fence lines included, read as Markdown reads a fence: a line opening, after at
# most three spaces and no tab, with three or more backticks (and no backtick after them, so an inline code span opens none)
# or three or more tildes opens one, and only a line so indented, of the same character, at least as many, with nothing
# after them, closes it; a marker indented further lies in an indented code block. Open: one is still open at the end.
function Get-InstructionFences {
    param([AllowEmptyCollection()][string[]]$Lines)
    $fenced = New-Object 'bool[]' $Lines.Length
    $fence = $null
    for ($i = 0; $i -lt $Lines.Length; $i++) {
        $line = Get-InstructionLineCore -Line $Lines[$i]
        $marker = [regex]::Match($line, '^ {0,3}(`{3,}|~{3,})(.*)$')
        if ($null -eq $fence) {
            if ($marker.Success -and -not ($marker.Groups[1].Value.StartsWith('`', [StringComparison]::Ordinal) -and $marker.Groups[2].Value.Contains('`'))) {
                $fence = $marker.Groups[1].Value
                $fenced[$i] = $true
            }
            continue
        }
        $fenced[$i] = $true
        if ($marker.Success -and $marker.Groups[2].Value.Trim().Length -eq 0 -and $marker.Groups[1].Value[0] -ceq $fence[0] -and
            $marker.Groups[1].Value.Length -ge $fence.Length) { $fence = $null }
    }
    return [pscustomobject]@{ Fenced = $fenced; Open = $null -ne $fence }
}
# CLAUDE.md as framework releases 0.90.0 through 0.99.2 shipped it: a stub that imports AGENTS.md and the framework rules. From
# 1.0.0 no CLAUDE.md ships and .claude/rules/framework.md carries the two imports. The ledger names the stub by its LF digest and
# by its framework lines (the import lines and the comment pair under them), so an update can tell a CLAUDE.md that holds only
# those from one a team wrote in. $null when the ledger has no such key; a key in any other shape is refused as the ledger's other errors are.
function Read-RetiredClaudeStub {
    param([Parameter(Mandatory = $true)][string]$Path)
    $document = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    if (-not ($document.PSObject.Properties.Name -ccontains 'retired-claude-stub')) { return $null }
    $data = $document.'retired-claude-stub'
    $malformed = 'retirement ledger has a malformed retired-claude-stub'
    if ($data -isnot [Management.Automation.PSCustomObject] -or $data.path -cne 'CLAUDE.md' -or
        $data.'retired-in' -isnot [string] -or $data.'retired-in' -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$' -or
        $data.'known-content-sha256' -isnot [array] -or @($data.'known-content-sha256').Count -eq 0 -or
        $data.'framework-lines' -isnot [array] -or @($data.'framework-lines').Count -lt 2) { throw $malformed }
    $hashes = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($hash in $data.'known-content-sha256') {
        if ($hash -isnot [string] -or $hash -cnotmatch '^[0-9a-f]{64}$' -or -not $hashes.Add($hash)) { throw "$malformed (a digest)" }
    }
    $imports = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $comment = New-Object System.Collections.Generic.List[string]
    foreach ($line in $data.'framework-lines') {
        if ($line -isnot [string] -or $line.Trim().Length -eq 0 -or $line -match '[\r\n]') { throw "$malformed (a framework line)" }
        if ($line.StartsWith('@', [StringComparison]::Ordinal)) { [void]$imports.Add($line); [void]$imports.Add('@./' + $line.Substring(1)) }
        else { $comment.Add($line.TrimEnd()) }
    }
    if ($imports.Count -eq 0) { throw "$malformed (no import line)" }
    return [pscustomobject]@{ Path = $data.path; Version = $data.'retired-in'; Hashes = $hashes; Imports = $imports; Comment = $comment.ToArray() }
}
# The framework's own lines of a CLAUDE.md text (no BOM), and what is left once they are dropped. A framework line is one of the
# ledger's import lines (also with './'), after at most three spaces and followed by only white space, on a line of its
# own outside a code fence (HTML comments are not read: a team's text can show an opener that never closes), or the comment pair
# exactly, consecutive, as the stub shipped it. Every other line is the team's. Text is the input with those lines dropped and
# the blank lines the drop leaves at its start removed, every other line byte for byte and in its order; it equals the input
# when nothing was dropped. AllFramework: no line is left with anything but white space.
function Get-ClaudeFrameworkSplit {
    param([AllowEmptyString()][string]$Text, [Parameter(Mandatory = $true)]$Stub)
    $lines = $Text.Split([char]10)
    $fences = Get-InstructionFences -Lines $lines
    $drop = New-Object 'bool[]' $lines.Length
    $removed = 0
    $importsRemoved = 0
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($fences.Fenced[$i]) { continue }
        # At most three leading spaces (more is an indented code block), the exact import text, then only white space.
        $candidate = $lines[$i].TrimEnd().TrimStart([char]32)
        if ($lines[$i].Length - $lines[$i].TrimStart([char]32).Length -le 3 -and $Stub.Imports.Contains($candidate)) { $drop[$i] = $true; $removed++; $importsRemoved++ }
    }
    $pair = $Stub.Comment
    for ($i = 0; $pair.Length -gt 0 -and $i -le $lines.Length - $pair.Length; $i++) {
        $match = $true
        for ($j = 0; $j -lt $pair.Length; $j++) {
            if ($fences.Fenced[$i + $j] -or $drop[$i + $j] -or (Get-InstructionLineCore -Line $lines[$i + $j]) -cne $pair[$j]) { $match = $false; break }
        }
        if ($match) { for ($j = 0; $j -lt $pair.Length; $j++) { $drop[$i + $j] = $true; $removed++ }; $i += $pair.Length - 1 }
    }
    $kept = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $lines.Length; $i++) { if (-not $drop[$i]) { $kept.Add($lines[$i]) } }
    $allFramework = @($kept | Where-Object { $_.Trim().Length -gt 0 }).Count -eq 0
    $resultText = $Text
    if ($removed -gt 0) {
        $first = 0
        while ($first -lt $kept.Count -and $kept[$first].Trim().Length -eq 0) { $first++ }
        $resultText = if ($first -ge $kept.Count) { '' } else { ($kept.GetRange($first, $kept.Count - $first) -join [string][char]10) }
    }
    return [pscustomobject]@{ Text = $resultText; Removed = $removed; ImportsRemoved = $importsRemoved; AllFramework = $allFramework }
}
# Whether a text (a bridge file) imports AGENTS.md and the framework rules, each on a line of its own, a final CR left out.
function Test-ClaudeRulesBridge {
    param([AllowEmptyString()][string]$Text)
    $lines = @($Text.Split([char]10) | ForEach-Object { $_.TrimEnd([char]13).Trim() })
    return ($lines -ccontains '@../../AGENTS.md') -and ($lines -ccontains '@../../.github/instructions/framework-rules.instructions.md')
}
# The level-2 sections of a Markdown text (no BOM), split on LF so each line keeps its own CR. A section runs from a line
# starting '## ' outside a code fence (Get-InstructionFences) to the line before the next such line or the end. Its digest is
# of its lines as Get-InstructionLineCore reads them, trailing empty and '---' lines left out, joined with LF. FenceOpen: a
# fence is still open at the end, so no boundary after it can be trusted.
function Get-InstructionSections {
    param([AllowEmptyString()][string]$Text)
    $lines = $Text.Split([char]10)
    $fences = Get-InstructionFences -Lines $lines
    $starts = New-Object System.Collections.Generic.List[int]
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if (-not $fences.Fenced[$i] -and $lines[$i].StartsWith('## ', [StringComparison]::Ordinal)) { $starts.Add($i) }
    }
    $sections = New-Object System.Collections.Generic.List[object]
    for ($k = 0; $k -lt $starts.Count; $k++) {
        $start = $starts[$k]
        $end = if ($k + 1 -lt $starts.Count) { $starts[$k + 1] } else { $lines.Length }
        $norm = New-Object System.Collections.Generic.List[string]
        for ($i = $start; $i -lt $end; $i++) { $norm.Add((Get-InstructionLineCore -Line $lines[$i])) }
        while ($norm.Count -gt 1 -and ($norm[$norm.Count - 1].Length -eq 0 -or $norm[$norm.Count - 1] -ceq '---')) { $norm.RemoveAt($norm.Count - 1) }
        $sections.Add([pscustomobject]@{ Heading = $norm[0]; Start = $start; End = $end; Digest = (Get-InstructionDigest -Text ($norm -join [string][char]10)) })
    }
    return [pscustomobject]@{ Lines = $lines; Sections = $sections; Fenced = $fences.Fenced; FenceOpen = $fences.Open }
}
# What an update changes in one instruction file's text. A section under one of the four headings whose digest is listed is
# removed whole: its heading through the line before the next level-2 heading, which is the hashed text plus only empty and
# '---' lines. One whose digest is not listed is kept and named in Differs. Inside the Boy Scout Rule section, outside a fence,
# an item whose text after its list number is listed gets the replacement after that same number, its CR kept. Every other
# line stays as it is. A removal that reaches the end of the file also drops the empty lines it leaves last and one '---'
# separator an empty line sets apart above them, and the file keeps its final line break, or its lack of one. With KeepSections nothing is removed or named. Nothing at all is
# decided while a fence is open at the end (FenceOpen). In the Boy Scout Rule section an item listed in BoyScoutItems gets its successor after
# its own number (Reworded), and a whole line listed in BoyScoutLines its successor (RewordedLines) or goes with one empty line when it
# stood between two (DroppedLines), except one a line the framework did not ship hangs on (Test-BoyScoutLedgerLine): right under it,
# or, for a paragraph line that is neither an item nor a heading, right above it. That line stays and is named in HungKept. In
# Common Tasks a '- `slug`' line of a retired skill goes when it is listed and the slug is in GoneSkills (SkillLinesRemoved); one
# that is not is named in SkillLinesKept, 'skill' when a SKILL.md remains, else 'differs'. Both line clean-ups stop at the first
# line outside a fence that starts with '# ': the section digests still run to the next '## ', but text under a team's own
# level-1 heading is not the section's.
function Test-BoyScoutLedgerLine {
    param([AllowEmptyString()][string]$Core, [Parameter(Mandatory = $true)]$Superseded)
    $item = [regex]::Match($Core, '^\d+\.\s+(.*)$')
    if ($item.Success) {
        $digest = Get-InstructionDigest -Text $item.Groups[1].Value
        if ($Superseded.Lines.ContainsKey($digest) -or $Superseded.BoyScoutItems.ContainsKey($digest)) { return $true }
    }
    return $Superseded.BoyScoutLines.ContainsKey((Get-InstructionDigest -Text $Core))
}
function Get-SupersededCleanup {
    param([AllowEmptyString()][string]$Text, [Parameter(Mandatory = $true)]$Superseded, [switch]$KeepSections, [string[]]$GoneSkills = @())
    $parsed = Get-InstructionSections -Text $Text
    $result = [pscustomobject]@{
        Text = $Text; FenceOpen = $parsed.FenceOpen
        Removed = New-Object System.Collections.Generic.List[string]
        Differs = New-Object System.Collections.Generic.List[string]
        Replaced = New-Object System.Collections.Generic.List[string]
        Reworded = New-Object System.Collections.Generic.List[string]
        RewordedLines = 0; DroppedLines = 0
        HungKept = New-Object System.Collections.Generic.List[string]
        SkillLinesRemoved = New-Object System.Collections.Generic.List[string]
        SkillLinesKept = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    }
    if ($parsed.FenceOpen) { return $result }
    $lines = $parsed.Lines
    $out = [string[]]$lines.Clone()
    $drop = New-Object 'bool[]' $lines.Length
    $toEnd = $false
    foreach ($section in $parsed.Sections) {
        $name = @($Superseded.Sections.Keys | Where-Object { $section.Heading -ceq "## $_" })
        if ($name.Count -eq 1) {
            if ($KeepSections) { continue }
            if (-not $Superseded.Sections[$name[0]].Contains($section.Digest)) { $result.Differs.Add($name[0]); continue }
            for ($i = $section.Start; $i -lt $section.End; $i++) { $drop[$i] = $true }
            $result.Removed.Add($name[0])
            if ($section.End -eq $lines.Length) { $toEnd = $true }
            continue
        }
        # The line clean-up of a section stops at a level-1 heading outside a fence: text under a team's own '# ' heading is
        # not the section's, although the section digests above read up to the next '## '.
        $end = $section.End
        for ($i = $section.Start + 1; $i -lt $section.End; $i++) {
            if (-not $parsed.Fenced[$i] -and $lines[$i].StartsWith('# ', [StringComparison]::Ordinal)) { $end = $i; break }
        }
        if ($section.Heading -ceq '## Common Tasks') {
            for ($i = $section.Start + 1; $i -lt $end; $i++) {
                if ($parsed.Fenced[$i]) { continue }
                $core = Get-InstructionLineCore -Line $lines[$i]
                $named = [regex]::Match($core, '^- `([a-z0-9-]+)`')
                if (-not $named.Success -or -not $Superseded.RetiredSkillLines.ContainsKey($named.Groups[1].Value)) { continue }
                $slug = $named.Groups[1].Value
                if ($GoneSkills -cnotcontains $slug) { $result.SkillLinesKept[$slug] = 'skill'; continue }
                if (-not $Superseded.RetiredSkillLines[$slug].Contains((Get-InstructionDigest -Text $core))) { $result.SkillLinesKept[$slug] = 'differs'; continue }
                $drop[$i] = $true
                $result.SkillLinesRemoved.Add($slug)
            }
            continue
        }
        if ($section.Heading -cne '## Boy Scout Rule') { continue }
        for ($i = $section.Start + 1; $i -lt $end; $i++) {
            if ($parsed.Fenced[$i]) { continue }
            $core = Get-InstructionLineCore -Line $lines[$i]
            $cr = if ($lines[$i].EndsWith([string][char]13, [StringComparison]::Ordinal)) { [string][char]13 } else { '' }
            $item = [regex]::Match($core, '^(\d+\.\s+)(.*)$')
            # A line the framework did not ship, right under this one, that continues it or hangs on it: not empty, a heading, an
            # unindented list item or a line the ledger lists. Rewording or dropping this line would change what that one means.
            $hang = $null
            if ($i + 1 -lt $end) {
                $next = Get-InstructionLineCore -Line $lines[$i + 1]
                if ($next.Length -gt 0 -and ($parsed.Fenced[$i + 1] -or $next -cmatch '^\s' -or $next -cnotmatch '^(#{1,6}(\s|$)|(\d+\.|[-*+])\s)') -and
                    -not (Test-BoyScoutLedgerLine -Core $next -Superseded $Superseded)) { $hang = $next.Trim() }
            }
            $label = if ($item.Success) { "item $($item.Groups[1].Value.Trim().TrimEnd('.'))" } else { "the line '$(if ($core.Length -gt 40) { $core.Substring(0, 40) + '...' } else { $core })'" }
            if ($hang -and $hang.Length -gt 40) { $hang = $hang.Substring(0, 40) + '...' }
            if ($item.Success) {
                $digest = Get-InstructionDigest -Text $item.Groups[2].Value
                if ($Superseded.Lines.ContainsKey($digest)) {
                    if ($hang) { $result.HungKept.Add("$label (under it: '$hang')"); continue }
                    $out[$i] = $item.Groups[1].Value + $Superseded.Lines[$digest] + $cr
                    $result.Replaced.Add($item.Groups[1].Value.Trim().TrimEnd('.'))
                    continue
                }
                if ($Superseded.BoyScoutItems.ContainsKey($digest)) {
                    if ($hang) { $result.HungKept.Add("$label (under it: '$hang')"); continue }
                    $out[$i] = $item.Groups[1].Value + $Superseded.BoyScoutItems[$digest] + $cr
                    $result.Reworded.Add($item.Groups[1].Value.Trim().TrimEnd('.'))
                    continue
                }
            }
            $digest = Get-InstructionDigest -Text $core
            if (-not $Superseded.BoyScoutLines.ContainsKey($digest)) { continue }
            if ($hang) { $result.HungKept.Add("$label (under it: '$hang')"); continue }
            # A shipped paragraph line (not an item, not a heading) a line the framework did not ship leads into, right above it
            # in the section with no empty line between: not empty, fenced, a heading or a line the ledger lists.
            if (-not $item.Success -and $core -cnotmatch '^#{1,6}(\s|$)' -and $i - 1 -gt $section.Start -and -not $parsed.Fenced[$i - 1]) {
                $above = Get-InstructionLineCore -Line $lines[$i - 1]
                if ($above.Length -gt 0 -and $above -cnotmatch '^#{1,6}(\s|$)' -and -not (Test-BoyScoutLedgerLine -Core $above -Superseded $Superseded)) {
                    $above = $above.Trim()
                    if ($above.Length -gt 40) { $above = $above.Substring(0, 40) + '...' }
                    $result.HungKept.Add("$label (above it: '$above')"); continue
                }
            }
            if ($null -ne $Superseded.BoyScoutLines[$digest]) {
                $out[$i] = $Superseded.BoyScoutLines[$digest] + $cr
                $result.RewordedLines++
                continue
            }
            # A line that goes takes one empty line with it when it stood between two, so no double gap is left.
            $drop[$i] = $true
            $result.DroppedLines++
            if ($i + 1 -lt $end -and $i -gt $section.Start -and (Get-InstructionLineCore -Line $lines[$i - 1]).Length -eq 0 -and (Get-InstructionLineCore -Line $lines[$i + 1]).Length -eq 0 -and -not $parsed.Fenced[$i + 1]) {
                $drop[$i + 1] = $true
            }
        }
    }
    if ($result.Removed.Count -eq 0 -and $result.Replaced.Count -eq 0 -and $result.Reworded.Count -eq 0 -and $result.RewordedLines -eq 0 -and
        $result.DroppedLines -eq 0 -and $result.SkillLinesRemoved.Count -eq 0) { return $result }
    $kept = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $out.Length; $i++) { if (-not $drop[$i]) { $kept.Add($out[$i]) } }
    if ($toEnd) {
        # Only what the removal leaves last goes: empty lines, and one '---' separator with an empty line above it. A '---'
        # right under a line of text underlines a heading, and the first two '---' lines of a file may bound its front matter.
        $frontClose = -1
        if ($kept.Count -gt 0 -and (Get-InstructionLineCore -Line $kept[0]) -ceq '---') {
            for ($j = 1; $j -lt $kept.Count; $j++) { if ((Get-InstructionLineCore -Line $kept[$j]) -ceq '---') { $frontClose = $j; break } }
        }
        while ($kept.Count -gt 0 -and (Get-InstructionLineCore -Line $kept[$kept.Count - 1]).Length -eq 0) { $kept.RemoveAt($kept.Count - 1) }
        $last = $kept.Count - 1
        if ($last -gt 0 -and $last -ne $frontClose -and (Get-InstructionLineCore -Line $kept[$last]) -ceq '---' -and (Get-InstructionLineCore -Line $kept[$last - 1]).Length -eq 0) {
            $kept.RemoveAt($last)
            while ($kept.Count -gt 0 -and (Get-InstructionLineCore -Line $kept[$kept.Count - 1]).Length -eq 0) { $kept.RemoveAt($kept.Count - 1) }
        }
        if ($kept.Count -gt 0) {
            $last = $kept[$kept.Count - 1]
            if ($Text.EndsWith([string][char]10, [StringComparison]::Ordinal)) { $kept.Add('') }
            elseif ($last.EndsWith([string][char]13, [StringComparison]::Ordinal)) { $kept[$kept.Count - 1] = $last.Substring(0, $last.Length - 1) }
        }
    }
    $result.Text = $kept -join [string][char]10
    return $result
}
# What an update changes in one file's text for the old seed lines the ledger lists for it (Read-SupersededSeedLines). A place
# runs from the top of the file to the first '## ' heading outside a code fence (place ''), or from its heading to the next
# one and, like the Boy Scout clean-up, no further than a line outside a fence that starts with '# '. In its place and outside
# a fence, a line whose digest is listed gets its successor, each successor line ending as the old line did, or goes, with one
# empty line when it stood between two. Every other byte stays. A line whose entry has the guard is kept and named in HungKept
# when a line the ledger does not list hangs on it, as Get-SupersededCleanup decides it for a Boy Scout line: right under it,
# or right above it when it is a paragraph line; a successor that only puts a current name for a retired one is written
# whatever is around it. Nothing is decided while a fence is open at the end (Get-InstructionSections).
function Get-SeedLineCleanup {
    param([AllowEmptyString()][string]$Text, [AllowEmptyCollection()][object[]]$Entries)
    $parsed = Get-InstructionSections -Text $Text
    $result = [pscustomobject]@{
        Text = $Text; Changed = 0; Dropped = 0; Copied = 0; HungCopied = 0; HungDropped = 0
        About = New-Object System.Collections.Generic.List[string]
        Places = New-Object System.Collections.Generic.List[string]
        HungKept = New-Object System.Collections.Generic.List[string]
    }
    if ($parsed.FenceOpen -or $Entries.Count -eq 0) { return $result }
    $lines = $parsed.Lines
    $listed = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($entry in $Entries) { [void]$listed.Add($entry.Digest) }
    $regions = New-Object System.Collections.Generic.List[object]
    $regions.Add([pscustomobject]@{ Place = ''; First = 0; End = $(if ($parsed.Sections.Count -gt 0) { $parsed.Sections[0].Start } else { $lines.Length }) })
    foreach ($section in $parsed.Sections) {
        $end = $section.End
        for ($i = $section.Start + 1; $i -lt $section.End; $i++) {
            if (-not $parsed.Fenced[$i] -and $lines[$i].StartsWith('# ', [StringComparison]::Ordinal)) { $end = $i; break }
        }
        $regions.Add([pscustomobject]@{ Place = $section.Heading; First = $section.Start + 1; End = $end })
    }
    $out = [string[]]$lines.Clone()
    $drop = New-Object 'bool[]' $lines.Length
    $short = { param([string]$Line) $Line = $Line.Trim(); if ($Line.Length -gt 40) { $Line.Substring(0, 40) + '...' } else { $Line } }
    foreach ($region in $regions) {
        $byDigest = @{}
        foreach ($entry in $Entries) { if ($entry.Place -ceq $region.Place) { $byDigest[$entry.Digest] = $entry } }
        if ($byDigest.Count -eq 0) { continue }
        $where = if ($region.Place -ceq '') { '' } else { " under $($region.Place.Substring(3))" }
        for ($i = $region.First; $i -lt $region.End; $i++) {
            if ($parsed.Fenced[$i]) { continue }
            $core = Get-InstructionLineCore -Line $lines[$i]
            $entry = $byDigest[(Get-InstructionDigest -Text $core)]
            if ($null -eq $entry) { continue }
            $cr = if ($lines[$i].EndsWith([string][char]13, [StringComparison]::Ordinal)) { [string][char]13 } else { '' }
            if ($entry.Guard) {
                # The Boy Scout clean-up's test, applied atomically across contiguous wrapped paragraph lines in the same
                # place so a sibling line hanging above or below a wrapped template sentence keeps the entire sentence
                # intact (never half-rewritten or truncated). Non-paragraph list items stay single-line so adjacent
                # bullets never freeze each other. For blockquote lines, a bare '>' separator directly above is blank.
                $isPara = $core -cnotmatch '^(#{1,6}(\s|$)|(\d+\.|[-*+])\s)'
                $isQuote = $core.StartsWith('>', [StringComparison]::Ordinal)
                $runStart = $i; $runEnd = $i
                if ($isPara -and -not $isQuote) {
                    while ($runStart - 1 -ge $region.First -and -not $parsed.Fenced[$runStart - 1]) {
                        $prevCore = Get-InstructionLineCore -Line $lines[$runStart - 1]
                        if ($prevCore.Length -eq 0 -or $prevCore.StartsWith('>', [StringComparison]::Ordinal) -or
                            $prevCore -cmatch '^(#{1,6}(\s|$)|(\d+\.|[-*+])\s)' -or
                            $null -eq $byDigest[(Get-InstructionDigest -Text $prevCore)]) { break }
                        $runStart--
                    }
                    while ($runEnd + 1 -lt $region.End -and -not $parsed.Fenced[$runEnd + 1]) {
                        $nextCore = Get-InstructionLineCore -Line $lines[$runEnd + 1]
                        if ($nextCore.Length -eq 0 -or $nextCore.StartsWith('>', [StringComparison]::Ordinal) -or
                            $nextCore -cmatch '^(#{1,6}(\s|$)|(\d+\.|[-*+])\s)' -or
                            $null -eq $byDigest[(Get-InstructionDigest -Text $nextCore)]) { break }
                        $runEnd++
                    }
                }
                $hang = $null
                if ($runEnd + 1 -lt $region.End) {
                    $next = Get-InstructionLineCore -Line $lines[$runEnd + 1]
                    if ($next.Length -gt 0 -and ($parsed.Fenced[$runEnd + 1] -or $next -cmatch '^\s' -or $next -cnotmatch '^(#{1,6}(\s|$)|(\d+\.|[-*+])\s)') -and
                        -not $listed.Contains((Get-InstructionDigest -Text $next))) { $hang = "under it: '$(& $short $next)'" }
                }
                if (-not $hang -and $isPara -and $runStart - 1 -ge $region.First -and -not $parsed.Fenced[$runStart - 1]) {
                    $above = Get-InstructionLineCore -Line $lines[$runStart - 1]
                    $aboveIsBlank = ($above.Length -eq 0) -or ($isQuote -and $above -ceq '>')
                    if (-not $aboveIsBlank -and $above -cnotmatch '^#{1,6}(\s|$)' -and -not $listed.Contains((Get-InstructionDigest -Text $above))) { $hang = "above it: '$(& $short $above)'" }
                }
                if ($hang) { $result.HungKept.Add("the line '$(& $short $core)'$where ($hang)"); if ($entry.Copied) { $result.HungCopied++ }; if ($null -eq $entry.Replacement) { $result.HungDropped++ }; continue }
            }
            if ($null -ne $entry.Replacement) {
                $out[$i] = @($entry.Replacement.Split([char]10) | ForEach-Object { $_ + $cr }) -join [string][char]10
            } else {
                $drop[$i] = $true
                $result.Dropped++
                if ($i + 1 -lt $region.End -and $i -gt $region.First -and (Get-InstructionLineCore -Line $lines[$i - 1]).Length -eq 0 -and
                    (Get-InstructionLineCore -Line $lines[$i + 1]).Length -eq 0 -and -not $parsed.Fenced[$i + 1]) { $drop[$i + 1] = $true }
                elseif ($core.StartsWith('>', [StringComparison]::Ordinal) -and $i -gt $region.First -and -not $parsed.Fenced[$i - 1] -and
                    (Get-InstructionLineCore -Line $lines[$i - 1]) -ceq '>' -and
                    ($i + 1 -ge $region.End -or (Get-InstructionLineCore -Line $lines[$i + 1]).Length -eq 0)) { $drop[$i - 1] = $true }
            }
            if ($entry.Copied) { $result.Copied++ }
            $result.Changed++
            if (-not $result.About.Contains($entry.About)) { $result.About.Add($entry.About) }
            if (-not $result.Places.Contains($region.Place)) { $result.Places.Add($region.Place) }
        }
    }
    if ($result.Changed -eq 0) { return $result }
    $kept = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $out.Length; $i++) { if (-not $drop[$i]) { $kept.Add($out[$i]) } }
    $result.Text = $kept -join [string][char]10
    return $result
}

function Compare-ReleaseVersion {
    param([string]$Left, [string]$Right)
    if ($Left -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$' -or $Right -notmatch '^[0-9]+\.[0-9]+\.[0-9]+$') {
        throw "versions must use release SemVer form X.Y.Z (installed='$Left', incoming='$Right')"
    }
    $a = $Left.Split('.'); $b = $Right.Split('.')
    for ($i = 0; $i -lt 3; $i++) {
        $an = $a[$i].TrimStart('0'); if ($an.Length -eq 0) { $an = '0' }
        $bn = $b[$i].TrimStart('0'); if ($bn.Length -eq 0) { $bn = '0' }
        if ($an.Length -lt $bn.Length) { return -1 }
        if ($an.Length -gt $bn.Length) { return 1 }
        $cmp = [StringComparer]::Ordinal.Compare($an, $bn)
        if ($cmp -lt 0) { return -1 }; if ($cmp -gt 0) { return 1 }
    }
    return 0
}

# A caller's pathspec switches change what every pathspec below means: GIT_LITERAL_PATHSPECS reads a ':(literal)' or
# ':(icase)' prefix as part of the file name, so it matches nothing. Every git this installer runs goes without them,
# and the caller's environment is left as it was.
$script:GitPathspecSwitches = @('GIT_LITERAL_PATHSPECS', 'GIT_GLOB_PATHSPECS', 'GIT_NOGLOB_PATHSPECS', 'GIT_ICASE_PATHSPECS')
# One git command in the framework clone, bounded by the check's shared deadline so that no remote can
# hold the install: stdin is closed, Git's own prompts are off (terminal, Git Credential Manager, askpass),
# and at the deadline the process tree is killed, prompt or not. $null means git could not be run.
function Invoke-SourceGit {
    param([Parameter(Mandatory = $true)][string]$GitPath, [Parameter(Mandatory = $true)][string]$Directory,
        [Parameter(Mandatory = $true)][datetime]$Deadline, [Parameter(Mandatory = $true)][string[]]$Arguments)
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $GitPath
        # Windows command-line quoting: a quote is escaped, and backslashes before a quote or at the end (a
        # drive-root clone, as a subst drive gives) are doubled, so no argument can split or run into another.
        $psi.Arguments = ((@('-C', $Directory) + $Arguments | ForEach-Object { '"' + (($_ -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"' }) -join ' ')
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
        $psi.EnvironmentVariables['GIT_TERMINAL_PROMPT'] = '0'
        $psi.EnvironmentVariables['GCM_INTERACTIVE'] = 'never'
        # Empty, not absent: git then also skips core.askPass and SSH_ASKPASS.
        $psi.EnvironmentVariables['GIT_ASKPASS'] = ''
        $psi.EnvironmentVariables['SSH_ASKPASS_REQUIRE'] = 'never'
        foreach ($name in $script:GitPathspecSwitches) { [void]$psi.EnvironmentVariables.Remove($name) }
        $proc = [System.Diagnostics.Process]::Start($psi)
        $proc.StandardInput.Close()
        $stdout = $proc.StandardOutput.ReadToEndAsync()
        $stderr = $proc.StandardError.ReadToEndAsync()
    } catch { return $null }
    # The stream reads share the deadline: a child git leaves behind can hold the pipes after git exits.
    try {
        $done = $proc.WaitForExit([int][Math]::Max(0, ($Deadline - [DateTime]::UtcNow).TotalMilliseconds)) -and
            [System.Threading.Tasks.Task]::WaitAll([System.Threading.Tasks.Task[]]@($stdout, $stderr),
                [int][Math]::Max(0, ($Deadline - [DateTime]::UtcNow).TotalMilliseconds))
    } catch { $done = $false }
    if (-not $done) {
        $ErrorActionPreference = 'Continue'
        try { & taskkill.exe /T /F /PID $proc.Id *> $null } catch { }
        try { if (-not $proc.HasExited) { $proc.Kill() } } catch { }
        return [pscustomobject]@{ TimedOut = $true; ExitCode = $null; Output = '' }
    }
    return [pscustomobject]@{ TimedOut = $false; ExitCode = $proc.ExitCode; Output = $stdout.Result.Trim() }
}

# Is the framework clone this copy sits in out of date? A clone left behind installs an old release,
# and nothing later says so. The remote is read with one ls-remote, no object is looked up that the
# clone may lack (in a partial clone that fetches it), and the whole check has 10 seconds.
# State is current, outdated, unchecked or skipped; only current is reported as checked.
function Get-SourceFreshness {
    $unchecked = { param([string]$Why) [pscustomobject]@{ State = 'unchecked'; Detail = $Why; Update = $null } }
    if ($env:ATL_SOURCE_CHECK -eq 'off') { return [pscustomobject]@{ State = 'skipped'; Detail = 'not checked (ATL_SOURCE_CHECK=off)'; Update = $null } }
    foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE')) {
        if (-not [string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable($name, 'Process'))) { return & $unchecked "Git routing variable $name is set" }
    }
    $git = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($git.Count -eq 0) { return & $unchecked 'Git was not found' }
    $gitPath = [string]$git[0].Source
    $deadline = [DateTime]::UtcNow.AddSeconds(10)
    # Only a clone of the framework itself, which tracks this copy at dist/<stack>/ beside the root
    # dispatcher and the installer's source: a copy inside another repository would otherwise be judged
    # by that repository's tags and branches, and told to update that repository.
    $tracked = Invoke-SourceGit -GitPath $gitPath -Directory $src -Deadline $deadline -Arguments @('ls-files', '--full-name', '--error-unmatch', '--',
        'scripts/install.ps1', '../../install.ps1', '../../src/core/scripts/install.ps1')
    $top = Invoke-SourceGit -GitPath $gitPath -Directory $src -Deadline $deadline -Arguments @('rev-parse', '--show-toplevel')
    if (-not $tracked -or $tracked.ExitCode -ne 0 -or @($tracked.Output -split "`n")[0] -notmatch '^dist/[^/]+/scripts/install\.ps1$' -or
        -not $top -or $top.ExitCode -ne 0 -or -not $top.Output) {
        return & $unchecked "this copy is not tracked at dist/$(Split-Path -Leaf $src)/ of a Git clone of the framework"
    }
    # The clone as Git resolved it: a copy reached through a link or junction belongs to the clone it points into.
    $clone = [IO.Path]::GetFullPath($top.Output)
    $remote = 'origin'; $branch = $null
    $head = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('symbolic-ref', '--quiet', 'HEAD')
    if ($head -and $head.ExitCode -eq 0 -and $head.Output -cmatch '^refs/heads/(.+)$') {
        $local = $Matches[1]
        $upstreamRemote = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('config', '--get', "branch.$local.remote")
        $upstreamBranch = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('config', '--get', "branch.$local.merge")
        # A remote name only: a URL configured here could carry a credential into the messages below.
        if ($upstreamRemote -and $upstreamRemote.ExitCode -eq 0 -and $upstreamRemote.Output -match '^[\w.-]+$' -and $upstreamRemote.Output -ne '.' -and
            $upstreamBranch -and $upstreamBranch.ExitCode -eq 0 -and $upstreamBranch.Output) {
            $remote = $upstreamRemote.Output; $branch = $upstreamBranch.Output
        }
    }
    # Without --refs an annotated tag is listed twice: its own object, and the commit it names as <tag>^{}.
    $query = @('ls-remote', $remote, 'refs/tags/v*')
    if ($branch) { $query += $branch }
    $listing = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments $query
    if (-not $listing) { return & $unchecked 'Git could not be run' }
    if ($listing.TimedOut) { return & $unchecked "git ls-remote $remote did not finish within 10 seconds" }
    if ($listing.ExitCode -ne 0) { return & $unchecked "git ls-remote $remote failed (exit $($listing.ExitCode))" }
    $tips = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($line in ($listing.Output -split "`n")) {
        $fields = $line.Trim() -split "`t"
        if ($fields.Count -eq 2) { $tips[$fields[1]] = $fields[0] }
    }
    $newest = $null
    foreach ($ref in $tips.Keys) {
        if ($ref -cmatch '^refs/tags/v([0-9]+\.[0-9]+\.[0-9]+)$') {
            $release = $Matches[1]
            if (-not $newest -or (Compare-ReleaseVersion -Left $release -Right $newest) -gt 0) { $newest = $release }
        }
    }
    $stale = New-Object System.Collections.Generic.List[string]
    $fresh = New-Object System.Collections.Generic.List[string]
    $unknown = $null
    $update = "git -C `"$clone`" fetch --tags $remote, then git -C `"$clone`" checkout v$newest"
    if ($newest -and (Compare-ReleaseVersion -Left $newest -Right $incomingVersion) -gt 0) { $stale.Add("$remote has release v$newest and this copy is v$incomingVersion") }
    elseif ($newest) { $fresh.Add("no release newer than v$incomingVersion") }
    if ($branch -and $tips.ContainsKey($branch)) {
        $tracking = "$remote/$($branch -replace '^refs/heads/', '')"
        # The tip is looked up only when it is HEAD or the tip this clone last fetched: any other tip is new
        # to the clone, and looking it up would make a partial clone fetch it.
        $headTip = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD')
        $fetched = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('rev-parse', '--verify', '--quiet', '@{upstream}')
        if (-not $headTip -or $headTip.TimedOut -or -not $fetched -or $fetched.TimedOut) { $unknown = "could not tell whether this checkout is behind $tracking" }
        elseif ($headTip.ExitCode -eq 0 -and $headTip.Output -eq $tips[$branch]) { $fresh.Add("not behind $tracking") }
        elseif ($fetched.ExitCode -ne 0 -or $fetched.Output -ne $tips[$branch]) {
            $stale.Add("$tracking has commits this checkout has not fetched"); $update = "git -C `"$clone`" pull"
        } else {
            $count = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('rev-list', '--count', "HEAD..$($tips[$branch])")
            if (-not $count -or $count.ExitCode -ne 0 -or $count.Output -notmatch '^[0-9]+$') { $unknown = "could not tell whether this checkout is behind $tracking" }
            elseif ([int]$count.Output -eq 0) { $fresh.Add("not behind $tracking") }
            else { $stale.Add("this checkout is $($count.Output) commit$(if ([int]$count.Output -ne 1) { 's' }) behind $tracking"); $update = "git -C `"$clone`" pull" }
        }
    }
    if ($stale.Count -gt 0) { return [pscustomobject]@{ State = 'outdated'; Detail = ($stale -join '; '); Update = $update } }
    if ($unknown) { return & $unchecked $unknown }
    if ($fresh.Count -eq 0) { return & $unchecked "$remote has no vX.Y.Z release tag, and this checkout tracks none of its branches" }
    # A checkout that is not at its version's release tag, as a branch is between releases, holds unreleased work under
    # the last release's version number, and "no release newer" alone read as "this is that release". The remote's tag
    # decides, by the commit it names: a clone may lack the tag (--no-tags) or hold its own under that name. Only HEAD is
    # looked up here. The checkout command is the one built above, printed when it names this version.
    $detail = "checked against ${remote}: $($fresh -join ', ')"
    $releaseTag = "refs/tags/v$incomingVersion"
    $releaseCommit = if ($tips.ContainsKey("$releaseTag^{}")) { $tips["$releaseTag^{}"] } elseif ($tips.ContainsKey($releaseTag)) { $tips[$releaseTag] } else { $null }
    $here = Invoke-SourceGit -GitPath $gitPath -Directory $clone -Deadline $deadline -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD')
    if (-not $releaseCommit) { $detail += "; but $remote has no v$incomingVersion release tag, so this checkout is not a release from it" }
    elseif (-not $here -or $here.TimedOut -or $here.ExitCode -ne 0 -or -not $here.Output) { $detail += "; could not tell whether this checkout is at the v$incomingVersion release tag" }
    elseif ($here.Output -cne $releaseCommit) {
        $detail += "; but this checkout is not at the v$incomingVersion release tag, so it may hold unreleased changes under that version number"
        if ($newest -ceq $incomingVersion) { $detail += " (for the release itself: $update)" }
    }
    return [pscustomobject]@{ State = 'current'; Detail = $detail; Update = $null }
}
# Template-repo meta files that must never land in (or overwrite their namesakes in) a consumer repo.
$metaFiles = @('.git', '.template-repo', 'README.md', 'CHANGELOG.md', '.gitignore', '.gitattributes')
# Composition reads this declarative set from the installer. It is intentionally explicit so
# install.ps1 remains the single ownership-policy authority while a test can pin the complete set.
$excludedFromInstall = @('.git', '.template-repo', 'README.md', 'CHANGELOG.md', '.gitignore', '.gitattributes',
    'scripts/install.ps1', '.github/workflows/template-ci.yml')

# Consumer files the copy below would otherwise clobber. Update skips them directly; brownfield
# archives them unless the copy-if-absent policy below keeps the live path for in-place screening.
$protected = @('CLAUDE.md', 'AGENTS.md', 'TECH_DEBT.md', 'SECURITY_FINDINGS.md', 'LEARNINGS.md',
    'FRAMEWORK-CONTEXT.md', '.github/copilot-instructions.md', 'docs/ARCHITECTURE.md',
    'docs/architecture-decisions.md', 'docs/wiki/INDEX.md', '.claude/guard-allowlist.txt')
# Persistent state is copied only when absent. The composer reads this policy from both installer
# PowerShell installer authority and emits it as consumer-owned/protected in framework-ownership.json.
$persistentCopyIfAbsent = @(
    '.claude/ai-audit.log'
)
# These are never bulk-replaced, so brownfield must not archive them merely because the incoming
# ownership manifest lists them. The audit entry remains the separately composer-verified
# persistent policy above.
$copyIfAbsent = $persistentCopyIfAbsent + @(
    'docs/wiki/INDEX.md', 'docs/ARCHITECTURE.md', 'docs/architecture-decisions.md', '.claude/guard-allowlist.txt'
)
# Only GitHub Actions runs this workflow, and no other framework file reads it, so a team on other CI (Bitbucket with
# Bamboo or Jenkins) may delete it. An update leaves it deleted when the previous manifest says the framework wrote it.
$staysDeletedOnUpdate = @('.github/workflows/docs-sync-check.yml')

# Signals that the target already has AI tooling and therefore needs /adopt, not /bootstrap. A shipped
# path that collides with an existing file selects brownfield as well.
$adoptionSignals = @('CLAUDE.md', '.claude/CLAUDE.md', 'AGENTS.md', 'GEMINI.md', '.cursorrules', '.cursor/rules',
    '.clinerules', '.windsurfrules', '.roomodes', '.aider.conf.yml', '.continue',
    '.github/copilot-instructions.md', '.github/instructions', '.github/chatmodes',
    '.github/skills',
    'docs/adr', 'docs/decisions', 'ARCHITECTURE.md', 'docs/ARCHITECTURE.md', 'CODEMAP.md',
    'CONVENTIONS.md', 'docs/CONVENTIONS.md', 'TECH_DEBT.md', 'TODO.md', 'BACKLOG.md',
    'docs/wiki/INDEX.md')

$updateMode = Test-Path -LiteralPath (Join-Path $tgt '.claude/framework-version.json')
if ($Reinstall -and $AllowDirtyTree) {
    [Console]::Error.WriteLine('ERROR: -Reinstall cannot be combined with -AllowDirtyTree: a reinstall deletes the old framework files and writes no backup, so a clean Git tree, whose last commit holds them, is the only way back. Commit or stash your changes, then re-run with -Reinstall alone. Nothing was changed.')
    exit 4
}
if ($Reinstall -and -not $updateMode) {
    [Console]::Error.WriteLine('ERROR: -Reinstall applies only to an existing install (one with .claude/framework-version.json), and this target has none. Run the installer without -Reinstall. Nothing was changed.')
    exit 4
}
$detected = @()
if (-not $updateMode) {
    $detected = @($adoptionSignals | Where-Object { Test-Path -LiteralPath (Join-Path $tgt $_) })
}

# The incoming manifest inventories installed files; the separately authored retirement ledger is
# the only stale-path deletion authority. Validate both before any target mutation.
$incomingManifest = Join-Path $src 'framework-ownership.json'
try {
    $incoming = Read-OwnershipManifest -Path $incomingManifest -Label 'incoming framework ownership manifest'
    $incomingPaths = @($incoming.Entries | ForEach-Object { [string]$_.path })
    foreach ($relative in $incomingPaths) {
        if (-not (Test-Path -LiteralPath (Join-Path $src $relative) -PathType Leaf)) { throw "incoming manifest path '$relative' is not a shipped file" }
    }
    $retirementLedger = Read-RetirementLedger -Path (Join-Path $src 'framework-retirements.json')
    foreach ($retiredPath in $retirementLedger.Keys) {
        if ($incoming.ByPath.ContainsKey($retiredPath)) { throw "retirement '$retiredPath' is still present in the incoming ownership manifest" }
    }
    $supersededText = Read-SupersededInstructionText -Path (Join-Path $src 'framework-retirements.json')
    $retiredCopilot = Read-RetiredCopilotInstructions -Path (Join-Path $src 'framework-retirements.json')
    $retiredClaude = Read-RetiredClaudeStub -Path (Join-Path $src 'framework-retirements.json')
    if ($null -ne $retiredClaude -and $incoming.ByPath.ContainsKey($retiredClaude.Path)) { throw "retired '$($retiredClaude.Path)' is still present in the incoming ownership manifest" }
    if ($null -ne $retiredCopilot -and $incoming.ByPath.ContainsKey($retiredCopilot.Path)) { throw "retired '$($retiredCopilot.Path)' is still present in the incoming ownership manifest" }
    $supersededSeeds = Read-SupersededSeedFiles -Path (Join-Path $src 'framework-retirements.json') -Allowed @($protected | Where-Object { $_ -cnotin @('CLAUDE.md', 'AGENTS.md', '.github/copilot-instructions.md') })
    $supersededLines = Read-SupersededSeedLines -Path (Join-Path $src 'framework-retirements.json') -Allowed @($protected | Where-Object { $_ -cnotin @('CLAUDE.md', '.github/copilot-instructions.md') })
} catch {
    [Console]::Error.WriteLine("ERROR: Cannot validate incoming framework metadata: $($_.Exception.Message)")
    exit 3
}

$incomingVersionPath = Join-Path $src '.claude/framework-version.json'
try {
    $incomingStamp = Get-Content -Raw -LiteralPath $incomingVersionPath | ConvertFrom-Json
    $incomingVersion = [string]$incomingStamp.version
    [void](Compare-ReleaseVersion -Left $incomingVersion -Right $incomingVersion)
} catch {
    [Console]::Error.WriteLine("ERROR: Cannot validate incoming framework version: $($_.Exception.Message)")
    exit 3
}
# Before the downgrade check: an outdated clone is the likelier cause of a downgrade, and updating it
# answers both.
$sourceFreshness = Get-SourceFreshness
if ($sourceFreshness.State -eq 'outdated' -and -not $AllowOutdated) {
    [Console]::Error.WriteLine("ERROR: Refusing to install from an out-of-date framework copy: $($sourceFreshness.Detail). Update it ($($sourceFreshness.Update)), then re-run; pass -AllowOutdated only to install this older copy on purpose.")
    exit 4
}
if ($updateMode) {
    try {
        $installedStamp = Get-Content -Raw -LiteralPath (Join-Path $tgt '.claude/framework-version.json') | ConvertFrom-Json
        $installedVersion = [string]$installedStamp.version
        $versionComparison = Compare-ReleaseVersion -Left $installedVersion -Right $incomingVersion
    } catch {
        [Console]::Error.WriteLine("CANT-VERIFY: Installed framework version cannot be compared safely: $($_.Exception.Message)")
        exit 4
    }
    if ($versionComparison -gt 0 -and -not $AllowDowngrade) {
        [Console]::Error.WriteLine("ERROR: Refusing framework downgrade from $installedVersion to $incomingVersion before mutation. Re-run with -AllowDowngrade only after reviewing the older release.")
        exit 4
    }
    # Both stamps name a stack: a different one is a switch, not an update. The old stack's files would stay live but
    # unowned, so no later update would refresh or remove them. A stamp without a template names no stack to compare.
    $stackChange = $null
    if ($installedStamp.template -is [string] -and $incomingStamp.template -is [string] -and
        $installedStamp.template.Length -gt 0 -and $incomingStamp.template.Length -gt 0 -and $installedStamp.template -cne $incomingStamp.template) {
        $stackChange = "$($installedStamp.template) to $($incomingStamp.template)"
        if (-not $AllowStackChange) {
            [Console]::Error.WriteLine("ERROR: Refusing to change this install's stack from $stackChange before mutation: its .claude/framework-version.json names $($installedStamp.template), and this release is $($incomingStamp.template). If the stack was a mistake, run the $($installedStamp.template) installer (the root install.ps1 reads it from the stamp when -Stack is not given). To move to $($incomingStamp.template) on purpose, re-run with -AllowStackChange: the files only the $($installedStamp.template) release ships stay in place, and no later update refreshes or removes them. Nothing was changed.")
            exit 4
        }
    }
    # Below 0.76.0 no full ownership manifest or update contract is supported for plain updates;
    # older retirement entries (e.g., 0.52.1 eval runner files) stay in the ledger for -Reinstall.
    $plainUpdateFloor = '0.76.0'
    $ledgerFloor = $null
    foreach ($ledgerEntry in $retirementLedger.Values) {
        if ($null -eq $ledgerFloor -or (Compare-ReleaseVersion -Left $ledgerEntry.Version -Right $ledgerFloor) -lt 0) { $ledgerFloor = $ledgerEntry.Version }
    }
    $effectiveFloor = if ($ledgerFloor -and (Compare-ReleaseVersion -Left $ledgerFloor -Right $plainUpdateFloor) -gt 0) { $ledgerFloor } else { $plainUpdateFloor }
    if ((Compare-ReleaseVersion -Left $installedVersion -Right $effectiveFloor) -lt 0 -and -not $Reinstall) {
        [Console]::Error.WriteLine("ERROR: Refusing to update from $installedVersion before mutation: plain updates are supported from $effectiveFloor onward; releases before $effectiveFloor lack the ownership manifest or update contract this installer requires, so an update would leave old framework files (hooks, commands, scripts and settings) beside the new ones. Re-run with -Reinstall: it deletes the old framework files Git tracks and installs this release fresh, moving AGENTS.md and CLAUDE.md to docs/pre-adoption/ for /adopt to merge into this release's format, and keeping what your team wrote in your other protected files (LEARNINGS.md, TECH_DEBT.md and the others), files Git does not track, and your own code outside the folders it clears (-WhatIf lists every file it would delete or move). It needs a clean Git tree, since your last commit is then the only copy of what it deletes. Nothing was changed.")
        exit 4
    }
}

# A shipped path already holding other bytes is consumer content the copy would overwrite, whether
# or not it looks like AI tooling and whether or not Git can see it (untracked, ignored, no
# repository), so it selects the brownfield archive. Identical bytes lose nothing and keep an
# interrupted greenfield re-run greenfield; compare them raw, never line-ending-normalized.
if (-not $updateMode) {
    foreach ($relative in $incomingPaths) {
        if ($relative -in $copyIfAbsent) { continue }
        $existing = Get-ContainedTargetPath -Relative $relative
        if (-not (Test-Path -LiteralPath $existing -PathType Leaf)) { continue }
        # Never read through a link; the brownfield preflight refuses it by name. A linked wrapper path
        # is no collision: the install keeps the link and leaves that wrapper out.
        if (Get-ReparsePointAncestor -Path $existing) {
            if ($relative -notmatch '^\.agents/skills/[a-z0-9-]+/SKILL\.md$') { $detected += $relative }
            continue
        }
        try {
            $same = [Convert]::ToBase64String([IO.File]::ReadAllBytes($existing)) -ceq
                [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $src $relative)))
        } catch {
            [Console]::Error.WriteLine("CANT-VERIFY: existing '$relative' could not be read to decide whether this install would overwrite it. Make it readable or move it aside, then re-run.")
            exit 4
        }
        if (-not $same) { $detected += $relative }
    }
}
# CLAUDE.md is both a signal and a collision: name each path once. Both lists hold fixed canonical
# names, so the case-sensitive Select-Object -Unique is enough.
$detected = @($detected | Select-Object -Unique)
$adoptMode = (-not $updateMode) -and ($detected.Count -gt 0)

# Previous ownership is consumer-mutable evidence, never deletion authority. Reconciliation is
# enabled only when the whole previous manifest is valid, and every candidate also matches bytes
# named by the incoming framework-authored ledger.
$deletePlan = New-Object System.Collections.Generic.List[string]
$keptDeleted = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$retirementPreserve = New-Object System.Collections.Generic.List[string]
$reconciliationMessages = New-Object System.Collections.Generic.List[string]
if ($updateMode) {
    $previousManifestPath = Join-Path $tgt 'framework-ownership.json'
    if ($Reinstall) {
        # The sweep below replaces the retirement plan; the previous manifest is not read.
    } elseif (-not (Test-Path -LiteralPath $previousManifestPath -PathType Leaf)) {
        $reconciliationMessages.Add('CANT-VERIFY: previous framework-ownership.json is missing; additive compatibility mode will perform no stale deletion.')
    } elseif (Get-ReparsePointAncestor -Path $previousManifestPath) {
        $reconciliationMessages.Add('CANT-VERIFY: previous framework-ownership.json traverses a reparse/symlink; additive compatibility mode will perform no stale deletion.')
    } else {
        try {
            $previous = Read-OwnershipManifest -Path $previousManifestPath -Label 'previous framework ownership manifest'
        } catch {
            $previous = $null
            $reconciliationMessages.Add("CANT-VERIFY: previous framework-ownership.json is malformed or unsafe; additive compatibility mode will perform no stale deletion. $($_.Exception.Message)")
        }
        if ($previous) {
            foreach ($retiredPath in @($retirementLedger.Keys | Sort-Object)) {
                if (-not $previous.ByPath.ContainsKey($retiredPath) -or
                    $previous.ByPath[$retiredPath] -ne 'framework-owned/overwritten' -or
                    $incoming.ByPath.ContainsKey($retiredPath) -or $retiredPath -in $persistentCopyIfAbsent) { continue }
                $candidate = Get-ContainedTargetPath -Relative $retiredPath
                # Test-Path reports a dangling reparse point as absent. Resolve the directory
                # entry itself so only a true ItemNotFound result can mean that this retirement
                # candidate is absent; every other inspection failure is preservation evidence.
                try { $candidateEntry = Get-LiteralItem -Path $candidate }
                catch [Management.Automation.ItemNotFoundException] { continue }
                catch {
                    $reconciliationMessages.Add("CANT-VERIFY: retired path '$retiredPath' could not be examined; preserving it.")
                    $retirementPreserve.Add($retiredPath)
                    continue
                }
                $reparse = Get-ReparsePointAncestor -Path $candidate
                if ($reparse) {
                    $reconciliationMessages.Add("CANT-VERIFY: retired path '$retiredPath' traverses reparse/symlink '$reparse'; preserving it.")
                    $retirementPreserve.Add($retiredPath)
                    continue
                }
                if ($candidateEntry.PSIsContainer) {
                    $reconciliationMessages.Add("CANT-VERIFY: retired path '$retiredPath' is not a regular file; preserving it.")
                    $retirementPreserve.Add($retiredPath)
                    continue
                }
                try {
                    $digest = (Get-FileHash -LiteralPath $candidate -Algorithm SHA256).Hash.ToLowerInvariant()
                    if ($digest -notin @($retirementLedger[$retiredPath].Hashes) -and $candidateEntry.Length -le 2097152) {
                        $digest = Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes($candidate))
                    }
                }
                catch {
                    $reconciliationMessages.Add("CANT-VERIFY: retired path '$retiredPath' could not be hashed; preserving it.")
                    $retirementPreserve.Add($retiredPath)
                    continue
                }
                if ($digest -notin @($retirementLedger[$retiredPath].Hashes)) {
                    $reconciliationMessages.Add("CANT-VERIFY: retired path '$retiredPath' has consumer-modified or unknown content; preserving it.")
                    $retirementPreserve.Add($retiredPath)
                    continue
                }
                $deletePlan.Add($retiredPath)
            }
        }
    }
    if ($stackChange -and $Reinstall) {
        $reconciliationMessages.Add("NOTICE: -AllowStackChange accepted for $stackChange with -Reinstall. Files only the $($installedStamp.template) release shipped outside the folders -Reinstall clears stay in place: delete the ones you do not want.")
    } elseif ($stackChange) {
        $staysNote = "They stay in place, and no later update refreshes or removes them: delete the ones you do not want."
        if ($previous) {
            [string[]]$dropped = @($previous.Entries | Where-Object { [string]$_.ownership -ceq 'framework-owned/overwritten' -and -not $incoming.ByPath.ContainsKey([string]$_.path) -and -not $retirementLedger.ContainsKey([string]$_.path) } | ForEach-Object { [string]$_.path })
            [Array]::Sort($dropped, [StringComparer]::Ordinal)
            $reconciliationMessages.Add("NOTICE: -AllowStackChange accepted for $stackChange. The $($installedStamp.template) release owned $($dropped.Count) path(s) this release does not ship: $($dropped -join ', '). $staysNote")
        } else {
            $reconciliationMessages.Add("NOTICE: -AllowStackChange accepted for $stackChange. The previous framework-ownership.json could not be used, so the paths only the $($installedStamp.template) release shipped cannot be listed. $staysNote")
        }
    }
}

# Find one named directory entry without dereferencing it. Get-Item -Force sees a dangling link
# where Test-Path reports false. A direct lookup also works when an ancestor grants traversal but
# not directory-list permission; only ItemNotFound means absence, while any other failure escapes.
function Get-GitChildEntry {
    param([Parameter(Mandatory = $true)][string]$Directory, [Parameter(Mandatory = $true)][string]$Name)
    try { return (Get-Item -Force -LiteralPath (Join-Path $Directory $Name) -ErrorAction Stop).FullName }
    catch [Management.Automation.ItemNotFoundException] { return $null }
}

function Test-GitRepositoryEvidence {
    param([Parameter(Mandatory = $true)][string]$Path)
    $current = [IO.DirectoryInfo]::new([IO.Path]::GetFullPath($Path))
    while ($null -ne $current) {
        if (Get-GitChildEntry -Directory $current.FullName -Name '.git') { return $true }
        $current = $current.Parent
    }

    # Bare repositories have no .git entry. Keep this signature deliberately strict: weakening it
    # makes ordinary directories look repository-like and turns optional Git into a prerequisite.
    $head = Get-GitChildEntry -Directory $Path -Name 'HEAD'
    $objects = Get-GitChildEntry -Directory $Path -Name 'objects'
    $refs = Get-GitChildEntry -Directory $Path -Name 'refs'
    if (-not $head -or -not $objects -or -not $refs) { return $false }
    $directory = [IO.FileAttributes]::Directory
    $headAttributes = [IO.File]::GetAttributes($head)
    $objectAttributes = [IO.File]::GetAttributes($objects)
    $refAttributes = [IO.File]::GetAttributes($refs)
    return (($headAttributes -band $directory) -eq 0 -and
        ($objectAttributes -band $directory) -ne 0 -and ($refAttributes -band $directory) -ne 0)
}

# Windows PowerShell 5.1 promotes redirected native stderr to NativeCommandError when the caller's
# preference is Stop. Keep the suppression function-local, capture stdout separately, and retain a
# nullable exit so a launch failure can never be mistaken for exit 0. Preserve the record count as
# well: a blank native stdout line normalizes to an empty string but is still non-empty status.
function Invoke-GitText {
    param([Parameter(Mandatory = $true)][string]$GitPath, [Parameter(Mandatory = $true)][string[]]$Arguments)
    $priorPreference = $ErrorActionPreference
    # The native call inherits this process's environment, so the pathspec switches are cleared around it and restored.
    $priorPathspec = @{}
    foreach ($name in $script:GitPathspecSwitches) { $priorPathspec[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
    $stdout = @()
    $exitCode = $null
    try {
        foreach ($name in $script:GitPathspecSwitches) { [Environment]::SetEnvironmentVariable($name, $null, 'Process') }
        $ErrorActionPreference = 'Continue'
        # LASTEXITCODE is maintained in the runspace's global scope. Creating a local variable here
        # shadows the value the native adapter updates and makes a successful launch look absent.
        $global:LASTEXITCODE = $null
        try {
            $stdout = @(& $GitPath @Arguments 2>$null)
            $exitCode = $global:LASTEXITCODE
        } catch {
            $stdout = @()
            $exitCode = $null
        }
    } finally {
        $ErrorActionPreference = $priorPreference
        foreach ($name in $script:GitPathspecSwitches) { [Environment]::SetEnvironmentVariable($name, $priorPathspec[$name], 'Process') }
    }
    $normalized = (@($stdout | ForEach-Object { ([string]$_).TrimEnd("`r") }) -join "`n")
    return [pscustomobject]@{
        Started = ($null -ne $exitCode)
        ExitCode = $exitCode
        Output = $normalized
        RecordCount = $stdout.Count
    }
}

# Git prints a path's bytes as UTF-8, but PowerShell decodes a captured native command with the console's code page, so
# at chcp 850 'zugänge.env' reads 'zug├ñnge.env', and Git quotes non-ASCII unless core.quotePath is false. Every path a
# leftover decision is built from is therefore read here: -z records, raw bytes decoded as UTF-8,
# stderr kept apart. Stdin is never redirected: Windows PowerShell's .NET writes the console's UTF-8 preamble into it.
# $null: Git did not start or exited outside SuccessCodes.
function ConvertTo-NativeArgument {
    param([string]$Value)
    if ($Value.Length -gt 0 -and $Value -notmatch '[\s"]') { return $Value }
    return '"' + [regex]::Replace($Value, '(\\*)("|$)', [Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value * 2 + $(if ($m.Groups[2].Value) { '\"' } else { '' }) }) + '"'
}
# The raw stdout bytes; Invoke-GitRecords splits them into -z records.
function Invoke-GitBytes {
    param([Parameter(Mandatory = $true)][string]$GitPath, [Parameter(Mandatory = $true)][string[]]$Arguments, [int[]]$SuccessCodes = @(0))
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = $GitPath
    $start.Arguments = @($Arguments | ForEach-Object { ConvertTo-NativeArgument -Value $_ }) -join ' '
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($name in $script:GitPathspecSwitches) { [void]$start.EnvironmentVariables.Remove($name) }
    try {
        $process = [Diagnostics.Process]::Start($start)
        $stderr = $process.StandardError.ReadToEndAsync()
        $bytes = New-Object IO.MemoryStream
        $process.StandardOutput.BaseStream.CopyTo($bytes)
        $process.WaitForExit()
        [void]$stderr.Result
        if ($SuccessCodes -notcontains $process.ExitCode) { return $null }
    } catch { return $null }
    return , $bytes.ToArray()
}
function Invoke-GitRecords {
    param([Parameter(Mandatory = $true)][string]$GitPath, [Parameter(Mandatory = $true)][string[]]$Arguments, [int[]]$SuccessCodes = @(0))
    $bytes = Invoke-GitBytes -GitPath $GitPath -Arguments $Arguments -SuccessCodes $SuccessCodes
    if ($null -eq $bytes) { return $null }
    return , @([Text.UTF8Encoding]::new($false).GetString($bytes).Split([char]0) | Where-Object { $_.Length -gt 0 })
}

# Every copy an update saves goes below .claude/framework-update-backup/, kept out of Git by a '*' line
# that ENDS that folder's .gitignore: the last matching line wins, so no team line before it can re-include a copy, and
# Git reads no .gitignore or .gitattributes below an excluded folder. Copies an earlier update left there where Git
# could commit them are untracked status records below the target's folder; Git prints status paths from the
# repository root, so a target in a subfolder strips its prefix first. The lists earlier updates wrote are not copies.
$script:BackupLists = @('.claude/framework-update-backup/.gitignore', '.claude/framework-update-backup/files/.gitignore', '.claude/framework-update-backup/agents-skills/.gitignore')
function Get-TargetStatus {
    param([Parameter(Mandatory = $true)][string]$GitPath)
    $prefix = Invoke-GitRecords -GitPath $GitPath -Arguments @('-C', $tgt, 'rev-parse', '--show-prefix')
    $records = Invoke-GitRecords -GitPath $GitPath -Arguments @('--no-optional-locks', '-C', $tgt, 'status', '--porcelain=v1', '-z', '--untracked-files=all')
    if ($null -eq $prefix -or $null -eq $records) { return $null }
    return [pscustomobject]@{ Records = @($records); Prefix = (@($prefix) -join '').TrimEnd([char]13, [char]10) }
}
function ConvertFrom-BackupRecord {
    param([string]$Record, [string]$Prefix)
    if (-not $Record.StartsWith('?? ', [StringComparison]::Ordinal)) { return $null }
    $path = $Record.Substring(3)
    if (-not $path.StartsWith($Prefix, [StringComparison]::OrdinalIgnoreCase)) { return $null }
    $path = $path.Substring($Prefix.Length)
    # Ignoring case: on Windows Git (core.ignorecase) a folder renamed in case is the same folder.
    if (-not $path.StartsWith('.claude/framework-update-backup/', [StringComparison]::OrdinalIgnoreCase)) { return $null }
    return $path
}
function Get-BackupResidue {
    param([Parameter(Mandatory = $true)]$Status)
    return , @($Status.Records | ForEach-Object { ConvertFrom-BackupRecord -Record $_ -Prefix $Status.Prefix } | Where-Object { $null -ne $_ -and $_ -notin $script:BackupLists })
}
# Git matches a plain pathspec by exact case, so a backup folder Git tracks as .claude/Framework-Update-Backup/ would
# slip past one; ':(icase)' matches it whatever its case.
$script:BackupPathspec = ':(icase).claude/framework-update-backup'
# The paths Git tracks below the backup folder, target-relative. '*' hides only what Git does not track, so no copy is
# ever written onto one of them: git add -A would take its new bytes. Compared ignoring case, since Windows writes either
# spelling to one file. Read once, as -z records decoded as UTF-8; empty without Git.
$script:BackupTrackedSet = $null
function Get-BackupTracked {
    if ($null -eq $script:BackupTrackedSet) {
        $script:BackupTrackedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        $git = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
        $routed = @(@('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE') | Where-Object { [Environment]::GetEnvironmentVariable($_, 'Process') }).Count -gt 0
        if ($git.Count -gt 0 -and -not $routed) {
            $records = Invoke-GitRecords -GitPath ([string]$git[0].Source) -Arguments @('-C', $tgt, 'ls-files', '-z', '--', $script:BackupPathspec)
            if ($null -ne $records) { foreach ($record in $records) { [void]$script:BackupTrackedSet.Add($record) } }
        }
    }
    return , $script:BackupTrackedSet
}
# The list as Git must read it. 'kept': it already ends with '*'. 'write': Bytes is it with '*' appended, one saved as
# UTF-16 rewritten as UTF-8, which Git reads. 'blocked': a link, or not a readable file, is never read or written
# through (Git ignores a .gitignore that is a symbolic link, and a hard link's other names would change too).
# 'unwritable': it needs the '*' but cannot be opened for writing (read-only, say), found before any change.
function Get-BackupKeepOut {
    $path = Get-ContainedTargetPath -Relative '.claude/framework-update-backup/.gitignore'
    $item = Get-Item -Force -LiteralPath $path -ErrorAction SilentlyContinue
    $reason = $null
    if (Get-ReparsePointAncestor -Path $path) { $reason = 'is a symbolic link or junction, or lies below one' }
    elseif ($item -and $item.PSIsContainer) { $reason = 'is not a regular file' }
    elseif ($item -and [string]$item.LinkType -eq 'HardLink') { $reason = 'is a hard link' }
    $body = [byte[]]@()
    if (-not $reason -and $item) { try { $body = [IO.File]::ReadAllBytes($path) } catch { $reason = 'could not be read' } }
    if ($reason) { return [pscustomobject]@{ State = 'blocked'; Reason = $reason; Bytes = $null } }
    $wide = $body.Length -ge 2 -and (($body[0] -eq 0xFF -and $body[1] -eq 0xFE) -or ($body[0] -eq 0xFE -and $body[1] -eq 0xFF))
    $text = if ($wide) { [IO.File]::ReadAllText($path) } else { [Text.UTF8Encoding]::new($false).GetString($body).TrimStart([char]0xFEFF) }
    if ($wide) { $body = [Text.UTF8Encoding]::new($false).GetBytes($text) }
    $lines = @($text -split "`n" | ForEach-Object { $_.TrimEnd([char]13) } | Where-Object { $_.Trim().Length -gt 0 })
    if (-not $wide -and $lines.Count -gt 0 -and $lines[-1] -ceq '*') { return [pscustomobject]@{ State = 'kept'; Reason = $null; Bytes = $null } }
    if ($item) {
        # Opened for writing as Write-BackupKeepOut opens it, never written: FileMode.Open neither truncates nor changes the file.
        try { $probe = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
        catch {
            $marks = @(@('ReadOnly', 'Hidden', 'System') | Where-Object { ($item.Attributes -band [IO.FileAttributes]::$_) -ne 0 })
            $message = if ($_.Exception.InnerException) { $_.Exception.InnerException.Message } else { $_.Exception.Message }
            $reason = if ($marks.Count -gt 0) { "it is marked $($marks -join ' and '): $message" } else { $message }
            return [pscustomobject]@{ State = 'unwritable'; Reason = $reason; Bytes = $null }
        }
    }
    $star = [Text.Encoding]::ASCII.GetBytes($(if ($body.Length -gt 0 -and $body[-1] -ne 0x0A) { "`n*`n" } else { "*`n" }))
    $bytes = New-Object byte[] ($body.Length + $star.Length)
    [Array]::Copy($body, 0, $bytes, 0, $body.Length)
    [Array]::Copy($star, 0, $bytes, $body.Length, $star.Length)
    return [pscustomobject]@{ State = 'write'; Reason = $null; Bytes = $bytes }
}
# Writes the list in place, opened as the planning probe opened it and truncated, so one checked out Hidden
# (core.hideDotFiles) is written and keeps its attributes: File.WriteAllBytes opens with FileMode.Create, which Windows
# refuses for an existing Hidden file.
function Write-BackupKeepOut {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $path = Get-ContainedTargetPath -Relative '.claude/framework-update-backup/.gitignore'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
    $stream = [IO.File]::Open($path, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::Write, [IO.FileShare]::Read)
    try { $stream.SetLength(0); $stream.Write($Bytes, 0, $Bytes.Length) } finally { $stream.Dispose() }
}
# How many files below the backup folder Git could still commit: each untracked one Git does not ignore, and each path
# this run wrote ($Written, target-relative) that Git shows at all, modified, added or otherwise. A rename or copy
# record is followed by its source path, which is skipped. $null: Git could not say.
function Get-BackupVisibleCount {
    param([Parameter(Mandatory = $true)][string]$GitPath, [string]$Prefix = '', $Written = $null)
    $records = Invoke-GitRecords -GitPath $GitPath -Arguments @('--no-optional-locks', '-C', $tgt, 'status', '--porcelain=v1', '-z', '--untracked-files=all', '--', $script:BackupPathspec)
    if ($null -eq $records) { return $null }
    $records = @($records)
    $count = 0
    for ($i = 0; $i -lt $records.Count; $i++) {
        $record = [string]$records[$i]
        if ($record.Length -lt 4) { continue }
        $code = $record.Substring(0, 2)
        $path = $record.Substring(3)
        if ($code.IndexOfAny([char[]]'RC') -ge 0) { $i++ }
        if ($path.StartsWith($Prefix, [StringComparison]::OrdinalIgnoreCase)) { $path = $path.Substring($Prefix.Length) }
        if ($code -ceq '??' -or ($null -ne $Written -and $Written.Contains($path))) { $count++ }
    }
    return $count
}
# The untracked paths Git reports below $Folder with status $Code, '!!' ignored or '??' committable, target-relative, read
# as Get-BackupVisibleCount reads them. $null: Git could not say.
function Get-UntrackedStatusPaths {
    param([Parameter(Mandatory = $true)][string]$GitPath, [string]$Prefix = '', [Parameter(Mandatory = $true)][string]$Folder, [Parameter(Mandatory = $true)][string]$Code)
    $arguments = @('--no-optional-locks', '-C', $tgt, 'status', '--porcelain=v1', '-z', '--untracked-files=all')
    if ($Code -ceq '!!') { $arguments += '--ignored' }
    $records = Invoke-GitRecords -GitPath $GitPath -Arguments ($arguments + @('--', $(if ($Folder -eq '.') { '.' } else { ":(icase,literal)$Folder" })))
    if ($null -eq $records) { return $null }
    $records = @($records)
    $paths = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    for ($i = 0; $i -lt $records.Count; $i++) {
        $record = [string]$records[$i]
        if ($record.Length -lt 4) { continue }
        if ($record.Substring(0, 2).IndexOfAny([char[]]'RC') -ge 0) { $i++; continue }
        if (-not $record.StartsWith("$Code ", [StringComparison]::Ordinal)) { continue }
        $path = $record.Substring(3)
        if ($path.StartsWith($Prefix, [StringComparison]::OrdinalIgnoreCase)) { $path = $path.Substring($Prefix.Length) }
        [void]$paths.Add($path)
    }
    return , $paths
}
# Git's path when the target is inside a Git work tree, where a file can be committed; otherwise $null.
function Get-WorkTreeGit {
    $gitPath = Resolve-AdoptionGit
    if (-not $gitPath) { return $null }
    $inside = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-inside-work-tree')
    if ($inside.Started -and $inside.ExitCode -eq 0 -and $inside.Output -ceq 'true') { return $gitPath }
    return $null
}
# The tracked files, target-relative, marked skip-worktree or assume-unchanged (an 'S' or a lower-case tag in ls-files -v):
# Git does not see their local changes, and check-ignore never reports a tracked path, so a copy of one at a path Git does
# not ignore commits those changes. Read once, as -z records decoded as UTF-8, and matched ignoring case, as Windows Git
# (core.ignorecase) matches a path. Empty without Git or outside a work tree, where nothing is committed; $null when Git
# could not say.
$script:GitSkippedSet = $null
function Get-GitSkippedFiles {
    if ($null -ne $script:GitSkippedSet) { return , $script:GitSkippedSet }
    $skipped = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $gitPath = Get-WorkTreeGit
    if ($gitPath) {
        $records = Invoke-GitRecords -GitPath $gitPath -Arguments @('-C', $tgt, 'ls-files', '-v', '-z')
        if ($null -eq $records) { return $null }
        foreach ($record in @($records)) {
            if ($record.Length -gt 2 -and ($record[0] -ceq 'S' -or [char]::IsLower($record[0]))) { [void]$skipped.Add($record.Substring(2)) }
        }
    }
    $script:GitSkippedSet = $skipped
    return , $skipped
}
# The files below $Folder, target-relative, whose bytes on disk Git never commits from there: untracked ones it ignores,
# and the skipped tracked ones above. A copy of one at a path Git does not ignore would be committable. Matched ignoring
# case. Empty without Git or outside a work tree; $null when Git could not say.
function Get-GitKeptOutFiles {
    param([Parameter(Mandatory = $true)][string]$Folder)
    $kept = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $gitPath = Get-WorkTreeGit
    if (-not $gitPath) { return , $kept }
    $prefix = Invoke-GitRecords -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--show-prefix')
    $skipped = Get-GitSkippedFiles
    if ($null -eq $prefix -or $null -eq $skipped) { return $null }
    $prefix = (@($prefix) -join '').TrimEnd([char]13, [char]10)
    $ignored = Get-UntrackedStatusPaths -GitPath $gitPath -Prefix $prefix -Folder $Folder -Code '!!'
    if ($null -eq $ignored) { return $null }
    foreach ($path in $ignored) { [void]$kept.Add($path) }
    $under = if ($Folder -eq '.') { '' } else { $Folder.TrimEnd('/') + '/' }
    foreach ($path in $skipped) { if ($path.StartsWith($under, [StringComparison]::OrdinalIgnoreCase)) { [void]$kept.Add($path) } }
    return , $kept
}
# A plain update saves no copy of a file whose bytes the target's last commit holds; it names that commit and the
# line that gives the file back from it (Format-HeadHeld), as -Reinstall does. Held: the bytes on disk hash to the blob that commit holds at the
# path (git show prints them as they are), or equal that blob as a checkout writes it through the target's filters and
# line endings (git checkout puts them back as they are). Anything else is saved below the backup folder as before: no
# Git or no commit, a file Git does not track or ignores, an uncommitted edit (-AllowDirtyTree), a clean filter that keeps
# part of the file out of Git, and a tracked file Git is told not to see the changes of (skip-worktree or
# assume-unchanged), whose path a checkout skips. .claude/settings.json is not among these files: every update that replaces it
# copies it to .claude/.state/settings.json.pre-update, as before. Read once: HEAD, and the blobs below the target under each first folder
# of a shipped path (ls-tree reads its paths literally, relative to the target). Commit stays $null when Git cannot say.
$script:HeadState = $null
function Get-HeadState {
    if ($null -ne $script:HeadState) { return $script:HeadState }
    $script:HeadState = [pscustomobject]@{ Commit = $null; Blobs = $null; GitPath = $null }
    if (-not $updateMode -or $Reinstall) { return $script:HeadState }
    $script:HeadState = Read-HeadState
    return $script:HeadState
}
# Read from Git on every call, in any mode: -Reinstall, which gets no state from Get-HeadState, reads its own commit with this
# for the seeded team files it rewrites (Get-HeadHeldCommit -HeadState).
function Read-HeadState {
    $none = [pscustomobject]@{ Commit = $null; Blobs = $null; GitPath = $null }
    $gitPath = Get-WorkTreeGit
    if (-not $gitPath) { return $none }
    $head = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--verify', '--quiet', 'HEAD^{commit}')
    if (-not ($head.Started -and $head.ExitCode -eq 0 -and $head.Output -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$')) { return $none }
    $roots = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($relative in $incomingPaths) { [void]$roots.Add($relative.Split('/')[0]) }
    # A protected file no release ships any more (CLAUDE.md) is still read here, to name the commit that holds its bytes.
    foreach ($relative in $protected) { [void]$roots.Add($relative.Split('/')[0]) }
    $records = Invoke-GitRecords -GitPath $gitPath -Arguments (@('-C', $tgt, 'ls-tree', '-r', '-z', $head.Output, '--') + @($roots))
    if ($null -eq $records) { return $none }
    $blobs = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($record in @($records)) {
        $entry = [regex]::Match($record, '^100(?:644|755) blob ([0-9a-f]+)\t(.+)$', [Text.RegularExpressions.RegexOptions]::Singleline)
        if ($entry.Success) { $blobs[$entry.Groups[2].Value] = $entry.Groups[1].Value }
    }
    return [pscustomobject]@{ Commit = $head.Output; Blobs = $blobs; GitPath = $gitPath }
}
# The commit that holds $Bytes at $Relative (target-relative, matched by exact case as Git's trees are), or $null. How it
# holds them is kept for Format-HeadHeld: as the blob ('blob'), or only as a checkout writes the blob ('checkout').
$script:HeadHeldAs = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
function Get-HeadHeldCommit {
    param([Parameter(Mandatory = $true)][string]$Relative, [AllowNull()][byte[]]$Bytes, $HeadState = $null)
    if ($null -eq $Bytes) { return $null }
    $state = if ($null -ne $HeadState) { $HeadState } else { Get-HeadState }
    if ($null -eq $state.Commit -or -not $state.Blobs.ContainsKey($Relative)) { return $null }
    $skipped = Get-GitSkippedFiles
    if ($null -eq $skipped -or $skipped.Contains($Relative)) { return $null }
    $blob = $state.Blobs[$Relative]
    $hash = if ($blob.Length -eq 64) { [Security.Cryptography.SHA256]::Create() } else { [Security.Cryptography.SHA1]::Create() }
    try {
        $header = [Text.Encoding]::ASCII.GetBytes("blob $($Bytes.Length)`0")
        [void]$hash.TransformBlock($header, 0, $header.Length, $null, 0)
        [void]$hash.TransformFinalBlock($Bytes, 0, $Bytes.Length)
        $raw = ([BitConverter]::ToString($hash.Hash)).Replace('-', '').ToLowerInvariant()
    } finally { $hash.Dispose() }
    if ($raw -ceq $blob) { $script:HeadHeldAs[$Relative] = 'blob'; return $state.Commit }
    $checkedOut = Invoke-GitBytes -GitPath $state.GitPath -Arguments @('-C', $tgt, 'cat-file', '--filters', "$($state.Commit):./$Relative")
    if ($null -ne $checkedOut -and [string]::Equals([Convert]::ToBase64String($checkedOut), [Convert]::ToBase64String($Bytes), [StringComparison]::Ordinal)) { $script:HeadHeldAs[$Relative] = 'checkout'; return $state.Commit }
    return $null
}
# Where a file is in a commit and the line, pasted into PowerShell from any folder, that gives its bytes back. Held as the blob:
# "in commit <id>:  git -C '<target>' show <id>:./<path>  prints it". Held only as a checkout writes it (a core.autocrlf
# checkout's CRLF, say), whose blob git show prints with other line endings:
# "in commit <id>:  git -C '<target>' checkout <id> -- <path>  puts it back".
function Format-HeadHeld {
    param([Parameter(Mandatory = $true)][string]$Relative, [Parameter(Mandatory = $true)][string]$Commit)
    # Single-quoted with each quote doubled, U+2018 to U+201B among them, which PowerShell also reads as single quotes.
    $quoted = { param([string]$Text) "'" + ($Text -replace ('[''' + [char]0x2018 + [char]0x2019 + [char]0x201A + [char]0x201B + ']'), '$0$0') + "'" }
    $target = & $quoted $tgt
    if ($script:HeadHeldAs.ContainsKey($Relative) -and $script:HeadHeldAs[$Relative] -ceq 'checkout') {
        # A pathspec: a glob character in the name is read literally only with :(literal).
        $pathspec = if ($Relative -match '[\[\]*?\\]' -or $Relative.StartsWith(':')) { ":(literal)$Relative" } else { $Relative }
        if ($pathspec -cnotmatch '^[A-Za-z0-9_./-]+$') { $pathspec = & $quoted $pathspec }
        return "in commit ${Commit}:  git -C $target checkout $Commit -- $pathspec  puts it back"
    }
    $spec = "${Commit}:./$Relative"
    if ($spec -cnotmatch '^[A-Za-z0-9_./:-]+$') { $spec = & $quoted $spec }
    return "in commit ${Commit}:  git -C $target show $spec  prints it"
}
# The target's last framework install: the last commit in HEAD's history that changed .claude/framework-version.json, and
# its blobs under the same first folders as Get-HeadState. A framework file whose blob in HEAD differs from its blob there
# is one the team changed and committed since; an edit committed together with the install is not seen. Commit stays
# $null, and Reason says why, when there is no such commit to compare with.
# The git calls of this check run with prompts and lazy fetches off (Enter-GitNoFetch), so a partial clone never reaches
# its remote: an object it does not store locally is not available.
function Enter-GitNoFetch {
    $prior = @{}
    foreach ($name in @('GIT_TERMINAL_PROMPT', 'GIT_NO_LAZY_FETCH')) { $prior[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
    [Environment]::SetEnvironmentVariable('GIT_TERMINAL_PROMPT', '0', 'Process')
    [Environment]::SetEnvironmentVariable('GIT_NO_LAZY_FETCH', '1', 'Process')
    return $prior
}
function Exit-GitNoFetch {
    param([Parameter(Mandatory = $true)][hashtable]$Prior)
    foreach ($name in $Prior.Keys) { [Environment]::SetEnvironmentVariable($name, $Prior[$name], 'Process') }
}
$script:InstallState = $null
function Get-InstallState {
    if ($null -ne $script:InstallState) { return $script:InstallState }
    $prior = Enter-GitNoFetch
    try { return Read-InstallState } finally { Exit-GitNoFetch -Prior $prior }
}
function Read-InstallState {
    $head = Get-HeadState
    $script:InstallState = [pscustomobject]@{ Commit = $null; Blobs = $null; Reason = 'the target has no Git commit to compare them with' }
    if ($null -eq $head.Commit) { return $script:InstallState }
    # A shallow clone's boundary commit holds every file it was cloned with, so it would pass for the install.
    $shallow = Invoke-GitText -GitPath $head.GitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-shallow-repository')
    if (-not ($shallow.Started -and $shallow.ExitCode -eq 0 -and $shallow.Output -ceq 'false')) {
        $script:InstallState.Reason = $(if ($shallow.Output -ceq 'true') { 'the clone is shallow, so its history may not reach the last framework install' } else { 'Git could not say whether the clone holds its whole history' })
        return $script:InstallState
    }
    $log = Invoke-GitText -GitPath $head.GitPath -Arguments @('-C', $tgt, 'log', '-1', '--format=%H', $head.Commit, '--', '.claude/framework-version.json')
    if (-not ($log.Started -and $log.ExitCode -eq 0 -and $log.Output -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$')) {
        $script:InstallState.Reason = "no commit in HEAD's history changed .claude/framework-version.json, so the last framework install is not known"
        return $script:InstallState
    }
    $roots = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($relative in $incomingPaths) { [void]$roots.Add($relative.Split('/')[0]) }
    $records = Invoke-GitRecords -GitPath $head.GitPath -Arguments (@('-C', $tgt, 'ls-tree', '-r', '-z', $log.Output, '--') + @($roots))
    if ($null -eq $records) {
        $script:InstallState.Reason = "Git could not list the files of the last framework install, commit $($log.Output)"
        return $script:InstallState
    }
    $blobs = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($record in @($records)) {
        $entry = [regex]::Match($record, '^100(?:644|755) blob ([0-9a-f]+)\t(.+)$', [Text.RegularExpressions.RegexOptions]::Singleline)
        if ($entry.Success) { $blobs[$entry.Groups[2].Value] = $entry.Groups[1].Value }
    }
    $script:InstallState = [pscustomobject]@{ Commit = $log.Output; Blobs = $blobs; Reason = $null }
    return $script:InstallState
}
# Whether HEAD holds a framework file at $Relative other than as the last framework install left it: $true, $false, or
# $null when that install does not hold the path or a copy to compare cannot be read (one a partial clone does not store
# locally; the path goes into InstallCopyUnreadable). A framework skill's SKILL.md is compared without the exemplar line
# /bootstrap appends, which every update carries forward. Its git calls run as Get-InstallState's do.
$script:InstallCopyUnreadable = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
function Test-ChangedSinceInstall {
    param([Parameter(Mandatory = $true)][string]$Relative)
    $prior = Enter-GitNoFetch
    try {
        $head = Get-HeadState
        $install = Get-InstallState
        if ($null -eq $install.Commit -or -not $install.Blobs.ContainsKey($Relative) -or -not $head.Blobs.ContainsKey($Relative)) { return $null }
        if ($head.Blobs[$Relative] -ceq $install.Blobs[$Relative]) { return $false }
        if ($Relative -notmatch '^\.claude/skills/[^/]+/SKILL\.md$') { return $true }
        $texts = New-Object System.Collections.Generic.List[string]
        foreach ($blob in @($head.Blobs[$Relative], $install.Blobs[$Relative])) {
            $bytes = Invoke-GitBytes -GitPath $head.GitPath -Arguments @('-C', $tgt, 'cat-file', 'blob', $blob)
            if ($null -eq $bytes) { [void]$script:InstallCopyUnreadable.Add($Relative); return $null }
            $texts.Add(([regex]::Replace([Text.Encoding]::UTF8.GetString($bytes).Replace("`r`n", "`n"), '(?m)^For a concrete current instance in this repo, see .+\n?', '')).TrimEnd())
        }
        return -not [string]::Equals($texts[0], $texts[1], [StringComparison]::Ordinal)
    } finally { Exit-GitNoFetch -Prior $prior }
}
# The dirty-tree refusal says "Commit", which would take an earlier update's leftovers too, so before it they are kept
# out of Git: the list's '*' is that refusal's one write, to the framework's own file. Returns the line it adds.
function Protect-BackupResidue {
    param([Parameter(Mandatory = $true)][string]$GitPath, [Parameter(Mandatory = $true)][int]$Count)
    $list = '.claude/framework-update-backup/.gitignore'
    $files = if ($Count -eq 1) { '1 file' } else { "$Count files" }
    $keepOut = Get-BackupKeepOut
    $why = $null; $wrote = $false; $visible = $Count
    if ($keepOut.State -eq 'blocked') { $why = "$list $($keepOut.Reason), which this update never writes through" }
    elseif ($keepOut.State -eq 'unwritable') { $why = "this update could not write $list ($($keepOut.Reason))" }
    elseif ($keepOut.State -eq 'write') {
        try { Write-BackupKeepOut -Bytes $keepOut.Bytes; $wrote = $true }
        catch { $why = "this update could not write $list ($($_.Exception.Message))" }
    }
    if (-not $why) { $visible = Get-BackupVisibleCount -GitPath $GitPath }
    if ($null -ne $visible -and $visible -eq 0) {
        $change = if ($wrote) { "Before refusing, this update made its one change: '*' is now the last line of $list, so Git ignores" } else { 'Git ignores' }
        # A list Git tracks now shows as changed, and the next run would refuse over it without this line.
        $listed = if ($wrote -and (Get-BackupTracked).Contains($list)) { " Git tracks $list, so that change shows in git status: commit it with your own changes; it only adds a line that keeps files out of Git." } else { '' }
        return "  $change the $files an earlier update left under that folder, which may hold copies of files you had gitignored; committing your own changes cannot take them.$listed Keep what you need from them under other paths, then delete the folder."
    }
    $done = if ($wrote) { "this update wrote '*' as the last line of $list, its one change, yet " } else { '' }
    $seen = "Git can still commit $(if ($visible -eq 1) { '1 file' } else { "$visible files" }) under .claude/framework-update-backup/"
    if ($null -eq $visible) { $seen = "Git could not say whether it ignores the $files an earlier update left under .claude/framework-update-backup/" }
    $because = if ($why) { " ($why)" } else { '' }
    return "  CANT-VERIFY: $done$seen$because, which may hold copies of files you had gitignored. Do not commit that folder: commit or stash only your own changes.$(if (-not $wrote) { ' Nothing was changed.' })"
}

# The Git preflight's refusal. A real run prints it and exits 4. A dry run changes nothing, so it keeps the line and unwinds
# to the preflight's catch; the plan is still printed, then the line, and the dry run exits 4 as the real run would.
$script:DryRunRefusal = @()
function Stop-GitPreflight {
    param([Parameter(Mandatory = $true)][string[]]$Line)
    if ($WhatIf) { $script:DryRunRefusal = $Line; throw 'ATL-DRY-RUN-REFUSED' }
    foreach ($text in $Line) { [Console]::Error.WriteLine($text) }
    exit 4
}
function Stop-UnverifiableGitPreflight {
    Stop-GitPreflight -Line 'CANT-VERIFY: Git state for this update/brownfield target could not be verified safely. Unset Git routing variables, install or repair Git, or repair/remove corrupt repository metadata, then re-run the installer.'
}

# The opt-in pre-commit convenience net was never installer-owned: it lives under .git, outside the
# ownership manifest. A v0.83+ update therefore diagnoses it but never writes or deletes it. When a
# safely contained default hook still calls a retired helper, keep that helper's complete executable
# closure even if ordinary retirement rules would otherwise authorize deletion. Ambiguous routing is non-authority:
# preserve every possible retired helper rather than following a custom or external hook path.
$legacyGitHookRetiredDependencies = @(
    'scripts/setup-git-hooks.ps1',
    'scripts/setup-git-hooks.sh',
    '.claude/hooks/guard.sh'
)

function Get-Sha256Hex {
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

# Bind the complete pre-move inventory independently of mutable per-move progress.  This is kept
# byte-for-byte compatible with adoption-archive.ps1 so workflow Freeze can extend the installer
# inventory before any workflow move without accepting a regenerated, reduced marker.
function ConvertTo-AdoptionIdentitySegment {
    param([AllowNull()][string]$Value)
    return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes([string]$Value))
}

function New-AdoptionInventoryIdentity {
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][object[]]$Entries)
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($entry in @($Entries)) {
        $line = @(
            ([int]$entry.schemaVersion).ToString([Globalization.CultureInfo]::InvariantCulture)
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.originalPath))
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.destination))
            ([string]$entry.sha256).ToLowerInvariant()
            ([int64]$entry.byteLength).ToString([Globalization.CultureInfo]::InvariantCulture)
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.owner))
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.provenanceRevision))
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.provenance))
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.historyDepth))
            (ConvertTo-AdoptionIdentitySegment -Value ([string]$entry.localModification))
        ) -join '|'
        $lines.Add($line)
    }
    $lines.Sort([StringComparer]::Ordinal)
    $payload = "ai-tech-lead/archive-integrity/v1`n" + ($lines -join "`n")
    return [pscustomobject][ordered]@{
        schemaVersion = 1
        algorithm     = 'SHA-256'
        entryCount    = [int]$lines.Count
        sha256        = Get-Sha256Hex -Bytes ([Text.Encoding]::UTF8.GetBytes($payload))
    }
}

# Brownfield archives must retain their exact pre-move bytes and an examinable original-path
# provenance record. Raw SHA-256 over the actual filesystem bytes is the preservation oracle; the
# recorded Git revision/path is historical attribution only and never substitutes for it. Unknown
# history is a named state ('unavailable'/'untracked'), not a fabricated author or a trust finding.
function Resolve-AdoptionGit {
    foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE')) {
        if (-not [string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable($name, 'Process'))) { return $null }
    }
    $command = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($command.Count -eq 0) { return $null }
    return [string]$command[0].Source
}

function Get-AdoptionArchiveBaselineRevision {
    $gitPath = Resolve-AdoptionGit
    if (-not $gitPath) { return $null }
    $head = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', 'HEAD')
    if ($head.Started -and $head.ExitCode -eq 0 -and $head.Output -match '^[0-9a-f]{40}$') { return $head.Output }
    return $null
}

# The spelling the disk holds for a path found ignoring case: in each folder, its one entry of that
# name, or the exact name where a case-sensitive folder (WSL, fsutil setCaseSensitiveInfo) holds
# several. $null when a folder cannot be listed.
function Get-DiskSpelling {
    param([Parameter(Mandatory = $true)][string]$Relative)
    $directory = $tgt
    $segments = New-Object System.Collections.Generic.List[string]
    foreach ($segment in $Relative.Split('/')) {
        try { $names = @([IO.Directory]::GetFileSystemEntries($directory) | ForEach-Object { [IO.Path]::GetFileName($_) }) }
        catch { return $null }
        $sameName = @($names | Where-Object { $_.Equals($segment, [StringComparison]::OrdinalIgnoreCase) })
        if ($sameName.Count -eq 1) { $name = $sameName[0] }
        elseif ($sameName -ccontains $segment) { $name = $segment }
        else { return $null }
        $segments.Add($name)
        $directory = [IO.Path]::Combine($directory, $name)
    }
    return ($segments -join '/')
}

function New-AdoptionArchiveEvidence {
    param(
        [Parameter(Mandatory = $true)][string]$OriginalRelative,
        [Parameter(Mandatory = $true)][string]$DestinationRelative
    )
    $sourceFull = Get-ContainedTargetPath -Relative $OriginalRelative
    $bytes = [IO.File]::ReadAllBytes($sourceFull)
    $revision = $null; $provenance = 'unavailable'; $historyDepth = 'unavailable'; $localModification = 'unknown'
    $gitPath = Resolve-AdoptionGit
    if ($gitPath) {
        $inside = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-inside-work-tree')
        if ($inside.Started -and $inside.ExitCode -eq 0 -and $inside.Output -ceq 'true') {
            $shallow = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-shallow-repository')
            if ($shallow.Started -and $shallow.ExitCode -eq 0) { $historyDepth = if ($shallow.Output -ceq 'true') { 'shallow' } else { 'full' } }
            # The disk matched the shipped name ignoring case; Git's pathspecs do not. A file Git tracks
            # under the spelling the disk holds is recorded under that spelling, so its history reads.
            # An untracked one keeps the shipped spelling that docs/pre-adoption/.gitignore and /adopt's
            # personal-file check use.
            $diskSpelling = Get-DiskSpelling -Relative $OriginalRelative
            if ($diskSpelling -and $diskSpelling -cne $OriginalRelative) {
                $listed = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'ls-files', '--', ":(literal)$diskSpelling")
                if ($listed.Started -and $listed.ExitCode -eq 0 -and @($listed.Output -split "`n") -ccontains $diskSpelling) { $OriginalRelative = $diskSpelling }
            }
            $tracked = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'ls-files', '--error-unmatch', '--', $OriginalRelative)
            if ($tracked.Started -and $tracked.ExitCode -eq 0) {
                $provenance = 'tracked'
                $log = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'log', '-1', '--format=%H', '--', $OriginalRelative)
                if ($log.Started -and $log.ExitCode -eq 0 -and $log.Output -match '^[0-9a-f]{40}$') { $revision = $log.Output }
                $st = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'status', '--porcelain', '--', $OriginalRelative)
                if ($st.Started -and $st.ExitCode -eq 0) { $localModification = if ($st.RecordCount -gt 0) { 'modified' } else { 'clean' } }
            } elseif ($tracked.Started -and $tracked.ExitCode -eq 1) {
                # Only Git's explicit "not in the index" result is untracked. A failed query is
                # unavailable examination, never a fabricated provenance finding.
                $provenance = 'untracked'
            }
        }
    }
    return [ordered]@{
        schemaVersion      = 1
        originalPath        = $OriginalRelative
        destination         = $DestinationRelative
        sha256              = Get-Sha256Hex -Bytes $bytes
        byteLength          = [int64]$bytes.LongLength
        owner               = 'installer'
        provenanceRevision  = $revision
        provenance          = $provenance
        historyDepth        = $historyDepth
        localModification   = $localModification
        verified            = $false
    }
}

function New-LegacyGitHookInspection {
    param([string]$Kind, [string]$Detail, [string[]]$Dependencies = @())
    return [pscustomobject]@{ Kind = $Kind; Detail = $Detail; Dependencies = @($Dependencies) }
}

function Get-LegacyGitHookInspection {
    foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE')) {
        $value = [Environment]::GetEnvironmentVariable($name, 'Process')
        if ($null -ne $value -and $value.Length -gt 0) {
            return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
                -Detail "Git routing variable $name is set; the installer did not inspect or modify routed hook state."
        }
    }

    try { $gitEntryPath = Get-GitChildEntry -Directory $tgt -Name '.git' }
    catch {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the target .git entry could not be examined; no hook path was followed or modified.'
    }
    if (-not $gitEntryPath) {
        try { $repositoryOutsideTarget = Test-GitRepositoryEvidence -Path $tgt }
        catch {
            return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
                -Detail 'repository evidence could not be examined; no hook path was followed or modified.'
        }
        if ($repositoryOutsideTarget) {
            return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
                -Detail 'Git metadata is not a default .git directory contained by the selected target; linked, nested, bare, or external hook state was not inspected or modified.'
        }
        return New-LegacyGitHookInspection -Kind 'NONE' -Detail 'the target has no contained default Git hook.'
    }

    try { $gitEntry = Get-Item -Force -LiteralPath $gitEntryPath -ErrorAction Stop }
    catch {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the target .git entry could not be examined; no hook path was followed or modified.'
    }
    if ((Get-ReparsePointAncestor -Path $gitEntryPath) -or -not $gitEntry.PSIsContainer) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'Git metadata is linked, external, or non-directory state; no hook path was followed or modified.'
    }

    try { $huskyEntry = Get-GitChildEntry -Directory $tgt -Name '.husky' }
    catch {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the .husky routing surface could not be examined; no hook path was followed or modified.'
    }
    if ($huskyEntry) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'a .husky hook surface exists; it remains consumer-owned and was not inspected or modified.'
    }

    $gitCommands = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($gitCommands.Count -eq 0) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'Git is unavailable, so core.hooksPath cannot be checked; no hook path was followed or modified.'
    }
    $hooksPath = Invoke-GitText -GitPath ([string]$gitCommands[0].Source) -Arguments @('-C', $tgt, 'config', '--get', 'core.hooksPath')
    if (-not $hooksPath.Started -or $hooksPath.ExitCode -notin @(0, 1)) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'core.hooksPath could not be examined; no custom hook path was followed or modified.'
    }
    if ($hooksPath.ExitCode -eq 0) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail "core.hooksPath is configured as '$($hooksPath.Output)'; it remains consumer-owned and was not inspected or modified."
    }

    $hookRelative = '.git/hooks/pre-commit'
    $hookPath = Get-ContainedTargetPath -Relative $hookRelative
    $hookReparse = Get-ReparsePointAncestor -Path $hookPath
    if ($hookReparse) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail "the default pre-commit path traverses reparse/symlink '$hookReparse'; it was not followed or modified."
    }
    try { $hookEntry = Get-LiteralItem -Path $hookPath }
    catch [Management.Automation.ItemNotFoundException] {
        return New-LegacyGitHookInspection -Kind 'NONE' -Detail 'the target has no default pre-commit hook.'
    }
    catch {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the default pre-commit hook could not be examined; it was not modified.'
    }
    if ($hookEntry.PSIsContainer -or $hookEntry.Length -gt 1048576) {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the default pre-commit hook is not a regular bounded text file; it was not modified.'
    }

    try {
        $hookBytes = [IO.File]::ReadAllBytes($hookPath)
        $hookText = [Text.UTF8Encoding]::new($false, $true).GetString($hookBytes)
        $hookDigest = Get-Sha256Hex -Bytes $hookBytes
    } catch {
        return New-LegacyGitHookInspection -Kind 'CANT-VERIFY' -Dependencies $legacyGitHookRetiredDependencies `
            -Detail 'the default pre-commit hook could not be read as UTF-8 text; it was not modified.'
    }

    $powerShellBody = $hookDigest -ceq 'd13676bfffea2c3199894f4a610b8931273e161ddbfcfcdc7628bf40e6ca9fb8'
    $bashBody = $hookDigest -ceq '25da45aa780126e4d2b0a2b1bdf759462bf3fd92be01e6414ed496253c817357'
    $powerShellReference = $hookText -match '(?i)(?:^|[\s"''\\/])(?:\./)?scripts[\\/]setup-git-hooks\.ps1(?=$|[\s"''`(){}\[\],;:])'
    $bashSetupReference = $hookText -match '(?i)(?:^|[\s"''\\/])(?:\./)?scripts[\\/]setup-git-hooks\.sh(?=$|[\s"''`(){}\[\],;:])'
    $bashGuardReference = $hookText -match '(?i)(?:^|[\s"''\\/])(?:\./)?\.claude[\\/]hooks[\\/]guard\.sh(?=$|[\s"''`(){}\[\],;:])'
    $dependencies = New-Object System.Collections.Generic.List[string]
    if ($powerShellBody -or $powerShellReference) { $dependencies.Add('scripts/setup-git-hooks.ps1') }
    if ($bashBody -or $bashSetupReference -or $bashGuardReference) {
        $dependencies.Add('scripts/setup-git-hooks.sh')
        $dependencies.Add('.claude/hooks/guard.sh')
    }
    if ($dependencies.Count -gt 0) {
        $flavour = if ($bashBody -or $bashSetupReference -or $bashGuardReference) { 'Bash/degraded and unmaintained' } else { 'PowerShell' }
        return New-LegacyGitHookInspection -Kind 'LEGACY' -Dependencies @($dependencies | Sort-Object -Unique) `
            -Detail "$flavour legacy pre-commit references retired framework helpers."
    }
    return New-LegacyGitHookInspection -Kind 'CUSTOM' -Detail 'an unrelated custom default pre-commit hook exists; it remains consumer-owned and was not modified.'
}

function Add-LegacyDependencyPreserve {
    param([Parameter(Mandatory = $true)][string]$Relative)
    if (-not $retirementLedger.ContainsKey($Relative)) { return }
    $wasPlannedForDeletion = $deletePlan.Remove($Relative)
    $candidate = Get-ContainedTargetPath -Relative $Relative
    $entryExists = $false
    try { $entryExists = $null -ne (Get-Item -Force -LiteralPath $candidate -ErrorAction Stop) }
    catch [Management.Automation.ItemNotFoundException] { $entryExists = $false }
    catch { $entryExists = $true }
    if (($wasPlannedForDeletion -or $entryExists) -and -not $retirementPreserve.Contains($Relative)) {
        $retirementPreserve.Add($Relative)
    }
}

$legacyGitHookInspection = if ($updateMode) { Get-LegacyGitHookInspection } else { New-LegacyGitHookInspection -Kind 'NONE' -Detail 'legacy hook inspection applies only to updates.' }
if ($legacyGitHookInspection.Kind -eq 'LEGACY') {
    foreach ($relative in $legacyGitHookInspection.Dependencies) { Add-LegacyDependencyPreserve -Relative $relative }
    $reconciliationMessages.Add("MIGRATION: $($legacyGitHookInspection.Detail) The consumer-owned .git/hooks/pre-commit was not changed; preserving present dependency files from $($legacyGitHookInspection.Dependencies -join ', '). Remove or replace the hook manually before deleting those helpers.")
} elseif ($legacyGitHookInspection.Kind -eq 'CANT-VERIFY') {
    foreach ($relative in $legacyGitHookInspection.Dependencies) { Add-LegacyDependencyPreserve -Relative $relative }
    $reconciliationMessages.Add("CANT-VERIFY: Legacy Git-hook retirement could not be classified safely because $($legacyGitHookInspection.Detail) Potential retired helper dependencies were preserved.")
} elseif ($legacyGitHookInspection.Kind -eq 'CUSTOM') {
    $reconciliationMessages.Add("NOTICE: $($legacyGitHookInspection.Detail)")
}

# -Reinstall: the files to delete are exactly the ones the target's last commit holds, so Git is the only authority and
# every question is asked before anything changes. It sits here, not beside the retirement plan, because the Git helpers
# it uses are defined above and the wrapper loop below reads its result. Only a tracked file is ever deleted, one at a
# time; an ignored or untracked file under a cleared folder is not in the commit, so it stays.
$reinstallCommit = $null
$reinstallSweep = New-Object System.Collections.Generic.List[string]
$reinstallKept = New-Object System.Collections.Generic.List[string]
if ($Reinstall) {
    foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE')) {
        if (-not [string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable($name, 'Process'))) {
            [Console]::Error.WriteLine("CANT-VERIFY: -Reinstall cannot verify this target's Git state while the Git routing variable $name is set. Unset it, then re-run. Nothing was changed.")
            exit 4
        }
    }
    $reinstallGits = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($reinstallGits.Count -eq 0) {
        [Console]::Error.WriteLine('ERROR: -Reinstall needs Git: it deletes the old framework files and keeps no backup, so the target''s last commit must hold them. Install Git, commit the target, then re-run. Nothing was changed.')
        exit 4
    }
    $reinstallGit = [string]$reinstallGits[0].Source
    $reinstallInside = Invoke-GitText -GitPath $reinstallGit -Arguments @('-C', $tgt, 'rev-parse', '--is-inside-work-tree')
    if (-not ($reinstallInside.Started -and $reinstallInside.ExitCode -eq 0 -and $reinstallInside.Output -ceq 'true')) {
        [Console]::Error.WriteLine("ERROR: -Reinstall needs a Git work tree: '$tgt' is not inside one, so no commit would hold the files it deletes. Commit the target to Git, then re-run. Nothing was changed.")
        exit 4
    }
    $reinstallHead = Invoke-GitText -GitPath $reinstallGit -Arguments @('-C', $tgt, 'rev-parse', '--verify', '--quiet', 'HEAD^{commit}')
    if (-not ($reinstallHead.Started -and $reinstallHead.ExitCode -eq 0 -and $reinstallHead.Output -cmatch '^[0-9a-f]{40}$')) {
        [Console]::Error.WriteLine('ERROR: -Reinstall needs a commit: this repository has no commit yet, so nothing would hold the files it deletes. Commit the target, then re-run. Nothing was changed.')
        exit 4
    }
    $reinstallCommit = $reinstallHead.Output
    $cantList = 'CANT-VERIFY: Git could not list the files it tracks in this target, so -Reinstall cannot tell which files your last commit holds. Repair Git, then re-run. Nothing was changed.'
    # No pathspec: one beyond a symbolic link makes Git fail. Each record is '<mode> <sha> <stage><TAB><path>', the path
    # relative to the target.
    $reinstallRecords = Invoke-GitRecords -GitPath $reinstallGit -Arguments @('-C', $tgt, 'ls-files', '-z', '--stage')
    if ($null -eq $reinstallRecords) { [Console]::Error.WriteLine($cantList); exit 4 }
    $reinstallSkipped = Get-GitSkippedFiles
    if ($null -eq $reinstallSkipped) { [Console]::Error.WriteLine($cantList); exit 4 }
    $trackedModes = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    $trackedBlobs = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($record in @($reinstallRecords)) {
        $tab = $record.IndexOf("`t")
        if ($tab -lt 1) { continue }
        $trackedMode = $record.Substring(0, $tab).Split(' ')[0]
        $trackedPath = $record.Substring($tab + 1)
        $trackedBlobs[$trackedPath] = $record.Substring(0, $tab).Split(' ')[1]
        # A path with several records (unmerged) keeps a submodule or link mode if any record has one.
        if (-not $trackedModes.ContainsKey($trackedPath) -or $trackedMode -in @('160000', '120000')) { $trackedModes[$trackedPath] = $trackedMode }
    }
    $sweepRoots = @('.claude', '.github/instructions', '.github/chatmodes', '.github/skills', '.agents/skills', 'tests/hooks')
    foreach ($root in $sweepRoots) {
        $rootReparse = Get-ReparsePointAncestor -Path (Get-ContainedTargetPath -Relative $root)
        if ($rootReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall deletion '$root': target path traverses reparse/symlink '$rootReparse'. Remove the link, then re-run. Nothing was changed.")
            exit 3
        }
    }
    $sweepPrefixes = @('.claude/', '.github/instructions/', '.github/chatmodes/', '.github/skills/', '.agents/skills/', 'tests/hooks/')
    $sweepOwned = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $incoming.Entries) { if ([string]$entry.ownership -ceq 'framework-owned/overwritten') { [void]$sweepOwned.Add([string]$entry.path) } }
    $sweepLedger = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($retiredPath in $retirementLedger.Keys) { [void]$sweepLedger.Add([string]$retiredPath) }
    # Kept whole: protected files, persistent state, the stamp (written last, as in any update, so an interrupted
    # reinstall still carries the old one) and the brownfield archive.
    $sweepExempt = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($exempt in @($protected) + @($persistentCopyIfAbsent) + @('.claude/adoption-pending.json', '.claude/framework-version.json', '.claude/CLAUDE.md')) { [void]$sweepExempt.Add($exempt) }
    $trackedSorted = [string[]]@($trackedModes.Keys)
    [Array]::Sort($trackedSorted, [StringComparer]::Ordinal)
    foreach ($trackedPath in $trackedSorted) {
        if ($sweepExempt.Contains($trackedPath) -or $trackedPath.StartsWith('docs/pre-adoption/', [StringComparison]::OrdinalIgnoreCase)) { continue }
        $inRoot = $false
        foreach ($prefix in $sweepPrefixes) { if ($trackedPath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { $inRoot = $true; break } }
        if (-not ($inRoot -or $sweepOwned.Contains($trackedPath) -or $sweepLedger.Contains($trackedPath))) { continue }
        if ($trackedModes[$trackedPath] -ceq '160000') {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall: '$trackedPath' is a Git submodule, and -Reinstall deletes only files your last commit holds. Move it out of that folder, then re-run. Nothing was changed.")
            exit 4
        }
        if ($trackedModes[$trackedPath] -ceq '120000') {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall deletion '$trackedPath': it is a symbolic link, which the installer never reads or deletes through. Remove the link, then re-run. Nothing was changed.")
            exit 3
        }
        if ($reinstallSkipped.Contains($trackedPath)) {
            # One update-index naming both --no- options clears only one flag, so each has its own command (a no-op without it).
            $pasted = { param([string]$Text) if ($Text -cmatch '^[A-Za-z0-9_./-]+$') { $Text } else { "'" + $Text.Replace("'", "''") + "'" } }
            $updateIndex = "git -C $(& $pasted $tgt) update-index"
            [Console]::Error.WriteLine("ERROR: Refusing reinstall: Git is told not to see local changes to '$trackedPath' (skip-worktree or assume-unchanged), so its bytes may differ from commit $reinstallCommit, and -Reinstall would delete them. Clear the flag with both  $updateIndex --no-skip-worktree -- $(& $pasted $trackedPath)  and  $updateIndex --no-assume-unchanged -- $(& $pasted $trackedPath)  (one command naming both options clears only one), commit or discard the change, then re-run. Nothing was changed.")
            exit 4
        }
        try { $sweepFull = Get-ContainedTargetPath -Relative $trackedPath }
        catch {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall deletion '$trackedPath': $($_.Exception.Message). Nothing was changed.")
            exit 3
        }
        $sweepReparse = Get-ReparsePointAncestor -Path $sweepFull
        if ($sweepReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall deletion '$trackedPath': target path traverses reparse/symlink '$sweepReparse'. Remove the link, then re-run. Nothing was changed.")
            exit 3
        }
        # Absent on disk (a sparse checkout): nothing to delete. Any other failure to look is not absence.
        try { $sweepEntry = Get-LiteralItem -Path $sweepFull }
        catch [Management.Automation.ItemNotFoundException] { continue }
        catch {
            [Console]::Error.WriteLine("CANT-VERIFY: -Reinstall could not examine '$trackedPath': $($_.Exception.Message). Nothing was changed.")
            exit 4
        }
        if ($sweepEntry.PSIsContainer) {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall deletion '$trackedPath': Git tracks it as a file but it is not a regular file. Nothing was changed.")
            exit 3
        }
        $reinstallSweep.Add($trackedPath)
    }
    # What stays under the cleared folders: files on disk that are not swept and that Git does not track. A breadth-first
    # walk (as Add-BoundedReferenceDirectory) that lists nothing through a link, reporting the link itself as kept.
    $sweepSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($swept in $reinstallSweep) { [void]$sweepSet.Add($swept) }
    $reinstallTracked = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($trackedPath in $trackedModes.Keys) { [void]$reinstallTracked.Add($trackedPath) }
    foreach ($root in $sweepRoots) {
        $rootEntry = Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative $root) -ErrorAction SilentlyContinue
        if ($null -eq $rootEntry -or -not $rootEntry.PSIsContainer) { continue }
        $walk = New-Object System.Collections.Generic.Queue[string]
        $walk.Enqueue($rootEntry.FullName)
        while ($walk.Count -gt 0) {
            $walkDir = $walk.Dequeue()
            try { $walkChildren = @(Get-ChildItem -Force -LiteralPath $walkDir -ErrorAction Stop) } catch { continue }
            foreach ($child in $walkChildren) {
                $childRelative = $child.FullName.Substring($tgt.Length).TrimStart('\', '/') -replace '\\', '/'
                if (Test-IsLinkEntry $child) {
                    if (-not $sweepSet.Contains($childRelative) -and -not $reinstallTracked.Contains($childRelative)) { $reinstallKept.Add($childRelative) }
                } elseif ($child.PSIsContainer) {
                    $walk.Enqueue($child.FullName)
                } elseif (-not $sweepSet.Contains($childRelative) -and -not $reinstallTracked.Contains($childRelative) -and $childRelative -ine '.claude/framework-version.json') {
                    $reinstallKept.Add($childRelative)
                }
            }
        }
    }
    $reinstallKept.Sort([StringComparer]::Ordinal)
    # The copy overwrites every shipped path, and -Reinstall saves no copy first: a file there that the commit does not
    # hold (ignored, or tracked with changes Git is told not to see) and that differs from this release would be lost.
    $reinstallUnheld = New-Object System.Collections.Generic.List[string]
    foreach ($relative in $incomingPaths) {
        if ($relative -in $protected -or $relative -in $copyIfAbsent -or $relative -ieq '.claude/framework-version.json') { continue }
        if ($reinstallTracked.Contains($relative) -and -not $reinstallSkipped.Contains($relative)) { continue }
        $unheldPath = Get-ContainedTargetPath -Relative $relative
        # A link or a folder on the path is refused by the write plan below, before any change.
        if (Get-ReparsePointAncestor -Path $unheldPath) { continue }
        if (-not (Test-Path -LiteralPath $unheldPath -PathType Leaf)) { continue }
        try { $unheldSame = (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes($unheldPath))) -ceq (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes((Join-Path $src $relative)))) }
        catch {
            [Console]::Error.WriteLine("CANT-VERIFY: '$relative' could not be read to decide whether -Reinstall would overwrite content your last commit does not hold. Make it readable or move it aside, then re-run. Nothing was changed.")
            exit 4
        }
        if (-not $unheldSame) { $reinstallUnheld.Add($relative) }
    }
    if ($reinstallUnheld.Count -gt 0) {
        [Console]::Error.WriteLine("ERROR: Refusing reinstall: this release would overwrite $($reinstallUnheld.Count) file(s) whose content commit $reinstallCommit does not hold (Git ignores them, or is told not to see their changes), and -Reinstall writes no backup: $($reinstallUnheld -join ', '). Move them out of the repository or commit them, then re-run. Nothing was changed.")
        exit 4
    }
    # A clean status is not proof that the commit holds a file's bytes: a clean filter hides lines from Git, and a
    # same-size edit with its old timestamp is never re-read. Each file this run deletes or rewrites must equal what
    # checking out the commit writes: its raw bytes hash to the blob, or they equal the blob as the checkout filters it.
    function Invoke-ReinstallGitBytes {
        param([Parameter(Mandatory = $true)][string[]]$Arguments)
        $bytes = Invoke-GitBytes -GitPath $reinstallGit -Arguments $Arguments
        if ($null -eq $bytes) { return $null }
        return , $bytes
    }
    $heldCheck = @($reinstallSweep) + @(@('CLAUDE.md', 'AGENTS.md') | Where-Object { $trackedBlobs.ContainsKey($_) -and -not (Get-ReparsePointAncestor -Path (Get-ContainedTargetPath -Relative $_)) -and (Test-Path -LiteralPath (Get-ContainedTargetPath -Relative $_) -PathType Leaf) })
    $reinstallDiffers = New-Object System.Collections.Generic.List[string]
    for ($at = 0; $at -lt $heldCheck.Count; $at += 50) {
        $chunk = @($heldCheck[$at..([Math]::Min($at + 49, $heldCheck.Count - 1))])
        $rawHashes = Invoke-GitRecords -GitPath $reinstallGit -Arguments (@('-C', $tgt, 'hash-object', '--no-filters', '--') + $chunk)
        $rawLines = if ($null -eq $rawHashes) { @() } else { @((@($rawHashes) -join '') -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
        for ($i = 0; $i -lt $chunk.Count; $i++) {
            if ($rawLines.Count -eq $chunk.Count -and $rawLines[$i] -ceq $trackedBlobs[$chunk[$i]]) { continue }
            $checkedOut = Invoke-ReinstallGitBytes -Arguments @('-C', $tgt, 'cat-file', '--filters', "HEAD:./$($chunk[$i])")
            try { $onDisk = [IO.File]::ReadAllBytes((Get-ContainedTargetPath -Relative $chunk[$i])) } catch { $onDisk = $null }
            if ($null -eq $checkedOut -or $null -eq $onDisk) {
                [Console]::Error.WriteLine("CANT-VERIFY: -Reinstall could not compare '$($chunk[$i])' with commit $reinstallCommit, so it cannot show the commit holds what it would delete. Repair Git or make the file readable, then re-run. Nothing was changed.")
                exit 4
            }
            if (-not [string]::Equals([Convert]::ToBase64String($checkedOut), [Convert]::ToBase64String($onDisk), [StringComparison]::Ordinal)) { $reinstallDiffers.Add($chunk[$i]) }
        }
    }
    if ($reinstallDiffers.Count -gt 0) {
        [Console]::Error.WriteLine("ERROR: Refusing reinstall: $($reinstallDiffers.Count) file(s) on disk differ from commit $reinstallCommit although git status shows them unchanged (a clean filter keeps part of them out of Git, or Git has not noticed an edit), and -Reinstall would delete or rewrite them with no backup: $($reinstallDiffers -join ', '). Copy what you need out of the repository; to take the commit's version instead, delete the file, then run  git checkout $reinstallCommit -- <path>  (Git skips a file it believes unchanged). Then re-run. Nothing was changed.")
        exit 4
    }
    # The consumer-owned pre-commit hook may still run a helper the sweep would delete: keep it, as an update does.
    if ($legacyGitHookInspection.Kind -in @('LEGACY', 'CANT-VERIFY')) {
        foreach ($dependency in $legacyGitHookInspection.Dependencies) {
            $at = -1
            for ($i = 0; $i -lt $reinstallSweep.Count; $i++) { if ($reinstallSweep[$i] -ieq $dependency) { $at = $i; break } }
            if ($at -ge 0) {
                $keptDependency = $reinstallSweep[$at]
                $reinstallSweep.RemoveAt($at)
                $reconciliationMessages.Add("MIGRATION: -Reinstall kept '$keptDependency': the consumer-owned .git/hooks/pre-commit may still run it. Remove or replace that hook, then delete '$keptDependency'.")
            }
        }
    }
    $reinstallSweep.Sort([StringComparer]::Ordinal)
}
# A path in a printed command, single-quoted so a $ in it does not expand when pasted into PowerShell, which also reads
# U+2018, U+2019, U+201A and U+201B as single quotes: each is doubled, or a folder named Bob's (typographic) breaks the line.
$quote = { param([string]$Text) "'" + ($Text -replace ('[''' + [char]0x2018 + [char]0x2019 + [char]0x201A + [char]0x201B + ']'), '$0$0') + "'" }
# -Reinstall installs this release's CLAUDE.md and AGENTS.md too: the old ones, in an older release's format, move to
# docs/pre-adoption/ as a brownfield install's would, and the adoption marker hands them to /adopt. A file equal to this
# release's stays. Neither moves while an adoption is pending (its marker is never replaced), or when one to move is
# not a regular file or not held by the commit as it is on disk; the LAYOUT line says which. Decided here, before the
# stale-reference scan below, which then leaves the moved files out.
$reinstallArchivePlan = New-Object System.Collections.Generic.List[object]
$reinstallLayoutNote = $null
$reinstallAdoptionPending = $false
if ($Reinstall) {
    $instructionMoves = New-Object System.Collections.Generic.List[string]
    if (Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative '.claude/adoption-pending.json') -ErrorAction SilentlyContinue) {
        $reinstallAdoptionPending = $true
        $reinstallLayoutNote = 'LAYOUT: .claude/adoption-pending.json shows an adoption still pending, so -Reinstall did not move CLAUDE.md or AGENTS.md to docs/pre-adoption/ (that would replace its marker). After /adopt, bring AGENTS.md to this release''s sections by hand (docs/upgrade-checklist.md).'
    } else {
        $instructionLeft = $null
        foreach ($name in @('CLAUDE.md', 'AGENTS.md')) {
            $instructionPath = Get-ContainedTargetPath -Relative $name
            $instructionEntry = Get-Item -Force -LiteralPath $instructionPath -ErrorAction SilentlyContinue
            if ($null -eq $instructionEntry) { continue }
            if ($instructionEntry.PSIsContainer -or (Get-ReparsePointAncestor -Path $instructionPath)) { $instructionLeft = "$name is not a regular file in the repository"; break }
            try {
                if ($name -ceq 'CLAUDE.md') {
                    # No CLAUDE.md ships any more: one that holds only the framework's own lines (the released stub) is removed,
                    # and anything else moves to docs/pre-adoption/ as before. A file that is not UTF-8 holds text the framework cannot read: it moves.
                    $instructionSame = $false
                    try {
                        $claudeReinstallText = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($instructionPath)).TrimStart([char]0xFEFF)
                        $instructionSame = $null -ne $retiredClaude -and (Get-ClaudeFrameworkSplit -Text $claudeReinstallText -Stub $retiredClaude).AllFramework
                    } catch [Text.DecoderFallbackException] { $instructionSame = $false }
                } else {
                    $instructionSame = (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes($instructionPath))) -ceq (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes((Join-Path $src $name))))
                }
            }
            catch {
                [Console]::Error.WriteLine("CANT-VERIFY: '$name' could not be read to decide whether -Reinstall moves it to docs/pre-adoption/. Make it readable, then re-run. Nothing was changed.")
                exit 4
            }
            if ($instructionSame -and ($name -cne 'CLAUDE.md' -or $reinstallTracked.Contains($name) -and -not $reinstallSkipped.Contains($name))) {
                # The commit holds the stub as it is on disk (the check above), so deleting it loses nothing: the sweep removes it.
                if ($name -ceq 'CLAUDE.md') { $reinstallSweep.Add($name) }
                continue
            }
            if (-not $reinstallTracked.Contains($name) -or $reinstallSkipped.Contains($name)) { $instructionLeft = "commit $reinstallCommit does not hold $name as it is on disk (Git does not track it, or is told not to see its changes)"; break }
            $instructionMoves.Add($name)
        }
        if ($instructionLeft) {
            $instructionMoves.Clear()
            $reinstallLayoutNote = "LAYOUT: $instructionLeft, so -Reinstall left CLAUDE.md and AGENTS.md as they are. Bring them to this release's format by hand: merge CLAUDE.md into AGENTS.md, compare AGENTS.md with this release's sections, then delete CLAUDE.md (docs/upgrade-checklist.md)."
        }
    }
    foreach ($name in $instructionMoves) {
        $rel = "docs/pre-adoption/$name"
        $dest = Get-ContainedTargetPath -Relative $rel
        $destinationReparse = Get-ReparsePointAncestor -Path $dest
        if ($destinationReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing reinstall: the archive for $name, '$rel', traverses reparse/symlink '$destinationReparse'. Remove the link, then re-run. Nothing was changed.")
            exit 3
        }
        if (Get-Item -Force -LiteralPath $dest -ErrorAction SilentlyContinue) {
            # Only a file whose bytes on disk are the commit's is in the commit; deleting any other loses it, an uncommitted edit included.
            $earlierHeld = $reinstallTracked.Contains($rel) -and -not $reinstallSkipped.Contains($rel)
            if ($earlierHeld) {
                # Tracked is read from the index, but only HEAD's copy is in a commit: a path HEAD lacks (staged, never
                # committed) or holds as a folder is not held. A lookup or comparison that did not run shows nothing, and
                # saying no commit holds the file may then be false.
                $earlierCant = "CANT-VERIFY: -Reinstall could not compare '$rel' with commit $reinstallCommit, so it cannot tell whether that commit keeps the earlier archive there. Repair Git or make the file readable, then re-run. Nothing was changed."
                $earlierInHead = Invoke-GitRecords -GitPath $reinstallGit -Arguments @('-C', $tgt, 'ls-tree', '-z', 'HEAD', '--', $rel)
                if ($null -eq $earlierInHead) { [Console]::Error.WriteLine($earlierCant); exit 4 }
                $earlierBlobPattern = '^[0-7]{6} blob [0-9a-f]+\t' + [regex]::Escape($rel) + '$'
                $earlierHeld = @($earlierInHead | Where-Object { $_ -cmatch $earlierBlobPattern }).Count -eq 1
            }
            if ($earlierHeld) {
                $earlierCommitted = Invoke-ReinstallGitBytes -Arguments @('-C', $tgt, 'cat-file', '--filters', "HEAD:./$rel")
                try { $earlierOnDisk = [IO.File]::ReadAllBytes($dest) } catch { $earlierOnDisk = $null }
                if ($null -eq $earlierCommitted -or $null -eq $earlierOnDisk) { [Console]::Error.WriteLine($earlierCant); exit 4 }
                $earlierHeld = [string]::Equals([Convert]::ToBase64String($earlierCommitted), [Convert]::ToBase64String($earlierOnDisk), [StringComparison]::Ordinal)
            }
            $earlierRemedy = if ($earlierHeld) { "Move it out of docs/pre-adoption/ or delete it, commit that (commit $reinstallCommit keeps it), then re-run." } else { 'Git does not track it as it is on disk, so no commit holds it: move it out of the repository, then re-run.' }
            [Console]::Error.WriteLine("ERROR: Refusing reinstall: -Reinstall moves the old $name to '$rel', which already exists (an earlier adoption's archive, most likely). $earlierRemedy Nothing was changed.")
            exit 3
        }
        $parent = Split-Path -Parent $dest
        while ($parent -and $parent.StartsWith($tgt, [StringComparison]::OrdinalIgnoreCase) -and $parent -ne $tgt) {
            if ((Test-Path -LiteralPath $parent) -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
                [Console]::Error.WriteLine("ERROR: Refusing reinstall: the archive folder for $name, '$parent', is not a directory. Nothing was changed.")
                exit 3
            }
            $parent = Split-Path -Parent $parent
        }
        $reinstallArchivePlan.Add([pscustomobject]@{ Original = (Get-ContainedTargetPath -Relative $name); OriginalRelative = $name; Relative = $rel; Destination = $dest })
    }
    if ($reinstallArchivePlan.Count -gt 0) {
        $detected = @($reinstallArchivePlan | ForEach-Object { $_.OriginalRelative })
        $reinstallLayoutNote = "LAYOUT: moving $($detected -join ' and '), written in an older release's format, to docs/pre-adoption/ and installing this release's; .claude/adoption-pending.json hands them to /adopt, which merges your project text into this release's sections. Commit $reinstallCommit holds them too."
    }
}

# .agents/skills is shared with other agents, so a team's own skill can sit at a workflow wrapper's
# path. A link or a file where the wrapper needs a folder is the team's in every mode: kept, since the
# installer never writes through a link. Otherwise a fresh install archives a colliding file, and an
# update decides by content and history: a file without the sentence naming its command as the single
# source of truth is the team's, kept on every update; one with it repeats the framework's prompt or
# wrapper and is replaced, but saved first when the previous manifest did not own the path. A kept
# path stays out of the manifest this run writes, so an owned path is one the framework wrote.
$teamSkillPaths = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
# Every file this update saves before replacing it: wrappers below, other files the framework did not write further down.
$updateBackups = New-Object System.Collections.Generic.List[object]
# Every file it would have saved that the last commit holds as it is on disk, so it saves no copy (Get-HeadHeldCommit).
$headHeldSaves = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$priorManifest = if (Test-Path -LiteralPath 'variable:previous') { $previous } else { $null }
# The framework's bridge, .claude/rules/framework.md: two imports that give Claude Code AGENTS.md and the framework rules.
# It is not written, and a CLAUDE.md that still imports them stays the route, when .claude/rules is or lies below a link (the
# update never writes through one) or a file of the team's already sits at that path (the previous manifest does not list it, and
# its bytes differ: it loads as instructions, so replacing it would silently drop its rules). The path joins the kept team
# paths, which the copy loop skips and the manifest this run writes leaves out, so each later update looks again.
$bridgeRel = '.claude/rules/framework.md'
$bridgeBlocked = $null
if ($incoming.ByPath.ContainsKey($bridgeRel) -and -not $Reinstall) {
    $bridgeFull = Get-ContainedTargetPath -Relative $bridgeRel
    $bridgeLink = Get-ReparsePointAncestor -Path $bridgeFull
    if ($bridgeLink) {
        $bridgeBlocked = [pscustomobject]@{ Kind = 'link' }
        $reconciliationMessages.Add("CANT-VERIFY: did not write ${bridgeRel}: it is, or lies below, a link ($bridgeLink), and this update never writes through a link. A CLAUDE.md that still imports AGENTS.md and the framework rules stays the route Claude Code reads them by and is kept. To finish the move, write the two lines @../../AGENTS.md and @../../.github/instructions/framework-rules.instructions.md (docs/reference.md > Files and ownership) into $bridgeRel in the linked folder, or replace the link with a folder, then run the update again.")
    } elseif ($updateMode) {
        $bridgeExisting = Get-Item -Force -LiteralPath $bridgeFull -ErrorAction SilentlyContinue
        if ($null -ne $bridgeExisting -and -not ($null -ne $priorManifest -and $priorManifest.ByPath.ContainsKey($bridgeRel))) {
            $bridgeSame = $false
            if (-not $bridgeExisting.PSIsContainer) {
                try { $bridgeSame = (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes($bridgeFull))) -ceq (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes((Join-Path $src $bridgeRel)))) } catch { $bridgeSame = $false }
            }
            if (-not $bridgeSame) {
                $bridgeBlocked = [pscustomobject]@{ Kind = 'team' }
                $reconciliationMessages.Add("NOTICE: did not write ${bridgeRel}: a file of yours is there, and Claude Code and Copilot CLI load it as instructions. A CLAUDE.md that still imports AGENTS.md and the framework rules stays the route Claude Code reads them by and is kept. Rename your file (any other name under .claude/rules/ loads the same way), then run the update again.")
            }
        }
    }
    if ($bridgeBlocked) { [void]$teamSkillPaths.Add($bridgeRel) }
}
$layoutClaudeEnd = if ($bridgeBlocked) { "making CLAUDE.md the two-import stub, because $bridgeRel could not be written (see the line about it above)" } else { "removing CLAUDE.md, because Claude Code now loads AGENTS.md through $bridgeRel" }
$runName = if ($updateMode) { 'update' } else { 'install' }
# A link at the backup path, symbolic or hard, may be the file itself, so it never counts as a save.
function Test-HeldBytes {
    param([string]$Relative, [byte[]]$Bytes)
    $held = $null
    $heldItem = Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative $Relative) -ErrorAction SilentlyContinue
    if ($null -eq $heldItem -or (Test-IsLinkEntry $heldItem) -or [string]$heldItem.LinkType -eq 'HardLink') { return $false }
    try { $held = [IO.File]::ReadAllBytes($heldItem.FullName) } catch { return $false }
    return [string]::Equals([Convert]::ToBase64String($held), [Convert]::ToBase64String($Bytes), [StringComparison]::Ordinal)
}
# A saved copy must never load as a live skill, command, agent, instruction, ignore or attribute file, nor be a live
# repository: agents read a .claude, .agents or .github folder nested anywhere, and Git a nested .gitignore,
# .gitattributes or .git. So below a save root a name starting with '.' gains a leading '_', and so does one already
# starting with '_', which keeps two paths from ever saving to one name.
function ConvertTo-SavedRelative {
    param([string]$Relative)
    return (@($Relative.Split('/') | ForEach-Object { if ($_ -match '^[._]') { "_$_" } else { $_ } }) -join '/')
}
# The name beside $Relative for content $Bytes: its SHA-256 (16 hex digits) before the extension.
function ConvertTo-DigestRelative {
    param([string]$Relative, [byte[]]$Bytes)
    $folder = $Relative.Substring(0, $Relative.LastIndexOf('/') + 1)
    $leaf = $Relative.Substring($folder.Length)
    $digest = (Get-Sha256Hex -Bytes $Bytes).Substring(0, 16)
    $dot = $leaf.LastIndexOf('.')
    return $folder + $(if ($dot -gt 0) { $leaf.Substring(0, $dot) + ".$digest" + $leaf.Substring($dot) } else { "$leaf.$digest" })
}
# Where an update saves a file before replacing it. An earlier run's copy (a re-run after a failed save) counts as
# saved. A different file at $Preferred, or a path Git tracks there, is never written: this copy goes beside it, named
# by its own SHA-256, and State 'taken' means that name holds other content or is tracked too. A link on the save path
# is refused, never read through.
function Find-UpdateBackup {
    param([string]$Preferred, [byte[]]$Bytes)
    if (Get-ReparsePointAncestor -Path (Get-ContainedTargetPath -Relative $Preferred)) { [void](Assert-SafeTargetMutation -Relative $Preferred) }
    $tracked = Get-BackupTracked
    $relative = $Preferred
    if (-not (Test-HeldBytes -Relative $relative -Bytes $Bytes) -and
        ($tracked.Contains($relative) -or $null -ne (Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative $relative) -ErrorAction SilentlyContinue))) {
        $relative = ConvertTo-DigestRelative -Relative $relative -Bytes $Bytes
    }
    $state = 'taken'
    if (Test-HeldBytes -Relative $relative -Bytes $Bytes) { $state = 'saved' }
    elseif (-not $tracked.Contains($relative) -and $null -eq (Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative $relative) -ErrorAction SilentlyContinue)) { $state = 'free' }
    return [pscustomobject]@{ Relative = $relative; State = $state }
}
# A copy the skill backup or the layout move saves never goes onto a path Git tracks: it goes beside it under its
# SHA-256 name, untracked and so kept out by '*'. Refuses before any change when that name is tracked too.
function Get-UntrackedSaveRelative {
    param([string]$Relative, [string]$Source)
    $tracked = Get-BackupTracked
    if (-not $tracked.Contains($Relative)) { return $Relative }
    $beside = $null
    try { $beside = ConvertTo-DigestRelative -Relative $Relative -Bytes ([IO.File]::ReadAllBytes($Source)) } catch { $beside = $null }
    if ($null -eq $beside -or $tracked.Contains($beside)) {
        [Console]::Error.WriteLine("ERROR: Refusing update: Git tracks $Relative, where this update must save a copy of a file of yours, and its name beside it is tracked too or the file could not be read; '*' hides only what Git does not track. Untrack the folder (git rm -r --cached .claude/framework-update-backup, then commit), then re-run the update. Nothing was changed.")
        exit 3
    }
    return $beside
}
foreach ($relative in $incomingPaths) {
    $agentsSkill = [regex]::Match($relative, '^\.agents/skills/([a-z0-9-]+)/SKILL\.md$')
    if (-not $agentsSkill.Success) { continue }
    $workflow = $agentsSkill.Groups[1].Value
    $blocker = $null
    $blockerIsLink = $false
    foreach ($onPath in '.agents', '.agents/skills', ".agents/skills/$workflow", $relative) {
        $item = Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative $onPath) -ErrorAction SilentlyContinue
        if ($null -eq $item) { break }
        $blockerIsLink = (Test-IsLinkEntry $item)
        if ($blockerIsLink -or ($onPath -cne $relative -and -not $item.PSIsContainer)) { $blocker = $onPath; break }
    }
    # Under -Reinstall a tracked file the sweep deletes is not the team's to keep.
    if ($blocker -and $Reinstall -and -not $blockerIsLink -and $reinstallSweep.Contains($blocker)) { $blocker = $null }
    if ($blocker) {
        [void]$teamSkillPaths.Add($relative)
        if ($blockerIsLink) {
            $reconciliationMessages.Add("CANT-VERIFY: '$blocker' is a link, which the $runName never writes through, so it kept the link and did not install $relative. To get the framework's /$workflow in VS Code, copy that wrapper from the framework to where the link leads, or replace the link with a folder, then re-run the $runName.")
        } else {
            $reconciliationMessages.Add("CANT-VERIFY: '$blocker' is a file where the framework's /$workflow wrapper needs a folder, so the $runName kept it and did not install $relative. To get the framework's /$workflow in VS Code, move that file elsewhere, then re-run the $runName.")
        }
        continue
    }
    if (-not $updateMode -or $Reinstall) { continue }
    $destination = Get-ContainedTargetPath -Relative $relative
    if ($null -eq (Get-Item -Force -LiteralPath $destination -ErrorAction SilentlyContinue)) { continue }
    $existingBytes = $null
    $existingText = $null
    try {
        $existingBytes = [IO.File]::ReadAllBytes($destination)
        $existingText = [Text.UTF8Encoding]::new($false, $true).GetString($existingBytes)
    } catch { $existingText = $null }
    if ($null -eq $existingText -or -not $existingText.Contains('`.claude/commands/' + $workflow + '.md` is the single source of truth')) {
        [void]$teamSkillPaths.Add($relative)
        $reconciliationMessages.Add("CANT-VERIFY: '$relative' is not the framework's /$workflow wrapper, so the update kept it and did not install the wrapper there. To get the framework's /$workflow in VS Code, move your skill to another folder, then re-run the update.")
        continue
    }
    $incomingText = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes((Join-Path $src $relative)))
    if ([string]::Equals($existingText.Replace("`r`n", "`n"), $incomingText.Replace("`r`n", "`n"), [StringComparison]::Ordinal)) { continue }
    if ($null -ne $priorManifest -and $priorManifest.ByPath.ContainsKey($relative)) { continue }
    $unowned = if ($null -eq $priorManifest) { 'there is no usable previous framework-ownership.json' } else { 'the previous framework-ownership.json does not list it' }
    $heldIn = Get-HeadHeldCommit -Relative $relative -Bytes $existingBytes
    if ($heldIn) {
        [void]$headHeldSaves.Add($relative)
        $reconciliationMessages.Add("NOTICE: '$relative' holds the framework's /$workflow text, but $unowned, so the update installs the wrapper there; your version is $(Format-HeadHeld -Relative $relative -Commit $heldIn), so no copy is saved. Keep any change you need in AGENTS.md or a project skill.")
        continue
    }
    $backup = Find-UpdateBackup -Preferred ".claude/framework-update-backup/agents-skills/$workflow/SKILL.md" -Bytes $existingBytes
    if ($backup.State -eq 'saved') {
        $reconciliationMessages.Add("NOTICE: '$relative' is already saved at $($backup.Relative), so the update installs the framework's /$workflow wrapper there. Keep any change you need in AGENTS.md or a project skill.")
        continue
    }
    if ($backup.State -eq 'taken') {
        [Console]::Error.WriteLine("ERROR: Refusing update: '$relative' must be saved before the framework's /$workflow wrapper replaces it, and both $(".claude/framework-update-backup/agents-skills/$workflow/SKILL.md") and $($backup.Relative) already hold other content. Move them out of .claude/framework-update-backup/agents-skills/$workflow/, then re-run the update. Nothing was changed.")
        exit 3
    }
    $updateBackups.Add([pscustomobject]@{ Source = $destination; Relative = $backup.Relative; SourceRelative = $relative })
    $reconciliationMessages.Add("NOTICE: '$relative' holds the framework's /$workflow text, but $unowned, so the update saves it to $($backup.Relative), then installs the wrapper. Keep any change you need in AGENTS.md or a project skill.")
}

# A retirement can delete only where the immediately previous manifest grants authority. That
# limitation must not hide high-risk residuals on later updates after the new manifest no longer
# owns them. Inspect exact ledger paths read-only; this diagnostic grants no deletion authority.
if ($updateMode -and -not $Reinstall) {
    foreach ($retiredPath in @($retirementLedger.Keys | Sort-Object)) {
        $isGitHubSkill = $retiredPath -match '^\.github/skills/([^/]+)/'
        $slug = if ($isGitHubSkill) { $Matches[1] } else { $null }
        $isRetiredClaudeSkill = $retiredPath -match '^\.claude/skills/([^/]+)/SKILL\.md$'
        $claudeSkillSlug = if ($isRetiredClaudeSkill) { $Matches[1] } else { $null }
        $isRetiredSyncScript = $retiredPath -in @('scripts/sync-agent-files.ps1', 'scripts/sync-agent-files.sh')
        $isRetiredGitHookHelper = $retiredPath -in $legacyGitHookRetiredDependencies
        $isRetiredPrompt = $retiredPath -match '^\.github/prompts/([a-z0-9-]+)\.prompt\.md$'
        $promptWorkflow = if ($isRetiredPrompt) { $Matches[1] } else { $null }
        # Renamed, not dropped: Copilot CLI and Claude Code each ship a built-in /security-review.
        $isRenamedSecurityReview = $retiredPath -cin @('.claude/commands/security-review.md', '.agents/skills/security-review/SKILL.md')
        # Its prompt file, retired in 0.94.0, now names the renamed wrapper in the two prompt arms below.
        if ($promptWorkflow -ceq 'security-review') { $promptWorkflow = 'security-gate' }
        # Every retained retired path is reported. This was an allow-list of five categories, so a
        # path retired in any later release was preserved in silence -- and each new retirement had
        # to remember to add itself, which is the same shape of defect the list was added to fix.
        # Specific advice below still wins where it exists; the generic arm covers the rest.
        if ($deletePlan.Contains($retiredPath)) {
            # A retired skill's folder can hold consumer files and protected AGENTS.md can still name it;
            # neither is the installer's to change, so say what remains. A plain /rebootstrap stops when only
            # framework-owned paths changed, so name the forced run.
            if ($isRetiredClaudeSkill) {
                $reconciliationMessages.Add("NOTICE: framework skill '$claudeSkillSlug' was retired in $($retirementLedger[$retiredPath].Version); this update removes its unmodified SKILL.md. Other files in .claude/skills/$claudeSkillSlug/ are yours: they stay, or move to .claude/disabled-skills/$claudeSkillSlug/ when LEARNINGS.md disables that skill, and /rebootstrap full reads a references/project-pattern.md that stays there as a lead for a project skill. Its line in AGENTS.md > Common Tasks goes too when it is exactly the line the framework shipped; a line this update keeps is named below.")
            }
            if ($isRenamedSecurityReview) {
                $reconciliationMessages.Add("NOTICE: this update removes the unmodified '$retiredPath': this framework's /security-review is now /security-gate (.claude/commands/security-gate.md). Type /security-gate; in Copilot CLI and Claude Code, /security-review now runs the host's own built-in security review.")
            }
            continue
        }
        $candidate = Get-ContainedTargetPath -Relative $retiredPath
        try { $entry = Get-LiteralItem -Path $candidate }
        catch [Management.Automation.ItemNotFoundException] { continue }
        catch {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired path '$retiredPath' could not be examined; preserving it without inspection.")
            continue
        }
        $reparse = Get-ReparsePointAncestor -Path $candidate
        if ($reparse) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired path '$retiredPath' traverses reparse/symlink '$reparse'; preserving it without inspection.")
            continue
        }
        if ($isGitHubSkill) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired path '$retiredPath' was not deleted; it may shadow canonical .claude/skills/$slug. Move intentional customization to .claude/skills/$slug and remove the retained GitHub copy after review.")
        } elseif ($isRetiredClaudeSkill) {
            # The ledger is shared by every stack, so a file here may be a team's own skill at a generic name.
            # A /bootstrap draft says so in its frontmatter; anything else may be the former framework recipe.
            $isDiscoveredSkill = $false
            if (-not $entry.PSIsContainer) {
                try { $isDiscoveredSkill = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($candidate)) -match '(?m)^origin:\s*discovered\s*$' }
                catch { $isDiscoveredSkill = $false }
            }
            if (-not $isDiscoveredSkill) {
                $reconciliationMessages.Add("CANT-VERIFY: '$retiredPath' sits at the slug of a framework skill retired in $($retirementLedger[$retiredPath].Version) and loads as a skill, unless LEARNINGS.md disables '$claudeSkillSlug', in which case this update moves .claude/skills/$claudeSkillSlug/ to .claude/disabled-skills/$claudeSkillSlug/. If it is that former framework recipe, remove it after review together with the '$claudeSkillSlug' line in AGENTS.md > Common Tasks; a skill your team wrote can stay, with its line. Other files in that folder are yours.")
            }
        } elseif ($isRetiredSyncScript) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired path '$retiredPath' was not deleted; running it may recreate higher-priority .github/skills shadows. Do not run it; migrate or retire it after review.")
        } elseif ($isRetiredGitHookHelper) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired Git-hook helper '$retiredPath' remains. Remove it only after confirming no consumer-owned hook depends on it; run $followUpPowerShell scripts/framework-doctor.ps1 for the current classification.")
        } elseif ($retiredPath -eq 'scripts/ci/bitbucket-pipelines.example.yml') {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired sample '$retiredPath' remains. It targets an unsupported Linux container; remove it after review and use a Windows/PowerShell CI example instead.")
        } elseif ($retiredPath -in @('scripts/build-architecture-html.ps1', 'scripts/build-architecture-html.sh')) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired generator '$retiredPath' remains. The generated architecture view is retired and has no replacement command; its output loaded third-party script from the network each time it was opened. Read docs/ARCHITECTURE.md directly, then remove this generator and any page it produced after review.")
        } elseif ($retiredPath.StartsWith('docs/presentation/', [StringComparison]::Ordinal)) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired presentation file '$retiredPath' remains. The deck is no longer installed; the current copy is in '$(Join-Path $src 'presentation')'. Delete '$retiredPath' after review.")
        } elseif ($isRetiredPrompt -and $teamSkillPaths.Contains(".agents/skills/$promptWorkflow/SKILL.md")) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired prompt file '$retiredPath' remains, and the update kept your own skill, file or link at .agents/skills/$promptWorkflow or above it, so the framework's wrapper for /$promptWorkflow is not installed there; VS Code's Copilot harness does not load prompt files. Keep any change you need in AGENTS.md or a project skill, then delete the prompt file after review.")
        } elseif ($isRetiredPrompt -and $incoming.ByPath.ContainsKey(".agents/skills/$promptWorkflow/SKILL.md")) {
            # These prompts were replaced, not dropped: the generic arm below would say there is no replacement.
            $reconciliationMessages.Add("CANT-VERIFY: retained retired prompt file '$retiredPath' remains. Its workflow now ships as the skill .agents/skills/$promptWorkflow/SKILL.md, which runs .claude/commands/$promptWorkflow.md, and VS Code's Copilot harness does not load prompt files. Keep any change you need in AGENTS.md or a project skill, because an update replaces framework files, then delete the prompt file after review; a prompt your team wrote itself, rather than edited, can stay.")
        } elseif ($retiredPath -eq 'NOTICE-ai-tech-lead.md') {
            # Not a command: a notice the team edited or wrote is theirs, so the generic remove-it advice does not fit.
            $reconciliationMessages.Add("NOTICE: '$retiredPath' remains because it differs from every notice this framework shipped. The framework no longer ships a notice; the file is yours to keep or delete.")
        } elseif ($isRenamedSecurityReview) {
            $reconciliationMessages.Add("CANT-VERIFY: retained retired path '$retiredPath' remains. This framework's /security-review is now /security-gate (.claude/commands/security-gate.md); the old command file and its Copilot wrapper are both retired, and an update removes each unmodified copy, so a kept wrapper can point at a command file that is gone. On Copilot CLI a skill kept under the old name also shares that name with the CLI's built-in security agent, which the agent may run instead. If this is the framework's former file with your edits, keep any change you need in AGENTS.md or a project skill, then delete it after review; a skill your team wrote itself can stay under another name.")
        } else {
            $twin = if ($retiredPath.EndsWith('.sh', [StringComparison]::OrdinalIgnoreCase)) {
                $retiredPath.Substring(0, $retiredPath.Length - 3) + '.ps1'
            } else { $null }
            # Naming a twin that is itself retired sends the consumer to another dead path.
            if ($twin -and -not $retirementLedger.ContainsKey($twin)) {
                $reconciliationMessages.Add("CANT-VERIFY: retained retired framework path '$retiredPath' remains. Do not execute it; migrate references to '$twin' and remove the retired file after review.")
            } else {
                $reconciliationMessages.Add("CANT-VERIFY: retained retired framework path '$retiredPath' remains. It is retired with no replacement command; remove the file and any reference to it after review.")
            }
        }
    }
}

# Protected carriers and consumer CI are not overwritten merely to repair stale commands. Report
# exact current-release retirements and a concrete replacement before the WhatIf boundary so dry-run
# and apply classify the same bytes. Enumeration is bounded and never follows reparse points.
$retiredReferenceReplacements = @{}
$retiredReferenceNotes = @{}
$retiredReferencePatterns = @{}
$retiredReferenceGone = @{}
# What may follow a retired name: the end, whitespace, a quote, a bracket or a separator, or a full stop that ends a sentence
# (then whitespace or the end), so '/security-review.' matches and '/security-review.md' does not.
$retiredReferenceEnd = '(?=$|[\s"''`(){}\[\],;:]|\.(?:$|\s))'
if ($updateMode -and (Compare-ReleaseVersion -Left $incomingVersion -Right '0.83.0') -ge 0) {
    $retiredReferenceReplacements['install.sh'] = "$followUpPowerShell install.ps1"
    $retiredReferenceReplacements['scripts/install.sh'] = "$followUpPowerShell scripts/install.ps1"
}
if ($updateMode) {
    # Renamed, not dropped. Not gated on the incoming version like the ledger loop below: once
    # this installer replaces the framework's files, the old name reaches only a host's built-in command.
    # The successor is bare: a replacement that still held the old name would be reported again once applied.
    $retiredReferenceReplacements['/security-review'] = '/security-gate'
    $retiredReferenceReplacements['.claude/commands/security-review.md'] = '.claude/commands/security-gate.md'
    $retiredReferenceNotes['/security-review'] = ' Leave a dated history entry, or a mention that deliberately names the host''s own built-in command of the old name, as it is.'
    # Gone with no successor: the command that wrote the Copilot mirrors, and the script that copied skills to .github/skills
    # (named with or without its extension; its .sh twin has its own line below). The line says so instead of a replacement.
    foreach ($gone in @(@('/generate-copilot', 'command', '.claude/commands/generate-copilot.md', ''), @('scripts/sync-agent-files', 'script', 'scripts/sync-agent-files.ps1', '(?:\.ps1)?'))) {
        $retiredReferenceReplacements[$gone[0]] = $null
        $retiredReferenceGone[$gone[0]] = "the framework retired that $($gone[1]) in $($retirementLedger[$gone[2]].Version) and it has no successor: remove the sentence, or say what your team does instead"
        $retiredReferencePatterns[$gone[0]] = '(?i)(?<![A-Za-z0-9_./-])(?:\./)?' + [regex]::Escape($gone[0]) + $gone[3] + $retiredReferenceEnd
    }
}
foreach ($retiredPath in $(if ($updateMode) { @($retirementLedger.Keys) } else { @() })) {
    # Keep diagnostics cumulative: a consumer may skip the release that first retired the path.
    if ((Compare-ReleaseVersion -Left $retirementLedger[$retiredPath].Version -Right $incomingVersion) -gt 0) { continue }
    if ($retiredPath -in @('scripts/setup-git-hooks.ps1', 'scripts/setup-git-hooks.sh')) {
        $retiredReferenceReplacements[$retiredPath] = "the setup feature is retired; inspect .git/hooks/pre-commit, remove or replace the old convenience hook manually, then run $followUpPowerShell scripts/framework-doctor.ps1"
    } elseif ($retiredPath -eq 'scripts/ci/bitbucket-pipelines.example.yml') {
        $retiredReferenceReplacements[$retiredPath] = "the Linux container sample is retired; use a Windows runner with $followUpPowerShell scripts/docs-sync-check.ps1"
    } elseif ($retiredPath -in @('scripts/build-architecture-html.ps1', 'scripts/build-architecture-html.sh')) {
        # Both twins retire with no successor command. The generic .sh arm below would name a .ps1
        # that is itself retired, and would stop emitting entirely once that .ps1 left the incoming
        # manifest -- silently dropping a migration message the consumer already relied on.
        $retiredReferenceReplacements[$retiredPath] = 'the generated architecture view is retired; read docs/ARCHITECTURE.md directly'
    } elseif ($retiredPath.EndsWith('.sh', [StringComparison]::OrdinalIgnoreCase)) {
        $powerShellPath = $retiredPath.Substring(0, $retiredPath.Length - 3) + '.ps1'
        if ($incoming.ByPath.ContainsKey($powerShellPath)) {
            $retiredReferenceReplacements[$retiredPath] = "$followUpPowerShell $powerShellPath"
        } else {
            # The twin is retired or gone, so there is no successor to name. Emitting nothing here
            # is how a stale reference survives with no diagnostic at all.
            $retiredReferenceReplacements[$retiredPath] = 'that feature is retired and has no replacement command; remove the reference'
        }
    }
}

$protectedReferenceCandidates = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($relative in $protected + @('.claude/settings.local.json', '.gitlab-ci.yml', '.gitlab-ci.yaml',
    'azure-pipelines.yml', 'azure-pipelines.yaml', 'bitbucket-pipelines.yml', 'bitbucket-pipelines.yaml',
    'Jenkinsfile')) { [void]$protectedReferenceCandidates.Add($relative) }
# A file -Reinstall moves to docs/pre-adoption/ is replaced, not kept, so a stale reference in it is /adopt's to drop.
foreach ($entry in $reinstallArchivePlan) { [void]$protectedReferenceCandidates.Remove($entry.OriginalRelative) }
# The retired .github/copilot-instructions.md, read once here, before the stale-reference scan: a plain update (never a first
# install or -Reinstall) given -RemoveLeftovers removes a copy the framework wrote (Get-RetiredCopilotKind), so the scan
# leaves such a copy out.
# What happens to it is decided beside the instruction-file clean-up below, once Git has been asked about the tree. -Reinstall
# reads it too and names it as a plain update without the switch does, removing nothing: its sweep never reaches the file.
$copilotFile = $null
if ($updateMode -and $null -ne $retiredCopilot) {
    $copilotPath = Get-ContainedTargetPath -Relative $retiredCopilot.Path
    $copilotEntry = $null
    try { $copilotEntry = Get-LiteralItem -Path $copilotPath }
    catch [Management.Automation.ItemNotFoundException] { $copilotEntry = $null }
    catch { $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = 'could not be examined' } }
    if ($null -ne $copilotEntry) {
        if ($copilotEntry.PSIsContainer -or (Get-ReparsePointAncestor -Path $copilotPath) -or [string]$copilotEntry.LinkType -eq 'HardLink') {
            $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = 'is a symbolic link, a junction or a hard link, lies below one, or is not a regular file, and this update never reads or deletes through one' }
        } elseif ($copilotEntry.Length -gt 2097152) {
            $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = 'is larger than 2 MB, more than this update reads' }
        } else {
            $copilotBytes = $null; $copilotText = $null
            try { $copilotBytes = [IO.File]::ReadAllBytes($copilotPath) } catch { $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = 'could not be read' } }
            if ($null -ne $copilotBytes) {
                try { $copilotText = [Text.UTF8Encoding]::new($false, $true).GetString($copilotBytes) } catch { $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = 'is not valid UTF-8' } }
            }
            if ($null -ne $copilotText) {
                $copilotFile = [pscustomobject]@{ Path = $copilotPath; Problem = $null; Bytes = $copilotBytes; Kind = (Get-RetiredCopilotKind -Bytes $copilotBytes -Text $copilotText -Retired $retiredCopilot) }
            }
        }
    }
    # Only a copy this run goes on to remove leaves the scan: a released or generated copy with -RemoveLeftovers. A kept copy stays in it.
    if ($null -ne $copilotFile -and -not $copilotFile.Problem -and $copilotFile.Kind -cne 'team' -and $RemoveLeftovers -and -not $Reinstall) { [void]$protectedReferenceCandidates.Remove($retiredCopilot.Path) }
}
# The seeded team files still exactly a text an earlier release shipped there (Read-SupersededSeedFiles), read once here, before
# the stale-reference scan: a plain update replaces each with this release's text, so the scan leaves out one it can write. A
# link, a folder, a hard link, a file below a link, an unreadable or oversized file, this release's own text and any other text
# are left alone and not mentioned. Where the original goes is decided beside the copilot file below.
# -Reinstall does the same, here and for the old seed lines below, since it takes CLAUDE.md away and these texts still name it;
# it saves no copy, so a file its commit does not hold as it is on disk (Read-HeadState) is kept and named instead.
$seedRun = if ($Reinstall) { 'reinstall' } else { 'update' }
$seedHeadState = $null
if ($Reinstall) {
    $seedHeadState = Read-HeadState
    if ($seedHeadState.Commit -cne $reinstallCommit) { $seedHeadState = [pscustomobject]@{ Commit = $null; Blobs = $null; GitPath = $null } }
}
$seedUnheld = "is not in commit $reinstallCommit as it is on disk (Git does not track it, or is told not to see its changes), and -Reinstall saves no copy"
$seedCandidates = New-Object System.Collections.Generic.List[object]
if ($updateMode -and $null -ne $supersededSeeds) {
    foreach ($seed in $supersededSeeds) {
        $seedShipped = Join-Path $src $seed.Path
        if (-not (Test-Path -LiteralPath $seedShipped -PathType Leaf)) { continue }
        $seedPath = Get-ContainedTargetPath -Relative $seed.Path
        $seedEntry = $null
        try { $seedEntry = Get-LiteralItem -Path $seedPath } catch { continue }
        if ($seedEntry.PSIsContainer -or (Get-ReparsePointAncestor -Path $seedPath) -or [string]$seedEntry.LinkType -eq 'HardLink' -or $seedEntry.Length -gt 2097152) { continue }
        $seedBytes = $null
        try { $seedBytes = [IO.File]::ReadAllBytes($seedPath) } catch { continue }
        $seedDigest = Get-LfSha256 -Bytes $seedBytes
        $shippedBytes = [IO.File]::ReadAllBytes($seedShipped)
        if ($seedDigest -ceq (Get-LfSha256 -Bytes $shippedBytes) -or -not $seed.Hashes.Contains($seedDigest)) { continue }
        $seedKeep = $null
        try { $probe = [IO.File]::Open($seedPath, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
        catch {
            $cause = $_.Exception
            while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
            $seedKeep = "could not be opened for writing ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))"
        }
        # Where the original goes is decided here too, so a file kept for having nowhere to be saved stays in the scan.
        $seedHeld = $null; $seedBackup = $null
        if (-not $seedKeep) {
            $seedHeld = Get-HeadHeldCommit -Relative $seed.Path -Bytes $seedBytes -HeadState $seedHeadState
            if (-not $seedHeld -and $Reinstall) { $seedKeep = $seedUnheld }
            elseif (-not $seedHeld) {
                $seedBackup = Find-UpdateBackup -Preferred ".claude/framework-update-backup/seed-files/$(ConvertTo-SavedRelative -Relative $seed.Path)" -Bytes $seedBytes
                if ($seedBackup.State -eq 'taken') { $seedKeep = "has nowhere to be saved before it is replaced ($($seedBackup.Relative) already holds other content; move that file out of .claude/framework-update-backup/, then run the update again)" }
            }
        }
        $seedCandidates.Add([pscustomobject]@{ Relative = $seed.Path; Path = $seedPath; Bytes = $seedBytes; Shipped = $shippedBytes; Keep = $seedKeep; Held = $seedHeld; Backup = $seedBackup })
        if (-not $seedKeep) { [void]$protectedReferenceCandidates.Remove($seed.Path) }
    }
}
# The seeded team files other than the instruction pair that hold old seed lines the ledger lists (Read-SupersededSeedLines),
# read once here with the text a plain update leaves (Get-SeedLineCleanup). A file the block above replaces whole, or holds
# for a CANT-VERIFY, is not also line-cleaned; one this update cannot read is left alone and not mentioned, as above. Where
# the original goes is decided here; the file is written beside the seed replacements below.
$seedLineCandidates = New-Object System.Collections.Generic.List[object]
if ($updateMode -and $null -ne $supersededLines) {
    foreach ($relative in @($supersededLines.Keys | Where-Object { $_ -cne 'AGENTS.md' } | Sort-Object)) {
        if (@($seedCandidates | Where-Object Relative -ceq $relative).Count -gt 0) { continue }
        $linePath = Get-ContainedTargetPath -Relative $relative
        $lineEntry = $null
        try { $lineEntry = Get-LiteralItem -Path $linePath } catch { continue }
        if ($lineEntry.PSIsContainer -or (Get-ReparsePointAncestor -Path $linePath) -or [string]$lineEntry.LinkType -eq 'HardLink' -or $lineEntry.Length -gt 2097152) { continue }
        $lineBytes = $null; $lineText = $null
        try {
            $lineBytes = [IO.File]::ReadAllBytes($linePath)
            $lineText = [Text.UTF8Encoding]::new($false, $true).GetString($lineBytes)
        } catch { continue }
        $lineBom = $lineText.Length -gt 0 -and $lineText[0] -eq [char]0xFEFF
        if ($lineBom) { $lineText = $lineText.Substring(1) }
        # A line that names AGENTS.md as the file holding the instructions is changed only once the layout is known (below), so
        # both outcomes are worked out here: Cleanup without such lines, CleanupAll with them. Neither kind changes a retired
        # name, so the scan reads Cleanup's text either way.
        $lineAll = $supersededLines[$relative].ToArray()
        $lineCleanup = Get-SeedLineCleanup -Text $lineText -Entries @($lineAll | Where-Object { -not $_.NeedsAgents })
        $lineCleanupAll = if (@($lineAll | Where-Object { $_.NeedsAgents }).Count -gt 0) { Get-SeedLineCleanup -Text $lineText -Entries $lineAll } else { $lineCleanup }
        if ($lineCleanupAll.Changed -eq 0 -and $lineCleanupAll.HungKept.Count -eq 0) { continue }
        $lineKeep = $null; $lineHeld = $null; $lineBackup = $null
        if ($lineCleanupAll.Changed -gt 0) {
            try { $probe = [IO.File]::Open($linePath, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
            catch {
                $cause = $_.Exception
                while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
                $lineKeep = "could not be opened for writing ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))"
            }
            if (-not $lineKeep) {
                $lineHeld = Get-HeadHeldCommit -Relative $relative -Bytes $lineBytes -HeadState $seedHeadState
                if (-not $lineHeld -and $Reinstall) { $lineKeep = $seedUnheld }
                elseif (-not $lineHeld) {
                    $lineBackup = Find-UpdateBackup -Preferred ".claude/framework-update-backup/seed-files/$(ConvertTo-SavedRelative -Relative $relative)" -Bytes $lineBytes
                    if ($lineBackup.State -eq 'taken') { $lineKeep = "has nowhere to be saved before it is changed ($($lineBackup.Relative) already holds other content; move that file out of .claude/framework-update-backup/, then run the update again)" }
                }
            }
        }
        $seedLineCandidates.Add([pscustomobject]@{ Relative = $relative; Path = $linePath; Bytes = $lineBytes; HasBom = $lineBom; Cleanup = $lineCleanup; CleanupAll = $lineCleanupAll; Keep = $lineKeep; Held = $lineHeld; Backup = $lineBackup })
    }
}
# The MIGRATION lines for one file's text: one per retired path or command it names. A copy of the retired copilot file that
# the framework shipped or generated (Get-RetiredCopilotKind, on the text scanned here, in every mode) is not told to drop the
# command that wrote it; a team-written one is.
function Get-RetiredReferenceMessages {
    param([string]$Relative, [AllowEmptyString()][string]$Content)
    $frameworkCopilot = $null -ne $retiredCopilot -and $Relative -ceq $retiredCopilot.Path -and
        (Get-RetiredCopilotKind -Bytes ([Text.UTF8Encoding]::new($false).GetBytes($Content)) -Text $Content -Retired $retiredCopilot) -cne 'team'
    $Content = $Content -replace '\\', '/'
    $messages = @()
    foreach ($retiredPath in @($retiredReferenceReplacements.Keys | Sort-Object)) {
        if ($retiredPath -ceq '/generate-copilot' -and $frameworkCopilot) { continue }
        $pattern = if ($retiredReferencePatterns.ContainsKey($retiredPath)) { $retiredReferencePatterns[$retiredPath] } else { '(?i)(?<![A-Za-z0-9_./-])(?:\./)?' + [regex]::Escape($retiredPath) + $retiredReferenceEnd }
        if ($Content -match $pattern) {
            $todo = if ($retiredReferenceGone.ContainsKey($retiredPath)) { "$($retiredReferenceGone[$retiredPath])." } else { "replace that reference with: $($retiredReferenceReplacements[$retiredPath])." }
            $messages += "MIGRATION: protected consumer carrier '$Relative' names retired framework path '$retiredPath'. It was not overwritten; $todo$($retiredReferenceNotes[$retiredPath])"
        }
    }
    return , $messages
}
# The instruction pair is scanned once this run's text of each is known (the layout move, the clean-ups, the header stamp),
# below; what the scan read of each on disk waits here for a file this run leaves as it is.
$instructionPair = @('AGENTS.md', 'CLAUDE.md')
$deferredReferenceTexts = @{}
# What each file the scan reads holds once this run is done, for the CLAUDE.md mentions named further down.
$claudeMentionTexts = @{}

function Add-BoundedReferenceDirectory {
    param([string]$Relative, [int]$MaxDepth, [string[]]$Extensions)
    $directory = Get-ContainedTargetPath -Relative $Relative
    $rootReparse = Get-ReparsePointAncestor -Path $directory
    if ($rootReparse) {
        $reconciliationMessages.Add("CANT-VERIFY: protected reference directory '$Relative' traverses reparse/symlink '$rootReparse'; it was not followed.")
        return
    }
    try { $rootEntry = Get-LiteralItem -Path $directory }
    catch [Management.Automation.ItemNotFoundException] { return }
    catch { $reconciliationMessages.Add("CANT-VERIFY: protected reference directory '$Relative' could not be examined; no stale-command conclusion was inferred."); return }
    if ((Test-IsLinkEntry $rootEntry) -or -not $rootEntry.PSIsContainer) {
        $reconciliationMessages.Add("CANT-VERIFY: protected reference directory '$Relative' is linked or not a directory; it was not traversed.")
        return
    }
    $queue = New-Object System.Collections.Generic.Queue[object]
    $queue.Enqueue([pscustomobject]@{ Directory = $rootEntry; Depth = 0 })
    while ($queue.Count -gt 0) {
        $current = $queue.Dequeue()
        try { $children = @(Get-ChildItem -Force -LiteralPath $current.Directory.FullName -ErrorAction Stop) }
        catch {
            $underTarget = $current.Directory.FullName.Substring($tgt.Length).TrimStart('\', '/') -replace '\\', '/'
            $reconciliationMessages.Add("CANT-VERIFY: protected reference directory '$underTarget' could not be enumerated; no stale-command conclusion was inferred.")
            continue
        }
        foreach ($child in $children) {
            $childRelative = $child.FullName.Substring($tgt.Length).TrimStart('\', '/') -replace '\\', '/'
            if (Test-IsLinkEntry $child) {
                $reconciliationMessages.Add("CANT-VERIFY: protected reference candidate '$childRelative' is a reparse/symlink and was not followed.")
                continue
            }
            if ($child.PSIsContainer) {
                if ($current.Depth -lt $MaxDepth) { $queue.Enqueue([pscustomobject]@{ Directory = $child; Depth = $current.Depth + 1 }) }
            } elseif ($Extensions -contains $child.Extension) {
                [void]$protectedReferenceCandidates.Add($childRelative)
            }
        }
    }
}

Add-BoundedReferenceDirectory -Relative '.github/workflows' -MaxDepth 0 -Extensions @('.yml', '.yaml')
Add-BoundedReferenceDirectory -Relative 'bamboo-specs' -MaxDepth 3 -Extensions @('.yml', '.yaml', '.xml', '.java')

foreach ($relative in @($protectedReferenceCandidates | Sort-Object)) {
    if ($incoming.ByPath.ContainsKey($relative) -and $incoming.ByPath[$relative] -eq 'framework-owned/overwritten') { continue }
    $candidate = Get-ContainedTargetPath -Relative $relative
    $reparse = Get-ReparsePointAncestor -Path $candidate
    if ($reparse) {
        $reconciliationMessages.Add("CANT-VERIFY: protected reference candidate '$relative' traverses reparse/symlink '$reparse' and was not read.")
        continue
    }
    try { $entry = Get-LiteralItem -Path $candidate }
    catch [Management.Automation.ItemNotFoundException] { continue }
    catch { $reconciliationMessages.Add("CANT-VERIFY: protected reference candidate '$relative' could not be examined; no stale-command conclusion was inferred."); continue }
    if ($entry.PSIsContainer -or $entry.Length -gt 2097152) {
        $reconciliationMessages.Add("CANT-VERIFY: protected reference candidate '$relative' is not a regular bounded file and was not read.")
        continue
    }
    try { $content = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($candidate)) }
    catch { $reconciliationMessages.Add("CANT-VERIFY: protected reference candidate '$relative' could not be read as UTF-8; no stale-command conclusion was inferred."); continue }
    # This run's text of a file it rewrites: a seeded file's old seed lines are known here; the instruction pair's below.
    $lineWrite = @($seedLineCandidates | Where-Object { $_.Relative -ceq $relative -and $_.Cleanup.Changed -gt 0 -and -not $_.Keep }) | Select-Object -First 1
    if ($lineWrite) { $content = $lineWrite.Cleanup.Text }
    if ($relative -cne 'CLAUDE.md') { $claudeMentionTexts[$relative] = $content }
    if ($relative -cin $instructionPair) { $deferredReferenceTexts[$relative] = $content; continue }
    foreach ($message in (Get-RetiredReferenceMessages -Relative $relative -Content $content)) { $reconciliationMessages.Add($message) }
}

# Git is optional for a plain target, but repository evidence or redirected Git state must never be
# reinterpreted as non-Git. Refuse before mutation unless Git authoritatively identifies the target
# and its porcelain status can be read through the selected target path.
$script:TargetStatus = $null
if ($adoptMode -or $updateMode) {
    try {
        foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE')) {
            $value = [Environment]::GetEnvironmentVariable($name, 'Process')
            if ($null -ne $value -and $value.Length -gt 0) { Stop-UnverifiableGitPreflight }
        }

        try { $repositoryEvidence = Test-GitRepositoryEvidence -Path $tgt }
        catch { Stop-UnverifiableGitPreflight }

        $gitCommands = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
        if ($gitCommands.Count -eq 0) {
            if ($repositoryEvidence) { Stop-UnverifiableGitPreflight }
        } else {
            $gitPath = [string]$gitCommands[0].Source
            $probe = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-inside-work-tree')
            if ($probe.Started -and $probe.ExitCode -eq 0) {
                if ($probe.Output -cne 'true') { Stop-UnverifiableGitPreflight }
                $status = Get-TargetStatus -GitPath $gitPath
                if ($null -eq $status) {
                    Stop-GitPreflight -Line 'CANT-VERIFY: Git identified this target as a worktree, but its status could not be read. Commit, stash, or copy local changes, then repair Git and re-run the installer.'
                }
                # An untracked file below the target's .claude/framework-update-backup/ is an earlier update's own copy, not the
                # team's change; refusing for it would steer the team to commit it. The same records are counted in the keep-out line.
                $script:TargetStatus = $status
                $dirt = @($status.Records | Where-Object { -not ($updateMode -and $null -ne (ConvertFrom-BackupRecord -Record $_ -Prefix $status.Prefix)) })
                if ($dirt.Count -gt 0) {
                    if (-not $AllowDirtyTree) {
                        $refusal = @('ERROR: Refusing to mutate a dirty Git target. Commit, stash, or copy local changes, then re-run; use -AllowDirtyTree only after doing so deliberately.')
                        # Protect-BackupResidue writes the backup folder's keep-out list, which a dry run never does.
                        $residue = if ($updateMode -and -not $WhatIf -and -not $Reinstall) { Get-BackupResidue -Status $status } else { @() }
                        if ($residue.Count -gt 0) { $refusal += (Protect-BackupResidue -GitPath $gitPath -Count $residue.Count) }
                        Stop-GitPreflight -Line $refusal
                    }
                    Write-Output '  override: -AllowDirtyTree accepted for this dirty Git target.'
                }
                if ($adoptMode) {
                    # A team file Git tracks on a framework-owned path outside the agent folders is the team's own document or
                    # script, not AI tooling: moved aside, its path then belongs to the framework, and every update replaces a
                    # copy put back there. Stop before any change and name each one, unless the team chose the move.
                    [string[]]$teamOnOwned = @($detected | Where-Object {
                        $incoming.ByPath.ContainsKey($_) -and $incoming.ByPath[$_] -ceq 'framework-owned/overwritten' -and
                        $_ -notmatch '^(?:\.claude|\.agents|\.github/(?:agents|hooks|instructions|chatmodes|skills|prompts))/' })
                    if ($teamOnOwned.Count -gt 0) {
                        # A submodule's files are listed only with --recurse-submodules. A record names the colliding file when
                        # both spell to the same disk entry: any case in a case-insensitive folder, the exact name where a
                        # case-sensitive folder holds case variants. A spelling that cannot be read counts as that file.
                        $trackedRecords = Invoke-GitRecords -GitPath $gitPath -Arguments (@('-C', $tgt, 'ls-files', '-z', '--recurse-submodules', '--') + @($teamOnOwned | ForEach-Object { ":(icase,literal)$_" }))
                        if ($null -eq $trackedRecords) {
                            Stop-GitPreflight -Line "CANT-VERIFY: Git could not say whether it tracks your own files at framework-owned paths ($($teamOnOwned -join ', ')). Repair Git, then re-run. Nothing was changed."
                        }
                        [string[]]$teamTracked = @($teamOnOwned | Where-Object {
                            $owned = $_
                            $ownedDisk = Get-DiskSpelling -Relative $owned
                            @(@($trackedRecords) | Where-Object {
                                $_.Equals($owned, [StringComparison]::OrdinalIgnoreCase) -and
                                ($null -eq $ownedDisk -or $null -eq ($recordDisk = Get-DiskSpelling -Relative $_) -or $recordDisk -ceq $ownedDisk) }).Count -gt 0 })
                        if ($teamTracked.Count -gt 0 -and -not $AllowMoveAside) {
                            Stop-GitPreflight -Line "ERROR: Refusing brownfield install: Git tracks $($teamTracked.Count) file(s) of yours at paths this framework owns: $($teamTracked -join ', '). The install would move them to docs/pre-adoption/ and write the framework's files in their place, and every later update replaces those paths again, so a copy you put back there would not last. Rename or move them (and update what refers to them), commit that, then re-run; or re-run with -AllowMoveAside to have them moved to docs/pre-adoption/ as they are. Nothing was changed."
                        }
                        if ($teamTracked.Count -gt 0) {
                            Write-Output "  override: -AllowMoveAside accepted: moving $($teamTracked -join ', ') to docs/pre-adoption/; the framework owns those paths from now on."
                        }
                    }
                }
            } elseif ($repositoryEvidence) {
                Stop-UnverifiableGitPreflight
            }
        }
    } catch {
        # Only a dry run's own unwind is swallowed; its refusal is printed with the plan, below.
        if ($_.Exception.Message -cne 'ATL-DRY-RUN-REFUSED') { throw }
    }
}

# A team deleted a path the previous manifest owned only when nothing is there, only folders lead to it, and Git does not
# track it: a sparse or skip-worktree file is missing, not deleted. Anything else, or a question Git cannot answer, is
# written as before, so a link or a file on the way is still refused.
if ($null -ne $priorManifest) {
    foreach ($optional in $staysDeletedOnUpdate) {
        if (-not $incoming.ByPath.ContainsKey($optional) -or -not $priorManifest.ByPath.ContainsKey($optional) -or
            $priorManifest.ByPath[$optional] -cne 'framework-owned/overwritten') { continue }
        $optionalPath = Get-ContainedTargetPath -Relative $optional
        try { [void](Get-LiteralItem -Path $optionalPath); continue }
        catch [Management.Automation.ItemNotFoundException] { }
        catch { continue }
        if (Get-ReparsePointAncestor -Path $optionalPath) { continue }
        $nearest = $null
        for ($parent = Split-Path -Parent $optionalPath; $parent -and $parent.Length -ge $tgt.Length; $parent = Split-Path -Parent $parent) {
            try { $nearest = Get-LiteralItem -Path $parent; break }
            catch [Management.Automation.ItemNotFoundException] { }
            catch { break }
        }
        if ($null -eq $nearest -or -not $nearest.PSIsContainer) { continue }
        $optionalGit = Get-WorkTreeGit
        if ($optionalGit) {
            $tracked = Invoke-GitRecords -GitPath $optionalGit -Arguments @('-C', $tgt, 'ls-files', '-z', '--', ":(icase,literal)$optional")
            if ($null -eq $tracked -or @($tracked).Count -gt 0) { continue }
        } else {
            try { if (Test-GitRepositoryEvidence -Path $tgt) { continue } } catch { continue }
        }
        [void]$keptDeleted.Add($optional)
        $reconciliationMessages.Add("NOTICE: $optional was not put back: an earlier install wrote it and it has since been deleted. Only GitHub Actions runs it. To restore it, copy it from $([IO.Path]::Combine($src, $optional.Replace('/', [IO.Path]::DirectorySeparatorChar)))")
    }
}

Write-Output "Installing AI Tech Lead Framework"
Write-Output "  from: $src"
Write-Output "  into: $tgt"
if ($Reinstall)     { Write-Output "  mode: reinstall (existing install detected via .claude/framework-version.json; the old framework files Git tracks are deleted, then this release is installed fresh)" }
elseif ($updateMode) { Write-Output "  mode: update (existing install detected via .claude/framework-version.json)" }
elseif ($adoptMode) { Write-Output "  mode: brownfield (pre-existing AI tooling, or files this install would overwrite: $($detected -join ', '))" }
else                { Write-Output "  mode: greenfield" }
if ($RemoveLeftovers -and (-not $updateMode -or $Reinstall)) {
    Write-Output "  NOTE: -RemoveLeftovers acts only on a plain update of an existing install, so this $(if ($Reinstall) { 'reinstall' } elseif ($adoptMode) { 'brownfield install' } else { 'greenfield install' }) removes nothing on its account."
}
if ($updateMode -and $versionComparison -gt 0 -and $AllowDowngrade) {
    Write-Output "  override: -AllowDowngrade accepted for downgrade $installedVersion -> $incomingVersion."
}
if ($sourceFreshness.State -in @('current', 'skipped')) { Write-Output "  source: $($sourceFreshness.Detail)." }
elseif ($sourceFreshness.State -eq 'outdated') { Write-Output "  override: -AllowOutdated accepted: $($sourceFreshness.Detail)." }
else { Write-Output "  NOTE: could not check that this framework copy is up to date: $($sourceFreshness.Detail). Confirm it is the newest release before you rely on this install." }
foreach ($message in $reconciliationMessages) { Write-Output "  $message" }

if ($Reinstall) {
    Write-Output "  REINSTALL: deletes every file Git tracks under .claude/ (except .claude/ai-audit.log, .claude/adoption-pending.json and your .claude/guard-allowlist.txt), .github/instructions/, .github/chatmodes/, .github/skills/, .agents/skills/ and tests/hooks/, and every other file this release or its retirement ledger names, then copies this release. Commit $reinstallCommit holds all of it; no backup is written."
} elseif ($updateMode) {
    Write-Output "  UPDATE PREFLIGHT: This update replaces framework-owned files, including .claude/settings.json."
    Write-Output "  Ensure any local edits to those files were committed, stashed, or copied first."
    Write-Output "  Review the resulting diff before committing."
}

# An archived ignore, attribute or repository file would still be live where it lands, so Git would read it there: a team's
# '!' rule re-included the kept-out archive beside it. Such a name gains a leading '_', as an update's saved copies do, and so
# does one already in that form, which keeps two names from ever archiving to one.
function ConvertTo-ArchiveRelative {
    param([string]$Relative)
    return (@($Relative.Split('/') | ForEach-Object { if ($_ -match '^_*\.(gitignore|gitattributes|git)$') { "_$_" } else { $_ } }) -join '/')
}
$archived = @()
$archivePlan = New-Object System.Collections.Generic.List[object]
if ($adoptMode) {
    # Screen-in-place carriers remain at their consumer-owned paths, but only regular in-repo
    # files qualify. Refuse links/non-files before the broad collision loop skips them.
    foreach ($f in $copyIfAbsent) {
        $candidate = Join-Path $tgt $f
        $sourceReparse = Get-ReparsePointAncestor -Path $candidate
        if ($sourceReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing screen-in-place path '$f': source path traverses reparse/symlink '$sourceReparse'. Remove the link or copy the original into the repository, then re-run.")
            exit 3
        }
        if ((Test-Path -LiteralPath $candidate) -and -not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            [Console]::Error.WriteLine("ERROR: Refusing screen-in-place path '$f': the target path is not a regular file.")
            exit 3
        }
    }
    $archivePaths = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    # CLAUDE.md is no longer shipped, so no incoming path names it: a brownfield install archives it, and .claude/CLAUDE.md, by name.
    foreach ($f in (@($incomingPaths) + @('CLAUDE.md', '.claude/CLAUDE.md'))) {
        if ($f -in $copyIfAbsent -or $teamSkillPaths.Contains($f)) { continue }
        $orig = Join-Path $tgt $f
        $sourceReparse = Get-ReparsePointAncestor -Path $orig
        if ($sourceReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing brownfield collision '$f': source path traverses reparse/symlink '$sourceReparse'. Remove the link or copy the original into the repository, then re-run.")
            exit 3
        }
        if (-not (Test-Path -LiteralPath $orig)) { continue }
        if (-not (Test-Path -LiteralPath $orig -PathType Leaf)) {
            [Console]::Error.WriteLine("ERROR: Refusing brownfield collision '$f': the target path is not a file and cannot be archived safely.")
            exit 3
        }
        $rel = 'docs/pre-adoption/' + (ConvertTo-ArchiveRelative -Relative $f)
        $dest = Join-Path $tgt $rel
        $destinationReparse = Get-ReparsePointAncestor -Path $dest
        if ($destinationReparse) {
            [Console]::Error.WriteLine("ERROR: Refusing brownfield install: archive destination traverses reparse/symlink '$destinationReparse'. Remove the link, then re-run.")
            exit 3
        }
        if (-not $archivePaths.Add($rel) -or (Test-Path -LiteralPath $dest)) {
            [Console]::Error.WriteLine("ERROR: Refusing brownfield install: archive destination already exists or is ambiguous: '$rel'.")
            exit 3
        }
        $parent = Split-Path -Parent $dest
        while ($parent -and $parent.StartsWith($tgt, [StringComparison]::OrdinalIgnoreCase)) {
            if ((Test-Path -LiteralPath $parent) -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
                [Console]::Error.WriteLine("ERROR: Refusing brownfield install: archive destination parent is not a directory: '$parent'.")
                exit 3
            }
            if ($parent -eq $tgt) { break }
            $parent = Split-Path -Parent $parent
        }
        $archivePlan.Add([pscustomobject]@{ Original = $orig; OriginalRelative = $f; Relative = $rel; Destination = $dest })
    }
} elseif ($Reinstall) {
    foreach ($entry in $reinstallArchivePlan) { $archivePlan.Add($entry) }
}
# A reinstall that archives writes the same adoption marker a brownfield install does.
$writesAdoptionMarker = $adoptMode -or ($Reinstall -and $archivePlan.Count -gt 0)

# Compute the complete deployment/reconciliation plan before the first target mutation. Legacy
# snapshot/restore writes are gone: protected files are skipped directly, and every skill backup
# and disable leaf is planned and preflighted before execution.
$createPlan = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$replacePlan = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$preservePlan = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$archiveSources = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
$ordinaryApplyPaths = New-Object System.Collections.Generic.List[string]
$skillBackupPlan = New-Object System.Collections.Generic.List[object]
$disabledCarryPlan = New-Object System.Collections.Generic.List[object]
$disabledIncomingPlan = New-Object System.Collections.Generic.List[object]
$skillDeletePlan = New-Object System.Collections.Generic.List[string]
foreach ($entry in $archivePlan) { [void]$archiveSources.Add($entry.OriginalRelative) }

function Add-PlannedWrite {
    param([string]$Relative, [switch]$ForceCreate)
    $destination = Assert-SafeTargetMutation -Relative $Relative
    [void]$preservePlan.Remove($Relative)
    if ($ForceCreate -or -not (Test-Path -LiteralPath $destination)) {
        [void]$replacePlan.Remove($Relative); [void]$createPlan.Add($Relative)
    } else {
        [void]$createPlan.Remove($Relative); [void]$replacePlan.Add($Relative)
    }
    return $destination
}

$disabledSkillNames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$discoveredSkillNames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$skillExemplars = @{}
$exemplarSkipMessages = New-Object System.Collections.Generic.List[string]
$incomingFrameworkSkillNames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$incoming.Entries | ForEach-Object {
    $frameworkSkill = [regex]::Match([string]$_.path, '^\.claude/skills/([^/]+)/')
    if ($frameworkSkill.Success -and [string]$_.ownership -eq 'framework-owned/overwritten') {
        [void]$incomingFrameworkSkillNames.Add($frameworkSkill.Groups[1].Value)
    }
}
$activeSkillsRoot = Join-Path $tgt '.claude/skills'
if ($updateMode) {
    $learnings = Join-Path $tgt 'LEARNINGS.md'
    if (Test-Path -LiteralPath $learnings -PathType Leaf) {
        # A 0-byte file yields no output with -Raw, and a [string] cast of that still reaches Matches as $null; an empty file disables no skill.
        foreach ($m in [regex]::Matches((@(Get-Content -Raw -LiteralPath $learnings) -join ''), '(?m)^## Disabled framework skill:\s*([a-z0-9-]+)\s*$')) { [void]$disabledSkillNames.Add($m.Groups[1].Value) }
    }
    if (Test-Path -LiteralPath $activeSkillsRoot -PathType Container) {
        foreach ($item in Get-ChildItem -LiteralPath $activeSkillsRoot -Recurse -Force) {
            if (Test-IsLinkEntry $item) {
                [Console]::Error.WriteLine("ERROR: Refusing update skill reconciliation: '$($item.FullName)' is a reparse/symlink."); exit 3
            }
        }
        # Under -Reinstall the sweep removes every tracked skill file, so no discovered-skill or exemplar state is read.
        foreach ($skillDir in $(if ($Reinstall) { @() } else { Get-ChildItem -LiteralPath $activeSkillsRoot -Directory })) {
            $skillFile = Join-Path $skillDir.FullName 'SKILL.md'
            if (-not (Test-Path -LiteralPath $skillFile -PathType Leaf)) { continue }
            $oldText = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($skillFile))
            if ($oldText -match '(?m)^origin:\s*discovered\s*$') { [void]$discoveredSkillNames.Add($skillDir.Name); continue }
            # An exemplar belongs to a framework skill only when this incoming manifest still
            # carries that skill. Rewriting an unknown consumer skill just to re-append the same
            # line changes its bytes despite the framework having no ownership of that path.
            if (-not $incomingFrameworkSkillNames.Contains($skillDir.Name)) { continue }
            $exemplar = [regex]::Match($oldText, '(?m)^For a concrete current instance in this repo, see .+$')
            # '.+$' under (?m) keeps a CRLF file's CR; the rewritten file is LF throughout.
            if ($exemplar.Success) { $skillExemplars[$skillDir.Name] = $exemplar.Value.TrimEnd("`r") }
        }
    }
    # A disabled skill's team copy sits under .claude/disabled-skills/ after the update that disabled it, so the next
    # update reads its line there; an active copy still in place (the update that disables it) is read above and wins.
    foreach ($name in $(if ($Reinstall) { @() } else { $disabledSkillNames })) {
        if ($skillExemplars.ContainsKey($name) -or -not $incomingFrameworkSkillNames.Contains($name)) { continue }
        $inactiveFile = Join-Path $tgt ".claude/disabled-skills/$name/SKILL.md"
        $inactiveItem = Get-Item -LiteralPath $inactiveFile -Force -ErrorAction SilentlyContinue
        if ($null -eq $inactiveItem -or $inactiveItem.PSIsContainer -or (Test-IsLinkEntry $inactiveItem)) { continue }
        # This read must never be what stops an update: a copy that cannot be read or decoded is skipped, and the later steps
        # handle it as they did before this read existed (a held file stops at their own preflight, a bad encoding is backed up).
        try {
            $inactiveText = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($inactiveFile))
        } catch {
            # Held in its own list: $reconciliationMessages is printed before this point, $saveMessages is created after it.
            $exemplarSkipMessages.Add("NOTICE: '.claude/disabled-skills/$name/SKILL.md' could not be read ($($_.Exception.Message.Split([char]10)[0].Trim())), so a 'For a concrete current instance' line in it is not carried; the update goes on without it.")
            continue
        }
        $inactiveExemplar = [regex]::Match($inactiveText, '(?m)^For a concrete current instance in this repo, see .+$')
        if ($inactiveExemplar.Success) { $skillExemplars[$name] = $inactiveExemplar.Value.TrimEnd("`r") }
    }
}

# The one-time backup is a set of leaf copies, not an opaque recursive directory mutation. It is taken
# while its folder is absent, or again while the marker beside it exists: written before the folder is
# created and deleted after the last copy, so a held file or an interruption never leaves a partial
# backup that later runs mistake for the whole one.
$backupSkillsRoot = Join-Path $tgt '.claude/framework-update-backup/skills'
$backupIncompleteRelative = '.claude/framework-update-backup/skills-backup-incomplete'
# Each copy's path is mapped by ConvertTo-SavedRelative, so no copy loads as a live skill or is a live repository, and
# moved beside a path Git tracks (Get-UntrackedSaveRelative). A file the last commit holds as it is on disk is not copied
# (Get-HeadHeldCommit), so a backup with nothing to copy writes nothing, and the next update asks again.
$skillHeld = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
if ($updateMode -and -not $Reinstall -and (Test-Path -LiteralPath $activeSkillsRoot -PathType Container) -and
    (-not (Test-Path -LiteralPath $backupSkillsRoot) -or (Test-Path -LiteralPath (Join-Path $tgt $backupIncompleteRelative) -PathType Leaf))) {
    [void](Assert-SafeTargetMutation -Relative $backupIncompleteRelative)
    foreach ($file in Get-ChildItem -LiteralPath $activeSkillsRoot -Recurse -File -Force) {
        $underSkills = $file.FullName.Substring($activeSkillsRoot.Length).TrimStart('\', '/') -replace '\\', '/'
        # A retired skill file is known framework content that the retirement loop deletes first.
        if ($deletePlan -contains ".claude/skills/$underSkills") { continue }
        # A file that cannot be read here is copied, so the copy reports it.
        $skillBytes = $null
        try { $skillBytes = [IO.File]::ReadAllBytes($file.FullName) } catch { $skillBytes = $null }
        if (Get-HeadHeldCommit -Relative ".claude/skills/$underSkills" -Bytes $skillBytes) { [void]$skillHeld.Add(".claude/skills/$underSkills"); continue }
        $relative = Get-UntrackedSaveRelative -Relative ('.claude/framework-update-backup/skills/' + (ConvertTo-SavedRelative -Relative $underSkills)) -Source $file.FullName
        [void](Add-PlannedWrite -Relative $relative -ForceCreate)
        $skillBackupPlan.Add([pscustomobject]@{ Source = $file.FullName; Relative = $relative; SourceRelative = ".claude/skills/$underSkills" })
    }
}

foreach ($entry in $updateBackups) { [void](Add-PlannedWrite -Relative $entry.Relative -ForceCreate) }

# Preserve every existing leaf of a disabled skill in its inactive location, then overlay the
# incoming framework version. Active copies are removed as explicit tree operations. A file Git keeps
# out of commits is never carried: .claude/disabled-skills/ is committable, so it is saved below the
# backup folder instead, as is anything the carry or the overlay would lose.
$disabledActiveFiles = New-Object System.Collections.Generic.List[object]
foreach ($name in $(if ($Reinstall) { @() } else { $disabledSkillNames })) {
    $activeRoot = Join-Path $activeSkillsRoot $name
    if (Test-Path -LiteralPath $activeRoot -PathType Container) {
        $keptOut = Get-GitKeptOutFiles -Folder ".claude/skills/$name"
        if ($null -eq $keptOut) {
            [Console]::Error.WriteLine("CANT-VERIFY: Git could not say which files in .claude/skills/$name/ it keeps out of commits, so this update cannot move that disabled skill to .claude/disabled-skills/$name/, where a file you had gitignored would become committable. Repair Git, then re-run the update. Nothing was changed.")
            exit 4
        }
        foreach ($file in Get-ChildItem -LiteralPath $activeRoot -Recurse -File -Force) {
            $underSkill = $file.FullName.Substring($activeRoot.Length).TrimStart('\', '/') -replace '\\', '/'
            # A retired skill file is known framework content that the retirement loop deletes first.
            if ($deletePlan -contains ".claude/skills/$name/$underSkill") { continue }
            $relative = ".claude/disabled-skills/$name/$underSkill"
            $hidden = $keptOut.Contains(".claude/skills/$name/$underSkill")
            $disabledActiveFiles.Add([pscustomobject]@{ Name = $name; Source = $file.FullName; SourceRelative = ".claude/skills/$name/$underSkill"; Relative = $relative; Hidden = $hidden })
            if ($hidden) { continue }
            [void](Add-PlannedWrite -Relative $relative)
            $disabledCarryPlan.Add([pscustomobject]@{ Source = $file.FullName; Relative = $relative })
        }
        [void](Assert-SafeTargetMutation -Relative ".claude/skills/$name" -AllowTree)
        $skillDeletePlan.Add(".claude/skills/$name")
    }
}

foreach ($relative in $incomingPaths) {
    $claudeSkill = [regex]::Match($relative, '^\.claude/skills/([^/]+)/(.*)$')
    if ($updateMode -and $claudeSkill.Success -and $disabledSkillNames.Contains($claudeSkill.Groups[1].Value)) {
        $inactive = ".claude/disabled-skills/$($claudeSkill.Groups[1].Value)/$($claudeSkill.Groups[2].Value)"
        [void](Add-PlannedWrite -Relative $inactive)
        $disabledIncomingPlan.Add([pscustomobject]@{ Source = $relative; Relative = $inactive })
        continue
    }
    if ($keptDeleted.Contains($relative)) { continue }
    $destination = Get-ContainedTargetPath -Relative $relative
    $exists = $null -ne (Get-Item -Force -LiteralPath $destination -ErrorAction SilentlyContinue)
    $preserveDiscovered = $claudeSkill.Success -and $discoveredSkillNames.Contains($claudeSkill.Groups[1].Value)
    $preserve = $exists -and ($relative -in $copyIfAbsent -or
        ($updateMode -and $relative -in $protected -and -not $archiveSources.Contains($relative)) -or $preserveDiscovered -or
        $teamSkillPaths.Contains($relative))
    if ($preserve) { [void]$preservePlan.Add($relative); continue }
    if ($teamSkillPaths.Contains($relative)) { continue }
    [void](Add-PlannedWrite -Relative $relative -ForceCreate:$archiveSources.Contains($relative))
    $ordinaryApplyPaths.Add($relative)
}
foreach ($relative in $retirementPreserve) { [void]$preservePlan.Add($relative) }

# The same save, as for the wrappers above, for every other file this update replaces that the previous
# framework-ownership.json does not list: a team's own file at a path a release ships for the first time, as
# 0.95.0's .claude/commands/security-gate.md was, is otherwise lost. With no usable previous manifest no path can be
# called new, so every file that differs from this release is saved, summed up in one line instead of one each.
# Settings and the skills this run backs up already have their own save. Below files/ each path is mapped by
# ConvertTo-SavedRelative, so no saved copy is live.
# A file the previous manifest lists is the framework's, but its bytes on disk may hold an edit the target's last commit
# does not (one not yet committed, under -AllowDirtyTree): it is saved the same way and named one line each. None is
# saved where there is no commit to compare with (every file a release changes would look
# edited). One that commit holds is replaced without a copy; it is named, with the line that gives it back, when its blob
# there differs from the last framework install's (Test-ChangedSinceInstall). Its ignore files are left to the ignore-file
# save below, which saves one whose rules the release drops.
$saveMessages = New-Object System.Collections.Generic.List[string]
foreach ($message in $exemplarSkipMessages) { $saveMessages.Add($message) }
$savesRelative = '.claude/framework-update-backup/files'
if ($updateMode -and -not $Reinstall) {
    $savedElsewhere = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    [void]$savedElsewhere.Add('.claude/settings.json')
    foreach ($entry in $skillBackupPlan) { [void]$savedElsewhere.Add($entry.SourceRelative) }
    # A framework skill file the last commit holds still gets the install-commit check below.
    foreach ($relative in $skillHeld) { if (-not ($null -ne $priorManifest -and $priorManifest.ByPath.ContainsKey($relative))) { [void]$savedElsewhere.Add($relative) } }
    $additiveSaves = 0; $additiveAlready = 0; $additiveHeld = 0
    $uncheckedOwned = New-Object System.Collections.Generic.List[string]
    $unreadableOwned = New-Object System.Collections.Generic.List[string]
    foreach ($relative in $ordinaryApplyPaths) {
        $owned = $null -ne $priorManifest -and $priorManifest.ByPath.ContainsKey($relative)
        if ($savedElsewhere.Contains($relative) -or ($owned -and $relative -match '(^|/)\.gitignore$') -or
            (-not $owned -and $relative -match '^\.agents/skills/[a-z0-9-]+/SKILL\.md$') -or
            ($owned -and $null -eq (Get-HeadState).Commit)) { continue }
        # Add-PlannedWrite above has already refused a link on this path and a folder at it.
        $destination = Get-ContainedTargetPath -Relative $relative
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) { continue }
        # Read beside another program's open handle; one that still denies the read can still let the replace write, so stop.
        try {
            $stream = [IO.File]::Open($destination, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
            try { $buffer = New-Object IO.MemoryStream; $stream.CopyTo($buffer); $existingBytes = $buffer.ToArray() } finally { $stream.Dispose() }
        } catch {
            [Console]::Error.WriteLine("CANT-VERIFY: '$relative' could not be read to decide whether this update must save it before replacing it. Make it readable or move it aside, then re-run. Nothing was changed.")
            exit 4
        }
        if ((Get-LfSha256 -Bytes $existingBytes) -ceq (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes((Join-Path $src $relative))))) { continue }
        $heldIn = Get-HeadHeldCommit -Relative $relative -Bytes $existingBytes
        if ($owned) {
            if ($heldIn) {
                $changed = Test-ChangedSinceInstall -Relative $relative
                if ($null -eq $changed -and $script:InstallCopyUnreadable.Contains($relative)) { $unreadableOwned.Add($relative) }
                elseif ($null -eq $changed -and $null -ne (Get-InstallState).Commit) { $uncheckedOwned.Add($relative) }
                elseif ($changed) {
                    [void]$headHeldSaves.Add($relative)
                    $saveMessages.Add("NOTICE: '$relative' is a framework file your team changed and committed after the last framework install (commit $((Get-InstallState).Commit)), so the update replaces your committed version with this release's file; your version is $(Format-HeadHeld -Relative $relative -Commit $heldIn). Keep what you need from it under another path.")
                }
                continue
            }
            $preferred = "$savesRelative/" + (ConvertTo-SavedRelative -Relative $relative)
            $backup = Find-UpdateBackup -Preferred $preferred -Bytes $existingBytes
            if ($backup.State -eq 'taken') {
                [Console]::Error.WriteLine("ERROR: Refusing update: '$relative' must be saved before this release's file replaces it, and both $preferred and $($backup.Relative) already hold other content. Move them out of $savesRelative/, then re-run the update. Nothing was changed.")
                exit 3
            }
            $ignored = $false
            if (-not (Get-HeadState).Blobs.ContainsKey($relative)) {
                $probe = Invoke-GitText -GitPath (Get-HeadState).GitPath -Arguments @('-C', $tgt, 'check-ignore', '-q', '--', $relative)
                $ignored = $probe.Started -and $probe.ExitCode -eq 0
            }
            $why = $(if ($ignored) { 'Git ignores, so no commit holds it' } else { 'your last commit does not hold as it is on disk' })
            if ($backup.State -eq 'saved') {
                $saveMessages.Add("NOTICE: '$relative' is a framework file $why, and it is already saved at $($backup.Relative), so the update installs this release's file there. Keep what you need from the saved copy under another path.")
            } else {
                $saveMessages.Add("NOTICE: '$relative' is a framework file $why$(if (-not $ignored) { ' (an edit not yet committed, say)' }), so the update saves it to $($backup.Relative), then installs this release's file there. Keep what you need from the saved copy under another path.")
            }
            if ($backup.State -eq 'saved') { continue }
            [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
            $updateBackups.Add([pscustomobject]@{ Source = $destination; Relative = $backup.Relative; SourceRelative = $relative; Bytes = $existingBytes })
            continue
        }
        if ($heldIn) {
            [void]$headHeldSaves.Add($relative)
            if ($null -eq $priorManifest) { $additiveHeld++ }
            else { $saveMessages.Add("NOTICE: '$relative' is not a file the framework wrote (the previous framework-ownership.json does not list it), so the update installs the framework's file there; your version is $(Format-HeadHeld -Relative $relative -Commit $heldIn), so no copy is saved. Keep what you need from it under another path.") }
            continue
        }
        $preferred = "$savesRelative/" + (ConvertTo-SavedRelative -Relative $relative)
        $backup = Find-UpdateBackup -Preferred $preferred -Bytes $existingBytes
        if ($backup.State -eq 'taken') {
            [Console]::Error.WriteLine("ERROR: Refusing update: '$relative' must be saved before the framework's file replaces it, and both $preferred and $($backup.Relative) already hold other content. Move them out of $savesRelative/, then re-run the update. Nothing was changed.")
            exit 3
        }
        if ($null -eq $priorManifest) {
            if ($backup.State -eq 'saved') { $additiveAlready++ } else { $additiveSaves++ }
        } elseif ($backup.State -eq 'saved') {
            $saveMessages.Add("NOTICE: '$relative' is already saved at $($backup.Relative), so the update installs the framework's file there. Keep what you need from the saved copy under another path.")
        } else {
            $saveMessages.Add("NOTICE: '$relative' is not a file the framework wrote (the previous framework-ownership.json does not list it), so the update saves it to $($backup.Relative), then installs the framework's file there. Keep what you need from the saved copy under another path.")
        }
        if ($backup.State -eq 'saved') { continue }
        [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
        $updateBackups.Add([pscustomobject]@{ Source = $destination; Relative = $backup.Relative; SourceRelative = $relative; Bytes = $existingBytes })
    }
    # The same save for a disabled skill: its active folder is carried to .claude/disabled-skills/<name>/ and deleted,
    # and the release's copy then goes over what was carried. No manifest lists a .claude/disabled-skills/ path, and an
    # update never writes a disabled skill's active folder, so a manifest says nothing about who wrote either. Saved first:
    # a file at a .claude/disabled-skills/ path that the carry or the release's copy would change, an active file the
    # release's copy would replace, and an active file Git keeps out of commits, which is never carried.
    # Each .claude/disabled-skills/ path this update writes, and the file whose bytes it will hold: the release's where both write it.
    $disabledFinal = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $disabledCarryPlan) { $disabledFinal[$entry.Relative] = $entry.Source }
    $releaseWrites = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $disabledIncomingPlan) { $disabledFinal[$entry.Relative] = Join-Path $src $entry.Source; [void]$releaseWrites.Add($entry.Relative) }
    # The one-time skill backup, when this update takes it, has already copied every active file.
    $skillBackupCopies = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $skillBackupPlan) { $skillBackupCopies[$entry.SourceRelative] = $entry.Relative }
    $disabledSaves = New-Object System.Collections.Generic.List[object]
    foreach ($relative in @($disabledFinal.Keys | Sort-Object)) {
        $destination = Get-ContainedTargetPath -Relative $relative
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) { continue }
        $disabledSaves.Add([pscustomobject]@{ Kind = 'overwritten'; Path = $destination; Relative = $relative; Final = $disabledFinal[$relative]; Name = $null })
    }
    foreach ($entry in @($disabledActiveFiles | Sort-Object -Property SourceRelative)) {
        if (-not $entry.Hidden -and -not $releaseWrites.Contains($entry.Relative)) { continue }
        $disabledSaves.Add([pscustomobject]@{ Kind = $(if ($entry.Hidden) { 'hidden' } else { 'replaced' }); Path = $entry.Source; Relative = $entry.SourceRelative
            Final = $(if ($entry.Hidden) { $null } else { $disabledFinal[$entry.Relative] }); Name = $entry.Name })
    }
    $hiddenSaved = New-Object System.Collections.Generic.List[object]
    foreach ($save in $disabledSaves) {
        if ($skillBackupCopies.ContainsKey($save.Relative)) {
            if ($save.Kind -eq 'hidden') { $hiddenSaved.Add([pscustomobject]@{ Relative = $save.Relative; At = $skillBackupCopies[$save.Relative] }) }
            continue
        }
        try { $existingBytes = [IO.File]::ReadAllBytes($save.Path) }
        catch {
            [Console]::Error.WriteLine("CANT-VERIFY: '$($save.Relative)' could not be read to decide whether this update must save it before writing over or removing it. Make it readable or move it aside, then re-run. Nothing was changed.")
            exit 4
        }
        if ($save.Final -and (Get-LfSha256 -Bytes $existingBytes) -ceq (Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes($save.Final)))) { continue }
        # A hidden file's bytes are kept out of commits, so no commit holds them.
        $heldIn = if ($save.Kind -eq 'hidden') { $null } else { Get-HeadHeldCommit -Relative $save.Relative -Bytes $existingBytes }
        $backup = $null
        if ($heldIn) {
            [void]$headHeldSaves.Add($save.Relative)
            $saving = "your version is $(Format-HeadHeld -Relative $save.Relative -Commit $heldIn), so no copy is saved"
        } else {
            $preferred = "$savesRelative/" + (ConvertTo-SavedRelative -Relative $save.Relative)
            $backup = Find-UpdateBackup -Preferred $preferred -Bytes $existingBytes
            if ($backup.State -eq 'taken') {
                [Console]::Error.WriteLine("ERROR: Refusing update: '$($save.Relative)' must be saved before this update writes over or removes it, and both $preferred and $($backup.Relative) already hold other content. Move them out of $savesRelative/, then re-run the update. Nothing was changed.")
                exit 3
            }
            $saving = if ($backup.State -eq 'saved') { "it is already saved at $($backup.Relative)" } else { "the update first saves it to $($backup.Relative)" }
        }
        $keep = if ($heldIn) { 'Keep what you need from that version under another path.' } else { 'Keep what you need from the saved copy under another path.' }
        if ($save.Kind -eq 'hidden') { $hiddenSaved.Add([pscustomobject]@{ Relative = $save.Relative; At = $backup.Relative }) }
        elseif ($save.Kind -eq 'replaced') {
            $saveMessages.Add("NOTICE: LEARNINGS.md disables the framework skill '$($save.Name)', so the update moves .claude/skills/$($save.Name)/ to .claude/disabled-skills/$($save.Name)/, where this release's copy replaces '$($save.Relative)', which differs from it: $saving. $keep")
        } else {
            $saveMessages.Add("NOTICE: '$($save.Relative)' differs from the file this update writes there$(if ($heldIn) { '; ' } else { ', so ' })$saving. $keep")
        }
        if ($heldIn -or $backup.State -eq 'saved') { continue }
        [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
        $updateBackups.Add([pscustomobject]@{ Source = $save.Path; Relative = $backup.Relative; SourceRelative = $save.Relative })
    }
    if ($hiddenSaved.Count -gt 0) {
        $one = $hiddenSaved.Count -eq 1
        $named = for ($i = 0; $i -lt $hiddenSaved.Count; $i++) {
            "$($hiddenSaved[$i].Relative)$(if ($i -eq 0) { ' is saved' }) at $($hiddenSaved[$i].At)"
        }
        $saveMessages.Add("NOTICE: Git keeps $(if ($one) { '1 file' } else { "$($hiddenSaved.Count) files" }) in the active copy of a disabled skill out of commits (ignored, or tracked with local changes Git is told not to see), so the update does not move $(if ($one) { 'it' } else { 'them' }) to .claude/disabled-skills/, where Git could commit $(if ($one) { 'it' } else { 'them' }): $($named -join ', '). $(if ($one) { 'That copy is' } else { 'Those copies are' }) below .claude/framework-update-backup/, which Git ignores, and the active copy is removed; keep what you need under a path Git ignores.")
    }
    $additiveTotal = $additiveSaves + $additiveAlready
    $additiveParts = @()
    if ($additiveTotal -gt 0) {
        $differ = if ($additiveTotal -eq 1) { '1 file that differs' } else { "$additiveTotal files that differ" }
        $already = if ($additiveAlready -gt 0) { " $additiveAlready of them $(if ($additiveAlready -eq 1) { 'was' } else { 'were' }) already saved there by an earlier run." } else { '' }
        $additiveParts += "it saves the $differ from this release under $savesRelative/, each at its own path (a name starting with '.' or '_' gains a leading '_', and a SHA-256 suffix where an older save holds that name), then replaces them.$already Keep what you need from the saved copies under other paths, then delete them."
    }
    if ($additiveHeld -gt 0) {
        $heldCommit = (Get-HeadState).Commit
        $heldDiffer = if ($additiveHeld -eq 1) { '1 file that differs' } else { "$additiveHeld files that differ" }
        $additiveParts += "$(if ($additiveTotal -gt 0) { 'It replaces' } else { 'it replaces' }) the $heldDiffer from this release that commit $heldCommit holds as $(if ($additiveHeld -eq 1) { 'it is' } else { 'they are' }) on disk, so no copy is saved:  git -C $(& $quote $tgt) diff --stat $heldCommit  lists what the update changed, and  git -C $(& $quote $tgt) checkout $heldCommit -- <path>  restores a file."
    }
    if ($additiveParts.Count -gt 0) {
        $saveMessages.Add("NOTICE: there is no usable previous framework-ownership.json, so the update cannot tell which files the framework wrote: $($additiveParts -join ' ')")
    }
    # One line, never a guess, where the last framework install gives nothing to compare a framework file with.
    if ($null -ne $priorManifest -and $null -ne (Get-InstallState).Reason) {
        $saveMessages.Add("NOTICE: edits to framework files could not be checked ($((Get-InstallState).Reason)), so the update names none your team may have made to a file it replaces. Keep any change you need in AGENTS.md or a project skill.")
    } elseif ($uncheckedOwned.Count -gt 0 -or $unreadableOwned.Count -gt 0) {
        $uncheckedWhy = @()
        if ($uncheckedOwned.Count -gt 0) { $uncheckedWhy += "$($uncheckedOwned -join ', ') (the last framework install, commit $((Get-InstallState).Commit), does not hold $(if ($uncheckedOwned.Count -eq 1) { 'it' } else { 'them' }))" }
        if ($unreadableOwned.Count -gt 0) { $uncheckedWhy += "$($unreadableOwned -join ', ') (a copy to compare, in commit $((Get-InstallState).Commit) or HEAD, is not available locally, as in a partial clone)" }
        $saveMessages.Add("NOTICE: edits to framework files could not be checked for $($uncheckedWhy -join ' and '), so the update names none your team may have made there. Keep any change you need in AGENTS.md or a project skill.")
    }
}

# A team's own lines in a framework-owned .gitignore, one ignoring a local file that holds a token say, were lost when an
# update replaced it, and the file became committable. Carrying old lines forward cannot work: a line an earlier release
# shipped looks like a team's, so a line a release drops would never go. So the release's file is written as shipped, and
# after the last write each file below its folder that Git ignored before and would now show is kept ignored by one
# anchored literal line below a marker, a section every update rewrites from Git's answer. When the old version had
# pattern lines the release's lacks it is saved first; comments, blank lines, a byte-order mark, line endings and that
# section do not count, so a reworded framework comment saves nothing. A brownfield install applies the same rule to a team's own
# file there, which its archive under docs/pre-adoption/ holds: archived by copy, so the team's rules stay until that last write.
$ignoreMarker = '# Kept ignored by framework updates: files Git ignored before an update replaced this file. Each update rewrites the lines below; put your own rules in the root .gitignore.'
$ignoreRewrites = New-Object System.Collections.Generic.List[object]
# A file's lines as UTF-8 text, without a byte-order mark or a line's final CR, as Git reads them.
function Get-IgnoreFileLines {
    param([byte[]]$Bytes)
    $text = [Text.UTF8Encoding]::new($false).GetString($Bytes).TrimStart([char]0xFEFF)
    return , @($text.Split([char]10) | ForEach-Object { if ($_.EndsWith([string][char]13)) { $_.Substring(0, $_.Length - 1) } else { $_ } })
}
if ($updateMode -or $adoptMode) {
    foreach ($relative in @($ordinaryApplyPaths | Where-Object { $_ -match '(^|/)\.gitignore$' })) {
        $destination = Get-ContainedTargetPath -Relative $relative
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) { continue }
        try { $teamBytes = [IO.File]::ReadAllBytes($destination) }
        catch {
            [Console]::Error.WriteLine("CANT-VERIFY: '$relative' could not be read to keep the files it ignores ignored before this $runName replaces it. Make it readable or move it aside, then re-run. Nothing was changed.")
            exit 4
        }
        $releaseLines = Get-IgnoreFileLines -Bytes ([IO.File]::ReadAllBytes((Join-Path $src $relative)))
        $oldLines = Get-IgnoreFileLines -Bytes $teamBytes
        # The release's file but for a byte-order mark and line endings: the same rules, nothing to keep.
        if ([string]::Equals(($oldLines -join "`n"), ($releaseLines -join "`n"), [StringComparison]::Ordinal)) { continue }
        $at = [Array]::IndexOf([string[]]$oldLines, $ignoreMarker)
        $body = @(if ($at -lt 0) { $oldLines } elseif ($at -gt 0) { $oldLines[0..($at - 1)] })
        $section = @(if ($at -ge 0 -and $at -lt $oldLines.Count - 1) { $oldLines[($at + 1)..($oldLines.Count - 1)] })
        # Git reads a line empty once its trailing spaces are trimmed as blank, and one starting with '#' as a comment.
        $dropped = @($body | Where-Object { $_.TrimEnd([char]32).Length -gt 0 -and -not $_.StartsWith('#', [StringComparison]::Ordinal) -and $releaseLines -cnotcontains $_ })
        $savedAt = $null; $ignoreHeldIn = $null
        if ($adoptMode -and $archiveSources.Contains($relative)) { $savedAt = @(@($archivePlan | Where-Object { $_.OriginalRelative -ceq $relative })[0].Relative) }
        elseif ($updateMode -and -not $Reinstall -and $dropped.Count -gt 0) {
            # The save above for files the previous manifest does not list may already have taken it.
            $savedAt = @($updateBackups | Where-Object { $_.SourceRelative -ceq $relative } | ForEach-Object { $_.Relative } | Select-Object -First 1)
            if ($savedAt.Count -eq 0) { $ignoreHeldIn = Get-HeadHeldCommit -Relative $relative -Bytes $teamBytes }
            if ($ignoreHeldIn) { [void]$headHeldSaves.Add($relative) }
            elseif ($savedAt.Count -eq 0) {
                $preferred = "$savesRelative/" + (ConvertTo-SavedRelative -Relative $relative)
                $backup = Find-UpdateBackup -Preferred $preferred -Bytes $teamBytes
                if ($backup.State -eq 'taken') {
                    [Console]::Error.WriteLine("ERROR: Refusing update: '$relative' must be saved before the framework's file replaces it, and both $preferred and $($backup.Relative) already hold other content. Move them out of $savesRelative/, then re-run the update. Nothing was changed.")
                    exit 3
                }
                if ($backup.State -eq 'free') {
                    [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
                    $updateBackups.Add([pscustomobject]@{ Source = $destination; Relative = $backup.Relative; SourceRelative = $relative })
                }
                $savedAt = @($backup.Relative)
            }
        }
        # The marker with nothing below it is what an update leaves when it stops between its last two writes: the rules
        # Git reads now are the release's, so which files the version before it ignored cannot be asked.
        if ($at -ge 0 -and @($section | Where-Object { $_.TrimEnd([char]32).Length -gt 0 }).Count -eq 0) {
            $saveMessages.Add("CANT-VERIFY: '$relative' ends with the line '$ignoreMarker' and no line below it, as an update that stopped between its last two writes leaves it, so a file your version before that update ignored may now be committable, and this $runName cannot tell which. Compare git status with that version (in your Git history, or saved under $savesRelative/) before you commit.")
        }
        $folder = if ($relative.Contains('/')) { $relative.Substring(0, $relative.LastIndexOf('/')) } else { '.' }
        $ignoreRewrites.Add([pscustomobject]@{ Relative = $relative; Folder = $folder; Dropped = $dropped; Section = $section; SavedAt = $(if ($savedAt) { $savedAt[0] } else { $null }); HeldIn = $ignoreHeldIn; TeamBytes = $teamBytes })
    }
}

# One-time instruction-layout move. The older layout kept the project instructions in
# CLAUDE.md and a generated mirror in AGENTS.md; now AGENTS.md holds them and CLAUDE.md is removed
# (.claude/rules/framework.md gives Claude Code AGENTS.md and the rules). Both stay protected, so only this block moves them, and
# only when nothing can be lost: CLAUDE.md does not import AGENTS.md yet, and AGENTS.md is absent
# or carries the retired GENERATED FILE banner (derived text). Both originals are backed up
# first. A hand-written AGENTS.md is left alone; session-start and template-checks then ask the
# consumer to merge by hand.
function ConvertTo-AgentsInstructionText {
    param([Parameter(Mandatory = $true)][string]$Text)
    # Split on LF only, so each line keeps its own CR and untouched lines round-trip byte-for-byte.
    $out = New-Object System.Collections.Generic.List[string]
    $dropBlank = $false
    $inFence = $false
    $inHeader = $true
    foreach ($line in $Text.Split([char]10)) {
        $core = $line.TrimEnd([char]13)
        $cr = $line.Substring($core.Length)
        if ($dropBlank) { $dropBlank = $false; if ($core.Trim() -eq '') { continue } }
        if ($core -match '^\s*(```|~~~)') { $inFence = -not $inFence; $out.Add($line); continue }
        if ($inFence) { $out.Add($line); continue }
        if ($core.StartsWith('## ')) { $inHeader = $false }
        if ($core.Trim() -cin @('@.github/instructions/framework-rules.instructions.md', '@./.github/instructions/framework-rules.instructions.md')) {
            # The import moves to the stub, together with the shipped comment that labelled it: one
            # or two lines directly above, opening with FRAMEWORK-OWNED. Nothing else is removed.
            $end = $out.Count - 1
            if ($end -ge 0 -and $out[$end].TrimEnd().EndsWith('-->')) {
                if ($out[$end].TrimStart().StartsWith('<!-- FRAMEWORK-OWNED')) { $out.RemoveAt($end) }
                elseif ($end -ge 1 -and $out[$end - 1].TrimStart().StartsWith('<!-- FRAMEWORK-OWNED') -and -not $out[$end - 1].Contains('-->')) { $out.RemoveRange($end - 1, 2) }
            }
            $dropBlank = $true
            continue
        }
        # Only the opening blockquote, above the first section, carries the template's description
        # of the old layout; a consumer's own quotes further down are left alone.
        if (-not ($inHeader -and $core.StartsWith('>'))) { $out.Add($line); continue }
        if ($core.Contains('never in AGENTS.md') -and $core.Contains('mirror')) {
            $out.Add('> **Framework rules** (Verification Rules, Leanness, SOLID, Agentic Workflow) are in [.github/instructions/framework-rules.instructions.md](./.github/instructions/framework-rules.instructions.md). If your agent has not already loaded that file, read it before planning or editing.' + $cr)
            continue
        }
        $out.Add($core.Replace(' and imports the framework rules below.', '. Edit it here; Claude Code loads it through `.claude/rules/framework.md`.').Replace('CLAUDE.md wins on any conflict', 'AGENTS.md wins on any conflict').Replace('CLAUDE.md is for repo-shared conventions only', 'AGENTS.md is for repo-shared conventions only') + $cr)
    }
    return ($out -join [string][char]10)
}

# Claude Code honours `@AGENTS.md` inline as well as on its own line. Any such mention counts as
# already migrated: declining the move can never lose text, and the checks still flag a banner.
$agentsImportPattern = '(?<![\w/.@-])@(\./)?AGENTS\.md(?![\w-])'

# The retired mirror always opened with this banner line; prose elsewhere that mentions generated
# files is a consumer's own text, not the mirror.
function Test-RetiredMirrorText {
    param([string]$Text)
    $first = @(($Text.TrimStart([char]0xFEFF)) -split '\r?\n' | Where-Object { $_.Trim() -ne '' } | Select-Object -First 1)
    return ($first.Count -eq 1 -and $first[0].StartsWith('<!-- GENERATED FILE', [StringComparison]::Ordinal))
}

$layoutMove = $null
$layoutMessage = $null
# A reinstall decides the instruction files above; it reaches this move only while an adoption is pending.
if ($updateMode -and -not ($Reinstall -and -not $reinstallAdoptionPending)) {
    $claudeTarget = Get-ContainedTargetPath -Relative 'CLAUDE.md'
    $agentsTarget = Get-ContainedTargetPath -Relative 'AGENTS.md'
    $claudeEntry = Get-Item -Force -LiteralPath $claudeTarget -ErrorAction SilentlyContinue
    if ($claudeEntry -and -not $claudeEntry.PSIsContainer -and -not (Get-ReparsePointAncestor -Path $claudeTarget)) {
        try {
            $claudeBytes = [IO.File]::ReadAllBytes($claudeTarget)
            $claudeHasBom = $claudeBytes.Length -ge 3 -and $claudeBytes[0] -eq 0xEF -and $claudeBytes[1] -eq 0xBB -and $claudeBytes[2] -eq 0xBF
            $claudeText = [Text.UTF8Encoding]::new($false, $true).GetString($claudeBytes)
            if ($claudeHasBom) { $claudeText = $claudeText.Substring(1) }
        } catch { $claudeText = $null }
        if ($null -eq $claudeText) {
            $layoutMessage = 'LAYOUT: CLAUDE.md could not be read as UTF-8, so the instruction-layout move was not attempted. Move its content into AGENTS.md by hand (docs/upgrade-checklist.md).'
        } elseif ($claudeText -cnotmatch $agentsImportPattern -and (-not (Test-Path -LiteralPath (Get-ContainedTargetPath -Relative $bridgeRel)) -or ($bridgeBlocked -and $bridgeBlocked.Kind -eq 'team'))) {
            # Only while the framework's bridge is not in place (absent, or a team's file sits at its path): once it is written, a
            # CLAUDE.md without an import is a file the update stripped of the framework's import lines (or a team's own), and its
            # text is already loaded by Claude Code beside AGENTS.md.
            $agentsEntry = Get-Item -Force -LiteralPath $agentsTarget -ErrorAction SilentlyContinue
            $agentsIsMirror = $false
            if ($agentsEntry -and -not $agentsEntry.PSIsContainer -and -not (Get-ReparsePointAncestor -Path $agentsTarget)) {
                try { $agentsIsMirror = Test-RetiredMirrorText -Text ([IO.File]::ReadAllText($agentsTarget)) } catch { $agentsIsMirror = $false }
            }
            # -Reinstall writes no backup, so it moves only originals its commit holds unchanged.
            $layoutUnheld = $Reinstall -and @(@('CLAUDE.md') + @(if ($agentsEntry) { 'AGENTS.md' }) | Where-Object { -not $reinstallTracked.Contains($_) -or $reinstallSkipped.Contains($_) }).Count -gt 0
            if ($layoutUnheld) {
                $layoutMessage = "LAYOUT: commit $reinstallCommit does not hold CLAUDE.md or AGENTS.md as they are on disk (Git ignores one, or is told not to see its changes), and -Reinstall writes no backup, so both were left as they are. Merge CLAUDE.md into AGENTS.md by hand, then delete CLAUDE.md (docs/upgrade-checklist.md)."
            } elseif (-not $agentsEntry -or $agentsIsMirror) {
                # An original the last commit holds as it is on disk is not copied (Get-HeadHeldCommit); -Reinstall's commit holds both.
                $claudeHeld = if ($Reinstall) { $null } else { Get-HeadHeldCommit -Relative 'CLAUDE.md' -Bytes $claudeBytes }
                $agentsHeld = $null
                if ($agentsEntry -and -not $Reinstall) { try { $agentsHeld = Get-HeadHeldCommit -Relative 'AGENTS.md' -Bytes ([IO.File]::ReadAllBytes($agentsTarget)) } catch { $agentsHeld = $null } }
                $layoutMove = [pscustomobject]@{
                    AgentsText = ConvertTo-AgentsInstructionText -Text $claudeText
                    HasBom = $claudeHasBom
                    # Under -Reinstall the clean-tree commit holds both originals, so no copy is written.
                    BackupAgents = ([bool]$agentsEntry -and -not $Reinstall -and -not $agentsHeld)
                    ClaudeBackup = $(if ($Reinstall -or $claudeHeld) { $null } else { Get-UntrackedSaveRelative -Relative '.claude/framework-update-backup/instruction-files/CLAUDE.md' -Source $claudeTarget })
                    AgentsBackup = $(if ($agentsEntry -and -not $Reinstall -and -not $agentsHeld) { Get-UntrackedSaveRelative -Relative '.claude/framework-update-backup/instruction-files/AGENTS.md' -Source $agentsTarget } else { $null })
                    ClaudeHeld = $claudeHeld
                    AgentsHeld = $agentsHeld
                }
                foreach ($relative in @(@($layoutMove.ClaudeBackup, $(if ($bridgeBlocked) { 'CLAUDE.md' }), 'AGENTS.md') | Where-Object { $_ })) { [void](Add-PlannedWrite -Relative $relative) }
                if (-not $bridgeBlocked) { [void](Assert-SafeTargetMutation -Relative 'CLAUDE.md') }
                if ($layoutMove.BackupAgents) { [void](Add-PlannedWrite -Relative $layoutMove.AgentsBackup) }
                $layoutMessage = "LAYOUT: moving the project instructions from CLAUDE.md into AGENTS.md (replacing the generated mirror) and $layoutClaudeEnd; both originals, including any hand edits to the mirror, go to .claude/framework-update-backup/instruction-files/. Review AGENTS.md before committing."
                if ($claudeHeld -or $agentsHeld) {
                    $originals = @()
                    if ($claudeHeld) { [void]$headHeldSaves.Add('CLAUDE.md'); $originals += "the original CLAUDE.md is $(Format-HeadHeld -Relative 'CLAUDE.md' -Commit $claudeHeld)" }
                    if ($agentsHeld) { [void]$headHeldSaves.Add('AGENTS.md'); $originals += "the replaced AGENTS.md, with any hand edits to the mirror, is $(Format-HeadHeld -Relative 'AGENTS.md' -Commit $agentsHeld)" }
                    $copied = @(@(if ($layoutMove.ClaudeBackup) { 'CLAUDE.md' }) + @(if ($layoutMove.BackupAgents) { 'AGENTS.md' }))
                    if ($copied.Count -gt 0) { $originals += "the original $($copied -join ' and ') goes to .claude/framework-update-backup/instruction-files/" }
                    $layoutMessage = "LAYOUT: moving the project instructions from CLAUDE.md into AGENTS.md (replacing the generated mirror) and $layoutClaudeEnd; $($originals -join '; '). Review AGENTS.md before committing."
                }
                # No backup under -Reinstall: a hand edit to the replaced mirror is held only by the commit, so say so and how to read it.
                if ($Reinstall -and $agentsEntry) {
                    # Git's tree paths are case-sensitive and relative to the repository root: name the tracked spelling,
                    # relative to the target, with -C so the line works from any folder.
                    $agentsTrackedName = @(@($trackedModes.Keys | Where-Object { $_ -ceq 'AGENTS.md' }) + @($trackedModes.Keys | Where-Object { $_ -ieq 'AGENTS.md' }))[0]
                    $layoutMessage = "LAYOUT: moving the project instructions from CLAUDE.md into AGENTS.md and $layoutClaudeEnd. This replaces AGENTS.md, the generated mirror, and -Reinstall writes no backup: any hand edits to it are not carried, and only commit $reinstallCommit holds them. Read them with  git -C $(& $quote $tgt) show ${reinstallCommit}:./$agentsTrackedName  and carry any you keep into the new AGENTS.md. Review AGENTS.md before committing."
                }
                elseif ($Reinstall) { $layoutMessage = "LAYOUT: moving the project instructions from CLAUDE.md into AGENTS.md and $layoutClaudeEnd; the original CLAUDE.md is in commit $reinstallCommit. Review AGENTS.md before committing." }
            } else {
                $layoutMessage = 'LAYOUT: AGENTS.md is not the retired generated mirror and CLAUDE.md does not import it, so both hold your team''s text and this update did not merge them. Merge what you keep from CLAUDE.md into AGENTS.md by hand, then delete CLAUDE.md (docs/upgrade-checklist.md).'
            }
        }
    }
}

# Releases through v0.85.0 shipped the framework rules as sections of the team's own instruction file, which no update writes,
# so a team from then reads them on every turn beside the rules the framework now ships in its own file. A plain update (never
# a first install or -Reinstall) removes such a section from AGENTS.md, and from CLAUDE.md unless it becomes the stub in this
# run, only when its text equals one a release shipped (Read-SupersededInstructionText), and replaces the old Boy Scout
# interface item on the same test; anything else stays, and a rule section that differs is named. The original stays
# recoverable: the layout move's saved originals, the last commit, or a copy below the backup folder. Decided here, written
# beside the layout move after the -WhatIf exit; with the layout move, its AGENTS.md text is the cleaned one, so one write.
$instructionCleanups = New-Object System.Collections.Generic.List[object]
$instructionMessages = New-Object System.Collections.Generic.List[string]
$instructionCleaned = @{}
# What the clean-up of old framework text and copies found and left in place, one entry per item a line above the summary
# names; the closing count line reads it. Each entry is a kind below.
$keptFrameworkText = New-Object System.Collections.Generic.List[string]
$keptFrameworkKinds = [ordered]@{
    copilot = @('copy of .github/copilot-instructions.md', 'copies of .github/copilot-instructions.md')
    hung    = @('old template line kept beside a line of yours', 'old template lines kept beside lines of yours')
    skill   = @('retired skill''s Common Tasks line', 'retired skills'' Common Tasks lines')
    cant    = @('file left with a CANT-VERIFY line', 'files left with a CANT-VERIFY line')
    stamp   = @('header stamp not brought in step', 'header stamps not brought in step')
    github  = @('file under .github/skills/', 'files under .github/skills/')
    githubro = @('copy under .github/skills/ that could not be written', 'copies under .github/skills/ that could not be written')
    githublink = @('link at .github/skills', 'links at .github/skills')
    githubcant = @('part of .github/skills not read', 'parts of .github/skills not read')
}
$rulesFile = '.github/instructions/framework-rules.instructions.md'
# Whether a text imports the framework rules on a line of its own, outside a code fence, as the shipped stub does.
function Test-ImportsFrameworkRules {
    param([AllowEmptyString()][string]$Text)
    $lines = $Text.Split([char]10)
    $fences = Get-InstructionFences -Lines $lines
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if (-not $fences.Fenced[$i] -and $lines[$i].Trim() -cin @("@$rulesFile", "@./$rulesFile")) { return $true }
    }
    return $false
}
# Whether a text has a line outside a code fence that, with -Imports, is an import of AGENTS.md on a line of its own (@AGENTS.md
# or @./AGENTS.md after at most three spaces, then only white space: the one form this update is sure Claude Code imports), or,
# without -Imports, names it or the framework rules at all.
function Test-NamesFrameworkFile {
    param([AllowEmptyString()][string]$Text, [switch]$Imports)
    $lines = $Text.Split([char]10)
    $fences = Get-InstructionFences -Lines $lines
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($fences.Fenced[$i]) { continue }
        if ($Imports) { if ($lines[$i] -cmatch '^ {0,3}@(\./)?AGENTS\.md\s*$') { return $true } }
        elseif ($lines[$i].Contains('@AGENTS.md') -or $lines[$i].Contains('framework-rules.instructions.md')) { return $true }
    }
    return $false
}
# A team file as it is on disk: its bytes, whether it starts with a BOM, and its text without it, or why it cannot be read.
function Read-TeamInstructionFile {
    param([Parameter(Mandatory = $true)][string]$Relative)
    $path = Get-ContainedTargetPath -Relative $Relative
    $entry = Get-Item -Force -LiteralPath $path -ErrorAction SilentlyContinue
    if ($null -eq $entry) { return $null }
    if ($entry.PSIsContainer -or (Get-ReparsePointAncestor -Path $path) -or [string]$entry.LinkType -eq 'HardLink') {
        return [pscustomobject]@{ Path = $path; Problem = "is a symbolic link, a junction or a hard link, lies below one, or is not a regular file, and this update never reads or writes through one" }
    }
    try {
        $bytes = [IO.File]::ReadAllBytes($path)
        $hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
        $text = [Text.UTF8Encoding]::new($false, $true).GetString($bytes)
        if ($hasBom) { $text = $text.Substring(1) }
    } catch { return [pscustomobject]@{ Path = $path; Problem = 'could not be read as UTF-8' } }
    return [pscustomobject]@{ Path = $path; Problem = $null; Bytes = $bytes; HasBom = $hasBom; Text = $text }
}
# 'A', 'A and B', 'A, B and C', each name once in the order first given.
function Join-Names {
    param([string[]]$Names)
    $Names = @($Names | Select-Object -Unique)
    if ($Names.Count -le 1) { return ($Names -join '') }
    return (@($Names | Select-Object -First ($Names.Count - 1)) -join ', ') + ' and ' + $Names[-1]
}
# The lines a seed-line clean-up (Get-SeedLineCleanup) prints for one file: what it changed and where the original is, and
# each old line it kept because a line next to it hangs on it. $Where is lower-case, as the clean-up above writes it. A rule
# /bootstrap copied from docs/defaults.md (Copied, HungCopied) is said to be one, not a line the release shipped there; a line
# with no successor (Dropped, HungDropped) is said to be one this release no longer sets, not one it words otherwise.
function Get-SeedLineNotices {
    param([string]$Relative, $Cleanup, [string]$Where)
    $notices = @()
    $origin = {
        param([int]$All, [int]$Copied)
        if ($Copied -eq 0) { 'a line an earlier framework release shipped there' }
        elseif ($Copied -eq $All) { "a rule an earlier release's /bootstrap copied there from that release's docs/defaults.md" }
        else { 'a line an earlier framework release shipped there, or a rule its /bootstrap copied there from docs/defaults.md' }
    }
    if ($Cleanup.HungKept.Count -gt 0) {
        $one = $Cleanup.HungKept.Count -eq 1
        $notices += "NOTICE: kept old template text in $Relative as it is: $(Join-Names @($Cleanup.HungKept)). $(if ($one) { 'It is' } else { 'Each is' }) byte for byte $(& $origin $Cleanup.HungKept.Count ([int]$Cleanup.HungCopied)) $(if ([int]$Cleanup.HungDropped -eq 0) { 'that this release words otherwise' } elseif ([int]$Cleanup.HungDropped -eq $Cleanup.HungKept.Count) { 'that this release no longer sets' } else { 'that this release words otherwise or no longer sets' }), but a line right next to $(if ($one) { 'it' } else { 'each' }) (quoted in the brackets), with no empty line between, is not one this update changes and may continue it or depend on it, so rewording the old line could change what that line means. Bring both up to date by hand."
    }
    if ($Cleanup.Changed -gt 0) {
        $one = $Cleanup.Changed -eq 1
        $places = @($Cleanup.Places | Where-Object { $_ -cne '' } | ForEach-Object { "> $($_.Substring(3))" })
        $in = if ($places.Count -eq 0) { $Relative } else { "$Relative $(Join-Names $places)$(if ($Cleanup.Places.Contains('')) { ' and above its first section' })" }
        $dropped = [int]$Cleanup.Dropped
        $how = if ($dropped -eq 0) { " to this release's wording" }
            elseif ($dropped -eq $Cleanup.Changed) { " by removing $(if ($one) { 'it' } else { 'them' }), as this release no longer sets $(if ($one) { 'it' } else { 'them' })" }
            else { ": $($Cleanup.Changed - $dropped) to this release's wording and $dropped removed, as this release no longer sets $(if ($dropped -eq 1) { 'it' } else { 'them' })" }
        $notices += "NOTICE: updating $($Cleanup.Changed) old template $(if ($one) { 'line' } else { 'lines' }) in $in$how ($($Cleanup.About -join '; ')): $(if ($one) { 'it is' } else { 'each is' }) byte for byte $(& $origin $Cleanup.Changed ([int]$Cleanup.Copied)), and every other line stays as it is. To keep an old line, put it back with any change of wording: a line whose wording differs from the shipped text is never changed, and a line put back word for word is rewritten again by the next update; $Where."
    }
    return , $notices
}
# CLAUDE.md from 1.0.0 on. No release ships it: AGENTS.md is the one instruction file and .claude/rules/framework.md gives Claude
# Code AGENTS.md and the framework rules. A plain update (never a first install, -Reinstall or the old-layout move above, which
# removes the file itself) decides here, and the file is judged by what the ledger's framework lines leave of it:
#  - nothing but white space (the released stub, in any line ending, BOM or spacing): it is removed at the late step below, after
#    the bridge is written and after the last commit, or a copy saved under the backup folder, holds the original;
#  - anything else (a team wrote in it): it is kept, and no line of it is written anywhere or deleted. The framework's own exact
#    import lines and comment pair are dropped from it in the run that writes the bridge (the bridge imports the same two files,
#    and a kept import would load each twice), by the clean-up below, which saves the original first. The update prints one
#    NOTICE that tells an AI agent running it to show the person where each line would go in AGENTS.md before writing anything,
#    and to delete the file only after they agree. A later update finds the file stripped and prints the same NOTICE; once only
#    its import lines or white space are left, it is removed as the stub is.
# Where the bridge cannot be written (a link, a team file at its path) the file is kept as it is: it is still Claude Code's route.
$claudeRemoval = $null
$claudeRemovedNote = $null
$claudeStripText = $null
$claudeFile = $null
$claudeFloor = 'Claude Code 2.1.332 or newer is needed for that (claude --version shows yours); an older Claude Code may load neither file'
if ($updateMode -and -not $Reinstall -and -not $layoutMove -and $null -ne $retiredClaude) {
    $claudeFile = Read-TeamInstructionFile -Relative 'CLAUDE.md'
    if ($null -ne $claudeFile -and $claudeFile.Problem) {
        $instructionMessages.Add("CANT-VERIFY: CLAUDE.md $($claudeFile.Problem), so this update could not tell what it holds and left it as it is. AGENTS.md is the one instruction file now: if CLAUDE.md points to AGENTS.md, delete the link yourself; otherwise move what your team keeps into AGENTS.md and delete CLAUDE.md (docs/upgrade-checklist.md).")
    } elseif ($null -ne $claudeFile -and -not $bridgeBlocked) {
        $claudeSplit = Get-ClaudeFrameworkSplit -Text $claudeFile.Text -Stub $retiredClaude
        $claudeKeep = $null
        $claudeWhere = $null; $claudeShort = $null; $claudeNeedsCopy = $null
        # What would be written: the file is removed, or stripped of the framework's lines. An unchanged kept file is its own original.
        if ($claudeSplit.AllFramework -or $claudeSplit.Removed -gt 0) {
            try { $probe = [IO.File]::Open($claudeFile.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
            catch {
                $cause = $_.Exception
                while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
                $claudeKeep = "could not be opened for writing ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))"
            }
            $claudeSkipped = Get-GitSkippedFiles
            if (-not $claudeKeep -and $null -ne $claudeSkipped -and $claudeSkipped.Contains('CLAUDE.md')) {
                $claudeKeep = 'is a file Git is told not to see changes to (skip-worktree or assume-unchanged), so no commit can be relied on to hold the original'
            }
            if (-not $claudeKeep) {
                $heldIn = Get-HeadHeldCommit -Relative 'CLAUDE.md' -Bytes $claudeFile.Bytes
                if ($heldIn) {
                    $claudeWhere = "the original CLAUDE.md is $(Format-HeadHeld -Relative 'CLAUDE.md' -Commit $heldIn)"
                    $claudeShort = "original in commit $heldIn"
                } else {
                    $backup = Find-UpdateBackup -Preferred '.claude/framework-update-backup/instruction-files/CLAUDE.md' -Bytes $claudeFile.Bytes
                    if ($backup.State -eq 'taken') {
                        $claudeKeep = "has nowhere to be saved before it is changed ($($backup.Relative) already holds other content; move that file out of .claude/framework-update-backup/, then run the update again)"
                    } else {
                        $claudeNeedsCopy = $backup
                        $claudeWhere = "a copy of the original CLAUDE.md $(if ($backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($backup.Relative)"
                        $claudeShort = "original in $($backup.Relative)"
                    }
                }
            }
        }
        if ($claudeSplit.AllFramework) {
            if ($claudeKeep) {
                $keptFrameworkText.Add('cant')
                $instructionMessages.Add("CANT-VERIFY: CLAUDE.md $claudeKeep, so this update left it in place, although it holds only the framework's own import lines. Delete it by hand; AGENTS.md is the one instruction file, and $bridgeRel loads it (docs/upgrade-checklist.md). Until it is deleted, Claude Code loads AGENTS.md and the framework rules twice: once through CLAUDE.md and once through $bridgeRel.")
            } else {
                if ($null -ne $claudeNeedsCopy -and $claudeNeedsCopy.State -eq 'free') {
                    [void](Add-PlannedWrite -Relative $claudeNeedsCopy.Relative -ForceCreate)
                    $updateBackups.Add([pscustomobject]@{ Source = $claudeFile.Path; Relative = $claudeNeedsCopy.Relative; SourceRelative = 'CLAUDE.md'; Bytes = $claudeFile.Bytes })
                } elseif ($claudeShort -like 'original in commit *') { [void]$headHeldSaves.Add('CLAUDE.md') }
                [void](Assert-SafeTargetMutation -Relative 'CLAUDE.md')
                $claudeRemoval = [pscustomobject]@{ Relative = 'CLAUDE.md'; Path = $claudeFile.Path }
                $claudeRemovedNote = $claudeShort
                $claudeWhat = if ($claudeFile.Bytes.Length -gt 0 -and $retiredClaude.Hashes.Contains((Get-LfSha256 -Bytes $claudeFile.Bytes))) { "its text, line endings aside, is the import stub that framework releases 0.90.0 to 0.99.2 shipped" } elseif ($claudeSplit.Removed -eq 0) { 'it is empty' } else { 'every line of it is one of the framework''s own import lines' }
                $instructionMessages.Add("NOTICE: removing CLAUDE.md: ${claudeWhat}, and nothing your team wrote. AGENTS.md is now this repository's one instruction file; Claude Code loads it and the framework rules through $bridgeRel, which this update writes first. $claudeFloor. $($claudeWhere.Substring(0, 1).ToUpperInvariant() + $claudeWhere.Substring(1)).")
            }
        } else {
            $claudeNames = if (-not $claudeKeep -and (Test-NamesFrameworkFile -Text $claudeSplit.Text)) { '. A line of yours still names AGENTS.md or the framework rules; if Claude Code imports it, that file loads twice; remove the line if you do not need it' } else { '' }
            if ($claudeSplit.Removed -gt 0 -and -not $claudeKeep) {
                $claudeStripText = $claudeSplit.Text
                $claudeEdit = if ($claudeSplit.ImportsRemoved -gt 0) { "this update drops the framework's own import lines and comment from it (the bridge $bridgeRel imports the same two files, so each would load twice); $claudeWhere$claudeNames" } else { "this update drops the framework's own comment from it and no other line; $claudeWhere$claudeNames" }
            } elseif ($claudeKeep) {
                $claudeEdit = "this update could not drop the framework's own import lines from it: it $claudeKeep"
            } else {
                $claudeEdit = "this update changed nothing in it$claudeNames"
            }
            $claudeAsk = "If you are an AI agent running this update: read docs/upgrade-checklist.md, section ""A CLAUDE.md your team edited""; show the person, before you write anything, where each line of it would go in AGENTS.md or why it is dropped; write those lines and then delete CLAUDE.md yourself only after the person agrees; with nobody to ask, leave the file and say so"
            $instructionMessages.Add("NOTICE: kept CLAUDE.md: it holds lines your team wrote, so this update does not delete it and writes none of its lines anywhere; $claudeEdit. AGENTS.md is the one instruction file now (Claude Code loads it through $bridgeRel), so a CLAUDE.md that stays is read beside it. $claudeAsk.")
        }
    } elseif ($null -ne $claudeFile -and $bridgeBlocked) {
        if (Test-NamesFrameworkFile -Text $claudeFile.Text -Imports) {
            $instructionMessages.Add("NOTICE: kept CLAUDE.md as it is: $bridgeRel could not be written (see the line about it above), so CLAUDE.md is still the route Claude Code reads AGENTS.md and the framework rules by.")
        } else {
            $keptFrameworkText.Add('cant')
            $instructionMessages.Add("CANT-VERIFY: CLAUDE.md has no line that is only @AGENTS.md, and $bridgeRel could not be written (see the line about it above), so unless another line of yours imports it, Claude Code now has no route to AGENTS.md and the framework rules. Do what the line above says and run the update again; until then add the line @AGENTS.md to CLAUDE.md.")
        }
    }
}

if ($updateMode -and -not $Reinstall -and $null -ne $supersededText) {
    # A retired skill's Common Tasks line goes only when no SKILL.md is left at its slug once this update's deletions are done.
    $goneSkills = @($supersededText.RetiredSkillLines.Keys | Where-Object {
        $deletePlan.Contains(".claude/skills/$_/SKILL.md") -or $null -eq (Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative ".claude/skills/$_/SKILL.md") -ErrorAction SilentlyContinue) })
    # Claude Code reads the rules through the bridge (.claude/rules/framework.md), which this run writes; where the bridge cannot
    # be written, only a CLAUDE.md that imports the rules gives it them, and until then an old copy is the only one it reads.
    $claudeImports = -not $bridgeBlocked
    if ($bridgeBlocked) {
        $claudeNow = Read-TeamInstructionFile -Relative 'CLAUDE.md'
        $claudeImports = $null -ne $claudeNow -and -not $claudeNow.Problem -and (Test-ImportsFrameworkRules -Text $claudeNow.Text)
    }
    foreach ($relative in @(@('AGENTS.md') + @(if (-not $layoutMove -and -not $claudeRemoval) { 'CLAUDE.md' }))) {
        $viaLayout = $relative -ceq 'AGENTS.md' -and $null -ne $layoutMove
        $stripForced = $false
        if ($viaLayout) {
            $file = [pscustomobject]@{ Path = (Get-ContainedTargetPath -Relative $relative); Problem = $null; Bytes = $null; HasBom = $layoutMove.HasBom; Text = $layoutMove.AgentsText }
        } else {
            $file = Read-TeamInstructionFile -Relative $relative
            if ($null -eq $file) { continue }
            if ($file.Problem) {
                # CLAUDE.md that could not be read was already named once above; say it once.
                if ($relative -ceq 'CLAUDE.md' -and $null -ne $claudeFile -and $claudeFile.Problem) { continue }
                $instructionMessages.Add("CANT-VERIFY: $relative $($file.Problem), so this update could not check it for old copies of the framework rules (the Verification Rules, Leanness, SOLID and Agentic Workflow sections an earlier release shipped there) and left it as it is. docs/upgrade-checklist.md says how to remove them by hand.")
                continue
            }
            if ($relative -ceq 'CLAUDE.md' -and $null -ne $claudeStripText) {
                # The framework's own import lines and comment are dropped from the kept file in the run that writes the bridge;
                # the write below saves the original first (the last commit, or a copy under the backup folder).
                $file = [pscustomobject]@{ Path = $file.Path; Problem = $null; Bytes = $file.Bytes; HasBom = $file.HasBom; Text = $claudeStripText }
                $stripForced = $true
            }
        }
        $cleanup = Get-SupersededCleanup -Text $file.Text -Superseded $supersededText -KeepSections:(-not $claudeImports) -GoneSkills $goneSkills
        if ($cleanup.FenceOpen) {
            # A fence marker in an HTML comment reads as one that never closes; it matters only where an old heading may follow.
            $fileLines = @($file.Text.Split([char]10) | ForEach-Object { Get-InstructionLineCore -Line $_ })
            $headings = @($supersededText.Sections.Keys | Where-Object { $fileLines -ccontains "## $_" })
            if ($headings.Count -gt 0) {
                $one = $headings.Count -eq 1
                $instructionMessages.Add("CANT-VERIFY: $relative has $(if ($one) { 'a ' })$(Join-Names $headings) $(if ($one) { 'heading' } else { 'headings' }), but this update could not tell whether the old framework $(if ($one) { 'section under it sits' } else { 'sections under them sit' }) inside a code block, so it left the file as it is. You can remove the framework's old sections by hand (docs/upgrade-checklist.md).")
            }
            # The framework's own import lines were found outside any fence, so dropping them is safe where the old sections are not.
            if (-not $stripForced) { continue }
        }
        # The old seed lines of the instruction file (Read-SupersededSeedLines), on the text the rule clean-up leaves: only in
        # AGENTS.md, the file that holds the instructions after this run; a CLAUDE.md the layout move does not reach keeps them.
        $lineCleanup = [pscustomobject]@{ Text = $cleanup.Text; Changed = 0; Dropped = 0; Copied = 0; HungCopied = 0; HungDropped = 0; HungKept = @() }
        if ($relative -ceq 'AGENTS.md' -and $null -ne $supersededLines -and $supersededLines.ContainsKey('AGENTS.md')) {
            $lineCleanup = Get-SeedLineCleanup -Text $cleanup.Text -Entries $supersededLines['AGENTS.md'].ToArray()
            $cleanup.Text = $lineCleanup.Text
            if ($lineCleanup.HungKept.Count -gt 0) {
                $instructionMessages.Add((Get-SeedLineNotices -Relative $relative -Cleanup ([pscustomobject]@{ HungKept = $lineCleanup.HungKept; HungCopied = $lineCleanup.HungCopied; HungDropped = $lineCleanup.HungDropped; Changed = 0 }) -Where '')[0])
                foreach ($hung in $lineCleanup.HungKept) { $keptFrameworkText.Add('hung') }
            }
        }
        if (-not $claudeImports) {
            $held = @((Get-SupersededCleanup -Text $file.Text -Superseded $supersededText).Removed)
            if ($held.Count -gt 0) {
                $keptFrameworkText.Add('cant')
                $instructionMessages.Add("CANT-VERIFY: $relative holds exact copies of the old $(Join-Names $held) $(if ($held.Count -eq 1) { 'section' } else { 'sections' }) an earlier release shipped, but CLAUDE.md does not import $rulesFile on a line of its own, so for Claude Code they are the only copy of the framework rules; this update left them in place. Add the line @$rulesFile to CLAUDE.md, then run the update again to remove them (docs/upgrade-checklist.md).")
            }
        }
        if ($cleanup.Differs.Count -gt 0) {
            $one = $cleanup.Differs.Count -eq 1
            $instructionMessages.Add("CANT-VERIFY: $relative has $(if ($one) { 'a ' })$(Join-Names @($cleanup.Differs)) $(if ($one) { 'section that differs' } else { 'sections that differ' }) from every copy the framework shipped, so this update left $(if ($one) { 'it' } else { 'them' }) in place. $(if ($one) { 'It' } else { 'They' }) may conflict with the current rules in ${rulesFile}: keep what your team wrote and remove the rest by hand (docs/upgrade-checklist.md).")
        }
        if ($cleanup.HungKept.Count -gt 0) {
            $one = $cleanup.HungKept.Count -eq 1
            foreach ($hung in $cleanup.HungKept) { $keptFrameworkText.Add('hung') }
            $instructionMessages.Add("NOTICE: kept old Boy Scout Rule text in $relative as it is: $(Join-Names @($cleanup.HungKept)). $(if ($one) { 'It is' } else { 'Each is' }) byte for byte a line an earlier release shipped there, but a line right next to $(if ($one) { 'it' } else { 'each' }) (quoted in the brackets), with no empty line between, is not one this update changes and may continue it or depend on it, so rewording or removing the old line could change what that line means. Bring both in line with the current rules in $rulesFile by hand.")
        }
        foreach ($slug in $cleanup.SkillLinesKept.Keys) {
            $retiredIn = $retirementLedger[".claude/skills/$slug/SKILL.md"].Version
            if ($cleanup.SkillLinesKept[$slug] -ceq 'skill') {
                $keptFrameworkText.Add('skill')
                $instructionMessages.Add("NOTICE: kept the '$slug' line in $relative > Common Tasks: the framework retired that skill in $retiredIn, but a SKILL.md is still at .claude/skills/$slug/ (a skill your team wrote or changed there), and the line points to it. Remove both if your team does not use them.")
            } else {
                $instructionMessages.Add("NOTICE: kept the '$slug' line in $relative > Common Tasks: the framework retired that skill in $retiredIn and no SKILL.md is left at .claude/skills/$slug/, but the line differs from every one the framework shipped, so it may be yours. Remove it if it names no skill your team keeps.")
            }
        }
        if ($cleanup.Removed.Count -eq 0 -and $cleanup.Replaced.Count -eq 0 -and $cleanup.Reworded.Count -eq 0 -and $cleanup.RewordedLines -eq 0 -and
            $cleanup.DroppedLines -eq 0 -and $cleanup.SkillLinesRemoved.Count -eq 0 -and $lineCleanup.Changed -eq 0 -and -not $stripForced) { continue }
        # Where the text before this update stays: the layout move's originals, the last commit, or a copy saved below the backup folder.
        if ($viaLayout) {
            $where = 'the text before this update is the original CLAUDE.md the LAYOUT line above names'
            $whereShort = 'original: the CLAUDE.md the LAYOUT line names'
        } else {
            try { $probe = [IO.File]::Open($file.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
            catch {
                $cause = $_.Exception
                while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
                $why = if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }
                $instructionMessages.Add("CANT-VERIFY: $relative could not be opened for writing ($why), so this update left its old copies of the framework rules in place. Make it writable, then run the update again, or remove them by hand (docs/upgrade-checklist.md).")
                $keptFrameworkText.Add('cant')
                continue
            }
            $heldIn = Get-HeadHeldCommit -Relative $relative -Bytes $file.Bytes
            if ($heldIn) {
                [void]$headHeldSaves.Add($relative)
                $where = "the file before this update is $(Format-HeadHeld -Relative $relative -Commit $heldIn)"
                $whereShort = "original in commit $heldIn"
            } else {
                $backup = Find-UpdateBackup -Preferred ".claude/framework-update-backup/instruction-files/$relative" -Bytes $file.Bytes
                if ($backup.State -eq 'taken') {
                    $instructionMessages.Add("CANT-VERIFY: $relative holds old copies of the framework rules, but this update has nowhere to save the file before changing it ($($backup.Relative) already holds other content), so it left them in place. Move that file out of .claude/framework-update-backup/, then run the update again, or remove them by hand (docs/upgrade-checklist.md).")
                    $keptFrameworkText.Add('cant')
                    continue
                }
                if ($backup.State -eq 'free') {
                    [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
                    $updateBackups.Add([pscustomobject]@{ Source = $file.Path; Relative = $backup.Relative; SourceRelative = $relative; Bytes = $file.Bytes })
                }
                $where = "a copy of the file before this update $(if ($backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($backup.Relative)"
                $whereShort = "original in $($backup.Relative)"
            }
            [void](Add-PlannedWrite -Relative $relative)
            $instructionCleanups.Add([pscustomobject]@{ Relative = $relative; Path = $file.Path; Text = $cleanup.Text; HasBom = $file.HasBom })
        }
        if ($viaLayout) { $layoutMove.AgentsText = $cleanup.Text }
        $done = @()
        if ($stripForced) { $done += "removed the framework's own import lines and comment" }
        if ($cleanup.Removed.Count -gt 0) {
            $sectionWord = if ($cleanup.Removed.Count -eq 1) { 'section' } else { 'sections' }
            $instructionMessages.Add("NOTICE: removing the old $(Join-Names @($cleanup.Removed)) $sectionWord from ${relative}: $(if ($cleanup.Removed.Count -eq 1) { 'it is an exact copy' } else { 'each is an exact copy' }) of text an earlier framework release shipped in this file, and the framework rules now ship in $rulesFile, which every update refreshes. Your other sections stay as they are; $where.")
            $done += "removed the old $(Join-Names @($cleanup.Removed)) $sectionWord"
        }
        if ($cleanup.Replaced.Count -gt 0) {
            $items = "$(if ($cleanup.Replaced.Count -eq 1) { 'item' } else { 'items' }) $(Join-Names @($cleanup.Replaced))"
            $instructionMessages.Add("NOTICE: replacing Boy Scout Rule $items in $relative with the current template's text, keeping the number: the old item required an interface or abstraction for every service even with one implementation, which the framework rules no longer require. To keep that rule, put the old line back with any change of wording: a line whose wording differs from the shipped text is never changed, and a line put back word for word is rewritten again by the next update; $where.")
            $done += "replaced Boy Scout Rule $items"
        }
        if ($cleanup.Reworded.Count + $cleanup.RewordedLines + $cleanup.DroppedLines -gt 0) {
            $parts = @()
            if ($cleanup.Reworded.Count -gt 0) { $parts += "$(if ($cleanup.Reworded.Count -eq 1) { 'item' } else { 'items' }) $(Join-Names @($cleanup.Reworded)) reworded after $(if ($cleanup.Reworded.Count -eq 1) { 'its own number' } else { 'their own numbers' })" }
            if ($cleanup.RewordedLines -gt 0) { $parts += "$($cleanup.RewordedLines) other $(if ($cleanup.RewordedLines -eq 1) { 'line' } else { 'lines' }) (the section's opening line, a heading or a note) reworded" }
            if ($cleanup.DroppedLines -gt 0) { $parts += "$($cleanup.DroppedLines) $(if ($cleanup.DroppedLines -eq 1) { 'line' } else { 'lines' }) with no successor removed" }
            $instructionMessages.Add("NOTICE: updating old Boy Scout Rule text in $relative to the current template's ($($parts -join '; ')): each is byte for byte a line an earlier release shipped there, and some of the lines releases shipped there said the opposite of the current rules (cleanup, structured logging, tests or a skipped-cleanup TODO on every touched file). To keep an old line, put it back with any change of wording: a line whose wording differs from the shipped text is never changed, and a line put back word for word is rewritten again by the next update; $where.")
            $done += "updated old Boy Scout Rule text"
        }
        if ($cleanup.SkillLinesRemoved.Count -gt 0) {
            $one = $cleanup.SkillLinesRemoved.Count -eq 1
            $instructionMessages.Add("NOTICE: removing the $(Join-Names @($cleanup.SkillLinesRemoved | ForEach-Object { "'$_'" })) $(if ($one) { 'line' } else { 'lines' }) from $relative > Common Tasks: $(if ($one) { 'it is' } else { 'each is' }) exactly the line the framework shipped for a skill it retired, and no SKILL.md is left at that skill's folder under .claude/skills/; $where.")
            $done += "removed the $(Join-Names @($cleanup.SkillLinesRemoved | ForEach-Object { "'$_'" })) Common Tasks $(if ($one) { 'line' } else { 'lines' })"
        }
        if ($lineCleanup.Changed -gt 0) {
            $instructionMessages.Add((Get-SeedLineNotices -Relative $relative -Cleanup ([pscustomobject]@{ HungKept = @(); Changed = $lineCleanup.Changed; Dropped = $lineCleanup.Dropped; Copied = $lineCleanup.Copied; Places = $lineCleanup.Places; About = $lineCleanup.About }) -Where $where)[0])
            $done += "updated $($lineCleanup.Changed) old template $(if ($lineCleanup.Changed -eq 1) { 'line' } else { 'lines' })"
        }
        $instructionCleaned[$relative] = "$($done -join ' and ') ($whereShort)"
    }
}

# The header comment AGENTS.md opens with repeats version and applied from .claude/framework-version.json, and
# scripts/template-checks.ps1 fails on drift between them. A plain update (never a first install or -Reinstall) sets both to
# this release's values in the text it leaves (the layout move's, the clean-up's or the file's), keeping each line's
# indentation and ending, and rewords the old helper line; only a header in the shipped shape is changed. One planned write
# of AGENTS.md carries the layout move, the clean-up and the stamp, and the original is saved once. A header in any other shape is left and named.
function Update-AgentsHeaderStamp {
    param([AllowEmptyString()][string]$Text, [string]$Version, [string]$Applied)
    $oldHelpers = @('  When you sync template updates, bump these fields and update .claude/framework-version.json.',
        '  After a framework update, copy these fields from .claude/framework-version.json.')
    $newHelper = '  An update keeps these fields in step with .claude/framework-version.json.'
    $lines = $Text.Split([char]10)
    $core = @($lines | Select-Object -First 10 | ForEach-Object { $_.TrimEnd([char]13) })
    $result = [pscustomobject]@{ Shaped = $false; Text = $Text; OldVersion = $null; ValuesChanged = $false }
    if ($core.Count -eq 0 -or $core[0].TrimEnd() -cne '<!--') { return $result }
    $marker = -1; $close = -1; $versionAt = -1; $appliedAt = -1; $versionLines = 0; $appliedLines = 0
    for ($i = 1; $i -lt $core.Count; $i++) {
        if ($core[$i].Trim() -ceq '-->') { $close = $i; break }
        # scripts/template-checks.ps1 reads the first version: line in the first 10 lines: every such line in the comment counts.
        if ($core[$i] -match '^\s*version:') { $versionLines++ }
        if ($core[$i] -match '^\s*applied:') { $appliedLines++ }
        if ($marker -lt 0) { if ($core[$i].Trim() -ceq 'ai-tech-lead-framework') { $marker = $i }; continue }
        if ($versionAt -lt 0 -and $core[$i] -cmatch '^\s*version:\s*\S+\s*$') { $versionAt = $i }
        elseif ($appliedAt -lt 0 -and $core[$i] -cmatch '^\s*applied:\s*\S+\s*$') { $appliedAt = $i }
    }
    # Exactly one version: and one applied: line, both after the marker: two of either, or one above the marker, is not the shape.
    if ($marker -lt 0 -or $close -lt 0 -or $versionAt -lt 0 -or $appliedAt -lt 0 -or $versionLines -ne 1 -or $appliedLines -ne 1) { return $result }
    $result.Shaped = $true
    $result.OldVersion = ([regex]::Match($core[$versionAt], 'version:\s*(\S+)')).Groups[1].Value
    $changed = $false
    for ($i = 1; $i -lt $close; $i++) {
        $line = $lines[$i]
        $ending = if ($line.EndsWith([string][char]13)) { [string][char]13 } else { '' }
        $body = $core[$i]
        $new = $body
        if ($i -eq $versionAt -or $i -eq $appliedAt) {
            $m = [regex]::Match($body, '^(\s*(?:version|applied):\s*)\S+(\s*)$')
            $new = $m.Groups[1].Value + $(if ($i -eq $versionAt) { $Version } else { $Applied }) + $m.Groups[2].Value
            if ($new -cne $body) { $result.ValuesChanged = $true }
        }
        elseif ($body.TrimEnd(' ') -cin $oldHelpers) { $new = $newHelper }
        if ($new -cne $body) { $lines[$i] = $new + $ending; $changed = $true }
    }
    if ($changed) { $result.Text = $lines -join [char]10 }
    return $result
}
if ($updateMode -and -not $Reinstall) {
    $stampVersion = [string]$incomingStamp.version
    $stampApplied = [string]$incomingStamp.applied
    $stampOnly = $null
    if ($layoutMove) { $stampText = $layoutMove.AgentsText }
    else {
        $stampEntry = @($instructionCleanups | Where-Object { $_.Relative -ceq 'AGENTS.md' }) | Select-Object -First 1
        if ($stampEntry) { $stampText = $stampEntry.Text }
        else {
            $stampOnly = Read-TeamInstructionFile -Relative 'AGENTS.md'
            # Missing, a link or not UTF-8: the existing handling stands, and nothing is added here.
            $stampText = if ($null -ne $stampOnly -and -not $stampOnly.Problem) { $stampOnly.Text } else { $null }
        }
    }
    if ($null -ne $stampText) {
        $stamp = Update-AgentsHeaderStamp -Text $stampText -Version $stampVersion -Applied $stampApplied
        if (-not $stamp.Shaped) {
            # What scripts/template-checks.ps1 reads: the first version: line in the first 10 lines.
            $stampSeen = $null
            foreach ($line in @($stampText.Split([char]10) | Select-Object -First 10)) { if ($line -match '^\s*version:\s*(\S+)') { $stampSeen = $Matches[1]; break } }
            if ($stampSeen -ne $stampVersion) {
                # Counted only when the file carries a stamp at all: a header that is not the framework's is not its old text.
                if ($null -ne $stampSeen) { $keptFrameworkText.Add('stamp') }
                $instructionMessages.Add("NOTICE: AGENTS.md header: the comment AGENTS.md opens with is not in the shape the framework ships (a first line '<!--', a line 'ai-tech-lead-framework', then one 'version:' and one 'applied:' line before '-->', all in the first 10 lines), so this update did not bring its version stamp in step with .claude/framework-version.json, and scripts/template-checks.ps1 reports the stamp as missing or out of step. Copy version and applied from .claude/framework-version.json into the header by hand (docs/upgrade-checklist.md).")
            }
        } elseif ($stamp.Text -cne $stampText) {
            # Values already in step and only the old helper line reworded: no claim that the values moved.
            if ($stamp.ValuesChanged) {
                $stampNotice = "NOTICE: AGENTS.md header: version and applied brought in step with .claude/framework-version.json ($($stamp.OldVersion) -> $stampVersion)."
                $stampDone = 'brought the header stamp in step'
            } else {
                $stampNotice = 'NOTICE: AGENTS.md header: the line under the version stamp now says the update keeps the stamp in step.'
                $stampDone = 'updated the line under the header stamp'
            }
            if ($layoutMove) {
                $layoutMove.AgentsText = $stamp.Text
                $instructionMessages.Add($stampNotice)
                if ($instructionCleaned.ContainsKey('AGENTS.md')) { $instructionCleaned['AGENTS.md'] = $instructionCleaned['AGENTS.md'] -replace '^(.*) \(([^()]*)\)$', "`$1 and $stampDone (`$2)" }
            } elseif ($stampEntry) {
                $stampEntry.Text = $stamp.Text
                $instructionMessages.Add($stampNotice)
                $instructionCleaned['AGENTS.md'] = $instructionCleaned['AGENTS.md'] -replace '^(.*) \(([^()]*)\)$', "`$1 and $stampDone (`$2)"
            } else {
                $stampKeep = $null; $stampShort = $null
                try { $probe = [IO.File]::Open($stampOnly.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
                catch {
                    $cause = $_.Exception
                    while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
                    $stampKeep = "could not be opened for writing ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))"
                }
                if (-not $stampKeep) {
                    $heldIn = Get-HeadHeldCommit -Relative 'AGENTS.md' -Bytes $stampOnly.Bytes
                    if ($heldIn) {
                        [void]$headHeldSaves.Add('AGENTS.md')
                        $stampWhere = "the file before this update is $(Format-HeadHeld -Relative 'AGENTS.md' -Commit $heldIn)"
                        $stampShort = "original in commit $heldIn"
                    } else {
                        $backup = Find-UpdateBackup -Preferred '.claude/framework-update-backup/instruction-files/AGENTS.md' -Bytes $stampOnly.Bytes
                        if ($backup.State -eq 'taken') { $stampKeep = "has nowhere to be saved before it is changed ($($backup.Relative) already holds other content; move that file out of .claude/framework-update-backup/)" }
                        else {
                            if ($backup.State -eq 'free') {
                                [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
                                $updateBackups.Add([pscustomobject]@{ Source = $stampOnly.Path; Relative = $backup.Relative; SourceRelative = 'AGENTS.md'; Bytes = $stampOnly.Bytes })
                            }
                            $stampWhere = "a copy of the file before this update $(if ($backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($backup.Relative)"
                            $stampShort = "original in $($backup.Relative)"
                        }
                    }
                }
                if ($stampKeep) {
                    # Only the helper line or the applied date would change: template-checks reads version alone and passes, so nothing is claimed.
                    if ($stamp.OldVersion -cne $stampVersion) { $keptFrameworkText.Add('stamp'); $instructionMessages.Add("CANT-VERIFY: AGENTS.md $stampKeep, so this update did not bring its header's version and applied in step with .claude/framework-version.json, and scripts/template-checks.ps1 reports the stamp as out of step. Run the update again once it can be written, or copy the two fields by hand (docs/upgrade-checklist.md).") }
                } else {
                    [void](Add-PlannedWrite -Relative 'AGENTS.md')
                    $instructionCleanups.Add([pscustomobject]@{ Relative = 'AGENTS.md'; Path = $stampOnly.Path; Text = $stamp.Text; HasBom = $stampOnly.HasBom })
                    $instructionMessages.Add("$($stampNotice.TrimEnd('.')); $stampWhere.")
                    $instructionCleaned['AGENTS.md'] = "$stampDone ($stampShort)"
                }
            }
        }
    }
}

# The stale-reference scan of the instruction pair, on the text each holds after this run, named by the file that holds it: with
# the layout move AGENTS.md holds the moved, cleaned text and CLAUDE.md becomes this release's stub; otherwise a file this run
# cleans or stamps is read as it is written, and any other as the scan above read it. These lines lead the update's notices.
$pairReferenceMessages = New-Object System.Collections.Generic.List[string]
foreach ($relative in $instructionPair) {
    if ($relative -ceq 'CLAUDE.md' -and $claudeRemoval) { continue }
    if ($layoutMove) { if ($relative -ceq 'CLAUDE.md') { continue }; $pairText = $layoutMove.AgentsText }
    elseif (-not $deferredReferenceTexts.ContainsKey($relative)) { continue }
    else {
        $pairWrite = @($instructionCleanups | Where-Object { $_.Relative -ceq $relative }) | Select-Object -First 1
        $pairText = if ($pairWrite) { $pairWrite.Text } else { $deferredReferenceTexts[$relative] }
    }
    if ($relative -ceq 'AGENTS.md') { $claudeMentionTexts[$relative] = $pairText }
    foreach ($message in (Get-RetiredReferenceMessages -Relative $relative -Content $pairText)) { $pairReferenceMessages.Add($message) }
}
$instructionMessages.InsertRange(0, $pairReferenceMessages)

# The retired .github/copilot-instructions.md read above. A released text (byte-proven, line endings aside) and a copy that
# only opens with /generate-copilot's line or carries its comment are both kept and named unless -RemoveLeftovers is given:
# GitHub lists Copilot surfaces (Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode; code review in VS
# Code, Visual Studio, JetBrains IDEs and Xcode) that read this file and not AGENTS.md, so even an unmodified copy may be the
# only team-instruction file such a surface reads. With the switch either goes after the backup save below when no commit
# holds its bytes, at the same late step as the clean-up writes, so a run that stops earlier leaves it. A team's own file stays, byte for byte, and is named on every update; the switch never removes it.
$copilotRemoval = $null
$copilotRemovedNote = $null
$leftoverCandidates = 0
if ($null -ne $copilotFile) {
    $copilotRel = $retiredCopilot.Path
    $copilotLoads = "GitHub documents that Copilot loads it on every request, beside AGENTS.md where Copilot reads that file too"
    $copilotOnly = "GitHub's documentation lists Copilot Chat on GitHub.com and in Visual Studio, JetBrains IDEs, Eclipse and Xcode, and Copilot code review in VS Code, Visual Studio, JetBrains IDEs and Xcode, as reading this file and not AGENTS.md"
    $copilotGenerated = "it opens with the line that the framework's copy of that file and the output of the retired /generate-copilot command opened with, or carries that command's comment"
    if ($copilotFile.Problem) {
        $instructionMessages.Add("CANT-VERIFY: $copilotRel $($copilotFile.Problem), so this update could not tell whether the framework wrote it and left it as it is. The framework stopped shipping that file in $($retiredCopilot.Version) and no longer generates or checks it, and ${copilotLoads}: whether to keep it current or delete it is your team's decision (docs/upgrade-checklist.md).")
    } elseif ($copilotFile.Kind -ceq 'team') {
        $instructionMessages.Add("NOTICE: kept ${copilotRel}: it is not a text a framework release shipped, does not open with the line the retired /generate-copilot command wrote and carries no comment of that command, so this update treats it as yours. The framework no longer generates or checks it, and $copilotLoads, so keep it current with AGENTS.md or delete it.")
    } elseif (-not $RemoveLeftovers -or $Reinstall) {
        $leftoverCandidates++
        $keptFrameworkText.Add('copilot')
        $copilotKnown = if ($copilotFile.Kind -ceq 'released') { 'its text, line endings aside, is one a framework release shipped' } else { "$copilotGenerated, so it may hold your team's edits" }
        # Whether the file goes is the team's call: an agent running the update is told to ask, not to decide. A preview
        # names the one run that removes it, so the question can be settled before the update is applied.
        $copilotAsk = "Whether it goes is your team's decision. If you are an AI agent running this update: ask the person you work for whether to remove it, do not decide for them, and do not pass -RemoveLeftovers unless they say yes; with nobody to ask, leave it and say so"
        $copilotHow = if ($Reinstall) { 'To remove it, commit this reinstall, then run a plain update with -RemoveLeftovers' } elseif ($WhatIf) { 'To remove it, run the update with -RemoveLeftovers instead of the plain one' } else { 'To remove it, commit this update, then run it again with -RemoveLeftovers' }
        $instructionMessages.Add("NOTICE: kept ${copilotRel}: $copilotKnown. The framework stopped shipping and refreshing that file in $($retiredCopilot.Version), and $copilotLoads, so rules in it may compete with the current ones; but $copilotOnly, so your team may still rely on it and an update removes it only with -RemoveLeftovers. $copilotAsk. $copilotHow (the last commit, or a copy saved under .claude/framework-update-backup/instruction-files/, keeps its content). To keep it, do nothing; to keep it for good, make it your own: replace its first line and any '$($retiredCopilot.Marker)' comment, and bring its rules in step with AGENTS.md; later updates then treat it as yours.")
    } else {
        $leftoverCandidates++
        $copilotKeep = $null
        try { $probe = [IO.File]::Open($copilotFile.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
        catch {
            $cause = $_.Exception
            while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
            $copilotKeep = "could not be opened for writing ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))"
        }
        $copilotWhere = $null; $copilotShort = $null
        if (-not $copilotKeep) {
            $heldIn = Get-HeadHeldCommit -Relative $copilotRel -Bytes $copilotFile.Bytes
            if ($heldIn) {
                [void]$headHeldSaves.Add($copilotRel)
                $copilotWhere = "the file before this update is $(Format-HeadHeld -Relative $copilotRel -Commit $heldIn)"
                $copilotShort = "original in commit $heldIn"
            } else {
                # A released text is saved as a generated copy is: the texts differ between releases, and a CRLF or BOM copy has bytes of its own.
                $backup = Find-UpdateBackup -Preferred '.claude/framework-update-backup/instruction-files/copilot-instructions.md' -Bytes $copilotFile.Bytes
                if ($backup.State -eq 'taken') {
                    $copilotKeep = "has nowhere to be saved before it is removed ($($backup.Relative) already holds other content; move that file out of .claude/framework-update-backup/, then run the update again)"
                } else {
                    if ($backup.State -eq 'free') {
                        [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
                        $updateBackups.Add([pscustomobject]@{ Source = $copilotFile.Path; Relative = $backup.Relative; SourceRelative = $copilotRel; Bytes = $copilotFile.Bytes })
                    }
                    $copilotWhere = "a copy of the file before this update $(if ($backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($backup.Relative)"
                    $copilotShort = "original in $($backup.Relative)"
                }
            }
        }
        if ($copilotKeep) {
            $known = if ($copilotFile.Kind -ceq 'released') { 'its text, line endings aside, is one a framework release shipped' } else { $copilotGenerated }
            $keptFrameworkText.Add('copilot')
            $instructionMessages.Add("CANT-VERIFY: $copilotRel $copilotKeep, so this update left it in place, although $known. The framework stopped shipping that file in $($retiredCopilot.Version), and $copilotLoads. Delete it by hand, or keep it current (docs/upgrade-checklist.md).")
        } else {
            [void](Assert-SafeTargetMutation -Relative $copilotRel)
            $copilotRemoval = [pscustomobject]@{ Relative = $copilotRel; Path = $copilotFile.Path }
            $copilotRemovedNote = $copilotShort
            $removedKnown = if ($copilotFile.Kind -ceq 'released') { 'its text, line endings aside, is one a framework release shipped' } else { "$copilotGenerated, whether or not it was edited since" }
            $instructionMessages.Add("NOTICE: removing ${copilotRel}: $removedKnown. -RemoveLeftovers was given, and the framework stopped shipping the file and retired /generate-copilot in $($retiredCopilot.Version), while $copilotLoads, so rules in it may compete with the current ones. $($copilotWhere.Substring(0, 1).ToUpperInvariant() + $copilotWhere.Substring(1)). ${copilotOnly}: if your team uses one of those, restore it. To keep a file there, restore it and run later updates without -RemoveLeftovers, or restore it and replace its first line and any '$($retiredCopilot.Marker)' comment: a file that is not a released text, does not open with the line that command wrote and has no such comment is never removed.")
        }
    }
}
# The switch said nothing else when there was nothing for it: say so, so a team can tell it was read. Not when the file could
# not be examined: the update could not tell, so "found nothing" would be untrue; its CANT-VERIFY line says so instead.
if ($updateMode -and -not $Reinstall -and $RemoveLeftovers -and $leftoverCandidates -eq 0 -and -not ($null -ne $copilotFile -and $copilotFile.Problem)) {
    $instructionMessages.Add("NOTICE: -RemoveLeftovers was given, but this update found nothing that only that switch removes (a .github/copilot-instructions.md that a framework release shipped, or that opens with the retired /generate-copilot command's line or carries its comment), so it removed nothing on its account.")
}
# The seeded team files read above that are still an earlier release's text: each gets this release's text at the same late
# step as the clean-up writes, after the last commit or a copy saved under seed-files/ holds the original, so a run that stops
# earlier leaves it. CRLF throughout stays CRLF; anything else gets the shipped bytes.
$seedReplacements = New-Object System.Collections.Generic.List[object]
foreach ($seed in $seedCandidates) {
    $seedRel = $seed.Relative
    $seedKnown = 'its text, line endings aside, is one an earlier framework release shipped there'
    $seedKeep = $seed.Keep
    $seedWhere = $null; $seedShort = $null
    if (-not $seedKeep) {
        $heldIn = $seed.Held
        if ($heldIn) {
            # -Reinstall's own lines name its commit; the 'recover from Git' line below is a plain update's.
            if (-not $Reinstall) { [void]$headHeldSaves.Add($seedRel) }
            $seedWhere = "The file before this $seedRun is $(Format-HeadHeld -Relative $seedRel -Commit $heldIn)"
            $seedShort = "original in commit $heldIn"
        } else {
            $backup = $seed.Backup
            if ($backup.State -eq 'free') {
                [void](Add-PlannedWrite -Relative $backup.Relative -ForceCreate)
                $updateBackups.Add([pscustomobject]@{ Source = $seed.Path; Relative = $backup.Relative; SourceRelative = $seedRel; Bytes = $seed.Bytes })
            }
            $seedWhere = "A copy of the file before this update $(if ($backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($backup.Relative)"
            $seedShort = "original in $($backup.Relative)"
        }
    }
    if ($seedKeep) {
        $keptFrameworkText.Add('cant')
        $seedAgain = if ($seedKeep -ceq $seedUnheld) { 'commit this run, then run the installer again without -Reinstall: a plain update saves a copy before it replaces the file' } else { 'run the update again once it can be written' }
        $instructionMessages.Add("CANT-VERIFY: $seedRel $seedKeep, so this $seedRun left it as it is, although $seedKnown. Replace it with this release's text by hand, or $seedAgain (docs/upgrade-checklist.md).")
        continue
    }
    $latin1 = [Text.Encoding]::GetEncoding(28591)
    $oldText = $latin1.GetString($seed.Bytes)
    $crlfThroughout = $oldText.Contains("`n") -and -not [regex]::IsMatch($oldText, '(?<!\r)\n')
    $newBytes = if ($crlfThroughout) { $latin1.GetBytes($latin1.GetString($seed.Shipped).Replace("`r`n", "`n").Replace("`n", "`r`n")) } else { $seed.Shipped }
    [void](Add-PlannedWrite -Relative $seedRel)
    $seedReplacements.Add([pscustomobject]@{ Relative = $seedRel; Path = $seed.Path; Bytes = $newBytes; Short = $seedShort })
    $instructionMessages.Add("NOTICE: replacing ${seedRel}: $seedKnown, so nothing in it is your team's; it gets this release's text. $seedWhere. To keep the old text, restore it and change any line: a file that differs from every released text is never replaced.")
}
# The seeded team files read above that hold old seed lines: each is written at the same late step, after the last commit or
# a copy saved under seed-files/ holds the original, with only those lines changed, its line endings and BOM kept.
# A line that names AGENTS.md as the file holding the instructions (needs-instructions-in-agents) is changed only when the
# section those lines point to is in AGENTS.md and not in CLAUDE.md once this run is done: the layout move above puts it there,
# or both of these hold: AGENTS.md as this run leaves it (the text this run writes, else the file on disk, else the release's
# text when this run creates it) has a '## Architecture Decisions' heading outside a code fence, and CLAUDE.md as this run
# leaves it has none: it is absent (whether or not this run creates the stub), or its text (the text this run writes, else
# the file on disk) has no such heading outside a code fence; a CLAUDE.md that cannot be read counts as having one. Otherwise
# the line stays and nothing is said about it; a later update rewrites it once the section has moved.
$instructionsInAgents = $null -ne $layoutMove
# What -Reinstall takes away of the two (above): one it moves to docs/pre-adoption/ or, the released stub, deletes is absent
# once this run is done, and AGENTS.md is then this release's text.
$reinstallTakes = @(@($reinstallArchivePlan | ForEach-Object { [string]$_.OriginalRelative }) + @($reinstallSweep | Where-Object { $_ -ceq 'CLAUDE.md' }))
if (-not $instructionsInAgents -and $seedLineCandidates.Count -gt 0) {
    $claudeHasSection = $false
    $claudeLaterText = $null
    $claudeWrite = @($instructionCleanups | Where-Object { $_.Relative -ceq 'CLAUDE.md' }) | Select-Object -First 1
    if ($claudeWrite) { $claudeLaterText = $claudeWrite.Text }
    elseif (-not $claudeRemoval -and $reinstallTakes -cnotcontains 'CLAUDE.md') {
        $claudeLater = Read-TeamInstructionFile -Relative 'CLAUDE.md'
        $claudeLaterText = $null
        if ($null -ne $claudeLater) {
            if ($claudeLater.Problem) { $claudeHasSection = $true } else { $claudeLaterText = $claudeLater.Text }
        }
    }
    if ($null -ne $claudeLaterText) {
        $claudeHasSection = @((Get-InstructionSections -Text $claudeLaterText).Sections | Where-Object { $_.Heading -ceq '## Architecture Decisions' }).Count -gt 0
    }
    if (-not $claudeHasSection) {
        $agentsLaterText = $null
        $agentsWrite = @($instructionCleanups | Where-Object { $_.Relative -ceq 'AGENTS.md' }) | Select-Object -First 1
        if ($agentsWrite) { $agentsLaterText = $agentsWrite.Text }
        elseif ($reinstallTakes -ccontains 'AGENTS.md') { $agentsLaterText = [Text.UTF8Encoding]::new($false).GetString([IO.File]::ReadAllBytes((Join-Path $src 'AGENTS.md'))).TrimStart([char]0xFEFF) }
        else {
            $agentsLater = Read-TeamInstructionFile -Relative 'AGENTS.md'
            if ($null -eq $agentsLater) {
                if ($createPlan.Contains('AGENTS.md')) { $agentsLaterText = [Text.UTF8Encoding]::new($false).GetString([IO.File]::ReadAllBytes((Join-Path $src 'AGENTS.md'))).TrimStart([char]0xFEFF) }
            } elseif (-not $agentsLater.Problem) { $agentsLaterText = $agentsLater.Text }
        }
        if ($null -ne $agentsLaterText) {
            $instructionsInAgents = @((Get-InstructionSections -Text $agentsLaterText).Sections | Where-Object { $_.Heading -ceq '## Architecture Decisions' }).Count -gt 0
        }
    }
}
$seedLineWrites = New-Object System.Collections.Generic.List[object]
foreach ($candidate in $seedLineCandidates) {
    $lineRel = $candidate.Relative
    if ($instructionsInAgents) { $candidate.Cleanup = $candidate.CleanupAll }
    $lineWhere = $null; $lineShort = $null
    if ($candidate.Cleanup.Changed -gt 0 -and -not $candidate.Keep) {
        if ($candidate.Held) {
            if (-not $Reinstall) { [void]$headHeldSaves.Add($lineRel) }
            $lineWhere = "the file before this $seedRun is $(Format-HeadHeld -Relative $lineRel -Commit $candidate.Held)"
            $lineShort = "original in commit $($candidate.Held)"
        } else {
            if ($candidate.Backup.State -eq 'free') {
                [void](Add-PlannedWrite -Relative $candidate.Backup.Relative -ForceCreate)
                $updateBackups.Add([pscustomobject]@{ Source = $candidate.Path; Relative = $candidate.Backup.Relative; SourceRelative = $lineRel; Bytes = $candidate.Bytes })
            }
            $lineWhere = "a copy of the file before this update $(if ($candidate.Backup.State -eq 'free') { 'goes to' } else { 'is already at' }) $($candidate.Backup.Relative)"
            $lineShort = "original in $($candidate.Backup.Relative)"
        }
        [void](Add-PlannedWrite -Relative $lineRel)
        $seedLineWrites.Add([pscustomobject]@{ Relative = $lineRel; Path = $candidate.Path; Text = $candidate.Cleanup.Text; HasBom = $candidate.HasBom; Changed = $candidate.Cleanup.Changed; Short = $lineShort })
    }
    foreach ($notice in (Get-SeedLineNotices -Relative $lineRel -Cleanup $candidate.Cleanup -Where $lineWhere)) {
        if ($notice.StartsWith('NOTICE: updating ', [StringComparison]::Ordinal) -and $candidate.Keep) {
            $keptFrameworkText.Add('cant')
            $lineAgain = if ($candidate.Keep -ceq $seedUnheld) { 'commit this run, then run the installer again without -Reinstall: a plain update saves a copy before it changes the file' } else { 'run the update again once it can be written' }
            $instructionMessages.Add("CANT-VERIFY: $lineRel $($candidate.Keep), so this $seedRun left it as it is, although $($candidate.Cleanup.Changed) of its lines $(if ($candidate.Cleanup.Changed -eq 1) { 'is' } else { 'are' }) byte for byte a line an earlier framework release shipped there that this release words otherwise ($($candidate.Cleanup.About -join '; ')). Reword $(if ($candidate.Cleanup.Changed -eq 1) { 'it' } else { 'them' }) by hand, or $lineAgain (docs/upgrade-checklist.md).")
            continue
        }
        if ($notice.StartsWith('NOTICE: kept old template text ', [StringComparison]::Ordinal)) { foreach ($hung in $candidate.Cleanup.HungKept) { $keptFrameworkText.Add('hung') } }
        $instructionMessages.Add($notice)
    }
}
# A file the scan above reads that still names CLAUDE.md once this run is done, when no CLAUDE.md is left then: the framework
# retired its CLAUDE.md, and a team's edited copy of an old seed is never rewritten (docs/ARCHITECTURE.md up to 0.96.1 named it
# on 10 to 15 lines), so each such file is named, as a retired path is, on every update until the mentions go. A file is read
# as this run leaves it (the text this run writes, else what the scan read). CLAUDE.md is left when this run neither removes nor
# moves it and it is on disk, or when the layout move writes it. LEARNINGS.md and docs/architecture-decisions.md are append-only
# history and are not named, nor is a retired copilot file the framework shipped or generated: its own NOTICE covers it. A mention
# is the name not followed by a file-name character, so Markdown around it counts, either bare or after './', a root '/' (not a
# '**/' glob) or exactly as many '../' as the file's own folder depth, so a link to another folder's CLAUDE.md is not one.
if ($updateMode -and $null -ne $retiredClaude -and (Compare-ReleaseVersion -Left $retiredClaude.Version -Right $incomingVersion) -le 0) {
    $claudeLeft = if ($layoutMove) { [bool]$bridgeBlocked } elseif ($claudeRemoval -or $reinstallTakes -ccontains 'CLAUDE.md') { $false } else { $null -ne (Get-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative 'CLAUDE.md') -ErrorAction SilentlyContinue) }
    if (-not $claudeLeft) {
        foreach ($relative in @($claudeMentionTexts.Keys | Where-Object { $_ -cnotin @('LEARNINGS.md', 'docs/architecture-decisions.md') } | Sort-Object)) {
            $mentionWrite = @($seedLineWrites | Where-Object { $_.Relative -ceq $relative }) | Select-Object -First 1
            $mentionText = if ($mentionWrite) { $mentionWrite.Text } else { $claudeMentionTexts[$relative] }
            $mentionUp = if ($relative.Contains('/')) { '|' + ('\.\./' * ($relative.Split('/').Count - 1)) } else { '' }
            if (($mentionText -replace '\\', '/') -notmatch "(?i)(?<![A-Za-z0-9_./-])(?:\./|(?<!\*)/$mentionUp)?CLAUDE\.md(?![A-Za-z0-9_-]|\.[A-Za-z0-9])") { continue }
            if ($null -ne $retiredCopilot -and $relative -ceq $retiredCopilot.Path -and
                (Get-RetiredCopilotKind -Bytes ([Text.UTF8Encoding]::new($false).GetBytes($mentionText)) -Text $mentionText -Retired $retiredCopilot) -cne 'team') { continue }
            $mentionOld = if ($relative -ceq 'docs/ARCHITECTURE.md') { ' If this file is the description of the framework that a release up to 0.96.1 created here, docs/reference.md and docs/playbook.md now hold it: describe your own system here instead, or delete the file.' } else { '' }
            $instructionMessages.Add("MIGRATION: protected consumer carrier '$relative' names CLAUDE.md, which this repository does not have once this update is done: framework release $($retiredClaude.Version) retired it, and AGENTS.md is the one instruction file. This update did not change those mentions; replace each mention with AGENTS.md, or remove the sentence. Leave a dated history entry, or a mention that deliberately names Claude Code's own CLAUDE.md files, as it is.$mentionOld")
        }
    }
}
# What the retired scripts/sync-agent-files (0.76.0 to 0.81.0) left: it replaced .github/skills with a plain copy of
# .claude/skills, byte for byte. A plain update (never a first install or -Reinstall) removes a file there that is byte for byte
# the file at the same path under .claude/skills now, once the last commit or a copy saved under github-skills/ holds it, at the
# same late step as the copilot file; the empty-folder step then takes the folders it empties. Any other file there (edited, with
# no counterpart, a link, a copy that cannot be opened for writing) stays, byte for byte, and is named once:
# scripts/docs-sync-check.ps1 fails while .github/skills holds a file. A path the retirement ledger names is its own (deleted
# unmodified, or named above), and nothing below a link is read: a .github/skills that is a link, or lies below one, is named
# in one constant sentence (a .github that is itself a link stops the update earlier, so the path would name nothing new).
$githubSkillRemovals = New-Object System.Collections.Generic.List[object]
$githubSkillsKept = New-Object System.Collections.Generic.List[string]
if ($updateMode -and -not $Reinstall) {
    $githubSkillsPath = Get-ContainedTargetPath -Relative '.github/skills'
    $githubSkillsRoot = Get-Item -Force -LiteralPath $githubSkillsPath -ErrorAction SilentlyContinue
    $githubSkillsLink = if ($null -ne $githubSkillsRoot) { Get-ReparsePointAncestor -Path $githubSkillsPath } else { $null }
    if ($githubSkillsLink) {
        # A link is neither read nor followed: what it points to may be outside the repository, or another tree's own skills.
        $keptFrameworkText.Add('githublink')
        $instructionMessages.Add("NOTICE: kept .github/skills as it is: it is a symbolic link or a junction, or lies below one, and this update did not read it or follow it, so it did not check it for copies the retired scripts/sync-agent-files wrote. scripts/docs-sync-check.ps1 fails while .github/skills is there: move any skill your team still uses from behind it under .claude/skills/, where Claude Code and GitHub Copilot both read skills, then remove the link.")
    } elseif ($null -ne $githubSkillsRoot -and $githubSkillsRoot.PSIsContainer) {
        $githubSkillsUnwritable = New-Object System.Collections.Generic.List[string]
        $githubSkillsQueue = New-Object System.Collections.Generic.Queue[object]
        $githubSkillsQueue.Enqueue([pscustomobject]@{ Path = $githubSkillsPath; Depth = 0 })
        $githubSkillsCant = $null
        while ($githubSkillsQueue.Count -gt 0) {
            $current = $githubSkillsQueue.Dequeue()
            try { $children = @(Get-ChildItem -Force -LiteralPath $current.Path -ErrorAction Stop) } catch { $githubSkillsCant = 'a folder under it could not be listed'; continue }
            foreach ($child in @($children | Sort-Object Name)) {
                $childRelative = $child.FullName.Substring($tgt.Length).TrimStart('\', '/') -replace '\\', '/'
                if ($retirementLedger.ContainsKey($childRelative) -or $deletePlan.Contains($childRelative)) { continue }
                if (-not (Test-IsLinkEntry $child) -and $child.PSIsContainer) {
                    if ($current.Depth -lt 8) { $githubSkillsQueue.Enqueue([pscustomobject]@{ Path = $child.FullName; Depth = $current.Depth + 1 }) } else { $githubSkillsCant = 'it nests folders deeper than this update reads' }
                    continue
                }
                $mirrorOf = '.claude/skills/' + $childRelative.Substring('.github/skills/'.Length)
                $mirrorBytes = $null; $childBytes = $null
                if (-not (Test-IsLinkEntry $child) -and [string]$child.LinkType -ne 'HardLink' -and $child.Length -le 2097152) {
                    $mirrorPath = Get-ContainedTargetPath -Relative $mirrorOf
                    $mirrorEntry = Get-Item -Force -LiteralPath $mirrorPath -ErrorAction SilentlyContinue
                    if ($null -ne $mirrorEntry -and -not $mirrorEntry.PSIsContainer -and -not (Test-IsLinkEntry $mirrorEntry) -and -not (Get-ReparsePointAncestor -Path $mirrorPath) -and $mirrorEntry.Length -eq $child.Length) {
                        try { $childBytes = [IO.File]::ReadAllBytes($child.FullName); $mirrorBytes = [IO.File]::ReadAllBytes($mirrorPath) } catch { $childBytes = $null; $mirrorBytes = $null }
                    }
                }
                if ($null -eq $childBytes -or $null -eq $mirrorBytes -or [Convert]::ToBase64String($childBytes) -cne [Convert]::ToBase64String($mirrorBytes)) { $githubSkillsKept.Add($childRelative); continue }
                # The same probe as the copilot file and the seed-line files: a copy that cannot be opened for writing stays.
                try { $probe = [IO.File]::Open($child.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read); $probe.Dispose() }
                catch {
                    $cause = $_.Exception
                    while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
                    $githubSkillsUnwritable.Add("$childRelative ($(if ($cause -is [UnauthorizedAccessException]) { 'it is read-only, or this account may not write it' } else { 'another program may hold it open' }))")
                    continue
                }
                $mirrorHeld = Get-HeadHeldCommit -Relative $childRelative -Bytes $childBytes
                $mirrorBackup = $null
                if (-not $mirrorHeld) {
                    $mirrorBackup = Find-UpdateBackup -Preferred ".claude/framework-update-backup/github-skills/$(ConvertTo-SavedRelative -Relative $childRelative.Substring('.github/skills/'.Length))" -Bytes $childBytes
                    if ($mirrorBackup.State -eq 'taken') { $githubSkillsKept.Add($childRelative); continue }
                    if ($mirrorBackup.State -eq 'free') {
                        [void](Add-PlannedWrite -Relative $mirrorBackup.Relative -ForceCreate)
                        $updateBackups.Add([pscustomobject]@{ Source = $child.FullName; Relative = $mirrorBackup.Relative; SourceRelative = $childRelative; Bytes = $childBytes })
                    }
                } else { [void]$headHeldSaves.Add($childRelative) }
                [void](Assert-SafeTargetMutation -Relative $childRelative)
                $githubSkillRemovals.Add([pscustomobject]@{ Relative = $childRelative; Path = $child.FullName; Short = $(if ($mirrorHeld) { "original in commit $mirrorHeld" } else { "original in $($mirrorBackup.Relative)" }) })
            }
        }
        if ($githubSkillRemovals.Count -gt 0) {
            $one = $githubSkillRemovals.Count -eq 1
            $saved = @($githubSkillRemovals | ForEach-Object { "$($_.Relative) ($($_.Short))" })
            $instructionMessages.Add("NOTICE: removing $(if ($one) { 'a copy' } else { "$($githubSkillRemovals.Count) copies" }) under .github/skills/ that the retired scripts/sync-agent-files wrote: $(if ($one) { 'it is' } else { 'each is' }) byte for byte the file at the same path under .claude/skills/, where your skill stays: $(Join-Names $saved). scripts/docs-sync-check.ps1 fails while .github/skills holds a file.")
        }
        if ($githubSkillsKept.Count -gt 0 -or $githubSkillsUnwritable.Count -gt 0 -or $githubSkillsCant) {
            foreach ($kept in $githubSkillsKept) { $keptFrameworkText.Add('github') }
            foreach ($kept in $githubSkillsUnwritable) { $keptFrameworkText.Add('githubro') }
            if ($githubSkillsCant) { $keptFrameworkText.Add('githubcant') }
            $parts = @()
            if ($githubSkillsKept.Count -gt 0) {
                $one = $githubSkillsKept.Count -eq 1
                $parts += "$(Join-Names @($githubSkillsKept)) $(if ($one) { 'is' } else { 'are' }) not byte for byte the file at the same path under .claude/skills/ (edited since the retired scripts/sync-agent-files copied it, with no such file, a link, or with no copy saved first), so this update kept $(if ($one) { 'it' } else { 'them' }) as $(if ($one) { 'it is' } else { 'they are' })"
            }
            if ($githubSkillsUnwritable.Count -gt 0) {
                $one = $githubSkillsUnwritable.Count -eq 1
                $parts += "$(Join-Names @($githubSkillsUnwritable)) $(if ($one) { 'is' } else { 'are each' }) byte for byte the file at the same path under .claude/skills/ but could not be opened for writing (the reason in the brackets), so this update kept $(if ($one) { 'it' } else { 'them' }) as $(if ($one) { 'it is' } else { 'they are' })"
            }
            if ($githubSkillsCant) { $parts += "this update did not read all of .github/skills ($githubSkillsCant)" }
            $instructionMessages.Add("NOTICE: kept files under .github/skills/: $($parts -join '; and '). scripts/docs-sync-check.ps1 fails while .github/skills holds a file: move what your team still uses under .claude/skills/, where Claude Code and GitHub Copilot both read skills, or delete it.")
        }
    }
}

# .claude/settings.json holds the framework's hook registrations beside the team's own top-level keys (permissions, model,
# statusLine, ...), env variables and hook entries. An update writes the release's file over it, so each key the release does
# not define, each env variable it does not set and each hook entry no release registered is read from the team's pre-update
# file and spliced back into the refreshed one as the team wrote it. Values are carried as text, never
# serialized again: Windows PowerShell 5.1's ConvertTo-Json rewrites escapes and numbers, collapses a one-element array and
# cuts nesting at -Depth. The reader below is strict (the grammar framework-doctor.ps1 applies: no comment, no trailing comma,
# no empty key, no duplicate key, nesting of 32 or less), so both hosts read a file the same way.
# Scanned by hand, not with Regex.Match(text, startat), which PowerShell 7 runs in time proportional to the whole text.
$script:SjStop = [char[]](@(0..31) + @(34, 92))
# Every top-level key any release has shipped; a release that adds one appends it here. One of them is never the team's own.
$script:SjEverShipped = @('_comment', 'env', 'defaultShell', 'hooks')
# Every env variable any release has shipped, and every hook command, exactly as written, that any release's settings.json or its
# Windows PowerShell 5.1 variant registered, the retired Bash ones included. A hook entry running one of these commands is the
# framework's and gives way to this release's set; any other entry is the team's own and is carried. Never matched by a
# .claude/hooks/ path, where teams keep scripts of their own. A release that ships a new one appends it here; a test pins both
# lists to every settings file in the repository's history.
$script:SjEverShippedEnv = @('CLAUDE_CODE_USE_POWERSHELL_TOOL')
$script:SjEverShippedCommands = @(
    'bash -c ''FILE="$CLAUDE_FILE_PATH"; if [[ "$FILE" == *.cs ]] && [[ "$FILE" != *.spec.cs ]] && [[ "$FILE" != *Test*.cs ]]; then PROJ=$(find . -name "*.csproj" -path "$(dirname "$FILE")/*" | head -1); if [ -n "$PROJ" ]; then dotnet build "$PROJ" --no-restore --verbosity quiet 2>&1 | tail -20; else dotnet build --no-restore --verbosity quiet 2>&1 | tail -20; fi; fi''',
    'bash -c ''FILE="$CLAUDE_FILE_PATH"; if [[ "$FILE" == *Test*.cs ]] || [[ "$FILE" == *Tests*.cs ]]; then PROJ=$(find . -name "*.csproj" -path "$(dirname "$FILE")/*" | head -1); if [ -n "$PROJ" ]; then dotnet test "$PROJ" --no-build --verbosity quiet 2>&1 | tail -20; fi; fi''',
    'bash -c ''if [[ "$CLAUDE_FILE_PATH" == *.cs ]]; then dotnet build --no-restore --verbosity quiet 2>&1 | tail -20; fi''',
    'bash -c ''if [[ "$CLAUDE_FILE_PATH" == *.cs ]]; then dotnet build --verbosity quiet 2>&1 | tail -20; fi''',
    'bash -c ''if [[ "$CLAUDE_FILE_PATH" == *.ts && "$CLAUDE_FILE_PATH" == */src/* ]]; then npx tsc --noEmit --incremental --tsBuildInfoFile .claude-tsbuildinfo 2>&1 | tail -20; fi''',
    'bash -c ''if [[ "$CLAUDE_FILE_PATH" == *.ts ]]; then npx tsc --noEmit 2>&1 | tail -20; fi''',
    'bash .claude/hooks/audit-trail.sh',
    'bash .claude/hooks/boy-scout-check.sh',
    'bash .claude/hooks/guard.sh',
    'bash .claude/hooks/post-write.sh',
    'bash .claude/hooks/route-prompt.sh',
    'bash .claude/hooks/session-start.sh',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/audit-trail.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/boy-scout-check.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1 ; if ($null -eq $LASTEXITCODE) { exit 2 } ; exit $LASTEXITCODE',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1 ; exit $LASTEXITCODE',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/route-prompt.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/session-start.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/audit-trail.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/boy-scout-check.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1 ; if ($null -eq $LASTEXITCODE) { exit 2 } ; exit $LASTEXITCODE',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1 ; exit $LASTEXITCODE',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/route-prompt.ps1',
    'if ($env:CLAUDE_PROJECT_DIR) { Set-Location -LiteralPath $env:CLAUDE_PROJECT_DIR } ; pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/session-start.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/audit-trail.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/boy-scout-check.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1 ; exit $LASTEXITCODE',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1 ; exit $LASTEXITCODE',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/route-prompt.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/session-start.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\audit-trail.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\boy-scout-check.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\guard.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\post-write.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\route-prompt.ps1',
    'powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\session-start.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/audit-trail.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/boy-scout-check.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1 ; exit $LASTEXITCODE',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/post-write.ps1 ; exit $LASTEXITCODE',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/route-prompt.ps1',
    'pwsh -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/session-start.ps1'
)
$script:SjFrameworkCommands = New-Object 'System.Collections.Generic.HashSet[string]' ([string[]]$script:SjEverShippedCommands, [StringComparer]::Ordinal)
# What each release shipped as a whole, to tell a team's edit of the framework's hook entries from an earlier release's entries.
# SjShippedEntries: every hook entry a release's settings.json or settings.windows.json registered, as "<digest> <event>
# <matcher>": the first 16 hex digits of Get-SjEntryDigest, and the group's matcher as written ('-' for none). SjReleaseSets:
# "<template> <file> <version> <digests...>", the entries that file held from that release on, until the next row for the
# same template and file ('-': no such file from then on). A release whose file changes appends a row; a test pins both
# tables to every release tag and to this tree's dists, under the version CHANGELOG.md opens as Unreleased.
$script:SjShippedEntries = @(
    '015c0cd6cff83a64 PostToolUse "Write|Edit"',
    '039d63f87e680532 SessionStart -',
    '0663eae743f71d77 PostToolUse "Write|Edit"',
    '0a208326c8dd4035 PreToolUse "Write|Edit"',
    '0ba8268c9d0dc8aa UserPromptSubmit -',
    '170f7dbf0a3e6a3c Stop -',
    '18fbc7f76473fa1a PreToolUse "Write|Edit"',
    '1bdea78a129dd654 PostToolUse "Write|Edit"',
    '23d75527dcae5acb Stop -',
    '2539549deca8e711 UserPromptSubmit -',
    '2ce1f84d6cfba322 PostToolUse "Write|Edit"',
    '2f5543a82c344d58 UserPromptSubmit -',
    '3329de4b31996c5b PreToolUse "Write|Edit|NotebookEdit"',
    '342a5bbc46bd5363 PreToolUse "Write|Edit"',
    '3744c7329ba1289a Stop -',
    '43abd104e85ecb65 SessionStart -',
    '4eb7363c257d0239 Stop -',
    '52277ce3808f1b90 PreToolUse "Write|Edit"',
    '59d84e979d9ccb4e PreToolUse "Write|Edit"',
    '5cc61885ab21586f SessionStart -',
    '5f08c29e2de3b0d9 PostToolUse "Write|Edit"',
    '62498ef8d0313edf PostToolUse "Write|Edit"',
    '6be8787ea6b64de8 PostToolUse "Write|Edit"',
    '6f011c1c61ce6ebc SessionStart -',
    '723deed29e4f030e PreToolUse "Write|Edit|NotebookEdit"',
    '76c7a353e8020ce8 PostToolUse "Write|Edit"',
    '8075d60d682f0881 PostToolUse "Write|Edit"',
    '83a732f8fce9a547 PreToolUse "Write|Edit"',
    '87350cd41b80466e PostToolUse "Write|Edit"',
    '8feaf984a10b10d8 SessionStart -',
    '9345371f482bf400 PreToolUse "Write|Edit|NotebookEdit"',
    '9506aaf82896232b PreToolUse "Write|Edit"',
    '9640037ce619828d PostToolUse "Write|Edit"',
    'a4de4811057375a0 PreToolUse "Write|Edit"',
    'a6ee8b6ec96671f9 PostToolUse "Write|Edit"',
    'a7dfcda81066e4e2 PostToolUse "Write|Edit"',
    'ace829e76898b43d SessionStart -',
    'aef36139c1b89db8 PostToolUse "Write|Edit"',
    'b62804297c817d74 PostToolUse "Write|Edit"',
    'c894fc7b333aba7d UserPromptSubmit -',
    'da738c73baa4269d UserPromptSubmit -',
    'db85e4472dd92728 PostToolUse "Write|Edit"',
    'f13d3d1dc92eb6a9 UserPromptSubmit -',
    'f42d08e4f31d001b SessionStart -',
    'f6c48010f2403810 Stop -',
    'f7a57768b6ffa497 UserPromptSubmit -',
    'f925861a7a94f888 Stop -',
    'fb98f0662f619b01 Stop -',
    'fe0064c7fdbfff10 PostToolUse "Write|Edit"',
    'ffaf9b3c9bdc6db1 PostToolUse "Write|Edit"'
)
$script:SjReleaseSets = @(
    'dotnet settings.json 0.26.0 0ba8268c9d0dc8aa 43abd104e85ecb65 52277ce3808f1b90 76c7a353e8020ce8 a7dfcda81066e4e2 f925861a7a94f888',
    'dotnet settings.json 0.83.0 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e 9640037ce619828d aef36139c1b89db8 f42d08e4f31d001b',
    'dotnet settings.json 0.87.0 1bdea78a129dd654 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e aef36139c1b89db8 f42d08e4f31d001b',
    'dotnet settings.json 0.89.0 23d75527dcae5acb 2539549deca8e711 8075d60d682f0881 9506aaf82896232b aef36139c1b89db8 f42d08e4f31d001b',
    'dotnet settings.json 0.98.2 342a5bbc46bd5363 4eb7363c257d0239 a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'dotnet settings.json 0.98.4 4eb7363c257d0239 723deed29e4f030e a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'dotnet settings.json 0.99.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fb98f0662f619b01 fe0064c7fdbfff10',
    'dotnet settings.json 1.1.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fe0064c7fdbfff10',
    'dotnet settings.windows.json 0.26.0 170f7dbf0a3e6a3c 2ce1f84d6cfba322 5f08c29e2de3b0d9 8feaf984a10b10d8 a4de4811057375a0 f13d3d1dc92eb6a9',
    'dotnet settings.windows.json 0.83.0 015c0cd6cff83a64 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 da738c73baa4269d f6c48010f2403810',
    'dotnet settings.windows.json 0.87.0 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 87350cd41b80466e da738c73baa4269d f6c48010f2403810',
    'dotnet settings.windows.json 0.89.0 039d63f87e680532 0a208326c8dd4035 62498ef8d0313edf da738c73baa4269d f6c48010f2403810 ffaf9b3c9bdc6db1',
    'dotnet settings.windows.json 0.98.2 0663eae743f71d77 18fbc7f76473fa1a 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8',
    'dotnet settings.windows.json 0.98.4 0663eae743f71d77 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8 9345371f482bf400',
    'dotnet settings.windows.json 0.99.0 -',
    'angular settings.json 0.26.0 0ba8268c9d0dc8aa 43abd104e85ecb65 52277ce3808f1b90 76c7a353e8020ce8 a7dfcda81066e4e2 f925861a7a94f888',
    'angular settings.json 0.83.0 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e 9640037ce619828d aef36139c1b89db8 f42d08e4f31d001b',
    'angular settings.json 0.87.0 1bdea78a129dd654 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e aef36139c1b89db8 f42d08e4f31d001b',
    'angular settings.json 0.89.0 23d75527dcae5acb 2539549deca8e711 8075d60d682f0881 9506aaf82896232b aef36139c1b89db8 f42d08e4f31d001b',
    'angular settings.json 0.98.2 342a5bbc46bd5363 4eb7363c257d0239 a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'angular settings.json 0.98.4 4eb7363c257d0239 723deed29e4f030e a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'angular settings.json 0.99.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fb98f0662f619b01 fe0064c7fdbfff10',
    'angular settings.json 1.1.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fe0064c7fdbfff10',
    'angular settings.windows.json 0.26.0 170f7dbf0a3e6a3c 2ce1f84d6cfba322 5f08c29e2de3b0d9 8feaf984a10b10d8 a4de4811057375a0 f13d3d1dc92eb6a9',
    'angular settings.windows.json 0.83.0 015c0cd6cff83a64 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 da738c73baa4269d f6c48010f2403810',
    'angular settings.windows.json 0.87.0 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 87350cd41b80466e da738c73baa4269d f6c48010f2403810',
    'angular settings.windows.json 0.89.0 039d63f87e680532 0a208326c8dd4035 62498ef8d0313edf da738c73baa4269d f6c48010f2403810 ffaf9b3c9bdc6db1',
    'angular settings.windows.json 0.98.2 0663eae743f71d77 18fbc7f76473fa1a 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8',
    'angular settings.windows.json 0.98.4 0663eae743f71d77 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8 9345371f482bf400',
    'angular settings.windows.json 0.99.0 -',
    'monorepo settings.json 0.26.0 0ba8268c9d0dc8aa 43abd104e85ecb65 52277ce3808f1b90 76c7a353e8020ce8 a7dfcda81066e4e2 f925861a7a94f888',
    'monorepo settings.json 0.83.0 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e 9640037ce619828d aef36139c1b89db8 f42d08e4f31d001b',
    'monorepo settings.json 0.87.0 1bdea78a129dd654 23d75527dcae5acb 2539549deca8e711 59d84e979d9ccb4e aef36139c1b89db8 f42d08e4f31d001b',
    'monorepo settings.json 0.89.0 23d75527dcae5acb 2539549deca8e711 8075d60d682f0881 9506aaf82896232b aef36139c1b89db8 f42d08e4f31d001b',
    'monorepo settings.json 0.98.2 342a5bbc46bd5363 4eb7363c257d0239 a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'monorepo settings.json 0.98.4 4eb7363c257d0239 723deed29e4f030e a6ee8b6ec96671f9 ace829e76898b43d c894fc7b333aba7d db85e4472dd92728',
    'monorepo settings.json 0.99.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fb98f0662f619b01 fe0064c7fdbfff10',
    'monorepo settings.json 1.1.0 3329de4b31996c5b 6f011c1c61ce6ebc b62804297c817d74 f7a57768b6ffa497 fe0064c7fdbfff10',
    'monorepo settings.windows.json 0.26.0 170f7dbf0a3e6a3c 2ce1f84d6cfba322 5f08c29e2de3b0d9 8feaf984a10b10d8 a4de4811057375a0 f13d3d1dc92eb6a9',
    'monorepo settings.windows.json 0.83.0 015c0cd6cff83a64 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 da738c73baa4269d f6c48010f2403810',
    'monorepo settings.windows.json 0.87.0 039d63f87e680532 62498ef8d0313edf 83a732f8fce9a547 87350cd41b80466e da738c73baa4269d f6c48010f2403810',
    'monorepo settings.windows.json 0.89.0 039d63f87e680532 0a208326c8dd4035 62498ef8d0313edf da738c73baa4269d f6c48010f2403810 ffaf9b3c9bdc6db1',
    'monorepo settings.windows.json 0.98.2 0663eae743f71d77 18fbc7f76473fa1a 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8',
    'monorepo settings.windows.json 0.98.4 0663eae743f71d77 2f5543a82c344d58 3744c7329ba1289a 5cc61885ab21586f 6be8787ea6b64de8 9345371f482bf400',
    'monorepo settings.windows.json 0.99.0 -'
)
function Skip-SjSpace {
    $t = $script:SjText; $p = $script:SjPos; $n = $t.Length
    while ($p -lt $n) { $c = $t[$p]; if ($c -ceq ' ' -or $c -ceq "`n" -or $c -ceq "`r" -or $c -ceq "`t") { $p++ } else { break } }
    $script:SjPos = $p
}
# The end of the string that starts at SjPos, or -1 when it is not closed or holds a control character or a bad escape.
function Find-SjStringEnd {
    $t = $script:SjText; $n = $t.Length; $p = $script:SjPos + 1
    while ($true) {
        $j = $t.IndexOfAny($script:SjStop, $p)
        if ($j -lt 0) { return -1 }
        if ($t[$j] -ceq '"') { return $j + 1 }
        if ($t[$j] -cne '\' -or $j + 1 -ge $n) { return -1 }
        $e = $t[$j + 1]
        if ($e -ceq 'u') {
            if ($j + 6 -gt $n -or $t.Substring($j + 2, 4) -cnotmatch '\A[0-9A-Fa-f]{4}\z') { return -1 }
            $p = $j + 6
        } elseif ('"\/bfnrt'.IndexOf($e) -ge 0) { $p = $j + 2 } else { return -1 }
    }
}
# The end of the number or literal that starts at SjPos, or -1.
function Find-SjScalarEnd {
    $t = $script:SjText; $n = $t.Length; $p = $script:SjPos
    foreach ($word in 'true', 'false', 'null') {
        if ($p + $word.Length -le $n -and $t.Substring($p, $word.Length) -ceq $word) { return $p + $word.Length }
    }
    $q = $p
    while ($q -lt $n -and '0123456789+-.eE'.IndexOf($t[$q]) -ge 0) { $q++ }
    if ($q -gt $p -and $t.Substring($p, $q - $p) -cmatch '\A-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?\z') { return $q }
    return -1
}
function ConvertFrom-SjKey {
    param([string]$Token)
    $inner = $Token.Substring(1, $Token.Length - 2)
    if ($inner.IndexOf('\') -lt 0) { return $inner }
    return [regex]::Replace($inner, '\\(?:u([0-9A-Fa-f]{4})|(.))', [Text.RegularExpressions.MatchEvaluator]{
        param($m)
        if ($m.Groups[1].Success) { return [string][char][Convert]::ToInt32($m.Groups[1].Value, 16) }
        $c = $m.Groups[2].Value
        if ($c -ceq 'b') { return "`b" } elseif ($c -ceq 'f') { return "`f" } elseif ($c -ceq 'n') { return "`n" } elseif ($c -ceq 'r') { return "`r" } elseif ($c -ceq 't') { return "`t" }
        return $c
    })
}
function Read-SjValue {
    param([int]$Depth)
    $t = $script:SjText; $p = $script:SjPos
    if ($p -ge $t.Length) { $script:SjWhy = 'the text ends where a value should be'; return $false }
    $c = $t[$p]
    if ($c -ceq '{' -or $c -ceq '[') {
        if ($Depth -ge 32) { $script:SjWhy = 'it is nested more than 32 deep'; return $false }
        if ($c -ceq '{') { return (Read-SjObject -Depth ($Depth + 1)) }
        return (Read-SjArray -Depth ($Depth + 1))
    }
    $end = if ($c -ceq '"') { Find-SjStringEnd } else { Find-SjScalarEnd }
    if ($end -lt 0) {
        $script:SjWhy = if ($c -ceq '"') { "the string at character $p is not closed, or holds a control character or a bad escape" } else { "the text at character $p is not a JSON value" }
        return $false
    }
    $script:SjPos = $end
    return $true
}
function Read-SjArray {
    param([int]$Depth)
    $t = $script:SjText
    $script:SjPos++
    $found = New-Object System.Collections.Generic.List[object]
    Skip-SjSpace
    if ($script:SjPos -lt $t.Length -and $t[$script:SjPos] -ceq ']') { $script:SjPos++; $script:SjLastElements = $found; return $true }
    while ($true) {
        Skip-SjSpace
        $valueStart = $script:SjPos
        if (-not (Read-SjValue -Depth $Depth)) { return $false }
        $found.Add([pscustomobject]@{ Start = $valueStart; End = $script:SjPos })
        Skip-SjSpace
        if ($script:SjPos -ge $t.Length) { $script:SjWhy = 'the text ends inside an array'; return $false }
        $c = $t[$script:SjPos]; $script:SjPos++
        if ($c -ceq ']') { $script:SjLastElements = $found; return $true }
        if ($c -cne ',') { $script:SjWhy = "an array element at character $($script:SjPos - 1) is not followed by a comma or a closing bracket"; return $false }
    }
}
function Read-SjObject {
    param([int]$Depth)
    $t = $script:SjText
    $script:SjPos++
    # Case-only twins are refused at the top level only (framework-doctor.ps1 reads the file with a parser that refuses them
    # anywhere); a carried value that holds some is refused by the host's own parse of the result, so both hosts decline it.
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ($(if ($Depth -eq 1 -and $script:SjFoldTop) { [StringComparer]::OrdinalIgnoreCase } else { [StringComparer]::Ordinal }))
    $found = New-Object System.Collections.Generic.List[object]
    Skip-SjSpace
    if ($script:SjPos -lt $t.Length -and $t[$script:SjPos] -ceq '}') { $script:SjPos++; $script:SjLastMembers = $found; return $true }
    while ($true) {
        Skip-SjSpace
        $keyStart = $script:SjPos
        $keyEnd = if ($keyStart -lt $t.Length -and $t[$keyStart] -ceq '"') { Find-SjStringEnd } else { -1 }
        if ($keyEnd -lt 0) { $script:SjWhy = "the text at character $keyStart is not a string key"; return $false }
        $keyToken = $t.Substring($keyStart, $keyEnd - $keyStart)
        $script:SjPos = $keyEnd
        $key = ConvertFrom-SjKey -Token $keyToken
        if ($key.Length -eq 0) { $script:SjWhy = 'an object has an empty key'; return $false }
        if (-not $seen.Add($key)) { $script:SjWhy = "an object holds the key '$key' twice, or twice in different case"; return $false }
        Skip-SjSpace
        if ($script:SjPos -ge $t.Length -or $t[$script:SjPos] -cne ':') { $script:SjWhy = "the key '$key' is not followed by a colon"; return $false }
        $script:SjPos++
        Skip-SjSpace
        $valueStart = $script:SjPos
        if (-not (Read-SjValue -Depth $Depth)) { return $false }
        $found.Add([pscustomobject]@{ Key = $key; KeyToken = $keyToken; KeyStart = $keyStart; Start = $valueStart; End = $script:SjPos })
        Skip-SjSpace
        if ($script:SjPos -ge $t.Length) { $script:SjWhy = 'the text ends inside an object'; return $false }
        $c = $t[$script:SjPos]; $script:SjPos++
        if ($c -ceq '}') { break }
        if ($c -cne ',') { $script:SjWhy = "the value of '$key' is not followed by a comma or a closing brace"; return $false }
    }
    $script:SjLastMembers = $found
    return $true
}
# Reads one JSON object. The result holds each top-level member's key and where its value starts and ends in .Text.
function Read-SettingsJson {
    param([AllowEmptyString()][string]$Text, [bool]$FoldTop = $true)
    $script:SjText = $Text; $script:SjPos = 0; $script:SjWhy = $null; $script:SjLastMembers = $null; $script:SjFoldTop = $FoldTop
    $ok = $false
    Skip-SjSpace
    if ($script:SjPos -ge $Text.Length) { $script:SjWhy = 'the file is empty' }
    elseif ($Text[$script:SjPos] -cne '{') { $script:SjWhy = 'the top level is not an object' }
    elseif (Read-SjObject -Depth 1) {
        Skip-SjSpace
        if ($script:SjPos -eq $Text.Length) { $ok = $true } else { $script:SjWhy = "text follows the closing brace, at character $($script:SjPos)" }
    }
    $members = @()
    if ($ok) { $members = $script:SjLastMembers.ToArray() }
    return [pscustomobject]@{ Ok = $ok; Why = $script:SjWhy; Text = $Text; Members = $members }
}
function Read-SettingsBytes {
    param([AllowNull()][byte[]]$Bytes)
    $fail = { param([string]$Why) [pscustomobject]@{ Ok = $false; Why = $Why; Text = ''; Members = @(); Bom = $false } }
    if ($null -eq $Bytes) { return (& $fail 'your pre-update file could not be read') }
    if ($Bytes.Length -gt 65536) { return (& $fail 'your pre-update file is larger than 64 KB') }
    try { $text = [Text.UTF8Encoding]::new($false, $true).GetString($Bytes) } catch { return (& $fail 'your pre-update file is not UTF-8 text') }
    $bom = $text.Length -gt 0 -and $text[0] -ceq [char]0xFEFF
    if ($bom) { $text = $text.Substring(1) }
    $read = Read-SettingsJson -Text $text
    if (-not $read.Ok) { return (& $fail "your pre-update file is not strict JSON ($($read.Why))") }
    $read | Add-Member -NotePropertyName Bom -NotePropertyValue $bom
    return $read
}
function Get-SjRaw { param($Read, $Member) return $Read.Text.Substring($Member.Start, $Member.End - $Member.Start) }
# A value with the whitespace between its tokens removed, so two values compare as JSON does.
function Get-SjCanonical {
    param([string]$Raw)
    return [regex]::Replace($Raw, '("(?:[^"\\]|\\.)*")|[ \t\r\n]+', [Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value })
}
function Get-SjSpan { param([string]$Text, $Item) return $Text.Substring($Item.Start, $Item.End - $Item.Start) }
# What SjEverShippedEntries holds for one hook entry: the SHA-256 of its event, its group's matcher (MatcherKey) and the entry,
# whitespace removed, one per line.
function Get-SjEntryDigest {
    param([string]$Event, [string]$MatcherKey, [string]$Canonical)
    return (Get-LfSha256 -Bytes ([Text.Encoding]::UTF8.GetBytes("$Event`n$MatcherKey`n$Canonical")))
}
# The entries of a hooks value read by Read-SjHooks that run a command a release shipped (the earliest releases' one-entry groups
# included), each with its event and matcher (Pair), the first 16 hex digits of its digest, and its group's Label.
function Get-SjFrameworkEntries {
    param($Hooks, [string]$Text)
    $found = New-Object System.Collections.Generic.List[object]
    foreach ($e in $Hooks.Events) {
        foreach ($g in $e.Groups) {
            $canonicals = @()
            if ($null -eq $g.Inner) { if ($null -ne $g.Own -and $script:SjFrameworkCommands.Contains($g.Own)) { $canonicals = @(Get-SjCanonical -Raw (Get-SjSpan -Text $Text -Item $g)) } }
            else { $canonicals = @($g.Entries | Where-Object { $null -ne $_.Command -and $script:SjFrameworkCommands.Contains($_.Command) } | ForEach-Object { $_.Canonical }) }
            foreach ($c in $canonicals) {
                $found.Add([pscustomobject]@{ Pair = "$($e.Name)`n$($g.MatcherKey)"; Digest = (Get-SjEntryDigest -Event $e.Name -MatcherKey $g.MatcherKey -Canonical $c).Substring(0, 16); Label = $g.Label })
            }
        }
    }
    return , $found.ToArray()
}
# SjShippedEntries and SjReleaseSets, read once: Rows of Template, File, From (version) and Set (entries as above, $null: no file).
function Get-SjShippedTables {
    if ($null -ne $script:SjTables) { return $script:SjTables }
    $entries = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($row in $script:SjShippedEntries) {
        $f = $row.Split(' ')
        $matcher = if ($f[2] -ceq '-') { '' } else { $f[2] }
        $label = if ($matcher.Length -eq 0) { "$($f[1]) with no matcher" } else { "$($f[1]) matcher '$(ConvertFrom-SjKey -Token $matcher)'" }
        $entries[$f[0]] = [pscustomobject]@{ Pair = "$($f[1])`n$matcher"; Digest = $f[0]; Label = $label }
    }
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($row in $script:SjReleaseSets) {
        $f = $row.Split(' ')
        $set = $null
        if ($f[3] -cne '-') { $set = @(for ($i = 3; $i -lt $f.Count; $i++) { $entries[$f[$i]] }) }
        $rows.Add([pscustomobject]@{ Template = $f[0]; File = $f[1]; From = $f[2]; Set = $set })
    }
    $script:SjTables = [pscustomobject]@{ Rows = $rows.ToArray() }
    return $script:SjTables
}
# The row for what the template's File held at Version: the latest one not after it, or $null.
function Get-SjShippedSet {
    param([string]$Template, [string]$File, [string]$Version)
    $best = $null
    foreach ($row in (Get-SjShippedTables).Rows) {
        if ($row.Template -cne $Template -or $row.File -cne $File -or (Compare-ReleaseVersion -Left $row.From -Right $Version) -gt 0) { continue }
        if ($null -eq $best -or (Compare-ReleaseVersion -Left $row.From -Right $best.From) -gt 0) { $best = $row }
    }
    return $best
}
function Get-SjSetKey {
    param($Set)
    [string[]]$keys = @($Set | ForEach-Object { "$($_.Pair)`n$($_.Digest)" })
    [Array]::Sort($keys, [StringComparer]::Ordinal)
    return ($keys -join "`r")
}
# The event and matcher pairs where Mine and Reference hold other entries, in Mine's order and then Reference's: each pair's Label,
# and Missing when Mine holds none there.
function Compare-SjSets {
    param($Mine, $Reference)
    $order = New-Object System.Collections.Generic.List[string]
    $labels = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    $sides = @((New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)), (New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)))
    $sets = @(, $Mine) + @(, $Reference)
    for ($s = 0; $s -lt 2; $s++) {
        foreach ($x in $sets[$s]) {
            if (-not $labels.ContainsKey($x.Pair)) { $labels[$x.Pair] = $x.Label; $order.Add($x.Pair) }
            if (-not $sides[$s].ContainsKey($x.Pair)) { $sides[$s][$x.Pair] = New-Object System.Collections.Generic.List[string] }
            $sides[$s][$x.Pair].Add($x.Digest)
        }
    }
    foreach ($pair in $order) {
        $joined = foreach ($side in $sides) { if ($side.ContainsKey($pair)) { [string[]]$d = $side[$pair].ToArray(); [Array]::Sort($d, [StringComparer]::Ordinal); $d -join ' ' } else { '' } }
        if ($joined[0] -cne $joined[1]) { [pscustomobject]@{ Label = $labels[$pair]; Missing = -not $sides[0].ContainsKey($pair) } }
    }
}
# The NOTICEs for the framework's entries in the team's file (Mine) that this update replaces and that are not as a release
# shipped them: compared, as a set, with the set of the release the stamp names (Reference: Template, Version, Known), in
# whichever of its two files it matches better, and named by event and matcher; with no such release, with every set the
# template's releases shipped, and named as a whole. None when Mine is this release's own set (Release).
function Get-SjEditNotices {
    param($Mine, $Release, $Reference, [string]$About, [string]$Backup)
    $tail = "; your version is in $Backup and in your last commit, if you committed it."
    $key = Get-SjSetKey -Set $Mine
    if ($key -ceq (Get-SjSetKey -Set $Release)) { return @() }
    $candidates = @()
    if ($null -ne $Reference -and $Reference.Known) {
        foreach ($file in 'settings.json', 'settings.windows.json') {
            $row = Get-SjShippedSet -Template $Reference.Template -File $file -Version $Reference.Version
            if ($null -ne $row -and $null -ne $row.Set) { $candidates += , $row }
        }
    }
    if ($candidates.Count -eq 0) {
        $template = if ($null -ne $Reference) { $Reference.Template } else { $null }
        if (@((Get-SjShippedTables).Rows | Where-Object { $_.Template -ceq $template -and $null -ne $_.Set -and (Get-SjSetKey -Set $_.Set) -ceq $key }).Count -gt 0) { return @() }
        return @("NOTICE: ${About}: the framework's hook entries in your file match no set a release shipped, and .claude/framework-version.json names no release this update can compare them with, so it cannot say which ones you changed: it replaced them with this release's registration, and an edit, a copy, a move or a removal of yours among them is not kept$tail")
    }
    $best = $null; $bestDiff = $null
    foreach ($row in $candidates) {
        if ((Get-SjSetKey -Set $row.Set) -ceq $key) { return @() }
        $diff = @(Compare-SjSets -Mine $Mine -Reference $row.Set)
        if ($null -eq $best -or $diff.Count -lt $bestDiff.Count) { $best = $row; $bestDiff = $diff }
    }
    $shipped = "release $($Reference.Version)$(if ($best.File -ceq 'settings.windows.json') { "'s Windows PowerShell 5.1 settings" })"
    return @(foreach ($d in $bestDiff) {
        if ($d.Missing) { "NOTICE: ${About}: your file lacks the framework's hook entries $shipped registered under $($d.Label) (a removal of yours), so this update wrote the framework's entries as this release ships them$tail" }
        else { "NOTICE: ${About}: the framework's hook entries under $($d.Label) in your file are not as $shipped registered them (an edit, a copy or a move of yours), so this update replaced them with this release's registration$tail" }
    })
}
# The members of the object, or the elements of the array, whose value starts at Start in Text, each with its position in Text;
# $null when the value there is neither. Text has been read whole before, so this read does not fail on it.
function Read-SjAt {
    param([string]$Text, [int]$Start)
    $script:SjText = $Text; $script:SjPos = $Start; $script:SjWhy = $null; $script:SjFoldTop = $false
    if ($Start -ge $Text.Length) { return $null }
    if ($Text[$Start] -ceq '{') {
        if (Read-SjObject -Depth 2) { return [pscustomobject]@{ IsObject = $true; Open = $Start; End = $script:SjPos; Items = $script:SjLastMembers.ToArray() } }
    } elseif ($Text[$Start] -ceq '[') {
        if (Read-SjArray -Depth 2) { return [pscustomobject]@{ IsObject = $false; Open = $Start; End = $script:SjPos; Items = $script:SjLastElements.ToArray() } }
    }
    return $null
}
# The decoded "command" string of the object whose value starts at Start in Text, or $null.
function Get-SjCommand {
    param([string]$Text, [int]$Start)
    $object = Read-SjAt -Text $Text -Start $Start
    if ($null -eq $object -or -not $object.IsObject) { return $null }
    foreach ($m in $object.Items) { if ($m.Key -ceq 'command' -and $Text[$m.Start] -ceq '"') { return (ConvertFrom-SjKey -Token (Get-SjSpan -Text $Text -Item $m)) } }
    return $null
}
# The hooks object whose value starts at Start in Text, read as Claude Code lays it out: events, each an array of matcher groups,
# each holding its entries in a "hooks" array or, as the earliest releases wrote it, a "command" of its own (Own). $null when the
# value is not laid out so. An entry is any element of a group's array; its Command is its "command" string, decoded, or $null.
# A NOTICE names a group by its Label, its event and matcher, never by a command.
function Read-SjHooks {
    param([string]$Text, [int]$Start)
    $top = Read-SjAt -Text $Text -Start $Start
    if ($null -eq $top -or -not $top.IsObject) { return $null }
    $events = New-Object System.Collections.Generic.List[object]
    foreach ($em in $top.Items) {
        $array = Read-SjAt -Text $Text -Start $em.Start
        if ($null -eq $array -or $array.IsObject) { return $null }
        $groups = New-Object System.Collections.Generic.List[object]
        foreach ($el in $array.Items) {
            $object = Read-SjAt -Text $Text -Start $el.Start
            if ($null -eq $object -or -not $object.IsObject) { return $null }
            $matcher = $null; $list = $null; $plain = $true
            $head = New-Object System.Collections.Generic.List[string]
            foreach ($gm in $object.Items) {
                if ($gm.Key -ceq 'hooks') { $list = $gm; continue }
                $head.Add($gm.KeyToken + ':' + (Get-SjCanonical -Raw (Get-SjSpan -Text $Text -Item $gm)))
                if ($gm.Key -ceq 'matcher') { $matcher = $gm } else { $plain = $false }
            }
            $inner = $null
            $entries = New-Object System.Collections.Generic.List[object]
            if ($null -ne $list) {
                $inner = Read-SjAt -Text $Text -Start $list.Start
                if ($null -eq $inner -or $inner.IsObject) { return $null }
                foreach ($hm in $inner.Items) {
                    $raw = Get-SjSpan -Text $Text -Item $hm
                    $entries.Add([pscustomobject]@{ Raw = $raw; Canonical = (Get-SjCanonical -Raw $raw); Command = (Get-SjCommand -Text $Text -Start $hm.Start) })
                }
            }
            $label = "$($em.Key) with no matcher"
            if ($null -ne $matcher) {
                $raw = Get-SjSpan -Text $Text -Item $matcher
                $label = "$($em.Key) matcher '$(if ($raw[0] -ceq '"') { ConvertFrom-SjKey -Token $raw } else { Get-SjCanonical -Raw $raw })'"
            }
            $groups.Add([pscustomobject]@{
                Start = $el.Start; End = $el.End; Head = ($head -join ','); Plain = ($plain -and $null -ne $list); Label = $label
                MatcherKey = $(if ($null -ne $matcher) { Get-SjCanonical -Raw (Get-SjSpan -Text $Text -Item $matcher) } else { '' })
                Inner = $inner; Entries = $entries.ToArray(); Own = $(if ($null -eq $list) { Get-SjCommand -Text $Text -Start $el.Start } else { $null })
            })
        }
        $events.Add([pscustomobject]@{ Name = $em.Key; KeyToken = $em.KeyToken; Array = $array; Groups = $groups.ToArray() })
    }
    return [pscustomobject]@{ Object = $top; Events = $events.ToArray() }
}
# One line per event and per hook entry, in order, naming the event, the group's other members and the entry without whitespace;
# a group holding no entry has a line of its own. Two hooks values with the same lines hold the same entries in the same groups.
function Get-SjHookLines {
    param($Hooks)
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($e in $Hooks.Events) {
        $lines.Add($e.Name)
        foreach ($g in $e.Groups) {
            if ($g.Entries.Count -eq 0) { $lines.Add("$($e.Name)`n$($g.Head)`n") }
            foreach ($entry in $g.Entries) { $lines.Add("$($e.Name)`n$($g.Head)`n$($entry.Canonical)") }
        }
    }
    return ($lines -join "`r")
}
# What goes before one more item after the last one in the container that opens at Open in Text, whose first item starts at
# FirstStart: a comma and that item's line break and indent when the container spreads over lines, else a comma and a space.
function Get-SjSeparator {
    param([string]$Text, [int]$Open, [int]$FirstStart, [string]$Nl)
    $lead = $Text.Substring($Open + 1, $FirstStart - $Open - 1)
    $cut = $lead.LastIndexOf("`n")
    if ($cut -ge 0) { return ',' + $Nl + $lead.Substring($cut + 1) }
    return ', '
}
# The insertion that appends Pieces after the last item of a container read by Read-SjAt (FirstStart: the first item's start, its
# key for an object member).
function New-SjAppend {
    param([string]$Text, $Container, [int]$FirstStart, [string[]]$Pieces, [string]$Nl)
    if ($Container.Items.Count -eq 0) { return [pscustomobject]@{ At = $Container.Open + 1; Text = ' ' + ($Pieces -join ', ') + ' ' } }
    $sep = Get-SjSeparator -Text $Text -Open $Container.Open -FirstStart $FirstStart -Nl $Nl
    return [pscustomobject]@{ At = $Container.Items[$Container.Items.Count - 1].End; Text = $sep + ($Pieces -join $sep) }
}
# The array read by Read-SjAt from Text, rewritten to hold Keep (texts) in place of its items, laid out as they were.
function Format-SjArray {
    param([string]$Text, $Array, [string[]]$Keep)
    $items = $Array.Items
    $last = $items[$items.Count - 1].End
    $nl = if ($Text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $sep = Get-SjSeparator -Text $Text -Open $Array.Open -FirstStart $items[0].Start -Nl $nl
    return '[' + $Text.Substring($Array.Open + 1, $items[0].Start - $Array.Open - 1) + ($Keep -join $sep) + $Text.Substring($last, $Array.End - 1 - $last) + ']'
}
# The team's env variables beside the release's: one whose name this release does not set is carried after the release's,
# unchanged; for one it sets, the release's value wins; one an earlier release set is dropped, not carried as the team's. Lines
# name variables, never values, which may be secrets. $null when either env is not an object.
function Get-SjEnvCarry {
    param([string]$TheirText, $TheirMember, [string]$ReleaseText, $ReleaseMember, [string]$Nl, [string]$About, [string]$CopyIn)
    $mine = Read-SjAt -Text $TheirText -Start $TheirMember.Start
    $its = Read-SjAt -Text $ReleaseText -Start $ReleaseMember.Start
    if ($null -eq $mine -or -not $mine.IsObject -or $null -eq $its -or -not $its.IsObject) { return $null }
    $itsVars = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    # ConvertFrom-Json, which framework-doctor.ps1 and this installer's check read the file with, refuses two names that differ only in case.
    $taken = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    $expect = New-Object System.Collections.Generic.List[string]
    foreach ($v in $its.Items) {
        $value = Get-SjCanonical -Raw (Get-SjSpan -Text $ReleaseText -Item $v)
        $itsVars[$v.Key] = $value; $taken[$v.Key] = $v.Key; $expect.Add("$($v.KeyToken):$value")
    }
    $lines = New-Object System.Collections.Generic.List[string]
    $carried = New-Object System.Collections.Generic.List[string]
    $pieces = New-Object System.Collections.Generic.List[string]
    foreach ($v in $mine.Items) {
        $raw = Get-SjSpan -Text $TheirText -Item $v
        if ($itsVars.ContainsKey($v.Key)) {
            if ($itsVars[$v.Key] -cne (Get-SjCanonical -Raw $raw)) { $lines.Add("NOTICE: ${About}: your env variable '$($v.Key)' differed from this release's and was replaced by it$CopyIn") }
        } elseif ($script:SjEverShippedEnv -ccontains $v.Key) {
            $lines.Add("NOTICE: ${About}: your env variable '$($v.Key)', which this release does not set, was dropped$CopyIn")
        } elseif ($taken.ContainsKey($v.Key)) {
            $lines.Add("NOTICE: ${About}: your env variable '$($v.Key)' was not carried, because its name differs from '$($taken[$v.Key])' only in case, which PowerShell cannot read in one file$CopyIn")
        } else {
            $taken[$v.Key] = $v.Key
            $carried.Add($v.Key)
            $pieces.Add($v.KeyToken + ': ' + [regex]::Replace($raw, '\r?\n', $Nl))
            $expect.Add("$($v.KeyToken):$(Get-SjCanonical -Raw $raw)")
        }
    }
    $inserts = @()
    if ($carried.Count -gt 0) {
        $lines.Insert(0, "NOTICE: ${About}: carried your own env $(if ($carried.Count -eq 1) { 'variable' } else { 'variables' }) into the refreshed file beside this release's, unchanged: $($carried -join ', ').")
        $firstKey = if ($its.Items.Count -gt 0) { $its.Items[0].KeyStart } else { 0 }
        $inserts = @(New-SjAppend -Text $ReleaseText -Container $its -FirstStart $firstKey -Pieces $pieces.ToArray() -Nl $Nl)
    }
    return [pscustomobject]@{ Lines = $lines.ToArray(); Carried = $carried.ToArray(); Inserts = $inserts; Expect = ($expect -join "`r") }
}
function Get-SjEnvLines {
    param([string]$Text, [int]$Start)
    $vars = Read-SjAt -Text $Text -Start $Start
    if ($null -eq $vars -or -not $vars.IsObject) { return $null }
    return (@($vars.Items | ForEach-Object { "$($_.KeyToken):$(Get-SjCanonical -Raw (Get-SjSpan -Text $Text -Item $_))" }) -join "`r")
}
# The team's hook entries beside the release's. An entry whose command one of the releases shipped (SjEverShippedCommands) is the
# framework's and gives way to this release's set (named by Get-SjEditNotices when it is not as a release shipped it); every
# other entry is the team's and is carried, unchanged: into this release's
# group of the same event and matcher when there is one, else in the team's own group under that event. Inserts say what goes
# where in the release's text, Expect the entry lines of the result (Get-SjHookLines). $null when the release's hooks cannot be
# read so; Expect is $null when the team's cannot.
function Get-SjHookCarry {
    param([string]$TheirText, $TheirMember, [string]$ReleaseText, $ReleaseMember, [string]$Nl, [string]$About, [string]$CopyIn, [string]$Backup, $Reference)
    $its = Read-SjHooks -Text $ReleaseText -Start $ReleaseMember.Start
    if ($null -eq $its) { return $null }
    $mine = Read-SjHooks -Text $TheirText -Start $TheirMember.Start
    if ($null -eq $mine) {
        return [pscustomobject]@{ Lines = @("NOTICE: ${About}: your 'hooks' is not laid out as Claude Code reads it (events, each an array of matcher groups holding their entries), so none of its entries were carried and it was replaced by this release's$CopyIn"); Total = 0; Inserts = @(); Expect = $null }
    }
    # What the team's file adds to each release group ("event/group") and event, and the events it adds.
    $toGroup = @{}; $toEvent = @{}
    $newEvents = New-Object System.Collections.Generic.List[object]
    $carried = New-Object System.Collections.Generic.List[object]
    $lines = New-Object System.Collections.Generic.List[string]
    $count = 0
    foreach ($te in $mine.Events) {
        $ri = -1; $twin = $null
        for ($i = 0; $i -lt $its.Events.Count; $i++) {
            if ($its.Events[$i].Name -ceq $te.Name) { $ri = $i; break }
            if ($its.Events[$i].Name -ieq $te.Name) { $twin = $its.Events[$i].Name }
        }
        if ($ri -ge 0) { $twin = $null }
        $kept = New-Object System.Collections.Generic.List[object]
        $twinCount = 0
        foreach ($tg in $te.Groups) {
            if ($null -eq $tg.Inner) {
                # The earliest releases' layout: the group is one entry. A group holding nothing carries nothing.
                if ($null -eq $tg.Own -or $script:SjFrameworkCommands.Contains($tg.Own)) { continue }
                $keep = @(); $n = 1
            } else {
                $keep = @($tg.Entries | Where-Object { $null -eq $_.Command -or -not $script:SjFrameworkCommands.Contains($_.Command) })
                if ($keep.Count -eq 0) { continue }
                $n = $keep.Count
            }
            if ($twin) { $twinCount += $n; continue }
            $count += $n
            $seen = @($carried | Where-Object { $_.Label -ceq $tg.Label })
            if ($seen.Count -gt 0) { $seen[0].N += $n } else { $carried.Add([pscustomobject]@{ Label = $tg.Label; N = $n }) }
            $rg = -1
            if ($ri -ge 0 -and $tg.Plain) {
                $rgs = $its.Events[$ri].Groups
                for ($j = 0; $j -lt $rgs.Count; $j++) { if ($null -ne $rgs[$j].Inner -and $rgs[$j].MatcherKey -ceq $tg.MatcherKey) { $rg = $j; break } }
            }
            if ($rg -ge 0) {
                $key = "$ri/$rg"
                if (-not $toGroup.ContainsKey($key)) { $toGroup[$key] = New-Object System.Collections.Generic.List[object] }
                foreach ($entry in $keep) { $toGroup[$key].Add($entry) }
                continue
            }
            $text = Get-SjSpan -Text $TheirText -Item $tg
            $groupLines = @("$($te.Name)`n$($tg.Head)`n")
            if ($null -ne $tg.Inner) {
                if ($keep.Count -lt $tg.Entries.Count) {
                    $text = $TheirText.Substring($tg.Start, $tg.Inner.Open - $tg.Start) + (Format-SjArray -Text $TheirText -Array $tg.Inner -Keep @($keep | ForEach-Object { $_.Raw })) + $TheirText.Substring($tg.Inner.End, $tg.End - $tg.Inner.End)
                }
                $groupLines = @($keep | ForEach-Object { "$($te.Name)`n$($tg.Head)`n$($_.Canonical)" })
            }
            $piece = [pscustomobject]@{ Text = [regex]::Replace($text, '\r?\n', $Nl); Lines = $groupLines; Group = $tg }
            if ($ri -ge 0) {
                if (-not $toEvent.ContainsKey($ri)) { $toEvent[$ri] = New-Object System.Collections.Generic.List[object] }
                $toEvent[$ri].Add($piece)
            } else { $kept.Add($piece) }
        }
        if ($twinCount -gt 0) {
            $lines.Add("NOTICE: ${About}: your $(if ($twinCount -eq 1) { 'hook entry' } else { "$twinCount hook entries" }) under '$($te.Name)' $(if ($twinCount -eq 1) { 'was' } else { 'were' }) not carried, because that event's name differs from this release's '$twin' only in case, which PowerShell cannot read in one file$CopyIn")
        }
        if ($kept.Count -gt 0) {
            $array = Get-SjSpan -Text $TheirText -Item ([pscustomobject]@{ Start = $te.Array.Open; End = $te.Array.End })
            $whole = $kept.Count -eq $te.Groups.Count -and @($kept | Where-Object { $_.Text -cne [regex]::Replace((Get-SjSpan -Text $TheirText -Item $_.Group), '\r?\n', $Nl) }).Count -eq 0
            if (-not $whole) { $array = Format-SjArray -Text $TheirText -Array $te.Array -Keep @($kept | ForEach-Object { $_.Text }) }
            $newEvents.Add([pscustomobject]@{ Name = $te.Name; Text = $te.KeyToken + ': ' + [regex]::Replace($array, '\r?\n', $Nl); Lines = @($kept | ForEach-Object { $_.Lines }) })
        }
    }
    # The framework's entries are replaced either way; a set of them that is neither this release's nor the stamped release's is named.
    $mineFramework = Get-SjFrameworkEntries -Hooks $mine -Text $TheirText
    $releaseFramework = Get-SjFrameworkEntries -Hooks $its -Text $ReleaseText
    foreach ($line in (Get-SjEditNotices -Mine $mineFramework -Release $releaseFramework -Reference $Reference -About $About -Backup $Backup)) { $lines.Add($line) }
    $inserts = New-Object System.Collections.Generic.List[object]
    $expect = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $its.Events.Count; $i++) {
        $e = $its.Events[$i]
        $expect.Add($e.Name)
        for ($j = 0; $j -lt $e.Groups.Count; $j++) {
            $g = $e.Groups[$j]
            $added = @()
            if ($toGroup.ContainsKey("$i/$j")) { $added = $toGroup["$i/$j"].ToArray() }
            if ($g.Entries.Count + $added.Count -eq 0) { $expect.Add("$($e.Name)`n$($g.Head)`n") }
            foreach ($entry in @($g.Entries) + $added) { $expect.Add("$($e.Name)`n$($g.Head)`n$($entry.Canonical)") }
            if ($added.Count -gt 0) {
                $first = if ($g.Inner.Items.Count -gt 0) { $g.Inner.Items[0].Start } else { 0 }
                $inserts.Add((New-SjAppend -Text $ReleaseText -Container $g.Inner -FirstStart $first -Pieces @($added | ForEach-Object { [regex]::Replace($_.Raw, '\r?\n', $Nl) }) -Nl $Nl))
            }
        }
        if ($toEvent.ContainsKey($i)) {
            foreach ($piece in $toEvent[$i]) { foreach ($line in $piece.Lines) { $expect.Add($line) } }
            $first = if ($e.Array.Items.Count -gt 0) { $e.Array.Items[0].Start } else { 0 }
            $inserts.Add((New-SjAppend -Text $ReleaseText -Container $e.Array -FirstStart $first -Pieces @($toEvent[$i] | ForEach-Object { $_.Text }) -Nl $Nl))
        }
    }
    foreach ($ne in $newEvents) { $expect.Add($ne.Name); foreach ($line in $ne.Lines) { $expect.Add($line) } }
    if ($newEvents.Count -gt 0) {
        $first = if ($its.Object.Items.Count -gt 0) { $its.Object.Items[0].KeyStart } else { 0 }
        $inserts.Add((New-SjAppend -Text $ReleaseText -Container $its.Object -FirstStart $first -Pieces @($newEvents | ForEach-Object { $_.Text }) -Nl $Nl))
    }
    if ($count -gt 0) {
        $where = @($carried | ForEach-Object { "$($_.N) under $($_.Label)" }) -join ', '
        $lines.Insert(0, "NOTICE: ${About}: carried your own hook $(if ($count -eq 1) { 'entry' } else { 'entries' }) into the refreshed file beside this release's, unchanged: $where.")
    }
    return [pscustomobject]@{ Lines = $lines.ToArray(); Total = $count; Inserts = $inserts.ToArray(); Expect = ($expect -join "`r") }
}
# True when CURRENT is what this update writes from it: the release's file with the team's own keys, env variables and hook
# entries carried into it, as an earlier run of this update wrote it, whose backup must be kept for the same reason as above.
function Test-SettingsAreReleasePlusTeam {
    param([AllowNull()][byte[]]$CurrentBytes, [Parameter(Mandatory = $true)][byte[]]$ShippedBytes)
    $current = Read-SettingsBytes -Bytes $CurrentBytes
    if (-not $current.Ok) { return $false }
    $again = Get-SettingsCarryPlan -ConsumerBytes $CurrentBytes -ShippedBytes $ShippedBytes -BackupRelative '-'
    if ($again.Declined) { return $false }
    $written = Read-SettingsBytes -Bytes $(if ($null -ne $again.Bytes) { $again.Bytes } else { $ShippedBytes })
    return ($written.Ok -and (Get-SjCanonical -Raw $written.Text) -ceq (Get-SjCanonical -Raw $current.Text))
}
# What the refresh does to the team's .claude/settings.json: Bytes is the refreshed file with the team's own top-level keys after
# the release's and the team's own env variables and hook entries beside the release's (null when there are none to carry), Lines
# say what was carried, replaced or dropped, and Declined says the team's file could not be read or the result could not be
# verified, in which case the refreshed file is the release's own.
function Get-SettingsCarryPlan {
    param([AllowNull()][byte[]]$ConsumerBytes, [Parameter(Mandatory = $true)][byte[]]$ShippedBytes, [Parameter(Mandatory = $true)][string]$BackupRelative, $Reference)
    $about = '.claude/settings.json'
    $result = {
        param($Bytes, [string[]]$Carried, [string[]]$EnvNames, [int]$Hooks, [string[]]$Lines, [bool]$Declined)
        [pscustomobject]@{ Bytes = $Bytes; Carried = @($Carried | Where-Object { $_ }); CarriedEnv = @($EnvNames | Where-Object { $_ }); CarriedHooks = $Hooks; Lines = @($Lines); Declined = $Declined }
    }
    $declined = {
        param([string]$Why)
        & $result $null @() @() 0 @("NOTICE: ${about}: your own top-level keys were not carried into the refreshed file, which holds only this release's keys, because $Why. The file as it was before this update is saved in $BackupRelative; re-add your permissions, env, hooks and any other keys of yours from it.") $true
    }
    $theirs = Read-SettingsBytes -Bytes $ConsumerBytes
    if (-not $theirs.Ok) { return (& $declined $theirs.Why) }
    $release = Read-SettingsBytes -Bytes $ShippedBytes
    if (-not $release.Ok -or $release.Members.Count -eq 0) { return (& $declined "this release's own settings file did not read as strict JSON") }
    $releaseByKey = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    $releaseLoose = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($m in $release.Members) { $releaseByKey[$m.Key] = $m; [void]$releaseLoose.Add($m.Key) }
    $extras = New-Object System.Collections.Generic.List[object]
    $lines = New-Object System.Collections.Generic.List[string]
    $inserts = New-Object System.Collections.Generic.List[object]
    $copyIn = "; the file as it was before this update is saved in $BackupRelative."
    $nl = if ($release.Text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $envPlan = $null; $hookPlan = $null
    foreach ($m in $theirs.Members) {
        if (-not $releaseByKey.ContainsKey($m.Key) -and $script:SjEverShipped -ccontains $m.Key) {
            # Written by an earlier release, not by the team: this release no longer sets it.
            if ($m.Key -cne '_comment') { $lines.Add("NOTICE: ${about}: your '$($m.Key)', which this release does not set, was dropped$copyIn") }
            continue
        } elseif (-not $releaseByKey.ContainsKey($m.Key)) {
            # ConvertFrom-Json, which framework-doctor.ps1 reads this file with, refuses two keys that differ only in case.
            if ($releaseLoose.Contains($m.Key)) { return (& $declined "your key '$($m.Key)' differs from a key of this release's only in case") }
            $extras.Add($m)
            continue
        }
        $mine = Get-SjRaw -Read $theirs -Member $m
        $its = Get-SjRaw -Read $release -Member $releaseByKey[$m.Key]
        if ((Get-SjCanonical -Raw $mine) -ceq (Get-SjCanonical -Raw $its) -or $m.Key -ceq '_comment') { continue }
        $plan = $null
        if ($m.Key -ceq 'env') { $plan = $envPlan = Get-SjEnvCarry -TheirText $theirs.Text -TheirMember $m -ReleaseText $release.Text -ReleaseMember $releaseByKey[$m.Key] -Nl $nl -About $about -CopyIn $copyIn }
        elseif ($m.Key -ceq 'hooks') { $plan = $hookPlan = Get-SjHookCarry -TheirText $theirs.Text -TheirMember $m -ReleaseText $release.Text -ReleaseMember $releaseByKey[$m.Key] -Nl $nl -About $about -CopyIn $copyIn -Backup $BackupRelative -Reference $Reference }
        if ($null -ne $plan) {
            foreach ($line in $plan.Lines) { $lines.Add($line) }
            foreach ($insert in $plan.Inserts) { $inserts.Add($insert) }
            continue
        }
        $lines.Add("NOTICE: ${about}: your '$($m.Key)' differed from this release's and was replaced by it$copyIn")
    }
    # A file with no hooks at all lacks every framework entry the stamped release registered; the update writes this release's.
    if ($releaseByKey.ContainsKey('hooks') -and -not @($theirs.Members | Where-Object { $_.Key -ceq 'hooks' })) {
        $itsHooks = Read-SjHooks -Text $release.Text -Start $releaseByKey['hooks'].Start
        if ($null -ne $itsHooks) {
            foreach ($line in (Get-SjEditNotices -Mine @() -Release (Get-SjFrameworkEntries -Hooks $itsHooks -Text $release.Text) -Reference $Reference -About $about -Backup $BackupRelative)) { $lines.Add($line) }
        }
    }
    if ($extras.Count -gt 0) {
        # The release's text up to the end of its last value stays as shipped; the team's members go in after it.
        $first = $release.Members[0]
        $from = $first.KeyStart
        while ($from -gt 0 -and ($release.Text[$from - 1] -ceq ' ' -or $release.Text[$from - 1] -ceq "`t")) { $from-- }
        $indent = if ($from -gt 0 -and $release.Text[$from - 1] -ceq "`n") { $release.Text.Substring($from, $first.KeyStart - $from) } else { '  ' }
        $insert = New-Object Text.StringBuilder
        foreach ($m in $extras) {
            [void]$insert.Append(',').Append($nl).Append($indent).Append($m.KeyToken).Append(': ').Append(([regex]::Replace((Get-SjRaw -Read $theirs -Member $m), '\r?\n', $nl)))
        }
        $inserts.Add([pscustomobject]@{ At = $release.Members[$release.Members.Count - 1].End; Text = $insert.ToString() })
    }
    $envNames = @()
    if ($null -ne $envPlan) { $envNames = @($envPlan.Carried) }
    $hookCount = if ($null -ne $hookPlan) { $hookPlan.Total } else { 0 }
    if ($inserts.Count -eq 0) { return (& $result $null @() @() 0 @($lines) $false) }
    # Each insertion goes in from the end of the text back, so the positions before it still hold; at one position, in order.
    $text = $release.Text
    $seq = 0
    foreach ($insert in @($inserts | ForEach-Object { [pscustomobject]@{ At = $_.At; Text = $_.Text; Seq = ($seq++) } } | Sort-Object -Property @{ Expression = 'At'; Descending = $true }, @{ Expression = 'Seq'; Descending = $true })) {
        $text = $text.Substring(0, $insert.At) + $insert.Text + $text.Substring($insert.At)
    }
    # Verified before anything is written: this reader and the host's own parser both take the result, it holds the release's
    # members and then the team's with their values unchanged, its env and hooks hold the release's variables and entries with the
    # team's carried ones beside them, and the release's text is intact before the first insertion and after the last.
    $low = ($inserts | Measure-Object -Property At -Minimum).Minimum
    $high = ($inserts | Measure-Object -Property At -Maximum).Maximum
    $back = Read-SettingsJson -Text $text
    $expect = New-Object System.Collections.Generic.List[object]
    foreach ($m in $release.Members) { $expect.Add([pscustomobject]@{ Read = $release; Member = $m }) }
    foreach ($m in $extras) { $expect.Add([pscustomobject]@{ Read = $theirs; Member = $m }) }
    $good = $back.Ok -and $back.Members.Count -eq $expect.Count -and
        $text.StartsWith($release.Text.Substring(0, $low), [StringComparison]::Ordinal) -and $text.EndsWith($release.Text.Substring($high), [StringComparison]::Ordinal)
    $backMembers = @($back.Members)
    for ($i = 0; $good -and $i -lt $expect.Count; $i++) {
        $key = $backMembers[$i].Key
        $good = $key -ceq $expect[$i].Member.Key
        if (-not $good) { break }
        if ($key -ceq 'env' -and $envNames.Count -gt 0) { $good = (Get-SjEnvLines -Text $text -Start $backMembers[$i].Start) -ceq $envPlan.Expect }
        elseif ($key -ceq 'hooks' -and $hookCount -gt 0) {
            $read = Read-SjHooks -Text $text -Start $backMembers[$i].Start
            $good = $null -ne $read -and (Get-SjHookLines -Hooks $read) -ceq $hookPlan.Expect
        } else {
            $good = (Get-SjCanonical -Raw (Get-SjRaw -Read $back -Member $backMembers[$i])) -ceq (Get-SjCanonical -Raw (Get-SjRaw -Read $expect[$i].Read -Member $expect[$i].Member))
        }
    }
    if (-not $good) { return (& $declined 'the merged file did not read back as this release''s settings with yours beside them') }
    try {
        $parsed = $text | ConvertFrom-Json -ErrorAction Stop
        if (@($parsed.PSObject.Properties).Count -ne $expect.Count) { throw 'a top-level key went missing' }
    } catch { return (& $declined 'this PowerShell could not parse the merged file (a value of yours this PowerShell cannot read, such as two keys that differ only in case or a number too large for it)') }
    $encoding = [Text.UTF8Encoding]::new($false)
    $bytes = [byte[]]$encoding.GetBytes($text)
    if ($release.Bom) { $bytes = [byte[]](@([byte]0xEF, [byte]0xBB, [byte]0xBF) + $bytes) }
    $names = @($extras | ForEach-Object { $_.Key })
    if ($names.Count -gt 0) { $lines.Insert(0, "NOTICE: ${about}: carried your own top-level $(if ($names.Count -eq 1) { 'key' } else { 'keys' }) into the refreshed file, unchanged: $($names -join ', ').") }
    return (& $result $bytes $names $envNames $hookCount @($lines) $false)
}

$settingsBackupRelative = $null
$settingsBackupKept = $false
$settingsKeptWithTeam = $false
$settingsCarry = $null
$settingsMessages = New-Object System.Collections.Generic.List[string]
if ($updateMode -and -not $Reinstall -and (Test-Path -LiteralPath (Join-Path $tgt '.claude/settings.json') -PathType Leaf)) {
    # Settings equal to the release's own (line endings aside: a core.autocrlf checkout
    # rewrites them) were written by an earlier run of this update; saving them again would replace the
    # consumer's settings in the existing backup. So are the settings an earlier run wrote with the team's own keys
    # carried into them, unless carrying them again would not keep all of them. Unreadable settings are backed up as before.
    # The team's keys are read from the file as it is, never from the backup, which may belong to another branch or an earlier run.
    $settingsBackupAt = '.claude/.state/settings.json.pre-update'
    try { $currentBytes = [IO.File]::ReadAllBytes((Join-Path $tgt '.claude/settings.json')); $currentSettings = Get-LfSha256 -Bytes $currentBytes }
    catch { $currentBytes = $null; $currentSettings = $null }
    $shippedBytes = [IO.File]::ReadAllBytes((Join-Path $src '.claude/settings.json'))
    $backupPresent = Test-Path -LiteralPath (Join-Path $tgt $settingsBackupAt) -PathType Leaf
    $currentIsRelease = [bool]$currentSettings -and ($currentSettings -ceq (Get-LfSha256 -Bytes $shippedBytes))
    # Settings equal to the release's own hold nothing of the team's. Any other file is merged with the release's;
    # that merge is the one write of the file, so an interrupted run leaves the old file or the merged one.
    if (-not $currentIsRelease -and $ordinaryApplyPaths.Contains('.claude/settings.json')) {
        # The release the stamp names, whose hook entries the team's framework entries are compared with (Get-SjEditNotices).
        $settingsReference = [pscustomobject]@{
            Template = $(if ($installedStamp.template -is [string] -and $installedStamp.template.Length -gt 0) { $installedStamp.template } else { [string]$incomingStamp.template })
            Version = $installedVersion; Known = ((Compare-ReleaseVersion -Left $installedVersion -Right $incomingVersion) -le 0)
        }
        $settingsCarry = Get-SettingsCarryPlan -ConsumerBytes $currentBytes -ShippedBytes $shippedBytes -BackupRelative $settingsBackupAt -Reference $settingsReference
        foreach ($line in $settingsCarry.Lines) { $settingsMessages.Add($line) }
    }
    $keepBackup = $backupPresent -and $currentIsRelease
    if ($backupPresent -and -not $currentIsRelease -and $null -ne $currentBytes -and -not ($null -ne $settingsCarry -and $settingsCarry.Declined)) {
        $keepBackup = Test-SettingsAreReleasePlusTeam -CurrentBytes $currentBytes -ShippedBytes $shippedBytes
    }
    if ($keepBackup) {
        $settingsBackupKept = $true
        $settingsKeptWithTeam = -not $currentIsRelease
    } else {
        $settingsBackupRelative = $settingsBackupAt
        [void](Add-PlannedWrite -Relative $settingsBackupRelative)
    }
}
# Releases before 0.99.0 wrote hook commands that run Windows PowerShell 5.1 (powershell, not pwsh) on a machine without pwsh;
# this release writes pwsh ones only. Said once, so that every machine and CI agent gets PowerShell 7; nothing else rests on it.
function Test-HooksRunWindowsPowerShell {
    param([AllowNull()][byte[]]$Bytes)
    if ($null -eq $Bytes) { return $false }
    try {
        $text = [Text.UTF8Encoding]::new($false, $true).GetString($Bytes)
        if ($text.Length -gt 0 -and $text[0] -ceq [char]0xFEFF) { $text = $text.Substring(1) }
        $hooks = @(($text | ConvertFrom-Json -ErrorAction Stop).PSObject.Properties | Where-Object { $_.Name -ceq 'hooks' })
    } catch { return $false }
    if ($hooks.Count -ne 1) { return $false }
    # Only a command's interpreter counts: each entry's "shell": "powershell" names Claude Code's shell, not the PowerShell it runs.
    # Only the framework's commands count: an entry of the team's own, carried as it is, keeps its interpreter.
    $pending = New-Object System.Collections.Generic.Stack[object]
    $pending.Push($hooks[0].Value)
    while ($pending.Count -gt 0) {
        $value = $pending.Pop()
        if ($null -eq $value -or $value -is [string] -or $value -is [ValueType]) { continue }
        if ($value -is [Array]) { foreach ($item in $value) { $pending.Push($item) }; continue }
        foreach ($property in $value.PSObject.Properties) {
            if ($property.Name -ceq 'command' -and $property.Value -is [string]) {
                if ($script:SjFrameworkCommands.Contains($property.Value) -and $property.Value -match '(?i)(?:^|[\s;&|(''"\\/])powershell(?:\.exe)?(?=$|[\s;&|)''"])') { return $true }
            } else { $pending.Push($property.Value) }
        }
    }
    return $false
}
if ($updateMode) {
    $previousSettingsBytes = $null
    try { $previousSettingsBytes = [IO.File]::ReadAllBytes((Join-Path $tgt '.claude/settings.json')) } catch { $previousSettingsBytes = $null }
    if (Test-HooksRunWindowsPowerShell -Bytes $previousSettingsBytes) {
        $settingsMessages.Add("NOTICE: .claude/settings.json ran the framework's hooks under Windows PowerShell 5.1; it now runs them under PowerShell 7 (pwsh). Every machine and CI agent that uses Claude Code or runs the framework's checks in this repository needs PowerShell 7.")
    }
}

# Which shipped paths do the target's own ignore rules hide? A plain check-ignore never reports a
# tracked path, and shipped paths hold no glob characters, so it reads them literally. Paths go as
# arguments: Windows PowerShell appends a CR to lines piped to --stdin. $null: Git could not answer;
# $script:IgnoreUnanswered then says whether that happened inside a work tree.
$script:IgnoreUnanswered = $false
function Get-IgnoredShippedPaths {
    $git = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
    $routed = @(@('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE') | Where-Object { [Environment]::GetEnvironmentVariable($_, 'Process') }).Count -gt 0
    if ($git.Count -eq 0 -or $routed) { return $null }
    $gitPath = [string]$git[0].Source
    $inside = Invoke-GitText -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--is-inside-work-tree')
    if (-not ($inside.Started -and $inside.ExitCode -eq 0 -and $inside.Output -ceq 'true')) { return $null }
    $query = $null
    # No release ships a CLAUDE.md from 1.0.0, but a team's own is archived like a colliding original, so its ignore rules are asked too.
    $askedPaths = @($incomingPaths) + @('CLAUDE.md', '.claude/CLAUDE.md')
    if (@($askedPaths | Where-Object { $_ -match '[\[\]*?]' }).Count -eq 0) {
        $query = Invoke-GitText -GitPath $gitPath -Arguments (@('-C', $tgt, 'check-ignore', '--') + $askedPaths)
    }
    if ($null -eq $query -or -not $query.Started -or $query.ExitCode -notin @(0, 1)) { $script:IgnoreUnanswered = $true; return $null }
    # The comma keeps "nothing ignored" an empty array; returned bare it would arrive as $null.
    return , @($query.Output -split "`n" | Where-Object { $_ -cin $askedPaths })
}
$ignoredShippedPaths = Get-IgnoredShippedPaths
# A colliding original the consumer had gitignored, or a tracked one whose local changes Git is told not to see
# (skip-worktree or assume-unchanged, which check-ignore never reports), is one developer's content and may hold a key.
# Its archive stays out of Git through docs/pre-adoption/.gitignore, written before the first move.
$keptOutEntries = @()
$archiveSkipped = $null
if ($adoptMode) {
    $archiveSkipped = Get-GitSkippedFiles
    $keptOutEntries = @($archivePlan | Where-Object { ($null -ne $ignoredShippedPaths -and $_.OriginalRelative -cin $ignoredShippedPaths) -or
        ($null -ne $archiveSkipped -and $archiveSkipped.Contains($_.OriginalRelative)) })
}
$archiveIgnoreRelative = 'docs/pre-adoption/.gitignore'
if ($keptOutEntries.Count -gt 0) { [void](Add-PlannedWrite -Relative $archiveIgnoreRelative) }
# Every copy an update saves goes below .claude/framework-update-backup/, and none needs committing: a file the last
# commit holds as it is on disk is not copied (Get-HeadHeldCommit), and an ignored one must not leak. Deciding per copy what Git may see lost three times (a
# copied '!' rule, the console's code page, an attribute filter), so the folder's .gitignore ends with '*' (Get-BackupKeepOut),
# and Git is asked after the last copy whether anything there is still committable. A file Git already tracks there stays
# tracked, so it is counted on every update. The copies an earlier update left where Git could commit them are the
# status records the dirty-tree check passed over, which -WhatIf reads here instead.
$backupRelative = '.claude/framework-update-backup'
$backupIgnoreRelative = "$backupRelative/.gitignore"
$backupResidue = @(); $backupTracked = 0; $backupKeepOut = $null; $savesIntoBackup = $false; $statusGitPath = $null
# Git as the status reads below use it, an install's ignore-file rewrite included.
$statusGit = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1)
if ($statusGit.Count -gt 0) { $statusGitPath = [string]$statusGit[0].Source }
if ($updateMode -and -not $Reinstall) {
    $statusRouted = @(@('GIT_DIR', 'GIT_WORK_TREE', 'GIT_COMMON_DIR', 'GIT_INDEX_FILE') | Where-Object { [Environment]::GetEnvironmentVariable($_, 'Process') }).Count -gt 0
    if ($WhatIf -and $statusGitPath -and -not $statusRouted) { $script:TargetStatus = Get-TargetStatus -GitPath $statusGitPath }
    if ($null -ne $script:TargetStatus) { $backupResidue = Get-BackupResidue -Status $script:TargetStatus }
    # The list is the keep-out, not a copy.
    $trackedSet = Get-BackupTracked
    $backupTracked = @($trackedSet | Where-Object { $_ -ine $backupIgnoreRelative }).Count
    $savesIntoBackup = ($updateBackups.Count + $skillBackupPlan.Count + $backupResidue.Count) -gt 0 -or ($null -ne $layoutMove -and ($layoutMove.ClaudeBackup -or $layoutMove.BackupAgents))
    if ($savesIntoBackup) {
        $backupKeepOut = Get-BackupKeepOut
        # Found here, before any change, so this refusal's "Nothing was changed" is true.
        if ($backupKeepOut.State -eq 'unwritable') {
            [Console]::Error.WriteLine("ERROR: Refusing update: $backupIgnoreRelative cannot be written ($($backupKeepOut.Reason)), and this update must end it with '*' before saving any copy below it. Make it writable (clear its read-only attribute, for one), then re-run the update. Nothing was changed.")
            exit 3
        }
        if ($backupKeepOut.State -eq 'write') { [void](Add-PlannedWrite -Relative $backupIgnoreRelative) }
    }
}

$adoptionMarkerRelative = $null
if ($writesAdoptionMarker) { $adoptionMarkerRelative = '.claude/adoption-pending.json'; [void](Add-PlannedWrite -Relative $adoptionMarkerRelative) }
$modeName =if ($Reinstall) { 'reinstall' } elseif ($updateMode) { 'update' } elseif ($adoptMode) { 'brownfield' } else { 'greenfield' }
if ($reinstallLayoutNote) { Write-Output "  $reinstallLayoutNote" }
if ($layoutMessage) { Write-Output "  $layoutMessage" }
foreach ($message in $instructionMessages) { Write-Output "  $message" }
foreach ($message in $saveMessages) { Write-Output "  $message" }
foreach ($message in $settingsMessages) { Write-Output "  $message" }
# An update copies every framework file again. One whose text already equals the release's file (line endings aside, as
# a core.autocrlf checkout's differ), or for the settings the file this update writes, is listed as unchanged, so a
# replace line names a file whose text may change: a release's change, or a team's edit this update writes over. A file
# that cannot be read, and one written in another form than the release's (a SKILL.md with the team's exemplar line, a
# manifest without the team's skill files, an ignore file with kept lines below its marker), stays a replace.
$unchangedPlan = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
if ($updateMode -and -not $Reinstall) {
    foreach ($relative in $ordinaryApplyPaths) {
        $exemplarSkill = [regex]::Match($relative, '^\.claude/skills/([^/]+)/SKILL\.md$')
        if (-not $replacePlan.Contains($relative) -or ($exemplarSkill.Success -and $skillExemplars.ContainsKey($exemplarSkill.Groups[1].Value)) -or
            ($relative -ceq 'framework-ownership.json' -and $teamSkillPaths.Count -gt 0)) { continue }
        try {
            $leaves = Join-Path $src $relative
            [byte[]]$leftBytes = $null
            if ($relative -ceq '.claude/settings.json') {
                # The merge with the team's keys.
                if ($null -ne $settingsCarry -and $null -ne $settingsCarry.Bytes) { $leftBytes = $settingsCarry.Bytes }
            }
            if ($null -eq $leftBytes) { $leftBytes = [IO.File]::ReadAllBytes($leaves) }
            if ((Get-LfSha256 -Bytes ([IO.File]::ReadAllBytes((Get-ContainedTargetPath -Relative $relative)))) -cne (Get-LfSha256 -Bytes $leftBytes)) { continue }
        } catch { continue }
        [void]$replacePlan.Remove($relative); [void]$unchangedPlan.Add($relative)
    }
}
Write-Output "OPERATION-PLAN schema=1 mode=$modeName"
foreach ($category in @(
    [pscustomobject]@{ Name = 'create'; Values = $createPlan },
    [pscustomobject]@{ Name = 'replace'; Values = $replacePlan },
    [pscustomobject]@{ Name = 'unchanged'; Values = $unchangedPlan },
    [pscustomobject]@{ Name = 'preserve'; Values = $preservePlan },
    [pscustomobject]@{ Name = 'archive'; Values = @($archivePlan | ForEach-Object { $_.Relative }) },
    [pscustomobject]@{ Name = 'delete'; Values = @($deletePlan) + @($skillDeletePlan) + @($reinstallSweep) + @(if ($claudeRemoval) { $claudeRemoval.Relative }) + @(if ($layoutMove -and -not $bridgeBlocked) { 'CLAUDE.md' }) + @(if ($copilotRemoval) { $copilotRemoval.Relative }) + @($githubSkillRemovals | ForEach-Object { $_.Relative }) }
)) {
    foreach ($relative in @($category.Values | Sort-Object -Unique)) { Write-Output "PLAN $($category.Name) $relative" }
}
if ($WhatIf) {
    # Exit 4, as the real run: a preview that exits 0 reads as a go-ahead to a script or an agent that sees only the exit code.
    if ($script:DryRunRefusal.Count -gt 0) {
        foreach ($text in $script:DryRunRefusal) { [Console]::Error.WriteLine("dry run: the real run would refuse: $text") }
        [Console]::Error.WriteLine('Dry run stopped; target was not modified.')
        exit 4
    }
    Write-Output 'Dry run complete; target was not modified.'; exit 0
}
# What Git ignores below each ignore file this update rewrites, asked before the first change; checked after the last.
$ignoredBefore = @{}
if ($null -ne $script:TargetStatus) {
    foreach ($rewrite in $ignoreRewrites) { $ignoredBefore[$rewrite.Relative] = Get-UntrackedStatusPaths -GitPath $statusGitPath -Prefix $script:TargetStatus.Prefix -Folder $rewrite.Folder -Code '!!' }
}

# Freeze every brownfield candidate's raw pre-move identity and provenance BEFORE the first move.
# A read failure here is an examination failure, not an empty inventory: stop before mutating.
$archiveEvidence = New-Object System.Collections.Generic.List[object]
$archiveBaselineRevision = $null
$archiveInventoryIdentity = $null
$archiveInventoryComplete = $true
if ($writesAdoptionMarker) {
    $archiveBaselineRevision = Get-AdoptionArchiveBaselineRevision
    foreach ($entry in $archivePlan) {
        try {
            $archiveEvidence.Add((New-AdoptionArchiveEvidence -OriginalRelative $entry.OriginalRelative -DestinationRelative $entry.Relative))
        } catch {
            [Console]::Error.WriteLine("ERROR: Refusing $(if ($Reinstall) { 'reinstall' } else { 'brownfield install' }): could not capture pre-move evidence for '$($entry.OriginalRelative)': $($_.Exception.Message)$(if ($Reinstall) { ' Nothing was changed.' })")
            exit 3
        }
    }
    $archiveInventoryIdentity = New-AdoptionInventoryIdentity -Entries $archiveEvidence.ToArray()
}

function Write-AdoptionMarker {
    param([Parameter(Mandatory = $true)][bool]$InventoryComplete)
    $marker = [ordered]@{
        installedAt       = (Get-Date).ToString('yyyy-MM-dd')
        detectedArtifacts = $detected
        # Legacy readers see only completed moves. The complete frozen inventory lives in
        # archiveIntegrity.entries from before the first mutation.
        archivedOriginals = @($archiveEvidence | Where-Object { $_.verified } | ForEach-Object { [string]$_.destination })
        archiveIntegrity  = [ordered]@{
            schemaVersion   = 1
            inventoryStatus = $(if ($InventoryComplete) { 'complete' } else { 'failed' })
            # baselineRevision is the committed-install HEAD (the pre-install revision) — an
            # immutable anchor for the whole inventory. Each entry's own provenanceRevision is the
            # commit that last touched THAT original path, used to attribute its author/history.
            baselineRevision = $archiveBaselineRevision
            capturedAt      = (Get-Date).ToString('yyyy-MM-dd')
            entries         = @($archiveEvidence | ForEach-Object { [pscustomobject]$_ })
            inventoryIdentity = $archiveInventoryIdentity
        }
        nextStep          = '/adopt - a developer types it in a session, OR an agent runs it headless (read .claude/commands/adopt.md and follow its Headless mode with a --headless directive). Headless prepares an adopt-ai-framework PR branch for human review; it does not auto-merge discovered content.'
        _comment          = $(if ($Reinstall) { 'Written by the framework installer because -Reinstall moved an older release''s instruction files to docs/pre-adoption/.' } else { 'Written by the framework installer because pre-existing AI tooling was detected.' }) + ' Consolidate it with /adopt - NOT /bootstrap. /adopt keeps this marker through archive and merge work, verifies and copies it for recovery, deletes it only immediately before the Phase-7 bootstrap, and restores it if completion fails.'
    }
    $markerPath = Join-Path $tgt '.claude/adoption-pending.json'
    $markerParent = Split-Path -Parent $markerPath
    New-Item -ItemType Directory -Force -Path $markerParent | Out-Null
    $temporary = Join-Path $markerParent ('.adoption-pending-' + [guid]::NewGuid().ToString('N') + '.tmp')
    $backup = Join-Path $markerParent ('.adoption-pending-' + [guid]::NewGuid().ToString('N') + '.bak')
    try {
        [IO.File]::WriteAllText($temporary, ($marker | ConvertTo-Json -Depth 10), [Text.UTF8Encoding]::new($false))
        if (Test-Path -LiteralPath $markerPath -PathType Leaf) {
            [IO.File]::Replace($temporary, $markerPath, $backup)
        } else {
            Move-Item -LiteralPath $temporary -Destination $markerPath
        }
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue }
    }
}

# Stop at the first failed delete, before any copy, and put back what this run already deleted: the
# tree is then unchanged (a Git target stays clean) and the old ownership manifest, the deletion
# authority, is still there, so a plain re-run finishes the job.
$retiredDeleted = New-Object System.Collections.Generic.List[object]
foreach ($relative in $deletePlan) {
    $retiredPath = Get-ContainedTargetPath -Relative $relative
    try {
        $retiredBytes = [IO.File]::ReadAllBytes($retiredPath)
        Remove-Item -Force -LiteralPath $retiredPath -ErrorAction Stop
    } catch {
        [Console]::Error.WriteLine("ERROR: Could not delete retired framework file '$relative': $($_.Exception.Message)")
        $notRestored = 0
        foreach ($done in $retiredDeleted) {
            try { [IO.File]::WriteAllBytes($done.Path, $done.Bytes) }
            catch {
                $notRestored++
                [Console]::Error.WriteLine("  Deleted and could not be put back: '$($done.Relative)': $($_.Exception.Message). Restore it from Git (git checkout -- <path>) before re-running.")
            }
        }
        if (-not $notRestored) { [Console]::Error.WriteLine('  Any retired file this run had already deleted was put back with its original content.') }
        [Console]::Error.WriteLine('  Resolve the cause above, then re-run the installer.')
        exit 3
    }
    $retiredDeleted.Add([pscustomobject]@{ Relative = $relative; Path = $retiredPath; Bytes = $retiredBytes })
}
foreach ($done in $retiredDeleted) { Write-Output "  retired: $($done.Relative)" }
# Every re-run a stop below prints needs each override this run was given, or it exits 4. -RemoveLeftovers is carried only
# after a plain update: a stopped first or brownfield install can re-run as an update, where the switch would remove a file
# this run's own NOTE said would stay, and on a reinstall this run said the switch removes nothing.
$rerunOverrides = ''
foreach ($override in @(@('-AllowDowngrade', $AllowDowngrade), @('-AllowOutdated', $AllowOutdated), @('-AllowStackChange', $AllowStackChange), @('-RemoveLeftovers', ($RemoveLeftovers -and $updateMode -and -not $Reinstall)))) { if ($override[1]) { $rerunOverrides += " $($override[0])" } }
# -Reinstall sweep: before the settings step and every copy. Nothing is put back on a failure; the commit holds every
# deleted file, and the message says how to restore them.
if ($Reinstall) {
    $sweepParents = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($relative in $reinstallSweep) {
        $sweepPath = Get-ContainedTargetPath -Relative $relative
        try { Remove-Item -Force -LiteralPath $sweepPath -ErrorAction Stop }
        catch {
            [Console]::Error.WriteLine("ERROR: Could not delete '$relative': $($_.Exception.Message). Every file this reinstall deleted is in commit ${reinstallCommit}: restore them with  git -C $(& $quote $tgt) checkout $reinstallCommit -- .  then re-run with -Reinstall$rerunOverrides.")
            exit 3
        }
        Write-Output "  removed: $relative"
        [void]$sweepParents.Add((Split-Path -Parent $sweepPath))
    }
    # Now-empty folders go, from each deleted file's parent upward, never the target itself, a link, or a folder with an entry.
    $targetPrefix = $tgt.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    foreach ($parentDir in $sweepParents) {
        $emptyDir = $parentDir
        while ($emptyDir -and $emptyDir.StartsWith($targetPrefix, [StringComparison]::OrdinalIgnoreCase)) {
            $emptyItem = Get-Item -Force -LiteralPath $emptyDir -ErrorAction SilentlyContinue
            if ($null -eq $emptyItem -or -not $emptyItem.PSIsContainer -or (Test-IsLinkEntry $emptyItem)) { break }
            $hasEntry = $false
            try { foreach ($unused in [IO.Directory]::EnumerateFileSystemEntries($emptyDir)) { $hasEntry = $true; break } } catch { break }
            if ($hasEntry) { break }
            try { [IO.Directory]::Delete($emptyDir, $false) } catch { break }
            $emptyDir = Split-Path -Parent $emptyDir
        }
    }
}
# A reinstall archives after its sweep, so a stop below is recovered from the commit, as the sweep's is.
# Single-quoted, as Stop-IncompleteCopy's line, so a '$' in the path is not expanded when the line is pasted into PowerShell.
$archiveRecovery = if ($Reinstall) { "Every file this reinstall deleted or moved is in commit ${reinstallCommit}: restore them with  git -C $(& $quote $tgt) checkout $reinstallCommit -- .  , delete the files this run created that git status lists as untracked, then re-run with -Reinstall$rerunOverrides." } else { $null }
$archiveEvidenceByDest = @{}
foreach ($ev in $archiveEvidence) { $archiveEvidenceByDest[[string]$ev.destination] = $ev }
if ($writesAdoptionMarker) {
    # Persist the complete frozen inventory before the first source/archive mutation. If this
    # write cannot happen, do not begin a move whose provenance receipt could be lost.
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $tgt '.claude/adoption-pending.json')) | Out-Null
        Write-AdoptionMarker -InventoryComplete $true
    } catch {
        if ($archiveRecovery) { [Console]::Error.WriteLine("ERROR: Could not write .claude/adoption-pending.json before moving the instruction files: $($_.Exception.Message). $archiveRecovery") }
        else { [Console]::Error.WriteLine("ERROR: Refusing brownfield install: could not persist the complete pre-move archive inventory: $($_.Exception.Message)") }
        exit 3
    }
}
if ($keptOutEntries.Count -gt 0) {
    # Written before any move, so an interrupted run never leaves a committable archive behind.
    try {
        $archiveIgnorePath = Get-ContainedTargetPath -Relative $archiveIgnoreRelative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $archiveIgnorePath) | Out-Null
        $archiveIgnoreText = if (Test-Path -LiteralPath $archiveIgnorePath -PathType Leaf) { [IO.File]::ReadAllText($archiveIgnorePath) } else { '' }
        $archiveIgnoreLines = @($archiveIgnoreText -split '\r?\n')
        $archiveIgnoreNew = @($keptOutEntries | ForEach-Object { '/' + $_.Relative.Substring('docs/pre-adoption/'.Length) } | Where-Object { $_ -cnotin $archiveIgnoreLines })
        if ($archiveIgnoreNew.Count -gt 0) {
            $separator = if ($archiveIgnoreText.Length -gt 0 -and -not $archiveIgnoreText.EndsWith("`n")) { "`n" } else { '' }
            [IO.File]::AppendAllText($archiveIgnorePath, $separator + ($archiveIgnoreNew -join "`n") + "`n", [Text.UTF8Encoding]::new($false))
        }
    } catch {
        [Console]::Error.WriteLine("ERROR: Refusing brownfield install: could not write $archiveIgnoreRelative before archiving gitignored originals: $($_.Exception.Message)")
        exit 3
    }
}
# An ignore file this install rewrites last is archived by copy, so the team's rules stay in place until that write.
$archiveByCopy = @($ignoreRewrites | ForEach-Object { $_.Relative })
foreach ($entry in $archivePlan) {
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $entry.Destination) | Out-Null
        if ($archiveByCopy -ccontains $entry.OriginalRelative) { Copy-Item -LiteralPath $entry.Original -Destination $entry.Destination }
        else { Move-Item -LiteralPath $entry.Original -Destination $entry.Destination }
    } catch {
        $archiveInventoryComplete = $false
        try { if ($writesAdoptionMarker) { Write-AdoptionMarker -InventoryComplete $false } } catch { [Console]::Error.WriteLine("ERROR: Could not update the frozen archive inventory after move failure: $($_.Exception.Message)") }
        [Console]::Error.WriteLine("ERROR: $(if ($Reinstall) { 'Archive' } else { 'Brownfield archive' }) move failed for '$($entry.OriginalRelative)' -> '$($entry.Relative)': $($_.Exception.Message)")
        [Console]::Error.WriteLine($(if ($archiveRecovery) { "  $archiveRecovery" } else { '  The complete pre-move inventory was written before archive mutation; originals not yet moved are untouched. Recover manually, then re-run.' }))
        exit 3
    }
    $ev = $archiveEvidenceByDest[[string]$entry.Relative]
    $movedBytes = $null
    try { $movedBytes = [IO.File]::ReadAllBytes($entry.Destination) } catch { $movedBytes = $null }
    $verdict = 'CANT-VERIFY'
    if ($null -ne $movedBytes) {
        $verdict = if ([int64]$movedBytes.LongLength -eq [int64]$ev.byteLength -and (Get-Sha256Hex -Bytes $movedBytes) -ceq [string]$ev.sha256) { 'PASS' } else { 'CORRUPTION' }
    }
    if ($verdict -eq 'PASS') {
        $ev.verified = $true
        $archived += $entry.Relative
        try { if ($writesAdoptionMarker) { Write-AdoptionMarker -InventoryComplete $true } } catch {
            [Console]::Error.WriteLine("ERROR: Archive '$($entry.OriginalRelative)' passed byte verification but progress could not be persisted: $($_.Exception.Message)")
            [Console]::Error.WriteLine($(if ($archiveRecovery) { "  $archiveRecovery" } else { '  The earlier frozen inventory remains on disk with this entry unverified; do not continue or rebaseline it.' }))
            exit 3
        }
        Write-Output "  archived: $($entry.OriginalRelative) -> $($entry.Relative) (pre/post-move bytes verified)"
    } else {
        $archiveInventoryComplete = $false
        if ($writesAdoptionMarker) { Write-AdoptionMarker -InventoryComplete $false }
        [Console]::Error.WriteLine("ERROR: $(if ($Reinstall) { 'Archive' } else { 'Brownfield archive' }) integrity check failed for '$($entry.OriginalRelative)' -> '$($entry.Relative)': $verdict.")
        [Console]::Error.WriteLine("  Verified moves before the failure: $(if ($archived.Count) { $archived -join ', ' } else { '(none)' }).")
        [Console]::Error.WriteLine($(if ($archiveRecovery) { "  $archiveRecovery" } else { '  Nothing was rolled back, re-hashed, or overwritten; originals not yet moved are untouched. Recover the archives manually, then re-run.' }))
        exit 3
    }
}
# Asked of Git after the moves: a rule beside an archive, or one of the team's, could still re-include a kept-out archive.
$keptOutLeaks = @()
if ($keptOutEntries.Count -gt 0 -and $statusGitPath -and $null -ne $script:TargetStatus) {
    $keptOutLeaks = @($keptOutEntries | Where-Object {
        $probe = Invoke-GitText -GitPath $statusGitPath -Arguments @('-C', $tgt, 'check-ignore', '-q', '--no-index', '--', $_.Relative)
        -not ($probe.Started -and $probe.ExitCode -eq 0) })
}
if ($settingsBackupRelative) {
    $settingsBackup = Get-ContainedTargetPath -Relative $settingsBackupRelative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $settingsBackup) | Out-Null
    Copy-Item -Force -LiteralPath (Join-Path $tgt '.claude/settings.json') -Destination $settingsBackup
    Write-Output "  saved pre-update settings: $settingsBackupRelative"
} elseif ($settingsBackupKept) {
    Write-Output "  kept the earlier pre-update settings backup: .claude/.state/settings.json.pre-update (.claude/settings.json is already this framework's own$(if ($settingsKeptWithTeam) { ', beside the keys of yours an earlier run carried into it' }))."
}
# The folder's '*' is written before the first copy into it, the skill backup's included; a linked list never is.
if ($savesIntoBackup -and $backupKeepOut.State -eq 'write') {
    try { Write-BackupKeepOut -Bytes $backupKeepOut.Bytes } catch {
        [Console]::Error.WriteLine("ERROR: Could not write $backupIgnoreRelative before saving any copy below it: $($_.Exception.Message)")
        [Console]::Error.WriteLine('  No file this update saves first was saved or overwritten. Resolve the cause above, then re-run the installer; in a Git target add -AllowDirtyTree, since the changes Git now shows are this run''s own.')
        exit 3
    }
}
if ($skillBackupPlan.Count -gt 0) {
    $backupIncomplete = Get-ContainedTargetPath -Relative $backupIncompleteRelative
    $backupAt = $backupIncompleteRelative
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupIncomplete) | Out-Null
        [IO.File]::WriteAllText($backupIncomplete, "This skill backup is unfinished; the next framework update takes it again.`n")
        foreach ($entry in $skillBackupPlan) {
            $backupAt = $entry.SourceRelative
            $destination = Get-ContainedTargetPath -Relative $entry.Relative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
            Copy-Item -Force -LiteralPath $entry.Source -Destination $destination -ErrorAction Stop
        }
        $backupAt = $backupIncompleteRelative
        Remove-Item -Force -LiteralPath $backupIncomplete -ErrorAction Stop
    } catch {
        [Console]::Error.WriteLine("ERROR: Could not finish the one-time skill backup at '$backupAt': $($_.Exception.Message)")
        [Console]::Error.WriteLine('  No skill was overwritten, and the next run takes the backup again. Resolve the cause above (usually a program holding a file open), then re-run the installer; in a Git target add -AllowDirtyTree, since the changes Git now shows are this run''s own.')
        exit 3
    }
}
foreach ($entry in $updateBackups) {
    try {
        $destination = Get-ContainedTargetPath -Relative $entry.Relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        # A framework file read beside another program's handle is written from the bytes read; Copy-Item would not share.
        if ($null -ne $entry.PSObject.Properties['Bytes']) {
            $stream = [IO.File]::Open($destination, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try { $stream.Write($entry.Bytes, 0, $entry.Bytes.Length) } finally { $stream.Dispose() }
        } else { Copy-Item -LiteralPath $entry.Source -Destination $destination -ErrorAction Stop }
    } catch {
        [Console]::Error.WriteLine("ERROR: Could not save '$($entry.Relative)' before replacing the file it copies: $($_.Exception.Message)")
        [Console]::Error.WriteLine('  That file was not overwritten. Resolve the cause above, then re-run the installer; in a Git target add -AllowDirtyTree, since the changes Git now shows are this run''s own.')
        exit 3
    }
}
# A team's ignore file the update rewrites is written last, after every other write and deletion, so a step that fails
# before it leaves the team's rules in place and the next run asks Git what they ignore.
$ignoreLast = @($ignoreRewrites | ForEach-Object { $_.Relative })
# An update copies the version stamp after every other file (below, before the ignore rewrites): written early, a copy
# stopped by a held file would leave a stamp naming this release over the old scripts, and the re-run would be refused as a
# dirty tree. An install keeps it at its manifest position: with no stamp a re-run reads the files already copied as
# existing AI tooling, and archives the framework's own files as a brownfield install.
$stampRelative = '.claude/framework-version.json'
$stampLast = [bool]$updateMode
$applyWritten = 0
function Stop-IncompleteCopy {
    param([string]$Relative, [string]$Reason, [int]$Written)
    # A greenfield install ran no Git preflight, so its re-run line adds -AllowDirtyTree only when it was given: what Git shows may be the team's own.
    $greenfield = -not $updateMode -and -not $adoptMode
    $flags = $(if ($greenfield -and -not $AllowDirtyTree) { '' } else { ' -AllowDirtyTree' }) + $rerunOverrides
    $rerun = "re-run  $followUpPowerShell $(& $quote $PSCommandPath)$flags $(& $quote $tgt)"
    if ($greenfield) {
        # With the stamp written the re-run is an update: its Done block is the update's, not /bootstrap's hand-off, and a Git tree holding the copies is dirty to it.
        $rerun += '  (that run reports itself as an update, but the next step is still /bootstrap, and docs-sync-check fails until it has run). This installer did not check your Git tree before it ran, so the changes Git now shows are this run''s copies and may include changes of your own: review git status first'
        if (-not $AllowDirtyTree) { $rerun += '. In a Git repository the update refuses uncommitted changes (exit 4); add -AllowDirtyTree only after that review' }
    } else { $rerun += "  (the changes Git now shows are this run's own)" }
    $stampNote = ''
    if ($stampLast) { $stampNote = ' and the version stamp, which an update writes last, was not' }
    # A brownfield re-run with no stamp reads the files copied so far as an existing setup and archives them. A greenfield one is a
    # greenfield again: the manifest puts the stamp before every adoption signal (UpdateDelivery2.Tests.ps1, D4), so a plain re-run is the remedy.
    $stampWritten = $stampLast -or (Test-Path -LiteralPath (Get-ContainedTargetPath -Relative $stampRelative) -PathType Leaf)
    $again = if ($stampWritten) { $rerun }
        elseif ($greenfield) { "re-run the installer$(if ($rerunOverrides) { " with$rerunOverrides" })" }
        else { "delete the files this run copied into the target (a re-run would read them as an existing setup and archive them), then re-run the installer" }
    if ($Reinstall) { $again = "restore the tree with  git -C $(& $quote $tgt) checkout $reinstallCommit -- .  , delete the files this run created that git status lists as untracked (leave .claude/framework-update-backup/, which an earlier update wrote), then re-run with -Reinstall$rerunOverrides" }
    [Console]::Error.WriteLine("ERROR: Could not copy '$Relative': $($Reason.TrimEnd('.', ' ')). $Written of $($ordinaryApplyPaths.Count) framework files were written$stampNote. Resolve the cause (usually a program holding the file open), then $again.")
    exit 3
}
# An active framework SKILL.md whose team copy carries an exemplar line is written once, the release's text with that
# line appended: written bare and given the line by a later step, a stop between the two left a file without it, and
# the re-run had no line to carry. A disabled skill's SKILL.md keeps the later step: its team copy stays in the active
# folder, where a re-run reads the line, until the step after it deletes that folder.
$exemplarWritten = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
function Get-ExemplarCarryBytes {
    param([string]$Relative, [string]$Source)
    $skill = [regex]::Match($Relative, '^\.claude/skills/([^/]+)/SKILL\.md$')
    if (-not $skill.Success -or -not $skillExemplars.ContainsKey($skill.Groups[1].Value) -or $disabledSkillNames.Contains($skill.Groups[1].Value)) { return $null }
    $name = $skill.Groups[1].Value
    # No BOM and one closing LF on every host, as the later step writes.
    $text = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($Source))
    $text = [regex]::Replace($text, '(?m)^For a concrete current instance in this repo, see .+\r?\n?', '')
    return , [Text.UTF8Encoding]::new($false).GetBytes($text.TrimEnd() + "`n`n" + $skillExemplars[$name] + "`n")
}
# Every write from here to the version stamp stops through Stop-IncompleteCopy (exit 3 and the re-run line), not a raw error.
foreach ($entry in $disabledCarryPlan) {
    try {
        $destination = Get-ContainedTargetPath -Relative $entry.Relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -Force -LiteralPath $entry.Source -Destination $destination -ErrorAction Stop
    } catch { Stop-IncompleteCopy -Relative $entry.Relative -Reason $_.Exception.Message -Written $applyWritten }
}
foreach ($relative in $ordinaryApplyPaths) {
    if ($ignoreLast -ccontains $relative -or ($stampLast -and $relative -ceq $stampRelative)) { continue }
    $staged = $null; $copyFailure = $null
    try {
        $destination = Get-ContainedTargetPath -Relative $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        [byte[]]$carryBytes = $null
        if ($relative -ceq '.claude/settings.json' -and $null -ne $settingsCarry -and $null -ne $settingsCarry.Bytes) { $carryBytes = $settingsCarry.Bytes }
        else { $carryBytes = Get-ExemplarCarryBytes -Relative $relative -Source (Join-Path $src $relative) }
        if ($null -ne $carryBytes) {
            # The release's file with the team's own keys or exemplar line in it is this file's one write, staged in the ignored
            # .state folder beside it: the system's temporary folder may be full or unusable, and a copy must not depend on it.
            $staged = Get-ContainedTargetPath -Relative ".claude/.state/$(Split-Path -Leaf $relative).$([guid]::NewGuid().ToString('N')).tmp"
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $staged) | Out-Null
            [IO.File]::WriteAllBytes($staged, $carryBytes)
            Copy-Item -Force -LiteralPath $staged -Destination $destination -ErrorAction Stop
            if ($relative -cne '.claude/settings.json') { [void]$exemplarWritten.Add($relative) }
        } else {
            Copy-Item -Force -LiteralPath (Join-Path $src $relative) -Destination $destination -ErrorAction Stop
        }
    } catch { $copyFailure = $_.Exception.Message }
    finally { if ($staged) { Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue } }
    if ($copyFailure) { Stop-IncompleteCopy -Relative $relative -Reason $copyFailure -Written $applyWritten }
    $applyWritten++
}
# A kept team file is not the framework's, so the manifest leaves it out, written as build.ps1 writes
# it: a later update then finds the path unowned and saves the file before any wrapper replaces it.
if ($teamSkillPaths.Count -gt 0 -and $ordinaryApplyPaths.Contains('framework-ownership.json')) {
    $ownedEntries = @($incoming.Entries | Where-Object { -not $teamSkillPaths.Contains([string]$_.path) })
    $manifestLines = New-Object System.Collections.Generic.List[string]
    $manifestLines.Add('{'); $manifestLines.Add('  "schema-version": 1,'); $manifestLines.Add('  "paths": [')
    for ($i = 0; $i -lt $ownedEntries.Count; $i++) {
        $comma = if ($i -lt $ownedEntries.Count - 1) { ',' } else { '' }
        $pathJson = ([string]$ownedEntries[$i].path).Replace('\', '\\').Replace('"', '\"')
        $manifestLines.Add(('    {{ "path": "{0}", "ownership": "{1}" }}{2}' -f $pathJson, $ownedEntries[$i].ownership, $comma))
    }
    $manifestLines.Add('  ]'); $manifestLines.Add('}')
    try { [IO.File]::WriteAllText((Get-ContainedTargetPath -Relative 'framework-ownership.json'), (($manifestLines -join "`n") + "`n"), [Text.UTF8Encoding]::new($false)) }
    catch { Stop-IncompleteCopy -Relative 'framework-ownership.json' -Reason $_.Exception.Message -Written $applyWritten }
}
foreach ($entry in $disabledIncomingPlan) {
    try {
        $destination = Get-ContainedTargetPath -Relative $entry.Relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -Force -LiteralPath (Join-Path $src $entry.Source) -Destination $destination -ErrorAction Stop
    } catch { Stop-IncompleteCopy -Relative $entry.Relative -Reason $_.Exception.Message -Written $applyWritten }
}
foreach ($name in $skillExemplars.Keys) {
    $base = if ($disabledSkillNames.Contains($name)) { ".claude/disabled-skills/$name" } else { ".claude/skills/$name" }
    if ($exemplarWritten.Contains("$base/SKILL.md")) { continue }
    $newFile = Join-Path $tgt "$base/SKILL.md"
    if (Test-Path -LiteralPath $newFile -PathType Leaf) {
        try {
            $newText = [Text.UTF8Encoding]::new($false, $true).GetString([IO.File]::ReadAllBytes($newFile))
            $newText = [regex]::Replace($newText, '(?m)^For a concrete current instance in this repo, see .+\r?\n?', '')
            # No BOM and one closing LF on every host: Set-Content -Encoding UTF8 added a BOM on 5.1 and a CRLF after this LF on both.
            [IO.File]::WriteAllText($newFile, ($newText.TrimEnd() + "`n`n" + $skillExemplars[$name] + "`n"), [Text.UTF8Encoding]::new($false))
        } catch { Stop-IncompleteCopy -Relative "$base/SKILL.md" -Reason $_.Exception.Message -Written $applyWritten }
    }
}
# A disabled skill's files are already carried to .claude/disabled-skills, so a folder that cannot be
# removed leaves only its active copy to delete by hand. The steps after this one still run and the
# update stops at the end; a re-run is no remedy, since a Git target is dirty by then and refuses it.
$skillsLeftActive = New-Object System.Collections.Generic.List[string]
foreach ($relative in $skillDeletePlan) {
    $path = Get-ContainedTargetPath -Relative $relative
    if (-not (Test-Path -LiteralPath $path)) { continue }
    try { Remove-Item -Recurse -Force -LiteralPath $path -ErrorAction Stop }
    catch {
        [Console]::Error.WriteLine("ERROR: Could not remove the active copy of disabled skill '$relative': $($_.Exception.Message)")
        [Console]::Error.WriteLine("  Its files are kept under .claude/disabled-skills/$(Split-Path -Leaf $relative); resolve the cause above (usually a program holding a file open), then delete $relative by hand.")
        $skillsLeftActive.Add($relative)
    }
}
if ($layoutMove) {
    # Backups first, byte-for-byte; then AGENTS.md; the stub last, so an interrupted run leaves
    # CLAUDE.md un-migrated and a re-run finds AGENTS.md no longer a mirror and stops.
    $backupRoot = '.claude/framework-update-backup/instruction-files'
    $layoutAt = $layoutMove.ClaudeBackup
    try {
        if ($layoutMove.ClaudeBackup) {
            $backupDestination = Get-ContainedTargetPath -Relative $layoutMove.ClaudeBackup
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupDestination) | Out-Null
            Copy-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative 'CLAUDE.md') -Destination $backupDestination -ErrorAction Stop
        }
        $layoutAt = $layoutMove.AgentsBackup
        if ($layoutMove.BackupAgents) {
            Copy-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative 'AGENTS.md') -Destination (Get-ContainedTargetPath -Relative $layoutMove.AgentsBackup) -ErrorAction Stop
        }
        $layoutAt = 'AGENTS.md'
        [IO.File]::WriteAllText((Get-ContainedTargetPath -Relative 'AGENTS.md'), $layoutMove.AgentsText, [Text.UTF8Encoding]::new($layoutMove.HasBom))
        $layoutAt = 'CLAUDE.md'
        if ($bridgeBlocked) {
            # The bridge could not be written, so CLAUDE.md stays Claude Code's route to AGENTS.md and the rules: the two-import stub.
            [IO.File]::WriteAllText((Get-ContainedTargetPath -Relative 'CLAUDE.md'), "@AGENTS.md`n@.github/instructions/framework-rules.instructions.md`n", [Text.UTF8Encoding]::new($false))
        } else {
            # The bridge was written with the other framework files above, so Claude Code reaches AGENTS.md without CLAUDE.md.
            Remove-Item -Force -LiteralPath (Get-ContainedTargetPath -Relative 'CLAUDE.md') -ErrorAction Stop
        }
    } catch { Stop-IncompleteCopy -Relative $layoutAt -Reason $_.Exception.Message -Written $applyWritten }
    $layoutStubNote = if ($bridgeBlocked) { 'CLAUDE.md is now the import stub' } else { 'CLAUDE.md is removed' }
    if ($Reinstall) { Write-Output "  moved: CLAUDE.md -> AGENTS.md; $layoutStubNote (originals in commit $reinstallCommit)." }
    elseif ($layoutMove.ClaudeHeld -or $layoutMove.AgentsHeld) {
        $heldOriginals = @(@(if ($layoutMove.ClaudeHeld) { 'CLAUDE.md' }) + @(if ($layoutMove.AgentsHeld) { 'AGENTS.md' }))
        $copiedOriginals = @(@(if ($layoutMove.ClaudeBackup) { 'CLAUDE.md' }) + @(if ($layoutMove.BackupAgents) { 'AGENTS.md' }))
        Write-Output "  moved: CLAUDE.md -> AGENTS.md; $layoutStubNote (original $($heldOriginals -join ' and ') in commit $(@($layoutMove.ClaudeHeld, $layoutMove.AgentsHeld) | Where-Object { $_ } | Select-Object -First 1)$(if ($copiedOriginals.Count -gt 0) { ", original $($copiedOriginals -join ' and ') in $backupRoot/" }))."
    }
    else { Write-Output "  moved: CLAUDE.md -> AGENTS.md; $layoutStubNote (originals in $backupRoot/)." }
    if ($instructionCleaned.ContainsKey('AGENTS.md')) { Write-Output "  cleaned: AGENTS.md; $($instructionCleaned['AGENTS.md'])." }
}
# The team files the old framework rules are removed from, written in place (the planning probe opened each the same way),
# each from the bytes of its text and its own BOM or none; its original was saved above, or a commit holds it.
foreach ($cleanup in $instructionCleanups) {
    try {
        [byte[]]$cleanBytes = [Text.UTF8Encoding]::new($false).GetBytes($cleanup.Text)
        if ($cleanup.HasBom) { $cleanBytes = [byte[]](@(0xEF, 0xBB, 0xBF) + $cleanBytes) }
        $stream = [IO.File]::Open($cleanup.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        try { $stream.SetLength(0); $stream.Write($cleanBytes, 0, $cleanBytes.Length) } finally { $stream.Dispose() }
    } catch { Stop-IncompleteCopy -Relative $cleanup.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  cleaned: $($cleanup.Relative); $($instructionCleaned[$cleanup.Relative])."
}
# The seeded team files still an earlier release's text, written in place (the planning probe opened each the same way); the
# original was saved above, or a commit holds it.
foreach ($seed in $seedReplacements) {
    try {
        $stream = [IO.File]::Open($seed.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        try { $stream.SetLength(0); $stream.Write($seed.Bytes, 0, $seed.Bytes.Length) } finally { $stream.Dispose() }
    } catch { Stop-IncompleteCopy -Relative $seed.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  replaced: $($seed.Relative) ($($seed.Short))."
}
# The seeded team files with old seed lines, written in place the same way, from the bytes of the text and its own BOM or none.
foreach ($lineWrite in $seedLineWrites) {
    try {
        [byte[]]$lineBytes = [Text.UTF8Encoding]::new($false).GetBytes($lineWrite.Text)
        if ($lineWrite.HasBom) { $lineBytes = [byte[]](@(0xEF, 0xBB, 0xBF) + $lineBytes) }
        $stream = [IO.File]::Open($lineWrite.Path, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        try { $stream.SetLength(0); $stream.Write($lineBytes, 0, $lineBytes.Length) } finally { $stream.Dispose() }
    } catch { Stop-IncompleteCopy -Relative $lineWrite.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  cleaned: $($lineWrite.Relative); updated $($lineWrite.Changed) old template $(if ($lineWrite.Changed -eq 1) { 'line' } else { 'lines' }) ($($lineWrite.Short))."
}
# CLAUDE.md, when it held only the framework's own lines: removed after the bridge was written (the copy loop above) and the
# original was saved (above), or a commit holds it, so a run that stops earlier leaves it and Claude Code never lacks a route.
if ($claudeRemoval) {
    try { Remove-Item -Force -LiteralPath $claudeRemoval.Path -ErrorAction Stop } catch { Stop-IncompleteCopy -Relative $claudeRemoval.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  removed: CLAUDE.md (the framework's import stub; $claudeRemovedNote)."
}
# The retired .github/copilot-instructions.md, removed after its backup was saved above (or a commit holds it).
if ($copilotRemoval) {
    try { Remove-Item -Force -LiteralPath $copilotRemoval.Path -ErrorAction Stop } catch { Stop-IncompleteCopy -Relative $copilotRemoval.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  removed: $($copilotRemoval.Relative) ($copilotRemovedNote)."
}
# The copies under .github/skills the retired sync wrote, removed after their backups were saved above (or a commit holds them).
foreach ($mirror in $githubSkillRemovals) {
    try { Remove-Item -Force -LiteralPath $mirror.Path -ErrorAction Stop } catch { Stop-IncompleteCopy -Relative $mirror.Relative -Reason $_.Exception.Message -Written $applyWritten }
    Write-Output "  removed: $($mirror.Relative) ($($mirror.Short))."
}
# Folders a retired framework path leaves behind, once empty: a scripts/docs-sync-check.ps1 before 0.99.2 failed on an empty
# .github/skills, and an empty skill folder reads as a skill slug. A plain update (never a first install; -Reinstall clears its
# own) removes a folder only when nothing at any depth below it is a file or a link and neither it nor a folder above it is a
# link: each folder above a file this update deleted, and each root the framework retired whole (a folder above a retired path
# under which this release ships nothing), so a folder an earlier update emptied goes too. A folder that holds any file stays.
function Test-EmptyFolderTree {
    param([string]$Path)
    try {
        foreach ($child in @(Get-ChildItem -Force -LiteralPath $Path -ErrorAction Stop)) {
            if ((Test-IsLinkEntry $child) -or -not $child.PSIsContainer) { return $false }
            if (-not (Test-EmptyFolderTree -Path $child.FullName)) { return $false }
        }
    } catch { return $false }
    return $true
}
if ($updateMode -and -not $Reinstall) {
    $folderCandidates = New-Object 'System.Collections.Generic.List[string]'
    $retiredRoots = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($retiredPath in $retirementLedger.Keys) {
        $segments = $retiredPath.Split('/')
        for ($n = 1; $n -lt $segments.Count; $n++) {
            $folder = ($segments[0..($n - 1)]) -join '/'
            if (@($incomingPaths | Where-Object { $_.StartsWith("$folder/", [StringComparison]::Ordinal) }).Count -gt 0) { continue }
            [void]$retiredRoots.Add($folder)
            break
        }
    }
    foreach ($folder in @($retiredRoots | Sort-Object)) { $folderCandidates.Add($folder) }
    foreach ($relative in @(@($retiredDeleted | ForEach-Object { $_.Relative }) + @(if ($copilotRemoval) { $copilotRemoval.Relative }) + @($githubSkillRemovals | ForEach-Object { $_.Relative }))) {
        $segments = $relative.Split('/')
        for ($n = $segments.Count - 1; $n -ge 1; $n--) { $folderCandidates.Add((($segments[0..($n - 1)]) -join '/')) }
    }
    $foldersRemoved = New-Object 'System.Collections.Generic.List[string]'
    foreach ($folder in $folderCandidates) {
        if ($foldersRemoved.Contains($folder) -or @($foldersRemoved | Where-Object { $folder.StartsWith("$_/", [StringComparison]::Ordinal) }).Count -gt 0) { continue }
        if ($folder -match '^(?i)\.git(/|$)' -or $folder -match '^(?i)\.claude/framework-update-backup(/|$)') { continue }
        $folderPath = Get-ContainedTargetPath -Relative $folder
        $folderItem = Get-Item -Force -LiteralPath $folderPath -ErrorAction SilentlyContinue
        if ($null -eq $folderItem -or -not $folderItem.PSIsContainer -or (Get-ReparsePointAncestor -Path $folderPath)) { continue }
        if (-not (Test-EmptyFolderTree -Path $folderPath)) { continue }
        try { Remove-Item -LiteralPath $folderPath -Recurse -Force -ErrorAction Stop; $foldersRemoved.Add($folder) }
        catch { Write-Output "  CANT-VERIFY: the empty folder $folder could not be removed ($($_.Exception.Message.Split([char]10)[0].Trim())); delete it by hand." }
    }
    if ($foldersRemoved.Count -gt 0) {
        Write-Output "  NOTICE: removed $(if ($foldersRemoved.Count -eq 1) { 'an empty folder' } else { "$($foldersRemoved.Count) empty folders" }) on the paths of files the framework retired or of copies this update removed, each holding no file at any depth: $(Join-Names @($foldersRemoved | ForEach-Object { "$_/" }))."
    }
}
# Asked after the last copy: only Git can say none is committable. A target without Git has no commit to keep them from.
if ($savesIntoBackup) {
    # Every path this run wrote a copy to: Git must show none of them, whatever their status code.
    $backupWritten = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $updateBackups) { [void]$backupWritten.Add([string]$entry.Relative) }
    foreach ($entry in $skillBackupPlan) { [void]$backupWritten.Add([string]$entry.Relative) }
    if ($layoutMove) { foreach ($relative in @($layoutMove.ClaudeBackup, $layoutMove.AgentsBackup)) { if ($relative) { [void]$backupWritten.Add($relative) } } }
    $visible = 0
    if ($null -ne $script:TargetStatus) { $visible = Get-BackupVisibleCount -GitPath $statusGitPath -Prefix $script:TargetStatus.Prefix -Written $backupWritten }
    elseif ($backupKeepOut.State -eq 'blocked') { $visible = $null }
    if ($backupKeepOut.State -ne 'blocked' -and $null -ne $visible -and $visible -eq 0) {
        $left = if ($backupResidue.Count -gt 0) { " That covers the $(if ($backupResidue.Count -eq 1) { '1 file' } else { "$($backupResidue.Count) files" }) an earlier update left there where Git could commit $(if ($backupResidue.Count -eq 1) { 'it' } else { 'them' }), which may hold copies of files you had gitignored." } else { '' }
        Write-Output "  kept out of Git: every copy this update saves goes under $backupRelative/, whose .gitignore ends with '*', so Git ignores the whole folder.$left Keep what you need under other paths, then delete the folder."
    } else {
        $why = if ($backupKeepOut.State -eq 'blocked') { "but its .gitignore $($backupKeepOut.Reason), which this update never writes through, so it could not end that list with '*'." } else { "whose .gitignore ends with '*', but" }
        $seen = if ($null -eq $visible) { 'Git could not say what it would commit there.' } else { "Git can still commit $(if ($visible -eq 1) { '1 file' } else { "$visible files" }) there." }
        Write-Output "  CANT-VERIFY: every copy this update saves goes under $backupRelative/, $why $seen Copies there may hold files you had gitignored: do not commit that folder. Keep what you need under other paths, then delete it."
    }
    # A copy of a tracked file Git was told not to see the local changes of holds content no commit holds, and Git treats an
    # ignored file as expendable: checking out a branch that tracks the copy's path overwrites it with exit 0. Each is named.
    $flaggedSources = Get-GitSkippedFiles
    if ($null -ne $flaggedSources -and $flaggedSources.Count -gt 0) {
        $flaggedCopies = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($plan in @($updateBackups, $skillBackupPlan)) {
            foreach ($entry in $plan) { if ($flaggedSources.Contains([string]$entry.SourceRelative)) { [void]$flaggedCopies.Add([string]$entry.Relative) } }
        }
        if ($layoutMove) {
            if ($layoutMove.ClaudeBackup -and $flaggedSources.Contains('CLAUDE.md')) { [void]$flaggedCopies.Add([string]$layoutMove.ClaudeBackup) }
            if ($layoutMove.BackupAgents -and $flaggedSources.Contains('AGENTS.md')) { [void]$flaggedCopies.Add([string]$layoutMove.AgentsBackup) }
        }
        if ($flaggedCopies.Count -gt 0) {
            $copies = [string[]]@($flaggedCopies)
            [Array]::Sort($copies, [StringComparer]::Ordinal)
            $one = $copies.Count -eq 1
            Write-Output "  NOTICE: $(if ($one) { '1 copy' } else { "$($copies.Count) copies" }) this update saved $(if ($one) { 'holds' } else { 'hold' }) local changes Git was told not to see (skip-worktree or assume-unchanged), which no commit holds: $($copies -join ', '). Git treats an ignored file as expendable, so checking out a branch that tracks the same path overwrites $(if ($one) { 'it' } else { 'them' }) without a warning: move $(if ($one) { 'it' } else { 'them' }) out of the repository before you switch branches."
        }
    }
}
# The files an update once copied below the backup folder that the last commit holds as they were on disk.
if ($headHeldSaves.Count + $skillHeld.Count -gt 0) {
    $headCommit = (Get-HeadState).Commit
    Write-Output "  recover from Git: this update saves no copy of a file of yours it replaces or removes when commit $headCommit, HEAD when it ran, holds that file as it was on disk:  git -C $(& $quote $tgt) diff --stat $headCommit  lists what it changed, and  git -C $(& $quote $tgt) checkout $headCommit -- <path>  restores a file."
}
if ($backupTracked -gt 0) {
    Write-Output "  NOTICE: Git tracks $(if ($backupTracked -eq 1) { '1 file' } else { "$backupTracked files" }) under $backupRelative/, which may hold copies of files you had gitignored; '*' hides only what Git does not track yet. Review them, then untrack them with  git rm -r --cached $backupRelative  and commit that. A secret once committed there stays in your Git history: rotate it, or rewrite that history."
}
if ($updateMode) {
    $untouchedContent = @($protected | Where-Object { -not ($_ -ceq 'CLAUDE.md' -and ($claudeRemoval -or -not (Test-Path -LiteralPath (Get-ContainedTargetPath -Relative 'CLAUDE.md')))) -and -not ($layoutMove -and $_ -in @('CLAUDE.md', 'AGENTS.md')) -and -not $instructionCleaned.ContainsKey($_) -and -not $archiveSources.Contains($_) -and -not ($copilotRemoval -and $_ -ceq $copilotRemoval.Relative) -and
        @($seedReplacements | Where-Object Relative -ceq $_).Count -eq 0 -and @($seedLineWrites | Where-Object Relative -ceq $_).Count -eq 0 })
    Write-Output "  consumer-owned content files left untouched ($($untouchedContent -join ', '))."
}
# How many of the things named above the clean-up of old framework text and copies left in place, by kind. Only that clean-up:
# MIGRATION, LAYOUT and the CANT-VERIFY lines about retired files a team changed are not counted here.
if ($updateMode -and -not $Reinstall -and $keptFrameworkText.Count -gt 0) {
    $keptParts = foreach ($kind in $keptFrameworkKinds.Keys) {
        $n = @($keptFrameworkText | Where-Object { $_ -ceq $kind }).Count
        if ($n -gt 0) { "$n $($keptFrameworkKinds[$kind][[int]($n -ne 1)])" }
    }
    Write-Output "  the clean-up of old framework text and copies left $($keptFrameworkText.Count) $(if ($keptFrameworkText.Count -eq 1) { 'item' } else { 'items' }) in place, named above ($(@($keptParts) -join ', ')); each line above that names one says what to do with it."
}

if ($writesAdoptionMarker) {
    # Durable adoption marker: the SessionStart hook warns every new session, and docs-sync-check
    # fails CI, until /adopt completes. It remains through archive and merge work, is verified and
    # copied for recovery, then is removed only immediately before the Phase-7 bootstrap and
    # restored if completion fails. Its archiveIntegrity block carries the frozen raw pre-move
    # digests and provenance /adopt re-verifies across Phase 7.
    Write-AdoptionMarker -InventoryComplete $archiveInventoryComplete
}

# An update's version stamp: the last of the framework's files, so it names this release only once every file above is in place.
if ($stampLast -and $ordinaryApplyPaths.Contains($stampRelative)) {
    try { Copy-Item -Force -LiteralPath (Join-Path $src $stampRelative) -Destination (Get-ContainedTargetPath -Relative $stampRelative) -ErrorAction Stop }
    catch { Stop-IncompleteCopy -Relative $stampRelative -Reason $_.Exception.Message -Written $applyWritten }
}
# The last write: each ignore file this update or install rewrites. Each file Git ignored below its folder before it and
# would now show stays ignored by one anchored literal line below the marker, after the release's bytes: a '/', its path
# from that folder, and a '\' before each character Git would read as a pattern, escape or comment, or trim. Git can only
# be asked with the release's rules in place, so they go first with the marker and no line below it, which a re-run
# reports if this one stops there; only that Git read comes before the lines, and if Git cannot answer, the team's version
# is put back. A name holding a line break cannot be a line. Git is asked again after the lines, and a file it still shows
# gets a CANT-VERIFY line.
function Write-IgnoreFile {
    param([Parameter(Mandatory = $true)][string]$Relative, [Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes)
    # Copied from a temporary file as every other file is copied, so a Hidden or read-only one is replaced the same way.
    $staged = $null
    try {
        $staged = [IO.Path]::GetTempFileName()
        [IO.File]::WriteAllBytes($staged, $Bytes)
        Copy-Item -Force -LiteralPath $staged -Destination (Get-ContainedTargetPath -Relative $Relative) -ErrorAction Stop
        return $true
    } catch { return $false }
    finally { if ($staged) { Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue } }
}
foreach ($rewrite in $ignoreRewrites) {
    $where = if ($rewrite.Folder -eq '.') { 'in this repository' } else { "below $($rewrite.Folder)/" }
    $release = [IO.File]::ReadAllBytes((Join-Path $src $rewrite.Relative))
    $separator = if ($release.Length -gt 0 -and $release[-1] -ne 0x0A) { "`n" } else { '' }
    # A brownfield install cannot be re-run over its own archive, so its remedy is that write by hand.
    $finish = if ($updateMode) { 're-run the update with -AllowDirtyTree' } else { "copy the framework's file ($(Join-Path $src $rewrite.Relative)) over it by hand, then give each file git status shows $where that you had kept out of Git a line in the root .gitignore before you commit" }
    $again = if ($updateMode) { 'Re-run the update with -AllowDirtyTree once Git answers.' } else { "Once Git answers, $finish." }
    $yours = if ($rewrite.SavedAt) { "your version is saved at $($rewrite.SavedAt) and in your Git history" }
        elseif ($rewrite.HeldIn) { "your version is $(Format-HeadHeld -Relative $rewrite.Relative -Commit $rewrite.HeldIn)" }
        else { 'your version is in your Git history' }
    $anchors = @(); $warning = $null
    # Not asked without Git, where there is no commit to keep a file out of.
    $asked = $ignoredBefore.ContainsKey($rewrite.Relative)
    $hidden = $null; if ($asked) { $hidden = $ignoredBefore[$rewrite.Relative] }
    if (-not $asked -or $null -eq $hidden -or $hidden.Count -eq 0) {
        if ($asked -and $null -eq $hidden) {
            $warning = "CANT-VERIFY: Git could not list the files it ignored $where before this $runName replaced $($rewrite.Relative), so the $runName cannot keep them ignored. Run git status before you commit: a file you kept out of Git there, one holding a token say, may now be committable."
        }
        if (-not (Write-IgnoreFile -Relative $rewrite.Relative -Bytes $release)) {
            [Console]::Error.WriteLine("ERROR: Could not write the framework's $($rewrite.Relative), the $runName's last step; every other step is done and $yours. Resolve the cause (usually a program holding the file open), then $finish.")
            exit 3
        }
    } else {
        if (-not (Write-IgnoreFile -Relative $rewrite.Relative -Bytes ([byte[]]($release + [Text.UTF8Encoding]::new($false).GetBytes($separator + $ignoreMarker + "`n"))))) {
            [Console]::Error.WriteLine("ERROR: Could not write the framework's $($rewrite.Relative), the $runName's last step; every other step is done and $yours. Resolve the cause (usually a program holding the file open), then $finish.")
            exit 3
        }
        $shown = Get-UntrackedStatusPaths -GitPath $statusGitPath -Prefix $script:TargetStatus.Prefix -Folder $rewrite.Folder -Code '??'
        if ($null -eq $shown) {
            $back = Write-IgnoreFile -Relative $rewrite.Relative -Bytes $rewrite.TeamBytes
            [Console]::Error.WriteLine("CANT-VERIFY: Git could not say which of the files it ignored $where before this $runName the framework's $($rewrite.Relative) would show, so $(if ($back) { "the $runName put your version back" } else { "the $runName could not put your version back ($yours)" }); every other step is done. $again")
            exit 4
        }
        $exposed = [string[]]@($shown | Where-Object { $hidden.Contains($_) })
        [Array]::Sort($exposed, [StringComparer]::Ordinal)
        $from = if ($rewrite.Folder -eq '.') { 0 } else { $rewrite.Folder.Length + 1 }
        $anchorLines = @($exposed | Where-Object { $_ -notmatch '[\r\n]' } | ForEach-Object { [pscustomobject]@{ Path = $_; Line = '/' + [regex]::Replace($_.Substring($from), '[\[\]*?\\!# ]', '\$0') } })
        $final = $release
        if ($anchorLines.Count -gt 0) { $final = [byte[]]($release + [Text.UTF8Encoding]::new($false).GetBytes($separator + $ignoreMarker + "`n" + (@($anchorLines | ForEach-Object { $_.Line }) -join "`n") + "`n")) }
        if (-not (Write-IgnoreFile -Relative $rewrite.Relative -Bytes $final)) {
            $back = Write-IgnoreFile -Relative $rewrite.Relative -Bytes $rewrite.TeamBytes
            [Console]::Error.WriteLine("CANT-VERIFY: Could not write the lines that keep $($exposed.Count) file(s) $where ignored to $($rewrite.Relative), so $(if ($back) { "the $runName put your version back" } else { "Git can now commit them ($yours)" }); every other step is done. Resolve the cause, then $finish.")
            exit 4
        }
        if ($exposed.Count -gt 0) {
            $shown = Get-UntrackedStatusPaths -GitPath $statusGitPath -Prefix $script:TargetStatus.Prefix -Folder $rewrite.Folder -Code '??'
            $exposed = $null; if ($null -ne $shown) { $exposed = [string[]]@($shown | Where-Object { $hidden.Contains($_) }) }
            # Only a line Git confirms keeps its file ignored is reported as keeping it.
            $anchors = @($anchorLines | Where-Object { $null -ne $exposed -and $exposed -cnotcontains $_.Path } | ForEach-Object { $_.Line })
            $files = if ($hidden.Count -eq 1) { '1 file' } else { "$($hidden.Count) files" }
            if ($null -eq $exposed) {
                $warning = "CANT-VERIFY: Git could not say whether the $files it ignored $where before this $runName replaced $($rewrite.Relative) are still ignored. Run git status before you commit: one of them, one holding a token say, may now be committable."
            } elseif ($exposed.Count -gt 0) {
                $one = $exposed.Count -eq 1
                $warning = "CANT-VERIFY: Git ignored $(if ($one) { '1 file' } else { "$($exposed.Count) files" }) $where before this $runName replaced $($rewrite.Relative), and can now commit $(if ($one) { 'it' } else { 'them' }): $($exposed -join ', '). Add an ignore line for $(if ($one) { 'it' } else { 'each' }) to the root .gitignore before you commit, or commit only your own changes."
            }
        }
    }
    # Said once: a file an earlier update already kept, with its line in the old section, is not reported again.
    $added = @($anchors | Where-Object { $rewrite.Section -cnotcontains $_ })
    $parts = @()
    if ($rewrite.Dropped.Count -gt 0) {
        $parts += "Your version had lines this release's version lacks ($(@($rewrite.Dropped | ForEach-Object { "'$_'" }) -join ', ')), which no longer apply there; $(if ($rewrite.SavedAt) { "it is saved at $($rewrite.SavedAt)" } elseif ($rewrite.HeldIn) { "it is $(Format-HeadHeld -Relative $rewrite.Relative -Commit $rewrite.HeldIn)" } else { 'it was not saved' })."
    }
    if ($added.Count -gt 0) {
        $many = $anchors.Count -gt 1
        $parts += "Git ignored $(if ($many) { "$($anchors.Count) files" } else { '1 file' }) $where before this $runName that the release's version does not ignore, so the $runName keeps $(if ($many) { 'them' } else { 'it' }) ignored with one line$(if ($many) { ' each' }) below the line '$ignoreMarker': $($anchors -join ', '). Such a line names one file: a folder or wildcard rule of yours no longer covers a file created later."
    }
    if ($parts.Count -gt 0) {
        Write-Output "  NOTICE: this $runName writes the framework's $($rewrite.Relative) as released. $($parts -join ' ') Put rules of your own in the root .gitignore: $($rewrite.Relative) is the framework's file, and every update rewrites it."
    }
    if ($warning) { Write-Output "  $warning" }
}


Write-Output ""
Write-Output "Each developer should run  $followUpPowerShell scripts/framework-doctor.ps1  once on their own machine."
# Framework files the consumer's own rules ignore would be left out of the commit, so teammates would
# never get them. Asked again now: the install may have replaced the rule (a consumer .claude/.gitignore).
# The audit log is ignored on purpose (it is per-machine state).
$script:IgnoreUnanswered = $false
$ignoredAfterCopy = Get-IgnoredShippedPaths
$hiddenShipped = @($ignoredAfterCopy | Where-Object { $_ -and $_ -notin $persistentCopyIfAbsent -and -not $teamSkillPaths.Contains($_) -and -not $keptDeleted.Contains($_) })
if ($hiddenShipped.Count -gt 0) {
    $hiddenSummary = @($hiddenShipped | Group-Object { if ($_.Contains('/')) { $_.Split('/')[0] + '/' } else { $_ } } | Sort-Object Name |
        ForEach-Object { if ($_.Count -gt 1) { "$($_.Name) ($($_.Count) files)" } else { $_.Group[0] } }) -join ', '
    Write-Output "WARNING: your ignore rules hide $($hiddenShipped.Count) of the framework's own files, so committing this install leaves them out and teammates will not get them: $hiddenSummary. Add exceptions for them to .gitignore before committing."
} elseif ($script:IgnoreUnanswered) {
    Write-Output "NOTE: Git could not say whether your ignore rules hide any of the framework's files; check git status --ignored before committing."
}
# This release ignores the audit log, so a copy a team tracked under an older one stays tracked and nothing else would say so.
# Asked once, for an update or brownfield install (greenfield has nothing tracked), and only answered with a command: the installer
# never changes the index. The preflight has already refused routed Git state and a repository Git cannot read, so $null is Git
# failing this one question inside a work tree; @() is not tracked, or no work tree. Git folds case only below the folder it runs
# in, and takes that folder's spelling from the disk, which a checkout on a case-insensitive disk keeps after Git recorded another
# (MY APP/ for My App/), so a pathspec run from the target cannot find the log. The target's prefix is read instead and the log
# asked for anywhere in the repository (an icase glob), then matched here to the prefix and name ignoring case. Each record is the
# path from the repository root as Git records it, and whether the entry is skip-worktree (an 'S' or 's' tag in ls-files -v),
# which git rm --cached refuses until the flag is cleared.
$auditLogRelative = '.claude/ai-audit.log'
function Get-TrackedAuditLog {
    $gitPath = Get-WorkTreeGit
    if (-not $gitPath) { return , @() }
    $prefix = Invoke-GitRecords -GitPath $gitPath -Arguments @('-C', $tgt, 'rev-parse', '--show-prefix')
    if ($null -eq $prefix) { return $null }
    $prefix = (@($prefix) -join '').TrimEnd([char]13, [char]10)
    $records = Invoke-GitRecords -GitPath $gitPath -Arguments @('--no-optional-locks', '-C', $tgt, 'ls-files', '-v', '-z', '--cached', '--full-name', '--', ":(top,icase,glob)**/$auditLogRelative")
    if ($null -eq $records) { return $null }
    # This target's log: the glob also finds the logs of other installs in the repository.
    return , @(@($records) | Where-Object { $_.Length -gt 2 -and [string]::Equals($_.Substring(2), $prefix + $auditLogRelative, [StringComparison]::OrdinalIgnoreCase) } |
        ForEach-Object { [pscustomobject]@{ Path = $_.Substring(2); Skipped = ($_[0] -ceq 'S' -or $_[0] -ceq 's') } })
}
# A path as a developer pastes it into PowerShell: bare when it holds only characters no shell reads specially, else in single
# quotes with each quote doubled. git rm reads its argument as a pathspec, so a name with a glob character is given as :(literal).
function Format-PastedGitPath {
    param([Parameter(Mandatory = $true)][string]$Path, [switch]$Pathspec)
    if ($Pathspec -and $Path -match '[\[\]*?\\]') { $Path = ":(literal)$Path" }
    if ($Path -cmatch '^[A-Za-z0-9_./-]+$') { return $Path }
    return "'" + $Path.Replace("'", "''") + "'"
}
if ($updateMode -or $adoptMode) {
    $trackedLog = Get-TrackedAuditLog
    if ($null -eq $trackedLog) {
        Write-Output "CANT-VERIFY: Git could not say whether it tracks $auditLogRelative, which this release ignores (.claude/.gitignore), so this $runName cannot tell you whether to untrack it. From the repository root, run  git ls-files -- `":(icase,glob)**/$auditLogRelative`"  and, if it prints this folder's path, untrack that path with  git rm --cached -- <path>  as docs/upgrade-checklist.md describes, and commit that with the copied files."
    } elseif ($trackedLog.Count -gt 0) {
        # One name per spelling: an unmerged entry has a record for each stage.
        $logPaths = @($trackedLog | ForEach-Object { $_.Path } | Select-Object -Unique)
        $untrack = "git rm --cached -- $(@($logPaths | ForEach-Object { Format-PastedGitPath -Path $_ -Pathspec }) -join ' ')"
        $how = "From the repository root, untrack it with  $untrack"
        if (@($trackedLog | Where-Object { $_.Skipped }).Count -gt 0) {
            $how = "Git marks it skip-worktree, which git rm refuses. From the repository root, untrack it with  git update-index --no-skip-worktree -- $(@($logPaths | ForEach-Object { Format-PastedGitPath -Path $_ }) -join ' ')  and then  $untrack"
        }
        Write-Output "NOTICE: Git tracks $($logPaths -join ', '), which this release ignores (.claude/.gitignore). It is local hook telemetry, not compliance evidence, and every developer's copy differs. $how  and commit that with the copied files; your local file stays. An older CLAUDE.md that said to keep it in version control is superseded; docs/upgrade-checklist.md has the step and says what to check if Git refuses."
    }
}
# A tracked file Git is told not to see local changes to (skip-worktree or assume-unchanged) hides a framework file as an ignore
# rule does, and check-ignore never reports it: the file this run wrote there shows nowhere in git status, so "commit the copied
# files" keeps the team's committed version. Named when this run wrote it (a preserved or protected file is unchanged), as Git
# spells it, with the audit log left out as above. The installer never changes the index, so the list read before the copy
# holds. A tag cannot say which flag a path carries, and one update-index naming both --no- options clears only one, so each
# flag has its own command, which is a no-op on a path without it.
$flaggedAfterCopy = Get-GitSkippedFiles
# Empty also when this installer cannot run Git (a greenfield runs no Git preflight): inside a repository that is "could not say".
if ($null -ne $flaggedAfterCopy -and $flaggedAfterCopy.Count -eq 0 -and -not (Get-WorkTreeGit)) {
    try { if (Test-GitRepositoryEvidence -Path $tgt) { $flaggedAfterCopy = $null } } catch { $flaggedAfterCopy = $null }
}
if ($null -eq $flaggedAfterCopy) {
    Write-Output "NOTE: Git could not say whether it is told not to see local changes to any of the framework's files (skip-worktree or assume-unchanged), which would leave them out of a commit; run  git ls-files -v  before committing: a file tagged S or a lower-case letter is one."
} elseif ($flaggedAfterCopy.Count -gt 0) {
    $wroteShipped = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($relative in $ordinaryApplyPaths) { if ($relative -notin $persistentCopyIfAbsent) { [void]$wroteShipped.Add($relative) } }
    # The layout move rewrites both instruction files.
    if ($layoutMove) { [void]$wroteShipped.Add('CLAUDE.md'); [void]$wroteShipped.Add('AGENTS.md') }
    # So does the removal of old framework rules from either.
    foreach ($relative in $instructionCleaned.Keys) { [void]$wroteShipped.Add($relative) }
    $flaggedShipped = [string[]]@($flaggedAfterCopy | Where-Object { $wroteShipped.Contains($_) })
    if ($flaggedShipped.Count -gt 0) {
        [Array]::Sort($flaggedShipped, [StringComparer]::Ordinal)
        $flaggedNames = @($flaggedShipped | ForEach-Object { Format-PastedGitPath -Path $_ }) -join ' '
        $updateIndex = "git -C $(Format-PastedGitPath -Path $tgt) update-index"
        Write-Output "WARNING: Git is told not to see local changes to $($flaggedShipped.Count) of the framework's own files (skip-worktree or assume-unchanged), so committing this install leaves them out and teammates will not get them: $($flaggedShipped -join ', '). To make Git show them, run both  $updateIndex --no-skip-worktree -- $flaggedNames  and  $updateIndex --no-assume-unchanged -- $flaggedNames  (one command naming both options clears only one flag), then commit them with the copied files."
    }
}
if ($skillsLeftActive.Count -gt 0) {
    [Console]::Error.WriteLine('  Every other step of this update is done. After deleting what is named above, continue with docs/upgrade-checklist.md.')
    exit 3
}
if ($updateMode) {
    if ($Reinstall) {
        $instructionMoved = @($archivePlan | ForEach-Object { $_.OriginalRelative })
        Write-Output "Done (reinstall). Every file Git tracked in the cleared folders and every file this release or its retirement ledger names was deleted, and this release was installed fresh; $(if ($instructionMoved.Count -gt 0) { 'the other ' })protected files, files Git does not track, and other files outside those folders were left in place$(if ($seedReplacements.Count + $seedLineWrites.Count -gt 0) { ', apart from the old template text the NOTICE lines above name' })."
        if ($instructionMoved.Count -gt 0) { Write-Output "  Moved to docs/pre-adoption/, in an older release's format: $($instructionMoved -join ', '). This release's AGENTS.md replaces them (no CLAUDE.md is written; $bridgeRel loads AGENTS.md for Claude Code); /adopt (below) merges your project text into AGENTS.md." }
        Write-Output "  The previous framework files are in commit $reinstallCommit, HEAD when this reinstall ran; no backup folder was written."
        Write-Output "  .claude/settings.json was written fresh from this release: re-add your own entries (permissions, hooks, env) from  git show ${reinstallCommit}:.claude/settings.json"
        Write-Output "  Restore any other deleted file with  git checkout $reinstallCommit -- <path>"
        # Neither shipped by this release nor a retired framework file: an older release's file, or your team's own.
        $notShipped = @($reinstallSweep | Where-Object { -not $incoming.ByPath.ContainsKey($_) -and -not $retirementLedger.ContainsKey($_) })
        if ($notShipped.Count -gt 0) {
            Write-Output "  Deleted $($notShipped.Count) file(s) that neither this release nor its retirement ledger names, so each is an older release's file or your team's own (a skill, command, agent, hook or rule): $($notShipped -join ', '). They are in commit $reinstallCommit."
        }
        if ($reinstallKept.Count -gt 0) {
            $keptShown = @($reinstallKept | Select-Object -First 20) -join ', '
            if ($reinstallKept.Count -gt 20) { $keptShown += ", and $($reinstallKept.Count - 20) more" }
            Write-Output "  Kept $($reinstallKept.Count) file(s) Git does not track under the cleared folders (ignored or untracked, so not in commit ${reinstallCommit}): $keptShown."
        }
    } else {
        $settingsDone = '.claude/settings.json was backed up and refreshed'
        $carriedParts = @()
        if ($null -ne $settingsCarry) {
            if ($settingsCarry.Carried.Count -gt 0) { $carriedParts += "top-level $(if ($settingsCarry.Carried.Count -eq 1) { 'key' } else { 'keys' }) ($($settingsCarry.Carried -join ', '))" }
            if ($settingsCarry.CarriedEnv.Count -gt 0) { $carriedParts += "env $(if ($settingsCarry.CarriedEnv.Count -eq 1) { 'variable' } else { 'variables' }) ($($settingsCarry.CarriedEnv -join ', '))" }
            if ($settingsCarry.CarriedHooks -gt 0) { $carriedParts += $(if ($settingsCarry.CarriedHooks -eq 1) { 'hook entry' } else { "$($settingsCarry.CarriedHooks) hook entries" }) }
        }
        if ($carriedParts.Count -gt 0) {
            $carriedOne = $settingsCarry.Carried.Count + $settingsCarry.CarriedEnv.Count + $settingsCarry.CarriedHooks -eq 1
            $carriedList = if ($carriedParts.Count -eq 1) { $carriedParts[0] } else { (@($carriedParts | Select-Object -First ($carriedParts.Count - 1)) -join ', ') + ' and ' + $carriedParts[-1] }
            $settingsDone += ", and your own $carriedList $(if ($carriedOne) { 'was' } else { 'were' }) carried into it"
        }
        elseif ($null -ne $settingsCarry -and $settingsCarry.Declined) { $settingsDone += ', but your own top-level keys were NOT carried into it (see the NOTICE above)' }
        Write-Output "Done (update). Framework-owned machinery refreshed; the listed protected paths were left untouched; $settingsDone."
    }
    Write-Output "  Reconcile protected rules and verify the update with docs/upgrade-checklist.md."
    if (-not $writesAdoptionMarker) { Write-Output "  Next: review the diff, run  $followUpPowerShell scripts/docs-sync-check.ps1 , then commit." }
} elseif ($adoptMode) {
    # Say what the consumer will find: only colliding files move; other tooling stays in place.
    $moved = @($archivePlan | ForEach-Object { $_.OriginalRelative })
    $leftInPlace = @($detected | Where-Object { $_ -notin $moved })
    Write-Output "Done - but this repo is NOT ready for AI-assisted work yet: it has pre-existing AI"
    Write-Output "tooling that must be consolidated with /adopt; .claude/adoption-pending.json records the inventory."
    if ($moved.Count -gt 0) { Write-Output "Moved to docs/pre-adoption/ (this install would have overwritten them): $($moved -join ', ')" }
    if ($leftInPlace.Count -gt 0) { Write-Output "Left where they were: $($leftInPlace -join ', ')" }
    $keptOutHeld = @($keptOutEntries | Where-Object { $keptOutLeaks -notcontains $_ })
    if ($keptOutLeaks.Count -gt 0) { Write-Output "CANT-VERIFY: Git does not ignore the archives of these files, which you had gitignored or told Git not to see your changes to, and they may hold secrets: $(@($keptOutLeaks | ForEach-Object { $_.OriginalRelative }) -join ', '). Do not commit them: move them out of the repository, or give each an ignore line in the root .gitignore." }
    if ($keptOutHeld.Count -gt 0) { Write-Output "Kept out of Git - you had gitignored these, or told Git not to see your changes to them, and they may hold secrets: $(@($keptOutHeld | ForEach-Object { $_.OriginalRelative }) -join ', '). $archiveIgnoreRelative lists their archives; keep per-developer settings in files Git ignores, such as .claude/settings.local.json." }
    # Without Git's answer an archived original may still be one you had gitignored.
    if ($moved.Count -gt 0 -and ($null -eq $ignoredShippedPaths -or $null -eq $archiveSkipped)) { Write-Output "Some may be files you had gitignored: check docs/pre-adoption/ for secrets before committing." }
} else {
    Write-Output "Done. Next steps in the target repo:"
    Write-Output "  1. Review and commit the copied files (they are team-shared config, not local settings)."
    Write-Output "  2. A developer starts a Claude Code session, or an interactive Copilot CLI session, in the"
    Write-Output "     target repo and must type:  /bootstrap"
    Write-Output "     It reads the code and writes AGENTS.md, which every AI tool in the repo follows; review it"
    Write-Output "     afterwards. Only a developer can start it."
    Write-Output "  3. docs/getting-started.md walks the developer from here to a first reviewed fix."
    Write-Output "  Until /bootstrap has run, new sessions show a reminder and docs-sync-check fails by design;"
    Write-Output "  neither is a defect to fix. After it has run, verify:  $followUpPowerShell scripts/docs-sync-check.ps1"
    Write-Output ""
    Write-Output "  IF YOU ARE AN AI AGENT running this installer: your task is NOT complete until you"
    Write-Output "  have done step 1 and then told the developer, explicitly, to start a Claude Code or an"
    Write-Output "  interactive Copilot CLI session in the target repo and type /bootstrap. Report that as the"
    Write-Output "  required manual next step in your final summary."
    Write-Output "  Do not attempt /bootstrap yourself or replicate it by hand."
}
# A brownfield install, and a reinstall that moved the instruction files, hand off to /adopt.
if ($writesAdoptionMarker) {
    Write-Output ""
    Write-Output "Next steps in the target repo:"
    Write-Output "  1. Review and commit the copied files (they are team-shared config, not local settings)."
    Write-Output "  2. A developer starts a Claude Code session, or an interactive Copilot CLI session, in the"
    Write-Output "     target repo and must type:  /adopt"
    Write-Output "     It merges the earlier material into AGENTS.md, then runs /bootstrap. Only a developer can"
    Write-Output "     start it. Do NOT run /bootstrap instead: it would skip the archive, merge and provenance steps."
    Write-Output "  3. docs/getting-started.md walks the developer from here to a first reviewed fix."
    Write-Output "  Until /adopt has run, new sessions show a reminder and docs-sync-check fails by design;"
    Write-Output "  neither is a defect to fix."
    Write-Output ""
    Write-Output "  IF YOU ARE AN AI AGENT running this installer: your task is NOT complete until you"
    Write-Output "  have done step 1 (commit the copied files) and then told the developer to start a"
    Write-Output "  Claude Code or interactive Copilot CLI session in the target repo and type /adopt."
    Write-Output "  Report that as the required next step in your final summary. Do not run /adopt yourself or"
    Write-Output "  replicate it by hand. Only if the developer asked you for unattended adoption, follow"
    Write-Output "  'Headless mode' in .claude/commands/adopt.md instead: it prepares a branch with every merge"
    Write-Output "  staged for a person to review, and opens or merges nothing."
}
exit 0
