# Reeve CLI Standalone One-Line Installer (Windows PowerShell 5.1+ / PowerShell 7+, amd64 & arm64)
#
# Install latest Reeve CLI (bundles reeve-server.exe local daemon, zero desktop dependency):
#   irm https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.ps1 | iex
#   (Auto fallback from GitHub to Gitee):
#   $env:REEVE_SOURCE="auto"; irm https://gitee.com/mokitaCheng/reeve-releases/raw/main/install-cli.ps1 | iex
#
# Uninstall CLI (preserves user settings and session data):
#   $env:REEVE_CLI_UNINSTALL="1"; irm https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.ps1 | iex

$ErrorActionPreference = "Stop"

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {}

$RawUiLang = if ($env:REEVE_LANG) {
    $env:REEVE_LANG.Trim()
} else {
    try { (Get-UICulture).Name } catch { "" }
}
$IsZh = ($RawUiLang -match '^(?i)zh')

function Select-Msg([string]$ZhEscaped, [string]$En) {
    if ($IsZh) { return [regex]::Unescape($ZhEscaped) }
    return $En
}

$CheckMark = [string][char]0x2713
$Source = if ($env:REEVE_SOURCE) { $env:REEVE_SOURCE.Trim().ToLowerInvariant() } else { "auto" }
$TargetVersion = if ($env:REEVE_CLI_VERSION) { $env:REEVE_CLI_VERSION.Trim().TrimStart("v") } else { "" }
if ($TargetVersion.StartsWith("cli-v")) { $TargetVersion = $TargetVersion.Substring(5) }
$BinDir = if ($env:REEVE_CLI_BIN_DIR) { $env:REEVE_CLI_BIN_DIR.Trim() } else { Join-Path $env:LOCALAPPDATA "Reeve\bin" }
$Uninstall = ($env:REEVE_CLI_UNINSTALL -eq "1")

function Write-Step([string]$Msg) { Write-Host "==> $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg) { Write-Host "  $CheckMark $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "  ! $Msg" -ForegroundColor Yellow }

if ($Uninstall) {
    foreach ($name in @("reeve.exe", "reeve-server.exe")) {
        $p = Join-Path $BinDir $name
        if (Test-Path $p) {
            Remove-Item -Force $p
            Write-Ok ((Select-Msg "\u5df2\u79fb\u9664 " "Removed ") + $p)
        }
    }
    Write-Ok (Select-Msg "Reeve CLI \u5df2\u5378\u8f7d\uff08\u7528\u6237\u914d\u7f6e\u4e0e\u6570\u636e\u4fdd\u7559\u5728 ~/.config/reeve \u4e0e REEVE_HOME\uff09" "Reeve CLI uninstalled (user settings and session data preserved in ~/.config/reeve and ``$env:REEVE_HOME)")
    exit 0
}

$ArchRaw = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
$Arch = switch -Wildcard ($ArchRaw) {
    "*ARM64*" { "arm64" }
    "*AMD64*" { "amd64" }
    "*x86_64*" { "amd64" }
    default { throw ((Select-Msg "\u4e0d\u652f\u6301\u7684 Windows \u67b6\u6784: " "Unsupported Windows architecture: ") + $ArchRaw) }
}
$AssetName = "reeve-windows-$Arch.zip"

$Candidates = switch ($Source) {
    "auto" { @("github", "gitee") }
    "github" { @("github") }
    "gitee" { @("gitee") }
    default { throw ((Select-Msg "\u4e0d\u652f\u6301\u7684\u4e0b\u8f7d\u6e90: " "Unsupported download source: ") + "$Source (auto, github, gitee)") }
}

function Resolve-CLIRelease([string]$Src) {
    if ($Src -eq "github") {
        $repo = "MokitaStark/reeve-releases"
        $api = "https://api.github.com/repos/$repo/releases?per_page=30"
        $dl = "https://github.com/$repo/releases/download"
    } else {
        $repo = "mokitaCheng/reeve-releases"
        $api = "https://gitee.com/api/v5/repos/$repo/releases?per_page=30"
        $dl = "https://gitee.com/$repo/releases/download"
    }
    if ($TargetVersion) {
        if ($TargetVersion -notmatch '^[0-9]+(\.[0-9]+){1,3}(-[0-9A-Za-z._-]+)?$') {
            throw ((Select-Msg "\u65e0\u6548\u7684\u7248\u672c\u53f7\u683c\u5f0f: " "Invalid version format: ") + $TargetVersion)
        }
        $tag = "cli-v$TargetVersion"
    } else {
        $rels = Invoke-RestMethod -Uri $api -Headers @{ "User-Agent" = "reeve-cli-installer/1.0" } -TimeoutSec 20
        $hit = $rels | Where-Object { (-not $_.draft) -and (-not $_.prerelease) -and ($_.tag_name -like "cli-v*") } | Select-Object -First 1
        if (-not $hit) { return $null }
        $tag = [string]$hit.tag_name
    }
    return @{
        Source       = $Src
        Tag          = $tag
        ArchiveUrl   = "$dl/$tag/$AssetName"
        ChecksumsUrl = "$dl/$tag/checksums.txt"
    }
}

Write-Step ((Select-Msg "1/3 \u89e3\u6790 Reeve CLI \u6700\u65b0\u53d1\u884c\u7248" "1/3 Resolving latest Reeve CLI release") + " (windows-$Arch)")
$Release = $null
foreach ($c in $Candidates) {
    try {
        $Release = Resolve-CLIRelease $c
        if ($Release) { break }
    } catch {
        Write-Warn ((Select-Msg "\u53d1\u5e03\u6e90\u67e5\u8be2\u5931\u8d25" "Release source query failed") + " ($c): $($_.Exception.Message)")
    }
}
if (-not $Release) {
    throw (Select-Msg "\u65e0\u6cd5\u4ece GitHub \u6216 Gitee \u89e3\u6790 cli-v* \u53d1\u5e03\u7248\u672c" "Failed to resolve cli-v* release from GitHub or Gitee")
}
Write-Ok ((Select-Msg "\u76ee\u6807\u7248\u672c: " "Target version: ") + "$($Release.Tag) (" + (Select-Msg "\u6e90: " "source: ") + "$($Release.Source))")

$TempDir = Join-Path ([IO.Path]::GetTempPath()) ("reeve-cli-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TempDir | Out-Null
try {
    $SumsPath = Join-Path $TempDir "checksums.txt"
    $ZipPath = Join-Path $TempDir $AssetName
    $ExtractDir = Join-Path $TempDir "extract"
    New-Item -ItemType Directory -Path $ExtractDir | Out-Null

    Write-Step (Select-Msg "2/3 \u4e0b\u8f7d\u5e76\u6821\u9a8c SHA-256 \u5b8c\u6574\u6027" "2/3 Downloading and verifying SHA-256 checksum")
    Invoke-WebRequest -Uri $Release.ChecksumsUrl -OutFile $SumsPath -UseBasicParsing -TimeoutSec 30
    $ExpectedHash = $null
    foreach ($line in Get-Content $SumsPath) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            $hash = $Matches[1].ToLowerInvariant()
            $name = [IO.Path]::GetFileName(($Matches[2] -replace '\\', '/'))
            if ($name -eq $AssetName) {
                $ExpectedHash = $hash
                break
            }
        }
    }
    if (-not $ExpectedHash) {
        throw ((Select-Msg "checksums.txt \u4e2d\u672a\u5305\u542b\u6709\u6548 SHA-256 \u6458\u8981: " "checksums.txt does not contain a valid SHA-256 entry for: ") + $AssetName)
    }

    Invoke-WebRequest -Uri $Release.ArchiveUrl -OutFile $ZipPath -UseBasicParsing -TimeoutSec 120
    $ActualHash = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw ((Select-Msg "SHA-256 \u6821\u9a8c\u5931\u8d25\uff0c\u5df2\u62d2\u7edd\u5b89\u88c5: " "SHA-256 verification failed; aborting installation: ") + "expected $ExpectedHash, got $ActualHash")
    }
    Write-Ok ((Select-Msg "SHA-256 \u6821\u9a8c\u901a\u8fc7" "SHA-256 verified") + " ($ActualHash)")

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $FullExtractRoot = [IO.Path]::GetFullPath($ExtractDir)
        foreach ($entry in $Zip.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            $dest = [IO.Path]::GetFullPath((Join-Path $ExtractDir $entry.FullName))
            if (-not $dest.StartsWith($FullExtractRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
                throw ((Select-Msg "\u538b\u7f29\u5305\u5305\u542b\u975e\u6cd5\u8d8a\u754c\u8def\u5f84: " "Archive contains illegal path traversal entry: ") + $entry.FullName)
            }
            $parent = [IO.Path]::GetDirectoryName($dest)
            if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
        }
    } finally {
        $Zip.Dispose()
    }

    Write-Step ((Select-Msg "3/3 \u5b89\u88c5\u53ef\u6267\u884c\u6587\u4ef6\u81f3 " "3/3 Installing binaries to ") + $BinDir)
    if (-not (Test-Path $BinDir)) { New-Item -ItemType Directory -Path $BinDir -Force | Out-Null }

    $CliSrc = Join-Path $ExtractDir "reeve.exe"
    if (-not (Test-Path $CliSrc)) { throw (Select-Msg "\u538b\u7f29\u5305\u5185\u672a\u627e\u5230 reeve.exe" "reeve.exe not found inside archive") }
    Copy-Item -Force $CliSrc (Join-Path $BinDir "reeve.exe")
    Write-Ok ((Select-Msg "\u5df2\u5b89\u88c5 " "Installed ") + (Join-Path $BinDir "reeve.exe"))

    $SrvSrc = Join-Path $ExtractDir "reeve-server.exe"
    if (Test-Path $SrvSrc) {
        Copy-Item -Force $SrvSrc (Join-Path $BinDir "reeve-server.exe")
        Write-Ok ((Select-Msg "\u5df2\u5b89\u88c5\u4f34\u968f\u672c\u5730\u540e\u53f0\u5185\u6838 " "Installed companion local daemon ") + (Join-Path $BinDir "reeve-server.exe"))
    } else {
        Write-Warn (Select-Msg "\u5f53\u524d\u5f52\u6863\u672a\u5305\u542b reeve-server.exe\uff0c\u7eaf\u672c\u673a\u79bb\u7ebf\u6a21\u5f0f\u8bf7\u642d\u914d --remote \u6216\u684c\u9762\u540e\u53f0\u4f7f\u7528" "Archive does not include reeve-server.exe; use --remote or an active desktop daemon for local runs")
    }

    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $Parts = @()
    if ($UserPath) { $Parts = $UserPath -split ';' | Where-Object { $_ } }
    if (-not ($Parts -contains $BinDir)) {
        $NewPath = if ($UserPath) { "$UserPath;$BinDir" } else { $BinDir }
        [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
        Write-Ok ((Select-Msg "\u5df2\u5c06\u5b89\u88c5\u76ee\u5f55\u52a0\u5165\u5f53\u524d\u7528\u6237 PATH\uff08\u91cd\u5f00\u7ec8\u7aef\u540e\u751f\u6548\uff09: " "Added install directory to user PATH (reopen terminal to take effect): ") + $BinDir)
    }

    Write-Host ("`n" + (Select-Msg "Reeve CLI \u5b89\u88c5\u5b8c\u6210\uff01" "Reeve CLI installed successfully!") + " ($($Release.Tag))") -ForegroundColor Green
    Write-Host ("   * " + (Select-Msg "\u9996\u6b21\u542f\u52a8 4 \u6b65\u5f15\u5bfc: reeve" "Launch 4-step interactive setup: reeve"))
    Write-Host ("   * " + (Select-Msg "\u63a2\u6d4b\u5e76\u5bfc\u5165\u73af\u5883\u53d8\u91cf API Key: reeve setup --detect-env" "Auto-detect and import API keys from environment: reeve setup --detect-env"))
    Write-Host ("   * " + (Select-Msg "OAuth \u767b\u5f55\u8ba2\u9605\u8d26\u53f7: reeve login [chatgpt|copilot|opencode|kimi|qwen]" "Sign in via OAuth subscription: reeve login [chatgpt|copilot|opencode|kimi|qwen]"))
} finally {
    if (Test-Path $TempDir) { Remove-Item -Recurse -Force $TempDir }
}
