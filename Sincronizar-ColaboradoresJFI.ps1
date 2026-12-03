# Sincroniza colaboradores ativos com o grupo Microsoft 365 JFI Silvicultura.
# Requer login interativo e confirmacao antes de alterar os membros.

$GroupMail = 'jfi@jfi.com.br'
$AllowedDomainSuffix = '@jfi.com.br'
$RemoveInactiveUsers = $true
$IgnoredUpns = @(
    'suporte@jfi.com.br',
    'keepit.backup@jfi.com.br'
)

$ErrorActionPreference = 'Stop'
$connected = $false
$transcriptStarted = $false
$exitCode = 0

try {
    $logDirectory = Join-Path $PSScriptRoot 'Logs'
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    $logFile = Join-Path $logDirectory ("Sincronizacao-{0}-{1}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'), $PID)
    Start-Transcript -Path $logFile | Out-Null
    $transcriptStarted = $true

    Import-Module Microsoft.Graph.Users -ErrorAction Stop
    Import-Module Microsoft.Graph.Groups -ErrorAction Stop
    Write-Host 'Entre com sua conta corporativa na janela de autenticacao do Microsoft Graph.'
    Connect-MgGraph -Scopes 'User.Read.All','GroupMember.ReadWrite.All' `
        -ContextScope Process -NoWelcome -ErrorAction Stop | Out-Null
    $connected = $true
    $contexto = Get-MgContext
    Write-Host "Conta conectada: $($contexto.Account)"

    $grupos = @(Get-MgGroup -Filter "mail eq '$GroupMail'" -ErrorAction Stop)
    if ($grupos.Count -eq 0) { throw "Grupo com e-mail '$GroupMail' nao encontrado." }
    if ($grupos.Count -gt 1) { throw "Mais de um grupo encontrado para '$GroupMail'." }
    $grupo = $grupos[0]

    $ativos = @(Get-MgUser -All -Filter 'accountEnabled eq true' `
        -Property Id,DisplayName,UserPrincipalName,AccountEnabled,UserType -ErrorAction Stop)
    $colaboradoresAtivos = @($ativos | Where-Object {
        $_.UserType -eq 'Member' -and
        $_.UserPrincipalName -like "*$AllowedDomainSuffix" -and
        $_.UserPrincipalName -notin $IgnoredUpns
    })

    $membrosAtuais = @(Get-MgGroupMember -GroupId $grupo.Id -All -ErrorAction Stop)
    $setAtuais = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($m in $membrosAtuais) {
        if ($m.Id) { [void]$setAtuais.Add($m.Id) }
    }
    $setEsperados = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($u in $colaboradoresAtivos) {
        if ($u.Id) { [void]$setEsperados.Add($u.Id) }
    }

    $paraAdicionar = @($colaboradoresAtivos | Where-Object { -not $setAtuais.Contains($_.Id) })
    $paraRemover = @()
    if ($RemoveInactiveUsers) {
        $paraRemover = @($setAtuais | Where-Object { -not $setEsperados.Contains($_) })
    }
    Write-Host "Grupo: $($grupo.DisplayName) <$GroupMail>"
    Write-Host "Ativos filtrados: $($colaboradoresAtivos.Count) | A adicionar: $($paraAdicionar.Count) | A remover: $($paraRemover.Count)"
    if ($RemoveInactiveUsers) {
        Write-Warning 'Remocao ativada: TODOS os membros fora do filtro serao removidos, inclusive convidados e contas ignoradas.'
    }
    $confirmacao = Read-Host 'Digite SIM para executar as alteracoes ou qualquer outra resposta para cancelar'
    if ($confirmacao -ine 'SIM') {
        Write-Output 'Operacao cancelada pelo usuario. Nenhuma alteracao foi feita.'
        return
    }

    $adicionadosCount = 0
    $removidosCount = 0
    $errosCount = 0

    foreach ($user in $paraAdicionar) {
        try {
            New-MgGroupMember -GroupId $grupo.Id -DirectoryObjectId $user.Id -ErrorAction Stop
            [void]$setAtuais.Add($user.Id)
            $adicionadosCount++
            Write-Output "[ADICIONADO] $($user.DisplayName) <$($user.UserPrincipalName)>"
        }
        catch {
            $errosCount++
            Write-Warning "[ERRO AO ADICIONAR] $($user.UserPrincipalName): $($_.Exception.Message)"
        }
    }

    # ATENCAO: com $true, remove TODOS os membros fora do filtro, inclusive
    # convidados e contas ignoradas. Revise o README antes de alterar.
    if ($RemoveInactiveUsers) {
        foreach ($memberId in $paraRemover) {
            try {
                Remove-MgGroupMemberByRef -GroupId $grupo.Id -DirectoryObjectId $memberId -ErrorAction Stop
                $removidosCount++
                Write-Output "[REMOVIDO] DirectoryObjectId: $memberId"
            }
            catch {
                $errosCount++
                Write-Warning "[ERRO AO REMOVER] $memberId : $($_.Exception.Message)"
            }
        }
    }

    Write-Output "Resumo -> Grupo: $($grupo.DisplayName) | Ativos filtrados: $($colaboradoresAtivos.Count) | Adicionados: $adicionadosCount | Removidos: $removidosCount | Erros: $errosCount"
    if ($errosCount -gt 0) { $exitCode = 1 }
}
catch {
    Write-Error -Message "Falha na sincronizacao: $($_.Exception.Message)" -ErrorAction Continue
    $exitCode = 1
}
finally {
    if ($connected) {
        try { Disconnect-MgGraph -ErrorAction Stop | Out-Null }
        catch { Write-Warning "Falha ao desconectar do Microsoft Graph: $($_.Exception.Message)" }
    }
    if ($transcriptStarted) { Stop-Transcript | Out-Null }
}
exit $exitCode
