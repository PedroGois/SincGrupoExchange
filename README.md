# Sincronização de colaboradores — JFI Silvicultura

## Objetivo

Adicionar ao grupo Microsoft 365 localizado pelo e-mail `jfi@jfi.com.br` as contas que atendem a todos os critérios:

- conta habilitada no Microsoft Entra ID (`accountEnabled` igual a `true`);
- tipo de usuário `Member`;
- UPN terminado em `@jfi.com.br`;
- UPN diferente de `suporte@jfi.com.br` e `keepit.backup@jfi.com.br`.

A comparação usa o UPN, não o endereço de e-mail alternativo. As contas ignoradas são excluídas da lista de adição, mas não são automaticamente removidas se já forem integrantes.

A sincronização adiciona os membros ausentes. **A remoção está desativada** (`$RemoveInactiveUsers = $false`). Se a opção for ativada, o script remove do grupo todos os membros fora do filtro — não apenas usuários desativados, mas também convidados, contas técnicas ignoradas e quaisquer outros membros não elegíveis. Revise o impacto e obtenha autorização antes de alterar essa configuração.

## Arquivos

- `Sincronizar-ColaboradoresJFI.ps1`: script PowerShell.
- `README.md`: esta documentação.
- `Logs/`: criada automaticamente na primeira execução; contém os registros por execução. Restrinja o acesso, pois os registros podem conter nomes, UPNs, IDs e mensagens de erro.

## Como funciona o acesso

O script usa autenticação **delegada interativa** do Microsoft Graph PowerShell. Não é necessário preencher Tenant ID, Client ID ou thumbprint de certificado no script.

1. Na execução, entre com sua conta corporativa na janela de autenticação da Microsoft, caso seja solicitado. Dependendo da sessão e das políticas da empresa, o login pode ser automático ou pedir autenticação multifator.
2. O script consulta o grupo e os usuários e mostra na janela PowerShell a conta conectada, o grupo e a quantidade de membros a adicionar ou remover.
3. Digite `SIM` e pressione Enter para autorizar as alterações. Qualquer outra resposta cancela sem alterar o grupo. Mesmo que o login seja automático, esta confirmação é necessária em cada execução.

O acesso usa as permissões delegadas `User.Read.All` e `GroupMember.ReadWrite.All`. Pode ser necessário consentimento de um administrador do Microsoft Entra ID para o aplicativo Microsoft Graph PowerShell. A conta que entrar também precisa ter permissão para ler os usuários e alterar os membros do grupo, conforme as políticas da organização. Não registre senhas, códigos, tokens ou outros segredos neste projeto.

## Pré-requisitos

1. Computador ligado, com acesso à internet, na sessão interativa de `DESKTOP-JSTK1O6\suporte.ti`.
2. Windows PowerShell 5.1 e módulos `Microsoft.Graph.Users`, `Microsoft.Graph.Groups` e suas dependências instalados e disponíveis à conta que executa a tarefa. Esses módulos foram encontrados nesta máquina no momento da preparação; confirme sua disponibilidade ao mudar de conta ou máquina.
3. Grupo Microsoft 365 com associação atribuída, editável via Microsoft Graph. Grupos de associação dinâmica não aceitam ajuste manual de membros.
4. Conta corporativa autorizada, com as permissões e consentimentos delegados descritos acima.

## Teste manual

**Este teste pode alterar o grupo de produção.** Confirme primeiro o grupo, os filtros e a autorização. Execute sob a mesma conta Windows da tarefa:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Users\pedro.gois\JFI Silvicultura Ltda\Koalipto - Suporte de TI🌲💻 - Ti\Pedro\PROJETOS\SINCRONIZACAO COLABORADORES JFI\Sincronizar-ColaboradoresJFI.ps1"
$LASTEXITCODE
```

Após o login, confira a conta, o grupo e as quantidades. Digite `SIM` para aplicar ou outra resposta para cancelar. Consulte o arquivo mais recente em `Logs/`. Código `0` indica conclusão sem erros detectados ou cancelamento pelo usuário; código `1` indica falha geral ou erro em pelo menos uma alteração de membro. O log distingue cancelamento de alterações efetivas. Ao identificar falhas parciais, revise os registros antes de executar novamente.

## Agendamento no Windows

A tarefa **JFI - Sincronizar colaboradores ativos** está registrada na biblioteca do Agendador para toda segunda-feira às 08:00, no fuso horário local do Windows. Na máquina verificada, o fuso configurado era `E. South America Standard Time`.

A tarefa permanece **desativada**, conforme a escolha anterior. Está vinculada à conta Windows `DESKTOP-JSTK1O6\suporte.ti` e executa **somente enquanto essa conta estiver conectada**. O computador precisa estar ligado e disponível; desligamento, suspensão ou sessão desconectada podem impedir a execução. As configurações padrão de energia do Agendador também podem impedir sua execução em bateria.

Com a tarefa habilitada e a sessão aberta, a janela PowerShell será iniciada no horário agendado. É necessário interagir com a autenticação quando solicitada e digitar `SIM` na janela PowerShell para aplicar alterações. Portanto, esta solução **não é automática sem supervisão**. Se ninguém confirmar, o script ficará aguardando, sujeito ao limite de execução da tarefa, e não aplicará as alterações.

A ação registrada executa `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` com os argumentos:

```text
-NoProfile -ExecutionPolicy Bypass -File "C:\Users\pedro.gois\JFI Silvicultura Ltda\Koalipto - Suporte de TI🌲💻 - Ti\Pedro\PROJETOS\SINCRONIZACAO COLABORADORES JFI\Sincronizar-ColaboradoresJFI.ps1"
```

### Antes de habilitar

1. Confirme as permissões delegadas e, quando necessário, o consentimento administrativo para o Microsoft Graph PowerShell.
2. Revise os filtros e confirme a autorização para alterar o grupo.
3. Se desejar, faça o teste manual acima; digitar `SIM` pode alterar o grupo de produção. Confira a conta, o grupo e as quantidades antes de confirmar.
4. Abra o **Agendador de Tarefas** > **Biblioteca do Agendador de Tarefas**, localize `JFI - Sincronizar colaboradores ativos` e escolha **Habilitar**.
5. Confira o próximo horário, o último resultado e os registros em `Logs/`.

## Referências Microsoft

- [Autenticação no Microsoft Graph PowerShell](https://learn.microsoft.com/en-us/powershell/microsoftgraph/authentication-commands?view=graph-powershell-1.0)
- [Adicionar membros a grupos pelo Microsoft Graph](https://learn.microsoft.com/en-us/graph/api/group-post-members?view=graph-rest-1.0)

