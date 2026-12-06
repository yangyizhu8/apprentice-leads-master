# AgentLimb bootstrap installer (Windows PowerShell 5.1+)
# Downloads the latest AgentLimb release, verifies SHA256, extracts to an
# ASCII-only folder, and installs the MCP host into %USERPROFILE%\.agentlimb.
param(
    [string]$InstallDir = "C:\AgentLimb",
    [string]$ClientName = "AI Agent",
    [string]$ClientKind = "generic",
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Fail($m) { throw $m }

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { Fail 'Node.js 18 or newer is required. Install Node.js and re-run.' }
$nodeVersion = & $node.Source -p "process.versions.node"
if ($LASTEXITCODE -ne 0 -or [int](($nodeVersion -split '\.')[0]) -lt 18) {
    Fail "Node.js 18 or newer is required (found $nodeVersion)."
}

if ($InstallDir -match '[^\x00-\x7F]') {
    Fail "InstallDir must contain ASCII characters only (AgentLimb cannot load from non-ASCII paths): $InstallDir"
}

$headers = @{
    'User-Agent' = 'apprentice-leads-master-installer'
    'Accept'     = 'application/vnd.github+json'
}
$api = 'https://api.github.com/repos/hooosberg/AgentLimb/releases/latest'
Write-Host "Querying $api ..."
$release = Invoke-RestMethod -Uri $api -Headers $headers
$tag = [string]$release.tag_name
if (-not $tag) { Fail 'Could not resolve the latest AgentLimb release tag.' }

$assets = @($release.assets)
$zipAsset = $assets | Where-Object { $_.name -eq 'agentlimb-chrome.zip' } | Select-Object -First 1
$sumsAsset = $assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1

if (-not $zipAsset) { Fail "Release $tag has no agentlimb-chrome.zip asset." }
if (-not $sumsAsset) { Fail "Release $tag has no SHA256SUMS.txt; refusing to install without checksum verification." }

Write-Host "Latest AgentLimb: $tag"
Write-Host "Asset: $($zipAsset.name) ($([math]::Round($zipAsset.size/1MB,2)) MiB)"

if ($Check) {
    Write-Host 'Check-only mode: nothing downloaded or installed.'
    exit 0
}

$tmp = Join-Path $env:TEMP ('agentlimb-install-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
    $zipPath = Join-Path $tmp 'agentlimb-chrome.zip'
    $sumsPath = Join-Path $tmp 'SHA256SUMS.txt'
    Write-Host "Downloading $($zipAsset.name) ..."
    Invoke-WebRequest -UseBasicParsing -Uri $zipAsset.browser_download_url -OutFile $zipPath -Headers $headers
    Write-Host 'Downloading SHA256SUMS.txt ...'
    Invoke-WebRequest -UseBasicParsing -Uri $sumsAsset.browser_download_url -OutFile $sumsPath -Headers $headers

    $expected = $null
    foreach ($line in Get-Content -LiteralPath $sumsPath) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ($Matches[2].Trim() -eq 'agentlimb-chrome.zip') { $expected = $Matches[1].ToLower() }
        }
    }
    if (-not $expected) { Fail 'SHA256SUMS.txt has no entry for agentlimb-chrome.zip.' }
    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $zipPath).Hash.ToLower()
    if ($actual -ne $expected) {
        Fail "SHA256 mismatch for agentlimb-chrome.zip. expected=$expected actual=$actual"
    }
    Write-Host "SHA256 verified: $actual"

    $verDir = Join-Path $InstallDir ('v' + ($tag -replace '^v', ''))
    New-Item -ItemType Directory -Path $verDir -Force | Out-Null
    Write-Host "Extracting to $verDir ..."
    Expand-Archive -LiteralPath $zipPath -DestinationPath $verDir -Force

    $candidates = @()
    $candidates += (Join-Path $verDir 'manifest.json')
    foreach ($d1 in @(Get-ChildItem -LiteralPath $verDir -Directory -ErrorAction SilentlyContinue)) {
        $candidates += (Join-Path $d1.FullName 'manifest.json')
        foreach ($d2 in @(Get-ChildItem -LiteralPath $d1.FullName -Directory -ErrorAction SilentlyContinue)) {
            $candidates += (Join-Path $d2.FullName 'manifest.json')
        }
    }
    $manifest = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $manifest) { Fail 'Could not find manifest.json in the extracted release.' }
    $extDir = Split-Path -Parent $manifest
    $cli = Join-Path $extDir 'bin\agentlimb.mjs'
    if (-not (Test-Path -LiteralPath $cli)) { Fail "Missing $cli" }

    Write-Host ''
    Write-Host "Installing AgentLimb MCP host (client: $ClientName / $ClientKind) ..."
    & $node.Source $cli install --client-name $ClientName --client-kind $ClientKind
    if ($LASTEXITCODE -ne 0) { Fail "agentlimb install exited with code $LASTEXITCODE" }

    Write-Host ''
    Write-Host 'Next steps:'
    Write-Host "  1) Open chrome://extensions (or edge://extensions), enable Developer mode,"
    Write-Host "     choose 'Load unpacked' and select: $extDir"
    Write-Host '  2) Open the AgentLimb side panel and click "Copy connection prompt".'
    Write-Host '  3) Add/adapt the MCP JSON printed above into your agent MCP settings,'
    Write-Host '     trust/enable it there, then open a NEW session and call ping/tabs_context.'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
