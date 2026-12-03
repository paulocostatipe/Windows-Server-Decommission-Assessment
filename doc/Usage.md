# Usage / Utilização

Run locally as administrator / Execute localmente como administrador.

```powershell
powershell.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1 -HistoryDays 30 -OutputPath C:\Assessment -DnsServer dns.example.test -DnsZone example.test -ResolveEndpointNames
```

| Parameter | Default | Purpose / Finalidade |
|---|---|---|
| HistoryDays | 30 | Requested days / Dias solicitados (1–365) |
| OutputPath | C:\Assessment | Report directory / Diretório |
| DnsServer, DnsZone | unset | Optional authorized DNS inventory / Inventário DNS opcional |
| ResolveEndpointNames | off | Optional name resolution / Resolução opcional |
| MaxEvents | 50000 | Limit per event source / Limite por fonte |
| MaxIisRows | 50000 | IIS row limit / Limite de registros IIS |

Review Findings, Coverage and Limitations before interpreting counts. / Revise Achados, Cobertura e Limitações antes de interpretar os números.
