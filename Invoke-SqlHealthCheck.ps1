#Requires -Version 5.1
#Requires -Modules SqlServer
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$ServerInstance,
    [string]$OutputDirectory = '.\reports',
    [ValidateRange(1, 600)]
    [int]$QueryTimeout = 30
)
$ErrorActionPreference = 'Stop'
$runDirectory = Join-Path $OutputDirectory ((Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -Path $runDirectory -ItemType Directory -Force | Out-Null

$checks = [ordered]@{
    Instance = @'
SELECT CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) AS ProductVersion,
       CAST(SERVERPROPERTY('Edition') AS nvarchar(128)) AS Edition,
       sqlserver_start_time AS StartupTime,
       DATEDIFF(MINUTE, sqlserver_start_time, SYSDATETIME()) AS UptimeMinutes
FROM sys.dm_os_sys_info;
'@
    Databases = @'
SELECT name AS DatabaseName, state_desc AS State,
       recovery_model_desc AS RecoveryModel, compatibility_level AS CompatibilityLevel,
       is_read_only AS IsReadOnly
FROM sys.databases
ORDER BY name;
'@
    Backups = @'
SELECT d.name AS DatabaseName,
       MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) AS LastFullBackup,
       MAX(CASE WHEN b.type = 'I' THEN b.backup_finish_date END) AS LastDifferentialBackup,
       MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END) AS LastLogBackup
FROM sys.databases AS d
LEFT JOIN msdb.dbo.backupset AS b ON b.database_name = d.name
WHERE d.name <> 'tempdb'
GROUP BY d.name
ORDER BY d.name;
'@
    AvailabilityGroups = @'
SELECT ag.name AS AvailabilityGroup,
       ar.replica_server_name AS ReplicaName,
       DB_NAME(drs.database_id) AS LocalDatabaseName,
       drs.is_local AS IsLocal,
       drs.synchronization_state_desc AS SynchronizationState,
       drs.synchronization_health_desc AS SynchronizationHealth,
       drs.is_suspended AS IsSuspended
FROM sys.dm_hadr_database_replica_states AS drs
JOIN sys.availability_groups AS ag ON drs.group_id = ag.group_id
JOIN sys.availability_replicas AS ar ON drs.replica_id = ar.replica_id;
'@
}

$summary = foreach ($check in $checks.GetEnumerator()) {
    try {
        $rows = @(Invoke-Sqlcmd -ServerInstance $ServerInstance -Database master -Query $check.Value -QueryTimeout $QueryTimeout -ErrorAction Stop)
        if ($rows.Count -gt 0) {
            $rows | Export-Csv -Path (Join-Path $runDirectory ($check.Key + '.csv')) -NoTypeInformation -Encoding UTF8
        }
        [pscustomobject]@{
            Check = $check.Key; Status = 'Completed'; Rows = $rows.Count; Error = ''
        }
    } catch {
        [pscustomobject]@{
            Check = $check.Key; Status = 'Failed'; Rows = 0; Error = $_.Exception.Message
        }
    }
}
$summary | Export-Csv -Path (Join-Path $runDirectory 'Summary.csv') -NoTypeInformation -Encoding UTF8
$summary | Format-Table -AutoSize
Write-Host "Reports: $runDirectory"
if (@($summary | Where-Object Status -eq 'Failed').Count -gt 0) { exit 1 }
