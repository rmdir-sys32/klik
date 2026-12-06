# Exercise the real script with deterministic ADB output; no phone required.
$ErrorActionPreference = 'Stop'
$klikTestDir = Join-Path ([System.IO.Path]::GetTempPath()) ('klik-test-' + [guid]::NewGuid())
$klikOriginalPath = $env:Path
New-Item -ItemType Directory -Path $klikTestDir | Out-Null
$klikFakeAdb = Join-Path $klikTestDir 'adb.ps1'
try {
    @'
if ($args[0] -eq 'devices') {
    'List of devices attached'
    "test-pixel`tdevice"
} elseif ($args -contains 'logcat') {
    'D/MediaSessionService: onSessionPlaybackStateChanged state=PLAYING'
    'D/MediaSessionService: Sending KeyEvent { action=ACTION_DOWN, keyCode=KEYCODE_MEDIA_PAUSE, repeatCount=0 } to com.brave.browser/Brave/34 (userId=0)'
    'D/MediaSessionService: Sending KeyEvent { action=ACTION_UP, keyCode=KEYCODE_MEDIA_PAUSE, repeatCount=0 } to com.brave.browser/Brave/34 (userId=0)'
} else {
    throw 'Unexpected ADB invocation in test.'
}
$global:LASTEXITCODE = 0
'@ | Set-Content -LiteralPath $klikFakeAdb
    $env:Path = $klikTestDir + [System.IO.Path]::PathSeparator + $klikOriginalPath
    $klikOutput = @(& "$PSScriptRoot\watch-earbuds.ps1")
    if ($klikOutput.Count -ne 1 -or $klikOutput[0] -ne 'KEYCODE_MEDIA_PAUSE -> com.brave.browser') {
        throw "Expected exactly one pause command; received: $klikOutput"
    }
    $klikRawOutput = @(& "$PSScriptRoot\watch-earbuds.ps1" -Raw)
    if ($klikRawOutput.Count -ne 3 -or $klikRawOutput[2] -notmatch 'ACTION_UP') {
        throw 'Raw mode did not preserve diagnostic lines.'
    }
    'PASS: one event per press; playback noise hidden; raw mode preserves logs.'
} finally {
    $env:Path = $klikOriginalPath
    Remove-Item -LiteralPath $klikFakeAdb -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $klikTestDir -Force -ErrorAction SilentlyContinue
}
