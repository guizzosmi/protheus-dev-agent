# Instalação

## 1. Pré-requisitos
- Windows 10/11 e VS Code com o **TDS** e os servidores dos clientes já cadastrados (o `servers.json` do TDS é a base da configuração).
- Git (recomendado; sem Git o instalador baixa as skills TOTVS em zip).
- Conta Claude com acesso ao Claude Code.

## 2. Instalar
1. Baixe este repositório e descompacte (ex.: `C:\Users\<voce>\ferramentas\protheus-dev-agent`).
2. Dois cliques em `instalar.cmd` (ou `instalar.cmd -Workspace "C:\caminho\do\projeto"`). Etapas:
   | Etapa | O que faz |
   |---|---|
   | 1 | Instala/confere `anthropic.claude-code`, `TOTVS.tds-vscode`, `thimo.integrated-browser-mcp` |
   | 2 | Confere o CLI `claude` (opcional) |
   | 3 | Clona/atualiza `totvs/engpro-advpl-tlpp-skills` e copia as skills para `~\.claude\skills` |
   | 4 | Instala a skill `protheus-ciclo-dev` |
   | 5 | Copia `protheus-server.ps1` para `~\.protheus`, lista seus servidores do TDS e oferece configurá-los |
   | 6 | Copia `CLAUDE.md`/`protheus-dev.json` para o workspace (se informado) e confere o MCP do navegador |
3. **Reinicie o VS Code.**

Para atualizar: baixe a versão nova e rode `instalar.cmd` de novo (configurações e senhas são mantidas).

## 3. Configurar servidores (URL, usuário e senha do WebApp)
Dois cliques em **`configurar-servidor.cmd`**:
```
*  1  CAMISC_DEV_DEB_NEW   amb.TDS: dev_djonata   WebApp: configurado
   2  CAMISC_PROD_DEB      amb.TDS: camisc_prod   WebApp: -          [PRODUCAO]
   3  FIASUL-DEV-DEB       amb.TDS: dev_djonata   WebApp: sem URL
Numero do servidor (Enter = ultimo conectado):
```
Para o servidor escolhido:
- **URL do WebApp** (ex.: `https://cliente.protheus.cloudtotvs.com.br:4010/webapp/`) — Enter mantém a atual.
- **Programa inicial** (padrão `SIGAMDI`).
- **É produção?** — sugerido "s" quando o nome tem PROD. Em produção a skill só consulta.
- **Usuários do WebApp** — cada servidor pode ter **vários usuários**; um deles é o **padrão**:
  ```
  Usuarios do WebApp em CAMISC_DEV_DEB_NEW:
    1) admin  (padrao)
    2) djonata
    [N] cadastrar outro usuario   [S] alterar senha   [P] trocar o padrao   [R] remover usuario   [Enter] concluir
  ```
  - **[N]** cadastra um usuário: digitar usuário e senha, usar a credencial do TDS/CLI do mesmo servidor (`~\.totvsls\cli-cred-<SERVIDOR>.xml`, se existir) ou importar de perfil antigo. **Sempre que um usuário novo é cadastrado e o servidor fica com mais de um, o script pergunta qual será o padrão** (Enter mantém o atual). O primeiro usuário cadastrado já vira o padrão. **Depois de cada cadastro o script pergunta "Cadastrar outro usuario em <SERVIDOR>? (s/N)"** — inclusive na primeira configuração do servidor, quando ainda não há nenhum usuário.
  - **[S]** troca a senha, **[P]** troca o padrão, **[R]** remove (se era o padrão, pergunta o novo).

Grava em `~\.protheus\servidores\<SERVIDOR>.json` (URL, flags, usuário padrão) e um arquivo por usuário `<SERVIDOR>__<USUARIO>.cred.xml` (usuário/senha criptografados com DPAPI — só seu usuário Windows, nesta máquina, abre). Quem usava a versão anterior (`<SERVIDOR>.cred.xml`) tem a credencial migrada automaticamente e ela vira o padrão. Rode de novo para alterar; `protheus-server.ps1 -Remover -Servidor X -Usuario Y` apaga um usuário e `-Remover -Servidor X` apaga tudo do servidor; `-Padrao -Servidor X -Usuario Y` troca o padrão sem o menu.

Recomendações: desligue o histórico da área de transferência (**Win+V**); prefira usuários de DEV/HML.

## 4. Servidor e ambiente usados
A skill usa o servidor **conectado no TDS** (ou o último conectado) e o **ambiente em que você entrou** nele. Para conferir:
```
powershell -File "%USERPROFILE%\.protheus\protheus-server.ps1" -Atual
```
Para fixar outro servidor/ambiente num projeto, use `servidorTDS`/`ambiente` no `protheus-dev.json`, ou diga ao Claude ("use o servidor X").

## 5. Projeto
Na raiz de cada projeto (ex.: `...\WorkSpaces\Advpl\<cliente>`):
- `CLAUDE.md` (de `templates/`).
- `protheus-dev.json` (opcional) para empresa/filial:
  ```json
  { "empresa": "01", "filial": "01XXX001", "pastaEvidencias": "evidencias" }
  ```

## 6. Conferir
1. `claude mcp list` mostra o MCP do integrated browser.
2. Conecte o servidor no TDS e peça ao Claude: *"Use a skill protheus-ciclo-dev: faça só o login no WebApp e me mostre o print já logado."*
