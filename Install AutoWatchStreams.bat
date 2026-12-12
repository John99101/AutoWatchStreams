@echo off
setlocal DisableDelayedExpansion
set "AW_INSTALL_SCRIPT=%~f0"
set "AW_INSTALL_MODE=%~1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command "$s=[IO.File]::ReadAllText($env:AW_INSTALL_SCRIPT); $p=$s -split '(?m)^:POWERSHELL\r?$',2; & ([ScriptBlock]::Create($p[1]))"
set "AW_RESULT=%ERRORLEVEL%"
if /i not "%AW_INSTALL_MODE%"=="--check" pause
exit /b %AW_RESULT%

:POWERSHELL
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$packageUrl = 'https://api.github.com/repos/Playmaxx/AutoWatchStreams/contents/AutoWatchStreams-Windows.zip?ref=main'
$installerUrl = 'https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli.exe'
$headers = @{ Accept = 'application/vnd.github.raw+json'; 'User-Agent' = 'AutoWatchStreams-Windows-Installer' }

function Get-RepositoryToken {
    if ($env:GH_TOKEN) { return $env:GH_TOKEN }

    if (Get-Command git.exe -ErrorAction SilentlyContinue) {
        $env:GIT_TERMINAL_PROMPT = '0'
        $env:GCM_INTERACTIVE = 'Never'
        $ErrorActionPreference = 'Continue'
        $request = "url=https://github.com/Playmaxx/AutoWatchStreams.git`n`n"
        $credential = $request | git.exe credential fill 2>$null
        $password = $credential | Where-Object { $_ -like 'password=*' } | Select-Object -First 1
        if ($password) { return $password.Substring(9) }
    }
}

function Save-Build($destination) {
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $packageUrl -Headers $headers -OutFile $destination
        return
    } catch {
        if (!$_.Exception.Response -or [int]$_.Exception.Response.StatusCode -notin 401, 403, 404) { throw }
    }

    # A private GitHub repository needs a credential with read access to Contents.
    $token = Get-RepositoryToken
    if ($token) {
        try {
            $headers.Authorization = "Bearer $token"
            Invoke-WebRequest -UseBasicParsing -Uri $packageUrl -Headers $headers -OutFile $destination
            return
        } catch {
            if (!$_.Exception.Response -or [int]$_.Exception.Response.StatusCode -notin 401, 403, 404) { throw }
        } finally {
            $headers.Remove('Authorization')
        }
    }

    if ($env:AW_INSTALL_MODE -eq '--check') { throw 'Set GH_TOKEN or sign into Git Credential Manager for the private repository.' }
    Write-Host 'This GitHub repository is private. Use a token with read access to its Contents.'
    $secureToken = Read-Host 'GitHub token' -AsSecureString
    if ($secureToken.Length -eq 0) { throw 'No GitHub token was entered.' }
    $secretPtr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureToken)
    try {
        $headers.Authorization = 'Bearer ' + [Runtime.InteropServices.Marshal]::PtrToStringBSTR($secretPtr)
        Invoke-WebRequest -UseBasicParsing -Uri $packageUrl -Headers $headers -OutFile $destination
    } finally {
        $headers.Remove('Authorization')
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($secretPtr)
        $secureToken.Dispose()
    }
}

$mutex = [Threading.Mutex]::new($false, 'Local\AutoWatchStreamsInstaller')
$ownsLock = $false
$stage = $null
$exitCode = 0
try {
    try { $ownsLock = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $ownsLock = $true }
    if (!$ownsLock) { throw 'Another AutoWatchStreams installer is already running.' }
    if ($env:AW_INSTALL_MODE -and $env:AW_INSTALL_MODE -ne '--check') { throw 'Supported option: --check' }

    $root = Join-Path $env:LOCALAPPDATA 'AutoWatchStreams'
    $stage = Join-Path $root ('staging-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    $zip = Join-Path $stage 'AutoWatchStreams-Windows.zip'
    Write-Host 'Downloading AutoWatchStreams from GitHub...'
    Save-Build $zip

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, (Join-Path $stage 'package'))
    $nextDist = Join-Path $stage 'package\AutoWatchStreams\Vencord\dist'
    foreach ($file in 'patcher.js', 'preload.js', 'renderer.js', 'renderer.css') {
        if (!(Test-Path -LiteralPath (Join-Path $nextDist $file) -PathType Leaf)) { throw "The download is missing $file." }
    }
    $renderer = [IO.File]::ReadAllText((Join-Path $nextDist 'renderer.js'))
    if (!$renderer.Contains('// Updater Disabled: true') -or !$renderer.Contains('AutoWatchStreams')) {
        throw 'The downloaded build does not match AutoWatchStreams.'
    }

    if ($env:AW_INSTALL_MODE -eq '--check') {
        Write-Host 'Download and build validation passed.'
    } else {
        while (Get-Process -Name Discord,DiscordPTB,DiscordCanary -ErrorAction SilentlyContinue) {
            [void](Read-Host 'Quit Discord from the Windows system tray, then press Enter')
        }
        $installer = Join-Path $stage 'VencordInstallerCli.exe'
        Write-Host 'Downloading the official Vencord installer...'
        Invoke-WebRequest -UseBasicParsing -Uri $installerUrl -UserAgent 'AutoWatchStreams-Windows-Installer' -OutFile $installer

        $vencord = Join-Path $root 'Vencord'
        New-Item -ItemType Directory -Path $vencord -Force | Out-Null
        $dist = Join-Path $vencord 'dist'
        $backup = Join-Path $vencord 'dist.previous'
        if ([IO.Directory]::Exists($backup)) {
            if ([IO.Directory]::Exists($dist)) { [IO.Directory]::Move($dist, (Join-Path $stage 'unconfirmed-dist')) }
            [IO.Directory]::Move($backup, $dist)
        }
        if ([IO.Directory]::Exists($dist)) { [IO.Directory]::Move($dist, $backup) }
        $activated = $false
        try {
            [IO.Directory]::Move($nextDist, $dist)
            $activated = $true
            $env:VENCORD_USER_DATA_DIR = $vencord
            $env:VENCORD_DEV_INSTALL = '1'
            & $installer --install --branch auto
            if ($LASTEXITCODE -ne 0) { throw "The Vencord installer exited with code $LASTEXITCODE." }
        } catch {
            if ($activated) { [IO.Directory]::Move($dist, (Join-Path $stage 'failed-dist')) }
            if ([IO.Directory]::Exists($backup)) { [IO.Directory]::Move($backup, $dist) }
            throw
        }
        if ([IO.Directory]::Exists($backup)) { [IO.Directory]::Move($backup, (Join-Path $stage 'old-dist')) }
        Write-Host 'AutoWatchStreams is installed. Open Discord to use it.'
        Write-Host 'Run this BAT again whenever you want to update or reinstall.'
    }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    $exitCode = 1
} finally {
    if ($stage -and (Test-Path -LiteralPath $stage)) {
        $resolvedStage = (Resolve-Path -LiteralPath $stage).ProviderPath
        if ($resolvedStage -eq $stage -and [IO.Path]::GetDirectoryName($resolvedStage) -eq $root) {
            Remove-Item -LiteralPath $resolvedStage -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    if ($ownsLock) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
exit $exitCode
