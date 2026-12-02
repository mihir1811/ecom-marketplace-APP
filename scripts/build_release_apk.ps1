# GemWorld Android release build with .env compiled in.
# String.fromEnvironment is compile-time, so always build through this script.
#
# Usage (from anywhere):
#   .\scripts\build_release_apk.ps1           # arm64 APK for device testing:
#                                             #   flutter build apk --release --target-platform android-arm64
#   .\scripts\build_release_apk.ps1 -Bundle   # Play Store upload (.aab), same
#                                             #   android-arm64 code as the APK
#   .\scripts\build_release_apk.ps1 --build-number=2   # extra flutter args pass through
#
# What it adds to the flutter command:
# - .env values as dart-defines.
# - Gem Agent: production uses the GemWorld proxy (GEM_AGENT_PROXY_AUTH=true),
#   so no OpenAI key ships. With the proxy on, the build refuses to run while
#   OPENAI_API_KEY is still set. Without the proxy (dev only) the key is
#   XOR-masked (OPENAI_API_KEY_MASKED + OPENAI_API_KEY_PAD).
# - --obfuscate + --split-debug-info. Keep build/symbols/<version> and
#   build/app/outputs/mapping/release/mapping.txt for every version shipped:
#     flutter symbolize -i <stack.txt> -d build/symbols/<version>/app.android-arm64.symbols
# - Fails before building if the release keystore is missing.
param([switch]$Bundle)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root '.env'
if (-not (Test-Path $envFile)) { Write-Error ".env missing at $envFile (copy .env.example)" }
if (-not (Test-Path (Join-Path $root 'android/key.properties'))) {
  Write-Error 'android/key.properties missing: release would be signed with the debug key, which Play rejects.'
}

# Parse KEY=VALUE lines (comments and blanks skipped).
$defines = [ordered]@{}
foreach ($line in Get-Content $envFile) {
  $t = $line.Trim()
  if ($t -eq '' -or $t.StartsWith('#')) { continue }
  $i = $t.IndexOf('=')
  if ($i -lt 1) { continue }
  $defines[$t.Substring(0, $i).Trim()] = $t.Substring($i + 1).Trim()
}

$proxy = $defines['GEM_AGENT_PROXY_AUTH'] -eq 'true'
$key = [string]$defines['OPENAI_API_KEY']
if ($proxy -and $key -ne '') {
  Write-Error 'GEM_AGENT_PROXY_AUTH=true but OPENAI_API_KEY is still set in .env: remove it so no OpenAI key ships in the app.'
}
if ($proxy -and -not ([string]$defines['GEM_AGENT_BASE_URL']).StartsWith('https://api.gemworld.in/')) {
  Write-Error 'GEM_AGENT_PROXY_AUTH=true needs GEM_AGENT_BASE_URL=https://api.gemworld.in/api/v1/ai/agent/v1'
}
if (-not $proxy -and $key -eq '') {
  Write-Error 'OPENAI_API_KEY is empty in .env: Gem Agent would be unavailable in this build.'
}
if ($key -ne '') {
  $plain = [System.Text.Encoding]::UTF8.GetBytes($key)
  $pad = New-Object byte[] $plain.Length
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  $rng.GetBytes($pad)
  $rng.Dispose()
  $masked = New-Object byte[] $plain.Length
  for ($n = 0; $n -lt $plain.Length; $n++) { $masked[$n] = $plain[$n] -bxor $pad[$n] }
  $defines.Remove('OPENAI_API_KEY')
  $defines['OPENAI_API_KEY_MASKED'] = [Convert]::ToBase64String($masked)
  $defines['OPENAI_API_KEY_PAD'] = [Convert]::ToBase64String($pad)
}

$version = (Select-String -Path (Join-Path $root 'pubspec.yaml') -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$symbols = Join-Path $root "build/symbols/$version"
$definesFile = Join-Path $root 'build/release-defines.json'
New-Item -ItemType Directory -Force (Split-Path $definesFile) | Out-Null
[System.IO.File]::WriteAllText($definesFile, ($defines | ConvertTo-Json), (New-Object System.Text.UTF8Encoding $false))

Push-Location $root
try {
  $common = @('--release', "--dart-define-from-file=$definesFile", '--obfuscate', "--split-debug-info=$symbols")
  if ($Bundle) {
    # Same ABI as the device-test APK (android-arm64 only): the .aab carries
    # no armeabi-v7a / x86_64 code, so it is no bigger than that APK.
    flutter build appbundle --target-platform android-arm64 @common @args
  } else {
    flutter build apk --target-platform android-arm64 @common @args
  }
  $code = $LASTEXITCODE
  if ($code -eq 0) {
    Write-Host "Debug symbols: $symbols (keep these for crash symbolication)"
  }
  exit $code
} finally {
  Remove-Item -Force -ErrorAction SilentlyContinue $definesFile
  Pop-Location
}
