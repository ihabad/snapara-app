param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[a-zA-Z0-9._:-]+$')]
    [string]$Device
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$adb = Join-Path $env:LOCALAPPDATA 'Android/sdk/platform-tools/adb.exe'
$app = 'app.snapara.local'
$activity = "$app/com.example.snapara_app.MainActivity"
$run = [Guid]::NewGuid().ToString('N').Substring(0,12)
$oldLocalFirebase = $env:SNAPARA_LOCAL_FIREBASE
$oldLocalStorage = $env:SNAPARA_LOCAL_STORAGE

function Invoke-Device {
    & $adb -s $Device @args
    if ($LASTEXITCODE) { throw "ADB failed with exit $LASTEXITCODE" }
}

function Start-Fixture([string]$route, [switch]$Cold) {
    $flags = if ($Cold) { @('-f', '0x10008000') } else { @() }
    $launch = Invoke-Device shell am start -W @flags -n $activity --es route $route
    if ($launch -match '(^Error|^Exception)') { throw 'Could not launch the local test activity' }
}

function Wait-Marker([string]$pattern) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt 25) {
        $lines = @(Invoke-Device logcat -b main -d -s 'SnaparaPhase2D:I' 'flutter:I')
        foreach ($line in $lines) {
            if ($line -match "PHASE2D FAILED $run ([a-zA-Z]+)") { throw "Fixture failed: $($Matches[1])" }
            if ($line -match 'PHASE2D INVALID_ROUTE') { continue }
            $match = [regex]::Match($line, $pattern)
            if ($match.Success) { return $match }
        }
        Start-Sleep -Milliseconds 350
    }
    throw "Timed out waiting for marker $($pattern.Split(' ')[0..1] -join ' ')"
}

Push-Location $repo
try {
    $env:SNAPARA_LOCAL_FIREBASE = 'true'
    $env:SNAPARA_LOCAL_STORAGE = 'true'
    flutter build apk --debug --no-pub --flavor local -t dev/storage/phase_2d_probe.dart
    if ($LASTEXITCODE) { throw "Flutter build failed with exit $LASTEXITCODE" }

    Invoke-Device install -r 'build/app/outputs/flutter-apk/app-local-debug.apk'
    foreach ($boundary in @('reserved', 'staged', 'published')) {
        Invoke-Device shell am force-stop $app
        Start-Fixture "/arm/$run/$boundary" -Cold
        $ready = Wait-Marker "READY $run $boundary (\d+) ([a-f0-9]{32}) ([a-f0-9]{32})"
        $beforePid = $ready.Groups[1].Value
        $original = $ready.Groups[2].Value
        $pending = $ready.Groups[3].Value
        if ((Invoke-Device shell pidof $app).Trim() -ne $beforePid) {
            throw 'The write marker did not come from the active process'
        }
        Invoke-Device shell am force-stop $app
        $stillRunning = @(& $adb -s $Device shell pidof $app)
        if ($LASTEXITCODE -ne 1 -or $stillRunning.Count) { throw 'The fixture process did not terminate' }
        Start-Fixture "/recover/$run/$boundary/$original/$pending" -Cold
        $recovered = Wait-Marker "RECOVERED $run $boundary (\d+)"
        $afterPid = $recovered.Groups[1].Value
        if ($beforePid -eq $afterPid) { throw 'Recovery ran in the previous process' }
        Write-Output "PASS $boundary process termination and verified reopen (PID $beforePid to $afterPid)"
    }

    Invoke-Device shell am force-stop $app
    Start-Fixture "/background/$run" -Cold
    $null = Wait-Marker "PHASE2D BACKGROUND_READY $run"
    $windows = (Invoke-Device shell dumpsys window windows) -join "`n"
    $targetWindow = [regex]::Matches($windows, '(?ms)^\s*Window #\d+[^\r\n]*app\.snapara\.local/[^\r\n]*MainActivity[^\r\n]*\r?\n.*?(?=^\s*Window #\d+|\z)')
    if (-not ($targetWindow | Where-Object { $_.Value -match '\bSECURE\b' })) {
        throw 'The fixture activity window did not report FLAG_SECURE'
    }
    Invoke-Device shell input keyevent KEYCODE_HOME
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        $top = Invoke-Device shell dumpsys activity activities | Select-String 'topResumedActivity'
        if ($top -and ($top -notmatch 'app\.snapara\.local')) { break }
        Start-Sleep -Milliseconds 250
    } while ($clock.Elapsed.TotalSeconds -lt 8)
    if (-not $top -or ($top -match 'app\.snapara\.local')) { throw 'Home did not background the fixture' }
    Start-Sleep -Milliseconds 900
    Start-Fixture "/background/$run"
    $null = Wait-Marker "PHASE2D BACKGROUND_PASSED $run"
    Write-Output 'PASS secure window flag, background lease revocation and unchanged original after reopen'
} finally {
    $env:SNAPARA_LOCAL_FIREBASE = $oldLocalFirebase
    $env:SNAPARA_LOCAL_STORAGE = $oldLocalStorage
    Pop-Location
}
