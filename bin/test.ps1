$ErrorActionPreference = "Stop"

$projectPath = (Resolve-Path "$PSScriptRoot\..").Path
$drive = "X:"

# Map project to an ASCII-only drive path to avoid Ruby path encoding issues on Windows.
if (-not (Test-Path "$drive\")) {
  subst $drive $projectPath | Out-Null
}

Set-Location "$drive\"

$env:Path = "C:\Ruby32-x64\bin;C:\Ruby32-x64\msys64\ucrt64\bin;" + $env:Path
$env:GEM_HOME = "C:\Ruby32-x64\lib\ruby\gems\3.2.0"
$env:GEM_PATH = $env:GEM_HOME
$env:LANG = "en_US.UTF-8"
$env:LC_ALL = "en_US.UTF-8"
$env:RUBYOPT = "-EUTF-8:UTF-8"
$env:DISABLE_BOOTSNAP = "1"

$env:POSTGRES_HOST = "127.0.0.1"
$env:POSTGRES_PORT = "5435"
$env:POSTGRES_USER = "postgres"
$env:POSTGRES_PASSWORD = "postgres"

Remove-Item Env:DATABASE_URL -ErrorAction SilentlyContinue
Remove-Item Env:PGHOST -ErrorAction SilentlyContinue
Remove-Item Env:PGPORT -ErrorAction SilentlyContinue
Remove-Item Env:PGUSER -ErrorAction SilentlyContinue
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue

if ($args.Count -eq 0) {
  bundle exec rails test
} else {
  bundle exec rails test @args
}
