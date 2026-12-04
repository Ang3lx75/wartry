---
type: project
tags: [wartry, projeto]
created: 2026-11-25
updated: 2026-12-04
status: growing
summary: App Flutter de loja de roupa (Android + site); Firestore, contas, carrinho, encomendas e pagamentos online com Stripe.
---
# Wartry — Visão geral

**O que é:** uma app de loja de roupa feita em **Flutter** (Android e site em https://wartry-115ea.web.app), com textos em português de Portugal.

**Pasta do projeto:** `C:\Users\silva\wartry`

## Estado atual (04/12/2026)
| Parte | Estado |
|---|---|
| Ecrã Início (catálogo) | ✅ Produtos vêm do Firestore (plano B: produtos falsos) |
| Pesquisa por nome | ✅ |
| Filtro por categoria | ✅ (Todos, T-shirts, Hoodies, Calças, Sapatos, Acessórios) |
| Favoritos e carrinho | ✅ Guardados no aparelho e, com sessão, na conta (Firestore) |
| Encomendas | ✅ Checkout com morada; "As minhas encomendas"; cliente cancela enquanto pendente |
| Pagamentos | ✅ Na entrega **ou online** (cartão / MB WAY, Stripe em modo de teste, servidor no Netlify) — [[Pagamentos - Stripe]] |
| Gerir encomendas | ✅ Só administrador: muda o estado (pendente → enviada → entregue) |
| Gerir produtos | ✅ Só administrador: criar, editar (com descrição) e esconder/mostrar peças |
| Ecrã Perfil | ✅ Entrar / Criar conta / Terminar sessão (contas no Firebase) |
| Detalhe do produto | ✅ Imagem, preço, tamanhos, favorito, "Adicionar ao carrinho" |
| Ordenar, animações, ícone e splash | ✅ |
| Imagens dos produtos | ⏳ Mostra um quadrado oliva com ícone de roupa |
| Firebase — contas | ✅ Contas guardadas no Firebase (projeto `wartry-115ea`) — [[Firebase - Configurar]] |
| Firebase — produtos | ✅ Coleção `products` no Firestore — [[Firestore - Produtos]] |
| Firebase — imagens | ⏳ Planeado com **Cloudinary** (o Storage exige o plano Blaze) |

## Ligações
- [[Estrutura do código]]
- [[Paleta de cores]]
- [[Próximos passos]]
- [[Histórico]]
