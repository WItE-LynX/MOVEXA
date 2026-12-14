#requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$AndroidDir = Join-Path $ProjectRoot 'android'
$KeyPropertiesPath = Join-Path $AndroidDir 'key.properties'
$CanonicalKeystore = 'C:\MOVEXA_KEYS\movexa-release.jks'
$LegacyKeystore = 'C:\MOVEXA_KEYS\mkey\movexa-release.jks'
$DevJsonPath = Join-Path $ProjectRoot 'env\dev.json'
$FlutterPath = 'C:\dev\flutter\bin\flutter.bat'
$AdbPath = 'C:\dev\Android\Sdk\platform-tools\adb.exe'
$BuildToolsDir = 'C:\dev\Android\Sdk\build-tools'
$ApkPath = Join-Path $ProjectRoot 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'
$VerifyScript = Join-Path $PSScriptRoot 'verify_signing.ps1'

function Write-Section {
    param([string]$Text)
    Write-Host ""
    Write-Host ("== " + $Text + " ==")
}

function Write-Ok {
    param([string]$Text)
    Write-Host ("  OK   " + $Text)
}

function Write-Missing {
    param([string]$Text)
    Write-Host ("  MISS " + $Text)
}

function Find-Keytool {
    $known = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot\bin\keytool.exe'
    if (Test-Path -LiteralPath $known -PathType Leaf) {
        return $known
    }

    $root = 'C:\Program Files\Eclipse Adoptium'
    if (-not (Test-Path -LiteralPath $root)) {
        return $null
    }

    $candidates = @()
    $candidates += Get-ChildItem -LiteralPath $root -Recurse -File -Filter 'keytool.exe' -ErrorAction SilentlyContinue |
        Where-Object { $_.DirectoryName -match '\\bin$' }

    $preferred = $candidates |
        Where-Object { $_.FullName -match 'jdk-17' } |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($null -ne $preferred) {
        return $preferred.FullName
    }

    $fallback = $candidates | Sort-Object FullName -Descending | Select-Object -First 1
    if ($null -ne $fallback) {
        return $fallback.FullName
    }

    return $null
}

function Find-ApkSigner {
    if (-not (Test-Path -LiteralPath $BuildToolsDir)) {
        return $null
    }

    $ordered = @()
    foreach ($dir in (Get-ChildItem -LiteralPath $BuildToolsDir -Directory -ErrorAction SilentlyContinue)) {
        $base = ($dir.Name -split '-')[0]
        $version = [version]'0.0.0'
        try {
            $version = [version]$base
        } catch {
            # Preview or vendor-specific directory: sort it last.
        }
        $ordered += [pscustomobject]@{
            Version = $version
            Path    = $dir.FullName
        }
    }

    foreach ($item in ($ordered | Sort-Object -Property Version -Descending)) {
        $candidate = Join-Path $item.Path 'apksigner.bat'
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    return $null
}

function Find-Adb {
    if (Test-Path -LiteralPath $AdbPath -PathType Leaf) {
        return $AdbPath
    }
    $command = Get-Command adb -ErrorAction SilentlyContinue
    if ($null -ne $command) {
        return $command.Source
    }
    return $null
}

function Resolve-Keystore {
    if (Test-Path -LiteralPath $CanonicalKeystore -PathType Leaf) {
        return $CanonicalKeystore
    }
    if (Test-Path -LiteralPath $LegacyKeystore -PathType Leaf) {
        return $LegacyKeystore
    }
    return $null
}

function ConvertFrom-SecureStringPlain {
    param([Security.SecureString]$SecureValue)
    if ($null -eq $SecureValue) {
        return ''
    }

    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureValue)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

function ConvertTo-PropertiesValue {
    param([string]$Value)
    if ($null -eq $Value) {
        return ''
    }
    return $Value.Replace('\', '\\')
}

function Test-KeytoolEnvSupport {
    param([string]$KeytoolPath)

    $probeName = 'MOVEXA_KEYTOOL_PROBE_' + $PID
    $probePath = Join-Path ([System.IO.Path]::GetTempPath()) ('movexa-keytool-probe-' + [guid]::NewGuid().ToString('N') + '.jks')
    Set-Item -Path ('Env:' + $probeName) -Value 'probe' -ErrorAction SilentlyContinue
    try {
        $probeOutput = & $KeytoolPath -list -keystore $probePath -storepass:env $probeName 2>&1
        $probeText = ($probeOutput | Out-String)
    } catch {
        $probeText = [string]$_.Exception.Message
    } finally {
        Remove-Item -Path ('Env:' + $probeName) -ErrorAction SilentlyContinue
    }

    if ($probeText -match 'Illegal option|Unrecognized option|unknown option') {
        return $false
    }
    return $true
}

function Invoke-DryRun {
    Write-Section 'Dry run: prerequisites and paths'
    $exitCode = 0

    if (Test-Path -LiteralPath $CanonicalKeystore -PathType Leaf) {
        Write-Ok ('Keystore: ' + $CanonicalKeystore)
    } else {
        Write-Missing ('Keystore: ' + $CanonicalKeystore)
        if (Test-Path -LiteralPath $LegacyKeystore -PathType Leaf) {
            Write-Ok ('Keystore fallback: ' + $LegacyKeystore + ' (will be used)')
        } else {
            Write-Missing ('Keystore fallback: ' + $LegacyKeystore)
            $exitCode = 1
        }
    }

    if (Test-Path -LiteralPath $DevJsonPath -PathType Leaf) {
        Write-Ok 'env\dev.json'
    } else {
        Write-Missing 'env\dev.json'
        $exitCode = 1
    }

    if (Test-Path -LiteralPath $FlutterPath -PathType Leaf) {
        Write-Ok ('Flutter: ' + $FlutterPath)
    } else {
        Write-Missing ('Flutter: ' + $FlutterPath)
        $exitCode = 1
    }

    if (Test-Path -LiteralPath $VerifyScript -PathType Leaf) {
        Write-Ok ('Verifier: ' + $VerifyScript)
    } else {
        Write-Missing ('Verifier: ' + $VerifyScript)
        $exitCode = 1
    }

    $apksigner = Find-ApkSigner
    if ($null -ne $apksigner) {
        Write-Ok ('apksigner: ' + $apksigner)
    } else {
        Write-Missing ('apksigner under ' + $BuildToolsDir)
        $exitCode = 1
    }

    $keytool = Find-Keytool
    if ($null -ne $keytool) {
        Write-Ok ('keytool: ' + $keytool)
    } else {
        Write-Host '  WARN keytool not found; password validation will be skipped.'
    }

    $adb = Find-Adb
    if ($null -ne $adb) {
        Write-Ok ('adb: ' + $adb)
    } else {
        Write-Host '  WARN adb not found; the install step will be skipped.'
    }

    if (Test-Path -LiteralPath $KeyPropertiesPath -PathType Leaf) {
        Write-Ok 'android\key.properties exists (contents not read; the script will ask whether to keep it)'
    } else {
        Write-Host '  INFO android\key.properties does not exist; the script will create it after asking for the password.'
    }

    Write-Host ('  INFO APK output: ' + $ApkPath)
    Write-Section 'Dry run complete'
    Write-Host 'No password was requested, no file was written, no build or adb command was run.'
    return $exitCode
}

try {
    if ($DryRun) {
        $dryRunExit = Invoke-DryRun
        exit $dryRunExit
    }

    Write-Section 'Preflight'
    $keystorePath = Resolve-Keystore
    if ($null -eq $keystorePath) {
        throw ('Keystore not found at ' + $CanonicalKeystore + ' or ' + $LegacyKeystore + '. Put the existing movexa-release.jks there; do not create a new keystore.')
    }
    if ($keystorePath -eq $CanonicalKeystore) {
        Write-Ok ('Keystore: ' + $keystorePath)
    } else {
        Write-Ok ('Keystore: ' + $keystorePath + ' (legacy location)')
    }

    if (-not (Test-Path -LiteralPath $DevJsonPath -PathType Leaf)) {
        throw 'env\dev.json is missing. Create it from env\dev.example.json and never commit it.'
    }
    Write-Ok 'env\dev.json'

    if (-not (Test-Path -LiteralPath $FlutterPath -PathType Leaf)) {
        throw ('Flutter not found at ' + $FlutterPath + '.')
    }
    Write-Ok 'Flutter'

    if (-not (Test-Path -LiteralPath $VerifyScript -PathType Leaf)) {
        throw ('Verifier not found at ' + $VerifyScript + '.')
    }

    $apksigner = Find-ApkSigner
    if ($null -eq $apksigner) {
        throw ('apksigner.bat not found under ' + $BuildToolsDir + '.')
    }
    Write-Ok 'apksigner'

    $keytool = Find-Keytool
    if ($null -eq $keytool) {
        Write-Host '  WARN keytool not found; password validation will be skipped.'
    } else {
        Write-Ok 'keytool'
    }

    $adb = Find-Adb
    if ($null -eq $adb) {
        Write-Host '  WARN adb not found; the install step will be skipped.'
    } else {
        Write-Ok 'adb'
    }

    $keepProperties = $false
    $wroteProperties = $false

    if (Test-Path -LiteralPath $KeyPropertiesPath -PathType Leaf) {
        Write-Section 'Existing signing file'
        Write-Host 'android\key.properties already exists. Its contents are not read or displayed.'
        $keepAnswer = Read-Host 'Keep it? [Y/n]'
        if ([string]::IsNullOrWhiteSpace($keepAnswer) -or $keepAnswer.Trim() -match '^(?i)y') {
            $keepProperties = $true
            Write-Ok 'Keeping android\key.properties.'
        } else {
            $replaceAnswer = Read-Host 'Type REPLACE to overwrite android\key.properties'
            if ($replaceAnswer -cne 'REPLACE') {
                throw 'Stopped. Existing android\key.properties was not changed.'
            }
        }
    }

    if (-not $keepProperties) {
        Write-Section 'Keystore password'
        Write-Host 'Input is hidden. You may paste the path of a text file whose first line is the password.'

        $storePasswordPlain = $null
        $keyPasswordPlain = $null
        try {
            $secureInput = Read-Host -AsSecureString 'Keystore password'
            $storePasswordPlain = ConvertFrom-SecureStringPlain $secureInput
            Remove-Variable secureInput -ErrorAction SilentlyContinue

            if ([string]::IsNullOrEmpty($storePasswordPlain)) {
                throw 'The keystore password is empty.'
            }

            $looksLikeFile = $false
            try {
                $looksLikeFile = Test-Path -LiteralPath $storePasswordPlain -PathType Leaf
            } catch {
                $looksLikeFile = $false
            }

            if ($looksLikeFile) {
                $passwordFilePath = $storePasswordPlain
                $storePasswordPlain = Get-Content -LiteralPath $passwordFilePath -TotalCount 1
                Remove-Variable passwordFilePath -ErrorAction SilentlyContinue
                if ($null -eq $storePasswordPlain) {
                    $storePasswordPlain = ''
                }
                if ($storePasswordPlain.Length -gt 0 -and [int]$storePasswordPlain[0] -eq 0xFEFF) {
                    $storePasswordPlain = $storePasswordPlain.Substring(1)
                }
                if ([string]::IsNullOrEmpty($storePasswordPlain)) {
                    throw 'The first line of the password file is empty.'
                }
            }

            $alias = Read-Host 'Key alias [movexa]'
            if ([string]::IsNullOrWhiteSpace($alias)) {
                $alias = 'movexa'
            }

            $secureKey = Read-Host -AsSecureString 'Key password (press Enter to use the store password)'
            $keyPasswordPlain = ConvertFrom-SecureStringPlain $secureKey
            Remove-Variable secureKey -ErrorAction SilentlyContinue
            if ([string]::IsNullOrEmpty($keyPasswordPlain)) {
                $keyPasswordPlain = $storePasswordPlain
            }

            if ($storePasswordPlain -match '[^\x00-\x7F]') {
                throw 'The store password contains non-ASCII characters. android\key.properties is written as ASCII; use an ASCII password.'
            }
            if ($keyPasswordPlain -match '[^\x00-\x7F]') {
                throw 'The key password contains non-ASCII characters. android\key.properties is written as ASCII; use an ASCII password.'
            }
            if ($alias -match '[^\x00-\x7F]') {
                throw 'The key alias contains non-ASCII characters. android\key.properties is written as ASCII; use an ASCII alias.'
            }

            if ($null -ne $keytool) {
                if (Test-KeytoolEnvSupport $keytool) {
                    $envName = 'MOVEXA_KEYTOOL_STOREPASS_' + $PID
                    Set-Item -Path ('Env:' + $envName) -Value $storePasswordPlain -ErrorAction SilentlyContinue
                    try {
                        $keytoolOutput = & $keytool -list -keystore $keystorePath -storepass:env $envName 2>&1
                        $keytoolExit = $LASTEXITCODE
                    } finally {
                        Remove-Item -Path ('Env:' + $envName) -ErrorAction SilentlyContinue
                    }

                    if ($keytoolExit -ne 0) {
                        $keytoolText = ($keytoolOutput | Out-String)
                        if ($keytoolText -match 'Illegal option|Unrecognized option|unknown option') {
                            Write-Warning 'keytool does not support -storepass:env. Skipping password validation; the build and signature check will catch a wrong password.'
                        } else {
                            throw 'The keystore password was rejected by keytool. Nothing was written. Check the password and rerun.'
                        }
                    } else {
                        Write-Ok 'Password accepted by keytool.'
                    }
                    Remove-Variable keytoolOutput -ErrorAction SilentlyContinue
                    Remove-Variable keytoolText -ErrorAction SilentlyContinue
                } else {
                    Write-Warning 'This keytool does not support -storepass:env. Skipping password validation; the build and signature check will catch a wrong password.'
                }
            } else {
                Write-Warning 'keytool was not found. Skipping password validation; the build and signature check will catch a wrong password.'
            }

            $storeFileValue = $keystorePath.Replace('\', '/')
            $storeValue = ConvertTo-PropertiesValue $storePasswordPlain
            $keyValue = ConvertTo-PropertiesValue $keyPasswordPlain
            $aliasValue = ConvertTo-PropertiesValue $alias
            $lines = @(
                '# Generated by tools/setup_signing.ps1. Do not commit this file.',
                ('storeFile=' + $storeFileValue),
                ('storePassword=' + $storeValue),
                ('keyAlias=' + $aliasValue),
                ('keyPassword=' + $keyValue)
            )
            $content = ($lines -join "`r`n") + "`r`n"
            [System.IO.File]::WriteAllText($KeyPropertiesPath, $content, [System.Text.Encoding]::ASCII)
            $wroteProperties = $true
            Write-Ok 'Wrote android\key.properties (values hidden).'
        } finally {
            $storePasswordPlain = $null
            $keyPasswordPlain = $null
            $storeValue = $null
            $keyValue = $null
            $aliasValue = $null
            $storeFileValue = $null
            $content = $null
            Remove-Variable lines -ErrorAction SilentlyContinue
            Remove-Variable keytoolOutput -ErrorAction SilentlyContinue
            Remove-Variable keytoolText -ErrorAction SilentlyContinue
            Remove-Variable secureInput -ErrorAction SilentlyContinue
            Remove-Variable secureKey -ErrorAction SilentlyContinue
        }
    }

    Write-Section 'Building release APK'
    Write-Host 'flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json'
    Push-Location $ProjectRoot
    try {
        & $FlutterPath build apk --release --split-per-abi --dart-define-from-file=env/dev.json
        if ($LASTEXITCODE -ne 0) {
            throw ('flutter build failed with exit code ' + $LASTEXITCODE + '.')
        }
    } finally {
        Pop-Location
    }

    if (-not (Test-Path -LiteralPath $ApkPath -PathType Leaf)) {
        throw ('Build finished but the APK was not found at ' + $ApkPath + '.')
    }

    Write-Section 'Verifying release signature'
    & $VerifyScript $ApkPath
    if ($LASTEXITCODE -ne 0) {
        throw 'Signature verification failed. The APK is not signed with the expected release key.'
    }

    $installed = $false
    if ($null -eq $adb) {
        Write-Host 'adb not found; skipping install.'
    } else {
        Write-Section 'Install check'
        $deviceOutput = & $adb devices 2>&1
        $authorized = @()
        foreach ($line in $deviceOutput) {
            if (([string]$line) -match '^([^\s]+)\s+device$') {
                $authorized += $Matches[1]
            }
        }

        if ($authorized.Count -eq 0) {
            Write-Host 'No authorised adb device found; skipping install.'
        } elseif ($authorized.Count -gt 1) {
            Write-Host 'More than one authorised device found; skipping install. Use adb -s <serial> manually.'
        } else {
            $serial = $authorized[0]
            Write-Host ('Device: ' + $serial)
            Write-Host 'The installed app is debug-signed. Android will reject the release APK unless the old app is uninstalled first.'
            Write-Host 'Uninstalling com.lynxd.movexa deletes its local data (downloads, settings, profiles).'
            $confirm = Read-Host 'Type YES to confirm you have a backup and want to uninstall and install'
            if ($confirm -cne 'YES') {
                Write-Host ('Install skipped. The verified release APK is at ' + $ApkPath + '.')
            } else {
                & $adb -s $serial uninstall com.lynxd.movexa
                if ($LASTEXITCODE -ne 0) {
                    throw 'adb uninstall failed. The app was not reinstalled.'
                }
                & $adb -s $serial install $ApkPath
                if ($LASTEXITCODE -ne 0) {
                    throw 'adb install failed. Fix the error and run adb install again.'
                }
                $installed = $true
                Write-Ok ('Installed on ' + $serial + '.')
            }
        }
    }

    Write-Section 'Summary'
    Write-Host ('Keystore: ' + $keystorePath)
    if ($wroteProperties) {
        Write-Host 'key.properties: written'
    } elseif ($keepProperties) {
        Write-Host 'key.properties: kept'
    }
    Write-Host ('APK: ' + $ApkPath)
    Write-Host 'Signature: PASS'
    if ($installed) {
        Write-Host 'Install: installed'
    } else {
        Write-Host 'Install: skipped'
    }
    Write-Host 'No files were deleted.'

    exit 0
} catch {
    Write-Host ''
    Write-Host ('ERROR: ' + $_.Exception.Message)
    exit 1
}
