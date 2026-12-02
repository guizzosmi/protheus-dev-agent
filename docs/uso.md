# Uso

## Pedindo ao Claude Code
Cite a skill e o modo. Informe sempre **critérios de aceitação** (cenário positivo, negativo e o que deve ficar gravado). Exemplos prontos em [prompts-exemplo.md](prompts-exemplo.md).

| Modo | Exemplo de pedido |
|---|---|
| COMPLETO | "Use a skill protheus-ciclo-dev, modo COMPLETO. Requisito: …; critérios: …" |
| COMPILAR | "Compile o src/XXX.prw (modo COMPILAR)." |
| COMPILAR+TESTAR | "Ajustei o src/XXX.prw. Compile e teste: 1)… 2)…" |
| TESTAR | "Modo TESTAR: valide a rotina MATA410 com os cenários… Não altere o fonte." |
| DOCUMENTAR | "Modo DOCUMENTAR: gere o relatório da pasta evidencias/…" |

## O que o Claude faz em cada ciclo
1. Descobre o servidor e o ambiente do TDS (`protheus-server.ps1 -Atual`), confirma com você e lê empresa/filial do `protheus-dev.json` (se houver).
2. Codifica seguindo os padrões do projeto; consulta o dicionário quando precisa.
3. Converte para CP1252 e compila no servidor do TDS; corrige erros de compilação.
4. Abre o WebApp no navegador integrado, faz login com o usuário **padrão** do servidor — ou com o usuário que você citar no pedido — (senha via Ctrl+V) e seleciona ambiente/filial.
5. Executa cada critério (positivo e negativo), tirando prints de cada passo.
6. Falhou? Lê o Help/erro, console e logs, corrige, recompila e repete os mesmos cenários (máx. 5 ciclos sem progresso; depois para com relatório de bloqueio).
7. Documenta.

## Resultado (evidências)
```
evidencias/<rotina>_<AAAAMMDD>/
  01_login.png, 02_rotina_aberta.png, 03_cenario1_preenchido.png, ...
  fonte final + diff
  compilacao.log
  RELATORIO.md   (objetivo, solução técnica, histórico do ciclo, roteiro com prints OK/NOK, dados gravados, pendências)
```
Status final: **APROVADO**, **REPROVADO** ou **BLOQUEADO**.

## Regras que a skill segue
- Só no servidor/ambiente confirmado; servidor marcado como produção → apenas consulta, e confirma cada gravação.
- Não altera cadastros, parâmetros (SX6), dicionário, TES, usuários/acessos fora dos dados de teste sem perguntar.
- Não aprova telas de autorização de administrador nem mexe em registros de outros usuários.
- Não desativa validações nem muda o teste para "passar".
- Credenciais nunca em código, logs, prints ou relatórios.

## Problemas comuns
| Sintoma | O que fazer |
|---|---|
| "sem credencial/URL do WebApp" | Rode `configurar-servidor.cmd` e configure o servidor indicado. |
| "usuario X nao cadastrado" | Rode `configurar-servidor.cmd`, escolha o servidor e use [N] para cadastrar o usuário (ou peça com um dos usuários listados). |
| Usou o servidor/ambiente errado | Conecte o certo no TDS, ou diga "use o servidor X", ou fixe no `protheus-dev.json`. |
| Ctrl+V não cola no campo Senha | O Claude para e avisa. Faça o login manual na sessão e peça para ele continuar. |
| Cliques ou digitação não "pegam" no WebApp | A skill usa `references/operar-webapp.md` e `scripts/webapp-helpers.js` (shadow DOM). Peça para ele reler essas referências. |
| Screenshot trava/expira | Normal no WebApp pesado: ele aguarda, repete e lê o estado via JS. |
| MCP do navegador não aparece | Reinicie o VS Code; `claude mcp list`; reinstale `thimo.integrated-browser-mcp`. |
| Compilação pede senha | Conecte o servidor no TDS e digite a senha você mesmo. |

## Dicas
- Prepare **dados de teste** (cliente, produto, pedido) e informe no pedido.
- Peça a **prova de login** antes de um ciclo longo.
- Para regressão repetitiva, avalie também o **TIR** (skill `tir-test-generator`).
