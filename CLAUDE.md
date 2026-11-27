# Wartry — instruções para o Claude

## Cérebro do projeto (Obsidian)
O cofre Obsidian em `WarTry/` é a memória do projeto.

- **No início de cada sessão:** lê `WarTry/00 Início.md` e as notas para as quais ele aponta que forem relevantes (sobretudo `Próximos passos.md`).
- **Ao terminar trabalho:** atualiza o cofre:
  - `Histórico.md` — acrescenta o que foi feito, com data (DD/MM/AAAA).
  - `Próximos passos.md` — marca `[x]` o que ficou feito, acrescenta tarefas novas.
  - `Decisões.md` — uma linha por decisão nova, com o porquê.
  - `Wartry - Visão geral.md` e `Estrutura do código.md` — se o estado ou os ficheiros mudarem.
  - Atualiza a propriedade `updated` das notas alteradas.
- Usa wikilinks `[[Nome da nota]]`, frontmatter consistente (`type`, `tags`, `created`, `updated`, `summary`), e escreve em português de Portugal.
- Não movas nem renomeies notas fora do Obsidian (parte os links); só edita conteúdo.

## Projeto
- App Flutter de loja de roupa; usa o pacote `material_ui`.
- Só 3 cores: `AppColors.ameixa`, `AppColors.bege`, `AppColors.oliva` (ver `WarTry/Paleta de cores.md`).
- O utilizador está a aprender: explica em linguagem simples.
