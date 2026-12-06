---
type: note
tags: [wartry, codigo]
created: 2026-11-25
updated: 2026-12-06
status: growing
summary: Mapa dos ficheiros em lib/ e o papel de cada um.
---
# Estrutura do código

```
lib/
├── main.dart                  → arranca a app e define o tema (cores)
├── models/product.dart        → o que é um Produto (id, nome, categoria, preço, tamanhos, imagem)
├── models/app_user.dart       → utilizador (nome, email)
├── services/mock_products.dart→ 8 produtos falsos para testar a interface
├── services/auth_service.dart → contas: AuthService (molde), LocalAuthService (em memória), regras dos campos
├── services/firebase_auth_service.dart → contas a sério no Firebase (mesmos métodos)
├── services/product_service.dart → molde ProductService + MockProductService (produtos falsos)
├── services/firestore_product_service.dart → lê os produtos do Firestore (com plano B: mock_products)
├── services/cart_service.dart → carrinho: CartItem (produto + tamanho + quantidade) e CartService (adicionar, −/+, total)
├── services/local_storage.dart → LocalStorage: SharedPrefsStorage (telemóvel) e MemoryStorage (testes)
├── services/firestore_storage.dart → FirestoreStorage: favoritos e carrinho da conta em users/{uid}/favorites e /cart
├── models/order.dart          → encomenda: Order, OrderLine, ShippingAddress, OrderStatus, PaymentMethod
├── services/order_service.dart → molde OrderService + LocalOrderService (memória)
├── services/firestore_order_service.dart → encomendas na coleção `orders` do Firestore
├── services/payment_service.dart → pagamentos online: PaymentService, StripePaymentService (chama o servidor no Netlify + abre o Stripe), LocalPaymentService
├── state/providers.dart       → Riverpod: serviços, dados da loja, favoritos, carrinho, separador aberto
├── screens/cart_view.dart     → separador Carrinho (lista, total, finalizar)
├── screens/checkout_screen.dart → Finalizar compra (morada, pagamento na entrega ou online) e "Encomenda feita!"
├── screens/orders_screen.dart → As minhas encomendas (lista que abre com peças e morada)
├── screens/admin_orders_screen.dart → Gerir encomendas (só administrador): filtros por estado, mudar estado
├── models/size_profile.dart + services/size_recommender.dart → medidas do cliente e regras do tamanho recomendado
├── widgets/size_finder_sheet.dart → folha "Qual é o meu tamanho?" (abre no detalhe do produto)
├── widgets/fitting_room.dart  → Provador: ecrã (tamanhos, "Escolher", arrastar para rodar); regras `tryOn` no size_recommender
├── widgets/fitting_room_3d.dart → manequim 3D feito em código (`Mannequin` + `Mannequin3DPainter`)
├── screens/admin_products_screen.dart → Gerir produtos (só administrador): lista, esconder/mostrar, criar e editar
├── screens/partner_screen.dart → Os meus produtos (só parceiro, documento `partners/{uid}`); por agora vazio
├── screens/partner_requests_screen.dart → Aprovar parceiros (só administrador): aprovar/recusar pedidos
├── services/partner_service.dart → PartnerService (pedido, estado, aprovar/recusar) + LocalPartnerService; Firestore em firestore_partner_service.dart
├── screens/auth_screens.dart  → ecrãs Entrar e Criar conta
├── widgets/animations.dart   → animações reutilizáveis (PressScale, PopOnChange, FadeSlideIn)
├── widgets/app_text_field.dart→ campo de texto bege (com olho para palavras-passe)
├── screens/home_screen.dart   → ecrã principal: pesquisa, categorias, grelha e barra de baixo
├── screens/product_detail_screen.dart → detalhe: imagem grande, preço, tamanhos, "Adicionar ao carrinho"
├── theme/app_colors.dart      → as 3 cores da marca
└── widgets/product_card.dart  → o cartão de cada produto (imagem, coração, nome, preço)
```

Fora de `lib/`: `payments/` → servidor de pagamentos no Netlify (Stripe) (ver [[Pagamentos - Stripe]]).

## Detalhes úteis
- O preço aparece no formato português: `29,90 €` (`Product.formattedPrice`).
- `imageUrl` está vazio de propósito — mais tarde vai ser o link no **Firebase Storage**.
- Os favoritos guardam-se num `Set` dentro do `HomeScreen` → **perdem-se ao fechar a app**.
- A app usa o pacote `material_ui` (em vez de `package:flutter/material.dart`).
- O separador Favoritos vive no `home_screen.dart` (`_buildFavorites`) e usa a mesma grelha que o Início (`_buildProductGrid`).
- A barra de baixo tem 4 separadores: Início, Favoritos, Carrinho, Perfil. O ícone do saco no topo leva ao Carrinho.

## Firebase
- `main.dart` chama `Firebase.initializeApp()`; se correr bem usa `FirebaseAuthService`, senão `LocalAuthService`.
- Android: identificador `pt.wartry.app`; o plugin `google-services` só é ativado se existir `android/app/google-services.json`.
- Produtos: coleção `products` no Firestore. Se o Firebase arrancar usa `FirestoreProductService`, senão `MockProductService`. Em modo debug, se a coleção estiver vazia, a app escreve lá os 8 produtos falsos.
- Guias: [[Firebase - Configurar]], [[Firestore - Produtos]].

## Testes
- `test/cart_test.dart` — 9 testes do carrinho: juntar peças, tamanhos, total, máximo, vazio, −/+/remover, "Ver carrinho", finalizar sem conta.
- ⚠️ Nas versões novas do Flutter, uma SnackBar **com botão** não desaparece sozinha — usar `persist: false`.
- `test/auth_test.dart` — 9 testes das contas: serviço, regras dos campos, criar conta, erros, entrar, trocar de ecrã.
- `test/widget_test.dart` — 9 testes: título e produtos, categoria, pesquisa vazia, favorito, abrir detalhe, tamanho obrigatório, favorito no detalhe, Favoritos vazio, Favoritos mostra/remove. Correr com `flutter test`.
- `test/product_test.dart` — 3 testes do `Product.fromMap`/`toMap` (preço inteiro, campos em falta, ida e volta). **30 testes no total.**
- Os produtos carregam de forma assíncrona: o `pumpApp()` faz um `pump()` extra para eles aparecerem.
- Os testes usam `pumpApp()`, que simula um ecrã de telemóvel (360×780); o ecrã normal de teste é 800×600 e deixa produtos de fora.

Ver também: [[Paleta de cores]], [[Decisões]]
