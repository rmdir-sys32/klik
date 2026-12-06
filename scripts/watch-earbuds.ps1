[CmdletBinding()]
param(
    [string]$Serial,
    [switch]$Snapshot,
    [switch]$Raw
)

$ErrorActionPreference = 'Stop'
$adbCommand = Get-Command adb -ErrorAction SilentlyContinue
if (-not $adbCommand) {
    throw 'ADB is not on PATH. Install Android SDK Platform Tools first.'
}
$adbPath = $adbCommand.Source
$deviceLines = @(& $adbPath devices)
if ($LASTEXITCODE -ne 0) { throw 'Could not query ADB devices.' }
$connected = @($deviceLines | Where-Object { $_ -match '^\S+\s+device$' } |
    ForEach-Object { ($_ -split '\s+')[0] })
if ($Serial) {
    if ($Serial -notin $connected) {
        throw 'The selected phone is not connected and authorized. Check adb devices.'
    }
} else {
    if ($connected.Count -ne 1) {
        throw 'Connect and authorize one phone with USB debugging, or select it with -Serial.'
    }
    $Serial = $connected[0]
}

if ($Snapshot) {
    # Routing state only; this is not a historical list of earbud presses.
    & $adbPath -s $Serial shell dumpsys media_session
    if ($LASTEXITCODE -ne 0) { throw 'Could not read media-session state.' }
    exit 0
}

Write-Host 'Tap your earbuds. Try single/double/long presses with music and Camera.'
Write-Host 'Waiting for media commands. Example: KEYCODE_MEDIA_PAUSE -> com.brave.browser'
Write-Host 'Playback-status noise is hidden. Use -Raw for diagnostic logs.'
Write-Host 'No output does not prove no command arrived; some phones omit these logs.'
Write-Host 'Ctrl+C stops logging. Nothing is saved or cleared by this script.'
& $adbPath -s $Serial logcat -T 1 -v time `
    'KlikEvents:V' 'MediaSessionService:V' 'MediaSessionRecord:V' `
    'AvrcpMediaSession:V' 'AvrcpMediaSessionService:V' `
    'AvrcpControllerService:V' 'BluetoothMediaBrowserService:V' '*:S' |
    ForEach-Object {
        if ($Raw) {
            Write-Output $_
        } elseif ($_ -match 'Sending KeyEvent.*action=ACTION_DOWN, keyCode=(KEYCODE_[A-Z0-9_]+).* to ([^/\s]+)') {
            # One line per press: ACTION_UP is the matching release, not a second tap.
            Write-Output ('{0} -> {1}' -f $Matches[1], $Matches[2])
        }
    }
if ($LASTEXITCODE -ne 0) { throw 'ADB logcat ended with an error.' }
