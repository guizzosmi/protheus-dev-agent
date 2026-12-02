---
name: protheus-ciclo-dev
description: "Ciclo autônomo de desenvolvimento Protheus no VS Code: codificar ADVPL/TLPP, compilar no AppServer (TDS), logar no Protheus WebApp pelo navegador integrado (integrated-browser-mcp) com senha criptografada, testar a rotina, corrigir, recompilar e retestar até passar, e documentar com prints. Use quando pedirem para desenvolver, compilar, testar, validar no WebApp, 'testar a rotina', 'compilar e testar', 'só testar', 'documentar o teste' ou gerar evidências de uma customização Protheus. Aceita executar só uma parte do ciclo."
license: MIT
metadata:
  domain: Protheus
  version: '1.2.0'
  requires: "TOTVS.tds-vscode, thimo.integrated-browser-mcp, skills TOTVS engpro-advpl-tlpp-skills (advpl-tlpp-compile, data-dictionary-lookup, utf8-to-cp1252-conversion)"
---

# Protheus – ciclo dev → compila → testa → documenta

## 1. Escolha o modo pelo pedido do usuário

| Modo | Quando | Etapas |
|---|---|---|
| COMPLETO | "desenvolve", "implementa", "cria a rotina e testa" | 2 → 3 → 4 → 5 → 6 → 7 |
| COMPILAR | "só compila", "manda pro RPO" | 3 (e reporta) |
| COMPILAR+TESTAR | "compila e testa", "ajustei o fonte, testa" | 3 → 4 → 5 → 6 → 7 |
| TESTAR | "só testa", "valida no sistema", fonte já compilado | 4 → 5 → 7 (se falhar: reporta, NÃO altera fonte sem autorização) |
| DOCUMENTAR | "documenta", "gera o relatório" | 7 com as evidências existentes |

Se o modo não estiver claro, pergunte em uma linha. Se o usuário não informou critérios de aceitação em COMPLETO/COMPILAR+TESTAR/TESTAR, peça-os (ou proponha e confirme) antes de testar.

## 2. Servidor, ambiente e configuração (sempre primeiro)

O servidor e o ambiente vêm do **TDS** (servers.json): o servidor conectado/último conectado e o ambiente usado nele. Descubra com:

`powershell -NoProfile -File "$env:USERPROFILE\.protheus\protheus-server.ps1" -Atual -Workspace "<pasta do workspace>"`

Retorna JSON (sem senha): `servidor`, `ambiente`, `ambientesTDS`, `webappUrl`, `programaInicial`, `usuarioWebApp`, `usuarioPadrao`, `usuarios` (todos os usuários cadastrados no servidor), `credencial`, `producao`, `empresa`, `filial`.
- Confirme com o usuário em uma linha: "Vou usar o servidor X, ambiente Y, usuário Z" — se ele indicar outro servidor, use `-Servidor <nome>`.
- **Usuário do WebApp**: cada servidor pode ter vários usuários cadastrados; um é o **padrão**. Se o pedido do usuário citar um usuário ("logar com o usuário fulano", "entra como fulano", "usuário: fulano"), use esse em `-Usuario <nome>` (no `-Atual` e no `-Login`); se não citar, use o padrão (não passe `-Usuario`). Se o nome citado não estiver em `usuarios`, informe os cadastrados e peça para cadastrar com `configurar-servidor.cmd` > [N] — nunca peça a senha no chat.
- `credencial=false` ou `webappUrl` vazio → peça ao usuário para rodar `configurar-servidor.cmd` e escolher o servidor; espere e rode `-Atual` de novo.
- `producao=true` → só TESTAR em modo leitura/consulta; qualquer gravação exige confirmação explícita a cada vez. Nunca compile em produção sem pedido explícito.
- `protheus-dev.json` na raiz do workspace é OPCIONAL e só sobrescreve: `servidorTDS`, `ambiente`, `empresa`, `filial`, `pastaEvidencias` (padrão `evidencias`). Se empresa/filial não estiverem definidas, pergunte.
- Use o MESMO servidor/ambiente para compilar (skill `advpl-tlpp-compile`) e para testar no WebApp.

## 3. Codificar e compilar

1. Leia o requisito e o código existente. Use `data-dictionary-lookup` para tabelas/campos/índices/parâmetros. Para pontos de entrada use `entry-point-designer`; para MVC `mvc-generator`.
2. Mantenha o padrão do projeto (prefixos, includes, ProtheusDOC). Não remova validações existentes.
3. Converta para CP1252 (`utf8-to-cp1252-conversion`) antes de compilar.
4. Compile com a skill `advpl-tlpp-compile` no servidor `servidorTDS`. Erro de compilação → leia a mensagem, corrija, recompile.
5. Compilar sem erro NÃO conclui a tarefa (exceto no modo COMPILAR).

## 4. Login no Protheus WebApp (navegador integrado)

Use SOMENTE o MCP `integrated-browser-mcp` (navegador integrado do VS Code). Não use Chrome externo.

1. Rode: `powershell -NoProfile -File "$env:USERPROFILE\.protheus\protheus-server.ps1" -Login -Workspace "<pasta>" [-Servidor <nome>] [-Usuario <nome>]`
   Sem `-Usuario` usa o usuário **padrão** do servidor; com `-Usuario` usa o usuário pedido no prompt (etapa 2).
   Retorna `servidor`, `usuario`, `padrao`, `url`, `ambiente`, `programaInicial`, `producao` e coloca a SENHA na área de transferência.
2. Navegue até `url`. Tela de parâmetros iniciais: programa inicial = `programaInicial`, ambiente = `ambiente`; OK.
3. Digite `usuario` no campo Usuário. Clique no campo Senha, pressione **Ctrl+V**, clique em Entrar.
4. Imediatamente: `powershell -NoProfile -File "$env:USERPROFILE\.protheus\protheus-server.ps1" -Clear`
5. Selecione empresa/filial e entre.

Regras da senha: nunca leia a área de transferência, nunca exiba/grave a senha (código, log, print, relatório). Se o script retornar ERRO de credencial/URL ou de usuário não cadastrado, repasse a mensagem (ela lista os usuários cadastrados), peça `configurar-servidor.cmd` e espere. Ao trocar de usuário no meio da sessão, saia do WebApp (logoff) antes de logar com o outro. Se o Ctrl+V não colar, PARE e avise – não tente outra forma de obter a senha. Sessão expirou → repita o login.

## 5. Testar

Antes de operar a tela leia `references/operar-webapp.md` (técnicas obrigatórias: shadow DOM, digitação, grids, consultas F3, esperas). Injete `scripts/webapp-helpers.js` na página pela ferramenta de executar JavaScript do MCP (reinjete após recarregar).

Para cada critério de aceitação, cenário positivo E negativo:
1. Screenshot antes/depois de cada passo relevante, salvo em `<pastaEvidencias>/<rotina>_<AAAAMMDD>/NN_descricao.png`.
2. Leia mensagens/Help via JS (`__help()`), registre e feche.
3. Confira gravação na tela (visualizar o registro) e, se houver acesso SQL somente leitura ao banco DEV, por consulta.
4. Registre OK/NOK por critério.

## 6. Diagnóstico e correção (ciclo)

Falhou → reúna: mensagem/Help exato, console do navegador, `console.log`/`error.log` do AppServer se acessível. Hipótese → corrija o fonte → recompile → repita os MESMOS cenários.
- Máximo 5 ciclos sem progresso. Sem progresso → pare e gere relatório de BLOQUEIO.
- Nunca altere o teste ou desative validação para "passar".
- No modo TESTAR, não altere o fonte: reporte o defeito e a correção sugerida.

## 7. Documentação final

Gere `<pastaEvidencias>/<rotina>_<AAAAMMDD>/RELATORIO.md` seguindo `references/modelo-relatorio.md` (e .docx se a skill `docx` estiver disponível). Inclua fonte final, diff, log de compilação e os prints numerados. Termine informando o caminho do relatório e o status (APROVADO / REPROVADO / BLOQUEADO).

## Restrições (sempre)

- Trabalhe apenas no servidor/ambiente confirmado na etapa 2. O perfil pode ser ADMIN: não altere cadastros, parâmetros (SX6), dicionário, TES, usuários/acessos ou registros fora dos dados de teste sem perguntar.
- Não aprove telas de autorização de administrador, não use funções em filtros que peçam liberação, não mexa em registros de outros usuários.
- Ações destrutivas (excluir, estornar, processar em massa): pergunte antes.
- Credenciais nunca em fontes, prompts, logs, prints ou relatórios.
