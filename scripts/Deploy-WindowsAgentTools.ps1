#Requires -Version 7.5
<#
.SYNOPSIS
Check or deploy screenshot-geometry scripts to D:\Codex\.codex\scripts and verify D:\Dev\tools\asar-extract forwarders.
#>
[CmdletBinding()]
param(
    [ValidateSet('Check', 'Apply')][string]$Mode = 'Check',
    [string]$SourceRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$CodexScriptsRoot = 'D:\Codex\.codex\scripts',
    [string]$AsarForwarderRoot = 'D:\Dev\tools\asar-extract',
    [string]$EvidenceRoot = 'D:\agents\run-evidence\windows-agent-tools-deploy'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$utf8 = [Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = $utf8

$codexAllowlist = @(
    'screenshot-geometry.mjs',
    'screenshot-geometry.test.mjs',
    'Test-ScreenshotGeometry.ps1'
)

function Get-Sha256Hex([string]$Path) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([IO.File]::ReadAllBytes($Path)))
}

$asarTarget = (Join-Path $SourceRoot 'asar_extract.py').Replace('\', '/')
$asarTestTarget = (Join-Path $SourceRoot 'test_asar_extract.py').Replace('\', '/')
$asarDirNormalized = $SourceRoot.Replace('\', '/')

$expectedAsarForwarder = @"
"""Compatibility entry; canonical implementation belongs to windows-agent-tools.

Usage:
  python -B -I asar_extract.py list <app.asar> [--grep REGEX] [--min-size BYTES] [--max-files N] [--json]
  python -B -I asar_extract.py grep <app.asar> [--paths REGEX] [--context CHARS] [--max-per-file N] -- <regex>
  python -B -I asar_extract.py extract --out <empty-dir> <app.asar> <path-in-asar> [<path-in-asar> ...]
  python -B -I asar_extract.py diff <old.asar> <new.asar> [--paths REGEX] [--skip-package-json] [--max-files N] [--json]

Pass ``--`` before ``<regex>`` when the pattern starts with ``-`` (e.g. ``-- --updated``).
"""
import runpy

if __name__ == '__main__':
    runpy.run_path('$asarTarget', run_name='__main__')
"@.Replace("`r`n", "`n")

$expectedAsarTestForwarder = @"
"""Compatibility test entry; the maintained fixture lives with its implementation."""
import runpy
import sys

if __name__ == '__main__':
    sys.path.insert(0, '$asarDirNormalized')
    runpy.run_path('$asarTestTarget', run_name='__main__')
"@.Replace("`r`n", "`n")

$records = [Collections.Generic.List[object]]::new()
foreach ($rel in $codexAllowlist) {
    $src = Join-Path $SourceRoot $rel
    $dst = Join-Path $CodexScriptsRoot $rel
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw "Missing source: $src" }
    $srcHash = Get-Sha256Hex $src
    $exists = Test-Path -LiteralPath $dst -PathType Leaf
    $dstHash = if ($exists) { Get-Sha256Hex $dst } else { $null }
    $records.Add([pscustomobject]@{
        target = $dst
        kind = 'copy'
        source = $src
        sourceSha256 = $srcHash
        beforeSha256 = $dstHash
        afterSha256 = $dstHash
        status = if ($srcHash -ceq $dstHash) { 'matched' } elseif ($exists) { 'different' } else { 'missing' }
        written = $false
    })
}

foreach ($fwd in @(
    @{ path = (Join-Path $AsarForwarderRoot 'asar_extract.py'); content = $expectedAsarForwarder },
    @{ path = (Join-Path $AsarForwarderRoot 'test_asar_extract.py'); content = $expectedAsarTestForwarder }
)) {
    $expectedBytes = $utf8.GetBytes($fwd.content)
    $srcHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($expectedBytes))
    $exists = Test-Path -LiteralPath $fwd.path -PathType Leaf
    $dstHash = if ($exists) { Get-Sha256Hex $fwd.path } else { $null }
    $records.Add([pscustomobject]@{
        target = $fwd.path
        kind = 'forwarder'
        content = $fwd.content
        sourceSha256 = $srcHash
        beforeSha256 = $dstHash
        afterSha256 = $dstHash
        status = if ($srcHash -ceq $dstHash) { 'matched' } elseif ($exists) { 'different' } else { 'missing' }
        written = $false
    })
}

$changed = @($records | Where-Object status -ne 'matched')
if ($Mode -eq 'Check') {
    [ordered]@{
        schemaVersion = 1
        mode = 'Check'
        status = if ($changed.Count -eq 0) { 'in-sync' } else { 'drift' }
        changedFiles = $changed.Count
        files = @($records | ForEach-Object { [ordered]@{ target = $_.target; status = $_.status; sourceSha256 = $_.sourceSha256; beforeSha256 = $_.beforeSha256 } })
    } | ConvertTo-Json -Depth 6 -Compress
    exit $(if ($changed.Count -eq 0) { 0 } else { 1 })
}

$runDir = Join-Path $EvidenceRoot ('deploy-' + [datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
[void][IO.Directory]::CreateDirectory($runDir)
$written = 0
foreach ($rec in $changed) {
    $parent = Split-Path -Parent $rec.target
    [void][IO.Directory]::CreateDirectory($parent)
    if (Test-Path -LiteralPath $rec.target -PathType Leaf) {
        $bakName = ($rec.target -replace '[:\\\/]', '_')
        $bak = Join-Path (Join-Path $runDir 'backup') $bakName
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $bak))
        [IO.File]::Copy($rec.target, $bak, $true)
    }
    $tmp = "$($rec.target).$PID.tmp"
    if ($rec.kind -eq 'copy') {
        [IO.File]::Copy($rec.source, $tmp, $true)
    } else {
        [IO.File]::WriteAllText($tmp, $rec.content, $utf8)
    }
    if (Test-Path -LiteralPath $rec.target -PathType Leaf) { [IO.File]::Replace($tmp, $rec.target, [NullString]::Value) }
    else { [IO.File]::Move($tmp, $rec.target, $false) }
    $rec.afterSha256 = Get-Sha256Hex $rec.target
    if ($rec.afterSha256 -cne $rec.sourceSha256) { throw "Readback hash mismatch: $($rec.target)" }
    $rec.status = 'matched'
    $rec.written = $true
    $written++
}

$out = [ordered]@{
    schemaVersion = 1
    mode = 'Apply'
    status = 'deployed'
    writtenFiles = $written
    evidenceDirectory = $runDir
    files = @($records | ForEach-Object { [ordered]@{ target = $_.target; status = $_.status; written = $_.written; afterSha256 = $_.afterSha256 } })
}
[IO.File]::WriteAllText((Join-Path $runDir 'manifest.json'), ($out | ConvertTo-Json -Depth 6), $utf8)
$out | ConvertTo-Json -Depth 6 -Compress
exit 0
