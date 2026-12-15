# Regression test for scripts/pin-vcpkg.ps1.
#
# While the hosted Windows image happens to ship vcpkg at the pinned commit, the
# CI setup step only proves that pinning is a no-op. The cases that matter are
# the ones a later image or a pin bump produces: a clone that moved past the pin,
# a pin newer than the clone, and no clone at all. They run here against local
# git repositories, with a bootstrap-vcpkg.bat stand-in that records each call,
# so the pin is exercised on every CI run without downloading vcpkg.
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$pin = Join-Path $repo 'scripts/pin-vcpkg.ps1'
$fixture = Join-Path $repo 'tmp/pin-vcpkg'

function Invoke-Git {
    git -c user.name=pin-vcpkg-test -c user.email=pin-vcpkg-test@example.invalid @args
    if ($LASTEXITCODE -ne 0) { throw "git $args failed with exit code $LASTEXITCODE" }
}

function Add-UpstreamCommit([string]$Message) {
    Set-Content -LiteralPath (Join-Path $upstream 'ports.txt') -Value $Message
    Invoke-Git -C $upstream add --all
    Invoke-Git -C $upstream commit --quiet -m $Message
    Invoke-Git -C $upstream rev-parse HEAD
}

function Assert-Pinned([string]$Root, [string]$Commit, [int]$BootstrapCalls, [string]$Case) {
    $head = Invoke-Git -C $Root rev-parse HEAD
    if ($head -ne $Commit) { throw "${Case}: vcpkg is at $head, expected $Commit" }
    $callLog = Join-Path $Root 'bootstrap-calls.txt'
    $calls = if (Test-Path -LiteralPath $callLog) { @(Get-Content -LiteralPath $callLog).Count } else { 0 }
    if ($calls -ne $BootstrapCalls) {
        throw "${Case}: bootstrap-vcpkg.bat ran $calls time(s), expected $BootstrapCalls"
    }
}

if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force }
try {
    $upstream = Join-Path $fixture 'upstream'
    New-Item -ItemType Directory -Force -Path $upstream | Out-Null
    Invoke-Git -C $upstream init --quiet
    # GitHub serves any reachable commit by SHA; a local repository does not by default.
    Invoke-Git -C $upstream config uploadpack.allowReachableSHA1InWant true
    @('@echo off', '>>"%~dp0bootstrap-calls.txt" echo %*', 'type nul >"%~dp0vcpkg.exe"') |
        Set-Content -LiteralPath (Join-Path $upstream 'bootstrap-vcpkg.bat')
    $pinned = Add-UpstreamCommit 'pinned'
    $newer = Add-UpstreamCommit 'newer'

    # A newer runner image: its clone is past the pin and its vcpkg.exe belongs
    # to that newer commit, so the pin must check out the commit and re-bootstrap.
    $image = Join-Path $fixture 'image'
    Invoke-Git clone --quiet $upstream $image
    New-Item -ItemType File -Path (Join-Path $image 'vcpkg.exe') | Out-Null
    & $pin -Root $image -Commit $pinned
    Assert-Pinned $image $pinned 1 'clone past the pin'

    # The same image on the next run: nothing to change, no tool download.
    & $pin -Root $image -Commit $pinned
    Assert-Pinned $image $pinned 1 'clone already at the pin'

    # A pin bumped past the image's clone: the commit has to be fetched.
    $bumped = Add-UpstreamCommit 'bumped'
    & $pin -Root $image -Commit $bumped
    Assert-Pinned $image $bumped 2 'pin newer than the clone'

    # No vcpkg on the machine: clone it, then pin and bootstrap.
    $fresh = Join-Path $fixture 'fresh'
    & $pin -Root $fresh -Commit $pinned -Remote $upstream
    Assert-Pinned $fresh $pinned 1 'no clone'

    # A commit origin does not have must stop the job rather than leave the
    # image's own vcpkg in place.
    $rejected = $false
    try {
        & $pin -Root $image -Commit ('0' * 40)
    } catch {
        $rejected = $true
    }
    if (-not $rejected) { throw 'An unknown vcpkg commit did not fail the pin' }
    Assert-Pinned $image $bumped 2 'unknown commit'
} finally {
    if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force }
}
Write-Host 'vcpkg pin regression passed: a moved, current, older, missing, and unknown clone each end at the pinned commit or fail'
