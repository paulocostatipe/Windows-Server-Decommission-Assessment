# Windows Server Decommission Assessment

![Version](https://img.shields.io/badge/version-1.1.0--rc1-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Windows PowerShell](https://img.shields.io/badge/Windows%20PowerShell-5.1-5391FE?logo=powershell)
![PowerShell](https://img.shields.io/badge/PowerShell-7.6.6-5391FE?logo=powershell)
![Platform](https://img.shields.io/badge/platform-Windows%20Server-0078D4?logo=windows)
![Maintenance](https://img.shields.io/badge/maintained-yes-brightgreen)
![Language](https://img.shields.io/badge/languages-EN--US%20%7C%20PT--BR-blue)

**English | [Português](README.pt-BR.md)**

## Overview

Windows Server Decommission Assessment is an open-source PowerShell tool designed to help infrastructure administrators identify potential dependencies, historical activity, and services before decommissioning a Windows Server.

A server with low CPU utilization, no active SMB sessions, and no open files is not necessarily an unused server.

The tool collects local inventory and historical evidence, consolidating the information into an interactive HTML report to support technical analysis and decommissioning decisions.

## Live Demo

Explore an interactive example of the assessment report without downloading or executing the script.

[View Live Demo](https://paulocostatipe.github.io/Windows-Server-Decommission-Assessment/demo/)

## Features

- Server hardware and operating system inventory.
- CPU and memory utilization.
- Installed software inventory.
- Windows Server roles and features.
- Windows services inventory.
- TCP connections and listening ports.
- UDP endpoints.
- SMB shares, sessions, and open files.
- Historical SMB access through Windows event logs.
- IIS websites, bindings, and application pools.
- Historical HTTP requests through IIS logs.
- Scheduled tasks and execution history.
- Certificate inventory.
- DNS record and alias discovery.
- Observed endpoint mapping.
- Historical activity visualization.
- Consolidated findings and collection coverage.
- Interactive HTML report.
- CSV and JSON exports.
- English and Brazilian Portuguese interface.
- Light and dark themes.
- Offline report visualization.
- No third-party reporting libraries required.

## Compatibility

The project has been tested on the following Windows Server and PowerShell versions.

### Operating Systems

| Operating System | Validation |
| --- | --- |
| Windows Server 2016 | Validated |
| Windows Server 2019 | Validated |
| Windows Server 2022 | Validated |
| Windows Server 2025 | Validated |

### PowerShell Versions

| Version | Edition | Validation |
| --- | --- | --- |
| Windows PowerShell 5.1 | Desktop | Validated |
| PowerShell 7.6.6 | Core | Validated |

Other PowerShell versions may work but have not been officially validated.

The operating system and PowerShell validation results are listed independently and do not imply that every possible combination has been tested.

## Requirements

- Windows Server.
- Windows PowerShell 5.1 or PowerShell 7.6.6.
- Administrative privileges.
- Access to Windows event logs.
- Sufficient disk space for generated reports.

### Optional Components

Some assessment features require additional Windows components:

| Component | Purpose |
| --- | --- |
| WebAdministration | IIS inventory and configuration |
| DnsServer | DNS record discovery |
| SMB auditing | Historical SMB access |
| IIS W3C logging | Historical HTTP requests |
| Task Scheduler Operational Log | Scheduled task execution history |

DNS discovery requires authorized access to the specified DNS server and zone.

The script does not automatically install missing components or enable auditing.

## Installation

Download the latest release from GitHub:

[Download Latest Release](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/releases)

Alternatively, clone the repository:

```bash
git clone https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment.git
```

Navigate to the project directory:

```powershell
Set-Location .\Windows-Server-Decommission-Assessment
```

After reviewing the script and verifying its source, unblock the downloaded file if necessary:

```powershell
Unblock-File .\Invoke-DecommissionAssessment.ps1
```

## Quick Start

Open Windows PowerShell or PowerShell as Administrator.

### Windows PowerShell 5.1

```powershell
powershell.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1
```

### PowerShell 7

```powershell
pwsh.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1
```

### Assessment with Custom Output Directory

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 30 `
    -OutputPath "C:\Assessment"
```

### Assessment with DNS Discovery

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 30 `
    -OutputPath "C:\Assessment" `
    -DnsServer "DC01.contoso.local" `
    -DnsZone "contoso.local"
```

### Extended Historical Assessment

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 90 `
    -OutputPath "C:\Assessment"
```

The requested historical period depends on the availability and retention of the source logs.

## Parameters

| Parameter | Description |
| --- | --- |
| HistoryDays | Number of historical days requested |
| OutputPath | Directory where assessment reports are generated |
| DnsServer | DNS server used for optional DNS discovery |
| DnsZone | DNS zone to be analyzed |
| MaxEvents | Maximum number of events collected per applicable source |
| MaxIisRows | Maximum number of IIS log entries collected |

## Assessment Report

The tool generates a standalone interactive HTML report containing the collected evidence.

The report can be opened directly in a web browser without requiring a web server or internet connection.

### Overview

Provides a consolidated view of the assessed server, including:

- Operating system.
- Domain.
- Server uptime.
- CPU utilization.
- Memory utilization.
- Historical SMB events.
- IIS requests.
- DNS references.
- Observed endpoints.
- Findings.
- Collection issues.
- Assessment limitations.

### Dependencies

Displays observed endpoints associated with the assessed server.

The endpoint map consolidates evidence from available sources, including:

- TCP connections.
- SMB access history.
- IIS request history.
- Available hostname resolution.

Observed endpoints represent associations and evidence of communication, not automatically confirmed business dependencies.

### Historical Activity

Displays historical activity collected from:

- SMB audit events.
- IIS request logs.
- Task Scheduler events.

This information helps identify workloads that may not be active at the exact moment of assessment.

### Findings and Coverage

Provides consolidated findings, collection status, and assessment limitations.

The report distinguishes between successful collection, absence of observed evidence, incomplete collection, and unavailable sources.

### Network

- IP addresses.
- TCP connections.
- UDP endpoints.
- DNS references.

### File Services

- SMB shares.
- Active SMB sessions.
- Open files.
- Historical SMB access.

### Web Services

- IIS websites.
- Website bindings.
- Application pools.
- Historical HTTP requests.

### Automation

- Scheduled tasks.
- Task execution history.
- Task review information.

### Inventory

- Operating system information.
- Installed software.
- Windows roles and features.
- Windows services.
- Certificates.

## Report Interface

The HTML report includes:

- Interactive sidebar navigation.
- Evidence search.
- Collection status filters.
- Expandable evidence tables.
- Observed endpoint mapping.
- Historical activity charts.
- Print support.
- Light and dark themes.
- Language selection.

### Supported Languages

| Language | Status |
| --- | --- |
| English (EN-US) | Available |
| Portuguese (PT-BR) | Available |

The interface language can be changed directly in the report header without regenerating the assessment.

Original collected evidence is preserved.

## Output Files

Each execution generates an assessment directory containing the report and collected evidence.

Example:

```text
C:\Assessment\
└── SERVER01-YYYYMMDD-HHMMSS-ID\
    ├── Assessment.html
    ├── Assessment.json
    ├── System.csv
    ├── IPAddresses.csv
    ├── Software.csv
    ├── Features.csv
    ├── Services.csv
    ├── TCP.csv
    ├── UDP.csv
    ├── SMBShares.csv
    ├── SMBSessions.csv
    ├── SMBOpenFiles.csv
    ├── SMBHistory.csv
    ├── IISSites.csv
    ├── IISBindings.csv
    ├── IISPools.csv
    ├── IISHistory.csv
    ├── Tasks.csv
    ├── TaskHistory.csv
    ├── Certificates.csv
    ├── DNS.csv
    ├── Findings.csv
    ├── Coverage.csv
    └── Limitations.csv
```

The generated files depend on the available data sources and collected evidence.

CSV files may not be generated for sources without records.

| Format | Purpose |
| --- | --- |
| HTML | Interactive technical assessment |
| CSV | Data analysis and filtering |
| JSON | Automation and integration |

## Use Cases

Windows Server Decommission Assessment can assist with:

- Windows Server decommissioning.
- Legacy infrastructure assessment.
- Windows Server migration projects.
- Datacenter modernization.
- Application dependency investigation.
- Infrastructure inventory.
- File server migration planning.
- IIS workload assessment.
- Scheduled task discovery.
- Technical change management.
- Infrastructure documentation.

## Practical Validation

The tool was evaluated in a laboratory environment containing:

- Active Directory Domain Services.
- DNS Server.
- Windows Server 2016 legacy workloads.
- IIS web applications.
- SMB file sharing.
- Scheduled task automation.
- A separate server consuming HTTP and SMB services.

During the assessment, historical evidence identified service usage even when no active SMB sessions or open files were observed.

A controlled shutdown of the legacy server caused:

- HTTP 503 errors.
- HTTP request timeouts.
- SMB connectivity failures.
- Temporary interruption of application integrations.

After restarting the server, HTTP and SMB services became available again.

This scenario demonstrates why a point-in-time resource utilization check is insufficient to determine whether a server can be safely decommissioned.

## Security and Privacy

The assessment is designed to collect information without modifying the assessed server configuration.

It does not:

- Shut down or restart servers.
- Stop or disable Windows services.
- Delete files or DNS records.
- Modify firewall rules.
- Enable Windows auditing.
- Install Windows roles or features.
- Automatically approve decommissioning.
- Upload assessment reports to external services.

Assessment reports may contain sensitive infrastructure information, including:

- Internal IP addresses.
- Hostnames.
- Domain names.
- User account names.
- File paths.
- Network connections.
- Application information.
- Scheduled task configurations.

Review and sanitize generated reports before sharing them publicly.

## Limitations

Windows Server Decommission Assessment is an evidence collection and analysis tool, not an automated decommissioning approval system.

Important considerations:

- Low CPU utilization does not establish that a server is unused.
- No active connections do not establish the absence of dependencies.
- Historical evidence depends on available logs and retention policies.
- Missing audit policies may prevent historical SMB discovery.
- IIS logging configurations may affect HTTP request collection.
- DNS records do not prove active application usage.
- TCP connections do not automatically establish business dependencies.
- Scheduled task events do not necessarily represent unique task executions.
- Applications using unsupported protocols may not be identified.
- External monitoring, application owners, and business cycles must also be considered.

Always validate the collected evidence with application owners and infrastructure teams before decommissioning a server.

## Recommended Decommissioning Workflow

1. Identify the server and its business purpose.
2. Collect infrastructure inventory.
3. Analyze historical activity.
4. Identify potential dependencies.
5. Review applications and service owners.
6. Validate backup and recovery procedures.
7. Create an approved change request.
8. Perform a controlled shutdown during an approved maintenance window.
9. Monitor application behavior.
10. Restore services if unexpected dependencies are identified.
11. Complete the decommissioning process after formal approval.

## Roadmap

- [x] Windows Server inventory.
- [x] Network connection assessment.
- [x] SMB historical evidence.
- [x] IIS historical evidence.
- [x] DNS discovery.
- [x] Scheduled task assessment.
- [x] Interactive HTML report.
- [x] CSV and JSON exports.
- [x] Observed endpoint mapping.
- [x] Historical activity visualization.
- [x] Light and dark themes.
- [x] English and Brazilian Portuguese interface.
- [x] Windows Server 2016 validation.
- [x] Windows Server 2019 validation.
- [x] Windows Server 2022 validation.
- [x] Windows Server 2025 validation.
- [x] Windows PowerShell 5.1 validation.
- [x] PowerShell 7.6.6 validation.
- [x] GitHub Pages demonstration.
- [x] Controlled shutdown and recovery validation.
- [ ] Automated testing with Pester.
- [ ] Remote server assessment.
- [ ] Multi-server assessment.
- [ ] Assessment comparison.
- [ ] Additional application-specific collectors.
- [ ] Centralized assessment reporting.

## Contributing

Contributions are welcome.

If you encounter an issue, have a suggestion, or want to contribute an improvement, feel free to open an issue or submit a pull request.

[Report an Issue](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/issues)

[Submit a Pull Request](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/pulls)

When reporting an issue, please include:

- Windows Server version.
- PowerShell version.
- Script version.
- Execution parameters.
- Relevant error messages.
- Steps to reproduce the issue.

Remove sensitive infrastructure information before submitting logs or reports.

## Author

**Paulo Costa**

Microsoft Certified Trainer (MCT)

Infrastructure | Windows Server | PowerShell | Cloud Computing

[Website](https://paulocostati.com.br/) |
[GitHub](https://github.com/paulocostatipe) |
[YouTube](https://www.youtube.com/paulocostati)

## License

This project is licensed under the MIT License.

See the [LICENSE](LICENSE) file for more information.

## Disclaimer

This project is provided as-is, without warranty of any kind.

It is an independent community project and is not an official Microsoft product.

The administrator is responsible for reviewing the collected evidence and ensuring that any decommissioning activity follows organizational policies and approved change management procedures.

---

If this project helped you, consider giving it a star on GitHub and sharing it with the IT community.
