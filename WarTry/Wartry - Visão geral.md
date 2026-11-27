---
type: project
tags: [wartry, projeto]
created: 2026-11-25
updated: 2026-11-26
status: growing
summary: App Flutter de loja de roupa; catálogo vem do Firestore, com contas e carrinho.
---
# Wartry — Visão geral

**O que é:** uma app de loja de roupa feita em **Flutter** (Android para já), com textos em português de Portugal.

**Pasta do projeto:** `C:\Users\silva\wartry`

## Estado atual (26/11/2026)
| Parte | Estado |
|---|---|
| Ecrã Início (catálogo) | ✅ Produtos vêm do Firestore (plano B: produtos falsos) |
| Pesquisa por nome | ✅ |
| Filtro por categoria | ✅ (Todos, T-shirts, Hoodies, Calças, Sapatos, Acessórios) |
| Botão de favorito (coração) | ✅ Liga/desliga, mas só em memória |
| Ecrã Favoritos | ✅ Grelha, contador, mensagem quando vazio (perde-se ao fechar a app) |
| Ecrã Carrinho | ✅ Quantidades, total, contador no saco (perde-se ao fechar; pagamento ainda não) |
| Ecrã Perfil | ✅ Entrar / Criar conta / Terminar sessão (contas no Firebase) |
| Detalhe do produto | ✅ Imagem, preço, tamanhos, favorito, botão do carrinho (só mensagem) |
| Imagens dos produtos | ⏳ Mostra um quadrado oliva com ícone de roupa |
| Firebase — contas | ✅ Contas guardadas no Firebase (projeto `wartry-115ea`) — [[Firebase - Configurar]] |
| Firebase — produtos | ✅ Coleção `products` no Firestore — [[Firestore - Produtos]] |
| Firebase — imagens | ⏳ Planeado (Storage) |

## Ligações
- [[Estrutura do código]]
- [[Paleta de cores]]
- [[Próximos passos]]
- [[Histórico]]
