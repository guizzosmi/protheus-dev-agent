# Projeto Protheus – instruções para o Claude Code

- Para desenvolver, compilar, testar no WebApp ou documentar, use a skill `protheus-ciclo-dev`.
- Servidor e ambiente: os do TDS (conectado/último conectado), obtidos com `protheus-server.ps1 -Atual`. Confirme comigo antes de começar.
- `protheus-dev.json` (opcional, raiz do workspace): empresa/filial e sobrescritas de servidor/ambiente.
- Servidor marcado como PRODUÇÃO: só consulta; nada de compilar ou gravar sem meu pedido explícito.
- Compilar sem erro não conclui a tarefa: valide os critérios de aceitação na tela, cenários positivo e negativo.
- Não desative validações nem altere testes para mascarar falhas. Máximo 5 ciclos sem progresso; depois, relatório de bloqueio.
- Credenciais: somente via `protheus-server.ps1 -Login` (Ctrl+V); usuário padrão do servidor, ou `-Usuario X` quando o pedido citar outro usuário. Nunca exibir, gravar ou registrar senha.
- Não altere cadastros, parâmetros, dicionário, TES ou acessos sem perguntar.
