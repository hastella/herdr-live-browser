# live-browser installer for Windows.
#   irm https://raw.githubusercontent.com/hastella/herdr-live-browser/main/install.ps1 | iex
# Uninstall:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/hastella/herdr-live-browser/main/install.ps1))) -Uninstall

param([switch]$Uninstall, [switch]$Force, [string]$Ref = "main")

$ErrorActionPreference = "Stop"
$Repo = "hastella/herdr-live-browser"

if ($env:HERDR_APP_HOME) { $AppHome = $env:HERDR_APP_HOME } else { $AppHome = Join-Path $HOME ".config\herdr-app" }
$ModDir = Join-Path $AppHome "mods\live-browser"
$StateDir = Join-Path $env:LOCALAPPDATA "herdr-live-browser"
$BinDir = Join-Path $StateDir "bin"
$Shim = Join-Path $BinDir "live-browser.cmd"

function Write-Step($text) { Write-Host "  $text" }

function Get-UserPath { [Environment]::GetEnvironmentVariable("Path", "User") }
function Set-UserPath($value) { [Environment]::SetEnvironmentVariable("Path", $value, "User") }

if ($Uninstall) {
  if (Test-Path (Join-Path $ModDir "package.json")) { Remove-Item -Recurse -Force $ModDir; Write-Step "removed $ModDir" }
  if (Test-Path $BinDir) { Remove-Item -Recurse -Force $BinDir; Write-Step "removed $BinDir" }
  $parts = @((Get-UserPath) -split ";" | Where-Object { $_ -and ($_ -ne $BinDir) })
  Set-UserPath ($parts -join ";")
  Write-Host "live-browser uninstalled. The browser profile stays in $StateDir\profile; delete it to forget sign-ins."
  Write-Host "If you ran 'live-browser setup', remove `"live-browser`" from your layout's link_handlers (a backup sits beside it)."
  return
}

Write-Host "Installing live-browser"

# Node 20 or later.
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { throw "Node.js 20 or later is needed: https://nodejs.org" }
$major = [int]((& node -p "process.versions.node.split('.')[0]").Trim())
if ($major -lt 20) { throw "Node.js 20 or later is needed (found $major)." }

# Chrome or Edge.
$browsers = @(
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
)
if (-not ($env:LIVE_BROWSER_CHROME -or ($browsers | Where-Object { Test-Path $_ }))) {
  Write-Warning "Chrome or Edge wasn't found. Install one, or set LIVE_BROWSER_CHROME to its path."
}

# Never replace a different mod that happens to have the same name.
if ((Test-Path $ModDir) -and -not (Test-Path (Join-Path $ModDir "package.json")) -and -not $Force) {
  throw "$ModDir exists and isn't live-browser. Move it away, or run again with -Force."
}

# Download and unpack.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("live-browser-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
  $zip = Join-Path $tmp "src.zip"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  Invoke-WebRequest -UseBasicParsing "https://github.com/$Repo/archive/$Ref.zip" -OutFile $zip
  Expand-Archive -Path $zip -DestinationPath $tmp -Force
  $src = Get-ChildItem $tmp -Directory | Select-Object -First 1
  $from = Join-Path $src.FullName "mods\live-browser"
  if (-not (Test-Path $from)) { throw "The download has no mods\live-browser folder." }
  New-Item -ItemType Directory -Force $ModDir | Out-Null
  Copy-Item -Path (Join-Path $from "*") -Destination $ModDir -Recurse -Force
  Write-Step "mod: $ModDir"
} finally {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

# The live-browser command.
New-Item -ItemType Directory -Force $BinDir | Out-Null
$cli = Join-Path $ModDir "cli.js"
Set-Content -Path $Shim -Encoding ASCII -Value "@echo off`r`nnode `"$cli`" %*"
$userPath = Get-UserPath
if (-not (($userPath -split ";") -contains $BinDir)) {
  if ($userPath) { Set-UserPath "$userPath;$BinDir" } else { Set-UserPath $BinDir }
  Write-Step "added $BinDir to your PATH (open a new terminal to use it)"
}
$env:Path = "$env:Path;$BinDir"
Write-Step "command: live-browser"

# Let Herdr load the mod.
$herdr = Get-Command herdr-app -ErrorAction SilentlyContinue
if ($herdr) {
  & herdr-app check $ModDir | Select-Object -Last 1 | ForEach-Object { Write-Step $_ }
} else {
  Write-Warning "herdr-app wasn't found on PATH. Install Herdr from https://herdr.dev, then run: herdr-app check `"$ModDir`""
}

$version = (Get-Content (Join-Path $ModDir "package.json") -Raw | ConvertFrom-Json).version
Write-Host ""
Write-Host "live-browser $version installed."
Write-Host "  live-browser open http://localhost:5173   open a page beside the focused pane"
Write-Host "  live-browser setup                        Ctrl+click localhost links to open them here"
Write-Host "  live-browser setup --column               also a browser column on the right"
Write-Host "  live-browser help                         everything else"
