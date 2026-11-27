# 一键发版：提交当前改动 -> 打 tag -> push -> GitHub Actions 自动编译并发布
#
# 用法：
#   .\scripts\release.ps1 0.6.5         # 指定版本（推荐）
#   .\scripts\release.ps1               # 自动把 package.json 的 patch 版本 +1 作为 tag
#
# 注意：package.json 里的版本号不在这里改。
# 发布工作流会在 CI 里按 tag 同步版本号再打包，避免商店文档里的四段版本号失配。

param(
  [string]$Version = ''
)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)

$pkg = Get-Content (Join-Path (Get-Location) 'package.json') -Raw | ConvertFrom-Json
$old = [string]$pkg.version

if ([string]::IsNullOrWhiteSpace($Version)) {
  $parts = $old.Split('.')
  if ($parts.Count -ne 3) { throw "当前版本号格式异常：$old，请显式传入新版本" }
  $patch = [int]$parts[2] + 1
  $Version = "$($parts[0]).$($parts[1]).$patch"
}
$Version = $Version.TrimStart('v')
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "版本号必须是 X.Y.Z：$Version" }

$tag = "v$Version"

Write-Host "准备发布 $tag（仓库内 package.json 仍是 $old，CI 会按 tag 同步）"

if (git status --porcelain) {
  git add -A
  git commit -m "chore: prepare release $tag"
}

# 同名 tag 已存在则拒绝覆盖，避免推不上去还莫名其妙
if (git rev-parse -q --verify "refs/tags/$tag") { throw "tag $tag 已存在，请换版本号" }

git tag -a $tag -m "ApkStart $tag (fork)"

Write-Host "推送 main 和 $tag 到 origin…"
git push origin main
git push origin $tag

Write-Host ""
Write-Host "已推送。GitHub Actions 会自动构建便携版并发布到："
Write-Host "  https://github.com/pcy0124m/apkstart/releases/tag/$tag"
Write-Host "进度：https://github.com/pcy0124m/apkstart/actions"
