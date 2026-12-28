# FELIX — System Operations Environment

**FELIX** é uma central de diagnóstico, manutenção, reparação e instalação de ferramentas para computadores Windows. Foi criada para técnicos de suporte e infraestrutura que precisam investigar problemas, executar correções com rapidez e entender o resultado de cada operação sem decorar dezenas de comandos.

A proposta é reunir, em um único terminal PowerShell, recursos que normalmente ficam espalhados entre comandos do Windows e utilitários de manutenção: saúde do hardware, análise de discos, conectividade, integridade do sistema, serviços, impressoras, segurança e instalação de ferramentas úteis.

## Identidade do terminal

A abertura do FELIX usa a mascote original enviada pelo autor, decodificada dos caracteres Braille para pixels e renderizada com blocos Unicode vermelho/preto para evitar os quadrados causados por fontes sem glifos Braille. Abaixo do título, uma faixa Matrix Rain animada aguarda qualquer tecla no ConsoleHost interativo. O menu mantém a identidade preta e vermelha e os efeitos de operação são usados apenas quando uma tarefa demora.

## Para que serve

O FELIX ajuda o técnico a:

- **Inspecionar o computador:** coletar informações de Windows, processador, memória, armazenamento, discos físicos, dispositivos, firewall e Microsoft Defender.
- **Identificar problemas:** apontar alertas de espaço em disco, pressão de memória, falhas de dispositivos, reinicialização pendente e eventos críticos recentes.
- **Consultar a saúde dos discos:** usar as informações que o Windows disponibiliza e, quando instalado, o `smartctl` do smartmontools para obter dados SMART adicionais de discos compatíveis.
- **Executar correções rápidas:** por exemplo, limpar o cache DNS, limpar arquivos temporários antigos do perfil, reiniciar o Spooler, verificar arquivos do Windows com SFC/DISM e executar verificações do Defender.
- **Instalar ou abrir ferramentas de suporte:** consultar o catálogo de utilitários e, para pacotes com identificador configurado, iniciar a instalação pelo WinGet após confirmação.
- **Registrar os resultados:** salvar logs e relatórios locais para facilitar a análise posterior.

O FELIX não promete “deixar qualquer computador perfeito” com um clique. Ele diferencia problemas que podem ser corrigidos por software de limitações ou falhas físicas que exigem avaliação do técnico, troca de componente ou escalonamento.

## Como funciona

O uso foi pensado para ser direto:

1. O técnico escolhe uma ferramenta ou diagnóstico.
2. O FELIX consulta o estado real do computador.
3. Quando existe uma correção automática compatível, apresenta a ação e seu impacto.
4. O técnico confirma ou cancela.
5. O FELIX executa a operação e informa o resultado. Quando possível, realiza uma verificação posterior.

Operações demoradas, como SFC e DISM, apresentam uma indicação visual de manutenção. A interface não deve inventar porcentagens nem declarar um reparo concluído apenas porque o processo iniciou.

## Principais áreas desta versão

### System Health

Painel com versão do Windows, tempo desde a inicialização, CPU, memória, volumes, discos físicos, erros de dispositivos, estado reportado do Defender, perfis do Firewall e indicação de reinicialização pendente. Temperatura, desgaste e dados SMART dependem do controlador e das ferramentas disponíveis. Quando não há dados, o FELIX mostra **N/D** em vez de estimar valores.

### Full System Scan

Executa uma varredura de leitura dos indicadores disponíveis de hardware, armazenamento, Windows, dispositivos, segurança e eventos recentes. Os resultados são classificados por estado e salvos em relatório JSON. A varredura não altera automaticamente as configurações do computador.

### Quick Fix

Reúne correções frequentes em um fluxo simples: **selecionar → confirmar → executar → conferir**. Nesta versão há ações para cache DNS, temporários antigos do usuário, Spooler, SFC, DISM, atualização de assinaturas do Defender e verificação rápida do Defender. Algumas operações exigem PowerShell elevado.

### Available Tools

Catálogo de ferramentas úteis, com finalidade, site oficial e informação de licença. O FELIX pode abrir a página oficial de download ou consultar/iniciar o pacote via WinGet quando há um ID exato configurado. Exemplos disponíveis no catálogo: CrystalDiskInfo, smartmontools, HopToDesk, Driver Booster, Microsoft Sysinternals, BleachBit, HWiNFO, WizTree, 7-Zip, VLC e Notepad++.

### Diagnósticos por categoria

A versão também preserva procedimentos de rede, impressoras, desempenho, Windows, hardware, VPN/servidores, contas/permissões e segurança. **A presença de um item no catálogo não significa que ele tenha reparo automático:** cada procedimento deve ser identificado como executável, diagnóstico, orientação ou indisponível conforme a implementação real.

## Requisitos

- Windows 10 ou Windows 11.
- Windows PowerShell 5.1 ou PowerShell 7 no Windows.
- Terminal interativo para menus e animações.
- Privilégios de Administrador para determinadas correções.
- WinGet opcional para instalar os pacotes integrados.
- `smartctl` opcional, instalado pelo smartmontools, para ampliar a leitura SMART.

## Como executar

### Execução local

Baixe o script, revise o conteúdo e execute:

```powershell
.\Felix.ps1
```

### Execução pelo GitHub

Depois de publicar `Felix.ps1` na raiz da branch `main`, o comando é:

```powershell
irm https://raw.githubusercontent.com/LucasReisD/N1-Toolkit/refs/heads/main/Felix.ps1 | iex
```

**Segurança:** `irm | iex` baixa e executa imediatamente o conteúdo remoto. Em ambiente corporativo, prefira baixar o arquivo, revisar o código, validar seu SHA-256 ou assinatura por um canal independente e só então executá-lo. Não altere políticas de execução nem contorne controles do Windows para facilitar a execução.

## Ferramentas externas e licenças

O FELIX não redistribui silenciosamente instaladores de terceiros. Os links do catálogo apontam para páginas dos fornecedores; quando há instalação pelo WinGet, o identificador do pacote é consultado antes de iniciar a instalação. Sempre confira a licença e as políticas da organização.

- **CrystalDiskInfo:** utilitário de saúde de HDD/SSD e SMART; consulte a licença e a página oficial do projeto.
- **smartmontools:** fornece `smartctl` para leitura SMART em dispositivos e controladores compatíveis; requer privilégios adequados em alguns equipamentos.
- **HopToDesk:** o fornecedor informa uso pessoal e empresarial gratuito; confira os termos atuais e obtenha autorização antes de iniciar uma sessão remota.
- **Driver Booster:** produto proprietário. Verifique EULA e licença comercial; priorize drivers do fabricante do equipamento/componente e Windows Update.
- **HWiNFO 64/ARM64:** uso comercial requer licença Pro.
- **WizTree:** uso comercial requer licença/supporter code conforme os termos do fornecedor.
- **Microsoft Sysinternals:** baixe da Microsoft e siga os termos aplicáveis.
- **BleachBit, 7-Zip, VLC e Notepad++:** consulte as licenças oficiais e a política de software da empresa.

Veja `THIRD-PARTY-NOTICES.md` e `licenses/` antes de distribuir ou adaptar componentes.

## Arquivos e relatórios

- Logs: `%LOCALAPPDATA%\FELIX\logs`
- Relatórios: `%LOCALAPPDATA%\FELIX\reports`

Revise os relatórios antes de compartilhá-los. Não inclua senhas, tokens, chaves de recuperação BitLocker ou dados pessoais desnecessários.

## Limitações conhecidas desta versão

- Os indicadores SMART avançados dependem de `smartctl`, do controlador, do driver e das permissões; nem todo dispositivo expõe todos os atributos.
- A leitura de CPU, sensores e temperatura pode variar conforme o hardware e a interface disponível.
- Algumas ferramentas externas exigem licença comercial, instalação separada ou download manual.
- O módulo Linux/Ubuntu ainda não está implementado nesta versão Windows.
- Nem todos os procedimentos cadastrados possuem correção automatizada.
- Esta entrega recebeu revisão estática, mas **não foi executada em um computador Windows nesta sessão**. Teste primeiro em uma máquina de laboratório antes de utilizar em estações de colaboradores.

## Versão

**1.5.1** — System Health, Full System Scan, Quick Fix, Available Tools e leitura SMART adicional opcional via smartmontools.
