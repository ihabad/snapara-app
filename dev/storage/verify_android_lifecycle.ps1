param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[a-zA-Z0-9._:-]+$')]
    [string]$Device,
    [switch]$IsolatedFixture,
    [switch]$Showcase
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$adb = Join-Path $env:LOCALAPPDATA 'Android/sdk/platform-tools/adb.exe'
$app = if ($IsolatedFixture) { 'app.snapara.local.physicalprobe' } else { 'app.snapara.local' }
$appPattern = [regex]::Escape($app)
$activity = "$app/com.example.snapara_app.MainActivity"
$run = [Guid]::NewGuid().ToString('N').Substring(0,12)
$oldLocalFirebase = $env:SNAPARA_LOCAL_FIREBASE
$oldLocalStorage = $env:SNAPARA_LOCAL_STORAGE
$oldIsolatedFixture = $env:SNAPARA_ISOLATED_STORAGE_FIXTURE

function Invoke-Device {
    & $adb -s $Device @args
    if ($LASTEXITCODE) { throw "ADB failed with exit $LASTEXITCODE" }
}

function Start-Fixture([string]$route, [switch]$Cold) {
    $flags = if ($Cold) { @('-f', '0x10008000') } else { @() }
    $launch = Invoke-Device shell am start -W @flags -n $activity --es route $route
    if ($launch -match '(^Error|^Exception)') { throw 'Could not launch the local test activity' }
}

function Wait-Marker([string]$pattern, [int]$TimeoutSeconds = 25) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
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
    if ($Device -notmatch '^emulator-\d+$' -and !$IsolatedFixture) {
        throw 'A physical device requires the isolated, no-replacement fixture.'
    }
    if ($Showcase -and !$IsolatedFixture) { throw 'Showcase review requires the isolated fixture.' }
    if ($IsolatedFixture) {
        $installed = @(Invoke-Device shell pm list packages $app | Where-Object { $_.Trim() -eq "package:$app" })
        if ($installed.Count) { throw 'The isolated package already exists. No replacement was attempted.' }
        $disk = (Invoke-Device shell df -k /data) -join "`n"
        $available = [regex]::Match($disk, '(?m)^\S+\s+\d+\s+\d+\s+(\d+)\s+')
        if (!$available.Success -or [long]$available.Groups[1].Value -lt 512 * 1024) {
            throw 'At least 512 MiB of available device data space is required for installation and fixtures.'
        }
    }
    $env:SNAPARA_LOCAL_FIREBASE = 'true'
    $env:SNAPARA_LOCAL_STORAGE = 'true'
    $env:SNAPARA_ISOLATED_STORAGE_FIXTURE = if ($IsolatedFixture) { 'true' } else { $null }
    flutter build apk --debug --no-pub --flavor local -t dev/storage/phase_2d_probe.dart
    if ($LASTEXITCODE) { throw "Flutter build failed with exit $LASTEXITCODE" }

    $apk = 'build/app/outputs/flutter-apk/app-local-debug.apk'
    if ($IsolatedFixture) {
        $aapt = Join-Path $env:LOCALAPPDATA 'Android/sdk/build-tools/36.0.0/aapt2.exe'
        $manifest = (& $aapt dump xmltree $apk --file AndroidManifest.xml) -join "`n"
        if ($LASTEXITCODE -or $manifest -notmatch "=`"$appPattern`"" -or
            $manifest -match 'android.permission.INTERNET|com.google.firebase.provider.FirebaseInitProvider') {
            throw 'The APK failed package isolation, Firebase initializer or network-permission inspection.'
        }
        $install = Invoke-Device install $apk
        if ($install -notcontains 'Success') { throw 'The isolated fixture did not install.' }
        Start-Fixture "/devicecheck/$run" -Cold
        $check = Wait-Marker "PHASE2D DEVICE_PASSED $run (.+)" 120
        Write-Output "PASS synthetic storage and device prerequisites $($check.Groups[1].Value)"
    } else {
        Invoke-Device install -r $apk
    }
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
    $targetWindow = [regex]::Matches($windows, "(?ms)^\s*Window #\d+[^\r\n]*$appPattern/[^\r\n]*MainActivity[^\r\n]*\r?\n.*?(?=^\s*Window #\d+|\z)")
    if (-not ($targetWindow | Where-Object { $_.Value -match '\bSECURE\b' })) {
        throw 'The fixture activity window did not report FLAG_SECURE'
    }
    Invoke-Device shell input keyevent KEYCODE_HOME
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        $top = Invoke-Device shell dumpsys activity activities | Select-String 'topResumedActivity'
        if ($top -and ($top -notmatch $appPattern)) { break }
        Start-Sleep -Milliseconds 250
    } while ($clock.Elapsed.TotalSeconds -lt 8)
    if (-not $top -or ($top -match $appPattern)) { throw 'Home did not background the fixture' }
    Start-Sleep -Milliseconds 900
    Start-Fixture "/background/$run"
    $null = Wait-Marker "PHASE2D BACKGROUND_PASSED $run"
    Write-Output 'PASS secure window flag, background lease revocation and unchanged original after reopen'
    if ($Showcase) {
        Invoke-Device shell am force-stop $app
        Start-Fixture "/showcase/$run" -Cold
        Write-Output 'Launched the approved V5 showcase for on-device display review.'
    }
} finally {
    $env:SNAPARA_LOCAL_FIREBASE = $oldLocalFirebase
    $env:SNAPARA_LOCAL_STORAGE = $oldLocalStorage
    $env:SNAPARA_ISOLATED_STORAGE_FIXTURE = $oldIsolatedFixture
    Pop-Location
}
