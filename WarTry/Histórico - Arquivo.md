---
type: note
tags: [wartry, historico, arquivo]
created: 2026-11-30
updated: 2026-11-30
summary: Entradas antigas do Histórico (23/11 a 25/11/2026), arquivadas para poupar contexto.
---
# Histórico - Arquivo

Entradas antigas. As recentes estão em [[Histórico]].

### 23/11/2026
- Criado o projeto Flutter `wartry`.

### 24/11/2026
- Preparada a compilação para **Android** (Gradle).
- Criado o modelo `Product` e a lista de **8 produtos falsos**.

### 25/11/2026
- Criadas as **3 cores da marca** (ameixa, bege, oliva) e aplicadas ao tema.
- Ecrã **Início**: pesquisa, categorias, grelha de produtos em 2 colunas.
- **Cartão de produto** com coração de favorito e imagem de substituição.
- Barra de baixo com 4 separadores (3 ainda "em breve").
- App compilada para Android.
- Ligado o **Obsidian** como cérebro do projeto (este cofre).
- Teste de exemplo trocado por **4 testes reais** da app — todos passam.
- Novo **ecrã de detalhe do produto** (`product_detail_screen.dart`): abre ao tocar no cartão, escolha de tamanho, favorito sincronizado com o Início. +3 testes (7 no total, todos passam).
- **Ecrã Favoritos** a funcionar (dentro do `home_screen.dart`, com a grelha partilhada `_buildProductGrid`). +2 testes (9 no total, todos passam).
- **Contas de utilizador**: ecrãs Entrar e Criar conta, separador Perfil (convite para entrar / "Olá, Nome" + Terminar sessão). Contas locais por agora, preparadas para Firebase. Corrigida uma linha que saía do ecrã no Entrar. +9 testes (18 no total, todos passam).
