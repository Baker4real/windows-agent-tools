#Requires -Version 7.5
<#
.SYNOPSIS
Run all offline regression tests for windows-agent-tools.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$utf8 = [Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = $utf8
$repoRoot = Split-Path -Parent $PSScriptRoot

$node = (Get-Command node.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$python = (Get-Command python.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$pwsh = Join-Path $PSHOME 'pwsh.exe'

Write-Host '[1/4] Running gui-session.test.mjs ...'
& $node --test (Join-Path $repoRoot 'gui-session.test.mjs')
if ($LASTEXITCODE -ne 0) { throw "gui-session.test.mjs failed ($LASTEXITCODE)" }

Write-Host '[2/4] Running native-gui.test.py ...'
& $python -B (Join-Path $repoRoot 'native-gui.test.py')
if ($LASTEXITCODE -ne 0) { throw "native-gui.test.py failed ($LASTEXITCODE)" }

Write-Host '[3/4] Running test_asar_extract.py ...'
& $python -B (Join-Path $repoRoot 'test_asar_extract.py')
if ($LASTEXITCODE -ne 0) { throw "test_asar_extract.py failed ($LASTEXITCODE)" }

Write-Host '[4/4] Running Test-ScreenshotGeometry.ps1 ...'
$evRoot = Join-Path 'D:\agents\run-evidence\windows-agent-tools-tests' ([datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
& $pwsh -NoProfile -NonInteractive -File (Join-Path $repoRoot 'Test-ScreenshotGeometry.ps1') -EvidenceRoot $evRoot
if ($LASTEXITCODE -ne 0) { throw "Test-ScreenshotGeometry.ps1 failed ($LASTEXITCODE)" }

Write-Host 'ALL WINDOWS-AGENT-TOOLS TESTS PASSED'
