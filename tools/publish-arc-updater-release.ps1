# Compatibility wrapper for older build-machine invocations.
param(
  [Parameter(Mandatory=$true)][string]$Apk,
  [Parameter(Mandatory=$true)][string]$TrustedApk,
  [Parameter(Mandatory=$true)][string]$BuildTools,
  [Parameter(Mandatory=$true)][string]$SourceCommit
)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'publish-aflauncher-updater-release.ps1') @PSBoundParameters
