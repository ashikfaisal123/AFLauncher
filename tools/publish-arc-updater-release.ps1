param(
  [Parameter(Mandatory=$true)][string]$Apk,
  [Parameter(Mandatory=$true)][string]$TrustedApk,
  [Parameter(Mandatory=$true)][string]$BuildTools,
  [Parameter(Mandatory=$true)][string]$SourceCommit
)
$ErrorActionPreference='Stop'
if ($SourceCommit -notmatch '^[a-f0-9]{40}$') { throw 'Supply the published source commit SHA.' }
$Apk=(Resolve-Path -LiteralPath $Apk).Path
$TrustedApk=(Resolve-Path -LiteralPath $TrustedApk).Path
$aapt=Join-Path $BuildTools 'aapt.exe'
$signer=Join-Path $BuildTools 'apksigner.bat'
$badging=& $aapt dump badging $Apk
if($LASTEXITCODE){throw 'Could not read the APK manifest'}
$package=$badging | Select-String "^package: name='local\.minipc\.arc' versionCode='([0-9]+)' versionName='([0-9]+\.[0-9]+\.[0-9]+)'" | Select-Object -First 1
if(!$package -or !($badging -match "^native-code:.*'x86_64'")){throw 'Expected a versioned Arc Launcher x86-64 APK'}
$version=$package.Matches[0].Groups[2].Value
$code=$package.Matches[0].Groups[1].Value
$stamp=(Get-Item -LiteralPath $Apk).LastWriteTimeUtc.ToString("yyyyMMdd'T'HHmmss'Z'",[Globalization.CultureInfo]::InvariantCulture)
$build="v$version+$stamp"
function ReadSigner([string]$file){
  $output=& $signer verify --print-certs $file
  if($LASTEXITCODE){throw 'APK signature verification failed'}
  $lines=@($output | Select-String '^Signer #\d+ certificate SHA-256 digest: ([a-f0-9]{64})$')
  if($lines.Count -ne 1){throw 'Expected exactly one signing certificate'}
  return $lines[0].Matches[0].Groups[1].Value
}
if((ReadSigner $Apk) -ne (ReadSigner $TrustedApk)){throw 'The update signer differs from the trusted Arc APK'}
$env:GIT_TERMINAL_PROMPT='0'
$env:GCM_INTERACTIVE='Never'
$repo='ashikfaisal123/arclauncher-2.0'
$credential=@('protocol=https','host=github.com',"path=$repo.git",'','') -join "`n"
$entry=($credential | git credential fill) | Where-Object {$_ -like 'password=*'} | Select-Object -First 1
if(!$entry){throw 'GitHub publishing credentials are unavailable'}
$headers=@{Authorization='Bearer '+$entry.Substring(9); Accept='application/vnd.github+json'; 'X-GitHub-Api-Version'='2022-11-28'; 'User-Agent'='Arc-Launcher-Release'}
$api="https://api.github.com/repos/$repo/releases"
$tag="v$version"
$name="arc-launcher-v$version-$stamp-x86_64.apk"
$sha=(Get-FileHash -LiteralPath $Apk).Hash.ToLowerInvariant()
$draft=Invoke-RestMethod -Method Post -Uri $api -Headers $headers -ContentType 'application/json' -Body (@{
  tag_name=$tag; target_commitish=$SourceCommit; name="Arc Launcher $build"; draft=$true;
  body="Signed Arc Launcher update for x86-64 Android TV.`n`nBuild: $build`nAndroid version code: $code`nSource: $SourceCommit`nSHA-256: $sha"
} | ConvertTo-Json)
$uploadEndpoint=$draft.upload_url.Split('{')[0]
if($uploadEndpoint -notlike "https://uploads.github.com/repos/$repo/releases/*/assets"){throw 'Unexpected GitHub upload endpoint'}
$asset=Invoke-RestMethod -Method Post -Uri ($uploadEndpoint+'?name='+$name) -Headers $headers -ContentType 'application/vnd.android.package-archive' -InFile $Apk
if($asset.state -ne 'uploaded' -or $asset.size -ne (Get-Item -LiteralPath $Apk).Length -or ($asset.digest -and $asset.digest -ne "sha256:$sha")){
  throw 'The uploaded asset failed verification. The release remains a draft.'
}
$published=Invoke-RestMethod -Method Patch -Uri "$api/$($draft.id)" -Headers $headers -ContentType 'application/json' -Body '{"draft":false,"make_latest":"true"}'
if($published.draft -or $published.tag_name -ne $tag){throw 'GitHub did not publish the expected version'}
[pscustomobject]@{Version=$version; Build=$build; VersionCode=$code; Release=$published.html_url; Asset=$asset.browser_download_url; SHA256=$sha}
