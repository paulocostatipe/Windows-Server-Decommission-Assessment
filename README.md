# Windows Server Decommission Assessment

**v1.1.0-rc1 — pre-release** | [Português](README.pt-BR.md)

A local PowerShell assessment that collects inventory and historical evidence before retiring a Windows Server. Low CPU or empty current SMB sessions do not prove that a server is unused.

## Requirements
- Windows PowerShell 5.1, elevated session, Windows Server.
- Validated preview on Windows Server 2016 Datacenter; RC retest and 2019/2022/2025 validation pending.
- Optional IIS WebAdministration and DNS Server RSAT modules; DNS queries require authorized access to the selected server/zone.

## Quick start
```powershell
powershell.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1 -HistoryDays 30 -OutputPath C:\Assessment
```
Open `Assessment.html` in the generated directory. Switch EN-US/PT-BR or light/dark theme in the header. CSV files (nonempty sources) and Assessment.json contain original data.

See [usage](docs/Usage.md), [limitations](docs/Limitations.md) and [release tests](docs/Validation.md).

The tool does not authorize or perform shutdown. Reports may contain sensitive infrastructure information. Review before sharing. MIT license; no warranty.
