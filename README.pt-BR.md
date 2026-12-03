# Windows Server Decommission Assessment

![Versão](https://img.shields.io/badge/versão-1.1.0--rc1-blue)
![Licença](https://img.shields.io/badge/licença-MIT-green)
![Windows PowerShell](https://img.shields.io/badge/Windows%20PowerShell-5.1-5391FE?logo=powershell)
![PowerShell](https://img.shields.io/badge/PowerShell-7.6.6-5391FE?logo=powershell)
![Plataforma](https://img.shields.io/badge/plataforma-Windows%20Server-0078D4?logo=windows)
![Manutenção](https://img.shields.io/badge/manutenção-ativa-brightgreen)
![Idiomas](https://img.shields.io/badge/idiomas-EN--US%20%7C%20PT--BR-blue)

**[English](README.md) | Português (Brasil)**

## Visão geral

O Windows Server Decommission Assessment é uma ferramenta gratuita e de código aberto, desenvolvida em PowerShell, com o objetivo de auxiliar os profissionais de infraestrutura na identificação de possíveis dependências, atividades históricas e serviços antes do descomissionamento de um Windows Server.

Um servidor com baixo consumo de CPU, sem sessões SMB ativas e sem arquivos abertos não significa necessariamente que ele deixou de ser utilizado.

A ferramenta realiza a coleta de informações do servidor e de registros históricos, consolidando as evidências em um relatório HTML interativo para auxiliar na análise técnica e na tomada de decisão.

## Demonstração online

Conheça o relatório HTML interativo sem precisar baixar ou executar o script.

[![Demonstração](https://img.shields.io/badge/Demonstração-Acessar%20Dashboard-0078D4?style=for-the-badge)](https://paulocostatipe.github.io/Windows-Server-Decommission-Assessment/demo/)

A demonstração utiliza dados fictícios e permite explorar as funcionalidades do relatório.

## Funcionalidades

- Inventário de hardware e sistema operacional.
- Utilização de CPU e memória.
- Inventário de softwares instalados.
- Funções e recursos do Windows Server.
- Inventário de serviços do Windows.
- Conexões TCP e portas em escuta.
- Endpoints UDP.
- Compartilhamentos, sessões e arquivos abertos via SMB.
- Histórico de acessos SMB através dos eventos do Windows.
- Sites, bindings e application pools do IIS.
- Histórico de requisições HTTP através dos logs do IIS.
- Tarefas agendadas e histórico de execução.
- Inventário de certificados digitais.
- Identificação de registros e aliases DNS.
- Mapeamento de endpoints observados.
- Visualização de atividades históricas.
- Consolidação de achados e cobertura da coleta.
- Relatório HTML interativo.
- Exportação nos formatos CSV e JSON.
- Interface em português e inglês.
- Temas claro e escuro.
- Visualização offline do relatório.
- Sem dependência de bibliotecas externas para geração do relatório.

## Compatibilidade

A ferramenta foi testada e validada nas seguintes versões do Windows Server e do PowerShell.

### Sistemas operacionais

| Sistema operacional | Status |
| --- | --- |
| Windows Server 2016 | ✅ Validado |
| Windows Server 2019 | ✅ Validado |
| Windows Server 2022 | ✅ Validado |
| Windows Server 2025 | ✅ Validado |

### Versões do PowerShell

| Versão | Edição | Status |
| --- | --- | --- |
| Windows PowerShell 5.1 | Desktop | ✅ Validado |
| PowerShell 7.6.6 | Core | ✅ Validado |

Outras versões do PowerShell podem funcionar, porém ainda não foram oficialmente validadas.

As validações dos sistemas operacionais e das versões do PowerShell são apresentadas separadamente e não significam que todas as combinações possíveis foram testadas.

## Requisitos

- Windows Server.
- Windows PowerShell 5.1 ou PowerShell 7.6.6.
- Privilégios administrativos.
- Acesso aos logs de eventos do Windows.
- Espaço em disco suficiente para armazenamento dos relatórios.

### Componentes opcionais

Algumas funcionalidades dependem de componentes adicionais do Windows.

| Componente | Finalidade |
| --- | --- |
| WebAdministration | Inventário e configuração do IIS |
| DnsServer | Identificação de registros DNS |
| Auditoria SMB | Histórico de acessos aos compartilhamentos |
| Logs W3C do IIS | Histórico de requisições HTTP |
| Log operacional do Task Scheduler | Histórico de execução de tarefas agendadas |

A consulta DNS requer acesso autorizado ao servidor DNS e à zona especificada.

A ferramenta não instala automaticamente componentes ausentes e não habilita políticas de auditoria.

## Instalação

Realize o download da ferramenta através do GitHub:

[Baixar ferramenta](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/releases)

Caso prefira, também é possível clonar o repositório:

```bash
git clone https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment.git
```

Acesse o diretório do projeto:

```powershell
Set-Location .\Windows-Server-Decommission-Assessment
```

Após revisar o código e verificar a origem do arquivo, desbloqueie o script, caso necessário:

```powershell
Unblock-File .\Invoke-DecommissionAssessment.ps1
```

## Início rápido

Abra o Windows PowerShell ou PowerShell como administrador.

### Windows PowerShell 5.1

```powershell
powershell.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1
```

### PowerShell 7

```powershell
pwsh.exe -NoProfile -File .\Invoke-DecommissionAssessment.ps1
```

### Assessment com diretório personalizado

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 30 `
    -OutputPath "C:\Assessment"
```

### Assessment com consulta DNS

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 30 `
    -OutputPath "C:\Assessment" `
    -DnsServer "DC01.contoso.local" `
    -DnsZone "contoso.local"
```

### Assessment com período histórico estendido

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 90 `
    -OutputPath "C:\Assessment"
```

### Assessment com resolução de nomes dos endpoints

```powershell
.\Invoke-DecommissionAssessment.ps1 `
    -HistoryDays 30 `
    -OutputPath "C:\Assessment" `
    -ResolveEndpointNames
```

A disponibilidade das informações históricas depende da configuração e da retenção dos logs existentes no servidor.

Solicitar 90 dias de histórico, por exemplo, não significa que o servidor possui registros disponíveis durante todo esse período.

## Parâmetros

| Parâmetro | Descrição |
| --- | --- |
| `HistoryDays` | Quantidade de dias de histórico solicitada para a coleta |
| `OutputPath` | Diretório onde os relatórios serão gerados |
| `DnsServer` | Servidor DNS utilizado na consulta opcional |
| `DnsZone` | Zona DNS que será analisada |
| `MaxEvents` | Quantidade máxima de eventos coletados por fonte aplicável |
| `MaxIisRows` | Quantidade máxima de registros coletados dos logs do IIS |
| `ResolveEndpointNames` | Habilita a tentativa de resolução dos nomes dos endpoints observados |

## Relatório de Assessment

Após a execução do script, será gerado um relatório HTML interativo contendo as informações coletadas.

O relatório pode ser aberto diretamente em um navegador, sem a necessidade de um servidor web ou conexão com a internet.

### Visão geral

Apresenta uma visão consolidada do servidor analisado, incluindo:

- Sistema operacional.
- Domínio.
- Tempo de atividade do servidor (uptime).
- Utilização de CPU.
- Utilização de memória.
- Histórico de eventos SMB.
- Requisições IIS.
- Referências DNS.
- Endpoints observados.
- Achados para investigação.
- Problemas durante a coleta.
- Limitações identificadas.

### Dependências

Apresenta os endpoints observados durante a coleta de informações.

O mapa de endpoints consolida evidências de diferentes fontes, incluindo:

- Conexões TCP.
- Histórico de acessos SMB.
- Histórico de requisições IIS.
- Resolução de nomes dos endpoints, quando disponível.

Os endpoints identificados representam evidências de comunicação ou associação com o servidor, não necessariamente dependências de negócio confirmadas.

### Atividade histórica

Permite visualizar as atividades históricas coletadas através de:

- Eventos de auditoria SMB.
- Logs de requisições IIS.
- Eventos do Agendador de Tarefas.

Essas informações ajudam a identificar aplicações e integrações que podem não estar em execução no momento da análise.

### Achados e cobertura

Apresenta os achados identificados, o status das coletas e as limitações do assessment.

A ferramenta diferencia informações coletadas com sucesso, ausência de evidências, coletas incompletas e fontes indisponíveis.

### Rede

- Endereços IP.
- Conexões TCP.
- Endpoints UDP.
- Portas em escuta.
- Referências DNS.

### Serviços de arquivos

- Compartilhamentos SMB.
- Sessões SMB ativas.
- Arquivos abertos remotamente.
- Histórico de acessos SMB.

### Serviços web

- Sites configurados no IIS.
- Bindings.
- Application pools.
- Histórico de requisições HTTP.

### Automação

- Tarefas agendadas.
- Histórico de execução.
- Informações para investigação das tarefas.

### Inventário

- Informações do sistema operacional.
- Softwares instalados.
- Funções e recursos do Windows Server.
- Serviços do Windows.
- Certificados digitais.

## Interface do relatório

O relatório HTML possui os seguintes recursos:

- Menu lateral interativo.
- Pesquisa de evidências.
- Filtros por status da coleta.
- Tabelas expansíveis.
- Ordenação e paginação.
- Mapa de endpoints observados.
- Gráficos de atividades históricas.
- Suporte à impressão.
- Temas claro e escuro.
- Seleção de idioma.

### Idiomas disponíveis

| Idioma | Status |
| --- | --- |
| Inglês (EN-US) | Disponível |
| Português do Brasil (PT-BR) | Disponível |

O idioma pode ser alterado diretamente no cabeçalho do relatório, sem a necessidade de executar novamente o script.

As informações originais coletadas são preservadas.

### Temas disponíveis

O relatório possui suporte aos seguintes temas:

- Tema claro.
- Tema escuro.

A alteração pode ser realizada diretamente no cabeçalho do relatório.

## Arquivos gerados

Cada execução gera um diretório contendo o relatório e as evidências coletadas.

Exemplo:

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

Os arquivos gerados dependem das funções instaladas no servidor, das fontes disponíveis e das evidências coletadas.

Arquivos CSV podem não ser gerados para fontes que não possuem registros.

| Formato | Finalidade |
| --- | --- |
| HTML | Relatório técnico interativo |
| CSV | Análise, pesquisa e filtragem das informações |
| JSON | Automação e integração com outras ferramentas |

## Cenários de utilização

O Windows Server Decommission Assessment pode auxiliar nos seguintes cenários:

- Descomissionamento de servidores Windows.
- Avaliação de ambientes legados.
- Projetos de migração do Windows Server.
- Modernização de datacenters.
- Consolidação de infraestrutura.
- Investigação de dependências de aplicações.
- Inventário de servidores.
- Planejamento de migração de File Servers.
- Avaliação de aplicações hospedadas no IIS.
- Identificação de tarefas agendadas.
- Preparação de mudanças de infraestrutura.
- Documentação técnica de ambientes.
- Avaliação de riscos operacionais.

## Validação prática

A ferramenta foi avaliada em um ambiente de laboratório composto por:

- Active Directory Domain Services.
- Servidor DNS.
- Windows Server 2016 executando serviços legados.
- Aplicação web hospedada no IIS.
- Compartilhamento de arquivos SMB.
- Automação através de tarefas agendadas.
- Servidor consumidor dos serviços HTTP e SMB.

Durante a análise, foi possível identificar evidências históricas de utilização dos serviços, mesmo em momentos em que o servidor não apresentava sessões SMB ativas ou arquivos abertos.

Após realizar um desligamento controlado do servidor legado, foram identificados os seguintes impactos:

- Erros HTTP 503.
- Timeout nas requisições HTTP.
- Falhas de conectividade SMB.
- Interrupção temporária das integrações.

Após a inicialização do servidor, os serviços HTTP e SMB voltaram a funcionar normalmente.

Esse cenário demonstra que analisar apenas a utilização de recursos ou as conexões existentes em determinado momento não é suficiente para determinar se um servidor pode ser descomissionado com segurança.

## Segurança e privacidade

A ferramenta foi desenvolvida com o objetivo de coletar informações sem modificar as configurações do servidor analisado.

A ferramenta não realiza:

- Desligamento ou reinicialização de servidores.
- Interrupção ou desabilitação de serviços.
- Exclusão de arquivos ou registros DNS.
- Alterações nas regras de firewall.
- Habilitação de políticas de auditoria.
- Instalação de funções ou recursos do Windows.
- Aprovação automática do descomissionamento.
- Envio dos relatórios para serviços externos.

Os relatórios são gerados localmente e podem conter informações sensíveis da infraestrutura, como:

- Endereços IP internos.
- Nomes de servidores.
- Nomes de domínio.
- Contas de usuários.
- Caminhos de arquivos.
- Conexões de rede.
- Informações de aplicações.
- Configurações de tarefas agendadas.
- Informações sobre certificados.

Antes de compartilhar os relatórios publicamente, revise e remova as informações sensíveis do ambiente.

## Limitações

O Windows Server Decommission Assessment é uma ferramenta de coleta e análise de evidências, e não um sistema de aprovação automática de descomissionamento.

É importante considerar os seguintes pontos:

- Baixo consumo de CPU não significa que um servidor deixou de ser utilizado.
- A ausência de conexões ativas não comprova a inexistência de dependências.
- As informações históricas dependem da disponibilidade e retenção dos logs.
- A ausência de políticas de auditoria pode impedir a coleta do histórico SMB.
- A configuração dos logs do IIS pode afetar a coleta das requisições HTTP.
- Registros DNS não comprovam a utilização ativa de uma aplicação.
- Conexões TCP não comprovam automaticamente dependências de negócio.
- Eventos do Agendador de Tarefas não representam necessariamente execuções únicas.
- A resolução de nomes pode apresentar resultados incompletos.
- Aplicações que utilizam protocolos não contemplados pela ferramenta podem não ser identificadas.
- Softwares portáteis ou instalados manualmente podem não aparecer no inventário.
- Processos executados semanalmente ou mensalmente precisam ser considerados.
- A ferramenta não garante a identificação de todas as dependências.

Sempre valide as evidências coletadas com os responsáveis pelas aplicações e pelas equipes de infraestrutura antes de realizar o descomissionamento de um servidor.

## Fluxo recomendado para descomissionamento

1. Identificar o servidor e sua finalidade no ambiente.
2. Realizar o inventário da infraestrutura.
3. Analisar a disponibilidade dos registros históricos.
4. Executar o Windows Server Decommission Assessment.
5. Identificar possíveis dependências.
6. Validar as aplicações e seus responsáveis.
7. Considerar os ciclos de execução das integrações.
8. Validar os procedimentos de backup e recuperação.
9. Definir um plano de reversão.
10. Criar uma solicitação de mudança.
11. Realizar o desligamento controlado durante uma janela de manutenção autorizada.
12. Monitorar o comportamento das aplicações e dos serviços.
13. Restabelecer o servidor caso sejam identificados impactos inesperados.
14. Concluir o descomissionamento após a validação e aprovação formal.

## Documentação

Para conhecer outros conteúdos técnicos relacionados ao Windows Server, PowerShell e administração de infraestrutura, acesse:

[Blog Paulo Costa TI](https://paulocostati.com.br/)

Também é possível conhecer a ferramenta através da demonstração online:

[Demonstração interativa](https://paulocostatipe.github.io/Windows-Server-Decommission-Assessment/demo/)

## Roadmap

### Funcionalidades implementadas

- [x] Inventário do Windows Server.
- [x] Inventário de funções e recursos.
- [x] Inventário de serviços do Windows.
- [x] Inventário de certificados.
- [x] Análise de conexões de rede.
- [x] Histórico de acessos SMB.
- [x] Histórico de requisições IIS.
- [x] Identificação de registros DNS.
- [x] Análise de tarefas agendadas.
- [x] Relatório HTML interativo.
- [x] Exportação CSV e JSON.
- [x] Mapeamento de endpoints observados.
- [x] Visualização de atividades históricas.
- [x] Cobertura e limitações da coleta.
- [x] Temas claro e escuro.
- [x] Interface em português e inglês.
- [x] Demonstração através do GitHub Pages.

### Validações realizadas

- [x] Windows Server 2016.
- [x] Windows Server 2019.
- [x] Windows Server 2022.
- [x] Windows Server 2025.
- [x] Windows PowerShell 5.1.
- [x] PowerShell 7.6.6.
- [x] Teste de desligamento controlado.
- [x] Teste de recuperação dos serviços.

### Melhorias futuras

- [ ] Testes automatizados utilizando Pester.
- [ ] Assessment remoto de servidores.
- [ ] Assessment de múltiplos servidores.
- [ ] Comparação entre assessments.
- [ ] Coletores específicos para outras aplicações.
- [ ] Consolidação centralizada dos relatórios.
- [ ] Publicação da primeira versão estável.

## Contribuindo com o projeto

O Windows Server Decommission Assessment é um projeto gratuito e de código aberto, desenvolvido com o objetivo de auxiliar outros profissionais de infraestrutura.

Contribuições da comunidade são bem-vindas!

Caso encontre algum problema, tenha sugestões de melhorias ou queira contribuir com o desenvolvimento da ferramenta, fique à vontade para abrir uma Issue ou enviar um Pull Request.

- [Reportar um problema](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/issues)
- [Enviar um Pull Request](https://github.com/paulocostatipe/Windows-Server-Decommission-Assessment/pulls)

Ao reportar um problema, procure informar:

- Versão do Windows Server.
- Versão do PowerShell.
- Versão da ferramenta.
- Parâmetros utilizados na execução.
- Mensagens de erro.
- Etapas necessárias para reproduzir o problema.

Não compartilhe senhas, credenciais ou informações sensíveis da sua infraestrutura.

## Sobre o autor

**Paulo Costa**

Microsoft Certified Trainer (MCT)

Infraestrutura de TI | Windows Server | PowerShell | Cloud Computing

- [Blog](https://paulocostati.com.br/)
- [GitHub](https://github.com/paulocostatipe)
- [YouTube](https://www.youtube.com/paulocostati)

## Licença

Este projeto é distribuído sob a licença MIT.

Para mais informações, consulte o arquivo [LICENSE](LICENSE).

## Aviso de responsabilidade

Esta ferramenta é disponibilizada como está, sem garantias de qualquer natureza.

Trata-se de um projeto independente, desenvolvido para a comunidade técnica, e não de um produto oficial da Microsoft.

O administrador é responsável por analisar as evidências coletadas e garantir que qualquer atividade de descomissionamento esteja de acordo com as políticas da organização e os procedimentos de gerenciamento de mudanças.

A ferramenta não autoriza e não realiza automaticamente o desligamento ou descomissionamento de servidores.

---

**A ausência de atividade não significa ausência de dependências.**

Se este projeto ajudou você, considere deixar uma estrela ⭐ no GitHub e compartilhar a ferramenta com outros profissionais de TI.
