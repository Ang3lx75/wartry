---
type: guide
tags: [wartry, firebase, firestore]
created: 2026-11-26
updated: 2026-12-04
summary: Como criar a base de dados Firestore e pôr lá os produtos da loja.
---
# Firestore - Produtos

Os produtos da loja vivem na coleção **`products`** do Firestore (projeto `wartry-115ea`).

## 1. Criar a base de dados (só uma vez)
1. Abre a [consola do Firebase](https://console.firebase.google.com) → projeto **wartry-115ea**.
2. Menu **Build → Firestore Database → Criar base de dados**.
3. Escolhe **modo de teste** (deixa ler e escrever durante uns dias).
4. Região: **Europa (eur3)**.

## 2. Encher os produtos
1. Abre a app em **modo debug** (`flutter run`) uma vez.
2. A app vê que a coleção está vazia e escreve lá os 8 produtos falsos.
3. Na consola deve aparecer a coleção `products` com 8 documentos.

## 3. Apertar as regras (depois do passo 2)
Em **Firestore → Regras**, cola isto e publica:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /products/{id} { allow read: if true; allow write: if false; }
  }
}
```

> ⚠️ Com estas regras a app já não consegue escrever produtos sozinha (o enchimento em debug deixa de funcionar). Produtos novos passam a ser criados à mão na consola.

### 3b. Regras completas (favoritos, carrinho e encomendas)
O ficheiro `firestore.rules` na raiz do projeto tem a versão completa. Cola-se na consola (Firestore → Regras) quando o código passar a guardar estes dados na nuvem:
- `products` — leitura livre, escrita bloqueada.
- `users/{uid}/...` (ex.: `favorites`, `cart`) — só o dono (a conta com sessão iniciada) lê e escreve.
- `orders/{id}` com campo `userId` — o dono cria (com o próprio uid, `status: pendente`) e lê as suas. O **administrador** lê todas e só muda `status`/`updatedAt` pelos passos pendente → enviada/cancelada, enviada → entregue/cancelada. Ninguém apaga. Campo `paid` (+ `paidAt`, `amountPaid`, `stripe…`) só o servidor de pagamentos escreve; o cliente não cria encomendas já pagas nem cancela uma paga — ver [[Pagamentos - Stripe]].
- Publicar as regras pelo terminal: `firebase.cmd deploy --only firestore:rules` (o `firebase.json` já aponta para `firestore.rules`).
- `admins/{uid}` — documento vazio criado à mão na consola para cada administrador (ID = UID da conta em Authentication). Cada um só lê o seu; ninguém escreve pela app.
- Tudo o resto fechado.

## Campos de cada produto
| Campo | Tipo | Exemplo |
|---|---|---|
| `name` | texto | T-shirt Oversize Preta |
| `category` | texto | T-shirts |
| `price` | número | 19.9 |
| `sizes` | lista | S, M, L, XL |
| `imageUrl` | texto (opcional) | link do Firebase Storage |

O id do documento é o id do produto.

## Plano B
Se alguma coisa falhar (sem internet, Firebase desligado, demora mais de 8 segundos), a app mostra os **produtos falsos** de `mock_products.dart`. A loja abre sempre.

Ver também: [[Firebase - Configurar]], [[Estrutura do código]], [[Wartry - Visão geral]]
