[CmdletBinding()]
param(
    [string]$Container = 'webbanhang_postgres',
    [string]$SnapshotFile = (Join-Path $PSScriptRoot '../database/techstoree_snapshot.sql')
)

. (Join-Path $PSScriptRoot 'database-common.ps1')
$settings = Get-DatabaseSettings -Container $Container
$resolved = (Resolve-Path -LiteralPath $SnapshotFile).Path
if ((Get-Item -LiteralPath $resolved).Length -eq 0) {
    throw "Snapshot file is empty: $resolved"
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
Push-Location $repoRoot
try {
    Write-Host "Stopping API container (if running) to avoid connection locks..."
    & docker compose stop api | Out-Null

    Write-Host "Importing snapshot into '$($settings.Database)' from $resolved..."
    $tempSql = "/tmp/techstoree_import_$([guid]::NewGuid().ToString('N')).sql"
    Invoke-DockerChecked -DockerArguments @('cp', $resolved, "${Container}:$tempSql") | Out-Null
    try {
        Invoke-DockerChecked -DockerArguments @('exec', $Container, 'psql', '-U', $settings.Username, '-d', $settings.Database, '-v', 'ON_ERROR_STOP=1', '-f', $tempSql) | Out-Null
    } finally {
        & docker exec $Container rm -f $tempSql | Out-Null
    }

    Write-Host "Starting API container..."
    & docker compose up -d api | Out-Null
    Write-Host "Done! Database '$($settings.Database)' is now synced with the team snapshot."
} finally {
    Pop-Location
}
