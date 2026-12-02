# Instalação

## 1. Pré-requisitos
- Windows 10/11 e VS Code.
- Git (recomendado; sem Git o instalador baixa as skills TOTVS em zip).
- Conta Claude com acesso ao Claude Code.
- Acesso ao AppServer (DEV/HML) e à URL do Protheus WebApp.

## 2. Instalar
1. Baixe este repositório e descompacte (ex.: `C:\Users\<voce>\ferramentas\protheus-dev-agent`).
2. Dois cliques em `instalar.cmd`. Opcionalmente, pelo terminal, já apontando o projeto:
   ```
   instalar.cmd -Workspace "C:\caminho\do\projeto"
   ```
   O instalador executa 6 etapas:
   | Etapa | O que faz |
   |---|---|
   | 1 | Instala/confere as extensões `anthropic.claude-code`, `TOTVS.tds-vscode`, `thimo.integrated-browser-mcp` |
   | 2 | Confere o CLI `claude` (opcional) |
   | 3 | Clona/atualiza `totvs/engpro-advpl-tlpp-skills` e copia as skills para `~\.claude\skills` |
   | 4 | Instala a skill `protheus-ciclo-dev` em `~\.claude\skills` |
   | 5 | Copia `login-clip.ps1` e `criar-credencial.ps1` para `~\.protheus` e oferece criar a credencial |
   | 6 | Copia `CLAUDE.md` e `protheus-dev.json` para o workspace (se informado) e confere o MCP do navegador |
3. **Reinicie o VS Code.**

Para atualizar: baixe a versão nova e rode o `instalar.cmd` de novo (credenciais existentes são mantidas).

## 3. Claude Code CLI (opcional)
A extensão do VS Code basta. O CLI ajuda a conferir o MCP (`claude mcp list`). Instalação no PowerShell:
```
irm https://claude.ai/install.ps1 | iex
```
(ou `npm install -g @anthropic-ai/claude-code`).

## 4. Servidor de compilação (TDS)
No VS Code, na aba TOTVS, cadastre o servidor (AppServer DEV) e conecte uma vez. O nome cadastrado vai em `servidorTDS` no `protheus-dev.json`. A skill oficial `advpl-tlpp-compile` cuida da compilação; a senha do TDS é digitada por você na conexão.

## 5. Credencial do WebApp
Dois cliques em `criar-credencial.cmd`:
- **Perfil**: um nome curto (ex.: `cliente-dev`, `camisc-admin`). Você pode ter vários.
- **Usuário** e **senha** do Protheus (a senha não aparece enquanto digita).

Gera `~\.protheus\<perfil>.cred.xml`, criptografado com DPAPI. Não funciona em outra máquina ou usuário: cada pessoa cria a sua.

Recomendações:
- Desligue o histórico da área de transferência do Windows (**Win+V** → desativar), para a senha não ficar guardada.
- Prefira usuário de DEV/HML com o mínimo de acesso necessário.

## 6. Configurar o projeto
Na raiz do projeto:
- `CLAUDE.md` (de `templates/`): regras permanentes para o Claude Code.
- `protheus-dev.json`:
  ```json
  {
    "servidorTDS": "NOME_NO_SERVERS_JSON",
    "webappUrl": "https://cliente.protheus.cloudtotvs.com.br:4010/webapp/",
    "programaInicial": "SIGAMDI",
    "ambiente": "NOME_DO_AMBIENTE_DEV",
    "empresa": "01",
    "filial": "01XXX001",
    "perfilCredencial": "cliente-dev",
    "producao": false,
    "pastaEvidencias": "evidencias"
  }
  ```
Se o arquivo não existir, a skill pergunta os dados e cria.

## 7. Conferir
1. `claude mcp list` deve mostrar o MCP do integrated browser.
2. No Claude Code: *"Use a skill protheus-ciclo-dev: faça só o login no WebApp e me mostre o print já logado."*
   Se o Ctrl+V não colar a senha, o Claude para e avisa (veja [Uso → problemas](uso.md#problemas-comuns)).
