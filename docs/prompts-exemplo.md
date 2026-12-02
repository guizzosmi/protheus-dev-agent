# Exemplos de pedidos ao Claude Code

## Ciclo completo
Use a skill protheus-ciclo-dev no modo COMPLETO.
Requisito: <o que a rotina deve fazer>.
Fonte: <src/xxx.prw ou "criar novo">. Rotina para testar: <menu / MATA410 etc.>.
Dados de teste: <cliente, produto...>.
Critérios de aceitação:
1. <positivo>
2. <negativo>
3. <dados gravados>
Comece pela prova de login no WebApp e me mostre o print já logado.

## Só compilar
Compile o fonte src/xxx.prw (skill protheus-ciclo-dev, modo COMPILAR) e me mostre o resultado.

## Compilar e testar
Ajustei o src/xxx.prw. Compile e teste no WebApp os critérios abaixo, corrigindo até passar:
1. ...

## Só testar (sem mexer no fonte)
Modo TESTAR: entre no WebApp e valide a rotina <xxx> com os cenários:
1. ...
Se falhar, só me reporte com prints e a correção sugerida.

## Só documentar
Modo DOCUMENTAR: gere o relatório com as evidências da pasta evidencias/<rotina>_<data>.
