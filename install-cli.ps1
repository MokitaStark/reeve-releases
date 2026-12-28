# Reeve CLI 独立一键安装脚本 (Windows PowerShell, amd64 / arm64)
#
# 一键安装最新版 Reeve CLI（自动随包安装 reeve-server.exe 本地后台内核，零桌面依赖）：
#   irm https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.ps1 | iex
#   （优先 GitHub、失败回退 Gitee）：
#   $env:REEVE_SOURCE="auto"; irm https://gitee.com/mokitaCheng/reeve-releases/raw/main/install-cli.ps1 | iex
#
# 卸载 CLI（保留用户配置与会话数据）：
#   $env:REEVE_CLI_UNINSTALL="1"; irm https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.ps1 | iex

$ErrorActionPreference = "Stop"

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {}

$Source = if ($env:REEVE_SOURCE) { $env:REEVE_SOURCE.Trim().ToLowerInvariant() } else { "auto" }
$TargetVersion = if ($env:REEVE_CLI_VERSION) { $env:REEVE_CLI_VERSION.Trim().TrimStart("v") } else { "" }
if ($TargetVersion.StartsWith("cli-v")) { $TargetVersion = $TargetVersion.Substring(5) }
$BinDir = if ($env:REEVE_CLI_BIN_DIR) { $env:REEVE_CLI_BIN_DIR.Trim() } else { Join-Path $env:LOCALAPPDATA "Reeve\bin" }
$Uninstall = ($env:REEVE_CLI_UNINSTALL -eq "1")

function Write-Step([string]$Msg) { Write-Host "==> $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg) { Write-Host "  ✓ $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "  ! $Msg" -ForegroundColor Yellow }

if ($Uninstall) {
    foreach ($name in @("reeve.exe", "reeve-server.exe")) {
        $p = Join-Path $BinDir $name
        if (Test-Path $p) {
            Remove-Item -Force $p
            Write-Ok "已移除 $p"
        }
    }
    Write-Ok "Reeve CLI 已卸载（用户配置与数据保留在 ~/.config/reeve 与 `$env:REEVE_HOME）"
    exit 0
}

$ArchRaw = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
$Arch = switch -Wildcard ($ArchRaw) {
    "*ARM64*" { "arm64" }
    "*AMD64*" { "amd64" }
    "*x86_64*" { "amd64" }
    default { throw "不支持的 Windows 架构: $ArchRaw" }
}
$AssetName = "reeve-windows-$Arch.zip"

$Candidates = switch ($Source) {
    "auto" { @("github", "gitee") }
    "github" { @("github") }
    "gitee" { @("gitee") }
    default { throw "不支持的下载源: $Source（可选: auto, github, gitee）" }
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
            throw "无效的版本号格式: $TargetVersion"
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

Write-Step "1/3 解析 Reeve CLI 最新发行版 (windows-$Arch)"
$Release = $null
foreach ($c in $Candidates) {
    try {
        $Release = Resolve-CLIRelease $c
        if ($Release) { break }
    } catch {
        Write-Warn "源 $c 查询失败：$($_.Exception.Message)"
    }
}
if (-not $Release) {
    throw "无法从 GitHub 或 Gitee 解析 cli-v* 发布版本"
}
Write-Ok "目标版本: $($Release.Tag)（源: $($Release.Source)）"

$TempDir = Join-Path ([IO.Path]::GetTempPath()) ("reeve-cli-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TempDir | Out-Null
try {
    $SumsPath = Join-Path $TempDir "checksums.txt"
    $ZipPath = Join-Path $TempDir $AssetName
    $ExtractDir = Join-Path $TempDir "extract"
    New-Item -ItemType Directory -Path $ExtractDir | Out-Null

    Write-Step "2/3 下载并校验 SHA-256 完整性"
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
        throw "checksums.txt 中未包含 $AssetName 的有效 SHA-256 摘要，已中止安装"
    }

    Invoke-WebRequest -Uri $Release.ArchiveUrl -OutFile $ZipPath -UseBasicParsing -TimeoutSec 120
    $ActualHash = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw "SHA-256 校验失败（期望 $ExpectedHash，实际 $ActualHash），已拒绝安装"
    }
    Write-Ok "SHA-256 校验通过 ($ActualHash)"

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $FullExtractRoot = [IO.Path]::GetFullPath($ExtractDir)
        foreach ($entry in $Zip.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            $dest = [IO.Path]::GetFullPath((Join-Path $ExtractDir $entry.FullName))
            if (-not $dest.StartsWith($FullExtractRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
                throw "压缩包包含非法越界路径：$($entry.FullName)"
            }
            $parent = [IO.Path]::GetDirectoryName($dest)
            if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
        }
    } finally {
        $Zip.Dispose()
    }

    Write-Step "3/3 安装可执行文件至 $BinDir"
    if (-not (Test-Path $BinDir)) { New-Item -ItemType Directory -Path $BinDir -Force | Out-Null }

    $CliSrc = Join-Path $ExtractDir "reeve.exe"
    if (-not (Test-Path $CliSrc)) { throw "压缩包内未找到 reeve.exe" }
    Copy-Item -Force $CliSrc (Join-Path $BinDir "reeve.exe")
    Write-Ok "已安装 $(Join-Path $BinDir 'reeve.exe')"

    $SrvSrc = Join-Path $ExtractDir "reeve-server.exe"
    if (Test-Path $SrvSrc) {
        Copy-Item -Force $SrvSrc (Join-Path $BinDir "reeve-server.exe")
        Write-Ok "已安装伴随本地后台内核 $(Join-Path $BinDir 'reeve-server.exe')"
    } else {
        Write-Warn "当前归档未包含 reeve-server.exe，纯本机离线模式请搭配 --remote 或桌面后台使用"
    }

    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $Parts = @()
    if ($UserPath) { $Parts = $UserPath -split ';' | Where-Object { $_ } }
    if (-not ($Parts -contains $BinDir)) {
        $NewPath = if ($UserPath) { "$UserPath;$BinDir" } else { $BinDir }
        [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
        Write-Ok "已将 $BinDir 加入当前用户 PATH（重开终端后生效）"
    }

    Write-Host "`n🎉 Reeve CLI $($Release.Tag) 安装完成！" -ForegroundColor Green
    Write-Host "   • 首次启动 4 步引导：reeve"
    Write-Host "   • 探测并导入环境变量 API Key：reeve setup --detect-env"
    Write-Host "   • OAuth 登录订阅账号：reeve login [chatgpt|copilot|opencode|kimi|qwen]"
} finally {
    if (Test-Path $TempDir) { Remove-Item -Recurse -Force $TempDir }
}
