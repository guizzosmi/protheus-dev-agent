# protheus-dev-agent

Skill para o **Claude Code no VS Code** executar, de forma autônoma, o ciclo de desenvolvimento de customizações **ADVPL/TLPP** no TOTVS Protheus:

> codificar → compilar no AppServer → logar no Protheus WebApp → testar → corrigir → recompilar → retestar → documentar com prints

Também dá para usar **só uma parte** do ciclo: só compilar, compilar e testar, só testar ou só documentar.

## Como funciona

| Camada | Responsável |
|---|---|
| Claude Code (extensão VS Code) | Orquestra, codifica, diagnostica e corrige |
| Skills oficiais TOTVS ([engpro-advpl-tlpp-skills](https://github.com/totvs/engpro-advpl-tlpp-skills)) | Compilação via TDS, dicionário de dados, CP1252, pontos de entrada, MVC… |
| TDS – TOTVS Developer Studio | Compila no AppServer configurado no `servers.json` |
| Integrated Browser MCP | Opera o Protheus WebApp no navegador integrado do VS Code (cliques, digitação, JS, prints) |
| **protheus-ciclo-dev** (esta skill) | Fluxo, modos, login seguro, técnicas para operar o WebApp, evidências e relatório |

## Início rápido

1. **Baixe** este repositório (botão *Code → Download ZIP*, ou `git clone`) e descompacte, por exemplo em `C:\Users\<voce>\ferramentas\protheus-dev-agent`.
2. Dois cliques em **`instalar.cmd`** (instala extensões, skills TOTVS, esta skill e os scripts de credencial; oferece criar sua credencial).
3. **Reinicie o VS Code.**
4. Rode **`configurar-servidor.cmd`** e, para cada servidor do TDS que você vai testar, informe a URL do WebApp e cadastre um ou mais usuários com senha — um deles fica como **padrão** (pode alterar quando quiser).
5. Na raiz do seu projeto, copie `templates/CLAUDE.md` (opcional: `templates/protheus-dev.json` para fixar empresa/filial).
6. Conecte o servidor no TDS, abra o Claude Code e peça, por exemplo:
   > Use a skill protheus-ciclo-dev, modo COMPILAR+TESTAR. Ajustei o src/MT410TOK.prw. Teste: (1) pedido com desconto acima de 10% deve bloquear com mensagem; (2) pedido normal grava.

Detalhes: **[Instalação](docs/instalacao.md)** · **[Uso](docs/uso.md)** · **[Exemplos de pedidos](docs/prompts-exemplo.md)**

## Modos

| Modo | Quando usar | O que faz |
|---|---|---|
| COMPLETO | desenvolver uma rotina nova ou alteração | codifica, compila, testa, corrige em ciclo, documenta |
| COMPILAR | só mandar para o RPO | compila e reporta |
| COMPILAR+TESTAR | você já alterou o fonte | compila, testa, corrige até passar, documenta |
| TESTAR | validar algo já compilado | testa e reporta (não altera o fonte) |
| DOCUMENTAR | gerar o relatório | monta o relatório com as evidências existentes |

## Vários clientes e servidores

A configuração é **por servidor do TDS** (`servers.json`): cada servidor tem sua URL do WebApp, marcação de produção e um ou mais usuários (um é o padrão). O **servidor e o ambiente** usados são os do TDS — o conectado (ou o último conectado) e o ambiente em que você entrou nele. Trocou de cliente no TDS? A skill acompanha.

```
configurar-servidor.cmd   → menu: lista os servidores do TDS, cria/altera URL, produção e usuários (cadastrar, senha, padrão, remover)
```
No cadastro do usuário dá para digitar, reaproveitar a credencial do TDS/CLI do mesmo servidor (`~\.totvsls\cli-cred-<SERVIDOR>.xml`) ou importar de um perfil antigo. Ao cadastrar um novo usuário num servidor que já tem outro, o script pergunta qual será o padrão.

**Logar com outro usuário:** o Claude usa o padrão; para usar outro, diga no prompt — *"teste logando com o usuário djonata"*. Se o usuário não estiver cadastrado, o Claude avisa e lista os que existem.

## Senha: o Claude não vê

A senha do Protheus fica **criptografada pelo Windows (DPAPI)** em `~\.protheus\servidores\<SERVIDOR>__<USUARIO>.cred.xml` (só o seu usuário, na sua máquina, consegue abrir). No login o Claude roda `protheus-server.ps1 -Login`, que coloca a senha na área de transferência; ele cola com **Ctrl+V** no campo e limpa a área de transferência em seguida. A senha não aparece no chat, no histórico, em logs ou prints.

## Estrutura

```
instalar.cmd / instalar.ps1     instalador (dependências + skill + credencial)
configurar-servidor.cmd         cria/altera URL, flag de produção e usuários (com padrão) por servidor do TDS
skill/protheus-ciclo-dev/
  SKILL.md                      fluxo, modos, regras
  references/operar-webapp.md   técnicas para operar o WebApp (shadow DOM, grids, F3, esperas)
  references/modelo-relatorio.md
  references/protheus-dev.exemplo.json
  scripts/protheus-server.ps1   servidor/ambiente do TDS, configuração e login sem expor senha
  scripts/webapp-helpers.js     helpers JS injetados no WebApp
templates/CLAUDE.md             instruções de projeto
templates/protheus-dev.json     (opcional) empresa/filial e sobrescritas
docs/                           instalação, uso e exemplos
```

## Requisitos

Windows · VS Code · Git (recomendado) · acesso ao AppServer DEV/HML e ao Protheus WebApp · conta Claude com Claude Code.

## Avisos

- Use **somente em ambientes de desenvolvimento/homologação**. A skill bloqueia alterações em cadastros, parâmetros, dicionário, TES e acessos sem perguntar, mas a responsabilidade pelo ambiente é de quem usa.
- O Integrated Browser MCP é uma extensão de terceiros; avalie com a política de segurança da sua empresa.
- IA pode errar: revise o código e as evidências antes de publicar em produção.
