# Run from PowerShell with .\run_gopay_demo.ps1 -Device <device-id>
param(
    [string]$Device,
    [string]$FuelConfig = (Join-Path $PSScriptRoot '..\IronFuel\supabase_config.json'),
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
function Read-DemoClientSettings([string]$Path) {
    try {
        $config = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        throw 'Cannot read the local Supabase client config. Check the file path and JSON.'
    }
    if ($config.SUPABASE_URL -cnotmatch '^https://[a-z0-9-]+\.supabase\.co/?$' -or
        $config.SUPABASE_PUBLISHABLE_KEY -cnotmatch '^sb_publishable_[a-zA-Z0-9_-]+$') {
        throw 'Expected a hosted Supabase project URL and a publishable client key.'
    }
    return $config
}

$go = Read-DemoClientSettings (Join-Path $PSScriptRoot 'supabase_config.json')
$fuel = Read-DemoClientSettings $FuelConfig
if (([uri]$go.SUPABASE_URL).Host -eq ([uri]$fuel.SUPABASE_URL).Host) {
    throw 'The two Supabase projects must be distinct.'
}

# Whitelist client fields only. Never pass the key itself in command-line arguments.
$defines = @{
    SUPABASE_URL = $go.SUPABASE_URL
    SUPABASE_PUBLISHABLE_KEY = $go.SUPABASE_PUBLISHABLE_KEY
    FUEL_SUPABASE_URL = $fuel.SUPABASE_URL
    FUEL_SUPABASE_PUBLISHABLE_KEY = $fuel.SUPABASE_PUBLISHABLE_KEY
}
if ($CheckOnly) {
    Write-Output 'GoPay and Fuel Health client settings validated. No network requests.'
    return
}

$file = Join-Path ([IO.Path]::GetTempPath()) ("gopay-{0}.json" -f [guid]::NewGuid())
Push-Location -LiteralPath $PSScriptRoot
try {
    [IO.File]::WriteAllText($file, ($defines | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
    $arguments = @('run', '--no-pub', "--dart-define-from-file=$file")
    if ($Device) { $arguments += @('-d', $Device) }
    & flutter @arguments
    if ($LASTEXITCODE -ne 0) { throw 'Flutter run failed.' }
} finally {
    Pop-Location
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
}
