#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Apk
)

$ErrorActionPreference = 'Stop'

$ExpectedFingerprint = '03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5'
$BuildToolsDir = 'C:\dev\Android\Sdk\build-tools'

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

function Get-BareFingerprint {
    param([string]$Value)
    if ($null -eq $Value) {
        return ''
    }
    return ($Value -replace '[^0-9A-Fa-f]', '').ToUpperInvariant()
}

function Format-Fingerprint {
    param([string]$Value)
    $bare = Get-BareFingerprint $Value
    if ($bare.Length -ne 64) {
        return $bare
    }

    $pairs = @()
    for ($i = 0; $i -lt $bare.Length; $i += 2) {
        $pairs += $bare.Substring($i, 2)
    }
    return ($pairs -join ':')
}

if (-not (Test-Path -LiteralPath $Apk -PathType Leaf)) {
    Write-Host "FAIL: APK not found: $Apk"
    exit 1
}

$apkPath = (Resolve-Path -LiteralPath $Apk).Path
$apksigner = Find-ApkSigner
if ($null -eq $apksigner) {
    Write-Host "FAIL: apksigner.bat not found under $BuildToolsDir"
    exit 1
}

$output = & $apksigner verify --print-certs $apkPath 2>&1
$verifyExit = $LASTEXITCODE
if ($verifyExit -ne 0) {
    Write-Host "FAIL: apksigner could not verify the APK."
    exit 1
}

$actualRaw = $null
foreach ($line in $output) {
    if (([string]$line) -match 'Signer #1 certificate SHA-256 digest:\s*([0-9A-Fa-f:]+)') {
        $actualRaw = $Matches[1]
        break
    }
}

if ($null -eq $actualRaw) {
    Write-Host "FAIL: signer certificate SHA-256 digest not found."
    exit 1
}

$actual = Format-Fingerprint $actualRaw
$expected = Format-Fingerprint $ExpectedFingerprint
Write-Host ("Signer SHA-256: " + $actual)

if ((Get-BareFingerprint $actual) -eq (Get-BareFingerprint $expected)) {
    Write-Host "PASS"
    exit 0
}

Write-Host "FAIL"
exit 1
