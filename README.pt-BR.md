# Avaliação de Descomissionamento do Windows Server

**v1.1.0-rc1 — pré-lançamento** | [English](README.md)

Ferramenta PowerShell para inventário e coleta de evidências históricas antes da retirada de servidores. CPU baixa e ausência de sessões SMB instantâneas não comprovam ausência de uso.

## Requisitos
- Windows PowerShell 5.1 em sessão elevada.
- Preview validada no Windows Server 2016 Datacenter; reteste da RC e validação em 2019, 2022 e 2025 pendentes.
- Módulos opcionais WebAdministration e DnsServer; consulta DNS exige acesso autorizado.

```powershell
powershell.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1 -HistoryDays 30 -OutputPath C:\Assessment
```
Abra `Assessment.html` na pasta gerada. Alterne idioma e tema no cabeçalho. CSVs de fontes não vazias e Assessment.json preservam os dados originais.

Consulte [uso](docs/Usage.md), [limitações](docs/Limitations.md) e [validação](docs/Validation.md). A ferramenta não autoriza nem executa desligamento. Proteja os relatórios; podem conter dados sensíveis. Licença MIT, sem garantia.
