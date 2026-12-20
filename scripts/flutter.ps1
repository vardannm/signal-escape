$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$env:PUB_CACHE = "$root\.tools\pub-cache"
$env:GRADLE_USER_HOME = "$root\.tools\gradle-cache"
$env:FLUTTER_ROOT = "$root\.tools\sdk"
$env:Path = "$env:FLUTTER_ROOT\bin;$env:Path"
$env:FLUTTER_SUPPRESS_ANALYTICS = "true"
$localProperties = "$root\android\local.properties"
if (!$env:ANDROID_HOME -and (Test-Path $localProperties)) {
  $line = Get-Content $localProperties | Where-Object { $_ -like 'sdk.dir=*' }
  if ($line) { $env:ANDROID_HOME = $line.Substring(8).Replace('\\','\') }
}
if ($env:ANDROID_HOME) { $env:ANDROID_SDK_ROOT = $env:ANDROID_HOME }
if (!$env:JAVA_HOME) { $env:JAVA_HOME = Split-Path (Split-Path (Get-Command java.exe).Source) }
& "$env:FLUTTER_ROOT\bin\flutter.bat" @args
exit $LASTEXITCODE
