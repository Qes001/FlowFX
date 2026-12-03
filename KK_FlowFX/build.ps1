param(
    [string]$UnityPath = "",
    [string]$OutName = "KK_FlowFX.zipmod",
    [switch]$SkipBundle
)

# NOTE: keep this file ASCII-only (Windows PowerShell 5.1 reads BOM-less .ps1 as ANSI).

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$proj = Join-Path $root "UnityProject"

if (-not $SkipBundle) {
    if (-not $UnityPath) {
        $candidates = @(
            "C:\Program Files\Unity\Editor\Unity.exe",
            "C:\Program Files\Unity\Hub\Editor\5.6.2f1\Editor\Unity.exe",
            "D:\Program Files\Unity\Editor\Unity.exe"
        )
        $UnityPath = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
    if (-not $UnityPath -or -not (Test-Path $UnityPath)) {
        throw "Unity.exe not found. Pass -UnityPath (Unity 5.6.2f1 required)."
    }

    Write-Host "==> Building shader bundle with Unity"
    & $UnityPath -quit -batchmode -nographics -projectPath $proj -executeMethod BuildFlowFX.Build -logFile -
    if ($LASTEXITCODE -ne 0) { throw "Unity build failed, exit code $LASTEXITCODE" }
}

$bundle = Join-Path $root "abdata\chara\flowfx.unity3d"
if (-not (Test-Path $bundle)) {
    throw "Missing $bundle. Build it first (menu FlowFX -> Build Shader Bundle) or run without -SkipBundle."
}

Write-Host "==> Packing $OutName"
$zipPath = Join-Path $root $OutName
if (Test-Path $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
try {
    # zipmod only needs manifest.xml + abdata/** (Unity project and Build folder stay out)
    $manifest = Join-Path $root "manifest.xml"
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $manifest, "manifest.xml") | Out-Null

    $abdata = Join-Path $root "abdata"
    Get-ChildItem -LiteralPath $abdata -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel) | Out-Null
        Write-Host ("    + " + $rel)
    }
} finally {
    $zip.Dispose()
}

Write-Host ("Done: " + $zipPath)
