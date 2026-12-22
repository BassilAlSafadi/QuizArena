<#
.SYNOPSIS
  Runs all checks on an Android device over adb and writes a PASS/FAIL log.
.PARAMETER DeviceId
  adb serial of the device (default: the first one that is online).
.PARAMETER Flutter
  Path to flutter.bat (default: the one on PATH). This project needs a recent
  stable SDK.
#>
[CmdletBinding()]
param(
    [string]$DeviceId,
    [string]$Flutter
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$logDirectory = Join-Path $repoRoot 'test-results'
$logPath = Join-Path $logDirectory ("auto-test-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$packageName = 'com.quizarena.quiz_arena'
$transcriptStarted = $false
$locationPushed = $false
$result = 0

# Runs a native program and sends its output to the console and the transcript.
# Windows PowerShell 5.1 turns anything a program writes to stderr into a
# terminating error when the preference is 'Stop', so it is relaxed here and
# only the exit code decides.
function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    $ErrorActionPreference = 'Continue'
    # Empty stderr lines would otherwise be printed as the exception type name.
    & $Executable @Arguments 2>&1 |
        ForEach-Object { "$_" -replace '^System\.Management\.Automation\.RemoteException$', '' } |
        Out-Host
}

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    Write-Host "`n--- $Label ---"
    Invoke-Native $Executable $Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Label failed with exit code $LASTEXITCODE."
    }
}

try {
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    Start-Transcript -Path $logPath | Out-Null
    $transcriptStarted = $true
    Push-Location $repoRoot
    $locationPushed = $true

    if ([string]::IsNullOrWhiteSpace($Flutter)) {
        $command = Get-Command flutter -ErrorAction SilentlyContinue
        if ($null -eq $command) {
            throw 'Flutter was not found on PATH. Pass it with -Flutter.'
        }
        $Flutter = $command.Source
    }
    elseif (-not (Test-Path $Flutter)) {
        throw "Flutter was not found at $Flutter."
    }

    # API keys for the build, if the developer has them (never written to the log).
    $defines = @()
    if (Test-Path (Join-Path $repoRoot 'env\dev.json')) {
        $defines = @('--dart-define-from-file=env/dev.json')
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

    Write-Host "Using Android device: $DeviceId"
    Write-Host "Test log: $logPath"

    Invoke-CheckedCommand 'Resolve Flutter dependencies' $Flutter @('pub', 'get')
    Invoke-CheckedCommand 'Run unit and widget tests' $Flutter @('test', '--reporter', 'expanded')
    Invoke-CheckedCommand 'Build debug APK' $Flutter (@('build', 'apk', '--debug') + $defines)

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
    Invoke-CheckedCommand 'App logcat' $adbPath @('-s', $DeviceId, 'logcat', '-d', '-s', 'flutter')
    $appProcess = "$(& $adbPath -s $DeviceId shell pidof $packageName)".Trim()
    if ([string]::IsNullOrWhiteSpace($appProcess)) {
        throw 'The app is not running a few seconds after launch.'
    }
    Write-Host "App is running (pid $appProcess)."

    Invoke-CheckedCommand 'Stop app before integration tests' $adbPath @(
        '-s', $DeviceId, 'shell', 'am', 'force-stop', $packageName
    )
    Invoke-CheckedCommand 'Run integration tests' $Flutter @(
        'test', 'integration_test', '-d', $DeviceId, '--reporter', 'expanded'
    )

    Write-Host "`nPASS: all unit, widget, install, launch, and integration checks completed."
}
catch {
    $result = 1
    Write-Host "FAIL: $($_.Exception.Message)"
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
