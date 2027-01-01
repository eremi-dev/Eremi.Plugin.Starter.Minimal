<#
.SYNOPSIS
    Makes sure the Eremi test server runs on this computer, so an online workspace runs this plugin's server half.

.DESCRIPTION
    The test server is the development edition of the Eremi server. It is never a real server:
      - only this computer reaches it (127.0.0.1, port 6100 unless EREMI_DEV_SERVER_PORT says otherwise);
      - it needs no licence key: root and 3 test persons;
      - it keeps its own database, which a real Eremi server never opens (and it never opens a real server's);
      - it loads the server half of this plugin straight from the build output under this repository's Plugin folder.

    Every run does only what is missing - running it twice changes nothing:
      1. asks the installed test server how it is (its installer's -Check);
      2. not installed: tells what would happen and ASKS before anything is installed; then downloads the Eremi server
         for this computer, checks it against Eremi's signed checksums (no valid signature, no install) and runs its
         installer with -Dev (Windows service, Windows asks for administrator rights) or -Dev -WSL (inside WSL);
      3. installed but stopped: starts it;
      4. waits until it answers as a test server and prints the address and how to connect Eremi to it.

    PLUGIN-BRIEF.md (section "Testing online") is read for the way (Windows service or WSL), the WSL account and whether
    setting up may happen without asking ("Set up automatically: allowed"). That brief is committed and travels to
    everyone who clones the repository, so "allowed" counts only after you confirmed it once in this terminal for this
    repository on this computer (kept in %LOCALAPPDATA%\Eremi\dev-server\setup-allowed, outside the repository;
    -AskFirst takes it back). Even then this script prints what it does before it does it.

    Exit codes: 0 = the test server is ready (or you chose to go on without it), 1 = failed or cancelled,
    2 = wrong options. With -CheckOnly: the installer's codes (0 ready, 10 not installed, 11 PostgreSQL missing or
    stopped, 12 not answering, 13 something else uses the port, 14 runs in WSL but Windows cannot reach it) and
    15 = it runs, but loads the plugins of another folder.

.PARAMETER Way
    service = a Windows service (simplest) · wsl = inside WSL (Linux on Windows). Default: PLUGIN-BRIEF.md, then what is
    installed, else you are asked.

.PARAMETER WslUser
    The Linux account the test server runs as inside WSL (never root). Default: PLUGIN-BRIEF.md, else WSL's default
    account, else you are asked.

.PARAMETER WslDistro
    The WSL distribution (default: WSL's default distribution).

.PARAMETER Port
    The test server's port. Default: EREMI_DEV_SERVER_PORT, else the installed one, else 6100.

.PARAMETER Channel
    Which Eremi server to download: stable (default) or beta - take the one that matches your Eremi app.

.PARAMETER Version
    A fixed Eremi server version to download (default: the newest of the channel).

.PARAMETER Yes
    Set up without asking, this once. It still prints every step.

.PARAMETER AskFirst
    Forget the confirmation of "Set up automatically: allowed" for this repository on this computer: ask again before
    anything is installed. Changes nothing else and ends.

.PARAMETER CheckOnly
    Only report; change nothing.

.PARAMETER BeforeBuild
    Before a build: stop the test server if it runs this repository's plugins. On Windows a running server keeps the
    server half's DLL open, so the build could not replace it. Never asks, never installs, always ends with 0.

.PARAMETER StartEremi
    The whole start from a terminal (for Visual Studio and Rider): stop the test server, build the plugin, make sure the
    test server runs the new build, then start Eremi with the plugin (dotnet run, without a debugger).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File dev-server\ensure.ps1

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File dev-server\ensure.ps1 -StartEremi
#>
[CmdletBinding()]
param(
    [string] $Way = '',
    [string] $WslUser = '',
    [string] $WslDistro = '',
    [int]    $Port = 0,
    [string] $Channel = 'stable',
    [string] $Version = '',
    [switch] $Yes,
    [switch] $AskFirst,
    [switch] $CheckOnly,
    [switch] $BeforeBuild,
    [switch] $StartEremi
)

$ErrorActionPreference = 'Stop'
# Invoke-WebRequest in Windows PowerShell is very slow while it draws its progress bar.
$ProgressPreference = 'SilentlyContinue'
# wsl.exe writes its own messages as UTF-16 unless told otherwise.
$env:WSL_UTF8 = '1'

# -- Fixed names: the same ones the test server's installer uses -------------------------------------------------------
$ServiceName = 'EremiDevServer'
$ProgramDir = Join-Path $env:ProgramFiles 'Eremi Dev Server'
$InstalledScript = Join-Path $ProgramDir 'install.ps1'
$RecordFile = Join-Path $ProgramDir 'eremi-dev-server.json'
$WslInstalledScript = '/opt/eremi-dev/install.sh'
$KeepAliveMark = 'eremi-dev-keepalive'
$DefaultPort = 6100
# The Eremi download store - the same address the server installers use; EREMI_DIST_URL points at a mirror.
$DownloadBase = 'https://pub-0167821e7c8746e2aecaf9e883bbcce7.r2.dev'
if ($env:EREMI_DIST_URL) { $DownloadBase = $env:EREMI_DIST_URL.TrimEnd('/') }

$RepoRoot = Split-Path -Parent $PSScriptRoot
$PluginsRoot = Join-Path $RepoRoot 'Plugin'
$BriefPath = Join-Path $RepoRoot 'PLUGIN-BRIEF.md'
# Which repositories' "Set up automatically: allowed" was confirmed in a terminal: per computer and Windows account, outside
# every repository, one repository folder per line.
$ConsentFile = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Eremi\dev-server\setup-allowed'
$script:WorkDir = $null

# -- Output and questions --------------------------------------------------------------------------------------------
function Write-Step { param([string] $Text) Write-Host "==> $Text" -ForegroundColor Cyan }
function Write-Line { param([string] $Text) Write-Host "    $Text" }
function Write-Warn { param([string] $Text) Write-Host "test server: $Text" -ForegroundColor Yellow }
function Exit-Ensure {
    param([int] $Code, [string] $Text = '')
    if ($Text) { Write-Host "test server: $Text" -ForegroundColor Red }
    if ($script:WorkDir -and (Test-Path -LiteralPath $script:WorkDir)) {
        Remove-Item -LiteralPath $script:WorkDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    exit $Code
}

$Interactive = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected

# Numbered choices; returns 1..n. Without a terminal there is nobody to ask: returns 0.
function Read-Choice {
    param([string] $Question, [string[]] $Options, [int] $Default = 1)
    if (-not $Interactive) { return 0 }
    Write-Host ''
    Write-Host $Question -ForegroundColor White
    for ($i = 0; $i -lt $Options.Count; $i++) { Write-Host ('  {0}) {1}' -f ($i + 1), $Options[$i]) }
    while ($true) {
        $answer = Read-Host "Your choice [$Default]"
        if ([string]::IsNullOrWhiteSpace($answer)) { return $Default }
        $number = 0
        if ([int]::TryParse($answer.Trim(), [ref] $number) -and $number -ge 1 -and $number -le $Options.Count) { return $number }
        Write-Host "Please type a number from 1 to $($Options.Count)."
    }
}

# -- PLUGIN-BRIEF.md, section "Testing online" -----------------------------------------------------------------------
function Read-Brief {
    $brief = @{ TestOnline = ''; Way = ''; Auto = $false; WslUser = '' }
    if (-not (Test-Path -LiteralPath $BriefPath)) { return $brief }
    foreach ($line in [IO.File]::ReadAllLines($BriefPath)) {
        if ($line -match '^\s*[-*]\s*Test online:\s*(yes|no)\b') { $brief.TestOnline = $Matches[1].ToLowerInvariant() }
        elseif ($line -match '^\s*[-*]\s*Test server on Windows:\s*(service|wsl)\b') { $brief.Way = $Matches[1].ToLowerInvariant() }
        elseif ($line -match '^\s*[-*]\s*Set up automatically:\s*(allowed|ask first)\b') { $brief.Auto = $Matches[1] -ieq 'allowed' }
        elseif ($line -match '^\s*[-*]\s*WSL account:\s*([a-z_][a-z0-9_-]{0,31})\s*$') { $brief.WslUser = $Matches[1] }
    }
    return $brief
}

# -- "Set up automatically: allowed", confirmed on this computer ----------------------------------------------------------
function Get-ConsentLines {
    try {
        if (Test-Path -LiteralPath $ConsentFile -PathType Leaf) { return @([IO.File]::ReadAllLines($ConsentFile) | Where-Object { $_.Trim() }) }
    }
    catch { }
    return @()
}

function Test-Consent { return @(Get-ConsentLines | Where-Object { $_.Trim() -ieq $RepoRoot }).Count -gt 0 }

function Save-Consent {
    New-Item -ItemType Directory -Path (Split-Path -Parent $ConsentFile) -Force | Out-Null
    $lines = @(Get-ConsentLines | Where-Object { $_.Trim() -ine $RepoRoot }) + $RepoRoot
    [IO.File]::WriteAllLines($ConsentFile, [string[]] $lines, (New-Object Text.UTF8Encoding($false)))
    Write-Line "Remembered for this repository on this computer ($ConsentFile). Undo: dev-server\ensure.ps1 -AskFirst"
}

# The brief allows setting up without asking, but nobody on this computer said so yet (the line may be another developer's,
# committed to the repository): ask once, in the terminal. Without a terminal nothing is assumed.
function Confirm-BriefConsent {
    if ($script:Auto -or -not $Brief.Auto -or $script:ConsentAsked) { return }
    $script:ConsentAsked = $true
    Write-Host ''
    Write-Line 'PLUGIN-BRIEF.md says "Set up automatically: allowed". That line is part of the repository, so it may be someone'
    Write-Line 'else''s answer - it counts on this computer only once you confirm it.'
    $choice = Read-Choice -Question 'Let this script set up the test server for this repository without asking from now on?' -Options @(
        'Yes - for this repository on this computer (every step is still printed)',
        'No - ask me each time')
    if ($choice -eq 1) { Save-Consent; $script:Auto = $true }
}

# -- Probes ----------------------------------------------------------------------------------------------------------
function Test-Port {
    param([int] $Number)
    $client = New-Object Net.Sockets.TcpClient
    try {
        $pending = $client.BeginConnect('127.0.0.1', $Number, $null, $null)
        if ($pending.AsyncWaitHandle.WaitOne(700) -and $client.Connected) { $client.EndConnect($pending); return $true }
        return $false
    }
    catch { return $false }
    finally { $client.Close() }
}

# 0 = answers as a test server, 12 = nothing answers, 13 = something else answers. Never through a proxy: the test server
# refuses requests that carry proxy headers.
function Test-Health {
    param([int] $Number)
    try {
        $request = [Net.HttpWebRequest]::Create("http://127.0.0.1:$Number/api/health")
        $request.Proxy = $null
        $request.Timeout = 3000
        $response = $request.GetResponse()
        try { $body = (New-Object IO.StreamReader($response.GetResponseStream())).ReadToEnd() }
        finally { $response.Close() }
    }
    catch [Net.WebException] {
        if ($_.Exception.Response) { return 13 }
        return 12
    }
    catch { return 12 }
    if ($body -match '"devServer"\s*:\s*true') { return 0 }
    return 13
}

function Wait-Health {
    param([int] $Number, [int] $Seconds)
    $deadline = [DateTime]::UtcNow.AddSeconds($Seconds)
    while ($true) {
        $code = Test-Health -Number $Number
        if ($code -eq 0 -or [DateTime]::UtcNow -ge $deadline) { return $code }
        Start-Sleep -Seconds 1
    }
}

function Get-RecordedPort {
    if (-not (Test-Path -LiteralPath $RecordFile)) { return 0 }
    try { $record = Get-Content -LiteralPath $RecordFile -Raw | ConvertFrom-Json } catch { return 0 }
    if ($record.port) { return [int] $record.port }
    return 0
}

# -- WSL -------------------------------------------------------------------------------------------------------------
function Get-WslArgs { if ($WslDistro) { return @('-d', $WslDistro) } return @() }

function Test-Wsl {
    if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { return $false }
    $distro = Get-WslArgs
    & wsl.exe @distro -e true 2>$null | Out-Null
    return $LASTEXITCODE -eq 0
}

function Invoke-WslText {
    param([string[]] $Arguments)
    $distro = Get-WslArgs
    return (((& wsl.exe @distro @Arguments) 2>$null) -join "`n").Trim()
}

function Start-WslKeepAlive {
    # WSL stops a distribution a few seconds after its last wsl.exe ends, the test server with it. A hidden wsl.exe that
    # only sleeps keeps it running (the installer's -Stop and -Uninstall end it again; it carries the same mark).
    $running = Get-CimInstance Win32_Process -Filter "Name = 'wsl.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($KeepAliveMark) }
    if ($running) { return }
    $prefix = ''
    if ($WslDistro) { $prefix = "-d `"$WslDistro`" " }
    Start-Process -FilePath 'wsl.exe' -WindowStyle Hidden -ArgumentList "$prefix-e sh -c `": $KeepAliveMark; exec sleep infinity`""
}

# -- The installed test server ---------------------------------------------------------------------------------------
# Which way is installed: 'service', 'wsl' or ''.
function Find-InstalledWay {
    if (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue) { return 'service' }
    if (Test-Wsl) {
        $distro = Get-WslArgs
        & wsl.exe @distro -e test -f $WslInstalledScript 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { return 'wsl' }
    }
    return ''
}

function ConvertTo-State {
    param([int] $Code, [object[]] $Lines)
    $values = @{}
    $clean = @()
    foreach ($item in $Lines) {
        $line = ([string] $item) -replace "\x1b\[[0-9;]*m", ''
        $clean += $line
        if ($line -match '^([a-z-]+):\s*(.*)$' -and -not $values.ContainsKey($Matches[1])) { $values[$Matches[1]] = $Matches[2].Trim() }
    }
    return @{ Code = $Code; Values = $values; Lines = $clean }
}

# The installer's -Check, as a state: Code (its exit code) and the "key: value" lines it printed.
function Get-ServerState {
    param([string] $SelectedWay)
    $portArgs = @()
    if ($script:PortGiven) { $portArgs = @('--port', "$script:ServerPort") }
    if ($SelectedWay -eq 'wsl') {
        if (-not (Test-Wsl)) { return (ConvertTo-State 10 @('eremi-dev-server: missing')) }
        $distro = Get-WslArgs
        $lines = & wsl.exe @distro -e sh -c "if [ -f $WslInstalledScript ]; then exec sh $WslInstalledScript --dev --check `$@; fi; echo 'eremi-dev-server: missing'; exit 10" sh @portArgs
        $code = $LASTEXITCODE
        $state = ConvertTo-State $code @($lines)
        if ($state.Code -eq 0) {
            # Inside WSL it answers; Windows reaches it only through WSL's localhost forwarding.
            Start-WslKeepAlive
            if ((Wait-Health -Number (Get-StatePort $state) -Seconds 15) -ne 0) { $state.Code = 14 }
        }
        return $state
    }
    if (-not (Test-Path -LiteralPath $InstalledScript)) { return (ConvertTo-State 10 @('eremi-dev-server: missing')) }
    $winPort = @()
    if ($script:PortGiven) { $winPort = @('-Port', "$script:ServerPort") }
    $lines = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $InstalledScript -Dev -Check @winPort
    return (ConvertTo-State $LASTEXITCODE @($lines))
}

function Get-StatePort {
    param($State)
    $address = [string] $State.Values['address']
    if ($address -match ':(\d+)\s*$') { return [int] $Matches[1] }
    return $script:ServerPort
}

# The plugin folder the installed test server loads, in the form it was recorded ('' when none).
function Test-SamePluginsRoot {
    param($State, [string] $SelectedWay)
    $recorded = [string] $State.Values['plugins-root']
    if (-not $recorded) { return $false }
    if ($SelectedWay -eq 'wsl') {
        if (-not $script:WslPluginsRoot) { return $false }
        return $recorded.TrimEnd('/') -ceq $script:WslPluginsRoot.TrimEnd('/')
    }
    return $recorded.TrimEnd('\') -ieq $PluginsRoot.TrimEnd('\')
}

function Invoke-Installed {
    # -Start / -Stop of the installed test server; returns the exit code.
    param([string] $SelectedWay, [string] $Action)
    $distro = Get-WslArgs
    if ($SelectedWay -eq 'wsl') {
        $portArgs = @()
        if ($script:PortGiven) { $portArgs = @('--port', "$script:ServerPort") }
        $flag = '--' + $Action.ToLowerInvariant()
        & wsl.exe @distro -u root -e sh -c "[ -f $WslInstalledScript ] || exit 10; exec sh $WslInstalledScript --dev $flag `$@" sh @portArgs | Out-Host
        return $LASTEXITCODE
    }
    $winPort = @()
    if ($script:PortGiven -and $Action -eq 'Start') { $winPort = @('-Port', "$script:ServerPort") }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $InstalledScript -Dev "-$Action" @winPort | Out-Host
    return $LASTEXITCODE
}

# Runs a PowerShell script elevated in its own window (Windows asks for administrator rights) and waits for it.
function Invoke-Elevated {
    param([string] $Script, [string[]] $Switches, [hashtable] $Values)
    $quote = { param([string] $Text) "'" + $Text.Replace("'", "''") + "'" }
    $call = '& ' + (& $quote $Script)
    foreach ($name in $Switches) { $call += " -$name" }
    foreach ($name in $Values.Keys) { $call += " -$name " + (& $quote ([string] $Values[$name])) }
    $text = @"
`$host.UI.RawUI.WindowTitle = 'Eremi test server - setup'
$call
`$code = `$LASTEXITCODE
Write-Host ''
if (`$code -eq 0) { Write-Host 'Finished. This window closes in a few seconds; the rest follows in your terminal.'; Start-Sleep -Seconds 6 }
else { Read-Host "The installer stopped (exit code `$code). Press Enter to close this window" | Out-Null }
exit `$code
"@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($text))
    try {
        $process = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru `
            -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded)
        return $process.ExitCode
    }
    catch {
        Write-Warn 'Windows did not get administrator rights for the setup (cancelled?).'
        return 1
    }
}

# >>> dist-sums -----------------------------------------------------------------
# The signed checksum list of the Eremi download store. Every download is checked against SHA256SUMS, and SHA256SUMS
# against its detached Ed25519 signature SHA256SUMS.sig, made with Eremi's distribution key. No list, no signature, a
# signature that does not hold or no line for the file = no install, never a warning and on.
# The public keys are built in, never fetched (a key from the store would vouch for the store): newest first, raw 32
# bytes in base64. A new key is added here, and shipped, before anything is signed with it.
# Windows has no Ed25519 of its own (neither .NET Framework nor CNG), so the check is written out below: RFC 8032
# section 5.1.7, verify only (nothing secret, so no constant time needed), on System.Numerics.BigInteger and the SHA-512
# of .NET, tested against the RFC 8032 test vectors. The block is identical in every Eremi PowerShell script that
# downloads from the store; a test holds the copies and their keys together.
$script:EremiDistKeys = @(
    'ToEvDcEtOjr8rqGHpS5eupi3aBGHHe3wRtVQp0C3Hxk='
)
$script:EremiEd25519 = $null

function ConvertTo-EremiBigInt {
    # Little-endian bytes -> a non-negative BigInteger (the extra zero byte keeps the top bit from meaning "negative").
    param([byte[]] $Bytes)
    $buffer = New-Object byte[] ($Bytes.Length + 1)
    [Array]::Copy($Bytes, $buffer, $Bytes.Length)
    return New-Object System.Numerics.BigInteger (, $buffer)
}

function Get-EremiEd25519 {
    # The curve, computed rather than typed: a wrong digit in a constant would fail every signature (or worse).
    if ($script:EremiEd25519) { return $script:EremiEd25519 }
    $n = [System.Numerics.BigInteger]
    $p = $n::Subtract($n::Pow([bigint] 2, 255), [bigint] 19)
    $d = $n::Remainder($n::Multiply($n::Subtract($p, [bigint] 121665), $n::ModPow([bigint] 121666, $n::Subtract($p, [bigint] 2), $p)), $p)
    $curve = @{
        P  = $p
        D  = $d
        D2 = $n::Remainder($n::Multiply($d, [bigint] 2), $p)
        I  = $n::ModPow([bigint] 2, $n::Divide($n::Subtract($p, [bigint] 1), [bigint] 4), $p)
        L  = $n::Add($n::Pow([bigint] 2, 252), $n::Parse('27742317777372353535851937790883648493'))
    }
    $script:EremiEd25519 = $curve
    # The base point: y = 4/5, x positive (even).
    $y = $n::Remainder($n::Multiply([bigint] 4, $n::ModPow([bigint] 5, $n::Subtract($p, [bigint] 2), $p)), $p)
    $curve.Base = ConvertFrom-EremiEd25519Point -Bytes (ConvertTo-EremiEd25519Bytes -Value $y)
    return $curve
}

function ConvertTo-EremiEd25519Bytes {
    # A field element < p as its 32 little-endian bytes.
    param([System.Numerics.BigInteger] $Value)
    $raw = $Value.ToByteArray()
    $out = New-Object byte[] 32
    [Array]::Copy($raw, $out, [Math]::Min($raw.Length, 32))
    return , $out
}

function ConvertFrom-EremiEd25519Point {
    # RFC 8032 5.1.3: 32 bytes -> a point in extended coordinates (X, Y, Z, T), or $null when it is none.
    param([byte[]] $Bytes)
    $c = Get-EremiEd25519
    $n = [System.Numerics.BigInteger]
    $p = $c.P
    $copy = New-Object byte[] 32
    [Array]::Copy($Bytes, $copy, 32)
    $sign = ($copy[31] -shr 7) -band 1
    $copy[31] = $copy[31] -band 0x7f
    $y = ConvertTo-EremiBigInt $copy
    if ($n::Compare($y, $p) -ge 0) { return $null }
    $yy = $n::Remainder($n::Multiply($y, $y), $p)
    $u = $n::Remainder($n::Add($n::Subtract($yy, [bigint] 1), $p), $p)
    $v = $n::Remainder($n::Add($n::Multiply($c.D, $yy), [bigint] 1), $p)
    $xx = $n::Remainder($n::Multiply($u, $n::ModPow($v, $n::Subtract($p, [bigint] 2), $p)), $p)
    if ($xx.IsZero) {
        if ($sign -eq 1) { return $null }
        $x = [bigint] 0
    }
    else {
        $x = $n::ModPow($xx, $n::Divide($n::Add($p, [bigint] 3), [bigint] 8), $p)
        if (-not $n::Remainder($n::Multiply($x, $x), $p).Equals($xx)) { $x = $n::Remainder($n::Multiply($x, $c.I), $p) }
        if (-not $n::Remainder($n::Multiply($x, $x), $p).Equals($xx)) { return $null }
        if ([int] (-not $x.IsEven) -ne $sign) { $x = $n::Subtract($p, $x) }
    }
    return , @($x, $y, [bigint] 1, $n::Remainder($n::Multiply($x, $y), $p))
}

function Add-EremiEd25519Point {
    # RFC 8032 5.1.4, extended coordinates. The formula is complete: it also doubles and handles the neutral element.
    param($A, $B)
    $c = $script:EremiEd25519
    $n = [System.Numerics.BigInteger]
    $p = $c.P
    $ea = $n::Remainder($n::Multiply($n::Add($n::Subtract($A[1], $A[0]), $p), $n::Add($n::Subtract($B[1], $B[0]), $p)), $p)
    $eb = $n::Remainder($n::Multiply($n::Add($A[1], $A[0]), $n::Add($B[1], $B[0])), $p)
    $ec = $n::Remainder($n::Multiply($n::Remainder($n::Multiply($A[3], $c.D2), $p), $B[3]), $p)
    $ed = $n::Remainder($n::Multiply($n::Multiply($A[2], [bigint] 2), $B[2]), $p)
    $e = $n::Subtract($eb, $ea)
    if ($e.Sign -lt 0) { $e = $n::Add($e, $p) }
    $f = $n::Subtract($ed, $ec)
    if ($f.Sign -lt 0) { $f = $n::Add($f, $p) }
    $g = $n::Add($ed, $ec)
    $h = $n::Add($eb, $ea)
    return , @($n::Remainder($n::Multiply($e, $f), $p), $n::Remainder($n::Multiply($g, $h), $p),
        $n::Remainder($n::Multiply($f, $g), $p), $n::Remainder($n::Multiply($e, $h), $p))
}

function Test-EremiEd25519 {
    # RFC 8032 5.1.7: true when $Signature is the Ed25519 signature of $Message under $PublicKey. Never throws on bad input.
    param([byte[]] $PublicKey, [byte[]] $Message, [byte[]] $Signature)
    if (-not $PublicKey -or $PublicKey.Length -ne 32 -or -not $Signature -or $Signature.Length -ne 64) { return $false }
    if ($null -eq $Message) { $Message = New-Object byte[] 0 }
    $c = Get-EremiEd25519
    $n = [System.Numerics.BigInteger]
    $p = $c.P
    $a = ConvertFrom-EremiEd25519Point -Bytes $PublicKey
    if ($null -eq $a) { return $false }
    $r = New-Object byte[] 32
    $s = New-Object byte[] 32
    [Array]::Copy($Signature, 0, $r, 0, 32)
    [Array]::Copy($Signature, 32, $s, 0, 32)
    if ($n::Compare((ConvertTo-EremiBigInt $s), $c.L) -ge 0) { return $false }

    # k = SHA-512(R || A || M) mod L
    $hashInput = New-Object byte[] (64 + $Message.Length)
    [Array]::Copy($r, 0, $hashInput, 0, 32)
    [Array]::Copy($PublicKey, 0, $hashInput, 32, 32)
    [Array]::Copy($Message, 0, $hashInput, 64, $Message.Length)
    $sha = [System.Security.Cryptography.SHA512]::Create()
    try { $digest = $sha.ComputeHash($hashInput) } finally { $sha.Dispose() }
    $k = ConvertTo-EremiEd25519Bytes -Value ($n::Remainder((ConvertTo-EremiBigInt $digest), $c.L))

    # [S]B + [k](-A), both scalars in one pass (Straus), must encode to R.
    $negA = @($n::Remainder($n::Subtract($p, $a[0]), $p), $a[1], $a[2], $n::Remainder($n::Subtract($p, $a[3]), $p))
    $both = Add-EremiEd25519Point $c.Base $negA
    $q = @([bigint] 0, [bigint] 1, [bigint] 1, [bigint] 0)
    for ($i = 255; $i -ge 0; $i--) {
        $q = Add-EremiEd25519Point $q $q
        $sBit = ($s[$i -shr 3] -shr ($i -band 7)) -band 1
        $kBit = ($k[$i -shr 3] -shr ($i -band 7)) -band 1
        if ($sBit -and $kBit) { $q = Add-EremiEd25519Point $q $both }
        elseif ($sBit) { $q = Add-EremiEd25519Point $q $c.Base }
        elseif ($kBit) { $q = Add-EremiEd25519Point $q $negA }
    }
    $zInverse = $n::ModPow($q[2], $n::Subtract($p, [bigint] 2), $p)
    $x = $n::Remainder($n::Multiply($q[0], $zInverse), $p)
    $encoded = ConvertTo-EremiEd25519Bytes -Value ($n::Remainder($n::Multiply($q[1], $zInverse), $p))
    if (-not $x.IsEven) { $encoded[31] = $encoded[31] -bor 0x80 }
    for ($i = 0; $i -lt 32; $i++) { if ($encoded[$i] -ne $r[$i]) { return $false } }
    return $true
}

function Test-EremiDistSums {
    # True when $SignatureText (the content of SHA256SUMS.sig) is a signature of $Sums by one of $script:EremiDistKeys.
    param([byte[]] $Sums, [string] $SignatureText)
    if (-not $Sums -or -not $SignatureText) { return $false }
    $text = $SignatureText.Trim()
    if ($text -notmatch '^[A-Za-z0-9+/]{86}==$') { return $false }
    $signature = [Convert]::FromBase64String($text)
    foreach ($key in $script:EremiDistKeys) {
        if ($key -notmatch '^[A-Za-z0-9+/]{43}=$') { continue }
        if (Test-EremiEd25519 -PublicKey ([Convert]::FromBase64String($key)) -Message $Sums -Signature $signature) { return $true }
    }
    return $false
}

function Get-EremiSumsEntry {
    # The SHA-256 (lower case) that $Sums lists for exactly $Name, or $null. sha256sum writes "<hash>  <name>" in text
    # mode and "<hash> *<name>" in binary mode.
    param([byte[]] $Sums, [string] $Name)
    foreach ($line in ([Text.Encoding]::UTF8.GetString($Sums) -split "`n")) {
        $match = [regex]::Match($line.TrimEnd("`r"), '^([0-9A-Fa-f]{64}) [ *](.+)$')
        if ($match.Success -and $match.Groups[2].Value -ceq $Name) { return $match.Groups[1].Value.ToLowerInvariant() }
    }
    return $null
}

function Get-EremiDistProblem {
    # $null when $FilePath is the file the signed list names - then $script:EremiDistSha256 is its hash. Otherwise one
    # sentence saying why not.
    param([string] $SumsPath, [string] $SignaturePath, [string] $FilePath)
    $script:EremiDistSha256 = $null
    if (-not (Test-Path -LiteralPath $SumsPath -PathType Leaf)) { return 'the checksum list SHA256SUMS is missing' }
    if (-not (Test-Path -LiteralPath $SignaturePath -PathType Leaf)) {
        return 'the signature SHA256SUMS.sig is missing - an unsigned checksum list is not trusted'
    }
    $sums = [IO.File]::ReadAllBytes($SumsPath)
    if (-not (Test-EremiDistSums -Sums $sums -SignatureText ([IO.File]::ReadAllText($SignaturePath)))) {
        return 'the signature of SHA256SUMS does not hold - this is not a checksum list Eremi published'
    }
    $name = Split-Path -Leaf $FilePath
    $expected = Get-EremiSumsEntry -Sums $sums -Name $name
    if (-not $expected) { return "SHA256SUMS has no line for $name" }
    if ((Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
        return "checksum mismatch - $name is not the published file"
    }
    $script:EremiDistSha256 = $expected
    return $null
}
# <<< dist-sums -----------------------------------------------------------------

# -- Download ----------------------------------------------------------------------------------------------------------
# The Eremi server archive for $Rid from the download store, checked against the signed SHA256SUMS, unpacked into a
# new folder. Returns the path of the installer inside it.
function Get-ServerArchive {
    param([string] $Rid, [string] $Extension)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $script:WorkDir = Join-Path ([IO.Path]::GetTempPath()) ('eremi-test-server-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $script:WorkDir -Force | Out-Null
    $channel = $Channel.ToLowerInvariant()
    if ($channel -notin @('stable', 'beta')) { Exit-Ensure 2 "-Channel is stable or beta, not '$Channel'." }
    $serverVersion = $Version
    if (-not $serverVersion) {
        Write-Step "Looking up the newest $channel Eremi server"
        try { $serverVersion = [string] (Invoke-RestMethod -Uri "$DownloadBase/server/$channel/latest.json" -UseBasicParsing).version }
        catch { Exit-Ensure 1 "the Eremi download store does not answer ($DownloadBase). Check the internet connection, or pass -Version." }
    }
    if ($serverVersion -notmatch '^[0-9A-Za-z.-]+$') { Exit-Ensure 1 "no usable server version ('$serverVersion')." }
    $archive = "eremi-api-$serverVersion-$Rid.$Extension"
    $archivePath = Join-Path $script:WorkDir $archive
    Write-Step "Downloading the Eremi server $serverVersion ($Rid)"
    try { Invoke-WebRequest -Uri "$DownloadBase/server/$channel/$serverVersion/$archive" -OutFile $archivePath -UseBasicParsing }
    catch { Exit-Ensure 1 "download failed: $DownloadBase/server/$channel/$serverVersion/$archive" }
    # The list counts only with Eremi's signature (dist-sums block above), checked over the exact bytes the store sent: no
    # signature, a wrong one, no line for the archive or a mismatch = nothing is installed.
    $sumsPath = Join-Path $script:WorkDir 'SHA256SUMS'
    $signaturePath = Join-Path $script:WorkDir 'SHA256SUMS.sig'
    try { Invoke-WebRequest -Uri "$DownloadBase/server/$channel/$serverVersion/SHA256SUMS" -OutFile $sumsPath -UseBasicParsing }
    catch { Exit-Ensure 1 'the checksum list (SHA256SUMS) is not available - not installing an unchecked download.' }
    try { Invoke-WebRequest -Uri "$DownloadBase/server/$channel/$serverVersion/SHA256SUMS.sig" -OutFile $signaturePath -UseBasicParsing }
    catch { Remove-Item -LiteralPath $signaturePath -Force -ErrorAction SilentlyContinue }
    $problem = Get-EremiDistProblem -SumsPath $sumsPath -SignaturePath $signaturePath -FilePath $archivePath
    if ($problem) { Exit-Ensure 1 "$problem - nothing was installed." }
    Write-Line 'signature and checksum ok'
    $payload = Join-Path $script:WorkDir 'server'
    New-Item -ItemType Directory -Path $payload -Force | Out-Null
    if ($Extension -eq 'zip') { Expand-Archive -LiteralPath $archivePath -DestinationPath $payload -Force }
    else {
        & tar.exe -xzf $archivePath -C $payload
        if ($LASTEXITCODE -ne 0) { Exit-Ensure 1 'could not unpack the server archive (tar.exe).' }
    }
    $installer = Join-Path $payload 'install.ps1'
    if (-not (Test-Path -LiteralPath $installer)) { Exit-Ensure 1 'the server archive holds no installer (install.ps1).' }
    if (-not (Select-String -LiteralPath $installer -SimpleMatch -Pattern '--eremi-dev-server' -Quiet)) {
        Exit-Ensure 1 "the Eremi server $serverVersion is too old for the test server. Try -Channel beta, or wait for the next Eremi server release."
    }
    return $installer
}

# -- What the person reads before anything is installed --------------------------------------------------------------
function Write-Plan {
    param([string] $SelectedWay, [string] $Account)
    Write-Host ''
    Write-Host 'What setting up the test server does:' -ForegroundColor White
    if ($SelectedWay -eq 'wsl') {
        Write-Line '1. downloads the Eremi server for Linux from the Eremi download store and checks its signed checksum'
        Write-Line "2. installs it inside WSL as the service eremi-dev (folder /opt/eremi-dev), running as your Linux account '$Account'"
        Write-Line '3. installs PostgreSQL inside WSL with apt if it is missing, and creates the test server''s own database'
    }
    else {
        Write-Line '1. downloads the Eremi server for Windows from the Eremi download store and checks its signed checksum'
        Write-Line "2. installs it as the Windows service '$ServiceName' in $ProgramDir - Windows asks for administrator rights once"
        Write-Line '3. installs PostgreSQL 17 with winget if this computer has none; an existing PostgreSQL is asked once for'
        Write-Line '   the password of its superuser, to create the test server''s own database account'
    }
    Write-Line "4. it listens on http://127.0.0.1:$script:ServerPort only and loads this plugin's server half from"
    Write-Line "   $PluginsRoot"
    Write-Line '5. no licence key: root and 3 test persons. Its own database - never put real data on it.'
    if ($SelectedWay -eq 'wsl') { Write-Line "Remove it later: wsl -u root sh $WslInstalledScript --dev --uninstall" }
    else { Write-Line "Remove it later: `"$InstalledScript`" -Dev -Uninstall (as administrator)" }
}

# -- WSL account and readiness before an install ---------------------------------------------------------------------
function Resolve-WslAccount {
    if (-not (Test-Wsl)) {
        Exit-Ensure 1 'WSL is not set up on this computer. Install it with "wsl --install" (then restart), or choose the Windows service.'
    }
    if ((Invoke-WslText @('-e', 'sh', '-c', '[ -d /run/systemd/system ] && echo yes')) -ne 'yes') {
        Exit-Ensure 1 'systemd is not running in WSL. Add "[boot]" and "systemd=true" to /etc/wsl.conf inside WSL, run "wsl --shutdown" in Windows, then try again.'
    }
    $account = $WslUser
    if (-not $account) { $account = Invoke-WslText @('-e', 'id', '-un') }
    if (-not $account -or $account -eq 'root') {
        Write-Host ''
        Write-Host 'The test server runs as your own Linux account inside WSL, never as root.'
        if (-not $Interactive) { Exit-Ensure 1 'pass -WslUser <name> or write "WSL account: <name>" into PLUGIN-BRIEF.md.' }
        $account = (Read-Host 'Your Linux account name in WSL').Trim()
    }
    if ($account -notmatch '^[a-z_][a-z0-9_-]{0,31}$' -or $account -eq 'root') { Exit-Ensure 2 "'$account' is not a usable Linux account name." }
    $distro = Get-WslArgs
    & wsl.exe @distro -e id -u $account 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { Exit-Ensure 1 "WSL has no account '$account'. Create it with: wsl -u root adduser $account" }
    return $account
}

function Get-WslRid {
    switch (Invoke-WslText @('-e', 'uname', '-m')) {
        'x86_64' { return 'linux-x64' }
        'aarch64' { return 'linux-arm64' }
        default { Exit-Ensure 1 'the Eremi server has no build for this WSL distribution''s processor.' }
    }
}

# -- Install -----------------------------------------------------------------------------------------------------------
function Install-TestServer {
    param([string] $SelectedWay, [string] $Account)
    if ($SelectedWay -eq 'wsl') {
        $installer = Get-ServerArchive -Rid (Get-WslRid) -Extension 'tar.gz'
        $values = @{ PluginsRoot = $PluginsRoot; WslUser = $Account }
        if ($WslDistro) { $values.WslDistro = $WslDistro }
        if ($script:PortGiven) { $values.Port = "$script:ServerPort" }
        Write-Step 'Installing the test server inside WSL (the installer asks WSL for root itself)'
        $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $installer, '-Dev', '-WSL', '-Yes')
        foreach ($name in $values.Keys) { $arguments += @("-$name", [string] $values[$name]) }
        & powershell.exe @arguments | Out-Host
        return $LASTEXITCODE
    }
    if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
        Exit-Ensure 1 'the Windows service needs an x64 computer - use the WSL way (-Way wsl) on this one.'
    }
    $installer = Get-ServerArchive -Rid 'win-x64' -Extension 'zip'
    # PostgreSQL missing: the installer installs it and knows its superuser password, nothing to ask. PostgreSQL there:
    # the installer asks for that password in its own window (it is used once and not stored).
    $lines = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $installer -Dev -Check
    $pgMissing = ((ConvertTo-State 0 @($lines)).Values['postgresql'] -like 'missing*')
    $switches = @('Dev')
    if ($pgMissing) { $switches += 'Yes' }
    $values = @{ PluginsRoot = $PluginsRoot }
    if ($script:PortGiven) { $values.Port = "$script:ServerPort" }
    Write-Step 'Installing the test server as a Windows service (a second window opens with administrator rights)'
    if (-not $pgMissing) { Write-Line 'That window asks "Install it?" and then for the password of your PostgreSQL superuser.' }
    return (Invoke-Elevated -Script $installer -Switches $switches -Values $values)
}

# -- Ready -------------------------------------------------------------------------------------------------------------
function Write-Ready {
    param($State, [string] $SelectedWay)
    $address = [string] $State.Values['address']
    if (-not $address) { $address = "http://127.0.0.1:$script:ServerPort" }
    Write-Host ''
    Write-Host "Test server ready: $address" -ForegroundColor Green
    Write-Line 'Only this computer reaches it. No licence key: root and 3 test persons. Its own database - no real data.'
    Write-Line "It runs the server half of this plugin from $PluginsRoot (your build)."
    if ($State.Values['setup'] -eq 'unclaimed') {
        Write-Host ''
        Write-Host 'Connect Eremi to it once:' -ForegroundColor White
        Write-Line "1. In Eremi: New workspace > Online > address $address"
        $code = [string] $State.Values['setup-code']
        if ($code) { Write-Line "2. Setup code: $code" }
        elseif ($SelectedWay -eq 'wsl') { Write-Line "2. Setup code: wsl sh $WslInstalledScript --dev --check (line setup-code)" }
        else { Write-Line "2. Setup code: `"$InstalledScript`" -Dev -Check (line setup-code)" }
        Write-Line '3. Follow the guide: it creates your administrator and a workspace on the test server.'
    }
    else {
        Write-Line "Open your online workspace on $address (New workspace > Online, if this Eremi does not list it yet)."
    }
    Write-Line 'Eremi shows "Development server" in the title bar while you work on it.'
    Write-Line 'After every build of the server half the test server has to restart to run it - the F5 entry'
    Write-Line '"Eremi + test server" does that (or run this script with -BeforeBuild before and without it after the build).'
}

# -- Main --------------------------------------------------------------------------------------------------------------
if ($env:OS -ne 'Windows_NT') { Exit-Ensure 2 'this script is for Windows - on Linux and macOS run dev-server/ensure.sh.' }
$Way = $Way.Trim().ToLowerInvariant()
if ($Way -notin @('', 'service', 'wsl')) { Exit-Ensure 2 "-Way is service or wsl, not '$Way'." }
if (@($CheckOnly, $BeforeBuild, $StartEremi, $AskFirst | Where-Object { $_ }).Count -gt 1) {
    Exit-Ensure 2 '-CheckOnly, -BeforeBuild, -StartEremi and -AskFirst cannot be combined.'
}
if (-not (Test-Path -LiteralPath $PluginsRoot -PathType Container)) { Exit-Ensure 2 "the plugin folder $PluginsRoot is missing." }
# The installer records the resolved path; compare like with like.
$PluginsRoot = (Resolve-Path -LiteralPath $PluginsRoot).ProviderPath.TrimEnd('\')
$script:WslPluginsRoot = ''

if ($AskFirst) {
    $kept = @(Get-ConsentLines | Where-Object { $_.Trim() -ine $RepoRoot })
    if ($kept.Count -gt 0) { [IO.File]::WriteAllLines($ConsentFile, [string[]] $kept, (New-Object Text.UTF8Encoding($false))) }
    else { Remove-Item -LiteralPath $ConsentFile -Force -ErrorAction SilentlyContinue }
    Write-Line 'This computer asks again before the test server is set up for this repository.'
    exit 0
}

$Brief = Read-Brief
if (-not $Way) { $Way = $Brief.Way }
if (-not $WslUser) { $WslUser = $Brief.WslUser }
# Without asking: -Yes, or the brief's "allowed" once it was confirmed on this computer (Confirm-BriefConsent).
$Auto = $Yes.IsPresent -or ($Brief.Auto -and (Test-Consent))
$script:ConsentAsked = $false

$script:PortGiven = $Port -gt 0
$script:ServerPort = $Port
if (-not $script:PortGiven -and $env:EREMI_DEV_SERVER_PORT) {
    $parsed = 0
    if (-not [int]::TryParse($env:EREMI_DEV_SERVER_PORT, [ref] $parsed) -or $parsed -lt 1 -or $parsed -gt 65535) {
        Exit-Ensure 2 "EREMI_DEV_SERVER_PORT='$env:EREMI_DEV_SERVER_PORT' is not a port number."
    }
    $script:ServerPort = $parsed
    $script:PortGiven = $true
}
if (-not $script:PortGiven) {
    $script:ServerPort = Get-RecordedPort
    if ($script:ServerPort -eq 0) { $script:ServerPort = $DefaultPort }
}

# Before a build: only when the test server runs, and only when it runs this repository's plugins.
if ($BeforeBuild) {
    if (-not (Test-Port -Number $script:ServerPort)) { exit 0 }
    if (-not $Way) { $Way = Find-InstalledWay }
    if (-not $Way) { exit 0 }
    if ($Way -eq 'wsl') { $script:WslPluginsRoot = Invoke-WslText @('-e', 'wslpath', '-a', '-u', $PluginsRoot) }
    $state = Get-ServerState -SelectedWay $Way
    if ($state.Values['service'] -like 'running*' -and (Test-SamePluginsRoot -State $state -SelectedWay $Way)) {
        Write-Step 'Stopping the test server for the build (it starts again with the new server half afterwards)'
        $code = Invoke-Installed -SelectedWay $Way -Action 'Stop'
        if ($code -ne 0) { Write-Warn "could not stop it (exit code $code) - the build may not be able to replace the server half." }
    }
    exit 0
}

if ($StartEremi) {
    $gui = Get-ChildItem -LiteralPath $PluginsRoot -Filter '*.Plugin.GUI.csproj' -Recurse -Depth 1 | Select-Object -First 1
    if (-not $gui) { Exit-Ensure 2 "no *.Plugin.GUI project under $PluginsRoot." }
    $self = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath)
    $pass = @()
    foreach ($name in 'Way', 'WslUser', 'WslDistro', 'Channel', 'Version') {
        $value = (Get-Variable -Name $name -ValueOnly)
        if ($value) { $pass += @("-$name", [string] $value) }
    }
    if ($Port -gt 0) { $pass += @('-Port', "$Port") }
    if ($Yes) { $pass += '-Yes' }
    & powershell.exe @self -BeforeBuild @pass
    Write-Step "Building $($gui.BaseName)"
    & dotnet build $gui.FullName '-t:Build;EremiPrepareDevStart'
    if ($LASTEXITCODE -ne 0) { Exit-Ensure 1 'the build failed - see above.' }
    & powershell.exe @self @pass
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Step 'Starting Eremi with this plugin'
    & dotnet run --no-build --project $gui.FullName
    exit $LASTEXITCODE
}

if ($Brief.TestOnline -eq 'no' -and -not $CheckOnly) {
    Write-Warn 'PLUGIN-BRIEF.md says this plugin is not tested online - going on, because the test server was asked for.'
}

if (-not $Way) { $Way = Find-InstalledWay }
if ($Way -eq 'wsl' -and (Test-Wsl)) { $script:WslPluginsRoot = Invoke-WslText @('-e', 'wslpath', '-a', '-u', $PluginsRoot) }

$state = $null
if ($Way) { $state = Get-ServerState -SelectedWay $Way } else { $state = ConvertTo-State 10 @('eremi-dev-server: missing') }

if ($CheckOnly) {
    if (-not $Way) { Write-Host 'eremi-dev-server: missing' } else { $state.Lines | ForEach-Object { Write-Host $_ } }
    if ($state.Code -eq 0 -and -not (Test-SamePluginsRoot -State $state -SelectedWay $Way)) {
        Write-Host "this-plugin: not loaded (the test server loads '$($state.Values['plugins-root'])')"
        exit 15
    }
    exit $state.Code
}

# Not installed: say what would happen and ask.
if ($state.Code -eq 10) {
    if ((Test-Health -Number $script:ServerPort) -eq 0) {
        Exit-Ensure 1 "a test server already answers on http://127.0.0.1:$script:ServerPort, but its installation is not where this script looks (way '$Way'). Correct ""Test server on Windows"" in PLUGIN-BRIEF.md or pass -Way service / -Way wsl."
    }
    Write-Host ''
    Write-Host 'The Eremi test server is not installed on this computer yet.' -ForegroundColor White
    Write-Line 'It is a small Eremi server only for testing: online workspaces on it run this plugin''s server half from your'
    Write-Line 'build. It runs only on this computer and never touches a real Eremi server.'
    Confirm-BriefConsent
    if (-not $Way) {
        if ($Auto) { $Way = 'service'; Write-Line 'Way: Windows service (nothing else chosen in PLUGIN-BRIEF.md).' }
        else {
            $choice = Read-Choice -Question 'How shall it run?' -Options @(
                'As a Windows service - the simplest way (recommended)',
                'Inside WSL (Linux on Windows) - if you work with WSL anyway',
                'Not now - go on without the test server',
                'Cancel')
            switch ($choice) {
                1 { $Way = 'service' }
                2 { $Way = 'wsl' }
                3 { Write-Warn 'not installed - online workspaces cannot run this plugin''s server half.'; exit 0 }
                0 { Exit-Ensure 1 'run dev-server\ensure.ps1 in a terminal to set it up (there you can also confirm "Set up automatically: allowed" once).' }
                default { Exit-Ensure 1 'cancelled - nothing was changed.' }
            }
            Write-Line 'Tip: note it in PLUGIN-BRIEF.md under "Testing online", then you are not asked again.'
        }
    }
    $account = ''
    if ($Way -eq 'wsl') { $account = Resolve-WslAccount; $script:WslPluginsRoot = Invoke-WslText @('-e', 'wslpath', '-a', '-u', $PluginsRoot) }
    Write-Plan -SelectedWay $Way -Account $account
    if ($Auto) { Write-Host ''; Write-Line 'Setting it up now: allowed without asking (confirmed on this computer, or -Yes).' }
    else {
        $choice = Read-Choice -Question 'Install the test server now?' -Options @('Yes, install it', 'Not now - go on without the test server', 'Cancel')
        switch ($choice) {
            1 { }
            2 { Write-Warn 'not installed - online workspaces cannot run this plugin''s server half.'; exit 0 }
            0 { Exit-Ensure 1 'run dev-server\ensure.ps1 in a terminal to set it up (there you can also confirm "Set up automatically: allowed" once).' }
            default { Exit-Ensure 1 'cancelled - nothing was changed.' }
        }
    }
    $code = Install-TestServer -SelectedWay $Way -Account $account
    if ($code -ne 0 -and $code -ne 14) { Exit-Ensure 1 "the installer stopped (exit code $code) - its message above says why." }
    $state = Get-ServerState -SelectedWay $Way
}

# Installed, but it loads another plugin folder: one server, one folder - switch it?
if ($state.Code -in @(0, 11, 12, 14) -and -not (Test-SamePluginsRoot -State $state -SelectedWay $Way)) {
    $other = [string] $state.Values['plugins-root']
    if (-not $other) { $other = '(no folder)' }
    Write-Host ''
    Write-Host 'The test server runs the plugins of another folder:' -ForegroundColor White
    Write-Line $other
    Write-Line 'It runs one folder at a time. Switching installs the program again; its data and databases stay.'
    Confirm-BriefConsent
    $switch = $Auto
    if ($Auto) { Write-Line 'Switching it to this repository: allowed without asking (confirmed on this computer, or -Yes).' }
    else {
        $choice = Read-Choice -Question "Let it run the plugins of this repository ($PluginsRoot)?" -Options @(
            'Yes, switch it to this repository', 'No - keep the other folder and go on', 'Cancel')
        switch ($choice) {
            1 { $switch = $true }
            2 { Write-Warn 'kept - online workspaces on it do not run this plugin''s server half.' }
            0 { Exit-Ensure 1 'run dev-server\ensure.ps1 in a terminal to switch it.' }
            default { Exit-Ensure 1 'cancelled - nothing was changed.' }
        }
    }
    if ($switch) {
        $account = ''
        if ($Way -eq 'wsl') { $account = Resolve-WslAccount }
        $code = Install-TestServer -SelectedWay $Way -Account $account
        if ($code -ne 0 -and $code -ne 14) { Exit-Ensure 1 "the installer stopped (exit code $code) - its message above says why." }
        $state = Get-ServerState -SelectedWay $Way
    }
}

# Installed but not running: start it (starting installs nothing, so it does not ask).
if ($state.Code -in @(11, 12)) {
    Write-Step 'Starting the test server'
    $code = Invoke-Installed -SelectedWay $Way -Action 'Start'
    if ($Way -eq 'service' -and $code -in @(3, 11)) {
        # The developer may start the test server's own service; starting a stopped PostgreSQL service needs an administrator.
        Write-Host ''
        Write-Host 'Starting it (or its PostgreSQL) needs administrator rights on this computer.' -ForegroundColor White
        Confirm-BriefConsent
        $elevate = $Auto
        if (-not $Auto) {
            $choice = Read-Choice -Question 'Start it with administrator rights?' -Options @('Yes', 'Not now - go on without the test server', 'Cancel')
            switch ($choice) {
                1 { $elevate = $true }
                2 { Write-Warn 'not started.'; exit 0 }
                0 { Exit-Ensure 1 'run dev-server\ensure.ps1 in a terminal to start it.' }
                default { Exit-Ensure 1 'cancelled.' }
            }
        }
        if ($elevate) { [void] (Invoke-Elevated -Script $InstalledScript -Switches @('Dev', 'Start') -Values @{}) }
    }
    $state = Get-ServerState -SelectedWay $Way
}

if ($state.Code -eq 0) {
    Write-Ready -State $state -SelectedWay $Way
    Exit-Ensure 0
}

$port = Get-StatePort $state
switch ($state.Code) {
    13 { Exit-Ensure 1 "another program answers on port $port. Stop it, or give the test server another port (EREMI_DEV_SERVER_PORT, then run this again)." }
    14 { Exit-Ensure 1 "the test server runs in WSL, but Windows cannot reach http://127.0.0.1:$port. Turn on localhost forwarding for WSL (%UserProfile%\.wslconfig: [wsl2] localhostForwarding=true), run 'wsl --shutdown' and try again." }
    10 { Exit-Ensure 1 'the test server is still not installed - see the messages above.' }
    11 { Exit-Ensure 1 'PostgreSQL is not running, so the test server cannot start. Start PostgreSQL (Windows: Services), then run this again.' }
    12 { Exit-Ensure 1 "the test server does not answer on port $port. Its log: Event Viewer > Windows Logs > Application (Windows service), or journalctl -u eremi-dev inside WSL." }
    default { Exit-Ensure 1 "unexpected state (code $($state.Code)) - see the messages above." }
}
