# Como operar o Protheus WebApp (lições aprendidas)

## Localizar elementos
- O WebApp usa web components com **shadow DOM**: `document.querySelector` não enxerga os campos. Use os helpers de `scripts/webapp-helpers.js` (busca recursiva em `shadowRoot`) e clique por **coordenada** com a ferramenta de clique do MCP.
- `__btn(/texto/)` → posição de botões/itens de menu por texto. `__fld(x,y)` → foca e seleciona o input naquela posição. `__col('Cabeçalho')` → x da coluna do grid. `__ry('valor')` → y da linha do grid que contém o valor. `__help()` → lê diálogo de Help. `__sel()` → linha selecionada no browse.

## Digitação
- Antes de digitar: `__fld(x,y)` (foca + `setSelectionRange`) → tecla Delete → digitar. Ctrl+A e triplo clique não são confiáveis (Ctrl+A pode digitar "a").
- Depois de digitar: Tab para disparar validação/gatilho.
- Campos de tamanho fixo: o excedente "transborda" para o próximo campo. Confira o valor via JS.
- Em diálogos com 2 campos seguidos (ex.: faixa de/até), preencha um por vez com `__fld` + Delete + digitar; digitar em sequência embaralha os valores.

## Grids (itens)
- Duplo clique na célula → digitar → Enter → aguardar 2–3 s → Esc.
- As colunas mudam de posição quando o grid rola: localize SEMPRE pelo cabeçalho (`__col`) antes de editar.
- Nova linha: clique numa célula da última linha e seta para baixo.
- Gatilhos podem sobrescrever valores (ex.: incluir item novo zera preço dos anteriores, tabela de preço substitui valor digitado). Releia o grid inteiro antes de salvar e corrija.
- Preço unitário aceita no máximo 4 casas decimais.

## Consulta padrão (F3 / lupa)
- Pode abrir com filtro aplicado: clique em "Remover" antes de pesquisar.
- Campo de pesquisa: `__fld` + Delete + digitar; clique na lupa de pesquisa **duas vezes**.
- Selecione a linha e confirme em OK (ou duplo clique). "Visualizar" é lento e às vezes abre depois — aguarde antes de outro clique.

## Menus, abas e tempos
- Abrir rotina: 10–15 s; salvar: 6–8 s; gatilho: 2–3 s.
- Só clique num item de menu depois de confirmar que o menu abriu (screenshot ou `__btn`). Clique no vazio pode cair em outra opção.
- Rotinas abrem em abas; fechar pede confirmação "Sim".
- Telas de inclusão podem pedir a filial (diálogo "Filiais"): confirme a correta.
- Após Salvar, a tela já abre um novo formulário em branco: Cancelar e conferir o registro no browse.

## Mensagens
- Help: blocos "Help:", "Problema:", "Solução:". Leia com `__help()`, registre e feche em "Fechar".
- Confirmações TOTVS ("Tem certeza...?"): leia antes de responder; o "Sair" do cabeçalho fecha a sessão inteira.

## Screenshots
- Se o screenshot travar/expirar, aguarde e repita; enquanto isso leia o estado via JS (textos, valores, `__sel()`).
- Nunca capture a tela com a senha visível.
