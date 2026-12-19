# SQL Server DBA Toolkit

A PowerShell and T-SQL portfolio project for read-only operational health checks on Microsoft SQL Server. Built as an independent lab example, not an employer's production configuration.

## Features

- Instance version, edition and uptime
- Database state and recovery model
- Latest full, differential and log backup recorded in MSDB
- Always On availability replica database synchronization and health (when accessible)
- Per-section error handling and timestamped CSV reports

## Requirements

- Windows PowerShell 5.1 or PowerShell 7
- Microsoft SqlServer PowerShell module
- SQL Server 2019 or later (intended compatibility; live SQL integration has not been verified)
- Windows integrated authentication and a least-privilege monitoring account with access to the queried views and msdb backup history

## Getting started

```powershell
Install-Module SqlServer -Scope CurrentUser
.\Invoke-SqlHealthCheck.ps1 -ServerInstance 'localhost' -OutputDirectory '.\reports'
```

Use a test instance first. Establish a trusted TLS certificate for remote SQL Server connections. No credentials are stored by this toolkit.

Reports are written locally. Treat them as operationally sensitive: do not commit generated output containing real host names, database names or configuration details.

## Interpreting results

- A database not ONLINE warrants investigation; planned offline databases may be expected.
- Missing backup records are not proof that no external backup exists.
- Differential and transaction-log backup expectations depend on the recovery strategy.
- Availability group synchronization state varies by replica mode and role; an asynchronous replica may legitimately be SYNCHRONIZING.
- A failed section means the check could not be completed, not necessarily that the server is unhealthy.

## Files

| File | Purpose |
| --- | --- |
| Invoke-SqlHealthCheck.ps1 | Run health checks and export reports |
| .gitignore | Keep generated reports and common secret files out of Git |

## Validation

The code is provided for demonstration and lab validation. Run it with a least-privilege account on a non-production instance before adapting it for operational use. It does not patch, restart, restore, or modify databases.
