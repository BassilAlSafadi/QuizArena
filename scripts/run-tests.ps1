[CmdletBinding()]
param(
    [string]$DeviceId
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$logDirectory = Join-Path $repoRoot 'test-results'
$logPath = Join-Path $logDirectory ("auto-test-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$packageName = 'com.quizarena.quiz_arena'
$transcriptStarted = $false
$locationPushed = $false
$result = 0

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    Write-Output "`n--- $Label ---"
    & $Executable @Arguments 2>&1
    $commandResult = $LASTEXITCODE
    if ($commandResult -ne 0) {
        throw "$Label failed with exit code $commandResult."
    }
}

try {
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    Start-Transcript -Path $logPath | Out-Null
    $transcriptStarted = $true
    Push-Location $repoRoot
    $locationPushed = $true

    $flutter = Get-Command flutter -ErrorAction SilentlyContinue
    if ($null -eq $flutter) {
        throw 'Flutter was not found on PATH.'
    }

    $adb = Get-Command adb -ErrorAction SilentlyContinue
    if ($null -ne $adb) {
        $adbPath = $adb.Source
    }
    else {
        $sdkRoot = $env:ANDROID_SDK_ROOT
        if ([string]::IsNullOrWhiteSpace($sdkRoot)) {
            $sdkRoot = $env:ANDROID_HOME
        }
        if ([string]::IsNullOrWhiteSpace($sdkRoot)) {
            $sdkRoot = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
        }

        $adbPath = Join-Path $sdkRoot 'platform-tools\adb.exe'
        if (-not (Test-Path $adbPath)) {
            throw "adb was not found on PATH or at $adbPath."
        }
    }

    $deviceOutput = & $adbPath devices
    if ($LASTEXITCODE -ne 0) {
        throw 'adb devices failed.'
    }

    $connectedDevices = @(
        $deviceOutput | Select-Object -Skip 1 | ForEach-Object {
            if ($_ -match '^\s*(\S+)\s+device(?:\s|$)') {
                $Matches[1]
            }
        }
    )

    if ([string]::IsNullOrWhiteSpace($DeviceId)) {
        if ($connectedDevices.Count -eq 0) {
            throw 'No online Android device found. Connect an unlocked device or start an emulator.'
        }
        $DeviceId = $connectedDevices[0]
    }
    elseif ($connectedDevices -notcontains $DeviceId) {
        throw "Device '$DeviceId' is not online according to adb."
    }

    Write-Output "Using Android device: $DeviceId"
    Write-Output "Test log: $logPath"

    Invoke-CheckedCommand 'Resolve Flutter dependencies' $flutter.Source @('pub', 'get')
    Invoke-CheckedCommand 'Run unit and widget tests' $flutter.Source @('test', '--reporter', 'expanded')
    Invoke-CheckedCommand 'Build debug APK' $flutter.Source @('build', 'apk', '--debug')

    $apkPath = Join-Path $repoRoot 'build\app\outputs\flutter-apk\app-debug.apk'
    if (-not (Test-Path $apkPath)) {
        throw "Debug APK was not created at $apkPath."
    }

    Invoke-CheckedCommand 'Install debug APK' $adbPath @('-s', $DeviceId, 'install', '-r', $apkPath)
    Invoke-CheckedCommand 'Clear old app logs' $adbPath @('-s', $DeviceId, 'logcat', '-c')
    Invoke-CheckedCommand 'Launch app smoke check' $adbPath @(
        '-s', $DeviceId, 'shell', 'monkey', '-p', $packageName,
        '-c', 'android.intent.category.LAUNCHER', '1'
    )

    Start-Sleep -Seconds 3
    Write-Output "`n--- App logcat ---"
    & $adbPath -s $DeviceId logcat -d -s flutter 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not collect app logcat output.'
    }

    Invoke-CheckedCommand 'Stop app before integration tests' $adbPath @(
        '-s', $DeviceId, 'shell', 'am', 'force-stop', $packageName
    )
    Invoke-CheckedCommand 'Run integration tests' $flutter.Source @(
        'test', 'integration_test', '-d', $DeviceId, '--reporter', 'expanded'
    )

    Write-Output "`nPASS: all unit, widget, install, launch, and integration checks completed."
}
catch {
    $result = 1
    Write-Output "FAIL: $($_.Exception.Message)"
}
finally {
    if ($transcriptStarted) {
        Stop-Transcript | Out-Null
    }
    if ($locationPushed) {
        Pop-Location
    }
}

exit $result
