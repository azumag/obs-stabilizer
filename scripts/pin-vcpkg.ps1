# Moves a vcpkg git checkout to one commit, so Windows CI installs the same
# package versions on every runner image.
#
# GitHub-hosted Windows images ship a full clone of vcpkg at C:\vcpkg and move
# it to a newer commit with each image release. The setup action used that clone
# as-is, so the packages CI built followed the image: windows-2025-vs2026
# 20261207.335 ships vcpkg 828c4e248a, which installed zlib 1.4, whose DLL is
# libz.dll instead of the z.dll that zlib 1.3.2#2 produced. The packaging gate
# names every DLL in scripts/windows-package-dlls.txt, so that silent change
# failed it (#384).
#
# The checkout is moved even when the package cache already holds the installed
# tree: CMake configures with this checkout's scripts/buildsystems/vcpkg.cmake,
# which also copies the runtime DLLs next to the plugin, so the toolchain has to
# come from the same commit as the packages.
param(
    [Parameter(Mandatory = $true)][string]$Root,
    # A full SHA: a branch or tag name could move, and a short SHA could become
    # ambiguous as vcpkg grows.
    [Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{40}$')][string]$Commit,
    [string]$Remote = 'https://github.com/microsoft/vcpkg.git'
)
$ErrorActionPreference = 'Stop'

# Windows PowerShell does not stop on a failing native command, and the step
# wrapper checks only the exit code of the last one, so check each.
function Invoke-Native([string]$Description, [scriptblock]$Command) {
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "$Description failed with exit code $LASTEXITCODE" }
}

if (-not (Test-Path -LiteralPath (Join-Path $Root '.git'))) {
    Invoke-Native "Cloning vcpkg into $Root" { git clone --quiet $Remote $Root }
}
$found = Invoke-Native 'Reading the vcpkg commit' { git -C $Root rev-parse HEAD }
# vcpkg.exe is not in git: each commit names its tool release in
# scripts/vcpkg-tool-metadata.txt, which bootstrap-vcpkg.bat downloads.
$needsBootstrap = -not (Test-Path -LiteralPath (Join-Path $Root 'vcpkg.exe'))
if ($found -ne $Commit) {
    # An image older than the pin lacks the commit; fetching by SHA covers that
    # and costs little when the commit is already present.
    Invoke-Native "Fetching vcpkg commit $Commit" { git -C $Root fetch --quiet origin $Commit }
    Invoke-Native "Checking out vcpkg commit $Commit" { git -C $Root checkout --quiet --force --detach $Commit }
    $needsBootstrap = $true
}
if ($needsBootstrap) {
    Invoke-Native 'Bootstrapping vcpkg' { & (Join-Path $Root 'bootstrap-vcpkg.bat') -disableMetrics }
}
$pinned = Invoke-Native 'Reading the vcpkg commit' { git -C $Root rev-parse HEAD }
if ($pinned -ne $Commit) { throw "vcpkg at $Root is at $pinned, expected $Commit" }
Write-Host "vcpkg at $Root is pinned to $Commit (found $found)"
