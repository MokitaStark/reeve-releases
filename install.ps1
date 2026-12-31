# Reeve Windows One-Line Environment Check & Desktop Installer (PowerShell 5.1+ / PowerShell 7+)
#
# Install latest Reeve Desktop:
#   irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex
#   (Auto fallback from GitHub to Gitee):
#   $env:REEVE_SOURCE="auto"; irm https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.ps1 | iex
#   (China mirror via Gitee):
#   $env:REEVE_SOURCE="gitee"; irm https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.ps1 | iex
#
# Auto-install missing recommended dependencies (Git / Ripgrep / Node.js) and install Reeve:
#   $env:REEVE_INSTALL_DEPS="1"; irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex

$ErrorActionPreference = "Stop"

# PowerShell 5.1 may disable TLS 1.2 by default; enable it explicitly before contacting GitHub/Gitee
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
$AppName = "Reeve"
$RequestedSource = if ($env:REEVE_SOURCE) { $env:REEVE_SOURCE.Trim().ToLowerInvariant() } else { "github" }
if ($RequestedSource -ne "auto" -and $RequestedSource -ne "github" -and $RequestedSource -ne "gitee") {
    throw ((Select-Msg "\u4e0d\u652f\u6301\u7684\u4e0b\u8f7d\u6e90: " "Unsupported download source: ") + "$RequestedSource (auto, github, gitee)")
}
$SourceCandidates = if ($RequestedSource -eq "auto") { @("github", "gitee") } else { @($RequestedSource) }
$Source = $SourceCandidates[0]
$ReleaseRepo = "MokitaStark/reeve-releases"
$GitHubBase = "https://github.com"
$UpdatePublicKey = if ($env:REEVE_UPDATE_PUBLIC_KEY) { $env:REEVE_UPDATE_PUBLIC_KEY.Trim() } else { "ZkdQ9//91Bgho1v91l2J/cd5LYI4htz58Lml9YZ7uvw=" }
$InstallDeps = ($env:REEVE_INSTALL_DEPS -eq "1")
$CheckOnly = ($env:REEVE_CHECK_ONLY -eq "1")
$SilentInstall = ($env:REEVE_SILENT -eq "1")

function Write-Step([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Write-Ok([string]$Message) {
    Write-Host "  $CheckMark $Message" -ForegroundColor Green
}

function Write-Warn([string]$Message) {
    Write-Host "  ! $Message" -ForegroundColor Yellow
}

function Test-CommandExists([string]$Name) {
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

# 1. Detect Windows architecture and host environment
$ArchRaw = $env:PROCESSOR_ARCHITECTURE
if ($env:PROCESSOR_ARCHITEW6432) {
    $ArchRaw = $env:PROCESSOR_ARCHITEW6432
}
$Arch = switch -Wildcard ($ArchRaw) {
    "*ARM64*" { "arm64" }
    "*AMD64*" { "amd64" }
    "*x86_64*" { "amd64" }
    default { throw ((Select-Msg "\u4e0d\u652f\u6301\u7684 Windows \u5904\u7406\u5668\u67b6\u6784: " "Unsupported Windows CPU architecture: ") + $ArchRaw) }
}
$Target = "windows-$Arch"

Write-Step ((Select-Msg "1/3 \u68c0\u6d4b\u5bbf\u4e3b\u673a\u8fd0\u884c\u73af\u5883" "1/3 Checking host runtime environment") + " ($Target)")
Write-Ok ((Select-Msg "\u64cd\u4f5c\u7cfb\u7edf\u4e0e\u67b6\u6784: Windows" "OS & Architecture: Windows") + " ($ArchRaw -> $Target)")
Write-Ok (Select-Msg "Reeve \u6838\u5fc3\u8fd0\u884c\u65f6: \u5b89\u88c5\u5305\u5df2\u5185\u7f6e\u72ec\u7acb Go \u540e\u53f0\u4e0e SQLite \u5f15\u64ce\uff08\u96f6\u5916\u90e8\u8fd0\u884c\u65f6\u4f9d\u8d56\uff09" "Reeve core runtime: self-contained Go daemon & SQLite engine bundled (zero external runtime required)")

$MissingWingetIds = @()

if (Test-CommandExists "git") {
    $GitVer = (& git --version 2>$null | Select-Object -First 1)
    Write-Ok ((Select-Msg "Git \u7248\u672c\u63a7\u5236\u4e0e\u591a\u667a\u80fd\u4f53 Worktree \u9694\u79bb: " "Git version control & multi-agent worktree isolation: ") + $GitVer)
} else {
    Write-Warn (Select-Msg "Git: \u672a\u5b89\u88c5\uff08\u5efa\u8bae\u5b89\u88c5\u4ee5\u542f\u7528\u4ee3\u7801\u53d8\u66f4\u5ba1\u9605\u4e0e\u591a\u667a\u80fd\u4f53 Worktree \u6c99\u7bb1\uff09" "Git: not installed (recommended for diff review and multi-agent Git worktree sandboxes)")
    $MissingWingetIds += "Git.Git"
}

if (Test-CommandExists "rg") {
    $RgVer = (& rg --version 2>$null | Select-Object -First 1)
    Write-Ok ((Select-Msg "Ripgrep \u9ad8\u901f\u4ee3\u7801\u641c\u7d22: " "Ripgrep fast code search: ") + $RgVer)
} else {
    Write-Warn (Select-Msg "Ripgrep (rg): \u672a\u5b89\u88c5\uff08\u5c06\u81ea\u52a8\u56de\u9000\u81f3\u5185\u7f6e Go \u6587\u4ef6\u68c0\u7d22\uff1b\u5b89\u88c5 rg \u53ef\u83b7\u5f97\u66f4\u5feb\u5927\u4ed3\u5e93\u641c\u7d22\u4f53\u9a8c\uff09" "Ripgrep (rg): not installed (falls back to built-in Go search; install rg for faster search on large repos)")
    $MissingWingetIds += "BurntSushi.ripgrep.MSVC"
}

if (Test-CommandExists "bun") {
    $BunVer = (& bun --version 2>$null | Select-Object -First 1)
    Write-Ok ((Select-Msg "\u63d2\u4ef6\u811a\u672c\u8fd0\u884c\u65f6: Bun " "Plugin script runtime: Bun ") + $BunVer)
} elseif (Test-CommandExists "node") {
    $NodeVer = (& node --version 2>$null | Select-Object -First 1)
    Write-Ok ((Select-Msg "\u63d2\u4ef6\u811a\u672c\u8fd0\u884c\u65f6: Node.js " "Plugin script runtime: Node.js ") + $NodeVer)
} else {
    Write-Warn (Select-Msg "Node.js / Bun: \u672a\u5b89\u88c5\uff08\u57fa\u7840\u5bf9\u8bdd\u4e0e\u5185\u7f6e\u5de5\u5177\u65e0\u9700\u5b89\u88c5\uff1b\u8fd0\u884c JS \u63d2\u4ef6 Worker \u6216\u5b89\u88c5\u5916\u90e8 CLI \u65f6\u9700\u8981\uff09" "Node.js / Bun: not installed (optional; only needed for JS plugin workers or installing external npm CLIs)")
    $MissingWingetIds += "OpenJS.NodeJS.LTS"
}

$DetectedCLIs = @()
foreach ($Cli in @("claude", "codex", "gemini", "aider", "agy", "opencode", "goose")) {
    if (Test-CommandExists $Cli) {
        $DetectedCLIs += $Cli
    }
}
if ($DetectedCLIs.Count -gt 0) {
    $CliJoined = ($DetectedCLIs -join ", ")
    Write-Ok ((Select-Msg "\u5df2\u8bc6\u522b\u5916\u90e8\u7f16\u7801 CLI: " "Detected external coding CLIs: ") + $CliJoined + (Select-Msg "\uff08\u53ef\u76f4\u63a5\u4f5c\u4e3a\u56e2\u961f\u89d2\u8272\u534f\u540c\u8c03\u5ea6\uff09" " (ready for multi-agent team orchestration)"))
} else {
    Write-Ok (Select-Msg "\u5916\u90e8\u7f16\u7801 CLI: \u6682\u672a\u5b89\u88c5\uff08\u542f\u52a8 Reeve \u540e\u53ef\u5728\u8bbe\u7f6e -> Agent CLI \u4e2d\u4e00\u952e\u5b89\u88c5\uff09" "External coding CLIs: none installed yet (can be installed anytime from Settings -> Agent CLI)")
}

if ($MissingWingetIds.Count -gt 0) {
    if ($InstallDeps) {
        if (Test-CommandExists "winget") {
            foreach ($PkgId in $MissingWingetIds) {
                Write-Step ((Select-Msg "\u6b63\u5728\u901a\u8fc7 winget \u5b89\u88c5\u4f9d\u8d56: " "Installing dependency via winget: ") + $PkgId)
                & winget install --id $PkgId -e --accept-source-agreements --accept-package-agreements
            }
        } else {
            Write-Warn ((Select-Msg "\u672a\u68c0\u6d4b\u5230 winget\uff0c\u65e0\u6cd5\u81ea\u52a8\u5b89\u88c5\u7f3a\u5931\u4f9d\u8d56: " "winget not detected; cannot auto-install missing dependencies: ") + ($MissingWingetIds -join ", "))
        }
    } else {
        Write-Host ("  " + (Select-Msg "\u63d0\u793a: \u5982\u9700\u81ea\u52a8\u5b89\u88c5\u4e0a\u8ff0\u53ef\u9009\u73af\u5883\u4f9d\u8d56\uff0c\u53ef\u5148\u8bbe\u7f6e REEVE_INSTALL_DEPS=1 \u518d\u8fd0\u884c\u672c\u811a\u672c\u3002" "Tip: Set ``$env:REEVE_INSTALL_DEPS='1' before running this script to install optional dependencies automatically.")) -ForegroundColor DarkCyan
    }
}

if ($CheckOnly) {
    Write-Step (Select-Msg "\u73af\u5883\u68c0\u6d4b\u5b8c\u6210\uff08REEVE_CHECK_ONLY=1 \u672a\u6267\u884c\u5b89\u88c5\uff09" "Environment check complete (REEVE_CHECK_ONLY=1; skipping installation)")
    return
}

function Assert-ValidReleaseRepo([string]$Repo) {
    if ($Repo -notmatch '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$') {
        throw ((Select-Msg "RELEASE_REPO \u683c\u5f0f\u975e\u6cd5: " "Invalid RELEASE_REPO format: ") + $Repo)
    }
}

function Assert-HttpsReleaseBase([string]$BaseUrl) {
    if ($BaseUrl -notmatch '^https://' -and $BaseUrl -notmatch '^http://(127\.0\.0\.1|localhost)(:\d+)?$') {
        throw ((Select-Msg "\u62d2\u7edd\u975e HTTPS \u5b89\u88c5\u6e90\u5730\u5740: " "Refusing non-HTTPS release source URL: ") + $BaseUrl)
    }
}

function Assert-HttpsResponseScheme($Resp, [string]$RequestUrl) {
    if ($RequestUrl -notmatch '^https://') {
        return
    }
    $FinalUri = $null
    try {
        if ($Resp -and $Resp.BaseResponse -and $Resp.BaseResponse.ResponseUri) {
            $FinalUri = $Resp.BaseResponse.ResponseUri
        }
    } catch {}
    if (-not $FinalUri) {
        try {
            if ($Resp -and $Resp.BaseResponse -and $Resp.BaseResponse.RequestMessage -and $Resp.BaseResponse.RequestMessage.RequestUri) {
                $FinalUri = $Resp.BaseResponse.RequestMessage.RequestUri
            }
        } catch {}
    }
    if ($FinalUri -and $FinalUri.Scheme -ne 'https') {
        throw ((Select-Msg "\u62d2\u7edd\u975e HTTPS \u4e0b\u8f7d\u91cd\u5b9a\u5411: " "Refusing non-HTTPS download redirect: ") + $FinalUri)
    }
}

function Verify-Ed25519Digest([byte[]]$DigestBytes, [string]$SignatureB64, [string]$PublicKeyB64) {
    if (-not ('ReeveEd25519Verifier' -as [type])) {
        Add-Type -ReferencedAssemblies "System.Numerics" -TypeDefinition @"
using System;
using System.Numerics;
using System.Security.Cryptography;

public static class ReeveEd25519Verifier {
    private static readonly BigInteger Q = (BigInteger.One << 255) - 19;
    private static readonly BigInteger L = (BigInteger.One << 252) + BigInteger.Parse("27742317777372353535851937790883648493");
    private static readonly BigInteger D = Mod((-121665 * ModInv(121666, Q)), Q);
    private static readonly BigInteger I = BigInteger.ModPow(2, (Q - 1) / 4, Q);

    private static BigInteger Mod(BigInteger a, BigInteger m) {
        BigInteger r = a % m;
        return r.Sign < 0 ? r + m : r;
    }

    private static BigInteger ModInv(BigInteger a, BigInteger m) {
        return BigInteger.ModPow(Mod(a, m), m - 2, m);
    }

    private static BigInteger FromLittleEndian(byte[] bytes) {
        byte[] tmp = new byte[bytes.Length + 1];
        Array.Copy(bytes, tmp, bytes.Length);
        return new BigInteger(tmp);
    }

    private struct Point {
        public BigInteger X, Y, Z, T;
        public Point(BigInteger x, BigInteger y, BigInteger z, BigInteger t) {
            X = x; Y = y; Z = z; T = t;
        }
    }

    private static Point EdAdd(Point p, Point q) {
        BigInteger A = Mod((p.Y - p.X) * (q.Y - q.X), Q);
        BigInteger B = Mod((p.Y + p.X) * (q.Y + q.X), Q);
        BigInteger C = Mod(2 * D * p.T * q.T, Q);
        BigInteger DVal = Mod(2 * p.Z * q.Z, Q);
        BigInteger E = Mod(B - A, Q);
        BigInteger F = Mod(DVal - C, Q);
        BigInteger G = Mod(DVal + C, Q);
        BigInteger H = Mod(B + A, Q);
        return new Point(Mod(E * F, Q), Mod(G * H, Q), Mod(F * G, Q), Mod(E * H, Q));
    }

    private static Point ScalarMult(Point p, BigInteger e) {
        Point q = new Point(0, 1, 1, 0);
        while (e > BigInteger.Zero) {
            if (!e.IsEven) q = EdAdd(q, p);
            p = EdAdd(p, p);
            e >>= 1;
        }
        return q;
    }

    private static BigInteger XRecover(BigInteger y) {
        BigInteger yy = Mod(y * y, Q);
        BigInteger xx = Mod((yy - 1) * ModInv(Mod(D * yy + 1, Q), Q), Q);
        BigInteger x = BigInteger.ModPow(xx, (Q + 3) / 8, Q);
        if (Mod(x * x - xx, Q) != 0) x = Mod(x * I, Q);
        if (Mod(x * x - xx, Q) != 0) throw new InvalidOperationException("point not on curve");
        if (!x.IsEven) x = Q - x;
        return x;
    }

    private static Point DecodePoint(byte[] s) {
        byte[] yBytes = (byte[])s.Clone();
        int sign = (yBytes[31] >> 7) & 1;
        yBytes[31] &= 0x7f;
        BigInteger y = FromLittleEndian(yBytes);
        if (y >= Q) throw new InvalidOperationException("y >= q");
        BigInteger x = XRecover(y);
        if (x.IsZero && sign == 1) throw new InvalidOperationException("non-canonical zero");
        if ((x.IsEven ? 0 : 1) != sign) x = Q - x;
        return new Point(x, y, 1, Mod(x * y, Q));
    }

    private static bool EqualPoints(Point p, Point q) {
        return Mod(p.X * q.Z - q.X * p.Z, Q) == 0 && Mod(p.Y * q.Z - q.Y * p.Z, Q) == 0;
    }

    public static bool Verify(byte[] message, byte[] signature, byte[] publicKey) {
        if (message == null || signature == null || publicKey == null || signature.Length != 64 || publicKey.Length != 32) {
            return false;
        }
        try {
            BigInteger bx = Mod(BigInteger.Parse("15112221349535400772501151409588531511454012693041857206046113283949847762202"), Q);
            BigInteger by = Mod(BigInteger.Parse("46316835694926478169428394003475163141307993866256225615783033603165251855960"), Q);
            Point B = new Point(bx, by, 1, Mod(bx * by, Q));
            Point A = DecodePoint(publicKey);
            byte[] rBytes = new byte[32];
            byte[] sBytes = new byte[32];
            Array.Copy(signature, 0, rBytes, 0, 32);
            Array.Copy(signature, 32, sBytes, 0, 32);
            Point R = DecodePoint(rBytes);
            BigInteger S = FromLittleEndian(sBytes);
            if (S >= L) return false;
            byte[] hInput = new byte[32 + 32 + message.Length];
            Array.Copy(rBytes, 0, hInput, 0, 32);
            Array.Copy(publicKey, 0, hInput, 32, 32);
            Array.Copy(message, 0, hInput, 64, message.Length);
            byte[] hDigest;
            using (var sha512 = SHA512.Create()) {
                hDigest = sha512.ComputeHash(hInput);
            }
            BigInteger h = Mod(FromLittleEndian(hDigest), L);
            Point left = ScalarMult(B, S);
            Point right = EdAdd(R, ScalarMult(A, h));
            return EqualPoints(left, right);
        } catch {
            return false;
        }
    }
}
"@
    }
    $SigBytes = [Convert]::FromBase64String($SignatureB64.Trim())
    $PubBytes = [Convert]::FromBase64String($PublicKeyB64.Trim())
    return [ReeveEd25519Verifier]::Verify($DigestBytes, $SigBytes, $PubBytes)
}

# 2. Fetch latest release manifest (supports auto fallback, GitHub, and Gitee mirror with list fallback)
$Manifest = $null
$ManifestUrl = ""
$LastManifestErr = $null
for ($idx = 0; $idx -lt $SourceCandidates.Count; $idx++) {
    $CandSource = $SourceCandidates[$idx]
    $DefaultRepoForCand = if ($CandSource -eq "gitee") { "mokitaCheng/reeve-releases" } else { "MokitaStark/reeve-releases" }
    $DefaultBaseForCand = if ($CandSource -eq "gitee") { "https://gitee.com" } else { "https://github.com" }
    $CandRepo = if ($env:REEVE_RELEASE_REPO) { $env:REEVE_RELEASE_REPO } else { $DefaultRepoForCand }
    $CandBase = if ($env:REEVE_GITHUB_BASE) { $env:REEVE_GITHUB_BASE.TrimEnd('/') } else { $DefaultBaseForCand }
    Assert-ValidReleaseRepo $CandRepo
    Assert-HttpsReleaseBase $CandBase
    try {
        if ($CandSource -eq "gitee") {
            $LatestTag = ""
            try {
                $LatestApiUrl = "$CandBase/api/v5/repos/$CandRepo/releases/latest"
                $LatestResp = Invoke-WebRequest -Uri $LatestApiUrl -UseBasicParsing
                Assert-HttpsResponseScheme $LatestResp $LatestApiUrl
                $LatestText = if ($LatestResp.Content -is [byte[]]) {
                    [System.Text.Encoding]::UTF8.GetString($LatestResp.Content)
                } else {
                    [string]$LatestResp.Content
                }
                $LatestInfo = $LatestText | ConvertFrom-Json
                $CandTag = [string]$LatestInfo.tag_name
                if ($CandTag -and $CandTag -match '^desktop-v[0-9A-Za-z._-]+$') {
                    $LatestTag = $CandTag
                }
            } catch {}
            if (-not $LatestTag) {
                $ListApiUrl = "$CandBase/api/v5/repos/$CandRepo/releases?per_page=20&direction=desc"
                $ListResp = Invoke-WebRequest -Uri $ListApiUrl -UseBasicParsing
                Assert-HttpsResponseScheme $ListResp $ListApiUrl
                $ListText = if ($ListResp.Content -is [byte[]]) {
                    [System.Text.Encoding]::UTF8.GetString($ListResp.Content)
                } else {
                    [string]$ListResp.Content
                }
                $RelItems = $ListText | ConvertFrom-Json
                foreach ($Rel in @($RelItems)) {
                    if ($Rel -and (-not $Rel.draft) -and (-not $Rel.prerelease)) {
                        $RelTag = [string]$Rel.tag_name
                        if ($RelTag -match '^desktop-v[0-9A-Za-z._-]+$') {
                            $LatestTag = $RelTag
                            break
                        }
                    }
                }
            }
            if (-not $LatestTag) {
                throw (Select-Msg "\u65e0\u6cd5\u4ece Gitee \u63a5\u53e3\u89e3\u6790\u5408\u6cd5 desktop-v* \u53d1\u5e03\u6807\u7b7e" "Failed to resolve a valid desktop-v* release tag from Gitee API")
            }
            $CandManifestUrl = "$CandBase/$CandRepo/releases/download/$LatestTag/update-$Target.json"
        } else {
            $CandManifestUrl = "$CandBase/$CandRepo/releases/latest/download/update-$Target.json"
        }
        Write-Step ((Select-Msg "2/3 \u83b7\u53d6\u6700\u65b0\u53d1\u884c\u7248\u6e05\u5355" "2/3 Fetching latest release manifest") + " ($CandManifestUrl)")
        $ManifestResp = Invoke-WebRequest -Uri $CandManifestUrl -UseBasicParsing
        Assert-HttpsResponseScheme $ManifestResp $CandManifestUrl
        # GitHub Releases often serves .json assets as application/octet-stream (byte[] in PowerShell 5.1)
        $ManifestText = if ($ManifestResp.Content -is [byte[]]) {
            [System.Text.Encoding]::UTF8.GetString($ManifestResp.Content)
        } else {
            [string]$ManifestResp.Content
        }
        $Manifest = $ManifestText | ConvertFrom-Json
        $ManifestUrl = $CandManifestUrl
        $Source = $CandSource
        $ReleaseRepo = $CandRepo
        $GitHubBase = $CandBase
        break
    } catch {
        $LastManifestErr = $_
        if ($idx + 1 -lt $SourceCandidates.Count) {
            Write-Warn ((Select-Msg "\u4ece\u6e90\u83b7\u53d6\u6e05\u5355\u5931\u8d25\uff0c\u81ea\u52a8\u5207\u6362\u4e0b\u4e00\u6e90\u91cd\u8bd5: " "Failed to fetch manifest from source; retrying with fallback mirror: ") + $CandSource)
        }
    }
}
if (-not $Manifest) {
    if ($LastManifestErr) { throw $LastManifestErr }
    throw (Select-Msg "\u65e0\u6cd5\u83b7\u53d6\u6700\u65b0\u53d1\u884c\u7248\u6e05\u5355" "Failed to fetch latest release manifest")
}
$Version = [string]$Manifest.version
if (-not $Version -or $Version -notmatch '^[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?$') {
    throw ((Select-Msg "\u65e0\u6cd5\u89e3\u6790\u5408\u6cd5\u7248\u672c\u53f7: " "Failed to parse a valid version string: ") + "$Version ($ManifestUrl)")
}
Write-Ok ((Select-Msg "\u6700\u65b0\u7248\u672c: v" "Latest version: v") + $Version)

# 3. Download, verify Ed25519 signed checksums, and run the official Windows installer
$ReleaseBase = "$GitHubBase/$ReleaseRepo/releases/download/desktop-v$Version"
$InstallerName = "reeve-setup-$Version-$Arch.exe"
$InstallerUrl = "$ReleaseBase/$InstallerName"
$SumsUrl = "$ReleaseBase/SHA256SUMS"
$SumsSigUrl = "$ReleaseBase/SHA256SUMS.sig"
$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("reeve-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TempDir -Force | Out-Null
$InstallerPath = Join-Path $TempDir $InstallerName
$SumsPath = Join-Path $TempDir "SHA256SUMS"
$SumsSigPath = Join-Path $TempDir "SHA256SUMS.sig"

try {
    Write-Step ((Select-Msg "3/3 \u6b63\u5728\u4e0b\u8f7d\u5e76\u9a8c\u7b7e\u5b89\u88c5\u7a0b\u5e8f" "3/3 Downloading and verifying installer") + " ($InstallerName)...")
    $SumsResp = Invoke-WebRequest -Uri $SumsUrl -OutFile $SumsPath -UseBasicParsing -PassThru
    Assert-HttpsResponseScheme $SumsResp $SumsUrl
    $SumsSigResp = Invoke-WebRequest -Uri $SumsSigUrl -OutFile $SumsSigPath -UseBasicParsing -PassThru
    Assert-HttpsResponseScheme $SumsSigResp $SumsSigUrl
    $SumsBytes = [System.IO.File]::ReadAllBytes($SumsPath)
    $SumsSigText = [System.IO.File]::ReadAllText($SumsSigPath, [System.Text.Encoding]::UTF8).Trim()
    $Sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        $SumsDigest = $Sha256.ComputeHash($SumsBytes)
    } finally {
        $Sha256.Dispose()
    }
    if (-not (Verify-Ed25519Digest -DigestBytes $SumsDigest -SignatureB64 $SumsSigText -PublicKeyB64 $UpdatePublicKey)) {
        throw (Select-Msg "SHA256SUMS.sig Ed25519 \u5bc6\u7801\u5b66\u7b7e\u540d\u6821\u9a8c\u5931\u8d25\uff0c\u5df2\u4e2d\u6b62\u5b89\u88c5" "SHA256SUMS.sig Ed25519 cryptographic signature verification failed; aborting installation")
    }
    Write-Ok (Select-Msg "\u5df2\u7b7e\u540d\u6821\u9a8c\u548c\u6e05\u5355 Ed25519 \u9a8c\u7b7e\u901a\u8fc7" "Signed checksum manifest Ed25519 signature verified")

    $ExpectedSha256 = ""
    foreach ($Line in ([System.Text.Encoding]::UTF8.GetString($SumsBytes) -split "`n")) {
        $Trimmed = $Line.TrimEnd("`r")
        if ($Trimmed -match '^([0-9a-fA-F]{64})  (.+)$' -and $Matches[2] -eq $InstallerName) {
            $ExpectedSha256 = $Matches[1].ToLowerInvariant()
            break
        }
    }
    if (-not $ExpectedSha256) {
        throw ((Select-Msg "SHA256SUMS \u4e2d\u672a\u627e\u5230\u6821\u9a8c\u6761\u76ee: " "Missing checksum entry in SHA256SUMS for: ") + $InstallerName)
    }

    $Resp = Invoke-WebRequest -Uri $InstallerUrl -OutFile $InstallerPath -UseBasicParsing -PassThru
    Assert-HttpsResponseScheme $Resp $InstallerUrl
    $FileInfo = Get-Item $InstallerPath
    if ($FileInfo.Length -lt 1048576) {
        throw ((Select-Msg "\u4e0b\u8f7d\u7684\u5b89\u88c5\u5305\u5927\u5c0f\u5f02\u5e38: " "Downloaded installer size is unexpectedly small: ") + "$($FileInfo.Length) bytes")
    }
    [int64]$ExpectedBytes = 0
    try {
        if ($Resp -and $Resp.Headers -and $Resp.Headers['Content-Length']) {
            [void][int64]::TryParse(([string]($Resp.Headers['Content-Length'] | Select-Object -First 1)), [ref]$ExpectedBytes)
        }
    } catch {}
    if ($ExpectedBytes -gt 0 -and $FileInfo.Length -ne $ExpectedBytes) {
        throw ((Select-Msg "\u4e0b\u8f7d\u7684\u5b89\u88c5\u5305\u5927\u5c0f\u4e0e\u54cd\u5e94\u5934\u4e0d\u7b26: " "Downloaded installer size does not match Content-Length: ") + "expected $ExpectedBytes, got $($FileInfo.Length)")
    }
    $ActualSha256 = (Get-FileHash -Path $InstallerPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualSha256 -ne $ExpectedSha256) {
        throw ((Select-Msg "\u5b89\u88c5\u7a0b\u5e8f SHA-256 \u6821\u9a8c\u5931\u8d25: " "Installer SHA-256 checksum mismatch: ") + "expected $ExpectedSha256, got $ActualSha256")
    }
    Write-Ok ((Select-Msg "\u5b89\u88c5\u7a0b\u5e8f SHA-256 \u6821\u9a8c\u901a\u8fc7" "Installer SHA-256 verified") + " ($ActualSha256)")

    $AuthSig = Get-AuthenticodeSignature -FilePath $InstallerPath -ErrorAction SilentlyContinue
    if ($AuthSig -and ($AuthSig.Status -eq 'HashMismatch' -or $AuthSig.Status -eq 'NotTrusted')) {
        throw ((Select-Msg "\u5b89\u88c5\u7a0b\u5e8f Authenticode \u7b7e\u540d\u5f02\u5e38: " "Installer Authenticode signature invalid: ") + "$($AuthSig.Status)")
    }
    $SizeMB = [math]::Round($FileInfo.Length / 1MB, 1)
    Write-Ok ((Select-Msg "\u5df2\u4e0b\u8f7d\u5e76\u9a8c\u8bc1\u5b89\u88c5\u7a0b\u5e8f" "Installer downloaded and verified") + " ($SizeMB MB); " + (Select-Msg "\u6b63\u5728\u542f\u52a8\u5b89\u88c5..." "launching setup..."))
    if ($SilentInstall) {
        $Proc = Start-Process -FilePath $InstallerPath -ArgumentList "/S" -Wait -PassThru
    } else {
        $Proc = Start-Process -FilePath $InstallerPath -Wait -PassThru
    }
    if ($Proc.ExitCode -ne 0) {
        throw ((Select-Msg "\u5b89\u88c5\u7a0b\u5e8f\u5f02\u5e38\u9000\u51fa\uff0c\u9000\u51fa\u7801: " "Installer exited with non-zero code: ") + "$($Proc.ExitCode)")
    }
    Write-Host ("`n" + (Select-Msg "Reeve \u5b89\u88c5\u5b8c\u6210\uff0c\u73b0\u5728\u53ef\u4ee5\u76f4\u63a5\u4ece\u684c\u9762\u6216\u5f00\u59cb\u83dc\u5355\u542f\u52a8\u4f7f\u7528\uff01" "Reeve installed successfully! Launch Reeve from your Desktop or Start Menu.") + " ($AppName v$Version)") -ForegroundColor Green
} finally {
    Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
}
