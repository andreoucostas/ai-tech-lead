# route-prompt surface-shape tests (v0.25.0 Copilot injection port).
# Claude-shaped events (hook_event_name present) must get PLAIN stdout; Copilot-shaped events
# (JSON without hook_event_name) must get the dual-shape JSON (top-level additionalContext +
# hookSpecificOutput wrapper).
if (-not (Get-Command Invoke-Hook -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot '_HookHarness.ps1') }
$hooks = (Resolve-Path (Join-Path $PSScriptRoot '..\..\.claude\hooks')).Path
$rpPs  = Join-Path $hooks 'route-prompt.ps1'

function New-ClaudePrompt  { param($Prompt) (@{ hook_event_name = 'UserPromptSubmit'; prompt = $Prompt } | ConvertTo-Json -Compress) }
function New-CopilotPrompt { param($Prompt) (@{ prompt = $Prompt; timestamp = 1 } | ConvertTo-Json -Compress) }

function New-RoutePromptFixture {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('route-prompt-' + [guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'repo'
    $fixtureHooks = Join-Path $repo '.claude\hooks'
    New-Item -ItemType Directory -Path $fixtureHooks -Force | Out-Null
    Copy-Item -LiteralPath $rpPs -Destination (Join-Path $fixtureHooks 'route-prompt.ps1')
    git -C $repo init --quiet
    return [pscustomobject]@{ Dir = $dir; Repo = $repo; Hooks = $fixtureHooks }
}

Reset-Tests

# --- Claude surface: plain stdout, not JSON ---
It 'route-prompt.ps1 Claude event -> plain rails (fix intent)' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'fix the broken date formatting')
    Assert ($r.Exit -eq 0) "exit $($r.Exit)"
    Assert ($r.Out -match '## Routed intent: `fix`') 'rails missing'
    Assert ($r.Out -match 'repository evidence') 'verification rail does not require repository evidence'
    Assert ($r.Out -match 'not available') 'verification rail does not expose unsupported categories'
    Assert ($r.Out -match 'applicable test harness') 'fix rail still unconditionally requires a regression test'
    Assert ($r.Out -match 'strongest evidenced validation') 'fix rail omits the no-harness validation path'
    Assert ($r.Out -match 'foreign harness') 'fix rail permits adding a foreign harness solely for a fix'
    Assert (-not $r.Out.TrimStart().StartsWith('{')) 'Claude surface must not get JSON'
}

# --- Rails may elaborate the canonical Agentic Workflow bullets, not drop their non-negotiables ---
It 'route-prompt.ps1 test rail -> each new behavioral test is seen to fail' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'write tests for the date parser')
    Assert ($r.Out -match '## Routed intent: `test`') 'test intent not routed'
    Assert ($r.Out -match 'fail correctly') 'test rail omits seeing each new behavioral test fail'
}
It 'route-prompt.ps1 feature rail -> no test harness added incidentally' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'implement a new export button')
    Assert ($r.Out -match '## Routed intent: `feature`') 'feature intent not routed'
    Assert ($r.Out -match 'never add a harness incidentally') 'feature rail permits adding a test harness incidentally'
}

# --- Copilot surface: dual-shape JSON ---
It 'route-prompt.ps1 Copilot event -> JSON additionalContext (fix intent)' {
    $r = Invoke-Hook $rpPs (New-CopilotPrompt 'fix the broken date formatting')
    Assert ($r.Exit -eq 0) "exit $($r.Exit)"
    $o = $r.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'Routed intent: `fix`') 'top-level additionalContext missing rails'
    Assert ($o.hookSpecificOutput.hookEventName -eq 'UserPromptSubmit') 'hookSpecificOutput.hookEventName wrong'
    Assert ($o.hookSpecificOutput.additionalContext -eq $o.additionalContext) 'wrapped context differs from top-level'
}

# --- Plan gate rides along for fix/feature/refactor/test ---
It 'route-prompt.ps1 Copilot event -> plan gate included for feature intent' {
    $r = Invoke-Hook $rpPs (New-CopilotPrompt 'implement a new export button')
    $o = $r.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'Plan gate') 'plan gate missing'
}

It 'route-prompt.ps1 both surfaces -> plan gate asks first with the tech-lead list and evidence-tagged assumptions' {
    $c = Invoke-Hook $rpPs (New-CopilotPrompt 'implement a new export button')
    $o = $c.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'ASK FIRST' -and $o.additionalContext -match 'at most five' -and $o.additionalContext -match 'marked unverified') 'Copilot plan gate lacks ask-first, the cap or the evidence tag'
    $k = Invoke-Hook $rpPs (New-ClaudePrompt 'implement a new export button')
    Assert ($k.Out -match 'ASK FIRST' -and $k.Out -match 'at most five' -and $k.Out -match 'marked unverified') 'Claude plan gate lacks ask-first, the cap or the evidence tag'
}

It 'route-prompt.ps1 both surfaces -> plan gate lets only a change you can name as one line skip the wait' {
    $c = Invoke-Hook $rpPs (New-CopilotPrompt 'refactor the three order classes')
    $o = $c.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'name the one line you will change') 'Copilot plan gate lacks the one-line clause'
    $k = Invoke-Hook $rpPs (New-ClaudePrompt 'refactor the three order classes')
    Assert ($k.Out -match 'name the one line you will change') 'Claude plan gate lacks the one-line clause'
}

It 'route-prompt.ps1 both surfaces -> plan gate tells Copilot to ask for the go-ahead in the reply text, not the question tool' {
    $c = Invoke-Hook $rpPs (New-CopilotPrompt 'refactor the three order classes')
    $o = $c.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'On Copilot, ask for the go-ahead in your reply''s text under the plan, not through the question tool\. Then WAIT') 'Copilot plan gate lacks the text go-ahead sentence'
    $k = Invoke-Hook $rpPs (New-ClaudePrompt 'refactor the three order classes')
    Assert ($k.Out -match 'On Copilot, ask for the go-ahead in your reply''s text under the plan, not through the question tool\. Then WAIT') 'Claude plan gate lacks the text go-ahead sentence'
}

# --- Security overlay reaches the Copilot shape ---
It 'route-prompt.ps1 Copilot event -> security overlay for payment prompt' {
    $r = Invoke-Hook $rpPs (New-CopilotPrompt 'implement payment processing')
    $o = $r.Out | ConvertFrom-Json
    Assert ($o.additionalContext -match 'Security-sensitive surface detected') 'security overlay missing'
}

# --- The security pass is the skill, which captures the scope bundle; the auditor refuses a bare diff request ---
It 'route-prompt.ps1 and the carrier -> security pass names the security-gate skill and offers the auditor only as what it runs' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'implement payment processing')
    $item = @($r.Out -split "`n" | Where-Object { $_ -match '^1\. Run this repository' })
    Assert ($item.Count -eq 1) "expected one overlay item 1, found $($item.Count)"
    Assert ($item[0] -match 'security-gate skill' -and $item[0] -match 'not the CLI''s built-in security agent') 'overlay item 1 lost the skill name or the Copilot CLI clause'
    Assert ($item[0] -match 'refuses a bare diff request' -and $item[0] -notmatch 'cannot examine a raw diff') 'overlay item 1 overclaims or omits what the auditor does with a bare diff'
    Assert ($item[0] -match 'runs the security-auditor' -and $item[0] -notmatch '\bor (its|the) `?security-auditor') 'overlay item 1 offers the auditor as an alternative to the skill'
    $carrier = [IO.File]::ReadAllText((Join-Path $hooks '..\..\.github\instructions\framework-rules.instructions.md'))
    $pass = @($carrier -split "`n" | Where-Object { $_ -match '^\*\*Security-sensitive surfaces always get a security pass' })
    Assert ($pass.Count -eq 1) "expected one carrier security-pass paragraph, found $($pass.Count)"
    Assert ($pass[0] -match '`security-gate` skill' -and $pass[0] -match 'not the CLI''s built-in security agent') 'carrier security pass lost the skill name or the Copilot CLI clause'
    Assert ($pass[0] -match 'refuses a bare diff request' -and $pass[0] -notmatch 'cannot examine a raw diff') 'carrier security pass overclaims or omits what the auditor does with a bare diff'
    Assert ($pass[0] -match 'runs `security-auditor`' -and $pass[0] -notmatch '\bor (its|the) `?security-auditor') 'carrier security pass offers the auditor as an alternative to the skill'
}

# --- A background-task notification re-fires UserPromptSubmit with the notification as the prompt (Claude Code 2.1.300) ---
It 'route-prompt.ps1 Claude background-task notification -> no rails, no routing; a real prompt that mentions the tag still routes' {
    $note = "<task-notification>`n<task-id>by1n9tdjr</task-id>`n<status>completed</status>`n<summary>Background command `"Fix the failing payment build`" completed (exit code 0)</summary>`n</task-notification>"
    foreach ($p in $note, " `n$note", ($note + "`n")) {
        $r = Invoke-Hook $rpPs (New-ClaudePrompt $p)
        Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) "a task notification must be a no-op, got exit $($r.Exit) output: $($r.Out)"
    }
    $real = Invoke-Hook $rpPs (New-ClaudePrompt 'implement a parser for the <task-notification> wrapper')
    Assert ($real.Exit -eq 0 -and $real.Out -match '## Routed intent: `feature`') 'a developer prompt that mentions the tag stopped routing'
    $typed = Invoke-Hook $rpPs (New-ClaudePrompt ($note + "`nimplement a new export button"))
    Assert ($typed.Exit -eq 0 -and $typed.Out -match '## Routed intent: `') 'a typed request pasted after a notification was swallowed'
    $copilot = Invoke-Hook $rpPs (New-CopilotPrompt $note)
    Assert ($copilot.Exit -eq 0 -and -not [string]::IsNullOrWhiteSpace($copilot.Out)) 'the Copilot shape must not take the Claude task-notification exit'
    Assert (($copilot.Out | ConvertFrom-Json).additionalContext -match 'Routed intent: `fix`') 'Copilot shape: a keyword-bearing notification stopped routing'
}

# --- Authentication changes named by their mechanism or status code, never by "auth", still get the overlay ---
It 'route-prompt.ps1 both surfaces -> security overlay for authentication changes that never say auth' {
    $p = 'Only the shipping service may call the ship endpoint: make POST api/checkout/{orderId}/ship return 401 unless the X-Shipping-Key request header equals the configured Shipping:ApiKey value.'
    $claude = Invoke-Hook $rpPs (New-ClaudePrompt $p)
    Assert ($claude.Exit -eq 0) "Claude exit $($claude.Exit)"
    Assert ($claude.Out -match 'Security-sensitive surface detected') 'Claude surface: no security overlay for an API-key check'
    $copilot = Invoke-Hook $rpPs (New-CopilotPrompt $p)
    Assert ($copilot.Exit -eq 0) "Copilot exit $($copilot.Exit)"
    Assert (-not [string]::IsNullOrWhiteSpace($copilot.Out)) 'Copilot surface: no output for an API-key check'
    Assert (($copilot.Out | ConvertFrom-Json).additionalContext -match 'Security-sensitive surface detected') 'Copilot surface: no security overlay for an API-key check'
    # One prompt per keyword and per anchored half; each matches through that keyword alone.
    foreach ($q in @(
        'Make the orders endpoint require a valid API key',
        'Return 403s to callers outside the partner list',
        'Return Forbid() when the caller is not the owner',
        'Add an AccessControl attribute to the orders controller',
        'Configure AddJwtBearer to validate the issuer and audience',
        'Add OAuth2 for the partner app',
        'Add OpenID Connect to the portal',
        'Wire up OIDC with Entra ID',
        'Add OidcOptions to Program.cs',
        'Call AddOidc in startup',
        'Add SSO for the admin pages',
        'Add Sustainsys.Saml2 to the partner portal',
        'Verify the HMAC of incoming webhooks',
        'Add RequireMfa to the admin policy',
        'Set MfaEnabled for staff',
        'Require 2FA for admins',
        'Make TwoFactorEnabled required for admin users'
    )) {
        $r = Invoke-Hook $rpPs (New-ClaudePrompt $q)
        Assert ($r.Exit -eq 0 -and $r.Out -match 'Security-sensitive surface detected') "no security overlay for: $q"
    }
    $plain = Invoke-Hook $rpPs (New-CopilotPrompt 'add a primary key to the orders table')
    Assert (($plain.Out | ConvertFrom-Json).additionalContext -notmatch 'Security-sensitive surface detected') 'a primary-key change got the security overlay'
    # Near misses: processor (sso), ItemFactory (mfa), AndroidClient (oidc), a commit hash (2fa) and an SDK version (403) must not fire.
    $nearMiss = Invoke-Hook $rpPs (New-ClaudePrompt 'Rename OrderProcessor, ItemFactory and AndroidClient, revert commit 4c2fa91 and pin the .NET SDK to 8.0.403')
    Assert ($nearMiss.Exit -eq 0 -and $nearMiss.Out -notmatch 'Security-sensitive surface detected') 'a near miss got the security overlay'
}

# --- Keywords match whatever the culture: tr-TR lowers "I" to a dotless i (U+0131) ---
It 'route-prompt.ps1 both surfaces under tr-TR -> uppercase-I keywords still route and get the security overlay' {
    # The hook runs inside a wrapper that sets tr-TR first; exit 3 means the culture did not take, so nothing was examined.
    $wrapper = Join-Path ([IO.Path]::GetTempPath()) ('route-prompt-tr-' + [guid]::NewGuid().ToString('N') + '.ps1')
    $text = "[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::new('tr-TR')`n" +
        "if ([int][char]'I'.ToLower() -ne 0x131) { exit 3 }`n& '" + $rpPs.Replace("'", "''") + "'`nexit `$LASTEXITCODE`n"
    [IO.File]::WriteAllText($wrapper, $text, (New-Object System.Text.UTF8Encoding($true)))
    try {
        foreach ($p in 'Add LOGIN throttling', 'Require an API key on the orders endpoint', 'Add OpenID Connect to the portal') {
            $r = Invoke-Hook $wrapper (New-ClaudePrompt $p)
            Assert ($r.Exit -eq 0 -and $r.Out -match 'Security-sensitive surface detected') "tr-TR, Claude: no security overlay (exit $($r.Exit)) for: $p"
        }
        $copilot = Invoke-Hook $wrapper (New-CopilotPrompt 'Add LOGIN throttling')
        Assert ($copilot.Exit -eq 0 -and -not [string]::IsNullOrWhiteSpace($copilot.Out)) "tr-TR, Copilot: no output (exit $($copilot.Exit))"
        Assert (($copilot.Out | ConvertFrom-Json).additionalContext -match 'Security-sensitive surface detected') 'tr-TR, Copilot: no security overlay for: Add LOGIN throttling'
        $fix = Invoke-Hook $wrapper (New-ClaudePrompt 'FIX the date formatting')
        Assert ($fix.Exit -eq 0 -and $fix.Out -match '## Routed intent: `fix`') "tr-TR, Claude: FIX did not route (exit $($fix.Exit))"
    } finally { Remove-Item -LiteralPath $wrapper -Force -ErrorAction SilentlyContinue }
}

# --- The prompt arrives as the UTF-8 the agents send, whatever the console's input code page ---
# A no-break space (UTF-8 C2 A0) is what a prompt pasted from a web page or a chat tool carries between words. Read
# through [Console]::In it was decoded with the console's input code page: on 437 as a box-drawing character and
# a-acute, on 1252 as A-circumflex and a no-break space. The accented letter touches the keyword, so `\bfix\b` found no
# boundary and the prompt got no rails. The harness feeds UTF-8, so this is red on a console whose code page is not
# 65001 and green on one that is.
It 'route-prompt.ps1 both surfaces -> a keyword next to a no-break space still routes' {
    $nbsp = [string][char]0xA0
    $prompt = "please${nbsp}fix${nbsp}the date formatting"
    $claude = Invoke-Hook $rpPs (New-ClaudePrompt $prompt)
    Assert ($claude.Exit -eq 0 -and $claude.Out -match '## Routed intent: `fix`') "Claude: fix did not route (exit $($claude.Exit)): '$($claude.Out)'"
    $copilot = Invoke-Hook $rpPs (New-CopilotPrompt $prompt)
    Assert ($copilot.Exit -eq 0 -and -not [string]::IsNullOrWhiteSpace($copilot.Out)) "Copilot: no output (exit $($copilot.Exit))"
    Assert (($copilot.Out | ConvertFrom-Json).additionalContext -match 'Routed intent: `fix`') 'Copilot: fix did not route'
}

# --- No-op cases stay no-op on both surfaces ---
It 'route-prompt.ps1 slash command -> no output (both surfaces)' {
    foreach ($evt in (New-ClaudePrompt '/fix the thing'), (New-CopilotPrompt '/fix the thing')) {
        $r = Invoke-Hook $rpPs $evt
        Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) 'slash command must be a no-op'
    }
}
It 'route-prompt.ps1 answer-only question -> no rails (both surfaces)' {
    foreach ($evt in (
        (New-ClaudePrompt 'why does it keep crashing?'),
        (New-CopilotPrompt 'why does it keep crashing?'),
        (New-ClaudePrompt 'Why is this tech debt?'),
        (New-CopilotPrompt 'Why is this tech debt?')
    )) {
        $r = Invoke-Hook $rpPs $evt
        Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) 'question carve-out must suppress rails'
    }
}

# --- An approval or a plain question is not new work; a sensitive word inside another word is not a sensitive surface ---
It 'route-prompt.ps1 approval opening -> no routed intent (both surfaces)' {
    foreach ($evt in (New-ClaudePrompt 'yes, go ahead and implement the plan'), (New-CopilotPrompt 'yes, go ahead and implement the plan')) {
        $r = Invoke-Hook $rpPs $evt
        Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) "an approval must be a no-op, got exit $($r.Exit) output: $($r.Out)"
    }
}
It 'route-prompt.ps1 approval followed by a new request keeps its routing (both surfaces)' {
    $cases = @(
        @{ P = 'ok, now add an endpoint that returns orders'; I = 'feature'; Overlay = $false },
        @{ P = 'proceed with the refactor of OrderService'; I = 'refactor'; Overlay = $false },
        @{ P = 'looks good, now write tests for the payment service'; I = 'test'; Overlay = $true },
        @{ P = 'go ahead and add a field to Customer'; I = 'feature'; Overlay = $false }
    )
    foreach ($c in $cases) {
        foreach ($evt in (New-ClaudePrompt $c.P), (New-CopilotPrompt $c.P)) {
            $r = Invoke-Hook $rpPs $evt
            Assert ($r.Exit -eq 0 -and $r.Out -match ('## Routed intent: `' + $c.I + '`')) "expected intent $($c.I) for: $($c.P); got exit $($r.Exit) output: $($r.Out)"
            if ($c.Overlay) { Assert ($r.Out -match 'Security-sensitive surface detected') "no security overlay for: $($c.P)" }
        }
    }
}
It 'route-prompt.ps1 bare approvals and plan references stay no-ops (both surfaces)' {
    foreach ($p in 'yes', 'ok, do it', 'lgtm, proceed', 'yes, go ahead and implement the plan') {
        foreach ($evt in (New-ClaudePrompt $p), (New-CopilotPrompt $p)) {
            $r = Invoke-Hook $rpPs $evt
            Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) "an approval must be a no-op for: $p; got exit $($r.Exit) output: $($r.Out)"
        }
    }
}
It 'approval reply with review or no review clears routed intent' {
    $approvals = @(
        'yes, no review, implement the plan',
        'no review, implement the plan',
        'go ahead (recommended), implement the plan',
        'ok, skip the review and build it',
        'go ahead, with review, implement the plan'
    )
    foreach ($p in $approvals) {
        foreach ($evt in (New-ClaudePrompt $p), (New-CopilotPrompt $p)) {
            $r = Invoke-Hook $rpPs $evt
            Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) "an approval with review choice must be a no-op for: $p; got exit $($r.Exit) output: $($r.Out)"
        }
    }
    foreach ($evt in (New-ClaudePrompt 'no review, now add an endpoint that returns orders'), (New-CopilotPrompt 'no review, now add an endpoint that returns orders')) {
        $r = Invoke-Hook $rpPs $evt
        Assert ($r.Exit -eq 0 -and $r.Out -match '## Routed intent: `feature`') "a new request after no review must keep feature routing; got exit $($r.Exit) output: $($r.Out)"
    }
}
It 'route-prompt.ps1 question with an imperative word mid-sentence -> no routed intent' {
    foreach ($q in 'What does the build pipeline do?', 'Can you explain why the build fails?', 'When can we build the release?', 'Can I add a field without a migration?') {
        $r = Invoke-Hook $rpPs (New-ClaudePrompt $q)
        Assert ($r.Exit -eq 0 -and [string]::IsNullOrWhiteSpace($r.Out)) "a question must be a no-op for: $q; got exit $($r.Exit) output: $($r.Out)"
    }
}
It 'route-prompt.ps1 polite request phrased as a question -> plan gate (both surfaces)' {
    $cases = @(
        @{ P = 'Would you add a retry to the HTTP client?'; I = 'feature' },
        @{ P = 'Can we fix the rounding bug in the totals?'; I = 'fix' },
        @{ P = 'Hi, could you kindly fix the null reference in OrderService?'; I = 'fix' },
        @{ P = 'Can you help me add tests for the date parser?'; I = 'test' },
        @{ P = 'Is it possible to add paging to the orders endpoint?'; I = 'feature' }
    )
    foreach ($c in $cases) {
        foreach ($evt in (New-ClaudePrompt $c.P), (New-CopilotPrompt $c.P)) {
            $r = Invoke-Hook $rpPs $evt
            Assert ($r.Exit -eq 0 -and $r.Out -match ('## Routed intent: `' + $c.I + '`') -and $r.Out -match 'Plan gate') "expected intent $($c.I) with the plan gate for: $($c.P); got exit $($r.Exit) output: $($r.Out)"
        }
    }
}
It 'route-prompt.ps1 concurrency does not match currency -> no security overlay' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'fix the concurrency bug in the cache')
    Assert ($r.Exit -eq 0 -and $r.Out -match '## Routed intent: `fix`') 'the fix prompt stopped routing'
    Assert ($r.Out -notmatch 'Security-sensitive surface detected') 'concurrency got the security overlay'
}
It 'route-prompt.ps1 CancellationToken does not match token -> no security overlay' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'add a CancellationToken to GetOrdersAsync')
    Assert ($r.Exit -eq 0 -and $r.Out -notmatch 'Security-sensitive surface detected') 'CancellationToken got the security overlay'
}
It 'route-prompt.ps1 load balancer does not match balance -> no security overlay' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'why is the load balancer health check red?')
    Assert ($r.Exit -eq 0 -and $r.Out -notmatch 'Security-sensitive surface detected') 'load balancer got the security overlay'
}
It 'route-prompt.ps1 imperative after can you still routes with the overlay' {
    $r = Invoke-Hook $rpPs (New-ClaudePrompt 'can you fix the login bug?')
    Assert ($r.Exit -eq 0 -and $r.Out -match '## Routed intent: `fix`') 'a polite fix request stopped routing'
    Assert ($r.Out -match 'Security-sensitive surface detected') 'the login prompt lost the security overlay'
}
It 'route-prompt.ps1 token, tokens and access_token still get the security overlay' {
    foreach ($q in 'rotate the refresh token', 'expire the tokens after an hour', 'validate the access_token claim', 'validate the id_token') {
        $r = Invoke-Hook $rpPs (New-ClaudePrompt $q)
        Assert ($r.Exit -eq 0 -and $r.Out -match 'Security-sensitive surface detected') "no security overlay for: $q"
    }
}

# --- Copilot single-entry composition drains Boy Scout delivery behind the surface gate ---
    It 'route-prompt.ps1 Copilot routing + queue -> one payload, routing first, queue consumed once' {
        $fixture = New-RoutePromptFixture
        $queue = Join-Path $fixture.Repo '.claude\.state\boy-scout-queue'
        New-Item -ItemType Directory -Path (Split-Path -Parent $queue) -Force | Out-Null
        [IO.File]::WriteAllText($queue, 'B147_BOY_SCOUT_SENTINEL')
        try {
            $r = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-CopilotPrompt 'fix the broken date formatting')
            Assert ($r.Exit -eq 0) "exit $($r.Exit): $($r.Err)"
            $o = $r.Out | ConvertFrom-Json
            Assert ($o.additionalContext -match 'Routed intent: `fix`') 'routing text missing'
            Assert ($o.additionalContext -match 'B147_BOY_SCOUT_SENTINEL') 'Boy Scout queue missing'
            Assert ($o.additionalContext.IndexOf('Routed intent') -lt $o.additionalContext.IndexOf('B147_BOY_SCOUT_SENTINEL')) 'routing must precede Boy Scout queue'
            Assert (-not (Test-Path -LiteralPath $queue)) 'queue was not deleted after the read'
            $second = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-CopilotPrompt 'why is the sky blue?')
            Assert ([string]::IsNullOrEmpty($second.Out)) 'queue was delivered more than once'
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'route-prompt.ps1 in a subfolder install delivers the install''s own queue, not the outer root''s' {
        $fixture = New-RoutePromptFixture
        $app = Join-Path $fixture.Dir 'outer\app'
        $queue = Join-Path $app '.claude\.state\boy-scout-queue'
        $outerQueue = Join-Path $fixture.Dir 'outer\.claude\.state\boy-scout-queue'
        try {
            $hook = Copy-HookInto $rpPs $app
            git -C (Join-Path $fixture.Dir 'outer') init --quiet
            foreach ($q in $queue, $outerQueue) { New-Item -ItemType Directory -Path (Split-Path -Parent $q) -Force | Out-Null }
            [IO.File]::WriteAllText($queue, 'SUBFOLDER_OWN_QUEUE_SENTINEL')
            [IO.File]::WriteAllText($outerQueue, 'SUBFOLDER_OUTER_QUEUE_SENTINEL')
            $r = Invoke-Hook $hook (New-CopilotPrompt '/review')
            Assert ($r.Exit -eq 0) "exit $($r.Exit): $($r.Err)"
            $o = $r.Out | ConvertFrom-Json
            Assert ($o.additionalContext -eq 'SUBFOLDER_OWN_QUEUE_SENTINEL') "expected the install's own queue, got '$($o.additionalContext)'"
            Assert (-not (Test-Path -LiteralPath $queue)) 'the install''s queue was not consumed'
            Assert (Test-Path -LiteralPath $outerQueue) 'the outer root''s queue was consumed'
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'route-prompt.ps1 Copilot empty routing + queue -> queue-only payload' {
        $fixture = New-RoutePromptFixture
        $queue = Join-Path $fixture.Repo '.claude\.state\boy-scout-queue'
        New-Item -ItemType Directory -Path (Split-Path -Parent $queue) -Force | Out-Null
        [IO.File]::WriteAllText($queue, 'B147_QUEUE_ONLY_SENTINEL')
        try {
            $r = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-CopilotPrompt '/review')
            $o = $r.Out | ConvertFrom-Json
            Assert ($o.additionalContext -eq 'B147_QUEUE_ONLY_SENTINEL') "queue-only context differs: '$($o.additionalContext)'"
            Assert (-not (Test-Path -LiteralPath $queue)) 'queue-only delivery did not consume the queue'
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'route-prompt.ps1 Copilot routing + empty queue -> routing only' {
        $fixture = New-RoutePromptFixture
        try {
            $r = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-CopilotPrompt 'fix the broken date formatting')
            $o = $r.Out | ConvertFrom-Json
            Assert ($o.additionalContext -match 'Routed intent: `fix`') 'routing text missing'
            Assert ($o.additionalContext -match 'repository evidence') 'verification rail does not require repository evidence'
            Assert ($o.additionalContext -match 'not available') 'verification rail does not expose unsupported categories'
            Assert ($o.additionalContext -match 'applicable test harness') 'fix rail still unconditionally requires a regression test'
            Assert ($o.additionalContext -match 'strongest evidenced validation') 'fix rail omits the no-harness validation path'
            Assert ($o.additionalContext -match 'foreign harness') 'fix rail permits adding a foreign harness solely for a fix'
            Assert ($o.additionalContext -notmatch 'B147_.*_SENTINEL') 'unexpected Boy Scout text'
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'route-prompt.ps1 Copilot empty routing + empty queue -> no output' {
        $fixture = New-RoutePromptFixture
        try {
            $r = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-CopilotPrompt '/review')
            Assert ($r.Exit -eq 0 -and [string]::IsNullOrEmpty($r.Out)) "expected silence, got '$($r.Out)'"
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'route-prompt.ps1 Claude routing preserves real queue for Stop delivery' {
        $fixture = New-RoutePromptFixture
        $queue = Join-Path $fixture.Repo '.claude\.state\boy-scout-queue'
        New-Item -ItemType Directory -Path (Split-Path -Parent $queue) -Force | Out-Null
        [IO.File]::WriteAllText($queue, 'B147_CLAUDE_QUEUE_SENTINEL')
        try {
            $r = Invoke-Hook (Join-Path $fixture.Hooks 'route-prompt.ps1') (New-ClaudePrompt 'fix the broken date formatting')
            Assert ($r.Out -match 'Routed intent: `fix`') 'Claude routing text missing'
            Assert ($r.Out -notmatch 'B147_CLAUDE_QUEUE_SENTINEL') 'Claude path stole Boy Scout delivery'
            Assert (Test-Path -LiteralPath $queue) 'Claude path deleted the Stop delivery queue'
        } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    }

# --- VS Code's Copilot harness drops the prompt hook's output on a session's first prompt, so session-start routes it ---
It 'session-start.ps1 Copilot initialPrompt -> its rails after the preload, queue left; no initialPrompt or Claude Code -> unchanged' {
    $fixture = New-RoutePromptFixture
    $ss = Copy-HookInto (Join-Path $hooks 'session-start.ps1') $fixture.Repo
    $queue = Join-Path $fixture.Repo '.claude\.state\boy-scout-queue'
    New-Item -ItemType Directory -Path (Split-Path -Parent $queue) -Force | Out-Null
    [IO.File]::WriteAllText($queue, 'B476_QUEUE_SENTINEL')
    $first = 'Add a payment endpoint to CheckoutController'
    try {
        $r = Invoke-Hook $ss (@{ source = 'new'; initialPrompt = $first; sessionId = 's'; timestamp = 1 } | ConvertTo-Json -Compress)
        Assert ($r.Exit -eq 0) "exit $($r.Exit): $($r.Err)"
        $o = $r.Out | ConvertFrom-Json
        foreach ($ctx in $o.additionalContext, $o.hookSpecificOutput.additionalContext) {
            Assert ($ctx.StartsWith('## Session preload')) "the preload must come first: $ctx"
            Assert ($ctx -match 'Routed intent: `feature`' -and $ctx -match 'Plan gate' -and $ctx -match 'Security-sensitive surface detected') "the first prompt's rails or overlay are missing: $ctx"
        }
        Assert ($o.additionalContext -notmatch 'B476_QUEUE_SENTINEL' -and (Test-Path -LiteralPath $queue)) 'session-start took the Boy Scout queue from the prompt hook'
        $none = Invoke-Hook $ss '{"source":"new","timestamp":1}'
        Assert (($none.Out | ConvertFrom-Json).additionalContext -notmatch 'Routed intent') 'an event without initialPrompt was routed'
        $claude = Invoke-Hook $ss (@{ hook_event_name = 'SessionStart'; initialPrompt = $first } | ConvertTo-Json -Compress)
        $plain = Invoke-Hook $ss '{"hook_event_name":"SessionStart"}'
        Assert ($claude.Exit -eq 0 -and $claude.Out -eq $plain.Out -and $claude.Out -notmatch 'Routed intent') "Claude Code's output changed: $($claude.Out)"
    } finally { Remove-Item -LiteralPath $fixture.Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

# --- A change asked for in plain words gets the `change` intent: plan gate, no workflow rails ---
function Get-RouteContext { param($Surface, $Prompt)
    if ($Surface -eq 'Claude') { return (Invoke-Hook $rpPs (New-ClaudePrompt $Prompt)).Out }
    $o = (Invoke-Hook $rpPs (New-CopilotPrompt $Prompt)).Out
    if ([string]::IsNullOrWhiteSpace($o)) { return '' }
    return ($o | ConvertFrom-Json).additionalContext
}
It 'route-prompt.ps1 both surfaces -> a plain-worded multi-file change routes as change with the plan gate and no workflow rails' {
    foreach ($prompt in 'Change PricingClient, ShippingClient and TaxClient so they are async, and update their callers.', 'Address ORD-812: orders over the limit are accepted.') {
        foreach ($surface in 'Claude', 'Copilot') {
            $ctx = Get-RouteContext $surface $prompt
            Assert ($ctx -match 'Routed intent: `change`') "$surface '$prompt': change intent header missing"
            Assert ($ctx -match 'Plan gate' -and $ctx -match 'ASK FIRST') "$surface '$prompt': plan gate missing"
            Assert ($ctx -notmatch 'Diagnose root cause first' -and $ctx -notmatch 'Design check first' -and $ctx -notmatch 'green baseline') "$surface '$prompt': fix/feature/refactor rails present"
        }
    }
}
It 'route-prompt.ps1 both surfaces -> a polite plain-worded change routes the same' {
    foreach ($surface in 'Claude', 'Copilot') {
        $ctx = Get-RouteContext $surface 'Could you update the retry count in PaymentsClient to 5'
        Assert ($ctx -match 'Routed intent: `change`' -and $ctx -match 'Plan gate') "$surface polite form not routed as change"
    }
}
It 'route-prompt.ps1 both surfaces -> questions, approvals and requests that already route are not turned into change' {
    foreach ($surface in 'Claude', 'Copilot') {
        foreach ($silent in 'What does the build do?', 'yes, go ahead', 'Should we move this to another project?') {
            Assert ((Get-RouteContext $surface $silent) -notmatch 'Routed intent') "$surface '$silent' was routed"
        }
        foreach ($case in @(@('Refactor the order classes', 'refactor'), @('Add an endpoint for refunds', 'feature'), @('Fix the crash on startup', 'fix'))) {
            $ctx = Get-RouteContext $surface $case[0]
            Assert ($ctx -match ('Routed intent: `' + $case[1] + '`') -and $ctx -notmatch 'Routed intent: `change`') "$surface '$($case[0])' no longer routes as $($case[1])"
        }
    }
}

# A request to build or fix is not a design request because it holds a design word, and a design question is one
# whatever verb it lacks (read 2026-12-04 on the shipped hook: six of nine such requests misrouted).
It 'route-prompt.ps1 both surfaces -> design routes a design question and leaves a build or fix request its own workflow' {
    foreach ($surface in 'Claude', 'Copilot') {
        foreach ($case in @(
                @('Implement the design the team agreed in ORD-812.', 'feature'),
                @('Fix the approach to caching in PriceCache, it throws on a miss.', 'fix'),
                @('Add a refund endpoint. How would you handle a double refund?', 'feature'),
                @('Refactor the order classes; what are the trade-offs?', 'refactor'),
                @('Use the design the architect proposed and build the endpoint.', 'feature'),
                @('Follow the design in ORD-9 and add the export.', 'feature'),
                @('Let''s go ahead and design a fix for the export.', 'design'),
                @('Design a retry policy for the pricing client.', 'design'),
                @('Redesign the checkout flow.', 'design'),
                @('Please design the export of invoices.', 'design'),
                @('Should we use an outbox or direct publish for order events?', 'design'),
                @('Compare two options for paging the orders list and recommend one.', 'design'),
                @('Propose an architecture for exporting invoices.', 'design'),
                @('Spike: evaluate moving reports to a background job.', 'design'),
                @('How should I structure the refund flow?', 'design'),
                @('Write a design doc for the retry policy.', 'design'),
                @('Draft a design for the invoice export.', 'design'),
                @('Create a design-system button component.', 'feature'),
                @('Create the design tokens file for the theme.', 'feature'),
                @('What are the pros and cons of caching prices in memory?', 'design'))) {
            $ctx = Get-RouteContext $surface $case[0]
            Assert ($ctx -match ('Routed intent: `' + $case[1] + '`')) "$surface '$($case[0])' did not route as $($case[1])"
        }
        foreach ($silent in 'Should we move this to another project?', 'What does the design document say about retries?') {
            Assert ((Get-RouteContext $surface $silent) -notmatch 'Routed intent') "$surface '$silent' was routed"
        }
    }
}

It 'design prompt mentioning tech debt routes to design while debt cleanup in design area routes to debt' {
    foreach ($surface in 'Claude', 'Copilot') {
        foreach ($designCase in @(
                'Design multi-feature checkout and cut out tech debt',
                'Write a design doc for features A and B retiring technical debt',
                'How should we design tech debt cleanup?',
                'What''s the trade-off between fixing tech debt now vs later?')) {
            $ctx = Get-RouteContext $surface $designCase
            Assert ($ctx -match 'Routed intent: `design`') "$surface '$designCase' did not route as design: $ctx"
        }
        $debtCtx = Get-RouteContext $surface 'Clean up tech debt in the design layer'
        Assert ($debtCtx -match 'Routed intent: `debt`') "$surface debt cleanup routed wrongly: $debtCtx"
    }
}
exit (Write-TestSummary 'RoutePrompt.Tests (surface shapes)')
